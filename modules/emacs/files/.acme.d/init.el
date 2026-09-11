;;; init.el --- acme, inside Emacs -*- lexical-binding: t; -*-

;; A configuration that tries to be acme(1) rather than an IDE.
;; Nothing here is downloaded: no package.el, no MELPA, no dependencies.
;;
;;   B1 select    B2 execute    B3 look
;;
;; See ~/.acme.d/README.md, or click Guide with button 2.

(add-to-list 'load-path (expand-file-name "lisp" user-emacs-directory))

;;;; Plan 9 environment -----------------------------------------------------
;; plan9port is installed; make its tools reachable from commands acme runs,
;; without letting them shadow the GNU ones.

(let ((p9 "/usr/lib/plan9"))
  (when (file-directory-p p9)
    (setenv "PLAN9" p9)
    (let ((bin (expand-file-name "bin" p9)))
      (setenv "PATH" (concat (getenv "PATH") ":" bin))
      (add-to-list 'exec-path bin t))))

;;;; State lives in one place ----------------------------------------------

(let ((var (expand-file-name "var/" user-emacs-directory)))
  (make-directory var t)
  (setq backup-directory-alist `(("." . ,(expand-file-name "backup/" var)))
        auto-save-file-name-transforms `((".*" ,(expand-file-name "autosave/" var) t))
        auto-save-list-file-prefix (expand-file-name "autosave/." var)
        custom-file (expand-file-name "custom.el" var)
        lock-file-name-transforms `((".*" ,(expand-file-name "lock/" var) t)))
  (dolist (d '("backup/" "autosave/" "lock/")) (make-directory (expand-file-name d var) t)))
(when (file-exists-p custom-file) (load custom-file t))

;;;; Defaults ---------------------------------------------------------------

(setq-default indent-tabs-mode t tab-width 4 fill-column 70)
(setq sentence-end-double-space nil
      require-final-newline t
      create-lockfiles nil
      ring-bell-function #'ignore
      use-dialog-box nil
      use-short-answers t
      confirm-kill-emacs nil
      mouse-yank-at-point t
      mouse-drag-copy-region nil
      select-enable-clipboard t
      select-enable-primary t          ; the plan 9 snarf buffer, more or less
      scroll-conservatively 101
      scroll-margin 0
      fast-but-imprecise-scrolling t
      x-stretch-cursor nil
      truncate-lines nil
      window-divider-default-right-width 1
      window-divider-default-bottom-width 1
      window-divider-default-places t
      split-height-threshold nil
      frame-title-format '("acme")
      dired-listing-switches "-l --group-directories-first"
      dired-kill-when-opening-new-dired-buffer nil
      Man-notify-method 'pushy
      browse-url-browser-function #'browse-url-default-browser)

(setq-default cursor-type 'bar)
(blink-cursor-mode -1)
(window-divider-mode 1)
(global-auto-revert-mode 1)
(delete-selection-mode 1)
(save-place-mode 1)
(electric-indent-mode -1)               ; acme's Indent is off by default
(global-font-lock-mode -1)              ; acme has no syntax colouring
(setq global-font-lock-mode nil font-lock-global-modes nil)
(setq-default show-trailing-whitespace nil)

;; Emacs' own chrome that acme wouldn't have
(setq-default mode-line-format nil)
(setq inhibit-startup-screen t)

;;;; Acme --------------------------------------------------------------------

(require 'acme)
(acme-mode 1)
(acme-theme-apply)
(add-hook 'after-make-frame-functions #'acme-theme-apply)

;;;; Opening layout: two columns, guide + directory on the left --------------

(defun acme-startup-layout ()
  "Two columns: the guide on the left, this directory on the right."
  (let ((dir default-directory))
    (delete-other-windows)
    (set-window-buffer (selected-window) (acme-guide-buffer))
    (let ((left (selected-window))
          (right (split-window (frame-root-window) nil 'right)))
      (set-window-buffer right (dired-noselect dir))
      (select-window left))
    (balance-windows)))

(add-hook 'emacs-startup-hook
          (lambda ()
            (setq gc-cons-threshold (* 16 1024 1024))
            (acme-startup-layout)))
