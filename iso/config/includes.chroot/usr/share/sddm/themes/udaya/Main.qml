// Udaya OS login screen (SDDM). Plain QtQuick only, so it loads in SDDM's Qt 6
// greeter (and a Qt 5 one). Same look as the Udaya lock screen.
import QtQuick 2.15

Rectangle {
    id: root
    width: 1920; height: 1080
    color: "#0b0a24"

    property int userIndex: userModel.lastIndex >= 0 ? userModel.lastIndex : 0
    property int sessionIndex: {
        for (var i = 0; i < sessionModel.rowCount(); i++)
            if (String(sessionModel.data(sessionModel.index(i, 0), Qt.UserRole + 4)).indexOf("udaya") >= 0) return i
        return sessionModel.lastIndex >= 0 ? sessionModel.lastIndex : 0
    }
    property string message: ""
    property date now: new Date()
    Timer { interval: 1000; running: true; repeat: true; onTriggered: root.now = new Date() }

    function userField(role) {
        var v = userModel.data(userModel.index(root.userIndex, 0), role)
        return v === undefined || v === null ? "" : String(v)
    }
    // UserModel roles: Name = UserRole+1, RealName = +2
    readonly property string login: userField(Qt.UserRole + 1)
    readonly property string realName: userField(Qt.UserRole + 2) || login

    Connections {
        target: sddm
        function onLoginFailed() { root.message = config.wrong || "That's not it. Try again."; password.text = ""; shake.restart() }
        function onLoginSucceeded() { root.message = "" }
    }

    Image {
        anchors.fill: parent
        source: config.background ? "file://" + config.background : ""
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
    }
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0; color: "#990b0a24" }
            GradientStop { position: 0.6; color: "#552e2158" }
            GradientStop { position: 1.0; color: "#cc0b0a24" }
        }
    }

    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height * 0.18
        spacing: 6
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatTime(root.now, "h:mm")
            color: "#fff5eb"; font.pixelSize: 112; font.weight: Font.Light; font.family: "Inter"
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: (config.locale ? Qt.locale(config.locale) : Qt.locale()).toString(root.now, "dddd, d MMMM")
            color: "#ffd9b8"; font.pixelSize: 22; font.family: "Inter"
        }
    }

    Item {
        id: form
        width: 380; height: 240
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height * 0.5

        Column {
            id: col
            width: parent.width
            spacing: 16

            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 84; height: 84; radius: 42
                gradient: Gradient {
                    GradientStop { position: 0.0; color: "#ffb347" }
                    GradientStop { position: 1.0; color: "#ff6b4a" }
                }
                Text {
                    anchors.centerIn: parent
                    text: root.realName.length ? root.realName.charAt(0).toUpperCase() : "U"
                    color: "#2a1640"; font.pixelSize: 38; font.weight: Font.DemiBold; font.family: "Inter"
                }
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.realName
                color: "#fff5eb"; font.pixelSize: 24; font.weight: Font.Medium; font.family: "Inter"
                MouseArea {      // more than one account: click the name to switch
                    anchors.fill: parent
                    enabled: userModel.count > 1
                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: { root.userIndex = (root.userIndex + 1) % userModel.count; password.text = ""; password.forceActiveFocus() }
                }
            }
            Rectangle {
                id: box
                width: parent.width; height: 52; radius: 26
                color: "#33ffffff"
                border.color: password.activeFocus ? "#ff8a4c" : "#55ffffff"; border.width: 1.5
                TextInput {
                    id: password
                    anchors.fill: parent
                    anchors.leftMargin: 24; anchors.rightMargin: 60
                    verticalAlignment: TextInput.AlignVCenter
                    echoMode: TextInput.Password
                    passwordCharacter: "•"
                    color: "#fff5eb"; font.pixelSize: 18; font.family: "Inter"
                    focus: true
                    clip: true
                    onAccepted: root.doLogin()
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: !password.text.length
                        text: config.password || "Password"
                        color: "#aaffffff"; font.pixelSize: 18; font.family: "Inter"
                    }
                }
                Rectangle {
                    width: 40; height: 40; radius: 20
                    anchors.right: parent.right; anchors.rightMargin: 6
                    anchors.verticalCenter: parent.verticalCenter
                    color: goMouse.containsMouse ? "#ffb347" : "#ff8a4c"
                    Text { anchors.centerIn: parent; text: "→"; color: "#2a1640"; font.pixelSize: 22; font.bold: true }
                    MouseArea { id: goMouse; anchors.fill: parent; hoverEnabled: true; onClicked: root.doLogin() }
                }
                SequentialAnimation {
                    id: shake
                    NumberAnimation { target: box; property: "x"; to: -14; duration: 50 }
                    NumberAnimation { target: box; property: "x"; to: 12; duration: 60 }
                    NumberAnimation { target: box; property: "x"; to: -8; duration: 60 }
                    NumberAnimation { target: box; property: "x"; to: 0; duration: 60 }
                }
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.message || (keyboard && keyboard.capsLock ? "Caps Lock is on" : " ")
                color: "#ffb3a0"; font.pixelSize: 15; font.family: "Inter"
            }
        }
    }

    function doLogin() { root.message = ""; sddm.login(root.login, password.text, root.sessionIndex) }

    Row {
        anchors.right: parent.right; anchors.bottom: parent.bottom; anchors.margins: 28
        spacing: 22
        Repeater {
            model: [ { label: config.restart || "Restart", ok: sddm.canReboot, act: "reboot" }, { label: config.shutdown || "Shut down", ok: sddm.canPowerOff, act: "off" } ]
            Text {
                visible: modelData.ok
                text: modelData.label
                color: pm.containsMouse ? "#fff5eb" : "#bbffffff"; font.pixelSize: 16; font.family: "Inter"
                MouseArea { id: pm; anchors.fill: parent; hoverEnabled: true
                            onClicked: modelData.act === "reboot" ? sddm.reboot() : sddm.powerOff() }
            }
        }
    }
    Text {
        anchors.left: parent.left; anchors.bottom: parent.bottom; anchors.margins: 28
        text: "Udaya OS"
        color: "#99ffffff"; font.pixelSize: 16; font.family: "Inter"; font.weight: Font.Medium
    }
    Component.onCompleted: password.forceActiveFocus()
}
