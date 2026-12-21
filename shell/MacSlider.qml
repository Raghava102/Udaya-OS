// A Mac-style slider: a thick rounded track, white up to the value, a white knob at the
// end, an icon inside on the left. Drag or click anywhere on it.
import QtQuick

Item {
    id: sl
    property real value: 0.5                // 0..1
    property string icon: ""
    property color ink: "white"
    property bool light: false
    signal moved(real v)
    height: 28
    property real shown: value
    onValueChanged: if (!drag.pressed) shown = value

    Rectangle {
        id: track
        anchors.fill: parent; radius: height / 2
        color: sl.light ? Qt.rgba(0, 0, 0, 0.12) : Qt.rgba(1, 1, 1, 0.2)
        clip: true
        Rectangle {
            width: Math.max(track.height, sl.shown * track.width); height: parent.height; radius: height / 2
            color: sl.light ? "#ffffff" : Qt.rgba(1, 1, 1, 0.92)
            Behavior on width { enabled: !drag.pressed; NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
        }
        LineIcon { x: 7; anchors.verticalCenter: parent.verticalCenter; width: 15; height: 15; d: sl.icon; color: "#6e6e73"; stroke: 2.1 }
    }
    Rectangle {      // the knob
        width: 28; height: 28; radius: 14
        x: Math.max(0, Math.min(track.width - width, sl.shown * track.width - width / 2))
        color: "#ffffff"
        border.color: Qt.rgba(0, 0, 0, 0.12)
        scale: drag.pressed ? 1.08 : 1
        Behavior on scale { NumberAnimation { duration: 100 } }
    }
    MouseArea {
        id: drag
        anchors.fill: parent; anchors.margins: -6
        cursorShape: Qt.PointingHandCursor
        function at(x) { return Math.max(0, Math.min(1, (x - 6) / track.width)) }
        onPressed: (m) => { sl.shown = at(m.x); sl.moved(sl.shown) }
        onPositionChanged: (m) => { if (pressed) { sl.shown = at(m.x); sl.moved(sl.shown) } }
    }
}
