#!/usr/bin/env bash
# Rehearsal run of the Lesson 4 lab. Not for the live take: type the commands yourself.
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

step "Demo 1 · Read the sandbox class off the pool"
./pool-class.sh
pause

step "Demo 2 · Invoke once, then read the egress log"
export LAB_SESSION_ID=$(./session-id.sh) || exit 1
cmd 'export LAB_SESSION_ID=$(./session-id.sh)'
say "$LAB_SESSION_ID"
./invoke.sh
./egress-log.sh --since
./conditions.sh
pause

./verify.sh
printf '\n%sLeave the pool on gVisor for Lesson 5.%s\n' "$C_DIM" "$C_OFF"
