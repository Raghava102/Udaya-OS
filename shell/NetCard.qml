// Desktop widget: how fast the internet is going right now (download and upload, with
// a small graph of the last minute) and how much was used today.
// Today's totals: ~/.config/udaya/net-today ("YYYY-MM-DD downloaded uploaded" in bytes).
import QtQuick
import Quickshell.Io
import "icons.js" as Ic

WidgetCard {
    id: w
    property var tr: function (k) { return k }
    property string todayFile: ""
    property real down: 0                    // bytes per second
    property real up: 0
    property var downs: []
    property var ups: []
    property var last: null
    property real dayDown: 0
    property real dayUp: 0
    property string day: ""
    title: w.tr("wg_net")
    header: !w.small
    icon: Ic.I.wifi
    note: w.small ? "" : w.tr("nt_today").replace("{d}", w.human(w.dayDown, false)).replace("{u}", w.human(w.dayUp, false))

    function human(n, perSec) {
        const u = ["B", "KB", "MB", "GB", "TB"]
        let i = 0
        while (n >= 1000 && i < u.length - 1) { n /= 1024; i++ }
        return (i === 0 ? Math.round(n) : n < 10 ? n.toFixed(1) : Math.round(n)) + " " + u[i] + (perSec ? "/s" : "")
    }
    FileView {
        id: dayFile
        path: w.todayFile; printErrors: false; blockLoading: true
        onLoaded: {
            const f = text().trim().split(" ")
            const d = Qt.formatDate(new Date(), "yyyy-MM-dd")
            if (f[0] === d) { w.day = d; w.dayDown = Number(f[1]) || 0; w.dayUp = Number(f[2]) || 0 }
        }
    }
    Process {
        id: probe
        command: ["cat", "/proc/net/dev"]
        stdout: StdioCollector {
            onStreamFinished: {
                let rx = 0, tx = 0
                for (const line of text.split("\n").slice(2)) {
                    const m = line.trim().split(/[:\s]+/)
                    if (m.length < 10 || m[0] === "lo" || /^(docker|veth|br-|virbr|tun|tap)/.test(m[0])) continue
                    rx += Number(m[1]); tx += Number(m[9])
                }
                const now = Date.now()
                if (w.last && rx >= w.last.rx && tx >= w.last.tx) {
                    const dt = (now - w.last.t) / 1000
                    const dr = rx - w.last.rx, dtx = tx - w.last.tx
                    w.down = dr / dt; w.up = dtx / dt
                    w.downs = w.downs.concat([w.down]).slice(-60)
                    w.ups = w.ups.concat([w.up]).slice(-60)
                    const d = Qt.formatDate(new Date(), "yyyy-MM-dd")
                    if (d !== w.day) { w.day = d; w.dayDown = 0; w.dayUp = 0 }
                    w.dayDown += dr; w.dayUp += dtx
                }
                w.last = { rx: rx, tx: tx, t: now }
            }
        }
    }
    Timer { interval: 1000; repeat: true; running: w.visible; triggeredOnStart: true; onTriggered: probe.running = true }
    Timer { interval: 30000; repeat: true; running: w.visible && w.day !== ""
            onTriggered: dayFile.setText(w.day + " " + Math.round(w.dayDown) + " " + Math.round(w.dayUp) + "\n") }

    // small: the two speeds, one above the other, and today's total
    Column {
        visible: w.small
        width: w.content.width; spacing: 6
        Repeater {
            model: w.small ? [{ i: Ic.I.down, v: w.down, c: w.accent }, { i: Ic.I.up, v: w.up, c: "#3fd0c0" }] : []
            Row {
                required property var modelData
                spacing: 8
                LineIcon { width: 18; height: 18; d: modelData.i; color: modelData.c; stroke: 2.4; anchors.verticalCenter: parent.verticalCenter }
                Text { text: w.human(modelData.v, true); color: w.ink; font.family: "Inter"; font.pixelSize: 19; font.weight: Font.Bold; anchors.verticalCenter: parent.verticalCenter }
            }
        }
    }
    Text {
        visible: w.small
        anchors.bottom: parent.bottom; width: w.content.width; wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight
        text: w.tr("nt_today").replace("{d}", w.human(w.dayDown, false)).replace("{u}", w.human(w.dayUp, false))
        color: w.ink_(0.6); font.family: "Inter"; font.pixelSize: 11
    }
    // medium and large: two speed tiles, then the last minute as a graph
    Row {
        visible: !w.small
        width: w.content.width; spacing: 12
        Repeater {
            model: w.small ? [] : [{ i: Ic.I.down, n: "nt_down", v: w.down, c: w.accent }, { i: Ic.I.up, n: "nt_up", v: w.up, c: "#3fd0c0" }]
            Rectangle {
                required property var modelData
                width: (w.content.width - 12) / 2; height: w.large ? 64 : 52; radius: 16; color: w.ink_(0.07)
                LineIcon { x: 12; anchors.verticalCenter: parent.verticalCenter; width: 22; height: 22; d: modelData.i; color: modelData.c; stroke: 2.4 }
                Column {
                    x: 44; anchors.verticalCenter: parent.verticalCenter
                    Text { text: w.human(modelData.v, true); color: w.ink; font.family: "Inter"; font.pixelSize: w.large ? 18 : 16; font.weight: Font.Bold }
                    Text { text: w.tr(modelData.n); color: w.ink_(0.6); font.family: "Inter"; font.pixelSize: 11 }
                }
            }
        }
    }
    Canvas {
        id: graph
        visible: !w.small
        y: w.large ? 78 : 60; width: w.content.width; height: w.content.height - y
        property var d1: w.downs
        property var d2: w.ups
        property color c1: w.accent
        property color grid: w.ink_(0.08)
        onD1Changed: requestPaint()
        onHeightChanged: requestPaint()
        onPaint: {
            const g = getContext("2d")
            g.reset()
            g.strokeStyle = grid; g.lineWidth = 1
            for (let k = 1; k < 4; k++) { g.beginPath(); g.moveTo(0, height * k / 4); g.lineTo(width, height * k / 4); g.stroke() }
            const max = Math.max(50 * 1024, ...d1, ...d2) * 1.15
            function line(arr, col, fill) {
                if (arr.length < 2) return
                const step = width / 59
                const x0 = width - (arr.length - 1) * step
                g.beginPath()
                arr.forEach((v, i) => { const x = x0 + i * step, y = height - (v / max) * height; i ? g.lineTo(x, y) : g.moveTo(x, y) })
                g.strokeStyle = col; g.lineWidth = 2; g.lineJoin = "round"; g.stroke()
                if (fill) {
                    g.lineTo(width, height); g.lineTo(x0, height); g.closePath()
                    g.fillStyle = Qt.rgba(col.r, col.g, col.b, 0.18); g.fill()
                }
            }
            line(d1, c1, true)
            line(d2, Qt.color("#3fd0c0"), false)
        }
    }
}
