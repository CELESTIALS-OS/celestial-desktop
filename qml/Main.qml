
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ApplicationWindow {
    id: window

    property string selectedApp: "None"
    property string selectedWifiSSID: ""
    property bool wifiMenuOpen: false
    property bool bluetoothMenuOpen: false
    property bool calendarOpen: false
    property bool notificationOpen: false
    property bool allAppsOpen: false
    property string allAppsSearch: ""
    property string allAppsCategory: "All"

    function allAppsModel() {
        var apps = [
            { name: "Files", icon: "qrc:/qt/qml/Celestial/qml/icons/celestial-files.svg", subtitle: "File Manager", category: "System" },
            { name: "Firefox", icon: "firefox", subtitle: "Firefox Browser", category: "Internet" },
            { name: "Terminal", icon: "qrc:/qt/qml/Celestial/qml/icons/celestial-terminal.svg", subtitle: "Konsole", category: "System" },
            { name: "Settings", icon: "qrc:/qt/qml/Celestial/qml/icons/celestial-settings.svg", subtitle: "Settings", category: "System" },
            { name: "Activity Monitor", icon: "qrc:/qt/qml/Celestial/qml/icons/celestial-monitor.svg", subtitle: "Task Manager", category: "System" },
            { name: "Raye Store", icon: "qrc:/qt/qml/Celestial/qml/icons/celestial-store.svg", subtitle: "Native system store", category: "System" }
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
        if (appName === "Raye Store") {
            if (appLauncher.launchRayeStore())
                window.selectedApp = "Raye Store"
            else
                window.selectedApp = "Raye Store failed to launch"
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

    Shortcut {
        sequence: "Meta+L"
        context: Qt.WindowShortcut
        onActivated: appLauncher.lockScreen()
    }

    visible: true
    width: 1200
    height: 750
    minimumWidth: 900
    minimumHeight: 600

    title: "Celestial Desktop"
    color: "#090710"

    Keys.onEscapePressed: {
        wifiMenuOpen = false
        bluetoothMenuOpen = false
        calendarOpen = false
        notificationOpen = false
        allAppsOpen = false
    }

    Image {
    anchors.fill: parent
    source: "qrc:/qt/qml/Celestial/qml/celestial-wallpaper.svg"
    fillMode: Image.PreserveAspectCrop
}

Rectangle {
    anchors.fill: parent
    color: "#090710"
    opacity: 0.18
}

    Rectangle {
        id: topPanel
        width: parent.width - 16
        height: 56
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.topMargin: 8
        radius: 16
        color: "#D0181A2C"
        border.width: 1
        border.color: "#66BDAAFF"

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 18
            anchors.rightMargin: 18
            spacing: 12

            Image {
                source: "qrc:/qt/qml/Celestial/assets/celestial-galaxy-emblem.png"
                Layout.preferredWidth: 72
                Layout.preferredHeight: 48
                fillMode: Image.PreserveAspectFit
                sourceSize: Qt.size(144, 96)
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
                        text: "Raye Store"
                        onTriggered: {
                            appLauncher.launchRayeStore()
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
                text: wifiManager.wifiEnabled
                      ? "Wi-Fi" : "Wi-Fi Off"
                Layout.preferredHeight: 30
                onClicked: {
                    bluetoothMenuOpen = false
                    calendarOpen = false
                    notificationOpen = false
                    wifiMenuOpen = !wifiMenuOpen
                }

                background: Rectangle {
                    radius: 9
                    color: wifiButton.hovered ? "#554064A1" : "transparent"
                    border.width: 1
                    border.color: wifiButton.hovered ? "#70C8B5FF" : "#3D9A82C2"
                    Behavior on color { ColorAnimation { duration: 160 } }
                }
                contentItem: RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 6
                    anchors.rightMargin: 8
                    spacing: 5
                    Image {
                        source: "qrc:/qt/qml/Celestial/qml/icons/celestial-wifi.svg"
                        Layout.preferredWidth: 20
                        Layout.preferredHeight: 20
                        fillMode: Image.PreserveAspectFit
                    }
                    Text {
                        text: wifiButton.text
                        color: wifiManager.wifiEnabled ? "#BFEFD8" : "#C8C5D8"
                        font.pixelSize: 12
                        verticalAlignment: Text.AlignVCenter
                    }
                }
            }

            Button {
                id: bluetoothButton
                text: !bluetoothManager.adapterAvailable
                      ? "Unavailable"
                      : bluetoothManager.discovering
                        ? "Scanning"
                        : bluetoothManager.bluetoothEnabled
                        ? "Bluetooth" : "Off"
                Layout.preferredHeight: 30
                onClicked: {
                    wifiMenuOpen = false
                    calendarOpen = false
                    notificationOpen = false
                    bluetoothMenuOpen = !bluetoothMenuOpen
                }

                background: Rectangle {
                    radius: 9
                    color: bluetoothButton.hovered ? "#554064A1" : "transparent"
                    border.width: 1
                    border.color: bluetoothButton.hovered ? "#70C8B5FF" : "#3D9A82C2"
                    Behavior on color { ColorAnimation { duration: 160 } }
                }
                contentItem: RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 6
                    anchors.rightMargin: 8
                    spacing: 5
                    Image {
                        source: "qrc:/qt/qml/Celestial/qml/icons/celestial-bluetooth.svg"
                        Layout.preferredWidth: 20
                        Layout.preferredHeight: 20
                        fillMode: Image.PreserveAspectFit
                    }
                    Text {
                        text: bluetoothButton.text
                        color: bluetoothManager.bluetoothEnabled ? "#C7B4FF" : "#C8C5D8"
                        font.pixelSize: 12
                        verticalAlignment: Text.AlignVCenter
                    }
                }
            }

            Rectangle {
                width: 1
                height: 18
                color: "#4C8E7DA8"
            }

            Button {
                id: notificationButton
                Layout.preferredWidth: 34
                Layout.preferredHeight: 30
                onClicked: {
                    wifiMenuOpen = false
                    bluetoothMenuOpen = false
                    calendarOpen = false
                    notificationOpen = !notificationOpen
                }
                background: Rectangle {
                    radius: 9
                    color: notificationButton.hovered
                           ? "#554064A1" : "transparent"
                    border.width: 1
                    border.color: "#3D9A82C2"
                }
                contentItem: Image {
                    anchors.fill: parent
                    anchors.margins: 7
                    source: "qrc:/qt/qml/Celestial/qml/icons/celestial-notifications.svg"
                    fillMode: Image.PreserveAspectFit
                    sourceSize: Qt.size(20, 20)
                    opacity: notificationManager.unreadCount > 0
                             ? 1 : 0.72
                }
            }

            Button {
                id: clockButton
                text: Qt.formatDateTime(window.currentTime, "ddd, h:mm ap")
                Layout.preferredWidth: 124
                Layout.preferredHeight: 40
                onClicked: {
                    wifiMenuOpen = false
                    bluetoothMenuOpen = false
                    notificationOpen = false
                    calendarOpen = !calendarOpen
                }
                background: Rectangle {
                    radius: 12
                    color: clockButton.hovered
                           ? "#554064A1" : "#1C30263D"
                    border.width: 1
                    border.color: clockButton.hovered
                                  ? "#85CDB8F0" : "#3D9A82C2"
                }
                contentItem: RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 8
                    anchors.rightMargin: 8
                    spacing: 7
                    Image {
                        source: "qrc:/qt/qml/Celestial/qml/icons/celestial-calendar.svg"
                        Layout.preferredWidth: 18
                        Layout.preferredHeight: 18
                        fillMode: Image.PreserveAspectFit
                    }
                    ColumnLayout {
                        spacing: 0
                        Text {
                            text: Qt.formatDateTime(window.currentTime, "ddd, MMM d")
                            color: "#AAA5BD"
                            font.pixelSize: 9
                        }
                        Text {
                            text: Qt.formatDateTime(window.currentTime, "h:mm ap")
                            color: "#F1ECFF"
                            font.pixelSize: 13
                            font.bold: true
                        }
                    }
                }
            }
        }
    }


    Rectangle {
        id: dockGlow
        width: Math.min(656, parent.width - 24)
        height: dock.height + 20
        radius: dock.radius + 10
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 6
        color: "#185A3A83"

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
            border.color: "#88C4A7E8"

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
                        { name: "Home", icon: "qrc:/qt/qml/Celestial/qml/icons/celestial-home.svg", accent: "#CDB8FF" },
                        { name: "Files", icon: "qrc:/qt/qml/Celestial/qml/icons/celestial-files.svg", accent: "#86DABB" },
                        { name: "Firefox", icon: "firefox", accent: "#BCA6FF" },
                        { name: "Settings", icon: "qrc:/qt/qml/Celestial/qml/icons/celestial-settings.svg", accent: "#A7D8C5" },
                        { name: "Terminal", icon: "qrc:/qt/qml/Celestial/qml/icons/celestial-terminal.svg", accent: "#D5C5FF" }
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

                        Image {
                            anchors.fill: parent
                            anchors.margins: 8
                            source: modelData.icon.startsWith("firefox")
                                    ? "image://icons/firefox"
                                    : modelData.icon
                            fillMode: Image.PreserveAspectFit
                            sourceSize: Qt.size(40, 40)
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
                                           || modelData.name === "Firefox") {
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
        height: Math.min(430, parent.height - 150)
        radius: 22
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 110
        color: "#F01D1931"
        border.width: 1
        border.color: "#98BDAAFF"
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

                        Image {
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: 38
                            height: 38
                            source: modelData.icon.startsWith("qrc:")
                                    ? modelData.icon
                                    : "image://icons/" + modelData.icon
                            fillMode: Image.PreserveAspectFit
                            sourceSize: Qt.size(38, 38)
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
                            } else if (modelData.name === "Raye Store") {
                                window.launchFromMenu(modelData.name)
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

    SystemWiFiPopover {
        open: window.wifiMenuOpen
        anchors.top: parent.top
        anchors.topMargin: 64
        anchors.right: parent.right
        anchors.rightMargin: 150
        onClosed: window.wifiMenuOpen = false
    }

    SystemBluetoothPopover {
        open: window.bluetoothMenuOpen
        anchors.top: parent.top
        anchors.topMargin: 64
        anchors.right: parent.right
        anchors.rightMargin: 18
        onClosed: window.bluetoothMenuOpen = false
    }

    CalendarPopover {
        open: window.calendarOpen
        anchors.top: parent.top
        anchors.topMargin: 64
        anchors.right: parent.right
        anchors.rightMargin: 18
        onClosed: window.calendarOpen = false
    }

    Connections {
        target: notificationManager
        function onActionRequested(actionId) {
            if (actionId === "open_calendar") {
                window.notificationOpen = false
                window.calendarOpen = true
            } else if (actionId === "open_notifications") {
                window.notificationOpen = true
            }
        }
    }

    NotificationCenter {
        open: window.notificationOpen
        anchors.top: parent.top
        anchors.topMargin: 64
        anchors.right: parent.right
        anchors.rightMargin: 18
        onClosed: window.notificationOpen = false
    }

    // TOP PANEL WI-FI MENU
    Rectangle {
        visible: false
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
        visible: false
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
