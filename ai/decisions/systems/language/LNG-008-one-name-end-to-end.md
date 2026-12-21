+++
id = "LNG-008"
title = "One name end to end: the wire field takes the column name"
system = "language"
status = "locked"
date = 2026-12-05
conflicts = []
requires = ["LNG-002"]
+++
# LNG-008 — One name end to end: the wire field takes the column name

## Decision

- A value stored in a column keeps the column name in the code's row type and in the API
  contract field: `from_id` everywhere, never `from_account_id: row.from_id`.
- A renamed column renames its contract field in the same change while no client is released.
  After the first release, a contract field changes only by adding a new field.
- A field that is not a column (a request flag, a one-time token) keeps its own name.

## Why

One name reads the same in SQL, code and JSON; a mapping line per field adds nothing and
drifts.

## Consequences

- A field renamed between the database and the wire is a finding unless the contract is
  already released.
