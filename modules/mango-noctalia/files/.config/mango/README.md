# mango

Config for [mango](https://github.com/DreamMaoMao/mango), a dwl-style dynamic
tiling Wayland compositor. Started as a checkout of upstream's
[mango-config](https://github.com/DreamMaoMao/mango-config) and has since
diverged; see "Relationship to upstream" below.

## Layout

| file | what it holds |
| --- | --- |
| `config.conf` | compositor settings; sources everything else |
| `bind.conf` | keyboard, mouse, scroll and gesture bindings |
| `rule.conf` | window and layer rules |
| `env.conf` | environment variables |
| `monitor.conf` | output modes |
| `tag.conf` | per-tag default layouts |
| `noctalia.conf` | colors, generated — do not hand-edit |
| `autostart.sh` | session startup |
| `scripts/` | helpers reached from bindings |

## The desktop is noctalia

The bar, wallpaper, notifications, OSD, idle timers, lock screen, session
menu, polkit agent, night light and clipboard history all come from
[noctalia](https://noctalia.dev), configured in `~/.config/noctalia/config.toml`.
`autostart.sh` starts it and little else.

Upstream ships a full second desktop — waybar, swaync, swaybg, wlsunset,
swayosd, xfce-polkit, rofi, wlogout, blueman-applet, nm-applet, cliphist — and
for a while both were running at once: two notification daemons racing for the
same D-Bus name, two wallpaper daemons on one output, two polkit agents. All of
it has been removed. **Before adding any of it back, turn off the noctalia
equivalent first.**

Desktop actions in `bind.conf` go through `noctalia msg <verb>`. Note the CLI
shape: this is the standalone `noctalia` binary, not the older
`qs -c noctalia-shell ipc call <group> <verb>` form, which returns
"No running instances".

The launcher is the exception — `scripts/launcher.sh`, bemenu via
j4-dmenu-desktop, on `SUPER+space`.

## Colors

`noctalia.conf` is generated. The palette derives from the wallpaper, so
changing the wallpaper re-themes the compositor:

```bash
noctalia msg wallpaper-set ~/.config/mango/wallpaper/glenda.png
```

That also propagates through noctalia's templates to starship, emacs and tmux
(see `~/.config/dotfiles/CLAUDE.md`). Don't add color keys to `config.conf` —
`noctalia.conf` is sourced last and overrides them.

## Version gap

The installed compositor is `mangowm 0.16.1`. Upstream's config targets a newer
build, and four keys it sets are unknown to this one — `ov_no_resize`,
`disable_while_typing`, `left_handed`, `middle_button_emulation`. They are
commented out with a note at the bottom of `config.conf`; uncomment if mangowm
is updated.

`mango -p` parse-checks the live config and is safe to run inside a session.
`SUPER+r` runs it via `scripts/config_check.sh` and then reloads. One warning is
expected and intentional: `bind.conf` lines 13/14 bind `SUPER+r` twice, on
purpose, so the check runs before the reload.

## acme

acme (plan9port) is a mouse-chord editor — hold button 1, tap button 2 to Cut —
so pointer position is program state. Three settings exist for it and should be
changed together, if at all:

- `sloppyfocus=0` and `warpcursor=0` in `config.conf`. Sloppy focus lets an
  incidental pointer drift steal focus mid-chord; warpcursor teleports the
  pointer on focus change.
- `mousebind=NONE,btn_middle,...` stays commented out in `bind.conf`. The
  compositor grabbing button 2 makes acme unusable. **Upstream ships this line
  uncommented.**
- Buttons 2 and 3 are remapped onto the mouse's thumb buttons by a separate
  daemon in `~/.config/dotfiles/acme-mouse/`.

## Relationship to upstream

The git remote is upstream's repo. This checkout has diverged substantially and
`git pull` will conflict; treat upstream as a reference to read, not a source to
merge. In particular a naive merge restores `mousebind=NONE,btn_middle` and the
duplicate desktop stack.

## Dependencies

```bash
yay -S mangowm noctalia-shell foot bemenu bemenu-wayland j4-dmenu-desktop \
       fcitx5 wl-clip-persist sway-audio-idle-inhibit-git \
       xdg-desktop-portal-wlr grim slurp satty wlr-randr wlr-dpms-git jq \
       capitaine-cursors ttf-jetbrains-mono
```

Optional: `sunshine` for `scripts/virmon.sh`, `yazi` for `CTRL+SUPER+Return`.

## Bindings

Full list in `bind.conf`. The ones worth knowing:

| key | action |
| --- | --- |
| `SUPER+Shift+Return` | foot |
| `SUPER+space` | launcher |
| `SUPER+q` | close window |
| `SUPER+←↑↓→` | focus |
| `SUPER+f` | fullscreen |
| `SUPER+Return` | helium |
| `SUPER+r` | check config, reload |
| `SUPER+n` | cycle layout |
| `SUPER+l` | lock |
| `SUPER+v` | clipboard history |
| `SUPER+h` | toggle bar |
| `SUPER+m` | session panel |
| `SUPER+Shift+m` | quit the compositor |
| `SUPER+Shift+s` | region screenshot into satty |
| `CTRL+1`…`9` | view tag |
| `SUPER+,` / `SUPER+.` | previous / next tag |
| `SUPER+Shift+1`…`9` | move window to tag |
