import QtQuick
import QtQuick.Effects
import org.kde.coreaddons as KCoreAddons
import org.kde.plasma.private.sessions

FocusScope {
    id: dial
    anchors.fill: parent
    focus: true
    readonly property Item host: parent
    readonly property bool all: sdtype === ShutdownType.ShutdownTypeDefault
    readonly property color rose: "#d32a41"     // same as the lock and login screens
    readonly property color deep: "#191919"

    // ---- what can be done -------------------------------------------------
    // wait: the sun sets first and the step can be taken back; others act at once
    readonly property var actions: {
        const l = [], up = softwareUpdatePending, T = ShutdownType
        if (maysd && (all || sdtype === T.ShutdownTypeHalt)) {
            l.push({ id: "halt", glyph: "\uf011", name: up ? "Güncelle ve kapat" : "Kapat", doing: "Bilgisayar kapanıyor", wait: true, run: () => up ? host.haltUpdateRequested() : host.haltRequested() })
            if (up) l.push({ id: "halt2", glyph: "\uf011", name: "Güncellemeden kapat", doing: "Bilgisayar kapanıyor", wait: true, run: () => host.haltRequested() })
        }
        if (maysd && (all || sdtype === T.ShutdownTypeReboot)) {
            l.push({ id: "reboot", glyph: "\uf01e", name: up ? "Güncelle ve yeniden başlat" : "Yeniden başlat", doing: "Yeniden başlatılıyor", wait: true, run: () => up ? host.rebootUpdateRequested() : host.rebootRequested() })
            if (up) l.push({ id: "reboot2", glyph: "\uf01e", name: "Güncellemeden yeniden başlat", doing: "Yeniden başlatılıyor", wait: true, run: () => host.rebootRequested() })
        }
        if (canLogout && (all || sdtype === T.ShutdownTypeNone))
            l.push({ id: "logout", glyph: "\uf08b", name: "Oturumu kapat", doing: "Oturum kapanıyor", wait: true, run: () => host.logoutRequested() })
        if (all) {
            l.push({ id: "lock", glyph: "\uf023", name: "Kilitle", doing: "", wait: false, run: () => host.lockScreenRequested() })
            if (spdMethods.SuspendState) l.push({ id: "sleep", glyph: "\uf186", name: "Uyku", doing: "", wait: false, run: () => host.suspendRequested(2) })
            if (spdMethods.HibernateState) l.push({ id: "hibernate", glyph: "\uf2dc", name: "Hazırda beklet", doing: "", wait: false, run: () => host.suspendRequested(4) })
        }
        return l
    }
    property int index: 0
    readonly property var current: actions[index] ?? null
    readonly property real step: 360 / Math.max(1, actions.length)

    // ---- the sun ----------------------------------------------------------
    property bool setting: false
    property real kick: 0               // ring jumps when the choice changes
    property real sunk: 0               // 0 = up, 1 = below the horizon
    onSunkChanged: if (host?.setDusk) host.setDusk(sunk)
    function choose(i) {
        const n = actions.length
        if (!n) return
        auto.stop()
        const to = ((i % n) + n) % n
        if (to !== index) kick = 1
        index = to
    }
    function go() {
        if (!current) return
        auto.stop()
        if (setting) { sunset.stop(); current.run(); return }   // second press: do it now
        if (!current.wait) { current.run(); return }
        setting = true; sunrise.stop(); sunset.start()
    }
    function back() {
        if (setting) { setting = false; sunset.stop(); sunrise.start() }
        else host.cancelRequested()
    }
    SequentialAnimation {
        id: sunset
        NumberAnimation { target: dial; property: "sunk"; to: 1; duration: 3000; easing.type: Easing.InOutSine }
        ScriptAction { script: dial.current.run() }
    }
    NumberAnimation { id: sunrise; target: dial; property: "sunk"; to: 0; duration: 450; easing.type: Easing.OutBack }

    // asked for one thing only (menu entry, power key): acts by itself after 30 s, like Plasma
    property int secondsLeft: 30
    Timer { id: auto; interval: 1000; repeat: true; running: !dial.all && dial.actions.length > 0; onTriggered: if (--dial.secondsLeft <= 0) { stop(); dial.current.run() } }

    Keys.onPressed: event => {
        if (event.key === Qt.Key_Escape) back()
        else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) { if (!event.isAutoRepeat) go() }
        else if (setting) return
        else if (event.key >= Qt.Key_1 && event.key <= Qt.Key_9) { if (event.key - Qt.Key_1 < actions.length) choose(event.key - Qt.Key_1) }
        else if (event.key === Qt.Key_Right || event.key === Qt.Key_Down || event.key === Qt.Key_Tab) choose(index + 1)
        else if (event.key === Qt.Key_Left || event.key === Qt.Key_Up || event.key === Qt.Key_Backtab) choose(index - 1)
        else return
        event.accepted = true
    }
    onHostChanged: forceActiveFocus()
    Component.onCompleted: { forceActiveFocus(); intro.start() }

    property real shown: 0
    NumberAnimation { id: intro; target: dial; property: "shown"; from: 0; to: 1; duration: 520; easing.type: Easing.OutCubic }

    property var now: new Date()
    Timer { interval: 1000; running: true; repeat: true; onTriggered: dial.now = new Date() }
    KCoreAddons.KUser { id: user }
    SessionsModel { id: others; includeUnusedSessions: false; includeOwnSession: false }

    // ---- red light behind the dial and embers, as on the lock screen ----------
    Canvas {
        id: glow
        anchors.centerIn: stage
        width: 1100; height: 1100
        opacity: dial.shown * (1 - 0.8 * dial.sunk)
        onPaint: {
            const c = getContext("2d"), g = c.createRadialGradient(550, 550, 60, 550, 550, 540)
            g.addColorStop(0, "rgba(211,42,65,0.30)"); g.addColorStop(0.45, "rgba(150,26,44,0.12)"); g.addColorStop(1, "rgba(120,20,36,0)")
            c.reset(); c.fillStyle = g; c.fillRect(0, 0, width, height)
        }
    }
    Repeater {
        model: 24
        Rectangle {
            id: ember
            required property int index
            readonly property real seed: (index * 0.61803) % 1
            property real t: 0
            width: 2 + (index % 3); height: width; radius: width / 2
            color: index % 4 ? "#ff8a7a" : "#ff4f5e"
            x: dial.width * ((seed + 0.03 * Math.sin(t * 7 + index)) % 1)
            y: dial.height * (1 - 0.75 * ((t + (index * 0.37) % 1) % 1))
            opacity: Math.sin(Math.PI * ((t + (index * 0.37) % 1) % 1)) * 0.7 * dial.shown * (1 - dial.sunk)
            NumberAnimation on t { from: 0; to: 1; duration: 9000 + 7000 * ember.seed; loops: Animation.Infinite }
        }
    }

    // ---- clock and greeting -------------------------------------------------
    Column {
        anchors { horizontalCenter: parent.horizontalCenter; bottom: stage.top; bottomMargin: Math.max(8, dial.height * 0.02) }
        opacity: dial.shown * (1 - dial.sunk)
        spacing: 2
        Text { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatTime(dial.now, "HH:mm"); color: "#f2f2f2"; font { family: "Inter"; pixelSize: 46; weight: Font.DemiBold } }
        Text { anchors.horizontalCenter: parent.horizontalCenter; textFormat: Text.PlainText; text: dial.now.toLocaleDateString(Qt.locale("tr_TR"), "d MMMM dddd") + (user.fullName || user.loginName ? "  ·  " + (user.fullName || user.loginName) : ""); color: "#a9a4a6"; font { family: "Inter"; pixelSize: 15 } }
    }

    // ---- the dial -----------------------------------------------------------
    Item {
        id: stage
        width: 620; height: 620
        anchors { centerIn: parent; verticalCenterOffset: 34 }
        scale: Math.min(1, dial.height / 900) * (0.9 + 0.1 * dial.shown)
        opacity: dial.shown

        // the pointer chooses by direction, it does not have to hit a button
        MouseArea {
            id: aim
            anchors.fill: parent
            hoverEnabled: true
            enabled: true
            function dist(x, y) { return Math.hypot(x - width / 2, y - height / 2) }
            onPositionChanged: m => {
                if (dial.setting || dial.actions.length < 2 || dist(m.x, m.y) < 60) return
                const a = Math.atan2(m.x - width / 2, height / 2 - m.y) * 180 / Math.PI
                const i = Math.round((a + 360) / dial.step) % dial.actions.length
                if (i !== dial.index) dial.choose(i)
            }
            onClicked: dial.setting ? dial.back() : dial.go()
        }

        // which way the ring leans; takes the short way round
        property real lean: dial.index * dial.step
        Behavior on lean { RotationAnimation { direction: RotationAnimation.Shortest; duration: 380; easing.type: Easing.OutBack; easing.overshoot: 1.1 } }
        property real phase: 0
        Timer { interval: 33; running: dial.visible; repeat: true; onTriggered: { stage.phase += 0.012; dial.kick *= 0.84 } }

        Repeater {
            model: 72
            Item {
                id: bar
                required property int index
                anchors.centerIn: parent
                width: 4; height: 2 * 142
                readonly property real a: index * 5
                rotation: a
                readonly property real off: Math.abs(((a - stage.lean) % 360 + 540) % 360 - 180)
                readonly property real near: dial.setting ? 0 : Math.exp(-off * off / 700)
                readonly property real wave: Math.pow(0.5 + 0.5 * Math.sin((index / 72 * 4 - stage.phase) * 2 * Math.PI), 2)
                // while the sun sets the ring is the clock: bars go out one after another
                readonly property bool lit: dial.setting ? index / 72 >= dial.sunk : (dial.all || index / 72 < dial.secondsLeft / 30)
                Rectangle {
                    anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.top }
                    width: 4; radius: 2
                    height: 7 + 7 * bar.wave + 34 * bar.near + 12 * dial.kick * Math.abs(Math.sin(bar.index * 2.4))
                    color: bar.near > 0.35 ? "#ff8090" : dial.rose
                    opacity: bar.lit ? 0.4 + 0.35 * bar.wave + 0.35 * bar.near : 0.08
                    Behavior on opacity { NumberAnimation { duration: 180 } }
                }
            }
        }

        // round window with the samurai; while the step counts down the horse
        // slows, the colour drains and it gets dark
        Item {
            id: porthole
            anchors.centerIn: parent
            width: 256; height: 256
            AnimatedImage { id: rider; anchors.fill: parent; source: "samurai.gif"; smooth: true; visible: false; speed: 1 - 0.75 * dial.sunk }
            Rectangle { id: disc; anchors.fill: parent; radius: width / 2; visible: false; layer.enabled: true; layer.smooth: true }
            MultiEffect {
                anchors.fill: parent
                source: rider
                maskEnabled: true
                maskSource: disc
                maskThresholdMin: 0.5
                maskSpreadAtMin: 1
                saturation: -0.9 * dial.sunk
                brightness: -0.45 * dial.sunk
            }
            Rectangle { anchors.fill: parent; radius: width / 2; color: "transparent"; border { width: 2; color: Qt.rgba(1, 1, 1, 0.16) } }
            Text {
                id: count
                anchors.centerIn: parent
                readonly property int secs: Math.max(1, Math.ceil(3 * (1 - dial.sunk)))
                visible: dial.setting || dial.sunk > 0.02
                opacity: Math.min(1, dial.sunk * 6)
                text: secs
                color: "#ffffff"
                style: Text.Outline; styleColor: "#60000000"
                font { family: "Inter"; pixelSize: 104; weight: Font.Bold }
                onSecsChanged: if (visible) beat.restart()
                NumberAnimation { id: beat; target: count; property: "scale"; from: 1.35; to: 1; duration: 420; easing.type: Easing.OutCubic }
            }
        }

        // choices around the ring
        Repeater {
            model: dial.actions.length
            Item {
                id: sat
                required property int index
                readonly property var entry: dial.actions[index]
                readonly property bool on: index === dial.index
                readonly property real a: index * dial.step * Math.PI / 180
                x: stage.width / 2 + 238 * dial.shown * Math.sin(a) - width / 2
                y: stage.height / 2 - 238 * dial.shown * Math.cos(a) - height / 2
                width: 76; height: 76
                opacity: dial.setting ? (on ? 1 : 0.12) : 1
                Behavior on opacity { NumberAnimation { duration: 250 } }
                Rectangle {
                    anchors.fill: parent
                    radius: width / 2
                    color: sat.on ? dial.rose : "#262425"
                    border { width: sat.on ? 2 : 1; color: sat.on ? "#ff8090" : Qt.rgba(1, 1, 1, 0.12) }
                    scale: sat.on ? 1.12 : 0.92
                    Behavior on color { ColorAnimation { duration: 160 } }
                    Behavior on scale { NumberAnimation { duration: 300; easing.type: Easing.OutBack } }
                    Text { anchors.centerIn: parent; text: sat.entry?.glyph ?? ""; color: sat.on ? "#ffffff" : "#c9c4c6"; font { family: "Symbols Nerd Font"; pixelSize: 26 } }
                }
                Text {     // every button says what it does
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: Math.cos(sat.a) > 0.9 ? -height - 8 : parent.height + 5     // the top one stays clear of the ring
                    visible: dial.actions.length > 1
                    text: sat.entry?.name ?? ""
                    color: sat.on ? "#ffffff" : "#a9a4a6"
                    font { family: "Inter"; pixelSize: 13; weight: sat.on ? Font.DemiBold : Font.Normal }
                }
            }
        }
    }

    // ---- name of the choice, hints, warnings -----------------------------------
    Column {
        anchors { horizontalCenter: parent.horizontalCenter; top: stage.bottom; topMargin: 14 }
        opacity: dial.shown
        spacing: 7
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: !dial.current ? "" : dial.setting ? dial.current.doing : dial.current.name
            color: "#ffffff"
            font { family: "Inter"; pixelSize: 25; weight: Font.DemiBold }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: dial.setting ? "Vazgeçmek için tıkla ya da Esc  ·  Hemen yapmak için Enter"
                : auto.running ? dial.secondsLeft + " saniye sonra kendiliğinden yapılacak  ·  Vazgeç: Esc"
                : "Fare, yön tuşları ya da 1-" + dial.actions.length + " ile seç  ·  Enter ile onayla  ·  Vazgeç: Esc"
            color: "#a9a4a6"
            font { family: "Inter"; pixelSize: 14 }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: text !== ""
            text: others.count > 0 && dial.current && /halt|reboot/.test(dial.current.id) ? others.count + " kullanıcının daha oturumu açık, kaydedilmemiş işleri kaybolabilir."
                : rebootToFirmwareSetup ? "Yeniden başlatınca BIOS/UEFI ayarları açılacak."
                : rebootToBootLoaderMenu ? "Yeniden başlatınca önyükleme menüsü açılacak."
                : rebootToBootLoaderEntry !== "" ? "Yeniden başlatınca açılacak: " + rebootToBootLoaderEntry : ""
            textFormat: Text.PlainText
            color: "#f0ba52"
            font { family: "Inter"; pixelSize: 14 }
        }
    }
}
