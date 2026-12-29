import QtQuick
import org.kde.plasma.core as PlasmaCore
// Keeps this widget's panel down while Peek is open. Plasma itself changes the status
// when a popup opens, so it is set by hand and not bound.
Item {
    id: hold
    required property var applet
    required property var item
    property bool inline: false        // shown right in the panel: Plasma always calls that "expanded"
    function sync() {
        if (Peek.open) applet.status = PlasmaCore.Types.RequiresAttentionStatus
        else if (inline || !item.expanded) applet.status = PlasmaCore.Types.ActiveStatus
    }
    Connections { target: Peek; function onOpenChanged() { hold.sync() } }
    Connections { target: hold.item; function onExpandedChanged() { Qt.callLater(hold.sync) } }
}
