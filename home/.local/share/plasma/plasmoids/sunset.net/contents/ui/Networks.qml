import QtQuick
import QtQuick.Layouts
import org.kde.plasma.networkmanagement as PlasmaNM
import "../../../sunset.clock/contents/ui/peek"

Item {
    id: panel
    required property var center
    readonly property color rose: Theme.accent
    property string asking: ""          // network whose password is being typed
    Layout.minimumWidth: 360; Layout.preferredWidth: 360; Layout.maximumWidth: 360
    Layout.minimumHeight: 420; Layout.preferredHeight: 420; Layout.maximumHeight: 420

    component Label: Text { color: "#ffffff"; font { family: "Inter"; pixelSize: 13 } elide: Text.ElideRight; textFormat: Text.PlainText }
    component Glyph: Text { color: "#ffffff"; font { family: "Symbols Nerd Font"; pixelSize: 16 } horizontalAlignment: Text.AlignHCenter }
    component Chip: Rectangle {
        id: chip
        property string label
        signal clicked()
        implicitWidth: t.implicitWidth + 24; implicitHeight: 28; radius: 14
        color: a.containsMouse ? Theme.strong : Theme.fill
        Label { id: t; anchors.centerIn: parent; text: chip.label; font { pixelSize: 12; weight: Font.DemiBold } }
        MouseArea { id: a; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: chip.clicked() }
    }

    PlasmaNM.NetworkModel { id: all }
    PlasmaNM.AppletProxyModel { id: shown; sourceModel: all }
    Timer { interval: 12000; repeat: true; running: panel.center.expanded && panel.center.links.wirelessEnabled; onTriggered: panel.center.net.requestScan() }
    Connections { target: panel.center; function onExpandedChanged() { panel.asking = "" } }

    ColumnLayout {
        anchors { fill: parent; margins: 6 }
        spacing: 10
        RowLayout {
            Label { Layout.fillWidth: true; text: "Ağ"; font { pixelSize: 17; weight: Font.Bold } }
            Label { text: "Wi-Fi"; color: "#e6e6e6" }
            Rectangle {
                readonly property bool on: panel.center.links.wirelessEnabled
                implicitWidth: 42; implicitHeight: 24; radius: 12
                color: on ? Theme.strong : Qt.rgba(1, 1, 1, 0.22)
                Behavior on color { ColorAnimation { duration: 180 } }
                Rectangle { x: parent.on ? 21 : 3; y: 3; width: 18; height: 18; radius: 9; Behavior on x { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } } }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: panel.center.net.enableWireless(!parent.on) }
            }
            Glyph {
                Layout.leftMargin: 6
                text: "\uf013"; color: gear.containsMouse ? "#ffffff" : panel.rose
                MouseArea { id: gear; anchors { fill: parent; margins: -7 } hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { panel.center.expanded = false; panel.center.run("systemsettings kcm_networkmanagement") } }
            }
        }
        ListView {
            id: list
            Layout.fillWidth: true; Layout.fillHeight: true
            clip: true; spacing: 6
            boundsBehavior: Flickable.StopAtBounds
            model: shown
            Label { anchors.centerIn: parent; visible: list.count === 0; text: panel.center.links.wirelessEnabled ? "Ağ bulunamadı" : "Wi-Fi kapalı"; color: "#a9a4a6" }
            delegate: Rectangle {
                id: item
                required property var model
                readonly property bool wifi: model.Type === PlasmaNM.Enums.Wireless
                readonly property bool on: model.ConnectionState === PlasmaNM.Enums.Activated
                readonly property bool busy: model.ConnectionState === PlasmaNM.Enums.Activating
                readonly property bool saved: !!model.Uuid
                readonly property bool secret: wifi && !saved && [PlasmaNM.Enums.StaticWep, PlasmaNM.Enums.WpaPsk, PlasmaNM.Enums.Wpa2Psk, PlasmaNM.Enums.SAE].includes(model.SecurityType)
                readonly property bool open: !wifi || saved || model.SecurityType <= PlasmaNM.Enums.NoneSecurity || model.SecurityType === PlasmaNM.Enums.OWE
                readonly property bool typing: panel.asking !== "" && panel.asking === model.ItemUniqueName
                width: ListView.view.width
                height: typing ? 96 : 46
                radius: 16
                color: on ? Theme.fill : area.containsMouse ? Qt.rgba(1, 1, 1, 0.16) : Qt.rgba(1, 1, 1, 0.08)
                Behavior on height { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                Behavior on color { ColorAnimation { duration: 150 } }
                clip: true
                function go() {
                    const n = panel.center.net
                    if (on || busy) return
                    if (secret) { panel.asking = typing ? "" : model.ItemUniqueName; return }
                    if (saved) n.activateConnection(model.ConnectionPath, model.DevicePath, model.SpecificPath)
                    else if (open) n.addAndActivateConnection(model.DevicePath, model.SpecificPath)
                    else { panel.center.expanded = false; panel.center.run("systemsettings kcm_networkmanagement") }   // company or school login
                }
                MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: item.on ? Qt.ArrowCursor : Qt.PointingHandCursor; onClicked: item.go() }
                RowLayout {
                    anchors { left: parent.left; right: parent.right; leftMargin: 14; rightMargin: 10 }
                    height: 46
                    spacing: 11
                    Glyph { Layout.preferredWidth: 20; text: item.wifi ? "\uf1eb" : item.model.Type === PlasmaNM.Enums.Vpn ? "\uf023" : "\udb80\ude00"; color: item.on ? "#ffffff" : panel.rose; opacity: item.wifi ? 0.45 + 0.55 * Math.min(1, (item.model.Signal || 0) / 75) : 1 }
                    Label { Layout.fillWidth: true; text: item.model.ItemUniqueName ?? ""; font.weight: Font.DemiBold }
                    Label { visible: text !== ""; text: item.busy ? "bağlanıyor…" : item.on && !stop.visible ? "bağlı" : ""; font.pixelSize: 11; color: Theme.faint }
                    Glyph { visible: item.secret; text: "\uf023"; font.pixelSize: 12; color: "#a9a4a6" }
                    Chip { id: stop; visible: (item.on || item.busy) && (area.containsMouse || hoverStop.hovered); color: "#1a1a1a"; label: "Bağlantıyı kes"; onClicked: panel.center.net.deactivateConnection(item.model.ConnectionPath, item.model.DevicePath); HoverHandler { id: hoverStop } }
                }
                RowLayout {
                    visible: item.typing
                    y: 50; height: 36
                    anchors { left: parent.left; right: parent.right; leftMargin: 12; rightMargin: 10 }
                    spacing: 8
                    Rectangle {
                        Layout.fillWidth: true; implicitHeight: 32; radius: 16; color: "#1a1a1a"
                        border { width: 1; color: Theme.strong }
                        TextInput {
                            id: secretText
                            anchors { fill: parent; leftMargin: 14; rightMargin: 14 }
                            verticalAlignment: TextInput.AlignVCenter
                            echoMode: TextInput.Password; clip: true
                            color: "#ffffff"; selectionColor: Theme.fill
                            font { family: "Inter"; pixelSize: 13 }
                            onVisibleChanged: { text = ""; if (visible) forceActiveFocus() }
                            Keys.onEscapePressed: panel.asking = ""
                            onAccepted: join.clicked()
                        }
                        Label { anchors { left: parent.left; leftMargin: 14; verticalCenter: parent.verticalCenter } visible: secretText.text === ""; text: "Wi-Fi şifresi"; color: "#8a8486" }
                    }
                    Chip { id: join; label: "Bağlan"; opacity: secretText.text.length >= 5 ? 1 : 0.5; onClicked: if (secretText.text.length >= 5) { panel.center.net.addAndActivateConnection(item.model.DevicePath, item.model.SpecificPath, secretText.text); panel.asking = "" } }
                }
            }
        }
    }
}
