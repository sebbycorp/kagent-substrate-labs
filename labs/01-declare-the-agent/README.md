# Lab 1: declare an agent and talk to it

Apply a Harness, an AgentTemplate, and an Agent, wait until the Agent is Ready, then hold a Session and confirm the second turn remembers the first.

## Prerequisites

Finish [Lab 0b](../00b-lab-setup/) first. kagent is installed, the CLI is on your path, and `jq` is installed.

```bash
./preflight.sh
kubectl get workerpools -n kagent
kubectl get modelconfig default-model-config -n kagent
```

`./preflight.sh` is read-only and must end with "Preflight passed." `kagent-default` should show READY equal to DESIRED, and `default-model-config` should exist. If the ModelConfig is missing, finish the install guide first. Do not put an API key in the AgentTemplate.

The CLI uses `localhost:8083`. When that port is closed, it port-forwards the `kagent-controller` service for the duration of the command.

If your install does not use the bundled snapshot bucket, edit `snapshotPolicy.location` in `harness.yaml` before you apply it.

## Steps

From this folder:

```bash
cat harness.yaml
cat agenttemplate.yaml
cat agent.yaml
kubectl apply -f harness.yaml
kubectl apply -f agenttemplate.yaml
kubectl apply -f agent.yaml
kubectl get harness,agenttemplate,agent -n kagent
```

### Wait until the Agent is ready

```bash
kagent agent get my-first-agent
./conditions.sh
```

READY `UNKNOWN` means the controller has not reconciled yet. READY `False` for the first minute is normal, because kagent is building a snapshot. If it stays `False`, read the conditions. The first `False` whose reason is not `Blocked` is the one that matters. `./wait-ready.sh` polls until Ready is True (default 180 seconds), then prints the conditions.

A healthy Agent:

```text
Accepted=True  Accepted: Agent explicitly selects its template and harness
EgressPoliciesApplied=True  Applied: All requested egress grants are admitted
ResolvedRefs=True  Resolved: All runtime references resolved
Compatible=True  Compatible: Resolved configuration is compatible with the Harness
Ready=True  Ready: ActorTemplate golden snapshot is ready
```

`EgressPoliciesApplied` is True when this Agent selects no extra EgressPolicy. It does not block Ready. Lab 4 reads it again.

### Create a Session and talk to it

```bash
export SESSION_ID=$(kagent agent session create --agent my-first-agent -o json | jq -r '.session.id')
echo "$SESSION_ID"
kagent agent invoke --session "$SESSION_ID" --task "What is 2+2?"
kagent agent invoke --session "$SESSION_ID" --task "What did I just ask you?"
```

The create command returns when the Session is READY. If it errors because the Agent has no ready prepared revision, Ready was still False. `./session.sh` creates a Session and saves its id to `.session-id`, which later labs read.

## Verify

```bash
./verify.sh
./verify.sh --chat
```

`./verify.sh` checks the three resources, the pipeline conditions, and the Ready message. `--chat` also sends the two turns to `$SESSION_ID`. The second reply should refer to the first question. The exact wording of the arithmetic answer depends on the model.

If a check fails, see [troubleshooting.md](troubleshooting.md).

## Reset

```bash
./reset.sh
unset SESSION_ID
```

This deletes `my-first-agent`, `my-first-template`, and `my-first-harness`, and removes the saved Session id. `./reset.sh --check` only shows what exists.

Leave the three resources and `SESSION_ID` in place when you continue. Lab 2 edits the template.

Next: [Lab 2. Templates](../02-templates/)
