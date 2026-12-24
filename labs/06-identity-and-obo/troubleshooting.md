# Lesson 6 troubleshooting

This lab uses the enterprise demo cluster in this folder, Solo Enterprise for kagent 2026.12.1. The OSS 1.1.0 cluster will not have `EnterpriseRemoteMCPServer`, Keycloak, or the STS.

| What you see | What it means | What to do |
| --- | --- | --- |
| `atenet-egress` or `atenet-router` CrashLoop with a license error | An enterprise license key is missing or invalid. | Export `KAGENT_LICENSE_KEY` and `AGENTGATEWAY_LICENSE_KEY`, then rerun `make up` from this folder. |
| The UI sign-in page never loads | Keycloak is not on local port 8080. | Run `make pf` from this folder and open `http://keycloak-obo.localhost:8080/realms/obo-poc`. |
| `whoami-obo` is missing from the MCP Servers page | `EnterpriseRemoteMCPServer` has no controller-side tool discovery. | Read the tools from the conversation panel. The runtime lists them inside the actor. |
| `whoami-obo` returns 403 and the STS log shows a failed exchange | The STS refused the subject token or the Actor JWT. | Read `kubectl -n agentgateway-system logs deploy/enterprise-agentgateway`. A missing Substrate trust bundle shows as `x509: certificate signed by unknown authority`. |
| `whoami-obo` returns 403 and the STS log is empty | The egress gateway never reached the STS. | Confirm `enterprise.onBehalfOf.tokenExchangeName` is `sts`, and that `atenet-egress` is running the enterprise agentgateway image. |
| whoami calls fail with TLS errors after a Helm upgrade | The lab CA patch was dropped. | Rerun `scripts/trust-ca.sh` for the egress gateway and the controller. |
| Bob gets `TASK_NOT_FOUND` or "Session not found" on Alice's conversation | The session belongs to Alice. | Start a new conversation as Bob. |
| A later tool call in a long turn returns 403 `token expired` | The controller stored the access token from the last send, and that token expired. | Send again so the controller stores a fresh token. An OBO token never outlives the user token. |

The official OBO procedure is [On-behalf-of token exchange](https://docs.solo.io/kagent/latest/security/on-behalf-of/). The runnable lab is in this folder.
