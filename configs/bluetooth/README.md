# Bluetooth Configuration

Bluetooth hardware is driven by Intel Wireless-AC 3165 (7265):
- Service: `bluetooth.service` (`bluez` 5.88); ensure `/etc/bluetooth` permissions are `755`
- Management: `bluetoothctl`
- Audio transport: BlueZ 5 PipeWire module (`bluez5`)
- Headset mic & SCO tuning: `configs/audio/wireplumber/51-disable-bt-autoswitch.conf` enables `bluetooth.autoswitch-to-headset-profile = true` for the CMF Buds microphone and disables `bluez5.enable-msbc = false` to reduce Intel 7265 SCO errors
- WirePlumber RTKit guard: `configs/misc/systemd-user/wireplumber.service.d/disable-rtkit.conf` prevents `RLIMIT_RTTIME` `SIGKILL` crashes that previously triggered a `bluez 5.88` `avdtp.c:cancel_request()` segfault
- Menu integration: Modesty Bluetooth menu and `desktop-quick-settings`
