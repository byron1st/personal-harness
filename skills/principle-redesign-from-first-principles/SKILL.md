---
name: principle-redesign-from-first-principles
description: "Apply when integrating a new requirement into an existing design. Redesign the touched part as if the requirement had been there from the start, instead of bolting it on, then deliver the redesign in verifiable steps."
disable-model-invocation: true
---

# Redesign From First Principles

When integrating a change, do not bolt it onto the existing design. Redesign as if the requirement had been a foundational assumption from the start.

- Read every affected file and understand the current design first.
- Ask: "If we were writing this from scratch with this requirement, what would we build?"
- Propagate the change through every reference: types, docs, examples, rationale sections.
- Think through the whole redesign, then deliver it in verifiable steps (`principle-sequence-verifiable-units`); `plan-dev` splits it into `STEP-N` sub-plans when one step cannot land on its own.

Scope: the redesign covers what the requirement touches. Code beside it stays as it is (`principle-surgical-changes`). A redesign that changes the plan's direction is a key decision of the plan, not something an implementer does on its own.
