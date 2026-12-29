import QtQuick
// One in every widget: joins its stored colour with the shared Theme.
Item {
    id: paint
    required property var applet
    readonly property string mine: applet.configuration.accent ?? ""
    property bool ready: false
    onMineChanged: if (ready && mine !== Theme.chosen) Theme.chosen = mine
    Connections {
        target: Theme
        function onChosenChanged() { if (paint.applet.configuration.accent !== Theme.chosen) paint.applet.configuration.accent = Theme.chosen }
    }
    Component.onCompleted: {
        if (mine !== "") Theme.chosen = mine
        else if (Theme.chosen !== "") applet.configuration.accent = Theme.chosen
        ready = true
    }
}
