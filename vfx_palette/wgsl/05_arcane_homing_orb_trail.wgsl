// Arcane homing orb trail: incandescent cyan core inside counter-rotating golden
// gyroscopic rings, trailing a cobalt comet tail and casting cyan/gold light on a
// wet obsidian arena floor.
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-vfx_palette-lib-05-arcane-homing-orb-trail
// Hash adapted from David Hoskins, Hash without Sine. GGX specular (Walter et al.),
// Schlick Fresnel, and Narkowicz ACES curve. See THIRD_PARTY_NOTICES.md.
// Ported from vfx_palette/lib/05_arcane_homing_orb_trail.glsl. The GLSL study only
// used uResolution; the standard Uniforms block adds the grayscale/macro modes.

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

const PI: f32 = 3.14159265359;
const TAU: f32 = 6.28318530718;

// Unified Arcane Palette (Locked)
const COL_FLOOR: vec3f = vec3f(0.03, 0.05, 0.12);
const COL_COBALT: vec3f = vec3f(0.08, 0.32, 0.98);
const COL_CYAN: vec3f = vec3f(0.10, 0.85, 1.00);
const COL_GOLD: vec3f = vec3f(1.00, 0.68, 0.18);
const COL_CORE: vec3f = vec3f(1.00, 0.96, 0.86);

// -----------------------------------------------------------------------------
// Math & Procedural Noise Utilities
// -----------------------------------------------------------------------------
fn rot2(a: f32) -> mat2x2f {
    let c = cos(a);
    let s = sin(a);
    return mat2x2f(c, -s, s, c);
}

fn rotXYZ(e: vec3f) -> mat3x3f {
    let c = cos(e);
    let s = sin(e);
    let rx = mat3x3f(1.0, 0.0, 0.0,  0.0, c.x, -s.x,  0.0, s.x, c.x);
    let ry = mat3x3f(c.y, 0.0, s.y,  0.0, 1.0, 0.0,  -s.y, 0.0, c.y);
    let rz = mat3x3f(c.z, -s.z, 0.0,  s.z, c.z, 0.0,  0.0, 0.0, 1.0);
    return rz * ry * rx;
}

fn hash12(p: vec2f) -> f32 {
    var p3: vec3f = fract(p.xyx * 0.1031);
    p3 = p3 + vec3f(dot(p3, p3.yzx + vec3f(33.33)));
    return fract((p3.x + p3.y) * p3.z);
}

fn hash22(p: vec2f) -> vec2f {
    var p3: vec3f = fract(p.xyx * vec3f(0.1031, 0.1030, 0.0973));
    p3 = p3 + vec3f(dot(p3, p3.yzx + vec3f(33.33)));
    return fract((p3.xx + p3.yz) * p3.zy);
}

fn hash13(p3_in: vec3f) -> f32 {
    var p3 = fract(p3_in * 0.1031);
    p3 = p3 + vec3f(dot(p3, p3.zyx + vec3f(31.32)));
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
    let nx00 = mix(n000, n100, u.x);
    let nx10 = mix(n010, n110, u.x);
    let nx01 = mix(n001, n101, u.x);
    let nx11 = mix(n011, n111, u.x);
    return mix(mix(nx00, nx10, u.y), mix(nx01, nx11, u.y), u.z);
}

fn fbm2(p_in: vec2f) -> f32 {
    var v = 0.0;
    var a = 0.5;
    let m = mat2x2f(0.80, -0.60, 0.60, 0.80);
    var p = p_in;
    for (var i: i32 = 0; i < 4; i = i + 1) {
        v = v + a * vnoise2(p);
        p = m * p * 2.04 + vec2f(13.7, 7.1);
        a = a * 0.5;
    }
    return v;
}

fn fbm3(p_in: vec3f) -> f32 {
    var v = 0.0;
    var a = 0.5;
    var p = p_in;
    for (var i: i32 = 0; i < 3; i = i + 1) {
        v = v + a * vnoise3(p);
        p = p * 2.07 + vec3f(11.3, 5.7, 17.1);
        a = a * 0.5;
    }
    return v;
}

// Seamless looping 3D flow noise along a 1D advection axis
fn loopFbm3(p: vec3f, phase: f32, vel: vec3f) -> f32 {
    let p0 = fract(phase);
    let p1 = fract(phase + 0.5);
    let w0 = 1.0 - abs(2.0 * p0 - 1.0);
    let w1 = 1.0 - abs(2.0 * p1 - 1.0);
    let n0 = fbm3(p - vel * p0);
    let n1 = fbm3(p - vel * p1 + vec3f(19.3, 7.1, 13.7));
    return n0 * w0 + n1 * w1;
}

fn sdTorus(p: vec3f, t: vec2f) -> f32 {
    let q = vec2f(length(p.xz) - t.x, p.y);
    return length(q) - t.y;
}

// -----------------------------------------------------------------------------
// Animation & Scene Rig (3-second seamless loop)
// -----------------------------------------------------------------------------
struct SceneRig {
    loop_phase: f32,
    loop_angle: f32,
    charge: f32,
    orb_pos: vec3f,
    tail_p0: vec3f,
    tail_p1: vec3f,
    tail_p2: vec3f,
    ring1_mat: mat3x3f,
    ring2_mat: mat3x3f,
    ring3_mat: mat3x3f,
};

fn buildRig(time: f32, open_val: f32) -> SceneRig {
    var rig: SceneRig;
    rig.loop_phase = fract(time / 3.0);
    rig.loop_angle = rig.loop_phase * TAU;
    rig.charge = clamp(open_val, 0.0, 1.0);

    // Subtle hovering oscillation synced to 3s loop
    let bob = sin(rig.loop_angle) * 0.045;
    let sway = cos(rig.loop_angle) * 0.025;
    rig.orb_pos = vec3f(-0.38 + sway, 0.96 + bob, 0.08);

    // Sweeping curved homing comet tail arcing up-right and back
    rig.tail_p0 = rig.orb_pos;
    rig.tail_p1 = vec3f(0.55, 1.48 + bob * 0.5, -0.32);
    rig.tail_p2 = vec3f(2.05, 1.98 - bob * 0.4, -1.15);

    // Two counter-rotating tilted gyroscopic rings + delicate inner harmonic ring
    let a1 = rig.loop_angle * 2.0;
    let a2 = -rig.loop_angle * 2.0;
    let wob = sin(rig.loop_angle) * 0.08;

    rig.ring1_mat = rotXYZ(vec3f(0.58 + wob, 0.22, -0.52)) * rotXYZ(vec3f(0.0, a1, 0.0));
    rig.ring2_mat = rotXYZ(vec3f(-0.62, -0.28 + wob, 0.66)) * rotXYZ(vec3f(0.0, a2, 0.0));
    rig.ring3_mat = rotXYZ(vec3f(0.24, 0.15, 0.38 - wob)) * rotXYZ(vec3f(0.0, a1 * 1.5, 0.0));
    return rig;
}

// Quadratic Bezier evaluation and tangent
fn evalTail(rig: SceneRig, s: f32) -> vec3f {
    let uu = 1.0 - s;
    return uu * uu * rig.tail_p0 + 2.0 * uu * s * rig.tail_p1 + s * s * rig.tail_p2;
}

fn evalTailDeriv(rig: SceneRig, s: f32) -> vec3f {
    return 2.0 * (1.0 - s) * (rig.tail_p1 - rig.tail_p0) + 2.0 * s * (rig.tail_p2 - rig.tail_p1);
}

// Fast accurate closest point parameter s in [0, 1] on quadratic Bezier
fn closestTailParam(rig: SceneRig, p: vec3f) -> f32 {
    // Coarse projection onto chord + 3 Newton refinement steps
    let chord = rig.tail_p2 - rig.tail_p0;
    var s = clamp(dot(p - rig.tail_p0, chord) / max(dot(chord, chord), 1e-5), 0.0, 1.0);
    let dd = 2.0 * (rig.tail_p2 - 2.0 * rig.tail_p1 + rig.tail_p0);
    for (var i: i32 = 0; i < 3; i = i + 1) {
        let c = evalTail(rig, s) - p;
        let d = evalTailDeriv(rig, s);
        let num = dot(c, d);
        let den = dot(d, d) + dot(c, dd);
        s = clamp(s - num / max(abs(den), 1e-4) * sign(den + 1e-6), 0.0, 1.0);
    }
    return s;
}

// -----------------------------------------------------------------------------
// Solid Geometry SDF (Floor + Orb Core + Sculpted Gyroscopic Rings)
// Material IDs: 1.0 = wet obsidian floor, 2.0 = gyro ring gold, 3.0 = orb core
// -----------------------------------------------------------------------------
struct FloorHeight {
    h: f32,
    grout_mask: f32,
    puddle_mask: f32,
    tile_id: f32,
};

fn floorHeight(xz: vec2f) -> FloorHeight {
    // Rotate tile grid for dramatic diagonal perspective across the arena
    let p = rot2(0.46) * (xz * 0.92);
    let cell = floor(p);
    let f = fract(p) - 0.5;
    let tileId = hash12(cell);

    // Beveled obsidian stone tile seam
    let edge = 0.5 - abs(f);
    let dEdge = min(edge.x, edge.y);
    let groutMask = 1.0 - smoothstep(0.014, 0.036, dEdge);

    // Subtle per-tile height offset + micro stone relief
    let tileLift = (tileId - 0.5) * 0.008;
    let stoneGrain = (fbm2(xz * 3.8 + vec2f(tileId * 11.0)) - 0.5) * 0.007;
    let finePits = (vnoise2(xz * 22.0) - 0.5) * 0.0022;

    // Organic wet puddles pooling across tiles
    let pNoise = fbm2(xz * 0.68 + vec2f(3.1, -1.7));
    let puddleMask = smoothstep(0.36, 0.62, pNoise + tileLift * 8.0);

    let h = tileLift + (stoneGrain + finePits) * (1.0 - 0.72 * puddleMask) - groutMask * 0.022;
    return FloorHeight(h, groutMask, puddleMask, tileId);
}

fn mapSolid(p: vec3f, rig: SceneRig) -> vec2f {
    // 1. Wet obsidian arena floor
    let fh = floorHeight(p.xz);
    let dFloor = p.y - fh.h;
    var res = vec2f(dFloor, 1.0);

    // 2. Sculpted counter-rotating gyroscopic rings (physical metal-energy bands)
    let q = p - rig.orb_pos;
    let rBound = length(q);
    if (rBound < 1.15) {
        let q1 = rig.ring1_mat * q;
        let dR1Main = sdTorus(q1, vec2f(0.56, 0.017));
        let dR1Sub  = sdTorus(q1, vec2f(0.65, 0.0085));

        let q2 = rig.ring2_mat * q;
        let dR2Main = sdTorus(q2, vec2f(0.47, 0.015));
        let dR2Sub  = sdTorus(q2, vec2f(0.54, 0.0075));

        let q3 = rig.ring3_mat * q;
        let dR3     = sdTorus(q3, vec2f(0.35, 0.0065));

        let dRings = min(min(dR1Main, dR1Sub), min(min(dR2Main, dR2Sub), dR3));
        if (dRings < res.x) {
            res = vec2f(dRings, 2.0);
        }

        // 3. Inner incandescent core sphere (visible as solid clay sphere in uLightMode 1)
        let dCore = rBound - 0.21;
        if (dCore < res.x) {
            res = vec2f(dCore, 3.0);
        }
    }
    return res;
}

// Unit-weight tetrahedron normals (QA contract)
fn calcNormal(p: vec3f, rig: SceneRig) -> vec3f {
    let eps = 0.0018;
    let k = vec2f(1.0, -1.0);
    return normalize(
        k.xyy * mapSolid(p + k.xyy * eps, rig).x +
        k.yyx * mapSolid(p + k.yyx * eps, rig).x +
        k.yxy * mapSolid(p + k.yxy * eps, rig).x +
        k.xxx * mapSolid(p + k.xxx * eps, rig).x
    );
}

// -----------------------------------------------------------------------------
// Volumetric Energy, Gyroscopic Glow, Comet Tail & Spiraling Sparks
// -----------------------------------------------------------------------------
fn evalArcaneVolume(ro: vec3f, rd: vec3f, maxT: f32, rig: SceneRig, is_reflection: bool, fc: vec2f) -> vec3f {
    // Bounding sphere encompassing orb + comet tail
    let bCenter = vec3f(0.62, 1.32, -0.45);
    let bRad = 2.35;
    let oc = ro - bCenter;
    let b = dot(oc, rd);
    let c = dot(oc, oc) - bRad * bRad;
    let disc = b * b - c;
    if (disc < 0.0) { return vec3f(0.0); }

    let sDisc = sqrt(disc);
    let t0 = max(0.02, -b - sDisc);
    let t1 = min(maxT, -b + sDisc);
    if (t1 <= t0) { return vec3f(0.0); }

    let steps = select(44, 22, is_reflection);
    let dt = (t1 - t0) / f32(steps);

    // Subtle interleaved jitter to eliminate banding
    let jitter = hash12(fc + vec2f(select(0.0, 37.0, is_reflection))) - 0.5;
    var t = t0 + (0.5 + jitter * 0.65) * dt;

    let boost = 1.0 + 0.72 * rig.charge;
    var accum = vec3f(0.0);

    for (var i: i32 = 0; i < 44; i = i + 1) {
        if (i >= steps) { break; }
        let p = ro + rd * t;
        let q = p - rig.orb_pos;
        let rOrb = length(q);

        // --- A. Incandescent White-Cyan Swirling Orb Core & Plasma Shell ---
        if (rOrb < 0.95) {
            // 3D swirling plasma coordinates
            var swirlP = q;
            let xz = rot2(rig.loop_angle * 2.0 + rOrb * 5.0) * swirlP.xz;
            swirlP = vec3f(xz.x, swirlP.y, xz.y);
            let xy = rot2(-rig.loop_angle + rOrb * 3.5) * swirlP.xy;
            swirlP = vec3f(xy.x, xy.y, swirlP.z);
            let plasma = loopFbm3(swirlP * 4.8, rig.loop_phase, vec3f(0.0, 2.5, 0.0));
            let filaments = smoothstep(0.32, 0.78, plasma);

            // Inner tight white-cyan nucleus (avoids flat white blowout in macro)
            let coreGlow = exp(-rOrb * rOrb * 46.0);
            // Mid swirling cobalt-cyan plasma shell with high-contrast filaments
            let shellDist = abs(rOrb - 0.26);
            let shellGlow = exp(-shellDist * shellDist * 145.0) * (0.28 + 1.45 * filaments);
            let crest = pow(filaments, 3.2) * exp(-shellDist * shellDist * 120.0);
            // Controlled outer cobalt-cyan corona
            let corona = exp(-rOrb * 4.4) * (0.22 + 0.32 * plasma);

            let orbCol =
                mix(COL_CYAN, COL_CORE, 0.72) * (coreGlow * 2.15) +
                mix(COL_COBALT, COL_CYAN, clamp(filaments * 1.2, 0.0, 1.0)) * (shellGlow * 1.32) +
                COL_CORE * (crest * 0.78) +
                mix(COL_COBALT, COL_CYAN, 0.45) * (corona * 0.52);

            accum = accum + orbCol * dt * boost;

            // --- B. Luminous Counter-Rotating Gyroscopic Orbital Rings ---
            let q1 = rig.ring1_mat * q;
            let d1a = abs(sdTorus(q1, vec2f(0.56, 0.012)));
            let d1b = abs(sdTorus(q1, vec2f(0.65, 0.005)));
            let ang1 = atan2(q1.z, q1.x);
            let pulse1 = 0.70 + 0.30 * sin(ang1 * 3.0 - rig.loop_angle * 2.0);

            let q2 = rig.ring2_mat * q;
            let d2a = abs(sdTorus(q2, vec2f(0.47, 0.010)));
            let d2b = abs(sdTorus(q2, vec2f(0.54, 0.004)));
            let ang2 = atan2(q2.z, q2.x);
            let pulse2 = 0.70 + 0.30 * sin(ang2 * 3.0 + rig.loop_angle * 2.0);

            let q3 = rig.ring3_mat * q;
            let d3 = abs(sdTorus(q3, vec2f(0.35, 0.005)));

            let gGold1 = exp(-d1a * 58.0) * pulse1 + 0.72 * exp(-d1b * 72.0);
            let gCyan1 = exp(-d1a * 17.0) * 0.35 + exp(-d1b * 24.0) * 0.28;

            let gGold2 = exp(-d2a * 60.0) * pulse2 + 0.72 * exp(-d2b * 76.0);
            let gCyan2 = exp(-d2a * 18.0) * 0.35 + exp(-d2b * 26.0) * 0.28;

            let gCyan3 = exp(-d3 * 62.0) * 0.72;

            let ringCol =
                mix(COL_GOLD, COL_CORE, 0.14) * (gGold1 + gGold2) * 1.95 +
                mix(COL_COBALT, COL_CYAN, 0.68) * (gCyan1 + gCyan2 + gCyan3) * 0.92;

            accum = accum + ringCol * dt * boost;
        }

        // --- C. Curved Luminous Cobalt-Cyan Volumetric Comet Tail ---
        let s = closestTailParam(rig, p);
        let cp = evalTail(rig, s);
        let diff = p - cp;
        let distTail = length(diff);

        let tailRadius = mix(0.24, 0.032, pow(s, 0.75)) * (1.0 + 0.18 * rig.charge);
        if (distTail < tailRadius * 3.8) {
            let tang = normalize(evalTailDeriv(rig, s));
            let refUp = select(vec3f(0.0, 1.0, 0.0), vec3f(1.0, 0.0, 0.0), abs(tang.y) > 0.9);
            let side = normalize(cross(refUp, tang));
            let upv  = cross(tang, side);
            let localXY = vec2f(dot(diff, side), dot(diff, upv));
            let theta = atan2(localXY.y, localXY.x);

            // Seamless streaming plasma turbulence moving along the tail
            let streamNoise = loopFbm3(
                vec3f(s * 5.5, localXY.x * 4.2, localXY.y * 4.2),
                rig.loop_phase * 2.0,
                vec3f(2.8, 0.0, 0.0)
            );

            // Helical energy ribbon twisting down the comet tail
            let helix = 0.5 + 0.5 * cos(theta * 2.0 - s * 16.0 + rig.loop_angle * 3.0);
            let helix2 = 0.5 + 0.5 * cos(theta * 3.0 + s * 11.0 - rig.loop_angle * 2.0);

            // Fade smoothly at orb junction and taper cleanly at trailing tip
            let env = smoothstep(0.02, 0.11, s) * (1.0 - smoothstep(0.88, 1.0, s));
            let rNorm = distTail / max(tailRadius, 1e-4);

            // Incandescent spine + cobalt-cyan volumetric plume
            let spine = exp(-rNorm * rNorm * 9.5) * (0.75 + 0.55 * helix);
            let plume = exp(-rNorm * rNorm * 1.9) * (0.35 + 0.95 * streamNoise) * (0.65 + 0.45 * helix2);

            // Spiraling golden filament laced through the comet tail
            let goldHelix = pow(helix, 5.0) * exp(-abs(rNorm - 0.55) * 4.5) * (0.5 + 0.5 * streamNoise);

            let tailCol =
                mix(COL_CYAN, COL_CORE, 0.62) * (spine * 2.6) +
                mix(COL_COBALT, COL_CYAN, clamp(1.0 - rNorm * 0.45, 0.0, 1.0)) * (plume * 1.45) +
                mix(COL_GOLD, COL_CORE, 0.35) * (goldHelix * 2.1);

            accum = accum + tailCol * env * dt * boost;

            // Bright golden-white trailing spark tip at s ~ 1.0
            let dTip = length(p - rig.tail_p2);
            if (dTip < 0.22) {
                let tipGlow = exp(-dTip * dTip * 180.0);
                accum = accum + mix(COL_GOLD, COL_CORE, 0.65) * (tipGlow * 5.2 * dt * boost);
            }
        }

        t = t + dt;
    }

    // --- D. Analytic Spiraling Golden Stardust Sparks & Arcane Glints ---
    // Exact ray-point distance along the ray for crisp, bokeh-sharp sparks
    var sparks = vec3f(0.0);
    let numSparks = select(34, 18, is_reflection);
    for (var i: i32 = 0; i < 34; i = i + 1) {
        if (i >= numSparks) { break; }
        let fi = f32(i);
        let seed = fract(sin(fi * 91.37 + 17.13) * 43758.5453);
        let seed2 = fract(sin(fi * 47.19 + 5.71) * 29183.1234);

        // Stream sparks seamlessly from orb to tail tip over the 3s loop
        let s = fract(fi / f32(numSparks) + rig.loop_phase * (1.0 + floor(seed * 2.0)));
        let baseP = evalTail(rig, s);
        let tang = normalize(evalTailDeriv(rig, s));
        let refUp = select(vec3f(0.0, 1.0, 0.0), vec3f(1.0, 0.0, 0.0), abs(tang.y) > 0.9);
        let side = normalize(cross(refUp, tang));
        let upv  = cross(tang, side);

        // Helical spiral radius around the comet tail
        let spiralAng = s * 14.0 + fi * 2.39996 + rig.loop_angle * 2.0;
        let rad = mix(0.32, 0.06, s) * (0.45 + 0.95 * seed);
        let spPos = baseP + (cos(spiralAng) * side + sin(spiralAng) * upv) * rad;

        // Closest approach to ray
        let proj = dot(spPos - ro, rd);
        if (proj > 0.05 && proj < maxT) {
            let closest = ro + rd * proj;
            let d = length(spPos - closest);
            let twinkle = 0.55 + 0.45 * sin(rig.loop_angle * 3.0 + fi * 5.1);
            let fade = smoothstep(0.02, 0.12, s) * (1.0 - smoothstep(0.86, 1.0, s));
            let sz = mix(0.011, 0.020, seed2);
            let core = exp(-(d * d) / (sz * sz));
            let halo = exp(-d / (sz * 3.8)) * 0.28;
            let sCol = mix(COL_GOLD, COL_CORE, clamp(core * 0.8 + seed2 * 0.25, 0.0, 1.0));
            sparks = sparks + sCol * (core * 2.4 + halo) * twinkle * fade * boost;
        }
    }

    // --- E. Delicate Orbiting Golden Arcane Diamond Glints around the Orb ---
    if (!is_reflection) {
        for (var j: i32 = 0; j < 8; j = j + 1) {
            let fj = f32(j);
            let ang = fj * (TAU / 8.0) + rig.loop_angle * (select(-1.0, 1.0, (fj - 2.0 * floor(fj / 2.0)) < 0.5));
            let elev = sin(fj * 2.1 + rig.loop_angle) * 0.38;
            let orbR = 0.72 + 0.22 * fract(fj * 0.618);
            let gp = rig.orb_pos + vec3f(cos(ang) * orbR, elev, sin(ang) * orbR);

            let proj = dot(gp - ro, rd);
            if (proj > 0.05 && proj < maxT) {
                let closest = ro + rd * proj;
                let delta = gp - closest;
                // 4-point arcane diamond star silhouette in view plane
                let camRight = normalize(cross(vec3f(0.0, 1.0, 0.0), rd));
                let camUp = cross(rd, camRight);
                let dp = vec2f(dot(delta, camRight), dot(delta, camUp));
                let dDiamond = (abs(dp.x) + abs(dp.y)) * 0.78;
                let dCross = min(abs(dp.x) + abs(dp.y) * 5.0, abs(dp.y) + abs(dp.x) * 5.0);
                let ringRune = exp(-abs(dDiamond - 0.024) * 140.0) * 0.85;
                let starCore = exp(-dCross * 75.0) * 1.1;
                let pulse = 0.6 + 0.4 * sin(rig.loop_angle * 2.0 + fj * 1.7);
                sparks = sparks + mix(COL_GOLD, COL_CORE, 0.45) * (ringRune + starCore) * pulse * boost;
            }
        }
    }

    return accum + sparks;
}

// -----------------------------------------------------------------------------
// PBR Shading Helpers (GGX Specular + Fresnel)
// -----------------------------------------------------------------------------
fn D_GGX(NoH: f32, rough: f32) -> f32 {
    let a = rough * rough;
    let a2 = a * a;
    let d = NoH * NoH * (a2 - 1.0) + 1.0;
    return a2 / max(PI * d * d, 1e-5);
}

fn G_Smith(NoV: f32, NoL: f32, rough: f32) -> f32 {
    let r = rough + 1.0;
    let k = (r * r) / 8.0;
    let gv = NoV / max(NoV * (1.0 - k) + k, 1e-5);
    let gl = NoL / max(NoL * (1.0 - k) + k, 1e-5);
    return gv * gl;
}

fn F_Schlick(cosTheta: f32, F0: vec3f) -> vec3f {
    return F0 + (vec3f(1.0) - F0) * pow(clamp(1.0 - cosTheta, 0.0, 1.0), 5.0);
}

fn shadePointLight(
    p: vec3f, N: vec3f, V: vec3f, albedo: vec3f, rough: f32, F0: vec3f,
    lPos: vec3f, lCol: vec3f, lRad: f32
) -> vec3f {
    let Lvec = lPos - p;
    let dist = max(length(Lvec), 0.08);
    let L = Lvec / dist;
    let NoL = max(dot(N, L), 0.0);
    if (NoL <= 0.0) { return vec3f(0.0); }

    let NoV = max(dot(N, V), 0.001);
    let H = normalize(L + V);
    let NoH = max(dot(N, H), 0.0);
    let VoH = max(dot(V, H), 0.0);

    // Representative sphere/area attenuation for smooth gliding light pool
    let atten = 1.0 / (dist * dist + lRad * lRad);

    let D = D_GGX(NoH, rough);
    let G = G_Smith(NoV, NoL, rough);
    let F  = F_Schlick(VoH, F0);

    let spec = (D * G * F) / max(4.0 * NoV * NoL, 1e-4);
    let diff = (vec3f(1.0) - F) * albedo / PI;
    return (diff + spec) * lCol * NoL * atten;
}

// -----------------------------------------------------------------------------
// Background Arena Atmosphere
// -----------------------------------------------------------------------------
fn evalBackground(rd: vec3f, lightMode: i32) -> vec3f {
    let elev = clamp(rd.y * 0.5 + 0.5, 0.0, 1.0);
    if (lightMode == 1) {
        return mix(vec3f(0.06), vec3f(0.15), elev);
    }
    let deepArena = COL_FLOOR * 0.055;
    let horizonHaze = mix(COL_FLOOR * 0.16, COL_COBALT * 0.032, 0.34);
    var col = mix(horizonHaze, deepArena, smoothstep(0.42, 0.86, elev));

    // Subtle atmospheric moonlight/rim scatter in backlit mode
    if (lightMode == 3) {
        let backDir = normalize(vec3f(0.35, 0.32, -0.88));
        let sunAmt = pow(max(dot(rd, backDir), 0.0), 6.0);
        col = col + mix(COL_COBALT, COL_CYAN, 0.35) * sunAmt * 0.32;
    }
    return col;
}

// -----------------------------------------------------------------------------
// ACES Filmic Tone Mapping
// -----------------------------------------------------------------------------
fn acesToneMap(x: vec3f) -> vec3f {
    let a = 2.51;
    let b = 0.03;
    let c = 2.43;
    let d = 0.59;
    let e = 0.14;
    return clamp((x * (a * x + b)) / max(x * (c * x + d) + e, vec3f(1e-5)), vec3f(0.0), vec3f(1.0));
}

// -----------------------------------------------------------------------------
// Main Render
// -----------------------------------------------------------------------------
@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    let uv = (fc - 0.5 * u.res) / max(u.res.y, 1.0);
    let rig = buildRig(u.time, u.open);

    // Camera setup (uCamMode: 0 = hero 3/4 arena shot, 1 = ~2.5x macro on orb & rings)
    var ro: vec3f;
    var ta: vec3f;
    var fov: f32;
    if (u.cam_mode == 1) {
        ro = rig.orb_pos + vec3f(-0.35, 0.34, 1.58);
        ta = rig.orb_pos + vec3f(0.06, -0.02, 0.0);
        fov = 1.68;
    } else {
        ro = vec3f(-0.62, 2.32, 3.65);
        ta = vec3f(0.28, 0.96, -0.25);
        fov = 1.38;
    }

    let cw = normalize(ta - ro);
    let cu = normalize(cross(cw, vec3f(0.0, 1.0, 0.0)));
    let cv = cross(cu, cw);
    let rd = normalize(uv.x * cu + uv.y * cv + fov * cw);

    // Raymarch solid geometry (wet obsidian floor + physical gyro rings + core)
    var t = 0.0;
    var matId = -1.0;
    let maxDist = 24.0;
    for (var i: i32 = 0; i < 88; i = i + 1) {
        let p = ro + rd * t;
        let h = mapSolid(p, rig);
        if (h.x < 0.0012) {
            matId = h.y;
            break;
        }
        t = t + h.x * 0.85;
        if (t > maxDist) { break; }
    }

    let boost = 1.0 + 0.72 * rig.charge;
    let neutralMode = (u.light_mode == 1);

    // Directional studio/arena key light based on uLightMode
    var keyDir: vec3f;
    var keyCol: vec3f;
    if (u.light_mode == 1) {
        keyDir = normalize(vec3f(-0.55, 0.78, 0.45));
        keyCol = vec3f(1.15);
    } else if (u.light_mode == 2) {
        // Grazing raking light across the wet obsidian tiles
        keyDir = normalize(vec3f(0.92, 0.14, -0.36));
        keyCol = mix(COL_CYAN, COL_GOLD, 0.45) * 1.45;
    } else if (u.light_mode == 3) {
        // Strong dramatic backlit rim
        keyDir = normalize(vec3f(0.32, 0.36, -0.88));
        keyCol = mix(COL_COBALT, COL_CORE, 0.40) * 1.85;
    } else {
        // Hero cinematic cool arena moonlight (kept dark so obsidian tiles stay deep)
        keyDir = normalize(vec3f(-0.45, 0.65, -0.60));
        keyCol = mix(COL_COBALT, COL_CYAN, 0.22) * 0.24;
    }

    var col = evalBackground(rd, u.light_mode);
    let solidT = select(maxDist, t, matId > 0.0);

    if (matId > 0.0) {
        let p = ro + rd * t;
        let N = calcNormal(p, rig);
        let V = -rd;
        let NoV = max(dot(N, V), 0.001);

        if (matId < 1.5) {
            // --- Wet Tiled Obsidian Arena Floor ---
            let fh = floorHeight(p.xz);
            let groutMask = fh.grout_mask;
            let puddleMask = fh.puddle_mask;
            let tileId = fh.tile_id;

            var albedo = COL_FLOOR * (0.48 + 0.34 * tileId) * (1.0 - 0.65 * groutMask);
            var rough = mix(0.24, 0.032, puddleMask);
            rough = mix(rough, 0.68, groutMask);
            var F0 = mix(vec3f(0.055), vec3f(0.135), puddleMask);

            if (neutralMode) {
                let lum = mix(0.14, 0.24, tileId) * (1.0 - 0.5 * groutMask);
                albedo = vec3f(lum);
                F0 = vec3f(0.05);
            }

            // Deep obsidian ambient fill (high-contrast dark arena floor)
            let ambCol = select(mix(COL_FLOOR * 0.28, COL_COBALT * 0.025, 0.22), vec3f(0.10), neutralMode);
            var floorCol = albedo * ambCol * (1.0 - 0.45 * groutMask);

            // Key directional light
            let L = keyDir;
            let NoL = max(dot(N, L), 0.0);
            let H = normalize(L + V);
            let D = D_GGX(max(dot(N, H), 0.0), rough);
            let G = G_Smith(NoV, NoL, rough);
            let F  = F_Schlick(max(dot(V, H), 0.0), F0);
            floorCol = floorCol + ((vec3f(1.0) - F) * albedo / PI + (D * G * F) / max(4.0 * NoV * NoL, 1e-4)) * keyCol * NoL;

            // Vivid gliding pool of cyan & gold light cast by the orb & comet tail
            if (!neutralMode) {
                // Primary orb cyan-white pool
                floorCol = floorCol + shadePointLight(
                    p, N, V, albedo, rough, F0,
                    rig.orb_pos, mix(COL_CYAN, COL_CORE, 0.16) * 6.8 * boost, 0.36
                );
                // Warm arcane gold ring glow directly below orb
                floorCol = floorCol + shadePointLight(
                    p, N, V, albedo, rough, F0,
                    rig.orb_pos + vec3f(0.06, -0.24, 0.16), COL_GOLD * 5.2 * boost, 0.44
                );
                // Comet tail light samples along the spline
                let tMid1 = evalTail(rig, 0.35);
                let tMid2 = evalTail(rig, 0.72);
                floorCol = floorCol + shadePointLight(
                    p, N, V, albedo, rough, F0,
                    tMid1, mix(COL_COBALT, COL_CYAN, 0.60) * 3.6 * boost, 0.56
                );
                floorCol = floorCol + shadePointLight(
                    p, N, V, albedo, rough, F0,
                    tMid2, mix(COL_GOLD, COL_CYAN, 0.35) * 2.8 * boost, 0.65
                );

                // Crisp wet-obsidian planar/raytraced reflection of orb, rings & tail
                let refRd = reflect(rd, N);
                if (refRd.y > 0.005) {
                    let reflVol = evalArcaneVolume(p + N * 0.015, refRd, 14.0, rig, true, fc);
                    let reflBg = evalBackground(refRd, u.light_mode);
                    let fres = F_Schlick(NoV, F0);
                    let wetReflect = mix(0.35, 1.0, puddleMask) * (1.0 - 0.80 * groutMask);
                    floorCol = floorCol + (reflBg * 0.45 + reflVol * 1.48) * fres * wetReflect * 3.4;
                }
            } else {
                // Subtle neutral contact shadow under orb in clay/grayscale mode
                let distUnder = length(p.xz - rig.orb_pos.xz);
                floorCol = floorCol * mix(0.72, 1.0, smoothstep(0.15, 1.25, distUnder));
            }

            // Distance atmospheric haze blending seamlessly into dark arena background
            let fog = 1.0 - exp(-0.0048 * t * t);
            col = mix(floorCol, evalBackground(rd, u.light_mode), clamp(fog, 0.0, 0.94));

        } else if (matId < 2.5) {
            // --- Sculpted Gyroscopic Orbital Rings ---
            let albedo = select(COL_GOLD, vec3f(0.58), neutralMode);
            let rough = select(0.18, 0.32, neutralMode);
            let F0 = select(vec3f(0.95, 0.68, 0.22), vec3f(0.08), neutralMode);

            let NoL = max(dot(N, keyDir), 0.0);
            let H = normalize(keyDir + V);
            let D = D_GGX(max(dot(N, H), 0.0), rough);
            let G = G_Smith(NoV, NoL, rough);
            let F  = F_Schlick(max(dot(V, H), 0.0), F0);

            col = albedo * select(0.14, 0.24, neutralMode)
                + ((vec3f(1.0) - F) * albedo / PI + (D * G * F) / max(4.0 * NoV * NoL, 1e-4)) * keyCol * NoL;

            if (!neutralMode) {
                let rim = pow(1.0 - NoV, 2.2);
                col = col + mix(COL_GOLD, COL_CORE, 0.16) * (1.05 * boost) + COL_CYAN * (rim * 0.85 * boost);
            } else {
                // Muted neutral specular rim in grayscale mode
                col = col + vec3f(0.12) * pow(1.0 - NoV, 2.5);
            }

        } else {
            // --- Inner Incandescent Orb Core ---
            if (neutralMode) {
                let NoL = max(dot(N, keyDir), 0.0);
                let rim = pow(1.0 - NoV, 2.4);
                col = vec3f(0.18 + 0.58 * NoL + 0.16 * rim);
            } else {
                let fres = pow(1.0 - NoV, 1.8);
                var swirlN = N;
                let xz = rot2(rig.loop_angle * 2.0) * swirlN.xz;
                swirlN = vec3f(xz.x, swirlN.y, xz.y);
                let xy = rot2(-rig.loop_angle) * swirlN.xy;
                swirlN = vec3f(xy.x, xy.y, swirlN.z);
                let nCore = loopFbm3(swirlN * 4.2, rig.loop_phase, vec3f(0.0, 2.0, 0.0));
                let hotCenter = pow(NoV, 3.2);
                var swirlCol = mix(COL_COBALT, COL_CYAN, smoothstep(0.28, 0.78, nCore));
                swirlCol = mix(swirlCol, COL_CORE, clamp(hotCenter * 0.72 + fres * 0.18, 0.0, 0.85));
                col = swirlCol * (1.28 * boost);
            }
        }
    }

    // Composite volumetric arcane orb corona, gyroscopic energy, comet tail & golden sparks
    let vol = evalArcaneVolume(ro, rd, solidT, rig, false, fc);
    if (neutralMode) {
        // Pure neutral grayscale with emission strongly muted so 3D form reads cleanly
        let volLum = dot(vol, vec3f(0.2126, 0.7152, 0.0722));
        col = col + vec3f(volLum * 0.09);
    } else {
        col = col + vol;
    }

    // Gentle exposure, subtle cinematic vignette, ACES tone mapping & sRGB encode
    let vig = 1.0 - 0.26 * dot(uv, uv);
    col = col * max(vig, 0.42);
    let exposure = select(select(0.82, 0.68, u.cam_mode == 1), 1.05, neutralMode);
    col = acesToneMap(col * exposure);

    // Deep obsidian shadow floor (~10-16 sRGB) preventing crushed 0.0 pure black
    col = max(col, select(vec3f(0.0012, 0.0019, 0.0038), vec3f(0.025), neutralMode));
    col = pow(clamp(col, vec3f(0.0), vec3f(1.0)), vec3f(1.0 / 2.2));

    return vec4f(col, 1.0);
}
