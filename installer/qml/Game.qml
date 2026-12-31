import QtQuick
import QtQuick.Controls.Basic

// A game for the wait: a comet turns around the black hole. Space or a click changes its orbit.
// It takes the stars, a rock ends the turn. The installation goes on behind, nothing here touches it.
Item {
    id: root
    property var stops: Brand.stops("other")
    property int score: 0
    property int best: 0
    property string turn: "ready" // ready, playing, lost
    readonly property bool playing: turn === "playing"
    readonly property var orbits: [height * 0.24, height * 0.39]

    readonly property real middle: height * 0.44 // the hint is below
    property real angle: -Math.PI / 2
    property int lane: 1
    property real reach: 1          // where the comet is between the two orbits, it slides
    property real speed: 1.5        // radians in a second
    property real last: 0           // angle of the farthest object

    height: 380
    focus: visible
    Keys.onSpacePressed: event => { if (!event.isAutoRepeat) press(); }
    onVisibleChanged: if (visible) forceActiveFocus(); else if (playing) turn = "ready"

    function radius(where) { return orbits[0] + (orbits[1] - orbits[0]) * where; }
    function place(item) {
        // A quarter to half a turn after the one before: always time to change orbit.
        last += 0.75 + Math.random() * 0.7;
        item.angle = last;
        item.lane = Math.random() < 0.5 ? 0 : 1;
        item.rock = Math.random() < Math.min(0.6, 0.35 + score / 100);
        item.here = true;
    }
    function press() {
        if (playing) {
            lane = 1 - lane;
            return;
        }
        score = 0;
        speed = 1.5;
        last = angle + 1.2;
        for (let i = 0; i < objects.count; ++i)
            place(objects.itemAt(i));
        turn = "playing";
    }

    FrameAnimation {
        running: root.visible && root.playing
        onTriggered: {
            const time = Math.min(frameTime, 0.05);
            root.angle += root.speed * time;
            root.speed = Math.min(3.2, root.speed + 0.012 * time);
            root.reach += (root.lane - root.reach) * Math.min(1, time * 14);
            for (let i = 0; i < objects.count; ++i) {
                const one = objects.itemAt(i), gap = one.angle - root.angle;
                if (one.here && Math.abs(gap) < 0.13 && Math.abs(one.lane - root.reach) < 0.45) {
                    if (one.rock) {
                        root.best = Math.max(root.best, root.score);
                        root.turn = "lost";
                        return;
                    }
                    one.here = false;
                    root.score += 1;
                }
                if (gap < -0.5)
                    root.place(one);
            }
        }
    }

    TapHandler { onPressedChanged: if (pressed) { root.forceActiveFocus(); root.press(); } }
    Accessible.name: Tr.t("play")

    Repeater {
        model: 2
        Rectangle {
            required property int index
            x: (root.width - width) / 2
            y: root.middle - height / 2
            width: root.orbits[index] * 2
            height: width
            radius: width / 2
            color: "transparent"
            border.width: root.lane === index ? 2 : 1
            border.color: Qt.alpha(root.stops[root.lane === index ? 2 : 1], root.lane === index ? 0.55 : 0.25)
        }
    }
    Image {
        x: (root.width - width) / 2
        y: root.middle - height / 2
        width: root.height * 0.34
        height: width
        source: "data/nihility.svg"
        sourceSize: Qt.size(280, 280)
    }
    Repeater {
        id: objects
        model: 5
        Item {
            id: one
            property real angle: 0
            property int lane: 0
            property bool rock: false
            property bool here: false
            x: root.width / 2 + Math.cos(angle) * root.orbits[lane]
            y: root.middle + Math.sin(angle) * root.orbits[lane]
            // They appear when the comet is less than a turn away: two turns would draw on each other.
            visible: here && root.turn !== "ready" && angle - root.angle < 5.5
            Rectangle { visible: one.rock; x: -11; y: -11; width: 22; height: 22; radius: 7; rotation: 25; color: "#59618f"; border.width: 2; border.color: theme.colors.danger }
            Text { visible: !one.rock; anchors.centerIn: parent; text: "★"; color: theme.colors.warning; font.pixelSize: 24 }
        }
    }
    // The comet, with its tail behind it.
    Repeater {
        model: 9
        Rectangle {
            required property int index
            readonly property real behind: root.angle - (8 - index) * 0.055
            width: 5 + index * 1.6
            height: width
            radius: width / 2
            x: root.width / 2 + Math.cos(behind) * root.radius(root.reach) - width / 2
            y: root.middle + Math.sin(behind) * root.radius(root.reach) - height / 2
            color: index === 8 ? "#ffffff" : root.stops[2]
            opacity: index === 8 ? 1 : 0.08 + index * 0.08
        }
    }

    Column {
        x: 0
        y: 0
        spacing: 2
        Text { text: root.score + " ★"; color: theme.colors.text; font.pixelSize: 26; font.weight: Font.Bold }
        Text { visible: root.best > 0; text: Tr.t("best").arg(root.best); color: theme.colors.textMuted; font.pixelSize: 13 }
    }
    Rectangle {
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom }
        visible: !root.playing
        width: hint.implicitWidth + 36
        height: 38
        radius: 19
        color: theme.colors.surfaceAlt
        Text { id: hint; anchors.centerIn: parent; text: Tr.t(root.turn === "lost" ? "gameLost" : "gameHint"); color: theme.colors.text; font.pixelSize: 14; font.weight: Font.DemiBold }
    }
}
