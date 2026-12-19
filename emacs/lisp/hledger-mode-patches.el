(setq hledger-accounts-column 4)
(setq hledger-comments-column 0)
(setq hledger-dates-column 0)


(defun hledger-longest-account ()
  (seq-max
   (mapcar
    (lambda (c) (length c))
    hledger-accounts-cache)))

(setq hledger-amounts-min-column (+ (hledger-longest-account) 3))

(defun hledger-indent-date-line ()
  "Called when the line to indent is an account listing line."
  (indent-line-to hledger-dates-column))

(defun hledger-indent-comment-line ()
  "Called when the line to indent is an account listing line."
  (indent-line-to hledger-comments-column))

(defun hledger-indent-account-line ()
  "Called when the line to indent is an account listing line."
  (indent-line-to hledger-accounts-column))

; TODO: make above function indent numbers and currencies 

(defun hledger-indent-empty-line ()
  "Called when the line to be indented is empty."
  (cond
   ((hledger-prev-line-emptyp)   (hledger-insert-date))
   ((hledger-prev-has-datep) (if (= (current-indentation) hledger-accounts-column)
				 (hledger-insert-comment)
			       (hledger-delete-cur-line)
			       (indent-line-to hledger-accounts-column)))
   ((hledger-prev-has-commentp) (hledger-insert-comment))
   ((hledger-prev-has-accp) (indent-line-to hledger-accounts-column))))

(defun hledger-indent-line ()
  "Indent the current line."
  (cond
   ((hledger-cur-line-emptyp)               (hledger-indent-empty-line))
   ((hledger-cur-has-datep)                 (hledger-indent-date-line))
   ((hledger-cur-starts-with-semicolp)      (hledger-indent-comment-line))
   ((hledger-cur-has-accp)                  (hledger-indent-account-line)))
  (end-of-visual-line))

(defun hledger-indent-region-function (start end)
  "Indent region (START END) according to `hledger-mode'.
We need a separate function because we do different stuff while
interactively editing an entry."
  (save-excursion
    (goto-char start)
    (while (< (point) end)
      (beginning-of-line)
      (cond
       ((hledger-cur-has-datep) (indent-line-to hledger-dates-column))
       ((hledger-cur-starts-with-semicolp) (indent-line-to hledger-comments-column))
       ((hledger-cur-has-accp) (indent-line-to hledger-accounts-column)))
      (forward-line 1))))

