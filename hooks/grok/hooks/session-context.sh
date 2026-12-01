#!/usr/bin/env bash
# SessionStart hook (Grok Build): log this repository's recorded harness settings.
# SessionStart stdout is ignored on Grok — global instructions live in
# ~/.grok/rules/AGENTS.md (installed by apply-to-grok.sh), not via this hook.
#
# Reads settings through ~/.agents/scripts/repo-config.sh.
# Requires: jq, git
set -euo pipefail

input=$(cat)
# Grok SessionStart uses camelCase; accept snake_case fallbacks for safety.
cwd=$(echo "$input" | jq -r '.cwd // .workspaceRoot // .workspace_root // empty')

[[ -n "$cwd" ]] || exit 0

settings=$("$HOME/.agents/scripts/repo-config.sh" get "$cwd" 2>/dev/null || echo '{"git":false,"configured":false}')

# Log only — Grok SessionStart does not inject additionalContext from stdout.
# commit-code reads the same settings itself through repo-config.sh.
echo "[session-context] cwd=${cwd} settings=$(echo "$settings" | jq -c .)" >&2
exit 0
