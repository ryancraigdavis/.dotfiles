#!/usr/bin/env bash
# Install everything the dotfiles expect, on Debian 13 (trixie). Safe to re-run.
#
#   ./packages.sh                 run every default step
#   ./packages.sh neovim font     run only the named steps
#   ./packages.sh docker          opt-in step, not part of the default run
#   ./packages.sh --list          show step names
set -euo pipefail

NVIM_VERSION="${NVIM_VERSION:-stable}"
NODE_VERSION="${NODE_VERSION:-22}"
NVM_VERSION="${NVM_VERSION:-v0.42.0}"

DEFAULT_STEPS=(apt fd neovim font node npm_tools rust uv uv_tools claude doppler nvim_plugins)
OPTIONAL_STEPS=(docker)

APT_PACKAGES=(
  # base
  git curl wget ca-certificates gnupg xz-utils unzip jq tree bash-completion
  # build
  build-essential cmake pkg-config python3-dev python3-pip python3-venv
  # terminal
  alacritty tmux fontconfig xclip wl-clipboard
  # cli
  ripgrep fd-find zoxide gh lazygit starship git-delta sd just
  # neovim linters, formatters, debugger
  clangd clang-format cppcheck gdb shellcheck shfmt yamllint efm-langserver
)

NPM_TOOLS=(pyright prettier eslint_d vscode-langservers-extracted @devcontainers/cli)
UV_TOOLS=(ruff neovim-remote)

declare -A NVIM_ARCH=([amd64]=x86_64 [arm64]=arm64)

NVIM_LOCK="$HOME/.config/nvim/lazy-lock.json"

export NVM_DIR="$HOME/.nvm"
export PATH="$HOME/.local/bin:$HOME/.cargo/bin:$PATH"

log() { printf '\n==> %s\n' "$*"; }

with_nvm() { bash -c '. "$NVM_DIR/nvm.sh" && "$@"' _ "$@"; }

step_apt() {
  sudo apt-get update
  sudo apt-get install -y "${APT_PACKAGES[@]}"
}

# Debian names the binary fdfind.
step_fd() {
  mkdir -p "$HOME/.local/bin"
  ln -sfn "$(command -v fdfind)" "$HOME/.local/bin/fd"
}

# trixie ships 0.10; the LSP config needs 0.11+.
step_neovim() {
  local name="nvim-linux-${NVIM_ARCH[$(dpkg --print-architecture)]}"
  sudo rm -rf "/opt/$name"
  curl -fsSL "https://github.com/neovim/neovim/releases/download/$NVIM_VERSION/$name.tar.gz" | sudo tar -xz -C /opt
  sudo ln -sfn "/opt/$name/bin/nvim" /usr/local/bin/nvim
}

step_font() {
  local dir="$HOME/.local/share/fonts/JetBrainsMonoNerdFont"
  mkdir -p "$dir"
  curl -fsSL https://github.com/ryanoasis/nerd-fonts/releases/latest/download/JetBrainsMono.tar.xz | tar -xJ -C "$dir"
  fc-cache -f
}

# PROFILE=/dev/null keeps the installer from editing the symlinked .bashrc.
step_node() {
  curl -fsSL "https://raw.githubusercontent.com/nvm-sh/nvm/$NVM_VERSION/install.sh" | PROFILE=/dev/null bash
  with_nvm nvm install "$NODE_VERSION"
  with_nvm nvm alias default "$NODE_VERSION"
}

step_npm_tools() { with_nvm npm install -g "${NPM_TOOLS[@]}"; }

step_rust() {
  curl --proto '=https' --tlsv1.2 -fsSL https://sh.rustup.rs | sh -s -- -y --no-modify-path --component rust-analyzer
}

step_uv() { curl -fsSL https://astral.sh/uv/install.sh | UV_NO_MODIFY_PATH=1 sh; }

step_uv_tools() { printf '%s\n' "${UV_TOOLS[@]}" | xargs -n1 uv tool install --force; }

step_claude() { curl -fsSL https://claude.ai/install.sh | bash; }

step_doppler() {
  curl -fsSL 'https://packages.doppler.com/public/cli/gpg.DE2A7741A397C129.key' | sudo gpg --dearmor --yes -o /usr/share/keyrings/doppler-archive-keyring.gpg
  echo "deb [signed-by=/usr/share/keyrings/doppler-archive-keyring.gpg] https://packages.doppler.com/public/cli/deb/debian any-version main" | sudo tee /etc/apt/sources.list.d/doppler-cli.list >/dev/null
  sudo apt-get update
  sudo apt-get install -y doppler
}

# Installs plugins at the versions pinned in lazy-lock.json. Needs ./link.sh to have run.
# First boot rewrites the lockfile, so it is put back before restoring.
step_nvim_plugins() {
  local pinned
  pinned="$(mktemp)"
  cp "$NVIM_LOCK" "$pinned"
  with_nvm nvim --headless +qa
  cp "$pinned" "$NVIM_LOCK"
  with_nvm nvim --headless "+Lazy! restore" +qa
  with_nvm nvim --headless "+TSUpdateSync" +qa
  nvim_starts_clean
}

# nvim exits 0 even when the config errors, so check its output.
nvim_starts_clean() { ! with_nvm nvim --headless +qa 2>&1 | grep -i -E "error|not installed"; }

step_docker() {
  sudo install -m 0755 -d /etc/apt/keyrings
  sudo curl -fsSL https://download.docker.com/linux/debian/gpg -o /etc/apt/keyrings/docker.asc
  sudo chmod a+r /etc/apt/keyrings/docker.asc
  echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/debian $(. /etc/os-release && echo "$VERSION_CODENAME") stable" | sudo tee /etc/apt/sources.list.d/docker.list >/dev/null
  sudo apt-get update
  sudo apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
  sudo usermod -aG docker "$USER"
}

list_steps() {
  echo "default:  ${DEFAULT_STEPS[*]}"
  echo "optional: ${OPTIONAL_STEPS[*]}"
}

run_step() {
  declare -F "step_$1" >/dev/null || { echo "unknown step: $1" >&2; list_steps >&2; exit 2; }
  log "$1"
  "step_$1"
}

run_steps() { for step in "$@"; do run_step "$step"; done; }

next_steps() {
  cat <<'EOF'

==> done. Open a new terminal, then:
  ~/.netrc               # add by hand: git credentials
  gh auth login          # GitHub CLI
  claude                 # Claude Code
  doppler login          # secrets
  nvim +"Copilot auth"   # GitHub Copilot
EOF
}

main() {
  [ "${1:-}" = "--list" ] && { list_steps; exit 0; }
  [ "$#" -gt 0 ] || set -- "${DEFAULT_STEPS[@]}"
  run_steps "$@"
  next_steps
}

main "$@"
