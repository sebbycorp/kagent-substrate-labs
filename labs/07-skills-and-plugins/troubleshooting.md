# Lesson 7 troubleshooting

The skill files are in this folder. The cluster must pull the image over HTTPS. A registry that only the laptop can reach fails when the agent starts.

| What you see | What it means | What to do |
| --- | --- | --- |
| Apply rejects the OCI value | The reference is a tag, or the digest is missing. | Pin `repository@sha256:` and the digest from `docker buildx imagetools inspect`. |
| Agent Ready is True, and the first invoke fails to start the agent | The revision compiled, and the Worker could not pull or read the skill. | Read the Worker logs for `materialize skill`. Check the digest, the registry credentials, and the node architecture. |
| `SKILL.md is required` | The image root is not the skill root. | Build from `scratch` with the skill directory as the image root. |
| `GoldenActorCrashed` after a git or S3 source | The Actor that builds the golden snapshot cannot download that source. | Switch the source to a digest-pinned OCI image. |
| The agent answers without the script output | The model did not load the skill, or the script failed inside `bash`. | Ask which skills it has. Run `scripts/group.sh` locally before you publish. |
| Plugin attached, and the agent lists no skills | `plugins[].skills` was omitted or empty. | List `release-notes` under that plugin and create a new Session. |
| `plugin is Claude-format` | The manifest is at `.claude-plugin/plugin.json`. | Put `plugin.json` at the plugin root for the `kagent` harness. |

Healthy for this lab: `release-writer` is Ready, a new Session returns release notes with Added, Fixed, and Changed, and the plugin Session reports the skill `release-notes`.
