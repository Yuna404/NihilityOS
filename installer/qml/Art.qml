import QtQuick
import QtQuick.Shapes

// The big line drawings of the cards, on a 200x110 grid: graphics cards, disks and desktops.
Item {
    id: root

    property string kind
    property color tone: theme.colors.text
    property bool active: false // the fans and the platter do one slow turn when it becomes true

    implicitWidth: 200
    implicitHeight: 110

    // ---- Pieces ---- //
    function box(x, y, w, h, r) {
        return `M${x + r} ${y} H${x + w - r} Q${x + w} ${y} ${x + w} ${y + r} V${y + h - r} Q${x + w} ${y + h} ${x + w - r} ${y + h} H${x + r} Q${x} ${y + h} ${x} ${y + h - r} V${y + r} Q${x} ${y} ${x + r} ${y} Z `;
    }
    function ring(x, y, r) { return `M${x + r} ${y} A${r} ${r} 0 1 1 ${x - r} ${y} A${r} ${r} 0 1 1 ${x + r} ${y} Z `; }
    function blades(r, count, bend) {
        let path = ring(0, 0, r) + ring(0, 0, r * 0.26);
        for (let i = 0; i < count; i++) {
            const at = (angle, far) => (Math.cos(angle) * far).toFixed(2) + " " + (Math.sin(angle) * far).toFixed(2);
            const start = i * 2 * Math.PI / count;
            path += `M${at(start, r * 0.26)} Q${at(start + bend * 0.25, r * 0.65)} ${at(start + bend, r * 0.92)} `;
        }
        return path;
    }
    // The metal plate with the screens on the left, and the golden teeth below.
    readonly property string slot: "M10 8 V102 M10 14 H20 M10 92 H20 M4 24 H10 M4 40 H10 M4 56 H10 " + [0, 1, 2, 3, 4, 5, 6, 7].map(i => `M${48 + i * 9} 92 V99 `).join("") + "M42 92 V101 H118 V92 "

    readonly property var drawings: ({
        // Two fans, and the crossed frame between them.
        "nvidia": { lines: slot + box(20, 16, 172, 76, 10) + "M84 16 L128 92 M128 16 L84 92 M20 26 H79 M133 26 H192 M20 82 H79 M133 82 H192 ", fans: [[52, 54, 27], [160, 54, 27]], blades: 9, bend: 0.6 },
        // Three fans in a straight frame.
        "amd": { lines: slot + box(20, 18, 172, 74, 4) + "M20 26 H192 M20 84 H192 M150 18 V11 H178 V18 ", fans: [[49, 55, 24], [106, 55, 24], [163, 55, 24]], blades: 11, bend: 0.75 },
        // Two wide fans in a round, plain body.
        "intel": { lines: slot + box(20, 14, 172, 78, 22) + "M106 24 V82 ", fans: [[62, 53, 32], [150, 53, 32]], blades: 7, bend: 1 },
        // Only a chip.
        "other": { lines: box(62, 17, 76, 76, 8) + box(80, 35, 40, 40, 4) + [0, 1, 2, 3, 4].map(i => `M${76 + i * 12} 17 V6 M${76 + i * 12} 93 V104 M62 ${31 + i * 12} H51 M138 ${31 + i * 12} H149 `).join("") + "M88 43 H96 M88 50 H112 ", fans: [], blades: 0, bend: 0 },

        "nvme": { lines: "M14 34 H182 Q190 34 190 42 V48 A7 7 0 0 0 190 62 V68 Q190 76 182 76 H14 V62 H20 V54 H14 Z " + [0, 1, 2, 3, 4].map(i => (i === 2 ? "" : `M8 ${38 + i * 8} H14 `)).join("") + box(34, 41, 28, 28, 3) + box(72, 41, 42, 28, 3) + box(124, 41, 42, 28, 3) + "M40 48 H52 M78 48 H98 M130 48 H150 ", fans: [], blades: 0, bend: 0 },
        "ssd": { lines: box(34, 8, 132, 92, 9) + box(46, 20, 108, 48, 4) + "M56 32 H104 M56 42 H88 M56 52 H96 M126 30 H144 V56 H126 Z M58 100 V90 H98 V100 M104 100 V90 H134 V100 M42 16 H42.100 M158 16 H158.100 M42 92 H42.100 M158 92 H158.100 ", fans: [], blades: 0, bend: 0 },
        "hdd": { lines: box(28, 5, 144, 100, 9) + "M152 90 L112 62 M146 95 L112 62 " + ring(150, 90, 9) + "M36 13 H36.100 M164 13 H164.100 M36 97 H36.100 ", fans: [[84, 54, 42]], blades: 0, bend: 0 },

        "ready": { lines: box(16, 6, 168, 84, 8) + "M80 104 H120 M100 90 V104 M24 14 H60 M92 14 H108 M150 14 H176 " + box(26, 23, 62, 58, 5) + box(96, 23, 78, 26, 5) + box(96, 55, 34, 26, 5) + box(140, 55, 34, 26, 5) + "M34 33 H60 M34 42 H78 M34 51 H70 M34 60 H74 M104 41 L114 32 L124 38 L138 29 L166 41 " + ring(113, 68, 7) + "M148 63 H166 M148 70 H160 ", fans: [], blades: 0, bend: 0 },
        "plain": { lines: box(16, 6, 168, 84, 8) + "M80 104 H120 M100 90 V104 M24 14 H176 " + box(26, 23, 70, 58, 5) + box(104, 23, 70, 58, 5) + "M34 33 H60 M112 33 H138 ", fans: [], blades: 0, bend: 0 },
        "bare": { lines: box(16, 6, 168, 84, 8) + "M80 104 H120 M100 90 V104 " + box(30, 20, 74, 52, 5) + "M40 34 L49 41 L40 48 M55 50 H72 M144 32 V60 M130 46 H158 ", fans: [], blades: 0, bend: 0 }
    })
    readonly property var drawing: drawings[kind] ?? drawings["other"]

    // ---- Drawing ---- //
    // Every line is drawn twice: a wide soft one, then a thin one.
    component Lines: Shape {
        id: lines
        property string path
        preferredRendererType: Shape.CurveRenderer
        ShapePath { strokeColor: Qt.alpha(root.tone, 0.16); strokeWidth: 6; fillColor: Qt.alpha(root.tone, 0.05); capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin; PathSvg { path: lines.path } }
        ShapePath { strokeColor: root.tone; strokeWidth: 1.6; fillColor: "transparent"; capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin; PathSvg { path: lines.path } }
    }
    Item {
        width: 200
        height: 110
        anchors.centerIn: parent
        scale: Math.min(root.width / 200, root.height / 110)
        Lines { width: 200; height: 110; path: root.drawing.lines }
        Repeater {
            model: root.drawing.fans
            Item {
                required property var modelData
                x: modelData[0]
                y: modelData[1]
                rotation: root.active ? 360 : 0
                Behavior on rotation { NumberAnimation { duration: 2600; easing.type: Easing.OutCubic } }
                transformOrigin: Item.TopLeft
                Lines { path: root.drawing.blades ? root.blades(modelData[2], root.drawing.blades, root.drawing.bend) : root.ring(0, 0, 42) + root.ring(0, 0, 11) + "M-30 0 A30 30 0 0 1 0 -30 M22 6 A23 23 0 0 1 6 22 " }
            }
        }
    }
}
