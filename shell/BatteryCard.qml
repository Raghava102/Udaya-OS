// Desktop widget: batteries, like a Mac's — this computer and the Bluetooth things
// connected to it that tell their battery (earbuds, headphones, mice, keyboards).
// Small: two rings; medium: up to four rings in a row; large: a list with bars.
import QtQuick
import Quickshell.Io
import "icons.js" as Ic

WidgetCard {
    id: w
    property var tr: function (k) { return k }
    property int battery: -1                 // this computer, -1 = no battery
    property bool charging: false
    property var devs: []                    // [{ name, pct, icon }]
    title: w.tr("wg_batt")
    icon: Ic.I.battery
    header: !w.small

    readonly property string pLaptop: "M4 6h16v10H4zM2 19h20"
    readonly property string pMouse: "M12 3a6 6 0 0 1 6 6v6a6 6 0 0 1-12 0V9a6 6 0 0 1 6-6zM12 7v4"
    readonly property string pKeys: "M3 7h18v10H3zM7 11h.01M11 11h.01M15 11h.01M7 14h10"
    function iconFor(kind) {
        return kind.indexOf("audio") === 0 || kind.indexOf("head") >= 0 ? Ic.I.headphones
             : kind.indexOf("mouse") >= 0 ? pMouse : kind.indexOf("keyboard") >= 0 ? pKeys : Ic.I.bluetooth
    }
    readonly property var items: {
        const out = []
        if (battery >= 0) out.push({ name: w.tr("wg_batt_this"), pct: battery, d: pLaptop, charging: charging })
        for (const d of devs) out.push({ name: d.name, pct: d.pct, d: iconFor(d.icon), charging: false })
        return out
    }
    function colorFor(p, ch) { return ch ? "#30d158" : p <= 20 ? "#ff453a" : w.light ? "#1d1d1f" : "#ffffff" }

    Process {
        id: probe
        // connected Bluetooth devices that tell their battery: "mac|name|icon|percent"
        command: ["sh", "-c", "timeout 4 bluetoothctl devices Connected 2>/dev/null | while read -r _ mac name; do " +
                  "i=$(timeout 3 bluetoothctl info \"$mac\" 2>/dev/null); " +
                  "p=$(echo \"$i\" | sed -n 's/.*Battery Percentage:.*(\\([0-9]*\\)).*/\\1/p'); [ -n \"$p\" ] || continue; " +
                  "printf '%s|%s|%s|%s\\n' \"$mac\" \"$name\" \"$(echo \"$i\" | sed -n 's/^[[:space:]]*Icon: //p')\" \"$p\"; done"]
        stdout: StdioCollector {
            onStreamFinished: {
                const out = []
                for (const l of text.split("\n")) {
                    const f = l.split("|"); if (f.length < 4) continue
                    out.push({ name: f[1], icon: f[2] || "", pct: parseInt(f[3]) || 0 })
                }
                w.devs = out
            }
        }
    }
    Timer { interval: 60000; repeat: true; running: w.visible; triggeredOnStart: true; onTriggered: probe.running = true }

    // small and medium: rings with the thing's icon inside, the percent under
    Row {
        visible: !w.large
        anchors.horizontalCenter: parent.horizontalCenter
        y: w.small ? 4 : 2
        spacing: w.small ? 14 : 18
        Repeater {
            model: w.items.slice(0, w.small ? 2 : 4)
            Column {
                required property var modelData
                spacing: 6
                Ring {
                    width: w.small ? 58 : 62; height: width
                    value: modelData.pct / 100
                    color: w.colorFor(modelData.pct, modelData.charging)
                    back: w.ink_(0.12)
                    LineIcon { anchors.centerIn: parent; width: 22; height: 22; d: modelData.d; color: w.ink; stroke: 2 }
                }
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.pct + "%"
                       color: w.ink; font.family: "Inter"; font.pixelSize: 13; font.weight: Font.DemiBold }
            }
        }
    }
    Text {
        visible: !w.large && w.items.length === 0
        anchors.centerIn: parent; width: w.content.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
        text: w.tr("wg_batt_none"); color: w.ink_(0.6); font.family: "Inter"; font.pixelSize: 12
    }
    // large: one row each, with a bar
    Column {
        visible: w.large
        width: w.content.width; spacing: 12
        Repeater {
            model: w.large ? w.items.slice(0, 5) : []
            Item {
                required property var modelData
                width: parent.width; height: 40
                Rectangle {
                    width: 36; height: 36; radius: 18; anchors.verticalCenter: parent.verticalCenter
                    color: w.ink_(0.08)
                    LineIcon { anchors.centerIn: parent; width: 18; height: 18; d: modelData.d; color: w.ink; stroke: 2 }
                }
                Text { x: 46; y: 2; width: parent.width - 46 - 50; elide: Text.ElideRight; text: modelData.name
                       color: w.ink; font.family: "Inter"; font.pixelSize: 13; font.weight: Font.Medium }
                Text { anchors.right: parent.right; y: 2; text: modelData.pct + "%"
                       color: w.ink; font.family: "Inter"; font.pixelSize: 13; font.weight: Font.DemiBold }
                Rectangle {
                    x: 46; y: 24; width: parent.width - 46; height: 6; radius: 3; color: w.ink_(0.12)
                    Rectangle { width: parent.width * Math.max(0.03, modelData.pct / 100); height: parent.height; radius: 3
                                color: w.colorFor(modelData.pct, modelData.charging)
                                Behavior on width { NumberAnimation { duration: 400; easing.type: Easing.OutCubic } } }
                }
            }
        }
        Text { visible: w.items.length === 0; text: w.tr("wg_batt_none"); color: w.ink_(0.6); font.family: "Inter"; font.pixelSize: 12 }
    }
}
