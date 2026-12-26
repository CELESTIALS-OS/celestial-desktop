
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Item {
    id: lockScreen

    anchors.fill: parent

    signal unlockRequested()

    property bool passwordVisible: false
    property var currentTime: new Date()

    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: lockScreen.currentTime = new Date()
    }

    Image {
        anchors.fill: parent
        source: "qrc:/qt/qml/Celestial/qml/celestial-wallpaper.svg"
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
    }

    Rectangle {
        anchors.fill: parent
        color: "#B50A0916"
    }

    Rectangle {
        width: parent.width * 0.46
        height: parent.height * 0.52
        radius: width
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: -60
        color: "#2C6F3C95"
        opacity: 0.38
    }

    Rectangle {
        width: 260
        height: 260
        radius: 130
        anchors.right: parent.right
        anchors.rightMargin: -90
        anchors.top: parent.top
        anchors.topMargin: -100
        color: "#275E4A86"
        opacity: 0.26
    }

    Rectangle {
        width: 220
        height: 220
        radius: 110
        anchors.left: parent.left
        anchors.leftMargin: -110
        anchors.bottom: parent.bottom
        anchors.bottomMargin: -60
        color: "#3A806DA0"
        opacity: 0.18
    }

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.topMargin: 48
        spacing: 2

        Text {
            Layout.alignment: Qt.AlignHCenter
            text: Qt.formatTime(lockScreen.currentTime, "hh:mm")
            color: "#F8F5FF"
            font.pixelSize: 78
            font.weight: Font.Light
            font.letterSpacing: -2
        }

        Text {
            Layout.alignment: Qt.AlignHCenter
            text: Qt.formatDate(lockScreen.currentTime,
                                "dddd, MMMM d")
            color: "#D9CFF0"
            font.pixelSize: 17
            font.letterSpacing: 1
        }
    }

    Rectangle {
        id: glassPanel

        width: 390
        height: 390
        radius: 28
        anchors.centerIn: parent
        anchors.verticalCenterOffset: 48
        color: "#D51D1830"
        border.width: 1
        border.color: "#8EC8A9FF"
        clip: true

        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            height: 105
            radius: 28
            color: "#1CFFFFFF"
        }

        Rectangle {
            id: reflection
            width: 82
            height: 520
            y: -110
            x: -170
            rotation: 18

            gradient: Gradient {
                GradientStop { position: 0.0; color: "#00FFFFFF" }
                GradientStop { position: 0.5; color: "#24FFFFFF" }
                GradientStop { position: 1.0; color: "#00FFFFFF" }
            }

            NumberAnimation on x {
                from: -180
                to: 480
                duration: 5200
                loops: Animation.Infinite
            }
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 30
            spacing: 14

            RowLayout {
                Layout.fillWidth: true

                Rectangle {
                    width: 42
                    height: 42
                    radius: 14
                    color: "#5A3D75A8"
                    border.width: 1
                    border.color: "#85C6B2FF"

                    Text {
                        anchors.centerIn: parent
                        text: "✦"
                        color: "#E6D8FF"
                        font.pixelSize: 20
                    }
                }

                Text {
                    text: "CELESTIAL"
                    color: "#EEE7FF"
                    font.pixelSize: 12
                    font.bold: true
                    font.letterSpacing: 2.4
                    leftPadding: 8
                }

                Item { Layout.fillWidth: true }
            }

            Text {
                text: "Welcome back"
                color: "#F8F5FF"
                font.pixelSize: 25
                font.bold: true
            }

            Text {
                text: "Enter your Linux password to unlock"
                color: "#C9C1DD"
                font.pixelSize: 13
            }

            Item { height: 4 }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 52
                radius: 16
                color: "#3A302E54"
                border.width: 1
                border.color: passwordField.activeFocus
                              ? "#A1C6B2FF"
                              : "#685F73A8"

                Behavior on border.color { ColorAnimation { duration: 160 } }

                TextField {
                    id: passwordField

                    anchors.fill: parent
                    anchors.leftMargin: 14
                    anchors.rightMargin: 48
                    placeholderText: "Password"
                    echoMode: lockScreen.passwordVisible
                              ? TextInput.Normal
                              : TextInput.Password
                    color: "#F8F5FF"
                    placeholderTextColor: "#AAA3BC"
                    font.pixelSize: 14
                    verticalAlignment: TextInput.AlignVCenter
                    background: Item {}

                    Keys.onReturnPressed: lockScreen.unlockRequested()
                    Keys.onEnterPressed: lockScreen.unlockRequested()
                }

                Button {
                    width: 36
                    height: 36
                    anchors.right: parent.right
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    onClicked: lockScreen.passwordVisible = !lockScreen.passwordVisible

                    background: Rectangle {
                        radius: 11
                        color: parent.down ? "#604681" : "#403057"
                        border.width: 1
                        border.color: "#74624E96"
                    }

                    contentItem: Text {
                        text: lockScreen.passwordVisible ? "◉" : "●"
                        color: "#D9C7FF"
                        font.pixelSize: 12
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }
                }
            }

            Button {
                Layout.fillWidth: true
                Layout.preferredHeight: 52
                text: "Unlock"

                background: Rectangle {
                    radius: 16
                    color: parent.down ? "#7657A8" : "#594184"
                    border.width: 1
                    border.color: "#A1C6B2FF"

                    Behavior on color { ColorAnimation { duration: 150 } }
                }

                contentItem: Text {
                    text: parent.text
                    color: "#F8F5FF"
                    font.bold: true
                    font.pixelSize: 14
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }

                onClicked: lockScreen.unlockRequested()
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: "Visual preview · authentication required"
                color: "#8F899F"
                font.pixelSize: 10
            }
        }

        opacity: 0
        scale: 0.94

        Component.onCompleted: entranceAnimation.start()

        ParallelAnimation {
            id: entranceAnimation

            NumberAnimation {
                target: glassPanel
                property: "opacity"
                from: 0
                to: 1
                duration: 900
                easing.type: Easing.OutCubic
            }

            NumberAnimation {
                target: glassPanel
                property: "scale"
                from: 0.94
                to: 1
                duration: 900
                easing.type: Easing.OutCubic
            }
        }
    }
}
