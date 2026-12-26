
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ApplicationWindow {
    id: settingsWindow

    property int currentPage: 0
    property string selectedWifiSSID: ""

    visible: true
    width: 1000
    height: 650
    minimumWidth: 800
    minimumHeight: 550

    title: "Celestial Settings"
    color: "#0B0F1A"

    RowLayout {
        anchors.fill: parent
        spacing: 0

        // SIDEBAR
        Rectangle {
            Layout.preferredWidth: 230
            Layout.fillHeight: true
            color: "#171827"

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 20
                spacing: 16

                Text {
                    text: "✦ CELESTIAL"
                    color: "#E8E6F5"
                    font.pixelSize: 20
                    font.bold: true
                }

                Text {
                    text: "SETTINGS"
                    color: "#A78BFA"
                    font.pixelSize: 11
                    font.bold: true
                }

                Repeater {
                    model: [
                        "General",
                        "Wi-Fi",
                        "Bluetooth",
                        "Appearance",
                        "Display",
                        "Sound",
                        "About"
                    ]

                    delegate: Button {
                        required property string modelData
                        required property int index

                        Layout.fillWidth: true
                        Layout.preferredHeight: 42
                        text: modelData

                        background: Rectangle {
                            radius: 9
                            color: settingsWindow.currentPage === index
                                   ? "#514078" : "#302C46"
                        }

                        contentItem: Text {
                            text: parent.text
                            color: "#E8E6F5"
                            leftPadding: 12
                            verticalAlignment: Text.AlignVCenter
                            font.pixelSize: 14
                        }

                        onClicked: settingsWindow.currentPage = index
                    }
                }

                Item {
                    Layout.fillHeight: true
                }

                Text {
                    text: "Celestial OS · 1.0"
                    color: "#77758A"
                    font.pixelSize: 11
                }
            }
        }

        // MAIN CONTENT
        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            color: "#0B0F1A"

            StackLayout {
                anchors.fill: parent
                anchors.margins: 36
                currentIndex: settingsWindow.currentPage

                // GENERAL PAGE
                ColumnLayout {
                    spacing: 12

                    Text {
                        text: "Welcome to Settings"
                        color: "#E8E6F5"
                        font.pixelSize: 30
                        font.bold: true
                    }

                    Text {
                        text: "Personalize your Celestial experience."
                        color: "#A9A6BD"
                        font.pixelSize: 15
                    }
                }

                // WI-FI PAGE
                ColumnLayout {
                    spacing: 16

                    Text {
                        text: "Wi-Fi"
                        color: "#E8E6F5"
                        font.pixelSize: 30
                        font.bold: true
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 125
                        radius: 14
                        color: "#202033"
                        border.color: "#514078"

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 18
                            spacing: 8

                            Text {
                                text: wifiManager.wifiEnabled
                                      ? "Wi-Fi is enabled"
                                      : "Wi-Fi is disabled"
                                color: "#E8E6F5"
                                font.pixelSize: 18
                                font.bold: true
                            }

                            Text {
                                text: wifiManager.connectedNetwork.length > 0
                                      ? "Connected to " + wifiManager.connectedNetwork
                                      : "Not connected to a network"
                                color: "#A9A6BD"
                                font.pixelSize: 14
                            }

                            Button {
                                text: "Refresh networks"
                                onClicked: wifiManager.refresh()
                            }
                        }
                    }

                    Text {
                        text: "Available networks"
                        color: "#E8E6F5"
                        font.pixelSize: 19
                        font.bold: true
                    }

                    ListView {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        spacing: 8
                        model: wifiManager.availableNetworks

                        delegate: Rectangle {
                            required property var modelData

                            width: ListView.view.width
                            height: 65
                            radius: 10
                            color: "#202033"

                            RowLayout {
                                anchors.fill: parent
                                anchors.margins: 14

                                Text {
                                    text: "◉"
                                    color: "#A78BFA"
                                    font.pixelSize: 21
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 3

                                    Text {
                                        text: modelData.name
                                        color: "#E8E6F5"
                                        font.pixelSize: 14
                                    }

                                    Text {
                                        text: "Signal: " + modelData.strength + "%"
                                        color: "#A9A6BD"
                                        font.pixelSize: 12
                                    }
                                }
                            }
                            MouseArea {
                                anchors.fill: parent

                                onClicked: {
                                    settingsWindow.selectedWifiSSID = modelData.name
                                    wifiPasswordDialog.open()
                                }
                            }

                            
                        }

                        Text {
                            anchors.centerIn: parent
                            visible: wifiManager.availableNetworks.length === 0
                            text: "No networks found."
                            color: "#A9A6BD"
                        }
                    }
                }

                // BLUETOOTH PAGE
                ColumnLayout {
                    spacing: 16

                    Text {
                        text: "Bluetooth"
                        color: "#E8E6F5"
                        font.pixelSize: 30
                        font.bold: true
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 130
                        radius: 14
                        color: "#202033"
                        border.color: "#514078"

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 18
                            spacing: 10

                            RowLayout {
                                Layout.fillWidth: true

                                Text {
                                    Layout.fillWidth: true
                                    text: bluetoothManager.bluetoothEnabled
                                          ? "Bluetooth is enabled"
                                          : "Bluetooth is disabled"
                                    color: "#E8E6F5"
                                    font.pixelSize: 17
                                    font.bold: true
                                }

                                Switch {
                                    checked: bluetoothManager.bluetoothEnabled
                                    onToggled: bluetoothManager.setBluetoothEnabled(checked)
                                }
                            }

                            Text {
                                text: bluetoothManager.discovering
                                      ? "Searching for nearby devices..."
                                      : "Discovery is stopped"
                                color: "#A9A6BD"
                                font.pixelSize: 13
                            }

                            RowLayout {
                                Button {
                                    text: bluetoothManager.discovering
                                          ? "Stop discovery"
                                          : "Start discovery"

                                    enabled: bluetoothManager.bluetoothEnabled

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
                            }
                        }
                    }

                    Text {
                        text: "Bluetooth devices"
                        color: "#E8E6F5"
                        font.pixelSize: 19
                        font.bold: true
                    }

                    ListView {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        spacing: 8
                        model: bluetoothManager.devices

                        delegate: Rectangle {
                            required property var modelData

                            width: ListView.view.width
                            height: 112
                            radius: 10
                            color: "#202033"

                            RowLayout {
                                anchors.fill: parent
                                anchors.margins: 14

                                Text {
                                    text: "ᛒ"
                                    color: "#A78BFA"
                                    font.pixelSize: 25
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 4

                                    Text {
                                        text: modelData.name || "Unknown device"
                                        color: "#E8E6F5"
                                        font.pixelSize: 14
                                    }

                                    Text {
                                        text: modelData.connected
                                              ? "Connected"
                                              : modelData.paired
                                                ? "Paired · Disconnected"
                                                : "Nearby device"
                                        color: "#A9A6BD"
                                        font.pixelSize: 12
                                    }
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

                                                            Button {
                                                                visible: modelData.paired
                                                                text: "Forget"
                                                                onClicked: bluetoothManager.forgetDevice(modelData.path)
                                                            }
                                                        }
                            }
                        }

                        Text {
                            anchors.centerIn: parent
                            visible: bluetoothManager.devices.length === 0
                            text: "No Bluetooth devices found."
                            color: "#A9A6BD"
                        }

                            }
                        }

                // PLACEHOLDER PAGES
                Repeater {
                    model: 4

                    delegate: Item {
                        Text {
                            anchors.centerIn: parent
                            text: "This settings page is coming soon."
                            color: "#A9A6BD"
                            font.pixelSize: 16
                        }
                    }
                }
            }
        }
    }
    Dialog {
        id: wifiPasswordDialog

        title: "Connect to " + settingsWindow.selectedWifiSSID
        modal: true
        anchors.centerIn: parent

        standardButtons: Dialog.Ok | Dialog.Cancel

        ColumnLayout {
            spacing: 12
            width: 300

            Text {
                text: "Enter the Wi-Fi password. Leave it empty for an open network."
                color: "#E8E6F5"
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }

            TextField {
                id: wifiPasswordField
                Layout.fillWidth: true
                placeholderText: "Wi-Fi password"
                echoMode: TextInput.Password
            }
        }

        onOpened: wifiPasswordField.text = ""

        onAccepted: {
            wifiManager.connectToNetwork(
                settingsWindow.selectedWifiSSID,
                wifiPasswordField.text
            )
            wifiPasswordField.text = ""
        }
    }
}
