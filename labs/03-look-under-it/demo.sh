#!/usr/bin/env bash
# Rehearsal run of the Lesson 3 lab. Not for the live take: type the commands yourself.
#
#   ./demo.sh          run every step, pausing for Enter between steps
#   ./demo.sh --auto   run every step without pausing
set -uo pipefail
cd "$(dirname "$0")"
source ./lib.sh
auto=0; [[ "${1:-}" == "--auto" ]] && auto=1
pause() { [[ $auto -eq 1 ]] && return; printf '\n%s[Enter] next step%s' "$C_DIM" "$C_OFF"; read -r _; }

./preflight.sh || { fail "fix preflight first"; exit 1; }
pause

step "Demo 1 · Read the where off the Harness"
export LAB_SESSION_ID=$(./session-id.sh) || exit 1
cmd 'export LAB_SESSION_ID=$(./session-id.sh)'
say "$LAB_SESSION_ID"
./harness.sh
pause

step "Demo 2 · Read the pool and its Worker Pod"
./pool.sh
pause

step "Demo 3 · Find your Session's Actor with kubectl-ate"
./install-ate.sh || exit 1
./actors.sh --all
pause

./verify.sh
printf '\n%sLeave my-first-agent and your Sessions as they are for Lesson 4.%s\n' "$C_DIM" "$C_OFF"
