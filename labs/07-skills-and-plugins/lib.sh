#!/usr/bin/env bash
# Shared helpers for the Lesson 7 demo scripts. Source this file; do not run it.
# Set DEMO_PLAIN=1 to turn colors off (for logs or CI).

NS="${NS:-kagent}"
AGENT="release-writer"
TEMPLATE="release-writer"
HARNESS="my-first-harness"
MODEL_CFG="default-model-config"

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

# Print a command, then run it, so the viewer sees exactly what ran.
run() { cmd "$*"; "$@"; }

need() {
  local missing=0 t
  for t in "$@"; do
    if command -v "$t" >/dev/null 2>&1; then ok "$t found"; else fail "$t is not on PATH"; missing=1; fi
  done
  return $missing
}

node_arch() {
  if [[ -n "${NODE_ARCH:-}" ]]; then
    printf '%s' "$NODE_ARCH"
  else
    kubectl get nodes -o jsonpath='{.items[0].status.nodeInfo.architecture}' 2>/dev/null
  fi
}

ready_status() {
  kubectl get agent "$AGENT" -n "$NS"     -o jsonpath='{range .status.conditions[?(@.type=="Ready")]}{.status}{end}' 2>/dev/null
}

template_mode() {
  local skills plugins
  skills=$(kubectl get agenttemplate "$TEMPLATE" -n "$NS" -o jsonpath='{.spec.skills[0].source.oci}' 2>/dev/null || true)
  plugins=$(kubectl get agenttemplate "$TEMPLATE" -n "$NS" -o jsonpath='{.spec.plugins[0].source.oci}' 2>/dev/null || true)
  if [[ -n "$plugins" ]]; then echo "plugin"
  elif [[ -n "$skills" ]]; then echo "skill"
  else echo "missing"; fi
}

check_repo_var() {
  local name="$1" val="$2"
  if [[ -z "$val" ]]; then
    fail "$name is not set (export $name=ghcr.io/<your-org>/...)"
    return 1
  fi
  if [[ "$val" == *"<your-org>"* ]]; then
    fail "$name still contains placeholder <your-org>: $val"
    return 1
  fi
  if [[ "$val" == localhost* || "$val" == 127.0.0.1* ]]; then
    fail "$name points to localhost ($val); the cluster Worker cannot pull from localhost"
    return 1
  fi
  ok "$name=$val"
}
