---
name: principle-minimize-reader-load
description: "Apply when shaping or reviewing code that is hard to trace, and as the success test of a refactor. Count the layers between a question and its answer and the hidden state a reader must hold; collapse forwarding layers and shrink mutable scope."
disable-model-invocation: true
---

# Minimize Reader Load

Reader load is the work a reader does to understand code. It has two independent axes: the layers to trace between a question and its answer, and the hidden or mutable state to hold in mind. Guard both.

- **Collapse layers that only forward:** wrappers with one caller, adapters with no second implementation, pass-through methods. Inline them.
- **Shrink state scope:** returns over mutation, locals over fields, fields over package state, package state over globals. Derive a value instead of keeping two copies in sync.
- **Name an invariant once,** at the boundary, not in every consumer.

The test: can a new reader answer "where does X come from?" and "what can change X?" in under 30 seconds? If not, cut layers or cut state.

A refactor that lowers reader load nowhere is reverted; see the Refactoring playbook.
