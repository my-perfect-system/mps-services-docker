#!/usr/bin/env bash
# Fedora/RHEL engine install for mps-services-docker: the PACKAGED moby-engine
# + docker-compose when new enough (Fedora tracks current — 44/45 ship 29.x);
# if the packaged engine lags behind MIN_ENGINE_VERSION, the official Docker
# dnf repository is used instead. Best-effort, sourced from install.sh; can
# also be run directly. The engine is not started.
set -euo pipefail

SUDO=""
[[ ${EUID} -eq 0 ]] || SUDO="sudo"

# Toggle (default mirrors the odem.services.docker role)
ENABLE_PACKAGES="${MPS_DOCKER_ENABLE_PACKAGES:-1}"

# Minimum packaged engine version (major) — overlay2-era engine, current
# Compose v2 support. Bump when a feature needs newer.
MIN_ENGINE_VERSION="28"

if [[ "${ENABLE_PACKAGES}" != 1 ]]; then
    echo "mps-services-docker Fedora packages skipped (MPS_DOCKER_ENABLE_PACKAGES=0)"
    exit 0
fi

# Newest packaged moby-engine candidate (major only)
packaged_major="$(${SUDO} dnf -q repoquery --queryformat '%{version}' moby-engine 2>/dev/null \
    | sort -V | tail -1 | cut -d. -f1)"

if [ -n "${packaged_major}" ] && [ "${packaged_major}" -ge "${MIN_ENGINE_VERSION}" ]; then
    # Packaged engine is current enough. The docker-compose package ships
    # the Compose v2 CLI plugin NATIVELY at
    # /usr/libexec/docker/cli-plugins/docker-compose — `docker compose`
    # works out of the box, no linking needed. Do NOT symlink
    # /usr/bin/docker-compose into a plugin discovery dir: that binary is a
    # small re-exec SHIM (≈3 MB vs the plugin's ≈31 MB) wrapping
    # `docker compose`, so a plugin-dir entry pointing at it makes every
    # `docker compose` call loop forever (docker → plugin → shim → docker
    # → plugin → …). The docker-ce path below and the Debian suite ship the
    # real plugin natively as well.
    ${SUDO} dnf install -y moby-engine docker-compose
    echo "mps-services-docker Fedora packages installed (packaged moby-engine ${packaged_major}.x)"
else
    # Packaged engine missing or too old — official Docker dnf repository
    ${SUDO} tee /etc/yum.repos.d/docker-ce.repo > /dev/null <<'EOF'
[docker-ce-stable]
name=Docker CE Stable - $basearch
baseurl=https://download.docker.com/linux/fedora/$releasever/$basearch/stable
enabled=1
countme=1
gpgcheck=1
gpgkey=https://download.docker.com/linux/fedora/gpg
EOF
    ${SUDO} dnf install -y \
        docker-ce \
        docker-ce-cli \
        containerd.io \
        docker-buildx-plugin \
        docker-compose-plugin
    echo "mps-services-docker Fedora packages installed (official Docker dnf repo)"
fi