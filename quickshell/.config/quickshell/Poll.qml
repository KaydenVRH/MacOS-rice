import QtQuick
import Quickshell.Io

// Runs `command` every `interval` ms (and once at the start) and hands its
// output to `output`, as kshell's script widgets do.
Item {
    id: poll

    property var command: []
    property int interval: 5000

    signal output(string text)

    function run() {
        process.running = true
    }

    Process {
        id: process
        command: poll.command
        stdout: StdioCollector {
            onStreamFinished: poll.output(text)
        }
    }

    Timer {
        interval: poll.interval
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: process.running = true
    }
}
