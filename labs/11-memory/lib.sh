#!/usr/bin/env bash
# Shared helpers for the Lesson 11 (long-term memory) demo scripts. Source this file; do not run it.
# Set DEMO_PLAIN=1 to turn colors off (for logs or CI).
# Nothing here prints Secrets, API keys, or database connection strings.

NS="${NS:-kagent}"
AGENT="memory-agent"
TEMPLATE="memory-agent"
HARNESS="memory-harness"
EMBED_CFG="embedding-model-config"
CHAT_CFG="default-model-config"
STATE_DIR=".lesson11-state"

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

# ---- Database facts -------------------------------------------------------

# The controller ConfigMap holds controller.yaml. Find it by name, then by content.
controller_config() {
  local cm out
  for cm in kagent-controller kagent; do
    out=$(kubectl get configmap "$cm" -n "$NS" -o jsonpath='{.data.controller\.yaml}' 2>/dev/null || true)
    [[ -n "$out" ]] && { printf '%s' "$out"; return 0; }
  done
  kubectl get configmap -n "$NS" -o json 2>/dev/null \
    | jq -r '[.items[] | .data["controller.yaml"] // empty] | .[0] // empty' 2>/dev/null
}

# "true", "false", or "unset" (unset means the chart default, false).
vector_enabled() {
  local cfg v
  cfg=$(controller_config)
  v=$(printf '%s\n' "$cfg" | awk '/^[[:space:]]*vectorEnabled:[[:space:]]*/ { sub(/^[[:space:]]*vectorEnabled:[[:space:]]*/, ""); gsub(/["'"'"' ]/, ""); print; exit }')
  case "$v" in
    true|True|TRUE) echo true ;;
    "") echo unset ;;
    *) echo false ;;
  esac
}

vector_schema() {
  controller_config | awk '/^[[:space:]]*vectorSchema:[[:space:]]*/ { sub(/^[[:space:]]*vectorSchema:[[:space:]]*/, ""); gsub(/["'"'"' ]/, ""); print; exit }'
}

# True if the bundled kagent-postgresql Deployment (from kagent install) exists.
bundled_db_present() {
  kubectl get deployment kagent-postgresql -n "$NS" >/dev/null 2>&1
}

# Try to read pg_extension inside the bundled database. Prints yes, no, or unknown.
# Only reads extension names; never prints credentials.
bundled_pgvector() {
  local out db
  if ! bundled_db_present; then echo unknown; return; fi
  for db in kagent postgres; do
    if out=$(kubectl exec -n "$NS" deployment/kagent-postgresql -c postgresql -- \
          psql --no-psqlrc -U postgres -d "$db" -tAc "SELECT extname FROM pg_extension WHERE extname = 'vector'" 2>/dev/null); then
      if printf '%s' "$out" | grep -q '^vector$'; then echo yes; else echo no; fi
      return
    fi
  done
  echo unknown
}

# Sets DB_MODE to live or slide-first, and fills DB_* facts.
detect_db() {
  DB_BUNDLED=no; bundled_db_present && DB_BUNDLED=yes
  DB_VECTOR_ENABLED=$(vector_enabled)
  DB_VECTOR_SCHEMA=$(vector_schema); DB_VECTOR_SCHEMA="${DB_VECTOR_SCHEMA:-extensions (default)}"
  if [[ "$DB_BUNDLED" == yes ]]; then DB_PGVECTOR=$(bundled_pgvector); else DB_PGVECTOR="unknown (external database)"; fi
  if [[ "$DB_VECTOR_ENABLED" == true && "$DB_PGVECTOR" != no ]]; then
    DB_MODE=live
  else
    DB_MODE=slide-first
  fi
  [[ -n "${LESSON11_MODE:-}" ]] && DB_MODE="$LESSON11_MODE"
}

ready_status() {
  kubectl get agent "$AGENT" -n "$NS" \
    -o jsonpath='{range .status.conditions[?(@.type=="Ready")]}{.status}{end}' 2>/dev/null
}

harness_memory_ref() {
  kubectl get harness "$HARNESS" -n "$NS" -o jsonpath='{.spec.kagent.memory.modelConfigRef.name}' 2>/dev/null
}

save_state() { mkdir -p "$STATE_DIR"; printf '%s\n' "$2" > "$STATE_DIR/$1"; }
load_state() { [[ -f "$STATE_DIR/$1" ]] && cat "$STATE_DIR/$1"; }

slide_first_banner() {
  echo
  warn "SLIDE-FIRST MODE: this install cannot store memories yet."
  say  "    Teach Lesson 11 from the slides and leave every Harness unchanged."
  say  "    Do NOT patch my-first-harness. Do NOT run ./apply-memory.sh."
  say  "    To enable the live lab: external PostgreSQL + CREATE EXTENSION vector +"
  say  "    Helm upgrade with config.database.vectorEnabled=true (Agent memory docs)."
}
