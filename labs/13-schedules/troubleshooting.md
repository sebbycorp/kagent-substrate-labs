# Lesson 13 troubleshooting

| What you see | What it means | What to do |
| --- | --- | --- |
| grpcurl cannot list services | Reflection is off, or the port-forward is down. | `kagent install` turns reflection on. Port-forward `svc/kagent-controller` 8083. |
| Create returns FailedPrecondition | The Agent does not exist. | Use a Ready Agent. The lab uses `my-first-agent`. |
| The execution stays PENDING | The Agent has no ready revision. | Wait for Ready, or read the Agent conditions. |
| The execution is TIMED_OUT | The run passed `execution_timeout`. | Read `failure_reason`. The lab prompt should finish well inside 900 seconds. |
| Get returns NotFound for a schedule you created | The call ran as a different user. | In insecure mode, stay on the default user or pass the same `X-User-Id`. |

Healthy: `CreateScheduledRun` returns an id, the manual execution reaches a Session id, and that Session's reply is present.
