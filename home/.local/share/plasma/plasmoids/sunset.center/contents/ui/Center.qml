import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.bluezqt as BluezQt
import org.kde.notificationmanager as NM
import org.kde.plasma.plasma5support as P5
import org.kde.plasma.private.batterymonitor as Power
import org.kde.plasma.private.volume as Volume
import "../../../sunset.clock/contents/ui/peek"

Item {
    id: panel
    required property var center
    readonly property color text: "#ffffff"
    readonly property color dim: "#e6e6e6"
    readonly property color card: Qt.rgba(1, 1, 1, 0.09)
    property bool night: false
    readonly property color rose: Theme.accent
    readonly property bool open: center.expanded
    property bool apps: false
    property bool devices: false       // the Bluetooth list stands where the notifications are
    // without the notification list the window is only as tall as its content
    readonly property real tall: center.has(center.sections, "notices") ? 800 : Math.max(80, content.implicitHeight + 12)

    Layout.minimumWidth: 420
    Layout.preferredWidth: 420
    Layout.maximumWidth: 420
    Layout.minimumHeight: panel.tall
    Layout.preferredHeight: panel.tall
    Layout.maximumHeight: panel.tall

    Power.InhibitionControl {
        id: awake
        isSilent: true
        onIsManuallyInhibitedChanged: if (!isManuallyInhibited) panel.awakeUntil = 0
    }
    // keep awake for a chosen time; 0 = until it is switched off
    property bool awakeAsk: false
    property double awakeUntil: 0
    property int awakeLeft: 0          // minutes
    readonly property string awakeText: awakeUntil === 0 ? "Uyanık tut" : awakeLeft < 60 ? awakeLeft + " dk" : Math.floor(awakeLeft / 60) + " sa" + (awakeLeft % 60 ? " " + awakeLeft % 60 + " dk" : "")
    function keepAwake(minutes) {
        awakeAsk = false
        awakeUntil = minutes > 0 ? Date.now() + minutes * 60000 : 0
        awakeTick()
        if (!awake.isManuallyInhibited) awake.inhibit("Uyanık tut")
    }
    function awakeTick() {
        if (awakeUntil === 0) return
        const left = awakeUntil - Date.now()
        awakeLeft = Math.max(0, Math.ceil(left / 60000))
        if (left <= 0) { awakeUntil = 0; awake.uninhibit() }
    }
    Timer { interval: 5000; repeat: true; running: panel.awakeUntil > 0; onTriggered: panel.awakeTick() }
    P5.DataSource {
        id: nightReader
        engine: "executable"
        connectedSources: ["kreadconfig6 --file kwinrc --group NightColor --key Active"]
        onNewData: (source, data) => { panel.night = data.stdout.trim() === "true"; disconnectSource(source) }
    }
    readonly property var tileLooks: ({
        dnd: ["\uf1f6", "Rahatsız etme"], bluetooth: ["\uf294", "Bluetooth"], night: ["\uf186", "Gece ışığı"], awake: ["\uf0f4", "Uyanık tut"],
        shot: ["\uf030", "Ekran al"], settings: ["\uf013", "Ayarlar"], lock: ["\uf023", "Kilitle"], power: ["\uf011", "Kapat"]
    })
    function tileOn(id) {
        return id === "dnd" ? center.dnd : id === "bluetooth" ? BluezQt.Manager.bluetoothOperational : id === "night" ? night
             : id === "awake" ? awake.isManuallyInhibited : false
    }
    function tileRun(id) {
        if (id === "dnd") return center.toggleDnd()
        if (id === "bluetooth") { devices = !devices; return }
        if (id === "night") return toggleNight()
        if (id === "awake") return awake.isManuallyInhibited ? awake.uninhibit() : keepAwake(0)
        center.expanded = false
        center.run({ shot: "sleep 0.4; spectacle -r", settings: "systemsettings", lock: "loginctl lock-session",
                     power: "qdbus6 org.kde.LogoutPrompt /LogoutPrompt promptAll" }[id])
    }
    function toggleNight() {
        night = !night
        const k = "kwriteconfig6 --file kwinrc --group NightColor --key "
        center.run(k + "Mode Constant; " + k + "NightTemperature 4300; " + k + "Active " + night
                   + "; qdbus6 org.kde.KWin /KWin reconfigure")
    }
    function toggleBluetooth() {
        const on = BluezQt.Manager.bluetoothOperational
        BluezQt.Manager.bluetoothBlocked = on
        for (const a of BluezQt.Manager.adapters) a.powered = !on
    }
    function ago(d) {
        const m = Math.floor((Date.now() - d.getTime()) / 60000)
        return m < 1 ? "şimdi" : m < 60 ? m + " dk" : m < 1440 ? Math.floor(m / 60) + " sa" : Math.floor(m / 1440) + " gün"
    }

    // listening to a Bluetooth mic would push the headset into call sound, so only wired ones
    Volume.VolumeMonitor {
        id: level
        readonly property real now: panel.open && available ? volume : 0
        target: panel.open && !panel.center.micMuted && !(panel.center.ins.find(i => i.active)?.call ?? true) ? panel.center.mic : null
    }
    Instantiator {
        id: sinkList
        model: Volume.PulseObjectFilterModel { sourceModel: Volume.SinkModel {} filters: [{ role: "Name", value: n => !String(n).startsWith("easyeffects_") }] }
        delegate: QtObject { required property var model; readonly property var sink: model.PulseObject }
        function indexOf(i) { for (let k = 0; k < count; k++) if (objectAt(k)?.sink?.index === i) return k; return -1 }
        function indexAt(k) { return objectAt(k)?.sink?.index ?? -1 }
        function nameAt(k) { return k < 0 ? "" : objectAt(k)?.sink?.name ?? "" }
    }

    component Label: Text {
        color: panel.text
        font.family: "Inter"
        font.pixelSize: 13
        elide: Text.ElideRight
        textFormat: Text.PlainText
    }
    component Glyph: Text {
        color: panel.text
        font.family: "Symbols Nerd Font"
        font.pixelSize: 17
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
    }
    component Tile: Rectangle {
        id: tile
        property string glyph
        property string label
        property bool on: false
        signal clicked()
        signal rightClicked()
        Layout.fillWidth: true
        Layout.preferredWidth: 1
        implicitHeight: 54
        radius: 16
        color: on ? Theme.fill : hover.containsMouse ? Qt.rgba(1, 1, 1, 0.2) : panel.card
        scale: hover.pressed ? 0.94 : 1
        Behavior on color { ColorAnimation { duration: 180 } }
        Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
        Column {
            anchors.centerIn: parent
            spacing: 4
            Glyph { anchors.horizontalCenter: parent.horizontalCenter; text: tile.glyph; color: tile.on ? "#ffffff" : panel.text }
            Label {
                anchors.horizontalCenter: parent.horizontalCenter
                text: tile.label
                font.pixelSize: 11
                font.weight: Font.Medium
                color: tile.on ? "#ffffff" : panel.dim
            }
        }
        MouseArea {
            id: hover
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: (m) => m.button === Qt.RightButton ? tile.rightClicked() : tile.clicked()
        }
    }
    component Bar: RowLayout {
        id: bar
        property string glyph
        property string name
        property color tint
        property real value: 0
        property real shown: drag.pressed ? drag.live : value
        signal moved(real v)
        signal iconClicked()
        spacing: 12
        Glyph {
            Layout.preferredWidth: 20
            text: bar.glyph
            color: bar.tint
            MouseArea { anchors.fill: parent; anchors.margins: -6; onClicked: bar.iconClicked() }
        }
        Item {
            Layout.fillWidth: true
            implicitHeight: 20
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width; height: 8; radius: 4
                color: Qt.rgba(1, 1, 1, 0.18)
                Rectangle {
                    width: Math.max(8, parent.width * bar.shown / 100)
                    height: 8; radius: 4
                    color: bar.tint
                    Behavior on width { enabled: !drag.pressed; NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
                }
            }
            Rectangle {
                x: Math.max(0, Math.min(parent.width - width, parent.width * bar.shown / 100 - width / 2))
                anchors.verticalCenter: parent.verticalCenter
                width: 18; height: 18; radius: 9
                color: panel.text
                scale: drag.pressed ? 1.2 : 1
                Behavior on x { enabled: !drag.pressed; NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
                Behavior on scale { NumberAnimation { duration: 120 } }
            }
            MouseArea {
                id: drag
                property real live: 0
                anchors.fill: parent
                anchors.margins: -4
                cursorShape: Qt.PointingHandCursor
                function at(x) { live = Math.round(Math.max(0, Math.min(100, 100 * (x - 4) / (width - 8)))); bar.moved(live) }
                onPressed: (m) => at(m.x)
                onPositionChanged: (m) => at(m.x)
                onWheel: (w) => bar.moved(Math.max(0, Math.min(100, bar.value + (w.angleDelta.y > 0 ? 5 : -5))))
            }
        }
        Label { Layout.preferredWidth: 38; horizontalAlignment: Text.AlignRight; text: Math.round(bar.shown) + "%"; font.weight: Font.DemiBold; color: bar.tint }
    }

    // a device to choose
    component Device: Rectangle {
        id: dev
        required property var modelData
        property string way: "out"
        readonly property bool busy: panel.center.audioBusy === modelData.id
        width: Math.min(implicitWidth, 366)
        implicitWidth: line.implicitWidth + 24
        implicitHeight: 34
        radius: 17
        color: modelData.active ? Theme.fill : devArea.containsMouse ? Qt.rgba(1, 1, 1, 0.2) : Qt.rgba(1, 1, 1, 0.08)
        opacity: panel.center.audioBusy !== "" && !busy ? 0.5 : 1
        Behavior on color { ColorAnimation { duration: 180 } }
        Row {
            id: line
            anchors.centerIn: parent
            spacing: 7
            Glyph {
                anchors.verticalCenter: parent.verticalCenter
                text: dev.busy ? "\uf110" : dev.modelData.glyph
                font.pixelSize: 15
                color: dev.modelData.active ? "#ffffff" : panel.rose
                opacity: dev.modelData.ready === false && !dev.busy ? 0.55 : 1
                RotationAnimator on rotation { running: dev.busy && panel.open; from: 0; to: 360; duration: 900; loops: Animation.Infinite }
                onTextChanged: if (!dev.busy) Qt.callLater(() => { rotation = 0 })
            }
            Label { anchors.verticalCenter: parent.verticalCenter; text: dev.modelData.name; font { pixelSize: 12; weight: Font.DemiBold } opacity: dev.modelData.ready === false && !dev.busy ? 0.6 : 1 }
            Label {
                anchors.verticalCenter: parent.verticalCenter
                visible: text !== ""
                text: dev.busy ? "bekle…" : dev.modelData.ready === false ? "bağlan" : (dev.modelData.battery ?? -1) >= 0 ? "%" + dev.modelData.battery : ""
                font.pixelSize: 11
                color: dev.modelData.active ? Theme.faint : "#a9a4a6"
            }
        }
        MouseArea { id: devArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: if (!dev.modelData.active) panel.center.pick(dev.way, dev.modelData.id) }
    }
    component Card: Rectangle {
        default property alias inside: cardColumn.data
        Layout.fillWidth: true
        implicitHeight: cardColumn.implicitHeight + 26
        radius: 18
        color: panel.card
        ColumnLayout { id: cardColumn; anchors { left: parent.left; right: parent.right; top: parent.top; margins: 13; leftMargin: 14; rightMargin: 14 } spacing: 11 }
    }

    // Slide in when opened: transform and opacity only, so it is cheap for the GPU.
    GridLayout {
        id: content
        columns: 1
        anchors.fill: parent
        anchors.margins: 6
        rowSpacing: 12
        transform: Translate { id: shift }
        ParallelAnimation {
            id: intro
            NumberAnimation { target: shift; property: "x"; from: 70; to: 0; duration: 500; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.38, 1.21, 0.22, 1, 1, 1] }
            NumberAnimation { target: content; property: "opacity"; from: 0; to: 1; duration: 220 }
        }
        Connections {
            target: panel.center
            function onExpandedChanged() { if (panel.center.expanded) intro.restart(); else { panel.devices = false; panel.awakeAsk = false } }
        }

        Rectangle {
            id: gameCard
            Layout.row: panel.center.at(panel.center.sections, "game"); Layout.column: 0
            visible: panel.center.has(panel.center.sections, "game")
            readonly property bool on: panel.center.game
            Layout.fillWidth: true
            implicitHeight: 62
            radius: 18
            color: on ? Theme.fill : gameArea.containsMouse ? Qt.rgba(1, 1, 1, 0.2) : panel.card
            scale: gameArea.pressed ? 0.97 : 1
            opacity: panel.center.gameBusy ? 0.6 : 1
            Behavior on color { ColorAnimation { duration: 200 } }
            Behavior on scale { NumberAnimation { duration: 120 } }
            Glyph { id: pad; x: 20; anchors.verticalCenter: parent.verticalCenter; text: "\uf11b"; font.pixelSize: 24; color: gameCard.on ? "#ffffff" : panel.rose }
            Column {
                anchors { left: pad.right; leftMargin: 16; verticalCenter: parent.verticalCenter }
                spacing: 2
                Label { text: "Oyun modu"; font.pixelSize: 14; font.weight: Font.Bold }
                Label { text: gameCard.on ? "Açık: güç oyunda, efektler ve bildirimler kapalı" : "Efektleri kapat, gücü oyuna ver"; font.pixelSize: 11; color: gameCard.on ? Theme.faint : panel.dim }
            }
            MouseArea { id: gameArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: panel.center.setGame("toggle") }
        }

        Card {
            Layout.row: panel.center.at(panel.center.sections, "sound"); Layout.column: 0
            visible: panel.center.has(panel.center.sections, "sound")
            Bar {
                Layout.fillWidth: true
                glyph: panel.center.muted ? "\uf026" : "\uf028"
                tint: panel.rose
                value: Math.min(100, panel.center.volume)
                onMoved: (v) => panel.center.setVolume(v)
                onIconClicked: if (panel.center.sink) panel.center.sink.muted = !panel.center.sink.muted
            }
            Flow {
                Layout.fillWidth: true
                spacing: 7
                Repeater { model: panel.center.outs; Device {} }
            }
            Label {
                Layout.fillWidth: true
                visible: text !== ""
                text: panel.center.audioError
                color: "#ff7d8f"
                font.pixelSize: 11
                wrapMode: Text.Wrap
            }
            Label {
                visible: streams.count > 0
                text: (panel.apps ? "▾" : "▸") + "  Uygulamaların sesi (" + streams.count + ")"
                font { pixelSize: 12; weight: Font.Medium }
                color: appsArea.containsMouse ? panel.text : panel.dim
                MouseArea { id: appsArea; anchors { fill: parent; margins: -4 } hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: panel.apps = !panel.apps }
            }
            Repeater {
                id: streams
                model: Volume.PulseObjectFilterModel { sourceModel: Volume.SinkInputModel {} filters: [{ role: "VirtualStream", value: false }] }
                RowLayout {
                    id: app
                    required property var model
                    readonly property var s: model.PulseObject
                    readonly property int at: sinkList.indexOf(s?.deviceIndex ?? -1)
                    visible: panel.apps
                    Layout.fillWidth: true
                    spacing: 8
                    Label { Layout.preferredWidth: 84; text: app.s?.client?.name ?? app.s?.name ?? ""; font.pixelSize: 12 }
                    Bar {
                        Layout.fillWidth: true
                        glyph: app.s?.muted ? "\uf026" : "\uf028"
                        tint: panel.rose
                        value: Math.min(100, Math.round((app.s?.volume ?? 0) / 655.36))
                        onMoved: (v) => { if (app.s) app.s.volume = Math.round(v * 655.36) }
                        onIconClicked: if (app.s) app.s.muted = !app.s.muted
                    }
                    // send only this app to another output
                    Glyph {
                        visible: sinkList.count > 1
                        text: panel.center.outs.find(o => o.sink === sinkList.nameAt(app.at))?.glyph ?? "\uf028"
                        font.pixelSize: 15
                        color: move.containsMouse ? panel.text : panel.rose
                        MouseArea { id: move; anchors { fill: parent; margins: -6 } hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: app.s.deviceIndex = sinkList.indexAt((app.at + 1) % sinkList.count) }
                    }
                }
            }
        }

        Card {
            Layout.row: panel.center.at(panel.center.sections, "mic"); Layout.column: 0
            visible: panel.center.has(panel.center.sections, "mic") && !!panel.center.mic
            Bar {
                Layout.fillWidth: true
                visible: !!panel.center.mic
                glyph: panel.center.micMuted ? "\uf131" : "\uf130"
                tint: panel.rose
                value: Math.min(100, Math.round((panel.center.mic?.volume ?? 0) / 655.36))
                onMoved: (v) => { if (panel.center.mic) panel.center.mic.volume = Math.round(v * 655.36) }
                onIconClicked: if (panel.center.mic) panel.center.mic.muted = !panel.center.mic.muted
            }
            // live level: speak and watch it move; red on the right means too loud
            Row {
                Layout.leftMargin: 32
                visible: level.available
                spacing: 3
                Repeater {
                    model: 40
                    Rectangle {
                        required property int index
                        width: 4; height: 7; radius: 2
                        color: level.now * 40 > index ? (index > 33 ? "#ff5a70" : panel.rose) : Qt.rgba(1, 1, 1, 0.13)
                    }
                }
            }
            Flow {
                Layout.fillWidth: true
                spacing: 7
                Repeater { model: panel.center.ins; Device { way: "in" } }
            }
            Label {
                Layout.fillWidth: true
                visible: text !== ""
                text: panel.center.ins.some(i => i.active && i.call) ? "Kulaklığın mikrofonu açıkken Bluetooth sesi arama kalitesine düşer. Oyunda iyi ses için laptop mikrofonunu seç." : level.now >= 0.98 ? "Mikrofon çok yüksek, ses patlıyor. Kaydırıcıyı biraz kıs." : ""
                color: "#f0ba52"
                font.pixelSize: 11
                wrapMode: Text.Wrap
            }
        }

        Card {
            Layout.row: panel.center.at(panel.center.sections, "brightness"); Layout.column: 0
            visible: panel.center.has(panel.center.sections, "brightness") && panel.center.screenPercent >= 0
            Repeater {
                model: panel.center.screens.displays
                Bar {
                    required property string displayName
                    required property int brightness
                    required property int maxBrightness
                    Layout.fillWidth: true
                    glyph: "\uf185"
                    tint: panel.rose
                    value: 100 * brightness / Math.max(1, maxBrightness)
                    onMoved: (v) => panel.center.screens.setBrightness(displayName, Math.max(1, Math.round(maxBrightness * v / 100)))
                }
            }
        }

        GridLayout {
            id: tileGrid
            Layout.row: panel.center.at(panel.center.sections, "tiles"); Layout.column: 0
            visible: panel.center.has(panel.center.sections, "tiles") && wanted.length > 0
            readonly property var wanted: panel.center.tiles.filter(t => t.on)
            Layout.fillWidth: true
            columns: Math.max(1, Math.min(4, wanted.length))
            columnSpacing: 8
            rowSpacing: 8
            Repeater {
                model: tileGrid.wanted.map(t => t.id)
                Tile {
                    required property string modelData
                    readonly property var look: panel.tileLooks[modelData]
                    glyph: look[0]
                    label: modelData === "awake" ? panel.awakeText : look[1]
                    on: panel.tileOn(modelData)
                    onClicked: panel.tileRun(modelData)
                    onRightClicked: if (modelData === "bluetooth") panel.toggleBluetooth(); else if (modelData === "awake") panel.awakeAsk = !panel.awakeAsk
                }
            }
            Card {
                Layout.columnSpan: tileGrid.columns
                visible: panel.awakeAsk
                Label { text: "Ne kadar uyanık kalsın?"; font { pixelSize: 12; weight: Font.DemiBold } }
                Flow {
                    Layout.fillWidth: true
                    spacing: 7
                    Repeater {
                        model: [[15, "15 dk"], [30, "30 dk"], [60, "1 sa"], [120, "2 sa"], [180, "3 sa"], [240, "4 sa"], [480, "8 sa"], [0, "Süresiz"]]
                        Rectangle {
                            id: time
                            required property var modelData
                            width: 88; height: 32; radius: 16
                            color: timeArea.containsMouse ? Theme.strong : Theme.fill
                            Behavior on color { ColorAnimation { duration: 150 } }
                            Label { anchors.centerIn: parent; text: time.modelData[1]; font { pixelSize: 12; weight: Font.DemiBold } }
                            MouseArea { id: timeArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: panel.keepAwake(time.modelData[0]) }
                        }
                    }
                }
            }
        }

        Bluetooth {
            Layout.row: panel.center.at(panel.center.sections, "notices"); Layout.column: 0
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: panel.devices
            center: panel.center
            active: panel.open && panel.devices
            onClosed: panel.devices = false
            onToggled: panel.toggleBluetooth()
        }

        ColumnLayout {
            Layout.row: panel.center.at(panel.center.sections, "notices"); Layout.column: 0
            visible: panel.center.has(panel.center.sections, "notices") && !panel.devices
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 12
            RowLayout {
                Label { Layout.fillWidth: true; text: "Bildirimler"; font.pixelSize: 15; font.weight: Font.Bold }
                Rectangle {
                    implicitWidth: clearText.implicitWidth + 26
                    implicitHeight: 30
                    radius: 15
                    opacity: list.count > 0 ? 1 : 0.4
                    color: clearArea.containsMouse && list.count > 0 ? "#8c8c8c" : panel.card
                    Behavior on color { ColorAnimation { duration: 150 } }
                    Label { id: clearText; anchors.centerIn: parent; text: "Tümünü temizle"; font.pixelSize: 12 }
                    MouseArea {
                        id: clearArea
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: panel.center.history.clear(NM.Notifications.ClearExpired)
                    }
                }
            }

            ListView {
                id: list
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: 8
                reuseItems: true
                boundsBehavior: Flickable.StopAtBounds
                model: panel.center.history
                add: Transition { NumberAnimation { properties: "opacity"; from: 0; to: 1; duration: 200 } }
                remove: Transition {
                    NumberAnimation { property: "x"; to: 420; duration: 220; easing.type: Easing.InCubic }
                    NumberAnimation { property: "opacity"; to: 0; duration: 220 }
                }
                displaced: Transition {
                    NumberAnimation { property: "y"; duration: 220; easing.type: Easing.OutCubic }
                    NumberAnimation { property: "opacity"; to: 1; duration: 120 } // finish an interrupted fade-in
                }

                Label {
                    anchors.centerIn: parent
                    visible: list.count === 0
                    text: "Yeni bildirim yok"
                    color: panel.dim
                }

                delegate: Rectangle {
                    id: item
                    required property var model
                    required property int index
                    readonly property bool isJob: model.type === NM.Notifications.JobType
                    readonly property bool critical: model.urgency === NM.Notifications.CriticalUrgency
                    width: ListView.view.width
                    height: Math.max(66, col.implicitHeight + 24)
                    radius: 16
                    color: itemArea.containsMouse ? Qt.rgba(1, 1, 1, 0.16) : panel.card
                    border.width: critical ? 1.5 : 0
                    border.color: Theme.edge
                    Behavior on color { ColorAnimation { duration: 150 } }
                    MouseArea {
                        id: itemArea
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: {
                            const i = list.model.index(item.index, 0)
                            if (item.model.hasDefaultAction) {
                                list.model.invokeDefaultAction(i, NM.Notifications.None)
                                panel.center.expanded = false
                            }
                        }
                    }
                    Kirigami.Icon {
                        id: icon
                        anchors { left: parent.left; leftMargin: 14; verticalCenter: parent.verticalCenter }
                        width: 34; height: 34
                        source: item.model.iconName || item.model.applicationIconName || "preferences-desktop-notification"
                    }
                    ColumnLayout {
                        id: col
                        anchors { left: icon.right; leftMargin: 12; right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
                        spacing: 3
                        RowLayout {
                            Label { Layout.fillWidth: true; text: item.model.summary || item.model.applicationName || ""; font.weight: Font.DemiBold }
                            Label { visible: !itemArea.containsMouse && !close.containsMouse; text: panel.ago(item.model.updated || item.model.created); font.pixelSize: 11; color: panel.dim }
                            Glyph {
                                visible: itemArea.containsMouse || close.containsMouse
                                text: "\uf00d"
                                font.pixelSize: 14
                                color: close.containsMouse ? Theme.edge : panel.dim
                                MouseArea {
                                    id: close
                                    anchors.fill: parent
                                    anchors.margins: -8
                                    hoverEnabled: true
                                    onClicked: list.model.close(list.model.index(item.index, 0))
                                }
                            }
                        }
                        Label {
                            Layout.fillWidth: true
                            visible: text !== ""
                            text: (item.model.body || "").replace(/<br\s*\/?>/gi, " ").replace(/<[^>]*>/g, "")
                                  .replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(/&quot;/g, "\"").replace(/&amp;/g, "&")
                            color: panel.dim
                            font.pixelSize: 12
                            wrapMode: Text.Wrap
                            maximumLineCount: 2
                        }
                        Rectangle {
                            Layout.fillWidth: true
                            visible: item.isJob && item.model.jobState !== NM.Notifications.JobStateStopped
                            implicitHeight: 5
                            radius: 2.5
                            color: Qt.rgba(1, 1, 1, 0.2)
                            Rectangle { width: parent.width * (item.model.percentage || 0) / 100; height: 5; radius: 2.5; color: "#e4e4e4" }
                        }
                    }
                }
            }
        }
    }
}
