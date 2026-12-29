# personal-harness

A harness of Agent Skills, persona agents, and install scripts for one user on four platforms: Codex for work, Claude Code (main) with Grok Build (secondary) for personal projects, and OpenCode V2. Skills are shared by all four (`skills/<name>/` → `~/.agents/skills`). There are no global instructions: every rule lives in a skill that loads when its work comes up (automatically, by name from a step, or by the user). Agents have one variant per platform and move in this direction:

- Claude ↔ Codex (both ways)
- Claude → OpenCode V2 (one way)
- Claude → Grok Build (one way; pure Grok paths only, never Grok's compat scanners)

`agents/AGENTS.md` (Keeping the variants in step) says what changes between platform variants of an agent.

## Development

`/dev-mode` is the front door. It restates the goal, routes the task to a playbook (Design, Feature, Bug fix, Refactoring, Investigation, Reconcile, Session pickup) under `skills/dev-mode/playbooks/`, and runs the skills below as the steps need them. Reversible work proceeds without asking: triage, fix rounds, retries, in-session fallbacks, and local commits on a non-default branch. It stops only for a direction change, an unverified premise that most of the plan rests on, a destructive or externally visible action, or a dead end, and every decision it made for the user is listed in its final reply. It holds for the whole session: a follow-up is sized by what it changes, from a plain answer to a new plan, and small edits and experiments stay uncommitted until the user has looked. The two flows below are what the Feature playbook runs, and they still work when called directly.

Every agent a skill starts, persona or helper, gets `Read <home>/.agents/skills/dev-mode/worker.md before anything else.` as the first line of its brief. Personas cannot load `dev-mode`, so that line is how the operator rules (no questions, reversible choices recorded, no commits) reach them.

**Working files stay out of the repository.** Plans, research, IMPL reports, and LOOP state live in a run directory inside the git dir (`$(git rev-parse --absolute-git-dir)/dev-mode/{stem}/`). They are how context-isolated agents hand work to each other and how a dead session resumes, not documentation. What is worth keeping goes into the commit body, and the run directory is deleted once the work lands. A stopped run keeps its directory so it can resume; a run is copied into `docs/agents/dev/` only when the user asks.

### Loop Engineering

```
plan-dev → dev-loop( implement-dev → test-dev → [review-code] → (fix-dev → test-dev → [review-code])* ) → commit-code
```

A loop drives one approved single-step plan (its `Spec`, `Acceptance Contract`, and `Authority Boundaries` are required at preflight) through the cycle until every termination predicate holds, then stops at READY_TO_COMMIT with a report. State is checkpointed append-only to `LOOP.md` in the plan's run directory (one shared format across all platform variants). The loop triages findings itself — Fix by default, Accept only with a `disproven`, `pre-existing`, or `out-of-scope` basis recorded as an AR entry — and never commits; the caller does (`dev-mode` runs `commit-code`).

**One skill, three modes.** Pass `light` (default), `full`, or `noreview`. Mode is frozen in the LOOP file at preflight; the loop does not switch mid-run.

| Mode | Review | Use for |
| --- | --- | --- |
| `light` (default) | `code-quality` + `spec` (the two T2 reviewers, in parallel) | Everyday work: the code is sound to live with and does what the plan asked |
| `full` | `light` plus `security-reliability` (T1) | Genuinely serious or large work, or anything touching security-/reliability-sensitive paths |
| `noreview` | none | Cheapest path; no reviewer reads the change |

`light` deliberately omits the T1 reviewer, whose misses are unrecoverable. A change touching authn/authz, secrets, concurrency, partial-failure paths, or irreversible data operations belongs in `full`.

**No mode is triage-free.** All three triage `test-dev`'s suspected defects with the same **Fix / Accept** rules as review findings, and every Accept is an evidenced AR entry. Dropping review drops the reviewers, not the triage. The loop upgrades itself to `full` at preflight when the work touches authn/authz, secrets, concurrency, partial-failure paths, or irreversible data operations.

**`noreview` has no reviewer reading the change**, so the IMPL report is the only record of what the implementer did. The loop's report points at its `## TODO Fulfillment` and AC evidence, and `dev-mode` re-runs the AC evidence itself before committing, because instruction drift is what review would otherwise catch.

### Manual Development

```
plan-dev → implement-dev → (fix-dev loop on issues) → test-dev → review-code → (fix-dev loop on issues) → commit-code
```

Each skill can be used standalone; typically the output of the previous skill (plan / implementation report / review findings) becomes the input for the next.

## Harness

### Skills

Each skill under `skills/<name>/` is shared across hosts. See each skill's `SKILL.md` for the full contract. Install lives in `~/.agents/skills`; Claude uses per-skill symlinks from `~/.claude/skills`. **Invocation.** A skill the user types by name or a harness step names sets `disable-model-invocation: true` (Claude Code, Grok Build) plus `agents/openai.yaml` with `policy.allow_implicit_invocation: false` (Codex), so it never loads on its own and its description stays out of every session's context. Steps read such a skill at `$HOME/.agents/skills/<name>/SKILL.md`. Only the skills the user reaches with plain words keep automatic loading: `commit-code`, `learn-from-manual-edits`, `spec-creator`, `setup-initial-repo`, `chat-summary`, `loki-log-search`, `cnc-view-authoring`, `cnc-view-reconstruction`, and `library-docs`, which any session may need the moment a question touches an outside library. The installer stops when the two switches disagree. Every skill also keeps these invariants: frontmatter holds only `name`, `description`, and that one switch; the body is in English and names no host tool (`Agent`, `Task`, `AskUserQuestion`, `ExitPlanMode`, `subagent_type`, and the like); a question to the user is written as "ask the user".

**Core Development Process:**

| Skill | Description | Execution | Artifacts |
| --- | --- | --- | --- |
| `dev-mode` | Router: restates the goal, picks a playbook (Design, Feature, Bug fix, Refactoring, Investigation, Reconcile, Session pickup), runs the skills each step needs, decides reversible things itself, and lists every decision it made for the user | Main session | Whatever the playbook produces · `worker.md` for every agent brief |
| `plan-dev` | Drafts an implementation plan via Plan-mode interview, or autonomously (no approval wait, assumptions recorded as `[ASSUMED]`) when `dev-mode` calls it; writes the `Spec` first, then locks `Acceptance Contract` / `Authority Boundaries`; splits into multi-step when needed | Main session (delegates to `architect` when the work is ambiguous, cross-cutting, or architecture-sensitive, and always for the draft review of a non-trivial plan, before approval) | `PLAN.md` · `research/` in the run directory |
| `implement-dev` | Executes the approved plan and collects per-AC evidence; returns `blocked` on direction conflicts; returns `needs-design-decision` on `(design-bearing)` TODOs | Loop starts `implementer`; standalone runs in-place | Code + `IMPL.md` in the run directory |
| `fix-dev` | Fixes one reviewed defect at a time (root cause → fix → verify); checks the file's history for earlier fixes of the same kind and returns `Recurring class` when it finds one; never commits | Loop or playbook starts a fresh `implementer` per finding; standalone runs in-place | `## Fix` entries appended to the IMPL report |
| `test-dev` | Fills unit/e2e gaps over a git scope (default: diff vs `main`); never modifies production code; no mutation testing | Loop starts `tester`; standalone runs in-place | Test code (no file artifact) |
| `review-code` | Caller starts reviewer personas in parallel (all three by default, or a caller-named subset; `spec-reviewer` only when a plan with `## Spec` is found) and aggregates code findings and spec findings separately; reviewers report everything with a `Confidence` tag and **this skill filters**; the caller triages HIGH/CRITICAL itself (Fix by default; Accept only with an evidenced basis), accepted items recorded as AR and waived in later reviews | Loop or standalone is the caller | Findings, `Accepted Review Exceptions` |
| `dev-loop` | Thin controller repeating implement→test→[review]→fix until termination predicates hold, each stage starting only after the previous one's return is in `LOOP.md`; stops at READY_TO_COMMIT. Modes: `light` (default, code quality and spec), `full` (adds security and reliability), `noreview` (no review). No mode runs mutation. Starts each stage's persona. Triages findings itself; never commits | Main session | `LOOP.md` in the run directory (append-only) |
| `commit-code` | Creates a commit; runs a read-only documentation-drift check afterward. Opens a PR (`gh`, personal) or MR (`glab`, work) only when the prompt asks (`request-merge` is a routing alias). Dirty tree + PR request: commit first | Main session | Commit · (optional) PR/MR |

**Workflow and upkeep:**

| Skill | Description | Wired into | Artifacts |
| --- | --- | --- | --- |
| `figure-it-out` | Designs an auditable workflow when no playbook fits: a falsifiable definition of done, rigor per unit (`dev-loop` mode, equivalence harness, `architect` for one-way doors), each unit run as a hypothesis, and a decision trail | `dev-mode` routes work whose shape one plan cannot describe | `WORKFLOW.md` · `TRAIL.md` in the run directory |
| `create-verification-skill` | Generates a project-local `verify-<app>` skill (launch, doctor, drive, evidence, cleanup, feature map) and proves it end to end once | `dev-mode` Prove it works, Feature step 5, Bug fix repro and verify · named by `setup-initial-repo` | `.agents/skills/verify-<app>/` + `.claude/skills` and `.grok/skills` links |
| `create-design-verification-skill` | Generates a system-level `verify-design-<system>` skill: reconstructs the runtime C&C view with `cnc-view-reconstruction`, derives the context view, drafts drivers and decisions from code evidence, and confirms them with the user in grill rounds; only confirmed items are an oracle. Member repositories get a pointer skill and may carry their own drivers | `plan-dev` and the Design playbook hand designs to `architect` with the skill named; its verdicts become `invariant` Spec rows, direction stops, or structure changes for the user | `.agents/skills/verify-design-<system>/` (`DRIVERS.md`, `DECISIONS.md`, `context.md`, `runtime.cnc`, `inventory.json`) + links |
| `maintain-design-verification-skill` | Keeps the design oracle honest: re-sweeps the connector boundary and compares it with the accepted inventory by `(class, identifier)`, checks the evidence behind confirmed items, and puts every candidate and unconfirmed item to the user; no script or lint decides | Periodic; the Feature playbook updates the references when the user accepts a `structure` verdict | Commit per repository (or none) |
| `maintain-verification-skill` | Keeps the verify skill and its feature map honest: source wave of read-only helpers per feature, one live pass over every feature, at most one commit of proven corrections | Periodic; the Feature playbook updates a feature file when a change alters its surface | Commit (or none) |
| `go-best-practices` · `typescript-best-practices` | Language rules: Go (layering, context first, external test packages, sentinel errors with one origin), TypeScript (discriminated unions, branded types, no `as`, exhaustiveness, schema-derived types) | Named by `implement-dev`, `fix-dev`, `test-dev`, the code quality reviewer, and `dev-mode` for each language a change touches; below the project's own rules | None |
| `library-docs` | Looks up an outside library's docs at the project's pinned version: the session's Context7 connector first, `npx ctx7` otherwise (`references/ctx7-cli.md`, regenerated by `scripts/setup-ctx7.sh`), the official docs or module-cache source when neither works | Automatic loading · `worker.md` · `dev-mode` briefs · `plan-dev` research · `implement-dev` · Design grounding | Library ID and version in research files or returns |
| `unslop` | Cuts AI tells from English and Korean prose | `/unslop` · `commit-code` bodies and PR/MR descriptions · `dev-mode` replies and briefs · `figure-it-out` trail · `reflect` lists | None |
| `correct` | Makes a repeated mistake class impossible: architecture, then types, then a lint whose error names the fix, then a test, docs last; proves each check fails on a real past mistake | `dev-mode` on a repeated correction · `learn-from-manual-edits` on a repeated convention · `figure-it-out` Phase E · `reflect` Backlog | Commits · `## Enforced Rules` table in the instruction file |
| `mutation-test` | Runs mutation testing over a git scope and adds tests until efficacy reaches 80%, test code only. The only place mutation runs: no loop mode, playbook, or persona runs it | User-invoked only (`/mutation-test`); hidden from the model and named by no step | Test code |
| `setup-harness` | Shows the persona pins and moves a whole tier (T1 or T2) on one platform to a new model and effort through `scripts/tier.sh`, then reinstalls that platform | User-invoked only (`/setup-harness`); hidden from the model | Persona files in the harness checkout (left uncommitted) |
| `reflect` | Mines the session (and its run directory) for durable learnings, routes each to a harness skill, agent, or the verify skill, and edits the harness source after approval | User-invoked; finds the checkout through `~/.agents/harness-source` | Commit on a `reflect/<date>` branch in the harness repo |

**Principles:** one skill per principle, read by name. `dev-mode`'s Principles section routes each situation to its principle, and `worker.md` tells every agent to read the ones its brief names.

| Principle | Applies when |
| --- | --- |
| `principle-simplicity-first` | Every change: minimum code, smallest diff, one place per decision |
| `principle-surgical-changes` | Editing existing code: touch only what the request needs |
| `principle-prove-it-works` | Before declaring done: verify on the real artifact |
| `principle-fix-root-causes` | Debugging: fix where the system first went wrong |
| `principle-fresh-eyes-judge` | Any check: the judge is a context that did not write the code |
| `principle-never-block-on-the-human` | Reversible work: decide, proceed, record |
| `principle-foundational-thinking` | Choosing types and data shapes, scaffold before features |
| `principle-model-the-domain` | Branch-heavy or stateful logic: encode the domain in a structure |
| `principle-type-system-discipline` | Typed code: reject impossible states at compile time |
| `principle-boundary-discipline` | Validation and errors: concentrate at system boundaries |
| `principle-redesign-from-first-principles` | New requirement in an existing design: redesign the touched part |
| `principle-subtract-before-you-add` | Additions and refactors: remove first, then build |
| `principle-migrate-callers-then-delete-legacy-apis` | Replacing an internal API: move every caller, delete the old one |
| `principle-minimize-reader-load` | Hard-to-trace code: cut layers and mutable state |
| `principle-sequence-verifiable-units` | Multi-step work: units that each end green |
| `principle-separate-before-serializing-shared-state` | Parallel writers: separate first, lock only if needed |
| `principle-test-behavior-not-implementation` | Tests: assert what callers observe |
| `principle-attack-the-premise` | Two fixes on one premise failed: test the premise |
| `principle-explain-the-number` | Measured numbers: find the limiter, rule out other causes |
| `principle-encode-lessons-in-structure` | Recurring corrections: encode as structure, not prose |
| `principle-guard-the-context-window` | Big reads and fan-out: summaries in the main thread |
| `principle-exhaust-the-design-space` | A decision with no precedent that is expensive to reverse: compare two or three candidates first |

### Custom Agents

Persona sub-agent definitions under `agents/<platform>/`. Formats differ by platform (Claude / Grok / OpenCode: `.md`, Codex: `.toml`). `dev-loop` starts them; standalone stage skills run in-place. Direct user invocation is not the norm.

Every agent pins its own `model` and `effort`, except on OpenCode, where the [tier plugin](#opencode-tier-plugin) does — see [Model Tier](#model-tier). `inherit` appears nowhere in this harness by design.

| Agent | Persona · Scope | Dispatched by | Access |
| --- | --- | --- | --- |
| `architect` | Software architect with three jobs chosen by the brief: shape or review a plan (direction, boundaries, contracts, risks, question list with defaults), propose one candidate design under a named lens, or decide a design-bearing fork in a few lines, never code | `plan-dev` (draft review on every non-trivial plan; shaping when the work is ambiguous) · Design playbook (one per candidate) · `dev-loop` on `needs-design-decision` | Read-only |
| `implementer` | Minimal-code Worker for an approved plan (`implement-dev`) or one reviewed defect (`fix-dev`, `needs-confirmation` when the fix needs its own plan); does not relitigate scope | `dev-loop` (IMPLEMENTING, FIXING) · Bug fix playbook | Write |
| `tester` | Test-hardening Worker — unit/e2e gaps; test code only, records suspected defects as `TEST-NNN` findings | `dev-loop` (TESTING) | Write |
| `security-reliability-reviewer` | Security and reliability axis, in two passes: attacker (authn/authz, secrets, injection, crypto misuse, TOCTOU) then failure (error handling, lifecycle, concurrency, timeouts, partial failure, operational safety). Runs only in `full` | `review-code` (parallel) | Read-only |
| `code-quality-reviewer` | Code quality axis: project standards, readability, structure and module boundaries, abstractions, types, performance shapes, environment assumptions, dead code | `review-code` (parallel) | Read-only |
| `spec-reviewer` | Spec axis: the diff against the plan's `## Spec`, `## Non-goals`, and `## Key decisions`; missing, unrequested, or wrong, each finding quoting its plan line. Never reads the IMPL report | `review-code` (parallel) | Read-only |

The three reviewers share an identical `## Reporting contract` section in their bodies (bug bar, priority + confidence scales, per-finding block, specificity rules). It lives there rather than in `review-code`'s dispatch prompt so it is cached once per reviewer instead of re-sent to every reviewer each round; keep it there.

### Hooks

The harness ships no hooks. Every skill that needs the repository settings runs `repo-config.sh get` itself, and formatting runs in the verification step of the skill that changed the code. The installers delete hooks that earlier versions installed (`RETIRED_HOOKS` in `scripts/install-shared.sh`) and keep any other hook in the same config file.

### OpenCode Tier Plugin

`opencode/plugins/harness-tiers/` is an OpenCode V2 plugin that `apply-to-opencode.sh` installs with the personas in `agents/opencode/`. When a session starts a persona, it sets the persona's model and effort from `tiers.json`: the persona's tier, on the same provider as the session. A provider, model, or effort OpenCode does not have fails the call instead of falling back. After changing the plugin or `tiers.json`, run `node scripts/verify-opencode-tiers.mjs`, which checks every row and every persona's tools in a real OpenCode against a mock provider.

### Runtime Scripts

`scripts/runtime/*.sh` is installed to `~/.agents/scripts/` by every `apply-to-*.sh` (the repo's top-level `scripts/` holds the installers and `setup-ctx7.sh` and is never copied). The source is platform-neutral — it reads `Makefile`, `package.json`, and git, nothing else. Skills call these instead of re-deriving the same facts with an LLM on every cold executor:

| Script | Consumers | Returns |
| --- | --- | --- |
| `detect-commands.sh` | `implement-dev` · `test-dev` · `fix-dev` · `mutation-test` | lint/format/test/build/mutation/e2e commands from `Makefile` targets and `package.json` scripts, as JSON. `null` for anything only named in prose — the caller reads that itself |
| `resolve-scope.sh` | `test-dev` · `review-code` | diff range, changed-file absolute paths, and languages involved, as JSON |
| `repo-config.sh` | `commit-code` · `setup-initial-repo` · `plan-dev` · `correct` · `verify-design-*` pointers · `create-design-verification-skill` · `maintain-design-verification-skill` | `get`: this repository's recorded settings as JSON (never inferred); `set`: records the repo type, commit identity, and GitLab options in the local git config; `set-design-owner`: records the local checkout of the system's design-oracle owner |

Consumers call them by literal `$HOME/.agents/scripts/…`. `${CLAUDE_SKILL_DIR}` is unavailable here because the scripts live outside any skill folder; `$HOME` stays literal and the shell expands it at run time. Claude's installer appends the script Bash allows to `~/.claude/settings.json` `permissions.allow` without replacing the array.

## Model Tier

Every agent's model and effort is pinned in its own frontmatter. `inherit` is not used anywhere: it is not a tier, it is whatever the session happened to hold, and it would silently demote `security-reliability-reviewer` to T2 the moment a loop runs in a session on a weaker model.

The tier of a role is a property of the work, not of the model generation. Each agent body carries a one-line `Tier:` rationale so the reasoning survives when the model names change.

| Tier | Definition | Roles |
| --- | --- | --- |
| **S orchestration** | The session that plans, triages findings, and verifies; judgment across a long run, so a strong model, set below T1 in model or effort to keep a long run affordable | `/plan-dev` · `/dev-mode` · `/dev-loop` sessions (chosen when the session starts, not pinned in a file) |
| **T1 judgment** | Irreversible decisions that cannot be machine-verified | `architect` · `security-reliability-reviewer` |
| **T2 execution** | Specified work whose result is machine-checkable | `implementer` · `tester` · `code-quality-reviewer` · `spec-reviewer` |
| **T3 mechanical** | Transformation and aggregation with no real judgement | *(unused — see below)* |

Every persona in a tier runs the same model and effort on a given platform. **The persona files are the source of truth for the pins.** The README's "Models at a glance" table is the one copy, kept for reading; update it (both READMEs) whenever a tier moves. `/setup-harness` (user-invoked only) shows them and moves a whole tier on one platform to a new model and effort, then reinstalls that platform.

**T3 is empty on purpose.** The smallest models' short context and missing model-level effort make them a poor fit for this harness, whose T2 work is mostly repo-slice reasoning — the thing the smallest tier is worst at. `gpt-6-luna`'s long-context cliff (MRCR 41.3%) puts it out for the same reason, for agent roles and for the `dev-loop` controller session alike. Genuinely mechanical work goes to the shell (Runtime Scripts above), not to a smaller model.

### Agent placement

Why each role sits in its tier, each platform's pin format, and how variants stay in step live in [`agents/AGENTS.md`](agents/AGENTS.md) — it loads automatically when working with files under `agents/`, so it is not resident in every session. Read it before adding an agent or syncing agent definitions to another platform; change pins with `/setup-harness`, not by hand.

### Session operating rules

A skill's `model:` frontmatter applies **only to the current turn** and reverts to the session model at the next prompt. `plan-dev` is a multi-turn interview and `dev-mode` runs planning and the loop in one session, so neither can be pinned that way. The invocation boundary is therefore the **session** boundary:

| Session | Claude | Codex | Grok Build | Why |
| --- | --- | --- | --- | --- |
| **S: `plan-dev`, `dev-mode`, and every `dev-loop` run** | **Opus / high** | **`gpt-6.2-sol` / high** | **`grok-4.7[fast=false]` / high** | The session writes the plan (`dev-mode` runs `plan-dev` in its own session), triages findings, and verifies. `architect` on the T1 pin reviews the plan and takes the hardest calls, so the session sits below T1 to keep a long run affordable |

The session model decides no agent's tier: every persona, in every loop mode, runs on the pin in its own file.

**This part is a habit, not a file.** It takes effect when you start the session, and nothing in the repo enforces it.

### Operating switch — leave it unset

`CLAUDE_CODE_SUBAGENT_MODEL` overrides **both** frontmatter and per-invocation arguments, so setting it neutralises every tier pin in this table at once. The installer deliberately writes no `env` block for it; unset is the correct state. Use it only as a deliberate, temporary A/B lever, and unset it afterwards. (The value `inherit` counts as unset.)

**Codex's `[agents] default_subagent_model` / `default_subagent_reasoning_effort` are fallbacks only** — they apply when neither the spawn call nor the role file sets a value, so they do not destroy role pins. Safer than Claude's env override.

**Grok Build has no env-wide subagent model override like Claude's.** Agent frontmatter `model` + `effort` is the pin; `[subagents.models]` is optional and this harness does not use it as a second source of truth. Grok Build can fall back to a compatible model without an error when the plan does not include the pinned model, which matters most for a non-Grok pin such as a Claude model on T1. `SubagentStart` is non-blocking, so no hook can refuse a spawn on the wrong model.

## Repository Settings

Each repository records its own settings in its **local git config**, so no environment variables are needed. `scripts/runtime/repo-config.sh` is the only reader and writer.

| Key | Purpose |
| --- | --- |
| `harness.repoType` | `work` or `personal`. Never inferred from the remote or history |
| `user.name` / `user.email` | Commit identity for this repository |
| `harness.gitlabUsername` | Work only: `--assignee` when `commit-code` opens an MR |
| `harness.gitlabReviewers` | Work only: comma-separated `--reviewer` list (may be empty) |
| `harness.designOwnerPath` | Optional: local checkout of the repository that owns this system's `verify-design-<system>` skill, read by a member repository's pointer skill |

When a repository has no settings, or the directory is not a git repository, the agent asks the user instead of guessing: `commit-code` asks once before the first commit and records the answers, and `setup-initial-repo` records them when it creates a repository. Worktrees share the repository's config. Work repositories also reject pushes whose commit messages lack a Jira key on the server side, so a misclassified repository cannot land unticketed commits.
