import QtQuick

// The bar in the colors of the graphics card.
Rectangle {
    id: root
    property string card: "other"
    property real value: 0
    readonly property var stops: Brand.stops(card)

    height: 8
    radius: height / 2
    color: theme.colors.surfaceAlt
    clip: true

    Rectangle {
        width: root.width * Math.max(0, Math.min(1, root.value))
        height: parent.height
        radius: root.radius
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: root.stops[0]; Behavior on color { ColorAnimation { duration: Motion.slow } } }
            GradientStop { position: 0.55; color: root.stops[1]; Behavior on color { ColorAnimation { duration: Motion.slow } } }
            GradientStop { position: 1; color: root.stops[2]; Behavior on color { ColorAnimation { duration: Motion.slow } } }
        }
        Behavior on width { NumberAnimation { duration: Motion.slow; easing { type: Easing.BezierSpline; bezierCurve: Motion.arrive } } }
    }
}
