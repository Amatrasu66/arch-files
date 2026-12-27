# System & User Services Architecture

## Systemd User Services (Graphical Session)
User units are tied to `graphical-session.target` and started when Niri initializes:

| Unit Name | State | Purpose | Executable / Command |
|---|---|---|---|
| `niri.service` | Active (Running) | Core Wayland compositor session | `/usr/bin/niri --session` |
| `quickshell.service` | Active (Running) | Modesty Dynamic Island shell | `/usr/bin/quickshell` |
| `skwd-walld.service` | Enabled / Active | SKWD-Wall v2 static wallpaper daemon | `/usr/bin/skwd-walld` |
| `skwd-transition-rotate.service` | Enabled / Active | Curated drawing/studio-vector transition rotator | `/usr/bin/skwd-helm watch --exec .../skwd-transition-rotate` |
| `skwd-prepare-missing.path` | Enabled / Active | Watches `~/Pictures/Wallpapers` for new images | Triggers `skwd-prepare-missing.service` |
| `swaybg.service` | Preserved (Disabled) | Former wallpaper daemon (superseded by `skwd-walld`) | `/usr/bin/swaybg -i .../laundry.jpg -m fill` |
| `swayidle.service` | Active (Running) | Session inactivity power management | `%h/.local/bin/swayidle -w -C ...` |
| `cliphist.service` | Active (Running) | Wayland clipboard history watcher | `/usr/bin/wl-paste --watch cliphist store` |
| `pipewire.service` | Active (Running) | Multimedia audio server (`RR 20` via `rtkit`) | `/usr/bin/pipewire` |
| `pipewire-pulse.service` | Active (Running) | PulseAudio compatibility daemon (`RR 20` via `rtkit`) | `/usr/bin/pipewire-pulse` |
| `wireplumber.service` | Active (Running) | Audio session & policy manager (`disable-rtkit.conf`, `51-disable-bt-autoswitch.conf`) | `/usr/bin/wireplumber` |
| `mic-auto-pause.service` | Enabled / Active | Pauses playing MPRIS media while a real mic capture is open | `%h/.local/bin/mic-auto-pause` |
| `xdg-desktop-portal.service` | Active (Running) | Desktop portal router | `/usr/lib/xdg-desktop-portal` |
| `xdg-desktop-portal-gnome.service` | Active (Running) | ScreenCast / Screenshot portal | `/usr/lib/xdg-desktop-portal-gnome` |
| `xdg-desktop-portal-gtk.service` | Active (Running) | Fallback portal (`FileChooser` routed to `luciole`) | `/usr/lib/xdg-desktop-portal-gtk` |
| `gnome-keyring-daemon.service` | Active (Running) | Secret service provider | `/usr/bin/gnome-keyring-daemon` |

## Systemd System Services
| Unit Name | Enabled State | Running State | Purpose |
|---|---|---|---|
| `NetworkManager.service` | Enabled | Active | Primary network interface management |
| `bluetooth.service` | Enabled | Active | Bluetooth stack daemon (`bluez` 5.88, `/etc/bluetooth` `755`) |
| `rtkit-daemon.service` | Enabled | Active | RealtimeKit scheduler for PipeWire/pipewire-pulse |
| `systemd-timesyncd.service` | Enabled | Active | NTP network time synchronization |
| `systemd-logind.service` | Static | Active | Session, seat, and power key management |
| `fstrim.timer` | Enabled | Active (Timer) | Weekly SSD TRIM optimization |
| `paccache.timer` | Enabled | Active (Timer) | Weekly pacman cache cleanup |
| `getty@tty1.service` | Enabled | Active | Direct console login on tty1 (auto-starts niri) |
