---
name: principle-encode-lessons-in-structure
description: "Apply when you catch yourself writing the same instruction a second time, or notice a correction recurring. Encode the rule as structure, a type, a lint, a check, or a script, instead of more text."
disable-model-invocation: true
---

# Encode Lessons in Structure

A lesson written as prose depends on the next agent reading and obeying it. A lesson written as structure fails loudly when broken. When a correction recurs, encode it.

- **Prefer, in order:** architecture that removes the mistake, a type that rejects it, a lint or check whose error names the fix, a test. The `correct` skill runs this ladder and proves each check fails on a real past mistake.
- **Put checks where the gates already run** (the Makefile or `package.json` targets), so `detect-commands.sh` and every implement, fix, and test run pick them up.
- **Corollary:** when the fix is structural, use only the structural fix. The instruction was the symptom, and keeping both leaves two sources that can drift.
- **When the lesson needs judgment** and cannot be encoded, make the instruction prominent and add an example of the failure it prevents.
