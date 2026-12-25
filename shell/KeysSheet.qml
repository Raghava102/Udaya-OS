// Super+K: every Udaya OS shortcut on one sheet (classic-style). Esc closes.
import QtQuick

Item {
    id: ks
    focus: true
    property var theme: null
    property var tr: function (k) { return k }      // words in the user's language (from shell.qml)
    property var loc: Qt.locale()
    property bool lite: false
    signal closed()

    readonly property color bg: theme ? theme.bg : "#16121f"
    readonly property color fg: theme ? theme.text : "#fff5eb"
    readonly property color muted_: theme ? theme.muted : "#8a8099"
    readonly property color accent: theme ? theme.accent : "#ff8a4c"

    readonly property var groups: [
        { title: tr("k_apps"), keys: [["Super + Space", tr("k_launcher")], ["Super + Return", tr("d_terminal")], ["Super + Shift + B", tr("k_browser")],
                                ["Super + Shift + F", tr("d_files")], ["Super + A", tr("k_cc")], ["Super + U", tr("ask_k")], ["Super + K", tr("k_sheet")], ["Super + F1", tr("hl_title")],
                                ["Super + Escape  ·  Super + L", tr("lock")], ["Super + E", tr("d_files")], ["Super + I", tr("d_settings")],
                                ["Super + N", tr("nc_title")]] },
        { title: tr("k_windows"), keys: [["Super + W  ·  Alt + F4", tr("k_close")], ["Super + D", tr("k_showdesk")], ["Super + F", tr("k_max")], ["Super + Ctrl + F", tr("k_full")], ["Super + M", tr("k_min")], ["Super + Shift + M", tr("k_showmin")], ["Super + T", tr("k_float")],
                                   ["Super + J", tr("k_flip")], ["Super + Arrows", tr("k_focus")],
                                   ["Super + Shift + Arrows", tr("k_swap")], ["Super + − / =", tr("k_size")],
                                   ["Super + drag", tr("k_drag")]] },
        { title: tr("k_ws"), keys: [["Super + 1…9", tr("k_go")], ["Super + Shift + 1…9", tr("k_send")],
                                      ["Super + Tab", tr("k_nextws")], ["3-finger swipe", tr("k_swipe")]] },
        { title: tr("k_look"), keys: [["Super + Ctrl + Shift + Space", tr("li_theme")], ["Super + Ctrl + Space", tr("k_wall")],
                                         ["Print", tr("k_area")], ["Shift + Print", tr("k_screen")], ["Super + Shift + S", tr("k_area")], ["Super + Print", tr("uc_record")], ["Super + Shift + R", tr("uc_record")],
                                         ["Ctrl + Space", tr("k_typing")], ["Super + P", tr("k_screens")]] }
    ]

    function open() { forceActiveFocus(); sheet.opacity = 1 }
    function close() { sheet.opacity = 0; closed() }
    Keys.onEscapePressed: close()
    Keys.onPressed: (e) => { if (e.key === Qt.Key_K || e.key === Qt.Key_Q) close() }

    MouseArea { anchors.fill: parent; onClicked: ks.close() }
    Rectangle { anchors.fill: parent; color: "black"; opacity: 0.35 }

    Rectangle {
        id: sheet
        anchors.centerIn: parent
        width: Math.min(parent.width - 80, 1100)
        height: grid.implicitHeight + 90
        // small screens (1366x768 and less): shrink to fit instead of cutting off
        scale: Math.min(1, (parent.height - 40) / height)
        radius: 14
        color: ks.bg
        border.color: ks.accent; border.width: 2
        Behavior on opacity { enabled: !ks.lite; NumberAnimation { duration: 150 } }

        Text {
            x: 28; y: 22
            text: ks.tr("k_title")
            color: ks.fg; font.family: "JetBrains Mono"; font.pixelSize: 18; font.weight: Font.Bold
        }
        Text {
            anchors.right: parent.right; anchors.rightMargin: 28; y: 26
            text: ks.tr("k_hint")
            color: ks.muted_; font.family: "JetBrains Mono"; font.pixelSize: 12
        }
        Grid {
            id: grid
            x: 28; y: 64
            columns: 2
            columnSpacing: 40; rowSpacing: 22
            Repeater {
                model: ks.groups
                Column {
                    required property var modelData
                    width: (sheet.width - 56 - 40) / 2
                    spacing: 6
                    Text { text: modelData.title.toUpperCase(); color: ks.accent; font.family: "JetBrains Mono"; font.pixelSize: 11; font.weight: Font.Bold; font.letterSpacing: 1.5 }
                    Repeater {
                        model: modelData.keys
                        Item {
                            required property var modelData
                            width: parent.width; height: 22
                            Text { text: modelData[0]; color: ks.fg; font.family: "JetBrains Mono"; font.pixelSize: 13; font.weight: Font.DemiBold }
                            Text { x: parent.width * 0.5; text: modelData[1]; color: ks.muted_; font.family: "JetBrains Mono"; font.pixelSize: 13 }
                        }
                    }
                }
            }
        }
    }
}
