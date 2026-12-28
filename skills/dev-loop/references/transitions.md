# State transitions (normative)

The full transition table, termination predicate, and escalation conditions for `dev-loop`. Where SKILL.md summarizes, this file decides.

Mode is resolved at preflight (`light` | `full` | `noreview`) and frozen in the LOOP file. Apply only the rows whose **Mode** column includes the run's mode (`all` means every mode).

## Mode effects

| Mode | Review | TESTING `pass` → | REVIEWING |
| --- | --- | --- | --- |
| `light` | exactly `code-quality-reviewer` + `spec-reviewer` | REVIEWING | yes |
| `full` | `code-quality-reviewer` + `spec-reviewer` + `security-reliability-reviewer` | REVIEWING | yes |
| `noreview` | none — `review-code` is never invoked; `REVIEW-NNN` ids do not exist | termination check | no |

No mode runs mutation testing.

`security-reliability-reviewer` never runs in `light` — not on Round 0, not on re-entry, not on the last round. Adding it is a mode change: the preflight upgrade, or the user's call.

`spec-reviewer` runs in every `light` and `full` round. It is dropped only for a resumed LOOP whose plan predates `## Spec`, as Preflight records. Its findings share the `REVIEW-NNN` id space, so triage and predicate ⑥ treat them like any other review finding.

## Transition table

A row fires on a **recorded** return: the stage's line is in the LOOP file's current round. A persona that is still running has no Stage Status, so no row applies and no later stage starts.

| State | Stage skill | Stage Status | Mode | → Next |
| --- | --- | --- | --- | --- |
| PLANNED | (preflight) | checks pass | all | IMPLEMENTING |
| PLANNED | (preflight) | plan/Spec/AC/AB missing or not single-step (Spec exempt only on resume, per Preflight) | all | REFUSED — route to `plan-dev` |
| IMPLEMENTING | implement-dev | `pass` | all | TESTING |
| IMPLEMENTING | implement-dev | `needs-design-decision` | all | start `architect` read-only → resume `implementer` with the decision in the brief. Does not consume loop budget. Not `blocked`. |
| IMPLEMENTING | implement-dev | `blocked` | all | BLOCKED_DIRECTION — surface `## Decision Needed`, suggest `plan-dev` re-entry |
| IMPLEMENTING | implement-dev | `failed` | all | start the same `implementer` once more; if still `failed` → ESCALATED |
| TESTING | test-dev | `pass` | light, full | REVIEWING |
| TESTING | test-dev | `pass` | noreview | termination check → READY_TO_COMMIT |
| TESTING | test-dev | `pass-with-suspected-defects` | all | TRIAGE (loop) — per `TEST-NNN` finding, by `review-code`'s caller-triage rules: **Fix** → queue for FIXING; **Accept** (with basis) → record an AR entry, finding closed |
| TESTING | test-dev | (triage done: any Fix) | all | FIXING |
| TESTING | test-dev | (triage done: all Accept) | light, full | REVIEWING |
| TESTING | test-dev | (triage done: all Accept) | noreview | termination check → READY_TO_COMMIT |
| TESTING | test-dev | `blocked` | all | ESCALATED — surface `## Decision Needed` |
| TESTING | test-dev | `failed` | all | start the same `tester` once more; if still `failed` → ESCALATED |
| REVIEWING | review-code (mode's reviewers) | `pass` | light, full | termination check → READY_TO_COMMIT |
| REVIEWING | review-code (mode's reviewers) | `needs-decision` | light, full | TRIAGE (loop, by review-code's caller-triage rules). After triage: any Fix → FIXING; all Accept (ARs recorded) → re-evaluate status |
| REVIEWING | review-code (mode's reviewers) | `changes-required` | light, full | FIXING |
| FIXING | fix-dev (per finding) | `pass` (all queued fixes) | all | TESTING(reduced) — opens round N+1 |
| FIXING | fix-dev | `needs-confirmation` | all | Fix needs its own plan. Inside the plan's direction → classify the finding Accept with basis `out-of-scope`, record the follow-up, continue. Outside it → BLOCKED_DIRECTION |
| FIXING | fix-dev | `blocked` | all | ESCALATED |
| FIXING | fix-dev | `failed` | all | start a fresh `implementer` with the same `fix-dev` brief once more; if still `failed` → ESCALATED |

Any unresolved `## Decision Needed` in any return stops the loop regardless of row: direction conflicts → BLOCKED_DIRECTION, everything else → ESCALATED.

If a persona cannot start, run this stage in the current session against the same skill and brief and record `in-session` in the round. Never do it silently. That fallback is not a table row; it applies to every state that starts a persona.

`review-code` appears in no `noreview` row. A REVIEWING state, `needs-decision`, and `changes-required` do not exist in that mode.

## TESTING scope

- **Round 0**: unit + e2e over the resolved scope.
- **Reduced (re-entry after fixes)**: unit + e2e over the changed files only.

## Termination predicate (all 9 must hold for READY_TO_COMMIT)

1. Every plan `## TODOs` checkbox is `[x]`.
2. Every AC in `## Acceptance Contract` is linked to verification evidence (return `## Evidence` / report `AC:` lines).
3. implement-dev returned `pass` and the IMPL report is saved.
4. The rediscovered generic gates (lint/unit/e2e/build) are green.
5. The latest test-dev run is `pass`, or `pass-with-suspected-defects` with every Fix-classified finding resolved.
6. Zero `TEST-NNN` findings that are unclassified or Fix-classified. In `light` and `full`, also zero HIGH/CRITICAL `REVIEW-NNN` findings that are unclassified or Fix-classified. Predicate ⑥ holding in `light` says nothing about security and reliability, which no reviewer read.
7. Every Accept-classified finding is recorded as an AR entry — review and test findings alike.
8. No unresolved `## Decision Needed` or `needs-confirmation` anywhere.
9. The LOOP file carries the final state and evidence (`## Result` appended).

⑥ and ⑦ hold in `noreview` too: what that mode removes is the reviewer, not the machinery for knowingly accepting a defect.

## Escalation conditions

- **Budget**: completed remediation rounds would exceed the Loop budget (plan `## Authority Boundaries`, default 3).
- **No-progress**: the same blocking finding survives two consecutive rounds, or the blocking-finding count fails to decrease between rounds.
- **Immediate**: `blocked`, `needs-confirmation`, or an unresolved `## Decision Needed` from any stage, per the table above. `failed` after the same-persona one-retry is also immediate. `needs-design-decision` is not an escalation.
- **Authority**: an action the plan's `## Authority Boundaries` marks destructive or externally visible (data deletion, a push to a shared branch, a deploy, a message to someone outside the run) — stop and report; never proceed on inference. Reversible must-ask items that only touch the working tree are the loop's call; record them in the LOOP file.

Every escalation appends its reason to the LOOP file (`Stop reason`, and `## Result` when the loop ends there) before reporting.
