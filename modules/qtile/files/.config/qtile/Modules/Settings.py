"""Shared names used across the qtile Modules.

Keeping the app/script vocabulary in one place means the keybinds, the bar's
click actions and the autostart list all launch the exact same commands as the
Niri / MangoWM / DriftWM configs in this repo.
"""

import os

mod = "mod4"
alt = "mod1"

HOME = os.path.expanduser("~")
SCRIPTS = f"{HOME}/.config/Scripts"
ROFI_THEMES = f"{HOME}/.config/rofi"
FOOT_CONFIGS = f"{HOME}/.config/foot"


def script(name):
    """Full `bash <script>` command for one of the shared Scripts/."""
    return f"bash {SCRIPTS}/{name}"


def shell(command):
    """Wrap a command that needs a shell (pipes, ||, &&, redirects)."""
    return f"sh -c {command!r}"


def toggle(process, command=None):
    """Launch `command`, or kill `process` if it is already running."""
    return shell(f"pkill {process} || {command or process}")


# Terminals. `foot --server` is autostarted, so footclient is instant.
terminal = script("auto_detect_terminal.sh")
term_client = "footclient"


def term_app(app_id, command=None):
    """A footclient window running `command`, tagged with an app_id for Rules."""
    return f"{term_client} --app-id {app_id} -e {command or app_id}"


# Launchers / menus
rofi = f"rofi -show drun -theme {ROFI_THEMES}/launchpad.rasi"
launcher = shell(f"pkill rofi || {rofi}")
clipboard = script("rofi_clipboard.sh")
powermenu = toggle("wlogout")
dashboard = script("dashboard_toggle.sh")

# Apps
browser = "librewolf"
browser_alt = "helium-browser"
file_manager = "thunar"
messenger = "Telegram"

# Media / audio. wpctl matches the rest of the repo (pipewire), not amixer.
VOLUME_SOUND = "/usr/share/sounds/freedesktop/stereo/audio-volume-change.oga"
volume_up = shell(
    f"wpctl set-volume -l 1.2 @DEFAULT_AUDIO_SINK@ 10%+ && paplay {VOLUME_SOUND}"
)
volume_down = shell(
    f"wpctl set-volume @DEFAULT_AUDIO_SINK@ 10%- && paplay {VOLUME_SOUND}"
)
volume_mute = "wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"
mic_mute = "wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"

brightness_up = "brightnessctl --class=backlight set 10%+"
brightness_down = "brightnessctl --class=backlight set 10%-"

# Screenshots / recording — grim based, like every other WM here.
screenshot_full = script("full_screenshot.sh")
screenshot_partial = script("partial_screenshot.sh")
screen_recorder = script("screen_recorder.sh")

# Wallpapers / lockscreen
wallpaper_random = script("random_wall_on_home.sh")
wallpaper_picker = script("wallpaper_switcher.sh")
lockscreen = script("random_wall_on_lockscr.sh")
