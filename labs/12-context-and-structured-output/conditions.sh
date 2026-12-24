#!/usr/bin/env bash
# Show structured-answer conditions and revision digests.
set -uo pipefail
cd "$(dirname "$0")"
source ./lib.sh

step "Agent/$AGENT conditions"
conditions | sed 's/^/  /'
step "Revisions"
revisions | sed 's/^/  /'
