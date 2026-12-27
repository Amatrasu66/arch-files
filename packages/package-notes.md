# Package Inventory & Architecture Notes

## Overview
The reference system runs Arch Linux (x86_64) on a Lenovo ThinkPad E560.
The package set is highly curated and minimal, consisting of:
- **112 Explicit Native Packages** (via official Arch repositories, including `[multilib]` and `[ladybird]`)
- **12 Explicit Foreign / AUR Packages** (managed via `yay-bin`; auto-built `yay-bin-debug` split package excluded from `packages-foreign.txt`)
- **0 Flatpaks**
- **852 Automatic Dependencies**
- **Total Packages:** 976

## Key Choices & Justifications

### 1. Compositor & Shell
- **niri**: Modern scrollable-tiling Wayland compositor. Provides dynamic horizontal tile strip workflow and native `recent-windows` Alt+Tab previews.
- **quickshell**: Native QtQuick/QML desktop shell framework powering the Modesty Dynamic Island and Control Center.
- **xwayland-satellite**: Runs XWayland outside the compositor process, improving reliability.
- **skwd-wall-v2-bin** / **skwd-deck-bin** / **skwd-paper-bin**: Static wallpaper daemon, picker, and drawing/studio-vector transition stack (replacing swaybg at runtime).
- **swaylock**: Wayland screen locker (complemented by Modesty Dynamic Island lockscreen).
- **fuzzel**: Extremely fast, lightweight Wayland application launcher and dmenu replacement styled in Catppuccin Mocha glassmorphism.

### 2. File Management & Browsers
- **luciole**: Default Wayland file manager and XDG `FileChooser` portal backend (replacing `thunar`, with Nautilus hidden via desktop override).
- **brave-bin**, **helium-browser-bin**, **google-chrome**, **firefox**, **ladybird**: Browser stack; `[ladybird]` custom pacman repo configured in `/etc/pacman.conf`.

### 3. Audio & Multimedia
- **PipeWire Stack**: `pipewire`, `pipewire-pulse`, `pipewire-alsa`, and `wireplumber` session manager.
- Hardware routing supports internal speakers, HDMI audio (Panasonic TV), and Bluetooth (CMF Buds via bluez5 with mSBC disabled in `51-disable-bt-autoswitch.conf` for Intel 7265 stability).
- Media & recording: `cava`, `mpv`, `yt-dlp`, `gpu-screen-recorder`, `slurp`, and `reaper`.

### 4. Graphics & Hardware Acceleration
- **Intel HD Graphics 520 (Skylake GT2)**: Driven by `i915` kernel module, `mesa`, `vulkan-intel`, `intel-media-driver`, plus diagnostics (`intel-gpu-tools`, `libva-utils`, `vulkan-tools`).
- Brave uses safe Wayland Ozone flags (`brave-flags.conf`); VA-API LinuxGL/zero-copy/ignore-gpu-blocklist flags were removed after repeated GPU process crashes on Skylake.

### 5. Development, AI & Virtualization
- Runtime stack: `nodejs`, `npm`, `pnpm`, `clang`, `lld`, Python (`python-pip`, `uv`, `python-pipx`, `python-virtualenv`), `neovim` (LazyVim), `visual-studio-code-bin`, `github-cli`, `lazygit`, `tree-sitter-cli`, `jq`, `socat`, `android-udev`.
- AI & Desktop apps: `antigravity`, `claude-desktop`, `openai-codex`, `t3code-bin`, `discord`.
- Virtualization & Networking: `qemu-base`, `qemu-system-x86`, `edk2-ovmf`, `virtiofsd`, `tailscale`.
