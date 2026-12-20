// The look every newer desktop widget shares: a glass card with an icon and a title
// on top, and the widget's own content below (in `body`).
// size: "s" (small square), "m" (medium, two squares wide) or "l" (large, four squares).
import QtQuick
import "icons.js" as Ic
import "Sizes.js" as Sz

Item {
    id: wc
    property var theme: null
    property bool lite: false
    property string size: "m"
    property string title: ""
    property string icon: ""
    property string note: ""                 // small text at the top right (medium and large)
    property bool header: true               // false: the content fills the whole card
    default property alias body: content.data
    readonly property alias content: content
    readonly property bool small: size === "s"
    readonly property bool large: size === "l"
    readonly property color ink: theme ? theme.text : "#fff5eb"
    readonly property color accent: theme ? theme.accent : "#ff8a4c"
    readonly property bool light: theme ? theme.dark === false : false
    readonly property color onAccent: (0.299 * accent.r + 0.587 * accent.g + 0.114 * accent.b) > 0.6 ? "#1a1430" : "#ffffff"
    function ink_(a) { return Qt.rgba(ink.r, ink.g, ink.b, light ? Math.min(1, a * 1.4) : a) }
    width: Sz.w(size)
    height: Sz.h(size)
    Behavior on width { enabled: !wc.lite; NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
    Behavior on height { enabled: !wc.lite; NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }

    Rectangle {
        anchors.fill: parent; radius: wc.small ? 22 : 24
        color: wc.theme ? Qt.rgba(Qt.color(wc.theme.bg).r, Qt.color(wc.theme.bg).g, Qt.color(wc.theme.bg).b, wc.light ? 0.86 : 0.7)
                        : Qt.rgba(0.08, 0.055, 0.16, 0.66)
        border.color: wc.ink_(0.16)
        Rectangle { x: 26; y: 1; width: parent.width - 52; height: 1; color: Qt.rgba(1, 1, 1, wc.light ? 0.8 : 0.22) }
    }
    Row {
        visible: wc.header
        x: wc.small ? 16 : 20; y: wc.small ? 14 : 17; spacing: wc.small ? 6 : 9
        LineIcon { visible: wc.icon !== ""; width: wc.small ? 14 : 17; height: width; d: wc.icon; color: wc.accent; anchors.verticalCenter: parent.verticalCenter }
        Text { text: wc.title; color: wc.ink; font.family: "Inter"; font.pixelSize: wc.small ? 13 : 16; font.weight: Font.Bold
               anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, wc.width - (wc.small ? 56 : 160)); elide: Text.ElideRight }
    }
    Text {
        visible: wc.header && !wc.small
        anchors.right: parent.right; anchors.rightMargin: 20; y: 20
        text: wc.note; color: wc.ink_(0.55); font.family: "Inter"; font.pixelSize: 12
        width: Math.min(implicitWidth, wc.width - 190); elide: Text.ElideRight
    }
    Item {
        id: content
        readonly property real pad: wc.small ? 16 : 20
        x: pad; y: !wc.header ? pad : wc.small ? 38 : 48
        width: wc.width - 2 * pad
        height: Math.max(0, wc.height - y - (wc.small ? 14 : 16))
    }
}
