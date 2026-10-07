# dotfiles

Everything needed to go from a bare Arch/CachyOS TTY to this laptop's setup, split into
modules you switch on one at a time.

```
./bootstrap.sh                     # list modules
./bootstrap.sh base fish tmux      # install packages, link configs, run setup
./bootstrap.sh -n driftwm          # dry run
./bootstrap.sh --unlink kitty      # take a module's configs back out of $HOME
./capture.sh                       # re-copy live configs into the repo (old machine only)
./backup.sh /run/media/…/DRIVE     # phase 2: dry-run a backup of keys, app data and your files
```

## On a fresh install

1. Install with no desktop (CachyOS installer, "No Desktop" / minimal; or `archinstall` minimal
   profile). Log in at the TTY as your user.
2. `sudo pacman -S git stow` and clone this repo to `~/dotfiles`.
3. `./bootstrap.sh base hardware audio network fonts fish` — then `driftwm` for the desktop,
   a login manager (`login-lemurs`), and whatever else you want.
4. Read the notes it prints. Each module's `NOTES` file lists what it can't do for you.
5. Put back the things that aren't config (see "Not in this repo").

`base` has to be first on plain Arch: it brings `stow`, and `bootstrap.sh` builds `paru`
from the AUR if the repos don't have it. On CachyOS, `paru` comes from the repo.

## Don't run bootstrap on the old machine

Here, most of `~/.config` (fish, waybar, driftwm, nvim, the terminals…) is symlinks into
`~/hobbyist-dotfiles`. `bootstrap.sh` detects that and skips those modules instead of touching
the other repo, so it's safe, but it also won't do anything useful. `capture.sh` is the only
script meant to run before the wipe.

## Hard-coded paths

These configs assume the username stays `winter`, or still point at the old repos. Keep the
username and most of them just work; otherwise fix them after bootstrap.

- `/home/winter/...`: `ai-local` (qwen, qwen-server, llama-server.service), `fish` (00-local.fish),
  `plan9` (.gitconfig, the acme/sam/9term .desktop files), `theming` (QtProject.conf)
- `~/hobbyist-dotfiles`: the fish `gacp` function and `bip` alias (they commit and push *to that
  repo*), `bash/bashrc`, `waybar-kit` Scripts/animation_switcher.sh, `yazi` keymap.toml.
  Repoint them at `~/dotfiles` or delete them.

## Layout

```
modules/<name>/
  desc       "category: one-line description"   (shown by ./bootstrap.sh)
  pkgs       repo packages, one per line, # comments allowed
  aur        AUR packages
  deps       other modules pulled in automatically (driftwm → waybar-kit, foot, theming, hyprlock)
  capture    paths under $HOME that capture.sh copies into files/
  files/     mirrors $HOME; stow links each file into place
  setup.sh   one-time steps: enable services, install root files. Runs once per machine
  root/      files for /etc that setup.sh installs (never linked)
  NOTES      caveats, printed before install
inventory/   read-only snapshot of the old machine (package lists, services, /etc changes)
```

Configs are linked file by file (`stow --no-folding`). Directories in `$HOME` stay real, so
app state (Emacs `elpa/`, plugin caches) never ends up in git. Editing a linked config edits
the repo copy; commit when you like the change.

If a file is already where a link needs to go (skel's `.bashrc`, an app's first-run config),
bootstrap moves it to `<name>.pre-dotfiles.<timestamp>` instead of overwriting it.

## Modules that need a decision

- **`unsorted`**: 22 packages no module claimed, mostly Python libraries (probably pulled in for
  one-off scripts), speech synthesis, `swaync` (you use mako), `ratty`, a few AUR bits. Move each
  into a module or drop it. `bootstrap.sh unsorted` installs them all as-is.
- **`cachyos`**: only installable from CachyOS repos. Kernels are the default plus lts as a
  fallback, each with its ZFS module (the gcc build was dropped).
- **Desktop**: `driftwm` is the only one. On 2026-09-12 every other compositor was removed —
  `mango-noctalia`, `niri`, `qtile`, `newm`, `dms`, and Hyprland's WM config. `git log` has them
  if you ever want one back; `hyprlock` survives as its own module because driftwm's lock screen
  (Alt+L, and swayidle from the autostart) still uses it.
- **Gentoo box:** `mango` (keybindings only) is the desktop there, and `kakoune-mawww`,
  `zsh-mawww`, `fish-minimal` are alternatives to `kakoune`, `zsh`, `fish` that link the same
  paths — enable one of each pair. No pacman there, so only `--links-only` works.
- **`system-etc`**: copies of the /etc files you changed. Reference only; see its `root/README`.

## Not in this repo (back these up separately — phase 2)

- `~/.ssh`, `~/.gnupg`, and the `~/yes` / `~/yes.pub` keypair
- Reticulum/NomadNet identities in `~/.reticulum`, `~/.nomadnetwork`
- `~/.local/share/fonts` (SF Pro and others can't go in a public repo)
- Browser profiles, Signal, Steam, Docker Desktop, Codex, and other app data under `~/.config`
- Source trees: `~/projects`, `~/github`, `~/inferno64`, `~/st`, `~/build`
- Documents, Pictures, Wallpapers, Videos, and the rest of `$HOME`
- Claude Code settings in `~/.claude` (holds credentials; copy privately)

## Where these configs came from

Every config that was a symlink into `~/hobbyist-dotfiles` on the old machine (the desktop
pieces, fish, bash, nvim, yazi, the terminals, btop/bat/fastfetch/cava, cmus/mpv, theming,
Plasma rc files) started as
[BlackSparkz/hobbyist-dotfiles](https://github.com/BlackSparkz/hobbyist-dotfiles) and was
edited locally. That repo is GPL-3.0; its license is in `LICENSES/hobbyist-dotfiles-GPL-3.0`.
Emacs, Kakoune, tmux, plan9 and acme-mouse configs are original, from the earlier
`~/.config/dotfiles` repo.
