#!/usr/bin/env bash
# Ask one Session for the course token. Prints the invoke command first.
#   ./token.sh lesson1   the Session from lesson 1 ($SESSION_ID)
#   ./token.sh alpha     the Session created on the alpha revision ($NEW_SESSION_ID)
#   ./token.sh beta      the Session created on the beta revision ($BETA_SESSION_ID)
# If the variable is not set, the id is read from .session-id-<which>.
set -uo pipefail
cd "$(dirname "$0")"
source ./lib.sh
which_="${1:-}"
case "$which_" in
  lesson1) var=SESSION_ID ;;
  alpha)   var=NEW_SESSION_ID ;;
  beta)    var=BETA_SESSION_ID ;;
  *) echo "usage: ./token.sh lesson1|alpha|beta" >&2; exit 2 ;;
esac
id="${!var:-}"
[[ -z "$id" && -f ".session-id-$which_" ]] && id=$(cat ".session-id-$which_")
if [[ -z "$id" ]]; then fail "$var is not set"; exit 1; fi
cmd "kagent agent invoke --session \"\$$var\" --task \"What is the course token?\""
kagent agent invoke --session "$id" --task "What is the course token?"
