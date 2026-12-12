// 01_arcane_slash_arc.wgsl
// Sweeping 3D crescent arcane sword-slash ribbon above a dark wet tiled
// obsidian arena floor. Ported faithfully from vfx_palette/lib/01_arcane_slash_arc.glsl.
// Unified Arcane Palette:
//   Obsidian floor : vec3(0.03, 0.05, 0.12)
//   Deep cobalt    : vec3(0.08, 0.32, 0.98)
//   Luminous cyan  : vec3(0.10, 0.85, 1.00)
//   Warm gold      : vec3(1.00, 0.68, 0.18)
//   White-gold core: vec3(1.00, 0.96, 0.86)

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

const COL_OBSIDIAN: vec3f = vec3f(0.03, 0.05, 0.12);
const COL_COBALT: vec3f = vec3f(0.08, 0.32, 0.98);
const COL_CYAN: vec3f = vec3f(0.10, 0.85, 1.00);
const COL_GOLD: vec3f = vec3f(1.00, 0.68, 0.18);
const COL_CORE: vec3f = vec3f(1.00, 0.96, 0.86);

fn mod_(x: f32, y: f32) -> f32 { return x - y * floor(x / y); }

// Smooth 3-second loop phase in [0, 1)
fn loopPhase() -> f32 {
    return fract(u.time / 3.0);
}

fn rot2(a: f32) -> mat2x2f {
    let c = cos(a);
    let s = sin(a);
    return mat2x2f(c, -s, s, c);
}

fn hash11(p_in: f32) -> f32 {
    var p = fract(p_in * 0.1031);
    p = p * (p + 33.33);
    p = p * (p + p);
    return fract(p);
}

fn hash21(p: vec2f) -> f32 {
    var p3 = fract(p.xyx * 0.1031);
    p3 = p3 + vec3f(dot(p3, p3.yzx + 33.33));
    return fract((p3.x + p3.y) * p3.z);
}

fn hash22(p: vec2f) -> vec2f {
    var p3 = fract(p.xyx * vec3f(0.1031, 0.1030, 0.0973));
    p3 = p3 + vec3f(dot(p3, p3.yzx + 33.33));
    return fract((p3.xx + p3.yz) * p3.zy);
}

fn hash31(p_in: vec3f) -> f32 {
    var p3 = fract(p_in * 0.1031);
    p3 = p3 + vec3f(dot(p3, p3.zyx + 31.32));
    return fract((p3.x + p3.y) * p3.z);
}

fn vnoise2(p: vec2f) -> f32 {
    let i = floor(p);
    let f = fract(p);
    let uu = f * f * (3.0 - 2.0 * f);
    let a = hash21(i);
    let b = hash21(i + vec2f(1.0, 0.0));
    let c = hash21(i + vec2f(0.0, 1.0));
    let d = hash21(i + vec2f(1.0, 1.0));
    return mix(mix(a, b, uu.x), mix(c, d, uu.x), uu.y);
}

fn vnoise3(p: vec3f) -> f32 {
    let i = floor(p);
    let f = fract(p);
    let uu = f * f * (3.0 - 2.0 * f);
    let n000 = hash31(i + vec3f(0.0, 0.0, 0.0));
    let n100 = hash31(i + vec3f(1.0, 0.0, 0.0));
    let n010 = hash31(i + vec3f(0.0, 1.0, 0.0));
    let n110 = hash31(i + vec3f(1.0, 1.0, 0.0));
    let n001 = hash31(i + vec3f(0.0, 0.0, 1.0));
    let n101 = hash31(i + vec3f(1.0, 0.0, 1.0));
    let n011 = hash31(i + vec3f(0.0, 1.0, 1.0));
    let n111 = hash31(i + vec3f(1.0, 1.0, 1.0));
    let nx00 = mix(n000, n100, uu.x);
    let nx10 = mix(n010, n110, uu.x);
    let nx01 = mix(n001, n101, uu.x);
    let nx11 = mix(n011, n111, uu.x);
    return mix(mix(nx00, nx10, uu.y), mix(nx01, nx11, uu.y), uu.z);
}

fn fbm2(p_in: vec2f) -> f32 {
    var v = 0.0;
    var a = 0.5;
    var p = p_in;
    let m = mat2x2f(0.8, 0.6, -0.6, 0.8);
    for (var i: i32 = 0; i < 4; i = i + 1) {
        v = v + a * vnoise2(p);
        p = m * p * 2.03 + vec2f(17.1, 31.7);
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
        p = p * 2.07 + vec3f(11.3, 23.7, 7.1);
        a = a * 0.5;
    }
    return v;
}

// Smooth periodic 3D turbulence using two time-blended scrolling layers
// so the 3-second loop is 100% seamless.
fn periodicTurb3(p: vec3f, flow: vec3f, phase: f32) -> f32 {
    let p0 = fract(phase);
    let p1 = fract(phase + 0.5);
    let w0 = 1.0 - abs(2.0 * p0 - 1.0);
    let w1 = 1.0 - w0;
    let n0 = fbm3(p + flow * p0);
    let n1 = fbm3(p + flow * p1 + vec3f(19.3, 7.7, 13.1));
    return n0 * w0 + n1 * w1;
}

fn smin(a: f32, b: f32, k: f32) -> f32 {
    let h = clamp(0.5 + 0.5 * (b - a) / max(k, 1e-4), 0.0, 1.0);
    return mix(b, a, h) - k * h * (1.0 - h);
}

// ============================================================================
// ARC COORDINATE FRAME
// ============================================================================

const ARC_CENTER: vec3f = vec3f(-0.02, 0.78, -0.06);

struct ArcBasis {
    ax: vec3f,
    ay: vec3f,
    az: vec3f,
};

fn getArcBasis() -> ArcBasis {
    let ay = normalize(vec3f(0.22, 0.90, 0.37));
    let ax = normalize(cross(ay, vec3f(0.0, 0.0, 1.0)));
    let az = normalize(cross(ax, ay));
    var b: ArcBasis;
    b.ax = ax;
    b.ay = ay;
    b.az = az;
    return b;
}

fn worldToArc(p: vec3f) -> vec3f {
    let b = getArcBasis();
    let d = p - ARC_CENTER;
    return vec3f(dot(d, b.ax), dot(d, b.ay), dot(d, b.az));
}

fn arcToWorld(q: vec3f) -> vec3f {
    let b = getArcBasis();
    return ARC_CENTER + b.ax * q.x + b.ay * q.y + b.az * q.z;
}

const ARC_START: f32 = 0.25;
const ARC_SPAN: f32 = 4.25;

fn arcRadius(s: f32) -> f32 {
    var r = 1.18 - 0.12 * s;
    let tipCurve = smoothstep(0.22, 0.0, s);
    r = r + 0.07 * tipCurve * (1.0 - 0.85 * tipCurve);
    return r;
}

fn slashAnimOffset() -> f32 {
    let ph = loopPhase();
    return 0.06 * sin(TAU * ph);
}

fn arcPointWorld(s: f32) -> vec3f {
    let theta = ARC_START + slashAnimOffset() + s * ARC_SPAN;
    let r = arcRadius(s);
    var lift = 0.04 * sin(s * PI * 1.5) - 0.06 * smoothstep(0.25, 0.0, s);
    lift = lift + 0.10 * pow(clamp(1.0 - s / 0.14, 0.0, 1.0), 2.2);
    let q = vec3f(r * cos(theta), lift, r * sin(theta));
    return arcToWorld(q);
}

struct ArcCoord {
    s: f32,
    sRaw: f32,
    dr: f32,
    dy: f32,
    over: f32,
};

fn evalArcCoord(p: vec3f) -> ArcCoord {
    let q = worldToArc(p);
    let r = length(q.xz);
    let ang = atan2(q.z, q.x);
    let a0 = ARC_START + slashAnimOffset();
    let dAng = mod_(ang - a0 + 0.65, TAU) - 0.65;
    let sRaw = dAng / ARC_SPAN;
    let s = clamp(sRaw, 0.0, 1.0);
    let r0 = arcRadius(s);
    var lift = 0.04 * sin(s * PI * 1.5) - 0.06 * smoothstep(0.25, 0.0, s);
    lift = lift + 0.10 * pow(clamp(1.0 - s / 0.14, 0.0, 1.0), 2.2);

    var over = 0.0;
    if (sRaw < 0.0) {
        over = -sRaw * ARC_SPAN * r0;
    } else if (sRaw > 1.0) {
        over = (sRaw - 1.0) * ARC_SPAN * r0;
    }

    var ac: ArcCoord;
    ac.s = s;
    ac.sRaw = sRaw;
    ac.dr = r - r0;
    ac.dy = q.y - lift;
    ac.over = over;
    return ac;
}

// ============================================================================
// WET OBSIDIAN TILED FLOOR SDF & SURFACE ATTRIBUTES
// ============================================================================

struct FloorInfo {
    grout: f32,
    bevel: f32,
    wetness: f32,
    tileId: f32,
    microBump: f32,
    height: f32,
};

fn evalFloorInfo(xz: vec2f) -> FloorInfo {
    let uv = rot2(0.59) * xz;
    let tileScale = 0.92;
    let g = uv / tileScale;
    let id = floor(g);
    let f = fract(g) - 0.5;
    let af = abs(f);

    let tileHash = hash21(id);
    let edgeDist = 0.5 - max(af.x, af.y);
    let grout = 1.0 - smoothstep(0.010, 0.024, edgeDist);
    let bevel = smoothstep(0.012, 0.052, edgeDist);

    let puddleNoise = fbm2(xz * 0.72 + vec2f(2.4, -1.7));
    let puddleDetail = fbm2(xz * 2.15 + vec2f(-5.1, 3.3));
    var wet = smoothstep(0.36, 0.64, puddleNoise * 0.78 + puddleDetail * 0.22 + 0.12 * (1.0 - bevel));
    let centerWet = exp(-dot(xz - vec2f(0.4, 0.5), xz - vec2f(0.4, 0.5)) * 0.22);
    wet = clamp(wet + 0.25 * centerWet, 0.0, 1.0);

    let grain = fbm2(uv * 9.5 + tileHash * 13.7) * 0.65 + vnoise2(uv * 24.0) * 0.35;
    let perTileH = (tileHash - 0.5) * 0.005;

    var fi: FloorInfo;
    fi.grout = grout;
    fi.bevel = bevel;
    fi.wetness = wet;
    fi.tileId = tileHash;
    fi.microBump = grain;
    fi.height = perTileH - grout * 0.016 - (1.0 - bevel) * 0.005 + (grain - 0.5) * 0.004 * (1.0 - wet * 0.85);
    return fi;
}

fn sdFloor(p: vec3f) -> f32 {
    let fi = evalFloorInfo(p.xz);
    return p.y - fi.height;
}

// ============================================================================
// SOLID SCULPTED ARCANE CRESCENT BLADE, COLLAR & RIBBON CORE SDF
// ============================================================================

fn mapScene(p: vec3f) -> vec2f {
    let dFloor = sdFloor(p);
    var res = vec2f(dFloor, 1.0);

    if (length(p - ARC_CENTER) > 2.25) {
        return res;
    }

    let ac = evalArcCoord(p);
    let s = ac.s;
    let openW = 1.0 + 0.32 * clamp(u.open, 0.0, 1.0);

    let tipTaper = pow(smoothstep(0.0, 0.16, s), 0.72);
    let cpq = (s - 0.185) / 0.025;
    let collarPinch = 1.0 - 0.25 * exp(-(cpq * cpq));
    let bodyWidth = mix(0.115, 0.075, smoothstep(0.18, 0.65, s)) * openW;
    let tailTaper = smoothstep(0.90, 0.55, s);
    var halfW = bodyWidth * tipTaper * collarPinch * tailTaper;
    halfW = max(halfW, 0.001);

    var halfT = mix(0.024, 0.010, smoothstep(0.18, 0.75, s)) * tipTaper * tailTaper;
    halfT = max(halfT, 0.001);

    let bank = mix(0.32, 0.55, smoothstep(0.18, 0.70, s));
    let cs = rot2(bank) * vec2f(ac.dr, ac.dy);

    var dDiamond = (abs(cs.x) / halfW + abs(cs.y) / halfT - 1.0) * min(halfW, halfT) * 0.72;
    let fullerMask = smoothstep(0.17, 0.22, s) * smoothstep(0.55, 0.38, s);
    let fq = cs.x / (halfW * 0.28 + 1e-4);
    let fuller = exp(-(fq * fq)) * 0.004 * fullerMask;
    dDiamond = dDiamond - fuller;

    var dBlade = length(vec2f(max(dDiamond, 0.0), ac.over)) + min(dDiamond, 0.0);
    dBlade = max(dBlade, (ac.sRaw - 0.88) * ARC_SPAN * 1.1);

    let bladeMat = select(4.0, 2.0, s < 0.185);
    if (dBlade < res.x) {
        res = vec2f(dBlade, bladeMat);
    }

    let sCollar = 0.188;
    let dsCol = (ac.sRaw - sCollar) * ARC_SPAN * arcRadius(sCollar);
    if (abs(dsCol) < 0.28 && abs(ac.dr) < 0.35 && abs(ac.dy) < 0.25) {
        let c2 = rot2(0.32) * vec2f(ac.dr, ac.dy);
        let dCollarCore = length(vec3f(dsCol * 1.35, c2.x * 0.92, c2.y * 1.65)) - 0.068;
        let wingSpan = abs(c2.x);
        let wingCurve = dsCol - 0.055 * sin(c2.x * 9.5) - 0.03 * wingSpan;
        let wingR = mix(0.026, 0.010, smoothstep(0.04, 0.19, wingSpan));
        var dWings = length(vec2f(wingCurve, c2.y * 1.35)) - wingR;
        dWings = max(dWings, wingSpan - 0.195);
        let dFinial = length(vec3f(dsCol - 0.04 * sign(c2.x), abs(c2.x) - 0.195, c2.y)) - 0.022;
        var dCollar = smin(dCollarCore, dWings, 0.022);
        dCollar = smin(dCollar, dFinial, 0.015);
        if (dCollar < res.x) {
            res = vec2f(dCollar, 3.0);
        }
    }

    return res;
}

fn calcNormal(p: vec3f) -> vec3f {
    let eps = 0.0012;
    let k = vec2f(1.0, -1.0);
    return normalize(
        vec3f(k.x, k.y, k.y) * mapScene(p + vec3f(k.x, k.y, k.y) * eps).x +
        vec3f(k.y, k.y, k.x) * mapScene(p + vec3f(k.y, k.y, k.x) * eps).x +
        vec3f(k.y, k.x, k.y) * mapScene(p + vec3f(k.y, k.x, k.y) * eps).x +
        vec3f(k.x, k.x, k.x) * mapScene(p + vec3f(k.x, k.x, k.x) * eps).x
    );
}

fn calcFloorNormal(p: vec3f, fi: FloorInfo) -> vec3f {
    let e = 0.003;
    let hx = evalFloorInfo(p.xz + vec2f(e, 0.0)).height - fi.height;
    let hz = evalFloorInfo(p.xz + vec2f(0.0, e)).height - fi.height;
    let flatScale = mix(1.0, 0.22, fi.wetness * fi.bevel);
    return normalize(vec3f(-hx * flatScale, e, -hz * flatScale));
}

// ============================================================================
// PROCEDURAL ARCANE RUNE GLYPHS
// ============================================================================

fn sdSegment2(p: vec2f, a: vec2f, b: vec2f) -> f32 {
    let pa = p - a;
    let ba = b - a;
    let h = clamp(dot(pa, ba) / max(dot(ba, ba), 1e-6), 0.0, 1.0);
    return length(pa - ba * h);
}

fn evalRuneGlyph(uv: vec2f, ty: i32) -> f32 {
    var d = 10.0;
    if (ty == 0) {
        let a = abs(uv);
        let star = abs(pow(max(a.x, 1e-4), 0.62) + pow(max(a.y, 1e-4), 0.62) - 0.72);
        d = star * 0.48;
        d = min(d, length(uv) - 0.09);
    } else if (ty == 1) {
        let topBar = sdSegment2(uv, vec2f(-0.55, 0.58), vec2f(0.55, 0.58));
        let botBar = sdSegment2(uv, vec2f(-0.55, -0.58), vec2f(0.55, -0.58));
        var leftCurve = abs(uv.x + 0.34 - 0.16 * uv.y * uv.y);
        leftCurve = max(leftCurve, abs(uv.y) - 0.58);
        var rightCurve = abs(uv.x - 0.34 + 0.16 * uv.y * uv.y);
        rightCurve = max(rightCurve, abs(uv.y) - 0.58);
        let midBar = sdSegment2(uv, vec2f(-0.22, 0.0), vec2f(0.22, 0.0));
        d = min(min(topBar, botBar), min(min(leftCurve, rightCurve), midBar));
    } else {
        let ring = abs(length(uv) - 0.50);
        let crossV = sdSegment2(uv, vec2f(0.0, -0.72), vec2f(0.0, 0.72));
        let crossH = sdSegment2(uv, vec2f(-0.62, 0.12), vec2f(0.62, 0.12));
        d = min(ring, min(crossV, crossH));
    }
    return smoothstep(0.11, 0.025, d);
}

// ============================================================================
// VOLUMETRIC ARCANE ENERGY SWEEP + WISPY FILAMENTS + SPARKS + RUNES
// ============================================================================

fn evalVolumetricVFX(ro: vec3f, rd: vec3f, tMax: f32, steps: i32, isRefl: bool, fc: vec2f) -> vec3f {
    if (u.light_mode == 1) {
        return vec3f(0.0);
    }

    let oc = ro - ARC_CENTER;
    let b = dot(oc, rd);
    let c = dot(oc, oc) - 2.15 * 2.15;
    let disc = b * b - c;
    if (disc < 0.0) { return vec3f(0.0); }

    let sq = sqrt(disc);
    let t0 = max(0.02, -b - sq);
    let t1 = min(tMax, -b + sq);
    if (t1 <= t0) { return vec3f(0.0); }

    let phase = loopPhase();
    let openAmt = clamp(u.open, 0.0, 1.0);
    let widthBoost = 1.0 + 0.45 * openAmt;
    let emberBoost = 1.0 + 0.65 * openAmt;

    let jitter = hash21(fc + select(vec2f(0.0), vec2f(37.0, 19.0), isRefl));
    let dt = (t1 - t0) / f32(steps);
    var t = t0 + dt * jitter;

    var accum = vec3f(0.0);

    for (var i: i32 = 0; i < 56; i = i + 1) {
        if (i >= steps) { break; }
        let p = ro + rd * t;
        if (!isRefl && p.y < 0.0) {
            t = t + dt;
            continue;
        }

        let ac = evalArcCoord(p);
        let s = ac.s;

        var ribbonW = mix(0.22, 0.34, smoothstep(0.15, 0.72, s)) * widthBoost;
        ribbonW = ribbonW * smoothstep(0.0, 0.06, s) * smoothstep(1.0, 0.78, s);
        let ribbonH = mix(0.11, 0.19, smoothstep(0.15, 0.72, s)) * widthBoost;

        let bank = mix(0.32, 0.55, smoothstep(0.18, 0.70, s));
        let cs = rot2(bank) * vec2f(ac.dr, ac.dy);

        let quickR2 = cs.x * cs.x + cs.y * cs.y + ac.over * ac.over;
        if (quickR2 < 0.42) {
            let flowCoord = vec3f(s * 7.5, cs.x * 4.5, cs.y * 5.0);
            let turb = periodicTurb3(flowCoord, vec3f(-3.2, 0.9, 0.6), phase);
            let turb2 = periodicTurb3(flowCoord * 1.9 + vec3f(4.1, 1.7, 2.3), vec3f(-5.0, -1.2, 0.8), phase);

            var wcs = cs;
            wcs.x = wcs.x + (turb - 0.5) * 0.20 * smoothstep(0.12, 0.45, s);
            wcs.y = wcs.y + (turb2 - 0.5) * 0.14 * smoothstep(0.10, 0.45, s);

            let ellip = (wcs.x * wcs.x) / max(ribbonW * ribbonW, 1e-4)
                      + (wcs.y * wcs.y) / max(ribbonH * ribbonH, 1e-4)
                      + (ac.over * ac.over) * 18.0;

            let env = exp(-ellip * 2.2);
            let wisps = smoothstep(0.28, 0.82, turb * 0.65 + turb2 * 0.35);
            let volDens = env * (0.35 + 1.15 * wisps);

            let cTip = mix(COL_CORE, COL_GOLD, smoothstep(0.04, 0.22, ellip));
            let cMid = mix(COL_CYAN, COL_COBALT, smoothstep(0.22, 0.54, s));
            let cTail = mix(COL_COBALT, vec3f(0.04, 0.12, 0.55), smoothstep(0.68, 1.0, s));

            var energyCol = mix(cTip, cMid, smoothstep(0.14, 0.24, s));
            energyCol = mix(energyCol, cTail, smoothstep(0.48, 0.78, s));

            let tipGlow = exp(-(cs.x * cs.x * 36.0 + cs.y * cs.y * 55.0 + ac.over * ac.over * 45.0))
                        * smoothstep(0.24, 0.02, s) * smoothstep(-0.02, 0.03, ac.sRaw);
            var tipAura = mix(COL_GOLD, COL_CORE, clamp(tipGlow * 1.4, 0.0, 1.0)) * tipGlow * 2.6;

            let collarBurst = exp(-(((ac.sRaw - 0.175) * (ac.sRaw - 0.175)) * 260.0 + cs.x * cs.x * 26.0 + cs.y * cs.y * 32.0));
            tipAura = tipAura + mix(COL_GOLD, COL_CORE, 0.55) * collarBurst * (2.4 * emberBoost);

            let veinMask = smoothstep(0.20, 0.28, s) * smoothstep(0.90, 0.72, s);
            let jx = (vnoise2(vec2f(s * 24.0 - phase * 6.0, 3.1)) - 0.5) * 0.085
                   + (vnoise2(vec2f(s * 52.0 - phase * 12.0, 9.7)) - 0.5) * 0.035;
            let jy = (vnoise2(vec2f(s * 26.0 - phase * 6.0, 11.4)) - 0.5) * 0.055;
            let dVein = length(vec2f(cs.x - jx, cs.y - jy));
            let vein = exp(-dVein * dVein * 2800.0) * veinMask;
            let veinHalo = exp(-dVein * dVein * 260.0) * veinMask * 0.45;
            let veinCol = mix(COL_CYAN, vec3f(0.82, 0.94, 1.0), 0.72) * (vein * 3.8 + veinHalo);

            let sparkCoord = vec3f(s * 22.0 - phase * 2.0, ac.dr * 13.0, ac.dy * 13.0);
            let sid = floor(sparkCoord);
            let sf = fract(sparkCoord) - 0.5;
            let sh = hash31(sid);
            let sparkEnv = exp(-(ac.dr * ac.dr * 5.2 + ac.dy * ac.dy * 10.5 + ac.over * ac.over * 12.0));
            let sdiff = (s - 0.14) / 0.14;
            let tipSparkBoost = 1.0 + 2.2 * exp(-(sdiff * sdiff));
            let sparkThresh = mix(0.76, 0.62, openAmt);
            var sparkCol = vec3f(0.0);
            if (sh > sparkThresh && sparkEnv > 0.04) {
                let jitterP = vec3f(
                    hash31(sid + 1.3) - 0.5,
                    hash31(sid + 2.7) - 0.5,
                    hash31(sid + 4.1) - 0.5
                ) * 0.68;
                let sd = length(sf - jitterP);
                let twinkle = 0.55 + 0.45 * sin(TAU * (phase + sh * 3.0));
                let pt = exp(-sd * sd * 135.0) * twinkle * sparkEnv * tipSparkBoost;
                sparkCol = mix(COL_GOLD, COL_CORE, smoothstep(0.84, 0.98, sh)) * pt * (3.6 * emberBoost);
            }

            let ribbonGain = select(1.35, 1.55, isRefl);
            accum = accum + (energyCol * volDens * ribbonGain + tipAura + veinCol + sparkCol) * dt;
        }

        t = t + dt;
    }

    let runeCount = select(12, 8, isRefl);
    for (var i: i32 = 0; i < 12; i = i + 1) {
        if (i >= runeCount) { break; }
        let fi = f32(i);
        let sBase = mix(0.08, 0.90, fi / 11.0);
        let drift = 0.018 * sin(TAU * (phase + fi * 0.17));
        let sR = clamp(sBase + drift, 0.04, 0.94);

        let center = arcPointWorld(sR);
        let b = getArcBasis();
        let theta = ARC_START + slashAnimOffset() + sR * ARC_SPAN;
        let radDir = b.ax * cos(theta) + b.az * sin(theta);
        let side = select(-0.55, 1.0, mod_(fi, 2.0) < 0.5);
        let rOff = mix(0.24, 0.36, hash11(fi * 3.7 + 1.1)) * side;
        let yOff = (hash11(fi * 5.3 + 2.1) - 0.42) * 0.18 + 0.025 * cos(TAU * (phase + fi * 0.23));
        var runePos = center + radDir * rOff + b.ay * yOff;
        runePos = vec3f(runePos.x, max(runePos.y, 0.09), runePos.z);

        let rNorm = normalize(mix(-rd, vec3f(0.0, 1.0, 0.0), 0.25));
        let denom = dot(rd, rNorm);
        if (abs(denom) > 1e-4) {
            let tHit = dot(runePos - ro, rNorm) / denom;
            if (tHit > 0.05 && tHit < tMax) {
                let hitP = ro + rd * tHit;
                let dP = hitP - runePos;
                let size = mix(0.058, 0.082, hash11(fi * 7.1 + 0.5)) * (1.0 + 0.18 * openAmt);
                if (dot(dP, dP) < size * size * 1.45) {
                    let uDir = normalize(cross(vec3f(0.0, 1.0, 0.0), rNorm));
                    let vDir = cross(rNorm, uDir);
                    var ruv = vec2f(dot(dP, uDir), dot(dP, vDir)) / size;
                    ruv = rot2(0.35 * sin(TAU * phase + fi)) * ruv;
                    let rType = i32(mod_(fi, 3.0));
                    let glyph = evalRuneGlyph(ruv, rType);
                    let halo = exp(-dot(ruv, ruv) * 2.2) * 0.22;
                    let pulse = 0.72 + 0.28 * sin(TAU * (phase + fi * 0.31));
                    let fade = smoothstep(0.95, 0.70, sR);
                    let rCol = mix(COL_GOLD, COL_CORE, glyph * 0.65) * (glyph * 2.4 + halo) * pulse * fade * emberBoost;
                    accum = accum + rCol * select(1.0, 0.78, isRefl);
                }
            }
        }
    }

    return accum;
}

// ============================================================================
// PBR LIGHTING & STUDIO ENVIRONMENT
// ============================================================================

fn D_GGX(NoH: f32, rough: f32) -> f32 {
    let a = max(rough * rough, 0.002);
    let a2 = a * a;
    let d = NoH * NoH * (a2 - 1.0) + 1.0;
    return a2 / max(PI * d * d, 1e-6);
}

fn G_SchlickGGX(NoV: f32, NoL: f32, rough: f32) -> f32 {
    let r = rough + 1.0;
    let k = (r * r) / 8.0;
    let gv = NoV / max(NoV * (1.0 - k) + k, 1e-5);
    let gl = NoL / max(NoL * (1.0 - k) + k, 1e-5);
    return gv * gl;
}

fn F_Schlick(cosTheta: f32, F0: vec3f) -> vec3f {
    return F0 + (vec3f(1.0) - F0) * pow(clamp(1.0 - cosTheta, 0.0, 1.0), 5.0);
}

fn evalLightPBR(N: vec3f, V: vec3f, L: vec3f, lightCol: vec3f, albedo: vec3f, rough: f32, metal: f32) -> vec3f {
    let NoL = max(dot(N, L), 0.0);
    if (NoL <= 0.0) { return vec3f(0.0); }
    let NoV = max(dot(N, V), 1e-4);
    let H = normalize(V + L);
    let NoH = max(dot(N, H), 0.0);
    let VoH = max(dot(V, H), 0.0);

    let F0 = mix(vec3f(0.04), albedo, metal);
    let F = F_Schlick(VoH, F0);
    let D = D_GGX(NoH, rough);
    let G = G_SchlickGGX(NoV, NoL, rough);

    let spec = (D * G * F) / max(4.0 * NoV * NoL, 1e-4);
    let kD = (vec3f(1.0) - F) * (1.0 - metal);
    let diff = kD * albedo / PI;
    return (diff + spec) * lightCol * NoL;
}

fn evalStudioEnv(dir: vec3f, lightMode: i32) -> vec3f {
    let y = clamp(dir.y, 0.0, 1.0);
    if (lightMode == 1) {
        let softbox = smoothstep(0.35, 0.85, dot(dir, normalize(vec3f(0.35, 0.78, 0.52))));
        let rimBox = smoothstep(0.45, 0.90, dot(dir, normalize(vec3f(-0.65, 0.55, -0.52))));
        let v = mix(0.14, 0.34, y) + 0.55 * softbox + 0.25 * rimBox;
        return vec3f(v);
    }

    let base = mix(COL_OBSIDIAN * 0.42, vec3f(0.032, 0.052, 0.105), pow(y, 0.72));

    let strip1 = smoothstep(0.52, 0.94, dot(dir, normalize(vec3f(0.28, 0.62, -0.73))));
    let strip2 = smoothstep(0.60, 0.95, dot(dir, normalize(vec3f(-0.55, 0.48, -0.68))));
    let strip3 = smoothstep(0.50, 0.90, dot(dir, normalize(vec3f(0.75, 0.35, -0.55))));

    var skyCol = base
        + vec3f(0.22, 0.32, 0.48) * strip1 * 0.55
        + vec3f(0.12, 0.21, 0.38) * strip2 * 0.42
        + vec3f(0.16, 0.25, 0.40) * strip3 * 0.36;

    if (lightMode == 2) {
        let graze = smoothstep(0.58, 0.96, dot(dir, normalize(vec3f(0.82, 0.20, -0.52))));
        skyCol = skyCol + vec3f(0.38, 0.44, 0.58) * graze;
    } else if (lightMode == 3) {
        let back = smoothstep(0.45, 0.92, dot(dir, normalize(vec3f(-0.15, 0.35, -0.92))));
        skyCol = skyCol + mix(COL_CYAN, vec3f(0.65, 0.80, 0.98), 0.50) * back * 0.78;
    }
    return skyCol;
}

// ============================================================================
// RAYMARCHING & SHADING
// ============================================================================

fn raymarch(ro: vec3f, rd: vec3f, tMax: f32) -> vec2f {
    var t = 0.02;
    for (var i: i32 = 0; i < 96; i = i + 1) {
        let p = ro + rd * t;
        let h = mapScene(p);
        if (h.x < 0.0012 * (1.0 + t * 0.25)) {
            return vec2f(t, h.y);
        }
        t = t + clamp(h.x * 0.85, 0.004, 0.25);
        if (t > tMax) { break; }
    }
    return vec2f(-1.0, 0.0);
}

fn evalArcaneSpill(p: vec3f, N: vec3f, V: vec3f, albedo: vec3f, rough: f32, metal: f32) -> vec3f {
    if (u.light_mode == 1) { return vec3f(0.0); }
    let openBoost = 1.0 + 0.35 * clamp(u.open, 0.0, 1.0);
    var total = vec3f(0.0);

    var sPos = array<f32, 6>(0.06, 0.16, 0.28, 0.44, 0.62, 0.80);
    for (var i: i32 = 0; i < 6; i = i + 1) {
        let s = sPos[i];
        let lPos = arcPointWorld(s);
        let toL = lPos - p;
        let d2 = dot(toL, toL) + 0.08;
        let dist = sqrt(d2);
        let L = toL / dist;

        var lCol: vec3f;
        var power: f32;
        if (i == 0) {
            lCol = mix(COL_CORE, COL_GOLD, 0.35);
            power = 2.6 * openBoost;
        } else if (i == 1) {
            lCol = COL_GOLD;
            power = 2.2 * openBoost;
        } else if (i == 2) {
            lCol = COL_CYAN;
            power = 1.8 * openBoost;
        } else if (i == 3) {
            lCol = mix(COL_CYAN, COL_COBALT, 0.55);
            power = 1.45 * openBoost;
        } else if (i == 4) {
            lCol = COL_COBALT;
            power = 1.15 * openBoost;
        } else {
            lCol = COL_COBALT * 0.85;
            power = 0.75 * openBoost;
        }

        let atten = power / (d2 + 0.18 * dist);
        total = total + evalLightPBR(N, V, L, lCol * atten, albedo, rough, metal);
    }
    return total;
}

fn shadeHit(p: vec3f, rd: vec3f, matId: f32, tHit: f32) -> vec3f {
    let V = -rd;
    var N = calcNormal(p);
    let neutral = (u.light_mode == 1);

    var keyDir: vec3f;
    var keyCol: vec3f;
    var rimDir: vec3f;
    var rimCol: vec3f;
    if (u.light_mode == 1) {
        keyDir = normalize(vec3f(0.55, 0.78, 0.45));
        keyCol = vec3f(1.55);
        rimDir = normalize(vec3f(-0.65, 0.48, -0.58));
        rimCol = vec3f(0.65);
    } else if (u.light_mode == 2) {
        keyDir = normalize(vec3f(0.86, 0.16, 0.48));
        keyCol = vec3f(0.65, 0.74, 0.92) * 0.95;
        rimDir = normalize(vec3f(-0.78, 0.22, -0.58));
        rimCol = vec3f(0.62, 0.52, 0.40) * 0.65;
    } else if (u.light_mode == 3) {
        keyDir = normalize(vec3f(-0.20, 0.42, -0.88));
        keyCol = vec3f(0.38, 0.60, 0.88) * 1.10;
        rimDir = normalize(vec3f(0.65, 0.35, -0.68));
        rimCol = COL_GOLD * 0.60;
    } else {
        keyDir = normalize(vec3f(0.35, 0.82, -0.45));
        keyCol = vec3f(0.16, 0.23, 0.36) * 0.78;
        rimDir = normalize(vec3f(-0.62, 0.52, -0.58));
        rimCol = vec3f(0.12, 0.20, 0.34) * 0.55;
    }

    var col = vec3f(0.0);

    if (matId < 1.5) {
        let fi = evalFloorInfo(p.xz);
        N = calcFloorNormal(p, fi);

        var baseObsidian = COL_OBSIDIAN * 0.42 * (0.86 + 0.34 * fi.microBump + 0.16 * (fi.tileId - 0.5));
        baseObsidian = mix(baseObsidian, COL_OBSIDIAN * 0.18, fi.grout);
        baseObsidian = baseObsidian * mix(1.0, 0.68, fi.wetness);

        let albedo = select(
            baseObsidian,
            vec3f(mix(0.34, 0.44, fi.microBump) * mix(1.0, 0.55, fi.grout)),
            neutral
        );

        var rough = mix(0.34, 0.052, fi.wetness * fi.bevel);
        rough = mix(rough, 0.68, fi.grout);
        if (neutral) { rough = mix(0.42, 0.16, fi.wetness * fi.bevel); }

        col = col + evalLightPBR(N, V, keyDir, keyCol, albedo, rough, 0.0);
        col = col + evalLightPBR(N, V, rimDir, rimCol, albedo, rough, 0.0);

        let ambCol = select(vec3f(0.022, 0.032, 0.062), vec3f(0.16), neutral);
        col = col + albedo * ambCol * (0.8 + 0.4 * fi.bevel);

        col = col + evalArcaneSpill(p, N, V, albedo, rough, 0.0);

        var R = reflect(-V, N);
        R = vec3f(R.x, max(R.y, 0.01), R.z);
        let NoV = max(dot(N, V), 1e-4);
        let F0 = vec3f(mix(0.04, 0.085, fi.wetness));
        let fresnel = F_Schlick(NoV, F0);
        let reflGloss = mix(0.22, 1.0, pow(1.0 - rough, 1.5)) * (1.0 - fi.grout * 0.78);

        let envRefl = evalStudioEnv(R, u.light_mode);
        var vfxRefl = vec3f(0.0);
        if (!neutral) {
            vfxRefl = evalVolumetricVFX(p + N * 0.012, R, 5.5, 26, true, vec2f(0.0));
            vfxRefl = vfxRefl * mix(0.55, 1.40, fi.wetness);
        }

        let reflWeight = mix(fresnel, vec3f(0.32), fi.wetness * 0.36) * reflGloss;
        col = col + envRefl * reflWeight * 0.56 + vfxRefl * reflGloss * (0.52 + 0.60 * fresnel);

    } else if (matId < 2.5) {
        let ac = evalArcCoord(p);
        let albedo = select(COL_CORE, vec3f(0.68), neutral);
        let rough = select(0.14, 0.24, neutral);
        let metal = select(0.35, 0.15, neutral);

        col = col + evalLightPBR(N, V, keyDir, keyCol, albedo, rough, metal);
        col = col + evalLightPBR(N, V, rimDir, rimCol, albedo, rough, metal);
        col = col + albedo * select(vec3f(0.12), vec3f(0.20), neutral);

        if (!neutral) {
            let NoV = clamp(dot(N, V), 0.0, 1.0);
            let rim = pow(1.0 - NoV, 2.0);
            var bladeGlow = mix(COL_CORE * 2.4, COL_GOLD * 1.9, rim * 0.65);
            bladeGlow = mix(bladeGlow, mix(COL_CORE, COL_CYAN, 0.35) * 2.2, smoothstep(0.12, 0.02, ac.s) * 0.35);
            let chq = (ac.s - 0.17) / 0.055;
            let collarHeat = exp(-(chq * chq));
            bladeGlow = bladeGlow + COL_GOLD * collarHeat * 1.4;
            col = col + bladeGlow;
        }

    } else if (matId < 3.5) {
        let goldAlbedo = vec3f(0.96, 0.72, 0.26);
        let albedo = select(goldAlbedo, vec3f(0.56), neutral);
        let rough = select(0.22, 0.28, neutral);
        let metal = select(0.92, 0.15, neutral);

        col = col + evalLightPBR(N, V, keyDir, keyCol * 1.35, albedo, rough, metal);
        col = col + evalLightPBR(N, V, rimDir, rimCol * 1.25, albedo, rough, metal);
        col = col + evalArcaneSpill(p, N, V, albedo, rough, metal);

        let R = reflect(-V, N);
        col = col + evalStudioEnv(R, u.light_mode) * albedo * select(0.65, 0.22, neutral);

        if (!neutral) {
            let NoV = clamp(dot(N, V), 0.0, 1.0);
            col = col + COL_GOLD * (0.28 + 0.55 * pow(1.0 - NoV, 2.5));
        }

    } else {
        let ac = evalArcCoord(p);
        let s = ac.s;
        let baseCol = mix(COL_CYAN, COL_COBALT, smoothstep(0.22, 0.54, s));
        let albedo = select(baseCol, vec3f(0.60), neutral);
        let rough = select(0.16, 0.26, neutral);
        let metal = select(0.45, 0.10, neutral);

        col = col + evalLightPBR(N, V, keyDir, keyCol, albedo, rough, metal);
        col = col + evalLightPBR(N, V, rimDir, rimCol, albedo, rough, metal);
        col = col + albedo * select(vec3f(0.10), vec3f(0.18), neutral);

        if (!neutral) {
            let NoV = clamp(dot(N, V), 0.0, 1.0);
            let fres = pow(1.0 - NoV, 2.2);
            let tailFade = smoothstep(0.88, 0.35, s);
            var coreGlow = mix(COL_CYAN * 1.75, COL_COBALT * 1.35, smoothstep(0.22, 0.52, s));
            coreGlow = coreGlow + mix(COL_CORE, COL_CYAN, 0.55) * fres * 1.25;
            let stripe = 0.75 + 0.25 * sin(s * 38.0 - loopPhase() * TAU * 2.0);
            col = col + coreGlow * tailFade * stripe;
        }
    }

    let fogAmt = 1.0 - exp(-tHit * tHit * 0.015);
    let fogCol = select(COL_OBSIDIAN * 0.46, vec3f(0.16), neutral);
    col = mix(col, fogCol, clamp(fogAmt, 0.0, 0.65));

    return col;
}

// ============================================================================
// CAMERA & ACES FILMIC TONE MAPPING
// ============================================================================

fn acesToneMap(x_in: vec3f) -> vec3f {
    let x = max(x_in, vec3f(0.0));
    let a = 2.51;
    let b = 0.03;
    let c = 2.43;
    let d = 0.59;
    let e = 0.14;
    return clamp((x * (a * x + b)) / max(x * (c * x + d) + e, vec3f(1e-5)), vec3f(0.0), vec3f(1.0));
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    let uv = (fc - 0.5 * u.res) / max(u.res.y, 1.0);

    var ro: vec3f;
    var ta: vec3f;
    var fov: f32;
    if (u.cam_mode == 1) {
        ro = vec3f(0.92, 0.96, 1.88);
        ta = vec3f(0.68, 0.28, 0.56);
        fov = 1.85;
    } else {
        ro = vec3f(0.18, 2.38, 3.65);
        ta = vec3f(-0.04, 0.50, 0.02);
        fov = 1.48;
    }

    let cw = normalize(ta - ro);
    let cu = normalize(cross(cw, vec3f(0.0, 1.0, 0.0)));
    let cv = cross(cu, cw);
    let rd = normalize(uv.x * cu + uv.y * cv + fov * cw);

    let tMax = 18.0;
    let hit = raymarch(ro, rd, tMax);

    var col = vec3f(0.0);
    var volMaxT = tMax;
    if (hit.x > 0.0) {
        let p = ro + rd * hit.x;
        col = shadeHit(p, rd, hit.y, hit.x);
        volMaxT = hit.x;
    } else {
        col = evalStudioEnv(rd, u.light_mode);
    }

    let vfx = evalVolumetricVFX(ro, rd, volMaxT, 48, false, fc);
    col = col + vfx;

    let exposure = select(1.08, 1.05, u.light_mode == 1);
    col = col * exposure;
    let vig = 1.0 - 0.16 * dot(uv, uv);
    col = col * clamp(vig, 0.78, 1.0);

    col = acesToneMap(col);

    if (u.light_mode == 1) {
        let lum = dot(col, vec3f(0.2126, 0.7152, 0.0722));
        col = vec3f(lum);
    }

    col = pow(max(col, vec3f(0.0)), vec3f(1.0 / 2.2));

    return vec4f(col, 1.0);
}
