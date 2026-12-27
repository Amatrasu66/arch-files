# Changelog

## [1.3.0] - 2026-12-28
### Frosted-Glass Blur Rules, HD 520 Load Audit, Audio/BT Fix, Mic Auto-Pause & Git Hygiene
- **Niri Frosted-Glass Blur (`configs/niri/config.kdl`)**: Extended `background-effect { blur true; xray false; noise 0.02 }` from Antigravity to:
  - **`0.82` + blur**: `antigravity-app`, `orca-ide`, `ai.opencode.desktop`/`opencode-desktop`, `alma`, `Hermes`, `herdr-app`, `t3code`/`com.t3tools.T3Code`.
  - **`0.85` + blur**: `code`/`Code`/`com.microsoft.VSCode`, `com.anthropic.Claude`/`claude-desktop`/`Claude`, `syspulse`.
  - **`0.88` + blur**: `discord`, `Modesty Settings` (`org.quickshell`).
  - **Blur only (native opacity preserved)**: `dev.noctalia.luciole` (`background_opacity = 0.85`).
  - **`0.90` + blur (`layer-rule`)**: `modesty-command-palette`, `modesty-shortcut-reference` (`modesty-window-switcher` already blurred; `modesty-island` intentionally skipped because it is an always-on `1920x1080` transparent layer with solid `#000000` pills/popups).
  - **`0.93` + blur (browsers)**: `brave-browser`, `helium`/`helium-browser`/`Helium`, `google-chrome`/`Google-chrome`, `firefox`, `org.ladybird.Ladybird`/`ladybird`/`Ladybird`.
  - **Excluded**: Neovim (`catppuccin.lua`), music players (`mochy`, `tunebox`), `mpv`, `REAPER`, `skwd-wall-v2`, and `swaylock`.
- **`btop` Transparent Background (`configs/terminal/btop.conf`, `scripts/modules/terminal.sh`)**: Set `theme_background = false` so Kitty's native `0.82` glass shows through (`htop` already inherits it).
- **Skylake HD 520 Blur Load Audit (`docs/THEME_AND_APPEARANCE.md`)**: Measured live load on i5-6200U / HD 520 (`1920x1080 @ 60 Hz`, `scale 1.4`) with 3 blurred windows open (`brave-browser`, `orca-ide`, `antigravity-app`): Niri `152 MB` RSS, `10.2%` avg / `29.0%` 1-thread burst (`7.2%` total PC), GPU clock spiking `300 → 900–1000 MHz`, CPU pkg `48–60°C`. Documented `xray true` as the main optimization if load or battery drain becomes noticeable.
- **Audio & Bluetooth Fixes (`configs/audio/`, `configs/misc/systemd-user/wireplumber.service.d/`, `scripts/modules/services.sh`)**:
  - Installed `rtkit 0.14-2` and `alsa-utils 1.2.16-1`; enabled `rtkit-daemon.service`; fixed `/etc/bluetooth` permissions to `755`.
  - Added `wireplumber.service.d/disable-rtkit.conf` (`Environment=DISABLE_RTKIT=1`) so `pipewire`/`pipewire-pulse` stay on `RR 20` / `NI -11` while WirePlumber stays `TS`, preventing `RLIMIT_RTTIME` `SIGKILL` crashes and the cascading `bluez 5.88` `avdtp.c:cancel_request()` segfault.
  - Updated `51-disable-bt-autoswitch.conf` to set `bluetooth.autoswitch-to-headset-profile = true` (enabling the CMF Buds Bluetooth microphone) while keeping `bluez5.enable-msbc = false` and `bluez5.enable-hw-volume = true`.
- **Mic Auto-Pause (`configs/misc/bin/mic-auto-pause`, `configs/misc/systemd-user/mic-auto-pause.service`)**: Added an event-driven `pactl subscribe` + `playerctl` daemon that pauses playing MPRIS media whenever a real microphone capture stream opens (ignoring `cava`, `pavucontrol`, `easyeffects`, `bluez_capture_internal`, and monitor streams) and resumes only players it paused after `1.0 s`.
- **Git Configuration Hygiene (`configs/shell/gitconfig.template`, `configs/shell/git-ignore`)**: Documented `init.defaultBranch = main`, global `core.excludesfile = ~/.config/git/ignore`, GitHub noreply email (preventing `GH007`), and HTTPS credential flow via `gh auth git-credential` (removing stray `pushinsteadof` SSH rewrites and `core.hookspath=/dev/null` overrides on local repos).
- **Packages**: Updated `packages/packages-explicit.txt` (`126` explicit: `114` native + `12` AUR, `978` total; added `rtkit 0.14-2` and `alsa-utils 1.2.16-1`).

## [1.2.0] - 2026-12-27
### Intent Search, Bluetooth Fix, App Launch Optimization & System Cleanup
- **Modesty Intent Search (`upstream/modesty/`)**: Added `services/ShortcutSearch.js` (stopword filtering, concept/synonym expansion, `Mod`/`Win`/`Meta` to `Super` aliases, light stemming, typo tolerance, relevance ranking, and noise trimming) and wired it into `ShortcutReference.qml` and `ShortcutSettings.qml` (`modesty-customizations.patch`). Searching natural-language phrases (such as `"see what all apps i have installed in one place"`) now ranks **Best matches** at the top instead of requiring exact substrings.
- **Modesty Bluetooth Fix (`upstream/modesty/patches/modesty-customizations.patch`)**: Updated `services/Radio.qml` and `scripts/bluetooth.py` to stop active scanning before connecting, track `isScanning`/`helperStderr`, add a `cancelFallback` timer, and retry transient `org.bluez.Error.InProgress: br-connection-busy` errors (verified with CMF Buds).
- **Flags & Desktop Entries (`configs/browsers/`, `scripts/modules/browsers.sh`)**: Added `claude-desktop-flags.conf` (`--password-store=gnome-libsecret`), `code-flags.conf` (`--ozone-platform-hint=auto`, `--enable-wayland-ime`), `discord.desktop` Wayland override, and synced `mimeapps.list` (`x-scheme-handler/t3code=com.t3tools.T3Code.desktop`).
- **Startup & AppImage Optimizations (Live Host)**:
  - **OpenCode Desktop**: Extracted the `299 MB` AppImage once to `~/.local/share/opencode/squashfs-root` (removed `--appimage-extract-and-run`), checkpointed `opencode.db`, removed stale CLI `2.2.7-x64` (`247 MB`, keeping `v2.6.7`), and removed `.bak` desktop file.
  - **Orca**: Extracted `orca-linux.AppImage` (`1.4.324`) to `~/Applications/Orca/app/`, dropped old `1.4.290` `squashfs-root`, repointed `~/.local/bin/orca-ide` directly to `resources/bin/orca-ide` (skipping the `5 s` poll loop), and cleared `~/.cache/orca/appimage/` (`922 MB`).
  - **Alma**: Extracted `0.4.3064` to `~/Applications/alma/app/`, replaced broken `0.4.3060` wrapper/symlink with a clean launcher script, updated URL handler, and cleared `~/.alma/npm-cache` (`427 MB`).
  - **Hermes Desktop**: Set `HERMES_DISABLE_LAZY_INSTALLS=1` with the packaged binary (dropping `default-plugins` preflight from `20.1 s` to `0.2–0.3 s` while preserving on-demand gateway mode and all 6 plugins) and cleared `pnpm`/`uv` package caches (`~1.3 GB`).
- **System Cleanup (`~15 GB` Total Reclaimed, `79G` → `64G` used)**:
  - Removed 6 stale `wine-extension-*.desktop` files and corrupt empty `~/.local/share/mime/mime.cache` (fixing Chromium/Electron `ALIAS_LIST_OFFSET=44` error).
  - Removed 12 stale Fontconfig `cache-7` files and rebuilt with `fc-cache -f`.
  - Removed dead autostart `~/.config/autostart/com.google.Gemini.desktop` and leftover `~/.config/Gemini` (`62 MB`).
  - Resized oversized launcher icons to `256x256` (`orca.png`, `tunebox.png`, `com.t3tools.T3Code.desktop.png`) and removed `mochy.png.bak-1024`.
  - Compacted `cliphist` DB (`237 MB` → `32 KB`) and expanded `~/.config/swaylock/config` `image=` path to match `skwd-walld`'s `swaylock.json` sync target.
  - Removed Claude Desktop's broken `6.6 GB` Cowork VM bundle (`vsock` module not loaded), Discord's unused `912 MB` `phoenix-2.0.101321` staged build and caches (`1.5G` → `574M`, keeping active `app-1.0.174`), stale `agy.*.old` (`353 MB`), leftover `~/Applications/*.tar.gz` archives (`118 MB`), Trash (`30 MB`), orphaned `~/.local/share/umu` (`1.5 GB`), `~/.cache/yay/*` (`2.5 GB`), and ran `pnpm store prune` (`899 MB`).
  - Left Brave, Antigravity live caches, `~/.cache/codex-runtimes`, and `~/.cache/huggingface` untouched.
- **Packages**: Updated `packages/packages-explicit.txt` (`124` explicit: `112` native + `12` AUR, `976` total) and `packages/packages-foreign.txt` (added `t3code-bin 0.1.18-1`).
- **Docs & Validation**: Added `services/ShortcutSearch.js` check to `scripts/validate.sh`; updated `README.md`, `upstream/modesty/README.md`, `docs/CUSTOMIZATIONS.md`, `docs/DOTFILES_INVENTORY.md`, `docs/KEYBINDINGS.md`, `docs/TROUBLESHOOTING.md`, and `packages/package-notes.md`.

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
