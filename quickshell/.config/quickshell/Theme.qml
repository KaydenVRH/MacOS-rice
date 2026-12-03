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
    property color accent: "#E9C46A"
    property color highlight: "#C8D3F5"
    property color foreground: "#E6E9F5"
    property color dim: "#6A7193"
    property color mid: "#FF9E5E"
    property color background: "#AA070A18"

    readonly property string font: "Hack Nerd Font"

    // kshell writes "#RRGGBBAA" (alpha last); Qt reads "#AARRGGBB".
    function qtColor(hex) {
        return hex.length === 9 ? "#" + hex.slice(7) + hex.slice(1, 7) : hex
    }

    FileView {
        path: Quickshell.env("HOME") + "/.config/kshell/config.toml"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            const palette = ["accent", "highlight", "foreground", "dim", "mid", "background"]
            let inTheme = false
            for (const line of text().split("\n")) {
                const trimmed = line.trim()
                if (trimmed.startsWith("[")) {
                    inTheme = trimmed === "[theme]"
                    continue
                }
                const match = inTheme && trimmed.match(/^([a-z_]+)\s*=\s*"([^"]*)"/)
                if (!match) continue
                if (match[1] === "name") root.name = match[2]
                else if (palette.includes(match[1])) root[match[1]] = root.qtColor(match[2])
            }
        }
    }
}
