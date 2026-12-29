import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import QtQuick.Shapes
import org.kde.kirigami as Kirigami
import org.kde.plasma.private.mpris as Mpris

// Everything that moves here runs only while the popup is open and music plays.
Item {
    id: view
    required property var media
    readonly property var player: media.player
    readonly property bool live: media.expanded && media.playing

    Layout.minimumWidth: 420
    Layout.preferredWidth: 420
    Layout.maximumWidth: 420
    Layout.minimumHeight: 520
    Layout.preferredHeight: 520
    Layout.maximumHeight: 520

    function clock(us) {
        const s = Math.max(0, Math.floor((us || 0) / 1000000))
        const m = Math.floor(s / 60)
        return (m >= 60 ? Math.floor(m / 60) + ":" + String(m % 60).padStart(2, "0") : m) + ":" + String(s % 60).padStart(2, "0")
    }

    component Label: Text { color: "#ffffff"; font.family: "Inter"; font.pixelSize: 13; elide: Text.ElideRight; textFormat: Text.PlainText }
    component Button: Rectangle {
        id: b
        property string glyph
        property bool on: false
        property bool main: false
        signal clicked()
        implicitWidth: main ? 64 : 44; implicitHeight: implicitWidth
        radius: main && view.media.playing ? 20 : width / 2
        color: main ? view.media.accent : area.containsMouse ? Qt.rgba(1, 1, 1, 0.22) : on ? Qt.rgba(1, 1, 1, 0.16) : "transparent"
        opacity: enabled ? 1 : 0.4
        scale: area.pressed ? 0.88 : area.containsMouse ? 1.07 : 1
        Behavior on radius { NumberAnimation { duration: 350; easing.type: Easing.OutCubic } }
        Behavior on color { ColorAnimation { duration: 200 } }
        Behavior on scale { NumberAnimation { duration: 350; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.42, 1.67, 0.21, 0.9, 1, 1] } }
        Text {
            anchors.centerIn: parent
            text: b.glyph
            color: b.main ? "#262626" : b.on ? view.media.accent : "#ffffff"
            font { family: "Symbols Nerd Font"; pixelSize: b.main ? 24 : 17 }
        }
        MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: b.clicked() }
    }

    // soft color wash from the cover; rendered once per track
    Item {
        anchors.fill: parent
        opacity: backdrop.status === Image.Ready ? 0.45 : 0
        Behavior on opacity { NumberAnimation { duration: 400 } }
        layer.enabled: true
        layer.effect: MultiEffect { maskEnabled: true; maskSource: mask; maskThresholdMin: 0.5; maskSpreadAtMin: 1 }
        Image {
            id: backdrop
            anchors.fill: parent
            source: view.media.art
            sourceSize: Qt.size(96, 96)
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            layer.enabled: true
            layer.effect: MultiEffect { blurEnabled: true; blur: 1; blurMax: 64; autoPaddingEnabled: false }
        }
    }
    Rectangle { id: mask; anchors.fill: parent; radius: 16; visible: false; layer.enabled: true }

    ColumnLayout {
        id: body
        anchors.fill: parent
        anchors.margins: 18
        spacing: 10
        transform: Translate { id: shift }
        ParallelAnimation {
            id: intro
            NumberAnimation { target: shift; property: "y"; from: -60; to: 0; duration: 500; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.38, 1.21, 0.22, 1, 1, 1] }
            NumberAnimation { target: body; property: "opacity"; from: 0; to: 1; duration: 200 }
            NumberAnimation { target: disc; property: "scale"; from: 0.6; to: 1; duration: 650; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.39, 1.29, 0.35, 0.98, 1, 1] }
        }
        Connections { target: view.media; function onExpandedChanged() { if (view.media.expanded) intro.restart() } }

        Item {
            id: stage
            Layout.fillWidth: true
            Layout.preferredHeight: 270
            // ring of level bars around the record, mirrored left and right
            Repeater {
                model: 48
                Item {
                    required property int index
                    readonly property int band: index < 24 ? index : 47 - index
                    x: stage.width / 2; y: stage.height / 2
                    rotation: (index + 0.5) * 7.5
                    Rectangle {
                        x: -2; width: 4; radius: 2
                        height: 4 + 34 * Math.min(100, Number(view.media.levels[parent.band]) || 0) / 100
                        y: -98 - height
                        color: view.media.accent
                        opacity: view.media.playing ? 0.95 : 0.3
                    }
                }
            }
            Rectangle {
                id: disc
                anchors.centerIn: parent
                width: 184; height: 184; radius: 92
                color: "#262626"
                RotationAnimator on rotation { from: 0; to: 360; duration: 14000; loops: Animation.Infinite; running: view.media.expanded; paused: running && !view.live }
                Repeater { model: 3; Rectangle { required property int index; anchors.centerIn: parent; width: 176 - index * 12; height: width; radius: width / 2; color: "transparent"; border.color: Qt.rgba(1, 1, 1, 0.08) } }
                Text { anchors.centerIn: parent; text: "\uf001"; color: "#8f8f8f"; font { family: "Symbols Nerd Font"; pixelSize: 48 } }
                Kirigami.ShadowedImage {
                    anchors.centerIn: parent
                    width: 140; height: 140; radius: 70
                    color: "transparent"
                    source: view.media.art
                    sourceSize: Qt.size(280, 280)
                    fillMode: Image.PreserveAspectCrop
                    visible: status === Image.Ready
                }
                Rectangle { anchors.centerIn: parent; width: 26; height: 26; radius: 13; color: "#262626"; Rectangle { anchors.centerIn: parent; width: 8; height: 8; radius: 4; color: view.media.accent } }
            }
            // which app is playing; click for the next one
            Rectangle {
                anchors { right: parent.right; top: parent.top }
                visible: !!view.player
                width: Math.min(150, name.implicitWidth + 24); height: 26; radius: 13
                color: pick.containsMouse ? Qt.rgba(1, 1, 1, 0.24) : Qt.rgba(1, 1, 1, 0.13)
                Label { id: name; anchors.centerIn: parent; width: Math.min(126, implicitWidth); text: view.player?.identity ?? ""; font.pixelSize: 11; font.weight: Font.Medium }
                MouseArea {
                    id: pick
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: view.media.players.currentIndex = (view.media.players.currentIndex + 1) % view.media.players.rowCount()
                }
            }
        }

        Label { Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; text: view.player ? (view.player.track || view.player.identity) : "Çalan yok"; font.pixelSize: 20; font.weight: Font.Bold }
        Label { Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; text: view.player?.artist || (view.player ? "" : "Bir şey çalınca burada görünür"); color: "#e4e4e4" }

        // wavy seek bar: the played part ripples while music plays
        Item {
            id: seek
            Layout.fillWidth: true
            Layout.preferredHeight: 26
            property real phase: 0
            property real swing: view.live ? 3.5 : 0
            Behavior on swing { NumberAnimation { duration: 400 } }
            readonly property real at: drag.pressed ? drag.live : view.media.progress
            readonly property real head: at * width
            Timer { interval: 33; repeat: true; running: view.live; onTriggered: seek.phase = (seek.phase + 0.16) % (2 * Math.PI) }
            Rectangle { x: Math.min(parent.width, seek.head + 8); width: Math.max(0, parent.width - x); height: 4; radius: 2; anchors.verticalCenter: parent.verticalCenter; color: Qt.rgba(1, 1, 1, 0.28) }
            Shape {
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    strokeColor: view.media.accent; strokeWidth: 4; capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin; fillColor: "transparent"
                    PathPolyline {
                        path: {
                            const pts = [], end = Math.max(2, seek.head - 6)
                            for (let x = 2; x < end; x += 4) pts.push(Qt.point(x, 13 + seek.swing * Math.sin(x / 7 - seek.phase)))
                            pts.push(Qt.point(end, 13 + seek.swing * Math.sin(end / 7 - seek.phase)))
                            return pts
                        }
                    }
                }
            }
            Rectangle { x: Math.max(0, Math.min(parent.width - width, seek.head - 2)); anchors.verticalCenter: parent.verticalCenter; width: 5; height: drag.pressed ? 24 : 18; radius: 2.5; color: "#ffffff" }
            MouseArea {
                id: drag
                property real live: 0
                anchors.fill: parent
                enabled: view.player?.canSeek ?? false
                cursorShape: Qt.PointingHandCursor
                function track(x) { live = Math.max(0, Math.min(1, x / width)) }
                onPressed: (m) => track(m.x)
                onPositionChanged: (m) => track(m.x)
                onReleased: { if (view.player) { view.player.position = Math.round(live * view.player.length); view.player.updatePosition() } }
            }
        }
        RowLayout {
            Label { text: view.clock(drag.pressed ? drag.live * view.player.length : view.player?.position); font.pixelSize: 11; color: "#e4e4e4"; font.features: { "tnum": 1 } }
            Item { Layout.fillWidth: true }
            Label { text: view.clock(view.player?.length); font.pixelSize: 11; color: "#e4e4e4"; font.features: { "tnum": 1 } }
        }
        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: 14
            enabled: !!view.player
            Button { glyph: "\uf074"; on: view.player?.shuffle === Mpris.ShuffleStatus.On; enabled: !!view.player && view.player.shuffle !== Mpris.ShuffleStatus.Unknown; onClicked: view.player.shuffle = on ? Mpris.ShuffleStatus.Off : Mpris.ShuffleStatus.On }
            Button { glyph: "\uf048"; enabled: view.player?.canGoPrevious ?? false; onClicked: view.player.Previous() }
            Button { main: true; glyph: view.media.playing ? "\uf04c" : "\uf04b"; onClicked: view.player.PlayPause() }
            Button { glyph: "\uf051"; enabled: view.player?.canGoNext ?? false; onClicked: view.player.Next() }
            Button {
                readonly property int mode: view.player?.loopStatus ?? Mpris.LoopStatus.Unknown
                glyph: "\uf01e"; on: mode === Mpris.LoopStatus.Playlist || mode === Mpris.LoopStatus.Track
                enabled: mode !== Mpris.LoopStatus.Unknown
                onClicked: view.player.loopStatus = mode === Mpris.LoopStatus.None ? Mpris.LoopStatus.Playlist : mode === Mpris.LoopStatus.Playlist ? Mpris.LoopStatus.Track : Mpris.LoopStatus.None
            }
        }
        Item { Layout.fillHeight: true }
    }
}
