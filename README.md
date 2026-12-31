# My personal harness

**English** | [한국어](README.ko.md)

Agent Skills and persona subagents for Claude Code, Codex, and Grok Build. Skills are shared by every host; personas have one variant per host. One install script puts everything in place.

Codex is the main work host and Claude Code is the main personal host. Grok Build is the secondary host for both. Its pins name the work models. On a personal plan those pins fall back to grok-4.7, which I confirmed by running every tier.

## Install

### Prerequisites

| Tool | Needed by | Install |
| --- | --- | --- |
| `jq` | the installers (edit `settings.json`), `loki-log-search` | `brew install jq` |
| `git` | repository settings, `commit-code` | `brew install git` |
| `rg` | the installers | `brew install ripgrep` |
| `npx` (Node.js) | `ctx7`, the Context7 CLI fallback of `library-docs`, and `scripts/setup-ctx7.sh`; `codegraph` | install Node.js, then `npx ctx7 login` |
| `codegraph` | the CodeGraph MCP server, `setup-initial-repo` | `npx @colbymchenry/codegraph` |
| `gh` | `commit-code` PRs and `setup-initial-repo` remotes in personal repositories | `brew install gh`, then `gh auth login` |
| `glab` | `commit-code` MRs in work repositories | `brew install glab`, then `glab auth login` |
| `gcx` | `loki-log-search` | install `gcx`, then `gcx config current-context` |
| `python3` | `humanize-korean` scoring and gate scripts; the skill still runs without it, on the rule list alone | already on macOS, or install Python 3 |

Connect these two MCP servers in every host you use (Claude Code, Codex, Grok Build):

| MCP server | Needed by | Connect |
| --- | --- | --- |
| CodeGraph | code exploration in indexed repositories (`codegraph_explore`); the harness keeps no CodeGraph rule of its own | `codegraph install` |
| Context7 (official connector) | `library-docs`, which tries it first and falls back to `npx ctx7` only when it is missing | the official Context7 connector in your Claude or ChatGPT account, or Context7's MCP server in the host's MCP config |

`gh` and `glab` are only needed for the repository type you use. The build tools a generated project uses (`golangci-lint`, `mockery`, `vitest`, and so on) belong to that project, not to the harness.

### Run the installer

```bash
scripts/apply-to.sh codex grok        # work hosts
scripts/apply-to.sh claude grok       # personal hosts
scripts/apply-to-all.sh               # all three
```

Every run installs the shared skills to `~/.agents/skills`, the runtime scripts to `~/.agents/scripts`, and records this checkout's path in `~/.agents/harness-source`. There are no global instructions: every rule lives in a skill that loads when its work comes up, so `~/.claude/CLAUDE.md`, `~/.codex/AGENTS.md`, and `~/.grok/rules/AGENTS.md` are left alone. Then each host gets its own part:

| Host | Personas | Skills |
| --- | --- | --- |
| Claude Code | `~/.claude/agents/` | symlinks in `~/.claude/skills/` |
| Codex | `~/.codex/agents/*.toml` | read from `~/.agents/skills` |
| Grok Build | `~/.grok/agents/` | read from `~/.agents/skills` |

The persona directories are emptied and refilled on every run, so edit the sources in this repository, not the installed copies. The Claude installer also adds Bash allow rules for the three runtime scripts to `permissions.allow` without touching the rest of your settings. The harness ships no hooks; each run deletes the ones earlier versions installed and keeps your own. It also deletes the Cursor CLI plugin earlier versions installed.

### Grok Build: turn off the compat scanners

Grok Build reads other agents' folders unless told not to. The harness uses only Grok's own paths, so add this to `~/.grok/config.toml` once (the installer cannot):

```toml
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

### Codex: raise the wait floor

On Codex the main session waits for its agents with a wait call that times out after 30 seconds by default. Each timeout makes it read the whole conversation again, and cached input still costs money. The skills carry no wait time for Codex, so this setting is what keeps waits long: it sets the default and enforces a floor when the model asks for less. Add it to `~/.codex/config.toml` once (the installer cannot):

```toml
[features.multi_agent_v2]
min_wait_timeout_ms = 600000       # 10 minutes
default_wait_timeout_ms = 1200000  # 20 minutes
```

The floor does not delay results: a wait ends as soon as an agent reports or you type a message. The cost is that an agent that hangs without a word is noticed up to 10 minutes later. The keys belong to Codex's V2 multi-agent tools, so check that your version has them.

Claude Code and Grok Build have no such setting and need none. Both run agents in the background by default and wake the main session when one finishes. On Grok Build this depends on `features.auto_wake`, which is on by default.

### Repository settings

Each repository keeps its own settings in its local git config: its type (`work` or `personal`), the commit identity, and for work repositories the GitLab username and default reviewers. The first time `commit-code` needs them, it asks once and records the answers with `~/.agents/scripts/repo-config.sh`; `setup-initial-repo` records them for a new repository. Nothing is inferred and no environment variable is used. A work repository's server rejects pushes whose commit messages lack a Jira key.

### Session model

The session that runs `/dev-mode` or `/plan-dev` decides and triages on its own, so start it on a strong model. The model and effort to start each session on are in the [model table](#models-at-a-glance), next to the persona pins.

**Start a new session once a commit lands.** Every call sends the whole conversation again, so a long session costs more with each turn even when most of it is cached. In the Codex sessions of 2026-12-14 to 12-28, the main session took about 63% of all input tokens, and 62% of its input came from calls whose context had passed 200K tokens. One plan, its commit, and its MR is a good length for a session. Put decisions the next session needs into a design document or the project's `AGENTS.md` first. For unfinished work, start the new session with `/dev-mode` and ask it to continue: Session pickup reads the run directory.

## Use

### `/dev-mode`

Give it a goal and, ideally, what done looks like:

```
/dev-mode the csv export drops its last row. repro first, then fix. done means the 60k-row fixture exports every row.
```

It restates the goal, picks a playbook, and runs the skills each step needs.

| Playbook | When |
| --- | --- |
| Design | You want the design first ("propose an architecture", "brainstorm"). It asks the hard-to-reverse constraints in rounds, each question with a recommended answer that "yes" accepts, then builds two or three `architect` candidates under different lenses. After a comparison table and a recommendation, it stops for your pick and hands that to Feature |
| Feature | New or changed behavior: plan, `dev-loop`, its own check of the result, commit |
| Bug fix | Something is wrong today: reproduce, find the root cause, pin a failing test, fix, verify on the same surface |
| Refactoring | Structure changes, behavior does not: pin behavior, subtract, reshape, prove equivalence |
| Investigation | A question about how or why the code works; read-only |
| Reconcile | Documents and code, or two sets of documents, may no longer agree. It lists each mismatch with both locations and a recommended verdict (fix the document, fix the code, fix both, clarify), keeps design that is not built yet apart, **stops for your verdicts**, and applies only those |
| Session pickup | Continue work an earlier session started, from its run directory |

When no playbook fits, small work proceeds under the principles and large work goes to `figure-it-out`, which designs a workflow first.

**Follow-ups.** Call `/dev-mode` once; it holds for the rest of the session. It sizes each later request by what the request changes:

| Follow-up | What happens | Commit |
| --- | --- | --- |
| Question | An answer, no edits | |
| Small edit (path, name, build option, wording) | Edited on the spot, then lint and tests | When you ask |
| Behavior change | Edited, then `tester` and the reviewers over that change | Automatic |
| New design decision or public contract | A new plan, then the loop | Automatic |
| Throwaway experiment | Built and run without review, reported as an experiment | When you ask |

**What it decides for you.** Reversible work goes ahead without asking: edits, triage, fix rounds, retries, tests, throwaway probes, branches, and local commits on a non-default branch. It stops for a direction change, an unverified premise that most of the plan rests on, data deletion, a force-push or a push to a shared branch, a deploy, a write outside the run, or a dead end. In Design it also stops for the constraint rounds and your pick, and in Reconcile for your verdicts. Every reply ends with **Decisions made for you**, the list of everything it settled without asking. Push, PR, or MR happen only when you ask.

**Loop modes.** Feature and Refactoring run `dev-loop` in the mode you name, `light` by default. The loop moves itself to `full` when the work touches authn/authz, secrets, concurrency, partial-failure paths, or irreversible data operations.

| Mode | Review |
| --- | --- |
| `light` (default) | code quality + spec |
| `full` | code quality + spec + security and reliability |
| `noreview` | none; findings from the tests are still triaged |

**Working files.** Plans, research, reports, loop state, design candidates, and evidence go to a run directory inside the git dir, `$(git rev-parse --absolute-git-dir)/dev-mode/{stem}/`, never the working tree. What is worth keeping goes into the commit body, and the directory is deleted once the work lands. A stopped run keeps it, which is what Session pickup reads.

### Running skills on their own

Examples use Claude Code's `/name` form. In Codex and Grok Build, call the skill by name the way that host does. Skills hidden from automatic loading only start when you name them.

#### Development stages

Each stage of the Feature flow also runs alone, in the current session, with no persona. A manual flow is `plan-dev → implement-dev → test-dev → review-code → fix-dev → commit-code`.

| Call | Input | What you get |
| --- | --- | --- |
| `/plan-dev <goal>` | The goal, or a `SPEC.md` | An interview in plan mode, then the plan waits for your approval. The plan opens with `## Spec`, which says what the change must do and keep. The spec reviewer later checks the diff against it, and the acceptance rows are the part of it a run can prove. `PLAN.md` and `research/` land in the run directory, in Korean |
| `/implement-dev <plan path>` | A plan from `plan-dev` | Code plus `IMPL.md` beside the plan, with evidence for each acceptance row. It asks when the plan does not decide something |
| `/dev-loop [plan path] [light\|full\|noreview]` | A single-step plan; without a path, the newest unfinished one | The implement, test, review, and fix cycle until it reaches READY_TO_COMMIT. It never commits; you or `commit-code` do |
| `/test-dev [scope]` | Scope in words: "the latest commit", "uncommitted changes", "this file", "the whole codebase"; default is the diff against `main` | New unit and e2e tests only. A test that exposes a production bug stays red and comes back as a `TEST-NNN` finding |
| `/review-code [scope] [reviewers]` | Same scope words; all three reviewers unless you name some ("security and reliability only"). The spec reviewer runs only when it finds a plan with a `## Spec` | Code findings and spec findings in separate lists, each ranked by priority and confidence. It triages them itself and records accepted ones as AR entries |
| `/fix-dev <defect>` | One finding or bug | Root cause, fix, verification, and a `## Fix` entry in the IMPL report. No commit. A fix too big for one defect comes back as `needs-confirmation`, which means plan it with `plan-dev` |
| `commit-code` | "commit this", "open a PR", "open an MR", "request-merge" | A commit, then a PR (`gh`, personal) or MR (`glab`, work) only when asked. The first commit in a repository asks for its settings once |

#### `/setup-harness`

```
/setup-harness
/setup-harness codex T2 gpt-6.2-sol high
```

Run it when you want to see which model each persona runs on, or move a whole tier to a new model. T3 is `implementer`. T2 is `tester`, `code-quality-reviewer`, and `spec-reviewer`. Without arguments it shows one table per host (agent, tier, model, effort). With a host, tier (`T1`, `T2`, or `T3`), model, and effort it rewrites those two fields in every persona of that tier, then reinstalls that host. It asks for whatever you left out, and for a model name it cannot map to the host's ID, because a wrong ID can fall back to another model without an error. Codex refuses `ultra` and Grok Build has no `max`. The change stays uncommitted in the harness checkout; commit it yourself or ask for it.

#### `/create-verification-skill`

```
/create-verification-skill
```

Run it once per project, inside the project. It reads the repository to learn the user surface, how the app starts, how a script can drive it, and what evidence a run can capture, and asks only what no file shows. It writes `.agents/skills/verify-<app>/` with links in `.claude/skills/` and `.grok/skills/`, proves it end to end once, and commits it with a `chore:` prefix. A work repository needs the Jira key on the branch like any commit. From then on `dev-mode` drives that skill to prove user-facing changes, and `plan-dev` writes acceptance evidence as its recipes.

#### `/maintain-verification-skill`

```
/maintain-verification-skill
```

Run it after a stretch of changes to UI, CLI, or API surfaces, or now and then. It reads every feature in the map from source, drives every feature live once, and ends either clean (no branch, no commit) or with one commit of proven corrections on its own branch. It reports features it could not reach and product bugs it found, and does not silently fix either.

#### `/create-design-verification-skill`

```
/create-design-verification-skill
```

Run it once per system, from any of its repositories. It asks which repositories form the system and which one owns the design, reconstructs the runtime C&C view across all of them (with the two reviews of `cnc-view-reconstruction`), derives the context view from it, and drafts architecture drivers and decisions from what the code shows. Then it asks you, in rounds with a recommended answer each, which drafts are real, how important they are, and their numbers. Only what you confirm becomes the oracle; the rest stays marked unconfirmed. It writes `.agents/skills/verify-design-<system>/` in the owner repository and a pointer skill in each other repository, proves the check once on a past change, and commits with a `chore:` prefix. From then on `plan-dev` and the Design playbook have `architect` check every design against it: a conflict with a confirmed driver or decision stops for you, a new or removed connector is shown to you as a candidate, and the properties to keep become plan invariants that `spec-reviewer` holds the diff to.

#### `/maintain-design-verification-skill`

```
/maintain-design-verification-skill
```

Run it after a stretch of structural changes, or now and then. It sweeps the code's library boundary again, compares the connectors with the accepted inventory, checks that the evidence behind every confirmed item still holds, and shows you each difference with a recommended answer: add it to the view, or erosion to fix. It also asks again about unconfirmed items. It writes only what you accept, in one commit per repository, and hands erosion to a `dev-mode` playbook instead of fixing code.

#### `/mutation-test`

```
/mutation-test
/mutation-test the latest commit
```

Run it when you want to know whether the tests would notice a broken implementation. Scope takes the same words as `test-dev`. The project needs a mutation command in its `Makefile` or `package.json` (for example `make test-mutation`); when there is none, it names the tool that fits the language and asks before adding it. It writes test code only, aims for at least 80% efficacy, and reports the remaining live mutants with reasons. A test that shows the code is wrong comes back as a `TEST-NNN` finding to hand to `/fix-dev`.

#### `/correct`

```
/correct
/correct agents keep importing the db package from handlers
```

Run it when you have corrected the same kind of mistake twice. Name the mistake, or let it find them: it reads recent commits and reverts, PR or MR comments, the instruction file's learned conventions, and run directories. Each class of mistake is fixed at the highest level that works: architecture, then types, then a lint whose error names the fix, then a test, and an instruction-file rule last. Each fix is one commit, on a branch of its own when you start on the default branch. Every new check is run against the commit that made the real mistake and must fail there, and it is wired into the `lint` or `test` target so every later run enforces it. An exception to a rule needs your approval. `dev-mode`, `learn-from-manual-edits`, and `reflect` point you here when a correction repeats.

#### `/reflect`

```
/reflect
```

Run it at the end of a session where you corrected the agent or it had to discover something. It reads the session and its run directories and lists findings as Accepted (with the edit and the target file), Rejected (with a reason), and Backlog (things a check could enforce, for `/correct`). It edits nothing until you approve. Then it edits the harness source, never the installed copy, on a `reflect/<date>` branch in the checkout recorded in `~/.agents/harness-source`, and commits without pushing. Run `scripts/apply-to.sh` afterwards so the change takes effect.

#### `/unslop`

```
/unslop
<paste the text, or name a file>
```

Run it on prose that reads machine-written: a draft, a description, a document. It rewrites English or Korean against its rule list and keeps the meaning and register, so 반말 stays 반말. Code, commands, and fixed formats are left alone. `commit-code`, `dev-mode`, `figure-it-out`, and `reflect` already write under these rules.

#### `/figure-it-out`

```
/figure-it-out move every service from the v1 client to v2. done means no import of client/v1 remains and the e2e suite passes.
```

Run it for work one plan cannot describe: a migration, a multi-part change, a long run you will review after stepping away. `dev-mode` also routes such work here. It writes `WORKFLOW.md` with a checkable definition of done, the scope, and the rigor per unit, posts that framing, and proceeds without waiting. Each unit runs as `plan-dev`, `dev-loop` in the unit's mode, its own check, and a commit. Every decision goes into `TRAIL.md`. It stops only for the same things `dev-mode` stops for, and a stopped run resumes through `/dev-mode` Session pickup.

### Skills that load from plain words

These load when your words match, with no slash command.

| Say something like | Skill | What happens |
| --- | --- | --- |
| "I fixed your code by hand", or a correction that holds for the whole project | `learn-from-manual-edits` | Separates your edits from the agent's, keeps the ones that generalize, and records them as conventions in the project's `CLAUDE.md` or `AGENTS.md`. When it cannot tell whose edit a hunk is, it asks. A correction you state in chat ("nothing is deployed yet, so don't bump versions") goes into the same file under `## Project Facts and Decisions`. A rule that was already there and broke again points you to `/correct` |
| "I want to start a new project" | `spec-creator` | A staged requirements interview that ends in a Korean `SPEC.md` |
| "set up the repo from SPEC.md" | `setup-initial-repo` | The agent instruction file, `Makefile` or `package.json` targets, `.gitignore`, the repository settings and git identity, and a remote (`gh` creates a private one for personal repositories). It confirms before overwriting files, creating a remote, or making the first commit |
| "summarize this chat as a note" | `chat-summary` | One Obsidian note with frontmatter that reuses the vault's existing categories and tags. A chat with nothing worth keeping gets no note |
| "find errors in the payments service in the last hour" | `loki-log-search` | A Loki search through `gcx` over the time range, with what it found |
| "draw the order system as a C&C diagram" | `cnc-view-authoring` | A ```` ```cnc ```` block or `.cnc` file in the C&C Diagram DSL, grammar-checked, with a one-line note when an element falls outside C&C semantics |
| "look at these repos and reconstruct the C&C view" | `cnc-view-reconstruction` | Rebuilds one connector-centered C&C view from repository source, statically. Connector candidates come from where the code calls third-party or standard libraries, components are the connectors' ends, and the view is drawn only after reading `cnc-view-authoring`. Writes a JSON inventory on request |
| "remove the AI tells from this Korean", "humanize this Korean", "fix the translationese" | `humanize-korean` | Rewrites Korean prose against 86 patterns. Facts, numbers, and quotes stay as written. When Python can run, it scores the draft and checks the rewrite. The original source is [im-not-ai](https://github.com/epoko77-ai/im-not-ai) (MIT) |

`humanize-korean` is vendored from [im-not-ai](https://github.com/epoko77-ai/im-not-ai) under the MIT license. The copy lives in `skills/humanize-korean/`, including that project's `LICENSE`.

## What is in the harness

### Skills

| Group | Skills |
| --- | --- |
| Router | `dev-mode` (playbooks in `skills/dev-mode/playbooks/`, the agent contract in `worker.md`) |
| Development stages | `plan-dev`, `dev-loop`, `implement-dev`, `test-dev`, `fix-dev`, `review-code`, `commit-code` |
| Workflow and upkeep | `figure-it-out`, `create-verification-skill`, `maintain-verification-skill`, `create-design-verification-skill`, `maintain-design-verification-skill`, `unslop`, `humanize-korean`, `correct`, `reflect`, `learn-from-manual-edits` |
| Rules read by steps | `go-best-practices`, `typescript-best-practices`, `library-docs` |
| User-only tools | `setup-harness`, `mutation-test` |
| Projects and notes | `spec-creator`, `setup-initial-repo`, `chat-summary`, `loki-log-search`, `cnc-view-authoring`, `cnc-view-reconstruction` |
| Principles | 22 `principle-*` skills |

**Principles.** Six apply to every change: `simplicity-first`, `surgical-changes`, `prove-it-works`, `fix-root-causes`, `fresh-eyes-judge`, `never-block-on-the-human`. The rest apply when their situation comes up: `foundational-thinking`, `model-the-domain`, `type-system-discipline`, `boundary-discipline`, `redesign-from-first-principles`, `subtract-before-you-add`, `migrate-callers-then-delete-legacy-apis`, `minimize-reader-load`, `sequence-verifiable-units`, `separate-before-serializing-shared-state`, `test-behavior-not-implementation`, `attack-the-premise`, `explain-the-number`, `encode-lessons-in-structure`, `guard-the-context-window`, `exhaust-the-design-space`. `dev-mode` routes each situation to its principle.

**Language rules.** For each language a change touches, the stage skills and the code quality reviewer read `go-best-practices` or `typescript-best-practices`. A project's own `AGENTS.md` / `CLAUDE.md` and its surrounding code win where they decide differently.

**Library docs.** `library-docs` loads automatically when an answer or change depends on an outside library, and `dev-mode`, `plan-dev`, `implement-dev`, and every agent brief also name it. It pins the project's version, then uses the session's Context7 connector, `npx ctx7` when there is none, and the official docs or module-cache source when neither works.

**Project verification skill.** When a project has a `verify-<app>` skill, plans prove user-surface outcomes by driving it, the implementer drives it inside the loop, the tester reads its feature map for e2e cases, and Feature, Bug fix, Refactoring, and Investigation use it to check the running app.

### Personas and tiers

| Tier | Personas | Meaning |
| --- | --- | --- |
| S orchestration | `/plan-dev`, `/dev-mode`, `/dev-loop` sessions | Planning, triage, and verification across a long run; picked when the session starts |
| T1 judgment | `architect`, `security-reliability-reviewer` | Decisions that are expensive to reverse and cannot be checked by a machine |
| T2 execution | `tester`, `code-quality-reviewer`, `spec-reviewer` | Specified test and review work whose result a machine can check |
| T3 execution | `implementer` | Specified implementation whose result a machine can check |

Every persona in a tier runs the same model and effort on a host. Claude Code and Codex currently pin T2 and T3 to the same model; Grok Build pins them separately. The persona files are the source of truth for the pins; run `/setup-harness` to see the live values or change them.

#### Models at a glance

Snapshot as of 2026-12-31. The S row is how you start the session (nothing enforces it); persona rows mirror the persona files, so update this table when `/setup-harness` moves a tier. On Grok Build, the cell names the pin, then the fallback you use when that model does not run.

| Row | Claude Code | Codex | Grok Build |
| --- | --- | --- | --- |
| S: `/plan-dev`, `/dev-mode`, `/dev-loop` sessions | `sonnet` / medium | `gpt-6.2-sol` / medium | `claude-sonnet-5-6` / medium; fallback `grok-4.7` / medium |
| T1: `architect`, `security-reliability-reviewer` | `opus` / high | `gpt-6.3-astra` / medium | `claude-opus-5-6` / high; fallback `grok-4.7[fast=false]` / high |
| T2: `tester`, `code-quality-reviewer`, `spec-reviewer` | `sonnet` / medium | `gpt-6.1-terra` / high | `gpt-6.1-terra` / high; fallback `grok-4.7[fast=false]` / high |
| T3: `implementer` | `sonnet` / medium | `gpt-6.1-terra` / high | `muse-ember-1.1` / high; fallback `grok-4.7[fast=false]` / high |

 `architect` shapes plans, proposes Design candidates, and decides forks mid-implementation; `implementer` builds and fixes; `tester` writes tests only; the three reviewers each own one review axis: security and reliability, code quality, and conformance to the plan's spec.

Leave `CLAUDE_CODE_SUBAGENT_MODEL` unset: it overrides every persona pin at once. On Grok Build, a pin on a model your plan does not include falls back to another model without an error. A personal plan falls back to grok-4.7. The Grok Build column records the fallback for each persona row.

### Runtime scripts

Installed to `~/.agents/scripts/` and called by skills so cold agents do not re-derive the same facts.

| Script | Returns |
| --- | --- |
| `detect-commands.sh` | lint, format, test, build, mutation, and e2e commands from the `Makefile` or `package.json`, as JSON |
| `resolve-scope.sh` | the diff range, changed files, and languages of a git scope, as JSON |
| `repo-config.sh` | `get` / `set` for the repository settings above, and `set-design-owner` for where a member repository finds its system's design oracle |

## Changing the harness

```
personal-harness/
├── skills/        # shared skills, one folder each
├── agents/        # personas: claude/*.md · codex/*.toml · grok/*.md
└── scripts/       # installers, setup-ctx7.sh, and runtime/
```

- **Skills.** Frontmatter holds `name`, `description`, and, for a skill hidden from automatic loading, `disable-model-invocation: true` plus an `agents/openai.yaml` with `policy.allow_implicit_invocation: false` for Codex. The installer stops when those two disagree. Bodies are in English and name no host tool, except `humanize-korean`, which keeps the upstream Korean body. New skills go into `HARNESS_SKILLS` in `scripts/install-shared.sh`.
- **Personas.** Change the Claude variant first, then carry the change to Codex and Grok Build in their formats; [agents/AGENTS.md](agents/AGENTS.md) lists what differs. Change model pins with `/setup-harness`.
- **Context7 CLI reference.** `scripts/setup-ctx7.sh` regenerates `skills/library-docs/references/ctx7-cli.md` from the latest `ctx7` through `npx`; reinstall afterwards.
- **After any change**, run `scripts/apply-to.sh` for the hosts you use.
