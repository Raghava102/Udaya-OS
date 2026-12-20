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
    height: 56 + 150

    function fmt(s) {
        if (!(s > 0)) return "0:00"
        s = Math.floor(s)
        return Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0")
    }
    // MPRIS doesn't send the position by itself: ask for it every second while playing
    Timer { interval: 1000; repeat: true; running: w.visible && !!w.player && w.player.isPlaying
            onTriggered: if (w.player) w.player.positionChanged() }

    Text {
        visible: !w.player
        width: w.content.width; wrapMode: Text.WordWrap; y: 8
        text: w.tr("mu_none"); color: w.ink_(0.6); font.family: "Inter"; font.pixelSize: 14
    }
    Item {
        visible: !!w.player
        width: w.content.width; height: 130
        // the cover, with rounded corners
        Rectangle {
            id: coverBack
            width: 96; height: 96; radius: 16
            gradient: Gradient {
                GradientStop { position: 0; color: Qt.lighter(w.accent, 1.3) }
                GradientStop { position: 1; color: "#6a4cff" }
            }
            LineIcon { anchors.centerIn: parent; width: 36; height: 36; d: Ic.I.music; color: "white"; visible: art.status !== Image.Ready }
        }
        Image { id: art; anchors.fill: coverBack; visible: false; fillMode: Image.PreserveAspectCrop; asynchronous: true
                source: w.player ? (w.player.trackArtUrl || "") : ""; sourceSize: Qt.size(192, 192) }
        Item { id: artMask; anchors.fill: coverBack; visible: false; layer.enabled: true
               Rectangle { anchors.fill: parent; radius: 16 } }
        MultiEffect { anchors.fill: coverBack; source: art; maskEnabled: true; maskSource: artMask; visible: art.status === Image.Ready }

        Column {
            x: 112; width: parent.width - 112; spacing: 3; y: 2
            Text { width: parent.width; elide: Text.ElideRight; text: w.player ? (w.player.trackTitle || w.player.identity) : ""
                   color: w.ink; font.family: "Inter"; font.pixelSize: 16; font.weight: Font.Bold }
            Text { width: parent.width; elide: Text.ElideRight; text: w.player ? (w.player.trackArtist || "") : ""
                   color: w.ink_(0.65); font.family: "Inter"; font.pixelSize: 13 }
        }
        // progress
        Item {
            x: 112; y: 50; width: parent.width - 112; height: 20
            visible: !!w.player && w.player.length > 0
            Rectangle {
                y: 4; width: parent.width; height: 4; radius: 2; color: w.ink_(0.14)
                Rectangle { width: w.player && w.player.length > 0 ? parent.width * Math.min(1, w.player.position / w.player.length) : 0
                            height: parent.height; radius: 2; color: w.accent }
            }
            Text { y: 10; text: w.fmt(w.player ? w.player.position : 0); color: w.ink_(0.5); font.family: "Inter"; font.pixelSize: 10 }
            Text { y: 10; anchors.right: parent.right; text: w.fmt(w.player ? w.player.length : 0); color: w.ink_(0.5); font.family: "Inter"; font.pixelSize: 10 }
        }
        Row {
            x: 112; y: 78; spacing: 10
            Repeater {
                model: [{ a: "prev", i: Ic.I.prev, big: false }, { a: "play", i: w.player && w.player.isPlaying ? Ic.I.pause : Ic.I.play, big: true },
                        { a: "next", i: Ic.I.next, big: false }]
                Rectangle {
                    required property var modelData
                    width: modelData.big ? 46 : 38; height: width; radius: width / 2
                    anchors.verticalCenter: parent.verticalCenter
                    color: modelData.big ? w.accent : bM.containsMouse ? w.ink_(0.14) : w.ink_(0.07)
                    LineIcon { anchors.centerIn: parent; width: modelData.big ? 18 : 15; height: width; d: modelData.i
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
