pragma Singleton
import QtQuick

// The durations and curves of the interface: slow, with a soft start and a long stop.
QtObject {
    readonly property int quick: 280
    readonly property int normal: 480
    readonly property int slow: 760
    readonly property var standard: [0.4, 0, 0.1, 1, 1, 1]
    readonly property var arrive: [0.22, 0.6, 0.12, 1, 1, 1]
}
