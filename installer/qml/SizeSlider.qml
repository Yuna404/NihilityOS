import QtQuick
import QtQuick.Shapes

// Two systems share a place: the edge between them can be dragged. Sizes are in bytes.
Item {
    id: root

    property string otherName
    property var otherStops
    property real total: 1
    property real keep: 0   // what the other system cannot give
    property real least: 0
    property real most: 0
    property real size: 0   // for NihilityOS
    signal moved(real size)

    readonly property real unit: 1073741824
    readonly property var ownStops: Brand.stops("other")
    readonly property real edge: width * (1 - size / total)
    function choose(value) { moved(Math.max(least, Math.min(Math.floor(most / unit) * unit, Math.round(value / unit) * unit))); }

    height: 150
    activeFocusOnTab: true
    Accessible.role: Accessible.Slider
    Accessible.name: "NihilityOS, " + Tr.size(size)
    Accessible.focusable: true
    Accessible.onIncreaseAction: choose(size + unit)
    Accessible.onDecreaseAction: choose(size - unit)
    // The edge follows the arrows: left gives more to NihilityOS.
    Keys.onLeftPressed: event => choose(size + (event.modifiers & Qt.ShiftModifier ? 10 : 1) * unit)
    Keys.onRightPressed: event => choose(size - (event.modifiers & Qt.ShiftModifier ? 10 : 1) * unit)

    // ---- Names ---- //
    component Name: Column {
        id: label
        property string name
        property real bytes
        property color tone
        property int side: Text.AlignLeft
        width: root.width / 2 - 10
        spacing: 1
        Text { width: parent.width; horizontalAlignment: label.side; text: label.name; color: label.tone; font.pixelSize: 14; font.weight: Font.DemiBold; elide: Text.ElideRight; textFormat: Text.PlainText }
        Text { width: parent.width; horizontalAlignment: label.side; text: Tr.size(label.bytes); color: theme.colors.text; font.pixelSize: 25; font.weight: Font.Bold }
    }
    Name { name: root.otherName; bytes: root.total - root.size; tone: root.otherStops[2] }
    Name { anchors.right: parent.right; name: "NihilityOS"; bytes: root.size; tone: root.ownStops[2]; side: Text.AlignRight }

    // ---- Bar ---- //
    Item {
        id: bar
        y: 62
        width: parent.width
        height: 56
        SplitBar {
            anchors.fill: parent
            gap: 4
            smooth: !drag.pressed
            total: root.total
            pieces: [{ size: root.total - root.size, stops: root.otherStops }, { size: root.size, stops: root.ownStops }]
        }
        // The files of the other system: the edge stops there.
        Shape {
            width: Math.max(0, parent.width * root.keep / root.total - 4)
            height: parent.height
            visible: root.keep > 0
            clip: true
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeColor: Qt.alpha("#ffffff", 0.22)
                strokeWidth: 2
                fillColor: "transparent"
                PathSvg { path: { let lines = ""; for (let x = -40; x < bar.width; x += 13) lines += `M${x} 50 L${x + 44} 6 `; return lines; } }
            }
        }
        // The handle.
        Rectangle {
            x: Math.max(0, Math.min(parent.width - width, root.edge - width / 2))
            y: -7
            width: 14
            height: parent.height + 14
            radius: 7
            color: "#ffffff"
            border.width: root.activeFocus ? 3 : 0
            border.color: theme.colors.accent
            scale: drag.pressed ? 1.12 : drag.containsMouse ? 1.05 : 1
            Behavior on scale { NumberAnimation { duration: Motion.quick; easing.type: Easing.OutCubic } }
            Behavior on x { enabled: !drag.pressed; NumberAnimation { duration: Motion.normal; easing { type: Easing.BezierSpline; bezierCurve: Motion.standard } } }
            Column { anchors.centerIn: parent; spacing: 4; Repeater { model: 3; Rectangle { width: 5; height: 2; radius: 1; color: "#5a6390" } } }
        }
        MouseArea {
            id: drag
            anchors { fill: parent; margins: -8 }
            hoverEnabled: true
            preventStealing: true
            cursorShape: Qt.SizeHorCursor
            function follow(x) { root.choose(root.total * (1 - (x - 8) / bar.width)); }
            onPressed: mouse => { root.forceActiveFocus(Qt.MouseFocusReason); follow(mouse.x); }
            onPositionChanged: mouse => { if (pressed) follow(mouse.x); }
        }
    }
    Text { y: 130; width: parent.width; visible: root.keep > 0; text: Tr.t("keepText").arg(root.otherName).arg(Tr.gb(root.keep)); color: theme.colors.textMuted; font.pixelSize: 13; elide: Text.ElideRight; textFormat: Text.PlainText }
}
