#!/usr/bin/env bash
# Hands-off setup of the Lesson 0b lab: kind cluster, kagent v1.1.0 CLI, kagent install.
# For the live recording, type the commands yourself (see README.md). Use this to
# rehearse, or to rebuild the lab quickly between lessons.
#
#   ./setup.sh          create whatever is missing, then verify
#   ./setup.sh --show   print each command before running it
set -uo pipefail
cd "$(dirname "$0")"
source ./lib.sh
show=0; [[ "${1:-}" == "--show" ]] && show=1
do_cmd() { if [[ $show -eq 1 ]]; then run "$@"; else "$@"; fi; }

if [[ -z "${OPENAI_API_KEY:-}" ]]; then
  fail "OPENAI_API_KEY is not set. Export it first."; exit 1
fi

step "kind cluster '$CLUSTER' ($NODE_IMAGE)"
if cluster_exists; then
  ok "already exists, keeping it"
else
  do_cmd kind create cluster --name "$CLUSTER" --image "$NODE_IMAGE" || { fail "kind create cluster failed"; exit 1; }
fi
kubectl config use-context "kind-$CLUSTER" >/dev/null 2>&1 || true

step "kagent CLI $KAGENT_VERSION"
v=$(cli_version)
if [[ "v$v" == "$KAGENT_VERSION" ]]; then
  ok "already $v"
else
  [[ $show -eq 1 ]] && cmd "curl -sL https://kagent.dev/install | bash -s -- --version $KAGENT_VERSION"
  bash -c "curl -sL https://kagent.dev/install | bash -s -- --version $KAGENT_VERSION" || { fail "CLI install failed"; exit 1; }
  hash -r
  v=$(cli_version)
  [[ "v$v" == "$KAGENT_VERSION" ]] && ok "kagent CLI $v" || warn "kagent CLI reports ${v:-unknown}. Check that the new binary is first on PATH."
fi

step "kagent install"
do_cmd kagent install || { fail "kagent install failed"; exit 1; }

./verify.sh
