;;; acme-win.el --- win(1): a shell in an acme window -*- lexical-binding: t; -*-

;; acme(1): "Win creates a new acme window and runs a command (default $SHELL)
;; in it... Executing text in a win window with button 2 is similar to Send."

(require 'comint)
(require 'acme-col)
(require 'acme-exec)

(defun acme-win (&optional cmd)
  "acme `Win': a window running CMD (default `acme-shell') in this directory."
  (interactive)
  (let* ((dir (acme-context-dir))
         (prog (if (and cmd (not (string-empty-p cmd))) (string-trim cmd) acme-shell))
         (name (generate-new-buffer-name
                (format "%s%s" (abbreviate-file-name (file-name-as-directory dir))
                        (file-name-nondirectory (car (split-string prog " " t))))))
         (buf (get-buffer-create name))
         (args (cdr (split-string prog " " t))))
    (with-current-buffer buf
      (setq default-directory dir)
      (unless (comint-check-proc buf)
        (apply #'make-comint-in-buffer name buf (car (split-string prog " " t)) nil
               (if (and (null args) (string-match-p "/rc\\'" prog)) '("-i") args)))
      (acme-win-mode))
    (select-window (acme-display-buffer buf nil))
    (goto-char (point-max))
    buf))

(define-derived-mode acme-win-mode comint-mode "win"
  "A win(1) window.  Button 2 on text sends it to the process, as Send does."
  (setq-local comint-prompt-regexp "^[^\n]*[%;$#] ")
  (setq-local comint-scroll-to-bottom-on-output 'this)
  (setq-local comint-process-echoes nil)
  (setq-local acme-win-p t))

(defvar-local acme-win-p nil)

(defun acme-win-send (text)
  "Send TEXT to this win window's process (acme's B2-in-win behaviour)."
  (goto-char (point-max))
  (insert text)
  (comint-send-input))

(provide 'acme-win)
;;; acme-win.el ends here
