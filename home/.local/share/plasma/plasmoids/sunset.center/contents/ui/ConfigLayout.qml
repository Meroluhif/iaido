import QtQuick
import QtQuick.Layouts
import org.kde.kcmutils as KCM
import "../../../sunset.clock/contents/ui/peek"

KCM.SimpleKCM {
    id: page
    property string cfg_pills
    property string cfg_pillsDefault
    property string cfg_sections
    property string cfg_sectionsDefault
    property string cfg_tiles
    property string cfg_tilesDefault
    ColumnLayout {
        spacing: 22
        OrderList {
            Layout.fillWidth: true
            title: "Panelde görünenler"
            hint: "Soldaki tutamaçtan sürükle, anahtarla göster ya da gizle. Üstteki, panelde en solda durur."
            names: ({ game: ["\uf11b", "Oyun modu (yalnızca açıkken)"], brightness: ["\uf185", "Parlaklık"], volume: ["\uf028", "Ses"], mic: ["\uf130", "Mikrofon"], bell: ["\uf0f3", "Bildirim zili"] })
            value: page.cfg_pills
            onEdited: (t) => page.cfg_pills = t
        }
        OrderList {
            Layout.fillWidth: true
            title: "Açılan penceredeki bölümler"
            names: ({ game: ["\uf11b", "Oyun modu"], sound: ["\uf028", "Ses ve çıkış seçimi"], mic: ["\uf130", "Mikrofon"], brightness: ["\uf185", "Parlaklık"], tiles: ["\uf00a", "Düğmeler"], notices: ["\uf0f3", "Bildirimler"] })
            value: page.cfg_sections
            onEdited: (t) => page.cfg_sections = t
        }
        OrderList {
            Layout.fillWidth: true
            title: "Düğmeler"
            names: ({ dnd: ["\uf1f6", "Rahatsız etme"], bluetooth: ["\uf294", "Bluetooth"], night: ["\uf186", "Gece ışığı"], awake: ["\uf0f4", "Uyanık tut"], shot: ["\uf030", "Ekran al"], settings: ["\uf013", "Ayarlar"], lock: ["\uf023", "Kilitle"], power: ["\uf011", "Kapat"] })
            value: page.cfg_tiles
            onEdited: (t) => page.cfg_tiles = t
        }
    }
}
