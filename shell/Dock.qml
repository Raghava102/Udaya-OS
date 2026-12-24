// Udaya dock: a floating pill at the bottom. Plain QtQuick; the shell
// passes in icon lookup and launching (see shell.qml).
import QtQuick
import "icons.js" as Ic

Item {
    id: dock

    // [{ id: desktop-file id, name, color, icon: theme icon name }]
    property var apps: [
        { id: "org.udaya.files", name: tr("d_files"), color: "#6b5bd6", icon: "org.udaya.files" },
        { id: "firefox-esr", name: "Firefox", color: "#e0573f", icon: "firefox-esr" },
        { id: "org.udaya.store", name: tr("d_store"), color: "#2f9de0", icon: "org.udaya.store" },
        { id: "libreoffice-writer", name: tr("d_writer"), color: "#2f7fd0", icon: "libreoffice-writer" },
        { id: "foot", name: tr("d_terminal"), color: "#3a3155", icon: "foot" },
        { id: "org.udaya.settings", name: tr("d_settings"), color: "#7a7090", icon: "org.udaya.settings" }
    ]
    // A field theme's apps (Developer, Student, ...) replace the default set
    property var fieldApps: null
    readonly property var shownApps: fieldApps !== null && fieldApps !== undefined ? fieldApps : apps   // [] = the user unpinned everything
    // Theme icon name -> image URL ("" = draw a letter tile)
    property var iconSource: function (name) { return ""; }
    property bool lite: false
    property var theme: null
    // Udaya icons (Pro line): names the Udaya set draws fill the whole tile; any other
    // app's icon sits on a plate (or as it is, if the user turned the plate off)
    property var ownIcons: []
    property bool plate: true
    property bool plateDark: false
    function kindFor(name) { return dock.ownIcons.indexOf(name) >= 0 ? 1 : (dock.plate ? 2 : 3) }
    readonly property color pillColor: theme ? Qt.alpha(theme.dock.pill, theme.dock.pillAlpha) : Qt.rgba(28 / 255, 23 / 255, 48 / 255, 0.78)
    readonly property color borderColor: theme ? Qt.alpha(theme.dock.border, 0.35) : Qt.rgba(1, 0.86, 0.75, 0.18)
    readonly property color textColor: theme ? theme.dock.text : "#fff5eb"
    readonly property color launcherTile: theme ? theme.dock.launcherTile : "#241c45"
    readonly property color accent: theme ? theme.accent : "#ff8a4c"
    property string clockText: Qt.formatTime(new Date(), h24 ? "HH:mm" : "h:mm AP")
    property string dateText: Qt.formatDate(new Date(), "dd/MM/yy")

    // status shown on the right; clicking it opens the Control Center
    property bool netOn: true
    property int battery: -1
    property bool muted: false
    property bool silent: false
    property bool h24: false
    property var tr: function (k) { return k }      // words in the user's language (from shell.qml)
    property var loc: Qt.locale()
    property bool showStatus: true    // off when the top bar shows wifi/battery/clock

    // open windows (Wayland toplevels): [{ id, title, app, desktop, active, minimized }]
    property var windows: []
    // desktop id -> { name, icon } for running apps that aren't pinned
    property var entryInfo: function (id) { return null; }

    signal launch(string appId)
    property var launching: ({})            // appId -> time it was started (shell.qml)
    // right-click on an app: (id, is it pinned, its window ids, x, y in this item)
    signal appMenu(string appId, bool pinned, var winIds, real x, real y)
    signal launcherRequested()
    signal controlRequested()
    signal windowAction(string windowId, string what)   // activate | minimize
    // tray icons of running apps (Discord, Steam, …): [{ icon, title }]
    property var tray: []
    signal trayClicked(int index, int button, real x, real y)

    function norm(s) { return (s || "").toLowerCase().replace(/\.desktop$/, "") }
    function winsFor(appId) {
        const a = norm(appId), tail = a.split(".").pop()
        return windows.filter(w => norm(w.desktop) === a || norm(w.app) === a || (tail.length > 2 && norm(w.app) === tail))
    }
    // apps that are open but not in the dock
    readonly property var extraApps: {
        const pinned = shownApps.map(x => norm(x.id))
        const seen = {}, out = []
        for (const w of windows) {
            const id = norm(w.desktop) || norm(w.app)
            if (!id || seen[id]) continue
            if (pinned.some(p => winsFor(p).indexOf(w) >= 0)) continue
            seen[id] = true
            const info = entryInfo(w.desktop || w.app)
            out.push({ id: w.desktop || w.app, name: info ? info.name : (w.app || w.title), color: "#3a3155", icon: info ? info.icon : (w.app || "") })
        }
        return out
    }
    function clickApp(appId) {
        const ws = winsFor(appId)
        if (!ws.length) { launch(appId); return }
        const act = ws.find(w => w.active && !w.minimized)
        if (act && ws.length === 1) { windowAction(act.id, "minimize"); return }
        // bring up the next one that isn't in front
        const i = act ? (ws.indexOf(act) + 1) % ws.length : 0
        windowAction(ws[i].id, "activate")
    }

    implicitWidth: pill.width + 40
    implicitHeight: 130  // room above the pill for name bubbles

    Timer {
        interval: 10000; running: true; repeat: true
        onTriggered: { dock.clockText = Qt.formatTime(new Date(), dock.h24 ? "HH:mm" : "h:mm AP"); dock.dateText = Qt.formatDate(new Date(), "dd/MM/yy"); }
    }

    Rectangle {
        id: pill
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 14
        height: 70
        width: row.width + 28
        radius: 22
        color: dock.pillColor
        border.color: dock.borderColor
        Behavior on color { ColorAnimation { duration: 600 } }
        Behavior on border.color { ColorAnimation { duration: 600 } }
        border.width: 1

        // slides up into place at login
        // (only once, at login: switching Lite mode later must never move it)
        transform: Translate { id: rise; y: 0 }
        Component.onCompleted: if (!dock.lite) { rise.y = 90; riseAnim.start() }
        NumberAnimation { id: riseAnim; target: rise; property: "y"; to: 0; duration: 700; easing.type: Easing.OutBack; easing.overshoot: 0.9 }

        Row {
            id: row
            anchors.centerIn: parent
            spacing: 10

            // the Udaya logo: opens Apps (drawn by hand only if the icon theme is missing)
            DockTile {
                id: logoTile
                kind: 1
                tileColor: dock.launcherTile
                iconUrl: dock.iconSource("udaya-logo")
                label: "Udaya"
                lite: dock.lite
                onClicked: dock.launcherRequested()
                Item {
                    anchors.fill: parent
                    visible: !logoTile.iconReady
                    Rectangle { // half sun
                        width: 30; height: 15; radius: 0
                        anchors.horizontalCenter: parent.horizontalCenter; y: 13
                        color: "transparent"; clip: true
                        Rectangle { width: 30; height: 30; radius: 15; color: dock.accent }
                    }
                    Repeater {
                        model: [[24, 31, 30], [27, 37, 22], [29, 43, 14]]
                        Rectangle {
                            required property var modelData
                            x: (48 - modelData[2]) / 2; y: modelData[1] - 2
                            width: modelData[2]; height: 3; radius: 1.5
                            color: "#ff6b61"; opacity: 1 - (modelData[1] - 31) / 18
                        }
                    }
                }
            }
            Rectangle { width: 1; height: 34; anchors.verticalCenter: parent.verticalCenter; color: Qt.rgba(1, 1, 1, 0.16) }

            Repeater {
                model: dock.shownApps
                DockTile {
                    required property var modelData
                    readonly property var ws: dock.winsFor(modelData.id)
                    tileColor: modelData.color
                    label: modelData.name
                    iconUrl: dock.iconSource(modelData.icon)
                    kind: dock.kindFor(modelData.icon)
                    lite: dock.lite
                    running: ws.length
                    // hops while it opens, until its window shows; never again when it closes
                    // (the launch was remembered for 12 s, so closing an app soon after
                    // opening it made its icon jump up and down)
                    launchedAt: dock.launching[modelData.id] || 0
                    active: ws.some(w => w.active && !w.minimized)
                    accent: dock.accent
                    onClicked: dock.clickApp(modelData.id)
                    onMenu: (x, y) => dock.appMenu(modelData.id, true, ws.map(w => w.id), x, y)
                }
            }

            // open apps that aren't pinned
            Rectangle { visible: dock.extraApps.length > 0; width: 1; height: 34; anchors.verticalCenter: parent.verticalCenter; color: Qt.rgba(1, 1, 1, 0.16) }
            Repeater {
                model: dock.extraApps
                DockTile {
                    required property var modelData
                    readonly property var ws: dock.winsFor(modelData.id)
                    tileColor: modelData.color
                    label: modelData.name
                    iconUrl: dock.iconSource(modelData.icon)
                    kind: dock.kindFor(modelData.icon)
                    lite: dock.lite
                    running: ws.length
                    // hops while it opens, until its window shows; never again when it closes
                    // (the launch was remembered for 12 s, so closing an app soon after
                    // opening it made its icon jump up and down)
                    launchedAt: dock.launching[modelData.id] || 0
                    active: ws.some(w => w.active && !w.minimized)
                    accent: dock.accent
                    onClicked: dock.clickApp(modelData.id)
                    onMenu: (x, y) => dock.appMenu(modelData.id, false, ws.map(w => w.id), x, y)
                }
            }

            Rectangle { width: 1; height: 34; anchors.verticalCenter: parent.verticalCenter; color: Qt.rgba(1, 1, 1, 0.16) }

            Rectangle {
                id: status
                visible: dock.showStatus
                anchors.verticalCenter: parent.verticalCenter
                width: statusRow.width + 20; height: 50; radius: 16
                color: statusMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.1) : "transparent"
                Row {
                    id: statusRow
                    anchors.centerIn: parent
                    spacing: 10
                    Repeater {
                        model: dock.tray
                        Image {
                            required property var modelData
                            required property int index
                            anchors.verticalCenter: parent.verticalCenter
                            width: 18; height: 18
                            sourceSize: Qt.size(36, 36)
                            source: modelData.icon || ""
                            smooth: true
                            MouseArea {
                                anchors.fill: parent
                                anchors.margins: -4
                                acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                                onClicked: (m) => {
                                    const p = mapToItem(dock, m.x, m.y)
                                    dock.trayClicked(index, m.button === Qt.RightButton ? 2 : m.button === Qt.MiddleButton ? 3 : 1, p.x, p.y)
                                }
                            }
                        }
                    }
                    LineIcon { anchors.verticalCenter: parent.verticalCenter; width: 16; height: 16; d: dock.netOn ? Ic.I.wifi : Ic.I.wifiOff; color: dock.textColor }
                    LineIcon { anchors.verticalCenter: parent.verticalCenter; width: 16; height: 16; d: dock.muted ? Ic.I.mute : Ic.I.volume; color: dock.textColor }
                    LineIcon { visible: dock.silent; anchors.verticalCenter: parent.verticalCenter; width: 16; height: 16; d: Ic.I.bellOff; color: dock.textColor }
                    Text {
                        visible: dock.battery >= 0
                        anchors.verticalCenter: parent.verticalCenter
                        text: dock.battery + "%"
                        color: dock.battery < 20 ? "#ff6b61" : dock.textColor
                        font.pixelSize: 12; font.weight: Font.DemiBold; font.family: "Inter"
                    }
                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 1
                        Text { text: dock.clockText; color: dock.textColor; font.pixelSize: 15; font.weight: Font.DemiBold; font.family: "Inter" }
                        Text { text: dock.dateText; color: dock.textColor; opacity: 0.65; font.pixelSize: 11; font.family: "Inter" }
                    }
                }
                MouseArea { id: statusMouse; z: -1; anchors.fill: parent; hoverEnabled: true; onClicked: dock.controlRequested() }
            }
        }
    }

    component DockTile: Item {
        id: tile
        property color tileColor: "#3a3155"
        property int kind: 0        // 1 Udaya icon (fills the tile) · 2 on a plate · 3 as it is · 0 colour tile
        readonly property bool iconReady: img.status === Image.Ready
        property string label: ""
        property url iconUrl: ""
        property bool lite: false
        property int running: 0
        property bool active: false
        property real launchedAt: 0         // when it was started from the dock or Apps
        property real shownAt: 0            // when its window last appeared
        onRunningChanged: if (running > 0) shownAt = Date.now()
        readonly property bool bouncing: launchedAt > 0 && running === 0 && shownAt < launchedAt
        property color accent: "#ff8a4c"
        default property alias content: holder.data
        // opening: the icon hops until the window shows
        transform: Translate { id: hop }
        SequentialAnimation {
            running: tile.bouncing && !tile.lite
            loops: Animation.Infinite
            NumberAnimation { target: hop; property: "y"; to: -16; duration: 260; easing.type: Easing.OutQuad }
            NumberAnimation { target: hop; property: "y"; to: 0; duration: 260; easing.type: Easing.InQuad }
            PauseAnimation { duration: 80 }
            onRunningChanged: if (!running) hop.y = 0
        }
        signal clicked()
        signal menu(real x, real y)

        width: 48; height: 48
        anchors.verticalCenter: parent ? parent.verticalCenter : undefined

        Rectangle {
            id: face
            width: 48; height: 48; radius: tile.kind === 2 ? 13 : 14
            color: tile.kind === 1 ? (tile.iconReady ? "transparent" : tile.tileColor)
                 : tile.kind === 2 ? (dock.plateDark ? "#2b2d35" : "#eceef3")
                 : tile.kind === 3 ? "transparent" : tile.tileColor
            border.width: tile.kind === 2 ? 1 : 0
            border.color: dock.plateDark ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(1, 1, 1, 0.7)
            gradient: tile.kind === 2 ? plateGrad : null
            Gradient {
                id: plateGrad
                GradientStop { position: 0; color: dock.plateDark ? "#3a3c46" : "#f7f8fb" }
                GradientStop { position: 1; color: dock.plateDark ? "#1d1e24" : "#d8dce4" }
            }
            y: mouse.containsMouse ? -8 : 0
            scale: mouse.pressed ? 0.92 : (mouse.containsMouse ? 1.12 : 1)
            Behavior on y { enabled: !tile.lite; NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
            Behavior on scale { enabled: !tile.lite; NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

            Image {
                id: img
                anchors.centerIn: parent
                width: tile.kind === 1 ? 48 : tile.kind === 2 ? 34 : tile.kind === 3 ? 44 : 32
                height: width
                sourceSize: Qt.size(96, 96)
                source: tile.iconUrl
                visible: status === Image.Ready
                smooth: true
            }
            Text {
                anchors.centerIn: parent
                visible: !img.visible && holder.children.length === 0
                text: tile.label.charAt(0)
                color: tile.kind === 2 && !dock.plateDark ? "#3a3d46" : "white"; font.pixelSize: 20; font.weight: Font.Bold; font.family: "Inter"
            }
            Item { id: holder; anchors.fill: parent }
        }

        // running: a dot per window (up to 3); the window in front gets a bar
        Row {
            anchors.horizontalCenter: face.horizontalCenter
            y: 52
            spacing: 3
            visible: tile.running > 0
            Repeater {
                model: tile.active ? 1 : Math.min(tile.running, 3)
                Rectangle {
                    width: tile.active ? 16 : 5; height: 5; radius: 2.5
                    color: tile.active ? tile.accent : Qt.rgba(1, 1, 1, 0.75)
                    Behavior on width { NumberAnimation { duration: 200 } }
                }
            }
        }

        // name bubble on hover
        Rectangle {
            visible: mouse.containsMouse
            anchors.horizontalCenter: face.horizontalCenter
            anchors.bottom: face.top; anchors.bottomMargin: 10
            width: tip.implicitWidth + 16; height: 26; radius: 8
            color: Qt.rgba(20 / 255, 14 / 255, 40 / 255, 0.92)
            Text { id: tip; anchors.centerIn: parent; text: tile.label; color: "#fff5eb"; font.pixelSize: 12; font.family: "Inter" }
        }

        MouseArea {
            id: mouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: (m) => {
                if (m.button === Qt.RightButton) { const p = tile.mapToItem(dock, m.x, m.y); tile.menu(p.x, p.y) }
                else tile.clicked()
            }
        }
    }
}
