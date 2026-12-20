// Desktop widget: a focus timer (Pomodoro). 25 minutes of work, then a 5 minute break;
// tap the minutes to choose 25, 45 or 60. While it runs, notifications are quiet.
// Minutes focused today: ~/.config/udaya/focus-today ("YYYY-MM-DD minutes").
import QtQuick
import Quickshell
import Quickshell.Io
import "icons.js" as Ic

WidgetCard {
    id: w
    property var tr: function (k) { return k }
    property string logFile: ""
    property var quiet: function (on) {}     // turns Do not disturb on / off (from the shell)
    property int workMin: 25
    property string phase: "idle"           // idle | work | break
    property bool running: false
    property int remain: workMin * 60     // seconds left
    property int total: workMin * 60
    property int todayMin: 0
    property bool madeQuiet: false
    title: w.tr("wg_focus")
    header: !w.small
    icon: Ic.I.timer
    note: w.tr("fo_today").replace("{n}", w.todayMin)

    FileView {
        id: log
        path: w.logFile; printErrors: false; blockLoading: true
        onLoaded: {
            const f = text().trim().split(" ")
            w.todayMin = f[0] === Qt.formatDate(new Date(), "yyyy-MM-dd") ? parseInt(f[1]) || 0 : 0
        }
    }
    function addMinute() {
        const d = Qt.formatDate(new Date(), "yyyy-MM-dd")
        const f = (log.text() || "").trim().split(" ")
        w.todayMin = (f[0] === d ? parseInt(f[1]) || 0 : 0) + 1
        log.setText(d + " " + w.todayMin + "\n")
    }
    function setQuiet(on) {
        if (on && !w.madeQuiet) { w.quiet(true); w.madeQuiet = true }
        else if (!on && w.madeQuiet) { w.quiet(false); w.madeQuiet = false }
    }
    function start() {
        if (w.phase === "idle") { w.phase = "work"; w.total = w.workMin * 60; w.remain = w.total }
        w.running = true
        if (w.phase === "work") w.setQuiet(true)
    }
    function pause() { w.running = false; w.setQuiet(false) }
    function reset() { w.running = false; w.phase = "idle"; w.total = w.workMin * 60; w.remain = w.total; w.setQuiet(false) }
    function done() {
        if (w.phase === "work") {
            w.setQuiet(false)
            Quickshell.execDetached(["notify-send", "-a", "Udaya", "-i", "alarm-symbolic", w.tr("fo_break_t"), w.tr("fo_break_b")])
            w.phase = "break"; w.total = 5 * 60; w.remain = w.total
        } else {
            Quickshell.execDetached(["notify-send", "-a", "Udaya", "-i", "alarm-symbolic", w.tr("fo_back_t"), w.tr("fo_back_b")])
            w.running = false; w.phase = "idle"; w.total = w.workMin * 60; w.remain = w.total
        }
    }
    property int ticks: 0
    Timer {
        interval: 1000; repeat: true; running: w.running
        onTriggered: {
            w.remain -= 1
            if (w.phase === "work" && ++w.ticks % 60 === 0) w.addMinute()
            if (w.remain <= 0) w.done()
        }
    }
    readonly property real progress: w.total > 0 ? 1 - w.remain / w.total : 0
    readonly property color ring: w.phase === "break" ? "#5fd39a" : w.accent

    // the ring: as big as the card allows. Small: tap it to start or pause.
    readonly property real ringSize: w.small ? w.content.height - 2 : w.large ? 196 : w.content.height
    Ring {
        id: ring
        x: w.large ? (w.content.width - width) / 2 : w.small ? (w.content.width - width) / 2 : 0
        width: w.ringSize; height: width
        value: w.progress; color: w.ring; back: w.ink_(0.12)
        thickness: w.large ? 12 : w.small ? 8 : 9
        Column {
            anchors.centerIn: parent
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Math.floor(w.remain / 60) + ":" + String(w.remain % 60).padStart(2, "0")
                color: w.ink; font.family: "Inter"; font.pixelSize: w.large ? 46 : w.small ? 28 : 26; font.weight: Font.Light
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: w.phase === "break" ? w.tr("fo_break") : w.phase === "work" ? w.tr("fo_focus") : w.tr("fo_ready")
                color: w.ink_(0.6); font.family: "Inter"; font.pixelSize: w.large ? 14 : 11
            }
        }
        MouseArea { anchors.fill: parent; enabled: w.small; cursorShape: Qt.PointingHandCursor; onClicked: w.running ? w.pause() : w.start() }
    }
    // medium: the buttons beside the ring. Large: below it.
    Column {
        visible: !w.small
        x: w.large ? 0 : ring.width + 18
        y: w.large ? ring.height + 16 : 4
        width: w.large ? w.content.width : w.content.width - ring.width - 18
        spacing: w.large ? 12 : 8
        Rectangle {           // the main button
            width: parent.width; height: w.large ? 46 : 40; radius: height / 2
            color: w.accent
            Row {
                anchors.centerIn: parent; spacing: 8
                LineIcon { width: 16; height: 16; d: w.running ? Ic.I.pause : Ic.I.play; color: w.onAccent; anchors.verticalCenter: parent.verticalCenter }
                Text { text: w.running ? w.tr("fo_pause") : w.phase === "idle" ? w.tr("fo_start") : w.tr("fo_resume")
                       color: w.onAccent; font.family: "Inter"; font.pixelSize: 14; font.weight: Font.DemiBold; anchors.verticalCenter: parent.verticalCenter }
            }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: w.running ? w.pause() : w.start() }
        }
        Row {                 // reset, and how long: 25 / 45 / 60
            spacing: 6
            anchors.horizontalCenter: w.large ? parent.horizontalCenter : undefined
            Rectangle {
                width: w.large ? 96 : 36; height: 32; radius: 16
                color: rM.containsMouse ? w.ink_(0.14) : w.ink_(0.08)
                Row {
                    anchors.centerIn: parent; spacing: 6
                    LineIcon { width: 14; height: 14; d: Ic.I.restart; color: w.ink; anchors.verticalCenter: parent.verticalCenter }
                    Text { visible: w.large; text: w.tr("fo_reset"); color: w.ink; font.family: "Inter"; font.pixelSize: 13; anchors.verticalCenter: parent.verticalCenter }
                }
                MouseArea { id: rM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: w.reset() }
            }
            Repeater {
                model: [25, 45, 60]
                Rectangle {
                    required property int modelData
                    width: w.large ? 56 : 44; height: 32; radius: 16
                    color: w.workMin === modelData ? w.ink_(0.22) : "transparent"
                    border.color: w.ink_(0.16)
                    Text { anchors.centerIn: parent; text: modelData + "m"; color: w.ink; font.family: "Inter"; font.pixelSize: 12 }
                    MouseArea {
                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                        onClicked: { w.workMin = modelData; if (w.phase === "idle") { w.total = w.workMin * 60; w.remain = w.total } }
                    }
                }
            }
        }
    }
}
