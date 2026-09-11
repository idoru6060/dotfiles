;;; early-init.el --- Early initialization -*- lexical-binding: t -*-

;; Raise GC threshold during startup so package loading doesn't trigger
;; collection constantly. Reset to something reasonable once Emacs is up.
(setq gc-cons-threshold (* 128 1024 1024))
(add-hook 'emacs-startup-hook
          (lambda () (setq gc-cons-threshold (* 16 1024 1024))))

;; Let init.el control when package.el activates packages so the archive
;; list is configured before the first activation pass.
(setq package-enable-at-startup nil)

;; Strip UI chrome via frame parameters before the first frame renders.
;; Doing this here (rather than in init.el) prevents the flash of the
;; default toolbar/menubar that would otherwise appear for a frame or two.
(push '(menu-bar-lines . 0) default-frame-alist)
(push '(tool-bar-lines . 0) default-frame-alist)
(push '(vertical-scroll-bars . nil) default-frame-alist)

;;; early-init.el ends here
