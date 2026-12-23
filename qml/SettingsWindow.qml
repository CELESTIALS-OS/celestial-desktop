import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ApplicationWindow {
    id: settingsWindow

    visible: true
    width: 1000
    height: 650
    minimumWidth: 800
    minimumHeight: 550

    title: "Celestial Settings"
    color: "#0B0F1A"

    RowLayout {
        anchors.fill: parent
        spacing: 0

        Rectangle {
            Layout.preferredWidth: 230
            Layout.fillHeight: true
            color: "#171827"

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 20
                spacing: 16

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
                    model: ["General", "Appearance", "Display", "Sound", "About"]

                    delegate: Button {
                        required property string modelData

                        Layout.fillWidth: true
                        text: modelData

                        background: Rectangle {
                            radius: 9
                            color: "#302C46"
                        }

                        contentItem: Text {
                            text: parent.text
                            color: "#E8E6F5"
                            leftPadding: 12
                            verticalAlignment: Text.AlignVCenter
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

        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            color: "#0B0F1A"

            Column {
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.margins: 40
                spacing: 14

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
        }
    }
}