# Lesson 14 troubleshooting

| What you see | What it means | What to do |
| --- | --- | --- |
| Template Ready stays False, reason `PreparationFailed` | The guest image is unset, or the Worker cannot pull an image. | Apply the guest image values and wait for the Helm upgrade. |
| Apply rejects the workload image | The image is a tag with no digest. | Pin `python:3.13-slim` to a digest. |
| `kagent sandbox create` fails | The template is missing or not Ready. | `kagent sandbox templates` and `kubectl get sandboxtemplate python -n kagent`. |
| The command cannot find `python` | The image does not contain the program. | Use the pinned `python:3.13-slim` image from the lab. |

Healthy: `sandboxtemplate/python` Ready, `kagent sandbox exec` prints a Python 3.13 version and exit code 0, and the Sandbox is deleted.
