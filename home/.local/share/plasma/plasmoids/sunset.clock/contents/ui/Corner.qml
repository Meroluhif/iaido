import QtQuick
import QtQuick.Window
import org.kde.layershell as LayerShell
import org.kde.plasma.plasmoid
import org.kde.taskmanager as TaskManager
import "peek"

// With a maximized or full screen window the panels slide away. Then a small clock
// stays in the upper right corner, and the upper edge brings all panels back.
Item {
    id: corner
    required property date now
    readonly property rect area: Plasmoid.containment.screenGeometry
    readonly property var where: Qt.application.screens.find(s => s.virtualX === area.x && s.virtualY === area.y) ?? null
    property int big: 0
    property int full: 0
    onFullChanged: Peek.full = full > 0
    readonly property bool covered: big + full > 0 && !(Peek.game && full > 0)

    TaskManager.VirtualDesktopInfo { id: desks }
    TaskManager.ActivityInfo { id: acts }
    TaskManager.TasksModel {
        id: tasks
        filterByScreen: true
        screenGeometry: corner.area
        filterByVirtualDesktop: true
        virtualDesktop: desks.currentDesktop
        filterByActivity: true
        activity: acts.currentActivity
        groupMode: TaskManager.TasksModel.GroupDisabled
    }
    Instantiator {
        model: tasks
        delegate: QtObject {
            required property var model
            readonly property bool isFull: model.IsWindow === true && !model.IsMinimized && model.IsFullScreen === true
            readonly property bool isBig: model.IsWindow === true && !model.IsMinimized && !isFull && model.IsMaximized === true
            onIsFullChanged: corner.full += isFull ? 1 : -1
            onIsBigChanged: corner.big += isBig ? 1 : -1
            Component.onDestruction: { if (isFull) corner.full--; if (isBig) corner.big-- }
        }
    }

    Window {
        transientParent: null       // otherwise the clock panel counts these as its own popups and stays
        visible: corner.covered
        width: corner.area.width; height: 2
        color: "transparent"
        flags: Qt.FramelessWindowHint | Qt.WindowDoesNotAcceptFocus
        screen: corner.where
        LayerShell.Window.scope: "sunset-edge"
        LayerShell.Window.layer: LayerShell.Window.LayerOverlay
        LayerShell.Window.anchors: LayerShell.Window.AnchorTop | LayerShell.Window.AnchorLeft | LayerShell.Window.AnchorRight
        LayerShell.Window.exclusionZone: -1
        LayerShell.Window.keyboardInteractivity: LayerShell.Window.KeyboardInteractivityNone
        onVisibleChanged: if (!visible) Peek.edge = false
        HoverHandler { onHoveredChanged: Peek.edge = hovered }
    }
    Window {
        transientParent: null       // otherwise the clock panel counts these as its own popups and stays
        visible: corner.covered && (!Peek.open || chip.opacity > 0.01)
        width: chip.width; height: chip.height
        color: "transparent"
        flags: Qt.FramelessWindowHint | Qt.WindowTransparentForInput | Qt.WindowDoesNotAcceptFocus
        screen: corner.where
        LayerShell.Window.scope: "sunset-clock"
        LayerShell.Window.layer: LayerShell.Window.LayerOverlay
        LayerShell.Window.anchors: LayerShell.Window.AnchorTop | LayerShell.Window.AnchorRight
        LayerShell.Window.exclusionZone: -1
        LayerShell.Window.keyboardInteractivity: LayerShell.Window.KeyboardInteractivityNone
        Item {
            id: chip
            width: label.implicitWidth + 28; height: 29
            opacity: corner.covered && !Peek.open ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 220 } }
            Rectangle {            // full screen: the app may have its own buttons here
                visible: corner.full > 0
                anchors { fill: parent; margins: 3 }
                radius: height / 2
                color: "#e61a1a1a"
            }
            Text {
                id: label
                anchors.centerIn: parent
                text: Qt.locale().toString(corner.now, "HH:mm")
                color: "#f0e6e8"
                style: Text.Outline
                styleColor: "#90000000"
                font { family: "Inter"; pixelSize: 14; weight: Font.DemiBold; features: { "tnum": 1 } }
            }
        }
    }
}
