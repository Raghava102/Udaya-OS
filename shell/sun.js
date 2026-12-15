// Sunrise / sunset for a place and day (NOAA approximation), and greetings.
.pragma library

function _rad(d) { return d * Math.PI / 180 }
function _deg(r) { return r * 180 / Math.PI }

// Returns {rise, set} as minutes after local midnight (null at polar day/night).
function times(date, lat, lon) {
    const start = new Date(date.getFullYear(), 0, 0)
    const day = Math.floor((date - start) / 86400000)
    const tzHours = -date.getTimezoneOffset() / 60
    const gamma = 2 * Math.PI / 365 * (day - 1)
    const eqTime = 229.18 * (0.000075 + 0.001868 * Math.cos(gamma) - 0.032077 * Math.sin(gamma)
                             - 0.014615 * Math.cos(2 * gamma) - 0.040849 * Math.sin(2 * gamma))
    const decl = 0.006918 - 0.399912 * Math.cos(gamma) + 0.070257 * Math.sin(gamma) - 0.006758 * Math.cos(2 * gamma)
               + 0.000907 * Math.sin(2 * gamma) - 0.002697 * Math.cos(3 * gamma) + 0.00148 * Math.sin(3 * gamma)
    const cosH = Math.cos(_rad(90.833)) / (Math.cos(_rad(lat)) * Math.cos(decl)) - Math.tan(_rad(lat)) * Math.tan(decl)
    if (cosH > 1 || cosH < -1)
        return { rise: null, set: null }
    const ha = _deg(Math.acos(cosH))
    const rise = 720 - 4 * (lon + ha) - eqTime + tzHours * 60
    const set = 720 - 4 * (lon - ha) - eqTime + tzHours * 60
    return { rise: rise, set: set }
}

function hhmm(mins, h24) {
    if (mins === null || mins === undefined) return "–"
    let h = Math.floor(mins / 60) % 24, m = Math.round(mins % 60)
    if (m === 60) { h = (h + 1) % 24; m = 0 }
    if (h24) return (h < 10 ? "0" : "") + h + ":" + (m < 10 ? "0" : "") + m
    const hh = h % 12 === 0 ? 12 : h % 12
    return hh + ":" + (m < 10 ? "0" : "") + m + (h < 12 ? " am" : " pm")
}

// [telugu, english] greeting for an hour
function greeting(hour) {
    if (hour >= 4 && hour < 12) return ["శుభోదయం", "Good morning"]
    if (hour >= 12 && hour < 16) return ["శుభ మధ్యాహ్నం", "Good afternoon"]
    if (hour >= 16 && hour < 20) return ["శుభ సాయంత్రం", "Good evening"]
    return ["శుభ రాత్రి", "Good night"]
}

// Latitude/longitude of a time zone from zone1970.tab text ("+1734+07828" style)
function zoneCoords(tabText, zone) {
    const lines = tabText.split("\n")
    for (let i = 0; i < lines.length; i++) {
        const f = lines[i].split("\t")
        if (f.length >= 3 && f[2] === zone) {
            const m = f[1].match(/^([+-])(\d{2})(\d{2})(\d{2})?([+-])(\d{3})(\d{2})(\d{2})?$/)
            if (!m) return null
            const lat = (m[1] === "-" ? -1 : 1) * (parseInt(m[2]) + parseInt(m[3]) / 60 + (m[4] ? parseInt(m[4]) / 3600 : 0))
            const lon = (m[5] === "-" ? -1 : 1) * (parseInt(m[6]) + parseInt(m[7]) / 60 + (m[8] ? parseInt(m[8]) / 3600 : 0))
            return { lat: lat, lon: lon }
        }
    }
    return null
}

// the key of that greeting in strings.json (g_morning, g_afternoon, g_evening, g_night)
function greetingKey(hour) {
    if (hour >= 4 && hour < 12) return "g_morning"
    if (hour >= 12 && hour < 16) return "g_afternoon"
    if (hour >= 16 && hour < 20) return "g_evening"
    return "g_night"
}
