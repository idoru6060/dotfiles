"""Colors and fonts, kept in sync with waybar/DriftWM/style.css."""

background = "#000000"
foreground = "#CDD6F4"
cursor = "#CDD6F4"

color0 = "#45475A"
color1 = "#F38BA8"
color2 = "#00AA01"
color3 = "#F9E2AF"
color4 = "#89B4FA"
color5 = "#F5C2E7"
color6 = "#94E2D5"
color7 = "#BAC2DE"
color8 = "#585B70"
color9 = "#F38BA8"
color10 = "#A6E3A1"
color11 = "#F9E2AF"
color12 = "#89B4FA"
color13 = "#F5C2E7"
color14 = "#94E2D5"
color15 = "#A6ADC8"

# Semantic aliases
accent = color4
urgent = color1
muted = color8
inactive = color0
success = color10
warning = color3

# waybar draws its module chips as rgba(255,255,255,0.15) over black; qtile's
# bar takes plain hex, so this is that blend flattened against `background`.
chip = "#262626"

# `font` is the repo's UI face; `icon_font` is the patched Nerd Font used by
# foot and the waybar icon glyphs.
font = "Google Sans Flex"
icon_font = "Google Sans Code NF"
fontsize = 14
icon_size = 16

bar_height = 34
bar_margin = [0, 0, 0, 0]
border_width = 3
gap = 6

cursor_theme = "Bibata-Modern-Ice"
cursor_size = 24
