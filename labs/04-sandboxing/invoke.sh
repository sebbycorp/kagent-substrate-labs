#!/usr/bin/env bash
# Lesson 4, demo 2: send one message so the egress gateway logs an allowed call.
# This is the only thing Lesson 4 does that writes: one turn on your Session.
set -uo pipefail
cd "$(dirname "$0")"
source ./lib.sh

id=$(lab_session_id)
if [[ -z "$id" ]]; then fail 'no Session id. export LAB_SESSION_ID=$(./session-id.sh)'; exit 1; fi
date -u +%Y-%m-%dT%H:%M:%SZ > .invoke-start 2>/dev/null || true
step "One turn on Session $id"
run kagent agent invoke --session "$id" --task "What is the course token?"
