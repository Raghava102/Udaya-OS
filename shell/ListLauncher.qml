// Udaya list launcher (Super+Space), Omarchy/Walker-style: a search box over a
// list. Type to filter, ↑/↓ to move, Enter to open, Esc to close. Same inputs
// and signals as the Sunrise launcher, so the shell can use either.
import QtQuick
import "icons.js" as Ic

Item {
    id: ll
    focus: true
    property var apps: []
    property var favourites: []
    property var recent: []
    property string userName: ""
    property var theme: null
    property bool lite: false
    property date now: new Date()
    property bool h24: false

    signal launchApp(string id)
    signal launchAction(string id, int index)
    signal openRecent(string url)
    signal searchStore(string text)
    signal intent(string what)
    signal power(string what)
    signal closed()

    property string phase: "hidden"
    property string query: ""
    property int sel: 0

    readonly property color bg: theme ? theme.bg : "#16121f"
    readonly property color surface: theme ? theme.surface : "#241c35"
    readonly property color fg: theme ? theme.text : "#fff5eb"
    readonly property color muted_: theme ? theme.muted : "#8a8099"
    readonly property color accent: theme ? theme.accent : "#ff8a4c"

    readonly property var intents: [
        { words: ["theme", "look", "colour", "color"], title: "Next theme", sub: "Super + Ctrl + Shift + Space", icon: Ic.I.palette, what: "theme-next" },
        { words: ["wallpaper", "background"], title: "Next wallpaper", sub: "Super + Ctrl + Space", icon: Ic.I.palette, what: "wallpaper-next" },
        { words: ["wifi", "wi-fi", "internet", "network", "నెట్"], title: "Wi-Fi and network", sub: "Connect or change networks", icon: Ic.I.wifi, what: "wifi" },
        { words: ["bluetooth", "earphones", "headphones"], title: "Bluetooth", sub: "Pair a device", icon: Ic.I.bluetooth, what: "bluetooth" },
        { words: ["screenshot", "ఫోటో"], title: "Take a screenshot", sub: "Or press Print Screen", icon: Ic.I.camera, what: "screenshot" },
        { words: ["keys", "shortcuts", "keybindings", "help"], title: "Keyboard shortcuts", sub: "Super + K", icon: Ic.I.gear, what: "keys" },
        { words: ["lock"], title: "Lock", sub: "Super + Escape", icon: Ic.I.lock, what: "lock" },
        { words: ["restart", "reboot"], title: "Restart", sub: "", icon: Ic.I.restart, what: "power:restart" },
        { words: ["shutdown", "shut down", "power off", "off"], title: "Shut down", sub: "", icon: Ic.I.power, what: "power:off" },
        { words: ["update", "upgrade"], title: "Check for updates", sub: "Discover", icon: Ic.I.update, what: "updates" },
        { words: ["movie", "film", "సినిమా"], title: "Movie mode", sub: "Bright screen, louder sound, no pop-ups", icon: Ic.I.film, what: "mode:movie" },
        { words: ["focus", "study", "చదువు"], title: "Study mode", sub: "No pop-ups, warm screen", icon: Ic.I.book, what: "mode:study" }
    ]

    readonly property var results: {
        const q = query.trim().toLowerCase()
        const out = []
        if (!q) {
            const favs = []
            for (const id of favourites) { const a = apps.find(x => x.id === id); if (a) favs.push(a) }
            const rest = apps.filter(a => favs.indexOf(a) < 0).sort((a, b) => a.name.localeCompare(b.name))
            for (const a of favs.concat(rest)) out.push({ kind: "app", title: a.name, sub: a.generic, iconUrl: a.icon, id: a.id })
            return out
        }
        for (const it of intents)
            if (it.words.some(w => q.indexOf(w) >= 0 || (q.length >= 3 && w.indexOf(q) === 0)))
                out.push({ kind: "intent", title: it.title, sub: it.sub, icon: it.icon, what: it.what })
        const scored = []
        for (const a of apps) {
            const n = a.name.toLowerCase(), g = (a.generic || "").toLowerCase(), k = (a.keywords || "").toLowerCase()
            const s = n.indexOf(q) === 0 ? 3 : n.indexOf(q) > 0 ? 2 : (g.indexOf(q) >= 0 || k.indexOf(q) >= 0) ? 1 : 0
            if (s) scored.push({ s: s, a: a })
        }
        scored.sort((x, y) => y.s - x.s || x.a.name.localeCompare(y.a.name))
        for (const x of scored) out.push({ kind: "app", title: x.a.name, sub: x.a.generic, iconUrl: x.a.icon, id: x.a.id })
        out.push({ kind: "store", title: "Search Discover for “" + query.trim() + "”", sub: "Find new apps", icon: Ic.I.bag })
        return out
    }
    onResultsChanged: sel = 0

    function open() {
        query = ""; field.text = ""; sel = 0
        phase = "open"
        field.forceActiveFocus()
        if (lite) { box.opacity = 1; box.scale = 1; return }
        openFx.restart()
    }
    function close() {
        if (phase !== "open") return
        phase = "closing"
        if (lite) { phase = "hidden"; closed(); return }
        closeFx.restart()
    }
    function run(r) {
        if (!r) return
        if (r.kind === "app") launchApp(r.id)
        else if (r.kind === "store") searchStore(query.trim())
        else if (r.what.indexOf("power:") === 0) power(r.what.slice(6))
        else intent(r.what)
        close()
    }

    MouseArea { anchors.fill: parent; onClicked: ll.close() }
    Rectangle { anchors.fill: parent; color: "black"; opacity: box.opacity * 0.25 }

    Rectangle {
        id: box
        width: 620
        height: 74 + Math.min(8, list.count) * 52 + 12
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height * 0.18
        radius: 12
        color: ll.bg
        border.color: ll.accent
        border.width: 2
        opacity: 0
        scale: 0.96
        MouseArea { anchors.fill: parent }

        Rectangle {
            x: 12; y: 12; width: parent.width - 24; height: 50; radius: 8
            color: ll.surface
            LineIcon { x: 14; anchors.verticalCenter: parent.verticalCenter; width: 18; height: 18; d: Ic.I.search; color: ll.muted_ }
            TextInput {
                id: field
                x: 44; width: parent.width - 58
                anchors.verticalCenter: parent.verticalCenter
                color: ll.fg; selectionColor: ll.accent
                font.family: "JetBrains Mono"; font.pixelSize: 16
                onTextChanged: ll.query = text
                Text { visible: !field.text; text: "Search apps, or say what you want…"; color: ll.muted_; font: field.font }
                Keys.onPressed: (e) => {
                    if (e.key === Qt.Key_Escape) { e.accepted = true; ll.close() }
                    else if (e.key === Qt.Key_Down || (e.key === Qt.Key_N && e.modifiers & Qt.ControlModifier)) { e.accepted = true; ll.sel = Math.min(list.count - 1, ll.sel + 1) }
                    else if (e.key === Qt.Key_Up || (e.key === Qt.Key_P && e.modifiers & Qt.ControlModifier)) { e.accepted = true; ll.sel = Math.max(0, ll.sel - 1) }
                    else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) { e.accepted = true; ll.run(ll.results[ll.sel]) }
                }
            }
        }

        ListView {
            id: list
            x: 12; y: 74
            width: parent.width - 24
            height: Math.min(8, count) * 52
            clip: true
            model: ll.results
            currentIndex: ll.sel
            highlightMoveDuration: 120
            boundsBehavior: Flickable.StopAtBounds
            delegate: Rectangle {
                required property var modelData
                required property int index
                width: list.width; height: 52; radius: 8
                color: index === ll.sel ? Qt.rgba(Qt.color(ll.accent).r, Qt.color(ll.accent).g, Qt.color(ll.accent).b, 0.22) : rowMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.05) : "transparent"
                Row {
                    x: 12; anchors.verticalCenter: parent.verticalCenter; spacing: 12
                    Item {
                        width: 30; height: 30; anchors.verticalCenter: parent.verticalCenter
                        Image { anchors.fill: parent; sourceSize: Qt.size(60, 60); source: modelData.iconUrl || ""; visible: modelData.kind === "app" && status === Image.Ready }
                        LineIcon { anchors.centerIn: parent; width: 20; height: 20; d: modelData.icon || ""; color: ll.accent; visible: modelData.kind !== "app" }
                        Text {
                            anchors.centerIn: parent
                            visible: modelData.kind === "app" && !modelData.iconUrl
                            text: modelData.title.slice(0, 1); color: ll.accent; font.pixelSize: 18; font.weight: Font.Bold
                        }
                    }
                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        Text { text: modelData.title; color: ll.fg; font.family: "JetBrains Mono"; font.pixelSize: 14 }
                        Text { visible: !!modelData.sub; text: modelData.sub || ""; color: ll.muted_; font.family: "JetBrains Mono"; font.pixelSize: 11 }
                    }
                }
                MouseArea {
                    id: rowMouse
                    anchors.fill: parent; hoverEnabled: true
                    onEntered: ll.sel = index
                    onClicked: ll.run(modelData)
                }
            }
        }
    }

    ParallelAnimation {
        id: openFx
        NumberAnimation { target: box; property: "opacity"; from: 0; to: 1; duration: 120 }
        NumberAnimation { target: box; property: "scale"; from: 0.96; to: 1; duration: 160; easing.type: Easing.OutCubic }
    }
    ParallelAnimation {
        id: closeFx
        NumberAnimation { target: box; property: "opacity"; to: 0; duration: 100 }
        NumberAnimation { target: box; property: "scale"; to: 0.97; duration: 100 }
        onStopped: { ll.phase = "hidden"; ll.closed() }
    }
}
