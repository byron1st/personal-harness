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

## Repository settings

Run `$HOME/.agents/scripts/repo-config.sh` `get` first. It reads the repository's local git config: `repo_type` (`work` or `personal`), the commit identity (`user.name`, `user.email`), and for work the GitLab username and default reviewers. Never infer the repository type from the remote, the history, or anything else. Never open `.git/config` to read these: in a linked worktree `.git` is a file, so that path does not exist. When the script cannot run, read each key with `git config --local --get <key>` (`harness.repoType`, `harness.gitlabUsername`, `harness.gitlabReviewers`, `user.name`, `user.email`).

When `configured` is false, ask the user once, in one question, for everything in `missing`: the repository type, `user.name`, `user.email`, and for work also their GitLab username and default reviewers (may be none). Record the answers with `$HOME/.agents/scripts/repo-config.sh` `set --type … --name … --email … [--gitlab-username … --gitlab-reviewers …]`, then continue. Asking here is expected: these are facts about the user that no run can settle, and they are recorded so the question never comes back for this repository.

## Flow

1. **Dirty tree** (staged or unstaged changes) → commit, below. **Clean tree + commit-only** → report there is nothing to commit and stop.
2. After committing — or when skipping the commit because the tree was already clean — a PR/MR intent reads [references/pr-mr.md](references/pr-mr.md) and follows it. That path implies push. On a commit-only run, do not open `pr-mr.md`, `personal.md`, or `work.md` at all.
3. Commit-only: after the docs-drift check, push **only** if the user clearly asked to push.

## Commit

The commit identity is the repository's local `user.name` / `user.email`, recorded with the settings above. Do not override it per commit.

**Work repositories only**: extract the Jira ticket from the branch name via `[A-Z]+-[0-9]+`. If it cannot be extracted, ask for it.

Stage all modified files, staged and unstaged, **except** binaries accidentally built for testing and any change the caller names as waiting for the user. Name what you left out in the report.

Title format: `{PREFIX}: {title}`, where `{PREFIX}` is one of `feat`, `fix`, `refactor`, `test`, `ci`, `chore`. With a Jira ticket: `{PREFIX}: [{TICKET}] {title}`. The title is one concise line, **always starting lowercase**, with no trailing period.

**Never add `Co-Authored-By`.**

**Body.** When the caller hands over a run summary (the `dev-mode` playbooks do), put it in the commit body: what changed and why, red flags, plan divergence, one line per acceptance criterion with its evidence, one line per defect fixed during the run (its kind and file, which is how a later `fix-dev` sees that a kind recurs), and the decisions made without the user (Accepts with their basis, `[ASSUMED]` plan decisions, mode upgrades, in-session stages). Keep it to what a reader of `git log` needs; never link into the run directory, which is deleted after the commit. Without a summary, write a body only when the title cannot carry the why. Write the body under the rules in `$HOME/.agents/skills/unslop/SKILL.md`.

## Documentation drift check

After a successful commit and before any push or PR/MR, run a **read-only** check of the commit (e.g. `git show HEAD^..HEAD`) against the repository's documentation — `AGENTS.md`, legacy `CLAUDE.md` when present, `README.md`, and affected documents under `docs/`. Skip `docs/agents/`: anything there is a copied run record, not documentation to keep in sync. Compare the committed code, configuration, commands, interfaces, and behavior with what those documents claim.

**Change nothing.** Do not modify, stage, amend, or create documentation as part of this check.

Then report one of three outcomes:

- No update needed — say so.
- An update appears necessary — state that no files were changed, then list each likely document with a concise description of what is now stale or missing (setup or execution commands, configuration and environment variables, public API or CLI behavior, architecture and flow descriptions, developer instructions).
- Evidence insufficient to judge — label the document a manual-review candidate rather than claiming it needs an update.
