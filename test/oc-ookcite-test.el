;;; oc-ookcite-test.el --- Tests for oc-ookcite -*- lexical-binding: t; -*-

(require 'ert)
(require 'cl-lib)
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

(ert-deftest oc-ookcite-test-bibliography-passes-through-without-citations ()
  (cl-letf (((symbol-function 'org-cite-csl-render-bibliography)
             (lambda (&rest _) (ert-fail "csl rendered a bibliography"))))
    (should-not (oc-ookcite-render-bibliography nil nil nil nil 'html nil))))

(defun oc-ookcite-test--citation (text)
  "Return the first citation object in the Org TEXT."
  (with-temp-buffer
    (insert text)
    (org-mode)
    (org-element-map (org-element-parse-buffer) 'citation #'identity nil t)))

(defun oc-ookcite-test--markup (text)
  "Return the Pandoc markup for the first citation in the Org TEXT."
  (oc-ookcite--pandoc-markup (oc-ookcite-test--citation text)))

(ert-deftest oc-ookcite-test-markup-styles ()
  (should (equal (oc-ookcite-test--markup "[cite:@a]") "[@a]"))
  (should (equal (oc-ookcite-test--markup "[cite/t:@a]") "@a"))
  (should (equal (oc-ookcite-test--markup "[cite/text:@a]") "@a"))
  (should (equal (oc-ookcite-test--markup "[cite/na:@a]") "[-@a]"))
  (should (equal (oc-ookcite-test--markup "[cite/noauthor:@a]") "[-@a]")))

(ert-deftest oc-ookcite-test-markup-styles-without-a-pandoc-form ()
  "A style that Pandoc lacks maps to its nearest form, or drops out."
  (should (equal (oc-ookcite-test--markup "[cite/a:@a]") "@a"))
  (should (equal (oc-ookcite-test--markup "[cite/y:@a]") "[-@a]"))
  (should (equal (oc-ookcite-test--markup "[cite/t/b:@a]") "@a"))
  (should (equal (oc-ookcite-test--markup "[cite/na/c:@a]") "[-@a]"))
  (should (equal (oc-ookcite-test--markup "[cite/l:@a]") "[@a]"))
  (should-not (oc-ookcite-test--markup "[cite/n:@a]"))
  (should-not (oc-ookcite-test--markup "[cite/nocite:@a;@b]"))
  (should-not (oc-ookcite-test--markup "[cite/n:@*]")))

(ert-deftest oc-ookcite-test-markup-several-keys ()
  (should (equal (oc-ookcite-test--markup "[cite:@a;@b;@c]") "[@a; @b; @c]"))
  (should (equal (oc-ookcite-test--markup "[cite/na:@a;@b]") "[-@a; -@b]"))
  (should (equal (oc-ookcite-test--markup "[cite/t:@a;@b]") "@a; @b")))

(ert-deftest oc-ookcite-test-markup-prefix-suffix-and-locator ()
  (should (equal (oc-ookcite-test--markup "[cite:see @a p. 3; also @b chap. 1]")
                 "[see @a, p. 3; also @b, chap. 1]"))
  (should (equal (oc-ookcite-test--markup "[cite/na:see @a p. 3]")
                 "[see -@a, p. 3]"))
  (should (equal (oc-ookcite-test--markup "[cite/t:see @a p. 3; @b]")
                 "see @a [p. 3]; @b")))

(ert-deftest oc-ookcite-test-markup-global-prefix-and-suffix ()
  (should (equal (oc-ookcite-test--markup "[cite:cf. ;@a;@b; and so on]")
                 "[cf. @a; @b, and so on]")))

(ert-deftest oc-ookcite-test-markup-cleans-affixes ()
  "A semicolon would split the Pandoc citation, so it becomes a comma."
  (should (equal (oc-ookcite--plain '("one; two  three"))
                 "one, two three"))
  (should-not (oc-ookcite--plain nil))
  (should-not (oc-ookcite--plain '(" "))))

(ert-deftest oc-ookcite-test-no-value-p ()
  (should (oc-ookcite--no-value-p nil))
  (should (oc-ookcite--no-value-p "nil"))
  (should (oc-ookcite--no-value-p " "))
  (should-not (oc-ookcite--no-value-p "t"))
  (should-not (oc-ookcite--no-value-p t)))

(require 'ox-html)
(unless (org-export-get-backend 'hugo)
  (org-export-define-derived-backend 'hugo 'html
    :options-alist '((:hugo-pandoc-citations "HUGO_PANDOC_CITATIONS" nil nil)
                     (:hugo-custom-front-matter "HUGO_CUSTOM_FRONT_MATTER" nil nil space))))

(defun oc-ookcite-test--export-text (text &optional backend)
  "Export the Org TEXT, which cites from a temporary bibliography, to BACKEND.
BACKEND defaults to html.  The post names the ookcite processor."
  (let ((bib (make-temp-file "ookcite-test" nil ".bib"
                             (concat "@article{goswami2026,\n"
                                     "  title = {A title},\n"
                                     "  author = {Goswami, Rohit},\n"
                                     "  date = {2026-03},\n"
                                     "  doi = {10.1016/j.mex.2026.103851},\n"
                                     "}\n\n"
                                     "@article{henkelman2000,\n"
                                     "  title = {Another title},\n"
                                     "  author = {Henkelman, Graeme},\n"
                                     "  date = {2000-12},\n"
                                     "}\n"))))
    (org-export-string-as
     (concat (format "#+bibliography: %s\n#+cite_export: ookcite\n" bib) text)
     (or backend 'html) t)))

(defun oc-ookcite-test--count (regexp text)
  "Return how many times REGEXP matches in TEXT."
  (with-temp-buffer
    (insert text)
    (how-many regexp (point-min))))

(ert-deftest oc-ookcite-test-pandoc-only-post-is-left-alone ()
  "With no [cite:...] the processor prints nothing and keeps [@key]."
  (skip-unless (require 'citeproc nil t))
  (let ((html (oc-ookcite-test--export-text
               "\nAs in [@henkelman2000].\n\n#+print_bibliography:\n")))
    (should (string-match-p (regexp-quote "[@henkelman2000]") html))
    (should-not (string-match-p "id=\"refs\"" html))
    (should-not (string-match-p "class=\"citation\"" html))))

(ert-deftest oc-ookcite-test-mixed-post-goes-to-pandoc ()
  "In an ox-hugo post with Pandoc citations every [cite:...] becomes [@key]."
  (skip-unless (require 'citeproc nil t))
  (let ((html (oc-ookcite-test--export-text
               (concat "#+hugo_pandoc_citations: t\n\n"
                       "See [cite:@goswami2026] and [cite/t:@henkelman2000], "
                       "also [@goswami2026].\n\n#+print_bibliography:\n")
               'hugo)))
    (should (= 2 (oc-ookcite-test--count (regexp-quote "[@goswami2026]") html)))
    (should (string-match-p "and @henkelman2000," html))
    (should-not (string-match-p "class=\"citation\"" html))
    (should-not (string-match-p "id=\"refs\"" html))
    (should-not (string-match-p "csl-entry" html))
    (should-not (string-match-p "cite:" html))))

(ert-deftest oc-ookcite-test-mixed-post-needs-the-hugo-back-end ()
  "A back-end that is not ox-hugo keeps the processor's own output."
  (skip-unless (require 'citeproc nil t))
  (let ((html (oc-ookcite-test--export-text
               (concat "#+hugo_pandoc_citations: t\n\n"
                       "See [cite:@goswami2026] and [@henkelman2000].\n\n"
                       "#+print_bibliography:\n"))))
    (should (string-match-p "<span class=\"citation\" data-cites=\"goswami2026\">"
                            html))
    (should (string-match-p "id=\"ref-goswami2026\"" html))
    (should (string-match-p (regexp-quote "[@henkelman2000]") html))))

(ert-deftest oc-ookcite-test-org-cite-post-keeps-its-output ()
  "Pandoc citations on, but none in the post: the processor renders as before."
  (skip-unless (require 'citeproc nil t))
  (let ((html (oc-ookcite-test--export-text
               (concat "#+hugo_pandoc_citations: t\n\n"
                       "See [cite:@goswami2026].\n\n#+print_bibliography:\n")
               'hugo)))
    (should (string-match-p "<span class=\"citation\" data-cites=\"goswami2026\">"
                            html))
    (should (= 1 (oc-ookcite-test--count "id=\"refs\"" html)))))

(ert-deftest oc-ookcite-test-pandoc-citations-off-keeps-the-output ()
  "A [@key] in a post whose Pandoc step is off does not change the processor."
  (skip-unless (require 'citeproc nil t))
  (let ((html (oc-ookcite-test--export-text
               (concat "\nSee [cite:@goswami2026] and [@henkelman2000].\n\n"
                       "#+print_bibliography:\n")
               'hugo)))
    (should (string-match-p "<span class=\"citation\" data-cites=\"goswami2026\">"
                            html))))

(ert-deftest oc-ookcite-test-nocite-front-matter-counts-as-pandoc-content ()
  (skip-unless (require 'citeproc nil t))
  (let ((html (oc-ookcite-test--export-text
               (concat "#+hugo_pandoc_citations: t\n"
                       "#+hugo_custom_front_matter: :nocite '(@henkelman2000)\n\n"
                       "See [cite:@goswami2026].\n\n#+print_bibliography:\n")
               'hugo)))
    (should (string-match-p (regexp-quote "[@goswami2026]") html))
    (should-not (string-match-p "csl-entry" html))))

(ert-deftest oc-ookcite-test-pandoc-citation-in-code-is-not-content ()
  (skip-unless (require 'citeproc nil t))
  (let ((previous (symbol-value 'org-html-htmlize-output-type)))
    (unwind-protect
        (progn
          (set 'org-html-htmlize-output-type nil)
          (let ((html (oc-ookcite-test--export-text
                       (concat "#+hugo_pandoc_citations: t\n\n"
                               "See [cite:@goswami2026].\n\n"
                               "#+begin_src markdown\n[@henkelman2000]\n#+end_src\n\n"
                               "#+print_bibliography:\n")
                       'hugo)))
            (should (string-match-p "<span class=\"citation\" data-cites=\"goswami2026\">"
                                    html))))
      (set 'org-html-htmlize-output-type previous))))

(provide 'oc-ookcite-test)
;;; oc-ookcite-test.el ends here
