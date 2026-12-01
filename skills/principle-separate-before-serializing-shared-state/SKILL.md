---
name: principle-separate-before-serializing-shared-state
description: "Apply when concurrent actors (parallel agents, workers, processes) might write to the same file, branch, key, or object. Remove the sharing first; serialize structurally only when one shared writer is a real invariant."
disable-model-invocation: true
---

# Separate Before Serializing Shared State

When concurrent actors might write the same file, branch, key, or object, first ask whether they need one shared object or are publishing independent facts. Default to giving each actor its own file, key, branch, or directory, and merge only where the state is read. Two workers each writing their own field into one `state.json` is still shared mutation.

- **Parallel agents get their own worktree and branch,** and their own run directory (each worktree has its own git dir, so `dev-mode/` never mixes).
- **Parallel reviewers and helpers return to the caller;** they never write a shared report.
- **Only when one shared write target is a real invariant,** serialize it structurally: a single writer, a lockfile, sequential phases, or compare-and-swap. Instructions are not concurrency control, and "we need a lock" is a smell to check first.
