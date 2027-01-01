import QtQuick

Questions {
    id: root
    title: Tr.t("accountTitle")
    text: Tr.t("accountText")
    onAnswersChanged: if (answers) { name.text = answers.username; host.text = answers.hostname; first.text = answers.password; again.text = answers.password2; name.input.forceActiveFocus(); }

    Row {
        width: parent.width
        spacing: 20
        Field {
            id: name
            width: (parent.width - 20) / 2
            label: Tr.t("username")
            hint: Tr.t("usernameHint")
            problem: !root.answers || text === "" || root.answers.usernameGood ? "" : Tr.t(root.answers.usernameTaken ? "usernameTaken" : "usernameBad")
            input.maximumLength: 31
            // "Élodie M" becomes "elodiem" while it is typed.
            onTextChanged: {
                const simple = text.normalize("NFD").replace(/[\u0300-\u036f\s]/g, "").toLowerCase();
                if (simple !== text) {
                    const place = input.cursorPosition - (text.length - simple.length);
                    text = simple;
                    input.cursorPosition = Math.max(0, place);
                } else if (root.answers) {
                    root.answers.username = text;
                }
            }
            onAccepted: host.input.forceActiveFocus()
        }
        Field {
            id: host
            width: (parent.width - 20) / 2
            label: Tr.t("hostname")
            hint: Tr.t("hostnameHint")
            problem: !root.answers || root.answers.hostnameGood ? "" : Tr.t("hostnameBad")
            input.maximumLength: 63
            onTextChanged: if (root.answers) root.answers.hostname = text
            onAccepted: first.input.forceActiveFocus()
        }
    }
    Row {
        width: parent.width
        spacing: 20
        Field {
            id: first
            width: (parent.width - 20) / 2
            label: Tr.t("password")
            secret: true
            hint: text !== "" && text.length < 8 ? Tr.t("passwordShort") : ""
            onTextChanged: if (root.answers) root.answers.password = text
            onAccepted: again.input.forceActiveFocus()
        }
        Field {
            id: again
            width: (parent.width - 20) / 2
            label: Tr.t("password2")
            secret: true
            problem: text !== "" && text !== first.text ? Tr.t("passwordOther") : ""
            onTextChanged: if (root.answers) root.answers.password2 = text
            onAccepted: root.answers.forward()
        }
    }
}
