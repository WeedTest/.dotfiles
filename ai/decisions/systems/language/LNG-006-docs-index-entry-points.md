+++
id = "LNG-006"
title = "Files in docs/ are CONSTANT_CASE; each folder's entry point is index.md"
system = "language"
status = "locked"
date = 2026-12-01
conflicts = []
requires = []
supersedes = "LNG-005"
+++
# LNG-006 — Files in docs/ are CONSTANT_CASE; each folder's entry point is index.md

## Decision

Every file under `docs/`, in any subfolder, is named in `CONSTANT_CASE` with a lowercase
extension: upper-case English words joined by underscores (`BUSINESS.md`, `DATA_MODEL.md`).
Folder names stay lowercase (`docs/domain/`, `docs/architecture/`).

Each folder under `docs/`, `docs/` included, has one entry point named `index.md` in lower
case. It lists and links every file and subfolder of that folder. It is the only casing
exception besides decision records.

A file name never repeats the name of its folder (`docs/domain/BUSINESS.md`, not
`docs/domain/DOMAIN_BUSINESS.md`).

Decision records keep their `<ID>-<slug>.md` name, because an id and its file name never
change once written.

At the repository root, the only Markdown files are `AGENTS.md`, `CLAUDE.md`, `GEMINI.md`
and `README.md`. Every other document lives under `docs/`.

## Why

Upper-case names mark a file as documentation to read and set it apart from code and
configuration at a glance. One fixed, lower-case entry-point name per folder means a reader
or an agent always knows where to start, without listing the folder first. A folder prefix
in a file name only repeats the path.

## Consequences

- Supersedes LNG-005: a folder's `README.md` under `docs/` becomes `index.md`.
- A tool or skill that writes into `docs/` names its files in `CONSTANT_CASE` and links each
  new file from its folder's `index.md` in the same change.
- An existing file that breaks the rule is renamed when it is next touched, and every link
  to it is updated in the same change.
