import Quickshell

// The Linux stand-in for kshell and lwp, started by Hyprland (hyprland.lua):
// per display, the live wallpaper, the bar, and the pointer's trail.
ShellRoot {
    Variants {
        model: Quickshell.screens

        Wallpaper {}
    }

    Variants {
        model: Quickshell.screens

        Bar {}
    }

    Variants {
        model: Quickshell.screens

        CursorTrail {}
    }
}
