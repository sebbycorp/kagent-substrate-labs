# Lab 4: read the sandbox you are already running

Read the sandbox class off the WorkerPool and the SandboxConfig, invoke the agent once, and read the egress gateway log to see the allowed model call. You do not change the pool. The only write is that one invoke.

## Prerequisites

Lab 3 is done: `my-first-agent` is Ready and `kubectl-ate` is installed. In a new shell:

```bash
export LAB_SESSION_ID=$(./session-id.sh)
echo "$LAB_SESSION_ID"
./preflight.sh
```

The id must be non-empty. `./session-id.sh` prefers the Session on the current revision. `./preflight.sh` is read-only and must end with "Preflight passed."

If your install names the egress gateway differently, set `EGRESS_NS`, `EGRESS_DEPLOY`, or `EGRESS_CONTAINER`.

## Steps

### Read the sandbox class off the pool

```bash
kubectl get workerpool kagent-default -n kagent -o yaml
kubectl get sandboxconfigs
kubectl get sandboxconfig gvisor-default -o yaml
kubectl get workerpool kagent-default -n kagent -o jsonpath='{.status.sandboxClasses}' | jq
./pool-class.sh
```

Under `spec.sandboxClasses`, expect one entry: `name: gvisor`, `configRef.name: gvisor-default`. On `gvisor-default`, confirm `spec.sandboxClass: gvisor`, note `spec.defaultVersion`, and see that each asset has a URL and a sha256.

### Invoke once, then read the egress log

```bash
kagent agent invoke --session "$LAB_SESSION_ID" --task "What is the course token?"
kubectl logs -n ate-system deploy/atenet-egress -c agentgateway --tail=100
./egress-log.sh
./conditions.sh
```

Find `http.host` for the model provider. A 403 in this log means a destination was denied; this invoke should not produce one. Denial signatures are in [troubleshooting.md](troubleshooting.md). `EgressPoliciesApplied` should be True with reason `Applied`, because this lab selects no extra EgressPolicy.

## Verify

```bash
./verify.sh
```

## Reset

Nothing to reset on the pool. `./reset.sh` is read-only and only shows the state.

Leave the pool on gVisor for Lab 5.

Next: [Lab 5. Suspend and resume](../05-suspend-and-resume/)
