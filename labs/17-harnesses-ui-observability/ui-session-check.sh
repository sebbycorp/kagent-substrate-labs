#!/usr/bin/env bash
# Lesson 17 Demo 2: List Sessions from the CLI to prove a UI chat creates the same Session object.
set -uo pipefail
cd "$(dirname "$0")"
source ./lib.sh

step "Listing Sessions visible from the CLI (namespace: $NS)"
if kagent get session -n "$NS" 2>/dev/null; then
  echo
  ok "Any chat you just sent in kagent dashboard appears here as a regular Session."
else
  warn "kagent get session did not return rows; trying kubectl get sessions..."
  run_cmd kubectl get sessions -n "$NS" || true
fi
