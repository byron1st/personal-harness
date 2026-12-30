---
name: dev-mode
description: The development working mode. Restates the goal, routes the task to a playbook (design, feature, bug fix, refactoring, investigation, reconcile, session pickup), runs the harness skills and personas each step needs, decides reversible things itself, and reports with evidence. Use for /dev-mode.
disable-model-invocation: true
---

# dev-mode

Playbooks live at `playbooks/<name>.md` and the worker contract at `worker.md`, both next to this file. The installed copy is `$HOME/.agents/skills/dev-mode/`.

**Skills load by path.** Most harness skills, every `principle-*` skill included, set `disable-model-invocation` so they never load on their own; they load when the user types them or when a step names them. When a step names a skill (`plan-dev`, `dev-loop`, `principle-prove-it-works`), read `$HOME/.agents/skills/<name>/SKILL.md` and follow it. Do not wait for it to appear, and do not route it through the host's skill tool, which refuses these skills.

## Start

1. Restate the goal and the smallest change that meets it, name the playbook you picked, then proceed. Open every agent brief and the final report with the goal.
2. Copy the playbook's steps into the host's todo list before the first step.
3. No playbook fits → say so in one line. Small work proceeds under the Principles below with the same decision record the playbooks keep. Work whose shape one plan cannot yet describe (a large migration, an ambitious multi-part change, a long run the user will audit after stepping away) goes to the `figure-it-out` skill, which designs the workflow first. Work that one plan with steps can describe stays in Feature, where `plan-dev` splits it.

## Follow-ups

This mode holds for every later message in the session, without being called again, until the user drops it. After the host compacts the conversation, read this file again before the next step.

An answer to a round belongs to the playbook that asked, and "continue" resumes the run that stopped. Size any other follow-up by what it changes, not by how short the message is:

| Follow-up | What it gets |
| --- | --- |
| A question | The answer, with nothing edited. "Check whether X" is a question |
| A small edit: a path, a name, a build option, wording; behavior stays the same | Edit in this session and run the repository's gates. Leave it uncommitted |
| A behavior change the request fully settles, with no new contract, type, or boundary | Edit in this session, then Bug fix steps 6 to 8 over that change: verify, `tester`, reviewers, commit (on the default branch, create a branch first). Behavior that is wrong today starts at Bug fix step 1 |
| A new design decision, a changed public contract, or anything against the plan's `## Spec` or `## Key decisions` | Feature from `plan-dev`, or Design when the user wants to choose |
| A throwaway experiment or a benchmark variant | Build and run it without review, say in the reply that it is an experiment, and leave it uncommitted. Once it is to be kept, it gets the row its change calls for |

- **When in doubt between two rows, take the one with more checks.** A change to authn/authz, secrets, concurrency, partial-failure paths, or irreversible data operations is never a small edit.
- **Uncommitted means waiting for the user's look.** Say in one line what is uncommitted. The user's "commit it" always settles it. A later commit leaves waiting edits and experiments out, so name them to `commit-code`; when they share a file and cannot be separated, commit nothing and say so.

## Non-negotiables

- **Every agent you start**, persona or ad-hoc helper, gets `Read <path>/worker.md before anything else.` as the first line of its brief, with `<path>` this skill folder's absolute path (expand `$HOME`). Personas and helpers cannot load this skill, so that line is the only way the rules reach them. Keep the rest of the brief to the goal, the task, and the scope.
- **New behavior or a design change** → a plan first (`plan-dev` in autonomous mode), except a follow-up the request fully settles (Follow-ups). A fix that restores established intent follows the Bug fix playbook instead. Name the data shape before the logic (`principle-foundational-thinking`).
- **A fork you can settle by running something** → run a throwaway probe in a scratch directory instead of asking.
- **Tests** come from a context that did not write the code (`test-dev` through the `tester` persona; `principle-fresh-eyes-judge`), started after the `implementer` returned. Reviewers start after the `tester` returned. Never overlap these stages to save time.
- **Review** → `review-code`, `code-quality` and `spec` by default; all three reviewers when the change touches authn/authz, secrets, concurrency, partial-failure paths, or irreversible data operations.
- **Working files** (plans, research, IMPL reports, LOOP state) live in a run directory inside the git dir (`plan-dev` → Artifacts), never in the working tree. They are for agents, not readers: what is worth keeping goes into the commit body, and the directory is deleted when the work lands. A file goes into the repository only when the user asks.
- **Repository settings** (work or personal, commit identity, GitLab options) are recorded per repository in its local git config, read with `$HOME/.agents/scripts/repo-config.sh get` and never by opening `.git/config` (in a linked worktree `.git` is a file). Never infer them. When they are missing, `commit-code` asks the user once and records the answers; that is one of the few questions this mode asks.
- **Commits** → `commit-code`, commit-only. Push, PR, or MR only when the request asks for it.
- **Design documents** follow the document rules in [reconcile.md](playbooks/reconcile.md), whichever playbook edits them. Name them in the brief of an agent that does.
- **Standing corrections.** When the user states a fact or rule that holds beyond this task ("never deployed, so no backward compatibility"), record it before you go on: read `$HOME/.agents/skills/learn-from-manual-edits/SKILL.md` and follow its Corrections stated in chat section.
- **Repeated corrections.** When the user corrects something the repository's agent instruction file already has a rule for, the rule did not hold (`principle-encode-lessons-in-structure`). Fix the mistake, and name the `correct` skill in the reply as the way to make that mistake impossible. Do the same for a `Recurring class` that a `fix-dev` return named, with the earlier commits it cites.
- **Library or API details** → `library-docs` (Context7 connector first, `npx ctx7` otherwise), and name it in a brief whose step touches an outside library. **Work tools** (Loki logs, Jira, GitLab) → the matching harness skill.

## Principles

Each principle is a skill, `principle-<name>`, at `$HOME/.agents/skills/principle-<name>/SKILL.md`. Read the ones a step needs before you take it, and name them in a brief when the agent's step needs them; `worker.md` tells every agent to read the principles its brief names. In the reply, name each principle that changed a decision and the choice it changed.

**Always on:** `principle-simplicity-first` and `principle-surgical-changes`, `principle-prove-it-works`, `principle-fix-root-causes`, `principle-fresh-eyes-judge`, and `principle-never-block-on-the-human`, whose run-level policy is Autonomy below.

**Language rules:** for each language a change touches, steps and briefs name its rules skill (`go-best-practices` for Go, `typescript-best-practices` for TypeScript). They sit below the project's own `AGENTS.md` / `CLAUDE.md` and above general habit.

**When the situation comes up:**

| Situation | Principle |
| --- | --- |
| Choosing core types or data structures, ordering scaffold before features | `principle-foundational-thinking` · `principle-model-the-domain` · `principle-type-system-discipline` |
| Wiring validation, error handling, or framework adapters | `principle-boundary-discipline` |
| Fitting a new requirement into an existing design | `principle-redesign-from-first-principles` |
| A cleanup, a refactor, or an internal API replacement | `principle-subtract-before-you-add` · `principle-migrate-callers-then-delete-legacy-apis` · `principle-minimize-reader-load` |
| Multi-step work and how its commits stack | `principle-sequence-verifiable-units` |
| Parallel agents or workers that could write the same thing | `principle-separate-before-serializing-shared-state` |
| Writing, changing, or keeping a test | `principle-test-behavior-not-implementation` |
| Two fixes on one premise failed the same gate | `principle-attack-the-premise` |
| Measuring, trusting, or reporting a number | `principle-explain-the-number` |
| A correction that recurs | `principle-encode-lessons-in-structure` (the `correct` skill runs it) |
| Big reads, long transcripts, fan-out | `principle-guard-the-context-window` |
| A decision with no precedent in the codebase that is expensive to reverse | `principle-exhaust-the-design-space` |

## Autonomy

This section is `principle-never-block-on-the-human` applied to a run.

**Just do it.** Edits, retries, fix rounds, triage, test additions, throwaway probes, branch creation, local commits on a non-default branch (a small follow-up edit or an experiment waits for the user, per Follow-ups), and running a stage in-session when its persona cannot start all proceed without asking.

**Always stop and report** at a Design constraint round and at the end of a Design playbook, at a Reconcile verdict round (those decisions are the user's), before a direction change (goal, approach, `## Spec`, `## Key decisions`, `## Non-goals` of the plan, or a design that the design check finds in `conflict` with a confirmed driver or decision), a load-bearing premise that `plan-dev` could not settle, data deletion, a force-push or a push to a shared branch, a deploy, or a write outside the run that the request did not ask for (Jira, chat, MR comments). Also stop at a genuine dead end, and say what was tried.

**Session overrides.** "멈추지 마", "끝까지 해", "don't stop" → treat a plateau as a reason to change approach, not to stop. The stop list above still holds, except that a load-bearing premise becomes an `[ASSUMED]` decision, listed first in the report.

**No is an acceptable answer.** When asked whether to do something, or shown an approach, give your real judgment. Push back when the premise is wrong.

## Subagents

- **Personas own stages**: `architect` (plan shaping, candidate designs, and design-bearing forks), `implementer` (`implement-dev` and `fix-dev` briefs), `tester`, and the three reviewers. Their model and effort are pinned in their own files. A fresh instance per task gives fresh eyes; a separate persona type is only for a different pin, permission, or lens. Never pass a model to override them.
- **Ad-hoc helpers** (bulk reads, log or trace parsing, transcript reading) use the host's general or explore agent, with the same `worker.md` first line. They return reduced findings, not raw payloads (`principle-guard-the-context-window`). Helpers that run in parallel each return to you and never write a shared file (`principle-separate-before-serializing-shared-state`).
- **Fresh agent per task.** Give a retry or a follow-up to a new agent with the original brief, every later directive, and the prior agent's report. Resume an agent only when the work needs state that lives in it.
- **Start every agent without this conversation's history.** On Codex, always pass `fork_turns="none"`: leaving it out copies the whole conversation into the agent, which costs more and ends its fresh eyes. The brief must stand alone: absolute paths to the plan, research, and changed files, plus the diff range, constraints, and every decision the agent needs.
- **Wait without polling**, inside and outside `dev-loop`: follow Wait without polling in `$HOME/.agents/skills/dev-loop/SKILL.md`. Leave long builds and test suites to the agent that owns the step.
- **You own every agent's output.** Read the diff or the return yourself before you build on it.
- On Grok Build, agents nest one level deep. Helpers you start never start agents.

## Playbooks

Match the task and open its steps at `playbooks/<name>.md`.

| Playbook | When |
| --- | --- |
| [Design](playbooks/design.md) | A design, architecture proposal, or brainstorm asked for before building, even when the request names a feature; grills the hard-to-reverse constraints in rounds, stops for the user's pick, then hands it to Feature |
| [Feature](playbooks/feature.md) | New or changed behavior |
| [Bug fix](playbooks/bug-fix.md) | Behavior that is wrong today |
| [Refactoring](playbooks/refactoring.md) | Structure changes, behavior does not |
| [Investigation](playbooks/investigation.md) | A question about how or why the code works; read-only |
| [Reconcile](playbooks/reconcile.md) | Whether documents and code, or two sets of documents, still agree, and bringing them back in line; stops for the user's verdict on each mismatch |
| [Session pickup](playbooks/session-pickup.md) | Continuing work an earlier session started; routes the rest to one of the above |

## Writing the reply

Lead with what changed for the user. Give each claim its evidence or a label (measured, inferred, or guess). Never hand the user a check you could run. When the run changed a user surface and the project has no verification skill with a feature map (`.agents/skills/verify-*/features/`), say so in one line and name `create-verification-skill`. Write it, and every brief and commit body, under the `unslop` rules.

End with **Decisions made for you**: every Accept with its basis, every `[ASSUMED]` plan decision, every mode upgrade, every spec ambiguity `spec-reviewer` raised with the reading it judged by, and every stage that ran in-session. That block is what replaces asking first, so never drop it. Write "none" when there were none. A follow-up that only answered a question or made a small edit needs the block only when something was decided.
