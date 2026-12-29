import QtQuick

Rectangle {
    id: root
    color: "#141414"
    property int stage
    property real phase: 0
    onStageChanged: if (stage >= 5) content.opacity = 0

    Item {
        id: content
        anchors.fill: parent
        opacity: 1
        Behavior on opacity { NumberAnimation { duration: 300 } }

        Item {
            id: ring
            anchors.centerIn: parent
            width: 240; height: 240
            Repeater {
                model: 48
                Item {
                    id: bar
                    required property int index
                    anchors.centerIn: parent
                    width: 4; height: 240
                    rotation: index * 7.5
                    readonly property real wave: Math.pow(0.5 + 0.5 * Math.sin((index / 48 * 3 - root.phase) * 2 * Math.PI), 2)
                    Rectangle {
                        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.top; bottomMargin: -36 }
                        width: 4; radius: 2
                        height: 8 + 26 * bar.wave
                        color: "#c98d99"
                        opacity: 0.35 + 0.65 * bar.wave
                    }
                }
            }
            Text {
                anchors.centerIn: parent
                text: "CachyOS"
                color: "#ededed"
                font { family: "Inter"; pixelSize: 26; weight: Font.DemiBold; letterSpacing: 1 }
            }
        }
        Rectangle {
            anchors { horizontalCenter: parent.horizontalCenter; top: ring.bottom; topMargin: 64 }
            width: 180; height: 4; radius: 2
            color: "#2c2c2c"
            Rectangle {
                height: 4; radius: 2; color: "#c98d99"
                width: parent.width * Math.min(1, root.stage / 6)
                Behavior on width { NumberAnimation { duration: 350; easing.type: Easing.OutCubic } }
            }
        }
    }
    // 30 steps a second are enough here and leave the processor to the login itself
    Timer { interval: 33; running: true; repeat: true; onTriggered: root.phase += 0.0167 }
}
