# Ascend 910B Development Image

ARM64 development environment for Kunpeng CPUs and Ascend 910B NPUs, based on `ascendai/torch-npu:2.14.0-cann9.2.0-910b-ubuntu22.04-py3.12`.

> 中文文档：[README_zh.md](README_zh.md)

## Overview

| Property | Value |
| --- | --- |
| Registry | `ghcr.io/ruicx/ascend:2.14.0-cann9.2.0-910b-ubuntu22.04-py3.12` |
| Platform | `linux/arm64` |
| Base image | `ascendai/torch-npu:2.14.0-cann9.2.0-910b-ubuntu22.04-py3.12` (tracked exact tag, `digest: null`) |
| Default user / workdir / shell | `root` (UID/GID `0`) / `/work` / Bash (login shell: `zsh`) |
| Default SSH mode | `key-only` (`SSH_USER=root`; starts even without `authorized_keys`) |
| Package mirror | `upstream` |

## Quick Start

Requires an ARM64 Linux host with compatible Ascend 910B firmware/drivers (check [Huawei CANN compatibility](https://www.hiascend.com/developer/download/compatibility)) and Ascend Docker Runtime.

### Interactive Session

```bash
IMAGE=ghcr.io/ruicx/ascend:2.14.0-cann9.2.0-910b-ubuntu22.04-py3.12
docker pull "$IMAGE"
docker run --rm -it --runtime=ascend -e ASCEND_VISIBLE_DEVICES=0 \
  -e SSH_MODE=disabled --shm-size=8g -v "${PWD}:/work" "$IMAGE"
```

Run the hardware verification script on an NPU host:

```bash
docker run --rm -i --runtime=ascend -e ASCEND_VISIBLE_DEVICES=0 \
  -e SSH_MODE=disabled "$IMAGE" bash -s < src/ascend/tests/npu.sh
```

### Persistent Container with Docker Compose

The local [docker-compose.yml](docker-compose.yml) runs `runtime: ascend` with `8 GiB` shared memory, `SYS_PTRACE` / `seccomp:unconfined`, SSH on `8101:22`, `./mount` at `/work`, and `${SSH_CONFIG_DIR:-./secret}` mounted read-only at `/root/.ssh`:

```bash
docker info --format '{{json .Runtimes}}'  # Confirm ascend is registered
sudo install -d -o root -g root -m 0700 src/ascend/secret
# Optional: add your public key for SSH login
# sudo install -o root -g root -m 0600 ~/.ssh/id_ed25519.pub src/ascend/secret/authorized_keys
export ASCEND_VISIBLE_DEVICES="$(
  find /dev -maxdepth 1 -regextype posix-extended -regex '/dev/davinci[0-9]+' \
    -printf '%f\n' | sed 's/^davinci//' | sort -n | paste -sd, -
)"
docker compose -f src/ascend/docker-compose.yml up -d
docker compose -f src/ascend/docker-compose.yml exec ascend zsh
```

Verify devices inside the container:

```bash
docker compose -f src/ascend/docker-compose.yml exec ascend sh -lc \
  'ls /dev/davinci[0-9]* /dev/davinci_manager && npu-smi info'
```

### Manual Device Mounting (Without Ascend Docker Runtime)

```bash
docker run --rm -it \
  --device /dev/davinci0 --device /dev/davinci_manager \
  --device /dev/devmm_svm --device /dev/hisi_hdc \
  -v /usr/local/dcmi:/usr/local/dcmi:ro \
  -v /usr/local/bin/npu-smi:/usr/local/bin/npu-smi:ro \
  -v /usr/local/Ascend/driver:/usr/local/Ascend/driver:ro \
  -v /etc/ascend_install.info:/etc/ascend_install.info:ro \
  -e SSH_MODE=disabled --shm-size=8g -v "${PWD}:/work" "$IMAGE"
```

*(Mount `/usr/local/Ascend/driver`, not the host's entire `/usr/local/Ascend`, so the container's CANN installation stays intact.)*

## What's Included

- **Vendor stack:** Ubuntu 22.04, CANN 9.2.0 Toolkit/910B operators/NNAL, PyTorch 2.14.0, TorchNPU 2.14.0, Python 3.12.15 (preserved as `python`/`python3`; login shells and `/usr/local/bin/ascend-entrypoint` automatically restore CANN, Bisheng, and NNAL).
- **Development tools:** CMake `4.3.2` (SHA-256 verified), Ninja, GCC, `clangd`, GDB, Git LFS, OpenCV dev libraries, `ripgrep`, `fd`, `bat`, `uv`, `ty`, `ruff`, and zsh/Oh My Zsh/NvChad/Node.js developer shell.
- **Vendor dependency guard (`ascend-pip-check`):** Preserves all vendor package versions (`/opt/image-python/base-constraints.txt`) and adds missing vendor-tool dependencies (`plotly`, Python `ninja`, `colorlog`, `msguard`). Permits only three approved upstream diagnostics (`mindstudio-kl 26.2.0` NumPy bound and two missing `ms-service-profiler 26.0.0` OTLP exporters); any other conflict fails the build.

## SSH Access

The entrypoint initializes CANN and starts `sshd` according to `SSH_MODE` and `SSH_USER` (`root` by default):

- **Key-only (default `SSH_MODE=key-only`):** Starts even if `/root/.ssh/authorized_keys` is missing or empty (logging a notice). Mount your public key read-only (`-v "${HOME}/.ssh/id_ed25519.pub:/root/.ssh/authorized_keys:ro"`) or add it on the host under `src/ascend/secret/authorized_keys` (`0700` / `0600`, `root:root`).
- **Password mode:** Requires `-e SSH_MODE=password` and a non-empty runtime-mounted `SSH_PASSWORD_FILE` (passwords are never baked into the image).
- **Security note:** **Root SSH grants full container control and write access to mounted host paths.** Bind SSH ports to trusted interfaces only, prefer `key-only`, or set `-e SSH_MODE=disabled`.

## Local Build & Reproducibility

Build and run the CPU smoke test on a native ARM64 host from the repository root:

```bash
image-kit build ascend
```

The base follows its exact upstream tag (`pull: true`), CMake is SHA-256 verified, and the optional developer shell (`DEVSHELL=true`) and unpinned Python dev list follow rolling upstream releases by approved exception. Pin an immutable `<variant>-<sha12>-<run-id>-<attempt>` tag or digest for strict reproducibility.
