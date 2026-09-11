# ~/.config/newm/launcher.py
#
# Entries for the bundled newm-panel-basic launcher (MOD-space, or a 5-finger
# swipe on the touchpad). `entries` is fuzzy-matched as you type; `shortcuts`
# are number keys pressed while the launcher is open.

entries = {
    "wezterm":   "wezterm-gui",
    "drawterm":  "wezterm-gui start -- drawterm",
    "thunar":    "thunar",
    "helium":    "helium-browser",
    "emacs":     "emacs",
    "alacritty": "alacritty",
    "foot":      "foot",
    "kitty":     "kitty",
    "ghostty":   "ghostty",
    "pavucontrol": "pavucontrol",
    "screenshot":  "sh -c 'grim -g \"$(slurp)\" - | wl-copy'",
}

shortcuts = {
    1: ("wezterm",  "wezterm-gui"),
    2: ("drawterm", "wezterm-gui start -- drawterm"),
    3: ("helium",   "helium-browser"),
    4: ("thunar",   "thunar"),
    5: ("emacs",    "emacs"),
}
