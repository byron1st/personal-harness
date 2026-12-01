# My personal harness

**English** | [한국어](README.ko.md)

A harness of Agent Skills, global instructions, and install scripts for personal use.

Work usage burns quota in **Cursor → Claude → Codex** order (cheapest-approval-friction pool first; rationale in [docs/cost-effective/ANALYSIS_AND_PROPOSAL.md](docs/cost-effective/ANALYSIS_AND_PROPOSAL.md) §9.8). Personal projects use **Grok Build** (SuperGrok subscription quota).

## Usage

The everyday flow is **`/hwi-mode` + a goal and a done check**.

```
/hwi-mode the csv export drops its last row. repro first, then fix. done means the 60k-row fixture exports every row.
```

`hwi-mode` restates the goal, picks a playbook (Feature, Bug fix, Refactoring, Investigation, Session pickup), and runs the skills below as the steps need them. It decides reversible things itself — triage, fix rounds, retries, local commits on a non-default branch — and stops only for a direction change, a destructive or externally visible action, or a dead end. Its final reply ends with **Decisions made for you**, the record that replaces asking first. Push, PR, and MR happen only when the request asks.

The Feature playbook runs this chain, which still works when called directly:

```
plan-dev (autonomous) → dev-loop → commit-code
```

1. **`plan-dev`**: Drafts a plan and locks `Acceptance Contract` and `Authority Boundaries`. Called by `hwi-mode` it does not wait for approval and records assumptions as `[ASSUMED]` key decisions; called directly it interviews you in plan mode. Its files (PLAN, research) go to a run directory inside the git dir, not the working tree.
2. **Run the loop**: `dev-loop` takes the plan. Mode is `light` (default), `full`, or `noreview`, frozen at preflight; the loop upgrades itself to `full` for security- or reliability-sensitive work.

| Mode | Review | mutation | Use for |
| --- | --- | --- | --- |
| `light` (default) | maintainability + senior-generalist | no | Everyday work that wants a review without four axes |
| `full` | all four axes | yes | Serious or large work, or security-/reliability-sensitive paths |
| `noreview` | none | no | Cheapest path; no reviewer reads the change |

See [Development](#development) for the full cycle, gates, and resume rules.

### Session model / effort (chosen when you start the session)

A skill frontmatter `model:` applies **only to that turn**, and `hwi-mode` and `plan-dev` run across many turns, so set the session to the model and effort below **when you start it**. Subagent models (implementer, reviewers, and so on) are pinned on the role files and the session model does not override them — see [Model Tier](#model-tier).

| Invocation | Claude | Codex | Cursor | Grok Build |
| --- | --- | --- | --- | --- |
| `hwi-mode` | **Opus** | **Sol / high** | **Grok 4.7 / high** | **Grok 4.7 / high** |
| `plan-dev` (direct) | **Opus** | **Sol / xhigh** | **Grok 4.7** (effort xhigh) | **Grok 4.7 / xhigh** |
| `dev-loop` (direct) | **Opus** | **Sol / high** | **Grok 4.7 / high** | **Grok 4.7 / high** |

- The loop session is no longer the cheap tier: it triages findings and records Accepts itself, which is T1 judgment. Persona roles stay on their file pins either way.
- `noreview` has no reviewer reading the change; the loop's report points at the IMPL report's `## TODO Fulfillment` and AC evidence, and `hwi-mode` re-runs that evidence before committing.
- This session rule is not enforced by a file — it is a habit of how you open a session.

## Layout

```
personal-harness/
├── skills/           # shared Agent Skills (one folder per skill; installed to ~/.agents/skills)
├── agents/           # persona subagent definitions (claude/*.md · codex/*.toml · cursor/*.md · grok/*.md)
├── hooks/            # per-platform hooks (claude: settings.json + *.sh · codex/cursor/grok: hooks.json + *.sh)
├── instructions/     # source for the global AGENTS.md instructions
├── scripts/          # install and sync scripts (apply-to.sh · apply-to-{claude,codex,cursor,grok}.sh · apply-to-all.sh · setup-ctx7.sh) + runtime/: platform-neutral runtime scripts installed to ~/.agents/scripts/
└── docs/             # harness docs (sync-harness/: SYNC_TO_* conversion rules · loop-engineering/: loop-engineering plans and research · cost-effective/: model-tiering cost analysis)
```

Hook behavior is under [Harness > Hooks](#hooks). Hooks require `rg`/`fd`, so install [ripgrep](https://github.com/BurntSushi/ripgrep) and [fd](https://github.com/sharkdp/fd) (see Prerequisites).

Product skills are shared (`skills/<name>/` → `~/.agents/skills`). Agents and hooks still migrate as **Claude ↔ Codex** (bidirectional) + **Claude → Cursor** (one-way) + **Claude → Grok Build** (one-way, pure path). Grok Build does not use Claude-compat paths. Cursor's agent/hook source is always the Claude variant; a change that starts in Cursor or Grok still lands in the Claude variant first, then is pushed down. There is no sync skill — the agent reads the relevant checklist and applies it directly. Conversion rules live in [SYNC_TO_CODEX.md](docs/sync-harness/SYNC_TO_CODEX.md), [SYNC_TO_CLAUDE.md](docs/sync-harness/SYNC_TO_CLAUDE.md), [SYNC_TO_CURSOR.md](docs/sync-harness/SYNC_TO_CURSOR.md), and [SYNC_TO_GROK.md](docs/sync-harness/SYNC_TO_GROK.md).

## Prerequisites

These CLI tools must be on PATH for this harness's skills, hooks, and install scripts to work. Some tools are not required on every platform; check the scope column.

| Tool | Scope | Role | Install |
| --- | --- | --- | --- |
| `jq` | all (Claude/Codex shell hook + `apply-to-claude.sh`) | parse hook input, merge `settings.json`, LogQL URL-encode for `loki-log-search` | `brew install jq` |
| `git` | all shell hooks and `commit-code` | classify session context, verify git identity, post-commit docs-drift check | `brew install git` |
| `make` | all `auto-format` hook | run the project's Makefile `fmt`/`format` target | macOS: Xcode Command Line Tools, Linux: `build-essential` |
| `rg` (ripgrep) | all `enforce-rg` hook + AGENTS.md | force `rg` instead of recursive `grep` | `brew install ripgrep` |
| `fd` | all `enforce-fd` hook + AGENTS.md | force `fd` instead of `find` for file/path search | `brew install fd` |
| `ctx7` | AGENTS.md context7 rule + `scripts/setup-ctx7.sh` | fetch official library/framework docs | `npm install -g ctx7` then `ctx7 login` (or set `CONTEXT7_API_KEY`) |
| `codegraph` | AGENTS.md CodeGraph rule + `setup-initial-repo` | code-intelligence index; `setup-initial-repo` runs `codegraph init` on new repos | `npx @colbymchenry/codegraph` |
| `gh` | `commit-code` (personal PR path), `setup-initial-repo` (personal remote create) | create/update GitHub PRs, auto-create personal private repos | `brew install gh` then `gh auth login` |
| `glab` | `commit-code` (work MR path) | create/update GitLab MRs | `brew install glab` then `glab auth login` |
| `gcx` | `loki-log-search` | Grafana Loki log lookup via `gcx api` passthrough | install a `gcx` distribution, then configure context with `gcx config current-context` |
| Cursor 2.4+ | entire Cursor variant | subagent `model`/`readonly` frontmatter, Agent Skills, `hooks.json` (including `subagentStart`) | update the Cursor app |
| `grok` (Grok Build 0.2+) | entire Grok variant | `~/.grok/{agents,skills,hooks,scripts,rules}`; SuperGrok subscription recommended | [install Grok Build CLI](https://x.ai/cli) then `grok login` |

Notes:
- `rg`/`fd` are required: as the layout section's `hooks` item already says, hooks enforce their use.
- `gh` and `glab` are only called on personal and work repos respectively, so you can omit the tool for a repo type you never use.
- Project templates (`skills/*/setup-initial-repo/references/{go-makefile.md,golangci-yml.md,swift-makefile.md,ts-nextjs-packagejson.md}`) pull along `go`, `golangci-lint`, `mockery`, `gremlins`, `swag`, `swiftlint`, `swiftformat`, `eslint`, `vitest`, `playwright`, `stryker`, and so on when `setup-initial-repo` references them. Those are build tools of the generated project, not prerequisites of this harness.

### One-time required setup (Cursor · Grok Build)

These are UI/config-file steps the install scripts cannot take for you. Recheck them on a new machine, a reinstall, or a settings reset.

#### Cursor — turn off `~/.claude` / `~/.codex` compat paths

Besides `~/.cursor/`, Cursor also **reads agents and skills from `~/.claude/` and `~/.codex/` at user scope.** `~/.cursor/` wins, but the compat-path read is a **Cursor setting (UI)**, so the install script cannot guarantee it stays off. If it comes back, **there is no error.** A Claude variant that gets adopted silently ignores `tools:` and `effort:`, so all four reviewers gain write access and model pins can drift. If it does come back, `model-pin-guard.sh` catches it on the first T1 dispatch.

**Do this:** In Cursor settings, **turn off** Claude / Codex compat (or “read from `~/.claude` / `~/.codex`”). The UI label varies by Cursor version; look under Agents / Skills settings for the compat-path option and switch it off.

#### Grok Build — turn off `[compat.claude]` · `[compat.cursor]`

Grok Build can read Claude/Cursor paths via `[compat.*]` by default. This harness uses **pure `~/.grok/{agents,skills,hooks,scripts,rules}` only**. With compat on, `~/.claude/agents` and the rest mix in and frontmatter silently drifts.

Paste the following into `~/.grok/config.toml`, or if the blocks already exist set every value to `false`.

```toml
# ~/.grok/config.toml — pure Grok variant (the install script does not set this)
[compat.claude]
skills = false
rules = false
agents = false
mcps = false
hooks = false
sessions = false

[compat.cursor]
skills = false
rules = false
agents = false
mcps = false
hooks = false
sessions = false
```

### Repository settings

There are no environment variables. Each repository records its type (`work` / `personal`), commit identity, and for work its GitLab username and default reviewers in its local git config through `~/.agents/scripts/repo-config.sh`. When they are missing the agent asks once and records the answers; it never infers the type. See [AGENTS.md → Repository Settings](AGENTS.md#repository-settings) for the keys.

## Development

`/hwi-mode` is the front door: it routes to a playbook under `skills/hwi-mode/playbooks/` and runs the flows below as its steps. Every agent a skill starts gets `Read <home>/.agents/skills/hwi-mode/worker.md before anything else.` as the first line of its brief, which carries the operator rules (no questions, reversible choices recorded, no commits) to personas that cannot load `hwi-mode`.

**Working files stay out of the repository.** Plans, research, IMPL reports, and LOOP state live in a run directory inside the git dir (`$(git rev-parse --absolute-git-dir)/hwi/{stem}/`). They are how context-isolated agents hand work to each other and how a dead session resumes, not documentation. What is worth keeping goes into the commit body, and the run directory is deleted once the work lands. A stopped run keeps its directory so it can resume; a run is copied into `docs/agents/dev/` only when the user asks.

Under it, the development flow can run in two modes: **Loop Engineering**, which hands the implementation cycle to the `dev-loop` orchestrator, and **Manual Development**, which calls each skill stage by stage. Both share the same skill set ([Harness > Skills](#skills)) and the same artifact formats (plans / reports / review findings), so you can switch mid-flow.

### Loop Engineering

```
plan-dev → dev-loop( implement-dev → test-dev → [review-code] → (fix-dev → test-dev → [review-code])* ) → commit-code
```

**One skill, three modes.** Pass `light` (default), `full`, or `noreview`. Frozen at preflight; do not switch mid-run.

| Mode | Review | mutation | Use for |
| --- | --- | --- | --- |
| `light` (default) | `maintainability` + `senior-generalist` (2 axes) | no | Everyday work that wants a review without four axes |
| `full` | all four axes | yes | Genuinely serious or large feature work, or anything touching security-/reliability-sensitive paths |
| `noreview` | none | no | Cheapest path; no reviewer reads the change |

The two axes `light` drops (`security` and `reliability`) are the ones whose misses are unrecoverable. A change that touches authn/authz, secrets, concurrency, or partial-failure paths belongs in `full`, not `light`.

**No mode is triage-free.** All three triage TESTING's suspected defects with the same **Fix/Accept** rules as review findings. Dropping review drops the four reviewers, not the triage.

1. **Plan**: `plan-dev` locks per-TODO completion conditions and evidence (`Acceptance Contract`) together with authority boundaries and loop budget (`Authority Boundaries`), and writes PLAN and research files to the run directory. Under `hwi-mode` it runs autonomously; called directly it interviews you and waits for approval. **The `plan-dev` session model differs by platform** — Claude Opus · Codex Sol/xhigh · Cursor Grok 4.7 xhigh · Grok Build Grok 4.7 xhigh ([Model Tier](#model-tier)).
2. **Run the loop**: Call `dev-loop` with the approved plan path and a mode from the table above (default `light`). It then repeats autonomously until the termination predicates hold (TODOs done ∧ AC evidence met ∧ verification green ∧ blocking findings 0). Multi-step plans are invoked per sub-plan (`-STEP-N`). **The loop-run session is also per-platform** — Claude Opus · Codex Sol/high · Cursor Grok 4.7 high · Grok Build Grok 4.7 high, because the controller now triages. T1 agents stay T1 via role pins.
3. **Triage is the loop's.** Each blocking finding is checked against the code, then classified Fix (the default) or Accept with a basis — `disproven`, `pre-existing`, or `out-of-scope` — recorded in `AGENTS.md`'s `Accepted Review Exceptions` and waived from the next review. A `[CRITICAL]` authn/authz, secrets, or data-loss finding is never accepted as out of scope. The loop stops only on a direction conflict, a dead end (budget, no progress, repeated failure), or a destructive or externally visible step; re-enter `plan-dev` when the direction is wrong.
4. **Commit**: The loop ends at READY_TO_COMMIT with a report and never commits. `hwi-mode` re-runs the AC evidence and calls `commit-code` commit-only; called directly, you call it (name a PR/MR in that invocation if you want one — `request-merge` is a routing alias). **Under `noreview` no reviewer has read the change**, so the IMPL report's `## TODO Fulfillment` and AC evidence are the only record of what the implementer did.
5. **Interrupt and resume**: If the loop dies mid-run, state remains in `LOOP.md` in the run directory (LOOP format is shared; `Mode:` is frozen in frontmatter). Calling `dev-loop` on the same plan continues from the last round in that mode.

### Manual Development

Call each skill stage by stage without `dev-loop`. Each skill can be used standalone; typically the previous skill's artifact (plan / implementation result / review comments) becomes the next skill's input.

```
plan-dev → implement-dev → (fix-dev loop on issues) → test-dev → review-code → (fix-dev loop on issues) → commit-code
```

1. Draft and approve a plan with `plan-dev`.
2. Pass the approved plan path to `implement-dev`.
3. Strengthen tests for the change scope with `test-dev`.
4. Review with `review-code`; fix each defect with `fix-dev` and re-verify the needed scope.
5. Commit with `commit-code`. Name a PR/MR in that invocation if you want one (`request-merge` is a routing alias).

HIGH/CRITICAL review triage (Fix/Accept, done by the caller) and recording `Accepted Review Exceptions` work the same on a standalone `review-code` call. Which stages to skip or repeat is the user's call.

## Harness

### Skills

Each skill lives once under `skills/<name>/` and installs to `~/.agents/skills`. Claude uses per-skill symlinks from `~/.claude/skills`. See each skill's `SKILL.md` for the full contract. **Invocation follows pstack's rule:** a skill the user types by name or a harness step names sets `disable-model-invocation: true` (Claude Code, Grok Build) plus `agents/openai.yaml` with `policy.allow_implicit_invocation: false` (Codex), so it never loads on its own and its description stays out of every session's context. Steps read such a skill at `$HOME/.agents/skills/<name>/SKILL.md`. Only the skills the user reaches with plain words keep automatic loading: `commit-code`, `learn-from-manual-edits`, `spec-creator`, `setup-initial-repo`, `chat-summary`, `loki-log-search`. The installer stops when the two switches disagree.

**Core Development Process:**

| Skill | Description | Execution | Artifacts |
| --- | --- | --- | --- |
| `hwi-mode` | Router: restates the goal, picks a playbook (Feature, Bug fix, Refactoring, Investigation, Session pickup), runs the skills each step needs, decides reversible things itself, and lists every decision it made for the user. Ships `worker.md`, the first line of every agent brief | Main session | Whatever the playbook produces |
| `plan-dev` | Drafts an implementation plan via built-in Plan-mode interview, or autonomously when `hwi-mode` calls it. Locks `Acceptance Contract` / `Authority Boundaries` in the completion-conditions round; splits into multi-step (main + sub-plans) when needed | Main session (conditionally delegates to `architect`) | `PLAN.md` · `research/` (run directory) |
| `implement-dev` | Implements the approved plan and collects per-AC evidence. Returns `blocked` on direction conflicts. Returns `needs-design-decision` on `(design-bearing)` TODOs | Loop starts `implementer`; standalone runs in-place | Code + IMPL report (`## TODO Fulfillment` axis) |
| `fix-dev` | Root-causes, fixes, and verifies one reviewed/verified defect at a time. Does not commit | Loop or playbook starts a fresh `implementer` per finding; standalone runs in-place | Appends `## Fix` entries to the IMPL report |
| `test-dev` | Fills unit/e2e gaps and removes mutation LIVED survivors over a git scope (default: diff vs `main`). Production code is unchanged. The caller may put mutation out of scope | Loop starts `tester`; standalone runs in-place | Test code (no file artifact) |
| `review-code` | Caller starts reviewer personas in parallel (4 axes by default; the caller may name a subset) and aggregates findings. Reviewers report everything with a `Confidence` tag; **this skill's aggregation step filters**. The caller triages HIGH/CRITICAL itself (Fix by default; Accept only with an evidenced basis); Accept is recorded as AR and waived in later reviews | Loop or standalone is the caller | Findings report, `Accepted Review Exceptions` |
| `dev-loop` | Autonomously repeats implement → test → [review] → fix on an approved plan (AC · AB required) until termination predicates hold; stops at READY_TO_COMMIT. Modes: `light` (default, 2 axes, no mutation), `full` (4 axes + mutation), `noreview` (no review, no mutation). Starts each stage's persona. Triages findings itself; never commits | Main session | LOOP file (append-only) |
| `commit-code` | Creates a commit from modified files, then a read-only docs-drift check. Opens a PR/MR (`gh` personal / `glab` work) only when the prompt asks (`request-merge` is a routing alias). Dirty tree + PR request: commit first | Main session | Commit · (optional) PR/MR |

**Misc:**

| Skill | Description | Artifacts |
| --- | --- | --- |
| `spec-creator` | Stepwise interview to capture requirements for a new project | Korean SPEC.md |
| `setup-initial-repo` | Bootstrap a new repo from SPEC.md — instruction files, build scripts, .gitignore, git identity, remote origin | Initial repo scaffold |
| `learn-from-manual-edits` | Infers general preferences from the user's manual edits on top of agent-written code and records them as conventions | CLAUDE.md/AGENTS.md convention sections |
| `chat-summary` | Turns a conversation into a self-contained Obsidian note using the vault's existing category/tag vocabulary (YAML frontmatter + body) | Obsidian note (.md) |
| `loki-log-search` | Queries Grafana Loki logs via `gcx api` | None (chat report) |

**Workflow and upkeep:**

| Skill | Description | Wired into | Artifacts |
| --- | --- | --- | --- |
| `figure-it-out` | Designs an auditable workflow when no playbook fits: a falsifiable definition of done, rigor per unit (`dev-loop` mode, equivalence harness, `architect` for one-way doors), each unit run as a hypothesis, and a decision trail | `hwi-mode` routes work whose shape one plan cannot describe | `WORKFLOW.md` · `TRAIL.md` in the run directory |
| `create-verification-skill` | Generates a project-local `verify-<app>` skill (launch, doctor, drive, evidence, cleanup, feature map) and proves it end to end once | `hwi-mode` Prove it works, Feature step 5, Bug fix repro and verify · named by `setup-initial-repo` | `.agents/skills/verify-<app>/` + `.claude/skills` and `.grok/skills` links |
| `maintain-verification-skill` | Keeps the verify skill and its feature map honest: source wave of read-only helpers per feature, one live pass over every feature, at most one commit of proven corrections | Periodic; the Feature playbook updates a feature file when a change alters its surface | Commit (or none) |
| `unslop` | Cuts AI tells from English and Korean prose | `commit-code` bodies and PR/MR descriptions · `hwi-mode` replies and briefs · `figure-it-out` trail · `reflect` lists | None |
| `correct` | Makes a repeated mistake class impossible: architecture, then types, then a lint whose error names the fix, then a test, docs last; proves each check fails on a real past mistake | `hwi-mode` on a repeated correction · `learn-from-manual-edits` on a repeated convention · `figure-it-out` Phase E · `reflect` Backlog | Commits · `## Enforced Rules` table in the instruction file |
| `reflect` | Mines the session (and its run directory) for durable learnings, routes each to a harness skill, agent, or the verify skill, and edits the harness source after approval | User-invoked; finds the checkout through `~/.agents/harness-source` | Commit on a `reflect/<date>` branch in the harness repo |

**Principles:** one skill per principle, read by name. `hwi-mode`'s Principles section routes each situation to its principle, `worker.md` tells every agent to read the ones its brief names, and the global instructions keep a summary of the first two. Simplicity First absorbs pstack's laziness protocol.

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

### Custom Agents

Persona subagent definitions under `agents/<platform>/`. Format is Markdown (YAML frontmatter) for Claude, Cursor, and Grok, and TOML for Codex. Direct user invocation is not the norm; `dev-loop` starts them.

Each agent pins its model in its own frontmatter (or Codex TOML) — Claude uses `model` · `effort`, Codex uses `model` · `model_reasoning_effort` (plus read-only `sandbox_mode`), Cursor folds effort into a single `model` string. Placement and rationale: [Model Tier](#model-tier). `inherit` appears nowhere in this harness.

| Agent | Persona · scope | Dispatched by | Access |
| --- | --- | --- | --- |
| `architect` | Software architect with two jobs chosen by the brief: shape or review a plan (direction, boundaries, contracts, risks, question list with defaults), or decide a design-bearing fork in a few lines, never code | `plan-dev` (conditional) · `dev-loop` on `needs-design-decision` | Read-only |
| `implementer` | Minimal-code implementation Worker; does not relitigate scope | `dev-loop` (IMPLEMENTING) | Write |
| `tester` | Test-hardening Worker — unit/e2e gaps, LIVED mutants. Test code only; suspected defects are reported as `TEST-NNN` findings | `dev-loop` (TESTING) | Write |
| `security-reviewer` | Security axis — authn/authz, secrets, injection, crypto misuse, TOCTOU | `review-code` (parallel) | Read-only |
| `reliability-reviewer` | Reliability axis — error handling, resource lifecycle, concurrency, timeouts, partial failure | `review-code` (parallel) | Read-only |
| `maintainability-reviewer` | Maintainability axis — style consistency, abstraction fit, naming, module boundaries, dead code | `review-code` (parallel) | Read-only |
| `senior-generalist-reviewer` | Remaining ISO 25010 axes — performance, compatibility, interaction capability / UX, functional suitability, operational safety, flexibility | `review-code` (parallel) | Read-only |

The four reviewers share an identical `## Reporting contract` section in their bodies (bug bar, priority and confidence scales, per-finding block, specificity rules). It lives there rather than in `review-code`'s dispatch prompt so it is cached: static text that used to be sent 4× per round is cached once in each reviewer's system prompt. Do not move it back.

### Hooks

Hook definitions and scripts under `hooks/<platform>/`. Common shell hooks (`hooks/<platform>/hooks/*.sh`):

| Hook | When | Role |
| --- | --- | --- |
| `session-context.sh` | Session start | Injects the repository's recorded settings (`repo-config.sh get`), or tells the agent to ask the user when none are recorded |
| `enforce-rg.sh` | Before Bash | Forces `rg` instead of recursive `grep` for code search |
| `enforce-fd.sh` | Before Bash | Forces `fd` instead of `find` for file/path search |
| `auto-format.sh` | After file edits | Runs the project's Makefile `fmt`/`format` target |
| `model-pin-guard.sh` | Just before a subagent spawn | **Cursor only.** If the resolved model is not the frontmatter pin, refuse T1 and log T2 |

Platform-specific config: Claude Code uses the `hooks` block in `hooks/claude/settings.json`; Codex, Cursor, and Grok each use `hooks.json` (schemas differ — Cursor's is a flat array, see [SYNC_TO_CURSOR.md](docs/sync-harness/SYNC_TO_CURSOR.md); Grok installs as `~/.grok/hooks/harness.json` and merges `~/.grok/hooks/*.json`). Hooks are guardrails that enforce policy; they take no part in `dev-loop` stage transitions, retries, or completion decisions. `model-pin-guard.sh` is the first hook here that can block, and it stays inside that invariant: it refuses a spawn on the wrong model, it does not decide a stage transition.

### Runtime Scripts

`scripts/runtime/*.sh` is installed to `~/.agents/scripts/` by every `apply-to-*.sh` (distinct from the repo's top-level `scripts/`, which is installer-only and never copied to home). The source is platform-neutral — it reads `Makefile`, `package.json`, and git, nothing else. Skills used to re-derive these facts with an LLM on every cold executor; that work now lives in the shell.

| Script | Consumers | Returns |
| --- | --- | --- |
| `detect-commands.sh` | `implement-dev` · `test-dev` · `fix-dev` | lint/format/test/build/mutation/e2e commands from `Makefile` targets and `package.json` scripts, as JSON. `null` for anything only named in prose — the caller reads that itself |
| `resolve-scope.sh` | `test-dev` · `review-code` | diff range, changed-file absolute paths, and languages involved, as one JSON blob |
| `repo-config.sh` | session hooks · `commit-code` · `setup-initial-repo` · `plan-dev` | `get`: this repository's recorded settings as JSON (never inferred); `set`: records the repo type, commit identity, and GitLab options in the local git config |

Consumers call them by literal `$HOME/.agents/scripts/…`. `${CLAUDE_SKILL_DIR}` is unavailable here because the scripts live outside any skill folder; `$HOME` stays literal and the shell expands it at run time. Claude's installer appends the script Bash allows to `~/.claude/settings.json` `permissions.allow` without replacing the array. `hooks/claude/settings.json` has no `permissions` key.

## Model Tier

Every agent pins its model and effort in its own frontmatter (or Codex TOML). `inherit` is not used: it is not a tier, it is whatever the session happened to hold, and it would silently demote `security-reviewer` and `reliability-reviewer` to T2 the moment a loop runs in a Sonnet session, without a single line of those files changing.

The tier of a role is a property of the **work**, not of the model generation. Each agent body therefore carries a one-line `Tier:` rationale so the reasoning survives when the model names change.

| Tier | Definition | Claude | Codex | Cursor | Grok Build |
| --- | --- | --- | --- | --- | --- |
| **T1 judgment** | Irreversible decisions that cannot be machine-verified | `opus` | `gpt-6.1-sol` | `grok-4.7` | `grok-4.7` |
| **T2 execution** | Specified work whose result is machine-checkable | `sonnet`, except the two write-heavy roles (`opus` / `medium`) | Sol (effort distinguishes T1 vs T2) | `grok-4.7` (effort distinguishes T1 vs T2) | `grok-4.7` (effort distinguishes T1 vs T2) |
| **T3 mechanical** | Transformation and aggregation with no real judgement | *(unused — see below)* | *(unused)* | *(unused)* | *(unused)* |

**T3 is empty on purpose.** Haiku's 200K context, 4096-token minimum cache prefix, and lack of model-level effort make it a poor fit for this harness, whose T2 work is mostly repo-slice reasoning — the thing the smallest tier is worst at. Luna's long-context cliff (MRCR 41.3%) puts it out for the same reason — no Codex agent role uses it, and the `dev-loop` controller session does not either (it holds the LOOP, the plan, and stage returns; Luna dropped the loop early and misread subagent results). **Cursor and Grok Build use `grok-4.7` only.** `grok-4.5` is unused — it has no meaningful price advantage over 4.7. Composer 2.5 is unused. Tiers are effort, not model. Genuinely mechanical work goes to the shell (Runtime Scripts above). Billing is SuperGrok **subscription quota**.

### Agent placement

Claude uses the two fields `model` and `effort`. **Codex** uses TOML `model` + `model_reasoning_effort` (plus read-only `sandbox_mode`). **Cursor has neither `effort` nor `tools`** — effort is folded into the model string, and read-only is a single `readonly` boolean. **Grok Build** uses `model` + `effort` + `permission_mode` (plan = no edits, read-only shell allowed).

| Agent | Claude | Codex | Cursor | Grok Build | Rationale |
| --- | --- | --- | --- | --- | --- |
| `architect` | `opus` / `high` | Sol / high | `grok-4.7[effort=high]` | `grok-4.7` / high (plan) | Architecture judgement and design-bearing forks. **Grok: the main session spawns it for forks** (depth 1) |
| `security-reviewer` | `opus` / `medium` | Sol / medium | `grok-4.7[effort=high]` | `grok-4.7` / high (plan) | Highest miss cost |
| `reliability-reviewer` | `opus` / `medium` | Sol / medium | `grok-4.7[effort=high]` | `grok-4.7` / high (plan) | Counterfactual simulation |
| `implementer` | **`opus` / `medium`** | **Sol / medium** | `grok-4.7[effort=medium]` | `grok-4.7` / **medium** | Long context; T1 model + T2 effort |
| `tester` | `sonnet` / `medium` | Sol / medium | `grok-4.7[effort=medium]` | `grok-4.7` / medium | Machine-checkable goal; quality gate alongside `light`'s two T2 reviewers |
| `maintainability-reviewer` | `sonnet` / `medium` | Sol / medium | `grok-4.7[effort=medium]` | `grok-4.7` / medium (plan) | Pattern matching |
| `senior-generalist-reviewer` | `sonnet` / `medium` | Sol / medium | `grok-4.7[effort=medium]` | `grok-4.7` / medium (plan) | Catch-all |

**Effort: do not buy the top of the ladder.** Even raising default effort to `max` is only a few points across tiers, so `xhigh` is reserved for irreversible decisions. Every T2 row sits at `medium` on every platform.

**Fixes run on `implementer` too.** Writing a fix has the same input shape as writing a change (brief · report · surrounding code), and cheaper models gave the price advantage back in extra turns. So Codex uses Sol, Cursor uses Grok 4.7, Claude uses Opus. Cursor and Grok Build `tester` is also 4.7 medium — default loop mode is `light`, so tester sits next to the two T2 reviewers, and Composer often ignored instructions. `maintainability-reviewer` and `senior-generalist-reviewer` are 4.7 medium too — `grok-4.5` has no price advantage.

**Claude's write role runs a T1 model at T2 effort.** `implementer` is `opus` / `medium`, not `sonnet` — re-running this harness, Sonnet spent extra turns on the same work and gave back (or more than) the 1.67× price gap, rereading the plan and repo slice on every one of those turns. The tier is still T2; effort is what expresses that. The rest of T2 (`tester` · `maintainability-reviewer` · `senior-generalist-reviewer`) stays on `sonnet` because output is bounded and re-verified. Codex does not split T2 by model: every T2 role runs Sol / `medium`, so effort alone distinguishes T1 from T2 there.

**Codex-only.** Do not use `model_reasoning_effort = "ultra"` — automatic task delegation collides with this harness's dispatch. Do not use Luna on any agent role or on the `dev-loop` controller session — its long-context cliff hits reviewers, `tester`, and the accumulating LOOP + stage returns. The shared default loop mode is **`light`**.

**Grok Build-only.** The catalog in use is `grok-4.7` only (SuperGrok subscription quota). `grok-4.5` is unused. 4.7 effort is `low|medium|high|xhigh`. Subagent depth is 1, so design-bearing work has the loop start `architect` on `needs-design-decision`. Default loop mode is **`light`**. Turn off `[compat.claude]` and `[compat.cursor]`.

**Cursor's effort values are not Claude's.** Grok 4.7 is `low/medium/high/xhigh` (default `high`). T1 reviewers use `high` — one step below reserved `xhigh`, the same shape as Claude/Codex T1 reviewers. Cursor T2 matches Grok Build: every role `grok-4.7`, T2 is `[effort=medium]`. Composer 2.5 and `grok-4.5` are unused.

`implementer` keeps a T1 **model** on Cursor. The agentic gap between the two models lands exactly on this work, and a 200K window does not fit a role that loads plan + research + conventions + code together — so effort was dropped instead of the model.

**The Cursor table rows and `hooks/cursor/hooks/model-pin-guard.sh` are one fact in two files.** Change a Cursor row and change the guard's `case` statement with it. If they diverge, the guard starts rejecting healthy dispatches. Codex has no equivalent guard — the role file is the pin's source of authority.

### Session operating rules

A skill frontmatter `model:` applies **only to that turn** and reverts to the session model at the next prompt. `plan-dev` is a multi-turn interview and `hwi-mode` runs planning and the loop in one session, so neither can be pinned that way. The invocation boundary is therefore the **session** boundary:

| Session | Claude | Codex | Cursor | Grok Build | Why |
| --- | --- | --- | --- | --- | --- |
| `plan-dev` | **Opus** | **Sol / xhigh** | **Grok 4.7** xhigh | **Grok 4.7 / xhigh** | Direction, boundaries, and ACs are irreversible |
| **`hwi-mode`, and every `dev-loop` run** | **Opus** | **Sol / high** | **Grok 4.7 / high** | **Grok 4.7 / high** | The controller plans, triages findings, and verifies on its own — judgment that used to be the human's. T1 stays on role pins |

This applies to `full` too — every reviewer's model is pinned on the agent file, so the session model no longer decides any agent's tier.

**This part is a habit, not a file.** It takes effect when you start the session, and nothing in the repo enforces it.

### Operating switch — leave it unset

`CLAUDE_CODE_SUBAGENT_MODEL` overrides **both** frontmatter and per-invocation arguments, so setting it neutralises every tier pin in this table at once. There is deliberately no `env` block for it in `hooks/claude/settings.json`; unset is the correct state. Use it only as a deliberate, temporary A/B lever, and unset it afterwards. (Since v2.1.196 the value `inherit` is treated as unset, so resolution falls through normally.)

**Codex's `[agents] default_subagent_model` / `default_subagent_reasoning_effort` are fallbacks only** — they apply when neither the spawn call nor the role file sets a value, so they do not destroy role pins. Safer than Claude's env override.

**Cursor has no such switch — and that is worse, not better.** What takes its place is an *unintended* override: an admin model restriction, a plan limitation, or a model ID Cursor does not recognise all make it fall back to a "compatible model" without erroring. Nobody turns that on, so nobody remembers to turn it off. `hooks/cursor/hooks/model-pin-guard.sh` exists for exactly this: it reads the resolved model at `subagentStart`, refuses the spawn for T1 agents, and logs it for T2. The same guard is what catches a wrong model ID in `agents/cursor/*.md` and Cursor quietly reading `~/.claude/agents/` again.

## Scripts

`scripts/` holds install and sync scripts. `apply-to-*.sh` deploys this repo's source variants into the real agent environment under the user's home; `setup-ctx7.sh` does the reverse, writing an external product back into the repo source. Install target directories are emptied then refilled, so skills, agents, and hooks edited directly under home are overwritten from source on the next run.

### apply-to.sh

Common entry point: takes agent names as arguments and runs only those install scripts, in order. Before the per-agent installers, it deletes harness-owned names under `~/.agents/skills` and copies `skills/<name>/` there once (shared across hosts). It also deletes the names listed in `RETIRED_SKILLS`, so skills the harness no longer ships stop loading.

```bash
scripts/apply-to.sh claude
scripts/apply-to.sh claude cursor
scripts/apply-to.sh claude codex cursor grok
```

Allowed arguments: `claude` · `codex` · `cursor` · `grok` (case-insensitive, duplicates dropped). Legacy names `personal`/`work` are rejected with a pointer to `claude`/`codex`.

### apply-to-claude.sh

Claude Code install script.

- Claude Code: copies `instructions/AGENTS.md` to `~/.claude/CLAUDE.md`, installs runtime scripts to `~/.agents/scripts`, and per-skill symlinks under `~/.claude/skills` → `~/.agents/skills`. Empties and refills `~/.claude/agents` and `~/.claude/hooks` from `agents/claude/` · `hooks/claude/hooks/`.
- Claude Code settings: merges the `hooks` block from `hooks/claude/settings.json` into `~/.claude/settings.json` with `jq`. Then appends the two `~/.agents/scripts` Bash allows to `permissions.allow` without replacing the array. Other user settings (`permissions`/`model`/`env`, …) are preserved; if the target file is missing it is created whole (`jq` required). `hooks/claude/settings.json` has no `permissions` key.
- Prints a per-item install count and status summary at the end.

### apply-to-codex.sh

Codex install script.

- Copies `instructions/AGENTS.md` to `~/.codex/AGENTS.md`.
- Installs runtime scripts to `~/.agents/scripts`. Removes harness skill names from `~/.codex/skills`.
- Empties `~/.codex/agents/` and copies `agents/codex/*.toml`.
- Empties `~/.codex/hooks/`, copies `hooks/codex/hooks/*`, and copies `hooks/codex/hooks.json` to `~/.codex/hooks.json`.
- Prints a per-item install count and status summary at the end.

### apply-to-cursor.sh

Cursor install script.

- Copies `instructions/AGENTS.md` to `~/.cursor/AGENTS.md`. **Cursor does not read this file** — `session-context.sh` reads it and injects it as `additional_context`. Cursor has no user-global instructions file, and User Rules are UI state the install script cannot write.
- Installs runtime scripts to `~/.agents/scripts`. Removes harness skill names from `~/.cursor/skills`. Empties and refills `~/.cursor/agents` and `~/.cursor/hooks` from `agents/cursor/` · `hooks/cursor/hooks/`.
- Copies `hooks/cursor/hooks.json` to `~/.cursor/hooks.json` as a **replace, not a merge**. Claude's `settings.json` is shared with other settings; Cursor's `hooks.json` is hooks-only.
- Prints an install summary and reminds you of the one-time manual step the script cannot take (turn off `~/.claude` compat paths).

### apply-to-grok.sh

Install script for the Grok Build-only variant (does not use Claude/Cursor compat paths).

- Copies `instructions/AGENTS.md` to **`~/.grok/rules/AGENTS.md`** (native rules load, not SessionStart injection).
- Installs runtime scripts to `~/.agents/scripts`. Removes harness skill names from `~/.grok/skills`.
- Empties `~/.grok/agents/` and copies `agents/grok/*.md`.
- Places hook scripts under `~/.grok/hooks/` and copies `hooks/grok/hooks.json` to **`~/.grok/hooks/harness.json`** (Grok merges `~/.grok/hooks/*.json`).
- On exit, reminds you to **turn off `[compat.claude]` · `[compat.cursor]`** and of the session habit (plan-dev xhigh / hwi-mode and dev-loop high).

### apply-to-all.sh

Wrapper that calls `apply-to.sh claude codex cursor grok` and runs all four agent installs in order. Runnable from anywhere (the script resolves paths from its own location).

### setup-ctx7.sh

Regenerates the Context7-shipped context7 instruction block to the latest version and writes it into the repo source. It updates source in the repo, not the install environment (`~/.claude` and so on); later `apply-to-*.sh` runs deploy the result (`ctx7` CLI required).

- Runs `ctx7 upgrade` first to check for a CLI update (if one is available it only prints a notice; it does not auto-install).
- Runs `ctx7 setup --cli --claude -y -p` in a temp directory to generate the context7 rules. `ctx7` also emits a `find-docs` skill; this harness does not vendor it — the same instructions already live in the context7 block of `instructions/AGENTS.md`, and installing the skill as well would burn skill-list budget twice on all four platforms.
- Rewrites generated `npx ctx7@latest` invocations to the globally installed `ctx7` command.
- Demotes `ctx7`'s `## Steps` heading to `### Context7 Steps`. If it stayed H2 when appended to AGENTS.md it would sit as a top-level section next to `## Key Principles` and would not read as ctx7-only steps.
- Replaces the `<!-- context7 -->` block in `instructions/AGENTS.md` with the Claude rule content (the four platforms share this instructions file, so the platform-neutral Claude rule is used).
