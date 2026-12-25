//@ pragma IconTheme Udaya
// udaya-shell: the Udaya OS desktop, run by Quickshell on Hyprland.
// Start: qs -p /usr/share/udaya-shell   (Hyprland runs it, see /usr/lib/udaya/session)
//
//   wallpaper + clock card   (Background layer, every screen)
//   top bar                  (workspaces, clock, tray, status; every screen)
//   dock                     (Top layer, every screen; can be switched off)
//   Sunrise launcher         (Overlay, Super+Space / `qs ipc call launcher toggle`)
//   Control Center           (Overlay, bar status / Super+A / `qs ipc call control toggle`)
//   key sheet                (Super+K / `qs ipc call keys toggle`)
//   lock screen              (Wayland session lock + PAM / `qs ipc call lock lock`)
//   notifications            (Overlay, top right)
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import Quickshell.Services.Mpris
import Quickshell.Services.Notifications
import Quickshell.Services.SystemTray
import QtQuick
import "sun.js" as Sun
import "icons.js" as Ic
import "controls.js" as Ctl
import "Sizes.js" as Sz
import "mode.js" as Mode

ShellRoot {
    id: root

    readonly property string home: Quickshell.env("HOME")
    readonly property string conf: home + "/.config/udaya"
    function sh(cmd) { Quickshell.execDetached(["sh", "-c", cmd]) }
    function saveFlag(name, value) { sh("mkdir -p '" + conf + "' && printf '%s\\n' '" + value + "' > '" + conf + "/" + name + "'") }

    // ---- lite mode: low-memory boot, or switched on by the user ---------------
    property bool lowmem: false
    property bool userLite: false
    readonly property bool lite: lowmem || userLite
    FileView { path: "/run/udaya-lowmem"; printErrors: false; onLoaded: root.lowmem = true; onLoadFailed: root.lowmem = false }
    FileView {
        path: root.conf + "/lite"; watchChanges: true; printErrors: false
        onLoaded: root.userLite = text().trim() === "1"; onLoadFailed: root.userLite = false; onFileChanged: reload()
    }

    // ---- theme + wallpaper ----------------------------------------------------
    property string themeId: Quickshell.env("UDAYA_THEME") || _savedTheme || "udaya"
    property string _savedTheme: ""
    property var rawTheme: null
    // the Dark switch: "light", "dark", or "" for the theme's own look (~/.config/udaya/mode)
    property string uiMode: Quickshell.env("UDAYA_MODE") || _savedMode
    property string _savedMode: ""
    readonly property var theme: Mode.withMode(rawTheme, uiMode)
    readonly property bool darkNow: theme ? theme.dark !== false : true
    FileView {
        path: root.conf + "/theme"; watchChanges: true; printErrors: false
        onLoaded: root._savedTheme = text().trim(); onLoadFailed: root._savedTheme = ""; onFileChanged: reload()
    }
    FileView {
        path: root.conf + "/mode"; watchChanges: true; printErrors: false
        onLoaded: root._savedMode = text().trim(); onLoadFailed: root._savedMode = ""; onFileChanged: reload()
    }
    FileView {
        path: Qt.resolvedUrl("themes/" + root.themeId + ".json").toString().replace("file://", "")
        printErrors: false
        onLoaded: { try { root.rawTheme = JSON.parse(text()) } catch (e) { root.rawTheme = null } }
        onLoadFailed: root.rawTheme = null
    }
    // the Dark button: the other look of the same theme (udaya-theme writes the files apps use)
    function setDark(on) {
        root._savedMode = on ? "dark" : "light"
        Quickshell.execDetached(["udaya-theme", "mode", on ? "dark" : "light"])
    }
    // every surface follows the theme, light ones included
    readonly property var overlayTheme: theme
    property string wallpaper: Quickshell.env("UDAYA_WALLPAPER") || _savedWallpaper
    property string _savedWallpaper: ""
    FileView {
        path: root.conf + "/wallpaper"; watchChanges: true; printErrors: false
        onLoaded: root._savedWallpaper = text().trim(); onLoadFailed: root._savedWallpaper = ""; onFileChanged: reload()
    }

    // ---- language: picked in the installer / Welcome (~/.config/udaya/language,
    // e.g. "te:en"); words from strings.json (i18n/make.py), dates from Qt's locales
    property string lang: "en"
    FileView {
        path: root.conf + "/language"; watchChanges: true; printErrors: false
        onLoaded: root.lang = (text().trim().split(":")[0].split("_")[0]) || "en"
        onLoadFailed: root.lang = "en"; onFileChanged: reload()
    }
    property var i18n: ({})
    FileView {
        path: Qt.resolvedUrl("strings.json").toString().replace("file://", ""); printErrors: false
        onLoaded: { try { root.i18n = JSON.parse(text()).strings } catch (e) { root.i18n = {} } }
    }
    function tr(key) {
        const row = i18n[key]
        return row ? (row[lang] || row.en) : key
    }
    readonly property var loc: Qt.locale(lang === "en" ? "en_IN" : lang + "_IN")

    // ---- who and where --------------------------------------------------------
    property string userName: ""
    Process {
        running: true
        command: ["sh", "-c", "getent passwd \"$USER\" | cut -d: -f5 | cut -d, -f1"]
        stdout: StdioCollector {
            onStreamFinished: {
                const full = text.trim()
                root.userName = full ? full.split(" ")[0] : Quickshell.env("USER")
            }
        }
    }
    property string timeZone: ""
    property var zoneCoords: null
    property var cityCoords: null       // Settings > Language & region > City: "lat lon Name"
    readonly property var coords: cityCoords || zoneCoords
    FileView { path: "/etc/timezone"; printErrors: false; onLoaded: root.timeZone = text().trim() }
    FileView {
        path: "/usr/share/zoneinfo/zone1970.tab"; printErrors: false
        // all of India is one zone named after Kolkata, far in the east: the middle of
        // the country (Hyderabad) is closer for most people; Settings > City is exact
        onLoaded: root.zoneCoords = (root.timeZone || "Asia/Kolkata") === "Asia/Kolkata" ? { lat: 17.385, lon: 78.487 }
                                    : Sun.zoneCoords(text(), root.timeZone)
    }
    FileView {
        path: root.conf + "/location"; watchChanges: true; printErrors: false
        onFileChanged: reload(); onLoadFailed: root.cityCoords = null
        onLoaded: {
            const f = text().trim().split(/\s+/)
            const lat = parseFloat(f[0]), lon = parseFloat(f[1])
            root.cityCoords = isNaN(lat) || isNaN(lon) ? null : { lat: lat, lon: lon, name: f.slice(2).join(" ") }
        }
    }
    // desktop widgets: ~/.config/udaya/widgets, e.g. "clock calendar system"
    property var widgets: ["clock"]
    FileView {
        path: root.conf + "/widgets"; watchChanges: true; printErrors: false
        onLoaded: root.widgets = text().trim().split(/\s+/).filter(w => w)
        onLoadFailed: root.widgets = ["clock"]; onFileChanged: reload()
    }
    // 12 or 24-hour clock everywhere (Settings > Language & region)
    property bool h24: false
    FileView {
        path: root.conf + "/clock"; watchChanges: true; printErrors: false
        onLoaded: root.h24 = text().trim() === "24"; onLoadFailed: root.h24 = false; onFileChanged: reload()
    }
    // UDAYA_DEMO_HOUR=17.6 pins the clock to that hour (previews)
    readonly property real demoHour: Quickshell.env("UDAYA_DEMO_HOUR") ? Number(Quickshell.env("UDAYA_DEMO_HOUR")) : -1
    function clockNow() {
        const d = new Date()
        if (demoHour >= 0) d.setHours(Math.floor(demoHour), Math.round((demoHour % 1) * 60), 0)
        return d
    }
    property date now: clockNow()
    // checked every second, changed when the minute changes: the clock was up to 15 s late,
    // and after waking from sleep it showed the old time until the next check
    Timer {
        interval: 1000; running: true; repeat: true
        onTriggered: { const d = root.clockNow(); if (d.getMinutes() !== root.now.getMinutes() || Math.abs(d - root.now) > 61000) root.now = d }
    }

    // ---- apps -----------------------------------------------------------------
    readonly property var palette: ["#6b5bd6", "#e0573f", "#2f9de0", "#2f7fd0", "#f08a24", "#1f9a60", "#d94f7a", "#3a6fd6", "#b8463c", "#2c7a5a", "#8a5bd6", "#c2457a"]
    function colorFor(id) { let h = 0; for (let i = 0; i < id.length; i++) h = (h * 31 + id.charCodeAt(i)) >>> 0; return palette[h % palette.length] }
    // short names for apps whose own name is long or technical (what the Udaya icons show)
    readonly property var niceNames: ({
        "libreoffice-writer": "Writer", "libreoffice-calc": "Calc Sheets", "libreoffice-impress": "Impress",
        "libreoffice-draw": "Draw", "libreoffice-math": "Math", "libreoffice-base": "Base",
        "firefox-esr": "Firefox", "vlc": "Media Player", "pavucontrol-qt": "Sound", "system-config-printer": "Printers",
        "foot": "Terminal", "org.gnome.Cheese": "Camera", "org.udaya.camera": "Camera", "org.gnome.clocks": "Clocks", "org.udaya.clocks": "Clocks", "yelp": "Help", "org.gnome.Yelp": "Help", "org.udaya.help": "Help",
        "blueman-manager": "Bluetooth", "nm-connection-editor": "Network", "timeshift-gtk": "Timeshift", "org.udaya.backups": "Backups"
    })
    readonly property var apps: {
        const out = []
        for (const e of DesktopEntries.applications.values) {
            if (e.noDisplay) continue
            out.push({
                id: e.id, name: root.niceNames[e.id] || e.name, generic: e.genericName || "", comment: e.comment || "",
                // icon by name from Papirus (or hicolor); some apps (AppImages, a few Flatpaks) give a file path
                // and when the theme has nothing, the file /usr/lib/udaya/icon-map found for it
                icon: !e.icon ? "" : root.ownIcon(e.icon) ? root.ownIcon(e.icon)
                      : root.iconMap[e.icon] ? "file://" + root.iconMap[e.icon]
                      : e.icon.indexOf("/") === 0 ? "file://" + e.icon : Quickshell.iconPath(e.icon, true),
                own: root.ownIcons.indexOf(e.icon) >= 0,   // drawn by the Udaya set: fills its place
                color: colorFor(e.id), cats: e.categories || [],
                keywords: (e.keywords || []).join(" "),
                actions: (e.actions || []).map(a => a.name)
            })
        }
        return out
    }
    // icon files for apps the icon theme doesn't know (downloaded .deb and AppImage apps keep
    // theirs in /usr/share/pixmaps, odd hicolor sizes, ...). Looked up again when apps change.
    property var iconMap: ({})
    Process {
        id: iconMapProc
        command: ["/usr/lib/udaya/icon-map"]
        stdout: StdioCollector { onStreamFinished: { try { root.iconMap = JSON.parse(text) } catch (e) {} } }
    }
    Timer { id: iconMapLater; interval: 1500; onTriggered: iconMapProc.running = true }
    Connections {
        target: DesktopEntries.applications
        function onValuesChanged() { iconMapLater.restart() }
    }
    // which apps you open, and at what part of the day: the launcher puts what
    // you usually need right now first
    property var usage: ({})
    FileView {
        id: usageFile
        path: root.conf + "/usage.json"; printErrors: false
        onLoaded: { try { root.usage = JSON.parse(text()) } catch (e) { root.usage = {} } }
    }
    function remember(id) {
        const u = Object.assign({}, root.usage)
        const r = u[id] || { n: 0, h: [0, 0, 0, 0] }
        r.n += 1
        r.h[Math.floor(new Date().getHours() / 6)] += 1      // night, morning, afternoon, evening
        u[id] = r
        root.usage = u
        usageFile.setText(JSON.stringify(u))
    }
    function launch(id) {
        root.remember(id)
        // the dock icon bounces until the app's window shows, like a Mac: you see it's coming
        const l = Object.assign({}, root.launching); l[id] = Date.now(); root.launching = l
        launchingClear.restart()
        const e = DesktopEntries.byId(id)
        if (e) e.execute(); else Quickshell.execDetached(["gtk-launch", id])
    }
    property var launching: ({})
    Timer {         // nothing showed after 12 s: stop bouncing
        id: launchingClear; interval: 12000
        onTriggered: root.launching = {}
    }
    function launchAction(id, k) {
        const e = DesktopEntries.byId(id)
        if (e && e.actions && e.actions[k]) e.actions[k].execute()
    }
    readonly property var favourites: ["org.udaya.files", "firefox-esr", "org.udaya.store", "libreoffice-writer", "vlc",
                                       "libreoffice-calc", "org.udaya.settings", "foot"]

    // Field themes bring their own dock apps; ones not installed are left out
    // (UDAYA_PREVIEW=1 keeps them all, for screenshots)
    readonly property var fieldApps: {
        const loaded = DesktopEntries.applications.values.length   // re-check once the app list has loaded
        if (!theme || !theme.field) return null
        const keepAll = Quickshell.env("UDAYA_PREVIEW") === "1"
        const out = []
        for (const a of theme.field.apps) {
            const entry = DesktopEntries.byId(a.id)
            if (!entry && !keepAll) continue
            out.push({ id: a.id, name: a.name, color: a.color, icon: entry && entry.icon ? entry.icon : a.id })
        }
        return out
    }

    // ---- the dock's apps: the user's own pins (right-click > Pin to dock), else the theme's, else ours
    readonly property var defaultDockIds: ["org.udaya.files", "firefox-esr", "org.udaya.store", "libreoffice-writer", "foot", "org.udaya.settings"]
    property var pins: null          // null until the user pins or unpins something
    FileView {
        id: pinsFile
        path: root.conf + "/dock-pins.json"; watchChanges: true; printErrors: false
        onLoaded: { try { const v = JSON.parse(text()); root.pins = Array.isArray(v) ? v : null } catch (e) { root.pins = null } }
        onLoadFailed: root.pins = null
        onFileChanged: reload()
    }
    readonly property var dockApps: {
        const loaded = DesktopEntries.applications.values.length
        if (pins === null) return fieldApps && fieldApps.length ? fieldApps : null
        const out = []
        for (const id of pins) {
            const e = DesktopEntries.byId(id)
            if (!e) continue
            out.push({ id: id, name: e.name, color: colorFor(id), icon: e.icon || id })
        }
        return out
    }
    readonly property var dockIds: pins !== null ? pins
                                  : (fieldApps && fieldApps.length ? fieldApps.map(a => a.id) : defaultDockIds)
    function isPinned(id) { return dockIds.indexOf(id) >= 0 }
    function togglePin(id) {
        const list = dockIds.slice()
        const i = list.indexOf(id)
        if (i >= 0) list.splice(i, 1); else list.push(id)
        root.pins = list
        pinsFile.setText(JSON.stringify(list))
    }
    // the dock's "Close window": the same helper as the red button (a question the app asks
    // comes to the front; an app that doesn't answer is stopped, only that one)
    function closeWindows(ids) {
        for (const id of ids) {
            const t = toplevels[parseInt(id)]
            if (t) sh("/usr/lib/udaya/close-window match " + shq(t.appId) + " " + shq(t.title))
        }
    }
    function shq(v) { return "'" + String(v === undefined || v === null ? "" : v).replace(/'/g, "'\\''") + "'" }
    // what a right-click on a dock app offers
    function dockMenuItems(appId, winIds) {
        const e = DesktopEntries.byId(appId)
        const items = [{ label: winIds.length ? tr("m_newwin") : tr("l_open"), icon: Ic.I.plus, run: () => root.launch(appId) }]
        if (e && e.actions) e.actions.slice(0, 3).forEach(a => items.push({ label: a.name, icon: Ic.I.play, run: () => a.execute() }))
        items.push({ sep: true })
        items.push({ label: isPinned(appId) ? tr("m_unpin") : tr("m_pin"), icon: Ic.I.pin, run: () => root.togglePin(appId) })
        if (winIds.length)
            items.push({ label: winIds.length > 1 ? tr("m_closeall").replace("{n}", winIds.length) : tr("m_close"),
                         icon: Ic.I.x, danger: true, run: () => root.closeWindows(winIds) })
        return items
    }

    // ---- desktop widgets: drag to move, right-click to remove ------------------------
    FileView {
        id: widgetsFile
        path: root.conf + "/widgets"; printErrors: false
    }
    function removeWidget(id) {
        const w = root.widgets.filter(x => x !== id)
        root.widgets = w
        widgetsFile.setText(w.join(" ") + "\n")
    }
    // where each widget sits, as a share of the screen (so it stays put on any screen size)
    property var widgetPos: ({})
    FileView {
        id: widgetPosFile
        path: root.conf + "/widget-places.json"; printErrors: false
        onLoaded: { try { root.widgetPos = JSON.parse(text()) } catch (e) { root.widgetPos = {} } }
    }
    function placeWidget(id, fx, fy) {
        const p = Object.assign({}, root.widgetPos)
        if (fx < 0) delete p[id]; else p[id] = { x: fx, y: fy }
        root.widgetPos = p
        widgetPosFile.setText(JSON.stringify(p))
    }
    // each widget's size: small, medium or large (right-click a widget, or Settings > Desktop widgets)
    property var widgetSizes: ({})
    FileView {
        id: widgetSizesFile
        path: root.conf + "/widget-sizes.json"; printErrors: false; watchChanges: true
        onFileChanged: reload()
        onLoaded: { try { root.widgetSizes = JSON.parse(text()) } catch (e) { root.widgetSizes = {} } }
    }
    function widgetSize(id) {
        const v = root.widgetSizes[id]
        return v === "s" || v === "m" || v === "l" ? v : (Sz.DEFAULT[id] || "m")
    }
    function setWidgetSize(id, v) {
        const p = Object.assign({}, root.widgetSizes)
        p[id] = v
        root.widgetSizes = p
        widgetSizesFile.setText(JSON.stringify(p, null, 1) + "\n")
    }
    function desktopMenuItems() {
        return [
            { label: tr("m_theme"), icon: Ic.I.palette, run: () => root.toggleThemes() },
            { label: tr("m_widgets"), icon: Ic.I.grid, run: () => Quickshell.execDetached(["udaya-settings", "--page", "widgets"]) },
            { label: tr("m_display"), icon: Ic.I.bright, run: () => Quickshell.execDetached(["udaya-settings", "--page", "display"]) },
            { sep: true },
            { label: tr("d_settings"), icon: Ic.I.gear, run: () => Quickshell.execDetached(["udaya-settings"]) }
        ]
    }

    // recent files ("Jump back in")
    property var recent: []
    FileView {
        path: root.home + "/.local/share/recently-used.xbel"
        watchChanges: true; printErrors: false
        onFileChanged: reload()
        onLoaded: {
            const re = /<bookmark href="(file:\/\/[^"]+)"[^>]*modified="([^"]+)"/g
            const found = []
            let m
            const t = text()
            while ((m = re.exec(t)) !== null) found.push({ url: m[1], when: m[2] })
            found.sort((a, b) => b.when.localeCompare(a.when))
            const out = [], seen = {}
            for (const f of found) {
                if (seen[f.url]) continue
                seen[f.url] = true
                const name = decodeURIComponent(f.url.split("/").pop())
                const dot = name.lastIndexOf(".")
                if (dot <= 0) continue
                out.push({ name: name, url: f.url, ext: name.slice(dot + 1).toLowerCase() })
                if (out.length >= 4) break
            }
            root.recent = out
        }
    }

    // open windows (Wayland foreign-toplevel list: works on any wlroots-style compositor)
    readonly property var toplevels: ToplevelManager.toplevels.values
    // the screensaver's own windows are never shown as an app (dock, switcher, top bar)
    readonly property var hiddenApps: ["org.udaya.screensaver"]
    readonly property var windows: toplevels.map((t, i) => ({
        id: String(i), title: t.title, app: t.appId, desktop: t.appId,
        active: t.activated && !minimizedOf(t), minimized: t.minimized === true || !!minimizedOf(t)
    })).filter(w => hiddenApps.indexOf(w.app) < 0)
    function windowAction(id, what) {
        const t = toplevels[parseInt(id)]
        if (!t) return
        const m = minimizedOf(t)
        if (what === "minimize") { if (!m) winMinimize(); return }
        if (m) { restoreWin(m.address); return }
        const sg = stageGroupOf(t)
        if (sg) { stageRun(["bring", sg.key]); return }
        t.activate()
        raiseLater.restart()                  // and in front of the others, like a Mac
    }
    Timer { id: raiseLater; interval: 60; onTriggered: Hyprland.dispatch("alterzorder top") }

    // ---- close / minimise / maximise for the window in front -----------------------
    // Hyprland has no title bars and no "minimised" state: minimised windows wait
    // in a hidden workspace ("special:minimized") until you bring them back from
    // the dock or the top bar. The keys still work: Super+W, Super+M, Super+F.
    readonly property var activeWin: ToplevelManager.activeToplevel
    // the window in front is really full screen (no bar, no dock): only then the top bar carries its buttons
    property bool activeFull: false
    property bool filmOn: false
    // every window has its own title bar with the buttons (hyprbars); without it
    // the top bar shows them for the window in front
    readonly property bool titlebars: Quickshell.env("UDAYA_TITLEBARS") === "1"
    property var minimized: []               // [{ address, title, cls }]
    function minimizedOf(t) { return t ? minimized.find(m => m.title === t.title && m.cls === t.appId) || null : null }
    readonly property bool hasWin: activeWin !== null && activeWin !== undefined && !minimizedOf(activeWin)
    function winClose() { sh("/usr/lib/udaya/close-window active") }
    function winMinimize() { Hyprland.dispatch("movetoworkspacesilent special:minimized"); minTimer.restart() }
    // the green button, like a Mac's: the window takes the whole screen; the top bar and
    // the dock hide, and slide back when the pointer touches the top or bottom edge
    // The app itself is told it is only maximised (client state 1), so apps that draw their own
    // buttons (Firefox, Chrome, GNOME apps) keep minimise / maximise / close, like a Mac's
    // full-screen window shows them when you point at the top.
    function winMaximize() { fullToggle.running = false; fullToggle.running = true }
    Process {
        id: fullToggle
        command: ["hyprctl", "activewindow", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const w = JSON.parse(text)
                    Hyprland.dispatch(w.fullscreen ? "fullscreenstate 0 0" : "fullscreenstate 1 1")
                } catch (e) {}
            }
        }
    }
    // an app's own green/maximise button asks to be maximised: make that full screen too
    Process {
        id: maxProbe
        command: ["hyprctl", "activewindow", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const w = JSON.parse(text)
                    // 1 = maximised (fills the space between bar and dock); 2 = full screen
                    root.activeFull = w.fullscreen === 2
                    // a film or game in real full screen (not a maximised app, not the screensaver)
                    root.filmOn = w.fullscreen === 2 && w.class !== "org.udaya.screensaver"
                } catch (e) {}
            }
        }
    }
    function restoreWin(addr) {
        const ws = Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : 1
        Hyprland.dispatch("movetoworkspace " + ws + ",address:" + addr)
        Hyprland.dispatch("focuswindow address:" + addr)
        Hyprland.dispatch("alterzorder top,address:" + addr)
        minTimer.restart()
    }
    Process {
        id: minProbe
        command: ["hyprctl", "clients", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.minimized = JSON.parse(text).filter(c => c.workspace && c.workspace.name === "special:minimized")
                        .map(c => ({ address: c.address, title: c.title, cls: c["class"] }))
                } catch (e) { root.minimized = [] }
            }
        }
    }
    Timer { id: minTimer; interval: 250; onTriggered: minProbe.running = true }
    Timer { id: shotDelay; interval: 450; onTriggered: Quickshell.execDetached(["/usr/lib/udaya/screenshot", "area"]) }
    // Keep floating windows on screen (was /usr/lib/udaya/fit-windows, a Python program started
    // twice for every new window, right when the app itself is starting: now done here, no
    // new process). A window bigger than the space between the top bar and the dock, or off
    // the screen, is made to fit and centred.
    Timer { id: fitTimer; interval: 40; onTriggered: { Hyprland.refreshToplevels(); Hyprland.refreshMonitors(); fitNow.restart(); fitAgain.restart() } }
    Timer { id: fitNow; interval: 30; onTriggered: root.fitWindows() }
    Timer { id: fitAgain; interval: 1300; onTriggered: { Hyprland.refreshToplevels(); fitNow.restart() } }
    function fitWindows() {
        const bar = root.titlebars ? 30 : 0
        const mons = {}
        for (const m of Hyprland.monitors.values) {
            const o = m.lastIpcObject; if (!o || !o.width) continue
            const sc = o.scale || 1
            let w = o.width / sc, h = o.height / sc
            if ((o.transform || 0) % 2) { const t = w; w = h; h = t }
            const r = o.reserved || [0, 0, 0, 0]
            const b = Math.max(r[3] || 0, 96)
            mons[o.id] = [o.x + r[0], o.y + r[1] + bar, w - r[0] - r[2], h - r[1] - b - bar]
        }
        const cmds = []
        for (const t of Hyprland.toplevels.values) {
            const c = t.lastIpcObject
            if (!c || !c.floating || c.fullscreen || c.pinned || c.mapped === false) continue
            if (c.workspace && String(c.workspace.name || "").indexOf("special") === 0) continue
            const a = mons[c.monitor]; if (!a || !c.at || !c.size) continue
            const [ax, ay, aw, ah] = a, [x, y] = c.at, [w, h] = c.size
            const big = w > aw || h > ah
            const off = x < ax - 4 || y < ay - 4 || x + w > ax + aw + 4 || y + h > ay + ah + 4
            if (!big && !off) continue
            const nw = Math.round(Math.min(w, aw * 0.94)), nh = Math.round(Math.min(h, ah * 0.94))
            const nx = Math.round(ax + (aw - nw) / 2), ny = Math.round(ay + (ah - nh) / 2)
            if (big) cmds.push("resizewindowpixel exact " + nw + " " + nh + ",address:" + c.address)
            cmds.push("movewindowpixel exact " + nx + " " + ny + ",address:" + c.address)
        }
        for (const cmd of cmds) Hyprland.dispatch(cmd)
    }
    Connections {
        target: Hyprland
        function onRawEvent(ev) {
            if (["movewindow", "movewindowv2", "closewindow", "openwindow", "activespecial"].indexOf(ev.name) >= 0) minTimer.restart()
            // Stage Manager: a new window takes the middle; a closed one is replaced from the strip
            if (root.stage) {
                if (ev.name === "openwindow" || ev.name === "workspace" || ev.name === "workspacev2") stageTidyLater.restart()
                else if (ev.name === "closewindow") stageRefillLater.restart()
                else if (ev.name === "activespecial" && ev.data.indexOf("special:stage") === 0) Hyprland.dispatch("togglespecialworkspace stage")
            }
            if (ev.name === "activewindowv2") { maxProbe.running = false; maxProbe.running = true }
            if (ev.name === "fullscreen") {
                Hyprland.refreshWorkspaces()
                maxProbe.running = false; maxProbe.running = true
            }
            // windows bigger than the screen (small laptops, a new monitor) are made to fit
            if (["openwindow", "monitoradded", "monitoraddedv2", "monitorremoved", "changefloatingmode", "configreloaded", "fullscreen"].indexOf(ev.name) >= 0) fitTimer.restart()
            // a screen plugged in or out: use it the way the user chose (Settings > Display, Super+P)
            if (ev.name === "monitoradded" || ev.name === "monitorremoved") {
                root.screensJustAdded = ev.name === "monitoradded"
                screensApply.running = false; screensApply.running = true
            }
        }
    }
    Component.onCompleted: { probe.running = true; minTimer.start(); loginLockProbe.running = true; iconMapLater.start(); ctlProbe.running = true }
    // no disk encryption: the session starts locked (once; not again if the shell restarts)
    Process {
        id: loginLockProbe
        command: ["sh", "-c", "[ -e /etc/udaya/lock-at-login ] && [ ! -e \"$XDG_RUNTIME_DIR/udaya-unlocked\" ] && echo lock"]
        stdout: StdioCollector { onStreamFinished: if (text.trim() === "lock") root.lockNow() }
    }

    // workspaces 1..5 (more when used), from Hyprland
    readonly property var workspaces: {
        const ws = Hyprland.workspaces.values.filter(w => w.id > 0)
        const focused = Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : 1
        let max = 5
        for (const w of ws) max = Math.max(max, w.id)
        const out = []
        for (let i = 1; i <= Math.min(max, 9); i++) {
            const w = ws.find(x => x.id === i)
            out.push({ id: i, active: i === focused,
                       occupied: !!w && (w.toplevels ? w.toplevels.values.length > 0 : true) })
        }
        return out
    }
    function goWorkspace(id) { Hyprland.dispatch("workspace " + id) }

    // the dock: on unless switched off (Tile mode = bar only, like Omarchy)
    property bool showDock: true
    FileView {
        path: root.conf + "/dock"; watchChanges: true; printErrors: false
        onLoaded: root.showDock = text().trim() !== "0"; onLoadFailed: root.showDock = true; onFileChanged: reload()
    }

    // tray icons of running apps
    // Wi-Fi, Bluetooth and typing helpers run in the background but the bar
    // already shows Wi-Fi, Bluetooth and the keyboard language: no copies in the tray
    readonly property var trayHidden: /^(nm-applet|network|blueman|fcitx|org\.fcitx|Fcitx)/i
    readonly property var trayItems: SystemTray.items.values.filter(i => !trayHidden.test(i.id || "") && !trayHidden.test(i.title || ""))
    readonly property var tray: trayItems.map(i => ({ icon: i.icon, title: i.tooltipTitle || i.title }))
    function trayClick(i, button, x, y, win) {
        const it = trayItems[i]
        if (!it) return
        if (button === 2 && it.hasMenu) it.display(win, x, y)
        else if (button === 3) it.secondaryActivate()
        else if (it.onlyMenu && it.hasMenu) it.display(win, x, y)
        else it.activate()
    }

    // on-screen display: the volume and brightness keys call org.udaya.Osd
    // /org/kde/osdService, which org.udaya.Shell answers into ~/.cache/udaya/osd.json
    FileView {
        id: osdFile
        path: root.home + "/.cache/udaya/osd.json"
        watchChanges: true; printErrors: false
        property real lastT: 0
        onFileChanged: reload()
        onLoaded: {
            try {
                const e = JSON.parse(text())
                if (e.t <= lastT) return
                const fresh = lastT > 0 || (Date.now() / 1000 - e.t) < 6
                lastT = e.t
                if (fresh) osdView.show(e.kind, e.value, e.text)
                if (e.kind === "brightness" && e.value >= 0) root.brightness = e.value / 100
            } catch (err) { }
        }
    }

    // Safety net: if a watched file was missing at start (so it isn't watched),
    // or a writer replaced it, read it again now and then
    Timer {
        interval: 2000; running: true; repeat: true
        onTriggered: osdFile.reload()
    }

    // ---- system state for the Control Center ------------------------------------
    PwObjectTracker { objects: [Pipewire.defaultAudioSink] }
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property real volume: sink && sink.audio ? sink.audio.volume : 0
    readonly property bool muted: sink && sink.audio ? sink.audio.muted : false

    readonly property var bat: UPower.displayDevice
    readonly property int battery: bat && bat.isLaptopBattery ? Math.round(bat.percentage > 1 ? bat.percentage : bat.percentage * 100) : -1
    readonly property bool charging: bat ? bat.state === UPowerDeviceState.Charging || bat.state === UPowerDeviceState.FullyCharged : false

    readonly property var player: Mpris.players.values.length ? Mpris.players.values[0] : null
    readonly property var media: player ? { title: player.trackTitle || player.identity, artist: player.trackArtist || player.identity,
                                            playing: player.isPlaying, art: player.trackArtUrl || "" } : null

    property bool wifi: true
    property string network: ""
    property bool bluetooth: false
    property real brightness: -1
    property bool flight: false
    property bool warm: false
    property bool silent: false
    property string mode: "everyday"
    FileView { path: root.conf + "/silent"; watchChanges: true; printErrors: false; onLoaded: root.silent = text().trim() === "1"; onFileChanged: reload() }
    // Settings > Notifications: apps you turned off, and how long a notification stays
    property var mutedApps: []
    property int noteTime: 6000
    FileView { path: root.conf + "/notify-muted"; watchChanges: true; printErrors: false; onFileChanged: reload()
               onLoaded: root.mutedApps = text().split("\n").map(x => x.trim()).filter(x => x); onLoadFailed: root.mutedApps = [] }
    FileView { path: root.conf + "/notify-time"; watchChanges: true; printErrors: false; onFileChanged: reload()
               onLoaded: root.noteTime = parseInt(text()) >= 0 ? parseInt(text()) : 6000 }
    // apps that have sent notifications, for that list in Settings
    FileView { id: notifyApps; path: root.conf + "/notify-apps"; printErrors: false; blockLoading: true }
    function rememberApp(app) {
        if (!app) return
        const known = (notifyApps.text() || "").split("\n").filter(x => x)
        if (known.indexOf(app) >= 0) return
        notifyApps.setText(known.concat([app]).join("\n") + "\n")
    }
    // Settings > Battery and power > battery percentage; Settings > Privacy > recent files
    property bool batteryPercent: true
    FileView { path: root.conf + "/battery-percent"; watchChanges: true; printErrors: false; onFileChanged: reload()
               onLoaded: root.batteryPercent = text().trim() !== "0" }
    property bool keepRecent: true
    FileView { path: root.conf + "/recent"; watchChanges: true; printErrors: false; onFileChanged: reload()
               onLoaded: root.keepRecent = text().trim() !== "0"; onLoadFailed: root.keepRecent = true }
    FileView { path: root.conf + "/mode"; printErrors: false; onLoaded: root.mode = text().trim() || "everyday" }
    // warm light comes back after a restart or a new login
    FileView { path: root.conf + "/warm"; printErrors: false; onLoaded: { if (text().trim() === "1") root.setWarm(true) } }

    // Wi-Fi, the network, brightness, flight mode: quick (nmcli), asked as soon as the desktop
    // starts and again the moment NetworkManager reports a change (nmcli monitor below)
    Process {
        id: probe
        command: ["sh", "-c",
            // one line per answer, even when a tool is missing
            "echo \"$(nmcli -t -f WIFI g 2>/dev/null | head -n1)\"; " +
            "echo \"$(nmcli -t -f NAME,TYPE c show --active 2>/dev/null | grep -v ':loopback' | head -n1 | cut -d: -f1)\"; " +
            "echo \"$(brightnessctl -m 2>/dev/null | head -n1 | cut -d, -f4)\"; " +
            "nmcli -t -f WWAN,WIFI radio 2>/dev/null | grep -qx 'disabled:disabled' && echo air-on || echo air-off"]
        stdout: StdioCollector {
            onStreamFinished: {
                const l = text.split("\n")
                if (!wifiHold.running) root.wifi = (l[0] || "").trim() === "enabled"
                root.network = (l[1] || "").trim()
                const b = parseInt((l[2] || "").replace("%", ""))
                root.brightness = isNaN(b) ? -1 : b / 100
                root.flight = (l[3] || "").trim() === "air-on"
                root.netKnown = true
            }
        }
        onRunningChanged: if (!running) btProbe.running = true
    }
    // until the first answer, the top bar doesn't say "no Wi-Fi"
    property bool netKnown: false
    // Bluetooth on or off, read straight from the system bus (bluetoothctl takes seconds to start)
    Process {
        id: btProbe
        command: ["sh", "-c", "a=$(ls /sys/class/bluetooth/ 2>/dev/null | grep -m1 '^hci[0-9]*$'); [ -n \"$a\" ] && " +
                  "timeout 2 busctl get-property org.bluez /org/bluez/$a org.bluez.Adapter1 Powered 2>/dev/null"]
        stdout: StdioCollector { onStreamFinished: if (!root.btBusy && !btHold.running) root.bluetooth = text.indexOf("true") >= 0 }
    }
    // Bluetooth turned on or off anywhere (Settings, a key, another app): BlueZ says so on the
    // system bus, and the Control Center follows at once instead of at the next check
    Process {
        id: btWatch
        command: ["dbus-monitor", "--system", "type='signal',sender='org.bluez',interface='org.freedesktop.DBus.Properties',member='PropertiesChanged'"]
        running: true
        stdout: SplitParser { onRead: (l) => { if (l.indexOf("Powered") >= 0 || l.indexOf("Adapter1") >= 0) btSoon.restart() } }
        onExited: btWatchAgain.restart()
    }
    Timer { id: btWatchAgain; interval: 5000; onTriggered: btWatch.running = true }
    Timer { id: btSoon; interval: 150; onTriggered: { btProbe.running = false; btProbe.running = true } }
    Process {
        id: netWatch
        command: ["nmcli", "monitor"]
        running: true
        stdout: SplitParser { onRead: netLater.restart() }
        onExited: netWatchAgain.restart()
    }
    Timer { id: netWatchAgain; interval: 5000; onTriggered: netWatch.running = true }
    Timer { id: netLater; interval: 250; onTriggered: probe.running = true }
    Timer {
        interval: ccWin.visible ? 3000 : 20000; running: true; repeat: true
        onTriggered: probe.running = true
    }
    function reprobe() { probeLater.restart() }
    Timer { id: probeLater; interval: 1200; onTriggered: probe.running = true }

    // ---- acting on the Control Center -------------------------------------------
    function setBrightness(v) {
        root.brightness = v
        brightLater.restart()
    }
    Timer { id: brightLater; interval: 120; onTriggered: root.sh("brightnessctl -q set " + Math.round(root.brightness * 100) + "%") }
    function setVolume(v) {
        if (sink && sink.audio) { sink.audio.muted = false; sink.audio.volume = v }
    }
    function setWarm(on) {
        root.warm = on
        saveFlag("warm", on ? 1 : 0)
        sh("pkill -x hyprsunset; " + (on ? "command -v hyprsunset >/dev/null && setsid hyprsunset -t 3600 >/dev/null 2>&1 &" : "true"))
    }
    function setSilent(on) { root.silent = on; saveFlag("silent", on ? 1 : 0) }
    function setLite(on) {
        root.userLite = on; saveFlag("lite", on ? 1 : 0)
        // the windows too: no animations, blur or shadows when Lite is on
        sh(on ? "hyprctl --batch 'keyword animations:enabled 0; keyword decoration:blur:enabled 0; keyword decoration:shadow:enabled 0' >/dev/null"
              : "hyprctl reload >/dev/null")
    }
    // The switch shows the new state straight away and keeps it while Bluetooth is being
    // switched (it can take a second or two); then the real state is read back.
    property bool btBusy: false
    property var btWant: null          // tapped again while it was still switching: do this next
    function setBluetooth(on) {
        root.bluetooth = on
        if (btBusy) { btWant = on; return }
        btBusy = true
        btSwitch.command = ["/usr/lib/udaya/bluetooth-power", on ? "on" : "off"]
        btSwitch.running = true
    }
    Process {
        id: btSwitch
        onExited: {
            root.btBusy = false
            if (root.btWant !== null) { const w = root.btWant; root.btWant = null; root.setBluetooth(w); return }
            btHold.restart()
            probe.running = true
        }
    }
    // BlueZ can still report the old state for a moment after switching: the switch keeps the
    // person's choice meanwhile (it flipped back, then on again a second later), then reads it
    Timer { id: btHold; interval: 2000; onTriggered: { btProbe.running = false; btProbe.running = true } }
    // the switch shows the new state at once and holds it while NetworkManager catches up
    // (a check in between used to flip it back for a moment: it looked slow)
    function setWifi(on) { root.wifi = on; wifiHold.restart(); sh("nmcli radio wifi " + (on ? "on" : "off")); reprobe() }
    Timer { id: wifiHold; interval: 2500; onTriggered: reprobe() }
    // Wi-Fi switched or joined anywhere (Settings, a key): NetworkManager says so, and the
    // Control Center follows at once
    Process {
        id: nmWatch
        command: ["nmcli", "monitor"]
        running: true
        stdout: SplitParser { onRead: (_l) => nmSoon.restart() }
        onExited: nmWatchAgain.restart()
    }
    Timer { id: nmWatchAgain; interval: 5000; onTriggered: nmWatch.running = true }
    Timer { id: nmSoon; interval: 300; onTriggered: if (!wifiHold.running) probe.running = true }
    function setFlight(on) {
        root.flight = on
        sh(on ? "nmcli radio all off; rfkill block bluetooth" : "nmcli radio all on; rfkill unblock bluetooth")
        reprobe()
    }
    // ---- Control Center controls (controls.js): what is on, what a click does ---------------
    property var ccLayout: Ctl.DEFAULT
    property var ccBar: []
    FileView {
        id: ccFile
        path: root.conf + "/control-center.json"; printErrors: false; watchChanges: true; onFileChanged: reload()
        onLoaded: {
            try {
                const j = JSON.parse(text())
                const ok = (j.cc || []).filter(t => t && Ctl.BY[t.id] && Ctl.BY[t.id].sizes.indexOf(t.size) >= 0)
                root.ccLayout = ok
                root.ccBar = (j.bar || []).filter(b => Ctl.BY[b])
            } catch (e) { root.ccLayout = Ctl.DEFAULT; root.ccBar = [] }
        }
        onLoadFailed: { root.ccLayout = Ctl.DEFAULT; root.ccBar = [] }
    }
    function layoutHas(id) { return root.ccLayout.some(t => t.id === id) || root.ccBar.indexOf(id) >= 0 }
    function saveCc(items, barIds) {
        root.ccLayout = items; root.ccBar = barIds
        ccFile.setText(JSON.stringify({ cc: items, bar: barIds }, null, 1) + "\n")
    }
    property bool hotspot: false
    property bool vpnOn: false
    property bool micMuted: false
    property int kbdLight: -1               // -1: no keyboard light
    property bool zoomOn: false
    property bool invertOn: false
    property bool keepAwake: false
    property string powerNow: ""
    Process {
        id: ctlProbe
        command: ["sh", "-c",
            "a=$(nmcli -t -f NAME,TYPE con show --active 2>/dev/null); " +
            "echo \"$a\" | grep -q '^Hotspot:' && echo hotspot; " +
            "echo \"$a\" | grep -qE ':(vpn|wireguard)$' && echo vpn; " +
            "timeout 2 wpctl get-volume @DEFAULT_AUDIO_SOURCE@ 2>/dev/null | grep -q MUTED && echo micmuted; " +
            "k=$(brightnessctl -l -c leds 2>/dev/null | sed -n \"s/^Device '\\(.*kbd_backlight[^']*\\)'.*/\\1/p\" | head -n1); " +
            "[ -n \"$k\" ] && echo kbd=$(brightnessctl -d \"$k\" get 2>/dev/null); " +
            "echo power=$(cat /etc/udaya/power-mode 2>/dev/null)"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.hotspot = text.indexOf("hotspot") >= 0
                root.vpnOn = /^vpn$/m.test(text)
                root.micMuted = text.indexOf("micmuted") >= 0
                const k = /^kbd=(\d+)/m.exec(text); root.kbdLight = k ? parseInt(k[1]) : -1
                const pm = /^power=(\S*)/m.exec(text); root.powerNow = pm ? pm[1] : ""
            }
        }
    }
    Timer { interval: ccWin.visible ? 3000 : 30000; running: true; repeat: true; triggeredOnStart: true; onTriggered: ctlProbe.running = true }
    readonly property var ctlStates: {
        const on = (b) => b ? root.tr("cc_on") : root.tr("cc_off")
        const conn = root.btDevs.filter(d => d.connected && d.battery >= 0)
        return {
            wifi: { on: root.wifi && !root.flight, sub: root.flight ? root.tr("cc_flightmode") : (root.wifi ? (root.network || root.tr("cc_notconn")) : root.tr("cc_off")) },
            bt: { on: root.bluetooth && !root.flight, sub: on(root.bluetooth && !root.flight) },
            flight: { on: root.flight, sub: on(root.flight) },
            hotspot: { on: root.hotspot, sub: on(root.hotspot) },
            vpn: { on: root.vpnOn, sub: root.vpnOn ? root.tr("cc_on") : root.tr("ctl_vpn_off") },
            night: { on: root.warm, sub: on(root.warm) },
            dark: { on: !(root.theme && root.theme.dark === false), sub: root.theme && root.theme.dark === false ? root.tr("ctl_light") : root.tr("ctl_darkon") },
            lite: { on: root.userLite, sub: on(root.userLite) },
            keyb: { on: root.kbdLight > 0, sub: root.kbdLight < 0 ? root.tr("ctl_none") : on(root.kbdLight > 0), hidden: root.kbdLight < 0 },
            mic: { on: root.micMuted, sub: root.micMuted ? root.tr("ctl_muted") : root.tr("cc_on") },
            btbatt: { on: conn.length > 0, sub: conn.length ? conn.map(d => d.name.split(" ")[0] + " " + d.battery + "%").join(" · ") : root.tr("ctl_nodev") },
            focus: { on: root.silent, sub: root.silent ? root.tr("cc_dnd") : root.tr("cc_off") },
            power: { on: root.powerNow === "saver", sub: root.tr("ctl_pm_" + (root.powerNow || "balanced")) },
            awake: { on: root.keepAwake, sub: on(root.keepAwake) },
            stage: { on: root.stage, sub: on(root.stage) },
            batt: { on: root.charging, sub: root.battery >= 0 ? root.battery + "%" + (root.charging ? " ⚡" : "") : root.tr("ctl_none"), hidden: root.battery < 0 },
            zoom: { on: root.zoomOn, sub: on(root.zoomOn) },
            invert: { on: root.invertOn, sub: on(root.invertOn) }
        }
    }
    // a click on a control (in the Control Center or the menu bar)
    function controlHit(id) {
        const run = (c) => Quickshell.execDetached(["sh", "-c", c])
        const shut = () => { if (ccWin.visible) root.closeCc() }
        switch (id) {
        case "wifi": toggle("wifi"); break
        case "bt": toggle("bluetooth"); break
        case "flight": toggle("flight"); break
        case "focus": toggle("silent"); break
        case "night": toggle("warm"); break
        case "lite": toggle("lite"); break
        case "stage": toggle("stage"); break
        case "dark": action("dark"); break
        case "shot": action("screenshot"); break
        case "rec": action("record"); break
        case "calc": action("calculator"); break
        case "lock": shut(); root.lockNow(); break
        case "users": shut(); action("switchuser"); break
        case "music": if (root.player) root.player.togglePlaying(); break
        case "sound": action("menu:sound"); break
        case "bright": break
        case "btbatt": action("menu:bluetooth"); break
        case "batt": shut(); Quickshell.execDetached(["udaya-settings", "--page", "power"]); break
        case "text": shut(); Quickshell.execDetached(["udaya-settings", "--page", "a11y"]); break
        case "wall": run("udaya-theme bg next"); break
        case "hotspot":
            root.hotspot = !root.hotspot
            run(root.hotspot
                ? "nmcli device wifi hotspot con-name Hotspot ssid \"Udaya-$(hostname)\" >/dev/null 2>&1 && " +
                  "notify-send -a Hotspot -i network-wireless \"$(nmcli -s -g 802-11-wireless.ssid connection show Hotspot)\" " +
                  "\"Password: $(nmcli -s -g 802-11-wireless-security.psk connection show Hotspot)\" " +
                  "|| notify-send -a Hotspot 'Hotspot could not start' 'Wi-Fi must be on, and some Wi-Fi cards can do only one thing at a time.'"
                : "nmcli connection down Hotspot")
            ctlLater.restart(); break
        case "vpn":
            run("v=$(nmcli -t -f NAME,TYPE con show --active | grep -E ':(vpn|wireguard)$' | head -n1 | cut -d: -f1); " +
                "if [ -n \"$v\" ]; then nmcli connection down \"$v\"; else " +
                "w=$(nmcli -t -f NAME,TYPE con show | grep -E ':(vpn|wireguard)$' | head -n1 | cut -d: -f1); " +
                "if [ -n \"$w\" ]; then nmcli connection up \"$w\"; else udaya-settings --page wifi; fi; fi")
            ctlLater.restart(); break
        case "keyb":
            run("k=$(brightnessctl -l -c leds | sed -n \"s/^Device '\\(.*kbd_backlight[^']*\\)'.*/\\1/p\" | head -n1); " +
                "[ -n \"$k\" ] || exit 0; m=$(brightnessctl -d \"$k\" max); c=$(brightnessctl -d \"$k\" get); " +
                "if [ \"$c\" -ge \"$m\" ]; then brightnessctl -d \"$k\" set 0; elif [ \"$c\" -eq 0 ]; then brightnessctl -d \"$k\" set 50%; else brightnessctl -d \"$k\" set 100%; fi")
            ctlLater.restart(); break
        case "mic": root.micMuted = !root.micMuted; run("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"); break
        case "timer": case "stopwatch": case "alarm":
            shut(); run("udaya-clocks"); break
        case "picker":
            shut(); run("sleep 0.4; /usr/lib/udaya/colour-pick"); break
        case "camera": shut(); run("udaya-camera"); break
        case "power":
            const next = { saver: "balanced", balanced: "performance", performance: "saver" }[root.powerNow || "balanced"]
            root.powerNow = next
            run("pkexec /usr/lib/udaya/power-mode " + next); break
        case "awake":
            root.keepAwake = !root.keepAwake
            Hyprland.dispatch(root.keepAwake ? "exec notify-send -a 'Keep Awake' 'Your screen stays on' 'Until you turn Keep Awake off'" : "exec true")
            break
        case "zoom":
            root.zoomOn = !root.zoomOn
            Quickshell.execDetached(["hyprctl", "keyword", "cursor:zoom_factor", root.zoomOn ? "2" : "1"]); break
        case "invert":
            root.invertOn = !root.invertOn
            Quickshell.execDetached(["hyprctl", "keyword", "decoration:screen_shader", root.invertOn ? "/usr/share/udaya/shaders/invert.frag" : "[[EMPTY]]"]); break
        case "reader":
            run("t=$(wl-paste -p -n 2>/dev/null || wl-paste -n 2>/dev/null); [ -n \"$t\" ] && { pkill -x espeak-ng; printf '%s' \"$t\" | espeak-ng -s 160; } " +
                "|| notify-send -a 'Read Aloud' 'Select some text first' 'Read Aloud reads what you selected.'"); break
        case "note": shut(); root.toggleNotes(); break
        case "files": shut(); Quickshell.execDetached(["udaya-files"]); break
        }
    }
    Timer { id: ctlLater; interval: 2500; onTriggered: ctlProbe.running = true }

    function toggle(what) {
        if (what === "mute") { if (sink && sink.audio) sink.audio.muted = !sink.audio.muted; return }   // not part of a mode
        switch (what) {
        case "wifi": setWifi(!wifi); break
        case "bluetooth": setBluetooth(!bluetooth); break
        case "silent": setSilent(!silent); break
        case "warm": setWarm(!warm); break
        case "flight": setFlight(!flight); break
        case "lite": setLite(!userLite); break
        case "stage": setStage(!stage); return
        }
        mode = "custom"; saveFlag("mode", "custom")
    }
    // A mode sets several things at once
    function applyMode(m) {
        const P = {
            everyday: { silent: false, warm: false, lite: false, profile: "balanced" },
            focus: { silent: true, warm: false, profile: "balanced" },
            study: { silent: true, warm: true, profile: "balanced" },
            movie: { silent: true, warm: false, lite: false, bright: 0.95, vol: 0.8, profile: "performance" },
            saver: { silent: false, warm: false, lite: true, bt: false, bright: 0.35, profile: "power-saver" },
            sleep: { silent: true, warm: true, bright: 0.12, vol: 0.1, profile: "power-saver" }
        }[m]
        if (!P) return
        if (P.silent !== undefined) setSilent(P.silent)
        if (P.warm !== undefined) setWarm(P.warm)
        if (P.lite !== undefined) setLite(P.lite)
        if (P.bt === false && bluetooth) setBluetooth(false)
        if (P.bright !== undefined && brightness >= 0) setBrightness(P.bright)
        if (P.vol !== undefined) setVolume(P.vol)
        sh("pkexec /usr/lib/udaya/power-mode " + ({ "power-saver": "saver" }[P.profile] || P.profile))
        mode = m; saveFlag("mode", m)
    }
    function action(what) {
        // Switch user, like a Mac: this screen locks, your apps keep running, and the
        // other person's screen (or the login screen) opens on a screen of its own
        if (what.indexOf("switchuser") === 0) {
            root.lockNow()
            Quickshell.execDetached(["sh", "-c", "sleep 0.6; SHELL=/bin/sh pkexec /usr/lib/udaya/switch-user \"$0\"", what.indexOf(":") > 0 ? what.split(":")[1] : ""])
            return
        }
        switch (what) {
        case "lock": root.lockNow(); break
        case "settings": Quickshell.execDetached(["udaya-settings"]); break
        case "network": Quickshell.execDetached(["udaya-settings", "--page", "wifi"]); break
        case "bluetooth": Quickshell.execDetached(["udaya-settings", "--page", "bluetooth"]); break
        case "sound": Quickshell.execDetached(["udaya-settings", "--page", "sound"]); break
        case "themes": root.toggleThemes(); break
        case "screens": root.openScreens(); break
        case "screenshot": shotDelay.restart(); break       // after the panel has gone
        case "logout": Hyprland.dispatch("exit"); break

        case "record": Quickshell.execDetached(["/usr/lib/udaya/screen-record"]); if (ccWin.visible) root.closeCc(); break
        case "calculator": Quickshell.execDetached(["sh", "-c", "udaya-calculator || gnome-calculator || galculator || kcalc"]); if (ccWin.visible) root.closeCc(); break
        case "dark": root.setDark(!root.darkNow); break
        case "settings-cc": Quickshell.execDetached(["udaya-settings", "--page", "dock"]); if (ccWin.visible) root.closeCc(); break
        case "menu:wifi": case "menu:bluetooth": case "menu:sound":
            if (ccWin.visible) root.closeCc()
            root.openMenu(what.slice(5), -1); break
        case "about": Quickshell.execDetached(["udaya-settings", "--page", "about"]); break
        case "store": Quickshell.execDetached(["udaya-store"]); break
        case "sleep": root.lockNow(); sh("sleep 1; systemctl suspend"); break
        case "restart": case "off": root.startCount(what); break
        case "restart-now": sh("systemctl reboot"); break
        case "off-now": sh("systemctl poweroff"); break
        }
    }
    function intent(what) {
        if (what.indexOf("mode:") === 0) { applyMode(what.slice(5)); return }
        if (what.indexOf("copy:") === 0) { Quickshell.execDetached(["wl-copy", what.slice(5)]); return }
        if (what.indexOf("reveal:") === 0) { Quickshell.execDetached(["udaya-files", "--select", decodeURIComponent(what.slice(7).replace("file://", ""))]); return }
        switch (what) {
        case "wifi": action("network"); break
        case "bluetooth": action("bluetooth"); break
        case "screenshot": Quickshell.execDetached(["/usr/lib/udaya/screenshot", "area"]); break
        case "music": {
            const p = apps.find(a => a.cats.indexOf("Player") >= 0 || a.cats.indexOf("Audio") >= 0)
            if (p) launch(p.id); break
        }
        case "theme-next": root.toggleThemes(); break
        case "sound": action("sound"); break
        case "settings": action("settings"); break
        case "safety": Quickshell.execDetached(["udaya-settings", "--page", "safety"]); break
        case "updates": Quickshell.execDetached(["udaya-store", "--updates"]); break
        case "store": Quickshell.execDetached(["udaya-store"]); break
        }
    }

    // ---- notifications ------------------------------------------------------------
    property var toastItems: []
    property var notes: ({})
    NotificationServer {
        id: notifServer
        keepOnReload: false
        bodySupported: true
        actionsSupported: true
        imageSupported: true
        onNotification: (n) => {
            n.tracked = true
            root.notes[n.id] = n
            const critical = n.urgency === NotificationUrgency.Critical
            root.rememberApp(n.appName)
            const icon = n.image || (n.appIcon ? (n.appIcon.indexOf("/") === 0 ? "file://" + n.appIcon : Quickshell.iconPath(n.appIcon, true))
                                                 : root.appIconFor(n.appName))
            const item = { key: n.id, app: n.appName, summary: n.summary, body: n.body, iconUrl: icon, urgent: critical, time: new Date() }
            // the Notification Centre keeps it (muted apps' too, like a Mac's), newest first
            if (root.mutedApps.indexOf(n.appName) < 0 || critical)
                root.history = [item].concat(root.history.filter(h => h.key !== n.id)).slice(0, 60)
            if (root.silent && !critical) return
            if (!critical && root.mutedApps.indexOf(n.appName) >= 0) return
            // on the lock screen too, like a Mac (Settings > Lock screen > Show previews)
            if (sessionLock.locked && root.lockPreviews !== "never")
                root.lockNotes = [item].concat(root.lockNotes.filter(h => h.key !== n.id)).slice(0, 4)
            root.toastItems = root.toastItems.concat([item]).slice(-4)
            if (!critical && root.noteTime > 0) dropLater(n.id, n.expireTimeout > 0 ? n.expireTimeout * 1000 : root.noteTime)
            n.closed.connect(() => root.dropToast(n.id))
        }
    }
    function dropToast(key) { toastItems = toastItems.filter(t => t.key !== key) }
    property var lockNotes: []
    // Settings > Lock screen > Show previews: always | unlocked (only "App · Notification") | never
    property string lockPreviews: "unlocked"
    FileView { path: root.conf + "/lock-previews"; watchChanges: true; printErrors: false; onFileChanged: reload()
               onLoaded: root.lockPreviews = ["always", "unlocked", "never"].indexOf(text().trim()) >= 0 ? text().trim() : "unlocked"
               onLoadFailed: root.lockPreviews = "unlocked" }
    // USB devices waiting until the screen is unlocked (/usr/lib/udaya/usb-gate)
    property int usbWaiting: 0
    FileView { path: "/run/udaya/usb-waiting"; watchChanges: true; printErrors: false; onFileChanged: reload()
               onLoaded: root.usbWaiting = parseInt(text()) || 0 }
    property var history: []
    // an app's icon from its name (notifications that don't send one)
    function appIconFor(name) {
        if (!name) return ""
        const a = root.apps.find(x => x.name === name || x.id.toLowerCase().indexOf(name.toLowerCase()) >= 0)
        return a ? a.icon : ""
    }
    function toggleNotes() {
        if (ncWin.visible) { notifCenter.close(); return }
        if (launcherWin.visible) launcher.close()
        ncWin.visible = true
        notifCenter.open()
        root.toastItems = []
    }
    function dropLater(key, ms) {
        const t = Qt.createQmlObject("import QtQuick; Timer { running: true }", root)
        t.interval = Math.min(Math.max(ms, 3000), 15000)
        t.triggered.connect(() => { root.dropToast(key); t.destroy() })
    }
    function activateNote(key) {
        const n = notes[key]
        if (n) {
            const def = (n.actions || []).find(a => a.identifier === "default") || (n.actions || [])[0]
            if (def) def.invoke(); else n.dismiss()
        }
        dropToast(key)
    }
    function dismissNote(key) { const n = notes[key]; if (n) n.dismiss(); dropToast(key) }

    // ---- shortcuts: Meta (via org.udaya.Shell, see udaya-shell) and qs ipc ---------
    IpcHandler {
        target: "launcher"
        function toggle(): void { root.toggleLauncher() }
        function open(): void { if (!launcherWin.visible) root.toggleLauncher() }
        function all(): void { if (!launcherWin.visible) root.toggleLauncher(); launcher.cat = ""; launcher.sel = 0 }
        function category(id: string): void { if (!launcherWin.visible) root.toggleLauncher(); launcher.cat = id }
        function find(text: string): void { if (!launcherWin.visible) root.toggleLauncher(); launcher.setQuery(text) }
        // put the Apps window somewhere (0..1 across the screen), as dragging does
        function move(x: real, y: real): void { root.launcherPos = [x, y] }
    }
    IpcHandler {
        target: "barmenu"
        // the top bar's small menus: wifi | bluetooth | sound
        function open(kind: string): void { root.openMenu(kind, kind === "udaya" ? 10 : -1) }
        function close(): void { barMenu.close() }
    }
    IpcHandler {
        target: "stage"
        // Stage Manager on or off (also: Control Center, Settings > Desktop and Dock)
        function on(): void { root.setStage(true) }
        function off(): void { root.setStage(false) }
        function toggle(): void { root.setStage(!root.stage) }
    }
    IpcHandler {
        target: "control"
        function toggle(): void { root.toggleControl() }
        // Control Center > Edit Controls (also Settings > Desktop and Dock)
        function edit(): void { if (!ccWin.visible) root.toggleControl(); root.editCc() }
        function ask(q: string): void { if (!ccWin.visible) root.toggleControl(); pro.askText(q) }
        function expand(what: string): void { if (!ccWin.visible) root.toggleControl(); pro.toggleOpen(what) }
        function size(id: string, size: string): void { classic.sel = id; classic.setSize(id, size) }
        function add(id: string): void { classic.add(id, false) }
        function done(): void { classic.done() }
    }
    IpcHandler {
        target: "keys"
        function toggle(): void { root.toggleKeys() }
    }
    IpcHandler {
        target: "settings"
        function warm(on: bool): void { root.setWarm(on) }
        function lite(on: bool): void { root.setLite(on) }
        function mode(name: string): void { root.applyMode(name) }
    }
    // ---- fingerprint unlock (Settings > Safety) -----------------------------------------
    property bool fingerOn: false
    FileView {
        path: root.conf + "/fingerprint"; watchChanges: true; printErrors: false
        onFileChanged: reload()
        onLoaded: root.fingerOn = text().trim() === "on"
        onLoadFailed: root.fingerOn = false
    }

    // ---- screens: extend / duplicate / only the second / only the main (Super+P) ----------
    property int screensCount: Quickshell.screens.length
    property string screensMode: "extend"
    property bool screensJustAdded: false
    Process {
        id: screensApply
        command: ["sh", "-c", "/usr/lib/udaya/displays apply; /usr/lib/udaya/displays get; /usr/lib/udaya/displays list"]
        stdout: StdioCollector { onStreamFinished: root.readScreens(text, true) }
    }
    Process {
        id: screensProbe
        running: true
        command: ["sh", "-c", "/usr/lib/udaya/displays get; /usr/lib/udaya/displays list"]
        stdout: StdioCollector { onStreamFinished: root.readScreens(text, false) }
    }
    function readScreens(text, afterApply) {
        const lines = text.trim().split("\n")
        if (lines.length < 1) return
        if (afterApply && lines.length > 2) lines.shift()
        screensMode = (lines[0] || "extend").trim()
        try { screensCount = Math.max(1, JSON.parse(lines[lines.length - 1]).length) } catch (e) {}
        // a second screen was just plugged in: ask how to use it (Windows' Win+P)
        if (afterApply && screensJustAdded && screensCount > 1) { screensJustAdded = false; openScreens() }
    }
    function openScreens() {
        screensProbe.running = false; screensProbe.running = true
        screensWin.visible = true
        screensPicker.open()
    }
    function setScreens(mode) {
        screensMode = mode
        Quickshell.execDetached(["/usr/lib/udaya/displays", "mode", mode])
    }
    IpcHandler {
        target: "screens"
        function toggle(): void { if (screensWin.visible) screensWin.visible = false; else root.openScreens() }
        function mode(m: string): void { root.setScreens(m) }
    }
    IpcHandler {
        target: "themes"
        function toggle(): void { root.toggleThemes() }
    }
    property string demoMenu: ""
    IpcHandler {
        target: "menu"
        function dock(): void { root.demoMenu = ""; root.demoMenu = "dock" }
        function desktop(): void { root.demoMenu = ""; root.demoMenu = "desktop" }
        function widget(): void { root.demoMenu = ""; root.demoMenu = "widget" }
        function pin(id: string): void { root.togglePin(id) }
        function close(): void { root.demoMenu = "close" }
    }
    IpcHandler {
        target: "notes"
        // the Notification Centre (also: click the clock)
        function toggle(): void { root.toggleNotes() }
    }
    IpcHandler {
        target: "saver"
        // the screensaver's scenes (udaya-screensaver starts them when the computer is idle)
        function play(scene: string): void { root.saverScene = scene || "aurora" }
        function stop(): void { root.saverScene = "" }
        // Settings > Screensaver changed: read screensaver.json again
        function reload(): void { saverFile.reload() }
        // for checks: is the computer idle, by the screensaver's clock
        function state(): string { return "on=" + root.saverOn + " after=" + root.saverAfter + " kind=" + root.saverKind + " idle=" + saverIdle.isIdle }
    }
    IpcHandler {
        target: "lock"
        function lock(): void { root.lockNow() }
        // Settings > Users and password > Switch user
        function switchTo(login: string): void { root.action("switchuser:" + login) }
        // change the lock picture straight away (previews)
        function style(s: string): void { root.lockStyle = s }
    }
    function toggleKeys() {
        if (keysWin.visible) { keys.close(); return }
        if (launcherWin.visible) launcher.close()
        if (ccWin.visible) root.closeCc()
        keysWin.visible = true
        keys.open()
    }
    function toggleThemes() {
        if (themesWin.visible) { themes.close(); return }
        if (launcherWin.visible) launcher.close()
        if (ccWin.visible) root.closeCc()
        if (keysWin.visible) keys.close()
        themesWin.visible = true
        themes.open()
    }
    // what the lock screen shows (Settings > Lock screen): ~/.config/udaya/lock-style, lock-photos
    property string saverScene: ""
    property bool saverClock: true
    FileView {
        id: saverFile
        path: root.conf + "/screensaver.json"; printErrors: false; watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try {
                const c = JSON.parse(text())
                root.saverClock = c.clock !== false
                root.saverOn = c.on !== false
                root.saverKind = "text"        // the only screensaver now (the scenes were taken out)
                root.saverAfter = Math.max(30, parseInt(c.after === undefined ? 30 : c.after) || 0)
                if (parseInt(c.after) === 0) root.saverOn = false
            } catch (e) {}
        }
    }
    // The screensaver starts here when nothing is touched for a while (Settings >
    // Screensaver: "Start after"). The shell watches idle time itself, so it works even
    // when the idle helper isn't running. A video or call that asks the screen to stay on
    // (an idle inhibitor) holds it off.
    property bool saverOn: true
    property int saverAfter: 30
    property string saverKind: "text"
    // a file made after the shell started isn't watched yet: read it again now and then
    Timer { interval: 20000; running: true; repeat: true; onTriggered: saverFile.reload() }
    IdleMonitor {
        id: saverIdle
        enabled: root.saverOn
        timeout: root.saverAfter
        // an app asking the screen to stay on must not keep it away for ever (some do
        // all the time); a full-screen window (a film, a game) holds it off instead
        respectInhibitors: false
        onIsIdleChanged: {
            console.info("screensaver: idle " + isIdle + " after " + timeout + " s, " + root.saverKind)
            if (isIdle) root.startSaver()
            else { root.saverFired = false; if (root.saverKind === "text") root.sh("udaya-screensaver stop") }
        }
    }
    property bool saverFired: false
    // a screensaver window left behind (you came back while it was still opening, or its
    // terminal missed the key): when you're using the computer, take it away
    readonly property bool saverLeft: toplevels.some(t => t.appId === "org.udaya.screensaver")
    Timer {
        interval: 2500; repeat: true
        running: root.saverLeft && !saverIdle.isIdle
        // only when its letters stopped running (a preview from Settings keeps going)
        onTriggered: root.sh("pgrep -f /usr/lib/udaya/screensaver-run >/dev/null || udaya-screensaver stop")
    }
    function startSaver() {
        if (saverFired || !saverOn || sessionLock.locked || root.keepAwake) return
        // only a film or game in real full screen holds it off: a maximised app counts as
        // "full screen" to Hyprland too, so with one open the screensaver never came
        if (root.filmOn) return
        saverFired = true
        // a scene is drawn right here; the letters run in terminals (the script)
        if (saverKind !== "text") saverScene = saverKind
        else sh("udaya-screensaver")
    }
    // The other way to notice idle: a small system service notes when a key or the mouse
    // was last used (/run/udaya/last-input). Checked every 5 s.
    Timer {
        interval: 5000; running: true; repeat: true
        onTriggered: { lastInput.running = false; lastInput.running = true }
    }
    // Settings > Battery and power: turn the screen off (and lock) after this long, from the
    // same note of the last key or mouse use, so it happens every time (hypridle does it
    // too; a film or game in full screen holds it off)
    property int screenOff: 330
    property bool lockOnOff: true
    property bool dpmsFired: false
    property bool lockFired: false
    property int sleepAfter: 0          // Settings > Battery and power: sleep after this long
    property bool sleepFired: false
    FileView {
        path: root.conf + "/prefs.json"; printErrors: false; watchChanges: true; onFileChanged: reload()
        onLoaded: { try { const p = JSON.parse(text()); root.screenOff = p.screen_off === undefined ? 330 : parseInt(p.screen_off) || 0; root.lockOnOff = p.lock !== false
                                   root.sleepAfter = parseInt(p.sleep) || 0 } catch (e) {} }
    }
    function idleTick(idle) {
        // a film or game in real full screen holds it off. Not a maximised app, and not the
        // screensaver itself (it is full screen too: the lock and screen-off never came after it)
        const busy = root.filmOn
        if (idle < 5) {
            if (dpmsFired) Hyprland.dispatch("dpms on")
            dpmsFired = false; lockFired = false; sleepFired = false
            return
        }
        // sleep: here as well as in hypridle, which an app asking to stay awake (a browser
        // tab, a music player left paused) held off now and then. Music playing keeps it awake.
        const playing = root.player && root.player.isPlaying
        if (sleepAfter > 0 && idle >= sleepAfter && !sleepFired && !root.filmOn && !root.keepAwake && !playing) {
            sleepFired = true
            sh("systemctl suspend")
        }
        if (screenOff <= 0 || busy || root.keepAwake) return
        let lockAt = Math.max(Math.min(screenOff, 30), screenOff - 30)
        let offAt = screenOff
        // the screensaver has its turn first, whatever time was chosen for it
        if (root.saverOn) { lockAt = Math.max(lockAt, root.saverAfter + 30); offAt = Math.max(offAt, lockAt + 30) }
        if (lockOnOff && idle >= lockAt && !lockFired && !sessionLock.locked) { lockFired = true; root.lockNow() }
        if (idle >= offAt && !dpmsFired) { dpmsFired = true; Hyprland.dispatch("dpms off") }
    }
    Process {
        id: lastInput
        command: ["sh", "-c", "[ -e /run/udaya/last-input ] && echo $(( $(date +%s) - $(stat -c %Y /run/udaya/last-input) ))"]
        stdout: StdioCollector {
            onStreamFinished: {
                const idle = parseInt(text.trim())
                if (isNaN(idle)) return
                if (root.saverOn && idle >= root.saverAfter) root.startSaver()
                else if (idle < 5) root.saverFired = false
                root.idleTick(idle)
            }
        }
    }
    Variants {
        model: Quickshell.screens
        PanelWindow {
            required property var modelData
            screen: modelData
            visible: root.saverScene !== ""
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "udaya-saver"
            WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
            color: "black"
            Saver {
                anchors.fill: parent
                visible: root.saverScene !== ""
                scene: root.saverScene || "aurora"
                theme: root.theme; lite: root.lite; showClock: root.saverClock; h24: root.h24
                wallpaper: root.wallpaper; photos: root.lockPhotos
                onDone: root.saverScene = ""
            }
        }
    }
    // the clock, date and animations on the lock screen (Settings > Lock screen > Customize)
    // Udaya icons: the names the Udaya set draws, and this user's icon style
    property var ownIcons: []
    FileView {
        path: "/usr/share/udaya/icon-own.json"; printErrors: false
        onLoaded: { try { root.ownIcons = JSON.parse(text()).icons || [] } catch (e) { root.ownIcons = [] } }
    }
    property var iconStyle: ({})
    FileView {
        path: root.conf + "/icon-style.json"; printErrors: false; watchChanges: true; onFileChanged: reload()
        onLoaded: { try { root.iconStyle = JSON.parse(text()) } catch (e) { root.iconStyle = {} } }
        onLoadFailed: root.iconStyle = {}
    }
    readonly property bool iconPlate: root.iconStyle.plate === true
    // the Udaya drawings are read straight from their files (the chosen look): no icon theme
    // lookup, so a platform theme or an old icon cache can't put another set's icons in their place
    readonly property string iconLook: root.iconStyle.look === "tinted" ? "tinted-" + (root.iconStyle.tint || "blue")
                                       : (["dark", "clear"].indexOf(root.iconStyle.look) >= 0 ? root.iconStyle.look : "default")
    function ownIcon(name) {
        return root.ownIcons.indexOf(name) >= 0 ? "file:///usr/share/udaya/icon-looks/" + root.iconLook + "/256x256/apps/" + name + ".png" : ""
    }
    readonly property bool iconPlateDark: root.iconStyle.look === "dark" || root.iconStyle.look === "tinted"
    property var lockLook: ({})
    FileView {
        path: root.conf + "/lock-clock.json"; printErrors: false; watchChanges: true; onFileChanged: reload()
        onLoaded: { try { root.lockLook = JSON.parse(text()) } catch (e) { root.lockLook = {} } }
        onLoadFailed: root.lockLook = {}
    }
    property string lockStyle: "tahoe"
    property string lockPhotos: root.home + "/Pictures"
    FileView {
        path: root.conf + "/lock-style"; printErrors: false; watchChanges: true
        onFileChanged: reload()
        // a style that was taken out (sky, aurora, stars, glow, fireflies, rain) becomes Tahoe
        onLoaded: root.lockStyle = ["tahoe", "reflection", "desktop", "waves", "photos"].indexOf(text().trim()) >= 0 ? text().trim() : "tahoe"
        onLoadFailed: root.lockStyle = "tahoe"
    }
    FileView {
        path: root.conf + "/lock-photos"; printErrors: false; watchChanges: true
        onFileChanged: reload()
        onLoaded: root.lockPhotos = text().trim() || (root.home + "/Pictures")
    }
    // other people with an account here (lock screen: Switch user)
    property bool otherPeople: false
    FileView {
        path: "/etc/passwd"; printErrors: false; watchChanges: true; onFileChanged: reload()
        onLoaded: {
            let n = 0
            for (const l of text().split("\n")) {
                const f = l.split(":")
                if (f.length >= 7 && parseInt(f[2]) >= 1000 && parseInt(f[2]) < 60000 && !/(nologin|false)$/.test(f[6])) n++
            }
            root.otherPeople = n > 1
        }
    }
    function lockNow() {
        if (launcherWin.visible) launcher.close()
        if (ccWin.visible) root.closeCc()
        if (keysWin.visible) keys.close()
        sessionLock.locked = true
    }
    function toggleLauncher() {
        if (launcherWin.visible) { launcher.close(); return }
        if (ccWin.visible) root.closeCc()
        launcherWin.visible = true
        launcher.open()
    }
    // ---- Stage Manager on or off (Control Center, Settings > Desktop and Dock) -----------
    property bool stage: false
    FileView { path: root.conf + "/stage-manager"; printErrors: false; watchChanges: true; onFileChanged: reload()
               onLoaded: root.stage = text().trim() === "1"; onLoadFailed: root.stage = false }
    function setStage(on) { root.stage = on; saveFlag("stage-manager", on ? 1 : 0) }
    onStageChanged: stageRun(stage ? ["tidy"] : ["off"])
    property bool stageRecent: true
    FileView { path: root.conf + "/stage-recent"; printErrors: false; watchChanges: true; onFileChanged: reload()
               onLoaded: root.stageRecent = text().trim() !== "0"; onLoadFailed: root.stageRecent = true }
    property var stageRaw: []                // [{ key, name, addresses }] newest first
    function normAddr(a) { return String(a || "").replace(/^0x/, "") }
    function toplevelOf(addr) {
        const hs = Hyprland.toplevels ? Hyprland.toplevels.values : []
        const h = hs.find(t => normAddr(t.address) === normAddr(addr))
        return h ? h.wayland : null
    }
    readonly property var stageGroups: stageRaw.slice(0, 4).map(g => ({
        key: g.key, name: g.name, icon: root.appIconFor(g.key) || root.appIconFor(g.name),
        wins: g.addresses.map(a => ({ address: a, toplevel: root.toplevelOf(a) }))
    }))
    property var stageQueue: []
    function stageRun(args) {
        if (stageProc.running) { stageQueue = stageQueue.concat([args]); return }
        stageProc.command = ["/usr/lib/udaya/stage"].concat(args)
        stageProc.running = true
    }
    Process {
        id: stageProc
        stdout: StdioCollector { onStreamFinished: { try { root.stageRaw = JSON.parse(text) } catch (e) {} } }
        onExited: {
            if (root.stageQueue.length) { const n = root.stageQueue[0]; root.stageQueue = root.stageQueue.slice(1); root.stageRun(n) }
        }
    }
    Timer { id: stageTidyLater; interval: 350; onTriggered: root.stageRun(["tidy"]) }
    Timer { id: stageRefillLater; interval: 300; onTriggered: root.stageRun(["refill"]) }
    // a window in the strip, picked from the dock: bring it, don't open the hidden workspace
    function stageGroupOf(t) {
        if (!stage || !t) return null
        for (const g of stageGroups) if (g.wins.some(w => w.toplevel === t)) return g
        return null
    }

    // ---- the top bar's small menus: Wi-Fi, Bluetooth, Sound (like a Mac's) -------------
    property var wifiNets: []
    property var btDevs: []
    property bool menuBusy: false
    // Privacy: an app is using the microphone (a capture stream) or the camera (/dev/video open)
    property bool micOn: false
    property bool camOn: false
    Process {
        id: camProbe
        // cheap checks (this runs every few seconds): the camera driver's use count, and a
        // sound card capturing right now
        command: ["sh", "-c", "for m in /sys/module/uvcvideo/refcnt; do [ -r $m ] && [ \"$(cat $m)\" -gt 0 ] && echo cam; done; " +
                  "grep -qs RUNNING /proc/asound/card*/pcm*c/sub*/status && echo mic; true"]
        stdout: StdioCollector { onStreamFinished: { root.camOn = text.indexOf("cam") >= 0; root.micOn = text.indexOf("mic") >= 0 } }
    }
    Timer { interval: 4000; running: true; repeat: true; onTriggered: camProbe.running = true }
    readonly property var sinks: {
        const out = []
        const ns = Pipewire.nodes ? Pipewire.nodes.values : []
        for (const n of ns) if (n && n.isSink && n.audio && !n.isStream)
            out.push({ id: n.id, name: n.description || n.nickname || n.name, active: Pipewire.defaultAudioSink === n, node: n })
        return out
    }
    function openMenu(kind, x) {
        if (launcherWin.visible) launcher.close()
        if (ccWin.visible) root.closeCc()
        barMenu.kind = kind
        barMenu.atX = x
        menuWin.visible = true
        barMenu.open()
        refreshMenu(kind)
    }
    function refreshMenu(kind) {
        if (kind === "wifi") { root.menuBusy = true; wifiList.running = false; wifiList.running = true }
        else if (kind === "bluetooth") { root.menuBusy = true; btList.running = false; btList.running = true }
    }
    Process {
        id: wifiList
        command: ["sh", "-c", "known=$(nmcli -t -f NAME,TYPE c show 2>/dev/null | grep ':802-11-wireless$' | cut -d: -f1); " +
                  "nmcli -t -f IN-USE,SIGNAL,SECURITY,SSID dev wifi list --rescan auto 2>/dev/null | while IFS=: read -r use sig sec ssid; do " +
                  "[ -n \"$ssid\" ] || continue; k=0; printf '%s\\n' \"$known\" | grep -qxF \"$ssid\" && k=1; printf '%s\\t%s\\t%s\\t%s\\t%s\\n' \"$use\" \"$sig\" \"$sec\" \"$k\" \"$ssid\"; done"]
        stdout: StdioCollector {
            onStreamFinished: {
                const seen = {}, out = []
                for (const l of text.split("\n")) {
                    const f = l.split("\t"); if (f.length < 5 || !f[4] || seen[f[4]]) continue
                    seen[f[4]] = true
                    out.push({ ssid: f[4].replace(/\\:/g, ":"), signal: parseInt(f[1]) || 0, secure: f[2] !== "" && f[2] !== "--", known: f[3] === "1", active: f[0] === "*" })
                }
                out.sort((a, b) => (b.active - a.active) || (b.known - a.known) || (b.signal - a.signal))
                root.wifiNets = out.slice(0, 8)
                root.menuBusy = false
            }
        }
    }
    Process {
        id: btList
        command: ["sh", "-c", "timeout 4 bluetoothctl devices Paired 2>/dev/null | while read -r _ mac name; do " +
                  "i=$(timeout 3 bluetoothctl info \"$mac\" 2>/dev/null); c=$(echo \"$i\" | grep -c 'Connected: yes'); " +
                  "b=$(echo \"$i\" | sed -n 's/.*Battery Percentage:.*(\\([0-9]*\\)).*/\\1/p'); printf '%s\\t%s\\t%s\\t%s\\n' \"$mac\" \"$c\" \"$b\" \"$name\"; done"]
        stdout: StdioCollector {
            onStreamFinished: {
                const out = []
                for (const l of text.split("\n")) {
                    const f = l.split("\t"); if (f.length < 4 || !f[0]) continue
                    out.push({ mac: f[0], connected: f[1] === "1", battery: f[2] ? parseInt(f[2]) : -1, name: f[3] })
                }
                root.btDevs = out
                root.menuBusy = false
            }
        }
    }
    function pickNet(ssid, secure, known) {
        // a known or open network joins at once; a new locked one asks for its password in Settings
        if (secure && !known) { Quickshell.execDetached(["udaya-settings", "--page", "wifi"]); barMenu.close(); return }
        Quickshell.execDetached(["sh", "-c", "nmcli -w 15 dev wifi connect \"$1\" || nmcli -w 15 connection up id \"$1\"", "sh", ssid])
        barMenu.close(); reprobe()
    }
    function pickDev(mac, connected) {
        Quickshell.execDetached(["sh", "-c", "timeout 15 bluetoothctl " + (connected ? "disconnect" : "connect") + " \"$1\"", "sh", mac])
        Qt.callLater(() => { btLater.restart() })
    }
    Timer { id: btLater; interval: 2500; onTriggered: root.refreshMenu("bluetooth") }
    function pickOut(id) {
        for (const s_ of root.sinks) if (s_.id === id) Pipewire.preferredDefaultAudioSink = s_.node
    }

    // ---- the Control Center (UdayaCC.qml); Edit Controls opens the classic one (MacControl.qml)
    property bool ccEditing: false
    function closeCc() { if (root.ccEditing) classic.close(); else pro.close() }
    function editCc() {
        pro.phase = "hidden"
        root.ccEditing = true
        classic.open(); classic.edit()
        classic.forceActiveFocus()
    }
    // screen recording: Silent while recording, back as it was after
    property bool recording: false
    property real recSince: 0
    property bool silentBeforeRec: false
    Process {
        id: recProbe
        command: ["pgrep", "-x", "wf-recorder"]
        onExited: (code) => {
            const on = code === 0
            if (on === root.recording) return
            if (on) { root.recSince = Date.now(); root.silentBeforeRec = root.silent; if (!root.silent) root.setSilent(true) }
            else if (!root.silentBeforeRec && root.silent) root.setSilent(false)
            root.recording = on
        }
    }
    Timer { interval: 2000; running: true; repeat: true; onTriggered: recProbe.running = true }
    Timer { id: shotScreen; interval: 450; onTriggered: Quickshell.execDetached(["/usr/lib/udaya/screenshot", "screen"]) }
    function ccAction(w) {
        const run = (c) => Quickshell.execDetached(["sh", "-c", c])
        const arg = w.indexOf(":") > 0 ? w.slice(w.indexOf(":") + 1) : ""
        switch (w.split(":")[0]) {
        case "edit": root.editCc(); return
        case "portal": root.closeCc(); Quickshell.execDetached(["/usr/lib/udaya/signin-page", "open", "http://neverssl.com"]); return
        case "screenshot": root.closeCc(); shotDelay.restart(); return
        case "screenshot-screen": root.closeCc(); shotScreen.restart(); return
        case "record": root.closeCc(); Quickshell.execDetached(["/usr/lib/udaya/screen-record"]); recLater.restart(); return
        case "saver":
            root.powerNow = arg === "on" ? "saver" : "balanced"
            run("pkexec /usr/lib/udaya/power-mode " + root.powerNow); return
        case "screens":
            if (arg) root.setScreens(arg)
            else { root.closeCc(); root.openScreens() }
            return
        case "open":
            root.closeCc()
            Quickshell.execDetached(arg === "settings" ? ["udaya-settings"] : ["udaya-settings", "--page", arg]); return
        case "closewin": Quickshell.execDetached(["/usr/lib/udaya/close-window", "address", arg]); return
        case "killpid": if (/^[0-9]+$/.test(arg)) Quickshell.execDetached(["kill", arg]); return
        case "mutestream": if (/^[0-9]+$/.test(arg)) Quickshell.execDetached(["wpctl", "set-mute", arg, "1"]); return
        case "mutemic": root.micMuted = true; Quickshell.execDetached(["wpctl", "set-mute", "@DEFAULT_AUDIO_SOURCE@", "1"]); return
        default: root.action(w)
        }
    }
    Timer { id: recLater; interval: 900; onTriggered: recProbe.running = true }

    // ---- Restart / Shut down from the Udaya menu: no "are you sure?", a note counts 3, 2, 1
    property string countKind: ""
    property int countN: 0
    function startCount(k) { root.countKind = k; root.countN = 3; countTick.restart(); countWin.visible = true }
    function stopCount() { countTick.stop(); root.countKind = ""; countWin.visible = false }
    Timer {
        id: countTick; interval: 1000; repeat: true
        onTriggered: {
            root.countN -= 1
            if (root.countN > 0) return
            const k = root.countKind; root.stopCount(); root.action(k + "-now")
        }
    }
    PanelWindow {
        id: countWin
        visible: false
        screen: Quickshell.screens[0]
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "udaya-menu"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
        exclusionMode: ExclusionMode.Ignore
        anchors { top: true; left: true }
        margins { top: 36; left: 8 }
        implicitWidth: countRow.implicitWidth + 24; implicitHeight: 46
        color: "transparent"
        Rectangle {
            anchors.fill: parent; radius: 14
            color: root.lite ? "#1b1c22" : Qt.rgba(0.07, 0.075, 0.1, 0.92)
            border.color: Qt.rgba(1, 0.71, 0.28, 0.45)
            focus: true
            Keys.onEscapePressed: root.stopCount()
            Row {
                id: countRow
                anchors.verticalCenter: parent.verticalCenter; x: 14; spacing: 12
                Text { anchors.verticalCenter: parent.verticalCenter; color: "#f2f3f7"; font.family: "Inter"; font.pixelSize: 13
                       text: root.tr(root.countKind === "restart" ? "um_restarting" : "um_shutting").replace("{n}", root.countN) }
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: cT.implicitWidth + 24; height: 28; radius: 14; color: cM.containsMouse ? Qt.rgba(1, 1, 1, 0.18) : Qt.rgba(1, 1, 1, 0.1)
                    Text { id: cT; anchors.centerIn: parent; text: root.tr("um_cancel"); color: "#f2f3f7"; font.family: "Inter"; font.pixelSize: 12; font.weight: Font.DemiBold }
                    MouseArea { id: cM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.stopCount() }
                }
            }
        }
    }

    function toggleControl() {
        if (ccWin.visible) { root.closeCc(); return }
        if (launcherWin.visible) launcher.close()
        btProbe.running = false; btProbe.running = true     // right now, not after a second
        probe.running = true
        ctlProbe.running = true
        if (root.layoutHas("btbatt")) { btList.running = false; btList.running = true }
        ccWin.visible = true
        root.ccEditing = false
        btList.running = false; btList.running = true
        pro.open()
    }

    // ---- per screen: wallpaper, clock card, dock ------------------------------------
    Variants {
        model: Quickshell.screens

        Scope {
            id: perScreen
            required property var modelData
            readonly property var hmon: Hyprland.monitorFor(modelData)
            // a full-screen window here: the bar and dock are hidden under it
            // a window on this workspace is maximised or full screen: the dock tucks away
            readonly property bool maxed: hmon && hmon.activeWorkspace ? hmon.activeWorkspace.hasFullscreen : false
            // really full screen (Super+Ctrl+F: no top bar). Only then does the top bar hide and
            // come back at the top edge. Maximised windows keep the bar as it is: moving the bar
            // between layers re-made it, the window below shrank and grew back, and apps went
            // see-through for a moment whenever the Udaya menu or Control Center opened.
            readonly property bool fs: maxed && root.activeFull
            property bool peekTop: false
            property bool peekDock: false
            onFsChanged: peekTop = false
            onMaxedChanged: peekDock = false
            Timer { id: peekTopOff; interval: 700; onTriggered: perScreen.peekTop = false }
            Timer { id: peekDockOff; interval: 700; onTriggered: perScreen.peekDock = false }
            // ---- Stage Manager's strip (left), on the first screen ----
            property bool stagePeek: false
            PanelWindow {
                visible: root.stage && root.stageGroups.length > 0 && !perScreen.maxed && perScreen.modelData === Quickshell.screens[0]
                         && (root.stageRecent || perScreen.stagePeek)
                screen: perScreen.modelData
                WlrLayershell.layer: WlrLayer.Top
                WlrLayershell.namespace: "udaya-stage"
                exclusionMode: ExclusionMode.Ignore
                anchors { top: true; bottom: true; left: true }
                implicitWidth: 220
                color: "transparent"
                HoverHandler { onHoveredChanged: if (!hovered) perScreen.stagePeek = false }
                StageStrip {
                    anchors.fill: parent
                    groups: root.stageGroups
                    lite: root.lite
                    capture: !root.lite
                    onPick: (k) => root.stageRun(["bring", k])
                }
            }
            // "Show recent apps" off: the strip comes when the pointer touches the left edge
            PanelWindow {
                visible: root.stage && !root.stageRecent && !perScreen.stagePeek && root.stageGroups.length > 0 && perScreen.modelData === Quickshell.screens[0]
                screen: perScreen.modelData
                WlrLayershell.layer: WlrLayer.Overlay
                WlrLayershell.namespace: "udaya-edge"
                exclusionMode: ExclusionMode.Ignore
                anchors { top: true; bottom: true; left: true }
                implicitWidth: 2
                color: "transparent"
                MouseArea { anchors.fill: parent; hoverEnabled: true; onEntered: perScreen.stagePeek = true }
            }
            // thin edges: touching the top shows the bar, the bottom shows the dock
            PanelWindow {
                visible: perScreen.fs && !perScreen.peekTop
                screen: perScreen.modelData
                WlrLayershell.layer: WlrLayer.Overlay
                WlrLayershell.namespace: "udaya-edge"
                exclusionMode: ExclusionMode.Ignore
                anchors { top: true; left: true; right: true }
                implicitHeight: 2
                color: "transparent"
                MouseArea { anchors.fill: parent; hoverEnabled: true; onEntered: { perScreen.peekTop = true; peekTopOff.stop() } }
            }
            PanelWindow {
                visible: perScreen.maxed && !perScreen.peekDock && root.showDock
                screen: perScreen.modelData
                WlrLayershell.layer: WlrLayer.Overlay
                WlrLayershell.namespace: "udaya-edge"
                exclusionMode: ExclusionMode.Ignore
                anchors { bottom: true; left: true; right: true }
                implicitHeight: 2
                color: "transparent"
                MouseArea { anchors.fill: parent; hoverEnabled: true; onEntered: { perScreen.peekDock = true; peekDockOff.stop() } }
            }

            PanelWindow {
                screen: perScreen.modelData
                WlrLayershell.layer: WlrLayer.Background
                WlrLayershell.namespace: "udaya-wallpaper"
                // the notes / to-do widget takes typing when you click it
                WlrLayershell.keyboardFocus: root.widgets.indexOf("notes") >= 0 ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
                exclusionMode: ExclusionMode.Ignore
                anchors { top: true; bottom: true; left: true; right: true }
                color: "black"
                Wallpaper {
                    anchors.fill: parent
                    visible: root.wallpaper !== ""
                    source: root.wallpaper
                    lite: root.lite
                }
                // the living sky runs only when there is no picture
                Loader {
                    anchors.fill: parent
                    active: root.wallpaper === ""
                    sourceComponent: Component {
                        Sky {
                            anchors.fill: parent
                            lite: root.lite
                            theme: root.theme
                            // UDAYA_DEMO_HOUR=17.6 shows that hour instead of the clock (previews)
                            demoHour: Quickshell.env("UDAYA_DEMO_HOUR") ? Number(Quickshell.env("UDAYA_DEMO_HOUR")) : -1
                        }
                    }
                }
                // right-click on the wallpaper: theme, widgets, display, settings
                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.RightButton
                    onClicked: (m) => deskCm.openAt(m.x, m.y, root.desktopMenuItems())
                }
                // desktop widgets: top left at first; drag one to move it, right-click to remove it.
                // Places are kept as a share of the screen, so they fit any screen or monitor.
                Item {
                    id: desk
                    anchors.fill: parent
                    readonly property var frames: [wClock, wCal, wSys, wWeather, wFest, wFocus, wNotes, wMusic, wPhotos, wNet, wBatt]
                    // where each widget goes when you haven't moved it: in order, into the shortest
                    // column. Columns are as wide as a medium widget; two small ones share a row.
                    // where each widget goes when you haven't moved it: in order, into the shortest
                    // column it fits in above the dock. Columns are as wide as a medium widget; two
                    // small ones share a row. A widget with no room at its own size takes the next
                    // smaller size that fits (a small screen), instead of covering another one.
                    readonly property var slots: {
                        const colW = Sz.W.m + Sz.GAP, x0 = 56, y0 = 56, room = height - 110
                        const cols = Math.max(1, Math.floor((width - x0 + Sz.GAP) / colW))
                        const h = [], out = {}
                        let half = null                     // a small widget waiting for a partner
                        for (let i = 0; i < cols; i++) h.push(y0)
                        function column(hh) {
                            let c = -1
                            for (let i = 0; i < cols; i++)
                                if (h[i] + hh <= room && (c < 0 || h[i] < h[c] - 1)) c = i
                            return c
                        }
                        for (const f of frames) {
                            if (!f || !f.shown || f.place) continue
                            let size = f.wantSize
                            if (size === "s" && half) {
                                out[f.wid] = { x: half.x + Sz.CELL + Sz.GAP, y: half.y, size: "s" }
                                half = null
                                continue
                            }
                            let c = column(Sz.h(size))
                            for (const smaller of size === "l" ? ["m", "s"] : size === "m" ? ["s"] : []) {
                                if (c >= 0) break
                                if (smaller === "s" && half) { size = "s"; break }
                                const k = column(Sz.h(smaller))
                                if (k >= 0) { size = smaller; c = k }
                            }
                            if (size === "s" && half && c < 0) {
                                out[f.wid] = { x: half.x + Sz.CELL + Sz.GAP, y: half.y, size: "s" }
                                half = null
                                continue
                            }
                            if (c < 0) { c = 0; for (let i = 1; i < cols; i++) if (h[i] < h[c] - 1) c = i }
                            out[f.wid] = { x: x0 + c * colW, y: h[c], size: size }
                            if (size === "s") half = { x: x0 + c * colW, y: h[c] }
                            h[c] += Sz.h(size) + Sz.GAP
                        }
                        return out
                    }
                    WidgetFrame {
                        id: wClock; wid: "clock"; host: root; desk: desk; menu: deskCm
                        ClockCard {
                            size: wClock.size
                            h24: root.h24
                            tr: root.tr
                            loc: root.loc
                            now: root.now
                            userName: root.userName
                            lat: root.coords ? root.coords.lat : 17.38
                            lon: root.coords ? root.coords.lon : 78.48
                            theme: root.theme
                            lite: root.lite
                        }
                    }
                    WidgetFrame {
                        id: wCal; wid: "calendar"; host: root; desk: desk; menu: deskCm
                        startX: wClock.nextX; startY: wClock.nextY
                        CalendarCard {
                            size: wCal.size
                            now: root.now
                            loc: root.loc
                            theme: root.theme
                        }
                    }
                    WidgetFrame {
                        id: wSys; wid: "system"; host: root; desk: desk; menu: deskCm
                        startX: wCal.nextX; startY: wCal.nextY
                        SystemCard {
                            size: wSys.size
                            tr: root.tr
                            theme: root.theme
                            lite: root.lite
                        }
                    }
                    // the newer widgets (Settings > Desktop widgets). Each one is made only while it's on.
                    WidgetFrame {
                        id: wWeather; wid: "weather"; host: root; desk: desk; menu: deskCm
                        startX: wSys.nextX; startY: wSys.nextY
                        Loader {
                            active: parent.parent.shown
                            sourceComponent: WeatherCard { size: wWeather.size;
                                tr: root.tr; loc: root.loc; theme: root.theme; lite: root.lite; h24: root.h24
                                lat: root.coords ? root.coords.lat : 17.385
                                lon: root.coords ? root.coords.lon : 78.487
                                place: root.cityCoords && root.cityCoords.name ? root.cityCoords.name : ""
                                cacheFile: root.home + "/.cache/udaya/weather.json"
                            }
                        }
                    }
                    WidgetFrame {
                        id: wFest; wid: "festival"; host: root; desk: desk; menu: deskCm
                        startX: wWeather.nextX; startY: wWeather.nextY
                        Loader {
                            active: parent.parent.shown
                            sourceComponent: FestivalCard { size: wFest.size; tr: root.tr; loc: root.loc; theme: root.theme; now: root.now; mine: root.conf + "/countdowns.json" }
                        }
                    }
                    WidgetFrame {
                        id: wFocus; wid: "focus"; host: root; desk: desk; menu: deskCm
                        startX: wFest.nextX; startY: wFest.nextY
                        Loader {
                            active: parent.parent.shown
                            sourceComponent: FocusCard { size: wFocus.size; tr: root.tr; theme: root.theme; logFile: root.conf + "/focus-today"; quiet: (on) => root.setSilent(on) }
                        }
                    }
                    WidgetFrame {
                        id: wNotes; wid: "notes"; host: root; desk: desk; menu: deskCm
                        startX: wFocus.nextX; startY: wFocus.nextY
                        Loader {
                            active: parent.parent.shown
                            sourceComponent: NotesCard { size: wNotes.size; tr: root.tr; theme: root.theme; dir: root.conf }
                        }
                    }
                    WidgetFrame {
                        id: wMusic; wid: "music"; host: root; desk: desk; menu: deskCm
                        startX: wNotes.nextX; startY: wNotes.nextY
                        Loader {
                            active: parent.parent.shown
                            sourceComponent: MusicCard { size: wMusic.size; tr: root.tr; theme: root.theme; player: root.player }
                        }
                    }
                    WidgetFrame {
                        id: wPhotos; wid: "photos"; host: root; desk: desk; menu: deskCm
                        startX: wMusic.nextX; startY: wMusic.nextY
                        Loader {
                            active: parent.parent.shown
                            sourceComponent: PhotoCard { size: wPhotos.size; tr: root.tr; theme: root.theme; folder: root.home + "/Pictures" }
                        }
                    }
                    WidgetFrame {
                        id: wNet; wid: "network"; host: root; desk: desk; menu: deskCm
                        startX: wPhotos.nextX; startY: wPhotos.nextY
                        Loader {
                            active: parent.parent.shown
                            sourceComponent: NetCard { size: wNet.size; tr: root.tr; theme: root.theme; todayFile: root.conf + "/net-today" }
                        }
                    }
                    WidgetFrame {
                        id: wBatt; wid: "batteries"; host: root; desk: desk; menu: deskCm
                        startX: wNet.nextX; startY: wNet.nextY
                        Loader {
                            active: parent.parent.shown
                            sourceComponent: BatteryCard { size: wBatt.size; tr: root.tr; theme: root.theme; battery: root.battery; charging: root.charging }
                        }
                    }
                }
                ContextMenu { id: deskCm; theme: root.theme; bottomRoom: root.showDock ? 96 : 0 }
                // previews (CI): qs ipc call menu dock|desktop|widget
                Connections {
                    target: root
                    function onDemoMenuChanged() {
                        if (perScreen.modelData !== Quickshell.screens[0]) return
                        if (root.demoMenu === "close") { dockCm.close(); deskCm.close() }
                        else if (root.demoMenu === "dock") dock.appMenu("firefox-esr", true, [], dockWin.width / 2 - 60, 60)
                        else if (root.demoMenu === "desktop") deskCm.openAt(desk.width * 0.55, desk.height * 0.4, root.desktopMenuItems())
                        else if (root.demoMenu === "widget") wClock.showMenu(120, 60)
                    }
                }
            }

            PanelWindow {
                id: barWin
                screen: perScreen.modelData
                // over a full-screen window only while peeking (pointer at the top edge)
                WlrLayershell.layer: perScreen.fs && perScreen.peekTop ? WlrLayer.Overlay : WlrLayer.Top
                WlrLayershell.namespace: "udaya-bar"
                anchors { top: true; left: true; right: true }
                implicitHeight: bar.implicitHeight
                color: "transparent"
                HoverHandler {
                    onHoveredChanged: if (perScreen.fs) { if (hovered) peekTopOff.stop(); else peekTopOff.restart() }
                }
                TopBar {
                    h24: root.h24
                    id: bar
                    tr: root.tr
                    loc: root.loc
                    anchors.fill: parent
                    theme: root.theme
                    workspaces: root.workspaces
                    // title bars hide on a full-screen window: the top bar (shown when the pointer touches
                    // the top) then carries the window's buttons, so there is always a way out
                    micOn: root.micOn
                    camOn: root.camOn
                    // controls put in the menu bar (Edit Controls > Add to: Menu bar)
                    barCtls: root.ccBar.filter(id => id !== "wifi" && id !== "bt" && Ctl.BY[id]).map(id => ({ id: id, d: Ctl.BY[id].d, on: (root.ctlStates[id] || {}).on || false, name: root.tr("ctl_" + id) }))
                    onBarHit: (id) => root.controlHit(id)
                    winTitle: root.hasWin && (!root.titlebars || (perScreen.fs && root.activeFull)) ? (root.activeWin.title || root.activeWin.appId || "") : ""
                    minimized: root.minimized
                    onWinClose: root.winClose()
                    onWinMinimize: root.winMinimize()
                    onWinMaximize: root.winMaximize()
                    onRestore: (addr) => root.restoreWin(addr)
                    tray: root.tray
                    netOn: !root.netKnown || (root.wifi && !root.flight && root.network !== "")
                    battery: root.battery
                    batteryPercent: root.batteryPercent
                    charging: root.charging
                    saver: root.powerNow === "saver"
                    recording: root.recording
                    recSince: root.recSince
                    onStopRec: Quickshell.execDetached(["/usr/lib/udaya/screen-record", "stop"])
                    muted: root.muted
                    volume: root.volume
                    silent: root.silent
                    now: root.now
                    onWorkspace: (id) => root.goWorkspace(id)
                    onLauncher: root.openMenu("udaya", 10)        // the sun: the Udaya menu, like a Mac's Apple menu
                    onControl: root.toggleControl()
                    onMenu: (k, x) => menuWin.visible && barMenu.kind === k ? barMenu.close() : root.openMenu(k, x)
                    btOn: root.bluetooth
                    onNotes: root.toggleNotes()
                    onTrayClicked: (i, b, x, y) => root.trayClick(i, b, x, y, barWin)
                }
            }

            // the dock's right-click menu: a see-through layer over the whole screen while it is open
            PanelWindow {
                id: dockMenuWin
                visible: false
                screen: perScreen.modelData
                WlrLayershell.layer: WlrLayer.Overlay
                WlrLayershell.namespace: "udaya-menu"
                WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
                exclusionMode: ExclusionMode.Ignore
                anchors { top: true; bottom: true; left: true; right: true }
                color: "transparent"
                ContextMenu { id: dockCm; theme: root.theme; onClosed: dockMenuWin.visible = false }
            }

            PanelWindow {
                id: dockWin
                // a maximised or full-screen window: the dock tucks away (like a Mac) and comes
                // back while the mouse is at the bottom edge
                visible: root.showDock && (!perScreen.maxed || perScreen.peekDock)
                screen: perScreen.modelData
                WlrLayershell.layer: perScreen.fs && perScreen.peekDock ? WlrLayer.Overlay : WlrLayer.Top
                WlrLayershell.namespace: "udaya-dock"
                anchors { bottom: true }
                exclusiveZone: perScreen.maxed ? 0 : 84
                implicitWidth: dock.implicitWidth
                implicitHeight: dock.implicitHeight
                color: "transparent"
                HoverHandler {
                    onHoveredChanged: if (perScreen.maxed) { if (hovered) peekDockOff.stop(); else peekDockOff.restart() }
                }
                Dock {
                    h24: root.h24
                    id: dock
                    tr: root.tr
                    loc: root.loc
                    anchors.fill: parent
                    lite: root.lite
                    theme: root.theme
                    showStatus: false               // the top bar shows it
                    fieldApps: root.dockApps
                    ownIcons: root.ownIcons
                    plate: root.iconPlate
                    plateDark: root.iconPlateDark
                    onAppMenu: (appId, pinned, winIds, x, y) => {
                        const sx = (perScreen.modelData.width - dockWin.width) / 2 + x
                        const sy = perScreen.modelData.height - dockWin.height + y
                        dockMenuWin.visible = true
                        dockCm.openAt(sx, sy - 12, root.dockMenuItems(appId, winIds))
                    }
                    netOn: !root.netKnown || (root.wifi && !root.flight && root.network !== "")
                    battery: root.battery
                    muted: root.muted
                    silent: root.silent
                    iconSource: function (name) { return root.ownIcon(name) || Quickshell.iconPath(name, true) }
                    windows: root.windows
                    entryInfo: function (id) {
                        const e = DesktopEntries.byId(id) || DesktopEntries.byId(id.toLowerCase())
                        return e ? { name: e.name, icon: e.icon } : null
                    }
                    onWindowAction: (id, what) => root.windowAction(id, what)
                    tray: root.tray
                    onLaunch: (appId) => root.launch(appId)
                    launching: root.launching
                    onLauncherRequested: root.toggleLauncher()
                    onControlRequested: root.toggleControl()
                }
            }
        }
    }

    // ---- the Sunrise launcher (on the first screen) -----------------------------------
    PanelWindow {
        id: launcherWin
        visible: false
        screen: Quickshell.screens[0]
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "udaya-launcher"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        exclusionMode: ExclusionMode.Ignore
        anchors { top: true; bottom: true; left: true; right: true }
        color: "transparent"
        AppsLauncher {
            h24: root.h24
            id: launcher
            tr: root.tr
            loc: root.loc
            anchors.fill: parent
            apps: root.apps
            plate: root.iconPlate
            plateDark: root.iconPlateDark
            pinned: root.dockIds
            onTogglePin: (id) => root.togglePin(id)
            favourites: root.favourites
            usage: root.usage
            recent: root.keepRecent ? root.recent : []
            userName: root.userName
            theme: root.overlayTheme
            lite: root.lite
            now: root.now
            onLaunchApp: (id) => root.launch(id)
            onLaunchAction: (id, k) => root.launchAction(id, k)
            onOpenRecent: (url) => Qt.openUrlExternally(url)
            onSearchStore: (t) => Quickshell.execDetached(["udaya-store", "--search", t])
            onIntent: (w) => root.intent(w)
            onPower: (w) => root.action(w === "off" ? "off" : w)
            onClosed: launcherWin.visible = false
            fx: root.launcherPos[0]
            fy: root.launcherPos[1]
            onMoved: (x, y) => { root.launcherPos = [x, y]; launcherPosFile.setText(x.toFixed(4) + " " + y.toFixed(4) + "\n") }
        }
    }
    // where the Apps window was left (dragged by its search capsule)
    property var launcherPos: [0.5, 0.06]
    FileView {
        id: launcherPosFile
        path: root.conf + "/launcher-pos"; printErrors: false
        onLoaded: {
            const v = text().trim().split(/\s+/).map(parseFloat)
            if (v.length === 2 && !isNaN(v[0]) && !isNaN(v[1])) root.launcherPos = v
        }
    }

    // ---- the Notification Centre (click the clock) ----------------------------------------
    PanelWindow {
        id: ncWin
        visible: false
        screen: Quickshell.screens[0]
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "udaya-notes"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
        exclusionMode: ExclusionMode.Ignore
        anchors { top: true; bottom: true; left: true; right: true }
        color: "transparent"
        NotifCenter {
            id: notifCenter
            anchors.fill: parent
            notes: root.history
            theme: root.theme; lite: root.lite; silent: root.silent; tr: root.tr
            onActivated: (k) => root.activateNote(k)
            onRemoved: (k) => { root.history = root.history.filter(h => h.key !== k); root.dismissNote(k) }
            onCleared: { for (const h of root.history) root.dismissNote(h.key); root.history = [] }
            onClosed: ncWin.visible = false
        }
    }

    // ---- the top bar's small menus ------------------------------------------------------
    PanelWindow {
        id: menuWin
        visible: false
        screen: Quickshell.screens[0]
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "udaya-menu"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
        exclusionMode: ExclusionMode.Ignore
        anchors { top: true; bottom: true; left: true; right: true }
        color: "transparent"
        BarMenu {
            id: barMenu
            anchors.fill: parent
            theme: root.overlayTheme; lite: root.lite; tr: root.tr
            wifi: root.wifi && !root.flight; bluetooth: root.bluetooth
            nets: root.wifiNets; devs: root.btDevs; outs: root.sinks
            volume: root.volume; muted: root.muted; busy: root.menuBusy
            userName: root.userName; face: "file://" + root.home + "/.face"; battery: root.battery
            battLeft: root.bat && root.bat.timeToEmpty > 0 && !root.charging ? Math.floor(root.bat.timeToEmpty / 3600) + " h " + Math.round((root.bat.timeToEmpty % 3600) / 60) + " min" : ""
            onFlip: (k) => { if (k === "wifi") root.setWifi(!root.wifi); else root.setBluetooth(!root.bluetooth); refreshLater.restart() }
            onPickNet: (ssid, secure, known) => root.pickNet(ssid, secure, known)
            onPickDev: (mac, c) => root.pickDev(mac, c)
            onPickOut: (id) => root.pickOut(id)
            onSetVolume: (v) => root.setVolume(v)
            onSettings: (k) => root.action(k === "wifi" ? "network" : k)
            onAct: (a) => root.action(a)
            onClosed: menuWin.visible = false
            Timer { id: refreshLater; interval: 2500; onTriggered: root.refreshMenu(barMenu.kind) }
        }
    }

    // ---- the Control Center -------------------------------------------------------------
    PanelWindow {
        id: ccWin
        visible: false
        screen: Quickshell.screens[0]
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "udaya-control"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
        exclusionMode: ExclusionMode.Ignore
        anchors { top: true; bottom: true; left: true; right: true }
        color: "transparent"
        UdayaCC {
            id: pro
            onAskMore: (q) => root.openAsk(q)
            anchors.fill: parent
            visible: !root.ccEditing
            focus: !root.ccEditing
            Keys.onEscapePressed: pro.close()
            tr: root.tr
            theme: root.overlayTheme
            lite: root.lite
            brightness: root.brightness
            volume: root.volume
            muted: root.muted
            media: root.media
            wifi: root.wifi
            bt: root.bluetooth
            flight: root.flight
            hotspot: root.hotspot
            network: root.network
            nets: root.wifiNets
            devs: root.btDevs
            busy: root.menuBusy
            silent: root.silent
            warm: root.warm
            saver: root.powerNow === "saver"
            screens: root.screensCount
            screensMode: root.screensMode
            battery: root.battery
            charging: root.charging
            battLeft: root.bat ? root.bat.timeToEmpty : 0
            camOn: root.camOn
            micOn: root.micOn
            recording: root.recording
            recSince: root.recSince
            onHit: (id) => root.controlHit(id)
            onPickNet: (ssid, secure, known) => { if (secure && !known) pro.close(); root.pickNet(ssid, secure, known) }
            onPickDev: (mac, c) => root.pickDev(mac, c)
            onRefresh: (k) => root.refreshMenu(k)
            onSetBrightness: (v) => root.setBrightness(v)
            onSetVolume: (v) => root.setVolume(v)
            onSetMute: (on) => { if (root.sink && root.sink.audio) root.sink.audio.muted = on }
            onMedia_: (w) => {
                if (!root.player) return
                if (w === "toggle") root.player.togglePlaying()
                else if (w === "next") root.player.next()
                else root.player.previous()
            }
            onAction: (w) => root.ccAction(w)
            onClosed: if (!root.ccEditing) ccWin.visible = false
        }
        MacControl {
            id: classic
            visible: root.ccEditing
            face: "file://" + root.home + "/.face"
            tr: root.tr
            loc: root.loc
            anchors.fill: parent
            focus: root.ccEditing
            Keys.onEscapePressed: classic.close()
            userName: root.userName
            now: root.now
            theme: root.overlayTheme
            lite: root.lite
            brightness: root.brightness
            volume: root.volume
            muted: root.muted
            media: root.media
            layout: root.ccLayout
            bar: root.ccBar
            states: root.ctlStates
            onHit: (id) => root.controlHit(id)
            onMore: (id) => root.action(id === "wifi" ? "menu:wifi" : "menu:bluetooth")
            onSetBrightness: (v) => root.setBrightness(v)
            onSetVolume: (v) => root.setVolume(v)
            onMedia_: (w) => {
                if (!root.player) return
                if (w === "toggle") root.player.togglePlaying()
                else if (w === "next") root.player.next()
                else root.player.previous()
            }
            onAction: (w) => root.action(w)
            onSaveLayout: (items, barIds) => root.saveCc(items, barIds)
            onClosed: { ccWin.visible = false; root.ccEditing = false }
        }
    }

    // ---- the key sheet (Super+K) -------------------------------------------------------
    PanelWindow {
        id: keysWin
        visible: false
        screen: Quickshell.screens[0]
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "udaya-keys"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        exclusionMode: ExclusionMode.Ignore
        anchors { top: true; bottom: true; left: true; right: true }
        color: "transparent"
        KeysSheet {
            id: keys
            tr: root.tr
            loc: root.loc
            anchors.fill: parent
            theme: root.overlayTheme
            lite: root.lite
            Keys.onEscapePressed: keys.close()
            onClosed: keysWin.visible = false
        }
    }

    // ---- Ask Udaya (Super+U) ---------------------------------------------------------------
    PanelWindow {
        id: askWin
        visible: false
        screen: Quickshell.screens[0]
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "udaya-ask"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        exclusionMode: ExclusionMode.Ignore
        anchors { top: true; bottom: true; left: true; right: true }
        color: "transparent"
        AskPanel {
            id: askPanel
            tr: root.tr
            theme: root.overlayTheme
            lite: root.lite
            understand: (q) => pro.understand(q)
            onClosed: askWin.visible = false
        }
    }
    function openAsk(q) {
        if (ccWin.visible) pro.close()
        askWin.visible = true
        askPanel.open(q || "")
    }
    function toggleAsk() { if (askWin.visible) askPanel.close(); else openAsk("") }
    IpcHandler {
        target: "ask"
        function toggle(): void { root.toggleAsk() }
        function ask(q: string): void { root.openAsk(q) }
        function close(): void { if (askWin.visible) askPanel.close() }
    }

    // ---- the screens picker (Super+P) ----------------------------------------------------
    PanelWindow {
        id: screensWin
        visible: false
        screen: Quickshell.screens[0]
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "udaya-screens"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        exclusionMode: ExclusionMode.Ignore
        anchors { top: true; bottom: true; left: true; right: true }
        color: "transparent"
        ScreensPicker {
            id: screensPicker
            tr: root.tr
            theme: root.overlayTheme
            mode: root.screensMode
            count: root.screensCount
            onPick: (m) => root.setScreens(m)
            onClosed: screensWin.visible = false
        }
    }

    // ---- the theme picker (Super+Ctrl+Shift+Space) -------------------------------------
    PanelWindow {
        id: themesWin
        visible: false
        screen: Quickshell.screens[0]
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "udaya-themes"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        exclusionMode: ExclusionMode.Ignore
        anchors { top: true; bottom: true; left: true; right: true }
        color: "transparent"
        ThemePicker {
            id: themes
            tr: root.tr
            anchors.fill: parent
            current: root.themeId
            lite: root.lite
            onClosed: themesWin.visible = false
        }
    }

    // ---- the lock screen: "Reflection" on a Wayland session lock ------------------------
    WlSessionLock {
        id: sessionLock
        locked: false
        // tell the system the screen is locked (USB devices plugged in now wait: udaya-usb-gate);
        // notifications that came in while locked are cleared from the lock screen on unlock
        onLockedChanged: {
            Quickshell.execDetached(["busctl", "call", "org.freedesktop.login1", "/org/freedesktop/login1/session/auto",
                                     "org.freedesktop.login1.Session", "SetLockedHint", "b", locked ? "true" : "false"])
            if (!locked) root.lockNotes = []
        }
        WlSessionLockSurface {
            color: "black"
            LockScreen {
                h24: root.h24
                id: lockView
                tr: root.tr
                loc: root.loc
                anchors.fill: parent
                standalone: false
                locked: true
                userName: root.userName
                bgStyle: Quickshell.env("UDAYA_LOCK_STYLE") || root.lockStyle
                theme: root.theme
                lite: root.lite
                wallpaper: root.wallpaper
                photos: root.lockPhotos
                face: "file://" + root.home + "/.face"
                auth: lockAuth
                others: root.otherPeople
                notes: root.lockNotes
                previews: root.lockPreviews
                usbWaiting: root.usbWaiting
                look: root.lockLook
                onSwitchUser: Quickshell.execDetached(["env", "SHELL=/bin/sh", "pkexec", "/usr/lib/udaya/switch-user"])
                onUnlocked: {
                    sessionLock.locked = false
                    // the first unlock of the session opens the keyboard shortcuts too
                    Quickshell.execDetached(["sh", "-c", "touch \"$XDG_RUNTIME_DIR/udaya-unlocked\"; hyprctl dispatch submap reset"])
                }
                Component.onCompleted: Qt.callLater(() => { lockView.reset(); lockView.viewVisible = true })
            }
            // one PAM conversation per screen, so each lock view answers only its own
            PamAuth { id: lockAuth }
            // a saved fingerprint unlocks too (main screen only: one reader)
            FingerAuth {
                id: fingerAuth
                active: sessionLock.locked && screen === Quickshell.screens[0]
                enabled_: root.fingerOn
                onRunningChanged: if (running) lockAuth.infoMessage = root.tr("lk_finger")
                onSucceeded: lockAuth.succeeded()
            }
        }
    }

    // ---- on-screen display, above the dock ---------------------------------------------
    PanelWindow {
        screen: Quickshell.screens[0]
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "udaya-osd"
        exclusionMode: ExclusionMode.Ignore
        anchors { bottom: true }
        margins.bottom: 110
        implicitWidth: osdView.width
        implicitHeight: osdView.height
        color: "transparent"
        mask: Region { }                    // never takes clicks
        Osd { id: osdView; theme: root.theme; lite: root.lite }
    }

    // ---- notifications, top right -------------------------------------------------------
    PanelWindow {
        visible: root.toastItems.length > 0 && !ncWin.visible
        screen: Quickshell.screens[0]
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "udaya-notifications"
        exclusionMode: ExclusionMode.Ignore
        anchors { top: true; right: true }
        implicitWidth: 400
        implicitHeight: 600
        color: "transparent"
        // only the pop-ups themselves take clicks
        mask: Region { item: toastArea }
        Item { id: toastArea; width: 400; height: toastsView.childrenRect.height + 36 }
        Toasts {
            id: toastsView
            anchors.fill: parent
            items: root.toastItems
            tr: root.tr
            theme: root.theme
            lite: root.lite
            onActivated: (k) => root.activateNote(k)
            onDismissed: (k) => root.dismissNote(k)
        }
    }
}
