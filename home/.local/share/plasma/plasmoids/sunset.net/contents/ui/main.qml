import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.networkmanagement as PlasmaNM
import org.kde.plasma.plasma5support as P5
import "../../../sunset.clock/contents/ui/peek"

PlasmoidItem {
    id: root
    Paint { applet: Plasmoid }
    preferredRepresentation: compactRepresentation
    toolTipMainText: "Ağ"
    toolTipSubText: status.activeConnections
    readonly property alias net: net
    readonly property alias links: links
    readonly property bool wired: icon.connectionIcon.includes("wired")
    readonly property bool online: status.connectivity !== 1 && !/disconnected|unavailable|available$/.test(icon.connectionIcon)
    readonly property string glyph: wired ? "\udb80\ude00" : "\uf1eb"
    function run(cmd) { runner.connectSource(cmd) }

    PlasmaNM.Handler { id: net }
    PlasmaNM.EnabledConnections { id: links }
    PlasmaNM.NetworkStatus { id: status }
    PlasmaNM.ConnectionIcon { id: icon; connectivity: status.connectivity }
    P5.DataSource { id: runner; engine: "executable"; onNewData: (source) => disconnectSource(source) }
    onExpandedChanged: if (expanded && links.wirelessEnabled) net.requestScan()

    compactRepresentation: Item {
        Layout.minimumWidth: pill.implicitWidth + 6
        Layout.preferredWidth: pill.implicitWidth + 6
        Layout.maximumWidth: pill.implicitWidth + 6
        Pill {
            id: pill
            anchors.centerIn: parent
            glyph: root.glyph
            tint: root.online ? Theme.soft : Theme.off
            opacity: icon.connecting ? 0.55 : 1
            onClicked: root.expanded = !root.expanded
        }
    }
    fullRepresentation: Networks { center: root }
}
