;;; acme-edit.el --- The sam(1) command language, for acme's Edit -*- lexical-binding: t; -*-

;; Addresses: . $ 0 N #N /re/ ?re? , ; a,b a;b +N -N +/re/ -/re/
;; Commands:  p d a i c s m t = x y g v { } | < > w u
;; (acme(1) omits k n q ! from sam; we also omit e f b and marks.)

(require 'cl-lib)
(require 'acme-mouse)
(require 'acme-exec)

(defvar acme-edit--str "")
(defvar acme-edit--pos 0)

(defun acme-edit--peek () (and (< acme-edit--pos (length acme-edit--str))
                               (aref acme-edit--str acme-edit--pos)))
(defun acme-edit--next () (let ((c (acme-edit--peek))) (when c (cl-incf acme-edit--pos)) c))
(defun acme-edit--skip-ws () (while (memq (acme-edit--peek) '(?\s ?\t)) (cl-incf acme-edit--pos)))
(defun acme-edit--rest () (prog1 (substring acme-edit--str acme-edit--pos)
                            (setq acme-edit--pos (length acme-edit--str))))

(defun acme-edit--number ()
  (let ((start acme-edit--pos))
    (while (and (acme-edit--peek) (<= ?0 (acme-edit--peek) ?9)) (cl-incf acme-edit--pos))
    (if (= start acme-edit--pos) nil
      (string-to-number (substring acme-edit--str start acme-edit--pos)))))

(defun acme-edit--until (delim)
  "Read up to an unescaped DELIM (or end of string), consuming it."
  (let ((out ""))
    (catch 'done
      (while t
        (let ((c (acme-edit--next)))
          (cond
           ((null c) (throw 'done nil))
           ((eq c delim) (throw 'done nil))
           ((eq c ?\\)
            (let ((d (acme-edit--next)))
              (setq out (concat out (if (eq d delim) (char-to-string delim)
                                      (concat "\\" (and d (char-to-string d))))))))
           (t (setq out (concat out (char-to-string c))))))))
    out))

;;;; Regexp / replacement translation (sam uses ERE, Emacs does not) --------

(defun acme-edit--re (s)
  "Translate a sam/ERE regexp S into an Emacs regexp."
  (let ((out "") (i 0) (n (length s)))
    (while (< i n)
      (let ((c (aref s i)))
        (cond
         ((eq c ?\\)
          (let ((d (and (< (1+ i) n) (aref s (1+ i)))))
            (setq out (concat out (pcase d
                                    (?n "\n") (?t "\t")
                                    ((or ?\( ?\) ?| ?{ ?}) (char-to-string d))
                                    ('nil "\\\\")
                                    (_ (concat "\\" (char-to-string d))))))
            (cl-incf i (if d 2 1))))
         ((memq c '(?\( ?\) ?| ?{ ?}))
          (setq out (concat out "\\" (char-to-string c))) (cl-incf i))
         (t (setq out (concat out (char-to-string c))) (cl-incf i)))))
    out))

(defun acme-edit--rep (s)
  "Translate a sam replacement S into an Emacs one (\\0 becomes \\&)."
  (let ((out "") (i 0) (n (length s)))
    (while (< i n)
      (let ((c (aref s i)))
        (cond
         ((eq c ?\\)
          (let ((d (and (< (1+ i) n) (aref s (1+ i)))))
            (setq out (concat out (pcase d
                                    (?n "\n") (?t "\t") (?0 "\\&") (?\\ "\\\\")
                                    ('nil "\\\\")
                                    (_ (concat "\\" (char-to-string d))))))
            (cl-incf i (if d 2 1))))
         (t (setq out (concat out (char-to-string c))) (cl-incf i)))))
    out))

;;;; Addresses -------------------------------------------------------------

(defun acme-edit--line (n)
  (save-excursion
    (goto-char (point-min))
    (if (= n 0) (cons (point-min) (point-min))
      (forward-line (1- n))
      (cons (point) (min (point-max) (save-excursion (forward-line 1) (point)))))))

(defun acme-edit--search (re from dir)
  (save-excursion
    (goto-char from)
    (let ((case-fold-search nil))
      (if (eq dir '+)
          (or (and (re-search-forward re nil t) (cons (match-beginning 0) (match-end 0)))
              (progn (goto-char (point-min))
                     (and (re-search-forward re nil t) (cons (match-beginning 0) (match-end 0)))))
        (or (and (re-search-backward re nil t) (cons (match-beginning 0) (match-end 0)))
            (progn (goto-char (point-max))
                   (and (re-search-backward re nil t) (cons (match-beginning 0) (match-end 0)))))))))

(defun acme-edit--simple (dot dir)
  "One simple address relative to DOT, searching in DIR (`+' or `-')."
  (let ((c (acme-edit--peek)))
    (cond
     ((eq c ?#) (acme-edit--next)
      (let* ((n (or (acme-edit--number) 1))
             (p (if (eq dir '-) (max (point-min) (- (cdr dot) n))
                  (min (point-max) (+ (point-min) n)))))
        (cons p p)))
     ((and c (<= ?0 c ?9)) (acme-edit--line (acme-edit--number)))
     ((eq c ?/) (acme-edit--next)
      (acme-edit--search (acme-edit--re (acme-edit--until ?/)) (cdr dot) '+))
     ((eq c ??) (acme-edit--next)
      (acme-edit--search (acme-edit--re (acme-edit--until ??)) (car dot) '-))
     ((eq c ?$) (acme-edit--next) (cons (point-max) (point-max)))
     ((eq c ?.) (acme-edit--next) dot)
     (t nil))))

(defun acme-edit--rel (base n dir)
  (save-excursion
    (goto-char (if (eq dir '+) (cdr base) (car base)))
    (beginning-of-line)
    (forward-line (if (eq dir '+) n (- n)))
    (cons (point) (min (point-max) (save-excursion (forward-line 1) (point))))))

(defun acme-edit--term (dot)
  "A simple address with any +/- chain applied."
  (let ((cur (acme-edit--simple dot '+)) c)
    (while (memq (setq c (acme-edit--peek)) '(?+ ?-))
      (acme-edit--next)
      (let* ((base (or cur dot))
             (dir (if (eq c ?+) '+ '-))
             (nxt (acme-edit--peek)))
        (setq cur
              (cond
               ((memq nxt '(?/ ?? ?#))
                (let ((r (acme-edit--simple base dir)))
                  (or r base)))
               ((and nxt (<= ?0 nxt ?9)) (acme-edit--rel base (acme-edit--number) dir))
               (t (acme-edit--rel base 1 dir))))))
    cur))

(defun acme-edit--addr (dot)
  "Parse a full address; nil if there is none, else (BEG . END)."
  (acme-edit--skip-ws)
  (let ((c (acme-edit--peek)) left)
    (if (memq c '(?, ?\;))
        ;; a leading , or ; : the left side defaults to the start of the file
        (progn (acme-edit--next)
               (let ((right (acme-edit--term dot)))
                 (cons (point-min) (if right (cdr right) (point-max)))))
      (setq left (acme-edit--term dot))
      (setq c (acme-edit--peek))
      (if (memq c '(?, ?\;))
          (progn
            (acme-edit--next)
            (let* ((base (if (eq c ?\;) (or left dot) dot))
                   (right (acme-edit--term base)))
              (cons (if left (car left) (point-min))
                    (if right (cdr right) (point-max)))))
        left))))

;;;; Commands --------------------------------------------------------------

(defun acme-edit--text-arg ()
  "Read the text for a i c: either /text/ or a block ending with a lone dot."
  (let ((c (acme-edit--peek)))
    (cond
     ((null c) "")
     ((eq c ?\n)
      (acme-edit--next)
      (let ((body "") line)
        (catch 'done
          (while t
            (let ((nl (string-search "\n" acme-edit--str acme-edit--pos)))
              (setq line (substring acme-edit--str acme-edit--pos (or nl (length acme-edit--str))))
              (setq acme-edit--pos (if nl (1+ nl) (length acme-edit--str)))
              (when (or (equal line ".") (null nl)) (throw 'done nil))
              (setq body (concat body line "\n")))))
        body))
     (t (acme-edit--next) (acme-edit--unescape (acme-edit--until c))))))

(defun acme-edit--unescape (s)
  (replace-regexp-in-string
   "\\\\\\(.\\)" (lambda (m) (pcase (aref m 1) (?n "\n") (?t "\t") (c (char-to-string c)))) s t t))

(defun acme-edit--matches (re range)
  "Marker pairs for every match of RE inside RANGE."
  (let ((out '()) (case-fold-search nil))
    (save-excursion
      (goto-char (car range))
      (while (and (< (point) (cdr range)) (re-search-forward re (cdr range) t))
        (push (cons (copy-marker (match-beginning 0)) (copy-marker (match-end 0) t)) out)
        (when (= (match-beginning 0) (match-end 0))
          (if (eobp) (goto-char (cdr range)) (forward-char)))))
    (nreverse out)))

(defun acme-edit--gaps (re range)
  "Marker pairs for the text between matches of RE inside RANGE (sam's y)."
  (let ((ms (acme-edit--matches re range)) (out '()) (prev (car range)))
    (dolist (m ms)
      (push (cons (copy-marker prev) (copy-marker (car m) t)) out)
      (setq prev (cdr m)))
    (push (cons (copy-marker prev) (copy-marker (cdr range) t)) out)
    (nreverse out)))

(defun acme-edit--foreach (ranges sub)
  (dolist (r ranges)
    (when (and (marker-position (car r)) (marker-position (cdr r)))
      (acme-edit--exec sub (cons (marker-position (car r)) (marker-position (cdr r)))))
    (set-marker (car r) nil) (set-marker (cdr r) nil)))

(defun acme-edit--print (range)
  (acme-errors-append (acme-errors-buffer)
                      (buffer-substring-no-properties (car range) (cdr range))))

(defun acme-edit--cmd (dot)
  "Run one command on DOT.  Returns the new dot."
  (acme-edit--skip-ws)
  (let ((c (acme-edit--next)))
    (pcase c
      ('nil (acme-edit--print dot) dot)
      (?p (acme-edit--print dot) dot)
      (?d (delete-region (car dot) (cdr dot)) (cons (car dot) (car dot)))
      (?a (let ((txt (acme-edit--text-arg)))
            (save-excursion (goto-char (cdr dot)) (insert txt))
            (cons (cdr dot) (+ (cdr dot) (length txt)))))
      (?i (let ((txt (acme-edit--text-arg)))
            (save-excursion (goto-char (car dot)) (insert txt))
            (cons (car dot) (+ (car dot) (length txt)))))
      (?c (let ((txt (acme-edit--text-arg)))
            (delete-region (car dot) (cdr dot))
            (save-excursion (goto-char (car dot)) (insert txt))
            (cons (car dot) (+ (car dot) (length txt)))))
      (?s (acme-edit--subst dot))
      (?= (let ((sharp (eq (acme-edit--peek) ?#)))
            (when sharp (acme-edit--next))
            (acme-errors-append
             (acme-errors-buffer)
             (if sharp (format "%s:#%d,#%d\n" (acme-buffer-name (current-buffer))
                               (1- (car dot)) (1- (cdr dot)))
               (format "%s:%d\n" (acme-buffer-name (current-buffer))
                       (line-number-at-pos (car dot)))))
            dot))
      (?x (let* ((d (acme-edit--next))
                 (re (acme-edit--re (acme-edit--until d)))
                 (sub (acme-edit--rest)))
            (acme-edit--foreach (acme-edit--matches re dot)
                                (if (string-blank-p sub) "p" sub))
            dot))
      (?y (let* ((d (acme-edit--next))
                 (re (acme-edit--re (acme-edit--until d)))
                 (sub (acme-edit--rest)))
            (acme-edit--foreach (acme-edit--gaps re dot)
                                (if (string-blank-p sub) "p" sub))
            dot))
      (?g (acme-edit--guard dot t))
      (?v (acme-edit--guard dot nil))
      (?m (let ((target (acme-edit--addr dot))
                (txt (buffer-substring (car dot) (cdr dot))))
            (delete-region (car dot) (cdr dot))
            (let ((p (min (point-max) (cdr (or target dot)))))
              (save-excursion (goto-char p) (insert txt))
              (cons p (+ p (length txt))))))
      (?t (let ((target (acme-edit--addr dot))
                (txt (buffer-substring (car dot) (cdr dot))))
            (let ((p (cdr (or target dot))))
              (save-excursion (goto-char p) (insert txt))
              (cons p (+ p (length txt))))))
      (?u (undo) dot)
      (?w (let ((f (string-trim (acme-edit--rest))))
            (write-region (car dot) (cdr dot)
                          (if (string-empty-p f) (buffer-file-name) (expand-file-name f)))
            dot))
      (?{ (let ((sub (acme-edit--balanced)))
            (acme-edit--exec sub dot) dot))
      ((or ?| ?< ?>)
       (save-excursion
         (acme--set-region (car dot) (cdr dot))
         (acme-pipe (char-to-string c) (string-trim (acme-edit--rest))))
       dot)
      (_ (acme-message "Edit: unknown command %c" c) dot))))

(defun acme-edit--balanced ()
  "Text up to the matching }."
  (let ((depth 1) (out ""))
    (catch 'done
      (while t
        (let ((c (acme-edit--next)))
          (cond ((null c) (throw 'done nil))
                ((eq c ?{) (cl-incf depth) (setq out (concat out "{")))
                ((eq c ?}) (cl-decf depth)
                 (if (= depth 0) (throw 'done nil) (setq out (concat out "}"))))
                (t (setq out (concat out (char-to-string c))))))))
    out))

(defun acme-edit--guard (dot want)
  (let* ((d (acme-edit--next))
         (re (acme-edit--re (acme-edit--until d)))
         (sub (acme-edit--rest))
         (hit (save-excursion
                (goto-char (car dot))
                (let ((case-fold-search nil)) (re-search-forward re (cdr dot) t)))))
    (when (eq (and hit t) want)
      (acme-edit--exec (if (string-blank-p sub) "p" sub) dot))
    dot))

(defun acme-edit--subst (dot)
  (let* ((n 1) (global nil))
    (when (and (acme-edit--peek) (<= ?0 (acme-edit--peek) ?9))
      (setq n (acme-edit--number)))
    (let* ((d (acme-edit--next))
           (re (acme-edit--re (acme-edit--until d)))
           (rep (acme-edit--rep (acme-edit--until d))))
      (while (memq (acme-edit--peek) '(?g))
        (acme-edit--next) (setq global t))
      (let ((end (copy-marker (cdr dot) t))
            (case-fold-search nil)
            (count 0) (last nil))
        (save-excursion
          (goto-char (car dot))
          (while (and (re-search-forward re end t)
                      (or global (< count n)))
            (cl-incf count)
            (when (or global (= count n))
              (replace-match rep t nil)
              (setq last (point)))
            (when (= (match-beginning 0) (match-end 0))
              (if (eobp) (goto-char end) (forward-char)))))
        (when (= count 0) (acme-message "Edit: no match for %s" re))
        (prog1 (cons (car dot) (or last (marker-position end)))
          (set-marker end nil))))))

;;;; Entry points ----------------------------------------------------------

(defun acme-edit--exec (str dot)
  "Run the sam program STR with initial DOT."
  (let ((acme-edit--str str) (acme-edit--pos 0) (dot dot))
    (while (progn (acme-edit--skip-ws) (acme-edit--peek))
      (let* ((addr (acme-edit--addr dot))
             (new (or addr dot)))
        (acme-edit--skip-ws)
        (setq dot (acme-edit--cmd new))
        (acme-edit--skip-ws)
        (when (memq (acme-edit--peek) '(?\n ?\;)) (acme-edit--next))))
    dot))

(defun acme-edit (&optional cmd)
  "acme `Edit': run CMD, a sam(1) program, on this window's body."
  (interactive (list (read-string "Edit: ")))
  (let* ((dot (if (acme--region-p) (cons (acme--region-beg) (acme--region-end))
                (cons (point) (point))))
         (result (save-match-data
                   (condition-case err (acme-edit--exec (or cmd "") dot)
                     (error (acme-message "Edit: %s" (error-message-string err)) nil)))))
    (when result
      (goto-char (min (point-max) (cdr result)))
      (when (/= (car result) (cdr result))
        (acme--set-region (car result) (cdr result))))))

(defun acme-edit-goto-address (addr &optional backward)
  "B3 on `:addr': evaluate ADDR here and select the result."
  (let* ((acme-edit--str (if backward
                             (replace-regexp-in-string "\\`/" "?" addr)
                           addr))
         (acme-edit--pos 0)
         (dot (if (acme--region-p) (cons (acme--region-beg) (acme--region-end)) (cons (point) (point))))
         (r (condition-case nil (acme-edit--addr dot) (error nil))))
    (if r (progn (acme--set-region (car r) (cdr r)) (recenter) t)
      (acme-message "?address %s" addr) nil)))

(provide 'acme-edit)
;;; acme-edit.el ends here
