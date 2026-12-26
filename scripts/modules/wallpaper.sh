#!/usr/bin/env bash
# Deploy SKWD-Wall v2 scripts, systemd units, QML overlays, and initial config
set -euo pipefail

deploy_wallpaper() {
    local dry_run="${DRY_RUN:-0}"
    local wp_dir="$CONFIGS_DIR/wallpaper"
    local skwd_cfg_dir="$XDG_CONFIG_HOME/skwd-wall-v2"

    log_info "Deploying SKWD-Wall v2 scripts, units, and overlays..."

    mkdir -p "$USER_BIN_DIR"
    for s in "$wp_dir"/bin/*; do
        if [[ -f "$s" ]]; then
            local base
            base=$(basename "$s")
            safe_link "$s" "$USER_BIN_DIR/$base"
            if [[ "$dry_run" == "0" ]]; then
                chmod +x "$USER_BIN_DIR/$base"
            fi
        fi
    done

    mkdir -p "$USER_SYSTEMD_DIR"
    for u in "$wp_dir"/systemd/*; do
        if [[ -f "$u" ]]; then
            safe_link "$u" "$USER_SYSTEMD_DIR/$(basename "$u")"
        fi
    done

    if [[ -f "$wp_dir/systemd/skwd-walld.service.d/override.conf" ]]; then
        mkdir -p "$USER_SYSTEMD_DIR/skwd-walld.service.d"
        safe_link "$wp_dir/systemd/skwd-walld.service.d/override.conf" \
            "$USER_SYSTEMD_DIR/skwd-walld.service.d/override.conf"
    fi

    for overlay in radial-wheel studio-vector; do
        if [[ -f "$wp_dir/skwd-wall-v2/$overlay/shell.qml" ]]; then
            safe_link "$wp_dir/skwd-wall-v2/$overlay/shell.qml" \
                "$skwd_cfg_dir/$overlay/shell.qml"
        fi
    done

    # Render config.json only when absent so skwd-walld runtime state stays intact.
    if [[ -f "$wp_dir/skwd-wall-v2/config.json" ]]; then
        if [[ "$dry_run" == "1" ]]; then
            log_info "[DRY-RUN] Render $wp_dir/skwd-wall-v2/config.json -> $skwd_cfg_dir/config.json (if absent)"
        elif [[ ! -e "$skwd_cfg_dir/config.json" ]]; then
            mkdir -p "$skwd_cfg_dir"
            local tmp_cfg
            tmp_cfg=$(mktemp "$skwd_cfg_dir/.config.json.XXXXXX")
            sed "s|__HOME__|${USER_HOME}|g" "$wp_dir/skwd-wall-v2/config.json" > "$tmp_cfg"
            mv "$tmp_cfg" "$skwd_cfg_dir/config.json"
            chmod 600 "$skwd_cfg_dir/config.json"
            record_deployment "file" "$skwd_cfg_dir/config.json"
            log_success "Rendered initial SKWD-Wall config: $skwd_cfg_dir/config.json"
        else
            log_info "Keeping existing runtime config: $skwd_cfg_dir/config.json"
        fi
    fi
}

if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"
    source "$(dirname "${BASH_SOURCE[0]}")/../lib/paths.sh"
    source "$(dirname "${BASH_SOURCE[0]}")/../lib/symlinks.sh"
    deploy_wallpaper
fi
