import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Rectangle {
    id: panel

    property bool open: false
    property string statusMessage: ""
    property bool statusIsError: false
    signal closed()

    visible: open
    width: 370
    height: 480
    radius: 20
    color: "#F0181028"
    border.width: 1
    border.color: "#736B55A8"
    z: 110

    opacity: open ? 1 : 0
    scale: open ? 1 : 0.96
    Behavior on opacity { NumberAnimation { duration: 180 } }
    Behavior on scale {
        NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
    }

    Connections {
        target: notificationManager
        function onErrorOccurred(message) {
            panel.statusMessage = message
            panel.statusIsError = true
        }
        function onDeliveryError(message) {
            panel.statusMessage = message
            panel.statusIsError = true
        }
        function onDoNotDisturbChanged() {
            dndSwitch.checked = notificationManager.doNotDisturb
        }
    }

    Component.onCompleted: {
        if (notificationManager.lastError.length > 0) {
            statusMessage = notificationManager.lastError
            statusIsError = true
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 16
        spacing: 9

        RowLayout {
            Layout.fillWidth: true
            Text {
                text: "Notifications"
                color: "#F1ECFF"
                font.pixelSize: 18
                font.bold: true
            }
            Item { Layout.fillWidth: true }
            Button {
                text: "Mark All Read"
                enabled: notificationManager.unreadCount > 0
                onClicked: {
                    if (notificationManager.markAllRead()) {
                        panel.statusMessage = "All notifications marked read."
                        panel.statusIsError = false
                    }
                }
            }
            Button {
                text: "Clear"
                enabled: notificationManager.notifications.length > 0
                onClicked: {
                    if (notificationManager.clearAll()) {
                        panel.statusMessage = "Notification history cleared."
                        panel.statusIsError = false
                    }
                }
            }
            Button { text: "×"; onClicked: panel.closed() }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 48
            radius: 12
            color: notificationManager.doNotDisturb
                   ? "#55344F" : "#452F555E"
            border.width: 1
            border.color: notificationManager.doNotDisturb
                          ? "#A26685" : "#566EAA84"

            RowLayout {
                anchors.fill: parent
                anchors.margins: 10
                Text {
                    Layout.fillWidth: true
                    text: "Do Not Disturb"
                    color: "#F1ECFF"
                    font.pixelSize: 12
                }
                Switch {
                    id: dndSwitch
                    checked: notificationManager.doNotDisturb
                    onToggled: {
                        if (!notificationManager.setDoNotDisturb(checked))
                            checked = notificationManager.doNotDisturb
                    }
                }
            }
        }

        ListView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: 8
            model: notificationManager.notifications

            delegate: Rectangle {
                required property var modelData
                width: ListView.view.width
                height: modelData.actionId === "open_calendar"
                        || modelData.actionId === "open_notifications"
                        ? 106 : 84
                radius: 14
                color: modelData.unread ? "#543D695E" : "#30263D"
                border.width: 1
                border.color: modelData.unread ? "#93C6A9FF" : "#543C69"

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 10
                    spacing: 9
                    Image {
                        Layout.alignment: Qt.AlignTop
                        Layout.preferredWidth: 34
                        Layout.preferredHeight: 34
                        source: "qrc:/qt/qml/Celestial/qml/icons/celestial-notifications.svg"
                        fillMode: Image.PreserveAspectFit
                        sourceSize: Qt.size(34, 34)
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2
                        Text {
                            text: modelData.application
                            color: "#93E7C4"
                            font.pixelSize: 9
                            font.bold: true
                        }
                        Text {
                            Layout.fillWidth: true
                            text: modelData.title
                            color: "#F1ECFF"
                            font.pixelSize: 12
                            font.bold: true
                            elide: Text.ElideRight
                        }
                        Text {
                            Layout.fillWidth: true
                            text: modelData.message
                            color: "#AAA5BD"
                            font.pixelSize: 10
                            elide: Text.ElideRight
                        }
                        Text {
                            text: modelData.timestamp
                            color: "#81798F"
                            font.pixelSize: 8
                        }
                        Button {
                            visible: modelData.actionId === "open_calendar"
                                     || modelData.actionId === "open_notifications"
                            text: modelData.actionId === "open_calendar"
                                  ? "Open Calendar" : "Open Notifications"
                            onClicked: notificationManager.activateAction(
                                           modelData.id)
                        }
                    }
                    Button {
                        Layout.alignment: Qt.AlignTop
                        text: "×"
                        onClicked:
                            notificationManager.dismissNotification(
                                modelData.id)
                    }
                }
            }

            Text {
                anchors.centerIn: parent
                visible: notificationManager.notifications.length === 0
                text: "You’re all caught up"
                color: "#AAA5BD"
                font.pixelSize: 12
            }
        }

        Text {
            Layout.fillWidth: true
            Layout.preferredHeight: 26
            text: panel.statusMessage
            color: panel.statusIsError ? "#FFAAA8" : "#93E7C4"
            font.pixelSize: 9
            elide: Text.ElideRight
            verticalAlignment: Text.AlignVCenter
        }
    }
}
