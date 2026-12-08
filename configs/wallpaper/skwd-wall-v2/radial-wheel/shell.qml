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

    // Animation state properties
    property real openProgress: 0.0      // 0 -> 1 fan unfold
    property real hubSlide: 0.0          // 0 -> 1 hub slide in from right
    property real lineProgress: 0.0      // 0 -> 1 center line shoot across
    property real backdropOpacity: 0.0   // 0 -> 1 backdrop dim
    property real selectExpand: 0.0      // 0 -> 1 center wedge expand on apply
    property real overlayFade: 1.0       // 1 -> 0 fade out on apply/close
    property bool isClosing: false
    property bool isApplying: false
    property bool applyDone: false
    property bool closeAnimDone: false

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

    SmoothedAnimation {
        id: indexSpring
    }

    Behavior on animIndex {
        SmoothedAnimation {
            velocity: 14.0
            duration: 210
            reversingMode: SmoothedAnimation.Immediate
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
        onExited: {
            root.applyDone = true;
            if (root.closeAnimDone) Qt.quit();
        }
    }

    // Opening animation: backdrop + hub slide + center line shoot, then fan unfold
    ParallelAnimation {
        id: openAnim
        running: true
        NumberAnimation { target: root; property: "backdropOpacity"; from: 0.0; to: 1.0; duration: 220; easing.type: Easing.OutCubic }
        NumberAnimation { target: root; property: "hubSlide"; from: 0.0; to: 1.0; duration: 260; easing.type: Easing.OutCubic }
        NumberAnimation { target: root; property: "lineProgress"; from: 0.0; to: 1.0; duration: 150; easing.type: Easing.OutCubic }
        SequentialAnimation {
            PauseAnimation { duration: 60 }
            NumberAnimation { target: root; property: "openProgress"; from: 0.0; to: 1.0; duration: 300; easing.type: Easing.OutQuint }
        }
    }

    // Dismiss animation (Esc / Q): fan folds back into line, hub slides out, backdrop fades
    ParallelAnimation {
        id: dismissAnim
        NumberAnimation { target: root; property: "openProgress"; to: 0.0; duration: 210; easing.type: Easing.InCubic }
        NumberAnimation { target: root; property: "backdropOpacity"; to: 0.0; duration: 220; easing.type: Easing.InCubic }
        SequentialAnimation {
            PauseAnimation { duration: 70 }
            ParallelAnimation {
                NumberAnimation { target: root; property: "lineProgress"; to: 0.0; duration: 140; easing.type: Easing.InCubic }
                NumberAnimation { target: root; property: "hubSlide"; to: 0.0; duration: 170; easing.type: Easing.InCubic }
            }
        }
        onFinished: Qt.quit()
    }

    // Select-and-apply close animation: center slice expands, side wedges fold, overlay fades
    ParallelAnimation {
        id: selectCloseAnim
        NumberAnimation { target: root; property: "selectExpand"; from: 0.0; to: 1.0; duration: 260; easing.type: Easing.OutCubic }
        NumberAnimation { target: root; property: "hubSlide"; to: 0.0; duration: 200; easing.type: Easing.InCubic }
        NumberAnimation { target: root; property: "overlayFade"; to: 0.0; duration: 260; easing.type: Easing.InQuad }
        onFinished: {
            root.closeAnimDone = true;
            if (root.applyDone || !applyProc.running) Qt.quit();
        }
    }

    IpcHandler {
        target: "radial"
        function step(delta: int): void { root.step(delta); }
        function dismiss(): void { root.dismiss(); }
        function apply(): void { root.applySelected(); }
    }

    function step(delta) {
        if (wallpapers.length === 0 || isClosing || isApplying) return;
        currentIndex = (currentIndex + delta + wallpapers.length) % wallpapers.length;
        animIndex += delta;
    }

    function dismiss() {
        if (isClosing || isApplying) return;
        isClosing = true;
        openAnim.stop();
        dismissAnim.start();
    }

    function applySelected() {
        if (isClosing || isApplying) return;
        if (wallpapers.length === 0) {
            dismiss();
            return;
        }
        const item = wallpapers[currentIndex];
        if (!item || !item.path) {
            dismiss();
            return;
        }
        isApplying = true;
        applyDone = false;
        closeAnimDone = false;
        openAnim.stop();
        applyProc.command = ["skwd-helm", "apply", item.path];
        applyProc.running = true;
        selectCloseAnim.start();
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
            opacity: root.overlayFade

            Keys.onPressed: event => {
                if (event.key === Qt.Key_Escape || event.key === Qt.Key_Q) {
                    root.dismiss();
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

            readonly property real hubX: (width - 22) + (1.0 - root.hubSlide) * 90
            readonly property real hubY: height / 2
            readonly property real maxR: Math.hypot(width, height) + 200
            readonly property real centerSpanDeg: (30.0 + root.selectExpand * 146.0) * root.openProgress
            readonly property real sideSpanDeg: (13.5 * (1.0 - root.selectExpand)) * root.openProgress

            function angleDegForOffset(off) {
                if (Math.abs(off) <= 0.5) return 180.0 - off * centerSpanDeg;
                const s = off > 0 ? 1 : -1;
                return 180.0 - s * (centerSpanDeg * 0.5 + (Math.abs(off) - 0.5) * sideSpanDeg);
            }

            function thumbPath(wp) {
                if (!wp || !wp.name) return "";
                const dot = wp.name.lastIndexOf(".");
                const stem = dot > 0 ? wp.name.substring(0, dot) : wp.name;
                return "file:///home/amatrasu/.cache/skwd-wall-v2/radial-thumbs/" + stem + ".jpg";
            }

            // Backdrop dim
            Rectangle {
                anchors.fill: parent
                color: "#0a0c12"
                opacity: 0.42 * root.backdropOpacity
            }

            // Initial horizontal center line that shoots out on open / collapses on dismiss
            Rectangle {
                visible: root.openProgress < 0.08 && root.lineProgress > 0.01
                x: keyScope.hubX - (keyScope.width * root.lineProgress)
                y: keyScope.hubY - 1
                width: keyScope.width * root.lineProgress
                height: 2
                color: "#ebffffff"
                opacity: 1.0 - (root.openProgress / 0.08)
            }

            // GPU-clipped radial wedges (13 slots: -6 .. +6)
            Item {
                anchors.fill: parent
                visible: root.wallpapers.length > 0 && root.openProgress > 0.005

                Repeater {
                    model: 13
                    delegate: Item {
                        id: wedgeSlot
                        anchors.fill: parent

                        readonly property int k: index - 6
                        readonly property real baseFloor: Math.floor(root.animIndex)
                        readonly property real frac: root.animIndex - baseFloor
                        readonly property real rel: k - frac
                        readonly property real a0Deg: keyScope.angleDegForOffset(rel - 0.5)
                        readonly property real a1Deg: keyScope.angleDegForOffset(rel + 0.5)
                        readonly property real spanDeg: Math.max(0.0, a0Deg - a1Deg)
                        readonly property bool isCenter: Math.abs(rel) < 0.45
                        readonly property int total: root.wallpapers.length
                        readonly property int wpIdx: total > 0 ? (((baseFloor + k) % total + total) % total) : 0
                        readonly property var wp: total > 0 ? root.wallpapers[wpIdx] : null
                        readonly property string tUrl: keyScope.thumbPath(wp)
                        readonly property string fullUrl: (wp && wp.path) ? ("file://" + wp.path) : ""

                        visible: spanDeg > 0.15 && total > 0
                        z: Math.round(100 - Math.abs(rel) * 10)

                        // Half-plane 1: [a1Deg, a1Deg + 180]
                        Item {
                            x: keyScope.hubX - keyScope.maxR
                            y: keyScope.hubY
                            width: keyScope.maxR * 2
                            height: keyScope.maxR
                            clip: true
                            transform: Rotation {
                                origin.x: keyScope.maxR
                                origin.y: 0
                                angle: wedgeSlot.a1Deg
                            }

                            // Half-plane 2: [a0Deg - 180, a0Deg] => intersection is [a1Deg, a0Deg]
                            Item {
                                x: 0
                                y: -keyScope.maxR
                                width: keyScope.maxR * 2
                                height: keyScope.maxR
                                clip: true
                                transform: Rotation {
                                    origin.x: keyScope.maxR
                                    origin.y: keyScope.maxR
                                    angle: wedgeSlot.a0Deg - wedgeSlot.a1Deg
                                }

                                // Screen-aligned wallpaper image
                                Item {
                                    x: keyScope.maxR - keyScope.hubX
                                    y: keyScope.maxR - keyScope.hubY
                                    width: keyScope.width
                                    height: keyScope.height
                                    transform: Rotation {
                                        origin.x: keyScope.hubX
                                        origin.y: keyScope.hubY
                                        angle: -wedgeSlot.a0Deg
                                    }

                                    Rectangle {
                                        anchors.fill: parent
                                        color: "#181820"
                                    }

                                    Image {
                                        id: thumbImg
                                        anchors.fill: parent
                                        source: wedgeSlot.tUrl
                                        fillMode: Image.PreserveAspectCrop
                                        asynchronous: true
                                        cache: true
                                        smooth: true
                                    }

                                    Image {
                                        anchors.fill: parent
                                        source: wedgeSlot.isCenter ? wedgeSlot.fullUrl : ""
                                        fillMode: Image.PreserveAspectCrop
                                        asynchronous: true
                                        cache: true
                                        smooth: true
                                        visible: wedgeSlot.isCenter && status === Image.Ready
                                    }

                                    Rectangle {
                                        anchors.fill: parent
                                        color: "#0a0c12"
                                        opacity: wedgeSlot.isCenter ? 0.0 : Math.min(0.45, 0.12 + Math.abs(wedgeSlot.rel) * 0.06)
                                    }
                                }
                            }
                        }

                        // Crisp GPU divider lines along a0Deg and a1Deg
                        Rectangle {
                            x: keyScope.hubX
                            y: keyScope.hubY - height * 0.5
                            width: keyScope.maxR
                            height: wedgeSlot.isCenter ? 2.2 : 1.0
                            color: wedgeSlot.isCenter ? "#ebffffff" : "#47ffffff"
                            antialiasing: true
                            transform: Rotation {
                                origin.x: 0
                                origin.y: height * 0.5
                                angle: wedgeSlot.a0Deg
                            }
                        }
                        Rectangle {
                            x: keyScope.hubX
                            y: keyScope.hubY - height * 0.5
                            width: keyScope.maxR
                            height: wedgeSlot.isCenter ? 2.2 : 1.0
                            color: wedgeSlot.isCenter ? "#ebffffff" : "#47ffffff"
                            antialiasing: true
                            transform: Rotation {
                                origin.x: 0
                                origin.y: height * 0.5
                                angle: wedgeSlot.a1Deg
                            }
                        }
                    }
                }
            }

            // Right-edge hub badge
            Rectangle {
                x: keyScope.hubX - 42
                y: keyScope.hubY - 42
                width: 84
                height: 84
                radius: 42
                color: "#eb0e1016"
                border.color: root.accentColor
                border.width: 1.8
                z: 200

                Column {
                    anchors.centerIn: parent
                    anchors.horizontalCenterOffset: -8
                    spacing: 1

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: String(root.currentIndex + 1).padStart(2, "0")
                        color: "#ffffff"
                        font.pixelSize: 20
                        font.bold: true
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: "ALL"
                        color: "#a6ffffff"
                        font.pixelSize: 8
                        font.bold: true
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: "/ " + root.wallpapers.length
                        color: "#a6ffffff"
                        font.pixelSize: 8
                        font.bold: true
                    }
                }
            }

            // Subtle bottom-left metadata pill (name + resolution)
            Rectangle {
                visible: root.wallpapers.length > 0 && root.wallpapers[root.currentIndex] !== undefined
                opacity: root.openProgress * (1.0 - root.selectExpand)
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
                z: 200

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
                z: 150
                onWheel: wheel => {
                    if (wheel.angleDelta.y > 0) root.step(-1);
                    else if (wheel.angleDelta.y < 0) root.step(1);
                    wheel.accepted = true;
                }
                onClicked: mouse => {
                    const leftDx = keyScope.hubX - mouse.x;
                    if (leftDx <= 0) return;
                    const dy = mouse.y - keyScope.hubY;
                    const ang = Math.atan2(dy, leftDx) * 180.0 / Math.PI;

                    const halfCenter = keyScope.centerSpanDeg * 0.5;
                    if (Math.abs(ang) <= halfCenter) {
                        root.applySelected();
                    } else {
                        const sideSpan = Math.max(1.0, keyScope.sideSpanDeg);
                        const s = ang > 0 ? 1 : -1;
                        const steps = Math.round(s * (0.5 + (Math.abs(ang) - halfCenter) / sideSpan));
                        if (steps !== 0) root.step(steps);
                    }
                }
            }
        }
    }
}
