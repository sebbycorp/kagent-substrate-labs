#!/usr/bin/env bash
# Shared helpers for the Lesson 0b setup scripts. Source this file; do not run it.
# Set DEMO_PLAIN=1 to turn colors off (for logs or CI).

CLUSTER="${CLUSTER:-kagent}"
NODE_IMAGE="${NODE_IMAGE:-kindest/node:v1.37.0}"
KAGENT_VERSION="${KAGENT_VERSION:-v1.1.0}"
NS="${NS:-kagent}"
POOL="kagent-default"

if [[ -t 1 && -z "${DEMO_PLAIN:-}" ]]; then
  C_PURPLE=$'\033[38;5;99m'; C_GREEN=$'\033[38;5;35m'; C_RED=$'\033[38;5;167m'
  C_DIM=$'\033[2m'; C_BOLD=$'\033[1m'; C_OFF=$'\033[0m'
else
  C_PURPLE=''; C_GREEN=''; C_RED=''; C_DIM=''; C_BOLD=''; C_OFF=''
fi

say()  { printf '%s\n' "$*"; }
step() { printf '\n%s▸ %s%s\n' "$C_PURPLE$C_BOLD" "$*" "$C_OFF"; }
ok()   { printf '  %s✓%s %s\n' "$C_GREEN" "$C_OFF" "$*"; }
warn() { printf '  %s!%s %s\n' "$C_RED" "$C_OFF" "$*"; }
fail() { printf '  %s✗%s %s\n' "$C_RED" "$C_OFF" "$*"; }
cmd()  { printf '%s$%s %s\n' "$C_PURPLE" "$C_OFF" "$*"; }
run()  { cmd "$*"; "$@"; }

# Version reported by the kagent CLI on PATH, without the leading v. Empty if unknown.
cli_version() {
  command -v kagent >/dev/null 2>&1 || return 0
  kagent version 2>/dev/null | sed -n 's/.*"kagent_version": *"\([^"]*\)".*/\1/p' | head -1
}

cluster_exists() {
  command -v kind >/dev/null 2>&1 && kind get clusters 2>/dev/null | grep -qx "$CLUSTER"
}
