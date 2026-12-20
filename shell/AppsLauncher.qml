// The app launcher, like macOS Tahoe's Apps: the whole screen over the blurred desktop,
// a search field on top, category pills under it, big icons in pages (swipe, scroll or
// use the arrows), dots for the pages. Typing searches the apps (and does sums).
// Right-click an app to keep it in the dock. Esc or a click on empty space closes it.
// Same properties and signals as the older Launcher.qml, so the shell can use either.
import QtQuick
import "icons.js" as Ic

Item {
    id: lx
    property var apps: []
    property var favourites: []
    property var usage: ({})
    property var recent: []
    property string userName: ""
    property var theme: null
    property bool lite: false
    property date now: new Date()
    property bool h24: false
    property var tr: function (k) { return k }
    property var loc: Qt.locale()
    property var pinned: []
    signal togglePin(string id)
    signal launchApp(string id)
    signal launchAction(string id, int index)
    signal openRecent(string url)
    signal searchStore(string text)
    signal intent(string what)
    signal power(string what)
    signal closed()

    property string phase: "hidden"
    property string cat: "All"
    property int sel: 0
    property string query: ""
    property int page: 0
    property bool keyNav: false              // moved with the keys: show which one is chosen

    readonly property color accent: theme ? theme.accent : "#ff8a4c"

    // ---- categories (an app shows in each that fits; "All" has every app) -------------
    readonly property var cats: [
        { id: "All", key: "lg_all", has: [] },
        { id: "work", key: "lc_work", has: ["Office", "TextEditor", "WordProcessor", "Spreadsheet", "Presentation", "Calendar", "ContactManagement", "Finance", "ProjectManagement"] },
        { id: "create", key: "lg_create", has: ["Graphics", "2DGraphics", "3DGraphics", "RasterGraphics", "VectorGraphics", "Photography", "AudioVideoEditing", "Publishing"] },
        { id: "play", key: "lc_play", has: ["AudioVideo", "Audio", "Video", "Player", "Music", "Game", "TV"] },
        { id: "net", key: "lc_net", has: ["Network", "WebBrowser", "Email", "Chat", "InstantMessaging", "FileTransfer", "P2P"] },
        { id: "learn", key: "lg_study", has: ["Education", "Science", "Math", "Dictionary", "Literature", "Viewer"] },
        { id: "dev", key: "lc_dev", has: ["Development", "IDE", "Debugger", "TerminalEmulator"] },
        { id: "tools", key: "lc_tools", has: ["Utility", "System", "Settings", "FileManager", "Archiving", "Monitor", "PackageManager", "Security", "Accessibility"] }
    ]
    // little helpers people never open by hand stay out of the grid (search still finds them)
    readonly property var helperRe: /^(org\.fcitx|fcitx|im-config|nm-connection-editor|blueman-manager|blueman-adapters|kbd-layout-viewer|org\.freedesktop\.IBus|ibus-setup|display-im6|debian-|xdg-|qv4l2|qvidcap|(vim|htop|nvtop)$)/i
    readonly property var usable: apps.filter(a => !helperRe.test(a.id))
    function inCat(a, c) { return c.id === "All" || (a.cats || []).some(x => c.has.indexOf(x) >= 0) }
    readonly property var shownCats: cats.filter(c => c.id === "All" || usable.some(a => inCat(a, c)))

    function calc(q) {
        const e = q.replace(/×/g, "*").replace(/÷/g, "/").replace(/,/g, "")
        if (!/^[\d\s+\-*/().%]+$/.test(e) || !/\d/.test(e) || !/[+\-*/%]/.test(e)) return null
        try { const v = Function("return (" + e + ")")(); return isFinite(v) ? Math.round(v * 1e8) / 1e8 : null } catch (err) { return null }
    }
    function score(a) {
        const u = usage[a.id], band = Math.floor(now.getHours() / 6)
        return u ? u.n + 3 * (u.h ? u.h[band] : 0) : 0
    }
    readonly property real answer: query.trim() ? (calc(query.trim()) === null ? NaN : calc(query.trim())) : NaN
    // what the grid shows: apps (category, or search results)
    readonly property var items: {
        const q = query.trim().toLowerCase()
        if (q) {
            const scored = []
            for (const a of apps) {
                const n = a.name.toLowerCase(), g = (a.generic || "").toLowerCase(), k = (a.keywords || "").toLowerCase()
                const s = n.indexOf(q) === 0 ? 4 : n.indexOf(q) > 0 ? 3 : (g.indexOf(q) >= 0 || k.indexOf(q) >= 0) ? 2 : 0
                if (s) scored.push({ s: s + score(a) / 100, a: a })
            }
            scored.sort((x, y) => y.s - x.s || x.a.name.localeCompare(y.a.name))
            return scored.map(x => x.a)
        }
        const c = cats.find(x => x.id === cat) || cats[0]
        return usable.filter(a => inCat(a, c)).sort((x, y) => x.name.localeCompare(y.name))
    }

    // ---- the grid's size: as many big icons as fit, in pages --------------------------
    readonly property int cols: Math.max(4, Math.min(7, Math.floor((width - 160) / 150)))
    readonly property int rows: Math.max(2, Math.min(5, Math.floor((height - 300) / 148)))
    readonly property int perPage: cols * rows
    readonly property int pages: Math.max(1, Math.ceil(items.length / perPage))
    readonly property real cellW: Math.min(170, (width - 160) / cols)
    readonly property real cellH: 148
    onItemsChanged: { sel = 0; page = 0; pager.positionViewAtBeginning() }
    function goPage(p) {
        page = Math.max(0, Math.min(pages - 1, p))
        pager.currentIndex = page
    }
    function move(d) {
        if (!items.length) return
        keyNav = true
        sel = Math.max(0, Math.min(items.length - 1, sel + d))
        if (Math.floor(sel / perPage) !== page) goPage(Math.floor(sel / perPage))
    }

    // ---- open and close ------------------------------------------------------------------
    function open() {
        query = ""; search_.text = ""; cat = "All"; sel = 0; page = 0; menu.app = null
        pager.positionViewAtBeginning()
        phase = "open"
        search_.forceActiveFocus()
        if (lite) { backdrop.opacity = 1; content.opacity = 1; content.scale = 1; return }
        openFx.restart()
    }
    function close() {
        if (phase !== "open") return
        phase = "closing"
        if (lite) { finish(); return }
        closeFx.restart()
    }
    function finish() { phase = "hidden"; backdrop.opacity = 0; content.opacity = 0; closed() }
    function setQuery(t) { search_.text = t }
    function run(a) {
        if (!a) return
        launchApp(a.id)
        close()
    }

    ParallelAnimation {
        id: openFx
        NumberAnimation { target: backdrop; property: "opacity"; from: 0; to: 1; duration: 220; easing.type: Easing.OutCubic }
        NumberAnimation { target: content; property: "opacity"; from: 0; to: 1; duration: 260; easing.type: Easing.OutCubic }
        NumberAnimation { target: content; property: "scale"; from: 1.07; to: 1; duration: 320; easing.type: Easing.OutCubic }
    }
    SequentialAnimation {
        id: closeFx
        ParallelAnimation {
            NumberAnimation { target: backdrop; property: "opacity"; to: 0; duration: 180; easing.type: Easing.InCubic }
            NumberAnimation { target: content; property: "opacity"; to: 0; duration: 160; easing.type: Easing.InCubic }
            NumberAnimation { target: content; property: "scale"; to: 1.05; duration: 180; easing.type: Easing.InCubic }
        }
        ScriptAction { script: lx.finish() }
    }

    // the desktop behind: Hyprland blurs this layer; a soft tint on top
    Rectangle {
        id: backdrop
        anchors.fill: parent
        opacity: 0
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.rgba(0.04, 0.04, 0.09, 0.42) }
            GradientStop { position: 1; color: Qt.rgba(0.02, 0.02, 0.05, 0.55) }
        }
        MouseArea { anchors.fill: parent; onClicked: menu.app ? menu.app = null : lx.close()
                    onWheel: (w) => lx.goPage(lx.page + (w.angleDelta.y < 0 || w.angleDelta.x < 0 ? 1 : -1)) }
    }

    Item {
        id: content
        anchors.fill: parent
        opacity: 0

        // ---- search ----
        Rectangle {
            id: searchPill
            anchors.horizontalCenter: parent.horizontalCenter
            y: Math.round(lx.height * 0.06)
            width: Math.min(460, lx.width - 80); height: 44; radius: 22
            color: Qt.rgba(1, 1, 1, search_.activeFocus ? 0.2 : 0.14)
            border.color: Qt.rgba(1, 1, 1, 0.26)
            Rectangle { x: 22; y: 1; width: parent.width - 44; height: 1; color: Qt.rgba(1, 1, 1, 0.35) }
            LineIcon { x: 16; anchors.verticalCenter: parent.verticalCenter; width: 18; height: 18; d: Ic.I.search; color: Qt.rgba(1, 1, 1, 0.75); stroke: 2 }
            TextInput {
                id: search_
                x: 44; width: parent.width - 60
                anchors.verticalCenter: parent.verticalCenter
                color: "white"; font.family: "Inter"; font.pixelSize: 17
                selectionColor: lx.accent; selectedTextColor: "white"
                clip: true
                onTextChanged: { lx.query = text }
                Text {
                    visible: !search_.text
                    text: lx.tr("l_search_apps")
                    color: Qt.rgba(1, 1, 1, 0.55); font: search_.font
                }
                Keys.onPressed: (e) => {
                    if (e.key === Qt.Key_Escape) { e.accepted = true; if (lx.menu_open()) menu.app = null; else if (search_.text) search_.text = ""; else lx.close() }
                    else if (e.key === Qt.Key_Right) { e.accepted = true; lx.move(1) }
                    else if (e.key === Qt.Key_Left) { e.accepted = true; lx.move(-1) }
                    else if (e.key === Qt.Key_Down) { e.accepted = true; lx.move(lx.cols) }
                    else if (e.key === Qt.Key_Up) { e.accepted = true; lx.move(-lx.cols) }
                    else if (e.key === Qt.Key_PageDown) { e.accepted = true; lx.goPage(lx.page + 1); lx.sel = lx.page * lx.perPage }
                    else if (e.key === Qt.Key_PageUp) { e.accepted = true; lx.goPage(lx.page - 1); lx.sel = lx.page * lx.perPage }
                    else if (e.key === Qt.Key_Tab || e.key === Qt.Key_Backtab) {
                        e.accepted = true
                        const i = lx.shownCats.findIndex(c => c.id === lx.cat)
                        const d = e.key === Qt.Key_Tab ? 1 : -1
                        lx.cat = lx.shownCats[(i + d + lx.shownCats.length) % lx.shownCats.length].id
                    }
                    else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) {
                        e.accepted = true
                        if (!isNaN(lx.answer)) { lx.intent("copy:" + lx.answer); lx.close() }
                        else if (lx.items.length) lx.run(lx.items[lx.sel])
                        else if (search_.text.trim()) { lx.searchStore(search_.text.trim()); lx.close() }
                    }
                }
            }
        }

        // ---- category pills (hidden while searching) ----
        Row {
            id: pills
            visible: !lx.query.trim()
            anchors.horizontalCenter: parent.horizontalCenter
            y: searchPill.y + searchPill.height + 16
            spacing: 8
            Repeater {
                model: lx.shownCats
                Rectangle {
                    required property var modelData
                    readonly property bool on: lx.cat === modelData.id
                    height: 30; radius: 15; width: pillT.implicitWidth + 28
                    color: on ? Qt.rgba(1, 1, 1, 0.9) : pM.containsMouse ? Qt.rgba(1, 1, 1, 0.2) : Qt.rgba(1, 1, 1, 0.1)
                    border.color: Qt.rgba(1, 1, 1, on ? 0 : 0.16)
                    Behavior on color { ColorAnimation { duration: 140 } }
                    Text { id: pillT; anchors.centerIn: parent; text: lx.tr(modelData.key)
                           color: parent.on ? "#141221" : Qt.rgba(1, 1, 1, 0.9); font.family: "Inter"; font.pixelSize: 13; font.weight: Font.DemiBold }
                    MouseArea { id: pM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: lx.cat = parent.modelData.id }
                }
            }
        }

        // a sum typed in the search field: the answer, Enter copies it
        Rectangle {
            visible: !isNaN(lx.answer)
            anchors.horizontalCenter: parent.horizontalCenter
            y: pills.y
            width: ansT.implicitWidth + 60; height: 54; radius: 18
            color: Qt.rgba(1, 1, 1, 0.14); border.color: Qt.rgba(1, 1, 1, 0.22)
            Text { id: ansT; anchors.centerIn: parent; text: "= " + lx.answer; color: "white"; font.family: "Inter"; font.pixelSize: 26; font.weight: Font.DemiBold }
        }

        // ---- the pages of icons ----
        ListView {
            id: pager
            anchors.horizontalCenter: parent.horizontalCenter
            y: pills.y + 30 + 34
            width: lx.cols * lx.cellW
            height: lx.rows * lx.cellH
            orientation: ListView.Horizontal
            snapMode: ListView.SnapOneItem
            highlightRangeMode: ListView.StrictlyEnforceRange
            highlightMoveDuration: lx.lite ? 0 : 380
            boundsBehavior: Flickable.StopAtBounds
            clip: false
            interactive: lx.pages > 1
            model: lx.pages
            onCurrentIndexChanged: lx.page = currentIndex
            delegate: Item {
                id: pageItem
                required property int index
                width: pager.width; height: pager.height
                Grid {
                    columns: lx.cols
                    Repeater {
                        model: lx.items.slice(pageItem.index * lx.perPage, (pageItem.index + 1) * lx.perPage)
                        Item {
                            id: cell
                            required property var modelData
                            required property int index
                            readonly property int at: pageItem.index * lx.perPage + index
                            readonly property bool chosen: at === lx.sel && (lx.query.trim() !== "" || lx.keyNav)
                            width: lx.cellW; height: lx.cellH
                            // opening: the icons settle in a gentle wave
                            opacity: lx.phase === "open" || lx.lite ? 1 : 0
                            Behavior on opacity { enabled: !lx.lite; NumberAnimation { duration: 260 + (cell.index % lx.cols) * 25 } }
                            Rectangle {
                                anchors.horizontalCenter: icon.horizontalCenter; anchors.verticalCenter: icon.verticalCenter
                                width: icon.width + 18; height: width; radius: 26
                                color: Qt.rgba(1, 1, 1, cell.chosen ? 0.22 : 0)
                                border.color: Qt.rgba(1, 1, 1, cell.chosen ? 0.35 : 0)
                            }
                            Item {
                                id: icon
                                y: 12; anchors.horizontalCenter: parent.horizontalCenter
                                width: 84; height: 84
                                scale: cM.pressed ? 0.9 : cM.containsMouse && !lx.lite ? 1.06 : 1
                                Behavior on scale { enabled: !lx.lite; NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                                Image {
                                    id: img
                                    anchors.fill: parent; sourceSize: Qt.size(168, 168); asynchronous: true; smooth: true; mipmap: true
                                    source: cell.modelData.icon || ""
                                    visible: status === Image.Ready
                                }
                                Rectangle {          // no icon: the first letter on a glass tile
                                    visible: img.status !== Image.Ready && img.status !== Image.Loading
                                    anchors.fill: parent; anchors.margins: 4; radius: 22
                                    gradient: Gradient {
                                        GradientStop { position: 0; color: Qt.lighter(cell.modelData.color || lx.accent, 1.35) }
                                        GradientStop { position: 1; color: cell.modelData.color || lx.accent }
                                    }
                                    Text { anchors.centerIn: parent; text: (cell.modelData.name || "?").charAt(0).toUpperCase(); color: "white"
                                           font.family: "Inter"; font.pixelSize: 34; font.weight: Font.Bold }
                                }
                                Rectangle {          // kept in the dock: a small dot, like a Mac's running light
                                    visible: lx.pinned.indexOf(cell.modelData.id) >= 0
                                    anchors.horizontalCenter: parent.horizontalCenter; anchors.top: parent.bottom; anchors.topMargin: 2
                                    width: 4; height: 4; radius: 2; color: Qt.rgba(1, 1, 1, 0.7)
                                }
                            }
                            Text {
                                anchors.top: icon.bottom; anchors.topMargin: 10
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: parent.width - 14; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
                                text: cell.modelData.name || ""
                                color: "white"; font.family: "Inter"; font.pixelSize: 13; font.weight: Font.Medium
                                style: Text.Raised; styleColor: Qt.rgba(0, 0, 0, 0.35)
                            }
                            MouseArea {
                                id: cM
                                anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                acceptedButtons: Qt.LeftButton | Qt.RightButton
                                onEntered: { lx.sel = cell.at; lx.keyNav = false }
                                onClicked: (m) => {
                                    if (m.button === Qt.RightButton) {
                                        const p = cell.mapToItem(lx, m.x, m.y)
                                        menu.x = Math.min(p.x, lx.width - menu.width - 10); menu.y = Math.min(p.y, lx.height - menu.height - 10)
                                        menu.app = cell.modelData
                                        return
                                    }
                                    lx.run(cell.modelData)
                                }
                            }
                        }
                    }
                }
            }
        }

        // nothing found: look in the App Store
        Column {
            visible: lx.query.trim() !== "" && !lx.items.length && isNaN(lx.answer)
            anchors.horizontalCenter: parent.horizontalCenter
            y: pills.y + 40
            spacing: 14
            Text { anchors.horizontalCenter: parent.horizontalCenter; text: lx.tr("l_noapp").replace("{}", lx.query.trim())
                   color: Qt.rgba(1, 1, 1, 0.75); font.family: "Inter"; font.pixelSize: 16 }
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                width: stT.implicitWidth + 40; height: 38; radius: 19; color: Qt.rgba(1, 1, 1, sM.containsMouse ? 0.25 : 0.16)
                Text { id: stT; anchors.centerIn: parent; text: lx.tr("l_storefor").replace("{}", lx.query.trim()); color: "white"; font.family: "Inter"; font.pixelSize: 14; font.weight: Font.DemiBold }
                MouseArea { id: sM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { lx.searchStore(lx.query.trim()); lx.close() } }
            }
        }

        // ---- page dots ----
        Row {
            visible: lx.pages > 1
            anchors.horizontalCenter: parent.horizontalCenter
            y: pager.y + pager.height + 18
            spacing: 10
            Repeater {
                model: lx.pages
                Rectangle {
                    required property int index
                    width: 8; height: 8; radius: 4
                    color: Qt.rgba(1, 1, 1, index === lx.page ? 0.95 : 0.35)
                    Behavior on color { ColorAnimation { duration: 160 } }
                    MouseArea { anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor; onClicked: lx.goPage(parent.index) }
                }
            }
        }
    }

    // ---- right-click: keep in the dock ----
    function menu_open() { return menu.app !== null }
    Rectangle {
        id: menu
        property var app: null
        visible: app !== null
        width: 220; height: menuCol.implicitHeight + 12; radius: 14
        color: Qt.rgba(0.12, 0.12, 0.17, 0.94); border.color: Qt.rgba(1, 1, 1, 0.16)
        Column {
            id: menuCol
            x: 6; y: 6; width: parent.width - 12
            Repeater {
                model: menu.app ? [
                    { t: lx.tr("l_open"), run: () => lx.run(menu.app) },
                    { t: lx.pinned.indexOf(menu.app.id) >= 0 ? lx.tr("m_unpin") : lx.tr("m_pin"), run: () => { lx.togglePin(menu.app.id); menu.app = null } }
                ] : []
                Rectangle {
                    required property var modelData
                    width: menuCol.width; height: 34; radius: 8
                    color: mM.containsMouse ? Qt.rgba(1, 1, 1, 0.14) : "transparent"
                    Text { x: 12; anchors.verticalCenter: parent.verticalCenter; text: parent.modelData.t; color: "white"; font.family: "Inter"; font.pixelSize: 14 }
                    MouseArea { id: mM; anchors.fill: parent; hoverEnabled: true; onClicked: parent.modelData.run() }
                }
            }
        }
    }
}
