import QtQuick

Questions {
    id: root
    title: Tr.t("presetTitle")
    text: Tr.t("presetText")

    Row {
        id: cards
        width: parent.width
        spacing: 16
        // All as tall as the one with the longest text.
        readonly property real tallest: Math.max(336, ...Array.from(children).map(card => card.implicitHeight ?? 0))
        Repeater {
            // Its name, its drawing, its gradient.
            model: [["complete", "ready", "other"], ["custom", "plain", "windows"], ["minimal", "bare", "empty"]]
            BigCard {
                id: one
                required property var modelData
                width: Math.floor((cards.width - 32) / 3)
                height: cards.tallest
                artHeight: 116
                art: modelData[1]
                stops: Brand.stops(modelData[2])
                active: root.answers?.preset === modelData[0]
                text: Tr.t(modelData[0])
                onClicked: root.answers.preset = modelData[0]
                Text { text: one.text; color: "#ffffff"; font.pixelSize: 23; font.weight: Font.Bold }
                Text { width: parent.width; text: Tr.t(one.modelData[0] + "Text"); color: one.active ? "#ffffff" : theme.colors.textMuted; font.pixelSize: 13; lineHeight: 1.15; wrapMode: Text.WordWrap }
                Item { width: 1; height: 6 }
                Repeater {
                    model: Tr.t(one.modelData[0] + "List").split("\n")
                    Row {
                        required property string modelData
                        width: parent.width
                        spacing: 9
                        Icon { width: 16; height: 16; y: 1; name: "check"; color: one.active ? "#ffffff" : one.stops[2] }
                        Text { width: parent.width - 25; text: parent.modelData; color: one.active ? "#ffffff" : theme.colors.text; font.pixelSize: 13; wrapMode: Text.WordWrap }
                    }
                }
            }
        }
    }
    Section { text: Tr.t("shellTitle") }
    Notice { width: parent.width; visible: installer.facts.virtual === true && root.answers?.shell === "dms"; tone: theme.colors.warning; text: Tr.t("riskVirtual") }
    Row {
        id: shells
        width: parent.width
        spacing: 14
        readonly property var names: (root.answers?.preset === "minimal" ? ["none"] : []).concat(["dms", "noctalia"])
        Repeater {
            model: shells.names
            Choice { required property string modelData; width: (shells.width - 14 * (shells.names.length - 1)) / shells.names.length; photo: modelData === "none" ? "" : "data/look-" + (root.answers?.preset === "complete" ? "complete" : "default") + "-" + modelData + ".jpg"; height: 84 + Math.round(width * 9 / 16); text: Tr.t("shell-" + modelData); detail: Tr.t("shellText-" + modelData); active: root.answers?.shell === modelData; onClicked: root.answers.shell = modelData }
        }
    }
    Notice { width: parent.width; tone: theme.colors.second; icon: "game"; text: Tr.t("presetSame") }
}
