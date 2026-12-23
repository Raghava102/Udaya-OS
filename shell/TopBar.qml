// Udaya Tile top bar (Omarchy-style): Udaya mark and workspaces on the left,
// the clock in the middle, tray and status on the right. Pure QtQuick.
import QtQuick
import "icons.js" as Ic

Item {
    id: bar
    property var theme: null
    property var workspaces: []          // [{ id, active, occupied }]
    property var tray: []                // [{ icon, title }]
    property bool netOn: true
    property int battery: -1
    property bool batteryPercent: true     // Settings > Battery and power
    property bool charging: false
    property bool saver: false            // Battery saver on: the battery turns amber, like an iPhone's Low Power Mode
    property bool recording: false        // the screen is being recorded: a red Stop button
    property real recSince: 0
    signal stopRec()
    property bool muted: false
    property real volume: 0.5
    property bool silent: false
    property bool h24: false
    property var tr: function (k) { return k }      // words in the user's language (from shell.qml)
    property var loc: Qt.locale()
    property date now: new Date()
    property string winTitle: ""         // the window in front ("" = none)
    property var minimized: []           // [{ address, title, cls }]
    property bool showMin: false
    property string hint: ""

    signal workspace(int id)
    signal winClose()
    signal winMinimize()
    signal winMaximize()
    signal restore(string address)
    signal launcher()
    signal control()
    signal menu(string kind, real x)    // a status icon was clicked: its small menu (wifi | bluetooth | sound)
    property bool btOn: false
    property bool micOn: false          // an app is listening: orange dot, like a Mac
    property bool camOn: false          // an app has the camera: green dot
    property var barCtls: []            // controls put in the menu bar: [{ id, d, on, name }]
    signal barHit(string id)
    signal notes()                    // the clock opens the Notification Centre
    signal trayClicked(int index, int button, real x, real y)

    readonly property color bg: theme ? theme.bg : "#16121f"
    readonly property color fg: theme ? theme.text : "#fff5eb"
    readonly property color muted_: theme ? theme.muted : "#8a8099"
    readonly property color accent: theme ? theme.accent : "#ff8a4c"

    implicitHeight: 30

    Rectangle { anchors.fill: parent; color: bar.bg; opacity: 0.96 }

    // left: Udaya mark + workspaces
    Row {
        anchors.left: parent.left; anchors.leftMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        spacing: 6
        Item {
            width: 22; height: 22
            anchors.verticalCenter: parent.verticalCenter
            Rectangle {   // half sun
                width: 16; height: 8; clip: true; color: "transparent"
                anchors.horizontalCenter: parent.horizontalCenter; y: 5
                Rectangle { width: 16; height: 16; radius: 8; color: bar.accent }
            }
            Rectangle { x: 3; y: 15; width: 16; height: 2; radius: 1; color: bar.accent; opacity: 0.7 }
            MouseArea { anchors.fill: parent; anchors.margins: -4; onClicked: bar.launcher() }
        }
        Item { width: 4; height: 1 }
        Repeater {
            model: bar.workspaces
            Rectangle {
                required property var modelData
                anchors.verticalCenter: parent.verticalCenter
                width: modelData.active ? 26 : 18; height: 18; radius: 9
                color: modelData.active ? bar.accent : wsMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.1) : "transparent"
                Behavior on width { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                Text {
                    anchors.centerIn: parent
                    text: modelData.id
                    color: modelData.active ? bar.bg : modelData.occupied ? bar.fg : bar.muted_
                    font.family: "JetBrains Mono"; font.pixelSize: 12; font.weight: modelData.active ? Font.Bold : Font.Normal
                }
                MouseArea { id: wsMouse; anchors.fill: parent; hoverEnabled: true; onClicked: bar.workspace(modelData.id) }
            }
        }

        // the window in front: close · minimise · maximise, with its name.
        // For people who don't know the keys yet (Super+W, Super+M, Super+F).
        Rectangle { visible: bar.winTitle !== ""; width: 1; height: 14; color: Qt.rgba(bar.fg.r, bar.fg.g, bar.fg.b, 0.18); anchors.verticalCenter: parent.verticalCenter }
        Row {
            visible: bar.winTitle !== ""
            anchors.verticalCenter: parent.verticalCenter
            spacing: 7
            Repeater {
                model: [{ c: "#ff5f57", line: "#7a1d17", kind: "close", key: "k_close", hint: "Super + W" },
                        { c: "#febc2e", line: "#7a5207", kind: "min", key: "k_min", hint: "Super + M" },
                        { c: "#28c840", line: "#0b5a17", kind: "max", key: "k_max", hint: "Super + F" }]
                Rectangle {
                    id: light
                    required property var modelData
                    anchors.verticalCenter: parent.verticalCenter
                    width: 15; height: 15; radius: 7.5
                    color: modelData.c
                    border.color: Qt.darker(modelData.c, 1.25); border.width: 1
                    scale: lMouse.pressed ? 0.88 : lMouse.containsMouse ? 1.12 : 1
                    Behavior on scale { NumberAnimation { duration: 110 } }
                    // the sign is always drawn, so nobody has to guess
                    Rectangle {     // × arm 1 / − / ⤢ diagonal
                        anchors.centerIn: parent
                        width: modelData.kind === "max" ? 6 : 8; height: modelData.kind === "max" ? 6 : 1.6; radius: 0.8
                        color: modelData.kind === "max" ? "transparent" : light.modelData.line
                        rotation: modelData.kind === "close" ? 45 : 0
                        border.width: modelData.kind === "max" ? 1.6 : 0; border.color: light.modelData.line
                    }
                    Rectangle {
                        visible: modelData.kind === "close"
                        anchors.centerIn: parent; width: 8; height: 1.6; radius: 0.8
                        color: light.modelData.line; rotation: -45
                    }
                    MouseArea {
                        id: lMouse
                        anchors.fill: parent; anchors.margins: -3
                        hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onContainsMouseChanged: bar.hint = containsMouse ? bar.tr(modelData.key) + "  ·  " + modelData.hint : ""
                        onClicked: modelData.kind === "close" ? bar.winClose() : modelData.kind === "min" ? bar.winMinimize() : bar.winMaximize()
                    }
                }
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                // while pointing at a button: what it does and its key, instead of the name
                text: bar.hint || bar.winTitle
                width: Math.min(implicitWidth, 260); elide: Text.ElideRight
                color: bar.fg; font.family: "Inter"; font.pixelSize: 12; font.weight: Font.Medium
                leftPadding: 2
            }
        }

    }

    // middle: clock
    Text {
        anchors.centerIn: parent
        text: bar.loc.toString(bar.now, "dddd") + " " + Qt.formatTime(bar.now, bar.h24 ? "HH:mm" : "h:mm AP")
        color: bar.fg; font.family: "JetBrains Mono"; font.pixelSize: 13; font.weight: Font.DemiBold
        MouseArea { anchors.fill: parent; onClicked: bar.notes() }
    }

    // right: tray + status
    Row {
        anchors.right: parent.right; anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        spacing: 12
        Row {
            spacing: 6
            anchors.verticalCenter: parent.verticalCenter
            // minimised windows: a chip; click to see them, click one to bring it back
            Rectangle {
                visible: bar.minimized.length > 0
                anchors.verticalCenter: parent.verticalCenter
                height: 20; radius: 10
                width: minRow.implicitWidth + 16
                color: minMouse.containsMouse || bar.showMin ? Qt.rgba(bar.fg.r, bar.fg.g, bar.fg.b, 0.14) : Qt.rgba(bar.fg.r, bar.fg.g, bar.fg.b, 0.07)
                Row {
                    id: minRow
                    anchors.centerIn: parent; spacing: 5
                    Rectangle { width: 8; height: 2; radius: 1; color: "#febc2e"; anchors.verticalCenter: parent.verticalCenter }
                    Text { text: bar.minimized.length; color: bar.fg; font.family: "JetBrains Mono"; font.pixelSize: 11; anchors.verticalCenter: parent.verticalCenter }
                }
                MouseArea { id: minMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: bar.showMin = !bar.showMin }
            }
            Repeater {
                model: bar.showMin ? bar.minimized : []
                Rectangle {
                    required property var modelData
                    anchors.verticalCenter: parent.verticalCenter
                    height: 20; radius: 10
                    width: Math.min(mT.implicitWidth, 150) + 18
                    color: rMouse.containsMouse ? bar.accent : Qt.rgba(bar.fg.r, bar.fg.g, bar.fg.b, 0.1)
                    Text {
                        id: mT; anchors.centerIn: parent
                        width: Math.min(implicitWidth, 150); elide: Text.ElideRight
                        text: modelData.title || modelData.cls
                        color: rMouse.containsMouse ? bar.bg : bar.fg; font.family: "Inter"; font.pixelSize: 11
                    }
                    MouseArea {
                        id: rMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: { bar.restore(modelData.address); if (bar.minimized.length <= 1) bar.showMin = false }
                    }
                }
            }
        }
        Repeater {
            model: bar.tray
            Image {
                required property var modelData
                required property int index
                anchors.verticalCenter: parent.verticalCenter
                width: 16; height: 16; sourceSize: Qt.size(32, 32)
                source: modelData.icon || ""
                MouseArea {
                    anchors.fill: parent; anchors.margins: -4
                    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                    onClicked: (m) => {
                        const p = mapToItem(bar, m.x, m.y)
                        bar.trayClicked(index, m.button === Qt.RightButton ? 2 : m.button === Qt.MiddleButton ? 3 : 1, p.x, p.y)
                    }
                }
            }
        }
        Rectangle { visible: bar.tray.length > 0; width: 1; height: 14; color: Qt.rgba(1, 1, 1, 0.15); anchors.verticalCenter: parent.verticalCenter }
        Row {
            spacing: 4
            anchors.verticalCenter: parent.verticalCenter
            LineIcon { visible: bar.silent; width: 15; height: 15; d: Ic.I.moon; color: bar.fg; anchors.verticalCenter: parent.verticalCenter }
            // controls you put in the menu bar (Control Center > Edit Controls), like a Mac
            Repeater {
                model: bar.barCtls
                Rectangle {
                    required property var modelData
                    anchors.verticalCenter: parent.verticalCenter
                    width: 28; height: 22; radius: 6
                    color: modelData.on ? Qt.rgba(bar.fg.r, bar.fg.g, bar.fg.b, 0.22)
                                        : (bcM.containsMouse ? Qt.rgba(bar.fg.r, bar.fg.g, bar.fg.b, 0.14) : "transparent")
                    LineIcon { anchors.centerIn: parent; width: 15; height: 15; d: modelData.d; color: bar.fg }
                    MouseArea { id: bcM; anchors.fill: parent; hoverEnabled: true; onClicked: bar.barHit(modelData.id)
                                onContainsMouseChanged: bar.hint = containsMouse ? modelData.name : "" }
                }
            }
            // like a Mac: each status icon opens its own small menu
            Repeater {
                model: [
                    { kind: "sound", d: bar.muted ? Ic.I.mute : Ic.I.volume, show: true }
                ]
                Rectangle {
                    required property var modelData
                    visible: modelData.show
                    anchors.verticalCenter: parent.verticalCenter
                    width: 28; height: 22; radius: 6
                    color: smM.containsMouse ? Qt.rgba(bar.fg.r, bar.fg.g, bar.fg.b, 0.14) : "transparent"
                    LineIcon { anchors.centerIn: parent; width: 15; height: 15; d: modelData.d; color: bar.fg }
                    MouseArea { id: smM; anchors.fill: parent; hoverEnabled: true
                                onClicked: { const p = mapToItem(bar, width / 2, 0); bar.menu(modelData.kind, p.x) } }
                }
            }
            // recording the screen: a red button that stops it, with the time
            Rectangle {
                visible: bar.recording
                anchors.verticalCenter: parent.verticalCenter
                width: recRow.implicitWidth + 16; height: 22; radius: 11
                color: recM.containsMouse ? "#ff5a4f" : Qt.rgba(1, 0.3, 0.27, 0.9)
                property real tick: 0
                Timer { interval: 1000; repeat: true; running: bar.recording; onTriggered: parent.tick = Date.now() }
                Row {
                    id: recRow; anchors.centerIn: parent; spacing: 6
                    Rectangle { width: 8; height: 8; radius: 2; color: "white"; anchors.verticalCenter: parent.verticalCenter }
                    Text { color: "white"; font.family: "Inter"; font.pixelSize: 12; font.weight: Font.DemiBold; anchors.verticalCenter: parent.verticalCenter
                           text: { const s = Math.max(0, Math.floor(((parent.parent.tick || Date.now()) - bar.recSince) / 1000)); return Math.floor(s / 60) + ":" + ("0" + s % 60).slice(-2) } }
                }
                MouseArea { id: recM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: bar.stopRec() }
            }
            Row {
                visible: bar.battery >= 0
                leftPadding: 4; rightPadding: 4
                spacing: 4; anchors.verticalCenter: parent.verticalCenter
                readonly property color c: bar.saver ? "#ffb547" : (bar.battery < 20 && !bar.charging ? "#ff6b61" : bar.fg)
                Text { visible: bar.batteryPercent; text: bar.battery + "%"; color: parent.c; font.family: "Inter"; font.pixelSize: 12; font.weight: bar.saver ? Font.DemiBold : Font.Normal; anchors.verticalCenter: parent.verticalCenter }
                // the battery, filled to its level (amber with Battery saver on)
                Item {
                    width: 22; height: 12; anchors.verticalCenter: parent.verticalCenter
                    Rectangle { width: 19; height: 11; radius: 3; color: "transparent"; border.color: Qt.rgba(parent.parent.c.r, parent.parent.c.g, parent.parent.c.b, 0.75); border.width: 1.2 }
                    Rectangle { x: 20; y: 3.5; width: 1.6; height: 4; radius: 0.8; color: Qt.rgba(parent.parent.c.r, parent.parent.c.g, parent.parent.c.b, 0.75) }
                    Rectangle { x: 2; y: 2; height: 7; radius: 1.6; width: Math.max(2, 15 * Math.max(0, Math.min(100, bar.battery)) / 100); color: parent.parent.c }
                    LineIcon { visible: bar.charging; anchors.centerIn: parent; anchors.horizontalCenterOffset: -1; width: 10; height: 10; d: Ic.I.bolt; color: bar.theme && bar.theme.dark === false ? "white" : "#1b1c22"; stroke: 2.4 }
                }
            }
            // the Control Center: the switches icon, like a Mac's (with the camera / microphone dot)
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: 30; height: 22; radius: 6
                color: ccM.containsMouse ? Qt.rgba(bar.fg.r, bar.fg.g, bar.fg.b, 0.14) : "transparent"
                LineIcon { anchors.centerIn: parent; width: 16; height: 16; color: bar.fg
                           d: "M6 4h12a3 3 0 0 1 0 6H6a3 3 0 0 1 0-6zM8 7h.01M6 14h12a3 3 0 0 1 0 6H6a3 3 0 0 1 0-6zM16 17h.01" }
                MouseArea { id: ccM; anchors.fill: parent; hoverEnabled: true; onClicked: bar.control()
                            onContainsMouseChanged: bar.hint = containsMouse && (bar.camOn || bar.micOn)
                                ? bar.tr(bar.camOn ? "pv_cam_on" : "pv_mic_on") : "" }
                Rectangle {
                    visible: bar.camOn || bar.micOn
                    width: 7; height: 7; radius: 3.5
                    anchors.right: parent.right; anchors.top: parent.top; anchors.rightMargin: 1; anchors.topMargin: 0
                    color: bar.camOn ? "#30d158" : "#ff9f0a"
                    SequentialAnimation on opacity {
                        running: parent.visible; loops: 1
                        NumberAnimation { from: 0; to: 1; duration: 300 }
                    }
                }
            }
        }
    }

}
