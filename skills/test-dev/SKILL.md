---
name: test-dev
description: Strengthen tests by filling unit and e2e gaps against a git-defined scope, without touching production code. Use after implementation or when asked to improve coverage or harden tests. Mutation testing is not part of it.
disable-model-invocation: true
---

# Test Dev

Harden the test suite over a **git-defined scope** in two phases — unit gaps, then e2e gaps — and report inline. No file artifact is written. Mutation testing is not part of this skill in any mode; it runs only when the user invokes it directly.

This skill is methodology. It does not start a persona.

- **Standalone** (`/test-dev`) — the current session resolves scope, runs the phases, and asks the user when a decision is needed.
- **Loop** — `dev-loop` starts the `tester` persona, which receives scope and commands in its brief, cannot ask the user, and returns the headings in [references/executor-contract.md](references/executor-contract.md).

Read the scope with **fresh eyes**: the input is a diff, never the author's narrative of what they meant. An agent that did not write the code spots the untested branch the author's mental model skips over — which is the entire reason this stage is separate from `implement-dev`.

## The boundary — test code only

This skill is **strictly read-only with respect to production behavior**. Writable: unit and e2e test files, their dedicated fixtures/factories/page objects, test-only helpers and mocks no production code imports, and test-only configuration (`jest.e2e.config.ts`, test-only `make` targets).

Not writable, even when a newly added test fails because of it: application source, production configuration, migrations, schema, infrastructure-as-code, and `AGENTS.md` / `CLAUDE.md` / `README.md`.

**When a legitimate test fails because production code is wrong, do not fix it.** Record it as a finding — file:line, the test path, observed vs expected in one sentence — with a sequential `TEST-NNN` id, leave the test red, and continue to the next gap. If leaving it red blocks the rest of the suite (it hangs, or corrupts shared state), skip it with the framework's standard mechanism annotated with a comment pointing at the suspected defect, and record it the same way. Never weaken an assertion to make it pass.

Two more rules survive from the same instinct: add tests against the **public/exported surface** (internal helpers get exercised through it), and **never relax an existing test** — a gap is closed by a new assertion, not a looser old one.

Repository `AGENTS.md` / `CLAUDE.md` constraints — coverage policy, mock policy, allowed dependencies, layout — override anything in this skill. For each language in scope (`resolve-scope.sh` lists them), read its rules skill at `$HOME/.agents/skills/<name>/SKILL.md` (`go-best-practices` for Go, `typescript-best-practices` for TypeScript); its test-layout and assertion rules apply to the tests you write.

## Determine scope

The **caller** resolves scope in git terms before the executor runs; a loop executor never re-derives it from conversation. Default: the diff between the current branch and `main` (or `origin/main`), including uncommitted and unstaged edits. On `main`, only staged and unstaged edits.

Overrides: "the latest commit" → `HEAD`; "uncommitted changes" → `git diff HEAD` plus untracked; "this file" → that file; "the whole codebase" → the entire tree.

`$HOME/.agents/scripts/resolve-scope.sh {branch|head|uncommitted|all}` returns the diff range, absolute changed-file paths, and languages as JSON. State the decided scope in one sentence.

An `implement-dev` report may be passed as an **intent hint only** — scope is always the git diff. Keeping the brief lean is what preserves the fresh-eyes advantage.

## Prepare

1. **Verification commands** — from the caller brief, else `$HOME/.agents/scripts/detect-commands.sh`, filling any `null` from `AGENTS.md` / `CLAUDE.md` / `README.md` prose. A missing required command is `blocked` with `## Decision Needed` (loop) or a question (standalone).
2. **E2E layout** — locate where e2e tests live; the `Makefile`, `package.json` scripts, and `AGENTS.md` name the command. No e2e suite at all → skip Phase 2 with a one-line justification.

Every test this skill writes or keeps follows `$HOME/.agents/skills/principle-test-behavior-not-implementation/SKILL.md`: it fails when the behavior breaks and survives a change of internals. Read it before Phase 1.

## Phase 1 — Unit test gaps

Target: every public function in the in-scope files has at least one happy-path test, plus tests for the obvious edge cases its body implies.

## Phase 2 — E2E test gaps

Target: every in-scope change that crosses a system boundary (HTTP route, DB write, external IO, queue consumer, UI flow) has at least one e2e test covering it end-to-end. E2E verifies integration — do not duplicate unit-level branch coverage here.

When the project has a verification skill with a feature map (`.agents/skills/verify-*/features/`), read the feature files the scope touches first. Their user entry points and observable end states are the cases an e2e test should cover; a mapped entry point with no e2e test is a gap. The map is input, not something to edit.

If the project has no e2e harness, skip this phase and note it in the summary.

## Finish

Run the full lint + unit (+ e2e) suites once more. Every previously-green test must still be green — if one broke, the most recent test-code change is the suspect, so revert that rather than touching production code. If reverting does not restore it, return `failed` (loop) or surface it (standalone).

Newly added tests that surfaced suspected defects may legitimately stay red or skipped. They do not block completion; they are the headline of the report.

**The return is the deliverable** — no file artifact exists to fall back on. So one rule outranks brevity in both the executor return and the chat summary: the `## Findings` list is carried **verbatim**, never summarised or dropped, and `pass-with-suspected-defects` never auto-proceeds to a next stage.
