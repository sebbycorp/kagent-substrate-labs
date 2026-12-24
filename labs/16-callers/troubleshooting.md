# Lesson 16 troubleshooting

| What you see | What it means | What to do |
| --- | --- | --- |
| Card request fails | The port-forward is down, or the Agent name is wrong. | Port-forward `svc/kagent-controller` 8083 and use `kagent/my-first-agent`. |
| A2A returns `this version is not supported` | The `A2A-Version: 1.0` header is missing. | Add that header. |
| MCP initialize fails | The Accept header is missing, or the path is wrong. | POST to `/mcp` with `Accept: application/json, text/event-stream`. |
| A share token does nothing useful in this install | Insecure mode does not enforce identity. | Teach the share as the API. The boundary needs `trusted-proxy`. |

Healthy: the card JSON names the agent, the A2A reply contains the answer, and MCP initialize returns a result.
