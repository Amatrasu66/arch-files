# Theme & Visual Customization Guide

## Visual Philosophy
The desktop utilizes a unified **Catppuccin Mocha** dark aesthetic paired with subtle frosted glassmorphism:
- **Consistent dark background** (`#1e1e2e`).
- **Mauve & warm-mocha highlights**: Mauve (`#cba6f7`) for Fuzzel/GTK interactive accents and frosted rosewater-to-mocha gradient (`#f5e0dc55` → `#6e636b28`) for Niri's focus ring and `recent-windows` switcher.
- **Controlled glassmorphism**: Enabled on Kitty (`background_opacity 0.82`, `background_blur 1`, `transparent_background_colors`), Fuzzel (`background=1e1e2e8c`, `selection=45475a88`, `border=cba6f788`), `antigravity-app` (`opacity 0.82`, `blur true`, `noise 0.02`), and `^modesty-window-switcher$`.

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
