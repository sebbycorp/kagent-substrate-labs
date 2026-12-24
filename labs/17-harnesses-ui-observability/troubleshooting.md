# Lesson 17 troubleshooting

| What you see | What it means | What to do |
| --- | --- | --- |
| The UI does not open | The dashboard port-forward is down. | Run `kagent dashboard` and open `http://localhost:8082`. |
| `my-first-agent` is missing | The lesson 1 Agent was deleted, or the UI is on another namespace. | Apply the lesson 1 manifests and select namespace `kagent`. |
| A Harness apply is rejected | More than one engine block is set, or a `byo` Harness has no image. | Set exactly one of `kagent`, `codex`, `claude`, or `byo`. |
| No traces appear | No OTLP endpoint is set. | That is the default. Export starts when the endpoint is set. |

Healthy: `my-first-harness` shows `spec.kagent`, and the UI lists `my-first-agent`.
