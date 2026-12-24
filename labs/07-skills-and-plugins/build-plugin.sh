#!/usr/bin/env bash
# Build and push the release-tools plugin OCI image, then pin its @sha256: digest.
# Source this file (source ./build-plugin.sh) to export PLUGIN_OCI into your shell.
_l07_is_sourced=0
[[ "${BASH_SOURCE[0]}" != "$0" ]] && _l07_is_sourced=1

_l07_run_build_plugin() {
  local dir
  dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
  # shellcheck source=lib.sh
  source "$dir/lib.sh"

  check_repo_var PLUGIN_REPO "${PLUGIN_REPO:-}" || return 1
  NODE_ARCH="$(node_arch)"
  if [[ -z "$NODE_ARCH" ]]; then
    fail "could not detect NODE_ARCH from kubectl get nodes"
    return 1
  fi
  export NODE_ARCH

  step "Build and push plugin image for linux/$NODE_ARCH"
  run docker buildx build --push --platform "linux/$NODE_ARCH" -t "$PLUGIN_REPO:1.0.0" "$dir/release-tools" || return 1

  step "Inspect manifest digest"
  local digest
  cmd "docker buildx imagetools inspect --format '{{.Manifest.Digest}}' $PLUGIN_REPO:1.0.0"
  digest=$(docker buildx imagetools inspect --format '{{.Manifest.Digest}}' "$PLUGIN_REPO:1.0.0") || return 1

  PLUGIN_OCI="$PLUGIN_REPO@$digest"
  export PLUGIN_OCI
  printf '%s
' "$PLUGIN_OCI" > "$dir/.plugin-oci"

  say "PLUGIN_OCI=$PLUGIN_OCI"
  if [[ "$PLUGIN_OCI" == *"@sha256:"* ]]; then
    ok "digest pinned (@sha256: present)"
  else
    fail "PLUGIN_OCI does not contain @sha256: — stop and fix before applying"
    return 1
  fi
}

if [[ $_l07_is_sourced -eq 1 ]]; then
  _l07_run_build_plugin
else
  set -euo pipefail
  _l07_run_build_plugin
  say "  ${C_DIM}Tip: run 'export PLUGIN_OCI=$(cat .plugin-oci)' or 'source ./build-plugin.sh' to keep PLUGIN_OCI in your shell.${C_OFF}"
fi
