# ookcite.el

`ookcite.el` connects Emacs to OokCite for citation creation and collection
work, and to Ridley-style PDF metadata for reading notes.

## What It Does

- Resolve DOI, ISBN, title, or messy citation text through OokCite.
- Append resolved entries to BibTeX files and insert `[cite:@key]` references.
- Search CSL styles and format references.
- Import/export OokCite collections as BibTeX/RIS, including adding one
  resolved citation directly to a collection with async interactive commands.
- Create org-noter-compatible reading notes from Ridley item JSON or a chosen
  PDF path, including from a citation key at point.
- Use Citar first when it is loaded: cached key-at-point, cached entries,
  associated PDF files, and Citar's own completion UI.
- Expose standard completion metadata, so Vertico and other completion UIs can
  show annotations without package-specific glue.

## Installation

```elisp
(add-to-list 'load-path "/path/to/ookcite.el")
(require 'ookcite)
```

With `use-package`:

```elisp
(use-package ookcite
  :load-path "/path/to/ookcite.el"
  :hook (org-mode . ookcite-mode)
  :custom
  (ookcite-bibliography-files '("~/refs/library.bib"))
  (ookcite-ridley-notes-file "~/org/bibnotes.org")
  (ookcite-ridley-item-json-files
   '("~/Git/Github/TurtleTech-ehf/ridley-desktop/fixtures/seed.json")))
```

With Citar loaded, keep your normal Citar bibliography/file configuration. The
OokCite/Ridley path checks Citar caches before reading BibTeX files directly:

```elisp
(use-package citar
  :custom
  (citar-bibliography '("~/refs/library.bib"))
  (citar-library-paths '("~/refs/pdfs")))
```

For a MELPA recipe:

```elisp
(ookcite
 :fetcher github
 :repo "HaoZeke/ookcite.el"
 :files ("ookcite.el" "oc-ookcite.el" "pandoc/ookcite.lua"))
```

## Authentication

Anonymous lookup endpoints work with tighter rate limits. Collection operations
need an API key:

```sh
export OOKCITE_API_KEY=ookc_...
```

or:

```text
machine ookcite-api.turtletech.us login apikey password ookc_...
```

## Commands

`ookcite-mode` binds:

| Key | Command |
| --- | --- |
| `C-c C-o c` | `ookcite-insert-org-cite` |
| `C-c C-o d` | `ookcite-insert-org-cite-from-doi` |
| `C-c C-o a` | `ookcite-add-citation-to-bib` |
| `C-c C-o A` | `ookcite-add-citation-to-collection` |
| `C-c C-o D` | `ookcite-add-doi-to-collection` |
| `C-c C-o x` | `ookcite-check-export` |
| `C-c C-o f` | `ookcite-format-doi` |
| `C-c C-o l` | `ookcite-lookup-doi` |
| `C-c C-o p` | `ookcite-parse-region` |
| `C-c C-o s` | `ookcite-search-styles` |
| `C-c C-o r` | `ookcite-ridley-read` |
| `C-c C-o R` | `ookcite-ridley-read-at-point` |
| `C-c C-o o` | `ookcite-ridley-read-reference` |

Collection helpers:

- `ookcite-list-collections`
- `ookcite-add-doi-to-collection`
- `ookcite-add-citation-to-collection`
- `ookcite-import-bibliography-file`
- `ookcite-export-collection-bibtex`
- `ookcite-check-collection-duplicates`
- `ookcite-share-collection`

Ridley reading helpers:

- `ookcite-ridley-read`
- `ookcite-ridley-read-at-point`
- `ookcite-ridley-read-reference`
- `ookcite-ridley-read-bibtex-key`
- `ookcite-ridley-read-pdf`
- `ookcite-ridley-add-doi-and-read`

`ookcite-ridley-read` consumes JSON files listed in
`ookcite-ridley-item-json-files`. Each file can be a Ridley seed fixture with
an `items` array, a raw array of item records, or a single item object. PDF
paths are read from `attachmentPath` or asset extras such as `local_path`,
`path`, and `attachmentPath`.

`ookcite-ridley-read-at-point` reads the org-cite key under point, matches it
against explicit Ridley key fields or the generated citation key, and opens the
same reading-note flow. If no Ridley item matches, it falls back to configured
BibTeX files and uses the entry's `file` field for the PDF path. Direct paths
and bibtex-completion-style values such as `:/path/to/paper.pdf:PDF` are
supported.

When Citar is loaded, `ookcite-ridley-read-at-point` asks Citar for the key and
cached entry first. `ookcite-ridley-read-reference` uses Citar's reference
selector when available, which means Vertico/Orderless/Marginalia setups keep
their normal bibliography UI. Ridley JSON files are cached until their
modification times change; run `M-x ookcite-ridley-clear-cache` to clear that
cache manually.

The note shape matches the org-ref/org-noter flow:

```org
* TODO Paper Title :reading:ridley:
:PROPERTIES:
:Custom_ID: key2026
:ROAM_KEY: cite:key2026
:NOTER_DOCUMENT: /path/to/paper.pdf
:NOTER_NOTES_BEHAVIOR: (start scroll)
:NOTER_NOTES_LOCATION: horizontal-split
:NOTER_DOCUMENT_SPLIT_FRACTION: (0.55 . 0.45)
:NOTER_AUTO_SAVE_LAST_LOCATION: t
:RIDLEY_ITEM_ID: 01...
:DOI: 10....
:END:
```

Those org-noter session properties come from
`ookcite-ridley-org-noter-properties`; set it to nil or replace entries if you
prefer global org-noter defaults.

## Verification

```sh
make test
make compile
make checkdoc
make package-lint
```

If `package-lint` is installed outside the default `emacs -Q` package path,
point the target at it:

```sh
make package-lint PACKAGE_LINT_LOAD_PATH=/path/to/package-lint
```

## Citations in exported posts

`ookcite-insert-org-cite` writes a whole citation, `[cite:@key]` by default.
Set `ookcite-citation-syntax` to `pandoc` to write `[@key]` instead.

Each form needs its own settings, and a post can use either or both:

- `[cite:@key]` needs `#+bibliography:`, `#+cite_export: ookcite` (or `csl`) and
  `#+print_bibliography:`.
- `[@key]` needs `:EXPORT_HUGO_PANDOC_CITATIONS: t` and a bibliography
  (`:EXPORT_BIBLIOGRAPHY:` or `#+bibliography:`).
- A post with both needs `ookcite` as the processor and
  `(oc-ookcite-setup-ox-hugo-pandoc)` in the Emacs setup.
  It does not need `#+print_bibliography:`; see "Both forms in one post".

A link to an OokCite collection is not a citation.
`ookcite-check-export` reports a post that links a collection but cites
nothing, or lacks the bibliography settings for the form it uses.
It does not report a post that cites both ways.
It does report one that does so with the `csl` processor, which cannot
hand its citations to Pandoc, or that has a nocite citation, which
Pandoc cannot print.

## Export processor for Org and ox-hugo

`oc-ookcite.el` registers an org-cite export processor named `ookcite`.
It needs Emacs 29.1 or later, with its Org 9.6, and the `citeproc` package.
It formats with the `csl` processor.

```org
#+bibliography: refs.bib
#+cite_export: ookcite biblio/csl/ieee.csl
...
See [cite:@goswami2026].
...
#+print_bibliography:
```

Org loads `oc-ookcite` by name, so the library only has to be on the `load-path`. HTML
based back-ends, including ox-hugo, get the markup that Pandoc's citeproc writes with
link-citations:

- an inline citation is `<span class="citation" data-cites="KEY"><a href="#ref-KEY">…`;
- the list is `<div id="refs" class="references csl-bib-body hanging-indent">`;
- each entry is `<div id="ref-KEY" class="csl-entry">`, with a doi.org link added when
  the style printed none and the item has a DOI (`oc-ookcite-link-doi`).

Other back-ends get the `csl` output unchanged. ox-hugo adds the "References" heading
itself. A post with no `[cite:…]` gets nothing from the processor, not even for
`#+print_bibliography:`, so its `[@key]` citations are left to Pandoc.

## Pandoc filter for [@key] posts

`pandoc/ookcite.lua` is a Pandoc Lua filter for the other ox-hugo route, `[@key]` with
`:EXPORT_HUGO_PANDOC_CITATIONS: t`. It runs after `--citeproc`, links a single-key
citation that citeproc left unlinked, and adds a doi.org link to an entry that has none,
using the DOI from the `--bibliography` files (`.bib`, `.bibtex` or CSL JSON).
`oc-ookcite-setup-ox-hugo-pandoc` appends `--lua-filter=…/ookcite.lua` to
`org-hugo-pandoc-cite-pandoc-args-list`, after `--citeproc`:

```elisp
(add-to-list 'load-path "/path/to/ookcite.el")
(require 'oc-ookcite)
(oc-ookcite-setup-ox-hugo-pandoc)
```

`make test-pandoc` runs the filter over the fixtures in `test/pandoc` and checks the markers.

## Both forms in one post

ox-hugo's Pandoc step does not look at `#+cite_export:`.
With `:EXPORT_HUGO_PANDOC_CITATIONS: t` it runs Pandoc over the Markdown
whenever a `[@key]` is left in it.
If the processor formatted its own citations and list, Org and Pandoc
would number, sort and disambiguate each set apart.
A numeric style would then print `[1]` twice.
So the processor does not format the citations in such a post.

It hands them over when all of these hold:

- the back-end is ox-hugo (derived from `hugo`);
- ox-hugo's Pandoc step is on (`:EXPORT_HUGO_PANDOC_CITATIONS:` or
  `#+hugo_pandoc_citations:`);
- the post has Pandoc citations: a `[@key]` in the text or in an export
  snippet (not in a code block), or `nocite` in
  `#+hugo_custom_front_matter:`.

Then each `[cite:…]` is written as the Pandoc citation that means the
same, and the processor prints no bibliography.
Pandoc's citeproc numbers, sorts and disambiguates every citation once,
and `ookcite.lua` links the result as it does for any `[@key]` post.
In every other post the processor works as above: a pure `[cite:…]` post
keeps its processor output (also with Pandoc on), and a pure `[@key]`
post is not touched.

| Org                                 | Pandoc                           |
|-------------------------------------|----------------------------------|
| `[cite:@a]`                         | `[@a]`                           |
| `[cite:@a;@b]`                      | `[@a; @b]`                       |
| `[cite:see @a p. 3; also @b ch. 1]` | `[see @a, p. 3; also @b, ch. 1]` |
| `[cite/na:@a]`, `[cite/y:@a]`       | `[-@a]`                          |
| `[cite/t:@a]`, `[cite/a:@a]`        | `@a`                             |
| `[cite/t:see @a p. 3]`              | `see @a [p. 3]`                  |
| `[cite:pre ;@a;@b; post]`           | `[pre @a; @b, post]`             |

A locator is the start of a suffix (`p. 3`), which Pandoc reads after a
comma.
A global prefix goes before the first key and a global suffix after the
last.

What Pandoc cannot express, and what happens to it:

- **nocite** (`[cite/n:@a]`, `@*`): printed as nothing.
  Pandoc has no nocite in the body; use `:nocite` in
  `#+hugo_custom_front_matter:`.
  `ookcite-check-export` reports it.
- **author only** (`/a`): printed as the in-text form `@a`, which has
  the year too.
- **year only** (`/y`): printed as `[-@a]`, the year in parentheses.
- **bare** (`/b`): Pandoc has no citation without parentheses, so the
  parentheses stay.
  **caps** (`/c`) and **full** (`/f`) are ignored.
  A style that is not known (`/l`) is printed as a normal citation.
- **text style with a prefix or suffix**: the prefix is plain text
  before `@a` and the suffix goes in brackets after it.
- **markup and brackets in a prefix or suffix**: only the text is used,
  Org markup is not converted, brackets are removed and a semicolon
  becomes a comma, because Pandoc would split the citation there.
- **`#+print_bibliography:`**, its position and its options: ignored.
  Pandoc prints the list at the end of the post, and ox-hugo adds its
  one "References" heading before it.
- **the style file in `#+cite_export: ookcite style.csl`**: ignored.
  Pandoc uses the style from the front matter (`:csl` in
  `#+hugo_custom_front_matter:`) or its default.
- **the bibliography**: Pandoc reads `:EXPORT_BIBLIOGRAPHY:` or
  `#+bibliography:`, not `org-cite-global-bibliography`, so a mixed post
  must name a file that has all its keys.

`ookcite.lua` keeps one fallback for a document that already has
rendered entries when Pandoc runs, which happens when the processor saw
no Pandoc citation and a `nocite` field then made Pandoc print a list
too.
It keeps one `div#refs` with the first entry of each key, org-cite
entries first.
It cannot number across the two lists, so in that case a numeric style
still prints `[1]` twice.
A post that uses both forms does not get there.
