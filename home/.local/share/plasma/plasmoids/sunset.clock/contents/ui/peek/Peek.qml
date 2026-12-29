pragma Singleton
import QtQuick
// One switch for the three top panels: while "open" they all stay down.
Item {
    id: peek
    property bool edge: false          // pointer on the upper screen edge
    property bool game: false          // game mode: nothing may lie over the game
    property bool full: false          // a full screen window is in front
    property int hovers: 0             // panels under the pointer
    readonly property bool wanted: edge || hovers > 0
    property bool open: false
    onWantedChanged: { if (wanted) { away.stop(); if (edge) open = true } else away.restart() }
    Timer { id: away; interval: 550; onTriggered: peek.open = false }
}
