// Desktop widget: how hard the computer is working: CPU, memory, disk, battery.
// Turn it on in Settings > Widgets.
import QtQuick
import Quickshell.Io

Item {
    id: sys
    property var theme: null
    property var tr: function (k) { return k }
    property bool lite: false
    readonly property color ink: theme ? theme.text : "#fff5eb"
    readonly property color accent: theme ? theme.accent : "#ff8a4c"
    readonly property bool light: theme ? theme.dark === false : false
    function ink_(a) { return Qt.rgba(ink.r, ink.g, ink.b, light ? Math.min(1, a * 1.4) : a) }

    property real cpu: 0
    property real mem: 0
    property real disk: 0
    property int battery: -1
    property bool charging: false
    property var last: null

    width: 380; height: 64 + rows.implicitHeight + 22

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
                }
                sys.last = { idle: idle, total: total }
                const mt = parseInt((l[1] || "").split(/\s+/)[1]), ma = parseInt((l[2] || "").split(/\s+/)[1])
                if (mt > 0) sys.mem = 1 - ma / mt
                const df = (l[3] || "").trim().split(/\s+/)
                if (df.length > 4) sys.disk = parseInt(df[4]) / 100
                const b = l.find(x => x.indexOf("bat ") === 0)
                if (b) { const f = b.split(" "); sys.battery = parseInt(f[1]); sys.charging = f[2] === "Charging" || f[2] === "Full" }
            }
        }
    }
    Timer { interval: sys.lite ? 6000 : 2500; running: sys.visible; repeat: true; triggeredOnStart: true; onTriggered: probe.running = true }

    Rectangle {
        anchors.fill: parent; radius: 24
        color: sys.theme ? Qt.rgba(Qt.color(sys.theme.bg).r, Qt.color(sys.theme.bg).g, Qt.color(sys.theme.bg).b, sys.light ? 0.86 : 0.7) : Qt.rgba(0.08, 0.055, 0.16, 0.66)
        border.color: sys.ink_(0.16)
    }
    Text {
        x: 26; y: 20
        text: sys.tr("wg_system")
        color: sys.ink; font.family: "Inter"; font.pixelSize: 18; font.weight: Font.Bold
    }
    Column {
        id: rows
        x: 26; y: 60; width: parent.width - 52; spacing: 14
        Repeater {
            model: [{ n: "CPU", v: sys.cpu }, { n: sys.tr("wg_memory"), v: sys.mem }, { n: sys.tr("wg_disk"), v: sys.disk }]
                   .concat(sys.battery >= 0 ? [{ n: sys.tr("wg_battery") + (sys.charging ? " ⚡" : ""), v: sys.battery / 100, bat: true }] : [])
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
                        color: modelData.bat ? (modelData.v < 0.2 ? "#ff6b61" : "#5fd39a") : modelData.v > 0.85 ? "#ff6b61" : sys.accent
                        Behavior on width { enabled: !sys.lite; NumberAnimation { duration: 400 } }
                    }
                }
            }
        }
    }
}
