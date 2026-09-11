"""Layouts.

Trimmed from qtile's default twelve to the handful worth cycling with Super+Tab;
the borders and gaps match the window chrome used by the other compositors here.
"""

from libqtile import layout

from Modules import Palette as P

layout_defaults = dict(
    border_width=P.border_width,
    border_focus=P.accent,
    border_normal=P.inactive,
    margin=P.gap,
)

layouts = [
    layout.MonadTall(**layout_defaults, single_border_width=0, single_margin=0),
    layout.Columns(**layout_defaults, border_focus_stack=P.color5,
                   border_normal_stack=P.inactive, border_on_single=False),
    layout.MonadWide(**layout_defaults, single_border_width=0, single_margin=0),
    layout.Max(border_width=0, margin=0),
    layout.Tile(**layout_defaults),
    layout.TreeTab(
        font=P.font,
        fontsize=P.fontsize,
        active_bg=P.accent,
        active_fg=P.background,
        inactive_bg=P.chip,
        inactive_fg=P.foreground,
        bg_color=P.background,
        margin_left=P.gap,
        margin_y=P.gap,
        panel_width=200,
    ),
]
