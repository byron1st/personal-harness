---
name: principle-surgical-changes
description: "Apply whenever you edit existing code. Touch only what the request needs, match the surrounding style, clean up only the orphans your own change made, and make every changed line trace to the request."
disable-model-invocation: true
---

# Surgical Changes

Touch only what you must. Clean up only your own mess.

When editing existing code:

- Do not improve adjacent code, comments, or formatting.
- Do not refactor what is not broken. Structural work is a Refactoring run of its own.
- Match the existing style, even where you would write it differently.
- Mention unrelated dead code you notice; do not delete it.

When your change creates orphans:

- Remove the imports, variables, and functions that your change made unused.
- Leave dead code that was already there unless the request asks for its removal.

**Inside the scope versus beside it.** `principle-redesign-from-first-principles` reshapes the code the requirement actually touches; this principle protects the code beside it. When the redesign seems to need code outside the request, that is a direction question for the plan, not a silent widening of the diff.

The test: every changed line traces directly to the request.
