# Lab 3: point at the pool, the snapshot, and the Actor

Read where the Harness runs the agent, look at the WorkerPool, install `kubectl-ate`, and find the Actor that belongs to your Session. This lab only looks; nothing here changes the cluster.

## Prerequisites

A Ready `my-first-agent` and a Session from Lab 1 or 2.

```bash
export LAB_SESSION_ID=$(./session-id.sh)
echo "$LAB_SESSION_ID"
./preflight.sh
```

The echoed id must be non-empty. `./session-id.sh` prefers `BETA_SESSION_ID`, then `NEW_SESSION_ID`, then `SESSION_ID`, then the ids Labs 2 and 1 saved on disk. `./preflight.sh` must end with "Preflight passed." A warning that `kubectl-ate` is missing is fine before you install it below.

## Steps

### Read the where off the Harness

```bash
kubectl get harness my-first-harness -n kagent -o yaml
./harness.sh
```

Find these fields:

- `spec.substrate.workerPoolRef.name`
- `spec.substrate.snapshotPolicy.location`

### Read the pool

```bash
kubectl get workerpools -n kagent
kubectl get pods -n kagent
```

`kagent-default` should show READY equal to DESIRED, SANDBOXCONFIG `gvisor-default`, RESOLVED True.

One Worker Pod is enough. Its name starts with `kagent-default-`. It is running even when no invoke is in flight. `./pool.sh --workers` also runs `kubectl ate get workers`, which needs `kubectl-ate`.

### Install kubectl-ate

This is the `v1.1.0` release named in the kagent Agent Substrate example.

```bash
curl -fsSL -o kubectl-ate \
  "https://github.com/kagent-dev/substrate/releases/download/v1.1.0/kubectl-ate-$(uname -s | tr '[:upper:]' '[:lower:]')-$(uname -m | sed 's/x86_64/amd64/; s/aarch64/arm64/')"
chmod +x kubectl-ate
sudo mv kubectl-ate /usr/local/bin/
kubectl ate --help
```

Or run `./install-ate.sh`, which does the same download and picks `/usr/local/bin` or `~/.local/bin` without a password prompt.

### List the Actor for your Session

```bash
kubectl ate get actors --atespace kagent
./actors.sh
./actors.sh --all
```

Look for `session-$LAB_SESSION_ID`.

Between turns, STATE is `ACTOR_STATE_SUSPENDED` and WORKER POD is `<none>`. TEMPLATE starts with `kagent/my-first-agent-`.

The `v1.1.0` table has these columns: `ATESPACE`, `NAME`, `TEMPLATE`, `STATE`, `WORKER POD`, `WORKER IPS`, `VERSION`, `AGE`. `WORKER IPS` is empty while the Actor is suspended.

Do not edit the WorkerPool in this lab.

## Verify

```bash
./verify.sh
```

If a check fails, see [troubleshooting.md](troubleshooting.md).

## Reset

Nothing to reset. `./reset.sh` is read-only and only shows the state.

Leave `my-first-agent` and your Sessions as they are for Lab 4.

Next: [Lab 4. Sandboxing](../04-sandboxing/)
