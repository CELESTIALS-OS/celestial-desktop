
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ApplicationWindow {
    id: window

    property string selectedApp: "None"

    function launchFromMenu(appName) {
        const launched = appLauncher.launch(appName)
        window.selectedApp = launched ? appName : appName + " failed to launch"
    }
    property var currentTime: new Date()

    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: window.currentTime = new Date()
    }

    visible: true
    width: 1200
    height: 750
    minimumWidth: 900
    minimumHeight: 600

    title: "Celestial Desktop"
    color: "#0B0F1A"

    Image {
    anchors.fill: parent
    source: "qrc:/qt/qml/Celestial/qml/celestial-wallpaper.png"
    fillMode: Image.PreserveAspectCrop
}

Rectangle {
    anchors.fill: parent
    color: "#0B0F1A"
    opacity: 0.35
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

            Button {
                id: applicationsButton
                text: "Applications"
                Layout.preferredWidth: 112
                Layout.preferredHeight: 30

                onClicked: applicationsMenu.open()

                background: Rectangle {
                    radius: 7
                    color: applicationsButton.down ? "#302C46" : "transparent"
                }

                contentItem: Text {
                    text: applicationsButton.text
                    color: "#C8C5D8"
                    font.pixelSize: 13
                    verticalAlignment: Text.AlignVCenter
                    horizontalAlignment: Text.AlignHCenter
                }

                Menu {
                    id: applicationsMenu
                    y: applicationsButton.height
                    width: 190

                    background: Rectangle {
                        implicitWidth: 190
                        color: "#202033"
                        border.color: "#514078"
                        radius: 10
                    }

                    MenuItem {
                        text: "File Manager"
                        onTriggered: window.launchFromMenu("Files")
                    }

                    MenuItem {
                        text: "Web Browser (Chrome)"
                        onTriggered: window.launchFromMenu("Browser")
                    }

                    MenuItem {
                        text: "Firefox"
                        onTriggered: window.launchFromMenu("Firefox")
                    }

                    MenuItem {
                        text: "Terminal"
                        onTriggered: window.launchFromMenu("Terminal")
                    }

                    MenuItem {
                        text: "System Settings"
                        onTriggered: window.launchFromMenu("Settings")
                    }

                    MenuItem {
                        text: "Activity Monitor"
                        onTriggered: {
                            activityMonitorWindow.show()
                            activityMonitorWindow.raise()
                            activityMonitorWindow.requestActivate()
                        }
                    }
                }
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
                text: Qt.formatDateTime(window.currentTime, "ddd, h:mm ap")
                color: "#E8E6F5"
                font.pixelSize: 13
            }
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
                           if (modelData.name === "Settings") {
                               settingsWindow.show()
                           } else if (modelData.name === "Files" ||
                                      modelData.name === "Terminal" ||
                                      modelData.name === "Browser") {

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

    SettingsWindow {
        id: settingsWindow
        visible: false
    }

    ActivityMonitor {
        id: activityMonitorWindow
        visible: false
        transientParent: window
    }
}