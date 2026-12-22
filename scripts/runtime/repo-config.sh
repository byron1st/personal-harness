#!/usr/bin/env bash
# Per-repository harness settings, kept in the repository's local git config.
#
#   repo-config.sh get [dir]
#       Prints JSON. Never infers anything: a value that is not recorded is null.
#       {"git":bool,"configured":bool,"missing":[...],"repo_type":..,"user_name":..,
#        "user_email":..,"gitlab_username":..,"gitlab_reviewers":..,
#        "design_owner_path":..}
#
#   repo-config.sh set --type work|personal --name NAME --email EMAIL \
#                      [--gitlab-username USER] [--gitlab-reviewers a,b] [dir]
#       Writes the values to the repository's local git config. A work repository
#       needs --gitlab-username; --gitlab-reviewers may be empty.
#
#   repo-config.sh set-design-owner PATH [dir]
#       Records the local checkout of the repository that owns this system's
#       verify-design skill. Machine-specific, so it is never committed. Optional:
#       it never counts toward "configured".
#
# Keys: harness.repoType, user.name, user.email, harness.gitlabUsername,
#       harness.gitlabReviewers, harness.designOwnerPath (all --local).
# Requires: git, jq
set -euo pipefail

die() { echo "repo-config: $*" >&2; exit 2; }

local_get() { git -C "$1" config --local --get "$2" 2>/dev/null || true; }

cmd_get() {
  local dir="${1:-.}"
  if ! git -C "$dir" rev-parse --git-dir >/dev/null 2>&1; then
    jq -n '{git:false, configured:false, missing:["git repository"]}'
    return 0
  fi
  local type name email gl_user gl_rev design_owner
  type=$(local_get "$dir" harness.repoType)
  name=$(local_get "$dir" user.name)
  email=$(local_get "$dir" user.email)
  gl_user=$(local_get "$dir" harness.gitlabUsername)
  gl_rev=$(local_get "$dir" harness.gitlabReviewers)
  design_owner=$(local_get "$dir" harness.designOwnerPath)

  local missing=()
  [[ "$type" == "work" || "$type" == "personal" ]] || missing+=("harness.repoType")
  [[ -n "$name" ]] || missing+=("user.name")
  [[ -n "$email" ]] || missing+=("user.email")
  if [[ "$type" == "work" ]]; then
    [[ -n "$gl_user" ]] || missing+=("harness.gitlabUsername")
    git -C "$dir" config --local --get harness.gitlabReviewers >/dev/null 2>&1 || missing+=("harness.gitlabReviewers")
  fi

  local missing_json="[]"
  if (( ${#missing[@]} > 0 )); then
    missing_json=$(printf '%s\n' "${missing[@]}" | jq -R . | jq -s .)
  fi

  jq -n \
    --arg type "$type" --arg name "$name" --arg email "$email" \
    --arg gl_user "$gl_user" --arg gl_rev "$gl_rev" --arg design_owner "$design_owner" \
    --argjson missing "$missing_json" '
    def nn: if . == "" then null else . end;
    {git:true, configured:($missing|length==0), missing:$missing,
     repo_type:($type|nn), user_name:($name|nn), user_email:($email|nn),
     gitlab_username:($gl_user|nn), gitlab_reviewers:($gl_rev|nn),
     design_owner_path:($design_owner|nn)}'
}

cmd_set() {
  local type="" name="" email="" gl_user="" gl_rev="" gl_rev_set=0 dir="."
  while (( $# > 0 )); do
    case "$1" in
      --type) type="${2:-}"; shift 2 ;;
      --name) name="${2:-}"; shift 2 ;;
      --email) email="${2:-}"; shift 2 ;;
      --gitlab-username) gl_user="${2:-}"; shift 2 ;;
      --gitlab-reviewers) gl_rev="${2:-}"; gl_rev_set=1; shift 2 ;;
      -*) die "unknown flag: $1" ;;
      *) dir="$1"; shift ;;
    esac
  done
  git -C "$dir" rev-parse --git-dir >/dev/null 2>&1 || die "not a git repository: $dir"
  [[ "$type" == "work" || "$type" == "personal" ]] || die "--type must be work or personal"
  [[ -n "$name" ]] || die "--name is required"
  [[ "$email" == *@* ]] || die "--email must be an email address"
  if [[ "$type" == "work" ]]; then
    [[ -n "$gl_user" ]] || die "a work repository needs --gitlab-username"
  fi

  git -C "$dir" config --local harness.repoType "$type"
  git -C "$dir" config --local user.name "$name"
  git -C "$dir" config --local user.email "$email"
  if [[ "$type" == "work" ]]; then
    git -C "$dir" config --local harness.gitlabUsername "$gl_user"
    git -C "$dir" config --local harness.gitlabReviewers "$gl_rev"
  else
    git -C "$dir" config --local --unset harness.gitlabUsername 2>/dev/null || true
    git -C "$dir" config --local --unset harness.gitlabReviewers 2>/dev/null || true
    (( gl_rev_set == 0 )) || echo "repo-config: --gitlab-reviewers ignored for a personal repository" >&2
  fi
  cmd_get "$dir"
}

cmd_set_design_owner() {
  local path="${1:-}" dir="${2:-.}"
  [[ -n "$path" ]] || die "set-design-owner needs PATH"
  git -C "$dir" rev-parse --git-dir >/dev/null 2>&1 || die "not a git repository: $dir"
  git -C "$path" rev-parse --git-dir >/dev/null 2>&1 || die "owner path is not a git repository: $path"
  compgen -G "$path/.agents/skills/verify-design-*/SKILL.md" >/dev/null || die "no .agents/skills/verify-design-*/SKILL.md under $path"
  git -C "$dir" config --local harness.designOwnerPath "$(cd "$path" && pwd -P)"
  cmd_get "$dir"
}

case "${1:-}" in
  get) shift; cmd_get "$@" ;;
  set) shift; cmd_set "$@" ;;
  set-design-owner) shift; cmd_set_design_owner "$@" ;;
  *) die "usage: repo-config.sh get [dir] | set --type work|personal --name N --email E [--gitlab-username U] [--gitlab-reviewers a,b] [dir] | set-design-owner PATH [dir]" ;;
esac
