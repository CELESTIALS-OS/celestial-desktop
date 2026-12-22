
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ApplicationWindow {
    id: window

    property string selectedApp: "None"

    visible: true
    width: 1200
    height: 750
    minimumWidth: 900
    minimumHeight: 600

    title: "Celestial Desktop"
    color: "#0B0F1A"

    Rectangle {
        anchors.fill: parent
        color: "#0B0F1A"

        Rectangle {
            width: 500
            height: 500
            radius: 250
            color: "#7B4FD6"
            opacity: 0.10
            anchors.centerIn: parent
        }
    }

    Rectangle {
        width: parent.width
        height: 42
        anchors.top: parent.top
        color: "#171827"

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 18
            anchors.rightMargin: 18
            spacing: 20

            Text {
                text: "✦ CELESTIAL"
                color: "#E8E6F5"
                font.bold: true
                font.pixelSize: 15
            }

            Text {
                text: "Applications"
                color: "#C8C5D8"
                font.pixelSize: 13
            }

            Item { Layout.fillWidth: true }

            Text {
                text: "Wi-Fi"
                color: "#C8C5D8"
                font.pixelSize: 13
            }

            Text {
                text: "Bluetooth"
                color: "#C8C5D8"
                font.pixelSize: 13
            }

            Text {
                text: Qt.formatDateTime(new Date(), "ddd, hh:mm")
                color: "#E8E6F5"
                font.pixelSize: 13
            }
        }
    }

    Column {
        anchors.centerIn: parent
        spacing: 12

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "Welcome to Celestial"
            color: "#E8E6F5"
            font.pixelSize: 34
            font.bold: true
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "A desktop experience beyond the stars."
            color: "#A9A6BD"
            font.pixelSize: 15
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: window.selectedApp === "None"
                  ? "Choose an application below"
                  : window.selectedApp + " selected"
            color: "#A78BFA"
            font.pixelSize: 14
        }
    }

    Rectangle {
        width: 560
        height: 76
        radius: 20
        color: "#202033"
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 18

        RowLayout {
            anchors.centerIn: parent
            spacing: 18

            Repeater {
                model: [
                    { name: "Home", symbol: "⌂" },
                    { name: "Files", symbol: "▣" },
                    { name: "Browser", symbol: "◉" },
                    { name: "Settings", symbol: "⚙" },
                    { name: "Terminal", symbol: ">_" }
                ]

                delegate: Rectangle {
                    required property var modelData

                    width: 48
                    height: 48
                    radius: 13

                    color: mouseArea.containsMouse
                           ? "#514078"
                           : "#302C46"

                    Text {
                        anchors.centerIn: parent
                        text: modelData.symbol
                        color: "#E8E6F5"
                        font.pixelSize: 23
                    }

                    MouseArea {
                        id: mouseArea
                        anchors.fill: parent
                        hoverEnabled: true

                        onClicked: {
                            if (modelData.name === "Files" ||
                                modelData.name === "Terminal") {

                                const launched = appLauncher.launch(modelData.name)

                                window.selectedApp = launched
                                    ? modelData.name
                                    : modelData.name + " failed to launch"
                            } else {
                                window.selectedApp = modelData.name
                            }
                        }
                    
                        
                    }
                }
            }
        }
    }
}
