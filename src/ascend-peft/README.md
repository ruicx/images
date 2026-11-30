# Ascend PEFT Training Image

ARM64 Ascend 910B training image derived from [ascend](../ascend/README.md), adding PEFT and training dependencies from `requirements.txt` while preserving vendor PyTorch, TorchNPU, and CANN versions.

> 中文文档：[README_zh.md](README_zh.md)

## Overview

| Property | Value |
| --- | --- |
| Registry | `ghcr.io/ruicx/ascend-peft:2.14.0-cann9.2.0-910b-ubuntu22.04-py3.12` |
| Platform | `linux/arm64` |
| Base image | [ascend](../ascend/README.md) (`2.14.0-cann9.2.0-910b-ubuntu22.04-py3.12` via `ascend_base`) |
| Default user / workdir / shell | `root` / `/work` / Bash (login shell: `zsh`, inherited) |
| Default SSH mode | `key-only` (`SSH_USER=root`, inherited) |

## Quick Start

Requires an ARM64 host with Ascend 910B driver and Ascend Docker Runtime (see [parent runtime guide](../ascend/README.md#quick-start)):

```bash
IMAGE=ghcr.io/ruicx/ascend-peft:2.14.0-cann9.2.0-910b-ubuntu22.04-py3.12
docker pull "$IMAGE"
docker run --rm -it --runtime=ascend -e ASCEND_VISIBLE_DEVICES=0 \
  -e SSH_MODE=disabled --shm-size=8g -v "${PWD}:/work" "$IMAGE"
```

Or run via the local [docker-compose.yml](docker-compose.yml) (mounts `./mount` at `/work` and `${SSH_CONFIG_DIR:-./secret}` read-only at `/root/.ssh`):

```bash
sudo install -d -o root -g root -m 0700 src/ascend-peft/secret
# Optional: add your public key for SSH login
# sudo install -o root -g root -m 0600 ~/.ssh/id_ed25519.pub src/ascend-peft/secret/authorized_keys
export ASCEND_VISIBLE_DEVICES=0
docker compose -f src/ascend-peft/docker-compose.yml up -d
```

## Packages & Constraints

- Edit [requirements.txt](requirements.txt) to update the application package set (currently `accelerate`, `huggingface-hub`, `peft`, `transformers`, `torchvision`, derived from `minifly`'s training stack without bundling `minifly` itself, CUDA uv sources, weights, or datasets).
- Installation uses `vendor/image-kit/scripts/python/ascend-python-packages.sh` constrained by the parent's `/opt/image-python/base-constraints.txt` and validated by `ascend-pip-check`. Any dependency attempting to replace PyTorch, TorchNPU, or CANN fails the build.
- Because application packages are intentionally unpinned, pin an immutable `<variant>-<sha12>-<run-id>-<attempt>` tag or digest for reproducible training runs.

## Verification & Local Build

Run from the repository root on a native ARM64 host (automatically builds and tests local `ascend` via `ascend_base`):

```bash
image-kit build ascend-peft
```

The CPU smoke test checks `ascend-pip-check`, verifies installed `torch` and `torch-npu` match the parent's `base-constraints.txt`, and prints installed PEFT package versions. On target hardware, run the parent's `src/ascend/tests/npu.sh` and your real training script to verify operator coverage.
