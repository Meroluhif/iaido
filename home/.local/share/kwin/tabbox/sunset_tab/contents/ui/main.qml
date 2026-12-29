import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.kwin as KWin
import org.kde.plasma.core as PlasmaCore

// A row of live previews: the chosen window springs up while the row glides under it.
KWin.TabBoxSwitcher {
    id: tabBox

    Instantiator {
        active: tabBox.visible
        delegate: PlasmaCore.Dialog {
            location: PlasmaCore.Types.Floating
            backgroundHints: PlasmaCore.Dialog.NoBackground
            visible: true
            flags: Qt.ToolTip | Qt.X11BypassWindowManagerHint
            x: tabBox.screenGeometry.x + (tabBox.screenGeometry.width - box.width) / 2
            y: tabBox.screenGeometry.y + (tabBox.screenGeometry.height - box.height) / 2

            mainItem: FocusScope {
                id: box
                focus: true
                // KWin hands every key except Tab to this window while Alt is held
                Keys.onPressed: event => {
                    const n = row.count
                    if (n < 1) return
                    if (event.key === Qt.Key_Left || event.key === Qt.Key_Up) tabBox.currentIndex = (tabBox.currentIndex - 1 + n) % n
                    else if (event.key === Qt.Key_Right || event.key === Qt.Key_Down) tabBox.currentIndex = (tabBox.currentIndex + 1) % n
                    else return
                    event.accepted = true
                }
                readonly property int cell: 270
                readonly property int shown: Math.max(1, Math.min(row.count, Math.floor((tabBox.screenGeometry.width * 0.86 - 40) / cell)))
                width: Math.max(420, shown * cell + 40)
                height: 290

                Rectangle {
                    id: card
                    anchors.fill: parent
                    radius: 26
                    color: Qt.rgba(26 / 255, 26 / 255, 26 / 255, 0.98)
                    border { width: 1; color: Qt.rgba(1, 1, 1, 0.24) }
                    opacity: 0
                    scale: 0.86
                    Component.onCompleted: { opacity = 1; scale = 1 }
                    Behavior on opacity { NumberAnimation { duration: 140 } }
                    Behavior on scale { NumberAnimation { duration: 380; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.38, 1.21, 0.22, 1, 1, 1] } }

                    ListView {
                        id: row
                        anchors { fill: parent; margins: 20; bottomMargin: 50 }
                        orientation: ListView.Horizontal
                        clip: true
                        interactive: false
                        model: tabBox.model
                        focus: true
                        keyNavigationEnabled: false
                        // one way only: writing back here made a new list pick window 0, the current one
                        Component.onCompleted: currentIndex = tabBox.currentIndex
                        onCountChanged: currentIndex = tabBox.currentIndex
                        Connections { target: tabBox; function onCurrentIndexChanged() { row.currentIndex = tabBox.currentIndex } }
                        preferredHighlightBegin: (width - box.cell) / 2
                        preferredHighlightEnd: (width + box.cell) / 2
                        highlightRangeMode: count > box.shown ? ListView.ApplyRange : ListView.NoHighlightRange
                        highlightMoveDuration: 300
                        highlightMoveVelocity: -1
                        highlightResizeDuration: 0
                        highlight: Item {
                            Rectangle { anchors { fill: parent; margins: 4 } radius: 20; color: Qt.rgba(1, 1, 1, 0.16); border { width: 2; color: Kirigami.Theme.highlightColor } }
                        }
                        delegate: MouseArea {
                            id: item
                            required property int index
                            required property var model
                            readonly property bool current: ListView.isCurrentItem
                            width: box.cell
                            height: ListView.view.height
                            onClicked: tabBox.model.activate(index)

                            Item {
                                id: preview
                                anchors { fill: parent; margins: 18; bottomMargin: 26 }
                                scale: item.current ? 1.04 : 0.86
                                opacity: item.current ? 1 : 0.7
                                Behavior on scale { NumberAnimation { duration: 350; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.42, 1.67, 0.21, 0.9, 1, 1] } }
                                Behavior on opacity { NumberAnimation { duration: 200 } }
                                KWin.WindowThumbnail { anchors.fill: parent; wId: item.model.windowId }
                            }
                            Kirigami.Icon {
                                anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 8 }
                                width: 42; height: 42
                                source: item.model.icon
                                scale: item.current ? 1.18 : 0.9
                                Behavior on scale { NumberAnimation { duration: 350; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.42, 1.67, 0.21, 0.9, 1, 1] } }
                            }
                        }
                    }
                    Text {
                        id: caption
                        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 24; bottomMargin: 17 }
                        horizontalAlignment: Text.AlignHCenter
                        elide: Text.ElideMiddle
                        textFormat: Text.PlainText
                        text: row.currentItem ? row.currentItem.model.caption : ""
                        color: "#ffffff"
                        font { family: "Inter"; pixelSize: 15; weight: Font.DemiBold }
                        onTextChanged: pop.restart()
                        NumberAnimation { id: pop; target: caption; property: "opacity"; from: 0; to: 1; duration: 200 }
                    }
                }
            }
        }
    }
}
