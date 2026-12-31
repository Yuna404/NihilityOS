import QtQuick
import QtQuick.Controls.Basic

CheckBox {
    id: box
    padding: 0
    implicitHeight: Math.max(24, contentItem.implicitHeight)
    font.pixelSize: 15
    HoverHandler { cursorShape: Qt.PointingHandCursor }
    indicator: Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: 24
        height: 24
        radius: 7
        color: box.checked ? theme.colors.accent : theme.colors.surface
        border.width: box.checked && !box.visualFocus ? 0 : 1
        border.color: box.visualFocus ? theme.colors.text : theme.colors.border
        Text { visible: box.checked; anchors.centerIn: parent; text: "✓"; color: theme.colors.onAccent; font.pixelSize: 16; font.weight: Font.Bold }
    }
    contentItem: Text { leftPadding: 36; height: 24; text: box.text; font: box.font; color: theme.colors.text; verticalAlignment: Text.AlignVCenter; wrapMode: Text.WordWrap }
}
