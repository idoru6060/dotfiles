"""Startup hooks.

Same daemon set as Configs/mango/Modules/Autostart.conf and the `autostart`
array in Configs/driftwm/config.toml, so the clipboard history, notifications,
wallpapers and portals behave identically under qtile.
"""

import subprocess

from libqtile import hook

from Modules import Settings as S

autostart = [
    # HiDPI. The 3200x2000 eDP panel is ~239 DPI; qtile exposes no output-scale
    # setting, so ask the compositor over wlr-output-management instead. Same
    # 1.25 as `monitorrule ... scale:1.25` in the mango config. Silently a no-op
    # on any machine without that output.
    S.shell("wlr-randr --output eDP-1 --scale 1.25 || true"),
    # Wallpaper daemon, then paint one — after the scale change, so awww renders
    # at the size the output actually ends up.
    "awww-daemon",
    S.shell(f"sleep 2 && {S.wallpaper_random}"),
    # Terminal server — makes every `footclient` binding instant.
    "foot --server",
    # Notifications
    "mako",
    # Clipboard history, watched for both text and images
    "wl-paste --type text --watch cliphist store",
    "wl-paste --type image --watch cliphist store",
    # Authentication agent. polkit-gnome is not installed on this machine;
    # xfce-polkit is, and ships /etc/xdg/autostart/xfce-polkit.desktop — but
    # qtile does not process XDG autostart, so it has to be launched here.
    "/usr/lib/xfce-polkit/xfce-polkit",
    # Phone integration
    "kdeconnectd",
    "kdeconnect-indicator",
    # Hand the session bus a working WAYLAND_DISPLAY so the portals can start.
    S.shell(
        "sleep 3 && systemctl --user import-environment WAYLAND_DISPLAY "
        "XDG_CURRENT_DESKTOP && systemctl --user restart "
        "xdg-desktop-portal-wlr xdg-desktop-portal"
    ),
]


def run_autostart():
    for command in autostart:
        subprocess.Popen(command, shell=True, start_new_session=True)


def center_floating(window):
    """Center floating dialogs instead of parking them at the top-left."""
    if window.floating:
        window.center()


hooks = [
    ("startup_once", run_autostart),
    ("client_new", center_floating),
]

# Alt+N (reload_config) re-executes config.py, which re-imports this module.
# Without dropping the previous registrations first, qtile would stack a fresh
# copy of every handler on each reload. `libqtile.hook` itself is not purged
# between reloads, so it is a safe place to remember what we registered last.
_PREVIOUS = "_hobbyist_dotfiles_hooks"

for name, func in getattr(hook, _PREVIOUS, []):
    try:
        getattr(hook.unsubscribe, name)(func)
    except Exception:  # noqa: BLE001 - a stale handler is not worth failing over
        pass

for name, func in hooks:
    getattr(hook.subscribe, name)(func)

setattr(hook, _PREVIOUS, hooks)
