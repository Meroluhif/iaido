import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.plasma5support as P5
import org.kde.taskmanager as TaskManager
import "../../../sunset.clock/contents/ui/peek"

// Workspace dots. Takes no room while there is only one workspace.
// Its global shortcut (Alt+Space) opens the search window.
PlasmoidItem {
    id: root
    Paint { applet: Plasmoid }
    preferredRepresentation: fullRepresentation
    Hold { applet: Plasmoid; item: root; inline: true }
    readonly property bool several: desks.numberOfDesktops > 1
    toolTipMainText: "Çalışma alanları"
    toolTipSubText: "Meta+N: yeni alan"

    Spotlight { id: spot }
    Connections { target: Plasmoid; function onActivated() { spot.toggle() } }
    TaskManager.VirtualDesktopInfo { id: desks }
    P5.DataSource { id: runner; engine: "executable"; onNewData: (source) => disconnectSource(source) }

    fullRepresentation: Item {
        Follow {}
        readonly property real w: root.several ? row.implicitWidth + 16 : 0
        Layout.minimumWidth: w
        Layout.preferredWidth: w
        Layout.maximumWidth: w
        visible: root.several
        Row {
            id: row
            anchors.centerIn: parent
            spacing: 8
            opacity: root.several ? 1 : 0
            scale: root.several ? 1 : 0.5
            Behavior on opacity { NumberAnimation { duration: 250 } }
            Behavior on scale { NumberAnimation { duration: 350; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.42, 1.67, 0.21, 0.9, 1, 1] } }
            Repeater {
                model: desks.desktopIds
                Rectangle {
                    required property int index
                    required property var modelData
                    readonly property bool current: modelData === desks.currentDesktop
                    anchors.verticalCenter: parent.verticalCenter
                    width: current ? 26 : 10
                    height: 10
                    radius: 5
                    color: current ? Theme.soft : dot.containsMouse ? "#e6e6e6" : "#a6a6a6"
                    Behavior on width { NumberAnimation { duration: 350; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.42, 1.67, 0.21, 0.9, 1, 1] } }
                    Behavior on color { ColorAnimation { duration: 180 } }
                    MouseArea {
                        id: dot
                        anchors.fill: parent
                        anchors.margins: -4
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: runner.connectSource("qdbus6 org.kde.KWin /KWin setCurrentDesktop " + (index + 1))
                    }
                }
            }
        }
    }
}
