import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.services
import qs.components
import qs.theme

PanelWindow {
    id: window

    screen: Quickshell.screens.find(s => s.name === Quickshell.env("MODESTY_SCREEN")) ?? Quickshell.screens[0]
    implicitWidth: screen?.width ?? 1920
    implicitHeight: screen?.height ?? 1080
    color: "transparent"

    property bool opened: false
    visible: opened || card.opacity > 0.01

    WlrLayershell.namespace: "modesty-shortcut-reference"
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
        item: window.opened ? windowArea : null
    }

    Item { id: windowArea; anchors.fill: parent }

    // State
    property var registryData: ({ "total": 0, "categories": [], "shortcuts": [], "generatedAt": "" })
    property bool isLoading: true
    property string loadError: ""
    property string syncState: "idle" // "idle" | "syncing" | "ok" | "error"
    property string syncMessage: ""
    property string activeCategory: "All Shortcuts"
    property string scopeFilter: "all" // "all" | "global" | "app"
    property string searchQuery: ""
    property string copiedChord: ""
    property int selectedItemIndex: 0

    // Design tokens derived from Theme (neutral ramp, 3 text roles, 1 accent)
    readonly property color mutedText: Theme.withAlpha(Theme.text, 0.62)
    readonly property color hairline: Theme.withAlpha(Theme.text, Theme.light ? 0.10 : 0.08)
    readonly property color softDivider: Theme.withAlpha(Theme.text, Theme.light ? 0.07 : 0.05)
    readonly property color railSurface: Theme.light
        ? Theme.withAlpha(Theme.surfaceSolid, 0.65)
        : Theme.withAlpha(Theme.surfaceSolid, 0.44)
    readonly property color raisedSurface: Theme.light
        ? "#ffffff"
        : Qt.lighter(Theme.surfaceSolid, 1.12)
    readonly property int animEnterMs: Tokens.reducedMotion ? 0 : 140
    readonly property int animExitMs: Tokens.reducedMotion ? 0 : 100

    readonly property string registryPath: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/quickshell/config/shortcuts/shortcut_registry.json"
    readonly property string syncScriptPath: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/quickshell/scripts/sync_shortcuts.py"

    function open(): void {
        opened = true;
        reload();
        selectedItemIndex = 0;
        Qt.callLater(() => {
            searchField.forceActiveFocus();
        });
    }

    function close(): void {
        opened = false;
    }

    function toggle(): void {
        if (opened) close();
        else open();
    }

    function reload(): void {
        if (!registryFile) return;
        try {
            registryFile.reload();
        } catch (e) {
            loadError = "Unable to read registry file";
            isLoading = false;
        }
    }

    function runSync(): void {
        if (syncProc.running) return;
        syncState = "syncing";
        syncMessage = "";
        syncProc.running = true;
    }

    function resetFilters(): void {
        searchField.text = "";
        searchQuery = "";
        scopeFilter = "all";
        activeCategory = "All Shortcuts";
        selectedItemIndex = 0;
        shortcutListView.positionViewAtBeginning();
        searchField.forceActiveFocus();
    }

    function copyChord(keys): void {
        const chord = (keys || []).join(" + ");
        if (!chord) return;
        copiedChord = chord;
        clipboardWriter.command = ["wl-copy", "--", chord];
        clipboardWriter.running = false;
        clipboardWriter.running = true;
        copyFeedbackTimer.restart();
    }

    function formatTimestamp(iso): string {
        if (!iso) return "";
        const d = new Date(iso);
        if (isNaN(d.getTime())) return "";
        const hh = String(d.getHours()).padStart(2, "0");
        const mm = String(d.getMinutes()).padStart(2, "0");
        const now = new Date();
        const sameDay = d.getFullYear() === now.getFullYear()
            && d.getMonth() === now.getMonth()
            && d.getDate() === now.getDate();
        if (sameDay) return "Synced " + hh + ":" + mm;
        const months = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];
        return "Synced " + months[d.getMonth()] + " " + d.getDate();
    }

    function moveSelection(delta): void {
        const total = matchingItems.length;
        if (total === 0) return;
        const next = Math.max(0, Math.min(total - 1, selectedItemIndex + delta));
        selectedItemIndex = next;
        const rowIdx = displayRows.findIndex(r => !r.isHeader && r.itemIndex === next);
        if (rowIdx >= 0) {
            shortcutListView.positionViewAtIndex(rowIdx, ListView.Contain);
        }
    }

    function activateSelection(): void {
        if (matchingItems.length === 0) return;
        const idx = Math.max(0, Math.min(matchingItems.length - 1, selectedItemIndex));
        copyChord(matchingItems[idx].keys);
    }

    // Group categories into quiet Desktop vs Tools index sections
    readonly property var categoryGroups: {
        const cats = registryData.categories || [];
        const desktopNames = [
            "System & Desktop",
            "Niri Window Management",
            "Workspaces",
            "Modesty Dynamic Island",
            "Quick Settings",
            "Media & Audio",
            "Display & Brightness",
            "Power & Session",
            "Screenshots & Utilities"
        ];
        const toolNames = [
            "Kitty Terminal",
            "Zsh & Shell",
            "Neovim & LazyVim",
            "Git & LazyGit",
            "OpenCode CLI",
            "Antigravity CLI",
            "Development Tools",
            "Browsers",
            "File Manager"
        ];
        const desktop = desktopNames.filter(c => cats.includes(c));
        const tools = toolNames.filter(c => cats.includes(c));
        const other = cats.filter(c => !desktopNames.includes(c) && !toolNames.includes(c));
        const groups = [];
        if (desktop.length > 0) groups.push({ label: "Desktop", items: desktop });
        if (tools.length > 0) groups.push({ label: "Apps & tools", items: tools });
        if (other.length > 0) groups.push({ label: "Other", items: other });
        return groups;
    }

    readonly property var scopedPool: {
        const list = registryData.shortcuts || [];
        if (scopeFilter === "global") return list.filter(i => i.scope === "global");
        if (scopeFilter === "app") return list.filter(i => i.scope !== "global");
        return list;
    }

    readonly property var categoryCounts: {
        const counts = ({});
        for (const item of scopedPool) {
            const c = item.category || "Other";
            counts[c] = (counts[c] || 0) + 1;
        }
        return counts;
    }

    readonly property var matchingItems: {
        const query = searchQuery.trim().toLowerCase();
        const terms = query ? query.split(/\s+/).filter(Boolean) : [];
        return scopedPool.filter(item => {
            if (activeCategory !== "All Shortcuts" && item.category !== activeCategory) return false;
            if (terms.length === 0) return true;
            const haystack = [
                item.action || "",
                item.description || "",
                item.application || "",
                item.category || "",
                (item.keys || []).join(" ")
            ].join(" ").toLowerCase();
            return terms.every(t => haystack.includes(t));
        });
    }

    readonly property var displayRows: {
        const items = matchingItems;
        if (items.length === 0) return [];
        const rows = [];
        const showHeaders = true;
        if (activeCategory !== "All Shortcuts") {
            rows.push({
                isHeader: true,
                title: activeCategory,
                count: items.length,
                showReset: !!searchQuery.trim() || scopeFilter !== "all" || activeCategory !== "All Shortcuts"
            });
            for (let i = 0; i < items.length; i++) {
                rows.push({
                    isHeader: false,
                    item: items[i],
                    itemIndex: i,
                    isLastInGroup: i === items.length - 1
                });
            }
            return rows;
        }

        const catOrder = registryData.categories || [];
        const grouped = ({});
        for (const item of items) {
            const cat = item.category || "Other";
            if (!grouped[cat]) grouped[cat] = [];
            grouped[cat].push(item);
        }

        const orderedCats = [];
        for (const c of catOrder) {
            if (grouped[c]) orderedCats.push(c);
        }
        for (const c of Object.keys(grouped)) {
            if (!orderedCats.includes(c)) orderedCats.push(c);
        }

        let itemIndex = 0;
        let firstHeader = true;
        for (const cat of orderedCats) {
            const group = grouped[cat];
            rows.push({
                isHeader: true,
                title: cat,
                count: group.length,
                showReset: firstHeader && (!!searchQuery.trim() || scopeFilter !== "all")
            });
            firstHeader = false;
            for (let j = 0; j < group.length; j++) {
                rows.push({
                    isHeader: false,
                    item: group[j],
                    itemIndex: itemIndex,
                    isLastInGroup: j === group.length - 1
                });
                itemIndex++;
            }
        }
        return rows;
    }

    onDisplayRowsChanged: {
        if (selectedItemIndex >= matchingItems.length) {
            selectedItemIndex = Math.max(0, matchingItems.length - 1);
        }
    }

    onActiveCategoryChanged: {
        selectedItemIndex = 0;
        if (shortcutListView) shortcutListView.positionViewAtBeginning();
    }

    onScopeFilterChanged: {
        selectedItemIndex = 0;
        if (shortcutListView) shortcutListView.positionViewAtBeginning();
    }

    onSearchQueryChanged: {
        selectedItemIndex = 0;
        if (shortcutListView) shortcutListView.positionViewAtBeginning();
    }

    FileView {
        id: registryFile
        path: window.registryPath
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try {
                const data = JSON.parse(text());
                if (data && Array.isArray(data.shortcuts)) {
                    window.registryData = data;
                    window.loadError = "";
                } else {
                    window.loadError = "Registry JSON is missing shortcuts";
                }
            } catch (e) {
                window.loadError = "Could not parse shortcut registry";
            }
            window.isLoading = false;
        }
        onLoadFailed: {
            window.loadError = "Shortcut registry file not found";
            window.isLoading = false;
        }
    }

    Process {
        id: syncProc
        command: ["python3", window.syncScriptPath]
        stderr: StdioCollector {
            id: syncErrCollector
        }
        onExited: exitCode => {
            if (exitCode === 0) {
                window.syncState = "ok";
                window.syncMessage = "";
                window.reload();
                syncResetTimer.restart();
            } else {
                window.syncState = "error";
                const errText = (syncErrCollector.text || "").trim();
                window.syncMessage = errText ? errText.split("\n")[0] : "Sync failed";
                syncResetTimer.restart();
            }
        }
    }

    Timer {
        id: syncResetTimer
        interval: 2600
        onTriggered: {
            window.syncState = "idle";
            window.syncMessage = "";
        }
    }

    Process {
        id: clipboardWriter
        command: ["wl-copy", "--", ""]
    }

    Timer {
        id: copyFeedbackTimer
        interval: 1800
        onTriggered: window.copiedChord = ""
    }

    Component.onCompleted: reload()

    // Quiet dimmed backdrop
    Rectangle {
        anchors.fill: parent
        color: Theme.light ? "#000000" : "#08080a"
        opacity: window.opened ? (Theme.light ? 0.28 : 0.56) : 0.0
        Behavior on opacity {
            NumberAnimation {
                duration: window.opened ? window.animEnterMs : window.animExitMs
                easing.type: Easing.OutCubic
            }
        }

        MouseArea {
            anchors.fill: parent
            onClicked: window.close()
        }
    }

    // Main reference window (solid neutral surface, single hairline, crisp 4px spacing grid)
    Rectangle {
        id: card
        width: Math.min(window.width - 64, 1080)
        height: Math.min(window.height - 64, 688)
        anchors.centerIn: parent
        radius: 16
        color: Theme.bgSolid
        border.width: 1
        border.color: Theme.withAlpha(Theme.text, Theme.light ? 0.14 : 0.12)
        clip: true

        opacity: window.opened ? 1.0 : 0.0
        transform: Translate {
            y: window.opened ? 0 : 6
            Behavior on y {
                NumberAnimation {
                    duration: window.opened ? window.animEnterMs : window.animExitMs
                    easing.type: Easing.OutCubic
                }
            }
        }
        Behavior on opacity {
            NumberAnimation {
                duration: window.opened ? window.animEnterMs : window.animExitMs
                easing.type: Easing.OutCubic
            }
        }

        // Prevent clicks inside card from dismissing backdrop
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            onClicked: mouse => mouse.accepted = true
        }

        Keys.onPressed: event => {
            if (event.key === Qt.Key_Escape) {
                if (searchField.text) {
                    searchField.text = "";
                } else {
                    window.close();
                }
                event.accepted = true;
            } else if ((event.modifiers & Qt.ControlModifier) && (event.key === Qt.Key_F || event.key === Qt.Key_K)) {
                searchField.forceActiveFocus();
                searchField.selectAll();
                event.accepted = true;
            } else if (event.key === Qt.Key_Down) {
                window.moveSelection(1);
                event.accepted = true;
            } else if (event.key === Qt.Key_Up) {
                window.moveSelection(-1);
                event.accepted = true;
            } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                window.activateSelection();
                event.accepted = true;
            }
        }

        ColumnLayout {
            anchors.fill: parent
            spacing: 0

            // -----------------------------------------------------------------
            // 1. HEADER (56px, calm single line, real Sync control)
            // -----------------------------------------------------------------
            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: 56

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 20
                    anchors.rightMargin: 20
                    spacing: 12

                    PanelText {
                        text: "Keyboard shortcuts"
                        font.pixelSize: 16
                        font.weight: Font.DemiBold
                        color: Theme.text
                    }

                    Text {
                        text: String(window.registryData.total || 0)
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 12
                        font.weight: Font.Normal
                        font.features: ({ "tnum": 1 })
                        color: window.mutedText
                        renderType: Tokens.textRenderType
                        textFormat: Text.PlainText
                    }

                    Item { Layout.fillWidth: true }

                    // Working Sync button (runs sync_shortcuts.py and reloads)
                    Rectangle {
                        id: syncBtn
                        implicitHeight: 32
                        implicitWidth: syncRow.implicitWidth + 20
                        radius: 8
                        color: syncMouse.containsMouse ? Theme.withAlpha(Theme.text, 0.08) : "transparent"
                        border.width: 1
                        border.color: syncMouse.containsMouse ? Theme.withAlpha(Theme.text, 0.16) : window.hairline
                        scale: syncMouse.pressed ? 0.97 : 1.0
                        Behavior on scale {
                            enabled: !Tokens.reducedMotion
                            NumberAnimation { duration: 100; easing.type: Easing.OutCubic }
                        }

                        Accessible.role: Accessible.Button
                        Accessible.name: "Sync shortcuts from Niri and app registry"

                        RowLayout {
                            id: syncRow
                            anchors.centerIn: parent
                            spacing: 6

                            Icon {
                                id: syncIcon
                                icon: window.syncState === "ok" ? "check" : "refresh"
                                size: 14
                                color: window.syncState === "ok"
                                    ? Theme.green
                                    : (window.syncState === "error" ? Theme.red : Theme.subtext)

                                RotationAnimation on rotation {
                                    from: 0
                                    to: 360
                                    duration: 900
                                    loops: Animation.Infinite
                                    running: window.syncState === "syncing" && !Tokens.reducedMotion
                                    onRunningChanged: if (!running) syncIcon.rotation = 0
                                }
                            }

                            PanelText {
                                text: window.syncState === "syncing"
                                    ? "Syncing"
                                    : (window.syncState === "ok" ? "Synced" : "Sync")
                                font.pixelSize: 12
                                font.weight: Font.Medium
                                color: window.syncState === "ok" ? Theme.green : Theme.text
                            }
                        }

                        MouseArea {
                            id: syncMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            enabled: window.syncState !== "syncing"
                            onClicked: window.runSync()
                        }
                    }

                    // Close button
                    Rectangle {
                        implicitWidth: 32
                        implicitHeight: 32
                        radius: 8
                        color: closeMouse.containsMouse ? Theme.withAlpha(Theme.text, 0.08) : "transparent"
                        scale: closeMouse.pressed ? 0.97 : 1.0
                        Behavior on scale {
                            enabled: !Tokens.reducedMotion
                            NumberAnimation { duration: 100; easing.type: Easing.OutCubic }
                        }

                        Accessible.role: Accessible.Button
                        Accessible.name: "Close shortcut reference"

                        Icon {
                            anchors.centerIn: parent
                            icon: "close"
                            size: 16
                            color: closeMouse.containsMouse ? Theme.text : Theme.subtext
                        }

                        MouseArea {
                            id: closeMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: window.close()
                        }
                    }
                }

                Rectangle {
                    anchors.bottom: parent.bottom
                    width: parent.width
                    height: 1
                    color: window.hairline
                }
            }

            // -----------------------------------------------------------------
            // 2. BODY (224px category index rail + fluid grouped ledger)
            // -----------------------------------------------------------------
            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 0

                // Left Index Rail (pure typography + tabular counts, no mixed icon sets)
                Rectangle {
                    Layout.preferredWidth: 244
                    Layout.fillHeight: true
                    color: window.railSurface

                    Flickable {
                        anchors.fill: parent
                        anchors.topMargin: 8
                        anchors.bottomMargin: 8
                        contentHeight: railCol.implicitHeight
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds

                        ScrollBar.vertical: ScrollBar {
                            policy: ScrollBar.AsNeeded
                            width: 4
                        }

                        ColumnLayout {
                            id: railCol
                            width: parent.width
                            spacing: 2

                            // All Shortcuts primary item
                            Rectangle {
                                id: allItem
                                Layout.fillWidth: true
                                Layout.leftMargin: 8
                                Layout.rightMargin: 8
                                implicitHeight: 32
                                radius: 8
                                readonly property bool selected: window.activeCategory === "All Shortcuts"
                                color: selected
                                    ? window.raisedSurface
                                    : (allMouse.containsMouse ? Theme.withAlpha(Theme.text, 0.05) : "transparent")
                                border.width: selected ? 1 : 0
                                border.color: selected ? Theme.withAlpha(Theme.text, 0.10) : "transparent"

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 12
                                    anchors.rightMargin: 12
                                    spacing: 8

                                    PanelText {
                                        Layout.fillWidth: true
                                        text: "All shortcuts"
                                        font.pixelSize: 13
                                        font.weight: allItem.selected ? Font.Medium : Font.Normal
                                        color: allItem.selected ? Theme.text : Theme.subtext
                                    }

                                    Text {
                                        text: String(window.scopedPool.length)
                                        font.family: "JetBrainsMono Nerd Font"
                                        font.pixelSize: 11
                                        font.features: ({ "tnum": 1 })
                                        color: allItem.selected ? Theme.accent : window.mutedText
                                        renderType: Tokens.textRenderType
                                        textFormat: Text.PlainText
                                    }
                                }

                                MouseArea {
                                    id: allMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        window.activeCategory = "All Shortcuts";
                                        searchField.forceActiveFocus();
                                    }
                                }
                            }

                            // Grouped category links
                            Repeater {
                                model: window.categoryGroups

                                ColumnLayout {
                                    id: groupBlock
                                    required property var modelData
                                    Layout.fillWidth: true
                                    Layout.topMargin: 16
                                    spacing: 2

                                    PanelText {
                                        Layout.leftMargin: 20
                                        Layout.bottomMargin: 4
                                        text: groupBlock.modelData.label
                                        font.pixelSize: 11
                                        font.weight: Font.Medium
                                        color: window.mutedText
                                    }

                                    Repeater {
                                        model: groupBlock.modelData.items

                                        Rectangle {
                                            id: catRow
                                            required property string modelData
                                            Layout.fillWidth: true
                                            Layout.leftMargin: 8
                                            Layout.rightMargin: 8
                                            implicitHeight: 32
                                            radius: 8
                                            readonly property bool selected: window.activeCategory === modelData
                                            readonly property int itemCount: window.categoryCounts[modelData] || 0
                                            color: selected
                                                ? window.raisedSurface
                                                : (catMouse.containsMouse ? Theme.withAlpha(Theme.text, 0.05) : "transparent")
                                            border.width: selected ? 1 : 0
                                            border.color: selected ? Theme.withAlpha(Theme.text, 0.10) : "transparent"
                                            opacity: itemCount === 0 && window.scopeFilter !== "all" ? 0.50 : 1.0

                                            RowLayout {
                                                anchors.fill: parent
                                                anchors.leftMargin: 12
                                                anchors.rightMargin: 12
                                                spacing: 8

                                                PanelText {
                                                    Layout.fillWidth: true
                                                    text: catRow.modelData
                                                    font.pixelSize: 13
                                                    font.weight: catRow.selected ? Font.Medium : Font.Normal
                                                    color: catRow.selected ? Theme.text : Theme.subtext
                                                    elide: Text.ElideRight
                                                }

                                                Text {
                                                    text: String(catRow.itemCount)
                                                    font.family: "JetBrainsMono Nerd Font"
                                                    font.pixelSize: 11
                                                    font.features: ({ "tnum": 1 })
                                                    color: catRow.selected ? Theme.accent : window.mutedText
                                                    renderType: Tokens.textRenderType
                                                    textFormat: Text.PlainText
                                                }
                                            }

                                            MouseArea {
                                                id: catMouse
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: {
                                                    window.activeCategory = catRow.modelData;
                                                    searchField.forceActiveFocus();
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }

                    Rectangle {
                        anchors.right: parent.right
                        width: 1
                        height: parent.height
                        color: window.hairline
                    }
                }

                // Right Content Column
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 0

                    // Toolbar: Search input + Scope segmented filter (56px)
                    Item {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 56

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 20
                            anchors.rightMargin: 20
                            spacing: 12

                            // Search field (36px tall, radius 8)
                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 36
                                radius: 8
                                color: Theme.light ? "#ffffff" : Theme.surfaceSolid
                                border.width: 1
                                border.color: searchField.activeFocus
                                    ? Theme.withAlpha(Theme.accent, 0.72)
                                    : window.hairline

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 12
                                    anchors.rightMargin: 8
                                    spacing: 8

                                    Icon {
                                        icon: "search"
                                        size: 16
                                        color: searchField.activeFocus ? Theme.accent : window.mutedText
                                    }

                                    TextInput {
                                        id: searchField
                                        Layout.fillWidth: true
                                        text: window.searchQuery
                                        onTextChanged: window.searchQuery = text
                                        color: Theme.text
                                        font.family: Tokens.font
                                        font.pixelSize: 13
                                        verticalAlignment: Text.AlignVCenter
                                        selectByMouse: true
                                        selectionColor: Theme.withAlpha(Theme.accent, 0.35)
                                        selectedTextColor: Theme.text
                                        clip: true

                                        PanelText {
                                            anchors.fill: parent
                                            verticalAlignment: Text.AlignVCenter
                                            text: "Search shortcuts, keys, or apps"
                                            color: window.mutedText
                                            font.pixelSize: 13
                                            visible: !searchField.text
                                        }

                                        Keys.onEscapePressed: {
                                            if (text) text = "";
                                            else window.close();
                                        }
                                        Keys.onDownPressed: window.moveSelection(1)
                                        Keys.onUpPressed: window.moveSelection(-1)
                                        Keys.onReturnPressed: window.activateSelection()
                                        Keys.onEnterPressed: window.activateSelection()
                                    }

                                    // Inline shortcut hint when idle
                                    Row {
                                        visible: !searchField.text && !searchField.activeFocus
                                        spacing: 4
                                        Keycap { label: "Ctrl"; compact: true }
                                        Keycap { label: "F"; compact: true }
                                    }

                                    // Clear button when query is present
                                    Rectangle {
                                        visible: !!searchField.text
                                        implicitWidth: 24
                                        implicitHeight: 24
                                        radius: 4
                                        color: clearMouse.containsMouse ? Theme.withAlpha(Theme.text, 0.10) : "transparent"

                                        Accessible.role: Accessible.Button
                                        Accessible.name: "Clear search"

                                        Icon {
                                            anchors.centerIn: parent
                                            icon: "close"
                                            size: 14
                                            color: Theme.subtext
                                        }

                                        MouseArea {
                                            id: clearMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                searchField.text = "";
                                                searchField.forceActiveFocus();
                                            }
                                        }
                                    }
                                }
                            }

                            // Scope segmented control: All / Global / App (36px outer, 3px even inset)
                            Rectangle {
                                implicitHeight: 36
                                implicitWidth: scopeRow.implicitWidth + 6
                                radius: 8
                                color: Theme.light ? Theme.surfaceSolid : Theme.withAlpha(Theme.surfaceSolid, 0.65)
                                border.width: 1
                                border.color: window.hairline

                                Row {
                                    id: scopeRow
                                    anchors.centerIn: parent
                                    spacing: 2

                                    Repeater {
                                        model: [
                                            { id: "all", label: "All" },
                                            { id: "global", label: "Global" },
                                            { id: "app", label: "App" }
                                        ]

                                        Rectangle {
                                            id: segBtn
                                            required property var modelData
                                            readonly property bool active: window.scopeFilter === modelData.id
                                            implicitHeight: 30
                                            implicitWidth: segText.implicitWidth + 20
                                            radius: 6
                                            color: active
                                                ? window.raisedSurface
                                                : (segMouse.containsMouse ? Theme.withAlpha(Theme.text, 0.05) : "transparent")
                                            border.width: active ? 1 : 0
                                            border.color: active ? Theme.withAlpha(Theme.text, 0.10) : "transparent"

                                            PanelText {
                                                id: segText
                                                anchors.centerIn: parent
                                                text: segBtn.modelData.label
                                                font.pixelSize: 12
                                                font.weight: segBtn.active ? Font.Medium : Font.Normal
                                                color: segBtn.active ? Theme.text : Theme.subtext
                                            }

                                            MouseArea {
                                                id: segMouse
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: {
                                                    window.scopeFilter = segBtn.modelData.id;
                                                    searchField.forceActiveFocus();
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        Rectangle {
                            anchors.bottom: parent.bottom
                            width: parent.width
                            height: 1
                            color: window.softDivider
                        }
                    }

                    // Shortcut Ledger (flat grouped rows + right-aligned tactile keycaps)
                    Item {
                        Layout.fillWidth: true
                        Layout.fillHeight: true

                        ListView {
                            id: shortcutListView
                            anchors.fill: parent
                            anchors.bottomMargin: 4
                            clip: true
                            visible: !window.isLoading && !window.loadError && window.displayRows.length > 0
                            model: window.displayRows
                            spacing: 0
                            boundsBehavior: Flickable.StopAtBounds
                            cacheBuffer: 400

                            ScrollBar.vertical: ScrollBar {
                                id: vScroll
                                policy: ScrollBar.AsNeeded
                                width: 8
                                contentItem: Rectangle {
                                    implicitWidth: 4
                                    radius: 2
                                    color: vScroll.pressed
                                        ? Theme.withAlpha(Theme.text, 0.36)
                                        : (vScroll.hovered ? Theme.withAlpha(Theme.text, 0.26) : Theme.withAlpha(Theme.text, 0.16))
                                }
                                background: Item {}
                            }

                            delegate: Item {
                                id: delegateRoot
                                required property var modelData
                                required property int index
                                readonly property bool isHeader: !!modelData.isHeader
                                width: shortcutListView.width
                                height: isHeader ? (index === 0 ? 40 : 48) : 56

                                // Category section header row
                                Item {
                                    anchors.fill: parent
                                    visible: delegateRoot.isHeader

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: 20
                                        anchors.rightMargin: 20
                                        anchors.topMargin: delegateRoot.index === 0 ? 8 : 16
                                        spacing: 8

                                        PanelText {
                                            text: delegateRoot.modelData.title || ""
                                            font.pixelSize: 12
                                            font.weight: Font.DemiBold
                                            color: Theme.text
                                        }

                                        Text {
                                            text: String(delegateRoot.modelData.count || 0)
                                            font.family: "JetBrainsMono Nerd Font"
                                            font.pixelSize: 11
                                            font.features: ({ "tnum": 1 })
                                            color: window.mutedText
                                            renderType: Tokens.textRenderType
                                            textFormat: Text.PlainText
                                        }

                                        Item { Layout.fillWidth: true }

                                        Rectangle {
                                            visible: !!delegateRoot.modelData.showReset
                                            implicitWidth: headerResetTxt.implicitWidth + 12
                                            implicitHeight: 24
                                            radius: 4
                                            color: headerResetMouse.containsMouse ? Theme.withAlpha(Theme.text, 0.08) : "transparent"

                                            PanelText {
                                                id: headerResetTxt
                                                anchors.centerIn: parent
                                                text: "Reset filters"
                                                font.pixelSize: 12
                                                font.weight: Font.Medium
                                                color: Theme.accent
                                            }

                                            MouseArea {
                                                id: headerResetMouse
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: window.resetFilters()
                                            }
                                        }

                                        Text {
                                            visible: delegateRoot.index === 0 && window.matchingItems.length > 0 && window.activeCategory === "All Shortcuts"
                                            text: window.matchingItems.length + " matching"
                                            font.family: "JetBrainsMono Nerd Font"
                                            font.pixelSize: 11
                                            font.features: ({ "tnum": 1 })
                                            color: window.mutedText
                                            renderType: Tokens.textRenderType
                                            textFormat: Text.PlainText
                                        }
                                    }

                                    Rectangle {
                                        anchors.bottom: parent.bottom
                                        anchors.left: parent.left
                                        anchors.right: parent.right
                                        anchors.leftMargin: 20
                                        anchors.rightMargin: 20
                                        height: 1
                                        color: window.hairline
                                    }
                                }

                                // Flat shortcut ledger row
                                Item {
                                    id: itemRow
                                    anchors.fill: parent
                                    visible: !delegateRoot.isHeader

                                    readonly property var sc: delegateRoot.modelData.item || ({})
                                    readonly property int scIdx: delegateRoot.modelData.itemIndex ?? -1
                                    readonly property bool isSelected: scIdx === window.selectedItemIndex
                                    readonly property string chordStr: (sc.keys || []).join(" + ")
                                    readonly property bool justCopied: window.copiedChord !== "" && window.copiedChord === chordStr
                                    readonly property bool hovered: rowMouse.containsMouse

                                    // Quiet hover / keyboard selection highlight (no card box soup)
                                    Rectangle {
                                        anchors.fill: parent
                                        anchors.leftMargin: 12
                                        anchors.rightMargin: 12
                                        anchors.topMargin: 2
                                        anchors.bottomMargin: 2
                                        radius: 8
                                        color: itemRow.isSelected
                                            ? Theme.withAlpha(Theme.accent, Theme.light ? 0.12 : 0.11)
                                            : (itemRow.hovered ? Theme.withAlpha(Theme.text, 0.04) : "transparent")
                                        border.width: itemRow.isSelected ? 1 : 0
                                        border.color: itemRow.isSelected ? Theme.withAlpha(Theme.accent, 0.40) : "transparent"
                                    }

                                    MouseArea {
                                        id: rowMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            window.selectedItemIndex = itemRow.scIdx;
                                            window.copyChord(itemRow.sc.keys);
                                        }
                                    }

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: 20
                                        anchors.rightMargin: 20
                                        spacing: 16

                                        // Leading content: action name + muted source + description
                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            Layout.alignment: Qt.AlignVCenter
                                            spacing: 2

                                            RowLayout {
                                                Layout.fillWidth: true
                                                spacing: 8

                                                PanelText {
                                                    text: itemRow.sc.action || ""
                                                    font.pixelSize: 13
                                                    font.weight: Font.Medium
                                                    color: Theme.text
                                                    elide: Text.ElideRight
                                                }

                                                PanelText {
                                                    text: itemRow.sc.application || ""
                                                    font.pixelSize: 11
                                                    font.weight: Font.Normal
                                                    color: window.mutedText
                                                    visible: {
                                                        const app = (itemRow.sc.application || "").trim();
                                                        const act = (itemRow.sc.action || "").toLowerCase();
                                                        return app.length > 0 && !act.includes(app.toLowerCase());
                                                    }
                                                }

                                                Item { Layout.fillWidth: true }
                                            }

                                            PanelText {
                                                Layout.fillWidth: true
                                                text: itemRow.sc.description || ""
                                                font.pixelSize: 12
                                                color: Theme.subtext
                                                elide: Text.ElideRight
                                            }
                                        }

                                        // Trailing sculpted keycaps (never clipped by a fixed 230px wall)
                                        Row {
                                            spacing: 4
                                            Layout.alignment: Qt.AlignVCenter

                                            Repeater {
                                                model: itemRow.sc.keys || []

                                                Row {
                                                    required property string modelData
                                                    required property int index
                                                    spacing: 4

                                                    Keycap {
                                                        label: parent.modelData
                                                        active: itemRow.isSelected
                                                    }

                                                    PanelText {
                                                        visible: parent.index < (itemRow.sc.keys || []).length - 1
                                                        text: "+"
                                                        font.pixelSize: 11
                                                        color: window.mutedText
                                                        anchors.verticalCenter: parent.verticalCenter
                                                    }
                                                }
                                            }
                                        }

                                        // Quiet copy icon affordance
                                        Rectangle {
                                            implicitWidth: 28
                                            implicitHeight: 28
                                            radius: 6
                                            Layout.alignment: Qt.AlignVCenter
                                            color: itemRow.justCopied
                                                ? Theme.withAlpha(Theme.green, 0.16)
                                                : ((itemRow.hovered || itemRow.isSelected) ? Theme.withAlpha(Theme.text, 0.08) : "transparent")
                                            opacity: (itemRow.hovered || itemRow.isSelected || itemRow.justCopied) ? 1.0 : 0.45

                                            Accessible.role: Accessible.Button
                                            Accessible.name: "Copy " + itemRow.chordStr

                                            Icon {
                                                anchors.centerIn: parent
                                                icon: itemRow.justCopied ? "check" : "content_copy"
                                                size: 14
                                                color: itemRow.justCopied ? Theme.green : (itemRow.isSelected ? Theme.accent : Theme.subtext)
                                            }
                                        }
                                    }

                                    // Whisper horizontal divider between rows
                                    Rectangle {
                                        visible: !delegateRoot.modelData.isLastInGroup && !itemRow.isSelected && !itemRow.hovered
                                        anchors.bottom: parent.bottom
                                        anchors.left: parent.left
                                        anchors.right: parent.right
                                        anchors.leftMargin: 20
                                        anchors.rightMargin: 20
                                        height: 1
                                        color: window.softDivider
                                    }
                                }
                            }
                        }

                        // Loading state (R-27)
                        ColumnLayout {
                            anchors.centerIn: parent
                            visible: window.isLoading
                            spacing: 8

                            PanelText {
                                Layout.alignment: Qt.AlignHCenter
                                text: "Loading shortcuts"
                                font.pixelSize: 14
                                font.weight: Font.Medium
                                color: Theme.text
                            }
                            PanelText {
                                Layout.alignment: Qt.AlignHCenter
                                text: "Reading shortcut_registry.json"
                                font.pixelSize: 12
                                color: window.mutedText
                            }
                        }

                        // Error state (R-27)
                        ColumnLayout {
                            anchors.centerIn: parent
                            visible: !window.isLoading && !!window.loadError
                            spacing: 12

                            PanelText {
                                Layout.alignment: Qt.AlignHCenter
                                text: window.loadError
                                font.pixelSize: 14
                                font.weight: Font.Medium
                                color: Theme.red
                            }
                            PanelText {
                                Layout.alignment: Qt.AlignHCenter
                                text: "Run Sync to rebuild the shortcut registry from Niri and app sources"
                                font.pixelSize: 12
                                color: Theme.subtext
                            }
                            ActionButton {
                                Layout.alignment: Qt.AlignHCenter
                                text: "Sync shortcuts"
                                primary: true
                                onClicked: window.runSync()
                            }
                        }

                        // Empty state (R-27)
                        ColumnLayout {
                            anchors.centerIn: parent
                            visible: !window.isLoading && !window.loadError && window.displayRows.length === 0
                            spacing: 8

                            PanelText {
                                Layout.alignment: Qt.AlignHCenter
                                text: "No matching shortcuts"
                                font.pixelSize: 14
                                font.weight: Font.Medium
                                color: Theme.text
                            }
                            PanelText {
                                Layout.alignment: Qt.AlignHCenter
                                text: window.searchQuery.trim()
                                    ? "Nothing matches \"" + window.searchQuery.trim() + "\" in " + (window.activeCategory === "All Shortcuts" ? "this view" : window.activeCategory)
                                    : "No " + (window.scopeFilter === "all" ? "" : window.scopeFilter + " ") + "shortcuts in " + window.activeCategory
                                font.pixelSize: 12
                                color: Theme.subtext
                            }
                            Rectangle {
                                Layout.alignment: Qt.AlignHCenter
                                Layout.topMargin: 8
                                implicitHeight: 32
                                implicitWidth: emptyResetLbl.implicitWidth + 24
                                radius: 8
                                color: window.raisedSurface
                                border.width: 1
                                border.color: window.hairline

                                PanelText {
                                    id: emptyResetLbl
                                    anchors.centerIn: parent
                                    text: "Reset filters"
                                    font.pixelSize: 12
                                    font.weight: Font.Medium
                                    color: Theme.text
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: window.resetFilters()
                                }
                            }
                        }
                    }
                }
            }

            // -----------------------------------------------------------------
            // 3. FOOTER (40px, matching mini keycaps + honest sync status)
            // -----------------------------------------------------------------
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 40
                color: Theme.bgSolid

                Rectangle {
                    anchors.top: parent.top
                    width: parent.width
                    height: 1
                    color: window.hairline
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 20
                    anchors.rightMargin: 20
                    spacing: 20

                    Row {
                        spacing: 6
                        Keycap { label: "Up"; compact: true }
                        Keycap { label: "Down"; compact: true }
                        PanelText {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Navigate"
                            font.pixelSize: 11
                            color: window.mutedText
                        }
                    }

                    Row {
                        spacing: 6
                        Keycap { label: "Enter"; compact: true }
                        PanelText {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Copy chord"
                            font.pixelSize: 11
                            color: window.mutedText
                        }
                    }

                    Row {
                        spacing: 6
                        Keycap { label: "Esc"; compact: true }
                        PanelText {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Close"
                            font.pixelSize: 11
                            color: window.mutedText
                        }
                    }

                    Item { Layout.fillWidth: true }

                    // Live copy feedback or real sync timestamp
                    PanelText {
                        visible: !!window.copiedChord
                        text: "Copied " + window.copiedChord
                        font.pixelSize: 11
                        font.weight: Font.Medium
                        color: Theme.green
                    }

                    PanelText {
                        visible: !window.copiedChord && window.syncState === "error"
                        text: window.syncMessage || "Sync failed"
                        font.pixelSize: 11
                        color: Theme.red
                    }

                    Text {
                        visible: !window.copiedChord && window.syncState !== "error"
                        text: window.formatTimestamp(window.registryData.generatedAt)
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 11
                        font.features: ({ "tnum": 1 })
                        color: window.mutedText
                        renderType: Tokens.textRenderType
                        textFormat: Text.PlainText
                    }
                }
            }
        }
    }
}
