#!/usr/bin/env bash
# Shared skill/script install helpers sourced by apply-to.sh and apply-to-{claude,codex,grok}.sh.
# Harness-owned skill names only — never wipe ~/.agents/skills or a platform skills dir.
# install_shared_skills is called only from apply-to.sh (once per invocation).

HARNESS_SKILLS=(
  chat-summary
  cnc-view-authoring
  cnc-view-reconstruction
  commit-code
  correct
  create-design-verification-skill
  create-verification-skill
  dev-loop
  figure-it-out
  fix-dev
  go-best-practices
  humanize-korean
  dev-mode
  implement-dev
  learn-from-manual-edits
  library-docs
  loki-log-search
  maintain-design-verification-skill
  maintain-verification-skill
  mutation-test
  plan-dev
  principle-attack-the-premise
  principle-boundary-discipline
  principle-encode-lessons-in-structure
  principle-exhaust-the-design-space
  principle-explain-the-number
  principle-fix-root-causes
  principle-foundational-thinking
  principle-fresh-eyes-judge
  principle-guard-the-context-window
  principle-migrate-callers-then-delete-legacy-apis
  principle-minimize-reader-load
  principle-model-the-domain
  principle-never-block-on-the-human
  principle-prove-it-works
  principle-redesign-from-first-principles
  principle-separate-before-serializing-shared-state
  principle-sequence-verifiable-units
  principle-simplicity-first
  principle-subtract-before-you-add
  principle-surgical-changes
  principle-test-behavior-not-implementation
  principle-type-system-discipline
  reflect
  review-code
  setup-harness
  setup-initial-repo
  spec-creator
  test-dev
  typescript-best-practices
  unslop
)

# Removed from the harness. Deleted from install targets so old copies stop loading.
RETIRED_SKILLS=(
  application-research-sync
  notion-cli
  notion-daily-briefing
)

# Hook scripts earlier installs placed in each host's hooks dir. The harness ships no
# hooks now; remove_retired_hooks deletes these copies and their config entries.
RETIRED_HOOKS=(
  session-context.sh
  enforce-rg.sh
  enforce-fd.sh
  auto-format.sh
  git-identity-guard.sh
)

CLAUDE_SCRIPT_ALLOWS=(
  'Bash($HOME/.agents/scripts/detect-commands.sh *)'
  'Bash($HOME/.agents/scripts/resolve-scope.sh *)'
  'Bash($HOME/.agents/scripts/repo-config.sh *)'
)

# A skill hidden from automatic loading needs both switches: the SKILL.md frontmatter
# key (Claude Code, Grok Build) and agents/openai.yaml (Codex). One without the other
# hides it on some hosts only, so a mismatch stops the install.
check_invocation_policy() {
  local repo_skills="$1" name fm flag yaml bad=0
  for name in "${HARNESS_SKILLS[@]}"; do
    fm="$(awk 'NR==1&&/^---$/{f=1;next} f&&/^---$/{exit} f' "${repo_skills}/${name}/SKILL.md")"
    flag=0; yaml=0
    printf '%s\n' "${fm}" | rg -q '^disable-model-invocation: true$' && flag=1
    [[ -f "${repo_skills}/${name}/agents/openai.yaml" ]] && rg -q 'allow_implicit_invocation: false' "${repo_skills}/${name}/agents/openai.yaml" && yaml=1
    if [[ "${flag}" != "${yaml}" ]]; then
      echo "Error: ${name}: disable-model-invocation (${flag}) and agents/openai.yaml allow_implicit_invocation: false (${yaml}) disagree" >&2
      bad=1
    fi
  done
  return "${bad}"
}

install_shared_skills() {
  local repo_skills="$1"
  local dest="${HOME}/.agents/skills"
  mkdir -p "${dest}"
  if [[ ! -d "${repo_skills}" ]]; then
    echo "Error: shared skills directory not found at ${repo_skills}" >&2
    return 1
  fi
  check_invocation_policy "${repo_skills}" || return 1
  local name
  for name in "${RETIRED_SKILLS[@]}"; do
    rm -rf "${dest}/${name}"
  done
  for name in "${HARNESS_SKILLS[@]}"; do
    rm -rf "${dest}/${name}"
    if [[ -d "${repo_skills}/${name}" ]]; then
      cp -R "${repo_skills}/${name}" "${dest}/${name}"
    else
      echo "Error: missing repo skill ${repo_skills}/${name}" >&2
      return 1
    fi
  done
  # reflect edits the harness source, never an installed copy; this is how it finds the checkout.
  (cd "${repo_skills}/.." && pwd) > "${HOME}/.agents/harness-source"
}

# The harness no longer ships a Cursor variant. Earlier installs put the personas in this
# harness-owned plugin folder; delete it so the old copies stop loading.
remove_retired_cursor_plugin() {
  rm -rf "${HOME}/.cursor/plugins/local/personal-harness"
}

install_shared_scripts() {
  local src="$1"
  local dest="${HOME}/.agents/scripts"
  mkdir -p "${dest}"
  if [[ ! -d "${src}" ]]; then
    echo "Error: runtime scripts directory not found at ${src}" >&2
    return 1
  fi
  find "${dest}" -maxdepth 1 -mindepth 1 -exec rm -rf {} +
  find "${src}" -maxdepth 1 -mindepth 1 -exec cp -rp {} "${dest}/" \;
}

remove_platform_harness_skills() {
  local dir="$1"
  [[ -d "${dir}" ]] || return 0
  local name
  for name in "${HARNESS_SKILLS[@]}" "${RETIRED_SKILLS[@]}"; do
    rm -rf "${dir}/${name}"
  done
}

link_claude_harness_skills() {
  local claude_skills="${HOME}/.claude/skills"
  local agents_skills="${HOME}/.agents/skills"
  mkdir -p "${claude_skills}"
  local name
  for name in "${RETIRED_SKILLS[@]}"; do
    rm -rf "${claude_skills}/${name}"
  done
  for name in "${HARNESS_SKILLS[@]}"; do
    local link="${claude_skills}/${name}"
    local target="${agents_skills}/${name}"
    rm -rf "${link}"
    if [[ -d "${target}" ]]; then
      ln -s "${target}" "${link}"
    fi
  done
}

# remove_retired_hooks HOOKS_DIR [CONFIG_FILE]
# Deletes RETIRED_HOOKS from HOOKS_DIR (and the dir itself once empty), then drops every
# hook entry in CONFIG_FILE (Claude settings.json or Codex hooks.json) whose command
# runs one of them. Other hooks in the file are kept. A hooks.json left empty is deleted.
remove_retired_hooks() {
  local hooks_dir="$1" config="${2:-}" name
  for name in "${RETIRED_HOOKS[@]}"; do
    rm -f "${hooks_dir}/${name}"
  done
  rmdir "${hooks_dir}" 2>/dev/null || true
  [[ -n "${config}" && -f "${config}" ]] || return 0
  local tmp
  tmp=$(mktemp)
  jq --argjson retired "$(printf '%s\n' "${RETIRED_HOOKS[@]}" | jq -R . | jq -s .)" '
    def retired: (.command // "") | (split("/") | last) as $f | ($retired | index($f)) != null;
    if (.hooks | type) == "object" then
      .hooks |= (
        with_entries(.value |= (
          map(.hooks |= map(select(retired | not)))
          | map(select((.hooks | length) > 0))
        ))
        | with_entries(select((.value | length) > 0))
      )
      | if (.hooks | length) == 0 then del(.hooks) else . end
    else . end
  ' "${config}" > "${tmp}"
  if [[ "$(basename "${config}")" == "hooks.json" && "$(jq -c . "${tmp}")" == "{}" ]]; then
    rm -f "${config}" "${tmp}"
  else
    mv "${tmp}" "${config}"
  fi
}

append_claude_script_allows() {
  local settings="${HOME}/.claude/settings.json"
  [[ -f "${settings}" ]] || echo '{}' > "${settings}"
  local tmp
  tmp=$(mktemp)
  # Append missing entries. Do not replace the allow array (jq * does).
  jq --argjson entries "$(printf '%s\n' "${CLAUDE_SCRIPT_ALLOWS[@]}" | jq -R . | jq -s .)" '
    .permissions = (.permissions // {})
    | .permissions.allow = (
        (.permissions.allow // []) as $a
        | $a + ($entries - $a)
      )
  ' "${settings}" > "${tmp}"
  mv "${tmp}" "${settings}"
}

count_shared_skills() {
  local dest="${HOME}/.agents/skills"
  local n=0 name
  for name in "${HARNESS_SKILLS[@]}"; do
    if [[ -d "${dest}/${name}" ]]; then
      n=$((n + 1))
    fi
  done
  printf '%s' "${n}"
}

count_shared_scripts() {
  local dest="${HOME}/.agents/scripts"
  if [[ ! -d "${dest}" ]]; then
    printf '0'
    return
  fi
  find "${dest}" -maxdepth 1 -mindepth 1 -type f | wc -l | tr -d ' '
}
