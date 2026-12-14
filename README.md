# docker-azure-agent

Self-hosted [Azure Pipelines](https://azure.microsoft.com/products/devops/pipelines) agents as containers. The DinD image runs a Docker daemon inside the agent so a job can `docker build` and `docker run`.

Images on Docker Hub:

| Image | Use |
| --- | --- |
| [`thiagoguaru/docker-azure-agent`](https://hub.docker.com/r/thiagoguaru/docker-azure-agent) | Ubuntu agent with Azure CLI. No Docker daemon. |
| [`thiagoguaru/docker-azure-agent-dind`](https://hub.docker.com/r/thiagoguaru/docker-azure-agent-dind) | Alpine agent with Docker-in-Docker. Needs `--privileged`. |

The PAT needs **Agent Pools (read & manage)** on the organization.

## Docker

Ubuntu agent:

```bash
docker run \
  -e AZP_URL=https://dev.azure.com/YOUR_ORG \
  -e AZP_TOKEN=YOUR_PAT \
  -e AZP_POOL=Default \
  -e AZP_AGENT_NAME=docker-agent \
  thiagoguaru/docker-azure-agent:1.0.176
```

DinD agent. `--privileged` is required, because the container starts `dockerd` and then drops to the `agent` user (a member of the `docker` group).

```bash
docker run --privileged \
  -e AZP_URL=https://dev.azure.com/YOUR_ORG \
  -e AZP_TOKEN=YOUR_PAT \
  -e AZP_POOL=Default \
  thiagoguaru/docker-azure-agent-dind:1.0.112
```

`AZP_TOKEN_FILE` can be set instead of `AZP_TOKEN`. On the DinD image, leave `TARGETARCH` empty and the entrypoint picks `linux-musl-x64` or `linux-musl-arm64` from the node. The Ubuntu image is `linux-x64`.

## Kubernetes

GitHub Pages on this repo hosts the Helm chart index.

The namespace has to allow privileged pods:

```bash
kubectl create namespace azure-pipelines
kubectl label namespace azure-pipelines \
  pod-security.kubernetes.io/enforce=privileged \
  pod-security.kubernetes.io/warn=privileged \
  pod-security.kubernetes.io/audit=privileged
```

```bash
helm repo add docker-azure-agent https://thiagoloureiro.github.io/docker-azure-agent/charts
helm repo update

helm install azp-dind docker-azure-agent/docker-azure-agent \
  --namespace azure-pipelines \
  --set azure.url=https://dev.azure.com/YOUR_ORG \
  --set azure.pool=Default \
  --set azure.token=YOUR_PAT
```

To use a secret that already exists, omit `azure.token` and set `azure.existingSecret`. The key defaults to `token`, mounted at `/azp/secret/token`.

Each pod registers under its own hostname unless `azure.agentName` is set. The chart uses `Recreate` so an upgrade does not run two privileged daemons at once.

Chart source: [`charts/docker-azure-agent`](charts/docker-azure-agent). A single-file example of the same pod is in [`k8s/azp-dind.yaml`](k8s/azp-dind.yaml).
