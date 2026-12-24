#!/usr/bin/env bash
# Lesson 0b preflight. Run before you hit record. Read-only: it changes nothing.
set -uo pipefail
cd "$(dirname "$0")"
source ./lib.sh
rc=0

step "Tools"
for t in docker kind kubectl jq curl; do
  if command -v "$t" >/dev/null 2>&1; then ok "$t found"; else fail "$t is not on PATH"; rc=1; fi
done

step "Docker"
if docker info >/dev/null 2>&1; then
  ok "Docker daemon is running"
  mem=$(docker info --format '{{.MemTotal}}' 2>/dev/null || echo 0)
  cpu=$(docker info --format '{{.NCPU}}' 2>/dev/null || echo 0)
  if [[ "$mem" =~ ^[0-9]+$ && "$mem" -gt 0 ]]; then
    gib=$(( mem / 1024 / 1024 / 1024 ))
    if (( gib >= 6 )); then ok "Docker memory: ${gib} GiB"; else warn "Docker memory: ${gib} GiB. Give Docker at least 6 GiB for kind plus kagent."; fi
  fi
  if [[ "$cpu" =~ ^[0-9]+$ && "$cpu" -gt 0 ]]; then
    if (( cpu >= 2 )); then ok "Docker CPUs: $cpu"; else warn "Docker CPUs: $cpu. Two or more is more comfortable."; fi
  fi
else
  fail "Cannot reach the Docker daemon. Start Docker (or your container runtime) first."
  rc=1
fi

step "kind"
if command -v kind >/dev/null 2>&1; then
  say "  $(kind version 2>/dev/null)"
  if cluster_exists; then warn "kind cluster '$CLUSTER' already exists. Run ./reset.sh for a clean take."; else ok "no kind cluster named '$CLUSTER'"; fi
fi

step "kagent CLI"
v=$(cli_version)
if [[ -z "$v" ]]; then
  ok "kagent CLI not installed yet. The demo installs $KAGENT_VERSION."
elif [[ "v$v" == "$KAGENT_VERSION" ]]; then
  ok "kagent CLI $v"
else
  warn "kagent CLI is $v, not ${KAGENT_VERSION#v}. The demo installs $KAGENT_VERSION."
fi

step "Model provider key"
if [[ -n "${OPENAI_API_KEY:-}" ]]; then
  ok "OPENAI_API_KEY is set (value not shown)"
else
  fail "OPENAI_API_KEY is not set. Export it before kagent install."
  rc=1
fi

echo
if [[ $rc -eq 0 ]]; then ok "Preflight passed."; else fail "Preflight found problems above."; fi
exit $rc
