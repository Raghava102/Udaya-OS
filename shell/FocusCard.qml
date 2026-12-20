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
    icon: Ic.I.timer
    note: w.tr("fo_today").replace("{n}", w.todayMin)
    height: 56 + 210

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

    Item {
        width: 150; height: 150; y: 4
        Canvas {
            id: canvas
            anchors.fill: parent
            property real p: w.progress
            property color c: w.ring
            property color back: w.ink_(0.12)
            onPChanged: requestPaint(); onCChanged: requestPaint(); onBackChanged: requestPaint()
            onPaint: {
                const g = getContext("2d")
                g.reset()
                g.lineWidth = 10; g.lineCap = "round"
                g.strokeStyle = back
                g.beginPath(); g.arc(75, 75, 64, 0, 2 * Math.PI); g.stroke()
                if (p > 0) {
                    g.strokeStyle = c
                    g.beginPath(); g.arc(75, 75, 64, -Math.PI / 2, -Math.PI / 2 + 2 * Math.PI * p); g.stroke()
                }
            }
        }
        Column {
            anchors.centerIn: parent
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Math.floor(w.remain / 60) + ":" + String(w.remain % 60).padStart(2, "0")
                color: w.ink; font.family: "Inter"; font.pixelSize: 34; font.weight: Font.Light
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: w.phase === "break" ? w.tr("fo_break") : w.phase === "work" ? w.tr("fo_focus") : w.tr("fo_ready")
                color: w.ink_(0.6); font.family: "Inter"; font.pixelSize: 12
            }
        }
    }
    Column {
        x: 170; y: 14; width: w.content.width - 170; spacing: 10
        Rectangle {           // the main button
            width: parent.width; height: 42; radius: 21
            color: w.accent
            Row {
                anchors.centerIn: parent; spacing: 8
                LineIcon { width: 16; height: 16; d: w.running ? Ic.I.pause : Ic.I.play; color: w.onAccent; anchors.verticalCenter: parent.verticalCenter }
                Text { text: w.running ? w.tr("fo_pause") : w.phase === "idle" ? w.tr("fo_start") : w.tr("fo_resume")
                       color: w.onAccent; font.family: "Inter"; font.pixelSize: 14; font.weight: Font.DemiBold; anchors.verticalCenter: parent.verticalCenter }
            }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: w.running ? w.pause() : w.start() }
        }
        Rectangle {
            width: parent.width; height: 38; radius: 19
            color: rM.containsMouse ? w.ink_(0.14) : w.ink_(0.08)
            Text { anchors.centerIn: parent; text: w.tr("fo_reset"); color: w.ink; font.family: "Inter"; font.pixelSize: 13 }
            MouseArea { id: rM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: w.reset() }
        }
        Row {                 // how long: 25 / 45 / 60
            spacing: 6
            Repeater {
                model: [25, 45, 60]
                Rectangle {
                    required property int modelData
                    width: 44; height: 28; radius: 14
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
