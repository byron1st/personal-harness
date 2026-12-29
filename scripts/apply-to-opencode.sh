#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=install-shared.sh
source "${SCRIPT_DIR}/install-shared.sh"

AGENTS_SOURCE_DIR="${SCRIPT_DIR}/../agents/opencode"
PLUGIN_SOURCE_DIR="${SCRIPT_DIR}/../opencode/plugins/harness-tiers"
RUNTIME_SCRIPTS_SOURCE_DIR="${SCRIPT_DIR}/runtime"

OPENCODE_HOME="${XDG_CONFIG_HOME:-${HOME}/.config}/opencode"
AGENTS_DIR="${OPENCODE_HOME}/agents"
PLUGIN_DIR="${OPENCODE_HOME}/plugins/harness-tiers"

# The plugin takes tiers from tiers.json and the persona bodies state their own. A persona
# missing from tiers.json would silently run on the session's model, so a mismatch stops here.
bodies="$(for f in "${AGENTS_SOURCE_DIR}"/*.md; do
  printf '%s %s\n' "$(basename "${f}" .md)" "$(grep -m1 -oE 'Tier: T[12]' "${f}" | sed 's/Tier: //')"
done | LC_ALL=C sort)"
table="$(jq -r '.agents | to_entries[] | "\(.key) \(.value)"' "${PLUGIN_SOURCE_DIR}/tiers.json" | LC_ALL=C sort)"
if [[ "${bodies}" != "${table}" ]]; then
  echo "Error: agents/opencode Tier lines and tiers.json agents disagree:" >&2
  diff <(printf '%s\n' "${bodies}") <(printf '%s\n' "${table}") >&2 || true
  exit 1
fi

install_shared_scripts "${RUNTIME_SCRIPTS_SOURCE_DIR}"

# Your own agents and plugins live in the same folders, so only harness files are replaced.
mkdir -p "${AGENTS_DIR}"
cp -f "${AGENTS_SOURCE_DIR}"/*.md "${AGENTS_DIR}/"
rm -rf "${PLUGIN_DIR}"
mkdir -p "${PLUGIN_DIR}"
cp -f "${PLUGIN_SOURCE_DIR}"/* "${PLUGIN_DIR}/"

echo "OpenCode harness applied (OpenCode V2 only):"
echo "  Shared skills:          $(count_shared_skills) directories in ${HOME}/.agents/skills (read natively)"
echo "  Shared runtime scripts: $(count_shared_scripts) files in ${HOME}/.agents/scripts"
echo "  OpenCode agents:        $(printf '%s\n' "${bodies}" | wc -l | tr -d ' ') files in ${AGENTS_DIR}"
echo "  Tier plugin:            ${PLUGIN_DIR}"
echo ""
