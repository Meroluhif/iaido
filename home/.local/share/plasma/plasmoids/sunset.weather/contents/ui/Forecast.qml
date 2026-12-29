import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import org.kde.plasma.plasmoid

// Twin of the media player: a round scene inside a ring of bars, one per half hour.
// Moves only while the popup is open.
Item {
    id: view
    required property var sky
    readonly property bool live: sky.expanded
    property real phase: 0
    property bool searching: false
    property var places: []

    Layout.minimumWidth: 420
    Layout.preferredWidth: 420
    Layout.maximumWidth: 420
    Layout.minimumHeight: 520
    Layout.preferredHeight: 520
    Layout.maximumHeight: 520

    Timer { interval: 33; repeat: true; running: view.live; onTriggered: view.phase += 0.033 }

    component Label: Text { color: "#ffffff"; font.family: "Inter"; font.pixelSize: 13; elide: Text.ElideRight; textFormat: Text.PlainText }
    component Glyph: Text { color: "#ffffff"; font.family: "Symbols Nerd Font"; font.pixelSize: 18 }
    component Cloud: Item {
        property color tone: "#f4f4f4"
        width: 92; height: 46
        Rectangle { x: 0; y: 18; width: 92; height: 28; radius: 14; color: parent.tone }
        Rectangle { x: 16; y: 4; width: 38; height: 38; radius: 19; color: parent.tone }
        Rectangle { x: 42; y: 10; width: 30; height: 30; radius: 15; color: parent.tone }
    }

    Rectangle {
        anchors.fill: parent
        radius: 16
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.alpha(view.sky.accent, 0.28) }
            GradientStop { position: 0.7; color: "transparent" }
        }
    }

    ColumnLayout {
        id: body
        anchors.fill: parent
        anchors.margins: 18
        spacing: 8
        transform: Translate { id: shift }
        ParallelAnimation {
            id: intro
            NumberAnimation { target: shift; property: "y"; from: -60; to: 0; duration: 500; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.38, 1.21, 0.22, 1, 1, 1] }
            NumberAnimation { target: body; property: "opacity"; from: 0; to: 1; duration: 200 }
            NumberAnimation { target: disc; property: "scale"; from: 0.6; to: 1; duration: 650; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.39, 1.29, 0.35, 0.98, 1, 1] }
        }
        Connections { target: view.sky; function onExpandedChanged() { if (view.sky.expanded) intro.restart(); else view.searching = false } }

        Item {
            id: stage
            Layout.fillWidth: true
            Layout.preferredHeight: 270
            Repeater {
                model: 48
                Item {
                    required property int index
                    readonly property var h: view.sky.hours[Math.floor(index / 2)]
                    readonly property real level: h ? (h.temp - view.sky.low) / Math.max(1, view.sky.high - view.sky.low) : 0
                    x: stage.width / 2; y: stage.height / 2
                    rotation: (index + 0.5) * 7.5
                    Rectangle {
                        x: -2; width: 4; radius: 2
                        height: 7 + 22 * parent.level + 5 * (1 + Math.sin(view.phase * 2.2 - parent.index * 0.5)) / 2
                        y: -98 - height
                        color: parent.h ? view.sky.tint(parent.h.temp) : "#a6a6a6"
                        opacity: parent.index < 2 ? 1 : 0.8
                    }
                }
            }
            Item {
                id: disc
                anchors.centerIn: parent
                width: 184; height: 184
                layer.enabled: true
                layer.effect: MultiEffect { maskEnabled: true; maskSource: round; maskThresholdMin: 0.5; maskSpreadAtMin: 1 }
                readonly property string kind: view.sky.look.kind
                Rectangle {
                    anchors.fill: parent
                    readonly property bool gray: ["cloudy", "rain", "snow", "storm"].includes(disc.kind)
                    gradient: Gradient {
                        GradientStop { position: 0; color: !view.sky.day ? "#1b2340" : disc.kind === "storm" ? "#4a5260" : disc.children[0].gray ? "#75879a" : "#4f9fe0" }
                        GradientStop { position: 1; color: !view.sky.day ? "#3d4a72" : disc.kind === "storm" ? "#747d8a" : disc.children[0].gray ? "#aab6c2" : "#a9d8f7" }
                    }
                }
                Repeater { // stars
                    model: !view.sky.day && ["clear", "partly"].includes(disc.kind) ? 16 : 0
                    Rectangle { required property int index; x: 14 + (index * 67) % 156; y: 12 + (index * 41) % 120; width: 2 + index % 2; height: width; radius: width / 2; color: "white"; opacity: 0.35 + 0.6 * Math.abs(Math.sin(view.phase * 0.9 + index)) }
                }
                Item { // sun or moon
                    visible: ["clear", "partly"].includes(disc.kind)
                    x: disc.kind === "clear" ? 92 : 122; y: disc.kind === "clear" ? 74 : 56
                    Repeater {
                        model: view.sky.day ? 12 : 0
                        Item { required property int index; rotation: index * 30 + view.phase * 9; Rectangle { x: -2; y: -44 - 4 * Math.sin(view.phase * 1.6 + parent.index); width: 4; height: 11; radius: 2; color: "#ffe49a" } }
                    }
                    Rectangle { x: -26; y: -26; width: 52; height: 52; radius: 26; color: view.sky.day ? "#ffd766" : "#eef0f6" }
                    Rectangle { visible: !view.sky.day; x: -10; y: -32; width: 46; height: 46; radius: 23; color: "#232c4c" }
                }
                Repeater { // rain or snow, falling behind the clouds
                    model: disc.kind === "rain" || disc.kind === "storm" ? 26 : disc.kind === "snow" ? 24 : 0
                    Rectangle {
                        required property int index
                        readonly property bool snow: disc.kind === "snow"
                        readonly property real fall: ((view.phase * (snow ? 0.22 : 1.15) + index * 0.381) % 1)
                        x: (index * 47) % 184 + (snow ? 7 * Math.sin(view.phase + index) : -14 * fall)
                        y: 60 + 130 * fall
                        width: snow ? 5 : 2; height: snow ? 5 : 13; radius: width / 2
                        rotation: snow ? 0 : 7
                        color: snow ? "white" : "#cfe6fb"
                        opacity: 0.9 * (1 - fall * 0.4)
                    }
                }
                Cloud { visible: disc.kind !== "clear"; tone: view.sky.day ? "#dfe5ea" : "#8b94ab"; scale: 0.8; x: 78 + 10 * Math.sin(view.phase * 0.35); y: disc.kind === "partly" ? 92 : 34 }
                Cloud { visible: disc.kind !== "clear"; tone: view.sky.day ? "#ffffff" : "#aab2c6"; x: 26 - 12 * Math.sin(view.phase * 0.28); y: disc.kind === "partly" ? 76 : 44 }
                Rectangle { anchors.fill: parent; visible: disc.kind === "storm"; color: "white"; opacity: view.phase % 4.3 < 0.09 || (view.phase % 4.3 > 0.18 && view.phase % 4.3 < 0.24) ? 0.65 : 0 }
                Label {
                    anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 14 }
                    text: view.sky.ready ? Math.round(view.sky.now.temperature_2m) + "°" : "–"
                    font.pixelSize: 40; font.weight: Font.Bold
                    style: Text.Outline; styleColor: Qt.rgba(0, 0, 0, 0.35)
                }
            }
            Rectangle { id: round; anchors.centerIn: parent; width: 184; height: 184; radius: 92; visible: false; layer.enabled: true }
            Rectangle { anchors.centerIn: parent; width: 186; height: 186; radius: 93; color: "transparent"; border { width: 5; color: "#262626" } scale: disc.scale }
        }

        // city: click to change
        Rectangle {
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: view.searching ? 300 : cityName.implicitWidth + 52
            implicitHeight: 34
            radius: 17
            color: cityArea.containsMouse || view.searching ? Qt.rgba(1, 1, 1, 0.2) : "transparent"
            Behavior on implicitWidth { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
            Row {
                anchors.centerIn: parent
                spacing: 8
                visible: !view.searching
                Glyph { anchors.verticalCenter: parent.verticalCenter; text: "\uf041"; font.pixelSize: 15 }
                Label { id: cityName; anchors.verticalCenter: parent.verticalCenter; text: Plasmoid.configuration.city; font.pixelSize: 19; font.weight: Font.Bold }
            }
            MouseArea { id: cityArea; anchors.fill: parent; hoverEnabled: true; enabled: !view.searching; cursorShape: Qt.PointingHandCursor; onClicked: { view.searching = true; view.places = []; query.text = ""; query.forceActiveFocus() } }
            TextInput {
                id: query
                anchors { fill: parent; leftMargin: 18; rightMargin: 18 }
                visible: view.searching
                verticalAlignment: TextInput.AlignVCenter
                clip: true
                color: "#ffffff"
                font { family: "Inter"; pixelSize: 14 }
                Keys.onEscapePressed: view.searching = false
                onTextEdited: ask.restart()
                onAccepted: if (view.places.length) { view.sky.choose(view.places[0]); view.searching = false }
                Label { anchors.verticalCenter: parent.verticalCenter; visible: query.text === ""; text: "Şehir veya ilçe yaz"; color: "#cfcfcf" }
            }
            Timer {
                id: ask
                interval: 400
                onTriggered: {
                    const q = query.text.trim()
                    if (q.length < 2) { view.places = []; return }
                    view.sky.get("https://geocoding-api.open-meteo.com/v1/search?count=5&language=tr&name=" + encodeURIComponent(q),
                                 (d) => { if (q === query.text.trim()) view.places = d?.results ?? [] })
                }
            }
        }
        Label {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            visible: !view.searching
            color: "#e6e6e6"
            text: !view.sky.ready ? (view.sky.failed ? "Bağlantı yok, birazdan yeniden denenecek" : "Alınıyor")
                : view.sky.look.name + "  •  Hissedilen " + Math.round(view.sky.now.apparent_temperature) + "°  •  Nem %" + view.sky.now.relative_humidity_2m + "  •  Rüzgâr " + Math.round(view.sky.now.wind_speed_10m) + " km/sa"
        }

        Column { // search results
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: view.searching
            Repeater {
                model: view.places
                Rectangle {
                    required property var modelData
                    width: parent.width; height: 36; radius: 12
                    color: hit.containsMouse ? Qt.rgba(1, 1, 1, 0.16) : "transparent"
                    Label { anchors { left: parent.left; right: parent.right; margins: 14; verticalCenter: parent.verticalCenter } text: [modelData.name, modelData.admin1, modelData.country].filter((v, i, a) => v && a.indexOf(v) === i).join(", ") }
                    MouseArea { id: hit; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { view.sky.choose(modelData); view.searching = false } }
                }
            }
        }

        Rectangle { // every third hour
            Layout.fillWidth: true
            visible: !view.searching
            implicitHeight: 74
            radius: 16
            color: Qt.rgba(1, 1, 1, 0.08)
            Row {
                anchors { fill: parent; margins: 8 }
                Repeater {
                    model: view.sky.hours.filter((h, i) => i % 3 === 0)
                    Column {
                        required property var modelData
                        required property int index
                        width: parent.width / 8
                        spacing: 3
                        Label { anchors.horizontalCenter: parent.horizontalCenter; text: index === 0 ? "Şimdi" : modelData.hour; font.pixelSize: 11; color: "#e6e6e6" }
                        Glyph { anchors.horizontalCenter: parent.horizontalCenter; text: view.sky.describe(modelData.code, modelData.day).glyph; color: view.sky.tint(modelData.temp) }
                        Label { anchors.horizontalCenter: parent.horizontalCenter; text: Math.round(modelData.temp) + "°"; font.weight: Font.DemiBold; font.pixelSize: 12 }
                    }
                }
            }
        }
        Row { // next five days
            Layout.fillWidth: true
            visible: !view.searching
            Repeater {
                model: view.sky.days.slice(1)
                Column {
                    required property var modelData
                    width: parent.width / 5
                    spacing: 3
                    Label { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.locale("tr_TR").toString(modelData.date, "ddd"); font.pixelSize: 11; color: "#e6e6e6" }
                    Glyph { anchors.horizontalCenter: parent.horizontalCenter; text: view.sky.describe(modelData.code, true).glyph }
                    Label { anchors.horizontalCenter: parent.horizontalCenter; text: Math.round(modelData.max) + "°  " + Math.round(modelData.min) + "°"; font.pixelSize: 12; font.weight: Font.DemiBold }
                }
            }
        }
        Item { Layout.fillHeight: true; visible: !view.searching }
    }
}
