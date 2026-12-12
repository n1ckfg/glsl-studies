// Musk ox skirt
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-fur-lib-06-musk-ox-skirt
// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Ported from fur/lib/06_musk_ox_skirt.glsl. Optional camera/coat uniforms are
// left at their on-page defaults; the standard Uniforms block supplies
// grayscale and macro modes.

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

fn finish(c: vec3f) -> vec4f {
    var col = c;
    if (u.light_mode == 1) {
        let g = dot(col, vec3f(0.299, 0.587, 0.114));
        col = vec3f(g);
    }
    return vec4f(col, 1.0);
}

const PI: f32 = 3.14159265359;
const TAU: f32 = 6.28318530718;

struct FurSpec {
    qiviutHeight: f32,
    skirtDrop: f32,
    curtainThick: f32,
    density: f32,
    lengthMul: f32,
    betaGuard: f32,
    betaQiviut: f32,
    seed: f32,
    colorMode: i32,
    lightMode: i32,
    modeParam: f32,
};

fn furSpecDefault() -> FurSpec {
    var s: FurSpec;
    s.qiviutHeight = 0.08075;
    s.skirtDrop = 0.58;
    s.curtainThick = 0.175;
    s.density = 1.0;
    s.lengthMul = 1.0;
    s.betaGuard = 0.21;
    s.betaQiviut = 0.44;
    s.seed = 0.0;
    s.colorMode = 0;
    s.lightMode = u.light_mode;
    s.modeParam = 0.0;
    return s;
}

fn hash11(p_in: f32) -> f32 {
    var p = fract(p_in * 0.1031);
    p = p * (p + 33.33);
    p = p * (p + p);
    return fract(p);
}
fn hash12(p: vec2f) -> f32 {
    var q = fract(vec3f(p.xyx) * 0.1031);
    q = q + vec3f(dot(q, q.yzx + 33.33));
    return fract((q.x + q.y) * q.z);
}
fn hash22(p: vec2f) -> vec2f {
    var q = fract(vec3f(p.xyx) * vec3f(0.1031, 0.1030, 0.0973));
    q = q + vec3f(dot(q, q.yzx + 33.33));
    return fract((q.xx + q.yz) * q.zy);
}
fn vnoise2(p: vec2f) -> f32 {
    let i = floor(p);
    var f = p - i;
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash12(i), hash12(i + vec2f(1.0, 0.0)), f.x),
               mix(hash12(i + vec2f(0.0, 1.0)), hash12(i + vec2f(1.0, 1.0)), f.x), f.y);
}
fn fbm2(p_in: vec2f) -> f32 {
    var a = 0.5;
    var s = 0.0;
    var p = p_in;
    let m = mat2x2f(1.6, 1.2, -1.2, 1.6);
    for (var i: i32 = 0; i < 4; i = i + 1) {
        s += a * vnoise2(p);
        p = m * p;
        a *= 0.5;
    }
    return s;
}

fn furBaseSDF(p: vec3f, s: FurSpec) -> f32 {
    let q = p - vec3f(0.0, 0.22, 0.0);
    let r = vec3f(0.74, 0.44, 0.50);
    let qn = q / r;
    let k0 = length(qn);
    let k1 = length(qn / r);
    return k0 * (k0 - 1.0) / max(k1, 1e-4);
}

fn curtainSurfaceSDF(p: vec3f, s: FurSpec) -> f32 {
    let q = p - vec3f(0.0, 0.22, 0.0);
    var qc = vec3f(q.x, max(q.y, 0.0), q.z);
    let hang = max(-q.y, 0.0);
    let swayX = 0.032 * hang * sin(q.z * 2.6 + s.seed * 1.9);
    let swayZ = 0.025 * hang * cos(q.x * 2.2 + s.seed * 1.3);
    qc = vec3f(qc.x - swayX, qc.y, qc.z - swayZ);
    let flare = 1.0 + 0.07 * smoothstep(0.0, 0.75, hang);
    let r = vec3f(0.74 * flare, 0.44, 0.50 * flare);
    let qn = qc / r;
    let k0 = length(qn);
    let k1 = length(qn / r);
    return k0 * (k0 - 1.0) / max(k1, 1e-4);
}

fn furOuterBound(p: vec3f, s: FurSpec) -> f32 {
    let dBase = furBaseSDF(p, s) - (s.qiviutHeight + s.curtainThick + 0.04);
    let dCurt = curtainSurfaceSDF(p, s) - (s.curtainThick + 0.06);
    let bottomY = -0.22 - s.skirtDrop - 0.14;
    let dVert = max(bottomY - p.y, p.y - (0.22 + 0.44 + s.curtainThick + 0.06));
    let dSkirtBox = max(dCurt, dVert);
    return min(dBase, dSkirtBox);
}

fn baseNormal(p: vec3f, s: FurSpec) -> vec3f {
    let e = vec2f(2.0e-3, -2.0e-3);
    return normalize(
        e.xyy * furBaseSDF(p + e.xyy, s) +
        e.yyx * furBaseSDF(p + e.yyx, s) +
        e.yxy * furBaseSDF(p + e.yxy, s) +
        e.xxx * furBaseSDF(p + e.xxx, s));
}

fn curtainNormal(p: vec3f, s: FurSpec) -> vec3f {
    let e = vec2f(2.0e-3, -2.0e-3);
    return normalize(
        e.xyy * curtainSurfaceSDF(p + e.xyy, s) +
        e.yyx * curtainSurfaceSDF(p + e.yyx, s) +
        e.yxy * curtainSurfaceSDF(p + e.yxy, s) +
        e.xxx * curtainSurfaceSDF(p + e.xxx, s));
}

fn furFlowDir(p: vec3f, n: vec3f, s: FurSpec) -> vec3f {
    let down = vec3f(0.0, -1.0, 0.0);
    var t = down - n * dot(down, n);
    let tl = length(t);
    if (tl < 1e-3) {
        let side = normalize(vec3f(p.x * 0.25, -0.15, p.z + select(-0.08, 0.08, p.z >= 0.0)));
        t = normalize(side - n * dot(side, n));
    } else {
        t /= tl;
    }
    return t;
}

struct CurtainOut {
    occ: f32,
    tone: f32,
    tip: f32,
    sway: f32,
    strandId: f32,
};

fn evalCurtainLayer(theta: f32, rOff: f32, y: f32, layerIdx: f32, Nstrips: f32,
                    rCenter: f32, rThick: f32, yBottomBase: f32, s: FurSpec) -> CurtainOut {
    let N = floor(Nstrips + 0.5);
    let uRaw = (theta / TAU + 0.5) * N;
    let yRel = clamp((0.55 - y) / max(0.75 + s.skirtDrop, 0.2), 0.0, 1.4);
    let wavePhase = y * 3.1 + layerIdx * 2.7 + s.seed * 3.1;
    let sway = 0.36 * yRel * sin(wavePhase + sin(theta * 3.0 + layerIdx));
    let swayDeriv = 0.36 * yRel * 3.1 * cos(wavePhase + sin(theta * 3.0 + layerIdx)) / max(N, 1.0);

    let uu = uRaw + sway;
    let baseCell = floor(uu);

    var bestOcc = 0.0;
    var bestTone = 0.5;
    var bestTip = 0.0;
    var bestId = 0.0;

    for (var k: i32 = -1; k <= 1; k = k + 1) {
        let cid = (baseCell + f32(k) + N * 4.0) - N * floor((baseCell + f32(k) + N * 4.0) / N);
        let rnd = hash22(vec2f(cid + layerIdx * 37.0, 11.3 + s.seed * 7.1));
        let rnd2 = hash22(vec2f(cid * 1.7 + layerIdx * 19.0, 29.1 + s.seed * 3.7));

        let panelWave = sin(theta * 7.0 + layerIdx * 1.9 + s.seed * 2.3)
                      + 0.55 * sin(theta * 13.0 - layerIdx * 1.1 + s.seed * 4.1);
        let partMask = smoothstep(-0.85 + s.modeParam * 0.95, 0.15 + s.modeParam * 0.75, panelWave);

        let yTop = 0.52 + 0.14 * rnd2.x;
        let dropVar = mix(0.62, 1.18, rnd.x) * (0.85 + 0.25 * sin(theta * 5.0 + 1.1 + s.seed));
        let yBot = yBottomBase - s.skirtDrop * dropVar * (0.78 + 0.22 * partMask);

        if (y > yTop || y < yBot) { continue; }

        let along = clamp((yTop - y) / max(yTop - yBot, 0.08), 0.0, 1.0);
        var rTarget = rCenter + (rnd2.y - 0.5) * rThick * (0.35 + 0.65 * smoothstep(0.0, 0.35, along));
        rTarget += select(0.006 * along, 0.022 * along * along, layerIdx > 1.5);

        let centerU = (baseCell + f32(k)) + 0.5 + 0.38 * (rnd.y - 0.5)
                    + 0.12 * sin(y * 9.5 + rnd.x * TAU);
        let du = abs(uu - centerU);

        var halfW = mix(0.72, 0.14, pow(along, 1.35)) * mix(0.78, 1.24, rnd2.x);
        if (layerIdx > 1.5) { halfW *= 0.44; }

        let dr = abs(rOff - rTarget);
        var halfR = rThick * mix(0.48, 0.18, pow(along, 1.15));
        if (layerIdx > 1.5) { halfR = max(halfR * 0.62, 0.017); }

        let dNorm = length(vec2f(du / max(halfW, 0.04), dr / max(halfR, 0.012)));
        let stria = 0.50 + 0.50 * sin((uu - centerU) * 16.0 + rnd.x * 12.0 + y * 1.8);
        var occ = smoothstep(1.12, 0.36, dNorm) * mix(0.68, 1.0, stria);

        occ *= smoothstep(0.0, 0.07, along) * smoothstep(1.0, 0.80, along);
        if (layerIdx > 1.5) {
            occ *= step(0.60, rnd2.x);
        } else {
            occ *= mix(0.48, 1.0, partMask);
        }

        if (occ > bestOcc) {
            bestOcc = occ;
            bestTone = rnd.y;
            bestTip = along;
            bestId = cid;
        }
    }

    var out: CurtainOut;
    out.occ = bestOcc;
    out.tone = bestTone;
    out.tip = bestTip;
    out.sway = swayDeriv;
    out.strandId = bestId;
    return out;
}

struct Sample {
    albedo: vec3f,
    density: f32,
    tangent: vec3f,
    rough: f32,
    compId: i32,
};

fn furSample(p: vec3f, n: vec3f, h: f32, hNorm: f32, s: FurSpec) -> Sample {
    let theta = atan2(p.x, p.z);
    let dCurt = curtainSurfaceSDF(p, s);

    var qOcc = 0.0;
    var qTone = 0.5;
    let qNorm = clamp(h / max(s.qiviutHeight, 1e-4), 0.0, 1.0);
    if (h >= 0.0 && h < s.qiviutHeight * 1.05) {
        let qp = p * 26.0 + vec3f(s.seed * 3.1, 0.0, s.seed * 1.7);
        let crimp = sin(qp.y * 2.4 + vnoise2(qp.xz * 0.9) * 4.5);
        let tufts = fbm2(vec2f(theta * 6.0, p.y * 14.0) + s.seed);
        var dens = smoothstep(1.0, 0.12, qNorm) * (0.72 + 0.28 * tufts) * (0.82 + 0.18 * crimp);
        dens = max(dens, smoothstep(0.45, 0.04, qNorm) * 0.92);
        qOcc = clamp(dens * s.density, 0.0, 1.0);
        qTone = tufts;
    }

    let freqScale = sqrt(clamp(s.density, 0.35, 2.0));
    let L0 = evalCurtainLayer(theta, dCurt, p.y, 0.0, 34.0 * freqScale, 0.052, 0.072, -0.14, s);
    let L1 = evalCurtainLayer(theta, dCurt, p.y, 1.0, 44.0 * freqScale, 0.102, 0.080, -0.24, s);
    let L2 = evalCurtainLayer(theta, dCurt, p.y, 2.0, 62.0 * freqScale, 0.152, 0.062, -0.32, s);

    let gOcc = max(L0.occ, max(L1.occ, L2.occ));
    let gTone = select(select(L0.tone, L1.tone, L1.occ >= L0.occ), L2.tone, L2.occ >= max(L0.occ, L1.occ));
    let gTip = select(select(L0.tip, L1.tip, L1.occ >= L0.occ), L2.tip, L2.occ >= max(L0.occ, L1.occ));
    let gSway = select(select(L0.sway, L1.sway, L1.occ >= L0.occ), L2.sway, L2.occ >= max(L0.occ, L1.occ));

    let isGuard = (gOcc > qOcc * 0.55) && (gOcc > 0.02);
    let totalOcc = clamp(max(qOcc, gOcc * clamp(s.density, 0.35, 2.0)), 0.0, 1.0);

    let flow = furFlowDir(p, n, s);
    let azDir = normalize(vec3f(cos(theta), 0.0, -sin(theta)));

    var out: Sample;
    if (isGuard) {
        out.compId = select(1, 2, L2.occ >= max(L0.occ, L1.occ));
        let hangDir = normalize(vec3f(0.0, -1.0, 0.0) + azDir * (gSway * 0.55));
        let onBody = smoothstep(-0.08, 0.25, p.y);
        out.tangent = normalize(mix(hangDir, flow, onBody * 0.65) + n * (0.08 * (1.0 - gTip)));
        out.rough = s.betaGuard;
    } else {
        out.compId = 0;
        out.tangent = normalize(flow + n * 0.45 + azDir * (0.25 * (qTone - 0.5)));
        out.rough = s.betaQiviut;
    }

    if (isGuard) {
        let saddle = smoothstep(0.24, 0.56, p.y) * smoothstep(0.50, 0.05, abs(p.x));
        let darkSkirt = mix(vec3f(0.045, 0.032, 0.025), vec3f(0.105, 0.076, 0.056), gTone);
        let saddleCol = mix(vec3f(0.22, 0.17, 0.125), vec3f(0.32, 0.25, 0.185), gTone);
        let tipBleach = vec3f(0.16, 0.118, 0.086);
        var col = mix(darkSkirt, saddleCol, saddle * 0.70);
        col = mix(col, tipBleach, smoothstep(0.62, 1.0, gTip) * select(0.32, 0.50, out.compId == 2));
        out.albedo = col;
    } else {
        out.albedo = mix(vec3f(0.24, 0.20, 0.17), vec3f(0.38, 0.33, 0.28), qTone) * mix(0.68, 1.0, qNorm);
    }
    out.density = totalOcc;
    return out;
}

fn gaussLobe(x: f32, b: f32) -> f32 {
    return exp(-0.5 * x * x / (b * b)) / (b * 2.5066283);
}

fn fibrePigment(c: vec3f, beta: f32) -> vec3f {
    let b2 = beta * beta;
    let k = 5.969 - 0.215 * beta + 2.532 * b2 - 10.73 * b2 * beta + 5.574 * b2 * b2;
    let l = log(clamp(c, vec3f(1e-4), vec3f(0.999))) / k;
    return l * l;
}

fn furShadeFibre(T: vec3f, N: vec3f, L: vec3f, V: vec3f, albedo: vec3f,
                 rough: f32, shadow: f32, scatter: f32, compId: i32) -> vec3f {
    let sI = clamp(dot(L, T), -1.0, 1.0);
    let sR = clamp(dot(V, T), -1.0, 1.0);
    let tI = asin(sI);
    let tR = asin(sR);
    let th = 0.5 * (tI + tR);
    let td = 0.5 * (tI - tR);

    let Lp = L - T * sI;
    let Vp = V - T * sR;
    let cphi = clamp(dot(Lp, Vp) * inverseSqrt(max(dot(Lp, Lp) * dot(Vp, Vp), 1e-8)), -1.0, 1.0);
    let chalf = sqrt(0.5 + 0.5 * cphi);
    let shalf = sqrt(0.5 - 0.5 * cphi);
    let cd = max(cos(td), 0.28);
    let cI = sqrt(max(1.0 - sI * sI, 0.0));
    let norm = cI / (cd * cd);

    let F = 0.045 + 0.955 * pow(clamp(1.0 - cd * chalf, 0.0, 1.0), 5.0);
    let sigma = fibrePigment(albedo, rough);
    let ct = sqrt(max(1.0 - (1.0 - cd * cd) / 2.4, 0.22));
    let A1 = exp(-sigma * (0.85 + 0.35 * chalf * chalf) / ct);

    let tilt = select(0.052, 0.025, compId == 0);
    let R = vec3f(F * 0.24 * chalf * gaussLobe(th + 2.0 * tilt, rough)) * norm;
    let nTT = exp(-7.0 * chalf * chalf) * 0.45 + pow(shalf, 14.0) * 0.85;
    let TT = (1.0 - F) * (1.0 - F) * A1 * sqrt(A1) * 0.48 * nTT * gaussLobe(th - tilt, 0.6 * rough + 0.05) * norm;
    let TRT = (1.0 - F) * (1.0 - F) * 0.14 * A1 * A1 * (0.4 + 0.6 * chalf) * gaussLobe(th - 3.0 * tilt, 2.0 * rough) * norm;

    let nl = clamp((dot(N, L) + 0.42) / 1.42, 0.0, 1.0);
    let diff = albedo * (0.48 * nl + 0.52 * cI * nl) * 0.92;

    let specScale = select(select(0.36, 0.44, compId == 2), 0.18, compId == 0);
    let spec = clamp(R + TRT, vec3f(0.0), vec3f(1.2)) * specScale;
    let trans = clamp(TT, vec3f(0.0), vec3f(1.2)) * scatter * select(0.70, 1.15, compId == 2);

    return diff * shadow + spec * shadow + trans;
}

struct Lights {
    L1: vec3f,
    C1: vec3f,
    L2: vec3f,
    C2: vec3f,
    amb: vec3f,
};

fn getLights(mode: i32) -> Lights {
    var l: Lights;
    if (mode == 1) {
        l.L1 = normalize(vec3f(0.58, 0.72, 0.62));
        l.C1 = vec3f(1.55);
        l.L2 = normalize(vec3f(-0.70, 0.35, -0.45));
        l.C2 = vec3f(0.55);
        l.amb = vec3f(0.22);
    } else if (mode == 2) {
        l.L1 = normalize(vec3f(0.92, 0.18, -0.32));
        l.C1 = vec3f(2.10, 2.02, 1.90);
        l.L2 = normalize(vec3f(-0.65, 0.45, 0.55));
        l.C2 = vec3f(0.26, 0.28, 0.32);
        l.amb = vec3f(0.11);
    } else if (mode == 3) {
        l.L1 = normalize(vec3f(-0.20, 0.42, -0.90));
        l.C1 = vec3f(2.45, 2.35, 2.15);
        l.L2 = normalize(vec3f(0.55, 0.35, 0.75));
        l.C2 = vec3f(0.32, 0.34, 0.38);
        l.amb = vec3f(0.12);
    } else {
        l.L1 = normalize(vec3f(0.60, 0.72, 0.58));
        l.C1 = vec3f(1.75, 1.72, 1.68);
        l.L2 = normalize(vec3f(-0.74, 0.32, -0.58));
        l.C2 = vec3f(0.82, 0.88, 0.98);
        l.amb = vec3f(0.22, 0.23, 0.25);
    }
    return l;
}

fn studioBackdrop(ro: vec3f, rd: vec3f, s: FurSpec) -> vec3f {
    let g = clamp(rd.y * 0.5 + 0.5, 0.0, 1.0);
    return mix(vec3f(0.22, 0.23, 0.25), vec3f(0.35, 0.37, 0.40), smoothstep(0.2, 0.9, g));
}

fn furRender(ro: vec3f, rd: vec3f, s: FurSpec, fc: vec2f) -> vec3f {
    let bg = studioBackdrop(ro, rd, s);

    let bCenter = vec3f(0.0, -0.06, 0.0);
    let bRad = 1.18 + s.skirtDrop * 0.55;
    let oc = ro - bCenter;
    let b = dot(oc, rd);
    let c = dot(oc, oc) - bRad * bRad;
    let disc = b * b - c;
    if (disc < 0.0) { return bg; }
    let tNear = max(0.0, -b - sqrt(disc));
    let tFar = -b + sqrt(disc);
    if (tFar <= 0.0) { return bg; }

    var t = tNear;
    var hitEnv = false;
    for (var i: i32 = 0; i < 48; i = i + 1) {
        let d = furOuterBound(ro + rd * t, s);
        if (d < 0.004) { hitEnv = true; break; }
        t += max(d * 0.82, 0.006);
        if (t > tFar) { break; }
    }
    if (!hitEnv) { return bg; }

    let rig = getLights(s.lightMode);
    let L1 = rig.L1;
    let C1 = rig.C1;
    let L2 = rig.L2;
    let C2 = rig.C2;
    let amb = rig.amb;

    let jitter = hash12(fc + fract(u.time) * 19.0);
    let stepBase = 0.0085;
    t += jitter * stepBase;

    var accum = vec3f(0.0);
    var trans = 1.0;
    var hitSkin = false;
    var skinPos = vec3f(0.0);

    for (var i: i32 = 0; i < 132; i = i + 1) {
        if (trans < 0.015 || t > tFar) { break; }
        let p = ro + rd * t;
        let dBase = furBaseSDF(p, s);
        if (dBase <= 0.0) {
            hitSkin = true;
            skinPos = p - rd * (dBase * 0.5);
            break;
        }

        let dEnv = furOuterBound(p, s);
        if (dEnv > 0.03) {
            t += max(dEnv * 0.80, stepBase * 1.6);
            continue;
        }

        let dCurt = curtainSurfaceSDF(p, s);
        let n = select(curtainNormal(p, s), baseNormal(p, s), dBase < s.qiviutHeight * 1.15);
        let hNorm = clamp(dCurt / max(s.curtainThick, 1e-4), 0.0, 1.0);

        let samp = furSample(p, n, dBase, hNorm, s);

        if (samp.density > 0.005) {
            let radialDepth = (1.0 - clamp(dCurt / (s.curtainThick + 0.04), 0.0, 1.0));
            let bellyAO = mix(0.48, 1.0, smoothstep(-0.55, 0.25, p.y));
            let nDotL1 = dot(n, L1);
            let sh1 = exp(-1.55 * radialDepth * s.density) * smoothstep(-0.35, 0.35, nDotL1) * bellyAO;
            let sh2 = exp(-1.15 * radialDepth * s.density) * smoothstep(-0.40, 0.35, dot(n, L2)) * mix(0.65, 1.0, bellyAO);

            let rimScatter = smoothstep(0.25, 0.95, hNorm) * select(0.65, 1.15, samp.compId == 2);

            let lit = furShadeFibre(samp.tangent, n, L1, -rd, samp.albedo, samp.rough, sh1, rimScatter, samp.compId) * C1
                    + furShadeFibre(samp.tangent, n, L2, -rd, samp.albedo, samp.rough, sh2, rimScatter * 0.85, samp.compId) * C2
                    + samp.albedo * amb * mix(0.42, 1.0, hNorm) * bellyAO;

            let litSafe = select(vec3f(0.0), lit, lit == lit);
            let sigmaT = samp.density * select(select(32.0, 26.0, samp.compId == 2), 34.0, samp.compId == 0);
            let alpha = 1.0 - exp(-sigmaT * stepBase);
            let alphaSafe = select(0.0, alpha, alpha == alpha);
            accum += trans * alphaSafe * litSafe;
            trans *= (1.0 - alphaSafe);
        }

        t += stepBase;
    }

    if (hitSkin && trans > 0.01) {
        let n = baseNormal(skinPos, s);
        let skinCol = vec3f(0.14, 0.12, 0.10);
        let skinLit = skinCol * (C1 * max(dot(n, L1), 0.0) * 0.30 + C2 * max(dot(n, L2), 0.0) * 0.25 + amb * 0.45);
        accum += trans * skinLit;
        trans = 0.0;
    }

    return accum + trans * bg;
}

fn acesToneMap(x: vec3f) -> vec3f {
    let a = 2.51;
    let b = 0.03;
    let c = 2.43;
    let d = 0.59;
    let e = 0.14;
    return clamp((x * (a * x + b)) / (x * (c * x + d) + e), vec3f(0.0), vec3f(1.0));
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let s = furSpecDefault();
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    var uv = (fc - 0.5 * u.res) / max(u.res.y, 1.0);
    if (u.cam_mode == 1) { uv = uv * 0.4; }

    let camPos = vec3f(0.30, 0.14, 2.55);
    let camTgt = vec3f(0.0);
    let fovRad = radians(35.0);

    let fwd = normalize(camTgt - camPos);
    let right = normalize(cross(fwd, vec3f(0.0, 1.0, 0.0)));
    let up = cross(right, fwd);
    let rd = normalize(fwd + (uv.x * right + uv.y * up) * (2.0 * tan(0.5 * fovRad)));

    var col = furRender(camPos, rd, s, fc);
    col = acesToneMap(col);
    col = pow(col, vec3f(1.0 / 2.2));

    return finish(col);
}
