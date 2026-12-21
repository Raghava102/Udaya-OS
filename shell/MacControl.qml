// The Control Center, laid out like a Mac's (macOS 26): one glass panel under the top bar,
// on the right. Wi-Fi and Bluetooth pills (click the round icon to switch, the words for
// the list), Now Playing, Flight mode, Focus (Do Not Disturb), Stage Manager, round
// buttons (screenshot, screen recording, warm light, Lite, dark mode, calculator), the
// Display and Sound sliders (Sound with its output picker) and Edit Controls.
// Same properties and signals as the older ControlCenter.qml, plus stage/dark.
import QtQuick
import "icons.js" as Ic

Item {
    id: cc
    property string userName: ""
    property string face: ""
    property date now: new Date()
    property var theme: null
    property var tr: function (k) { return k }
    property var loc: Qt.locale()
    property bool lite: false
    property string network: ""
    property int battery: -1
    property bool charging: false
    property bool wifi: true
    property bool bluetooth: false
    property bool silent: false
    property bool warm: false
    property bool flight: false
    property bool liteMode: false
    property bool stage: false              // Stage Manager
    property real brightness: -1
    property real volume: 0.5
    property bool muted: false
    property var media: null                // { title, artist, playing, art }
    property string mode: "everyday"
    property int screensCount: 1
    property string screensMode: "extend"

    signal pickScreens(string mode)
    signal pickMode(string mode)
    signal toggle(string what)              // wifi | bluetooth | silent | warm | flight | lite | mute | stage
    signal setBrightness(real v)
    signal setVolume(real v)
    signal media_(string what)
    signal action(string what)              // menu:wifi | menu:bluetooth | menu:sound | screenshot | record | dark | calculator | settings
    signal closed()

    property string phase: "hidden"
    readonly property bool light: theme ? theme.dark === false : false
    readonly property color ink: light ? "#1d1d1f" : "#ffffff"
    function ink_(a) { return Qt.rgba(ink.r, ink.g, ink.b, a) }
    readonly property color glass: lite ? (light ? "#f2f2f4" : "#28282c") : (light ? Qt.rgba(0.965, 0.965, 0.972, 0.74) : Qt.rgba(0.15, 0.15, 0.165, 0.62))
    readonly property color tile: light ? Qt.rgba(0, 0, 0, 0.06) : Qt.rgba(1, 1, 1, 0.1)
    readonly property color tileHover: light ? Qt.rgba(0, 0, 0, 0.1) : Qt.rgba(1, 1, 1, 0.16)
    readonly property color blue: "#0a7aff"

    function open() { phase = "open"; if (lite) { panel.opacity = 1; panel.scale = 1; return } openFx.restart() }
    function close() {
        if (phase !== "open") return
        phase = "closing"
        if (lite) { phase = "hidden"; closed(); return }
        closeFx.restart()
    }
    ParallelAnimation {
        id: openFx
        NumberAnimation { target: panel; property: "opacity"; from: 0; to: 1; duration: 180; easing.type: Easing.OutCubic }
        NumberAnimation { target: panel; property: "scale"; from: 0.94; to: 1; duration: 260; easing.type: Easing.OutBack; easing.overshoot: 0.8 }
    }
    SequentialAnimation {
        id: closeFx
        ParallelAnimation {
            NumberAnimation { target: panel; property: "opacity"; to: 0; duration: 140; easing.type: Easing.InCubic }
            NumberAnimation { target: panel; property: "scale"; to: 0.96; duration: 140; easing.type: Easing.InCubic }
        }
        ScriptAction { script: { cc.phase = "hidden"; cc.closed() } }
    }

    MouseArea { anchors.fill: parent; onClicked: cc.close() }

    readonly property int pad: 14
    readonly property int gap: 12
    readonly property real cell: (panel.width - 2 * pad - 3 * gap) / 4
    readonly property real pillW: 2 * cell + gap

    // paths for icons the icon set doesn't have
    readonly property string pStage: "M9 5h11a1 1 0 0 1 1 1v12a1 1 0 0 1-1 1H9a1 1 0 0 1-1-1V6a1 1 0 0 1 1-1zM3 7v4M3 13v4"
    readonly property string pShot: "M4 8V6a2 2 0 0 1 2-2h2M16 4h2a2 2 0 0 1 2 2v2M20 16v2a2 2 0 0 1-2 2h-2M8 20H6a2 2 0 0 1-2-2v-2M12 9a3 3 0 1 0 0 6a3 3 0 1 0 0-6z"
    readonly property string pRec: "M12 3a9 9 0 1 0 0 18a9 9 0 1 0 0-18z"
    readonly property string pDark: "M12 3a9 9 0 1 0 0 18a9 9 0 1 0 0-18zM12 3v18"
    readonly property string pCalc: "M7 3h10a2 2 0 0 1 2 2v14a2 2 0 0 1-2 2H7a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2zM8 7h8M8 12h.01M12 12h.01M16 12h.01M8 16h.01M12 16h.01M16 16h.01"
    readonly property string pAir: "M5 17a8 8 0 1 1 14 0M8.5 15a4 4 0 1 1 7 0M12 14v7"
    readonly property string pNote: "M9 18V5l12-2v13M6 15a3 3 0 1 0 0 6a3 3 0 1 0 0-6zM18 13a3 3 0 1 0 0 6a3 3 0 1 0 0-6z"

    Rectangle {
        id: panel
        anchors.right: parent.right; anchors.rightMargin: 10
        anchors.top: parent.top; anchors.topMargin: 38
        width: 344
        height: body.implicitHeight + 2 * cc.pad
        radius: 30
        color: cc.glass
        border.color: cc.light ? Qt.rgba(1, 1, 1, 0.85) : Qt.rgba(1, 1, 1, 0.16)
        transformOrigin: Item.TopRight
        opacity: 0; scale: 0.94
        MouseArea { anchors.fill: parent }
        Rectangle { x: 30; y: 1; width: parent.width - 60; height: 1; color: Qt.rgba(1, 1, 1, cc.light ? 0.9 : 0.22) }

        Column {
            id: body
            x: cc.pad; y: cc.pad
            width: parent.width - 2 * cc.pad
            spacing: cc.gap

            // Wi-Fi + Bluetooth (left) | Now Playing (right)
            Row {
                spacing: cc.gap
                Column {
                    spacing: cc.gap
                    Pill { name: "Wi-Fi"; icon: cc.wifi && !cc.flight ? Ic.I.wifi : Ic.I.wifiOff; on: cc.wifi && !cc.flight
                           sub: cc.flight ? cc.tr("cc_flightmode") : (cc.wifi ? (cc.network || cc.tr("cc_notconn")) : cc.tr("cc_off"))
                           onFlip: cc.toggle("wifi"); onMore: cc.action("menu:wifi") }
                    Pill { name: "Bluetooth"; icon: Ic.I.bluetooth; on: cc.bluetooth && !cc.flight
                           sub: cc.bluetooth && !cc.flight ? cc.tr("cc_on") : cc.tr("cc_off")
                           onFlip: cc.toggle("bluetooth"); onMore: cc.action("menu:bluetooth") }
                }
                Rectangle {
                    width: cc.pillW; height: 2 * 60 + cc.gap; radius: 28
                    color: npM.containsMouse ? cc.tileHover : cc.tile
                    Behavior on color { ColorAnimation { duration: 140 } }
                    MouseArea { id: npM; anchors.fill: parent; hoverEnabled: true }
                    Rectangle {
                        x: 14; y: 14; width: 44; height: 44; radius: 10; clip: true
                        color: cc.ink_(0.12)
                        Image { anchors.fill: parent; source: cc.media && cc.media.art ? cc.media.art : ""; fillMode: Image.PreserveAspectCrop; visible: status === Image.Ready }
                        LineIcon { visible: !(cc.media && cc.media.art); anchors.centerIn: parent; width: 20; height: 20; d: cc.pNote; color: cc.ink_(0.6) }
                    }
                    Column {
                        x: 14; anchors.bottom: parent.bottom; anchors.bottomMargin: 12
                        width: parent.width - 28; spacing: 1
                        Text { width: parent.width; elide: Text.ElideRight; text: cc.media ? (cc.media.title || "") : cc.tr("cc_notplaying")
                               color: cc.ink; font.family: "Inter"; font.pixelSize: 13; font.weight: Font.DemiBold }
                        Text { width: parent.width; elide: Text.ElideRight; visible: text !== ""; text: cc.media ? (cc.media.artist || "") : ""
                               color: cc.ink_(0.6); font.family: "Inter"; font.pixelSize: 12 }
                        Row {
                            topPadding: 6; spacing: 18
                            opacity: cc.media ? 1 : 0.45
                            Repeater {
                                model: [
                                    { w: "previous", d: "M11 7v10L4 12zM20 7v10l-7-5z" },
                                    { w: "toggle", d: cc.media && cc.media.playing ? "M8 6v12M16 6v12" : "M8 5v14l11-7z" },
                                    { w: "next", d: "M13 7v10l7-5zM4 7v10l7-5z" }
                                ]
                                Item {
                                    required property var modelData
                                    width: 22; height: 22
                                    scale: mbM.pressed ? 0.85 : 1
                                    Behavior on scale { NumberAnimation { duration: 90 } }
                                    LineIcon { anchors.fill: parent; d: modelData.d; color: cc.ink; stroke: modelData.w === "toggle" ? 2.6 : 2 }
                                    MouseArea { id: mbM; anchors.fill: parent; anchors.margins: -6; enabled: cc.media !== null; onClicked: cc.media_(modelData.w) }
                                }
                            }
                        }
                    }
                }
            }
            // Flight | Focus
            Row {
                spacing: cc.gap
                Pill { name: cc.tr("cc_flight"); icon: Ic.I.plane; on: cc.flight; sub: cc.flight ? cc.tr("cc_on") : cc.tr("cc_off"); onFlip: cc.toggle("flight"); onMore: cc.toggle("flight") }
                Pill { name: cc.tr("cc_focus"); icon: Ic.I.moon; on: cc.silent; onColor: "#5e5ce6"; sub: cc.silent ? cc.tr("cc_dnd") : cc.tr("cc_off"); onFlip: cc.toggle("silent"); onMore: cc.toggle("silent") }
            }
            // Stage Manager | screenshot | screen recording
            Row {
                spacing: cc.gap
                Pill { name: cc.tr("cc_stage"); icon: cc.pStage; on: cc.stage; small: true; sub: cc.stage ? cc.tr("cc_on") : cc.tr("cc_off"); onFlip: cc.toggle("stage"); onMore: cc.toggle("stage") }
                Round { d: cc.pShot; label: cc.tr("cc_shot"); onHit: cc.action("screenshot") }
                Round { d: cc.pRec; label: cc.tr("cc_record"); dotColor: "#ff453a"; onHit: cc.action("record") }
            }
            // warm light | Lite | dark mode | calculator
            Row {
                spacing: cc.gap
                Round { d: Ic.I.sun; label: cc.tr("cc_warm"); on: cc.warm; onColor: "#ff9f0a"; onHit: cc.toggle("warm") }
                Round { d: Ic.I.bolt; label: cc.tr("cc_lite"); on: cc.liteMode; onHit: cc.toggle("lite") }
                Round { d: cc.pDark; label: cc.tr("cc_dark"); on: !cc.light; fillHalf: true; onHit: cc.action("dark") }
                Round { d: cc.pCalc; label: cc.tr("cc_calc"); onHit: cc.action("calculator") }
            }
            // Display
            Rectangle {
                visible: cc.brightness >= 0
                width: parent.width; height: 70; radius: 26; color: cc.tile
                Text { x: 14; y: 10; text: cc.tr("cc_display"); color: cc.ink; font.family: "Inter"; font.pixelSize: 13; font.weight: Font.DemiBold }
                MacSlider { x: 14; y: 32; width: parent.width - 28; value: cc.brightness; icon: Ic.I.sun; ink: cc.ink; light: cc.light; onMoved: (v) => cc.setBrightness(Math.max(0.03, v)) }
            }
            // Sound
            Rectangle {
                width: parent.width; height: 70; radius: 26; color: cc.tile
                Text { x: 14; y: 10; text: cc.tr("cc_sound"); color: cc.ink; font.family: "Inter"; font.pixelSize: 13; font.weight: Font.DemiBold }
                MacSlider { x: 14; y: 32; width: parent.width - 28 - 38; value: cc.muted ? 0 : cc.volume; icon: cc.muted ? Ic.I.mute : Ic.I.volume; ink: cc.ink; light: cc.light; onMoved: (v) => cc.setVolume(v) }
                Rectangle {
                    anchors.right: parent.right; anchors.rightMargin: 12; y: 31
                    width: 30; height: 30; radius: 15
                    color: outM.containsMouse ? cc.tileHover : cc.ink_(0.14)
                    LineIcon { anchors.centerIn: parent; width: 16; height: 16; d: cc.pAir; color: cc.ink }
                    MouseArea { id: outM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: cc.action("menu:sound") }
                }
            }
            // Edit Controls
            Item {
                width: parent.width; height: 26
                Rectangle {
                    anchors.centerIn: parent
                    width: edT.implicitWidth + 26; height: 26; radius: 13
                    color: edM.containsMouse ? cc.tileHover : cc.tile
                    Text { id: edT; anchors.centerIn: parent; text: cc.tr("cc_edit"); color: cc.ink_(0.8); font.family: "Inter"; font.pixelSize: 12 }
                    MouseArea { id: edM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: cc.action("settings-cc") }
                }
            }
        }
    }

    // a wide tile: a round switch on the left (click to switch), the words (click for more)
    component Pill: Rectangle {
        id: pill
        property string name: ""
        property string sub: ""
        property string icon: ""
        property bool on: false
        property bool small: false
        property color onColor: cc.blue
        signal flip()
        signal more()
        width: cc.pillW; height: 60; radius: 30
        color: pM.containsMouse ? cc.tileHover : cc.tile
        Behavior on color { ColorAnimation { duration: 140 } }
        MouseArea { id: pM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: pill.more() }
        Rectangle {
            id: orb
            x: 10; anchors.verticalCenter: parent.verticalCenter
            width: 40; height: 40; radius: 20
            // on: white with the colour in the icon (blue), like a Mac; off: grey
            color: pill.on ? "#ffffff" : cc.ink_(cc.light ? 0.1 : 0.18)
            Behavior on color { ColorAnimation { duration: 180 } }
            scale: oM.pressed ? 0.9 : 1
            Behavior on scale { NumberAnimation { duration: 100; easing.type: Easing.OutCubic } }
            LineIcon { anchors.centerIn: parent; width: 20; height: 20; d: pill.icon; stroke: 2.1; color: pill.on ? pill.onColor : cc.ink }
            MouseArea { id: oM; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: pill.flip() }
        }
        Column {
            anchors.left: orb.right; anchors.leftMargin: 9; anchors.right: parent.right; anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            // a long name (Stage Manager) takes two lines instead of its "On/Off" line
            Text { width: parent.width; text: pill.name; color: cc.ink; font.family: "Inter"; font.pixelSize: 13; font.weight: Font.DemiBold
                   wrapMode: pill.small ? Text.WordWrap : Text.NoWrap; maximumLineCount: pill.small ? 2 : 1; elide: Text.ElideRight; lineHeight: 0.95 }
            Text { visible: !pill.small; width: parent.width; elide: Text.ElideRight; text: pill.sub; color: cc.ink_(0.62); font.family: "Inter"; font.pixelSize: 12 }
        }
    }

    // a round button
    component Round: Item {
        id: rnd
        property string d: ""
        property string label: ""
        property bool on: false
        property bool fillHalf: false
        property color onColor: cc.blue
        property color dotColor: "transparent"
        signal hit()
        width: cc.cell; height: 60
        Rectangle {
            anchors.centerIn: parent
            width: 60; height: 60; radius: 30
            color: rnd.on ? rnd.onColor : (rM.containsMouse ? cc.tileHover : cc.tile)
            Behavior on color { ColorAnimation { duration: 180 } }
            scale: rM.pressed ? 0.9 : 1
            Behavior on scale { NumberAnimation { duration: 100; easing.type: Easing.OutCubic } }
            LineIcon { anchors.centerIn: parent; width: 22; height: 22; d: rnd.d; color: rnd.on ? "#ffffff" : cc.ink }
            Rectangle { visible: rnd.dotColor !== Qt.color("transparent"); anchors.centerIn: parent; width: 8; height: 8; radius: 4; color: rnd.dotColor }
            Rectangle {     // the dark half of the dark-mode circle
                visible: rnd.fillHalf; clip: true
                x: parent.width / 2; y: parent.height / 2 - 8; width: 8; height: 16; color: "transparent"
                Rectangle { x: -8; width: 16; height: 16; radius: 8; color: rnd.on ? "#ffffff" : cc.ink }
            }
            MouseArea { id: rM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: rnd.hit() }
        }
    }
}
