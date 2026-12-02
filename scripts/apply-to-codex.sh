#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=install-shared.sh
source "${SCRIPT_DIR}/install-shared.sh"

CODEX_AGENTS_SOURCE_DIR="${SCRIPT_DIR}/../agents/codex"
RUNTIME_SCRIPTS_SOURCE_DIR="${SCRIPT_DIR}/runtime"

CODEX_HOME="${HOME}/.codex"
CODEX_AGENTS_DIR="${CODEX_HOME}/agents"
CODEX_HOOKS_DIR="${CODEX_HOME}/hooks"
CODEX_HOOKS_FILE="${CODEX_HOME}/hooks.json"

mkdir -p "${CODEX_AGENTS_DIR}" "${HOME}/.codex/skills"

install_shared_scripts "${RUNTIME_SCRIPTS_SOURCE_DIR}"
remove_platform_harness_skills "${HOME}/.codex/skills"
skills_count=$(count_shared_skills)
scripts_count=$(count_shared_scripts)

codex_agents_status="✗ source not found"
codex_agents_count=0

if [[ -d "${CODEX_AGENTS_SOURCE_DIR}" ]]; then
  find "${CODEX_AGENTS_DIR}" -maxdepth 1 -mindepth 1 -exec rm -rf {} +
  find "${CODEX_AGENTS_SOURCE_DIR}" -maxdepth 1 -mindepth 1 -name "*.toml" -exec cp -f {} "${CODEX_AGENTS_DIR}/" \;
  codex_agents_count=$(find "${CODEX_AGENTS_DIR}" -maxdepth 1 -mindepth 1 -name "*.toml" | wc -l | tr -d ' ')
  codex_agents_status="✓ installed"
fi

# The harness ships no hooks; drop the ones earlier installs added.
remove_retired_hooks "${CODEX_HOOKS_DIR}" "${CODEX_HOOKS_FILE}"

echo "Codex harness applied:"
echo "  Shared skills:       ${skills_count} directories in ${HOME}/.agents/skills"
echo "  Codex skills dir:    harness names removed from ${HOME}/.codex/skills (native ~/.agents/skills)"
echo "  Shared runtime scripts: ${scripts_count} files in ${HOME}/.agents/scripts"
echo "  Codex custom agents: ${codex_agents_count} files installed to ${CODEX_AGENTS_DIR} (${codex_agents_status})"
echo "  Codex hooks:         none (retired harness hooks removed)"
echo ""
