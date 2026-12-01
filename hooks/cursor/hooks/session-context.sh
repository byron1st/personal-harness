#!/usr/bin/env bash
# sessionStart hook: inject this repository's recorded harness settings plus
# the global harness instructions as session-scoped context. Never infers the
# repo type; unrecorded settings tell the agent to ask the user.
#
# Two differences from the Claude variant:
#   1. sessionStart has no `cwd`; the repo root comes from `workspace_roots[0]`.
#   2. Cursor has no user-global instructions file. `~/.cursor/AGENTS.md` is
#      installed by apply-to-cursor.sh and Cursor never reads it — this hook
#      does, and appends it to additional_context. That is what gives Cursor
#      the equivalent of ~/.claude/CLAUDE.md.
#
# Reads settings through ~/.agents/scripts/repo-config.sh.
# Requires: jq, git
set -euo pipefail

input=$(cat)
cwd=$(echo "$input" | jq -r '.workspace_roots[0] // ""')

global_instructions=""
if [[ -f "$HOME/.cursor/AGENTS.md" ]]; then
  global_instructions=$(cat "$HOME/.cursor/AGENTS.md")
fi

emit() {
  jq -n --arg ctx "$1" '{additional_context:$ctx}'
}

if [[ -z "$cwd" ]]; then
  # No workspace: repository settings do not apply, but the global
  # instructions still apply.
  [[ -n "$global_instructions" ]] && emit "$global_instructions"
  exit 0
fi

branch=""
if git -C "$cwd" rev-parse --git-dir >/dev/null 2>&1; then
  branch=$(git -C "$cwd" branch --show-current 2>/dev/null || echo "")
fi

settings=$("$HOME/.agents/scripts/repo-config.sh" get "$cwd" 2>/dev/null || echo '{"git":false,"configured":false,"missing":["repo-config.sh"]}')
is_git=$(echo "$settings" | jq -r '.git')
configured=$(echo "$settings" | jq -r '.configured')
repo_type=$(echo "$settings" | jq -r '.repo_type // "unknown"')

if [[ "$configured" == "true" ]]; then
  identity=$(echo "$settings" | jq -r '"\(.user_name) <\(.user_email)>"')
  gitlab=""
  if [[ "$repo_type" == "work" ]]; then
    gitlab=$(echo "$settings" | jq -r '"\n- GitLab username: \(.gitlab_username)\n- GitLab default reviewers: \(.gitlab_reviewers // "none")"')
  fi
  context="Repository settings (from this repository's local git config):
- repo_type: ${repo_type}
- commit identity: ${identity}
- branch: ${branch:-<none>}${gitlab}

Follow the ${repo_type} path when committing or opening a PR/MR. Do not push unless the user asks or a PR/MR is being opened."
elif [[ "$is_git" == "true" ]]; then
  missing=$(echo "$settings" | jq -r '.missing | join(", ")')
  context="Repository settings: not configured (missing: ${missing}).
Do not infer whether this is a work or personal repository. Before the first commit, or anything else that depends on the repository type, ask the user once for: repository type (work or personal), git user.name, user.email, and for work also their GitLab username and default reviewers. Record the answers with:
  \$HOME/.agents/scripts/repo-config.sh set --type <work|personal> --name <name> --email <email> [--gitlab-username <user> --gitlab-reviewers <a,b>]"
else
  context="Not a git repository. Repository settings do not apply; if something needs the repository type, ask the user instead of inferring it."
fi

if [[ -n "$global_instructions" ]]; then
  context="${context}

---

${global_instructions}"
fi

emit "$context"
