---
name: principle-exhaust-the-design-space
description: "Apply when an architectural decision, a new feature's shape, or a novel interaction has no precedent in the codebase and is expensive to reverse. Build two or three genuinely different candidates and compare them side by side against the requirements before committing to one."
disable-model-invocation: true
---

# Exhaust the Design Space

The first design that comes to mind is shaped by whatever was read last. When a decision has no precedent in the codebase and is expensive to reverse, commit only after comparing two or three genuinely different candidates.

- **Different, not variations.** Each candidate takes a different stance: the simplest thing that meets every requirement, the shape built to grow along the axis the requirements hint at, the shape that puts operations or failure handling first. Three tweaks of one idea are one candidate.
- **Independent.** Produce each candidate without seeing the others, so the second does not anchor on the first (`principle-fresh-eyes-judge`). In `dev-mode` that means one fresh `architect` per candidate, each with its own lens.
- **Side by side, against the requirements.** Compare in one table, row per requirement, plus cost, risk, and what is hard to reverse. A candidate that misses a stated requirement says so instead of being dropped.
- **Settle by running when you can.** A fork a throwaway probe can decide (a timing, a library's real behavior, a query plan) gets the probe, in a scratch directory outside the repository, not a longer argument.
- **Pick, then graft.** Choose the base a future maintainer can extend most easily, and fold in the one or two strong parts of the others by redesigning (`principle-redesign-from-first-principles`), not by averaging.
- **Know when not to.** A shape that is already clear, local, and cheap to change does not need this; one design and `principle-simplicity-first` is enough. Running this twice over a settled design is waste.

For a user-facing interaction where the right answer depends on feel, the candidates are throwaway prototypes behind one switcher, compared by looking at them.
