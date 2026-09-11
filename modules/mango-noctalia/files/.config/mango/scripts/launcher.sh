#!/bin/sh
# bemenu app launcher for mango. Bound to SUPER+space in bind.conf, replacing the
# upstream `rofi -config ~/.config/mango/rofi/config.rasi -show drun`.
#
# Styling lives here rather than inline in bind.conf so it stays readable and
# tweakable without touching keybindings.
#
# This file is untracked in the upstream mango-config checkout, so `git pull`
# leaves it alone. The one-line bind.conf change is a tracked local diff.

# Colors are read from noctalia.conf, which noctalia regenerates from the
# wallpaper. They used to be hardcoded here, which meant the launcher silently
# stopped matching the desktop every time the palette changed. Nothing in this
# file is a hex literal except the fallbacks below, which only apply if
# noctalia.conf is missing or unreadable.
NOCTALIA_CONF="$HOME/.config/mango/noctalia.conf"

# noctalia.conf stores colors as `key = 0xRRGGBBAA`; bemenu wants `#RRGGBB`.
# $2 is the fallback, used when the key is absent.
color() {
    _v=$(sed -n "s/^[[:space:]]*$1[[:space:]]*=[[:space:]]*0x\([0-9a-fA-F]\{6\}\).*/\1/p" \
         "$NOCTALIA_CONF" 2>/dev/null | head -n1)
    if [ -n "$_v" ]; then printf '#%s' "$_v"; else printf '%s' "$2"; fi
}

BASE=$(color jump_label_decorate_bg_color '#1c1e23')        # window background
ALT=$(color rootcolor '#000000')                            # zebra striping
FG=$(color jump_label_decorate_fg_color '#e2e2e9')          # normal item text
ACCENT=$(color focuscolor '#adc6ff')                        # selection + border
ACCENT_FG=$(color jump_label_decorate_focus_fg_color '#102f60')  # text on selection
MATCH=$(color splitcolor '#debcdf')                         # matched characters

# Geometry: centred drop-down on the 3200x2000 eDP-1 panel, which mango drives
# at scale 1.0 -- so these are native pixels, not logical ones, and everything
# here is sized to match the rest of the desktop (foot size=20, waybar 20px).
# width-factor 0.45 gives ~1440px wide; 12 rows at 56px plus the input row is
# roughly 730px tall.
#
# Kept as one shell-quoted string because j4-dmenu-desktop's --dmenu takes a
# command *string* that it re-parses through a shell; an argv array would lose
# the quoting on 'JetBrains Mono 20'.
ARGS="--ignorecase --list 12 --center --width-factor 0.45 \
--line-height 56 --border 3 --border-radius 20 --hp 27 --cw 3 --ch 36 \
--scrollbar autohide --fn 'JetBrains Mono 20' --prompt '❯' \
--tb '$BASE' --tf '$ACCENT' \
--fb '$BASE' --ff '$FG' \
--nb '$BASE' --nf '$FG' \
--ab '$ALT' --af '$FG' \
--hb '$BASE' --hf '$MATCH' \
--sb '$ACCENT' --sf '$ACCENT_FG' \
--scb '$BASE' --scf '$ACCENT' \
--bdr '$ACCENT'"

# bemenu-run only lists executables on $PATH. j4-dmenu-desktop reads .desktop
# entries instead, which is the behaviour rofi's drun mode had. Prefer it, and
# degrade to bemenu-run if it isn't installed.
if command -v j4-dmenu-desktop >/dev/null 2>&1; then
    exec j4-dmenu-desktop --dmenu="bemenu $ARGS" --term=foot --no-generic
else
    eval "exec bemenu-run $ARGS"
fi
