# Arch Linux System Architecture Overview

## Executive Summary
This document provides an engineering overview of the reference Arch Linux system configuration, captured directly from a Lenovo ThinkPad E560. The environment is architected around the modern Wayland protocol, utilizing **Niri** (a scrollable-tiling Wayland compositor) and **Modesty** (a dynamic island desktop shell built on QuickShell/QtQuick).

## Architectural Pillars

### 1. Compositor & Window Management
- **Compositor**: Niri (x86_64 Wayland).
- **Paradigm**: Scrollable tiling on an infinite horizontal strip with native `recent-windows` Alt+Tab live previews.
- **Visual Rules**: Frosted warm-mocha gradient focus ring, `draw-border-with-background false`, and matching glassmorphic blur/opacity on `antigravity-app`, Fuzzel (`^launcher$`), and `^modesty-window-switcher$`.
- **Display Scaling & Resolution**: External HDMI 1080p @ 60Hz scaled at 1.4x (effective logical viewport: 1371x771). Internal laptop display eDP-1 is disabled.
- **XWayland**: Handled via `xwayland-satellite` (out-of-process isolation).

### 2. Desktop Shell, Wallpaper & File Manager
- **Framework**: QuickShell (QtQuick/QML).
- **Shell Project**: Modesty (`https://github.com/sandeepbist/Modesty.git`) at commit `690af8b` with a 51-file customizations patch and 14 custom additions (`AiAgentPill`, `BatteryPill`, `Keycap`, `WindowSwitcher`, `ShortcutReference`, compositor adapter, command history/providers).
- **Components Provided**:
  - Top Dynamic Island (collapsed status pill, AI agent pill, battery pill, hovered expansion, clock pill).
  - Quick Settings Control Center (Wi-Fi, Bluetooth, Audio Sink/Source, Display scaling, Power).
  - Native Wayland Lockscreen (`ext-session-lock-v1` integration) + Swaylock backed by `skwd-wall-v2` lockscreen image.
  - Media player card, calendar view, notification history, quick notes, command canvas, and 348-binding Universal Shortcut Reference (`Mod+Shift+Slash`).
- **Wallpaper Stack**: SKWD-Wall v2 (`skwd-walld`, `skwd-transition-rotate`, `skwd-prepare-missing`) with curated drawing and studio-vector transitions plus radial wheel picker.
- **File Manager**: Luciole (`inode/directory` default and XDG `FileChooser=luciole` portal with `GTK_USE_PORTAL=1`; Nautilus desktop entry hidden).

### 3. Audio & Multimedia
- **Server**: PipeWire with `wireplumber` session manager.
- **Compatibility**: PulseAudio API emulation (`pipewire-pulse`) and ALSA bridge (`pipewire-alsa`).
- **Routing**: Active Bluetooth A2DP/HFP profile (CMF Buds) alongside HDMI stereo output; `51-disable-bt-autoswitch.conf` disables mSBC wideband SCO for Intel 7265 stability.

### 4. Visual Theme
- **Palette**: Catppuccin Mocha with Mauve and frosted warm-mocha accents.
- **Toolkit Integration**: GTK 3/4 with `catppuccin-mocha-mauve-standard+default`, Qt Fusion with dark palette, Neovim (LazyVim) in Catppuccin Mocha, and Papirus-Dark icons.
- **Glassmorphic Accents**: Applied to Kitty (`background_opacity 0.82`, `background_blur 1`, `transparent_background_colors`), Fuzzel (`background=1e1e2e8c`), `antigravity-app`, and `^modesty-window-switcher$`.
