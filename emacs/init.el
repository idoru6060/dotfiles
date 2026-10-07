;;; init.el --- A modern Emacs configuration for learning programming -*- lexical-binding: t; -*-

;; This config is organized into logical sections. Each section explains
;; WHAT it does and WHY, so you can learn the ecosystem as you use it.
;;
;; Prerequisites:
;;   - Emacs 29+ built with native-compilation and pgtk
;;   - A Nerd Font installed (e.g., JetBrains Mono Nerd Font)
;;   - Language servers for your languages (see LSP section below)
;;
;; To use: copy this file to ~/.emacs.d/init.el (or ~/.config/emacs/init.el)
;; On first launch, Emacs will download and compile all packages. This takes
;; a few minutes. Subsequent launches are fast thanks to native-compilation.

;;; ============================================================================
;;; SECTION 1: Package Management
;;; ============================================================================
;; `use-package' is built into Emacs 29+. It's a macro that lets you declare
;; packages cleanly: what to install, when to load it, and how to configure it.
;;
;; Key concepts:
;;   :ensure t      — automatically install from MELPA if not present
;;   :defer t       — don't load until needed (faster startup)
;;   :hook          — attach to a mode (e.g., load X when opening Python files)
;;   :bind          — set keybindings
;;   :init          — code that runs BEFORE the package loads
;;   :config        — code that runs AFTER the package loads
;;   :custom        — set customization variables (cleaner than setq for defcustom)

(require 'use-package)
(setq use-package-always-ensure t)  ; Auto-install everything by default

;; MELPA is the community package repository. It's not enabled by default.
;; We also keep GNU ELPA (the official repo) as a fallback.
(require 'package)
(setq package-archives
      '(("melpa"  . "https://melpa.org/packages/")
        ("gnu"    . "https://elpa.gnu.org/packages/")
        ("nongnu" . "https://elpa.nongnu.org/nongnu/")))
(package-initialize)

;; Refresh the package list if it's stale (first run or after updates).
(unless package-archive-contents
  (package-refresh-contents))


;;; ============================================================================
;;; SECTION 2: Sane Defaults
;;; ============================================================================
;; Emacs ships with decades of backward-compatible defaults. These overrides
;; bring it closer to what you'd expect from a modern editor.

;; --- Startup ---
(setq inhibit-startup-message t)          ; Skip the welcome screen
(setq initial-scratch-message nil)        ; Empty *scratch* buffer

;; --- UI Chrome ---
(menu-bar-mode -1)                        ; Hide menu bar
(tool-bar-mode -1)                        ; Hide tool bar
(scroll-bar-mode -1)                      ; Hide scroll bars
(tooltip-mode -1)                         ; Use echo area for tooltips
(set-fringe-mode 10)                      ; A little breathing room on edges

;; --- Behavior ---
(setq-default indent-tabs-mode nil)       ; Spaces, not tabs
(setq-default tab-width 4)               ; 4-space indentation
(setq ring-bell-function 'ignore)         ; No audible bell
(setq make-backup-files nil)              ; Don't create ~ backup files
(setq auto-save-default nil)              ; Don't auto-save #files#
(setq create-lockfiles nil)               ; Don't create .#lockfiles
(setq use-short-answers t)               ; "y or n" instead of "yes or no"
(setq confirm-kill-emacs 'y-or-n-p)       ; Confirm before quitting

;; --- Scrolling ---
;; By default Emacs scrolling is jarring. These make it smooth and predictable.
(setq scroll-margin 3)                    ; Start scrolling 3 lines from edge
(setq scroll-conservatively 101)          ; Never recenter point
(setq scroll-preserve-screen-position t)  ; Keep point position on page scroll
(pixel-scroll-precision-mode 1)           ; Smooth pixel scrolling (pgtk)

;; --- Line Numbers ---
;; `display-line-numbers-mode' is built-in and fast. We enable it only in
;; programming buffers — you don't need line numbers in org-mode or help.
(setq display-line-numbers-type 'relative) ; Relative numbers help with motions
(add-hook 'prog-mode-hook #'display-line-numbers-mode)

;; --- Misc ---
(global-auto-revert-mode 1)              ; Reload files changed on disk
(setq global-auto-revert-non-file-buffers t)
(delete-selection-mode 1)                 ; Typing replaces selected text
(electric-pair-mode 1)                    ; Auto-close brackets/quotes
(show-paren-mode 1)                       ; Highlight matching parens
(setq show-paren-delay 0)                ; ...instantly
(global-hl-line-mode 1)                   ; Highlight current line
(column-number-mode 1)                    ; Show column number in modeline
(savehist-mode 1)                         ; Remember minibuffer history
(recentf-mode 1)                          ; Track recently opened files
(setq recentf-max-saved-items 50)

;; --- Font ---
;; Set your preferred Nerd Font here. JetBrains Mono is an excellent choice:
;; clean, purpose-built for code, and widely available as a Nerd Font.
;; Install: apt install fonts-jetbrains-mono (or Nerd Font variant from GitHub)
(set-face-attribute 'default nil
                    :family "JetBrainsMono Nerd Font"
                    :height 240)    ; 24pt — adjust to your display/preference


;;; ============================================================================
;;; SECTION 3: Modal Editing — Meow (Kakoune-style)
;;; ============================================================================
;; WHY MEOW?
;; Modal editing (having separate modes for navigation vs. typing) is faster
;; once internalized. Vim proved the concept, but Kakoune refined it with a
;; key insight: SELECT first, then ACT.
;;
;; In Vim:   d w  = "delete word" — you type the action, THEN the object.
;;           You can't see what you're about to delete until it's gone.
;; In Meow:  w d  = "select word, then delete" — you see the selection
;;           highlighted BEFORE you commit to the action. This is safer,
;;           more composable, and gives constant visual feedback.
;;
;; THE FIVE STATES:
;; 1. NORMAL  — navigation and selection (where you spend most time)
;;              Single keys are meow commands. Your cursor is a block.
;; 2. INSERT  — typing text (all normal Emacs bindings work here!)
;;              Your cursor blinks to indicate insert state.
;; 3. MOTION  — for special modes (dired, magit, etc.)
;;              Only j/k (up/down) + SPC (keypad) are bound.
;;              This is why meow plays nice with other packages.
;; 4. KEYPAD  — access modifier key combos WITHOUT modifiers.
;;              Press SPC in NORMAL, then type keys as if holding Ctrl.
;;              SPC x f  →  C-x C-f  (find file)
;;              SPC x s  →  C-x C-s  (save)
;;              SPC h f  →  C-h f    (describe function)
;;              The first key determines the modifier: x=C-x, h=C-h, c=C-c, m=M-
;;              which-key popup shows you all available continuations!
;; 5. BEACON  — multiple cursor edits via keyboard macros.
;;              Select a region, create cursors, record a macro, apply everywhere.

(use-package meow
  :config

  ;; --- The Setup Function ---
  ;; Meow ships with NO default keybindings. You define them all yourself.
  ;; This is the recommended QWERTY layout, which the community has converged
  ;; on as the de facto standard. Every binding here is intentional — read
  ;; the comments to understand the design.
  (defun meow-setup ()
    ;; Tell the cheatsheet generator (M-x meow-cheatsheet) which layout we use
    (setq meow-cheatsheet-layout meow-cheatsheet-layout-qwerty)

    ;; --- MOTION state keybindings ---
    ;; These work in special modes like dired, magit, help, etc.
    ;; We only bind j/k for basic navigation so we don't step on
    ;; the modes' own single-key bindings.
    (meow-motion-overwrite-define-key
     '("j" . meow-next)
     '("k" . meow-prev)
     '("<escape>" . ignore))

    ;; --- LEADER keybindings (SPC in NORMAL/MOTION) ---
    ;; When you press SPC in normal mode, these are the immediate options.
    ;; SPC j/k access the original j/k commands that meow-motion overrode.
    ;; SPC 1-9 are digit arguments (like C-u 5 but easier to type).
    ;; SPC / describes what a key does, SPC ? shows the full cheatsheet.
    (meow-leader-define-key
     ;; Passthrough for the overridden motion keys
     '("j" . "H-j")
     '("k" . "H-k")
     ;; Digit arguments: SPC 3 w  = select 3 words
     '("1" . meow-digit-argument)
     '("2" . meow-digit-argument)
     '("3" . meow-digit-argument)
     '("4" . meow-digit-argument)
     '("5" . meow-digit-argument)
     '("6" . meow-digit-argument)
     '("7" . meow-digit-argument)
     '("8" . meow-digit-argument)
     '("9" . meow-digit-argument)
     '("0" . meow-digit-argument)
     '("/" . meow-keypad-describe-key)
     '("?" . meow-cheatsheet)
     ;; SPC ; = M-x — the one-chord command prompt.
     ;; M-x was never unbound in Emacs (meow only rebinds UNMODIFIED keys);
     ;; qtile's Alt+x binding was swallowing it compositor-wide. That's now
     ;; removed, but keep this anyway: SPC m x via keypad is clumsy, and
     ;; <escape> is bound to `ignore' below so there is no ESC-x fallback.
     ;; NOTE: meow's leader IS `mode-specific-map', so these also land on
     ;; C-c ; and C-c : — harmless here, but that's why a major mode could
     ;; in principle shadow them.
     '(";" . execute-extended-command)
     '(":" . execute-extended-command)  ; same key without releasing shift
     '("'" . avy-goto-line))

    ;; --- NORMAL state keybindings ---
    ;; This is the heart of the modal editing system.
    ;; The design philosophy: motions SELECT regions, then you ACT on them.
    (meow-normal-define-key
     ;; === EXPAND (numeric) ===
     ;; After a selection, press 1-9 to expand/contract the Nth occurrence.
     ;; E.g., press w to select a word, then 3 to extend selection to 3 words.
     '("0" . meow-expand-0)
     '("9" . meow-expand-9)
     '("8" . meow-expand-8)
     '("7" . meow-expand-7)
     '("6" . meow-expand-6)
     '("5" . meow-expand-5)
     '("4" . meow-expand-4)
     '("3" . meow-expand-3)
     '("2" . meow-expand-2)
     '("1" . meow-expand-1)
     '("-" . negative-argument)

     ;; === SELECTION MODIFIERS ===
     '(";" . meow-reverse)              ; Flip selection direction (like Kakoune's ';')
     '("," . meow-inner-of-thing)       ; Select INNER of a thing (word, paren, etc.)
     '("." . meow-bounds-of-thing)      ; Select BOUNDS of a thing (including delimiters)
     '("[" . meow-beginning-of-thing)   ; Select from point to BEGINNING of thing
     '("]" . meow-end-of-thing)         ; Select from point to END of thing

     ;; === ENTER INSERT MODE ===
     '("a" . meow-append)               ; Insert after selection (like Vim's a)
     '("A" . meow-open-below)           ; Open line below and insert
     '("i" . meow-insert)               ; Insert before selection (like Vim's i)
     '("I" . meow-open-above)           ; Open line above and insert

     ;; === WORD/SYMBOL MOTIONS ===
     ;; These SELECT as they move — you always see what you've got.
     '("b" . meow-back-word)            ; Select backward one word
     '("B" . meow-back-symbol)          ; Select backward one symbol
     '("e" . meow-next-word)            ; Select forward one word (end)
     '("E" . meow-next-symbol)          ; Select forward one symbol
     '("w" . meow-mark-word)            ; Select current word
     '("W" . meow-mark-symbol)          ; Select current symbol

     ;; === CHARACTER MOTIONS ===
     '("f" . meow-find)                 ; Find next char (like Vim's f)
     '("t" . meow-till)                 ; Select till char (like Vim's t)

     ;; === LINE MOTIONS ===
     '("h" . meow-left)                 ; ← (with selection)
     '("j" . meow-next)                 ; ↓
     '("k" . meow-prev)                 ; ↑
     '("l" . meow-right)                ; →
     '("H" . meow-left-expand)          ; ← extending selection
     '("J" . meow-next-expand)          ; ↓ extending selection
     '("K" . meow-prev-expand)          ; ↑ extending selection
     '("L" . meow-right-expand)         ; → extending selection

     ;; === ACTIONS (operate on selection) ===
     '("c" . meow-change)               ; Delete selection and enter INSERT
     '("d" . meow-delete)               ; Delete selection
     '("D" . meow-backward-delete)      ; Delete backward
     '("s" . meow-kill)                 ; Kill (cut) selection to kill-ring
     '("r" . meow-replace)              ; Replace selection with killed text
     '("R" . meow-swap-grab)            ; Swap selection with grab register
     '("u" . meow-undo)                 ; Undo
     '("U" . meow-undo-in-selection)    ; Undo within selection only
     '("y" . meow-save)                 ; Yank (copy) selection to kill-ring
     '("p" . meow-yank)                 ; Paste from kill-ring
     '("Y" . meow-sync-grab)            ; Sync grab register

     ;; === SEARCH ===
     '("n" . meow-search)               ; Search using the last selection as pattern
     ;; Workflow: select a word with w, then n to find next occurrence.
     ;; Much more intuitive than / in Vim — you SEE what you're searching for.

     ;; === SELECTION MANIPULATION ===
     '("o" . meow-block)                ; Select current block (parens, brackets, etc.)
     '("O" . meow-to-block)             ; Select to matching block delimiter
     '("m" . meow-join)                 ; Join selection (for BEACON mode)
     '("x" . meow-line)                 ; Select current line
     '("X" . meow-goto-line)            ; Go to line number
     '("z" . meow-pop-selection)        ; Pop back to previous selection
     '("Z" . meow-pop-all-selection)    ; Pop all selections
     '("G" . meow-grab)                 ; Grab — save selection for later operations
     '("g" . meow-cancel-selection)     ; Cancel current selection
     '("q" . meow-quit)                 ; Quit / close window

     ;; === MISC ===
     '("&" . meow-query-replace)        ; Query replace (like M-%)
     '("%" . meow-query-replace-regexp) ; Query replace with regex

     ;; === AVY (jump anywhere) ===
     '("'" . avy-goto-char-timer)       ; Type a char, pick the visible match

     ;; === EXPAND / CONTRACT SELECTION ===
     ;; v/V grow or shrink the selection by one semantic unit at a time.
     ;; word → sexp → defun → block — perfect for select-then-act.
     '("v" . er/expand-region)          ; Grow selection outward
     '("V" . er/contract-region)        ; Shrink selection back

     '("<escape>" . ignore)))           ; ESC does nothing (prevents accidents)

  ;; Call the setup function to register all keybindings
  (meow-setup)

  ;; --- Cursor appearance per state ---
  ;; Visual feedback for which state you're in.
  ;; Box = NORMAL, bar = INSERT, hollow = MOTION
  (setq meow-cursor-type-normal 'box)
  (setq meow-cursor-type-insert '(bar . 2))
  (setq meow-cursor-type-motion 'hollow)

  ;; Activate meow globally
  (meow-global-mode 1))


;;; ============================================================================
;;; SECTION 4: Theme & Visual Polish
;;; ============================================================================
;; Noctalia is a wallpaper-derived palette shared across this dotfiles repo
;; (starship, tmux, niri-shell). The theme file lives under emacs/themes/ in
;; the same repo and is loaded from there directly — no MELPA package.

(add-to-list 'custom-theme-load-path
             (expand-file-name "themes" user-emacs-directory))
(load-theme 'noctalia :no-confirm)

;; Doom Modeline: the modeline (status bar) from Doom Emacs, extracted as a
;; standalone package. Shows buffer name, git branch, LSP status, etc.
;; Much prettier than the default modeline.
(use-package doom-modeline
  :init (doom-modeline-mode 1)
  :custom
  (doom-modeline-height 30)
  (doom-modeline-bar-width 4)
  (doom-modeline-buffer-file-name-style 'truncate-upto-project))

;; Nerd Icons: icon support used by doom-modeline, dashboard, and others.
;; After first install, run M-x nerd-icons-install-fonts once.
(use-package nerd-icons)

;; Dashboard: a startup screen showing recent files, projects, and bookmarks.
;; Much nicer than an empty scratch buffer for orientation.
(use-package dashboard
  :after nerd-icons
  :config
  (setq dashboard-banner-logo-title "Welcome back, Wintermute")
  (setq dashboard-startup-banner 'logo)
  (setq dashboard-center-content t)
  (setq dashboard-display-icons-p t)
  (setq dashboard-icon-type 'nerd-icons)
  (setq dashboard-set-heading-icons t)
  (setq dashboard-set-file-icons t)
  (setq dashboard-items '((recents  . 8)
                           (projects . 5)
                           (bookmarks . 3)))
  (dashboard-setup-startup-hook))

;; Rainbow Delimiters: color-code nested parentheses/brackets/braces.
;; Invaluable for Lisp, but useful in any language with nesting.
(use-package rainbow-delimiters
  :hook (prog-mode . rainbow-delimiters-mode))


;;; ============================================================================
;;; SECTION 5: Completion Framework (Vertico Stack)
;;; ============================================================================
;; This is the "minibuffer completion" stack — it governs how you interact with
;; M-x commands, file finding, buffer switching, searching, etc.
;;
;; The architecture is intentionally modular:
;;   vertico    → renders the vertical completion list in the minibuffer
;;   orderless  → matching algorithm (type words in any order, fuzzy matching)
;;   marginalia → annotations next to each candidate (docstrings, file info)
;;   consult    → enhanced versions of built-in commands (search, goto-line, etc.)
;;   embark     → "act on this candidate" without leaving the minibuffer
;;
;; Together they replace Helm or Ivy with something lighter and more composable.

(use-package vertico
  :init (vertico-mode)
  :custom
  (vertico-count 15)              ; Show 15 candidates
  (vertico-resize nil)            ; Don't resize the minibuffer
  (vertico-cycle t))              ; Wrap around at top/bottom

(use-package orderless
  :custom
  ;; This is where you define your matching style. `orderless-flex' gives you
  ;; fuzzy matching (e.g., "fb" matches "find-buffer"). The `basic' style is
  ;; a fallback for compatibility with some completion functions.
  (completion-styles '(orderless basic))
  (completion-category-overrides '((file (styles basic partial-completion)))))

(use-package marginalia
  :init (marginalia-mode))

(use-package consult
  :bind
  ;; These replace built-in commands with enhanced versions:
  ("C-s"     . consult-line)          ; Search current buffer (replaces isearch)
  ("C-x b"   . consult-buffer)        ; Switch buffer with preview
  ("C-x r b" . consult-bookmark)      ; Bookmarks with preview
  ("M-g g"   . consult-goto-line)     ; Go to line with preview
  ("M-g M-g" . consult-goto-line)
  ("M-s r"   . consult-ripgrep)       ; Search project with ripgrep
  ("M-s f"   . consult-find)          ; Find file by name in project
  ("M-y"     . consult-yank-pop)      ; Browse kill ring (clipboard history)
  :config
  ;; Use ripgrep for searching (much faster than grep). Install: apt install ripgrep
  (setq consult-ripgrep-args
        "rg --null --line-buffered --color=never --max-columns=1000 --path-separator / --smart-case --no-heading --with-filename --line-number --search-zip"))

(use-package embark
  :bind
  ("C-."   . embark-act)             ; Act on current candidate
  ("C-;"   . embark-dwim)            ; Do What I Mean — smart default action
  ("C-h B" . embark-bindings))        ; Show all bindings for current context

;; Integration between embark and consult (makes embark actions work in
;; consult's preview buffers). A small glue package.
(use-package embark-consult
  :after (embark consult)
  :hook (embark-collect-mode . consult-preview-at-point-mode))


;;; ============================================================================
;;; SECTION 6: In-Buffer Completion (Corfu Stack)
;;; ============================================================================
;; Corfu handles completion INSIDE buffers (like code completion popups).
;; It's the modern replacement for company-mode: lighter, uses Emacs's native
;; `completion-at-point-functions' (capf) API, and integrates with eglot.
;;
;; Cape provides additional "completion backends" — sources of completions
;; like file paths, dabbrev (words from open buffers), etc.

(use-package corfu
  :init (global-corfu-mode)
  :custom
  (corfu-auto t)                  ; Popup appears automatically
  (corfu-auto-delay 0.2)         ; ...after 0.2s of idle time
  (corfu-auto-prefix 2)          ; ...after typing 2 characters
  (corfu-cycle t)                 ; Wrap around candidate list
  (corfu-preselect 'prompt)       ; Don't preselect first candidate
  (corfu-quit-no-match t))        ; Dismiss if no matches

(use-package cape
  :init
  ;; add-hook prepends, so add in reverse of desired try-order.
  ;; Result: dabbrev (words from open buffers) is tried before file paths.
  (add-hook 'completion-at-point-functions #'cape-file)     ; tried second
  (add-hook 'completion-at-point-functions #'cape-dabbrev)) ; tried first


;;; ============================================================================
;;; SECTION 7: Which-Key (Keybinding Discovery)
;;; ============================================================================
;; This is one of the most important packages for LEARNING Emacs.
;; After pressing any prefix key (C-x, C-c, etc.), which-key pops up a panel
;; showing all available continuations. It turns Emacs's keybinding system
;; from "memorize everything" to "explore and discover."

(use-package which-key
  :init (which-key-mode)
  :custom
  (which-key-idle-delay 0.3)                        ; Show after 0.3s
  (which-key-idle-secondary-delay 0.05)             ; Nearly instant on subsequent keys
  (which-key-separator " → ")
  (which-key-add-column-padding 1)
  (which-key-max-description-length 36)
  (which-key-sort-order 'which-key-key-order-alpha) ; Alphabetical — easier to scan
  (which-key-show-early-on-C-h t)                   ; C-h mid-prefix shows immediately
  (which-key-use-C-h-commands t))


;;; ============================================================================
;;; SECTION 7b: Avy (Jump to Any Visible Position)
;;; ============================================================================
;; Avy is visual point teleportation. You see text on screen — type its first
;; character (or two), avy overlays short labels on every match, and you press
;; the label to warp there instantly. Faster than counting lines for relative
;; jumps and faster than isearch for single-location hops.
;;
;; Integrates perfectly with meow: after jumping, selection state is preserved.
;; Jump to a word, then immediately act on it (d, c, y, etc.).
;;
;; In MEOW NORMAL mode:
;;   '             — avy-goto-char-timer (type a char, pick the label)
;;   SPC '         — avy-goto-line (labeled lines across all windows)
;;
;; Global fallbacks (work in INSERT and anywhere else):
;;   C-'           — avy-goto-char-timer
;;   M-'           — avy-goto-line

(use-package avy
  :custom
  (avy-timeout-seconds 0.3)     ; Pause before showing matches after first char
  (avy-style 'at-full)          ; Full label overlay — clearest visual
  (avy-background t)            ; Dim non-match text so labels pop
  (avy-single-candidate-jump t) ; Auto-jump when there's only one candidate
  (avy-all-windows t)           ; Jump across all visible windows, not just current
  :bind
  ("C-'" . avy-goto-char-timer)
  ("M-'" . avy-goto-line))


;;; ============================================================================
;;; SECTION 8: Helpful (Better Help Buffers)
;;; ============================================================================
;; Emacs's built-in help system is already great, but Helpful makes it better:
;; shows source code, references, all keybindings for a function, etc.
;; Use C-h f (describe-function), C-h v (describe-variable), C-h k (describe-key).

(use-package helpful
  :bind
  ([remap describe-function] . helpful-callable)  ; C-h f
  ([remap describe-variable] . helpful-variable)  ; C-h v
  ([remap describe-key]      . helpful-key)        ; C-h k
  ("C-h F"                   . helpful-function)   ; Only functions (not macros)
  ("C-h C"                   . helpful-command))    ; Only interactive commands


;;; ============================================================================
;;; SECTION 9: Programming — LSP, Tree-Sitter, and Friends
;;; ============================================================================
;; LSP (Language Server Protocol) is the standard way editors talk to language-
;; specific tooling. Eglot is Emacs's built-in LSP client (since Emacs 29).
;; It's simpler and lighter than lsp-mode. For each language, you install an
;; external language server binary that eglot talks to.
;;
;; Tree-sitter provides fast, incremental, concrete syntax trees for source
;; code. Emacs 29+ has built-in tree-sitter support via `treesit'. It gives
;; much better syntax highlighting and structural navigation than regex-based
;; font-lock. You need grammar libraries installed for each language.
;;
;; Install language servers:
;;   Python:  pip install python-lsp-server --break-system-packages
;;             (or use pylsp from your distro, or ruff's built-in LSP)
;;   Rust:    rustup component add rust-analyzer
;;   C/C++:   apt install clangd
;;   Go:      go install golang.org/x/tools/gopls@latest
;;   JS/TS:   npm install -g typescript-language-server typescript
;;   Bash:    npm install -g bash-language-server
;;
;; Install tree-sitter grammars:
;;   M-x treesit-install-language-grammar  (interactive, per-language)
;;   Or see `treesit-language-source-alist' below for batch setup.

;; --- Eglot (LSP) ---
(use-package eglot
  :ensure nil                         ; Built-in, no need to install
  :hook
  ;; Start eglot automatically when opening these file types.
  ;; Add/remove languages as needed.
  ((python-mode     . eglot-ensure)
   (python-ts-mode  . eglot-ensure)
   (rust-mode       . eglot-ensure)
   (rust-ts-mode    . eglot-ensure)
   (c-mode          . eglot-ensure)
   (c-ts-mode       . eglot-ensure)
   (c++-mode        . eglot-ensure)
   (c++-ts-mode     . eglot-ensure)
   (js-mode         . eglot-ensure)
   (js-ts-mode      . eglot-ensure)
   (typescript-mode . eglot-ensure)
   (typescript-ts-mode . eglot-ensure)
   (bash-ts-mode    . eglot-ensure)
   (sh-mode         . eglot-ensure))
  :custom
  ;; Performance: don't log every LSP message (noisy and slow)
  (eglot-events-buffer-size 0)
  ;; Shutdown the LSP server when the last buffer for that project is closed
  (eglot-autoshutdown t))

;; --- Tree-Sitter Grammar Sources ---
;; This tells Emacs where to download grammar libraries from.
;; After setting this, run M-x treesit-install-language-grammar for each one,
;; or evaluate the `mapc' form below to install them all at once.
(setq treesit-language-source-alist
      '((python     "https://github.com/tree-sitter/tree-sitter-python")
        (javascript "https://github.com/tree-sitter/tree-sitter-javascript")
        (typescript "https://github.com/tree-sitter/tree-sitter-typescript"
                    "master" "typescript/src")
        (tsx        "https://github.com/tree-sitter/tree-sitter-typescript"
                    "master" "tsx/src")
        (rust       "https://github.com/tree-sitter/tree-sitter-rust")
        (c          "https://github.com/tree-sitter/tree-sitter-c")
        (cpp        "https://github.com/tree-sitter/tree-sitter-cpp")
        (bash       "https://github.com/tree-sitter/tree-sitter-bash")
        (json       "https://github.com/tree-sitter/tree-sitter-json")
        (toml       "https://github.com/tree-sitter-grammars/tree-sitter-toml")
        (yaml       "https://github.com/tree-sitter-grammars/tree-sitter-yaml")
        (html       "https://github.com/tree-sitter/tree-sitter-html")
        (css        "https://github.com/tree-sitter/tree-sitter-css")
        (elisp      "https://github.com/Wilfred/tree-sitter-elisp")
        (dockerfile "https://github.com/camdencheek/tree-sitter-dockerfile")))

;; Uncomment and evaluate (C-x C-e at end of form) to install all grammars:
;; (mapc #'treesit-install-language-grammar
;;       (mapcar #'car treesit-language-source-alist))

;; Remap traditional modes to tree-sitter modes where available.
;; This makes Emacs automatically use the -ts-mode variant when the grammar
;; is installed, giving you better highlighting and structural editing.
(setq major-mode-remap-alist
      '((python-mode     . python-ts-mode)
        (javascript-mode . js-ts-mode)
        (typescript-mode . typescript-ts-mode)
        (json-mode       . json-ts-mode)
        (css-mode        . css-ts-mode)
        (c-mode          . c-ts-mode)
        (c++-mode        . c++-ts-mode)
        (sh-mode         . bash-ts-mode)
        (yaml-mode       . yaml-ts-mode)
        (toml-mode       . toml-ts-mode)))

;; --- Flymake (Diagnostics) ---
;; Flymake is the built-in diagnostic framework. Eglot feeds LSP diagnostics
;; into it. You'll see error/warning indicators in the fringe (left margin).
(use-package flymake
  :ensure nil
  :hook (prog-mode . flymake-mode)
  :bind (:map flymake-mode-map
         ("M-n" . flymake-goto-next-error)     ; Jump to next error
         ("M-p" . flymake-goto-prev-error)))    ; Jump to previous error


;;; ============================================================================
;;; SECTION 9b: Lisp Development — CIDER & SLIME
;;; ============================================================================
;; Emacs is the native environment for Lisp. Two separate REPL integrations:
;;
;;   CIDER — Clojure Interactive Development Environment that Rocks.
;;     Connects to a running nREPL and gives you inline eval, a debugger,
;;     test runner, stacktraces, and documentation lookup all inside Emacs.
;;     Start with M-x cider-jack-in inside a Clojure project.
;;     Key bindings in clojure-mode:
;;       C-c C-c   — eval current defun (most used)
;;       C-c C-e   — eval sexp before point (shows result inline)
;;       C-c C-k   — load (compile) entire buffer
;;       C-c C-z   — switch to REPL
;;       C-c C-d d — lookup documentation for symbol at point
;;       C-c M-t n — toggle namespace tracing (for debugging)
;;       C-c C-t t — run test at point
;;       C-c C-t n — run all tests in namespace
;;
;;   SLIME — Superior Lisp Interaction Mode for Emacs.
;;     The classic Common Lisp environment. Connects to an SBCL (or other
;;     CL implementation) image over a socket. The image stays alive between
;;     sessions — you build up a running Lisp, not just edit files.
;;     Install SBCL: emerge dev-lisp/sbcl  /  pacman -S sbcl
;;     slime-quicklisp (below) also wants Quicklisp loaded from ~/.sbclrc
;;     (see sbcl/sbclrc in this repo).
;;     Start with M-x slime.
;;     Key bindings in lisp-mode:
;;       C-c C-c   — compile defun at point
;;       C-c C-k   — compile and load file
;;       C-c C-e   — eval sexp before point
;;       C-c C-z   — switch to SLIME REPL
;;       C-c C-d d — describe symbol (documentation)
;;       M-.       — jump to definition
;;       M-,       — jump back
;;
;; PAREDIT: structural S-expression editing. Keeps parentheses balanced
;; automatically so you can never accidentally create unmatched parens.
;;   M-(    — wrap sexp with parens
;;   C-)    — slurp (pull next sexp into current list)
;;   C-(    — barf (push last sexp out of current list)
;;   M-s    — splice (remove surrounding parens)
;;   M-r    — raise sexp (replace parent with this sexp)

;; --- Clojure / CIDER ---
(use-package clojure-mode
  :mode (("\\.clj\\'"  . clojure-mode)
         ("\\.cljs\\'" . clojurescript-mode)
         ("\\.cljc\\'" . clojurec-mode)
         ("\\.edn\\'"  . clojure-mode)))

(use-package cider
  :after clojure-mode
  :hook
  ((clojure-mode       . cider-mode)
   (clojurescript-mode . cider-mode)
   (clojurec-mode      . cider-mode))
  :custom
  (cider-repl-display-help-banner nil)
  (cider-repl-pop-to-buffer-on-connect 'display-only)
  (cider-show-error-buffer 'only-in-repl)
  (cider-auto-select-error-buffer nil)
  (cider-repl-history-file
   (expand-file-name "cider-repl-history" user-emacs-directory))
  (cider-eldoc-display-for-symbol-at-point t))

;; --- Common Lisp / SLIME ---
(use-package slime
  :config
  ;; Set in :config rather than :custom: SLIME defines this variable itself
  ;; when it loads, which would reset a :custom value back to "lisp".
  (setq inferior-lisp-program "sbcl")
  ;; slime-fancy bundles the most useful contribs: completion, arglist
  ;; display, autodoc, REPL, inspector, and more.
  ;; slime-asdf: ASDF system loading from within SLIME.
  ;; slime-quicklisp: install libraries via Quicklisp from within SLIME.
  (slime-setup '(slime-fancy slime-asdf slime-quicklisp)))

;; --- One set of Lisp keys for every Lisp: SPC l ---
;; CIDER and SLIME each ship their own C-c C-… bindings, and they don't
;; quite line up (C-c C-c compiles in SLIME but evals in CIDER, docs live
;; under different keys, etc.). This adds a single prefix, C-c l, whose
;; keys do the same job in Clojure, Common Lisp and Emacs Lisp: each key
;; picks the CIDER, SLIME or built-in command based on the major mode.
;;
;; Meow looks leader keys up in C-c (`mode-specific-map'), so in NORMAL
;; state SPC l e runs C-c l e. Only plain letters are bound here — meow
;; tries C-c l C-e first and falls back to C-c l e when that's unbound.

(defun my/lisp-dispatch (clojure common-lisp elisp)
  "Run the CLOJURE, COMMON-LISP or ELISP command, chosen by major mode.
A nil command means there's no equivalent for that Lisp."
  (let ((cmd (cond ((derived-mode-p 'clojure-mode 'cider-repl-mode) clojure)
                   ((derived-mode-p 'lisp-mode 'slime-repl-mode) common-lisp)
                   ((derived-mode-p 'emacs-lisp-mode 'lisp-interaction-mode
                                    'inferior-emacs-lisp-mode)
                    elisp))))
    (if cmd
        (call-interactively cmd)
      (user-error "No Lisp command for this key in %s" major-mode))))

(defmacro my/define-lisp-command (name doc clojure common-lisp elisp)
  "Define NAME as a command that dispatches via `my/lisp-dispatch'."
  `(defun ,name ()
     ,doc
     (interactive)
     (my/lisp-dispatch ,clojure ,common-lisp ,elisp)))

;;                       name                   doc
;;                       CIDER                  SLIME                    Emacs Lisp
(my/define-lisp-command my/lisp-start          "Start or connect to a REPL."
                        #'cider-jack-in-clj    #'slime                  #'ielm)
(my/define-lisp-command my/lisp-repl           "Switch to the REPL."
                        #'cider-switch-to-repl-buffer #'slime-switch-to-output-buffer #'ielm)
(my/define-lisp-command my/lisp-quit           "Quit the REPL."
                        #'cider-quit           #'slime-quit-lisp        nil)
(my/define-lisp-command my/lisp-eval-last-sexp "Eval the sexp before point."
                        #'cider-eval-last-sexp #'slime-eval-last-expression #'eval-last-sexp)
(my/define-lisp-command my/lisp-eval-defun     "Eval/compile the top-level form at point."
                        #'cider-eval-defun-at-point #'slime-compile-defun #'eval-defun)
(my/define-lisp-command my/lisp-eval-region    "Eval the region."
                        #'cider-eval-region    #'slime-eval-region      #'eval-region)
(my/define-lisp-command my/lisp-load-buffer    "Load/compile the whole buffer."
                        #'cider-load-buffer    #'slime-compile-and-load-file #'eval-buffer)
(my/define-lisp-command my/lisp-pprint         "Eval the sexp before point and pretty-print it."
                        #'cider-pprint-eval-last-sexp #'slime-pprint-eval-last-expression #'pp-eval-last-sexp)
(my/define-lisp-command my/lisp-macroexpand    "Macroexpand the form at point once."
                        #'cider-macroexpand-1  #'slime-macroexpand-1    #'pp-macroexpand-last-sexp)
(my/define-lisp-command my/lisp-doc            "Show documentation for the symbol at point."
                        #'cider-doc            #'slime-describe-symbol  #'helpful-at-point)
(my/define-lisp-command my/lisp-inspect        "Inspect a value."
                        #'cider-inspect-last-sexp #'slime-inspect       nil)
(my/define-lisp-command my/lisp-find-definition "Jump to the definition of the symbol at point."
                        #'xref-find-definitions #'slime-edit-definition #'xref-find-definitions)
(my/define-lisp-command my/lisp-go-back        "Jump back from a definition."
                        #'xref-go-back         #'slime-pop-find-definition-stack #'xref-go-back)
(my/define-lisp-command my/lisp-test           "Run the test at point."
                        #'cider-test-run-test  nil                      nil)
(my/define-lisp-command my/lisp-test-ns        "Run all tests in the namespace."
                        #'cider-test-run-ns-tests nil                   nil)

(defvar-keymap my/lisp-map
  :doc "SPC l / C-c l: the same Lisp keys for CIDER, SLIME and Emacs Lisp."
  :prefix 'my/lisp-map
  "j" #'my/lisp-start
  "z" #'my/lisp-repl
  "q" #'my/lisp-quit
  "e" #'my/lisp-eval-last-sexp
  "d" #'my/lisp-eval-defun
  "r" #'my/lisp-eval-region
  "b" #'my/lisp-load-buffer
  "p" #'my/lisp-pprint
  "m" #'my/lisp-macroexpand
  "k" #'my/lisp-doc
  "i" #'my/lisp-inspect
  "." #'my/lisp-find-definition
  "," #'my/lisp-go-back
  "t" #'my/lisp-test
  "T" #'my/lisp-test-ns)

(keymap-set mode-specific-map "l" 'my/lisp-map)
(with-eval-after-load 'which-key
  (which-key-add-key-based-replacements "C-c l" "lisp"))

;; --- Paredit: structural S-expression editing ---
;; Essential for all Lisp modes. Keeps parens balanced and gives you
;; slurp/barf/splice/raise operations for reshaping code structure.
(use-package paredit
  :hook
  ((emacs-lisp-mode    . paredit-mode)
   (lisp-mode          . paredit-mode)
   (slime-repl-mode    . paredit-mode)
   (clojure-mode       . paredit-mode)
   (clojurescript-mode . paredit-mode)
   (cider-repl-mode    . paredit-mode)
   (scheme-mode        . paredit-mode))
  :config
  ;; Paredit handles paren insertion structurally; electric-pair would double
  ;; up and fight it. Turn electric-pair off locally wherever paredit lives.
  (add-hook 'paredit-mode-hook
            (lambda () (electric-pair-local-mode -1))))

;; --- Emacs Lisp: eldoc, flymake, and personal functions ---
;; Eldoc shows a function's signature in the echo area as you type.
;; Flymake is already enabled for all prog-modes (Section 9); elisp buffers
;; get byte-compile and checkdoc diagnostics from it.
(use-package elisp-mode
  :ensure nil
  :hook ((emacs-lisp-mode . eldoc-mode)
         (emacs-lisp-mode . flymake-mode))
  :custom
  (eldoc-idle-delay 0.2))

;; Emacs 30+ refuses to run elisp flymake backends on "untrusted" buffers.
;; Trust files under the config dir; *scratch* has no file so stays untrusted.
(add-to-list 'trusted-content (abbreviate-file-name user-emacs-directory))

;; Personal functions live in my-functions.el. Evaluate a defun there with
;; C-M-x, or reload the whole file with M-x load-file.
(load (expand-file-name "my-functions.el" user-emacs-directory) 'noerror)


;;; ============================================================================
;;; SECTION 10: Magit (Git Interface)
;;; ============================================================================
;; Magit is often cited as the single best reason to use Emacs. It provides a
;; complete, keyboard-driven Git interface that makes complex Git operations
;; intuitive. It doesn't just run git commands — it gives you a transient-based
;; UI where you compose operations from menus.
;;
;; Usage:
;;   C-x g       — open Magit status (your main entry point)
;;   In status:
;;     s          — stage hunk/file       u — unstage
;;     c c        — commit                P p — push
;;     F p        — pull                  b b — switch branch
;;     l l        — log                   d d — diff
;;     ? or h     — help / all keybindings

(use-package magit
  :bind ("C-x g" . magit-status))

;; diff-hl: show git diff indicators in the fringe (gutter).
;; Green = added, red = deleted, blue = modified. Like VS Code's gutter marks.
(use-package diff-hl
  :hook
  ((prog-mode  . diff-hl-mode)
   (text-mode  . diff-hl-mode)
   (dired-mode . diff-hl-dired-mode)
   (magit-pre-refresh  . diff-hl-magit-pre-refresh)
   (magit-post-refresh . diff-hl-magit-post-refresh)))


;;; ============================================================================
;;; SECTION 11: Project Management
;;; ============================================================================
;; `project.el' is Emacs's built-in project management. It auto-detects
;; projects by looking for .git directories (or other VCS markers).
;;
;; Key bindings (all under C-x p prefix):
;;   C-x p f   — find file in project
;;   C-x p g   — grep in project
;;   C-x p b   — switch to project buffer
;;   C-x p p   — switch project
;;   C-x p !   — run shell command in project root
;;   C-x p D   — dired in project root

;; No configuration needed — project.el is built-in and works with the
;; vertico/consult stack automatically. consult-ripgrep (M-s r) also
;; searches the current project by default.


;;; ============================================================================
;;; SECTION 12: Snippets
;;; ============================================================================
;; YASnippet is a template/snippet system. Type an abbreviation and expand it
;; into a template with TAB. Useful for boilerplate: "def" → full function
;; skeleton, "for" → for loop, etc.

(use-package yasnippet
  :hook (prog-mode . yas-minor-mode))

;; The community snippet collection — hundreds of snippets for many languages.
(use-package yasnippet-snippets
  :after yasnippet)


;;; ============================================================================
;;; SECTION 13: Quality of Life
;;; ============================================================================

;; --- Treemacs: file tree sidebar ---
;; A file explorer panel like VS Code's sidebar. Toggle with M-0.
(use-package treemacs
  :bind ("M-0" . treemacs-select-window)
  :custom
  (treemacs-width 30)
  (treemacs-is-never-other-window t))

;; --- Indent Guides ---
;; Show vertical lines at indentation levels. Especially useful for Python
;; where indentation IS syntax.
(use-package indent-bars
  :hook (prog-mode . indent-bars-mode)
  :custom
  (indent-bars-treesit-support t)
  (indent-bars-no-descend-string t)
  (indent-bars-width-frac 0.15))

;; --- Pulsar: pulse the current line after jumping ---
;; Visual feedback when you jump somewhere (goto-line, search hit, etc.)
;; Helps keep your eye on where point landed.
(use-package pulsar
  :init (pulsar-global-mode 1)
  :custom
  (pulsar-pulse t)
  (pulsar-delay 0.05)
  (pulsar-iterations 10))

;; --- Breadcrumb / context in headerline ---
;; Show the current function/class you're in at the top of the buffer.
;; Built into Emacs (via `which-function-mode'), but we use the more
;; visual built-in `breadcrumb-mode' if available (Emacs 30+), otherwise
;; fall back to which-function.
(which-function-mode 1)

;; --- editorconfig: respect .editorconfig files ---
;; Many projects define their formatting preferences in .editorconfig.
;; This package makes Emacs honor those settings automatically.
(use-package editorconfig
  :config (editorconfig-mode 1))

;; --- Expand Region: semantic selection expansion/contraction ---
;; In MEOW NORMAL mode: v expands selection by one semantic unit,
;; V contracts it. word → sexp → defun → block → buffer.
;; Especially powerful in Lisp buffers where sexp boundaries are meaningful.
(use-package expand-region)

;; --- Move-text: move lines up/down ---
;; Like Alt+Up/Down in VS Code.
(use-package move-text
  :bind
  ("M-<up>"   . move-text-up)
  ("M-<down>" . move-text-down))


;;; ============================================================================
;;; SECTION 14: Org Mode
;;; ============================================================================
;; Org-mode is Emacs's killer app for notes, TODOs, literate programming,
;; and documentation. Everything below revolves around a single directory,
;; `org-directory', which holds all your org files.
;;
;; THE THREE FILES:
;;   todo.org    — tasks captured with `C-c c t', shown in the agenda
;;   notes.org   — freeform notes captured with `C-c c n'
;;   journal.org — dated entries captured with `C-c c j', newest date on top
;;
;; KEY ENTRY POINTS:
;;   C-c a   — org-agenda: your task dashboard (today, this week, all TODOs)
;;   C-c c   — org-capture: jot something down from anywhere without
;;             switching context, then get thrown right back to what you
;;             were doing
;;   C-c L   — org-store-link: remember the current location (file, buffer
;;             position, or heading) so you can C-c C-l to insert a link to
;;             it later, e.g. from a TODO back to the code you were reading
;;
;; INSIDE AN ORG BUFFER:
;;   TAB          — cycle visibility of the heading at point
;;   S-TAB        — cycle visibility of the whole buffer
;;   M-RET        — insert new heading/item at the same level
;;   C-c C-t      — cycle TODO state (TODO -> DONE -> none)
;;   C-c C-s      — schedule (adds a date the agenda uses)
;;   C-c C-d      — set deadline
;;   C-c C-c      — execute code block at point (with confirmation, see below)
;;   C-c C-x C-l  — remember: M-x org-latex-preview-buffer, previews LaTeX
;;
;; SAFETY: `org-confirm-babel-evaluate' is left at its default (t), so Emacs
;; asks before running any code block. Org files can embed executable code —
;; this stops a random .org file you open from running code without asking.

(use-package org
  :ensure nil                          ; Built-in
  :bind
  ("C-c a" . org-agenda)
  ("C-c c" . org-capture)
  ("C-c L" . org-store-link)   ; C-c l is the Lisp prefix (Section 9b)
  :custom
  (org-directory "~/org/")
  (org-agenda-files (list org-directory))
  (org-startup-indented t)             ; Visually indent headings
  (org-hide-leading-stars t)           ; Clean heading display
  (org-return-follows-link t)          ; Enter follows links
  (org-src-fontify-natively t)         ; Syntax highlighting in code blocks
  (org-src-tab-acts-natively t)        ; TAB works in code blocks
  ;; Capture templates: `%?' is where point lands, `%U' inserts an inactive
  ;; timestamp, `%a' inserts a link back to where you invoked capture from.
  (org-capture-templates
   '(("t" "Todo" entry (file+headline "todo.org" "Tasks")
      "* TODO %?\n  %U\n  %a")
     ("n" "Note" entry (file+headline "notes.org" "Notes")
      "* %?\n  %U\n  %a")
     ("j" "Journal" entry (file+olp+datetree "journal.org")
      "* %U %?")))
  :config
  ;; Create the org directory on first run so capture doesn't choke on a
  ;; missing target directory.
  (unless (file-directory-p org-directory)
    (make-directory org-directory t))
  ;; Languages you can execute from a code block with `C-c C-c'. Add more
  ;; (e.g. (js . t)) as you need them — the symbol matches the block's
  ;; language tag, e.g. #+begin_src python.
  (org-babel-do-load-languages
   'org-babel-load-languages
   '((emacs-lisp . t)
     (python     . t)
     (shell      . t))))

;; --- Org Modern: cleaner visual rendering ---
;; Replaces the raw `**** ' stars, `[#A]' priority cookies, and `|---|' table
;; syntax with tidier Unicode equivalents. Purely cosmetic — the underlying
;; file is still plain text.
(use-package org-modern
  :hook (org-mode . org-modern-mode))


;;; ============================================================================
;;; SECTION 15: Custom Keybindings
;;; ============================================================================
;; A few extra keybindings that don't fit elsewhere.

;; Kill current buffer without confirmation (instead of C-x k then RET)
(global-set-key (kbd "C-x k") 'kill-current-buffer)

;; Open a terminal inside Emacs. `eat' (Emulate A Terminal) is a pure-elisp
;; terminal emulator — no native compilation needed (unlike vterm). It's the
;; modern replacement for ansi-term and integrates with shell sessions.
(use-package eat
  :bind ("C-c t" . eat))

;; Quick window management
(global-set-key (kbd "M-o") 'other-window)        ; Faster than C-x o

;; Font size adjustment (C-+ to increase, C-- to decrease)
(global-set-key (kbd "C-=") 'text-scale-increase)
(global-set-key (kbd "C--") 'text-scale-decrease)
;; text-scale-set takes a numeric arg; bare binding wouldn't pass one.
(global-set-key (kbd "C-0") (lambda () (interactive) (text-scale-set 0)))


;;; ============================================================================
;;; SECTION 16: Keep .emacs.d Clean
;;; ============================================================================
;; By default Emacs scatters state files all over ~/.emacs.d. This puts them
;; in a single subdirectory so your config stays clean.

(setq custom-file (expand-file-name "custom.el" user-emacs-directory))
(when (file-exists-p custom-file)
  (load custom-file 'noerror))

;; Put all auto-generated state in a subdirectory
(setq backup-directory-alist `(("." . ,(expand-file-name "backups" user-emacs-directory))))
(setq auto-save-file-name-transforms
      `((".*" ,(expand-file-name "auto-save/" user-emacs-directory) t)))


;;; ============================================================================
;;; Cheat Sheet
;;; ============================================================================
;; Run M-x meow-tutor for an interactive tutorial inside Emacs!
;; Run M-x meow-cheatsheet for a visual keyboard layout reference.
;; Remember: which-key shows available bindings after any prefix key!
;;
;;  MEOW — MODAL EDITING (the Kakoune way: select → act)
;;
;;    States:
;;      NORMAL     — navigation/selection (box cursor)
;;      INSERT     — typing text (bar cursor, all Emacs bindings work)
;;      MOTION     — special modes like magit/dired (j/k + SPC only)
;;      KEYPAD     — modifier-free Emacs commands (triggered by SPC)
;;      BEACON     — multiple cursors via keyboard macros
;;
;;    Entering/Exiting Insert:
;;      i          — insert before selection
;;      a          — append after selection
;;      I          — open line above
;;      A          — open line below
;;      ESC        — return to NORMAL from INSERT
;;
;;    Selection (everything selects first, then you act):
;;      h/j/k/l    — move ← ↓ ↑ → (creates selection)
;;      H/J/K/L    — extend selection in that direction
;;      w          — select current word
;;      x          — select current line
;;      o          — select current block (parens/brackets)
;;      b/e        — select backward/forward one word
;;      f/t        — find/till character
;;      n          — search for next occurrence of selection
;;      ,          — select inner thing    .  — select bounds of thing
;;      ;          — reverse selection direction
;;      1-9        — expand selection to Nth match
;;      v          — expand selection (word → sexp → defun → buffer)
;;      V          — contract selection (undo last expand)
;;
;;    AVY (jump anywhere):
;;      '          — avy-goto-char-timer: type a char, pick the label to jump
;;      SPC ; / :  — M-x (execute-extended-command)
;;      SPC '      — avy-goto-line: jump to any visible line
;;      C-' / M-'  — same as above (work in INSERT mode too)
;;
;;    Actions (operate on the current selection):
;;      d          — delete           s  — kill (cut)
;;      c          — change (delete + insert)
;;      y          — yank (copy)      p  — paste
;;      r          — replace with killed text
;;      u          — undo             g  — cancel selection
;;
;;    KEYPAD (SPC — the modifier-free gateway to ALL Emacs commands):
;;      SPC x f    → C-x C-f  (find file)
;;      SPC x s    → C-x C-s  (save)
;;      SPC x SPC g → C-x g   (magit — extra SPC removes C- from g)
;;      SPC h f    → C-h f    (describe function)
;;      SPC c ...  → C-c ...  (mode-specific commands)
;;      SPC m x    → M-x     (m = the Meta prefix; SPC ; is the shortcut)
;;      SPC ?      → meow cheatsheet
;;
;;  EMACS BINDINGS (work in INSERT mode and via KEYPAD):
;;    C-s / SPC s  — search in buffer (consult-line)
;;    C-x b        — switch buffer (consult, with preview)
;;    M-s r        — search in project (ripgrep)
;;    M-s f        — find file in project
;;    C-x p f      — find file in project (built-in)
;;    M-n / M-p    — next/prev error
;;    C-x g        — magit status
;;    M-0          — toggle treemacs file tree
;;    C-c t        — open terminal (eat)
;;    C-.          — embark act (contextual actions)
;;
;;  ORG MODE (files live in ~/org/):
;;    C-c a        — org-agenda (task dashboard)
;;    C-c c        — org-capture (t=todo, n=note, j=journal)
;;    C-c L        — org-store-link (for linking back to this spot later)
;;    TAB / S-TAB  — cycle visibility (heading / whole buffer)
;;    C-c C-t      — cycle TODO state
;;    C-c C-s      — schedule      C-c C-d — set deadline
;;    C-c C-c      — execute code block at point (asks to confirm first)
;;
;;  LISP DEVELOPMENT:
;;    SPC l (= C-c l) — same keys in Clojure, Common Lisp and Emacs Lisp:
;;      SPC l j    — start REPL (cider-jack-in / slime / ielm)
;;      SPC l z    — switch to REPL       SPC l q  — quit REPL
;;      SPC l e    — eval sexp before point
;;      SPC l d    — eval/compile defun   SPC l r  — eval region
;;      SPC l b    — load/compile buffer  SPC l p  — eval + pretty-print
;;      SPC l m    — macroexpand-1        SPC l i  — inspect
;;      SPC l k    — documentation for symbol at point
;;      SPC l .    — jump to definition   SPC l ,  — jump back
;;      SPC l t/T  — run test at point / namespace tests (Clojure only)
;;    CIDER (Clojure) — M-x cider-jack-in to connect:
;;      C-c C-c    — eval defun at point
;;      C-c C-e    — eval sexp before point (result inline)
;;      C-c C-k    — load entire buffer
;;      C-c C-z    — switch to REPL
;;      C-c C-d d  — documentation lookup
;;      C-c C-t t  — run test at point
;;    SLIME (Common Lisp) — M-x slime to start SBCL:
;;      C-c C-c    — compile defun at point
;;      C-c C-k    — compile and load file
;;      C-c C-e    — eval sexp before point
;;      C-c C-z    — switch to REPL
;;      M-. / M-,  — jump to definition / jump back
;;    PAREDIT (all Lisp modes):
;;      M-(        — wrap sexp in parens
;;      C-)        — slurp next sexp into current list
;;      C-(        — barf last sexp out of current list
;;      M-s        — splice (remove surrounding parens)
;;      M-r        — raise sexp (replace parent with this)

;;; init.el ends here
