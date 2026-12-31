#!/usr/bin/env bash
# Show or change the model/effort pin of every persona in one tier on one platform.
#
# Usage:
#   tier.sh [--repo PATH] show
#   tier.sh [--repo PATH] set <claude|codex|grok> <T1|T2|T3> <model> <effort>
#
# The repo defaults to the harness checkout recorded in ~/.agents/harness-source.
# A persona's tier comes from its own "Tier: T1 ..." / "Tier: T2 ..." /
# "Tier: T3 ..." line, so the persona files stay the single source of
# truth for both tier and pin. T2-Impl and T2-Review are refused.
set -euo pipefail

repo=""
if [[ "${1:-}" == "--repo" ]]; then
  repo="${2:?--repo needs a path}"; shift 2
fi
if [[ -z "${repo}" ]]; then
  src="${HOME}/.agents/harness-source"
  [[ -f "${src}" ]] || { echo "Error: ${src} missing; pass --repo <harness checkout>" >&2; exit 1; }
  repo="$(cat "${src}")"
fi
[[ -d "${repo}/agents" ]] || { echo "Error: ${repo}/agents not found" >&2; exit 1; }

files_for() {
  case "$1" in
    claude) ls "${repo}"/agents/claude/*.md ;;
    codex)  ls "${repo}"/agents/codex/*.toml ;;
    grok)   ls "${repo}"/agents/grok/*.md ;;
  esac
}

tier_of() { grep -m1 -oE 'Tier: T[123]([^A-Za-z0-9_-]|$)' "$1" | sed -E 's/Tier: (T[123]).*/\1/'; }

pin_of() {  # prints "model<TAB>effort"
  local platform="$1" f="$2"
  if [[ "${platform}" == codex ]]; then
    awk -F' = ' '/^model = /{gsub(/"/,"",$2);m=$2} /^model_reasoning_effort = /{gsub(/"/,"",$2);e=$2} /^developer_instructions/{exit} END{print m"\t"e}' "${f}"
  else
    awk 'NR==1&&/^---$/{fm=1;next} fm&&/^---$/{exit} fm&&/^model:/{sub(/^model: */,"");m=$0} fm&&/^effort:/{sub(/^effort: */,"");e=$0} END{print m"\t"e}' "${f}"
  fi
}

cmd="${1:-show}"
case "${cmd}" in
  show)
    printf 'platform\tagent\ttier\tmodel\teffort\n'
    for p in claude codex grok; do
      for f in $(files_for "${p}"); do
        printf '%s\t%s\t%s\t%s\n' "${p}" "$(basename "${f%.*}")" "$(tier_of "${f}")" "$(pin_of "${p}" "${f}")"
      done
    done
    ;;
  set)
    platform="${2:?platform}"; tier="${3:?tier}"; model="${4:?model}"; effort="${5:?effort}"
    case "${platform}" in claude|codex|grok) ;; *) echo "Error: platform must be claude, codex, or grok" >&2; exit 1;; esac
    case "${tier}" in T1|T2|T3) ;; *) echo "Error: tier must be T1, T2, or T3" >&2; exit 1;; esac
    # Plain ids, plus Grok's name[setting=value,…] form (grok-4.7[fast=false]).
    [[ "${model}" =~ ^[][A-Za-z0-9._:/=,-]+$ ]] || { echo "Error: model '${model}' has characters a model ID never has" >&2; exit 1; }
    case "${platform}:${effort}" in
      claude:low|claude:medium|claude:high|claude:xhigh|claude:max) ;;
      codex:ultra) echo "Error: codex effort 'ultra' adds automatic task delegation that collides with this harness's dispatch" >&2; exit 1 ;;
      codex:low|codex:medium|codex:high|codex:xhigh|codex:max) ;;
      grok:low|grok:medium|grok:high|grok:xhigh) ;;
      *) echo "Error: effort '${effort}' is not valid on ${platform}" >&2; exit 1 ;;
    esac
    n=0
    for f in $(files_for "${platform}"); do
      [[ "$(tier_of "${f}")" == "${tier}" ]] || continue
      tmp="$(mktemp)"
      if [[ "${platform}" == codex ]]; then
        awk -v m="${model}" -v e="${effort}" '
          !done && /^model = /{print "model = \"" m "\""; next}
          !done && /^model_reasoning_effort = /{print "model_reasoning_effort = \"" e "\""; next}
          /^developer_instructions/{done=1} {print}' "${f}" > "${tmp}"
      else
        awk -v m="${model}" -v e="${effort}" '
          NR==1&&/^---$/{fm=1;print;next} fm&&/^---$/{fm=0;print;next}
          fm&&/^model:/{print "model: " m; next} fm&&/^effort:/{print "effort: " e; next} {print}' "${f}" > "${tmp}"
      fi
      mv "${tmp}" "${f}"
      printf 'set %s %s -> %s / %s\n' "${platform}" "$(basename "${f%.*}")" "${model}" "${effort}"
      n=$((n + 1))
    done
    [[ "${n}" -gt 0 ]] || { echo "Error: no ${tier} persona found on ${platform}" >&2; exit 1; }
    ;;
  *) echo "Usage: tier.sh [--repo PATH] show | set <claude|codex|grok> <T1|T2|T3> <model> <effort>" >&2; exit 1 ;;
esac
