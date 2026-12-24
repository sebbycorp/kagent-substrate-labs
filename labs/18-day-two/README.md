# Lab 18: day-two Sessions

Create a Session, change the Agent's prompt, confirm the old Session stays on its revision, then upgrade that Session and confirm its history survives. This lab closes the OSS course with the full cleanup.

## Prerequisites

The kagent OSS 1.1.0 cluster and a Ready `my-first-agent`. If Lab 2 left the beta prompt in place, that is fine. This lab writes a new prompt.

From this folder:

```bash
./preflight.sh
```

## Steps

### 1. Create and seed a Session

```bash
export UPGRADE_SESSION_ID=$(kagent agent session create --agent my-first-agent -o json | jq -r '.session.id')
kagent agent invoke --session "$UPGRADE_SESSION_ID" --task "The course word is CEDAR-18. Repeat the course word."
```

`./create-and-seed.sh` does the same and saves the id to `.upgrade-session-id`.

### 2. Apply a new prompt and check the old Session stays pinned

```bash
kubectl apply -f agenttemplate.yaml
kubectl wait agent/my-first-agent -n kagent --for=condition=Ready --timeout=5m
kagent agent invoke --session "$UPGRADE_SESSION_ID" --task "What is the course word?"
```

The old Session should still know `CEDAR-18`. It is still on the revision from before the edit.

### 3. Upgrade the idle Session and check history survives

```bash
kagent agent session upgrade "$UPGRADE_SESSION_ID"
kagent agent invoke --session "$UPGRADE_SESSION_ID" --task "What is the course word?"
```

The upgraded Session should still know `CEDAR-18`. `./apply-and-upgrade.sh` runs steps 2 and 3 and prints the answers before and after the upgrade.

### Workspace field

`workspace-agent.yaml` shows a Git checkout on the Agent. Apply it only when you want that preparation. Pin `ref` to a full commit. A private repository also needs the credential Secret named in the file.

## Verify

```bash
./verify.sh
```

It confirms `my-first-agent` is Ready, the revisions line up, `CEDAR-18` survived the upgrade, and `kagent-default` is intact. If a check fails, see [troubleshooting.md](troubleshooting.md).

## Reset

```bash
./reset.sh
```

This deletes any saved `.upgrade-session-id` and resets `my-first-template` to a clean baseline prompt. It does not delete other labs' resources.

## Clean up the OSS course

Delete Sessions first. Then delete the Agents, templates, policies, and the two Harnesses this course created (`my-first-harness` from Lab 1 and `memory-harness` from Lab 11). The Harnesses that ship with kagent stay.

Run `./cleanup-course.sh --dry-run` to see what would be deleted, then `./cleanup-course.sh`, or run the commands directly:

```bash
for agent in my-first-agent course-inline-agent release-writer cluster-reader \
  cluster-reader-approved incident-coordinator memory-agent structured-answer \
  github-reader workspace-agent; do
  kagent agent session list -o json \
    | jq -r --arg agent "$agent" '.sessions[] | select(.agent.ref.name == $agent) | .id' \
    | xargs -n1 kagent agent session delete
done
kubectl delete agent -n kagent \
  my-first-agent course-inline-agent release-writer cluster-reader \
  cluster-reader-approved incident-coordinator memory-agent structured-answer \
  github-reader workspace-agent --ignore-not-found
kubectl delete agenttemplate -n kagent \
  my-first-template release-writer cluster-reader cluster-reader-approved \
  incident-coordinator incident-researcher incident-reviewer memory-agent \
  structured-answer github-reader --ignore-not-found
kubectl delete configmap course-prompts -n kagent --ignore-not-found
kubectl delete egresspolicy github-api -n kagent --ignore-not-found
kubectl delete sandboxtemplate python -n kagent --ignore-not-found
kubectl delete harness my-first-harness memory-harness -n kagent --ignore-not-found
kubectl delete modelconfig embedding-model-config -n kagent --ignore-not-found
```

Leave `kagent-default`, the SandboxConfig, `kagent-tool-server`, and the rest of the install in place.

Back to the [course map](../../README.md#course-map).
