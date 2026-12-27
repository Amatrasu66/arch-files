# Troubleshooting & Operational Guide

This guide covers common issues, diagnostics, and operational remedies for the `arch-files` desktop environment.

---

## 1. Display & Compositor Diagnostics

### 1.1 Blank Screen or Wrong Monitor Output
* **Symptom:** Display remains blank or starts on an unintended monitor upon launching Niri.
* **Diagnosis:** Niri binds display output rules by hardware connector name. The default reference configuration binds `HDMI-A-1`.
* **Fix:**
  1. Switch to a TTY (`Ctrl+Alt+F3`).
  2. Query active monitor names:
     ```bash
     niri msg outputs
     ```
  3. Edit `~/.config/niri/config.kdl` and locate the `output` block:
     ```kdl
     output "eDP-1" { // Replace HDMI-A-1 with your connector (e.g. eDP-1, DP-1)
         mode "1920x1080@60"
         scale 1.0
     }
     ```
  4. Save and reload Niri with `Mod+Shift+R` or restart the session.

### 1.2 HiDPI / Scaling Blur or Incorrect Scale
* **Symptom:** Interface appears too small or overly enlarged.
* **Fix:** Adjust the `scale` value in `~/.config/niri/config.kdl`. For typical 1080p laptop displays, `scale 1.0` or `1.25` is recommended. For 4K displays, use `1.5` or `2.0`. Fractional scaling is handled natively by Niri with Wayland clients.

---

## 2. Desktop Shell: Modesty (QuickShell)

### 2.1 Modesty Dynamic Island Does Not Appear
* **Symptom:** Wallpaper loads, but the Dynamic Island top pill does not render.
* **Diagnosis:** QuickShell service failed to start or encountered a missing QML dependency.
* **Fix:**
  1. Inspect the systemd user service status:
     ```bash
     systemctl --user status quickshell.service
     ```
  2. Launch QuickShell interactively in a terminal to inspect real-time QML errors:
     ```bash
     quickshell
     ```
  3. Verify that `~/.config/quickshell` correctly points to your Modesty installation:
     ```bash
     readlink ~/.config/quickshell
     # Expected: $HOME/App/Modesty
     ```
  4. Ensure all required Qt6 declarative modules and Python dependencies are present:
     ```bash
     sudo pacman -S --needed quickshell qt6-declarative qt6-5compat python
     ```

### 2.2 Dynamic Island Audio Visualizer (Cava) Stalled
* **Symptom:** Music is playing, but audio bars inside Modesty do not animate.
* **Fix:**
  1. Verify Cava configuration exists at `~/.config/modesty/cava.conf`.
  2. Check that PipeWire audio is capturing your active output:
     ```bash
     wpctl status
     ```
  3. Ensure `cava` is installed and can read audio from PipeWire.

---

## 3. Session Locking & Idle Management

### 3.1 Lock Screen Authentication Fails
* **Symptom:** Swaylock does not accept your password or displays an authentication error.
* **Diagnosis:** Swaylock requires PAM configuration at `/etc/pam.d/swaylock`.
* **Fix:**
  1. Check if `/etc/pam.d/swaylock` exists. If missing, copy from system template:
     ```bash
     sudo cp /etc/pam.d/system-auth /etc/pam.d/swaylock
     ```
  2. Test lock manually from a terminal:
     ```bash
     lock-session
     ```

### 3.2 System Suspends Unexpectedly or Inactivity Fails
* **Symptom:** System does not lock after 10 minutes of inactivity.
* **Fix:**
  1. Verify `swayidle.service` is running:
     ```bash
     systemctl --user status swayidle.service
     ```
  2. Ensure `session-inactivity-manager` helper is executable:
     ```bash
     chmod +x ~/.local/bin/session-inactivity-manager
     ```
  3. Inspect power management log:
     ```bash
     journalctl --user-unit=swayidle.service -b
     ```

---

## 4. Audio & Media Controls

### 4.1 No Audio or Sound Routed to Incorrect Device
* **Symptom:** Audio playback produces no sound or plays through built-in speakers instead of headphones/Bluetooth.
* **Fix:**
  1. Query available sinks:
     ```bash
     wpctl status
     ```
  2. Find your desired Sink ID and set it as the system default:
     ```bash
     wpctl set-default <SINK_ID>
     ```
  3. Unmute volume if muted:
     ```bash
     wpctl set-mute @DEFAULT_AUDIO_SINK@ 0
     wpctl set-volume @DEFAULT_AUDIO_SINK@ 50%
     ```

### 4.2 Media Player Keys (`XF86AudioPlay`, etc.) Not Responding
* **Symptom:** Keyboard media shortcuts do not control music playback.
* **Fix:** Ensure `playerctl` is installed and an MPRIS-compatible media player (e.g. Brave, Spotify, MPV) is running. Test with:
  ```bash
  playerctl status
  playerctl play-pause
  ```

---

## 5. Clipboard & Application Launcher

### 5.1 Clipboard History (`Mod+V`) Empty
* **Symptom:** Pressing `Mod+V` shows an empty Fuzzel menu even after copying text.
* **Fix:**
  1. Check that `cliphist` and `wl-clipboard` are installed:
     ```bash
     sudo pacman -S --needed wl-clipboard cliphist
     ```
  2. Verify that the clipboard watcher service is active:
     ```bash
     systemctl --user status cliphist.service
     ```
  3. If inactive, start it:
     ```bash
     systemctl --user enable --now cliphist.service
     ```

### 5.2 Fuzzel Does Not Open on Correct Monitor
* **Symptom:** Fuzzel launcher opens on an inactive or disconnected display.
* **Fix:** In `~/.config/fuzzel/fuzzel.ini`, remove or comment out any explicit `output=` line to allow Fuzzel to dynamically attach to the currently focused display.

---

## 6. Hardware-Specific Fixes & Portals

### 6.1 Brave GPU Process Crashes on Intel HD Graphics 520 (Skylake)
* **Symptom:** Repeated GPU crashes or software-rendering fallback in Brave.
* **Fix:** Keep `~/.config/brave-flags.conf` minimal (`--ozone-platform-hint=auto` and `--force-dark-mode`). Avoid `VaapiVideoDecodeLinuxGL`, `VaapiVideoDecoder`, `--ignore-gpu-blocklist`, and `--enable-zero-copy` on Skylake.

### 6.2 Bluetooth Headset Mic, `bluez 5.88` Crash & RTKit `SIGKILL` (Intel 7265)
* **Symptom:** Headset microphone drops, produces SCO errors, or WirePlumber crashes with `status=9/KILL` (`RLIMIT_RTTIME`) triggering a `bluez 5.88` `avdtp.c:cancel_request()` segfault (which can leave Brave's audio service stuck showing "try restarting your device").
* **Fix:**
  1. Keep `rtkit` and `alsa-utils` installed with `rtkit-daemon.service` enabled, and ensure `/etc/bluetooth` has mode `755`.
  2. Deploy `configs/misc/systemd-user/wireplumber.service.d/disable-rtkit.conf` (`Environment=DISABLE_RTKIT=1`) so `pipewire` and `pipewire-pulse` keep `RR 20` realtime scheduling while WirePlumber runs as normal `TS`.
  3. Deploy `configs/audio/wireplumber/51-disable-bt-autoswitch.conf` (`bluetooth.autoswitch-to-headset-profile = true`, `bluez5.enable-msbc = false`, `bluez5.enable-hw-volume = true`).
  4. Restart services:
     ```bash
     systemctl --user daemon-reload
     systemctl --user restart wireplumber
     ```
  5. Optional: `mic-auto-pause.service` (`~/.local/bin/mic-auto-pause`) automatically pauses active MPRIS media while the mic is recording and resumes only what it paused after `1.0 s`.

### 6.10 Git Push Failures (`GH007`, SSH `pushinsteadof`, Hooks Disabled)
* **Symptom:** Automated agents or CLI pushes fail with `GH007: Your push would publish a private email address` or `Permission denied (publickey)` on HTTPS remotes.
* **Fix:**
  * Set global `user.email` to your GitHub noreply address (`<id>+<user>@users.noreply.github.com`), `init.defaultBranch = main`, and `core.excludesfile = ~/.config/git/ignore`.
  * Remove stray per-repo `url.git@github.com:.pushinsteadof=https://github.com/` rewrites (so HTTPS uses `gh auth git-credential`), remove outdated per-repo `user.email` overrides, and remove `core.hookspath=/dev/null` unless intentionally bypassing hooks.

### 6.11 Niri Blur Load on Intel HD Graphics 520 (Skylake)
* **Observation:** With `scale 1.4` fractional scaling and `xray false`, 3 blurred windows keep Niri around `10%` avg / `29%` 1-thread burst CPU and push HD 520 clocks to `900–1000 MHz`.
* **Mitigation:** Switch `xray false` → `xray true` to blur only the static wallpaper, limit browser blur to `match is-focused=false`, or reduce global `blur { passes 2 }`.

### 6.3 File Chooser Still Opens GTK Instead of Luciole
* **Fix:** Verify `~/.config/environment.d/20-luciole-portal.conf` (`GTK_USE_PORTAL=1`) and `org.freedesktop.impl.portal.FileChooser=luciole` in `~/.config/xdg-desktop-portal/{niri-,}portals.conf`, then restart portals:
  ```bash
  systemctl --user restart xdg-desktop-portal
  ```

### 6.4 SKWD-Wall New Wallpaper Falls Back to Plain Fade
* **Fix:** New images need drawing/studio-vector assets prepared. Enable the watcher or run the helper manually:
  ```bash
  systemctl --user enable --now skwd-prepare-missing.path
  ~/.local/bin/skwd-prepare-missing
  ```

### 6.5 Modesty Bluetooth Fails with `org.bluez.Error.InProgress: br-connection-busy`
* **Symptom:** Connecting saved headphones/earbuds while discovery is active fails with `br-connection-busy`.
* **Fix:** Apply the updated `services/Radio.qml` and `scripts/bluetooth.py` from `upstream/modesty/patches/modesty-customizations.patch` (stops scanning before calling `Connect()`, retries transient busy errors up to 3 times with 2 s delay, and surfaces stderr on exit), then restart `quickshell.service`.

### 6.6 `Invalid mime.cache file does not contain null prior to ALIAS_LIST_OFFSET=44`
* **Symptom:** Chromium/Electron apps print this error on every startup.
* **Diagnosis:** Stale `~/.local/share/mime/mime.cache` (often left behind by removed Wine prefixes) is malformed while `/usr/share/mime/mime.cache` is valid.
* **Fix:** Remove unused Wine `.desktop` handlers and delete `~/.local/share/mime` (if `~/.local/share/mime/packages/` is empty) or rebuild with `update-mime-database ~/.local/share/mime`.

### 6.7 Fontconfig Cache Version Mismatch (`cache-7` vs `cache-12`)
* **Symptom:** Bundled Electron/AppImage apps warn about newer Fontconfig caches and rescan system fonts.
* **Fix:** Remove stale cache files and rebuild cleanly:
  ```bash
  rm -rf ~/.cache/fontconfig/* && fc-cache -f
  ```

### 6.8 `skwd-walld` Logs `Lockscreen setting changed outside Skwd`
* **Diagnosis:** `swaylock.json` matches the literal expanded home path (`image=/home/<user>/.local/share/skwd-wall-v2/lockscreens/wallpaper.png`), so using `~/` triggers a mismatch warning on each wallpaper apply.
* **Fix:** Replace `image=~/.local/...` with the expanded absolute path inside the deployed `~/.config/swaylock/config` (keep `~/` in the portable repo template).

### 6.9 Slow AppImage Launches & Claude/Discord/Chrome Notes
* **OpenCode / Orca / Alma:** Avoid `--appimage-extract-and-run` on large AppImages (`opencode-desktop` unpacks hundreds of MB to `/tmp` every launch). Extract once to a persistent directory and point launchers/desktop entries directly to `AppRun` (note: re-extract manually when upgrading).
* **Claude Desktop:** Add `--password-store=gnome-libsecret` to `~/.config/claude-desktop-flags.conf` to resolve `safeStorage` warnings when `gnome-keyring-daemon` is running. Cowork's Linux VM requires `vhost_vsock`/`vsock`; without it, booting the VM fails immediately and the `6.6 GB` `vm_bundles/claudevm.bundle` can be deleted.
* **Discord:** Dual builds (`app-1.0.174` and staged `phoenix-2.0.101321`) can coexist in `~/.config/discord/`. Check `~/.config/discord/updater_launcher.log` and the `Discord` symlink before removing the unused directory.
* **Google Chrome "Duplicate" `.desktop` Files:** Both `google-chrome.desktop` and `com.google.Chrome.desktop` are owned by `google-chrome`. `com.google.Chrome.desktop` sets `NoDisplay=true` to satisfy XDG desktop portal reverse-DNS app ID requirements without creating a duplicate menu entry.
* **Hermes Desktop:** Exporting `HERMES_DISABLE_LAZY_INSTALLS=1` and launching the packaged binary skips the `20 s` `default-plugins` preflight while keeping on-demand gateway mode.

---

## 7. Rollback & Disaster Recovery

### 6.1 Reverting Accidental Deployment Changes
If a configuration change breaks your desktop:
1. **Auto-Rollback:** Run the restore tool to reinstate the latest safety backup:
   ```bash
   ./scripts/restore.sh
   ```
2. **Safe Uninstallation:** Remove all managed symlinks without deleting personal files:
   ```bash
   ./scripts/uninstall.sh --confirm
   ```
3. **Manual Backup Archive:** Pre-deployment backups are preserved in:
   ```bash
   ls -ld ~/.config-backup-*
   ```
