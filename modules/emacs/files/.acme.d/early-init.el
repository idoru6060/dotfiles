;;; early-init.el --- acme.d -*- lexical-binding: t; -*-
;; Acme has no menus, no toolbar, no modeline. Strip the chrome before
;; the first frame is drawn so nothing flashes.

(setq gc-cons-threshold (* 64 1024 1024))
(setq package-enable-at-startup nil)        ; no package.el; this config has no deps
(setq frame-inhibit-implied-resize t)
(setq inhibit-startup-screen t
      inhibit-startup-echo-area-message user-login-name
      initial-scratch-message nil)

(push '(menu-bar-lines . 0) default-frame-alist)
(push '(tool-bar-lines . 0) default-frame-alist)
(push '(vertical-scroll-bars . left) default-frame-alist)  ; acme: scrollbar on the LEFT
(push '(background-color . "#FFFFEA") default-frame-alist)
(push '(foreground-color . "#000000") default-frame-alist)
(push '(internal-border-width . 0) default-frame-alist)
(push '(width . 160) default-frame-alist)
(push '(height . 50) default-frame-alist)
