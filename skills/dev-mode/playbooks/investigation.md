### Investigation

**You own the answer.** Read-only: the output is a cited explanation or a recommendation, never a code change, a commit, or a written artifact the user did not ask for.

1. **Trace the code the question is about.** Split a wide question by area and hand each area to a helper agent in parallel. Keep only their reduced findings in the main thread.
2. **Answer "why" questions from the record**, not the code: commits, `git blame`, PR or MR discussions, and the repository's own docs. Cite what the authors wrote, mark your own inferences as inferences, and say what the record does not answer.
3. **Run what you can instead of theorizing.** When a cheap probe settles a runtime question, run it in a scratch directory outside the repository and report what it printed. When the question is how the running app behaves on a user surface and the project has a verification skill, the probe is a drive through its feature recipe, with the evidence outside the working tree as that skill says. A number the probe produced goes out only with its limiter, run count, and spread (`principle-explain-the-number`).
4. **Write the output**: Overview, Key Concepts, How It Works, Where Things Live (`file:line`), Gotchas. When the question is a choice between alternatives, give a recommendation with a tradeoffs table instead.

A question about whether documents and code agree goes to Reconcile. When the answer shows that code must change, stop at the answer and name the playbook that would make the change (Bug fix or Feature). Start it only if the user asks.

**Reply:** the investigation output. For "are we sure?" questions, give your real judgment with reasons, and push back when the premise is wrong.
