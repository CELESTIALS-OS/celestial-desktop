import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ApplicationWindow {
    id: monitor

    visible: false
    width: 1100
    height: 740
    minimumWidth: 850
    minimumHeight: 600

    title: "Celestial Activity Monitor"
    color: "#0B0F1A"

    property int selectedIndex: 0
    property var cpuHistory: []
    property var memoryHistory: []

    readonly property var sections: [
        "CPU",
        "Memory",
        "Applications",
        "Processes",
        "GPU",
        "Storage",
        "Network"
    ]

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

    function formatRate(rate) {
        return formatBytes(rate) + "/s"
    }

    function percentage(used, total) {
        if (Number(total) <= 0)
            return 0

        return Math.max(0, Math.min(100,
            Number(used) / Number(total) * 100))
    }

    function recordHistory() {
        var cpu = Number(systemMonitor.cpuUsage)
        var memory = percentage(
            systemMonitor.memoryUsedBytes,
            systemMonitor.memoryTotalBytes
        )

        cpuHistory = cpuHistory.concat([cpu]).slice(-60)
        memoryHistory = memoryHistory.concat([memory]).slice(-60)
    }

    Component.onCompleted: recordHistory()

    Connections {
        target: systemMonitor

        function onUpdated() {
            monitor.recordHistory()
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 18
        spacing: 16

        // Window heading
        RowLayout {
            Layout.fillWidth: true

            ColumnLayout {
                spacing: 3

                Text {
                    text: "✦ CELESTIAL"
                    color: "#A78BFA"
                    font.pixelSize: 11
                    font.bold: true
                    font.letterSpacing: 2
                }

                Text {
                    text: "Activity Monitor"
                    color: "#F0EDFA"
                    font.pixelSize: 25
                    font.bold: true
                }

                Text {
                    text: "Live system performance"
                    color: "#9693AB"
                    font.pixelSize: 12
                }
            }

            Item { Layout.fillWidth: true }

        }

        // Main content
        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 16

            // Sidebar
            Rectangle {
                Layout.preferredWidth: 185
                Layout.fillHeight: true
                radius: 16
                color: "#171827"
                border.color: "#29283C"

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 8

                    Text {
                        text: "MONITORING"
                        color: "#77758C"
                        font.pixelSize: 10
                        font.bold: true
                        leftPadding: 9
                    }

                    Repeater {
                        model: monitor.sections

                        delegate: Button {
                            required property string modelData
                            required property int index

                            Layout.fillWidth: true
                            Layout.preferredHeight: 43

                            text: modelData
                            onClicked: monitor.selectedIndex = index

                            background: Rectangle {
                                radius: 9
                                color: monitor.selectedIndex === index
                                       ? "#3B3158"
                                       : "transparent"

                                border.color: monitor.selectedIndex === index
                                              ? "#66518D"
                                              : "transparent"
                            }

                            contentItem: Text {
                                text: modelData
                                color: monitor.selectedIndex === index
                                       ? "#E9DFFF"
                                       : "#B7B4C9"
                                font.pixelSize: 13
                                font.bold: monitor.selectedIndex === index
                                verticalAlignment: Text.AlignVCenter
                                horizontalAlignment: Text.AlignLeft
                                leftPadding: 12
                                elide: Text.ElideRight
                            }
                        }
                    }

                    Item { Layout.fillHeight: true }

                    Text {
                        text: "Celestial OS 1.0"
                        color: "#77758C"
                        font.pixelSize: 10
                        leftPadding: 8
                    }
                }
            }

            // Pages
            StackLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                currentIndex: monitor.selectedIndex

                // CPU page
                Item {
                    ColumnLayout {
                        anchors.fill: parent
                        spacing: 14

                        Text {
                            text: "CPU"
                            color: "#F0EDFA"
                            font.pixelSize: 22
                            font.bold: true
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 12

                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 108
                                radius: 13
                                color: "#171827"

                                Column {
                                    anchors.fill: parent
                                    anchors.margins: 16
                                    spacing: 7

                                    Text {
                                        text: "CPU UTILIZATION"
                                        color: "#9693AB"
                                        font.pixelSize: 10
                                    }

                                    Text {
                                        text: systemMonitor.cpuUsage.toFixed(1) + "%"
                                        color: "#C4A7FF"
                                        font.pixelSize: 27
                                        font.bold: true
                                    }
                                }
                            }

                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 108
                                radius: 13
                                color: "#171827"

                                Column {
                                    anchors.fill: parent
                                    anchors.margins: 16
                                    spacing: 7

                                    Text {
                                        text: "CPU FREQUENCY"
                                        color: "#9693AB"
                                        font.pixelSize: 10
                                    }

                                    Text {
                                        text: systemMonitor.cpuFrequencyMHz > 0
                                              ? Math.round(systemMonitor.cpuFrequencyMHz) + " MHz"
                                              : "Unavailable"
                                        color: "#8EDFC3"
                                        font.pixelSize: 24
                                        font.bold: true
                                    }
                                }
                            }

                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 108
                                radius: 13
                                color: "#171827"

                                Column {
                                    anchors.fill: parent
                                    anchors.margins: 16
                                    spacing: 7

                                    Text {
                                        text: "LOGICAL CORES"
                                        color: "#9693AB"
                                        font.pixelSize: 10
                                    }

                                    Text {
                                        text: String(systemMonitor.cpuLogicalCores)
                                        color: "#F0EDFA"
                                        font.pixelSize: 27
                                        font.bold: true
                                    }
                                }
                            }
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            radius: 13
                            color: "#171827"

                            ColumnLayout {
                                anchors.fill: parent
                                anchors.margins: 16
                                spacing: 10

                                Text {
                                    text: "CPU HISTORY"
                                    color: "#C8C4D9"
                                    font.pixelSize: 12
                                    font.bold: true
                                }

                                Text {
                                    text: systemMonitor.cpuModel
                                    color: "#9693AB"
                                    font.pixelSize: 11
                                }

                                Canvas {
                                    id: cpuCanvas

                                    Layout.fillWidth: true
                                    Layout.fillHeight: true

                                    property var samples: monitor.cpuHistory

                                    onSamplesChanged: requestPaint()

                                    onPaint: {
                                        var ctx = getContext("2d")
                                        ctx.clearRect(0, 0, width, height)

                                        for (var row = 1; row <= 3; row++) {
                                            ctx.beginPath()
                                            ctx.moveTo(0, height * row / 4)
                                            ctx.lineTo(width, height * row / 4)
                                            ctx.strokeStyle = "#29283C"
                                            ctx.lineWidth = 1
                                            ctx.stroke()
                                        }

                                        if (samples.length < 2)
                                            return

                                        ctx.beginPath()

                                        for (var i = 0; i < samples.length; i++) {
                                            var x = i / (samples.length - 1) * width
                                            var value = Math.max(0, Math.min(100, Number(samples[i])))
                                            var y = height - (value / 100) * height

                                            if (i === 0)
                                                ctx.moveTo(x, y)
                                            else
                                                ctx.lineTo(x, y)
                                        }

                                        ctx.strokeStyle = "#AD8AFF"
                                        ctx.lineWidth = 2
                                        ctx.stroke()
                                    }
                                }

                                Text {
                                    text: "Last 60 samples · approximately one-second refresh"
                                    color: "#77758C"
                                    font.pixelSize: 10
                                }
                            }
                        }
                    }
                }

                // Memory page
                Item {
                    ColumnLayout {
                        anchors.fill: parent
                        spacing: 15

                        Text {
                            text: "Memory"
                            color: "#F0EDFA"
                            font.pixelSize: 22
                            font.bold: true
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 155
                            radius: 13
                            color: "#171827"

                            Column {
                                anchors.fill: parent
                                anchors.margins: 18
                                spacing: 12

                                Text {
                                    text: "PHYSICAL MEMORY"
                                    color: "#9693AB"
                                    font.pixelSize: 11
                                    font.bold: true
                                }

                                Text {
                                    text: monitor.formatBytes(systemMonitor.memoryUsedBytes)
                                          + " used of "
                                          + monitor.formatBytes(systemMonitor.memoryTotalBytes)
                                    color: "#F0EDFA"
                                    font.pixelSize: 23
                                    font.bold: true
                                }

                                Rectangle {
                                    width: parent.width
                                    height: 13
                                    radius: 7
                                    color: "#302C46"

                                    Rectangle {
                                        width: parent.width * monitor.percentage(
                                            systemMonitor.memoryUsedBytes,
                                            systemMonitor.memoryTotalBytes
                                        ) / 100
                                        height: parent.height
                                        radius: 7
                                        color: "#A78BFA"
                                    }
                                }

                                Text {
                                    text: monitor.percentage(
                                        systemMonitor.memoryUsedBytes,
                                        systemMonitor.memoryTotalBytes
                                    ).toFixed(1) + "% used"
                                    color: "#B9A4EA"
                                    font.pixelSize: 12
                                }
                            }
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 115
                            radius: 13
                            color: "#171827"

                            Column {
                                anchors.fill: parent
                                anchors.margins: 18
                                spacing: 8

                                Text {
                                    text: "SWAP MEMORY"
                                    color: "#9693AB"
                                    font.pixelSize: 11
                                    font.bold: true
                                }

                                Text {
                                    text: monitor.formatBytes(systemMonitor.swapUsedBytes)
                                          + " used of "
                                          + monitor.formatBytes(systemMonitor.swapTotalBytes)
                                    color: "#F0EDFA"
                                    font.pixelSize: 20
                                    font.bold: true
                                }

                                Text {
                                    text: monitor.percentage(
                                        systemMonitor.swapUsedBytes,
                                        systemMonitor.swapTotalBytes
                                    ).toFixed(1) + "% used"
                                    color: "#B9A4EA"
                                    font.pixelSize: 12
                                }
                            }
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            radius: 13
                            color: "#171827"

                            Column {
                                anchors.fill: parent
                                anchors.margins: 18
                                spacing: 8

                                Text {
                                    text: "MEMORY HISTORY"
                                    color: "#C8C4D9"
                                    font.pixelSize: 12
                                    font.bold: true
                                }

                                Canvas {
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    property var samples: monitor.memoryHistory

                                    onSamplesChanged: requestPaint()

                                    onPaint: {
                                        var ctx = getContext("2d")
                                        ctx.clearRect(0, 0, width, height)

                                        if (samples.length < 2)
                                            return

                                        ctx.beginPath()

                                        for (var i = 0; i < samples.length; i++) {
                                            var x = i / (samples.length - 1) * width
                                            var y = height - Math.max(0, Math.min(100, Number(samples[i]))) / 100 * height

                                            if (i === 0)
                                                ctx.moveTo(x, y)
                                            else
                                                ctx.lineTo(x, y)
                                        }

                                        ctx.strokeStyle = "#65C9B0"
                                        ctx.lineWidth = 2
                                        ctx.stroke()
                                    }
                                }
                            }
                        }
                    }
                }

                // Applications page
                Item {
                    ColumnLayout {
                        anchors.fill: parent
                        spacing: 10

                        Text {
                            text: "Applications"
                            color: "#F0EDFA"
                            font.pixelSize: 22
                            font.bold: true
                        }

                        Text {
                            text: systemMonitor.applications.length
                                  + " recognized running applications · grouped by application"
                            color: "#9693AB"
                            font.pixelSize: 11
                        }

                        TextField {
                            id: applicationSearch
                            Layout.fillWidth: true
                            placeholderText: "Search applications..."
                            color: "#F0EDFA"
                            placeholderTextColor: "#77758C"

                            background: Rectangle {
                                radius: 9
                                color: "#171827"
                                border.color: "#343149"
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 32
                            spacing: 8

                            Text {
                                text: "APPLICATION"
                                color: "#9693AB"
                                Layout.fillWidth: true
                                font.pixelSize: 10
                            }
                            Text {
                                text: "PROCESSES"
                                color: "#9693AB"
                                Layout.preferredWidth: 70
                                font.pixelSize: 10
                            }
                            Text {
                                text: "CPU"
                                color: "#9693AB"
                                Layout.preferredWidth: 65
                                font.pixelSize: 10
                            }
                            Text {
                                text: "MEMORY"
                                color: "#9693AB"
                                Layout.preferredWidth: 85
                                font.pixelSize: 10
                            }
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            radius: 12
                            color: "#171827"
                            clip: true

                            ScrollView {
                                anchors.fill: parent
                                anchors.margins: 8
                                clip: true

                                Column {
                                    width: parent.width
                                    spacing: 3

                                    Repeater {
                                        model: systemMonitor.applications

                                        delegate: Rectangle {
                                            required property var modelData

                                            property bool matchesSearch:
                                                applicationSearch.text.trim().length === 0
                                                || String(modelData.name).toLowerCase().includes(
                                                    applicationSearch.text.trim().toLowerCase()
                                                )

                                            width: parent.width
                                            height: matchesSearch ? 48 : 0
                                            visible: matchesSearch
                                            radius: 7
                                            color: "#202033"

                                            RowLayout {
                                                anchors.fill: parent
                                                anchors.leftMargin: 12
                                                anchors.rightMargin: 10
                                                spacing: 8
Image {
    source: "image://icons/" + String(modelData.iconName)
    sourceSize.width: 32
    sourceSize.height: 32
    Layout.preferredWidth: 32
    Layout.preferredHeight: 32
    fillMode: Image.PreserveAspectFit
    asynchronous: true
}
                                                Text {
                                                    text: String(modelData.name)
                                                    color: "#E8DFFF"
                                                    font.pixelSize: 12
                                                    font.bold: true
                                                    Layout.fillWidth: true
                                                    elide: Text.ElideRight
                                                }

                                                Text {
                                                    text: String(modelData.processCount)
                                                    color: "#A9A6BC"
                                                    Layout.preferredWidth: 70
                                                    font.pixelSize: 11
                                                }

                                                Text {
                                                    text: Number(modelData.cpuPercent).toFixed(1) + "%"
                                                    color: "#C4A7FF"
                                                    Layout.preferredWidth: 65
                                                    font.pixelSize: 11
                                                }

                                                Text {
                                                    text: Number(modelData.memoryMB).toFixed(1) + " MB"
                                                    color: "#8EDFC3"
                                                    Layout.preferredWidth: 85
                                                    font.pixelSize: 11
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        Text {
                            text: "Memory uses summed resident-set sizes (RSS); shared pages may be counted more than once."
                            color: "#77758C"
                            font.pixelSize: 10
                            wrapMode: Text.WordWrap
                        }
                    }
                }

                // Processes page
                Item {
                    ColumnLayout {
                        anchors.fill: parent
                        spacing: 10

                        Text {
                            text: "Processes"
                            color: "#F0EDFA"
                            font.pixelSize: 22
                            font.bold: true
                        }

                        Text {
                            text: systemMonitor.processCount
                                  + " detected · showing up to 100, sorted by CPU"
                            color: "#9693AB"
                            font.pixelSize: 11
                        }

                        TextField {
                            id: processSearch
                            Layout.fillWidth: true
                            placeholderText: "Search process name or PID..."
                            color: "#F0EDFA"
                            placeholderTextColor: "#77758C"

                            background: Rectangle {
                                radius: 9
                                color: "#171827"
                                border.color: "#343149"
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 32

                            Text { text: "PID"; color: "#9693AB"; Layout.preferredWidth: 75; font.pixelSize: 10 }
                            Text { text: "PROCESS"; color: "#9693AB"; Layout.fillWidth: true; font.pixelSize: 10 }
                            Text { text: "CPU"; color: "#9693AB"; Layout.preferredWidth: 75; font.pixelSize: 10 }
                            Text { text: "MEMORY"; color: "#9693AB"; Layout.preferredWidth: 90; font.pixelSize: 10 }
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            radius: 12
                            color: "#171827"
                            clip: true

                            ScrollView {
                                id: processScroll
                                anchors.fill: parent
                                anchors.margins: 8
                                clip: true

                                Column {
                                    id: processColumn
                                    width: processScroll.width - 20
                                    spacing: 2

                                    Repeater {
                                        model: systemMonitor.processes

                                        delegate: Rectangle {
                                            required property var modelData

                                            property bool matchesSearch:
                                                processSearch.text.trim().length === 0
                                                || String(modelData.name).toLowerCase().includes(
                                                    processSearch.text.trim().toLowerCase()
                                                )
                                                || String(modelData.pid).includes(processSearch.text.trim())

                                            width: processColumn.width
                                            height: matchesSearch ? 39 : 0
                                            visible: matchesSearch
                                            color: "#202033"
                                            radius: 5

                                            RowLayout {
                                                anchors.fill: parent
                                                anchors.leftMargin: 9
                                                anchors.rightMargin: 9

                                                Text {
                                                    text: String(modelData.pid)
                                                    color: "#A9A6BC"
                                                    Layout.preferredWidth: 66
                                                    font.pixelSize: 11
                                                }

                                                Text {
                                                    text: String(modelData.name)
                                                    color: "#E2DDF0"
                                                    Layout.fillWidth: true
                                                    elide: Text.ElideRight
                                                    font.pixelSize: 11
                                                }

                                                Text {
                                                    text: Number(modelData.cpuPercent).toFixed(1) + "%"
                                                    color: "#C4A7FF"
                                                    Layout.preferredWidth: 75
                                                    font.pixelSize: 11
                                                }

                                                Text {
                                                    text: Number(modelData.memoryMB).toFixed(1) + " MB"
                                                    color: "#8EDFC3"
                                                    Layout.preferredWidth: 90
                                                    font.pixelSize: 11
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // GPU page
                Item {
                    ColumnLayout {
                        anchors.fill: parent
                        spacing: 14

                        Text {
                            text: "GPU"
                            color: "#F0EDFA"
                            font.pixelSize: 22
                            font.bold: true
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 125
                            radius: 13
                            color: "#171827"

                            Column {
                                anchors.fill: parent
                                anchors.margins: 18
                                spacing: 8

                                Text {
                                    text: "GRAPHICS PROCESSOR"
                                    color: "#9693AB"
                                    font.pixelSize: 10
                                    font.bold: true
                                }

                                Text {
                                    text: systemMonitor.gpuName
                                    color: "#E8DFFF"
                                    font.pixelSize: 23
                                    font.bold: true
                                }

                                Text {
                                    text: "Driver: " + systemMonitor.gpuDriver
                                    color: "#9693AB"
                                    font.pixelSize: 12
                                }
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 12

                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 110
                                radius: 13
                                color: "#171827"

                                Column {
                                    anchors.fill: parent
                                    anchors.margins: 16
                                    spacing: 8

                                    Text {
                                        text: "ACTUAL GPU FREQUENCY"
                                        color: "#9693AB"
                                        font.pixelSize: 10
                                    }

                                    Text {
                                        text: systemMonitor.gpuFrequencyMHz >= 0
                                              ? systemMonitor.gpuFrequencyMHz + " MHz"
                                              : "Unavailable"
                                        color: "#C4A7FF"
                                        font.pixelSize: 24
                                        font.bold: true
                                    }
                                }
                            }

                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 110
                                radius: 13
                                color: "#171827"

                                Column {
                                    anchors.fill: parent
                                    anchors.margins: 16
                                    spacing: 8

                                    Text {
                                        text: "MAXIMUM FREQUENCY"
                                        color: "#9693AB"
                                        font.pixelSize: 10
                                    }

                                    Text {
                                        text: systemMonitor.gpuMaxFrequencyMHz >= 0
                                              ? systemMonitor.gpuMaxFrequencyMHz + " MHz"
                                              : "Unavailable"
                                        color: "#8EDFC3"
                                        font.pixelSize: 24
                                        font.bold: true
                                    }
                                }
                            }
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            radius: 13
                            color: "#171827"

                            Column {
                                anchors.fill: parent
                                anchors.margins: 20
                                spacing: 12

                                Text {
                                    text: "GPU UTILIZATION"
                                    color: "#C8C4D9"
                                    font.pixelSize: 12
                                    font.bold: true
                                }

                                Text {
                                    text: systemMonitor.gpuUtilizationAvailable
                                          ? systemMonitor.gpuUtilizationText
                                          : "Not available from the current driver telemetry"
                                    color: "#D2C8E8"
                                    font.pixelSize: 15
                                    wrapMode: Text.WordWrap
                                }

                                Text {
                                    text: "Frequency readings are obtained from the Linux graphics driver. Utilization is not estimated."
                                    color: "#9693AB"
                                    font.pixelSize: 11
                                    wrapMode: Text.WordWrap
                                }
                            }
                        }
                    }
                }

                // Storage page
                Item {
                    ColumnLayout {
                        anchors.fill: parent
                        spacing: 12

                        Text {
                            text: "Storage"
                            color: "#F0EDFA"
                            font.pixelSize: 22
                            font.bold: true
                        }

                        Text {
                            text: "Mounted filesystems and available capacity"
                            color: "#9693AB"
                            font.pixelSize: 11
                        }

                        ScrollView {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            clip: true

                            Column {
                                width: parent.width
                                spacing: 10

                                Repeater {
                                    model: systemMonitor.storageVolumes

                                    delegate: Rectangle {
                                        required property var modelData

                                        width: parent.width
                                        height: 126
                                        radius: 12
                                        color: "#171827"

                                        Column {
                                            anchors.fill: parent
                                            anchors.margins: 15
                                            spacing: 8

                                            RowLayout {
                                                width: parent.width

                                                Text {
                                                    text: String(modelData.device)
                                                    color: "#E8DFFF"
                                                    font.pixelSize: 13
                                                    font.bold: true
                                                    Layout.fillWidth: true
                                                    elide: Text.ElideRight
                                                }

                                                Text {
                                                    text: monitor.formatBytes(modelData.totalBytes)
                                                    color: "#A9A6BC"
                                                    font.pixelSize: 11
                                                }
                                            }

                                            Text {
                                                text: "Mount: " + modelData.mountPoints.join(", ")
                                                color: "#9693AB"
                                                font.pixelSize: 10
                                                elide: Text.ElideRight
                                                width: parent.width
                                            }

                                            Rectangle {
                                                width: parent.width
                                                height: 9
                                                radius: 5
                                                color: "#302C46"

                                                Rectangle {
                                                    width: parent.width * monitor.percentage(
                                                        modelData.usedBytes,
                                                        modelData.totalBytes
                                                    ) / 100
                                                    height: parent.height
                                                    radius: 5
                                                    color: "#A78BFA"
                                                }
                                            }

                                            Text {
                                                text: monitor.formatBytes(modelData.usedBytes)
                                                      + " used · "
                                                      + monitor.formatBytes(modelData.availableBytes)
                                                      + " available · "
                                                      + monitor.percentage(
                                                          modelData.usedBytes,
                                                          modelData.totalBytes
                                                      ).toFixed(1) + "%"
                                                color: "#C8C4D9"
                                                font.pixelSize: 11
                                            }

                                            Text {
                                                text: "Filesystem: " + modelData.filesystem
                                                color: "#77758C"
                                                font.pixelSize: 10
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // Network page
                Item {
                    ColumnLayout {
                        anchors.fill: parent
                        spacing: 14

                        Text {
                            text: "Network"
                            color: "#F0EDFA"
                            font.pixelSize: 22
                            font.bold: true
                        }

                        Text {
                            text: "Live transfer rates across active physical interfaces"
                            color: "#9693AB"
                            font.pixelSize: 11
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 12

                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 135
                                radius: 13
                                color: "#171827"

                                Column {
                                    anchors.fill: parent
                                    anchors.margins: 18
                                    spacing: 10

                                    Text {
                                        text: "↓ DOWNLOAD"
                                        color: "#8EDFC3"
                                        font.pixelSize: 11
                                        font.bold: true
                                    }

                                    Text {
                                        text: monitor.formatRate(
                                            systemMonitor.networkDownloadBytesPerSecond
                                        )
                                        color: "#E8DFFF"
                                        font.pixelSize: 25
                                        font.bold: true
                                    }
                                }
                            }

                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 135
                                radius: 13
                                color: "#171827"

                                Column {
                                    anchors.fill: parent
                                    anchors.margins: 18
                                    spacing: 10

                                    Text {
                                        text: "↑ UPLOAD"
                                        color: "#C4A7FF"
                                        font.pixelSize: 11
                                        font.bold: true
                                    }

                                    Text {
                                        text: monitor.formatRate(
                                            systemMonitor.networkUploadBytesPerSecond
                                        )
                                        color: "#E8DFFF"
                                        font.pixelSize: 25
                                        font.bold: true
                                    }
                                }
                            }
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            radius: 13
                            color: "#171827"

                            Column {
                                anchors.fill: parent
                                anchors.margins: 20
                                spacing: 10

                                Text {
                                    text: "NETWORK MONITORING"
                                    color: "#C8C4D9"
                                    font.pixelSize: 12
                                    font.bold: true
                                }

                                Text {
                                    text: "Transfer rates are calculated from Linux network byte counters. The first sample establishes a baseline."
                                    color: "#9693AB"
                                    font.pixelSize: 12
                                    wrapMode: Text.WordWrap
                                }

                                Text {
                                    text: "Rates update approximately once per second."
                                    color: "#8EDFC3"
                                    font.pixelSize: 11
                                }
                            }
                        }
                    }
                }
            }
        }

        Text {
            Layout.fillWidth: true
            text: "Celestial Activity Monitor · System data supplied by Linux"
            color: "#77758C"
            font.pixelSize: 10
            horizontalAlignment: Text.AlignRight
        }
    }
}
