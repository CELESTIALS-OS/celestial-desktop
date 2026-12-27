import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Rectangle {
    id: panel

    property bool open: false
    property bool pairingConfirmationOpen: false
    property bool forgetConfirmationOpen: false
    property var selectedDevice: ({})

    visible: open
    width: 350
    height: 430
    radius: 20
    color: "#F0181028"
    border.width: 1
    border.color: "#736B55A8"
    z: 110

    opacity: open ? 1 : 0
    scale: open ? 1 : 0.96
    Behavior on opacity { NumberAnimation { duration: 180 } }
    Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

    signal closed()

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 16
        spacing: 10

        RowLayout {
            Layout.fillWidth: true
            Image {
                source: "qrc:/qt/qml/Celestial/qml/icons/celestial-bluetooth.svg"
                Layout.preferredWidth: 32
                Layout.preferredHeight: 32
                fillMode: Image.PreserveAspectFit
            }
            Text {
                text: "Bluetooth"
                color: "#F1ECFF"
                font.pixelSize: 18
                font.bold: true
            }
            Item { Layout.fillWidth: true }
            Switch {
                enabled: bluetoothManager.adapterAvailable
                         && !bluetoothManager.busy
                checked: bluetoothManager.bluetoothEnabled
                onToggled: bluetoothManager.setBluetoothEnabled(checked)
            }

        }

        Rectangle {
            visible: bluetoothManager.lastError.length > 0
            Layout.fillWidth: true
            Layout.preferredHeight: 40
            radius: 10
            color: "#55344F"
            border.width: 1
            border.color: "#A26685"
            Text {
                anchors.fill: parent
                anchors.margins: 8
                text: bluetoothManager.lastError
                color: "#F3DDED"
                font.pixelSize: 10
                elide: Text.ElideRight
                verticalAlignment: Text.AlignVCenter
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 58
            radius: 14
            color: bluetoothManager.discovering
                   ? "#593F6F96" : "#452F555E"
            border.width: 1
            border.color: "#566EAA84"

            RowLayout {
                anchors.fill: parent
                anchors.margins: 12
                Rectangle {
                    width: 8
                    height: 8
                    radius: 4
                    color: bluetoothManager.discovering
                           ? "#93E7C4" : "#AAA5BD"
                }
                Text {
                    Layout.fillWidth: true
                    text: !bluetoothManager.adapterAvailable
                          ? "Bluetooth adapter unavailable"
                          : bluetoothManager.busy
                            ? "Bluetooth operation in progress"
                            : bluetoothManager.bluetoothEnabled
                              ? (bluetoothManager.discovering
                                 ? "Discovering nearby devices"
                                 : "Discovery stopped")
                              : "Bluetooth disabled"
                    color: "#DDD5EE"
                    font.pixelSize: 12
                }
                Button {
                    text: bluetoothManager.discovering ? "Stop" : "Scan"
                    enabled: bluetoothManager.bluetoothEnabled
                    onClicked: bluetoothManager.discovering
                               ? bluetoothManager.stopDiscovery()
                               : bluetoothManager.startDiscovery()
                }
            }

            Rectangle {
                visible: pairingConfirmationOpen
                anchors.fill: parent
                radius: 20
                color: "#F0181028"
                z: 200

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 22
                    spacing: 12

                    Text {
                        text: "Pair " + (selectedDevice.name || "device") + "?"
                        color: "#F1ECFF"
                        font.pixelSize: 18
                        font.bold: true
                        wrapMode: Text.WordWrap
                        Layout.fillWidth: true
                    }
                    Text {
                        text: "BlueZ will use the native system pairing agent."
                        color: "#AAA5BD"
                        font.pixelSize: 12
                        wrapMode: Text.WordWrap
                        Layout.fillWidth: true
                    }
                    Text {
                        visible: bluetoothManager.lastError.length > 0
                        text: bluetoothManager.lastError
                        color: "#D98BA7"
                        font.pixelSize: 11
                        wrapMode: Text.WordWrap
                        Layout.fillWidth: true
                    }
                    Item { Layout.fillHeight: true }
                    RowLayout {
                        Layout.fillWidth: true
                        Item { Layout.fillWidth: true }
                        Button {
                            text: "Cancel"
                            onClicked: pairingConfirmationOpen = false
                        }
                        Button {
                            text: bluetoothManager.deviceBusy(selectedDevice.path)
                                  ? "Pairing…" : "Pair"
                            enabled: !bluetoothManager.deviceBusy(selectedDevice.path)
                            onClicked: bluetoothManager.pairDevice(selectedDevice.path)
                        }
                    }
                }
            }

            Rectangle {
                visible: forgetConfirmationOpen
                anchors.fill: parent
                radius: 20
                color: "#F0181028"
                z: 200

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 22
                    spacing: 12

                    Text {
                        text: "Forget " + (selectedDevice.name || "device") + "?"
                        color: "#F1ECFF"
                        font.pixelSize: 18
                        font.bold: true
                        wrapMode: Text.WordWrap
                        Layout.fillWidth: true
                    }
                    Text {
                        text: "This removes the saved pairing. You can pair again later."
                        color: "#AAA5BD"
                        font.pixelSize: 12
                        wrapMode: Text.WordWrap
                        Layout.fillWidth: true
                    }
                    Item { Layout.fillHeight: true }
                    RowLayout {
                        Layout.fillWidth: true
                        Item { Layout.fillWidth: true }
                        Button {
                            text: "Cancel"
                            onClicked: forgetConfirmationOpen = false
                        }
                        Button {
                            text: "Forget"
                            onClicked: {
                                bluetoothManager.forgetDevice(selectedDevice.path)
                                forgetConfirmationOpen = false
                            }
                        }
                    }
                }
            }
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
                height: 82
                radius: 14
                color: modelData.connected
                       ? "#543D695E" : "#442F555E"
                border.width: 1
                border.color: modelData.connected
                              ? "#8C9AE7C4" : "#5C60437C"

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 10
                    Text {
                        text: modelData.name || "Unknown device"
                        color: "#F1ECFF"
                        font.pixelSize: 13
                        font.bold: true
                    }
                    Text {
                        text: bluetoothManager.deviceBusy(modelData.path)
                              ? "Bluetooth operation in progress"
                              : modelData.connected
                              ? "Connected"
                              : modelData.paired
                                ? "Paired · Disconnected"
                                : "Available"
                        color: modelData.connected
                               ? "#93E7C4" : "#AAA5BD"
                        font.pixelSize: 10
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        Button {
                            visible: !modelData.paired
                            text: bluetoothManager.deviceBusy(modelData.path)
                                  ? "Pairing…" : "Pair"
                            enabled: !bluetoothManager.deviceBusy(modelData.path)
                            onClicked: {
                                selectedDevice = modelData
                                pairingConfirmationOpen = true
                            }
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
                            onClicked: {
                                selectedDevice = modelData
                                forgetConfirmationOpen = true
                            }
                        }
                    }
                }
            }

            Text {
                anchors.centerIn: parent
                visible: bluetoothManager.devices.length === 0
                text: !bluetoothManager.adapterAvailable
                      ? "Bluetooth adapter unavailable"
                      : !bluetoothManager.bluetoothEnabled
                        ? "Bluetooth is disabled"
                        : bluetoothManager.discovering
                          ? "Searching for devices…"
                          : "No devices found"
                color: "#AAA5BD"
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Item { Layout.fillWidth: true }
            Button {
                text: "Close"
                onClicked: panel.closed()
            }
        }
    }
}
