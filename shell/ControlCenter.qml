// Control Center, glass tiles (design "Glass redesign", C): Wi-Fi / Bluetooth /
// Flight in one tile, the Mode in one tile (tap to choose), Themes and Screens,
// display and sound sliders, four small toggles, what's playing, you and power.
// Frosted glass: the panel is see-through and Hyprland blurs what is behind it
// (layerrule for "udaya-control"). Pure QtQuick: the shell feeds it the real
// state and acts on the signals.
import QtQuick
import QtQuick.Effects
import "icons.js" as Ic
import "sun.js" as Sun

Item {
    id: cc

    // ---- state from the system --------------------------------------------------
    property string userName: ""
    property string face: ""                // ~/.face (Settings > Users), if there is one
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
    property int screensCount: 1
    property string screensMode: "extend"

    // ---- what the user did --------------------------------------------------------
    signal pickScreens(string mode)
    signal pickMode(string mode)
    signal toggle(string what)              // wifi | bluetooth | silent | warm | flight | lite | mute
    signal setBrightness(real v)
    signal setVolume(real v)
    signal media_(string what)              // toggle | next | previous
    signal action(string what)              // lock | settings | restart | off | network | bluetooth | themes | screens | screenshot
    signal closed()

    property string phase: "hidden"         // hidden | open | closing
    property bool modesOpen: false
    readonly property color accent: theme ? theme.accent : "#ff8a4c"
    readonly property color ink: theme ? theme.text : "#fff5eb"          // words and lines
    readonly property bool light: theme ? theme.dark === false : false
    readonly property color onAccent: (0.299 * accent.r + 0.587 * accent.g + 0.114 * accent.b) > 0.6 ? "#1a1430" : "#ffffff"
    readonly property color bgc: theme ? Qt.color(theme.bg) : Qt.rgba(0.094, 0.075, 0.165, 1)
    // glass: in Lite mode (no blur behind it) the panel is nearly solid so words stay readable
    readonly property color glass: Qt.rgba(bgc.r, bgc.g, bgc.b, lite ? 0.95 : (light ? 0.62 : 0.5))
    readonly property color tile: light ? Qt.rgba(1, 1, 1, 0.55) : Qt.rgba(1, 1, 1, 0.09)
    readonly property color tileHover: light ? Qt.rgba(1, 1, 1, 0.75) : Qt.rgba(1, 1, 1, 0.15)
    readonly property color edge: light ? Qt.rgba(0, 0, 0, 0.08) : Qt.rgba(1, 1, 1, 0.13)
    readonly property color onColor: "#4c8dff"                         // a switched-on circle, like macOS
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
    readonly property var screensNames: ({ extend: tr("ds_extend"), mirror: tr("ds_mirror"), external: tr("ds_external_short"), internal: tr("ds_internal_short") })

    function open() { phase = "open"; modesOpen = false; if (lite) { panel.opacity = 1; panel.scale = 1; return } openFx.restart() }
    function close() {
        if (phase !== "open") return
        phase = "closing"
        if (lite) { phase = "hidden"; closed(); return }
        closeFx.restart()
    }

    // click outside closes
    MouseArea { anchors.fill: parent; onClicked: cc.close() }

    readonly property int pad: 14
    readonly property int gap: 10
    readonly property real colW: (panel.width - 2 * pad - gap) / 2

    Rectangle {
        id: panel
        anchors.right: parent.right; anchors.rightMargin: 14
        anchors.top: parent.top; anchors.topMargin: 40
        width: 384
        height: body.implicitHeight + 2 * cc.pad
        radius: 30
        color: cc.glass
        border.color: cc.light ? Qt.rgba(1, 1, 1, 0.7) : Qt.rgba(1, 1, 1, 0.22)
        transformOrigin: Item.TopRight
        opacity: 0
        scale: 0.9
        clip: true
        MouseArea { anchors.fill: parent }        // clicks inside don't close
        // the glass's top highlight
        Rectangle { x: 24; y: 1; width: parent.width - 48; height: 1; color: Qt.rgba(1, 1, 1, cc.light ? 0.9 : 0.35) }

        Column {
            id: body
            x: cc.pad; y: cc.pad
            width: parent.width - 2 * cc.pad
            spacing: cc.gap

            // ---- row 1: connections (left, tall) | mode + themes/screens (right) ----
            Row {
                spacing: cc.gap
                Rectangle {            // Wi-Fi, Bluetooth, Flight
                    width: cc.colW; height: 64 * 2 + cc.gap; radius: 22
                    color: cc.tile; border.color: cc.edge
                    Column {
                        x: 12; anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 24; spacing: 10
                        Repeater {
                            model: [
                                { id: "wifi", detail: "network", name: "Wi-Fi", icon: cc.wifi ? Ic.I.wifi : Ic.I.wifiOff, on: cc.wifi && !cc.flight,
                                  sub: cc.flight ? cc.tr("cc_flightmode") : (cc.network || (cc.wifi ? cc.tr("cc_notconn") : cc.tr("cc_wifioff"))) },
                                { id: "bluetooth", detail: "bluetooth", name: "Bluetooth", icon: Ic.I.bluetooth, on: cc.bluetooth && !cc.flight,
                                  sub: cc.bluetooth && !cc.flight ? cc.tr("cc_on") : cc.tr("cc_off") },
                                { id: "flight", detail: "", name: cc.tr("cc_flight"), icon: Ic.I.plane, on: cc.flight,
                                  sub: cc.flight ? cc.tr("cc_on") : cc.tr("cc_off") }
                            ]
                            Item {
                                required property var modelData
                                width: parent.width; height: 36
                                Rectangle {
                                    id: orb
                                    width: 36; height: 36; radius: 18
                                    color: modelData.on ? cc.onColor : (orbM.containsMouse ? cc.tileHover : cc.ink_(0.12))
                                    Behavior on color { enabled: !cc.lite; ColorAnimation { duration: 180 } }
                                    LineIcon { anchors.centerIn: parent; width: 18; height: 18; d: modelData.icon; color: modelData.on ? "#ffffff" : cc.ink }
                                    MouseArea { id: orbM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: cc.toggle(modelData.id) }
                                }
                                Column {         // the words open the details (networks, devices)
                                    x: 48; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 48
                                    Text { width: parent.width; elide: Text.ElideRight; text: modelData.name; color: cc.ink; font.family: "Inter"; font.pixelSize: 13; font.weight: Font.DemiBold }
                                    Text { width: parent.width; elide: Text.ElideRight; text: modelData.sub; color: cc.ink_(0.62); font.family: "Inter"; font.pixelSize: 11 }
                                }
                                MouseArea {
                                    x: 46; width: parent.width - 46; height: parent.height
                                    enabled: modelData.detail !== ""
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: { cc.action(modelData.detail); cc.close() }
                                }
                            }
                        }
                    }
                }
                Column {
                    spacing: cc.gap
                    Rectangle {        // the mode: tap to choose
                        width: cc.colW; height: 64; radius: 22
                        color: modeM.containsMouse || cc.modesOpen ? cc.tileHover : cc.tile; border.color: cc.edge
                        Rectangle {
                            x: 12; anchors.verticalCenter: parent.verticalCenter
                            width: 36; height: 36; radius: 18; color: cc.accent
                            LineIcon { anchors.centerIn: parent; width: 18; height: 18; d: cc.modeIndex >= 0 ? cc.modes[cc.modeIndex].icon : Ic.I.sparkle; color: cc.onAccent }
                        }
                        Column {
                            x: 58; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 70
                            Text { width: parent.width; elide: Text.ElideRight; text: cc.modeIndex >= 0 ? cc.modes[cc.modeIndex].name : cc.tr("cc_customshort")
                                   color: cc.ink; font.family: "Inter"; font.pixelSize: 13; font.weight: Font.DemiBold }
                            Text { text: cc.tr("cc_mode_t"); color: cc.ink_(0.62); font.family: "Inter"; font.pixelSize: 11 }
                        }
                        MouseArea { id: modeM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: cc.modesOpen = !cc.modesOpen }
                    }
                    Row {
                        spacing: cc.gap
                        Repeater {
                            model: [
                                { id: "themes", icon: Ic.I.palette, name: cc.tr("th_title"), on: false },
                                cc.screensCount > 1 ? { id: "screens", icon: Ic.I.screens || Ic.I.grid, name: cc.screensNames[cc.screensMode] || cc.tr("ds_title"), on: true }
                                                    : { id: "screenshot", icon: Ic.I.camera, name: cc.tr("cc_shot"), on: false }
                            ]
                            Rectangle {
                                required property var modelData
                                width: (cc.colW - cc.gap) / 2; height: 64; radius: 22
                                color: sqM.containsMouse ? cc.tileHover : cc.tile; border.color: cc.edge
                                Column {
                                    anchors.centerIn: parent; spacing: 5
                                    LineIcon { anchors.horizontalCenter: parent.horizontalCenter; width: 20; height: 20; d: modelData.icon; color: modelData.on ? cc.accent : cc.ink }
                                    Text { anchors.horizontalCenter: parent.horizontalCenter; width: (cc.colW - cc.gap) / 2 - 10; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
                                           text: modelData.name; color: cc.ink_(0.8); font.family: "Inter"; font.pixelSize: 10; font.weight: Font.DemiBold }
                                }
                                MouseArea { id: sqM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                            onClicked: { cc.action(modelData.id); cc.close() } }
                            }
                        }
                    }
                }
            }

            // ---- the modes, only when the Mode tile is tapped ----
            Rectangle {
                visible: cc.modesOpen
                width: body.width; height: modeCol.implicitHeight + 16; radius: 22
                color: cc.tile; border.color: cc.edge
                Column {
                    id: modeCol
                    x: 8; y: 8; width: parent.width - 16; spacing: 8
                    Grid {
                        columns: 3; spacing: 6
                        Repeater {
                            model: cc.modes
                            Rectangle {
                                required property var modelData
                                required property int index
                                readonly property bool on: index === cc.modeIndex
                                width: (modeCol.width - 12) / 3; height: 42; radius: 14
                                color: on ? cc.accent : (mM.containsMouse ? cc.tileHover : cc.ink_(0.06))
                                Row {
                                    anchors.centerIn: parent; spacing: 7
                                    LineIcon { anchors.verticalCenter: parent.verticalCenter; width: 16; height: 16; d: modelData.icon; color: parent.parent.on ? cc.onAccent : cc.ink }
                                    Text { anchors.verticalCenter: parent.verticalCenter; text: modelData.name; color: parent.parent.on ? cc.onAccent : cc.ink
                                           font.family: "Inter"; font.pixelSize: 12; font.weight: Font.DemiBold }
                                }
                                MouseArea { id: mM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                            onClicked: { cc.pickMode(modelData.id); cc.modesOpen = false } }
                            }
                        }
                    }
                    Text {
                        x: 4; width: parent.width - 8; wrapMode: Text.WordWrap
                        text: cc.modeIndex >= 0 ? cc.modes[cc.modeIndex].note : cc.tr("cc_custom")
                        color: cc.ink_(0.7); font.family: "Inter"; font.pixelSize: 11
                    }
                }
            }

            // ---- sliders: display and sound ----
            Repeater {
                model: [
                    { id: "bright", name: cc.tr("cc_bright"), icon: Ic.I.bright, value: cc.brightness, show: cc.brightness >= 0 },
                    { id: "sound", name: cc.muted ? cc.tr("cc_sound") + " (" + cc.tr("cc_muted") + ")" : cc.tr("cc_sound"),
                      icon: cc.muted ? Ic.I.mute : Ic.I.volume, value: cc.volume, show: true }
                ]
                Rectangle {
                    required property var modelData
                    visible: modelData.show
                    width: body.width; height: 70; radius: 22
                    color: cc.tile; border.color: cc.edge
                    property real v: Math.max(0, Math.min(1, modelData.value))
                    Text { x: 14; y: 9; text: modelData.name; color: cc.ink; font.family: "Inter"; font.pixelSize: 13; font.weight: Font.DemiBold }
                    Text { anchors.right: parent.right; anchors.rightMargin: 14; y: 9; text: Math.round(parent.v * 100) + "%"; color: cc.ink_(0.6); font.family: "Inter"; font.pixelSize: 12 }
                    Rectangle {
                        id: track
                        x: 12; y: 34; width: parent.width - 24; height: 26; radius: 13
                        color: cc.ink_(0.12)
                        Rectangle {
                            width: Math.max(height, parent.width * parent.parent.v); height: parent.height; radius: 13
                            color: cc.light ? "#ffffff" : "#f4f1fb"
                            Behavior on width { enabled: !cc.lite && !sliderM.pressed; NumberAnimation { duration: 120 } }
                        }
                        LineIcon { x: 7; anchors.verticalCenter: parent.verticalCenter; width: 14; height: 14; d: modelData.icon; color: "#2a2540" }
                        MouseArea {
                            id: sliderM
                            anchors.fill: parent; anchors.margins: -6
                            cursorShape: Qt.PointingHandCursor
                            function set(mx) {
                                const v = Math.max(0, Math.min(1, (mx - 6) / track.width))
                                if (modelData.id === "bright") cc.setBrightness(Math.max(0.05, v)); else cc.setVolume(v)
                            }
                            onPressed: (m) => set(m.x)
                            onPositionChanged: (m) => { if (pressed) set(m.x) }
                            onWheel: (w) => {
                                const v = track.parent.v + (w.angleDelta.y > 0 ? 0.05 : -0.05)
                                if (modelData.id === "bright") cc.setBrightness(Math.max(0.05, Math.min(1, v))); else cc.setVolume(Math.max(0, Math.min(1, v)))
                            }
                        }
                    }
                }
            }

            // ---- four small toggles ----
            Row {
                spacing: cc.gap
                Repeater {
                    model: [
                        { id: "silent", name: cc.tr("cc_silent"), icon: Ic.I.bellOff, on: cc.silent },
                        { id: "warm", name: cc.tr("cc_warm"), icon: Ic.I.moon, on: cc.warm },
                        { id: "lite", name: cc.tr("cc_lite"), icon: Ic.I.bolt, on: cc.liteMode },
                        { id: "mute", name: cc.tr("cc_mute"), icon: cc.muted ? Ic.I.mute : Ic.I.volume, on: cc.muted }
                    ]
                    Rectangle {
                        required property var modelData
                        width: (body.width - 3 * cc.gap) / 4; height: 70; radius: 22
                        color: modelData.on ? (cc.light ? "#ffffff" : "#f4f1fb") : (tM.containsMouse ? cc.tileHover : cc.tile)
                        border.color: cc.edge
                        Behavior on color { enabled: !cc.lite; ColorAnimation { duration: 180 } }
                        Column {
                            anchors.centerIn: parent; spacing: 6
                            LineIcon { anchors.horizontalCenter: parent.horizontalCenter; width: 20; height: 20; d: modelData.icon; color: modelData.on ? "#2a2540" : cc.ink }
                            Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.name; color: modelData.on ? "#2a2540" : cc.ink_(0.85)
                                   font.family: "Inter"; font.pixelSize: 11; font.weight: Font.DemiBold }
                        }
                        MouseArea {
                            id: tM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: cc.toggle(modelData.id)
                        }
                    }
                }
            }

            // ---- now playing ----
            Rectangle {
                visible: cc.media !== null
                width: body.width; height: 66; radius: 22
                color: cc.tile; border.color: cc.edge
                Rectangle {
                    x: 10; anchors.verticalCenter: parent.verticalCenter
                    width: 46; height: 46; radius: 12; clip: true
                    gradient: Gradient { GradientStop { position: 0; color: "#ff9a6b" } GradientStop { position: 1; color: "#6a4cff" } }
                    Image { anchors.fill: parent; source: cc.media ? (cc.media.art || "") : ""; fillMode: Image.PreserveAspectCrop; visible: status === Image.Ready }
                }
                Column {
                    x: 68; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 68 - 112
                    Text { width: parent.width; elide: Text.ElideRight; text: cc.media ? cc.media.title : ""; color: cc.ink; font.family: "Inter"; font.pixelSize: 13; font.weight: Font.DemiBold }
                    Text { width: parent.width; elide: Text.ElideRight; text: cc.media ? cc.media.artist : ""; color: cc.ink_(0.62); font.family: "Inter"; font.pixelSize: 11 }
                }
                Row {
                    anchors.right: parent.right; anchors.rightMargin: 10; anchors.verticalCenter: parent.verticalCenter; spacing: 4
                    Repeater {
                        model: [{ w: "previous", i: Ic.I.prev, big: false }, { w: "toggle", i: cc.media && cc.media.playing ? Ic.I.pause : Ic.I.play, big: true }, { w: "next", i: Ic.I.next, big: false }]
                        Rectangle {
                            required property var modelData
                            width: modelData.big ? 38 : 32; height: width; radius: width / 2
                            anchors.verticalCenter: parent.verticalCenter
                            color: modelData.big ? cc.ink_(0.16) : "transparent"
                            LineIcon { anchors.centerIn: parent; width: 14; height: 14; d: modelData.i; color: cc.ink }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: cc.media_(modelData.w) }
                        }
                    }
                }
            }

            // ---- you, the battery, and power ----
            Item {
                width: body.width; height: 40
                Rectangle {
                    id: avatar
                    anchors.verticalCenter: parent.verticalCenter
                    width: 34; height: 34; radius: 17
                    gradient: Gradient { GradientStop { position: 0; color: "#ffd16b" } GradientStop { position: 1; color: cc.accent } }
                    Text { anchors.centerIn: parent; text: (cc.userName || "U").charAt(0).toUpperCase(); color: "#1a1430"; font.family: "Inter"; font.pixelSize: 15; font.weight: Font.Bold }
                    // your photo, cut round (Settings > Users)
                    Image { id: facePic; anchors.fill: parent; visible: false; source: cc.phase === "open" ? cc.face : ""; cache: false
                            fillMode: Image.PreserveAspectCrop; sourceSize: Qt.size(68, 68); asynchronous: true }
                    Item { id: faceMask; anchors.fill: parent; visible: false; layer.enabled: true
                           Rectangle { anchors.fill: parent; radius: width / 2 } }
                    MultiEffect { anchors.fill: parent; source: facePic; visible: facePic.status === Image.Ready
                                  maskEnabled: true; maskSource: faceMask }
                }
                Column {
                    x: 44; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 44 - powerRow.width - 8
                    Text { width: parent.width; elide: Text.ElideRight; text: cc.userName; color: cc.ink; font.family: "Inter"; font.pixelSize: 13; font.weight: Font.DemiBold }
                    Text {
                        width: parent.width; elide: Text.ElideRight
                        text: cc.battery >= 0 ? cc.tr("cc_batt").replace("{n}", cc.battery) + (cc.charging ? " · " + cc.tr("cc_charging") : "") : cc.loc.toString(cc.now, "ddd d MMM")
                        color: cc.battery >= 0 && cc.battery < 20 && !cc.charging ? "#ff8a8d" : cc.ink_(0.62); font.family: "Inter"; font.pixelSize: 11
                    }
                }
                Row {
                    id: powerRow
                    anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; spacing: 6
                    Repeater {
                        model: [{ id: "lock", n: cc.tr("lock"), i: Ic.I.lock }, { id: "settings", n: cc.tr("d_settings"), i: Ic.I.gear },
                                { id: "restart", n: cc.tr("restart"), i: Ic.I.restart }, { id: "off", n: cc.tr("off"), i: Ic.I.power }]
                        Rectangle {
                            required property var modelData
                            property bool armed: false
                            width: armed ? sureT.implicitWidth + 24 : 36; height: 36; radius: 18
                            color: armed ? "#ff6b61" : pwM.containsMouse ? cc.tileHover : cc.tile
                            border.color: cc.edge
                            Behavior on width { enabled: !cc.lite; NumberAnimation { duration: 160 } }
                            LineIcon { visible: !parent.armed; anchors.centerIn: parent; width: 16; height: 16; d: modelData.i; color: cc.ink }
                            Text { id: sureT; visible: parent.armed; anchors.centerIn: parent; text: cc.tr("sure"); color: "#ffffff"; font.family: "Inter"; font.pixelSize: 12; font.weight: Font.DemiBold }
                            Timer { id: disarm; interval: 3000; onTriggered: parent.armed = false }
                            MouseArea {
                                id: pwM
                                anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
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
    }

    // ---- animations: grow out of the top-right corner ------
    ParallelAnimation {
        id: openFx
        NumberAnimation { target: panel; property: "opacity"; from: 0; to: 1; duration: 220 }
        NumberAnimation { target: panel; property: "scale"; from: 0.9; to: 1; duration: 380; easing.type: Easing.OutBack; easing.overshoot: 1.1 }
    }
    ParallelAnimation {
        id: closeFx
        NumberAnimation { target: panel; property: "opacity"; to: 0; duration: 200; easing.type: Easing.InQuad }
        NumberAnimation { target: panel; property: "scale"; to: 0.92; duration: 220; easing.type: Easing.InQuad }
        onStopped: { cc.phase = "hidden"; cc.closed() }
    }
}
