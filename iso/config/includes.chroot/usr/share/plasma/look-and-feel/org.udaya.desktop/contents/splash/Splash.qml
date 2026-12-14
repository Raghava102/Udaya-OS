// Udaya OS login splash: the sun rises while Plasma starts.
import QtQuick

Rectangle {
    id: root
    color: "#1a1430"

    property int stage

    onStageChanged: {
        if (stage == 2) {
            intro.opacity = 1;
            sun.anchors.verticalCenterOffset = 0;
        }
    }

    Image {
        anchors.fill: parent
        source: "images/background.png"
        fillMode: Image.PreserveAspectCrop
        smooth: true
    }

    Item {
        id: intro
        anchors.centerIn: parent
        width: 360
        height: 280
        opacity: 0
        Behavior on opacity { NumberAnimation { duration: 600; easing.type: Easing.InOutQuad } }

        Image {
            id: sun
            source: "images/logo.png"
            width: 128
            height: 128
            smooth: true
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.verticalCenter: parent.top
            anchors.verticalCenterOffset: 90
            Behavior on anchors.verticalCenterOffset { NumberAnimation { duration: 900; easing.type: Easing.OutCubic } }
        }

        Text {
            id: title
            text: "Udaya OS"
            color: "#fff5eb"
            font.family: "Inter"
            font.pixelSize: 30
            font.weight: Font.DemiBold
            anchors.top: sun.bottom
            anchors.topMargin: 22
            anchors.horizontalCenter: parent.horizontalCenter
        }

        Rectangle {
            anchors.top: title.bottom
            anchors.topMargin: 28
            anchors.horizontalCenter: parent.horizontalCenter
            width: 160
            height: 4
            radius: 2
            color: "#33ffffff"

            Rectangle {
                width: parent.width * Math.min(1, root.stage / 6)
                height: parent.height
                radius: 2
                color: "#ffb347"
                Behavior on width { NumberAnimation { duration: 400; easing.type: Easing.OutQuad } }
            }
        }
    }
}
