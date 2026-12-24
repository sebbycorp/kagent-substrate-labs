# Lesson 2 troubleshooting

Prompt and template problems are reference failures. They show up on the Agent that uses the template, on the `ResolvedRefs` condition. The AgentTemplate object itself still has no status.

```bash
kubectl get agent my-first-agent -n kagent \
  -o jsonpath='{range .status.conditions[*]}{.type}{"="}{.status}{"  "}{.reason}{": "}{.message}{"\n"}{end}'
```

A failure sets reason `ReferenceResolutionFailed`. kagent does not compile a new revision from that edit. If the Agent was Ready before, new Sessions still start from the last ready revision, which is why a bad edit can look like "nothing changed."

| Message | Cause | What to do |
| --- | --- | --- |
| `resolve systemPromptFrom: ConfigMap "x" not found` | The ConfigMap is not in the template's namespace. | Create it in `kagent`, or fix `systemPromptFrom.name`. |
| `resolve systemPromptFrom: ConfigMap "x" does not contain key "y"` | The ConfigMap exists. The key does not. | `kubectl get configmap course-prompts -n kagent -o yaml` and compare the key. |
| `resolve prompt source "x": ConfigMap not found` | A `promptTemplate.dataSources` entry names a ConfigMap that is not there. | The lab uses `name: course-prompts`. Apply `prompts.yaml`. |
| `duplicate prompt template identifier "x/y"` | Two data sources expose the same `source/key` path. | Set `alias` on one of them. The ConfigMap is still looked up by `name`. |
| `prompt template "x/y" not found, available: [...]` | `include` does not match a key. The message lists every path that does. | The lab key is `course-prompts/response-format`. |
| `parse system message template: ...` | The prompt is not valid Go template syntax. | Check braces. `{{ .Description }}` has spaces and a leading dot. |
| Agent rejected on apply, both prompt fields set | `systemPrompt` and `systemPromptFrom` are mutually exclusive. | Keep one. This lab keeps `systemPrompt` and uses `include` for the shared paragraph. |

Revision did not move:

```bash
kubectl get agent my-first-agent -n kagent \
  -o jsonpath='desired={.status.desiredRevision}{"\n"}ready={.status.latestSuccessfulRevision}{"\n"}'
```

If `desired` and `ready` differ, the new revision is still compiling, or `ResolvedRefs` / `Ready` is False. Read the conditions. If they match and the digest equals the pre-edit digest, the apply did not change the compiled config. Check that you applied the file you edited.

Token checks:

| What you asked | What you should see |
| --- | --- |
| Lesson 1 Session, "What is the course token?" | No dependable token. That prompt never had one. |
| Session created after the alpha template, same question | `ALPHA-19` |
| Session created after `agenttemplate-beta.yaml`, same question | `BETA-19` |
| The alpha Session, asked again after the beta apply | `ALPHA-19` |

If the model adds words around the token, compare the revision digests and the order you created the Sessions. The pin is a property of the Session's revision, not of the model's manners.

If an older Session suddenly answers with the new token, check whether someone ran `kagent agent session upgrade` on that id. An upgrade moves an idle Session onto the current revision and keeps the transcript. This lab does not use that command. Create a new Session when you want the new revision, and leave the older Sessions alone.

Do not put API keys, passwords, or kubeconfigs in the prompt or in `course-prompts`. Model credentials belong on the ModelConfig. Process environment belongs on the Harness.
