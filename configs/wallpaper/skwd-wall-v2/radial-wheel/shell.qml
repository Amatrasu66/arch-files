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
    property real selectSweep: 0.0       // 0 -> 1 clockwise sweep up-right & shrink on apply
    property real hubOpacity: 1.0        // 1 -> 0 hub fade out early on apply
    property real overlayFade: 1.0       // 1 -> 0 fade out on apply/close
    property bool isClosing: false
    property bool isApplying: false
    property bool applyDone: false
    property bool closeAnimDone: false
    property real othersFade: 1.0        // 1 -> 0 non-selected slices / dividers on apply
    property bool revealStarted: false
    property bool revealDone: false
    property bool reducedMotion: false
    property int physW: 1920             // output pixel size, so the cover image matches the daemon
    property int physH: 1080

    function phase(name) { console.log("radial-phase", name, Date.now()); }

    readonly property string cacheDir: Quickshell.env("XDG_CACHE_HOME") || (Quickshell.env("HOME") + "/.cache")

    Process {
        id: cfgProc
        command: ["cat", Quickshell.env("HOME") + "/.config/skwd-wall-v2/config.json"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const c = JSON.parse(this.text);
                    root.reducedMotion = !!(c && c.motion && c.motion.reduced);
                } catch (e) {}
            }
        }
    }

    Process {
        id: colorProc
        command: ["cat", root.cacheDir + "/skwd-wall-v2/colors.json"]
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

    // Unbounded logical target; animIndex follows it. currentIndex = targetIndex mod N.
    property int targetIndex: 0
    property bool snapIndex: true          // true => animIndex jumps without animation
    property real selectProgress: 0.0      // 0 -> 1 select/apply reveal

    Behavior on animIndex {
        enabled: !root.snapIndex
        SmoothedAnimation {
            velocity: 11.0
            duration: 300
            reversingMode: SmoothedAnimation.Immediate
        }
    }

    function wrapIndex(i) {
        const n = wallpapers.length;
        return n > 0 ? ((i % n) + n) % n : 0;
    }

    function jumpTo(idx) {
        snapIndex = true;
        targetIndex = idx;
        currentIndex = wrapIndex(idx);
        animIndex = idx;
        snapIndex = false;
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
                        root.jumpTo(0);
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
                        const o = data.outputs[0];
                        curPath = o.current || o.path || "";
                        if (o.width > 0 && o.height > 0) { root.physW = o.width; root.physH = o.height; }
                    }
                    if (curPath && root.wallpapers.length > 0) {
                        const idx = root.wallpapers.findIndex(w => w.path === curPath);
                        if (idx >= 0) root.jumpTo(idx);
                    }
                } catch (e) {}
            }
        }
    }

    // skwd-radial-apply prints "APPLIED <ms> <how>" once the daemon shows the new
    // wallpaper (or "TIMEOUT <ms>"); only then is the cover faded away.
    Process {
        id: applyProc
        running: false
        stdout: SplitParser {
            onRead: data => {
                root.phase("apply-says " + data.trim());
                if (data.startsWith("APPLIED") || data.startsWith("TIMEOUT")) root.startReveal();
            }
        }
        onExited: (code, status) => {
            root.phase("apply-exit " + code);
            root.applyDone = true;
            root.startReveal();
            if (root.revealDone) Qt.quit();
        }
    }

    // Last resort if the apply script never answers.
    Timer {
        id: revealSafety
        interval: 6500
        onTriggered: { root.phase("safety-timeout"); root.startReveal(); }
    }

    function startApplyProc() {
        phase("apply-start");
        applyProc.running = true;
        revealSafety.start();
    }

    function startReveal() {
        if (revealStarted || !closeAnimDone) return;
        revealStarted = true;
        revealSafety.stop();
        phase("reveal-start");
        if (reducedMotion) revealAnimReduced.start(); else revealAnim.start();
    }

    function finishReveal() {
        revealDone = true;
        phase("reveal-done");
        if (applyDone || !applyProc.running) Qt.quit();
    }

    // Opening animation: backdrop + hub slide + center line shoot, then fan unfold
    ParallelAnimation {
        id: openAnim
        running: true
        NumberAnimation { target: root; property: "backdropOpacity"; from: 0.0; to: 1.0; duration: 320; easing.type: Easing.OutCubic }
        NumberAnimation { target: root; property: "hubSlide"; from: 0.0; to: 1.0; duration: 380; easing.type: Easing.OutCubic }
        NumberAnimation { target: root; property: "lineProgress"; from: 0.0; to: 1.0; duration: 220; easing.type: Easing.OutCubic }
        SequentialAnimation {
            PauseAnimation { duration: 80 }
            NumberAnimation { target: root; property: "openProgress"; from: 0.0; to: 1.0; duration: 480; easing.type: Easing.OutQuint }
        }
    }

    // Dismiss animation (Esc / Q): fan folds back into line, hub slides out, backdrop fades
    ParallelAnimation {
        id: dismissAnim
        NumberAnimation { target: root; property: "openProgress"; to: 0.0; duration: 320; easing.type: Easing.InCubic }
        NumberAnimation { target: root; property: "backdropOpacity"; to: 0.0; duration: 340; easing.type: Easing.InCubic }
        SequentialAnimation {
            PauseAnimation { duration: 90 }
            ParallelAnimation {
                NumberAnimation { target: root; property: "lineProgress"; to: 0.0; duration: 200; easing.type: Easing.InCubic }
                NumberAnimation { target: root; property: "hubSlide"; to: 0.0; duration: 250; easing.type: Easing.InCubic }
            }
        }
        onFinished: Qt.quit()
    }

    // Select-and-apply, phase 1 (cover): the selected slice's mask opens to a full
    // half-plane while the hub slides past the right edge, so the screen-aligned image
    // inside it ends up covering the whole output. Others fade out faster.
    ParallelAnimation {
        id: selectCloseAnim
        NumberAnimation {
            target: root; property: "selectProgress"; from: 0.0; to: 1.0; duration: 560
            easing.type: Easing.BezierSpline; easing.bezierCurve: [0.16, 1, 0.3, 1, 1, 1]
        }
        NumberAnimation {
            target: root; property: "othersFade"; to: 0.0; duration: 340
            easing.type: Easing.BezierSpline; easing.bezierCurve: [0, 0, 0.58, 1, 1, 1]
        }
        NumberAnimation {
            target: root; property: "hubOpacity"; to: 0.0; duration: 340
            easing.type: Easing.BezierSpline; easing.bezierCurve: [0, 0, 0.58, 1, 1, 1]
        }
        NumberAnimation {
            target: root; property: "backdropOpacity"; to: 0.0; duration: 340
            easing.type: Easing.BezierSpline; easing.bezierCurve: [0, 0, 0.58, 1, 1, 1]
        }
        onFinished: {
            root.closeAnimDone = true;
            root.phase("cover-complete");
            root.startApplyProc();
        }
    }

    // Phase 3 (reveal): the cover is pixel-identical to what the daemon now shows,
    // so fading it out reveals the real wallpaper with no visible change.
    NumberAnimation {
        id: revealAnim
        target: root; property: "overlayFade"; to: 0.0; duration: 260
        easing.type: Easing.BezierSpline; easing.bezierCurve: [0, 0, 0.58, 1, 1, 1]
        onFinished: root.finishReveal()
    }

    // Reduced motion: no geometry; the fan stays put and dissolves once applied.
    NumberAnimation {
        id: revealAnimReduced
        target: root; property: "overlayFade"; to: 0.0; duration: 150
        easing.type: Easing.BezierSpline; easing.bezierCurve: [0, 0, 0.58, 1, 1, 1]
        onFinished: root.finishReveal()
    }

    IpcHandler {
        target: "radial"
        function step(delta: int): void { root.step(delta); }
        function dismiss(): void { root.dismiss(); }
        function apply(): void { root.applySelected(); }
    }

    function step(delta) {
        if (wallpapers.length === 0 || isClosing || isApplying) return;
        // Integer target, never derived from the in-flight animated value (fixes drift).
        targetIndex += delta;
        currentIndex = wrapIndex(targetIndex);
        animIndex = targetIndex;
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
        const idx = wrapIndex(targetIndex);
        const item = wallpapers[idx];
        if (!item || !item.path) {
            dismiss();
            return;
        }
        // Snap the fan to the exact slice being applied.
        jumpTo(targetIndex);
        isApplying = true;
        applyDone = false;
        closeAnimDone = false;
        openAnim.stop();
        revealStarted = false;
        revealDone = false;
        openProgress = 1.0; hubSlide = 1.0; lineProgress = 1.0;
        console.log("radial: applying", idx, item.path);
        applyProc.command = ["skwd-radial-apply", item.path];
        phase("select" + (reducedMotion ? " reduced" : ""));
        if (reducedMotion) {
            closeAnimDone = true;
            startApplyProc();
        } else {
            selectCloseAnim.start();
        }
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
        visible: !root.revealDone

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

            readonly property real orbR: 75
            // During select the apex travels to just past the right edge, so a 180 deg
            // wedge (the half-plane left of the apex) covers the full output.
            readonly property real hubX: (width - 96) + (1.0 - root.hubSlide) * 240 + root.selectProgress * 136
            readonly property real hubY: height / 2
            readonly property real maxR: Math.hypot(width, height) + 200
            readonly property real selP: root.selectProgress
            readonly property real centerSpanDeg: 42.0 * root.openProgress + selP * (180.0 - 42.0)
            readonly property real sideSpanDeg: 11.0 * root.openProgress
            readonly property real pushDeg: selP * 95.0

            // Positive offset = lower on screen. During select, sides are pushed away from center.
            function angleDegForOffset(off) {
                if (Math.abs(off) <= 0.5) return 180.0 - off * centerSpanDeg;
                const s = off > 0 ? 1 : -1;
                return 180.0 - s * (centerSpanDeg * 0.5 + (Math.abs(off) - 0.5) * sideSpanDeg + pushDeg);
            }

            function thumbPath(wp) {
                if (!wp || !wp.name) return "";
                const cache = Quickshell.env("XDG_CACHE_HOME") || (Quickshell.env("HOME") + "/.cache");
                return "file://" + cache + "/skwd-wall-v2/radial-thumbs/" + wp.name + ".jpg";
            }

            // Backdrop dim
            Rectangle {
                anchors.fill: parent
                color: "#0a0c12"
                opacity: 0.25 * root.backdropOpacity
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

            // GPU-clipped radial wedges: one stable delegate per wallpaper, so image
            // sources never get swapped while scrolling (no dark/empty slices).
            Item {
                anchors.fill: parent
                visible: root.wallpapers.length > 0 && root.openProgress > 0.005

                Repeater {
                    model: root.wallpapers.length
                    delegate: Item {
                        id: wedgeSlot
                        anchors.fill: parent

                        readonly property int total: root.wallpapers.length
                        readonly property real rel: {
                            let d = index - root.animIndex;
                            return d - total * Math.round(d / total);
                        }
                        readonly property bool near: Math.abs(rel) < 12
                        readonly property bool inFan: Math.abs(rel) < 8.5
                        readonly property real a0Deg: keyScope.angleDegForOffset(rel - 0.5)
                        readonly property real a1Deg: keyScope.angleDegForOffset(rel + 0.5)
                        readonly property real spanDeg: Math.max(0.0, a0Deg - a1Deg)
                        readonly property bool isCenter: Math.abs(rel) < 0.45
                        readonly property bool isSelected: root.isApplying && index === root.currentIndex
                        readonly property var wp: root.wallpapers[index]
                        readonly property string tUrl: keyScope.thumbPath(wp)
                        readonly property string fullUrl: (wp && wp.path) ? ("file://" + wp.path) : ""

                        visible: inFan && spanDeg > 0.15 && opacity > 0.01
                        opacity: isSelected ? 1.0 : root.othersFade
                        z: isSelected ? 150 : Math.round(100 - Math.abs(rel) * 10)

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

                                    // Translucent placeholder (never opaque black)
                                    Rectangle {
                                        anchors.fill: parent
                                        color: "#2a2c36"
                                        opacity: thumbImg.status === Image.Ready ? 0.0 : 0.35
                                    }

                                    Image {
                                        id: thumbImg
                                        anchors.fill: parent
                                        source: wedgeSlot.near ? wedgeSlot.tUrl : ""
                                        fillMode: Image.PreserveAspectCrop
                                        asynchronous: true
                                        cache: true
                                        smooth: true
                                    }

                                    Image {
                                        anchors.fill: parent
                                        source: (wedgeSlot.isCenter || wedgeSlot.isSelected) ? wedgeSlot.fullUrl : ""
                                        sourceSize.width: root.physW
                                        sourceSize.height: root.physH
                                        fillMode: Image.PreserveAspectCrop
                                        asynchronous: true
                                        cache: true
                                        smooth: true
                                        visible: status === Image.Ready
                                    }

                                    Rectangle {
                                        anchors.fill: parent
                                        color: "#0a0c12"
                                        opacity: wedgeSlot.isCenter ? 0.0 : Math.min(0.18, 0.04 + Math.abs(wedgeSlot.rel) * 0.025)
                                    }
                                }
                            }
                        }

                        // Divider lines along a0Deg / a1Deg, pivoting exactly on the hub
                        // (transformOrigin Left = (0, height/2) = hub point).
                        Rectangle {
                            x: keyScope.hubX
                            y: keyScope.hubY - height * 0.5
                            width: keyScope.maxR
                            height: 1.2
                            color: "#e6ffffff"
                            antialiasing: true
                            transformOrigin: Item.Left
                            rotation: wedgeSlot.a0Deg
                            opacity: root.othersFade
                            visible: opacity > 0.01
                        }
                        Rectangle {
                            x: keyScope.hubX
                            y: keyScope.hubY - height * 0.5
                            width: keyScope.maxR
                            height: 1.2
                            color: "#e6ffffff"
                            antialiasing: true
                            transformOrigin: Item.Left
                            rotation: wedgeSlot.a1Deg
                            opacity: root.othersFade
                            visible: opacity > 0.01
                        }
                    }
                }
            }

            // Orb: dark disc, fine tick ring, per-wallpaper dot ring, left diamond marker
            Item {
                id: hubBadge
                readonly property real c: 110
                x: keyScope.hubX - c
                y: keyScope.hubY - c
                width: c * 2
                height: c * 2
                opacity: root.hubOpacity
                visible: opacity > 0.01
                z: 200

                readonly property int total: root.wallpapers.length
                readonly property int dotCount: Math.min(total, 120)
                readonly property real dotSize: total <= 60 ? 3.2 : (total <= 120 ? 2.4 : 2.0)
                readonly property real dotR: 99
                function dotAngle(pos) { return (-90.0 + pos / Math.max(1, total) * 360.0) * Math.PI / 180.0; }

                // Soft dark halo behind the disc
                Rectangle {
                    anchors.centerIn: parent
                    width: 2 * (keyScope.orbR + 14)
                    height: width
                    radius: width / 2
                    color: "#8c0b0c11"
                    antialiasing: true
                }

                // Fine tick ring
                Repeater {
                    model: 90
                    delegate: Item {
                        x: hubBadge.c
                        y: hubBadge.c
                        width: 0
                        height: 0
                        rotation: index * 4.0
                        Rectangle {
                            readonly property bool major: (index % 5) === 0
                            x: keyScope.orbR + 4
                            y: -height / 2
                            width: major ? 6 : 3.5
                            height: 1
                            color: major ? "#a6ffffff" : "#4dffffff"
                            antialiasing: true
                        }
                    }
                }

                // One dot per wallpaper (evenly sampled above 120)
                Repeater {
                    model: hubBadge.dotCount
                    delegate: Rectangle {
                        readonly property real pos: index * hubBadge.total / Math.max(1, hubBadge.dotCount)
                        readonly property real ang: hubBadge.dotAngle(pos)
                        width: hubBadge.dotSize
                        height: width
                        radius: width / 2
                        x: hubBadge.c + Math.cos(ang) * hubBadge.dotR - width / 2
                        y: hubBadge.c + Math.sin(ang) * hubBadge.dotR - height / 2
                        color: "#73ffffff"
                        antialiasing: true
                    }
                }

                // Current-wallpaper marker on the dot ring (follows scrolling)
                Rectangle {
                    readonly property real pos: {
                        const n = Math.max(1, hubBadge.total);
                        return ((root.animIndex % n) + n) % n;
                    }
                    readonly property real ang: hubBadge.dotAngle(pos)
                    width: 8
                    height: 8
                    radius: 4
                    x: hubBadge.c + Math.cos(ang) * hubBadge.dotR - 4
                    y: hubBadge.c + Math.sin(ang) * hubBadge.dotR - 4
                    color: root.accentColor
                    border.color: "#e6ffffff"
                    border.width: 1
                    antialiasing: true
                    visible: hubBadge.total > 0
                }

                // Main dark disc
                Rectangle {
                    anchors.centerIn: parent
                    width: keyScope.orbR * 2
                    height: width
                    radius: width / 2
                    color: "#f5111218"
                    border.color: "#66ffffff"
                    border.width: 1
                    antialiasing: true

                    Column {
                        anchors.centerIn: parent
                        spacing: 9

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: String(root.currentIndex + 1).padStart(2, "0")
                            color: "#ffffff"
                            font.pixelSize: 42
                            font.weight: Font.Bold
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: "ALL WALLPAPERS"
                            color: "#a6ffffff"
                            font.pixelSize: 8
                            font.weight: Font.DemiBold
                            font.letterSpacing: 2.2
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: "/ " + root.wallpapers.length
                            color: "#d9ffffff"
                            font.pixelSize: 13
                            font.weight: Font.DemiBold
                        }
                    }
                }

                // Diamond marker on the disc's left edge, where the slices emerge
                Rectangle {
                    width: 9
                    height: 9
                    x: hubBadge.c - keyScope.orbR - width / 2
                    y: hubBadge.c - height / 2
                    rotation: 45
                    color: root.accentColor
                    border.color: "#ffffff"
                    border.width: 1
                    antialiasing: true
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
