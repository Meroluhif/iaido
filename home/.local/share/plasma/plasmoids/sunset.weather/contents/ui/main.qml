import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import "../../../sunset.clock/contents/ui/peek"

// Weather from open-meteo.com for the chosen city. Only the city's coordinates are sent.
PlasmoidItem {
    id: root
    Paint { applet: Plasmoid }
    preferredRepresentation: compactRepresentation
    toolTipMainText: Plasmoid.configuration.city
    toolTipSubText: ready ? Math.round(now.temperature_2m) + "°  " + look.name : "Hava durumu alınıyor"

    property var now: null
    property var hours: []   // the next 24: {hour, temp, code, rain, day}
    property var days: []
    property bool failed: false
    readonly property bool ready: now !== null
    readonly property bool day: now?.is_day !== 0
    readonly property var look: describe(now?.weather_code ?? 3, day)
    readonly property color accent: tint(now?.temperature_2m ?? 10)
    readonly property real low: hours.length ? Math.min(...hours.map(h => h.temp)) : 0
    readonly property real high: hours.length ? Math.max(...hours.map(h => h.temp)) : 1

    function describe(c, day) {
        if (c === 0) return { name: "Açık", glyph: day ? "\ue30d" : "\ue32b", kind: "clear" }
        if (c <= 2) return { name: c === 1 ? "Az bulutlu" : "Parçalı bulutlu", glyph: day ? "\ue302" : "\ue37e", kind: "partly" }
        if (c === 3) return { name: "Kapalı", glyph: "\ue312", kind: "cloudy" }
        if (c <= 48) return { name: "Sisli", glyph: "\ue313", kind: "cloudy" }
        if (c <= 57) return { name: "Çisenti", glyph: "\ue319", kind: "rain" }
        if (c <= 67) return { name: c >= 66 ? "Dondurucu yağmur" : "Yağmurlu", glyph: "\ue318", kind: "rain" }
        if (c <= 77) return { name: "Karlı", glyph: "\ue31a", kind: "snow" }
        if (c <= 82) return { name: "Sağanak", glyph: "\ue318", kind: "rain" }
        if (c <= 86) return { name: "Kar sağanağı", glyph: "\ue31a", kind: "snow" }
        return { name: "Fırtına", glyph: "\ue31d", kind: "storm" }
    }
    // cold blue to warm orange, soft enough for the gray
    function tint(t) {
        if (!Plasmoid.configuration.ownColor) return Theme.soft
        const k = Math.max(0, Math.min(1, (t + 5) / 40))
        return Qt.hsva(k < 0.5 ? 0.56 - 0.06 * k * 2 : 0.13 - 0.09 * (k - 0.5) * 2, 0.42, 1, 1)
    }
    function get(url, done) {
        const x = new XMLHttpRequest()
        x.onreadystatechange = () => {
            if (x.readyState !== XMLHttpRequest.DONE) return
            let data = null
            try { if (x.status === 200) data = JSON.parse(x.responseText) } catch (e) {}
            done(data)
        }
        x.open("GET", url)
        x.send()
    }
    function refresh() {
        const lat = Plasmoid.configuration.lat, lon = Plasmoid.configuration.lon
        get("https://api.open-meteo.com/v1/forecast?latitude=" + lat + "&longitude=" + lon
            + "&current=temperature_2m,apparent_temperature,relative_humidity_2m,is_day,weather_code,wind_speed_10m"
            + "&hourly=temperature_2m,weather_code,precipitation_probability,is_day"
            + "&daily=weather_code,temperature_2m_max,temperature_2m_min&timezone=auto&forecast_days=6", (d) => {
            if (lat !== Plasmoid.configuration.lat || lon !== Plasmoid.configuration.lon) return
            failed = !d?.current
            timer.interval = failed ? 120000 : 1800000
            timer.restart()
            if (failed) return
            const from = Math.max(0, d.hourly.time.findIndex(t => t.slice(0, 13) === d.current.time.slice(0, 13)))
            hours = d.hourly.time.slice(from, from + 24).map((t, i) => ({
                hour: t.slice(11, 13), temp: d.hourly.temperature_2m[from + i], code: d.hourly.weather_code[from + i],
                rain: d.hourly.precipitation_probability[from + i] ?? 0, day: d.hourly.is_day[from + i] === 1 }))
            days = d.daily.time.map((t, i) => ({
                date: new Date(t + "T12:00:00"), code: d.daily.weather_code[i],
                max: d.daily.temperature_2m_max[i], min: d.daily.temperature_2m_min[i] }))
            now = d.current
        })
    }
    function choose(place) {
        Plasmoid.configuration.city = place.name
        Plasmoid.configuration.lat = place.latitude
        Plasmoid.configuration.lon = place.longitude
        refresh()
    }
    Timer { id: timer; interval: 1800000; repeat: true; onTriggered: root.refresh() }
    Component.onCompleted: refresh()
    property double stamp: 0
    onNowChanged: stamp = Date.now()
    onExpandedChanged: if (root.expanded && Date.now() - stamp > 900000) refresh()

    compactRepresentation: MouseArea {
        id: chip
        Layout.minimumWidth: row.width + 14
        Layout.preferredWidth: row.width + 14
        Layout.maximumWidth: row.width + 14
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.expanded = !root.expanded
        Row {
            id: row
            anchors.centerIn: parent
            spacing: 9
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: root.look.glyph
                color: root.accent
                font { family: "Symbols Nerd Font"; pixelSize: 20 }
                scale: chip.containsMouse ? 1.18 : 1
                Behavior on scale { NumberAnimation { duration: 350; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.42, 1.67, 0.21, 0.9, 1, 1] } }
            }
            Column {
                anchors.verticalCenter: parent.verticalCenter
                Text { text: root.ready ? Math.round(root.now.temperature_2m) + "°" : "–"; color: "#ffffff"; font { family: "Inter"; pixelSize: 12; weight: Font.Bold } }
                Text { text: root.ready ? root.look.name : root.failed ? "Bağlantı yok" : "Alınıyor"; color: "#e6e6e6"; font { family: "Inter"; pixelSize: 10 } }
            }
            Row { // the next 12 hours
                visible: root.hours.length > 0
                anchors.verticalCenter: parent.verticalCenter
                height: 22; spacing: 2
                Repeater {
                    model: Math.min(12, root.hours.length)
                    Rectangle {
                        required property int index
                        readonly property real t: root.hours[index]?.temp ?? 0
                        anchors.bottom: parent.bottom
                        width: 3; radius: 1.5
                        height: 5 + 16 * (t - root.low) / Math.max(1, root.high - root.low)
                        color: root.tint(t)
                    }
                }
            }
        }
    }
    fullRepresentation: Forecast { sky: root }
}
