/*
 * Udaya OS lock screen: "Reflection" (design screen 4).
 * The time sits on the horizon and is mirrored in the water; the sun waits at
 * the edge and rises when you unlock.
 *
 * Shown by the Udaya shell on a Wayland session lock (WlSessionLock, see
 * shell.qml), with `standalone: false`, a PAM-driven `auth` (PamAuth.qml) and
 * `userName`. `standalone: true` keeps it usable as a kscreenlocker greeter.
 */
import QtQuick

Item {
    id: root

    // set by the greeter
    property bool locked: false
    property bool viewVisible: false
    property bool suspendToRamSupported: false
    property bool suspendToDiskSupported: false
    signal suspendToRam()
    signal suspendToDisk()

    property string userName: typeof kscreenlocker_userName !== "undefined" ? kscreenlocker_userName : ""
    property var auth: typeof authenticator !== "undefined" ? authenticator : null
    // false inside the Udaya shell: emit unlocked() instead of quitting the greeter
    property bool standalone: true
    signal unlocked()
    function done() { if (standalone) Qt.quit(); else unlocked() }
    property date now: new Date()
    property string message: ""
    property var tr: function (k) { return k }      // words in the user's language (from shell.qml)
    property var loc: Qt.locale()
    property bool h24: false
    property bool unlocking: false
    // the picture behind (Settings > Lock screen, LockBackdrop.qml)
    property string bgStyle: "reflection"
    property var theme: null
    property bool lite: false
    property string wallpaper: ""
    property string photos: ""
    readonly property bool reflection: bgStyle === "reflection" || bgStyle === ""

    // reflection: the time sits on the horizon. Other pictures: a little higher, no mirror.
    readonly property real horizon: height * (reflection ? 0.62 : 0.5)
    readonly property var teDays: ["ఆదివారం", "సోమవారం", "మంగళవారం", "బుధవారం", "గురువారం", "శుక్రవారం", "శనివారం"]
    readonly property var teMonths: ["జనవరి", "ఫిబ్రవరి", "మార్చి", "ఏప్రిల్", "మే", "జూన్", "జూలై", "ఆగస్టు", "సెప్టెంబర్", "అక్టోబర్", "నవంబర్", "డిసెంబర్"]

    Timer { interval: 1000; running: true; repeat: true; onTriggered: root.now = new Date() }

    function tryUnlock() {
        if (!root.locked) { root.done(); return }
        if (!root.auth || root.auth.busy) return       // an empty password is allowed (accounts without one)
        root.message = ""
        root.auth.startAuthenticating()
    }

    Connections {
        target: root.auth
        ignoreUnknownSignals: true
        function onPromptForSecretChanged() { root.auth.respond(password.text) }
        function onSucceeded() { root.unlocking = true; unlockFx.start() }
        function onFailed() {
            root.message = root.tr("lk_wrong")
            password.text = ""
            shake.restart()
            password.forceActiveFocus()
        }
        function onErrorMessageChanged() { if (root.auth.errorMessage) root.message = root.auth.errorMessage }
        function onInfoMessageChanged() { if (root.auth.infoMessage) root.message = root.auth.infoMessage }
    }
    onViewVisibleChanged: if (viewVisible) password.forceActiveFocus()
    // back to the starting state, for the next time the shell locks
    function reset() {
        unlocking = false; message = ""; password.text = ""
        sunBox.y = root.horizon - 60; form.opacity = 1; dawn.opacity = 0
        password.forceActiveFocus()
    }

    LockBackdrop {
        anchors.fill: parent
        visible: !root.reflection
        style: root.bgStyle; theme: root.theme; lite: root.lite
        running: root.viewVisible && !root.reflection
        wallpaper: root.wallpaper; photos: root.photos
    }
    // a soft shade under the clock and the password, so they read on any picture
    Rectangle {
        anchors.fill: parent
        visible: !root.reflection
        gradient: Gradient {
            GradientStop { position: 0.0; color: Qt.rgba(0, 0, 0, 0.0) }
            GradientStop { position: 0.35; color: Qt.rgba(0, 0, 0, 0.18) }
            GradientStop { position: 0.7; color: Qt.rgba(0, 0, 0, 0.3) }
            GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0.1) }
        }
    }

    // ---- sky ---------------------------------------------------------------------
    Rectangle {
        id: sky
        visible: root.reflection
        width: parent.width; height: root.horizon
        gradient: Gradient {
            GradientStop { position: 0.0; color: "#0b0a24" }
            GradientStop { position: 0.45; color: "#2e2158" }
            GradientStop { position: 0.8; color: "#7a3f7c" }
            GradientStop { position: 1.0; color: "#f08a5d" }
        }
    }
    Repeater {
        model: root.reflection ? 70 : 0
        Rectangle {
            required property int index
            readonly property real r1: Math.abs(Math.sin(index * 12.9898) * 43758.5453) % 1
            readonly property real r2: Math.abs(Math.sin(index * 78.233) * 12543.123) % 1
            x: r1 * root.width; y: r2 * root.horizon * 0.55
            width: 1.5 + (index % 3) * 0.5; height: width; radius: width / 2
            color: "white"
            opacity: 0.25 + 0.5 * ((index * 7) % 10) / 10
        }
    }
    // faint arc the sun travels on
    Canvas {
        visible: root.reflection
        anchors.fill: parent
        onPaint: {
            const g = getContext("2d"); g.reset()
            g.setLineDash([3, 9]); g.strokeStyle = "rgba(255,220,190,0.18)"; g.lineWidth = 1.2
            g.beginPath(); g.ellipse(width * 0.14, root.horizon - height * 0.5, width * 0.72, height, 0, Math.PI, 0); g.stroke()
        }
    }

    // ---- water --------------------------------------------------------------------
    Rectangle {
        visible: root.reflection
        y: root.horizon
        width: parent.width; height: parent.height - root.horizon
        gradient: Gradient {
            GradientStop { position: 0.0; color: "#c9705e" }
            GradientStop { position: 0.12; color: "#6e3a6c" }
            GradientStop { position: 0.6; color: "#241a46" }
            GradientStop { position: 1.0; color: "#0b0a24" }
        }
    }

    // ---- the sun at the edge of the world ------------------------------------------------
    Item {
        id: sunBox
        visible: root.reflection
        x: root.width * 0.14 - 60
        y: root.horizon - 60
        width: 120; height: 120
        Canvas {            // soft glow
            anchors.centerIn: parent
            width: 360; height: 360
            onPaint: {
                const g = getContext("2d"); g.reset()
                const r = g.createRadialGradient(180, 180, 40, 180, 180, 180)
                r.addColorStop(0, "rgba(255,214,150,0.55)"); r.addColorStop(0.4, "rgba(255,190,130,0.2)"); r.addColorStop(1, "rgba(255,190,130,0)")
                g.fillStyle = r; g.fillRect(0, 0, 360, 360)
            }
            SequentialAnimation on scale {
                running: root.reflection && !root.lite
                loops: Animation.Infinite
                NumberAnimation { from: 0.9; to: 1.08; duration: 3000; easing.type: Easing.InOutSine }
                NumberAnimation { from: 1.08; to: 0.9; duration: 3000; easing.type: Easing.InOutSine }
            }
        }
        Rectangle {
            anchors.centerIn: parent
            width: 120; height: 120; radius: 60
            gradient: Gradient {
                GradientStop { position: 0; color: "#fff3dc" }
                GradientStop { position: 1; color: "#ffc26b" }
            }
        }
    }
    // the water covers the lower half of the sun
    Rectangle {
        visible: root.reflection
        y: root.horizon; width: parent.width; height: 70
        gradient: Gradient {
            GradientStop { position: 0.0; color: "#e7a27a" }
            GradientStop { position: 1.0; color: "#00e7a27a" }
        }
        opacity: 0.85
    }
    Repeater {        // the sun's broken reflection
        model: root.reflection ? 7 : 0
        Rectangle {
            required property int index
            x: root.width * 0.14 - width / 2
            y: root.horizon + 10 + index * 12
            width: 110 - index * 12; height: 3; radius: 1.5
            color: "#ffe4b8"; opacity: 0.6 - index * 0.07
            SequentialAnimation on x {
                loops: Animation.Infinite
                NumberAnimation { to: root.width * 0.14 - width / 2 + 6; duration: 1500 + index * 120; easing.type: Easing.InOutSine }
                NumberAnimation { to: root.width * 0.14 - width / 2 - 6; duration: 1500 + index * 120; easing.type: Easing.InOutSine }
            }
        }
    }
    Text {
        x: root.width * 0.14 - 70; y: root.horizon - 14 - 18
        text: root.tr("sunrise"); color: Qt.rgba(1, 0.94, 0.89, 0.5); font.family: "Inter"; font.pixelSize: 12
        visible: false
    }

    // ---- date, and the time on the horizon with its reflection -----------------------------
    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.horizon - clock.height - 34
        text: root.loc.toString(root.now, "dddd, d MMMM")
        color: "#fff5eb"
        font.family: "Inter"; font.pixelSize: 22; font.weight: Font.Medium
    }
    Text {
        id: clock
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.horizon - height + font.pixelSize * 0.18
        text: Qt.formatTime(root.now, root.h24 ? "HH:mm" : "h:mm")
        color: "#fff8f0"
        font.family: "Inter"; font.pixelSize: Math.min(root.height * 0.22, 240); font.weight: Font.Light
        font.letterSpacing: -4
        style: root.reflection ? Text.Normal : Text.Raised; styleColor: Qt.rgba(0, 0, 0, 0.25)
    }
    Item {
        visible: root.reflection
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.horizon + 4
        width: clock.width; height: clock.height * 0.75
        clip: true
        opacity: 0.3
        Text {
            text: clock.text; color: clock.color; font: clock.font
            transform: Scale { origin.y: clock.height / 2; yScale: -1 }
            y: -clock.font.pixelSize * 0.18 + 6
        }
    }
    Repeater {    // ripples across the water, under the reflection
        model: root.reflection ? 7 : 0
        Rectangle {
            required property int index
            y: root.horizon + 18 + index * 20
            width: root.width; height: 1.5
            color: "#ffd7b0"; opacity: 0.08 - index * 0.008
        }
    }

    // ---- password -------------------------------------------------------------------------
    Column {
        id: form
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.horizon + (root.reflection ? clock.height * 0.75 + 30 : 44)
        spacing: 12
        transform: Translate { id: shakeX; x: 0 }

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 10
            Rectangle {
                width: 46; height: 46; radius: 23
                color: "#ff8a4c"
                Text {
                    anchors.centerIn: parent
                    text: root.userName.split(/\s+/).map(w => w.charAt(0)).join("").slice(0, 2).toUpperCase()
                    color: "#1a1430"; font.family: "Inter"; font.pixelSize: 16; font.weight: Font.Bold
                }
            }
            Rectangle {
                width: 340; height: 46; radius: 23
                color: Qt.rgba(1, 0.97, 0.93, 0.12)
                border.color: password.activeFocus ? "#ffb347" : Qt.rgba(1, 0.86, 0.75, 0.3)
                TextInput {
                    id: password
                    x: 18; width: parent.width - 66
                    anchors.verticalCenter: parent.verticalCenter
                    echoMode: TextInput.Password
                    passwordCharacter: "•"
                    color: "#fff5eb"; font.family: "Inter"; font.pixelSize: 16
                    focus: true
                    enabled: !root.auth || !root.auth.busy
                    clip: true
                    Keys.onReturnPressed: root.tryUnlock()
                    Keys.onEnterPressed: root.tryUnlock()
                    Keys.onEscapePressed: { text = ""; root.message = "" }
                    Text {
                        visible: !password.text
                        text: (root.userName ? root.userName.split(" ")[0] + ", " : "") + root.tr("lk_type")
                        color: Qt.rgba(1, 0.94, 0.89, 0.55); font: password.font
                    }
                }
                Rectangle {
                    anchors.right: parent.right; anchors.rightMargin: 6; anchors.verticalCenter: parent.verticalCenter
                    width: 34; height: 34; radius: 17
                    color: "#ff8a4c"
                    Text { anchors.centerIn: parent; text: "↑"; color: "#1a1430"; font.pixelSize: 18; font.weight: Font.Bold }
                    MouseArea { anchors.fill: parent; onClicked: root.tryUnlock() }
                }
            }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.message || (root.auth && root.auth.busy ? root.tr("lk_checking") : root.tr("lk_motto"))
            color: root.message ? "#ffb3a7" : Qt.rgba(1, 0.94, 0.89, 0.6)
            font.family: "Inter"; font.pixelSize: 13
        }
    }

    // sleep, bottom right
    Rectangle {
        visible: root.suspendToRamSupported
        anchors.right: parent.right; anchors.bottom: parent.bottom; anchors.margins: 28
        width: sleepT.implicitWidth + 28; height: 38; radius: 19
        color: Qt.rgba(1, 0.97, 0.93, 0.08)
        border.color: Qt.rgba(1, 0.86, 0.75, 0.22)
        Text { id: sleepT; anchors.centerIn: parent; text: "☾  " + root.tr("lk_sleep"); color: "#fff5eb"; font.family: "Inter"; font.pixelSize: 13 }
        MouseArea { anchors.fill: parent; onClicked: root.suspendToRam() }
    }

    // any input during the grace period unlocks straight away
    MouseArea {
        anchors.fill: parent
        z: -1
        onClicked: { if (!root.locked) root.done(); else password.forceActiveFocus() }
    }

    // ---- wrong password / unlock ------------------------------------------------------------
    SequentialAnimation {
        id: shake
        NumberAnimation { target: shakeX; property: "x"; to: -14; duration: 60 }
        NumberAnimation { target: shakeX; property: "x"; to: 12; duration: 70 }
        NumberAnimation { target: shakeX; property: "x"; to: -8; duration: 70 }
        NumberAnimation { target: shakeX; property: "x"; to: 5; duration: 60 }
        NumberAnimation { target: shakeX; property: "x"; to: 0; duration: 60 }
    }
    Rectangle {
        id: dawn
        anchors.fill: parent
        color: "#ffe2b8"
        opacity: 0
    }
    SequentialAnimation {
        id: unlockFx
        ParallelAnimation {
            NumberAnimation { target: sunBox; property: "y"; to: root.horizon * 0.35; duration: 550; easing.type: Easing.OutCubic }
            NumberAnimation { target: form; property: "opacity"; to: 0; duration: 250 }
            SequentialAnimation {
                PauseAnimation { duration: 250 }
                NumberAnimation { target: dawn; property: "opacity"; to: 0.85; duration: 300 }
            }
        }
        ScriptAction { script: root.done() }
    }
}
