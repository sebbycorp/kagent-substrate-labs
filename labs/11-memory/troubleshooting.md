# Lesson 11 troubleshooting

| What you see | What it means | What to do |
| --- | --- | --- |
| Memory tools fail, or the Agent never becomes Ready after the memory patch | The database has no pgvector, or `vectorEnabled` is off. | Follow the memory docs for external PostgreSQL before you patch a Harness. |
| The second Session does not know the fact | Memory is off, the Session is on the old revision, or the fact was never saved. | Confirm the Harness has `memory.modelConfigRef`. Create both Sessions after the Agent is Ready. Ask the first Session to save the fact. |
| Helm upgrade moved kagent to an empty database | The default database was replaced. | Existing Sessions from lessons 1 through 10 do not carry over. Recreate the Agents you still need. |
| `MemoryService/List` returns nothing | The call ran as a different user, or the agent name is wrong. | In insecure mode the default user is `admin@kagent.dev`. Copy `agent_name` from the memory table, in the form `kagent/memory-agent`. |

Healthy, when the database supports memory: two Sessions on `memory-agent`, and the second Session answers with the Friday fact.
