"""qtile — Wayland session.

This file only assembles; everything real lives in Modules/, mirroring how the
niri / mango / hypr / waybar configs in this repo are laid out.

    Modules/Settings.py   apps, scripts and the mod key, shared by the rest
    Modules/Palette.py    colors and fonts (kept in sync with waybar)
    Modules/Groups.py     workspaces and their bindings
    Modules/Keybinds.py   keys and mouse
    Modules/Layouts.py    tiling layouts
    Modules/Rules.py      float rules, input devices, behaviour flags
    Modules/Bar.py        the status bar
    Modules/Autostart.py  startup hooks

Start with:  qtile start -b wayland
"""

import os
import sys

_CONFIG_DIR = os.path.dirname(os.path.abspath(__file__))
if _CONFIG_DIR not in sys.path:
    sys.path.insert(0, _CONFIG_DIR)

# Drop cached submodules first. `lazy.reload_config()` (Alt+N) re-executes this
# file, but Python would otherwise serve Modules/* straight from sys.modules and
# silently ignore any edits made since the session started.
for _cached in [m for m in sys.modules if m == "Modules" or m.startswith("Modules.")]:
    del sys.modules[_cached]

from Modules import Autostart  # noqa: F401,E402  (registers the startup hooks)
from Modules.Bar import extension_defaults, screens, widget_defaults  # noqa: E402
from Modules.Groups import groups  # noqa: E402
from Modules.Keybinds import keys, mouse  # noqa: E402
from Modules.Layouts import layouts  # noqa: E402
from Modules.Rules import (  # noqa: E402
    auto_fullscreen,
    auto_minimize,
    bring_front_click,
    cursor_warp,
    dgroups_app_rules,
    dgroups_key_binder,
    floating_layout,
    floats_kept_above,
    focus_on_window_activation,
    focus_previous_on_window_remove,
    follow_mouse_focus,
    idle_inhibitors,
    idle_timers,
    reconfigure_screens,
    wl_input_rules,
    wl_xcursor_size,
    wl_xcursor_theme,
    wmname,
)
