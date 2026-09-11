"""The status bar.

Built from qtile's own Python widgets rather than waybar — the glyphs, colors
and click actions are matched to waybar/DriftWM/config.jsonc so it reads as the
same bar, but nothing extra has to be spawned to draw it.
"""

from libqtile import bar, widget
from libqtile.config import Screen
from libqtile.lazy import lazy

from Modules import Palette as P
from Modules import Settings as S

widget_defaults = dict(
    font=P.font,
    fontsize=P.fontsize,
    foreground=P.foreground,
    padding=8,
)
extension_defaults = widget_defaults.copy()

# Deliberately without `foreground` — callers set their own accent color, and
# passing it twice through ** would be a TypeError at startup.
icon_defaults = dict(font=P.icon_font, fontsize=P.icon_size, padding=8)


def sep(width=8):
    return widget.Spacer(length=width, background=P.background)


def _bar():
    return bar.Bar(
        [
            sep(4),
            widget.TextBox(
                "󰣇",
                **icon_defaults,
                foreground=P.accent,
                mouse_callbacks={
                    "Button1": lazy.spawn(S.launcher),
                    "Button3": lazy.spawn(S.term_client),
                },
            ),
            widget.GroupBox(
                font=P.icon_font,
                fontsize=P.icon_size,
                highlight_method="text",
                active=P.foreground,
                inactive=P.muted,
                this_current_screen_border=P.accent,
                this_screen_border=P.accent,
                other_current_screen_border=P.color5,
                other_screen_border=P.color5,
                urgent_alert_method="text",
                urgent_text=P.urgent,
                disable_drag=True,
                hide_unused=False,
                padding=6,
            ),
            widget.CurrentLayout(foreground=P.color5, padding=10),
            sep(),
            widget.WindowName(
                max_chars=80,
                empty_group_string="Desktop",
                foreground=P.color7,
            ),
            widget.Mpris2(
                name="mpris",
                format="{xesam:title}",
                max_chars=40,
                paused_text="  {track}",
                playing_text="  {track}",
                foreground=P.color6,
                mouse_callbacks={
                    "Button3": lazy.spawn("playerctl next"),
                    "Button2": lazy.spawn("playerctl previous"),
                },
            ),
            sep(),
            widget.StatusNotifier(icon_size=P.icon_size, padding=6),
            widget.Net(
                format="󰛴 {down:.0f}{down_suffix}  󰛶 {up:.0f}{up_suffix}",
                font=P.icon_font,
                foreground=P.color4,
                mouse_callbacks={"Button3": lazy.spawn(S.term_app("nmtui"))},
            ),
            widget.PulseVolume(
                fmt="󰕾 {}",
                font=P.icon_font,
                foreground=P.color6,
                limit_max_volume=True,
                mouse_callbacks={"Button3": lazy.spawn(S.term_app("pulsemixer"))},
            ),
            widget.Backlight(
                backlight_name="intel_backlight",
                fmt="󰃠 {}",
                font=P.icon_font,
                foreground=P.warning,
                change_command="brightnessctl --class=backlight set {0}%",
                step=10,
            ),
            widget.Battery(
                format="{char} {percent:2.0%}",
                font=P.icon_font,
                charge_char="󰂄",
                discharge_char="󰁹",
                full_char="󰁹",
                empty_char="󰂃",
                unknown_char="󰂑",
                show_short_text=False,
                low_percentage=0.15,
                low_foreground=P.urgent,
                foreground=P.success,
                notify_below=15,
                update_interval=10,
            ),
            widget.Clock(
                format="%H:%M  ·  %a %d %b",
                foreground=P.foreground,
                mouse_callbacks={"Button1": lazy.spawn(S.dashboard)},
            ),
            widget.TextBox(
                "⏻",
                **icon_defaults,
                foreground=P.urgent,
                mouse_callbacks={"Button1": lazy.spawn(S.powermenu)},
            ),
            sep(4),
        ],
        P.bar_height,
        background=P.background,
        margin=P.bar_margin,
    )


# Wallpapers are driven by awww from Autostart (shared with the other WMs here),
# so the bar is all a Screen needs to declare.
screens = [Screen(top=_bar())]
