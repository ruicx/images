# Images: GPU and NPU Development Containers

[![Publish images](https://github.com/ruicx/images/actions/workflows/publish.yml/badge.svg)](https://github.com/ruicx/images/actions/workflows/publish.yml)

Development container images for **NVIDIA CUDA** (`linux/amd64`) and **Huawei Ascend 910B** (`linux/arm64`), published to `ghcr.io/ruicx/<image>`.

> 中文文档：[README_zh.md](README_zh.md)

## Available Images

| Image | Variant Tag | Platform | Base Image Policy | Best For |
| --- | --- | --- | --- | --- |
| [cuda](src/cuda/README.md) | `12.8.2-devel-ubuntu24.04` | `linux/amd64` | Tracks exact upstream tag | Recommended default for NVIDIA GPU development |
| [cuda](src/cuda/README.md) | `12.6.3-devel-ubuntu24.04` | `linux/amd64` | Tracks exact upstream tag | Projects requiring CUDA 12.6.3 |
| [ascend](src/ascend/README.md) | `2.14.0-cann9.2.0-910b-ubuntu22.04-py3.12` | `linux/arm64` | Tracks exact upstream tag | Kunpeng ARM64 + Ascend 910B (CANN 9.2.0, PyTorch/TorchNPU 2.14.0) |
| [ascend-peft](src/ascend-peft/README.md) | `2.14.0-cann9.2.0-910b-ubuntu22.04-py3.12` | `linux/arm64` | Built from `ascend` in same commit | PEFT fine-tuning layered on `ascend` |

- **Default user & SSH:** CUDA runs as `luciole` (`1000:1000`, passwordless `sudo`, `SSH_USER=luciole`); Ascend runs as `root` (`SSH_USER=root`). All images default to `SSH_MODE=key-only` and start even before `authorized_keys` is configured. Pass `-e SSH_MODE=disabled` for interactive one-off runs.
- **Tag policy:** Variant tags (e.g. `12.8.2-devel-ubuntu24.04`) advance on verified `main` builds. Pin `<variant>-<sha12>-<run-id>-<attempt>`, `<variant>-vMAJOR.MINOR.PATCH`, or an immutable `@sha256:<digest>` for strict reproducibility. No global `latest` tag is published.

## Quick Start

### Prerequisites

- **NVIDIA GPU (`linux/amd64`):** Compatible NVIDIA driver and [NVIDIA Container Toolkit](https://docs.nvidia.com/datacenter/cloud-native/container-toolkit/latest/install-guide.html) (check [CUDA compatibility](https://docs.nvidia.com/deploy/cuda-compatibility/); `nvidia-smi` reports the maximum driver-supported CUDA version, while `nvcc --version` shows the container toolkit version).
- **Huawei Ascend (`linux/arm64`):** Compatible Ascend 910B firmware/driver and [Ascend Docker Runtime](https://www.hiascend.com/document/detail/zh/mindx-dl/latest/clusterscheduling/dlug/dlug_installation_0007.html) (or manual device mounts; see the [Ascend Guide](src/ascend/README.md)).

### Run an Interactive Container

**NVIDIA CUDA (`amd64`):**

```bash
docker pull ghcr.io/ruicx/cuda:12.8.2-devel-ubuntu24.04
docker run --rm -it --gpus all -e SSH_MODE=disabled \
  -v "${PWD}:/work" ghcr.io/ruicx/cuda:12.8.2-devel-ubuntu24.04
```

**Huawei Ascend 910B (`arm64`):**

```bash
docker pull ghcr.io/ruicx/ascend:2.14.0-cann9.2.0-910b-ubuntu22.04-py3.12
docker run --rm -it --runtime=ascend -e ASCEND_VISIBLE_DEVICES=0 \
  -e SSH_MODE=disabled --shm-size=8g \
  -v "${PWD}:/work" ghcr.io/ruicx/ascend:2.14.0-cann9.2.0-910b-ubuntu22.04-py3.12
```

Inside the container, verify hardware and toolchains with `nvidia-smi` + `nvcc --version` (CUDA) or `npu-smi info` (Ascend), plus `cmake --version` and `python3 --version`.

## What's Included

- **Compilers & debugging:** `nvcc` or Ascend CANN 9.2.0 / Bisheng, GCC, CMake 4.3.2, Ninja, `clangd`, GDB, Git LFS
- **Python stack:** Python 3, `pip`, `venv`, `uv`, `ty`, `ruff`, and shared development packages (Ascend preserves vendor Torch/TorchNPU constraints)
- **Libraries & CLI:** OpenCV dev libraries, `curl`, `wget`, `ripgrep`, `fd`, `bat`
- **Developer shell (`DEVSHELL=true`):** `zsh`, Oh My Zsh, Starship, Neovim + NvChad (with preinstalled `ty` Python LSP), `fzf`, `eza`, `zoxide`, `sheldon`, `witr`, NVM + Node.js LTS

See each family guide for SSH remote access, Compose examples, and customization:
[CUDA Guide](src/cuda/README.md) · [Ascend Guide](src/ascend/README.md) · [Ascend PEFT Guide](src/ascend-peft/README.md)

## Local Development and Builds

Shared installation scripts, schema v2, and CLI tooling come from the commit-pinned [image-kit](https://github.com/ruicx/image-kit) submodule (`vendor/image-kit`).

### 1. Setup

```bash
git clone --recurse-submodules https://github.com/ruicx/images.git
cd images
# In an existing checkout: git submodule update --init --recursive
uv sync --locked --extra dev
source .venv/bin/activate
```

Optional — enable repository pre-commit hooks (basic file checks, Ruff, and ty; skips `vendor/`):

```bash
uv run --no-sync pre-commit install
uv run --no-sync pre-commit run --all-files
```

### 2. Validate, Build, and Smoke-Test Locally

```bash
# Unified validation (image-kit schema v2 + repository policies)
python -m tools.check_repository
image-kit list

# One-command local build and native smoke test (auto-detects host platform & revision)
image-kit build cuda/12.8.2-devel-ubuntu24.04
# Useful options: --dry-run, --no-test, --all, --platform linux/arm64
```

Non-`--from` `COPY` sources in each `Dockerfile` are automatically tracked as change-detection inputs by `image-kit`; top-level `inputs` in `image.yml` is only needed for extra non-`COPY` files. For low-level CI commands (`plan`, `bake`, `build-test`, `collect`, `merge`, `release`), see [CLI Reference](docs/cli-reference.md).

## Documentation

Documents under `docs/` are maintained in English; root, contributing, and image READMEs are bilingual.

- **Architecture & Contracts:** [Architecture](docs/architecture.md) · [Manifest Reference](docs/manifest-reference.md) · [CLI Reference](docs/cli-reference.md)
- **Engineering & Releases:** [CI/CD Behavior](docs/ci-cd.md) · [Development Guide](docs/development.md) · [Release Guide](docs/release.md)
- **Policies & Help:** [Lifecycle Policy](docs/lifecycle.md) · [Troubleshooting](docs/troubleshooting.md) · [Contributing](CONTRIBUTING.md) · [AGENTS.md](AGENTS.md)
