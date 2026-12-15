// Desktop widget: this month, today marked. Turn it on in Settings > Widgets.
import QtQuick

Item {
    id: cal
    property date now: new Date()
    property var theme: null
    property var loc: Qt.locale()
    property int shift: 0                     // months away from now (‹ ›)
    readonly property color ink: theme ? theme.text : "#fff5eb"
    readonly property color accent: theme ? theme.accent : "#ff8a4c"
    readonly property bool light: theme ? theme.dark === false : false
    function ink_(a) { return Qt.rgba(ink.r, ink.g, ink.b, light ? Math.min(1, a * 1.4) : a) }
    readonly property date first: new Date(now.getFullYear(), now.getMonth() + shift, 1)
    readonly property int lead: (first.getDay() + 6) % 7            // weeks start on Monday
    readonly property int days: new Date(first.getFullYear(), first.getMonth() + 1, 0).getDate()

    width: 380; height: 64 + Math.ceil((lead + days) / 7) * 40 + 30

    Rectangle {
        anchors.fill: parent; radius: 24
        color: cal.theme ? Qt.rgba(Qt.color(cal.theme.bg).r, Qt.color(cal.theme.bg).g, Qt.color(cal.theme.bg).b, cal.light ? 0.86 : 0.7) : Qt.rgba(0.08, 0.055, 0.16, 0.66)
        border.color: cal.ink_(0.16)
    }
    Text {
        x: 26; y: 20
        text: cal.loc.toString(cal.first, "MMMM yyyy")
        color: cal.ink; font.family: "Inter"; font.pixelSize: 18; font.weight: Font.Bold
    }
    Row {
        anchors.right: parent.right; anchors.rightMargin: 18; y: 16; spacing: 4
        Repeater {
            model: [-1, 1]
            Rectangle {
                required property int modelData
                width: 30; height: 30; radius: 15
                color: arrowMouse.containsMouse ? cal.ink_(0.14) : "transparent"
                Text { anchors.centerIn: parent; text: modelData < 0 ? "‹" : "›"; color: cal.ink; font.pixelSize: 20 }
                MouseArea { id: arrowMouse; anchors.fill: parent; hoverEnabled: true; onClicked: cal.shift += modelData }
            }
        }
    }
    Grid {
        x: 22; y: 58; columns: 7
        Repeater {
            model: 7
            Text {
                required property int index
                width: 48; height: 26; horizontalAlignment: Text.AlignHCenter
                text: cal.loc.dayName((index + 1) % 7, Locale.NarrowFormat)
                color: cal.ink_(0.55); font.family: "Inter"; font.pixelSize: 12; font.weight: Font.DemiBold
            }
        }
        Repeater {
            model: cal.lead + cal.days
            Item {
                required property int index
                readonly property int day: index - cal.lead + 1
                readonly property bool today: cal.shift === 0 && day === cal.now.getDate()
                width: 48; height: 40
                Rectangle {
                    anchors.centerIn: parent; width: 34; height: 34; radius: 17
                    visible: parent.today; color: cal.accent
                }
                Text {
                    anchors.centerIn: parent
                    visible: parent.day > 0
                    text: parent.day
                    color: parent.today ? "white" : cal.ink_(0.85)
                    font.family: "Inter"; font.pixelSize: 14; font.weight: parent.today ? Font.Bold : Font.Normal
                }
            }
        }
    }
}
