;;; acme-mouse.el --- The acme mouse language -*- lexical-binding: t; -*-

;; B1 selects.  B2 executes.  B3 looks.
;; Chords (acme(1) "Chords of mouse buttons"):
;;   1 held, tap 2       Cut
;;   1 held, tap 3       Paste
;;   1 held, 2 then 3    Snarf (cut + paste back; buffer left undirtied)
;;   2 held, click 1     append the last B1 text as a final argument
;; Shift+B3 looks backward.  Ctrl+B1 simulates B2, Alt+B1 simulates B3.

(require 'cl-lib)

(declare-function acme-execute "acme-exec")
(declare-function acme-look "acme-look")
(declare-function acme-cut "acme-exec")
(declare-function acme-paste "acme-exec")

(defvar acme--last-b1-text nil "Text most recently pointed at with button 1.")
(defvar acme--last-b1-addr nil "That text's address, file:#a,#b, for $acmeaddr.")
(defvar-local acme--type-start nil "Marker: where typing began since the last mouse action.")

;; acme(1): "alphanumerics and _ . - + /".  We add a few for addresses (file:12,20),
;; home dirs and env vars so B3 does the useful thing on more text.
(defconst acme-cmd-chars  "A-Za-z0-9_./+~-")
(defconst acme-file-chars "A-Za-z0-9_./+~:#,$%-")
(defconst acme-word-chars "A-Za-z0-9_")

(defun acme--expand-at (pos chars)
  "Largest run of CHARS (a skip-chars spec) containing POS; (BEG . END) or nil."
  (save-excursion
    (goto-char pos)
    (let ((re (concat "[" chars "]")))
      (when (and (or (eobp) (not (string-match-p re (char-to-string (char-after)))))
                 (not (bobp))
                 (string-match-p re (char-to-string (char-before))))
        (backward-char))
      (unless (or (eobp) (not (string-match-p re (char-to-string (char-after)))))
        (let ((p (point)) beg end)
          (skip-chars-backward chars) (setq beg (point))
          (goto-char p)
          (skip-chars-forward chars) (setq end (point))
          (cons beg end))))))

(defun acme--expand-string (pos chars &optional with-pipe)
  "Text of the token at POS.  WITH-PIPE also grabs a leading | < > so that
clicking `fmt' in `|fmt' runs the pipe."
  (let ((r (acme--expand-at pos chars)))
    (when r
      (let ((beg (car r)))
        (when (and with-pipe (> beg (point-min))
                   (memq (char-before beg) '(?| ?< ?>)))
          (setq beg (1- beg)))
        (buffer-substring-no-properties beg (cdr r))))))

(defun acme--region-p ()
  "Non-nil if there is a selection.  acme always has one; unlike
`use-region-p' this does not care whether `transient-mark-mode' is on."
  (and mark-active (mark t) (/= (point) (mark t))))

(defun acme--region-beg () (min (point) (mark t)))
(defun acme--region-end () (max (point) (mark t)))

(defun acme--set-region (beg end)
  (push-mark beg t t)
  (goto-char end)
  (setq deactivate-mark nil))

(defun acme--region-string ()
  (when (acme--region-p)
    (buffer-substring-no-properties (acme--region-beg) (acme--region-end))))

(defun acme--remember-b1 ()
  (when (acme--region-p)
    (setq acme--last-b1-text (acme--region-string)
          acme--last-b1-addr (format "%s:#%d,#%d"
                                     (or buffer-file-name (buffer-name))
                                     (1- (acme--region-beg)) (1- (acme--region-end))))))

(defun acme--select-double (pos)
  "acme/sam double-click: a bracketed/quoted run if on a delimiter, else a word,
else the whole line when clicked at its edge."
  (goto-char pos)
  (let ((ch (char-after)) (pch (char-before)))
    (cond
     ((and ch (memq ch '(?\( ?\[ ?\{)))
      (condition-case nil (acme--set-region (1+ pos) (1- (scan-sexps pos 1)))
        (error (acme--set-region pos (1+ pos)))))
     ((and pch (memq pch '(?\) ?\] ?\})))
      (condition-case nil (acme--set-region (1+ (scan-sexps pos -1)) (1- pos))
        (error nil)))
     ((and ch (memq ch '(?\" ?\' ?`)))
      (let ((close (save-excursion (forward-char) (search-forward (char-to-string ch) (line-end-position) t))))
        (if close (acme--set-region (1+ pos) (1- close)) (acme--set-region pos (1+ pos)))))
     ((or (bolp) (eolp))
      (acme--set-region (line-beginning-position) (min (point-max) (1+ (line-end-position)))))
     (t (let ((r (acme--expand-at pos acme-word-chars)))
          (if r (acme--set-region (car r) (cdr r))
            (acme--set-region pos (min (point-max) (1+ pos)))))))))

(defun acme--posn-to-window-point (posn win)
  (and (eq (posn-window posn) win)
       (let ((p (posn-point posn))) (and (integer-or-marker-p p) p))))

;;;; Button 1 --------------------------------------------------------------

(defun acme-mouse-1 (event)
  "Acme button 1: select, with 1-2 (Cut) and 1-3 (Paste) chords."
  (interactive "e")
  (mouse-minibuffer-check event)
  (let* ((posn (event-start event))
         (win (posn-window posn))
         (start (posn-point posn))
         (clicks (or (event-click-count event) 1))
         (chord nil) (moved nil)
         modified-before)
    (when (window-live-p win) (select-window win))
    (unless (integer-or-marker-p start) (setq start (point)))
    (setq acme--type-start nil)
    (deactivate-mark)
    (goto-char start)
    (cond ((>= clicks 3) (acme--set-region (line-beginning-position)
                                           (min (point-max) (1+ (line-end-position)))))
          ((= clicks 2) (acme--select-double start)))
    (setq modified-before (buffer-modified-p))
    (track-mouse
      (setq track-mouse 'drag-tracking)
      (catch 'acme--up
        (while t
          (let ((ev (read-event)))
            (pcase (car-safe ev)
              ('mouse-movement
               (unless chord
                 (let ((p (acme--posn-to-window-point (event-end ev) win)))
                   (when (and p (/= p start))
                     (setq moved t)
                     (acme--set-region start p)))))
              ('down-mouse-2 (push 2 chord) (acme-cut))
              ('down-mouse-3 (push 3 chord) (acme-paste))
              ((or 'mouse-1 'drag-mouse-1 'double-mouse-1 'triple-mouse-1
                   'double-drag-mouse-1 'triple-drag-mouse-1)
               (throw 'acme--up nil))
              (_ (unless (and (consp ev) (memq (car ev) '(mouse-2 mouse-3)))
                   (push ev unread-command-events)
                   (throw 'acme--up nil))))))))
    (when (equal chord '(3 2))            ; 2 then 3 = Snarf, undirtied
      (set-buffer-modified-p modified-before))
    (when (and (acme--region-p) (= (point) (mark))) (deactivate-mark))
    (when (and (not moved) (not chord) (< clicks 2)) (deactivate-mark))
    (acme--remember-b1)))

;;;; Button 2 --------------------------------------------------------------

(defun acme--sweep (event &rest chord-handlers)
  "Track a B2/B3 press from EVENT until release.
Returns (TEXT . ARG): TEXT is the swept text, or nil if it was a click;
ARG is set by chord handlers.  CHORD-HANDLERS is a plist of event-type -> fn."
  (let* ((posn (event-start event))
         (win (posn-window posn))
         (start (posn-point posn))
         (end nil) (arg nil)
         (btn (event-basic-type event))
         (ups (list btn (intern (format "drag-%s" btn))
                    (intern (format "double-%s" btn)) (intern (format "triple-%s" btn)))))
    (when (window-live-p win) (select-window win))
    (unless (integer-or-marker-p start) (setq start (point)))
    (track-mouse
      (setq track-mouse 'drag-tracking)
      (catch 'acme--up
        (while t
          (let ((ev (read-event)))
            (cond
             ((eq (car-safe ev) 'mouse-movement)
              (let ((p (acme--posn-to-window-point (event-end ev) win)))
                (when p (setq end (and (/= p start) p)))))
             ((plist-get chord-handlers (car-safe ev))
              (setq arg (funcall (plist-get chord-handlers (car-safe ev)))))
             ((memq (car-safe ev) ups) (throw 'acme--up nil))
             ((and (consp ev) (string-prefix-p "mouse-" (symbol-name (car ev)))) nil)
             (t (push ev unread-command-events) (throw 'acme--up nil)))))))
    (list start end arg)))

(defun acme--indicated (start end chars)
  "acme(1)'s rule for what a B2/B3 action indicates.
Returns (TEXT BEG END): the swept text; else the B1 selection if the click
landed inside it; else the expansion of the token at the click."
  (cond
   (end (list (buffer-substring-no-properties (min start end) (max start end))
              (min start end) (max start end)))
   ((and (acme--region-p) (>= start (acme--region-beg)) (<= start (acme--region-end)))
    (list (acme--region-string) (acme--region-beg) (acme--region-end)))
   (t (let ((r (acme--expand-at start chars)))
        (when r
          (let ((beg (car r)))
            (when (and (> beg (point-min)) (memq (char-before beg) '(?| ?< ?>)))
              (setq beg (1- beg)))
            (list (buffer-substring-no-properties beg (cdr r)) beg (cdr r))))))))

(defun acme--indicated-text (start end chars)
  (car (acme--indicated start end chars)))

(defun acme-mouse-2 (event)
  "Acme button 2: execute.  Hold 2 and click 1 to append the last B1 text as an argument."
  (interactive "e")
  (mouse-minibuffer-check event)
  (pcase-let ((`(,start ,end ,arg)
               (acme--sweep event 'down-mouse-1
                            (lambda () (or acme--last-b1-text (acme--region-string))))))
    (let ((text (acme--indicated-text start end acme-cmd-chars)))
      (when (and text (not (string-blank-p text)))
        (acme-execute (string-trim text) arg)))))

;;;; Button 3 --------------------------------------------------------------

(defun acme-mouse-3 (event)
  "Acme button 3: look (plumb).  Shift searches backward."
  (interactive "e")
  (mouse-minibuffer-check event)
  (let ((backward (memq 'shift (event-modifiers event))))
    (pcase-let ((`(,start ,end ,_) (acme--sweep event)))
      (pcase-let ((`(,text ,tbeg ,tend)
                   (or (acme--indicated start end acme-file-chars) '(nil nil nil))))
        (when (and text (not (string-blank-p text)))
          ;; acme(1): a search starts from the indicated text, so clicking a
          ;; word finds its *next* occurrence, and clicking again the one after
          (when tend
            (goto-char (if backward (or tbeg tend) tend))
            (setq mark-active nil))
          (acme-look (string-trim text) backward))))))

;;;; ESC ------------------------------------------------------------------

(defun acme--pre-command ()
  (cond
   ((eq this-command 'self-insert-command)
    (unless acme--type-start (setq acme--type-start (copy-marker (point) nil))))
   ((memq this-command '(acme-esc newline)) nil)
   (t (setq acme--type-start nil))))

(defun acme-esc ()
  "acme(1) ESC: select the text typed since the last mouse action;
with text already selected, Cut it."
  (interactive)
  (cond
   ((acme--region-p) (acme-cut))
   ((and acme--type-start (marker-buffer acme--type-start)
         (< acme--type-start (point)))
    (acme--set-region (marker-position acme--type-start) (point))
    (acme--remember-b1))
   (t (keyboard-quit))))

(defvar acme-mouse-map
  (let ((m (make-sparse-keymap)))
    (dolist (b '([down-mouse-1] [double-down-mouse-1] [triple-down-mouse-1]))
      (define-key m b #'acme-mouse-1))
    (dolist (b '([down-mouse-2] [double-down-mouse-2] [C-down-mouse-1]))
      (define-key m b #'acme-mouse-2))
    (dolist (b '([down-mouse-3] [double-down-mouse-3] [S-down-mouse-3] [M-down-mouse-1]))
      (define-key m b #'acme-mouse-3))
    ;; swallow the releases so nothing else acts on them
    (dolist (b '([mouse-1] [mouse-2] [mouse-3] [drag-mouse-1] [drag-mouse-2] [drag-mouse-3]
                 [double-mouse-1] [triple-mouse-1] [double-mouse-2] [double-mouse-3]
                 [C-mouse-1] [M-mouse-1] [S-mouse-3] [double-drag-mouse-1] [triple-drag-mouse-1]))
      (define-key m b #'ignore))
    m)
  "Keymap active in `acme-mode'.")

(provide 'acme-mouse)
;;; acme-mouse.el ends here
