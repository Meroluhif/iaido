import QtQuick
import QtQuick.Window
import org.kde.layershell as LayerShell
// Lives in one widget of a top panel. Tells Peek when the pointer is over that panel,
// and lifts the panel above a full screen window while it is called down.
Item {
    id: follow
    readonly property var panel: follow.Window.window
    readonly property bool over: hover.hovered
    readonly property bool lift: Peek.open && Peek.full
    onOverChanged: Peek.hovers += over ? 1 : -1
    onLiftChanged: if (panel) panel.LayerShell.Window.layer = lift ? LayerShell.Window.LayerOverlay : LayerShell.Window.LayerTop
    Component.onDestruction: if (over) Peek.hovers -= 1
    HoverHandler { id: hover; parent: follow.panel?.contentItem ?? follow }
}
