// Stage Manager's strip, like a Mac's: the apps you aren't using right now wait on the
// left as small tilted pictures of their windows, newest at the top, with the app's
// name under each. Click one to bring it to the middle; the one there takes its place.
// groups: [{ key, name, icon, wins: [{ address, toplevel }] }] (newest first, at most 4)
import QtQuick
import Quickshell.Wayland

Item {
    id: strip
    property var groups: []
    property bool lite: false
    property bool capture: true             // live pictures of the windows (Lite: icons only)
    signal pick(string key)

    readonly property real cardW: 150
    readonly property real cardH: 100
    readonly property real step: 150
    readonly property real top0: Math.max(60, (height - groups.length * step) / 2)

    Repeater {
        model: strip.groups
        Item {
            id: card
            required property var modelData
            required property int index
            width: strip.cardW + 40; height: strip.step
            x: 18
            y: strip.top0 + index * strip.step
            Behavior on y { enabled: !strip.lite; NumberAnimation { duration: 420; easing.type: Easing.OutCubic } }
            // arriving cards slide in from the middle of the screen, like a Mac
            opacity: 0
            transform: Translate { id: slide; x: strip.lite ? 0 : 260 }
            Component.onCompleted: {
                if (strip.lite) { opacity = 1; return }
                arrive.start()
            }
            ParallelAnimation {
                id: arrive
                NumberAnimation { target: card; property: "opacity"; to: 1; duration: 260; easing.type: Easing.OutCubic }
                NumberAnimation { target: slide; property: "x"; to: 0; duration: 460; easing.type: Easing.OutCubic }
            }

            Item {
                id: stack
                width: strip.cardW; height: strip.cardH
                // tilted towards the middle, like a Mac's strip; straighter when pointed at
                transform: Rotation {
                    origin.x: 0; origin.y: strip.cardH / 2
                    axis { x: 0; y: 1; z: 0 }
                    angle: hov.containsMouse ? 8 : 22
                    Behavior on angle { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
                }
                scale: hov.pressed ? 0.95 : (hov.containsMouse ? 1.06 : 1)
                Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

                // more than one window of the app: the others peek out behind
                Repeater {
                    model: Math.min(2, card.modelData.wins.length - 1)
                    Rectangle {
                        required property int index
                        x: 8 + index * 6; y: -6 - index * 5
                        width: strip.cardW - 16 - index * 12; height: strip.cardH; radius: 8
                        color: Qt.rgba(0.2, 0.2, 0.23, 0.9); border.color: Qt.rgba(1, 1, 1, 0.12)
                    }
                }
                Rectangle {
                    anchors.fill: parent; radius: 8; clip: true
                    color: Qt.rgba(0.16, 0.16, 0.18, 0.96)
                    border.color: Qt.rgba(1, 1, 1, 0.16)
                    // the app's icon, under the picture (it shows until the picture comes)
                    Image {
                        anchors.centerIn: parent; width: 46; height: 46
                        sourceSize: Qt.size(92, 92); source: card.modelData.icon || ""
                        visible: !(shot.visible && shot.hasContent)
                    }
                    ScreencopyView {
                        id: shot
                        anchors.fill: parent; anchors.margins: 1
                        visible: strip.capture && card.modelData.wins.length > 0 && card.modelData.wins[0].toplevel
                        captureSource: visible ? card.modelData.wins[0].toplevel : null
                        live: false
                        Timer { interval: 4000; running: shot.visible; repeat: true; triggeredOnStart: true; onTriggered: shot.captureFrame() }
                    }
                }
                // the app's small icon on the corner, like a Mac's
                Image {
                    x: strip.cardW - 22; y: strip.cardH - 22; width: 30; height: 30
                    sourceSize: Qt.size(60, 60); source: card.modelData.icon || ""
                }
            }
            Text {
                y: strip.cardH + 12; width: strip.cardW; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
                text: card.modelData.name
                color: "white"; style: Text.Raised; styleColor: Qt.rgba(0, 0, 0, 0.45)
                font.family: "Inter"; font.pixelSize: 12; font.weight: Font.Medium
            }
            MouseArea { id: hov; x: 0; y: -8; width: strip.cardW + 20; height: strip.cardH + 36; hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor; onClicked: strip.pick(card.modelData.key) }
        }
    }
}
