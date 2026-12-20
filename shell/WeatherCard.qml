// Desktop widget: the weather where you are (the city in Settings > Language and
// region, or the one your time zone points to). From Open-Meteo (free, no account,
// only the city's latitude and longitude are sent). The last answer is kept in
// ~/.cache/udaya/weather.json, so it still shows something when you're offline.
import QtQuick
import Quickshell.Io
import "icons.js" as Ic

WidgetCard {
    id: w
    property var tr: function (k) { return k }
    property var loc: Qt.locale()
    property real lat: 17.385
    property real lon: 78.487
    property string place: ""
    property string cacheFile: ""
    property var wx: null                 // Open-Meteo's answer
    property bool offline: false
    property bool h24: false
    title: w.tr("wg_weather")
    icon: Ic.I.partly
    note: w.place
    height: 56 + 238

    // WMO weather codes -> (icon, words)
    function kind(code, day) {
        if (code === 0) return { i: day ? Ic.I.sun : Ic.I.moon, t: "wx_clear" }
        if (code <= 2) return { i: Ic.I.partly, t: "wx_partly" }
        if (code === 3) return { i: Ic.I.cloud, t: "wx_cloudy" }
        if (code === 45 || code === 48) return { i: Ic.I.fog, t: "wx_fog" }
        if (code >= 51 && code <= 57) return { i: Ic.I.rain, t: "wx_drizzle" }
        if ((code >= 61 && code <= 67) || (code >= 80 && code <= 82)) return { i: Ic.I.rain, t: "wx_rain" }
        if ((code >= 71 && code <= 77) || code === 85 || code === 86) return { i: Ic.I.snow, t: "wx_snow" }
        if (code >= 95) return { i: Ic.I.storm, t: "wx_storm" }
        return { i: Ic.I.cloud, t: "wx_cloudy" }
    }
    function hm(iso) {
        if (!iso) return "--"
        const d = new Date(iso)
        return w.loc.toString(d, w.h24 ? "HH:mm" : "h:mm AP")
    }

    FileView {
        id: cache
        path: w.cacheFile; printErrors: false; blockLoading: true
        onLoaded: { try { if (!w.wx) w.wx = JSON.parse(text()) } catch (e) {} }
    }
    function fetch() {
        const url = "https://api.open-meteo.com/v1/forecast?latitude=" + w.lat.toFixed(3) + "&longitude=" + w.lon.toFixed(3) +
                    "&current=temperature_2m,apparent_temperature,relative_humidity_2m,weather_code,is_day,wind_speed_10m" +
                    "&daily=weather_code,temperature_2m_max,temperature_2m_min,sunrise,sunset&timezone=auto&forecast_days=4"
        const x = new XMLHttpRequest()
        x.onreadystatechange = function () {
            if (x.readyState !== XMLHttpRequest.DONE) return
            if (x.status === 200) {
                try {
                    const d = JSON.parse(x.responseText)
                    d.place = w.place
                    w.wx = d; w.offline = false
                    cache.setText(JSON.stringify(d))
                } catch (e) { w.offline = true }
            } else w.offline = true
        }
        x.open("GET", url)
        x.send()
    }
    onLatChanged: retry.restart()
    onLonChanged: retry.restart()
    Timer { id: retry; interval: 1500; onTriggered: w.fetch() }
    Timer { interval: 30 * 60 * 1000; running: w.visible; repeat: true; triggeredOnStart: true; onTriggered: w.fetch() }
    Timer { interval: 60 * 1000; running: w.visible && w.offline; repeat: true; onTriggered: w.fetch() }   // try again soon when offline

    readonly property var cur: wx && wx.current ? wx.current : null
    readonly property var daily: wx && wx.daily ? wx.daily : null

    Text {
        visible: !w.cur
        width: w.content.width; wrapMode: Text.WordWrap
        text: w.tr("wx_wait"); color: w.ink_(0.6); font.family: "Inter"; font.pixelSize: 14
    }
    Item {
        visible: !!w.cur
        width: w.content.width; height: 104
        LineIcon { x: 0; y: 6; width: 64; height: 64; stroke: 1.5; color: w.accent
                   d: w.cur ? w.kind(w.cur.weather_code, w.cur.is_day === 1).i : "" }
        Text {
            x: 80; y: 0
            text: w.cur ? Math.round(w.cur.temperature_2m) + "°" : ""
            color: w.ink; font.family: "Inter"; font.pixelSize: 52; font.weight: Font.Light
        }
        Column {
            anchors.right: parent.right; y: 8; spacing: 4
            Text { anchors.right: parent.right; text: w.cur ? w.tr(w.kind(w.cur.weather_code, w.cur.is_day === 1).t) : ""
                   color: w.ink; font.family: "Inter"; font.pixelSize: 15; font.weight: Font.DemiBold }
            Text { anchors.right: parent.right; color: w.ink_(0.65); font.family: "Inter"; font.pixelSize: 12
                   text: w.cur ? w.tr("wx_feels").replace("{n}", Math.round(w.cur.apparent_temperature)) : "" }
            Text { anchors.right: parent.right; color: w.ink_(0.65); font.family: "Inter"; font.pixelSize: 12
                   text: w.daily ? "↑" + Math.round(w.daily.temperature_2m_max[0]) + "°  ↓" + Math.round(w.daily.temperature_2m_min[0]) + "°" : "" }
        }
        Row {
            y: 80; spacing: 18
            Text { color: w.ink_(0.65); font.family: "Inter"; font.pixelSize: 12; text: w.daily ? "↑ " + w.hm(w.daily.sunrise[0]) + "   ↓ " + w.hm(w.daily.sunset[0]) : "" }
            Text { color: w.ink_(0.65); font.family: "Inter"; font.pixelSize: 12; text: w.cur ? w.tr("wx_hum").replace("{n}", w.cur.relative_humidity_2m) + "  ·  " + w.tr("wx_wind").replace("{n}", Math.round(w.cur.wind_speed_10m)) : "" }
        }
    }
    Row {
        visible: !!w.daily
        y: 116; spacing: 10
        Repeater {
            model: w.daily ? [1, 2, 3] : []
            Rectangle {
                required property int modelData
                width: (w.content.width - 20) / 3; height: 100; radius: 16
                color: w.ink_(0.07)
                Column {
                    anchors.centerIn: parent; spacing: 6
                    Text { anchors.horizontalCenter: parent.horizontalCenter; color: w.ink_(0.7); font.family: "Inter"; font.pixelSize: 12; font.weight: Font.DemiBold
                           text: w.loc.toString(new Date(w.daily.time[modelData] + "T12:00:00"), "ddd") }
                    LineIcon { anchors.horizontalCenter: parent.horizontalCenter; width: 26; height: 26; color: w.ink
                               d: w.kind(w.daily.weather_code[modelData], true).i }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; color: w.ink; font.family: "Inter"; font.pixelSize: 13
                           text: Math.round(w.daily.temperature_2m_max[modelData]) + "°  " + Math.round(w.daily.temperature_2m_min[modelData]) + "°" }
                }
            }
        }
    }
    Text {
        visible: w.offline && !!w.cur
        anchors.bottom: parent.bottom; anchors.bottomMargin: -14; anchors.right: parent.right
        text: w.tr("wx_offline"); color: w.ink_(0.45); font.family: "Inter"; font.pixelSize: 11
    }
}
