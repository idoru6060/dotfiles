;;; vt220-theme.el --- DEC VT220 paper-white -*- lexical-binding: t -*-

;;; Commentary:

;; Grey-white phosphor on blue-black, matching the mango desktop
;; (~/.config/mango/scripts/palette.sh).  Syntax is told apart by
;; brightness and weight rather than hue; colour is kept for things that
;; need to shout (errors) or that are colour by nature (diffs, ANSI).
;;
;; How it works: `deftheme' declares the theme, the `let*' binds the
;; palette, and `custom-theme-set-faces' gives each face a spec of the
;; form (FACE ((DISPLAY-CONDITION . ATTRIBUTES))).  `t' as the condition
;; means "on every display".  Backquote + comma splice the palette in.

;;; Code:

(deftheme vt220 "DEC VT220 paper-white phosphor.")

(let* ((black  "#0b0d10")
       (deep   "#1c222b")
       (dim    "#5a6573")
       (mid    "#9aa6b4")
       (main   "#e6ecf2")
       (bright "#ffffff")
       (hot    "#ff5f5f")
       ;; a step between black and deep, for subtle backgrounds
       (shade  "#13171d")
       ;; muted accents, the same as foot's ANSI colours
       (red    "#d77a7a")
       (green  "#9cc4a0")
       (yellow "#d6c38a")
       (blue   "#8aa6c8")
       (purple "#b59ac4")
       (cyan   "#8fc0c4"))
  (custom-theme-set-faces
   'vt220

   ;;; Basics
   `(default ((t (:background ,black :foreground ,main))))
   `(cursor ((t (:background ,main))))
   `(fringe ((t (:background ,black :foreground ,dim))))
   `(region ((t (:background ,main :foreground ,black)))) ; reverse video
   `(secondary-selection ((t (:background ,deep))))
   `(hl-line ((t (:background ,shade))))
   `(highlight ((t (:background ,deep :foreground ,bright))))
   `(shadow ((t (:foreground ,dim))))
   `(minibuffer-prompt ((t (:foreground ,bright :weight bold))))
   `(link ((t (:foreground ,main :underline t))))
   `(link-visited ((t (:foreground ,mid :underline t))))
   `(error ((t (:foreground ,hot :weight bold))))
   `(warning ((t (:foreground ,yellow :weight bold))))
   `(success ((t (:foreground ,green :weight bold))))
   `(trailing-whitespace ((t (:background ,hot))))
   `(escape-glyph ((t (:foreground ,mid))))
   `(homoglyph ((t (:foreground ,mid))))
   `(line-number ((t (:background ,black :foreground ,deep))))
   `(line-number-current-line ((t (:background ,black :foreground ,main :weight bold))))
   `(vertical-border ((t (:foreground ,deep))))
   `(window-divider ((t (:foreground ,deep))))
   `(window-divider-first-pixel ((t (:foreground ,deep))))
   `(window-divider-last-pixel ((t (:foreground ,deep))))
   `(header-line ((t (:background ,shade :foreground ,mid))))
   `(tooltip ((t (:background ,deep :foreground ,main))))

   ;;; Search and matching
   `(isearch ((t (:background ,bright :foreground ,black :weight bold))))
   `(isearch-fail ((t (:foreground ,hot :weight bold))))
   `(lazy-highlight ((t (:background ,dim :foreground ,bright))))
   `(match ((t (:background ,deep :foreground ,bright :weight bold))))
   `(show-paren-match ((t (:background ,main :foreground ,black :weight bold))))
   `(show-paren-mismatch ((t (:background ,hot :foreground ,black :weight bold))))

   ;;; Mode line (doom-modeline builds on these)
   `(mode-line ((t (:background ,deep :foreground ,main :box (:line-width 4 :color ,deep)))))
   `(mode-line-inactive ((t (:background ,shade :foreground ,dim :box (:line-width 4 :color ,shade)))))
   `(mode-line-highlight ((t (:background ,main :foreground ,black))))
   `(mode-line-emphasis ((t (:foreground ,bright :weight bold))))
   `(mode-line-buffer-id ((t (:foreground ,bright :weight bold))))
   `(doom-modeline-bar ((t (:background ,main))))
   `(doom-modeline-bar-inactive ((t (:background ,shade))))
   `(doom-modeline-buffer-file ((t (:foreground ,bright :weight bold))))
   `(doom-modeline-buffer-path ((t (:foreground ,mid))))
   `(doom-modeline-buffer-modified ((t (:foreground ,hot :weight bold))))
   `(doom-modeline-project-dir ((t (:foreground ,main :weight bold))))
   `(doom-modeline-info ((t (:foreground ,green))))
   `(doom-modeline-warning ((t (:foreground ,yellow))))
   `(doom-modeline-urgent ((t (:foreground ,hot :weight bold))))

   ;;; Syntax: brightness and weight, not colour
   `(font-lock-comment-face ((t (:foreground ,dim :slant italic))))
   `(font-lock-comment-delimiter-face ((t (:foreground ,dim :slant italic))))
   `(font-lock-doc-face ((t (:foreground ,mid :slant italic))))
   `(font-lock-string-face ((t (:foreground ,mid))))
   `(font-lock-keyword-face ((t (:foreground ,bright :weight bold))))
   `(font-lock-builtin-face ((t (:foreground ,main :weight bold))))
   `(font-lock-function-name-face ((t (:foreground ,bright))))
   `(font-lock-function-call-face ((t (:foreground ,main))))
   `(font-lock-variable-name-face ((t (:foreground ,main))))
   `(font-lock-variable-use-face ((t (:foreground ,main))))
   `(font-lock-type-face ((t (:foreground ,mid :weight bold))))
   `(font-lock-constant-face ((t (:foreground ,mid :weight bold))))
   `(font-lock-number-face ((t (:foreground ,mid))))
   `(font-lock-preprocessor-face ((t (:foreground ,dim :weight bold))))
   `(font-lock-negation-char-face ((t (:foreground ,bright :weight bold))))
   `(font-lock-regexp-grouping-backslash ((t (:foreground ,dim))))
   `(font-lock-regexp-grouping-construct ((t (:foreground ,bright))))
   `(font-lock-warning-face ((t (:foreground ,hot :weight bold))))

   ;;; Lisp parens: depth fades through the greys
   `(rainbow-delimiters-depth-1-face ((t (:foreground ,main))))
   `(rainbow-delimiters-depth-2-face ((t (:foreground ,mid))))
   `(rainbow-delimiters-depth-3-face ((t (:foreground ,dim))))
   `(rainbow-delimiters-depth-4-face ((t (:foreground ,main))))
   `(rainbow-delimiters-depth-5-face ((t (:foreground ,mid))))
   `(rainbow-delimiters-depth-6-face ((t (:foreground ,dim))))
   `(rainbow-delimiters-depth-7-face ((t (:foreground ,main))))
   `(rainbow-delimiters-depth-8-face ((t (:foreground ,mid))))
   `(rainbow-delimiters-depth-9-face ((t (:foreground ,dim))))
   `(rainbow-delimiters-unmatched-face ((t (:foreground ,hot :weight bold))))

   ;;; Completion: vertico, orderless, marginalia, corfu
   `(vertico-current ((t (:background ,main :foreground ,black :extend t))))
   `(completions-common-part ((t (:foreground ,bright :weight bold))))
   `(completions-first-difference ((t (:foreground ,main))))
   `(orderless-match-face-0 ((t (:foreground ,bright :weight bold :underline t))))
   `(orderless-match-face-1 ((t (:foreground ,bright :weight bold))))
   `(orderless-match-face-2 ((t (:foreground ,main :weight bold :underline t))))
   `(orderless-match-face-3 ((t (:foreground ,main :weight bold))))
   `(marginalia-documentation ((t (:foreground ,dim :slant italic))))
   `(marginalia-key ((t (:foreground ,mid :weight bold))))
   `(corfu-default ((t (:background ,shade :foreground ,main))))
   `(corfu-current ((t (:background ,main :foreground ,black))))
   `(corfu-border ((t (:background ,deep))))
   `(corfu-bar ((t (:background ,mid))))

   ;;; Org: structure by weight and size
   `(org-document-title ((t (:foreground ,bright :weight bold :height 1.4))))
   `(org-document-info ((t (:foreground ,mid))))
   `(org-level-1 ((t (:foreground ,bright :weight bold :height 1.25))))
   `(org-level-2 ((t (:foreground ,bright :weight bold :height 1.1))))
   `(org-level-3 ((t (:foreground ,main :weight bold))))
   `(org-level-4 ((t (:foreground ,main))))
   `(org-level-5 ((t (:foreground ,mid :weight bold))))
   `(org-level-6 ((t (:foreground ,mid))))
   `(org-level-7 ((t (:foreground ,dim :weight bold))))
   `(org-level-8 ((t (:foreground ,dim))))
   `(org-block ((t (:background ,shade :extend t))))
   `(org-block-begin-line ((t (:background ,shade :foreground ,dim :extend t))))
   `(org-block-end-line ((t (:background ,shade :foreground ,dim :extend t))))
   `(org-code ((t (:foreground ,bright :background ,shade))))
   `(org-verbatim ((t (:foreground ,mid :background ,shade))))
   `(org-meta-line ((t (:foreground ,dim))))
   `(org-todo ((t (:foreground ,black :background ,main :weight bold))))
   `(org-done ((t (:foreground ,dim :weight bold :strike-through t))))
   `(org-headline-done ((t (:foreground ,dim))))
   `(org-date ((t (:foreground ,mid :underline t))))
   `(org-link ((t (:foreground ,main :underline t))))
   `(org-tag ((t (:foreground ,dim :weight normal))))
   `(org-table ((t (:foreground ,mid))))
   `(org-checkbox ((t (:foreground ,bright :weight bold))))

   ;;; Diffs and version control: the one place colour carries meaning
   `(diff-added ((t (:foreground ,green :background ,shade :extend t))))
   `(diff-removed ((t (:foreground ,red :background ,shade :extend t))))
   `(diff-changed ((t (:foreground ,yellow :background ,shade :extend t))))
   `(diff-header ((t (:foreground ,mid :background ,deep))))
   `(diff-file-header ((t (:foreground ,bright :background ,deep :weight bold))))
   `(diff-hl-insert ((t (:foreground ,green :background ,green))))
   `(diff-hl-delete ((t (:foreground ,red :background ,red))))
   `(diff-hl-change ((t (:foreground ,yellow :background ,yellow))))
   `(magit-section-highlight ((t (:background ,shade))))
   `(magit-diff-added ((t (:foreground ,green :background ,shade))))
   `(magit-diff-added-highlight ((t (:foreground ,green :background ,deep))))
   `(magit-diff-removed ((t (:foreground ,red :background ,shade))))
   `(magit-diff-removed-highlight ((t (:foreground ,red :background ,deep))))
   `(magit-diff-context-highlight ((t (:foreground ,mid :background ,shade))))
   `(magit-branch-local ((t (:foreground ,bright :weight bold))))
   `(magit-branch-remote ((t (:foreground ,mid :weight bold))))
   `(magit-hash ((t (:foreground ,dim))))

   ;;; Terminals (eat, M-x shell, compilation): same 16 colours as foot
   `(ansi-color-black ((t (:foreground ,deep :background ,deep))))
   `(ansi-color-red ((t (:foreground ,red :background ,red))))
   `(ansi-color-green ((t (:foreground ,green :background ,green))))
   `(ansi-color-yellow ((t (:foreground ,yellow :background ,yellow))))
   `(ansi-color-blue ((t (:foreground ,blue :background ,blue))))
   `(ansi-color-magenta ((t (:foreground ,purple :background ,purple))))
   `(ansi-color-cyan ((t (:foreground ,cyan :background ,cyan))))
   `(ansi-color-white ((t (:foreground ,mid :background ,mid))))
   `(ansi-color-bright-black ((t (:foreground ,dim :background ,dim))))
   `(ansi-color-bright-red ((t (:foreground ,hot :background ,hot))))
   `(ansi-color-bright-green ((t (:foreground "#b9dcbc" :background "#b9dcbc"))))
   `(ansi-color-bright-yellow ((t (:foreground "#ece0b0" :background "#ece0b0"))))
   `(ansi-color-bright-blue ((t (:foreground "#aec4de" :background "#aec4de"))))
   `(ansi-color-bright-magenta ((t (:foreground "#cdb8da" :background "#cdb8da"))))
   `(ansi-color-bright-cyan ((t (:foreground "#b3d8db" :background "#b3d8db"))))
   `(ansi-color-bright-white ((t (:foreground ,bright :background ,bright))))

   ;;; Odds and ends
   `(pulsar-generic ((t (:background ,deep))))
   `(dashboard-heading ((t (:foreground ,bright :weight bold))))
   `(dashboard-items-face ((t (:foreground ,main :weight normal))))
   `(treemacs-root-face ((t (:foreground ,bright :weight bold :height 1.1))))
   `(treemacs-directory-face ((t (:foreground ,main))))
   `(treemacs-file-face ((t (:foreground ,mid))))
   `(compilation-error ((t (:foreground ,hot :weight bold))))
   `(compilation-warning ((t (:foreground ,yellow :weight bold))))
   `(compilation-info ((t (:foreground ,green))))))

(provide-theme 'vt220)
;;; vt220-theme.el ends here
