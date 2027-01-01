import QtQuick
import QtQuick.Controls.Basic

// Follows the installation until the restart.
Item {
    id: root
    property string card: "other"
    property bool showLog: false
    property bool game: false
    readonly property bool playing: game && !showLog && installer.state === "running"
    signal again // goes on with what was cut
    signal over // back to the questions
    // How much of the whole time each step takes, about.
    readonly property var weights: ({ "shrink": [0, 0.01], "disk": [0.01, 0.02], "config": [0.02, 0.03], "prepare": [0.03, 0.06], "download": [0.06, 0.88], "system": [0.88, 0.98], "finish": [0.98, 1], "done": [1, 1] })
    readonly property var part: weights[installer.step] ?? [0, 0]
    readonly property real value: installer.state === "done" ? 1 : part[0] + (part[1] - part[0]) * installer.progress / 100
    readonly property bool failed: installer.state === "failed"
    readonly property bool canGoOn: failed && installer.unfinished !== ""

    // How long it still takes, from the speed so far. Said once there is enough to tell.
    property real began: 0
    property int minutes: 0
    property string code: "" // the picture of the code for a phone
    function guess() {
        const spent = (Date.now() - began) / 60000;
        minutes = installer.step === "download" && !installer.waiting && installer.progress >= 6 && spent > 0.5 ? Math.max(2, Math.ceil(spent * (100 - installer.progress) / installer.progress) + 2) : 0;
    }
    Connections {
        target: installer
        function onStateChanged() { root.code = ""; }
        function onStepChanged() {
            // A wait for the network does not count.
            if (installer.step !== "download" || installer.progress === 0)
                root.began = Date.now();
            root.guess();
        }
    }
    Timer { interval: 10000; repeat: true; running: installer.state === "running"; onTriggered: root.guess() }

    Column {
        id: top
        anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: root.showLog ? 24 : root.playing ? 24 : Math.max(24, (root.height - 560) / 2) }
        width: Math.min(700, root.width - 80)
        spacing: 16
        Behavior on anchors.topMargin { NumberAnimation { duration: Motion.normal; easing { type: Easing.BezierSpline; bezierCurve: Motion.standard } } }

        // The black hole breathes while it works. In the game, it is in the middle of the orbits.
        Game { width: parent.width; height: Math.min(400, root.height - 300); visible: root.playing; stops: Brand.stops(root.card) }
        Image {
            visible: !root.playing
            anchors.horizontalCenter: parent.horizontalCenter
            width: root.showLog ? 90 : 170
            height: root.code ? 0 : width // its room goes to the code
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
        Text { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: root.failed ? Tr.t("problem-" + installer.problem) + (root.canGoOn ? "\n" + Tr.t("nothingLost") : "") : installer.state === "done" ? Tr.t("doneText") : Tr.t("installingText") + (installer.downloadSize > 100000000 ? " " + Tr.t("installingSize").arg(Tr.tenths(installer.downloadSize)) : ""); color: theme.colors.textMuted; font.pixelSize: 15; wrapMode: Text.WordWrap }

        // A phone reads it and opens a message that is already written.
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: root.failed && root.code !== "" && !root.showLog
            spacing: 22
            Rectangle {
                width: 270
                height: 270
                radius: 18
                color: "#ffffff"
                Image { anchors { fill: parent; margins: 8 } source: root.code; sourceSize: Qt.size(508, 508); smooth: false; Accessible.name: Tr.t("phoneCode") }
            }
            Text { anchors.verticalCenter: parent.verticalCenter; width: 300; text: Tr.t("phoneText"); color: theme.colors.text; font.pixelSize: 15; lineHeight: 1.2; wrapMode: Text.WordWrap }
        }
        Item { width: 1; height: 2 }
        GradientBar { width: parent.width; height: 12; card: root.card; value: root.value; opacity: root.failed ? 0.4 : 1 }
        Item {
            width: parent.width
            height: 20
            visible: installer.state === "running"
            Text { anchors.left: parent.left; text: installer.step ? Tr.t("step-" + installer.step) : ""; color: theme.colors.text; font.pixelSize: 14; font.weight: Font.DemiBold }
            Text { anchors.right: parent.right; text: (root.minutes > 0 ? Tr.t("minutesLeft").arg(root.minutes) + "  ·  " : "") + Math.round(root.value * 100) + " %"; color: Brand.stops(root.card)[2]; font.pixelSize: 14; font.weight: Font.DemiBold }
        }
        Text { width: parent.width; visible: installer.state === "running" && !root.showLog; text: installer.lastLine; color: theme.colors.textMuted; font.pixelSize: 12; elide: Text.ElideMiddle; textFormat: Text.PlainText }
        Notice { width: parent.width; visible: installer.state === "running" && installer.waiting; text: Tr.t("waitingNetwork") }
        // What the computer said, for who can help.
        Text { width: parent.width; visible: root.failed && !root.showLog && root.code === "" && installer.cause !== ""; horizontalAlignment: Text.AlignHCenter; text: installer.cause; color: theme.colors.textMuted; font.family: "monospace"; font.pixelSize: 12; wrapMode: Text.WrapAnywhere; maximumLineCount: 4; elide: Text.ElideRight; textFormat: Text.PlainText }
        Repeater {
            model: installer.warnings
            Notice { required property string modelData; width: top.width; text: Tr.t("warning-" + modelData) }
        }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            topPadding: 6
            spacing: 10
            PushButton { visible: installer.state === "done"; text: Tr.t("reboot"); onClicked: installer.demo ? installer.backToQuestions() : installer.reboot() }
            PushButton { visible: root.canGoOn; text: Tr.t("carryOn"); onClicked: root.again() }
            PushButton {
                visible: root.failed
                kind: root.canGoOn ? "soft" : "primary"
                text: Tr.t(root.canGoOn ? "startOver" : "toQuestions")
                onClicked: { const id = installer.unfinished; installer.backToQuestions(); root.over(); if (id !== "") installer.forget(id); else installer.detect(); }
            }
            PushButton { visible: root.failed; kind: "soft"; text: Tr.t(root.code ? "hideCode" : "phoneCode"); onClicked: root.code = root.code ? "" : installer.phoneCode() }
            PushButton { id: copy; property bool copied: false; visible: root.failed; kind: "soft"; text: Tr.t(copied ? "copied" : "copyReport"); onClicked: { installer.copyReport(); copied = true; } onVisibleChanged: copied = false }
            PushButton { visible: installer.state === "running"; kind: "soft"; text: Tr.t(root.game ? "stopPlaying" : "play"); onClicked: { root.game = !root.game; root.showLog = false; } }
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
