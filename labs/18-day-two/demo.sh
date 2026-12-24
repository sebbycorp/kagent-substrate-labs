#!/usr/bin/env bash
# Rehearsal run of the Lesson 18 lab. Not for the live take: type the commands yourself.
#
#   ./demo.sh                 run every step, pausing for Enter (dry-runs cleanup)
#   ./demo.sh --auto          run every step without pausing (dry-runs cleanup)
#   ./demo.sh --with-cleanup  actually run ./cleanup-course.sh --yes at the end
set -uo pipefail
cd "$(dirname "$0")"
source ./lib.sh

auto=0
with_cleanup=0
for arg in "$@"; do
  case "$arg" in
    --auto)         auto=1 ;;
    --with-cleanup) with_cleanup=1 ;;
  esac
done

pause() { [[ $auto -eq 1 ]] && return; printf '\n%s[Enter] next step%s ' "$C_DIM" "$C_OFF"; read -r _; }

./preflight.sh || { fail "fix preflight first"; exit 1; }
pause

step "Demo 1 · Create a Session, seed CEDAR-18, edit the template, and upgrade"
./create-and-seed.sh
pause
./apply-and-upgrade.sh
pause

step "Demo 2 · Verify the upgraded Session and clean up the OSS course"
./verify.sh
pause
./cleanup-course.sh --dry-run

if [[ $with_cleanup -eq 1 ]]; then
  pause
  ./cleanup-course.sh --yes
else
  printf '\n%sRehearsal stopped after --dry-run so your course resources stay ready for the live take.%s\n' "$C_DIM" "$C_OFF"
  printf '%sRun ./cleanup-course.sh when you are ready to tear down the OSS course.%s\n' "$C_DIM" "$C_OFF"
fi
