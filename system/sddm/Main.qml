import QtQuick
import QtQuick.Window

Rectangle {
    id: root
    width: 1920; height: 1080
    color: "#141414"

    readonly property color rose: "#d32a41"
    readonly property color deep: "#191919"
    property real light: 0
    property bool busy: false
    property bool done: false
    property string note: ""
    property int userAt: 0
    property int sessionAt: 0
    property var users: []
    property var sessions: []
    property real kick: 0                 // ring jump after a key press
    readonly property var user: users[userAt] ?? null

    // the models only speak to delegates: copy what is needed
    Instantiator {
        model: userModel
        delegate: QtObject { required property string name; required property string realName; required property string icon }
        onObjectAdded: (i, o) => { const l = root.users.slice(); l.splice(i, 0, { login: o.name, name: o.realName || o.name, icon: o.icon }); root.users = l; if (i === userModel.lastIndex) root.userAt = i }
    }
    Instantiator {
        model: sessionModel
        delegate: QtObject { required property string name; required property string file }
        onObjectAdded: (i, o) => { const l = root.sessions.slice(); l.splice(i, 0, { name: o.name, file: o.file }); root.sessions = l; root.sessionAt = Math.max(0, l.findIndex(s => /(^|\/)plasma\.desktop$/.test(s.file))) }
    }

    function submit() {
        if (busy || !user) return
        busy = true; note = ""
        sddm.login(user.login, pass.text, sessionAt)
    }
    function pickUser(step) {
        if (busy || users.length < 2) return
        userAt = (userAt + step + users.length) % users.length
        pass.text = ""; note = ""; pass.forceActiveFocus()
    }
    function failed() { busy = false; note = "Şifre yanlış, tekrar dene"; pass.text = ""; shake.restart(); pass.forceActiveFocus() }
    function succeeded() { done = true; note = ""; dawn.start() }
    Connections {
        target: sddm
        function onLoginFailed() { root.failed() }
        function onLoginSucceeded() { root.succeeded() }
        function onInformationMessage(message) { root.note = message }
    }
    NumberAnimation { id: dawn; target: root; property: "light"; to: 1; duration: 1100; easing.type: Easing.OutCubic }

    // ---- living picture -------------------------------------------------------
    Image { id: picture; anchors.fill: parent; source: config.background || "wallpaper.jpg"; fillMode: Image.PreserveAspectCrop; asynchronous: false; visible: !living.ok }
    ShaderEffectSource { id: tex; sourceItem: picture; hideSource: living.ok; live: false; textureSize: Qt.size(root.width, root.height) }
    ShaderEffect {
        id: living
        readonly property bool ok: status !== ShaderEffect.Error
        anchors.fill: parent
        visible: ok
        property var source: tex
        property real time: 0
        property real light: root.light
        property real fx: 0
        property real aspect: width / Math.max(1, height)
        fragmentShader: "living.frag.qsb"
    }
    Timer { interval: 33; running: true; repeat: true; onTriggered: { living.time += 0.033; ring.phase += 0.010; root.kick *= 0.84 } }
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
            opacity: Math.sin(Math.PI * t) * 0.75
            NumberAnimation on t { from: 0; to: 1; duration: 9000 + 7000 * ember.seed; loops: Animation.Infinite }
        }
    }

    // ---- card -------------------------------------------------------------------
    Rectangle {
        id: card
        readonly property real k: Math.max(0.75, Math.min(1.35, root.height / 1080))
        width: 430; height: 614
        scale: k
        x: root.width * 0.075 + (width * k - width) / 2 + slide
        anchors.verticalCenter: parent.verticalCenter
        radius: 30
        color: "#f7161616"
        border { width: 1; color: Qt.rgba(1, 1, 1, 0.12) }
        opacity: root.done ? 0 : shown
        property real shown: 0
        property real slide: -40
        Behavior on opacity { enabled: root.done; NumberAnimation { duration: 700 } }
        ParallelAnimation {
            running: true
            NumberAnimation { target: card; property: "shown"; to: 1; duration: 600; easing.type: Easing.OutCubic }
            NumberAnimation { target: card; property: "slide"; to: 0; duration: 700; easing.type: Easing.OutCubic }
        }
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
                        color: root.note !== "" && !keyboard.capsLock && !root.busy ? "#f06c66" : bar.jump > 0.3 ? "#f0c4cc" : root.rose
                        opacity: 0.35 + 0.45 * bar.wave + 0.4 * bar.jump
                    }
                }
            }
            Item {
                anchors.centerIn: parent
                width: 208; height: 208
                AnimatedImage { id: gif; anchors.fill: parent; source: "lockscreen.gif"; smooth: true; visible: false; playing: true }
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
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: root.user?.name ?? ""; textFormat: Text.PlainText; width: Math.min(implicitWidth, 290); elide: Text.ElideRight; color: "#ffffff"; font { family: "Inter"; pixelSize: 25; weight: Font.DemiBold } }
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: root.users.length > 1 ? "Kullanıcı " + (root.userAt + 1) + " / " + root.users.length : "Bin millik yolu adım adım yürü. — Musashi"; color: "#a9a4a6"; font { family: "Inter"; pixelSize: 14 } }
            }
            component Arrow: Text {
                property int step
                visible: root.users.length > 1
                anchors.verticalCenter: parent.verticalCenter
                color: a.containsMouse ? "#ffffff" : root.rose
                font { family: "Symbols Nerd Font"; pixelSize: 22 }
                MouseArea { id: a; anchors { fill: parent; margins: -14 } hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.pickUser(parent.step) }
            }
            Arrow { step: -1; text: "\uf053"; x: 34 }
            Arrow { step: 1; text: "\uf054"; x: parent.width - width - 34 }
        }

        // password: every letter becomes a small bar, like the ring
        Rectangle {
            id: field
            property bool open: false
            anchors { left: parent.left; right: parent.right; top: who.bottom; margins: 34; topMargin: 16 }
            height: 56; radius: 28
            color: "#262425"
            border { width: pass.activeFocus ? 2 : 1; color: root.note !== "" && !keyboard.capsLock ? "#d32a41" : pass.activeFocus ? "#d32a41" : Qt.rgba(1, 1, 1, 0.12) }
            Behavior on border.color { ColorAnimation { duration: 180 } }
            TextInput {
                id: pass
                anchors { left: parent.left; right: eye.left; verticalCenter: parent.verticalCenter; leftMargin: 24; rightMargin: 8 }
                focus: true
                clip: true
                enabled: !root.busy
                echoMode: field.open ? TextInput.Normal : TextInput.Password
                inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText | Qt.ImhNoAutoUppercase
                color: field.open ? "#ffffff" : "transparent"
                selectionColor: field.open ? root.deep : "transparent"
                selectedTextColor: field.open ? "#ffffff" : "transparent"
                cursorDelegate: Rectangle { visible: field.open && pass.cursorVisible; width: 2; color: root.rose }
                font { family: "Inter"; pixelSize: 17 }
                onTextEdited: { root.kick = 1; root.note = "" }
                onAccepted: root.submit()
                Keys.onUpPressed: root.pickUser(-1)
                Keys.onDownPressed: root.pickUser(1)
                Keys.onEscapePressed: text = ""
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
            text: root.note !== "" ? root.note : keyboard.capsLock ? "Büyük harf (Caps Lock) açık" : ""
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
                Pill { glyph: "\uf108"; label: (root.sessions[root.sessionAt]?.name ?? "").replace(" (Wayland)", ""); onClicked: { root.sessionAt = (root.sessionAt + 1) % Math.max(1, root.sessions.length); pass.forceActiveFocus() } }
                Pill { visible: keyboard.layouts.length > 1; label: (keyboard.layouts[keyboard.currentLayout]?.shortName ?? "").toUpperCase(); onClicked: { keyboard.currentLayout = (keyboard.currentLayout + 1) % keyboard.layouts.length; pass.forceActiveFocus() } }
            }
            Row {
                anchors.right: parent.right
                spacing: 8
                Pill { visible: sddm.canSuspend; glyph: "\uf186"; onClicked: sddm.suspend() }
                Pill { visible: sddm.canReboot; glyph: "\uf01e"; onClicked: sddm.reboot() }
                Pill { visible: sddm.canPowerOff; glyph: "\uf011"; onClicked: sddm.powerOff() }
            }
        }
    }

    // ---- clock --------------------------------------------------------------------
    property var now: new Date()
    Timer { interval: 1000; running: true; repeat: true; onTriggered: root.now = new Date() }
    Column {
        anchors { right: parent.right; top: parent.top; margins: 56 * card.k }
        opacity: card.shown * (1 - root.light)
        Text { anchors.right: parent.right; text: Qt.formatTime(root.now, "HH:mm"); color: "#ffffff"; font { family: "Inter"; pixelSize: 84 * card.k; weight: Font.DemiBold } }
        Text { anchors.right: parent.right; text: root.now.toLocaleDateString(Qt.locale("tr_TR"), "d MMMM dddd"); color: "#e6dcdf"; font { family: "Inter"; pixelSize: 21 * card.k } }
    }

    // several screens: the one under the pointer takes the keys
    HoverHandler { onHoveredChanged: if (hovered && root.Window.window) { root.Window.window.requestActivate(); pass.forceActiveFocus() } }
    Component.onCompleted: pass.forceActiveFocus()
}
