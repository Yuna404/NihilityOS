import QtQuick
import QtQuick.Controls.Basic

ApplicationWindow {
    id: window

    // ---- Answers ---- //
    property string language: theme.french ? "fr" : "en"
    property string formats: theme.french ? "fr_FR.UTF-8" : "en_US.UTF-8"
    property string timeZone: theme.french ? "Europe/Paris" : "Europe/London"
    property string keyboard: theme.french ? "fr" : "us"
    property string keyboardVariant: ""
    property string username: ""
    property string hostname: "NihilityOS"
    property string password: ""
    property string password2: ""
    property string profile: "desktop"
    property string card: "other"      // nvidia, amd, intel, other
    property bool legacy: false        // GTX 900 and GTX 10
    property bool hybrid: false        // a laptop with two cards
    property string preset: "complete"
    property string shell: "dms"
    // Only "From nothing" can go without a shell, and starts without one.
    onPresetChanged: shell = preset === "minimal" ? "none" : shell === "none" ? "dms" : shell
    property var disk: null
    property string mode: ""           // beside, replace, erase, manual
    property real size: 0              // of NihilityOS, with "beside"
    property var replaced: null        // with "replace": one of room.systems
    property var rootPart: null        // with "manual": partitions of facts.disks
    property var bootPart: null
    property var homePart: null
    property bool eraseHome: false
    property bool accepted: false      // the last page asks before anything is lost or moved

    readonly property var facts: installer.facts
    readonly property string second: facts.intel ? "intel" : facts.amd ? "amd" : ""
    readonly property bool canHybrid: profile === "laptop" && card === "nvidia" && second !== "" && (facts.nvidia ?? "") !== "" && facts.nvidia !== "too-old"
    readonly property var gpu: {
        if (card === "other")
            return [];
        if (card !== "nvidia")
            return [card];
        return [].concat(canHybrid && hybrid ? [second] : [], ["nvidia"], legacy ? ["nvidia-legacy"] : [], canHybrid && hybrid ? ["prime"] : []);
    }
    function answers() {
        return {
            username, hostname, timeZone, locale: formats, keyboard, keyboardVariant,
            preset, shell, cpu: facts.cpu ?? "amd", gpu, profile,
            disk: disk?.path ?? "", diskId: disk?.id ?? "", mode,
            size: mode === "beside" ? size : 0, partId: mode === "beside" ? room.part?.id ?? "" : "",
            system: mode === "replace" ? { path: replaced.path, id: replaced.id, boot: replaced.boot?.id ?? "" } : {},
            parts: mode !== "manual" ? {} : {
                root: { path: rootPart.path, id: rootPart.id },
                boot: { path: bootPart.path, id: bootPart.id },
                home: homePart ? { path: homePart.path, id: homePart.id, format: eraseHome } : {}
            }
        };
    }

    // ---- Rules ---- //
    readonly property bool usernameTaken: ["root", "nixos", "greeter", "nobody", "wheel", "users"].includes(username) || username.startsWith("nixbld")
    readonly property bool usernameGood: /^[a-z][a-z0-9_-]{0,30}$/.test(username) && !usernameTaken
    readonly property bool hostnameGood: /^[a-zA-Z0-9]([a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?$/.test(hostname)
    readonly property real needed: 60 * 1073741824
    // The place beside the system that is on the disk. "shrinks": that system has to give some of its own.
    readonly property var room: installer.room
    readonly property bool besideGood: !installer.looking && (room.most ?? 0) >= (room.least ?? needed)
    readonly property bool shrinks: mode === "beside" && besideGood && (room.part ?? null) !== null && size > room.part.after
    readonly property bool diskReady: mode === "manual" ? rootPart !== null && bootPart !== null : disk !== null && (mode === "erase" || mode === "beside" && besideGood || mode === "replace" && replaced !== null)
    readonly property var ready: ({
        "welcome": installer.online && (facts.uefi ?? false),
        "region": true,
        "account": usernameGood && hostnameGood && password !== "" && password === password2,
        "machine": true,
        "preset": true,
        "disk": diskReady,
        "summary": diskReady && !installer.detecting && (accepted || mode === "beside" && !shrinks)
    })

    // ---- Pages ---- //
    readonly property var pages: ["welcome", "region", "account", "machine", "preset", "disk", "summary"]
    property string page: "welcome"
    property string furthest: "welcome"
    readonly property int index: pages.indexOf(page)
    readonly property bool installing: installer.state !== "idle"
    function go(name) {
        content.forward = pages.indexOf(name) > index;
        page = name;
        if (pages.indexOf(name) > pages.indexOf(furthest))
            furthest = name;
    }
    function forward() {
        if (installing || !ready[page])
            return;
        if (page === "summary")
            installer.start(answers(), password);
        else
            go(pages[index + 1]);
    }

    // What the installer found is the first answer.
    function useFacts() {
        if (installer.detecting || !facts.cpu)
            return;
        profile = facts.profile;
        card = facts.nvidia && facts.nvidia !== "too-old" ? "nvidia" : facts.amd ? "amd" : facts.intel ? "intel" : "other";
        legacy = facts.nvidia === "nvidia-legacy";
        hybrid = facts.profile === "laptop";
    }
    property bool factsUsed: false
    Connections {
        target: installer
        function onFactsChanged() {
            if (!window.factsUsed && !installer.detecting) {
                window.factsUsed = true;
                window.useFacts();
            }
            // The disks are read again: a choice only stays when it is still the same disk or partition.
            if (!installer.detecting) {
                const parts = (window.facts.disks ?? []).reduce((all, disk) => all.concat(disk.parts), []).filter(part => !part.used);
                const again = old => parts.find(part => part.path === old?.path && part.id === old?.id) ?? null;
                window.rootPart = again(window.rootPart);
                window.bootPart = again(window.bootPart);
                window.homePart = again(window.homePart);
            }
            if (!installer.detecting && window.disk) {
                const same = (window.facts.disks ?? []).find(one => one.id === window.disk.id && one.path === window.disk.path);
                window.disk = same ?? null;
                if (!same)
                    window.mode = "";
            }
        }
    }
    onLanguageChanged: theme.french = language === "fr"
    onKeyboardChanged: installer.useKeyboard(keyboard, keyboardVariant)
    onKeyboardVariantChanged: installer.useKeyboard(keyboard, keyboardVariant)
    onDiskChanged: {
        accepted = false;
        if (disk && disk.parts.length > 0)
            installer.look(disk.path);
    }
    // It starts at half, or at the empty place when that is enough: the other system then stays as it is.
    onRoomChanged: {
        replaced = (room.systems ?? []).find(one => !one.used && one.path === replaced?.path && one.id === replaced?.id) ?? null;
        const unit = 1073741824, empty = room.part?.after ?? 0, half = Math.round((room.total ?? 0) / 2 / unit) * unit;
        size = Math.max(room.least ?? 0, Math.min(Math.floor((room.most ?? 0) / unit) * unit, empty >= (room.least ?? needed) ? Math.floor(empty / unit) * unit : half));
    }
    onSizeChanged: accepted = false
    onModeChanged: accepted = false
    onReplacedChanged: accepted = false
    onRootPartChanged: accepted = false
    onBootPartChanged: accepted = false
    onHomePartChanged: { accepted = false; eraseHome = false; }
    onEraseHomeChanged: accepted = false
    Component.onCompleted: { installer.useKeyboard(keyboard, keyboardVariant); useFacts(); }

    width: 1180
    height: 780
    minimumWidth: 900
    minimumHeight: 600
    // On a small screen the taskbar would hide "Next".
    visibility: Screen.height < 900 || Screen.width < 1280 ? Window.Maximized : Window.Windowed
    title: "NihilityOS"
    color: theme.colors.window
    onClosing: close => close.accepted = installer.state !== "running"

    // ---- Menu ---- //
    Rectangle {
        id: sidebar
        width: 260
        height: parent.height
        color: theme.colors.sidebar

        Row {
            x: 20
            y: 22
            spacing: 14
            Image { width: 34; height: 34; source: "data/nihility.svg"; sourceSize: Qt.size(68, 68) }
            Text { anchors.verticalCenter: parent.verticalCenter; text: "NihilityOS"; color: theme.colors.text; font.pixelSize: 17; font.weight: Font.Bold }
        }

        // The box of the current page slides to the next one.
        Rectangle {
            x: 12
            y: 84 + window.index * 46
            width: parent.width - 24
            height: 42
            radius: 11
            visible: !window.installing
            color: Qt.tint(theme.colors.sidebar, theme.colors.accentSoft)
            Behavior on y { NumberAnimation { duration: Motion.slow; easing { type: Easing.BezierSpline; bezierCurve: Motion.standard } } }
        }
        Column {
            x: 12
            y: 84
            width: parent.width - 24
            spacing: 4
            Repeater {
                model: window.pages
                AbstractButton {
                    id: entry
                    required property string modelData
                    required property int index
                    readonly property bool active: window.page === modelData && !window.installing
                    readonly property bool passed: index < window.index || window.installing
                    // Going back is always possible, going further only where every page before is filled.
                    readonly property bool open: !window.installing && index <= window.pages.indexOf(window.furthest)
                                                 && window.pages.slice(0, index).every(name => window.ready[name])
                    width: parent.width
                    height: 42
                    enabled: open
                    text: Tr.t(modelData)
                    onClicked: window.go(modelData)
                    HoverHandler { enabled: entry.open; cursorShape: Qt.PointingHandCursor }
                    background: Rectangle {
                        radius: 11
                        color: !entry.active && entry.hovered && entry.open ? theme.colors.surface : "transparent"
                        border.width: entry.visualFocus ? 2 : 0
                        border.color: theme.colors.accent
                        Behavior on color { ColorAnimation { duration: Motion.quick } }
                        Ripple { control: entry; radius: parent.radius }
                    }
                    contentItem: Item {
                        opacity: entry.open || entry.passed ? 1 : 0.5
                        Rectangle {
                            x: 12
                            anchors.verticalCenter: parent.verticalCenter
                            width: 24
                            height: 24
                            radius: 12
                            color: entry.active ? theme.colors.accent : entry.passed ? theme.colors.surfaceAlt : "transparent"
                            border.width: entry.active || entry.passed ? 0 : 1
                            border.color: theme.colors.border
                            Text { anchors.centerIn: parent; text: entry.passed ? "✓" : entry.index + 1; color: entry.active ? theme.colors.onAccent : entry.passed ? theme.colors.second : theme.colors.textMuted; font.pixelSize: 12; font.weight: Font.Bold }
                        }
                        Text { x: 48; anchors.verticalCenter: parent.verticalCenter; text: entry.text; color: entry.active ? theme.colors.text : theme.colors.textMuted; font.pixelSize: 14; font.weight: entry.active ? Font.DemiBold : Font.Normal }
                    }
                }
            }
        }

        Image {
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom }
            width: 150
            height: 150
            fillMode: Image.PreserveAspectFit
            verticalAlignment: Image.AlignBottom
            source: "data/acheron.png"
            sourceSize.height: 300
            visible: window.height > 660
        }
    }

    // ---- Page ---- //
    Item {
        anchors { left: sidebar.right; right: parent.right; top: parent.top; bottom: parent.bottom }

        Notice {
            id: demo
            visible: installer.demo
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 18 }
            height: 38
            tone: theme.colors.second
            icon: "eye"
            text: Tr.t("demo")
        }

        Loader {
            id: content
            property bool forward: true
            visible: !window.installing
            anchors { left: parent.left; right: parent.right; top: demo.visible ? demo.bottom : parent.top; bottom: bar.top }
            source: ({ "welcome": "PageWelcome.qml", "region": "PageRegion.qml", "account": "PageAccount.qml", "machine": "PageMachine.qml",
                       "preset": "PagePreset.qml", "disk": "PageDisk.qml", "summary": "PageSummary.qml" })[window.page]
            onLoaded: {
                item.answers = window;
                arrival.page = item;
                arrival.dx = forward ? 40 : -40;
                arrival.restart();
            }
            Entrance { id: arrival; page: content }
        }

        Rectangle {
            id: bar
            visible: !window.installing
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
            height: 78
            color: theme.colors.window

            GradientBar { width: parent.width; height: 3; radius: 0; card: window.card; value: (window.index + 1) / window.pages.length }
            PushButton {
                anchors { left: parent.left; leftMargin: 40; verticalCenter: parent.verticalCenter }
                visible: window.index > 0
                kind: "soft"
                text: Tr.t("back")
                onClicked: window.go(window.pages[window.index - 1])
            }
            PushButton {
                anchors { right: parent.right; rightMargin: 40; verticalCenter: parent.verticalCenter }
                width: Math.max(130, implicitWidth)
                enabled: window.ready[window.page]
                text: Tr.t(window.page === "summary" ? "install" : "next")
                onClicked: window.forward()
            }
        }

        PageInstall {
            visible: window.installing
            anchors { left: parent.left; right: parent.right; top: demo.visible ? demo.bottom : parent.top; bottom: parent.bottom }
            card: window.card
            onAgain: installer.resume(installer.unfinished, window.password)
            // The disk changed: this question first. A resumed installation never had the others.
            onOver: { window.accepted = false; window.page = window.furthest === "summary" ? "disk" : "welcome"; }
        }
    }
}
