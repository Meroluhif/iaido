import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import org.kde.kirigami as Kirigami
import org.kde.ksysguard.sensors as Sensors
import org.kde.plasma.private.mpris as Mpris
import org.kde.plasma.workspace.calendar as PlasmaCalendar
import "peek"

Item {
    id: dash
    required property var clock
    property int tab: 0
    readonly property color text: "#ffffff"
    readonly property color dim: "#e6e6e6"
    readonly property color card: Qt.rgba(1, 1, 1, 0.08)
    readonly property bool live: clock.expanded

    Layout.minimumWidth: 660
    Layout.preferredWidth: 660
    Layout.maximumWidth: 660
    Layout.minimumHeight: 400
    Layout.preferredHeight: 400
    Layout.maximumHeight: 400

    Mpris.Mpris2Model { id: mpris }
    readonly property var player: mpris.currentPlayer
    readonly property bool playing: player?.playbackStatus === Mpris.PlaybackStatus.Playing

    component Label: Text {
        color: dash.text
        font.family: "Inter"
        font.pixelSize: 13
        elide: Text.ElideRight
        textFormat: Text.PlainText
    }
    component Glyph: Text {
        color: dash.text
        font.family: "Symbols Nerd Font"
        font.pixelSize: 17
    }
    component Cover: Rectangle {
        radius: width / 2
        color: Qt.rgba(1, 1, 1, 0.1)
        Glyph { anchors.centerIn: parent; text: "\uf001"; font.pixelSize: parent.width / 3; color: dash.dim }
        Kirigami.ShadowedImage {
            anchors.fill: parent
            radius: width / 2
            color: "transparent"
            source: dash.player?.artUrl ?? ""
            sourceSize: Qt.size(320, 320)
            fillMode: Image.PreserveAspectCrop
            visible: status === Image.Ready
        }
    }
    component Controls: Row {
        id: controls
        property real size: 17
        spacing: size * 1.3
        Repeater {
            model: ["\uf048", dash.playing ? "\uf04c" : "\uf04b", "\uf051"]
            Glyph {
                required property int index
                required property string modelData
                text: modelData
                font.pixelSize: controls.size
                color: press.containsMouse ? "#ffffff" : dash.dim
                scale: press.pressed ? 0.8 : press.containsMouse ? 1.15 : 1
                Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                MouseArea {
                    id: press
                    anchors.fill: parent
                    anchors.margins: -9
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        const p = dash.player
                        if (p) index === 0 ? p.Previous() : index === 1 ? p.PlayPause() : p.Next()
                    }
                }
            }
        }
    }
    component Ring: Item {
        id: ring
        property real value: 0
        property string label
        property string caption
        property real shown: isNaN(value) ? 0 : Math.max(0, Math.min(1, value))
        Behavior on shown { NumberAnimation { duration: 500; easing.type: Easing.OutCubic } }
        implicitWidth: 142; implicitHeight: 142
        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeColor: Qt.rgba(1, 1, 1, 0.12); strokeWidth: 10; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                PathAngleArc { centerX: 71; centerY: 71; radiusX: 60; radiusY: 60; startAngle: 135; sweepAngle: 270 }
            }
            ShapePath {
                strokeColor: ring.shown > 0.88 ? "#ff6b7d" : Theme.soft; strokeWidth: 10; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                PathAngleArc { centerX: 71; centerY: 71; radiusX: 60; radiusY: 60; startAngle: 135; sweepAngle: 270 * Math.max(0.005, ring.shown) }
            }
        }
        Label { anchors.centerIn: parent; text: ring.label; font.pixelSize: 25; font.weight: Font.Bold; font.features: { "tnum": 1 } }
        Label { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom } text: ring.caption; color: dash.dim }
    }

    Connections {
        target: dash.clock
        function onExpandedChanged() { if (dash.clock.expanded) intro.restart() }
    }

    ColumnLayout {
        id: body
        anchors.fill: parent
        anchors.margins: 6
        spacing: 12
        transform: Translate { id: shift }
        ParallelAnimation {
            id: intro
            NumberAnimation { target: shift; property: "y"; from: -60; to: 0; duration: 500; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.38, 1.21, 0.22, 1, 1, 1] }
            NumberAnimation { target: body; property: "opacity"; from: 0; to: 1; duration: 200 }
        }

        Item {
            Layout.fillWidth: true
            implicitHeight: 48
            Row {
                id: tabs
                anchors.fill: parent
                Repeater {
                    model: [["\uf015", "Pano"], ["\uf001", "Medya"], ["\uf0e4", "Performans"]]
                    MouseArea {
                        required property int index
                        required property var modelData
                        width: tabs.width / 3; height: 44
                        cursorShape: Qt.PointingHandCursor
                        onClicked: dash.tab = index
                        Column {
                            anchors.centerIn: parent
                            spacing: 3
                            opacity: dash.tab === index ? 1 : 0.6
                            Behavior on opacity { NumberAnimation { duration: 200 } }
                            Glyph { anchors.horizontalCenter: parent.horizontalCenter; text: modelData[0]; font.pixelSize: 16 }
                            Label { anchors.horizontalCenter: parent.horizontalCenter; text: modelData[1]; font.pixelSize: 12; font.weight: Font.DemiBold }
                        }
                    }
                }
            }
            Rectangle { anchors { left: parent.left; right: parent.right; bottom: parent.bottom } height: 1; color: Qt.rgba(1, 1, 1, 0.12) }
            Rectangle {
                width: 64; height: 3; radius: 1.5
                color: "#ffffff"
                anchors.bottom: parent.bottom
                x: (dash.tab + 0.5) * parent.width / 3 - width / 2
                Behavior on x { NumberAnimation { duration: 500; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.38, 1.21, 0.22, 1, 1, 1] } }
            }
            WheelHandler { onWheel: (w) => dash.tab = Math.max(0, Math.min(2, dash.tab + (w.angleDelta.y < 0 ? 1 : -1))) }
        }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            Row {
                id: pages
                height: parent.height
                readonly property real page: parent.width
                x: -dash.tab * page
                Behavior on x { NumberAnimation { duration: 500; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.38, 1.21, 0.22, 1, 1, 1] } }

                // --- Pano
                RowLayout {
                    width: pages.page; height: pages.height
                    spacing: 10
                    Rectangle {
                        Layout.preferredWidth: 130; Layout.fillHeight: true
                        radius: 18; color: dash.card
                        Column {
                            anchors.centerIn: parent
                            Label { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.locale().toString(dash.clock.now, "HH"); font.pixelSize: 54; font.weight: Font.Bold }
                            Label { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.locale().toString(dash.clock.now, "mm"); font.pixelSize: 54; font.weight: Font.Bold; color: dash.dim }
                            Item { width: 1; height: 12 }
                            Label { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.locale().toString(dash.clock.now, "d MMMM"); font.weight: Font.DemiBold }
                            Label { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.locale().toString(dash.clock.now, "dddd"); color: dash.dim }
                        }
                    }
                    Rectangle {
                        Layout.fillWidth: true; Layout.fillHeight: true
                        radius: 18; color: dash.card
                        PlasmaCalendar.MonthView { anchors.fill: parent; anchors.margins: 8; today: dash.clock.now }
                    }
                    Rectangle {
                        Layout.preferredWidth: 160; Layout.fillHeight: true
                        radius: 18; color: dash.card
                        Column {
                            anchors.centerIn: parent
                            width: parent.width - 24
                            spacing: 8
                            Cover { anchors.horizontalCenter: parent.horizontalCenter; width: 110; height: 110 }
                            Item { width: 1; height: 2 }
                            Label { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: dash.player?.track || dash.player?.identity || "Çalan yok"; font.weight: Font.DemiBold }
                            Label { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: dash.player?.artist ?? ""; color: dash.dim; font.pixelSize: 12 }
                            Controls { anchors.horizontalCenter: parent.horizontalCenter; visible: !!dash.player }
                        }
                    }
                }

                // --- Medya
                Item {
                    width: pages.page; height: pages.height
                    Rectangle {
                        anchors.fill: parent; radius: 18; color: dash.card
                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: 32
                            spacing: 32
                            Cover { Layout.preferredWidth: 190; Layout.preferredHeight: 190 }
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 6
                                Label { Layout.fillWidth: true; text: dash.player?.track || dash.player?.identity || "Çalan yok"; font.pixelSize: 21; font.weight: Font.Bold }
                                Label { Layout.fillWidth: true; text: dash.player?.artist ?? ""; color: dash.dim; font.pixelSize: 14 }
                                Label { Layout.fillWidth: true; text: dash.player?.album ?? ""; color: dash.dim; font.pixelSize: 12 }
                                Rectangle {
                                    Layout.fillWidth: true; Layout.topMargin: 16; Layout.bottomMargin: 14
                                    implicitHeight: 7; radius: 3.5
                                    color: Qt.rgba(1, 1, 1, 0.14)
                                    Rectangle {
                                        readonly property real part: dash.player?.length > 0 ? dash.player.position / dash.player.length : 0
                                        width: parent.width * Math.max(0, Math.min(1, part)); height: 7; radius: 3.5
                                        color: Theme.soft
                                    }
                                    Timer {
                                        interval: 1000; repeat: true
                                        running: dash.live && dash.playing && dash.tab === 1
                                        triggeredOnStart: true
                                        onTriggered: dash.player.updatePosition()
                                    }
                                }
                                Controls { size: 24 }
                            }
                        }
                    }
                }

                // --- Performans: sensors run only while this tab is open
                Loader {
                    width: pages.page; height: pages.height
                    active: dash.live && dash.tab === 2
                    sourceComponent: Rectangle {
                        radius: 18; color: dash.card
                        Sensors.Sensor { id: cpu; sensorId: "cpu/all/usage"; updateRateLimit: 2000 }
                        Sensors.Sensor { id: temp; sensorId: "cpu/all/averageTemperature"; updateRateLimit: 2000 }
                        Sensors.Sensor { id: gpu; sensorId: "gpu/gpu0/usage"; updateRateLimit: 2000 }
                        Sensors.Sensor { id: gpuTemp; sensorId: "gpu/gpu0/temperature"; updateRateLimit: 2000 }
                        Sensors.Sensor { id: vram; sensorId: "gpu/gpu0/usedVram"; updateRateLimit: 2000 }
                        Sensors.Sensor { id: ram; sensorId: "memory/physical/usedPercent"; updateRateLimit: 2000 }
                        Sensors.Sensor { id: used; sensorId: "memory/physical/used"; updateRateLimit: 2000 }
                        Sensors.Sensor { id: down; sensorId: "network/all/download"; updateRateLimit: 2000 }
                        Sensors.Sensor { id: up; sensorId: "network/all/upload"; updateRateLimit: 2000 }
                        Column {
                            anchors.centerIn: parent
                            spacing: 26
                            Row {
                                spacing: 14
                                Ring { value: temp.value / 100; label: isNaN(temp.value) ? "–" : Math.round(temp.value) + "°"; caption: "Sıcaklık" }
                                Ring { value: cpu.value / 100; label: isNaN(cpu.value) ? "–" : Math.round(cpu.value) + "%"; caption: "CPU" }
                                Ring { value: gpu.value / 100; label: isNaN(gpu.value) ? "–" : Math.round(gpu.value) + "%"; caption: "GPU" }
                                Ring { value: ram.value / 100; label: isNaN(ram.value) ? "–" : Math.round(ram.value) + "%"; caption: "RAM" }
                            }
                            Label {
                                anchors.horizontalCenter: parent.horizontalCenter
                                color: dash.dim
                                text: "RAM " + used.formattedValue + "    GPU " + gpuTemp.formattedValue + ", " + vram.formattedValue + "    İndirme " + down.formattedValue + "    Yükleme " + up.formattedValue
                            }
                        }
                    }
                }
            }
        }
    }
}
