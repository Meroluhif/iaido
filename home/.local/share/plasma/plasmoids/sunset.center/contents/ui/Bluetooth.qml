import QtQuick
import QtQuick.Layouts
import org.kde.bluezqt as BluezQt
import "../../../sunset.clock/contents/ui/peek"

// Bluetooth devices: search, pair, connect, forget. Codes are confirmed in KDE's own window.
ColumnLayout {
    id: view
    required property var center
    property bool active: false        // on screen now
    signal closed()
    signal toggled()
    readonly property bool on: BluezQt.Manager.bluetoothOperational
    readonly property var adapter: BluezQt.Manager.usableAdapter
    readonly property bool scanning: adapter?.discovering ?? false
    property bool mine: false          // this view started the search, so it also ends it
    property string busy: ""           // address of the device being worked on
    property string step: ""
    property string error: ""
    property string forget: ""         // asked once whether to forget this one
    property var call: null            // keeps the running request alive
    spacing: 10

    component Label: Text { color: "#ffffff"; font { family: "Inter"; pixelSize: 13 } elide: Text.ElideRight; textFormat: Text.PlainText }
    component Glyph: Text { color: "#ffffff"; font { family: "Symbols Nerd Font"; pixelSize: 16 } horizontalAlignment: Text.AlignHCenter }
    component Chip: Rectangle {
        id: chip
        property string label
        property color base: Theme.fill
        signal clicked()
        implicitWidth: t.implicitWidth + 24; implicitHeight: 28; radius: 14
        color: a.containsMouse ? Theme.strong : base
        Label { id: t; anchors.centerIn: parent; text: chip.label; font { pixelSize: 12; weight: Font.DemiBold } }
        MouseArea { id: a; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: chip.clicked() }
    }

    onActiveChanged: { forget = ""; if (active) { error = ""; refresh(); search() } else rest() }
    onOnChanged: { refresh(); if (on && active) search() }

    function search() {
        if (!active || !on || !adapter || busy !== "") return
        limit.restart()
        if (!adapter.discovering) { mine = true; adapter.startDiscovery() }
    }
    function rest() {
        limit.stop()
        if (mine && adapter?.discovering) adapter.stopDiscovery()
        mine = false
    }
    Timer { id: limit; interval: 60000; onTriggered: view.rest() }     // searching costs power and can disturb Bluetooth sound

    // The list keeps its rows, so nothing jumps while new devices keep coming in.
    ListModel { id: rows }
    function refresh() {
        const all = on ? [...BluezQt.Manager.devices].filter(d => d.paired || d.remoteName !== "" || d.address === busy) : []
        const rank = d => d.connected ? 0 : d.paired ? 1 : 2
        const had = []
        for (let i = 0; i < rows.count; i++) had.push(rows.get(i).address)
        const place = d => { const i = had.indexOf(d.address); return i < 0 ? 9999 : i }
        const want = all.sort((a, b) => rank(a) - rank(b) || place(a) - place(b)).map(d => d.address)
        for (let i = rows.count - 1; i >= 0; i--) if (!want.includes(rows.get(i).address)) rows.remove(i)
        want.forEach((address, to) => {
            let from = -1
            for (let i = 0; i < rows.count; i++) if (rows.get(i).address === address) { from = i; break }
            if (from < 0) rows.insert(to, { address: address })
            else if (from !== to) rows.move(from, to, 1)
        })
    }
    Timer { id: soon; interval: 200; onTriggered: view.refresh() }
    Connections {
        target: BluezQt.Manager
        enabled: view.active
        function onDeviceAdded() { soon.start() }
        function onDeviceRemoved() { soon.start() }
        function onDeviceChanged() { soon.start() }
    }

    function why(e) {
        const P = BluezQt.PendingCall
        if ([P.AuthenticationFailed, P.AuthenticationRejected, P.AuthenticationCanceled, P.Rejected, P.NotAuthorized].includes(e)) return "Eşleştirme onaylanmadı. Kodu iki tarafta da onayla."
        if (e === P.AuthenticationTimeout) return "Aygıt zamanında yanıt vermedi. Eşleştirme moduna alıp tekrar dene."
        if (e === P.NotReady) return "Bluetooth hazır değil. Kapatıp yeniden aç."
        return "Bağlanamadı. Aygıt açık, yakında ve eşleştirme modunda mı?"
    }
    function follow(request, then) {
        call = request
        request.finished.connect(c => { const e = c.error; view.call = null; then(e) })
    }
    function done(text) { busy = ""; step = ""; error = text; refresh(); center.refreshAudio() }
    function join(d) {
        const address = d.address
        step = "bağlanıyor…"
        follow(d.connectToDevice(), e => {
            if (view.busy !== address) return      // cancelled
            view.done(e === BluezQt.PendingCall.NoError || e === BluezQt.PendingCall.AlreadyConnected ? "" : view.why(e))
        })
    }
    function choose(d) {
        if (!d || busy !== "" || d.connected && d.paired) return
        error = ""; forget = ""
        rest()                                     // connecting is more reliable without a running search
        if (!d.paired && d.icon === "input-keyboard") {   // its code must be shown and typed: KDE's assistant does that
            center.expanded = false
            center.run("bluedevil-wizard")
            return
        }
        busy = d.address
        if (d.paired) return join(d)
        const address = d.address
        step = "eşleşiyor…"
        follow(d.pair(), e => {
            if (view.busy !== address) return
            const now = BluezQt.Manager.deviceForAddress(address)
            if (!now || e !== BluezQt.PendingCall.NoError && e !== BluezQt.PendingCall.AlreadyExists) return view.done(view.why(e))
            now.trusted = true                     // it may come back by itself next time
            if (now.connected) view.done(""); else view.join(now)
        })
    }
    function cancel(d) {
        const pairing = !d.paired
        done("")
        if (pairing) d.cancelPairing(); else d.disconnectFromDevice()
    }
    function drop(d) {
        if (forget !== d.address) { forget = d.address; return }
        forget = ""
        d.adapter.removeDevice(d)
    }

    RowLayout {
        spacing: 10
        Glyph {
            text: "\uf060"; color: back.containsMouse ? "#ffffff" : Theme.accent
            MouseArea { id: back; anchors { fill: parent; margins: -8 } hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: view.closed() }
        }
        Label { Layout.fillWidth: true; text: "Bluetooth"; font { pixelSize: 15; weight: Font.Bold } }
        Chip {
            visible: view.on
            opacity: view.busy !== "" ? 0.5 : 1
            base: view.scanning ? Qt.rgba(1, 1, 1, 0.09) : Theme.fill
            label: view.scanning ? "Aranıyor…" : "Yeni cihaz ara"
            onClicked: if (!view.scanning) { view.error = ""; view.search() }
        }
        Rectangle {
            implicitWidth: 42; implicitHeight: 24; radius: 12
            color: view.on ? Theme.strong : Qt.rgba(1, 1, 1, 0.22)
            Behavior on color { ColorAnimation { duration: 180 } }
            Rectangle { x: view.on ? 21 : 3; y: 3; width: 18; height: 18; radius: 9; Behavior on x { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } } }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: view.toggled() }
        }
    }
    Label {
        Layout.fillWidth: true
        visible: text !== ""
        text: view.error !== "" ? view.error : view.on && view.scanning ? "Eklemek istediğin cihazı eşleştirme moduna al, listede görününce tıkla." : ""
        color: view.error !== "" ? "#ff7d8f" : "#e6e6e6"
        font.pixelSize: 11
        wrapMode: Text.Wrap
    }
    ListView {
        id: list
        Layout.fillWidth: true; Layout.fillHeight: true
        implicitHeight: 260
        clip: true; spacing: 6
        boundsBehavior: Flickable.StopAtBounds
        model: rows
        displaced: Transition { NumberAnimation { property: "y"; duration: 200; easing.type: Easing.OutCubic } }
        move: Transition { NumberAnimation { property: "y"; duration: 200; easing.type: Easing.OutCubic } }
        Label {
            anchors.centerIn: parent
            visible: list.count === 0
            text: !view.on ? "Bluetooth kapalı" : view.scanning ? "Cihaz aranıyor…" : "Cihaz bulunamadı"
            color: "#a9a4a6"
        }
        delegate: Rectangle {
            id: item
            required property string address
            readonly property var dev: BluezQt.Manager.deviceForAddress(address)
            readonly property bool joined: dev?.connected ?? false
            readonly property bool known: dev?.paired ?? false
            readonly property bool working: view.busy === address
            readonly property bool over: area.containsMouse || hover.hovered
            width: ListView.view.width
            height: 46; radius: 16
            color: joined ? Theme.fill : over ? Qt.rgba(1, 1, 1, 0.16) : Qt.rgba(1, 1, 1, 0.08)
            opacity: view.busy !== "" && !working ? 0.5 : 1
            Behavior on color { ColorAnimation { duration: 150 } }
            HoverHandler { id: hover; onHoveredChanged: if (!hovered && view.forget === item.address) view.forget = "" }
            MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: item.joined && item.known ? Qt.ArrowCursor : Qt.PointingHandCursor; onClicked: view.choose(item.dev) }
            RowLayout {
                anchors { fill: parent; leftMargin: 14; rightMargin: 10 }
                spacing: 11
                Glyph {
                    Layout.preferredWidth: 20
                    readonly property string kind: item.dev?.icon ?? ""
                    text: kind.startsWith("audio-head") ? "\uf025" : kind.startsWith("audio") ? "\uf028" : kind === "phone" ? "\uf10b" : kind === "computer" ? "\uf109"
                        : kind === "input-gaming" ? "\uf11b" : kind === "input-keyboard" ? "\uf11c" : kind === "input-mouse" ? "\uf245" : "\uf294"
                    color: item.joined ? "#ffffff" : Theme.accent
                }
                Label { Layout.fillWidth: true; text: item.dev?.name ?? ""; font.weight: Font.DemiBold }
                Label {
                    visible: text !== ""
                    text: item.working ? view.step : item.over ? "" : item.joined ? (item.dev?.battery ? "bağlı  %" + item.dev.battery.percentage : "bağlı") : item.known ? "kayıtlı" : "yeni"
                    font.pixelSize: 11
                    color: item.joined ? Theme.faint : "#a9a4a6"
                }
                Chip { visible: item.working; base: "#1a1a1a"; label: "İptal"; onClicked: view.cancel(item.dev) }
                Chip { visible: item.over && item.known && view.busy === ""; base: "#1a1a1a"; label: view.forget === item.address ? "Silinsin mi?" : "Sil"; onClicked: view.drop(item.dev) }
                Chip { visible: item.over && item.joined && view.busy === ""; base: "#1a1a1a"; label: "Kes"; onClicked: item.dev.disconnectFromDevice() }
                Chip { visible: item.over && !item.joined && view.busy === ""; label: item.known ? "Bağlan" : "Ekle"; onClicked: view.choose(item.dev) }
            }
        }
    }
}
