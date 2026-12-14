#!/bin/sh
# Starts dockerd, then the Azure Pipelines agent (or whatever command was passed).
# The container must be run with --privileged so the inner daemon can create containers.
set -eu

log() {
  printf '%s\n' "$*"
}

# docker:dind is Alpine. linux-x64 / linux-arm64 are glibc builds and will not start here.
# Honor an explicit TARGETARCH (docker run -e TARGETARCH=...) so a pool can pin a package.
if [ -z "${TARGETARCH:-}" ]; then
  case "$(uname -m)" in
    x86_64) TARGETARCH="linux-musl-x64" ;;
    aarch64) TARGETARCH="linux-musl-arm64" ;;
    *)
      log "error: unsupported architecture $(uname -m); set TARGETARCH to linux-musl-x64 or linux-musl-arm64"
      exit 1
      ;;
  esac
  export TARGETARCH
fi

log "Starting Docker daemon (agent platform ${TARGETARCH})..."

# dockerd-entrypoint.sh wraps the daemon in tini. That tini is not PID 1
# (our entrypoint's docker-init is), so it must register as a subreaper or
# exited pipeline containers leave zombies behind.
export TINI_SUBREAPER=1

# Unix socket only. Jobs in this container call the docker CLI directly.
/usr/local/bin/dockerd-entrypoint.sh \
  dockerd \
  --host=unix:///var/run/docker.sock \
  --group=docker \
  &
dockerd_pid=$!

i=0
while ! docker info >/dev/null 2>&1; do
  if ! kill -0 "$dockerd_pid" 2>/dev/null; then
    log "error: dockerd exited before it was ready"
    exit 1
  fi
  i=$((i + 1))
  if [ "$i" -ge 90 ]; then
    log "error: dockerd was not ready after ${i}s"
    exit 1
  fi
  sleep 1
done

log "Docker daemon is ready"

if [ "$#" -eq 0 ]; then
  set -- /azp/start.sh
fi

# Pipelines run as `agent`, which is a member of the docker group.
if [ "$1" = "/azp/start.sh" ] || [ "$1" = "./start.sh" ]; then
  shift
  cd /azp
  exec su-exec agent ./start.sh "$@"
fi

exec "$@"
