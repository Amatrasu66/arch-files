# Upstream Projects Registry & Audit

## 1. Modesty (`sandeepbist/Modesty`)
- **Remote**: `https://github.com/sandeepbist/Modesty.git`
- **Installed Commit**: `690af8b`
- **Location**: `~/App/Modesty` (Symlinked to `~/.config/quickshell`)
- **Local Modifications**:
  - 51-file diff captured in `upstream/modesty/patches/modesty-customizations.patch` (sanitized portable paths)
  - 14 custom additions in `upstream/modesty/additions/`: `AiAgentPill.qml`, `BatteryPill.qml`, `Keycap.qml`, `ShortcutReference.qml`, `WindowSwitcher.qml`, `ai-agent-status.py`, `sync_shortcuts.py`, `shortcut_registry.json`, `CommandHistory.qml`, `CommandProviders.js`, `Compositor.qml`, and `integrations/compositor/*`

## 2. SKWD-Wall v2 (`skwd-wall-v2-bin`, `skwd-deck-bin`, `skwd-paper-bin`)
- **Location**: `~/.config/skwd-wall-v2/`, `~/.local/bin/skwd-*`, `~/.config/systemd/user/skwd-*`
- **Role**: Static wallpaper daemon, Slices & Radial Wheel pickers, curated drawing/studio-vector transition rotation, reveal handshake, and `skwd-prepare-missing` asset watcher (replaces `swaybg` at runtime).

## 3. Luciole (`luciole`)
- **Role**: Default Wayland file manager and XDG `FileChooser` portal backend (`GTK_USE_PORTAL=1`), replacing `thunar`.

## 4. LazyVim (`LazyVim/LazyVim`)
- **Location**: `~/.config/nvim/` (`configs/nvim/`)
- **Role**: Neovim IDE starter configured with Catppuccin Mocha, LSP/Mason tooling, keymaps, and snippets.

## 5. Dynamic Island Hyprland (`St0rmosu/dynamic-island-hyprland`)
- **Remote**: `https://github.com/St0rmosu/dynamic-island-hyprland.git`
- **Installed Commit**: `fdbc40f`
- **Location**: `~/customization/references/dynamic-island-hyprland`
- **Role**: Reference code for desktop island layout and lockscreen architecture.

## 6. Waybar (`Alexays/Waybar`)
- **Remote**: `https://github.com/Alexays/Waybar.git`
- **Role**: Former status bar. Replaced by Modesty. Configs preserved in `configs/waybar/`.
