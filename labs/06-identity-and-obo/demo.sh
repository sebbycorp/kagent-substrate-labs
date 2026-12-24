#!/usr/bin/env bash
# Run the full Lesson 6 Ghostty live demo sequence (Demos 1, 2, and 3).
# Pass --step to pause for Enter between steps during rehearsal/recording.
set -euo pipefail
cd "$(dirname "$0")"

STEP=false
[[ "${1:-}" == "--step" ]] && STEP=true

pause() {
  if [[ "${STEP}" == "true" ]]; then
    read -r -p $'\n[Enter for next step] ' _
  fi
}

echo "=== Demo 1: Alice's token & three destinations ==="
./preflight.sh
pause
scripts/token.sh alice --claims
pause
scripts/ask.sh alice "call all tools" --new
pause
scripts/inspect.sh destinations
pause

echo "=== Demo 2: STS, encrypted caller_token store & egress gateway ==="
scripts/inspect.sh sts
pause
scripts/inspect.sh store
pause
scripts/inspect.sh gateway
pause

echo "=== Demo 3: Same conversation, then Bob & refusal ==="
scripts/ask.sh alice "call whoami_obo"
pause
scripts/ask.sh bob "call all tools" --new
pause
./bob-denied.sh
