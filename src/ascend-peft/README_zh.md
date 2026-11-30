# 昇腾 PEFT 训练镜像

基于 [ascend](../ascend/README_zh.md) 的 ARM64 昇腾 910B 训练镜像，通过 `requirements.txt` 叠加 PEFT 微调依赖，同时严格保留父镜像的 PyTorch、TorchNPU 与 CANN 版本。

> English documentation: [README.md](README.md)

## 镜像概览

| 属性 | 说明 |
| --- | --- |
| 镜像地址 | `ghcr.io/ruicx/ascend-peft:2.14.0-cann9.2.0-910b-ubuntu22.04-py3.12` |
| 支持平台 | `linux/arm64` |
| 基础镜像 | [ascend](../ascend/README_zh.md)（通过 `ascend_base` 继承 `2.14.0-cann9.2.0-910b-ubuntu22.04-py3.12`） |
| 默认用户 / 工作目录 / Shell | `root` / `/work` / Bash（登录 shell 为 `zsh`，继承自父镜像） |
| 默认 SSH 模式 | `key-only`（`SSH_USER=root`，继承自父镜像） |

## 快速开始

宿主机需具备昇腾 910B 驱动与 Ascend Docker Runtime（详见[父镜像指南](../ascend/README_zh.md#快速开始)）：

```bash
IMAGE=ghcr.io/ruicx/ascend-peft:2.14.0-cann9.2.0-910b-ubuntu22.04-py3.12
docker pull "$IMAGE"
docker run --rm -it --runtime=ascend -e ASCEND_VISIBLE_DEVICES=0 \
  -e SSH_MODE=disabled --shm-size=8g -v "${PWD}:/work" "$IMAGE"
```

也可通过本地 [docker-compose.yml](docker-compose.yml) 启动常驻容器（挂载 `./mount` 到 `/work`，`${SSH_CONFIG_DIR:-./secret}` 只读挂载到 `/root/.ssh`）：

```bash
sudo install -d -o root -g root -m 0700 src/ascend-peft/secret
# 可选：添加公钥以启用 SSH 登录
# sudo install -o root -g root -m 0600 ~/.ssh/id_ed25519.pub src/ascend-peft/secret/authorized_keys
export ASCEND_VISIBLE_DEVICES=0
docker compose -f src/ascend-peft/docker-compose.yml up -d
```

## 软件包与约束策略

- 修改 [requirements.txt](requirements.txt) 可调整应用依赖（当前包含 `accelerate`、`huggingface-hub`、`peft`、`transformers`、`torchvision`，源自 `minifly` 训练依赖，但不内置 `minifly` 本体、CUDA 专属源、模型权重或数据集）。
- 安装脚本 `vendor/image-kit/scripts/python/ascend-python-packages.sh` 会严格应用父镜像的 `/opt/image-python/base-constraints.txt` 并执行 `ascend-pip-check`，任何试图替换 PyTorch、TorchNPU 或 CANN 的依赖都会导致构建失败。
- 由于应用依赖未锁死小版本，训练复现请锁定不可变的 `<variant>-<sha12>-<run-id>-<attempt>` 标签或 digest。

## 验证与本地构建

在原生 ARM64 宿主机仓库根目录执行（自动通过 `ascend_base` 构建并测试本地 `ascend`）：

```bash
image-kit build ascend-peft
```

CPU 烟测会执行 `ascend-pip-check`、校验 `torch` 与 `torch-npu` 版本与父镜像约束完全一致并打印已安装的 PEFT 包版本。在 NPU 宿主机上，请先运行父镜像的 `src/ascend/tests/npu.sh`，再运行实际训练脚本验证算子支持。
