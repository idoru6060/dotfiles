# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Repository purpose

Personal dotfiles shared by two machines: a CachyOS laptop (driftwm desktop) and a Gentoo box (`mute`, user `glenda`). Everything is split into modules under `modules/`; see `README.md` for the full layout and `bootstrap.sh` usage.

```
modules/<name>/
  desc     "category: one-line description"
  pkgs/aur packages (pacman / AUR)
  deps     other modules pulled in automatically
  capture  paths under $HOME that capture.sh copies into files/
  files/   mirrors $HOME; stow links each file into place (--no-folding)
  setup.sh one-time steps        NOTES  caveats printed before install
```

Editing a file under `modules/*/files/` edits the live config on any machine where that module is linked.

## Machine differences

- **Gentoo box:** no pacman, so `bootstrap.sh` can only be used with `--links-only` (needs `stow`). Its live links were made by hand. Emacs lives in `~/.config/emacs/` (init.el, early-init.el, my-functions.el and themes/ are symlinks into `modules/emacs/files/.emacs.d/`); `~/.emacs.d` must stay absent there or Emacs will prefer it. `$XDG_CONFIG_HOME` is unset.
- **Alternate modules** link the same paths as their laptop counterparts; enable one of each pair: `kakoune` / `kakoune-mawww`, `zsh` / `zsh-mawww`, `fish` / `fish-minimal`. The `-mawww` ones come from Maxime Coste's dotfiles (cloned, untracked, at `config/`).
- **mango:** only `keybindings.conf`; the rest of `~/.config/mango` on the Gentoo box is its own git repo.

## Cross-tool conventions to preserve

These coordinate intentionally across configs; changing one usually means updating the others.

- **Color palette: Noctalia** — a wallpaper-derived palette (purple/pink/mauve, dark `#1b1017` base). Appears in `modules/starship/files/.config/starship.toml` (`[palettes.noctalia]`), `modules/emacs/files/.emacs.d/themes/noctalia-theme.el`, and tmux, whose colours come only from the generated `modules/tmux/files/.config/tmux/themes/noctalia.conf` (no hex literals in `tmux.conf`). Each machine regenerates these from its own wallpaper, so they legitimately differ between machines. The starship palette block is fenced with `# >>> NOCTALIA STARSHIP PALETTE >>>` markers and is auto-generated — **do not hand-edit inside those markers**; regenerate via Noctalia instead.
- **Font: JetBrainsMono Nerd Font** — hardcoded in `modules/emacs/files/.emacs.d/init.el` and assumed by Nerd Font glyphs in `starship.toml`. Keep them in sync.
- **Modal editing model: Kakoune-style "select → act"** — `modules/emacs/files/.emacs.d/init.el` uses `meow` configured to mirror Kakoune semantics, and Kakoune itself is configured by either `modules/kakoune` (modular `lib/*.kak`) or `modules/kakoune-mawww` (mawww's kakrc, which uses Kakoune's default `,` user-mode key, not `SPC`). When changing keybindings in one, consider whether the other should match.
- **Tmux ↔ Emacs interop** — `set -g escape-time 0` and `focus-events on` in `tmux.conf` are load-bearing for Emacs behavior inside tmux; comment notes this. Don't "tidy them up."
- **Wayland clipboard via `wl-copy`/`wl-paste`** — used in both the kak configs and `tmux.conf`. On X11 sessions these would need to become `xclip`/`xsel`.

## Emacs config specifics

`modules/emacs/files/.emacs.d/init.el` is heavily commented as a learning document — preserve the section banners and explanatory comments when editing. The user explicitly chose this style.

- Package management: built-in `use-package` with `:ensure t` default (auto-install from MELPA). No `straight.el`, no `package-vc`. Adding a package = one `use-package` block.
- Modal editing is **meow**, not evil. NORMAL/INSERT/MOTION/KEYPAD/BEACON states; bindings are defined explicitly in `meow-setup` (meow ships with none). The keypad state (SPC prefix) is the way to reach all stock Emacs `C-x`/`C-c`/`C-h` bindings without modifiers.
- LSP is **eglot** (built-in), not `lsp-mode`. Tree-sitter is **built-in `treesit`** with grammars from `treesit-language-source-alist`; running `M-x treesit-install-language-grammar` is required per language on a fresh setup.
- Completion stack: `vertico` + `orderless` + `marginalia` + `consult` + `embark` in the minibuffer; `corfu` + `cape` in-buffer. Don't introduce `helm`, `ivy`, or `company` — they'll conflict.
- Lisp REPLs: `cider` (Clojure) and `slime` (Common Lisp, expects `sbcl`). `paredit` is enabled in all Lisp modes.
- The end-of-file cheat sheet (Section "Cheat Sheet" comment block) is the user's reference — keep it in sync when adding or removing bindings.

## Compositor notes

The laptop runs **driftwm** only; every other compositor was removed from it on 2026-09-12 (see README). The Gentoo box runs **mango**, whose `keybindings.conf` is the `mango` module. Its media keys go through `qs -c noctalia-shell ipc call ...`, so they need noctalia-shell running.

## Validating changes

There are no tests. Smoke-check by:

- Emacs: `emacs --batch --eval '(setq user-init-file (expand-file-name "init.el" user-emacs-directory))' -l ~/.config/emacs/early-init.el -l ~/.config/emacs/init.el` (`user-init-file` must be set: init.el locates the snippets dir from it; first run downloads packages).
- Fish: `fish -n <module>/files/.config/fish/config.fish` (syntax check, no execute).
- Tmux: `tmux -f modules/tmux/files/.config/tmux/tmux.conf new-session -d -s _check \; kill-session -t _check` for a parse test, or reload an existing session with the `prefix + r` binding defined in the config.
- Starship: `starship config` after copying to the live path (no offline lint that's worth using).
