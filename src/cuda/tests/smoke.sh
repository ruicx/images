#!/bin/bash
# Smoke-test the CUDA development image from inside the built container.
set -euo pipefail

test "$(uname -m)" = "x86_64"
test "$(id -u)" -eq 1000
test "$(id -un)" = "luciole"
test "${SSH_USER}" = "luciole"
test "${WORKSPACE_DIR}" = "/work"
test "${PWD}" = "${WORKSPACE_DIR}"
test "${SSH_MODE}" = "key-only"
test "${PACKAGE_MIRROR}" = "upstream"
command -v nvcc >/dev/null
nvcc --version
python3 --version
python --version
python3 -m pip --version
python -m pip --version
cmake --version | grep -F "cmake version 4.3.2"
ninja --version
git --version
git lfs version
gdb --version | head -n 1
clangd --version | head -n 1
rg --version | head -n 1
fd --version
bat --version
sudo -n true
test -d "${WORKSPACE_DIR}"
test -w "${WORKSPACE_DIR}"
test -x /usr/local/bin/docker-entrypoint
test "$(getent passwd luciole | cut -d: -f7)" = "/bin/zsh"
command -v zsh >/dev/null
command -v nvim >/dev/null
command -v ty >/dev/null
ty --version
grep -Fq 'cmd = { "ty", "server" }' "${HOME}/.config/nvim/lua/configs/lspconfig.lua"
grep -Fq 'vim.lsp.enable({ "html", "cssls", "ty" })' \
    "${HOME}/.config/nvim/lua/configs/lspconfig.lua"
command -v eza >/dev/null
command -v starship >/dev/null
test -x "${HOME}/.fzf/bin/fzf"
test -x "${HOME}/.local/bin/sheldon"
test -x "${HOME}/.local/bin/zoxide"
grep -Fx "PasswordAuthentication no" /etc/ssh/sshd_config.d/99-dev-image.conf
grep -Fx "PermitRootLogin no" /etc/ssh/sshd_config.d/99-dev-image.conf
grep -Fx "AllowUsers luciole" /etc/ssh/sshd_config.d/99-dev-image-user.conf
if pgrep -x sshd >/dev/null; then
    echo "sshd must not run when the entrypoint is bypassed" >&2
    exit 1
fi

# Key-only mode starts sshd with a notice when authorized_keys is empty.
key_notice="$(SSH_MODE=key-only /usr/local/bin/docker-entrypoint true 2>&1)"
printf '%s\n' "${key_notice}" | grep -Fq "SSH awaits a public key"
pgrep -x sshd >/dev/null
sudo -n pkill -x sshd

# Key-only mode uses the manifest-selected non-root SSH account.
printf '%s\n' 'ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIGeneratedForSmokeTestOnly image-test' \
    >/home/luciole/.ssh/authorized_keys
SSH_MODE=key-only /usr/local/bin/docker-entrypoint true
pgrep -x sshd >/dev/null
sudo -n pkill -x sshd
: >/home/luciole/.ssh/authorized_keys

# Password mode starts sshd while the selected account remains locked by default.
test "$(sudo -n passwd --status luciole | awk '{print $2}')" = "L"
SSH_MODE=password /usr/local/bin/docker-entrypoint true
pgrep -x sshd >/dev/null
test "$(sudo -n passwd --status luciole | awk '{print $2}')" = "L"
sudo -n pkill -x sshd

# A runtime-mounted password file unlocks the account without storing a password in the image.
password_file="$(mktemp)"
trap 'rm -f "${password_file}"' EXIT
printf '%s' 'SmokeTestOnly-ChangeMe-9384' >"${password_file}"
SSH_MODE=password SSH_PASSWORD_FILE="${password_file}" \
    /usr/local/bin/docker-entrypoint true
pgrep -x sshd >/dev/null
test "$(sudo -n passwd --status luciole | awk '{print $2}')" = "P"
sudo -n pkill -x sshd
