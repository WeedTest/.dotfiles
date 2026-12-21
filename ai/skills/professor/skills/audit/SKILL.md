---
name: audit
description: Audit a file or folder for broken conventions of its language, framework and exact version, plus the project's (or the bundled) decisions. Writes the report to ./trash/audits/<name>-<date>.md with how to fix each finding, child-level analogies and a 3-choice quiz, then runs the quiz. Never changes project code. Output in French controlled language (ASD-STE100 style).
argument-hint: "[path]"
disable-model-invocation: true
allowed-tools: Read, Grep, Glob, AskUserQuestion, Write(trash/audits/**), Bash(mkdir -p trash/audits), Bash(git log:*), Bash(git status:*), Bash(git ls-files:*), Bash(ls:*), Bash(date:*)
---

# audit — conventions report

## Hard rule

You write one file: the report under `./trash/audits/`. You never change project code.
Fixes are steps for a person, not patches.

## Read first

All paths relative to the plugin root (`../..` from this file):

- `shared/voice.md` — French, about 80 % of ASD-STE100.
- `shared/teach.md` — the analogy and the quiz.
- `shared/lookup.md` — rule order, version detection, how to cite a rule.

## 1. Scope

- Scope = the argument, else the current directory. State it. Do not ask.
- Skip `vendor/`, `node_modules/`, `target/`, `dist/`, `build/`, `trash/`, generated files and lock files.
- A large scope: sample by role (routes, controllers, models, components, tests), say so in the report.

## 2. Rules

1. Detect the languages, frameworks and versions (`shared/lookup.md`).
2. Load the decisions in force (project first, bundled second).
3. List the framework conventions of that version that apply to the files in scope.

## 3. Scan

For each file, check against the rules. One finding per broken rule per place. Each finding holds:

| Field | Content |
|---|---|
| Gravité | `critique` (bug, security, data loss), `majeure` (breaks a decision or a framework rule), `mineure` (style, naming, size) |
| Lieu | `path:line` |
| Règle | cited as in lookup.md « Cite a rule » |
| Constat | one or two sentences: what the code does |
| Pourquoi | one or two sentences: what goes wrong because of it |
| Correction | numbered steps a person applies. Names, files, concepts. No full code block. |

Group repeated findings: one finding, the list of places. Do not report a rule the code follows.

## 4. Write the report

1. Name: `<name>` = base name of the scope without extension (current directory → its folder name). Date = `date +%F`.
2. Path: `./trash/audits/<name>-<date>.md`. When it exists, add `-2`, `-3`.
3. Run `mkdir -p trash/audits`, then Write the file.

Report shape (French, voice.md rules):

```markdown
# Audit — <scope> — <date>

## Contexte
- Portée : …
- Pile : Laravel 11.x, PHP 8.3, Pest 3 (source : composer.lock)
- Décisions : projet (docs/decisions/) | partagées (non adoptées par le projet)

## Résumé
| Gravité | Nombre |
|---|---|
| critique | n |
| majeure | n |
| mineure | n |

## Constats
### Critique
#### 1. <short title>
- **Lieu** : `path:line`
- **Règle** : …
- **Constat** : …
- **Pourquoi** : …
- **Correction** :
  1. …
### Majeure
### Mineure

## Analogies
One analogy per main theme of the findings (teach.md), with the mapping lines.

## Quiz
1. Question …
   - A. …
   - B. …
   - C. …

<details><summary>Réponses</summary>

1. **B** — why B is right, why A and C are tempting and wrong.

</details>
```

No findings: write the report anyway, with « Aucun écart trouvé » and the rules checked.

## 5. In the session

1. Give the report path and the count per severity. Two or three lines, no repeat of the report.
2. Run the same quiz with AskUserQuestion (teach.md), then the correction and the score.
