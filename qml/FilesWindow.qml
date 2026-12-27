import QtQuick
import QtQuick.Window
import QtQuick.Controls
import QtQuick.Layouts

Window {
    id: filesWindow

    width: 1040
    height: 680
    minimumWidth: 820
    minimumHeight: 560
    visible: false
    title: "Celestial Files"
    color: "#090710"

    property string selectedPath: ""
    property string selectedName: ""
    property bool selectedIsDir: false
    property bool listViewMode: false
    property var selectedProperties: ({})
    property bool renameOpen: false
    property bool deleteOpen: false
    property bool propertiesOpen: false

    function openEntry(entry) {
        if (entry.isDir)
            fileManager.navigateTo(entry.path)
        else
            fileManager.openPath(entry.path)
    }

    function displayBreadcrumb() {
        var parts = fileManager.currentPath.split("/")
        var path = ""
        var result = []

        for (var i = 0; i < parts.length; i++) {
            if (parts[i].length === 0)
                continue
            path += "/" + parts[i]
            result.push({ name: parts[i], path: path })
        }

        if (result.length === 0)
            result.push({ name: "/", path: "/" })

        return result
    }

    Connections {
        target: fileManager
        function onErrorOccurred(message) {
            statusText.text = message
        }
        function onOperationFinished(message) {
            statusText.text = message
        }
    }

    Rectangle {
        anchors.fill: parent
        color: "#0B0913"

        Rectangle {
            anchors.fill: parent
            color: "#21152F"
            opacity: 0.38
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

                        Rectangle {
                            width: 38
                            height: 38
                            radius: 12
                            color: "#553B6F99"
                            border.width: 1
                            border.color: "#8AC7A4D8"

                            Text {
                                anchors.centerIn: parent
                                text: "▣"
                                color: "#BFEFD8"
                                font.pixelSize: 18
                                font.bold: true
                            }
                        }

                        Text {
                            text: "CELESTIAL"
                            color: "#F1ECFF"
                            font.pixelSize: 16
                            font.bold: true
                            font.letterSpacing: 1
                        }
                    }

                    Text {
                        text: "LIBRARY"
                        color: "#81798F"
                        font.pixelSize: 10
                        font.bold: true
                        leftPadding: 8
                        topPadding: 12
                    }

                    Repeater {
                        model: [
                            { name: "Home", icon: "⌂", path: fileManager.location("home") },
                            { name: "Desktop", icon: "▦", path: fileManager.location("desktop") },
                            { name: "Documents", icon: "▤", path: fileManager.location("documents") },
                            { name: "Downloads", icon: "↓", path: fileManager.location("download") },
                            { name: "Pictures", icon: "◫", path: fileManager.location("pictures") },
                            { name: "Music", icon: "♫", path: fileManager.location("music") },
                            { name: "Videos", icon: "▶", path: fileManager.location("movies") }
                        ]

                        delegate: Button {
                            required property var modelData
                            Layout.fillWidth: true
                            Layout.preferredHeight: 38
                            text: modelData.name
                            onClicked: fileManager.navigateTo(modelData.path)

                            background: Rectangle {
                                radius: 10
                                color: fileManager.currentPath === modelData.path
                                       ? "#623F7AAB"
                                       : parent.hovered ? "#452F555E" : "transparent"
                                border.width: 1
                                border.color: fileManager.currentPath === modelData.path
                                              ? "#8BC7A4D8"
                                              : "transparent"
                            }

                            contentItem: RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 10
                                spacing: 10

                                Text {
                                    text: modelData.icon
                                    color: "#CDBDFF"
                                    font.pixelSize: 14
                                    Layout.preferredWidth: 18
                                }

                                Text {
                                    text: modelData.name
                                    color: "#E6DFF2"
                                    font.pixelSize: 12
                                }
                            }
                        }
                    }

                    Item { Layout.fillHeight: true }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 74
                        radius: 14
                        color: "#452F555E"
                        border.width: 1
                        border.color: "#637EAA84"

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 12
                            spacing: 6

                            Text {
                                text: "Storage"
                                color: "#BFB7D3"
                                font.pixelSize: 11
                                font.bold: true
                            }

                            Rectangle {
                                Layout.fillWidth: true
                                height: 7
                                radius: 3
                                color: "#302C46"

                                Rectangle {
                                    width: parent.width
                                           * (fileManager.storage.totalBytes > 0
                                              ? (fileManager.storage.usedBytes
                                                 / fileManager.storage.totalBytes)
                                              : 0)
                                    height: parent.height
                                    radius: parent.radius
                                    color: "#93E7C4"
                                }
                            }

                            Text {
                                text: (fileManager.storage.availableBytes > 0
                                       ? formatBytes(fileManager.storage.availableBytes)
                                       : "Unavailable")
                                      + " available"
                                color: "#AAA4BC"
                                font.pixelSize: 10
                            }
                        }
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                color: "#CC100D1A"

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 18
                    spacing: 12

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 10

                        Button {
                            text: "‹"
                            Layout.preferredWidth: 34
                            Layout.preferredHeight: 34
                            onClicked: fileManager.navigateUp()
                            background: Rectangle {
                                radius: 10
                                color: parent.down ? "#604681" : "#403057"
                                border.width: 1
                                border.color: "#74624E96"
                            }
                            contentItem: Text {
                                text: parent.text
                                color: "#D9C7FF"
                                font.pixelSize: 20
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 4

                            Repeater {
                                model: displayBreadcrumb()

                                delegate: RowLayout {
                                    required property var modelData
                                    required property int index

                                    Button {
                                        text: modelData.name
                                        onClicked: fileManager.navigateTo(modelData.path)
                                        background: Item {}
                                        contentItem: Text {
                                            text: parent.text
                                            color: "#CFC7DF"
                                            font.pixelSize: 12
                                        }
                                    }

                                    Text {
                                        visible: index < displayBreadcrumb().length - 1
                                        text: "/"
                                        color: "#706A7E"
                                    }
                                }
                            }
                        }

                        TextField {
                            id: searchField
                            Layout.preferredWidth: 220
                            Layout.preferredHeight: 34
                            placeholderText: "Search in folder"
                            color: "#F1ECFF"
                            placeholderTextColor: "#888196"
                            onTextChanged: fileManager.search(text)
                            background: Rectangle {
                                radius: 10
                                color: "#2D243A"
                                border.width: 1
                                border.color: searchField.activeFocus
                                              ? "#A1C6B2FF"
                                              : "#5D4A73"
                            }
                        }

                        Button {
                            text: listViewMode ? "▦" : "≡"
                            Layout.preferredWidth: 36
                            Layout.preferredHeight: 34
                            onClicked: listViewMode = !listViewMode
                            background: Rectangle {
                                radius: 10
                                color: parent.down ? "#604681" : "#403057"
                                border.width: 1
                                border.color: "#74624E96"
                            }
                            contentItem: Text {
                                text: parent.text
                                color: "#D9C7FF"
                                font.pixelSize: 16
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        radius: 16
                        color: "#E91A1428"
                        border.width: 1
                        border.color: "#4C5E3C72"
                        clip: true

                        StackLayout {
                            anchors.fill: parent
                            anchors.margins: 10
                            currentIndex: listViewMode ? 1 : 0

                            GridView {
                                id: gridView
                                clip: true
                                cellWidth: 150
                                cellHeight: 138
                                model: fileManager.entries

                                Column {
                                    anchors.centerIn: parent
                                    spacing: 10
                                    visible: fileManager.entries.length === 0

                                    Rectangle {
                                        width: 58
                                        height: 58
                                        radius: 18
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        color: "#553B6F99"
                                        border.width: 1
                                        border.color: "#93C6A9FF"

                                        Text {
                                            anchors.centerIn: parent
                                            text: "▣"
                                            color: "#93E7C4"
                                            font.pixelSize: 26
                                        }
                                    }

                                    Text {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        text: searchField.text.length > 0
                                              ? "No matching files"
                                              : "This folder is empty"
                                        color: "#AAA5BD"
                                        font.pixelSize: 12
                                    }
                                }

                                delegate: Rectangle {
                                    required property var modelData
                                    width: 138
                                    height: 126
                                    radius: 14
                                    color: selectedPath === modelData.path
                                           ? "#654C7F9C"
                                           : gridMouse.containsMouse
                                             ? "#4D3A655C"
                                             : "#32283F"
                                    border.width: 1
                                    border.color: selectedPath === modelData.path
                                                  ? "#A1C6B2FF"
                                                  : "#493755"

                                    Behavior on color { ColorAnimation { duration: 150 } }
                                    Behavior on border.color { ColorAnimation { duration: 150 } }

                                    ColumnLayout {
                                        anchors.fill: parent
                                        anchors.margins: 12
                                        spacing: 7

                                        Text {
                                            Layout.alignment: Qt.AlignHCenter
                                            text: modelData.isDir ? "▣" : "□"
                                            color: modelData.isDir ? "#93E7C4" : "#CDBDFF"
                                            font.pixelSize: 34
                                        }

                                        Text {
                                            Layout.fillWidth: true
                                            text: modelData.name
                                            color: "#F0EBFA"
                                            font.pixelSize: 12
                                            font.bold: true
                                            horizontalAlignment: Text.AlignHCenter
                                            elide: Text.ElideRight
                                        }

                                        Text {
                                            Layout.alignment: Qt.AlignHCenter
                                            text: modelData.sizeText
                                            color: "#91899F"
                                            font.pixelSize: 10
                                        }
                                    }

                                    MouseArea {
                                        id: gridMouse
                                        anchors.fill: parent
                                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                                        hoverEnabled: true
                                        onClicked: (mouse) => {
                                            selectedPath = modelData.path
                                            selectedName = modelData.name
                                            selectedIsDir = modelData.isDir
                                            if (mouse.button === Qt.RightButton)
                                                fileContextMenu.popup()
                                            else if (mouse.button === Qt.LeftButton)
                                                selectedPath = modelData.path
                                        }
                                        onDoubleClicked: openEntry(modelData)
                                    }
                                }
                            }

                            ListView {
                                id: listView
                                clip: true
                                spacing: 3
                                model: fileManager.entries

                                header: RowLayout {
                                    width: listView.width
                                    height: 32

                                    Text { text: "NAME"; color: "#81798F"; font.pixelSize: 10; Layout.fillWidth: true }
                                    Text { text: "SIZE"; color: "#81798F"; font.pixelSize: 10; Layout.preferredWidth: 100 }
                                    Text { text: "MODIFIED"; color: "#81798F"; font.pixelSize: 10; Layout.preferredWidth: 170 }
                                }

                                delegate: Rectangle {
                                    required property var modelData
                                    width: listView.width
                                    height: 44
                                    radius: 8
                                    color: selectedPath === modelData.path
                                           ? "#654C7F9C"
                                           : listMouse.containsMouse ? "#3D3150" : "transparent"

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: 10
                                        anchors.rightMargin: 10

                                        Text {
                                            text: (modelData.isDir ? "▣ " : "□ ") + modelData.name
                                            color: "#EFEAF8"
                                            font.pixelSize: 12
                                            Layout.fillWidth: true
                                            elide: Text.ElideRight
                                        }
                                        Text {
                                            text: modelData.sizeText
                                            color: "#AAA3BC"
                                            font.pixelSize: 11
                                            Layout.preferredWidth: 100
                                        }
                                        Text {
                                            text: modelData.modified
                                            color: "#AAA3BC"
                                            font.pixelSize: 11
                                            Layout.preferredWidth: 170
                                        }
                                    }

                                    MouseArea {
                                        id: listMouse
                                        anchors.fill: parent
                                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                                        hoverEnabled: true
                                        onClicked: (mouse) => {
                                            selectedPath = modelData.path
                                            selectedName = modelData.name
                                            selectedIsDir = modelData.isDir
                                            if (mouse.button === Qt.RightButton)
                                                fileContextMenu.popup()
                                        }
                                        onDoubleClicked: openEntry(modelData)
                                    }
                                }

                                Text {
                                    anchors.centerIn: parent
                                    visible: fileManager.entries.length === 0
                                    text: searchField.text.length > 0
                                          ? "No matching files"
                                          : "This folder is empty"
                                    color: "#91899F"
                                }
                            }
                        }
                    }

                    Text {
                        id: statusText
                        Layout.fillWidth: true
                        text: String(fileManager.entries.length) + " items"
                        color: "#81798F"
                        font.pixelSize: 10
                    }
                }
            }
        }
    }

    Menu {
        id: fileContextMenu

        MenuItem {
            text: "Open"
            enabled: selectedPath !== ""
            onTriggered: {
                if (selectedIsDir)
                    fileManager.navigateTo(selectedPath)
                else
                    fileManager.openPath(selectedPath)
            }
        }
        MenuItem {
            text: "Copy"
            enabled: selectedPath !== ""
            onTriggered: fileManager.copyPaths([selectedPath])
        }
        MenuItem {
            text: "Cut"
            enabled: selectedPath !== ""
            onTriggered: fileManager.cutPaths([selectedPath])
        }
        MenuItem {
            text: "Paste"
            onTriggered: fileManager.paste()
        }
        MenuSeparator {}
        MenuItem {
            text: "Rename"
            enabled: selectedPath !== ""
            onTriggered: {
                renameField.text = selectedName
                renameOpen = true
            }
        }
        MenuItem {
            text: "Properties"
            enabled: selectedPath !== ""
            onTriggered: {
                selectedProperties = fileManager.properties(selectedPath)
                propertiesOpen = true
            }
        }
        MenuItem {
            text: "Delete"
            enabled: selectedPath !== ""
            onTriggered: deleteOpen = true
        }
    }

    Rectangle {
        visible: renameOpen
        width: 390
        height: 180
        radius: 20
        anchors.centerIn: parent
        color: "#EE211A33"
        border.width: 1
        border.color: "#93C6A9FF"
        z: 200

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 22
            spacing: 14

            Text { text: "Rename item"; color: "#F1ECFF"; font.pixelSize: 18; font.bold: true }
            TextField {
                id: renameField
                Layout.fillWidth: true
                Layout.preferredHeight: 40
                color: "#F1ECFF"
                background: Rectangle {
                    radius: 10
                    color: "#30253F"
                    border.width: 1
                    border.color: renameField.activeFocus ? "#A1C6B2FF" : "#5D4A73"
                }
            }
            RowLayout {
                Layout.fillWidth: true
                Item { Layout.fillWidth: true }
                Button {
                    text: "Cancel"
                    onClicked: renameOpen = false
                }
                Button {
                    text: "Rename"
                    onClicked: {
                        if (fileManager.renamePath(selectedPath, renameField.text))
                            renameOpen = false
                    }
                }
            }
        }
    }

    Rectangle {
        visible: deleteOpen
        width: 390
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

            Text { text: "Delete item?"; color: "#F1ECFF"; font.pixelSize: 18; font.bold: true }
            Text {
                text: "\"" + selectedName + "\" will be permanently deleted."
                color: "#CFC7DF"
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }
            RowLayout {
                Layout.fillWidth: true
                Item { Layout.fillWidth: true }
                Button { text: "Cancel"; onClicked: deleteOpen = false }
                Button {
                    text: "Delete"
                    onClicked: {
                        fileManager.deletePaths([selectedPath])
                        deleteOpen = false
                    }
                }
            }
        }
    }

    Rectangle {
        visible: propertiesOpen
        width: 420
        height: 330
        radius: 20
        anchors.centerIn: parent
        color: "#EE211A33"
        border.width: 1
        border.color: "#93C6A9FF"
        z: 200

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 22
            spacing: 12

            Text { text: "Properties"; color: "#F1ECFF"; font.pixelSize: 18; font.bold: true }

            Repeater {
                model: [
                    { label: "Name", value: selectedProperties.name || "" },
                    { label: "Location", value: selectedProperties.location || "" },
                    { label: "Type", value: selectedProperties.type || "" },
                    { label: "Size", value: selectedProperties.size || "" },
                    { label: "Modified", value: selectedProperties.modified || "" }
                ]
                delegate: ColumnLayout {
                    required property var modelData
                    Layout.fillWidth: true
                    Text { text: modelData.label; color: "#91899F"; font.pixelSize: 10 }
                    Text {
                        text: modelData.value
                        color: "#EDE7F6"
                        font.pixelSize: 12
                        wrapMode: Text.Wrap
                        Layout.fillWidth: true
                    }
                }
            }

            Item { Layout.fillHeight: true }
            RowLayout {
                Layout.fillWidth: true
                Item { Layout.fillWidth: true }
                Button { text: "Close"; onClicked: propertiesOpen = false }
            }
        }
    }

    function formatBytes(bytes) {
        var value = Number(bytes)
        if (!isFinite(value) || value < 0)
            return "Unavailable"
        var units = ["B", "KB", "MB", "GB", "TB"]
        var unit = 0
        while (value >= 1024 && unit < units.length - 1) {
            value /= 1024
            unit++
        }
        return value.toFixed(unit === 0 ? 0 : 1) + " " + units[unit]
    }
}
