# Lab 12: context and structured output

Give an Agent a JSON Schema output and check that its reply is a JSON object with only the keys the schema allows.

Compaction (`spec.kagent.compaction`) is a Harness setting. This lab does not enable it, because a short Session will not cross a useful compaction threshold.

## Prerequisites

The kagent OSS 1.1.0 cluster and `my-first-harness` from Lab 1.

From this folder:

```bash
./preflight.sh
```

## Steps

### 1. Apply `structured-answer` and wait for Ready

```bash
kubectl apply -f agenttemplate.yaml
kubectl apply -f agent.yaml
kubectl wait agent/structured-answer -n kagent --for=condition=Ready --timeout=5m
./conditions.sh
```

### 2. Create a Session and ask

```bash
export SCHEMA_SESSION_ID=$(kagent agent session create --agent structured-answer -o json | jq -r '.session.id')
kagent agent invoke --session "$SCHEMA_SESSION_ID" --task "What is 7 times 6?"
```

`./new-session.sh` creates the Session and records its id for `./reset.sh`. `./ask.sh "What is 7 times 6?"` invokes `$SCHEMA_SESSION_ID`, pretty-prints the JSON, and checks the schema constraints.

## Verify

The reply should be a JSON object with an integer `answer` (`42`), a string `explanation`, and no other keys (`additionalProperties: false`).

```bash
./verify.sh
./verify.sh --chat
```

If the reply is not valid JSON, see [troubleshooting.md](troubleshooting.md).

## Reset

```bash
./reset.sh
unset SCHEMA_SESSION_ID
```

This removes the `structured-answer` resources and the Sessions this lab created. It supports `--check` and `--keep-sessions`.

Next: [Lab 13. Schedules](../13-schedules/)
