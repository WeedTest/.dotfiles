# professor

A teaching plugin for dev work. Two skills:

- `/professor:unblock [path] [symptom]` — a learner is stuck. Finds the source and how it
  happened, gives an analogy for a 5-year-old, graded hints and a 3-choice quiz. It never
  changes the learner's code.
- `/professor:audit [path]` — audits code against the conventions of its language,
  framework and exact version, plus the decisions. Writes `./trash/audits/<name>-<date>.md`,
  then runs the quiz.

Both answer in French controlled language (about 80 % of ASD-STE100): short sentences,
one idea per sentence, active voice, numbered steps, no filler.

## Layout

```
.claude-plugin/plugin.json
skills/unblock/SKILL.md
skills/audit/SKILL.md
shared/voice.md        # writing rules
shared/teach.md        # analogy and quiz rules
shared/lookup.md       # where rules come from, version detection
shared/convention.md   # grain convention §3, file size and split (STK-010 points at it)
shared/decisions/      # the chosen decisions + README index + SOURCE (commit and date)
keep.txt               # ids of the decisions to bundle (author only)
scripts/sync.sh        # refresh the bundle from ~/.dotfiles (author only)
```

## Install

Copy or link the folder into your skills directory:

```bash
ln -s /path/to/professor ~/.claude/skills/professor
```

The folder holds everything it needs. Nothing points outside it.

## Rule order

A project's own `docs/decisions/` wins. Without it, the bundled decisions apply as advice.
Then the framework conventions of the detected version. See `shared/lookup.md`.

## Refresh the bundle (author)

```bash
scripts/sync.sh
```

Copies only the decisions listed in `keep.txt`, plus grain §3, rewrites machine paths to
the bundled copy, writes the index and `shared/decisions/SOURCE`. It warns when a kept
decision requires one that is not kept. To add or remove a decision, edit `keep.txt` and
run it again. Never edit `shared/decisions/` by hand.
