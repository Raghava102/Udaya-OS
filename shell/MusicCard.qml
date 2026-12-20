// Desktop widget: what's playing (any app that speaks MPRIS: browsers, VLC, Spotify...),
// with its cover, a progress line and previous / play / next.
import QtQuick
import QtQuick.Effects
import "icons.js" as Ic

WidgetCard {
    id: w
    property var tr: function (k) { return k }
    property var player: null                // Mpris player from the shell
    title: w.tr("wg_music")
    icon: Ic.I.music
    note: w.player ? (w.player.identity || "") : ""
    header: !w.small

    function fmt(s) {
        if (!(s > 0)) return "0:00"
        s = Math.floor(s)
        return Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0")
    }
    // MPRIS doesn't send the position by itself: ask for it every second while playing
    Timer { interval: 1000; repeat: true; running: w.visible && !!w.player && w.player.isPlaying
            onTriggered: if (w.player) w.player.positionChanged() }

    Column {
        visible: !w.player
        width: w.content.width; spacing: 8; y: w.small ? 8 : 4
        LineIcon { visible: w.small; width: 30; height: 30; d: Ic.I.music; color: w.accent }
        Text { width: parent.width; wrapMode: Text.WordWrap
               text: w.tr("mu_none"); color: w.ink_(0.6); font.family: "Inter"; font.pixelSize: w.small ? 12 : 14 }
    }
    // the cover: small and medium on the left / top, large across the top
    readonly property real coverW: w.small ? 70 : w.large ? w.content.width : w.content.height
    readonly property real coverH: w.small ? 70 : w.large ? 168 : w.content.height
    Item {
        visible: !!w.player
        width: w.content.width; height: w.content.height
        Rectangle {
            id: coverBack
            width: w.coverW; height: w.coverH; radius: w.small ? 14 : 16
            gradient: Gradient {
                GradientStop { position: 0; color: Qt.lighter(w.accent, 1.3) }
                GradientStop { position: 1; color: "#6a4cff" }
            }
            LineIcon { anchors.centerIn: parent; width: w.small ? 28 : 36; height: width; d: Ic.I.music; color: "white"; visible: art.status !== Image.Ready }
        }
        Image { id: art; anchors.fill: coverBack; visible: false; fillMode: Image.PreserveAspectCrop; asynchronous: true
                source: w.player ? (w.player.trackArtUrl || "") : ""; sourceSize: Qt.size(400, 400) }
        Item { id: artMask; anchors.fill: coverBack; visible: false; layer.enabled: true
               Rectangle { anchors.fill: parent; radius: coverBack.radius } }
        MultiEffect { anchors.fill: coverBack; source: art; maskEnabled: true; maskSource: artMask; visible: art.status === Image.Ready }

        // small: play / pause beside the cover
        Rectangle {
            visible: w.small
            anchors.right: parent.right; y: 10
            width: 46; height: 46; radius: 23; color: w.accent
            LineIcon { anchors.centerIn: parent; width: 18; height: 18; d: w.player && w.player.isPlaying ? Ic.I.pause : Ic.I.play; color: w.onAccent }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: if (w.player) w.player.togglePlaying() }
        }

        readonly property real tx: w.small || w.large ? 0 : coverBack.width + 16
        readonly property real ty: w.small ? coverBack.height + 10 : w.large ? coverBack.height + 12 : 0
        readonly property real tw: width - tx
        Column {
            x: parent.tx; y: parent.ty; width: parent.tw; spacing: 2
            Text { width: parent.width; elide: Text.ElideRight; text: w.player ? (w.player.trackTitle || w.player.identity) : ""
                   color: w.ink; font.family: "Inter"; font.pixelSize: w.small ? 13 : 16; font.weight: Font.Bold
                   horizontalAlignment: w.large ? Text.AlignHCenter : Text.AlignLeft }
            Text { width: parent.width; elide: Text.ElideRight; text: w.player ? (w.player.trackArtist || "") : ""
                   color: w.ink_(0.65); font.family: "Inter"; font.pixelSize: w.small ? 11 : 13
                   horizontalAlignment: w.large ? Text.AlignHCenter : Text.AlignLeft }
        }
        // progress
        Item {
            x: parent.tx; y: w.large ? parent.ty + 46 : 44; width: parent.tw; height: 20
            visible: !w.small && !!w.player && w.player.length > 0
            Rectangle {
                y: 4; width: parent.width; height: 4; radius: 2; color: w.ink_(0.14)
                Rectangle { width: w.player && w.player.length > 0 ? parent.width * Math.min(1, w.player.position / w.player.length) : 0
                            height: parent.height; radius: 2; color: w.accent }
            }
            Text { y: 10; text: w.fmt(w.player ? w.player.position : 0); color: w.ink_(0.5); font.family: "Inter"; font.pixelSize: 10 }
            Text { y: 10; anchors.right: parent.right; text: w.fmt(w.player ? w.player.length : 0); color: w.ink_(0.5); font.family: "Inter"; font.pixelSize: 10 }
        }
        Row {
            visible: !w.small
            x: w.large ? (parent.width - width) / 2 : parent.tx
            y: w.large ? parent.height - 46 : parent.height - 42
            spacing: 10
            Repeater {
                model: [{ a: "prev", i: Ic.I.prev, big: false }, { a: "play", i: w.player && w.player.isPlaying ? Ic.I.pause : Ic.I.play, big: true },
                        { a: "next", i: Ic.I.next, big: false }]
                Rectangle {
                    required property var modelData
                    width: modelData.big ? (w.large ? 46 : 40) : (w.large ? 38 : 32); height: width; radius: width / 2
                    anchors.verticalCenter: parent.verticalCenter
                    color: modelData.big ? w.accent : bM.containsMouse ? w.ink_(0.14) : w.ink_(0.07)
                    LineIcon { anchors.centerIn: parent; width: modelData.big ? 17 : 14; height: width; d: modelData.i
                               color: modelData.big ? w.onAccent : w.ink }
                    MouseArea {
                        id: bM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (!w.player) return
                            if (modelData.a === "play") w.player.togglePlaying()
                            else if (modelData.a === "next" && w.player.canGoNext) w.player.next()
                            else if (modelData.a === "prev" && w.player.canGoPrevious) w.player.previous()
                        }
                    }
                }
            }
        }
    }
}
