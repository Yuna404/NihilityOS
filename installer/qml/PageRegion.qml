import QtQuick

Questions {
    id: root
    title: Tr.t("regionTitle")
    text: Tr.t("regionText")

    readonly property var locales: [
        ["fr_FR", "Français"], ["fr_BE", "Français (Belgique)"], ["fr_CA", "Français (Canada)"], ["fr_CH", "Français (Suisse)"],
        ["en_US", "English (United States)"], ["en_GB", "English (United Kingdom)"], ["en_CA", "English (Canada)"], ["en_AU", "English (Australia)"],
        ["de_DE", "Deutsch"], ["es_ES", "Español"], ["es_MX", "Español (México)"], ["it_IT", "Italiano"], ["pt_PT", "Português"], ["pt_BR", "Português (Brasil)"],
        ["nl_NL", "Nederlands"], ["pl_PL", "Polski"], ["cs_CZ", "Čeština"], ["sv_SE", "Svenska"], ["nb_NO", "Norsk"], ["da_DK", "Dansk"], ["fi_FI", "Suomi"],
        ["ro_RO", "Română"], ["hu_HU", "Magyar"], ["el_GR", "Ελληνικά"], ["tr_TR", "Türkçe"], ["uk_UA", "Українська"], ["ru_RU", "Русский"],
        ["ar_MA", "العربية"], ["he_IL", "עברית"], ["ja_JP", "日本語"], ["ko_KR", "한국어"], ["zh_CN", "简体中文"], ["zh_TW", "繁體中文"], ["vi_VN", "Tiếng Việt"]
    ].map(one => ({ id: one[0] + ".UTF-8", name: one[1], detail: one[0] }))
    readonly property var keyboards: installer.keyboards.map(one => ({ id: one.layout + " " + one.variant, name: theme.french ? one.french : one.name, detail: one.layout + (one.variant ? " " + one.variant : "") })).sort((a, b) => a.name.localeCompare(b.name))

    Picker {
        width: parent.width
        label: Tr.t("systemLanguage")
        options: root.locales
        value: options.find(one => one.id === root.answers?.formats)?.name ?? root.answers?.formats ?? ""
        onPicked: id => root.answers.formats = id
    }
    Item { width: 1; height: 2 }
    Picker {
        width: parent.width
        label: Tr.t("timeZone")
        options: installer.timeZones.map(id => ({ id, name: id.split("/").pop().replace(/_/g, " "), detail: id.split("/").slice(0, -1).join(", ") }))
        value: (root.answers?.timeZone ?? "").replace("/", ", ").replace(/_/g, " ")
        onPicked: id => root.answers.timeZone = id
    }
    Item { width: 1; height: 2 }
    Picker {
        width: parent.width
        label: Tr.t("keyboard")
        options: root.keyboards
        value: options.find(one => one.id === root.answers?.keyboard + " " + root.answers?.keyboardVariant)?.name ?? root.answers?.keyboard ?? ""
        onPicked: id => {
            const [layout, variant] = id.split(" ");
            root.answers.keyboardVariant = variant;
            root.answers.keyboard = layout;
        }
    }
    Field { width: parent.width; label: Tr.t("keyboardTry") }
}
