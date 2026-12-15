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
    property bool charging: false
    property bool muted: false
    property real volume: 0.5
    property bool silent: false
    property bool h24: false
    property var tr: function (k) { return k }      // words in the user's language (from shell.qml)
    property var loc: Qt.locale()
    property date now: new Date()

    signal workspace(int id)
    signal launcher()
    signal control()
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
    }

    // middle: clock
    Text {
        anchors.centerIn: parent
        text: bar.loc.toString(bar.now, "dddd") + " " + Qt.formatTime(bar.now, bar.h24 ? "HH:mm" : "h:mm AP")
        color: bar.fg; font.family: "JetBrains Mono"; font.pixelSize: 13; font.weight: Font.DemiBold
        MouseArea { anchors.fill: parent; onClicked: bar.control() }
    }

    // right: tray + status
    Row {
        anchors.right: parent.right; anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        spacing: 12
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
            spacing: 12
            anchors.verticalCenter: parent.verticalCenter
            LineIcon { visible: bar.silent; width: 15; height: 15; d: Ic.I.bellOff; color: bar.fg; anchors.verticalCenter: parent.verticalCenter }
            LineIcon { width: 15; height: 15; d: bar.netOn ? Ic.I.wifi : Ic.I.wifiOff; color: bar.fg; anchors.verticalCenter: parent.verticalCenter }
            Row {
                spacing: 4; anchors.verticalCenter: parent.verticalCenter
                LineIcon { width: 15; height: 15; d: bar.muted ? Ic.I.mute : Ic.I.volume; color: bar.fg; anchors.verticalCenter: parent.verticalCenter }
                Text { text: Math.round(bar.volume * 100) + "%"; color: bar.fg; font.family: "JetBrains Mono"; font.pixelSize: 12; anchors.verticalCenter: parent.verticalCenter }
            }
            Row {
                visible: bar.battery >= 0
                spacing: 4; anchors.verticalCenter: parent.verticalCenter
                LineIcon { width: 15; height: 15; d: bar.charging ? Ic.I.bolt : Ic.I.battery; color: bar.battery < 20 && !bar.charging ? "#ff6b61" : bar.fg; anchors.verticalCenter: parent.verticalCenter }
                Text { text: bar.battery + "%"; color: bar.battery < 20 && !bar.charging ? "#ff6b61" : bar.fg; font.family: "JetBrains Mono"; font.pixelSize: 12; anchors.verticalCenter: parent.verticalCenter }
            }
            MouseArea { width: 1; height: 1 }
        }
    }
    // whole right side opens the Control Center (tray icons take their own clicks)
    MouseArea {
        z: -1
        anchors.right: parent.right; width: 220; height: parent.height
        onClicked: bar.control()
    }
}
