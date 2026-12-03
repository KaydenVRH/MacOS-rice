import QtQuick
import Quickshell
import Quickshell.Wayland

// lwp's live wallpaper: the theme's shader drawn as the desktop, behind every
// window, at lwp's 30 frames a second. The pointer the shader sees eases after
// the real one, so a flick of the mouse sweeps the light instead of jumping
// it. Only Arcane's sky is ported so far; other themes keep hyprpaper's still.
PanelWindow {
    id: wallpaper

    required property var modelData
    screen: modelData

    // The theme's shader, compiled by shaders/build.sh, or none.
    readonly property string shader: Theme.isArcane ? "shaders/arcane.frag.qsb" : ""

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Background
    WlrLayershell.namespace: "kshell-wallpaper"
    color: "black"
    visible: shader !== ""

    readonly property real started: Date.now()
    // in the shader's pixels, y up as lwp gives it
    property point mouse: Qt.point(width * 0.5, height * 0.5)

    ShaderEffect {
        id: sky
        anchors.fill: parent
        fragmentShader: wallpaper.shader !== "" ? Qt.resolvedUrl(wallpaper.shader) : ""
        readonly property real dpr: wallpaper.screen?.devicePixelRatio ?? 1
        property size resolution: Qt.size(width * dpr, height * dpr)
        property real time: 0
        property point mouse: Qt.point(wallpaper.mouse.x * dpr, (height - wallpaper.mouse.y) * dpr)
    }

    Timer {
        interval: 33
        running: wallpaper.visible
        repeat: true
        onTriggered: {
            sky.time = (Date.now() - wallpaper.started) / 1000
            const tx = Pointer.x - (wallpaper.screen?.x ?? 0)
            const ty = Pointer.y - (wallpaper.screen?.y ?? 0)
            const ease = 0.2
            wallpaper.mouse = Qt.point(wallpaper.mouse.x + (tx - wallpaper.mouse.x) * ease,
                                       wallpaper.mouse.y + (ty - wallpaper.mouse.y) * ease)
        }
    }
}
