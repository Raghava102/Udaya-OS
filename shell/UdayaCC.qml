// The Control Center: "Udaya Pro". One graphite glass panel under the top bar, on the right.
//   - a smart line at the top says the one thing that matters now (recording, low battery,
//     slow internet, data on a phone hotspot, a device's battery), with one button
//   - Ask Udaya: type "konchem dim", "connect earbuds", "వైఫై ఆఫ్"; works offline, with Undo
//   - the rail: Wi-Fi, Bluetooth, Share internet, Airplane. Wi-Fi and Bluetooth open their
//     lists inside the panel (with Internet speed + Fix internet under Wi-Fi)
//   - five one-tap buttons: Silent, Night light, Dark, Battery saver, Projector (Mirror / Extend)
//   - Camera and microphone in use: which app, Close app / Mute
//   - sunrise Brightness and Sound sliders, what's playing, and Screenshot & record
// It opens like a sunrise: the panel drops in, a line of light runs across its top and
// the rows rise one after another. Reduce motion (or lite mode) shows it at once.
import QtQuick
import Quickshell.Io
import "icons.js" as Ic

Item {
    id: cc
    property var tr: function (k) { return k }
    property var theme: null
    property bool lite: false
    // the system, from shell.qml
    property real brightness: -1
    property real volume: 0.5
    property bool muted: false
    property var media: null
    property bool wifi: true
    property bool bt: false
    property bool flight: false
    property bool hotspot: false
    property string network: ""
    property var nets: []
    property var devs: []
    property bool busy: false
    property bool silent: false
    property bool warm: false
    property bool saver: false
    property int screens: 1
    property string screensMode: "extend"
    property int battery: -1
    property bool charging: false
    property real battLeft: 0               // seconds to empty (UPower), 0 when not known
    property bool camOn: false
    property bool micOn: false
    property bool recording: false
    property real recSince: 0

    signal hit(string id)                   // wifi | bt | flight | hotspot | focus | night | lock
    signal pickNet(string ssid, bool secure, bool known)
    signal pickDev(string mac, bool connected)
    signal refresh(string kind)             // wifi | bluetooth
    signal setBrightness(real v)
    signal setVolume(real v)
    signal setMute(bool on)
    signal media_(string what)
    signal action(string what)              // screenshot | screenshot-screen | record | saver:on|off | screens:MODE | open:PAGE | edit | ...
    signal closed()

    // ---- look
    readonly property bool light: theme ? theme.dark === false : false
    readonly property color amber: "#ffb547"
    readonly property color amberInk: "#1b1c22"
    readonly property color ink: light ? "#1b1c22" : "#f2f3f7"
    function ink_(a) { return Qt.rgba(ink.r, ink.g, ink.b, a) }
    readonly property color glass: lite ? (light ? "#f3f3f5" : "#16171d") : (light ? Qt.rgba(0.965, 0.965, 0.975, 0.95) : Qt.rgba(18 / 255, 19 / 255, 25 / 255, 0.86))
    readonly property color well: light ? Qt.rgba(0, 0, 0, 0.05) : Qt.rgba(1, 1, 1, 0.06)
    readonly property color wellEdge: light ? Qt.rgba(0, 0, 0, 0.08) : Qt.rgba(1, 1, 1, 0.08)
    readonly property color hover: light ? Qt.rgba(0, 0, 0, 0.06) : Qt.rgba(1, 1, 1, 0.08)
    readonly property color amberSoft: Qt.rgba(1, 0.71, 0.28, light ? 0.2 : 0.13)
    readonly property color green: "#30d158"
    readonly property color red: "#ff6b55"
    readonly property string font_: "Inter"
    // a cog with teeth (a plain circle with rays read as a sun)
    readonly property string cog: "M12 15a3 3 0 1 0 0-6a3 3 0 0 0 0 6zM19.4 15a1.65 1.65 0 0 0 .33 1.82l.06.06a2 2 0 1 1-2.83 2.83l-.06-.06a1.65 1.65 0 0 0-1.82-.33a1.65 1.65 0 0 0-1 1.51V21a2 2 0 1 1-4 0v-.09A1.65 1.65 0 0 0 9 19.4a1.65 1.65 0 0 0-1.82.33l-.06.06a2 2 0 1 1-2.83-2.83l.06-.06a1.65 1.65 0 0 0 .33-1.82a1.65 1.65 0 0 0-1.51-1H3a2 2 0 1 1 0-4h.09A1.65 1.65 0 0 0 4.6 9a1.65 1.65 0 0 0-.33-1.82l-.06-.06a2 2 0 1 1 2.83-2.83l.06.06a1.65 1.65 0 0 0 1.82.33H9a1.65 1.65 0 0 0 1-1.51V3a2 2 0 1 1 4 0v.09a1.65 1.65 0 0 0 1 1.51a1.65 1.65 0 0 0 1.82-.33l.06-.06a2 2 0 1 1 2.83 2.83l-.06.06a1.65 1.65 0 0 0-.33 1.82V9a1.65 1.65 0 0 0 1.51 1H21a2 2 0 1 1 0 4h-.09a1.65 1.65 0 0 0-1.51 1z"

    // ---- what is open inside the panel: "" | wifi | bluetooth | projector | capture
    property string opened: ""
    property string phase: "hidden"
    function open() {
        phase = "open"; opened = ""; answer = null; ask.text = ""
        if (!fixing) { fixSteps = []; fixResult = "" }
        conn.running = false; conn.running = true
        privacy.running = false; privacy.running = true
        dataProc.running = false; dataProc.running = true
        if (lite) { panel.opacity = 1; panel.dy = 0; cc.clock = 2000; return }
        cc.clock = 0
        openFx.restart()
        ask.forceActiveFocus()
    }
    function close() {
        if (phase !== "open") return
        // hide at once: Hyprland's own layer fade then fades the panel and its blur together.
        // Fading the panel here left the blur behind it at full strength, so the app under
        // it looked smeared and see-through (with a dark band from the top bar) until it went
        phase = "hidden"; closed()
    }
    function toggleOpen(what) {
        opened = opened === what ? "" : what
        if (opened === "wifi") cc.refresh("wifi")
        else if (opened === "bluetooth") cc.refresh("bluetooth")
    }

    // the opening: one clock (ms) that every row reads
    property real clock: 2000
    function rise(n) {
        const x = Math.max(0, Math.min(1, (cc.clock - 30 - n * 22) / 220))
        return 1 - Math.pow(1 - x, 3)
    }
    ParallelAnimation {
        id: openFx
        NumberAnimation { target: panel; property: "opacity"; from: 0; to: 1; duration: 140; easing.type: Easing.OutCubic }
        NumberAnimation { target: panel; property: "dy"; from: -12; to: 0; duration: 300; easing.type: Easing.OutBack; easing.overshoot: 1.1 }
        NumberAnimation { target: cc; property: "clock"; from: 0; to: 900; duration: 900 }
    }
    SequentialAnimation {
        id: closeFx
        ParallelAnimation {
            NumberAnimation { target: panel; property: "opacity"; to: 0; duration: 160; easing.type: Easing.InCubic }
            NumberAnimation { target: panel; property: "dy"; to: -10; duration: 160; easing.type: Easing.InCubic }
        }
        ScriptAction { script: { cc.phase = "hidden"; cc.closed() } }
    }

    // a click outside closes it
    MouseArea { anchors.fill: parent; onClicked: cc.close() }

    // ---- Ask Udaya: words to actions, offline -------------------------------------------
    property var answer: null               // { text, sub, undo }
    signal askMore(string q)
    function pct(v) { return Math.round(v * 100) + "%" }
    function understand(q0) {
        const q = " " + q0.toLowerCase().replace(/[.!?,]/g, " ").replace(/\s+/g, " ").trim() + " "
        const has = (...w) => w.some(x => q.indexOf(x) >= 0)
        const num = (() => { const m = q.match(/(\d{1,3})\s*%?/); return m ? Math.min(100, parseInt(m[1])) : -1 })()
        const less = has("dim", "down", "lower", "less", "reduce", "decrease", "taggin", "taggu", "takkuva", "thaggin", "తగ్గ", "కమ్", "తక్కువ", " kam ", "quiet", "softer")
        const more = has("bright", " up ", "raise", "more", "increase", "louder", "penchu", "pench", "ekkuva", "పెంచ", "ఎక్కువ", " zyada", "full")
        const off = has(" off ", "aapu", "aap ", "band", "stop", "disable", "ఆపు", "ఆఫ్", "బంద్", "vaddu", "వద్దు")
        const on = has(" on ", "start", "enable", "pettu", "ఆన్", "పెట్టు", "chalu", "cheyyi") && !off
        const small = has("konchem", "little", "bit", "కొంచెం", "thoda", "slightly") ? 0.15 : 0.3

        if (has("screenshot", "screen shot", "capture", "స్క్రీన్‌షాట్", "స్క్రీన్ షాట్")) { cc.action(has("full", "whole", "motham") ? "screenshot-screen" : "screenshot"); return { text: cc.tr("uc_shot") } }
        if (has("record", "రికార్డ్")) { cc.action("record"); return { text: cc.recording ? cc.tr("uc_recstop") : cc.tr("uc_recstart") } }
        // brightness
        if (has("bright", "screen", "display", "dim", "velugu", "veluturu", "వెలుగు", "వెలుతురు", "స్క్రీన్", "ప్రకాశ")) {
            if (cc.brightness < 0) return { text: cc.tr("uc_nobright") }
            const was = cc.brightness
            let to = num >= 0 ? num / 100 : (less || has("dim") ? was - small : (more ? was + small : -1))
            if (to < 0 && !less && !more) return null
            to = Math.max(0.03, Math.min(1, to))
            cc.setBrightness(to)
            return { text: cc.tr("uc_bright") + " " + pct(was) + " → " + pct(to), undo: () => cc.setBrightness(was) }
        }
        // sound
        if (has("volume", "sound", "audio", "mute", "speaker", "saundu", "sound ", "సౌండ్", "శబ్దం", "వాల్యూమ్", "awaaz", "loud", "quiet")) {
            const was = cc.volume, wasMuted = cc.muted
            if (has("unmute")) { cc.setMute(false); return { text: cc.tr("uc_unmuted"), undo: () => cc.setMute(true) } }
            if (has("mute") || (off && !less)) { cc.setMute(true); return { text: cc.tr("uc_muted"), undo: () => cc.setMute(wasMuted) } }
            let to = num >= 0 ? num / 100 : (less ? was - small : (more ? was + small : -1))
            if (to < 0 && !less && !more) return null
            to = Math.max(0, Math.min(1, to))
            cc.setVolume(to); if (wasMuted) cc.setMute(false)
            return { text: cc.tr("uc_sound") + " " + pct(was) + " → " + pct(to), undo: () => { cc.setVolume(was); cc.setMute(wasMuted) } }
        }
        // connect a Bluetooth device by (part of) its name, or "earbuds" / "headphones"
        if (has("connect", "kalupu", "కలుపు", "కనెక్ట్", "jodo")) {
            const words = q.split(" ").filter(w => w.length > 2 && ["connect", "kalupu", "the", "my", "cheyyi", "కనెక్ట్", "కలుపు", "jodo", "please"].indexOf(w) < 0)
            const kind = has("earbud", "airdop", "buds", "headphone", "headset", "ear", "ఇయర్", "హెడ్")
            const d = cc.devs.find(d => !d.connected && (words.some(w => d.name.toLowerCase().indexOf(w) >= 0) ||
                       (kind && /bud|dop|pod|head|ear|wh-|wf-|jbl|boat|boult|noise|airdopes|rockerz/i.test(d.name))))
            if (d) { cc.pickDev(d.mac, false); return { text: cc.tr("uc_connecting") + " " + d.name, undo: () => cc.pickDev(d.mac, true) } }
            const n = cc.nets.find(n => !n.active && words.some(w => n.ssid.toLowerCase().indexOf(w) >= 0))
            if (n) { cc.pickNet(n.ssid, n.secure, n.known); return { text: cc.tr("uc_joining") + " " + n.ssid } }
            if (kind) { cc.opened = "bluetooth"; cc.refresh("bluetooth"); return { text: cc.tr("uc_nodevice") } }
        }
        const flip = (id, isOn, name) => {
            const want = off ? false : (on ? true : !isOn)
            if (want === isOn) return { text: name + ": " + (isOn ? cc.tr("cc_on") : cc.tr("cc_off")) }
            cc.hit(id)
            return { text: name + ": " + (want ? cc.tr("cc_on") : cc.tr("cc_off")), undo: () => cc.hit(id) }
        }
        if (has("wifi", "wi-fi", "wi fi", "వైఫై", "వై-ఫై", "internet")) {
            if (has("slow", "fix", "not working", "ravatledu", "raadu", "రావట్లేదు", "slow ga")) { cc.opened = "wifi"; cc.fixNow(); return { text: cc.tr("uc_fixing") } }
            return flip("wifi", cc.wifi && !cc.flight, cc.tr("ctl_wifi"))
        }
        if (has("bluetooth", "blue tooth", "బ్లూటూత్")) return flip("bt", cc.bt && !cc.flight, cc.tr("ctl_bt"))
        if (has("airplane", "aeroplane", "flight", "plane", "విమాన")) return flip("flight", cc.flight, cc.tr("uc_airplane"))
        if (has("hotspot", "share internet", "tethering", "హాట్‌స్పాట్", "హాట్ స్పాట్")) return flip("hotspot", cc.hotspot, cc.tr("uc_share"))
        if (has("night", "warm", "eye", "kallu", "కళ్ళు", "రాత్రి", "blue light")) return flip("night", cc.warm, cc.tr("uc_night"))
        if (has("silent", "do not disturb", "dnd", "notification", "disturb", "నిశ్శబ్ద", "సైలెంట్")) return flip("focus", cc.silent, cc.tr("uc_silent"))
        if (has("saver", "battery", "charge", "బ్యాటరీ", "power save")) {
            const was = cc.saver, want = off ? false : (on ? true : !was)
            cc.action(want ? "saver:on" : "saver:off")
            return { text: cc.tr("uc_saver") + ": " + (want ? cc.tr("cc_on") : cc.tr("cc_off")), undo: () => cc.action(was ? "saver:on" : "saver:off") }
        }
        if (has("projector", "present", "tv", "hdmi", "mirror", "extend", "ప్రొజెక్టర్", "టీవీ")) {
            if (cc.screens > 1 && has("mirror", "same")) { cc.action("screens:mirror"); return { text: cc.tr("uc_mirror") } }
            if (cc.screens > 1 && has("extend", "second")) { cc.action("screens:extend"); return { text: cc.tr("uc_extend") } }
            cc.opened = "projector"; return { text: cc.tr("uc_pickscreen") }
        }
        if (has("lock", "లాక్")) { cc.hit("lock"); return { text: cc.tr("uc_locking") } }
        if (has("dark", "light mode", "theme", "డార్క్")) { cc.action("dark"); return { text: cc.tr("uc_theme"), undo: () => cc.action("dark") } }
        if (has("pause", "play", "next", "song", "music", "పాట")) {
            if (!cc.media) return { text: cc.tr("cc_notplaying") }
            cc.media_(has("next") ? "next" : (has("previous", "back") ? "previous" : "toggle"))
            return { text: cc.media.title || cc.tr("uc_music") }
        }
        return null
    }
    function askText(q) { ask.text = q; askNow() }
    function askNow() {
        const q = ask.text.trim()
        if (!q) return
        const a = understand(q)
        ask.text = ""
        // not a switch or slider: Ask Udaya answers it (sums, files, fixes, reminders, the AI)
        if (!a) { cc.askMore(q); return }
        cc.answer = { text: a.text, sub: cc.tr("uc_understood") + " \u201c" + q + "\u201d", undo: a.undo || null }
    }

    // ---- Wi-Fi: what the internet is doing (full | portal | limited | none), and fresh lists
    property string connectivity: ""
    readonly property bool online: wifi && !flight && network !== ""
    Process {
        id: conn
        command: ["sh", "-c", "nmcli -t networking connectivity check 2>/dev/null || nmcli -t networking connectivity"]
        stdout: StdioCollector { onStreamFinished: cc.connectivity = text.trim() }
    }
    onNetworkChanged: { conn.running = false; conn.running = true; speed = "" }
    property string joining: ""              // the network being joined, until the list says so
    function refreshSoon() { listLater.restart(); listLater2.restart() }
    Timer { id: listLater; interval: 3500; onTriggered: { cc.refresh("wifi"); conn.running = false; conn.running = true } }
    Timer { id: listLater2; interval: 9000; onTriggered: { cc.refresh("wifi"); cc.joining = ""; conn.running = false; conn.running = true } }
    onWifiChanged: if (wifi && opened === "wifi") refreshSoon()

    // ---- the internet: speed and Fix internet --------------------------------------------
    property string speed: ""               // "" | checking | none | 24.3
    property var fixSteps: []                // [{ key, state: run|ok|fail }]
    property bool fixing: false
    property string fixResult: ""            // "" | ok | fail
    readonly property bool slow: online && connectivity !== "portal" && speed !== "" && speed !== "checking" && (speed === "none" || parseFloat(speed) < 2)
    function checkSpeed() { if (speedProc.running) return; cc.speed = "checking"; speedProc.running = true }
    Process {
        id: speedProc
        command: ["/usr/lib/udaya/net-speed"]
        stdout: StdioCollector { onStreamFinished: cc.speed = text.trim() || "none" }
    }
    function fixNow() {
        if (fixProc.running) return
        if (!cc.online) { cc.opened = "wifi"; cc.refresh("wifi"); return }          // first pick a network
        if (cc.connectivity === "portal") { cc.action("portal"); return }            // it needs signing in, not fixing
        cc.fixSteps = []; cc.fixResult = ""; cc.fixing = true
        fixProc.running = true
    }
    Process {
        id: fixProc
        command: ["/usr/lib/udaya/fix-internet"]
        stdout: SplitParser {
            onRead: (l) => {
                const sp = l.indexOf(" "), k = l.slice(0, sp), v = l.slice(sp + 1).trim()
                if (k === "done") { cc.fixing = false; cc.fixResult = v; if (v === "ok") { cc.speed = ""; cc.checkSpeed() }; return }
                const st = cc.fixSteps.filter(s => s.key !== v && s.key !== "works")
                st.push({ key: k === "ok" && v === "Internet works" ? "works" : v, state: k === "step" ? "run" : k })
                cc.fixSteps = st
            }
        }
        onExited: cc.fixing = false
    }

    // ---- data used on this network (a phone hotspot is "metered") or shared by Share internet
    property real dataBytes: -1
    property bool metered: false
    Process {
        id: dataProc
        command: ["sh", "-c", "d=$(nmcli -t -f DEVICE,TYPE,STATE,CONNECTION d 2>/dev/null | awk -F: '$2==\"wifi\"&&$3==\"connected\"{print $1;exit}'); " +
                  "[ -n \"$d\" ] || exit 0; m=$(nmcli -g GENERAL.METERED d show \"$d\" 2>/dev/null); " +
                  "r=$(cat /sys/class/net/$d/statistics/rx_bytes); t=$(cat /sys/class/net/$d/statistics/tx_bytes); echo \"$m $r $t\""]
        stdout: StdioCollector {
            onStreamFinished: {
                const f = text.trim().split(" ")
                if (f.length < 3) { cc.dataBytes = -1; cc.metered = false; return }
                cc.metered = f[0].indexOf("yes") === 0
                cc.dataBytes = (parseFloat(f[1]) || 0) + (parseFloat(f[2]) || 0)
            }
        }
    }
    function bytes(b) {
        if (b < 0) return ""
        if (b >= 1e9) return (b / 1e9).toFixed(1) + " GB"
        return Math.max(1, Math.round(b / 1e6)) + " MB"
    }

    // ---- camera and microphone in use: which app ------------------------------------------
    property var users: []                   // [{ kind: cam|mic, id, app, win }]
    Process {
        id: privacy
        command: ["/usr/lib/udaya/privacy-apps"]
        stdout: StdioCollector {
            onStreamFinished: {
                const out = []
                for (const l of text.split("\n")) {
                    const f = l.split("\t"); if (f.length < 4) continue
                    out.push({ kind: f[0], id: f[1], app: f[2], win: f[3] })
                }
                cc.users = out
            }
        }
    }
    Timer { interval: 3000; repeat: true; running: cc.phase === "open" && (cc.camOn || cc.micOn || cc.users.length > 0); onTriggered: privacy.running = true }
    onCamOnChanged: if (phase === "open") privacy.running = true
    onMicOnChanged: if (phase === "open") privacy.running = true
    readonly property var camUsers: users.filter(u => u.kind === "cam")
    readonly property var micUsers: users.filter(u => u.kind === "mic")

    // recording clock
    property real nowMs: Date.now()
    Timer { interval: 1000; repeat: true; running: cc.recording && cc.phase === "open"; onTriggered: cc.nowMs = Date.now() }
    function mmss(ms) { const s = Math.max(0, Math.floor(ms / 1000)); return Math.floor(s / 60) + ":" + ("0" + s % 60).slice(-2) }
    function hm(sec) {
        if (!(sec > 0)) return ""
        const h = Math.floor(sec / 3600), m = Math.round((sec % 3600) / 60)
        return h > 0 ? h + " " + cc.tr("uc_h") + " " + m + " " + cc.tr("uc_m") : m + " " + cc.tr("uc_m")
    }

    // ---- the smart line: the one thing that matters now -------------------------------------
    readonly property var lowDev: devs.find(d => d.connected && d.battery >= 0 && d.battery <= 15) || null
    readonly property var line: {
        if (recording) return { dot: red, text: cc.tr("uc_recording") + " · " + mmss(nowMs - recSince), act: cc.tr("uc_stop"), go: () => cc.action("record") }
        if (battery >= 0 && battery <= 20 && !charging && !saver)
            return { dot: red, text: cc.tr("uc_lowbatt").replace("%1", battery + "%") + (battLeft > 0 ? ", " + cc.tr("uc_about") + " " + hm(battLeft) + " " + cc.tr("uc_left") : "") + ".",
                     act: cc.tr("uc_saveron"), go: () => cc.action("saver:on") }
        if (slow && !fixing && fixResult === "") return { dot: amber, text: cc.tr("uc_slowline"), act: cc.tr("uc_fix"), go: () => { cc.opened = "wifi"; cc.fixNow() } }
        if (metered && dataBytes > 0) return { dot: amber, text: cc.tr("uc_metered").replace("%1", bytes(dataBytes)), act: "", go: null }
        if (lowDev) return { dot: amber, text: cc.tr("uc_devlow").replace("%1", lowDev.name).replace("%2", lowDev.battery + "%"), act: "", go: null }
        return null
    }

    // ==================================================================== the panel
    Rectangle {
        id: panel
        property real dy: 0
        anchors.right: parent.right; anchors.rightMargin: 10
        y: 38 + dy
        width: 400
        height: Math.min(body.implicitHeight + 28, cc.height - 50)
        radius: 26
        color: cc.glass
        border.color: cc.light ? Qt.rgba(0, 0, 0, 0.08) : Qt.rgba(1, 1, 1, 0.12)
        opacity: 0
        clip: true
        Behavior on height { enabled: !cc.lite; NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
        MouseArea { anchors.fill: parent; onClicked: ask.forceActiveFocus() }

        // the sunrise: a line of light runs out from the middle of the top edge
        Rectangle {
            id: horizon
            readonly property real p: { const x = Math.max(0, Math.min(1, (cc.clock - 20) / 520)); return 1 - Math.pow(1 - x, 2) }
            anchors.horizontalCenter: parent.horizontalCenter
            y: 0; height: 2; radius: 1
            width: (parent.width - 40) * p
            opacity: cc.lite ? 0.55 : 0.35 + 0.65 * (1 - p) + 0.3
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: Qt.rgba(1, 0.71, 0.28, 0) }
                GradientStop { position: 0.5; color: cc.amber }
                GradientStop { position: 1; color: Qt.rgba(1, 0.71, 0.28, 0) }
            }
        }
        Rectangle {    // its glow: a wider, softer line under it that fades once the light has run across
            anchors.horizontalCenter: parent.horizontalCenter
            y: -3; height: 8; radius: 4
            width: horizon.width * 0.8
            opacity: cc.lite ? 0 : 0.35 * Math.max(0, 1 - Math.max(0, cc.clock - 450) / 450)
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: Qt.rgba(1, 0.65, 0.3, 0) }
                GradientStop { position: 0.5; color: Qt.rgba(1, 0.65, 0.3, 1) }
                GradientStop { position: 1; color: Qt.rgba(1, 0.65, 0.3, 0) }
            }
        }

        Flickable {
            id: scroller
            anchors.fill: parent; anchors.margins: 14
            contentHeight: body.implicitHeight
            clip: contentHeight > height
            boundsBehavior: Flickable.StopAtBounds
            interactive: contentHeight > height

        Column {
            id: body
            width: scroller.width
            spacing: 10

            // ---- the smart line
            Rise {
                n: 0; visible: cc.line !== null; height: 40
                Rectangle {
                    anchors.fill: parent; radius: 14
                    color: cc.well; border.color: cc.wellEdge
                    Rectangle { x: 12; anchors.verticalCenter: parent.verticalCenter; width: 8; height: 8; radius: 4; color: cc.line ? cc.line.dot : "transparent"
                        SequentialAnimation on opacity { running: cc.recording && !cc.lite; loops: Animation.Infinite
                            NumberAnimation { to: 0.3; duration: 600 } NumberAnimation { to: 1; duration: 600 } } }
                    Text { x: 28; anchors.verticalCenter: parent.verticalCenter; width: parent.width - x - (lineBtn.visible ? lineBtn.width + 16 : 12)
                           text: cc.line ? cc.line.text : ""; color: cc.ink; font.family: cc.font_; font.pixelSize: 12; elide: Text.ElideRight }
                    Pill { id: lineBtn; anchors.right: parent.right; anchors.rightMargin: 6; anchors.verticalCenter: parent.verticalCenter
                           visible: !!(cc.line && cc.line.act !== ""); label: cc.line ? cc.line.act : ""; strong: true
                           onTap: if (cc.line && cc.line.go) cc.line.go() }
                }
            }

            // ---- Ask Udaya
            Rise {
                n: 1; height: 42
                Rectangle {
                    anchors.fill: parent; radius: 21
                    color: cc.well
                    border.color: ask.activeFocus ? Qt.rgba(1, 0.71, 0.28, 0.55) : cc.wellEdge
                    LineIcon { x: 12; anchors.verticalCenter: parent.verticalCenter; width: 18; height: 18; color: cc.amber; stroke: 2
                               d: "M3 18h18M7 18a5 5 0 0 1 10 0M12 8v2M6 11.5l1.4 1.4M18 11.5l-1.4 1.4" }
                    TextInput {
                        id: ask
                        x: 40; width: parent.width - 52; anchors.verticalCenter: parent.verticalCenter
                        color: cc.ink; font.family: cc.font_; font.pixelSize: 14; clip: true
                        selectByMouse: true; selectionColor: Qt.rgba(1, 0.71, 0.28, 0.4)
                        onAccepted: cc.askNow()
                        Keys.onEscapePressed: cc.close()
                        Text { visible: !ask.text && !ask.preeditText; text: cc.tr("uc_ask"); color: cc.ink_(0.45); font: ask.font }
                    }
                }
            }
            Rise {
                n: 1; visible: cc.answer !== null; height: 50
                Rectangle {
                    anchors.fill: parent; radius: 16
                    color: cc.amberSoft; border.color: Qt.rgba(1, 0.71, 0.28, 0.35)
                    LineIcon { x: 12; anchors.verticalCenter: parent.verticalCenter; width: 18; height: 18; color: cc.amber; stroke: 2; d: Ic.I.sun }
                    Column {
                        x: 40; anchors.verticalCenter: parent.verticalCenter; width: parent.width - x - (undo.visible ? undo.width + 16 : 12)
                        Text { width: parent.width; text: cc.answer ? cc.answer.text : ""; color: cc.ink; font.family: cc.font_; font.pixelSize: 13; font.weight: Font.DemiBold; elide: Text.ElideRight }
                        Text { width: parent.width; text: cc.answer ? cc.answer.sub : ""; color: cc.ink_(0.62); font.family: cc.font_; font.pixelSize: 11; elide: Text.ElideRight }
                    }
                    Pill { id: undo; anchors.right: parent.right; anchors.rightMargin: 10; anchors.verticalCenter: parent.verticalCenter
                           visible: !!(cc.answer && cc.answer.undo); label: cc.tr("uc_undo")
                           onTap: { if (cc.answer && cc.answer.undo) cc.answer.undo(); cc.answer = null } }
                }
            }

            // ---- camera and microphone in use
            Repeater {
                model: (cc.camOn || cc.camUsers.length ? (cc.camUsers.length ? cc.camUsers : [{ kind: "cam", id: "", app: "", win: "-" }]) : [])
                    .concat(cc.micOn || cc.micUsers.length ? (cc.micUsers.length ? cc.micUsers : [{ kind: "mic", id: "", app: "", win: "-" }]) : [])
                Rise {
                    required property var modelData
                    readonly property bool cam: modelData.kind === "cam"
                    n: 2; height: 50
                    Rectangle {
                        anchors.fill: parent; radius: 16
                        color: cam ? Qt.rgba(0.19, 0.82, 0.35, 0.1) : Qt.rgba(1, 0.71, 0.28, 0.1)
                        border.color: cam ? Qt.rgba(0.19, 0.82, 0.35, 0.4) : Qt.rgba(1, 0.71, 0.28, 0.4)
                        Rectangle { x: 14; anchors.verticalCenter: parent.verticalCenter; width: 8; height: 8; radius: 4; color: cam ? cc.green : cc.amber }
                        Column {
                            x: 32; anchors.verticalCenter: parent.verticalCenter; width: parent.width - x - privBtn.width - 18
                            Text { text: cam ? cc.tr("uc_camon") : cc.tr("uc_micon"); color: cc.ink; font.family: cc.font_; font.pixelSize: 13; font.weight: Font.DemiBold }
                            Text { width: parent.width; elide: Text.ElideRight; text: modelData.app || cc.tr("uc_someapp"); color: cc.ink_(0.62); font.family: cc.font_; font.pixelSize: 11 }
                        }
                        Pill {
                            id: privBtn
                            anchors.right: parent.right; anchors.rightMargin: 10; anchors.verticalCenter: parent.verticalCenter
                            strong: true
                            visible: cam ? modelData.win !== "-" || modelData.id !== "" : true
                            label: cam ? cc.tr("uc_closeapp") : cc.tr("uc_mute")
                            onTap: {
                                if (cam) cc.action(modelData.win !== "-" ? "closewin:" + modelData.win : "killpid:" + modelData.id)
                                else cc.action(modelData.id ? "mutestream:" + modelData.id : "mutemic")
                                privLater.restart()
                            }
                        }
                    }
                }
            }
            Timer { id: privLater; interval: 1500; onTriggered: privacy.running = true }

            // ---- the rail: Wi-Fi, Bluetooth, Share internet, Airplane
            Rise {
                n: 3; height: 76
                Rectangle {
                    anchors.fill: parent; radius: 18; color: cc.well; border.color: cc.wellEdge; clip: true
                    Row {
                        anchors.fill: parent
                        Repeater {
                            model: [
                                { id: "wifi", name: cc.tr("ctl_wifi"), on: cc.wifi && !cc.flight, d: cc.wifi && !cc.flight ? Ic.I.wifi : Ic.I.wifiOff, list: true,
                                  sub: cc.flight ? cc.tr("cc_off") : (!cc.wifi ? cc.tr("cc_off") : (cc.network || cc.tr("cc_notconn"))) },
                                { id: "bt", name: cc.tr("ctl_bt"), on: cc.bt && !cc.flight, d: "M7 7l10 10-5 4V3l5 4L7 17", list: true,
                                  sub: (() => { const c = cc.devs.filter(d => d.connected); return !(cc.bt && !cc.flight) ? cc.tr("cc_off") : (c.length ? c[0].name.split(" ")[0] + (c.length > 1 ? " +" + (c.length - 1) : "") : cc.tr("cc_on")) })() },
                                { id: "hotspot", name: cc.tr("uc_share"), on: cc.hotspot, d: "M12 10a2 2 0 1 0 0 4a2 2 0 1 0 0-4zM8 8a6 6 0 0 0 0 8M16 8a6 6 0 0 1 0 8M5 5a10 10 0 0 0 0 14M19 5a10 10 0 0 1 0 14",
                                  sub: cc.hotspot ? cc.tr("cc_on") : cc.tr("cc_off") },
                                { id: "flight", name: cc.tr("uc_airplane"), on: cc.flight, d: "M10.5 13.5L3 11l1.5-2 7 1 4-5.5a1.8 1.8 0 0 1 2.5 2.5L12.5 11l1 7-2 1.5-1-6z",
                                  sub: cc.flight ? cc.tr("cc_on") : cc.tr("cc_off") }
                            ]
                            Item {
                                required property var modelData
                                required property int index
                                readonly property bool shown: cc.opened === (modelData.id === "bt" ? "bluetooth" : modelData.id)
                                width: parent.width / 4; height: parent.height
                                Rectangle { anchors.fill: parent; color: shown ? cc.amberSoft : (railM.containsMouse ? cc.hover : "transparent") }
                                Rectangle { visible: index > 0; width: 1; height: parent.height; color: cc.wellEdge }
                                Column {
                                    anchors.centerIn: parent; spacing: 3; width: parent.width - 8
                                    LineIcon { anchors.horizontalCenter: parent.horizontalCenter; width: 20; height: 20; d: modelData.d; color: modelData.on ? cc.ink : cc.ink_(0.55) }
                                    Text { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: modelData.name; color: cc.ink; font.family: cc.font_; font.pixelSize: 11; font.weight: Font.DemiBold; elide: Text.ElideRight }
                                    Text { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: modelData.sub; color: cc.ink_(0.6); font.family: cc.font_; font.pixelSize: 10; elide: Text.ElideRight }
                                }
                                Rectangle { anchors.bottom: parent.bottom; anchors.horizontalCenter: parent.horizontalCenter; width: parent.width * 0.52; height: 3; radius: 1.5
                                            color: modelData.on ? cc.amber : "transparent" }
                                MouseArea {
                                    id: railM
                                    anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                                    onClicked: (m) => {
                                        if (modelData.list && m.button === Qt.LeftButton) cc.toggleOpen(modelData.id === "bt" ? "bluetooth" : "wifi")
                                        else cc.hit(modelData.id)
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // ---- Wi-Fi, opened inside the panel
            Rise {
                n: 3; visible: cc.opened === "wifi"; height: wifiCol.implicitHeight + 12
                Rectangle {
                    anchors.fill: parent; radius: 16; color: cc.well; border.color: cc.wellEdge
                    Column {
                        id: wifiCol
                        x: 6; y: 6; width: parent.width - 12
                        Head { label: cc.tr("ctl_wifi"); on: cc.wifi && !cc.flight; onFlip: { cc.hit("wifi"); cc.refreshSoon() } }
                        Repeater {
                            model: cc.wifi && !cc.flight ? cc.nets.slice(0, 6) : []
                            ListRow {
                                required property var modelData
                                strong: modelData.active || (modelData.ssid === cc.network && cc.network !== "")
                                label: modelData.ssid
                                note: strong ? cc.tr("uc_connected") : (cc.joining === modelData.ssid ? cc.tr("uc_joiningshort")
                                      : (modelData.known ? cc.tr("uc_saved") : (modelData.secure ? "" : cc.tr("uc_open"))))
                                icon: Ic.I.wifi; level: modelData.signal
                                lock: modelData.secure
                                onTap: if (!strong) { cc.joining = modelData.ssid; cc.pickNet(modelData.ssid, modelData.secure, modelData.known); cc.refreshSoon() }
                            }
                        }
                        Text { visible: cc.busy && cc.nets.length === 0 && cc.wifi; x: 10; height: 34; verticalAlignment: Text.AlignVCenter
                               text: cc.tr("uc_looking"); color: cc.ink_(0.6); font.family: cc.font_; font.pixelSize: 12 }

                        // the internet: speed, and Fix internet
                        Rectangle { visible: cc.online; x: 4; width: parent.width - 8; height: 1; color: cc.wellEdge }
                        Item {
                            visible: cc.online
                            width: parent.width; height: 44
                            Column {
                                x: 10; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 20 - netBtns.width
                                Text { text: cc.tr("uc_internet"); color: cc.ink; font.family: cc.font_; font.pixelSize: 13; font.weight: Font.DemiBold }
                                Text {
                                    width: parent.width; elide: Text.ElideRight; font.family: cc.font_; font.pixelSize: 11
                                    color: cc.slow ? "#ff8a7a" : cc.ink_(0.62)
                                    text: cc.fixing ? cc.tr("uc_fixing")
                                        : cc.connectivity === "portal" ? cc.tr("uc_portal")
                                        : cc.speed === "checking" ? cc.tr("uc_checking")
                                        : cc.speed === "none" ? cc.tr("uc_nonet")
                                        : cc.speed !== "" ? cc.speed + " Mbps · " + (cc.slow ? cc.tr("uc_slow") : (parseFloat(cc.speed) < 10 ? cc.tr("uc_ok") : cc.tr("uc_fast")))
                                        : (cc.metered && cc.dataBytes > 0 ? cc.tr("uc_metered").replace("%1", cc.bytes(cc.dataBytes)) : cc.tr("uc_checkhint"))
                                }
                            }
                            Row {
                                id: netBtns
                                anchors.right: parent.right; anchors.rightMargin: 6; anchors.verticalCenter: parent.verticalCenter; spacing: 6
                                Pill { label: cc.tr("uc_signin"); strong: true; visible: !cc.fixing && cc.connectivity === "portal"; onTap: cc.action("portal") }
                                Pill { label: cc.tr("uc_speed"); visible: !cc.fixing && cc.connectivity !== "portal"; onTap: cc.checkSpeed() }
                                Pill { label: cc.tr("uc_fixnet"); strong: cc.slow; visible: !cc.fixing && cc.connectivity !== "portal"; onTap: cc.fixNow() }
                            }
                        }
                        Repeater {
                            model: cc.fixSteps
                            Item {
                                required property var modelData
                                width: parent.width; height: 26
                                Text { x: 12; width: 16; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 13; font.weight: Font.Bold
                                       text: modelData.state === "ok" ? "\u2713" : (modelData.state === "fail" ? "\u00d7" : "\u2026")
                                       color: modelData.state === "ok" ? cc.green : (modelData.state === "fail" ? cc.red : cc.amber) }
                                Text { x: 32; width: parent.width - 40; anchors.verticalCenter: parent.verticalCenter; elide: Text.ElideRight
                                       text: cc.tr("uc_fx_" + modelData.key); color: cc.ink_(0.85); font.family: cc.font_; font.pixelSize: 12 }
                            }
                        }
                        Text { visible: cc.fixResult !== ""; x: 12; width: parent.width - 24; wrapMode: Text.WordWrap; topPadding: 2; bottomPadding: 6
                               text: cc.fixResult === "ok" ? cc.tr("uc_fixok") : cc.tr("uc_fixfail"); color: cc.fixResult === "ok" ? cc.ink_(0.8) : "#ff8a7a"
                               font.family: cc.font_; font.pixelSize: 12 }
                        ListRow { label: cc.tr("uc_wifiset"); dim: true; onTap: cc.action("open:wifi") }
                    }
                }
            }

            // ---- Bluetooth, opened inside the panel
            Rise {
                n: 3; visible: cc.opened === "bluetooth"; height: btCol.implicitHeight + 12
                Rectangle {
                    anchors.fill: parent; radius: 16; color: cc.well; border.color: cc.wellEdge
                    Column {
                        id: btCol
                        x: 6; y: 6; width: parent.width - 12
                        Head { label: cc.tr("ctl_bt"); on: cc.bt && !cc.flight; onFlip: cc.hit("bt") }
                        Repeater {
                            model: cc.bt && !cc.flight ? cc.devs : []
                            ListRow {
                                required property var modelData
                                strong: modelData.connected
                                label: modelData.name
                                note: modelData.connected ? cc.tr("uc_connected") : cc.tr("uc_paired")
                                batt: modelData.battery
                                onTap: cc.pickDev(modelData.mac, modelData.connected)
                            }
                        }
                        Text { visible: cc.bt && !cc.busy && cc.devs.length === 0; x: 10; height: 34; verticalAlignment: Text.AlignVCenter
                               text: cc.tr("uc_nopaired"); color: cc.ink_(0.6); font.family: cc.font_; font.pixelSize: 12 }
                        ListRow { label: cc.tr("uc_adddev"); dim: true; onTap: cc.action("open:bluetooth") }
                    }
                }
            }

            // ---- the one-tap buttons, two rows of three: Silent · Night light · Dark /
            // Battery saver · Projector. Dark keeps the theme: only its look turns light or dark.
            Rise {
                n: 4; height: 82
                Grid {
                    anchors.fill: parent; columns: 3; spacing: 6
                    Repeater {
                        model: [
                            { id: "silent", name: cc.tr("uc_silent"), on: cc.silent },
                            { id: "night", name: cc.tr("uc_night"), on: cc.warm },
                            { id: "dark", name: cc.tr("dark"), on: !cc.light },
                            { id: "saver", name: cc.tr("uc_saver"), on: cc.saver },
                            { id: "projector", name: cc.tr("uc_projector"), on: cc.opened === "projector" || (cc.screens > 1 && cc.screensMode !== "internal") }
                        ]
                        Rectangle {
                            required property var modelData
                            width: (parent.width - 12) / 3; height: 38; radius: 19
                            color: modelData.on ? cc.amber : (qM.containsMouse ? cc.hover : cc.well)
                            border.color: modelData.on ? cc.amber : (cc.light ? Qt.rgba(0, 0, 0, 0.12) : Qt.rgba(1, 1, 1, 0.12))
                            Behavior on color { enabled: !cc.lite; ColorAnimation { duration: 140 } }
                            Text { anchors.centerIn: parent; width: parent.width - 8; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
                                   text: modelData.name; color: modelData.on ? cc.amberInk : cc.ink; font.family: cc.font_; font.pixelSize: 12; font.weight: Font.DemiBold; font.letterSpacing: -0.2 }
                            MouseArea {
                                id: qM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (modelData.id === "silent") cc.hit("focus")
                                    else if (modelData.id === "night") cc.hit("night")
                                    else if (modelData.id === "dark") cc.hit("dark")
                                    else if (modelData.id === "saver") cc.action(cc.saver ? "saver:off" : "saver:on")
                                    else cc.toggleOpen("projector")
                                }
                            }
                        }
                    }
                }
            }
            Rise {
                n: 4; visible: cc.saver || cc.silent; height: 16
                Text { width: parent.width; elide: Text.ElideRight; font.family: cc.font_; font.pixelSize: 11; color: cc.ink_(0.65)
                       text: [cc.silent ? cc.tr("uc_silentnote") : "", cc.saver ? cc.tr("uc_savernote") : ""].filter(s => s).join("  ·  ") }
            }

            // ---- Projector / TV
            Rise {
                n: 4; visible: cc.opened === "projector"; height: projCol.implicitHeight + 12
                Rectangle {
                    anchors.fill: parent; radius: 16; color: cc.well; border.color: cc.wellEdge
                    Column {
                        id: projCol
                        x: 6; y: 6; width: parent.width - 12
                        Text { x: 10; height: 30; verticalAlignment: Text.AlignVCenter; text: cc.tr("uc_projtitle"); color: cc.ink; font.family: cc.font_; font.pixelSize: 13; font.weight: Font.DemiBold }
                        Text { visible: cc.screens < 2; x: 10; width: parent.width - 20; wrapMode: Text.WordWrap; bottomPadding: 6
                               text: cc.tr("uc_noscreen"); color: cc.ink_(0.65); font.family: cc.font_; font.pixelSize: 12 }
                        Row {
                            visible: cc.screens > 1
                            x: 4; width: parent.width - 8; spacing: 6; bottomPadding: 6
                            Repeater {
                                model: [
                                    { id: "mirror", name: cc.tr("uc_mirror_b"), sub: cc.tr("uc_mirror_s") },
                                    { id: "extend", name: cc.tr("uc_extend_b"), sub: cc.tr("uc_extend_s") },
                                    { id: "internal", name: cc.tr("uc_only_b"), sub: cc.tr("uc_only_s") }
                                ]
                                Rectangle {
                                    required property var modelData
                                    readonly property bool on: cc.screensMode === modelData.id
                                    width: (parent.width - 12) / 3; height: 56; radius: 14
                                    color: on ? cc.amberSoft : (pM.containsMouse ? cc.hover : "transparent")
                                    border.color: on ? cc.amber : cc.wellEdge
                                    Column {
                                        anchors.centerIn: parent; width: parent.width - 10; spacing: 2
                                        Text { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: modelData.name; color: cc.ink; font.family: cc.font_; font.pixelSize: 12; font.weight: Font.DemiBold; elide: Text.ElideRight }
                                        Text { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: modelData.sub; color: cc.ink_(0.6); font.family: cc.font_; font.pixelSize: 10; elide: Text.ElideRight }
                                    }
                                    MouseArea { id: pM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: cc.action("screens:" + modelData.id) }
                                }
                            }
                        }
                        ListRow { label: cc.tr("uc_wireless"); note: cc.tr("uc_nocable"); dim: true; onTap: cc.action("screens") }
                    }
                }
            }

            // ---- the sunrise sliders
            Rise {
                n: 5; height: 30
                SunSlider { anchors.fill: parent; value: Math.max(0, cc.brightness); enabled: cc.brightness >= 0; d: Ic.I.sun
                            onMoved: (v) => cc.setBrightness(Math.max(0.03, v)) }
            }
            Rise {
                n: 5; height: 30
                SunSlider { anchors.fill: parent; value: cc.muted ? 0 : cc.volume; d: cc.muted ? Ic.I.mute : Ic.I.volume
                            onMoved: (v) => { cc.setVolume(v); if (cc.muted && v > 0) cc.setMute(false) }
                            onIconTap: cc.setMute(!cc.muted) }
            }

            // ---- what's playing
            Rise {
                n: 6; visible: cc.media !== null; height: 56
                Rectangle {
                    anchors.fill: parent; radius: 16; color: cc.well; border.color: cc.wellEdge
                    Rectangle {
                        id: art; x: 8; anchors.verticalCenter: parent.verticalCenter; width: 40; height: 40; radius: 10; clip: true; color: cc.ink_(0.1)
                        Image { anchors.fill: parent; source: cc.media && cc.media.art ? cc.media.art : ""; fillMode: Image.PreserveAspectCrop; visible: status === Image.Ready }
                        LineIcon { visible: !(cc.media && cc.media.art); anchors.centerIn: parent; width: 18; height: 18; d: Ic.I.music; color: cc.ink_(0.6) }
                    }
                    Column {
                        x: 58; anchors.verticalCenter: parent.verticalCenter; width: parent.width - x - 104
                        Text { width: parent.width; elide: Text.ElideRight; text: cc.media ? (cc.media.title || "") : ""; color: cc.ink; font.family: cc.font_; font.pixelSize: 13; font.weight: Font.DemiBold }
                        Text { width: parent.width; elide: Text.ElideRight; text: cc.media ? (cc.media.artist || "") : ""; color: cc.ink_(0.6); font.family: cc.font_; font.pixelSize: 11 }
                    }
                    Row {
                        anchors.right: parent.right; anchors.rightMargin: 10; anchors.verticalCenter: parent.verticalCenter; spacing: 4
                        Repeater {
                            model: [["previous", Ic.I.prev], ["toggle", cc.media && cc.media.playing ? Ic.I.pause : Ic.I.play], ["next", Ic.I.next]]
                            RoundBtn { required property var modelData; size: 30; d: modelData[1]; onTap: cc.media_(modelData[0]) }
                        }
                    }
                }
            }

            // ---- Screenshot & record
            Rise {
                n: 6; visible: cc.opened === "capture"; height: capCol.implicitHeight + 12
                Rectangle {
                    anchors.fill: parent; radius: 16; color: cc.well; border.color: cc.wellEdge
                    Column {
                        id: capCol
                        x: 6; y: 6; width: parent.width - 12; spacing: 6
                        Row {
                            x: 4; width: parent.width - 8; spacing: 6
                            Repeater {
                                model: [
                                    { id: "screenshot", name: cc.tr("uc_area"), key: "Super+Shift+S", w: 26, h: 18, dash: true },
                                    { id: "screenshot-screen", name: cc.tr("uc_whole"), key: "Shift+Print", w: 34, h: 22, dash: false },
                                    { id: "record", name: cc.recording ? cc.tr("uc_stoprec") : cc.tr("uc_record"), key: "Super+Print", w: 0, h: 0, dash: false }
                                ]
                                Rectangle {
                                    required property var modelData
                                    width: (parent.width - 12) / 3; height: 78; radius: 14
                                    color: cM.containsMouse ? cc.hover : "transparent"; border.color: cc.wellEdge
                                    Item {
                                        anchors.horizontalCenter: parent.horizontalCenter; y: 12; width: 36; height: 24
                                        Rectangle { visible: modelData.w > 0; anchors.centerIn: parent; width: modelData.w; height: modelData.h; radius: 4
                                                    color: "transparent"; border.color: cc.amber; border.width: modelData.dash ? 1.5 : 2 }
                                        Rectangle { visible: modelData.w === 0; anchors.centerIn: parent; width: 20; height: 20; radius: 10; color: "transparent"; border.color: cc.red; border.width: 2
                                            Rectangle { anchors.centerIn: parent; width: cc.recording ? 8 : 10; height: width; radius: cc.recording ? 2 : 5; color: cc.red } }
                                    }
                                    Text { y: 42; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: modelData.name; color: cc.ink; font.family: cc.font_; font.pixelSize: 12; font.weight: Font.DemiBold; elide: Text.ElideRight }
                                    Text { y: 58; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: modelData.key; color: cc.ink_(0.5); font.family: cc.font_; font.pixelSize: 10 }
                                    MouseArea { id: cM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: cc.action(modelData.id) }
                                }
                            }
                        }
                        Text { x: 10; width: parent.width - 20; wrapMode: Text.WordWrap; bottomPadding: 4
                               text: cc.tr("uc_capnote"); color: cc.ink_(0.6); font.family: cc.font_; font.pixelSize: 11 }
                    }
                }
            }

            // ---- the footer: battery · network, and Capture / Edit / Settings
            Rise {
                n: 7; height: 40
                Text {
                    anchors.left: parent.left; anchors.leftMargin: 4; anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - foot.width - 12; elide: Text.ElideRight
                    color: cc.ink_(0.7); font.family: cc.font_; font.pixelSize: 12
                    text: [cc.battery >= 0 ? cc.battery + "%" + (cc.charging ? " \u26a1" : (cc.battLeft > 0 ? " · " + cc.hm(cc.battLeft) : "")) : "",
                           cc.flight ? cc.tr("uc_airplane") : (cc.hotspot ? cc.tr("uc_share") : (cc.network || ""))].filter(s => s).join("  ·  ")
                }
                Row {
                    id: foot
                    anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; spacing: 6
                    RoundBtn { size: 36; ring: true; tip: cc.tr("uc_capture"); on: cc.opened === "capture" || cc.recording; d: "M4 8V6a2 2 0 0 1 2-2h2M16 4h2a2 2 0 0 1 2 2v2M20 16v2a2 2 0 0 1-2 2h-2M8 20H6a2 2 0 0 1-2-2v-2M12 9a3 3 0 1 0 0 6a3 3 0 1 0 0-6z"
                               onTap: cc.toggleOpen("capture") }
                    RoundBtn { size: 36; d: cc.cog; tip: cc.tr("uc_settings"); onTap: cc.action("open:settings") }
                }
            }
        }
        }
    }

    // ==================================================================== pieces
    // a row that rises into place as the panel opens
    component Rise: Item {
        property int n: 0
        width: parent ? parent.width : 0
        readonly property real e: cc.rise(n)
        opacity: e
        transform: Translate { y: (1 - e) * 10 }
    }
    component Pill: Rectangle {
        id: pill
        property string label: ""
        property bool strong: false
        signal tap()
        width: pt.implicitWidth + 24; height: 28; radius: 14
        color: strong ? (pm.containsMouse ? Qt.lighter(cc.amber, 1.08) : cc.amber) : (pm.containsMouse ? cc.hover : "transparent")
        border.color: strong ? cc.amber : (cc.light ? Qt.rgba(0, 0, 0, 0.2) : Qt.rgba(1, 1, 1, 0.25))
        Text { id: pt; anchors.centerIn: parent; text: pill.label; color: pill.strong ? cc.amberInk : cc.ink; font.family: cc.font_; font.pixelSize: 12; font.weight: Font.DemiBold }
        MouseArea { id: pm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: pill.tap() }
    }
    component RoundBtn: Rectangle {
        id: rb
        property string d: ""
        property int size: 32
        property bool ring: false
        property bool on: false
        property string tip: ""
        signal tap()
        width: size; height: size; radius: size / 2
        Rectangle {
            visible: rb.tip !== "" && rm.containsMouse
            anchors.bottom: parent.top; anchors.bottomMargin: 6; anchors.horizontalCenter: parent.horizontalCenter
            width: tipT.implicitWidth + 14; height: 22; radius: 6; color: cc.light ? "#1b1c22" : "#f2f3f7"
            Text { id: tipT; anchors.centerIn: parent; text: rb.tip; color: cc.light ? "#f2f3f7" : "#1b1c22"; font.family: cc.font_; font.pixelSize: 11; font.weight: Font.DemiBold }
        }
        color: on ? cc.amberSoft : (rm.containsMouse ? cc.hover : (ring ? "transparent" : cc.well))
        border.color: ring ? cc.amber : (on ? cc.amber : "transparent"); border.width: ring ? 1.5 : 1
        LineIcon { anchors.centerIn: parent; width: rb.size * 0.48; height: width; d: rb.d; color: rb.ring ? cc.amber : cc.ink; stroke: 1.9 }
        MouseArea { id: rm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: rb.tap() }
    }
    // the head of an opened list: its name and an on/off switch
    component Head: Item {
        id: hd
        property string label: ""
        property bool on: false
        signal flip()
        width: parent ? parent.width : 0; height: 36
        Text { x: 10; anchors.verticalCenter: parent.verticalCenter; text: hd.label; color: cc.ink; font.family: cc.font_; font.pixelSize: 13; font.weight: Font.DemiBold }
        Rectangle {
            anchors.right: parent.right; anchors.rightMargin: 8; anchors.verticalCenter: parent.verticalCenter
            width: 38; height: 22; radius: 11
            color: hd.on ? cc.amber : (cc.light ? Qt.rgba(0, 0, 0, 0.18) : Qt.rgba(1, 1, 1, 0.2))
            Rectangle { x: hd.on ? parent.width - width - 2 : 2; y: 2; width: 18; height: 18; radius: 9; color: "white"
                        Behavior on x { enabled: !cc.lite; NumberAnimation { duration: 140 } } }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: hd.flip() }
        }
    }
    component ListRow: Rectangle {
        id: lr
        property string label: ""
        property string note: ""
        property string icon: ""
        property int level: -1
        property int batt: -1
        property bool lock: false
        property bool strong: false
        property bool dim: false
        signal tap()
        width: parent ? parent.width : 0; height: 38; radius: 10
        color: strong ? cc.amberSoft : (lm.containsMouse ? cc.hover : "transparent")
        LineIcon { id: li; visible: lr.icon !== ""; x: 10; anchors.verticalCenter: parent.verticalCenter; width: 16; height: 16; d: lr.icon
                   color: lr.level < 0 || lr.level >= 55 ? cc.ink_(0.85) : cc.ink_(lr.level >= 30 ? 0.6 : 0.4) }
        Text {
            x: lr.icon !== "" ? 34 : 10; anchors.verticalCenter: parent.verticalCenter
            width: parent.width - x - rr.width - 16; elide: Text.ElideRight
            text: lr.label; color: lr.dim ? cc.ink_(0.75) : cc.ink; font.family: cc.font_; font.pixelSize: 13; font.weight: lr.strong ? Font.DemiBold : Font.Normal
        }
        Row {
            id: rr
            anchors.right: parent.right; anchors.rightMargin: 10; anchors.verticalCenter: parent.verticalCenter; spacing: 8
            Rectangle {
                visible: lr.batt >= 0; anchors.verticalCenter: parent.verticalCenter
                width: 24; height: 10; radius: 3; color: "transparent"; border.color: cc.ink_(0.4)
                Rectangle { x: 2; y: 2; height: 6; radius: 1.5; width: Math.max(1, 20 * lr.batt / 100)
                            color: lr.batt <= 15 ? cc.red : (lr.batt <= 40 ? cc.amber : cc.green) }
            }
            Text { visible: lr.batt >= 0; anchors.verticalCenter: parent.verticalCenter; text: lr.batt + "%"; color: cc.ink_(0.6); font.family: cc.font_; font.pixelSize: 11 }
            LineIcon { visible: lr.lock && !lr.strong; anchors.verticalCenter: parent.verticalCenter; width: 12; height: 12; d: Ic.I.lock; color: cc.ink_(0.5) }
            Text { visible: lr.note !== ""; anchors.verticalCenter: parent.verticalCenter; text: lr.note; font.family: cc.font_; font.pixelSize: 11
                   color: lr.strong ? cc.amber : cc.ink_(0.6) }
        }
        MouseArea { id: lm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: lr.tap() }
    }
    // a slider coloured like a sunrise: dusk blue, then orange, then the sun
    component SunSlider: Item {
        id: ss
        property real value: 0
        property string d: ""
        signal moved(real v)
        signal iconTap()
        readonly property real shown: dragArea.pressed ? dragArea.v : value
        opacity: enabled ? 1 : 0.4
        LineIcon { id: si; anchors.verticalCenter: parent.verticalCenter; width: 18; height: 18; d: ss.d; color: cc.ink_(0.8); stroke: 2
                   MouseArea { anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor; onClicked: ss.iconTap() } }
        Item {
            id: track
            x: 32; width: parent.width - x - 44; height: parent.height
            Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 6; radius: 3; color: cc.light ? Qt.rgba(0, 0, 0, 0.1) : Qt.rgba(1, 1, 1, 0.12) }
            Item {
                anchors.verticalCenter: parent.verticalCenter; height: 6; width: parent.width * ss.shown; clip: true
                Rectangle {
                    width: track.width; height: 6; radius: 3
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0; color: "#6a6fe0" }
                        GradientStop { position: 0.55; color: "#ff8a5c" }
                        GradientStop { position: 1; color: "#ffb547" }
                    }
                }
            }
            Rectangle {
                x: track.width * ss.shown - width / 2; anchors.verticalCenter: parent.verticalCenter
                width: dragArea.pressed ? 18 : 16; height: width; radius: width / 2
                color: "#fff7ea"; border.color: Qt.rgba(1, 0.71, 0.28, 0.9); border.width: 2
                Behavior on width { NumberAnimation { duration: 90 } }
            }
            MouseArea {
                id: dragArea
                property real v: 0
                anchors.fill: parent; anchors.topMargin: -4; anchors.bottomMargin: -4
                cursorShape: Qt.PointingHandCursor
                function at(mx) { return Math.max(0, Math.min(1, mx / track.width)) }
                onPressed: (m) => { v = at(m.x); ss.moved(v) }
                onPositionChanged: (m) => { if (pressed) { v = at(m.x); ss.moved(v) } }
                onWheel: (w) => ss.moved(Math.max(0, Math.min(1, ss.value + (w.angleDelta.y > 0 ? 0.05 : -0.05))))
            }
        }
        Text { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; width: 38; horizontalAlignment: Text.AlignRight
               text: Math.round(ss.shown * 100) + "%"; color: cc.ink_(0.7); font.family: cc.font_; font.pixelSize: 12 }
    }
}
