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
        if (root.waitLeft > 0) return
        if (!root.auth || root.auth.busy) return       // an empty password is allowed (accounts without one)
        root.message = ""
        root.auth.startAuthenticating()
    }

    Connections {
        target: root.auth
        ignoreUnknownSignals: true
        function onPromptForSecretChanged() { root.auth.respond(password.text) }
        function onSucceeded() { root.fails = 0; root.waitLeft = 0; root.unlocking = true; unlockFx.start() }
        function onFailed() {
            root.fails++
            root.message = root.tr("lk_wrong")
            if (root.fails >= 5) { root.fails = 0; root.waitLeft = Math.max(root.waitLeft, 60) }
            if (root.waitLeft > 0) root.message = root.tr("lk_toomany").replace("{n}", root.waitLeft)
            password.text = ""
            shake.restart()
            password.forceActiveFocus()
        }
        // the system's own "account is locked" (English): say it our way, with the wait
        function onErrorMessageChanged() {
            const m = root.auth.errorMessage
            if (!m) return
            const left = /(\d+)\s*minute/.exec(m)
            if (/locked/i.test(m)) { root.waitLeft = Math.max(root.waitLeft, left ? parseInt(left[1]) * 60 : 60); root.message = root.tr("lk_toomany").replace("{n}", root.waitLeft) }
            else root.message = m
        }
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
        id: scene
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
            GradientStop { position: 0.0; color: Qt.rgba(0, 0, 0, 0.22) }
            GradientStop { position: 0.4; color: Qt.rgba(0, 0, 0, 0.04) }
            GradientStop { position: 0.7; color: Qt.rgba(0, 0, 0, 0.06) }
            GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0.32) }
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

    // ---- date and time ---------------------------------------------------------------------
    // Reflection: the time sits on the horizon, mirrored in the water.
    // Every other picture (the default, "tahoe"): like a Mac on macOS Tahoe: the date and a
    // large bold clock at the top, you and the password at the bottom.
    readonly property bool tahoe: !reflection
    property real introY: 0
    Text {
        id: dateT
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.tahoe ? root.height * 0.075 + root.introY : root.horizon - clock.height - 34
        text: root.loc.toString(root.now, "dddd, d MMMM")
        color: root.tahoe ? Qt.rgba(1, 1, 1, 0.92) : "#fff5eb"
        font.family: "Inter"; font.pixelSize: root.tahoe ? Math.max(20, root.height * 0.026) : 22
        font.weight: root.tahoe ? Font.DemiBold : Font.Medium
        style: root.tahoe ? Text.Raised : Text.Normal; styleColor: Qt.rgba(0, 0, 0, 0.18)
    }
    Item {
        id: clockBox
        anchors.horizontalCenter: parent.horizontalCenter
        width: clock.width; height: clock.height
        y: root.tahoe ? dateT.y + dateT.height - clock.font.pixelSize * 0.1
                      : root.horizon - height + clock.font.pixelSize * 0.18
        // Tahoe: big bold numbers of frosted glass: a soft shadow under, a bright edge on top
        Text {
            visible: root.tahoe
            x: 0; y: 3
            text: clock.text; font: clock.font
            color: Qt.rgba(0, 0, 0, 0.16)
        }
        Text {
            id: clock
            text: Qt.formatTime(root.now, root.h24 ? "HH:mm" : "h:mm")
            color: root.tahoe ? Qt.rgba(1, 1, 1, 0.86) : "#fff8f0"
            font.family: "Inter"
            font.pixelSize: root.tahoe ? Math.min(root.height * 0.25, 290) : Math.min(root.height * 0.22, 240)
            font.weight: root.tahoe ? Font.Bold : Font.Light
            font.letterSpacing: root.tahoe ? -Math.min(root.height * 0.25, 290) * 0.03 : -4
        }
        Item {      // the glass edge: the top of the numbers a little brighter
            visible: root.tahoe
            width: clock.width; height: clock.height * 0.42
            clip: true
            Text { text: clock.text; font: clock.font; color: Qt.rgba(1, 1, 1, 0.16) }
        }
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

    // ---- notifications that came while locked, like a Mac -------------------------------------
    property var notes: []            // [{ key, app, summary, body, iconUrl }]
    property string previews: "unlocked"   // always | unlocked (no content until unlocked) | never
    property int usbWaiting: 0
    Column {
        visible: root.previews !== "never" && root.notes.length > 0 && !root.unlocking
        anchors.horizontalCenter: parent.horizontalCenter
        width: Math.min(380, root.width - 40)
        y: root.tahoe ? clockBox.y + clockBox.height + 18 : 40
        spacing: 8
        Repeater {
            model: root.notes
            Rectangle {
                required property var modelData
                width: parent.width; height: 62; radius: 18
                color: Qt.rgba(0.12, 0.1, 0.16, 0.42)
                border.color: Qt.rgba(1, 1, 1, 0.2)
                Image {
                    id: nIcon
                    x: 12; anchors.verticalCenter: parent.verticalCenter
                    width: 34; height: 34; sourceSize: Qt.size(68, 68)
                    source: modelData.iconUrl || ""
                    visible: status === Image.Ready
                }
                Rectangle { visible: !nIcon.visible; x: 12; anchors.verticalCenter: parent.verticalCenter
                            width: 34; height: 34; radius: 9; color: Qt.rgba(1, 1, 1, 0.22)
                            Text { anchors.centerIn: parent; text: (modelData.app || "?").charAt(0).toUpperCase(); color: "white"
                                   font.family: "Inter"; font.pixelSize: 16; font.weight: Font.DemiBold } }
                Column {
                    x: 56; width: parent.width - 68; anchors.verticalCenter: parent.verticalCenter; spacing: 2
                    Text { width: parent.width; elide: Text.ElideRight; color: "white"; font.family: "Inter"; font.pixelSize: 13; font.weight: Font.DemiBold
                           text: root.previews === "always" ? (modelData.summary || modelData.app) : (modelData.app || root.tr("lk_note")) }
                    Text { width: parent.width; elide: Text.ElideRight; color: Qt.rgba(1, 1, 1, 0.78); font.family: "Inter"; font.pixelSize: 12
                           text: root.previews === "always" ? (modelData.body || modelData.app || "").replace(/<[^>]*>/g, "") : root.tr("lk_note") }
                }
            }
        }
    }
    // a USB device was plugged in while locked: it waits until you unlock (/usr/lib/udaya/usb-gate)
    Rectangle {
        visible: root.usbWaiting > 0 && !root.unlocking
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom; anchors.bottomMargin: 30
        width: usbT.implicitWidth + 30; height: 36; radius: 18
        color: Qt.rgba(1, 1, 1, 0.14); border.color: Qt.rgba(1, 1, 1, 0.22)
        Text { id: usbT; anchors.centerIn: parent; color: "white"; font.family: "Inter"; font.pixelSize: 13
               text: "🔌  " + root.tr("lk_usb_wait") }
    }

    // ---- too many wrong passwords: wait a minute (the system's own rule: /etc/security/faillock.conf)
    property int fails: 0
    property int waitLeft: 0
    Timer {
        id: waitTick; interval: 1000; repeat: true
        running: root.waitLeft > 0
        onTriggered: {
            root.waitLeft--
            root.message = root.waitLeft > 0 ? root.tr("lk_toomany").replace("{n}", root.waitLeft) : ""
            if (root.waitLeft === 0) password.forceActiveFocus()
        }
    }

    // ---- you and the password -----------------------------------------------------------------
    property string face: ""          // file:// of ~/.face, if there is a picture
    Column {
        id: form
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.tahoe ? root.height - implicitHeight - root.height * 0.075 - root.introY
                      : root.horizon + clock.height * 0.75 + 26
        spacing: root.tahoe ? 10 : 8
        transform: Translate { id: shakeX; x: 0 }

        // the round picture (or initials on glass)
        Item {
            visible: root.tahoe
            anchors.horizontalCenter: parent.horizontalCenter
            width: 76; height: 76
            Rectangle {
                anchors.fill: parent; radius: width / 2
                color: Qt.rgba(1, 1, 1, 0.18); border.color: Qt.rgba(1, 1, 1, 0.35)
                Text {
                    anchors.centerIn: parent
                    visible: !facePic.ready
                    text: root.userName.split(/\s+/).map(w => w.charAt(0)).join("").slice(0, 2).toUpperCase()
                    color: "white"; font.family: "Inter"; font.pixelSize: 26; font.weight: Font.DemiBold
                }
            }
            RoundImage { id: facePic; anchors.fill: parent; anchors.margins: 1; radius: width / 2; source: root.face }
        }
        Text {
            visible: root.tahoe
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.userName
            color: "white"; font.family: "Inter"; font.pixelSize: 17; font.weight: Font.DemiBold
            style: Text.Raised; styleColor: Qt.rgba(0, 0, 0, 0.2)
            bottomPadding: 2
        }
        // the password: a frosted pill; the arrow shows once you type
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            width: root.tahoe ? 250 : 320; height: 38; radius: 19
            color: Qt.rgba(1, 1, 1, password.activeFocus ? 0.22 : 0.16)
            border.color: Qt.rgba(1, 1, 1, password.activeFocus ? 0.45 : 0.28)
            Behavior on color { ColorAnimation { duration: 150 } }
            TextInput {
                id: password
                x: 16; width: parent.width - 52
                anchors.verticalCenter: parent.verticalCenter
                echoMode: TextInput.Password
                passwordCharacter: "●"
                color: "white"; font.family: "Inter"; font.pixelSize: 14; font.letterSpacing: 1
                focus: true
                enabled: (!root.auth || !root.auth.busy) && root.waitLeft === 0
                clip: true
                Keys.onReturnPressed: root.tryUnlock()
                Keys.onEnterPressed: root.tryUnlock()
                Keys.onEscapePressed: { text = ""; root.message = "" }
                Text {
                    visible: !password.text
                    text: root.tr("lk_enterpw")
                    color: Qt.rgba(1, 1, 1, 0.6); font.family: "Inter"; font.pixelSize: 14
                }
            }
            Rectangle {
                anchors.right: parent.right; anchors.rightMargin: 5; anchors.verticalCenter: parent.verticalCenter
                width: 28; height: 28; radius: 14
                opacity: password.text || (root.auth && root.auth.busy) ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 150 } }
                color: Qt.rgba(1, 1, 1, goM.containsMouse ? 0.38 : 0.26)
                Text { anchors.centerIn: parent; text: root.auth && root.auth.busy ? "…" : "→"; color: "white"; font.pixelSize: 15; font.weight: Font.Bold }
                MouseArea { id: goM; anchors.fill: parent; hoverEnabled: true; onClicked: root.tryUnlock() }
            }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.message || (root.auth && root.auth.busy ? root.tr("lk_checking") : root.tahoe ? root.tr("lk_hint") : root.tr("lk_motto"))
            color: root.message ? "#ffd0c8" : Qt.rgba(1, 1, 1, 0.65)
            font.family: "Inter"; font.pixelSize: 12
            style: Text.Raised; styleColor: Qt.rgba(0, 0, 0, 0.2)
        }
    }

    // arriving: the clock comes down into place and the rest fades in, like a Mac waking
    ParallelAnimation {
        id: introFx
        NumberAnimation { target: root; property: "introY"; from: -28; to: 0; duration: 520; easing.type: Easing.OutCubic }
        NumberAnimation { targets: [dateT, clockBox, form]; property: "opacity"; from: 0; to: 1; duration: 420; easing.type: Easing.OutCubic }
    }
    Component.onCompleted: if (tahoe && !lite) introFx.start()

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

    // Switch user, bottom left (only when someone else has an account here)
    property bool others: false
    signal switchUser()
    Rectangle {
        visible: root.others && root.standalone === false
        anchors.left: parent.left; anchors.bottom: parent.bottom; anchors.margins: 28
        width: swT.implicitWidth + 28; height: 38; radius: 19
        color: swM.containsMouse ? Qt.rgba(1, 0.97, 0.93, 0.16) : Qt.rgba(1, 0.97, 0.93, 0.08)
        border.color: Qt.rgba(1, 0.86, 0.75, 0.22)
        // the login screen takes a few seconds to start the first time: say so, and don't start it twice
        property bool opening: false
        Timer { id: swWait; interval: 12000; onTriggered: parent.opening = false }
        Text { id: swT; anchors.centerIn: parent; color: "#fff5eb"; font.family: "Inter"; font.pixelSize: 13
               text: parent.opening ? "⏳  " + root.tr("pw_opening") : "👥  " + root.tr("pw_switch") }
        MouseArea { id: swM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: { if (parent.opening) return; parent.opening = true; swWait.restart(); root.switchUser() } }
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
            // reflection: the sun rises into a warm flash
            NumberAnimation { target: sunBox; property: "y"; to: root.horizon * 0.35; duration: root.tahoe ? 0 : 550; easing.type: Easing.OutCubic }
            NumberAnimation { target: form; property: "opacity"; to: 0; duration: 220 }
            SequentialAnimation {
                PauseAnimation { duration: root.tahoe ? 0 : 250 }
                NumberAnimation { target: dawn; property: "opacity"; to: root.tahoe ? 0 : 0.85; duration: root.tahoe ? 0 : 300 }
            }
            // Tahoe: the clock lifts away and everything opens out to the desktop
            NumberAnimation { target: root; property: "introY"; to: root.tahoe ? -40 : 0; duration: 380; easing.type: Easing.InCubic }
            NumberAnimation { targets: root.tahoe ? [dateT, clockBox] : []; property: "opacity"; to: 0; duration: 340 }
            NumberAnimation { target: scene; property: "scale"; to: root.tahoe ? 1.08 : 1; duration: 420; easing.type: Easing.InCubic }
            NumberAnimation { target: scene; property: "opacity"; to: root.tahoe ? 0 : 1; duration: 420; easing.type: Easing.InCubic }
        }
        ScriptAction { script: root.done() }
    }
}
