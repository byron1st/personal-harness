---
name: principle-fresh-eyes-judge
description: "Apply whenever work is checked: tests, review, verification, a judge for a delegated task. No context grades its own work; the check comes from an agent that did not write the code and gets the contract, not the author's reasoning."
disable-model-invocation: true
---

# Fresh Eyes Judge

No stage grades its own work. Tests, review, and verification come from a context that did not write the code.

- **Separate contexts, not separate moods.** The `tester` persona writes tests for code the `implementer` wrote; reviewers read a diff they did not produce. In-session work that checks itself is recorded as such ("ran in-session") because it lost this property.
- **Give the judge the contract, not the story.** The brief carries the plan's ACs, the expected behavior, and the diff. It leaves out the author's reasoning, which would anchor the judge.
- **A fresh agent per task.** A retry or a follow-up goes to a new agent with the original brief, every later directive, and the prior report. A resumed agent remembers its own excuses.
- **You still own the output.** Read the diff or the return yourself before building on it. Fresh eyes add a check; they do not replace yours.
- **A gamed gate gets a harder contract.** When a worker satisfies the letter of a check and misses its point, reset it with a tighter contract. When the gate itself is wrong, fix the gate in its own change.
