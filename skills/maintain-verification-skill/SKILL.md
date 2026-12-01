---
name: maintain-verification-skill
description: Periodic pass that keeps a project's verification skill (`.agents/skills/verify-*/`) and its feature map honest. Reads every feature from source with parallel read-only helpers, drives every feature live in one session, and lands at most one commit of proven corrections. Use for /maintain-verification-skill, "audit the verify skill", or after a stretch of changes to user-facing surfaces.
disable-model-invocation: true
---

# Maintain a verification skill

A feature map goes stale the moment the app changes. This skill is the upkeep pass for a skill made by `create-verification-skill`, or any project-local verification skill with a feature map. The unit of rigor is the feature, not every sentence: cover every feature file from source and drive every feature live, without running every bullet.

The Feature playbook of `dev-mode` already updates a feature file when a change alters its surface. This pass catches what that misses: surfaces nobody mapped, drift from changes made outside the harness, and harness recipes that stopped working.

## Outcomes

Pick one, and say which:

- **clean**: every feature got source and live coverage, and nothing is worth changing. No branch, no commit.
- **changed**: one commit lands proven corrections to the map, the skill body, or its helpers.
- **blocked**: coverage could not finish, or a proven fix could not land safely. Say exactly what blocked it.

## Edit scope

Edit only the verification skill's own directory: its `SKILL.md`, `features/`, and the helper scripts it owns. Never edit product code in this pass. Behavior the map describes that the app no longer has is either doc drift (fix the map) or a product regression (report it to the user; do not paper over it in the map).

Run notes (features covered, unreachable prerequisites, confirmed drift, outcome) go into a run directory as `plan-dev` describes, never into the working tree, and are deleted with it once the outcome is reported. Evidence goes into `<run directory>/evidence/`.

## Pass

0. **Locate the target**: the project-local skill whose body has Launch and Drive sections and a feature map, under `.agents/skills/verify-*/`. Check that `.claude/skills/` and `.grok/skills/` link to it rather than holding copies; a copy is drift, and the fix is the relative symlink. Several candidates → ask the user which one. None → stop and point at `create-verification-skill` instead of inventing a target.

1. **Index hygiene.** Read `features/README.md` and list its sibling files. Fix missing, extra, duplicate, or dead entries. Keep this light; no generated inventory.

2. **Source wave.** Start one read-only helper agent per feature file, all at once, with `Read $HOME/.agents/skills/dev-mode/worker.md before anything else.` as the first line of each brief. Each explains how its user-facing feature works from source, flags likely drift with `file:line` citations, and returns one short live-verification recipe. Helpers never drive the app and never edit files, and each returns only its reduced findings (`principle-guard-the-context-window`). Return shape: feature summary, source entry points, likely drift or none, one recipe.

3. **Reconcile.** Every feature file has a returned summary. Merge overlapping recipes into as few app states as practical. Spot-check cited drift; do not re-prove clean claims. Sweep recent churn (`git log` since the map last changed) for user-facing surfaces missing from the map, and require a concrete source path before calling one missing.

4. **Live pass.** Required even when the source looks clean. You own all driving; follow the skill's own launch model, which decides between one long-lived instance driven in sequence (servers, UIs) and a fresh isolated session per drive (short-lived CLIs). Drive every feature at least once, and hold three invariants the whole pass, whatever fails:
   1. Never drive an instance you have not health-checked since it last did something surprising. Run doctor before the first drive, on each fresh session where sessions are the unit, and again after any failed drive. Where doctor cannot see the failure (a wedged UI on a healthy process), reset to a known state or relaunch.
   2. Evidence captured so far survives every cleanup. Check it at its named location; do not assume it.
   3. Nothing a drive started outlives its use. Clean failed-attempt residue whether the session is stuck, exited, or shared; for a shared instance, clean the residue, not the instance.

   A doctor failure caused by drift in the skill is drift: fix it within the edit scope and retry once, restarting only what the fix invalidated, before calling the pass blocked. A feature counts as verified-unreachable only with the concrete prerequisite (auth, entitlement, OS, external state) and the route you tried; a prerequisite the map omits is drift. Re-drive every harness fix live before it lands. Tear down after the last drive of the run, re-proofs included.

5. **Triage.** A wrong or missing user-POV description is doc drift: fix it. Working behavior the harness cannot drive is a harness gap: fix it, with any new helper executable and its invocation in the skill body. App behavior that is broken is a product gap: record it for the user and keep it out of this commit; the `dev-mode` Bug fix playbook is the route for it.

6. **Land or stop.** For changed: re-read every changed file, then commit once with `commit-code` (`chore:` prefix) on a branch of its own, commit-only. Open a PR or MR only when the request asked for one. For clean or blocked: no commit. Report the outcome and the coverage honestly.

**Reply:** the outcome, the features covered from source and live, each confirmed drift and its fix, verified-unreachable features with their prerequisites, product gaps for the user, and the commit if one landed.
