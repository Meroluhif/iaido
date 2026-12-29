import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as P5
import org.kde.ksysguard.sensors as Sensors
import "../../../sunset.clock/contents/ui/peek"

PlasmoidItem {
    id: root
    Paint { applet: Plasmoid }
    preferredRepresentation: fullRepresentation
    toolTipMainText: "Sistem"
    toolTipSubText: "Sıcaklık " + temp.formattedValue + "\nCPU " + cpu.formattedValue + "\nGPU " + gpu.formattedValue + "\nRAM " + ram.formattedValue
                    + "\n↓ " + down.formattedValue + "   ↑ " + up.formattedValue + "\nTıkla: Sistem İzleyicisi"

    Sensors.Sensor { id: cpu; sensorId: "cpu/all/usage"; updateRateLimit: 3000 }
    Sensors.Sensor { id: temp; sensorId: "cpu/all/averageTemperature"; updateRateLimit: 3000 }
    // GTX 1050, the card games run on
    Sensors.Sensor { id: gpu; sensorId: "gpu/gpu0/usage"; updateRateLimit: 3000 }
    Sensors.Sensor { id: ram; sensorId: "memory/physical/usedPercent"; updateRateLimit: 3000 }
    Sensors.Sensor { id: down; sensorId: "network/all/download"; updateRateLimit: 3000 }
    Sensors.Sensor { id: up; sensorId: "network/all/upload"; updateRateLimit: 3000 }
    P5.DataSource {
        id: runner
        engine: "executable"
        onNewData: (source) => disconnectSource(source)
    }

    readonly property var order: Theme.order(Plasmoid.configuration.shown, ["temp", "cpu", "gpu", "ram"]).filter(o => o.on)
    readonly property var gauges: {
        const all = [
                    { id: "temp", name: "", glyph: "\uf2c9", text: isNaN(temp.value) ? "–" : Math.round(temp.value) + "°", w: 26, hot: temp.value > 85 },
                    { id: "cpu", name: "CPU", glyph: "", text: root.pct(cpu.value), w: 34, hot: cpu.value > 85 },
                    { id: "gpu", name: "GPU", glyph: "", text: root.pct(gpu.value), w: 34, hot: gpu.value > 95 },
                    { id: "ram", name: "RAM", glyph: "", text: root.pct(ram.value), w: 34, hot: ram.value > 90 }
        ]
        const some = order.map(o => all.find(g => g.id === o.id))
        return some.length ? some : [all[0]]       // never an empty, unreachable widget
    }

    function pct(v) { return isNaN(v) ? "–" : Math.round(v) + "%" }
    function rate(v) {
        if (!v || isNaN(v)) return "0 K"
        return v >= 1048576 ? (v / 1048576).toFixed(1) + " M" : Math.round(v / 1024) + " K"
    }

    fullRepresentation: MouseArea {
        Layout.minimumWidth: row.implicitWidth + 12
        Layout.preferredWidth: row.implicitWidth + 12
        Layout.maximumWidth: row.implicitWidth + 12
        cursorShape: Qt.PointingHandCursor
        onClicked: runner.connectSource("plasma-systemmonitor")

        RowLayout {
            id: row
            anchors.centerIn: parent
            spacing: 6
            Repeater {
                model: root.gauges
                delegate: Rectangle {
                    required property var modelData
                    implicitHeight: 24
                    implicitWidth: chip.implicitWidth + 18
                    radius: 12
                    color: modelData.hot ? Qt.alpha("#ff3b5c", 0.45) : Theme.chip
                    Row {
                        id: chip
                        anchors.centerIn: parent
                        spacing: 6
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: modelData.name || modelData.glyph
                            color: Theme.soft
                            font.family: modelData.name ? "Inter" : "Symbols Nerd Font"
                            font.pixelSize: modelData.name ? 11 : 14
                            font.weight: Font.Medium
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            width: modelData.w
                            horizontalAlignment: Text.AlignRight
                            text: modelData.text
                            color: modelData.hot ? "#ffffff" : "#f0f0f0"
                            font.family: "Inter"
                            font.pixelSize: 13
                            font.weight: Font.DemiBold
                            font.features: { "tnum": 1 }
                        }
                    }
                }
            }
        }
    }
}
