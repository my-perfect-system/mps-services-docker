#!/usr/bin/env bash
# Debian/Ubuntu engine install for mps-services-docker: the OFFICIAL Docker
# apt repository (download.docker.com) — current docker-ce suite instead of
# the older docker.io in the Debian archive. Best-effort, sourced from
# install.sh; can also be run directly. The engine is not started.
set -euo pipefail

SUDO=""
[[ ${EUID} -eq 0 ]] || SUDO="sudo"

# Toggle (default mirrors the odem.services.docker role)
ENABLE_PACKAGES="${MPS_DOCKER_ENABLE_PACKAGES:-1}"

if [[ "${ENABLE_PACKAGES}" != 1 ]]; then
    echo "mps-services-docker Debian packages skipped (MPS_DOCKER_ENABLE_PACKAGES=0)"
    exit 0
fi

# Prerequisites: fetch + verify the signing key
${SUDO} apt-get update -qq
${SUDO} apt-get install -y ca-certificates curl

# Official Docker apt signing key
${SUDO} install -d -m 0755 /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/debian/gpg \
    | ${SUDO} tee /etc/apt/keyrings/docker.asc > /dev/null
${SUDO} chmod 0644 /etc/apt/keyrings/docker.asc

# Official Docker apt repository (deb822)
. /etc/os-release
${SUDO} tee /etc/apt/sources.list.d/docker.sources > /dev/null <<EOF
Types: deb
URIs: https://download.docker.com/linux/debian
Suites: ${VERSION_CODENAME}
Components: stable
Architectures: amd64
Signed-By: /etc/apt/keyrings/docker.asc
EOF

# Engine suite
${SUDO} apt-get update -qq
${SUDO} apt-get install -y \
    docker-ce \
    docker-ce-cli \
    containerd.io \
    docker-buildx-plugin \
    docker-compose-plugin

echo "mps-services-docker Debian packages installed (official Docker apt repo)"