# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/),
and this project adheres to [Semantic Versioning](https://semver.org/).

## [Unreleased]

### Added
- `oc-ookcite.el`, an org-cite export processor named `ookcite`. It formats with `csl` and writes Pandoc-style ids and links, so `[cite:@key]` with `#+print_bibliography:` exports through ox-hugo to linked citations and a reference list.
- `pandoc/ookcite.lua`, a Pandoc filter that runs after citeproc for `[@key]` posts, and `oc-ookcite-setup-ox-hugo-pandoc` to add it to ox-hugo.
- `ookcite-check-export` (`C-c C-o x`) reports why an Org post that links an OokCite list may export with no citations or reference list: missing citations, a missing bibliography, mixed Org and Pandoc citation forms, or a missing `#+print_bibliography:`. It accepts `#+cite_export:` with `ookcite` or `csl`.

### Fixed
- Citation insertion wrote a bare `cite:@key`, which neither Org's citation export nor Pandoc reads. It now writes `[cite:@key]`, or `[@key]` with `ookcite-citation-syntax` set to `pandoc`, and adds a second key to a citation that is already there.
- `ookcite-export-problems` signaled `invalid-regexp` on every post. The Pandoc citation pattern used `[^][:\n]`, which Emacs reads as a named character class.
- A byte-compiled session ignored the SOCKS proxy. `socks-server` was bound before `socks.el` was loaded, so lexical binding made the binding local.

### Changed
- `oc-ookcite.el` requires Emacs 29.1. `org-cite-get-processor` was added in that version, and package-lint rejects an Emacs 28.1 dependency.
- `oc-ookcite-setup-ox-hugo-pandoc` waits on `after-load-functions` for ox-hugo's Pandoc library. `with-eval-after-load` is a configuration form, and package-lint rejects it in a package.

## [0.1.0] - 2026-12-17

### Added
- Emacs client (`ookcite.el`) for OokCite DOI resolution, citation formatting, BibTeX/RIS import, and collection management.
- Ridley local replica completion, directory/zip bundle browsing, and `org-noter` / `citar` / `embark` integration.
- MELPA packaging lint targets, pixi environment, SHA-pinned CI workflows, and 37 ERT tests.
