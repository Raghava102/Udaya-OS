// The Notification Centre (click the clock in the top bar), like a Mac's: everything
// that arrived lately, newest first, including what Do Not Disturb kept quiet.
// "Clear" empties it. Click one to open it, ✕ to remove it.
import QtQuick

Item {
    id: nc
    property var notes: []            // [{ key, app, summary, body, iconUrl, urgent, time }]
    property var theme: null
    property bool lite: false
    property bool silent: false
    property var tr: function (k) { return k }
    signal activated(int key)
    signal removed(int key)
    signal cleared()
    signal closed()
    readonly property bool light: theme ? theme.dark === false : false
    readonly property color ink: light ? "#1d1d1f" : "#f5f5f7"
    function ink_(a) { return Qt.rgba(ink.r, ink.g, ink.b, a) }

    property bool shown: false
    function open() { shown = true; keys.forceActiveFocus() }
    function close() { shown = false; closeLater.restart() }
    Timer { id: closeLater; interval: nc.lite ? 0 : 260; onTriggered: nc.closed() }

    MouseArea { anchors.fill: parent; onClicked: nc.close() }
    Item { id: keys; focus: true; Keys.onEscapePressed: nc.close() }

    Item {
        id: panel
        width: 384
        anchors.top: parent.top; anchors.topMargin: 40
        anchors.bottom: parent.bottom; anchors.bottomMargin: 12
        x: nc.shown ? nc.width - width - 4 : nc.width + 10
        Behavior on x { enabled: !nc.lite; NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }
        MouseArea { anchors.fill: parent }      // clicks here don't close it

        Item {
            id: head
            x: 12; width: parent.width - 24; height: 40
            Text { anchors.verticalCenter: parent.verticalCenter; text: nc.tr("nc_title"); color: "white"
                   font.family: "Inter"; font.pixelSize: 18; font.weight: Font.Bold; style: Text.Raised; styleColor: Qt.rgba(0, 0, 0, 0.3) }
            Rectangle {
                visible: nc.notes.length > 0
                anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                width: clrT.implicitWidth + 24; height: 28; radius: 14
                color: Qt.rgba(1, 1, 1, clrM.containsMouse ? 0.3 : 0.18)
                Text { id: clrT; anchors.centerIn: parent; text: nc.tr("nc_clear"); color: "white"; font.family: "Inter"; font.pixelSize: 12; font.weight: Font.DemiBold }
                MouseArea { id: clrM; anchors.fill: parent; hoverEnabled: true; onClicked: nc.cleared() }
            }
        }
        Text {
            visible: nc.silent
            x: 12; y: head.height; text: "☾  " + nc.tr("nc_dnd"); color: Qt.rgba(1, 1, 1, 0.75)
            font.family: "Inter"; font.pixelSize: 12
        }
        ListView {
            id: list
            x: 12; y: head.height + (nc.silent ? 24 : 6)
            width: parent.width - 12; height: parent.height - y
            spacing: 10
            clip: true
            model: nc.notes
            delegate: NoteCard {
                required property var modelData
                note: modelData; light: nc.light; lite: nc.lite; tr: nc.tr
                onActivated: { nc.activated(modelData.key); nc.close() }
                onDismissed: nc.removed(modelData.key)
            }
        }
        Rectangle {
            visible: nc.notes.length === 0
            x: 12; y: head.height + 6
            width: parent.width - 24; height: 84; radius: 22
            color: nc.light ? Qt.rgba(0.97, 0.97, 0.98, 0.8) : Qt.rgba(0.17, 0.17, 0.2, 0.75)
            border.color: nc.ink_(0.12)
            Text { anchors.centerIn: parent; text: nc.tr("nc_none"); color: nc.ink_(0.6); font.family: "Inter"; font.pixelSize: 14 }
        }
    }
}
