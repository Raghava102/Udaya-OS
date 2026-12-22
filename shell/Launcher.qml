// Udaya launcher, glass ("Glass redesign", B): a big search capsule, and under
// it a frosted panel. Nothing typed: "continue where you left off", the goals,
// and a grid of big app icons. Typing: results on the left and the top hit,
// large, on the right. Hyprland blurs the desktop behind (layerrule
// "udaya-launcher"), so the glass is see-through; in Lite it is nearly solid.
//
//   search  → apps, things you can say ("movie", "wifi", "పాట"), sums (25*4),
//             recent files, and the App Store when nothing matches
//   goals   → Study · Work · Watch · Listen · Create · Fix · All (Tab).
//             The one that fits the time of day is picked when it opens.
//   rows    → ↑ ↓ move, Enter opens, Esc clears then closes
//
// Everything here is keyboard first; the mouse works too. The shell feeds it
// apps, usage and recent files and handles the signals.
import QtQuick
import QtQuick.Shapes
import "icons.js" as Ic
import "sun.js" as Sun

Item {
    id: lx
    focus: true

    // ---- inputs -----------------------------------------------------------------
    property var apps: []
    property var favourites: []     // desktop ids, used when there is no history yet
    property var usage: ({})        // id -> { n: times opened, h: [night, morning, afternoon, evening] }
    property var recent: []         // [{ name, url, ext }]
    property string userName: ""
    property var theme: null
    property bool lite: false
    property date now: new Date()
    property bool h24: false
    property var tr: function (k) { return k }
    property var loc: Qt.locale()

    // ---- outputs ----------------------------------------------------------------
    property var pinned: []          // desktop ids in the dock
    signal togglePin(string id)
    signal launchApp(string id)
    signal launchAction(string id, int index)
    signal openRecent(string url)
    signal searchStore(string text)
    signal intent(string what)
    signal power(string what)
    signal closed()

    // ---- state ------------------------------------------------------------------
    property string phase: "hidden"          // hidden | open | closing
    property string cat: "watch"             // the goal ("All" from the shell's IPC means every app)
    property int sel: 0
    property string query: ""
    property string confirmPower: ""

    readonly property bool light: theme ? theme.dark === false : false
    readonly property color accent: theme ? theme.accent : "#ff8a4c"
    readonly property color ink: light ? (theme ? theme.text : "#2a2238") : "#f2eef8"
    function ink_(a) { return Qt.rgba(ink.r, ink.g, ink.b, a) }
    readonly property color onAccent: (0.299 * accent.r + 0.587 * accent.g + 0.114 * accent.b) > 0.6 ? "#16121f" : "#ffffff"

    // ---- goals ------------------------------------------------------------------
    readonly property var goals: [
        { id: "study",  key: "lg_study",  icon: Ic.I.book,       cats: ["Education", "Science", "Math", "Dictionary", "Viewer", "Office"],
          files: ["pdf", "odt", "doc", "docx", "txt", "md"], mode: "mode:study", modeKey: "li_study" },
        { id: "work",   key: "lg_work",   icon: Ic.I.briefcase,  cats: ["Office", "Development", "TextEditor", "Utility", "Network"],
          files: ["odt", "ods", "odp", "docx", "xlsx", "pptx", "pdf"], mode: "mode:focus", modeKey: "g_focus" },
        { id: "watch",  key: "g_watch",   icon: Ic.I.film,       cats: ["Video", "AudioVideo", "Player", "Photography", "Viewer", "WebBrowser"],
          files: ["mp4", "mkv", "webm", "avi", "mov", "png", "jpg", "jpeg"], mode: "mode:movie", modeKey: "li_movie" },
        { id: "listen", key: "g_listen",  icon: Ic.I.headphones, cats: ["Audio", "Music", "Player", "AudioVideo"],
          files: ["mp3", "ogg", "flac", "m4a", "wav", "opus"], mode: "mode:sleep", modeKey: "li_sleep" },
        { id: "create", key: "lg_create", icon: Ic.I.palette,    cats: ["Graphics", "2DGraphics", "3DGraphics", "RasterGraphics", "VectorGraphics", "AudioVideoEditing", "Photography"],
          files: ["png", "jpg", "jpeg", "svg", "kra", "xcf"], mode: "", modeKey: "" },
        { id: "fix",    key: "g_fix",     icon: Ic.I.wrench,     cats: ["Settings", "System", "PackageManager", "Monitor", "Security"],
          files: [], mode: "", modeKey: "" },
        { id: "All",    key: "lg_all",    icon: Ic.I.grid,       cats: [], files: [], mode: "", modeKey: "" }
    ]
    function goal(id) { return goals.find(g => g.id === id) || goals[0] }
    // the goal that fits this time of day
    function goalForNow() {
        const h = now.getHours()
        return h >= 5 && h < 11 ? "study" : h < 17 ? "work" : h < 20 ? "watch" : "listen"
    }

    // ---- what to show -----------------------------------------------------------
    function has(app, list) { for (const c of list) if (app.cats.indexOf(c) >= 0) return true; return false }
    function score(a) {
        const u = usage[a.id], band = Math.floor(now.getHours() / 6)
        const fav = favourites.indexOf(a.id)
        return (u ? u.n + 3 * (u.h ? u.h[band] : 0) : 0) + (fav >= 0 ? 0.5 - fav * 0.01 : 0)
    }
    function appRow(a) {
        return { kind: "app", title: a.name, sub: a.generic || "", about: a.comment || a.generic || "", iconUrl: a.icon, color: a.color,
                 id: a.id, actions: a.actions || [], cats: a.cats || [] }
    }
    function fileRows(exts, limit) {
        const out = []
        for (const r of recent) {
            if (out.length >= limit) break
            if (!exts.length || exts.indexOf((r.ext || "").toLowerCase()) >= 0)
                out.push({ kind: "file", title: r.name, sub: tr("l_recentfile"), glyph: Ic.I.doc, color: "#4a4460", url: r.url, ext: (r.ext || "").toLowerCase() })
        }
        return out
    }
    readonly property var fixRows: [
        { kind: "intent", title: "Wi-Fi", sub: tr("li_wifi_s"), glyph: Ic.I.wifi, color: "#2f9de0", what: "wifi" },
        { kind: "intent", title: tr("li_bt"), sub: tr("li_bt_s"), glyph: Ic.I.bluetooth, color: "#3a6fd6", what: "bluetooth" },
        { kind: "intent", title: tr("cc_sound"), sub: tr("st_sound_sub"), glyph: Ic.I.volume, color: "#d94f7a", what: "sound" },
        { kind: "intent", title: tr("li_updates"), sub: tr("li_updates_s"), glyph: Ic.I.update, color: "#2c7a5a", what: "updates" },
        { kind: "intent", title: tr("st_safety"), sub: tr("safe_sub"), glyph: Ic.I.lock, color: "#5a5f7a", what: "safety" },
        { kind: "intent", title: tr("d_settings"), sub: tr("st_about"), glyph: Ic.I.gear, color: "#6b5bd6", what: "settings" }
    ]
    readonly property var sayings: [
        { words: ["movie", "film", "watch", "cinema", "సినిమా", "फ़िल्म"], title: tr("li_movie"), glyph: Ic.I.film, color: "#f08a24", what: "mode:movie" },
        { words: ["focus", "study", "exam", "చదువు", "पढ़ाई"], title: tr("li_study"), glyph: Ic.I.book, color: "#6b5bd6", what: "mode:study" },
        { words: ["sleep", "night", "నిద్ర"], title: tr("li_sleep"), glyph: Ic.I.moon, color: "#4a3f8f", what: "mode:sleep" },
        { words: ["wifi", "wi-fi", "internet", "net", "నెట్", "ఇంటర్నెట్", "इंटरनेट"], title: "Wi-Fi", glyph: Ic.I.wifi, color: "#2f9de0", what: "wifi" },
        { words: ["bluetooth", "earphones", "headphones", "airpods"], title: tr("li_bt"), glyph: Ic.I.bluetooth, color: "#3a6fd6", what: "bluetooth" },
        { words: ["sound", "volume", "speaker", "శబ్దం", "आवाज़"], title: tr("cc_sound"), glyph: Ic.I.volume, color: "#d94f7a", what: "sound" },
        { words: ["screenshot", "screen shot", "స్క్రీన్‌షాట్", "स्क्रीनशॉट"], title: tr("li_shot"), glyph: Ic.I.camera, color: "#8a5bd6", what: "screenshot" },
        { words: ["song", "music", "paata", "పాట", "गाना"], title: tr("li_music"), glyph: Ic.I.music, color: "#d94f7a", what: "music" },
        { words: ["theme", "wallpaper", "look", "colour", "color", "థీమ్"], title: tr("th_title"), glyph: Ic.I.palette, color: "#ff8a4c", what: "theme-next" },
        { words: ["update", "upgrade", "అప్‌డేట్"], title: tr("li_updates"), glyph: Ic.I.update, color: "#2c7a5a", what: "updates" },
        { words: ["setting", "settings", "సెట్టింగ్"], title: tr("d_settings"), glyph: Ic.I.gear, color: "#6b5bd6", what: "settings" }
    ]
    function calc(q) {
        const e = q.replace(/×/g, "*").replace(/÷/g, "/").replace(/,/g, "")
        if (!/^[\d\s+\-*/().%]+$/.test(e) || !/\d/.test(e) || !/[+\-*/%]/.test(e)) return null
        try { const v = Function("return (" + e + ")")(); return isFinite(v) ? Math.round(v * 1e8) / 1e8 : null } catch (err) { return null }
    }

    // the list: headers plus rows you can pick
    readonly property var rows: build(query, cat, apps, usage, recent)
    readonly property var grid: buildGrid(cat, apps, usage)
    readonly property var picks: query.trim() ? rows.filter(r => r.kind !== "header") : grid
    readonly property bool gridMode: !query.trim()
    readonly property int cols: 6
    // little helper programs people never open by hand: kept out of the grid (search still finds them)
    readonly property var helperRe: /^(org\.fcitx|fcitx|im-config|nm-connection-editor|blueman-manager|kbd-layout-viewer|org\.freedesktop\.IBus|ibus-setup|display-im6|debian-|xdg-|qv4l2|qvidcap|(vim|htop|nvtop)$)/i
    function buildGrid(cc) {
        const g = goal(cc)
        if (g.id === "fix") return fixRows
        const usable = apps.filter(a => !helperRe.test(a.id))
        if (g.id === "All") return usable.slice().sort((x, y) => x.name.localeCompare(y.name)).map(appRow)
        let list = usable.filter(a => has(a, g.cats))
        if (list.length < 6) {           // too few for this goal: fill with your most used apps
            const more = usable.filter(a => list.indexOf(a) < 0).sort((x, y) => score(y) - score(x) || x.name.localeCompare(y.name))
            list = list.concat(more.slice(0, 12 - list.length))
        }
        list.sort((x, y) => score(y) - score(x) || x.name.localeCompare(y.name))
        return list.slice(0, 18).map(appRow)
    }
    readonly property var selected: picks.length ? picks[Math.max(0, Math.min(sel, picks.length - 1))] : null
    function build(qq, cc) {
        const q = qq.trim().toLowerCase()
        const out = []
        if (q) {
            const v = calc(q)
            if (v !== null) {
                out.push({ kind: "header", title: tr("l_answer") })
                out.push({ kind: "calc", title: String(v), sub: tr("l_copy"), glyph: Ic.I.equal, color: accent, value: String(v) })
                return out
            }
            const said = sayings.filter(s => s.words.some(w => q.indexOf(w) >= 0 || (q.length >= 3 && w.indexOf(q) === 0)))
            if (said.length) {
                out.push({ kind: "header", title: tr("l_doit") })
                for (const s of said.slice(0, 2)) out.push({ kind: "intent", title: s.title, sub: "", glyph: s.glyph, color: s.color, what: s.what })
            }
            const scored = []
            for (const a of apps) {
                const n = a.name.toLowerCase(), g = (a.generic || "").toLowerCase(), k = (a.keywords || "").toLowerCase()
                const s = n.indexOf(q) === 0 ? 4 : n.indexOf(q) > 0 ? 3 : (g.indexOf(q) >= 0 || k.indexOf(q) >= 0) ? 2 : 0
                if (s) scored.push({ s: s + score(a) / 100, a: a })
            }
            scored.sort((x, y) => y.s - x.s || x.a.name.localeCompare(y.a.name))
            if (scored.length) {
                out.push({ kind: "header", title: tr("l_apps") })
                for (const x of scored.slice(0, 6)) out.push(appRow(x.a))
            }
            const files = recent.filter(r => r.name.toLowerCase().indexOf(q) >= 0).slice(0, 3)
            if (files.length) {
                out.push({ kind: "header", title: tr("l_files") })
                for (const r of files) out.push({ kind: "file", title: r.name, sub: tr("l_recentfile"), glyph: Ic.I.doc, color: "#4a4460", url: r.url, ext: (r.ext || "").toLowerCase() })
            }
            if (!said.length && !scored.length && !files.length)
                out.push({ kind: "store", title: tr("l_storefor").replace("{}", qq.trim()), sub: tr("d_store"), glyph: Ic.I.bag, color: "#2f9de0", text: qq.trim() })
            return out
        }
        const g = goal(cc)
        if (g.id === "All") {
            out.push({ kind: "header", title: tr("lg_all") + " · " + apps.length })
            for (const a of apps.slice().sort((x, y) => x.name.localeCompare(y.name))) out.push(appRow(a))
            return out
        }
        out.push({ kind: "header", title: tr("l_now") + " · " + tr(g.key) })
        if (g.id === "fix") {
            for (const r of fixRows) out.push(r)
            return out
        }
        let list = apps.filter(a => has(a, g.cats))
        if (!list.length) list = apps.slice()          // nothing for this goal yet: your most used apps
        list.sort((x, y) => score(y) - score(x) || x.name.localeCompare(y.name))
        for (const a of list.slice(0, 6)) out.push(appRow(a))
        const quick = []
        if (g.mode) quick.push({ kind: "intent", title: tr(g.modeKey), sub: tr("l_onekey"), glyph: Ic.I.bolt, color: "#2c9a7a", what: g.mode })
        for (const f of fileRows(g.files, 2)) quick.push(f)
        if (quick.length) {
            out.push({ kind: "header", title: tr("l_quick") })
            for (const r of quick) out.push(r)
        }
        return out
    }

    // ---- doing things ------------------------------------------------------------
    function open() {
        query = ""; search_.text = ""; cat = goalForNow(); sel = 0; confirmPower = ""
        phase = "open"
        search_.forceActiveFocus()
        if (lite) { dim.opacity = 1; stack.opacity = 1; stack.scale = 1; return }
        openFx.restart()
    }
    function close() {
        if (phase !== "open") return
        phase = "closing"
        if (lite) { finish(); return }
        closeFx.restart()
    }
    function finish() { phase = "hidden"; dim.opacity = 0; stack.opacity = 0; closed() }
    function setQuery(t) { search_.text = t }
    function pickGoal(id) { cat = id; sel = 0; search_.text = ""; gridView.positionViewAtBeginning() }
    function nextGoal(d) {
        const i = goals.findIndex(g => g.id === cat)
        pickGoal(goals[(i + d + goals.length) % goals.length].id)
    }
    function run(r) {
        if (!r) return
        switch (r.kind) {
        case "app": lx.launchApp(r.id); break
        case "intent": lx.intent(r.what); break
        case "file": lx.openRecent(r.url); break
        case "calc": lx.intent("copy:" + r.value); break
        case "store": lx.searchStore(r.text); break
        }
        close()
    }
    function move(d) {
        if (!picks.length) return
        if (gridMode) {
            sel = Math.max(0, Math.min(picks.length - 1, sel + d))
            gridView.positionViewAtIndex(sel, GridView.Contain)
            return
        }
        sel = (sel + d + picks.length) % picks.length
        const i = rows.indexOf(picks[sel])
        list.positionViewAtIndex(i === 1 ? 0 : i, ListView.Contain)
    }

    // ---- colours of the glass ---------------------------------------------------------
    readonly property color glass: lite ? (light ? Qt.rgba(0.97, 0.96, 0.99, 0.97) : Qt.rgba(0.10, 0.09, 0.15, 0.96))
                                        : (light ? Qt.rgba(1, 1, 1, 0.58) : Qt.rgba(0.09, 0.09, 0.16, 0.52))
    readonly property color glassEdge: light ? Qt.rgba(1, 1, 1, 0.85) : Qt.rgba(1, 1, 1, 0.20)
    readonly property color well: light ? Qt.rgba(1, 1, 1, 0.5) : Qt.rgba(1, 1, 1, 0.08)
    readonly property color wellHover: light ? Qt.rgba(1, 1, 1, 0.8) : Qt.rgba(1, 1, 1, 0.14)

    // ---- the desktop behind, dimmed a little (Hyprland blurs this layer) ----------------
    Rectangle {
        id: dim
        anchors.fill: parent
        color: lx.light ? Qt.rgba(1, 1, 1, 0.12) : Qt.rgba(0.02, 0.02, 0.06, 0.30)
        opacity: 0
        MouseArea { anchors.fill: parent; onClicked: lx.close() }
    }

    Column {
        id: stack
        readonly property real top_: Math.round(lx.height * 0.11)
        width: Math.min(lx.gridMode ? 800 : 920, lx.width - 60)
        anchors.horizontalCenter: parent.horizontalCenter
        y: top_
        spacing: 14
        opacity: 0
        transformOrigin: Item.Top
        Behavior on width { enabled: !lx.lite; NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

        // ---- the search capsule ----
        Rectangle {
            width: parent.width; height: 66; radius: 33
            color: lx.glass; border.color: lx.glassEdge
            MouseArea { anchors.fill: parent; onClicked: search_.forceActiveFocus() }
            Rectangle { x: 36; y: 1; width: parent.width - 72; height: 1; color: Qt.rgba(1, 1, 1, lx.light ? 0.95 : 0.3) }
            LineIcon { x: 26; anchors.verticalCenter: parent.verticalCenter; width: 22; height: 22; d: Ic.I.search; color: lx.ink_(0.6); stroke: 2 }
            TextInput {
                id: search_
                x: 62; width: parent.width - 62 - 76
                anchors.verticalCenter: parent.verticalCenter
                color: lx.ink; font.family: "Inter"; font.pixelSize: 22
                selectionColor: lx.accent; selectedTextColor: lx.onAccent
                clip: true
                onTextChanged: { lx.query = text; lx.sel = 0; if (text.trim()) list.positionViewAtBeginning() }
                Text {
                    visible: !search_.text
                    text: lx.tr("l_search_hint")
                    color: lx.ink_(0.45); font: search_.font
                    width: parent.width; elide: Text.ElideRight
                }
                Keys.onPressed: (e) => {
                    const g = lx.gridMode
                    if (e.key === Qt.Key_Escape) { e.accepted = true; if (search_.text) search_.text = ""; else lx.close() }
                    else if (e.key === Qt.Key_Down) { e.accepted = true; lx.move(g ? lx.cols : 1) }
                    else if (e.key === Qt.Key_Up) { e.accepted = true; lx.move(g ? -lx.cols : -1) }
                    else if (g && e.key === Qt.Key_Right && !search_.text) { e.accepted = true; lx.move(1) }
                    else if (g && e.key === Qt.Key_Left && !search_.text) { e.accepted = true; lx.move(-1) }
                    else if (e.key === Qt.Key_PageDown) { e.accepted = true; lx.move(g ? 3 * lx.cols : 6) }
                    else if (e.key === Qt.Key_PageUp) { e.accepted = true; lx.move(g ? -3 * lx.cols : -6) }
                    else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) { e.accepted = true; lx.run(lx.selected) }
                    else if (e.key === Qt.Key_Tab) { e.accepted = true; lx.nextGoal(1) }
                    else if (e.key === Qt.Key_Backtab) { e.accepted = true; lx.nextGoal(-1) }
                }
            }
            Rectangle {
                anchors.right: parent.right; anchors.rightMargin: 22; anchors.verticalCenter: parent.verticalCenter
                width: escT.implicitWidth + 14; height: 24; radius: 8
                color: lx.well; border.color: lx.ink_(0.14)
                Text { id: escT; anchors.centerIn: parent; text: "esc"; color: lx.ink_(0.6); font.family: "JetBrains Mono"; font.pixelSize: 12 }
            }
        }

        // ---- the glass panel ----
        Rectangle {
            id: panel
            width: parent.width
            height: lx.gridMode ? gridCol.implicitHeight : Math.min(470, lx.height * 0.66)
            radius: 30
            clip: true
            color: lx.glass; border.color: lx.glassEdge
            MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onWheel: (w) => w.accepted = false }   // clicks inside do not close
            Rectangle { x: 30; y: 1; width: parent.width - 60; height: 1; color: Qt.rgba(1, 1, 1, lx.light ? 0.95 : 0.3) }

            // ======== nothing typed: continue, goals, the app grid, the foot ========
            Column {
                id: gridCol
                visible: lx.gridMode
                width: parent.width
                topPadding: 20
                spacing: 16

                // continue where you left off
                Column {
                    visible: lx.recent.length > 0
                    x: 24; width: parent.width - 48; spacing: 10
                    Text { text: lx.tr("l_continue"); color: lx.ink_(0.55); font.family: "Inter"; font.pixelSize: 12; font.weight: Font.DemiBold; font.letterSpacing: 0.4 }
                    Row {
                        spacing: 10
                        Repeater {
                            model: lx.recent.slice(0, 3)
                            Rectangle {
                                required property var modelData
                                readonly property string ext: (modelData.ext || "").toLowerCase()
                                readonly property bool img: ["png", "jpg", "jpeg", "webp", "gif"].indexOf(ext) >= 0
                                width: (gridCol.width - 48 - 20) / 3; height: 56; radius: 18
                                color: rM.containsMouse ? lx.wellHover : lx.well
                                border.color: lx.ink_(0.08)
                                Rectangle {
                                    x: 8; anchors.verticalCenter: parent.verticalCenter
                                    width: 40; height: 40; radius: 12; clip: true
                                    gradient: Gradient {
                                        GradientStop { position: 0; color: Qt.lighter(lx.extColor(parent.parent.ext), 1.25) }
                                        GradientStop { position: 1; color: lx.extColor(parent.parent.ext) }
                                    }
                                    LineIcon { visible: !parent.parent.img; anchors.centerIn: parent; width: 18; height: 18; d: Ic.I.doc; color: "white"; stroke: 2 }
                                    Image { visible: parent.parent.img; anchors.fill: parent; fillMode: Image.PreserveAspectCrop; asynchronous: true
                                            sourceSize: Qt.size(80, 80); source: parent.parent.img ? modelData.url : "" }
                                }
                                Column {
                                    x: 58; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 68
                                    Text { width: parent.width; elide: Text.ElideMiddle; text: modelData.name; color: lx.ink; font.family: "Inter"; font.pixelSize: 13; font.weight: Font.DemiBold }
                                    Text { text: (parent.parent.ext || "file").toUpperCase(); color: lx.ink_(0.5); font.family: "Inter"; font.pixelSize: 11 }
                                }
                                MouseArea { id: rM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { lx.openRecent(modelData.url); lx.close() } }
                            }
                        }
                    }
                }

                // goals
                Flow {
                    x: 24; width: parent.width - 48; spacing: 8
                    Repeater {
                        model: lx.goals
                        Rectangle {
                            required property var modelData
                            readonly property bool on: modelData.id === lx.cat
                            width: gRow.implicitWidth + 26; height: 34; radius: 17
                            color: on ? (lx.light ? "#2a2238" : "#ffffff") : gMouse.containsMouse ? lx.wellHover : lx.well
                            border.color: on ? "transparent" : lx.ink_(0.08)
                            Behavior on color { enabled: !lx.lite; ColorAnimation { duration: 160 } }
                            Row {
                                id: gRow
                                anchors.centerIn: parent; spacing: 7
                                LineIcon { width: 15; height: 15; anchors.verticalCenter: parent.verticalCenter; d: modelData.icon; stroke: 2
                                           color: parent.parent.on ? (lx.light ? "#ffffff" : "#1a1626") : lx.ink_(0.8) }
                                Text { text: lx.tr(modelData.key); font.family: "Inter"; font.pixelSize: 13; font.weight: Font.DemiBold
                                       color: parent.parent.on ? (lx.light ? "#ffffff" : "#1a1626") : lx.ink_(0.85) }
                            }
                            MouseArea { id: gMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: lx.pickGoal(modelData.id) }
                        }
                    }
                }

                // the apps, big
                GridView {
                    id: gridView
                    x: 14; width: parent.width - 28
                    readonly property int rowsShown: Math.max(1, Math.min(Math.ceil(lx.grid.length / lx.cols),
                                                     Math.floor((lx.height * 0.70 - 66 - 14 - 200 - (lx.recent.length ? 82 : 0)) / cellHeight)))
                    height: rowsShown * cellHeight
                    cellWidth: width / lx.cols; cellHeight: 112
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    model: lx.gridMode ? lx.grid : []
                    delegate: Item {
                        id: cell
                        required property var modelData
                        required property int index
                        readonly property bool chosen: index === lx.sel
                        width: gridView.cellWidth; height: gridView.cellHeight
                        Rectangle {          // the chosen one: a soft glass well
                            anchors.fill: parent; anchors.margins: 4; radius: 20
                            color: cell.chosen ? lx.wellHover : cM.containsMouse ? lx.well : "transparent"
                            border.color: cell.chosen ? lx.ink_(0.14) : "transparent"
                        }
                        Item {
                            id: tileIcon
                            y: 12; anchors.horizontalCenter: parent.horizontalCenter
                            width: 64; height: 64
                            scale: cM.pressed ? 0.92 : cM.containsMouse && !lx.lite ? 1.06 : 1
                            Behavior on scale { enabled: !lx.lite; NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                            Image {
                                id: appImg
                                visible: cell.modelData.kind === "app" && status === Image.Ready
                                anchors.fill: parent; sourceSize: Qt.size(128, 128); asynchronous: true; smooth: true
                                source: cell.modelData.kind === "app" ? (cell.modelData.iconUrl || "") : ""
                            }
                            Rectangle {      // an app without an icon: its first letter on its colour
                                visible: cell.modelData.kind === "app" && appImg.status !== Image.Ready && appImg.status !== Image.Loading
                                anchors.fill: parent; anchors.margins: 4; radius: 16
                                gradient: Gradient {
                                    GradientStop { position: 0; color: Qt.lighter(cell.modelData.color || lx.accent, 1.3) }
                                    GradientStop { position: 1; color: cell.modelData.color || lx.accent }
                                }
                                Text { anchors.centerIn: parent; text: (cell.modelData.title || "?").charAt(0).toUpperCase(); color: "white"
                                       font.family: "Inter"; font.pixelSize: 26; font.weight: Font.Bold }
                            }
                            Rectangle {      // actions (Fix): a coloured tile with a sign
                                visible: cell.modelData.kind !== "app"
                                anchors.fill: parent; radius: 18
                                gradient: Gradient {
                                    GradientStop { position: 0; color: Qt.lighter(cell.modelData.color || lx.accent, 1.3) }
                                    GradientStop { position: 1; color: cell.modelData.color || lx.accent }
                                }
                                LineIcon { anchors.centerIn: parent; width: 28; height: 28; stroke: 2; d: cell.modelData.glyph || ""; color: "white" }
                            }
                        }
                        Text {
                            anchors.top: tileIcon.bottom; anchors.topMargin: 8
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: parent.width - 12; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
                            text: cell.modelData.title || ""
                            color: lx.ink; font.family: "Inter"; font.pixelSize: 13; font.weight: Font.Medium
                        }
                        MouseArea {
                            id: cM
                            anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            onEntered: lx.sel = cell.index
                            onClicked: (m) => {
                                if (m.button === Qt.RightButton) { const p = cell.mapToItem(lx, m.x, m.y); lx.rowMenu(cell.modelData, p.x, p.y); return }
                                lx.run(cell.modelData)
                            }
                        }
                    }
                }

                // the foot: key hints and power
                Item {
                    width: parent.width; height: 52
                    Rectangle { x: 24; width: parent.width - 48; height: 1; color: lx.ink_(0.08) }
                    Row {
                        x: 26; anchors.verticalCenter: parent.verticalCenter; spacing: 16
                        Repeater {
                            model: [["↑↓←→", "k_move"], ["tab", "k_goals"], ["↵", "l_open"]]
                            Row {
                                required property var modelData
                                spacing: 6
                                Rectangle {
                                    width: kT.implicitWidth + 12; height: 22; radius: 7
                                    color: lx.well; border.color: lx.ink_(0.12)
                                    Text { id: kT; anchors.centerIn: parent; text: modelData[0]; color: lx.ink_(0.65); font.family: "JetBrains Mono"; font.pixelSize: 11 }
                                }
                                Text { text: lx.tr(modelData[1]); color: lx.ink_(0.55); font.family: "Inter"; font.pixelSize: 12; anchors.verticalCenter: parent.verticalCenter }
                            }
                        }
                    }
                    Row {
                        anchors.right: parent.right; anchors.rightMargin: 18; anchors.verticalCenter: parent.verticalCenter; spacing: 8
                        Repeater {
                            model: [{ id: "lock", icon: Ic.I.lock, tip: "lock" }, { id: "switchuser", icon: Ic.I.users, tip: "pw_switch" },
                                    { id: "logout", icon: Ic.I.logout, tip: "pw_logout" },
                                    { id: "restart", icon: Ic.I.restart, tip: "restart" }, { id: "off", icon: Ic.I.power, tip: "shutdown" }]
                            Rectangle {
                                required property var modelData
                                readonly property bool armed: lx.confirmPower === modelData.id
                                width: armed ? armT.implicitWidth + 24 : 36; height: 36; radius: 18
                                Behavior on width { enabled: !lx.lite; NumberAnimation { duration: 160 } }
                                color: armed ? "#ff6b61" : pMouse.containsMouse ? lx.wellHover : lx.well
                                border.color: armed ? "transparent" : lx.ink_(0.1)
                                LineIcon { visible: !parent.armed; anchors.centerIn: parent; width: 16; height: 16; d: modelData.icon; color: lx.ink_(0.8); stroke: 2 }
                                Text { id: armT; visible: parent.armed; anchors.centerIn: parent; text: lx.tr(modelData.tip) + "?"; color: "white"; font.family: "Inter"; font.pixelSize: 12; font.weight: Font.DemiBold }
                                MouseArea {
                                    id: pMouse
                                    anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        if (modelData.id === "lock" || modelData.id === "switchuser" || parent.armed) { lx.power(modelData.id); lx.close() }
                                        else lx.confirmPower = modelData.id
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // ======== typing: results on the left, the top hit on the right ========
            Row {
                visible: !lx.gridMode
                anchors.fill: parent
                ListView {
                    id: list
                    width: Math.round(parent.width * 0.5)
                    height: parent.height
                    topMargin: 10; bottomMargin: 12
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    model: lx.gridMode ? [] : lx.rows
                    readonly property int selIndex: lx.selected && !lx.gridMode ? lx.rows.indexOf(lx.selected) : -1
                    function yOf(i) { let y = 0; for (let k = 0; k < i; k++) y += lx.rows[k].kind === "header" ? 30 : 52; return y }
                    Rectangle {
                        id: hl
                        parent: list.contentItem
                        visible: list.selIndex >= 0
                        x: 10; width: list.width - 20
                        y: list.yOf(list.selIndex)
                        height: 52; radius: 16
                        color: Qt.rgba(lx.accent.r, lx.accent.g, lx.accent.b, lx.light ? 0.18 : 0.24)
                        border.color: Qt.rgba(lx.accent.r, lx.accent.g, lx.accent.b, 0.35)
                        Behavior on y { enabled: !lx.lite; NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                    }
                    delegate: Item {
                        id: rowItem
                        required property var modelData
                        required property int index
                        readonly property bool header: modelData.kind === "header"
                        readonly property bool chosen: modelData === lx.selected
                        width: list.width
                        height: header ? 30 : 52
                        Text {
                            visible: rowItem.header
                            x: 24; anchors.bottom: parent.bottom; anchors.bottomMargin: 6
                            text: rowItem.modelData.title || ""
                            color: lx.ink_(0.5); font.family: "Inter"; font.pixelSize: 12; font.weight: Font.DemiBold; font.letterSpacing: 0.3
                        }
                        Row {
                            visible: !rowItem.header
                            x: 20; anchors.verticalCenter: parent.verticalCenter; spacing: 12
                            Rectangle {
                                width: 36; height: 36; radius: 11
                                anchors.verticalCenter: parent.verticalCenter
                                color: rowItem.modelData.kind === "app" ? "transparent" : (rowItem.modelData.color || lx.accent)
                                Image {
                                    visible: rowItem.modelData.kind === "app"
                                    anchors.fill: parent; sourceSize: Qt.size(72, 72); asynchronous: true
                                    source: rowItem.modelData.kind === "app" ? (rowItem.modelData.iconUrl || "") : ""
                                }
                                LineIcon {
                                    visible: rowItem.modelData.kind !== "app"
                                    anchors.centerIn: parent; width: 18; height: 18; stroke: 2
                                    d: rowItem.modelData.glyph || ""; color: "white"
                                }
                            }
                            Column {
                                anchors.verticalCenter: parent.verticalCenter
                                width: list.width - 20 - 36 - 12 - 60
                                Text {
                                    width: parent.width; elide: Text.ElideRight
                                    text: rowItem.modelData.title || ""
                                    color: lx.ink
                                    font.family: "Inter"; font.pixelSize: rowItem.modelData.kind === "calc" ? 22 : 15
                                    font.weight: rowItem.modelData.kind === "calc" ? Font.DemiBold : Font.Medium
                                }
                                Text {
                                    visible: text !== ""
                                    width: parent.width; elide: Text.ElideRight
                                    text: rowItem.modelData.sub || ""
                                    color: lx.ink_(0.55); font.family: "Inter"; font.pixelSize: 12
                                }
                            }
                        }
                        Rectangle {
                            visible: rowItem.chosen && !rowItem.header
                            anchors.right: parent.right; anchors.rightMargin: 22; anchors.verticalCenter: parent.verticalCenter
                            width: 28; height: 22; radius: 7
                            color: lx.well; border.color: lx.ink_(0.16)
                            Text { anchors.centerIn: parent; text: "↵"; color: lx.ink_(0.7); font.pixelSize: 13 }
                        }
                        MouseArea {
                            enabled: !rowItem.header
                            anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            onEntered: lx.sel = lx.picks.indexOf(rowItem.modelData)
                            onClicked: (m) => {
                                if (m.button === Qt.RightButton) {
                                    const p = rowItem.mapToItem(lx, m.x, m.y)
                                    lx.rowMenu(rowItem.modelData, p.x, p.y)
                                    return
                                }
                                lx.run(rowItem.modelData)
                            }
                        }
                    }
                }

                // ---- the top hit, large, in its own glass card ----
                Item {
                    id: detail
                    width: parent.width - list.width
                    height: parent.height
                    readonly property var r: lx.gridMode ? null : lx.selected
                    readonly property bool isImage: r && r.kind === "file" && ["png", "jpg", "jpeg", "webp", "gif", "svg"].indexOf(r.ext) >= 0
                    Rectangle {
                        anchors.fill: parent; anchors.margins: 12; anchors.leftMargin: 0
                        radius: 24; color: lx.well; border.color: lx.ink_(0.08)
                        clip: true
                        Column {
                            visible: detail.r !== null
                            x: 26; y: 26; width: parent.width - 52; spacing: 12
                            Item {
                                width: parent.width; height: detail.isImage ? 170 : 80
                                Item {
                                    visible: !detail.isImage
                                    width: 80; height: 80
                                    Image {
                                        visible: detail.r && detail.r.kind === "app"
                                        anchors.fill: parent; sourceSize: Qt.size(160, 160); asynchronous: true
                                        source: detail.r && detail.r.kind === "app" ? (detail.r.iconUrl || "") : ""
                                    }
                                    Rectangle {
                                        visible: detail.r && detail.r.kind !== "app"
                                        anchors.fill: parent; radius: 24
                                        gradient: Gradient {
                                            GradientStop { position: 0; color: Qt.lighter(detail.r ? detail.r.color || lx.accent : lx.accent, 1.3) }
                                            GradientStop { position: 1; color: detail.r ? detail.r.color || lx.accent : lx.accent }
                                        }
                                        LineIcon { anchors.centerIn: parent; width: 36; height: 36; stroke: 1.8; color: "white"; d: detail.r ? detail.r.glyph || "" : "" }
                                    }
                                }
                                Rectangle {
                                    visible: detail.isImage
                                    width: parent.width; height: 170; radius: 16; clip: true
                                    color: lx.ink_(0.06)
                                    Image {
                                        anchors.fill: parent; fillMode: Image.PreserveAspectCrop; asynchronous: true
                                        sourceSize: Qt.size(640, 400)
                                        source: detail.isImage ? detail.r.url : ""
                                    }
                                }
                            }
                            Text {
                                width: parent.width; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight
                                text: detail.r ? detail.r.title : ""
                                color: lx.ink; font.family: "Inter"; font.weight: Font.Bold
                                font.pixelSize: detail.r && detail.r.kind === "calc" ? 44 : 26
                            }
                            Text {
                                width: parent.width; wrapMode: Text.Wrap; maximumLineCount: 4; elide: Text.ElideRight
                                text: !detail.r ? "" : detail.r.kind === "app" ? (detail.r.about || detail.r.sub || "")
                                      : detail.r.kind === "file" ? decodeURIComponent(String(detail.r.url).replace("file://", ""))
                                      : detail.r.kind === "calc" ? lx.tr("l_copy")
                                      : detail.r.kind === "store" ? lx.tr("li_store_s")
                                      : (detail.r.sub || "")
                                color: lx.ink_(0.65); font.family: "Inter"; font.pixelSize: 14; lineHeight: 1.25
                            }
                            Flow {
                                width: parent.width; spacing: 8
                                Repeater {
                                    model: !detail.r ? []
                                         : detail.r.kind === "app" ? [{ t: lx.tr("l_open") + "  ↵", k: -1 }].concat(detail.r.actions.slice(0, 2).map((a, i) => ({ t: a, k: i })))
                                                                      .concat([{ t: lx.pinned.indexOf(detail.r.id) >= 0 ? lx.tr("m_unpin") : lx.tr("m_pin"), k: -3 }])
                                         : detail.r.kind === "file" ? [{ t: lx.tr("l_open") + "  ↵", k: -1 }, { t: lx.tr("d_files"), k: -2 }]
                                         : [{ t: (detail.r.kind === "calc" ? lx.tr("l_copyshort") : lx.tr("l_open")) + "  ↵", k: -1 }]
                                    Rectangle {
                                        required property var modelData
                                        required property int index
                                        height: 36; radius: 18
                                        width: aT.implicitWidth + 30
                                        color: index === 0 ? lx.accent : aMouse.containsMouse ? lx.wellHover : lx.well
                                        border.color: index === 0 ? "transparent" : lx.ink_(0.1)
                                        Text { id: aT; anchors.centerIn: parent; text: modelData.t; color: index === 0 ? lx.onAccent : lx.ink; font.family: "Inter"; font.pixelSize: 13; font.weight: Font.DemiBold }
                                        MouseArea {
                                            id: aMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                const r = detail.r
                                                if (modelData.k === -1) lx.run(r)
                                                else if (modelData.k === -2) { lx.intent("reveal:" + r.url); lx.close() }
                                                else if (modelData.k === -3) lx.togglePin(r.id)
                                                else { lx.launchAction(r.id, modelData.k); lx.close() }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                        Text {
                            visible: detail.r === null
                            anchors.centerIn: parent
                            text: lx.tr("l_ask"); color: lx.ink_(0.4); font.family: "Inter"; font.pixelSize: 14
                        }
                    }
                }
            }
        }
    }

    function extColor(e) {
        return ["pdf"].indexOf(e) >= 0 ? "#e5484d" : ["doc", "docx", "odt", "txt", "md"].indexOf(e) >= 0 ? "#3e7bfa"
             : ["xls", "xlsx", "ods", "csv"].indexOf(e) >= 0 ? "#2f9e6b" : ["ppt", "pptx", "odp"].indexOf(e) >= 0 ? "#f08a24"
             : ["mp4", "mkv", "webm", "mov", "avi"].indexOf(e) >= 0 ? "#8a5bd6" : ["mp3", "flac", "ogg", "m4a", "wav", "opus"].indexOf(e) >= 0 ? "#d94f7a"
             : ["png", "jpg", "jpeg", "webp", "gif", "svg"].indexOf(e) >= 0 ? "#2bb3c0" : "#6b6585"
    }

    // ---- motion: a quick, soft pop (none in Lite) -----------------------------------
    ParallelAnimation {
        id: openFx
        NumberAnimation { target: dim; property: "opacity"; from: 0; to: 1; duration: 180 }
        NumberAnimation { target: stack; property: "opacity"; from: 0; to: 1; duration: 200 }
        NumberAnimation { target: stack; property: "scale"; from: 0.96; to: 1; duration: 300; easing.type: Easing.OutBack; easing.overshoot: 1.2 }
        NumberAnimation { target: stack; property: "y"; from: stack.top_ - 12; to: stack.top_; duration: 300; easing.type: Easing.OutCubic }
    }
    ParallelAnimation {
        id: closeFx
        NumberAnimation { target: dim; property: "opacity"; to: 0; duration: 150 }
        NumberAnimation { target: stack; property: "opacity"; to: 0; duration: 140 }
        NumberAnimation { target: stack; property: "scale"; to: 0.97; duration: 150; easing.type: Easing.InCubic }
        onStopped: lx.finish()
    }

    // right-click on a row: the same things as the buttons on the right, plus Pin to dock
    function rowMenu(r, x, y) {
        if (!r || r.kind === "header") return
        const items = [{ label: tr("l_open"), icon: Ic.I.play, run: () => lx.run(r) }]
        if (r.kind === "app") {
            r.actions.slice(0, 4).forEach((a, i) => items.push({ label: a, icon: Ic.I.plus, run: () => { lx.launchAction(r.id, i); lx.close() } }))
            items.push({ sep: true })
            const on = pinned.indexOf(r.id) >= 0
            items.push({ label: on ? tr("m_unpin") : tr("m_pin"), icon: Ic.I.pin, run: () => lx.togglePin(r.id) })
        } else if (r.kind === "file") {
            items.push({ label: tr("d_files"), icon: Ic.I.folder, run: () => { lx.intent("reveal:" + r.url); lx.close() } })
        }
        rowCm.openAt(x, y, items)
    }
    ContextMenu { id: rowCm; theme: lx.theme; onClosed: search_.forceActiveFocus() }
}
