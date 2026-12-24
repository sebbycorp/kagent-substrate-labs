#!/usr/bin/env bash
# Ask release-writer to turn three conventional commit subjects into release notes.
set -euo pipefail
cd "$(dirname "$0")"
source ./lib.sh

sid="${1:-${SKILL_SESSION_ID:-}}"
if [[ -z "$sid" && -f .session-id-skill ]]; then sid=$(cat .session-id-skill); fi
if [[ -z "$sid" ]]; then
  fail "usage: ./invoke-notes.sh <SESSION_ID>"
  exit 1
fi

task="Turn these commit subjects into release notes. feat: add checkpoint API. fix: correct revision digest. docs: update install guide."
step "Invoke Session $sid with commit subjects"
run kagent agent invoke --session "$sid" --task "$task"
