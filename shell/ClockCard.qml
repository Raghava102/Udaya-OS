// Desktop card: Telugu + English greeting, big clock, and the sun's path
// from sunrise to sunset for where you are (design screen 1).
import QtQuick
import QtQuick.Shapes
import "sun.js" as Sun

Item {
    id: card
    property date now: new Date()
    property string userName: ""
    property real lat: 17.38          // Hyderabad until the time zone tells us
    property real lon: 78.48
    property var theme: null
    property bool lite: false
    property bool h24: false
    property var tr: function (k) { return k }      // words in the user's language (from shell.qml)
    property var loc: Qt.locale()

    readonly property var sun: Sun.times(now, lat, lon)
    readonly property real minutes: now.getHours() * 60 + now.getMinutes()
    readonly property var greet: Sun.greeting(now.getHours())
    readonly property real progress: sun.rise === null ? 0.5
        : Math.max(0, Math.min(1, (minutes - sun.rise) / (sun.set - sun.rise)))
    readonly property bool daytime: sun.rise !== null && minutes >= sun.rise && minutes <= sun.set
    // at night the moon walks the same arc, from sunset to the next sunrise
    readonly property real nightProgress: sun.rise === null ? 0.5 : (() => {
        const nightLen = 1440 - (sun.set - sun.rise)
        const since = minutes > sun.set ? minutes - sun.set : minutes + 1440 - sun.set
        return Math.max(0, Math.min(1, since / nightLen))
    })()
    readonly property string phase: tr(!daytime ? (minutes < sun.rise ? "sun_before" : "sun_after")
        : progress < 0.15 ? "sun_rising" : progress > 0.85 ? "sun_setting" : "sun_up")
    readonly property string greetKey: { const h = now.getHours(); return h >= 4 && h < 12 ? "g_morning" : h < 16 && h >= 12 ? "g_afternoon" : h >= 16 && h < 20 ? "g_evening" : "g_night" }
    readonly property bool english: tr("g_morning") === "Good morning"
    readonly property color accent: theme ? theme.accent : "#ffb347"
    readonly property color ink: theme ? theme.text : "#fff5eb"
    readonly property bool light: theme ? theme.dark === false : false
    function ink_(a) { return Qt.rgba(ink.r, ink.g, ink.b, light ? Math.min(1, a * 1.4) : a) }

    width: 380
    height: col.implicitHeight + 52

    Rectangle {
        anchors.fill: parent
        radius: 24
        color: card.theme ? Qt.rgba(Qt.color(card.theme.bg).r, Qt.color(card.theme.bg).g, Qt.color(card.theme.bg).b, card.light ? 0.86 : 0.7) : Qt.rgba(0.08, 0.055, 0.16, 0.66)
        border.color: card.ink_(0.16)
    }

    Column {
        id: col
        x: 28; y: 26
        width: parent.width - 56
        spacing: 6

        Text {
            text: card.tr(card.greetKey) + (card.userName ? ", " + card.userName : "")
            color: card.ink
            font.family: "Inter"
            font.pixelSize: 30
            font.weight: Font.Bold
            width: parent.width
            elide: Text.ElideRight
        }
        Text {
            text: card.loc.toString(card.now, "dddd, d MMMM")
            color: card.ink_(0.8)
            font.family: "Inter"
            font.pixelSize: 15
        }
        Text {
            text: card.h24 ? Qt.formatTime(card.now, "HH:mm") : Qt.formatTime(card.now, "h:mm")
            color: card.ink
            font.family: "Inter"
            font.pixelSize: 76
            font.weight: Font.DemiBold
            font.letterSpacing: -2
            topPadding: 6
        }

        // the sun's path today
        Item {
            width: 320; height: 84
            Shape {
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    strokeColor: card.ink_(0.35)
                    strokeWidth: 2
                    strokeStyle: ShapePath.DashLine
                    dashPattern: [2, 3]
                    fillColor: "transparent"
                    startX: 10; startY: 74
                    PathQuad { x: 310; y: 74; controlX: 160; controlY: -8 }
                }
                ShapePath {
                    strokeColor: card.ink_(0.25)
                    strokeWidth: 1
                    fillColor: "transparent"
                    startX: 0; startY: 74
                    PathLine { x: 320; y: 74 }
                }
            }
            // point on the quadratic curve for today's progress
            Rectangle {
                readonly property real t: card.daytime ? card.progress : card.nightProgress
                readonly property real px: (1 - t) * (1 - t) * 10 + 2 * (1 - t) * t * 160 + t * t * 310
                readonly property real py: (1 - t) * (1 - t) * 74 + 2 * (1 - t) * t * (-8) + t * t * 74
                x: px - 8; y: py - 8
                width: 16; height: 16; radius: 8
                color: card.daytime ? "#ffb347" : "transparent"
                Text {                  // the moon
                    visible: !card.daytime
                    anchors.centerIn: parent
                    text: "☾"; color: card.light ? card.accent : "#dfe6ff"; font.pixelSize: 22; font.family: "Noto Sans Symbols 2"
                }
                Rectangle {
                    anchors.centerIn: parent
                    width: 30; height: 30; radius: 15
                    color: card.daytime ? "#ffb347" : "#cfd8ff"
                    opacity: card.daytime ? 0.25 : 0.12
                    SequentialAnimation on scale {
                        running: !card.lite && card.daytime
                        loops: Animation.Infinite
                        NumberAnimation { from: 0.8; to: 1.3; duration: 1800; easing.type: Easing.InOutSine }
                        NumberAnimation { from: 1.3; to: 0.8; duration: 1800; easing.type: Easing.InOutSine }
                    }
                }
            }
        }

        Column {
            width: 320; spacing: 4
            Item {
                width: parent.width; height: Math.max(riseText.implicitHeight, setText.implicitHeight)
                Text { id: riseText; anchors.left: parent.left; width: parent.width / 2 - 6; wrapMode: Text.WordWrap; text: card.tr("sunrise") + " " + Sun.hhmm(card.sun.rise, card.h24); color: card.ink_(0.8); font.family: "Inter"; font.pixelSize: 13 }
                Text { id: setText; anchors.right: parent.right; width: parent.width / 2 - 6; wrapMode: Text.WordWrap; horizontalAlignment: Text.AlignRight; text: card.tr("sunset") + " " + Sun.hhmm(card.sun.set, card.h24); color: card.ink_(0.8); font.family: "Inter"; font.pixelSize: 13 }
            }
            Text { anchors.horizontalCenter: parent.horizontalCenter; text: card.phase; color: card.ink_(0.6); font.family: "Inter"; font.pixelSize: 12 }
        }
    }

    // rise in when the desktop appears
    opacity: 0
    transform: Translate { id: rise; y: 24 }
    Component.onCompleted: { if (lite) { opacity = 1; rise.y = 0 } else enter.start() }
    ParallelAnimation {
        id: enter
        NumberAnimation { target: card; property: "opacity"; to: 1; duration: 700; easing.type: Easing.OutCubic }
        NumberAnimation { target: rise; property: "y"; to: 0; duration: 700; easing.type: Easing.OutCubic }
    }
}
