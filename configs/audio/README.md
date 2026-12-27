# Audio Configuration (PipeWire & WirePlumber)

Audio is managed by PipeWire 1.6.10:
- Session manager: `wireplumber` (with `wireplumber.service.d/disable-rtkit.conf` so `pipewire`/`pipewire-pulse` stay realtime while WirePlumber avoids `RLIMIT_RTTIME` `SIGKILL` and cascading BlueZ `avdtp` crashes)
- Realtime scheduling: `rtkit` (`rtkit-daemon.service`) + `alsa-utils`
- PulseAudio emulation: `pipewire-pulse`
- ALSA bridge: `pipewire-alsa`
- Bluetooth mic profile: `wireplumber/51-disable-bt-autoswitch.conf` enables HFP/HSP autoswitch (`bluetooth.autoswitch-to-headset-profile = true`) for the CMF Buds microphone while disabling mSBC wideband SCO (`bluez5.enable-msbc = false`)
- Auto-pause on mic use: `~/.local/bin/mic-auto-pause` (`mic-auto-pause.service`) listens via `pactl subscribe` and pauses active MPRIS media whenever a real microphone capture opens, then resumes only what it paused after `1.0 s`
- Active sinks: Bluetooth (CMF Buds via bluez5), Built-in HDMI Audio.
- Inspection: `wpctl status`, `wpctl set-volume @DEFAULT_AUDIO_SINK@ 0.05+`.
