import QtQuick
import QtQuick.Controls.Basic

// A large card with a drawing. It fills slowly with its gradient when it is chosen.
AbstractButton {
    id: root

    property var stops: Brand.stops("other") // dark, middle, light
    property string art
    property real artHeight: 96
    property bool active: false
    property string tag
    default property alias below: inside.data

    implicitHeight: artHeight + inside.implicitHeight + 56
    opacity: enabled ? 1 : 0.5
    scale: pressed ? 0.975 : 1
    Behavior on scale { NumberAnimation { duration: Motion.quick; easing { type: Easing.BezierSpline; bezierCurve: Motion.standard } } }
    Accessible.role: Accessible.RadioButton
    Accessible.name: text
    Accessible.checked: active
    HoverHandler { cursorShape: Qt.PointingHandCursor }
    background: Rectangle {
        radius: 22
        color: theme.colors.surface
        border.width: 1
        border.color: theme.colors.border
        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            opacity: root.active ? 1 : root.hovered ? 0.36 : 0.16
            Behavior on opacity { NumberAnimation { duration: Motion.slow; easing { type: Easing.BezierSpline; bezierCurve: Motion.standard } } }
            gradient: Gradient {
                GradientStop { position: 0; color: Qt.darker(root.stops[1], 1.35) }
                GradientStop { position: 1; color: Qt.darker(root.stops[0], 1.25) }
            }
        }
        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            color: "transparent"
            border.width: root.visualFocus ? 3 : 2
            border.color: root.visualFocus ? theme.colors.text : root.stops[2]
            opacity: root.active || root.visualFocus ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Motion.normal } }
        }
        Ripple { control: root; radius: parent.radius }
    }
    contentItem: Item {
        Art {
            anchors { left: parent.left; right: parent.right; top: parent.top; topMargin: 20; leftMargin: 14; rightMargin: 14 }
            height: root.artHeight
            kind: root.art
            active: root.active
            tone: root.active ? "#ffffff" : root.stops[2]
            opacity: root.active ? 0.95 : root.hovered ? 0.85 : 0.6
            Behavior on opacity { NumberAnimation { duration: Motion.normal } }
            Behavior on tone { ColorAnimation { duration: Motion.normal } }
        }
        Tag { visible: root.tag !== ""; anchors { right: parent.right; top: parent.top; margins: 12 } text: root.tag; solid: true; tone: root.stops[2] }
        Column {
            id: inside
            anchors { left: parent.left; right: parent.right; top: parent.top; topMargin: root.artHeight + 34; leftMargin: 18; rightMargin: 18 }
            spacing: 5
        }
    }
}
