;;; acme-tag.el --- Window tags as header lines -*- lexical-binding: t; -*-

;; acme(1) "Windows": name, commands, a bar, then anything you like.
;;   /home/you/x.c Del Snarf Undo Put | Look Edit ,x/foo/d
;; B2 on a word executes it; B2 right of the bar runs everything after the bar
;; (real acme makes you sweep; header lines can't be swept, so this is the
;; compromise).  B1 on the tag edits the free text after the bar.

(require 'acme-col)
(require 'acme-mouse)

(declare-function acme-execute "acme-exec")
(declare-function acme-look "acme-look")

(defvar-local acme-tag-extra ""
  "Free text to the right of the bar in this window's tag.")

(defvar acme-tag-map
  (let ((m (make-sparse-keymap)))
    (define-key m [header-line down-mouse-1] #'acme-tag-edit)
    (define-key m [header-line down-mouse-2] #'acme-tag-execute)
    (define-key m [header-line down-mouse-3] #'acme-tag-look)
    (define-key m [header-line mouse-1] #'ignore)
    (define-key m [header-line mouse-2] #'ignore)
    (define-key m [header-line mouse-3] #'ignore)
    m))

(defun acme-tag-commands ()
  "Commands acme keeps to the left of the bar, in acme's order."
  (append '("Del" "Snarf")
          (and buffer-undo-list (not (eq buffer-undo-list t)) '("Undo"))
          (and (buffer-file-name) (buffer-modified-p) '("Put"))
          (and (or (buffer-file-name) (derived-mode-p 'dired-mode)) '("Get"))
          (and (derived-mode-p 'comint-mode) '("Send"))))

(defun acme-tag-string ()
  (let* ((dirty (and (buffer-file-name) (buffer-modified-p)))
         (box (if dirty "■" "□"))
         (name (acme-buffer-name (current-buffer)))
         (s (format "%s %s %s | Look Edit %s"
                    box name (string-join (acme-tag-commands) " ") acme-tag-extra)))
    (propertize s 'keymap acme-tag-map 'face 'header-line 'help-echo
                "B1: edit tag  B2: execute  B3: look")))

(defun acme--tag-click-string (event)
  "Return (STRING . INDEX) for a header-line click, or nil."
  (let ((ps (posn-string (event-start event))))
    (and (consp ps) (stringp (car ps)) ps)))

(defun acme--string-token (str idx chars)
  "The token of CHARS around IDX in STR."
  (with-temp-buffer
    (insert str)
    (let ((r (acme--expand-at (min (1+ idx) (point-max)) chars)))
      (when r
        (let ((beg (car r)))
          (when (and (> beg 1) (memq (char-before beg) '(?| ?< ?>)))
            (setq beg (1- beg)))
          (buffer-substring beg (cdr r)))))))

(defun acme--tag-box-p (ps)
  "Non-nil if PS is a click on the layout box, the square at the tag's left."
  (and ps (= (cdr ps) 0)))

(defun acme-tag-execute (event)
  "B2 in the tag; on the layout box, grow the window as much as it can."
  (interactive "e")
  (let* ((win (posn-window (event-start event)))
         (ps (acme--tag-click-string event)))
    (when (window-live-p win) (select-window win))
    (if (acme--tag-box-p ps) (acme-grow 'max)
    (when ps
      (let* ((str (car ps)) (idx (cdr ps))
             (bar (string-search " | " str)))
        (if (and bar (> idx (+ bar 2)))
            ;; right of the bar: run the whole free text
            (let ((text (string-trim (substring str (+ bar 3)))))
              (unless (string-empty-p text) (acme-execute text)))
          (let ((tok (acme--string-token str idx acme-cmd-chars)))
            (when tok (acme-execute tok)))))))))

(defun acme-tag-look (event)
  "B3 in the tag; on the layout box, take over the column."
  (interactive "e")
  (let* ((win (posn-window (event-start event)))
         (ps (acme--tag-click-string event)))
    (when (window-live-p win) (select-window win))
    (cond
     ((acme--tag-box-p ps) (acme-grow 'full))
     (ps (let ((tok (acme--string-token (car ps) (cdr ps) acme-file-chars)))
           (when tok (acme-look tok (memq 'shift (event-modifiers event)))))))))

(defun acme-tag-edit (event)
  "B1 in the tag: edit the free text right of the bar.
On the layout box, grow the window a little."
  (interactive "e")
  (let ((win (posn-window (event-start event)))
        (ps (acme--tag-click-string event)))
    (when (window-live-p win) (select-window win))
    (if (acme--tag-box-p ps) (acme-grow)
    (setq acme-tag-extra
          (read-string (format "%s | " (acme-buffer-name (current-buffer)))
                       acme-tag-extra))
    (force-mode-line-update))))

(defun acme-tag-edit-here ()
  "Keyboard route to editing this window's tag."
  (interactive)
  (setq acme-tag-extra (read-string (format "%s | " (acme-buffer-name (current-buffer)))
                                    acme-tag-extra))
  (force-mode-line-update))

(defconst acme--tag-format '(:eval (acme-tag-string))
  "The value every acme window's `header-line-format' takes.")

(defun acme-tag-install ()
  "Give the current buffer an acme tag."
  (unless (minibufferp)
    (setq header-line-format acme--tag-format)))

(provide 'acme-tag)
;;; acme-tag.el ends here
