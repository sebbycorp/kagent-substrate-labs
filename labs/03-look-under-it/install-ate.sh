#!/usr/bin/env bash
# Check for kubectl-ate, and install the v1.1.0 release if it is missing.
# Same download as the lab README. Installs to /usr/local/bin when that is on
# PATH and writable (or through passwordless sudo); otherwise to ~/.local/bin,
# with no sudo prompt on camera.
#
#   ./install-ate.sh          check, install if missing, then show kubectl ate --help
#   ./install-ate.sh --check  only check; never download
set -uo pipefail
cd "$(dirname "$0")"
source ./lib.sh

step "kubectl-ate"
if ate_installed; then
  ok "kubectl-ate found at $(command -v kubectl-ate)"
  v=$(ate_version); say "  $v"
  case "$v" in
    *"$ATE_VERSION"*) ok "reports $ATE_VERSION" ;;
    *) warn "does not report $ATE_VERSION. The course follows the $ATE_VERSION release." ;;
  esac
else
  warn "kubectl-ate is not on PATH"
  if [[ "${1:-}" == "--check" ]]; then exit 1; fi
  os=$(uname -s | tr '[:upper:]' '[:lower:]')
  arch=$(uname -m | sed 's/x86_64/amd64/; s/aarch64/arm64/')
  url="https://github.com/kagent-dev/substrate/releases/download/$ATE_VERSION/kubectl-ate-$os-$arch"
  tmp=$(mktemp -d)
  run curl -fsSL -o "$tmp/kubectl-ate" "$url" || { fail "download failed: $url"; exit 1; }
  chmod +x "$tmp/kubectl-ate"
  # Pick a directory that is on PATH, so kubectl finds the plugin afterwards.
  on_path() { case ":$PATH:" in *":$1:"*) return 0 ;; *) return 1 ;; esac; }
  dest=""; use_sudo=0
  if on_path /usr/local/bin; then
    if [[ -w /usr/local/bin ]]; then dest=/usr/local/bin
    elif command -v sudo >/dev/null 2>&1 && sudo -n true 2>/dev/null; then dest=/usr/local/bin; use_sudo=1
    fi
  fi
  if [[ -z "$dest" ]]; then
    dest="$HOME/.local/bin"
    mkdir -p "$dest"
    if ! on_path "$dest"; then
      export PATH="$dest:$PATH"
      warn "$dest is not on PATH. Add it to your shell profile: export PATH=\"$dest:\$PATH\""
    fi
  fi
  if [[ "$use_sudo" == 1 ]]; then run sudo mv "$tmp/kubectl-ate" "$dest/kubectl-ate"
  else run mv "$tmp/kubectl-ate" "$dest/kubectl-ate"; fi
  rmdir "$tmp" 2>/dev/null
  hash -r
  ate_installed && ok "installed: $(ate_version)" || { fail "kubectl-ate still not on PATH"; exit 1; }
fi

echo
run kubectl ate --help | sed -n '1,3p'
