---
name: mutation-test
description: Run mutation testing over a git-defined scope and add tests until test efficacy reaches at least 80%, without touching production code. User-invoked only, by typing /mutation-test; no harness step runs it.
disable-model-invocation: true
---

# Mutation Test

Run the project's mutation tool over a git-defined scope and kill LIVED mutants by adding tests. This is the only place mutation testing happens in the harness: `test-dev`, `dev-loop`, and the `dev-mode` playbooks never run it, in any mode. It runs when the user types `/mutation-test`, in the current session, with no persona.

## Scope

Default: the diff between the current branch and `main` (or `origin/main`), including uncommitted edits. Overrides follow the user's words: "the latest commit" → `HEAD`, "uncommitted changes" → `git diff HEAD` plus untracked, "this file" → that file, "the whole codebase" → the entire tree. `$HOME/.agents/scripts/resolve-scope.sh {branch|head|uncommitted|all}` returns the range, the absolute changed-file paths, and the languages as JSON. State the scope in one sentence before running anything.

## Prepare

1. **Commands.** `$HOME/.agents/scripts/detect-commands.sh` returns the `mutation` command with lint, test, and e2e (typically `make test-mutation`). Fill a `null` from `AGENTS.md` / `CLAUDE.md` / `README.md` prose.
2. **No mutation tooling.** Stop and say so. Installing a mutation tool is scope expansion: name the tool that fits the language (gremlins for Go, Stryker for TypeScript, mutmut for Python, cargo-mutants for Rust, PIT for Java) and ask the user whether to add it.
3. **Read** `$HOME/.agents/skills/principle-test-behavior-not-implementation/SKILL.md`. A killing test asserts what callers observe, so it keeps passing when only the internals change.

## The boundary: test code only

Writable: test files, their fixtures, factories, and test-only helpers, and test-only configuration (`stryker.conf.json`, a test-only `make` target). Not writable: application source, production configuration, migrations, schema, infrastructure, and `AGENTS.md` / `CLAUDE.md` / `README.md`. Never relax an existing test to kill a mutant; add the assertion or case that distinguishes the mutation.

## Run

**Goal**: drive test efficacy to at least 80%, then as high as the budget allows. Zero LIVED is infeasible, because equivalent mutants and untestable side effects always remain, so the target is a threshold. When efficacy stalls below 80%, report the residual LIVED list instead of contorting tests to chase the number.

- **Efficacy** is the tool's own score (gremlins "test efficacy", Stryker "mutation score", PIT "mutation coverage"): `KILLED / (KILLED + LIVED)`, excluding EQUIVALENT and ERROR. NO COVERAGE counts as LIVED and is really a missing unit or e2e test: write that test first and re-run.
- **Restrict the run to in-scope paths.** `gremlins unleash ./pkg/...` · `stryker --mutate "src/foo/**/*.ts"` · `mutmut run --paths-to-mutate src/foo/` · `cargo mutants --file src/foo.rs` · `pitest -DtargetClasses=com.example.foo.*`. When the project target takes no path filter, run it whole once, then call the underlying tool directly.
- **A distinguishing test must pass on unmutated code.** When it fails there, the implementation disagrees with its own contract: record a suspected defect with a sequential `TEST-NNN` id (file:line, test path, observed vs expected), leave the test red, and move on. Never fix production code here.
- **Budgets**: uncapped iterations below 80%, at most 3 above it, at most 3 attempts on any single mutant. Stop early when an iteration adds no new killing test.

## Finish

Run lint, unit, and e2e once more; every previously green test must still be green. When one broke, revert the most recent test change.

**Reply:** the scope, starting and final efficacy, LIVED before and after, whether 80% was reached, the tests added (absolute paths), the residual LIVED list (file:line, operator, reason), and every `TEST-NNN` finding verbatim. Suspected defects go to the user as `fix-dev` candidates; this skill does not start a fix.
