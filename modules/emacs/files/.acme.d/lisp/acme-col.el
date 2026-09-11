;;; acme-col.el --- Acme columns on top of Emacs' window tree -*- lexical-binding: t; -*-

;; The frame's root window is split side-by-side into COLUMNS; each column
;; is split top-to-bottom into windows. `window-left-child' on the root
;; tells us whether we have columns at all.

(require 'cl-lib)

(defun acme-columns ()
  "Column root windows, left to right."
  (let* ((root (frame-root-window))
         (c (window-left-child root)))
    (if (null c) (list root)
      (let (res) (while c (push c res) (setq c (window-next-sibling c))) (nreverse res)))))

(defun acme-column-of (&optional win)
  "The column root window containing WIN (default: selected window)."
  (let* ((win (or win (selected-window)))
         (root (frame-root-window)))
    (if (null (window-left-child root)) root
      (let ((w win))
        (while (and w (not (eq (window-parent w) root))) (setq w (window-parent w)))
        (or w win)))))

(defun acme-column-windows (&optional col)
  "Live windows in COL, top to bottom."
  (let ((col (or col (acme-column-of))))
    (if (window-live-p col) (list col)
      (cl-remove-if-not (lambda (w) (eq (acme-column-of w) col))
                        (window-list nil 'no-mini)))))

(defun acme--largest-in-column (&optional col)
  (car (sort (acme-column-windows col)
             (lambda (a b) (> (window-total-height a) (window-total-height b))))))

(defun acme-display-buffer (buffer _alist)
  "Acme placement: open BUFFER in a new window in the current column,
taking space from the tallest window there.  Falls back to reusing the
least-recently-used window in the column when nothing can be split."
  (let* ((col (acme-column-of (selected-window)))
         (target (acme--largest-in-column col))
         (win (ignore-errors (split-window target nil 'below))))
    (unless win
      (setq win (or (get-lru-window nil nil t) (selected-window))))
    (set-window-buffer win buffer)
    (set-window-parameter win 'quit-restore nil)
    win))

(defun acme-newcol ()
  "Acme `Newcol': add a column at the right."
  (interactive)
  ;; split the rightmost column, not the root: splitting the root would nest a
  ;; new combination inside it rather than adding a sibling column
  (let* ((rightmost (car (last (acme-columns))))
         (w (condition-case nil (split-window rightmost nil 'right)
              (error (message "acme: no room for another column") nil))))
    (when w
      (select-window w)
      (set-window-buffer w (get-buffer-create "*scratch*"))
      (balance-windows (frame-root-window))
      w)))

(defun acme-delcol (&optional force)
  "Acme `Delcol': remove this column and its windows (refuses if dirty unless FORCE)."
  (interactive "P")
  (let* ((col (acme-column-of))
         (wins (acme-column-windows col))
         (dirty (cl-remove-if-not (lambda (w) (and (buffer-file-name (window-buffer w))
                                                   (buffer-modified-p (window-buffer w))))
                                  wins)))
    (cond
     ((= (length (acme-columns)) 1) (message "acme: can't delete last column"))
     ((and dirty (not force))
      (message "acme: column has dirty windows: %s"
               (mapconcat (lambda (w) (buffer-name (window-buffer w))) dirty " ")))
     (t (dolist (w wins) (when (window-live-p w) (ignore-errors (delete-window w))))
        (balance-windows (frame-root-window))))))

(defun acme-new (&optional files)
  "Acme `New': a fresh window in this column; with FILES (space-separated), open them."
  (interactive)
  (if (and files (not (string-empty-p files)))
      (dolist (f (split-string files "[ \t]+" t))
        (acme-display-buffer (find-file-noselect (expand-file-name f)) nil))
    (let* ((buf (generate-new-buffer "+New"))
           (win (acme-display-buffer buf nil)))
      (with-current-buffer buf (setq default-directory (acme-context-dir)))
      (select-window win))))

(defun acme-zerox ()
  "Acme `Zerox': another window on the same text."
  (interactive)
  (let ((buf (current-buffer)) (pt (point)))
    (select-window (acme-display-buffer buf nil))
    (goto-char pt)))

(defun acme-sort ()
  "Acme `Sort': windows in this column, top to bottom, by name."
  (interactive)
  (let* ((wins (acme-column-windows))
         (bufs (sort (mapcar #'window-buffer wins)
                     (lambda (a b) (string< (acme-buffer-name a) (acme-buffer-name b))))))
    (cl-mapc #'set-window-buffer wins bufs)))

(defun acme-buffer-name (buf)
  "Acme's idea of a window name: full path for files, dir/ for dirs, else buffer name."
  (with-current-buffer buf
    (cond
     ((buffer-file-name) (abbreviate-file-name (buffer-file-name)))
     ((derived-mode-p 'dired-mode) (abbreviate-file-name (file-name-as-directory default-directory)))
     (t (buffer-name)))))

(defun acme-context-dir ()
  "The directory context of the current window, per acme(1) `Directory context'."
  (cond
   ((and buffer-file-name (not (file-remote-p buffer-file-name)))
    (file-name-directory buffer-file-name))
   (t (or default-directory (expand-file-name "~/")))))

(defun acme-grow (&optional how)
  "acme(1) layout box: HOW nil grows a little, `max' grows as much as it can
while leaving the other tags visible, `full' takes over the column."
  (interactive)
  (let ((others (remq (selected-window) (acme-column-windows))))
    (pcase how
      ('full (dolist (w others) (ignore-errors (minimize-window w))))
      ('max  (dolist (w others)
               (ignore-errors (window-resize w (- 2 (window-total-height w))))))
      (_ (ignore-errors (enlarge-window 6))))))

(provide 'acme-col)
;;; acme-col.el ends here
