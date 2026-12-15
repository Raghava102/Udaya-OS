// Sunrise launcher (design screen 2): apps sit on an arc around a rising sun.
// Hover or ←/→ picks an app, the sun shows its quick actions, typing searches
// apps and things you can say ("movie", "wifi", "పాట"). Pure QtQuick: the
// shell feeds it apps and handles the signals.
import QtQuick
import QtQuick.Shapes
import "icons.js" as Ic
import "sun.js" as Sun

Item {
    id: lx
    focus: true

    // ---- inputs -----------------------------------------------------------------
    // apps: [{ id, name, generic, icon (url or ""), color, cats: [..], keywords, actions: [names] }]
    property var apps: []
    property var favourites: []     // desktop ids for "For you"
    property var recent: []         // [{ name, url, ext }]
    property string userName: ""
    property var theme: null
    property bool lite: false
    property date now: new Date()
    property bool h24: false
    property var tr: function (k) { return k }      // words in the user's language (from shell.qml)
    property var loc: Qt.locale()

    // ---- outputs ----------------------------------------------------------------
    signal launchApp(string id)
    signal launchAction(string id, int index)
    signal openRecent(string url)
    signal searchStore(string text)
    signal intent(string what)
    signal power(string what)
    signal closed()

    // ---- state ------------------------------------------------------------------
    property string phase: "hidden"         // hidden | open | closing | launching
    property string cat: "For you"
    property int off: 0
    property int sel: 4
    property real offAnim: off
    Behavior on offAnim { enabled: !lx.lite; NumberAnimation { duration: 550; easing.type: Easing.OutBack; easing.overshoot: 1.2 } }
    property real px: 0                      // parallax from the mouse, -1..1
    property real py: 0
    property string query: ""
    property var launch: null                // { name, color, icon, x, y }
    property string confirmPower: ""

    readonly property var cats: ["For you", "Work", "Study", "Create", "Play", "System", "All"]
    readonly property var catKeys: ({ "For you": "lg_foryou", "Work": "lg_work", "Study": "lg_study", "Create": "lg_create", "Play": "lg_play", "System": "lg_system", "All": "lg_all" })
    readonly property int slots: 9
    readonly property real step: 17.5
    readonly property real radius: 480
    readonly property var names: listFor(cat)
    readonly property int maxOff: Math.max(0, names.length - slots)
    readonly property real pad: names.length < slots ? (slots - names.length) / 2 : 0
    readonly property var selected: names.length ? names[Math.max(0, Math.min(sel, names.length - 1))] : null
    readonly property real selAngle: angleOf(sel - offAnim)
    readonly property var results: query.trim() ? search(query) : []
    readonly property color accent: theme ? theme.accent : "#ff8a4c"
    // the launcher is always a sky at dusk: light themes lend it their dark ink colour
    readonly property color deep: theme ? (theme.dark === false ? Qt.darker(theme.text, 1.6) : theme.bg) : "#0e0a22"
    readonly property var greet: Sun.greeting(now.getHours())

    function angleOf(i) { return 160 - (i + pad) * step }
    function posOf(i) {           // stage position of slot i (relative to off)
        const a = angleOf(i) * Math.PI / 180
        return Qt.point(720 + radius * Math.cos(a), 900 - radius * Math.sin(a))
    }

    function has(app, list) { for (const c of list) if (app.cats.indexOf(c) >= 0) return true; return false }
    function listFor(c) {
        const all = apps.slice().sort((a, b) => a.name.localeCompare(b.name))
        switch (c) {
        case "For you": {
            const out = []
            for (const id of favourites) { const a = apps.find(x => x.id === id); if (a && out.indexOf(a) < 0) out.push(a) }
            for (const a of all) { if (out.length >= slots) break; if (out.indexOf(a) < 0 && has(a, ["Office", "Network", "AudioVideo"])) out.push(a) }
            return out.slice(0, Math.max(slots, out.length))
        }
        case "Work": return all.filter(a => has(a, ["Office", "Development", "Utility", "TextEditor"]))
        case "Study": return all.filter(a => has(a, ["Education", "Science", "Math", "Dictionary", "Viewer"]))
        case "Create": return all.filter(a => has(a, ["Graphics", "AudioVideoEditing", "Recorder", "Photography", "2DGraphics", "3DGraphics"]))
        case "Play": return all.filter(a => has(a, ["Game", "Player", "Audio", "Video", "AudioVideo"]))
        case "System": return all.filter(a => has(a, ["System", "Settings", "PackageManager", "Monitor", "TerminalEmulator", "FileManager", "Security"]))
        default: return all
        }
    }

    readonly property var intents: [
        { words: ["movie", "watch", "film", "సినిమా", "फ़िल्म"], title: tr("li_movie"), sub: tr("li_movie_s"), color: "#f08a24", icon: Ic.I.film, what: "mode:movie" },
        { words: ["focus", "study", "చదువు", "पढ़ाई"], title: tr("li_study"), sub: tr("li_study_s"), color: "#6b5bd6", icon: Ic.I.book, what: "mode:study" },
        { words: ["sleep", "night", "నిద్ర"], title: tr("li_sleep"), sub: tr("li_sleep_s"), color: "#4a3f8f", icon: Ic.I.moon, what: "mode:sleep" },
        { words: ["wifi", "wi-fi", "internet", "net", "నెట్", "इंटरनेट"], title: "Wi-Fi", sub: tr("li_wifi_s"), color: "#2f9de0", icon: Ic.I.wifi, what: "wifi" },
        { words: ["bluetooth", "earphones", "headphones"], title: tr("li_bt"), sub: tr("li_bt_s"), color: "#3a6fd6", icon: Ic.I.bluetooth, what: "bluetooth" },
        { words: ["screenshot", "screen shot", "ఫోటో", "स्क्रीनशॉट"], title: tr("li_shot"), sub: tr("li_shot_s"), color: "#8a5bd6", icon: Ic.I.camera, what: "screenshot" },
        { words: ["song", "music", "పాట", "गाना"], title: tr("li_music"), sub: tr("li_music_s"), color: "#d94f7a", icon: Ic.I.music, what: "music" },
        { words: ["theme", "wallpaper", "look", "colour", "color"], title: tr("li_theme"), sub: tr("li_theme_s"), color: "#ff8a4c", icon: Ic.I.palette, what: "theme-next" },
        { words: ["update", "upgrade"], title: tr("li_updates"), sub: tr("li_updates_s"), color: "#2c7a5a", icon: Ic.I.update, what: "updates" },
        { words: ["app", "install", "store", "discover"], title: tr("li_store"), sub: tr("li_store_s"), color: "#2f9de0", icon: Ic.I.bag, what: "store" }
    ]
    function search(q) {
        q = q.trim().toLowerCase()
        let out = []
        for (const it of intents)
            if (it.words.some(w => q.indexOf(w) >= 0 || (q.length >= 3 && w.indexOf(q) === 0)))
                out.push({ kind: "intent", title: it.title, sub: it.sub, color: it.color, icon: it.icon, what: it.what })
        const scored = []
        for (const a of apps) {
            const n = a.name.toLowerCase(), g = (a.generic || "").toLowerCase(), k = (a.keywords || "").toLowerCase()
            const s = n.indexOf(q) === 0 ? 3 : n.indexOf(q) > 0 ? 2 : (g.indexOf(q) >= 0 || k.indexOf(q) >= 0) ? 1 : 0
            if (s) scored.push({ s: s, a: a })
        }
        scored.sort((x, y) => y.s - x.s || x.a.name.localeCompare(y.a.name))
        for (const x of scored)
            out.push({ kind: "app", title: x.a.name, sub: x.a.generic || tr("l_app"), color: x.a.color, iconUrl: x.a.icon, id: x.a.id })
        return out.slice(0, 6)
    }

    // ---- open / close -----------------------------------------------------------
    function open() {
        query = ""; search_.text = ""; cat = "For you"; off = 0; sel = Math.min(4, Math.max(0, names.length - 1))
        offAnim = 0; launch = null; confirmPower = ""
        phase = "open"
        search_.forceActiveFocus()
        if (lite) { openFx.complete(); return }
        openFx.restart()
    }
    function close() {
        if (phase !== "open") return
        phase = "closing"
        if (lite) { finish(); return }
        closeFx.restart()
    }
    function finish() { phase = "hidden"; launch = null; closed() }

    function go(d) {
        off = Math.min(maxOff, Math.max(0, off + d))
        sel = Math.min(names.length - 1, Math.max(0, sel + d))
    }
    function startLaunch(name, color, iconUrl, iconPath, x, y, run) {
        launch = { name: name, color: color, iconUrl: iconUrl || "", icon: iconPath || "", x: x, y: y }
        phase = "launching"
        run()
        if (lite) { finish(); return }
        launchFx.restart()
    }
    function openSelected() {
        if (!selected) return
        const p = posOf(sel - off)
        const id = selected.id
        startLaunch(selected.name, selected.color, selected.icon, "", p.x, p.y, () => lx.launchApp(id))
    }
    function runResult(r, i) {
        if (!r) {
            const t = query
            startLaunch(lx.tr("d_store"), "#2f9de0", "", Ic.I.bag, 720, 780, () => lx.searchStore(t))
        } else if (r.kind === "app") {
            const id = r.id
            startLaunch(r.title, r.color, r.iconUrl, "", 720, 260 + i * 62, () => lx.launchApp(id))
        } else {
            const w = r.what
            startLaunch(r.title, r.color, "", r.icon, 720, 260 + i * 62, () => lx.intent(w))
        }
    }

    // ---- background ---------------------------------------------------------------
    Shape {
        anchors.fill: parent
        ShapePath {
            strokeWidth: -1
            fillGradient: RadialGradient {
                centerX: lx.width / 2; centerY: lx.height
                focalX: centerX; focalY: centerY
                centerRadius: Math.max(lx.width, lx.height) * 0.75
                GradientStop { position: 0.0; color: "#7a3f7c" }
                GradientStop { position: 0.55; color: lx.theme ? Qt.tint(lx.deep, "#552e2158") : "#2e2158" }
                GradientStop { position: 1.0; color: lx.theme ? lx.deep : "#0e0a22" }
            }
            PathRectangle { x: 0; y: 0; width: lx.width; height: lx.height }
        }
    }
    MouseArea {                      // click on empty space closes
        anchors.fill: parent
        onClicked: lx.close()
        onWheel: (w) => { if (!lx.query) lx.go(w.angleDelta.y < 0 ? 1 : -1) }
    }
    HoverHandler {
        onPointChanged: {
            lx.px = (point.position.x / lx.width - 0.5) * 2
            lx.py = (point.position.y / lx.height - 0.5) * 2
        }
    }

    // night that the sunrise drives away
    Rectangle {
        id: night
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0; color: "#05041a" }
            GradientStop { position: 0.6; color: "#0e0a28" }
            GradientStop { position: 1; color: "#171035" }
        }
        Repeater {
            model: 24
            Rectangle {
                required property int index
                x: ((index * 7919) % 1000) / 1000 * night.width
                y: ((index * 3571) % 1000) / 1000 * night.height * 0.5
                width: 2; height: 2; radius: 1; color: "white"
                opacity: 0.4 + (index % 3) * 0.2
            }
        }
    }

    // ---- the stage: 1440×900 design space, scaled to the screen ------------------
    Item {
        id: stage
        width: 1440; height: 900
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        transformOrigin: Item.Bottom
        scale: Math.min(lx.width / 1440, lx.height / 900)

        // light rays from the sun, slowly turning
        Shape {
            id: burst
            x: 720; y: 900
            width: 1; height: 1
            opacity: 0
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeWidth: -1
                fillGradient: RadialGradient {
                    centerX: 0; centerY: 0; focalX: 0; focalY: 0
                    centerRadius: 820
                    GradientStop { position: 0.18; color: Qt.rgba(1, 0.82, 0.55, 0.22) }
                    GradientStop { position: 0.62; color: Qt.rgba(1, 0.82, 0.55, 0) }
                }
                PathSvg {
                    path: {
                        let d = ""
                        for (let i = 0; i < 24; i++) {
                            const a0 = i * 15 * Math.PI / 180, a1 = (i * 15 + 4) * Math.PI / 180, r = 850
                            d += "M0 0L" + (r * Math.cos(a0)).toFixed(1) + " " + (r * Math.sin(a0)).toFixed(1)
                               + "L" + (r * Math.cos(a1)).toFixed(1) + " " + (r * Math.sin(a1)).toFixed(1) + "Z"
                        }
                        return d
                    }
                }
            }
            RotationAnimation on rotation {
                running: lx.phase === "open" && !lx.lite
                from: 0; to: 360; duration: 90000; loops: Animation.Infinite
            }
        }

        // the sun (moves a little with the mouse)
        Item {
            id: sunWrap
            width: 1440; height: 900
            transform: Translate { x: lx.px * 8; y: lx.py * 6 }
            Behavior on x { NumberAnimation { duration: 500 } }

            Shape {
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    strokeColor: Qt.rgba(1, 0.78, 0.59, 0.16); strokeWidth: 1.5; fillColor: "transparent"
                    strokeStyle: ShapePath.DashLine; dashPattern: [2, 6]
                    PathAngleArc { centerX: 720; centerY: 900; radiusX: 480; radiusY: 480; startAngle: 180; sweepAngle: 180 }
                }
                ShapePath {
                    strokeColor: Qt.rgba(1, 0.78, 0.59, 0.07); strokeWidth: 1; fillColor: "transparent"
                    PathAngleArc { centerX: 720; centerY: 900; radiusX: 640; radiusY: 640; startAngle: 180; sweepAngle: 180 }
                }
            }

            Item {
                id: sun
                width: 1440; height: 900
                transform: Translate { id: sunY; y: 330 }
                Shape {
                    anchors.fill: parent
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath {          // halo
                        strokeWidth: -1
                        fillGradient: RadialGradient {
                            centerX: 720; centerY: 900; focalX: 720; focalY: 900; centerRadius: 420
                            GradientStop { position: 0.55; color: Qt.rgba(1, 0.6, 0.32, 0.4) }
                            GradientStop { position: 1.0; color: Qt.rgba(1, 0.6, 0.32, 0) }
                        }
                        PathAngleArc { centerX: 720; centerY: 900; radiusX: 420; radiusY: 420; startAngle: 180; sweepAngle: 180 }
                    }
                    ShapePath {          // disc
                        strokeWidth: -1
                        fillGradient: RadialGradient {
                            centerX: 720; centerY: 900; focalX: 720; focalY: 900; centerRadius: 290
                            GradientStop { position: 0.0; color: "#fff3dc" }
                            GradientStop { position: 0.45; color: "#ffd16b" }
                            GradientStop { position: 1.0; color: "#ff7a4c" }
                        }
                        PathAngleArc { centerX: 720; centerY: 900; radiusX: 290; radiusY: 290; startAngle: 180; sweepAngle: 180 }
                    }
                }
            }

            // sparks floating up out of the sun
            Repeater {
                model: lx.lite ? 0 : 14
                Rectangle {
                    required property int index
                    readonly property real r1: Math.abs(Math.sin(index * 12.9898 + 1.7) * 43758.5453) % 1
                    readonly property real r2: Math.abs(Math.sin(index * 78.233 + 4.1) * 12543.123) % 1
                    x: 720 + (r1 - 0.5) * 460
                    width: 2 + r2 * 3; height: width; radius: width / 2
                    color: "#fff2c8"
                    opacity: 0
                    visible: lx.phase === "open"
                    SequentialAnimation on y {
                        running: lx.phase === "open"
                        loops: Animation.Infinite
                        PauseAnimation { duration: 400 + r2 * 3000 }
                        NumberAnimation { from: 700 + r1 * 110; to: 440; duration: 3000 + r1 * 3000; easing.type: Easing.OutQuad }
                    }
                    SequentialAnimation on opacity {
                        running: lx.phase === "open"
                        loops: Animation.Infinite
                        PauseAnimation { duration: 400 + r2 * 3000 }
                        NumberAnimation { from: 0; to: 1; duration: 500 }
                        NumberAnimation { to: 0; duration: 2500 + r1 * 3000 }
                    }
                }
            }
        }

        // ray from the sun to the chosen app
        Rectangle {
            id: ray
            x: 720; y: 898
            width: 440; height: 4; radius: 2
            transformOrigin: Item.Left
            rotation: -lx.selAngle
            Behavior on rotation { enabled: !lx.lite; NumberAnimation { duration: 450; easing.type: Easing.OutBack } }
            opacity: lx.query || lx.phase !== "open" || !lx.selected ? 0 : chrome.opacity
            Behavior on opacity { NumberAnimation { duration: 300 } }
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: Qt.rgba(1, 0.9, 0.67, 0) }
                GradientStop { position: 0.66; color: Qt.rgba(1, 0.9, 0.67, 0) }
                GradientStop { position: 0.68; color: Qt.rgba(1, 0.93, 0.75, 0.95) }
                GradientStop { position: 1.0; color: Qt.rgba(1, 0.78, 0.47, 0) }
            }
        }

        // ---- top: greeting, jump back in, power, groups ------------------------------
        Item {
            id: chrome
            width: 1440; height: 900
            opacity: 0

            Column {
                x: 56; y: 48; spacing: 2
                Text {
                    text: lx.tr(Sun.greetingKey(lx.now.getHours())) + (lx.userName ? ", " + lx.userName : "")
                    color: "#fff5eb"; font.family: "Noto Sans Telugu"; font.pixelSize: 28; font.weight: Font.Bold
                }
                Text {
                    text: lx.loc.toString(lx.now, "dddd, d MMMM") + " · " + Qt.formatTime(lx.now, lx.h24 ? "HH:mm" : "h:mm")
                    color: Qt.rgba(1, 0.94, 0.89, 0.7); font.family: "Inter"; font.pixelSize: 14
                }
            }

            Column {
                x: 56; y: 150; width: 260; spacing: 8
                visible: lx.recent.length > 0
                Text { text: lx.tr("l_jump"); color: "#ffb347"; font.family: "Inter"; font.pixelSize: 12; font.weight: Font.DemiBold; font.letterSpacing: 1.5 }
                Repeater {
                    model: lx.recent.slice(0, 4)
                    Rectangle {
                        required property var modelData
                        width: 260; height: 46; radius: 12
                        color: recentMouse.containsMouse ? Qt.rgba(1, 0.96, 0.92, 0.13) : Qt.rgba(1, 0.96, 0.92, 0.06)
                        Row {
                            x: 10; anchors.verticalCenter: parent.verticalCenter; spacing: 10
                            Rectangle {
                                width: 30; height: 30; radius: 8
                                color: ({ pdf: "#ef8a7a", odt: "#8ab4f8", doc: "#8ab4f8", docx: "#8ab4f8", ods: "#7fd8a0", xlsx: "#7fd8a0",
                                          odp: "#ffb37a", pptx: "#ffb37a", png: "#c7a8ff", jpg: "#c7a8ff" })[modelData.ext] || "#d8cfe8"
                                Text { anchors.centerIn: parent; text: (modelData.ext || "").toUpperCase().slice(0, 4); color: "#1a1430"; font.pixelSize: 9; font.weight: Font.Bold; font.family: "Inter" }
                            }
                            Text {
                                width: 200; anchors.verticalCenter: parent.verticalCenter
                                text: modelData.name; elide: Text.ElideRight
                                color: "#fff5eb"; font.family: "Inter"; font.pixelSize: 13
                            }
                        }
                        MouseArea {
                            id: recentMouse
                            anchors.fill: parent; hoverEnabled: true
                            onClicked: { const u = modelData.url; lx.startLaunch(modelData.name, "#2f7fd0", "", Ic.I.doc, 180, 170, () => lx.openRecent(u)) }
                        }
                    }
                }
            }

            Row {
                x: 1440 - 48 - width; y: 48; spacing: 10
                Repeater {
                    model: [{ id: "lock", icon: Ic.I.lock, tip: lx.tr("lock") }, { id: "restart", icon: Ic.I.restart, tip: lx.tr("restart") }, { id: "off", icon: Ic.I.power, tip: lx.tr("shutdown") }]
                    Rectangle {
                        required property var modelData
                        readonly property bool armed: lx.confirmPower === modelData.id
                        width: armed ? 120 : 46; height: 46; radius: 23
                        Behavior on width { NumberAnimation { duration: 200 } }
                        color: armed ? "#ff6b61" : pMouse.containsMouse ? Qt.rgba(1, 0.96, 0.92, 0.16) : Qt.rgba(1, 0.96, 0.92, 0.06)
                        border.color: Qt.rgba(1, 0.86, 0.75, 0.22)
                        LineIcon { visible: !parent.armed; anchors.centerIn: parent; width: 19; height: 19; d: modelData.icon; color: "#fff5eb" }
                        Text { visible: parent.armed; anchors.centerIn: parent; text: modelData.tip + "?"; color: "#1a1430"; font.family: "Inter"; font.weight: Font.DemiBold; font.pixelSize: 14 }
                        MouseArea {
                            id: pMouse
                            anchors.fill: parent; hoverEnabled: true
                            onClicked: {
                                if (modelData.id === "lock" || parent.armed) { lx.power(modelData.id); lx.close() }
                                else lx.confirmPower = modelData.id
                            }
                        }
                    }
                }
            }

            // app groups
            Rectangle {
                id: groups
                anchors.horizontalCenter: parent.horizontalCenter
                y: 120
                width: groupRow.width + 12; height: 50; radius: 25
                color: Qt.rgba(1, 0.96, 0.92, 0.06)
                border.color: Qt.rgba(1, 0.86, 0.75, 0.14)
                Row {
                    id: groupRow
                    x: 6; anchors.verticalCenter: parent.verticalCenter; spacing: 6
                    Repeater {
                        model: lx.cats
                        Rectangle {
                            required property string modelData
                            readonly property bool on: modelData === lx.cat
                            width: catText.implicitWidth + 32; height: 38; radius: 19
                            color: on ? lx.accent : catMouse.containsMouse ? Qt.rgba(1, 0.96, 0.92, 0.1) : "transparent"
                            Behavior on color { ColorAnimation { duration: 250 } }
                            Text {
                                id: catText
                                anchors.centerIn: parent
                                text: lx.tr(lx.catKeys[modelData] || modelData)
                                color: parent.on ? "#1a1430" : Qt.rgba(1, 0.94, 0.89, 0.82)
                                font.family: "Inter"; font.pixelSize: 14; font.weight: Font.DemiBold
                            }
                            MouseArea {
                                id: catMouse
                                anchors.fill: parent; hoverEnabled: true
                                onClicked: { lx.cat = modelData; lx.off = 0; lx.offAnim = 0; lx.sel = Math.min(4, Math.max(0, lx.names.length - 1)); search_.text = "" }
                            }
                        }
                    }
                }
            }
        }

        // ---- the arc of apps ------------------------------------------------------------
        Item {
            id: arc
            width: 1440; height: 900
            transform: Translate { x: lx.px * -14; y: lx.py * -9 }
            opacity: lx.query || lx.cat === "All" ? 0 : 1
            visible: opacity > 0
            Behavior on opacity { NumberAnimation { duration: 300 } }

            Repeater {
                model: lx.names
                Item {
                    id: tileItem
                    required property var modelData
                    required property int index
                    readonly property real rel: index - lx.offAnim
                    readonly property bool inView: index - lx.off >= 0 && index - lx.off < lx.slots
                    readonly property point p: lx.posOf(rel)
                    readonly property bool on: index === lx.sel
                    property real fly: 0            // 0 = inside the sun, 1 = on the arc
                    x: 720 + (p.x - 720) * fly - 55
                    y: 840 + (p.y - 840) * fly - 50
                    scale: 0.15 + 0.85 * fly
                    width: 110; height: 120
                    opacity: inView ? Math.min(1, fly * 1.4) : 0
                    Behavior on opacity { NumberAnimation { duration: 300 } }
                    visible: opacity > 0.01

                    readonly property color base: modelData.color || "#6b5bd6"
                    Rectangle {
                        id: tile
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: 72; height: 72; radius: 24
                        color: Qt.tint(Qt.rgba(0.16, 0.12, 0.3, 0.92), Qt.rgba(tileItem.base.r, tileItem.base.g, tileItem.base.b, 0.6))
                        border.width: tileItem.on ? 3 : 1
                        border.color: tileItem.on ? "#ffd16b" : Qt.rgba(1, 1, 1, 0.18)
                        y: tileMouse.containsMouse ? -6 : 0
                        scale: tileMouse.containsMouse ? 1.12 : 1
                        Behavior on y { NumberAnimation { duration: 250; easing.type: Easing.OutBack } }
                        Behavior on scale { NumberAnimation { duration: 250; easing.type: Easing.OutBack } }
                        Image {
                            anchors.centerIn: parent
                            width: 46; height: 46
                            sourceSize: Qt.size(92, 92)
                            source: tileItem.modelData.icon
                            visible: status === Image.Ready
                            asynchronous: true
                            smooth: true
                        }
                        Text {
                            anchors.centerIn: parent
                            visible: !tileItem.modelData.icon
                            text: tileItem.modelData.name.slice(0, 1)
                            color: "white"; font.family: "Inter"; font.pixelSize: 30; font.weight: Font.Bold
                        }
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 80; width: 110
                        horizontalAlignment: Text.AlignHCenter
                        text: tileItem.modelData.name
                        elide: Text.ElideRight
                        color: "#fff5eb"; font.family: "Inter"; font.pixelSize: 13; font.weight: Font.Medium
                    }
                    MouseArea {
                        id: tileMouse
                        anchors.fill: parent
                        enabled: tileItem.inView
                        hoverEnabled: true
                        onEntered: lx.sel = tileItem.index
                        onClicked: { lx.sel = tileItem.index; lx.openSelected() }
                    }

                    // fly out of the sun on open, back in on close
                    Connections {
                        target: lx
                        function onPhaseChanged() {
                            if (lx.phase === "open") {
                                tileItem.fly = 0
                                if (lx.lite) { tileItem.fly = 1; return }
                                flyOut.delay = 320 + Math.max(0, tileItem.index - lx.off) * 28
                                flyOut.restart()
                            } else if (lx.phase === "closing" && !lx.lite) {
                                flyBack.delay = (lx.slots - Math.max(0, tileItem.index - lx.off)) * 18
                                flyBack.restart()
                            }
                        }
                    }
                    SequentialAnimation {
                        id: flyOut
                        property int delay: 0
                        PauseAnimation { duration: flyOut.delay }
                        NumberAnimation { target: tileItem; property: "fly"; to: 1; duration: 520; easing.type: Easing.OutBack; easing.overshoot: 1.1 }
                    }
                    SequentialAnimation {
                        id: flyBack
                        property int delay: 0
                        PauseAnimation { duration: flyBack.delay }
                        NumberAnimation { target: tileItem; property: "fly"; to: 0; duration: 300; easing.type: Easing.InQuad }
                    }
                    Component.onCompleted: fly = lx.phase === "open" ? 1 : 0
                }
            }

            // ‹ › page buttons
            Repeater {
                model: [{ dx: 196, d: -1, t: "‹" }, { dx: 1192, d: 1, t: "›" }]
                Rectangle {
                    required property var modelData
                    readonly property bool can: modelData.d < 0 ? lx.off > 0 : lx.off < lx.maxOff
                    x: modelData.dx; y: 796
                    width: 52; height: 52; radius: 26
                    opacity: can ? chrome.opacity : 0.25 * chrome.opacity
                    color: Qt.rgba(1, 0.54, 0.3, 0.18)
                    border.color: Qt.rgba(1, 0.78, 0.59, 0.7)
                    Text { anchors.centerIn: parent; anchors.verticalCenterOffset: -2; text: modelData.t; color: "#fff5eb"; font.pixelSize: 26; font.family: "Inter" }
                    MouseArea { anchors.fill: parent; enabled: parent.can; onClicked: lx.go(modelData.d) }
                }
            }
        }

        // ---- "All": every app on this computer, in a grid that scrolls ---------------------
        GridView {
            id: allGrid
            x: 150; y: 236; width: 1140; height: 520
            visible: opacity > 0.01
            opacity: lx.cat === "All" && !lx.query ? chrome.opacity : 0
            Behavior on opacity { NumberAnimation { duration: 250 } }
            clip: true
            cellWidth: 1140 / 8; cellHeight: 128
            model: lx.cat === "All" ? lx.names : []
            boundsBehavior: Flickable.StopAtBounds
            delegate: Item {
                required property var modelData
                required property int index
                width: allGrid.cellWidth; height: allGrid.cellHeight
                readonly property bool on: index === lx.sel
                Rectangle {
                    id: gTile
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 8; width: 68; height: 68; radius: 22
                    readonly property color base: modelData.color || "#6b5bd6"
                    color: Qt.tint(Qt.rgba(0.16, 0.12, 0.3, 0.92), Qt.rgba(base.r, base.g, base.b, 0.6))
                    border.color: parent.on || gMouse.containsMouse ? lx.accent : Qt.rgba(1, 1, 1, 0.12)
                    border.width: parent.on ? 2 : 1
                    scale: gMouse.containsMouse ? 1.08 : 1
                    Behavior on scale { NumberAnimation { duration: 120 } }
                    Image { anchors.centerIn: parent; width: 42; height: 42; sourceSize: Qt.size(84, 84); source: modelData.icon || ""; asynchronous: true }
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 84; width: parent.width - 12
                    text: modelData.name; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
                    color: "#fff5eb"; font.pixelSize: 14; font.family: "Inter"
                }
                MouseArea {
                    id: gMouse
                    anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        const pt = mapToItem(stage, width / 2, 42)
                        const id = modelData.id
                        lx.startLaunch(modelData.name, modelData.color, modelData.icon, "", pt.x, pt.y, () => lx.launchApp(id))
                    }
                }
            }
        }

        // ---- search results ---------------------------------------------------------------
        Column {
            x: 720 - 290; y: 200; width: 580; spacing: 8
            visible: lx.query.trim() !== ""
            Text { text: lx.results.length ? lx.tr("l_cando") : ""; color: "#ffb347"; font.family: "Inter"; font.pixelSize: 12; font.weight: Font.DemiBold; font.letterSpacing: 1.5 }
            Repeater {
                model: lx.results
                Rectangle {
                    required property var modelData
                    required property int index
                    width: 580; height: 60; radius: 14
                    color: index === 0 ? Qt.rgba(1, 0.54, 0.3, 0.22) : resMouse.containsMouse ? Qt.rgba(1, 0.96, 0.92, 0.12) : Qt.rgba(1, 0.96, 0.92, 0.06)
                    border.color: index === 0 ? Qt.rgba(1, 0.54, 0.3, 0.7) : "transparent"
                    Row {
                        x: 14; anchors.verticalCenter: parent.verticalCenter; spacing: 14
                        Rectangle {
                            width: 40; height: 40; radius: 12
                            color: modelData.kind === "app" ? Qt.rgba(1, 1, 1, 0.08) : modelData.color
                            LineIcon { visible: modelData.kind !== "app"; anchors.centerIn: parent; width: 20; height: 20; d: modelData.icon || ""; color: "white" }
                            Image { visible: modelData.kind === "app"; anchors.centerIn: parent; width: 30; height: 30; sourceSize: Qt.size(60, 60); source: modelData.iconUrl || "" }
                        }
                        Column {
                            anchors.verticalCenter: parent.verticalCenter
                            Text { text: modelData.title; color: "#fff5eb"; font.family: "Inter"; font.pixelSize: 15; font.weight: Font.DemiBold }
                            Text { text: modelData.sub; color: Qt.rgba(1, 0.94, 0.89, 0.65); font.family: "Inter"; font.pixelSize: 12 }
                        }
                    }
                    Rectangle {
                        visible: index === 0
                        anchors.right: parent.right; anchors.rightMargin: 14; anchors.verticalCenter: parent.verticalCenter
                        width: enterT.implicitWidth + 14; height: 22; radius: 6
                        color: "transparent"; border.color: Qt.rgba(1, 0.94, 0.89, 0.3)
                        Text { id: enterT; anchors.centerIn: parent; text: "Enter"; color: Qt.rgba(1, 0.94, 0.89, 0.75); font.family: "Inter"; font.pixelSize: 12 }
                    }
                    MouseArea { id: resMouse; anchors.fill: parent; hoverEnabled: true; onClicked: lx.runResult(modelData, index) }
                }
            }
            Rectangle {
                visible: lx.results.length === 0
                width: 580; height: 56; radius: 14
                color: Qt.rgba(1, 0.96, 0.92, 0.07)
                Text {
                    anchors.fill: parent; anchors.margins: 16; verticalAlignment: Text.AlignVCenter
                    text: lx.tr("l_none")
                    color: Qt.rgba(1, 0.94, 0.89, 0.8); font.family: "Inter"; font.pixelSize: 15
                }
            }
        }

        // ---- inside the sun: the chosen app's quick actions, and search -------------------
        Item {
            id: lower
            width: 1440; height: 900
            opacity: 0

            Column {
                x: 500; y: 668; width: 440; spacing: 10
                visible: !lx.query && lx.selected
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: lx.selected ? lx.selected.name : ""
                    color: "#2a141e"; font.family: "Inter"; font.pixelSize: 15; font.weight: Font.Bold
                }
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 6
                    Repeater {
                        model: lx.selected ? [lx.tr("l_open")].concat((lx.selected.actions || []).slice(0, 3)) : []
                        Rectangle {
                            required property string modelData
                            required property int index
                            width: actT.implicitWidth + 28; height: 34; radius: 17
                            color: actMouse.containsMouse ? Qt.rgba(1, 0.98, 0.94, 0.85) : Qt.rgba(1, 0.98, 0.94, 0.6)
                            border.color: Qt.rgba(0.31, 0.12, 0.08, 0.25)
                            Text { id: actT; anchors.centerIn: parent; text: modelData; color: "#2a141e"; font.family: "Inter"; font.pixelSize: 13; font.weight: Font.DemiBold }
                            MouseArea {
                                id: actMouse
                                anchors.fill: parent; hoverEnabled: true
                                onClicked: {
                                    if (index === 0) { lx.openSelected(); return }
                                    const id = lx.selected.id, k = index - 1, p = lx.posOf(lx.sel - lx.off)
                                    lx.startLaunch(lx.selected.name + ": " + modelData, lx.selected.color, lx.selected.icon, "", p.x, p.y, () => lx.launchAction(id, k))
                                }
                            }
                        }
                    }
                }
            }

            Rectangle {
                id: searchBox
                anchors.horizontalCenter: parent.horizontalCenter
                y: 900 - 62 - 54
                width: 360; height: 54; radius: 27
                color: Qt.rgba(1, 0.99, 0.96, 0.75)
                border.color: Qt.rgba(1, 1, 1, 0.7)
                LineIcon { x: 18; anchors.verticalCenter: parent.verticalCenter; width: 20; height: 20; d: Ic.I.search; color: "#2a141e"; stroke: 2.2 }
                TextInput {
                    id: search_
                    x: 48; width: parent.width - 66
                    anchors.verticalCenter: parent.verticalCenter
                    color: "#2a141e"; font.family: "Inter"; font.pixelSize: 16; font.weight: Font.DemiBold
                    selectionColor: lx.accent
                    clip: true
                    onTextChanged: lx.query = text
                    Text {
                        visible: !search_.text
                        text: lx.tr("l_search")
                        color: Qt.rgba(0.16, 0.08, 0.12, 0.6)
                        font: search_.font
                    }
                    Keys.onPressed: (e) => {
                        if (e.key === Qt.Key_Escape) { e.accepted = true; lx.close() }
                        else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) {
                            e.accepted = true
                            if (lx.query.trim()) lx.runResult(lx.results[0], 0); else lx.openSelected()
                        } else if (!lx.query && e.key === Qt.Key_Right) {
                            e.accepted = true
                            if (lx.sel + 1 > lx.off + lx.slots - 1) lx.go(1); else lx.sel = Math.min(lx.names.length - 1, lx.sel + 1)
                        } else if (!lx.query && e.key === Qt.Key_Left) {
                            e.accepted = true
                            if (lx.sel - 1 < lx.off) lx.go(-1); else lx.sel = Math.max(0, lx.sel - 1)
                        } else if (!lx.query && lx.cat === "All" && (e.key === Qt.Key_Up || e.key === Qt.Key_Down)) {
                            e.accepted = true
                            lx.sel = Math.max(0, Math.min(lx.names.length - 1, lx.sel + (e.key === Qt.Key_Down ? 8 : -8)))
                            allGrid.positionViewAtIndex(lx.sel, GridView.Contain)
                        } else if (!lx.query && e.key === Qt.Key_Tab) {
                            e.accepted = true
                            const i = (lx.cats.indexOf(lx.cat) + 1) % lx.cats.length
                            lx.cat = lx.cats[i]; lx.off = 0; lx.offAnim = 0; lx.sel = Math.min(4, Math.max(0, lx.names.length - 1))
                        }
                    }
                }
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 900 - 26 - 14
                text: lx.tr("l_hint")
                color: Qt.rgba(0.24, 0.08, 0.08, 0.8); font.family: "Inter"; font.pixelSize: 12; font.weight: Font.DemiBold
            }
        }
    }

    // ---- opening an app: its colour fills the screen from the tile ----------------------
    Item {
        id: launchLayer
        anchors.fill: parent
        visible: lx.launch !== null
        Rectangle {
            id: fill
            readonly property point c: lx.launch ? stage.mapToItem(launchLayer, lx.launch.x, lx.launch.y) : Qt.point(0, 0)
            property real r: 0
            x: c.x - r; y: c.y - r
            width: 2 * r; height: 2 * r; radius: r
            color: lx.launch ? lx.launch.color : "transparent"
        }
        Column {
            id: launchBig
            anchors.centerIn: parent
            spacing: 14
            opacity: 0
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 120; height: 120; radius: 38
                color: Qt.rgba(1, 1, 1, 0.18)
                Image { anchors.centerIn: parent; width: 72; height: 72; sourceSize: Qt.size(144, 144); source: lx.launch ? lx.launch.iconUrl : ""; visible: source != "" }
                LineIcon { anchors.centerIn: parent; width: 62; height: 62; stroke: 1.6; d: lx.launch ? lx.launch.icon : ""; visible: lx.launch && !lx.launch.iconUrl; color: "white" }
            }
            Text { anchors.horizontalCenter: parent.horizontalCenter; text: lx.launch ? lx.tr("l_opening") + " " + lx.launch.name + "…" : ""; color: "white"; font.family: "Inter"; font.pixelSize: 30; font.weight: Font.Bold }
        }
    }

    // ---- animations ---------------------------------------------------------------------
    ParallelAnimation {
        id: openFx
        NumberAnimation { target: night; property: "opacity"; from: 1; to: 0; duration: 700; easing.type: Easing.InOutQuad }
        NumberAnimation { target: sunY; property: "y"; from: 330; to: 0; duration: 650; easing.type: Easing.OutCubic }
        SequentialAnimation {
            PauseAnimation { duration: 250 }
            ParallelAnimation {
                NumberAnimation { target: burst; property: "opacity"; from: 0; to: 1; duration: 600 }
                NumberAnimation { target: burst; property: "scale"; from: 0.3; to: 1; duration: 700; easing.type: Easing.OutBack }
            }
        }
        SequentialAnimation {
            PauseAnimation { duration: 450 }
            NumberAnimation { target: chrome; property: "opacity"; from: 0; to: 1; duration: 350 }
        }
        SequentialAnimation {
            PauseAnimation { duration: 520 }
            NumberAnimation { target: lower; property: "opacity"; from: 0; to: 1; duration: 350 }
        }
        onStopped: if (lx.phase === "open") { night.opacity = 0; sunY.y = 0; burst.opacity = 1; burst.scale = 1; chrome.opacity = 1; lower.opacity = 1 }
    }
    ParallelAnimation {
        id: closeFx
        NumberAnimation { target: chrome; property: "opacity"; to: 0; duration: 200 }
        NumberAnimation { target: lower; property: "opacity"; to: 0; duration: 200 }
        NumberAnimation { target: burst; property: "opacity"; to: 0; duration: 300 }
        SequentialAnimation {
            PauseAnimation { duration: 100 }
            NumberAnimation { target: sunY; property: "y"; to: 360; duration: 450; easing.type: Easing.InCubic }
        }
        SequentialAnimation {
            PauseAnimation { duration: 150 }
            NumberAnimation { target: night; property: "opacity"; to: 1; duration: 400 }
        }
        onStopped: lx.finish()
    }
    SequentialAnimation {
        id: launchFx
        ParallelAnimation {
            NumberAnimation { target: fill; property: "r"; from: 0; to: Math.hypot(lx.width, lx.height); duration: 450; easing.type: Easing.InOutQuad }
            SequentialAnimation {
                PauseAnimation { duration: 150 }
                NumberAnimation { target: launchBig; property: "opacity"; from: 0; to: 1; duration: 200 }
            }
        }
        PauseAnimation { duration: 250 }
        ParallelAnimation {
            NumberAnimation { target: launchLayer; property: "opacity"; from: 1; to: 0; duration: 250 }
        }
        onStopped: { launchLayer.opacity = 1; fill.r = 0; launchBig.opacity = 0; lx.finish() }
    }

    // when lite: everything at its end state
    Component.onCompleted: if (lite) { night.opacity = 0; sunY.y = 0; burst.opacity = 1; chrome.opacity = 1; lower.opacity = 1 }
}
