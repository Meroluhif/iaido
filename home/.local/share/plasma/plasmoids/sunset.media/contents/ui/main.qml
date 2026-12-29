import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import QtWebSockets
import org.kde.plasma.plasmoid
import org.kde.kirigami as Kirigami
import org.kde.plasma.private.mpris as Mpris
import "../../../sunset.clock/contents/ui/peek"

PlasmoidItem {
    id: root
    Paint { applet: Plasmoid }
    preferredRepresentation: compactRepresentation
    toolTipMainText: player ? (player.track || player.identity) : "Medya"
    toolTipSubText: player ? (player.artist || "") : "Şu an çalan bir şey yok"

    readonly property int bars: 24
    readonly property var player: mpris.currentPlayer
    readonly property bool playing: player?.playbackStatus === Mpris.PlaybackStatus.Playing
    readonly property real progress: player?.length > 0 ? Math.max(0, Math.min(1, player.position / player.length)) : 0
    readonly property string art: player?.artUrl ?? ""
    // one accent taken from the cover, lifted so that it stays readable on gray
    readonly property color accent: {
        if (!Plasmoid.configuration.ownColor || art === "" || cover.status !== Image.Ready) return Theme.soft
        const c = palette.highlight
        return Qt.hsva(Math.max(0, c.hsvHue), Math.min(0.5, c.hsvSaturation), 1, 1)
    }
    property var levels: []
    readonly property alias players: mpris

    onPlayingChanged: if (!playing) levels = []
    Mpris.Mpris2Model { id: mpris }
    Image { id: cover; visible: false; source: root.art; sourceSize: Qt.size(64, 64); asynchronous: true; onStatusChanged: if (status === Image.Ready) palette.update() }
    Kirigami.ImageColors { id: palette; source: cover }
    // cava runs only while this socket is open
    WebSocket {
        id: ws
        url: "ws://127.0.0.1:10855"
        active: root.playing && !retry.running
        onTextMessageReceived: (m) => root.levels = m.split(";")
        onStatusChanged: (s) => { if (root.playing && (s === WebSocket.Closed || s === WebSocket.Error)) { root.levels = []; retry.start() } }
    }
    Timer { id: retry; interval: 5000 }
    Timer {
        interval: root.expanded ? 1000 : 3000
        repeat: true; triggeredOnStart: true
        running: root.playing
        onTriggered: root.player?.updatePosition()
    }

    compactRepresentation: MouseArea {
        id: chip
        Layout.minimumWidth: row.width + 12
        Layout.preferredWidth: row.width + 12
        Layout.maximumWidth: row.width + 12
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
        cursorShape: Qt.PointingHandCursor
        onClicked: (m) => { if (m.button === Qt.MiddleButton) root.player?.PlayPause(); else root.expanded = !root.expanded }
        property int turned: 0
        onWheel: (w) => {
            turned += w.angleDelta.y
            if (Math.abs(turned) < 120) return
            turned > 0 ? root.player?.Previous() : root.player?.Next()
            turned = 0
        }
        Row {
            id: row
            anchors.centerIn: parent
            spacing: 10
            Item {
                width: 30; height: 30
                anchors.verticalCenter: parent.verticalCenter
                scale: chip.containsMouse ? 1.1 : 1
                Behavior on scale { NumberAnimation { duration: 350; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.42, 1.67, 0.21, 0.9, 1, 1] } }
                Shape {
                    anchors.fill: parent
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath { strokeColor: Qt.rgba(1, 1, 1, 0.2); strokeWidth: 2.5; fillColor: "transparent"; PathAngleArc { centerX: 15; centerY: 15; radiusX: 13.5; radiusY: 13.5; startAngle: 0; sweepAngle: 360 } }
                    ShapePath { strokeColor: root.accent; strokeWidth: 2.5; capStyle: ShapePath.RoundCap; fillColor: "transparent"; PathAngleArc { centerX: 15; centerY: 15; radiusX: 13.5; radiusY: 13.5; startAngle: -90; sweepAngle: Math.max(0.1, 360 * root.progress) } }
                }
                Text { anchors.centerIn: parent; text: "\uf001"; color: "#e6e6e6"; font { family: "Symbols Nerd Font"; pixelSize: 12 } }
                Kirigami.ShadowedImage {
                    anchors.centerIn: parent
                    width: 22; height: 22; radius: 11
                    color: "transparent"
                    source: root.art
                    sourceSize: Qt.size(44, 44)
                    fillMode: Image.PreserveAspectCrop
                    visible: status === Image.Ready
                }
            }
            Column {
                anchors.verticalCenter: parent.verticalCenter
                Text {
                    width: Math.min(170, implicitWidth); elide: Text.ElideRight; textFormat: Text.PlainText
                    text: root.player ? (root.player.track || root.player.identity) : "Çalan yok"
                    color: root.player ? "#ffffff" : "#e6e6e6"
                    font { family: "Inter"; pixelSize: 12; weight: Font.DemiBold }
                }
                Text {
                    width: Math.min(170, implicitWidth); elide: Text.ElideRight; textFormat: Text.PlainText
                    visible: text !== ""
                    text: root.player?.artist ?? ""
                    color: "#e6e6e6"
                    font { family: "Inter"; pixelSize: 10 }
                }
            }
            Row {
                visible: root.playing
                anchors.verticalCenter: parent.verticalCenter
                height: 22; spacing: 2
                Repeater {
                    model: 12
                    Rectangle {
                        required property int index
                        anchors.verticalCenter: parent.verticalCenter
                        width: 3; radius: 1.5
                        height: 3 + 19 * Math.min(100, Number(root.levels[index * 2]) || 0) / 100
                        color: root.accent
                    }
                }
            }
            Text {
                visible: !!root.player
                anchors.verticalCenter: parent.verticalCenter
                text: root.playing ? "\uf04c" : "\uf04b"
                color: "#ffffff"
                font { family: "Symbols Nerd Font"; pixelSize: 14 }
                scale: play.pressed ? 0.75 : play.containsMouse ? 1.25 : 1
                Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                MouseArea { id: play; anchors.fill: parent; anchors.margins: -8; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.player?.PlayPause() }
            }
        }
    }

    fullRepresentation: Player { media: root }
}
