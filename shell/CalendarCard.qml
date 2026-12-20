// Desktop widget: this month, today marked. Turn it on in Settings > Widgets.
// Small: the month in a little grid. Medium: today big, the month beside it.
// Large: the whole month, with ‹ › to look at other months.
import QtQuick

WidgetCard {
    id: cal
    property date now: new Date()
    property var loc: Qt.locale()
    property int shift: 0                     // months away from now (‹ ›), large only
    readonly property int sh: cal.large ? cal.shift : 0
    readonly property date first: new Date(now.getFullYear(), now.getMonth() + sh, 1)
    readonly property int lead: (first.getDay() + 6) % 7            // weeks start on Monday
    readonly property int days: new Date(first.getFullYear(), first.getMonth() + 1, 0).getDate()
    readonly property int weeks: Math.ceil((lead + days) / 7)
    title: cal.loc.toString(cal.first, "MMMM yyyy")
    header: cal.large
    onSizeChanged: if (!cal.large) cal.shift = 0

    // ‹ › (large)
    Row {
        visible: cal.large
        parent: cal; anchors.right: parent.right; anchors.rightMargin: 14; y: 11; spacing: 4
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

    // medium: today, big, on the left
    Column {
        visible: cal.size === "m"
        width: 116; anchors.verticalCenter: parent.verticalCenter; spacing: 0
        Text { text: cal.loc.toString(cal.now, "dddd"); color: cal.accent; font.family: "Inter"; font.pixelSize: 15; font.weight: Font.Bold
               width: parent.width; elide: Text.ElideRight }
        Text { text: cal.now.getDate(); color: cal.ink; font.family: "Inter"; font.pixelSize: 60; font.weight: Font.Light; topPadding: -4; bottomPadding: -4 }
        Text { text: cal.loc.toString(cal.now, "MMMM yyyy"); color: cal.ink_(0.65); font.family: "Inter"; font.pixelSize: 13
               width: parent.width; elide: Text.ElideRight }
    }

    // the month grid: sized to whatever room there is
    Item {
        id: month
        readonly property real cw: cal.large ? cal.content.width / 7 : cal.small ? cal.content.width / 7 : 28
        readonly property real headH: cal.large ? 26 : 16
        readonly property real rh: cal.large ? Math.min(44, (cal.content.height - headH) / cal.weeks)
                                             : Math.min(20, (cal.content.height - headH - (cal.small ? 20 : 0)) / cal.weeks)
        x: cal.size === "m" ? cal.content.width - width : 0
        width: cw * 7
        height: cal.content.height
        Text {
            visible: cal.small
            text: cal.loc.toString(cal.now, "MMMM"); color: cal.accent
            font.family: "Inter"; font.pixelSize: 13; font.weight: Font.Bold; x: 3
        }
        Grid {
            y: cal.small ? 20 : cal.size === "m" ? (parent.height - month.headH - month.rh * cal.weeks) / 2 : 0
            columns: 7
            Repeater {
                model: 7
                Text {
                    required property int index
                    width: month.cw; height: month.headH; horizontalAlignment: Text.AlignHCenter
                    text: cal.loc.dayName((index + 1) % 7, Locale.NarrowFormat)
                    color: cal.ink_(0.55); font.family: "Inter"; font.pixelSize: cal.large ? 12 : 10; font.weight: Font.DemiBold
                }
            }
            Repeater {
                model: cal.lead + cal.days
                Item {
                    required property int index
                    readonly property int day: index - cal.lead + 1
                    readonly property bool today: cal.sh === 0 && day === cal.now.getDate()
                    width: month.cw; height: month.rh
                    Rectangle {
                        anchors.centerIn: parent; width: Math.min(parent.width, parent.height) - (cal.large ? 6 : 1); height: width; radius: width / 2
                        visible: parent.today; color: cal.accent
                    }
                    Text {
                        anchors.centerIn: parent
                        visible: parent.day > 0
                        text: parent.day
                        color: parent.today ? cal.onAccent : cal.ink_(0.85)
                        font.family: "Inter"; font.pixelSize: cal.large ? 14 : 11; font.weight: parent.today ? Font.Bold : Font.Normal
                    }
                }
            }
        }
    }
}
