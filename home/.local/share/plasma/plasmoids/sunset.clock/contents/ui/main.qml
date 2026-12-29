import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import "peek"
import org.kde.plasma.plasma5support as P5

PlasmoidItem {
    id: root
    Paint { applet: Plasmoid }
    preferredRepresentation: compactRepresentation
    property date now: new Date()
    Hold { applet: Plasmoid; item: root }
    Corner { now: root.now }
    toolTipMainText: Qt.locale().toString(now, "d MMMM yyyy, dddd")
    toolTipSubText: ""

    P5.DataSource {
        engine: "time"
        connectedSources: ["Local"]
        interval: 60000
        intervalAlignment: P5.Types.AlignToMinute
        onDataChanged: root.now = new Date()
    }

    component Part: Row {
        property alias glyph: icon.text
        property alias label: txt.text
        property color tint
        spacing: 7
        Text {
            id: icon
            anchors.verticalCenter: parent.verticalCenter
            color: parent.tint
            font.family: "Symbols Nerd Font"
            font.pixelSize: 15
        }
        Text {
            id: txt
            anchors.verticalCenter: parent.verticalCenter
            color: "#ffffff"
            font.family: "Inter"
            font.pixelSize: 14
            font.weight: Font.DemiBold
            font.features: { "tnum": 1 }
        }
    }

    compactRepresentation: MouseArea {
        Layout.minimumWidth: row.implicitWidth + 12
        Layout.preferredWidth: row.implicitWidth + 12
        Layout.maximumWidth: row.implicitWidth + 12
        cursorShape: Qt.PointingHandCursor
        onClicked: root.expanded = !root.expanded
        Follow {}
        Row {
            id: row
            anchors.centerIn: parent
            spacing: 16
            Part { glyph: "\uf017"; tint: "#e4e4e4"; label: Qt.locale().toString(root.now, "HH:mm") }
            Part { glyph: "\uf073"; tint: Theme.soft; label: Qt.locale().toString(root.now, "d MMMM ddd") }
        }
    }

    fullRepresentation: Dash { clock: root }
}
