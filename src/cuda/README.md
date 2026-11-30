# CUDA Development Image

Linux `amd64` development environments based on NVIDIA CUDA `devel` images, bundling CUDA, C/C++ and Python toolchains, a configured developer shell, and optional SSH access.

> 中文文档：[README_zh.md](README_zh.md)

## Overview

| Property | Value |
| --- | --- |
| Registry | `ghcr.io/ruicx/cuda:12.8.2-devel-ubuntu24.04` · `ghcr.io/ruicx/cuda:12.6.3-devel-ubuntu24.04` |
| Platform | `linux/amd64` |
| Base images | `nvidia/cuda:12.8.2-devel-ubuntu24.04` · `nvidia/cuda:12.6.3-devel-ubuntu24.04` (tracked exact tags, `digest: null`) |
| Default user / workdir / shell | `luciole` (`1000:1000`, passwordless `sudo`) / `/work` / Bash (login shell: `zsh`) |
| Default SSH mode | `key-only` (`SSH_USER=luciole`; starts even without `authorized_keys`; root SSH disabled) |
| Package mirror | `upstream` (configurable at build time via `PACKAGE_MIRROR=aliyun`) |

## Quick Start

Requires an `amd64` host with a compatible NVIDIA GPU driver and [NVIDIA Container Toolkit](https://docs.nvidia.com/datacenter/cloud-native/container-toolkit/latest/install-guide.html).

### Interactive Container

```bash
docker pull ghcr.io/ruicx/cuda:12.8.2-devel-ubuntu24.04
docker run --rm -it --gpus all -e SSH_MODE=disabled \
  -v "${PWD}:/work" ghcr.io/ruicx/cuda:12.8.2-devel-ubuntu24.04
```

Verify inside the container: `nvidia-smi`, `nvcc --version`, `cmake --version`, `python3 --version`.

### Long-Lived Background Container

```bash
docker run --rm -d --name cuda-dev --gpus all -e SSH_MODE=disabled \
  -v "${PWD}:/work" ghcr.io/ruicx/cuda:12.8.2-devel-ubuntu24.04 sleep infinity
docker exec -it cuda-dev zsh
docker stop cuda-dev
```

*(Files written into bind mounts on Linux are owned by UID/GID `1000`; use `:ro` for read-only mounts.)*

## SSH Access

The shared entrypoint (`/usr/local/bin/docker-entrypoint`) manages `sshd` via `SSH_MODE` and `SSH_USER` (`luciole` by default). Always bind port 22 to a trusted interface.

### Key-Only Login (Default `SSH_MODE=key-only`)

Mount your public key at `/home/luciole/.ssh/authorized_keys` (or add it after startup via `docker exec` — missing/empty key files log a notice without blocking startup):

```bash
docker run --rm -d --name cuda-dev --gpus all \
  -p 127.0.0.1:2222:22 \
  -v "${HOME}/.ssh/id_ed25519.pub:/home/luciole/.ssh/authorized_keys:ro" \
  -v "${PWD}:/work" \
  ghcr.io/ruicx/cuda:12.8.2-devel-ubuntu24.04 sleep infinity
ssh -p 2222 luciole@localhost
```

### Password Login

No password is baked into the image. Pass `-e SSH_MODE=password` and mount a permission-restricted secret file via `SSH_PASSWORD_FILE`:

```bash
read -rsp 'SSH password: ' CUDA_DEV_SSH_PASSWORD && printf '\n'
printf '%s' "${CUDA_DEV_SSH_PASSWORD}" >"${HOME}/.cuda-dev-ssh-password"
unset CUDA_DEV_SSH_PASSWORD
chmod 600 "${HOME}/.cuda-dev-ssh-password"

docker run --rm -d --name cuda-dev --gpus all \
  -e SSH_MODE=password -e SSH_PASSWORD_FILE=/run/secrets/ssh-password \
  -p 127.0.0.1:2222:22 \
  -v "${HOME}/.cuda-dev-ssh-password:/run/secrets/ssh-password:ro" \
  -v "${PWD}:/work" \
  ghcr.io/ruicx/cuda:12.8.2-devel-ubuntu24.04 sleep infinity
ssh -p 2222 luciole@localhost
```

> **Security note:** `luciole` has passwordless `sudo`, so any accepted SSH session has full container control. Delete temporary password files when no longer needed, restrict port forwarding, and prefer `key-only` or `disabled`.

## What's Included

- **Compilers & build tools:** CUDA (`nvcc`), GCC, CMake `4.3.2`, Ninja, `clangd`, GDB, Git LFS, OpenCV dev libraries, `ripgrep`, `fd`, `bat`
- **Python stack:** Distribution Python 3 + headers + `venv` + `pip`, plus shared packages from `vendor/image-kit/assets/python-dev-requirements.txt` (`uv`, `ty`, `ruff`, etc.)
- **Developer shell (`DEVSHELL=true`):** `zsh`, Oh My Zsh, Neovim + NvChad (preconfigured with `ty server` Python LSP for offline use), NVM + Node.js LTS, `fzf`, `eza`, `starship`, `sheldon`, `zoxide`, `witr`
- **Out of scope:** `llama.cpp` is intentionally not bundled (run an official `llama.cpp` container separately).

## Build-Time Customization & Local Builds

Edit [image.yml](image.yml) to customize variants (`DEFAULT_USER`, `DEFAULT_UID`, `DEFAULT_GID`, `DEFAULT_GROUPS`, `WORKSPACE_DIR`, `DEVSHELL`, `TZ`, `mirror`, `runtime.ssh.mode`). When `DEFAULT_USER=root`, omit `DEFAULT_UID`, `DEFAULT_GID`, and `DEFAULT_GROUPS`.

Build and smoke-test locally from the repository root (after `git submodule update --init --recursive` and `uv sync --locked --extra dev`):

```bash
image-kit build cuda/12.8.2-devel-ubuntu24.04
```

### Reproducibility Exceptions

- Base images follow exact upstream NVIDIA tags (`digest: null`) with `pull: true`.
- By user-approved exception, the optional developer shell (`DEVSHELL=true`), unpinned Python dev requirements, and CMake archive URL follow rolling upstream releases without version/checksum pins. Pin an immutable `<variant>-<sha12>-<run-id>-<attempt>` tag or `@sha256:<digest>` (`docker buildx imagetools inspect <image>`) when strict repeatability is required.
