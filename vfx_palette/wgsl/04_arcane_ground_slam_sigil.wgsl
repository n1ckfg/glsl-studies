// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-vfx_palette-lib-04-arcane-ground-slam-sigil
// Arcane ground slam sigil: a shimmering gold fwidth-antialiased floor sigil
// over a wet tiled obsidian arena, radial glowing cracks, a cluster of
// refractive cobalt-cyan quartz crystals, a cyan lightning arc and golden
// drifting rune motes.
// Ported from vfx_palette/lib/04_arcane_ground_slam_sigil.glsl. The GLSL study
// only used uResolution/uTime/uOpen/uLightMode/uCamMode; the standard Uniforms
// block maps them to u.res/u.time/u.open/u.light_mode/u.cam_mode.

struct Uniforms {
    res: vec2f,
    time: f32,
    open: f32,
    light_mode: i32,
    cam_mode: i32,
    _pad0: i32,
    _pad1: i32,
};
@group(0) @binding(0) var<uniform> u: Uniforms;

// Unified arcane palette (locked).
const COL_OBSIDIAN: vec3f = vec3f(0.03, 0.05, 0.12);
const COL_COBALT: vec3f = vec3f(0.08, 0.32, 0.98);
const COL_CYAN: vec3f = vec3f(0.10, 0.85, 1.00);
const COL_GOLD: vec3f = vec3f(1.00, 0.68, 0.18);
const COL_WHITE_GOLD: vec3f = vec3f(1.00, 0.96, 0.86);

const PI: f32 = 3.14159265359;
const TAU: f32 = 6.28318530718;

// ============================================================================
// Math & noise utilities
// ============================================================================
fn rot2(a: f32) -> mat2x2f {
    let c = cos(a);
    let s = sin(a);
    return mat2x2f(c, -s, s, c);
}

fn hash12(p: vec2f) -> f32 {
    var p3 = fract(vec3f(p.xyx) * 0.1031);
    p3 = p3 + vec3f(dot(p3, p3.yzx + 33.33));
    return fract((p3.x + p3.y) * p3.z);
}

fn hash13(p3_in: vec3f) -> f32 {
    var p3 = fract(p3_in * 0.1031);
    p3 = p3 + vec3f(dot(p3, p3.zyx + 31.32));
    return fract((p3.x + p3.y) * p3.z);
}

fn vnoise2(p: vec2f) -> f32 {
    let i = floor(p);
    let f = fract(p);
    let u = f * f * (3.0 - 2.0 * f);
    return mix(
        mix(hash12(i + vec2f(0.0, 0.0)), hash12(i + vec2f(1.0, 0.0)), u.x),
        mix(hash12(i + vec2f(0.0, 1.0)), hash12(i + vec2f(1.0, 1.0)), u.x),
        u.y
    );
}

fn fbm2(p_in: vec2f) -> f32 {
    var v = 0.0;
    var a = 0.5;
    let m = mat2x2f(0.80, -0.60, 0.60, 0.80);
    var p = p_in;
    for (var i: i32 = 0; i < 4; i = i + 1) {
        v = v + a * vnoise2(p);
        p = m * p * 2.03 + vec2f(13.7, 7.3);
        a = a * 0.5;
    }
    return v;
}

fn vnoise3(p: vec3f) -> f32 {
    let i = floor(p);
    let f = fract(p);
    let u = f * f * (3.0 - 2.0 * f);
    let n000 = hash13(i + vec3f(0.0, 0.0, 0.0));
    let n100 = hash13(i + vec3f(1.0, 0.0, 0.0));
    let n010 = hash13(i + vec3f(0.0, 1.0, 0.0));
    let n110 = hash13(i + vec3f(1.0, 1.0, 0.0));
    let n001 = hash13(i + vec3f(0.0, 0.0, 1.0));
    let n101 = hash13(i + vec3f(1.0, 0.0, 1.0));
    let n011 = hash13(i + vec3f(0.0, 1.0, 1.0));
    let n111 = hash13(i + vec3f(1.0, 1.0, 1.0));
    return mix(
        mix(mix(n000, n100, u.x), mix(n010, n110, u.x), u.y),
        mix(mix(n001, n101, u.x), mix(n011, n111, u.x), u.y),
        u.z
    );
}

// ============================================================================
// 2D distance primitives for runes & sigil
// ============================================================================
fn sdSeg2(p: vec2f, a: vec2f, b: vec2f) -> f32 {
    let pa = p - a;
    let ba = b - a;
    let h = clamp(dot(pa, ba) / max(dot(ba, ba), 1e-6), 0.0, 1.0);
    return length(pa - ba * h);
}

fn sdEqTri2(p_in: vec2f, r: f32) -> f32 {
    let k = 1.7320508;
    var p = p_in;
    p.x = abs(p.x) - r;
    p.y = p.y + r / k;
    if (p.x + k * p.y > 0.0) { p = vec2f(p.x - k * p.y, -k * p.x - p.y) * 0.5; }
    p.x = p.x - clamp(p.x, -2.0 * r, 0.0);
    return -length(p) * sign(p.y);
}

// Procedural geometric rune in local box [-0.5, 0.5]^2.
fn sdArcaneRune(p: vec2f, id: i32) -> f32 {
    var d = 1e5;
    let m = id % 12;
    if (m == 0) {
        // Hourglass / Dagaz.
        d = min(d, sdSeg2(p, vec2f(-0.32, -0.35), vec2f(0.32, 0.35)));
        d = min(d, sdSeg2(p, vec2f(-0.32, 0.35), vec2f(0.32, -0.35)));
        d = min(d, sdSeg2(p, vec2f(-0.32, -0.35), vec2f(0.32, -0.35)));
        d = min(d, sdSeg2(p, vec2f(-0.32, 0.35), vec2f(0.32, 0.35)));
    } else if (m == 1) {
        // Solar circle with center dot & bars.
        d = min(d, abs(length(p) - 0.28));
        d = min(d, length(p) - 0.05);
        d = min(d, sdSeg2(p, vec2f(-0.38, 0.0), vec2f(-0.28, 0.0)));
        d = min(d, sdSeg2(p, vec2f(0.28, 0.0), vec2f(0.38, 0.0)));
    } else if (m == 2) {
        // Othala-like diamond with legs.
        let q = vec2f(abs(p.x), p.y);
        d = min(d, sdSeg2(q, vec2f(0.0, 0.36), vec2f(0.28, 0.06)));
        d = min(d, sdSeg2(q, vec2f(0.28, 0.06), vec2f(0.0, -0.18)));
        d = min(d, sdSeg2(q, vec2f(0.0, -0.18), vec2f(0.30, -0.36)));
    } else if (m == 3) {
        // Arcane A / compass glyph.
        let q = vec2f(abs(p.x), p.y);
        d = min(d, sdSeg2(q, vec2f(0.0, 0.36), vec2f(0.30, -0.36)));
        d = min(d, sdSeg2(p, vec2f(-0.22, -0.06), vec2f(0.22, -0.06)));
        d = min(d, sdSeg2(p, vec2f(-0.18, 0.22), vec2f(0.18, 0.22)));
    } else if (m == 4) {
        // K-rune / Kenaz twin.
        d = min(d, sdSeg2(p, vec2f(-0.22, -0.36), vec2f(-0.22, 0.36)));
        d = min(d, sdSeg2(p, vec2f(-0.22, 0.02), vec2f(0.28, 0.34)));
        d = min(d, sdSeg2(p, vec2f(-0.22, -0.02), vec2f(0.28, -0.34)));
        d = min(d, sdSeg2(p, vec2f(0.06, -0.16), vec2f(0.32, 0.0)));
    } else if (m == 5) {
        // Berkano / B-sigil.
        d = min(d, sdSeg2(p, vec2f(-0.24, -0.36), vec2f(-0.24, 0.36)));
        d = min(d, sdSeg2(p, vec2f(-0.24, 0.36), vec2f(0.22, 0.18)));
        d = min(d, sdSeg2(p, vec2f(0.22, 0.18), vec2f(-0.24, 0.0)));
        d = min(d, sdSeg2(p, vec2f(-0.24, 0.0), vec2f(0.26, -0.18)));
        d = min(d, sdSeg2(p, vec2f(0.26, -0.18), vec2f(-0.24, -0.36)));
    } else if (m == 6) {
        // Algiz / trident star.
        let q = vec2f(abs(p.x), p.y);
        d = min(d, sdSeg2(p, vec2f(0.0, -0.36), vec2f(0.0, 0.36)));
        d = min(d, sdSeg2(q, vec2f(0.0, 0.02), vec2f(0.30, 0.34)));
        d = min(d, sdSeg2(q, vec2f(0.0, -0.12), vec2f(0.24, -0.34)));
    } else if (m == 7) {
        // Ansuz / twin chevron staff.
        d = min(d, sdSeg2(p, vec2f(-0.22, -0.36), vec2f(-0.22, 0.36)));
        d = min(d, sdSeg2(p, vec2f(-0.22, 0.36), vec2f(0.28, 0.10)));
        d = min(d, sdSeg2(p, vec2f(-0.22, 0.06), vec2f(0.28, -0.20)));
        d = min(d, sdSeg2(p, vec2f(-0.34, -0.36), vec2f(0.08, -0.36)));
    } else if (m == 8) {
        // Wheel / 6-spoke rune.
        d = min(d, abs(length(p) - 0.30));
        d = min(d, sdSeg2(p, vec2f(-0.30, 0.0), vec2f(0.30, 0.0)));
        d = min(d, sdSeg2(p, vec2f(-0.15, -0.26), vec2f(0.15, 0.26)));
        d = min(d, sdSeg2(p, vec2f(-0.15, 0.26), vec2f(0.15, -0.26)));
    } else if (m == 9) {
        // Gate / Pi pillars.
        d = min(d, sdSeg2(p, vec2f(-0.34, 0.32), vec2f(0.34, 0.32)));
        d = min(d, sdSeg2(p, vec2f(-0.18, 0.32), vec2f(-0.18, -0.36)));
        d = min(d, sdSeg2(p, vec2f(0.18, 0.32), vec2f(0.18, -0.36)));
        d = min(d, sdSeg2(p, vec2f(-0.34, -0.36), vec2f(0.34, -0.36)));
    } else if (m == 10) {
        // Crossed twin spear.
        d = min(d, sdSeg2(p, vec2f(-0.30, -0.34), vec2f(0.30, 0.34)));
        d = min(d, sdSeg2(p, vec2f(-0.30, 0.34), vec2f(0.30, -0.34)));
        d = min(d, sdSeg2(p, vec2f(-0.34, 0.0), vec2f(0.34, 0.0)));
    } else {
        // Crescent & staff.
        d = min(d, sdSeg2(p, vec2f(0.0, -0.36), vec2f(0.0, 0.36)));
        d = min(d, abs(length(p - vec2f(0.0, 0.14)) - 0.20));
        d = min(d, sdSeg2(p, vec2f(-0.28, -0.18), vec2f(0.28, -0.18)));
    }
    return d;
}

// ============================================================================
// Radial ground-slam crack field (world XZ)
// ============================================================================
// Returns vec2(crackDepth 0..1, crackGlow 0..1).
fn evalFloorCracks(xz: vec2f, openAmt: f32) -> vec2f {
    let r = length(xz);
    let ang = atan2(xz.y, xz.x);

    // 6 main irregular radial fracture angles matching reference.
    var angles = array<f32, 6>(-2.85, -1.92, -0.78, 0.12, 1.28, 2.35);

    var minDist = 1e5;
    var crackMask = 0.0;
    let maxReach = mix(1.55, 2.25, openAmt);

    for (var i: i32 = 0; i < 6; i = i + 1) {
        let a0 = angles[i];
        // Jagged domain-warped deviation along radius.
        let jig = (vnoise2(vec2f(r * 4.5 + f32(i) * 7.1, f32(i) * 3.7)) - 0.5) * 0.28
                + (vnoise2(vec2f(r * 11.0 + f32(i) * 2.3, 1.9)) - 0.5) * 0.10;
        let daX = ang - a0 + jig * smoothstep(0.15, 0.9, r) + PI;
        let da = daX - TAU * floor(daX / TAU) - PI;
        let arcD = abs(da) * max(r, 0.12);

        // Taper crack width from center outward.
        let reach = maxReach * (0.78 + 0.28 * fract(sin(f32(i) * 19.3) * 43758.5));
        let taper = smoothstep(reach, 0.18, r);
        let w = (0.042 * taper + 0.006) * mix(0.85, 1.15, openAmt);

        let c = smoothstep(w, w * 0.15, arcD) * smoothstep(reach, reach - 0.25, r);
        crackMask = max(crackMask, c);
        minDist = min(minDist, arcD / max(w, 0.004));
    }

    // Central shattered crater pit.
    let crater = smoothstep(0.54, 0.24, r + (vnoise2(xz * 6.5) - 0.5) * 0.14);
    crackMask = max(crackMask, crater);

    // Arcane cyan energy seeping along crack edges.
    var edgeGlow = smoothstep(2.4, 0.35, minDist) * smoothstep(maxReach, 0.15, r);
    edgeGlow = max(edgeGlow, smoothstep(0.68, 0.18, r));

    return vec2f(clamp(crackMask, 0.0, 1.0), clamp(edgeGlow, 0.0, 1.0));
}

// ============================================================================
// Crisp fwidth-antialiased golden floor sigil
// ============================================================================
// Returns vec2(crispLine 0..1, softBloom 0..1).
fn evalFloorSigil(xz: vec2f, tLoop: f32, openAmt: f32) -> vec2f {
    let r = length(xz);
    let ang = atan2(xz.y, xz.x);

    // Filter width for crisp AA at grazing perspective angles.
    let fw = max(length(fwidth(xz)) * 1.15, 0.0025);

    // Concentric rings.
    let dRingOuter1 = abs(r - 1.50) - 0.022;
    let dRingOuter2 = abs(r - 1.43) - 0.007;
    let dRingInner1 = abs(r - 1.11) - 0.016;
    let dRingInner2 = abs(r - 1.05) - 0.006;
    let dRingCore = abs(r - 0.62) - 0.011;

    // 12-sector rune ring between r = 1.11 and r = 1.43.
    var dRunes = 1e5;
    var dDividers = 1e5;
    if (r > 1.04 && r < 1.54) {
        let secAng = TAU / 12.0;
        let aRot = ang + 0.15;
        let idF = floor((aRot + PI) / secAng);
        let id = i32(idF - 12.0 * floor(idF / 12.0));
        let localA = ((aRot + PI) - secAng * floor((aRot + PI) / secAng)) - 0.5 * secAng;

        // Radial divider bars between sectors.
        let divA = abs(abs(localA) - 0.5 * secAng) * r;
        let divR = max(1.12 - r, r - 1.42);
        dDividers = max(divA - 0.008, divR);

        // Local rune coordinates mapped cleanly onto the annulus.
        let runeUV = vec2f(localA * 1.27 / 0.44, (r - 1.27) / 0.24);
        if (abs(runeUV.x) < 0.62 && abs(runeUV.y) < 0.62) {
            dRunes = (sdArcaneRune(runeUV, id) - 0.036) * 0.24;
        }
    }

    // Hexagram (Star of David: two opposing equilateral triangles) inside r = 1.05.
    let pStar = rot2(0.22) * xz;
    let tri1 = abs(sdEqTri2(pStar, 0.90)) - 0.013;
    let tri2 = abs(sdEqTri2(-pStar, 0.90)) - 0.013;
    let tri1In = abs(sdEqTri2(pStar, 0.78)) - 0.006;
    let tri2In = abs(sdEqTri2(-pStar, 0.78)) - 0.006;
    let dHex = min(min(tri1, tri2), min(tri1In, tri2In));

    // Combine all geometric line distances.
    var dSigil = min(dRingOuter1, dRingOuter2);
    dSigil = min(dSigil, min(dRingInner1, dRingInner2));
    dSigil = min(dSigil, dRingCore);
    dSigil = min(dSigil, min(dDividers, dRunes));
    dSigil = min(dSigil, dHex);

    // Crisp fwidth-antialiased core.
    let crisp = 1.0 - smoothstep(-fw * 0.5, fw * 1.25, dSigil);

    // Subtle traveling energy pulse around the ring & radial breathing (3s loop).
    let pulse = 0.86 + 0.14 * sin(tLoop + r * 3.5);
    let ringShimmer = 0.92 + 0.08 * sin(ang * 6.0 - tLoop * 2.0);

    // Soft bloom halo around lines.
    var bloom = exp(-max(dSigil, 0.0) * 14.0) * 0.65
              + exp(-max(dSigil, 0.0) * 4.5) * 0.22;
    bloom = bloom * smoothstep(2.2, 1.35, r);

    // Slightly modulate sigil where deep cracks break it.
    let intensity = mix(0.85, 1.22, openAmt) * pulse * ringShimmer;
    return vec2f(crisp * intensity, bloom * intensity);
}

// ============================================================================
// 3D hexagonal double-terminated crystal primitive
// ============================================================================
// Sharp hexagonal quartz prism with pointed pyramidal top & bottom tips.
fn sdHexCrystal(p: vec3f, rad: f32, halfBody: f32, tipLen: f32) -> f32 {
    // Hexagonal radial distance in XZ.
    let q = abs(p.xz);
    let hexR = max(q.x * 0.8660254 + q.y * 0.5, q.y);

    // Taper radius linearly to 0 along the tips above/below halfBody.
    let ay = abs(p.y);
    let t = clamp((ay - halfBody) / max(tipLen, 0.001), 0.0, 1.0);
    let localRad = rad * (1.0 - t);

    // Compensate distance for pyramid slope.
    let slope = rad / max(tipLen, 0.001);
    let dSide = (hexR - localRad) / sqrt(1.0 + slope * slope * step(halfBody, ay));
    let dCap = ay - (halfBody + tipLen);

    // Subtle crisp bevel (0.004) for specular edge highlights.
    return max(dSide, dCap) - 0.003;
}

// Transform point into crystal local space.
fn xformCrystal(p_in: vec3f, pos: vec3f, yaw: f32, pitch: f32, roll: f32) -> vec3f {
    var p = p_in - pos;
    let rx = rot2(-yaw) * p.xz;
    p = vec3f(rx.x, p.y, rx.y);
    p = vec3f(p.x, rot2(-pitch) * p.yz);
    p = vec3f(rot2(-roll) * p.xy, p.z);
    return p;
}

// ============================================================================
// Scene SDF: crystals (ID = 2.0) and floor (ID = 1.0)
// ============================================================================
// Returns vec2(dist, matId) where matId: 1.0 = floor, 2.0..12.0 = crystal index.
fn mapCrystals(p: vec3f, tLoop: f32, openAmt: f32) -> vec2f {
    let erupt = mix(0.72, 1.18, openAmt);
    let bob = sin(tLoop) * 0.065;
    let bob2 = sin(tLoop + 2.1) * 0.055;
    let bob3 = cos(tLoop + 0.8) * 0.050;

    var res = vec2f(1e5, 0.0);

    // 1. Hero floating central top crystal (iconic vertical double-terminated spire).
    {
        let cp = vec3f(0.02, 1.24 * erupt + 0.20 + bob, -0.02);
        let q = xformCrystal(p, cp, 0.35 + 0.08 * sin(tLoop), 0.03, -0.02);
        let d = sdHexCrystal(q, 0.148, 0.28 * erupt, 0.20);
        if (d < res.x) { res = vec2f(d, 2.0); }
    }

    // 2. Main erupting right-center spire (tall, leaning slightly right/forward).
    {
        let cp = vec3f(0.20, 0.56 * erupt, 0.05);
        let q = xformCrystal(p, cp, -0.45, -0.14, -0.22);
        let d = sdHexCrystal(q, 0.135, 0.44 * erupt, 0.20);
        if (d < res.x) { res = vec2f(d, 3.0); }
    }

    // 3. Secondary erupting left-center spire (leaning left).
    {
        let cp = vec3f(-0.22, 0.40 * erupt, 0.10);
        let q = xformCrystal(p, cp, 0.65, 0.08, 0.30);
        let d = sdHexCrystal(q, 0.105, 0.30 * erupt, 0.16);
        if (d < res.x) { res = vec2f(d, 4.0); }
    }

    // 4. Back-center support spire.
    {
        let cp = vec3f(-0.04, 0.34 * erupt, -0.22);
        let q = xformCrystal(p, cp, 1.10, -0.24, 0.08);
        let d = sdHexCrystal(q, 0.095, 0.24 * erupt, 0.14);
        if (d < res.x) { res = vec2f(d, 5.0); }
    }

    // 5. Front-right low spire.
    {
        let cp = vec3f(0.32, 0.26 * erupt, 0.22);
        let q = xformCrystal(p, cp, -0.90, 0.22, -0.46);
        let d = sdHexCrystal(q, 0.078, 0.20 * erupt, 0.12);
        if (d < res.x) { res = vec2f(d, 6.0); }
    }

    // 6. Front-left low shard.
    {
        let cp = vec3f(-0.36, 0.24 * erupt, 0.24);
        let q = xformCrystal(p, cp, 0.25, 0.26, 0.56);
        let d = sdHexCrystal(q, 0.068, 0.17 * erupt, 0.11);
        if (d < res.x) { res = vec2f(d, 7.0); }
    }

    // 7. Levitating large left outer shard (dramatic diagonal float).
    {
        let cp = vec3f(-0.98 - 0.10 * openAmt, 0.96 + 0.18 * openAmt + bob2, 0.28);
        let q = xformCrystal(p, cp, 0.40, 0.18, 0.62 + 0.05 * sin(tLoop));
        let d = sdHexCrystal(q, 0.085, 0.22, 0.15);
        if (d < res.x) { res = vec2f(d, 8.0); }
    }

    // 8. Levitating upper-right shard.
    {
        let cp = vec3f(0.56 + 0.08 * openAmt, 1.24 + 0.22 * openAmt + bob3, -0.22);
        let q = xformCrystal(p, cp, -0.60, -0.10, -0.24);
        let d = sdHexCrystal(q, 0.062, 0.15, 0.11);
        if (d < res.x) { res = vec2f(d, 9.0); }
    }

    // 9. Levitating mid-right diagonal shard.
    {
        let cp = vec3f(0.68 + 0.08 * openAmt, 0.48 + 0.12 * openAmt - bob2 * 0.7, 0.18);
        let q = xformCrystal(p, cp, -0.35, 0.12, -0.68);
        let d = sdHexCrystal(q, 0.055, 0.14, 0.10);
        if (d < res.x) { res = vec2f(d, 10.0); }
    }

    // 10. Small floating inner-left shard.
    {
        let cp = vec3f(-0.56, 0.58 + 0.14 * openAmt + bob3 * 0.8, 0.34);
        let q = xformCrystal(p, cp, 0.85, 0.15, 0.48);
        let d = sdHexCrystal(q, 0.042, 0.09, 0.07);
        if (d < res.x) { res = vec2f(d, 11.0); }
    }

    // 11. Tiny floating upper-left shard.
    {
        let cp = vec3f(-0.22, 0.94 + 0.16 * openAmt - bob * 0.8, 0.08);
        let q = xformCrystal(p, cp, 0.20, -0.10, 0.18);
        let d = sdHexCrystal(q, 0.036, 0.08, 0.06);
        if (d < res.x) { res = vec2f(d, 12.0); }
    }

    return res;
}

// Floor height displacement (tiled seams + radial cracks).
fn floorDisplacement(xz: vec2f, openAmt: f32) -> f32 {
    let tp = rot2(0.46) * xz * 0.82;
    let f = abs(fract(tp) - 0.5);
    let grout = smoothstep(0.475, 0.495, max(f.x, f.y));
    let cracks = evalFloorCracks(xz, openAmt);
    let micro = (vnoise2(xz * 12.0) - 0.5) * 0.004;
    return -grout * 0.018 - cracks.x * 0.055 + micro;
}

fn mapScene(p: vec3f, tLoop: f32, openAmt: f32) -> vec2f {
    let dFloor = p.y - floorDisplacement(p.xz, openAmt);
    var res = vec2f(dFloor, 1.0);

    // Bounding sphere cull for crystal cluster.
    if (length(p - vec3f(0.0, 0.95, 0.0)) < 2.4) {
        let dc = mapCrystals(p, tLoop, openAmt);
        if (dc.x < res.x) { res = dc; }
    }
    return res;
}

// Unit-weight tetrahedron normals (strictly matching QA contract).
fn calcNormal(p: vec3f, tLoop: f32, openAmt: f32) -> vec3f {
    let h = 0.0018;
    let k = vec2f(1.0, -1.0);
    return normalize(
        k.xyy * mapScene(p + k.xyy * h, tLoop, openAmt).x +
        k.yyx * mapScene(p + k.yyx * h, tLoop, openAmt).x +
        k.yxy * mapScene(p + k.yxy * h, tLoop, openAmt).x +
        k.xxx * mapScene(p + k.xxx * h, tLoop, openAmt).x
    );
}

fn calcCrystalNormal(p: vec3f, tLoop: f32, openAmt: f32) -> vec3f {
    let h = 0.0015;
    let k = vec2f(1.0, -1.0);
    return normalize(
        k.xyy * mapCrystals(p + k.xyy * h, tLoop, openAmt).x +
        k.yyx * mapCrystals(p + k.yyx * h, tLoop, openAmt).x +
        k.yxy * mapCrystals(p + k.yxy * h, tLoop, openAmt).x +
        k.xxx * mapCrystals(p + k.xxx * h, tLoop, openAmt).x
    );
}

// ============================================================================
// Soft shadows & AO
// ============================================================================
fn calcShadow(ro: vec3f, rd: vec3f, tmin: f32, tmax: f32, tLoop: f32, openAmt: f32) -> f32 {
    var res = 1.0;
    var t = tmin;
    for (var i: i32 = 0; i < 24; i = i + 1) {
        let h = mapScene(ro + rd * t, tLoop, openAmt).x;
        res = min(res, 8.0 * h / max(t, 0.001));
        t = t + clamp(h, 0.03, 0.25);
        if (res < 0.01 || t > tmax) { break; }
    }
    return clamp(res, 0.0, 1.0);
}

fn calcAO(pos: vec3f, nor: vec3f, tLoop: f32, openAmt: f32) -> f32 {
    var occ = 0.0;
    var sca = 1.0;
    for (var i: i32 = 0; i < 4; i = i + 1) {
        let h = 0.03 + 0.09 * f32(i);
        let d = mapScene(pos + h * nor, tLoop, openAmt).x;
        occ = occ + (h - d) * sca;
        sca = sca * 0.65;
    }
    return clamp(1.0 - 2.2 * occ, 0.15, 1.0);
}

// ============================================================================
// Environment studio skylight (for wet floor & crystal reflections)
// ============================================================================
fn sampleEnv(rd: vec3f, lightMode: i32) -> vec3f {
    let up = clamp(rd.y, 0.0, 1.0);
    if (lightMode == 1) {
        // Pure neutral studio sky dome.
        return mix(vec3f(0.18), vec3f(0.58), pow(up, 0.65));
    }
    var sky = mix(COL_OBSIDIAN * 0.28, vec3f(0.05, 0.09, 0.18), pow(up, 0.60));
    // Crisp overhead studio softbox reflections (gives wet floor realistic high-contrast sheen).
    let box1 = smoothstep(0.68, 0.95, dot(rd, normalize(vec3f(-0.35, 0.78, -0.52))));
    let box2 = smoothstep(0.72, 0.96, dot(rd, normalize(vec3f(0.55, 0.65, -0.45))));
    sky = sky + vec3f(0.24, 0.36, 0.56) * box1 * 0.65;
    sky = sky + vec3f(0.18, 0.28, 0.48) * box2 * 0.45;
    if (lightMode == 2) {
        let graze = smoothstep(0.78, 0.98, dot(rd, normalize(vec3f(0.85, 0.18, -0.45))));
        sky = sky + COL_WHITE_GOLD * graze * 0.95;
    } else if (lightMode == 3) {
        let rim = smoothstep(0.70, 0.97, dot(rd, normalize(vec3f(0.0, 0.32, -0.94))));
        sky = sky + mix(COL_CYAN, COL_WHITE_GOLD, 0.45) * rim * 1.1;
    }
    return sky;
}

// ============================================================================
// Volumetric arcane lightning arc + floating golden rune motes
// ============================================================================
// Distance from ray (ro, rd) to 3D point p; returns vec2(distance, tRay).
fn rayPointDist(ro: vec3f, rd: vec3f, p: vec3f) -> vec2f {
    let v = p - ro;
    let tRay = max(dot(v, rd), 0.0);
    return vec2f(length(ro + rd * tRay - p), tRay);
}

// Evaluate crackling cyan lightning arc from epicenter to floating hero crystal.
fn evalLightningArc(ro: vec3f, rd: vec3f, maxT: f32, tLoop: f32, openAmt: f32) -> vec3f {
    let erupt = mix(0.72, 1.18, openAmt);
    let yTop = 1.24 * erupt + 0.20 + sin(tLoop) * 0.065 - 0.28 * erupt - 0.14;
    var minD = 1e5;

    // 10 jagged segments from (0, 0.12, 0) up to floating crystal tip.
    var prevP = vec3f(0.0, 0.10, 0.0);
    let flicker = floor(tLoop * 6.0 / TAU * 4.0);
    for (var i: i32 = 1; i <= 10; i = i + 1) {
        let fi = f32(i) / 10.0;
        let env = sin(fi * PI);
        let jx = (sin(fi * 17.0 + tLoop * 3.0 + flicker * 1.7) * 0.075
                + cos(fi * 31.0 - tLoop * 2.0) * 0.035) * env;
        let jz = (cos(fi * 19.0 - tLoop * 3.0 + flicker * 2.3) * 0.065) * env;
        let curP = vec3f(0.02 * fi + jx, mix(0.10, yTop, fi), -0.02 * fi + jz);

        // Closest approach between ray and segment [prevP, curP].
        let u = rd;
        let v = curP - prevP;
        let w = ro - prevP;
        let a = dot(u, u);
        let b = dot(u, v);
        let c = dot(v, v);
        let d = dot(u, w);
        let e = dot(v, w);
        let denom = max(a * c - b * b, 1e-6);
        let sc = clamp((b * e - c * d) / denom, 0.0, maxT);
        let tc = clamp((a * e - b * d) / denom, 0.0, 1.0);
        // Re-project sc onto ray for exact distance.
        let segPt = prevP + v * tc;
        let rayT = clamp(dot(segPt - ro, rd), 0.0, maxT);
        let dist = length(ro + rd * rayT - segPt);
        minD = min(minD, dist);
        prevP = curP;
    }

    let core = exp(-minD * 95.0);
    let glow = exp(-minD * 22.0) * 0.45;
    let pulse = 0.78 + 0.22 * sin(tLoop * 4.0);
    return (COL_WHITE_GOLD * core * 1.6 + COL_CYAN * glow * 1.3) * pulse * mix(0.7, 1.25, openAmt);
}

// Evaluate swirling golden motes & tiny levitating rune sparkles.
fn evalGoldenMotes(ro: vec3f, rd: vec3f, maxT: f32, tLoop: f32, openAmt: f32) -> vec3f {
    var acc = vec3f(0.0);

    // 22 swirling golden motes along an ascending spiral arc.
    for (var i: i32 = 0; i < 22; i = i + 1) {
        let fi = f32(i) / 22.0;
        let phase = fract(fi + tLoop / TAU * 0.25);
        let ang = phase * TAU * 1.15 + 1.65 + sin(f32(i) * 3.1) * 0.35;
        let rad = mix(1.48, 0.78, phase) + sin(f32(i) * 5.7 + tLoop) * 0.18;
        let y = mix(0.12, 2.25, phase) + cos(f32(i) * 4.3 + tLoop) * 0.08;
        let mp = vec3f(cos(ang) * rad, y, sin(ang) * rad);

        let rp = rayPointDist(ro, rd, mp);
        let tRay = rp.y;
        let dist = rp.x;
        if (tRay > 0.2 && tRay < maxT) {
            let fade = sin(phase * PI);
            let twinkle = 0.65 + 0.35 * sin(tLoop * 2.0 + f32(i) * 2.7);
            let sz = select(0.011, 0.022, (i % 4) == 0);
            let g = exp(-dist / sz);

            // Every 4th mote gets a crisp 4-point star / mini-rune silhouette.
            if ((i % 4) == 0 && dist < 0.14) {
                let right = normalize(cross(vec3f(0.0, 1.0, 0.0), rd));
                let up = cross(rd, right);
                let rel = (ro + rd * tRay) - mp;
                let uv = vec2f(dot(rel, right), dot(rel, up)) / 0.065;
                // 4-point star diamond.
                let auv = abs(uv);
                let starD = abs(pow(auv.x + 0.01, 0.6) + pow(auv.y + 0.01, 0.6) - 0.85);
                let runeLine = smoothstep(0.16, 0.03, starD) * smoothstep(1.2, 0.5, length(uv));
                acc = acc + COL_GOLD * runeLine * fade * twinkle * 1.35;
            }

            acc = acc + mix(COL_GOLD, COL_WHITE_GOLD, g * 0.6) * g * fade * twinkle * 0.95;
        }
    }

    // Incandescent epicenter volumetric bloom (where crystals erupt from floor).
    let corePos = vec3f(0.0, 0.14, 0.0);
    let rc = rayPointDist(ro, rd, corePos);
    let tCore = rc.y;
    let dCore = rc.x;
    if (tCore > 0.1 && tCore < maxT + 0.35) {
        let bloomCore = exp(-dCore * 5.8) * 0.82 + exp(-dCore * 2.4) * 0.14;
        let pulse = 0.92 + 0.08 * sin(tLoop * 2.0);
        acc = acc + mix(COL_CYAN, COL_WHITE_GOLD, exp(-dCore * 6.5)) * bloomCore * pulse * mix(0.72, 1.20, openAmt);
    }

    return acc;
}

// ============================================================================
// Shading: wet tiled obsidian floor + sigil + reflections
// ============================================================================
fn shadeFloor(pos: vec3f, nor: vec3f, rd: vec3f, tLoop: f32, openAmt: f32, lightMode: i32) -> vec3f {
    // Tiled obsidian coordinates.
    let tp = rot2(0.46) * pos.xz * 0.82;
    let tileId = floor(tp);
    let f = abs(fract(tp) - 0.5);
    let grout = smoothstep(0.472, 0.494, max(f.x, f.y));

    // Per-tile subtle tonal variation + multi-scale wet puddle mask.
    let tileVar = 0.88 + 0.24 * hash12(tileId);
    let puddleNoise = fbm2(pos.xz * 1.35 + vec2f(2.4, -1.7));
    let microNoise = vnoise2(pos.xz * 18.0);
    let wetness = smoothstep(0.36, 0.64, puddleNoise) * (1.0 - grout);
    let rough = mix(0.34, 0.06, wetness) + microNoise * 0.04;

    // Perturb normal slightly for matte stone grain; keep puddles mirror-smooth.
    let nMicro = normalize(nor + vec3f(
        vnoise2(pos.xz * 26.0) - 0.5,
        0.0,
        vnoise2(pos.xz * 26.0 + 19.3) - 0.5
    ) * mix(0.07, 0.008, wetness));

    // Radial cracks & golden floor sigil.
    let cracks = evalFloorCracks(pos.xz, openAmt);
    let sigil = evalFloorSigil(pos.xz, tLoop, openAmt);

    // Shadows & AO.
    let keyDir = select(
        select(
            normalize(vec3f(-0.45, 0.72, -0.52)),
            normalize(vec3f(0.05, 0.34, -0.94)),
            lightMode == 3
        ),
        normalize(vec3f(0.86, 0.16, -0.48)),
        lightMode == 2
    );
    let sh = calcShadow(pos + nMicro * 0.012, keyDir, 0.04, 4.5, tLoop, openAmt);
    let ao = calcAO(pos, nMicro, tLoop, openAmt);

    // Base albedo.
    let albedo = select(
        COL_OBSIDIAN * tileVar * (1.0 - 0.55 * grout) * (1.0 - 0.65 * cracks.x),
        vec3f(0.28) * tileVar * (1.0 - 0.45 * grout) * (1.0 - 0.55 * cracks.x),
        lightMode == 1
    );

    // Direct studio key + fill.
    let V = -rd;
    let H = normalize(keyDir + V);
    let NdotL = max(dot(nMicro, keyDir), 0.0);
    let NdotV = max(dot(nMicro, V), 0.001);
    let fres = 0.04 + 0.96 * pow(1.0 - NdotV, 5.0);
    let specPow = mix(24.0, 220.0, 1.0 - rough);
    let spec = pow(max(dot(nMicro, H), 0.0), specPow) * (specPow + 8.0) * 0.025;

    let keyCol = select(
        select(
            select(
                vec3f(0.32, 0.44, 0.68),
                vec3f(0.60, 0.80, 1.10),
                lightMode == 3
            ),
            vec3f(1.10, 1.00, 0.92),
            lightMode == 2
        ),
        vec3f(1.15),
        lightMode == 1
    );

    var col = albedo * ((select(0.10, 0.26, lightMode == 1)) * ao + NdotL * sh * keyCol);
    col = col + keyCol * spec * sh * mix(0.18, 0.95, wetness);

    // Environment reflection in wet puddles.
    let reflDir = reflect(rd, nMicro);
    let envRefl = sampleEnv(reflDir, lightMode);
    col = col + envRefl * fres * mix(0.12, 0.78, wetness) * ao;

    if (lightMode == 1) {
        // Pure neutral grayscale mode with emission muted: show subtle engraved
        // relief of the sigil without any color emission.
        col = col + vec3f(0.12) * sigil.x;
        let lum = dot(col, vec3f(0.299, 0.587, 0.114));
        return vec3f(lum);
    }

    // Wet reflection of the glowing crystal cluster on the obsidian floor.
    let rFloor = length(pos.xz);
    let crystalReflMask = smoothstep(2.6, 0.25, rFloor) * mix(0.14, 0.85, wetness);
    // Point-light bounce from incandescent epicenter.
    let toCore = vec3f(0.0, 0.28, 0.0) - pos;
    let dCore = length(toCore);
    let lCore = toCore / max(dCore, 0.001);
    let attCore = 1.0 / (1.0 + dCore * dCore * 2.1);
    let coreDiff = max(dot(nMicro, lCore), 0.0);
    let hCore = normalize(lCore + V);
    let coreSpec = pow(max(dot(nMicro, hCore), 0.0), mix(24.0, 160.0, wetness));
    let coreCol = mix(COL_CYAN, COL_WHITE_GOLD, exp(-dCore * 2.2));
    col = col + (albedo * coreDiff * 1.4 + coreCol * coreSpec * 0.48) * coreCol * attCore * mix(0.75, 1.25, openAmt);
    col = col + COL_COBALT * crystalReflMask * 0.16 * fres;

    // Arcane cyan energy glowing inside radial cracks.
    let crackEmiss = cracks.y * (0.45 + 0.55 * cracks.x) * mix(0.75, 1.30, openAmt);
    col = col + mix(COL_COBALT, COL_CYAN, cracks.x) * crackEmiss * 1.25;
    col = col + COL_WHITE_GOLD * exp(-rFloor * 5.2) * 0.88 * mix(0.7, 1.2, openAmt);

    // Rich warm amber-gold sigil ring emission + warm bounce on wet obsidian.
    let amberHalo = vec3f(1.00, 0.52, 0.06);
    let sigilCol = mix(COL_GOLD, COL_WHITE_GOLD, clamp(sigil.x * 0.28, 0.0, 1.0));
    col = col + sigilCol * sigil.x * 1.85;
    col = col + mix(amberHalo, COL_GOLD, 0.45) * sigil.y * (0.46 + 0.42 * wetness);

    // Subtle distance fog blending seamlessly into deep dark obsidian arena.
    let fog = 1.0 - exp(-rFloor * rFloor * 0.036);
    let fogCol = COL_OBSIDIAN * 0.22;
    col = mix(col, fogCol, clamp(fog, 0.0, 0.88));

    return col;
}

// ============================================================================
// Shading: 3D refractive cobalt-cyan arcane crystals
// ============================================================================
fn shadeCrystal(pos: vec3f, nor: vec3f, rd: vec3f, matId: f32, tLoop: f32, openAmt: f32, lightMode: i32) -> vec3f {
    let V = -rd;
    let NdotV = max(dot(nor, V), 0.001);
    let fres = 0.06 + 0.94 * pow(1.0 - NdotV, 4.0);

    let keyDir = select(
        select(
            normalize(vec3f(-0.45, 0.78, -0.45)),
            normalize(vec3f(0.05, 0.34, -0.94)),
            lightMode == 3
        ),
        normalize(vec3f(0.86, 0.16, -0.48)),
        lightMode == 2
    );
    let rimDir = normalize(vec3f(0.65, 0.35, -0.68));

    if (lightMode == 1) {
        // Pure neutral grayscale mode: crisp faceted quartz sculpture.
        let diff = max(dot(nor, keyDir), 0.0);
        let fill = max(dot(nor, normalize(vec3f(0.6, 0.3, 0.7))), 0.0);
        let H = normalize(keyDir + V);
        let spec = pow(max(dot(nor, H), 0.0), 96.0);
        let lum = 0.18 + 0.52 * diff + 0.16 * fill + 0.25 * fres + 0.45 * spec;
        return vec3f(lum);
    }

    // Internal refraction ray through the crystal (IOR ~ 1.54 quartz).
    // GLSL refract(rd, nor, eta) inlined; negative-k returns vec3(0) then reflects.
    let eta = 1.0 / 1.54;
    let cosi = dot(nor, rd);
    let k = 1.0 - eta * eta * (1.0 - cosi * cosi);
    var refrDir = vec3f(0.0);
    if (k >= 0.0) {
        refrDir = eta * rd - (eta * cosi + sqrt(k)) * nor;
    }
    if (dot(refrDir, refrDir) < 0.01) { refrDir = reflect(rd, nor); }

    // Estimate internal thickness via short step inside the crystal.
    let innerSample = -mapCrystals(pos + refrDir * 0.14, tLoop, openAmt).x;
    let thickness = clamp(innerSample * 4.5 + 0.22, 0.15, 1.0);

    // Internal volumetric galaxy / caustic / arcane filament inclusions.
    let pInt = pos * 5.5 + refrDir * 1.2 + vec3f(0.0, -tLoop * 0.08, 0.0);
    let neb1 = vnoise3(pInt);
    let neb2 = vnoise3(pInt * 2.3 + vec3f(4.1, 1.7, 8.2));
    let sparkle = pow(vnoise3(pos * 24.0 + refrDir * 2.0), 9.0) * 3.5;

    // Height-based internal gradient: blazing white-cyan near epicenter, deep cobalt-sapphire higher up.
    let hBase = clamp(1.0 - pos.y / (1.35 * mix(0.72, 1.18, openAmt)), 0.0, 1.0);
    let isHeroTop = select(0.0, 1.0, abs(matId - 2.0) < 0.2);

    // Beer-Lambert colored crystal interior (deep rich cobalt-indigo body with crisp cyan filaments).
    let deepIndigo = vec3f(0.02, 0.05, 0.24);
    let deepCol = mix(deepIndigo, COL_COBALT * 0.92, neb1);
    let midCol = mix(deepCol, COL_CYAN * 0.88, clamp(neb2 * 0.52 + hBase * 0.48, 0.0, 1.0));
    var interior = midCol * exp(-thickness * vec3f(2.35, 1.05, 0.22));

    // Incandescent base core glow propagating up into the crystal cluster.
    let coreGlow = exp(-length(pos - vec3f(0.0, 0.16, 0.0)) * 2.15) * mix(0.70, 1.22, openAmt);
    interior = interior + mix(COL_CYAN, COL_WHITE_GOLD, clamp(coreGlow * 0.75, 0.0, 1.0)) * coreGlow * 0.95;

    // Hero floating crystal gets a vivid internal cyan arcane energy core in its lower half.
    if (isHeroTop > 0.5) {
        let heroCore = exp(-abs(pos.y - (1.16 * mix(0.72, 1.18, openAmt))) * 3.8);
        interior = interior + COL_CYAN * heroCore * (0.45 + 0.55 * neb2) * 0.85;
    }

    // Internal micro-star glints.
    interior = interior + COL_WHITE_GOLD * sparkle * (0.45 + 0.55 * hBase);

    // Crisp planar facet reflections + razor sky/rim specular.
    let reflDir = reflect(rd, nor);
    let envRefl = sampleEnv(reflDir, lightMode);

    let Hkey = normalize(keyDir + V);
    let Hrim = normalize(rimDir + V);
    let specKey = pow(max(dot(nor, Hkey), 0.0), 180.0);
    let specRim = pow(max(dot(nor, Hrim), 0.0), 64.0);

    // Warm golden sigil bounce on downward-facing crystal facets.
    let downFacing = clamp(-nor.y * 0.65 + 0.35, 0.0, 1.0);
    let sigilNear = exp(-pos.y * 1.25) * smoothstep(2.1, 0.3, length(pos.xz));
    let goldBounce = COL_GOLD * downFacing * sigilNear * 0.42;

    // Combine deep translucent interior + crisp Fresnel facet reflections.
    var col = mix(interior, envRefl * 0.95 + COL_COBALT * 0.18, clamp(fres * 0.70, 0.04, 0.76));
    col = col + goldBounce;
    col = col + mix(COL_WHITE_GOLD, COL_CYAN, 0.25) * specKey * 1.75;
    col = col + COL_CYAN * specRim * 0.65;

    // Crisp bright Fresnel edge-rim.
    col = col + mix(COL_CYAN, COL_WHITE_GOLD, 0.35) * pow(1.0 - NdotV, 3.6) * 0.52;

    if (lightMode == 3) {
        // Backlit mode boosts translucent rim transmission.
        let back = pow(max(dot(rd, keyDir), 0.0), 3.0);
        col = col + mix(COL_CYAN, COL_WHITE_GOLD, 0.4) * back * 0.72;
    }

    return col;
}

// ============================================================================
// ACES filmic tone mapping
// ============================================================================
fn acesToneMap(x_in: vec3f) -> vec3f {
    let x = max(x_in, vec3f(0.0));
    let a = 2.51;
    let b = 0.03;
    let c = 2.43;
    let d = 0.59;
    let e = 0.14;
    return clamp((x * (a * x + b)) / (x * (c * x + d) + e), vec3f(0.0), vec3f(1.0));
}

// ============================================================================
// Main renderer
// ============================================================================
@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    // WebGPU frag_coord.y is top-down; flip to match GLSL's bottom-up y.
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    let uv = (fc - 0.5 * u.res) / max(u.res.y, 1.0);

    // 3-second seamless loop phase.
    let tLoop = (u.time - 3.0 * floor(u.time / 3.0)) * (TAU / 3.0);
    let openAmt = clamp(u.open, 0.0, 1.0);

    // Camera setup: uCamMode 0 = hero 3/4 view (headroom for uOpen=1 top crystal), 1 = ~2.5x macro.
    var ro = vec3f(0.0);
    var ta = vec3f(0.0);
    var fov = 0.0;
    if (u.cam_mode == 1) {
        ro = vec3f(0.16, 1.18, 1.88);
        ta = vec3f(0.02, 0.38, 0.04);
        fov = 2.05;
    } else {
        ro = vec3f(0.08, 2.55, 3.85);
        ta = vec3f(0.00, 0.72, 0.00);
        fov = 1.58;
    }

    let cw = normalize(ta - ro);
    let cu = normalize(cross(cw, vec3f(0.0, 1.0, 0.0)));
    let cv = cross(cu, cw);
    let rd = normalize(uv.x * cu + uv.y * cv + fov * cw);

    // Raymarch scene.
    var t = 0.0;
    var matId = 0.0;
    let tMax = 16.0;
    for (var i: i32 = 0; i < 96; i = i + 1) {
        let p = ro + rd * t;
        let h = mapScene(p, tLoop, openAmt);
        if (h.x < 0.0012) {
            matId = h.y;
            break;
        }
        t = t + h.x * 0.88;
        if (t > tMax) { break; }
    }

    var col = vec3f(0.0);
    var hitT = tMax;
    if (matId > 0.5) {
        hitT = t;
        let pos = ro + rd * t;
        if (matId < 1.5) {
            let nor = calcNormal(pos, tLoop, openAmt);
            col = shadeFloor(pos, nor, rd, tLoop, openAmt, u.light_mode);
        } else {
            let nor = calcCrystalNormal(pos, tLoop, openAmt);
            col = shadeCrystal(pos, nor, rd, matId, tLoop, openAmt, u.light_mode);
        }
    } else {
        col = sampleEnv(rd, u.light_mode) * 0.45;
    }

    // Additive volumetric VFX (disabled in neutral grayscale clay mode uLightMode == 1).
    if (u.light_mode != 1) {
        col = col + evalLightningArc(ro, rd, hitT, tLoop, openAmt);
        col = col + evalGoldenMotes(ro, rd, hitT, tLoop, openAmt);
    }

    // Subtle filmic vignette & minimal obsidian floor-lift (deep obsidian lumMin ~10-18, 0% pure black).
    let vig = 1.0 - 0.18 * dot(uv, uv);
    col = col * clamp(vig, 0.68, 1.0);
    if (u.light_mode == 1) {
        col = max(col, vec3f(0.02));
    } else {
        col = max(col, COL_OBSIDIAN * 0.08);
    }

    // Exposure & ACES filmic tone mapping (prevent >1% clipped highlights).
    col = acesToneMap(col * 0.85);

    // Gamma correction (linear -> sRGB).
    col = pow(max(col, vec3f(0.0)), vec3f(1.0 / 2.2));

    return vec4f(col, 1.0);
}
