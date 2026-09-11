#!/usr/bin/env python3
"""
acme-mouse-remap — remap Logitech Lift thumb buttons for plan9port acme.

acme is a three-button editor: button 1 selects, button 2 executes, button 3
looks/plumbs, and the important operations are *chords* (hold 1, tap 2 = Cut;
hold 1, tap 3 = Paste; 1-2-3 = Snarf).  On the Lift, chording button 1 with the
wheel-click is awkward and tends to scroll mid-chord.  This daemon moves
buttons 2 and 3 under the thumb, where they can be tapped while button 1 is
held down.

It grabs the physical mouse (EVIOCGRAB) so the original side-button events
never reach the compositor, and re-emits a translated stream through a virtual
uinput device.  If the daemon dies or is stopped the grab is released by the
kernel and the mouse reverts to stock behaviour.

Requires read access to the Lift's event node — see 72-acme-mouse.rules.
Writing to /dev/uinput already works for the seat user via its ACL.
"""

import argparse
import errno
import os
import signal
import sys
import time

import evdev
from evdev import ecodes as e

# --- device identification ---------------------------------------------------
# Logitech Lift, connected over Bluetooth (bustype 0x0005).
VENDOR = 0x046D
PRODUCT = 0xB031
NAME_HINT = "LIFT"

VIRTUAL_NAME = "acme-mouse (Logitech Lift remap)"

# --- the mapping -------------------------------------------------------------
# Physical button code  ->  what acme should see.
#
#   thumb-back    (BTN_SIDE)  -> BTN_MIDDLE  = acme button 2, Execute
#   thumb-forward (BTN_EXTRA) -> BTN_RIGHT   = acme button 3, Look / plumb
#
# Left, right and wheel-click pass through untouched, so the wheel still works
# as button 2 if you want it.  Run with --probe to confirm which physical
# button emits which code before changing this table.
REMAP = {
    e.BTN_SIDE: e.BTN_MIDDLE,
    e.BTN_EXTRA: e.BTN_RIGHT,
}

# Event types forwarded to the virtual device.  EV_MSC (MSC_SCAN) is dropped
# deliberately: it carries the *original* HID scancode, which would contradict
# the remapped key code for anything that reads it.
FORWARD_TYPES = (e.EV_KEY, e.EV_REL)

POLL_SECONDS = 2.0


def log(msg):
    print(msg, file=sys.stderr, flush=True)


def find_device():
    """Return the Lift's InputDevice, or None if it isn't connected."""
    for path in evdev.list_devices():
        try:
            dev = evdev.InputDevice(path)
        except OSError:
            continue
        info = dev.info
        if info.vendor == VENDOR and info.product == PRODUCT:
            # The Lift exposes a single event node; guard against future
            # siblings (e.g. a consumer-control node) by requiring buttons.
            if e.EV_KEY in dev.capabilities() and NAME_HINT in dev.name.upper():
                return dev
        dev.close()
    return None


def build_virtual(src):
    """Create a uinput device mirroring src's capabilities plus our targets."""
    caps = src.capabilities(absinfo=False)
    caps.pop(e.EV_SYN, None)
    caps.pop(e.EV_MSC, None)
    caps.pop(e.EV_FF, None)

    keys = set(caps.get(e.EV_KEY, []))
    keys.update(REMAP.values())
    caps[e.EV_KEY] = sorted(keys)

    return evdev.UInput(
        caps,
        name=VIRTUAL_NAME,
        vendor=VENDOR,
        product=PRODUCT,
        version=1,
    )


class ButtonState:
    """Reference-counted button presses.

    Two physical buttons can map onto one logical button (thumb-back and the
    wheel-click both become BTN_MIDDLE).  Without counting, releasing one while
    the other is still held would send a release and silently break a chord.
    """

    def __init__(self, ui):
        self.ui = ui
        self.holders = {}  # logical code -> set of physical codes holding it

    def handle(self, src_code, out_code, value):
        if value == 2:  # autorepeat: meaningless for buttons, drop it
            return
        held = self.holders.setdefault(out_code, set())
        if value == 1:
            was_down = bool(held)
            held.add(src_code)
            if not was_down:
                self.ui.write(e.EV_KEY, out_code, 1)
        else:
            held.discard(src_code)
            if not held:
                self.ui.write(e.EV_KEY, out_code, 0)

    def release_all(self):
        for out_code, held in self.holders.items():
            if held:
                held.clear()
                try:
                    self.ui.write(e.EV_KEY, out_code, 0)
                except OSError:
                    pass
        try:
            self.ui.syn()
        except OSError:
            pass


def pump(dev, ui, stop):
    """Forward events from dev to ui until the device goes away."""
    buttons = ButtonState(ui)
    try:
        for event in dev.read_loop():
            if stop.is_set():
                break
            if event.type == e.EV_KEY:
                out_code = REMAP.get(event.code, event.code)
                buttons.handle(event.code, out_code, event.value)
            elif event.type in FORWARD_TYPES:
                ui.write(event.type, event.code, event.value)
            elif event.type == e.EV_SYN and event.code == e.SYN_REPORT:
                ui.syn()
    except OSError as ex:
        if ex.errno not in (errno.ENODEV, errno.EBADF):
            raise
        log("mouse disconnected")
    finally:
        buttons.release_all()


class Stop:
    def __init__(self):
        self._stop = False
        signal.signal(signal.SIGTERM, self._handle)
        signal.signal(signal.SIGINT, self._handle)

    def _handle(self, *_):
        self._stop = True

    def is_set(self):
        return self._stop


def run():
    stop = Stop()
    announced_wait = False

    while not stop.is_set():
        dev = find_device()
        if dev is None:
            if not announced_wait:
                log("waiting for Logitech Lift (%04x:%04x)..." % (VENDOR, PRODUCT))
                announced_wait = True
            time.sleep(POLL_SECONDS)
            continue

        announced_wait = False
        ui = None
        try:
            ui = build_virtual(dev)
            dev.grab()
            log("remapping %s (%s)" % (dev.name, dev.path))
            pump(dev, ui, stop)
        except PermissionError:
            log("permission denied reading %s — is 72-acme-mouse.rules installed?"
                % dev.path)
            time.sleep(POLL_SECONDS * 2)
        except OSError as ex:
            log("error: %s" % ex)
            time.sleep(POLL_SECONDS)
        finally:
            try:
                dev.ungrab()
            except OSError:
                pass
            dev.close()
            if ui is not None:
                ui.close()

    log("stopped")


def probe():
    """Print button events without grabbing, to identify physical buttons."""
    dev = find_device()
    if dev is None:
        log("Lift not found — is it connected?")
        return 1
    print("Reading from %s (%s)." % (dev.name, dev.path))
    print("Press each mouse button in turn. Ctrl-C when done.\n")
    try:
        for event in dev.read_loop():
            if event.type == e.EV_KEY:
                name = e.KEY.get(event.code) or e.BTN.get(event.code)
                if isinstance(name, list):
                    name = "/".join(name)
                action = {1: "press", 0: "release"}.get(event.value, str(event.value))
                print("  %-7s %s (code %d)" % (action, name, event.code), flush=True)
    except KeyboardInterrupt:
        print()
    except PermissionError:
        log("permission denied — is 72-acme-mouse.rules installed?")
        return 1
    finally:
        dev.close()
    return 0


def main():
    ap = argparse.ArgumentParser(description=__doc__.strip().splitlines()[0])
    ap.add_argument("--probe", action="store_true",
                    help="print button codes instead of remapping")
    args = ap.parse_args()

    if args.probe:
        return probe()
    run()
    return 0


if __name__ == "__main__":
    sys.exit(main())
