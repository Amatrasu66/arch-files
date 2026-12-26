#!/usr/bin/env bash
# Development tooling environment setup
set -euo pipefail

deploy_development() {
    log_info "Deploying development environment configurations..."
    if [[ -d "$CONFIGS_DIR/nvim" ]]; then
        safe_link "$CONFIGS_DIR/nvim" "$XDG_CONFIG_HOME/nvim"
    fi
    log_info "Runtime toolchains: Node.js, pnpm, Python pip/uv/pipx/virtualenv, GitHub CLI, Neovim (LazyVim)"
}

if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"
    source "$(dirname "${BASH_SOURCE[0]}")/../lib/paths.sh"
    source "$(dirname "${BASH_SOURCE[0]}")/../lib/symlinks.sh"
    deploy_development
fi
