import QtQuick
import QtQuick.Controls.Basic

// Follows the installation until the restart.
Item {
    id: root
    property string card: "other"
    property bool showLog: false
    // How much of the whole time each step takes, about.
    readonly property var weights: ({ "shrink": [0, 0.01], "disk": [0.01, 0.02], "config": [0.02, 0.03], "download": [0.03, 0.88], "system": [0.88, 0.98], "finish": [0.98, 1], "done": [1, 1] })
    readonly property var part: weights[installer.step] ?? [0, 0]
    readonly property real value: installer.state === "done" ? 1 : part[0] + (part[1] - part[0]) * installer.progress / 100
    readonly property bool failed: installer.state === "failed"

    Column {
        id: top
        anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: root.showLog ? 24 : Math.max(24, (root.height - 560) / 2) }
        width: Math.min(700, root.width - 80)
        spacing: 16
        Behavior on anchors.topMargin { NumberAnimation { duration: Motion.normal; easing { type: Easing.BezierSpline; bezierCurve: Motion.standard } } }

        // The black hole breathes while it works.
        Image {
            anchors.horizontalCenter: parent.horizontalCenter
            width: root.showLog ? 90 : 170
            height: width
            source: "data/nihility.svg"
            sourceSize: Qt.size(340, 340)
            Behavior on width { NumberAnimation { duration: Motion.normal } }
            SequentialAnimation on scale {
                running: root.visible && installer.state === "running"
                loops: Animation.Infinite
                ScaleAnimator { from: 1; to: 1.07; duration: 2600; easing.type: Easing.InOutSine }
                ScaleAnimator { from: 1.07; to: 1; duration: 2600; easing.type: Easing.InOutSine }
            }
        }
        Text { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: Tr.t(root.failed ? "failedTitle" : installer.state === "done" ? "doneTitle" : "installing"); color: root.failed ? theme.colors.danger : theme.colors.text; font.pixelSize: 28; font.weight: Font.Bold; wrapMode: Text.WordWrap }
        Text { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: root.failed ? Tr.t("problem-" + installer.problem) : Tr.t(installer.state === "done" ? "doneText" : "installingText"); color: theme.colors.textMuted; font.pixelSize: 15; wrapMode: Text.WordWrap }

        Item { width: 1; height: 2 }
        GradientBar { width: parent.width; height: 12; card: root.card; value: root.value; opacity: root.failed ? 0.4 : 1 }
        Item {
            width: parent.width
            height: 20
            visible: installer.state === "running"
            Text { anchors.left: parent.left; text: installer.step ? Tr.t("step-" + installer.step) : ""; color: theme.colors.text; font.pixelSize: 14; font.weight: Font.DemiBold }
            Text { anchors.right: parent.right; text: Math.round(root.value * 100) + " %"; color: Brand.stops(root.card)[2]; font.pixelSize: 14; font.weight: Font.DemiBold }
        }
        Text { width: parent.width; visible: installer.state === "running" && !root.showLog; text: installer.lastLine; color: theme.colors.textMuted; font.pixelSize: 12; elide: Text.ElideMiddle; textFormat: Text.PlainText }
        Repeater {
            model: installer.warnings
            Notice { required property string modelData; width: top.width; text: Tr.t("warning-" + modelData) }
        }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            topPadding: 6
            spacing: 10
            PushButton { visible: installer.state === "done"; text: Tr.t("reboot"); onClicked: installer.demo ? installer.backToQuestions() : installer.reboot() }
            PushButton { visible: root.failed; text: Tr.t("toQuestions"); onClicked: { installer.backToQuestions(); installer.detect(); } }
            PushButton { kind: "soft"; text: Tr.t(root.showLog ? "hideDetails" : "details"); onClicked: root.showLog = !root.showLog }
        }
    }

    Rectangle {
        visible: root.showLog
        anchors { left: top.left; right: top.right; top: top.bottom; topMargin: 18; bottom: parent.bottom; bottomMargin: 24 }
        radius: 12
        color: theme.colors.sidebar
        ScrollView {
            anchors { fill: parent; margins: 12 }
            TextArea {
                id: log
                readOnly: true
                color: theme.colors.textMuted
                font.family: "monospace"
                font.pixelSize: 12
                wrapMode: Text.WrapAnywhere
                textFormat: TextEdit.PlainText
                background: null
                onVisibleChanged: if (visible) { text = installer.log(); cursorPosition = length; }
                Connections {
                    target: installer
                    enabled: log.visible
                    function onLineAdded(line) { log.append(line); }
                }
            }
        }
    }
}
