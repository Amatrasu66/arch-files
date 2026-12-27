#!/usr/bin/env bash
# Deploy Kitty glassmorphic terminal configuration
set -euo pipefail

deploy_terminal() {
    log_info "Deploying Kitty and btop configurations..."
    safe_link "$CONFIGS_DIR/terminal/kitty.conf" "$XDG_CONFIG_HOME/kitty/kitty.conf"
    safe_link "$CONFIGS_DIR/terminal/btop.conf" "$XDG_CONFIG_HOME/btop/btop.conf"
}

if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"
    source "$(dirname "${BASH_SOURCE[0]}")/../lib/paths.sh"
    source "$(dirname "${BASH_SOURCE[0]}")/../lib/symlinks.sh"
    deploy_terminal
fi
