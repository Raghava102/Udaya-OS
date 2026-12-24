// The Dark switch (Control Center, Settings): the theme in use in the other look.
// Backgrounds and text change; the accent, sun colours and wallpaper stay.
// Kept in step with with_mode() in /usr/lib/udaya/python/udaya_ui.py (the apps' copy).
.pragma library

function _rgb(h) {
    h = String(h || "#000000").replace("#", "").slice(0, 6)
    return [0, 2, 4].map(i => parseInt(h.slice(i, i + 2), 16))
}
function mix(a, b, t) {
    const x = _rgb(a), y = _rgb(b)
    return "#" + x.map((v, i) => Math.round(v + (y[i] - v) * t).toString(16).padStart(2, "0")).join("")
}
function luminance(h) {
    const c = _rgb(h)
    return (0.299 * c[0] + 0.587 * c[1] + 0.114 * c[2]) / 255
}
// mode: "light", "dark", or "" for the theme's own look
function withMode(t, mode) {
    if (!t || (mode !== "light" && mode !== "dark")) return t
    const dark = t.dark !== false
    if ((mode === "dark") === dark) return t
    let acc = t.accent || "#ff8a4c"
    let bg, surface, text, muted
    if (mode === "light") {
        bg = mix("#fbf9f6", acc, 0.05); surface = mix("#ffffff", acc, 0.08)
        text = mix("#1d1a24", acc, 0.12); muted = mix("#6d6779", acc, 0.18)
        if (luminance(acc) > 0.72) acc = mix(acc, "#000000", 0.25)
    } else {
        bg = mix("#15131b", acc, 0.06); surface = mix("#211e29", acc, 0.08)
        text = mix("#eeeaf3", acc, 0.06); muted = mix("#8e879c", acc, 0.12)
    }
    const out = Object.assign({}, t)
    out.dock = Object.assign({}, t.dock || {}, { pill: surface, text: text, launcherTile: bg, border: acc })
    out.dark = mode === "dark"; out.accent = acc; out.bg = bg; out.surface = surface
    out.text = text; out.muted = muted; out.flipped = true
    return out
}
