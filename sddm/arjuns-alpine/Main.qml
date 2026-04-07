import QtQuick 2.15
import Sddm 1.0

Rectangle {
    id: root
    width: 1920
    height: 1080
    color: "#0b0e14"

    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0; color: "#0b0e14" }
            GradientStop { position: 1.0; color: "#11162a" }
        }
    }

    Text {
        id: title
        text: "Arjun's Alpine"
        color: "#e6e6f0"
        font.pixelSize: 32
        anchors.top: parent.top
        anchors.topMargin: 60
        anchors.horizontalCenter: parent.horizontalCenter
    }

    Text {
        id: clock
        text: Qt.formatDateTime(new Date(), "dddd, MMM d  hh:mm AP")
        color: "#9aa0b4"
        font.pixelSize: 14
        anchors.top: title.bottom
        anchors.topMargin: 8
        anchors.horizontalCenter: parent.horizontalCenter
    }

    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: clock.text = Qt.formatDateTime(new Date(), "dddd, MMM d  hh:mm AP")
    }

    Rectangle {
        id: panel
        width: 420
        height: 360
        radius: 16
        color: "#141826"
        border.width: 2
        border.color: "#ff2a6d"
        opacity: 0.9
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
    }

    Text {
        text: "Welcome back"
        color: "#e6e6f0"
        font.pixelSize: 16
        anchors.top: panel.top
        anchors.topMargin: 20
        anchors.horizontalCenter: panel.horizontalCenter
    }

    ListView {
        id: userList
        width: panel.width - 40
        height: 120
        anchors.top: panel.top
        anchors.topMargin: 60
        anchors.horizontalCenter: panel.horizontalCenter
        model: userModel
        clip: true
        delegate: Rectangle {
            width: userList.width
            height: 32
            radius: 8
            color: index === userList.currentIndex ? "#1a2033" : "transparent"
            border.width: index === userList.currentIndex ? 1 : 0
            border.color: "#ff2a6d"
            Text {
                text: name
                anchors.verticalCenter: parent.verticalCenter
                anchors.left: parent.left
                anchors.leftMargin: 10
                color: "#e6e6f0"
            }
            MouseArea {
                anchors.fill: parent
                onClicked: userList.currentIndex = index
            }
        }
    }

    Rectangle {
        id: passwordBox
        width: panel.width - 40
        height: 40
        radius: 10
        color: "#101522"
        border.width: 1
        border.color: "#2de2e6"
        anchors.top: userList.bottom
        anchors.topMargin: 14
        anchors.horizontalCenter: panel.horizontalCenter
    }

    TextInput {
        id: passwordInput
        anchors.fill: passwordBox
        anchors.margins: 10
        color: "#e6e6f0"
        echoMode: TextInput.Password
        focus: true
        onAccepted: login()
    }

    Rectangle {
        id: loginButton
        width: panel.width - 40
        height: 38
        radius: 10
        color: "#ff2a6d"
        anchors.top: passwordBox.bottom
        anchors.topMargin: 16
        anchors.horizontalCenter: panel.horizontalCenter
        Text {
            text: "Login"
            color: "#0b0e14"
            anchors.centerIn: parent
            font.pixelSize: 14
        }
        MouseArea {
            anchors.fill: parent
            onClicked: login()
        }
    }

    Text {
        id: hint
        text: ""
        color: "#ff6b6b"
        font.pixelSize: 12
        anchors.top: loginButton.bottom
        anchors.topMargin: 8
        anchors.horizontalCenter: panel.horizontalCenter
    }

    function findHyprlandSession() {
        for (var i = 0; i < sessionModel.count; i++) {
            var name = sessionModel.get(i).name.toLowerCase()
            if (name.indexOf("hyprland") !== -1) {
                return sessionModel.get(i).id
            }
        }
        return sessionModel.count > 0 ? sessionModel.get(0).id : ""
    }

    function login() {
        if (userModel.count === 0) {
            hint.text = "No users found"
            return
        }
        var user = userModel.get(userList.currentIndex).name
        var session = findHyprlandSession()
        sddm.login(user, passwordInput.text, session)
    }
}
