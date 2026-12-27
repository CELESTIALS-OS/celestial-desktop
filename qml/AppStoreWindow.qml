import QtQuick
import QtQuick.Window
import QtQuick.Controls
import QtQuick.Dialogs
import QtQuick.Layouts

Window {
    id: appStoreWindow

    width: 1080
    height: 720
    minimumWidth: 860
    minimumHeight: 560
    visible: false
    title: "Celestial Package Installer"
    color: "#090710"

    property int currentPage: 0
    property url selectedPackage: ""
    property var selectedPackageInfo: ({})
    property string selectedPackageName: ""
    property bool removeConfirmationOpen: false
    property string selectedCategory: "All"

    function openDebPackage(packagePath) {
        selectedPackage = Qt.resolvedUrl(
            "file://" + encodeURIComponent(packagePath).replace(/%2F/g, "/")
        )
        selectedPackageInfo =
            packageInstaller.inspectPackage(selectedPackage)
        currentPage = 2
        appStoreWindow.show()
        appStoreWindow.raise()
        appStoreWindow.requestActivate()
    }

    function openInRayeStore(packagePath) {
        packageInstaller.openInRayeStore(
            Qt.resolvedUrl(
                "file://"
                + encodeURIComponent(packagePath).replace(/%2F/g, "/")
            )
        )
    }

    Component.onCompleted: packageInstaller.refreshInstalledApplications()

    FileDialog {
        id: localPackageDialog
        title: "Choose a Debian package"
        nameFilters: ["Debian packages (*.deb)"]
        fileMode: FileDialog.OpenFile

        onAccepted: {
            selectedPackage = selectedFile
            selectedPackageInfo =
                packageInstaller.inspectPackage(selectedFile)
            currentPage = 2
        }
    }

    Rectangle {
        anchors.fill: parent
        color: "#090710"

        Rectangle {
            anchors.fill: parent
            color: "#21152F"
            opacity: 0.32
        }

        RowLayout {
            anchors.fill: parent
            spacing: 0

            Rectangle {
                Layout.preferredWidth: 220
                Layout.fillHeight: true
                color: "#C91B1728"
                border.width: 1
                border.color: "#402D4A6A"

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 18
                    spacing: 10

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 9

                        Image {
                            Layout.preferredWidth: 48
                            Layout.preferredHeight: 34
                            source: "qrc:/qt/qml/Celestial/assets/celestial-galaxy-emblem.png"
                            fillMode: Image.PreserveAspectFit
                            sourceSize: Qt.size(96, 68)
                        }

                        Text {
                            text: "CELESTIAL"
                            color: "#F1ECFF"
                            font.pixelSize: 14
                            font.bold: true
                            font.letterSpacing: 1.2
                        }
                    }

                    Text {
                        text: "PACKAGE TOOLS"
                        color: "#81798F"
                        font.pixelSize: 10
                        font.bold: true
                        leftPadding: 8
                        topPadding: 12
                    }

                    Repeater {
                        model: ["Discover", "Installed", "Local .deb"]

                        delegate: Button {
                            required property string modelData
                            required property int index
                            Layout.fillWidth: true
                            Layout.preferredHeight: 42
                            text: modelData
                            onClicked: {
                                currentPage = index
                                if (index === 1)
                                    packageInstaller.refreshInstalledApplications()
                            }

                            background: Rectangle {
                                radius: 10
                                color: currentPage === index
                                       ? "#623F7AAB"
                                       : parent.hovered ? "#452F555E" : "transparent"
                                border.width: 1
                                border.color: currentPage === index
                                              ? "#93C6A9FF"
                                              : "transparent"
                            }

                            contentItem: Text {
                                text: parent.text
                                color: "#E6DFF2"
                                leftPadding: 12
                                verticalAlignment: Text.AlignVCenter
                            }
                        }
                    }

                    Item { Layout.fillHeight: true }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 76
                        radius: 14
                        color: "#452F555E"
                        border.width: 1
                        border.color: "#637EAA84"

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 10
                            spacing: 7

                            Text {
                                text: "Package management"
                                color: "#CFC7DF"
                                font.pixelSize: 10
                            }

                            Button {
                                text: "Open Raye Store"
                                Layout.fillWidth: true
                                Layout.preferredHeight: 34
                                onClicked: appLauncher.launchRayeStore()
                                background: Rectangle {
                                    radius: 9
                                    color: parent.down ? "#604681" : "#503D72"
                                    border.width: 1
                                    border.color: "#9A71B3D7"
                                }
                                contentItem: Text {
                                    text: parent.text
                                    color: "#F0EAFB"
                                    font.pixelSize: 11
                                    horizontalAlignment: Text.AlignHCenter
                                    verticalAlignment: Text.AlignVCenter
                                }
                            }

                        }
                    }

                    Text {
                        text: packageInstaller.busy
                              ? "Package operation in progress"
                              : "Raye Linux packages"
                        color: "#81798F"
                        font.pixelSize: 10
                        leftPadding: 8
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                color: "#CC100D1A"

                StackLayout {
                    anchors.fill: parent
                    anchors.margins: 24
                    currentIndex: appStoreWindow.currentPage

                    ColumnLayout {
                        spacing: 14

                        Text {
                            text: "Discover"
                            color: "#F1ECFF"
                            font.pixelSize: 30
                            font.bold: true
                        }

                        TextField {
                            id: appSearch
                            Layout.fillWidth: true
                            Layout.preferredHeight: 44
                            placeholderText: "Search Raye Linux applications"
                            color: "#F1ECFF"
                            placeholderTextColor: "#81798F"
                            background: Rectangle {
                                radius: 12
                                color: "#241A31"
                                border.width: 1
                                border.color: appSearch.activeFocus
                                              ? "#A1C6B2FF"
                                              : "#5D4A73"
                            }
                            onTextChanged:
                                packageInstaller.searchApplications(text)
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            Repeater {
                                model: ["All", "Utilities", "Development", "Media", "System"]

                                delegate: Button {
                                    required property string modelData
                                    text: modelData
                                    Layout.preferredHeight: 30
                                    onClicked: selectedCategory = modelData

                                    background: Rectangle {
                                        radius: 9
                                        color: selectedCategory === modelData
                                               ? "#623F7AAB"
                                               : "#30263D"
                                        border.width: 1
                                        border.color: selectedCategory === modelData
                                                      ? "#93C6A9FF"
                                                      : "#543C69"
                                    }

                                    contentItem: Text {
                                        text: parent.text
                                        color: "#E6DFF2"
                                        font.pixelSize: 10
                                        horizontalAlignment: Text.AlignHCenter
                                        verticalAlignment: Text.AlignVCenter
                                    }
                                }
                            }
                        }

                        ListView {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            clip: true
                            spacing: 8
                            model: packageInstaller.searchResults

                            delegate: Rectangle {
                                required property var modelData
                                width: ListView.view.width
                                height: 72
                                radius: 14
                                color: appSearchMouse.containsMouse
                                       ? "#4D3A655C"
                                       : "#452F555E"
                                border.width: 1
                                border.color: "#566EAA84"

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.margins: 14
                                    spacing: 12

                                    Rectangle {
                                        width: 42
                                        height: 42
                                        radius: 13
                                        color: "#553B6F99"
                                        Text {
                                            anchors.centerIn: parent
                                            text: "⇩"
                                            color: "#CDBDFF"
                                            font.pixelSize: 18
                                        }
                                    }

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 3
                                        Text {
                                            text: modelData.name
                                            color: "#F1ECFF"
                                            font.pixelSize: 14
                                            font.bold: true
                                        }
                                        Text {
                                            text: modelData.summary
                                            color: "#AAA5BD"
                                            font.pixelSize: 11
                                            elide: Text.ElideRight
                                        }
                                    }
                                }

                                MouseArea {
                                    id: appSearchMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                }
                            }

                            Text {
                                anchors.centerIn: parent
                                visible: appSearch.text.length === 0
                                         || packageInstaller.searchResults.length === 0
                                text: appSearch.text.length === 0
                                      ? "Search the Raye Linux package catalog"
                                      : "No matching packages"
                                color: "#81798F"
                            }
                        }
                    }

                    ColumnLayout {
                        spacing: 14

                        Text {
                            text: "Installed"
                            color: "#F1ECFF"
                            font.pixelSize: 30
                            font.bold: true
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            Text {
                                text: String(packageInstaller.installedApplications.length)
                                      + " installed packages"
                                color: "#AAA5BD"
                                font.pixelSize: 12
                            }
                            Item { Layout.fillWidth: true }
                            Button {
                                text: "Refresh"
                                enabled: !packageInstaller.busy
                                onClicked:
                                    packageInstaller.refreshInstalledApplications()
                            }
                        }

                        ListView {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            clip: true
                            spacing: 8
                            model: packageInstaller.installedApplications

                            delegate: Rectangle {
                                required property var modelData
                                width: ListView.view.width
                                height: 82
                                radius: 14
                                color: "#452F555E"
                                border.width: 1
                                border.color: "#566EAA84"

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.margins: 14
                                    spacing: 12

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 3
                                        Text {
                                            text: modelData.name
                                            color: "#F1ECFF"
                                            font.pixelSize: 14
                                            font.bold: true
                                        }
                                        Text {
                                            text: modelData.summary
                                            color: "#AAA5BD"
                                            font.pixelSize: 10
                                            elide: Text.ElideRight
                                        }
                                    }

                                    Text {
                                        text: modelData.version
                                        color: "#93E7C4"
                                        font.pixelSize: 10
                                    }

                                    Button {
                                        text: "Remove"
                                        enabled: !packageInstaller.busy
                                        onClicked: {
                                            selectedPackageName = modelData.name
                                            removeConfirmationOpen = true
                                        }
                                    }
                                }
                            }
                        }
                    }

                    ColumnLayout {
                        spacing: 14

                        Text {
                            text: "Install a Local Package"
                            color: "#F1ECFF"
                            font.pixelSize: 30
                            font.bold: true
                        }

                        Text {
                            text: "Choose a trusted .deb package. Installation requires explicit confirmation and administrator authorization."
                            color: "#AAA5BD"
                            wrapMode: Text.WordWrap
                            Layout.fillWidth: true
                        }

                        Button {
                            text: "Choose .deb Package"
                            enabled: !packageInstaller.busy
                            onClicked: localPackageDialog.open()
                        }

                        Rectangle {
                            visible: selectedPackageInfo.success === true
                            Layout.fillWidth: true
                            Layout.preferredHeight: 150
                            radius: 16
                            color: "#452F555E"
                            border.width: 1
                            border.color: "#566EAA84"

                            ColumnLayout {
                                anchors.fill: parent
                                anchors.margins: 16
                                spacing: 8
                                Text {
                                    text: "Package Information"
                                    color: "#DCCBFF"
                                    font.pixelSize: 16
                                    font.bold: true
                                }
                                Text {
                                    text: "Name: " + (selectedPackageInfo.package || "")
                                    color: "#F1ECFF"
                                }
                                Text {
                                    text: "Version: " + (selectedPackageInfo.version || "")
                                    color: "#F1ECFF"
                                }
                                Text {
                                    text: "Architecture: " + (selectedPackageInfo.architecture || "")
                                    color: "#F1ECFF"
                                }
                            }
                        }

                        Text {
                            text: selectedPackageInfo.success === false
                                  ? (selectedPackageInfo.error || "Package could not be inspected.")
                                  : packageInstaller.output
                            color: "#CDBDFF"
                            wrapMode: Text.WordWrap
                            Layout.fillWidth: true
                        }

                        Item { Layout.fillHeight: true }

                        Button {
                            text: packageInstaller.busy
                                  ? "Installing..."
                                  : "Confirm and Install"
                            enabled: selectedPackageInfo.success === true
                                     && !packageInstaller.busy
                            onClicked:
                                packageInstaller.openInRayeStore(selectedPackage)
                        }

                        ProgressBar {
                            Layout.fillWidth: true
                            indeterminate: packageInstaller.busy
                            visible: packageInstaller.busy
                        }
                    }
                }
            }
        }
    }

    Rectangle {
        visible: removeConfirmationOpen
        width: 420
        height: 190
        radius: 20
        anchors.centerIn: parent
        color: "#EE211A33"
        border.width: 1
        border.color: "#AFA26785"
        z: 200

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 22
            spacing: 14

            Text {
                text: "Remove " + selectedPackageName + "?"
                color: "#F1ECFF"
                font.pixelSize: 18
                font.bold: true
            }
            Text {
                text: "Removal requires administrator authorization."
                color: "#CFC7DF"
                wrapMode: Text.WordWrap
            }
            RowLayout {
                Layout.fillWidth: true
                Item { Layout.fillWidth: true }
                Button {
                    text: "Cancel"
                    onClicked: removeConfirmationOpen = false
                }
                Button {
                    text: "Remove"
                    onClicked: {
                        removeConfirmationOpen = false
                        packageInstaller.removePackage(selectedPackageName)
                    }
                }
            }
        }
    }
}
