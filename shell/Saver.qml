// The screensaver's scenes (Settings > Screensaver): a full-screen picture from
// LockBackdrop.qml with a softly drifting clock. Any key, click or real mouse move
// ends it. The text-effect screensaver runs in a terminal instead (udaya-screensaver).
import QtQuick

Item {
    id: sv
    property string scene: "aurora"
    property var theme: null
    property bool lite: false
    property bool showClock: true
    property bool h24: false
    property string wallpaper: ""
    property string photos: ""
    property var loc: Qt.locale()
    signal done()

    LockBackdrop {
        anchors.fill: parent
        style: sv.scene; theme: sv.theme; lite: sv.lite; running: sv.visible
        wallpaper: sv.wallpaper; photos: sv.photos
    }

    property date now: new Date()
    Timer { interval: 1000; running: sv.visible && sv.showClock; repeat: true; onTriggered: sv.now = new Date() }

    // the clock moves to a new place every minute, so nothing burns into the screen
    Column {
        id: clock
        visible: sv.showClock
        spacing: 2
        x: sv.width * 0.08; y: sv.height * 0.12
        opacity: 0.92
        Behavior on x { NumberAnimation { duration: 4000; easing.type: Easing.InOutSine } }
        Behavior on y { NumberAnimation { duration: 4000; easing.type: Easing.InOutSine } }
        Text {
            text: sv.h24 ? Qt.formatTime(sv.now, "HH:mm") : Qt.formatTime(sv.now, "h:mm")
            color: "#fbf7ff"; font.family: "Inter"; font.pixelSize: Math.min(sv.height * 0.16, 170); font.weight: Font.Thin
            font.letterSpacing: -3
            style: Text.Raised; styleColor: Qt.rgba(0, 0, 0, 0.25)
        }
        Text {
            text: sv.loc.toString(sv.now, "dddd, d MMMM")
            color: Qt.rgba(1, 1, 1, 0.78); font.family: "Inter"; font.pixelSize: Math.min(sv.height * 0.028, 26); font.weight: Font.Medium
            leftPadding: 6
        }
    }
    Timer {
        interval: 60000; running: sv.visible && sv.showClock && !sv.lite; repeat: true
        onTriggered: {
            clock.x = sv.width * (0.06 + Math.random() * 0.5)
            clock.y = sv.height * (0.08 + Math.random() * 0.55)
        }
    }

    // ending it: not on the tiny wobble right after it starts
    property point start: Qt.point(-1, -1)
    property bool armed: false
    Timer { id: arm; interval: 900; onTriggered: sv.armed = true }
    onVisibleChanged: if (visible) { armed = false; start = Qt.point(-1, -1); arm.restart(); keys.forceActiveFocus() }
    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.BlankCursor
        onPositionChanged: (m) => {
            if (!sv.armed) return
            if (sv.start.x < 0) { sv.start = Qt.point(m.x, m.y); return }
            if (Math.abs(m.x - sv.start.x) + Math.abs(m.y - sv.start.y) > 12) sv.done()
        }
        onPressed: sv.done()
        onWheel: sv.done()
    }
    Item {
        id: keys
        focus: true
        Keys.onPressed: (e) => { e.accepted = true; sv.done() }
    }
}
