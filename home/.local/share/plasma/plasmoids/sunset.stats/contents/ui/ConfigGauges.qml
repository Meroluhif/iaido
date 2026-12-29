import org.kde.kcmutils as KCM
import "../../../sunset.clock/contents/ui/peek"

KCM.SimpleKCM {
    id: page
    property string cfg_shown
    property string cfg_shownDefault
    OrderList {
        title: "Paneldeki göstergeler"
        hint: "Sürükleyerek sırala, istemediğini kapat."
        names: ({ temp: ["\uf2c9", "Sıcaklık"], cpu: ["\uf2db", "CPU"], gpu: ["\uf1b2", "GPU"], ram: ["\uf0c9", "RAM"] })
        value: page.cfg_shown
        onEdited: (t) => page.cfg_shown = t
    }
}
