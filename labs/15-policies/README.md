# Lab 15: policies

Grant one Agent HTTPS access to `api.github.com` with an EgressPolicy, read the `EgressPoliciesApplied` condition, then break the grant on purpose and see that the Agent still reports Ready.

## Prerequisites

The kagent OSS 1.1.0 cluster and `my-first-harness` from Lab 1.

From this folder:

```bash
./preflight.sh
```

It must end with "Preflight passed."

## Steps

### 1. Apply the grant and read the condition

```bash
kubectl apply -f egresspolicy.yaml
kubectl apply -f agenttemplate.yaml
kubectl apply -f agent.yaml
kubectl get agent github-reader -n kagent \
  -o jsonpath='{range .status.conditions[?(@.type=="EgressPoliciesApplied")]}{.status} {.reason}: {.message}{"\n"}{end}'
kubectl wait agent/github-reader -n kagent --for=condition=Ready --timeout=5m
./conditions.sh
```

Expect `True Applied`. The Agent can reach `https://api.github.com`. Other hosts stay denied unless another grant covers them. `./apply-grant.sh` runs these commands and shows each one.

### 2. Break the grant on purpose

```bash
./break-grant.sh
./restore-grant.sh
```

`./break-grant.sh` patches `github-reader` to select `github-api-missing`, a policy that does not exist. Expect `EgressPoliciesApplied=False  EgressPolicyNotFound` while `Ready=True`: the Agent looks healthy, but the grant failed. `./restore-grant.sh` re-applies `agent.yaml` and waits for `True Applied`.

A policy with a path on the origin comes back `InvalidEgressPolicy`. The reasons are listed in [troubleshooting.md](troubleshooting.md).

## Verify

```bash
./verify.sh
./egress-log.sh
```

Expect "Lesson 15 verification passed". `./egress-log.sh` shows the egress gateway log from Lab 4. Calling GitHub is optional, because the condition is the admission check. If the log has no `api.github.com` line, that is fine.

## Reset

```bash
./reset.sh
```

This deletes `agent/github-reader`, `agenttemplate/github-reader`, and `egresspolicy/github-api`. `--check` only shows what exists. It never touches `my-first-harness` or earlier labs.

Leave `github-reader` in place, or clean up with `./reset.sh`. Lab 18 deletes the Agents this half of the course created.

Next: [Lab 16. Callers](../16-callers/)
