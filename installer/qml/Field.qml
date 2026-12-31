import QtQuick
import QtQuick.Controls.Basic

// A line to fill, with its name above and a hint or a problem below.
Column {
    id: root

    property string label
    property string hint
    property string problem
    property bool secret: false
    property alias text: input.text
    property alias input: input
    signal accepted

    spacing: 7

    Text { text: root.label; color: theme.colors.text; font.pixelSize: 14; font.weight: Font.DemiBold }
    TextField {
        id: input
        property bool shown: false
        width: root.width
        height: 44
        leftPadding: 16
        rightPadding: root.secret ? 48 : 16
        color: theme.colors.text
        selectionColor: theme.colors.accent
        selectedTextColor: theme.colors.onAccent
        font.pixelSize: 15
        echoMode: root.secret && !shown ? TextInput.Password : TextInput.Normal
        inputMethodHints: Qt.ImhNoAutoUppercase | Qt.ImhNoPredictiveText
        Accessible.name: root.label
        onAccepted: root.accepted()
        background: Rectangle {
            radius: 12
            color: theme.colors.surface
            border.width: input.activeFocus ? 2 : 1
            border.color: root.problem !== "" ? theme.colors.danger : input.activeFocus ? theme.colors.accent : theme.colors.border
            Behavior on border.color { ColorAnimation { duration: Motion.quick } }
        }
        AbstractButton {
            visible: root.secret
            anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
            width: 34
            height: 34
            Accessible.name: Tr.t("show")
            onClicked: input.shown = !input.shown
            HoverHandler { cursorShape: Qt.PointingHandCursor }
            contentItem: Icon { name: "eye"; color: input.shown ? theme.colors.accent : theme.colors.textMuted }
        }
    }
    Text { width: root.width; height: 17; text: root.problem !== "" ? root.problem : root.hint; color: root.problem !== "" ? theme.colors.danger : theme.colors.textMuted; font.pixelSize: 12; elide: Text.ElideRight }
}
