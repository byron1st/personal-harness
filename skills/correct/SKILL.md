---
name: correct
description: Find the mistakes agents keep repeating in this repository and make each one impossible. Tries architecture first, then types, then a lint or check whose error names the fix, then a test, and writes instruction-file rules last. Proves each new check fails on a real past mistake. Use for /correct, when the user corrects a mistake an instruction-file rule already covers, or when learn-from-manual-edits or a run's trail shows the same correction twice.
disable-model-invocation: true
---

# Correct

The user keeps correcting agents in this repository for the same mistakes. Change the repository so the next agent cannot make them. This skill is `principle-encode-lessons-in-structure` run as a procedure.

Assume every contributor is an agent that sees only the files it opened, copies the nearest example, and takes the shortest path that compiles. Design the repository so a change that looks right from one file is right for the whole repository.

**The instruction file** in this skill is the repository's root agent instruction file: `CLAUDE.md` when it exists and holds its own rules, `AGENTS.md` when it exists and `CLAUDE.md` only imports it (`@AGENTS.md`) or is absent. `learn-from-manual-edits` writes to the same file.

## Find the mistake classes

Read the record first, then group the mistakes into classes. A class counts once it has happened twice.

- Recent commits and reverts, especially `fix:` commits that undo an agent's earlier change, and the commit bodies: the decision blocks (Accepts and their basis) and the lines for defects fixed during a run. A `Recurring class` that a `fix-dev` return named already counts as twice.
- Review comments on PRs or MRs (`gh` for personal repositories, `glab` for work; `$HOME/.agents/scripts/repo-config.sh get` says which).
- The instruction file, above all its `## Conventions Learned from Manual Edits` section: a convention that had to be learned twice is a class that prose did not stop.
- Code comments that explain a workaround, and any run directory a stopped run left under `$(git rev-parse --absolute-git-dir)/dev-mode/` (its LOOP file's ARs and fix rounds).

## Fix each class at the highest level that works

1. **Eliminate it with architecture.** Give each piece of state one owner and each task one supported way. Hide internals so the wrong import fails. Replace hand-synced lists with one source of truth. Delete old ways and dead code an agent would copy.
2. **Enforce it with types** so the bad state cannot be written. When bad code still compiles, add a lint or check whose error names the file, type, or function to use instead. When the pattern is already common, fail only when a change adds more of it.
3. **Test the behavior.** Fix or delete any test that still passes when the behavior it checks breaks, or that fails when only the internals change (`principle-test-behavior-not-implementation`).
4. **Write an instruction-file rule last,** only for judgment calls. Nothing fails when an agent skips it.

## Fix and prove

Fix the most frequent classes now, one commit each, through `commit-code` (`refactor:`, `ci:`, or `test:` prefix as fits), on a branch of its own when you start on the default branch. Push or open a PR or MR only when the request asked for it.

- **Prove each new check fails on a real past mistake.** Check out the commit that made the mistake in a scratch worktree (`git worktree add`), run the check there, and keep its failing output for the reply. A check that never failed on a real mistake is unproven.
- **Run it where the gates already run.** Wire each check into the Makefile target or `package.json` script that CI and the local gates call (`lint`, `test`), so `$HOME/.agents/scripts/detect-commands.sh` finds it and every `implement-dev`, `fix-dev`, and `test-dev` run enforces it from then on.
- **Exceptions** go on the offending line with a reason and an expiry date, and need the user's approval. Ask for it in the reply; never add an exception on your own.

## Keep the rule table

Keep a `## Enforced Rules` table in the instruction file that pairs each rule with what enforces it (architecture, type, the lint or check by name, the test by name, or "instruction only"). When a class moves up from a learned convention to a check, replace the convention's bullet with the table row; one rule lives in one place.

When the user corrects you, fix the mistake and add the rule. When the rule was already there and nothing enforces it, that is a repeat: fix it at the highest level in the same change. Drop a rule once its mistake can no longer happen.

**Reply:** each class with its evidence (commits, comments, convention entries), the level you picked and why a higher level did not work, each check's failing output on the past mistake, the commits, and any exception waiting for the user's approval.
