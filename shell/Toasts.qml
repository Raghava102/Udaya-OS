// Notification pop-ups, top right. Pure QtQuick: the shell keeps the list.
// items: [{ key, app, summary, body, iconUrl, urgent }]
import QtQuick

Item {
    id: toasts
    property var items: []
    property var theme: null
    readonly property color ink: theme ? theme.text : "#fff5eb"
    property bool lite: false
    signal activated(int key)
    signal dismissed(int key)

    readonly property color accent: theme ? theme.accent : "#ff8a4c"

    Column {
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 18
        spacing: 10

        Repeater {
            model: toasts.items
            Rectangle {
                id: toast
                required property var modelData
                width: 360
                height: Math.max(70, content.implicitHeight + 28)
                radius: 18
                color: toasts.theme ? Qt.rgba(Qt.color(toasts.theme.bg).r, Qt.color(toasts.theme.bg).g, Qt.color(toasts.theme.bg).b, 0.95) : Qt.rgba(0.094, 0.075, 0.165, 0.95)
                border.color: modelData.urgent ? "#ff6b61" : Qt.rgba(1, 0.86, 0.75, 0.18)
                opacity: 0
                transform: Translate { id: slide; x: 40 }
                Component.onCompleted: { if (toasts.lite) { opacity = 1; slide.x = 0 } else enter.start() }
                ParallelAnimation {
                    id: enter
                    NumberAnimation { target: toast; property: "opacity"; to: 1; duration: 250 }
                    NumberAnimation { target: slide; property: "x"; to: 0; duration: 350; easing.type: Easing.OutBack }
                }
                Rectangle {
                    x: 0; y: 14; width: 4; height: parent.height - 28; radius: 2
                    color: toasts.accent
                }
                Row {
                    id: content
                    x: 18; y: 14
                    width: parent.width - 54
                    spacing: 12
                    Image {
                        width: 36; height: 36
                        sourceSize: Qt.size(72, 72)
                        source: toast.modelData.iconUrl || ""
                        visible: status === Image.Ready
                    }
                    Column {
                        width: parent.width - 48
                        spacing: 2
                        Text {
                            width: parent.width; elide: Text.ElideRight
                            text: toast.modelData.app || ""
                            color: Qt.rgba(toasts.ink.r, toasts.ink.g, toasts.ink.b, 0.6); font.family: "Inter"; font.pixelSize: 11
                        }
                        Text {
                            width: parent.width; elide: Text.ElideRight
                            text: toast.modelData.summary || ""
                            color: toasts.ink; font.family: "Inter"; font.pixelSize: 14; font.weight: Font.DemiBold
                        }
                        Text {
                            width: parent.width; wrapMode: Text.WordWrap; maximumLineCount: 3; elide: Text.ElideRight
                            text: toast.modelData.body || ""
                            visible: text !== ""
                            textFormat: Text.PlainText
                            color: Qt.rgba(toasts.ink.r, toasts.ink.g, toasts.ink.b, 0.8); font.family: "Inter"; font.pixelSize: 12
                        }
                    }
                }
                MouseArea { anchors.fill: parent; onClicked: toasts.activated(toast.modelData.key) }
                Text {
                    anchors.right: parent.right; anchors.top: parent.top; anchors.margins: 10
                    text: "✕"; color: Qt.rgba(toasts.ink.r, toasts.ink.g, toasts.ink.b, 0.6); font.pixelSize: 13
                    MouseArea { anchors.fill: parent; anchors.margins: -8; onClicked: toasts.dismissed(toast.modelData.key) }
                }
            }
        }
    }
}
