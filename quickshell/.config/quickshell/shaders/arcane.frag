#version 440
// Arcane — the astrolabe. lwp's `arcane` shader (lwp-rust/src/shader.rs),
// from Metal to GLSL for Qt's ShaderEffect; build with ./build.sh.
//
// A great sigil hangs in a violet night: rings of runes turning against each
// other round a heptagram, two gyroscope hoops tumbling through it with moons
// riding them, and a heart of light at the centre that every so often sends a
// pulse of power out through the rings. Ley lines of light run in from the
// edges of the sky, carrying sparks into it, and motes drift up past it like
// dust in a beam. The runes facing the pointer wake as it passes and the
// motes lean in toward it.
//
// Not here yet: the summoning (a circle drawn behind a kshell menu) and the
// music (the tick ring as a visualiser, the heart on the bass) — both wait on
// the shell feeding them, so `summon` (lwp's `cast`) and the spectrum are 0.

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 resolution; // in pixels
    float time;      // seconds
    vec2 mouse;      // in pixels, y up, as lwp gives it
};

float hash21(vec2 p) {
    p = fract(p * vec2(234.34, 435.345));
    p += dot(p, p + 34.23);
    return fract(p.x * p.y);
}
float vnoise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    vec2 w = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash21(i), hash21(i + vec2(1, 0)), w.x),
               mix(hash21(i + vec2(0, 1)), hash21(i + vec2(1, 1)), w.x), w.y);
}
vec2 rot(vec2 p, float a) {
    float c = cos(a), s = sin(a);
    return vec2(c * p.x - s * p.y, s * p.x + c * p.y);
}
float hair(float d, float w) { return 1.0 - smoothstep(0.0, w, d); }
float sdSeg(vec2 p, vec2 a, vec2 b) {
    vec2 pa = p - a, ba = b - a;
    float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
    return length(pa - ba * h);
}

// A star polygon {n/k} of radius r, as n chords: each is a line at a fixed
// distance from the centre, so the distance to it is two dot products.
float star(vec2 p, float r, int n, int k, float turn) {
    float h = r * cos(3.14159265 * float(k) / float(n));
    float reach = r * sin(3.14159265 * float(k) / float(n));
    float d = 1e3;
    float a0 = turn + 3.14159265 * float(k) / float(n);
    vec2 nrm = vec2(cos(a0), sin(a0));
    float stp = 6.2831853 / float(n);
    vec2 by = vec2(cos(stp), sin(stp));
    for (int i = 0; i < n; i++) {
        float along = dot(p, vec2(-nrm.y, nrm.x));
        d = min(d, length(vec2(dot(p, nrm) - h, max(abs(along) - reach, 0.0))));
        nrm = vec2(nrm.x * by.x - nrm.y * by.y, nrm.x * by.y + nrm.y * by.x);
    }
    return d;
}

// One rune: three strokes picked from a 3x3 lattice by the cell's hash.
float rune(vec2 uv, float seed) {
    float d = 1e3;
    for (int s = 0; s < 3; s++) {
        float h = hash21(vec2(seed, float(s) * 7.3));
        float h2 = hash21(vec2(seed * 1.7, float(s) * 3.1 + 1.0));
        vec2 a = floor(vec2(h * 3.0, fract(h * 13.0) * 3.0)) / 2.0;
        vec2 b = floor(vec2(h2 * 3.0, fract(h2 * 11.0) * 3.0)) / 2.0;
        if (length(a - b) > 0.1) d = min(d, sdSeg(uv, a, b));
    }
    return d;
}

// A band of runes between radii r0 and r1, n to the turn, turning.
float runeBand(float r, float a, float r0, float r1, float n, float turn, float seed, float t) {
    if (r < r0 || r > r1) return 0.0;
    float ang = fract(a / 6.2831853 + turn) * n;
    float cell = floor(ang);
    vec2 ruv = (vec2(fract(ang), (r - r0) / (r1 - r0)) - 0.5) * 1.3 + 0.5;
    float d = rune(ruv, cell + seed);
    float lit = 0.65 + 0.35 * sin(t * 1.3 + cell * 0.9 + seed);
    return (hair(d, 0.06) * 0.85 + exp(-d * 16.0) * 0.12) * lit;
}

// A hoop tumbling about the centre: an ellipse whose minor axis breathes as it
// turns, tilted, with a moon riding it trailing light. Returns the light.
float hoop(vec2 q, float R, float tilt, float spin, float moon, float px, out float near) {
    vec2 o = rot(q, -tilt);
    float b = R * max(abs(cos(spin)), 0.06);
    vec2 e = o / vec2(R, b);
    float k = length(e);
    float d = abs(k - 1.0) * k / max(length(e / vec2(R, b)), 1e-3);
    float line = hair(d, px * 1.4) * 0.55 + exp(-d * 70.0) * 0.12;
    float along = atan(e.y * sign(cos(spin)), e.x);
    float behind = fract((moon - along) / 6.2831853);
    float trail = exp(-behind * 9.0) * exp(-d * 120.0) * 0.9;
    vec2 mp = rot(vec2(cos(moon), sin(moon) * sign(cos(spin))) * vec2(R, b), tilt);
    near = length(q - mp);
    return line + trail;
}

void main() {
    vec2 res = resolution;
    float aspect = res.x / max(res.y, 1.0);
    float t = time;
    // lwp's uv runs up the screen; Qt's runs down
    vec2 uv = vec2(qt_TexCoord0.x, 1.0 - qt_TexCoord0.y);
    vec2 p = (uv - 0.5) * vec2(aspect, 1.0) * 2.0;
    float px = 2.0 / max(res.y, 1.0);

    vec3 violet = vec3(0.71, 0.42, 1.00);
    vec3 rose   = vec3(1.00, 0.48, 0.85);
    vec3 spark  = vec3(0.55, 0.95, 1.00);
    vec3 white  = vec3(1.00, 0.95, 1.00);

    vec2 E = vec2(aspect * 0.40, 0.02);
    vec2 q = p - E;
    float r = length(q);

    // the pointer, in the same space
    vec2 m = (mouse / max(res, vec2(1.0)) - 0.5) * vec2(aspect, 1.0) * 2.0;
    float dm = length(p - m);

    const float summon = 0.0;
    const float bass = 0.0;
    const float tune = 0.0;

    // ---- the night: indigo, warming to violet round the sigil
    vec3 col = mix(vec3(0.016, 0.006, 0.034), vec3(0.040, 0.016, 0.075), smoothstep(-1.0, 1.0, p.y));
    col += violet * 0.10 * exp(-r * 1.3);
    // nebula: a few slow clouds, their edges broken by one octave of noise
    {
        float n = vnoise(p * 1.6 + vec2(t * 0.02, -t * 0.01));
        vec2 c1 = vec2(-aspect * 0.55 + 0.1 * sin(t * 0.03), 0.55);
        vec2 c2 = vec2(-aspect * 0.1, -0.7 + 0.06 * cos(t * 0.025));
        vec2 c3 = E + vec2(0.3, 0.55);
        float cloud = exp(-dot(p - c1, p - c1) * 1.6) * 0.9 + exp(-dot(p - c2, p - c2) * 2.2) * 0.6;
        float cloud2 = exp(-dot(p - c3, p - c3) * 2.5);
        col += violet * 0.20 * cloud * (0.35 + 0.9 * n);
        col += rose * 0.10 * cloud2 * (0.4 + 0.8 * n);
    }
    // stars
    {
        vec2 sp = p * 34.0;
        vec2 id = floor(sp);
        float h = hash21(id);
        if (h > 0.96) {
            vec2 off = vec2(hash21(id + 1.3), hash21(id + 4.1)) - 0.5;
            float d = length(fract(sp) - 0.5 - off * 0.6);
            float tw = 0.45 + 0.55 * sin(t * (1.2 + h * 4.0) + h * 80.0);
            col += mix(white, spark, step(0.993, h)) * exp(-d * 16.0) * 0.6 * tw;
        }
    }

    // ---- ley lines: threads of light from the edges of the sky into the
    // sigil, sparks running along them (they end at its heart)
    for (int i = 0; i < (p.x < E.x ? 3 : 0); i++) {
        float fi = float(i);
        float y0 = -0.75 + fi * 0.62;
        float s = clamp((p.x + aspect) / (E.x + aspect), 0.0, 1.0);
        float y = mix(y0, E.y, s * s * (3.0 - 2.0 * s)) + 0.05 * sin(p.x * 2.3 + t * 0.4 + fi * 2.0) * (1.0 - s);
        float d = abs(p.y - y);
        float fade = smoothstep(1.0, 0.75, s) * smoothstep(0.0, 0.15, s);
        float run = fract(t * (0.12 + fi * 0.03) - s * 3.0 + fi * 0.3);
        float head = smoothstep(1.0, 0.93, run);
        float pulse = exp(-run * 14.0) * head + 0.25;
        vec3 tint = (i == 1) ? rose : violet;
        float swell = 0.3 + exp(-run * 4.0) * smoothstep(0.0, 0.1, run);
        col += tint * (hair(d, px * 1.2) * 0.45 * pulse + exp(-d * 45.0) * 0.10 * swell) * fade;
        col += white * exp(-d * 250.0) * exp(-run * 30.0) * head * fade * 0.9;
    }

    // ---- the sigil
    float pulse = 0.85 + 0.15 * sin(t * 1.4);
    if (r < 1.12) {
        float a = atan(q.y, q.x);
        float glow = 0.0;
        // rings
        glow += hair(abs(r - 0.86), px * 1.6) * 0.9 + exp(-abs(r - 0.86) * 45.0) * 0.18;
        glow += hair(abs(r - 0.82), px * 1.2) * 0.6;
        glow += hair(abs(r - 0.64), px * 1.4) * 0.8 + exp(-abs(r - 0.64) * 50.0) * 0.12;
        glow += hair(abs(r - 0.52), px * 1.2) * 0.5;
        glow += hair(abs(r - 0.30), px * 1.4) * 0.7;
        // ticks round the outside, a long one every sixth
        {
            float x = a / 6.2831853 * 120.0 + t * 0.004;
            float tk = fract(x);
            float major = step(mod(floor(x) + 120.0, 6.0), 0.5);
            float v = 0.0;
            float len = mix(0.025, 0.045, major) + 0.17 * v;
            float d = abs(tk - 0.5) * r * 6.2831853 / 120.0;
            float on = hair(d, px * (1.0 + v)) * step(0.86, r) * step(r, 0.86 + len);
            glow += on * (0.7 + 0.8 * v);
        }
        // rune bands, turning opposite ways
        glow += runeBand(r, a, 0.66, 0.80, 44.0, t * 0.012, 0.0, t) * (1.0 + 1.6 * tune);
        glow += runeBand(r, a, 0.32, 0.42, 22.0, -t * 0.02, 100.0, t) * 0.9;
        // a heptagram, and a hexagram inside it, turning slowly
        float st = star(q, 0.64, 7, 3, t * 0.03);
        glow += hair(st, px * 1.5) * 0.75 + exp(-st * 55.0) * 0.14;
        float hx = star(q, 0.30, 6, 2, -t * 0.05);
        glow += hair(hx, px * 1.3) * 0.6 + exp(-hx * 65.0) * 0.12;

        // the runes facing the pointer wake as it comes near
        float facing = pow(max(dot(q / max(r, 1e-3), normalize(m - E + 1e-4)), 0.0), 10.0);
        glow *= 1.0 + 0.9 * facing * exp(-max(length(m - E) - 0.9, 0.0) * 1.5) + 1.3 * exp(-dm * 5.0) + 1.2 * summon;

        vec3 ink = mix(violet, rose, smoothstep(0.35, 0.95, r));
        col += ink * glow * pulse;

        // the hoops, tumbling, with their moons
        float n1 = 9.0, n2 = 9.0, h1 = 0.0, h2 = 0.0;
        if (r < 0.98) h1 = hoop(q, 0.74, 0.5 + t * 0.03, t * 0.21, t * 0.5, px, n1);
        if (r < 0.82) h2 = hoop(q, 0.58, -0.9 - t * 0.04, t * 0.17 + 1.3, -t * 0.62 + 2.0, px, n2);
        col += spark * h1 * 0.7 + rose * h2 * 0.65;
        col += (spark * exp(-n1 * 70.0) + rose * exp(-n2 * 70.0)) * 1.4;
        col += (spark * exp(-n1 * 12.0) + rose * exp(-n2 * 12.0)) * 0.1;

        // the heart: a white-hot core in a violet bloom
        col += white * exp(-r * 38.0) * (1.3 * pulse + 2.5 * summon + 1.2 * bass);
        col += violet * exp(-r * 7.0) * (0.45 * pulse + 0.6 * summon + 0.5 * bass);
        col += rose * exp(-r * 3.0) * 0.08;

        // every eleven seconds a pulse of power rolls out through the rings
        float wave = fract(t / 11.0) * 11.0;
        float wr = wave * 0.55;
        float wf = exp(-wave * 0.9) * smoothstep(0.0, 0.1, wave);
        col += mix(white, violet, 0.4) * (hair(abs(r - wr), px * 3.0) * 0.6 + exp(-abs(r - wr) * 25.0) * 0.25) * wf;
        // and the rings it crosses flare
        col += ink * glow * exp(-abs(r - wr) * 12.0) * wf * 1.2;
    } else {
        col += violet * exp(-(r - 1.12) * 4.0) * 0.015;
    }

    // where the pointer is, a faint glow
    col += mix(violet, spark, 0.3) * exp(-dm * 12.0) * 0.05;

    // ---- motes drifting up, thicker round the sigil, leaning toward the pointer
    {
        vec2 pm = p + (m - p) * 0.22 * exp(-dm * 2.5);
        vec2 mp = pm * 11.0;
        mp.y -= t * 0.9;
        mp.x += sin(p.y * 2.5 + t * 0.5) * 0.5;
        vec2 id = floor(mp);
        float h = hash21(id + 7.0);
        vec2 d2 = fract(mp) - 0.5 - (vec2(hash21(id + 2.7), hash21(id + 9.1)) - 0.5) * 0.7;
        float d = length(d2);
        float near = exp(-r * 1.4) + 0.8 * exp(-dm * 3.0);
        float keep = step(1.0 - (0.06 + 0.5 * near), h);
        float tw = 0.5 + 0.5 * sin(t * (2.0 + h * 5.0) + h * 50.0);
        vec3 tint = h > 0.985 ? spark : (h > 0.93 ? rose : violet);
        col += tint * exp(-d * 30.0) * keep * tw * (0.6 + near);
    }

    // ---- vignette, grain
    vec2 vq = (uv - 0.5) * 2.0;
    col *= 1.0 - 0.35 * dot(vq, vq) * 0.5;
    col += (fract(sin(dot(uv * res, vec2(12.9898, 78.233)) + fract(t) * 7.0) * 43758.5453) - 0.5) * 0.008;
    fragColor = vec4(max(col, 0.0), 1.0) * qt_Opacity;
}
