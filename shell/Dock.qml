// Udaya dock: a floating pill at the bottom. Plain QtQuick; the shell
// passes in icon lookup and launching (see shell.qml).
import QtQuick

Item {
    id: dock

    // [{ id: desktop-file id, name, color, icon: theme icon name }]
    property var apps: [
        { id: "org.kde.dolphin", name: "Files", color: "#6b5bd6", icon: "system-file-manager" },
        { id: "firefox-esr", name: "Firefox", color: "#e0573f", icon: "firefox-esr" },
        { id: "org.kde.discover", name: "App Store", color: "#2f9de0", icon: "plasmadiscover" },
        { id: "libreoffice-writer", name: "Writer", color: "#2f7fd0", icon: "libreoffice-writer" },
        { id: "org.kde.konsole", name: "Terminal", color: "#3a3155", icon: "utilities-terminal" },
        { id: "systemsettings", name: "Settings", color: "#7a7090", icon: "preferences-system" }
    ]
    // A field theme's apps (Developer, Student, ...) replace the default set
    property var fieldApps: null
    readonly property var shownApps: fieldApps && fieldApps.length ? fieldApps : apps
    // Theme icon name -> image URL ("" = draw a letter tile)
    property var iconSource: function (name) { return ""; }
    property bool lite: false
    property var theme: null
    readonly property color pillColor: theme ? Qt.alpha(theme.dock.pill, theme.dock.pillAlpha) : Qt.rgba(28 / 255, 23 / 255, 48 / 255, 0.78)
    readonly property color borderColor: theme ? Qt.alpha(theme.dock.border, 0.35) : Qt.rgba(1, 0.86, 0.75, 0.18)
    readonly property color textColor: theme ? theme.dock.text : "#fff5eb"
    readonly property color launcherTile: theme ? theme.dock.launcherTile : "#241c45"
    readonly property color accent: theme ? theme.accent : "#ff8a4c"
    property string clockText: Qt.formatTime(new Date(), "hh:mm")
    property string dateText: Qt.formatDate(new Date(), "dd/MM/yy")

    signal launch(string appId)
    signal launcherRequested()

    implicitWidth: pill.width + 40
    implicitHeight: 130  // room above the pill for name bubbles

    Timer {
        interval: 10000; running: true; repeat: true
        onTriggered: { dock.clockText = Qt.formatTime(new Date(), "hh:mm"); dock.dateText = Qt.formatDate(new Date(), "dd/MM/yy"); }
    }

    Rectangle {
        id: pill
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 14
        height: 70
        width: row.width + 28
        radius: 22
        color: dock.pillColor
        border.color: dock.borderColor
        Behavior on color { ColorAnimation { duration: 600 } }
        Behavior on border.color { ColorAnimation { duration: 600 } }
        border.width: 1

        // slides up into place at login
        transform: Translate { id: rise; y: dock.lite ? 0 : 90 }
        Component.onCompleted: if (!dock.lite) riseAnim.start()
        NumberAnimation { id: riseAnim; target: rise; property: "y"; to: 0; duration: 700; easing.type: Easing.OutBack; easing.overshoot: 0.9 }

        Row {
            id: row
            anchors.centerIn: parent
            spacing: 10

            // Sunrise launcher button: the Udaya sun
            DockTile {
                tileColor: dock.launcherTile
                label: "Udaya"
                lite: dock.lite
                onClicked: dock.launcherRequested()
                Item {
                    anchors.fill: parent
                    Rectangle { // half sun
                        width: 30; height: 15; radius: 0
                        anchors.horizontalCenter: parent.horizontalCenter; y: 13
                        color: "transparent"; clip: true
                        Rectangle { width: 30; height: 30; radius: 15; color: dock.accent }
                    }
                    Repeater {
                        model: [[24, 31, 30], [27, 37, 22], [29, 43, 14]]
                        Rectangle {
                            required property var modelData
                            x: (48 - modelData[2]) / 2; y: modelData[1] - 2
                            width: modelData[2]; height: 3; radius: 1.5
                            color: "#ff6b61"; opacity: 1 - (modelData[1] - 31) / 18
                        }
                    }
                }
            }

            Repeater {
                model: dock.shownApps
                DockTile {
                    required property var modelData
                    tileColor: modelData.color
                    label: modelData.name
                    iconUrl: dock.iconSource(modelData.icon)
                    lite: dock.lite
                    onClicked: dock.launch(modelData.id)
                }
            }

            Rectangle { width: 1; height: 34; anchors.verticalCenter: parent.verticalCenter; color: Qt.rgba(1, 1, 1, 0.16) }

            Column {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 1
                Text { text: dock.clockText; color: dock.textColor; font.pixelSize: 15; font.weight: Font.DemiBold; font.family: "Inter" }
                Text { text: dock.dateText; color: dock.textColor; opacity: 0.65; font.pixelSize: 11; font.family: "Inter" }
            }
        }
    }

    component DockTile: Item {
        id: tile
        property color tileColor: "#3a3155"
        property string label: ""
        property url iconUrl: ""
        property bool lite: false
        default property alias content: holder.data
        signal clicked()

        width: 48; height: 48
        anchors.verticalCenter: parent ? parent.verticalCenter : undefined

        Rectangle {
            id: face
            width: 48; height: 48; radius: 14
            color: tile.tileColor
            y: mouse.containsMouse ? -8 : 0
            scale: mouse.pressed ? 0.92 : (mouse.containsMouse ? 1.12 : 1)
            Behavior on y { enabled: !tile.lite; NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
            Behavior on scale { enabled: !tile.lite; NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

            Image {
                id: img
                anchors.centerIn: parent
                width: 32; height: 32
                sourceSize: Qt.size(64, 64)
                source: tile.iconUrl
                visible: status === Image.Ready
                smooth: true
            }
            Text {
                anchors.centerIn: parent
                visible: !img.visible && holder.children.length === 0
                text: tile.label.charAt(0)
                color: "white"; font.pixelSize: 20; font.weight: Font.Bold; font.family: "Inter"
            }
            Item { id: holder; anchors.fill: parent }
        }

        // name bubble on hover
        Rectangle {
            visible: mouse.containsMouse
            anchors.horizontalCenter: face.horizontalCenter
            anchors.bottom: face.top; anchors.bottomMargin: 10
            width: tip.implicitWidth + 16; height: 26; radius: 8
            color: Qt.rgba(20 / 255, 14 / 255, 40 / 255, 0.92)
            Text { id: tip; anchors.centerIn: parent; text: tile.label; color: "#fff5eb"; font.pixelSize: 12; font.family: "Inter" }
        }

        MouseArea {
            id: mouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: tile.clicked()
        }
    }
}
