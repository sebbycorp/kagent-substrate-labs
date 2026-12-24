# Lab 5: watch one Actor suspend and resume

Watch the Actor for one Session sit suspended between turns, run on a Worker Pod during a turn, and go back to suspended with a higher VERSION when the turn ends, while the Session stays READY.

## Prerequisites

`kubectl-ate` from [Lab 3](../03-look-under-it/) and a Ready `my-first-agent` from Labs 1 and 2.

Open two terminals. In each one:

```bash
export LAB_SESSION_ID="${BETA_SESSION_ID:-${NEW_SESSION_ID:-$SESSION_ID}}"
echo "$LAB_SESSION_ID"
```

The echoed id must be non-empty, and it must be the same in both terminals. Then, in terminal A:

```bash
./preflight.sh
```

## Steps

### While it is idle

Terminal A:

```bash
kubectl ate get actors --atespace kagent
kagent agent session list
```

The Actor `session-$LAB_SESSION_ID` is `ACTOR_STATE_SUSPENDED`, with WORKER POD `<none>`. The Session is READY. Write down VERSION. `./baseline.sh` prints the same and records the starting VERSION.

### Catch it running

Terminal B, a task long enough that you can refresh the list:

```bash
kagent agent invoke --session "$LAB_SESSION_ID" --task "Count slowly to 5, one number per line, then stop."
```

Terminal A, immediately, or start `./watch-actor.sh` just before pressing Enter in terminal B:

```bash
kubectl ate get actors --atespace kagent
```

During the turn you want `ACTOR_STATE_RUNNING` and a Pod whose name starts with `kagent-default-`. If you only see SUSPENDED, the turn already ended. Invoke again and list faster.

`ACTOR_STATE_RESUMING` and `ACTOR_STATE_SUSPENDING` are brief. You may never see them. The running row and the suspended row are the evidence.

### After the reply

Terminal A:

```bash
kubectl ate get actors --atespace kagent
kagent agent session list
```

The same Actor name is SUSPENDED again, with no Pod, and a higher VERSION. The Session is still READY.

## Verify

```bash
./verify.sh
```

It checks `ACTOR_STATE_SUSPENDED`, `WORKER POD <none>`, a higher VERSION, and Session READY. If a check fails, see [troubleshooting.md](troubleshooting.md).

## Reset and cleanup

`./reset.sh` clears `.baseline-version` and checks the Actor is back in `ACTOR_STATE_SUSPENDED`.

Leave the course resources in place if you are continuing to Lab 7. Lab 6 uses a second cluster and does not need this cleanup. The full OSS cleanup is at the end of [Lab 18](../18-day-two/). Deleting the Agent does not delete Sessions, so delete the Sessions first.

```bash
kagent agent session list -o json \
  | jq -r '.sessions[] | select(.agent.ref.name == "my-first-agent") | .id' \
  | xargs -n1 kagent agent session delete
```

If you applied the optional inline Agent in Lab 2, delete its Sessions the same way with `course-inline-agent`, then:

```bash
kubectl delete agent course-inline-agent -n kagent
```

Remove the course resources:

```bash
kubectl delete agent my-first-agent -n kagent
kubectl delete agenttemplate my-first-template -n kagent
kubectl delete configmap course-prompts -n kagent
kubectl delete harness my-first-harness -n kagent
```

Leave the WorkerPool, the SandboxConfig, and the rest of the kagent install in place unless you are uninstalling kagent itself.

Next: [Lab 6. Identity and on-behalf-of](../06-identity-and-obo/)
