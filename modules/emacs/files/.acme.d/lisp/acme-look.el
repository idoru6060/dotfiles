;;; acme-look.el --- Button 3: plumbing and Look -*- lexical-binding: t; -*-

;; acme(1) "Mouse button 3", in order:
;;   :addr        evaluate a sam address in this window
;;   <file>       an include file
;;   file[:addr]  open the file, evaluate the address
;;   anything     literal text, searched for in this body
;; plus the plumbing conventions everyone actually relies on: URLs and man pages.

(require 'cl-lib)
(require 'acme-col)
(require 'acme-mouse)
(require 'acme-exec)

(declare-function acme-edit-goto-address "acme-edit")

(defcustom acme-include-dirs '("/usr/include" "/usr/local/include")
  "Directories searched for <include> files (acme's Incl list)."
  :type '(repeat directory) :group 'acme)

(defcustom acme-use-plumber nil
  "Non-nil: hand unresolved text to plumb(1) before giving up and searching."
  :type 'boolean :group 'acme)

(defun acme--resolve-file (name)
  "NAME as an existing file, relative to this window's directory context."
  (when (and name (not (string-empty-p name)))
    (let* ((name (if (string-prefix-p "~" name) (expand-file-name name) name))
           (f (if (file-name-absolute-p name) name
                (expand-file-name name (acme-context-dir)))))
      (and (file-exists-p f) f))))

(defun acme--split-addr (text)
  "Split TEXT into (FILE . ADDR); nil if no existing file is named."
  (or (let ((f (acme--resolve-file text))) (and f (cons f nil)))
      ;; peel a trailing :addr, longest file name first
      (let ((idx (length text)) res)
        (while (and (not res) (setq idx (cl-position ?: text :from-end t :end idx)))
          (let ((f (acme--resolve-file (substring text 0 idx))))
            (when f (setq res (cons f (substring text (1+ idx)))))))
        res)))

(defun acme--open (file addr)
  (let* ((buf (if (file-directory-p file) (dired-noselect file) (find-file-noselect file)))
         (win (or (get-buffer-window buf) (acme-display-buffer buf nil))))
    (select-window win)
    (when (and addr (not (string-empty-p addr)))
      (if (string-match-p "\\`[0-9]+\\'" addr)
          (progn (goto-char (point-min))
                 (forward-line (1- (string-to-number addr)))
                 (acme--set-region (line-beginning-position) (line-end-position)))
        (acme-edit-goto-address addr)))
    (recenter)))

(defun acme--search-body (text &optional backward)
  "Literal, case-sensitive search, wrapping, selecting the hit (acme's B3 default)."
  (let ((case-fold-search nil)
        (from (cond ((not (acme--region-p)) (point))
                    (backward (acme--region-beg))
                    (t (acme--region-end))))
        b e)
    (save-excursion
      (goto-char from)
      (if (if backward (search-backward text nil t) (search-forward text nil t))
          (setq b (match-beginning 0) e (match-end 0))
        (goto-char (if backward (point-max) (point-min)))
        (when (if backward (search-backward text nil t) (search-forward text nil t))
          (setq b (match-beginning 0) e (match-end 0)))))
    (if b (progn (acme--set-region b e) (recenter) t)
      (acme-message "%s: not found" text)
      nil)))

(defun acme-look (text &optional backward)
  "Acme button 3 on TEXT.  BACKWARD (shift) reverses any search."
  (interactive (list (read-string "Look: ")))
  (setq text (string-trim text))
  ;; compiler diagnostics arrive as "file.c:27:" — the trailing punctuation is
  ;; never part of the name
  (unless (string-match-p "\\`[a-z]+://" text)
    (setq text (replace-regexp-in-string "[:,;]+\\'" "" text)))
  (cond
   ((string-empty-p text) nil)

   ;; :addr — a sam address in this window
   ((string-prefix-p ":" text) (acme-edit-goto-address (substring text 1) backward))

   ;; URLs
   ((string-match-p "\\`\\(https?\\|ftp\\|mailto\\|file\\)://" text) (browse-url text))
   ((string-match-p "\\`www\\.[^ ]+\\'" text) (browse-url (concat "https://" text)))

   ;; man page reference:  printf(3)
   ((string-match "\\`\\([A-Za-z0-9_.-]+\\)(\\([0-9]\\)[a-zA-Z]?)\\'" text)
    (man (format "%s(%s)" (match-string 1 text) (match-string 2 text))))

   ;; <include.h>
   ((string-match "\\`<\\(.+\\)>\\'" text)
    (let* ((n (match-string 1 text))
           (f (cl-some (lambda (d) (let ((p (expand-file-name n d))) (and (file-exists-p p) p)))
                       acme-include-dirs)))
      (if f (acme--open f nil) (acme-message "%s: not found" text))))

   ;; file, optionally with an address
   ((acme--split-addr text)
    (let ((fa (acme--split-addr text))) (acme--open (car fa) (cdr fa))))

   ;; an existing window by name
   ((get-buffer text)
    (select-window (or (get-buffer-window text) (acme-display-buffer (get-buffer text) nil))))

   (acme-use-plumber
    (if (zerop (call-process "plumb" nil nil nil text))
        t (acme--search-body text backward)))

   (t (acme--search-body text backward))))

(provide 'acme-look)
;;; acme-look.el ends here
