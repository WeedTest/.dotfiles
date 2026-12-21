---
name: status
description: Read-only progress report of the grain pipeline. For each root, shows which waves are done, which remain, what is open, blocked or stale, and names the next command to run. Reads trash/grain/ only. Writes nothing, raises nothing, closes nothing. Use when the user asks where a grain run stands, what is left, or what comes next.
argument-hint: "[root]"
disable-model-invocation: false
user-invocable: true
allowed-tools: Read, Glob, Grep, Bash(jq *), Bash(ls *), Bash(stat *), Bash(find trash/grain *), Bash(git status *), Bash(git log *)
---

# grain:status

Not a wave. A non-wave skill (`convention.md` §8b) that reads the ledger and
writes nothing. It answers three questions per root: **done**, **remaining**,
**next**.

Doctrine it reads, never restates: `convention.md` §7 (ledger shape), §7.1
(manifest statuses), §8 (wave order and conditional waves), §8c (preflight),
§8f (concerns); `capability.md` §5 (staleness).

## Non-negotiables

- **Never writes.** No `Write`, no `Edit` in the grant. Not the manifest, not a
  shard, not `events.jsonl`. A status call leaves `trash/grain/` byte-identical.
- **Never decides.** It reports a finding's `status` as stored. It does not
  re-judge a finding, re-derive a `proven` one, or guess a missing status.
- **Order is §8.** The wave order is the diagram in `convention.md` §8. If any
  other file draws a different order, report the mismatch as a doctrine note at
  the end. Do not pick a winner beyond §8.

## Procedure

Work from the repository root. `$1`, when given, limits the report to one root
(its `<root>` key, §7.0).

### 1. Preflight

1. `trash/grain/capability.json` absent → report "preflight not run" and the
   next command `/grain:doctor`. Stop.
2. Check staleness against `capability.md` §5. Stale → note it. It only blocks
   `survey`, so it is a warning when every root already has a ledger.
3. List `roots[]` from `capability.json`. For each root with no
   `trash/grain/roots/<root>/ledger.json` → next command `/grain:survey <path>`
   (re-run `/grain:doctor` first if stale).

### 2. Per root

Read `roots/<root>/ledger.json`. Then, read-only:

```sh
d=trash/grain/roots/<root>
for w in "$d"/waves/*.json; do
  jq -r '[.wave,
          ([.findings[] | select(.status=="open")]     | length),
          ([.findings[] | select(.status=="closed")]   | length),
          ([.findings[] | select(.status=="deferred")] | length),
          ([.findings[] | select(.status=="blocked")]  | length),
          ([.findings[] | select(.status=="exempt")]   | length),
          ([.findings[] | select(.stale==true)]        | length)] | @tsv' "$w"
done
```

Also count: `plan.json` entries and those with `stale: true`;
`coverage.json` `coverage_misses[]`; files under `concerns/` (§8f).

Build one row per wave in §8 order, `survey` to `drift`:

| Manifest `waves.<w>.status` | Report as |
|---|---|
| `closed` | done |
| `skipped` | done (skipped is normal, §8) |
| `open` | remaining — with its open count |
| `blocked` | **unmet** — print `reason` (§7.1) |
| key absent | not yet reached, or a conditional wave that has not fired |

Cross-check: a wave marked `closed` whose shard still holds an `open` finding
is an inconsistency (`drift` verification list). Report it. Do not fix it.

### 3. Next

Walk §8 order and stop at the first wave that is neither `closed` nor
`skipped`:

- `blocked` → next step is human: run `trash/grain/remedy.sh` if it exists,
  then `/grain:doctor`, then `/grain:survey <path>`.
- `open` or absent → that wave is next. Conditional waves (`literal`,
  `cruddy`, `shelved`) decide their own skip when run; list them as next only
  if §8's firing condition can hold, else go to the following wave.
- `shelved` is next only when `cruddy` is `closed` or `skipped`
  (`shelved/SKILL.md` gate).
- Every wave `closed` or `skipped`, `drift` included → the run is complete.

Every mutating wave is `disable-model-invocation: true` (§8). Print the command
for the user to type, `/grain:<wave> <path>`. Do not invoke it.

If `git status --porcelain` is not empty, add: commit before the next wave.
User rule: a `context: fork` wave falls outside session checkpoints.

## Output

One block per root, short:

```
root <root> · stack <stack> · scopes <a, b>
preflight  capability.json <fresh|stale: reason>

done       survey (42 F, 11 P) · slice · domain · cruddy (skipped)
remaining  literal 3 open · affordance 7 open · boundary · split · lexicon · drift
unmet      split blocked: tsc absent
warnings   2 stale paths · 1 closed wave with open findings · 3 concerns notes

next       /grain:literal app/
           commit first: working tree is dirty
```

End with doctrine notes, if any (order mismatch between files). Nothing else.
