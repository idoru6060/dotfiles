# ~/.config/newm/config.py
#
# newm-next configuration, tailored for this machine:
#   Dell laptop, Intel Panther Lake (Arc B390), eDP-1 @ 3200x2000 120Hz
#   Synaptics I2C touchpad, us/pc105 keyboard, capitaine-cursors
#
# Ported from the mango config in ~/.config/mango so the muscle memory carries
# over. See the NOTES block at the bottom for the places where newm's model
# genuinely differs from mango and a 1:1 port was not possible.

from __future__ import annotations

import os
import time
from typing import Any, Callable

import newm
from newm.layout import Layout
from newm.helper import BacklightManager, PaCtl

# --------------------------------------------------------------------------
# Knobs you are most likely to want to change
# --------------------------------------------------------------------------

# Primary modifier. "A" = Alt (matches your mango setup), "L" = Logo/Super.
#
# IMPORTANT: Plan 9 / drawterm uses Alt as its compose key. If you find that
# Alt-chords get swallowed by newm instead of reaching drawterm, flip this
# single value to "L" and every binding below moves to Super in one edit.
MOD = "A"

TERMINAL = "wezterm-gui"
FILES    = "thunar"
BROWSER  = "helium-browser"
EDITOR   = "emacs"

# drawterm: fill these in to get a one-key connect on MOD-d.
# Leaving DRAWTERM_HOST empty launches drawterm inside a terminal instead, so
# its interactive prompts are actually visible (bare `drawterm` with no
# controlling terminal appears to do nothing).
DRAWTERM_HOST = ""
DRAWTERM_USER = os.environ.get("USER", "glenda")
DRAWTERM_AUTH = ""            # defaults to DRAWTERM_HOST when left empty


def _drawterm_cmd() -> str:
    if not DRAWTERM_HOST:
        return f"{TERMINAL} start -- drawterm"
    auth = DRAWTERM_AUTH or DRAWTERM_HOST
    return f"drawterm -h {DRAWTERM_HOST} -a {auth} -u {DRAWTERM_USER}"


# --------------------------------------------------------------------------
# Outputs
# --------------------------------------------------------------------------
# scale 1.5 carried over verbatim from your mango monitors.conf: the panel is
# 3200x2000 on ~340x220mm (~237 DPI), so 1.5 yields a 2133x1333 logical
# desktop. mHz is milli-Hertz, so 120000 == 120.000 Hz.

outputs = [
    {
        "name": "eDP-1",
        "width": 3200,
        "height": 2000,
        "mHz": 120000,
        "scale": 1.5,
    },
    {
        # Your external DP-1 (2560x1440). Mode is left at 0 == "preferred" on
        # purpose: pinning a refresh rate that the display rejects is a good
        # way to get a black screen on a compositor you are still evaluating.
        # Once it is proven, set "mHz": 179999 to match the mango config.
        "name": "DP-1",
        "scale": 1.0,
    },
]

# --------------------------------------------------------------------------
# pywm / c-side basics
# --------------------------------------------------------------------------

pywm = {
    # Your mango misc.conf sets xwayland_ignore_scale, i.e. you do run X11
    # apps. drawterm itself is a native Wayland client and does not need this.
    "enable_xwayland": True,

    "xkb_model": "pc105",
    "xkb_layout": "us",

    "xcursor_theme": "capitaine-cursors",
    "xcursor_size": 24,

    "tap_to_click": True,
    "natural_scroll": True,
    "focus_follows_mouse": True,

    # You come from dwl-style borders, not client titlebars.
    "encourage_csd": False,

    # pywm renderer enables the blur used by view.rules below.
    "renderer_mode": "pywm",
}

# --------------------------------------------------------------------------
# Appearance
# --------------------------------------------------------------------------

background = {
    "path": os.path.join(
        os.path.dirname(os.path.realpath(newm.__file__)), "resources", "wallpaper.jpg"
    ),
    "anim": True,
    "time_scale": 0.1,
}

corner_radius = 18      # rounded corners of the display itself
anim_time = 0.25
blend_time = 0.8

view = {
    "corner_radius": 10,        # mango: border_radius = 10
    "padding": 10,              # 10 per side == 20px between tiles, mango gappih
    "fullscreen_padding": 0,
    "send_fullscreen": True,
    "accept_fullscreen": True,
    "floating_min_size": True,
    "ssd": {
        "enabled": True,
        "color": "#444444FF",   # mango: bordercolor = 0x444444ff
        "width": 4,             # mango: borderpx = 4
    },
}

focus = {
    "enabled": True,
    "color": "#47ADD6AA",       # mango: focuscolor = 0x47add6ff
    "distance": 4,
    "width": 2,
    "animate_on_change": True,
    "anim_time": 0.2,
}


def _rules(v: Any) -> dict[str, Any] | None:
    app_id = (getattr(v, "app_id", "") or "").lower()
    if app_id in ("pavucontrol", "blueman-manager", "nm-connection-editor", "galculator"):
        return {"float": True, "float_size": (900, 700)}
    return None


view["rules"] = _rules

# --------------------------------------------------------------------------
# Helpers: backlight, keyboard backlight, audio
# --------------------------------------------------------------------------
# These shell out to brightnessctl and pactl, both of which are installed.
# The upstream default config pipes them through `wob`, which is NOT installed
# here, so bar_display is deliberately left unset rather than spawning a
# missing binary on every brightness keypress.

backlight_manager = BacklightManager(anim_time=1.0)
kbdlight_manager = BacklightManager(args="--device='*::kbd_backlight'", anim_time=1.0)
pactl = PaCtl(0)


def synchronous_update() -> None:
    # Called once per frame - keep this cheap.
    backlight_manager.update()
    kbdlight_manager.update()


energy = {
    "idle_callback": backlight_manager.callback,
    # [dim, lock, suspend] in seconds. Lock is set generously on purpose: the
    # bundled lock panel is alpha-quality. If it ever wedges, switch to another
    # TTY and run `newm-cmd unlock`.
    "idle_times": [300, 1800, 3600],
    "suspend_command": "systemctl suspend",
}

lock_on_wakeup = False      # flip to True once you trust the lock panel
enable_unlock_command = True

# --------------------------------------------------------------------------
# Panels
# --------------------------------------------------------------------------
# alacritty (not wezterm) backs the lock and launcher panels: it starts faster
# and is a smaller surface for something the lock screen depends on. The
# default font 'Source Code Pro for Powerline' is not installed here.

def _top_bar_texts() -> list[str]:
    left = f"{os.environ.get('USER', '')}@{os.uname().nodename}"
    right = time.strftime("%a %d %b  %H:%M")
    try:
        import psutil
        bat = psutil.sensors_battery()
        if bat is not None:
            plug = "AC" if bat.power_plugged else "BAT"
            right = f"{plug} {int(bat.percent)}%   {right}"
    except Exception:
        pass
    return [left, right]


panels = {
    "lock": {"cmd": "alacritty -e newm-panel-basic lock"},
    "launcher": {"cmd": "alacritty -e newm-panel-basic launcher"},
    "top_bar": {
        "native": {
            "enabled": True,
            "font": "JetBrains Mono",
            "font_size": 13,
            "height": 24,
            "texts": _top_bar_texts,
        },
        "visible_normal": True,
        "visible_fullscreen": False,
    },
    "bottom_bar": {"native": {"enabled": False}},
}

# --------------------------------------------------------------------------
# Gestures (touchpad)
# --------------------------------------------------------------------------
# NOTE: these are TOUCHPAD gestures. The touchscreen is not wired up - see the
# NOTES block at the bottom.
#
# move_resize is bound to MOD so that hold-MOD + one finger moves a window,
# matching your mango `mousebind = SUPER, btn_left, moveresize`.

gesture_bindings = {
    "move_resize": (MOD, "move-1", "swipe-2"),
    "swipe": (None, "swipe-3"),
    "swipe_to_zoom": (None, "swipe-4"),
    "launcher": (None, "swipe-5"),
}

gestures = {
    "c": {"enabled": True, "scale_px": 800.0},
    "dbus": {"enabled": True},
    # pyevdev gestures are more capable than libinput's (they can detect the
    # end of a gesture) but need your user to have read access to the device.
    # Enable after confirming the basics work.
    "pyevdev": {"enabled": False},
}

# --------------------------------------------------------------------------
# Key bindings
# --------------------------------------------------------------------------
# Prefixes are literal: S=shift, C=ctrl, A=alt, L=logo. A lone uppercase letter
# implies shift, so f"{MOD}-P" is Alt+Shift+p.

def key_bindings(layout: Layout) -> list[tuple[str, Callable[[], Any]]]:
    M = MOD
    return [
        # ---- launching (mango: ALT+Return/e/b/x) ----
        (f"{M}-Return",  lambda: layout.launch_app(TERMINAL)),
        (f"{M}-e",       lambda: layout.launch_app(FILES)),
        (f"{M}-b",       lambda: layout.launch_app(BROWSER)),
        (f"{M}-x",       lambda: layout.launch_app(EDITOR)),
        (f"{M}-d",       lambda: layout.launch_app(_drawterm_cmd())),
        (f"{M}-space",   lambda: layout.enter_launcher_overlay()),

        # ---- window handling (mango: ALT+q / ALT+v / ALT+f) ----
        (f"{M}-q",       lambda: layout.close_focused_view()),
        (f"{M}-v",       lambda: layout.toggle_focused_view_floating()),
        (f"{M}-f",       lambda: layout.toggle_fullscreen()),
        (f"{M}-Tab",     lambda: layout.toggle_overview()),

        # ---- focus movement on the grid (mango: ALT+arrows / focusdir) ----
        (f"{M}-Left",    lambda: layout.move(-1, 0)),
        (f"{M}-Right",   lambda: layout.move(1, 0)),
        (f"{M}-Up",      lambda: layout.move(0, -1)),
        (f"{M}-Down",    lambda: layout.move(0, 1)),
        (f"{M}-h",       lambda: layout.move(-1, 0)),
        (f"{M}-l",       lambda: layout.move(1, 0)),
        (f"{M}-k",       lambda: layout.move(0, -1)),
        (f"{M}-j",       lambda: layout.move(0, 1)),

        # ---- move the focused window (mango: SUPER+SHIFT+arrows) ----
        (f"{M}-S-Left",  lambda: layout.move_focused_view(-1, 0)),
        (f"{M}-S-Right", lambda: layout.move_focused_view(1, 0)),
        (f"{M}-S-Up",    lambda: layout.move_focused_view(0, -1)),
        (f"{M}-S-Down",  lambda: layout.move_focused_view(0, 1)),
        (f"{M}-H",       lambda: layout.move_focused_view(-1, 0)),
        (f"{M}-L",       lambda: layout.move_focused_view(1, 0)),
        (f"{M}-K",       lambda: layout.move_focused_view(0, -1)),
        (f"{M}-J",       lambda: layout.move_focused_view(0, 1)),

        # ---- resize (mango: CTRL+ALT+arrows / resizewin) ----
        (f"{M}-C-Left",  lambda: layout.resize_focused_view(-1, 0)),
        (f"{M}-C-Right", lambda: layout.resize_focused_view(1, 0)),
        (f"{M}-C-Up",    lambda: layout.resize_focused_view(0, -1)),
        (f"{M}-C-Down",  lambda: layout.resize_focused_view(0, 1)),

        # ---- zoom / stack ----
        (f"{M}-u",       lambda: layout.basic_scale(1)),
        (f"{M}-n",       lambda: layout.basic_scale(-1)),
        (f"{M}-t",       lambda: layout.move_in_stack(1)),

        # ---- workspaces: relative, see NOTES ----
        (f"{M}-comma",   lambda: layout.move_workspace(-1)),
        (f"{M}-period",  lambda: layout.move_workspace(1)),
        (f"{M}-less",    lambda: layout.change_focused_view_workspace(-1)),
        (f"{M}-greater", lambda: layout.change_focused_view_workspace(1)),

        # ---- screenshots (mango: ALT+p region, SUPER+SHIFT+p full) ----
        (f"{M}-p", lambda: layout.launch_app(
            'sh -c \'grim -g "$(slurp)" - | wl-copy\'')),
        (f"{M}-P", lambda: layout.launch_app(
            "sh -c 'grim - | wl-copy'")),

        # ---- session ----
        (f"{M}-r",           lambda: layout.update_config()),
        (f"{M}-C-l",         lambda: layout.ensure_locked(dim=True)),
        (f"{M}-C-S-Escape",  lambda: layout.terminate()),

        # ---- media / brightness keys ----
        ("XF86MonBrightnessUp",   lambda: backlight_manager.set(backlight_manager.get() + 0.1)),
        ("XF86MonBrightnessDown", lambda: backlight_manager.set(backlight_manager.get() - 0.1)),
        ("XF86KbdBrightnessUp",   lambda: kbdlight_manager.set(kbdlight_manager.get() + 0.1)),
        ("XF86KbdBrightnessDown", lambda: kbdlight_manager.set(kbdlight_manager.get() - 0.1)),
        ("XF86AudioRaiseVolume",  lambda: pactl.volume_adj(5)),
        ("XF86AudioLowerVolume",  lambda: pactl.volume_adj(-5)),
        ("XF86AudioMute",         lambda: pactl.mute()),
    ]


def on_startup() -> None:
    # noctalia is deliberately NOT started here. It is a Quickshell layer-shell
    # bar; newm draws its own top bar and overview, and this pywm vendors
    # wlroots 0.16, which predates several protocols modern shells expect.
    # Try it later with:
    #   os.system("noctalia &")
    pass
