pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Where the pointer is, in global logical pixels. A shell can't follow the
// pointer on Wayland, so this asks Hyprland's socket — at the display's pace
// while it moves and a few times a second while it rests, as kshell samples
// it on the Mac.
Singleton {
    id: root

    property real x: 0
    property real y: 0
    // How far it went since the last sample.
    property real moved: 0
    readonly property bool moving: moved >= 0.5

    function update(nx, ny) {
        moved = Math.hypot(nx - x, ny - y)
        x = nx
        y = ny
    }

    Socket {
        id: socket
        path: Quickshell.env("XDG_RUNTIME_DIR") + "/hypr/" + Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE") + "/.socket.sock"
        // the reply is a small JSON object, and the connection closes after it
        parser: SplitParser {
            splitMarker: "}"
            onRead: data => {
                const match = data.match(/"x":\s*(-?[\d.]+),\s*"y":\s*(-?[\d.]+)/)
                if (match) root.update(Number(match[1]), Number(match[2]))
                // hang up first: Hyprland closes after replying, and a peer
                // closing on us is logged as an error every sample
                socket.connected = false
            }
        }
        onConnectedChanged: {
            if (connected) {
                write("j/cursorpos")
                flush()
            }
        }
    }

    Timer {
        interval: root.moving ? 16 : 83
        running: true
        repeat: true
        onTriggered: {
            socket.connected = false
            socket.connected = true
        }
    }
}
