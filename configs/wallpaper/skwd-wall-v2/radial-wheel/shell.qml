import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

ShellRoot {
    id: root

    property var wallpapers: []
    property int currentIndex: 0
    property real animIndex: 0.0
    property color accentColor: "#7aa2f7"

    Process {
        id: colorProc
        command: ["cat", "/home/amatrasu/.cache/skwd-wall-v2/colors.json"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const c = JSON.parse(this.text);
                    if (c && c.primary) root.accentColor = c.primary;
                } catch (e) {}
            }
        }
    }

    Behavior on animIndex {
        NumberAnimation {
            duration: 240
            easing.type: Easing.OutCubic
        }
    }

    Process {
        id: listProc
        command: ["skwd-helm", "list", "--json"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const data = JSON.parse(this.text);
                    if (data && Array.isArray(data.wallpapers)) {
                        root.wallpapers = data.wallpapers.filter(w => w.type === "static" && w.path);
                        currentProc.running = true;
                    }
                } catch (e) {
                    console.error("Failed to parse skwd-helm list:", e);
                }
            }
        }
    }

    Process {
        id: currentProc
        command: ["skwd-helm", "current", "--json"]
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const data = JSON.parse(this.text);
                    let curPath = "";
                    if (data && Array.isArray(data.outputs) && data.outputs.length > 0) {
                        curPath = data.outputs[0].current || data.outputs[0].path || "";
                    }
                    if (curPath && root.wallpapers.length > 0) {
                        const idx = root.wallpapers.findIndex(w => w.path === curPath);
                        if (idx >= 0) {
                            root.currentIndex = idx;
                            root.animIndex = idx;
                        }
                    }
                } catch (e) {}
            }
        }
    }

    Process {
        id: applyProc
        running: false
        onExited: Qt.quit()
    }

    function step(delta) {
        if (wallpapers.length === 0) return;
        currentIndex = (currentIndex + delta + wallpapers.length) % wallpapers.length;
        animIndex += delta;
    }

    function applySelected() {
        if (wallpapers.length === 0 || applyProc.running) {
            if (!applyProc.running) Qt.quit();
            return;
        }
        const item = wallpapers[currentIndex];
        if (!item || !item.path) {
            Qt.quit();
            return;
        }
        applyProc.command = ["skwd-helm", "apply", item.path];
        applyProc.running = true;
    }

    PanelWindow {
        id: win
        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.namespace: "skwd-radial-wheel"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        color: "transparent"

        FocusScope {
            id: keyScope
            anchors.fill: parent
            focus: true

            Keys.onPressed: event => {
                if (event.key === Qt.Key_Escape || event.key === Qt.Key_Q) {
                    Qt.quit();
                    event.accepted = true;
                } else if (event.key === Qt.Key_Up || event.key === Qt.Key_K || event.key === Qt.Key_Left) {
                    root.step(-1);
                    event.accepted = true;
                } else if (event.key === Qt.Key_Down || event.key === Qt.Key_J || event.key === Qt.Key_Right) {
                    root.step(1);
                    event.accepted = true;
                } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                    root.applySelected();
                    event.accepted = true;
                }
            }

            Rectangle {
                anchors.fill: parent
                color: "#660a0c12"
            }

            function thumbPath(wp) {
                if (!wp || !wp.name) return "";
                const dot = wp.name.lastIndexOf(".");
                const stem = dot > 0 ? wp.name.substring(0, dot) : wp.name;
                return "file:///home/amatrasu/.cache/skwd-wall-v2/radial-thumbs/" + stem + ".jpg";
            }

            Connections {
                target: root
                function onWallpapersChanged() {
                    for (let i = 0; i < root.wallpapers.length; i++) {
                        const url = keyScope.thumbPath(root.wallpapers[i]);
                        if (url) wheelCanvas.loadImage(url);
                    }
                    if (root.wallpapers.length > 0 && root.wallpapers[root.currentIndex]) {
                        wheelCanvas.loadImage("file://" + root.wallpapers[root.currentIndex].path);
                    }
                    wheelCanvas.requestPaint();
                }
                function onCurrentIndexChanged() {
                    if (root.wallpapers.length > 0 && root.wallpapers[root.currentIndex]) {
                        wheelCanvas.loadImage("file://" + root.wallpapers[root.currentIndex].path);
                    }
                    wheelCanvas.requestPaint();
                }
            }

            Canvas {
                id: wheelCanvas
                anchors.fill: parent
                antialiasing: true

                Connections {
                    target: root
                    function onAnimIndexChanged() { wheelCanvas.requestPaint(); }
                }
                onImageLoaded: requestPaint()

                onPaint: {
                    const ctx = getContext("2d");
                    ctx.clearRect(0, 0, width, height);

                    const total = root.wallpapers.length;
                    if (total === 0) return;

                    const hubX = width - 22;
                    const hubY = height / 2;
                    const radius = Math.hypot(width, height);
                    const centerSpan = 30.0 * Math.PI / 180.0;
                    const sideSpan = 13.5 * Math.PI / 180.0;

                    // off < 0 => ABOVE center (y < hubY); off > 0 => BELOW center (y > hubY)
                    function angleForOffset(off) {
                        if (Math.abs(off) <= 0.5) return Math.PI - off * centerSpan;
                        const s = off > 0 ? 1 : -1;
                        return Math.PI - s * (centerSpan * 0.5 + (Math.abs(off) - 0.5) * sideSpan);
                    }

                    const baseFloor = Math.floor(root.animIndex);
                    const frac = root.animIndex - baseFloor;

                    const slots = [];
                    for (let i = 0; i < 13; i++) slots.push(i);
                    slots.sort((a, b) => Math.abs((b - 6) - frac) - Math.abs((a - 6) - frac));

                    for (let sIdx = 0; sIdx < slots.length; sIdx++) {
                        const slot = slots[sIdx];
                        const k = slot - 6;
                        const rel = k - frac;
                        const a0 = angleForOffset(rel - 0.5);
                        const a1 = angleForOffset(rel + 0.5);
                        const isCenter = Math.abs(rel) < 0.45;

                        ctx.save();
                        ctx.beginPath();
                        ctx.moveTo(hubX, hubY);
                        ctx.lineTo(hubX + Math.cos(a0) * radius, hubY + Math.sin(a0) * radius);
                        ctx.lineTo(hubX + Math.cos(a1) * radius, hubY + Math.sin(a1) * radius);
                        ctx.closePath();
                        ctx.clip();

                        ctx.fillStyle = "#181820";
                        ctx.fillRect(0, 0, width, height);

                        const wpIdx = ((baseFloor + k) % total + total) % total;
                        const wp = root.wallpapers[wpIdx];
                        const fullUrl = wp && wp.path ? ("file://" + wp.path) : "";
                        const tUrl = keyScope.thumbPath(wp);

                        if (isCenter && fullUrl && isImageLoaded(fullUrl)) {
                            ctx.drawImage(fullUrl, 0, 0, width, height);
                        } else if (tUrl && isImageLoaded(tUrl)) {
                            ctx.drawImage(tUrl, 0, 0, width, height);
                        } else if (fullUrl && isImageLoaded(fullUrl)) {
                            ctx.drawImage(fullUrl, 0, 0, width, height);
                        } else {
                            if (tUrl) loadImage(tUrl);
                            if (isCenter && fullUrl) loadImage(fullUrl);
                        }

                        if (!isCenter) {
                            const dimAlpha = Math.min(0.45, 0.12 + Math.abs(rel) * 0.06);
                            ctx.fillStyle = "rgba(10, 12, 18, " + dimAlpha + ")";
                            ctx.fillRect(0, 0, width, height);
                        }
                        ctx.restore();

                        ctx.save();
                        ctx.beginPath();
                        ctx.moveTo(hubX, hubY);
                        ctx.lineTo(hubX + Math.cos(a0) * radius, hubY + Math.sin(a0) * radius);
                        ctx.moveTo(hubX, hubY);
                        ctx.lineTo(hubX + Math.cos(a1) * radius, hubY + Math.sin(a1) * radius);
                        ctx.strokeStyle = isCenter ? "rgba(255, 255, 255, 0.92)" : "rgba(255, 255, 255, 0.28)";
                        ctx.lineWidth = isCenter ? 2.2 : 1.0;
                        ctx.stroke();
                        ctx.restore();
                    }

                    const hubR = 42;
                    ctx.save();
                    ctx.beginPath();
                    ctx.arc(hubX, hubY, hubR, 0, Math.PI * 2);
                    ctx.fillStyle = "rgba(14, 16, 22, 0.92)";
                    ctx.fill();
                    ctx.lineWidth = 1.8;
                    ctx.strokeStyle = root.accentColor;
                    ctx.stroke();

                    const numStr = String(root.currentIndex + 1).padStart(2, "0");
                    ctx.fillStyle = "#ffffff";
                    ctx.font = "bold 20px sans-serif";
                    ctx.textAlign = "center";
                    ctx.textBaseline = "middle";
                    ctx.fillText(numStr, hubX - 8, hubY - 8);

                    ctx.fillStyle = "rgba(255, 255, 255, 0.65)";
                    ctx.font = "bold 8px sans-serif";
                    ctx.fillText("ALL", hubX - 8, hubY + 8);
                    ctx.fillText("/ " + total, hubX - 8, hubY + 19);
                    ctx.restore();
                }
            }

            // Subtle bottom-left metadata pill (name + resolution)
            Rectangle {
                visible: root.wallpapers.length > 0 && root.wallpapers[root.currentIndex] !== undefined
                anchors.left: parent.left
                anchors.bottom: parent.bottom
                anchors.leftMargin: 24
                anchors.bottomMargin: 20
                height: 30
                width: metaRow.implicitWidth + 24
                radius: 15
                color: "#cc0e1016"
                border.color: root.accentColor
                border.width: 1

                Row {
                    id: metaRow
                    anchors.centerIn: parent
                    spacing: 8

                    Text {
                        text: {
                            const wp = root.wallpapers[root.currentIndex];
                            if (!wp || !wp.name) return "";
                            const dot = wp.name.lastIndexOf(".");
                            return dot > 0 ? wp.name.substring(0, dot) : wp.name;
                        }
                        color: "#ffffff"
                        font.pixelSize: 12
                        font.bold: true
                    }
                    Text {
                        text: {
                            const wp = root.wallpapers[root.currentIndex];
                            return (wp && wp.width && wp.height) ? (wp.width + "×" + wp.height) : "";
                        }
                        color: "#a6ffffff"
                        font.pixelSize: 11
                    }
                }
            }

            MouseArea {
                anchors.fill: parent
                onWheel: wheel => {
                    if (wheel.angleDelta.y > 0) root.step(-1);
                    else if (wheel.angleDelta.y < 0) root.step(1);
                    wheel.accepted = true;
                }
                onClicked: mouse => {
                    const hubX = width - 22;
                    const hubY = height / 2;
                    const leftDx = hubX - mouse.x;
                    if (leftDx <= 0) return;
                    const dy = mouse.y - hubY;
                    // ang < 0 => ABOVE center; ang > 0 => BELOW center
                    const ang = Math.atan2(dy, leftDx);

                    const halfCenter = (30.0 * Math.PI / 180.0) * 0.5;
                    if (Math.abs(ang) <= halfCenter) {
                        root.applySelected();
                    } else {
                        const sideSpan = 13.5 * Math.PI / 180.0;
                        const s = ang > 0 ? 1 : -1;
                        const steps = Math.round(s * (0.5 + (Math.abs(ang) - halfCenter) / sideSpan));
                        if (steps !== 0) root.step(steps);
                    }
                }
            }
        }
    }
}
