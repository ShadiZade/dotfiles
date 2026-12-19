(setq hledger-accounts-column 4)
(setq hledger-comments-column 0)
(setq hledger-dates-column 0)

(defun hledger-get-commodities (&optional string buffer)
  "Return list of account names with STRING infix present.
STRING can be multiple words separated by a space."
  (let* ((dest-buffer (make-temp-name "hledger-output-"))
         (constant-args (list "-I" "-f" (if buffer "-" hledger-jfile) "commodities"))
         (full-args (if (null string)
                        constant-args
                      (append constant-args (list string))))
         (exit-code (if buffer
                        (with-current-buffer buffer
                          (apply #'call-process-region nil nil "hledger" nil dest-buffer nil full-args))
                      (apply #'call-process "hledger" nil dest-buffer nil full-args)))
         (output (string-trim-right (with-current-buffer dest-buffer
                                      (buffer-string)))))
    (kill-buffer dest-buffer)
    (when (= exit-code 0)
      (split-string output "\n"))))

(defun hledger-longest-account ()
  (seq-max
   (mapcar
    (lambda (c) (length c))
    hledger-accounts-cache)))

(setq hledger-commodities-column (+ (hledger-longest-account) hledger-accounts-column 3))

(defun hledger-indent-date-line ()
  "Called when the line to indent is a date listing line."
  (if (= (current-indentation) hledger-dates-column)
      (call-hledger-company)
    (indent-line-to hledger-dates-column)))

(defun hledger-indent-comment-line ()
  "Called when the line to indent is a comment listing line."
  (indent-line-to hledger-comments-column))


(defun hledger-indent-account-line ()
"Called when the line to indent is an account listing line."
(if (= (current-indentation) hledger-accounts-column)
    (if (= (current-column) hledger-commodities-column)
	(call-hledger-company)
      (move-to-column hledger-commodities-column t))
  (indent-line-to hledger-accounts-column)))
; TODO: make above function indent numbers and currencies 

(defun hledger-indent-empty-line ()
  "Called when the line to be indented is empty."
  (cond
   ((hledger-prev-line-emptyp)   (hledger-insert-date))
   ((hledger-prev-has-datep) (if (= (current-indentation) hledger-accounts-column)
				 (call-hledger-company)
			       (indent-line-to hledger-accounts-column)))
   ((hledger-prev-has-commentp) (hledger-insert-comment))
   ((hledger-prev-has-accp) (indent-line-to hledger-accounts-column))))

(defun hledger-cur-starts-with-datep ()
  (or
   (hledger-cur-has-date-and-descp)
   (hledger-cur-has-datep)))

(defun hledger-indent-line ()
  "Indent the current line."
  (cond
   ((hledger-cur-line-emptyp)               (hledger-indent-empty-line))
   ((hledger-cur-starts-with-datep)         (hledger-indent-date-line))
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

(set (make-local-variable 'company-backends) 'hledger-company)

(defun hledger-company (command &optional arg &rest ignored)
  "Company backend for ‘hledger-mode’."
  (interactive (list 'interactive))
					;	      (message (concat "arg's value is: " arg))
  (pcase command
    (`interactive (company-begin-backend 'hledger-company))
    (`prefix (and (eq major-mode 'hledger-mode)
		  (company-grab-symbol)))
    (`candidates
     (cond
      ((or (hledger-prev-has-datep) (hledger-prev-has-accp))
       (if (= (current-column) hledger-commodities-column)
	   (hledger-company-complete-commodity arg)
	 (hledger-company-complete-account arg)))
     ))))

(defun hledger-company-complete-account (arg)
  "~Shadi: this function calls the candidate list for hledger-company only when an account is about to be entered"
      (delq nil (mapcar (lambda (c)
			  (and (string-match-p arg c) c)) ; changed string-{prefix->match}-p
			hledger-accounts-cache)))

(defun hledger-company-complete-commodity (arg)
  "~Shadi: this function calls the candidate list for hledger-company only when an account is about to be entered"
      (delq nil (mapcar (lambda (c)
			  (and (string-match-p arg c) c)) ; changed string-{prefix->match}-p
			(hledger-get-commodities))))

(defun call-hledger-company ()
  (interactive)
  (cond
   ((hledger-cur-starts-with-datep)
    (company-begin-backend 'company-dabbrev))
   ((hledger-cur-starts-with-semicolp)
    (company-begin-backend 'company-dabbrev))
   ((or (hledger-prev-has-datep) (hledger-prev-has-accp))
    (company-begin-backend 'hledger-company))))
