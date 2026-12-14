// Theme wallpaper: a picture from /usr/share/udaya/wallpapers/<theme>/,
// crossfading when it changes (udaya-theme bg next, or a new theme).
import QtQuick

Item {
    id: wp
    property string source: ""
    property bool lite: false

    property bool _front: true
    onSourceChanged: {
        if (!source) return;
        const target = _front ? b : a;
        target.source = "file://" + source;
    }

    Image {
        id: a
        anchors.fill: parent
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: false
        sourceSize.width: wp.width; sourceSize.height: wp.height
        opacity: wp._front ? 1 : 0
        Behavior on opacity { enabled: !wp.lite; NumberAnimation { duration: 900; easing.type: Easing.InOutQuad } }
        onStatusChanged: if (status === Image.Ready && !wp._front && source != "") wp._front = true
    }
    Image {
        id: b
        anchors.fill: parent
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: false
        sourceSize.width: wp.width; sourceSize.height: wp.height
        opacity: wp._front ? 0 : 1
        Behavior on opacity { enabled: !wp.lite; NumberAnimation { duration: 900; easing.type: Easing.InOutQuad } }
        onStatusChanged: if (status === Image.Ready && wp._front && source != "") wp._front = false
    }
}
