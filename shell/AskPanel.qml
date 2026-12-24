// Ask Udaya (Super+U): a bar at the top middle, answers as cards under it.
// First the Control Center's own words-to-actions (with Undo), then /usr/lib/udaya/ask
// (sums, files, fix-it, reminders, how-to), then the AI, word by word. Esc or Super+U closes.
import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: ak
    anchors.fill: parent
    property var theme: null
    property var tr: function (k) { return k }
    property bool lite: false
    property var understand: function (q) { return null }   // UdayaCC.understand
    signal closed()

    readonly property color accent: theme ? theme.accent : "#ff8a4c"
    readonly property color ink: theme ? theme.text : "#fff5eb"
    readonly property color bg: theme ? theme.dock.pill : "#211b38"
    readonly property color sunC: theme && theme.sun ? theme.sun : "#ffce5c"
    readonly property bool shown: phase === "open"
    property string phase: "hidden"
    property var cards: []          // what the answer cards show, newest last
    property string asked: ""
    property bool busy: false
    // the AI's answer streams here, so the card is not rebuilt for every word
    property string aiText: ""
    property bool aiDone: false
    property string aiError: ""

    function open(q) {
        phase = "open"; cards = []; asked = ""; field.text = ""
        field.forceActiveFocus()
        if (q) { field.text = q; run(q) }
    }
    function close() {
        if (phase !== "open") return
        stop(); phase = "closing"; goneLater.start()
    }
    Timer { id: goneLater; interval: ak.lite ? 0 : 160; onTriggered: { ak.phase = "hidden"; ak.closed() } }
    function toggle() { if (phase === "open") close(); else open("") }

    function stop() { if (proc.running) proc.signal(15) }
    function push(c) { const a = cards.slice(); a.push(c); cards = a }

    function run(q0, source) {
        const q = (q0 || "").trim()
        if (!q) return
        stop()
        asked = q
        cards = []; aiText = ""; aiDone = false; aiError = ""
        if (!source) {
            let a = null
            try { a = ak.understand(q) } catch (e) { a = null }
            if (a) { push({ kind: "done", title: a.text, undo: a.undo || null }); return }
        }
        busy = true
        proc.command = source ? ["env", "UDAYA_ASK_SOURCE=" + source, "/usr/lib/udaya/ask", q] : ["/usr/lib/udaya/ask", q]
        proc.running = true
    }
    Process {
        id: proc
        stdout: SplitParser {
            onRead: (line) => {
                let c
                try { c = JSON.parse(line) } catch (e) { return }
                if (c.kind === "ai_start") ak.push({ kind: "ai", source: c.source, canOnline: !!c.can_online })
                else if (c.kind === "ai") ak.aiText += c.t
                else if (c.kind === "ai_error") { ak.aiError = c.text; ak.aiDone = true }
                else if (c.kind === "ai_end") ak.aiDone = true
                else ak.push(c)
            }
        }
        onExited: { ak.busy = false; ak.aiDone = true }
    }

    function press(b) {
        if (b.copy !== undefined) { Quickshell.execDetached(["wl-copy", "--", String(b.copy)]); return }
        if (b.open) { Quickshell.execDetached(["xdg-open", b.open]); close(); return }
        if (b.run) { Quickshell.execDetached(b.run); close() }
    }
    function openInText(t) {
        Quickshell.execDetached(["sh", "-c", 'f="${XDG_RUNTIME_DIR:-/tmp}/udaya-answer.txt"; printf "%s\\n" "$1" > "$f"; exec udaya-text "$f"', "sh", t])
        close()
    }

    // ---- the dimmed desktop ------------------------------------------------------------
    Rectangle {
        anchors.fill: parent
        color: "black"
        opacity: ak.shown ? 0.38 : 0
        Behavior on opacity { enabled: !ak.lite; NumberAnimation { duration: 180 } }
        MouseArea { anchors.fill: parent; onClicked: ak.close() }
    }

    Column {
        id: stack
        anchors.horizontalCenter: parent.horizontalCenter
        y: ak.shown ? 70 : 40
        opacity: ak.shown ? 1 : 0
        width: Math.min(parent.width - 48, 640)
        spacing: 10
        Behavior on y { enabled: !ak.lite; NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
        Behavior on opacity { enabled: !ak.lite; NumberAnimation { duration: 160 } }

        // ---- the bar ----
        Rectangle {
            id: bar
            width: ak.shown ? parent.width : parent.width * 0.6
            anchors.horizontalCenter: parent.horizontalCenter
            height: 58; radius: 18
            color: Qt.alpha(ak.bg, 0.97)
            border.width: 1.5; border.color: Qt.alpha(ak.accent, field.activeFocus ? 0.7 : 0.3)
            Behavior on width { enabled: !ak.lite; NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
            MouseArea { anchors.fill: parent; onClicked: field.forceActiveFocus() }
            // the Udaya sun
            Canvas {
                id: logo
                x: 16; anchors.verticalCenter: parent.verticalCenter
                width: 28; height: 28
                property color c: ak.sunC
                onCChanged: requestPaint()
                rotation: ak.busy ? 360 : 0
                RotationAnimation on rotation { running: ak.busy && !ak.lite; loops: Animation.Infinite; from: 0; to: 360; duration: 2400 }
                onPaint: {
                    const g = getContext("2d"); g.reset()
                    g.fillStyle = c; g.strokeStyle = c; g.lineWidth = 2.2; g.lineCap = "round"
                    g.beginPath(); g.arc(14, 15, 6, Math.PI, 0); g.fill()
                    for (let i = 0; i < 5; i++) {
                        const a = Math.PI + Math.PI * (i + 1) / 6
                        g.beginPath(); g.moveTo(14 + Math.cos(a) * 9, 15 + Math.sin(a) * 9)
                        g.lineTo(14 + Math.cos(a) * 12.5, 15 + Math.sin(a) * 12.5); g.stroke()
                    }
                    g.fillRect(4, 17.5, 20, 2.2); g.fillRect(8, 21.5, 12, 2.2)
                }
            }
            TextInput {
                id: field
                anchors { left: logo.right; leftMargin: 12; right: parent.right; rightMargin: 18; verticalCenter: parent.verticalCenter }
                color: ak.ink; font.family: "Inter"; font.pixelSize: 18
                selectionColor: Qt.alpha(ak.accent, 0.5)
                clip: true
                Keys.onReturnPressed: ak.run(text)
                Keys.onEnterPressed: ak.run(text)
                Keys.onEscapePressed: ak.close()
                Keys.onPressed: (e) => { if (e.key === Qt.Key_U && (e.modifiers & Qt.MetaModifier)) { ak.close(); e.accepted = true } }
                Text {
                    visible: !field.text && !field.preeditText
                    text: ak.tr("ask_ph"); color: Qt.alpha(ak.ink, 0.42); font: field.font
                }
            }
        }
        Text {
            visible: ak.cards.length === 0 && !ak.busy
            anchors.horizontalCenter: parent.horizontalCenter
            text: ak.tr("ask_hint"); color: Qt.alpha("white", 0.75); font.family: "Inter"; font.pixelSize: 12
        }

        // ---- the answers ----
        Repeater {
            model: ak.cards
            Rectangle {
                id: card
                required property var modelData
                required property int index
                readonly property var c: modelData
                width: stack.width; radius: 18
                height: body.implicitHeight + 32
                color: Qt.alpha(ak.bg, 0.97)
                border.width: 1; border.color: Qt.alpha(ak.ink, 0.1)
                // slide in
                opacity: 0; property real dy: 14
                transform: Translate { y: card.dy }
                Component.onCompleted: { opacity = 1; dy = 0 }
                Behavior on opacity { enabled: !ak.lite; NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                Behavior on dy { enabled: !ak.lite; NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
                MouseArea { anchors.fill: parent }

                Column {
                    id: body
                    x: 18; y: 16; width: parent.width - 36
                    spacing: 8

                    // header: what kind of answer
                    Text {
                        width: parent.width
                        visible: text !== ""
                        text: card.c.kind === "ai" ? (card.c.source === "online" ? ak.tr("ask_src_on") : ak.tr("ask_src_off"))
                            : card.c.kind === "done" ? ak.tr("ask_done") : (card.c.title || "")
                        color: card.c.kind === "ai" || card.c.kind === "done" ? ak.accent : Qt.alpha(ak.ink, 0.65)
                        font.family: "Inter"; font.pixelSize: 12; font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }
                    // done: the action, in plain words
                    Text {
                        width: parent.width; visible: card.c.kind === "done"
                        text: card.c.kind === "done" ? card.c.title : ""
                        color: ak.ink; font.family: "Inter"; font.pixelSize: 17; font.weight: Font.DemiBold; wrapMode: Text.WordWrap
                    }
                    // the big number or time
                    Text {
                        width: parent.width; visible: !!card.c.big
                        text: card.c.big || ""
                        color: ak.ink; font.family: "Inter"; font.pixelSize: 30; font.weight: Font.Bold; wrapMode: Text.WordWrap
                    }
                    Text {
                        width: parent.width; visible: !!card.c.sub
                        text: card.c.sub || ""
                        color: Qt.alpha(ak.ink, 0.7); font.family: "Inter"; font.pixelSize: 13; wrapMode: Text.WordWrap
                    }
                    // how-to text
                    Text {
                        width: parent.width; visible: !!card.c.text && card.c.kind !== "ai"
                        text: card.c.kind !== "ai" ? (card.c.text || "") : ""
                        color: ak.ink; font.family: "Inter"; font.pixelSize: 14; lineHeight: 1.25; wrapMode: Text.WordWrap
                    }
                    // the AI's words, as they come
                    Text {
                        width: parent.width; visible: card.c.kind === "ai"
                        text: card.c.kind === "ai" ? (ak.aiText.replace(/^\s+/, "") + (ak.aiDone ? "" : " ▍")) : ""
                        color: ak.ink; font.family: "Inter"; font.pixelSize: 14; lineHeight: 1.3; wrapMode: Text.WordWrap
                        textFormat: Text.PlainText
                    }
                    Text {
                        width: parent.width; visible: card.c.kind === "ai" && ak.aiError !== ""
                        text: ak.aiError
                        color: "#ff6b6b"; font.family: "Inter"; font.pixelSize: 13; wrapMode: Text.WordWrap
                    }
                    // fix-it: what was checked
                    Repeater {
                        model: card.c.steps || []
                        Row {
                            required property var modelData
                            spacing: 8
                            Rectangle {
                                width: 8; height: 8; radius: 4; anchors.verticalCenter: parent.verticalCenter
                                color: modelData.state === "ok" ? "#30d158" : modelData.state === "bad" ? "#ff6b6b" : "#ffb340"
                            }
                            Text { text: modelData.text; color: ak.ink; font.family: "Inter"; font.pixelSize: 13; width: body.width - 16; wrapMode: Text.WordWrap }
                        }
                    }
                    // files
                    Repeater {
                        model: card.c.items || []
                        Rectangle {
                            required property var modelData
                            width: body.width; height: 40; radius: 10
                            color: fm.containsMouse ? Qt.alpha(ak.ink, 0.08) : "transparent"
                            Column {
                                x: 8; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 16
                                Text { width: parent.width; text: modelData.name; color: ak.ink; font.family: "Inter"; font.pixelSize: 13; elide: Text.ElideMiddle }
                                Text { width: parent.width; text: modelData.where; color: Qt.alpha(ak.ink, 0.55); font.family: "Inter"; font.pixelSize: 11; elide: Text.ElideRight }
                            }
                            MouseArea { id: fm; anchors.fill: parent; hoverEnabled: true; onClicked: ak.press({ open: modelData.path }) }
                        }
                    }
                    // buttons
                    Flow {
                        width: parent.width; spacing: 8
                        visible: btns.count > 0
                        Repeater {
                            id: btns
                            model: {
                                const c = card.c
                                if (c.kind === "done") return c.undo ? [{ label: ak.tr("ask_undo"), undo: true }] : []
                                if (c.kind === "ai") {
                                    if (!ak.aiDone || !ak.aiText.trim()) return []
                                    const t = ak.aiText.trim()
                                    const b = [{ label: ak.tr("ask_copy"), copy: t }, { label: ak.tr("ask_opentext"), text: t }]
                                    if (c.canOnline) b.push({ label: ak.tr("ask_askonline"), online: true })
                                    return b
                                }
                                return c.buttons || []
                            }
                            Rectangle {
                                required property var modelData
                                required property int index
                                height: 32; radius: 10
                                width: bl.implicitWidth + 26
                                color: index === 0 ? (bm.containsMouse ? Qt.lighter(ak.accent, 1.1) : ak.accent) : (bm.containsMouse ? Qt.alpha(ak.ink, 0.16) : Qt.alpha(ak.ink, 0.09))
                                Text { id: bl; anchors.centerIn: parent; text: modelData.label; font.family: "Inter"; font.pixelSize: 13; font.weight: Font.DemiBold
                                       color: index === 0 ? "#1a1420" : ak.ink }
                                MouseArea {
                                    id: bm; anchors.fill: parent; hoverEnabled: true
                                    onClicked: {
                                        const b = modelData
                                        if (b.undo) { const u = card.c.undo; if (u) u(); ak.cards = [] }
                                        else if (b.text !== undefined) ak.openInText(b.text)
                                        else if (b.online) ak.run(ak.asked, "online")
                                        else ak.press(b)
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
