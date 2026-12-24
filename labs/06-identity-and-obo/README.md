# Lab 6: identity and on-behalf-of

Run one enterprise agent turn and see which credential each destination receives: none, the caller's own token, or a token exchanged on the caller's behalf. Then see that one user cannot open another user's Session.

This lab needs Solo Enterprise for kagent 2026.12.1 and Solo Enterprise for agentgateway licenses. Solo documents 2026.12.1 as based on upstream kagent 1.1.0-beta2. The OSS 1.1.0 cluster cannot run it. It builds its own kind cluster, `kagent-obo`, from this folder.

The install follows [Install Solo Enterprise for kagent](https://docs.solo.io/kagent/latest/setup/installation/), [Token propagation](https://docs.solo.io/kagent/latest/security/token-propagation/), and [On-behalf-of token exchange](https://docs.solo.io/kagent/latest/security/on-behalf-of/).

## Prerequisites

Docker, `kind`, `kubectl`, `helm`, `jq`, `openssl`, `envsubst`, and `curl`. Export the two license keys:

```bash
export KAGENT_LICENSE_KEY="your-kagent-enterprise-license"
export AGENTGATEWAY_LICENSE_KEY="your-agentgateway-enterprise-license"
```

From this folder:

```bash
make up
make pf
./preflight.sh
```

`make up` builds kind cluster `kagent-obo`, installs Keycloak, enterprise kagent 2026.12.1, the STS, and the demo Agent. Users `alice` and `bob` use password `password`. Leave the OSS 1.1.0 cluster as it is.

UI: http://localhost:18090

## Steps

### Alice's token

```bash
scripts/token.sh alice --claims
```

Healthy claims include:

- `iss` the Keycloak realm `obo-poc`
- `preferred_username` `alice`
- `aud` `kagent-enterprise-api`

That audience is the kagent API.

### Alice calls all tools

In the UI, sign in as Alice, open `obo-demo`, and send `call all tools`. Or from this folder:

```bash
scripts/ask.sh alice "call all tools" --new
```

The agent reports what each destination received.

| Destination | Binding | What arrives |
| --- | --- | --- |
| `whoami-plain` | none | No `Authorization` header |
| `whoami-passthrough` | `tokenPassthrough: true` | Alice's Keycloak token, `aud` `kagent-enterprise-api` |
| `whoami-obo` | `onBehalfOf: {}` | STS token: `sub` Alice, `aud` the whoami-obo origin, `act.sub` `actor/kagent/session-<id>` |

The actor itself received `Bearer kagent-credential-injected`. Confirm the other parties:

```bash
scripts/inspect.sh destinations
scripts/inspect.sh sts
scripts/inspect.sh store
scripts/inspect.sh gateway
```

`inspect.sh sts` shows token-exchange requests from `atenet-egress`. `inspect.sh store` shows one encrypted caller-token row per session.

### Same conversation, then Bob

Send `call whoami_obo` again in Alice's conversation. `act.sub` stays the same actor.

Sign in as Bob and send `call all tools` in a new conversation. Both tokens now name Bob, and `act.sub` names Bob's session.

Open Alice's conversation URL while signed in as Bob. kagent refuses it. Bob cannot send in that session either. `./bob-denied.sh` shows Bob getting refused on Alice's session id from the command line.

## Verify

```bash
./verify.sh
```

It checks the Agent, the whoami destinations, the STS, and `atenet-egress` Ready. If something fails, see [troubleshooting.md](troubleshooting.md).

The identity layers, in order:

1. User token: the person, audience the kagent API
2. Session: owned by that person
3. Actor: `session-<id>` for that conversation
4. Sandbox: placeholder credential only
5. Gateway: fetches or exchanges the real credential
6. Destination: the credential its binding asked for

## Reset and cleanup

`./reset.sh` clears the saved Alice and Bob session ids without deleting the cluster.

Tear the demo down when you are finished:

```bash
make down
```

Next: [Lab 7. Skills and plugins](../07-skills-and-plugins/)
