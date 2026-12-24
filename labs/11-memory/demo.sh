#!/usr/bin/env bash
# Interactive presenter driver for Lesson 11 (Demos 1, 2, and 3).
# Pass --auto to run all steps without pausing (useful for rehearsal or CI).
# In slide-first mode it stops after Demo 1 and prints what to say on the slides.
set -uo pipefail
cd "$(dirname "$0")"
source ./lib.sh

AUTO=0
[[ "${1:-}" == "--auto" ]] && AUTO=1

pause() {
  [[ $AUTO -eq 1 ]] && return 0
  printf '\n%s[Enter for next step · Ctrl-C to stop]%s ' "$C_DIM" "$C_OFF"
  read -r _
}

step "Demo 1 · What database is your install using?"
./preflight.sh; prc=$?
if [[ $prc -eq 1 ]]; then exit 1; fi
pause
./db-check.sh
pause

if [[ "$(./db-check.sh --quiet)" != live ]]; then
  echo
  say "Slide-first: stop here. Go back to the slides, show slides 8 to 11, and read the expected answer."
  ./verify.sh
  exit 0
fi

step "Demo 2 · Create the memory Agent"
./apply-memory.sh || exit 1
pause
run kubectl get agent,harness -n "$NS"
pause

step "Demo 3 · Save a fact, then ask a new Session"
./session-a.sh || exit 1
pause
./session-b.sh || exit 1
pause

./verify.sh
