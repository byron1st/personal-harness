#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=install-shared.sh
source "${SCRIPT_DIR}/install-shared.sh"

AGENTS_SOURCE_DIR="${SCRIPT_DIR}/../agents/cursor"
RUNTIME_SCRIPTS_SOURCE_DIR="${SCRIPT_DIR}/runtime"

# The Cursor CLI reads subagents only from the open project (.cursor/agents,
# .claude/agents, .grok/agents) and from plugins; ~/.cursor/agents is editor-only.
# A user-local plugin is the one place that reaches every project from the CLI.
PLUGIN_NAME="personal-harness"
PLUGIN_DIR="${HOME}/.cursor/plugins/local/${PLUGIN_NAME}"
AGENTS_DIR="${PLUGIN_DIR}/agents"

install_shared_scripts "${RUNTIME_SCRIPTS_SOURCE_DIR}"
skills_count=$(count_shared_skills)
scripts_count=$(count_shared_scripts)

agents_status="✗ source not found"
agents_count=0

if [[ -d "${AGENTS_SOURCE_DIR}" ]]; then
  # The plugin folder belongs to the harness, so it is rebuilt from scratch.
  rm -rf "${PLUGIN_DIR}"
  mkdir -p "${PLUGIN_DIR}/.cursor-plugin" "${AGENTS_DIR}"
  cat > "${PLUGIN_DIR}/.cursor-plugin/plugin.json" <<EOF
{
  "name": "${PLUGIN_NAME}",
  "description": "personal-harness persona subagents"
}
EOF
  find "${AGENTS_SOURCE_DIR}" -maxdepth 1 -mindepth 1 -name "*.md" -exec cp -f {} "${AGENTS_DIR}/" \;
  agents_count=$(find "${AGENTS_DIR}" -maxdepth 1 -mindepth 1 -name "*.md" | wc -l | tr -d ' ')
  agents_status="✓ installed"
fi

echo "Cursor CLI harness applied:"
echo "  Shared skills:          ${skills_count} directories in ${HOME}/.agents/skills (read natively)"
echo "  Shared runtime scripts: ${scripts_count} files in ${HOME}/.agents/scripts"
echo "  Cursor agents:          ${agents_count} files installed to ${AGENTS_DIR} (${agents_status})"
echo ""
echo "Notes:"
echo "  Every persona runs as 'inherit' (Cursor forces it for plugin subagents), so all"
echo "  personas use the session model; pick it when you start cursor-agent."
echo "  Restart cursor-agent to pick up the plugin."
echo ""
