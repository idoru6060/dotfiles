# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Repository purpose

Personal dotfiles for an Arch/CachyOS Linux setup using Wayland-based tiling compositors. Each top-level directory holds the config for one tool. There is no build system, no install script, and no symlink manager — files here are the source-of-truth copies; the live configs live under `~/.config/<tool>/` and must be deployed manually (or via the user's external mechanism).

## Directory → live path mapping

| Repo path                       | Live location                          |
| ------------------------------- | -------------------------------------- |
| `emacs/init.el`, `early-init.el`, `my-functions.el` | `~/.config/emacs/` (Emacs prefers `~/.emacs.d/` if it exists — keep it absent) |
| `emacs/themes/noctalia-theme.el`| `~/.config/emacs/themes/`              |
| `fish/config.fish`              | `~/.config/fish/config.fish`           |
| `starship/starship.toml`        | `~/.config/starship.toml`              |
| `tmux/tmux.conf`                | `~/.config/tmux/tmux.conf` (see `bind r` in the file) |
| `kak/kakrc`                     | `~/.config/kak/kakrc`                  |
| `niri/cfg/keybinds.kdl`         | included from the main niri config (not a standalone config) |
| `mango/keybindings.conf`        | mango compositor config dir            |
| `zsh/zshrc`                     | `~/.zshrc` (mawww's; sources `~/.zshrc_local` last) |
| `zsh/zshrc_local`               | `~/.zshrc_local` (user's p10k/fzf/plugins setup) |
| `scripts/*`                     | `~/.local/bin/`                        |
| `sbcl/sbclrc`                   | `~/.sbclrc` (loads Quicklisp for SLIME) |

`install.sh` symlinks all of the above. `kak/kakrc`, `zsh/zshrc`, `scripts/` and the tail of `tmux/tmux.conf` were merged in from Maxime Coste's (mawww) dotfiles, cloned at `config/`.

Edits here do **not** take effect until copied to the live location. When testing, ask the user how they want changes propagated.

## Cross-tool conventions to preserve

These coordinate intentionally across configs; changing one usually means updating the others.

- **Color palette: Noctalia** — a wallpaper-derived palette (purple/pink/mauve, dark `#1b1017` base). Appears in `starship/starship.toml` (`[palettes.noctalia]`), `emacs/themes/noctalia-theme.el`, and `tmux/tmux.conf` status colors. The starship palette block is fenced with `# >>> NOCTALIA STARSHIP PALETTE >>>` markers and is auto-generated — **do not hand-edit inside those markers**; regenerate via Noctalia instead.
- **Font: JetBrainsMono Nerd Font** — hardcoded in `emacs/init.el` and assumed by Nerd Font glyphs in `starship.toml`. Keep them in sync.
- **Modal editing model: Kakoune-style "select → act"** — `emacs/init.el` uses `meow` configured to mirror Kakoune semantics, and `kak/kakrc` is the actual Kakoune config (mawww's; it uses Kakoune's default `,` user-mode key, not `SPC`). When changing keybindings in one, consider whether the other should match.
- **Tmux ↔ Emacs interop** — `set -g escape-time 0` and `focus-events on` in `tmux.conf` are load-bearing for Emacs behavior inside tmux; comment notes this. Don't "tidy them up."
- **Wayland clipboard via `wl-copy`/`wl-paste`** — used in both `kak/kakrc` and `tmux/tmux.conf`. On X11 sessions these would need to become `xclip`/`xsel`.

## Emacs config specifics

`emacs/init.el` is heavily commented as a learning document — preserve the section banners and explanatory comments when editing. The user explicitly chose this style.

- Package management: built-in `use-package` with `:ensure t` default (auto-install from MELPA). No `straight.el`, no `package-vc`. Adding a package = one `use-package` block.
- Modal editing is **meow**, not evil. NORMAL/INSERT/MOTION/KEYPAD/BEACON states; bindings are defined explicitly in `meow-setup` (meow ships with none). The keypad state (SPC prefix) is the way to reach all stock Emacs `C-x`/`C-c`/`C-h` bindings without modifiers.
- LSP is **eglot** (built-in), not `lsp-mode`. Tree-sitter is **built-in `treesit`** with grammars from `treesit-language-source-alist`; running `M-x treesit-install-language-grammar` is required per language on a fresh setup.
- Completion stack: `vertico` + `orderless` + `marginalia` + `consult` + `embark` in the minibuffer; `corfu` + `cape` in-buffer. Don't introduce `helm`, `ivy`, or `company` — they'll conflict.
- Lisp REPLs: `cider` (Clojure) and `slime` (Common Lisp, expects `sbcl`). `paredit` is enabled in all Lisp modes.
- The end-of-file cheat sheet (Section "Cheat Sheet" comment block) is the user's reference — keep it in sync when adding or removing bindings.

## Compositor notes

The repo holds keybindings for **two different Wayland compositors** — `niri` (scrollable-tiling) and `mango` (dwl-style dynamic tiling). They are alternatives, not used simultaneously. Both integrate with `noctalia-shell` (a Quickshell-based shell) via `qs -c noctalia-shell ipc call ...` for media/brightness/lock; the `mango/keybindings.conf` currently uses raw `wpctl`/`brightnessctl` instead — that's an inconsistency to be aware of, not a bug to "fix" without asking.

## Validating changes

There are no tests. Smoke-check by:

- Emacs: `emacs --batch -l emacs/early-init.el -l emacs/init.el` (will attempt to download packages on a fresh machine — slow first run).
- Fish: `fish -n fish/config.fish` (syntax check, no execute).
- Tmux: `tmux -f tmux/tmux.conf new-session -d -s _check \; kill-session -t _check` for a parse test, or reload an existing session with the `prefix + r` binding defined in the config.
- Starship: `starship config` after copying to the live path (no offline lint that's worth using).
