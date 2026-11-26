# mps-services-docker

Docker Engine installer — current Docker Engine + Compose on **Debian and
Fedora**, self-contained (no Ansible required). The `odem.services.docker`
role clones this repo and runs `install.sh`; standalone `curl | bash` works
too.

The engine is **not started by the installer** — service management stays
with the invoking environment (the `odem.services.docker` role starts and
enables the service via its `docker_enable_service` toggle). Host-specific
daemon configuration (`/etc/docker/daemon.json`, data root) also stays with
the role.

## Distro paths

| Distro | Source |
|---|---|
| Debian | official Docker apt repository (`download.docker.com`): `docker-ce`, `docker-ce-cli`, `containerd.io`, `docker-buildx-plugin`, `docker-compose-plugin` |
| Fedora | packaged `moby-engine` + `docker-compose` when new enough (Fedora 44/45 ship 29.x — current); if the packaged engine lags behind `MIN_ENGINE_VERSION`, the official Docker dnf repository is used instead |

## Install

| Method | Description |
|---|---|
| Default | `bootstrap.sh` clones to the system-wide mps repo dir and runs `install.sh` |
| Ansible | deployed by the `odem.services.docker` role of [odem-services](https://github.com/my-perfect-system-ansible/odem-services) |
| Standalone | clone the repo, then run `./install.sh` inside it (root or sudo) |

### Install (Default)

```bash
curl -fsSL https://raw.githubusercontent.com/my-perfect-system/mps-services-docker/main/bootstrap.sh | bash
```

One clone per host (`${MPS_REPO_DIR:-/srv/repo/github/my-perfect-system/mps}`),
shared by all users and the ansible role.

## Usage

```bash
./install.sh                # detect distro, install the engine
MPS_DOCKER_ENABLE_PACKAGES=0 ./install.sh   # skip engine packages
```

The installer is idempotent-safe (apt/dnf no-op when everything is present)
but reports changed when run — the ansible role guards it with an installed
check (`docker_force_install` to force upgrades).

## Toggles

Env vars mirror the `odem.services.docker` role toggles:

| Toggle | Default | Purpose |
|---|---|---|
| `MPS_DOCKER_ENABLE_PACKAGES` | `1` | install the engine packages (repo setup + install) |

## Layout

| Path | Purpose |
|---|---|
| `bootstrap.sh` | `curl \| bash` entry point (clone + pull + run install.sh) |
| `install.sh` | distro detection + engine install |
| `install-debian.sh` | official Docker apt repository + docker-ce suite |
| `install-fedora.sh` | packaged `moby-engine` (version-checked) or official dnf repo |