import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

PanelWindow {
    id: root

    screen: Quickshell.screens.find(s => s.name === Quickshell.env("MODESTY_SCREEN")) ?? Quickshell.screens[0]
    implicitWidth: screen?.width ?? 1920
    implicitHeight: screen?.height ?? 1080
    color: "transparent"

    property bool opened: false
    property int selectedIndex: 0
    property var windowsList: []
    property int pendingStep: 0

    visible: opened || strip.opacity > 0.01

    WlrLayershell.namespace: "modesty-window-switcher"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: opened ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    exclusiveZone: 0

    anchors {
        top: true
        left: true
        right: true
        bottom: true
    }

    mask: Region {
        item: root.opened ? inputCatcher : null
    }

    // Warm mocha palette matching Kitty Catppuccin Mocha (Qt #AARRGGBB)
    readonly property color colSurface: "#e01b1820"
    readonly property color colRim: "#2cf5e0dc"
    readonly property color colFocusRim: "#90f5e0dc"
    readonly property color colPreviewBg: "#ff131016"
    readonly property color colText: "#ece4e0"
    readonly property color colMuted: "#9c8d92"

    function resolveIcon(appId) {
        if (!appId) return Quickshell.iconPath("application-x-executable", true);
        const lower = appId.toLowerCase();
        const base = lower.replace(/-app$/, "").replace(/-browser$/, "");
        const candidates = [appId, lower, base + "-desktop", base, lower.replace(/\..*$/, "")];
        for (let i = 0; i < candidates.length; i++) {
            const p = Quickshell.iconPath(candidates[i], true);
            if (p && p.length > 0) return p;
        }
        return Quickshell.iconPath("application-x-executable", true);
    }

    function findToplevel(appId, title) {
        const raw = ToplevelManager.toplevels?.values ?? [];
        const wApp = (appId || "").toLowerCase();
        const wTitle = (title || "").trim();
        for (let i = 0; i < raw.length; i++) {
            const tl = raw[i];
            if ((tl.appId || "").toLowerCase() === wApp && (tl.title || "").trim() === wTitle) return tl;
        }
        for (let i = 0; i < raw.length; i++) {
            const tl = raw[i];
            if ((tl.appId || "").toLowerCase() === wApp && wApp.length > 0) return tl;
        }
        for (let i = 0; i < raw.length; i++) {
            const tl = raw[i];
            if ((tl.title || "").trim() === wTitle && wTitle.length > 0) return tl;
        }
        return null;
    }

    function normalizeWindows(wins) {
        const out = [];
        for (let i = 0; i < wins.length; i++) {
            const w = wins[i];
            out.push({
                id: w.id,
                title: w.title || w.app_id || "Untitled",
                appId: w.app_id || "window",
                isFocused: !!w.is_focused
            });
        }
        return out;
    }

    function openWithStep(delta) {
        if (opened && windowsList.length > 0) {
            step(delta);
            return;
        }
        pendingStep = delta;
        fetchProc.running = false;
        fetchProc.running = true;
    }

    function step(delta) {
        const n = windowsList.length;
        if (n === 0) return;
        selectedIndex = ((selectedIndex + delta) % n + n) % n;
        cardList.positionViewAtIndex(selectedIndex, ListView.Contain);
    }

    function confirm() {
        if (!opened) return;
        const target = windowsList[selectedIndex];
        opened = false;
        if (target && target.id !== undefined) {
            focusProc.running = false;
            focusProc.command = ["niri", "msg", "action", "focus-window", "--id", String(target.id)];
            focusProc.running = true;
        }
    }

    function cancel() {
        opened = false;
    }

    function status() {
        const raw = ToplevelManager.toplevels?.values ?? [];
        const matched = windowsList.filter(w => findToplevel(w.appId, w.title) !== null).length;
        return JSON.stringify({
            opened: opened,
            count: windowsList.length,
            selectedIndex: selectedIndex,
            toplevelCount: raw.length,
            matchedCount: matched
        });
    }

    Process {
        id: fetchProc
        command: ["niri", "msg", "-j", "windows"]
        stdout: StdioCollector {
            onStreamFinished: {
                let parsed = [];
                try {
                    parsed = JSON.parse(text);
                } catch (e) {
                    return;
                }
                if (!Array.isArray(parsed) || parsed.length === 0) {
                    root.opened = false;
                    return;
                }

                parsed.sort((a, b) => {
                    if (a.is_focused !== b.is_focused) return a.is_focused ? -1 : 1;
                    const ta = a.focus_timestamp ? (a.focus_timestamp.secs * 1e9 + a.focus_timestamp.nanos) : 0;
                    const tb = b.focus_timestamp ? (b.focus_timestamp.secs * 1e9 + b.focus_timestamp.nanos) : 0;
                    return tb - ta;
                });

                root.windowsList = root.normalizeWindows(parsed);
                const n = root.windowsList.length;
                root.selectedIndex = n <= 1 ? 0 : (root.pendingStep >= 0 ? 1 : n - 1);
                root.opened = true;
                focusCatcher.forceActiveFocus();
                cardList.positionViewAtIndex(root.selectedIndex, ListView.Center);
            }
        }
    }

    Process {
        id: focusProc
        command: ["niri", "msg", "action", "focus-window", "--id", "0"]
    }

    Item {
        id: inputCatcher
        anchors.fill: parent

        Rectangle {
            anchors.fill: parent
            color: "#2a09080b"
            opacity: root.opened ? 1.0 : 0.0
            Behavior on opacity {
                NumberAnimation { duration: 130; easing.type: Easing.OutCubic }
            }
        }

        MouseArea {
            anchors.fill: parent
            onClicked: root.cancel()
        }

        Item {
            id: focusCatcher
            anchors.fill: parent
            focus: root.opened

            Keys.onPressed: (event) => {
                if (!root.opened) return;
                if (event.key === Qt.Key_Tab) {
                    root.step((event.modifiers & Qt.ShiftModifier) ? -1 : 1);
                    event.accepted = true;
                } else if (event.key === Qt.Key_Backtab) {
                    root.step(-1);
                    event.accepted = true;
                } else if (event.key === Qt.Key_Right || event.key === Qt.Key_L) {
                    root.step(1);
                    event.accepted = true;
                } else if (event.key === Qt.Key_Left || event.key === Qt.Key_H) {
                    root.step(-1);
                    event.accepted = true;
                } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                    root.confirm();
                    event.accepted = true;
                } else if (event.key === Qt.Key_Escape) {
                    root.cancel();
                    event.accepted = true;
                }
            }

            Keys.onReleased: (event) => {
                if (!root.opened) return;
                if (event.key === Qt.Key_Alt || event.key === Qt.Key_AltGr) {
                    root.confirm();
                    event.accepted = true;
                }
            }
        }

        // Single quiet frosted strip — no header bar, no footer hints, no nested boxes
        Rectangle {
            id: strip
            anchors.centerIn: parent

            readonly property int cardW: 280
            readonly property int previewH: 175
            readonly property int labelH: 28
            readonly property int cardH: previewH + labelH + 8
            readonly property int gap: 18
            readonly property int maxVisible: Math.max(1, Math.min(5, Math.floor((root.width - 128) / (cardW + gap))))
            readonly property int visibleCount: Math.max(1, Math.min(root.windowsList.length, maxVisible))

            width: Math.min(root.width - 64, visibleCount * cardW + Math.max(0, visibleCount - 1) * gap + 40)
            height: cardH + 36
            radius: 18
            color: root.colSurface
            border.width: 1
            border.color: root.colRim

            opacity: root.opened ? 1.0 : 0.0
            scale: root.opened ? 1.0 : 0.96

            Behavior on opacity {
                NumberAnimation { duration: 130; easing.type: Easing.OutCubic }
            }
            Behavior on scale {
                NumberAnimation { duration: 150; easing.type: Easing.OutCubic }
            }

            MouseArea {
                anchors.fill: parent
                onClicked: {}
            }

            ListView {
                id: cardList
                anchors.fill: parent
                anchors.leftMargin: 20
                anchors.rightMargin: 20
                anchors.topMargin: 18
                anchors.bottomMargin: 18
                orientation: ListView.Horizontal
                spacing: strip.gap
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                highlightMoveDuration: 140
                model: root.windowsList
                currentIndex: root.selectedIndex

                delegate: Item {
                    id: card
                    width: strip.cardW
                    height: strip.cardH

                    required property int index
                    required property var modelData
                    readonly property bool active: index === root.selectedIndex

                    scale: active ? 1.0 : 0.95
                    opacity: active ? 1.0 : 0.62

                    Behavior on scale {
                        NumberAnimation { duration: 140; easing.type: Easing.OutCubic }
                    }
                    Behavior on opacity {
                        NumberAnimation { duration: 140; easing.type: Easing.OutCubic }
                    }

                    Column {
                        anchors.fill: parent
                        spacing: 8

                        // Borderless live preview frame with single focus ring when active
                        Rectangle {
                            id: frame
                            width: parent.width
                            height: strip.previewH
                            radius: 10
                            color: root.colPreviewBg
                            border.width: card.active ? 1.5 : 1
                            border.color: card.active ? root.colFocusRim : "#14ffffff"
                            clip: true

                            Behavior on border.color {
                                ColorAnimation { duration: 120; easing.type: Easing.OutCubic }
                            }

                            ScreencopyView {
                                id: liveView
                                anchors.fill: parent
                                anchors.margins: card.active ? 1.5 : 1
                                captureSource: root.opened ? root.findToplevel(card.modelData.appId, card.modelData.title) : null
                                live: root.opened && card.active
                                constraintSize: Qt.size(Math.round(frame.width * 2), Math.round(frame.height * 2))
                            }

                            Image {
                                anchors.centerIn: parent
                                visible: !liveView.hasContent
                                source: root.resolveIcon(card.modelData.appId)
                                sourceSize: Qt.size(48, 48)
                                width: 44
                                height: 44
                                smooth: true
                                opacity: 0.9
                            }
                        }

                        // Single minimal label row: icon + title
                        RowLayout {
                            width: parent.width
                            height: strip.labelH
                            spacing: 8

                            Image {
                                source: root.resolveIcon(card.modelData.appId)
                                sourceSize: Qt.size(18, 18)
                                width: 16
                                height: 16
                                smooth: true
                            }

                            Text {
                                Layout.fillWidth: true
                                text: card.modelData.title
                                color: card.active ? root.colText : root.colMuted
                                font.pixelSize: 12
                                font.weight: card.active ? Font.Medium : Font.Normal
                                elide: Text.ElideRight

                                Behavior on color {
                                    ColorAnimation { duration: 120 }
                                }
                            }
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onEntered: {
                            if (root.opened && root.selectedIndex !== card.index) {
                                root.selectedIndex = card.index;
                            }
                        }
                        onClicked: {
                            root.selectedIndex = card.index;
                            root.confirm();
                        }
                    }
                }
            }
        }
    }
}
