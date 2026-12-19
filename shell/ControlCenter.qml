// Control Center (design screen 3): modes that set several things at once,
// quick toggles, brightness and sound, what's playing, and power. Pure QtQuick:
// the shell feeds it the real state and acts on the signals.
import QtQuick
import "icons.js" as Ic
import "sun.js" as Sun

Item {
    id: cc

    // ---- state from the system --------------------------------------------------
    property string userName: ""
    property date now: new Date()
    property var theme: null
    property var tr: function (k) { return k }      // words in the user's language (from shell.qml)
    property var loc: Qt.locale()
    property bool lite: false
    property string network: ""            // e.g. "Home-5G"
    property int battery: -1                // percent, -1 = no battery
    property bool charging: false
    property bool wifi: true
    property bool bluetooth: false
    property bool silent: false
    property bool warm: false
    property bool flight: false
    property bool liteMode: false
    property real brightness: -1            // 0..1, -1 = can't control
    property real volume: 0.5               // 0..1
    property bool muted: false
    property var media: null                // { title, artist, playing, art }
    property string mode: "everyday"        // or "custom"

    // ---- what the user did --------------------------------------------------------
    property int screensCount: 1
    property string screensMode: "extend"
    signal pickScreens(string mode)
    signal pickMode(string mode)
    signal toggle(string what)              // wifi | bluetooth | silent | warm | flight | lite
    signal setBrightness(real v)
    signal setVolume(real v)
    signal media_(string what)              // toggle | next | previous
    signal action(string what)              // lock | settings | restart | off | network
    signal closed()

    property string phase: "hidden"         // hidden | open | closing
    readonly property color accent: theme ? theme.accent : "#ff8a4c"
    readonly property color ink: theme ? theme.text : "#fff5eb"          // words and lines
    readonly property bool light: theme ? theme.dark === false : false
    readonly property color onAccent: (0.299 * accent.r + 0.587 * accent.g + 0.114 * accent.b) > 0.6 ? "#1a1430" : "#ffffff"
    function ink_(a) { return Qt.rgba(ink.r, ink.g, ink.b, light ? Math.min(1, a * 1.6) : a) }
    readonly property var modes: [
        { id: "everyday", name: tr("m_everyday"), icon: Ic.I.sun, note: tr("m_everyday_s") },
        { id: "focus", name: tr("m_focus"), icon: Ic.I.focus, note: tr("m_focus_s") },
        { id: "study", name: tr("m_study"), icon: Ic.I.book, note: tr("m_study_s") },
        { id: "movie", name: tr("m_movie"), icon: Ic.I.film, note: tr("m_movie_s") },
        { id: "saver", name: tr("m_saver"), icon: Ic.I.leaf, note: tr("m_saver_s") },
        { id: "sleep", name: tr("m_sleep"), icon: Ic.I.moon, note: tr("m_sleep_s") }
    ]
    readonly property int modeIndex: { for (let i = 0; i < modes.length; i++) if (modes[i].id === mode) return i; return -1 }

    function open() { phase = "open"; if (lite) { panel.opacity = 1; panel.scale = 1; return } openFx.restart() }
    function close() {
        if (phase !== "open") return
        phase = "closing"
        if (lite) { phase = "hidden"; closed(); return }
        closeFx.restart()
    }

    // click outside closes
    MouseArea { anchors.fill: parent; onClicked: cc.close() }

    Rectangle {
        id: panel
        anchors.right: parent.right; anchors.rightMargin: 27
        anchors.top: parent.top; anchors.topMargin: 36
        width: 430
        height: body.implicitHeight + 44
        radius: 28
        color: cc.theme ? Qt.rgba(Qt.color(cc.theme.bg).r, Qt.color(cc.theme.bg).g, Qt.color(cc.theme.bg).b, 0.94) : Qt.rgba(0.094, 0.075, 0.165, 0.94)
        border.color: cc.ink_(0.18)
        transformOrigin: Item.TopRight
        opacity: 0
        scale: 0.85
        clip: true
        MouseArea { anchors.fill: parent }        // clicks inside don't close

        Column {
            id: body
            x: 22; y: 22
            width: parent.width - 44
            spacing: 18

            // greeting + battery
            Item {
                width: parent.width; height: 44
                Column {
                    Text {
                        text: cc.tr(Sun.greetingKey(cc.now.getHours())) + (cc.userName ? ", " + cc.userName : "")
                        color: cc.ink; font.family: "Inter"; font.pixelSize: 18; font.weight: Font.Bold
                    }
                    Text {
                        text: [cc.loc.toString(cc.now, "ddd d MMM"), cc.flight ? cc.tr("cc_flightmode") : (cc.network || (cc.wifi ? cc.tr("cc_notconn") : cc.tr("cc_wifioff"))),
                               cc.battery >= 0 ? cc.battery + "% battery" + (cc.charging ? ", charging" : "") : ""].filter(x => x).join(" · ")
                        color: cc.ink_(0.7); font.family: "Inter"; font.pixelSize: 12
                    }
                }
                Item {   // battery ring
                    visible: cc.battery >= 0
                    anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                    width: 40; height: 40
                    Canvas {
                        id: ring
                        anchors.fill: parent
                        property real v: cc.battery / 100
                        onVChanged: requestPaint()
                        onPaint: {
                            const g = getContext("2d"); g.reset()
                            g.lineWidth = 4; g.lineCap = "round"
                            g.strokeStyle = cc.ink_(0.12); g.beginPath(); g.arc(20, 20, 16, Math.PI * 0.75, Math.PI * 2.25); g.stroke()
                            g.strokeStyle = v < 0.2 && !cc.charging ? "#ff6b61" : String(cc.accent)
                            g.beginPath(); g.arc(20, 20, 16, Math.PI * 0.75, Math.PI * (0.75 + 1.5 * v)); g.stroke()
                        }
                    }
                    Text { anchors.centerIn: parent; text: cc.battery; color: cc.ink; font.family: "Inter"; font.pixelSize: 11; font.weight: Font.Bold }
                }
            }

            // modes
            Column {
                width: parent.width; spacing: 8
                Text { text: cc.tr("cc_mode"); color: cc.accent; font.family: "Inter"; font.pixelSize: 11; font.weight: Font.Bold; font.letterSpacing: 1.5 }
                Item {
                    id: modeGrid
                    width: parent.width; height: 2 * 76 + 10
                    readonly property real colW: (width - 20) / 3
                    Rectangle {            // the "sun" that slides to the chosen mode
                        visible: cc.modeIndex >= 0
                        x: (cc.modeIndex % 3) * (modeGrid.colW + 10)
                        y: Math.floor(cc.modeIndex / 3) * 86
                        width: modeGrid.colW; height: 76; radius: 18
                        gradient: Gradient {
                            orientation: Gradient.Horizontal
                            GradientStop { position: 0; color: Qt.lighter(cc.accent, 1.15) }
                            GradientStop { position: 1; color: cc.accent }
                        }
                        Behavior on x { enabled: !cc.lite; NumberAnimation { duration: 500; easing.type: Easing.OutBack; easing.overshoot: 1.3 } }
                        Behavior on y { enabled: !cc.lite; NumberAnimation { duration: 500; easing.type: Easing.OutBack; easing.overshoot: 1.3 } }
                    }
                    Repeater {
                        model: cc.modes
                        Rectangle {
                            required property var modelData
                            required property int index
                            readonly property bool on: index === cc.modeIndex
                            x: (index % 3) * (modeGrid.colW + 10)
                            y: Math.floor(index / 3) * 86
                            width: modeGrid.colW; height: 76; radius: 18
                            color: on ? "transparent" : modeMouse.containsMouse ? cc.ink_(0.11) : cc.ink_(0.06)
                            border.color: on ? "transparent" : cc.ink_(0.12)
                            LineIcon { x: 14; y: 12; width: 18; height: 18; d: modelData.icon; color: parent.on ? cc.onAccent : cc.ink }
                            Text {
                                x: 14; anchors.bottom: parent.bottom; anchors.bottomMargin: 12
                                text: modelData.name; color: parent.on ? cc.onAccent : cc.ink
                                font.family: "Inter"; font.pixelSize: 14; font.weight: Font.DemiBold
                            }
                            MouseArea { id: modeMouse; anchors.fill: parent; hoverEnabled: true; onClicked: cc.pickMode(modelData.id) }
                        }
                    }
                }
                Text {
                    width: parent.width; wrapMode: Text.WordWrap
                    text: cc.modeIndex >= 0 ? cc.modes[cc.modeIndex].note : cc.tr("cc_custom")
                    color: cc.ink_(0.72); font.family: "Inter"; font.pixelSize: 12
                }
            }

            // toggles
            Row {
                width: parent.width
                spacing: (width - 6 * 56) / 5
                Repeater {
                    model: [
                        { id: "wifi", name: "Wi-Fi", icon: cc.wifi ? Ic.I.wifi : Ic.I.wifiOff, on: cc.wifi && !cc.flight },
                        { id: "bluetooth", name: "Bluetooth", icon: Ic.I.bluetooth, on: cc.bluetooth && !cc.flight },
                        { id: "silent", name: cc.tr("cc_silent"), icon: Ic.I.bellOff, on: cc.silent },
                        { id: "warm", name: cc.tr("cc_warm"), icon: Ic.I.moon, on: cc.warm },
                        { id: "flight", name: cc.tr("cc_flight"), icon: Ic.I.plane, on: cc.flight },
                        { id: "lite", name: cc.tr("cc_lite"), icon: Ic.I.bolt, on: cc.liteMode }
                    ]
                    Column {
                        required property var modelData
                        width: 56; spacing: 6
                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: 52; height: 52; radius: 26
                            color: modelData.on ? cc.accent : orbMouse.containsMouse ? cc.ink_(0.14) : cc.ink_(0.08)
                            border.width: modelData.on ? 0 : 1
                            border.color: cc.ink_(0.14)
                            Behavior on color { ColorAnimation { duration: 200 } }
                            Rectangle {          // glow ring when on
                                anchors.centerIn: parent
                                width: 64; height: 64; radius: 32
                                color: "transparent"
                                border.width: 6; border.color: Qt.rgba(Qt.color(cc.accent).r, Qt.color(cc.accent).g, Qt.color(cc.accent).b, 0.22)
                                visible: modelData.on
                            }
                            LineIcon { anchors.centerIn: parent; width: 20; height: 20; d: modelData.icon; color: modelData.on ? cc.onAccent : cc.ink }
                            MouseArea {
                                id: orbMouse
                                anchors.fill: parent; hoverEnabled: true
                                acceptedButtons: Qt.LeftButton | Qt.RightButton
                                onClicked: (m) => {
                                    if (m.button === Qt.RightButton && modelData.id === "wifi") cc.action("network")
                                    else if (m.button === Qt.RightButton && modelData.id === "bluetooth") cc.action("bluetooth")
                                    else cc.toggle(modelData.id)
                                }
                            }
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: modelData.name; color: cc.ink; font.family: "Inter"; font.pixelSize: 11; font.weight: Font.Medium
                        }
                    }
                }
            }
            // a second screen is connected: how to use it
            Column {
                visible: cc.screensCount > 1
                width: parent.width
                spacing: 6
                Text { text: cc.tr("ds_title"); color: cc.ink_(0.72); font.family: "Inter"; font.pixelSize: 12 }
                Row {
                    spacing: 6
                    Repeater {
                        model: [{ id: "extend", t: cc.tr("ds_extend") }, { id: "mirror", t: cc.tr("ds_mirror") },
                                { id: "external", t: cc.tr("ds_external_short") }, { id: "internal", t: cc.tr("ds_internal_short") }]
                        Rectangle {
                            required property var modelData
                            readonly property bool on: cc.screensMode === modelData.id
                            height: 30; width: (body.width - 18) / 4; radius: 15
                            color: on ? cc.accent : sm.containsMouse ? cc.ink_(0.14) : cc.ink_(0.07)
                            border.color: on ? "transparent" : cc.ink_(0.12)
                            Text { anchors.centerIn: parent; width: parent.width - 12; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
                                   text: modelData.t; color: parent.on ? cc.onAccent : cc.ink; font.family: "Inter"; font.pixelSize: 12; font.weight: Font.DemiBold }
                            MouseArea { id: sm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: cc.pickScreens(modelData.id) }
                        }
                    }
                }
            }
            // straight to the details: networks, devices, themes
            Row {
                spacing: 8
                Repeater {
                    model: [{ id: "network", t: cc.tr("cc_choose") }, { id: "bluetooth", t: cc.tr("cc_devices") },
                            { id: "themes", t: cc.tr("th_title") }]
                    Rectangle {
                        required property var modelData
                        height: 30; width: linkText.implicitWidth + 26; radius: 15
                        color: linkMouse.containsMouse ? cc.ink_(0.14) : cc.ink_(0.07)
                        border.color: cc.ink_(0.12)
                        Text { id: linkText; anchors.centerIn: parent; text: modelData.t + "  ›"; color: cc.accent; font.family: "Inter"; font.pixelSize: 12; font.weight: Font.DemiBold }
                        MouseArea { id: linkMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { cc.action(modelData.id); cc.close() } }
                    }
                }
            }

            // sliders
            Repeater {
                model: [
                    { id: "bright", name: cc.tr("cc_bright"), icon: Ic.I.bright, value: cc.brightness, show: cc.brightness >= 0 },
                    { id: "sound", name: cc.muted ? cc.tr("cc_sound") + " (" + cc.tr("cc_muted") + ")" : cc.tr("cc_sound"), icon: cc.muted ? Ic.I.mute : Ic.I.volume, value: cc.volume, show: true }
                ]
                Rectangle {
                    required property var modelData
                    visible: modelData.show
                    width: body.width; height: 46; radius: 14
                    color: cc.ink_(0.07)
                    property real v: Math.max(0, Math.min(1, modelData.value))
                    Rectangle {
                        width: Math.max(parent.width * 0.16, (parent.width - 64) * parent.v); height: parent.height; radius: 14
                        gradient: Gradient {
                            orientation: Gradient.Horizontal
                            GradientStop { position: 0; color: Qt.lighter(cc.accent, 1.2) }
                            GradientStop { position: 1; color: cc.accent }
                        }
                    }
                    Row {
                        x: 14; anchors.verticalCenter: parent.verticalCenter; spacing: 8
                        LineIcon { width: 16; height: 16; d: modelData.icon; color: cc.onAccent; anchors.verticalCenter: parent.verticalCenter }
                        Text { text: modelData.name; color: cc.onAccent; font.family: "Inter"; font.pixelSize: 13; font.weight: Font.DemiBold }
                    }
                    Text {
                        anchors.right: parent.right; anchors.rightMargin: 14; anchors.verticalCenter: parent.verticalCenter
                        text: Math.round(parent.v * 100) + "%"; color: cc.ink; font.family: "Inter"; font.pixelSize: 13; font.weight: Font.DemiBold
                    }
                    MouseArea {
                        anchors.fill: parent
                        function set(mx) {
                            const v = Math.max(0, Math.min(1, mx / (width - 64)))
                            if (modelData.id === "bright") cc.setBrightness(Math.max(0.05, v)); else cc.setVolume(v)
                        }
                        onPressed: (m) => set(m.x)
                        onPositionChanged: (m) => { if (pressed) set(m.x) }
                        onWheel: (w) => {
                            const v = parent.v + (w.angleDelta.y > 0 ? 0.05 : -0.05)
                            if (modelData.id === "bright") cc.setBrightness(Math.max(0.05, Math.min(1, v))); else cc.setVolume(Math.max(0, Math.min(1, v)))
                        }
                    }
                }
            }

            // now playing
            Rectangle {
                visible: cc.media !== null
                width: parent.width; height: 64; radius: 16
                color: cc.ink_(0.07)
                Rectangle {
                    x: 10; anchors.verticalCenter: parent.verticalCenter
                    width: 44; height: 44; radius: 10; clip: true
                    gradient: Gradient { GradientStop { position: 0; color: "#ff9a6b" } GradientStop { position: 1; color: "#7a3f7c" } }
                    Image { anchors.fill: parent; source: cc.media ? (cc.media.art || "") : ""; fillMode: Image.PreserveAspectCrop; visible: status === Image.Ready }
                }
                Column {
                    x: 66; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 66 - 110
                    Text { width: parent.width; elide: Text.ElideRight; text: cc.media ? cc.media.title : ""; color: cc.ink; font.family: "Inter"; font.pixelSize: 13; font.weight: Font.DemiBold }
                    Text { width: parent.width; elide: Text.ElideRight; text: cc.media ? cc.media.artist : ""; color: cc.ink_(0.65); font.family: "Inter"; font.pixelSize: 11 }
                }
                Row {
                    anchors.right: parent.right; anchors.rightMargin: 10; anchors.verticalCenter: parent.verticalCenter; spacing: 4
                    Repeater {
                        model: [{ w: "previous", i: Ic.I.prev, big: false }, { w: "toggle", i: cc.media && cc.media.playing ? Ic.I.pause : Ic.I.play, big: true }, { w: "next", i: Ic.I.next, big: false }]
                        Rectangle {
                            required property var modelData
                            width: modelData.big ? 36 : 30; height: width; radius: width / 2
                            anchors.verticalCenter: parent.verticalCenter
                            color: modelData.big ? cc.accent : "transparent"
                            LineIcon { anchors.centerIn: parent; width: 14; height: 14; d: modelData.i; color: modelData.big ? cc.onAccent : cc.ink }
                            MouseArea { anchors.fill: parent; onClicked: cc.media_(modelData.w) }
                        }
                    }
                }
            }

            // power row
            Row {
                width: parent.width; spacing: 8
                Repeater {
                    model: [{ id: "lock", n: cc.tr("lock"), i: Ic.I.lock }, { id: "settings", n: cc.tr("d_settings"), i: Ic.I.gear },
                            { id: "restart", n: cc.tr("restart"), i: Ic.I.restart }, { id: "off", n: cc.tr("off"), i: Ic.I.power }]
                    Rectangle {
                        required property var modelData
                        property bool armed: false
                        width: (body.width - 24) / 4; height: 38; radius: 12
                        color: armed ? "#ff6b61" : pwMouse.containsMouse ? cc.ink_(0.12) : cc.ink_(0.06)
                        border.color: cc.ink_(0.12)
                        Row {
                            anchors.centerIn: parent; spacing: 6
                            LineIcon { width: 14; height: 14; d: modelData.i; color: parent.parent.armed ? cc.onAccent : cc.accent; anchors.verticalCenter: parent.verticalCenter }
                            Text { text: parent.parent.armed ? cc.tr("sure") : modelData.n; color: parent.parent.armed ? cc.onAccent : cc.ink; font.family: "Inter"; font.pixelSize: 12; font.weight: Font.DemiBold }
                        }
                        Timer { id: disarm; interval: 3000; onTriggered: parent.armed = false }
                        MouseArea {
                            id: pwMouse
                            anchors.fill: parent; hoverEnabled: true
                            onClicked: {
                                if ((modelData.id === "restart" || modelData.id === "off") && !parent.armed) { parent.armed = true; disarm.restart(); return }
                                cc.action(modelData.id); cc.close()
                            }
                        }
                    }
                }
            }
        }
    }

    // ---- animations: grow out of the top-right corner, items rising in order ------
    ParallelAnimation {
        id: openFx
        NumberAnimation { target: panel; property: "opacity"; from: 0; to: 1; duration: 250 }
        NumberAnimation { target: panel; property: "scale"; from: 0.85; to: 1; duration: 450; easing.type: Easing.OutBack; easing.overshoot: 1.2 }
    }
    ParallelAnimation {
        id: closeFx
        NumberAnimation { target: panel; property: "opacity"; to: 0; duration: 220; easing.type: Easing.InQuad }
        NumberAnimation { target: panel; property: "scale"; to: 0.88; duration: 260; easing.type: Easing.InQuad }
        onStopped: { cc.phase = "hidden"; cc.closed() }
    }
}
