import QtQuick
import QtQuick.Controls as QQC
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

// Drag to sort, switch to show or hide. Reads and gives back a text like "a,-b,c".
ColumnLayout {
    id: order
    property string title
    property string hint
    property var names: ({})           // id: [glyph, name]
    property string value
    signal edited(string text)
    spacing: 4
    function text() { const t = []; for (let i = 0; i < items.count; i++) t.push((items.get(i).on ? "" : "-") + items.get(i).key); return t.join(",") }
    function load() {
        const want = Theme.order(value, Object.keys(names))
        if (items.count && text() === want.map(o => (o.on ? "" : "-") + o.id).join(",")) return
        items.clear()
        for (const o of want) items.append({ key: o.id, on: o.on })
    }
    onValueChanged: load()
    Component.onCompleted: load()
    ListModel { id: items }

    Kirigami.Heading { text: order.title; level: 3 }
    QQC.Label { visible: text !== ""; Layout.fillWidth: true; wrapMode: Text.Wrap; text: order.hint; opacity: 0.7 }
    ListView {
        id: view
        Layout.fillWidth: true
        implicitHeight: items.count * 40
        interactive: false
        model: items
        moveDisplaced: Transition { NumberAnimation { properties: "y"; duration: 160; easing.type: Easing.OutCubic } }
        delegate: Item {
            id: slot
            required property int index
            required property string key
            required property bool on
            width: ListView.view.width
            height: 40
            Rectangle {
                id: line
                width: slot.width; height: 36; radius: 10
                color: Qt.alpha(Kirigami.Theme.textColor, 0.07)
                RowLayout {
                    anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                    spacing: 10
                    Kirigami.ListItemDragHandle {
                        listItem: line
                        listView: view
                        onMoveRequested: (from, to) => items.move(from, to, 1)
                        onDropped: order.edited(order.text())
                        Text { anchors.centerIn: parent; text: "\udb80\udddb"; color: Kirigami.Theme.textColor; opacity: 0.6; font { family: "Symbols Nerd Font"; pixelSize: 18 } }
                    }
                    Text { Layout.preferredWidth: 22; horizontalAlignment: Text.AlignHCenter; text: order.names[slot.key]?.[0] ?? ""; color: Theme.soft; opacity: slot.on ? 1 : 0.4; font { family: "Symbols Nerd Font"; pixelSize: 15 } }
                    QQC.Label { Layout.fillWidth: true; text: order.names[slot.key]?.[1] ?? slot.key; opacity: slot.on ? 1 : 0.5; elide: Text.ElideRight }
                    QQC.Switch { checked: slot.on; onToggled: { items.setProperty(slot.index, "on", checked); order.edited(order.text()) } }
                }
            }
        }
    }
}
