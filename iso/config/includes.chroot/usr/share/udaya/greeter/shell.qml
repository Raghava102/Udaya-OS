// Udaya OS login screen: our own greeter for greetd (no SDDM).
// Runs inside a small Hyprland as the greeter user: /usr/lib/udaya/greeter.
// Same look as the Udaya lock screen. Words come from /etc/udaya/greeter.json
// (the installer writes them in the user's language).
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Greetd

ShellRoot {
    id: root
    property var words: ({})
    property var users: []           // [{login, name}]
    property int userIndex: 0
    property string message: ""
    property bool busy: false
    property string pending: ""
    property date now: new Date()
    readonly property var user: users.length ? users[Math.min(userIndex, users.length - 1)] : { login: "", name: "" }
    readonly property bool preview: !Greetd.available      // CI pictures: no greetd there
    function w(k, en) { return words[k] || en }

    Timer { interval: 1000; running: true; repeat: true; onTriggered: root.now = new Date() }

    FileView {
        path: "/etc/udaya/greeter.json"; printErrors: false
        onLoaded: { try { root.words = JSON.parse(text()) } catch (e) {} }
    }
    FileView {
        // someone added in Settings while this screen was already open shows up straight away
        path: "/etc/passwd"; watchChanges: true; onFileChanged: reload()
        onLoaded: {
            const out = []
            for (const line of text().split("\n")) {
                const f = line.split(":")
                if (f.length < 7) continue
                const uid = parseInt(f[2])
                if (uid < 1000 || uid >= 60000 || /(nologin|false)$/.test(f[6])) continue
                out.push({ login: f[0], name: (f[4] || "").split(",")[0] || f[0] })
            }
            root.users = out.length ? out : [{ login: "udaya", name: "Udaya" }]
        }
    }
    FileView {      // the last person who logged in comes first
        path: "/var/cache/udaya-greeter/last"; printErrors: false
        onLoaded: {
            const last = text().trim()
            const i = root.users.findIndex(u => u.login === last)
            if (i >= 0) root.userIndex = i
        }
    }

    // Switch user: the person asked for comes first (/usr/lib/udaya/switch-user writes it)
    FileView {
        path: "/run/udaya/switch-to"; printErrors: false
        onLoaded: {
            const want = text().trim()
            const i = root.users.findIndex(u => u.login === want)
            if (i >= 0) root.userIndex = i
        }
    }
    // who is signed in already: picking them goes back to their screen (their lock screen asks)
    property var signedIn: []
    Process {
        id: whoProbe
        command: ["/usr/lib/udaya/signed-in"]
        running: true
        stdout: StdioCollector { onStreamFinished: root.signedIn = text.split("\n").filter(l => l.length) }
    }
    Timer { interval: 4000; running: true; repeat: true; onTriggered: whoProbe.running = true }
    readonly property bool userIsIn: signedIn.indexOf(user.login) >= 0
    // pkexec refuses to run for an account whose shell isn't a real one (the greeter's is nologin)
    function goBack() {
        root.message = root.w("opening", "Opening…")
        Quickshell.execDetached(["env", "SHELL=/bin/sh", "pkexec", "/usr/lib/udaya/switch-user", user.login])
    }

    // after 5 wrong passwords that account waits a minute (/etc/security/faillock.conf)
    property var fails: ({})
    property int waitLeft: 0
    Timer { interval: 1000; repeat: true; running: root.waitLeft > 0
            onTriggered: { root.waitLeft--; root.message = root.waitLeft > 0 ? root.w("toomany", "Too many tries. Try again in {n} s").replace("{n}", root.waitLeft) : "" } }
    onUserIndexChanged: { waitLeft = 0; message = "" }

    function login(pass) {
        if (busy || !user.login || waitLeft > 0) return
        if (userIsIn && !preview) { goBack(); return }
        message = ""
        if (preview) { message = w("wrong", "That's not it. Try again."); return }
        busy = true
        pending = pass
        Greetd.createSession(user.login)
    }
    Connections {
        target: Greetd
        function onAuthMessage(msg, error, responseRequired, echoResponse) {
            if (responseRequired) {
                Greetd.respond(root.pending)
                root.pending = ""
            } else if (error) {
                if (/locked/i.test(msg)) {
                    const left = /(\d+)\s*minute/.exec(msg)
                    root.waitLeft = left ? parseInt(left[1]) * 60 : 60
                    root.message = root.w("toomany", "Too many tries. Try again in {n} s").replace("{n}", root.waitLeft)
                } else root.message = msg
            }
        }
        function onAuthFailure(msg) {
            root.busy = false
            const f = (root.fails[root.user.login] || 0) + 1
            root.fails[root.user.login] = f >= 5 ? 0 : f
            if (f >= 5) root.waitLeft = Math.max(root.waitLeft, 60)
            root.message = root.waitLeft > 0 ? root.w("toomany", "Too many tries. Try again in {n} s").replace("{n}", root.waitLeft)
                                             : root.w("wrong", "That's not it. Try again.")
            Greetd.cancelSession()
            root.failed()
        }
        function onError(err) {
            root.busy = false
            root.message = err
            Greetd.cancelSession()
        }
        function onReadyToLaunch() {
            lastWriter.command = ["sh", "-c", "mkdir -p /var/cache/udaya-greeter 2>/dev/null; printf %s \"$0\" > /var/cache/udaya-greeter/last 2>/dev/null; true", root.user.login]
            lastWriter.running = true
            Greetd.launch(["/usr/lib/udaya/session"], [], true)
        }
    }
    signal failed()
    Process { id: lastWriter }

    Variants {
        model: Quickshell.screens
        PanelWindow {
            id: win
            required property var modelData
            screen: modelData
            readonly property bool main: modelData === Quickshell.screens[0]
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Top
            WlrLayershell.namespace: "udaya-greeter"
            WlrLayershell.keyboardFocus: main ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
            color: "#0b0a24"

            Image {
                anchors.fill: parent
                source: "file:///usr/share/wallpapers/Udaya/contents/images/1920x1080.png"
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
            }
            Rectangle {
                anchors.fill: parent
                gradient: Gradient {
                    GradientStop { position: 0.0; color: "#990b0a24" }
                    GradientStop { position: 0.6; color: "#552e2158" }
                    GradientStop { position: 1.0; color: "#cc0b0a24" }
                }
            }

            Column {
                anchors.horizontalCenter: parent.horizontalCenter
                y: parent.height * 0.16
                spacing: 6
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: Qt.formatTime(root.now, "h:mm")
                    color: "#fff5eb"; font.pixelSize: Math.min(112, win.height * 0.12); font.weight: Font.Light; font.family: "Inter"
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: Qt.locale(root.words.locale || "en_IN").toString(root.now, "dddd, d MMMM")
                    color: "#ffd9b8"; font.pixelSize: 22; font.family: "Inter"
                }
            }

            Item {
                visible: win.main
                width: Math.min(380, win.width - 60); height: 260
                anchors.horizontalCenter: parent.horizontalCenter
                y: parent.height * 0.48

                Column {
                    width: parent.width
                    spacing: 16
                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: 84; height: 84; radius: 42
                        gradient: Gradient {
                            GradientStop { position: 0.0; color: "#ffb347" }
                            GradientStop { position: 1.0; color: "#ff6b4a" }
                        }
                        Text {
                            anchors.centerIn: parent
                            text: root.user.name.length ? root.user.name.charAt(0).toUpperCase() : "U"
                            color: "#2a1640"; font.pixelSize: 38; font.weight: Font.DemiBold; font.family: "Inter"
                        }
                    }
                    Row {        // name; with more than one account, arrows to switch
                        anchors.horizontalCenter: parent.horizontalCenter
                        spacing: 14
                        Text {
                            visible: root.users.length > 1
                            text: "‹"; color: "#ccffffff"; font.pixelSize: 26
                            MouseArea { anchors.fill: parent; anchors.margins: -10; cursorShape: Qt.PointingHandCursor
                                        onClicked: root.userIndex = (root.userIndex + root.users.length - 1) % root.users.length }
                        }
                        Text {
                            text: root.user.name
                            color: "#fff5eb"; font.pixelSize: 24; font.weight: Font.Medium; font.family: "Inter"
                        }
                        Text {
                            visible: root.users.length > 1
                            text: "›"; color: "#ccffffff"; font.pixelSize: 26
                            MouseArea { anchors.fill: parent; anchors.margins: -10; cursorShape: Qt.PointingHandCursor
                                        onClicked: root.userIndex = (root.userIndex + 1) % root.users.length }
                        }
                    }
                    Text {      // already signed in: no password here, their own screen asks
                        visible: root.userIsIn
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: root.w("signedin", "Signed in · their apps are still open")
                        color: "#ccffffff"; font.pixelSize: 14; font.family: "Inter"
                    }
                    Rectangle {
                        id: box
                        visible: !root.userIsIn
                        width: parent.width; height: 52; radius: 26
                        color: "#33ffffff"
                        border.color: pass.activeFocus ? "#ff8a4c" : "#55ffffff"; border.width: 1.5
                        TextInput {
                            id: pass
                            anchors.fill: parent
                            anchors.leftMargin: 24; anchors.rightMargin: 60
                            verticalAlignment: TextInput.AlignVCenter
                            echoMode: TextInput.Password
                            passwordCharacter: "•"
                            color: "#fff5eb"; font.pixelSize: 18; font.family: "Inter"
                            focus: win.main
                            clip: true
                            enabled: !root.busy && root.waitLeft === 0
                            onAccepted: root.login(text)
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                visible: !pass.text.length
                                text: root.w("password", "Password")
                                color: "#aaffffff"; font.pixelSize: 18; font.family: "Inter"
                            }
                        }
                        Rectangle {
                            width: 40; height: 40; radius: 20
                            anchors.right: parent.right; anchors.rightMargin: 6
                            anchors.verticalCenter: parent.verticalCenter
                            color: goMouse.containsMouse ? "#ffb347" : "#ff8a4c"
                            Text { anchors.centerIn: parent; text: root.busy ? "…" : "→"; color: "#2a1640"; font.pixelSize: 22; font.bold: true }
                            MouseArea { id: goMouse; anchors.fill: parent; hoverEnabled: true; onClicked: root.login(pass.text) }
                        }
                        SequentialAnimation {
                            id: shake
                            NumberAnimation { target: box; property: "x"; to: -14; duration: 50 }
                            NumberAnimation { target: box; property: "x"; to: 12; duration: 60 }
                            NumberAnimation { target: box; property: "x"; to: -8; duration: 60 }
                            NumberAnimation { target: box; property: "x"; to: 0; duration: 60 }
                        }
                        Connections { target: root; function onFailed() { pass.text = ""; shake.restart(); pass.forceActiveFocus() } }
                    }
                    Rectangle {     // a signed-in person: one button back to their screen
                        visible: root.userIsIn
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: backT.implicitWidth + 48; height: 46; radius: 23
                        color: backM.containsMouse ? "#ffb347" : "#ff8a4c"
                        Text { id: backT; anchors.centerIn: parent; text: root.w("goback", "Go to their screen") + "  →"
                               color: "#2a1640"; font.pixelSize: 16; font.weight: Font.DemiBold; font.family: "Inter" }
                        MouseArea { id: backM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.goBack() }
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: root.message || " "
                        color: "#ffb3a0"; font.pixelSize: 15; font.family: "Inter"
                    }
                }
            }

            Row {           // everyone on this computer: click a picture to pick them
                visible: win.main && root.users.length > 1
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom; anchors.bottomMargin: 34
                spacing: 26
                Repeater {
                    model: root.users
                    Column {
                        required property var modelData
                        required property int index
                        readonly property bool picked: index === root.userIndex
                        spacing: 6
                        opacity: picked ? 1 : pickM.containsMouse ? 0.95 : 0.7
                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: 52; height: 52; radius: 26
                            border.width: parent.picked ? 2.5 : 0; border.color: "#fff5eb"
                            gradient: Gradient {
                                GradientStop { position: 0.0; color: "#ffb347" }
                                GradientStop { position: 1.0; color: "#ff6b4a" }
                            }
                            Text { anchors.centerIn: parent; text: modelData.name.charAt(0).toUpperCase()
                                   color: "#2a1640"; font.pixelSize: 22; font.weight: Font.DemiBold; font.family: "Inter" }
                            Rectangle {     // signed in: a small green dot
                                visible: root.signedIn.indexOf(modelData.login) >= 0
                                width: 14; height: 14; radius: 7; color: "#30d158"; border.color: "#0b0a24"; border.width: 2
                                anchors.right: parent.right; anchors.bottom: parent.bottom
                            }
                            MouseArea { id: pickM; anchors.fill: parent; anchors.margins: -8; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                        onClicked: { root.userIndex = index; root.message = "" } }
                        }
                        Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.name
                               color: "#fff5eb"; font.pixelSize: 13; font.family: "Inter"; font.weight: parent.picked ? Font.DemiBold : Font.Normal }
                    }
                }
            }
            Row {
                visible: win.main
                anchors.right: parent.right; anchors.bottom: parent.bottom; anchors.margins: 28
                spacing: 22
                Repeater {
                    model: [ { label: root.w("restart", "Restart"), cmd: ["systemctl", "reboot"] },
                             { label: root.w("shutdown", "Shut down"), cmd: ["systemctl", "poweroff"] } ]
                    Text {
                        required property var modelData
                        text: modelData.label
                        color: pm.containsMouse ? "#fff5eb" : "#bbffffff"; font.pixelSize: 16; font.family: "Inter"
                        MouseArea { id: pm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: Quickshell.execDetached(modelData.cmd) }
                    }
                }
            }
            Text {
                visible: win.main
                anchors.left: parent.left; anchors.bottom: parent.bottom; anchors.margins: 28
                text: "Udaya OS"
                color: "#99ffffff"; font.pixelSize: 16; font.family: "Inter"; font.weight: Font.Medium
            }
        }
    }
}
