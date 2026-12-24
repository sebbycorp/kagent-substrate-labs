#!/usr/bin/env bash
# Clean up all OSS course resources created in Lessons 1–18.
# Deletes Sessions first, then Agents, AgentTemplates, ConfigMap, EgressPolicy,
# SandboxTemplate, course Harnesses, and embedding ModelConfig.
# Leaves kagent-default, SandboxConfig, kagent-tool-server, and the kagent install in place.
#
# Usage:
#   ./cleanup-course.sh --dry-run   preview every delete without changing the cluster
#   ./cleanup-course.sh             interactive confirmation, then delete
#   ./cleanup-course.sh --yes       delete without prompting
set -euo pipefail
cd "$(dirname "$0")"
source ./lib.sh

dry_run=0
assume_yes=0
for arg in "$@"; do
  case "$arg" in
    --dry-run) dry_run=1 ;;
    --yes|-y)  assume_yes=1 ;;
    -h|--help)
      sed -n '2,10p' "$0"
      exit 0
      ;;
    *)
      fail "Unknown flag: $arg (use --dry-run or --yes)"
      exit 1
      ;;
  esac
done

if [[ $dry_run -eq 0 && $assume_yes -eq 0 ]]; then
  printf 'This deletes all OSS course Sessions, Agents, templates, policies, and course Harnesses in namespace %s.\n' "$NS"
  printf 'It leaves %s, SandboxConfig, kagent-tool-server, and the kagent install untouched.\n' "$POOL"
  printf 'Continue? [y/N] '
  read -r ans
  [[ "$ans" == "y" || "$ans" == "Y" ]] || { say "Aborted."; exit 0; }
fi

do_del() {
  if [[ $dry_run -eq 1 ]]; then
    printf '  %s[dry-run]%s %s\n' "$C_DIM" "$C_OFF" "$*"
  else
    run "$@"
  fi
}

step "1. Deleting Sessions for all course Agents (Sessions before Agents)"
sessions_json="$(kagent agent session list -o json 2>/dev/null || echo '{"sessions":[]}')"
deleted_sessions=0
for agent in "${COURSE_AGENTS[@]}"; do
  mapfile -t sids < <(printf '%s' "$sessions_json" | jq -r --arg agent "$agent" '.sessions[]? | select(.agent.ref.name == $agent) | .id')
  for sid in "${sids[@]}"; do
    [[ -n "$sid" ]] || continue
    do_del kagent agent session delete "$sid"
    deleted_sessions=$((deleted_sessions + 1))
  done
done
ok "processed $deleted_sessions Session(s)"
[[ $dry_run -eq 0 ]] && rm -f "$SESSION_FILE"

step "2. Deleting course Agents"
do_del kubectl delete agent -n "$NS" "${COURSE_AGENTS[@]}" --ignore-not-found

step "3. Deleting course AgentTemplates"
do_del kubectl delete agenttemplate -n "$NS" "${COURSE_TEMPLATES[@]}" --ignore-not-found

step "4. Deleting course ConfigMap, EgressPolicy, SandboxTemplate, Harnesses, and ModelConfig"
do_del kubectl delete configmap course-prompts -n "$NS" --ignore-not-found
do_del kubectl delete egresspolicy github-api -n "$NS" --ignore-not-found
do_del kubectl delete sandboxtemplate python -n "$NS" --ignore-not-found
do_del kubectl delete harness my-first-harness memory-harness -n "$NS" --ignore-not-found
do_del kubectl delete modelconfig embedding-model-config -n "$NS" --ignore-not-found

step "5. Confirming platform install stays in place"
if exists workerpool "$POOL"; then
  ok "workerpool/$POOL left in place"
else
  warn "workerpool/$POOL not present in $NS"
fi

if [[ $dry_run -eq 1 ]]; then
  ok "Dry-run complete. Re-run without --dry-run to delete course resources."
else
  ok "OSS course cleanup complete. kagent-default and the kagent install remain in place."
fi
