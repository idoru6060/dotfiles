"""Keybinds.

Super is the only WM modifier. The bare-Alt layer this file inherited from the
upstream dotfiles was removed: Alt is Emacs's Meta, and a compositor-wide grab
on Alt+<letter> silently swallows M-x, M-w, M-f, M-. and the rest before the
application ever sees them. Keep new bindings on [mod] or [mod, alt].

Session actions that used to live on Alt (lock / suspend / reboot / poweroff)
are all in the wlogout menu on Super+p. Config reload is `qtile cmd-obj -o cmd
-f reload_config`. Media and brightness are on the XF86* keys.
"""

from libqtile import qtile
from libqtile.config import Click, Drag, Key
from libqtile.lazy import lazy

from Modules import Settings as S
from Modules.Groups import group_keys
from Modules.Settings import alt, mod

keys = [
    # ── Apps ────────────────────────────────────────────────────────────────
    Key([mod], "a", lazy.spawn(S.terminal), desc="Terminal (autodetected)"),
    Key([mod], "b", lazy.spawn(S.browser), desc="Browser"),
    Key([mod], "c", lazy.spawn(S.clipboard), desc="Clipboard history"),
    Key([mod], "d", lazy.spawn(S.toggle(S.file_manager)), desc="File manager"),
    Key([mod], "e", lazy.spawn(S.term_app("bluetui")), desc="Bluetooth"),
    Key([mod], "g", lazy.spawn(S.term_app("btop")), desc="System monitor"),
    Key([mod], "m", lazy.spawn(S.messenger), desc="Telegram"),
    Key([mod], "n", lazy.spawn(S.term_app("yazi")), desc="File manager (yazi)"),
    Key([mod], "p", lazy.spawn(S.powermenu), desc="Power menu"),
    Key([mod], "r", lazy.spawn(S.dashboard), desc="Dashboard"),
    Key([mod], "s", lazy.spawn(S.toggle(S.browser_alt)), desc="Browser (alt)"),
    Key([mod], "t", lazy.spawn(S.term_client), desc="Terminal (footclient)"),
    Key([mod], "w", lazy.spawn(S.wallpaper_random), desc="Random wallpaper"),
    Key([mod], "x", lazy.spawn(S.term_app("cmus")), desc="Music player"),
    Key([mod], "y", lazy.spawn(S.term_app("nmtui")), desc="Network manager"),
    Key([mod], "z", lazy.spawn(S.toggle("localsend")), desc="LocalSend"),
    Key([mod], "space", lazy.spawn(S.launcher), desc="App launcher"),
    Key([mod], "Return", lazy.spawn(S.terminal), desc="Terminal (autodetected)"),
    Key([mod], "backslash", lazy.spawn(S.script("smassh.sh")), desc="Typing test"),
    Key([mod, alt], "b", lazy.spawn(S.browser_alt), desc="Browser (alt), no toggle"),
    Key([mod, alt], "n", lazy.spawn(S.file_manager), desc="File manager, no toggle"),

    # ── Focus ───────────────────────────────────────────────────────────────
    Key([mod], "h", lazy.layout.left(), desc="Focus left"),
    Key([mod], "j", lazy.layout.down(), desc="Focus down"),
    Key([mod], "k", lazy.layout.up(), desc="Focus up"),
    Key([mod], "l", lazy.layout.right(), desc="Focus right"),
    Key([mod], "Left", lazy.layout.left(), desc="Focus left"),
    Key([mod], "Down", lazy.layout.down(), desc="Focus down"),
    Key([mod], "Up", lazy.layout.up(), desc="Focus up"),
    Key([mod], "Right", lazy.layout.right(), desc="Focus right"),
    Key([mod], "Tab", lazy.next_layout(), desc="Next layout"),
    Key([mod, "shift"], "Tab", lazy.prev_layout(), desc="Previous layout"),

    # ── Move / resize ───────────────────────────────────────────────────────
    Key([mod, "shift"], "h", lazy.layout.shuffle_left(), desc="Move window left"),
    Key([mod, "shift"], "j", lazy.layout.shuffle_down(), desc="Move window down"),
    Key([mod, "shift"], "k", lazy.layout.shuffle_up(), desc="Move window up"),
    Key([mod, "shift"], "l", lazy.layout.shuffle_right(), desc="Move window right"),
    Key([mod, "shift"], "Left", lazy.layout.shuffle_left(), desc="Move window left"),
    Key([mod, "shift"], "Down", lazy.layout.shuffle_down(), desc="Move window down"),
    Key([mod, "shift"], "Up", lazy.layout.shuffle_up(), desc="Move window up"),
    Key([mod, "shift"], "Right", lazy.layout.shuffle_right(), desc="Move window right"),
    Key([mod, "control"], "h", lazy.layout.grow_left(), desc="Grow left"),
    Key([mod, "control"], "j", lazy.layout.grow_down(), desc="Grow down"),
    Key([mod, "control"], "k", lazy.layout.grow_up(), desc="Grow up"),
    Key([mod, "control"], "l", lazy.layout.grow_right(), desc="Grow right"),
    Key([mod, "control"], "Left", lazy.layout.grow_left(), desc="Grow left"),
    Key([mod, "control"], "Down", lazy.layout.grow_down(), desc="Grow down"),
    Key([mod, "control"], "Up", lazy.layout.grow_up(), desc="Grow up"),
    Key([mod, "control"], "Right", lazy.layout.grow_right(), desc="Grow right"),
    Key([mod, "shift"], "n", lazy.layout.normalize(), desc="Reset window sizes"),

    # ── Window state ────────────────────────────────────────────────────────
    Key([mod], "q", lazy.window.kill(), desc="Close window"),
    Key([mod], "f", lazy.window.toggle_fullscreen(), desc="Toggle fullscreen"),
    Key([mod], "o", lazy.layout.maximize(), desc="Toggle maximize in layout"),
    Key([mod], "v", lazy.window.toggle_floating(), desc="Toggle floating"),
    Key([mod, "shift"], "Return", lazy.layout.toggle_split(), desc="Toggle split"),

    # ── Session ─────────────────────────────────────────────────────────────
    Key([mod, "control"], "e", lazy.shutdown(), desc="Exit qtile"),
    Key([mod], "Delete", lazy.spawn(
        S.shell("cliphist wipe && notify-send 'Clipboard cleared'")
    ), desc="Wipe clipboard"),

    # ── Screenshots / recording ─────────────────────────────────────────────
    Key([mod, "control"], "s", lazy.spawn(S.screenshot_full), desc="Screenshot"),
    Key([mod, "control"], "r", lazy.spawn(S.screenshot_partial), desc="Screenshot (region)"),
    Key([mod, "shift"], "r", lazy.spawn(S.screen_recorder), desc="Screen recorder"),
    Key([], "Print", lazy.spawn(S.screenshot_full), desc="Screenshot"),
    Key([alt], "Print", lazy.spawn(S.screenshot_partial), desc="Screenshot (region)"),
    Key(["control"], "Print", lazy.spawn(S.screen_recorder), desc="Screen recorder"),

    # ── Audio / brightness ──────────────────────────────────────────────────
    Key([], "XF86AudioRaiseVolume", lazy.spawn(S.volume_up), desc="Volume up"),
    Key([], "XF86AudioLowerVolume", lazy.spawn(S.volume_down), desc="Volume down"),
    Key([], "XF86AudioMute", lazy.spawn(S.volume_mute), desc="Mute"),
    Key([], "XF86AudioMicMute", lazy.spawn(S.mic_mute), desc="Mute microphone"),
    Key([], "XF86MonBrightnessUp", lazy.spawn(S.brightness_up), desc="Brightness up"),
    Key([], "XF86MonBrightnessDown", lazy.spawn(S.brightness_down), desc="Brightness down"),

    # ── Media players ───────────────────────────────────────────────────────
    Key([], "XF86AudioPlay", lazy.spawn("playerctl play-pause"), desc="Play/pause"),
    Key([], "XF86AudioPause", lazy.spawn("playerctl play-pause"), desc="Play/pause"),
    Key([], "XF86AudioStop", lazy.spawn("playerctl stop"), desc="Stop"),
    Key([], "XF86AudioPrev", lazy.spawn("playerctl previous"), desc="Previous track"),
    Key([], "XF86AudioNext", lazy.spawn("playerctl next"), desc="Next track"),
]

keys.extend(group_keys)

# VT switching — Wayland only, so the binding is deferred until it is pressed.
for vt in range(1, 8):
    keys.append(
        Key(
            ["control", alt],
            f"f{vt}",
            lazy.core.change_vt(vt).when(func=lambda: qtile.core.name == "wayland"),
            desc=f"Switch to VT{vt}",
        )
    )

mouse = [
    Drag([mod], "Button1", lazy.window.set_position_floating(),
         start=lazy.window.get_position()),
    Drag([mod], "Button3", lazy.window.set_size_floating(),
         start=lazy.window.get_size()),
    Click([mod], "Button2", lazy.window.bring_to_front()),
]
