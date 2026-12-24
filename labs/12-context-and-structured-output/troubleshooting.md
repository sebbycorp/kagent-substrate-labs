# Lesson 12 troubleshooting

| What you see | What it means | What to do |
| --- | --- | --- |
| Apply rejects the AgentTemplate | `outputSchema` and `outputSchemaFrom` are both set, or the schema is invalid. | Set one schema field. Keep the lab schema. |
| Compatible False, structured output unsupported | The Harness is not the `kagent` runtime. | Pair the template with `my-first-harness`. |
| The reply is prose | The model ignored the schema, or the Session is on an older revision. | Create a new Session after Ready. Ask for JSON only. |
| Compaction fields are rejected | A strategy is incomplete. | Set `compactionInterval`, or set `tokenThreshold` together with `eventRetentionSize`. |

Healthy: `structured-answer` Ready, and the invoke reply parses as JSON with `answer` and `explanation`.
