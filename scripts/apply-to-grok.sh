#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=install-shared.sh
source "${SCRIPT_DIR}/install-shared.sh"

AGENTS_SOURCE_DIR="${SCRIPT_DIR}/../agents/grok"
RUNTIME_SCRIPTS_SOURCE_DIR="${SCRIPT_DIR}/runtime"

GROK_HOME="${HOME}/.grok"
AGENTS_DIR="${GROK_HOME}/agents"
HOOKS_DIR="${GROK_HOME}/hooks"
GROK_CONFIG="${GROK_HOME}/config.toml"

mkdir -p "${AGENTS_DIR}" "${HOME}/.grok/skills"

install_shared_scripts "${RUNTIME_SCRIPTS_SOURCE_DIR}"
remove_platform_harness_skills "${HOME}/.grok/skills"
skills_count=$(count_shared_skills)
scripts_count=$(count_shared_scripts)

agents_status="✗ source not found"
agents_count=0

if [[ -d "${AGENTS_SOURCE_DIR}" ]]; then
  find "${AGENTS_DIR}" -maxdepth 1 -mindepth 1 -exec rm -rf {} +
  find "${AGENTS_SOURCE_DIR}" -maxdepth 1 -mindepth 1 -name "*.md" -exec cp -f {} "${AGENTS_DIR}/" \;
  agents_count=$(find "${AGENTS_DIR}" -maxdepth 1 -mindepth 1 -name "*.md" | wc -l | tr -d ' ')
  agents_status="✓ installed"
fi

# The harness ships no hooks; drop the ones earlier installs added. Other tools share
# ~/.grok/hooks, so only harness-owned files go.
rm -f "${HOOKS_DIR}/harness.json"
remove_retired_hooks "${HOOKS_DIR}"

# If grok inspect is available and user-tier scan misses ~/.agents/skills,
# add [skills] paths only when that key is absent. Native scan + paths = double load.
skills_paths_status="skipped (grok inspect not available or native scan present)"
if command -v grok >/dev/null 2>&1; then
  inspect_out="$(grok inspect 2>/dev/null || true)"
  if [[ -n "${inspect_out}" ]]; then
    if printf '%s' "${inspect_out}" | rg -q "${HOME}/.agents/skills"; then
      skills_paths_status="native scan sees ~/.agents/skills — not adding [skills] paths"
    else
      mkdir -p "${GROK_HOME}"
      if [[ -f "${GROK_CONFIG}" ]] && rg -q '^\[skills\]' "${GROK_CONFIG}"; then
        skills_paths_status="~/.grok/config.toml already has [skills] — left unchanged"
      else
        {
          [[ -f "${GROK_CONFIG}" ]] && cat "${GROK_CONFIG}"
          printf '\n[skills]\npaths = ["~/.agents/skills"]\n'
        } > "${GROK_CONFIG}.tmp"
        mv "${GROK_CONFIG}.tmp" "${GROK_CONFIG}"
        skills_paths_status="added [skills] paths = [\"~/.agents/skills\"] (inspect did not list it)"
      fi
    fi
  fi
fi

echo "Grok Build harness applied:"
echo "  Shared skills:            ${skills_count} directories in ${HOME}/.agents/skills"
echo "  Grok skills dir:          harness names removed from ${HOME}/.grok/skills (native ~/.agents/skills)"
echo "  Shared runtime scripts:   ${scripts_count} files in ${HOME}/.agents/scripts"
echo "  Grok agents:            ${agents_count} files installed to ${AGENTS_DIR} (${agents_status})"
echo "  Grok hooks:             none (retired harness hooks removed)"
echo "  Grok [skills] paths:    ${skills_paths_status}"
echo ""
echo "Required one-time config (installer cannot set this for you):"
echo "  In ~/.grok/config.toml set [compat.claude] and [compat.cursor] cells to false"
echo "  (skills, rules, agents, mcps, hooks, sessions) so pure Grok paths are used."
echo "  Session habits: start plan-dev, dev-mode, and dev-loop sessions on claude-sonnet-5-6 / medium (tier S); fallback grok-4.7 / medium."
echo ""
