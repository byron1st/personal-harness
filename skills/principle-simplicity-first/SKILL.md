---
name: principle-simplicity-first
description: "Apply to every change, and above all when tempted to add a feature, an abstraction, a layer, an option, or error handling nobody asked for. Write the minimum code that solves the problem, make the smallest diff that does it, and put each decision in one place."
disable-model-invocation: true
---

# Simplicity First

Write the minimum code that solves the problem. Nothing speculative.

- No features beyond what was asked.
- No abstractions for single-use code.
- No flexibility or configurability that was not requested.
- No error handling for scenarios that cannot happen. Where a scenario can happen depends on the boundary, see `principle-boundary-discipline`.
- If you wrote 200 lines and it could be 50, rewrite it.

**Minimize the diff.** The smallest change that solves the problem ships. Fewer lines beat elegant boilerplate, and a cleanup that "might help" is reverted.

**Consolidate decisions.** Do not make the same choice in several places. Put it behind one source of truth and pass the result down as a plain value.

The test: would a senior engineer call this overcomplicated? If yes, simplify.
