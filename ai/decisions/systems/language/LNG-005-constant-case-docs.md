+++
id = "LNG-005"
title = "Files in docs/ are named in CONSTANT_CASE"
system = "language"
status = "superseded by LNG-006"
date = 2026-11-26
conflicts = []
requires = []
+++
# LNG-005 — Files in docs/ are named in CONSTANT_CASE

## Decision

Every file under `docs/`, in any subfolder, is named in `CONSTANT_CASE` with a lowercase
extension: upper-case English words joined by underscores (`README.md`, `BUSINESS.md`,
`DATA_MODEL.md`). Folder names stay lowercase (`docs/domain/`, `docs/architecture/`).

Decision records are the one exception: they keep their `<ID>-<slug>.md` name, because an id
and its file name never change once written.

## Why

Upper-case names mark a file as documentation to read, as `README.md` and `LICENSE` already
do, and set it apart from code and configuration at a glance. One casing for every doc means
a link to it can be written without first checking the folder.

## Consequences

- A tool or skill that writes into `docs/` names its files in `CONSTANT_CASE`.
- An existing lowercase doc is renamed when it is next touched, and every link to it is
  updated in the same change.
