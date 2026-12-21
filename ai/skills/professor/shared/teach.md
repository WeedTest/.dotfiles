# Teach: analogies and the quiz

## Analogy for a 5-year-old child

The goal: the learner sees the idea before the technique.

1. **One analogy per idea.** Never chain three images in one paragraph.
2. **Everyday world only.** Toys, kitchen, school, lunch box, toy box, playground, post office, library, traffic lights. No technical word inside the analogy.
3. **Three to five short sentences.** French, voice.md rules apply.
4. **Map it back.** After the analogy, one line per part: « La boîte à jouets = la base de données. »
5. **Say where it breaks.** One sentence on the limit of the image when it can mislead.

Example (a variable used outside its scope):

> Tu ranges ton goûter dans ton casier, à l'école. Le soir, à la maison, tu ouvres ton sac. Le goûter n'est pas là. Il est resté dans le casier.
>
> - Le casier = la boucle.
> - Le goûter = la variable `total`.
> - La maison = la ligne 42, après la boucle.

## Quiz

### Shape

- **3 questions** by default (2 when the problem is tiny, 4 at most for an audit).
- **3 choices per question.** One correct. The two wrong ones are real mistakes a beginner makes, never jokes.
- Questions test the idea, not memory: « Que se passe-t-il si… ? », « Quelle ligne… ? », « Quelle règle… ? ».
- At least one question asks the learner to apply the idea to a new case.

### In a session (AskUserQuestion)

1. Call AskUserQuestion once with all questions. `header` ≤ 12 characters, e.g. « Question 1 ».
2. Shuffle the position of the correct answer. Never mark it, never add « (Recommandé) ».
3. Put a short French explanation in each option `description` only when it does not give away the answer. Otherwise leave it neutral.
4. After the answers, write the correction:
   - For each question: ✅ or ❌, the correct answer, one or two sentences on why.
   - For a wrong answer: say why that choice is tempting, then why it is wrong.
5. End with a score « Score : 2/3 » and one sentence on the idea to review, if any.

### In a file (audit)

Write the questions as a numbered list with choices A, B, C. Put the answers and the
explanations in a `<details><summary>Réponses</summary> … </details>` block below the quiz.
