// Desktop widget: how hard the computer is working: CPU, memory, disk, battery.
// Small and medium: rings. Large: bars, and the last two minutes of CPU as a graph.
// Turn it on in Settings > Widgets.
import QtQuick
import Quickshell
import Quickshell.Io

WidgetCard {
    id: sys
    property var tr: function (k) { return k }
    title: sys.tr("wg_system")
    header: !sys.small

    property real cpu: 0
    property real mem: 0
    property real disk: 0
    property int battery: -1
    property bool charging: false
    property var last: null
    property var cpus: []

    Process {
        id: probe
        command: ["sh", "-c", "head -n1 /proc/stat; grep -E '^(MemTotal|MemAvailable):' /proc/meminfo; " +
                  "df -P / | tail -n1; for b in /sys/class/power_supply/BAT*; do [ -r \"$b/capacity\" ] && " +
                  "echo \"bat $(cat $b/capacity) $(cat $b/status)\" && break; done"]
        stdout: StdioCollector {
            onStreamFinished: {
                const l = text.split("\n")
                const c = l[0].trim().split(/\s+/).slice(1).map(Number)
                const idle = c[3] + (c[4] || 0), total = c.reduce((a, b) => a + b, 0)
                if (sys.last) {
                    const dt = total - sys.last.total
                    if (dt > 0) sys.cpu = Math.max(0, Math.min(1, 1 - (idle - sys.last.idle) / dt))
                    sys.cpus = sys.cpus.concat([sys.cpu]).slice(-48)
                }
                sys.last = { idle: idle, total: total }
                const mt = parseInt((l[1] || "").split(/\s+/)[1]), ma = parseInt((l[2] || "").split(/\s+/)[1])
                if (mt > 0) sys.mem = 1 - ma / mt
                const df = (l[3] || "").trim().split(/\s+/)
                if (df.length > 4) sys.disk = parseInt(df[4]) / 100
                const b = l.find(x => x.indexOf("bat ") === 0)
                const demo = Quickshell.env("UDAYA_DEMO_BATTERY")
                if (demo) { sys.battery = parseInt(demo); sys.charging = false }
                else if (b) { const f = b.split(" "); sys.battery = parseInt(f[1]); sys.charging = f[2] === "Charging" || f[2] === "Full" }
            }
        }
    }
    Timer { interval: sys.lite ? 6000 : 2500; running: sys.visible; repeat: true; triggeredOnStart: true; onTriggered: probe.running = true }

    function tone(m) { return m.bat ? (m.v < 0.2 ? "#ff6b61" : "#5fd39a") : m.v > 0.85 ? "#ff6b61" : sys.accent }
    readonly property var meters: [{ n: "CPU", v: sys.cpu }, { n: sys.tr("wg_memory"), v: sys.mem }, { n: sys.tr("wg_disk"), v: sys.disk }]
                                  .concat(sys.battery >= 0 ? [{ n: sys.tr("wg_battery") + (sys.charging ? " ⚡" : ""), v: sys.battery / 100, bat: true }] : [])

    // ---- small and medium: a ring for each ----
    Grid {
        id: rings
        visible: !sys.large
        readonly property real ring: sys.small ? 52 : 62
        readonly property real cell: sys.small ? (sys.content.width - 12) / 2 : sys.content.width / Math.max(3, sys.meters.length)
        columns: sys.small ? 2 : sys.meters.length
        x: (sys.content.width - columns * cell - (sys.small ? 12 : 0)) / 2
        y: sys.small ? 0 : (sys.content.height - (ring + 20)) / 2
        columnSpacing: sys.small ? 12 : 0
        rowSpacing: sys.small ? 6 : 0
        Repeater {
            model: sys.large ? [] : sys.meters
            Column {
                required property var modelData
                width: rings.cell
                spacing: 3
                Ring {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: rings.ring; height: width
                    value: modelData.v; color: sys.tone(modelData); back: sys.ink_(0.12)
                    thickness: sys.small ? 6 : 7
                    Text { anchors.centerIn: parent; text: Math.round(modelData.v * 100) + "%"
                           color: sys.ink; font.family: "Inter"; font.pixelSize: sys.small ? 12 : 14; font.weight: Font.DemiBold }
                }
                Text { width: rings.cell; horizontalAlignment: Text.AlignHCenter
                       text: modelData.n.replace(" ⚡", ""); elide: Text.ElideRight
                       color: sys.ink_(0.7); font.family: "Inter"; font.pixelSize: 11 }
            }
        }
    }

    // ---- large: bars, then the CPU graph ----
    Column {
        id: rows
        visible: sys.large
        width: sys.content.width; spacing: 13
        Repeater {
            model: sys.large ? sys.meters : []
            Column {
                required property var modelData
                width: rows.width; spacing: 6
                Item {
                    width: parent.width; height: 18
                    Text { text: modelData.n; color: sys.ink_(0.8); font.family: "Inter"; font.pixelSize: 13 }
                    Text { anchors.right: parent.right; text: Math.round(modelData.v * 100) + "%"; color: sys.ink; font.family: "Inter"; font.pixelSize: 13; font.weight: Font.DemiBold }
                }
                Rectangle {
                    width: parent.width; height: 8; radius: 4; color: sys.ink_(0.1)
                    Rectangle {
                        width: Math.max(8, parent.width * modelData.v); height: parent.height; radius: 4
                        color: sys.tone(modelData)
                        Behavior on width { enabled: !sys.lite; NumberAnimation { duration: 400 } }
                    }
                }
            }
        }
    }
    Text {
        visible: sys.large
        y: graph.y - 22; text: sys.tr("wg_cpu_graph"); color: sys.ink_(0.6); font.family: "Inter"; font.pixelSize: 12
    }
    Canvas {
        id: graph
        visible: sys.large
        y: rows.height + 34; width: sys.content.width; height: sys.content.height - y
        property var pts: sys.cpus
        property color c: sys.accent
        property color grid: sys.ink_(0.08)
        onPtsChanged: requestPaint(); onHeightChanged: requestPaint()
        onPaint: {
            const g = getContext("2d")
            g.reset()
            g.strokeStyle = grid; g.lineWidth = 1
            for (let k = 1; k < 4; k++) { g.beginPath(); g.moveTo(0, height * k / 4); g.lineTo(width, height * k / 4); g.stroke() }
            if (pts.length < 2) return
            const step = width / 47, x0 = width - (pts.length - 1) * step
            g.beginPath()
            pts.forEach((v, i) => { const x = x0 + i * step, y = height - v * (height - 4) - 2; i ? g.lineTo(x, y) : g.moveTo(x, y) })
            g.strokeStyle = c; g.lineWidth = 2; g.lineJoin = "round"; g.stroke()
            g.lineTo(width, height); g.lineTo(x0, height); g.closePath()
            g.fillStyle = Qt.rgba(c.r, c.g, c.b, 0.16); g.fill()
        }
    }
}
