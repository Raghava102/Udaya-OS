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
                if (e.pct !== undefined) { root.pct = e.pct; root.stepMsg = root.stepKeys[e.msg] ? root.tr(root.stepKeys[e.msg]) : e.msg }
                if (e.done) { root.pct = 100; root.page = 7 }
                if (e.error) { root.errorMsg = e.error; root.page = 8 }
            }
        }
        onExited: (code) => { if (code !== 0 && root.page === 6) { root.errorMsg = root.errorMsg || "The installer stopped (code " + code + ")"; root.page = 8 } }
    }
    function startInstall() {
        page = 6; pct = 0; stepMsg = tr("p_disk"); errorMsg = ""; saveLanguage()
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
            root.stepMsg = root.tr(root.pct < 10 ? "p_disk" : root.pct < 75 ? "p_copy" : root.pct < 85 ? "p_setup" : "p_boot")
            if (root.pct >= 100) { stop(); root.page = 7 }
        }
    }

    IpcHandler {
        target: "installer"
        function lang(id: string): void { root.language = id }
        function page(n: int): void { root.page = n; if (n === 4) diskProbe.running = true }
        function demoFill(): void {
            root.fullname = "Vishnu Raghava"; root.password = "secret"; root.password2 = "secret"
        }
    }

    // ---- the window ---------------------------------------------------------------------------
    PanelWindow {
        id: win
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "udaya-installer"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        exclusionMode: ExclusionMode.Ignore
        anchors { top: true; bottom: true; left: true; right: true }
        color: "#0b0a24"

        readonly property color fg: "#fff5eb"
        readonly property color soft: "#cfc2e0"
        readonly property color faint: "#8f84a8"
        readonly property color accent: "#ff8a4c"
        readonly property color warn: "#ffb3a0"
        readonly property color panel: Qt.rgba(22 / 255, 18 / 255, 40 / 255, 0.78)

        Sky { anchors.fill: parent; demoHour: 5.9 + root.pct / 100 * 1.4; lite: true }
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0; color: "#660b0a24" }
                GradientStop { position: 1; color: "#aa0b0a24" }
            }
        }

        // ---------------- welcome ----------------
        Item {
            anchors.fill: parent
            visible: root.page === 0
            opacity: visible ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 300 } }
            Column {
                anchors.centerIn: parent
                spacing: 18
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: "ఉదయ"; color: win.accent; font.pixelSize: 30; font.family: "Noto Sans Telugu" }
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: "Udaya OS"; color: win.fg; font.pixelSize: 76; font.weight: Font.Light; font.family: "Inter" }
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: root.tr("w_tag"); color: win.soft; font.pixelSize: 20; font.family: "Inter" }
                Item { width: 1; height: 26 }
                Btn { anchors.horizontalCenter: parent.horizontalCenter; text: root.tr("w_install"); primary: true; wide: true; onClicked: { root.page = 1; diskProbe.running = true } }
            }
        }

        // ---------------- the steps ----------------
        Rectangle {
            id: card
            visible: root.page >= 1
            width: Math.min(parent.width - 80, 980); height: Math.min(parent.height - 80, 640)
            anchors.centerIn: parent
            radius: 28
            color: win.panel
            border.color: Qt.rgba(1, 1, 1, 0.1)

            // left rail: the steps, a sun climbing as you go
            Column {
                id: rail
                x: 36; y: 44; width: 200
                spacing: 18
                Text { text: "Udaya OS"; color: win.fg; font.pixelSize: 22; font.weight: Font.DemiBold; font.family: "Inter" }
                Item { width: 1; height: 8 }
                Repeater {
                    model: [root.tr("s_language"), root.tr("s_timezone"), root.tr("s_you"), root.tr("s_disk"), root.tr("s_install")]
                    Row {
                        required property string modelData
                        required property int index
                        readonly property int stepPage: index + 1
                        spacing: 12
                        Rectangle {
                            width: 14; height: 14; radius: 7
                            anchors.verticalCenter: parent.verticalCenter
                            color: root.page > stepPage ? win.accent : (root.page === stepPage || (stepPage === 5 && root.page >= 5) ? win.accent : "transparent")
                            border.color: root.page >= stepPage ? win.accent : win.faint; border.width: 2
                            opacity: root.page === stepPage || (stepPage === 5 && root.page >= 5) ? 1 : 0.8
                        }
                        Text {
                            text: modelData
                            color: root.page === stepPage || (stepPage === 5 && root.page >= 5) ? win.fg : win.faint
                            font.pixelSize: 17; font.family: "Inter"
                            font.weight: root.page === stepPage ? Font.DemiBold : Font.Normal
                        }
                    }
                }
            }
            Rectangle { x: 268; y: 36; width: 1; height: parent.height - 72; color: Qt.rgba(1, 1, 1, 0.08) }

            // right: the page
            Item {
                id: body
                x: 304; y: 44
                width: parent.width - x - 44; height: parent.height - 44 - 100

                // 1 language + keyboard
                Column {
                    visible: root.page === 1
                    width: parent.width; spacing: 14
                    Title { text: root.tr("lang_title") }
                    Sub { text: root.tr("lang_sub") }
                    Flow {
                        width: parent.width; spacing: 10
                        Repeater {
                            model: root.languages
                            Chip {
                                required property var modelData
                                text: modelData.native; selected: root.language === modelData.id
                                onClicked: root.language = modelData.id
                            }
                        }
                    }
                    Item { width: 1; height: 10 }
                    Title { text: root.tr("kb_title"); small: true }
                    Sub { text: root.tr("kb_sub") }
                    Flow {
                        width: parent.width; spacing: 10
                        Repeater {
                            model: root.keyboards
                            Chip {
                                required property var modelData
                                text: modelData.name; selected: root.keyboard === modelData.id
                                onClicked: root.keyboard = modelData.id
                            }
                        }
                    }
                    Sub { text: root.keyboard === "us" ? root.tr("kb_us") : ((root.keyboards.find(k => k.id === root.keyboard) || {}).note || ""); color: "#a99cc0" }
                }

                // 2 time zone
                Column {
                    visible: root.page === 2
                    width: parent.width; spacing: 14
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
                    width: parent.width; spacing: 12
                    Title { text: root.tr("you_title") }
                    Sub { text: root.tr("you_sub") }
                    Field { width: parent.width; label: root.tr("f_name"); text: root.fullname; onEdited: (t) => root.fullname = t }
                    Row {
                        spacing: 14; width: parent.width
                        Field { width: (parent.width - 14) / 2; label: root.tr("f_user"); text: root.username; mono: true
                                onEdited: (t) => { root.userEdited = true; root.username = t } }
                        Field { width: (parent.width - 14) / 2; label: root.tr("f_host"); text: root.hostname; mono: true
                                onEdited: (t) => root.hostname = t }
                    }
                    Row {
                        spacing: 14; width: parent.width
                        Field { width: (parent.width - 14) / 2; label: root.tr("f_pass"); secret: true; text: root.password; onEdited: (t) => root.password = t }
                        Field { width: (parent.width - 14) / 2; label: root.tr("f_pass2"); secret: true; text: root.password2; onEdited: (t) => root.password2 = t }
                    }
                    Text {
                        text: root.userError && (root.fullname || root.password) ? root.userError : " "
                        color: win.warn; font.pixelSize: 14; font.family: "Inter"
                    }
                    // this computer has a fingerprint reader (or a face-unlock camera): offer it here
                    Rectangle {
                        visible: root.auth.fingerprint || root.auth.reader !== "" || root.auth.face !== ""
                        width: parent.width; height: fpCol.implicitHeight + 28; radius: 14
                        color: Qt.rgba(1, 1, 1, 0.05); border.color: Qt.rgba(1, 1, 1, 0.1)
                        Column {
                            id: fpCol
                            x: 18; y: 14; width: parent.width - 36; spacing: 8
                            Row {
                                width: parent.width; spacing: 14
                                Text { text: root.fpState === "done" ? "✓" : "☝"; font.pixelSize: 30; color: root.fpState === "done" ? win.accent : win.fg
                                       anchors.verticalCenter: parent.verticalCenter }
                                Column {
                                    width: parent.width - 220; spacing: 3
                                    anchors.verticalCenter: parent.verticalCenter
                                    Text { width: parent.width; wrapMode: Text.WordWrap; color: win.fg; font.pixelSize: 17; font.weight: Font.DemiBold; font.family: "Inter"
                                           text: root.auth.fingerprint ? root.tr("fp_title") : root.tr("fp_unsupported_t") }
                                    Text { width: parent.width; wrapMode: Text.WordWrap; color: win.faint; font.pixelSize: 14; font.family: "Inter"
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
                                text: root.tr("fp_needuser"); color: win.faint; font.pixelSize: 13; font.family: "Inter"
                            }
                            Text {
                                visible: root.auth.face !== ""
                                width: parent.width; wrapMode: Text.WordWrap
                                text: root.tr("fp_face").replace("{cam}", root.auth.face); color: win.faint; font.pixelSize: 13; font.family: "Inter"
                            }
                        }
                    }
                }

                // 4 disk
                Column {
                    visible: root.page === 4
                    width: parent.width; spacing: 12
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
                        color: win.soft; font.pixelSize: 15; font.family: "Inter"
                    }
                    Item { width: 1; height: 6 }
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
                    width: parent.width; spacing: 10
                    Title { text: root.tr("sum_title") }
                    Sub { text: root.tr("sum_sub") }
                    Item { width: 1; height: 4 }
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
                            spacing: 18
                            Text { width: 120; text: modelData[0]; color: win.faint; font.pixelSize: 16; font.family: "Inter" }
                            Text { width: body.width - 140; text: modelData[1]; color: modelData[0] === root.tr("s_disk") ? win.warn : win.fg; wrapMode: Text.Wrap; font.pixelSize: 16; font.family: "Inter" }
                        }
                    }
                }

                // 6 installing
                Column {
                    visible: root.page === 6
                    width: parent.width; spacing: 16
                    Title { text: root.tr("inst_title") }
                    Sub { text: root.stepMsg + " · " + Math.floor(root.pct) + "%" }
                    Rectangle {
                        width: parent.width; height: 10; radius: 5; color: Qt.rgba(1, 1, 1, 0.1)
                        Rectangle {
                            width: parent.width * root.pct / 100; height: parent.height; radius: 5
                            gradient: Gradient {
                                orientation: Gradient.Horizontal
                                GradientStop { position: 0; color: "#ff6b4a" }
                                GradientStop { position: 1; color: "#ffb347" }
                            }
                            Behavior on width { NumberAnimation { duration: 400 } }
                        }
                    }
                    Item { width: 1; height: 20 }
                    Text {
                        id: slide
                        width: parent.width
                        property int n: Math.min(slides.length - 1, Math.floor(root.pct / (100 / slides.length)))
                        readonly property var slides: ["slide1", "slide2", "slide3", "slide4", "slide5"]
                        text: root.tr(slides[n])
                        color: win.soft; wrapMode: Text.Wrap; font.pixelSize: 20; font.family: "Inter"
                    }
                }

                // 7 done
                Column {
                    visible: root.page === 7
                    width: parent.width; spacing: 16
                    Title { text: root.tr("done_title") + " 🌅" }
                    Sub { text: root.tr("done_sub") + (root.encrypt ? " " + root.tr("done_enc") : "") }
                }

                // 8 error
                Column {
                    visible: root.page === 8
                    width: parent.width; spacing: 12
                    Title { text: root.tr("err_title") }
                    Sub { text: root.errorMsg; color: win.warn }
                    Sub { text: root.tr("err_sub") }
                    Text {
                        width: parent.width; height: 160; clip: true
                        text: root.logLines.slice(-8).join("\n")
                        color: win.faint; font.pixelSize: 12; font.family: "JetBrains Mono"; wrapMode: Text.WrapAnywhere
                    }
                }
            }

            // bottom: back / next
            Row {
                anchors.right: parent.right; anchors.bottom: parent.bottom; anchors.margins: 36
                spacing: 12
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
                Btn { visible: root.page === 7; primary: true; text: root.tr("b_restart"); onClicked: Quickshell.execDetached(["systemctl", "reboot"]) }
                Btn { visible: root.page === 8; primary: true; text: root.tr("b_retry"); onClicked: { root.page = 4; diskProbe.running = true } }
            }
        }
    }

    // ---- small parts ---------------------------------------------------------------------------
    component Title: Text {
        property bool small: false
        color: "#fff5eb"; font.pixelSize: small ? 20 : 30; font.weight: Font.DemiBold; font.family: "Inter"
    }
    component Sub: Text {
        width: parent ? parent.width : 400
        color: "#cfc2e0"; wrapMode: Text.Wrap; font.pixelSize: 16; font.family: "Inter"
    }
    component Btn: Rectangle {
        id: b
        property string text: ""
        property bool primary: false
        property bool danger: false
        property bool wide: false
        signal clicked()
        width: wide ? 320 : Math.max(130, label.implicitWidth + 44); height: 50; radius: 25
        opacity: enabled ? 1 : 0.4
        color: primary ? (danger ? (m.containsMouse ? "#ff7a5c" : "#f0603f") : (m.containsMouse ? "#ffa064" : "#ff8a4c"))
                       : (m.containsMouse ? Qt.rgba(1, 1, 1, 0.16) : Qt.rgba(1, 1, 1, 0.08))
        border.color: primary ? "transparent" : Qt.rgba(1, 1, 1, 0.18)
        Behavior on color { ColorAnimation { duration: 120 } }
        Text {
            id: label
            anchors.centerIn: parent
            text: b.text
            color: b.primary ? "#2a1640" : "#fff5eb"
            font.pixelSize: 17; font.weight: b.primary ? Font.DemiBold : Font.Medium; font.family: "Inter"
        }
        MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; enabled: b.enabled; onClicked: b.clicked() }
    }
    component Chip: Rectangle {
        id: c
        property string text: ""
        property bool selected: false
        signal clicked()
        width: t.implicitWidth + 36; height: 44; radius: 22
        color: selected ? "#ff8a4c" : (cm.containsMouse ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(1, 1, 1, 0.07))
        Text { id: t; anchors.centerIn: parent; text: c.text; color: c.selected ? "#2a1640" : "#fff5eb"; font.pixelSize: 17; font.family: "Noto Sans" }
        MouseArea { id: cm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: c.clicked() }
    }
    component Choice: Rectangle {
        id: ch
        property string title: ""
        property string note: ""
        property bool selected: false
        property bool toggle: false
        signal clicked()
        height: col.implicitHeight + 24; radius: 16
        opacity: enabled ? 1 : 0.45
        color: selected && !toggle ? Qt.rgba(1, 138 / 255, 76 / 255, 0.16) : (chm.containsMouse ? Qt.rgba(1, 1, 1, 0.09) : Qt.rgba(1, 1, 1, 0.04))
        border.color: selected && !toggle ? "#ff8a4c" : Qt.rgba(1, 1, 1, 0.08)
        Column {
            id: col
            x: 18; anchors.verticalCenter: parent.verticalCenter
            width: parent.width - 36 - (ch.toggle ? 70 : 0)
            spacing: 3
            Text { text: ch.title; color: "#fff5eb"; font.pixelSize: 17; font.family: "Inter"; font.weight: Font.Medium; width: parent.width; elide: Text.ElideRight }
            Text { visible: ch.note !== ""; text: ch.note; color: "#a99cc0"; font.pixelSize: 14; font.family: "Inter"; width: parent.width; wrapMode: Text.Wrap }
        }
        Rectangle {           // switch
            visible: ch.toggle
            anchors.right: parent.right; anchors.rightMargin: 18; anchors.verticalCenter: parent.verticalCenter
            width: 52; height: 30; radius: 15
            color: ch.selected ? "#ff8a4c" : Qt.rgba(1, 1, 1, 0.2)
            Rectangle { width: 24; height: 24; radius: 12; y: 3; x: ch.selected ? 25 : 3; color: "#fff5eb"; Behavior on x { NumberAnimation { duration: 140 } } }
        }
        MouseArea { id: chm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; enabled: ch.enabled; onClicked: ch.clicked() }
    }
    component Field: Column {
        id: f
        property string label: ""
        property string placeholder: ""
        property string text: ""
        property bool secret: false
        property bool mono: false
        signal edited(string text)
        spacing: 6
        Text { visible: f.label !== ""; text: f.label; color: "#a99cc0"; font.pixelSize: 14; font.family: "Inter" }
        Rectangle {
            width: f.width; height: 48; radius: 14
            color: Qt.rgba(1, 1, 1, 0.07)
            border.color: input.activeFocus ? "#ff8a4c" : Qt.rgba(1, 1, 1, 0.14)
            TextInput {
                id: input
                anchors.fill: parent; anchors.leftMargin: 16; anchors.rightMargin: 16
                verticalAlignment: TextInput.AlignVCenter
                text: f.text
                echoMode: f.secret ? TextInput.Password : TextInput.Normal
                passwordCharacter: "•"
                color: "#fff5eb"; font.pixelSize: 17; font.family: f.mono ? "JetBrains Mono" : "Inter"
                clip: true; selectByMouse: true
                onTextEdited: f.edited(text)
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: !input.text.length && f.placeholder !== ""
                    text: f.placeholder; color: "#7d7294"; font.pixelSize: 16; font.family: "Inter"
                }
            }
        }
    }
}
