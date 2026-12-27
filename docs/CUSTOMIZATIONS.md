# Customizations & Modifications Inventory

This document catalogs every behavioral and visual customization implemented across the system.

## 1. Niri Compositor
- **Scrollable Tiling**: Infinite horizontal ribbon workflow.
- **Gaps**: 16 logical pixels around windows.
- **Focus Ring**: Frosted warm-mocha gradient (`from="#f5e0dc55" to="#6e636b28" angle=135 in="srgb"`), width 2, rendered with `prefer-no-csd` and `draw-border-with-background false`.
- **Glassmorphism Window/Layer Rules**: Matching opacity (`0.82`) and frosted blur/noise on `antigravity-app`, Fuzzel (`^launcher$`), and `^modesty-window-switcher$`.
- **Native Alt+Tab Switcher**: Niri `recent-windows` with live GPU previews (`Alt+Tab`, `Alt+Shift+Tab`, `Alt+grave`, `Alt+Shift+grave`).
- **Startup & Force Quit**: Built-in hotkey overlay disabled (`skip-at-startup`), `Mod+Shift+Slash` opens Modesty's Universal Shortcut Reference, and `Mod+Shift+Q` runs `niri-kill-focused-app` to terminate tray-lingering apps.
- **Display Output Scaling**: HDMI output fixed to `1.4` scale with `1920x1080@60Hz`. Internal laptop panel disabled.

## 2. Modesty Dynamic Island (QuickShell)
- **Top Center Dynamic Island**: Collapsed idle state showing media status, clock, and system stats; patch expanded to 51 modified files including `MediaCard.qml`, `Media.qml`, `CalendarMenu.qml`, `ClockViewport.qml`, `TrayMenu.qml`, `RecorderMenu.qml`, `Stage.qml`, and `recording.py`.
- **Hover & Expand**: Interactively opens control center, audio slider, network list, and settings.
- **Custom Additions**: `AiAgentPill.qml` (`ai-agent-status.py` with `/proc` ancestor matching), `BatteryPill.qml` (peripheral battery polling with anti-flicker cache), `Keycap.qml` (shared keycap UI primitive), `WindowSwitcher.qml`, `ShortcutReference.qml` (`sync_shortcuts.py` parsing Niri `recent-windows`, Luciole, SKWD-Wall, and Neovim), and `ShortcutSearch.js` (local intent search with stopwords, synonyms, key aliases, stemming, typo tolerance, and relevance ranking shared by `ShortcutReference.qml` and `ShortcutSettings.qml`).
- **Bluetooth Reliability**: `services/Radio.qml` and `scripts/bluetooth.py` stop active scanning before connecting, surface helper stderr, add a cancel timeout fallback, and retry transient `br-connection-busy` BlueZ errors.
- **Lock Screen**: Native Wayland session lock implementation in `LockContent.qml`.

## 3. Terminal (Kitty) & Launcher (Fuzzel)
- **Kitty Glassmorphism**: Opacity 0.82 with background blur enabled and `transparent_background_colors` matching dark-grey CLI tool blocks (`#3d3d3d`..`#2f2f2f` at `@0.82`).
- **Cursor Effects**: Animated cursor trail with decay and light blue highlight (`#89b4fa`).
- **Font**: Adwaita Mono 11.5pt.
- **Fuzzel Glassmorphism**: Translucent Catppuccin Mocha palette (`background=1e1e2e8c`, `selection=45475a88`, `border=cba6f788`).

## 4. Wallpaper Stack (SKWD-Wall v2)
- Static wallpapers via `skwd-walld` (`drawing.enabled: true`, `transition.durationMs: 750`), curated transition rotation, studio-vector reveal handshake, and radial wheel.
- `skwd-prepare-missing` + `skwd-prepare-missing.{path,service}` auto-prepares drawing and studio-vector assets when new images are added to `~/Pictures/Wallpapers`.
- Swaylock background points to `~/.local/share/skwd-wall-v2/lockscreens/wallpaper.png`.

## 5. Browsers, File Manager & Portals
- **Brave**: Safe Wayland Ozone flags (`--ozone-platform-hint=auto`, `--force-dark-mode`); aggressive VA-API/zero-copy flags removed to avoid Skylake GPU crashes.
- **Chrome, Claude, VS Code, Discord & Electron**: Dedicated `chrome-flags.conf`, `electron-flags.conf`, `code-flags.conf` (Wayland Ozone + IME), `claude-desktop-flags.conf` (`--password-store=gnome-libsecret`), and `discord.desktop` Wayland override.
- **Luciole File Manager**: Default `inode/directory` handler and `org.freedesktop.impl.portal.FileChooser=luciole` portal backend, with `GTK_USE_PORTAL=1` (`20-luciole-portal.conf`) and Nautilus hidden (`org.gnome.Nautilus.desktop`).
- **MIME Associations**: Added URL handlers for `alma`, `claude-cli`, `codex`, `browndust2`, `t3code`, updated `antigravity-app.desktop`, and `text/javascript` → VS Code.
- **Startup & AppImage Optimizations**: OpenCode Desktop, Orca, and Alma run from extracted directories rather than `--appimage-extract-and-run` or FUSE mounts; `orca-ide` links directly to `resources/bin/orca-ide`; Hermes launches its packaged binary with `HERMES_DISABLE_LAZY_INSTALLS=1`.

## 6. Audio, Editor & System
- **WirePlumber**: `51-disable-bt-autoswitch.conf` disables mSBC wideband SCO (`bluez5.enable-msbc = false`) while keeping HFP/HSP and hardware volume enabled for Intel 7265 stability.
- **Neovim (LazyVim)**: Catppuccin Mocha theme, LSP/Mason tooling (`vtsls`, `pyright`, `ruff`, `html-lsp`, `css-lsp`, `json-lsp`, `lua-language-server`, `prettier`, `stylua`), custom keymaps, and snippets (`configs/nvim/`).
- **Pacman**: `[multilib]` enabled and `[ladybird]` repository added (`system/pacman/pacman.conf`).

## 7. Inactivity & Power Management
- **Multi-stage Inactivity**:
  - 10 minutes: Screen lock via Modesty IPC.
  - 1 hour: System suspend.
  - 6 hours: Clean system shutdown (persisted across suspends using boot ID and session tracking).
