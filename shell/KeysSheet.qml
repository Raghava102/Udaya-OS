// Super+K: every Udaya OS shortcut on one sheet (Omarchy-style). Esc closes.
import QtQuick

Item {
    id: ks
    focus: true
    property var theme: null
    property bool lite: false
    signal closed()

    readonly property color bg: theme ? theme.bg : "#16121f"
    readonly property color fg: theme ? theme.text : "#fff5eb"
    readonly property color muted_: theme ? theme.muted : "#8a8099"
    readonly property color accent: theme ? theme.accent : "#ff8a4c"

    readonly property var groups: [
        { title: "Apps", keys: [["Super + Space", "App launcher"], ["Super + Return", "Terminal"], ["Super + Shift + B", "Browser"],
                                ["Super + Shift + F", "Files"], ["Super + A", "Control Center"], ["Super + K", "This sheet"],
                                ["Super + Escape", "Lock"]] },
        { title: "Windows", keys: [["Super + W", "Close"], ["Super + F", "Full screen"], ["Super + T", "Float / tile"],
                                   ["Super + J", "Flip split"], ["Super + P", "Pseudo-tile"], ["Super + Arrows", "Move focus"],
                                   ["Super + Shift + Arrows", "Swap windows"], ["Super + − / =", "Narrower / wider"],
                                   ["Super + drag", "Move (left) / resize (right)"]] },
        { title: "Workspaces", keys: [["Super + 1…9", "Go to workspace"], ["Super + Shift + 1…9", "Send window there"],
                                      ["Super + Tab", "Next workspace"], ["3-finger swipe", "Switch workspace"]] },
        { title: "Look and more", keys: [["Super + Ctrl + Shift + Space", "Next theme"], ["Super + Ctrl + Space", "Next wallpaper"],
                                         ["Print", "Screenshot an area"], ["Shift + Print", "Screenshot the screen"],
                                         ["Ctrl + Space", "English ↔ తెలుగు / हिन्दी typing"]] }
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
        radius: 14
        color: ks.bg
        border.color: ks.accent; border.width: 2
        Behavior on opacity { enabled: !ks.lite; NumberAnimation { duration: 150 } }

        Text {
            x: 28; y: 22
            text: "Keyboard shortcuts"
            color: ks.fg; font.family: "JetBrains Mono"; font.pixelSize: 18; font.weight: Font.Bold
        }
        Text {
            anchors.right: parent.right; anchors.rightMargin: 28; y: 26
            text: "Super is the Windows key · Esc closes"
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
