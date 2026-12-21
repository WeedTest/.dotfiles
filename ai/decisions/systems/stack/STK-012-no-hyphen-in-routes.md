+++
id = "STK-012"
title = "Routes carry no hyphen: one word per segment"
system = "stack"
status = "locked"
date = 2026-12-05
conflicts = []
requires = []
+++
# STK-012 — Routes carry no hyphen: one word per segment

## Decision

- A URL path segment is one lower-case word or a `{parameter}`. No hyphen, no underscore.
- A name of two words becomes two segments, the wider one first: `/account/settings`,
  `/push/token`, `/meetings/{meeting}/change/response`.
- When one word names the resource, it stays alone (`/seats` for seat requests).
- A fixed segment may sit beside a `{parameter}` at the same level; the router tries the fixed
  one first.

## Why

Nested segments read as a path and need no separator rule.

## Consequences

- A hyphen in a route is a finding.
