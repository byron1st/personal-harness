---
name: plan-dev
description: Create an implementation plan and write it, with its research, to a run directory inside the git dir — interactively in plan mode, or autonomously when dev-mode routes here. Use when the user wants to plan before coding; single-step by default.
disable-model-invocation: true
---

# Plan Dev

Refine an implementation plan entirely inside plan mode, then write it to its run directory (see Artifacts) the moment plan mode ends.

The main session runs the interview and writes the plan; the read-only `architect` persona judges it. **The draft review always runs**: for any non-trivial work, start `architect` on the finished draft for a fit-and-over-planning pass, fold in what it finds, and only then present the plan for approval (or, in autonomous mode, persist it). When the work is also ambiguous, cross-cutting, or architecture-sensitive, start `architect` once more before drafting, for an architecture view plus the high-impact questions to put to the user. A persona cannot talk to the user, so every question it raises comes back through this session. Open every `architect` brief with `Read <home>/.agents/skills/dev-mode/worker.md before anything else.`, with `<home>` the expanded home directory. Skip both for trivial work, and say so when presenting the plan.

**Start `architect` without this conversation's history.** On Codex, always pass `fork_turns="none"`; leaving it out copies the whole conversation into it. The brief must stand alone: the request, the user's answers, the constraints, absolute paths to the relevant files, and the full draft text when the plan is not on disk yet.

**Design check.** When the repository has a design verification skill (`.agents/skills/verify-design-*/`), the draft review brief asks `architect` for that skill's design check on the draft. Trivial work that skips the draft review still gets the check: start `architect` for it alone. Fold its verdicts in before presenting or persisting:

- `invariant`: a `## Spec` row of kind `invariant` ([single-step-plan.md](references/single-step-plan.md) §5).
- `conflict`: a direction change. Ask the user whether to change the design or to supersede the decision; autonomous mode stops here too.
- `structure`: a question for the user, in the same batch as any other. When the user accepts the change, the plan gets a TODO that updates the skill's references in the same commit as the code. In autonomous mode with no answer, keep the design, leave the references alone, and record the candidate as an `[ASSUMED]` key decision so the final report lists it; `maintain-design-verification-skill` puts it to the user later.
- `note`: nothing enters the plan.

**Load-bearing premise.** The draft review returns the one premise that would throw away most of the plan if it were false. When its evidence holds, put the premise and the evidence under `## Key decisions`. When it is `unverified`, try to settle it from the code, the history, the docs, or a probe. If that fails, ask the user that one question, with your recommended answer, before you persist the plan. Autonomous mode asks and stops here too: the code is reversible, but building and reviewing the wrong thing is the most expensive mistake a run can make. Only when the request says not to stop ("멈추지 마", "don't stop") does it become an `[ASSUMED]` key decision, listed first in the final report.

## Plan-mode protocol

Everything up to approval is **read-only**: reads, searches, questions, the `architect` persona. No writes to the working tree or the run directory.

Present the finished plan and wait for the host's own approval flow — do not call a host-specific plan-exit tool.

The **first writes after approval** are the persistence step, in this order: research files → plan file(s). Only then does any other follow-up begin.

## Autonomous mode

Use this mode when an `dev-mode` playbook calls `plan-dev`, or when the user says to plan without waiting for approval ("알아서", "승인 없이", "don't wait for me"). It replaces the plan-mode protocol above and the interview in Process; everything else in this skill still holds.

- **Do not enter plan mode and do not wait for approval** (`principle-never-block-on-the-human`). Investigate, draft, run the cold hand-off check (Process step 5), persist, and hand the plan path back to the caller.
- **Settle questions without the user first.** Answer every question the code, history, docs, or a throwaway probe can answer. Ask the user only about product or preference calls no run can settle, in one batch, once. If the user is not there to answer, take the most reasonable reading and record it; an unverified load-bearing premise (above) is the one exception.
- **Record every assumption** as an `[ASSUMED]` line under `## Key decisions` with the evidence behind it, so a reader can overturn it later.
- **A `DESIGN.md` in the run directory is settled input.** The design the user picked there becomes `## Key decisions` without `[ASSUMED]`, the requirements the user confirmed become `## Spec` rows without `[ASSUMED]`, and the dropped candidates are the alternatives considered.
- **Spec** is settled from the request, the code, and `DESIGN.md` when there is one: each behavior the change delivers, each public contract it changes, and each property it must keep, as a `## Spec` row. A row inferred rather than read starts with `[ASSUMED]`.
- **Acceptance** is settled from the Spec and the code, for the rows a run can prove: each outcome as an observable state plus the evidence that proves it. When the project has a verification skill (`.agents/skills/verify-*/`) and an outcome is on a user surface its feature map covers, that outcome's evidence is a drive through the skill: name the feature file and the recipe steps in the Evidence column, so `implement-dev` drives it inside the loop instead of the check waiting for the end.
- **Mode**: single-step unless one plan cannot be landed and verified on its own; then multi-steps, and say why in one sentence.
- **Authority Boundaries default**: Discretion covers everything reversible inside the working tree. Must-ask covers only direction changes (goal, approach, `## Spec`, `## Key decisions`, `## Non-goals`) and destructive or externally visible operations (data deletion, a push to a shared branch, a deploy, a message to someone outside the run).

## Language

Plan and research **file content is always Korean**, whatever the conversation language. Frontmatter keys and section titles may be English; library names, commands, paths, and code stay English. Conversation follows the user's language.

## Artifacts

Every file a run produces lives in one **run directory** inside the git dir, never in the working tree. These files are how agents with no shared memory hand work to each other and how a dead session resumes. They are not documentation, so they are never committed and they go away when the work lands.

- **Run directory**: `$(git rev-parse --absolute-git-dir)/dev-mode/{timestamp}_{Jira}_{title}/` — `{timestamp}` is local `YYYYMMDDHHMMSS`, `{Jira}` and `{title}` follow [single-step-plan.md](references/single-step-plan.md) §1. Each worktree has its own git dir, so runs in different worktrees never mix. Outside a git repository, use `${TMPDIR:-/tmp}/dev-mode/{stem}/`.
- **Pass absolute paths** into every brief: a persona cannot resolve the git dir for you.

| File | Path in the run directory | Written by | Format |
| --- | --- | --- | --- |
| Plan | `PLAN.md` | `plan-dev` | [single-step-plan.md](references/single-step-plan.md) |
| Sub-plans (multi-steps) | `STEP-{N}/PLAN.md`, beside a main `PLAN.md` | `plan-dev` | [multi-steps-plan.md](references/multi-steps-plan.md) |
| Research | `research/{topic}.md` | `plan-dev` | [research-file.md](references/research-file.md) |
| Implementation report | `IMPL.md` (or `STEP-{N}/IMPL.md`) | `implement-dev`, `fix-dev` | implement-dev [report-file.md](../implement-dev/references/report-file.md) |
| Loop state | `LOOP.md` (or `STEP-{N}/LOOP.md`) | `dev-loop` | dev-loop [loop-state.md](../dev-loop/references/loop-state.md) |
| Verification evidence | `evidence/` | the project's verification skill, driven by the caller | that skill's Evidence section |
| Designed workflow and decision trail | `WORKFLOW.md`, `TRAIL.md` | `figure-it-out` | [figure-it-out](../figure-it-out/SKILL.md) |
| Design constraint rounds, candidates, and the user's pick | `DESIGN.md` | the `dev-mode` Design playbook | [design.md](../dev-mode/playbooks/design.md) |
| Mismatches and the user's verdicts | `RECONCILE.md` | the `dev-mode` Reconcile playbook | [reconcile.md](../dev-mode/playbooks/reconcile.md) |

**Lifetime.** The caller that commits the work (the `dev-mode` playbooks) moves what is worth keeping into the commit message, then deletes the run directory. A stopped or failed run keeps its directory so it can resume or be diagnosed. **Copy a run directory into the repository** (`docs/agents/dev/{stem}/`) only when the user asks, or when the work must move to another machine or person.

## Granularity — the plan is direction, not a build script

The executor is an `implement-dev` session with **no memory of this planning session**. That cuts both ways, and getting the altitude wrong in either direction is the main way a plan fails.

- **Coarse — leave to the implementer**: line-level edits, code sketches, helper signatures, pre-enumerated edge cases, library quirks. These are cheaper and more correct to settle against running code than to guess at in plan mode. Over-specifying them also makes the plan too long for a human to actually review, and degrades how reliably an executor follows any *single* instruction.
- **Sharp — specify precisely**: the goal, the spec, the chosen approach and why, module boundaries, non-goals, and for multi-steps the contract between steps. Name the data shape and core types before the TODOs (`principle-foundational-thinking`, `principle-model-the-domain`, `principle-type-system-discipline`), and where validation and error translation sit (`principle-boundary-discipline`). A new requirement in an existing design is planned as a redesign of the part it touches (`principle-redesign-from-first-principles`); subtraction TODOs come before construction (`principle-subtract-before-you-add`); a replaced internal API migrates every caller and deletes the old one inside the plan (`principle-migrate-callers-then-delete-legacy-apis`). The implementer cannot recover any of this from environment feedback; if it is wrong or missing, the result is a direction error the executor cannot self-correct.

Generic verification commands (lint / test / build) never go in the plan — `implement-dev` rediscovers them from `Makefile` / `AGENTS.md` / `README.md`, where they cannot drift. The `## Acceptance Contract` records only work-specific outcomes.

Investigate deeply, but put the findings in **research files** in the run directory. Research holds the depth; the plan holds the direction distilled from it. Research lives and dies with its run: there is no repository-wide research store to consult or keep in sync.

## Modes

- **single-step** (default) — one plan file. Features, refactors, bug fixes, small-to-medium work.
- **multi-steps** (explicit opt-in only) — a main plan plus `STEP-N/PLAN.md` sub-plans, each a complete single-step plan run on its own, ordered so each step ends green and the sequence proves itself (`principle-sequence-verifiable-units`). Triggered by an explicit ask: "여러 단계로 나눠서", "multi-step plan", "단계별로", "증분 개발". Typical for new projects and large initiatives.

If the signal is ambiguous, ask once; otherwise proceed single-step. State the decided mode in one sentence.

## Process

Interview the user toward a plan the way any careful collaborator would. Six things about it are specific to this harness:

1. **When a SPEC.md is the input** (typically from `spec-creator`), mine it before planning: its `## Open Questions` and inline `[ASSUMED]` markers are unresolved decisions someone deliberately deferred to this moment. Surface them grouped by how much they block — cannot plan without an answer / can plan around but the plan may change / proceed on the stated assumption. Its numbered `FR-N` requirements are also the natural decomposition units for a multi-steps breakdown.
2. **Read what the repository already documents** (`AGENTS.md`, `README.md`, `docs/`) before investigating from scratch. Where the plan adds, upgrades, or leans on an outside library, look its docs up through `library-docs` (`$HOME/.agents/skills/library-docs/SKILL.md`) and record the library ID and version in the research file. Skip research files entirely for an empty or scaffold-only repository.
3. **Settle the spec, then acceptance, before designing how.** First agree with the user on `## Spec`: what the change must do as seen from outside, every public contract it changes, and what must stay as it is ([single-step-plan.md](references/single-step-plan.md) §5). Then, for the Spec rows a run can prove, agree on: the **observable completion state** a reviewer can check without asking the author; the **work-specific evidence** for it (generic gates stay out); and the **acceptable risk** — what is deliberately not verified, named now rather than discovered later. This becomes the `## Acceptance Contract`, each row naming the Spec rows it proves, and approving the plan approves the spec and those criteria along with the approach. When the project has a verification skill (`.agents/skills/verify-*/`) and an outcome is on a user surface its feature map covers, that outcome's evidence is a drive through the skill: name the feature file and the recipe steps in the Evidence column, so `implement-dev` drives it inside the loop instead of the check waiting for the end. Scale it to the work — one confirmation question for a trivial task.
4. **Draft everything in memory**, research included. Nothing is written until after approval.
5. **Check the cold hand-off before presenting.** Given only this plan and its linked research, can the executor recover the direction without re-deriving it, and pick the right research for each TODO? Given only the plan and its `## Acceptance Contract`, could an independent evaluator decide pass/fail? Given only the plan's `## Spec` and a diff, could a reviewer say which rows the diff meets and spot behaviour no row asks for? While any answer is "no", strengthen the research links, thicken `## Non-goals` / `## Key decisions`, or sharpen the spec or the contract — do not present it for approval. Once it passes, run the `architect` draft review (above) and fold its findings in before presenting.
6. **Persist in order** once approval lands: create the run directory, write research files first, then the plan file(s). For multi-steps, verify each main-plan link resolves to a sub-plan you actually wrote.

Then report the run directory's absolute path and continue with whatever the user asks next.
