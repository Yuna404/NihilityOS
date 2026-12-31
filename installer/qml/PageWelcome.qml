import QtQuick

Questions {
    id: root
    title: Tr.t("welcomeTitle")
    text: Tr.t("welcomeText")

    Section { text: Tr.t("chooseLanguage") }
    Row {
        width: parent.width
        spacing: 14
        Repeater {
            model: [["fr", "Français"], ["en", "English"]]
            Choice {
                required property var modelData
                width: (parent.width - 14) / 2
                picture: "chat"
                text: modelData[1]
                active: root.answers?.language === modelData[0]
                onClicked: {
                    const window = root.answers;
                    window.language = modelData[0];
                    window.formats = modelData[0] === "fr" ? "fr_FR.UTF-8" : "en_US.UTF-8";
                    window.timeZone = modelData[0] === "fr" ? "Europe/Paris" : "Europe/London";
                    window.keyboardVariant = "";
                    window.keyboard = modelData[0] === "fr" ? "fr" : "us";
                }
            }
        }
    }
    Item { width: 1; height: 4 }
    Notice {
        width: parent.width
        icon: installer.online ? "check" : "warning"
        tone: installer.online ? "#7fd6a4" : theme.colors.warning
        text: Tr.t(installer.online ? "online" : "offline")
        PushButton { visible: !installer.online; kind: "soft"; text: Tr.t("tryAgain"); onClicked: installer.checkNetwork() }
    }
    Notice {
        width: parent.width
        visible: !installer.detecting && installer.facts.uefi === false
        tone: theme.colors.danger
        text: Tr.t("noUefi")
    }
    Timer { interval: 5000; repeat: true; running: !installer.online; onTriggered: installer.checkNetwork() }
}
