# Lesson 3 troubleshooting

Nothing in this lesson should require editing the cluster. If a command fails, the agent from lesson 1 is usually not Ready, or `kubectl-ate` is missing.

| What you see | What it means | What to do |
| --- | --- | --- |
| `kubectl get workerpools` is empty | kagent was installed without a WorkerPool, or you are in the wrong context. | Re-check the install guide. An Agent cannot compile until a pool exists. `kubectl config current-context`. |
| DESIRED is 1, REPLICAS is 0 | The controller is not creating Worker Pods. | Describe the WorkerPool and the events in namespace `kagent`. Do not raise the replica count to paper over a Pod that was never created. |
| REPLICAS is 1, READY is 0 | The Worker Pod exists and is not ready. | `kubectl get pods -n kagent` and describe the Pod whose name starts with `kagent-default-`. Image pull and sandbox class mismatches are lesson 4. |
| RESOLVED is False | The pool's sandbox class has no SandboxConfig. | Lesson 4. `SandboxConfigNotFound` or `DefaultConfigNotFound` on `status.sandboxClasses`. |
| `kubectl ate` is not found | The plugin is not installed. | Install the v1.1.0 binary from the lab README. `kubectl ate --help` should print. |
| `get actors` prints no `session-` row | No Session has been created in that atespace, or you passed the wrong atespace. | `kagent agent session list`. The atespace for this install is `kagent`. The Actor name is `session-` plus the Session id. |
| Actor TEMPLATE does not contain `my-first-agent` | You are looking at another agent's Actor. | Match the name to your Session id, not to the newest row. |
| Two Sessions show two template suffixes | Expected after lesson 2. Each Session stays on the ActorTemplate compiled for its revision. | Use that as the demonstration. Do not delete the old Actor to "clean up" the list. |
| Harness snapshot location is not `s3://ate-snapshots/kagent/` | Install used another bucket, or the lab file was edited. | The value on the Harness is the one that matters. Lesson 5 restores from that location. |

Healthy listing, between turns:

```text
ATESPACE   NAME                         TEMPLATE                          STATE                   WORKER POD
kagent     session-<your-session-id>    kagent/my-first-agent-<digest>    ACTOR_STATE_SUSPENDED   <none>
```

The Session can be READY at the same time. That is lesson 5's point. If you want to confirm it now:

```bash
kagent agent session list
```
