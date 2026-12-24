#!/usr/bin/env bash
# Sanity-check release-notes/scripts/group.sh locally before publishing the skill image.
set -euo pipefail
cd "$(dirname "$0")"
source ./lib.sh

step "Write three sample commit subjects to /tmp/commits.txt"
cmd "printf 'feat: add checkpoint API\nfix: correct revision digest\ndocs: update install guide\n' > /tmp/commits.txt"
printf 'feat: add checkpoint API
fix: correct revision digest
docs: update install guide
' > /tmp/commits.txt

step "Run release-notes/scripts/group.sh locally"
out=$(bash release-notes/scripts/group.sh /tmp/commits.txt)
printf '%s
' "$out"

for h in "### Added" "### Fixed" "### Changed"; do
  if printf '%s
' "$out" | grep -qF "$h"; then
    ok "found $h"
  else
    fail "missing $h in script output"
    exit 1
  fi
done
