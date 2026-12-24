# Lesson 10 troubleshooting

| What you see | What it means | What to do |
| --- | --- | --- |
| The tool ran with no pause | The Session is on a revision without `requireApproval`, or the client did not request the extension. | Create a new chat in the UI after the Agent is Ready. |
| `kagent agent invoke` returns text and no approval | That CLI client does not present the HITL payload. | Use the kagent UI for this lab. |
| The pause stays open | Nobody answered. | Approve or reject in the same chat. |
| Codex or Claude rejects a second binding to the same server | Those harnesses accept each server once. | Keep this lab on `my-first-harness`, which uses the `kagent` runtime. |

Healthy: the UI pauses on the tool call, Approve returns the pod list, and Reject finishes without that result.
