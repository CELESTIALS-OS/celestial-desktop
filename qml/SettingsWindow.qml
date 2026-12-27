
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs

ApplicationWindow {
    id: settingsWindow

    property int currentPage: 0
    property string selectedWifiSSID: ""
    property url securityScanPath: ""

    visible: true
    width: 1000
    height: 650
    minimumWidth: 800
    minimumHeight: 550

    title: "Celestial Settings"
    color: "#090710"

    RowLayout {
        anchors.fill: parent
        spacing: 0

        // SIDEBAR
        Rectangle {
            Layout.preferredWidth: 220
            Layout.fillHeight: true
            radius: 18
            clip: true
            color: "#D5181728"
            border.width: 1
            border.color: "#402D4A6A"

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 18
                spacing: 10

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
                        "Storage",
                        "Graphics",
                        "Security",
                        "System Updates",
                        "About"
                    ]

                    delegate: Button {
                        required property string modelData
                        required property int index

                        Layout.fillWidth: true
                        Layout.preferredHeight: 42
                        text: modelData

                        background: Rectangle {
                            radius: 10
                            color: settingsWindow.currentPage === index
                                   ? "#623F7AAB"
                                   : settingsNavMouse.containsMouse ? "#452F555E" : "transparent"
                            border.width: 1
                            border.color: settingsWindow.currentPage === index
                                          ? "#93C6A9FF" : "transparent"

                            Behavior on color { ColorAnimation { duration: 150 } }
                        }

                        contentItem: Text {
                            text: parent.text
                            color: "#E8E6F5"
                            leftPadding: 12
                            verticalAlignment: Text.AlignVCenter
                            font.pixelSize: 14
                        }

                        onClicked: settingsWindow.currentPage = index
                        MouseArea {
                            id: settingsNavMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.NoButton
                        }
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
            radius: 0
            color: "#EC100D1A"

            StackLayout {
                anchors.fill: parent
                anchors.margins: 28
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

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 12

                        Rectangle {
                            width: 46
                            height: 46
                            radius: 15
                            color: "#553D75A8"
                            border.width: 1
                            border.color: "#85C6B2FF"

                            Text {
                                anchors.centerIn: parent
                                text: "ᛒ"
                                color: "#D9C7FF"
                                font.pixelSize: 24
                                font.bold: true
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 3

                            Text {
                                text: "Bluetooth"
                                color: "#F1ECFF"
                                font.pixelSize: 30
                                font.bold: true
                            }

                            Text {
                                text: bluetoothManager.bluetoothEnabled
                                      ? "Wireless devices and peripherals"
                                      : "Bluetooth is currently disabled"
                                color: "#AAA5BD"
                                font.pixelSize: 12
                            }
                        }

                        Switch {
                            checked: bluetoothManager.bluetoothEnabled
                            onToggled: bluetoothManager.setBluetoothEnabled(checked)
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 70
                        radius: 16
                        color: bluetoothManager.discovering ? "#593F6F96" : "#452F555E"
                        border.width: 1
                        border.color: bluetoothManager.discovering ? "#AEBDAAFF" : "#566EAA84"

                        Behavior on color { ColorAnimation { duration: 180 } }
                        Behavior on border.color { ColorAnimation { duration: 180 } }

                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: 14
                            spacing: 12

                            Rectangle {
                                width: 12
                                height: 12
                                radius: 6
                                color: bluetoothManager.discovering ? "#93E7C4" : "#9A92AD"

                                SequentialAnimation on scale {
                                    running: bluetoothManager.discovering
                                    loops: Animation.Infinite
                                    NumberAnimation { from: 1.0; to: 1.8; duration: 700 }
                                    NumberAnimation { from: 1.8; to: 1.0; duration: 700 }
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 2

                                Text {
                                    text: bluetoothManager.discovering
                                          ? "Discovering nearby devices"
                                          : "Discovery is stopped"
                                    color: "#EEE8FA"
                                    font.pixelSize: 14
                                    font.bold: true
                                }

                                Text {
                                    text: bluetoothManager.bluetoothEnabled
                                          ? "Nearby phones, headphones and peripherals"
                                          : "Enable Bluetooth to start scanning"
                                    color: "#AAA5BD"
                                    font.pixelSize: 11
                                }
                            }

                            Button {
                                text: bluetoothManager.discovering ? "Stop scanning" : "Scan devices"
                                Layout.preferredHeight: 38
                                Layout.preferredWidth: 120
                                enabled: bluetoothManager.bluetoothEnabled

                                onClicked: {
                                    if (bluetoothManager.discovering)
                                        bluetoothManager.stopDiscovery()
                                    else
                                        bluetoothManager.startDiscovery()
                                }

                                background: Rectangle {
                                    radius: 11
                                    color: parent.enabled
                                           ? (parent.down ? "#7456A5" : "#5A3F83")
                                           : "#332F43"
                                    border.width: 1
                                    border.color: parent.enabled ? "#A5C6A9FF" : "#4C465F"
                                }

                                contentItem: Text {
                                    text: parent.text
                                    color: parent.enabled ? "#F4EFFD" : "#777187"
                                    font.pixelSize: 12
                                    font.bold: true
                                    horizontalAlignment: Text.AlignHCenter
                                    verticalAlignment: Text.AlignVCenter
                                }
                            }

                            Button {
                                text: "Refresh"
                                Layout.preferredHeight: 38
                                onClicked: bluetoothManager.refresh()
                                background: Rectangle {
                                    radius: 11
                                    color: parent.down ? "#604681" : "#403057"
                                    border.width: 1
                                    border.color: "#74624E96"
                                }
                                contentItem: Text {
                                    text: parent.text
                                    color: "#CDBDFF"
                                    font.pixelSize: 12
                                    horizontalAlignment: Text.AlignHCenter
                                    verticalAlignment: Text.AlignVCenter
                                }
                            }
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true

                        Text {
                            text: "Devices"
                            color: "#E8E6F5"
                            font.pixelSize: 19
                            font.bold: true
                        }

                        Item { Layout.fillWidth: true }

                        Text {
                            text: String(bluetoothManager.devices.length) + " discovered"
                            color: "#77758C"
                            font.pixelSize: 11
                        }
                    }

                    ListView {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        spacing: 10
                        model: bluetoothManager.devices

                        delegate: Rectangle {
                            required property var modelData

                            width: ListView.view.width
                            height: 104
                            radius: 16
                            color: modelData.connected ? "#543D695E" : "#442F555E"
                            border.width: 1
                            border.color: modelData.connected ? "#8C9AE7C4" : "#5C60437C"

                            Behavior on color { ColorAnimation { duration: 180 } }
                            Behavior on border.color { ColorAnimation { duration: 180 } }

                            RowLayout {
                                anchors.fill: parent
                                anchors.margins: 16
                                spacing: 14

                                Rectangle {
                                    width: 42
                                    height: 42
                                    radius: 13
                                    color: "#5A3D75A8"
                                    border.width: 1
                                    border.color: "#756B55A8"

                                    Text {
                                        anchors.centerIn: parent
                                        text: "ᛒ"
                                        color: "#D9C7FF"
                                        font.pixelSize: 21
                                        font.bold: true
                                    }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 4

                                    Text {
                                        text: modelData.name || "Unknown device"
                                        color: "#F0EBFA"
                                        font.pixelSize: 15
                                        font.bold: true
                                        elide: Text.ElideRight
                                    }

                                    Text {
                                        text: modelData.connected
                                              ? "Connected"
                                              : modelData.paired
                                                ? "Paired · Disconnected"
                                                : "Available"
                                        color: modelData.connected
                                               ? "#BFEFD8"
                                               : modelData.paired
                                                 ? "#CDBBFF"
                                                 : "#AAA5BD"
                                        font.pixelSize: 12
                                    }
                                }

                                RowLayout {
                                    spacing: 8

                                    Button {
                                        visible: !modelData.paired
                                        text: "Pair"
                                        onClicked: bluetoothManager.pairDevice(modelData.path)
                                        background: Rectangle {
                                            radius: 9
                                            color: parent.down ? "#7456A5" : "#503D72"
                                            border.width: 1
                                            border.color: "#9A71B3D7"
                                        }
                                        contentItem: Text {
                                            text: parent.text
                                            color: "#F0EAFB"
                                            horizontalAlignment: Text.AlignHCenter
                                            verticalAlignment: Text.AlignVCenter
                                        }
                                    }

                                    Button {
                                        visible: modelData.paired && !modelData.connected
                                        text: "Connect"
                                        onClicked: bluetoothManager.connectDevice(modelData.path)
                                        background: Rectangle {
                                            radius: 9
                                            color: parent.down ? "#4F846F" : "#3D6759"
                                            border.width: 1
                                            border.color: "#799ECBAE"
                                        }
                                        contentItem: Text {
                                            text: parent.text
                                            color: "#DFF7EA"
                                            horizontalAlignment: Text.AlignHCenter
                                            verticalAlignment: Text.AlignVCenter
                                        }
                                    }

                                    Button {
                                        visible: modelData.connected
                                        text: "Disconnect"
                                        onClicked: bluetoothManager.disconnectDevice(modelData.path)
                                        background: Rectangle {
                                            radius: 9
                                            color: parent.down ? "#604681" : "#463059"
                                            border.width: 1
                                            border.color: "#8A7AB1"
                                        }
                                        contentItem: Text {
                                            text: parent.text
                                            color: "#E8DFFF"
                                            horizontalAlignment: Text.AlignHCenter
                                            verticalAlignment: Text.AlignVCenter
                                        }
                                    }

                                    Button {
                                        visible: modelData.paired
                                        text: "Forget"
                                        onClicked: bluetoothManager.forgetDevice(modelData.path)
                                        background: Rectangle {
                                            radius: 9
                                            color: parent.down ? "#7A4D75" : "#55344F"
                                            border.width: 1
                                            border.color: "#A26685"
                                        }
                                        contentItem: Text {
                                            text: parent.text
                                            color: "#F3DDED"
                                            horizontalAlignment: Text.AlignHCenter
                                            verticalAlignment: Text.AlignVCenter
                                        }
                                    }
                                }
                            }
                        }

                        Column {
                            anchors.centerIn: parent
                            spacing: 10
                            visible: bluetoothManager.devices.length === 0

                            Rectangle {
                                width: 58
                                height: 58
                                radius: 18
                                anchors.horizontalCenter: parent.horizontalCenter
                                color: "#553D75A8"
                                border.width: 1
                                border.color: "#85C6B2FF"

                                Text {
                                    anchors.centerIn: parent
                                    text: "ᛒ"
                                    color: "#D9C7FF"
                                    font.pixelSize: 28
                                }
                            }

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: !bluetoothManager.bluetoothEnabled
                                      ? "Bluetooth is disabled"
                                      : bluetoothManager.discovering
                                        ? "Looking for nearby devices..."
                                        : "No Bluetooth devices found"
                                color: "#AAA5BD"
                                font.pixelSize: 13
                            }
                        }
                    }
                }
                // PLACEHOLDER APPEARANCE / DISPLAY / SOUND PAGES
                Repeater {
                    model: 3

                    delegate: Item {
                        Rectangle {
                            anchors.fill: parent
                            radius: 18
                            color: "#E8191428"
                            border.width: 1
                            border.color: "#4C5E3C72"

                            ColumnLayout {
                                anchors.centerIn: parent
                                spacing: 12

                                Text {
                                    Layout.alignment: Qt.AlignHCenter
                                    text: "Celestial " + ["Appearance", "Display", "Sound"][index]
                                    color: "#F1ECFF"
                                    font.pixelSize: 28
                                    font.bold: true
                                }

                                Text {
                                    Layout.alignment: Qt.AlignHCenter
                                    text: "Native system controls will be connected in this preference page."
                                    color: "#AAA5BD"
                                    font.pixelSize: 12
                                }

                                Rectangle {
                                    Layout.alignment: Qt.AlignHCenter
                                    Layout.preferredHeight: 28
                                    Layout.preferredWidth: unfinishedLabel.width + 24
                                    radius: 14
                                    color: "#55344F"
                                    border.width: 1
                                    border.color: "#A26685"

                                    Text {
                                        id: unfinishedLabel
                                        anchors.centerIn: parent
                                        text: "Unfinished placeholder"
                                        color: "#F3DDED"
                                        font.pixelSize: 10
                                    }
                                }
                            }
                        }
                    }
                }

                // STORAGE
                ColumnLayout {
                    spacing: 14

                    Text {
                        text: "Storage"
                        color: "#F1ECFF"
                        font.pixelSize: 30
                        font.bold: true
                    }

                    Repeater {
                        model: systemMonitor.storageVolumes

                        delegate: Rectangle {
                            required property var modelData
                            Layout.fillWidth: true
                            Layout.preferredHeight: 128
                            radius: 16
                            color: "#452F555E"
                            border.width: 1
                            border.color: "#566EAA84"

                            ColumnLayout {
                                anchors.fill: parent
                                anchors.margins: 16
                                spacing: 8

                                Text {
                                    text: modelData.device || "Storage device"
                                    color: "#F1ECFF"
                                    font.pixelSize: 15
                                    font.bold: true
                                }
                                Text {
                                    text: modelData.mountPoints.join(", ")
                                    color: "#AAA5BD"
                                    font.pixelSize: 11
                                }
                                Rectangle {
                                    Layout.fillWidth: true
                                    height: 10
                                    radius: 5
                                    color: "#302C46"
                                    Rectangle {
                                        width: parent.width * (
                                            modelData.totalBytes > 0
                                            ? modelData.usedBytes / modelData.totalBytes
                                            : 0
                                        )
                                        height: parent.height
                                        radius: parent.radius
                                        color: "#93E7C4"
                                    }
                                }
                                Text {
                                    text: "Storage usage is supplied by Linux."
                                    color: "#AAA5BD"
                                    font.pixelSize: 10
                                }
                            }
                        }
                    }
                }

                // GRAPHICS
                ColumnLayout {
                    spacing: 14

                    Text {
                        text: "Graphics"
                        color: "#F1ECFF"
                        font.pixelSize: 30
                        font.bold: true
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 180
                        radius: 16
                        color: "#452F555E"
                        border.width: 1
                        border.color: "#566EAA84"

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 18
                            spacing: 10

                            Text {
                                text: systemMonitor.gpuName
                                color: "#F1ECFF"
                                font.pixelSize: 20
                                font.bold: true
                            }
                            Text {
                                text: "Driver: " + systemMonitor.gpuDriver
                                color: "#AAA5BD"
                                font.pixelSize: 13
                            }
                            Text {
                                text: systemMonitor.gpuUtilizationAvailable
                                      ? systemMonitor.gpuUtilizationText
                                      : "Utilization telemetry is unavailable"
                                color: "#93E7C4"
                                font.pixelSize: 12
                            }
                        }
                    }

                    Text {
                        text: "NVIDIA driver changes require explicit authorization and may require a reboot."
                        color: "#AAA5BD"
                        wrapMode: Text.WordWrap
                        Layout.fillWidth: true
                    }
                }

                // SECURITY
                ColumnLayout {
                    spacing: 14

                    Text {
                        text: "Security"
                        color: "#F1ECFF"
                        font.pixelSize: 30
                        font.bold: true
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 150
                        radius: 16
                        color: "#452F555E"
                        border.width: 1
                        border.color: "#566EAA84"

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 18
                            spacing: 9

                            Text {
                                text: securityScanner.available
                                      ? "ClamAV scanner available"
                                      : "Scanner unavailable"
                                color: securityScanner.available
                                       ? "#93E7C4"
                                       : "#CDBDFF"
                                font.pixelSize: 18
                                font.bold: true
                            }

                            Text {
                                text: securityScanner.status
                                color: "#AAA5BD"
                                font.pixelSize: 12
                                wrapMode: Text.WordWrap
                                Layout.fillWidth: true
                            }

                            Text {
                                text: securityScanner.result
                                color: securityScanner.result.startsWith("Clean")
                                       ? "#93E7C4"
                                       : securityScanner.result.startsWith("Suspicious")
                                         ? "#F0BFA2"
                                         : "#CDBDFF"
                                font.pixelSize: 12
                                font.bold: true
                            }
                        }
                    }

                    Button {
                        text: "Choose Folder or File"
                        enabled: securityScanner.available
                                 && !securityScanner.busy
                        onClicked: securityScanDialog.open()
                    }

                    Text {
                        text: "On-demand scanning only. This interface does not claim real-time antivirus protection."
                        color: "#81798F"
                        font.pixelSize: 10
                        wrapMode: Text.WordWrap
                        Layout.fillWidth: true
                    }
                }

                // SYSTEM UPDATES
                ColumnLayout {
                    spacing: 14

                    RowLayout {
                        Layout.fillWidth: true

                        ColumnLayout {
                            Layout.fillWidth: true
                            Text {
                                text: "System Updates"
                                color: "#F1ECFF"
                                font.pixelSize: 30
                                font.bold: true
                            }
                            Text {
                                text: "Last checked: " + systemUpdateManager.lastChecked
                                color: "#AAA5BD"
                                font.pixelSize: 11
                            }
                        }

                        Button {
                            text: systemUpdateManager.checking
                                  ? "Checking..."
                                  : "Check for updates"
                            enabled: !systemUpdateManager.busy
                            onClicked: systemUpdateManager.checkForUpdates()
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 82
                        radius: 16
                        color: "#452F555E"
                        border.width: 1
                        border.color: "#566EAA84"

                        Text {
                            anchors.fill: parent
                            anchors.margins: 16
                            text: systemUpdateManager.status
                            color: "#DCCBFF"
                            font.pixelSize: 13
                            wrapMode: Text.WordWrap
                            verticalAlignment: Text.AlignVCenter
                        }
                    }

                    ListView {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        spacing: 8
                        model: systemUpdateManager.updates

                        delegate: Rectangle {
                            required property var modelData
                            width: ListView.view.width
                            height: 58
                            radius: 12
                            color: "#3A2E52"

                            ColumnLayout {
                                anchors.fill: parent
                                anchors.margins: 12
                                spacing: 3

                                Text {
                                    text: modelData.name
                                    color: "#F1ECFF"
                                    font.pixelSize: 13
                                    font.bold: true
                                }
                                Text {
                                    text: modelData.detail
                                    color: "#AAA5BD"
                                    font.pixelSize: 10
                                    elide: Text.ElideRight
                                }
                            }
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true

                        Item { Layout.fillWidth: true }

                        Button {
                            text: systemUpdateManager.busy
                                  ? "Working..."
                                  : "Download updates"
                            enabled: !systemUpdateManager.busy
                                     && systemUpdateManager.updates.length > 0
                            onClicked: systemUpdateManager.downloadUpdates()
                        }

                        Button {
                            text: systemUpdateManager.busy
                                  ? "Working..."
                                  : "Install updates"
                            enabled: !systemUpdateManager.busy
                                     && systemUpdateManager.updates.length > 0
                            onClicked: systemUpdateManager.installUpdates()
                        }
                    }
                }

                // ABOUT / SYSTEM INFORMATION
                ColumnLayout {
                    spacing: 14

                    Text {
                        text: "About Celestial"
                        color: "#F1ECFF"
                        font.pixelSize: 30
                        font.bold: true
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 300
                        radius: 16
                        color: "#452F555E"
                        border.width: 1
                        border.color: "#566EAA84"

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 18
                            spacing: 10

                            Image {
                                Layout.alignment: Qt.AlignHCenter
                                Layout.preferredWidth: 150
                                Layout.preferredHeight: 100
                                source: "qrc:/qt/qml/Celestial/assets/celestial-galaxy-emblem.png"
                                fillMode: Image.PreserveAspectFit
                                sourceSize: Qt.size(300, 200)
                            }
                            Text {
                                text: "Celestial OS 1.0"
                                color: "#F1ECFF"
                                font.pixelSize: 22
                                font.bold: true
                            }
                            Text {
                                text: "Native desktop for Raye Linux"
                                color: "#AAA5BD"
                                font.pixelSize: 13
                            }
                            Text {
                                text: systemMonitor.cpuModel
                                color: "#DCCBFF"
                                font.pixelSize: 12
                            }
                            Text {
                                text: String(systemMonitor.cpuLogicalCores)
                                      + " logical CPU cores"
                                color: "#AAA5BD"
                                font.pixelSize: 12
                            }
                            Text {
                                text: "Qt 6 native application"
                                color: "#93E7C4"
                                font.pixelSize: 12
                            }
                        }
                    }
                }
            }
        }
    }
    FolderDialog {
        id: securityScanDialog
        title: "Choose a folder to scan"
        onAccepted: securityScanner.scanPath(
            securityScanDialog.selectedFolder.toLocalFile()
        )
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
