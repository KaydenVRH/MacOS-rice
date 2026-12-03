import QtQuick
import QtQuick.Effects
import QtQuick.Particles
import QtQuick.Shapes

// The bar cut as one of the theme's panels — kshell's BarPlate: a tinted plate
// set in from the sides, its corners Arcane's scooped ones (rounded for other
// themes). Under Arcane it wears ArcaneChromeView: a violet outline that
// breathes, a shimmer passing over, a rune of light running the outline, and
// motes drifting up from the foot, the last three in gusts on the wall clock.
Item {
    id: plate

    // The plate, in this item's coordinates.
    property real plateX: 0
    property real plateY: 0
    property real plateWidth: 0
    property real plateHeight: 0
    property real corner: 14
    property bool arcane: false

    readonly property color violet: Theme.accent
    readonly property color rose: Theme.highlight
    readonly property color spark: Theme.mid

    // The outline as SVG path data, starting at the foot of the left edge and
    // going up it — clockwise, the way kshell draws it, so the rune's lap
    // starts where kshell's does. Arcane's corners are concave quarter circles
    // centred on the corners themselves; others are ordinary rounded ones.
    function outline(inset) {
        const x0 = plateX + inset, y0 = plateY + inset
        const x1 = plateX + plateWidth - inset, y1 = plateY + plateHeight - inset
        const r = Math.max(0, Math.min(corner, (y1 - y0) / 2, (x1 - x0) / 2))
        const sweep = arcane ? 0 : 1
        const arc = (x, y) => `A ${r} ${r} 0 0 ${sweep} ${x} ${y}`
        return `M ${x0} ${y1 - r} L ${x0} ${y0 + r} ${arc(x0 + r, y0)} L ${x1 - r} ${y0} ${arc(x1, y0 + r)} `
             + `L ${x1} ${y1 - r} ${arc(x1 - r, y1)} L ${x0 + r} ${y1} ${arc(x0, y1 - r)} Z`
    }

    readonly property string fillPath: outline(0)
    readonly property string strokePath: outline(0.6)
    readonly property real perimeter: {
        const r = Math.min(corner, plateHeight / 2)
        return 2 * (plateWidth - 2 * r) + 2 * (plateHeight - 2 * r) + 2 * Math.PI * r
    }

    // The plate's tint (Hyprland blurs what's behind it).
    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            fillColor: Theme.background
            strokeColor: "transparent"
            PathSvg { path: plate.fillPath }
        }
    }

    // ---- Arcane's chrome ----------------------------------------------------

    // Motes rising from a line along the foot of their parent.
    component Motes: Emitter {
        x: parent.width * 0.05
        y: parent.height - 1
        width: parent.width * 0.9
        height: 1
        acceleration: PointDirection { y: -10 }
    }

    // A one-off spray off the parent's outline, in every direction.
    component Burst: Emitter {
        anchors.fill: parent
        shape: RectangleShape { fill: false }
        enabled: false
        lifeSpan: 1100
        lifeSpanVariation: 440
        acceleration: PointDirection { y: -25 }
        velocity: AngleDirection { angleVariation: 180; magnitude: 60; magnitudeVariation: 36 }
    }

    // The breath, the gusts and the passes all run off this tick, at a pace
    // that keeps a slow breath smooth without redrawing at the display's rate.
    property real breath: 1
    property bool gust: false
    property int lastPass: -1
    // The motes gust every half of Arcane's gust period, for four seconds.
    readonly property real passPeriod: 10

    Timer {
        running: plate.arcane
        interval: 50
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            const now = Date.now() / 1000
            // opacity 0.45 → 1 and back, 2.2 s each way, eased
            const phase = (now % 4.4) / 2.2
            const tri = phase < 1 ? phase : 2 - phase
            plate.breath = 0.45 + 0.55 * (1 - Math.cos(Math.PI * tri)) / 2
            plate.gust = (now % plate.passPeriod) < 4
            const pass = Math.floor(now / plate.passPeriod)
            if (plate.lastPass >= 0 && pass !== plate.lastPass) {
                shimmerRun.restart()
                traceRun.startAfter(800)
            }
            plate.lastPass = pass
        }
    }

    // Powering on: a burst of sparks off the outline, the shimmer, the rune.
    function powerOn() {
        if (!arcane) return
        burstMotes.burst(8)
        burstRose.burst(4)
        burstSpark.burst(1)
        shimmerRun.restart()
        traceRun.startAfter(450)
    }
    onArcaneChanged: powerOn()
    Component.onCompleted: powerOn()

    // A faint band of rose gliding across the plate.
    property real shimmer: -0.4
    NumberAnimation {
        id: shimmerRun
        target: plate
        property: "shimmer"
        from: -0.4
        to: 1.0
        duration: 3200
        easing.type: Easing.InOutQuad
    }

    Shape {
        anchors.fill: parent
        visible: plate.arcane && plate.shimmer > -0.4 && plate.shimmer < 1.0
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: "transparent"
            fillGradient: LinearGradient {
                x1: plate.plateX + plate.shimmer * plate.plateWidth
                y1: plate.plateY + plate.plateHeight * 0.3
                x2: plate.plateX + (plate.shimmer + 0.4) * plate.plateWidth
                y2: plate.plateY + plate.plateHeight * 0.7
                GradientStop { position: 0; color: Theme.alpha(plate.rose, 0) }
                GradientStop { position: 0.5; color: Theme.alpha(plate.rose, 0.07) }
                GradientStop { position: 1; color: Theme.alpha(plate.rose, 0) }
            }
            PathSvg { path: plate.fillPath }
        }
    }

    // Motes rising from the foot, kept inside the plate's bounds.
    Item {
        x: plate.plateX
        y: plate.plateY
        width: plate.plateWidth
        height: plate.plateHeight
        clip: true
        visible: plate.arcane

        ParticleSystem {
            id: particles
            anchors.fill: parent
            running: plate.arcane
        }

        ImageParticle {
            system: particles
            groups: ["mote"]
            source: "sprites/mote.svg"
            color: plate.violet
            colorVariation: 0.08
        }
        ImageParticle {
            system: particles
            groups: ["rose"]
            source: "sprites/twinkle.svg"
            color: plate.rose
            colorVariation: 0.08
            rotationVelocity: 34
            rotationVelocityVariation: 115
        }
        ImageParticle {
            system: particles
            groups: ["spark"]
            source: "sprites/twinkle.svg"
            color: plate.spark
            colorVariation: 0.08
            rotationVelocity: 34
            rotationVelocityVariation: 115
        }

        // kshell's cells: (rate, velocity, lifetime, scale) = (2.2, 22, 4, 0.26);
        // the twinkles at 0.45 and 0.15 of the rate, a 40 px image to the mote's 24.
        Motes {
            system: particles
            enabled: plate.gust
            group: "mote"
            emitRate: 2.2
            lifeSpan: 4000
            lifeSpanVariation: 1600
            size: 4.4
            sizeVariation: 2.6
            endSize: 2
            velocity: AngleDirection { angle: 270; angleVariation: 36; magnitude: 22; magnitudeVariation: 13 }
        }
        Motes {
            system: particles
            enabled: plate.gust
            group: "rose"
            emitRate: 1
            lifeSpan: 3200
            lifeSpanVariation: 1300
            size: 10.4
            sizeVariation: 6.2
            endSize: 5
            velocity: AngleDirection { angle: 270; angleVariation: 36; magnitude: 22; magnitudeVariation: 13 }
        }
        Motes {
            system: particles
            enabled: plate.gust
            group: "spark"
            emitRate: 0.33
            lifeSpan: 2800
            lifeSpanVariation: 1100
            size: 8.3
            sizeVariation: 5
            endSize: 4
            velocity: AngleDirection { angle: 270; angleVariation: 36; magnitude: 26; magnitudeVariation: 16 }
        }

        // The power-on burst, off the whole outline in every direction.
        Burst { id: burstMotes; system: particles; group: "mote"; size: 6; sizeVariation: 3.6 }
        Burst { id: burstRose; system: particles; group: "rose"; size: 14.4; sizeVariation: 8.6 }
        Burst { id: burstSpark; system: particles; group: "spark"; size: 11.5; sizeVariation: 7 }
    }

    // The outline, glowing violet and breathing.
    Item {
        anchors.fill: parent
        visible: plate.arcane
        opacity: plate.breath
        layer.enabled: plate.arcane
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: plate.violet
            shadowOpacity: 1
            shadowBlur: 0.5
            blurMax: 16
            shadowHorizontalOffset: 0
            shadowVerticalOffset: 0
        }

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                fillColor: "transparent"
                strokeColor: Theme.alpha(plate.violet, 0.55)
                strokeWidth: 1.2
                PathSvg { path: plate.strokePath }
            }
        }
    }

    // The rune: a comet of light running the outline once, its tail a beat
    // behind its head (1.3 s a lap, 0.22 s behind), fading in and out.
    property real traceTime: 0
    readonly property real traceLength: 1.52

    SequentialAnimation {
        id: traceRun
        property int delay: 0
        function startAfter(ms) {
            delay = ms
            restart()
        }
        PauseAnimation { duration: traceRun.delay }
        NumberAnimation {
            target: plate
            property: "traceTime"
            from: 0
            to: plate.traceLength
            duration: plate.traceLength * 1000
            easing.type: Easing.InOutQuad
        }
        PropertyAction { target: plate; property: "traceTime"; value: 0 }
    }

    Shape {
        id: trace
        anchors.fill: parent
        readonly property real width_: 1.6
        readonly property real head: plate.perimeter * Math.min(1, plate.traceTime / 1.3)
        readonly property real tail: plate.perimeter * Math.max(0, Math.min(1, (plate.traceTime - 0.22) / 1.3))
        readonly property real dash: Math.max(0.01, head - tail)
        readonly property real period: dash + plate.perimeter * 2
        readonly property real fade: {
            const u = plate.traceTime / plate.traceLength
            return u < 0.12 ? u / 0.12 : u < 0.8 ? 1 : Math.max(0, (1 - u) / 0.2)
        }
        visible: plate.arcane && plate.traceTime > 0
        opacity: fade
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            fillColor: "transparent"
            strokeColor: Theme.lighten(plate.rose, 0.45)
            strokeWidth: trace.width_
            capStyle: ShapePath.RoundCap
            strokeStyle: ShapePath.DashLine
            // one dash, from the tail to the head; the gap is longer than the lap
            dashPattern: [trace.dash / trace.width_, plate.perimeter * 2 / trace.width_]
            dashOffset: ((trace.period - trace.tail) % trace.period) / trace.width_
            PathSvg { path: plate.strokePath }
        }
    }
}
