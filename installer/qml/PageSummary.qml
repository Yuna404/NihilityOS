import QtQuick
import QtQuick.Controls.Basic

Questions {
    id: root
    title: Tr.t("summaryTitle")
    text: Tr.t("summaryText")

    readonly property string mode: answers?.mode ?? ""
    readonly property string diskName: (answers?.disk?.model ?? "") + " (" + (answers?.disk?.path ?? "") + ")"
    readonly property string cardName: {
        const names = { "nvidia": "Nvidia", "amd": "AMD", "intel": "Intel" };
        if (answers?.canHybrid && answers.hybrid)
            return Tr.t("hybridShort").arg(names[answers.second]);
        return names[answers?.card] ?? Tr.t("otherCard");
    }
    // The chosen partitions, and which ones lose their files.
    readonly property var places: mode !== "manual" || !answers.rootPart || !answers.bootPart ? [] : [
        { name: "placeRoot", part: answers.rootPart, erased: true },
        { name: "placeBoot", part: answers.bootPart, erased: answers.bootPart.type !== "vfat" }
    ].concat(answers.homePart ? [{ name: "placeHome", part: answers.homePart, erased: answers.eraseHome || answers.homePart.type === "" }] : [])
    function list(erased) { return places.filter(one => one.erased === erased).map(one => one.part.path + " (" + [Tr.t(one.name), Tr.size(one.part.size), one.part.type, one.part.label].filter(text => text).join(", ") + ")").join("\n"); }

    // "Replace": the one that goes, the ones that stay.
    readonly property var replaced: mode === "replace" ? answers.replaced : null
    function describe(system) { return Tr.system(system) + ", " + Tr.size(system.size) + (system.since > 0 ? ", " + Tr.t("since").arg(Tr.date(system.since)) : "") + " (" + [system.boot?.path, system.path].filter(path => path).join(" + ") + ")"; }

    // The bar of the disk, once NihilityOS is there.
    readonly property var pieces: {
        const own = Brand.stops("other");
        if (mode === "erase")
            return [{ size: answers.disk.size, stops: own }];
        if (mode === "beside")
            return [{ size: answers.room.total - answers.size, stops: Brand.stops(answers.room.part ? Brand.system(answers.room.part.type) : "files") }, { size: answers.size, stops: own }];
        if (replaced)
            return answers.disk.parts.map(part => ({ size: part.size, stops: [replaced.path, replaced.boot?.path].includes(part.path) ? own : Brand.stops(Brand.system(part.type)) }));
        return places.map(one => ({ size: one.part.size, stops: one.name === "placeRoot" ? own : Brand.stops(one.name === "placeHome" ? "linux" : "files") }));
    }

    component Card: AbstractButton {
        id: card
        property string page
        property string picture
        property string value
        property string more
        property color tone: theme.colors.second
        default property alias below: extra.data
        implicitHeight: 92 + (extra.children.length > 0 ? extra.implicitHeight + 16 : 0)
        scale: pressed ? 0.985 : 1
        Behavior on scale { NumberAnimation { duration: Motion.quick; easing.type: Easing.OutCubic } }
        Accessible.name: Tr.t(page) + ": " + value + ", " + more
        onClicked: root.answers.go(page)
        HoverHandler { cursorShape: Qt.PointingHandCursor }
        background: Rectangle {
            radius: 20
            color: card.hovered ? theme.colors.surfaceHover : theme.colors.surface
            border.width: card.visualFocus ? 2 : 1
            border.color: card.visualFocus ? theme.colors.text : card.hovered ? Qt.alpha(card.tone, 0.6) : theme.colors.border
            Behavior on color { ColorAnimation { duration: Motion.quick } }
            Behavior on border.color { ColorAnimation { duration: Motion.normal } }
            Ripple { control: card; radius: parent.radius }
        }
        contentItem: Item {
            Rectangle {
                x: 18; y: 21; width: 50; height: 50; radius: 16
                color: Qt.alpha(card.tone, 0.18)
                Icon { anchors.centerIn: parent; width: 24; height: 24; name: card.picture; color: card.tone }
            }
            Column {
                anchors { left: parent.left; leftMargin: 84; right: arrow.left; rightMargin: 10 }
                y: 15
                spacing: 2
                Text { text: Tr.t(card.page); color: theme.colors.textMuted; font.pixelSize: 12; font.weight: Font.DemiBold }
                Text { width: parent.width; text: card.value; color: theme.colors.text; font.pixelSize: 17; font.weight: Font.DemiBold; elide: Text.ElideRight; textFormat: Text.PlainText }
                Text { width: parent.width; text: card.more; color: theme.colors.textMuted; font.pixelSize: 13; elide: Text.ElideRight; textFormat: Text.PlainText }
            }
            Icon { id: arrow; anchors { right: parent.right; rightMargin: card.hovered ? 16 : 20 } y: 40; width: 13; height: 13; name: "back"; rotation: 180; color: card.hovered ? card.tone : theme.colors.textMuted; Behavior on anchors.rightMargin { NumberAnimation { duration: Motion.quick; easing.type: Easing.OutCubic } } }
            Column { id: extra; x: 18; y: 90; width: parent.width - 36 }
        }
    }

    Grid {
        id: grid
        width: parent.width
        columns: 2
        spacing: 14
        readonly property real half: (width - spacing) / 2
        Card { width: grid.half; page: "account"; picture: "person"; tone: "#ff8fa6"; value: root.answers?.username ?? ""; more: root.answers?.hostname ?? "" }
        Card { width: grid.half; page: "region"; picture: "browser"; tone: "#74cdff"; value: (root.answers?.timeZone ?? "").split("/").pop().replace(/_/g, " "); more: (root.answers?.formats ?? "").split(".")[0] + ", " + Tr.t("keyboard").toLowerCase() + " " + ((root.answers?.keyboard ?? "") + " " + (root.answers?.keyboardVariant ?? "")).trim() }
        Card { width: grid.half; page: "machine"; picture: root.answers?.profile === "laptop" ? "laptop" : "tower"; tone: Brand.stops(root.answers?.card)[2]; value: root.cardName; more: Tr.t(root.answers?.profile ?? "desktop") }
        Card { width: grid.half; page: "preset"; picture: "home"; tone: theme.colors.second; value: Tr.t(root.answers?.preset ?? "complete"); more: root.answers?.shell === "none" ? "Umbriel" : "Umbriel + " + Tr.t("shell-" + (root.answers?.shell ?? "dms")) }
    }
    Card {
        width: parent.width
        page: "disk"
        picture: "disk"
        tone: root.mode === "beside" ? "#7fe0b8" : theme.colors.danger
        value: root.mode === "manual" ? Tr.t("modeManual") : root.diskName
        more: root.mode === "beside" ? (root.answers.room.part ? Tr.system(root.answers.room.part) : Tr.t("stillFree")) + " " + Tr.size(root.answers.room.total - root.answers.size) + "  ·  NihilityOS " + Tr.size(root.answers.size)
            : root.replaced ? Tr.t("modeReplace") + "  ·  NihilityOS " + Tr.size(root.replaced.size)
            : root.mode === "erase" ? Tr.t("modeErase") + "  ·  NihilityOS " + Tr.size(root.answers.disk.size) : root.places.map(one => one.part.path + " (" + Tr.t(one.name) + ")").join("  ·  ")
        SplitBar { width: parent.width; height: 14; pieces: root.pieces }
    }

    Notice {
        width: parent.width
        visible: root.mode === "beside"
        tone: "#7fe0b8"
        icon: "check"
        text: Tr.t(root.answers?.shrinks ? "shrinkInfo" : "besideInfo").replace("%1", root.answers?.room.part ? Tr.system(root.answers.room.part) : "")
    }
    Notice {
        width: parent.width
        visible: root.mode === "erase"
        tone: theme.colors.danger
        text: Tr.t("eraseWarning").arg(root.diskName) + (root.answers?.disk?.windows ? "\n" + Tr.t("eraseWindows") : "")
    }
    Notice {
        width: parent.width
        visible: root.replaced !== null
        tone: theme.colors.danger
        text: root.replaced ? Tr.t("replaceErased") + "\n" + root.describe(root.replaced) : ""
    }
    Notice {
        readonly property var others: root.replaced ? root.answers.room.systems.filter(one => one.path !== root.replaced.path) : []
        width: parent.width
        visible: others.length > 0
        tone: "#7fe0b8"
        icon: "check"
        text: Tr.t("replaceKept") + "\n" + others.map(one => root.describe(one)).join("\n")
    }
    Notice {
        width: parent.width
        visible: root.places.length > 0
        tone: theme.colors.danger
        text: Tr.t("partsErased") + "\n" + root.list(true) + (root.places.some(one => one.erased && ["ntfs", "BitLocker"].includes(one.part.type)) ? "\n" + Tr.t("partsWindows") : "")
    }
    Notice {
        width: parent.width
        visible: root.places.some(one => !one.erased)
        tone: "#7fe0b8"
        icon: "check"
        text: Tr.t("partsKept") + "\n" + root.list(false)
    }
    Check { width: parent.width; visible: root.mode !== "beside" || (root.answers?.shrinks ?? false); checked: root.answers?.accepted ?? false; text: Tr.t(root.mode === "manual" ? "partsConfirm" : root.replaced ? "replaceConfirm" : root.mode === "erase" ? "eraseConfirm" : "shrinkConfirm"); onToggled: root.answers.accepted = checked }
}
