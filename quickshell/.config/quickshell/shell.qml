import Quickshell

// The Linux stand-in for kshell, started by Hyprland (hyprland.lua). For now a
// bar on every display; menus, notifications and the rest come next.
ShellRoot {
    Variants {
        model: Quickshell.screens

        Bar {}
    }
}
