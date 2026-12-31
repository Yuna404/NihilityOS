import QtQuick
import QtQuick.Controls.Basic

// A button that opens a list with a search.
Column {
    id: root

    property string label
    property string value       // what is chosen, as text
    property var options: []   // [{ id, name, detail }]
    signal picked(string id)

    spacing: 7

    Text { text: root.label; color: theme.colors.text; font.pixelSize: 14; font.weight: Font.DemiBold }
    AbstractButton {
        id: button
        width: root.width
        height: 44
        Accessible.name: root.label + ": " + root.value
        onClicked: popup.open()
        HoverHandler { cursorShape: Qt.PointingHandCursor }
        background: Rectangle {
            radius: 12
            color: button.hovered ? theme.colors.surfaceHover : theme.colors.surface
            border.width: button.visualFocus || popup.visible ? 2 : 1
            border.color: button.visualFocus || popup.visible ? theme.colors.accent : theme.colors.border
            Ripple { control: button; radius: parent.radius }
        }
        contentItem: Item {
            Text { anchors { left: parent.left; leftMargin: 16; right: arrow.left; rightMargin: 10; verticalCenter: parent.verticalCenter } text: root.value; color: theme.colors.text; font.pixelSize: 15; elide: Text.ElideRight; textFormat: Text.PlainText }
            Icon { id: arrow; anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter } width: 14; height: 14; name: "back"; rotation: 270; color: theme.colors.textMuted }
        }

        Popup {
            id: popup
            readonly property var found: {
                const words = search.text.trim().toLowerCase().split(/\s+/);
                return visible ? root.options.filter(option => words.every(word => (option.name + " " + option.id + " " + (option.detail ?? "")).toLowerCase().includes(word))) : [];
            }
            function choose(option) {
                root.picked(option.id);
                close();
            }
            y: button.height + 6
            width: button.width
            height: 320
            padding: 8
            focus: true
            onOpened: { search.clear(); search.forceActiveFocus(); list.currentIndex = 0; }
            enter: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Motion.quick } }
            exit: Transition { NumberAnimation { property: "opacity"; to: 0; duration: Motion.quick } }
            background: Rectangle { radius: 14; color: theme.colors.surface; border.width: 1; border.color: theme.colors.border }
            contentItem: Item {
                TextField {
                    id: search
                    width: parent.width
                    height: 38
                    leftPadding: 14
                    placeholderText: Tr.t("search")
                    placeholderTextColor: theme.colors.textMuted
                    color: theme.colors.text
                    font.pixelSize: 14
                    background: Rectangle { radius: 10; color: theme.colors.sidebar }
                    Keys.onDownPressed: list.incrementCurrentIndex()
                    Keys.onUpPressed: list.decrementCurrentIndex()
                    onAccepted: if (popup.found[list.currentIndex]) popup.choose(popup.found[list.currentIndex])
                    onTextChanged: list.currentIndex = 0
                }
                ListView {
                    id: list
                    anchors { top: search.bottom; topMargin: 6; left: parent.left; right: parent.right; bottom: parent.bottom }
                    clip: true
                    model: popup.found
                    boundsBehavior: Flickable.StopAtBounds
                    ScrollBar.vertical: ScrollBar { }
                    delegate: AbstractButton {
                        id: row
                        required property var modelData
                        required property int index
                        width: list.width
                        height: 38
                        onClicked: popup.choose(modelData)
                        HoverHandler { cursorShape: Qt.PointingHandCursor }
                        background: Rectangle { radius: 9; color: row.hovered || row.index === list.currentIndex ? theme.colors.surfaceAlt : "transparent" }
                        contentItem: Item {
                            Text { id: nameText; x: 12; width: Math.min(implicitWidth, parent.width - 24); anchors.verticalCenter: parent.verticalCenter; text: row.modelData.name; color: theme.colors.text; font.pixelSize: 14; elide: Text.ElideRight; textFormat: Text.PlainText }
                            Text { anchors { left: nameText.right; leftMargin: 10; right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter } text: row.modelData.detail ?? ""; color: theme.colors.textMuted; font.pixelSize: 12; elide: Text.ElideRight; textFormat: Text.PlainText }
                        }
                    }
                }
                Text { anchors.centerIn: list; visible: popup.found.length === 0; text: Tr.t("nothing"); color: theme.colors.textMuted; font.pixelSize: 14 }
            }
        }
    }
}
