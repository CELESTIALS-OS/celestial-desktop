
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ApplicationWindow {
    id: window

    property string selectedApp: "None"
    property string selectedWifiSSID: ""
    property bool wifiMenuOpen: false
    property bool bluetoothMenuOpen: false
    property bool allAppsOpen: false
    property string allAppsSearch: ""
    property string allAppsCategory: "All"

    function allAppsModel() {
        var apps = [
            { name: "Files", icon: "▣", subtitle: "File Manager", category: "System" },
            { name: "Browser", icon: "◉", subtitle: "Web Browser", category: "Internet" },
            { name: "Firefox", icon: "◆", subtitle: "Firefox", category: "Internet" },
            { name: "Terminal", icon: ">_", subtitle: "Konsole", category: "System" },
            { name: "Settings", icon: "⚙", subtitle: "Settings", category: "System" },
            { name: "Activity Monitor", icon: "▥", subtitle: "Task Manager", category: "System" },
            { name: "App Store", icon: "⇩", subtitle: "Raye Store", category: "System" }
        ]
        var query = allAppsSearch.trim().toLowerCase()
        var filtered = []

        for (var i = 0; i < apps.length; i++) {
            var matchesCategory =
                allAppsCategory === "All"
                || apps[i].category === allAppsCategory
            var matchesSearch =
                query.length === 0
                || apps[i].name.toLowerCase().includes(query)
                || apps[i].subtitle.toLowerCase().includes(query)

            if (matchesCategory && matchesSearch)
                filtered.push(apps[i])
        }

        return filtered
    }

    function launchFromMenu(appName) {
        if (appName === "App Store") {
            if (appLauncher.launchRayeStore())
                window.selectedApp = "App Store"
            else
                window.selectedApp = "App Store failed to launch"
            return
        }
        if (appName === "Files") {
            filesWindow.show()
            filesWindow.raise()
            filesWindow.requestActivate()
            return
        }
        if (appName === "Browser") {
            browserWindow.show()
            browserWindow.raise()
            browserWindow.requestActivate()
            return
        }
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
    source: "qrc:/qt/qml/Celestial/qml/celestial-wallpaper.svg"
    fillMode: Image.PreserveAspectCrop
}

Rectangle {
    anchors.fill: parent
    color: "#0B0F1A"
    opacity: 0.35
}

    Rectangle {
        id: topPanel
        width: parent.width
        height: 44
        anchors.top: parent.top
        color: "#A8181A2C"
        border.width: 1
        border.color: "#45BDAAFF"

        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: 1
            color: "#704F3A78"
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 18
            anchors.rightMargin: 18
            spacing: 12

            Text {
                text: "✦ CELESTIAL"
                color: "#F1ECFF"
                font.bold: true
                font.pixelSize: 15
                font.letterSpacing: 1.2
            }

            Button {
                id: applicationsButton
                text: "Applications"
                Layout.preferredWidth: 112
                Layout.preferredHeight: 30

                onClicked: applicationsMenu.open()

                background: Rectangle {
                    radius: 9
                    color: applicationsButton.hovered ? "#554064A1" : "#224D3A70"
                    border.width: 1
                    border.color: applicationsButton.hovered ? "#70C8B5FF" : "#3D9A82C2"

                    Behavior on color { ColorAnimation { duration: 160 } }
                    Behavior on border.color { ColorAnimation { duration: 160 } }
                }

                contentItem: Text {
                    text: applicationsButton.text
                    color: "#DDD8F0"
                    font.pixelSize: 13
                    verticalAlignment: Text.AlignVCenter
                    horizontalAlignment: Text.AlignHCenter
                }

                Menu {
                    id: applicationsMenu
                    y: applicationsButton.height + 7
                    width: 190

                    background: Rectangle {
                        implicitWidth: 190
                        color: "#DD201A33"
                        border.color: "#80664A95"
                        radius: 12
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
                        text: "Terminal (Konsole)"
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
                        text: "App Store"
                        onTriggered: {
                            appStoreWindow.show()
                            appStoreWindow.raise()
                    appStoreWindow.requestActivate()
                        }
                    }
                    MenuItem {
                        text: "Lock Screen"
                        onTriggered: appLauncher.lockScreen()
                    }
                }
            }

            Item { Layout.fillWidth: true }

            Button {
                id: wifiButton
                text: wifiManager.wifiEnabled ? "◉  Wi-Fi" : "◌  Wi-Fi Off"
                Layout.preferredHeight: 30
                onClicked: {
                    bluetoothMenuOpen = false
                    wifiMenuOpen = !wifiMenuOpen
                }

                background: Rectangle {
                    radius: 9
                    color: wifiButton.hovered ? "#554064A1" : "transparent"
                    border.width: 1
                    border.color: wifiButton.hovered ? "#70C8B5FF" : "#3D9A82C2"
                    Behavior on color { ColorAnimation { duration: 160 } }
                }
                contentItem: Text {
                    text: wifiButton.text
                    color: wifiManager.wifiEnabled ? "#BFEFD8" : "#C8C5D8"
                    font.pixelSize: 12
                    verticalAlignment: Text.AlignVCenter
                    horizontalAlignment: Text.AlignHCenter
                }
            }

            Button {
                id: bluetoothButton
                text: bluetoothManager.bluetoothEnabled ? "ᛒ  Bluetooth" : "ᛒ  Off"
                Layout.preferredHeight: 30
                onClicked: {
                    wifiMenuOpen = false
                    bluetoothMenuOpen = !bluetoothMenuOpen
                }

                background: Rectangle {
                    radius: 9
                    color: bluetoothButton.hovered ? "#554064A1" : "transparent"
                    border.width: 1
                    border.color: bluetoothButton.hovered ? "#70C8B5FF" : "#3D9A82C2"
                    Behavior on color { ColorAnimation { duration: 160 } }
                }
                contentItem: Text {
                    text: bluetoothButton.text
                    color: bluetoothManager.bluetoothEnabled ? "#C7B4FF" : "#C8C5D8"
                    font.pixelSize: 12
                    verticalAlignment: Text.AlignVCenter
                    horizontalAlignment: Text.AlignHCenter
                }
            }

            Rectangle {
                width: 1
                height: 18
                color: "#4C8E7DA8"
            }

            Text {
                text: Qt.formatDateTime(window.currentTime, "ddd, h:mm ap")
                color: "#F1ECFF"
                font.pixelSize: 13
            }
        }
    }


    Rectangle {
        id: dockGlow
        width: Math.min(656, parent.width - 40)
        height: dock.height + 20
        radius: dock.radius + 10
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 8
        color: "#225B3A83"

        Rectangle {
            id: dock
            readonly property int iconSize:
                dockGlow.width < 500 ? 44 : 50
            readonly property int iconSpacing:
                dockGlow.width < 500 ? 6 : 12

            width: Math.min(620, dockGlow.width - 36)
            height: 78
            radius: 24
            anchors.centerIn: parent
            color: "#D52A1C3C"
            border.width: 1
            border.color: "#77C4A7E8"

            Rectangle {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                height: 20
                radius: 24
                color: "#18FFFFFF"
                clip: true
            }

            RowLayout {
                anchors.centerIn: parent
                spacing: dock.iconSpacing

                Repeater {
                    model: [
                        { name: "Home", symbol: "⌂", accent: "#CDB8FF" },
                        { name: "Files", symbol: "▣", accent: "#86DABB" },
                        { name: "Browser", symbol: "◉", accent: "#BCA6FF" },
                        { name: "Settings", symbol: "⚙", accent: "#A7D8C5" },
                        { name: "Terminal", symbol: ">_", accent: "#D5C5FF" }
                    ]

                    delegate: Rectangle {
                        required property var modelData

                        width: dock.iconSize
                        height: dock.iconSize
                        radius: 15
                        scale: dockMouse.containsMouse ? 1.10 : 1.0
                        color: dockMouse.containsMouse
                               ? "#705A3E88"
                               : "#553A2C58"
                        border.width: 1
                        border.color: dockMouse.containsMouse
                                      ? modelData.accent
                                      : "#4BC4A7E8"

                        Behavior on scale { NumberAnimation { duration: 170; easing.type: Easing.OutCubic } }
                        Behavior on color { ColorAnimation { duration: 170 } }
                        Behavior on border.color { ColorAnimation { duration: 170 } }

                        Text {
                            anchors.centerIn: parent
                            text: modelData.symbol
                            color: modelData.accent
                            font.pixelSize: modelData.name === "Terminal" ? 17 : 23
                            font.bold: true
                        }

                        Rectangle {
                            width: 5
                            height: 5
                            radius: 3
                            anchors.horizontalCenter: parent.horizontalCenter
                            anchors.bottom: parent.bottom
                            anchors.bottomMargin: -9
                            color: "#B5F0D4"
                            visible: dockMouse.containsMouse
                        }

                        MouseArea {
                            id: dockMouse
                            anchors.fill: parent
                            hoverEnabled: true

                            onClicked: {
                                if (modelData.name === "Settings") {
                                    settingsWindow.show()
                                    settingsWindow.raise()
                                    settingsWindow.requestActivate()
                                } else if (modelData.name === "Files"
                                           || modelData.name === "Terminal"
                                           || modelData.name === "Browser") {
                                    window.launchFromMenu(modelData.name)
                                } else {
                                    window.selectedApp = modelData.name
                                }
                            }
                        }
                    }
                }

                Rectangle {
                    width: 1
                    height: 44
                    color: "#668C78A8"
                }

                Rectangle {
                    id: allAppsButton
                    width: dock.iconSize
                    height: dock.iconSize
                    radius: 15
                    scale: allAppsMouse.containsMouse ? 1.10 : 1.0
                    color: allAppsOpen
                           ? "#786F5AAA"
                           : allAppsMouse.containsMouse ? "#705A3E88" : "#553A2C58"
                    border.width: 1
                    border.color: allAppsOpen || allAppsMouse.containsMouse
                                  ? "#C8B8FF"
                                  : "#4BC4A7E8"

                    Behavior on scale { NumberAnimation { duration: 170; easing.type: Easing.OutCubic } }
                    Behavior on color { ColorAnimation { duration: 170 } }
                    Behavior on border.color { ColorAnimation { duration: 170 } }

                    Grid {
                        columns: 3
                        spacing: 4
                        anchors.centerIn: parent

                        Repeater {
                            model: 9
                            delegate: Rectangle {
                                width: 5
                                height: 5
                                radius: 2
                                color: "#E0D4FF"
                            }
                        }
                    }

                    MouseArea {
                        id: allAppsMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: allAppsOpen = !allAppsOpen
                    }
                }
            }
        }
    }

    Rectangle {
        id: allAppsLauncher
        visible: allAppsOpen
        width: Math.min(620, parent.width - 40)
        height: Math.min(430, parent.height - 170)
        radius: 22
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 110
        color: "#E51D1931"
        border.width: 1
        border.color: "#83BDAAFF"
        z: 120
        opacity: allAppsOpen ? 1 : 0
        scale: allAppsOpen ? 1 : 0.94

        Behavior on opacity { NumberAnimation { duration: 180 } }
        Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 18
            spacing: 12

            RowLayout {
                Layout.fillWidth: true

                Text {
                    text: "All Apps"
                    color: "#F1ECFF"
                    font.pixelSize: 20
                    font.bold: true
                }

                Item { Layout.fillWidth: true }

                Button {
                    text: "Close"
                    onClicked: allAppsOpen = false
                    background: Rectangle {
                        radius: 8
                        color: "#45322666"
                        border.color: "#76664A95"
                    }
                    contentItem: Text {
                        text: parent.text
                        color: "#D9D2EF"
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }
                }
            }

            TextField {
                id: allAppsSearchField
                Layout.fillWidth: true
                Layout.preferredHeight: 38
                placeholderText: "Search applications"
                text: allAppsSearch
                onTextChanged: allAppsSearch = text
                color: "#F1ECFF"
                placeholderTextColor: "#81798F"
                background: Rectangle {
                    radius: 11
                    color: "#251C35"
                    border.width: 1
                    border.color: allAppsSearchField.activeFocus
                                  ? "#A1C6B2FF"
                                  : "#5D4A73"
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Repeater {
                    model: ["All", "System", "Internet"]

                    delegate: Button {
                        required property string modelData
                        text: modelData
                        Layout.preferredHeight: 30
                        onClicked: allAppsCategory = modelData

                        background: Rectangle {
                            radius: 9
                            color: allAppsCategory === modelData
                                   ? "#623F7AAB"
                                   : "#30263D"
                            border.width: 1
                            border.color: allAppsCategory === modelData
                                          ? "#93C6A9FF"
                                          : "#543C69"
                        }

                        contentItem: Text {
                            text: parent.text
                            color: "#E6DFF2"
                            font.pixelSize: 11
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                        }
                    }
                }
            }

            GridView {
                Layout.fillWidth: true
                Layout.fillHeight: true
                cellWidth: allAppsLauncher.width < 500 ? 100 : 112
                cellHeight: 104
                clip: true
                model: allAppsModel()

                delegate: Rectangle {
                    required property var modelData
                    width: allAppsLauncher.width < 500 ? 88 : 100
                    height: 92
                    radius: 16
                    color: appMouse.containsMouse ? "#6D58408A" : "#462E2B58"
                    border.width: 1
                    border.color: appMouse.containsMouse ? "#85CDB8F0" : "#554C7C6B"

                    Behavior on color { ColorAnimation { duration: 150 } }
                    Behavior on border.color { ColorAnimation { duration: 150 } }

                    Column {
                        anchors.centerIn: parent
                        spacing: 5

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: modelData.icon
                            color: modelData.name === "Firefox" ? "#A7DFC7" : "#CDB8FF"
                            font.pixelSize: 20
                            font.bold: true
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: modelData.subtitle
                            color: "#E5DFF4"
                            font.pixelSize: 11
                            elide: Text.ElideRight
                        }
                    }

                    MouseArea {
                        id: appMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: {
                            allAppsOpen = false
                            if (modelData.name === "Settings") {
                                settingsWindow.show()
                                settingsWindow.raise()
                                settingsWindow.requestActivate()
                            } else if (modelData.name === "Activity Monitor") {
                                activityMonitorWindow.show()
                                activityMonitorWindow.raise()
                                activityMonitorWindow.requestActivate()
                            } else if (modelData.name === "App Store") {
                                appLauncher.launchRayeStore()
                            } else {
                                window.launchFromMenu(modelData.name)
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

    FilesWindow {
        id: filesWindow
        visible: false
        transientParent: window
    }

    Connections {
        target: fileManager

        function onDebianPackageSelected(path) {
            appStoreWindow.openDebPackage(path)
        }

        function onBrowserUrlSelected(url) {
            browserWindow.show()
            browserWindow.raise()
            browserWindow.requestActivate()
            browserWindow.navigateAddress(url)
        }
    }

    AppStoreWindow {
        id: appStoreWindow
        visible: false
        transientParent: window
    }

    BrowserWindow {
        id: browserWindow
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
        radius: 18
        color: "#E51D1931"
        border.width: 1
        border.color: "#83BDAAFF"
        z: 100

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 14
            spacing: 10

            Text {
                text: "Wi-Fi"
                color: "#F1ECFF"
                font.pixelSize: 17
                font.bold: true
            }

            Text {
                text: wifiManager.wifiEnabled
                      ? "Connected: " + (wifiManager.connectedNetwork || "Not connected")
                      : "Wi-Fi is disabled"
                color: "#BFEFD8"
                wrapMode: Text.Wrap
            }

            RowLayout {
                Button {
                    text: "Refresh"
                    onClicked: wifiManager.refresh()
                    background: Rectangle {
                        radius: 8
                        color: "#45322666"
                        border.color: "#76664A95"
                    }
                    contentItem: Text {
                        text: parent.text
                        color: "#DDD8F0"
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }
                }

                Button {
                    text: "Disconnect"
                    enabled: wifiManager.connectedNetwork !== ""
                    onClicked: wifiManager.disconnectFromNetwork()
                    background: Rectangle {
                        radius: 8
                        color: enabled ? "#45322666" : "#252027"
                        border.color: enabled ? "#76664A95" : "#403A45"
                    }
                    contentItem: Text {
                        text: parent.text
                        color: parent.enabled ? "#DDD8F0" : "#777187"
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }
                }

                Button {
                    text: "Close"
                    onClicked: window.wifiMenuOpen = false
                    background: Rectangle {
                        radius: 8
                        color: "#45322666"
                        border.color: "#76664A95"
                    }
                    contentItem: Text {
                        text: parent.text
                        color: "#DDD8F0"
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }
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
        width: 350
        height: 430
        anchors.top: parent.top
        anchors.topMargin: 48
        anchors.right: parent.right
        anchors.rightMargin: 18
        radius: 18
        color: "#EB1C1631"
        border.width: 1
        border.color: "#91BDAAFF"
        z: 100

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 16
            spacing: 12

            RowLayout {
                Layout.fillWidth: true

                Rectangle {
                    width: 38
                    height: 38
                    radius: 12
                    color: "#5A3D75A8"
                    border.width: 1
                    border.color: "#79C6B2FF"

                    Text {
                        anchors.centerIn: parent
                        text: "ᛒ"
                        color: "#D9C7FF"
                        font.pixelSize: 20
                        font.bold: true
                    }
                }

                ColumnLayout {
                    spacing: 2

                    Text {
                        text: "Bluetooth"
                        color: "#F1ECFF"
                        font.pixelSize: 17
                        font.bold: true
                    }

                    Text {
                        text: bluetoothManager.bluetoothEnabled
                              ? (bluetoothManager.discovering ? "Scanning for devices" : "Bluetooth is on")
                              : "Bluetooth is off"
                        color: bluetoothManager.bluetoothEnabled ? "#BFEFD8" : "#A9A5B9"
                        font.pixelSize: 11
                    }
                }

                Item { Layout.fillWidth: true }

                Switch {
                    checked: bluetoothManager.bluetoothEnabled
                    onToggled: bluetoothManager.setBluetoothEnabled(checked)
                }

                Button {
                    text: "×"
                    Layout.preferredWidth: 30
                    Layout.preferredHeight: 30
                    onClicked: window.bluetoothMenuOpen = false
                    background: Rectangle {
                        radius: 15
                        color: "#40312666"
                        border.width: 1
                        border.color: "#665D43A4"
                    }
                    contentItem: Text {
                        text: parent.text
                        color: "#D9D2EF"
                        font.pixelSize: 16
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 54
                radius: 14
                color: bluetoothManager.discovering ? "#593F6F96" : "#452F555E"
                border.width: 1
                border.color: bluetoothManager.discovering ? "#AEBDAAFF" : "#566EAA84"

                Behavior on color { ColorAnimation { duration: 180 } }
                Behavior on border.color { ColorAnimation { duration: 180 } }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12
                    spacing: 10

                    Rectangle {
                        width: 8
                        height: 8
                        radius: 4
                        color: bluetoothManager.discovering ? "#93E7C4" : "#9A92AD"

                        SequentialAnimation on scale {
                            running: bluetoothManager.discovering
                            loops: Animation.Infinite
                            NumberAnimation { from: 1.0; to: 1.8; duration: 700 }
                            NumberAnimation { from: 1.8; to: 1.0; duration: 700 }
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        text: bluetoothManager.discovering
                              ? "Discovering nearby devices..."
                              : "Discovery is stopped"
                        color: "#DDD5EE"
                        font.pixelSize: 12
                    }

                    Button {
                        text: bluetoothManager.discovering ? "Stop" : "Scan"
                        Layout.preferredWidth: bluetoothManager.discovering ? 64 : 72
                        Layout.preferredHeight: 34
                        enabled: bluetoothManager.bluetoothEnabled

                        onClicked: {
                            if (bluetoothManager.discovering)
                                bluetoothManager.stopDiscovery()
                            else
                                bluetoothManager.startDiscovery()
                        }

                        background: Rectangle {
                            radius: 10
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
                        text: "↻"
                        Layout.preferredWidth: 34
                        Layout.preferredHeight: 34
                        onClicked: bluetoothManager.refresh()
                        background: Rectangle {
                            radius: 10
                            color: parent.down ? "#604681" : "#403057"
                            border.width: 1
                            border.color: "#74624E96"
                        }
                        contentItem: Text {
                            text: parent.text
                            color: "#CDBDFF"
                            font.pixelSize: 16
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
                model: bluetoothManager.devices

                delegate: Rectangle {
                    required property var modelData
                    width: ListView.view.width
                    height: 92
                    radius: 14
                    color: modelData.connected ? "#543D695E" : "#442F555E"
                    border.width: 1
                    border.color: modelData.connected ? "#8C9AE7C4" : "#5C60437C"

                    Behavior on color { ColorAnimation { duration: 180 } }
                    Behavior on border.color { ColorAnimation { duration: 180 } }

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 10
                        spacing: 4

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            Rectangle {
                                width: 30
                                height: 30
                                radius: 9
                                color: "#5A3D75A8"

                                Text {
                                    anchors.centerIn: parent
                                    text: "ᛒ"
                                    color: "#D9C7FF"
                                    font.pixelSize: 15
                                    font.bold: true
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 2

                                Text {
                                    text: modelData.name || "Unknown device"
                                    color: "#F0EBFA"
                                    font.pixelSize: 13
                                    font.bold: true
                                    elide: Text.ElideRight
                                }

                                Text {
                                    text: modelData.connected ? "Connected"
                                          : modelData.paired ? "Paired · Disconnected"
                                          : "Available"
                                    color: modelData.connected ? "#BFEFD8"
                                          : modelData.paired ? "#CDBBFF"
                                          : "#AAA5BD"
                                    font.pixelSize: 10
                                }
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6

                            Button {
                                visible: !modelData.paired
                                text: "Pair"
                                onClicked: bluetoothManager.pairDevice(modelData.path)
                                background: Rectangle {
                                    radius: 8
                                    color: parent.down ? "#7456A5" : "#503D72"
                                    border.width: 1
                                    border.color: "#9A71B3D7"
                                }
                                contentItem: Text {
                                    text: parent.text
                                    color: "#F0EAFB"
                                    font.pixelSize: 10
                                    horizontalAlignment: Text.AlignHCenter
                                    verticalAlignment: Text.AlignVCenter
                                }
                            }

                            Button {
                                visible: modelData.paired && !modelData.connected
                                text: "Connect"
                                onClicked: bluetoothManager.connectDevice(modelData.path)
                                background: Rectangle {
                                    radius: 8
                                    color: parent.down ? "#4F846F" : "#3D6759"
                                    border.width: 1
                                    border.color: "#799ECBAE"
                                }
                                contentItem: Text {
                                    text: parent.text
                                    color: "#DFF7EA"
                                    font.pixelSize: 10
                                    horizontalAlignment: Text.AlignHCenter
                                    verticalAlignment: Text.AlignVCenter
                                }
                            }

                            Button {
                                visible: modelData.connected
                                text: "Disconnect"
                                onClicked: bluetoothManager.disconnectDevice(modelData.path)
                                background: Rectangle {
                                    radius: 8
                                    color: parent.down ? "#604681" : "#463059"
                                    border.width: 1
                                    border.color: "#8A7AB1"
                                }
                                contentItem: Text {
                                    text: parent.text
                                    color: "#E8DFFF"
                                    font.pixelSize: 10
                                    horizontalAlignment: Text.AlignHCenter
                                    verticalAlignment: Text.AlignVCenter
                                }
                            }
                        }
                    }
                }

                Text {
                    anchors.centerIn: parent
                    visible: bluetoothManager.devices.length === 0
                    text: !bluetoothManager.bluetoothEnabled
                          ? "Bluetooth is disabled"
                          : bluetoothManager.discovering
                            ? "Looking for nearby devices..."
                            : "No devices found"
                    color: "#AAA5BD"
                    font.pixelSize: 12
                    horizontalAlignment: Text.AlignHCenter
                }
            }
        }
    }
}
