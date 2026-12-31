import QtQuick

// A word in a small rounded box.
Rectangle {
    id: root
    property alias text: word.text
    property color tone: theme.colors.second
    property bool solid: false // over a drawing
    width: word.implicitWidth + 16
    height: 21
    radius: 10.5
    color: solid ? tone : Qt.alpha(tone, 0.16)
    Text { id: word; anchors.centerIn: parent; color: root.solid ? "#0b0f20" : Qt.lighter(root.tone, 1.25); font.pixelSize: 11; font.weight: Font.DemiBold; textFormat: Text.PlainText }
}
