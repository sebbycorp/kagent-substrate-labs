# Lesson 18 troubleshooting

| What you see | What it means | What to do |
| --- | --- | --- |
| Upgrade fails because the Session is busy | A turn is still open, including a turn waiting for approval. | Finish, answer, or cancel that turn, then upgrade. |
| Upgrade leaves the Session on the old revision | The new revision cannot run this Session, often because the Harness changed. | Keep the same Harness. Read the command error. |
| The upgraded Session forgot the earlier turn | The wrong Session id was upgraded, or the follow-up used a new Session. | Upgrade the Session that holds the course word, and invoke that same id. |
| A send returns `KAGENT_RUNTIME_CRASHED` | The runtime crashed during the turn. | Recover the Session. Do not resend the same work as a new message until recovery finishes. |
| Checkpoint create fails | The turn is unfinished, the head task id is stale, or the snapshot is not ready. | Wait for the turn to finish, name the current head task, and retry. |

Healthy: the upgraded Session answers with the course word from the first turn. Cleanup removes the course Agents and leaves `kagent-default` in place.
