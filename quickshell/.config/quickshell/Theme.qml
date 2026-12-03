pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// The active kshell theme: the [theme] section of ~/.config/kshell/config.toml,
// which scripts/linux-theme.sh (and kshell, on the Mac) rewrites. The file is
// watched, so everything re-colours the moment a theme goes on.
Singleton {
    id: root

    // Eclipse until the file has been read.
    property string name: "Eclipse"
    property string effects: ""
    property color accent: "#E9C46A"
    property color highlight: "#C8D3F5"
    property color foreground: "#E6E9F5"
    property color dim: "#6A7193"
    property color mid: "#FF9E5E"
    property color background: "#AA070A18"

    // kshell's Arcane test: the theme, or one of its variants.
    readonly property bool isArcane: effects === "arcane" || name.toLowerCase() === "arcane"

    // kshell's [bar] font and icon font, in its sizes (points there, pixels
    // here: a Mac point and a Wayland logical pixel are the same size).
    readonly property string font: "Hack Nerd Font"
    readonly property int fontSize: 16
    readonly property int iconSize: 19
    // Glyphs drawn as shapes, smoothed in grey as on the Mac. Qt's native text
    // follows the panel's RGB subpixels whatever fontconfig says, and colour
    // smoothing fringes red and blue on a see-through bar.
    readonly property int textRendering: Text.CurveRendering

    // kshell writes "#RRGGBBAA" (alpha last); Qt reads "#AARRGGBB".
    function qtColor(hex) {
        return hex.length === 9 ? "#" + hex.slice(7) + hex.slice(1, 7) : hex
    }

    function alpha(colour, a) {
        return Qt.rgba(colour.r, colour.g, colour.b, a)
    }

    // A colour mixed `amount` of the way to white.
    function lighten(colour, amount) {
        return Qt.rgba(colour.r + (1 - colour.r) * amount, colour.g + (1 - colour.g) * amount,
                       colour.b + (1 - colour.b) * amount, colour.a)
    }

    FileView {
        path: Quickshell.env("HOME") + "/.config/kshell/config.toml"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            const palette = ["accent", "highlight", "foreground", "dim", "mid", "background"]
            let inTheme = false
            let effects = ""
            for (const line of text().split("\n")) {
                const trimmed = line.trim()
                if (trimmed.startsWith("[")) {
                    inTheme = trimmed === "[theme]"
                    continue
                }
                const match = inTheme && trimmed.match(/^([a-z_]+)\s*=\s*"([^"]*)"/)
                if (!match) continue
                if (match[1] === "name") root.name = match[2]
                else if (match[1] === "effects") effects = match[2].toLowerCase()
                else if (palette.includes(match[1])) root[match[1]] = root.qtColor(match[2])
            }
            root.effects = effects
        }
    }
}
