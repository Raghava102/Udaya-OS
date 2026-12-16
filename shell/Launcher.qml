// Udaya launcher, "split palette": one frosted panel over a blurred desktop.
// Results on the left; on the right a big view of the chosen one: what it is,
// what it does, its actions, a picture preview for images. Omarchy Walker's
// simplicity with a macOS-like finish.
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
    readonly property var picks: rows.filter(r => r.kind !== "header")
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
        if (lite) { dim.opacity = 1; panel.opacity = 1; panel.scale = 1; return }
        openFx.restart()
    }
    function close() {
        if (phase !== "open") return
        phase = "closing"
        if (lite) { finish(); return }
        closeFx.restart()
    }
    function finish() { phase = "hidden"; dim.opacity = 0; panel.opacity = 0; closed() }
    function setQuery(t) { search_.text = t }
    function pickGoal(id) { cat = id; sel = 0; search_.text = ""; list.positionViewAtBeginning() }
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
        sel = (sel + d + picks.length) % picks.length
        const i = rows.indexOf(picks[sel])
        list.positionViewAtIndex(i === 1 ? 0 : i, ListView.Contain)
    }

    // ---- the desktop behind, dimmed (Hyprland blurs this layer) -------------------
    Rectangle {
        id: dim
        anchors.fill: parent
        color: lx.light ? Qt.rgba(1, 1, 1, 0.18) : Qt.rgba(0.03, 0.02, 0.07, 0.38)
        opacity: 0
        MouseArea { anchors.fill: parent; onClicked: lx.close() }
    }

    // ---- the panel -------------------------------------------------------------------
    Rectangle {
        id: panel
        width: Math.min(1000, lx.width - 80)
        height: Math.min(lx.height * 0.72, col.implicitHeight)
        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.round(lx.height * 0.13)
        radius: 20
        clip: true
        opacity: 0
        transformOrigin: Item.Top
        color: lx.light ? Qt.rgba(0.985, 0.98, 1, 0.86) : Qt.rgba(0.11, 0.094, 0.16, 0.80)
        border.color: lx.light ? Qt.rgba(0, 0, 0, 0.1) : Qt.rgba(1, 1, 1, 0.14)
        border.width: 1
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onWheel: (w) => w.accepted = false }   // clicks inside do not close

        // the light catching the top edge, and the sunrise line in the theme's colour
        Rectangle {
            x: 1; y: 1; width: parent.width - 2; height: 1
            color: lx.light ? Qt.rgba(1, 1, 1, 0.9) : Qt.rgba(1, 1, 1, 0.12)
        }
        Rectangle {
            width: parent.width; height: 2
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: "transparent" }
                GradientStop { position: 0.5; color: lx.accent }
                GradientStop { position: 1.0; color: "transparent" }
            }
        }

        Column {
            id: col
            width: parent.width

            // search
            Item {
                width: parent.width; height: 62
                LineIcon { x: 20; anchors.verticalCenter: parent.verticalCenter; width: 21; height: 21; d: Ic.I.search; color: lx.ink_(0.55); stroke: 2 }
                TextInput {
                    id: search_
                    x: 54; width: parent.width - 54 - 70
                    anchors.verticalCenter: parent.verticalCenter
                    color: lx.ink; font.family: "Inter"; font.pixelSize: 20
                    selectionColor: lx.accent; selectedTextColor: lx.onAccent
                    clip: true
                    onTextChanged: { lx.query = text; lx.sel = 0; list.positionViewAtBeginning() }
                    Text {
                        visible: !search_.text
                        text: lx.tr(Sun.greetingKey(lx.now.getHours())) + (lx.userName ? ", " + lx.userName : "") + ". " + lx.tr("l_ask")
                        color: lx.ink_(0.45); font: search_.font
                        width: parent.width; elide: Text.ElideRight
                    }
                    Keys.onPressed: (e) => {
                        if (e.key === Qt.Key_Escape) { e.accepted = true; if (search_.text) search_.text = ""; else lx.close() }
                        else if (e.key === Qt.Key_Down) { e.accepted = true; lx.move(1) }
                        else if (e.key === Qt.Key_Up) { e.accepted = true; lx.move(-1) }
                        else if (e.key === Qt.Key_PageDown) { e.accepted = true; lx.move(6) }
                        else if (e.key === Qt.Key_PageUp) { e.accepted = true; lx.move(-6) }
                        else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) { e.accepted = true; lx.run(lx.selected) }
                        else if (e.key === Qt.Key_Tab) { e.accepted = true; lx.nextGoal(1) }
                        else if (e.key === Qt.Key_Backtab) { e.accepted = true; lx.nextGoal(-1) }
                    }
                }
                Rectangle {
                    anchors.right: parent.right; anchors.rightMargin: 18; anchors.verticalCenter: parent.verticalCenter
                    width: escT.implicitWidth + 12; height: 22; radius: 6
                    color: "transparent"; border.color: lx.ink_(0.18)
                    Text { id: escT; anchors.centerIn: parent; text: "esc"; color: lx.ink_(0.55); font.family: "JetBrains Mono"; font.pixelSize: 12 }
                }
            }

            // goals
            Flow {
                x: 16; width: parent.width - 32; spacing: 8
                bottomPadding: 12
                Repeater {
                    model: lx.goals
                    Rectangle {
                        required property var modelData
                        readonly property bool on: modelData.id === lx.cat && !lx.query
                        width: gRow.implicitWidth + 24; height: 30; radius: 15
                        color: on ? lx.accent : gMouse.containsMouse ? lx.ink_(0.08) : "transparent"
                        border.color: on ? "transparent" : lx.ink_(0.16)
                        Behavior on color { ColorAnimation { duration: 160 } }
                        Row {
                            id: gRow
                            anchors.centerIn: parent; spacing: 6
                            LineIcon { width: 15; height: 15; anchors.verticalCenter: parent.verticalCenter; d: modelData.icon; color: parent.parent.on ? lx.onAccent : lx.ink_(0.8); stroke: 2 }
                            Text { text: lx.tr(modelData.key); color: parent.parent.on ? lx.onAccent : lx.ink_(0.85); font.family: "Inter"; font.pixelSize: 13; font.weight: parent.parent.on ? Font.DemiBold : Font.Normal }
                        }
                        MouseArea { id: gMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: lx.pickGoal(modelData.id) }
                    }
                }
            }
            Rectangle { width: parent.width; height: 1; color: lx.ink_(0.08) }

            // the body: rows on the left, the chosen one in detail on the right
            Row {
            width: parent.width
            height: Math.min(440, lx.height * 0.72 - 62 - 42 - 1 - 44)
            ListView {
                id: list
                width: Math.round(parent.width * 0.47)
                height: parent.height
                topMargin: 6; bottomMargin: 10
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                model: lx.rows
                // the selection glides from row to row (worked out from the rows
                // themselves: ListView resets currentIndex whenever the list changes)
                readonly property int selIndex: lx.selected ? lx.rows.indexOf(lx.selected) : -1
                function yOf(i) { let y = 0; for (let k = 0; k < i; k++) y += lx.rows[k].kind === "header" ? 30 : 46; return y }
                Rectangle {
                    id: hl
                    parent: list.contentItem
                    visible: list.selIndex >= 0
                    x: 8; width: list.width - 16
                    y: list.yOf(list.selIndex)
                    height: 46; radius: 11
                    color: lx.light ? Qt.rgba(0, 0, 0, 0.06) : Qt.rgba(1, 1, 1, 0.09)
                    border.color: lx.light ? Qt.rgba(0, 0, 0, 0.04) : Qt.rgba(1, 1, 1, 0.06)
                    Behavior on y { enabled: !lx.lite; NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                }
                delegate: Item {
                    id: rowItem
                    required property var modelData
                    required property int index
                    readonly property bool header: modelData.kind === "header"
                    readonly property bool chosen: modelData === lx.selected
                    width: list.width
                    height: header ? 30 : 46
                    Text {
                        visible: rowItem.header
                        x: 22; anchors.bottom: parent.bottom; anchors.bottomMargin: 6
                        text: rowItem.modelData.title || ""
                        color: lx.ink_(0.5); font.family: "Inter"; font.pixelSize: 12; font.weight: Font.DemiBold; font.letterSpacing: 0.3
                    }
                    Row {
                        visible: !rowItem.header
                        x: 18; anchors.verticalCenter: parent.verticalCenter; spacing: 12
                        Rectangle {
                            width: 32; height: 32; radius: 9
                            anchors.verticalCenter: parent.verticalCenter
                            color: rowItem.modelData.kind === "app" ? "transparent" : (rowItem.modelData.color || lx.accent)
                            Image {
                                visible: rowItem.modelData.kind === "app"
                                anchors.fill: parent; sourceSize: Qt.size(64, 64); asynchronous: true
                                source: rowItem.modelData.kind === "app" ? (rowItem.modelData.iconUrl || "") : ""
                            }
                            LineIcon {
                                visible: rowItem.modelData.kind !== "app"
                                anchors.centerIn: parent; width: 18; height: 18; stroke: 2
                                d: rowItem.modelData.glyph || ""; color: "white"
                            }
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: rowItem.modelData.title || ""
                            color: lx.ink
                            font.family: "Inter"; font.pixelSize: rowItem.modelData.kind === "calc" ? 22 : 15
                            font.weight: rowItem.modelData.kind === "calc" ? Font.DemiBold : Font.Medium
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: rowItem.modelData.sub || ""
                            color: lx.ink_(0.5); font.family: "Inter"; font.pixelSize: 13
                            width: Math.max(0, list.width - 120 - Math.min(rowItem.width * 0.45, 200)); elide: Text.ElideRight
                        }
                    }
                    Rectangle {
                        visible: rowItem.chosen && !rowItem.header
                        anchors.right: parent.right; anchors.rightMargin: 20; anchors.verticalCenter: parent.verticalCenter
                        width: 26; height: 22; radius: 6
                        color: "transparent"; border.color: lx.ink_(0.2)
                        Text { anchors.centerIn: parent; text: "↵"; color: lx.ink_(0.65); font.pixelSize: 13 }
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

            Rectangle { width: 1; height: parent.height; color: lx.ink_(0.08) }
            // ---- the chosen one, in detail ----
            Item {
                id: detail
                width: parent.width - list.width - 1
                height: parent.height
                readonly property var r: lx.selected
                readonly property bool isImage: r && r.kind === "file" && ["png", "jpg", "jpeg", "webp", "gif", "svg"].indexOf(r.ext) >= 0
                clip: true
                Column {
                    visible: detail.r !== null
                    x: 28; y: 26; width: parent.width - 56; spacing: 12
                    // the big picture: the app icon, an image preview, or the action's sign
                    Item {
                        width: parent.width; height: detail.isImage ? 170 : 76
                        Rectangle {
                            visible: !detail.isImage
                            width: 76; height: 76; radius: 22
                            color: detail.r && detail.r.kind === "app" ? lx.ink_(0.06) : (detail.r ? detail.r.color || lx.accent : lx.accent)
                            Image {
                                visible: detail.r && detail.r.kind === "app"
                                anchors.centerIn: parent; width: 60; height: 60; sourceSize: Qt.size(120, 120); asynchronous: true
                                source: detail.r && detail.r.kind === "app" ? (detail.r.iconUrl || "") : ""
                            }
                            LineIcon {
                                visible: detail.r && detail.r.kind !== "app"
                                anchors.centerIn: parent; width: 36; height: 36; stroke: 1.8; color: "white"
                                d: detail.r ? detail.r.glyph || "" : ""
                            }
                        }
                        Rectangle {
                            visible: detail.isImage
                            width: parent.width; height: 170; radius: 14; clip: true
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
                        font.pixelSize: detail.r && detail.r.kind === "calc" ? 44 : 24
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
                    // what you can do with it
                    Flow {
                        width: parent.width; spacing: 8
                        Repeater {
                            model: !detail.r ? []
                                 : detail.r.kind === "app" ? [{ t: lx.tr("l_open") + "  ↵", k: -1 }].concat(detail.r.actions.slice(0, 3).map((a, i) => ({ t: a, k: i })))
                                                              .concat([{ t: lx.pinned.indexOf(detail.r.id) >= 0 ? lx.tr("m_unpin") : lx.tr("m_pin"), k: -3 }])
                                 : detail.r.kind === "file" ? [{ t: lx.tr("l_open") + "  ↵", k: -1 }, { t: lx.tr("d_files"), k: -2 }]
                                 : [{ t: (detail.r.kind === "calc" ? lx.tr("l_copyshort") : lx.tr("l_open")) + "  ↵", k: -1 }]
                            Rectangle {
                                required property var modelData
                                required property int index
                                height: 32; radius: 16
                                width: aT.implicitWidth + 28
                                color: index === 0 ? lx.accent : aMouse.containsMouse ? lx.ink_(0.12) : lx.ink_(0.07)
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
                    // a little more about an app: its kinds, in plain words
                    Text {
                        visible: detail.r && detail.r.kind === "app" && detail.r.cats.length > 0
                        width: parent.width; wrapMode: Text.Wrap
                        text: detail.r && detail.r.cats ? detail.r.cats.filter(c => c.indexOf("X-") !== 0 && c !== "Qt" && c !== "KDE" && c !== "GTK" && c !== "GNOME").slice(0, 4).join(" · ") : ""
                        color: lx.ink_(0.4); font.family: "Inter"; font.pixelSize: 12
                    }
                }
                // nothing chosen yet
                Text {
                    visible: detail.r === null
                    anchors.centerIn: parent
                    text: lx.tr("l_ask"); color: lx.ink_(0.35); font.family: "Inter"; font.pixelSize: 14
                }
            }
            }

            // the foot: the sun, key hints, power
            Rectangle {
                width: parent.width; height: 44
                color: lx.light ? Qt.rgba(0, 0, 0, 0.03) : Qt.rgba(0, 0, 0, 0.14)
                Rectangle { width: parent.width; height: 1; color: lx.ink_(0.08) }
                Row {
                    x: 18; anchors.verticalCenter: parent.verticalCenter; spacing: 8
                    Rectangle {           // half a sun on the horizon
                        width: 16; height: 8; radius: 8
                        anchors.verticalCenter: parent.verticalCenter
                        color: lx.accent
                        Rectangle { y: 4; width: 16; height: 4; color: lx.accent }
                    }
                    Text { text: "Udaya"; color: lx.ink_(0.65); font.family: "Inter"; font.pixelSize: 12; font.weight: Font.DemiBold; anchors.verticalCenter: parent.verticalCenter }
                }
                Row {
                    anchors.centerIn: parent; spacing: 16
                    Repeater {
                        model: [["↑↓", "k_move"], ["tab", "k_goals"], ["↵", "l_open"]]
                        Row {
                            required property var modelData
                            spacing: 6
                            Rectangle {
                                width: kT.implicitWidth + 10; height: 20; radius: 5
                                color: "transparent"; border.color: lx.ink_(0.18)
                                Text { id: kT; anchors.centerIn: parent; text: modelData[0]; color: lx.ink_(0.6); font.family: "JetBrains Mono"; font.pixelSize: 11 }
                            }
                            Text { text: lx.tr(modelData[1]); color: lx.ink_(0.55); font.family: "Inter"; font.pixelSize: 12; anchors.verticalCenter: parent.verticalCenter }
                        }
                    }
                }
                Row {
                    anchors.right: parent.right; anchors.rightMargin: 12; anchors.verticalCenter: parent.verticalCenter; spacing: 4
                    Repeater {
                        model: [{ id: "lock", icon: Ic.I.lock, tip: "lock" }, { id: "restart", icon: Ic.I.restart, tip: "restart" }, { id: "off", icon: Ic.I.power, tip: "shutdown" }]
                        Rectangle {
                            required property var modelData
                            readonly property bool armed: lx.confirmPower === modelData.id
                            width: armed ? armT.implicitWidth + 20 : 30; height: 30; radius: 15
                            Behavior on width { NumberAnimation { duration: 160 } }
                            color: armed ? "#ff6b61" : pMouse.containsMouse ? lx.ink_(0.1) : "transparent"
                            LineIcon { visible: !parent.armed; anchors.centerIn: parent; width: 16; height: 16; d: modelData.icon; color: lx.ink_(0.7); stroke: 2 }
                            Text { id: armT; visible: parent.armed; anchors.centerIn: parent; text: lx.tr(modelData.tip) + "?"; color: "white"; font.family: "Inter"; font.pixelSize: 12; font.weight: Font.DemiBold }
                            MouseArea {
                                id: pMouse
                                anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (modelData.id === "lock" || parent.armed) { lx.power(modelData.id); lx.close() }
                                    else lx.confirmPower = modelData.id
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // ---- motion: a quick, soft pop (none in Lite) -----------------------------------
    ParallelAnimation {
        id: openFx
        NumberAnimation { target: dim; property: "opacity"; from: 0; to: 1; duration: 180 }
        NumberAnimation { target: panel; property: "opacity"; from: 0; to: 1; duration: 200 }
        NumberAnimation { target: panel; property: "scale"; from: 0.96; to: 1; duration: 280; easing.type: Easing.OutBack; easing.overshoot: 1.3 }
        NumberAnimation { target: panel; property: "y"; from: Math.round(lx.height * 0.13) - 10; to: Math.round(lx.height * 0.13); duration: 280; easing.type: Easing.OutCubic }
    }
    ParallelAnimation {
        id: closeFx
        NumberAnimation { target: dim; property: "opacity"; to: 0; duration: 150 }
        NumberAnimation { target: panel; property: "opacity"; to: 0; duration: 140 }
        NumberAnimation { target: panel; property: "scale"; to: 0.97; duration: 150; easing.type: Easing.InCubic }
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
