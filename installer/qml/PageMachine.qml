import QtQuick

Questions {
    id: root
    title: Tr.t("machineTitle")
    text: Tr.t("machineText")
    readonly property var facts: installer.facts
    readonly property string found: facts.nvidia && facts.nvidia !== "too-old" ? "nvidia" : facts.amd ? "amd" : facts.intel ? "intel" : "other"

    Section { text: Tr.t("graphics") }
    Row {
        id: cards
        width: parent.width
        spacing: 14
        Repeater {
            model: [["nvidia", "Nvidia", "nvidiaText"], ["amd", "AMD", "amdText"], ["intel", "Intel", "intelText"], ["other", "", "otherText"]]
            BigCard {
                id: one
                required property var modelData
                width: (cards.width - 42) / 4
                height: 214
                art: modelData[0]
                stops: Brand.stops(modelData[0])
                active: root.answers?.card === modelData[0]
                text: modelData[1] || Tr.t("otherCard")
                tag: root.found === modelData[0] && !installer.detecting ? Tr.t("detected") : ""
                onClicked: root.answers.card = modelData[0]
                Text { text: one.text; color: "#ffffff"; font.pixelSize: 23; font.weight: Font.Bold }
                Text { width: parent.width; text: Tr.t(one.modelData[2]); color: one.active ? "#ffffff" : theme.colors.textMuted; font.pixelSize: 12; wrapMode: Text.WordWrap }
            }
        }
    }
    Text { width: parent.width; visible: text !== ""; text: (root.facts.cards ?? []).join("\n"); color: theme.colors.textMuted; font.pixelSize: 13; wrapMode: Text.WordWrap; textFormat: Text.PlainText }
    Check { width: parent.width; visible: root.answers?.card === "nvidia"; checked: root.answers?.legacy ?? false; text: Tr.t("legacy"); onToggled: root.answers.legacy = checked }
    Check { width: parent.width; visible: root.answers?.canHybrid ?? false; checked: root.answers?.hybrid ?? false; text: Tr.t("hybrid").arg(root.answers?.second === "amd" ? "AMD" : "Intel"); onToggled: root.answers.hybrid = checked }
    Item { width: 1; height: 4 }

    Section { text: Tr.t("computerType") }
    Row {
        width: parent.width
        spacing: 14
        Repeater {
            model: [["desktop", "tower"], ["laptop", "laptop"]]
            Choice { required property var modelData; width: (parent.width - 14) / 2; picture: modelData[1]; text: Tr.t(modelData[0]); active: root.answers?.profile === modelData[0]; onClicked: root.answers.profile = modelData[0] }
        }
    }
}
