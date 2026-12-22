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

    // ---- your clock and animations (Settings > Lock screen > Customize, ~/.config/udaya/lock-clock.json)
    property var look: ({})
    function lk(k, d) { return root.look && root.look[k] !== undefined ? root.look[k] : d }
    readonly property string fontKey: lk("font", "glass")
    readonly property var fontFace: ({ glass: ["Inter", 700], thin: ["Inter", 200], serif: ["Noto Serif", 600],
                                       round: ["Comfortaa", 700], mono: ["JetBrains Mono", 600], tall: ["DejaVu Sans Condensed", 700] })[fontKey] || ["Inter", 700]
    readonly property int clockWeight: lk("weight", fontFace[1])
    readonly property real clockScale: Math.max(0.4, Math.min(1.15, lk("size", 100) / 100))
    readonly property string clockColorKey: lk("color", "glass")
    readonly property color clockColor: ({ glass: Qt.rgba(1, 1, 1, 0.86), white: "#ffffff", sun: "#ffb46b", sky: "#9fd3ff",
                                           rose: "#ff9fb8", mint: "#9ff0c8" })[clockColorKey] || (clockColorKey === "theme" && theme ? Qt.lighter(theme.accent, 1.35) : Qt.rgba(1, 1, 1, 0.86))
    readonly property string numerals: lk("num", "latin")
    readonly property bool use24: lk("clock", "auto") === "auto" ? root.h24 : lk("clock", "auto") === "24"
    readonly property bool showSecs: lk("secs", false)
    readonly property string dateKind: lk("date", "long")
    readonly property bool dateBelow: lk("place", "above") === "below"
    readonly property bool clockMid: lk("pos", "top") === "mid"
    readonly property string enterKind: lk("enter", "rise")
    readonly property string exitKind: lk("exit", "zoom")
    readonly property bool glow: lk("glow", true)
    readonly property bool blink: lk("blink", false)
    readonly property bool roll: lk("roll", true)
    readonly property string motion: lk("motion", "drift")
    readonly property string ambient: lk("ambient", "motes")
    readonly property bool moving: !root.lite && root.viewVisible
    function digits(t) {
        const sets = { telugu: "౦౧౨౩౪౫౬౭౮౯", deva: "०१२३४५६७८९", bengali: "০১২৩৪৫৬৭৮৯", tamil: "௦௧௨௩௪௫௬௭௮௯", kannada: "೦೧೨೩೪೫೬೭೮೯" }
        const set = sets[root.numerals]
        return set ? String(t).replace(/[0-9]/g, c => set[parseInt(c)]) : String(t)
    }
    readonly property string timeText: digits(Qt.formatTime(root.now, root.use24 ? "HH:mm" : "h:mm"))
    readonly property string secText: digits(Qt.formatTime(root.now, "ss"))
    onTimeTextChanged: if (root.roll && root.moving && root.tahoe) rollFx.restart()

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
        unlocking = false; message = ""; password.text = ""; root.y = 0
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
        // Moving wallpaper: a slow camera drift (like a Mac's aerials), or it follows the pointer
        transform: [
            Scale { origin.x: scene.width / 2; origin.y: scene.height / 2
                    xScale: root.motion === "still" || root.lite ? 1 : 1.07; yScale: xScale },
            Translate { id: sceneMove }
        ]
    }
    SequentialAnimation {
        running: root.moving && root.motion === "drift" && !root.reflection
        loops: Animation.Infinite
        ParallelAnimation {
            NumberAnimation { target: sceneMove; property: "x"; from: -root.width * 0.025; to: root.width * 0.025; duration: 26000; easing.type: Easing.InOutSine }
            NumberAnimation { target: sceneMove; property: "y"; from: root.height * 0.012; to: -root.height * 0.012; duration: 26000; easing.type: Easing.InOutSine }
        }
        ParallelAnimation {
            NumberAnimation { target: sceneMove; property: "x"; to: -root.width * 0.025; duration: 26000; easing.type: Easing.InOutSine }
            NumberAnimation { target: sceneMove; property: "y"; to: root.height * 0.012; duration: 26000; easing.type: Easing.InOutSine }
        }
    }
    HoverHandler {
        enabled: root.motion === "parallax" && !root.lite
        onPointChanged: {
            sceneMove.x = -(point.position.x / Math.max(1, root.width) - 0.5) * root.width * 0.04
            sceneMove.y = -(point.position.y / Math.max(1, root.height) - 0.5) * root.height * 0.04
        }
    }

    // theme light over the picture: floating motes, light rays or sparkles in your theme's colour
    Item {
        id: ambientLayer
        anchors.fill: parent
        visible: !root.lite && root.ambient !== "none"
        readonly property color tint: root.theme ? Qt.lighter(root.theme.accent, 1.3) : "#ffd59a"
        Repeater {      // floating motes, rising slowly
            model: root.ambient === "motes" && !root.lite ? 34 : 0
            Rectangle {
                required property int index
                readonly property real r1: Math.abs(Math.sin(index * 12.9898) * 43758.5453) % 1
                readonly property real r2: Math.abs(Math.sin(index * 78.233) * 12543.123) % 1
                x: r1 * root.width
                width: 3 + r2 * 5; height: width; radius: width / 2
                color: ambientLayer.tint
                opacity: 0
                SequentialAnimation on y {
                    running: root.moving; loops: Animation.Infinite
                    PauseAnimation { duration: r2 * 9000 }
                    NumberAnimation { from: root.height * (0.75 + r1 * 0.25); to: root.height * (0.15 + r2 * 0.3); duration: 14000 + r1 * 9000; easing.type: Easing.OutSine }
                }
                SequentialAnimation on opacity {
                    running: root.moving; loops: Animation.Infinite
                    PauseAnimation { duration: r2 * 9000 }
                    NumberAnimation { from: 0; to: 0.55 + r1 * 0.35; duration: 3000 }
                    PauseAnimation { duration: 7000 + r1 * 4000 }
                    NumberAnimation { to: 0; duration: 4000 + r1 * 5000 }
                }
            }
        }
        Item {          // light rays from the top, slowly turning
            visible: root.ambient === "rays"
            anchors.fill: parent
            Repeater {
                model: root.ambient === "rays" ? 7 : 0
                Rectangle {
                    required property int index
                    x: root.width * 0.5 - width / 2; y: -root.height * 0.2
                    width: root.width * 0.07; height: root.height * 1.3
                    transformOrigin: Item.Top
                    rotation: -36 + index * 12
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: Qt.rgba(ambientLayer.tint.r, ambientLayer.tint.g, ambientLayer.tint.b, 0.22) }
                        GradientStop { position: 0.7; color: Qt.rgba(ambientLayer.tint.r, ambientLayer.tint.g, ambientLayer.tint.b, 0.0) }
                    }
                    SequentialAnimation on rotation {
                        running: root.moving; loops: Animation.Infinite
                        NumberAnimation { to: -36 + index * 12 + 5; duration: 9000 + index * 700; easing.type: Easing.InOutSine }
                        NumberAnimation { to: -36 + index * 12 - 5; duration: 9000 + index * 700; easing.type: Easing.InOutSine }
                    }
                    SequentialAnimation on opacity {
                        running: root.moving; loops: Animation.Infinite
                        NumberAnimation { to: 0.4; duration: 4000 + index * 500; easing.type: Easing.InOutSine }
                        NumberAnimation { to: 1; duration: 4000 + index * 500; easing.type: Easing.InOutSine }
                    }
                }
            }
        }
        Repeater {      // sparkles that twinkle here and there
            model: root.ambient === "sparkle" ? 26 : 0
            Text {
                required property int index
                readonly property real r1: Math.abs(Math.sin(index * 19.17) * 43758.5453) % 1
                readonly property real r2: Math.abs(Math.sin(index * 41.71) * 12543.123) % 1
                x: r1 * root.width; y: r2 * root.height * 0.7
                text: "✦"; color: ambientLayer.tint; font.pixelSize: 8 + r2 * 14
                opacity: 0
                SequentialAnimation on opacity {
                    running: root.moving; loops: Animation.Infinite
                    PauseAnimation { duration: r1 * 6000 }
                    NumberAnimation { to: 0.9; duration: 900; easing.type: Easing.OutCubic }
                    NumberAnimation { to: 0; duration: 1600; easing.type: Easing.InCubic }
                    PauseAnimation { duration: 2000 + r2 * 5000 }
                }
                SequentialAnimation on scale {
                    running: root.moving; loops: Animation.Infinite
                    PauseAnimation { duration: r1 * 6000 }
                    NumberAnimation { from: 0.3; to: 1.2; duration: 900 }
                    NumberAnimation { to: 0.5; duration: 1600 }
                    PauseAnimation { duration: 2000 + r2 * 5000 }
                }
            }
        }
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
    readonly property real clockTop: root.clockMid ? root.height * 0.24 : root.height * 0.075
    readonly property real clockPx: (root.tahoe ? Math.min(root.height * 0.25, 290) * root.clockScale : Math.min(root.height * 0.22, 240))
    // the date above or below the clock, worked out once so neither waits on the other
    readonly property real clockY: (root.dateBelow || root.dateKind === "none") ? root.clockTop + root.introY
                                   : root.clockTop + root.introY + dateT.implicitHeight - root.clockPx * 0.1
    readonly property real dateY: root.dateBelow ? root.clockY + clock.implicitHeight + 6 : root.clockTop + root.introY
    Text {
        id: dateT
        anchors.horizontalCenter: parent.horizontalCenter
        visible: root.dateKind !== "none"
        y: !root.tahoe ? root.horizon - clock.height - 34 : root.dateY
        text: root.digits(root.loc.toString(root.now, ({ long: "dddd, d MMMM", short: "ddd d MMM", day: "dddd" })[root.dateKind] || "dddd, d MMMM"))
        color: root.tahoe ? Qt.rgba(1, 1, 1, 0.92) : "#fff5eb"
        font.family: "Inter"; font.pixelSize: root.tahoe ? Math.max(20, root.height * 0.026) : 22
        font.weight: root.tahoe ? Font.DemiBold : Font.Medium
        style: root.tahoe ? Text.Raised : Text.Normal; styleColor: Qt.rgba(0, 0, 0, 0.18)
    }
    Item {
        id: clockBox
        anchors.horizontalCenter: parent.horizontalCenter
        width: clock.width; height: clock.height
        y: !root.tahoe ? root.horizon - height + clock.font.pixelSize * 0.18 : root.clockY
        transformOrigin: Item.Center
        // Tahoe: big bold numbers of frosted glass: a soft shadow under, a bright edge on top
        Text {
            visible: root.tahoe
            x: 0; y: 3
            text: clock.text; font: clock.font
            color: Qt.rgba(0, 0, 0, 0.16)
        }
        // the glow: your theme's light breathing behind the numbers
        Text {
            visible: root.glow && root.tahoe && !root.lite
            anchors.centerIn: clock
            text: clock.text; font: clock.font
            color: root.theme ? Qt.lighter(root.theme.accent, 1.4) : "#ffd59a"
            style: Text.Outline; styleColor: color
            opacity: 0
            SequentialAnimation on opacity {
                running: root.glow && root.moving; loops: Animation.Infinite
                NumberAnimation { to: 0.32; duration: 2600; easing.type: Easing.InOutSine }
                NumberAnimation { to: 0.04; duration: 2600; easing.type: Easing.InOutSine }
            }
        }
        Text {
            id: clock
            // the colon blinks on its own (below) when Blinking colon is on
            // (the colon turns see-through, so nothing moves sideways)
            text: root.blink && root.now.getSeconds() % 2 === 1 ? root.timeText.replace(":", "<font color=\"#00000000\">:</font>") : root.timeText
            color: root.tahoe ? root.clockColor : "#fff8f0"
            font.family: root.fontFace[0]
            font.pixelSize: root.clockPx
            font.weight: root.tahoe ? root.clockWeight : Font.Light
            font.letterSpacing: root.tahoe ? (root.fontKey === "glass" ? -root.clockPx * 0.03 : 0) : -4
            // a new minute rolls in from below
            transform: Translate { id: rollY }
        }
        SequentialAnimation {
            id: rollFx
            ParallelAnimation {
                NumberAnimation { target: rollY; property: "y"; from: clock.font.pixelSize * 0.25; to: 0; duration: 520; easing.type: Easing.OutBack }
                NumberAnimation { target: clock; property: "opacity"; from: 0.2; to: 1; duration: 420 }
            }
        }
        Text {          // seconds, small, after the minutes
            visible: root.showSecs && root.tahoe
            x: clock.width + clock.font.pixelSize * 0.05; y: clock.font.pixelSize * 0.18
            text: root.secText; color: root.clockColor
            font.family: clock.font.family; font.pixelSize: clock.font.pixelSize * 0.3; font.weight: Font.DemiBold
            opacity: 0.8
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
        y: root.tahoe ? (root.dateBelow && root.dateKind !== "none" ? dateT.y + dateT.height : clockBox.y + clockBox.height) + 18 : 40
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
    // arriving, the way you chose: rise | fade | glass | zoom | none
    ParallelAnimation {
        id: introFx
        NumberAnimation { target: root; property: "introY"; from: root.enterKind === "rise" ? 70 : (root.enterKind === "glass" ? -20 : 0); to: 0
                          duration: root.enterKind === "rise" ? 900 : 700; easing.type: Easing.OutCubic }
        NumberAnimation { targets: [dateT, clockBox, form]; property: "opacity"; from: 0; to: 1; duration: root.enterKind === "glass" ? 1100 : 600; easing.type: Easing.OutCubic }
        NumberAnimation { target: clockBox; property: "scale"; from: root.enterKind === "zoom" ? 0.7 : (root.enterKind === "glass" ? 1.12 : 0.97); to: 1
                          duration: root.enterKind === "zoom" ? 800 : 900; easing.type: root.enterKind === "zoom" ? Easing.OutBack : Easing.OutCubic }
        NumberAnimation { target: scene; property: "opacity"; from: root.enterKind === "glass" ? 0.3 : 1; to: 1; duration: 900 }
    }
    Component.onCompleted: if (tahoe && !lite && enterKind !== "none") introFx.start()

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
            // Tahoe, the way you chose: zoom through | slide up | dissolve | none
            NumberAnimation { target: root; property: "introY"; to: root.tahoe && root.exitKind === "zoom" ? -40 : 0; duration: 380; easing.type: Easing.InCubic }
            NumberAnimation { targets: root.tahoe && root.exitKind !== "none" ? [dateT, clockBox, ambientLayer] : []; property: "opacity"; to: 0; duration: 340 }
            NumberAnimation { target: scene; property: "scale"; to: root.tahoe && root.exitKind === "zoom" ? 1.08 : 1; duration: 420; easing.type: Easing.InCubic }
            NumberAnimation { target: scene; property: "opacity"; to: root.tahoe && root.exitKind !== "slide" ? 0 : 1; duration: root.exitKind === "dissolve" ? 600 : (root.exitKind === "none" ? 0 : 420); easing.type: Easing.InCubic }
            NumberAnimation { target: root; property: "y"; to: root.tahoe && root.exitKind === "slide" ? -root.height : 0; duration: 480; easing.type: Easing.InCubic }
        }
        ScriptAction { script: root.done() }
    }
}
