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
    title: w.small && w.place ? w.place : w.tr("wg_weather")
    icon: Ic.I.partly
    note: w.place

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

    readonly property var now_: w.cur ? w.kind(w.cur.weather_code, w.cur.is_day === 1) : null

    Text {
        visible: !w.cur
        width: w.content.width; wrapMode: Text.WordWrap
        text: w.tr("wx_wait"); color: w.ink_(0.6); font.family: "Inter"; font.pixelSize: w.small ? 12 : 14
    }

    // ---- small: the temperature, the sky, today's high and low ----
    Item {
        visible: w.small && !!w.cur
        width: w.content.width; height: w.content.height
        Text { y: -4; text: w.cur ? Math.round(w.cur.temperature_2m) + "°" : ""
               color: w.ink; font.family: "Inter"; font.pixelSize: 46; font.weight: Font.Light }
        LineIcon { anchors.right: parent.right; y: 2; width: 34; height: 34; stroke: 1.6; color: w.accent; d: w.now_ ? w.now_.i : "" }
        Column {
            anchors.bottom: parent.bottom; width: parent.width; spacing: 2
            Text { width: parent.width; elide: Text.ElideRight; text: w.now_ ? w.tr(w.now_.t) : ""
                   color: w.ink; font.family: "Inter"; font.pixelSize: 13; font.weight: Font.DemiBold }
            Text { color: w.ink_(0.65); font.family: "Inter"; font.pixelSize: 12
                   text: w.daily ? "↑" + Math.round(w.daily.temperature_2m_max[0]) + "°  ↓" + Math.round(w.daily.temperature_2m_min[0]) + "°" : "" }
        }
    }

    // ---- medium and large: now on the left, the next days on the right (medium) or below (large) ----
    Item {
        visible: !w.small && !!w.cur
        width: w.content.width; height: w.large ? 104 : w.content.height
        LineIcon { x: 0; y: w.large ? 6 : 2; width: w.large ? 64 : 40; height: width; stroke: 1.5; color: w.accent; d: w.now_ ? w.now_.i : "" }
        Text {
            x: w.large ? 80 : 48; y: w.large ? 0 : -6
            text: w.cur ? Math.round(w.cur.temperature_2m) + "°" : ""
            color: w.ink; font.family: "Inter"; font.pixelSize: w.large ? 52 : 46; font.weight: Font.Light
        }
        Column {
            visible: w.large
            anchors.right: parent.right; y: 8; spacing: 4
            Text { anchors.right: parent.right; text: w.now_ ? w.tr(w.now_.t) : ""
                   color: w.ink; font.family: "Inter"; font.pixelSize: 15; font.weight: Font.DemiBold }
            Text { anchors.right: parent.right; color: w.ink_(0.65); font.family: "Inter"; font.pixelSize: 12
                   text: w.cur ? w.tr("wx_feels").replace("{n}", Math.round(w.cur.apparent_temperature)) : "" }
            Text { anchors.right: parent.right; color: w.ink_(0.65); font.family: "Inter"; font.pixelSize: 12
                   text: w.daily ? "↑" + Math.round(w.daily.temperature_2m_max[0]) + "°  ↓" + Math.round(w.daily.temperature_2m_min[0]) + "°" : "" }
        }
        Column {
            visible: !w.large
            anchors.bottom: parent.bottom; width: 150; spacing: 2
            Text { width: parent.width; elide: Text.ElideRight; text: w.now_ ? w.tr(w.now_.t) : ""
                   color: w.ink; font.family: "Inter"; font.pixelSize: 14; font.weight: Font.DemiBold }
            Text { color: w.ink_(0.65); font.family: "Inter"; font.pixelSize: 12
                   text: w.daily ? "↑" + Math.round(w.daily.temperature_2m_max[0]) + "°  ↓" + Math.round(w.daily.temperature_2m_min[0]) + "°" : "" }
        }
        Text {
            visible: w.large
            y: 80; width: parent.width; elide: Text.ElideRight
            color: w.ink_(0.65); font.family: "Inter"; font.pixelSize: 12
            text: w.cur ? w.tr("wx_hum").replace("{n}", w.cur.relative_humidity_2m) + "  ·  " + w.tr("wx_wind").replace("{n}", Math.round(w.cur.wind_speed_10m)) : ""
        }
    }
    Row {
        visible: !w.small && !!w.daily
        x: w.large ? 0 : w.content.width - width
        y: w.large ? 116 : 0
        spacing: w.large ? 10 : 6
        Repeater {
            model: w.daily ? [1, 2, 3] : []
            Rectangle {
                required property int modelData
                width: w.large ? (w.content.width - 20) / 3 : 56; height: w.large ? 100 : w.content.height; radius: w.large ? 16 : 14
                color: w.ink_(0.07)
                Column {
                    anchors.centerIn: parent; spacing: w.large ? 6 : 5
                    Text { anchors.horizontalCenter: parent.horizontalCenter; color: w.ink_(0.7); font.family: "Inter"; font.pixelSize: 12; font.weight: Font.DemiBold
                           text: w.loc.toString(new Date(w.daily.time[modelData] + "T12:00:00"), "ddd") }
                    LineIcon { anchors.horizontalCenter: parent.horizontalCenter; width: w.large ? 26 : 22; height: width; color: w.ink
                               d: w.kind(w.daily.weather_code[modelData], true).i }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; color: w.ink; font.family: "Inter"; font.pixelSize: w.large ? 13 : 12
                           text: Math.round(w.daily.temperature_2m_max[modelData]) + "°" + (w.large ? "  " : "\n") + Math.round(w.daily.temperature_2m_min[modelData]) + "°"
                           horizontalAlignment: Text.AlignHCenter; lineHeight: 0.95 }
                }
            }
        }
    }
    // large only: sunrise, sunset and how the air feels
    Grid {
        visible: w.large && !!w.daily
        y: 230; columns: 2; columnSpacing: 10; rowSpacing: 8
        Repeater {
            model: w.large && w.daily && w.cur ? [
                { i: Ic.I.sun, t: w.tr("sunrise") + "  " + w.hm(w.daily.sunrise[0]) },
                { i: Ic.I.moon, t: w.tr("sunset") + "  " + w.hm(w.daily.sunset[0]) }] : []
            Rectangle {
                required property var modelData
                width: (w.content.width - 10) / 2; height: 34; radius: 12; color: w.ink_(0.06)
                LineIcon { x: 10; anchors.verticalCenter: parent.verticalCenter; width: 16; height: 16; d: modelData.i; color: w.accent }
                Text { x: 34; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 42; elide: Text.ElideRight
                       text: modelData.t; color: w.ink; font.family: "Inter"; font.pixelSize: 12 }
            }
        }
    }
    Text {
        visible: w.offline && !!w.cur && !w.small
        anchors.bottom: parent.bottom; anchors.right: parent.right
        text: w.tr("wx_offline"); color: w.ink_(0.45); font.family: "Inter"; font.pixelSize: 11
    }
}
