pragma Singleton
import QtQuick
// The one colour of all Sunset widgets. Every widget stores the same choice ("" = the
// original rose) and Paint keeps those copies equal; all tones are derived from it here.
QtObject {
    id: theme
    property string chosen: ""
    readonly property color original: "#c98d99"
    readonly property color base: chosen !== "" ? chosen : original
    readonly property bool own: chosen !== ""
    // the original look keeps its exact tones; a chosen colour is used as close to itself as stays readable
    readonly property color accent: own ? accentOf(base) : original
    readonly property color soft: own ? softOf(base) : "#d3a0aa"
    readonly property color faint: own ? shade(base, 0.8, 0.91) : "#f3dde1"
    readonly property color edge: own ? accentOf(base) : "#b98490"
    readonly property color strong: own ? strongOf(base) : "#a35d6c"
    readonly property color fill: own ? fillOf(base) : "#7a4853"
    readonly property color off: own ? shade(base, 0.26, 0.59) : "#a08d91"
    readonly property color chip: own ? chipOf(base) : Qt.alpha(soft, 0.14)          // background of the small pills
    readonly property color chipOver: own ? strongOf(base) : Qt.alpha(soft, 0.28)

    function clamp(v, a, b) { return Math.max(a, Math.min(b, v)) }
    function shade(c, sat, light) { return Qt.hsla(Math.max(0, c.hslHue), Math.min(1, c.hslSaturation * sat), light, 1) }
    // lines, icons, small text on near black; a dark colour is lifted, and calmed so that it does not glare
    function accentOf(c) { return shade(c, c.hslLightness < 0.5 ? 0.78 : 1, clamp(c.hslLightness, 0.5, 0.86)) }
    function softOf(c) { return shade(c, c.hslLightness < 0.5 ? 0.78 : 1, clamp(c.hslLightness + 0.04, 0.6, 0.88)) }
    // filled areas under white text: a dark colour stays exactly as chosen
    function fillOf(c) { return c.hslLightness > 0.42 ? shade(c, 0.8, 0.38) : shade(c, 1, Math.max(0.15, c.hslLightness)) }
    function strongOf(c) { return c.hslLightness > 0.42 ? shade(c, 0.8, 0.5) : shade(c, 1, Math.max(0.15, c.hslLightness) + 0.1) }
    function chipOf(c) { return Qt.alpha(fillOf(c), 0.7) }
    // "a,-b,c" -> what comes in which order; "-" is hidden. Unknown names are dropped, new ones added.
    function order(text, all) {
        const out = []
        for (const part of String(text ?? "").split(",")) {
            const id = part.replace("-", "").trim()
            if (all.includes(id) && !out.some(o => o.id === id)) out.push({ id: id, on: !part.trim().startsWith("-") })
        }
        for (const id of all) if (!out.some(o => o.id === id)) out.push({ id: id, on: true })
        return out
    }
}
