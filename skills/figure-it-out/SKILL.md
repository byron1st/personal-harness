---
name: figure-it-out
description: Design an auditable workflow when no dev-mode playbook fits, such as a large migration, an ambitious multi-part change, or a long run the user reviews after stepping away. Frames a falsifiable definition of done, picks the rigor per unit, runs each unit as a hypothesis through the harness skills, and keeps a decision trail. Use for /figure-it-out, "figure it out", or when dev-mode routes work whose shape one plan cannot yet describe.
disable-model-invocation: true
---

# Figure it out

When no playbook fits, design one. The first deliverable is the workflow itself: phases that scale rigor to the work, run each unit as an experiment, and leave a decision trail the user can audit after stepping away. Everything else in the harness still applies: personas, `plan-dev`, `dev-loop`, `review-code`, `commit-code`, the run directory, and `worker.md` as the first line of every brief.

## Start

Read the Principles and Autonomy sections of `$HOME/.agents/skills/dev-mode/SKILL.md` first; they govern every phase. The principles each phase leans on are named below; read each one's skill before that phase. Then put the phases below in the host's todo list.

Create the run directory the way `plan-dev` does (`$(git rev-parse --absolute-git-dir)/dev-mode/{stem}/`). This skill adds two files to it: `WORKFLOW.md` (the designed phase list) and `TRAIL.md` (the decision trail). Each unit that changes code gets its own `STEP-N/` there, planned by `plan-dev`.

## Phase A: Frame

Ground first, then commit to a run. Do not start until you can state, in `WORKFLOW.md`:

- **Done**, as a falsifiable predicate checked on the real artifact (`principle-prove-it-works`): a command, a query, a drive through the project's verification skill. "Looks right" is not a predicate.
- **Scope**, quantified: rough units and effort, and the blockers that grounding turned up.
- **Rigor**, biased high. Rigor is concrete gates, not effort: the `dev-loop` mode per unit (`full` for one-way doors, authn/authz, secrets, concurrency, partial-failure work, or irreversible data operations; `light` otherwise; `noreview` only for mechanical units with a machine check), an equivalence harness for anything that must not change behavior, and `architect` review for one-way-door design.

Post the framing and its tradeoffs to the user, then proceed without waiting (`principle-never-block-on-the-human`). Reversible work does not block on the human; the user course-corrects from the trail. Stop before running only for what the dev-mode stop list names (a direction the request did not set, data deletion, a deploy, a write outside the run).

## Phase B: Design the workflow

Break the work into units that each land and verify on their own (`principle-sequence-verifiable-units`). Order them riskiest unknown first. The verification harness and any scaffolding come before the features that need them (`principle-foundational-thinking`).

- **Build the check before the work.** Capture the baseline from the pre-change state, so each check reads "old value, new value".
- **One-way-door decisions** with no precedent in the codebase get two or three candidates first (`principle-exhaust-the-design-space`), then go to a fresh `architect` with the options and their consequences; record its call in `TRAIL.md`. Skip it for mechanical work whose shape is already concrete, and never ask twice about a settled design.
- **Fan out only across real seams** (`principle-separate-before-serializing-shared-state`). Units that touch disjoint files or modules run in parallel, each in its own worktree and branch, each with its own run directory. Units that share state run in sequence.
- **Write the phase list** into `WORKFLOW.md`: per unit, its hypothesis, its predicate, its rigor, and its dependencies. That list is what the user reviews.

Then execute it. Add each unit to the todo list between the Phase C and Phase D entries.

## Phase C: Run each unit as an experiment

State the hypothesis, make the smallest change that tests it, measure it against the predicate on the real artifact, and keep it only if it advanced. Verify each unit before starting the next; never batch the checks at the end.

- **A code-changing unit** runs as one `STEP-N`: `plan-dev` in autonomous mode, then `dev-loop` in the unit's mode, then your own check of the result as the Feature playbook's step 5 describes, then `commit-code`. A probe, a measurement, or a throwaway spike runs in a scratch directory outside the repository.
- **Inspect the artifact, never a self-report.** When something passes too easily, suspect the observation before the system.
- **Pair delegated work with a judge** (`principle-fresh-eyes-judge`). A worker that games the gate gets reset with a harder contract. A gate that is itself wrong gets fixed in its own unit, never routed around.
- **A verdict is VERIFIED, NOT VERIFIED, or INCONCLUSIVE.** Inconclusive is not a pass. A unit that refutes its hypothesis is reverted, and the negative result goes into the trail, not out of it. Two refuted units on one premise call for `principle-attack-the-premise` before a third, and a measured result needs `principle-explain-the-number`.

## Phase D: Keep the decision trail

Append a row to `TRAIL.md` as each unit lands, not at the end: the unit, its hypothesis, the verdict with its evidence, the decisions made without the user (Accepts with their basis, `[ASSUMED]` plan decisions, mode choices), and what was reverted. Write it under the `unslop` rules; the user reads it cold.

The trail lives in the run directory like every other working file. Each unit's commit body carries that unit's rows. When the user wants the trail kept, or the run is long enough that a PR or MR reviewer needs it, copy the run directory to `docs/agents/dev/{stem}/` as `plan-dev` describes, and say so in the reply.

## Phase E: Verify and hand back

Check the whole result against the Phase A predicate on the real product, not only the harness. When the run hit the same correction more than once, hand that mistake class to the `correct` skill instead of writing it into prose (`principle-encode-lessons-in-structure`).

Delete the run directory once the last unit lands and the trail is in the commit bodies (or copied, per Phase D). A stopped run keeps it, so `dev-mode`'s Session pickup playbook can resume from `WORKFLOW.md` and `TRAIL.md`.

**Reply:** the workflow you designed, the rigor per unit and why, the predicate and its verdict with evidence, the commits, what is still open, and **Decisions made for you**.
