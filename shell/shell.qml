// udaya-shell: the Udaya OS desktop, run by Quickshell on top of KWin.
// Start: qs -p /usr/share/udaya-shell
//
//   wallpaper + clock card   (Background layer, every screen)
//   dock                     (Top layer, every screen)
//   Sunrise launcher         (Overlay, Meta / dock sun / `qs ipc call launcher toggle`)
//   Control Center           (Overlay, dock status / Meta+A / `qs ipc call control toggle`)
//   notifications            (Overlay, top right)
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import Quickshell.Services.Mpris
import Quickshell.Services.Notifications
import Quickshell.Services.SystemTray
import QtQuick
import "sun.js" as Sun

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
    property var theme: null
    FileView {
        path: root.conf + "/theme"; watchChanges: true; printErrors: false
        onLoaded: root._savedTheme = text().trim(); onLoadFailed: root._savedTheme = ""; onFileChanged: reload()
    }
    FileView {
        path: Qt.resolvedUrl("themes/" + root.themeId + ".json").toString().replace("file://", "")
        printErrors: false
        onLoaded: { try { root.theme = JSON.parse(text()) } catch (e) { root.theme = null } }
        onLoadFailed: root.theme = null
    }
    property string wallpaper: Quickshell.env("UDAYA_WALLPAPER") || _savedWallpaper
    property string _savedWallpaper: ""
    FileView {
        path: root.conf + "/wallpaper"; watchChanges: true; printErrors: false
        onLoaded: root._savedWallpaper = text().trim(); onLoadFailed: root._savedWallpaper = ""; onFileChanged: reload()
    }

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
    property var coords: null
    FileView { path: "/etc/timezone"; printErrors: false; onLoaded: root.timeZone = text().trim() }
    FileView {
        path: "/usr/share/zoneinfo/zone1970.tab"; printErrors: false
        onLoaded: root.coords = Sun.zoneCoords(text(), root.timeZone || "Asia/Kolkata")
    }
    property date now: new Date()
    Timer { interval: 15000; running: true; repeat: true; onTriggered: root.now = new Date() }

    // ---- apps -----------------------------------------------------------------
    readonly property var palette: ["#6b5bd6", "#e0573f", "#2f9de0", "#2f7fd0", "#f08a24", "#1f9a60", "#d94f7a", "#3a6fd6", "#b8463c", "#2c7a5a", "#8a5bd6", "#c2457a"]
    function colorFor(id) { let h = 0; for (let i = 0; i < id.length; i++) h = (h * 31 + id.charCodeAt(i)) >>> 0; return palette[h % palette.length] }
    readonly property var apps: {
        const out = []
        for (const e of DesktopEntries.applications.values) {
            if (e.noDisplay) continue
            out.push({
                id: e.id, name: e.name, generic: e.genericName || "",
                icon: e.icon ? Quickshell.iconPath(e.icon, true) : "",
                color: colorFor(e.id), cats: e.categories || [],
                keywords: (e.keywords || []).join(" "),
                actions: (e.actions || []).map(a => a.name)
            })
        }
        return out
    }
    function launch(id) {
        const e = DesktopEntries.byId(id)
        if (e) e.execute(); else Quickshell.execDetached(["gtk-launch", id])
    }
    function launchAction(id, k) {
        const e = DesktopEntries.byId(id)
        if (e && e.actions && e.actions[k]) e.actions[k].execute()
    }
    readonly property var favourites: ["org.kde.dolphin", "firefox-esr", "org.kde.discover", "libreoffice-writer", "vlc",
                                       "libreoffice-calc", "org.udaya.welcome", "org.kde.konsole", "systemsettings"]

    // Field themes bring their own dock apps; ones not installed are left out
    // (UDAYA_PREVIEW=1 keeps them all, for screenshots)
    readonly property var fieldApps: {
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

    // open windows, from the udaya-windows KWin script (via org.udaya.Shell)
    property var windows: []
    FileView {
        id: windowsFile
        path: root.home + "/.cache/udaya/windows.json"
        watchChanges: true; printErrors: false
        onFileChanged: reload()
        onLoaded: { try { root.windows = JSON.parse(text()) } catch (e) { } }
    }
    function windowAction(id, what) {
        const n = what === "minimize" ? 2 : 0
        Quickshell.execDetached(["dbus-send", "--session", "--type=method_call", "--dest=org.kde.KWin", "/WindowsRunner",
                                 "org.kde.krunner1.Run", "string:" + n + "_" + id, "string:"])
    }

    // tray icons of running apps
    readonly property var trayItems: SystemTray.items.values
    readonly property var tray: trayItems.map(i => ({ icon: i.icon, title: i.tooltipTitle || i.title }))
    function trayClick(i, button, x, y, win) {
        const it = trayItems[i]
        if (!it) return
        if (button === 2 && it.hasMenu) it.display(win, x, y)
        else if (button === 3) it.secondaryActivate()
        else if (it.onlyMenu && it.hasMenu) it.display(win, x, y)
        else it.activate()
    }

    // on-screen display: PowerDevil and the volume keys call org.kde.plasmashell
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
                const fresh = lastT > 0 || (Date.now() / 1000 - e.t) < 2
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
        onTriggered: { windowsFile.reload(); osdFile.reload() }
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
    FileView { path: root.conf + "/silent"; printErrors: false; onLoaded: root.silent = text().trim() === "1" }
    FileView { path: root.conf + "/mode"; printErrors: false; onLoaded: root.mode = text().trim() || "everyday" }
    FileView { path: root.conf + "/warm"; printErrors: false; onLoaded: root.warm = text().trim() === "1" }

    Process {
        id: probe
        command: ["sh", "-c",
            "nmcli -t -f WIFI g 2>/dev/null | head -n1; " +
            "nmcli -t -f NAME,TYPE c show --active 2>/dev/null | grep -v ':loopback' | head -n1 | cut -d: -f1; " +
            "(bluetoothctl show 2>/dev/null | grep -q 'Powered: yes') && echo bt-on || echo bt-off; " +
            "brightnessctl -m 2>/dev/null | head -n1 | cut -d, -f4"]
        stdout: StdioCollector {
            onStreamFinished: {
                const l = text.split("\n")
                root.wifi = (l[0] || "").trim() === "enabled"
                root.network = (l[1] || "").trim()
                root.bluetooth = (l[2] || "").trim() === "bt-on"
                const b = parseInt((l[3] || "").replace("%", ""))
                root.brightness = isNaN(b) ? -1 : b / 100
            }
        }
    }
    Timer {
        interval: ccWin.visible ? 3000 : 20000; running: true; repeat: true; triggeredOnStart: true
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
        sh("kwriteconfig6 --file kwinrc --group NightColor --key Active " + on + " && " +
           "kwriteconfig6 --file kwinrc --group NightColor --key Mode Constant && " +
           "kwriteconfig6 --file kwinrc --group NightColor --key NightTemperature 3400 && " +
           "dbus-send --session --type=method_call --dest=org.kde.KWin /KWin org.kde.KWin.reconfigure")
    }
    function setSilent(on) { root.silent = on; saveFlag("silent", on ? 1 : 0) }
    function setLite(on) { root.userLite = on; saveFlag("lite", on ? 1 : 0) }
    function setBluetooth(on) {
        root.bluetooth = on
        sh(on ? "rfkill unblock bluetooth; sleep 0.5; bluetoothctl power on" : "bluetoothctl power off")
        reprobe()
    }
    function setWifi(on) { root.wifi = on; sh("nmcli radio wifi " + (on ? "on" : "off")); reprobe() }
    function setFlight(on) {
        root.flight = on
        sh(on ? "nmcli radio all off; rfkill block bluetooth" : "nmcli radio all on; rfkill unblock bluetooth")
        reprobe()
    }
    function toggle(what) {
        switch (what) {
        case "wifi": setWifi(!wifi); break
        case "bluetooth": setBluetooth(!bluetooth); break
        case "silent": setSilent(!silent); break
        case "warm": setWarm(!warm); break
        case "flight": setFlight(!flight); break
        case "lite": setLite(!userLite); break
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
        sh("command -v powerprofilesctl >/dev/null && powerprofilesctl set " + P.profile)
        mode = m; saveFlag("mode", m)
    }
    function action(what) {
        switch (what) {
        case "lock": sh("loginctl lock-session"); break
        case "settings": Quickshell.execDetached(["systemsettings"]); break
        case "network": Quickshell.execDetached(["kcmshell6", "kcm_networkmanagement"]); break
        case "bluetooth": Quickshell.execDetached(["kcmshell6", "kcm_bluetooth"]); break
        case "restart": sh("dbus-send --session --type=method_call --dest=org.kde.Shutdown /Shutdown org.kde.Shutdown.logoutAndReboot || systemctl reboot"); break
        case "off": sh("dbus-send --session --type=method_call --dest=org.kde.Shutdown /Shutdown org.kde.Shutdown.logoutAndShutdown || systemctl poweroff"); break
        }
    }
    function intent(what) {
        if (what.indexOf("mode:") === 0) { applyMode(what.slice(5)); return }
        switch (what) {
        case "wifi": action("network"); break
        case "bluetooth": action("bluetooth"); break
        case "screenshot": Quickshell.execDetached(["spectacle"]); break
        case "music": {
            const p = apps.find(a => a.cats.indexOf("Player") >= 0 || a.cats.indexOf("Audio") >= 0)
            if (p) launch(p.id); break
        }
        case "theme-next": Quickshell.execDetached(["udaya-theme", "next"]); break
        case "updates": Quickshell.execDetached(["plasma-discover", "--mode", "update"]); break
        case "store": Quickshell.execDetached(["plasma-discover"]); break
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
            if (root.silent && !critical) return
            const icon = n.image || (n.appIcon ? (n.appIcon.indexOf("/") === 0 ? "file://" + n.appIcon : Quickshell.iconPath(n.appIcon, true)) : "")
            root.toastItems = root.toastItems.concat([{ key: n.id, app: n.appName, summary: n.summary, body: n.body, iconUrl: icon, urgent: critical }]).slice(-4)
            if (!critical) dropLater(n.id, n.expireTimeout > 0 ? n.expireTimeout * 1000 : 6000)
            n.closed.connect(() => root.dropToast(n.id))
        }
    }
    function dropToast(key) { toastItems = toastItems.filter(t => t.key !== key) }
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
    }
    IpcHandler {
        target: "control"
        function toggle(): void { root.toggleControl() }
    }
    function toggleLauncher() {
        if (launcherWin.visible) { launcher.close(); return }
        if (ccWin.visible) cc.close()
        launcherWin.visible = true
        launcher.open()
    }
    function toggleControl() {
        if (ccWin.visible) { cc.close(); return }
        if (launcherWin.visible) launcher.close()
        reprobe()
        ccWin.visible = true
        cc.open()
        cc.forceActiveFocus()
    }

    // ---- per screen: wallpaper, clock card, dock ------------------------------------
    Variants {
        model: Quickshell.screens

        Scope {
            id: perScreen
            required property var modelData

            PanelWindow {
                screen: perScreen.modelData
                WlrLayershell.layer: WlrLayer.Background
                WlrLayershell.namespace: "udaya-wallpaper"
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
                ClockCard {
                    x: 56; y: 56
                    now: root.now
                    userName: root.userName
                    lat: root.coords ? root.coords.lat : 17.38
                    lon: root.coords ? root.coords.lon : 78.48
                    theme: root.theme
                    lite: root.lite
                }
            }

            PanelWindow {
                id: dockWin
                screen: perScreen.modelData
                WlrLayershell.layer: WlrLayer.Top
                WlrLayershell.namespace: "udaya-dock"
                anchors { bottom: true }
                exclusiveZone: 84
                implicitWidth: dock.implicitWidth
                implicitHeight: dock.implicitHeight
                color: "transparent"
                Dock {
                    id: dock
                    anchors.fill: parent
                    lite: root.lite
                    theme: root.theme
                    fieldApps: root.fieldApps
                    netOn: root.wifi && !root.flight && root.network !== ""
                    battery: root.battery
                    muted: root.muted
                    silent: root.silent
                    iconSource: function (name) { return Quickshell.iconPath(name, true) }
                    windows: root.windows
                    entryInfo: function (id) {
                        const e = DesktopEntries.byId(id) || DesktopEntries.byId(id.toLowerCase())
                        return e ? { name: e.name, icon: e.icon } : null
                    }
                    onWindowAction: (id, what) => root.windowAction(id, what)
                    tray: root.tray
                    onTrayClicked: (i, b, x, y) => root.trayClick(i, b, x, y, dockWin)
                    onLaunch: (appId) => root.launch(appId)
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
        Launcher {
            id: launcher
            anchors.fill: parent
            apps: root.apps
            favourites: root.favourites
            recent: root.recent
            userName: root.userName
            theme: root.theme
            lite: root.lite
            now: root.now
            onLaunchApp: (id) => root.launch(id)
            onLaunchAction: (id, k) => root.launchAction(id, k)
            onOpenRecent: (url) => Qt.openUrlExternally(url)
            onSearchStore: (t) => Quickshell.execDetached(["plasma-discover", "--search", t])
            onIntent: (w) => root.intent(w)
            onPower: (w) => root.action(w === "off" ? "off" : w)
            onClosed: launcherWin.visible = false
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
        ControlCenter {
            id: cc
            anchors.fill: parent
            focus: true
            Keys.onEscapePressed: cc.close()
            userName: root.userName
            now: root.now
            theme: root.theme
            lite: root.lite
            network: root.network
            battery: root.battery
            charging: root.charging
            wifi: root.wifi
            bluetooth: root.bluetooth
            silent: root.silent
            warm: root.warm
            flight: root.flight
            liteMode: root.lite
            brightness: root.brightness
            volume: root.volume
            muted: root.muted
            media: root.media
            mode: root.mode
            onPickMode: (m) => root.applyMode(m)
            onToggle: (w) => root.toggle(w)
            onSetBrightness: (v) => root.setBrightness(v)
            onSetVolume: (v) => root.setVolume(v)
            onMedia_: (w) => {
                if (!root.player) return
                if (w === "toggle") root.player.togglePlaying()
                else if (w === "next") root.player.next()
                else root.player.previous()
            }
            onAction: (w) => root.action(w)
            onClosed: ccWin.visible = false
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
        visible: root.toastItems.length > 0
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
            theme: root.theme
            lite: root.lite
            onActivated: (k) => root.activateNote(k)
            onDismissed: (k) => root.dismissNote(k)
        }
    }
}
