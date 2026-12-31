// "Bonne nuit": the black hole, what is left to download, then a minute to change your mind.
import QtQuick
import QtQuick.Window

Window {
    id: root

    // ---- From scripts/good-night.sh ---- //
    readonly property var given: Qt.application.arguments.slice(-2)
    property var now: ({ state: "nothing", why: "", name: "", got: 0, all: 0, count: 0 })
    property bool sleepAfter: false

    // The mouse did not move for a while: everything gets darker and slower.
    property bool calm: false
    property int left: 60
    readonly property bool ending: now.state === "over"

    visible: true
    width: Screen.width
    height: Screen.height
    visibility: Window.FullScreen
    color: "black"
    title: tr("Bonne nuit", "Good night")

    function tr(french, english) { return Qt.locale().name.startsWith("fr") ? french : english }
    function size(bytes) {
        const number = bytes >= 1e9 ? (bytes / 1e9).toFixed(1) + tr(" Go", " GB") : Math.ceil(bytes / 1e6) + tr(" Mo", " MB")
        return Qt.locale().name.startsWith("fr") ? number.replace(".", ",") : number
    }
    function wake() { calm = false; rest.restart() }
    function stay() { Qt.exit(0) }

    function headline() {
        if (ending) return left
        if (now.state === "last") return tr("C'est fini", "All done")
        if (now.why === "system") return tr("Mise à jour en cours", "Updating")
        if (now.why === "games") return tr("Téléchargement en cours", "Downloading")
        if (now.why === "playing") return tr("Un jeu est ouvert", "A game is open")
        if (now.state === "nothing") return tr("Rien à attendre", "Nothing to wait for")
        return now.all > 0 ? Math.floor(100 * now.got / now.all) + tr(" %", "%") : tr("Préparation", "Preparing")
    }
    function details() {
        if (ending) return (now.why === "stuck" ? tr("Le téléchargement n'avance plus, il reprendra au prochain démarrage.\n", "The download is stuck, it will go on at the next start.\n") : "")
            + (sleepAfter ? tr("Mise en veille. Une touche pour rester allumé.", "Going to sleep. Press any key to stay on.")
                          : tr("Le PC s'éteint. Une touche pour rester allumé.", "Turning off. Press any key to stay on."))
        if (now.state === "last") return tr("Je vérifie que plus rien ne bouge.", "Making sure that nothing moves any more.")
        if (now.why === "playing") return tr("J'attends que tu le fermes.", "Waiting until you close it.")
        if (now.why === "system") return tr("Je ne coupe jamais au milieu d'une installation.", "I never cut in the middle of an installation.")
        if (now.why === "games") return tr("Heroic n'a pas fini.", "Heroic is not done.")
        if (now.state === "nothing") return tr("Lance un téléchargement dans Steam, je m'occupe du reste.", "Start a download in Steam, I do the rest.")
        const more = now.count > 1 ? tr(" et ", " and ") + (now.count - 1) + (now.count > 2 ? tr(" autres", " others") : tr(" autre", " other")) : ""
        const rest = now.all > now.got ? tr("  ·  reste ", "  ·  ") + size(now.all - now.got) + tr("", " left") : ""
        return now.name + more + rest
    }

    // ---- Reading ---- //
    Timer {
        interval: 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            const file = new XMLHttpRequest()
            file.onreadystatechange = () => {
                if (file.readyState !== XMLHttpRequest.DONE || !file.responseText) return
                try { root.now = JSON.parse(file.responseText) } catch (error) { }
            }
            file.open("GET", "file://" + root.given[1])
            file.send()
        }
    }

    // ---- The End ---- //
    onEndingChanged: { left = 60; if (ending) wake() }
    Timer {
        interval: 1000
        repeat: true
        running: root.ending
        onTriggered: if (--root.left <= 0) Qt.exit(root.sleepAfter ? 11 : 10)
    }

    Timer { id: rest; interval: 60000; running: true; onTriggered: root.calm = !root.ending }

    // ---- Keys And Mouse ---- //
    Item {
        focus: true
        Keys.onPressed: event => {
            if (root.ending || event.key === Qt.Key_Escape) root.stay()
            else if ([Qt.Key_Left, Qt.Key_Right, Qt.Key_Tab, Qt.Key_Space].includes(event.key)) root.sleepAfter = !root.sleepAfter
            root.wake()
        }
    }
    MouseArea {
        property point last: Qt.point(-1, -1)
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: root.calm ? Qt.BlankCursor : Qt.ArrowCursor
        onPositionChanged: mouse => {
            // The first position is only where the mouse already was.
            if (last.x >= 0 && Math.abs(mouse.x - last.x) + Math.abs(mouse.y - last.y) > 8) root.wake()
            last = Qt.point(mouse.x, mouse.y)
        }
        onClicked: root.ending ? root.stay() : root.wake()
    }

    // ---- Picture ---- //
    // It moves a little all the time, so nothing stays printed on an OLED screen.
    Item {
        id: scene
        property int frame: 0
        property real angle: 0
        width: parent.width
        height: parent.height
        x: Math.cos(angle) * 24
        y: Math.sin(angle * 0.7) * 18
        opacity: root.calm ? 0.35 : 1
        Behavior on opacity { NumberAnimation { duration: 1500 } }

        Timer {
            interval: root.calm ? 200 : 60
            running: true
            repeat: true
            onTriggered: { scene.frame = (scene.frame + 1) % 60; scene.angle += interval / 40000 }
        }

        Item {
            id: hole
            width: Math.min(root.width * 0.62, root.height * 0.95)
            height: width * 0.6
            anchors.horizontalCenter: parent.horizontalCenter
            y: root.height * 0.42 - height / 2
            Repeater {
                model: 60
                Image {
                    required property int index
                    anchors.fill: parent
                    source: "file://" + root.given[0] + "/" + index + ".png"
                    visible: index === scene.frame
                }
            }
        }

        Column {
            anchors.horizontalCenter: parent.horizontalCenter
            y: root.height * 0.70
            spacing: root.height * 0.014

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.headline()
                color: "#f3ecff"
                font { pixelSize: root.height * 0.058; weight: Font.Light }
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                width: root.width * 0.8
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap
                text: root.details()
                color: "#b9aecb"
                font.pixelSize: root.height * 0.021
            }
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                visible: root.now.state === "working" && root.now.why === "" && root.now.all > 0
                width: root.width * 0.28
                height: 4
                radius: 2
                color: "#2a2433"
                Rectangle {
                    height: parent.height
                    radius: 2
                    width: parent.width * Math.min(1, root.now.got / Math.max(1, root.now.all))
                    color: "#c9a8ff"
                    Behavior on width { NumberAnimation { duration: 800 } }
                }
            }
        }
    }

    // ---- What To Do At The End ---- //
    Column {
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: root.height * 0.05 }
        spacing: root.height * 0.014
        visible: opacity > 0
        opacity: root.calm || root.ending ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: 600 } }

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 12
            Repeater {
                model: [root.tr("Éteindre à la fin", "Turn off at the end"), root.tr("Mettre en veille à la fin", "Sleep at the end")]
                Rectangle {
                    id: choice
                    required property int index
                    required property string modelData
                    readonly property bool chosen: root.sleepAfter === (index === 1)
                    Accessible.role: Accessible.RadioButton
                    Accessible.name: modelData
                    Accessible.checked: chosen
                    width: label.implicitWidth + 40
                    height: label.implicitHeight + 20
                    radius: height / 2
                    color: chosen ? "#33c9a8ff" : "transparent"
                    border { width: 1; color: chosen ? "#c9a8ff" : "#4a4158" }
                    Text {
                        id: label
                        anchors.centerIn: parent
                        text: choice.modelData
                        color: choice.chosen ? "#f3ecff" : "#b9aecb"
                        font.pixelSize: root.height * 0.018
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: { root.sleepAfter = choice.index === 1; root.wake() }
                    }
                }
            }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.tr("Enregistre ton travail avant de partir.  Échap : rester allumé", "Save your work before you leave.  Escape: stay on")
            color: "#857a96"
            font.pixelSize: root.height * 0.016
        }
    }
}
