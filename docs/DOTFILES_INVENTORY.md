# Complete Dotfiles Forensic Inventory

| Application | Original Path | Repository Path | File Type | Status | Purpose | Dependencies | Machine Specific | Sensitive |
|---|---|---|---|---|---|---|---|---|
| **Niri** | `~/.config/niri/config.kdl` | `configs/niri/config.kdl` | KDL | Customized | Compositor layout, window rules, keybindings, animations | `niri` | Yes (Monitor names/scale) | No |
| **Kitty** | `~/.config/kitty/kitty.conf` | `configs/terminal/kitty.conf` | Conf | Customized | Catppuccin Mocha terminal theme, glassmorphism, fonts | `kitty` | No | No |
| **btop** | `~/.config/btop/btop.conf` | `configs/terminal/btop.conf` | Conf | Customized | System monitor with `theme_background = false` to inherit Kitty glass | `btop` | No | No |
| **Fuzzel** | `~/.config/fuzzel/fuzzel.ini` | `configs/launcher/fuzzel.ini` | INI | Customized | App launcher & dmenu styling, colors, layout | `fuzzel` | Yes (`output=HDMI-A-1`) | No |
| **Zsh** | `~/.zshrc` | `configs/shell/zshrc` | Shell | Customized | Fast interactive shell, history, fzf, autosuggestions | `zsh`, `fzf` | No | No |
| **Bash** | `~/.bashrc` | `configs/shell/bashrc` | Shell | Customized | Fallback shell configuration & environment | `bash` | No | No |
| **Git** | `~/.gitconfig` | `configs/shell/gitconfig.template` | INI | Sanitized Template | Git author name/email, `defaultBranch = main`, global excludesfile | `git` | No | Yes (User credentials sanitized) |
| **Git Ignore** | `~/.config/git/ignore` | `configs/shell/git-ignore` | Text | Customized | Minimal global ignore rules (`.DS_Store`, `Thumbs.db`, swap files) | `git` | No | No |
| **Brave** | `~/.config/brave-flags.conf` | `configs/browsers/brave-flags.conf` | Conf | Customized | Safe Wayland Ozone & dark-mode flags for Skylake HD 520 | `brave-bin` | Yes (Intel Skylake) | No |
| **Chrome** | `~/.config/chrome-flags.conf` | `configs/browsers/chrome-flags.conf` | Conf | Customized | Wayland Ozone and IME flags | `google-chrome` | No | No |
| **Claude Desktop** | `~/.config/claude-desktop-flags.conf` | `configs/browsers/claude-desktop-flags.conf` | Conf | Customized | Secret-service keyring flag (`--password-store=gnome-libsecret`) | `claude-desktop` | No | No |
| **VS Code** | `~/.config/code-flags.conf` | `configs/browsers/code-flags.conf` | Conf | Customized | Wayland Ozone and IME flags | `visual-studio-code-bin` | No | No |
| **Discord** | `~/.local/share/applications/discord.desktop` | `configs/browsers/discord.desktop` | Desktop | Customized | User override adding Wayland Ozone and IME flags | `discord` | No | No |
| **Electron** | `~/.config/electron-flags.conf` | `configs/browsers/electron-flags.conf` | Conf | Customized | Wayland Ozone and IME flags for Electron apps | Electron apps | No | No |
| **MIME** | `~/.config/mimeapps.list` | `configs/browsers/mimeapps.list` | Desktop | Customized | Default applications (`luciole`, `brave`, `antigravity-app`, `alma`, `t3code`, etc.) | Core desktop | No | No |
| **Nautilus Hide** | `~/.local/share/applications/org.gnome.Nautilus.desktop` | `configs/file-manager/org.gnome.Nautilus.desktop` | Desktop | Customized | Hides Nautilus desktop entry in favor of Luciole | `luciole` | No | No |
| **Thunar** | `~/.config/Thunar/uca.xml` | `configs/file-manager/uca.xml` | XML | Preserved | Historical Thunar custom right-click actions | `thunar` | No | No |
| **Thunar Accels** | `~/.config/Thunar/accels.scm` | `configs/file-manager/accels.scm` | Scheme | Preserved | Historical Thunar keyboard shortcuts | `thunar` | No | No |
| **Neovim** | `~/.config/nvim/` | `configs/nvim/` | Lua/JSON | Customized | LazyVim IDE config, Catppuccin Mocha, LSP/Mason, snippets | `neovim` | No | No |
| **Environment (Luciole)** | `~/.config/environment.d/20-luciole-portal.conf` | `configs/misc/environment.d/20-luciole-portal.conf` | Conf | Customized | Sets `GTK_USE_PORTAL=1` for Luciole file chooser | `luciole` | No | No |
| **XDG Portals** | `~/.config/xdg-desktop-portal/{niri-,}portals.conf` | `configs/misc/xdg-desktop-portal/{niri-,}portals.conf` | Conf | Customized | Portal backend routing (`FileChooser=luciole`, GNOME capture) | `xdg-desktop-portal` | No | No |
| **WirePlumber BT** | `~/.config/wireplumber/wireplumber.conf.d/51-disable-bt-autoswitch.conf` | `configs/audio/wireplumber/51-disable-bt-autoswitch.conf` | Conf | Customized | Enables HFP/HSP autoswitch for CMF Buds mic; disables mSBC SCO for Intel 7265 | `wireplumber` | Yes (Intel 7265) | No |
| **WirePlumber RTKit Drop-in** | `~/.config/systemd/user/wireplumber.service.d/disable-rtkit.conf` | `configs/misc/systemd-user/wireplumber.service.d/disable-rtkit.conf` | Systemd | Customized | Sets `DISABLE_RTKIT=1` to avoid `RLIMIT_RTTIME` `SIGKILL` and BlueZ `avdtp` crashes | `wireplumber`, `rtkit` | No | No |
| **Mic Auto-Pause** | `~/.local/bin/mic-auto-pause` | `configs/misc/bin/mic-auto-pause` | Python | Customized | Event-driven `pactl subscribe` + `playerctl` daemon pausing media during mic use | `libpulse`, `playerctl`, `python` | No | No |
| **Mic Auto-Pause Unit** | `~/.config/systemd/user/mic-auto-pause.service` | `configs/misc/systemd-user/mic-auto-pause.service` | Systemd | Customized | Starts `mic-auto-pause` in the user session | `systemd` | No | No |
| **Force Quit** | `~/.local/bin/niri-kill-focused-app` | `configs/misc/bin/niri-kill-focused-app` | Python | Customized | Terminates focused Niri window process (`Mod+Shift+Q`) | `niri`, `python` | No | No |
| **SKWD Prep Missing** | `~/.local/bin/skwd-prepare-missing` | `configs/wallpaper/bin/skwd-prepare-missing` | Python | Customized | Prepares missing drawing and studio-vector wallpaper assets | `skwd-wall-v2-bin` | No | No |
| **SKWD Path/Service** | `~/.config/systemd/user/skwd-prepare-missing.{path,service}` | `configs/wallpaper/systemd/skwd-prepare-missing.{path,service}` | Systemd | Customized | Watches `~/Pictures/Wallpapers` for new images | `systemd` | No | No |
| **Swaylock** | `~/.config/swaylock/config` | `configs/lockscreen/swaylock.conf` | Conf | Customized | Standby screen locker using `skwd-wall-v2` lockscreen image | `swaylock` | No | No |
| **Lock Session** | `~/.local/bin/lock-session` | `configs/lockscreen/lock-session.sh` | Shell | Customized | Modesty Dynamic Island lockscreen IPC trigger | `quickshell` | No | No |
| **GTK 3** | `~/.config/gtk-3.0/settings.ini` | `configs/gtk/gtk3-settings.ini` | INI | Customized | GTK 3 theme, dark mode, icons, fonts | `gtk3` | No | No |
| **GTK 4** | `~/.config/gtk-4.0/settings.ini` | `configs/gtk/gtk4-settings.ini` | INI | Customized | GTK 4 theme, dark mode, icons, fonts | `gtk4` | No | No |
| **GTK CSS** | `~/.config/gtk-3.0/gtk.css` | `configs/gtk/gtk3.css` | CSS | Customized | Custom GTK 3 style overrides | `gtk3` | No | No |
| **XSettingsd** | `~/.config/xsettingsd/xsettingsd.conf` | `configs/gtk/xsettingsd.conf` | Conf | Customized | X11/XWayland theme and font hinting sync | `xsettingsd` | No | No |
| **Swayidle** | `~/.config/swayidle/config` | `configs/misc/swayidle/config` | Conf | Customized | Inactivity triggers (10m lock, 1h sleep, 6h poweroff) | `swayidle` | No | No |
| **Power Menu** | `~/.local/bin/desktop-power-menu` | `configs/misc/bin/desktop-power-menu` | Shell | Customized | Fuzzel-driven lock, suspend, shutdown menu | `fuzzel` | No | No |
| **Quick Settings** | `~/.local/bin/desktop-quick-settings` | `configs/misc/bin/desktop-quick-settings` | Shell | Customized | Fuzzel-driven Wi-Fi, BT, audio, display menu | `fuzzel`, `wpctl` | Yes (Display scale actions) | No |
| **Modesty Clip** | `~/.local/bin/modesty-clipboard` | `configs/misc/bin/modesty-clipboard` | Shell | Customized | Wayland clipboard history picker | `cliphist`, `fuzzel` | No | No |
| **Inactivity** | `~/.local/bin/session-inactivity-manager` | `configs/misc/bin/session-inactivity-manager` | Shell | Customized | Persistent inactivity power manager | `systemd`, `notify-send` | No | No |
| **Waybar** | Historical Backup | `configs/waybar/config.jsonc` | JSONC | Preserved | Former Waybar status bar config | `waybar` | No | No |
