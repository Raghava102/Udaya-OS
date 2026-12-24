// The app launcher, like the Apps window on a Mac (macOS 26 Spotlight > Apps): a small
// floating window over whatever is on screen (full-screen apps too) - a dark search capsule
// and under it a glass panel with the category pills, a row of the apps you use most, then
// every app A to Z, seven a row. Drag the capsule to put it anywhere: it opens there again
// (~/.config/udaya/launcher-pos). Pick a pill to see one category (pick it again for all).
// Typing searches the apps (and does sums). Right-click an app to keep it in the dock.
// Esc or a click outside the panel closes it.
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
    // apps whose icon isn't from the Udaya set sit on a plate (Settings › Appearance › Icon style)
    property bool plate: true
    property bool plateDark: false
    property date now: new Date()
    property bool h24: false
    property var tr: function (k) { return k }
    property var loc: Qt.locale()
    property var pinned: []
    // where you left it: 0..1 across the free space (0.5, 0.06 = the middle, near the top)
    property real fx: 0.5
    property real fy: 0.06
    signal moved(real fx, real fy)
    signal togglePin(string id)
    signal launchApp(string id)
    signal launchAction(string id, int index)
    signal openRecent(string url)
    signal searchStore(string text)
    signal intent(string what)
    signal power(string what)
    signal closed()

    property string phase: "hidden"
    property string cat: ""                  // "" = every app
    property int sel: 0
    property string query: ""
    property bool keyNav: false              // moved with the keys: show which one is chosen

    readonly property color accent: theme ? theme.accent : "#ff8a4c"
    // dark glass like the Mac's in dark mode; a light one with a light theme
    readonly property bool light: theme ? theme.dark === false : false
    readonly property color ink: light ? "#1d1d1f" : "#ffffff"
    function ink_(a) { return Qt.rgba(ink.r, ink.g, ink.b, a) }

    // ---- categories, the Mac's (an app shows in each that fits; "Other" takes the rest) --
    readonly property var cats: [
        { id: "util", key: "lm_util", has: ["Utility", "System", "Settings", "FileManager", "Archiving", "Monitor", "PackageManager", "Security", "Accessibility", "TerminalEmulator", "Calculator", "Clock"] },
        { id: "prod", key: "lm_prod", has: ["Office", "TextEditor", "WordProcessor", "Spreadsheet", "Presentation", "Calendar", "ContactManagement", "Finance", "ProjectManagement", "Database"] },
        { id: "social", key: "lm_social", has: ["Chat", "InstantMessaging", "Email", "VideoConference", "Telephony", "WebBrowser", "Network", "FileTransfer", "P2P", "IRCClient", "News"] },
        { id: "ent", key: "lm_ent", has: ["AudioVideo", "Audio", "Video", "Player", "Music", "Game", "TV", "Recorder"] },
        { id: "create", key: "lm_create", has: ["Graphics", "2DGraphics", "3DGraphics", "RasterGraphics", "VectorGraphics", "Photography", "AudioVideoEditing", "Publishing", "Art"] },
        { id: "read", key: "lm_read", has: ["Education", "Science", "Math", "Dictionary", "Literature", "Viewer", "Documentation", "Reference", "Geography"] },
        { id: "dev", key: "lm_dev", has: ["Development", "IDE", "Debugger", "Building", "RevisionControl", "WebDevelopment"] },
        { id: "other", key: "lm_other", has: [] }
    ]
    // little helpers people never open by hand stay out of the grid (search still finds them)
    readonly property var helperRe: /^(org\.fcitx|fcitx|im-config|nm-connection-editor|blueman-manager|blueman-adapters|kbd-layout-viewer|org\.freedesktop\.IBus|ibus-setup|display-im6|debian-|xdg-|qv4l2|qvidcap|(vim|htop|nvtop)$|org\.gnome\.Calculator$|timeshift-gtk$|.*foot-?(client|server)$)/i
    readonly property var usable: apps.filter(a => !helperRe.test(a.id))
    function fits(a, c) { return (a.cats || []).some(x => c.has.indexOf(x) >= 0) }
    function inCat(a, c) {
        if (c.id === "other") return !cats.some(k => k.id !== "other" && fits(a, k))
        return fits(a, c)
    }
    readonly property var shownCats: cats.filter(c => usable.some(a => inCat(a, c)))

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
    readonly property bool searching: query.trim() !== ""
    // the top row: the apps you open most (now, at this time of day), then your dock's
    readonly property var suggested: {
        if (searching || cat !== "") return []
        const used = usable.filter(a => score(a) > 0).sort((x, y) => score(y) - score(x))
        const out = used.slice(0, cols)
        for (const id of pinned.concat(favourites || [])) {
            if (out.length >= cols) break
            const a = usable.find(x => x.id === id)
            if (a && out.indexOf(a) < 0) out.push(a)
        }
        return out.length >= Math.min(3, cols) ? out : []
    }
    // the grid: every app A to Z, one category, or search results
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
        const c = cats.find(x => x.id === cat)
        return usable.filter(a => !c || inCat(a, c)).sort((x, y) => x.name.localeCompare(y.name))
    }

    // ---- sizes: a window about half the screen wide, seven apps a row, like the Mac's ------
    readonly property real k: Math.max(0.8, Math.min(1.3, Math.min(width / 1440, height / 900)))
    readonly property real panelW: Math.min(Math.round(780 * k), width - 40)
    readonly property real gridW: panelW - Math.round(36 * k)
    readonly property int cols: Math.max(4, Math.min(7, Math.floor(gridW / (98 * k))))
    readonly property real cellW: gridW / cols
    readonly property real iconSize: Math.round(Math.max(48, Math.min(72, cellW * 0.6)))
    readonly property real cellH: Math.round(iconSize + 38 * k)
    readonly property real pillH: Math.round(54 * k)
    // room it may use: below the top bar, above the dock
    readonly property real topRoom: 40
    readonly property real bottomRoom: 100
    readonly property real chromeH: Math.round(56 * k) + 12          // the category pills and the bottom edge
    readonly property real headH: suggested.length ? cellH + 18 : 0  // the most-used row
    // whole rows only: the panel never ends half-way through a row of apps
    readonly property int rows: Math.max(2, Math.min(4, Math.floor((height - topRoom - bottomRoom - pillH - Math.round(12 * k) - chromeH - headH) / cellH)))
    readonly property real panelH: chromeH + headH + rows * cellH
    readonly property real totalH: pillH + Math.round(12 * k) + panelH
    // the window's top-left corner, from where you left it (never over the top bar or the dock)
    readonly property real winX: Math.round(Math.max(0, Math.min(1, fx)) * Math.max(0, width - panelW))
    readonly property real winY: Math.round(topRoom + Math.max(0, Math.min(1, fy)) * Math.max(0, height - topRoom - bottomRoom - totalH))
    // back to the top, the row of most-used apps included (it's the grid's header)
    onItemsChanged: { sel = 0; Qt.callLater(() => grid.contentY = grid.originY) }
    function move(d) {
        if (!items.length) return
        keyNav = true
        sel = Math.max(0, Math.min(items.length - 1, sel + d))
        grid.positionViewAtIndex(sel, GridView.Contain)
    }

    // ---- open and close ------------------------------------------------------------------
    function open() {
        query = ""; search_.text = ""; cat = ""; sel = 0; keyNav = false; menu.app = null
        Qt.callLater(() => grid.contentY = grid.originY)
        phase = "open"
        search_.forceActiveFocus()
        if (lite) { backdrop.opacity = 1; panel.opacity = 1; panel.scale = 1; searchPill.opacity = 1; searchPill.yOff = 0; return }
        openFx.restart()
    }
    function close() {
        if (phase !== "open") return
        phase = "closing"
        if (lite) { finish(); return }
        closeFx.restart()
    }
    function finish() { phase = "hidden"; backdrop.opacity = 0; panel.opacity = 0; searchPill.opacity = 0; closed() }
    function setQuery(t) { search_.text = t }
    function run(a) {
        if (!a) return
        launchApp(a.id)
        close()
    }

    ParallelAnimation {
        id: openFx
        NumberAnimation { target: backdrop; property: "opacity"; from: 0; to: 1; duration: 200; easing.type: Easing.OutCubic }
        NumberAnimation { target: searchPill; property: "opacity"; from: 0; to: 1; duration: 220; easing.type: Easing.OutCubic }
        NumberAnimation { target: searchPill; property: "yOff"; from: -12; to: 0; duration: 260; easing.type: Easing.OutCubic }
        NumberAnimation { target: panel; property: "opacity"; from: 0; to: 1; duration: 240; easing.type: Easing.OutCubic }
        NumberAnimation { target: panel; property: "scale"; from: 0.96; to: 1; duration: 260; easing.type: Easing.OutCubic }
    }
    SequentialAnimation {
        id: closeFx
        ParallelAnimation {
            NumberAnimation { target: backdrop; property: "opacity"; to: 0; duration: 170; easing.type: Easing.InCubic }
            NumberAnimation { target: searchPill; property: "opacity"; to: 0; duration: 150; easing.type: Easing.InCubic }
            NumberAnimation { target: panel; property: "opacity"; to: 0; duration: 160; easing.type: Easing.InCubic }
            NumberAnimation { target: panel; property: "scale"; to: 0.975; duration: 170; easing.type: Easing.InCubic }
        }
        ScriptAction { script: lx.finish() }
    }

    // the desktop behind (Hyprland blurs this layer), a little darker; a click here closes
    Rectangle {
        id: backdrop
        anchors.fill: parent
        opacity: 0
        // nothing dims: what you were doing stays in view, like the Mac's
        color: "transparent"
        MouseArea { anchors.fill: parent; onClicked: menu.app ? menu.app = null : lx.close() }
    }

    // ---- the search capsule ----
    Rectangle {
        id: searchPill
        property real yOff: 0
        opacity: 0
        x: lx.winX
        y: lx.winY + yOff
        width: lx.panelW; height: lx.pillH; radius: height / 2
        // drag the capsule to move the window; a click (no drag) puts the cursor in the field
        MouseArea {
            id: dragM
            z: 2                                  // over the text field too, the "•••" stays clickable
            x: 0; y: 0; width: parent.width - 66; height: parent.height
            cursorShape: pressed && moving ? Qt.ClosedHandCursor : Qt.IBeamCursor
            property real sx: 0
            property real sy: 0
            property real ox: 0
            property real oy: 0
            property bool moving: false
            onPressed: (m) => { const g = mapToItem(lx, m.x, m.y); sx = g.x; sy = g.y; ox = lx.winX; oy = lx.winY; moving = false }
            onPositionChanged: (m) => {
                const g = mapToItem(lx, m.x, m.y)
                if (!moving && Math.abs(g.x - sx) + Math.abs(g.y - sy) < 6) return
                moving = true
                const fw = Math.max(1, lx.width - lx.panelW), fh = Math.max(1, lx.height - lx.topRoom - lx.bottomRoom - lx.totalH)
                lx.fx = Math.max(0, Math.min(1, (ox + g.x - sx) / fw))
                lx.fy = Math.max(0, Math.min(1, (oy + g.y - sy - lx.topRoom) / fh))
            }
            onReleased: (m) => {
                if (moving) { lx.moved(lx.fx, lx.fy); moving = false; return }
                search_.forceActiveFocus()
                search_.cursorPosition = search_.positionAt(m.x - search_.x, search_.height / 2)
            }
        }
        color: lx.light ? Qt.rgba(0.97, 0.97, 0.98, 0.9) : Qt.rgba(0.06, 0.06, 0.07, 0.9)
        border.color: lx.ink_(search_.activeFocus ? 0.2 : 0.12)
        // the glass edge on top
        Rectangle { x: 30; y: 1; width: parent.width - 60; height: 1; color: lx.ink_(lx.light ? 0.0 : 0.16) }
        LineIcon { x: Math.round(20 * lx.k); anchors.verticalCenter: parent.verticalCenter; width: Math.round(20 * lx.k); height: width; d: Ic.I.search; color: lx.ink_(0.6); stroke: 2 }
        TextInput {
            id: search_
            x: Math.round(50 * lx.k); width: parent.width - x - 64
            anchors.verticalCenter: parent.verticalCenter
            color: lx.ink; font.family: "Inter"; font.pixelSize: Math.round(19 * lx.k)
            selectionColor: lx.accent; selectedTextColor: "white"
            clip: true
            onTextChanged: { lx.query = text; lx.keyNav = false }
            Text {
                visible: !search_.text
                text: lx.tr("l_search_apps")
                color: lx.ink_(0.45); font: search_.font
            }
            Keys.onPressed: (e) => {
                if (e.key === Qt.Key_Escape) { e.accepted = true; if (lx.menu_open()) menu.app = null; else if (search_.text) search_.text = ""; else lx.close() }
                else if (e.key === Qt.Key_Right) { e.accepted = true; lx.move(1) }
                else if (e.key === Qt.Key_Left) { e.accepted = true; lx.move(-1) }
                else if (e.key === Qt.Key_Down) { e.accepted = true; lx.move(lx.keyNav ? lx.cols : 0) }
                else if (e.key === Qt.Key_Up) { e.accepted = true; lx.move(-lx.cols) }
                else if (e.key === Qt.Key_PageDown) { e.accepted = true; lx.move(lx.cols * 3) }
                else if (e.key === Qt.Key_PageUp) { e.accepted = true; lx.move(-lx.cols * 3) }
                else if (e.key === Qt.Key_Tab || e.key === Qt.Key_Backtab) {
                    e.accepted = true
                    const ids = [""].concat(lx.shownCats.map(c => c.id))
                    const i = ids.indexOf(lx.cat), d = e.key === Qt.Key_Tab ? 1 : -1
                    lx.cat = ids[(i + d + ids.length) % ids.length]
                }
                else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) {
                    e.accepted = true
                    if (!isNaN(lx.answer)) { lx.intent("copy:" + lx.answer); lx.close() }
                    else if (lx.items.length) lx.run(lx.items[lx.sel])
                    else if (search_.text.trim()) { lx.searchStore(search_.text.trim()); lx.close() }
                }
            }
        }
        // "•••": find more apps in the App Store
        Rectangle {
            anchors.right: parent.right; anchors.rightMargin: 14; anchors.verticalCenter: parent.verticalCenter
            width: 46; height: 34; radius: 17
            color: lx.ink_(moreM.containsMouse ? 0.12 : 0)
            Row {
                anchors.centerIn: parent; spacing: 5
                Repeater { model: 3; Rectangle { width: 5; height: 5; radius: 2.5; color: lx.ink_(0.7) } }
            }
            MouseArea { id: moreM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: { lx.searchStore(lx.query.trim()); lx.close() } }
        }
    }

    // ---- the big glass panel ----
    Rectangle {
        id: panel
        opacity: 0
        x: lx.winX
        y: lx.winY + lx.pillH + Math.round(12 * lx.k)
        width: lx.panelW
        height: lx.panelH
        radius: Math.round(26 * lx.k)
        transformOrigin: Item.Top
        color: lx.light ? Qt.rgba(0.95, 0.95, 0.96, 0.82) : Qt.rgba(0.15, 0.15, 0.16, 0.84)
        border.color: lx.ink_(lx.light ? 0.08 : 0.12)
        Rectangle { x: 44; y: 1; width: parent.width - 88; height: 1; color: Qt.rgba(1, 1, 1, lx.light ? 0.8 : 0.14) }
        MouseArea { anchors.fill: parent; onClicked: menu.app = null }       // clicks inside don't close it

        // category pills (hidden while searching), left-aligned like the Mac's
        Flickable {
            id: pillsBox
            visible: !lx.searching
            x: Math.round(16 * lx.k); y: Math.round(14 * lx.k)
            width: parent.width - 2 * x; height: Math.round(30 * lx.k)
            contentWidth: pills.implicitWidth
            flickableDirection: Flickable.HorizontalFlick
            interactive: contentWidth > width
            clip: true
            Row {
                id: pills
                x: Math.max(0, (pillsBox.width - implicitWidth) / 2)       // in the middle when they fit
                spacing: Math.round(9 * lx.k)
                Repeater {
                    model: lx.shownCats
                    Rectangle {
                        required property var modelData
                        readonly property bool on: lx.cat === modelData.id
                        height: pillsBox.height; radius: height / 2; width: pillT.implicitWidth + Math.round(26 * lx.k)
                        color: on ? lx.ink_(lx.light ? 0.85 : 0.88) : lx.ink_(pM.containsMouse ? 0.14 : 0.08)
                        Behavior on color { ColorAnimation { duration: 140 } }
                        Text { id: pillT; anchors.centerIn: parent; text: lx.tr(modelData.key)
                               color: parent.on ? (lx.light ? "white" : "#1d1d1f") : lx.ink_(0.82)
                               font.family: "Inter"; font.pixelSize: Math.round(13 * lx.k); font.weight: Font.Medium }
                        MouseArea { id: pM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: lx.cat = parent.on ? "" : parent.modelData.id }
                    }
                }
            }
        }

        // a sum typed in the search field: the answer, Enter copies it
        Rectangle {
            id: ansBox
            visible: !isNaN(lx.answer)
            x: 36; y: 30
            width: ansT.implicitWidth + 60; height: 64; radius: 22
            color: lx.ink_(0.08)
            Text { id: ansT; anchors.centerIn: parent; text: "= " + lx.answer; color: lx.ink; font.family: "Inter"; font.pixelSize: 30; font.weight: Font.DemiBold }
        }

        // the grid: the apps you use most, a thin line, then everything A to Z
        GridView {
            id: grid
            x: Math.round(18 * lx.k)
            y: lx.searching ? (ansBox.visible ? ansBox.y + ansBox.height + 14 : 14) : pillsBox.y + pillsBox.height + Math.round(12 * lx.k)
            width: lx.gridW
            height: panel.height - y - 10
            cellWidth: lx.cellW
            cellHeight: lx.cellH
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            model: lx.items
            header: Item {
                width: grid.width
                height: lx.suggested.length ? lx.cellH + 18 : 0
                visible: lx.suggested.length > 0
                Row {
                    Repeater {
                        model: lx.suggested
                        AppCell { required property var modelData; app: modelData; chosen: false }
                    }
                }
                Rectangle { x: 0; y: lx.cellH + 6; width: parent.width; height: 1; color: lx.ink_(0.14) }
            }
            delegate: AppCell {
                required property var modelData
                required property int index
                app: modelData
                at: index
                chosen: index === lx.sel && (lx.searching || lx.keyNav)
            }
            // a thin scroll bar when there's more below
            Rectangle {
                visible: grid.contentHeight > grid.height
                anchors.right: parent.right; anchors.rightMargin: -12
                y: grid.visibleArea.yPosition * grid.height
                width: 5; radius: 2.5
                height: Math.max(30, grid.visibleArea.heightRatio * grid.height)
                color: lx.ink_(grid.moving ? 0.35 : 0.16)
                Behavior on color { ColorAnimation { duration: 200 } }
            }
        }

        // nothing found: look in the App Store
        Column {
            visible: lx.searching && !lx.items.length && isNaN(lx.answer)
            anchors.horizontalCenter: parent.horizontalCenter
            y: 70
            spacing: 16
            Text { anchors.horizontalCenter: parent.horizontalCenter; text: lx.tr("l_noapp").replace("{}", lx.query.trim())
                   color: lx.ink_(0.7); font.family: "Inter"; font.pixelSize: 20 }
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                width: stT.implicitWidth + 44; height: 44; radius: 22; color: lx.ink_(sM.containsMouse ? 0.18 : 0.1)
                Text { id: stT; anchors.centerIn: parent; text: lx.tr("l_storefor").replace("{}", lx.query.trim()); color: lx.ink; font.family: "Inter"; font.pixelSize: 16; font.weight: Font.DemiBold }
                MouseArea { id: sM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { lx.searchStore(lx.query.trim()); lx.close() } }
            }
        }
    }

    // one app: a big icon and its name under it
    component AppCell: Item {
        id: cell
        property var app: ({})
        property int at: -1
        property bool chosen: false
        width: lx.cellW; height: lx.cellH
        Rectangle {
            anchors.centerIn: icon
            width: icon.width + 20; height: width; radius: width * 0.26
            color: lx.ink_(cell.chosen ? 0.16 : 0)
            border.color: lx.ink_(cell.chosen ? 0.28 : 0)
        }
        Item {
            id: icon
            y: 4; anchors.horizontalCenter: parent.horizontalCenter
            width: lx.iconSize; height: lx.iconSize
            scale: cM.pressed ? 0.9 : 1
            opacity: cM.pressed ? 0.75 : 1
            Behavior on scale { enabled: !lx.lite; NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
            Rectangle {          // the plate under another app's icon
                visible: lx.plate && !cell.app.own && img.status === Image.Ready
                anchors.fill: parent; anchors.margins: parent.width * 0.05; radius: width * 0.23
                border.width: 1; border.color: lx.plateDark ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(1, 1, 1, 0.7)
                gradient: Gradient {
                    GradientStop { position: 0; color: lx.plateDark ? "#3a3c46" : "#f7f8fb" }
                    GradientStop { position: 1; color: lx.plateDark ? "#1d1e24" : "#d8dce4" }
                }
            }
            Image {
                id: img
                anchors.fill: parent; anchors.margins: lx.plate && !cell.app.own ? parent.width * 0.2 : 0
                sourceSize: Qt.size(224, 224); asynchronous: true; smooth: true; mipmap: true
                source: cell.app.icon || ""
                visible: status === Image.Ready
            }
            Rectangle {          // no icon: the first letter on a rounded tile
                visible: img.status !== Image.Ready && img.status !== Image.Loading
                anchors.fill: parent; anchors.margins: parent.width * 0.05; radius: width * 0.23
                gradient: Gradient {
                    GradientStop { position: 0; color: Qt.lighter(cell.app.color || lx.accent, 1.35) }
                    GradientStop { position: 1; color: cell.app.color || lx.accent }
                }
                Text { anchors.centerIn: parent; text: (cell.app.name || "?").charAt(0).toUpperCase(); color: "white"
                       font.family: "Inter"; font.pixelSize: lx.iconSize * 0.42; font.weight: Font.Bold }
            }
            Rectangle {          // kept in the dock: a small dot, like a Mac's running light
                visible: lx.pinned.indexOf(cell.app.id) >= 0
                anchors.horizontalCenter: parent.horizontalCenter; anchors.top: parent.bottom; anchors.topMargin: 3
                width: 4; height: 4; radius: 2; color: lx.ink_(0.6)
            }
        }
        Text {
            anchors.top: icon.bottom; anchors.topMargin: Math.round(6 * lx.k)
            anchors.horizontalCenter: parent.horizontalCenter
            width: parent.width - 10; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
            text: cell.app.name || ""
            color: lx.ink; font.family: "Inter"; font.pixelSize: Math.round(12 * lx.k); font.weight: Font.Medium
        }
        MouseArea {
            id: cM
            anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onEntered: { if (cell.at >= 0) lx.sel = cell.at; lx.keyNav = false }
            onClicked: (m) => {
                if (m.button === Qt.RightButton) {
                    const p = cell.mapToItem(lx, m.x, m.y)
                    menu.x = Math.min(p.x, lx.width - menu.width - 10); menu.y = Math.min(p.y, lx.height - menu.height - 10)
                    menu.app = cell.app
                    return
                }
                lx.run(cell.app)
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
        color: lx.light ? Qt.rgba(0.97, 0.97, 0.98, 0.97) : Qt.rgba(0.12, 0.12, 0.14, 0.96)
        border.color: lx.ink_(0.14)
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
                    color: mM.containsMouse ? lx.ink_(0.12) : "transparent"
                    Text { x: 12; anchors.verticalCenter: parent.verticalCenter; text: parent.modelData.t; color: lx.ink; font.family: "Inter"; font.pixelSize: 14 }
                    MouseArea { id: mM; anchors.fill: parent; hoverEnabled: true; onClicked: parent.modelData.run() }
                }
            }
        }
    }
}
