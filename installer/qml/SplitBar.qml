import QtQuick

// What a disk holds, as a bar: one piece for each { size, stops }. What is left at the end stays empty.
Item {
    id: root
    property var pieces: []
    property real total: pieces.reduce((sum, piece) => sum + piece.size, 0)
    property bool smooth: true
    property real gap: 3
    // Tiny partitions stay visible, the largest one gives them the room.
    readonly property var widths: {
        const list = pieces.map(piece => total > 0 ? Math.max(6, piece.size / total * (width + gap) - gap) : 0);
        const over = list.reduce((sum, one) => sum + one + gap, 0) - gap - width;
        if (over > 0)
            list[list.indexOf(Math.max(...list))] -= over;
        return list;
    }

    height: 10
    Rectangle { anchors.fill: parent; radius: Math.min(14, height / 2); color: Qt.alpha("#000000", 0.28) }
    Row {
        height: parent.height
        spacing: root.gap
        Repeater {
            model: root.pieces.length
            Rectangle {
                required property int index
                readonly property var stops: root.pieces[index]?.stops ?? Brand.stops("other")
                width: root.widths[index] ?? 0
                height: root.height
                radius: Math.min(14, height / 2, width / 2)
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0; color: Qt.darker(stops[1], 1.25) }
                    GradientStop { position: 1; color: stops[1] }
                }
                Behavior on width { enabled: root.smooth; NumberAnimation { duration: Motion.normal; easing { type: Easing.BezierSpline; bezierCurve: Motion.standard } } }
            }
        }
    }
}
