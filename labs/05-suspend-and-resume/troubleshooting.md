# Lesson 5 troubleshooting

| What you see | What it means | What to do |
| --- | --- | --- |
| The Actor is SUSPENDED every time you look | The turn finished before the second listing, or the task was too short. | Use a task that takes a few seconds. Start the listing as soon as invoke starts. `ACTOR_STATE_RESUMING` and `ACTOR_STATE_SUSPENDING` are easy to miss. Missing them is not a failed suspend. |
| No Actor row for the Session | The Session was created in another atespace, or create never succeeded. | `kagent agent session list`. `kubectl ate get actors --atespace kagent`. The name is `session-` plus the id. |
| STATE is RUNNING but WORKER POD is empty | You caught a transition, or the columns wrapped. | Run the get again. A steady RUNNING row names a Pod like `kagent/kagent-default-...`. |
| Invoke errors with no ready prepared revision | The Agent is not Ready. Lesson 2 left a broken template, or the pool cannot place Actors. | Read Agent conditions. `kubectl get workerpools -n kagent`. Fix that before repeating this lab. |
| Invoke is slow and then succeeds | You are paying for a resume from snapshot, plus the model. | That wait is the design. Compare with the Actor going RUNNING and then SUSPENDED. |
| Session list shows READY while the Actor has no Pod | This is the healthy idle state. | Do not restart the Worker Pod to "bring the session back." The next invoke resumes the Actor. |
| VERSION jumps by more than 1 | The record updated more than once (resume and suspend, or more than one turn). | Identity is NAME and AGE, not VERSION equals old+1. |
| AGE reset, or the name changed | That is a different Actor. | You may be looking at another Session. Match `session-<id>` exactly. |
| You deleted the Agent and Sessions are still listed | Delete does not cascade to Sessions. | Delete Sessions first. The cleanup commands are in [README.md](README.md). |
| After a long gap, resume fails looking for a snapshot | The snapshot was collected after a newer one replaced it, or the bucket on the Harness is wrong. | Confirm `spec.substrate.snapshotPolicy.location` is the bucket this install writes. A checkpoint is how you pin a snapshot you still need. |

Healthy pair, after the turn has finished:

```text
kagent agent session list
ID            AGENT            STATE
<id>          my-first-agent   READY
```

```text
kubectl ate get actors --atespace kagent
NAME              STATE                   WORKER POD
session-<id>      ACTOR_STATE_SUSPENDED   <none>
```

Same `<id>` in both. VERSION higher than the listing you took before the invoke. NAME and AGE show it is the same Actor.
