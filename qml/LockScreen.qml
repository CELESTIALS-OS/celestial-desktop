
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Item {
    id: lockScreen

    anchors.fill: parent

    signal unlockRequested()

    // Full-screen galaxy wallpaper
    Image {
        anchors.fill: parent
        source: "qrc:/qt/qml/Celestial/qml/celestial-wallpaper.png"
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
    }

    // Subtle dark tint
    Rectangle {
        anchors.fill: parent
        color: "#18070D20"
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 75
        anchors.rightMargin: 75
        spacing: 60

        // LEFT: Liquid Glass password panel
        Rectangle {
            id: glassPanel

            Layout.preferredWidth: 355
            Layout.preferredHeight: 330
            Layout.alignment: Qt.AlignVCenter

            radius: 30
            color: "#24FFFFFF"

            border.width: 1.2
            border.color: "#75FFFFFF"

            clip: true

            // Glass reflection animation
            Rectangle {
                id: reflection

                width: 100
                height: 500
                y: -80
                x: -150
                rotation: 18

                gradient: Gradient {
                    GradientStop {
                        position: 0.0
                        color: "#00FFFFFF"
                    }
                    GradientStop {
                        position: 0.5
                        color: "#35FFFFFF"
                    }
                    GradientStop {
                        position: 1.0
                        color: "#00FFFFFF"
                    }
                }

                NumberAnimation on x {
                    from: -180
                    to: 450
                    duration: 4500
                    loops: Animation.Infinite
                }
            }

            // Glass panel contents
            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 28
                spacing: 17

                Text {
                    text: "✦"
                    color: "#E9D8FF"
                    font.pixelSize: 30
                }

                Text {
                    text: "Unlock Celestial"
                    color: "white"
                    font.pixelSize: 23
                    font.bold: true
                }

                Text {
                    text: "Enter your password to continue."
                    color: "#DDD5EA"
                    font.pixelSize: 13
                }

                TextField {
                    id: passwordField

                    Layout.fillWidth: true

                    placeholderText: "Password"
                    echoMode: TextInput.Password

                    color: "white"
                    placeholderTextColor: "#C9C2D8"
                    font.pixelSize: 14

                    background: Rectangle {
                        radius: 13
                        color: "#20FFFFFF"
                        border.color: "#65FFFFFF"
                        border.width: 1
                    }
                }

                Button {
                    Layout.fillWidth: true
                    text: "Unlock"

                    background: Rectangle {
                        radius: 13
                        color: "#806D55B5"
                        border.color: "#A8FFFFFF"
                        border.width: 1
                    }

                    contentItem: Text {
                        text: parent.text
                        color: "white"
                        font.bold: true
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }

                    onClicked: lockScreen.unlockRequested()
                }
            }

            // Entrance animation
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
                    duration: 800
                }

                NumberAnimation {
                    target: glassPanel
                    property: "scale"
                    from: 0.94
                    to: 1
                    duration: 800
                    easing.type: Easing.OutCubic
                }
            }
        }

        Item {
            Layout.fillWidth: true
        }

        // RIGHT: Welcome section
        ColumnLayout {
            Layout.preferredWidth: 390
            Layout.alignment: Qt.AlignVCenter
            spacing: 17

            Text {
                text: "WELCOME TO"
                color: "#D9C7FF"
                font.pixelSize: 13
                font.letterSpacing: 4
            }

            Text {
                text: "Celestial"
                color: "white"
                font.pixelSize: 48
                font.bold: true
                Layout.fillWidth: true
            }

            Text {
                text: "A full desktop experience beyond the stars."
                color: "#E8E0F5"
                font.pixelSize: 18
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }
        }
    }
}
