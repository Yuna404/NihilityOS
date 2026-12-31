import QtQuick
import QtQuick.Controls.Basic

// A card to choose one thing among others.
AbstractButton {
    id: root

    property string picture
    // A photo over the text.
    property url photo
    property string detail
    property string tag
    property bool active: false
    property color tone: theme.colors.accent

    readonly property real photoHeight: photo.toString() === "" ? 0 : Math.round(width * 9 / 16)

    implicitHeight: photoHeight + Math.max(64, inside.implicitHeight + 32)
    opacity: enabled ? 1 : 0.5
    Accessible.role: Accessible.RadioButton
    Accessible.name: text
    Accessible.checked: active
    HoverHandler { cursorShape: Qt.PointingHandCursor }
    background: Rectangle {
        radius: 14
        color: root.active ? Qt.tint(theme.colors.surface, Qt.alpha(root.tone, 0.14)) : root.hovered ? theme.colors.surfaceHover : theme.colors.surface
        border.width: root.active || root.visualFocus ? 2 : 1
        border.color: root.visualFocus ? theme.colors.text : root.active ? root.tone : theme.colors.border
        Behavior on color { ColorAnimation { duration: Motion.quick } }
        Behavior on border.color { ColorAnimation { duration: Motion.quick } }
        Ripple { control: root; radius: parent.radius }
    }
    contentItem: Item {
        Image {
            visible: root.photoHeight > 0
            x: 9
            y: 9
            width: root.width - 18
            height: root.photoHeight - 9
            source: root.photo
            sourceSize.width: 960
            fillMode: Image.PreserveAspectCrop
        }
        Icon {
            id: drawing
            visible: root.picture !== ""
            x: 18
            anchors.verticalCenter: inside.verticalCenter
            width: 26
            height: 26
            name: root.picture
            color: root.active ? root.tone : theme.colors.textMuted
        }
        Column {
            id: inside
            anchors { left: parent.left; leftMargin: root.picture !== "" ? 60 : 18; right: parent.right; rightMargin: 18; verticalCenter: parent.verticalCenter; verticalCenterOffset: root.photoHeight / 2 }
            spacing: 4
            Row {
                width: parent.width
                spacing: 10
                Text { width: Math.min(implicitWidth, parent.width - (label.visible ? label.width + 10 : 0)); text: root.text; color: theme.colors.text; font.pixelSize: 16; font.weight: Font.DemiBold; elide: Text.ElideRight; textFormat: Text.PlainText }
                Tag { id: label; visible: root.tag !== ""; text: root.tag; tone: root.tone; anchors.verticalCenter: parent.verticalCenter }
            }
            Text { width: parent.width; visible: text !== ""; text: root.detail; color: theme.colors.textMuted; font.pixelSize: 13; wrapMode: Text.WordWrap; textFormat: Text.PlainText }
        }
    }
}
