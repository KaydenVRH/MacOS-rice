import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import Quickshell.Wayland

// kshell's bar ([bar] in its config.toml): 34 tall, cut as a panel (Plate),
// with the Mac's widgets in the Mac's order, colours and paddings. On the
// left the logo, workspaces, a chevron, the focused app and what's playing;
// on the right keep-awake, the dotfiles' branch, the clock, volume, battery,
// CPU, RAM, Wi-Fi, Bluetooth and pending updates.
PanelWindow {
    id: bar

    required property var modelData
    screen: modelData

    anchors {
        top: true
        left: true
        right: true
    }

    // kshell's [bar] height. The window is a little taller so the glow and the
    // sparks can spill under the plate; only the bar's height is reserved, and
    // only the plate takes the pointer.
    readonly property real barHeight: 34
    implicitHeight: barHeight + 12
    exclusiveZone: barHeight
    color: "transparent"
    mask: Region { item: plateArea }
    // Hyprland blurs what's behind it by this name (hyprland.lua).
    WlrLayershell.namespace: "kshell-bar"

    // BarPlate: set in 14 from each side; a floating plate (Arcane's panels
    // float) stands 5 clear of the top. Its corners are Arcane's notch, 18,
    // or the floating radius, 14.
    readonly property real gap: 14
    readonly property real float: 5
    readonly property real corner: Theme.isArcane ? 18 : 14
    // BarPlate.insets plus [bar] padding_x: widgets kept clear of the corners.
    readonly property real sideInset: gap + Math.min(Theme.isArcane ? corner : corner * 0.4, 16) * 0.6 + 12

    Item {
        id: plateArea
        x: bar.gap
        y: bar.float
        width: bar.width - bar.gap * 2
        height: bar.barHeight - bar.float
    }

    Plate {
        anchors.fill: parent
        plateX: plateArea.x
        plateY: plateArea.y
        plateWidth: plateArea.width
        plateHeight: plateArea.height
        corner: bar.corner
        arcane: Theme.isArcane
    }

    // ---- what the widgets show ---------------------------------------------

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    readonly property var sink: Pipewire.defaultAudioSink
    PwObjectTracker {
        objects: [bar.sink]
    }

    readonly property var player: Mpris.players.values.find(p => p.isPlaying) ?? null
    readonly property var battery: UPower.displayDevice
    readonly property var activeApp: ToplevelManager.activeToplevel

    property real cpu: 0
    property real ram: 0
    property var lastCpu: null
    Poll {
        interval: 5000
        command: ["sh", "-c", "head -1 /proc/stat; grep -E '^(MemTotal|MemAvailable):' /proc/meminfo"]
        onOutput: text => {
            const lines = text.trim().split("\n")
            const fields = lines[0].split(/\s+/).slice(1).map(Number)
            const idle = fields[3] + fields[4]
            const total = fields.reduce((a, b) => a + b, 0)
            if (bar.lastCpu)
                bar.cpu = 1 - (idle - bar.lastCpu.idle) / Math.max(1, total - bar.lastCpu.total)
            bar.lastCpu = { idle: idle, total: total }
            const kb = key => Number(lines.find(l => l.startsWith(key)).split(/\s+/)[1])
            bar.ram = 1 - kb("MemAvailable") / kb("MemTotal")
        }
    }

    property string branch: ""
    Poll {
        interval: 5000
        command: ["sh", "-c", "for d in ~/dotfiles ~/.dotfiles ~/.config; do git -C $d rev-parse --abbrev-ref HEAD 2>/dev/null && break; done"]
        onOutput: text => bar.branch = text.trim()
    }

    property bool wifiOn: false
    Poll {
        interval: 10000
        command: ["nmcli", "radio", "wifi"]
        onOutput: text => bar.wifiOn = text.trim() === "enabled"
    }

    property bool bluetoothOn: false
    Poll {
        interval: 10000
        command: ["sh", "-c", "bluetoothctl show 2>/dev/null | grep -q 'Powered: yes' && echo on"]
        onOutput: text => bar.bluetoothOn = text.trim() === "on"
    }

    // The Mac counts `brew outdated`; here it is pacman's checkupdates.
    property int updates: 0
    Poll {
        interval: 3600 * 1000
        command: ["sh", "-c", "checkupdates 2>/dev/null | wc -l"]
        onOutput: text => bar.updates = Number(text.trim()) || 0
    }

    // Keep-awake: holds an idle and sleep inhibitor while it's lit.
    Process {
        id: keepAwake
        command: ["systemd-inhibit", "--what=idle:sleep", "--who=kshell", "--why=keep awake", "sleep", "infinity"]
    }

    // ---- the widgets -------------------------------------------------------

    RowLayout {
        anchors.left: parent.left
        anchors.leftMargin: bar.sideInset
        y: plateArea.y
        height: plateArea.height
        spacing: 0

        BarItem {
            Layout.fillHeight: true
            icon: "" // Arch, where the Mac has the Apple
            padding: 6
            clickable: true
            onClicked: Quickshell.execDetached(["fuzzel"])
        }

        Workspaces {
            Layout.fillHeight: true
        }

        BarItem {
            Layout.fillHeight: true
            icon: ""
            padding: 4
        }

        BarItem {
            Layout.fillHeight: true
            readonly property var entry: bar.activeApp ? DesktopEntries.heuristicLookup(bar.activeApp.appId) : null
            visible: bar.activeApp !== null
            label: entry?.name ?? bar.activeApp?.appId ?? ""
            labelColor: Theme.foreground
            padding: 8
        }

        BarItem {
            Layout.fillHeight: true
            visible: bar.player !== null
            icon: ""
            iconColor: Theme.mid
            label: bar.player ? [bar.player.trackTitle, bar.player.trackArtist].filter(s => s).join(" — ") : ""
            maxLabelWidth: 360
            padding: 10
            clickable: true
            onClicked: bar.player.togglePlaying()
        }
    }

    RowLayout {
        anchors.right: parent.right
        anchors.rightMargin: bar.sideInset
        y: plateArea.y
        height: plateArea.height
        spacing: 0

        BarItem {
            Layout.fillHeight: true
            icon: ""
            iconColor: keepAwake.running ? Theme.mid : Theme.dim
            padding: 6
            clickable: true
            onClicked: keepAwake.running = !keepAwake.running
        }

        BarItem {
            Layout.fillHeight: true
            icon: ""
            label: bar.branch || "—"
            clickable: true
            onClicked: Quickshell.execDetached(["fuzzel"])
        }

        BarItem {
            Layout.fillHeight: true
            icon: ""
            label: Qt.formatDateTime(clock.date, "ddd h:mm AP")
        }

        BarItem {
            Layout.fillHeight: true
            readonly property var audio: bar.sink?.audio ?? null
            readonly property int percent: Math.round((audio?.volume ?? 0) * 100)
            visible: audio !== null
            icon: audio?.muted || percent === 0 ? "" : percent < 50 ? "" : ""
            label: audio?.muted ? "muted" : percent + "%"
            clickable: true
            onClicked: audio.muted = !audio.muted
            // a wheel notch is 3%, as on the Mac
            onScrolled: notches => audio.volume = Math.max(0, Math.min(1, audio.volume + notches * 0.03))
        }

        BarItem {
            Layout.fillHeight: true
            // UPower's percentage is 0–1 here; guard in case it's 0–100.
            readonly property real raw: bar.battery?.percentage ?? 0
            readonly property int percent: Math.round(raw <= 1 ? raw * 100 : raw)
            readonly property bool charging: bar.battery?.state === UPowerDeviceState.Charging
            visible: bar.battery?.isLaptopBattery ?? false
            icon: charging ? ""
                : percent >= 90 ? "" : percent >= 65 ? "" : percent >= 40 ? "" : percent >= 15 ? "" : ""
            label: percent + "%"
        }

        BarItem {
            Layout.fillHeight: true
            icon: ""
            label: Math.round(bar.cpu * 100) + "%"
        }

        BarItem {
            Layout.fillHeight: true
            icon: ""
            label: Math.round(bar.ram * 100) + "%"
        }

        BarItem {
            Layout.fillHeight: true
            icon: bar.wifiOn ? "" : ""
        }

        BarItem {
            Layout.fillHeight: true
            icon: bar.bluetoothOn ? "" : ""
        }

        BarItem {
            Layout.fillHeight: true
            icon: ""
            label: bar.updates > 0 ? String(bar.updates) : ""
        }
    }
}
