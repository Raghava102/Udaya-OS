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
    readonly property real toSet: sun.rise === null ? 999 : sun.set - minutes
    readonly property real toRise: sun.rise === null ? 999 : (minutes < sun.rise ? sun.rise - minutes : sun.rise + 1440 - minutes)
    // night | dawn | day | golden | dusk: picks the sky colours and the words
    readonly property string skyKey: sun.rise === null ? "day"
        : (minutes >= sun.rise - 40 && minutes < sun.rise + 30) ? "dawn"
        : daytime && toSet <= 60 ? "golden"
        : daytime ? "day"
        : (minutes > sun.set && minutes <= sun.set + 40) ? "dusk" : "night"
    readonly property string phase: tr(({ dawn: "sun_rising", day: "sun_up", golden: "sun_golden",
                                          dusk: "sun_after", night: "sun_night" })[skyKey])
    function span(m) {
        m = Math.max(0, Math.round(m))
        const h = Math.floor(m / 60), mm = m % 60
        return h > 0 ? h + " " + tr("u_h") + (mm > 0 && h < 3 ? " " + mm + " " + tr("u_min") : "") : mm + " " + tr("u_min")
    }
    readonly property string nextLine: sun.rise === null ? ""
        : daytime ? tr("sunset") + " " + Sun.hhmm(sun.set, h24) + " · " + tr("in_time").replace("{}", span(toSet))
                  : tr("sunrise") + " " + Sun.hhmm(sun.rise, h24) + " · " + tr("in_time").replace("{}", span(toRise))
    readonly property color hillFar: theme ? Qt.darker(theme.dark === false ? theme.text : theme.bg, theme.dark === false ? 1.3 : 0.75) : "#2a2142"
    readonly property color hillNear: theme ? Qt.darker(theme.dark === false ? theme.text : theme.bg, theme.dark === false ? 1.9 : 1.15) : "#160f26"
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

        // the horizon window: a small sky that follows the real time of day
        Rectangle {
            id: win
            width: 324; height: 112; radius: 16
            clip: true
            readonly property real hy: 84                       // the horizon
            // sun by day, moon by night, 0..1 along the sky
            readonly property real t: card.daytime ? card.progress : card.nightProgress
            readonly property real lift: Math.sin(Math.PI * t)
            readonly property real bx: 22 + t * (width - 44)
            readonly property real by: hy - lift * (hy - 22)
            // what the sky looks like now
            readonly property var sky: ({
                night:  ["#0d1029", "#272d5a"],
                dawn:   ["#3b3a78", "#f2a46b"],
                day:    ["#3f86dc", "#a6d3f6"],
                golden: ["#6b5bd6", "#f4a35f"],
                dusk:   ["#2a2150", "#c9739c"]
            })[card.skyKey]
            gradient: Gradient {
                GradientStop { position: 0.0; color: win.sky[0]; Behavior on color { ColorAnimation { duration: 1500 } } }
                GradientStop { position: 0.85; color: win.sky[1]; Behavior on color { ColorAnimation { duration: 1500 } } }
            }

            // stars, only in the dark
            Repeater {
                model: [[30, 18], [62, 40], [96, 14], [140, 30], [178, 12], [214, 44], [250, 20], [286, 36], [304, 10], [118, 52], [196, 58], [48, 60]]
                Rectangle {
                    required property var modelData
                    required property int index
                    x: modelData[0]; y: modelData[1]; width: index % 3 ? 2 : 3; height: width; radius: width / 2
                    color: "white"
                    opacity: card.skyKey === "night" ? 0.85 : card.skyKey === "dusk" || card.skyKey === "dawn" ? 0.3 : 0
                    Behavior on opacity { NumberAnimation { duration: 1500 } }
                    SequentialAnimation on scale {
                        running: !card.lite && card.skyKey === "night"
                        loops: Animation.Infinite
                        PauseAnimation { duration: 400 * (index % 5) }
                        NumberAnimation { from: 1; to: 0.4; duration: 1600; easing.type: Easing.InOutSine }
                        NumberAnimation { from: 0.4; to: 1; duration: 1600; easing.type: Easing.InOutSine }
                    }
                }
            }

            // the sun (or the moon), with a soft halo
            Rectangle {
                x: win.bx - width / 2; y: win.by - height / 2
                width: 54; height: 54; radius: 27
                color: card.daytime ? "#ffd27a" : "#cfd8ff"
                opacity: card.daytime ? 0.28 : 0.14
                SequentialAnimation on scale {
                    running: !card.lite
                    loops: Animation.Infinite
                    NumberAnimation { from: 0.85; to: 1.15; duration: 2200; easing.type: Easing.InOutSine }
                    NumberAnimation { from: 1.15; to: 0.85; duration: 2200; easing.type: Easing.InOutSine }
                }
            }
            Rectangle {
                id: body
                x: win.bx - 13; y: win.by - 13
                width: 26; height: 26; radius: 13
                color: card.daytime ? (card.skyKey === "day" ? "#fff3c4" : "#ffe0a3") : "#eef1ff"
                Behavior on color { ColorAnimation { duration: 1500 } }
                Rectangle {          // the moon's shadow: a crescent
                    visible: !card.daytime
                    x: 8; y: -4; width: 26; height: 26; radius: 13
                    color: win.sky[0]
                }
            }

            // hills in front, tinted by the theme
            Shape {
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    strokeWidth: 0; strokeColor: "transparent"
                    fillColor: Qt.tint(card.hillFar, card.daytime ? "#22ffffff" : "#00000000")
                    startX: 0; startY: 82
                    PathQuad { x: 120; y: 74; controlX: 54; controlY: 62 }
                    PathQuad { x: 230; y: 78; controlX: 176; controlY: 88 }
                    PathQuad { x: 324; y: 70; controlX: 280; controlY: 64 }
                    PathLine { x: 324; y: 112 }
                    PathLine { x: 0; y: 112 }
                    PathLine { x: 0; y: 82 }
                }
                ShapePath {
                    strokeWidth: 0; strokeColor: "transparent"
                    fillColor: card.hillNear
                    startX: 0; startY: 98
                    PathQuad { x: 150; y: 92; controlX: 80; controlY: 82 }
                    PathQuad { x: 324; y: 90; controlX: 240; controlY: 104 }
                    PathLine { x: 324; y: 112 }
                    PathLine { x: 0; y: 112 }
                    PathLine { x: 0; y: 98 }
                }
            }
            Rectangle {          // keeps the edge crisp on every wallpaper
                anchors.fill: parent; radius: parent.radius
                color: "transparent"; border.color: card.ink_(0.14)
            }
        }

        // what the sky is doing, and what comes next
        Column {
            width: 324; spacing: 2; topPadding: 4
            Text {
                text: card.phase
                color: card.ink; font.family: "Inter"; font.pixelSize: 15; font.weight: Font.DemiBold
                width: parent.width; elide: Text.ElideRight
            }
            Text {
                text: card.nextLine
                color: card.ink_(0.7); font.family: "Inter"; font.pixelSize: 13
                width: parent.width; wrapMode: Text.WordWrap
            }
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
