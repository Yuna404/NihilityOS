import QtQuick

// A step of a page in its own box: a number, a title, then what it holds.
Rectangle {
    id: root
    property int number: 0
    property string title
    property color tone: theme.colors.second
    default property alias content: inside.data

    width: parent?.width ?? 0
    height: all.implicitHeight + 44
    radius: 24
    color: theme.colors.sidebar
    border.width: 1
    border.color: Qt.alpha(tone, 0.35)
    Behavior on height { NumberAnimation { duration: Motion.normal; easing { type: Easing.BezierSpline; bezierCurve: Motion.standard } } }
    Behavior on border.color { ColorAnimation { duration: Motion.normal } }
    clip: true

    Column {
        id: all
        x: 22
        y: 22
        width: parent.width - 44
        spacing: 18
        StepTitle { width: parent.width; number: root.number; text: root.title; tone: root.tone }
        Column { id: inside; width: parent.width; spacing: 16 }
    }
}
