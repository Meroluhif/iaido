/*
    Power screen of the Sunset theme. Signals follow Plasma's stock Logout.qml.
    SPDX-License-Identifier: GPL-2.0-or-later
*/
import QtQuick
import QtQuick.Window
import "shared.js" as Shared

Item {
    id: root

    signal logoutRequested()
    signal haltRequested()
    signal haltUpdateRequested()
    signal suspendRequested(int spdMethod)
    signal rebootRequested()
    signal rebootRequested2(int opt)
    signal rebootUpdateRequested()
    signal cancelRequested()
    signal lockScreenRequested()
    signal cancelSoftwareUpdateRequested()

    readonly property real dusk: Shared.dial ? duskSource.value : 0
    QtObject { id: duskSource; property real value: 0 }
    function setDusk(v) { duskSource.value = v }

    Component { id: dialComponent; Dial {} }
    Component.onCompleted: {
        if (!Shared.dial) Shared.dial = dialComponent.createObject(root)
        shade.opacity = 1
    }

    HoverHandler {
        onHoveredChanged: {
            if (!hovered) return
            if (root.Window.window) root.Window.window.requestActivate()
            if (Shared.dial && Shared.dial.parent !== root && !Shared.dial.setting) Shared.dial.parent = root
        }
    }

    // near black with a breath of red; gets darker while the step counts down
    Rectangle {
        id: shade
        anchors.fill: parent
        opacity: 0
        Behavior on opacity { NumberAnimation { duration: 260 } }
        gradient: Gradient {
            GradientStop { position: 0; color: "#f20d0d0e" }
            GradientStop { position: 0.55; color: "#ee141213" }
            GradientStop { position: 1; color: "#f426090f" }
        }
        Rectangle { anchors.fill: parent; color: "#000000"; opacity: duskSource.value * 0.85 }
    }
    MouseArea { anchors.fill: parent; z: -1; onClicked: root.cancelRequested() }
}
