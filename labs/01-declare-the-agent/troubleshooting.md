# Lesson 1 troubleshooting

Status for this lab lives on the Agent. The Harness and the AgentTemplate have no status column. A broken template and a healthy one look the same in `kubectl get agenttemplate`.

Read conditions in order:

```bash
kubectl get agent my-first-agent -n kagent \
  -o jsonpath='{range .status.conditions[*]}{.type}{"="}{.status}{"  "}{.reason}{": "}{.message}{"\n"}{end}'
```

Accepted, ResolvedRefs, Compatible, and Ready are a pipeline. Use the first of those that is `False` and whose reason is not `Blocked`. Later `Blocked` lines repeat that failure. `EgressPoliciesApplied` sits outside the pipeline and does not block Ready.

| What you see | What it means | What to do |
| --- | --- | --- |
| `READY` is `UNKNOWN` | The controller has not reconciled the Agent yet. | Wait a few seconds and run `kagent agent get my-first-agent` again. |
| `READY` is `False` and the message says the golden snapshot is not ready | kagent is still building the runtime snapshot. This is normal for about a minute after apply. | Wait, then re-read conditions. If it stays here, check the next rows. |
| `ResolvedRefs` is `False`, ModelConfig not found | `default-model-config` is missing. Install did not get a provider key, or the config was created in another namespace. | `kubectl get modelconfig -n kagent`. Fix install, or point `spec.modelConfig.name` at a ModelConfig in `kagent`. |
| `ResolvedRefs` is `False`, Harness or AgentTemplate not found | The Agent was applied before the other object, or the name does not match. | `kubectl get harness,agenttemplate -n kagent`. Names in the manifests are `my-first-harness` and `my-first-template`. |
| `EgressPoliciesApplied` is `False` | A selected EgressPolicy was not admitted. This condition sits outside the Ready pipeline. | This lab selects no extra policy. If the condition is False, read the reason and lesson 4. Ready can still be True. |
| `Compatible` is `False` | The resolved spec asks for something this Harness runtime does not support. | Read the message. The stock lab uses `spec.kagent: {}` and a prompt only, which this runtime accepts. |
| `Ready` stays `False` after ResolvedRefs and Compatible are True | The snapshot was not captured. Common causes are the WorkerPool, the image digest, and the snapshot bucket. | `kubectl get workerpools -n kagent`. READY must match DESIRED. Confirm `spec.substrate.snapshotPolicy.location` is the bucket your install actually uses. Confirm the workload image digest still matches the current first-agent guide. |
| `kagent agent session create` says the Agent has no ready prepared revision | You created the Session while Ready was still False. | Return to the condition command. Create the Session only after Ready is True. |
| CLI cannot reach the controller | Nothing is listening on `localhost:8083`, and the automatic port-forward failed. | `kubectl` on your path, kubeconfig pointed at this cluster. Or pass `--api-url` to a controller you can already reach. |
| First invoke works, second invoke has no memory of the question | The second command used a different Session id. | `echo $SESSION_ID` and pass that same value. A new `session create` is a new transcript. |
| Invoke hangs, then prints nothing useful | The model provider is unreachable from the cluster, or the key on the ModelConfig is wrong. | This lab does not change egress. Check the provider key from the install guide, then the egress log in lesson 4: `kubectl logs -n ate-system deploy/atenet-egress -c agentgateway --tail=100`. |

Healthy end state:

```text
kagent agent get my-first-agent
NAME             READY   CREATED
my-first-agent   True    ...
```

```bash
kubectl get harness,agenttemplate,agent -n kagent
```

All three names from the example folder are present, and the follow-up invoke refers to the first question.
