// Theme picker (Super+Ctrl+Shift+Space, Control Center, Settings > Appearance):
// a carousel of every theme, each card showing its wallpaper and colours with
// the name underneath, like Omarchy's. ← → to browse, Enter or click to apply,
// Esc to close. Applying runs `udaya-theme set`, which changes the whole system.
import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: tp
    focus: true
    property var theme: null
    property string current: "udaya"
    property var tr: function (k) { return k }
    property bool lite: false
    signal closed()

    property var themes: []                 // from index.json
    property var walls: ({})                // theme id -> first wallpaper
    property int sel: 0
    property real selAnim: sel
    Behavior on selAnim { enabled: !tp.lite; NumberAnimation { duration: 380; easing.type: Easing.OutCubic } }

    readonly property var picked: themes.length ? themes[Math.max(0, Math.min(sel, themes.length - 1))] : null
    readonly property color accent: picked ? picked.accent : "#ff8a4c"

    FileView {
        path: Qt.resolvedUrl("themes/index.json").toString().replace("file://", "")
        printErrors: false
        onLoaded: {
            try { tp.themes = JSON.parse(text()) } catch (e) { tp.themes = [] }
            tp.selectCurrent()
        }
    }
    // each theme's picture: the small ready-made one (/usr/share/udaya/wallpaper-thumbs, made
    // when the ISO is built) if there is one, else its first wallpaper. Read once when the
    // desktop starts, not each time the picker opens: the cards are drawn at once.
    Process {
        id: wallProbe
        running: true
        command: ["sh", "-c", "for d in /usr/share/udaya/wallpapers/*/ \"$HOME\"/.local/share/udaya/wallpapers/*/; do " +
                  "[ -d \"$d\" ] || continue; t=$(basename \"$d\"); th=/usr/share/udaya/wallpaper-thumbs/$t.jpg; " +
                  "if [ -f \"$th\" ]; then echo \"$t $th\"; continue; fi; " +
                  "f=$(ls \"$d\" 2>/dev/null | grep -Ei '\\.(webp|jpe?g|png)$' | sort | head -n1); " +
                  "[ -n \"$f\" ] && echo \"$t $d$f\"; done"]
        stdout: StdioCollector {
            onStreamFinished: {
                const w = {}
                for (const line of text.split("\n")) {
                    const i = line.indexOf(" ")
                    if (i > 0 && !w[line.slice(0, i)]) w[line.slice(0, i)] = "file://" + line.slice(i + 1)
                }
                tp.walls = w
            }
        }
    }

    function selectCurrent() {
        for (let i = 0; i < themes.length; i++) if (themes[i].id === current) { sel = i; break }
    }
    function open() {
        if (Object.keys(walls).length === 0) wallProbe.running = true
        selectCurrent()
        forceActiveFocus()
        sheet.opacity = 1
    }
    function close() { sheet.opacity = 0; closed() }
    function apply(i) {
        const t = themes[i]
        if (!t) return
        sel = i
        Quickshell.execDetached(["udaya-theme", "set", t.id])
        current = t.id
        closeLater.restart()
    }
    Timer { id: closeLater; interval: 450; onTriggered: tp.close() }

    Keys.onPressed: (e) => {
        if (e.key === Qt.Key_Escape) { close(); e.accepted = true }
        else if (e.key === Qt.Key_Right || e.key === Qt.Key_Tab) { sel = Math.min(themes.length - 1, sel + 1); e.accepted = true }
        else if (e.key === Qt.Key_Left || e.key === Qt.Key_Backtab) { sel = Math.max(0, sel - 1); e.accepted = true }
        else if (e.key === Qt.Key_Home) { sel = 0; e.accepted = true }
        else if (e.key === Qt.Key_End) { sel = themes.length - 1; e.accepted = true }
        else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space) { apply(sel); e.accepted = true }
    }

    Item {
        id: sheet
        anchors.fill: parent
        opacity: 0
        Behavior on opacity { enabled: !tp.lite; NumberAnimation { duration: 220 } }

        Rectangle {           // dim the desktop, tinted by the theme under the cursor
            anchors.fill: parent
            color: Qt.rgba(0.02, 0.02, 0.04, 0.72)
            MouseArea { anchors.fill: parent; onClicked: tp.close() }
        }
        // scroll (mouse wheel or two fingers on the touchpad) moves one card at a time
        WheelHandler {
            property real acc: 0
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            onWheel: (ev) => {
                acc += (Math.abs(ev.angleDelta.x) > Math.abs(ev.angleDelta.y) ? -ev.angleDelta.x : -ev.angleDelta.y)
                while (acc >= 120) { acc -= 120; tp.sel = Math.min(tp.themes.length - 1, tp.sel + 1) }
                while (acc <= -120) { acc += 120; tp.sel = Math.max(0, tp.sel - 1) }
            }
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.height * 0.14
            text: tp.tr("th_title")
            color: "#f4f1ec"; font.family: "Inter"; font.pixelSize: 30; font.weight: Font.DemiBold
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.height * 0.14 + 44
            text: (tp.sel + 1) + " / " + tp.themes.length + "   ·   ← →  ·  Enter  ·  Esc"
            color: Qt.rgba(1, 1, 1, 0.55); font.family: "Inter"; font.pixelSize: 14
        }

        // the cards
        Item {
            id: strip
            anchors.fill: parent
            readonly property real cw: Math.min(520, parent.width * 0.34)
            readonly property real ch: cw * 0.62
            readonly property real cy: parent.height * 0.48

            Repeater {
                model: tp.themes
                Item {
                    id: card
                    required property var modelData
                    required property int index
                    readonly property real d: index - tp.selAnim
                    readonly property bool near: Math.abs(d) < 3.6
                    visible: near
                    width: strip.cw; height: strip.ch + 56
                    x: strip.width / 2 - width / 2 + d * strip.cw * 0.78
                    y: strip.cy - strip.ch / 2
                    z: 100 - Math.abs(d)
                    scale: Math.max(0.6, 1 - Math.abs(d) * 0.16)
                    // solid cards, dimmed by a dark veil: see-through cards showed the ones
                    // behind them while sliding (two pictures, two names on top of each other)
                    opacity: Math.min(1, Math.max(0, 3.6 - Math.abs(d)))
                    property bool everNear: false
                    onNearChanged: if (near) everNear = true

                    Rectangle {          // the preview
                        id: shot
                        width: parent.width; height: strip.ch
                        radius: 16
                        color: card.modelData.bg
                        clip: true
                        border.width: card.index === tp.sel ? 3 : 1
                        border.color: card.index === tp.sel ? card.modelData.accent : Qt.rgba(1, 1, 1, 0.16)
                        Image {
                            anchors.fill: parent; anchors.margins: shot.border.width
                            // only cards on screen load their picture (all 50 at once made the
                            // ones in view wait their turn)
                            source: card.near || card.everNear ? (tp.walls[card.modelData.id] || "") : ""
                            fillMode: Image.PreserveAspectCrop
                            sourceSize: Qt.size(640, 400)
                            asynchronous: true
                        }
                        // a tiny desktop on top: bar, a window, the colours
                        Rectangle {
                            x: 10; y: 8; width: parent.width - 20; height: 18; radius: 9
                            color: Qt.rgba(Qt.color(card.modelData.bg).r, Qt.color(card.modelData.bg).g, Qt.color(card.modelData.bg).b, 0.85)
                            Row {
                                anchors.verticalCenter: parent.verticalCenter; x: 10; spacing: 5
                                Repeater {
                                    model: 4
                                    Rectangle { width: 7; height: 7; radius: 4; color: index === 0 ? card.modelData.accent : Qt.rgba(1, 1, 1, 0.35) }
                                }
                            }
                        }
                        Rectangle {
                            x: parent.width * 0.3; y: parent.height * 0.3
                            width: parent.width * 0.42; height: parent.height * 0.44; radius: 10
                            color: card.modelData.bg
                            border.color: card.modelData.accent; border.width: 2
                            Column {
                                x: 12; y: 12; spacing: 6
                                Rectangle { width: 70; height: 6; radius: 3; color: card.modelData.accent }
                                Rectangle { width: 110; height: 5; radius: 3; color: card.modelData.dark ? Qt.rgba(1, 1, 1, 0.4) : Qt.rgba(0, 0, 0, 0.35) }
                                Rectangle { width: 90; height: 5; radius: 3; color: card.modelData.dark ? Qt.rgba(1, 1, 1, 0.25) : Qt.rgba(0, 0, 0, 0.22) }
                            }
                        }
                        Rectangle {    // light / dark badge
                            anchors.right: parent.right; anchors.bottom: parent.bottom; anchors.margins: 10
                            height: 22; width: badge.implicitWidth + 18; radius: 11
                            color: Qt.rgba(0, 0, 0, 0.5)
                            Text { id: badge; anchors.centerIn: parent; text: card.modelData.dark ? tp.tr("th_dark") : tp.tr("th_light"); color: "white"; font.family: "Inter"; font.pixelSize: 11 }
                        }
                        Rectangle {    // the veil on cards to the side
                            anchors.fill: parent; radius: shot.radius
                            color: "black"; opacity: Math.min(0.62, Math.abs(card.d) * 0.4)
                            visible: opacity > 0.01
                        }
                        Rectangle {    // ✓ on the theme in use
                            visible: card.modelData.id === tp.current
                            anchors.left: parent.left; anchors.bottom: parent.bottom; anchors.margins: 10
                            width: 26; height: 26; radius: 13; color: card.modelData.accent
                            Text { anchors.centerIn: parent; text: "✓"; color: "white"; font.pixelSize: 14; font.bold: true }
                        }
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: strip.ch + 16
                        text: card.modelData.name
                        color: "#ffffff"
                        // the name of the card in the middle only: the side ones' names ran
                        // into each other while the cards slid
                        opacity: Math.max(0, 1 - Math.abs(card.d) * 1.6)
                        visible: opacity > 0.01
                        font.family: "Inter"; font.pixelSize: 22; font.weight: Font.DemiBold
                    }
                    MouseArea {
                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                        onClicked: { if (card.index === tp.sel) tp.apply(card.index); else tp.sel = card.index }
                    }
                }
            }
        }

        // apply button under the cards
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            y: strip.cy + strip.ch / 2 + 96
            width: applyText.implicitWidth + 56; height: 48; radius: 24
            color: tp.accent
            Text {
                id: applyText; anchors.centerIn: parent
                text: tp.picked && tp.picked.id === tp.current ? tp.tr("th_inuse") : tp.tr("th_apply")
                color: (0.299 * Qt.color(tp.accent).r + 0.587 * Qt.color(tp.accent).g + 0.114 * Qt.color(tp.accent).b) > 0.6 ? "#14121c" : "white"
                font.family: "Inter"; font.pixelSize: 16; font.weight: Font.DemiBold
            }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: tp.apply(tp.sel) }
        }
        // ‹ ›
        Repeater {
            model: [-1, 1]
            Rectangle {
                required property int modelData
                x: modelData < 0 ? 40 : sheet.width - 40 - width
                y: strip.cy - 28; width: 56; height: 56; radius: 28
                color: Qt.rgba(1, 1, 1, 0.1); border.color: Qt.rgba(1, 1, 1, 0.25)
                Text { anchors.centerIn: parent; anchors.verticalCenterOffset: -2; text: modelData < 0 ? "‹" : "›"; color: "white"; font.pixelSize: 30 }
                MouseArea { anchors.fill: parent; onClicked: tp.sel = Math.max(0, Math.min(tp.themes.length - 1, tp.sel + modelData)) }
            }
        }
    }
}
