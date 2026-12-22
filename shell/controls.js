// The Control Center's controls, like a Mac's (macOS 26 "Edit Controls").
// Each: id, category, the word for its name (strings.json key), an icon path, the sizes it
// can take and what kind of tile it is.
//   kind: pill (round switch + words that open its menu) | toggle | action | slider | music | info
//   sizes: s = small round, w = wide (2 cells), l = large (2x2), x = full width
.pragma library

var CATS = ["net", "disp", "sound", "focus", "cap", "sys", "acc", "apps"]

var P = {
    wifi: "M2 8.8a15 15 0 0 1 20 0M5 12.6a10 10 0 0 1 14 0M8.5 16.4a5 5 0 0 1 7 0M12 20h.01",
    bt: "m7 7 10 10-5 5V2l5 5L7 17",
    flight: "M17.8 19.2 16 11l3.5-3.5C21 6 21.5 4 21 3c-1-.5-3 0-4.5 1.5L13 8 4.8 6.2c-.5-.1-.9.1-1.1.5l-.3.5c-.2.5-.1 1 .3 1.3L9 12l-2 3H4l-1 1 3 2 2 3 1-1v-3l3-2 3.5 5.3c.3.4.8.5 1.3.3l.5-.2c.4-.3.6-.7.5-1.2z",
    hotspot: "M12 12h.01M8.5 15.5a5 5 0 0 1 0-7M15.5 8.5a5 5 0 0 1 0 7M5 19a10 10 0 0 1 0-14M19 5a10 10 0 0 1 0 14",
    vpn: "M12 3 4 6v6c0 5 3.5 8 8 9 4.5-1 8-4 8-9V6zM9 12l2 2 4-4",
    bright: "M12 8a4 4 0 1 0 0 8a4 4 0 1 0 0-8zM12 2v2M12 20v2M4.9 4.9l1.4 1.4M17.7 17.7l1.4 1.4M2 12h2M20 12h2M4.9 19.1l1.4-1.4M17.7 6.3l1.4-1.4",
    night: "M12 8a4 4 0 1 0 0 8a4 4 0 1 0 0-8zM12 2v2M12 20v2M2 12h2M20 12h2",
    dark: "M12 3a9 9 0 1 0 0 18a9 9 0 1 0 0-18zM12 3v18",
    lite: "M13 2 3 14h9l-1 8 10-12h-9z",
    text: "M4 7V4h16v3M9 20h6M12 4v16",
    wall: "M3 5h18v14H3zM3 15l5-5 4 4 3-3 6 6",
    keyb: "M3 7h18v10H3zM7 11h.01M11 11h.01M15 11h.01M7 14h10",
    sound: "M11 5 6 9H2v6h4l5 4zM15.5 8.5a5 5 0 0 1 0 7",
    mic: "M12 2a3 3 0 0 0-3 3v7a3 3 0 0 0 6 0V5a3 3 0 0 0-3-3zM19 10v2a7 7 0 0 1-14 0v-2M12 19v3",
    music: "M9 18V5l12-2v13M6 15a3 3 0 1 0 0 6a3 3 0 1 0 0-6zM18 13a3 3 0 1 0 0 6a3 3 0 1 0 0-6z",
    btbatt: "M3 14v-3a9 9 0 0 1 18 0v3M3 14h3v6H3zM18 14h3v6h-3z",
    focus: "M21 12.8A9 9 0 1 1 11.2 3a7 7 0 0 0 9.8 9.8z",
    timer: "M12 8v5l3 2M9 2h6M12 22a8 8 0 1 0 0-16a8 8 0 1 0 0 16z",
    stopwatch: "M12 13l2-2M10 2h4M12 22a8 8 0 1 0 0-16a8 8 0 1 0 0 16zM19 6l1.5-1.5",
    alarm: "M12 21a8 8 0 1 0 0-16a8 8 0 1 0 0 16zM12 9v4l2 2M5 3 2 6M22 6l-3-3",
    shot: "M4 8V6a2 2 0 0 1 2-2h2M16 4h2a2 2 0 0 1 2 2v2M20 16v2a2 2 0 0 1-2 2h-2M8 20H6a2 2 0 0 1-2-2v-2M12 9a3 3 0 1 0 0 6a3 3 0 1 0 0-6z",
    rec: "M12 3a9 9 0 1 0 0 18a9 9 0 1 0 0-18zM12 9a3 3 0 1 0 0 6a3 3 0 1 0 0-6z",
    picker: "m2 22 1-1h3l9-9M3 21v-3l9-9M15 6l3-3 3 3-3 3M12 9l3 3",
    camera: "M3 7h4l2-3h6l2 3h4v13H3zM12 10a4 4 0 1 0 0 8a4 4 0 1 0 0-8z",
    power: "M12 3v9M6.3 6.3a8 8 0 1 0 11.4 0",
    awake: "M17 8h1a4 4 0 0 1 0 8h-1M3 8h14v9a4 4 0 0 1-4 4H7a4 4 0 0 1-4-4zM6 2v3M10 2v3M14 2v3",
    lock: "M6 11h12v9H6zM8 11V8a4 4 0 0 1 8 0v3",
    users: "M9 11a3.5 3.5 0 1 0 0-7a3.5 3.5 0 1 0 0 7zM2.5 20a6.5 6.5 0 0 1 13 0M16 4.3a3.5 3.5 0 0 1 0 6.4M18 14a6 6 0 0 1 3.5 6",
    stage: "M9 5h11a1 1 0 0 1 1 1v12a1 1 0 0 1-1 1H9a1 1 0 0 1-1-1V6a1 1 0 0 1 1-1zM3 7v4M3 13v4",
    batt: "M3 7h15v10H3zM21 11v2M6 10v4",
    zoom: "M11 4a7 7 0 1 0 0 14a7 7 0 1 0 0-14zM20 20l-4-4M11 8v6M8 11h6",
    invert: "M12 3a9 9 0 1 0 0 18a9 9 0 1 0 0-18zM12 3v18M12 8h4M12 12h5M12 16h4",
    reader: "M3 10v4M7 7v10M11 4v16M15 8v8M19 11v2",
    calc: "M7 3h10a2 2 0 0 1 2 2v14a2 2 0 0 1-2 2H7a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2zM8 7h8M8 12h.01M12 12h.01M16 12h.01M8 16h.01M12 16h.01M16 16h.01",
    note: "M5 3h10l4 4v14H5zM9 12h6M9 16h4",
    files: "M3 6h6l2 2h10v11H3z"
}

// [id, category, kind, sizes, default size, colour when on]
var LIST = [
    ["wifi", "net", "pill", "wls", "w", "#0a7aff"],
    ["bt", "net", "pill", "wls", "w", "#0a7aff"],
    ["flight", "net", "toggle", "swl", "w", "#ff9f0a"],
    ["hotspot", "net", "toggle", "swl", "s", "#30d158"],
    ["vpn", "net", "toggle", "swl", "s", "#5e5ce6"],
    ["bright", "disp", "slider", "xw", "x", "#ffd60a"],
    ["night", "disp", "toggle", "swl", "s", "#ff9f0a"],
    ["dark", "disp", "toggle", "swl", "s", "#636366"],
    ["lite", "disp", "toggle", "swl", "s", "#0a7aff"],
    ["text", "disp", "action", "swl", "s", "#0a7aff"],
    ["wall", "disp", "action", "swl", "s", "#30b0c7"],
    ["keyb", "disp", "toggle", "swl", "s", "#0a7aff"],
    ["sound", "sound", "slider", "xw", "x", "#0a7aff"],
    ["mic", "sound", "toggle", "swl", "s", "#ff453a"],
    ["music", "sound", "music", "lwx", "l", "#ff375f"],
    ["btbatt", "sound", "info", "swl", "w", "#30d158"],
    ["focus", "focus", "toggle", "wsl", "w", "#5e5ce6"],
    ["timer", "focus", "action", "swl", "s", "#ff9f0a"],
    ["stopwatch", "focus", "action", "swl", "s", "#ff9f0a"],
    ["alarm", "focus", "action", "swl", "s", "#ff9f0a"],
    ["shot", "cap", "action", "swl", "s", "#636366"],
    ["rec", "cap", "action", "swl", "s", "#ff453a"],
    ["picker", "cap", "action", "swl", "s", "#bf5af2"],
    ["camera", "cap", "action", "swl", "s", "#636366"],
    ["power", "sys", "toggle", "swl", "s", "#30d158"],
    ["awake", "sys", "toggle", "swl", "s", "#a2845e"],
    ["lock", "sys", "action", "swl", "s", "#636366"],
    ["users", "sys", "action", "swl", "s", "#636366"],
    ["stage", "sys", "toggle", "wsl", "w", "#0a7aff"],
    ["batt", "sys", "info", "swl", "s", "#30d158"],
    ["zoom", "acc", "toggle", "swl", "s", "#0a7aff"],
    ["invert", "acc", "toggle", "swl", "s", "#636366"],
    ["reader", "acc", "action", "swl", "s", "#0a7aff"],
    ["calc", "apps", "action", "swl", "s", "#ff9f0a"],
    ["note", "apps", "action", "swl", "s", "#ffd60a"],
    ["files", "apps", "action", "swl", "s", "#0a7aff"]
]

var BY = {}
for (var i = 0; i < LIST.length; i++) {
    var r = LIST[i]
    BY[r[0]] = { id: r[0], cat: r[1], kind: r[2], sizes: r[3], size: r[4], color: r[5], d: P[r[0]] }
}

// the Control Center as it comes (the layout people had before Edit Controls)
var DEFAULT = [
    { id: "wifi", size: "w" }, { id: "music", size: "l" }, { id: "bt", size: "w" },
    { id: "flight", size: "w" }, { id: "focus", size: "w" },
    { id: "stage", size: "w" }, { id: "shot", size: "s" }, { id: "rec", size: "s" },
    { id: "night", size: "s" }, { id: "lite", size: "s" }, { id: "dark", size: "s" }, { id: "calc", size: "s" },
    { id: "bright", size: "x" }, { id: "sound", size: "x" }
]

function span(size) {
    return size === "s" ? [1, 1] : size === "w" ? [2, 1] : size === "l" ? [2, 2] : [4, 1]
}

// place tiles on a 4-column grid, in order, the way CSS grid does (each after the last)
function place(items) {
    var taken = []
    function free(r, c, w, h) {
        if (c + w > 4) return false
        for (var y = r; y < r + h; y++) for (var x = c; x < c + w; x++) if (taken[y] && taken[y][x]) return false
        return true
    }
    var out = [], cr = 0, cc = 0, rows = 0
    for (var i = 0; i < items.length; i++) {
        var s = span(items[i].size), w = s[0], h = s[1], r = cr, c = cc
        while (!free(r, c, w, h)) { c++; if (c > 3) { c = 0; r++ } }
        for (var y = r; y < r + h; y++) { taken[y] = taken[y] || [false, false, false, false]; for (var x = c; x < c + w; x++) taken[y][x] = true }
        out.push({ col: c, row: r, w: w, h: h })
        cr = r; cc = c + w; if (cc > 3) { cc = 0; cr++ }
        rows = Math.max(rows, r + h)
    }
    return { cells: out, rows: rows }
}
