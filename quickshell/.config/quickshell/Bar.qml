import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import Quickshell.Wayland

// kshell's bar, first cut: the logo, workspaces 1–9, the focused window and
// what's playing on the left; CPU, RAM, volume, battery and the clock on the
// right. Coloured by Theme, so it follows the theme as it goes on.
PanelWindow {
    id: bar

    required property var modelData
    screen: modelData

    anchors {
        top: true
        left: true
        right: true
    }
    implicitHeight: 34
    color: "transparent"
    // Hyprland blurs what's behind it by this name (hyprland.lua).
    WlrLayershell.namespace: "kshell-bar"

    component Label: Text {
        color: Theme.foreground
        font.family: Theme.font
        font.pixelSize: 15
        verticalAlignment: Text.AlignVCenter
    }
    component Icon: Label {
        color: Theme.accent
        font.pixelSize: 17
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.background
    }

    // CPU and RAM, every two seconds, from /proc.
    property real cpu: 0
    property real ram: 0
    property var lastCpu: null

    Process {
        id: stats
        command: ["sh", "-c", "head -1 /proc/stat; grep -E '^(MemTotal|MemAvailable):' /proc/meminfo"]
        stdout: StdioCollector {
            onStreamFinished: {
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
    }
    Timer {
        interval: 2000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: stats.running = true
    }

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

    RowLayout {
        anchors {
            left: parent.left
            leftMargin: 12
            verticalCenter: parent.verticalCenter
        }
        spacing: 12

        Icon {
            text: "" // Arch
        }

        Repeater {
            model: 9

            Label {
                id: workspace
                required property int index
                readonly property int number: index + 1
                readonly property var info: Hyprland.workspaces.values.find(w => w.id === number)
                readonly property bool focused: Hyprland.focusedWorkspace?.id === number
                readonly property bool occupied: (info?.toplevels?.values?.length ?? 0) > 0

                text: number
                color: focused ? Theme.mid : occupied ? Theme.foreground : Theme.dim
                font.bold: focused

                MouseArea {
                    anchors.fill: parent
                    // Hyprland's dispatch takes Lua since the Lua config.
                    onClicked: Hyprland.dispatch("hl.dsp.focus({ workspace = " + workspace.number + " })")
                }
            }
        }

        Icon {
            text: "" // chevron
            color: Theme.dim
            font.pixelSize: 12
        }

        Label {
            text: Hyprland.activeToplevel?.title ?? ""
            elide: Text.ElideRight
            Layout.maximumWidth: 480
        }

        Label {
            visible: bar.player !== null
            text: bar.player ? "  " + [bar.player.trackArtist, bar.player.trackTitle].filter(s => s).join(" — ") : ""
            color: Theme.highlight
            elide: Text.ElideRight
            Layout.maximumWidth: 360
        }
    }

    RowLayout {
        anchors {
            right: parent.right
            rightMargin: 12
            verticalCenter: parent.verticalCenter
        }
        spacing: 16

        Label {
            text: "<font color='" + Theme.accent + "'></font> " + Math.round(bar.cpu * 100) + "%"
            textFormat: Text.StyledText
        }

        Label {
            text: "<font color='" + Theme.accent + "'></font> " + Math.round(bar.ram * 100) + "%"
            textFormat: Text.StyledText
        }

        Label {
            visible: bar.sink?.audio !== undefined && bar.sink?.audio !== null
            readonly property real volume: bar.sink?.audio?.volume ?? 0
            readonly property bool muted: bar.sink?.audio?.muted ?? false
            readonly property string icon: muted ? "" : volume < 0.33 ? "" : volume < 0.66 ? "" : ""
            text: "<font color='" + Theme.accent + "'>" + icon + "</font> " + Math.round(volume * 100) + "%"
            textFormat: Text.StyledText

            MouseArea {
                anchors.fill: parent
                onClicked: bar.sink.audio.muted = !bar.sink.audio.muted
                onWheel: wheel => {
                    const step = wheel.angleDelta.y > 0 ? 0.05 : -0.05
                    bar.sink.audio.volume = Math.max(0, Math.min(1, bar.sink.audio.volume + step))
                }
            }
        }

        Label {
            visible: bar.battery?.isLaptopBattery ?? false
            // UPower's percentage is 0–1 here; guard in case it's 0–100.
            readonly property real percent: (bar.battery?.percentage ?? 0) <= 1 ? (bar.battery?.percentage ?? 0) * 100 : bar.battery.percentage
            readonly property bool charging: bar.battery?.state === UPowerDeviceState.Charging
            readonly property string icon: charging ? ""
                : percent > 85 ? "" : percent > 60 ? "" : percent > 35 ? "" : percent > 12 ? "" : ""
            text: "<font color='" + (percent <= 12 && !charging ? Theme.mid : Theme.accent) + "'>" + icon + "</font> " + Math.round(percent) + "%"
            textFormat: Text.StyledText
        }

        Label {
            text: "<font color='" + Theme.accent + "'></font> " + Qt.formatDateTime(clock.date, "ddd h:mm AP")
            textFormat: Text.StyledText
        }
    }
}
