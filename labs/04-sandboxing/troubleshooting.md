# Lesson 4 troubleshooting

The lab does not change the sandbox class. These are the failures you hit when the three class settings disagree, or when an Actor calls a host nothing allowed.

## Class, image, and SandboxConfig

A pool's `sandboxClasses` entry, its Worker image, and the SandboxConfig must name the same class. `ateworker-gvisor` serves `gvisor`. `ateworker-microvm` serves `microvm`. The chart writes `configRef` as `gvisor-default` or `microvm`. A default install only creates the gVisor SandboxConfig.

| What you see | What it means | What to do |
| --- | --- | --- |
| Worker reports `RevisionInvalid` with `unsupported sandbox class ""`, and placement fails with `WorkerPoolNotFound` | The Worker's class does not match the ActorTemplate's class. | Make the pool class, the Worker image, and the ActorTemplate class the same. Do not "fix" this by deleting the Session first. |
| `status.sandboxClasses` Resolved False, reason `SandboxConfigNotFound` | `configRef` names a SandboxConfig that does not exist. | `kubectl get sandboxconfigs`. The default name is `gvisor-default`. |
| Resolved False, reason `DefaultConfigNotFound` | The pool set no `configRef`, and the class has no config annotated `sandboxconfig.ate.dev/is-class-default: "true"`. | Point `configRef` at the config, or mark the class default. The default install does both for gVisor. |
| DESIRED is 1, READY stays 0, image is the other class | A Worker image built for the other class never registers. The pool looks short on ready Workers. | Set `workerImage` to the build for the class. gVisor: `ghcr.io/kagent-dev/substrate/ateworker-gvisor:v1.1.0`. micro-VM: `ghcr.io/kagent-dev/substrate/ateworker-microvm:v1.1.0`. |
| You changed the class on a pool that already has snapshots | Snapshots do not resume on the other class. | Plan on new Sessions. The tune guide is the procedure: https://kagent.dev/docs/kagent/latest/operations/tune-agent-substrate/ |

Moving to micro-VMs also means the nodes have to expose the virtualization devices, and someone has to apply the `microvm` SandboxConfig. The Agent Substrate `ate-setup` tool from a matching substrate checkout does that (`go run ./cmd/ate-setup deploy sandboxconfig --sandbox-classes=microvm`). That is an operator change, not a workshop step.

Agent Substrate will not delete a SandboxConfig that a pool still uses.

## Egress

```bash
kubectl logs -n ate-system deploy/atenet-egress -c agentgateway --tail=100
```

| Log | What it means | What to do |
| --- | --- | --- |
| `http.status=403`, `reason=Authorization`, `EgressPolicy not found` | No grant covers `http.host` for this Actor. | Compare the host to the model provider and the MCP servers on the AgentTemplate. Add an EgressPolicy only for a destination the template does not already imply. |
| `http.status=503` | The gateway could not reach the control plane or a credential provider. | Treat it as an install or credential problem. A 503 is not "the policy said no." |
| The agent says the call failed, and the log has no line | The failure may be name resolution inside the sandbox. Unallowed names often do not resolve. `curl` then exits 6. | Look up the host you expected. A request to an IP that reaches the gateway is the one that shows up as 403. |
| `EgressPoliciesApplied` is False, Ready is True | A selected EgressPolicy was not admitted. Inferred destinations from the template still apply. | Read the reason: `EgressPolicyNotFound`, `InvalidEgressPolicy`, or `EgressGrantConflict`. Ready will not turn False for this. |

`EgressPoliciesApplied` reasons:

| Status | Reason | Meaning |
| --- | --- | --- |
| True | `Applied` | Every selected policy was admitted. |
| False | `EgressPolicyNotFound` | A selected policy does not exist, or is being deleted. |
| False | `InvalidEgressPolicy` | The policy, a Secret reference, or `egressPolicyRefs` is invalid. |
| False | `EgressGrantConflict` | A new grant conflicts with one already admitted. kagent keeps the previous grants that are still compatible. |

The condition checks that a Secret and key exist. It does not check the Secret's value. An empty credential value fails later, at the gateway, with a 503.

## Healthy for this lab

```bash
kubectl get workerpool kagent-default -n kagent
```

RESOLVED True, SANDBOXCONFIG `gvisor-default`.

```bash
kubectl get sandboxconfig gvisor-default
```

CLASS `gvisor`.

After an invoke, the egress log contains the model host with a status other than 403.
