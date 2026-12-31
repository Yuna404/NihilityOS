import QtQuick
import QtQuick.Shapes

// The wave that starts under the pointer when a button is pressed.
Shape {
    id: root

    required property var control
    property real radius: 0
    property color tone: theme.colors.text
    property real reach: 0
    property real strength: 0
    property point origin

    anchors.fill: parent
    visible: strength > 0
    preferredRendererType: Shape.CurveRenderer

    Connections {
        target: root.control
        function onPressed() {
            const keyboard = root.control.visualFocus;
            root.origin = keyboard ? Qt.point(root.width / 2, root.height / 2) : Qt.point(root.control.pressX, root.control.pressY);
            fade.stop();
            root.strength = 0.12;
            grow.restart();
        }
        function onReleased() { fade.restart(); }
        function onCanceled() { fade.restart(); }
    }

    NumberAnimation {
        id: grow
        target: root
        property: "reach"
        from: 8
        to: Math.hypot(root.width, root.height) * 1.15
        duration: Motion.slow
        easing { type: Easing.BezierSpline; bezierCurve: Motion.standard }
    }
    SequentialAnimation {
        id: fade
        PauseAnimation { duration: 120 }
        NumberAnimation { target: root; property: "strength"; to: 0; duration: Motion.slow; easing.type: Easing.OutQuad }
    }

    // The gradient draws the circle, so the wave keeps the round corners of the button.
    ShapePath {
        strokeWidth: -1
        fillGradient: RadialGradient {
            centerX: root.origin.x
            centerY: root.origin.y
            focalX: centerX
            focalY: centerY
            centerRadius: Math.max(1, root.reach)
            GradientStop { position: 0; color: Qt.alpha(root.tone, root.strength) }
            GradientStop { position: 0.92; color: Qt.alpha(root.tone, root.strength) }
            GradientStop { position: 1; color: Qt.alpha(root.tone, 0) }
        }
        PathRectangle { width: root.width; height: root.height; radius: Math.min(root.radius, root.height / 2) }
    }
}
