import QtQuick
import QtQuick.Controls.Basic

// A system that NihilityOS can replace, with what tells it from the others.
AbstractButton {
    id: root
    property var system
    property var systems: []
    property var disk
    property bool active: false
    readonly property color tone: "#ffb86b"
    readonly property var dates: systems.map(one => one.since).filter(since => since > 0)
    readonly property bool compare: system.since > 0 && dates.length > 1

    text: Tr.system(system)
    enabled: !system.used
    opacity: enabled ? 1 : 0.5
    implicitHeight: 118
    scale: pressed ? 0.985 : 1
    Behavior on scale { NumberAnimation { duration: Motion.quick; easing.type: Easing.OutCubic } }
    Accessible.role: Accessible.RadioButton
    Accessible.name: text + ", " + Tr.size(system.size) + ", " + facts.text
    Accessible.checked: active
    HoverHandler { cursorShape: Qt.PointingHandCursor }
    background: Rectangle {
        radius: 18
        color: Qt.tint(theme.colors.surface, Qt.alpha(root.tone, root.active ? 0.2 : root.hovered ? 0.11 : 0.04))
        border.width: root.active || root.visualFocus ? 2 : 1
        border.color: root.visualFocus ? theme.colors.text : Qt.alpha(root.tone, root.active ? 1 : 0.3)
        Behavior on color { ColorAnimation { duration: Motion.normal } }
        Behavior on border.color { ColorAnimation { duration: Motion.normal } }
        Ripple { control: root; radius: parent.radius; tone: root.tone }
    }
    contentItem: Item {
        Text { id: name; x: 18; y: 14; width: Math.min(implicitWidth, parent.width - 260); text: root.text; color: theme.colors.text; font.pixelSize: 17; font.weight: Font.DemiBold; elide: Text.ElideRight; textFormat: Text.PlainText }
        Tag {
            anchors { left: name.right; leftMargin: 12; verticalCenter: name.verticalCenter }
            visible: root.system.used || root.compare && [Math.min(...root.dates), Math.max(...root.dates)].includes(root.system.since)
            text: Tr.t(root.system.used ? "inUse" : root.system.since === Math.max(...root.dates) ? "newest" : "oldest")
            tone: root.system.since === Math.max(...root.dates) ? "#7fe0b8" : theme.colors.second
        }
        Text { anchors { right: parent.right; rightMargin: 18; verticalCenter: name.verticalCenter } text: Tr.size(root.system.size); color: theme.colors.text; font.pixelSize: 22; font.weight: Font.Bold }
        Text { id: facts; x: 18; y: 44; width: parent.width - 36; text: [root.system.since > 0 ? Tr.t("since").arg(Tr.date(root.system.since)) : "", root.system.filled > 0 ? Tr.t("filled").arg(Tr.size(root.system.filled)) : "", root.system.path].filter(text => text).join("  ·  "); color: theme.colors.textMuted; font.pixelSize: 13; elide: Text.ElideRight; textFormat: Text.PlainText }
        // Where it is on the disk.
        SplitBar {
            x: 18; y: 78; width: parent.width - 36; height: 14
            total: root.disk?.size ?? 1
            pieces: (root.disk?.parts ?? []).map(part => ({ size: part.size, stops: [root.system.path, root.system.boot?.path].includes(part.path) ? ["#8a4b00", "#ff9d3c", "#ffd0a0"] : Brand.stops("files") }))
        }
    }
}
