// Corona discharge on high-voltage tip. Ported from thermal/lib/10_corona_discharge_on_high_voltage_tip.glsl.
// Only the five core uniforms (uResolution, uTime, uOpen, uLightMode, uCamMode) are used,
// so the standard 32-byte Uniforms block covers it (no study extras need baking).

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

// ============================================================================
// Constants & Geometry Parameters
// ============================================================================
const PI: f32 = 3.14159265359;
const TAU: f32 = 6.28318530718;
const TIP_POS: vec3f = vec3f(0.0, 2.18, 0.0);

// Material IDs
const MAT_BENCH: i32 = 0;
const MAT_BASE: i32 = 1; // Dark gunmetal machined base & hex bolts
const MAT_PORCELAIN: i32 = 2; // Glazed ribbed HV porcelain insulator
const MAT_STEEL: i32 = 3; // Polished machined stainless steel (cap, toroid, needle)

// ============================================================================
// Hash & Procedural Noise
// ============================================================================
fn hash11(p_in: f32) -> f32 {
    var p = fract(p_in * 0.1031);
    p = p * (p + 33.33);
    p = p * (p + p);
    return fract(p);
}

fn hash12(p: vec2f) -> f32 {
    let p3 = fract(vec3f(p.x, p.y, p.x) * 0.1031);
    let p3b = p3 + vec3f(dot(p3, p3.yzx + 33.33));
    return fract((p3b.x + p3b.y) * p3b.z);
}

fn hash13(p3_in: vec3f) -> f32 {
    var p3 = fract(p3_in * 0.1031);
    p3 = p3 + vec3f(dot(p3, p3.zyx + 31.32));
    return fract((p3.x + p3.y) * p3.z);
}

fn vnoise3(x: vec3f) -> f32 {
    let i = floor(x);
    var f = fract(x);
    f = f * f * (3.0 - 2.0 * f);
    return mix(
        mix(mix(hash13(i + vec3f(0.0, 0.0, 0.0)), hash13(i + vec3f(1.0, 0.0, 0.0)), f.x),
            mix(hash13(i + vec3f(0.0, 1.0, 0.0)), hash13(i + vec3f(1.0, 1.0, 0.0)), f.x), f.y),
        mix(mix(hash13(i + vec3f(0.0, 0.0, 1.0)), hash13(i + vec3f(1.0, 0.0, 1.0)), f.x),
            mix(hash13(i + vec3f(0.0, 1.0, 1.0)), hash13(i + vec3f(1.0, 1.0, 1.0)), f.x), f.y),
        f.z
    );
}

fn fbm2(p_in: vec2f) -> f32 {
    var v = 0.0;
    var a = 0.5;
    let m = mat2x2f(0.8, 0.6, -0.6, 0.8);
    var p = p_in;
    for (var i: i32 = 0; i < 4; i = i + 1) {
        v = v + a * hash12(floor(p));
        var f = fract(p);
        f = f * f * (3.0 - 2.0 * f);
        let i2 = floor(p);
        let n = mix(
            mix(hash12(i2), hash12(i2 + vec2f(1.0, 0.0)), f.x),
            mix(hash12(i2 + vec2f(0.0, 1.0)), hash12(i2 + vec2f(1.0, 1.0)), f.x),
            f.y
        );
        v = v - a * hash12(i2) + a * n;
        p = m * p * 2.07;
        a = a * 0.5;
    }
    return v;
}

// ============================================================================
// SDF Primitives & Smooth Booleans
// ============================================================================
fn smin(a: f32, b: f32, k: f32) -> f32 {
    let h = clamp(0.5 + 0.5 * (b - a) / k, 0.0, 1.0);
    return mix(b, a, h) - k * h * (1.0 - h);
}

fn sdCylinder(p: vec3f, r: f32, h: f32) -> f32 {
    let d = abs(vec2f(length(p.xz), p.y)) - vec2f(r, h);
    return min(max(d.x, d.y), 0.0) + length(max(d, vec2f(0.0)));
}

fn sdCappedCone(p: vec3f, h: f32, r1: f32, r2: f32) -> f32 {
    let q = vec2f(length(p.xz), p.y);
    let k1 = vec2f(r2, h);
    let k2 = vec2f(r2 - r1, 2.0 * h);
    let ca = vec2f(q.x - min(q.x, select(r2, r1, q.y < 0.0)), abs(q.y) - h);
    let cb = q - k1 + k2 * clamp(dot(k1 - q, k2) / dot(k2, k2), 0.0, 1.0);
    let s = select(1.0, -1.0, cb.x < 0.0 && ca.y < 0.0);
    return s * sqrt(min(dot(ca, ca), dot(cb, cb)));
}

fn sdRoundCone(p: vec3f, r1: f32, r2: f32, h: f32) -> f32 {
    let q = vec2f(length(p.xz), p.y);
    let b = clamp((r1 - r2) / h, -0.999, 0.999);
    let a = sqrt(1.0 - b * b);
    let k = dot(q, vec2f(-b, a));
    if (k < 0.0) { return length(q) - r1; }
    if (k > a * h) { return length(q - vec2f(0.0, h)) - r2; }
    return dot(q, vec2f(a, b)) - r1;
}

fn sdTorus(p: vec3f, t: vec2f) -> f32 {
    let q = vec2f(length(p.xz) - t.x, p.y);
    return length(q) - t.y;
}

fn sdCapsule(p: vec3f, a: vec3f, b: vec3f, r: f32) -> f32 {
    let pa = p - a;
    let ba = b - a;
    let h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
    return length(pa - ba * h) - r;
}

fn sdHexPrism(p_in: vec3f, h: vec2f) -> f32 {
    let k = vec3f(-0.8660254, 0.5, 0.57735);
    var p = abs(p_in);
    let s = 2.0 * min(dot(k.xy, p.xz), 0.0);
    p = vec3f(p.x - s * k.x, p.y, p.z - s * k.y);
    let d = vec2f(
        length(p.xz - vec2f(clamp(p.x, -k.z * h.x, k.z * h.x), h.x)) * sign(p.z - h.x),
        p.y - h.y
    );
    return min(max(d.x, d.y), 0.0) + length(max(d, vec2f(0.0)));
}
// ============================================================================
// Hero Apparatus SDF (Grounded at y = 0.0)
// ============================================================================
// Returns vec2(distance, materialID)
fn mapHeroMat(p: vec3f) -> vec2f {
    let rXZ = length(p.xz);

    // 1. Dark Gunmetal Grounding Plinth & Bolts (y = 0.0 .. 0.145)
    let dFlange = sdCylinder(p - vec3f(0.0, 0.042, 0.0), 0.69, 0.036) - 0.008;
    let dCollar = sdRoundCone(p - vec3f(0.0, 0.08, 0.0), 0.54, 0.48, 0.065) - 0.006;
    var dBase = min(dFlange, dCollar);

    // 6 radial hex bolts on the flange
    let ang6 = atan2(p.z, p.x);
    let sec6 = floor(ang6 / (TAU / 6.0) + 0.5) * (TAU / 6.0);
    let bp = mat2x2f(cos(sec6), sin(sec6), -sin(sec6), cos(sec6)) * p.xz;
    let pBolt = vec3f(bp.x - 0.605, p.y - 0.095, bp.y);
    let dBolt = sdHexPrism(pBolt, vec2f(0.036, 0.018)) - 0.003;
    dBase = min(dBase, dBolt);

    var res = vec2f(dBase, f32(MAT_BASE));

    // 2. Glazed Porcelain Ribbed Insulator Pedestal (y = 0.14 .. 1.18)
    let dCore = sdRoundCone(p - vec3f(0.0, 0.14, 0.0), 0.285, 0.215, 1.04);

    // 5 sculpted porcelain umbrella sheds (ribs) with gentle taper & rain-shed profile
    var dSheds = 1e5;
    for (var i: i32 = 0; i < 5; i = i + 1) {
        let fi = f32(i);
        let cy = 0.26 + fi * 0.205;
        let shedR = 0.495 - fi * 0.018;
        // Asymmetric umbrella shed: sloped top, gently curved outer rim
        var q = p - vec3f(0.0, cy, 0.0);
        let rimDrop = 0.024 * smoothstep(0.20, shedR, rXZ);
        q = vec3f(q.x, q.y + rimDrop, q.z);
        // Exact NaN-free capped cone with rounded ceramic lip
        let dDisk = sdCappedCone(q, 0.022, shedR, shedR * 0.72) - 0.014;
        dSheds = min(dSheds, dDisk);
    }
    let dPorcelain = smin(dCore, dSheds, 0.038);

    if (dPorcelain < res.x) {
        res = vec2f(dPorcelain, f32(MAT_PORCELAIN));
    }

    // 3. Machined Stainless-Steel Cap, Grading Toroid & HV Discharge Needle
    // Stepped mounting cap on top of porcelain (y = 1.17 .. 1.39)
    let dCapBase = sdRoundCone(p - vec3f(0.0, 1.17, 0.0), 0.265, 0.255, 0.12) - 0.006;
    let dCapChamfer = sdRoundCone(p - vec3f(0.0, 1.29, 0.0), 0.255, 0.175, 0.095) - 0.005;
    var dSteel = smin(dCapBase, dCapChamfer, 0.012);

    // HV Corona Grading Toroid (Stress-control ring at y = 1.38)
    let dToroid = sdTorus(p - vec3f(0.0, 1.38, 0.0), vec2f(0.44, 0.068));
    dSteel = min(dSteel, dToroid);

    // 3 radial struts connecting central cap to grading toroid (120 deg apart)
    let ang3 = atan2(p.z, p.x);
    let sec3 = floor(ang3 / (TAU / 3.0) + 0.5) * (TAU / 3.0);
    let sp = mat2x2f(cos(sec3), sin(sec3), -sin(sec3), cos(sec3)) * p.xz;
    let pStrut = vec3f(sp.x, p.y, sp.y);
    let dStrut = sdCapsule(pStrut, vec3f(0.16, 1.34, 0.0), vec3f(0.41, 1.38, 0.0), 0.026);
    dSteel = smin(dSteel, dStrut, 0.016);

    // Needle Collet Chuck (y = 1.38 .. 1.54)
    let dChuck = sdRoundCone(p - vec3f(0.0, 1.38, 0.0), 0.135, 0.105, 0.155) - 0.004;
    dSteel = smin(dSteel, dChuck, 0.01);

    // Sharp Precision HV Discharge Needle (y = 1.53 .. 2.18)
    // Lower taper + ultra-fine upper needle tip
    let dNeedleLower = sdRoundCone(p - vec3f(0.0, 1.53, 0.0), 0.088, 0.032, 0.36);
    let dNeedleUpper = sdRoundCone(p - vec3f(0.0, 1.88, 0.0), 0.032, 0.0075, 0.295);
    let dNeedle = smin(dNeedleLower, dNeedleUpper, 0.015);
    dSteel = smin(dSteel, dNeedle, 0.008);

    if (dSteel < res.x) {
        res = vec2f(dSteel, f32(MAT_STEEL));
    }

    return res;
}

fn mapHero(p: vec3f) -> f32 {
    let hm = mapHeroMat(p);
    return hm.x;
}

// ============================================================================
// Normals, Soft Shadow & AO (Zero-Bug Rules Enforced)
// ============================================================================
// Rule 1: Unit-weight tetrahedral normals
fn calcHeroNormal(p: vec3f) -> vec3f {
    let k = vec2f(1.0, -1.0);
    let e = 0.00055;
    return normalize(
        k.xyy * mapHero(p + k.xyy * e) +
        k.yyx * mapHero(p + k.yyx * e) +
        k.yxy * mapHero(p + k.yxy * e) +
        k.xxx * mapHero(p + k.xxx * e)
    );
}

// Rule 3: Clean hero-only soft shadow (no ph), tMin=0.025, step max(h, 0.015)
fn calcSoftShadow(ro: vec3f, rd: vec3f, tMax: f32, k: f32) -> f32 {
    var res = 1.0;
    var t = 0.025;
    for (var i: i32 = 0; i < 48; i = i + 1) {
        let h = mapHero(ro + rd * t);
        if (h < 0.001) { return 0.0; }
        res = min(res, k * h / t);
        t = t + max(h, 0.015);
        if (t > tMax) { break; }
    }
    return clamp(res, 0.0, 1.0);
}

fn calcAO(p: vec3f, n: vec3f) -> f32 {
    var occ = 0.0;
    var sca = 1.0;
    for (var i: i32 = 0; i < 5; i = i + 1) {
        let h = 0.02 + 0.055 * f32(i);
        let d = min(p.y + h * n.y, mapHero(p + n * h));
        occ = occ + (h - d) * sca;
        sca = sca * 0.72;
    }
    return clamp(1.0 - 2.1 * occ, 0.08, 1.0);
}

// ============================================================================
// Studio Sky Environment (Softboxes + Negative-Fill Flags)
// ============================================================================
fn sampleStudioEnv(rd: vec3f, lightMode: i32) -> vec3f {
    let y = rd.y;

    // Base dark laboratory cyclorama gradient (never pure black)
    var baseLow = vec3f(0.032, 0.035, 0.044);
    var baseMid = vec3f(0.052, 0.058, 0.072);
    var baseHigh = vec3f(0.075, 0.082, 0.100);

    if (lightMode == 1) {
        // Pure neutral grayscale studio
        baseLow = vec3f(0.055);
        baseMid = vec3f(0.095);
        baseHigh = vec3f(0.145);
    } else if (lightMode == 2) {
        // Grazing: deeper moody studio
        baseLow = vec3f(0.024, 0.026, 0.032);
        baseMid = vec3f(0.038, 0.042, 0.052);
        baseHigh = vec3f(0.055, 0.060, 0.074);
    } else if (lightMode == 3) {
        // Backlit: cool silhouette cyclorama
        baseLow = vec3f(0.028, 0.032, 0.042);
        baseMid = vec3f(0.050, 0.058, 0.078);
        baseHigh = vec3f(0.082, 0.092, 0.118);
    }

    var col = mix(baseLow, baseMid, smoothstep(-0.15, 0.25, y));
    col = mix(col, baseHigh, smoothstep(0.25, 0.85, y));

    // Studio softbox panels
    let keyDir = normalize(vec3f(-0.62, 0.58, 0.52));
    let rimDir = normalize(vec3f(0.74, 0.44, -0.50));
    let topDir = normalize(vec3f(0.05, 0.96, 0.26));
    let backDir = normalize(vec3f(-0.10, 0.28, -0.95));

    let keyBox = smoothstep(0.76, 0.94, dot(rd, keyDir));
    let rimBox = smoothstep(0.80, 0.95, dot(rd, rimDir));
    let topBox = smoothstep(0.78, 0.95, dot(rd, topDir));
    let backBox = smoothstep(0.74, 0.94, dot(rd, backDir));

    // Negative-fill flags on left/right horizon for sculpted metallic contrast
    let negFlagL = smoothstep(0.65, 0.88, dot(rd, normalize(vec3f(-0.92, 0.10, -0.35))));
    let negFlagR = smoothstep(0.68, 0.90, dot(rd, normalize(vec3f(0.90, 0.08, 0.42))));
    let negMask = 1.0 - 0.65 * max(negFlagL, negFlagR);
    col = col * negMask;

    if (lightMode == 0) {
        col = col + vec3f(0.92, 0.95, 1.02) * keyBox * 1.45;
        col = col + vec3f(0.78, 0.88, 1.05) * rimBox * 1.15;
        col = col + vec3f(0.85, 0.90, 0.98) * topBox * 0.65;
    } else if (lightMode == 1) {
        col = col + vec3f(1.0) * keyBox * 1.70;
        col = col + vec3f(1.0) * rimBox * 1.15;
        col = col + vec3f(1.0) * topBox * 0.85;
    } else if (lightMode == 2) {
        let grazeDir = normalize(vec3f(0.95, 0.18, 0.22));
        let grazeBox = smoothstep(0.82, 0.96, dot(rd, grazeDir));
        col = col + vec3f(1.00, 0.96, 0.92) * grazeBox * 2.10;
        col = col + vec3f(0.70, 0.80, 0.96) * rimBox * 0.55;
    } else {
        col = col + vec3f(0.88, 0.94, 1.08) * backBox * 2.40;
        col = col + vec3f(0.72, 0.84, 1.02) * rimBox * 1.25;
        col = col + vec3f(0.75, 0.80, 0.90) * topBox * 0.45;
    }

    return col;
}
// ============================================================================
// Corona Discharge Physics & Volumetric Plasma Integration
// ============================================================================
fn coronaFlicker(t: f32) -> f32 {
    // 60Hz AC hum + stochastic HV ionization crackle
    let ac = 0.92 + 0.08 * sin(t * 24.0);
    let n1 = sin(t * 17.3 + 1.1) * sin(t * 31.7 + 0.4);
    let n2 = hash11(floor(t * 18.0));
    return clamp(ac + 0.10 * n1 + 0.08 * (n2 - 0.5), 0.72, 1.22);
}

// Compute distance from point q (relative to TIP_POS) to a single branching streamer
// Returns vec2(trunkBrightness, branchBrightness)
fn evalStreamer(q: vec3f, idx: i32, voltage: f32, t: f32) -> vec2f {
    let fi = f32(idx);
    // Keep hero (voltage=0) visibly active with crisp St. Elmo's tufts; voltage=1 cranks vigorous
    let v = mix(0.38, 1.0, voltage);
    let thresh = fi / 8.0;
    let activeMask = smoothstep(thresh * 0.72 - 0.14, thresh * 0.72 + 0.18, v);
    if (activeMask <= 0.001) { return vec2f(0.0); }

    // Per-streamer stochastic flicker & phase
    let seed = fi * 13.71 + 4.3;
    let timeSlot = floor(t * (7.0 + 4.0 * hash11(seed)) + seed);
    let jitter = hash11(timeSlot + seed * 3.1);
    let flicker = 0.65 + 0.35 * sin(t * (14.0 + fi * 2.7) + seed) * (0.6 + 0.4 * jitter);

    // Base launch direction radiating upward & outward from needle tip
    let az = fi * 2.399963 + 0.22 * sin(t * 2.1 + fi * 1.9); // Golden angle spread
    let elev = mix(0.24, 0.86, hash11(seed + 1.7));
    let fan = mix(0.72, 1.12, v);
    let dir = normalize(vec3f(cos(az) * (1.0 - elev * 0.58) * fan, elev + 0.24, sin(az) * (1.0 - elev * 0.58) * fan));

    // Streamer length grows vigorously with voltage
    let baseLen = mix(0.24, 0.78, pow(v, 0.9)) * (0.72 + 0.42 * hash11(seed + 5.2));
    let s = dot(q, dir);
    if (s < -0.02 || s > baseLen + 0.14) { return vec2f(0.0); }

    let sc = clamp(s, 0.0, baseLen);
    let u_ = sc / max(baseLen, 0.001);

    // Organic electric-field kink/writhing along the trunk
    let upRef = select(vec3f(0.0, 1.0, 0.0), vec3f(1.0, 0.0, 0.0), abs(dir.y) > 0.9);
    let t1 = normalize(cross(dir, upRef));
    let t2 = cross(dir, t1);

    let wiggleAmp = 0.062 * u_ * (0.55 + 0.65 * v);
    let w1 = sin(u_ * 9.5 - t * 9.0 + seed) * 0.65 + sin(u_ * 21.0 + t * 15.0 + seed * 2.0) * 0.35;
    let w2 = cos(u_ * 8.2 - t * 7.5 + seed * 1.3) * 0.65 + sin(u_ * 19.0 - t * 13.0 + seed) * 0.35;
    let spinePt = dir * sc + t1 * (w1 * wiggleAmp) + t2 * (w2 * wiggleAmp) + vec3f(0.0, 0.045 * u_ * u_, 0.0);

    let dTrunk = length(q - spinePt);
    let radius = mix(0.022, 0.009, pow(u_, 0.7));
    let pulse = 0.76 + 0.24 * sin(u_ * 12.0 - t * 22.0 + seed);
    let fade = smoothstep(1.0, 0.12, u_) * smoothstep(-0.015, 0.02, s);
    // Crisp filament core + soft plasma sheath so rays never step over streamers
    let core = exp(-dTrunk / (radius * 0.55));
    let aura = 0.42 * exp(-dTrunk / (radius * 1.45));
    let trunkGlow = (core + aura) * fade * pulse * activeMask * flicker;

    // Secondary Y-fork branch splitting off at ~38-58% of trunk length
    var branchGlow = 0.0;
    let forkU = 0.34 + 0.22 * hash11(seed + 9.4);
    if (u_ > forkU - 0.10) {
        let forkS = forkU * baseLen;
        let forkOrigin = dir * forkS + t1 * (sin(forkU * 9.5 - t * 9.0 + seed) * 0.65 * 0.062 * forkU * (0.55 + 0.65 * v));
        let bDir = normalize(dir + t1 * (0.56 * select(-1.0, 1.0, hash11(seed + 2.3) > 0.5)) + t2 * 0.30 + vec3f(0.0, 0.16, 0.0));
        let bLen = baseLen * (0.52 - 0.10 * forkU);
        let qb = q - forkOrigin;
        let sb = dot(qb, bDir);
        if (sb > -0.015 && sb < bLen + 0.08) {
            let sbc = clamp(sb, 0.0, bLen);
            let ub = sbc / max(bLen, 0.001);
            let bSpine = bDir * sbc + t2 * (sin(ub * 11.0 - t * 11.0 + seed * 1.7) * 0.032 * ub);
            let dBranch = length(qb - bSpine);
            let bRad = mix(0.015, 0.007, ub);
            let bFade = smoothstep(1.0, 0.10, ub) * smoothstep(0.0, 0.035, sb) * smoothstep(0.32, 0.62, v);
            branchGlow = (exp(-dBranch / (bRad * 0.60)) + 0.35 * exp(-dBranch / (bRad * 1.50))) * bFade * activeMask * flicker;
        }
    }

    return vec2f(trunkGlow, branchGlow);
}

// Integrate volumetric corona plasma along camera ray from tNear to tFar
fn integrateCorona(ro: vec3f, rd: vec3f, tMax: f32, voltage: f32, t: f32, coronaVis: f32, frag_xy: vec2f) -> vec3f {
    if (coronaVis <= 0.001) { return vec3f(0.0); }

    // Generous bounding sphere around needle tip and streamer plume
    let center = TIP_POS + vec3f(0.0, mix(0.16, 0.28, voltage), 0.0);
    let boundR = mix(0.58, 1.15, voltage);

    let oc = ro - center;
    let b = dot(oc, rd);
    let c = dot(oc, oc) - boundR * boundR;
    let disc = b * b - c;
    if (disc < 0.0) { return vec3f(0.0); }

    let sqrtD = sqrt(disc);
    let t0 = max(0.05, -b - sqrtD);
    let t1 = min(tMax, -b + sqrtD);
    if (t1 <= t0) { return vec3f(0.0); }

    let STEPS: i32 = 64;
    let dt = (t1 - t0) / f32(STEPS);
    // Subtle ray dither to eliminate banding
    let dither = hash12(frag_xy + fract(t) * 37.0);
    var rayT = t0 + dt * dither;

    let flk = coronaFlicker(t);
    var accum = vec3f(0.0);

    // Plasma palette: hot lavender-white core, electric blue-violet body, deep UV-violet aura
    let colCore = vec3f(0.88, 0.84, 1.00);
    let colMid = vec3f(0.44, 0.34, 1.00);
    let colUV = vec3f(0.38, 0.10, 0.90);
    let colBlue = vec3f(0.24, 0.46, 1.00);

    for (var i: i32 = 0; i < STEPS; i = i + 1) {
        let p = ro + rd * rayT;
        let q = p - TIP_POS;
        let rTip = length(q);
        // Smooth radial falloff to 0 before bounding sphere edge (zero hard circle)
        let sphereFade = smoothstep(boundR, boundR * 0.35, length(p - center));

        // 1. Tight ionized corona sheath hugging the sharp needle tip & upper taper
        let dNeedleSeg = sdCapsule(p, vec3f(0.0, 1.94, 0.0), TIP_POS, 0.006);
        let sheathScale = mix(0.016, 0.036, voltage);
        let sheath = exp(-max(dNeedleSeg, 0.0) / sheathScale) * smoothstep(-0.26, 0.02, q.y);
        let tipBead = exp(-rTip / mix(0.026, 0.055, voltage));

        // 2. Soft UV atmospheric ionization halo around tip (faded cleanly inside boundR)
        let haloR = mix(0.11, 0.28, voltage);
        let nHalo = 0.78 + 0.22 * vnoise3(q * 7.5 - vec3f(0.0, t * 2.4, 0.0));
        let halo = exp(-rTip / haloR) * nHalo * mix(0.22, 0.62, voltage) * sphereFade;

        // 3. Branching St. Elmo's-fire brush streamers
        var strMain = 0.0;
        var strFork = 0.0;
        if (q.y > -0.05 && sphereFade > 0.001) {
            for (var s: i32 = 0; s < 8; s = s + 1) {
                let sv = evalStreamer(q, s, voltage, t);
                strMain = strMain + sv.x;
                strFork = strFork + sv.y;
            }
        }

        // Combine emission with physically evocative color temperature
        let eSheath = mix(colUV, colCore, clamp(tipBead * 1.15, 0.0, 1.0)) * (sheath * 2.0 + tipBead * 3.4) * mix(0.60, 1.25, voltage) * sphereFade;
        let eHalo = mix(colUV, colMid, 0.35) * halo * 0.68;
        let eStr = (mix(colBlue, colCore, clamp(strMain * 0.55, 0.0, 1.0)) * strMain * 12.0
                 + mix(colUV, colBlue, 0.55) * strFork * 8.5) * sphereFade;

        accum = accum + (eSheath + eHalo + eStr) * dt * flk;
        rayT = rayT + dt;
    }

    return accum * coronaVis;
}

// ============================================================================
// PBR GGX Shading Helpers
// ============================================================================
fn D_GGX(NoH: f32, a: f32) -> f32 {
    let a2 = a * a;
    let d = (NoH * NoH) * (a2 - 1.0) + 1.0;
    return a2 / (PI * d * d + 1e-6);
}

fn G_Smith(NoV: f32, NoL: f32, rough: f32) -> f32 {
    var k = (rough + 1.0);
    k = (k * k) * 0.125;
    let gV = NoV / (NoV * (1.0 - k) + k);
    let gL = NoL / (NoL * (1.0 - k) + k);
    return gV * gL;
}

fn F_Schlick(VoH: f32, F0: vec3f) -> vec3f {
    return F0 + (vec3f(1.0) - F0) * pow(clamp(1.0 - VoH, 0.0, 1.0), 5.0);
}

fn shadeLight(N: vec3f, V: vec3f, L: vec3f, radiance: vec3f, albedo: vec3f, metallic: f32, rough: f32, clearcoat: f32) -> vec3f {
    let NoL = max(dot(N, L), 0.0);
    if (NoL <= 0.0) { return vec3f(0.0); }
    let NoV = max(dot(N, V), 0.001);
    let H = normalize(V + L);
    let NoH = max(dot(N, H), 0.0);
    let VoH = max(dot(V, H), 0.0);

    let F0 = mix(vec3f(0.04), albedo, metallic);
    let a = max(rough * rough, 0.004);
    let D = D_GGX(NoH, a);
    let G = G_Smith(NoV, NoL, rough);
    let F = F_Schlick(VoH, F0);

    let spec = (D * G * F) / (4.0 * NoV * NoL + 0.001);
    let kD = (vec3f(1.0) - F) * (1.0 - metallic);
    let diff = kD * albedo / PI;

    // Optional glazed porcelain clearcoat lobe
    var ccSpec = vec3f(0.0);
    if (clearcoat > 0.01) {
        let ccD = D_GGX(NoH, 0.025);
        let ccG = G_Smith(NoV, NoL, 0.14);
        let ccF = F_Schlick(VoH, vec3f(0.055));
        ccSpec = clearcoat * (ccD * ccG * ccF) / (4.0 * NoV * NoL + 0.001);
    }

    return (diff + spec + ccSpec) * radiance * NoL;
}

// ============================================================================
// ACES Filmic Tone Mapping
// ============================================================================
fn acesToneMap(x: vec3f) -> vec3f {
    let a = 2.51;
    let b = 0.03;
    let c = 2.43;
    let d = 0.59;
    let e = 0.14;
    return clamp((x * (a * x + b)) / (x * (c * x + d) + e), vec3f(0.0), vec3f(1.0));
}
// ============================================================================
// Main Shader Entry
// ============================================================================
@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    // WebGPU frag_coord.y is top-down; flip to match GLSL's bottom-up y.
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    let uv = (fc - 0.5 * u.res) / min(u.res.x, u.res.y);
    let voltage = clamp(u.open, 0.0, 1.0);
    let coronaVis = select(1.0, 0.0, u.light_mode == 1);

    // Camera setup: u.cam_mode 0 = Hero 3/4 view, 1 = ~2.5x Macro on needle tip & toroid
    var ro: vec3f;
    var ta: vec3f;
    var focal: f32;
    if (u.cam_mode == 1) {
        ro = vec3f(0.98, 2.08, 1.52);
        ta = vec3f(0.0, 2.04, 0.0);
        focal = 2.45;
    } else {
        ro = vec3f(2.85, 1.95, 4.35);
        ta = vec3f(0.0, 1.12, 0.0);
        focal = 2.05;
    }

    let ww = normalize(ta - ro);
    let uu = normalize(cross(ww, vec3f(0.0, 1.0, 0.0)));
    let vv = cross(uu, ww);
    let rd = normalize(uu * uv.x + vv * uv.y + ww * focal);

    // Raymarch scene: hero apparatus + studio bench plane (y = 0)
    var t = 0.0;
    let tMax = 18.0;
    var hit = false;
    for (var i: i32 = 0; i < 120; i = i + 1) {
        let p = ro + rd * t;
        let dHero = mapHero(p);
        let dScene = min(p.y, dHero);
        if (dScene < 0.0007) {
            hit = true;
            break;
        }
        t = t + dScene;
        if (t > tMax) { break; }
    }

    var col = sampleStudioEnv(rd, u.light_mode);
    var hitDist = tMax;

    if (hit) {
        hitDist = t;
        let p = ro + rd * t;
        let heroData = mapHeroMat(p);
        let dHero = heroData.x;

        // Rule 2: Exact bench classification
        let isBench = (p.y <= dHero + 0.001);
        var matID: i32;
        var N: vec3f;
        if (isBench) {
            matID = MAT_BENCH;
            N = vec3f(0.0, 1.0, 0.0);
        } else {
            matID = i32(heroData.y + 0.5);
            N = calcHeroNormal(p);
        }
        let V = -rd;

        // Material properties
        var albedo = vec3f(0.5);
        var metallic = 0.0;
        var rough = 0.5;
        var clearcoat = 0.0;

        if (matID == MAT_BENCH) {
            // Dark satin slate / anodized lab bench with subtle micro-grain
            let grain = fbm2(p.xz * 12.0);
            let fine = fbm2(p.xz * 48.0);
            albedo = mix(vec3f(0.048, 0.052, 0.060), vec3f(0.072, 0.077, 0.088), grain);
            rough = mix(0.32, 0.46, fine);
            metallic = 0.06;
        } else if (matID == MAT_BASE) {
            // Bead-blasted dark gunmetal steel plinth & hex bolts
            let micro = fbm2(vec2f(atan2(p.z, p.x) * 8.0, p.y * 40.0));
            albedo = mix(vec3f(0.16, 0.17, 0.19), vec3f(0.22, 0.23, 0.26), micro);
            metallic = 0.82;
            rough = 0.34;
        } else if (matID == MAT_PORCELAIN) {
            // High-gloss glazed HV porcelain insulator (cool dove-ivory ceramic)
            let subtleVar = 0.96 + 0.04 * sin(p.y * 18.0);
            albedo = vec3f(0.68, 0.71, 0.75) * subtleVar;
            metallic = 0.0;
            rough = 0.24;
            clearcoat = 0.95;
        } else {
            // Machined polished stainless steel (cap, grading toroid, sharp needle)
            // Fine circumferential lathe turning lines
            let lathe = sin(p.y * 280.0) * 0.5 + 0.5;
            albedo = vec3f(0.84, 0.86, 0.89);
            metallic = 0.96;
            rough = mix(0.11, 0.19, lathe);
            // Extra-bright mirror polish on the grading toroid and needle tip
            if (p.y > 1.85 || length(p.xz) > 0.34) {
                rough = mix(0.08, 0.14, lathe);
            }
        }

        // Pure neutral grayscale override for u.light_mode == 1
        if (u.light_mode == 1) {
            let l = dot(albedo, vec3f(0.299, 0.587, 0.114));
            albedo = vec3f(l);
        }

        // Studio lighting setup per u.light_mode
        var keyDir = vec3f(0.0);
        var rimDir = vec3f(0.0);
        var fillDir = vec3f(0.0);
        var keyCol = vec3f(0.0);
        var rimCol = vec3f(0.0);
        var fillCol = vec3f(0.0);
        if (u.light_mode == 0) {
            keyDir = normalize(vec3f(-0.62, 0.62, 0.48));
            rimDir = normalize(vec3f(0.72, 0.46, -0.52));
            fillDir = normalize(vec3f(0.20, 0.92, 0.34));
            keyCol = vec3f(1.55, 1.60, 1.72);
            rimCol = vec3f(1.10, 1.24, 1.48);
            fillCol = vec3f(0.32, 0.36, 0.44);
        } else if (u.light_mode == 1) {
            keyDir = normalize(vec3f(-0.60, 0.64, 0.48));
            rimDir = normalize(vec3f(0.72, 0.46, -0.52));
            fillDir = normalize(vec3f(0.15, 0.94, 0.30));
            keyCol = vec3f(1.85);
            rimCol = vec3f(1.20);
            fillCol = vec3f(0.45);
        } else if (u.light_mode == 2) {
            // Grazing raking light
            keyDir = normalize(vec3f(0.94, 0.22, 0.24));
            rimDir = normalize(vec3f(-0.76, 0.35, -0.54));
            fillDir = normalize(vec3f(0.00, 0.95, 0.30));
            keyCol = vec3f(2.15, 2.05, 1.95);
            rimCol = vec3f(0.55, 0.65, 0.82);
            fillCol = vec3f(0.18, 0.20, 0.26);
        } else {
            // Backlit silhouette
            keyDir = normalize(vec3f(-0.12, 0.36, -0.92));
            rimDir = normalize(vec3f(0.78, 0.42, -0.46));
            fillDir = normalize(vec3f(-0.45, 0.72, 0.52));
            keyCol = vec3f(2.35, 2.50, 2.85);
            rimCol = vec3f(1.30, 1.45, 1.75);
            fillCol = vec3f(0.22, 0.26, 0.34);
        }

        // Rule 3: Soft shadows with bias p + N * 0.014
        let shadowOrig = p + N * 0.014;
        let shKey = calcSoftShadow(shadowOrig, keyDir, 6.0, 10.0);
        let shRim = calcSoftShadow(shadowOrig, rimDir, 6.0, 12.0);
        let ao = calcAO(p, N);

        var Lo = vec3f(0.0);
        Lo = Lo + shadeLight(N, V, keyDir, keyCol * shKey, albedo, metallic, rough, clearcoat);
        Lo = Lo + shadeLight(N, V, rimDir, rimCol * shRim, albedo, metallic, rough, clearcoat);
        Lo = Lo + shadeLight(N, V, fillDir, fillCol * ao, albedo, metallic, rough, clearcoat);

        // Image-based studio reflection & ambient fill
        let R = reflect(-V, N);
        let envRefl = sampleStudioEnv(R, u.light_mode);
        let envDiff = sampleStudioEnv(N, u.light_mode);
        let F0 = mix(vec3f(0.04), albedo, metallic);
        let F_env = F0 + (max(vec3f(1.0 - rough), F0) - F0) * pow(clamp(1.0 - max(dot(N, V), 0.0), 0.0, 1.0), 5.0);

        let ambDiff = (vec3f(1.0) - F_env) * (1.0 - metallic) * albedo * envDiff * 0.85;
        var ambSpec = F_env * envRefl * mix(1.0, 0.25, rough);
        if (clearcoat > 0.01) {
            let fCC = 0.055 + 0.945 * pow(clamp(1.0 - max(dot(N, V), 0.0), 0.0, 1.0), 5.0);
            ambSpec = ambSpec + clearcoat * fCC * envRefl * 0.85;
        }
        Lo = Lo + (ambDiff + ambSpec) * ao;

        // ====================================================================
        // Real-Time Corona Plasma Illumination & Reflections on Steel/Porcelain
        // ====================================================================
        if (coronaVis > 0.001) {
            let plasmaPos = TIP_POS + vec3f(0.0, 0.09, 0.0);
            let toPlasma = plasmaPos - p;
            let distP = length(toPlasma);
            let L_plasma = toPlasma / max(distP, 0.001);

            // Corona light intensity scales strongly with voltage + subtle flicker
            let flk = coronaFlicker(u.time);
            let pPower = mix(0.28, 2.65, pow(voltage, 0.9)) * flk;
            let atten = 1.0 / (0.14 + distP * distP * 1.45);

            // Hero shadow against plasma light (toroid & upper ribs cast realistic shade)
            var shPlasma = 1.0;
            if (distP > 0.06) {
                shPlasma = calcSoftShadow(shadowOrig, L_plasma, max(distP - 0.05, 0.03), 7.0);
            }

            let plasmaCol = vec3f(0.50, 0.36, 1.00) * pPower * atten * (0.20 + 0.80 * shPlasma);
            // Slightly broader rough reflection for the volumetric plasma cloud
            let plasmaRough = max(rough, 0.16);
            Lo = Lo + shadeLight(N, V, L_plasma, plasmaCol, albedo, metallic, plasmaRough, clearcoat);

            // Soft violet wrap-scatter right along the needle tip and chamfered collet
            let tipWrap = exp(-distP * 3.8) * mix(0.18, 0.72, voltage) * flk;
            Lo = Lo + vec3f(0.45, 0.28, 1.00) * tipWrap * (0.35 + 0.65 * max(dot(N, L_plasma), 0.0)) * (metallic * 0.7 + 0.3);
        }

        // Gentle bench distance vignette into studio cyclorama
        if (isBench) {
            let benchFade = smoothstep(2.6, 8.8, length(p.xz));
            Lo = mix(Lo, sampleStudioEnv(rd, u.light_mode), benchFade);
        }

        col = Lo;
    }

    // Integrate volumetric UV-violet plasma corona & branching streamers in front of hit geometry
    let coronaEmission = integrateCorona(ro, rd, hitDist, voltage, u.time, coronaVis, fc);
    col = col + coronaEmission;

    // Subtle photographic lens bloom around the corona tip
    if (coronaVis > 0.001) {
        let toTip = TIP_POS - ro;
        let tProj = dot(toTip, rd);
        if (tProj > 0.0 && tProj < hitDist + 0.25) {
            let perp = length(toTip - rd * tProj);
            let flk = coronaFlicker(u.time);
            let glow = exp(-perp * mix(7.5, 4.2, voltage)) * mix(0.06, 0.24, voltage) * flk;
            col = col + vec3f(0.36, 0.18, 0.92) * glow;
        }
    }

    // Studio exposure, ACES tone mapping & sRGB gamma
    col = col * 1.05;
    col = acesToneMap(col);
    col = pow(col, vec3f(1.0 / 2.2));
    // Gentle studio black-floor lift and highlight headroom
    col = mix(vec3f(0.042), vec3f(0.965), col);

    return vec4f(col, 1.0);
}
