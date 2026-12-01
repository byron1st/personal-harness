### Bug fix

**You own the diagnosis and the fix. Every shipped line traces to runtime evidence.** A change that "might help" is a hypothesis, not a fix, and it does not ship. When evidence refutes a hypothesis, revert what it motivated.

1. **Reproduce it yourself** as a command, a test, or a script that fails. If it will not reproduce, synthesize the trigger, tighten the conditions, or add instrumentation until it fires. For a work service, pull the failing requests with `loki-log-search`. Ask the user only with a specific reason the environment cannot reach the target, after driving it as far as it goes.
2. **Binary-search the cause.** List the candidate hypotheses and rule them out one split at a time with runtime evidence. Seed them with the regression history (`git log -p`, `git blame`, the PR or MR that touched the area). When program state is unclear, add logging and read it as the code runs. Confirm the surviving mechanism with a run before you plan the fix.
3. **Size the fix.** A fix that restores established intent inside one defect goes on to step 4. A fix that needs new design (a changed contract, a new type or boundary, work across several modules) goes to the Feature playbook, with the repro and the mechanism as plan input.
4. **Pin it.** When the repro has a cheap local test path, write it as a failing test now and commit it alone with `commit-code` (on the default branch, create a fix branch first) (`test:` prefix), so the history shows red before green. The test comes from you, not from whoever writes the fix.
5. **Fix** through a fresh `implementer` persona with a `fix-dev` brief. Its brief carries the defect, the expected behavior, the repro command, the confirmed mechanism, and the scope.
6. **Verify on the same surface.** The original repro now passes, and the repository's lint and test gates are green. "Inconclusive" or a different surface is not a pass.
7. **Harden and review.** Run `test-dev` through the `tester` persona over the diff, then `review-code` (two axes, or all four for authn/authz, secrets, concurrency, or partial-failure code). Triage suspected defects and blocking findings by `review-code`'s caller-triage rules. Each Fix goes to a fresh `implementer` with a `fix-dev` brief, then steps 6 and 7 run again. Three rounds without converging is a dead end; stop and report.
8. **Commit** the fix with `commit-code`, commit-only, on top of the step 4 test commit. Push or open a PR or MR only when the request asked for it.

**Reply:** what was broken, the root cause, the fix, how you verified it, and the failing-then-passing repro output pasted verbatim. End with **Decisions made for you**.
