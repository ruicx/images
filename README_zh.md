# Images：GPU 与 NPU 开发容器

[![镜像发布](https://github.com/ruicx/images/actions/workflows/publish.yml/badge.svg)](https://github.com/ruicx/images/actions/workflows/publish.yml)

面向 **NVIDIA CUDA**（`linux/amd64`）与 **华为昇腾 910B**（`linux/arm64`）的开发容器镜像仓库，统一发布至 `ghcr.io/ruicx/<image>`。

> English documentation: [README.md](README.md)

## 镜像一览

| 镜像 | Variant 标签 | 平台 | 基础镜像策略 | 适用场景 |
| --- | --- | --- | --- | --- |
| [cuda](src/cuda/README_zh.md) | `12.8.2-devel-ubuntu24.04` | `linux/amd64` | 跟踪上游精确标签 | NVIDIA GPU 开发默认推荐 |
| [cuda](src/cuda/README_zh.md) | `12.6.3-devel-ubuntu24.04` | `linux/amd64` | 跟踪上游精确标签 | 需要 CUDA 12.6.3 的项目 |
| [ascend](src/ascend/README_zh.md) | `2.14.0-cann9.2.0-910b-ubuntu22.04-py3.12` | `linux/arm64` | 跟踪上游精确标签 | 鲲鹏 ARM64 + 昇腾 910B（CANN 9.2.0、PyTorch/TorchNPU 2.14.0） |
| [ascend-peft](src/ascend-peft/README_zh.md) | `2.14.0-cann9.2.0-910b-ubuntu22.04-py3.12` | `linux/arm64` | 同提交基于 `ascend` 构建 | 叠加 PEFT 微调依赖的昇腾开发镜像 |

- **默认用户与 SSH：** CUDA 默认运行用户为 `luciole`（`1000:1000`，免密 `sudo`，`SSH_USER=luciole`）；昇腾默认 `root`（`SSH_USER=root`）。所有镜像默认 `SSH_MODE=key-only`，未配置 `authorized_keys` 时仍可启动。一次性交互会话可传 `-e SSH_MODE=disabled`。
- **标签策略：** Variant 通道标签（如 `12.8.2-devel-ubuntu24.04`）在 `main` 验证发布后更新；严格复现请锁定 `<variant>-<sha12>-<run-id>-<attempt>`、`<variant>-vMAJOR.MINOR.PATCH` 或不可变 `@sha256:<digest>`。本仓库不发布全局 `latest` 标签。

## 快速开始

### 前置要求

- **NVIDIA GPU（`linux/amd64`）：** 兼容的 NVIDIA 驱动与 [NVIDIA Container Toolkit](https://docs.nvidia.com/datacenter/cloud-native/container-toolkit/latest/install-guide.html)（见 [CUDA 兼容性指南](https://docs.nvidia.com/deploy/cuda-compatibility/)；`nvidia-smi` 显示驱动支持的最高 CUDA 版本，容器内实际工具链版本以 `nvcc --version` 为准）。
- **华为昇腾（`linux/arm64`）：** 兼容的昇腾 910B 驱动/固件与 [Ascend Docker Runtime](https://www.hiascend.com/document/detail/zh/mindx-dl/latest/clusterscheduling/dlug/dlug_installation_0007.html)（或手动挂载设备，详见[昇腾镜像指南](src/ascend/README_zh.md)）。

### 交互式运行容器

**NVIDIA CUDA（`amd64`）：**

```bash
docker pull ghcr.io/ruicx/cuda:12.8.2-devel-ubuntu24.04
docker run --rm -it --gpus all -e SSH_MODE=disabled \
  -v "${PWD}:/work" ghcr.io/ruicx/cuda:12.8.2-devel-ubuntu24.04
```

**华为昇腾 910B（`arm64`）：**

```bash
docker pull ghcr.io/ruicx/ascend:2.14.0-cann9.2.0-910b-ubuntu22.04-py3.12
docker run --rm -it --runtime=ascend -e ASCEND_VISIBLE_DEVICES=0 \
  -e SSH_MODE=disabled --shm-size=8g \
  -v "${PWD}:/work" ghcr.io/ruicx/ascend:2.14.0-cann9.2.0-910b-ubuntu22.04-py3.12
```

进入容器后可运行 `nvidia-smi` + `nvcc --version`（CUDA）或 `npu-smi info`（昇腾），以及 `cmake --version`、`python3 --version` 验证环境。

## 内置工具

- **编译与调试：** `nvcc` 或昇腾 CANN 9.2.0 / Bisheng、GCC、CMake 4.3.2、Ninja、`clangd`、GDB、Git LFS
- **Python 生态：** Python 3、`pip`、`venv`、`uv`、`ty`、`ruff` 及共享开发依赖（昇腾严格保护厂商 Torch/TorchNPU 约束）
- **开发库与命令行：** OpenCV 开发库、`curl`、`wget`、`ripgrep`、`fd`、`bat`
- **开发终端（`DEVSHELL=true`）：** `zsh`、Oh My Zsh、Starship、Neovim + NvChad（内置 `ty` Python LSP）、`fzf`、`eza`、`zoxide`、`sheldon`、`witr`、NVM + Node.js LTS

SSH 远程连接、Compose 模板与自定义构建说明详见各镜像文档：
[CUDA 镜像指南](src/cuda/README_zh.md) · [昇腾镜像指南](src/ascend/README_zh.md) · [昇腾 PEFT 指南](src/ascend-peft/README_zh.md)

## 本地开发与构建

共享安装脚本、schema v2 与 CLI 工具链由固定提交的 [image-kit](https://github.com/ruicx/image-kit) 子模块（`vendor/image-kit`）提供。

### 1. 初始化环境

```bash
git clone --recurse-submodules https://github.com/ruicx/images.git
cd images
# 已有工作副本初始化子模块：git submodule update --init --recursive
uv sync --locked --extra dev
source .venv/bin/activate
```

可选——启用仓库 pre-commit 钩子（基础检查、Ruff、ty，自动跳过 `vendor/`）：

```bash
uv run --no-sync pre-commit install
uv run --no-sync pre-commit run --all-files
```

### 2. 本地校验、构建与烟测

```bash
# 一键校验（同时覆盖 image-kit schema v2 与本仓库策略）
python -m tools.check_repository
image-kit list

# 一键本地构建与原生烟测（自动推断宿主机平台与 Git 提交号）
image-kit build cuda/12.8.2-devel-ubuntu24.04
# 常用选项：--dry-run、--no-test、--all、--platform linux/arm64
```

`Dockerfile` 中非 `--from` 的 `COPY` 文件会自动纳入 `image-kit` 变更检测，`image.yml` 顶层 `inputs` 仅需填写额外非 `COPY` 文件。底层 CI 命令（`plan`、`bake`、`build-test`、`collect`、`merge`、`release`）详见 [CLI 使用手册](docs/cli-reference.md)。

## 进阶文档

`docs/` 下的文档统一使用英文维护；根目录、贡献指南与各镜像 README 保持中英双语同步。

- **架构与契约：** [架构设计](docs/architecture.md) · [清单参考手册](docs/manifest-reference.md) · [CLI 使用手册](docs/cli-reference.md)
- **工程与发布：** [CI/CD 机制](docs/ci-cd.md) · [开发规范指南](docs/development.md) · [发布流程说明](docs/release.md)
- **生命周期与帮助：** [版本生命周期](docs/lifecycle.md) · [常见故障排查](docs/troubleshooting.md) · [贡献指南](CONTRIBUTING_zh.md) · [AGENTS.md](AGENTS.md)
