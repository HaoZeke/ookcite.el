;;; oc-ookcite-test.el --- Tests for oc-ookcite -*- lexical-binding: t; -*-

(require 'ert)
(setq load-prefer-newer t)
(add-to-list 'load-path
             (file-name-directory
              (directory-file-name
               (file-name-directory load-file-name))))
(require 'oc-ookcite)

(defvar org-hugo-pandoc-cite-pandoc-args-list)

(ert-deftest oc-ookcite-test-processor-registered ()
  (let ((processor (org-cite-get-processor 'ookcite)))
    (should processor)
    (should (org-cite-processor-export-citation processor))
    (should (org-cite-processor-export-bibliography processor))
    (should (org-cite-processor-cite-styles processor))))

(ert-deftest oc-ookcite-test-escape ()
  (should (equal (oc-ookcite--escape "a&b<c>\"d") "a&amp;b&lt;c&gt;&quot;d")))

(ert-deftest oc-ookcite-test-link-cites ()
  (should (equal (oc-ookcite--link-cites
                  "(<a href=\"#citeproc_bib_item_2\">Goswami 2026</a>)"
                  '(("2" . "goswami2026")))
                 "(<a href=\"#ref-goswami2026\">Goswami 2026</a>)")))

(ert-deftest oc-ookcite-test-link-cites-several-and-unknown ()
  (should (equal (oc-ookcite--link-cites
                  (concat "<a href=\"#citeproc_bib_item_1\">A</a>; "
                          "<a href=\"#citeproc_bib_item_9\">B</a>; "
                          "<a href=\"#citeproc_bib_item_10\">C</a>")
                  '(("1" . "a") ("10" . "c")))
                 (concat "<a href=\"#ref-a\">A</a>; "
                         "<a href=\"#citeproc_bib_item_9\">B</a>; "
                         "<a href=\"#ref-c\">C</a>"))))

(defconst oc-ookcite-test--bib-html
  (concat
   "<div class=\"csl-bib-body\">\n"
   "  <div class=\"csl-entry\"><a id=\"citeproc_bib_item_1\"></a>"
   "Goswami, R. 2026. A title.</div>\n"
   "  <div class=\"csl-entry\"><a id=\"citeproc_bib_item_2\"></a>"
   "Other, A. 2020. <a href=\"https://doi.org/10.1/x\">https://doi.org/10.1/x</a>.</div>\n"
   "  <div class=\"csl-entry\"><a id=\"citeproc_bib_item_3\"></a>"
   "Book, B. 2019. A book.</div>\n"
   "</div>")
  "Bibliography HTML as citeproc-el writes it.")

(ert-deftest oc-ookcite-test-rewrite-bibliography ()
  (let ((oc-ookcite-link-doi t))
    (should
     (equal
      (oc-ookcite--rewrite-bibliography
       oc-ookcite-test--bib-html
       '(("1" . "goswami2026") ("2" . "other2020") ("3" . "book2019"))
       '(("goswami2026" . "10.1016/j.mex.2026.103851")
         ("other2020" . "10.1/x")))
      (concat
       "<div id=\"refs\" class=\"references csl-bib-body hanging-indent\">\n"
       "  <div id=\"ref-goswami2026\" class=\"csl-entry\">"
       "Goswami, R. 2026. A title. "
       "<a href=\"https://doi.org/10.1016/j.mex.2026.103851\">"
       "doi:10.1016/j.mex.2026.103851</a></div>\n"
       "  <div id=\"ref-other2020\" class=\"csl-entry\">"
       "Other, A. 2020. <a href=\"https://doi.org/10.1/x\">"
       "https://doi.org/10.1/x</a>.</div>\n"
       "  <div id=\"ref-book2019\" class=\"csl-entry\">"
       "Book, B. 2019. A book.</div>\n"
       "</div>")))))

(ert-deftest oc-ookcite-test-rewrite-bibliography-without-doi-links ()
  (let ((oc-ookcite-link-doi nil))
    (should-not
     (string-match-p
      "doi:"
      (oc-ookcite--rewrite-bibliography
       oc-ookcite-test--bib-html
       '(("1" . "goswami2026"))
       '(("goswami2026" . "10.1016/j.mex.2026.103851")))))))

(ert-deftest oc-ookcite-test-pandoc-filter-found-in-repo ()
  (should (file-exists-p (oc-ookcite-pandoc-filter-file))))

(ert-deftest oc-ookcite-test-setup-defers-until-pandoc-cite-loads ()
  (skip-unless (not (featurep 'ox-hugo-pandoc-cite)))
  (let ((org-hugo-pandoc-cite-pandoc-args-list '("--citeproc"))
        (after-load-functions nil))
    (oc-ookcite-setup-ox-hugo-pandoc)
    (should (member #'oc-ookcite--after-pandoc-cite-load after-load-functions))
    (should (equal org-hugo-pandoc-cite-pandoc-args-list '("--citeproc")))
    (oc-ookcite--after-pandoc-cite-load "/pkg/ox-hugo-pandoc-cite.el")
    (should (equal (car (last org-hugo-pandoc-cite-pandoc-args-list))
                   (concat "--lua-filter=" (oc-ookcite-pandoc-filter-file))))))

(ert-deftest oc-ookcite-test-setup-ox-hugo-pandoc-appends-after-citeproc ()
  (let ((org-hugo-pandoc-cite-pandoc-args-list '("-f" "markdown" "--citeproc")))
    (oc-ookcite--add-pandoc-filter)
    (oc-ookcite--add-pandoc-filter)
    (should (= (length org-hugo-pandoc-cite-pandoc-args-list) 4))
    (should (equal (car (last org-hugo-pandoc-cite-pandoc-args-list))
                   (concat "--lua-filter=" (oc-ookcite-pandoc-filter-file))))
    (should (equal (nth 2 org-hugo-pandoc-cite-pandoc-args-list) "--citeproc"))))

(defun oc-ookcite-test--export (processor &optional backend)
  "Export a short Org text that cites with PROCESSOR to BACKEND (default html)."
  (let ((bib (make-temp-file "ookcite-test" nil ".bib"
                             (concat "@article{goswami2026,\n"
                                     "  title = {A title},\n"
                                     "  author = {Goswami, Rohit},\n"
                                     "  date = {2026-03},\n"
                                     "  journaltitle = {MethodsX},\n"
                                     "  doi = {10.1016/j.mex.2026.103851},\n"
                                     "}\n"))))
    (org-export-string-as
     (format (concat "#+bibliography: %s\n#+cite_export: %s\n\n"
                     "See [cite:@goswami2026].\n\n#+print_bibliography:\n")
             bib processor)
     (or backend 'html) t)))

(ert-deftest oc-ookcite-test-export-html ()
  (skip-unless (require 'citeproc nil t))
  (let ((html (oc-ookcite-test--export "ookcite")))
    (should (string-match-p "<span class=\"citation\" data-cites=\"goswami2026\">"
                            html))
    (should (string-match-p "href=\"#ref-goswami2026\"" html))
    (should (string-match-p "<div id=\"refs\" class=\"references" html))
    (should (string-match-p "<div id=\"ref-goswami2026\" class=\"csl-entry\">"
                            html))
    (should (string-match-p "https://doi.org/10.1016/j.mex.2026.103851" html))
    (should-not (string-match-p "citeproc_bib_item" html))))

(ert-deftest oc-ookcite-test-export-html-matches-csl-text ()
  "The reference text is the csl text: only the markup around it changes."
  (skip-unless (require 'citeproc nil t))
  (let* ((plain (lambda (processor)
                  (string-trim
                   (replace-regexp-in-string
                    "[ \t\n]+" " "
                    (replace-regexp-in-string
                     "<[^>]+>" ""
                     (oc-ookcite-test--export processor)))))))
    (should (equal (funcall plain "csl") (funcall plain "ookcite")))))

(ert-deftest oc-ookcite-test-export-ascii-is-untouched ()
  (skip-unless (require 'citeproc nil t))
  (let ((out (oc-ookcite-test--export "ookcite" 'ascii)))
    (should-not (string-match-p "<span" out))
    (should-not (string-match-p "citeproc_bib_item" out))
    (should (string-match-p "Goswami" out))))

(provide 'oc-ookcite-test)
;;; oc-ookcite-test.el ends here
