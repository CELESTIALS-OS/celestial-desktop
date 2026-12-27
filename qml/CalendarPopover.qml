import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Rectangle {
    id: panel

    property bool open: false
    property var currentTime: new Date()
    property var selectedDate: new Date()
    property var monthAnchor: new Date(currentTime.getFullYear(),
                                       currentTime.getMonth(), 1)
    property var calendarDates: []
    property var gridEvents: []
    property var selectedEvents: []
    property var selectedEvent: null
    property int editingEventId: 0
    property string statusMessage: ""
    property bool statusIsError: false

    visible: open
    width: 410
    height: 640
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

    signal closed()

    function dateKey(date) {
        return Qt.formatDate(date, "yyyy-MM-dd")
    }

    function dateFromKey(key) {
        var parts = key.split("-")
        return new Date(Number(parts[0]), Number(parts[1]) - 1, Number(parts[2]))
    }

    function refreshCalendarData() {
        calendarDates = calendarManager.monthGridDates(
                    monthAnchor.getFullYear(), monthAnchor.getMonth() + 1)
        if (calendarDates.length === 42)
            gridEvents = calendarManager.eventsBetweenDates(
                        calendarDates[0], calendarDates[41])
        selectedEvents = calendarManager.eventsForDate(dateKey(selectedDate))
        var selectedKey = dateKey(selectedDate)
        selectedEvent = null
        for (var i = 0; i < selectedEvents.length; ++i) {
            if (selectedEvents[i].date === selectedKey) {
                selectedEvent = selectedEvents[i]
                break
            }
        }
    }

    function hasEvent(key) {
        for (var i = 0; i < gridEvents.length; ++i) {
            if (gridEvents[i].date === key)
                return true
        }
        return false
    }

    function moveMonth(amount) {
        monthAnchor = new Date(monthAnchor.getFullYear(),
                               monthAnchor.getMonth() + amount, 1)
        selectedDate = new Date(monthAnchor.getFullYear(),
                                monthAnchor.getMonth(), 1)
        refreshCalendarData()
    }

    function openEditor(event) {
        editingEventId = event ? event.id : 0
        eventTitle.text = event ? event.title : ""
        eventDate.text = event ? event.date : dateKey(selectedDate)
        eventStart.text = event ? event.startTime : "09:00"
        eventEnd.text = event ? event.endTime : "10:00"
        eventLocation.text = event ? event.location : ""
        eventDescription.text = event ? event.description : ""
        var reminders = [0, 5, 10, 15, 30, 60, 1440]
        reminderBox.currentIndex = Math.max(0, reminders.indexOf(
                                                event ? event.reminderMinutes : 10))
        var repeatRules = ["none", "daily", "weekly", "monthly", "yearly"]
        repeatBox.currentIndex = Math.max(0, repeatRules.indexOf(
                                              event ? event.repeatRule : "none"))
        eventDialog.open()
    }

    Timer {
        interval: 1000
        running: panel.open
        repeat: true
        onTriggered: panel.currentTime = new Date()
    }

    Component.onCompleted: {
        refreshCalendarData()
        if (calendarManager.lastError.length > 0) {
            statusMessage = calendarManager.lastError
            statusIsError = true
        }
    }

    Connections {
        target: calendarManager
        function onEventsChanged() { panel.refreshCalendarData() }
        function onErrorOccurred(message) {
            panel.statusMessage = message
            panel.statusIsError = true
        }
        function onOperationFinished(message) {
            panel.statusMessage = message
            panel.statusIsError = false
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 14
        spacing: 7

        RowLayout {
            Layout.fillWidth: true
            ColumnLayout {
                spacing: 1
                Text {
                    text: Qt.formatTime(panel.currentTime, "h:mm AP")
                    color: "#F1ECFF"
                    font.pixelSize: 23
                    font.bold: true
                }
                Text {
                    text: Qt.formatDate(panel.currentTime, "dddd, MMMM d")
                    color: "#AAA5BD"
                    font.pixelSize: 10
                }
            }
            Item { Layout.fillWidth: true }
            Button { text: "×"; onClicked: panel.closed() }
        }
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 1
            color: "#4C62547C"
        }

        RowLayout {
            Layout.fillWidth: true
            Button { text: "‹"; onClicked: panel.moveMonth(-1) }
            Text {
                Layout.fillWidth: true
                text: Qt.formatDate(panel.monthAnchor, "MMMM yyyy")
                color: "#F1ECFF"
                font.pixelSize: 15
                font.bold: true
                horizontalAlignment: Text.AlignHCenter
            }
            Button { text: "›"; onClicked: panel.moveMonth(1) }
        }

        GridLayout {
            Layout.fillWidth: true
            columns: 7
            columnSpacing: 4
            rowSpacing: 3
            Repeater {
                model: ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
                delegate: Text {
                    required property string modelData
                    Layout.fillWidth: true
                    text: modelData
                    color: "#81798F"
                    font.pixelSize: 9
                    horizontalAlignment: Text.AlignHCenter
                }
            }
        }

        GridLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 218
            columns: 7
            rows: 6
            rowSpacing: 3
            columnSpacing: 3

            Repeater {
                model: panel.calendarDates
                delegate: Rectangle {
                    required property string modelData
                    property var cellDate: panel.dateFromKey(modelData)
                    property bool isToday:
                        modelData === panel.dateKey(panel.currentTime)
                    property bool isSelected:
                        modelData === panel.dateKey(panel.selectedDate)

                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    radius: 8
                    color: isSelected ? "#623F7A"
                           : isToday ? "#543D695E" : "transparent"
                    border.width: isToday ? 1 : 0
                    border.color: "#93E7C4"

                    Text {
                        anchors.centerIn: parent
                        anchors.verticalCenterOffset: -2
                        text: parent.cellDate.getDate()
                        color: parent.cellDate.getMonth()
                               === panel.monthAnchor.getMonth()
                               && parent.cellDate.getFullYear()
                               === panel.monthAnchor.getFullYear()
                               ? "#F1ECFF" : "#777187"
                        font.pixelSize: 11
                        font.bold: parent.isToday || parent.isSelected
                    }
                    Rectangle {
                        width: 4
                        height: 4
                        radius: 2
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 3
                        color: "#93E7C4"
                        visible: panel.hasEvent(parent.modelData)
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: {
                            panel.selectedDate = panel.dateFromKey(parent.modelData)
                            panel.monthAnchor = new Date(
                                        panel.selectedDate.getFullYear(),
                                        panel.selectedDate.getMonth(), 1)
                            panel.refreshCalendarData()
                        }
                    }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Text {
                Layout.fillWidth: true
                text: "Events · " + Qt.formatDate(panel.selectedDate, "MMM d")
                color: "#CFC7DF"
                font.pixelSize: 12
                font.bold: true
            }
            Button {
                text: "+ New"
                onClicked: panel.openEditor(null)
            }
        }

        ListView {
            Layout.fillWidth: true
            Layout.preferredHeight: 144
            clip: true
            spacing: 5
            model: panel.selectedEvents

            delegate: Rectangle {
                required property var modelData
                width: ListView.view.width
                height: 48
                radius: 10
                color: panel.selectedEvent
                       && panel.selectedEvent.id === modelData.id
                       ? "#49365F" : "#30263D"
                border.width: 1
                border.color: "#453456"

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 8
                    Text {
                        Layout.preferredWidth: 75
                        text: modelData.startTime + "–" + modelData.endTime
                        color: "#93E7C4"
                        font.pixelSize: 9
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 1
                        Text {
                            Layout.fillWidth: true
                            text: modelData.title
                            color: "#F1ECFF"
                            font.pixelSize: 10
                            elide: Text.ElideRight
                        }
                        Text {
                            Layout.fillWidth: true
                            text: modelData.location
                            color: "#AAA5BD"
                            font.pixelSize: 9
                            elide: Text.ElideRight
                        }
                    }
                    Button {
                        text: "Edit"
                        onClicked: panel.openEditor(modelData)
                    }
                    Button {
                        text: "×"
                        onClicked: {
                            panel.selectedEvent = modelData
                            deleteDialog.open()
                        }
                    }
                }
                TapHandler {
                    onTapped: panel.selectedEvent = modelData
                }
            }

            Text {
                anchors.centerIn: parent
                visible: panel.selectedEvents.length === 0
                text: "No events on this date"
                color: "#AAA5BD"
                font.pixelSize: 10
            }
        }

        Text {
            Layout.fillWidth: true
            Layout.preferredHeight: 28
            text: panel.selectedEvent
                  ? panel.selectedEvent.description : ""
            color: "#AAA5BD"
            font.pixelSize: 9
            elide: Text.ElideRight
            wrapMode: Text.Wrap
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

    Dialog {
        id: eventDialog
        parent: panel
        anchors.centerIn: parent
        width: panel.width - 24
        height: panel.height - 24
        modal: true
        title: panel.editingEventId ? "Edit Event" : "Create Event"
        standardButtons: Dialog.NoButton

        ScrollView {
            anchors.fill: parent
            clip: true
            ColumnLayout {
                width: eventDialog.availableWidth
                spacing: 8
                TextField {
                    id: eventTitle
                    Layout.fillWidth: true
                    placeholderText: "Title"
                }
                TextField {
                    id: eventDate
                    Layout.fillWidth: true
                    placeholderText: "Date (YYYY-MM-DD)"
                }
                RowLayout {
                    Layout.fillWidth: true
                    TextField {
                        id: eventStart
                        Layout.fillWidth: true
                        placeholderText: "Start (HH:mm)"
                    }
                    TextField {
                        id: eventEnd
                        Layout.fillWidth: true
                        placeholderText: "End (HH:mm)"
                    }
                }
                TextField {
                    id: eventLocation
                    Layout.fillWidth: true
                    placeholderText: "Location"
                }
                TextArea {
                    id: eventDescription
                    Layout.fillWidth: true
                    Layout.preferredHeight: 70
                    placeholderText: "Description"
                    wrapMode: TextEdit.Wrap
                }
                Label { text: "Reminder"; color: "#CFC7DF" }
                ComboBox {
                    id: reminderBox
                    Layout.fillWidth: true
                    model: ["None", "5 minutes", "10 minutes", "15 minutes",
                            "30 minutes", "1 hour", "1 day"]
                }
                Label { text: "Repeat"; color: "#CFC7DF" }
                ComboBox {
                    id: repeatBox
                    Layout.fillWidth: true
                    model: ["Never", "Daily", "Weekly", "Monthly", "Yearly"]
                }
                Text {
                    Layout.fillWidth: true
                    visible: panel.statusIsError
                    text: panel.statusMessage
                    color: "#FFAAA8"
                    font.pixelSize: 10
                    wrapMode: Text.Wrap
                }
                RowLayout {
                    Layout.fillWidth: true
                    Item { Layout.fillWidth: true }
                    Button {
                        text: "Cancel"
                        onClicked: eventDialog.close()
                    }
                    Button {
                        text: "Save"
                        onClicked: {
                            var reminderValues = [0, 5, 10, 15, 30, 60, 1440]
                            var repeatValues = ["none", "daily", "weekly",
                                                "monthly", "yearly"]
                            var saved = panel.editingEventId
                                    ? calendarManager.updateEvent(
                                          panel.editingEventId,
                                          eventTitle.text, eventDate.text,
                                          eventStart.text, eventEnd.text,
                                          eventLocation.text,
                                          eventDescription.text,
                                          reminderValues[reminderBox.currentIndex],
                                          repeatValues[repeatBox.currentIndex])
                                    : calendarManager.createEvent(
                                          eventTitle.text, eventDate.text,
                                          eventStart.text, eventEnd.text,
                                          eventLocation.text,
                                          eventDescription.text,
                                          reminderValues[reminderBox.currentIndex],
                                          repeatValues[repeatBox.currentIndex])
                            if (saved) {
                                panel.selectedDate = panel.dateFromKey(eventDate.text)
                                panel.monthAnchor = new Date(
                                            panel.selectedDate.getFullYear(),
                                            panel.selectedDate.getMonth(), 1)
                                panel.statusMessage = ""
                                eventDialog.close()
                                panel.refreshCalendarData()
                            }
                        }
                    }
                }
            }
        }
    }

    Dialog {
        id: deleteDialog
        parent: panel
        anchors.centerIn: parent
        modal: true
        title: "Delete Event?"
        standardButtons: Dialog.Cancel | Dialog.Yes
        Label {
            text: panel.selectedEvent
                  ? "Delete “" + panel.selectedEvent.title + "”? This cannot be undone."
                  : "Delete this event?"
            color: "#F1ECFF"
            wrapMode: Text.Wrap
        }
        onAccepted: {
            if (panel.selectedEvent)
                calendarManager.deleteEvent(panel.selectedEvent.id)
        }
    }
}
