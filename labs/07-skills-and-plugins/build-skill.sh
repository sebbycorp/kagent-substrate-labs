#!/usr/bin/env bash
# Build and push the release-notes skill OCI image, then pin its @sha256: digest.
# Source this file (source ./build-skill.sh) to export SKILL_OCI into your shell,
# or run ./build-skill.sh and eval/export the printed SKILL_OCI value.
_l07_is_sourced=0
[[ "${BASH_SOURCE[0]}" != "$0" ]] && _l07_is_sourced=1

_l07_run_build_skill() {
  local dir
  dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
  # shellcheck source=lib.sh
  source "$dir/lib.sh"

  check_repo_var SKILL_REPO "${SKILL_REPO:-}" || return 1
  NODE_ARCH="$(node_arch)"
  if [[ -z "$NODE_ARCH" ]]; then
    fail "could not detect NODE_ARCH from kubectl get nodes"
    return 1
  fi
  export NODE_ARCH

  step "Build and push skill image for linux/$NODE_ARCH"
  run docker buildx build --push --platform "linux/$NODE_ARCH" -t "$SKILL_REPO:1.0.0" "$dir/release-notes" || return 1

  step "Inspect manifest digest"
  local digest
  cmd "docker buildx imagetools inspect --format '{{.Manifest.Digest}}' $SKILL_REPO:1.0.0"
  digest=$(docker buildx imagetools inspect --format '{{.Manifest.Digest}}' "$SKILL_REPO:1.0.0") || return 1

  SKILL_OCI="$SKILL_REPO@$digest"
  export SKILL_OCI
  printf '%s
' "$SKILL_OCI" > "$dir/.skill-oci"

  say "SKILL_OCI=$SKILL_OCI"
  if [[ "$SKILL_OCI" == *"@sha256:"* ]]; then
    ok "digest pinned (@sha256: present)"
  else
    fail "SKILL_OCI does not contain @sha256: — stop and fix before applying"
    return 1
  fi
}

if [[ $_l07_is_sourced -eq 1 ]]; then
  _l07_run_build_skill
else
  set -euo pipefail
  _l07_run_build_skill
  say "  ${C_DIM}Tip: run 'export SKILL_OCI=$(cat .skill-oci)' or 'source ./build-skill.sh' to keep SKILL_OCI in your shell.${C_OFF}"
fi
