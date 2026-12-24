# Lab 14: sandboxes

Set the sandbox guest image on the kagent release, apply a SandboxTemplate, then create a Sandbox, run one command in it, and delete it.

## Prerequisites

The kagent OSS 1.1.0 cluster, Helm with access to the `kagent` 1.1.0 release, `kubectl`, `kagent`, and `jq`.

From this folder:

```bash
./preflight.sh
```

## Steps

### 1. Set the guest image and apply the template

The digest in `sandbox-values.yaml` is the one published for kagent 1.1.0. If the upgrade cannot pull it, confirm that digest against the [1.1.0 sandbox tutorial](https://kagent.dev/docs/kagent/latest/tutorials/run-agents-safely/sandbox-template/). Do not replace it with a digest from a later release.

```bash
helm upgrade kagent \
  oci://ghcr.io/kagent-dev/kagent/helm/kagent \
  --namespace kagent --version 1.1.0 \
  --reuse-values -f sandbox-values.yaml --wait

kubectl apply -f sandboxtemplate.yaml
kubectl wait sandboxtemplate/python -n kagent --for=condition=Ready --timeout=5m
kagent sandbox templates
./template-status.sh
```

### 2. Create, exec, and delete the Sandbox

```bash
export SANDBOX_ID=$(kagent sandbox create python --request-id "course-sandbox-1" -o json | jq -r .id)
kagent sandbox exec "$SANDBOX_ID" -- python --version
kagent sandbox delete "$SANDBOX_ID"
```

Expect a `Python 3.13` line and exit code 0. `./run-sandbox.sh` does the create, exec, and delete in one go (`--keep` leaves the Sandbox running).

## Verify

```bash
./verify.sh
```

It checks the guest image, the Ready template, and that the Sandbox was deleted. Add `--smoke` to run a full create, exec, and delete check. If the template is not Ready, see [troubleshooting.md](troubleshooting.md).

## Reset

```bash
./reset.sh
unset SANDBOX_ID
```

This deletes `sandboxtemplate/python` and any saved Sandbox id, and leaves the Helm release intact.

Next: [Lab 15. Policies](../15-policies/)
