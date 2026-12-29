// Lock screen in the look of the login screen. The unlocking logic follows
// KDE's own LockScreenUi.qml (GPL-2.0-or-later, Aleix Pol Gonzalez and others).
import QtQuick
import QtQuick.Window
import org.kde.kscreenlocker as ScreenLocker
import org.kde.plasma.private.sessions
import org.kde.plasma.private.keyboardindicator as KeyboardIndicator

Rectangle {
    id: root
    implicitWidth: 800; implicitHeight: 600
    color: "#141414"

    // names kscreenlocker looks for
    property bool debug: false
    property string notification
    signal clearPassword()
    signal notificationRepeated()
    property bool viewVisible: false

    readonly property color rose: "#d32a41"
    readonly property color deep: "#191919"
    property real light: 0
    property bool busy: false
    property bool done: false
    property bool openWithEnter: false    // unlocked without any password: wait for Enter
    property bool expectingPrompt: false
    property bool uiVisible: false
    readonly property bool animate: uiVisible || done
    property string note: ""
    property real kick: 0

    function wake() {
        if (done) return
        idle.restart()
        if (!uiVisible) { uiVisible = true; Window.window?.requestActivate(); pass.forceActiveFocus() }
    }
    function rest() { if (done || busy) return; PasswordSync.password = ""; note = ""; field.open = false; uiVisible = false }
    onUiVisibleChanged: {
        if (done) return
        if (uiVisible) authenticator.startAuthenticating()
        else authenticator.stopAuthenticating()
    }
    function submit() {
        if (openWithEnter) { Qt.quit(); return }
        if (busy || done || pass.text === "") return
        busy = true; note = ""; field.open = false
        authenticator.respond(pass.text)
    }
    function failed() {
        busy = false; note = "Şifre yanlış, tekrar dene"
        PasswordSync.password = ""
        shake.restart(); idle.restart(); pass.forceActiveFocus()
        authenticator.startAuthenticating()
    }
    function succeeded() {
        authenticator.stopAuthenticating()
        busy = false
        if (expectingPrompt && !authenticator.hadPrompt) { openWithEnter = true; note = ""; return }
        done = true; note = ""
        PasswordSync.password = ""
        dawn.start(); leave.start()
    }
    function say(message) { if (message) { note = message; wake() } }

    Connections {
        target: authenticator
        function onFailed(kind) { if (kind == 0) root.failed() }
        function onSucceeded() { root.succeeded() }
        function onInfoMessageChanged() { root.say(authenticator.infoMessage) }
        function onErrorMessageChanged() { root.say(authenticator.errorMessage) }
        function onPromptChanged() { root.say(authenticator.prompt) }
        function onPromptForSecretChanged() { pass.forceActiveFocus() }
    }
    onClearPassword: PasswordSync.password = ""
    Timer { interval: 1000; repeat: true; running: root.uiVisible && !root.done && !root.openWithEnter && !authenticator.unlocked; onTriggered: authenticator.startAuthenticating() }
    Timer { id: idle; interval: pass.text !== "" ? 30000 : 12000; onTriggered: root.busy ? restart() : root.rest() }
    Timer { interval: 15000; running: root.busy; onTriggered: { root.busy = false; pass.forceActiveFocus() } }
    Timer { id: leave; interval: 480; onTriggered: { Qt.quit(); stuck.start() } }
    // still here? then it was no real unlock: ask again
    Timer { id: stuck; interval: 1500; onTriggered: { root.done = false; root.light = 0; root.uiVisible = false; root.wake() } }
    NumberAnimation { id: dawn; target: root; property: "light"; to: 1; duration: 460; easing.type: Easing.OutCubic }

    SessionManagement {
        id: session
        onAboutToSuspend: { root.busy = false; root.rest() }
        onResumingFromSuspend: if (monitor.active || root.Window.active) root.wake()
    }
    KeyboardIndicator.KeyState { id: caps; key: Qt.Key_CapsLock }
    ScreenLocker.ActiveScreenMonitor {
        id: monitor
        lockscreenState: ScreenLocker.LockscreenState
        window: root.Window.window
        onActiveChanged: if (!active) root.uiVisible = false
    }
    MouseArea { anchors.fill: parent; cursorShape: root.uiVisible ? Qt.ArrowCursor : Qt.BlankCursor; onPressed: root.wake() }
    HoverHandler {
        property point last: Qt.point(-1, -1)
        onPointChanged: { const p = point.position; if (last.x >= 0 && (Math.abs(p.x - last.x) + Math.abs(p.y - last.y) > 2)) root.wake(); last = Qt.point(p.x, p.y) }
    }

    // ---- living picture -------------------------------------------------------
    // the picture chosen in KDE (right click > Set as Wallpaper > Lockscreen); the
    // moving lights were drawn for the sunset picture, others stay calm
    readonly property string chosen: { const i = String(wallpaper?.configuration?.Image ?? ""); return /\.(jpe?g|png|webp|avif|jxl|heif|heic|bmp|gif)$/i.test(i) ? (i.startsWith("/") ? "file://" + i.split("/").map(encodeURIComponent).join("/") : i) : "" }
    property bool chosenFailed: false
    readonly property bool own: chosen === "" || chosenFailed || chosen.includes("sunset-horizon-scenery")
    Image { id: picture; anchors.fill: parent; source: root.own ? "wallpaper.jpg" : root.chosen; onStatusChanged: if (status === Image.Error && !root.own) Qt.callLater(() => { root.chosenFailed = true })
        onSourceChanged: tex.scheduleUpdate()
        sourceSize: root.own ? undefined : Qt.size(2560, 1440); autoTransform: true; fillMode: Image.PreserveAspectCrop; asynchronous: false; visible: !living.ok }
    ShaderEffectSource { id: tex; sourceItem: picture; hideSource: living.ok; live: false; textureSize: Qt.size(root.width, root.height) }
    ShaderEffect {
        id: living
        readonly property bool ok: status !== ShaderEffect.Error && GraphicsInfo.api !== GraphicsInfo.Software
        anchors.fill: parent
        visible: ok
        property var source: tex
        property real time: 0
        property real light: root.light
        property real fx: 0
        property real aspect: width / Math.max(1, height)
        fragmentShader: "living.frag.qsb"
    }
    Timer { interval: 33; running: root.animate; repeat: true; onTriggered: { living.time += 0.033; ring.phase += 0.010; root.kick *= 0.84 } }
    Rectangle { anchors.fill: parent; visible: !living.ok; color: "#000000"; opacity: 0.45 * (1 - root.light) }

    // embers rising from the wet road
    Repeater {
        model: 26
        Rectangle {
            id: ember
            required property int index
            readonly property real seed: (index * 0.61803) % 1
            property real t: 0
            width: 2 + (index % 3); height: width; radius: width / 2
            color: index % 4 ? "#ffb08a" : "#ff6f7d"
            x: root.width * ((seed + 0.03 * Math.sin(t * 7 + index)) % 1)
            y: root.height * (0.98 - 0.62 * t)
            opacity: Math.sin(Math.PI * t) * 0.75 * card.shown
            visible: card.shown > 0
            NumberAnimation on t { from: 0; to: 1; duration: 9000 + 7000 * ember.seed; loops: Animation.Infinite; paused: !root.animate }
        }
    }

    // ---- card -------------------------------------------------------------------
    Rectangle {
        id: card
        readonly property real k: Math.max(0.75, Math.min(1.35, root.height / 1080))
        width: 430; height: 614
        scale: k
        x: root.width * 0.075 + (width * k - width) / 2 + slide - 40 * (1 - shown)
        anchors.verticalCenter: parent.verticalCenter
        radius: 30
        color: "#f7161616"
        border { width: 1; color: Qt.rgba(1, 1, 1, 0.12) }
        opacity: root.done ? 0 : shown
        property real shown: root.uiVisible ? 1 : 0
        Behavior on shown { NumberAnimation { duration: 450; easing.type: Easing.OutCubic } }
        visible: opacity > 0.001 || !root.done
        property real slide: 0
        Behavior on opacity { enabled: root.done; NumberAnimation { duration: 260 } }
        SequentialAnimation {
            id: shake
            NumberAnimation { target: card; property: "slide"; to: -14; duration: 55 }
            NumberAnimation { target: card; property: "slide"; to: 12; duration: 75 }
            NumberAnimation { target: card; property: "slide"; to: -7; duration: 70 }
            NumberAnimation { target: card; property: "slide"; to: 0; duration: 90 }
        }

        // ring with the animated GIF
        Item {
            id: ring
            property real phase: 0
            width: 300; height: 300
            anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 26 }
            Repeater {
                model: 72
                Item {
                    id: bar
                    required property int index
                    anchors.centerIn: parent
                    width: 4; height: 2 * 113
                    rotation: index * 5
                    readonly property real wave: Math.pow(0.5 + 0.5 * Math.sin((index / 72 * 4 - ring.phase * (root.busy ? 4 : 1)) * 2 * Math.PI), 2)
                    readonly property real jump: root.kick * (0.35 + 0.65 * Math.abs(Math.sin(index * 2.4 + pass.text.length * 1.7)))
                    Rectangle {
                        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.top }
                        width: 4; radius: 2
                        height: 6 + 8 * bar.wave + 20 * bar.jump
                        color: root.note !== "" && !caps.locked && !root.busy ? "#f06c66" : bar.jump > 0.3 ? "#f0c4cc" : root.rose
                        opacity: 0.35 + 0.45 * bar.wave + 0.4 * bar.jump
                    }
                }
            }
            Item {
                anchors.centerIn: parent
                width: 208; height: 208
                AnimatedImage { id: gif; anchors.fill: parent; source: "lockscreen.gif"; smooth: true; visible: false; paused: !root.animate }
                // round cut-out without extra modules: the corners get the card colour
                ShaderEffectSource { id: gifTex; sourceItem: gif; hideSource: true; textureSize: Qt.size(280, 280) }
                ShaderEffect { anchors.fill: parent; property var source: gifTex; fragmentShader: "round.frag.qsb" }
                Rectangle { anchors.fill: parent; radius: width / 2; color: "transparent"; border { width: 2; color: Qt.rgba(1, 1, 1, 0.16) } }
            }
        }

        // who
        Item {
            id: who
            anchors { left: parent.left; right: parent.right; top: ring.bottom; topMargin: 10 }
            height: 62
            Column {
                anchors.centerIn: parent
                spacing: 3
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: kscreenlocker_userName; textFormat: Text.PlainText; width: Math.min(implicitWidth, 290); elide: Text.ElideRight; color: "#ffffff"; font { family: "Inter"; pixelSize: 25; weight: Font.DemiBold } }
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: root.openWithEnter ? "Açmak için Enter'a bas" : "Beden dinlenirken ruhun gevşemesin. — Musashi"; color: "#a9a4a6"; font { family: "Inter"; pixelSize: 14 } }
            }
        }

        // password: every letter becomes a small bar, like the ring
        Rectangle {
            id: field
            property bool open: false
            anchors { left: parent.left; right: parent.right; top: who.bottom; margins: 34; topMargin: 16 }
            height: 56; radius: 28
            color: "#262425"
            border { width: pass.activeFocus ? 2 : 1; color: root.note !== "" && !caps.locked ? "#d32a41" : pass.activeFocus ? "#d32a41" : Qt.rgba(1, 1, 1, 0.12) }
            Behavior on border.color { ColorAnimation { duration: 180 } }
            TextInput {
                id: pass
                anchors { left: parent.left; right: eye.left; verticalCenter: parent.verticalCenter; leftMargin: 24; rightMargin: 8 }
                focus: true
                clip: true
                readOnly: root.busy || root.done
                text: PasswordSync.password
                Connections { target: PasswordSync; function onPasswordChanged() { if (pass.text !== PasswordSync.password) pass.text = PasswordSync.password } }
                echoMode: field.open ? TextInput.Normal : TextInput.Password
                inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText | Qt.ImhNoAutoUppercase
                color: field.open ? "#ffffff" : "transparent"
                selectionColor: field.open ? root.deep : "transparent"
                selectedTextColor: field.open ? "#ffffff" : "transparent"
                cursorDelegate: Rectangle { visible: field.open && pass.cursorVisible; width: 2; color: root.rose }
                font { family: "Inter"; pixelSize: 17 }
                onTextEdited: { PasswordSync.password = text; root.kick = 1; root.note = ""; root.wake() }
                onAccepted: root.submit()
                Keys.onEscapePressed: root.rest()
                Keys.onPressed: event => { root.wake(); event.accepted = false }
            }
            Text { anchors { left: pass.left; verticalCenter: parent.verticalCenter } visible: pass.text === ""; text: "Şifre"; color: "#8a8486"; font { family: "Inter"; pixelSize: 16 } }
            Row {
                visible: !field.open
                anchors { left: pass.left; verticalCenter: parent.verticalCenter }
                spacing: 6
                Repeater {
                    model: Math.min(24, pass.text.length)
                    Rectangle {
                        required property int index
                        anchors.verticalCenter: parent.verticalCenter
                        width: 4; radius: 2; color: root.rose
                        height: 0
                        Component.onCompleted: height = 12 + (index * 7) % 13
                        Behavior on height { NumberAnimation { duration: 260; easing.type: Easing.OutBack; easing.overshoot: 2.4 } }
                    }
                }
            }
            Text {
                id: eye
                anchors { right: go.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
                text: field.open ? "\uf070" : "\uf06e"
                visible: pass.text !== ""
                color: eyeArea.containsMouse ? "#ffffff" : "#8a8486"
                font { family: "Symbols Nerd Font"; pixelSize: 17 }
                MouseArea { id: eyeArea; anchors { fill: parent; margins: -9 } hoverEnabled: true; onClicked: { field.open = !field.open; pass.forceActiveFocus() } }
            }
            Rectangle {
                id: go
                anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
                width: 44; height: 44; radius: 22
                color: goArea.containsMouse ? "#a35d6c" : root.deep
                Behavior on color { ColorAnimation { duration: 150 } }
                Text {
                    id: arrow; anchors.centerIn: parent; text: root.busy ? "\uf110" : "\uf061"; color: "#ffffff"; font { family: "Symbols Nerd Font"; pixelSize: 18 }
                    RotationAnimator on rotation { running: root.busy; from: 0; to: 360; duration: 900; loops: Animation.Infinite; onRunningChanged: if (!running) Qt.callLater(() => { arrow.rotation = 0 }) }
                }
                MouseArea { id: goArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.submit() }
            }
        }
        Text {
            anchors { horizontalCenter: parent.horizontalCenter; top: field.bottom; topMargin: 11 }
            text: root.note !== "" ? root.note : caps.locked ? "Büyük harf (Caps Lock) açık" : ""
            textFormat: Text.PlainText
            color: root.note !== "" ? "#f08c86" : "#f0ba52"
            font { family: "Inter"; pixelSize: 14 }
        }

        // session, layout, power
        Item {
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 26 }
            height: 42
            component Pill: Rectangle {
                id: pill
                property string glyph
                property string label
                signal clicked()
                height: 42; radius: 21
                width: label === "" ? 42 : inner.implicitWidth + 28
                color: pa.containsMouse ? root.deep : "#262425"
                Behavior on color { ColorAnimation { duration: 150 } }
                Row {
                    id: inner
                    anchors.centerIn: parent
                    spacing: 8
                    Text { anchors.verticalCenter: parent.verticalCenter; visible: pill.glyph !== ""; text: pill.glyph; color: pa.containsMouse ? "#ffffff" : root.rose; font { family: "Symbols Nerd Font"; pixelSize: 16 } }
                    Text { anchors.verticalCenter: parent.verticalCenter; visible: pill.label !== ""; text: pill.label; textFormat: Text.PlainText; color: "#ececec"; font { family: "Inter"; pixelSize: 13; weight: Font.Medium } }
                }
                MouseArea { id: pa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: pill.clicked() }
            }
            Row {
                spacing: 8
                Repeater {     // fingerprint, face ... only when the system offers more than a password
                    id: ways
                    model: ScreenLocker.AuthenticatorModel
                    Pill {
                        required property int type
                        required property bool expectingPrompt
                        required property bool functional
                        required property string tooltip
                        function pick() { authenticator.authenticator = type; root.expectingPrompt = expectingPrompt; root.note = "" }
                        visible: ways.count > 1
                        enabled: functional
                        label: tooltip
                        onClicked: { pick(); pass.forceActiveFocus() }
                        Component.onCompleted: if (authenticator.authenticator === type) pick()
                    }
                }
            }
            Row {
                anchors.right: parent.right
                Pill { visible: session.canSuspend; glyph: "\uf186"; label: "Uyku"; onClicked: session.suspend() }
            }
        }
    }

    // ---- clock --------------------------------------------------------------------
    property var now: new Date()
    Timer { interval: 1000; running: true; repeat: true; onTriggered: root.now = new Date() }
    Column {
        anchors { right: parent.right; top: parent.top; margins: 56 * card.k }
        opacity: 1 - root.light
        Text { anchors.right: parent.right; text: Qt.formatTime(root.now, "HH:mm"); color: "#ffffff"; font { family: "Inter"; pixelSize: 84 * card.k; weight: Font.DemiBold } }
        Text { anchors.right: parent.right; text: root.now.toLocaleDateString(Qt.locale("tr_TR"), "d MMMM dddd"); color: "#e6dcdf"; font { family: "Inter"; pixelSize: 21 * card.k } }
    }

    // volume and brightness messages, KDE's own
    Loader {
        z: 2
        active: root.viewVisible
        source: "file:///usr/share/plasma/shells/org.kde.plasma.desktop/contents/lockscreen/LockOsd.qml"
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 24 }
    }
    Component.onCompleted: pass.forceActiveFocus()
}
