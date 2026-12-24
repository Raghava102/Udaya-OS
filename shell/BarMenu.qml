// The small menus under the top bar's icons, like a Mac's: Wi-Fi (switch and networks),
// Bluetooth (switch and devices) and Sound (volume and outputs). One at a time; a click
// outside or Esc closes it.
import QtQuick
import "icons.js" as Ic

Item {
    id: bm
    property string kind: ""                // wifi | bluetooth | sound | udaya (the sun at the top left)
    property real atX: 0                    // the icon's centre, in this item's coordinates
    property var theme: null
    property bool lite: false
    property var tr: function (k) { return k }
    property bool wifi: true
    property bool bluetooth: false
    property var nets: []                   // [{ ssid, signal, secure, active, known }]
    property var devs: []                   // [{ mac, name, connected, icon }]
    property var outs: []                   // [{ id, name, active }]
    property real volume: 0.5
    property bool muted: false
    property bool busy: false
    signal flip(string kind)
    signal pickNet(string ssid, bool secure, bool known)
    signal pickDev(string mac, bool connected)
    signal pickOut(var id)
    signal setVolume(real v)
    signal settings(string kind)
    signal act(string what)                 // the Udaya menu: sleep, restart, off, lock, switchuser
    property string userName: ""
    property string face: ""
    property int battery: -1
    property string battLeft: ""
    signal closed()

    readonly property bool light: theme ? theme.dark === false : false
    readonly property color ink: light ? "#1d1d1f" : "#ffffff"
    function ink_(a) { return Qt.rgba(ink.r, ink.g, ink.b, a) }
    readonly property color blue: "#0a7aff"

    property bool shown: false
    function open() { shown = true; keys.forceActiveFocus() }
    function close() { if (!shown) return; shown = false; gone.restart() }
    // gone at once: Hyprland's layer fade fades the menu and its blur together (a fade here
    // left the blur behind, smearing the app under the menu)
    Timer { id: gone; interval: 0; onTriggered: bm.closed() }

    MouseArea { anchors.fill: parent; onClicked: bm.close() }
    Item { id: keys; focus: true; Keys.onEscapePressed: bm.close() }

    Rectangle {
        id: menu
        width: bm.kind === "udaya" ? 236 : 300
        x: bm.kind === "udaya" ? 8 : bm.atX < 0 ? bm.width - width - 10 : Math.max(8, Math.min(bm.width - width - 8, bm.atX - width / 2))
        y: 36
        height: (bm.kind === "udaya" ? ucol.implicitHeight : col.implicitHeight) + 16
        radius: 16
        color: bm.lite ? (bm.light ? "#f4f4f6" : "#2a2a2e") : (bm.light ? Qt.rgba(0.965, 0.965, 0.972, 0.82) : Qt.rgba(0.16, 0.16, 0.175, 0.78))
        border.color: bm.light ? Qt.rgba(1, 1, 1, 0.85) : Qt.rgba(1, 1, 1, 0.16)
        opacity: bm.shown ? 1 : 0
        scale: bm.shown ? 1 : 0.96
        transformOrigin: Item.Top
        Behavior on opacity { enabled: !bm.lite; NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
        Behavior on scale { enabled: !bm.lite; NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
        MouseArea { anchors.fill: parent }

        // the Udaya menu: who you are, then Sleep / Restart / Shut down, then Lock / Switch user.
        // Restart and Shut down ask nothing: a small note counts 3, 2, 1 with Cancel (shell.qml).
        Column {
            id: ucol
            visible: bm.kind === "udaya"
            x: 6; y: 6; width: parent.width - 12
            Row {
                leftPadding: 8; topPadding: 4; bottomPadding: 8; spacing: 9
                Rectangle {
                    width: 30; height: 30; radius: 15
                    gradient: Gradient { orientation: Gradient.Horizontal
                        GradientStop { position: 0; color: "#ff8a5c" } GradientStop { position: 1; color: "#6a6fe0" } }
                    RoundImage { anchors.fill: parent; radius: width / 2; source: bm.shown ? bm.face : "" }
                    Text { anchors.centerIn: parent; z: -1
                           text: (bm.userName || "U").charAt(0).toUpperCase(); color: "white"; font.family: "Inter"; font.pixelSize: 13; font.weight: Font.Bold }
                }
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    Text { text: bm.userName; color: bm.ink; font.family: "Inter"; font.pixelSize: 13; font.weight: Font.DemiBold }
                    Text { visible: bm.battery >= 0; text: bm.tr("um_battery").replace("{p}", bm.battery) + (bm.battLeft ? " · " + bm.battLeft : "")
                           color: bm.ink_(0.6); font.family: "Inter"; font.pixelSize: 11 }
                }
            }
            Repeater {
                model: [{ id: "-" }, { id: "sleep", k: "lk_sleep", d: Ic.I.moon }, { id: "restart", k: "restart", d: Ic.I.restart },
                        { id: "off", k: "shutdown", d: Ic.I.power }, { id: "-" },
                        { id: "lock", k: "lock", d: Ic.I.lock, key: "Super+Esc" }, { id: "switchuser", k: "pw_switch", d: Ic.I.users }]
                Item {
                    required property var modelData
                    width: ucol.width; height: modelData.id === "-" ? 9 : 34
                    Rectangle { visible: modelData.id === "-"; anchors.verticalCenter: parent.verticalCenter; x: 8; width: parent.width - 16; height: 1; color: bm.ink_(0.1) }
                    Rectangle {
                        visible: modelData.id !== "-"
                        anchors.fill: parent; radius: 10
                        color: uM.containsMouse ? Qt.rgba(1, 0.71, 0.28, bm.light ? 0.28 : 0.16) : "transparent"
                        Behavior on color { enabled: !bm.lite; ColorAnimation { duration: 120 } }
                        LineIcon { x: 10; anchors.verticalCenter: parent.verticalCenter; width: 17; height: 17; d: modelData.d || ""; color: bm.ink; stroke: 1.9 }
                        Text { x: 38; anchors.verticalCenter: parent.verticalCenter; text: modelData.id === "-" ? "" : bm.tr(modelData.k)
                               color: bm.ink; font.family: "Inter"; font.pixelSize: 13 }
                        Text { anchors.right: parent.right; anchors.rightMargin: 10; anchors.verticalCenter: parent.verticalCenter
                               text: modelData.key || ""; color: bm.ink_(0.5); font.family: "Inter"; font.pixelSize: 11 }
                        MouseArea { id: uM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: { bm.close(); bm.act(modelData.id) } }
                    }
                }
            }
        }

        Column {
            id: col
            visible: bm.kind !== "udaya"
            x: 8; y: 8; width: parent.width - 16

            // title (+ switch for Wi-Fi and Bluetooth)
            Item {
                width: parent.width; height: 36
                Text { x: 8; anchors.verticalCenter: parent.verticalCenter
                       text: bm.kind === "wifi" ? "Wi-Fi" : bm.kind === "bluetooth" ? "Bluetooth" : bm.tr("cc_sound")
                       color: bm.ink; font.family: "Inter"; font.pixelSize: 14; font.weight: Font.DemiBold }
                Rectangle {
                    visible: bm.kind !== "sound"
                    readonly property bool on: bm.kind === "wifi" ? bm.wifi : bm.bluetooth
                    anchors.right: parent.right; anchors.rightMargin: 6; anchors.verticalCenter: parent.verticalCenter
                    width: 40; height: 24; radius: 12
                    color: on ? bm.blue : bm.ink_(0.22)
                    Behavior on color { ColorAnimation { duration: 160 } }
                    Rectangle {
                        width: 20; height: 20; radius: 10; y: 2; color: "#ffffff"
                        x: parent.on ? parent.width - width - 2 : 2
                        Behavior on x { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                    }
                    MouseArea { anchors.fill: parent; anchors.margins: -4; cursorShape: Qt.PointingHandCursor; onClicked: bm.flip(bm.kind) }
                }
            }
            // Sound: the volume
            Item {
                visible: bm.kind === "sound"
                width: parent.width; height: visible ? 40 : 0
                MacSlider { x: 8; y: 4; width: parent.width - 16; value: bm.muted ? 0 : bm.volume; icon: bm.muted ? Ic.I.mute : Ic.I.volume
                            ink: bm.ink; light: bm.light; onMoved: (v) => bm.setVolume(v) }
            }
            Rectangle { width: parent.width - 16; x: 8; height: 1; color: bm.ink_(0.12) }
            Text {
                visible: text !== ""
                x: 8; topPadding: 8; bottomPadding: 4
                text: bm.kind === "wifi" ? (bm.wifi ? bm.tr("bm_networks") : "") : bm.kind === "bluetooth" ? (bm.bluetooth ? bm.tr("bm_devices") : "") : bm.tr("bm_output")
                color: bm.ink_(0.55); font.family: "Inter"; font.pixelSize: 11; font.weight: Font.DemiBold
            }
            Text {
                visible: bm.busy && list.count === 0
                x: 8; topPadding: 4; bottomPadding: 6
                text: bm.tr("bm_looking"); color: bm.ink_(0.5); font.family: "Inter"; font.pixelSize: 12
            }
            Repeater {
                id: list
                model: bm.kind === "wifi" ? (bm.wifi ? bm.nets : []) : bm.kind === "bluetooth" ? (bm.bluetooth ? bm.devs : []) : bm.outs
                Rectangle {
                    required property var modelData
                    readonly property bool on: bm.kind === "wifi" ? modelData.active : bm.kind === "bluetooth" ? modelData.connected : modelData.active
                    width: col.width; height: 34; radius: 8
                    color: rowM.containsMouse ? bm.ink_(0.1) : "transparent"
                    Rectangle {
                        x: 6; anchors.verticalCenter: parent.verticalCenter
                        width: 26; height: 26; radius: 13
                        color: parent.on ? bm.blue : bm.ink_(0.16)
                        LineIcon { anchors.centerIn: parent; width: 14; height: 14; stroke: 2.3; color: parent.parent.on ? "#ffffff" : bm.ink
                                   d: bm.kind === "wifi" ? Ic.I.wifi : bm.kind === "bluetooth" ? "M3 18v-6a9 9 0 0 1 18 0v6M3 14h4v7H3zM17 14h4v7h-4z" : Ic.I.volume }
                    }
                    Text {
                        x: 42; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 42 - 70; elide: Text.ElideRight
                        text: bm.kind === "wifi" ? modelData.ssid : modelData.name
                        color: bm.ink; font.family: "Inter"; font.pixelSize: 13
                    }
                    Text {
                        anchors.right: parent.right; anchors.rightMargin: 10; anchors.verticalCenter: parent.verticalCenter
                        text: bm.kind === "bluetooth" && modelData.connected ? (modelData.battery >= 0 ? modelData.battery + "%" : bm.tr("bm_connected")) : ""
                        color: bm.ink_(0.5); font.family: "Inter"; font.pixelSize: 11
                    }
                    LineIcon {
                        visible: bm.kind === "wifi" && modelData.secure
                        anchors.right: parent.right; anchors.rightMargin: 10; anchors.verticalCenter: parent.verticalCenter
                        width: 13; height: 13; color: bm.ink_(0.5); d: "M6 11h12v10H6zM8 11V7a4 4 0 0 1 8 0v4"
                    }
                    MouseArea {
                        id: rowM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (bm.kind === "wifi") bm.pickNet(modelData.ssid, modelData.secure, modelData.known)
                            else if (bm.kind === "bluetooth") bm.pickDev(modelData.mac, modelData.connected)
                            else bm.pickOut(modelData.id)
                        }
                    }
                }
            }
            Rectangle { width: parent.width - 16; x: 8; height: 1; color: bm.ink_(0.12) }
            Item { width: 1; height: 4 }
            Rectangle {
                width: parent.width; height: 32; radius: 8
                color: sM.containsMouse ? bm.ink_(0.1) : "transparent"
                Text { x: 8; anchors.verticalCenter: parent.verticalCenter
                       text: bm.kind === "wifi" ? bm.tr("bm_wifiset") : bm.kind === "bluetooth" ? bm.tr("bm_btset") : bm.tr("bm_soundset")
                       color: bm.ink; font.family: "Inter"; font.pixelSize: 13 }
                MouseArea { id: sM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { bm.settings(bm.kind); bm.close() } }
            }
        }
    }
}
