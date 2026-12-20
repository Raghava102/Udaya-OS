// The look every newer desktop widget shares: a glass card with an icon and a title
// on top, and the widget's own content below (in `body`, 22 px in from the sides).
import QtQuick
import "icons.js" as Ic

Item {
    id: wc
    property var theme: null
    property bool lite: false
    property string title: ""
    property string icon: ""
    property string note: ""                 // small text at the top right
    default property alias body: content.data
    readonly property alias content: content
    readonly property color ink: theme ? theme.text : "#fff5eb"
    readonly property color accent: theme ? theme.accent : "#ff8a4c"
    readonly property bool light: theme ? theme.dark === false : false
    readonly property color onAccent: (0.299 * accent.r + 0.587 * accent.g + 0.114 * accent.b) > 0.6 ? "#1a1430" : "#ffffff"
    function ink_(a) { return Qt.rgba(ink.r, ink.g, ink.b, light ? Math.min(1, a * 1.4) : a) }
    width: 380

    Rectangle {
        anchors.fill: parent; radius: 24
        color: wc.theme ? Qt.rgba(Qt.color(wc.theme.bg).r, Qt.color(wc.theme.bg).g, Qt.color(wc.theme.bg).b, wc.light ? 0.86 : 0.7)
                        : Qt.rgba(0.08, 0.055, 0.16, 0.66)
        border.color: wc.ink_(0.16)
        Rectangle { x: 26; y: 1; width: parent.width - 52; height: 1; color: Qt.rgba(1, 1, 1, wc.light ? 0.8 : 0.22) }
    }
    Row {
        x: 24; y: 19; spacing: 9
        LineIcon { visible: wc.icon !== ""; width: 18; height: 18; d: wc.icon; color: wc.accent; anchors.verticalCenter: parent.verticalCenter }
        Text { text: wc.title; color: wc.ink; font.family: "Inter"; font.pixelSize: 17; font.weight: Font.Bold; anchors.verticalCenter: parent.verticalCenter }
    }
    Text {
        anchors.right: parent.right; anchors.rightMargin: 24; y: 22
        text: wc.note; color: wc.ink_(0.55); font.family: "Inter"; font.pixelSize: 12
        width: Math.min(implicitWidth, wc.width - 200); elide: Text.ElideRight
    }
    Item { id: content; x: 22; y: 56; width: wc.width - 44; height: Math.max(0, wc.height - 56 - 20) }
}
