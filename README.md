# Agent Substrate labs

Hands-on Kubernetes and kagent labs for the Agent Substrate YouTube series: [PLAYLIST LINK]

The series follows one agent from the YAML that declares it down to the Actor and sandbox that run it, then through the kagent features that sit on that runtime: identity, skills, MCP tools, subagents, approvals, memory, schedules, policies, and day-two Session operations.

Each lab folder has the manifests, helper scripts, a README with the steps, and a `troubleshooting.md`. The executive briefing and Lesson 0 are concept videos with no lab.

kagent OSS decides what the agent is. Agent Substrate decides where that conversation runs.

## Prerequisites

- Docker, running
- `kind`, `kubectl`, `helm`, `jq`, and `curl`
- A model provider key. The labs use `OPENAI_API_KEY`; for another provider, see the [kagent setup page](https://kagent.dev/docs/kagent/latest/setup/).

Pinned versions:

| Tool | Version |
| --- | --- |
| kagent CLI and charts | `v1.1.0` |
| `kubectl-ate` | `v1.1.0` (installed in [Lab 3](labs/03-look-under-it/)) |
| kind node image | `kindest/node:v1.37.0` |

Optional, only for specific labs:

- Lab 6 needs Solo Enterprise for kagent `2026.12.1`, Solo Enterprise for agentgateway, and license keys for both. It builds its own kind cluster.
- Lab 7 needs Docker `buildx` and an HTTPS OCI registry the cluster can pull from.
- Lab 11 needs PostgreSQL with `pgvector`. The database from `kagent install` cannot store memories.
- Lab 13 needs `grpcurl`.

## Quick start

```bash
git clone https://github.com/sebbycorp/kagent-substrate-labs.git
cd kagent-substrate-labs
chmod +x labs/*/*.sh labs/06-identity-and-obo/scripts/*.sh labs/07-skills-and-plugins/release-notes/scripts/*.sh labs/07-skills-and-plugins/release-tools/skills/*/scripts/*.sh labs/06-identity-and-obo/apps/*.py
```

If a script says permission denied, run it with `bash`, for example `bash ./preflight.sh`.

Then start with [Lab 0b](labs/00b-lab-setup/) to build the kind cluster and install kagent:

```bash
cd labs/00b-lab-setup
./preflight.sh
```

Labs 1 through 5 use one cluster and one agent. Leave the resources in place as you go. Lab 6 uses a second cluster. Labs 7 through 18 return to the OSS cluster, and the cleanup is at the end of Lab 18.

Most lab folders include `./preflight.sh` (read-only checks), `./verify.sh` (checks the end state), and `./reset.sh` (returns the lab to its starting point).

## Course map

| Episode | Lab | Cluster |
| --- | --- | --- |
| Executive briefing. Agents need their own runtime | Concept only, no cluster needed | No |
| 0. The workload | Concept only, no cluster needed | No |
| 0b. Lab setup (kind + kagent) | [labs/00b-lab-setup](labs/00b-lab-setup/) | Docker |
| 1. Declare the agent | [labs/01-declare-the-agent](labs/01-declare-the-agent/) | Yes |
| 2. Templates | [labs/02-templates](labs/02-templates/) | Yes |
| 3. Look under it | [labs/03-look-under-it](labs/03-look-under-it/) | Yes |
| 4. Sandboxing | [labs/04-sandboxing](labs/04-sandboxing/) | Yes |
| 5. Suspend and resume | [labs/05-suspend-and-resume](labs/05-suspend-and-resume/) | Yes |
| 6. Identity and on-behalf-of | [labs/06-identity-and-obo](labs/06-identity-and-obo/) | Enterprise cluster |
| 7. Skills and plugins | [labs/07-skills-and-plugins](labs/07-skills-and-plugins/) | Cluster, plus a registry |
| 8. MCP tools | [labs/08-mcp-tools](labs/08-mcp-tools/) | Yes |
| 9. Subagents | [labs/09-subagents](labs/09-subagents/) | Yes |
| 10. Human in the loop | [labs/10-human-in-the-loop](labs/10-human-in-the-loop/) | Yes |
| 11. Long-term memory | [labs/11-memory](labs/11-memory/) | Yes, plus pgvector |
| 12. Context and structured output | [labs/12-context-and-structured-output](labs/12-context-and-structured-output/) | Yes |
| 13. Schedules | [labs/13-schedules](labs/13-schedules/) | Yes |
| 14. Sandboxes | [labs/14-sandboxes](labs/14-sandboxes/) | Yes |
| 15. Policies | [labs/15-policies](labs/15-policies/) | Yes |
| 16. Callers | [labs/16-callers](labs/16-callers/) | Yes |
| 17. Harnesses, the UI, and observability | [labs/17-harnesses-ui-observability](labs/17-harnesses-ui-observability/) | Yes |
| 18. Day-two Sessions | [labs/18-day-two](labs/18-day-two/) | Yes |

## Docs the labs follow

- [Agents need their own runtime. We call it the actor.](https://www.solo.io/blog/agents-need-their-own-runtime-we-call-it-the-actor)
- [Install kagent](https://kagent.dev/docs/kagent/latest/setup/)
- [kagent 1.1](https://kagent.dev/docs/kagent/latest/release-notes/1.1/)
- [Agent Substrate architecture](https://kagent.dev/docs/kagent/latest/about/architecture/agent-substrate/)
- [On-behalf-of token exchange](https://docs.solo.io/kagent/latest/security/on-behalf-of/)
