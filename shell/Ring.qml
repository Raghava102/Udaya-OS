// A round progress ring with something in the middle (a number, an icon).
import QtQuick

Item {
    id: r
    property real value: 0          // 0..1
    property color color: "#ff8a4c"
    property color back: Qt.rgba(1, 1, 1, 0.12)
    property real thickness: Math.max(4, width / 11)
    default property alias inside: mid.data
    implicitWidth: 64; implicitHeight: 64
    Canvas {
        anchors.fill: parent
        property real v: r.value
        property color c: r.color
        property color b: r.back
        onVChanged: requestPaint(); onCChanged: requestPaint(); onBChanged: requestPaint()
        onWidthChanged: requestPaint()
        onPaint: {
            const g = getContext("2d"), cx = width / 2, rad = width / 2 - r.thickness / 2 - 1
            g.reset(); g.lineWidth = r.thickness; g.lineCap = "round"
            g.strokeStyle = b; g.beginPath(); g.arc(cx, cx, rad, 0, 2 * Math.PI); g.stroke()
            if (v > 0.001) { g.strokeStyle = c; g.beginPath(); g.arc(cx, cx, rad, -Math.PI / 2, -Math.PI / 2 + 2 * Math.PI * Math.min(1, v)); g.stroke() }
        }
    }
    Item { id: mid; anchors.fill: parent }
}
