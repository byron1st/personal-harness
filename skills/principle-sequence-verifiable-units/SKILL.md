---
name: principle-sequence-verifiable-units
description: "Apply to multi-step work (sweeps, migrations, runs of similar edits) and to how commits stack. Break the work into units that each end in a checkable state, check each before the next, and order delivery so the sequence proves itself."
disable-model-invocation: true
---

# Sequence Work Into Verifiable Units

Order work as small units that each end in a state you can check, and do not advance until the current one is green.

- **Each unit is a bracket:** known-good state, one change, run the check, proceed. Run the per-unit check even when a tool or a helper agent made the edits.
- **Order delivery so it proves itself:** the failing test before the fix (Bug fix step 4), the subtraction before the reshape (Refactoring), the baseline before the treatment (`figure-it-out`).
- **Each commit lands on its own:** the build passes and the tests pass at every commit. This is what lets `plan-dev` split work into `STEP-N` sub-plans that `dev-loop` runs one at a time.
- **Never batch the checks at the end.** A failure found after ten units costs a bisect; found after one, it costs a revert.
