#!/usr/bin/env bash
# Install the Docker Engine via mps-services-docker: OS repo setup + engine
# packages (best-effort per distro). Idempotent-safe. The engine is NOT
# started here — service management stays with the invoking environment
# (the odem.services.docker role, docker_enable_service toggle).
#
# Toggles (defaults mirror the odem.services.docker role):
#   MPS_DOCKER_ENABLE_PACKAGES   skip engine packages when 0
set -euo pipefail

SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

SUDO=""
[[ ${EUID} -eq 0 ]] || SUDO="sudo"

#--- Distro detection -----------------------------------------------------------
detect_distro() {
    local id
    id="$(grep -sE '^ID=' /etc/os-release | head -1 | cut -d= -f2 | tr -d '\"')"
    case "${id}" in
        debian|ubuntu) echo "debian" ;;
        fedora|rhel)   echo "fedora" ;;
        *)
            if command -v apt-get >/dev/null 2>&1; then echo "debian"
            elif command -v dnf >/dev/null 2>&1; then echo "fedora"
            else echo "none"; fi ;;
    esac
}

#--- System: engine packages (best-effort) --------------------------------------
case "$(detect_distro)" in
    debian) "${SRC}/install-debian.sh" || echo "==> WARN: install-debian.sh failed; continuing" ;;
    fedora)  "${SRC}/install-fedora.sh" || echo "==> WARN: install-fedora.sh failed; continuing" ;;
    *)       echo "==> Unsupported distro — no engine install" >&2 ;;
esac

if command -v docker >/dev/null 2>&1; then
    echo "mps-services-docker installed: $(docker --version)"
else
    echo "==> WARN: docker engine not on PATH — check the distro script output above" >&2
fi