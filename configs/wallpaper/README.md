# Wallpaper Management (SKWD-Wall v2 on Niri)

Wallpapers live in `~/Pictures/Wallpapers/` and are static only (the ThinkPad E560's HD 520 can't keep up with animated/video wallpapers).
The `skwd-walld` daemon applies them; swaybg is no longer used. Packages: `skwd-wall-v2-bin`, `skwd-deck-bin`, `skwd-paper-bin`.

## Files in this folder -> where they go
- `bin/*` -> `~/.local/bin/`
  - `skwd-wall-open`: opens the picker (`slices`) or the radial wheel (`sandy`, or its alias `radial`)
  - `skwd-transition-rotate`: cycles transitions: crossfade, sketch, blue sketch, studio vector. Before studio vector it holds the old wallpaper on screen, so the vector animation plays first and the new wallpaper shows only after it (`--hold` re-holds after a restart)
  - `skwd-studio-vector-prep`: precomputes contours for the studio-vector overlay
  - `skwd-niri-border-sync`: syncs Niri border colours to the wallpaper theme
- `systemd/*` -> `~/.config/systemd/user/` (`skwd-transition-rotate.service`, `skwd-niri-border.{path,service}`, `skwd-walld.service.d/override.conf`)
- `skwd-wall-v2/*` -> `~/.config/skwd-wall-v2/` (`config.json`, `radial-wheel/shell.qml`, `studio-vector/shell.qml`)
- `niri/skwd-snippet.kdl`: the layer rules and keybinds (Mod+Alt+W slices, Mod+Ctrl+W radial) from `~/.config/niri/config.kdl`

After copying: `systemctl --user daemon-reload && systemctl --user restart skwd-transition-rotate`.
