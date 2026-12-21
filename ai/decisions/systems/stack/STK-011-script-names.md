+++
id = "STK-011"
title = "A script is named `word.sh` or `context:name.sh`; a long script splits into a folder"
system = "stack"
status = "locked"
date = 2026-11-27
conflicts = []
requires = ["STK-010"]
supersedes = "STK-007"
+++
# STK-011 — A script is named `word.sh` or `context:name.sh`; a long script splits into a folder

## Decision

Shell scripts live flat in the repository's `bin/`.

1. **Name.** A script is named with one English word and the `.sh` extension (`bin/deploy.sh`).
   When one word is not clear alone, it is named `context:name.sh`: the context is what it
   acts on, the name is what it does, each one English word (`bin/system:mute.sh`).
2. **Size.** A script follows the size limit of STK-010.
3. **Split.** A script past that limit splits by role into a folder named after the script.
   The entry point keeps its name beside the folder; each part inside is named with one
   English word for its role (`bin/system:xchroot.sh` and `bin/xchroot/lib.sh`).

## Why

The name says what the script does. The `context:` prefix groups related scripts in a listing
and in tab completion. The entry point keeps its name when the script splits, so callers do
not change.

## Consequences

- STK-007 is superseded: a folder in `bin/` exists only for a split script.
- The `context:` prefix is used only when one word is not clear alone.
- Every script has the `.sh` extension.
- Multi-word or hyphenated names (`bootstrap-termux.sh`) are renamed when next touched.
