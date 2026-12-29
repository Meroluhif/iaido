import QtQuick
import QtQuick.Controls as QQC
import QtQuick.Layouts
import org.kde.kcmutils as KCM
import org.kde.kirigami as Kirigami
import org.kde.kquickcontrols as KQC
import org.kde.plasma.plasma5support as P5

// The same page in the settings of every Sunset widget.
KCM.SimpleKCM {
    id: page
    property string cfg_accent
    property string cfg_accentDefault
    property bool cfg_ownColor
    property bool cfg_ownColorDefault
    property string ownLabel
    readonly property color now: cfg_accent !== "" ? cfg_accent : Theme.original
    readonly property bool own: cfg_accent !== ""
    readonly property var presets: [
        { c: "", n: "Gül (ilk renk)" }, { c: "#d9727a", n: "Kırmızı" }, { c: "#dd9a6c", n: "Turuncu" }, { c: "#d9b96a", n: "Sarı" }, { c: "#86bf8e", n: "Yeşil" },
        { c: "#6fbfc4", n: "Camgöbeği" }, { c: "#7fa8d9", n: "Mavi" }, { c: "#a99bd6", n: "Mor" }, { c: "#d98bc0", n: "Pembe" }, { c: "#b8b8b8", n: "Gri" }
    ]
    P5.DataSource { id: runner; engine: "executable"; onNewData: (s, d) => { disconnectSource(s); done.visible = d["exit code"] === 0 } }

    ColumnLayout {
        spacing: Kirigami.Units.largeSpacing * 1.5
        QQC.Label { Layout.fillWidth: true; wrapMode: Text.Wrap; text: "Buradan seçtiğin renk bütün Sunset widget'larında birden değişir." }
        Flow {
            Layout.fillWidth: true
            spacing: 10
            Repeater {
                model: page.presets
                Rectangle {
                    id: dot
                    required property var modelData
                    readonly property bool on: page.cfg_accent.toLowerCase() === modelData.c
                    width: 40; height: 40; radius: 20
                    color: modelData.c || Theme.original
                    border { width: on ? 3 : 0; color: Kirigami.Theme.textColor }
                    scale: area.containsMouse ? 1.1 : 1
                    Behavior on scale { NumberAnimation { duration: 120 } }
                    QQC.ToolTip.visible: area.containsMouse
                    QQC.ToolTip.text: modelData.n
                    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: page.cfg_accent = dot.modelData.c }
                }
            }
        }
        RowLayout {
            spacing: 10
            QQC.Label { text: "Kendi rengin:" }
            KQC.ColorButton { color: page.now; dialogTitle: "Sunset rengi"; showAlphaChannel: false; onAccepted: (c) => { page.cfg_accent = String(c).slice(0, 7) } }
            QQC.TextField {
                Layout.preferredWidth: 110
                text: String(page.now).slice(0, 7)
                validator: RegularExpressionValidator { regularExpression: /#[0-9a-fA-F]{6}/ }
                onEditingFinished: if (text.toLowerCase() !== String(page.now).slice(0, 7)) page.cfg_accent = text.toLowerCase()
            }
        }
        Rectangle {          // how it will look, before "Uygula"
            Layout.fillWidth: true
            implicitHeight: 64
            radius: 18
            color: "#1a1a1a"
            Row {
                anchors.centerIn: parent
                spacing: 12
                Pill { anchors.verticalCenter: parent.verticalCenter; glyph: "\uf108"; label: "70%"; tint: page.own ? Theme.softOf(page.now) : "#d3a0aa"; back: page.own ? Theme.chipOf(page.now) : Qt.alpha("#d3a0aa", 0.14); backOver: back }
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 150; height: 8; radius: 4; color: "#444444"
                    Rectangle { width: 100; height: 8; radius: 4; color: page.own ? Theme.accentOf(page.now) : Theme.original }
                    Rectangle { x: 92; y: -5; width: 18; height: 18; radius: 9; color: "#ffffff" }
                }
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 92; height: 32; radius: 16; color: page.own ? Theme.fillOf(page.now) : "#7a4853"
                    Text { anchors.centerIn: parent; text: "Seçili"; color: "#ffffff"; font { family: "Inter"; pixelSize: 12; weight: Font.DemiBold } }
                }
            }
        }
        QQC.CheckBox { visible: page.ownLabel !== ""; text: page.ownLabel; checked: page.cfg_ownColor; onToggled: page.cfg_ownColor = checked }
        Kirigami.Separator { Layout.fillWidth: true }
        QQC.Label { Layout.fillWidth: true; wrapMode: Text.Wrap; text: "İstersen KDE uygulamalarının seçim ve düğme rengi de aynı olsun:" }
        RowLayout {
            QQC.Button {
                text: "KDE'ye de uygula"
                icon.name: "preferences-desktop-color"
                onClicked: { done.visible = false; runner.connectSource("plasma-apply-colorscheme --accent-color '" + String(page.own ? Theme.shade(page.now, 0.9, Theme.clamp(page.now.hslLightness, 0.36, 0.55)) : "#a35d6c").slice(0, 7) + "'") }
            }
            QQC.Label { id: done; visible: false; text: "Uygulandı" }
        }
    }
}
