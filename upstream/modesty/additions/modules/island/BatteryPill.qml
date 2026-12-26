import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.components
import qs.services
import qs.theme

Item {
    id: root

    property var devices: []
    property var deviceCache: ({})
    readonly property bool expanded: IslandState.menu === "batteries"
    readonly property bool hasDevices: devices.length > 0
    // Stable summary priority: alert on any low battery (<=20%), else primary peripheral in fixed order
    readonly property var summaryDevice: {
        if (devices.length === 0) return null;
        const low = devices.filter(d => !d.charging && d.percent <= 20);
        if (low.length > 0) return low.reduce((a, b) => (b.percent < a.percent ? b : a), low[0]);
        const priority = ["headset", "phone", "keyboard", "mouse", "gamepad", "other", "laptop"];
        for (let i = 0; i < priority.length; i++) {
            const match = devices.find(d => d.kind === priority[i]);
            if (match) return match;
        }
        return devices[0];
    }
    readonly property real capsuleRadius: Preferences.barHeight / 2

    implicitHeight: Preferences.barHeight
    width: hasDevices ? Math.max(66, pillRow.implicitWidth + 28) : 0
    Behavior on width {
        NumberAnimation { duration: Tokens.reducedMotion ? 0 : 240; easing.type: Easing.OutQuint }
    }

    visible: (hasDevices || expanded) && opacity > 0.01
    opacity: hasDevices || expanded ? 1.0 : 0.0
    Behavior on opacity {
        NumberAnimation { duration: Tokens.animFast; easing.type: Easing.OutCubic }
    }

    readonly property Item inputRegion: Item {
        parent: root
        x: -4
        y: 0
        width: root.width > 0 ? root.width + 8 : 0
        height: root.expanded && card.visible ? (card.y + card.height + 12) : (Preferences.barHeight + 7)
    }

    function iconFor(kind): string {
        if (kind === "headset" || kind === "headphones") return "headphones";
        if (kind === "keyboard") return "keyboard";
        if (kind === "mouse") return "mouse";
        if (kind === "phone") return "smartphone";
        if (kind === "gamepad") return "sports_esports";
        return "laptop_mac";
    }

    function categoryFor(kind): string {
        if (kind === "headset" || kind === "headphones") return "Audio";
        if (kind === "keyboard") return "Keyboard";
        if (kind === "mouse") return "Mouse";
        if (kind === "phone") return "Phone";
        if (kind === "gamepad") return "Controller";
        if (kind === "laptop") return "Computer";
        return "Device";
    }

    function levelColor(pct, charging): color {
        if (charging) return Theme.green;
        if (pct <= 20) return Theme.red;
        if (pct <= 45) return Theme.yellow;
        return Theme.green;
    }

    function toggleExpand(): void {
        if (expanded) IslandState.closeMenu();
        else IslandState.openMenu("batteries");
    }

    function mergeDevices(fresh): void {
        const now = Date.now();
        const cache = Object.assign({}, deviceCache);
        const order = { headset: 0, phone: 1, keyboard: 2, mouse: 3, gamepad: 4, other: 5, laptop: 6 };

        for (let i = 0; i < fresh.length; i++) {
            const d = fresh[i];
            const key = d.kind + ":" + d.name.toLowerCase();
            cache[key] = Object.assign({}, d, { lastSeen: now });
        }

        // Keep briefly-sleeping peripherals (e.g. wireless keyboard) for 3 minutes so count never flickers
        const kept = [];
        const nextCache = {};
        const keys = Object.keys(cache);
        for (let k = 0; k < keys.length; k++) {
            const entry = cache[keys[k]];
            const ttl = entry.kind === "laptop" ? 60000 : 180000;
            if (now - entry.lastSeen <= ttl) {
                nextCache[keys[k]] = entry;
                kept.push(entry);
            }
        }
        kept.sort((a, b) => {
            const oa = order[a.kind] ?? 5;
            const ob = order[b.kind] ?? 5;
            if (oa !== ob) return oa - ob;
            return a.name.localeCompare(b.name);
        });
        deviceCache = nextCache;
        devices = kept;
    }

    Timer {
        interval: 15000
        repeat: true
        triggeredOnStart: true
        running: !Preferences.preview
        onTriggered: { if (!pollProc.running) pollProc.running = true; }
    }

    Process {
        id: pollProc
        command: [
            "python3", "-c",
            "import subprocess, re, json\n" +
            "devices = []\n" +
            "try:\n" +
            "    paths = subprocess.check_output(['upower', '-e'], text=True, stderr=subprocess.DEVNULL).splitlines()\n" +
            "except Exception:\n" +
            "    paths = []\n" +
            "for p in paths:\n" +
            "    if 'DisplayDevice' in p or 'line_power' in p:\n" +
            "        continue\n" +
            "    try:\n" +
            "        info = subprocess.check_output(['upower', '-i', p], text=True, stderr=subprocess.DEVNULL)\n" +
            "    except Exception:\n" +
            "        continue\n" +
            "    pct_m = re.search(r'percentage:\\s*(\\d+)%', info)\n" +
            "    if not pct_m:\n" +
            "        continue\n" +
            "    pct = int(pct_m.group(1))\n" +
            "    model_m = re.search(r'model:\\s*(.+)', info)\n" +
            "    name = model_m.group(1).strip() if model_m else p.split('/')[-1]\n" +
            "    name = re.sub(r'\\s+PID:[0-9A-Fa-f]+', '', name).strip()\n" +
            "    state_m = re.search(r'state:\\s*(.+)', info)\n" +
            "    state = state_m.group(1).strip().lower() if state_m else ''\n" +
            "    charging = 'charging' in state and 'discharging' not in state\n" +
            "    pl = p.lower() + ' ' + name.lower()\n" +
            "    if 'headset' in pl or 'headphone' in pl or 'buds' in pl or 'earbud' in pl:\n" +
            "        kind = 'headset'\n" +
            "    elif 'keyboard' in pl:\n" +
            "        kind = 'keyboard'\n" +
            "    elif 'mouse' in pl:\n" +
            "        kind = 'mouse'\n" +
            "    elif 'phone' in pl:\n" +
            "        kind = 'phone'\n" +
            "    elif 'gamepad' in pl or 'controller' in pl:\n" +
            "        kind = 'gamepad'\n" +
            "    elif 'battery_bat' in pl:\n" +
            "        kind = 'laptop'\n" +
            "        if name.startswith('LNV-'):\n" +
            "            name = 'Laptop'\n" +
            "    else:\n" +
            "        kind = 'other'\n" +
            "    devices.append({'name': name, 'kind': kind, 'percent': pct, 'charging': charging})\n" +
            "try:\n" +
            "    out = subprocess.check_output(['kdeconnect-cli', '--list-available', '--id-name-only'], text=True, stderr=subprocess.DEVNULL, timeout=1.5)\n" +
            "    for line in out.splitlines():\n" +
            "        parts = line.split(' ', 1)\n" +
            "        if len(parts) < 2:\n" +
            "            continue\n" +
            "        did, dname = parts[0].strip(), parts[1].strip()\n" +
            "        if any(d['kind'] == 'phone' and d['name'].lower() == dname.lower() for d in devices):\n" +
            "            continue\n" +
            "        try:\n" +
            "            q = subprocess.check_output(['qdbus6', 'org.kde.kdeconnect', f'/modules/kdeconnect/devices/{did}/battery', 'org.kde.kdeconnect.device.battery.charge'], text=True, stderr=subprocess.DEVNULL, timeout=1.0).strip()\n" +
            "            ch = subprocess.check_output(['qdbus6', 'org.kde.kdeconnect', f'/modules/kdeconnect/devices/{did}/battery', 'org.kde.kdeconnect.device.battery.isCharging'], text=True, stderr=subprocess.DEVNULL, timeout=1.0).strip().lower() == 'true'\n" +
            "            if q.isdigit():\n" +
            "                devices.append({'name': dname, 'kind': 'phone', 'percent': int(q), 'charging': ch})\n" +
            "        except Exception:\n" +
            "            pass\n" +
            "except Exception:\n" +
            "    pass\n" +
            "print(json.dumps(devices))\n"
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const arr = JSON.parse(text);
                    if (Array.isArray(arr)) root.mergeDevices(arr);
                } catch (e) {}
            }
        }
    }

    // Minimal collapsed pill: status dot + icon + tabular percent (no noisy +N badge)
    RectangularShadow {
        anchors.fill: capsuleBg
        radius: capsuleBg.radius
        blur: 12
        offset.y: 3
        color: "#75000000"
        visible: Preferences.shadows && root.width > 0
        cached: false
        scale: capsuleBg.scale
    }
    Rectangle {
        id: capsuleBg
        anchors.fill: parent
        radius: root.capsuleRadius
        color: root.expanded ? "#121216" : pillMouse.containsMouse ? "#0d0d10" : "#000000"
        border.width: 0
        antialiasing: true
        scale: Tokens.reducedMotion ? 1.0 : (pillMouse.pressed ? 0.96 : 1.0)
        transformOrigin: Item.Center

        Behavior on scale { NumberAnimation { duration: Tokens.reducedMotion ? 0 : 140; easing.type: Easing.OutCubic } }
        Behavior on color { ColorAnimation { duration: Tokens.animFast; easing.type: Easing.OutCubic } }

        RowLayout {
            id: pillRow
            anchors.centerIn: parent
            spacing: 6

            Icon {
                icon: root.summaryDevice ? root.iconFor(root.summaryDevice.kind) : "battery_std"
                size: 14
                color: root.summaryDevice ? root.levelColor(root.summaryDevice.percent, root.summaryDevice.charging) : Theme.subtext
            }

            PanelText {
                text: root.summaryDevice ? (root.summaryDevice.percent + "%") : "--"
                font.pixelSize: 11
                font.weight: Font.DemiBold
                font.features: ({ tnum: 1 })
                color: Theme.text
            }
        }

        MouseArea {
            id: pillMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onEntered: IslandState.hover("batteries", true)
            onExited: IslandState.hover("batteries", false)
            onClicked: root.toggleExpand()
        }
    }

    // Reimagined expanded panel: clean hierarchy, icon wells, thin progress bars
    RectangularShadow {
        anchors.fill: card
        radius: card.radius
        blur: 26
        offset.y: 8
        color: "#8a000000"
        opacity: card.opacity
        visible: Preferences.shadows && card.visible
        cached: false
    }
    Rectangle {
        id: card
        y: Preferences.barHeight + 8
        x: {
            const pw = root.parent ? root.parent.width : 1920;
            const edge = 16 / Preferences.uiScale;
            const desired = (pw - width) / 2 - root.x;
            return Math.max(edge - root.x, Math.min(pw - edge - width - root.x, desired));
        }
        width: 284
        height: cardCol.implicitHeight + 28
        radius: 18
        color: "#000000"
        border.width: 1
        border.color: Theme.withAlpha(Theme.text, 0.14)
        antialiasing: true
        clip: true

        visible: opacity > 0.01
        opacity: root.expanded ? 1.0 : 0.0
        scale: Tokens.reducedMotion ? 1.0 : (root.expanded ? 1.0 : 0.96)
        transformOrigin: Item.Top
        transform: Translate {
            y: Tokens.reducedMotion ? 0 : (root.expanded ? 0 : -10)
            Behavior on y { NumberAnimation { duration: Tokens.reducedMotion ? 0 : (root.expanded ? 240 : 140); easing.type: root.expanded ? Easing.OutQuint : Easing.OutCubic } }
        }

        Behavior on opacity { NumberAnimation { duration: Tokens.reducedMotion ? 0 : (root.expanded ? 180 : 130); easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: Tokens.reducedMotion ? 0 : (root.expanded ? 240 : 140); easing.type: root.expanded ? Easing.OutQuint : Easing.OutCubic } }

        HoverHandler {
            onHoveredChanged: IslandState.hover("batteries", hovered)
        }

        ColumnLayout {
            id: cardCol
            anchors.fill: parent
            anchors.margins: 14
            spacing: 10

            RowLayout {
                Layout.fillWidth: true
                PanelText {
                    text: "Batteries"
                    font.pixelSize: 13
                    font.weight: Font.DemiBold
                    color: Theme.text
                }
                Item { Layout.fillWidth: true }
                PanelText {
                    text: root.devices.length + (root.devices.length === 1 ? " device" : " devices")
                    font.pixelSize: 11
                    color: Theme.subtext
                }
            }

            Repeater {
                model: root.devices
                delegate: RowLayout {
                    required property var modelData
                    readonly property color barColor: root.levelColor(modelData.percent, modelData.charging)

                    Layout.fillWidth: true
                    spacing: 11

                    // Soft rounded icon well
                    Rectangle {
                        Layout.preferredWidth: 34
                        Layout.preferredHeight: 34
                        radius: 10
                        color: Theme.withAlpha(barColor, 0.14)

                        Icon {
                            anchors.centerIn: parent
                            icon: root.iconFor(modelData.kind)
                            size: 17
                            color: barColor
                        }
                    }

                    // Name + subtle category + sleek 3px charge bar
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 4

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6
                            PanelText {
                                Layout.fillWidth: true
                                text: modelData.name
                                font.pixelSize: 12
                                font.weight: Font.Medium
                                color: Theme.text
                                elide: Text.ElideRight
                            }
                            PanelText {
                                text: modelData.percent + "%"
                                font.pixelSize: 12
                                font.weight: Font.DemiBold
                                font.features: ({ tnum: 1 })
                                color: barColor
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8
                            PanelText {
                                text: modelData.charging ? "Charging" : root.categoryFor(modelData.kind)
                                font.pixelSize: 10
                                color: Theme.subtext
                            }
                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 3
                                radius: 1.5
                                color: Theme.withAlpha(Theme.text, 0.10)

                                Rectangle {
                                    width: Math.max(4, parent.width * Math.min(1, Math.max(0, modelData.percent / 100)))
                                    height: parent.height
                                    radius: 1.5
                                    color: barColor
                                    Behavior on width { NumberAnimation { duration: Tokens.reducedMotion ? 0 : 320; easing.type: Easing.OutQuint } }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
