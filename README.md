# My personal harness

**English** | [한국어](README.ko.md)

Agent Skills, persona subagents, hooks, and global instructions for **Claude Code**, **Codex**, and **Grok Build**. Skills are shared by all three hosts; personas and hooks have one variant per host. One install script puts everything in place.

## Install

### Prerequisites

| Tool | Needed by | Install |
| --- | --- | --- |
| `jq` | hooks, the Claude installer (merges `settings.json`), `loki-log-search` | `brew install jq` |
| `git` | hooks, repository settings, `commit-code` | `brew install git` |
| `make` | the `auto-format` hook (runs the project's `fmt`/`format` target) | Xcode Command Line Tools or `build-essential` |
| `rg` | the `enforce-rg` hook | `brew install ripgrep` |
| `fd` | the `enforce-fd` hook | `brew install fd` |
| `npx` (Node.js) | `ctx7`, the Context7 CLI fallback of `library-docs`, and `scripts/setup-ctx7.sh`; `codegraph` | install Node.js, then `npx ctx7 login` |
| `codegraph` | the CodeGraph rule, `setup-initial-repo` | `npx @colbymchenry/codegraph` |
| `gh` | `commit-code` PRs and `setup-initial-repo` remotes in personal repositories | `brew install gh`, then `gh auth login` |
| `glab` | `commit-code` MRs in work repositories | `brew install glab`, then `glab auth login` |
| `gcx` | `loki-log-search` | install `gcx`, then `gcx config current-context` |
| `grok` (Grok Build 0.2+) | the Grok Build variant | [Grok Build CLI](https://x.ai/cli), then `grok login` |

If your Claude or ChatGPT account has the official Context7 connector, sessions look library docs up through it and `npx ctx7` stays a fallback. `gh` and `glab` are only needed for the repository type you use. The build tools a generated project uses (`golangci-lint`, `mockery`, `vitest`, and so on) belong to that project, not to the harness.

### Run the installer

```bash
scripts/apply-to.sh claude            # one host
scripts/apply-to.sh claude codex grok # several, in order
scripts/apply-to-all.sh               # all three
```

Every run installs the shared skills to `~/.agents/skills`, the runtime scripts to `~/.agents/scripts`, and records this checkout's path in `~/.agents/harness-source`. Then each host gets its own part:

| Host | Global instructions | Personas | Hooks | Skills |
| --- | --- | --- | --- | --- |
| Claude Code | `~/.claude/CLAUDE.md` | `~/.claude/agents/` | `~/.claude/hooks/` + the `hooks` block merged into `~/.claude/settings.json` | symlinks in `~/.claude/skills/` |
| Codex | `~/.codex/AGENTS.md` | `~/.codex/agents/*.toml` | `~/.codex/hooks/` + `~/.codex/hooks.json` | read from `~/.agents/skills` |
| Grok Build | `~/.grok/rules/AGENTS.md` | `~/.grok/agents/` | `~/.grok/hooks/` + `~/.grok/hooks/harness.json` | read from `~/.agents/skills` |

The persona and hook directories are emptied and refilled on every run, so edit the sources in this repository, not the installed copies. The Claude installer also adds Bash allow rules for the three runtime scripts to `permissions.allow` without touching the rest of your settings.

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

### Repository settings

Each repository keeps its own settings in its local git config: its type (`work` or `personal`), the commit identity, and for work repositories the GitLab username and default reviewers. The first time `commit-code` needs them, it asks once and records the answers with `~/.agents/scripts/repo-config.sh`; `setup-initial-repo` records them for a new repository. Nothing is inferred and no environment variable is used. A work repository's server rejects pushes whose commit messages lack a Jira key.

### Session model

The session that runs `/dev-mode` or `/plan-dev` decides and triages on its own, so start it on a strong model. Personas are pinned separately (see [Personas and tiers](#personas-and-tiers)).

| Session | Claude Code | Codex | Grok Build |
| --- | --- | --- | --- |
| `/dev-mode`, `/dev-loop` | Opus | Sol / high | Grok 4.7 / high |
| `/plan-dev` | Opus | Sol / xhigh | Grok 4.7 / xhigh |

## Use

### `/dev-mode`

Give it a goal and, ideally, what done looks like:

```
/dev-mode the csv export drops its last row. repro first, then fix. done means the 60k-row fixture exports every row.
```

It restates the goal, picks a playbook, and runs the skills each step needs.

| Playbook | When |
| --- | --- |
| Design | You want the design first ("propose an architecture", "brainstorm"). Two or three `architect` candidates under different lenses, a comparison table, a recommendation, then it **stops for your pick** and hands it to Feature |
| Feature | New or changed behavior: plan, `dev-loop`, its own check of the result, commit |
| Bug fix | Something is wrong today: reproduce, find the root cause, pin a failing test, fix, verify on the same surface |
| Refactoring | Structure changes, behavior does not: pin behavior, subtract, reshape, prove equivalence |
| Investigation | A question about how or why the code works; read-only |
| Session pickup | Continue work an earlier session started, from its run directory |

When no playbook fits, small work proceeds under the principles and large work goes to `figure-it-out`, which designs a workflow first.

**What it decides for you.** Reversible work goes ahead without asking: edits, triage, fix rounds, retries, tests, throwaway probes, branches, and local commits on a non-default branch. It stops for a direction change, data deletion, a force-push or a push to a shared branch, a deploy, a write outside the run, a dead end, and the pick at the end of Design. Every reply ends with **Decisions made for you**, the list of everything it settled without asking. Push, PR, or MR happen only when you ask.

**Loop modes.** Feature and Refactoring run `dev-loop` in the mode you name, `light` by default. The loop moves itself to `full` when the work touches authn/authz, secrets, concurrency, or partial-failure paths.

| Mode | Review |
| --- | --- |
| `light` (default) | maintainability + senior-generalist |
| `full` | all four axes |
| `noreview` | none; findings from the tests are still triaged |

**Working files.** Plans, research, reports, loop state, design candidates, and evidence go to a run directory inside the git dir, `$(git rev-parse --absolute-git-dir)/dev-mode/{stem}/`, never the working tree. What is worth keeping goes into the commit body, and the directory is deleted once the work lands. A stopped run keeps it, which is what Session pickup reads.

### Calling skills directly

Every stage also runs on its own: `/plan-dev` (interviews you and waits for approval), `/implement-dev`, `/test-dev`, `/review-code`, `/fix-dev`, `/dev-loop`, and `commit-code`. A manual flow is `plan-dev → implement-dev → test-dev → review-code → fix-dev → commit-code`.

These load from plain words, with no slash command needed: `commit-code` ("commit this"), `learn-from-manual-edits` ("I fixed your code by hand"), `spec-creator`, `setup-initial-repo`, `chat-summary`, and `loki-log-search`. Every other skill loads only when you type its name or a step names it.

### Tools you run yourself

| Command | What it does |
| --- | --- |
| `/setup-harness` | Shows every persona's tier, model, and effort, and moves a whole tier (T1 or T2) on one host to a new model and effort, then reinstalls that host |
| `/create-verification-skill` | Generates a `verify-<app>` skill for the current project (launch, doctor, drive, evidence, cleanup, feature map) and proves it once |
| `/maintain-verification-skill` | Re-checks that skill and its feature map against the app, and lands proven corrections in one commit |
| `/mutation-test` | Runs mutation testing over a git scope and adds tests until efficacy reaches 80%. Nothing else in the harness runs mutation testing |
| `/correct` | Makes a mistake agents keep repeating impossible: architecture, then types, then a lint, then a test, and proves each check on a real past mistake |
| `/reflect` | Turns the session's lessons into edits on harness skills or agents, after your approval, on a branch in this repository |
| `/unslop` | Removes AI tells from English or Korean text |
| `/figure-it-out` | Designs and runs an auditable workflow for work no playbook fits |

## What is in the harness

### Skills

| Group | Skills |
| --- | --- |
| Router | `dev-mode` (playbooks in `skills/dev-mode/playbooks/`, the agent contract in `worker.md`) |
| Development stages | `plan-dev`, `dev-loop`, `implement-dev`, `test-dev`, `fix-dev`, `review-code`, `commit-code` |
| Workflow and upkeep | `figure-it-out`, `create-verification-skill`, `maintain-verification-skill`, `unslop`, `correct`, `reflect`, `learn-from-manual-edits` |
| Rules read by steps | `go-best-practices`, `typescript-best-practices`, `library-docs` |
| User-only tools | `setup-harness`, `mutation-test` |
| Projects and notes | `spec-creator`, `setup-initial-repo`, `chat-summary`, `loki-log-search` |
| Principles | 22 `principle-*` skills |

**Principles.** Six apply to every change: `simplicity-first`, `surgical-changes`, `prove-it-works`, `fix-root-causes`, `fresh-eyes-judge`, `never-block-on-the-human`. The rest apply when their situation comes up: `foundational-thinking`, `model-the-domain`, `type-system-discipline`, `boundary-discipline`, `redesign-from-first-principles`, `subtract-before-you-add`, `migrate-callers-then-delete-legacy-apis`, `minimize-reader-load`, `sequence-verifiable-units`, `separate-before-serializing-shared-state`, `test-behavior-not-implementation`, `attack-the-premise`, `explain-the-number`, `encode-lessons-in-structure`, `guard-the-context-window`, `exhaust-the-design-space`. `dev-mode` routes each situation to its principle, and the global instructions summarize the first two.

**Language rules.** For each language a change touches, the stage skills and the maintainability reviewer read `go-best-practices` or `typescript-best-practices`. A project's own `AGENTS.md` / `CLAUDE.md` and its surrounding code win where they decide differently.

**Library docs.** The global instructions send any answer or change that depends on an outside library to `library-docs`, and `dev-mode`, `plan-dev`, `implement-dev`, and every agent brief name it too, so it does not wait on automatic loading. It pins the project's version, then uses the session's Context7 connector, `npx ctx7` when there is none, and the official docs or module-cache source when neither works.

**Project verification skill.** When a project has a `verify-<app>` skill, plans prove user-surface outcomes by driving it, the implementer drives it inside the loop, the tester reads its feature map for e2e cases, and Feature, Bug fix, Refactoring, and Investigation use it to check the running app.

### Personas and tiers

| Tier | Personas | Meaning |
| --- | --- | --- |
| T1 judgment | `architect`, `security-reviewer`, `reliability-reviewer` | Decisions that are expensive to reverse and cannot be checked by a machine |
| T2 execution | `implementer`, `tester`, `maintainability-reviewer`, `senior-generalist-reviewer` | Specified work whose result a machine can check |

Every persona in a tier runs the same model and effort on a host. The pins live only in the persona files; run `/setup-harness` to see or change them. `architect` shapes plans, proposes Design candidates, and decides forks mid-implementation; `implementer` builds and fixes; `tester` writes tests only; the four reviewers each own one review axis.

Leave `CLAUDE_CODE_SUBAGENT_MODEL` unset: it overrides every persona pin at once. On Grok Build, a pin on a model your plan does not include falls back to another model without an error.

### Hooks

| Hook | When | Does |
| --- | --- | --- |
| `session-context.sh` | Session start | Injects the repository's recorded settings, or tells the agent to ask for them |
| `enforce-rg.sh` | Before a shell command | Rejects recursive `grep` in favor of `rg` |
| `enforce-fd.sh` | Before a shell command | Rejects `find` in favor of `fd` |
| `auto-format.sh` | After a file edit | Runs the project's `fmt` or `format` target |

### Runtime scripts

Installed to `~/.agents/scripts/` and called by skills so cold agents do not re-derive the same facts.

| Script | Returns |
| --- | --- |
| `detect-commands.sh` | lint, format, test, build, mutation, and e2e commands from the `Makefile` or `package.json`, as JSON |
| `resolve-scope.sh` | the diff range, changed files, and languages of a git scope, as JSON |
| `repo-config.sh` | `get` / `set` for the repository settings above |

## Changing the harness

```
personal-harness/
├── skills/        # shared skills, one folder each
├── agents/        # personas: claude/*.md · codex/*.toml · grok/*.md
├── hooks/         # per-host hook config and scripts
├── instructions/  # the global instructions (AGENTS.md)
└── scripts/       # installers, setup-ctx7.sh, and runtime/
```

- **Skills.** Frontmatter holds `name`, `description`, and, for a skill hidden from automatic loading, `disable-model-invocation: true` plus an `agents/openai.yaml` with `policy.allow_implicit_invocation: false` for Codex. The installer stops when those two disagree. Bodies are in English and name no host tool. New skills go into `HARNESS_SKILLS` in `scripts/install-shared.sh`.
- **Personas and hooks.** Change the Claude variant first, then carry the change to Codex and Grok Build in their formats; [agents/AGENTS.md](agents/AGENTS.md) lists what differs. Change model pins with `/setup-harness`.
- **Context7 CLI reference.** `scripts/setup-ctx7.sh` regenerates `skills/library-docs/references/ctx7-cli.md` from the latest `ctx7` through `npx`; reinstall afterwards.
- **After any change**, run `scripts/apply-to.sh` for the hosts you use.
