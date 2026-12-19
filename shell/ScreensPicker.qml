// "How should the screens work?" - like Windows' Win+P. Opens with Super+P,
// from the Control Center, and by itself when a second screen is plugged in.
import QtQuick
import "icons.js" as Ic

Item {
    id: sp
    anchors.fill: parent
    property var theme: null
    property var tr: function (k) { return k }
    property string mode: "extend"
    property int count: 1
    signal pick(string mode)
    signal closed()

    readonly property color accent: theme ? theme.accent : "#ff8a4c"
    readonly property color ink: theme ? theme.text : "#fff5eb"
    readonly property color bg: theme ? theme.dock.pill : "#211b38"
    readonly property var options: [
        { id: "internal", key: "ds_internal", sub: "ds_internal_sub" },
        { id: "mirror", key: "ds_mirror", sub: "ds_mirror_sub" },
        { id: "extend", key: "ds_extend", sub: "ds_extend_sub" },
        { id: "external", key: "ds_external", sub: "ds_external_sub" }
    ]
    property int sel: 2
    function open() {
        for (let i = 0; i < options.length; i++) if (options[i].id === mode) sel = i
        keys.forceActiveFocus()
    }
    function choose(i) { sp.pick(options[i].id); sp.closed() }

    Rectangle { anchors.fill: parent; color: "#66000000"
        MouseArea { anchors.fill: parent; onClicked: sp.closed() } }

    Rectangle {
        id: panel
        anchors.centerIn: parent
        width: Math.min(parent.width - 40, 4 * 170 + 3 * 12 + 48)
        height: col.implicitHeight + 44
        radius: 22
        color: Qt.alpha(sp.bg, 0.97)
        border.color: Qt.rgba(1, 1, 1, 0.12)
        MouseArea { anchors.fill: parent }
        Item {
            id: keys
            focus: true
            Keys.onLeftPressed: sp.sel = (sp.sel + 3) % 4
            Keys.onRightPressed: sp.sel = (sp.sel + 1) % 4
            Keys.onTabPressed: sp.sel = (sp.sel + 1) % 4
            Keys.onReturnPressed: sp.choose(sp.sel)
            Keys.onEnterPressed: sp.choose(sp.sel)
            Keys.onEscapePressed: sp.closed()
            Keys.onPressed: (e) => { if (e.key === Qt.Key_P && (e.modifiers & Qt.MetaModifier)) { sp.sel = (sp.sel + 1) % 4; e.accepted = true } }
        }
        Column {
            id: col
            x: 24; y: 22
            width: parent.width - 48
            spacing: 14
            Text {
                text: sp.tr("ds_title")
                color: sp.ink; font.family: "Inter"; font.pixelSize: 20; font.weight: Font.DemiBold
            }
            Text {
                width: parent.width
                text: sp.count > 1 ? sp.tr("ds_connected").replace("{n}", sp.count) : sp.tr("ds_one")
                color: Qt.alpha(sp.ink, 0.65); font.family: "Inter"; font.pixelSize: 13
                wrapMode: Text.WordWrap
            }
            Row {
                spacing: 12
                Repeater {
                    model: sp.options
                    Rectangle {
                        required property var modelData
                        required property int index
                        readonly property bool on: sp.mode === modelData.id
                        width: (col.width - 36) / 4; height: 150; radius: 16
                        color: sp.sel === index ? Qt.alpha(sp.accent, 0.22) : m.containsMouse ? Qt.alpha(sp.ink, 0.1) : Qt.alpha(sp.ink, 0.05)
                        border.width: on ? 2 : 1
                        border.color: on ? sp.accent : Qt.alpha(sp.ink, 0.12)
                        opacity: sp.count > 1 || modelData.id === "extend" ? 1 : 0.45
                        // a little drawing of the two screens
                        Item {
                            x: (parent.width - 96) / 2; y: 16; width: 96; height: 50
                            readonly property string k: parent.modelData.id
                            Rectangle {          // the main screen (laptop)
                                x: parent.k === "mirror" ? 8 : 0; y: 8; width: 44; height: 30; radius: 4
                                color: parent.k === "external" ? "transparent" : Qt.alpha(sp.accent, 0.85)
                                border.color: parent.k === "external" ? Qt.alpha(sp.ink, 0.35) : sp.accent; border.width: 1.5
                                Text { anchors.centerIn: parent; text: "1"; color: parent.parent.k === "external" ? Qt.alpha(sp.ink, 0.4) : "#1a1430"; font.bold: true; font.pixelSize: 13 }
                            }
                            Rectangle {          // the second screen
                                x: parent.k === "mirror" ? 44 : 50; y: parent.k === "mirror" ? 12 : 4; width: 46; height: 34; radius: 4
                                color: parent.k === "internal" ? "transparent" : Qt.alpha(sp.accent, parent.k === "mirror" ? 0.6 : 0.85)
                                border.color: parent.k === "internal" ? Qt.alpha(sp.ink, 0.35) : sp.accent; border.width: 1.5
                                Text { anchors.centerIn: parent; text: parent.parent.k === "mirror" ? "1" : "2"
                                       color: parent.parent.k === "internal" ? Qt.alpha(sp.ink, 0.4) : "#1a1430"; font.bold: true; font.pixelSize: 13 }
                            }
                        }
                        Text {
                            x: 12; y: 78; width: parent.width - 24
                            text: sp.tr(modelData.key)
                            color: sp.ink; font.family: "Inter"; font.pixelSize: 14; font.weight: Font.DemiBold
                            horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
                        }
                        Text {
                            x: 10; y: 100; width: parent.width - 20
                            text: sp.tr(modelData.sub)
                            color: Qt.alpha(sp.ink, 0.6); font.family: "Inter"; font.pixelSize: 11
                            horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; maximumLineCount: 3; elide: Text.ElideRight
                        }
                        MouseArea {
                            id: m; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onEntered: sp.sel = index
                            onClicked: sp.choose(index)
                        }
                    }
                }
            }
            Text {
                text: sp.tr("ds_keys")
                color: Qt.alpha(sp.ink, 0.5); font.family: "Inter"; font.pixelSize: 12
            }
        }
    }
}
