;;; po-mode-test.el --- Tests for PO editing and charset detection -*- lexical-binding: t; -*-

;;; Commentary:
;; Exercise PO editing and optional compatibility code on synthetic inputs.

;;; Code:

(require 'cl-lib)
(require 'ert)
(require 'po-compat)
(require 'po-mode)

(defvar po-entry-type)
(defvar po-fuzzy-counter)
(defvar po-obsolete-counter)
(defvar po-translated-counter)
(defvar po-untranslated-counter)

(ert-deftest po-mode-test-counts-and-navigation ()
  (with-temp-buffer
    (insert "msgid \"\"\nmsgstr \"Catalog header\\n\"\n\n"
            "msgid \"One\"\nmsgstr \"First\"\n\n"
            "#, fuzzy\nmsgid \"Two\"\nmsgstr \"Second\"\n\n"
            "msgid \"Three\"\nmsgstr \"\"\n\n"
            "#~ msgid \"Four\"\n#~ msgstr \"Old\"\n")
    (goto-char (point-min))
    (let ((po-auto-update-file-header nil))
      (po-mode))
    (should (eq major-mode 'po-mode))
    (should buffer-read-only)
    (should (equal (list po-translated-counter po-fuzzy-counter
                         po-untranslated-counter po-obsolete-counter)
                   '(1 1 1 1)))
    (po-next-untranslated-entry)
    (should (eq po-entry-type 'untranslated))
    (should (equal (po-get-msgid) "Three"))
    (should (po-set-msgstr-form "Third"))
    (should (equal (po-get-msgstr-form) "Third"))
    (should (eq po-entry-type 'translated))
    (should (= po-untranslated-counter 0))
    (should (= po-translated-counter 2))))

(ert-deftest po-mode-test-quoting-round-trip ()
  (let ((original "Quote \" and backslash \\.\nOther:\t\r\n"))
    (with-temp-buffer
      (insert (po-eval-requoted original "msgstr" nil))
      (goto-char (point-min))
      (should (re-search-forward po-any-msgstr-form-regexp nil t))
      (should (equal (po-extract-unquoted
                      (current-buffer) (match-beginning 0) (match-end 0))
                     original)))))

(ert-deftest po-mode-test-revision-hook-is-local ()
  (let ((original (default-value 'write-contents-functions)))
    (with-temp-buffer
      (insert "msgid \"Hello\"\nmsgstr \"Bonjour\"\n")
      (goto-char (point-min))
      (let ((po-auto-update-file-header nil))
        (po-mode))
      (should (local-variable-p 'write-contents-functions))
      (should (memq 'po-replace-revision-date write-contents-functions)))
    (should (equal (default-value 'write-contents-functions) original))
    (with-temp-buffer
      (should-not
       (memq 'po-replace-revision-date write-contents-functions)))))

(ert-deftest po-mode-test-charset-after-long-comment ()
  (let ((file (make-temp-file "po-mode-test-")))
    (unwind-protect
        (progn
          (with-temp-file file
            (insert "# " (make-string 4200 ?x) "\n"
                    "msgid \"\"\nmsgstr \"\"\n"
                    "\"Content-Type: text/plain; charset=UTF-8\\n\"\n"))
          (with-temp-buffer
            (should (equal (po-find-charset file) "UTF-8")))
          (should (equal (po-find-file-coding-system
                          (list 'insert-file-contents file))
                         '(utf-8))))
      (delete-file file))))

(ert-deftest po-mode-test-unknown-codepage-falls-back ()
  (let ((file (make-temp-file "po-mode-test-")))
    (unwind-protect
        (progn
          (with-temp-file file
            (insert "msgid \"\"\nmsgstr \"\"\n"
                    "\"Content-Type: text/plain; charset=CP999\\n\"\n"))
          (should (equal (po-find-file-coding-system
                          (list 'insert-file-contents file))
                         '(no-conversion))))
      (delete-file file))))

(ert-deftest po-mode-test-ediff-uses-generated-buffer-identities ()
  (let ((source (generate-new-buffer " *po-mode-test-source*"))
        (occupied (get-buffer-create " *po-mode-test-variant-b*"))
        compared1 compared2)
    (unwind-protect
        (with-temp-buffer
          (with-current-buffer occupied
            (insert "Already open"))
          (setq-local po-subedit-back-pointer
                      (list (with-current-buffer source (point-marker))))
          (insert "Left\n"
                  "#-#-#-#-#   *po-mode-test-variant-b*  #-#-#-#-#\n"
                  "Right\n"
                  "#-#-#-#-#  third  #-#-#-#-#\n"
                  "Third<")
          (cl-letf (((symbol-function 'ediff-buffers)
                     (lambda (first second)
                       (setq compared1 first compared2 second)
                       (should (bufferp first))
                       (should (bufferp second))
                       (should-not (eq second occupied))
                       (with-current-buffer second
                         (should (equal (buffer-string) "Right\n"))
                         (goto-char (point-min))
                         (insert "Merged "))))
                    ((symbol-function 'recursive-edit) #'ignore)
                    ((symbol-function 'pop-to-buffer) #'set-buffer)
                    ((symbol-function 'display-buffer)
                     (lambda (buffer &rest _args)
                       (should (eq buffer source)))))
            (po-subedit-ediff))
          (should (equal (buffer-string)
                         (concat "Merged Right\n"
                                 "#-#-#-#-#  third  #-#-#-#-#\n"
                                 "Third<")))
          (should-not (buffer-live-p compared1))
          (should-not (buffer-live-p compared2))
          (with-current-buffer occupied
            (should (equal (buffer-string) "Already open"))))
      (kill-buffer source)
      (kill-buffer occupied))))

(provide 'po-mode-test)
;;; po-mode-test.el ends here
