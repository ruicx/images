# 昇腾 910B 开发镜像

面向鲲鹏 CPU 与昇腾 910B NPU 的 ARM64 开发环境，基于 `ascendai/torch-npu:2.14.0-cann9.2.0-910b-ubuntu22.04-py3.12`。

> English documentation: [README.md](README.md)

## 镜像概览

| 属性 | 说明 |
| --- | --- |
| 镜像地址 | `ghcr.io/ruicx/ascend:2.14.0-cann9.2.0-910b-ubuntu22.04-py3.12` |
| 支持平台 | `linux/arm64` |
| 基础镜像 | `ascendai/torch-npu:2.14.0-cann9.2.0-910b-ubuntu22.04-py3.12`（跟踪上游精确标签，`digest: null`） |
| 默认用户 / 工作目录 / Shell | `root`（UID/GID `0`）/ `/work` / Bash（登录 shell 为 `zsh`） |
| 默认 SSH 模式 | `key-only`（`SSH_USER=root`；未配置 `authorized_keys` 时仍正常启动） |
| 软件源 | `upstream` |

## 快速开始

宿主机需为 ARM64 Linux，具备配套版本的昇腾 910B 固件与驱动（见[昇腾官方兼容性表](https://www.hiascend.com/developer/download/compatibility)）以及 Ascend Docker Runtime。

### 交互式运行

```bash
IMAGE=ghcr.io/ruicx/ascend:2.14.0-cann9.2.0-910b-ubuntu22.04-py3.12
docker pull "$IMAGE"
docker run --rm -it --runtime=ascend -e ASCEND_VISIBLE_DEVICES=0 \
  -e SSH_MODE=disabled --shm-size=8g -v "${PWD}:/work" "$IMAGE"
```

在 NPU 宿主机上运行硬件验证脚本：

```bash
docker run --rm -i --runtime=ascend -e ASCEND_VISIBLE_DEVICES=0 \
  -e SSH_MODE=disabled "$IMAGE" bash -s < src/ascend/tests/npu.sh
```

### 使用 Docker Compose 常驻运行

本地 [docker-compose.yml](docker-compose.yml) 启用 `runtime: ascend`、`8 GiB` 共享内存、`SYS_PTRACE` / `seccomp:unconfined`，映射 SSH `8101:22`，挂载 `./mount` 到 `/work`，并将 `${SSH_CONFIG_DIR:-./secret}` 只读挂载到 `/root/.ssh`：

```bash
docker info --format '{{json .Runtimes}}'  # 确认 ascend runtime 已注册
sudo install -d -o root -g root -m 0700 src/ascend/secret
# 可选：添加公钥以启用 SSH 登录
# sudo install -o root -g root -m 0600 ~/.ssh/id_ed25519.pub src/ascend/secret/authorized_keys
export ASCEND_VISIBLE_DEVICES="$(
  find /dev -maxdepth 1 -regextype posix-extended -regex '/dev/davinci[0-9]+' \
    -printf '%f\n' | sed 's/^davinci//' | sort -n | paste -sd, -
)"
docker compose -f src/ascend/docker-compose.yml up -d
docker compose -f src/ascend/docker-compose.yml exec ascend zsh
```

验证容器内设备与驱动工具：

```bash
docker compose -f src/ascend/docker-compose.yml exec ascend sh -lc \
  'ls /dev/davinci[0-9]* /dev/davinci_manager && npu-smi info'
```

### 手动挂载设备（未安装 Ascend Docker Runtime 时）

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

*（仅挂载 `/usr/local/Ascend/driver`，切勿挂载整个 `/usr/local/Ascend` 以免覆盖容器内 CANN。）*

## 内置内容

- **厂商软件栈：** Ubuntu 22.04、CANN 9.2.0 Toolkit/910B 算子包/NNAL、PyTorch 2.14.0、TorchNPU 2.14.0、Python 3.12.15（保留为默认 `python`/`python3`；登录 shell 与 `/usr/local/bin/ascend-entrypoint` 自动加载 CANN、Bisheng 与 NNAL 环境）。
- **开发工具：** CMake `4.3.2`（SHA-256 校验）、Ninja、GCC、`clangd`、GDB、Git LFS、OpenCV 开发库、`ripgrep`、`fd`、`bat`、`uv`、`ty`、`ruff`，以及 zsh/Oh My Zsh/NvChad/Node.js 开发终端。
- **厂商依赖保护（`ascend-pip-check`）：** 完整保留厂商包版本（`/opt/image-python/base-constraints.txt`），并补充缺失的厂商工具依赖（`plotly`、Python `ninja`、`colorlog`、`msguard`）。仅放行三条经批准的上游诊断（`mindstudio-kl 26.2.0` 的 NumPy 版本要求及 `ms-service-profiler 26.0.0` 缺失的两个 OTLP exporter），其余冲突均阻断构建。

## SSH 登录

入口脚本先加载 CANN，再按 `SSH_MODE` 与 `SSH_USER`（默认 `root`）启动 `sshd`：

- **公钥登录（默认 `SSH_MODE=key-only`）：** 即使 `/root/.ssh/authorized_keys` 缺失或为空也会记录提示并正常启动。可通过 `-v "${HOME}/.ssh/id_ed25519.pub:/root/.ssh/authorized_keys:ro"` 挂载公钥，或在宿主机写入 `src/ascend/secret/authorized_keys`（目录 `0700`、文件 `0600`、`root:root`）。
- **密码登录：** 须显式传 `-e SSH_MODE=password` 并挂载非空 `SSH_PASSWORD_FILE`（镜像内不存储密码）。
- **安全提示：** **root SSH 具有完整容器控制权及挂载目录写权限。** 仅在可信网络暴露端口，优先使用 `key-only` 或设置 `-e SSH_MODE=disabled`。

## 本地构建与可复现性

在原生 ARM64 宿主机仓库根目录执行一键构建与 CPU 烟测：

```bash
image-kit build ascend
```

基础镜像跟踪上游精确标签（`pull: true`），CMake 经 SHA-256 校验；可选开发终端（`DEVSHELL=true`）与未锁版本的共享 Python 开发包清单按批准例外跟随上游更新。需要严格复现时请锁定不可变 `<variant>-<sha12>-<run-id>-<attempt>` 标签或 digest。
