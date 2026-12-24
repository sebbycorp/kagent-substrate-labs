# Lesson 0b troubleshooting

| What you see | What it means | What to do |
| --- | --- | --- |
| `kind create cluster` fails, or Docker errors mention the daemon | Docker is not running, or your user cannot reach it. | Start Docker. Run `docker info`. |
| The kind node stays NotReady, or pods are Evicted or OOMKilled | Docker has too little CPU or memory. | Give Docker more resources, then `./reset.sh` and create the cluster again. |
| `kind create cluster` says the cluster already exists | A cluster named `kagent` is left from an earlier run. | Use it, or `kind delete cluster --name kagent` and create it again. |
| `kagent version` does not report 1.1.0 | The installer ran without `--version v1.1.0`, or an older `kagent` is first on `PATH`. | `curl -sL https://kagent.dev/install | bash -s -- --version v1.1.0`. Check with `which -a kagent`. |
| `kagent: command not found` after the installer | The install directory is not on `PATH`. | The installer uses `/usr/local/bin`, or `$HOME/bin` with `--no-sudo`. Add it to `PATH`. |
| `kagent install` says the provider key is not set | `OPENAI_API_KEY` is not exported in this shell. | `export OPENAI_API_KEY=...`, then `kagent install` again. |
| `kubectl` talks to the wrong cluster | The kubeconfig context is not `kind-kagent`. | `kubectl config use-context kind-kagent`. |
| WorkerPool READY stays below DESIRED | The worker Pod is still pulling images or starting, or it cannot start. | `kubectl get pods -n kagent`, then `kubectl describe pod <name> -n kagent`. |
| `default-model-config` is missing | Install did not get a provider key, or it was created in another namespace. | `kubectl get modelconfig -A`. Export the key and run `kagent install` again. |
| Pods stay in ImagePullBackOff | The machine cannot pull the images, or the connection is slow. | Check network access to the registry and wait, then check again. |

Healthy end state:

```bash
kubectl get workerpools -n kagent
```

`kagent-default` shows READY equal to DESIRED, and `default-model-config` exists in namespace `kagent`.
