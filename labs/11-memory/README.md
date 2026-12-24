# Lab 11: long-term memory

Save one fact in one Session, then ask for it from a new Session that never saw the first conversation.

## Prerequisites

The kagent OSS 1.1.0 cluster, plus PostgreSQL with the pgvector extension, `config.database.vectorEnabled=true`, and an embedding model your provider serves. The database that `kagent install` deploys does not include pgvector, so it cannot store memories.

The setup steps are in [Agent memory](https://kagent.dev/docs/kagent/latest/features/agents/agent-memory/). Do them before the commands below. That page shows the Helm values that point kagent at a pgvector database and turn on `vectorEnabled`; save them as `kagent-memory-values.yaml` in this folder. Keep the Helm upgrade on chart `1.1.0`:

```bash
helm upgrade kagent \
  oci://ghcr.io/kagent-dev/kagent/helm/kagent \
  --version 1.1.0 \
  --namespace kagent --timeout 10m --reuse-values \
  -f kagent-memory-values.yaml
```

Use the OpenAI embedding model only when `default-model-config` is OpenAI. Otherwise create an embedding ModelConfig for the provider you installed.

Check the database from this folder:

```bash
./preflight.sh; echo "exit=$?"
./db-check.sh
```

- Exit `0`: the database can store memories. Run the lab.
- Exit `2`: the database cannot store memories. Read the manifests and the expected output below, but do not apply anything.
- Exit `1`: fix the tools or the cluster first.

## Steps

### 1. Create the memory Agent

```bash
kubectl apply -f embedding-model.yaml
kubectl apply -f harness.yaml
kubectl apply -f agenttemplate.yaml
kubectl apply -f agent.yaml
kubectl wait agent/memory-agent -n kagent --for=condition=Ready --timeout=5m
kubectl get agent,harness -n kagent
```

`./apply-memory.sh` applies the same four files and waits. It refuses to run when the database cannot store memories, unless you pass `--force`.

### 2. Save a fact, then ask a new Session

```bash
export MEMORY_SESSION_A=$(kagent agent session create --agent memory-agent -o json | jq -r '.session.id')
kagent agent invoke --session "$MEMORY_SESSION_A" --task "Remember that I deploy to the staging cluster on Fridays."
export MEMORY_SESSION_B=$(kagent agent session create --agent memory-agent -o json | jq -r '.session.id')
kagent agent invoke --session "$MEMORY_SESSION_B" --task "When do I deploy to staging?"
```

`./session-a.sh` and `./session-b.sh` run the same steps and save the ids in `.lesson11-state/`.

## Verify

The second reply should say Friday. That Session never saw the first conversation.

```bash
./verify.sh
```

There is no `kagent` CLI for listing memories. The controller serves `MemoryService` over gRPC, so the lab stops at the two-Session check. If Session B does not know the fact, see [troubleshooting.md](troubleshooting.md).

## Reset

```bash
./reset.sh
unset MEMORY_SESSION_A MEMORY_SESSION_B
```

This deletes `memory-agent`, its AgentTemplate, `memory-harness`, `embedding-model-config`, and the Sessions this lab created. `--check` shows the state; `--keep-sessions` and `--keep-models` keep those. It never touches `my-first-harness` or earlier Sessions.

Leave `my-first-harness` unchanged. Lab 18 deletes the Agents this half of the course created.

Next: [Lab 12. Context and structured output](../12-context-and-structured-output/)
