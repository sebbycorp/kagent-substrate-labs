#!/usr/bin/env bash
# Shared helpers for the Lesson 4 demo scripts. Source this file; do not run it.
# Set DEMO_PLAIN=1 to turn colors off (for logs or CI).
# Lesson 4 only looks: nothing here edits the WorkerPool, the Harness, or any Session.

NS="${NS:-kagent}"
ATESPACE="${ATESPACE:-kagent}"
AGENT="my-first-agent"
HARNESS="my-first-harness"
POOL="kagent-default"
SANDBOXCONFIG="${SANDBOXCONFIG:-gvisor-default}"
EGRESS_NS="${EGRESS_NS:-ate-system}"
EGRESS_DEPLOY="${EGRESS_DEPLOY:-atenet-egress}"
EGRESS_CONTAINER="${EGRESS_CONTAINER:-agentgateway}"
ATE_VERSION="${ATE_VERSION:-v1.1.0}"
L1_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../01-declare-the-agent" && pwd)"
L2_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../02-templates" && pwd)"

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

ready_status() {
  kubectl get agent "$AGENT" -n "$NS" \
    -o jsonpath='{range .status.conditions[?(@.type=="Ready")]}{.status}{end}' 2>/dev/null
}

harness_pool()     { kubectl get harness "$HARNESS" -n "$NS" -o jsonpath='{.spec.substrate.workerPoolRef.name}' 2>/dev/null; }
harness_snapshot() { kubectl get harness "$HARNESS" -n "$NS" -o jsonpath='{.spec.substrate.snapshotPolicy.location}' 2>/dev/null; }

# kubectl-ate: the plugin binary is kubectl-ate; "kubectl ate" finds it on PATH.
ate_installed() { command -v kubectl-ate >/dev/null 2>&1; }
ate_version()   { kubectl-ate --version 2>/dev/null | head -1; }

# Pick the Session this lesson looks at, same rule as the lab README:
# LAB_SESSION_ID, else BETA_SESSION_ID, else NEW_SESSION_ID, else SESSION_ID,
# else the ids the earlier lessons saved on disk.
lab_session_id() {
  local id="${LAB_SESSION_ID:-${BETA_SESSION_ID:-${NEW_SESSION_ID:-${SESSION_ID:-}}}}"
  [[ -z "$id" && -f "$L2_DIR/.session-id-beta" ]] && id=$(cat "$L2_DIR/.session-id-beta")
  [[ -z "$id" && -f "$L2_DIR/.session-id-alpha" ]] && id=$(cat "$L2_DIR/.session-id-alpha")
  [[ -z "$id" && -f "$L1_DIR/.session-id" ]] && id=$(cat "$L1_DIR/.session-id")
  printf '%s' "$id"
}

# Actor rows from kubectl ate get actors --atespace <atespace>, as a table.
actors_table() { kubectl ate get actors --atespace "$ATESPACE" 2>&1; }

# One Actor's row, matched on NAME == session-<id>. Empty if not listed.
actor_row() { actors_table | awk -v n="session-$1" '$2 == n'; }
