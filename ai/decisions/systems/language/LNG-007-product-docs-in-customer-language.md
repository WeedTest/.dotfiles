+++
id = "LNG-007"
title = "English everywhere except customer text and product docs, in the customer's language"
system = "language"
status = "locked"
date = 2026-12-01
conflicts = []
requires = []
supersedes = "LNG-001"
+++
# LNG-007 — English everywhere except customer text and product docs, in the customer's language

## Decision

Code, comments, commits, tasks and technical decisions are in English.

Two kinds of text are in the customer's language (French by default):

1. Text the customer reads: pages, e-mails, notifications, validation messages, admin
   labels the client uses.
2. Product documentation: scoping, product arbitrations, functional specifications and
   documentation governance, together with the maps that route to them (`docs/index.md`,
   `AGENTS.md`, `CLAUDE.md`, `GEMINI.md`).

Each project names its product documentation folders in its own copy of this decision.

## Why

Code and tooling are English-first. The customer and the product stakeholders read their
own language, and they validate the product documentation: it must be written in the
language they review it in.

## Consequences

- Supersedes LNG-001: product documentation moves out of the English rule.
- A French identifier in code is a finding.
- An English string shown to a customer is a finding.
- A technical decision written in the customer's language is a finding.
