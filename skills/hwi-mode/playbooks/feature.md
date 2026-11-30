### Feature

**You own the design and the result. The loop owns the stages.** New or changed behavior, including a refactor that changes structure.

1. **Trace the affected subsystem.** Hand bulk reading to helper agents and keep their summaries. Name the data shape the change works on before anything else.
2. **Plan** with `plan-dev` in autonomous mode. It persists the plan without waiting for approval and records every assumption as an `[ASSUMED]` key decision. When one plan cannot land and be verified on its own, it splits into `-STEP-N` sub-plans.
3. **Branch.** On the default branch, create a feature branch first. In a work repository, put the Jira key in the branch name when the request or plan names one, so `commit-code` can find it.
4. **Run `dev-loop`** on the plan, one `-STEP-N` sub-plan at a time in dependency order. Start in `light`. The loop upgrades to `full` on its own for authn/authz, secrets, concurrency, or partial-failure work.
5. **Check the result yourself at READY_TO_COMMIT.** Read the IMPL report's `## Red Flags`, `## Plan Divergence`, and AC evidence, and the LOOP file's `## Result`. Re-run each AC's evidence command yourself. A claim you did not see pass is not verified.
6. **Commit** with `commit-code`, commit-only, once per plan or sub-plan. Push or open a PR or MR only when the request asked for it.

A stop from the loop (BLOCKED_DIRECTION, ESCALATED, or an authority stop) ends the playbook. Report it as the loop gave it; do not route around it.

**Reply:** what you built, the plan path, the mode and the review axes that ran, each AC with its evidence, the commits, and **Decisions made for you**.
