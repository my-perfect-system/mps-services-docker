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
    # Packaged engine is current enough. Fedora carries no
    # docker-compose-plugin package — docker-compose ships as a STANDALONE
    # v2 binary the docker CLI never loads as a plugin. Link it into the CLI
    # plugin discovery dir (/usr/local/lib — rpm-clean, nothing owns it) so
    # `docker compose` works; the docker-ce path below and the Debian suite
    # ship the real plugin natively and need no link.
    ${SUDO} dnf install -y moby-engine docker-compose
    ${SUDO} install -d -m 0755 /usr/local/lib/docker/cli-plugins
    ${SUDO} ln -sf /usr/bin/docker-compose /usr/local/lib/docker/cli-plugins/docker-compose
    echo "mps-services-docker Fedora packages installed (packaged moby-engine ${packaged_major}.x, compose linked as CLI plugin)"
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