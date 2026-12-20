// Desktop widget: a photo frame. Shows the pictures in your Pictures folder one after
// another (a new one every 15 seconds, gently faded). Click it to open the photo.
import QtQuick
import QtQuick.Effects
import Qt.labs.folderlistmodel
import Quickshell
import "icons.js" as Ic

WidgetCard {
    id: w
    property var tr: function (k) { return k }
    property string folder: ""               // ~/Pictures
    property int shown: 0
    property bool flip: false
    title: w.tr("wg_photos")
    icon: Ic.I.picture
    note: pics.count > 0 ? (w.shown + 1) + " / " + pics.count : ""
    header: !w.small

    FolderListModel {
        id: pics
        folder: w.folder ? "file://" + w.folder : ""
        nameFilters: ["*.jpg", "*.jpeg", "*.png", "*.webp", "*.JPG", "*.JPEG", "*.PNG"]
        showDirs: false
        sortField: FolderListModel.Time
        onCountChanged: if (count > 0 && a.source == "") a.source = get(0, "fileUrl")
    }
    function nextPic() {
        if (pics.count < 2) return
        w.shown = (w.shown + 1 + Math.floor(Math.random() * Math.min(3, pics.count - 1))) % pics.count
        const url = pics.get(w.shown, "fileUrl")
        if (w.flip) a.source = url; else b.source = url
        w.flip = !w.flip
    }
    Timer { interval: 15000; repeat: true; running: w.visible && pics.count > 1; onTriggered: w.nextPic() }

    Item {
        id: frame
        width: w.content.width; height: w.content.height
        Rectangle { anchors.fill: parent; radius: 16; color: w.ink_(0.07) }
        Item {
            id: pair
            anchors.fill: parent; visible: pics.count > 0
            // rounded corners: the pair is drawn through a mask
            layer.enabled: true
            layer.effect: MultiEffect { maskEnabled: true; maskSource: mask }
            Image { id: a; anchors.fill: parent; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize: Qt.size(680, 440)
                    opacity: w.flip ? 0 : 1; Behavior on opacity { NumberAnimation { duration: 900 } } }
            Image { id: b; anchors.fill: parent; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize: Qt.size(680, 440)
                    opacity: w.flip ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 900 } } }
        }
        Item { id: mask; anchors.fill: parent; visible: false; layer.enabled: true
               Rectangle { anchors.fill: parent; radius: 16 } }
        Column {
            visible: pics.count === 0
            anchors.centerIn: parent; spacing: 10; width: parent.width - 40
            LineIcon { anchors.horizontalCenter: parent.horizontalCenter; width: 40; height: 40; d: Ic.I.picture; color: w.ink_(0.5) }
            Text { width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
                   text: w.tr("ph_empty"); color: w.ink_(0.6); font.family: "Inter"; font.pixelSize: 13 }
        }
        MouseArea {
            anchors.fill: parent; enabled: pics.count > 0; cursorShape: Qt.PointingHandCursor
            acceptedButtons: Qt.LeftButton
            onClicked: Quickshell.execDetached(["xdg-open", String(pics.get(w.shown, "filePath"))])
        }
    }
}
