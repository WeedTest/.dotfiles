---
name: workstation
description: Run a repository's file-based agent protocol — TOML tasks with a folder lifecycle, a decision register, findings with evidence, and role contracts under agents/. Use when writing a task, running a ready task, recording a decision, filing a finding, reading the board, or explaining a task, decision, finding, role or the protocol itself in plain words (optionally in another language with --lang=fr). Everything it writes follows a maintenance-manual style (ASD-STE100, Simplified Technical English; adapted to French for the user). The layout is discovered from the working tree, never assumed; `init` scaffolds it where it is missing.
argument-hint: task|run|decision|finding|status|explain|init [subject] [--lang=<code>]
---

# workstation

A workstation is a repository where work is files: one TOML task per unit of work,
one markdown file per decision, one per finding, one contract per role. The folder
is the status. This skill operates that protocol without inventing one — it reads
the repo's own templates and contracts first, and obeys them.

Nothing here is specific to one project. Every path below is *discovered*, and the
repo's own files win over anything this skill assumes.

## 1. Discover the layout (once per session, before any verb)

**The protocol root.** The protocol folders (`tasks/`, `agents/`, `findings/`,
`conventions/`, `CONVENTIONS.md`) live in one folder: `workstation/`. Older repos keep
them at the repo root. Every `tasks/`, `agents/`, `findings/` and `conventions/` path in
this skill and its references is relative to the protocol root. Three things stay at the
repo root: `AGENTS.md`, `CLAUDE.md` / `GEMINI.md`, and the decision register
`docs/decisions/`, because other tools read them there.

```bash
W=workstation; [ -d workstation ] || { [ -d tasks ] && W=.; }   # the protocol root
ls AGENTS.md CLAUDE.md "$W/CONVENTIONS.md" 2>/dev/null
ls -d docs/decisions decisions "$W"/{tasks,findings,agents,conventions} 2>/dev/null
ls "$W/tasks/" 2>/dev/null                 # lifecycle folders = the statuses
cat "$W"/tasks/TEMPLATE.{toml,yaml} 2>/dev/null   # the task shape, field for field
ls "$W"/agents/*/AGENT.md 2>/dev/null      # the roles
git log --oneline -5                       # the commit convention in use
```

Move a root-level layout into `workstation/` only when the user asks, with `git mv`,
in one commit that also updates the paths in `AGENTS.md`.

Record what exists:

| Element | Typical path | Gives |
|---|---|---|
| Entry point | `AGENTS.md`, else `CLAUDE.md` | read order, workflow, owner table |
| Task system | `tasks/TEMPLATE.toml` (older repos: `.yaml`) + lifecycle folders | the fields, the statuses, the task format |
| Roles | `agents/<role>/AGENT.md` | Scope, Forbidden, Knowledge, Validation |
| Decisions | `docs/decisions/` or `decisions/` | format + register table in its README |
| Findings | `findings/<category>/` + `TEMPLATE.md` | categories, evidence rule |
| Rules | `CONVENTIONS.md`, `conventions/*.md` | what a finding cites |

**Read `tasks/TEMPLATE.toml` and the role's `AGENT.md` before writing a task — the
fields and section names below are the common case, not a schema to impose.** A repo
whose template has other fields gets those fields.

**The template's extension sets the task format.** New repos use TOML. A repo with
`tasks/TEMPLATE.yaml` keeps YAML: read and write its tasks as `.yaml`, with YAML syntax.
Never mix the two formats in one repo. Convert a YAML repo to TOML only when the user
asks, and then convert the template and every task in the same commit.

Nothing found → §5.

## 2. Verbs

| `/workstation …` | Does | Procedure |
|---|---|---|
| `task <what>` | Turns a request, a finding or a plan step into one task per role, in the backlog (or ready when its dependencies are met) | [references/task.md](references/task.md) |
| `run [TASK-NNN]` | Takes a ready task through its role contract: move, change, validate, report, move, commit | [references/run.md](references/run.md) |
| `decision <what>` | Records a decision in the register, with its source and consequences | [references/decision.md](references/decision.md) |
| `finding <what>` | Files a problem seen outside the current scope, with `file:line` evidence | [references/finding.md](references/finding.md) |
| `status` | Reads the board: what is ready, running, blocked, failed; open findings; unresolved reports | [references/status.md](references/status.md) |
| `explain [subject] [--lang=<code>]` | Explains a task, finding, decision, role — or the whole workstation — in plain words, read-only; `--lang` sets the language (default: the user's) | [references/explain.md](references/explain.md) |
| `init` | Scaffolds the protocol in a repo that has none, from what that repo actually is | [references/init.md](references/init.md) |

No verb given → infer it from the request (a problem seen = `finding`, "why do we…" settled = `decision`,
work to do = `task`, "do TASK-NNN" = `run`, "what is TASK-NNN" = `explain`). Start the answer
with one line that names the verb: « Verbe : `finding`. »

The writing rules of §4 apply to every procedure in `references/`. Where a reference
file shows an output format, keep its structure and write its sentences by §4.

## 3. Invariants (every verb)

1. **The folder is the status.** Move with `git mv` and keep the `status` field equal
   to the folder name. Never write a task into a folder its status contradicts.
2. **Ids are global and never reused.** The next id is one past the highest that
   exists in *any* folder, including `failed/` and `completed/`:
   `ls tasks/*/ | grep -o 'TASK-[0-9]*' | sort -u | tail -1`.
3. **A task narrows its role's contract, never widens it.** Every path in `scope`
   is inside the role's Scope; nothing in `knowledge` is outside what the role reads.
   Needing two roles means two tasks linked by `depends_on`.
4. **`done_when` is checkable.** A command with its expected result, or a file fact.
   Never an opinion ("looks right", "is clean").
5. **Every task names its `source`**: a decision, a finding id, a plan step, or the user.
6. **One owner per fact.** Before writing a fact, find who owns it (the entry point's
   owner table) and write it there; everywhere else links. A fact found in two files
   is a finding, not something to fix in passing.
7. **Evidence or nothing.** A finding without `file:line` plus an excerpt or command
   output is not a finding. A report's `commands_run` holds what was actually run and
   what it printed — never what should pass.
8. **Out of scope stays out of scope.** Something wrong outside the task's `scope` is
   a finding; the task does not touch it.
9. **A decision is never edited.** It is superseded by a new one that names it.
10. **Commit as the repo commits.** Read `git log` for the convention (often one commit
    per completed task, `TASK-NNN: <title>`). Follow the repo's attribution rule; if
    `AGENTS.md` or the user forbids a co-author trailer, do not add one.

## 4. Style of what you write

A worker with no other context reads each task and finding. The user reads `status`,
`explain` and the run reports to act at once. Both read best in the style of an aircraft
maintenance manual: one fact or one action per line, steps the reader executes without
rereading. Target about 80 % compliance with ASD-STE100. The 20 % margin covers
technical names without a simple equivalent (commit, merge, worktree, scope), paths,
commands, ids, TOML keys and table cells.

### 4.1 Structure and language

- **Structure comes from the repo.** Read one sibling file before writing a new one,
  and copy its fields, sections and order. §4.2 governs the sentences inside them.
- **Files** (tasks, decisions, findings, reports, commit messages) use the language of
  their existing siblings. In English, apply ASD-STE100 directly. In French, apply §4.2.
- **Messages to the user** use the user's language (French by default). `explain
  --lang=<code>` sets the language of the explanation only.
- Keep ids, paths, commands, TOML keys, folder names (`backlog`, `ready`, `failed`…) and
  verb names exactly as they are in the repo.

### 4.2 Writing rules

1. **Sentence length.** 20 words max for an instruction, 25 words max for a
   description. Aim for 15. Paths and commands do not count.
2. **One idea per sentence.** One action per numbered step. Put two actions in one step
   only when they happen at the same time.
3. **Active voice.** Name who does the action: « Le rôle `backend` modifie
   `api/users.ts`. », not « `api/users.ts` est modifié. »
4. **Simple tenses.** Use the présent, the passé composé and the futur simple. No
   conditionnel, no subjonctif, no gérondif (« en faisant »), no participe présent.
5. **Instructions start with an infinitive**, as in French maintenance manuals:
   « Lancer `npm test`. » (In English: the imperative, "Run `npm test`.")
6. **One word, one meaning.** Use the glossary below and never alternate synonyms.
   Prefer precise verbs: ajouter, supprimer, modifier, corriger, créer, déplacer,
   lancer, vérifier, bloquer. Do not use vague verbs: gérer, traiter, s'occuper de,
   mettre en place, faire, revoir, améliorer, nettoyer.
7. **No telegraphic style.** Keep articles and the verb: « Le test échoue. », not
   « Test KO. » Short comes from one idea per sentence, not from dropped words.
8. **Clear references.** Repeat the noun instead of « il », « cela », « ce dernier » when
   two nouns can match.
9. **Facts only.** Write what is verified. « non vérifié » is a valid value; a guess is
   not. Do not hedge (« il semble que », « probablement », « a priori »).
10. **Numbers in digits, with the unit:** « 3 tâches », « depuis 2 jours ».
11. **Safety notes before the risky step**, as in STE. `ATTENTION :` for a risk of lost
    or broken work (a `git mv` that contradicts a status, an uncommitted change, a task
    that touches another role's scope, a superseded decision still cited). `NOTE :` for
    useful information with no risk. One sentence for the risk, one for the consequence.
12. **Zero filler.** No introduction, no conclusion, no politeness, no « Voici »,
    « En résumé », « N'hésite pas », no judgment adjectives (propre, robuste, élégant,
    important). The first line is the verb line, a table, or the first heading.

### 4.3 Glossary (one term, one meaning)

French terms for messages to the user. In English files, use the repo's own terms.

| Terme | Sens | Ne pas utiliser |
|---|---|---|
| tâche | one TOML file under `tasks/` | ticket, issue, todo |
| statut | the folder that holds a tâche | état, étape, phase |
| rôle | one `agents/<role>/` directory | agent, profil, persona |
| contrat | the `AGENT.md` of a rôle | règles, fiche, spec |
| périmètre | the `scope` of a tâche or a rôle | zone, domaine, champ |
| décision | one file in the decision register | ADR, choix, arbitrage |
| constat | one file under `findings/` | finding, problème, bug, anomalie |
| preuve | `file:line` plus an excerpt or a command output | justification, source |
| source | what a tâche comes from (`source` field) | origine, cause |
| condition de fin | one `done_when` entry | critère, définition of done |
| rapport | what `run` writes after the work | compte rendu, retour |
| dépendance | one `depends_on` entry | prérequis, lien |

### 4.4 Example

Bad (prose, passive, vague, filler):

> Voici où en est le board : pas mal de choses avancent bien, il y a quelques tâches qui
> seraient bloquées à cause du refacto de l'auth, il faudrait probablement regarder ça.

Good (`/workstation status`):

> | Statut | Tâches |
> |---|---|
> | ready | TASK-041, TASK-043 |
> | running | TASK-039 |
> | blocked | TASK-042 |
>
> - TASK-042 attend TASK-039. La dépendance est dans `depends_on`.
> - Le constat `findings/security/007.md` est ouvert depuis 5 jours.
>
> **Prochaine étape**
> 1. Lancer `/workstation run TASK-039`.
> 2. Vérifier que TASK-042 passe dans `ready`.

Good (English finding, ASD-STE100):

> `api/users.ts:88` sends the password hash in the response. The rule
> `conventions/security.md#no-secrets` forbids this.

### 4.5 Check before you send or commit

Read the text once against §4.2. For each sentence, check: the length, one idea, the
active voice, a simple tense, the glossary terms, no filler. Rewrite each sentence that
fails. Stop when about 4 sentences out of 5 pass all checks.

## 5. The repo has no protocol

Write one line that names what is missing, and offer `init`:
« Ce dépôt n'a pas de `tasks/TEMPLATE.toml` (ni `.yaml`), ni de dossier `agents/`. Lancer
`/workstation init` pour créer le protocole ? » Never half-apply the protocol by creating
a lone `tasks/` folder mid-task, and never invent ids or statuses for a repo that tracks
work elsewhere (an issue tracker, a plan file): in that repo, do the work the way that
repo does it.
