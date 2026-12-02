#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=install-shared.sh
source "${SCRIPT_DIR}/install-shared.sh"

AGENTS_SOURCE_DIR="${SCRIPT_DIR}/../agents/claude"
RUNTIME_SCRIPTS_SOURCE_DIR="${SCRIPT_DIR}/runtime"

CLAUDE_HOME="${HOME}/.claude"
AGENTS_DIR="${CLAUDE_HOME}/agents"
HOOKS_DIR="${CLAUDE_HOME}/hooks"
SETTINGS_FILE="${CLAUDE_HOME}/settings.json"

mkdir -p "${AGENTS_DIR}" "${CLAUDE_HOME}/skills"

install_shared_scripts "${RUNTIME_SCRIPTS_SOURCE_DIR}"
link_claude_harness_skills
skills_count=$(count_shared_skills)
scripts_count=$(count_shared_scripts)

agents_status="✗ source not found"
allow_status="✗ not appended"
agents_count=0

if [[ -d "${AGENTS_SOURCE_DIR}" ]]; then
  find "${AGENTS_DIR}" -maxdepth 1 -mindepth 1 -exec rm -rf {} +
  find "${AGENTS_SOURCE_DIR}" -maxdepth 1 -mindepth 1 -exec cp -r {} "${AGENTS_DIR}/" \;
  agents_count=$(find "${AGENTS_DIR}" -maxdepth 1 -mindepth 1 -type f | wc -l | tr -d ' ')
  agents_status="✓ installed"
fi

# The harness ships no hooks; drop the ones earlier installs added.
remove_retired_hooks "${HOOKS_DIR}" "${SETTINGS_FILE}"

if append_claude_script_allows; then
  allow_status="✓ appended"
fi

echo "Claude harness applied:"
echo "  Shared skills:            ${skills_count} directories in ${HOME}/.agents/skills"
echo "  Claude skill symlinks:    per-skill links in ${CLAUDE_HOME}/skills → ~/.agents/skills"
echo "  Shared runtime scripts:   ${scripts_count} files in ${HOME}/.agents/scripts"
echo "  Claude Code sub-agents:   ${agents_count} files installed to ${AGENTS_DIR} (${agents_status})"
echo "  Claude Code hooks:        none (retired harness hooks removed)"
echo "  Claude script allows:     ${allow_status}"
echo ""
