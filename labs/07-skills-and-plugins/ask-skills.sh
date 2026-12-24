#!/usr/bin/env bash
# Ask a Session which skills it currently has loaded.
set -euo pipefail
cd "$(dirname "$0")"
source ./lib.sh

sid="${1:-}"
if [[ -z "$sid" ]]; then
  fail "usage: ./ask-skills.sh <SESSION_ID>"
  exit 1
fi

step "Ask Session $sid which skills it has"
run kagent agent invoke --session "$sid" --task "What skills do you have?"
