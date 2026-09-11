"""Window rules and the assorted top-level behaviour flags.

The float rules cover the app_ids the shared Scripts/ launch (launcher,
clipboard, powermenu, dashboard, cava, smassh) so those come up as floating
panels rather than being tiled into the layout.
"""

from libqtile import layout
from libqtile.config import Match

from Modules import Palette as P

floating_layout = layout.Floating(
    border_width=P.border_width,
    border_focus=P.accent,
    border_normal=P.inactive,
    float_rules=[
        *layout.Floating.default_float_rules,
        # Panels spawned by the shared Scripts/
        Match(wm_class="launcher"),
        Match(wm_class="clipboard"),
        Match(wm_class="powermenu"),
        Match(wm_class="dashboard"),
        Match(wm_class="cava"),
        Match(wm_class="smassh"),
        Match(wm_class="aichat"),
        Match(wm_class="bluetui"),
        Match(wm_class="nmtui"),
        Match(wm_class="rofi"),
        Match(wm_class="wlogout"),
        Match(wm_class="org.kde.kdeconnect.app"),
        Match(wm_class="nwg-look"),
        Match(wm_class="pavucontrol"),
        Match(wm_class="localsend"),
        Match(wm_class="Localsend"),
        # Common dialogs
        Match(wm_class="confirmreset"),
        Match(wm_class="makebranch"),
        Match(wm_class="maketag"),
        Match(wm_class="ssh-askpass"),
        Match(title="branchdialog"),
        Match(title="pinentry"),
        Match(title="Picture-in-Picture"),
    ],
)

# ── Behaviour ───────────────────────────────────────────────────────────────
dgroups_key_binder = None
dgroups_app_rules = []
follow_mouse_focus = True
bring_front_click = False
floats_kept_above = True
cursor_warp = False
auto_fullscreen = True
focus_on_window_activation = "smart"
focus_previous_on_window_remove = True
reconfigure_screens = True
auto_minimize = True

# ── Wayland input ───────────────────────────────────────────────────────────
# Mirrors [input.*] in Configs/driftwm/config.toml.
from libqtile.backend.wayland import InputConfig  # noqa: E402

wl_input_rules = {
    "type:keyboard": InputConfig(kb_repeat_rate=100, kb_repeat_delay=300),
    "type:touchpad": InputConfig(
        tap=True,
        natural_scroll=True,
        dwt=True,
        accel_profile="adaptive",
        click_method="clickfinger",
    ),
    "type:pointer": InputConfig(accel_profile="adaptive", natural_scroll=False),
}

wl_xcursor_theme = P.cursor_theme
wl_xcursor_size = P.cursor_size

idle_timers = []
idle_inhibitors = []

# Java toolkits check this against a whitelist of known-good WMs; qtile ships
# this same lie upstream.
wmname = "LG3D"
