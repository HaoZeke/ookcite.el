# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/),
and this project adheres to [Semantic Versioning](https://semver.org/).

## [Unreleased]

### Added
- `ookcite-check-export` (`C-c C-o x`) reports why an Org post that links an OokCite list may export with no citations or reference list: missing citations, a missing bibliography, mixed Org and Pandoc citation forms, or a missing `#+print_bibliography:`.

### Fixed
- Citation insertion wrote a bare `cite:@key`, which neither Org's citation export nor Pandoc reads. It now writes `[cite:@key]`, or `[@key]` with `ookcite-citation-syntax` set to `pandoc`, and adds a second key to a citation that is already there.

## [0.1.0] - 2026-12-17

### Added
- Emacs client (`ookcite.el`) for OokCite DOI resolution, citation formatting, BibTeX/RIS import, and collection management.
- Ridley local replica completion, directory/zip bundle browsing, and `org-noter` / `citar` / `embark` integration.
- MELPA packaging lint targets, pixi environment, SHA-pinned CI workflows, and 37 ERT tests.
