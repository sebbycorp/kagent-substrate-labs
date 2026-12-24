# Lab 17: harnesses, the UI, and observability

Read the Harness from Lab 1, check why telemetry is off by default, then open the kagent UI and see that a chat there creates the same kind of Session the CLI creates. No OTLP collector is required.

## Prerequisites

The kagent OSS 1.1.0 cluster, with `my-first-harness` and `my-first-agent` from Lab 1 in namespace `kagent`.

From this folder:

```bash
./preflight.sh
```

## Steps

### 1. Read `my-first-harness` and check telemetry

```bash
kubectl get harness my-first-harness -n kagent -o yaml
./harness-inspect.sh
./telemetry-check.sh
```

Confirm the Harness has `kagent: {}`, a digest-pinned workload image (`@sha256:...`), WorkerPool `kagent-default`, and the snapshot location.

Leave the Harness unchanged. A Harness edit builds a new revision, and this lab only reads.

Telemetry stays off unless this cluster already has a collector configured on both `config.telemetry` and `config.runtimeDefaults.telemetry`.

### 2. Open the dashboard and send a chat message

```bash
kagent dashboard
```

Open `http://localhost:8082` in your browser:

1. Confirm namespace `kagent` is selected.
2. Open **Agents**, then **`my-first-agent`**.
3. Open a conversation and send a message. That message creates a Session, the same object the CLI creates.

In a second terminal, confirm the UI chat shows up as a Session:

```bash
./ui-session-check.sh
```

Press `Ctrl-C` to stop the dashboard when you are done.

## Verify

```bash
./verify.sh
```

It checks that `my-first-harness` still shows `spec.kagent` unchanged and `my-first-agent` is `Ready=True`. If the dashboard does not load, see [troubleshooting.md](troubleshooting.md).

## Reset

```bash
./reset.sh
```

This stops any leftover `kagent dashboard` port-forward and leaves `my-first-harness` and `my-first-agent` untouched.

Next: [Lab 18. Day-two Sessions](../18-day-two/)
