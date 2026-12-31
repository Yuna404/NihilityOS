import QtQuick

Questions {
    id: root
    title: Tr.t("welcomeTitle")
    text: Tr.t("welcomeText")

    // ---- An Installation That Was Cut ---- //
    readonly property var unfinished: installer.facts.unfinished ?? null
    Rectangle {
        width: parent.width
        height: again.implicitHeight + 44
        visible: root.unfinished !== null
        radius: 24
        color: theme.colors.sidebar
        border.width: 1
        border.color: Qt.alpha("#7fe0b8", 0.5)
        Column {
            id: again
            x: 22
            y: 22
            width: parent.width - 44
            spacing: 14
            Row {
                spacing: 12
                Icon { width: 24; height: 24; name: "backup"; color: "#7fe0b8" }
                Text { text: Tr.t("unfinishedTitle"); color: theme.colors.text; font.pixelSize: 17; font.weight: Font.DemiBold }
            }
            Text { width: parent.width; text: Tr.t("unfinishedText").arg(root.unfinished?.username ?? "").arg(Tr.t(root.unfinished?.preset ?? "complete")); color: theme.colors.textMuted; font.pixelSize: 14; wrapMode: Text.WordWrap; textFormat: Text.PlainText }
            Row {
                width: parent.width
                spacing: 20
                Field { id: secret; width: (parent.width - 20) / 2; label: Tr.t("password"); hint: Tr.t("unfinishedPassword"); secret: true; onAccepted: secret2.input.forceActiveFocus() }
                Field { id: secret2; width: (parent.width - 20) / 2; label: Tr.t("password2"); secret: true; problem: text !== "" && text !== secret.text ? Tr.t("passwordOther") : ""; onAccepted: if (carryOn.enabled) carryOn.clicked() }
            }
            Row {
                spacing: 10
                PushButton { id: carryOn; text: Tr.t("carryOn"); enabled: installer.online && !installer.detecting && secret.text !== "" && secret.text === secret2.text; onClicked: { root.answers.password = secret.text; installer.resume(root.unfinished.id, secret.text); } }
                PushButton { kind: "soft"; text: Tr.t("startOver"); enabled: !installer.detecting; onClicked: installer.forget(root.unfinished.id) }
            }
        }
    }

    // What often spoils an installation. "Look again" once it is fixed.
    Repeater {
        model: installer.detecting ? [] : [
            installer.facts.secureBoot ? { text: Tr.t("riskSecureBoot"), tone: theme.colors.danger } : null,
            (installer.facts.battery ?? null) !== null ? { text: Tr.t("riskBattery").arg(installer.facts.battery), tone: theme.colors.warning } : null,
            (installer.facts.hiddenDisks ?? 0) > 0 ? { text: Tr.t("riskHidden"), tone: theme.colors.warning } : null,
            (installer.facts.memory ?? 1e12) < 6.5 * 1073741824 ? { text: Tr.t("riskMemory"), tone: theme.colors.warning } : null
        ].filter(one => one)
        Notice {
            required property var modelData
            width: parent?.width ?? 0
            tone: modelData.tone
            text: modelData.text
            PushButton { kind: "soft"; text: Tr.t("refresh"); onClicked: installer.detect() }
        }
    }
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
