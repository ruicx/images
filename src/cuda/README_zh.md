# CUDA 开发镜像

基于 NVIDIA CUDA `devel` 的 Linux `amd64` 开发环境，内置 CUDA、C/C++ 与 Python 工具链、交互式开发 shell 及可选 SSH 服务。

> English documentation: [README.md](README.md)

## 镜像概览

| 属性 | 说明 |
| --- | --- |
| 镜像地址 | `ghcr.io/ruicx/cuda:12.8.2-devel-ubuntu24.04` · `ghcr.io/ruicx/cuda:12.6.3-devel-ubuntu24.04` |
| 支持平台 | `linux/amd64` |
| 基础镜像 | `nvidia/cuda:12.8.2-devel-ubuntu24.04` · `nvidia/cuda:12.6.3-devel-ubuntu24.04`（跟踪上游精确标签，`digest: null`） |
| 默认用户 / 工作目录 / Shell | `luciole`（`1000:1000`，免密 `sudo`）/ `/work` / Bash（登录 shell 为 `zsh`） |
| 默认 SSH 模式 | `key-only`（`SSH_USER=luciole`；未配置 `authorized_keys` 时仍正常启动；默认禁止 root SSH） |
| 软件源 | `upstream`（构建期可通过 `PACKAGE_MIRROR=aliyun` 切换阿里云源） |

## 快速开始

宿主机需为 `amd64`，并安装兼容的 NVIDIA 驱动与 [NVIDIA Container Toolkit](https://docs.nvidia.com/datacenter/cloud-native/container-toolkit/latest/install-guide.html)。

### 交互式运行

```bash
docker pull ghcr.io/ruicx/cuda:12.8.2-devel-ubuntu24.04
docker run --rm -it --gpus all -e SSH_MODE=disabled \
  -v "${PWD}:/work" ghcr.io/ruicx/cuda:12.8.2-devel-ubuntu24.04
```

进入容器后运行 `nvidia-smi`、`nvcc --version`、`cmake --version`、`python3 --version` 验证环境。

### 后台常驻容器

```bash
docker run --rm -d --name cuda-dev --gpus all -e SSH_MODE=disabled \
  -v "${PWD}:/work" ghcr.io/ruicx/cuda:12.8.2-devel-ubuntu24.04 sleep infinity
docker exec -it cuda-dev zsh
docker stop cuda-dev
```

*（Linux 宿主机上挂载目录中新写入的文件归属 UID/GID `1000`；只读目录请加 `:ro`。）*

## SSH 远程登录

共享入口脚本（`/usr/local/bin/docker-entrypoint`）按 `SSH_MODE` 与 `SSH_USER`（默认 `luciole`）管理 `sshd`。请仅向可信网络接口暴露 22 端口。

### 公钥登录（默认 `SSH_MODE=key-only`）

将公钥挂载至 `/home/luciole/.ssh/authorized_keys`（或在启动后通过 `docker exec` 写入；公钥缺失或为空时仅记录提示，不影响容器启动）：

```bash
docker run --rm -d --name cuda-dev --gpus all \
  -p 127.0.0.1:2222:22 \
  -v "${HOME}/.ssh/id_ed25519.pub:/home/luciole/.ssh/authorized_keys:ro" \
  -v "${PWD}:/work" \
  ghcr.io/ruicx/cuda:12.8.2-devel-ubuntu24.04 sleep infinity
ssh -p 2222 luciole@localhost
```

### 密码登录

镜像内不存储任何密码。传入 `-e SSH_MODE=password` 并通过 `SSH_PASSWORD_FILE` 挂载权限受限的密码文件：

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

> **安全提示：** `luciole` 拥有免密 `sudo` 权限，SSH 登录即具备完整容器控制权。使用完毕请删除临时密码文件，限制端口监听范围，优先使用 `key-only` 或 `disabled`。

## 内置工具

- **编译与构建：** CUDA（`nvcc`）、GCC、CMake `4.3.2`、Ninja、`clangd`、GDB、Git LFS、OpenCV 开发库、`ripgrep`、`fd`、`bat`
- **Python 生态：** 发行版 Python 3 + 头文件 + `venv` + `pip`，以及 `vendor/image-kit/assets/python-dev-requirements.txt` 中的共享开发包（`uv`、`ty`、`ruff` 等）
- **开发终端（`DEVSHELL=true`）：** `zsh`、Oh My Zsh、Neovim + NvChad（预配置离线可用的 `ty server` Python LSP）、NVM + Node.js LTS、`fzf`、`eza`、`starship`、`sheldon`、`zoxide`、`witr`
- **不包含：** `llama.cpp` 不内置在镜像中，如需使用请单独运行官方 `llama.cpp` 容器。

## 构建期自定义与本地构建

在 [image.yml](image.yml) 中配置自定义变体（`DEFAULT_USER`、`DEFAULT_UID`、`DEFAULT_GID`、`DEFAULT_GROUPS`、`WORKSPACE_DIR`、`DEVSHELL`、`TZ`、`mirror`、`runtime.ssh.mode`）。当 `DEFAULT_USER=root` 时，省略 `DEFAULT_UID`、`DEFAULT_GID` 与 `DEFAULT_GROUPS`。

在仓库根目录执行一键本地构建与烟测（需先完成 `git submodule update --init --recursive` 与 `uv sync --locked --extra dev`）：

```bash
image-kit build cuda/12.8.2-devel-ubuntu24.04
```

### 可复现性例外说明

- 基础镜像跟踪上游精确标签（`digest: null`）并启用 `pull: true`。
- 经批准的例外：可选开发终端（`DEVSHELL=true`）、未锁版本的共享 Python 开发包清单及 CMake 下载 URL 跟随上游更新。需要严格复现时，请锁定不可变的 `<variant>-<sha12>-<run-id>-<attempt>` 标签或 `@sha256:<digest>`（通过 `docker buildx imagetools inspect <image>` 获取）。
