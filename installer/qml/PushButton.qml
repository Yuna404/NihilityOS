import QtQuick
import QtQuick.Controls.Basic

Button {
    id: root

    property string kind: "primary" // primary, soft, danger
    readonly property color ink: kind === "primary" ? theme.colors.onAccent
                               : kind === "danger" ? theme.colors.danger : theme.colors.text

    leftPadding: 18
    rightPadding: 18
    implicitHeight: 38
    opacity: enabled ? 1 : 0.45
    Behavior on opacity { NumberAnimation { duration: Motion.quick } }
    font.pixelSize: 14
    font.weight: Font.DemiBold
    HoverHandler { cursorShape: Qt.PointingHandCursor }

    contentItem: Text {
        text: root.text
        font: root.font
        color: root.ink
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
    }
    background: Rectangle {
        radius: height / 2
        color: root.kind === "primary" ? (root.hovered ? theme.colors.accentHover : theme.colors.accent)
             : root.kind === "danger" ? theme.colors.dangerSoft
             : (root.hovered ? theme.colors.surfaceHover : theme.colors.surfaceAlt)
        border.width: root.visualFocus ? 2 : 0
        border.color: theme.colors.text
        Behavior on color { ColorAnimation { duration: Motion.quick } }
        Ripple { control: root; radius: parent.radius; tone: root.ink }
    }
}
