import QtQuick
import Quickshell.Hyprland

// kshell's workspaces widget: 1–9, showing only the focused one and those
// holding windows (hide_empty), the rest in the accent and the focused one in
// $mid, inside a capsule that slides over to it.
Item {
    id: workspaces

    implicitWidth: row.implicitWidth

    readonly property int focusedId: Hyprland.focusedWorkspace?.id ?? -1
    readonly property Item focusedItem: {
        for (let i = 0; i < repeater.count; i++) {
            const item = repeater.itemAt(i)
            if (item && item.number === focusedId) return item
        }
        return null
    }

    // The active pill: the focused label's colour at 0.2, outlined at 0.35,
    // five points clear of the plate's top and foot.
    Rectangle {
        readonly property Item target: workspaces.focusedItem
        visible: target !== null
        x: target ? target.x : 0
        width: target ? target.width : 0
        y: 5
        height: workspaces.height - 10
        radius: height / 2
        color: Theme.alpha(Theme.mid, 0.2)
        border.color: Theme.alpha(Theme.mid, 0.35)
        border.width: 1

        Behavior on x {
            NumberAnimation { duration: 320; easing.type: Easing.OutBack; easing.overshoot: 0.8 }
        }
        Behavior on width {
            NumberAnimation { duration: 320; easing.type: Easing.OutCubic }
        }
    }

    Row {
        id: row
        height: parent.height

        Repeater {
            id: repeater
            model: 9

            BarItem {
                required property int index
                readonly property int number: index + 1
                readonly property var info: Hyprland.workspaces.values.find(w => w.id === number)
                readonly property bool focused: workspaces.focusedId === number
                readonly property bool occupied: (info?.toplevels?.values?.length ?? 0) > 0

                visible: focused || occupied
                height: row.height
                label: number
                labelColor: focused ? Theme.mid : Theme.accent
                padding: focused ? 7 : 3
                clickable: true
                // Hyprland's dispatch takes Lua since the Lua config.
                onClicked: Hyprland.dispatch("hl.dsp.focus({ workspace = " + number + " })")
            }
        }
    }
}
