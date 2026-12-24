# Lab 2: share a prompt and pin a revision

Render a prompt from the AgentTemplate and a ConfigMap, then edit the template and show that a Session created earlier stays on its old revision.

## Prerequisites

Lab 1 is done: `my-first-agent` is Ready, and `SESSION_ID` is the Session you created then. In a new shell:

```bash
export SESSION_ID=${SESSION_ID:-$(cat ../01-declare-the-agent/.session-id)}
```

From this folder:

```bash
./preflight.sh
```

It is read-only and must end with "Preflight passed."

## Steps

### Render a prompt from the template and a ConfigMap

```bash
kubectl apply -f prompts.yaml
kubectl apply -f agenttemplate.yaml
./revisions.sh --wait
```

Wait until the new revision is the ready one. The two digests differ while it compiles. `./revisions.sh` prints `desired=` and `ready=`, and `--wait` polls until they match and Ready is True. When they match, Ready is True on the alpha prompt. If they do not match within a couple of minutes, read the conditions with `./conditions.sh` and see [troubleshooting.md](troubleshooting.md).

Ask the original Session. Its prompt has no course token.

```bash
kagent agent invoke --session "$SESSION_ID" --task "What is the course token?"
```

Create a Session on the new revision and ask again.

```bash
export NEW_SESSION_ID=$(kagent agent session create --agent my-first-agent -o json | jq -r '.session.id')
kagent agent invoke --session "$NEW_SESSION_ID" --task "What is the course token?"
```

Expect `ALPHA-19`.

### Edit the template and prove the old Session stays put

```bash
diff agenttemplate.yaml agenttemplate-beta.yaml
kubectl apply -f agenttemplate-beta.yaml
./revisions.sh --wait
```

Wait until `desired` and `ready` match again, on a different digest than the alpha revision.

```bash
export BETA_SESSION_ID=$(kagent agent session create --agent my-first-agent -o json | jq -r '.session.id')
kagent agent invoke --session "$BETA_SESSION_ID" --task "What is the course token?"
kagent agent invoke --session "$NEW_SESSION_ID" --task "What is the course token?"
```

Expect `BETA-19` from `BETA_SESSION_ID` and `ALPHA-19` from `NEW_SESSION_ID`. Do not run `kagent agent session upgrade` on the older Sessions. An upgrade would move them onto the beta revision and hide the pin this lab is checking.

### Optional: break the include

`agenttemplate-broken.yaml` is the beta template with `include "course-prompts/missing"`.

```bash
kubectl apply -f agenttemplate-broken.yaml
./conditions.sh
./revisions.sh
kubectl apply -f agenttemplate-beta.yaml
./revisions.sh --wait
```

`inline-agent.yaml` is there to read. Applying it is optional, and it is a second Agent to delete later.

## Verify

```bash
./verify.sh
./verify.sh --chat
```

`./verify.sh` checks `course-prompts`, the include, the beta template, matching revisions, and Ready. `--chat` also asks `$BETA_SESSION_ID` and `$NEW_SESSION_ID` for the token.

## Reset

```bash
./reset.sh
unset NEW_SESSION_ID BETA_SESSION_ID
```

This goes back to the end of Lab 1: it re-applies the Lab 1 template, deletes `course-prompts` and the optional `course-inline-agent`, deletes only the Sessions this lab created, and waits for Ready. It keeps `my-first-agent`, `my-first-harness`, and the Lab 1 Session. `./reset.sh --check` only shows the state, and `./reset.sh --keep-sessions` leaves the created Sessions alone.

Leave `my-first-agent` Ready on the beta template for the next lab.

Next: [Lab 3. Look under it](../03-look-under-it/)
