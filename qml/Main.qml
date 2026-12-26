
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ApplicationWindow {
    id: window

    property string selectedApp: "None"
    property string selectedWifiSSID: ""
    property bool wifiMenuOpen: false
    property bool bluetoothMenuOpen: false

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
                    MenuItem {
                        text: "Software Installer"
                        onTriggered: {
                            softwareInstallerWindow.show()
                            softwareInstallerWindow.raise()
                            softwareInstallerWindow.requestActivate()
                        }
                    }
                }
            }

            Item { Layout.fillWidth: true }

            Button {
                text: wifiManager.wifiEnabled ? "Wi-Fi" : "Wi-Fi Off"
                onClicked: wifiMenuOpen = !wifiMenuOpen
            }

            Button {
                text: bluetoothManager.bluetoothEnabled ? "Bluetooth" : "Bluetooth Off"
                onClicked: bluetoothMenuOpen = !bluetoothMenuOpen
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

    SoftwareInstaller {
        id: softwareInstallerWindow
        visible: false
        transientParent: window
   }

    // TOP PANEL WI-FI MENU
    Rectangle {
        visible: window.wifiMenuOpen
        width: 300
        height: 340
        anchors.top: parent.top
        anchors.topMargin: 48
        anchors.right: parent.right
        anchors.rightMargin: 150
        radius: 14
        color: "#202033"
        border.color: "#514078"
        z: 100

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 14
            spacing: 10

            Text {
                text: "Wi-Fi"
                color: "#E8E6F5"
                font.pixelSize: 17
                font.bold: true
            }

            Text {
                text: wifiManager.wifiEnabled
                      ? "Connected: " + (wifiManager.connectedNetwork || "Not connected")
                      : "Wi-Fi is disabled"
                color: "#A9A6BD"
                wrapMode: Text.Wrap
            }

            RowLayout {
                Button {
                    text: "Refresh"
                    onClicked: wifiManager.refresh()
                }

                Button {
                    text: "Disconnect"
                    enabled: wifiManager.connectedNetwork !== ""
                    onClicked: wifiManager.disconnectFromNetwork()
                }

                Button {
                    text: "Close"
                    onClicked: window.wifiMenuOpen = false
                }
            }

            ListView {
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: 5
                model: wifiManager.availableNetworks

                delegate: Button {
                    required property var modelData
                    width: ListView.view.width
                    text: modelData.name + " · " + modelData.strength + "%"
                    onClicked: {
                        window.selectedWifiSSID = modelData.name
                        window.wifiMenuOpen = false
                        settingsWindow.show()
                    }
                }
            }
        }
    }

    // TOP PANEL BLUETOOTH MENU
    Rectangle {
        visible: window.bluetoothMenuOpen
        width: 320
        height: 360
        anchors.top: parent.top
        anchors.topMargin: 48
        anchors.right: parent.right
        anchors.rightMargin: 18
        radius: 14
        color: "#202033"
        border.color: "#514078"
        z: 100

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 14
            spacing: 10

            Text {
                text: "Bluetooth"
                color: "#E8E6F5"
                font.pixelSize: 17
                font.bold: true
            }

            Switch {
                text: "Bluetooth enabled"
                checked: bluetoothManager.bluetoothEnabled
                onToggled: bluetoothManager.setBluetoothEnabled(checked)
            }

            RowLayout {
                Button {
                    text: bluetoothManager.discovering ? "Stop scan" : "Scan"
                    onClicked: {
                        if (bluetoothManager.discovering)
                            bluetoothManager.stopDiscovery()
                        else
                            bluetoothManager.startDiscovery()
                    }
                }

                Button {
                    text: "Refresh"
                    onClicked: bluetoothManager.refresh()
                }

                Button {
                    text: "Close"
                    onClicked: window.bluetoothMenuOpen = false
                }
            }

            ListView {
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: 5
                model: bluetoothManager.devices

                delegate: Rectangle {
                    required property var modelData
                    width: ListView.view.width
                    height: 76
                    radius: 8
                    color: "#302C46"

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 8
                        spacing: 4

                        Text {
                            text: modelData.name || "Unknown device"
                            color: "#E8E6F5"
                            font.pixelSize: 13
                        }

                        Text {
                            text: modelData.connected ? "Connected"
                                  : modelData.paired ? "Paired"
                                  : "Nearby device"
                            color: "#A9A6BD"
                            font.pixelSize: 11
                        }

                        RowLayout {
                            spacing: 5

                            Button {
                                visible: !modelData.paired
                                text: "Pair"
                                onClicked: bluetoothManager.pairDevice(modelData.path)
                            }

                            Button {
                                visible: modelData.paired && !modelData.connected
                                text: "Connect"
                                onClicked: bluetoothManager.connectDevice(modelData.path)
                            }

                            Button {
                                visible: modelData.connected
                                text: "Disconnect"
                                onClicked: bluetoothManager.disconnectDevice(modelData.path)
                            }
                        }
                    }
                }
            }
        }
    }
}
