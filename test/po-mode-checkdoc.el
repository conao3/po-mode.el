;;; po-mode-checkdoc.el --- Strict Checkdoc entry point -*- lexical-binding: t; -*-

;;; Commentary:
;; Turn Checkdoc diagnostics into a failing batch command.

;;; Code:

(require 'checkdoc)
(require 'cl-lib)

(defun po-mode-checkdoc-batch ()
  "Run Checkdoc on the remaining command-line arguments."
  (let ((files command-line-args-left))
    (setq command-line-args-left nil)
    (cl-letf (((symbol-function 'checkdoc-error)
               (lambda (position message)
                 (error "%s:%d: %s" (buffer-name)
                        (line-number-at-pos position) message))))
      (dolist (file files)
        (checkdoc-file file)))))

(provide 'po-mode-checkdoc)
;;; po-mode-checkdoc.el ends here
