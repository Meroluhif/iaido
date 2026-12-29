import QtQuick

Rectangle {
    id: pill
    property string glyph
    property string label
    property color tint
    property color back: Theme.chip
    property color backOver: Theme.chipOver
    property int labelWidth: 38
    property int extra: Qt.NoButton
    signal clicked(var mouse)
    signal stepped(int dir)
    implicitHeight: 26
    implicitWidth: inner.implicitWidth + 18
    radius: 13
    color: area.containsMouse ? backOver : back
    Behavior on color { ColorAnimation { duration: 150 } }
    Row {
        id: inner
        anchors.centerIn: parent
        spacing: 5
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: pill.glyph
            color: pill.tint
            font.family: "Symbols Nerd Font"
            font.pixelSize: 15
        }
        Text {
            visible: text !== ""
            anchors.verticalCenter: parent.verticalCenter
            width: pill.labelWidth
            horizontalAlignment: Text.AlignRight
            text: pill.label
            color: "#f0f0f0"
            font.family: "Inter"
            font.pixelSize: 13
            font.weight: Font.DemiBold
            font.features: { "tnum": 1 }
        }
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | pill.extra
        cursorShape: Qt.PointingHandCursor
        property int turned: 0
        onClicked: (m) => pill.clicked(m)
        onWheel: (w) => {
            turned += w.angleDelta.y
            while (Math.abs(turned) >= 120) {
                pill.stepped(turned > 0 ? 1 : -1)
                turned -= turned > 0 ? 120 : -120
            }
        }
    }
}
