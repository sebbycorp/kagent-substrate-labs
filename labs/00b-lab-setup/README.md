# Lab 0b: build the lab cluster

Build the local cluster that labs 1 through 5 and 7 through 18 use: a kind cluster, kagent OSS 1.1.0 with Agent Substrate, and a WorkerPool that is ready.

If you already have a cluster with kagent 1.1.0 and `kagent-default` showing READY equal to DESIRED, skip this lab and start [Lab 1](../01-declare-the-agent/).

## Prerequisites

- Docker, running
- `kind`, `kubectl`, `jq`, and `curl`
- A model provider key. These steps use `OPENAI_API_KEY`. For another provider, see the [kagent setup page](https://kagent.dev/docs/kagent/latest/setup/).

`./preflight.sh` checks these for you. It is read-only.

## Steps

From this folder:

```bash
kind create cluster --name kagent --image kindest/node:v1.37.0
curl -sL https://kagent.dev/install | bash -s -- --version v1.1.0
kagent version
kubectl get nodes
```

Keep the CLI on `v1.1.0`. A later CLI can install a later chart. The installer writes to `/usr/local/bin`, so it may ask for your password. With `--no-sudo` it installs to `$HOME/bin` instead; make sure that directory is on your `PATH`.

Then install kagent:

```bash
export OPENAI_API_KEY="your-api-key-here"
kagent install
```

If you would rather not type each command, `./setup.sh` creates the cluster if it is missing, installs the `v1.1.0` CLI if needed, runs `kagent install`, and verifies the result. `./setup.sh --show` prints each command before running it.

## Verify

```bash
kubectl get workerpools -n kagent
kubectl get modelconfig default-model-config -n kagent
kubectl get pods -n kagent
```

`kagent-default` should show READY equal to DESIRED. `default-model-config` should exist, and the pods should be Running. `./verify.sh` checks the same things; add `--wait` to poll the pool for up to 5 minutes first.

The defaults the labs assume:

- namespace `kagent`
- WorkerPool `kagent-default`
- ModelConfig `default-model-config`, created from the provider key you supplied at install
- snapshot bucket `s3://ate-snapshots/kagent/` when you use the bundled object store

If something is off, see [troubleshooting.md](troubleshooting.md).

## Reset

```bash
./reset.sh
```

This runs `kind delete cluster --name kagent` and leaves the CLI installed. `./reset.sh --check` only says whether the cluster exists.

Leave the cluster running. Lab 1 uses it.

Next: [Lab 1. Declare the agent](../01-declare-the-agent/)
