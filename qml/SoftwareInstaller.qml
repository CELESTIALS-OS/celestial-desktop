import QtQuick
import QtQuick.Window
import QtQuick.Controls
import QtQuick.Controls.Basic as Basic
import QtQuick.Dialogs
import QtQuick.Layouts

Window {
    id: installerWindow

    width: 680
    height: 580
    minimumWidth: 600
    minimumHeight: 500

    visible: false
    title: "Celestial Software Installer"
    color: "#0B0F1A"

    property url selectedPackage: ""
    property var packageInfo: ({})

    property string statusMessage: "Select a Debian package to begin."

    FileDialog {
        id: packageDialog

        title: "Select a Debian package"
        nameFilters: ["Debian packages (*.deb)"]
        fileMode: FileDialog.OpenFile

        onAccepted: {
            installerWindow.selectedPackage = selectedFile

            installerWindow.packageInfo =
                packageInstaller.inspectPackage(selectedFile)

            if (installerWindow.packageInfo.success) {
                installerWindow.statusMessage =
                    "Package inspected successfully."
            } else {
                installerWindow.statusMessage =
                    installerWindow.packageInfo.error
            }
        }
    }

    Dialog {
        id: confirmationDialog

        title: "Confirm Installation"
        modal: true
        anchors.centerIn: parent

        standardButtons: Dialog.Yes | Dialog.Cancel

        Label {
            width: 300
            wrapMode: Text.WordWrap
            text: "Installing software gives its package scripts administrator privileges. Only continue if you trust this package."
        }

        onAccepted: {
            packageInstaller.installPackage(
                installerWindow.selectedPackage
            )
        }
    }

    Connections {
        target: packageInstaller

        function onInstallationFinished(success, message) {
            installerWindow.statusMessage = message
        }
    }

    Rectangle {
        anchors.fill: parent
        color: "#0B0F1A"

        Rectangle {
            anchors.fill: parent
            color: "#17152B"
            opacity: 0.45
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 28
            spacing: 18

            RowLayout {
                Layout.fillWidth: true

                ColumnLayout {
                    spacing: 4

                    Text {
                        text: "✦ CELESTIAL"
                        color: "#DCCBFF"
                        font.bold: true
                        font.pixelSize: 13
                        font.letterSpacing: 2
                    }

                    Text {
                        text: "Software Installer"
                        color: "white"
                        font.bold: true
                        font.pixelSize: 25
                    }
                }

                Item {
                    Layout.fillWidth: true
                }

                Button {
                    text: "Close"
                    onClicked: installerWindow.close()
                }
            }

            Rectangle {
                Layout.fillWidth: true
                height: 1
                color: "#40505A75"
            }

            Text {
                text: "Install offline Debian packages"
                color: "#E6DFFF"
                font.pixelSize: 17
                font.bold: true
            }

            Text {
                text: "Choose a .deb package from your computer. Celestial will inspect its details before installation."
                color: "#BDB8D0"
                font.pixelSize: 13
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }

            Button {
                text: "Choose .deb Package"
                enabled: !packageInstaller.busy
                onClicked: packageDialog.open()
            }

            Rectangle {
                Layout.fillWidth: true
                radius: 16
                color: "#252339"
                border.color: "#665783"
                border.width: 1
                visible: installerWindow.packageInfo.success === true

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 18
                    spacing: 12

                    Text {
                        text: "Package Information"
                        color: "#DCCBFF"
                        font.bold: true
                        font.pixelSize: 16
                    }

                    Text {
                        text: "Name: " + (installerWindow.packageInfo["package"] || "")
                        color: "white"
                    }

                    Text {
                        text: "Version: " + (installerWindow.packageInfo["version"] || "")
                        color: "white"
                    }

                    Text {
                        text: "Architecture: " + (installerWindow.packageInfo["architecture"] || "")
                        color: "white"
                    }
                }
            }

            Text {
                text: installerWindow.statusMessage
                color: "#DCCBFF"
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }

            Button {
                text: packageInstaller.busy
                      ? "Installing..."
                      : "Install Package"

                enabled: installerWindow.packageInfo.success === true
                         && !packageInstaller.busy

                onClicked: confirmationDialog.open()
            }

            ProgressBar {
                Layout.fillWidth: true
                indeterminate: packageInstaller.busy
                visible: packageInstaller.busy
            }

            Text {
                text: "Installation Output"
                color: "#DCCBFF"
                font.bold: true
            }

            ScrollView {
                Layout.fillWidth: true
                Layout.fillHeight: true

                Basic.TextArea {
                    readOnly: true
                    text: packageInstaller.output
                    color: "#D9D4E8"
                    wrapMode: TextEdit.Wrap
                    background: Rectangle {
                        color: "#171827"
                        radius: 10
                    }
                }
            }
        }
    }
}
