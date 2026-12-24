// A right-click menu, like Windows and macOS: openAt(x, y, items).
// items: [{ label, icon (icons.js path, optional), run: function, danger: bool, sep: bool }]
// Lives inside a full-size window; a click anywhere else or Esc closes it.
import QtQuick
import "icons.js" as Ic

Item {
    id: cm
    anchors.fill: parent
    visible: open
    z: 1000
    property bool open: false
    property var items: []
    property var theme: null
    property real mx: 0
    property real my: 0
    // room kept free at the bottom (the dock sits there, above this menu's layer)
    property real bottomRoom: 0
    // as wide as the longest line (so nothing is cut), within limits
    readonly property real widest: {
        let w = 0
        for (const it of items) if (it.label) w = Math.max(w, measure.advanceWidth(it.label))
        return w
    }
    FontMetrics { id: measure; font.pixelSize: 14; font.family: "Inter" }
    signal closed()

    readonly property color bg: theme ? Qt.alpha(theme.dock.pill, 0.97) : "#211b38"
    readonly property color fg: theme ? theme.dock.text : "#f6f1ff"
    readonly property color accent: theme ? theme.accent : "#ff8a4c"

    function openAt(x, y, list) {
        items = list
        mx = x; my = y
        open = true
        box.forceActiveFocus()
    }
    function close() { if (open) { open = false; closed() } }

    MouseArea {      // outside the menu: close
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        onPressed: cm.close()
        onWheel: cm.close()
    }

    Rectangle {
        id: box
        focus: cm.open
        width: Math.min(320, Math.max(220, widest + 56))
        height: col.implicitHeight + 12
        x: Math.max(8, Math.min(cm.mx, cm.width - width - 8))
        y: cm.my + height + 8 > cm.height - cm.bottomRoom ? Math.max(8, Math.min(cm.my, cm.height - cm.bottomRoom - 8) - height) : cm.my
        radius: 12
        color: cm.bg
        border.color: Qt.rgba(1, 1, 1, 0.14)
        border.width: 1
        Keys.onEscapePressed: cm.close()
        scale: cm.open ? 1 : 0.96
        opacity: cm.open ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 90 } }
        Behavior on scale { NumberAnimation { duration: 90 } }
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }   // clicks on the padding stay inside

        Column {
            id: col
            x: 6; y: 6
            width: parent.width - 12
            Repeater {
                model: cm.items
                Item {
                    required property var modelData
                    width: col.width
                    height: modelData.sep ? 9 : 36
                    Rectangle {
                        visible: !!modelData.sep
                        anchors.centerIn: parent
                        width: parent.width - 12; height: 1
                        color: Qt.rgba(1, 1, 1, 0.12)
                    }
                    Rectangle {
                        visible: !modelData.sep
                        anchors.fill: parent
                        radius: 8
                        color: hov.containsMouse ? Qt.alpha(modelData.danger ? "#e5484d" : cm.accent, 0.22) : "transparent"
                        LineIcon {
                            id: ic
                            visible: !!modelData.icon
                            x: 10; anchors.verticalCenter: parent.verticalCenter
                            width: 16; height: 16
                            d: modelData.icon || ""
                            color: modelData.danger ? "#ff8a8d" : cm.fg
                        }
                        Text {
                            x: 36; anchors.verticalCenter: parent.verticalCenter
                            width: parent.width - 44
                            elide: Text.ElideRight
                            text: modelData.label || ""
                            color: modelData.danger ? "#ff8a8d" : cm.fg
                            font.pixelSize: 14
                            font.family: "Inter"
                        }
                        MouseArea {
                            id: hov
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: { const f = modelData.run; cm.close(); if (f) f() }
                        }
                    }
                }
            }
        }
    }
}
