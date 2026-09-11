;;; acme.el --- Acme, inside Emacs -*- lexical-binding: t; -*-

;; Rob Pike's acme (acme(1), plan9port) reimplemented as an Emacs global mode:
;; the three-button mouse language, window tags, columns, +Errors windows,
;; the sam command language behind Edit, and win(1) shell windows.

(require 'acme-theme)
(require 'acme-col)
(require 'acme-mouse)
(require 'acme-exec)
(require 'acme-look)
(require 'acme-edit)
(require 'acme-tag)
(require 'acme-win)

(defcustom acme-guide-file (expand-file-name "~/.acme.d/guide")
  "The guide window: a scratch file of commands to click on with button 2."
  :type 'file :group 'acme)

(defconst acme-guide-default "\
Newcol Delcol New Del Zerox Sort Put Putall Get Undo Redo Exit Dump Load
Win Guide Hl Font Indent on Indent off Tab 4

  B1 select   B2 execute   B3 look
  1-2 Cut   1-3 Paste   1-2-3 Snarf   2-1 argument
  Shift-B3 searches backward.  Esc selects what you just typed.
  Click B1 in a tag to add your own commands after the bar.

Edit ,x/[ \\t]+$/d
Edit ,s/foo/bar/g
Edit /func/+1,/^}/p
|fmt
|sort
<date

git status
make
")

(defun acme-guide-buffer ()
  "The guide buffer, creating the file from the template if needed."
  (unless (file-exists-p acme-guide-file)
    (make-directory (file-name-directory acme-guide-file) t)
    (with-temp-file acme-guide-file (insert acme-guide-default)))
  (find-file-noselect acme-guide-file))

(defun acme-guide (&optional _a)
  "Open the guide window."
  (interactive)
  (let ((buf (acme-guide-buffer)))
    (select-window (or (get-buffer-window buf) (acme-display-buffer buf nil)))))

;;;; Button 2 in a win window means Send ------------------------------------

(defun acme--execute-advice (orig text &optional extra)
  (if (and acme-win-p (not (assoc (car (split-string text "[ \t]+" t)) acme-builtins))
           (not (string-match-p "\\`[<|>]" text)))
      (acme-win-send text)
    (funcall orig text extra)))
(advice-add 'acme-execute :around #'acme--execute-advice)

;;;; The mode ---------------------------------------------------------------

(defvar acme-mode-map
  (let ((m (make-sparse-keymap)))
    (set-keymap-parent m acme-mouse-map)
    (define-key m [escape] #'acme-esc)
    (define-key m (kbd "C-c c") #'acme-execute)
    (define-key m (kbd "C-c l") #'acme-look)
    (define-key m (kbd "C-c e") #'acme-edit)
    (define-key m (kbd "C-c t") #'acme-tag-edit-here)
    (define-key m (kbd "C-c n") #'acme-new)
    (define-key m (kbd "C-c C-n") #'acme-newcol)
    (define-key m (kbd "C-c d") #'acme-del)
    (define-key m (kbd "C-c g") #'acme-guide)
    (define-key m (kbd "C-c w") #'acme-win)
    m))

(defun acme--setup-buffer ()
  "Give this buffer a tag, no mode line, and no syntax colouring."
  (unless (minibufferp)
    (acme-tag-install)
    (setq-local mode-line-format nil)
    (font-lock-mode -1)))

;;;###autoload
(define-minor-mode acme-mode
  "Acme's mouse language, tags and commands, everywhere."
  :global t :lighter nil :keymap acme-mode-map :group 'acme
  (if acme-mode
      (progn
        (add-hook 'pre-command-hook #'acme--pre-command)
        (add-hook 'buffer-list-update-hook #'acme--maybe-setup)
        ;; setting a major mode runs `kill-all-local-variables', which throws
        ;; the tag away; put it back afterwards
        (add-hook 'after-change-major-mode-hook #'acme--setup-buffer)
        (setq-default mode-line-format nil)
        (dolist (b (buffer-list)) (with-current-buffer b (unless (minibufferp) (acme--setup-buffer))))
        (setq display-buffer-base-action '(acme-display-buffer . nil))
        (acme-theme-apply))
    (remove-hook 'pre-command-hook #'acme--pre-command)
    (remove-hook 'buffer-list-update-hook #'acme--maybe-setup)
    (remove-hook 'after-change-major-mode-hook #'acme--setup-buffer)
    (setq display-buffer-base-action nil)
    (setq-default mode-line-format (default-value 'mode-line-format))))

(defun acme--maybe-setup ()
  (unless (or (minibufferp) (eq header-line-format acme--tag-format))
    (acme--setup-buffer)))

(provide 'acme)
;;; acme.el ends here
