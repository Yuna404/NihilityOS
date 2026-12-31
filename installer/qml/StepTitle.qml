import QtQuick

// The number of a step in a circle, then its title.
Row {
    id: root
    property int number: 0
    property string text
    property color tone: theme.colors.second
    spacing: 12
    Rectangle {
        width: 28
        height: 28
        radius: 14
        color: Qt.alpha(root.tone, 0.2)
        Behavior on color { ColorAnimation { duration: Motion.normal } }
        Text { anchors.centerIn: parent; text: root.number; color: root.tone; font.pixelSize: 14; font.weight: Font.Bold }
    }
    Text { width: parent.width - 40; anchors.verticalCenter: parent.verticalCenter; text: root.text; color: theme.colors.text; font.pixelSize: 17; font.weight: Font.DemiBold; elide: Text.ElideRight; textFormat: Text.PlainText }
}
