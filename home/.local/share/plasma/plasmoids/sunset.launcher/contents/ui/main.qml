import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.kirigami as Kirigami
import org.kde.kitemmodels as KItemModels
import org.kde.plasma.private.kicker as Kicker
import "../../../sunset.clock/contents/ui/peek"

PlasmoidItem {
    id: root
    Paint { applet: Plasmoid }
    preferredRepresentation: compactRepresentation
    toolTipMainText: "Uygulamalar"
    toolTipSubText: ""
    property var apps: null

    Kicker.RootModel {
        id: rootModel
        autoPopulate: false
        appNameFormat: 0
        flat: true
        sorted: true
        showSeparators: false
        appletInterface: root
        showAllApps: true
        showAllAppsCategorized: false
        showTopLevelItems: false
        showRecentApps: false
        showRecentDocs: false
        showPowerSession: false
        showFavoritesPlaceholder: false
        onCountChanged: root.apps = modelForRow(0)
        onRefreshed: root.apps = modelForRow(0)
        Component.onCompleted: refresh()
    }

    compactRepresentation: MouseArea {
        id: button
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.expanded = !root.expanded
        Text {
            anchors.centerIn: parent
            text: "\uf00a"
            color: root.expanded ? "#ffffff" : Theme.soft
            font.family: "Symbols Nerd Font"
            font.pixelSize: Math.min(parent.width, parent.height) * 0.5
            scale: button.pressed ? 0.86 : button.containsMouse ? 1.12 : 1
            Behavior on scale { NumberAnimation { duration: 350; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.42, 1.67, 0.21, 0.9, 1, 1] } }
        }
    }

    fullRepresentation: Item {
        id: view
        Layout.minimumWidth: 500
        Layout.preferredWidth: 500
        Layout.maximumWidth: 500
        Layout.minimumHeight: 560
        Layout.preferredHeight: 560
        Layout.maximumHeight: 560

        function launch() {
            if (list.currentIndex < 0) return
            const row = found.mapToSource(found.index(list.currentIndex, 0)).row
            root.expanded = false
            root.apps.trigger(row, "", null)
        }
        function fold(s) { return (s || "").toLocaleLowerCase(Qt.locale("tr_TR")).replace(/ı/g, "i") }

        Connections {
            target: root
            function onExpandedChanged() {
                if (!root.expanded) return
                input.text = ""
                list.currentIndex = 0
                list.positionViewAtBeginning()
                input.forceActiveFocus()
                intro.restart()
            }
        }
        Component.onCompleted: input.forceActiveFocus()

        KItemModels.KSortFilterProxyModel {
            id: found
            sourceModel: root.apps
            property string query: view.fold(input.text.trim())
            property bool byName: true
            function named(row, parent) { return name(row, parent).includes(" " + query) }
            function name(row, parent) { return " " + view.fold(sourceModel.data(parent ? sourceModel.index(row, 0, parent) : sourceModel.index(row, 0), Qt.DisplayRole)) }
            onQueryChanged: {
                // word starts in names first; otherwise anywhere in name or description
                byName = false
                for (let r = 0; sourceModel && r < sourceModel.rowCount() && !byName; ++r) byName = named(r)
                invalidateFilter()
                list.currentIndex = 0
            }
            filterRowCallback: (row, parent) => {
                if (query === "") return true
                return byName ? named(row, parent)
                              : name(row, parent).includes(query) || view.fold(sourceModel.data(sourceModel.index(row, 0, parent), Qt.UserRole + 1)).includes(query)
            }
        }

        ColumnLayout {
            id: body
            anchors.fill: parent
            anchors.margins: 6
            spacing: 10
            transform: Translate { id: shift }
            ParallelAnimation {
                id: intro
                NumberAnimation { target: shift; property: "y"; from: 70; to: 0; duration: 500; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.38, 1.21, 0.22, 1, 1, 1] }
                NumberAnimation { target: body; property: "opacity"; from: 0; to: 1; duration: 200 }
            }

            ListView {
                id: list
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: 2
                reuseItems: true
                boundsBehavior: Flickable.StopAtBounds
                model: found
                highlightMoveDuration: 200
                highlightResizeDuration: 0
                highlight: Rectangle { radius: 14; color: Qt.rgba(1, 1, 1, 0.13) }
                delegate: MouseArea {
                    id: entry
                    required property int index
                    required property var model
                    width: ListView.view.width
                    height: 56
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onPositionChanged: list.currentIndex = index
                    onClicked: { list.currentIndex = index; view.launch() }
                    Kirigami.Icon {
                        id: icon
                        anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
                        width: 34; height: 34
                        source: entry.model.decoration
                    }
                    Column {
                        anchors { left: icon.right; leftMargin: 14; right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                        spacing: 2
                        Text {
                            width: parent.width; elide: Text.ElideRight; textFormat: Text.PlainText
                            text: entry.model.display ?? ""
                            color: "#ffffff"; font { family: "Inter"; pixelSize: 14; weight: Font.DemiBold }
                        }
                        Text {
                            width: parent.width; elide: Text.ElideRight; textFormat: Text.PlainText
                            visible: text !== ""
                            text: entry.model.description ?? ""
                            color: "#e6e6e6"; font { family: "Inter"; pixelSize: 12 }
                        }
                    }
                }
                Text {
                    anchors.centerIn: parent
                    visible: list.count === 0
                    text: "Uygulama bulunamadı"
                    color: "#e6e6e6"; font { family: "Inter"; pixelSize: 14 }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 46
                radius: 23
                color: Qt.rgba(1, 1, 1, 0.1)
                Text {
                    id: lens
                    anchors { left: parent.left; leftMargin: 18; verticalCenter: parent.verticalCenter }
                    text: "\uf002"; color: "#e6e6e6"; font { family: "Symbols Nerd Font"; pixelSize: 15 }
                }
                TextInput {
                    id: input
                    anchors { left: lens.right; leftMargin: 12; right: parent.right; rightMargin: 18; verticalCenter: parent.verticalCenter }
                    clip: true
                    color: "#ffffff"
                    selectionColor: "#8c8c8c"
                    font { family: "Inter"; pixelSize: 14 }
                    Keys.onDownPressed: list.incrementCurrentIndex()
                    Keys.onUpPressed: list.decrementCurrentIndex()
                    Keys.onEscapePressed: root.expanded = false
                    onAccepted: view.launch()
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: input.text === ""
                        text: "Uygulama ara"
                        color: "#cfcfcf"; font: input.font
                    }
                }
            }
        }
    }
}
