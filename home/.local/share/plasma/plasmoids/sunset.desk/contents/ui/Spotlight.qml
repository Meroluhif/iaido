import QtQuick
import QtQuick.Window
import org.kde.kirigami as Kirigami
import org.kde.layershell as LayerShell
import org.kde.milou as Milou
import "../../../sunset.clock/contents/ui/peek"

// Search in the middle of the screen: apps, open windows, files, settings, sums.
Window {
    id: spot
    property bool open: false
    property bool pending: false

    function toggle() { open ? close_() : show_() }
    function show_() { input.text = ""; visible = true; open = true; input.forceActiveFocus() }
    function close_() { open = false; pending = false; gone.restart() }
    function run(i) {
        if (i < 0 || list.count === 0) { pending = input.text !== "" && results.querying; return }
        if (results.run(results.index(i, 0))) close_()
    }

    color: "transparent"
    flags: Qt.FramelessWindowHint
    width: 800; height: 600
    LayerShell.Window.scope: "dock"
    LayerShell.Window.layer: LayerShell.Window.LayerOverlay
    LayerShell.Window.anchors: LayerShell.Window.AnchorTop | LayerShell.Window.AnchorBottom | LayerShell.Window.AnchorLeft | LayerShell.Window.AnchorRight
    LayerShell.Window.exclusionZone: -1
    LayerShell.Window.keyboardInteractivity: LayerShell.Window.KeyboardInteractivityExclusive
    LayerShell.Window.wantsToBeOnActiveScreen: true

    Timer { id: gone; interval: 190; onTriggered: if (!spot.open) { spot.visible = false; input.text = "" } }

    Milou.ResultsModel {
        id: results
        limit: 8
        queryString: input.text
        onQueryStringChanged: list.currentIndex = 0
        onQueryStringChangeRequested: (q, pos) => { input.text = q; input.cursorPosition = pos }
    }

    MouseArea { anchors.fill: parent; onClicked: spot.close_() }
    Rectangle { anchors.fill: parent; color: "black"; opacity: spot.open ? 0.28 : 0; Behavior on opacity { NumberAnimation { duration: 180 } } }

    Rectangle {
        id: card
        readonly property real listHeight: input.text === "" ? 0 : Math.min(8, list.count) * 58
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height * 0.24
        width: 680
        height: 68 + (listHeight > 0 ? listHeight + 18 : 0)
        radius: 26
        clip: true
        color: "#fd1a1a1a"
        border { width: 1; color: Qt.rgba(1, 1, 1, 0.22) }
        opacity: spot.open ? 1 : 0
        scale: spot.open ? 1 : 0.92
        Behavior on height { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
        Behavior on opacity { NumberAnimation { duration: 160 } }
        Behavior on scale { NumberAnimation { duration: spot.open ? 380 : 170; easing.type: Easing.BezierSpline; easing.bezierCurve: spot.open ? [0.38, 1.21, 0.22, 1, 1, 1] : [0.3, 0, 0.8, 0.15, 1, 1] } }
        MouseArea { anchors.fill: parent }

        Text {
            id: lens
            x: 26; y: 34 - height / 2
            text: "\uf002"; color: Theme.soft
            font { family: "Symbols Nerd Font"; pixelSize: 21 }
        }
        TextInput {
            id: input
            anchors { left: lens.right; leftMargin: 16; right: parent.right; rightMargin: 26 }
            y: 34 - height / 2
            clip: true
            color: "#ffffff"
            selectionColor: "#dedede"; selectedTextColor: "#202020"
            font { family: "Inter"; pixelSize: 22 }
            focus: true
            Keys.onDownPressed: list.incrementCurrentIndex()
            Keys.onUpPressed: list.decrementCurrentIndex()
            Keys.onTabPressed: list.incrementCurrentIndex()
            Keys.onBacktabPressed: list.decrementCurrentIndex()
            Keys.onEscapePressed: spot.close_()
            onTextEdited: spot.pending = false
            onAccepted: spot.run(list.currentIndex)
            Text { visible: input.text === ""; text: "Uygulama, dosya, ayar ara"; color: "#cfcfcf"; font: input.font }
        }
        Rectangle { visible: card.listHeight > 0; x: 18; y: 68; width: parent.width - 36; height: 1; color: Qt.rgba(1, 1, 1, 0.18) }

        ListView {
            id: list
            x: 10; y: 78
            width: parent.width - 20
            height: 8 * 58
            interactive: false
            keyNavigationWraps: true
            model: results
            highlightMoveDuration: 160
            highlightResizeDuration: 0
            highlight: Rectangle { radius: 16; color: Qt.alpha(Theme.accent, 0.3) }
            onCountChanged: {
                if (currentIndex < 0 && count > 0) currentIndex = 0
                if (spot.pending && count > 0) { spot.pending = false; Qt.callLater(spot.run, 0) }
            }
            delegate: MouseArea {
                id: entry
                required property int index
                required property var model
                width: ListView.view.width
                height: 58
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onPositionChanged: list.currentIndex = index
                onClicked: spot.run(index)
                Kirigami.Icon { id: icon; anchors { left: parent.left; leftMargin: 14; verticalCenter: parent.verticalCenter } width: 36; height: 36; source: entry.model.decoration }
                Column {
                    anchors { left: icon.right; leftMargin: 14; right: kind.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
                    spacing: 1
                    Text { width: parent.width; elide: Text.ElideRight; textFormat: Text.PlainText; text: String(entry.model.display ?? "").replace(/<[^>]*>/g, ""); color: "#ffffff"; font { family: "Inter"; pixelSize: 15; weight: Font.DemiBold } }
                    Text { width: parent.width; elide: Text.ElideMiddle; textFormat: Text.PlainText; visible: text !== ""; text: String(entry.model.subtext ?? "").replace(/<[^>]*>/g, ""); color: "#e6e6e6"; font { family: "Inter"; pixelSize: 12 } }
                }
                Text { id: kind; anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter } text: entry.model.category ?? ""; color: "#cfcfcf"; font { family: "Inter"; pixelSize: 11 } }
            }
        }
    }
}
