import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

ShellRoot {
    id: root

    property string oldPath: ""
    property string newPath: ""
    property string coralPath: ""
    property string subjectPath: ""
    property string labelText: ""
    property var bbox: [0.25, 0.2, 0.5, 0.6]
    property var contour: []

    property real traceProgress: 0.0
    property real boxOpacity: 0.0
    property real coralReveal: 0.0
    property real subjectReveal: 0.0
    property real bgReveal: 0.0
    property real uiFade: 1.0
    property real stageOpacity: 1.0
    property bool assetsReady: false
    // Hold mode: the rotator starts this overlay right after studio-vector is
    // staged, showing the CURRENT wallpaper opaque on the bottom layer. The
    // next apply then hard-cuts underneath it, invisible, and play() animates
    // old -> new from here. Without the hold, the new wallpaper was visible
    // for a moment before the overlay came up.
    property bool holding: false
    property bool playing: false
    property bool waitingAssets: false
    // Reveal gate: the final frame (new wallpaper, opaque) is held until the
    // rotator confirms the daemon has rendered that same wallpaper underneath
    // (reveal() IPC). Dissolving on a timer showed the old frame whenever the
    // daemon handoff was slower than the animation.
    property bool animDone: false
    property bool revealConfirmed: false

    // True once the held OLD wallpaper is decoded and the stage is shown.
    // The rotator waits for the ready file before it stages the config, so
    // the daemon never swaps before this overlay covers the screen.
    readonly property bool holdShown: root.holding && oldImg.status === Image.Ready
    onHoldShownChanged: if (root.holdShown) readyTimer.restart()

    function loadActive() { activeProc.running = false; activeProc.running = true; }

    function tryStartAnim() {
        if (!root.waitingAssets) return;
        const ready = (newImg.status === Image.Ready || newImg.status === Image.Error)
                   && (coralImg.status === Image.Ready || coralImg.status === Image.Error || root.coralPath === "")
                   && (subjectImg.status === Image.Ready || subjectImg.status === Image.Error || root.subjectPath === "");
        if (ready) {
            root.waitingAssets = false;
            prepTimeout.stop();
            root.assetsReady = true;
            vectorAnim.start();
        }
    }

    function startPlay(a) {
        if (a.oldPath) root.oldPath = "file://" + a.oldPath;
        if (a.newPath) root.newPath = "file://" + a.newPath;
        if (!a.metaPath) { finishNow(); return; }
        root.playing = true;
        holdSafety.stop();
        safety.restart();
        metaProc.command = ["cat", a.metaPath];
        metaProc.running = true;
    }

    // Final frame (new image, opaque) reached: dissolve only once the
    // rotator confirmed via reveal() that the daemon shows the same image.
    function animFinished() {
        if (root.animDone) return;
        root.animDone = true;
        if (root.revealConfirmed) { revealFallback.stop(); dissolveAnim.start(); }
        else revealFallback.restart();
    }

    function confirmReveal() {
        root.revealConfirmed = true;
        if (root.animDone && !dissolveAnim.running) { revealFallback.stop(); dissolveAnim.start(); }
    }

    // No meta (prep failed): fade the held old image out to reveal the
    // daemon's new wallpaper underneath, then quit.
    function finishNow() {
        if (root.newPath === "") { Qt.quit(); return; }
        root.holding = true;
        root.uiFade = 0.0;
        holdSafety.stop();
        safety.restart();
        abortAnim.start();
    }

    IpcHandler {
        target: "studiovector"
        // play() only re-reads active.json; if that still says "hold" the
        // overlay would keep holding forever, so arm the hold-safety here.
        function play(): void { holdSafety.restart(); root.loadActive(); }
        function abort(): void { root.finishNow(); }
        function reveal(): void { root.confirmReveal(); }
        function ping(): string {
            if (root.animDone && !root.revealConfirmed) return "revealwait";
            return root.playing ? "playing" : (root.holdShown ? "holding" : "idle");
        }
    }

    readonly property string cacheDir: Quickshell.env("XDG_CACHE_HOME") || (Quickshell.env("HOME") + "/.cache")

    // Give the compositor a couple of frames to present the held image.
    Timer {
        id: readyTimer
        interval: 100
        running: false
        onTriggered: readyProc.running = true
    }

    Process {
        id: readyProc
        running: false
        command: ["sh", "-c", "printf '1\\n' > \"$1/skwd-wall-v2/studio-vector/ready\"", "sh", root.cacheDir]
    }

    Process {
        id: activeProc
        command: ["cat", root.cacheDir + "/skwd-wall-v2/studio-vector/active.json"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const a = JSON.parse(this.text);
                    if (a.mode === "hold") {
                        if (root.playing) return;
                        if (!a.holdPath) { Qt.quit(); return; }
                        root.oldPath = "file://" + a.holdPath;
                        root.holding = true;
                        return;
                    }
                    root.startPlay(a);
                } catch (e) {
                    Qt.quit();
                }
            }
        }
    }

    Process {
        id: metaProc
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const m = JSON.parse(this.text);
                    root.labelText = m.label || "";
                    if (Array.isArray(m.bbox) && m.bbox.length === 4) root.bbox = m.bbox;
                    if (Array.isArray(m.contour)) root.contour = m.contour;
                    if (m.coral) root.coralPath = "file://" + m.coral;
                    if (m.subject) root.subjectPath = "file://" + m.subject;
                    root.waitingAssets = true;
                    prepTimeout.restart();
                    root.tryStartAnim();
                } catch (e) {
                    root.finishNow();
                }
            }
        }
    }

    NumberAnimation {
        id: abortAnim
        target: root; property: "bgReveal"; to: 1.0; duration: 240; easing.type: Easing.OutCubic
        onFinished: root.animFinished()
    }

    // Final dissolve, started only after reveal() (or revealFallback): the
    // daemon shows the same new wallpaper under this Bottom-layer overlay, so
    // fading the stage out is invisible apart from the UI already gone.
    SequentialAnimation {
        id: dissolveAnim
        PauseAnimation { duration: 30 }
        NumberAnimation { target: root; property: "stageOpacity"; from: 1.0; to: 0.0; duration: 300; easing.type: Easing.InOutQuad }
        ScriptAction { script: Qt.quit() }
    }

    SequentialAnimation {
        id: vectorAnim
        running: false

        // Stage 1 + Stage 2 overlap: trace contour, pop bounding box, fill coral mask upward
        ParallelAnimation {
            NumberAnimation { target: root; property: "traceProgress"; from: 0.0; to: 1.0; duration: 520; easing.type: Easing.InOutCubic }
            SequentialAnimation {
                PauseAnimation { duration: 260 }
                ParallelAnimation {
                    NumberAnimation { target: root; property: "boxOpacity"; from: 0.0; to: 1.0; duration: 180; easing.type: Easing.OutCubic }
                    NumberAnimation { target: root; property: "coralReveal"; from: 0.0; to: 1.0; duration: 420; easing.type: Easing.OutCubic }
                }
            }
        }

        // Stage 3: reveal new subject downward out of the coral cutout
        NumberAnimation { target: root; property: "subjectReveal"; from: 0.0; to: 1.0; duration: 440; easing.type: Easing.OutCubic }

        // Stage 4: reveal full new background & fade Figma UI
        ParallelAnimation {
            NumberAnimation { target: root; property: "bgReveal"; from: 0.0; to: 1.0; duration: 520; easing.type: Easing.InOutCubic }
            NumberAnimation { target: root; property: "uiFade"; from: 1.0; to: 0.0; duration: 380; easing.type: Easing.InQuad }
        }

        onFinished: root.animFinished()
    }

    // Never stick: if no reveal() arrives, dissolve anyway.
    Timer {
        id: revealFallback
        interval: 3500
        running: false
        onTriggered: if (!dissolveAnim.running) dissolveAnim.start()
    }

    Timer {
        id: prepTimeout
        interval: 450
        running: false
        onTriggered: {
            if (root.waitingAssets) {
                root.waitingAssets = false;
                root.assetsReady = true;
                vectorAnim.start();
            }
        }
    }

    // Hold-safety: quit if still holding (not playing) 12 s after play().
    // Armed only once play() arrives: prep already ran by then, and the
    // play animation itself is guarded by `safety`.
    Timer {
        id: holdSafety
        interval: 12000
        running: false
        onTriggered: if (!root.playing) Qt.quit()
    }

    // Orphaned-hold watchdog: a legit hold has the staging flag present, or a
    // rotator run holding curated-rotate.lock (spawning, prepping, playing).
    // Neither for 12 s straight means the rotator died: quit.
    property real lastHoldLegitMs: Date.now()
    Timer {
        id: orphanCheck
        interval: 1000
        repeat: true
        running: root.holding && !root.playing
        onRunningChanged: if (running) root.lastHoldLegitMs = Date.now()
        onTriggered: {
            if (Date.now() - root.lastHoldLegitMs > 12000) { Qt.quit(); return; }
            orphanProc.running = true;
        }
    }
    Process {
        id: orphanProc
        running: false
        command: ["sh", "-c", "test -e \"$1/skwd-wall-v2/next-is-studio-vector\" || ! flock -n \"$1/skwd-wall-v2/curated-rotate.lock\" true", "sh", root.cacheDir]
        onExited: (exitCode, exitStatus) => { if (exitCode === 0) root.lastHoldLegitMs = Date.now(); }
    }

    // Safety timeout once playback starts (not while holding)
    Timer {
        id: safety
        interval: 9000
        running: false
        onTriggered: Qt.quit()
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
        WlrLayershell.namespace: "skwd-studio-vector"
        WlrLayershell.layer: WlrLayer.Bottom
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        mask: Region {}
        color: "transparent"

        Item {
            id: stage
            anchors.fill: parent
            visible: root.assetsReady || root.holding
            opacity: root.stageOpacity

            // Previous wallpaper underneath (stays opaque so desktop never bleeds through)
            Image {
                id: oldImg
                anchors.fill: parent
                source: root.oldPath
                sourceSize.width: 1920
                sourceSize.height: 1080
                fillMode: Image.PreserveAspectCrop
                opacity: 1.0
                asynchronous: true
                cache: true
            }

            // Full new wallpaper revealing cleanly in Stage 4
            Image {
                id: newImg
                anchors.fill: parent
                source: root.newPath
                sourceSize.width: 1920
                sourceSize.height: 1080
                fillMode: Image.PreserveAspectCrop
                opacity: root.bgReveal
                asynchronous: true
                cache: true
                onStatusChanged: root.tryStartAnim()
            }

            // Coral cutout mask rising upward inside bounding area
            Item {
                readonly property real bx: root.bbox[0] * stage.width
                readonly property real by: root.bbox[1] * stage.height
                readonly property real bw: root.bbox[2] * stage.width
                readonly property real bh: root.bbox[3] * stage.height
                readonly property real clipTop: by + bh * (1.0 - root.coralReveal)

                x: 0
                y: clipTop
                width: stage.width
                height: Math.max(0, stage.height - clipTop)
                clip: true
                opacity: root.uiFade
                visible: root.coralReveal > 0.005 && root.uiFade > 0.01

                Image {
                    id: coralImg
                    x: 0
                    y: -parent.y
                    width: stage.width
                    height: stage.height
                    source: root.coralPath
                    sourceSize.width: 1920
                    sourceSize.height: 1080
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    cache: true
                    onStatusChanged: root.tryStartAnim()
                }
            }

            // New wallpaper's subject descending out of the coral cutout
            Item {
                readonly property real by: root.bbox[1] * stage.height
                readonly property real bh: root.bbox[3] * stage.height
                readonly property real revealBottom: by + bh * root.subjectReveal

                x: 0
                y: 0
                width: stage.width
                height: revealBottom
                clip: true
                opacity: 1.0
                visible: root.subjectReveal > 0.005

                Image {
                    id: subjectImg
                    anchors.fill: undefined
                    x: 0
                    y: 0
                    width: stage.width
                    height: stage.height
                    source: root.subjectPath
                    sourceSize.width: 1920
                    sourceSize.height: 1080
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    cache: true
                    onStatusChanged: root.tryStartAnim()
                }
            }

            // Figma pen-tool contour path & anchor nodes
            Canvas {
                id: contourCanvas
                anchors.fill: parent
                opacity: root.uiFade
                antialiasing: true

                Connections {
                    target: root
                    function onTraceProgressChanged() { contourCanvas.requestPaint(); }
                    function onContourChanged() { contourCanvas.requestPaint(); }
                }

                onPaint: {
                    const ctx = getContext("2d");
                    ctx.clearRect(0, 0, width, height);
                    const pts = root.contour;
                    if (!pts || pts.length < 3 || root.traceProgress <= 0.005) return;

                    const totalSegs = pts.length;
                    const exact = root.traceProgress * totalSegs;
                    const fullSegs = Math.min(totalSegs, Math.floor(exact));
                    const frac = exact - fullSegs;

                    ctx.save();
                    ctx.strokeStyle = "#e0553b";
                    ctx.lineWidth = 1.8;
                    ctx.lineJoin = "round";
                    ctx.lineCap = "round";
                    ctx.beginPath();
                    ctx.moveTo(pts[0][0] * width, pts[0][1] * height);

                    for (let i = 1; i <= fullSegs; i++) {
                        const p = pts[i % totalSegs];
                        ctx.lineTo(p[0] * width, p[1] * height);
                    }
                    if (fullSegs < totalSegs && frac > 0.0) {
                        const p0 = pts[fullSegs % totalSegs];
                        const p1 = pts[(fullSegs + 1) % totalSegs];
                        const px = (p0[0] + (p1[0] - p0[0]) * frac) * width;
                        const py = (p0[1] + (p1[1] - p0[1]) * frac) * height;
                        ctx.lineTo(px, py);
                    }
                    ctx.stroke();

                    // Draw crisp white square Figma anchor nodes on traced vertices
                    const nodeStep = Math.max(1, Math.floor(pts.length / 18));
                    for (let i = 0; i <= fullSegs && i < pts.length; i += nodeStep) {
                        const nx = pts[i][0] * width;
                        const ny = pts[i][1] * height;
                        ctx.fillStyle = "#ffffff";
                        ctx.fillRect(nx - 2.5, ny - 2.5, 5, 5);
                        ctx.strokeStyle = "#e0553b";
                        ctx.lineWidth = 1.2;
                        ctx.strokeRect(nx - 2.5, ny - 2.5, 5, 5);
                    }
                    ctx.restore();
                }
            }

            // Figma selection bounding box + 8 white handles + top-left label pill
            Item {
                id: figmaBox
                readonly property real bx: root.bbox[0] * stage.width
                readonly property real by: root.bbox[1] * stage.height
                readonly property real bw: root.bbox[2] * stage.width
                readonly property real bh: root.bbox[3] * stage.height

                x: bx
                y: by
                width: bw
                height: bh
                opacity: root.boxOpacity * root.uiFade
                visible: opacity > 0.01

                Rectangle {
                    anchors.fill: parent
                    color: "transparent"
                    border.color: "#e0553b"
                    border.width: 1.4
                }

                // Top-left coral Figma layer label pill (clamped inside screen when subject touches top edge)
                Rectangle {
                    visible: root.labelText !== ""
                    x: Math.max(8 - figmaBox.bx, 0)
                    y: Math.max(8 - figmaBox.by, -height - 4)
                    height: 20
                    width: labelTxt.implicitWidth + 14
                    radius: 2
                    color: "#e0553b"

                    Text {
                        id: labelTxt
                        anchors.centerIn: parent
                        text: root.labelText
                        color: "#ffffff"
                        font.pixelSize: 10
                        font.bold: true
                    }
                }

                // 8 Figma square resize handles (4 corners + 4 midpoints)
                Repeater {
                    model: [
                        [0.0, 0.0], [0.5, 0.0], [1.0, 0.0],
                        [0.0, 0.5],             [1.0, 0.5],
                        [0.0, 1.0], [0.5, 1.0], [1.0, 1.0]
                    ]
                    delegate: Rectangle {
                        x: modelData[0] * figmaBox.width - 3.5
                        y: modelData[1] * figmaBox.height - 3.5
                        width: 7
                        height: 7
                        color: "#ffffff"
                        border.color: "#e0553b"
                        border.width: 1.3
                    }
                }
            }
        }
    }
}
