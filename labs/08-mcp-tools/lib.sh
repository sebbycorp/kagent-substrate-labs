#!/usr/bin/env bash
# Shared helpers for Lesson 8 (08-mcp-tools) Ghostty demo scripts.
set -euo pipefail

NS="${KAGENT_NAMESPACE:-kagent}"
AGENT_NAME="${AGENT_NAME:-cluster-reader}"
TEMPLATE_NAME="${TEMPLATE_NAME:-cluster-reader}"
MCP_SERVER="${MCP_SERVER:-kagent-tool-server}"
HARNESS_NAME="${HARNESS_NAME:-my-first-harness}"
MODEL_CONFIG="${MODEL_CONFIG:-default-model-config}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SESSION_FILE="${SCRIPT_DIR}/.tool-session-id"

if [[ "${DEMO_PLAIN:-0}" == "1" || ! -t 1 ]]; then
  C_RESET=""; C_BOLD=""; C_PURPLE=""; C_GREEN=""; C_RED=""; C_YELLOW=""; C_DIM=""
else
  C_RESET=$'\033[0m'
  C_BOLD=$'\033[1m'
  C_PURPLE=$'\033[38;5;93m'
  C_GREEN=$'\033[32m'
  C_RED=$'\033[31m'
  C_YELLOW=$'\033[33m'
  C_DIM=$'\033[2m'
fi

step() { printf "\n%s==>%s %s%s%s\n" "$C_PURPLE" "$C_RESET" "$C_BOLD" "$*" "$C_RESET"; }
ok()   { printf "%s[ok]%s %s\n" "$C_GREEN" "$C_RESET" "$*"; }
warn() { printf "%s[warn]%s %s\n" "$C_YELLOW" "$C_RESET" "$*" >&2; }
die()  { printf "%s[fail]%s %s\n" "$C_RED" "$C_RESET" "$*" >&2; exit 1; }

need_cmd() {
  command -v "$1" >/dev/null 2>&1 || die "Required command not found: $1"
}

run_cmd() {
  printf "%s$ %s%s\n" "$C_DIM" "$*" "$C_RESET"
  "$@"
}
