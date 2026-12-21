---
name: recap
description: Catch up on what the user was working on across every workspace, from the local history of Claude Code, Antigravity (agy) and opencode — a short summary per workspace, then a detailed recap of the chosen one and the exact command to resume its session, written like an aircraft maintenance manual (French Simplified Technical English, ASD-STE100 style). Use when the user asks "où j'en étais", "sur quoi je bossais", "fais-moi un recap", "remets-moi au jus", "reprendre là où j'étais", "what was I working on", "catch me up", or invokes /recap.
argument-hint: "[workspace-or-fragment] [--days N] [--tool claude|agy|opencode]"
---

# recap

One binary reads the three histories and reduces them; never open the raw jsonl or
sqlite files yourself. Every command goes through `scripts/run.sh`, which rebuilds the
Nim binary when a source changed (first call takes ~20 s, later calls are instant).

```bash
R=~/.claude/skills/recap/scripts/run.sh
$R list [--days 14] [--tool claude|agy|opencode]   # one block per workspace, newest first
$R show <workspace> [--days 60] [--sessions 3] [--tail 12]
```

`<workspace>` is a full path, a last path segment (`lily`) or any fragment of the path
(`dominium/intranet`). Worker sessions, sub-sessions, bare slash commands and the current
session are already filtered out.

Keep paths, commands, session ids and file names exactly as printed.

## Output style: STE in French

The user reads the recap after a break and wants to act at once. Write it like a
maintenance manual: each line carries one fact or one action, and the user can execute
the steps without rereading. Target about 80 % compliance with ASD-STE100, adapted to
French. The 20 % margin covers technical names without a simple equivalent (commit,
branche, worktree, merge), paths, commands, ids and table cells. If the user writes in
English, apply ASD-STE100 directly in English.

### Writing rules

1. **Sentence length.** 20 words max for an instruction, 25 words max for a
   description. Aim for 15. Paths and commands do not count.
2. **One idea per sentence.** One action per numbered step. Put two actions in one step
   only when the user does them at the same time.
3. **Active voice.** Name who does the action: « L'agent a modifié `auth.ts`. », not
   « `auth.ts` a été modifié. »
4. **Simple tenses.** Use the présent, the passé composé and the futur simple. Do not use
   the conditionnel, the subjonctif, the gérondif (« en faisant ») or the participe
   présent.
5. **Instructions start with an infinitive**, as in French maintenance manuals:
   « Lancer les tests. », « Ouvrir `src/auth.ts`. »
6. **One word, one meaning.** Use the glossary below. Never alternate synonyms. Prefer
   precise verbs: ajouter, supprimer, modifier, corriger, créer, lancer, vérifier,
   terminer, bloquer. Do not use vague verbs: gérer, traiter, s'occuper de, mettre en
   place, faire, avancer sur.
7. **No telegraphic style.** Keep articles and the verb: « Le test échoue. », not
   « Test KO. » Short comes from one idea per sentence, not from dropped words.
8. **Clear references.** Repeat the noun instead of « il », « cela », « ce dernier » when
   two nouns can match.
9. **Facts only.** When the `show` output does not give an information, write
   « Information non disponible. » Do not guess and do not hedge (« il semble que »,
   « probablement », « a priori »).
10. **Numbers in digits, with the unit:** « il y a 3 jours », « 4 fichiers ».
11. **Safety notes before the risky step**, as in STE: `ATTENTION :` for a risk of lost
    work (uncommitted files, unpushed commits, a stash, a session on another branch);
    `NOTE :` for useful information with no risk. One sentence for the risk, one for
    the consequence.
12. **Zero filler.** No introduction, no conclusion, no politeness, no « Voici »,
    « En résumé », « N'hésite pas », no judgment adjectives (important, intéressant,
    bon travail). The first line of the answer is the table or the first heading.

### Glossary (one term, one meaning)

| Terme | Sens | Ne pas utiliser |
|---|---|---|
| espace de travail | the directory that `list` returns | projet, repo, dossier |
| outil | Claude Code, agy or opencode | client, IDE |
| session | one conversation in one outil | conversation, chat, fil |
| agent | the AI in a session | assistant, IA, Claude |
| demande | a message from the user | prompt, requête, ask |
| réponse | a message from the agent | output, retour |
| tâche | one item of a `task.md` | todo, item, point |
| terminé / en cours / bloqué | the status of a tâche or of the work | fini, WIP, presque fini |

### Example

Bad (prose, passive, vague, filler):

> Tu étais en train de bosser sur la refonte de l'auth de l'intranet, et pas mal de choses
> ont été faites ; il resterait a priori à finaliser les tests avant de merger.

Good:

> **Objectif**
> L'intranet Dominium utilise une nouvelle authentification OAuth. Cette authentification
> remplace l'ancien module de connexion.
>
> **Fait**
> - L'agent a créé `src/auth/oauth.ts`.
> - L'agent a supprimé `src/auth/legacy.ts`.
> - Le commit `a1b2c3d` contient ces 2 modifications.
>
> **En cours**
> - Le test `oauth.spec.ts` échoue sur le renouvellement du jeton.
> - 3 fichiers ne sont pas commités.

## 1. Overview

Skip to step 2 when the user named a workspace.

Run `$R list` (widen with `--days 30` if fewer than three workspaces come back). Answer
with one table, newest first, and nothing before it:

| Espace de travail | Outil | Il y a | Sujet |
|---|---|---|---|

"Sujet" is one sentence of 12 words max that you write from the topic and the last
demandes, not a copy of them. It has a subject and a verb in the présent:
« La session ajoute l'export PDF des factures. »

Then ask with AskUserQuestion which espace de travail to recap, offering the four most
recent. Write the question in STE: « Quel espace de travail faut-il résumer ? »

## 2. Recap of one workspace

Run `$R show <workspace>`. If it reports several matches, start with one `NOTE :` line
that gives the path taken. Write the recap from that output only. Use these headings, in
this order, and leave out a heading that has no content:

- **Objectif** — what the work is for, in 1 or 2 sentences.
- **Fait** — a bullet list of finished work. Each bullet is one fact, backed by a file
  or a commit from the output.
- **En cours** — a bullet list of work started and not terminé: the last demandes, the
  last réponse, the unchecked tâches of a `task.md`, the uncommitted files of the git
  block.
- **Questions ouvertes** — the questions the agent asked without an answer, one per
  bullet.
- **Prochaine étape** — a numbered procedure of 1 to 5 steps. Each step is one action
  that starts with an infinitive. Write step 1 so that the user can paste it as the next
  demande.

When several sessions (or outils) worked on the same espace de travail, merge them into
one sequence of facts. Name the outil only when the difference matters.

## 3. Resume

Under the heading **Reprendre**, put the `ATTENTION :` notes first if the git block shows
a risk (rule 11). Then give the `resume:` command of the session to continue (the most
recent, unless the recap points to another one), in a code block, ready to paste:

```bash
cd ~/lab/dev/... && claude --resume <id>      # or agy --conversation <id>, opencode -s <id>
```

If that espace de travail is the current directory, write instead:
« Continuer dans cette session avec l'étape 1 de la Prochaine étape. »

## 4. Check before you send

Read the answer once against the rules. For each sentence, check: the length, one idea,
the active voice, a simple tense, the glossary terms, no filler. Rewrite each sentence
that fails. Stop when about 4 sentences out of 5 pass all checks.
