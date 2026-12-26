import QtQuick
import qs.theme

// Sculpted tactile keycap used in shortcut rows and footer navigation hints.
Rectangle {
    id: root

    property string label: ""
    property bool compact: false
    property bool active: false

    readonly property string displayLabel: {
        const raw = (label || "").trim();
        if (!raw) return "";
        if (raw.length === 1) return raw.toUpperCase();
        const map = {
            "super": "Super",
            "ctrl": "Ctrl",
            "control": "Ctrl",
            "alt": "Alt",
            "shift": "Shift",
            "esc": "Esc",
            "escape": "Esc",
            "enter": "Enter",
            "return": "Enter",
            "space": "Space",
            "tab": "Tab",
            "backspace": "Bksp",
            "delete": "Del",
            "pgdn": "PgDn",
            "pgup": "PgUp",
            "home": "Home",
            "end": "End",
            "left": "←",
            "right": "→",
            "up": "↑",
            "down": "↓"
        };
        const lower = raw.toLowerCase();
        if (map[lower] !== undefined) return map[lower];
        return raw;
    }

    readonly property int skirtHeight: compact ? 1 : 2
    readonly property int padX: compact ? 5 : 8
    readonly property int capHeight: compact ? 20 : 26

    implicitHeight: capHeight
    implicitWidth: Math.max(capHeight, keyText.implicitWidth + padX * 2)
    width: implicitWidth
    height: implicitHeight
    radius: compact ? 4 : 6

    // Lower skirt edge gives quiet physical depth without shadows or glow.
    color: Theme.light
        ? (active ? Theme.withAlpha(Theme.accent, 0.28) : Theme.withAlpha(Theme.text, 0.14))
        : (active ? Theme.withAlpha(Theme.accent, 0.34) : "#0a0a0c")
    border.width: 1
    border.color: active
        ? Theme.withAlpha(Theme.accent, 0.55)
        : Theme.withAlpha(Theme.text, Theme.light ? 0.14 : 0.10)

    Rectangle {
        id: capFace
        anchors.fill: parent
        anchors.bottomMargin: root.skirtHeight
        radius: Math.max(3, root.radius - 1)
        color: Theme.light
            ? (root.active ? Theme.withAlpha(Theme.accent, 0.10) : "#ffffff")
            : (root.active ? Qt.lighter(Theme.surfaceSolid, 1.38) : Qt.lighter(Theme.surfaceSolid, 1.24))

        // Subtle top bevel sheen matching real sculpted keycaps.
        Rectangle {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: 3
            anchors.rightMargin: 3
            height: 1
            color: Theme.withAlpha("#ffffff", Theme.light ? 0.90 : (root.active ? 0.18 : 0.09))
        }

        Text {
            id: keyText
            anchors.centerIn: parent
            text: root.displayLabel
            font.family: "JetBrainsMono Nerd Font"
            font.pixelSize: root.compact ? 10 : 11
            font.weight: Font.Medium
            color: root.active && !Theme.light ? Theme.text : Theme.text
            renderType: Tokens.textRenderType
            textFormat: Text.PlainText
        }
    }

    Behavior on border.color {
        enabled: !Tokens.reducedMotion
        ColorAnimation { duration: 120 }
    }
}
