# Complete Software & Application Inventory

## Application Classification & Mapping

| Application | Category | Version | Package Source | Executable Path | Configuration Location | Status |
|---|---|---|---|---|---|---|
| **Niri** | Window Management | 26.04-2 | Official Arch (`extra`) | `/usr/bin/niri` | `~/.config/niri/config.kdl` | Active / Running |
| **Quickshell / Modesty** | Desktop Shell / UI | 0.3.2-1 | Official Arch (`extra`) | `/usr/bin/quickshell` | `~/App/Modesty` -> `~/.config/quickshell` | Active / Running (51-file patch + 14 additions) |
| **SKWD-Wall v2** | Wallpaper Daemon | 1.0.0_beta.29-1 | AUR (`skwd-wall-v2-bin`) | `/usr/bin/skwd-walld` | `~/.config/skwd-wall-v2/` | Active / Running |
| **SKWD-Deck / Paper** | Wallpaper Pickers | 1.0.0_beta.29-1 | AUR (`skwd-deck-bin`, `skwd-paper-bin`) | `~/.local/bin/skwd-wall-open` | `~/.config/skwd-wall-v2/` | Active / Configured |
| **Kitty** | Terminal Emulator | 0.51.1-1 | Official Arch (`extra`) | `/usr/bin/kitty` | `~/.config/kitty/kitty.conf` | Active / Glassmorphic |
| **Zsh** | Shell | 5.9.3-1 | Official Arch (`core`) | `/usr/bin/zsh` | `~/.zshrc` | Active Shell |
| **Fuzzel** | Application Launcher | 1.15.1-1 | Official Arch (`extra`) | `/usr/bin/fuzzel` | `~/.config/fuzzel/fuzzel.ini` | Active / Glassmorphic |
| **Luciole** | File Manager & Portal | 1.3.0-1 | Official Arch (`extra`) | `/usr/bin/luciole` | `~/.config/xdg-desktop-portal/`, `20-luciole-portal.conf` | Active Default |
| **Swaylock** | Screen Locker | 1.8.6-1 | Official Arch (`extra`) | `/usr/bin/swaylock` | `~/.config/swaylock/config` | Configured / Standby |
| **Swaybg** | Wallpaper Daemon | 1.2.2-1 | Official Arch (`extra`) | `/usr/bin/swaybg` | `~/.config/systemd/user/swaybg.service` | Installed / Disabled (replaced by SKWD-Wall v2) |
| **PipeWire** | Sound Server | 1:1.6.12-1 | Official Arch (`extra`) | `/usr/bin/pipewire` | `/usr/share/pipewire/` | Active / Running |
| **WirePlumber** | Audio Session Manager | 0.5.21-1 | Official Arch (`extra`) | `/usr/bin/wireplumber` | `~/.config/wireplumber/wireplumber.conf.d/` | Active (Intel 7265 mSBC disabled) |
| **NetworkManager** | Network Service | 1.58.1-3 | Official Arch (`extra`) | `/usr/bin/nmcli` | `/etc/NetworkManager/` | Active / Running |
| **Tailscale** | Mesh VPN | 1.106.6-1 | Official Arch (`extra`) | `/usr/bin/tailscale` | System service | Installed |
| **Bluez** | Bluetooth Daemon | 5.88-1 | Official Arch (`extra`) | `/usr/bin/bluetoothctl` | `/etc/bluetooth/` | Active / Running |
| **Brave Browser** | Web Browser | 1:1.101.68-1 | AUR (`brave-bin`) | `/usr/bin/brave` | `~/.config/brave-flags.conf` | Active Default (safe Skylake flags) |
| **Helium Browser** | Web Browser | 0.23.4.1-1 | AUR (`helium-browser-bin`) | `/usr/bin/helium` | Default `mailto` handler | Installed |
| **Google Chrome** | Web Browser | 159.0.8154.112-1 | AUR (`google-chrome`) | `/usr/bin/google-chrome-stable` | `~/.config/chrome-flags.conf` | Installed |
| **Firefox** | Web Browser | 162.0.2-1 | Official Arch (`extra`) | `/usr/bin/firefox` | Fallback browser | Installed |
| **Ladybird** | Web Browser | 2026.52.0-1 | Custom repo (`[ladybird]`) | `/usr/bin/Ladybird` | System defaults | Installed |
| **Visual Studio Code** | Code Editor | 1.151.1-2 | AUR (`visual-studio-code-bin`) | `/usr/bin/code` | `~/.config/Code/` | Installed |
| **Neovim (LazyVim)** | Modal Text Editor | 0.13.0-1 | Official Arch (`extra`) | `/usr/bin/nvim` | `~/.config/nvim/` (`configs/nvim/`) | Configured / Default Markdown |
| **Antigravity** | AI IDE | 2.42.0-1 | AUR (`antigravity`) | `/opt/Antigravity/antigravity` | Niri glass rule (`antigravity-app`) | Active |
| **Claude Desktop** | AI Desktop | 20.3155.1-1 | AUR (`claude-desktop`) | `/usr/bin/claude-desktop` | System defaults | Installed |
| **OpenAI Codex** | AI CLI | 0.180.0-1 | Official Arch (`extra`) | `/usr/bin/codex` | System defaults | Installed |
| **Discord** | Communication | 1:1.0.177-1 | Official Arch (`extra`) | `/usr/bin/discord` | System defaults | Installed |
| **REAPER** | DAW / Audio | 7.86-1 | Official Arch (`extra`) | `/usr/bin/reaper` | `~/.config/REAPER/` | Installed |
| **QEMU / OVMF / virtiofsd** | Virtualization | 11.2.0-1 | Official Arch (`extra`) | `/usr/bin/qemu-system-x86_64` | System defaults | Installed |
| **Node.js** | Runtime Environment | 26.15.1-1 | Official Arch (`extra`) | `/usr/bin/node` | System defaults | Installed |
| **GitHub CLI** | Developer CLI | 2.108.0-1 | Official Arch (`extra`) | `/usr/bin/gh` | `~/.config/gh/` | Installed |
| **uv** | Python Package Manager | 0.14.0-1 | Official Arch (`extra`) | `/usr/bin/uv` | User environment | Installed |
