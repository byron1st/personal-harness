---
name: principle-subtract-before-you-add
description: "Apply when sequencing an addition, a refactor, or a rewrite. Remove dead code, redundant validators, one-caller wrappers, and stub references first, then build on the simpler base."
disable-model-invocation: true
---

# Subtract Before You Add

When evolving a system, remove complexity first, then build. Default to subtraction.

- **Sequence removal before construction.** Dead code, redundant validators, one-caller wrappers, and orphan references go first, in a commit of their own when the subtraction is not trivial (Refactoring's `STEP-1`).
- **Cut before you polish.** Reach the minimum before investing in quality.
- **Design for observed usage,** not speculative edge cases. No validators, parsers, or guards beyond what the contract demands.
- **Delete instead of stubbing.** A reference with no remaining content is removed, not left as a pointer to nothing. This holds for prompts and skills too: drop redundant instructions and templates.

Leave the design slightly simpler than you found it, behind the same or a smaller surface.

Subtraction inside the request is this principle. Dead code beside the request is `principle-surgical-changes`: mention it, do not delete it.
