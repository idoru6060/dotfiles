;;; my-functions.el --- Personal helper functions -*- lexical-binding: t; -*-

;;; Commentary:
;; Small interactive commands of my own.  Loaded from init.el.
;; Evaluate one defun with C-M-x, or the whole file with M-x eval-buffer.

;;; Code:

(defun my/insert-date ()
  "Insert today's date as YYYY-MM-DD at point."
  (interactive)
  (insert (format-time-string "%Y-%m-%d")))

(defun my/copy-file-path ()
  "Copy the current buffer's file path to the kill ring."
  (interactive)
  (if-let* ((path (buffer-file-name)))
      (progn (kill-new path)
             (message "Copied: %s" path))
    (user-error "Buffer is not visiting a file")))

(defun my/duplicate-line (&optional n)
  "Duplicate the current line N times (default 1) below it."
  (interactive "p")
  (let ((line (buffer-substring (line-beginning-position) (line-end-position)))
        (col (current-column)))
    (save-excursion
      (end-of-line)
      (dotimes (_ (or n 1))
        (insert "\n" line)))
    (forward-line 1)
    (move-to-column col)))

(defun my/delete-trailing-whitespace-buffer ()
  "Delete trailing whitespace in the buffer and report how many lines changed."
  (interactive)
  (let ((before (buffer-hash)))
    (delete-trailing-whitespace)
    (message (if (equal before (buffer-hash))
                 "No trailing whitespace"
               "Trailing whitespace removed"))))

(defun my/rename-file-and-buffer (new-name)
  "Rename the current file and buffer to NEW-NAME."
  (interactive
   (list (read-file-name "Rename to: " nil nil nil
                         (file-name-nondirectory (or (buffer-file-name) "")))))
  (let ((old (buffer-file-name)))
    (unless old (user-error "Buffer is not visiting a file"))
    (when (file-exists-p new-name)
      (user-error "%s already exists" new-name))
    (rename-file old new-name)
    (set-visited-file-name new-name t t)
    (message "Renamed to %s" new-name)))

(defun my/sort-lines-in-region-or-buffer ()
  "Sort lines alphabetically in the active region, or the whole buffer."
  (interactive)
  (if (use-region-p)
      (sort-lines nil (region-beginning) (region-end))
    (sort-lines nil (point-min) (point-max))))

(defun my/word-count ()
  "Show the number of lines, words and characters in the region or buffer."
  (interactive)
  (let ((beg (if (use-region-p) (region-beginning) (point-min)))
        (end (if (use-region-p) (region-end) (point-max))))
    (message "%d lines, %d words, %d chars"
             (count-lines beg end)
             (count-words beg end)
             (- end beg))))

(defun my/open-init-file ()
  "Open the Emacs init file."
  (interactive)
  (find-file user-init-file))

(defun my/org-roam-search ()
  "Full-text search every org-roam note with ripgrep."
  (interactive)
  (require 'org-roam)
  (consult-ripgrep org-roam-directory))

(provide 'my-functions)
;;; my-functions.el ends here
