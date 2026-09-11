;;; acme-exec.el --- Button-2 execution: built-ins, pipes, shell -*- lexical-binding: t; -*-

(require 'cl-lib)
(require 'acme-col)
(require 'acme-mouse)

(declare-function acme-look "acme-look")
(declare-function acme-edit "acme-edit")
(declare-function acme-font-toggle "acme-theme")
(declare-function acme-win "acme-win")
(declare-function acme-guide "acme")
(declare-function comint-send-input "comint")

(defcustom acme-shell
  (let ((rc "/usr/lib/plan9/bin/rc"))
    (or (and (file-executable-p rc) rc) (executable-find "rc") shell-file-name))
  "Shell used to run commands, acme's $acmeshell.  Defaults to rc(1)."
  :type 'string :group 'acme)

(defvar acme--del-pending nil
  "Buffers that have had one Del refused for dirtiness.")

;;;; +Errors ---------------------------------------------------------------

(defun acme-errors-buffer (&optional dir)
  "The +Errors window for DIR, created if needed (acme(1) `Errors')."
  (let* ((dir (file-name-as-directory (or dir (acme-context-dir))))
         (name (concat (abbreviate-file-name dir) "+Errors"))
         (buf (get-buffer name)))
    (or buf
        (with-current-buffer (generate-new-buffer name)
          (setq default-directory dir)
          (acme-errors-mode)
          (current-buffer)))))

(define-derived-mode acme-errors-mode fundamental-mode "+Errors"
  "Diagnostics from commands acme ran."
  (setq-local truncate-lines nil))

(defun acme-message (fmt &rest args)
  "Write a diagnostic to the +Errors window, the way acme does."
  (let ((text (apply #'format fmt args)))
    (acme-errors-append (acme-errors-buffer) (concat text "\n"))
    (message "%s" text)))

(defun acme-errors-append (buf text)
  (let ((win (get-buffer-window buf)))
    (with-current-buffer buf
      (let ((at-end (or (null win) (= (point) (point-max))))
            (inhibit-read-only t))
        (save-excursion (goto-char (point-max)) (insert text))
        (when at-end (goto-char (point-max)))))
    (unless win
      (setq win (acme-display-buffer buf nil)))
    (when (window-live-p win)
      (with-selected-window win (goto-char (point-max)) (recenter -1)))))

;;;; Running commands ------------------------------------------------------

(defun acme--process-environment ()
  (append (list (format "acmeshell=%s" acme-shell)
                (format "samfile=%s" (or buffer-file-name ""))
                (format "%%=%s" (or buffer-file-name ""))
                (format "winid=%d" (sxhash (buffer-name)))
                (format "acmeaddr=%s" (or acme--last-b1-addr ""))
                (format "PLAN9=%s" (or (getenv "PLAN9") "/usr/lib/plan9")))
          process-environment))

(defun acme-run (cmd &optional extra)
  "Run CMD with `acme-shell' in the window's directory; output to +Errors.
EXTRA, from a 2-1 chord, is appended as one more argument."
  (let* ((dir (acme-context-dir))
         (full (if extra (concat cmd " " (shell-quote-argument extra)) cmd))
         (buf (acme-errors-buffer dir))
         (process-environment (acme--process-environment))
         (default-directory dir))
    (acme-errors-append buf (format "%s\n" full))
    (make-process
     :name "acme" :buffer nil :noquery t
     :command (list acme-shell "-c" full)
     :filter (lambda (_p s) (acme-errors-append buf s))
     :sentinel (lambda (_p e)
                 (unless (string-prefix-p "finished" e)
                   (acme-errors-append buf (format "%s: %s" full (string-trim e))))))))

(defun acme-pipe (op cmd)
  "acme's <, |, > : OP is the character, CMD the shell command.
The selection (or, with no selection, the insertion point) is the subject."
  (let* ((beg (if (acme--region-p) (acme--region-beg) (point)))
         (end (if (acme--region-p) (acme--region-end) (point)))
         (dir (acme-context-dir))
         (default-directory dir)
         (process-environment (acme--process-environment))
         (errbuf (acme-errors-buffer dir))
         (err (make-temp-file "acme-err")))
    (unwind-protect
        (pcase op
          ;; pipe the selection through cmd, replacing it with the output
          ("|" (goto-char beg)
               (call-process-region beg end acme-shell t (list t err) nil "-c" cmd)
               (acme--set-region beg (point)))
          ;; replace the selection with the output of cmd
          ("<" (delete-region beg end)
               (goto-char beg)
               (call-process acme-shell nil (list t err) nil "-c" cmd)
               (acme--set-region beg (point)))
          ;; send the selection to cmd; its output goes to +Errors
          (">" (let ((tmp (generate-new-buffer " *acme-out*")))
                 (unwind-protect
                     (progn
                       (call-process-region beg end acme-shell nil (list tmp err) nil "-c" cmd)
                       (let ((s (with-current-buffer tmp (buffer-string))))
                         (unless (string-empty-p s) (acme-errors-append errbuf s))))
                   (kill-buffer tmp)))))
      (let ((msg (with-temp-buffer (insert-file-contents err) (buffer-string))))
        (unless (string-empty-p msg) (acme-errors-append errbuf msg)))
      (delete-file err))))

;;;; Built-ins -------------------------------------------------------------

(defun acme-cut (&optional _a)
  (interactive)
  (when (acme--region-p) (kill-region (acme--region-beg) (acme--region-end))))

(defun acme-snarf (&optional _a)
  (interactive)
  (when (acme--region-p) (copy-region-as-kill (acme--region-beg) (acme--region-end))))

(defun acme-paste (&optional _a)
  (interactive)
  (when (acme--region-p) (delete-region (acme--region-beg) (acme--region-end)))
  (let ((beg (point)))
    (insert-for-yank (current-kill 0))
    (acme--set-region beg (point))))

(defun acme-undo (&optional _a) (interactive) (undo))
(defun acme-redo (&optional _a) (interactive)
  (if (fboundp 'undo-redo) (undo-redo) (message "acme: no Redo in this Emacs")))

(defun acme-put (&optional args)
  "acme `Put': write the window.  With ARGS, write to that file."
  (interactive)
  (if (and args (not (string-empty-p args)))
      (write-region (point-min) (point-max) (expand-file-name (string-trim args)))
    (if (buffer-file-name) (save-buffer)
      (acme-message "Put: %s has no file name" (buffer-name)))))

(defun acme-putall (&optional _a)
  (interactive)
  (dolist (b (buffer-list))
    (with-current-buffer b
      (when (and (buffer-file-name) (buffer-modified-p)) (save-buffer)))))

(defun acme-get (&optional args)
  "acme `Get': reload the window from its file."
  (interactive)
  (cond
   ((and args (not (string-empty-p args)))
    (let ((inhibit-read-only t))
      (erase-buffer)
      (insert-file-contents (expand-file-name (string-trim args)))))
   ((derived-mode-p 'dired-mode) (revert-buffer))
   ((buffer-file-name) (revert-buffer t t))
   (t (acme-message "Get: %s has no file name" (buffer-name)))))

(defun acme-del (&optional _a)
  "acme `Del': delete the window; a dirty window needs a second Del."
  (interactive)
  (let ((buf (current-buffer)))
    (if (and (buffer-file-name) (buffer-modified-p)
             (not (memq buf acme--del-pending)))
        (progn (push buf acme--del-pending)
               (acme-message "%s modified" (acme-buffer-name buf)))
      (setq acme--del-pending (delq buf acme--del-pending))
      (acme-delete))))

(defun acme-delete (&optional _a)
  "acme `Delete': delete the window without checking."
  (interactive)
  (let ((buf (current-buffer))
        (win (selected-window)))
    (set-buffer-modified-p nil)
    (when (and (window-live-p win) (> (length (window-list nil 'no-mini)) 1))
      (delete-window win))
    (kill-buffer buf)))

(defun acme-exit (&optional _a)
  (interactive)
  (let ((dirty (cl-remove-if-not
                (lambda (b) (with-current-buffer b (and (buffer-file-name) (buffer-modified-p))))
                (buffer-list))))
    (if dirty
        (acme-message "Exit: modified: %s"
                      (mapconcat #'buffer-name dirty " "))
      (kill-emacs))))

(defun acme-look-cmd (&optional args)
  "acme `Look': search the body for ARGS, or for the selection."
  (interactive)
  (acme-look (if (and args (not (string-empty-p args))) args (or (acme--region-string) ""))))

(defun acme-send (&optional _a)
  "acme `Send': append the selection (or snarf buffer) to the end of the body."
  (interactive)
  (let ((text (or (acme--region-string) (current-kill 0))))
    (goto-char (point-max))
    (insert text)
    (when (derived-mode-p 'comint-mode)
      (unless (string-suffix-p "\n" text) (insert "\n"))
      (comint-send-input))))

(defun acme-id (&optional _a)
  (interactive) (acme-message "%s" (acme-buffer-name (current-buffer))))

(defun acme-indent (&optional args)
  (interactive)
  (pcase (and args (downcase (string-trim args)))
    ("on"  (electric-indent-local-mode 1) (acme-message "Indent on"))
    ("off" (electric-indent-local-mode -1) (acme-message "Indent off"))
    (_ (acme-message "Indent %s" (if electric-indent-mode "on" "off")))))

(defun acme-tab (&optional args)
  (interactive)
  (if (and args (string-match "\\`[0-9]+\\'" (string-trim args)))
      (setq-local tab-width (string-to-number (string-trim args)))
    (acme-message "Tab %d" tab-width)))

(defun acme-font (&optional args) (interactive) (acme-font-toggle (and args (string-trim args))))

(defun acme-kill (&optional args)
  "acme `Kill': kill the named running commands (or all of them)."
  (interactive)
  (let ((procs (cl-remove-if-not (lambda (p) (string-prefix-p "acme" (process-name p)))
                                 (process-list))))
    (dolist (p procs)
      (when (or (null args) (string-empty-p args)
                (string-match-p (regexp-quote (string-trim args)) (format "%s" (process-command p))))
        (delete-process p)))
    (acme-message "Kill: %d" (length procs))))

(defun acme-hl (&optional _a)
  "Not acme, but: toggle syntax highlighting (acme has none)."
  (interactive)
  (font-lock-mode 'toggle)
  (acme-message "Hl %s" (if font-lock-mode "on" "off")))

;;;; Dump / Load -----------------------------------------------------------

(defcustom acme-dump-file (expand-file-name "~/acme.dump") "Default Dump/Load file."
  :type 'file :group 'acme)

(defun acme-dump (&optional args)
  "acme `Dump': save the column layout to a file."
  (interactive)
  (let* ((file (if (and args (not (string-empty-p args))) (expand-file-name (string-trim args))
                 acme-dump-file))
         (state (mapcar (lambda (col)
                          (mapcar (lambda (w)
                                    (let ((b (window-buffer w)))
                                      (list (acme-buffer-name b)
                                            (buffer-local-value 'default-directory b)
                                            (window-point w))))
                                  (acme-column-windows col)))
                        (acme-columns))))
    (with-temp-file file (prin1 state (current-buffer)))
    (acme-message "Dump %s" file)))

(defun acme-load (&optional args)
  "acme `Load': restore a layout saved by Dump."
  (interactive)
  (let* ((file (if (and args (not (string-empty-p args))) (expand-file-name (string-trim args))
                 acme-dump-file)))
    (if (not (file-readable-p file))
        (acme-message "Load: can't read %s" file)
    (let ((state (with-temp-buffer (insert-file-contents file) (read (current-buffer))))
          (first t))
      (delete-other-windows)
      (dolist (col state)
        (unless first (acme-newcol))
        (setq first nil)
        (let ((wfirst t))
          (dolist (entry col)
            (pcase-let ((`(,name ,dir ,pt) entry))
              (let ((buf (cond ((file-directory-p name) (dired-noselect name))
                               ((file-exists-p name) (find-file-noselect name))
                               (t (with-current-buffer (get-buffer-create name)
                                    (setq default-directory (or dir "~/")) (current-buffer))))))
                (if wfirst (set-window-buffer (selected-window) buf)
                  (select-window (acme-display-buffer buf nil)))
                (setq wfirst nil)
                (ignore-errors (goto-char pt)))))))
      (balance-windows)))))

;;;; The dispatch table ----------------------------------------------------

(defvar acme-builtins
  '(("Cut" . acme-cut) ("Snarf" . acme-snarf) ("Paste" . acme-paste)
    ("Undo" . acme-undo) ("Redo" . acme-redo)
    ("Put" . acme-put) ("Putall" . acme-putall) ("Get" . acme-get)
    ("Del" . acme-del) ("Delete" . acme-delete) ("Delcol" . acme-delcol)
    ("New" . acme-new) ("Newcol" . acme-newcol) ("Zerox" . acme-zerox) ("Sort" . acme-sort)
    ("Look" . acme-look-cmd) ("Edit" . acme-edit) ("Send" . acme-send)
    ("Exit" . acme-exit) ("Dump" . acme-dump) ("Load" . acme-load) ("ID" . acme-id)
    ("Indent" . acme-indent) ("Tab" . acme-tab) ("Font" . acme-font) ("Kill" . acme-kill)
    ("Win" . acme-win) ("Guide" . acme-guide) ("Hl" . acme-hl))
  "Capitalised commands acme runs itself, per acme(1).")

(defun acme-execute (text &optional extra)
  "Execute TEXT the way button 2 does.  EXTRA comes from a 2-1 chord."
  (interactive (list (read-string "acme: ")))
  (setq text (string-trim text))
  (cond
   ((string-empty-p text) nil)
   ((string-match "\\`\\([<|>]\\)[ \t]*\\(.*\\)\\'" text)
    (acme-pipe (match-string 1 text) (match-string 2 text)))
   (t
    (let* ((sp (split-string text "[ \t]+" t))
           (name (car sp))
           (args (string-join (cdr sp) " "))
           (args (cond ((and extra (string-empty-p args)) extra)
                       (extra (concat args " " extra))
                       (t args)))
           (fn (cdr (assoc name acme-builtins))))
      (if fn (funcall fn args) (acme-run text extra))))))

(provide 'acme-exec)
;;; acme-exec.el ends here
