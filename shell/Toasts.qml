// Notification pop-ups, top right, like macOS Tahoe: frosted glass cards with the app's
// icon, its name and "now", the title in bold and the message. A close button shows when
// you point at one. Pure QtQuick: the shell keeps the list.
// items: [{ key, app, summary, body, iconUrl, urgent }]
import QtQuick

Item {
    id: toasts
    property var items: []
    property var theme: null
    property bool lite: false
    property var tr: function (k) { return k }
    signal activated(int key)
    signal dismissed(int key)
    readonly property bool light: theme ? theme.dark === false : false
    readonly property color ink: light ? "#1d1d1f" : "#f5f5f7"
    function ink_(a) { return Qt.rgba(ink.r, ink.g, ink.b, a) }

    Column {
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 14
        spacing: 10

        Repeater {
            model: toasts.items
            NoteCard {
                required property var modelData
                note: modelData; light: toasts.light; lite: toasts.lite; tr: toasts.tr
                onActivated: toasts.activated(modelData.key)
                onDismissed: toasts.dismissed(modelData.key)
                slideIn: true
            }
        }
    }
}
