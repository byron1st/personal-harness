---
name: principle-foundational-thinking
description: "Apply before writing logic: choosing core types and data structures, sequencing scaffold versus feature work, or deciding what concurrent actors share. Name the data shape first so the downstream code becomes obvious."
disable-model-invocation: true
---

# Foundational Thinking

Get the data shape right before writing logic. Name the core types first, trace every access pattern, and choose structures that match the dominant paths. Keep the structure DRY, not every line.

- **Data shape before logic.** A plan names the shape the change works on before its steps; a bug report names the state that went wrong before the code that produced it.
- **Ask what concurrent actors share.** Before sharing state, ask what happens if another actor changes it at the same time. If the answer is not "nothing", isolate it (`principle-separate-before-serializing-shared-state`).
- **Scaffold first.** What helps every later step (CI, the test harness, a verification skill, shared types) goes first, right after removing dead code.
- **Keep commits small and single-purpose.**
