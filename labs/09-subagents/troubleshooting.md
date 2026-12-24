# Lesson 9 troubleshooting

| What you see | What it means | What to do |
| --- | --- | --- |
| ResolvedRefs False, AgentTemplate not found | A binding names a template that is missing. | Apply `incident-researcher` and `incident-reviewer` before the coordinator. |
| Compatible False, UnsupportedConfiguration | The tree breaks a nesting, cycle, reuse, or name rule. | Read the condition message. Keep one level and unique binding names. |
| The coordinator answers in its own voice | The model did not hand off. | Ask for evidence to investigate. The researcher description is the routing text. |
| The second message is not RESEARCHER | The hand-off did not stick, or a new Session was used. | Stay on the same Session id. Handoff keeps that Session with the specialist. |

Healthy: `incident-coordinator` Ready, and both invokes on one Session labeled RESEARCHER.
