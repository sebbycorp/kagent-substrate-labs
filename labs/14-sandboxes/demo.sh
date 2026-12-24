#!/usr/bin/env bash
# Lesson 14 rehearsal runner. Pauses for Enter between steps (--auto skips pauses).
# Pass --skip-helm if config.sandboxes.guestImage is already applied on the cluster.
set -euo pipefail
cd "$(dirname "$0")"
source ./lib.sh

AUTO=0
SKIP_HELM=0
for arg in "$@"; do
  case "$arg" in
    --auto) AUTO=1 ;;
    --skip-helm) SKIP_HELM=1 ;;
    *) fail "unknown flag: $arg"; exit 2 ;;
  esac
done

pause() {
  if [[ $AUTO -eq 0 ]]; then
    printf '%s[Enter to continue]%s ' "$C_DIM" "$C_RESET"
    read -r _
  fi
}

step "Demo 1 · Set the guest image on kagent $CHART_VERSION"
run_cmd cat sandbox-values.yaml
pause
if [[ $SKIP_HELM -eq 0 ]]; then
  run_cmd helm upgrade "$RELEASE" "$CHART"     --namespace "$NS" --version "$CHART_VERSION"     --reuse-values -f sandbox-values.yaml --wait
else
  warn "--skip-helm passed: skipping helm upgrade"
fi
pause

step "Demo 1b · Apply sandboxtemplate.yaml and wait for Ready"
run_cmd cat sandboxtemplate.yaml
pause
run_cmd kubectl apply -f sandboxtemplate.yaml
run_cmd kubectl wait "sandboxtemplate/$TEMPLATE" -n "$NS" --for=condition=Ready --timeout=5m
run_cmd kagent sandbox templates
./template-status.sh
pause

step "Demo 2 · Create (with --request-id), exec python --version, and delete"
./run-sandbox.sh --retry
pause

step "Verify"
./verify.sh
