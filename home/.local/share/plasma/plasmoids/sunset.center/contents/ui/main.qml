import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import "../../../sunset.clock/contents/ui/peek"
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasma5support as P5
import org.kde.notificationmanager as NM
import org.kde.plasma.private.volume as Volume
import org.kde.plasma.private.brightnesscontrolplugin as Brightness

PlasmoidItem {
    id: root
    Paint { applet: Plasmoid }
    preferredRepresentation: compactRepresentation
    Hold { applet: Plasmoid; item: root }
    toolTipMainText: "Kontrol ve bildirim merkezi"
    toolTipSubText: "Tekerlek: ses ve parlaklık  •  Sese sağ tık: sonraki çıkış\nMeta+S: ses çıkışı  •  Meta+M: mikrofon"

    readonly property var sink: Volume.PreferredDevice.sink
    readonly property var mic: Volume.PreferredDevice.source
    readonly property bool muted: sink?.muted ?? false
    readonly property bool micMuted: mic?.muted ?? true
    readonly property int volume: sink ? Math.round(sink.volume / 655.36) : 0
    readonly property bool dnd: {
        const until = settings.notificationsInhibitedUntil
        return !isNaN(until?.getTime()) && until.getTime() > Date.now()
    }
    readonly property alias history: historyModel
    readonly property alias screens: screens
    property int screenPercent: -1
    property string screenName: ""
    property int screenMax: 1
    function setBrightness(p) { screens.setBrightness(screenName, Math.max(1, Math.round(screenMax * p / 100))) }

    // what is shown where: chosen in the settings (page "Düzen")
    readonly property var pills: Theme.order(Plasmoid.configuration.pills, ["game", "brightness", "volume", "mic", "bell"])
    readonly property var sections: Theme.order(Plasmoid.configuration.sections, ["game", "sound", "mic", "brightness", "tiles", "notices"])
    readonly property var tiles: Theme.order(Plasmoid.configuration.tiles, ["dnd", "bluetooth", "night", "awake", "shot", "settings", "lock", "power"])
    function at(list, id) { return list.findIndex(o => o.id === id) }
    function has(list, id) { return list.some(o => o.id === id && o.on) }

    // Game mode lives in ~/.local/bin/sunset-gamemode; this only shows and switches it.
    property bool game: false
    property bool gameBusy: false
    onGameChanged: Peek.game = game
    function setGame(cmd) {
        if (gameBusy) return
        gameBusy = cmd !== "status"
        gameRunner.connectSource("$HOME/.local/bin/sunset-gamemode " + cmd)
    }
    P5.DataSource {
        id: gameRunner
        engine: "executable"
        onNewData: (source, data) => { root.game = data.stdout.trim() === "on"; root.gameBusy = false; disconnectSource(source) }
        Component.onCompleted: root.setGame("status")
    }

    function setVolume(p) {
        if (!sink) return
        sink.volume = Math.round(Math.max(0, Math.min(100, p)) * 655.36)
        if (p > 0 && sink.muted) sink.muted = false
    }
    function toggleDnd() {
        if (dnd) {
            settings.notificationsInhibitedUntil = undefined
        } else {
            const d = new Date()
            d.setFullYear(d.getFullYear() + 1)
            settings.notificationsInhibitedUntil = d
        }
        settings.save()
    }
    // sound devices: ~/.local/bin/sunset-audio lists and switches them
    property var outs: []
    property var ins: []
    property string audioBusy: ""
    property string audioError: ""
    readonly property var activeOut: outs.find(o => o.active) ?? null
    readonly property string audioTool: "$HOME/.local/bin/sunset-audio "
    function refreshAudio() { audioRunner.connectSource(audioTool + "list") }
    function pick(way, id) {
        if (audioBusy !== "") return
        audioBusy = id; audioError = ""
        audioRunner.connectSource(audioTool + way + " '" + id.replace(/'/g, "") + "'")
    }
    onSinkChanged: later.restart()
    onMicChanged: later.restart()
    Timer { id: later; interval: 400; running: true; onTriggered: root.refreshAudio() }
    P5.DataSource {
        id: audioRunner
        engine: "executable"
        onNewData: (source, data) => {
            disconnectSource(source)
            let r = null
            try { r = JSON.parse(data.stdout) } catch (e) { r = { error: "Ses aygıtları okunamadı" } }
            if (r.out) { root.outs = r.out; root.ins = r.in; return }
            root.audioBusy = ""
            root.audioError = r.error ?? ""
            root.refreshAudio()
        }
    }
    function run(cmd) { runner.connectSource(cmd) }

    property int unseen: 0
    onExpandedChanged: { if (expanded) { setGame("status"); refreshAudio(); audioError = "" } unseen = 0; historyModel.lastRead = new Date() }
    Connections {
        target: historyModel
        function onRowsInserted(parent, first, last) { if (!root.expanded) root.unseen += last - first + 1 }
        function onCountChanged() { root.unseen = Math.min(root.unseen, historyModel.count) }
    }

    P5.DataSource {
        id: runner
        engine: "executable"
        onNewData: (source) => disconnectSource(source)
    }
    NM.Settings { id: settings; live: true }
    NM.Notifications {
        id: historyModel
        showExpired: true
        showDismissed: true
        showJobs: true
        sortMode: NM.Notifications.SortByDate
        groupMode: NM.Notifications.GroupDisabled
        urgencies: NM.Notifications.CriticalUrgency | NM.Notifications.NormalUrgency
        // also keep notifications from apps that do not identify themselves
        blacklistedDesktopEntries: settings.historyBlacklistedApplications.filter(e => e !== "@other")
        Component.onCompleted: lastRead = new Date()
        blacklistedNotifyRcNames: settings.historyBlacklistedServices
    }
    Brightness.ScreenBrightnessControl { id: screens; isSilent: true }
    Instantiator {
        model: screens.displays
        delegate: QtObject {
            required property int index
            required property string displayName
            required property int brightness
            required property int maxBrightness
            readonly property int percent: Math.round(100 * brightness / Math.max(1, maxBrightness))
            function publish() {
                if (index === 0) { root.screenMax = maxBrightness; root.screenName = displayName; root.screenPercent = percent }
            }
            onPercentChanged: publish()
            Component.onCompleted: publish()
        }
    }

    compactRepresentation: Item {
        Follow {}
        Layout.minimumWidth: row.implicitWidth + 12
        Layout.preferredWidth: row.implicitWidth + 12
        Layout.maximumWidth: row.implicitWidth + 12
        GridLayout {
            id: row
            anchors.centerIn: parent
            rows: 1
            columnSpacing: 6
            Pill {
                Layout.row: 0; Layout.column: root.at(root.pills, "game")
                visible: root.has(root.pills, "game") && root.game
                glyph: "\uf11b"
                tint: "#ffffff"
                labelWidth: implicitLabel
                readonly property int implicitLabel: 36
                label: "Oyun"
                onClicked: root.setGame("off")
            }
            Pill {
                Layout.row: 0; Layout.column: root.at(root.pills, "brightness")
                visible: root.has(root.pills, "brightness") && root.screenPercent >= 0
                glyph: "\uf185"
                tint: Theme.soft
                label: root.screenPercent + "%"
                onClicked: root.expanded = !root.expanded
                onStepped: (d) => screens.adjustBrightnessRatio(d * 0.05)
            }
            Pill {
                Layout.row: 0; Layout.column: root.at(root.pills, "volume")
                visible: root.has(root.pills, "volume")
                // the icon tells where the sound goes
                glyph: !root.sink || root.muted || root.volume === 0 ? "\uf026" : root.activeOut?.glyph ?? "\uf028"
                tint: root.muted ? "#e6e6e6" : Theme.soft
                label: root.volume + "%"
                extra: Qt.RightButton
                onClicked: (m) => {
                    if (m.button === Qt.MiddleButton && root.sink) root.sink.muted = !root.sink.muted
                    else if (m.button === Qt.RightButton) root.run(root.audioTool + "next")
                    else root.expanded = !root.expanded
                }
                onStepped: (d) => root.setVolume(root.volume + d * 5)
            }
            Pill {
                Layout.row: 0; Layout.column: root.at(root.pills, "mic")
                visible: root.has(root.pills, "mic") && !!root.mic
                glyph: root.micMuted ? "\uf131" : "\uf130"
                tint: root.micMuted ? "#e6e6e6" : Theme.soft
                onClicked: if (root.mic) root.mic.muted = !root.mic.muted
            }
            Pill {
                id: bell
                Layout.row: 0; Layout.column: root.at(root.pills, "bell")
                visible: root.has(root.pills, "bell") || !["brightness", "volume", "mic"].some(p => root.has(root.pills, p))   // one always stays, to open the window
                glyph: root.dnd ? "\uf1f6" : "\uf0f3"
                tint: root.dnd ? "#e6e6e6" : Theme.soft
                onClicked: (m) => { if (m.button === Qt.MiddleButton) root.toggleDnd(); else root.expanded = !root.expanded }
                Rectangle {
                    readonly property int unread: root.unseen
                    anchors { right: parent.right; top: parent.top; margins: -3 }
                    width: 15; height: 15; radius: 7.5
                    color: "#ff3b5c"
                    scale: unread > 0 ? 1 : 0
                    Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.OutBack } }
                    Text {
                        anchors.centerIn: parent
                        text: Math.min(9, parent.unread)
                        color: "white"
                        font { family: "Inter"; pixelSize: 10; weight: Font.Bold }
                    }
                }
            }
        }
    }

    fullRepresentation: Center { center: root }
}
