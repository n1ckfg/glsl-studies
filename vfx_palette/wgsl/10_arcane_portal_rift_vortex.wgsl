// Arcane portal rift vortex — a vertical standing elliptical arcane space-time
// portal hovering above a dark wet tiled obsidian arena floor: incandescent
// white-gold event-horizon ring, orbiting arcane runes & golden stardust, deep
// swirling cyan-cobalt vortex into a starry void core, and a luminous
// golden-cyan mirror floor reflection.
// Ported from vfx_palette/lib/10_arcane_portal_rift_vortex.glsl.
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-vfx_palette-lib-10-arcane-portal-rift-vortex
// Hash adapted from David Hoskins (Hash without Sine); Narkowicz ACES fit;
// Quilez tetrahedral SDF normal. See THIRD_PARTY_NOTICES.md.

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
const COL_OBSIDIAN: vec3f = vec3f(0.03, 0.05, 0.12);
const COL_COBALT: vec3f = vec3f(0.08, 0.32, 0.98);
const COL_CYAN: vec3f = vec3f(0.10, 0.85, 1.00);
const COL_GOLD: vec3f = vec3f(1.00, 0.68, 0.18);
const COL_WHITE_GOLD: vec3f = vec3f(1.00, 0.96, 0.86);

const PORTAL_CENTER: vec3f = vec3f(0.0, 1.38, 0.0);

// ----------------------------------------------------------------------------
// Hash & Procedural Noise
// ----------------------------------------------------------------------------
fn hash11(_arg_p: f32) -> f32 {
    var p = _arg_p;
    p = fract(p * 0.1031);
    p *= p + 33.33;
    p *= p + p;
    return fract(p);
}

fn hash21(p: vec2f) -> f32 {
    var p3 = fract(vec3f(p.xyx) * 0.1031);
    p3 += dot(p3, p3.yzx + 33.33);
    return fract((p3.x + p3.y) * p3.z);
}

fn hash22(p: vec2f) -> vec2f {
    var p3 = fract(vec3f(p.xyx) * vec3f(0.1031, 0.1030, 0.0973));
    p3 += dot(p3, p3.yzx + 33.33);
    return fract((p3.xx + p3.yz) * p3.zy);
}

fn rot2(a: f32) -> mat2x2f {
    let c = cos(a);
    let s = sin(a);
    return mat2x2f(c, -s, s, c);
}

fn vnoise(p: vec2f) -> f32 {
    let i = floor(p);
    let f = fract(p);
    let u = f * f * (3.0 - 2.0 * f);
    let a = hash21(i);
    let b = hash21(i + vec2f(1.0, 0.0));
    let c = hash21(i + vec2f(0.0, 1.0));
    let d = hash21(i + vec2f(1.0, 1.0));
    return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

fn fbm4(_arg_p: vec2f) -> f32 {
    var p = _arg_p;
    var v = 0.0;
    var a = 0.5;
    let m = mat2x2f(0.80, -0.60, 0.60, 0.80);
    for (var i: i32 = 0; i < 4; i = i + 1) {
        v += a * vnoise(p);
        p = m * p * 2.03 + vec2f(17.1, 31.7);
        a *= 0.5;
    }
    return v;
}

// ----------------------------------------------------------------------------
// 2D SDF Primitives for Arcane Runes
// ----------------------------------------------------------------------------
fn sdSeg(p: vec2f, a: vec2f, b: vec2f) -> f32 {
    let pa = p - a;
    let ba = b - a;
    let h = clamp(dot(pa, ba) / max(dot(ba, ba), 1e-6), 0.0, 1.0);
    return length(pa - ba * h);
}

fn sdRune(p: vec2f, id: i32) -> f32 {
    var d = 1e5;
    if (id == 0) {
        // Hourglass / Gemini sigil (signature rune from reference)
        let q = abs(p);
        let curveX = 0.24 - 0.12 * cos(clamp(p.y * 3.4, -PI, PI));
        d = min(d, abs(q.x - curveX) + max(q.y - 0.44, 0.0));
        d = min(d, sdSeg(p, vec2f(-0.30, 0.42), vec2f(0.30, 0.42)));
        d = min(d, sdSeg(p, vec2f(-0.30, -0.42), vec2f(0.30, -0.42)));
        d = min(d, sdSeg(p, vec2f(-0.14, 0.00), vec2f(0.14, 0.00)));
    } else if (id == 1) {
        // Concave 4-point arcane diamond + inner cross
        let q = abs(p);
        let dia = (q.x + q.y) * 0.7071 - 0.34;
        let pinch = -0.10 * exp(-length(q - vec2f(0.22)) * 5.0);
        d = min(d, abs(dia + pinch));
        d = min(d, sdSeg(p, vec2f(0.0, -0.24), vec2f(0.0, 0.24)));
        d = min(d, sdSeg(p, vec2f(-0.24, 0.0), vec2f(0.24, 0.0)));
    } else if (id == 2) {
        // Arcane ring-crescent glyph
        d = min(d, abs(length(p) - 0.30));
        d = min(d, sdSeg(p, vec2f(-0.24, -0.34), vec2f(0.24, 0.34)));
        d = min(d, sdSeg(p, vec2f(-0.28, 0.14), vec2f(0.28, 0.14)));
        d = min(d, abs(length(p - vec2f(0.0, -0.08)) - 0.11));
    } else {
        // Double-chevron / rune pillar
        let q = abs(p);
        d = min(d, sdSeg(vec2f(q.x, p.y), vec2f(0.26, 0.42), vec2f(0.08, 0.0)));
        d = min(d, sdSeg(vec2f(q.x, p.y), vec2f(0.08, 0.0), vec2f(0.26, -0.42)));
        d = min(d, sdSeg(p, vec2f(-0.24, 0.34), vec2f(0.24, 0.34)));
        d = min(d, sdSeg(p, vec2f(-0.24, -0.34), vec2f(0.24, -0.34)));
        d = min(d, length(p) - 0.055);
    }
    return d;
}

// ----------------------------------------------------------------------------
// Portal Geometry Helpers
// ----------------------------------------------------------------------------
fn getPortalAxes(openAmt: f32) -> vec2f {
    let o = smoothstep(0.0, 1.0, clamp(openAmt, 0.0, 1.0));
    return vec2f(mix(0.46, 0.66, o), mix(0.92, 1.12, o));
}

fn getPortalCenter(ab: vec2f) -> vec3f {
    return vec3f(0.0, ab.y + 0.09, 0.0);
}

// IQ gradient-normalized signed Euclidean distance to axis-aligned ellipse
fn sdEllipseApprox(p: vec2f, ab: vec2f) -> f32 {
    let q = p / max(ab, vec2f(1e-4));
    let eR = length(q);
    let g = q / max(ab, vec2f(1e-4));
    return eR * (eR - 1.0) / max(length(g), 1e-4);
}

// ----------------------------------------------------------------------------
// Wet Tiled Obsidian Floor Surface & SDF
// ----------------------------------------------------------------------------
struct FloorInfo {
    height: f32,
    grout: f32,
    wet: f32,
    tileId: f32,
}

fn sampleFloor(xz: vec2f) -> FloorInfo {
    // Diagonal tile orientation matching cinematic 3/4 view
    let p = rot2(0.54) * xz;
    let tileSize = 0.82;
    let tp = p / tileSize;
    let id = floor(tp);
    let f = fract(tp) - vec2f(0.5);
    let tid = hash21(id);

    // Grout seam & beveled tile edge
    let edgeDist = vec2f(0.5) - abs(f);
    let minEdge = min(edgeDist.x, edgeDist.y);
    let groutMask = 1.0 - smoothstep(0.012, 0.036, minEdge);
    let bevel = smoothstep(0.014, 0.075, minEdge);

    // Procedural stone relief & wet puddles
    let macroNoise = fbm4(xz * 0.72 + vec2f(3.4, -1.9));
    let microStone = fbm4(p * 3.6 + vec2f(tid * 13.7, tid * 7.3));
    let finePits = vnoise(p * 18.0 + tid * 5.0);

    // Puddle wetness: smooth pools on tiles + higher wetness near portal center
    let puddle = smoothstep(0.36, 0.66, macroNoise + 0.14 * (tid - 0.5));
    let centerWet = exp(-dot(xz, xz) * 0.14) * 0.25;
    var wet = clamp(0.26 + 0.68 * puddle + centerWet, 0.18, 0.96);
    wet *= (1.0 - 0.65 * groutMask);

    // Flatten stone micro-bump slightly inside mirror puddles
    let bumpAmp = mix(0.014, 0.0032, wet);
    let tileOffset = (tid - 0.5) * 0.004;
    var h = tileOffset + (microStone - 0.5) * bumpAmp + (finePits - 0.5) * bumpAmp * 0.35;
    h *= bevel;
    h -= groutMask * 0.018;

    return FloorInfo(h, groutMask, wet, tid);
}

fn mapFloor(p: vec3f) -> f32 {
    return p.y - sampleFloor(p.xz).height;
}

struct ClayHit {
    d: f32,
    matId: i32,
}

// 3D Scene SDF (used for clay mode & 3D portal ring geometry)
fn mapClay(p: vec3f, ab: vec2f) -> ClayHit {
    let dFloor = mapFloor(p);
    let pCenter = getPortalCenter(ab);
    let lp = p.xy - pCenter.xy;
    let dEll = sdEllipseApprox(lp, ab);
    let dRing = length(vec2f(dEll, p.z)) - 0.055;
    // Recessed vortex dish inside ellipse
    let eR = length(lp / max(ab, vec2f(1e-4)));
    let dishZ = -0.22 * max(0.0, 1.0 - eR * eR);
    let dDish = max(abs(p.z - dishZ) - 0.018, dEll - 0.01);

    var d = dFloor;
    var matId = 0;
    if (dRing < d) { d = dRing; matId = 1; }
    if (dDish < d) { d = dDish; matId = 2; }
    return ClayHit(d, matId);
}

// Unit-weight tetrahedral normals (QA contract: const vec2 k = vec2(1., -1.))
fn calcFloorNormal(p: vec3f) -> vec3f {
    const k: vec2f = vec2f(1.0, -1.0);
    const h: f32 = 0.0035;
    return normalize(
        k.xyy * mapFloor(p + k.xyy * h) +
        k.yyx * mapFloor(p + k.yyx * h) +
        k.yxy * mapFloor(p + k.yxy * h) +
        k.xxx * mapFloor(p + k.xxx * h)
    );
}

fn calcClayNormal(p: vec3f, ab: vec2f) -> vec3f {
    const k: vec2f = vec2f(1.0, -1.0);
    const h: f32 = 0.0025;
    return normalize(
        k.xyy * mapClay(p + k.xyy * h, ab).d +
        k.yyx * mapClay(p + k.yyx * h, ab).d +
        k.yxy * mapClay(p + k.yxy * h, ab).d +
        k.xxx * mapClay(p + k.xxx * h, ab).d
    );
}

// ----------------------------------------------------------------------------
// Sparkling Golden Stardust (Seamless 3s loop via phase = uTime * TAU / 3.0)
// ----------------------------------------------------------------------------
fn evalRimSparks(lp: vec2f, ab: vec2f, dEll: f32, phase: f32, openAmt: f32) -> vec3f {
    // Only evaluate near the portal rim band
    if (dEll < -0.14 || dEll > 0.34) { return vec3f(0.0); }

    let q = lp / max(ab, vec2f(1e-4));
    let ang = atan2(q.y, q.x); // -PI..PI

    var acc = vec3f(0.0);

    // 3 concentric orbital dust layers with integer harmonic angular speeds
    for (var layer: i32 = 0; layer < 3; layer = layer + 1) {
        let fl = f32(layer);
        let sectors = 36.0 + fl * 18.0; // 36, 54, 72
        let orbitSpeed = select(1.0, -1.0, layer == 1);
        // Seamless loop: shifting angle by integer * TAU / sectors or full TAU
        let shiftedAng = ang - phase * orbitSpeed * (2.0 / sectors) * 6.0;
        let uu = (shiftedAng + PI) / TAU * sectors;
        let cell = floor(uu);
        let fu = fract(uu) - 0.5;

        // Check neighbor cells to prevent clipping across sector boundaries
        for (var s: i32 = -1; s <= 1; s = s + 1) {
            let cid = (cell + f32(s) + sectors) - sectors * floor((cell + f32(s) + sectors) / sectors);
            let h = hash22(vec2f(cid + fl * 91.7, fl * 17.3 + 5.1));
            let h2 = hash21(vec2f(cid * 3.1, fl * 29.4));

            // Radial spread around outer rim
            var rSpread = mix(-0.03, 0.20 + fl * 0.04, h.y * h.y);
            // Gentle radial breathe
            rSpread += 0.015 * sin(phase * 2.0 + h.x * TAU);

            let du = (fu - f32(s) - (h.x - 0.5) * 0.72) * (TAU / sectors) * length(ab) * 0.65;
            let dv = dEll - rSpread;
            let dist = length(vec2f(du, dv));

            let twinkle = 0.55 + 0.45 * sin(phase * (2.0 + floor(h2 * 3.0)) + h.x * TAU * 3.0);
            let sz = mix(0.0045, 0.012, h2 * h2);
            let core = exp(-dist * dist / (sz * sz));

            // 4-point diffraction star flare on brightest sparks
            var flare = 0.0;
            if (h2 > 0.72) {
                flare = exp(-abs(du) * 140.0 - abs(dv) * 28.0) +
                        exp(-abs(dv) * 140.0 - abs(du) * 28.0);
                flare *= 0.42;
            }

            let sparkCol = mix(COL_GOLD, COL_WHITE_GOLD, smoothstep(0.4, 0.95, h2));
            acc += sparkCol * (core * 1.4 + flare) * twinkle;
        }
    }

    return acc * mix(0.65, 1.25, openAmt);
}

// ----------------------------------------------------------------------------
// Orbiting Arcane Runes around the Outer Rim
// ----------------------------------------------------------------------------
fn evalRimRunes(lp: vec2f, ab: vec2f, dEll: f32, phase: f32, openAmt: f32) -> vec3f {
    if (dEll < 0.04 || dEll > 0.40) { return vec3f(0.0); }

    let q = lp / max(ab, vec2f(1e-4));
    let ang = atan2(q.y, q.x);

    const N: f32 = 12.0;
    let uu = (ang + PI) / TAU * N;
    let baseIdx = floor(uu + 0.5);

    var col = vec3f(0.0);
    for (var k: i32 = -1; k <= 1; k = k + 1) {
        let idx = (baseIdx + f32(k) + N) - N * floor((baseIdx + f32(k) + N) / N);
        let a0 = (idx / N) * TAU - PI;

        // Subtle floating orbital oscillation (seamless 3s loop)
        let bobA = 0.035 * sin(phase + idx * 1.618);
        let bobR = 0.020 * cos(phase * 2.0 + idx * 2.399);
        let a = a0 + bobA;

        // Place rune at uniform offset outside ellipse perimeter
        let onEll = vec2f(cos(a), sin(a)) * ab;
        let outNormal = normalize(vec2f(cos(a) / max(ab.x, 1e-4), sin(a) / max(ab.y, 1e-4)));
        let runePos = onEll + outNormal * (0.195 + bobR);

        // Local upright-ish slightly tilted rune frame
        var rp = (lp - runePos) / 0.115;
        if (dot(rp, rp) > 1.8) { continue; }
        rp = rot2(0.18 * sin(phase + idx)) * rp;

        let gid = i32(idx - 4.0 * floor(idx / 4.0));
        let d = sdRune(rp, gid);

        let stroke = exp(-max(d - 0.022, 0.0) * 52.0);
        let halo = exp(-max(d, 0.0) * 10.5) * 0.38;
        let pulse = 0.72 + 0.28 * sin(phase * 2.0 - idx * 0.85);

        // Fade bottommost rune softly where it nears the floor
        let pCenter = getPortalCenter(ab);
        let floorFade = smoothstep(-pCenter.y + 0.05, -pCenter.y + 0.30, runePos.y);
        let rCol = mix(COL_GOLD, COL_WHITE_GOLD, stroke * 0.72);
        col += rCol * (stroke * 1.15 + halo) * pulse * floorFade;
    }

    return col * mix(0.6, 1.15, openAmt);
}

// ----------------------------------------------------------------------------
// Deep Swirling Vortex Interior (3-layer parallax for 3D tunnel depth)
// ----------------------------------------------------------------------------
fn evalVortexLayer(lp: vec2f, ab: vec2f, phase: f32, depthIdx: f32) -> vec3f {
    let q = lp / max(ab, vec2f(1e-4));
    let r = length(q);
    if (r >= 1.04) { return vec3f(0.0); }

    let ang = atan2(q.y, q.x);
    let rSafe = max(r, 0.035);

    // Logarithmic spiral coordinates (100% seamless in 3s via integer multiples of phase)
    let twist = 5.4 + depthIdx * 1.1;
    let s1 = ang + twist * log(rSafe) - phase * 2.0 + depthIdx * 1.4;
    let s2 = ang + (twist * 0.68) * log(rSafe) - phase * 1.0 - depthIdx * 0.9;

    // Periodic domain warp using cos/sin -> ZERO branch cut seam!
    let wCoord1 = vec2f(cos(s1), sin(s1)) * (1.85 + r * 1.4);
    let wCoord2 = vec2f(cos(s2), sin(s2)) * (2.60 + r * 1.8);
    let n1 = fbm4(wCoord1 + vec2f(r * 2.8, depthIdx * 3.1));
    let n2 = fbm4(wCoord2 - vec2f(r * 2.2, depthIdx * 1.7));

    // Crisp luminous swirling filament ribbons
    let rib1 = pow(clamp(0.5 + 0.5 * sin(s1 * 3.0 + n1 * 4.2), 0.0, 1.0), 4.5);
    let rib2 = pow(clamp(0.5 + 0.5 * sin(s2 * 5.0 + n2 * 3.4), 0.0, 1.0), 6.0);
    let fineStrand = pow(clamp(0.5 + 0.5 * sin(s1 * 9.0 + n1 * 5.5), 0.0, 1.0), 9.0);

    // Radial vortex ring envelope: bright swirling arms around a dark starry void core
    let outerFade = smoothstep(1.00, 0.84, r);
    let coreVoid = smoothstep(0.24, 0.58, r);
    let ringFocus = outerFade * coreVoid;

    // Color layering: cobalt outer aura -> turquoise-cyan bright filaments -> white-cyan crests
    var col = vec3f(0.0);
    col += COL_COBALT * (0.45 * n1 + 0.55 * rib1) * outerFade * smoothstep(0.18, 0.72, r);
    col += COL_CYAN * (rib1 * 0.95 + rib2 * 0.85) * ringFocus;
    col += vec3f(0.75, 0.98, 1.0) * fineStrand * ringFocus * 0.85;

    // Deep starry void core at the center of the portal
    if (depthIdx < 0.5) {
        // subtle rotation via periodic grid
        let starUV = rot2(0.35 * sin(phase)) * q * 16.0;
        let sid = floor(starUV);
        let sf = fract(starUV) - vec2f(0.5);
        let sh = hash22(sid + vec2f(19.3, 47.1));
        let sDist = length(sf - (sh - vec2f(0.5)) * 0.65);
        let star = smoothstep(0.11, 0.01, sDist) * step(0.84, sh.x);
        let tw = 0.5 + 0.5 * sin(phase * 2.0 + sh.y * TAU * 4.0);
        let coreMask = smoothstep(0.62, 0.16, r);
        col += mix(COL_CYAN, COL_WHITE_GOLD, sh.y) * star * tw * coreMask * 0.9;
    }

    return col;
}

// ----------------------------------------------------------------------------
// Complete Portal Plane & Parallax Volumetric Evaluation
// ----------------------------------------------------------------------------
fn evalPortal(ro: vec3f, rd: vec3f, maxT: f32, openAmt: f32, phase: f32, isReflection: bool) -> vec4f {
    // Intersect ray with portal plane z = 0
    if (abs(rd.z) < 1e-5) { return vec4f(0.0); }
    let t0 = -ro.z / rd.z;
    if (t0 <= 0.02 || t0 >= maxT) { return vec4f(0.0); }

    let hit0 = ro + rd * t0;
    let ab = getPortalAxes(openAmt);
    let pCenter = getPortalCenter(ab);
    let lp = hit0.xy - pCenter.xy;

    // Generous bounding reject (warmHalo decays to <0.001 well inside)
    if (abs(lp.x) > ab.x + 1.8 || abs(lp.y) > ab.y + 1.8) { return vec4f(0.0); }

    let dEll = sdEllipseApprox(lp, ab);
    let q = lp / max(ab, vec2f(1e-4));
    let eR = length(q);
    let ang = atan2(q.y, q.x);

    // Inside portal void opacity (blocks background behind the rift)
    let insideMask = smoothstep(0.015, -0.025, dEll);

    // Dark dimensional void base inside the portal
    let voidBase = mix(vec3f(0.010, 0.016, 0.045), COL_OBSIDIAN * 0.75, smoothstep(0.25, 0.95, eR));

    // 3-layer parallax swirling vortex inside the rift
    var vortex = vec3f(0.0);
    if (eR < 1.05) {
        let depthOffsets = array<f32, 3>(0.00, -0.10, -0.22);
        let weights = array<f32, 3>(0.62, 0.42, 0.28);

        for (var i: i32 = 0; i < 3; i = i + 1) {
            let ti = (depthOffsets[i] - ro.z) / rd.z;
            if (ti > 0.01) {
                let lpi = (ro + rd * ti).xy - pCenter.xy;
                vortex += evalVortexLayer(lpi, ab * (1.0 - f32(i) * 0.04), phase, f32(i)) * weights[i];
            }
        }
    }

    // ---- Blazing Incandescent White-Gold Event-Horizon Ring ----
    // Subtle azimuthal energy shimmer (seamless 3s loop)
    let rimPulse = 0.88 + 0.12 * sin(ang * 4.0 - phase * 2.0) * cos(ang * 7.0 + phase);
    let rimBright = mix(0.70, 1.32, openAmt) * rimPulse;

    // Multi-layered concentric golden filaments (signature detail from 10.png)
    let coreBand = exp(-pow(dEll / 0.024, 2.0));
    let innerWire1 = exp(-pow((dEll + 0.036) / 0.0075, 2.0));
    let innerWire2 = exp(-pow((dEll + 0.068) / 0.0055, 2.0));
    let outerWire = exp(-pow((dEll - 0.038) / 0.0070, 2.0));
    let warmHalo = exp(-abs(dEll) * 9.5) * 0.72 + exp(-abs(dEll) * 3.4) * 0.20;
    // Soft cyan-gold energy bridge right inside the golden ring
    let innerCyan = exp(-pow((dEll + 0.085) / 0.048, 2.0)) * insideMask;

    var rimCol = vec3f(0.0);
    rimCol += COL_WHITE_GOLD * (coreBand * 1.85 + innerWire1 * 1.15 + outerWire * 0.85) * rimBright;
    rimCol += COL_GOLD * (warmHalo * 1.15 + innerWire2 * 0.85) * rimBright;
    rimCol += COL_CYAN * innerCyan * 0.55 * mix(0.6, 1.1, openAmt);

    // Orbiting runes & sparkling stardust around the rim
    let runes = evalRimRunes(lp, ab, dEll, phase, openAmt);
    let sparks = select(evalRimSparks(lp, ab, dEll, phase, openAmt), evalRimSparks(lp, ab, dEll, phase, openAmt) * 0.65, isReflection);

    // Combine inside void + vortex + additive blazing ring, runes & sparks
    var col = (voidBase + vortex * mix(0.65, 1.20, openAmt)) * insideMask;
    col += rimCol + runes + sparks;

    // Floor clip: portal hovers just above y = 0 (cleanly fades below y = 0.02)
    let aboveFloor = smoothstep(-0.02, 0.04, hit0.y);
    col *= aboveFloor;
    let alpha = insideMask * aboveFloor;

    return vec4f(col, alpha);
}

// ----------------------------------------------------------------------------
// Cascading Golden Stardust Trail & Floor Runes on the Wet Obsidian Arena
// ----------------------------------------------------------------------------
fn evalFloorStardust(xz: vec2f, phase: f32, openAmt: f32) -> vec3f {
    // Graceful curving stream spilling from lower-right portal rim onto the floor
    var acc = vec3f(0.0);

    // Curved ribbon spine in xz plane: starts near (0.32, 0.08), arcs to (0.92, 0.55) then curls back
    let p = xz - vec2f(0.45, 0.32);
    let r = length(p);
    if (r < 1.15) {
        // Multi-scale sparkling dust cells along the floor trail
        for (var layer: i32 = 0; layer < 2; layer = layer + 1) {
            let fl = f32(layer);
            let scale = 12.0 + fl * 9.0;
            let g = xz * scale;
            let id = floor(g);
            let f = fract(g) - vec2f(0.5);
            let h = hash22(id + fl * 37.0);
            let h2 = hash21(id * 2.3 + fl * 13.0);

            // Spiral trail mask
            let wp = (id + h) / scale;
            let arcAng = atan2(wp.y - 0.34, wp.x - 0.42);
            let arcR = length(wp - vec2f(0.42, 0.34));
            var trailMask = exp(-pow((arcR - 0.36 - 0.08 * sin(arcAng * 2.0)) / 0.18, 2.0));
            trailMask *= smoothstep(-0.15, 0.35, wp.x) * smoothstep(-0.25, 0.10, wp.y);
            // Also scatter subtle sparks right under the portal base
            let basePool = exp(-dot(wp - vec2f(0.0, 0.25), wp - vec2f(0.0, 0.25)) * 2.4) * 0.55;
            let density = clamp(trailMask + basePool, 0.0, 1.0);

            if (density > 0.08 && h2 > 0.35) {
                let jitter = (h - vec2f(0.5)) * 0.72;
                let dist = length(f - jitter);
                let tw = 0.5 + 0.5 * sin(phase * 2.0 + h.x * TAU * 3.0);
                let sz = mix(0.06, 0.16, h2 * h2);
                let spark = exp(-dist * dist / (sz * sz));
                let sCol = mix(COL_GOLD, COL_WHITE_GOLD, smoothstep(0.5, 0.95, h2));
                acc += sCol * spark * tw * density * 1.45;
            }
        }
    }

    // Two crisp glowing arcane runes hovering/reflected on the wet floor (matching 10.png!)
    // Rune A: bottom-center-foreground
    {
        var rp = (xz - vec2f(-0.08, 0.82)) / 0.19;
        rp = rot2(0.28) * rp;
        if (dot(rp, rp) < 1.6) {
            let d = sdRune(rp, 0);
            let s = exp(-max(d - 0.025, 0.0) * 38.0);
            let h = exp(-max(d, 0.0) * 8.0) * 0.35;
            acc += mix(COL_GOLD, COL_WHITE_GOLD, s * 0.7) * (s * 1.25 + h) * (0.8 + 0.2 * sin(phase * 2.0));
        }
    }
    // Rune B: lower-right near stardust trail
    {
        var rp = (xz - vec2f(0.46, 0.52)) / 0.16;
        rp = rot2(-0.42) * rp;
        if (dot(rp, rp) < 1.6) {
            let d = sdRune(rp, 2);
            let s = exp(-max(d - 0.025, 0.0) * 38.0);
            let h = exp(-max(d, 0.0) * 8.0) * 0.35;
            acc += mix(COL_GOLD, COL_WHITE_GOLD, s * 0.7) * (s * 1.15 + h) * (0.8 + 0.2 * cos(phase * 2.0));
        }
    }

    return acc * mix(0.6, 1.15, openAmt);
}

// ----------------------------------------------------------------------------
// Environment / Studio Backdrop (rich atmospheric obsidian arena, never pure black)
// ----------------------------------------------------------------------------
fn evalEnvironment(rd: vec3f, lightMode: i32, openAmt: f32) -> vec3f {
    let elev = clamp(rd.y * 0.5 + 0.5, 0.0, 1.0);
    var bg = mix(COL_OBSIDIAN * 0.95, vec3f(0.055, 0.095, 0.19), smoothstep(0.42, 0.95, elev));

    // Soft cool studio overhead/side key reflection panels for wet tile readability
    let panelDir1 = normalize(vec3f(-0.65, 0.42, -0.62));
    let panelDir2 = normalize(vec3f(0.70, 0.34, -0.58));
    let p1 = pow(max(dot(rd, panelDir1), 0.0), 8.0);
    let p2 = pow(max(dot(rd, panelDir2), 0.0), 10.0);
    bg += vec3f(0.14, 0.22, 0.38) * p1 * 0.85;
    bg += vec3f(0.10, 0.18, 0.34) * p2 * 0.65;

    if (lightMode == 2) {
        // Grazing raking warm/cool rim
        let grazeDir = normalize(vec3f(0.92, 0.16, 0.35));
        bg += vec3f(0.28, 0.26, 0.24) * pow(max(dot(rd, grazeDir), 0.0), 12.0);
    } else if (lightMode == 3) {
        // Strong cool-cyan backlight behind portal
        let backDir = normalize(vec3f(0.08, 0.28, -0.95));
        bg += mix(COL_COBALT, COL_CYAN, 0.55) * pow(max(dot(rd, backDir), 0.0), 7.0) * 1.15;
    }

    // Subtle atmospheric portal aura glow in the background
    let toPortal = normalize(PORTAL_CENTER - vec3f(0.0, 1.4, 3.2));
    let aura = pow(max(dot(rd, toPortal), 0.0), 6.0);
    bg += mix(COL_COBALT, COL_GOLD, 0.22) * aura * 0.10 * mix(0.5, 1.0, openAmt);

    return bg;
}

// ----------------------------------------------------------------------------
// ACES Filmic Tone Mapping (Narkowicz fit, NaN-safe, smooth highlight roll-off)
// ----------------------------------------------------------------------------
fn acesToneMap(_arg_x: vec3f) -> vec3f {
    let x = max(_arg_x, vec3f(0.0));
    const a: f32 = 2.51;
    const b: f32 = 0.03;
    const c: f32 = 2.43;
    const d: f32 = 0.59;
    const e: f32 = 0.14;
    return clamp((x * (a * x + b)) / max(x * (c * x + d) + e, vec3f(1e-5)), vec3f(0.0), vec3f(1.0));
}

// ----------------------------------------------------------------------------
// Clay / Neutral Grayscale Study Renderer (uLightMode == 1)
// ----------------------------------------------------------------------------
fn renderClayMode(ro: vec3f, rd: vec3f, openAmt: f32, phase: f32) -> vec3f {
    let ab = getPortalAxes(openAmt);
    var t = 0.0;
    var hitMat = -1;
    for (var i: i32 = 0; i < 96; i = i + 1) {
        let p = ro + rd * t;
        let hit = mapClay(p, ab);
        let d = hit.d;
        if (d < 0.0018) {
            hitMat = hit.matId;
            break;
        }
        t += d * 0.85;
        if (t > 24.0) { break; }
    }

    let bg = vec3f(mix(0.10, 0.20, clamp(rd.y * 0.5 + 0.5, 0.0, 1.0)));
    if (hitMat < 0) { return bg; }

    let p = ro + rd * t;
    let N = calcClayNormal(p, ab);
    let V = -rd;

    let L1 = normalize(vec3f(-0.55, 0.72, 0.42));
    let L2 = normalize(vec3f(0.65, 0.45, -0.55));
    let diff1 = max(dot(N, L1), 0.0);
    let diff2 = max(dot(N, L2), 0.0);
    let H1 = normalize(L1 + V);
    let spec1 = pow(max(dot(N, H1), 0.0), 36.0);
    let fres = pow(1.0 - max(dot(N, V), 0.0), 4.0);

    var albedo = 0.42;
    if (hitMat == 0) {
        let fi = sampleFloor(p.xz);
        albedo = mix(0.36 + 0.08 * fi.tileId, 0.16, fi.grout);
    } else if (hitMat == 1) {
        albedo = 0.68;
    } else {
        albedo = 0.28;
    }

    var lum = albedo * (0.24 + 0.72 * diff1 + 0.28 * diff2) + spec1 * 0.24 + fres * 0.14;
    // Distance fog into neutral studio grey
    let fog = 1.0 - exp(-t * t * 0.008);
    lum = mix(lum, bg.x, fog);
    return vec3f(lum);
}

// ----------------------------------------------------------------------------
// Main
// ----------------------------------------------------------------------------
@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let res = max(u.res, vec2f(1.0));
    // WebGPU frag_coord.y is top-down; flip to match GLSL's bottom-up y.
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    let uv = (fc - 0.5 * res) / res.y;

    let openAmt = clamp(u.open, 0.0, 1.0);
    // Seamless 3.0-second loop phase
    let phase = fract(u.time / 3.0) * TAU;

    // Camera setup: 0 = Hero 3/4 view, 1 = ~2.5x macro close-up on rim, sparks & reflection
    var ro: vec3f;
    var ta: vec3f;
    var focal: f32;
    if (u.cam_mode == 1) {
        ro = vec3f(-0.68, 0.78, 1.56);
        ta = vec3f(0.16, 0.56, 0.04);
        focal = 2.35;
    } else {
        ro = vec3f(-1.18, 1.72, 4.18);
        ta = vec3f(0.00, 1.12, 0.00);
        focal = 1.58;
    }

    let cw = normalize(ta - ro);
    let cu = normalize(cross(cw, vec3f(0.0, 1.0, 0.0)));
    let cv = cross(cu, cw);
    let rd = normalize(uv.x * cu + uv.y * cv + focal * cw);

    // uLightMode == 1: Pure neutral grayscale clay study with emission muted
    if (u.light_mode == 1) {
        var clay = renderClayMode(ro, rd, openAmt, phase);
        clay = acesToneMap(clay);
        clay = pow(max(clay, vec3f(0.0)), vec3f(1.0 / 2.2));
        return vec4f(clay, 1.0);
    }

    // ------------------------------------------------------------------------
    // Trace Wet Tiled Obsidian Floor (y = 0 plane + heightfield refinement)
    // ------------------------------------------------------------------------
    var col = evalEnvironment(rd, u.light_mode, openAmt);
    var floorT = 1e5;

    if (rd.y < -1e-4) {
        let tPlane = -ro.y / rd.y;
        if (tPlane > 0.05 && tPlane < 32.0) {
            // 2-step heightfield refinement for accurate tile bevel parallax
            var tHit = tPlane;
            for (var i: i32 = 0; i < 3; i = i + 1) {
                let hp = ro + rd * tHit;
                let h = sampleFloor(hp.xz).height;
                tHit -= (hp.y - h) / min(rd.y, -0.05);
            }
            floorT = max(tHit, 0.05);
            let p = ro + rd * floorT;
            let fi = sampleFloor(p.xz);
            let N = calcFloorNormal(p);
            let V = -rd;
            let NdotV = max(dot(N, V), 0.0);

            // Wet obsidian base color (rich dark slate-indigo, darker in grout)
            var baseAlbedo = COL_OBSIDIAN * (0.85 + 0.45 * fi.tileId);
            baseAlbedo = mix(baseAlbedo, COL_OBSIDIAN * 0.42, fi.grout);

            // Schlick Fresnel modulated by puddle wetness
            let F0 = mix(0.045, 0.24, fi.wet);
            let fres = F0 + (1.0 - F0) * pow(1.0 - NdotV, 4.2);

            // Environment reflection on wet stone tiles
            let R = reflect(rd, N);
            let envRefl = evalEnvironment(R, u.light_mode, openAmt);

            // ---- Luminous Golden-Cyan Mirror Reflection of the Portal ----
            // Perturbed planar mirror reflection across the wet obsidian tiles
            let portalRefl = evalPortal(p + vec3f(0.0, 0.002, 0.0), R, 22.0, openAmt, phase, true);
            // Soft blurred reflection for damp non-puddle stone tiles
            let Rsoft = normalize(mix(reflect(rd, vec3f(0.0, 1.0, 0.0)), R, 0.45));
            let portalReflSoft = evalPortal(p + vec3f(0.0, 0.002, 0.0), Rsoft, 22.0, openAmt, phase, true);
            var reflPortalCol = mix(portalReflSoft.rgb * 0.58, portalRefl.rgb * 0.92, fi.wet);
            // Dampen reflection inside dry recessed grout seams
            reflPortalCol *= (1.0 - 0.72 * fi.grout);

            // ---- Direct Analytical Lighting from Portal & Arena Keys ----
            // 1) Lower golden event-horizon rim pool light
            let LgoldPos = vec3f(0.0, 0.24, 0.0);
            let toGold = LgoldPos - p;
            let dGold = length(toGold);
            let Lg = toGold / max(dGold, 1e-4);
            let attGold = 1.0 / (0.28 + 1.15 * dGold * dGold);
            let diffGold = max(dot(N, Lg), 0.0);
            let Hg = normalize(Lg + V);
            let specExp = mix(24.0, 160.0, fi.wet);
            let specGold = pow(max(dot(N, Hg), 0.0), specExp) * mix(0.35, 1.25, fi.wet);

            // 2) Swirling cyan vortex fill light
            let LcyanPos = PORTAL_CENTER;
            let toCyan = LcyanPos - p;
            let dCyan = length(toCyan);
            let Lc = toCyan / max(dCyan, 1e-4);
            let attCyan = 1.0 / (0.65 + 0.55 * dCyan * dCyan);
            let diffCyan = max(dot(N, Lc), 0.0);
            let Hc = normalize(Lc + V);
            let specCyan = pow(max(dot(N, Hc), 0.0), specExp * 0.65) * mix(0.25, 0.90, fi.wet);

            // 3) Mode-dependent studio key / grazing / backlight
            var Lkey = normalize(vec3f(-0.60, 0.55, -0.58));
            var LkeyCol = vec3f(0.22, 0.34, 0.56);
            if (u.light_mode == 2) {
                Lkey = normalize(vec3f(0.92, 0.16, 0.35));
                LkeyCol = vec3f(0.55, 0.50, 0.44);
            } else if (u.light_mode == 3) {
                Lkey = normalize(vec3f(0.08, 0.24, -0.96));
                LkeyCol = mix(COL_COBALT, COL_CYAN, 0.5) * 0.85;
            }
            let diffKey = max(dot(N, Lkey), 0.0);
            let Hk = normalize(Lkey + V);
            let specKey = pow(max(dot(N, Hk), 0.0), mix(18.0, 110.0, fi.wet)) * mix(0.22, 0.85, fi.wet);

            let openLum = mix(0.60, 1.25, openAmt);
            var floorCol = baseAlbedo * (0.38 + diffKey * LkeyCol * 1.4);
            floorCol += baseAlbedo * COL_GOLD * diffGold * attGold * 3.2 * openLum;
            floorCol += baseAlbedo * COL_CYAN * diffCyan * attCyan * 2.1 * openLum;

            // Specular & mirror reflections
            floorCol += LkeyCol * specKey * (1.0 - 0.5 * fi.grout);
            floorCol += COL_GOLD * specGold * attGold * 1.15 * openLum;
            floorCol += COL_CYAN * specCyan * attCyan * 0.85 * openLum;
            floorCol += envRefl * fres * mix(0.55, 1.15, fi.wet);
            floorCol += reflPortalCol * mix(0.32, 0.92, fres + fi.wet * 0.35);

            // Cascading golden stardust & glowing runes on the wet floor
            floorCol += evalFloorStardust(p.xz, phase, openAmt);

            // Atmospheric depth fade into dark obsidian horizon
            let fog = 1.0 - exp(-floorT * floorT * 0.0085);
            col = mix(floorCol, evalEnvironment(rd, u.light_mode, openAmt), fog);
        }
    }

    // ------------------------------------------------------------------------
    // Composite Standing Arcane Portal in Front of Floor/Backdrop
    // ------------------------------------------------------------------------
    let portal = evalPortal(ro, rd, floorT, openAmt, phase, false);
    // Inside the elliptical rift replaces background with deep starry void + vortex,
    // while outer glowing rim, runes, and sparks blend additively over the arena!
    col = col * (1.0 - portal.a) + portal.rgb;

    // Subtle volumetric golden-cyan bloom glow around the portal in screen/ray space
    let ab = getPortalAxes(openAmt);
    let pCenter = getPortalCenter(ab);
    let toC = pCenter - ro;
    let proj = dot(toC, rd);
    if (proj > 0.0 && proj < floorT + 1.5) {
        let closest = ro + rd * proj;
        let dp = (closest.xy - pCenter.xy) / max(ab, vec2f(1e-4));
        let rDist = length(dp);
        let glow = exp(-abs(rDist - 1.0) * 3.8) * exp(-abs(closest.z) * 1.8);
        col += mix(COL_GOLD, COL_CYAN, 0.25) * glow * 0.12 * mix(0.55, 1.1, openAmt);
    }

    // Gentle vignette that keeps corners richly lit (never crushed to pure black)
    let vig = 1.0 - 0.18 * dot(uv, uv);
    col *= vig;

    // Gentle exposure & ACES filmic tone mapping (0% NaN, <1% clipped, <2% black)
    col *= 0.88;
    // Subtle ambient obsidian floor lift to ensure zero crushed black pixels without washing out shadows
    col = max(col, COL_OBSIDIAN * 0.12);
    col = acesToneMap(col);
    col = pow(max(col, vec3f(0.0)), vec3f(1.0 / 2.2));

    return vec4f(col, 1.0);
}
