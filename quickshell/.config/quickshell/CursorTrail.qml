import QtQuick
import QtQuick.Particles
import Quickshell
import Quickshell.Wayland

// Arcane's sparks shed by the pointer — kshell's ParticleCursorTrail with
// Arcane.cells(rate: 40, velocity: 18, lifetime: 1.1, scale: 0.22), thrown
// every way and falling a little. The faster the pointer moves the more it
// sheds; resting, it sheds nothing, and once the last spark has faded the
// overlay goes, so a still pointer costs nothing.
PanelWindow {
    id: trail

    required property var modelData
    screen: modelData

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "kshell-trail"
    color: "transparent"
    // click-through: no part of it takes the pointer
    mask: Region {}

    // The pointer on this display, and how hard it's shedding (0…1).
    readonly property real px: Pointer.x - (screen?.x ?? 0)
    readonly property real py: Pointer.y - (screen?.y ?? 0)
    // the screen's size, not the window's: the window comes and goes
    readonly property bool here: px >= 0 && py >= 0 && px < (screen?.width ?? 0) && py < (screen?.height ?? 0)
    readonly property real shed: here && Theme.isArcane ? Math.min(1, Pointer.moved / 25) : 0

    // Shown while it sheds and for the sparks' lifetime after.
    property bool live: false
    visible: live
    onShedChanged: {
        if (shed > 0) {
            live = true
            rest.stop()
        } else if (live && !rest.running) {
            rest.start()
        }
    }
    Timer {
        id: rest
        interval: 1400
        onTriggered: trail.live = false
    }

    ParticleSystem {
        id: particles
        anchors.fill: parent
        running: trail.live
    }

    ImageParticle {
        system: particles
        groups: ["mote"]
        source: "sprites/mote.svg"
        color: Theme.accent
        colorVariation: 0.08
    }
    ImageParticle {
        system: particles
        groups: ["rose"]
        source: "sprites/twinkle.svg"
        color: Theme.highlight
        colorVariation: 0.08
        rotationVelocity: 34
        rotationVelocityVariation: 115
    }
    ImageParticle {
        system: particles
        groups: ["spark"]
        source: "sprites/twinkle.svg"
        color: Theme.mid
        colorVariation: 0.08
        rotationVelocity: 34
        rotationVelocityVariation: 115
    }

    // Shedding from the pointer, every way, falling (CA's yAcceleration -14).
    component Shed: Emitter {
        width: 1
        height: 1
        lifeSpan: 1100
        lifeSpanVariation: 440
        acceleration: PointDirection { y: 14 }
    }
    Shed {
        system: particles
        x: trail.px
        y: trail.py
        group: "mote"
        emitRate: 40 * trail.shed
        enabled: trail.shed > 0
        size: 3.7
        sizeVariation: 2.2
        endSize: 1.5
        velocity: AngleDirection { angleVariation: 180; magnitude: 18; magnitudeVariation: 11 }
    }
    Shed {
        system: particles
        x: trail.px
        y: trail.py
        group: "rose"
        emitRate: 18 * trail.shed
        enabled: trail.shed > 0
        lifeSpan: 880
        size: 8.8
        sizeVariation: 5.3
        endSize: 4
        velocity: AngleDirection { angleVariation: 180; magnitude: 18; magnitudeVariation: 11 }
    }
    Shed {
        system: particles
        x: trail.px
        y: trail.py
        group: "spark"
        emitRate: 6 * trail.shed
        enabled: trail.shed > 0
        lifeSpan: 770
        size: 7
        sizeVariation: 4.2
        endSize: 3
        velocity: AngleDirection { angleVariation: 180; magnitude: 22; magnitudeVariation: 13 }
    }
}
