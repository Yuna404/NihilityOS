import QtQuick
import QtQuick.Controls.Basic

// A page of questions: its title, a sentence, then what it asks.
Flickable {
    id: root
    property var answers: null
    property string title
    property string text
    default property alias content: inside.data

    component Arrive: SequentialAnimation {
        property int wait: 0
        PropertyAction { property: "opacity"; value: 0 }
        PauseAnimation { duration: wait }
        ParallelAnimation {
            NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Motion.slow; easing.type: Easing.InOutQuad }
            NumberAnimation { property: "scale"; from: 0.97; to: 1; duration: Motion.slow; easing { type: Easing.BezierSpline; bezierCurve: Motion.arrive } }
        }
    }

    contentHeight: column.implicitHeight + 70
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    ScrollBar.vertical: ScrollBar { }

    Column {
        id: column
        x: 40
        y: 36
        width: Math.min(820, root.width - 80)
        spacing: 26
        Column {
            width: parent.width
            spacing: 8
            Text { width: parent.width; text: root.title; color: theme.colors.text; font.pixelSize: 28; font.weight: Font.Bold; wrapMode: Text.WordWrap }
            Text { width: parent.width; text: root.text; color: theme.colors.textMuted; font.pixelSize: 15; wrapMode: Text.WordWrap }
        }
        // Each part arrives after the one above it, also when it opens later.
        Column {
            id: inside
            width: parent.width
            spacing: 14
            visible: root.answers !== null
            populate: Transition { id: first; Arrive { wait: 90 + Math.min(first.ViewTransition.index, 8) * 70 } }
            add: Transition { Arrive { } }
            move: Transition {
                NumberAnimation { property: "y"; duration: Motion.slow; easing { type: Easing.BezierSpline; bezierCurve: Motion.standard } }
                NumberAnimation { property: "opacity"; to: 1; duration: Motion.normal }
            }
        }
    }
}
