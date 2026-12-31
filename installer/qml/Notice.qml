import QtQuick

// A line that has to be seen.
Rectangle {
    id: root
    property string text
    property string icon: "warning"
    property color tone: theme.colors.warning
    default property alias action: side.data
    height: Math.max(48, words.implicitHeight + 26)
    radius: 12
    color: Qt.alpha(tone, 0.13)
    Icon { id: drawing; x: 16; anchors.verticalCenter: parent.verticalCenter; name: root.icon; color: root.tone }
    Text { id: words; anchors { left: drawing.right; leftMargin: 12; right: side.left; rightMargin: 12; verticalCenter: parent.verticalCenter } text: root.text; color: root.tone; font.pixelSize: 14; wrapMode: Text.WordWrap; textFormat: Text.PlainText }
    Row { id: side; anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter } }
}
