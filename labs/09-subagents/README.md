# Lab 9: subagents

Give a coordinator Agent two specialists, a researcher and a reviewer. See a handoff keep the Session with the researcher, and see the reviewer answer on a new Session.

## Prerequisites

The kagent OSS 1.1.0 cluster, with `my-first-harness` and `default-model-config` in namespace `kagent`.

From this folder:

```bash
./preflight.sh
```

## Steps

### 1. Apply the specialists, then the coordinator

```bash
cat specialists.yaml
cat coordinator.yaml
kubectl apply -f specialists.yaml
kubectl apply -f coordinator.yaml
kubectl wait agent/incident-coordinator -n kagent --for=condition=Ready --timeout=5m
./conditions.sh
```

### 2. Watch Handoff stick to the Session

```bash
export HANDOFF_SESSION_ID=$(kagent agent session create --agent incident-coordinator -o json | jq -r '.session.id')
kagent agent invoke --session "$HANDOFF_SESSION_ID" --task "The checkout service is returning 503s. Investigate."
kagent agent invoke --session "$HANDOFF_SESSION_ID" --task "Who are you? Answer with just your label."
```

The first reply should be labeled `RESEARCHER:`. The second should be `RESEARCHER`, which shows that `Handoff` keeps the Session with the specialist.

### 3. Reach the reviewer on a new Session

```bash
export REVIEW_SESSION_ID=$(kagent agent session create --agent incident-coordinator -o json | jq -r '.session.id')
kagent agent invoke --session "$REVIEW_SESSION_ID" --task "Review this conclusion: 503s are caused by DNS."
```

Expect a reply labeled `REVIEWER:`.

If the coordinator answered the first turn in its own voice instead of handing off, start a new Session and ask explicitly for evidence to investigate. The researcher's `description` is the routing text.

`./new-session.sh` is a shortcut for the create command that also records the id so `./reset.sh` can delete it.

## Verify

```bash
./verify.sh
./verify.sh --chat
```

`--chat` checks that `RESEARCHER:` sticks across two turns. If a check fails, see [troubleshooting.md](troubleshooting.md).

## Reset

```bash
./reset.sh
unset HANDOFF_SESSION_ID REVIEW_SESSION_ID
```

This deletes `agent/incident-coordinator`, the three `incident-*` AgentTemplates, and Sessions recorded by `./new-session.sh`. It keeps `my-first-harness` and `default-model-config`.

Next: [Lab 10. Human in the loop](../10-human-in-the-loop/)
