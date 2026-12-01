---
name: commit-code
description: "Commit current changes. Open a PR/MR only when asked (including 'request-merge'). Dirty tree + PR request: commit first, then create/update."
---

# Commit Code

Commit the current modified files. Open a PR/MR **only** when the invocation asks for one — never ask about a PR/MR after a commit-only run, and never infer one from the branch being ahead of `main`.

| Signal | Open PR/MR? |
| --- | --- |
| `request-merge`, PR 열어, open a PR, create a PR, MR 열어, open an MR, create an MR, open a pull request, 머지 요청, 커밋하고 PR, commit and open a PR | yes |
| omitted, Commit it, `/commit-code`, 커밋해, 커밋해줘 | no |

An utterance both asking for and forbidding a PR/MR → ask. Pushing without a PR/MR is still fine when the user clearly asked to push; that is not a PR/MR.

## Repository type

Take it from the SessionStart hook's context: `repo_type: work` or `repo_type: personal`. **Do not reclassify from the origin URL inside this skill.** If the session context is missing, classify the repository the same way the hook does: **work** when `git remote get-url origin` contains `$WORK_GITLAB_HOST`, **personal** otherwise (including no origin or an unset `$WORK_GITLAB_HOST`). Say which one you used. Subagents and hosts that ignore SessionStart output never receive the context, so its absence is not an error.

## Flow

1. **Dirty tree** (staged or unstaged changes) → commit, below. **Clean tree + commit-only** → report there is nothing to commit and stop.
2. After committing — or when skipping the commit because the tree was already clean — a PR/MR intent reads [references/pr-mr.md](references/pr-mr.md) and follows it. That path implies push. On a commit-only run, do not open `pr-mr.md`, `personal.md`, or `work.md` at all.
3. Commit-only: after the docs-drift check, push **only** if the user clearly asked to push.

## Commit

**Verify the committer identity first** — work repositories commit as `$WORK_GIT_EMAIL` / `$WORK_GIT_NAME`, personal ones as `$PERSONAL_GIT_EMAIL` / `$PERSONAL_GIT_NAME`.

**Work repositories only**: extract the Jira ticket from the branch name via `[A-Z]+-[0-9]+`. If it cannot be extracted, ask for it.

Stage all modified files, staged and unstaged, **except** binaries accidentally built for testing.

Title format: `{PREFIX}: {title}`, where `{PREFIX}` is one of `feat`, `fix`, `refactor`, `test`, `ci`, `chore`. With a Jira ticket: `{PREFIX}: [{TICKET}] {title}`. The title is one concise line, **always starting lowercase**, with no trailing period.

**Never add `Co-Authored-By`.**

**Body.** When the caller hands over a run summary (the `hwi-mode` playbooks do), put it in the commit body: what changed and why, red flags, plan divergence, one line per acceptance criterion with its evidence, and the decisions made without the user (Accepts with their basis, `[ASSUMED]` plan decisions, mode upgrades, in-session stages). Keep it to what a reader of `git log` needs; never link into the run directory, which is deleted after the commit. Without a summary, write a body only when the title cannot carry the why.

## Documentation drift check

After a successful commit and before any push or PR/MR, run a **read-only** check of the commit (e.g. `git show HEAD^..HEAD`) against the repository's documentation — `AGENTS.md`, legacy `CLAUDE.md` when present, `README.md`, and affected documents under `docs/`. Skip `docs/agents/`: anything there is a copied run record, not documentation to keep in sync. Compare the committed code, configuration, commands, interfaces, and behavior with what those documents claim.

**Change nothing.** Do not modify, stage, amend, or create documentation as part of this check.

Then report one of three outcomes:

- No update needed — say so.
- An update appears necessary — state that no files were changed, then list each likely document with a concise description of what is now stale or missing (setup or execution commands, configuration and environment variables, public API or CLI behavior, architecture and flow descriptions, developer instructions).
- Evidence insufficient to judge — label the document a manual-review candidate rather than claiming it needs an update.
