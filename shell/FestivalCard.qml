// Desktop widget: how many days until the next festival or holiday, and your own
// dates (exams, birthdays) from Settings > Desktop widgets (~/.config/udaya/countdowns.json).
// Festival dates: /usr/share/udaya/festivals.json (Government of India list).
import QtQuick
import Quickshell.Io
import "icons.js" as Ic

WidgetCard {
    id: w
    property var tr: function (k) { return k }
    property var loc: Qt.locale()
    property date now: new Date()
    property string mine: ""                 // path of countdowns.json
    property var festivals: []
    property var own: []
    title: w.tr("wg_festival")
    header: !w.small
    icon: Ic.I.gift

    FileView {
        path: "/usr/share/udaya/festivals.json"; printErrors: false
        onLoaded: {
            try {
                const d = JSON.parse(text())
                const list = d.days.map(x => ({ date: x.date, name: x.name }))
                // fixed-date days for the years after the list
                const last = list.length ? Number(list[list.length - 1].date.slice(0, 4)) : 2027
                for (let y = last + 1; y <= last + 3; y++)
                    for (const f of d.fixed) list.push({ date: y + "-" + f[0], name: f[1] })
                w.festivals = list
            } catch (e) { w.festivals = [] }
        }
    }
    FileView {
        path: w.mine; watchChanges: true; printErrors: false; onFileChanged: reload()
        onLoaded: { try { w.own = JSON.parse(text()).map(x => ({ date: x.date, name: x.name, mine: true })) } catch (e) { w.own = [] } }
        onLoadFailed: w.own = []
    }
    function dayNo(s) { const p = s.split("-"); return Date.UTC(+p[0], +p[1] - 1, +p[2]) / 86400000 }
    readonly property int today: Date.UTC(now.getFullYear(), now.getMonth(), now.getDate()) / 86400000
    readonly property var coming: festivals.concat(own)
        .map(x => Object.assign({ left: dayNo(x.date) - today }, x))
        .filter(x => x.left >= 0)
        .sort((a, b) => a.left - b.left || (b.mine ? 1 : 0) - (a.mine ? 1 : 0))
    readonly property var next: coming.length ? coming[0] : null
    readonly property var after: coming.slice(1, w.large ? 6 : 1)
    function inDays(n) {
        return n === 0 ? w.tr("fc_today") : n === 1 ? w.tr("fc_tomorrow") : w.tr("fc_in").replace("{n}", n)
    }
    function when(s) { const p = s.split("-"); return w.loc.toString(new Date(+p[0], +p[1] - 1, +p[2]), "ddd, d MMM") }

    // small: just the count and the name
    Column {
        visible: w.small
        width: w.content.width; spacing: 0
        Row {
            spacing: 6
            Text { text: w.next ? (w.next.left === 0 ? "★" : w.next.left) : "–"
                   color: w.accent; font.family: "Inter"; font.pixelSize: 50; font.weight: Font.Bold }
            Text { y: 32; visible: !!w.next && w.next.left > 0
                   text: w.next && w.next.left === 1 ? w.tr("fc_day") : w.tr("fc_days"); color: w.ink_(0.7); font.family: "Inter"; font.pixelSize: 14 }
        }
        Text { width: parent.width; elide: Text.ElideRight; maximumLineCount: 2; wrapMode: Text.WordWrap
               text: w.next ? w.next.name : w.tr("fc_none"); color: w.ink; font.family: "Inter"; font.pixelSize: 15; font.weight: Font.Bold }
        Text { width: parent.width; elide: Text.ElideRight; text: w.next ? w.when(w.next.date) : ""
               color: w.ink_(0.6); font.family: "Inter"; font.pixelSize: 12; topPadding: 2 }
    }
    // medium and large: the next one big, then what comes after
    Item {
        visible: !w.small
        width: w.content.width; height: 88
        Rectangle {
            width: 84; height: 84; radius: 22
            gradient: Gradient {
                GradientStop { position: 0; color: Qt.lighter(w.accent, 1.25) }
                GradientStop { position: 1; color: w.accent }
            }
            Column {
                anchors.centerIn: parent
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: w.next ? (w.next.left === 0 ? "★" : w.next.left) : "–"
                       color: w.onAccent; font.family: "Inter"; font.pixelSize: w.next && w.next.left > 99 ? 28 : 36; font.weight: Font.Bold }
                Text { anchors.horizontalCenter: parent.horizontalCenter; visible: !!w.next && w.next.left > 0
                       text: w.next && w.next.left === 1 ? w.tr("fc_day") : w.tr("fc_days"); color: w.onAccent; font.family: "Inter"; font.pixelSize: 12 }
            }
        }
        Column {
            x: 100; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 100; spacing: 4
            Text { width: parent.width; elide: Text.ElideRight; text: w.next ? w.next.name : w.tr("fc_none")
                   color: w.ink; font.family: "Inter"; font.pixelSize: 19; font.weight: Font.Bold }
            Text { width: parent.width; elide: Text.ElideRight; text: w.next ? w.inDays(w.next.left) + "  ·  " + w.when(w.next.date) : ""
                   color: w.ink_(0.65); font.family: "Inter"; font.pixelSize: 13 }
            Text { visible: !w.large && w.after.length > 0; width: parent.width; elide: Text.ElideRight
                   text: w.after.length ? w.tr("fc_then") + " " + w.after[0].name + " · " + w.inDays(w.after[0].left) : ""
                   color: w.ink_(0.5); font.family: "Inter"; font.pixelSize: 12 }
        }
    }
    Column {
        visible: w.large
        y: 104; width: w.content.width; spacing: 0
        Repeater {
            model: w.large ? w.after : []
            Item {
                required property var modelData
                width: parent.width; height: 38
                Rectangle { width: parent.width; height: 1; color: w.ink_(0.08) }
                Rectangle { x: 2; anchors.verticalCenter: parent.verticalCenter; width: 8; height: 8; radius: 4
                            color: modelData.mine ? "#5fd39a" : w.accent }
                Text { x: 20; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 130; elide: Text.ElideRight
                       text: modelData.name; color: w.ink; font.family: "Inter"; font.pixelSize: 14 }
                Text { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                       text: w.inDays(modelData.left); color: w.ink_(0.6); font.family: "Inter"; font.pixelSize: 13 }
            }
        }
    }
}
