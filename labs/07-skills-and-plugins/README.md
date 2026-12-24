# Lab 7: skills and plugins

Build a skill image, publish it to an OCI registry, attach it to an Agent, then publish the same skill inside a plugin and attach that instead.

## Prerequisites

- The kagent OSS 1.1.0 cluster from [Lab 0b](../00b-lab-setup/), with `my-first-harness` from Lab 1
- Docker with `buildx`, `envsubst`, and `jq`
- An HTTPS OCI registry the cluster can pull from

The `1.0.0` tags below are the skill and plugin image tags, not the kagent version.

Set the two repository variables:

```bash
export SKILL_REPO=ghcr.io/<your-org>/release-notes
export PLUGIN_REPO=ghcr.io/<your-org>/release-tools
./preflight.sh
```

## Steps

From this folder.

### 1. Check the script locally

```bash
printf 'feat: add checkpoint API\nfix: correct revision digest\ndocs: update install guide\n' > /tmp/commits.txt
bash release-notes/scripts/group.sh /tmp/commits.txt
```

Expect **Added**, **Fixed**, and **Changed**. `./test-script.sh` runs the same check.

### 2. Publish and attach the standalone skill

```bash
export NODE_ARCH=$(kubectl get nodes -o jsonpath='{.items[0].status.nodeInfo.architecture}')
docker buildx build --push --platform "linux/$NODE_ARCH" -t "$SKILL_REPO:1.0.0" release-notes
export SKILL_OCI="$SKILL_REPO@$(docker buildx imagetools inspect --format '{{.Manifest.Digest}}' "$SKILL_REPO:1.0.0")"
echo "$SKILL_OCI"
```

The value must contain `@sha256:`. `source ./build-skill.sh` does the build, the push, and the export.

```bash
envsubst < agenttemplate-skill.yaml | kubectl apply -f -
kubectl apply -f agent.yaml
kubectl wait agent/release-writer -n kagent --for=condition=Ready --timeout=5m
```

Create a Session and test the skill:

```bash
export SKILL_SESSION_ID=$(kagent agent session create --agent release-writer -o json | jq -r '.session.id')
kagent agent invoke --session "$SKILL_SESSION_ID" \
  --task "Turn these commit subjects into release notes. feat: add checkpoint API. fix: correct revision digest. docs: update install guide."
kagent agent invoke --session "$SKILL_SESSION_ID" --task "What skills do you have?"
```

### 3. Publish and attach the same skill as a plugin

```bash
docker buildx build --push --platform "linux/$NODE_ARCH" -t "$PLUGIN_REPO:1.0.0" release-tools
export PLUGIN_OCI="$PLUGIN_REPO@$(docker buildx imagetools inspect --format '{{.Manifest.Digest}}' "$PLUGIN_REPO:1.0.0")"
envsubst < agenttemplate-plugin.yaml | kubectl apply -f -
kubectl wait agent/release-writer -n kagent --for=condition=Ready --timeout=5m
export PLUGIN_SESSION_ID=$(kagent agent session create --agent release-writer -o json | jq -r '.session.id')
kagent agent invoke --session "$PLUGIN_SESSION_ID" --task "What skills do you have?"
```

`source ./build-plugin.sh` builds and pushes the plugin the same way. Expect `release-notes` in the reply. The earlier Session stays on the standalone skill.

## Verify

```bash
./verify.sh
```

It checks `release-writer` readiness and the digest-pinned OCI spec. If the Agent never becomes Ready, the cluster often cannot pull the image; see [troubleshooting.md](troubleshooting.md).

## Reset

```bash
./reset.sh
unset SKILL_OCI PLUGIN_OCI SKILL_SESSION_ID PLUGIN_SESSION_ID
```

This removes the `release-writer` Agent and AgentTemplate and the Sessions this lab tracked. `my-first-harness` stays.

Leave `my-first-harness` in place. Lab 18 deletes the Agents this half of the course created.

Next: [Lab 8. MCP tools](../08-mcp-tools/)
