# Theme & Visual Customization Guide

## Visual Philosophy
The desktop utilizes a unified **Catppuccin Mocha** dark aesthetic paired with subtle frosted glassmorphism:
- **Consistent dark background** (`#1e1e2e`).
- **Mauve & warm-mocha highlights**: Mauve (`#cba6f7`) for Fuzzel/GTK interactive accents and frosted rosewater-to-mocha gradient (`#f5e0dc55` → `#6e636b28`) for Niri's focus ring and `recent-windows` switcher.
- **Controlled glassmorphism**: Enabled natively on Kitty (`background_opacity 0.82`, `background_blur 1`, `transparent_background_colors`), `btop` (`theme_background = false`), Luciole (`background_opacity = 0.85`), and Fuzzel (`background=1e1e2e8c`, `selection=45475a88`, `border=cba6f788`), plus Niri compositor rules (`blur true; xray false; noise 0.02`).

## Niri Frosted-Glass Rules Matrix
| Opacity | Targets | Notes |
| --- | --- | --- |
| `0.82` + blur | `antigravity-app`, `orca-ide`, `ai.opencode.desktop` / `opencode-desktop`, `alma`, `Hermes`, `herdr-app`, `t3code` / `com.t3tools.T3Code` | Matches Antigravity & Kitty dark UIs |
| `0.85` + blur | `code` / `Code` / `com.microsoft.VSCode`, `com.anthropic.Claude` / `claude-desktop` / `Claude`, `syspulse` | Slightly higher opacity for text/metric legibility |
| `0.88` + blur | `discord`, `Modesty Settings` (`org.quickshell`) | Preserves embedded media legibility |
| Blur only | `dev.noctalia.luciole` | Keeps native `background_opacity = 0.85` and crisp thumbnails |
| `0.90` + blur (`layer-rule`) | `modesty-command-palette`, `modesty-shortcut-reference` | `modesty-window-switcher` already blurred; `modesty-island` skipped (always-on `1920x1080` layer with `#000000` pills/popups) |
| `0.93` + blur | `brave-browser`, `helium` / `helium-browser` / `Helium`, `google-chrome` / `Google-chrome`, `firefox`, `org.ladybird.Ladybird` / `ladybird` / `Ladybird` | Light glass so videos and white pages remain readable |
| Excluded | Neovim (`catppuccin.lua`), `mochy`, `tunebox`, `mpv`, `REAPER`, `skwd-wall-v2`, `swaylock` | Intentionally kept opaque |

### Skylake HD 520 Blur Load Audit (2026-12-28)
Measured on ThinkPad E560 (`i5-6200U` 2C/4T 15W, `HD Graphics 520` 300–1000 MHz, `HDMI-A-1` `1920x1080 @ 60 Hz`, `scale 1.4`, static PNG wallpaper) with 3 blurred windows open (`brave-browser`, `orca-ide`, `antigravity-app`):
- **Niri CPU**: `10.2%` lifetime avg, `29.0%` of 1 thread (`7.2%` total PC) in a 3s live sample.
- **Niri RAM**: `152 MB` RSS (`25` threads) — negligible blur memory overhead.
- **GPU clock**: spiked `300 → 300 → 1000 MHz` (`883–950 MHz` during active rendering).
- **Thermals**: `48–60°C` CPU package, `44°C` PCH (on AC power).
- **Tuning tips**: Switch `xray false` → `xray true` to blur only the static wallpaper instead of re-blurring live windows behind glass, set browsers to `match is-focused=false`, or lower global `blur { passes 2 }` if stacking 4–5+ blurred windows causes stutter or fan noise.

## Component Implementation Matrix
- **Window Borders**: Niri focus ring `width 2`, `active-gradient from="#f5e0dc55" to="#6e636b28" angle=135 in="srgb"`, `draw-border-with-background false`, `gaps 16`.
- **Modesty Dynamic Island**: Custom QML shell with `AiAgentPill`, `BatteryPill`, `Keycap`, `WindowSwitcher`, `ShortcutReference`, and blurred album-art Media Card.
- **GTK Applications**: `catppuccin-mocha-mauve-standard+default` theme applied across GTK 3 and GTK 4 via `settings.ini` and CSS overrides.
- **Neovim (LazyVim)**: `catppuccin` (`mocha` flavour) with Treesitter/LSP/Snacks/Noice integrations.
- **Icons**: `Papirus-Dark`.
- **Cursors**: `catppuccin-mocha-mauve-cursors` (24px).
- **Fonts**:
  - UI Font: `Adwaita Sans 11`
  - Terminal Font: `Adwaita Mono 11.5` / `JetBrainsMono Nerd Font`
  - Launcher Font: `Inter Variable 12` + `JetBrainsMono Nerd Font 11`
- **Wallpaper**: Static images managed by SKWD-Wall v2 (`skwd-walld`) from `~/Pictures/Wallpapers/`; Swaylock reads `~/.local/share/skwd-wall-v2/lockscreens/wallpaper.png`.
