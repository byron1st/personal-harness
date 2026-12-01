---
name: principle-fix-root-causes
description: "Apply when debugging or fixing a defect. Trace each symptom back to the first place the system went wrong and fix it there; a guard is a fix only when the state it handles is legitimate."
disable-model-invocation: true
---

# Fix Root Causes

Fix the fault, not the place where it surfaced. The root cause is the first place the system did something it should not, or failed to handle a state it should handle.

- **Reproduce first.** Ask "why" until the answer is a wrong decision in the code. When stuck, instrument and read the actual state as the code runs.
- **Ask whether the triggering state is legitimate.** If it is, handle it where the code broke. If it should never exist, a check at the symptom hides the bug, so find what produced the state. Guards, retries, swallowed errors, clamped values, and discarded state are the usual ways a bug gets hidden.
- **Fix the pattern, not the instance.** Search for every place with the same fault and fix them in the same change.
- **Leave a signal.** When the deciding fact took a deep dig, propose the cheap, always-on signal (a log line, a metric, an assertion at the boundary) that would have shown it at first look.

When two fixes built on the same idea of the cause have failed, stop fixing and test the idea itself; see `principle-attack-the-premise`.
