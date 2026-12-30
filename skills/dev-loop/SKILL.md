---
name: dev-loop
description: "Drive an approved single-step plan through implement/test/[review]/(triage-fix) until READY_TO_COMMIT, deciding triage itself. Modes: light (default, code quality and spec reviewers), full (adds the security and reliability reviewer), noreview (no review). Use when asked to run a saved plan as a loop. Requires Spec + Acceptance Contract + Authority Boundaries."
disable-model-invocation: true
---

# Dev Loop

A thin controller driving one approved **single-step** plan through implement → test → (review) with `fix-dev` remediation cycles, until every termination predicate holds, then stopping at **READY_TO_COMMIT** with a report.

The loop owns **when**: the state machine, which persona each stage starts, triage, and spawn-failure fallbacks. It implements nothing itself and never merges the stage skills into one. It starts each stage's **persona**; the skill that persona follows does not start personas of its own.

[references/transitions.md](references/transitions.md) is **normative** for mode effects, the state × status table, TESTING scope, termination predicates, and escalation conditions. Where this file summarizes, that one decides.

## Inputs

- **Plan path** (required) — a `plan-dev` plan. If the invocation omits it, use the newest single-step `PLAN.md` under `$(git rev-parse --absolute-git-dir)/dev-mode/` whose `LOOP.md` is missing or unfinished, and name it in the first line. With no such plan, route to `plan-dev`.
- **Mode** — `light` (default) | `full` | `noreview`. Frozen at preflight; **never changes mid-run**.
- Multi-steps **main** plans are refused. Run each `STEP-N/PLAN.md` sub-plan through its own loop, in dependency order.

| Signal | Mode |
| --- | --- |
| `full`, `전체 리뷰`, all reviewers, `4축` (legacy), `dev-loop-full` | `full` |
| `light`, `2축`, `dev-loop-light` | `light` |
| `noreview`, no review, 리뷰 없이, `dev-loop-noreview` | `noreview` |
| omitted, `루프 돌려`, `dev-loop 실행`, `run the plan through the loop`, bare `/dev-loop` | `light` |

Two different modes named in one utterance → take the stricter one and say so. **Upgrade to `full` at preflight** when the plan or the expected change touches authn/authz, secrets, concurrency, partial-failure paths, or irreversible data operations, and record why in the LOOP file. The loop never downgrades a mode the user named.

| Mode | Review |
| --- | --- |
| `light` (default) | `code-quality-reviewer` + `spec-reviewer` |
| `full` | `code-quality-reviewer` + `spec-reviewer` + `security-reliability-reviewer` |
| `noreview` | none — `review-code` is never invoked |

No mode runs mutation testing. `test-dev` covers unit and e2e gaps only; mutation runs only when the user invokes it directly.

`light` runs the two T2 reviewers and was chosen for cost, not for miss cost: **`security-reliability-reviewer` does not run.** A change touching authn/authz, secrets, concurrency, partial-failure paths, or irreversible data operations belongs in `full`. `noreview` drops the reviewer fleet, not triage — `test-dev`'s suspected defects still go through Fix/Accept every round, and they are that mode's only source of remediation work.

## Preflight

1. Read the plan end to end. Enforce frontmatter `PlanType: single-step` (a `STEP-N` sub-plan qualifies) and `## Spec`, `## Acceptance Contract`, and `## Authority Boundaries`. On any miss, **refuse the run** and route to `plan-dev`. The loop does not degrade gracefully around a thin plan — its termination predicates are written against the contract, and `spec-reviewer` against the spec. One exception: resuming an existing LOOP whose plan predates `## Spec` runs without `spec-reviewer`; record `spec-reviewer: skipped, plan has no ## Spec` in the LOOP file and in `## Result`.
2. Read the **Loop budget** from `## Authority Boundaries`; default `3`.
3. Snapshot `git status --short` — the pre-existing-change baseline the loop must preserve.
4. **Prepare once**: run `$HOME/.agents/scripts/detect-commands.sh`, and `$HOME/.agents/scripts/resolve-scope.sh` when TESTING or REVIEWING is ahead. Put the JSON in every executor brief so no persona rediscovers commands or scope cold.
5. Resolve Mode and the LOOP file (`LOOP.md` beside the plan, per [references/loop-state.md](references/loop-state.md)):
   - **Existing LOOP** — resume. Trust the file's `Mode:` and the last round's `Next` over memory and over a new utterance. A new utterance naming a *different* mode → keep the file's mode for this run, say so, and note that a fresh LOOP is the way to change it.
   - **No LOOP yet** — resolve Mode from the invocation, create the file with that `Mode:`, start at IMPLEMENTING.

   Never rewrite prior rounds.

## Stage personas

Each stage runs in a fresh persona so no stage grades its own work (`principle-fresh-eyes-judge`).

**Start every persona without this conversation's history.** On Codex, always pass `fork_turns="none"`; leaving it out copies the whole conversation into the persona. The brief must stand alone, with the absolute paths, scope, and decisions the stage needs.

| State | Persona started | Skill it follows |
| --- | --- | --- |
| IMPLEMENTING | `implementer` (one) | `implement-dev` |
| TESTING | `tester` (one) | `test-dev` |
| REVIEWING | the mode's reviewer set, in parallel | `review-code` (executor section; the loop follows the caller section) |
| FIXING | `implementer` (a fresh one per finding, sequential) | `fix-dev` |

Every persona brief opens with `Read <home>/.agents/skills/dev-mode/worker.md before anything else.`, with `<home>` the expanded home directory. It carries the operator rules (no questions, reversible choices recorded, no commits) to a persona that cannot load `dev-mode`.

The brief names the skill the persona follows; `implementer` runs both `implement-dev` and `fix-dev` briefs, and freshness comes from a new instance per stage, not a separate agent type.

One thing the brief must carry, because leaving it to description matching gets it wrong: at REVIEWING, **the exact reviewer set** for this mode, and the plan's absolute path, which `review-code` hands to `spec-reviewer` as the spec. Never the IMPL report's path for `spec-reviewer`.

**One stage at a time.** A stage starts only when the LOOP file's current round holds the previous stage's line with its `Stage Status`. Check for that line before you start each persona. An `implementer` still running means no `tester`, and a `tester` still running means no reviewer, however independent the work looks: a tester or reviewer that starts early reads a diff that is not finished, and its `pass` says nothing about the final change. When you send a persona more work after it returned, wait for its new return and log that too. Only the reviewers inside one REVIEWING stage run in parallel.

**Wait without polling.** Every wake-up makes this session read its whole conversation again, so wake only for a result.

- **The host reports an agent's completion on its own** (Claude Code, Grok Build): do not check on the agent. Its completion resumes you.
- **Long builds and test suites belong to the stage's persona.** While a stage runs, do not run its checks yourself. When this session must run a long command, send the full log to a file and print only the exit status and the failures. If the host does not report its completion, check with the longest wait it allows.

With multiple Fix-classified findings in one round, start one fresh `implementer` with a `fix-dev` brief per finding, sequentially — each brief carrying its `Finding ID` and `Loop context` — and re-enter TESTING/REVIEWING once, after all of them.

**A finding that survives two fix rounds** (the same finding ID, or the same gate failing again after its fix) gets `principle-attack-the-premise` before a third brief: write down the premise both fixes shared, test it yourself, and append both to the round in the LOOP file. The third `fix-dev` brief carries the result; a refuted premise changes what the brief asks for. The check itself does not consume loop budget.

LOOP log lines stay skill names (`implement-dev: pass`); do not rename them to personas.

## State machine

```
PLANNED → IMPLEMENTING → TESTING → [REVIEWING] → READY_TO_COMMIT
   │            │            │          ├─ needs-decision → triage(loop) ─ Fix → FIXING
   │            │            │          │                       └─ Accept → AR 기록(evidenced) → re-evaluate
   │            │            │          └─ changes-required → FIXING
   │            │            └─ pass-with-suspected-defects → triage(loop) ─ Fix → FIXING
   │            │                                             └─ Accept → AR 기록(evidenced) → re-evaluate
   │            ├─ needs-design-decision → architect (read-only) → resume implementer
   │            ├─ blocked (direction conflict) → BLOCKED_DIRECTION → report / plan-dev
   │            └─ failed → same persona once → still failed → ESCALATED → report
   └─ FIXING → TESTING(reduced) → [REVIEWING]     (= one remediation round)
```

REVIEWING exists in `light` and `full` only; in `noreview`, TESTING `pass` goes straight to the termination check. Read `## Stage Status` — plus `## Findings`, `## Evidence`, `## Decision Needed`, `## Design Decision Needed` — and transition per the normative table.

**Spawn failure**: if a persona cannot start, run that stage in the current session against the same skill and brief, and append `in-session: {stage} — {spawn error}` to the round in the LOOP file. Never continue in place silently.

**`failed` retry**: start the **same persona** once more with the same brief plus a line naming what the first attempt tried and observed. Still `failed` → ESCALATED. Do not name a host model. `blocked`, `needs-confirmation`, and `needs-design-decision` are never retried this way.

**`needs-design-decision`**: start `architect` read-only with the fork brief, collect its short decision, resume `implementer` with it. Does not consume loop budget. Not `blocked`.

## Decisions the loop owns

The loop does not stop to ask (`principle-never-block-on-the-human`). Every reversible decision is the loop's, made with evidence and written to the LOOP file so a person can audit it afterward.

1. **Triage.** `review-code`'s blocking findings and `test-dev`'s suspected defects use the same **Fix / Accept** vocabulary and the same rules: the caller triage in [review-code](../review-code/SKILL.md#triage-blocking-findings-caller). Fix is the default. Accept needs a basis (`disproven`, `pre-existing`, or `out-of-scope`) and its evidence, recorded as an AR entry; `TEST-NNN` acceptances use `Original severity: TEST (suspected defect)`. A `[CRITICAL]` authn/authz, secrets, or data-loss finding that cannot be fixed inside the plan's direction is a dead end, not an Accept.
2. **READY_TO_COMMIT** is the terminal state, not a question. When every termination predicate holds, append `## Result` and report: the Mode that ran, an outcome summary, clickable links to the IMPL report and the LOOP file, open `[NORMAL]` / `[LOW]` findings, every AR the loop recorded with its basis, every `Recurring class` a `fix-dev` return named, and any stage that ran in-session. **`light` must name the two reviewers that ran**, so the reader knows what was not reviewed. Every report lists the spec ambiguities `spec-reviewer` raised, for the caller to carry to the user. **`noreview` must point at the IMPL report's `## TODO Fulfillment` and AC evidence**, because no reviewer read the change. The loop itself never commits; the caller decides that (the `dev-mode` Feature playbook runs `commit-code` next).

The loop stops before the predicate holds only for these, and each one is a report, not a question:

- **BLOCKED_DIRECTION** — the right move contradicts the plan's goal, approach, `## Spec`, `## Key decisions`, or `## Non-goals`. That is the user's call.
- **ESCALATED** — a dead end: budget exhausted, no progress across two rounds, `failed` twice, or an unfixable `[CRITICAL]` above.
- **Authority** — the next step is destructive or externally visible per the plan's `## Authority Boundaries` (deleting data, a push to a shared branch, a deploy, a message to someone outside the run).

Report the state, the reason, what was tried, and the LOOP file link, then stop.

## Prohibitions

The loop never commits, pushes, or opens a PR/MR; never weakens a test; never auto-fixes `[NORMAL]` / `[LOW]` findings; and never changes plan direction — goal, approach, `## Spec`, `## Key decisions`, `## Non-goals` — which requires `plan-dev` re-entry.

## Checkpointing

Disk is the source of truth: the LOOP file, the plan's TODO checkboxes, the IMPL report. Append the round's fields to the LOOP file after **every** stage return, before transitioning. A session can die at any point, and resume must work from those three artifacts alone.
