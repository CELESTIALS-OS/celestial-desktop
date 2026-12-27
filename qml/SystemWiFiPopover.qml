import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Rectangle {
    id: panel

    property bool open: false
    property var selectedNetwork: ({})
    property bool passwordDialogOpen: false
    property bool passwordVisible: false

    signal closed()

    visible: open
    width: Math.min(400, Math.max(380, parent.width - 24))
    height: Math.min(520, Math.max(430, parent.height - 90))
    radius: 20
    color: "#F0181028"
    border.width: 1
    border.color: "#736B55A8"
    z: 110

    opacity: open ? 1 : 0
    scale: open ? 1 : 0.96

    Behavior on opacity { NumberAnimation { duration: 180 } }
    Behavior on scale {
        NumberAnimation {
            duration: 180
            easing.type: Easing.OutCubic
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 14
        spacing: 8

        RowLayout {
            Layout.fillWidth: true

            Image {
                source: "qrc:/qt/qml/Celestial/qml/icons/celestial-wifi.svg"
                Layout.preferredWidth: 28
                Layout.preferredHeight: 28
                fillMode: Image.PreserveAspectFit
            }

            Text {
                text: "Wi-Fi"
                color: "#F1ECFF"
                font.pixelSize: 18
                font.bold: true
            }

            Item { Layout.fillWidth: true }

            Switch {
                checked: wifiManager.wifiEnabled
                enabled: !wifiManager.wifiBusy
                onToggled: wifiManager.setWifiEnabled(checked)
            }
            Button {
                text: "×"
                Layout.preferredWidth: 30
                Layout.preferredHeight: 30
                onClicked: panel.closed()
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 62
            radius: 14
            color: wifiManager.connectedNetwork.length > 0
                   ? "#543D695E"
                   : "#452F555E"
            border.width: 1
            border.color: wifiManager.connectedNetwork.length > 0
                          ? "#8C9AE7C4"
                          : "#566EAA84"

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 10
                spacing: 2

                Text {
                    text: wifiManager.wifiBusy
                          ? (wifiManager.disconnecting
                             ? "Disconnecting…"
                             : wifiManager.connecting
                               ? "Connecting…"
                               : "Applying Wi-Fi state…")
                          : wifiManager.connectedNetwork.length > 0
                            ? wifiManager.connectedNetwork
                            : "Not connected"
                    color: "#F1ECFF"
                    font.pixelSize: 15
                    font.bold: true
                    elide: Text.ElideRight
                }

                Text {
                    text: wifiManager.wifiBusy
                          ? "Please wait"
                          : wifiManager.connectedNetwork.length > 0
                            ? "Connected"
                            : wifiManager.wifiEnabled
                              ? "Ready"
                              : "Wi-Fi disabled"
                    color: wifiManager.connectedNetwork.length > 0
                           || wifiManager.wifiEnabled
                           ? "#93E7C4"
                           : "#AAA5BD"
                    font.pixelSize: 11
                }
            }
        }

        RowLayout {
            visible: wifiManager.connectedNetwork.length > 0
            Layout.fillWidth: true

            Item { Layout.fillWidth: true }

            Button {
                text: wifiManager.disconnecting
                      ? "Disconnecting…"
                      : "Disconnect"
                enabled: !wifiManager.wifiBusy
                onClicked: wifiManager.disconnectFromNetwork()
            }
        }

        Rectangle {
            visible: wifiManager.lastError.length > 0
            Layout.fillWidth: true
            Layout.preferredHeight: 42
            radius: 10
            color: "#55344F"
            border.width: 1
            border.color: "#A26685"

            Text {
                anchors.fill: parent
                anchors.margins: 8
                text: wifiManager.lastError
                color: "#F3DDED"
                font.pixelSize: 10
                elide: Text.ElideRight
            }
        }

        RowLayout {
            Layout.fillWidth: true

            Text {
                text: "Available networks"
                color: "#CFC7DF"
                font.pixelSize: 12
                font.bold: true
            }

            Item { Layout.fillWidth: true }

            Button {
                text: wifiManager.wifiSearching
                      ? "Searching…"
                      : "Refresh"
                enabled: wifiManager.wifiEnabled
                         && !wifiManager.wifiBusy
                onClicked: wifiManager.startDiscovery()
            }
        }

        ListView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: 6
            model: wifiManager.availableNetworks

            delegate: Rectangle {
                id: networkRow
                required property var modelData

                width: ListView.view.width
                height: 56
                radius: 12
                color: modelData.connected
                       ? "#543D695E"
                       : "#452F555E"
                border.width: 1
                border.color: modelData.connected
                              ? "#8C9AE7C4"
                              : "#566EAA84"

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 10

                    Item {
                        Layout.preferredWidth: 22
                        Layout.preferredHeight: 20
                        Row {
                            anchors.bottom: parent.bottom
                            spacing: 2
                            Repeater {
                                model: 4
                                delegate: Rectangle {
                                    required property int index
                                    width: 3
                                    height: 5 + index * 4
                                    color: index * 25 < networkRow.modelData.strength
                                           ? networkRow.modelData.connected
                                             ? "#93E7C4" : "#CDBDFF"
                                           : "#665C506F"
                                }
                            }
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2

                        Text {
                            text: modelData.name
                            color: "#F1ECFF"
                            font.pixelSize: 12
                            font.bold: true
                            elide: Text.ElideRight
                        }

                        Text {
                            text: modelData.security
                                  + " · "
                                  + modelData.strength
                                  + "% signal"
                            color: "#AAA5BD"
                            font.pixelSize: 10
                        }
                    }

                    Text {
                        text: "›"
                        color: "#CDBDFF"
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    onClicked: {
                        selectedNetwork = modelData
                        if (modelData.requiresPassword)
                            passwordDialogOpen = true
                        else
                            wifiManager.connectToNetwork(
                                modelData.name,
                                ""
                            )
                    }
                }
            }

            Text {
                anchors.centerIn: parent
                visible: wifiManager.availableNetworks.length === 0
                text: wifiManager.wifiEnabled
                      ? "No networks found"
                      : "Wi-Fi is disabled"
                color: "#AAA5BD"
                font.pixelSize: 12
            }
        }

    }

    Rectangle {
        visible: passwordDialogOpen
        anchors.fill: parent
        radius: 20
        color: "#F0181028"
        z: 200

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 22
            spacing: 12

            Text {
                text: "Connect to " + (selectedNetwork.name || "")
                color: "#F1ECFF"
                font.pixelSize: 18
                font.bold: true
                elide: Text.ElideRight
                Layout.fillWidth: true
            }

            Text {
                text: "Enter the network password"
                color: "#AAA5BD"
                font.pixelSize: 12
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 44
                radius: 12
                color: "#251C35"
                border.width: 1
                border.color: passwordField.activeFocus
                              ? "#A1C6B2FF"
                              : "#5D4A73"

                TextField {
                    id: passwordField
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 44
                    placeholderText: "Password"
                    echoMode: passwordVisible
                              ? TextInput.Normal
                              : TextInput.Password
                    color: "#F1ECFF"
                    placeholderTextColor: "#81798F"
                    background: Item {}

                    Keys.onReturnPressed: {
                        if (text.length > 0)
                            wifiManager.connectToNetwork(
                                selectedNetwork.name,
                                text
                            )
                    }
                }

                Button {
                    anchors.right: parent.right
                    anchors.rightMargin: 6
                    anchors.verticalCenter: parent.verticalCenter
                    width: 34
                    height: 34
                    text: passwordVisible ? "◉" : "●"
                    onClicked: passwordVisible = !passwordVisible
                }
            }

            Text {
                visible: wifiManager.lastError.length > 0
                text: wifiManager.lastError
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
                    onClicked: {
                        passwordField.text = ""
                        passwordVisible = false
                        passwordDialogOpen = false
                    }
                }

                Button {
                    text: wifiManager.connecting
                          ? "Connecting…"
                          : "Connect"
                    enabled: !wifiManager.wifiBusy
                             && passwordField.text.length > 0
                    onClicked: wifiManager.connectToNetwork(
                        selectedNetwork.name,
                        passwordField.text
                    )
                }
            }
        }
    }
}
