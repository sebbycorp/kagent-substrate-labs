# Lab 13: schedules

Create a weekday schedule for `my-first-agent` through the controller's gRPC API, trigger one run by hand, and read the Session that run created.

## Prerequisites

The kagent OSS 1.1.0 cluster, a Ready `my-first-agent`, `grpcurl`, and `jq`.

In terminal 1, leave this running:

```bash
kubectl port-forward -n kagent svc/kagent-controller 8083:8083
```

In terminal 2, from this folder:

```bash
./preflight.sh
```

## Steps

### 1. Create and list the schedule

```bash
grpcurl -plaintext -d '{
  "agent": {"namespace": "kagent", "name": "my-first-agent"},
  "request_id": "course-schedule-1",
  "config": {
    "name": "Course weekday hello",
    "schedule": "0 9 * * 1-5",
    "time_zone": "America/Toronto",
    "prompt": "Reply with the single word scheduled.",
    "execution_timeout": "900s"
  }
}' localhost:8083 kagent.api.v1.ScheduledRunService/CreateScheduledRun
```

Save the returned `id` as `SCHEDULE_ID`. `export SCHEDULE_ID=$(./create-schedule.sh)` does the same call and saves the id. `./list-schedules.sh` lists the schedules in a compact table.

### 2. Trigger one manual run and read its Session

```bash
grpcurl -plaintext -d "{
  \"scheduled_run_id\": \"$SCHEDULE_ID\",
  \"request_id\": \"course-schedule-run-1\"
}" localhost:8083 kagent.api.v1.ScheduledRunService/TriggerScheduledRun
```

Save `execution.id` as `EXECUTION_ID`, wait a few seconds, and read it:

```bash
grpcurl -plaintext -d "{\"execution_id\": \"$EXECUTION_ID\"}" \
  localhost:8083 kagent.api.v1.ScheduledRunService/GetScheduledRunExecution
```

When `sessionId` is set, save it as `SESSION_ID` and read the Session:

```bash
kagent agent session get "$SESSION_ID"
```

The transcript should contain the prompt. With the helper scripts:

```bash
export EXECUTION_ID=$(./trigger-run.sh "$SCHEDULE_ID")
export SESSION_ID=$(./wait-session.sh "$EXECUTION_ID")
kagent agent session get "$SESSION_ID"
```

## Verify

```bash
./verify.sh "$SCHEDULE_ID" "$EXECUTION_ID" "$SESSION_ID"
```

It checks that the schedule exists, the execution has a `sessionId`, and the Session contains the fixed prompt. If no Session appears, see [troubleshooting.md](troubleshooting.md).

## Reset and cleanup

Delete the schedule when you are done if you do not want the weekday runs:

```bash
grpcurl -plaintext -d "{\"scheduled_run_id\": \"$SCHEDULE_ID\"}" \
  localhost:8083 kagent.api.v1.ScheduledRunService/DeleteScheduledRun
```

`./delete-schedule.sh "$SCHEDULE_ID"` makes the same call. `./reset.sh` deletes any existing `Course weekday hello` schedules and clears the local `.schedule-id`, `.execution-id`, and `.session-id` files.

Next: [Lab 14. Sandboxes](../14-sandboxes/)
