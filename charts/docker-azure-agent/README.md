# docker-azure-agent

Helm chart for an Azure Pipelines self-hosted agent that builds images with Docker-in-Docker.

The pod is privileged. Label the namespace before install:

```bash
kubectl create namespace azure-pipelines
kubectl label namespace azure-pipelines \
  pod-security.kubernetes.io/enforce=privileged \
  pod-security.kubernetes.io/warn=privileged \
  pod-security.kubernetes.io/audit=privileged
```

```bash
helm repo add docker-azure-agent https://thiagoloureiro.github.io/docker-azure-agent/charts
helm install azp-dind docker-azure-agent/docker-azure-agent \
  --namespace azure-pipelines \
  --set azure.url=https://dev.azure.com/YOUR_ORG \
  --set azure.pool=Default \
  --set azure.token=YOUR_PAT
```

Use `azure.existingSecret` instead of `azure.token` to point at a secret that already holds the PAT. The key defaults to `token`.

The PAT needs Agent Pools (read and manage) on the organization.
