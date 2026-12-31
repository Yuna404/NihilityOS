import QtQuick
import QtQuick.Controls.Basic

// A choice in its own color: a drawing in a box, a name, a sentence.
AbstractButton {
    id: root
    property string picture
    property string detail
    property bool active: false
    property color tone: theme.colors.accent

    implicitHeight: 150
    opacity: enabled ? 1 : 0.5
    scale: pressed ? 0.975 : 1
    Behavior on scale { NumberAnimation { duration: Motion.quick; easing { type: Easing.BezierSpline; bezierCurve: Motion.standard } } }
    Accessible.role: Accessible.RadioButton
    Accessible.name: text
    Accessible.checked: active
    HoverHandler { cursorShape: Qt.PointingHandCursor }
    background: Rectangle {
        radius: 18
        color: Qt.tint(theme.colors.surface, Qt.alpha(root.tone, root.active ? 0.24 : root.hovered ? 0.13 : 0.06))
        border.width: root.active || root.visualFocus ? 2 : 1
        border.color: root.visualFocus ? theme.colors.text : Qt.alpha(root.tone, root.active ? 1 : 0.3)
        Behavior on color { ColorAnimation { duration: Motion.normal } }
        Behavior on border.color { ColorAnimation { duration: Motion.normal } }
        Ripple { control: root; radius: parent.radius; tone: root.tone }
    }
    contentItem: Item {
        Rectangle {
            id: square
            x: 16
            y: 16
            width: 38
            height: 38
            radius: 12
            color: root.active ? root.tone : Qt.alpha(root.tone, 0.18)
            Behavior on color { ColorAnimation { duration: Motion.normal } }
            Icon { anchors.centerIn: parent; name: root.picture; color: root.active ? "#0b0f20" : root.tone }
        }
        Text { id: name; anchors { left: square.right; leftMargin: 12; right: parent.right; rightMargin: 12; verticalCenter: square.verticalCenter } text: root.text; color: theme.colors.text; font.pixelSize: 15; font.weight: Font.DemiBold; wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight }
        Text { anchors { left: parent.left; right: parent.right; top: square.bottom; margins: 16; topMargin: 12 } text: root.detail; color: theme.colors.textMuted; font.pixelSize: 13; wrapMode: Text.WordWrap; textFormat: Text.PlainText }
    }
}
