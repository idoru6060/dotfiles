;;; acme-theme.el --- Acme's palette, lifted from acme.c -*- lexical-binding: t; -*-

;; textcols[BACK] = 0xFFFFEA    textcols[HIGH] = DDarkyellow   0xEEEE9E
;; textcols[BORD] = DYellowgreen 0x99994C
;; tagcols[BACK]  = mix(DPalebluegreen, white) = 0xEAFFFF
;; tagcols[HIGH]  = DPalegreygreen 0x9EEEEE   tagcols[BORD] = DPurpleblue 0x8888CC

(defgroup acme nil "Acme, inside Emacs." :group 'editing :prefix "acme-")

(defconst acme-color-body      "#FFFFEA")
(defconst acme-color-body-hi   "#EEEE9E")
(defconst acme-color-body-bord "#99994C")
(defconst acme-color-tag       "#EAFFFF")
(defconst acme-color-tag-hi    "#9EEEEE")
(defconst acme-color-tag-bord  "#8888CC")
(defconst acme-color-text      "#000000")
(defconst acme-color-dim       "#777755")

(defcustom acme-fixed-font "Go Mono"
  "Fixed-pitch face family (acme's -F font)." :type 'string :group 'acme)
(defcustom acme-var-font "Go"
  "Proportional face family (acme's -f font; acme's *default*)." :type 'string :group 'acme)
(defcustom acme-font-height 110
  "Face height in 1/10 pt." :type 'integer :group 'acme)
(defcustom acme-default-proportional nil
  "Non-nil: bodies start in the proportional font, as real acme does."
  :type 'boolean :group 'acme)

(defun acme--font-ok-p (family)
  (and (display-graphic-p) (member family (font-family-list))))

(defun acme-theme-apply (&optional _frame)
  "Paint every face acme-style. No syntax colours: acme has none."
  (let ((fixed (if (acme--font-ok-p acme-fixed-font) acme-fixed-font "Monospace"))
        (var   (if (acme--font-ok-p acme-var-font)   acme-var-font   "Sans Serif")))
    (set-face-attribute 'default nil
                        :family (if acme-default-proportional var fixed)
                        :height acme-font-height
                        :background acme-color-body :foreground acme-color-text)
    (set-face-attribute 'fixed-pitch nil :family fixed :height acme-font-height)
    (set-face-attribute 'variable-pitch nil :family var :height acme-font-height)
    (set-face-attribute 'cursor nil :background acme-color-text)
    (set-face-attribute 'region nil :background acme-color-body-hi :extend nil)
    (set-face-attribute 'fringe nil :background acme-color-body)
    (set-face-attribute 'header-line nil
                        :background acme-color-tag :foreground acme-color-text
                        :box `(:line-width (1 . 1) :color ,acme-color-tag-bord)
                        :inherit 'default)
    (set-face-attribute 'header-line-inactive nil :inherit 'header-line
                        :background acme-color-tag)
    (set-face-attribute 'mode-line nil :background acme-color-tag-bord
                        :foreground acme-color-tag-bord :height 0.1 :box nil)
    (set-face-attribute 'mode-line-inactive nil :inherit 'mode-line)
    (set-face-attribute 'window-divider nil :foreground acme-color-tag-bord)
    (set-face-attribute 'window-divider-first-pixel nil :foreground acme-color-tag-bord)
    (set-face-attribute 'window-divider-last-pixel nil :foreground acme-color-tag-bord)
    (set-face-attribute 'vertical-border nil :foreground acme-color-tag-bord)
    (set-face-attribute 'minibuffer-prompt nil :foreground acme-color-text :weight 'normal)
    (set-face-attribute 'isearch nil :background acme-color-body-hi :foreground acme-color-text)
    (set-face-attribute 'lazy-highlight nil :background acme-color-tag-hi :foreground acme-color-text)
    (set-face-attribute 'highlight nil :background acme-color-tag-hi)
    (set-face-attribute 'link nil :foreground acme-color-text :underline t)
    (set-face-attribute 'show-paren-match nil :background acme-color-tag-hi :weight 'normal)
    (set-face-attribute 'error nil :foreground acme-color-text :weight 'normal)
    (set-face-attribute 'warning nil :foreground acme-color-text :weight 'normal)
    (set-face-attribute 'success nil :foreground acme-color-text :weight 'normal)
    (set-face-attribute 'shadow nil :foreground acme-color-dim)
    (set-face-attribute 'line-number nil :foreground acme-color-dim :background acme-color-body)
    (set-face-attribute 'line-number-current-line nil :foreground acme-color-text :background acme-color-body)
    (set-face-attribute 'comint-highlight-prompt nil :foreground acme-color-text :weight 'normal :inherit nil)
    (set-face-attribute 'comint-highlight-input nil :weight 'normal)
    (set-face-attribute 'font-lock-comment-face nil :foreground acme-color-text :slant 'normal)
    (with-eval-after-load 'dired
      (dolist (f '(dired-directory dired-symlink dired-header dired-mark dired-marked
                   dired-flagged dired-perm-write dired-special dired-ignored dired-warning))
        (when (facep f) (set-face-attribute f nil :foreground acme-color-text :weight 'normal :inherit nil)))
      (set-face-attribute 'dired-directory nil :weight 'bold))
    (with-eval-after-load 'man
      (set-face-attribute 'Man-overstrike nil :weight 'bold :foreground acme-color-text)
      (set-face-attribute 'Man-underline nil :underline t :foreground acme-color-text))))

(defvar-local acme--proportional nil)

(defun acme-font-toggle (&optional family)
  "Acme `Font': flip this window's body between fixed and proportional.
With FAMILY (a string), use that face family for this buffer instead."
  (interactive)
  (face-remap-reset-base 'default)
  (cond
   ((and family (not (string-empty-p family)))
    (face-remap-add-relative 'default :family family)
    (setq acme--proportional (not (equal family acme-fixed-font))))
   (acme--proportional
    (face-remap-add-relative 'default :family (face-attribute 'fixed-pitch :family nil t))
    (setq acme--proportional nil))
   (t
    (face-remap-add-relative 'default :family (face-attribute 'variable-pitch :family nil t))
    (setq acme--proportional t))))

(provide 'acme-theme)
;;; acme-theme.el ends here
