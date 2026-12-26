# Changelog

## [1.1.0] - 2026-12-26
### Live System Sync (Desktop, Modesty, Wallpaper, Neovim, Packages)
- **Niri**: Frosted warm-mocha focus ring gradient, `draw-border-with-background false`, `antigravity-app` blur/opacity rule, `modesty-window-switcher` layer rule, native `recent-windows` Alt+Tab previews, `hotkey-overlay { skip-at-startup }`, `Mod+Shift+Slash` bound to Universal Shortcut Reference, and `Mod+Shift+Q` bound to `niri-kill-focused-app`.
- **Modesty (`upstream/modesty/`)**: Regenerated `modesty-customizations.patch` (now 51 modified files, up from 38) with sanitized portable paths; refreshed `ai-agent-status.py`, `sync_shortcuts.py`, `AiAgentPill.qml`, `ShortcutReference.qml`, and `shortcut_registry.json`; added `components/Keycap.qml`, `modules/island/BatteryPill.qml`, and `modules/switcher/WindowSwitcher.qml`.
- **Kitty & Fuzzel**: Added `transparent_background_colors` in `kitty.conf` and translucent glassmorphism palette in `fuzzel.ini`.
- **Browsers, Electron & File Manager**: Switched `brave-flags.conf` to crash-safe Wayland flags for Skylake HD 520; added `chrome-flags.conf` and `electron-flags.conf`; updated `mimeapps.list` (`luciole` default file manager, `antigravity-app`, `alma`, `claude-cli`, `codex`, `browndust2`, JS → VS Code); added `20-luciole-portal.conf`, `FileChooser=luciole` in XDG portal configs, and `org.gnome.Nautilus.desktop` hide override.
- **Audio**: Added `configs/audio/wireplumber/51-disable-bt-autoswitch.conf` (disables mSBC wideband SCO while keeping HFP/HSP active for Intel 7265).
- **Wallpaper (`configs/wallpaper/`)**: Added `skwd-prepare-missing` + `skwd-prepare-missing.{path,service}`; synced `skwd-wall-v2/config.json` (`drawing.enabled: true`, `transition.durationMs: 750`); updated `swaylock.conf` to use the `skwd-wall-v2` lockscreen image.
- **Neovim (LazyVim)**: Added full `~/.config/nvim/` configuration (`configs/nvim/`) with Catppuccin Mocha, LSP/Mason setup, keymaps, and snippets, deployed via `scripts/modules/development.sh`.
- **System & Packages**: Updated `system/pacman/pacman.conf` (`[multilib]` + `[ladybird]`), `packages/*` (106 explicit native, 11 explicit AUR, 930 total), and `profiles/{default,development}/packages.txt` (93 / 117 packages).
- **Automation & Docs**: Updated `browsers.sh`, `development.sh`, `services.sh`, `file-manager.sh`, `validate.sh`, `README.md`, `CUSTOMIZATIONS.md`, `DOTFILES_INVENTORY.md`, `KEYBINDINGS.md`, `package-notes.md`, and `configs/wallpaper/README.md`.

## [1.0.0] - 2026-11-14
### Initial Complete Forensic Audit & Repository Architecture
- Complete hardware inventory for Lenovo ThinkPad E560.
- Full package categorization (78 native explicit, 7 AUR explicit, 0 flatpaks).
- Extracted and sanitized configuration files for Niri, Kitty, Fuzzel, Thunar, Swaylock, Swayidle, and GTK.
- Documented Modesty QuickShell upstream project with local patch file.
- Preserved former Waybar configuration for modular alternative deployment.
- Created modular Bash installation and deployment framework with dry-run support.
- Generated complete AI-Agent deployment specification (`AGENTS.md`).
