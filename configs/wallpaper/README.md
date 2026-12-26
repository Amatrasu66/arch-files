# Wallpaper Management (SKWD-Wall v2 on Niri)

Wallpapers live in `~/Pictures/Wallpapers/` and are static only (the ThinkPad E560's HD 520 can't keep up with animated/video wallpapers).
The `skwd-walld` daemon applies them; swaybg is no longer used. Packages: `skwd-wall-v2-bin`, `skwd-deck-bin`, `skwd-paper-bin`.

## Files in this folder -> where they go
- `bin/*` -> `~/.local/bin/`
  - `skwd-wall-open`: opens the picker (`slices`) or the radial wheel (`sandy`, or its alias `radial`)
  - `skwd-transition-rotate`: cycles transitions: sketch, blue sketch, studio vector (crossfade as fallback). Before studio vector it holds the old wallpaper on screen, so the vector animation plays first and the new wallpaper shows only after it (`--hold` re-holds after a restart)
  - `skwd-radial-apply`: applies the wheel's pick and prints `APPLIED <ms> <source>` once the daemon shows it, or `TIMEOUT <ms>`
  - `skwd-studio-vector-prep`: precomputes contours for the studio-vector overlay
  - `skwd-prepare-missing`: watches for new wallpapers and prepares missing drawing and studio-vector assets one at a time
  - `skwd-niri-border-sync`: syncs Niri border colours to the wallpaper theme
- `systemd/*` -> `~/.config/systemd/user/` (`skwd-transition-rotate.service`, `skwd-prepare-missing.{path,service}`, `skwd-niri-border.{path,service}`, `skwd-walld.service.d/override.conf`)
- `skwd-wall-v2/*` -> `~/.config/skwd-wall-v2/` (`config.json`, `radial-wheel/shell.qml`, `studio-vector/shell.qml`)
- `niri/skwd-snippet.kdl`: the layer rules and keybinds (Mod+Alt+W slices, Mod+Ctrl+W radial) from `~/.config/niri/config.kdl`

## Transition behaviour
- **Studio-vector reveal handshake**: after the animation, the overlay waits. The rotator waits for the daemon's render handoff of the new wallpaper, then sends the `reveal` IPC, and only then does the overlay dissolve. If no `reveal` arrives within 3.5 s, the overlay dissolves anyway.
- **Hold safety and orphan watchdog**: a held overlay quits if `play()` came but playback hasn't started within 12 s. While holding, it quits if for 12 s straight neither the staging flag (`next-is-studio-vector`) nor a rotator holding `curated-rotate.lock` exists.
- **Stale runs**: when wallpapers are applied in quick succession, a run whose wallpaper was already replaced is skipped, along with its hold or play.
- **Radial wheel**: picking a wallpaper plays a 560 ms bezier cover (`[0.16, 1, 0.3, 1]`), then runs `skwd-radial-apply`. The cover fades out over 260 ms only after `APPLIED` or `TIMEOUT`. With reduced motion, the cover animation is skipped and the reveal is a 150 ms fade.

After copying (or running `./scripts/configure.sh --module wallpaper`): `systemctl --user daemon-reload && systemctl --user enable --now skwd-prepare-missing.path && systemctl --user restart skwd-transition-rotate`.

`config.json` stores `__HOME__` in `drawing.pack` so the repository stays portable; `scripts/modules/wallpaper.sh` renders it only when `~/.config/skwd-wall-v2/config.json` does not exist yet so runtime state stays intact. Current settings enable `drawing.enabled: true` (`plain` ink) and `transition.durationMs: 750`.
