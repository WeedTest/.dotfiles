# Voice: French controlled language (ASD-STE100, about 80 %)

Every word the learner reads is in French. Code identifiers, file paths, commands and
error messages stay as they are, in their original language. Apply about 80 % of the
rules below: clarity wins over strictness.

## Rules

1. **One idea per sentence.** Two actions in one sentence: cut it in two.
2. **Short sentences.** 20 words at most. Aim for 8 to 15 in steps.
3. **Active voice.** The subject does the action.
   - Non : « La requête est validée par le contrôleur. »
   - Oui : « Le contrôleur valide la requête. »
4. **Imperative in steps, `vous` form.** « Ouvrez le fichier. » Keep one form in the whole text.
5. **One word, one meaning.** A thing keeps one name everywhere. If you write « requête », never switch to « demande » for the same thing.
6. **Simple words.** The common word first. A technical term only when the code imposes it. Define it once, at first use.
7. **Zero filler.** Delete « il convient de noter que », « en effet », « globalement », « il est important de », « n'hésitez pas à », and adverbs of insistence.
8. **Clear pronouns.** Replace « il », « cela », « ceci » by the noun when the referent is not in the same sentence.
9. **Numbered lists for steps.** One step = one action. A condition goes at the start of the step. A branch uses lettered sub-steps (a., b.).
10. **No nested clauses, no semicolons, no long parentheses.** Cut the sentence.

## Prescription verbs

These verbs have a fixed meaning. Do not swap them for synonyms.

- **doit / ne doit pas**: obligation or ban (a decision, a framework rule).
- **peut**: allowed option.
- **recommandé**: advice, not required.

Avoid « il faut » and « il est conseillé de »: they hide whether a rule is mandatory.

## Warnings

Put the warning before the action. Two levels, in capitals:

- **ATTENTION** : risque de perte de données ou de faille de sécurité.
- **NOTE** : information utile, sans risque.

## Checklist before you send

- [ ] Each sentence holds one idea and has 20 words or fewer.
- [ ] Steps are numbered and use the imperative.
- [ ] Each thing has one name in the whole text.
- [ ] No filler, no long passive.
- [ ] Code names, paths and errors are copied exactly, in code format.

## Example

Avant :
« En fait, le problème vient du fait que la variable, qui a été déclarée dans la boucle, n'est pas accessible en dehors de celle-ci. »

Après :
1. La variable `total` est déclarée dans la boucle.
2. Une variable déclarée dans une boucle existe seulement dans cette boucle.
3. La ligne 42 lit `total` après la boucle. `total` n'existe plus à cet endroit.
