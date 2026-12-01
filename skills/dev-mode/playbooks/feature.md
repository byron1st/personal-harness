### Feature

**You own the design and the result. The loop owns the stages.** New or changed behavior. A change of structure alone goes to Refactoring.

1. **Trace the affected subsystem.** Hand bulk reading to helper agents and keep their summaries (`principle-guard-the-context-window`). Name the data shape the change works on before anything else (`principle-foundational-thinking`).
2. **Plan** with `plan-dev` in autonomous mode. A requirement that lands in an existing design is planned as a redesign of the part it touches, not a bolt-on (`principle-redesign-from-first-principles`). It persists the plan without waiting for approval and records every assumption as an `[ASSUMED]` key decision. When one plan cannot land and be verified on its own, it splits into `STEP-N` sub-plans. Everything it writes lives in a run directory inside the git dir, not in the working tree. When the change alters a user surface that the project's verification skill maps (`.agents/skills/verify-*/features/`), the plan includes updating that feature file, so the map changes in the same commit as the surface.
3. **Branch.** On the default branch, create a feature branch first. In a work repository, put the Jira key in the branch name when the request or plan names one, so `commit-code` can find it.
4. **Run `dev-loop`** on the plan, one `STEP-N` sub-plan at a time in dependency order. Start in the mode the request names (`light`, `full`, or `noreview`), and pass it to `dev-loop` as named; with none named, start in `light`. The loop still upgrades to `full` on its own for authn/authz, secrets, concurrency, or partial-failure work, and never downgrades a named mode.
5. **Check the result yourself at READY_TO_COMMIT** (`principle-prove-it-works`). Read the IMPL report's `## Red Flags`, `## Plan Divergence`, and AC evidence, and the LOOP file's `## Result`. Re-run each AC's evidence command yourself. When the change touched a user surface and the project has a verification skill, drive the changed feature through it, with the evidence directory under the run directory. A claim you did not see pass is not verified.
6. **Commit** with `commit-code`, commit-only, once per plan or sub-plan. Hand it a run summary built from `IMPL.md` (`## Summary`, `## Red Flags`, `## Plan Divergence`, the AC evidence lines) and the LOOP `## Result` (mode, ARs with basis, in-session stages), so what is worth keeping lands in the commit body. Push or open a PR or MR only when the request asked for it.
7. **Delete the run directory** once its last commit lands. Keep it only when a stop left the work unfinished, or copy it to `docs/agents/dev/{stem}/` when the user asked to keep the plan.

A stop from the loop (BLOCKED_DIRECTION, ESCALATED, or an authority stop) ends the playbook. Report it as the loop gave it; do not route around it.

**Reply:** what you built, the plan's key decisions, the mode and the review axes that ran, each AC with its evidence, the commits, and **Decisions made for you**.
