// One notification, macOS Tahoe style: frosted glass, rounded, the app's icon on the left,
// app name and time on top, the title in bold, the message under it. Used for the pop-ups
// (Toasts.qml) and in the Notification Centre (NotifCenter.qml).
import QtQuick

Rectangle {
    id: card
    property var note: ({})          // { key, app, summary, body, iconUrl, urgent, time }
    property bool light: false
    property bool lite: false
    property bool slideIn: false
    property var tr: function (k) { return k }
    signal activated()
    signal dismissed()
    readonly property color ink: light ? "#1d1d1f" : "#f5f5f7"
    function ink_(a) { return Qt.rgba(ink.r, ink.g, ink.b, a) }
    function ago(t) {
        if (!t) return tr("nc_now")
        const m = Math.floor((Date.now() - t.getTime()) / 60000)
        return m < 1 ? tr("nc_now") : m < 60 ? tr("nc_min").replace("{n}", m) : Qt.formatTime(t, "h:mm AP")
    }

    width: 360
    height: Math.max(68, body.implicitHeight + 24)
    radius: 22
    color: light ? Qt.rgba(0.97, 0.97, 0.98, 0.86) : Qt.rgba(0.17, 0.17, 0.2, 0.82)
    border.color: note.urgent ? Qt.rgba(1, 0.42, 0.38, 0.8) : light ? Qt.rgba(0, 0, 0, 0.08) : Qt.rgba(1, 1, 1, 0.14)
    Rectangle { x: 22; y: 1; width: parent.width - 44; height: 1; color: Qt.rgba(1, 1, 1, card.light ? 0.9 : 0.18) }

    opacity: slideIn && !lite ? 0 : 1
    transform: Translate { id: slide; x: card.slideIn && !card.lite ? 60 : 0 }
    Component.onCompleted: if (slideIn && !lite) enter.start()
    ParallelAnimation {
        id: enter
        NumberAnimation { target: card; property: "opacity"; to: 1; duration: 220 }
        NumberAnimation { target: slide; property: "x"; to: 0; duration: 380; easing.type: Easing.OutCubic }
    }

    // the app's icon (or its first letter)
    Rectangle {
        id: ic
        x: 12; y: 12; width: 40; height: 40; radius: 10
        color: img.status === Image.Ready ? "transparent" : Qt.rgba(0.5, 0.5, 0.55, 0.5)
        Image { id: img; anchors.fill: parent; sourceSize: Qt.size(80, 80); smooth: true; source: card.note.iconUrl || "" }
        Text { anchors.centerIn: parent; visible: img.status !== Image.Ready; text: (card.note.app || "?").charAt(0).toUpperCase()
               color: "white"; font.family: "Inter"; font.pixelSize: 18; font.weight: Font.Bold }
    }
    Column {
        id: body
        x: 62; y: 11; width: parent.width - 62 - 14
        spacing: 1
        Item {
            width: parent.width; height: 16
            Text { width: parent.width - 70; elide: Text.ElideRight; text: card.note.app || ""
                   color: card.ink_(0.6); font.family: "Inter"; font.pixelSize: 12; font.weight: Font.Medium }
            Text { anchors.right: parent.right; text: card.ago(card.note.time); color: card.ink_(0.5); font.family: "Inter"; font.pixelSize: 11 }
        }
        Text {
            width: parent.width; elide: Text.ElideRight
            text: card.note.summary || ""
            color: card.ink; font.family: "Inter"; font.pixelSize: 14; font.weight: Font.DemiBold
        }
        Text {
            width: parent.width; wrapMode: Text.WordWrap; maximumLineCount: 3; elide: Text.ElideRight
            text: card.note.body || ""
            visible: text !== ""
            textFormat: Text.PlainText
            color: card.ink_(0.82); font.family: "Inter"; font.pixelSize: 13
        }
    }
    MouseArea { id: hov; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: card.activated() }
    // close: a small round button on the top-left corner, when you point at the card
    Rectangle {
        x: -6; y: -6; width: 22; height: 22; radius: 11
        visible: hov.containsMouse || xM.containsMouse
        color: card.light ? Qt.rgba(0.96, 0.96, 0.97, 0.98) : Qt.rgba(0.28, 0.28, 0.32, 0.98)
        border.color: card.ink_(0.15)
        Text { anchors.centerIn: parent; text: "✕"; color: card.ink_(0.75); font.pixelSize: 10; font.weight: Font.Bold }
        MouseArea { id: xM; anchors.fill: parent; anchors.margins: -4; hoverEnabled: true; onClicked: card.dismissed() }
    }
}
