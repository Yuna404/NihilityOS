import QtQuick
import QtQuick.Shapes

// The drawings of the interface, on a 24x24 grid. They are part of the program: no file, no network.
Item {
    id: root

    property string name
    property color color: theme.colors.text
    property real stroke: 1.8
    property bool filled: false
    readonly property var paths: ({
        "home": "M3 11 L12 3.5 L21 11 M5.500 9.500 V20 H18.500 V9.500 M10 20 V14 H14 V20",
        "grid": "M4 4 H10 V10 H4 Z M14 4 H20 V10 H14 Z M4 14 H10 V20 H4 Z M14 14 H20 V20 H14 Z",
        "flake": "M12 2.500 V21.500 M3.770 7.250 L20.230 16.750 M20.230 7.250 L3.770 16.750 M9.500 4.500 L12 7 L14.500 4.500 M9.500 19.500 L12 17 L14.500 19.500 M17.250 6.090 L16.330 9.500 L19.750 10.420 M6.750 17.910 L7.670 14.500 L4.250 13.580 M6.750 6.090 L7.670 9.500 L4.250 10.420 M17.250 17.910 L16.330 14.500 L19.750 13.580",
        "computer": "M3 4 H21 V16 H3 Z M9 20 H15 M12 16 V20",
        "check": "M12 3 A9 9 0 1 0 12 21 A9 9 0 1 0 12 3 M8 12.300 L11 15 L16 9.500",
        "search": "M11 4 A7 7 0 1 0 11 18 A7 7 0 1 0 11 4 M16 16 L20.500 20.500",
        "back": "M15 5 L8 12 L15 19",
        "close": "M6 6 L18 18 M18 6 L6 18",
        "browser": "M12 3 A9 9 0 1 0 12 21 A9 9 0 1 0 12 3 M3 12 H21 M12 3 C6.500 8 6.500 16 12 21 M12 3 C17.500 8 17.500 16 12 21",
        "game": "M8 7 H16 C20 7 21.500 12 21.500 15.500 C21.500 18.500 18.500 19 17 16.500 L16 15 H8 L7 16.500 C5.500 19 2.500 18.500 2.500 15.500 C2.500 12 4 7 8 7 M8 9.500 V12.500 M6.500 11 H9.500 M15 11.900 H15.100 M17 10.100 H17.100",
        "chat": "M4 5 H20 V16 H11 L7 20 V16 H4 Z M8 9 H16 M8 12 H13",
        "mail": "M3 6 H21 V18 H3 Z M3 7 L12 13.500 L21 7",
        "terminal": "M3 5 H21 V19 H3 Z M7 9 L10 12 L7 15 M12.500 15 H17",
        "music": "M9 17.500 V5.500 L19 3.500 V15.500 M9 17.500 A2.500 2.500 0 1 1 4 17.500 A2.500 2.500 0 1 1 9 17.500 M19 15.500 A2.500 2.500 0 1 1 14 15.500 A2.500 2.500 0 1 1 19 15.500",
        "video": "M3 5 H21 V19 H3 Z M10 9 L15 12 L10 15 Z",
        "image": "M3 5 H21 V19 H3 Z M3 16 L8.500 11 L13 15 L16 12.500 L21 17 M15.500 9 H15.600",
        "code": "M8 7 L3 12 L8 17 M16 7 L21 12 L16 17 M13.500 5 L10.500 19",
        "document": "M6 3 H14 L19 8 V21 H6 Z M14 3 V8 H19 M9 13 H16 M9 17 H14",
        "book": "M12 6 C9.500 4.500 6 4.500 3 5.500 V19 C6 18 9.500 18 12 19.500 C14.500 18 18 18 21 19 V5.500 C18 4.500 14.500 4.500 12 6 Z M12 6 V19.500",
        "font": "M5 19 L12 4 L19 19 M7.800 13 H16.200",
        "gear": "M10.13 5.25 L10.41 2.74 L13.59 2.74 L13.87 5.25 L15.45 5.91 L17.43 4.32 L19.68 6.57 L18.09 8.55 L18.75 10.13 L21.26 10.41 L21.26 13.59 L18.75 13.87 L18.09 15.45 L19.68 17.43 L17.43 19.68 L15.45 18.09 L13.87 18.75 L13.59 21.26 L10.41 21.26 L10.13 18.75 L8.55 18.09 L6.57 19.68 L4.32 17.43 L5.91 15.45 L5.25 13.87 L2.74 13.59 L2.74 10.41 L5.25 10.13 L5.91 8.55 L4.32 6.57 L6.57 4.32 L8.55 5.91 Z M12 9 A3 3 0 1 0 12 15 A3 3 0 1 0 12 9",
        "settings": "M4 7 H13 M17 7 H20 M4 17 H7 M11 17 H20 M15 5 V9 M9 15 V19",
        "pin": "M8.500 3 H15.500 M9.500 3 L9 9.500 L5.500 13 V15 H18.500 V13 L15 9.500 L14.500 3 M12 15 V21.500",
        "backup": "M3.500 12 A8.500 8.500 0 1 0 6.200 5.800 L3.500 8.300 M3.500 3.800 V8.300 H8 M12 7.500 V12 L15 14",
        "folder": "M3 6 V19 H21 V8 H12 L10 5.500 H3 Z",
        "person": "M12 4 A4 4 0 1 0 12 12 A4 4 0 1 0 12 4 M4 20.500 C5 16 8 14.500 12 14.500 C16 14.500 19 16 20 20.500",
        "laptop": "M5 5 H19 V15 H5 Z M2.500 19 H21.500",
        "tower": "M7 3 H17 V21 H7 Z M10 6.500 H14 M10 9.500 H14 M12 16.500 H12.100",
        "disk": "M4 5 H20 V19 H4 Z M4 14 H20 M16.500 16.500 H16.600",
        "eye": "M2.500 12 C6 6 18 6 21.500 12 C18 18 6 18 2.500 12 Z M12 9.500 A2.500 2.500 0 1 0 12 14.500 A2.500 2.500 0 1 0 12 9.500",
        "warning": "M12 4 L21.500 20 H2.500 Z M12 10 V14.500 M12 17.300 H12.100",
        "package": "M12 3 L20.500 7.500 V16.500 L12 21 L3.500 16.500 V7.500 Z M3.500 7.500 L12 12 L20.500 7.500 M12 12 V21"
    })

    implicitWidth: 20
    implicitHeight: 20

    Shape {
        width: 24
        height: 24
        anchors.centerIn: parent
        scale: Math.min(root.width, root.height) / 24
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeColor: root.color
            strokeWidth: root.stroke
            fillColor: root.filled ? root.color : "transparent"
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin
            PathSvg { path: root.paths[root.name] ?? root.paths["package"] }
        }
    }
}
