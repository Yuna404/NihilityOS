import QtQuick

// A page that arrives: it fades in while it slides to its place.
// The animators run in the thread that draws, so a page that loads does not stop them.
ParallelAnimation {
    id: root

    required property Item page
    property real dx: 0
    property real dy: 0

    OpacityAnimator { target: root.page; from: 0; to: 1; duration: Motion.normal; easing.type: Easing.InOutQuad }
    XAnimator { target: root.page; from: root.dx; to: 0; duration: Motion.slow; easing { type: Easing.BezierSpline; bezierCurve: Motion.arrive } }
    YAnimator { target: root.page; from: root.dy; to: 0; duration: Motion.slow; easing { type: Easing.BezierSpline; bezierCurve: Motion.arrive } }
}
