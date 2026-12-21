// Udaya's own password prompt: when an app asks to change the system
// (install, format a drive, change the time...), this asks for your password.
// Runs as its own small Quickshell, started by /usr/lib/udaya/polkit-agent.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Polkit

ShellRoot {
    id: root
    property var words: ({})
    property var theme: ({ accent: "#ff8a4c", bg: "#1c1730", text: "#ece6f7", dark: true })
    readonly property string conf: Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")
    function w(k, en) { return words[k] || en }

    FileView {      // words in the user's language
        path: "/usr/share/udaya/i18n.json"; printErrors: false
        onLoaded: {
            try {
                const all = JSON.parse(text()).strings
                const lang = (langFile.text().trim() || "en").split(":")[0].split("_")[0]
                const out = {}
                for (const k of ["pk_title", "pk_cancel", "pk_ok", "pk_wrong", "f_pass", "pk_for"]) if (all[k]) out[k] = all[k][lang] || all[k].en
                root.words = out
            } catch (e) {}
        }
    }
    FileView { id: langFile; path: root.conf + "/udaya/language"; printErrors: false; blockLoading: true }
    FileView {
        id: themeName; path: root.conf + "/udaya/theme"; printErrors: false; watchChanges: true
        onFileChanged: reload()
        onLoaded: themeFile.path = "/usr/share/udaya-shell/themes/" + (text().trim() || "udaya") + ".json"
    }
    FileView {
        id: themeFile; printErrors: false
        onLoaded: { try { root.theme = Object.assign({}, root.theme, JSON.parse(text())) } catch (e) {} }
    }

    PolkitAgent { id: agent }
    readonly property var flow: agent.flow
    // Polkit lists every administrator who may say yes, and by default asks for the FIRST
    // one's password (often the first account made on this computer), not yours. Pick
    // the person who is signed in when they are an administrator, and show whose
    // password it wants; with more than one, they can switch.
    readonly property string me: Quickshell.env("USER") || ""
    readonly property var people: flow ? flow.identities.filter(i => !i.isGroup) : []
    onFlowChanged: {
        if (!flow) return
        const mine = flow.identities.find(i => !i.isGroup && i.string === root.me)
        if (mine && flow.selectedIdentity !== mine) flow.selectedIdentity = mine
    }

    PanelWindow {
        visible: agent.isActive && root.flow !== null
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "udaya-polkit"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        color: "#88000000"
        onVisibleChanged: if (visible) { pass.text = ""; pass.forceActiveFocus() }

        Rectangle {
            id: card
            anchors.centerIn: parent
            width: Math.min(440, parent.width - 40)
            height: col.implicitHeight + 48
            radius: 20
            color: root.theme.bg
            border.color: Qt.rgba(1, 1, 1, 0.12)

            Column {
                id: col
                x: 28; y: 26
                width: parent.width - 56
                spacing: 14
                Rectangle {
                    width: 52; height: 52; radius: 26
                    color: Qt.alpha(root.theme.accent, 0.2)
                    Text { anchors.centerIn: parent; text: "🔒"; font.pixelSize: 24 }
                }
                Text {
                    width: parent.width
                    text: root.w("pk_title", "Your password is needed")
                    color: root.theme.text; font.pixelSize: 20; font.weight: Font.DemiBold; font.family: "Inter"
                    wrapMode: Text.WordWrap
                }
                Text {
                    width: parent.width
                    text: root.flow ? root.flow.message : ""
                    color: Qt.alpha(root.theme.text, 0.75); font.pixelSize: 14; font.family: "Inter"
                    wrapMode: Text.WordWrap
                }
                // whose password: "Password for VISHNU"; a pill for each administrator
                Text {
                    width: parent.width
                    visible: root.flow && root.flow.selectedIdentity
                    text: root.flow && root.flow.selectedIdentity
                          ? root.w("pk_for", "Password for {}").replace("{}", root.flow.selectedIdentity.displayName.split(",")[0] || root.flow.selectedIdentity.string)
                          : ""
                    color: root.theme.text; font.pixelSize: 14; font.weight: Font.DemiBold; font.family: "Inter"
                    wrapMode: Text.WordWrap
                }
                Flow {
                    width: parent.width
                    spacing: 8
                    visible: root.people.length > 1
                    Repeater {
                        model: root.people
                        Rectangle {
                            required property var modelData
                            readonly property bool on: root.flow && root.flow.selectedIdentity === modelData
                            height: 30; radius: 15; width: idT.implicitWidth + 26
                            color: on ? root.theme.accent : Qt.alpha(root.theme.text, idM.containsMouse ? 0.16 : 0.09)
                            Text { id: idT; anchors.centerIn: parent; text: (parent.modelData.displayName.split(",")[0] || parent.modelData.string)
                                   color: parent.on ? "#16121f" : root.theme.text; font.pixelSize: 13; font.family: "Inter" }
                            MouseArea { id: idM; anchors.fill: parent; hoverEnabled: true
                                        onClicked: { if (root.flow) root.flow.selectedIdentity = parent.modelData; err.text = ""; pass.text = ""; pass.forceActiveFocus() } }
                        }
                    }
                }
                Rectangle {
                    id: box
                    width: parent.width; height: 46; radius: 12
                    color: Qt.alpha(root.theme.text, 0.08)
                    border.color: pass.activeFocus ? root.theme.accent : Qt.alpha(root.theme.text, 0.2)
                    TextInput {
                        id: pass
                        anchors.fill: parent; anchors.leftMargin: 16; anchors.rightMargin: 16
                        verticalAlignment: TextInput.AlignVCenter
                        echoMode: root.flow && root.flow.responseVisible ? TextInput.Normal : TextInput.Password
                        passwordCharacter: "•"
                        inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText | Qt.ImhHiddenText | Qt.ImhNoAutoUppercase
                        color: root.theme.text; font.pixelSize: 16; font.family: "Inter"
                        clip: true
                        onAccepted: root.ok()
                        Keys.onEscapePressed: root.cancel()
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: !pass.text.length
                            text: root.w("f_pass", "Password")
                            color: Qt.alpha(root.theme.text, 0.45); font.pixelSize: 16; font.family: "Inter"
                        }
                    }
                    SequentialAnimation {
                        id: shake
                        NumberAnimation { target: box; property: "x"; to: -10; duration: 50 }
                        NumberAnimation { target: box; property: "x"; to: 8; duration: 60 }
                        NumberAnimation { target: box; property: "x"; to: 0; duration: 60 }
                    }
                }
                Text {
                    id: err
                    width: parent.width
                    visible: text.length > 0
                    color: "#ff8a8d"; font.pixelSize: 13; font.family: "Inter"
                    wrapMode: Text.WordWrap
                }
                Row {
                    anchors.right: parent.right
                    spacing: 10
                    Rectangle {
                        width: cancelT.implicitWidth + 36; height: 40; radius: 10
                        color: cm.containsMouse ? Qt.alpha(root.theme.text, 0.16) : Qt.alpha(root.theme.text, 0.09)
                        Text { id: cancelT; anchors.centerIn: parent; text: root.w("pk_cancel", "Cancel"); color: root.theme.text; font.pixelSize: 14; font.family: "Inter" }
                        MouseArea { id: cm; anchors.fill: parent; hoverEnabled: true; onClicked: root.cancel() }
                    }
                    Rectangle {
                        width: okT.implicitWidth + 36; height: 40; radius: 10
                        color: root.theme.accent
                        Text { id: okT; anchors.centerIn: parent; text: root.w("pk_ok", "Allow"); color: "#16121f"; font.pixelSize: 14; font.weight: Font.DemiBold; font.family: "Inter" }
                        MouseArea { anchors.fill: parent; onClicked: root.ok() }
                    }
                }
            }
        }
        Connections {
            target: root.flow
            ignoreUnknownSignals: true
            function onAuthenticationFailed() { err.text = root.w("pk_wrong", "That's not the password. Try again."); pass.text = ""; shake.restart() }
            function onAuthenticationSucceeded() { err.text = "" }
        }
    }

    function ok() {
        if (flow && flow.isResponseRequired) flow.submit(pass.text)
        pass.text = ""
    }
    function cancel() {
        if (flow) flow.cancelAuthenticationRequest()
        err.text = ""
    }
}
