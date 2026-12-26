import QtQuick
import QtQuick.Window
import QtQuick.Controls
import QtQuick.Layouts

Window {
    id: terminalWindow

    width: 980
    height: 620
    minimumWidth: 720
    minimumHeight: 480
    visible: false
    title: "Celestial Terminal"
    color: "#090710"

    property int fontSize: 13
    property string fontFamily: "Monospace"
    property color terminalBackground: "#100D1C"
    property color terminalForeground: "#E9E3F6"

    function sendCommand() {
        if (commandField.text.length === 0)
            return

        terminalManager.sendInput(
            terminalManager.activeSession,
            commandField.text + "\n"
        )
        commandField.text = ""
        outputText.cursorPosition = outputText.length
    }

    function refreshSize() {
        terminalManager.resizeSession(
            terminalManager.activeSession,
            Math.max(20, Math.floor(outputText.width / (fontSize * 0.62))),
            Math.max(10, Math.floor(outputText.height / (fontSize * 1.35)))
        )
    }

    Connections {
        target: terminalManager
        function onOutputChanged() {
            outputText.text = terminalManager.activeOutput
            outputText.cursorPosition = outputText.length
        }
        function onActiveSessionChanged() {
            outputText.text = terminalManager.activeOutput
            outputText.cursorPosition = outputText.length
            Qt.callLater(refreshSize)
        }
        function onErrorOccurred(message) {
            statusText.text = message
        }
    }

    Rectangle {
        anchors.fill: parent
        color: terminalBackground

        Rectangle {
            anchors.fill: parent
            color: "#241830"
            opacity: 0.28
        }

        ColumnLayout {
            anchors.fill: parent
            spacing: 0

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 76
                color: "#C91B1728"
                border.width: 1
                border.color: "#402D4A6A"

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 10
                    spacing: 8

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        Repeater {
                            model: terminalManager.sessions

                            delegate: Rectangle {
                                required property var modelData
                                width: 150
                                height: 34
                                radius: 10
                                color: terminalManager.activeSession === modelData.id
                                       ? "#623F7AAB"
                                       : tabMouse.containsMouse ? "#462F55" : "#30263D"
                                border.width: 1
                                border.color: terminalManager.activeSession === modelData.id
                                              ? "#93C6A9FF"
                                              : "#543C69"

                                Text {
                                    anchors.left: parent.left
                                    anchors.leftMargin: 12
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: modelData.title
                                    color: modelData.running ? "#EDE7F6" : "#81798F"
                                    font.pixelSize: 11
                                }

                                Rectangle {
                                    width: 6
                                    height: 6
                                    radius: 3
                                    anchors.right: parent.right
                                    anchors.rightMargin: 10
                                    anchors.verticalCenter: parent.verticalCenter
                                    color: modelData.running ? "#93E7C4" : "#81798F"
                                }

                                MouseArea {
                                    id: tabMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    onClicked:
                                        terminalManager.setActiveSession(modelData.id)
                                }
                            }
                        }

                        Button {
                            text: "+"
                            Layout.preferredWidth: 34
                            Layout.preferredHeight: 34
                            onClicked: terminalManager.createSession()
                            background: Rectangle {
                                radius: 10
                                color: parent.down ? "#604681" : "#403057"
                                border.width: 1
                                border.color: "#74624E96"
                            }
                            contentItem: Text {
                                text: parent.text
                                color: "#D9C7FF"
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                            }
                        }

                        Item { Layout.fillWidth: true }

                        Button {
                            text: "A−"
                            Layout.preferredWidth: 42
                            Layout.preferredHeight: 34
                            onClicked: fontSize = Math.max(10, fontSize - 1)
                            background: Rectangle {
                                radius: 10
                                color: parent.down ? "#604681" : "#403057"
                                border.width: 1
                                border.color: "#74624E96"
                            }
                            contentItem: Text {
                                text: parent.text
                                color: "#D9C7FF"
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                            }
                        }

                        Button {
                            text: "A+"
                            Layout.preferredWidth: 42
                            Layout.preferredHeight: 34
                            onClicked: fontSize = Math.min(22, fontSize + 1)
                            background: Rectangle {
                                radius: 10
                                color: parent.down ? "#604681" : "#403057"
                                border.width: 1
                                border.color: "#74624E96"
                            }
                            contentItem: Text {
                                text: parent.text
                                color: "#D9C7FF"
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                            }
                        }

                        Button {
                            text: "×"
                            Layout.preferredWidth: 34
                            Layout.preferredHeight: 34
                            enabled: terminalManager.sessions.length > 1
                            onClicked:
                                terminalManager.closeSession(
                                    terminalManager.activeSession
                                )
                            background: Rectangle {
                                radius: 10
                                color: parent.down ? "#604681" : "#403057"
                                border.width: 1
                                border.color: "#74624E96"
                            }
                            contentItem: Text {
                                text: parent.text
                                color: parent.enabled ? "#E8DFFF" : "#777187"
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                            }
                        }
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.margins: 14
                radius: 16
                color: terminalBackground
                border.width: 1
                border.color: "#4C5E3C72"
                clip: true

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 8

                    ScrollView {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true

                        TextArea {
                            id: outputText
                            readOnly: true
                            wrapMode: TextEdit.NoWrap
                            textFormat: TextEdit.PlainText
                            text: terminalManager.activeOutput
                            color: terminalForeground
                            selectedTextColor: "#0C0912"
                            selectionColor: "#A8CDBBFF"
                            font.family: terminalWindow.fontFamily
                            font.pixelSize: terminalWindow.fontSize
                            font.bold: false
                            background: Item {}

                            onTextChanged: Qt.callLater(refreshSize)

                            Keys.onPressed: (event) => {
                                if ((event.modifiers & Qt.ControlModifier)
                                    && event.key === Qt.Key_C) {
                                    if (outputText.selectedText.length > 0)
                                        terminalManager.setClipboardText(
                                            outputText.selectedText
                                        )
                                    else
                                        terminalManager.sendControl(
                                            terminalManager.activeSession,
                                            "interrupt"
                                        )
                                    event.accepted = true
                                } else if ((event.modifiers & Qt.ControlModifier)
                                           && event.key === Qt.Key_T) {
                                    terminalManager.createSession()
                                    event.accepted = true
                                } else if ((event.modifiers & Qt.ControlModifier)
                                           && event.key === Qt.Key_W) {
                                    terminalManager.closeSession(
                                        terminalManager.activeSession
                                    )
                                    event.accepted = true
                                } else if ((event.modifiers & Qt.ControlModifier)
                                           && event.key === Qt.Key_L) {
                                    terminalManager.sendControl(
                                        terminalManager.activeSession,
                                        "clear"
                                    )
                                    event.accepted = true
                                }
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 46
                        radius: 12
                        color: "#241A31"
                        border.width: 1
                        border.color: commandField.activeFocus
                                      ? "#A1C6B2FF"
                                      : "#5D4A73"

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 12
                            anchors.rightMargin: 8
                            spacing: 8

                            Text {
                                text: "$"
                                color: "#93E7C4"
                                font.family: terminalWindow.fontFamily
                                font.pixelSize: terminalWindow.fontSize
                                font.bold: true
                            }

                            TextField {
                                id: commandField
                                Layout.fillWidth: true
                                placeholderText: "Enter a command"
                                color: terminalForeground
                                placeholderTextColor: "#81798F"
                                font.family: terminalWindow.fontFamily
                                font.pixelSize: terminalWindow.fontSize
                                background: Item {}

                                Keys.onReturnPressed: sendCommand()
                                Keys.onEnterPressed: sendCommand()

                                Keys.onPressed: (event) => {
                                    if ((event.modifiers & Qt.ControlModifier)
                                        && event.key === Qt.Key_V) {
                                        commandField.insert(
                                            commandField.cursorPosition,
                                            terminalManager.clipboardText()
                                        )
                                        event.accepted = true
                                    }
                                }
                            }

                            Text {
                                id: statusText
                                text: terminalManager.activeRunning
                                      ? "bash"
                                      : "shell stopped"
                                color: terminalManager.activeRunning
                                       ? "#93E7C4"
                                       : "#81798F"
                                font.pixelSize: 10
                            }
                        }
                    }
                }
            }
        }
    }

    Component.onCompleted: Qt.callLater(refreshSize)
}
