// On-screen display for volume, brightness and short messages, above the dock.
import QtQuick
import "icons.js" as Ic

Item {
    id: osd
    property var theme: null
    readonly property color ink: theme ? theme.text : "#fff5eb"
    property bool lite: false
    property string kind: "volume"       // volume | brightness | keyboard | microphone | text
    property int value: -1               // percent, -1 for text only
    property string text: ""
    readonly property color accent: theme ? theme.accent : "#ff8a4c"

    function show(k, v, t) {
        kind = k; value = v; text = t || ""
        hideTimer.restart()
        if (lite) { box.opacity = 1; return }
        if (box.opacity < 1) fadeIn.restart()
    }

    width: 300; height: 64

    Rectangle {
        id: box
        anchors.fill: parent
        radius: 22
        opacity: 0
        visible: opacity > 0
        color: osd.theme ? Qt.rgba(Qt.color(osd.theme.bg).r, Qt.color(osd.theme.bg).g, Qt.color(osd.theme.bg).b, 0.94) : Qt.rgba(0.094, 0.075, 0.165, 0.94)
        border.color: Qt.rgba(1, 0.86, 0.75, 0.18)

        LineIcon {
            x: 20; anchors.verticalCenter: parent.verticalCenter
            width: 22; height: 22
            color: osd.ink
            d: osd.kind === "brightness" || osd.kind === "keyboard" ? Ic.I.bright
               : osd.kind === "volume" ? (osd.value === 0 ? Ic.I.mute : Ic.I.volume)
               : osd.kind === "microphone" ? Ic.I.bell : Ic.I.sun
        }
        Item {
            visible: osd.value >= 0
            x: 58; width: parent.width - 58 - 62; height: 8
            anchors.verticalCenter: parent.verticalCenter
            Rectangle { anchors.fill: parent; radius: 4; color: Qt.rgba(1, 1, 1, 0.12) }
            Rectangle {
                width: parent.width * Math.max(0, Math.min(1, osd.value / 100)); height: parent.height; radius: 4
                color: osd.accent
                Behavior on width { enabled: !osd.lite; NumberAnimation { duration: 120 } }
            }
        }
        Text {
            visible: osd.value >= 0
            anchors.right: parent.right; anchors.rightMargin: 18; anchors.verticalCenter: parent.verticalCenter
            text: osd.value + "%"; color: osd.ink; font.family: "Inter"; font.pixelSize: 14; font.weight: Font.DemiBold
        }
        Text {
            visible: osd.value < 0
            x: 58; width: parent.width - 76; anchors.verticalCenter: parent.verticalCenter
            elide: Text.ElideRight
            text: osd.text; color: osd.ink; font.family: "Inter"; font.pixelSize: 15; font.weight: Font.DemiBold
        }
    }
    NumberAnimation { id: fadeIn; target: box; property: "opacity"; to: 1; duration: 150 }
    Timer {
        id: hideTimer; interval: 1600
        onTriggered: { if (osd.lite) box.opacity = 0; else fadeOut.restart() }
    }
    NumberAnimation { id: fadeOut; target: box; property: "opacity"; to: 0; duration: 300 }
}
