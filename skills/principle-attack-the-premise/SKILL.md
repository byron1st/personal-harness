---
name: principle-attack-the-premise
description: "Apply when two or more fixes that share one premise have failed the same gate (a test, a repro, a review finding that keeps returning). Write the premise down and test it directly before writing another fix that assumes it."
disable-model-invocation: true
---

# Attack the Premise

When two or more fixes that share one premise have failed the same gate, suspect the premise, not the fixes.

- **Write the premise down:** the one sentence every failed fix assumed ("the cache is stale", "the race is in the writer").
- **Test it before the next fix.** Find an observation that would come out differently if the premise were false, and make it. Look at how the failures are distributed, not only at how large they are.
- **If the evidence contradicts the premise,** look for what the failures share that the premise did not predict. When one part always lands on the losing side, change what puts it there instead of adding a mechanism that cleans up after it.

Do not start the next fix before the premise is written down and tested. In `dev-loop` and the Bug fix playbook, this check sits between the second failed round on a gate and the third; record the premise and the test's result in the LOOP file or the reply.
