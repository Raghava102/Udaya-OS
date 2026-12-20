// Desktop widget: a sticky note and a to-do list, side by side as two tabs.
// Saved as you type: ~/.config/udaya/notes.txt and ~/.config/udaya/todo.json.
import QtQuick
import Quickshell.Io
import "icons.js" as Ic

WidgetCard {
    id: w
    property var tr: function (k) { return k }
    property string dir: ""
    property string tab: "todo"
    property var items: []                   // [{ t: "text", done: false }]
    title: w.small ? "" : w.tab === "todo" ? w.tr("wg_todo") : w.tr("wg_notes")
    icon: w.tab === "todo" ? Ic.I.checklist : Ic.I.note
    note: w.tab === "todo" && w.items.length ? w.tr("td_left").replace("{n}", w.items.filter(x => !x.done).length) : ""
    readonly property int rowH: w.large ? 36 : 30

    FileView {
        id: notesFile
        path: w.dir + "/notes.txt"; printErrors: false; blockLoading: true
        onLoaded: if (!noteEdit.activeFocus) noteEdit.text = text()
    }
    FileView {
        id: todoFile
        path: w.dir + "/todo.json"; printErrors: false; blockLoading: true
        onLoaded: { try { w.items = JSON.parse(text()) } catch (e) { w.items = [] } }
    }
    function saveTodo(list) { w.items = list; todoFile.setText(JSON.stringify(list)) }
    Timer { id: saveNote; interval: 700; onTriggered: notesFile.setText(noteEdit.text) }

    // tabs, top right
    Row {
        parent: w; anchors.right: parent.right; anchors.rightMargin: w.small ? 10 : 14; y: w.small ? 8 : 12; spacing: 2
        Repeater {
            model: [{ id: "todo", i: Ic.I.checklist }, { id: "notes", i: Ic.I.note }]
            Rectangle {
                required property var modelData
                width: w.small ? 26 : 32; height: w.small ? 26 : 30; radius: 9
                color: w.tab === modelData.id ? w.ink_(0.16) : tM.containsMouse ? w.ink_(0.08) : "transparent"
                LineIcon { anchors.centerIn: parent; width: w.small ? 13 : 16; height: width; d: modelData.i; color: w.ink }
                MouseArea { id: tM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: w.tab = modelData.id }
            }
        }
    }

    // ---- the note ----
    Rectangle {
        visible: w.tab === "notes"
        width: w.content.width; height: w.content.height
        radius: w.small ? 12 : 14; color: Qt.rgba(1, 0.86, 0.35, w.light ? 0.35 : 0.14)
        border.color: Qt.rgba(1, 0.86, 0.35, 0.35)
        Flickable {
            id: fl
            anchors.fill: parent; anchors.margins: w.small ? 8 : 12
            contentHeight: noteEdit.paintedHeight; clip: true
            boundsBehavior: Flickable.StopAtBounds
            TextEdit {
                id: noteEdit
                width: fl.width
                wrapMode: TextEdit.Wrap
                color: w.ink; font.family: "Inter"; font.pixelSize: w.small ? 13 : 14
                selectionColor: w.accent; selectedTextColor: w.onAccent
                onTextChanged: if (activeFocus) saveNote.restart()
                onCursorRectangleChanged: if (cursorRectangle.y + cursorRectangle.height > fl.contentY + fl.height) fl.contentY = cursorRectangle.y + cursorRectangle.height - fl.height
                Text { visible: !noteEdit.text && !noteEdit.activeFocus; text: w.tr("nt_hint"); color: w.ink_(0.45); font: noteEdit.font }
            }
        }
    }

    // ---- the to-do list ----
    Item {
        visible: w.tab === "todo"
        width: w.content.width; height: w.content.height
        Rectangle {
            id: addBox
            width: parent.width; height: w.large ? 40 : 32; radius: height / 2
            color: w.ink_(0.08); border.color: newItem.activeFocus ? w.accent : w.ink_(0.12)
            LineIcon { x: 12; anchors.verticalCenter: parent.verticalCenter; width: 16; height: 16; d: Ic.I.plus; color: w.ink_(0.6) }
            TextInput {
                id: newItem
                x: 34; width: parent.width - 46; anchors.verticalCenter: parent.verticalCenter
                color: w.ink; font.family: "Inter"; font.pixelSize: w.small ? 12 : 14; clip: true
                selectionColor: w.accent; selectedTextColor: w.onAccent
                Text { visible: !newItem.text; text: w.tr("td_add"); color: w.ink_(0.45); font: newItem.font }
                onAccepted: {
                    const t = text.trim()
                    if (t) w.saveTodo(w.items.concat([{ t: t, done: false }]))
                    text = ""
                }
                Keys.onEscapePressed: { text = ""; focus = false }
            }
            MouseArea { anchors.fill: parent; cursorShape: Qt.IBeamCursor; onClicked: newItem.forceActiveFocus() }
        }
        ListView {
            y: addBox.height + 6; width: parent.width; height: parent.height - y
            clip: true; spacing: 2
            boundsBehavior: Flickable.StopAtBounds
            model: w.items
            delegate: Item {
                id: row
                required property var modelData
                required property int index
                width: ListView.view.width; height: w.rowH
                Rectangle {
                    id: box
                    x: 4; anchors.verticalCenter: parent.verticalCenter
                    width: w.small ? 17 : 20; height: width; radius: width / 2
                    color: row.modelData.done ? w.accent : "transparent"
                    border.color: row.modelData.done ? w.accent : w.ink_(0.4); border.width: 1.5
                    Text { anchors.centerIn: parent; visible: row.modelData.done; text: "✓"; color: w.onAccent; font.pixelSize: 12; font.weight: Font.Bold }
                    MouseArea {
                        anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            const l = w.items.slice()
                            l[row.index] = { t: row.modelData.t, done: !row.modelData.done }
                            w.saveTodo(l)
                        }
                    }
                }
                Text {
                    x: w.small ? 28 : 36; anchors.verticalCenter: parent.verticalCenter; width: parent.width - x - 30; elide: Text.ElideRight
                    text: row.modelData.t; font.strikeout: row.modelData.done
                    color: row.modelData.done ? w.ink_(0.45) : w.ink; font.family: "Inter"; font.pixelSize: w.small ? 12 : 14
                }
                Rectangle {
                    anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                    width: 26; height: 26; radius: 13
                    visible: rowM.hovered
                    color: xM.containsMouse ? w.ink_(0.14) : "transparent"
                    LineIcon { anchors.centerIn: parent; width: 13; height: 13; d: Ic.I.x; color: w.ink_(0.7) }
                    MouseArea { id: xM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: w.saveTodo(w.items.filter((_, i) => i !== row.index)) }
                }
                HoverHandler { id: rowM }
            }
        }
        Text {
            visible: w.items.length === 0
            y: addBox.height + 14; width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
            text: w.tr("td_empty"); color: w.ink_(0.5); font.family: "Inter"; font.pixelSize: w.small ? 11 : 13
        }
    }
}
