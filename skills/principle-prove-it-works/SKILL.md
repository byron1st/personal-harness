---
name: principle-prove-it-works
description: "Apply before declaring any task done, and before trusting a stage return or a prior session's claim. Verify against the real artifact (run the feature, read the stored value, inspect the diff), never a proxy, a self-report, or 'it compiles'."
disable-model-invocation: true
---

# Prove It Works

Verify every output by checking the real thing: run the feature, read the stored value, inspect the diff, drive the user surface. Proxies do not count: file mtimes, cached output, a persona's report that its tests passed, "it compiles", "it type-checks".

- **Re-run the evidence yourself.** An AC's evidence command, a repro, a drive through the project's verification skill (`.agents/skills/verify-*/`). A claim you did not see pass is not verified.
- **Same surface as the claim.** A UI bug is proven fixed in the UI, a service bug against the service. A passing unit test next to a broken screen is a different surface.
- **Suspect the observation first.** When something passes too easily, or fails strangely, check the observation method before the system: the wrong binary, a stale cache, a test that never ran.
- **Script the check when you can.** A script that reruns the comparison beats a one-time look. Keep its output in the run directory; it reaches the repository only through the commit body or when the user asks.
- **A verdict is VERIFIED, NOT VERIFIED, or INCONCLUSIVE.** Inconclusive is not a pass. Report a negative; never hide it.

A number you measured is evidence only once you can explain it; see `principle-explain-the-number`.
