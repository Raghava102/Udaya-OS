// Udaya Installer: the first thing the live USB shows.
// Start: qs -p /usr/share/udaya-installer   (from /usr/lib/udaya/desktop, live only)
// Quits with "Try it first" (the desktop then starts); reboots after installing.
//
// The work is done by /usr/lib/udaya/installer/engine (root, via sudo -n):
//   engine --disks           -> {"uefi": bool, "disks": [{path,size,name,transport,removable,bigEnough}]}
//   engine  (JSON on stdin)  -> {"step","pct","msg"} lines, then {"done": true} or {"error": "..."}
// Previews: UDAYA_ENGINE=<path to engine>, UDAYA_INSTALLER_DEMO=1 (fake progress),
//           qs -p installer ipc call installer page <n>
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import QtQuick.Shapes
import QtQuick.Effects

ShellRoot {
    id: root

    readonly property string engine: Quickshell.env("UDAYA_ENGINE") || "/usr/lib/udaya/installer/engine"
    readonly property bool demo: Quickshell.env("UDAYA_INSTALLER_DEMO") === "1"
    function asRoot(args) {
        return ["sh", "-c", '[ "$(id -u)" = 0 ] && exec "$@" || exec sudo -n "$@"', "engine"].concat(args)
    }

    // ---- what the user picks ------------------------------------------------------
    property int page: 0          // 0 welcome, 1 language, 2 time zone, 3 you, 4 disk, 5 summary, 6 installing, 7 done, 8 error
    property string language: "en"
    property string keyboard: "us"
    property string timezone: "Asia/Kolkata"
    property string fullname: ""
    property string username: ""
    property bool userEdited: false
    property string password: ""
    property string password2: ""
    property string hostname: "udaya"
    property string disk: ""
    property bool encrypt: true
    property bool uefi: true
    property var disks: []

    // ---- words in 8 languages (strings.json, made by i18n/make.py) ----------------
    property var i18n: ({})
    FileView {
        path: Qt.resolvedUrl("strings.json").toString().replace("file://", ""); printErrors: false
        onLoaded: { try { root.i18n = JSON.parse(text()).strings } catch (e) { root.i18n = {} } }
    }
    function tr(key) {
        const row = i18n[key]
        return row ? (row[language] || row.en) : key
    }
    // the engine reports progress in English; show it in the chosen language
    readonly property var stepKeys: ({
        "Starting": "p_disk", "Preparing the disk": "p_disk", "Making the file systems": "p_disk",
        "Locking the disk with your password": "p_disk", "Mounting": "p_disk", "Copying Udaya OS": "p_copy",
        "Setting up your system": "p_setup", "Language and keyboard": "p_setup", "Creating your account": "p_setup",
        "Removing the live-USB tools": "p_setup", "Making the disk start up": "p_boot", "Installing the boot menu": "p_boot",
        "Finishing": "p_finish", "Udaya OS is installed": "done_title"
    })
    function saveLanguage() {
        Quickshell.execDetached(["sh", "-c", 'mkdir -p "$HOME/.config/udaya" && printf "%s\n" "$1" > "$HOME/.config/udaya/language"', "x", langObj.lang])
    }

    readonly property var languages: [
        { id: "en", name: "English", native: "English", locale: "en_IN.UTF-8", lang: "en_IN:en" },
        { id: "te", name: "Telugu", native: "తెలుగు", locale: "te_IN", lang: "te:en" },
        { id: "hi", name: "Hindi", native: "हिन्दी", locale: "hi_IN", lang: "hi:en" },
        { id: "ta", name: "Tamil", native: "தமிழ்", locale: "ta_IN", lang: "ta:en" },
        { id: "kn", name: "Kannada", native: "ಕನ್ನಡ", locale: "kn_IN", lang: "kn:en" },
        { id: "ml", name: "Malayalam", native: "മലയാളം", locale: "ml_IN", lang: "ml:en" },
        { id: "mr", name: "Marathi", native: "मराठी", locale: "mr_IN", lang: "mr:en" },
        { id: "bn", name: "Bengali", native: "বাংলা", locale: "bn_IN", lang: "bn:en" }
    ]
    readonly property var keyboards: [
        { id: "us", name: "English (US)", note: "" },
        { id: "gb", name: "English (UK)", note: "£" },
        { id: "in:eng", name: "English (India, ₹)", note: "AltGr+4 = ₹" },
        { id: "us:intl", name: "English (US, international)", note: "é ü ñ" }
    ]
    readonly property var langObj: languages.find(l => l.id === language) || languages[0]

    // time zones from the system list
    property var zones: []
    property string zoneQuery: ""
    FileView {
        path: "/usr/share/zoneinfo/zone1970.tab"; printErrors: false
        onLoaded: {
            const out = []
            for (const l of text().split("\n")) {
                if (!l || l[0] === "#") continue
                const z = l.split("\t")[2]
                if (z) out.push(z)
            }
            out.sort()
            root.zones = out
        }
    }
    readonly property var zoneMatches: {
        const q = zoneQuery.toLowerCase().replace(/ /g, "_")
        const list = q ? zones.filter(z => z.toLowerCase().indexOf(q) >= 0) : ["Asia/Kolkata", "Asia/Dubai", "Asia/Singapore", "Europe/London", "America/New_York", "America/Los_Angeles", "Australia/Sydney"]
        return list.slice(0, 7)
    }

    // ---- disks -------------------------------------------------------------------------
    Process {
        id: diskProbe
        command: root.asRoot([root.engine, "--disks"])
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const d = JSON.parse(text)
                    root.uefi = d.uefi
                    root.disks = d.disks
                    const ok = d.disks.filter(x => x.bigEnough)
                    if (!root.disk && ok.length) root.disk = ok.sort((a, b) => (a.removable - b.removable) || (b.size - a.size))[0].path
                } catch (e) { root.disks = [] }
            }
        }
    }
    function gb(bytes) { return bytes >= 1e12 ? (bytes / 1e12).toFixed(1) + " TB" : Math.round(bytes / 1e9) + " GB" }
    readonly property var diskObj: disks.find(d => d.path === disk) || null

    // ---- fingerprint / face: what this computer has (engine --auth) ----------------------
    property var auth: ({ fingerprint: false, reader: "", face: "" })
    Component.onCompleted: { const f = Quickshell.env("UDAYA_INSTALLER_AUTH"); if (f) try { auth = JSON.parse(f) } catch (e) {} }
    property string fpState: ""        // "", "touch", "again", "retry", "done", "failed"
    property string fpUser: ""         // the user name the finger was saved for
    property int fpPasses: 0
    Process {
        id: authProbe
        running: !root.demo
        command: root.asRoot([root.engine, "--auth"])
        stdout: StdioCollector { onStreamFinished: { try { root.auth = JSON.parse(text) } catch (e) {} } }
    }
    Process {
        id: enrollProc
        command: root.asRoot([root.engine, "--enroll", root.username, "right-index-finger"])
        stdout: SplitParser {
            onRead: (line) => {
                let e
                try { e = JSON.parse(line) } catch (err) { return }
                if (!e.fp) return
                if (e.fp === "stage-passed") { root.fpPasses++; root.fpState = "again" }
                else if (e.fp === "completed" || e.fp === "done") { root.fpState = "done"; root.fpUser = root.username }
                else if (e.fp === "failed" || e.fp === "data-full" || e.fp === "disconnected" || e.fp === "unknown-error") root.fpState = "failed"
                else root.fpState = "retry"
            }
        }
        onExited: if (root.fpState !== "done") root.fpState = "failed"
    }
    function enrollFinger() {
        if (enrollProc.running || userError) return
        fpPasses = 0; fpState = "touch"; fpUser = ""
        enrollProc.running = true
    }
    // a different user name after saving: the finger belongs to the old one, save it again
    onUsernameChanged: if (fpUser && fpUser !== username) { fpUser = ""; fpState = "" }

    // ---- checks ---------------------------------------------------------------------------
    readonly property string userError: {
        if (!fullname.trim()) return tr("e_name")
        if (!/^[a-z_][a-z0-9_-]{0,31}$/.test(username)) return tr("e_user")
        if (["root", "daemon", "bin", "sys", "nobody", "udaya"].indexOf(username) >= 0) return tr("e_taken")
        if (password.length < 4) return tr("e_pass")
        if (password !== password2) return tr("e_match")
        if (!/^[A-Za-z0-9][A-Za-z0-9-]{0,62}$/.test(hostname)) return tr("e_host")
        return ""
    }
    function suggestUser(name) {
        const first = (name.trim().split(/\s+/)[0] || "").toLowerCase().normalize("NFD").replace(/[^a-z0-9]/g, "")
        return first ? (/^[a-z]/.test(first) ? first : "u" + first) : ""
    }
    onFullnameChanged: if (!userEdited) username = suggestUser(fullname)

    // ---- installing -------------------------------------------------------------------------
    property real pct: 0
    property int stage: 0          // 0 disk, 1 copy, 2 setup, 3 boot menu (the checklist on the installing page)
    property real startedAt: 0
    property int tip: 0
    property string stepMsg: ""
    property string errorMsg: ""
    property var logLines: []
    Process {
        id: installer
        stdinEnabled: true
        command: root.asRoot([root.engine])
        stdout: SplitParser {
            onRead: (line) => {
                root.logLines = root.logLines.concat([line]).slice(-40)
                let e
                try { e = JSON.parse(line) } catch (err) { return }
                if (e.pct !== undefined) {
                    root.pct = e.pct
                    const key = root.stepKeys[e.msg]
                    root.stepMsg = key ? root.tr(key) : e.msg
                    const st = ({ "p_disk": 0, "p_copy": 1, "p_setup": 2, "p_boot": 3, "p_finish": 3 })[key]
                    if (st !== undefined && st > root.stage) root.stage = st
                }
                if (e.done) { root.pct = 100; root.page = 7 }
                if (e.error) { root.errorMsg = e.error; root.page = 8 }
            }
        }
        onExited: (code) => { if (code !== 0 && root.page === 6) { root.errorMsg = root.errorMsg || "The installer stopped (code " + code + ")"; root.page = 8 } }
    }
    function startInstall() {
        page = 6; pct = 0; stage = 0; startedAt = Date.now(); stepMsg = tr("p_disk"); errorMsg = ""; saveLanguage()
        if (demo) { demoTimer.start(); return }
        installer.running = true
        installer.write(JSON.stringify({
            disk: disk, encrypt: encrypt, fullname: fullname.trim(), username: username, password: password,
            hostname: hostname, timezone: timezone, keyboard: keyboard, locale: langObj.locale.indexOf(".") > 0 ? langObj.locale : langObj.locale + ".UTF-8",
            language: langObj.lang
        }) + "\n")
    }
    Timer {
        id: demoTimer; interval: 120; repeat: true
        onTriggered: {
            root.pct = Math.min(100, root.pct + 1.3)
            root.stage = root.pct < 10 ? 0 : root.pct < 75 ? 1 : root.pct < 85 ? 2 : 3
            root.stepMsg = root.tr(["p_disk", "p_copy", "p_setup", "p_boot"][root.stage])
            if (root.pct >= 100) { stop(); root.page = 7 }
        }
    }

    // about how long is left, from the speed so far
    readonly property string timeLeft: {
        if (pct >= 100) return ""
        if (pct < 3 || startedAt <= 0) return tr("i_starting")
        const mins = Math.max(1, Math.round((Date.now() - startedAt) / pct * (100 - pct) / 60000))
        return tr("i_left").replace("{n}", mins)
    }
    // a new tip every few seconds while it copies (keys + the tip's words)
    readonly property var tips: [
        { keys: ["Super", "Space"], text: "slide1" }, { keys: ["Super", "1…9"], text: "slide2" },
        { keys: ["Super", "A"], text: "slide3" }, { keys: ["Super", "U"], text: "i_tip_ask" },
        { keys: ["Super", "K"], text: "slide5" }
    ]
    Timer { interval: 6000; repeat: true; running: root.page === 6; onTriggered: root.tip = (root.tip + 1) % root.tips.length }

    IpcHandler {
        target: "installer"
        function lang(id: string): void { root.language = id }
        function page(n: int): void { root.page = n; if (n === 4) diskProbe.running = true }
        // previews: the installing page at n percent
        function progress(n: int): void {
            root.page = 6; root.pct = n; root.startedAt = Date.now() - n * 5000
            root.stage = n < 10 ? 0 : n < 75 ? 1 : n < 85 ? 2 : 3
            root.stepMsg = root.tr(["p_disk", "p_copy", "p_setup", "p_boot"][root.stage])
        }
        function demoFill(): void {
            root.fullname = "Vishnu Raghava"; root.password = "secret"; root.password2 = "secret"
        }
    }

    // ---- the window ---------------------------------------------------------------------------
    // The "Installing" design: a dawn sky, a glass card on the left and a sun that climbs an arc
    // on the right, from the first step to "installed". Sizes follow a 1280x720 drawing (u).
    PanelWindow {
        id: win
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "udaya-installer"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        exclusionMode: ExclusionMode.Ignore
        anchors { top: true; bottom: true; left: true; right: true }
        color: "#2b1f55"

        readonly property real u: Math.max(0.8, Math.min(width / 1280, height / 720))
        readonly property color fg: "#fff5eb"
        readonly property color soft: Qt.rgba(1, 245 / 255, 235 / 255, 0.82)
        readonly property color faint: Qt.rgba(1, 245 / 255, 235 / 255, 0.58)
        readonly property color accent: "#ff8a4c"
        readonly property color gold: "#ffce5c"
        readonly property color warn: "#ffc2b0"
        readonly property color panel: Qt.rgba(23 / 255, 18 / 255, 43 / 255, 0.66)
        readonly property color line: Qt.rgba(1, 245 / 255, 235 / 255, 0.14)

        // how far the sun has climbed: a little for each step, then with the copy
        readonly property real climb: root.page >= 7 ? 1 : root.page === 6 ? 0.08 + root.pct / 100 * 0.92
                                      : root.page >= 1 ? (root.page - 1) * 0.016 : 0
        property real shownClimb: climb
        Behavior on shownClimb { NumberAnimation { duration: 700; easing.type: Easing.OutCubic } }

        // ---- sky: dusk on the first screen, dawn for the steps
        Rectangle {
            width: win.width; height: win.height
            gradient: Gradient {
                GradientStop { position: 0; color: "#2b1f55" }
                GradientStop { position: 0.62; color: "#7b4a8a" }
                GradientStop { position: 1; color: "#e08a6a" }
            }
        }
        Rectangle {
            width: win.width; height: win.height
            opacity: root.page === 0 ? 0 : 1
            Behavior on opacity { NumberAnimation { duration: 600 } }
            gradient: Gradient {
                GradientStop { position: 0; color: "#5b3a92" }
                GradientStop { position: 0.62; color: "#c9667a" }
                GradientStop { position: 1; color: "#ffbe6e" }
            }
        }

        // first screen: the sun rising straight behind the hills, with a glow
        Item {
            id: bigSun
            opacity: root.page === 0 ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 500 } }
            x: win.width / 2; y: win.height * 0.81
            Glow { r: 420 * win.u; strength: 0.5 }
            Rectangle { x: -70 * win.u; y: -70 * win.u; width: 140 * win.u; height: width; radius: width / 2; color: "#ffcf6a" }
        }

        // steps and installing: the arc and the climbing sun
        Item {
            id: arc
            opacity: root.page === 0 ? 0 : 1
            Behavior on opacity { NumberAnimation { duration: 500 } }
            readonly property real cx: win.width * 0.75
            readonly property real cy: win.height * 0.778
            readonly property real r: 260 * win.u
            readonly property real a: Math.PI * (1 - win.shownClimb)
            Shape {
                width: win.width; height: win.height
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    strokeColor: Qt.rgba(1, 245 / 255, 235 / 255, 0.3); strokeWidth: 2 * win.u; fillColor: "transparent"
                    strokeStyle: ShapePath.DashLine; dashPattern: [2, 4]
                    PathAngleArc { centerX: arc.cx; centerY: arc.cy; radiusX: arc.r; radiusY: arc.r; startAngle: 180; sweepAngle: 180 }
                }
                ShapePath {
                    strokeColor: win.gold; strokeWidth: 4 * win.u; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                    PathAngleArc { centerX: arc.cx; centerY: arc.cy; radiusX: arc.r; radiusY: arc.r; startAngle: 180; sweepAngle: Math.max(0.5, 180 * win.shownClimb) }
                }
            }
            Item {
                x: arc.cx + Math.cos(arc.a) * arc.r; y: arc.cy - Math.sin(arc.a) * arc.r
                Rectangle { x: -70 * win.u; y: -70 * win.u; width: 140 * win.u; height: width; radius: width / 2; color: Qt.rgba(1, 206 / 255, 92 / 255, 0.25) }
                Rectangle { x: -40 * win.u; y: -40 * win.u; width: 80 * win.u; height: width; radius: width / 2; color: win.gold }
            }
        }

        // hills, in front of both suns
        Shape {
            id: hills
            width: win.width; height: win.height
            preferredRendererType: Shape.CurveRenderer
            readonly property real sx: win.width / 1280
            readonly property real sy: win.height / 720
            ShapePath {
                fillColor: root.page === 0 ? "#2a1a52" : "#3b2c72"; strokeColor: "transparent"
                startX: 0; startY: 560 * hills.sy
                PathCubic { control1X: 240 * hills.sx; control1Y: 520 * hills.sy; control2X: 420 * hills.sx; control2Y: 540 * hills.sy; x: 640 * hills.sx; y: 552 * hills.sy }
                PathCubic { control1X: 860 * hills.sx; control1Y: 566 * hills.sy; control2X: 1060 * hills.sx; control2Y: 520 * hills.sy; x: win.width; y: 540 * hills.sy }
                PathLine { x: win.width; y: win.height }
                PathLine { x: 0; y: win.height }
            }
            ShapePath {
                fillColor: root.page === 0 ? "#170f33" : "#241a4e"; strokeColor: "transparent"
                startX: 0; startY: 620 * hills.sy
                PathCubic { control1X: 300 * hills.sx; control1Y: 596 * hills.sy; control2X: 560 * hills.sx; control2Y: 612 * hills.sy; x: 820 * hills.sx; y: 624 * hills.sy }
                PathCubic { control1X: 1020 * hills.sx; control1Y: 632 * hills.sy; control2X: 1160 * hills.sx; control2Y: 606 * hills.sy; x: win.width; y: 610 * hills.sy }
                PathLine { x: win.width; y: win.height }
                PathLine { x: 0; y: win.height }
            }
        }

        // big percent and time left, above the arc
        Column {
            visible: root.page === 6
            x: arc.cx - width / 2; y: arc.cy - 240 * win.u
            width: 300 * win.u; spacing: 6 * win.u
            Text { anchors.horizontalCenter: parent.horizontalCenter; text: Math.floor(root.pct) + "%"; color: win.fg
                   font.pixelSize: 64 * win.u; font.weight: Font.DemiBold; font.family: "Inter Display" }
            Text { anchors.horizontalCenter: parent.horizontalCenter; text: root.timeLeft; color: win.soft
                   font.pixelSize: 15 * win.u; font.family: "Inter" }
        }

        // ---------------- first screen: Udaya, and a glass card to install or try ----------------
        Item {
            width: win.width; height: win.height
            visible: opacity > 0
            opacity: root.page === 0 ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 300 } }
            Column {
                anchors.horizontalCenter: parent.horizontalCenter
                y: parent.height * 0.17
                spacing: 6 * win.u
                // "Udaya" from white to sunrise: a gradient seen through the letters
                Item {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: titleText.implicitWidth; height: titleText.implicitHeight
                    // plain letters underneath, in case effects can't run (some VMs)
                    Text { text: "Udaya"; color: "#ffe6c2"; font: titleText.font }
                    Text {
                        id: titleText
                        text: "Udaya"; visible: false; layer.enabled: true
                        font.pixelSize: 128 * win.u; font.weight: Font.ExtraBold; font.family: "Inter Display"
                    }
                    Rectangle {
                        id: titleFill
                        anchors.fill: parent; visible: false; layer.enabled: true
                        gradient: Gradient {
                            GradientStop { position: 0.2; color: "#ffffff" }
                            GradientStop { position: 0.5; color: "#fff3e0" }
                            GradientStop { position: 0.85; color: "#ffb550" }
                        }
                    }
                    MultiEffect { anchors.fill: parent; source: titleFill; maskEnabled: true; maskSource: titleText }
                }
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 10 * win.u
                    Text { text: "ఉదయ"; color: "#ffce5c"; font.pixelSize: 24 * win.u; font.family: "Noto Sans Telugu"; font.weight: Font.DemiBold }
                    Text { text: "·  " + root.tr("w_tag"); color: "#ffce5c"; font.pixelSize: 22 * win.u; font.family: "Inter"; font.weight: Font.DemiBold
                           anchors.verticalCenter: parent.verticalCenter }
                }
            }
            Rectangle {
                id: tryCard
                anchors.horizontalCenter: parent.horizontalCenter
                y: parent.height * 0.48
                width: Math.max(520 * win.u, cardCol.implicitWidth + 96 * win.u); height: cardCol.implicitHeight + 64 * win.u
                radius: 32 * win.u
                color: Qt.rgba(20 / 255, 14 / 255, 40 / 255, 0.45); border.color: Qt.rgba(1, 1, 1, 0.22)
                Column {
                    id: cardCol
                    anchors.centerIn: parent
                    spacing: 18 * win.u
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: root.tr("w_ready"); color: win.fg; font.pixelSize: 20 * win.u; font.family: "Inter" }
                    Row {
                        anchors.horizontalCenter: parent.horizontalCenter
                        spacing: 12 * win.u
                        Btn { text: root.tr("w_install"); primary: true; gold: true; onClicked: { root.page = 1; diskProbe.running = true } }
                        Btn { text: root.tr("w_try"); onClicked: Qt.quit() }
                    }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; width: Math.min(implicitWidth, 560 * win.u); horizontalAlignment: Text.AlignHCenter
                           wrapMode: Text.WordWrap; text: root.tr("w_try_note"); color: win.soft; font.pixelSize: 14 * win.u; font.family: "Inter" }
                }
            }
        }

        // ---------------- the steps: one glass card on the left ----------------
        Rectangle {
            id: card
            visible: root.page >= 1
            x: 48 * win.u; y: 48 * win.u
            width: Math.min(620 * win.u, win.width * 0.5); height: win.height - 96 * win.u
            radius: 24 * win.u
            color: win.panel
            border.color: win.line

            // where you are: Language ✓ · Time zone ✓ · You · Disk · Install
            Row {
                id: crumbs
                x: 36 * win.u; y: 30 * win.u
                spacing: 8 * win.u
                Repeater {
                    model: [root.tr("s_language"), root.tr("s_timezone"), root.tr("s_you"), root.tr("s_disk"), root.tr("s_install")]
                    Row {
                        required property string modelData
                        required property int index
                        readonly property int stepPage: index + 1
                        readonly property bool done: root.page > stepPage && !(stepPage === 5 && root.page >= 5)
                        readonly property bool here: root.page === stepPage || (stepPage === 5 && root.page >= 5)
                        spacing: 8 * win.u
                        Text { visible: index > 0; text: "·"; color: win.faint; font.pixelSize: 13 * win.u }
                        Text {
                            text: modelData + (parent.done ? " ✓" : "")
                            color: parent.done ? win.gold : parent.here ? win.fg : win.faint
                            font.pixelSize: 13 * win.u; font.family: "Inter"; font.weight: parent.here ? Font.DemiBold : Font.Medium
                        }
                    }
                }
            }

            // the page
            Item {
                id: body
                x: 36 * win.u; y: crumbs.y + crumbs.height + 22 * win.u
                width: parent.width - 72 * win.u; height: parent.height - y - 100 * win.u

                // 1 language + keyboard
                Column {
                    visible: root.page === 1
                    width: parent.width; spacing: 14 * win.u
                    Title { text: root.tr("lang_title") }
                    Sub { text: root.tr("lang_sub") }
                    Flow {
                        width: parent.width; spacing: 10 * win.u
                        Repeater {
                            model: root.languages
                            Chip {
                                required property var modelData
                                text: modelData.native; selected: root.language === modelData.id
                                onClicked: root.language = modelData.id
                            }
                        }
                    }
                    Item { width: 1; height: 8 * win.u }
                    Title { text: root.tr("kb_title"); small: true }
                    Sub { text: root.tr("kb_sub") }
                    Flow {
                        width: parent.width; spacing: 10 * win.u
                        Repeater {
                            model: root.keyboards
                            Chip {
                                required property var modelData
                                text: modelData.name; selected: root.keyboard === modelData.id
                                onClicked: root.keyboard = modelData.id
                            }
                        }
                    }
                    Sub { text: root.keyboard === "us" ? root.tr("kb_us") : ((root.keyboards.find(k => k.id === root.keyboard) || {}).note || ""); color: win.faint }
                }

                // 2 time zone
                Column {
                    visible: root.page === 2
                    width: parent.width; spacing: 12 * win.u
                    Title { text: root.tr("tz_title") }
                    Sub { text: root.tr("tz_sub") }
                    Field { width: parent.width; placeholder: root.tr("tz_search"); onEdited: (t) => root.zoneQuery = t }
                    Repeater {
                        model: root.zoneMatches
                        Choice {
                            required property var modelData
                            width: body.width
                            title: modelData.split("/").pop().replace(/_/g, " ") + (modelData === "Asia/Kolkata" ? " (India)" : "")
                            note: modelData
                            selected: root.timezone === modelData
                            onClicked: root.timezone = modelData
                        }
                    }
                }

                // 3 you
                Column {
                    visible: root.page === 3
                    width: parent.width; spacing: 10 * win.u
                    Title { text: root.tr("you_title") }
                    Sub { text: root.tr("you_sub") }
                    Field { width: parent.width; label: root.tr("f_name"); text: root.fullname; onEdited: (t) => root.fullname = t }
                    Row {
                        spacing: 14 * win.u; width: parent.width
                        Field { width: (parent.width - 14 * win.u) / 2; label: root.tr("f_user"); text: root.username; mono: true
                                onEdited: (t) => { root.userEdited = true; root.username = t } }
                        Field { width: (parent.width - 14 * win.u) / 2; label: root.tr("f_host"); text: root.hostname; mono: true
                                onEdited: (t) => root.hostname = t }
                    }
                    Row {
                        spacing: 14 * win.u; width: parent.width
                        Field { width: (parent.width - 14 * win.u) / 2; label: root.tr("f_pass"); secret: true; text: root.password; onEdited: (t) => root.password = t }
                        Field { width: (parent.width - 14 * win.u) / 2; label: root.tr("f_pass2"); secret: true; text: root.password2; onEdited: (t) => root.password2 = t }
                    }
                    Text {
                        width: parent.width; wrapMode: Text.WordWrap
                        text: root.userError && (root.fullname || root.password) ? root.userError : " "
                        color: win.warn; font.pixelSize: 14 * win.u; font.family: "Inter"
                    }
                    // this computer has a fingerprint reader (or a face-unlock camera): offer it here
                    Rectangle {
                        visible: root.auth.fingerprint || root.auth.reader !== "" || root.auth.face !== ""
                        width: parent.width; height: fpCol.implicitHeight + 24 * win.u; radius: 16 * win.u
                        color: Qt.rgba(1, 245 / 255, 235 / 255, 0.07); border.color: win.line
                        Column {
                            id: fpCol
                            x: 16 * win.u; y: 12 * win.u; width: parent.width - 32 * win.u; spacing: 6 * win.u
                            Row {
                                width: parent.width; spacing: 12 * win.u
                                Text { text: root.fpState === "done" ? "✓" : "☝"; font.pixelSize: 26 * win.u; color: root.fpState === "done" ? win.gold : win.fg
                                       anchors.verticalCenter: parent.verticalCenter }
                                Column {
                                    width: parent.width - (fpBtn.visible ? fpBtn.width : 0) - 64 * win.u; spacing: 3
                                    anchors.verticalCenter: parent.verticalCenter
                                    Text { width: parent.width; wrapMode: Text.WordWrap; color: win.fg; font.pixelSize: 15 * win.u; font.weight: Font.DemiBold; font.family: "Inter"
                                           text: root.auth.fingerprint ? root.tr("fp_title") : root.tr("fp_unsupported_t") }
                                    Text { width: parent.width; wrapMode: Text.WordWrap; color: win.faint; font.pixelSize: 13 * win.u; font.family: "Inter"
                                           text: !root.auth.fingerprint ? ((root.auth.reader || "").indexOf("27c6:5503") >= 0
                                                   ? root.tr("fp_later").replace("{maker}", root.auth.reader)
                                                   : root.tr("fp_unsupported").replace("{maker}", root.auth.reader || ""))
                                               : root.fpState === "touch" ? root.tr("fp_touch")
                                               : root.fpState === "again" ? root.tr("fp_again") + "  (" + root.fpPasses + ")"
                                               : root.fpState === "retry" ? root.tr("fp_retry")
                                               : root.fpState === "done" ? root.tr("fp_done") + ". " + root.tr("fp_done_sub")
                                               : root.fpState === "failed" ? root.tr("fp_fail")
                                               : root.tr("fp_sub") }
                                }
                                Btn {
                                    id: fpBtn
                                    visible: root.auth.fingerprint && root.fpState !== "done"
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: root.fpState === "failed" ? root.tr("fp_tryagain") : root.tr("fp_add")
                                    enabled: !enrollProc.running && root.userError === ""
                                    onClicked: root.enrollFinger()
                                }
                            }
                            Text {
                                visible: root.auth.fingerprint && root.userError !== "" && root.fpState === ""
                                width: parent.width; wrapMode: Text.WordWrap
                                text: root.tr("fp_needuser"); color: win.faint; font.pixelSize: 12 * win.u; font.family: "Inter"
                            }
                            Text {
                                visible: root.auth.face !== ""
                                width: parent.width; wrapMode: Text.WordWrap
                                text: root.tr("fp_face").replace("{cam}", root.auth.face); color: win.faint; font.pixelSize: 12 * win.u; font.family: "Inter"
                            }
                        }
                    }
                }

                // 4 disk
                Column {
                    visible: root.page === 4
                    width: parent.width; spacing: 10 * win.u
                    Title { text: root.tr("disk_title") }
                    Sub { text: root.tr("disk_sub") }
                    Repeater {
                        model: root.disks
                        Choice {
                            required property var modelData
                            width: body.width
                            enabled: modelData.bigEnough
                            title: modelData.name + "  ·  " + root.gb(modelData.size)
                            note: modelData.path + (modelData.removable ? "  ·  " + root.tr("disk_usb") : "") + (modelData.transport ? "  ·  " + modelData.transport.toUpperCase() : "") + (modelData.bigEnough ? "" : "  ·  " + root.tr("disk_small"))
                            selected: root.disk === modelData.path
                            onClicked: root.disk = modelData.path
                        }
                    }
                    Text {
                        visible: root.disks.length === 0
                        text: diskProbe.running ? root.tr("disk_looking") : root.tr("disk_none")
                        color: win.soft; font.pixelSize: 15 * win.u; font.family: "Inter"
                    }
                    Item { width: 1; height: 4 * win.u }
                    Choice {
                        width: body.width
                        toggle: true
                        title: root.tr("enc_title")
                        note: root.encrypt ? root.tr("enc_on") : root.tr("enc_off")
                        selected: root.encrypt
                        onClicked: root.encrypt = !root.encrypt
                    }
                }

                // 5 summary
                Column {
                    visible: root.page === 5
                    width: parent.width; spacing: 10 * win.u
                    Title { text: root.tr("sum_title") }
                    Sub { text: root.tr("sum_sub") }
                    Item { width: 1; height: 4 * win.u }
                    Repeater {
                        model: [
                            [root.tr("s_language"), root.langObj.native + " · " + (root.keyboards.find(k => k.id === root.keyboard) || {}).name],
                            [root.tr("s_timezone"), root.timezone],
                            [root.tr("s_you"), root.fullname + "  (" + root.username + ")  ·  " + root.hostname],
                            [root.tr("s_disk"), root.diskObj ? root.diskObj.name + " · " + root.gb(root.diskObj.size) + "  —  " + root.tr("sum_erased") : "—"],
                            [root.tr("sum_enc"), root.encrypt ? root.tr("sum_enc_on") : root.tr("sum_enc_off")],
                            [root.tr("sum_snap"), root.tr("sum_snap_on")]
                        ]
                        Row {
                            required property var modelData
                            spacing: 16 * win.u
                            Text { width: 120 * win.u; text: modelData[0]; color: win.faint; font.pixelSize: 15 * win.u; font.family: "Inter" }
                            Text { width: body.width - 136 * win.u; text: modelData[1]; color: modelData[0] === root.tr("s_disk") ? win.warn : win.fg; wrapMode: Text.Wrap; font.pixelSize: 15 * win.u; font.family: "Inter" }
                        }
                    }
                }

                // 6 installing: what it is doing now, the four stages, and a tip
                Item {
                    visible: root.page === 6
                    width: parent.width; height: body.height + 70 * win.u
                    Column {
                        width: parent.width; spacing: 12 * win.u
                        Title { text: root.tr("inst_title"); big: true }
                        Sub { text: root.stepMsg }
                        Item { width: 1; height: 2 * win.u }
                        Repeater {
                            model: ["p_disk", "p_copy", "p_setup", "p_boot"]
                            Row {
                                required property string modelData
                                required property int index
                                readonly property bool done: index < root.stage
                                readonly property bool now: index === root.stage
                                spacing: 12 * win.u
                                Rectangle {
                                    width: 22 * win.u; height: width; radius: width / 2
                                    color: parent.done ? win.gold : parent.now ? win.accent : Qt.rgba(1, 245 / 255, 235 / 255, 0.15)
                                    anchors.verticalCenter: parent.verticalCenter
                                    Text { anchors.centerIn: parent; text: parent.parent.done ? "✓" : parent.parent.now ? "•" : ""; color: "#1a1420"
                                           font.pixelSize: 12 * win.u; font.weight: Font.Bold }
                                }
                                Text { text: root.tr(modelData); color: parent.done || parent.now ? win.fg : win.faint; font.pixelSize: 15 * win.u; font.family: "Inter" }
                            }
                        }
                    }
                    // the tip card, and dots for which tip it is
                    Column {
                        anchors.bottom: parent.bottom
                        width: parent.width; spacing: 14 * win.u
                        Rectangle {
                            width: parent.width; height: tipCol.implicitHeight + 44 * win.u; radius: 18 * win.u
                            color: Qt.rgba(1, 245 / 255, 235 / 255, 0.08); border.color: win.line
                            Column {
                                id: tipCol
                                x: 22 * win.u; y: 22 * win.u; width: parent.width - 44 * win.u; spacing: 14 * win.u
                                Row {
                                    spacing: 10 * win.u
                                    Repeater {
                                        model: root.tips[root.tip].keys
                                        Rectangle {
                                            id: key
                                            required property string modelData
                                            required property int index
                                            width: Math.max(54 * win.u, keyText.implicitWidth + 28 * win.u); height: 48 * win.u; radius: 12 * win.u
                                            color: Qt.rgba(1, 245 / 255, 235 / 255, 0.12); border.color: Qt.rgba(1, 245 / 255, 235 / 255, 0.3)
                                            Text { id: keyText; anchors.centerIn: parent; text: key.modelData; color: win.fg; font.pixelSize: 16 * win.u; font.weight: Font.DemiBold; font.family: "Inter" }
                                            // pressed one after the other, again and again
                                            SequentialAnimation on color {
                                                running: root.page === 6; loops: Animation.Infinite
                                                PauseAnimation { duration: key.index * 250 }
                                                ColorAnimation { to: win.accent; duration: 300 }
                                                ColorAnimation { to: Qt.rgba(1, 245 / 255, 235 / 255, 0.12); duration: 500 }
                                                PauseAnimation { duration: 1400 - key.index * 250 }
                                            }
                                        }
                                    }
                                }
                                Text { width: parent.width; wrapMode: Text.WordWrap; text: root.tr(root.tips[root.tip].text); color: win.soft
                                       font.pixelSize: 16 * win.u; lineHeight: 1.25; font.family: "Inter" }
                            }
                        }
                        Row {
                            anchors.horizontalCenter: parent.horizontalCenter
                            spacing: 8 * win.u
                            Repeater {
                                model: root.tips.length
                                Rectangle {
                                    required property int index
                                    width: (index === root.tip ? 26 : 8) * win.u; height: 8 * win.u; radius: 4 * win.u
                                    color: index === root.tip ? win.gold : Qt.rgba(1, 245 / 255, 235 / 255, 0.3)
                                    Behavior on width { NumberAnimation { duration: 250 } }
                                }
                            }
                        }
                    }
                }

                // 7 done
                Column {
                    visible: root.page === 7
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width; spacing: 16 * win.u
                    Title { text: root.tr("done_title"); big: true }
                    Sub { text: root.tr("done_sub") + (root.encrypt ? " " + root.tr("done_enc") : "") }
                }

                // 8 error
                Column {
                    visible: root.page === 8
                    width: parent.width; spacing: 12 * win.u
                    Title { text: root.tr("err_title") }
                    Sub { text: root.errorMsg; color: win.warn }
                    Sub { text: root.tr("err_sub") }
                    Text {
                        width: parent.width; height: 160 * win.u; clip: true
                        text: root.logLines.slice(-8).join("\n")
                        color: win.faint; font.pixelSize: 12 * win.u; font.family: "JetBrains Mono"; wrapMode: Text.WrapAnywhere
                    }
                }
            }

            // bottom: back / next
            Row {
                anchors.right: parent.right; anchors.bottom: parent.bottom; anchors.margins: 32 * win.u
                spacing: 12 * win.u
                Btn {
                    visible: root.page >= 1 && root.page <= 5
                    text: root.tr("b_back")
                    onClicked: root.page = root.page === 1 ? 0 : root.page - 1
                }
                Btn {
                    visible: root.page >= 1 && root.page <= 4
                    primary: true
                    text: root.tr("b_continue")
                    enabled: root.page !== 3 ? (root.page !== 4 || (root.diskObj && root.diskObj.bigEnough)) : root.userError === ""
                    onClicked: root.page += 1
                }
                Btn {
                    visible: root.page === 5
                    primary: true; danger: true
                    text: root.tr("b_install")
                    onClicked: root.startInstall()
                }
                Btn { visible: root.page === 7; primary: true; gold: true; text: root.tr("b_restart"); onClicked: Quickshell.execDetached(["systemctl", "reboot"]) }
                Btn { visible: root.page === 8; primary: true; text: root.tr("b_retry"); onClicked: { root.page = 4; diskProbe.running = true } }
            }
        }
    }

    // ---- small parts (sized from the window, like the drawing: u = 1 at 1280x720) -----------------
    component Glow: Shape {
        property real r: 300
        property real strength: 0.5
        x: -r; y: -r; width: 2 * r; height: 2 * r
        ShapePath {
            strokeColor: "transparent"
            fillGradient: RadialGradient {
                centerX: r; centerY: r; centerRadius: r; focalX: r; focalY: r
                GradientStop { position: 0; color: Qt.rgba(1, 150 / 255, 70 / 255, strength) }
                GradientStop { position: 0.6; color: Qt.rgba(1, 150 / 255, 70 / 255, 0) }
            }
            PathAngleArc { centerX: r; centerY: r; radiusX: r; radiusY: r; startAngle: 0; sweepAngle: 360 }
        }
    }
    component Title: Text {
        readonly property real u: Math.max(0.8, Math.min(Window.width / 1280, Window.height / 720))
        property bool small: false
        property bool big: false
        width: parent ? parent.width : 400; wrapMode: Text.WordWrap
        color: "#fff5eb"; font.pixelSize: (small ? 20 : big ? 38 : 32) * u; font.weight: Font.DemiBold; font.family: "Inter Display"
    }
    component Sub: Text {
        readonly property real u: Math.max(0.8, Math.min(Window.width / 1280, Window.height / 720))
        width: parent ? parent.width : 400
        color: Qt.rgba(1, 245 / 255, 235 / 255, 0.82); wrapMode: Text.Wrap; font.pixelSize: 15 * u; font.family: "Inter"
    }
    component Btn: Rectangle {
        id: b
        readonly property real u: Math.max(0.8, Math.min(Window.width / 1280, Window.height / 720))
        property string text: ""
        property bool primary: false
        property bool danger: false
        property bool gold: false
        property bool wide: false
        signal clicked()
        width: wide ? 320 * u : Math.max(120 * u, label.implicitWidth + 48 * u); height: 50 * u; radius: height / 2
        opacity: enabled ? 1 : 0.4
        color: primary ? (danger ? (m.containsMouse ? "#ff7a5c" : "#f0603f") : gold ? (m.containsMouse ? "#ffd97a" : "#ffce5c") : (m.containsMouse ? "#ffa064" : "#ff8a4c"))
                       : (m.containsMouse ? Qt.rgba(1, 245 / 255, 235 / 255, 0.2) : Qt.rgba(1, 245 / 255, 235 / 255, 0.12))
        border.color: primary ? "transparent" : Qt.rgba(1, 245 / 255, 235 / 255, 0.3)
        Behavior on color { ColorAnimation { duration: 120 } }
        Text {
            id: label
            anchors.centerIn: parent
            text: b.text
            color: b.primary ? "#1a1420" : "#fff5eb"
            font.pixelSize: 16 * b.u; font.weight: b.primary ? Font.DemiBold : Font.Medium; font.family: "Inter"
        }
        MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; enabled: b.enabled; onClicked: b.clicked() }
    }
    component Chip: Rectangle {
        id: c
        readonly property real u: Math.max(0.8, Math.min(Window.width / 1280, Window.height / 720))
        property string text: ""
        property bool selected: false
        signal clicked()
        width: t.implicitWidth + 34 * u; height: 42 * u; radius: height / 2
        color: selected ? "#ff8a4c" : (cm.containsMouse ? Qt.rgba(1, 245 / 255, 235 / 255, 0.16) : Qt.rgba(1, 245 / 255, 235 / 255, 0.08))
        border.color: selected ? "transparent" : Qt.rgba(1, 245 / 255, 235 / 255, 0.16)
        Text { id: t; anchors.centerIn: parent; text: c.text; color: c.selected ? "#1a1420" : "#fff5eb"; font.pixelSize: 16 * c.u; font.family: "Noto Sans" }
        MouseArea { id: cm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: c.clicked() }
    }
    component Choice: Rectangle {
        id: ch
        readonly property real u: Math.max(0.8, Math.min(Window.width / 1280, Window.height / 720))
        property string title: ""
        property string note: ""
        property bool selected: false
        property bool toggle: false
        signal clicked()
        height: col.implicitHeight + 22 * u; radius: 16 * u
        opacity: enabled ? 1 : 0.45
        color: selected && !toggle ? Qt.rgba(1, 138 / 255, 76 / 255, 0.18) : (chm.containsMouse ? Qt.rgba(1, 245 / 255, 235 / 255, 0.1) : Qt.rgba(1, 245 / 255, 235 / 255, 0.05))
        border.color: selected && !toggle ? "#ff8a4c" : Qt.rgba(1, 245 / 255, 235 / 255, 0.1)
        Column {
            id: col
            x: 16 * ch.u; anchors.verticalCenter: parent.verticalCenter
            width: parent.width - 32 * ch.u - (ch.toggle ? 66 * ch.u : 0)
            spacing: 3
            Text { text: ch.title; color: "#fff5eb"; font.pixelSize: 16 * ch.u; font.family: "Inter"; font.weight: Font.Medium; width: parent.width; elide: Text.ElideRight }
            Text { visible: ch.note !== ""; text: ch.note; color: Qt.rgba(1, 245 / 255, 235 / 255, 0.6); font.pixelSize: 13 * ch.u; font.family: "Inter"; width: parent.width; wrapMode: Text.Wrap }
        }
        Rectangle {           // switch
            visible: ch.toggle
            anchors.right: parent.right; anchors.rightMargin: 16 * ch.u; anchors.verticalCenter: parent.verticalCenter
            width: 50 * ch.u; height: 28 * ch.u; radius: height / 2
            color: ch.selected ? "#ff8a4c" : Qt.rgba(1, 245 / 255, 235 / 255, 0.2)
            Rectangle { width: 22 * ch.u; height: width; radius: width / 2; y: 3 * ch.u; x: ch.selected ? parent.width - width - 3 * ch.u : 3 * ch.u; color: "#fff5eb"; Behavior on x { NumberAnimation { duration: 140 } } }
        }
        MouseArea { id: chm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; enabled: ch.enabled; onClicked: ch.clicked() }
    }
    component Field: Column {
        id: f
        readonly property real u: Math.max(0.8, Math.min(Window.width / 1280, Window.height / 720))
        property string label: ""
        property string placeholder: ""
        property string text: ""
        property bool secret: false
        property bool mono: false
        signal edited(string text)
        spacing: 5 * u
        Text { visible: f.label !== ""; text: f.label; color: Qt.rgba(1, 245 / 255, 235 / 255, 0.65); font.pixelSize: 13 * f.u; font.family: "Inter" }
        Rectangle {
            width: f.width; height: 46 * f.u; radius: 14 * f.u
            color: Qt.rgba(1, 245 / 255, 235 / 255, 0.08)
            border.color: input.activeFocus ? "#ffce5c" : Qt.rgba(1, 245 / 255, 235 / 255, 0.16)
            TextInput {
                id: input
                anchors.fill: parent; anchors.leftMargin: 16 * f.u; anchors.rightMargin: 16 * f.u
                verticalAlignment: TextInput.AlignVCenter
                text: f.text
                echoMode: f.secret ? TextInput.Password : TextInput.Normal
                passwordCharacter: "•"
                color: "#fff5eb"; font.pixelSize: 16 * f.u; font.family: f.mono ? "JetBrains Mono" : "Inter"
                clip: true; selectByMouse: true
                onTextEdited: f.edited(text)
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: !input.text.length && f.placeholder !== ""
                    text: f.placeholder; color: Qt.rgba(1, 245 / 255, 235 / 255, 0.45); font.pixelSize: 15 * f.u; font.family: "Inter"
                }
            }
        }
    }
}
