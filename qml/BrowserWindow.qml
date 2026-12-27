import QtQuick
import QtQuick.Window
import QtQuick.Controls
import QtQuick.Layouts
import QtWebEngine

Window {
    id: browserWindow

    width: 1180
    height: 760
    minimumWidth: 900
    minimumHeight: 600
    visible: false
    title: "Celestial Browser"
    color: "#090710"

    property var tabs: [
        { id: 1, title: "Celestial Home", url: "about:blank" }
    ]
    property int activeTab: 0
    property int nextTabId: 2
    property bool sidePanelOpen: false
    property string sidePanel: "bookmarks"

    function navigateAddress(text) {
        var value = text.trim()
        if (value.length === 0)
            return

        var url = value
        if (!value.match(/^([a-zA-Z][a-zA-Z0-9+.-]*):\/\//)) {
            if (value.indexOf(".") >= 0 && value.indexOf(" ") < 0)
                url = "https://" + value
            else
                url = "https://duckduckgo.com/?q=" + encodeURIComponent(value)
        }

        tabs[activeTab].url = url
        tabs = tabs.slice()
        addressField.text = url

        var view = viewRepeater.itemAt(activeTab)
        if (view && view.item)
            view.item.url = url
    }

    function reloadActive() {
        var view = viewRepeater.itemAt(activeTab)
        if (view && view.item)
            view.item.reload()
    }

    function goBack() {
        var view = viewRepeater.itemAt(activeTab)
        if (view && view.item)
            view.item.goBack()
    }

    function goForward() {
        var view = viewRepeater.itemAt(activeTab)
        if (view && view.item)
            view.item.goForward()
    }

    function addTab(url) {
        tabs.push({
            id: nextTabId,
            title: "Celestial Home",
            url: url || "about:blank"
        })
        nextTabId++
        activeTab = tabs.length - 1
        tabs = tabs.slice()
        addressField.text = url || ""
        Qt.callLater(() => {
            var view = viewRepeater.itemAt(activeTab)
            if (view && view.item)
                view.item.url = url || "about:blank"
        })
    }

    function closeTab(index) {
        if (tabs.length === 1) {
            tabs = [{ id: nextTabId++, title: "Celestial Home", url: "about:blank" }]
            activeTab = 0
        } else {
            if (index < activeTab)
                activeTab--
            tabs.splice(index, 1)
            tabs = tabs.slice()
            activeTab = Math.max(0, Math.min(activeTab, tabs.length - 1))
        }
    }

    Component {
        id: webViewComponent

        WebEngineView {
            property int tabId: -1

            profile: browserProfile
            url: "about:blank"
            backgroundColor: "#0C0912"

            onUrlChanged: {
                for (var i = 0; i < tabs.length; i++) {
                    if (tabs[i].id === tabId) {
                        tabs[i].url = String(url)
                        if (i === activeTab)
                            addressField.text = url
                        break
                    }
                }
                tabs = tabs.slice()
            }

            onTitleChanged: {
                if (title.length > 0) {
                    for (var i = 0; i < tabs.length; i++) {
                        if (tabs[i].id === tabId) {
                            tabs[i].title = title
                            break
                        }
                    }
                    tabs = tabs.slice()
                }
            }

            onLoadingChanged: (request) => {
                if (request.status === WebEngineView.LoadSucceededStatus) {
                    browserManager.recordHistory(title || String(url), String(url))
                }
            }

        }
    }

    Rectangle {
        anchors.fill: parent
        color: "#090710"

        Rectangle {
            anchors.fill: parent
            color: "#21152F"
            opacity: 0.42
        }

        ColumnLayout {
            anchors.fill: parent
            spacing: 0

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 104
                color: "#C91B1728"
                border.width: 1
                border.color: "#402D4A6A"

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 10
                    spacing: 8

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 38
                        spacing: 7

                        Repeater {
                            id: tabRepeater
                            model: tabs

                            delegate: Rectangle {
                                required property var modelData
                                required property int index
                                width: Math.max(
                                    120,
                                    Math.min(
                                        190,
                                        (browserWindow.width - 260)
                                        / Math.max(tabs.length, 1)
                                    )
                                )
                                height: 36
                                radius: 12
                                color: activeTab === index
                                       ? "#623F7AAB"
                                       : tabMouse.containsMouse ? "#462F55" : "#30263D"
                                border.width: 1
                                border.color: activeTab === index
                                              ? "#93C6A9FF"
                                              : "#543C69"

                                Text {
                                    anchors.left: parent.left
                                    anchors.leftMargin: 12
                                    anchors.right: closeTabButton.left
                                    anchors.rightMargin: 6
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: modelData.title
                                    color: "#EDE7F6"
                                    font.pixelSize: 11
                                    elide: Text.ElideRight
                                }

                                Button {
                                    id: closeTabButton
                                    anchors.right: parent.right
                                    anchors.rightMargin: 5
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 22
                                    height: 22
                                    text: "×"
                                    onClicked: closeTab(index)
                                    background: Rectangle {
                                        radius: 11
                                        color: parent.down ? "#604681" : "transparent"
                                    }
                                    contentItem: Text {
                                        text: parent.text
                                        color: "#CDBDFF"
                                        horizontalAlignment: Text.AlignHCenter
                                        verticalAlignment: Text.AlignVCenter
                                    }
                                }

                                MouseArea {
                                    id: tabMouse
                                    anchors.fill: parent
                                    anchors.rightMargin: 24
                                    hoverEnabled: true
                                    onClicked: {
                                        activeTab = index
                                        var view = viewRepeater.itemAt(index)
                                        if (view && view.item)
                                            addressField.text =
                                                String(view.item.url)
                                    }
                                }
                            }
                        }

                        Button {
                            text: "+"
                            Layout.preferredWidth: 34
                            Layout.preferredHeight: 34
                            onClicked: addTab("about:blank")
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
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        Button {
                            text: "‹"
                            Layout.preferredWidth: 34
                            Layout.preferredHeight: 34
                            onClicked: goBack()
                            background: Rectangle {
                                radius: 10
                                color: parent.down ? "#604681" : "#403057"
                                border.width: 1
                                border.color: "#74624E96"
                            }
                            contentItem: Text {
                                text: parent.text
                                color: "#D9C7FF"
                                font.pixelSize: 18
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                            }
                        }

                        Button {
                            text: "›"
                            Layout.preferredWidth: 34
                            Layout.preferredHeight: 34
                            onClicked: goForward()
                            background: Rectangle {
                                radius: 10
                                color: parent.down ? "#604681" : "#403057"
                                border.width: 1
                                border.color: "#74624E96"
                            }
                            contentItem: Text {
                                text: parent.text
                                color: "#D9C7FF"
                                font.pixelSize: 18
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                            }
                        }

                        Button {
                            text: "↻"
                            Layout.preferredWidth: 34
                            Layout.preferredHeight: 34
                            onClicked: reloadActive()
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

                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 38
                            radius: 12
                            color: "#241A31"
                            border.width: 1
                            border.color: addressField.activeFocus
                                          ? "#A1C6B2FF"
                                          : "#5D4A73"

                            TextField {
                                id: addressField
                                anchors.fill: parent
                                anchors.leftMargin: 12
                                anchors.rightMargin: 12
                                placeholderText: "Search or enter address"
                                color: "#F1ECFF"
                                placeholderTextColor: "#81798F"
                                background: Item {}
                                Keys.onReturnPressed:
                                    navigateAddress(addressField.text)
                                Keys.onEnterPressed:
                                    navigateAddress(addressField.text)
                            }
                        }

                        Button {
                            text: "★"
                            Layout.preferredWidth: 36
                            Layout.preferredHeight: 34
                            onClicked: {
                                var view = viewRepeater.itemAt(activeTab)
                                if (view && view.item)
                                    browserManager.addBookmark(
                                        view.item.title || "Bookmark",
                                        String(view.item.url)
                                    )
                            }
                            background: Rectangle {
                                radius: 10
                                color: parent.down ? "#604681" : "#403057"
                                border.width: 1
                                border.color: "#74624E96"
                            }
                            contentItem: Text {
                                text: parent.text
                                color: "#F0DFA2"
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                            }
                        }

                        Button {
                            text: "≡"
                            Layout.preferredWidth: 36
                            Layout.preferredHeight: 34
                            onClicked: {
                                sidePanelOpen = !sidePanelOpen
                                sidePanel = "bookmarks"
                            }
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
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 0

                Rectangle {
                    visible: sidePanelOpen
                    Layout.preferredWidth: Math.min(260, browserWindow.width * 0.28)
                    Layout.fillHeight: true
                    color: "#E91B1728"
                    border.width: 1
                    border.color: "#402D4A6A"

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 14
                        spacing: 10

                        RowLayout {
                            Layout.fillWidth: true

                            Button {
                                text: "Bookmarks"
                                onClicked: sidePanel = "bookmarks"
                                background: Rectangle {
                                    radius: 8
                                    color: sidePanel === "bookmarks"
                                           ? "#623F7AAB" : "transparent"
                                }
                                contentItem: Text {
                                    text: parent.text
                                    color: "#EDE7F6"
                                    horizontalAlignment: Text.AlignHCenter
                                }
                            }

                            Button {
                                text: "History"
                                onClicked: sidePanel = "history"
                                background: Rectangle {
                                    radius: 8
                                    color: sidePanel === "history"
                                           ? "#623F7AAB" : "transparent"
                                }
                                contentItem: Text {
                                    text: parent.text
                                    color: "#EDE7F6"
                                    horizontalAlignment: Text.AlignHCenter
                                }
                            }

                            Button {
                                text: "Downloads"
                                onClicked: sidePanel = "downloads"
                                background: Rectangle {
                                    radius: 8
                                    color: sidePanel === "downloads"
                                           ? "#623F7AAB" : "transparent"
                                }
                                contentItem: Text {
                                    text: parent.text
                                    color: "#EDE7F6"
                                    horizontalAlignment: Text.AlignHCenter
                                }
                            }
                        }

                        ListView {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            clip: true
                            spacing: 6
                            model: sidePanel === "bookmarks"
                                   ? browserManager.bookmarks
                                   : sidePanel === "history"
                                     ? browserManager.history
                                     : browserManager.downloads

                            delegate: Rectangle {
                                required property var modelData
                                width: ListView.view.width
                                height: 58
                                radius: 10
                                color: sideMouse.containsMouse ? "#493458" : "#30263D"
                                border.width: 1
                                border.color: "#4E3C61"

                                ColumnLayout {
                                    anchors.fill: parent
                                    anchors.margins: 10
                                    spacing: 2

                                    Text {
                                        text: modelData.title || modelData.name || "Download"
                                        color: "#EEE8FA"
                                        font.pixelSize: 11
                                        elide: Text.ElideRight
                                        Layout.fillWidth: true
                                    }
                                    Text {
                                        text: modelData.url || modelData.state || ""
                                        color: "#9A92AD"
                                        font.pixelSize: 9
                                        elide: Text.ElideRight
                                        Layout.fillWidth: true
                                    }
                                }

                                MouseArea {
                                    id: sideMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    onClicked: {
                                        if (modelData.url)
                                            navigateAddress(modelData.url)
                                    }
                                }
                            }

                            Text {
                                anchors.centerIn: parent
                                visible: (sidePanel === "bookmarks"
                                          && browserManager.bookmarks.length === 0)
                                         || (sidePanel === "history"
                                             && browserManager.history.length === 0)
                                         || (sidePanel === "downloads"
                                             && browserManager.downloads.length === 0)
                                text: "No " + sidePanel
                                color: "#81798F"
                            }
                        }

                        Button {
                            visible: sidePanel === "history"
                            text: "Clear History"
                            Layout.fillWidth: true
                            onClicked: browserManager.clearHistory()
                        }

                        Button {
                            visible: sidePanel === "downloads"
                            text: "Clear Downloads"
                            Layout.fillWidth: true
                            onClicked: browserManager.clearDownloads()
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    color: "#0C0912"

                    StackLayout {
                        id: browserStack
                        anchors.fill: parent
                        currentIndex: activeTab

                        Repeater {
                            id: viewRepeater
                            model: tabs

                            delegate: Loader {
                                required property var modelData
                                sourceComponent: webViewComponent
                                onLoaded: {
                                    item.tabId = modelData.id
                                    item.url = modelData.url
                                }
                            }
                        }
                    }

                    Rectangle {
                        visible: tabs[activeTab].url === "about:blank"
                        anchors.fill: parent
                        color: "#EE100D1A"

                        ColumnLayout {
                            anchors.centerIn: parent
                            width: 520
                            spacing: 16

                            Rectangle {
                                width: 70
                                height: 70
                                radius: 22
                                Layout.alignment: Qt.AlignHCenter
                                color: "#553B6F99"
                                border.width: 1
                                border.color: "#93C6A9FF"

                                Text {
                                    anchors.centerIn: parent
                                    text: "◉"
                                    color: "#CDBDFF"
                                    font.pixelSize: 32
                                }
                            }

                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                text: "Celestial"
                                color: "#F1ECFF"
                                font.pixelSize: 34
                                font.bold: true
                            }

                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                text: "Search or enter a web address"
                                color: "#AAA3BC"
                                font.pixelSize: 13
                            }

                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 52
                                radius: 16
                                color: "#241A31"
                                border.width: 1
                                border.color: homeSearch.activeFocus
                                              ? "#A1C6B2FF"
                                              : "#5D4A73"

                                TextField {
                                    id: homeSearch
                                    anchors.fill: parent
                                    anchors.leftMargin: 16
                                    anchors.rightMargin: 16
                                    placeholderText: "Search with DuckDuckGo"
                                    color: "#F1ECFF"
                                    placeholderTextColor: "#81798F"
                                    background: Item {}
                                    Keys.onReturnPressed:
                                        navigateAddress(homeSearch.text)
                                    Keys.onEnterPressed:
                                        navigateAddress(homeSearch.text)
                                }
                            }
                        }
                    }
                }
            }
        }
    }

}
