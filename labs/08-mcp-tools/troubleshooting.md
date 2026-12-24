# Lesson 8 troubleshooting

| What you see | What it means | What to do |
| --- | --- | --- |
| `kubectl get remotemcpserver -n kagent` is empty | The tools chart was disabled. | Reinstall with `kagent-tools.enabled=true`, or bind a server of your own. |
| ACCEPTED is False | kagent could not read the server catalog. | Describe the RemoteMCPServer and check the tools Service. |
| ResolvedRefs is False, RemoteMCPServer not found | The binding names a server that is missing from the namespace. | Use `kagent-tool-server`, or create the server in `kagent`. |
| The Agent is Ready and the reply never uses a tool | The tool name does not match the catalog, or the Session is on the old revision. | Compare the binding to `status.discoveredTools`. Create a new Session. |
| The agent says it cannot see the cluster | The model answered without calling the tool. | Ask again and name the namespace. Read the Session transcript for a tool call. |

Healthy: `kagent-tool-server` Accepted True, `cluster-reader` Ready, and a new Session lists pods in `kagent`.
