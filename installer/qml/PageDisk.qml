import QtQuick

// Three steps, each in its own box: which disk, what to do with it, then the details.
Questions {
    id: root
    title: Tr.t("diskTitle")
    text: Tr.t("diskText")
    readonly property var disk: answers?.disk ?? null
    readonly property var disks: installer.facts.disks ?? []
    readonly property string mode: answers?.mode ?? ""
    readonly property var room: installer.room
    readonly property var systems: room.systems ?? []
    readonly property bool nothing: disk !== null && Brand.content(disk) === "empty"
    readonly property color eraseTone: nothing ? "#7fe0b8" : theme.colors.danger
    readonly property bool taken: disk !== null && disk.parts.length > 0
    readonly property string diskName: disk ? disk.model || disk.path : ""

    function choose(one) {
        if (disk?.path === one.path && disk?.id === one.id)
            return;
        answers.rootPart = null;
        answers.disk = one;
        answers.replaced = null;
        // Nothing is chosen in advance, unless there is nothing to lose.
        answers.mode = one.parts.length > 0 || one.files ? "" : "erase";
        // The next step opens below the window: go down to it, once it has its height.
        down.restart();
    }
    SequentialAnimation {
        id: down
        PauseAnimation { duration: 160 }
        ScriptAction { script: { slide.to = Math.max(0, Math.min(root.contentHeight - root.height, steps.y + 60)); slide.start(); } }
    }
    NumberAnimation { id: slide; target: root; property: "contentY"; duration: Motion.slow; easing { type: Easing.BezierSpline; bezierCurve: Motion.standard } }

    // ---- 1. Disks ---- //
    StepTitle { width: parent.width; number: 1; text: Tr.t("step1"); tone: "#ffffff" }
    Flow {
        id: cards
        width: parent.width
        spacing: 16
        Repeater {
            model: root.disks
            BigCard {
                id: card
                required property var modelData
                readonly property string content: Brand.content(modelData)
                width: Math.floor((cards.width - 32) / 3)
                height: 236
                artHeight: 88
                enabled: !modelData.used
                art: modelData.transport === "nvme" ? "nvme" : modelData.spinning ? "hdd" : "ssd"
                stops: Brand.stops(content)
                active: root.disk?.id === modelData.id && root.disk?.path === modelData.path
                text: (modelData.model || modelData.path) + ", " + Tr.size(modelData.size)
                tag: Tr.t(modelData.used ? "inUse" : content)
                onClicked: root.choose(modelData)
                Text { width: parent.width; text: Tr.size(card.modelData.size); color: "#ffffff"; font.pixelSize: 24; font.weight: Font.Bold }
                Text { width: parent.width; text: card.modelData.model || card.modelData.path; color: card.active ? "#ffffff" : theme.colors.text; font.pixelSize: 13; font.weight: Font.DemiBold; elide: Text.ElideRight; textFormat: Text.PlainText }
                Text { width: parent.width; text: card.modelData.path; color: card.active ? "#ffffff" : theme.colors.textMuted; font.pixelSize: 12; elide: Text.ElideRight; textFormat: Text.PlainText }
                Item { width: 1; height: 3 }
                SplitBar { width: parent.width; height: 8; total: card.modelData.size; pieces: card.modelData.parts.map(part => ({ size: part.size, stops: card.active ? ["#ffffff", "#e6ebff", "#ffffff"] : Brand.stops(Brand.system(part.type)) })) }
            }
        }
    }
    Text { visible: root.disks.length === 0 && !installer.detecting; text: Tr.t("diskNone"); color: theme.colors.textMuted; font.pixelSize: 15 }
    Notice { width: parent.width; visible: !installer.detecting && (installer.facts.hiddenDisks ?? 0) > 0; text: Tr.t("riskHidden") }
    PushButton { kind: "soft"; text: Tr.t(installer.detecting ? "lookingDisks" : "refresh"); enabled: !installer.detecting; onClicked: installer.detect() }
    Item { width: 1; height: 6 }

    // ---- 2. What to do ---- //
    Panel {
        id: steps
        visible: root.disk !== null
        number: 2
        title: Tr.t("step2").arg(root.diskName)
        tone: theme.colors.second
        Grid {
            id: tiles
            width: parent.width
            spacing: 14
            columns: 2
            readonly property real share: (width - 14) / 2
            Tile { visible: root.taken; width: tiles.share; height: 118; picture: "computer"; text: Tr.t("modeBeside"); detail: Tr.t("modeBesideText"); tone: "#7fe0b8"; active: root.mode === "beside"; onClicked: root.answers.mode = "beside" }
            Tile { visible: root.taken; width: tiles.share; height: 118; picture: "backup"; enabled: installer.looking || root.systems.length > 0; text: Tr.t("modeReplace"); detail: Tr.t(enabled ? "modeReplaceText" : "modeReplaceNone"); tone: "#ffb86b"; active: root.mode === "replace"; onClicked: root.answers.mode = "replace" }
            Tile { width: tiles.share; height: 118; picture: root.nothing ? "disk" : "warning"; enabled: (root.disk?.size ?? 0) >= (root.answers?.needed ?? 0); text: Tr.t(root.nothing ? "modeWhole" : "modeErase"); detail: Tr.t(!enabled ? "modeEraseSmall" : root.nothing ? "modeEraseEmpty" : "modeEraseText"); tone: root.eraseTone; active: root.mode === "erase"; onClicked: root.answers.mode = "erase" }
            Tile { width: tiles.share; height: 118; picture: "settings"; text: Tr.t("modeManual"); detail: Tr.t("modeManualText"); tone: theme.colors.second; active: root.mode === "manual"; onClicked: root.answers.mode = "manual" }
        }
    }
    Item { width: 1; height: 6; visible: details.visible }

    // ---- 3. Details ---- //
    Panel {
        id: details
        visible: root.disk !== null && root.mode !== ""
        number: 3
        title: Tr.t("step3-" + root.mode)
        tone: root.mode === "beside" ? "#7fe0b8" : root.mode === "replace" ? "#ffb86b" : root.mode === "erase" ? root.eraseTone : theme.colors.second

        // Beside: the size of each system.
        Column {
            visible: root.mode === "beside"
            width: parent.width
            spacing: 16
            Text { visible: installer.looking; width: parent.width; text: Tr.t("measuring"); color: theme.colors.textMuted; font.pixelSize: 15
                SequentialAnimation on opacity { running: installer.looking; loops: Animation.Infinite; NumberAnimation { to: 0.45; duration: 1100; easing.type: Easing.InOutSine } NumberAnimation { to: 1; duration: 1100; easing.type: Easing.InOutSine } }
            }
            SizeSlider {
                readonly property var part: root.room.part ?? null
                width: parent.width
                visible: root.answers?.besideGood ?? false
                otherName: part ? Tr.system(part) : Tr.t("stillFree")
                otherStops: Brand.stops(part ? Brand.system(part.type) : "files")
                total: root.room.total || 1
                keep: part?.keep ?? 0
                least: root.room.least ?? 0
                most: root.room.most ?? 0
                size: root.answers?.size ?? 0
                onMoved: size => root.answers.size = size
            }
            Notice { width: parent.width; visible: root.answers?.shrinks ?? false; tone: "#7fe0b8"; icon: "check"; text: Tr.t(root.room.part?.type === "ntfs" ? "shrinkWindows" : "shrinkLinux") }
            Notice { width: parent.width; visible: !installer.looking && (root.room.problem ?? "") !== ""; text: Tr.t("room-" + root.room.problem) + (root.answers?.besideGood ? "\n" + Tr.t("roomFreeOnly") : "") }
        }

        // Replace: one of the systems. Its size, its place on the disk and its date tell it from the others.
        Column {
            visible: root.mode === "replace"
            width: parent.width
            spacing: 14
            Text { visible: installer.looking; text: Tr.t("measuring"); color: theme.colors.textMuted; font.pixelSize: 15 }
            Repeater {
                model: root.mode === "replace" ? root.systems : []
                SystemCard {
                    required property var modelData
                    width: parent.width
                    system: modelData
                    systems: root.systems
                    disk: root.disk
                    active: root.answers?.replaced?.path === modelData.path
                    onClicked: root.answers.replaced = modelData
                }
            }
            Notice { width: parent.width; visible: (root.answers?.replaced ?? null) !== null; tone: "#ffb86b"; text: Tr.t(root.answers?.replaced?.boot ? "replaceBoth" : "replaceOne") }
        }

        // Erase: what the disk becomes.
        Column {
            visible: root.mode === "erase"
            width: parent.width
            spacing: 14
            SplitBar { width: parent.width; height: 48; gap: 4; total: root.disk?.size ?? 1; pieces: [{ size: 4 * 1073741824, stops: Brand.stops("files") }, { size: (root.disk?.size ?? 1) - 4 * 1073741824, stops: Brand.stops("other") }] }
            Row {
                spacing: 26
                Repeater {
                    model: [["files", "eraseBoot"], ["other", "eraseRoot"]]
                    Row {
                        required property var modelData
                        spacing: 9
                        Rectangle { width: 12; height: 12; radius: 4; anchors.verticalCenter: parent.verticalCenter; color: Brand.stops(modelData[0])[1] }
                        Text { text: Tr.t(modelData[1]).replace("%1", Tr.gb((root.disk?.size ?? 0) - 4 * 1073741824)); color: theme.colors.text; font.pixelSize: 14 }
                    }
                }
            }
            Notice { width: parent.width; visible: root.disk !== null && !root.nothing; tone: theme.colors.danger; text: Tr.t("eraseWarning").arg(root.diskName) }
        }

        // By hand: partitions that exist. One that is already FAT is kept: it can hold the files of Windows.
        Column {
            id: hand
            readonly property var parts: root.disks.reduce((all, disk) => all.concat(disk.parts.filter(part => !part.used).map(part => Object.assign({ table: disk.table, disk: disk.model || disk.path, diskPath: disk.path }, part))), [])
            function part(path) { return parts.find(one => one.path === path) ?? null; }
            function name(one) { return one ? [one.path, Tr.size(one.size), one.type || Tr.t("noFiles"), one.label].filter(text => text).join("  ·  ") : Tr.t("choosePart"); }
            // The three places need three partitions.
            function options(fits) {
                const chosen = [root.answers?.rootPart?.path, root.answers?.bootPart?.path, root.answers?.homePart?.path];
                return parts.filter(one => fits(one) && !chosen.includes(one.path)).map(one => ({ id: one.path, name: name(one), detail: one.disk }));
            }
            visible: root.mode === "manual"
            width: parent.width
            spacing: 18
            Notice { width: parent.width; text: Tr.t("btrfsWarning") }
            Picker {
                width: parent.width
                label: Tr.t("partRoot")
                options: hand.options(part => part.diskPath === root.disk?.path && part.size >= root.answers.needed)
                value: hand.name(root.answers?.rootPart)
                onPicked: id => root.answers.rootPart = hand.part(id)
            }
            Picker {
                width: parent.width
                label: Tr.t("partBoot")
                options: hand.options(part => part.table === "gpt" && part.size >= 500 * 1048576 && ["vfat", ""].includes(part.type))
                value: hand.name(root.answers?.bootPart)
                onPicked: id => root.answers.bootPart = hand.part(id)
            }
            Picker {
                width: parent.width
                label: Tr.t("partHome")
                options: [{ id: "", name: Tr.t("homeInside") }].concat(hand.options(part => ["btrfs", "ext4", "xfs", "f2fs", ""].includes(part.type)))
                value: root.answers?.homePart ? hand.name(root.answers.homePart) : Tr.t("homeInside")
                onPicked: id => root.answers.homePart = hand.part(id)
            }
            Check {
                width: parent.width
                visible: (root.answers?.homePart?.type ?? "") !== ""
                checked: root.answers?.eraseHome ?? false
                text: Tr.t("homeErase")
                onToggled: root.answers.eraseHome = checked
            }
            Text { width: parent.width; text: Tr.t(root.taken ? "partHelp" : "partNone"); color: theme.colors.textMuted; font.pixelSize: 13; wrapMode: Text.WordWrap }
            PushButton { text: Tr.t("partitions"); visible: !installer.demo; onClicked: installer.openPartitionManager() }
        }
    }
}
