#!/usr/bin/env bash
# Rehearsal run of the Lesson 15 lab. Not for the live take: type the commands yourself.
#
#   ./demo.sh          run every step, pausing for Enter between steps
#   ./demo.sh --auto   run every step without pausing
set -uo pipefail
cd "$(dirname "$0")"
source ./lib.sh
auto=0; [[ "${1:-}" == "--auto" ]] && auto=1
pause() { [[ $auto -eq 1 ]] && return; printf '\n%s[Enter] next step%s ' "$C_DIM" "$C_OFF"; read -r _; }

./preflight.sh || { fail "fix preflight first"; exit 1; }
pause

step "Demo 1 · Apply the grant and read both conditions"
./apply-grant.sh
pause
./conditions.sh
pause

step "Demo 2 · Break the grant on purpose"
./break-grant.sh
pause
./restore-grant.sh
pause

step "Demo 3 · Check the grant"
./verify.sh
pause
./egress-log.sh

printf '\n%sLeave github-reader in place, or clean up with ./reset.sh. Lesson 18 deletes the Agents this half of the course created.%s\n' "$C_DIM" "$C_OFF"
