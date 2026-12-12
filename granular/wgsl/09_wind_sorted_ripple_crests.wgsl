// Ported from granular/lib/09_wind_sorted_ripple_crests.glsl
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

fn hash12(p: vec2f) -> f32 {
    var p3 = fract(vec3f(p.x, p.y, p.x) * 0.1031);
    p3 += vec3f(dot(p3, vec3f(p3.y, p3.z, p3.x) + 33.33));
    return fract((p3.x + p3.y) * p3.z);
}

fn hash22(p: vec2f) -> vec2f {
    var p3 = fract(vec3f(p.x, p.y, p.x) * vec3f(0.1031, 0.1030, 0.0973));
    p3 += vec3f(dot(p3, vec3f(p3.y, p3.z, p3.x) + 33.33));
    return fract(vec2f((p3.x + p3.y) * p3.z, (p3.x + p3.z) * p3.y));
}

fn hash32(p: vec2f) -> vec3f {
    var p3 = fract(vec3f(p.x, p.y, p.x) * vec3f(0.1031, 0.1030, 0.0973));
    p3 += vec3f(dot(p3, vec3f(p3.y, p3.x, p3.z) + 33.33));
    return fract(vec3f((p3.x + p3.y) * p3.z, (p3.x + p3.z) * p3.y, (p3.y + p3.z) * p3.x));
}

fn valueNoise(p: vec2f) -> f32 {
    let i = floor(p);
    let f = fract(p);
    let uu = f * f * (3.0 - 2.0 * f);
    let a = hash12(i);
    let b = hash12(i + vec2f(1.0, 0.0));
    let c = hash12(i + vec2f(0.0, 1.0));
    let d = hash12(i + vec2f(1.0, 1.0));
    return mix(mix(a, b, uu.x), mix(c, d, uu.x), uu.y);
}

fn fbm2(p_in: vec2f) -> f32 {
    var p = p_in;
    var v = 0.0;
    var a = 0.5;
    let rot = mat2x2f(0.80, 0.60, -0.60, 0.80);
    for (var i: i32 = 0; i < 4; i = i + 1) {
        v += a * valueNoise(p);
        p = rot * p * 2.03 + vec2f(17.1, 31.7);
        a *= 0.5;
    }
    return v;
}

struct GrainSample {
    dome: f32,
    edge: f32,
    localDir: vec2f,
    id: vec2f,
};

fn sampleGrains(p: vec2f, scale: f32) -> GrainSample {
    let sp = p * scale;
    let n = floor(sp);
    let f = fract(sp);

    var minDist = 8.0;
    var secondDist = 8.0;
    var bestVec = vec2f(0.0);
    var bestId = vec2f(0.0);

    for (var j: i32 = -1; j <= 1; j = j + 1) {
        for (var i: i32 = -1; i <= 1; i = i + 1) {
            let g = vec2f(f32(i), f32(j));
            let o = hash22(n + g);
            let r = g + (vec2f(0.14) + 0.72 * o) - f;
            let d2 = dot(r, r);
            if (d2 < minDist) {
                secondDist = minDist;
                minDist = d2;
                bestVec = -r;
                bestId = n + g;
            } else if (d2 < secondDist) {
                secondDist = d2;
            }
        }
    }

    let d1 = sqrt(minDist);
    let dd2 = sqrt(secondDist);
    let edge = clamp((dd2 - d1) * 1.4, 0.0, 1.0);
    let rNorm = clamp(d1 / 0.58, 0.0, 1.0);
    let dome = sqrt(max(0.0, 1.0 - rNorm * rNorm)) * smoothstep(0.0, 0.18, edge);

    var gs: GrainSample;
    gs.dome = dome;
    gs.edge = edge;
    gs.localDir = bestVec;
    gs.id = bestId;
    return gs;
}

const WIND_DIR = vec2f(0.92388, 0.38268);
const CROSS_DIR = vec2f(-0.38268, 0.92388);

struct RippleInfo {
    height: f32,
    normH: f32,
    crestMask: f32,
    leeMask: f32,
    phase: f32,
};

fn asymWaveProfile(x: f32, skew: f32) -> vec2f {
    let s1 = skew;
    let s2 = 0.22 * skew * skew;
    let w = x - s1 * sin(x) - s2 * sin(2.0 * x);
    let dw = 1.0 - s1 * cos(x) - 2.0 * s2 * cos(2.0 * x);
    let s = sin(w);
    let c = cos(w);
    let h0 = 0.5 + 0.5 * s;
    var h = mix(h0, pow(max(h0, 0.0), 1.48), 0.62);
    h += 0.055 * pow(max(h0, 0.0), 3.6);
    h = clamp(h / 1.055, 0.0, 1.0);
    let dProfile = c * dw;
    return vec2f(h, dProfile);
}

fn evalRippleField(xz: vec2f, openAmt: f32) -> RippleInfo {
    let uu = dot(xz, WIND_DIR);
    let v = dot(xz, CROSS_DIR);

    let warp = 0.36 * sin(v * 2.15 + 0.65)
             + 0.16 * sin(v * 4.8 - 1.1)
             + 0.42 * (fbm2(vec2f(uu * 0.65, v * 1.15) + vec2f(3.1, 7.4)) - 0.5);

    let freq = 13.6;
    let phA = uu * freq + warp * 2.35;

    let bifurMask = smoothstep(-0.35, 0.55, v + 0.25 * sin(uu * 2.5));
    let phB = uu * (freq * 1.08) + warp * 2.15 + 1.15;

    let skew = mix(0.56, 0.68, openAmt);
    let resA = asymWaveProfile(phA, skew);
    let resB = asymWaveProfile(phB, skew);
    let hA = resA.x;
    let dA = resA.y;
    let hB = resB.x;
    let dB = resB.y;

    let defectZone = exp(-pow((uu - 0.18) * 1.9, 2.0)) * smoothstep(0.05, 0.65, bifurMask);
    let normH = mix(hA, hB, defectZone * 0.42);
    let dProf = mix(dA, dB, defectZone * 0.42);

    let crestMod = 0.86 + 0.26 * fbm2(vec2f(uu * 1.1, v * 2.4) + vec2f(11.3, 4.7));
    let amp = mix(0.044, 0.102, openAmt) * crestMod;

    let macroRoll = 0.014 * sin(uu * 1.7 + 0.4) + 0.008 * cos(v * 1.9);

    let leeMask = smoothstep(-0.10, -0.85, dProf) * smoothstep(0.12, 0.55, normH);

    let sortNoise = fbm2(vec2f(uu * 6.5, v * 5.2) + vec2f(2.7, 9.1)) - 0.5;
    let armorLow = mix(0.64, 0.48, openAmt);
    let armorHigh = mix(0.95, 0.84, openAmt);
    var crestMask = smoothstep(armorLow, armorHigh, normH + sortNoise * 0.14 + leeMask * 0.07);
    crestMask = clamp(crestMask * mix(0.76, 1.12, openAmt), 0.0, 1.0);

    var ri: RippleInfo;
    ri.height = normH * amp + macroRoll;
    ri.normH = normH;
    ri.crestMask = crestMask;
    ri.leeMask = leeMask;
    ri.phase = mix(phA, phB, defectZone * 0.42);
    return ri;
}

fn sdRoundBox2D(p: vec2f, b: vec2f, r: f32) -> f32 {
    let q = abs(p) - b + vec2f(r);
    return length(max(q, vec2f(0.0))) + min(max(q.x, q.y), 0.0) - r;
}

fn smin(a: f32, b: f32, k: f32) -> f32 {
    let h = max(k - abs(a - b), 0.0) / k;
    return min(a, b) - h * h * k * 0.25;
}

fn smax(a: f32, b: f32, k: f32) -> f32 {
    return -smin(-a, -b, k);
}

const SWATCH_HALF = vec2f(1.16, 0.94);
const SWATCH_BASE_H: f32 = 0.235;

fn mapHero(p: vec3f) -> f32 {
    let openAmt = clamp(u.open, 0.0, 1.0);

    let bp = abs(p - vec3f(0.0, 0.22, 0.0)) - vec3f(1.26, 0.30, 1.04);
    let dBound = length(max(bp, vec3f(0.0))) + min(max(bp.x, max(bp.y, bp.z)), 0.0);
    if (dBound > 0.16) {
        return dBound;
    }

    let dXZ = sdRoundBox2D(p.xz, SWATCH_HALF, 0.055);

    let ri = evalRippleField(p.xz, openAmt);

    var coarseDisp = 0.0;
    if (abs(p.y - (SWATCH_BASE_H + ri.height)) < 0.06 && dXZ < 0.04) {
        let cg = sampleGrains(p.xz, 38.0);
        coarseDisp = cg.dome * (0.0028 + 0.0072 * ri.crestMask * mix(0.75, 1.25, openAmt));
        let fineMicro = valueNoise(p.xz * 95.0) * 0.0014 * (1.0 - ri.crestMask);
        coarseDisp += fineMicro;
    }

    let topH = SWATCH_BASE_H + ri.height + coarseDisp;

    let bevelWidth = 0.048;
    let dTop = p.y - topH;
    let dSide = dXZ;
    let dBot = -p.y;
    let dBevel = (dXZ + (p.y - (topH - bevelWidth))) * 0.70710678;

    let dBotBevel = (dXZ + (-p.y + 0.012)) * 0.70710678;

    var d = smax(dSide, dBot, 0.006);
    d = smax(d, dTop, 0.007);
    d = smax(d, dBevel, 0.007);
    d = smax(d, dBotBevel, 0.004);

    return d * 0.62;
}

fn mapScene(p: vec3f) -> f32 {
    return min(mapHero(p), p.y);
}

fn calcNormal(p: vec3f) -> vec3f {
    let k = vec2f(1.0, -1.0);
    let h = 0.0014;
    let kxyy = vec3f(k.x, k.y, k.y);
    let kyyx = vec3f(k.y, k.y, k.x);
    let kyxy = vec3f(k.y, k.x, k.y);
    let kxxx = vec3f(k.x, k.x, k.x);
    return normalize(
        kxyy * mapHero(p + kxyy * h) +
        kyyx * mapHero(p + kyyx * h) +
        kyxy * mapHero(p + kyxy * h) +
        kxxx * mapHero(p + kxxx * h)
    );
}

fn softShadowHero(ro: vec3f, rd: vec3f, tMax: f32, k: f32) -> f32 {
    var res = 1.0;
    var t = 0.025;
    for (var i: i32 = 0; i < 64; i = i + 1) {
        let h = mapHero(ro + rd * t);
        res = min(res, k * h / t);
        if (res < 0.001 || t > tMax) { break; }
        t += max(h, 0.015);
    }
    return clamp(res, 0.0, 1.0);
}

fn calcAO(p: vec3f, n: vec3f) -> f32 {
    var occ = 0.0;
    var sca = 1.0;
    for (var i: i32 = 0; i < 5; i = i + 1) {
        let h = 0.018 + 0.042 * f32(i);
        let d = mapScene(p + n * h);
        occ += (h - d) * sca;
        sca *= 0.68;
    }
    return clamp(1.0 - 2.6 * occ, 0.18, 1.0);
}

fn softboxRect(rd: vec3f, centerDir: vec3f, upHint: vec3f, halfSize: vec2f, softness: f32) -> f32 {
    let f = normalize(centerDir);
    let r = normalize(cross(upHint, f));
    let uu = cross(f, r);
    let d = dot(rd, f);
    if (d <= 0.05) { return 0.0; }
    let uv = vec2f(dot(rd, r), dot(rd, uu)) / d;
    let q = abs(uv) - halfSize;
    let dist = length(max(q, vec2f(0.0))) + min(max(q.x, q.y), 0.0);
    return smoothstep(softness, -softness * 0.25, dist);
}

fn studioEnv(rd: vec3f, lightMode: i32) -> vec3f {
    let y = clamp(rd.y, -1.0, 1.0);

    let zenith = select(vec3f(0.25, 0.27, 0.30), vec3f(0.26), lightMode == 1);
    let horizon = select(vec3f(0.16, 0.165, 0.175), vec3f(0.16), lightMode == 1);
    let floorBounce = select(vec3f(0.12, 0.115, 0.11), vec3f(0.11), lightMode == 1);

    var col = mix(horizon, zenith, smoothstep(0.0, 0.85, max(y, 0.0)));
    col = mix(col, floorBounce, smoothstep(0.0, -0.55, y));

    var keyDir: vec3f;
    var fillDir: vec3f;
    var rimDir: vec3f;
    var keyCol: vec3f;
    var fillCol: vec3f;
    var rimCol: vec3f;

    if (lightMode == 1) {
        keyDir = normalize(vec3f(-0.72, 0.62, 0.42));
        fillDir = normalize(vec3f(0.78, 0.44, 0.45));
        rimDir = normalize(vec3f(0.25, 0.52, -0.82));
        keyCol = vec3f(2.35);
        fillCol = vec3f(0.85);
        rimCol = vec3f(1.25);
    } else if (lightMode == 2) {
        keyDir = normalize(vec3f(-0.92, 0.23, 0.30));
        fillDir = normalize(vec3f(0.72, 0.55, 0.42));
        rimDir = normalize(vec3f(0.55, 0.32, -0.77));
        keyCol = vec3f(2.75, 2.38, 1.95);
        fillCol = vec3f(0.62, 0.70, 0.84);
        rimCol = vec3f(1.15, 1.08, 0.98);
    } else if (lightMode == 3) {
        keyDir = normalize(vec3f(-0.42, 0.44, -0.80));
        fillDir = normalize(vec3f(0.58, 0.50, 0.64));
        rimDir = normalize(vec3f(0.52, 0.36, -0.78));
        keyCol = vec3f(2.80, 2.55, 2.25);
        fillCol = vec3f(0.75, 0.80, 0.90);
        rimCol = vec3f(1.90, 1.75, 1.55);
    } else {
        keyDir = normalize(vec3f(-0.76, 0.56, 0.34));
        fillDir = normalize(vec3f(0.80, 0.48, 0.36));
        rimDir = normalize(vec3f(0.30, 0.50, -0.81));
        keyCol = vec3f(2.45, 2.32, 2.12);
        fillCol = vec3f(0.74, 0.82, 0.95);
        rimCol = vec3f(1.35, 1.26, 1.15);
    }

    let sbKey = softboxRect(rd, keyDir, vec3f(0.0, 1.0, 0.0), vec2f(0.42, 0.28), 0.14);
    let sbFill = softboxRect(rd, fillDir, vec3f(0.0, 1.0, 0.0), vec2f(0.50, 0.36), 0.20);
    let sbRim = softboxRect(rd, rimDir, vec3f(0.0, 1.0, 0.0), vec2f(0.65, 0.16), 0.12);
    let sbTop = softboxRect(rd, vec3f(0.0, 1.0, 0.0), vec3f(0.0, 0.0, 1.0), vec2f(0.55, 0.45), 0.25);

    col += keyCol * sbKey * 0.95;
    col += fillCol * sbFill * 0.60;
    col += rimCol * sbRim * 0.75;
    col += select(vec3f(0.46, 0.48, 0.52), vec3f(0.48), lightMode == 1) * sbTop;

    let negFlagL = softboxRect(rd, normalize(vec3f(-0.90, 0.12, -0.42)), vec3f(0.0, 1.0, 0.0), vec2f(0.32, 0.42), 0.10);
    let negFlagR = softboxRect(rd, normalize(vec3f(0.88, 0.10, -0.46)), vec3f(0.0, 1.0, 0.0), vec2f(0.30, 0.40), 0.10);
    col *= (1.0 - 0.72 * max(negFlagL, negFlagR));

    return col;
}

fn D_GGX(NoH: f32, rough: f32) -> f32 {
    let a = rough * rough;
    let a2 = a * a;
    let d = (NoH * NoH) * (a2 - 1.0) + 1.0;
    return a2 / max(PI * d * d, 1e-5);
}

fn G_Smith(NoV: f32, NoL: f32, rough: f32) -> f32 {
    let r = rough + 1.0;
    let k = (r * r) * 0.125;
    let gv = NoV / (NoV * (1.0 - k) + k);
    let gl = NoL / (NoL * (1.0 - k) + k);
    return gv * gl;
}

fn F_Schlick(VoH: f32, F0: vec3f) -> vec3f {
    return F0 + (vec3f(1.0) - F0) * pow(clamp(1.0 - VoH, 0.0, 1.0), 5.0);
}

fn evalLight(N: vec3f, V: vec3f, L: vec3f, lightCol: vec3f, albedo: vec3f, rough: f32, F0: vec3f, sssAmt: f32) -> vec3f {
    let NoL = max(dot(N, L), 0.0);
    let NoV = max(dot(N, V), 0.001);
    let H = normalize(L + V);
    let NoH = max(dot(N, H), 0.0);
    let VoH = max(dot(V, H), 0.0);

    let F = F_Schlick(VoH, F0);
    let D = D_GGX(NoH, rough);
    let G = G_Smith(NoV, NoL, rough);

    let spec = (D * G * F) / max(4.0 * NoV * NoL, 0.001);
    let kD = vec3f(1.0) - F;

    let wrapNoL = max((dot(N, L) + 0.18) / 1.18, 0.0);
    let diff = (kD * albedo / PI) * mix(NoL, wrapNoL, sssAmt);

    return (diff + spec * NoL) * lightCol;
}

fn acesToneMap(x: vec3f) -> vec3f {
    let a = 2.51;
    let b = 0.03;
    let c = 2.43;
    let d = 0.59;
    let e = 0.14;
    return clamp((x * (a * x + b)) / (x * (c * x + d) + e), vec3f(0.0), vec3f(1.0));
}

struct MatParams {
    albedo: vec3f,
    normal: vec3f,
    rough: f32,
    F0: vec3f,
    sss: f32,
    glint: f32,
};

fn evalHeroMaterial(p: vec3f, geomN: vec3f, V: vec3f, openAmt: f32) -> MatParams {
    let ri = evalRippleField(p.xz, openAmt);

    let topMask = smoothstep(0.42, 0.78, geomN.y);
    let dXZ = sdRoundBox2D(p.xz, SWATCH_HALF, 0.055);
    let bevelMask = smoothstep(-0.065, -0.015, dXZ) * (1.0 - smoothstep(0.75, 0.94, geomN.y));

    let coarseG = sampleGrains(p.xz, 38.0);
    let cid = hash32(coarseG.id + vec2f(4.2, 8.9));

    let hematiteCol = vec3f(0.17, 0.085, 0.065);
    let magnetiteCol = vec3f(0.085, 0.085, 0.095);
    let jasperCol = vec3f(0.32, 0.145, 0.085);
    let smokyQCol = vec3f(0.28, 0.195, 0.135);

    var coarseCol: vec3f;
    var coarseRough: f32;
    var coarseF0: vec3f;
    if (cid.x < 0.42) {
        coarseCol = mix(hematiteCol, jasperCol, cid.y * 0.45);
        coarseRough = mix(0.28, 0.42, cid.z);
        coarseF0 = vec3f(0.10, 0.08, 0.075);
    } else if (cid.x < 0.78) {
        coarseCol = mix(magnetiteCol, vec3f(0.13, 0.125, 0.13), cid.y);
        coarseRough = mix(0.24, 0.38, cid.z);
        coarseF0 = vec3f(0.12, 0.12, 0.13);
    } else {
        coarseCol = mix(smokyQCol, jasperCol, cid.y * 0.5);
        coarseRough = mix(0.36, 0.50, cid.z);
        coarseF0 = vec3f(0.06);
    }
    coarseCol *= mix(0.55, 1.08, smoothstep(0.0, 0.35, coarseG.edge));

    let fineG = sampleGrains(p.xz, 118.0);
    let fid = hash32(fineG.id + vec2f(19.7, 3.3));

    let quartzPale = vec3f(0.84, 0.71, 0.52);
    let quartzGold = vec3f(0.73, 0.57, 0.38);
    let quartzWarm = vec3f(0.64, 0.47, 0.31);
    var fineCol = mix(quartzGold, quartzPale, fid.x);
    fineCol = mix(fineCol, quartzWarm, fid.y * 0.45);

    let fineSpeck = step(0.95, fid.z);
    fineCol = mix(fineCol, vec3f(0.16, 0.12, 0.10), fineSpeck * 0.72);
    fineCol *= mix(0.76, 1.04, smoothstep(0.0, 0.25, fineG.edge));

    let uWind = dot(p.xz, WIND_DIR);
    let vCross = dot(p.xz, CROSS_DIR);
    let streakNoise = fbm2(vec2f(uWind * 14.0, vCross * 3.8));
    fineCol *= (0.94 + 0.12 * streakNoise);

    let rolledDark = smoothstep(0.74, 0.92, hash12(coarseG.id + vec2f(31.4))) * ri.leeMask * mix(0.35, 0.75, openAmt);
    let armorBlend = clamp(max(ri.crestMask, rolledDark * 0.85), 0.0, 1.0);
    let grainOverlay = smoothstep(0.18, 0.55, armorBlend * (0.62 + 0.72 * coarseG.dome));

    let topAlbedo = mix(fineCol, coarseCol, grainOverlay);
    let topRough = mix(mix(0.62, 0.76, fid.y), coarseRough, grainOverlay);
    let topF0 = mix(vec3f(0.042), coarseF0, grainOverlay);

    let coarseGrad = coarseG.localDir * (1.85 * coarseG.dome) * grainOverlay;
    let fineGrad = fineG.localDir * (0.92 * fineG.dome) * (1.0 - grainOverlay * 0.7);
    let slipMicro = (valueNoise(vec2f(uWind * 42.0, vCross * 12.0)) - 0.5) * 0.14 * ri.leeMask;

    let topN = normalize(geomN + vec3f(coarseGrad.x + fineGrad.x + slipMicro, 0.0, coarseGrad.y + fineGrad.y));

    let strataCoord = p.y * 44.0 + uWind * 14.5 + 1.4 * fbm2(vec2f(uWind * 3.5, vCross * 3.5));
    let strataBand = 0.5 + 0.5 * sin(strataCoord);
    let heavySeam = smoothstep(0.80, 0.96, sin(strataCoord * 0.5 + 0.9));
    let cutQuartz = mix(vec3f(0.64, 0.50, 0.34), vec3f(0.78, 0.65, 0.47), strataBand);
    var cutAlbedo = mix(cutQuartz, vec3f(0.22, 0.15, 0.12), heavySeam * mix(0.45, 0.78, openAmt));
    let cutGrain = valueNoise(vec2f(p.x + p.z, p.y) * 140.0);
    cutAlbedo *= (0.90 + 0.18 * cutGrain);
    cutAlbedo *= mix(0.84, 1.0, smoothstep(0.0, 0.06, p.y));

    let cutN = normalize(geomN + (vec3f(cutGrain, valueNoise(p.xz * 130.0), cutGrain) - vec3f(0.5)) * 0.06);

    var finalAlbedo = mix(cutAlbedo, topAlbedo, topMask);
    finalAlbedo = mix(finalAlbedo, mix(cutAlbedo, topAlbedo, 0.65) * 1.03, bevelMask * 0.35);

    let finalN = normalize(mix(cutN, topN, topMask));
    let finalRough = mix(0.72, topRough, topMask);
    let finalF0 = mix(vec3f(0.038), topF0, topMask);

    let glintSeed = hash32(select(fineG.id, coarseG.id, grainOverlay > 0.5) + vec2f(71.3, 12.9));
    let randFacet = normalize(finalN + (glintSeed - vec3f(0.5)) * 0.95);
    var glint = pow(max(dot(reflect(-V, randFacet), normalize(vec3f(-0.6, 0.7, 0.4))), 0.0), 48.0);
    glint *= topMask * mix(0.18, 0.48, grainOverlay);

    var m: MatParams;
    m.albedo = finalAlbedo;
    m.normal = finalN;
    m.rough = finalRough;
    m.F0 = finalF0;
    m.sss = mix(0.10, mix(0.32, 0.08, grainOverlay), topMask);
    m.glint = glint;
    return m;
}

fn shadeScene(ro: vec3f, rd: vec3f) -> vec3f {
    var t = 0.0;
    let tMax = 14.0;
    var hit = false;
    for (var i: i32 = 0; i < 128; i = i + 1) {
        let p = ro + rd * t;
        let d = mapScene(p);
        if (d < 0.0007) {
            hit = true;
            break;
        }
        t += d;
        if (t > tMax) { break; }
    }

    if (!hit) {
        return studioEnv(rd, u.light_mode) * 0.85;
    }

    let p = ro + rd * t;
    let V = -rd;
    let dHero = mapHero(p);
    let isBench = (p.y <= dHero + 0.001);

    var keyDir: vec3f;
    var fillDir: vec3f;
    var rimDir: vec3f;
    var keyCol: vec3f;
    var fillCol: vec3f;
    var rimCol: vec3f;
    var keyShadowK: f32;

    if (u.light_mode == 1) {
        keyDir = normalize(vec3f(-0.72, 0.62, 0.42));
        fillDir = normalize(vec3f(0.78, 0.44, 0.45));
        rimDir = normalize(vec3f(0.25, 0.52, -0.82));
        keyCol = vec3f(2.35);
        fillCol = vec3f(0.72);
        rimCol = vec3f(0.95);
        keyShadowK = 10.0;
    } else if (u.light_mode == 2) {
        keyDir = normalize(vec3f(-0.92, 0.23, 0.30));
        fillDir = normalize(vec3f(0.72, 0.55, 0.42));
        rimDir = normalize(vec3f(0.55, 0.32, -0.77));
        keyCol = vec3f(3.15, 2.72, 2.22);
        fillCol = vec3f(0.55, 0.62, 0.74);
        rimCol = vec3f(0.95, 0.90, 0.82);
        keyShadowK = 14.0;
    } else if (u.light_mode == 3) {
        keyDir = normalize(vec3f(-0.42, 0.44, -0.80));
        fillDir = normalize(vec3f(0.58, 0.50, 0.64));
        rimDir = normalize(vec3f(0.52, 0.36, -0.78));
        keyCol = vec3f(2.90, 2.65, 2.35);
        fillCol = vec3f(0.88, 0.94, 1.05);
        rimCol = vec3f(1.45, 1.32, 1.18);
        keyShadowK = 11.0;
    } else {
        keyDir = normalize(vec3f(-0.76, 0.56, 0.34));
        fillDir = normalize(vec3f(0.80, 0.48, 0.36));
        rimDir = normalize(vec3f(0.30, 0.50, -0.81));
        keyCol = vec3f(2.55, 2.40, 2.18);
        fillCol = vec3f(0.68, 0.76, 0.88);
        rimCol = vec3f(1.05, 0.98, 0.90);
        keyShadowK = 10.5;
    }

    var col = vec3f(0.0);

    if (isBench) {
        let N = vec3f(0.0, 1.0, 0.0);
        let bNoise = fbm2(p.xz * 2.2);
        let bFine = valueNoise(p.xz * 48.0);
        let benchBase = select(vec3f(0.22, 0.215, 0.208), vec3f(0.22), u.light_mode == 1);
        let albedo = benchBase * (0.93 + 0.12 * bNoise) * (0.97 + 0.06 * bFine);
        let rough = mix(0.66, 0.78, bNoise);
        let F0 = vec3f(0.035);

        let shKey = softShadowHero(p + N * 0.014, keyDir, 5.5, keyShadowK);
        let shFill = softShadowHero(p + N * 0.014, fillDir, 5.5, 5.0);
        var ao = calcAO(p, N);

        let dEdge = sdRoundBox2D(p.xz, SWATCH_HALF, 0.055);
        let contactAO = smoothstep(-0.02, 0.14, dEdge);
        ao *= mix(0.38, 1.0, contactAO);

        col += evalLight(N, V, keyDir, keyCol * shKey, albedo, rough, F0, 0.0);
        col += evalLight(N, V, fillDir, fillCol * shFill, albedo, rough, F0, 0.0);
        col += evalLight(N, V, rimDir, rimCol * 0.65, albedo, rough, F0, 0.0);

        let envDiff = studioEnv(N, u.light_mode);
        let envSpec = studioEnv(reflect(-V, N), u.light_mode);
        let F = F_Schlick(max(dot(N, V), 0.0), F0);
        col += (albedo * envDiff * 0.42 + envSpec * F * (1.0 - rough) * 0.45) * ao;

        let distFade = smoothstep(3.2, 11.5, length(p.xz));
        col = mix(col, studioEnv(rd, u.light_mode) * 0.85, distFade);
    } else {
        let geomN = calcNormal(p);
        let openAmt = clamp(u.open, 0.0, 1.0);
        let mat = evalHeroMaterial(p, geomN, V, openAmt);
        let N = mat.normal;

        let shKey = softShadowHero(p + geomN * 0.014, keyDir, 4.5, keyShadowK);
        let shFill = softShadowHero(p + geomN * 0.014, fillDir, 4.5, 5.5);
        let ao = calcAO(p, geomN);

        col += evalLight(N, V, keyDir, keyCol * shKey, mat.albedo, mat.rough, mat.F0, mat.sss);
        col += evalLight(N, V, fillDir, fillCol * shFill, mat.albedo, mat.rough, mat.F0, mat.sss);
        col += evalLight(N, V, rimDir, rimCol, mat.albedo, mat.rough, mat.F0, mat.sss);

        col += keyCol * mat.glint * shKey * 0.22;

        let R = reflect(-V, N);
        let envDiff = studioEnv(N, u.light_mode);
        let envSpec = studioEnv(R, u.light_mode);
        let F = F_Schlick(max(dot(N, V), 0.0), mat.F0);

        col += mat.albedo * envDiff * 0.46 * ao;
        col += envSpec * F * mix(0.65, 0.16, mat.rough) * ao;

        let sandBounce = select(vec3f(0.075, 0.055, 0.036), vec3f(0.055), u.light_mode == 1);
        col += mat.albedo * sandBounce * (0.45 + 0.55 * ao);
    }

    return col;
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    let uv = (fc - 0.5 * u.res.xy) / max(u.res.y, 1.0);

    let yaw = 0.08 * sin(u.time * 0.22);
    var ro: vec3f;
    var ta: vec3f;
    var focal: f32;

    if (u.cam_mode == 1) {
        ro = vec3f(0.42 + 0.12 * sin(yaw), 0.78, 0.92 + 0.08 * cos(yaw));
        ta = vec3f(-0.04, 0.27, 0.02);
        focal = 2.35;
    } else {
        let r = 3.42;
        let baseAng = 0.54 + yaw;
        ro = vec3f(sin(baseAng) * r, 1.92, cos(baseAng) * r);
        ta = vec3f(0.0, 0.14, 0.0);
        focal = 1.58;
    }

    let cw = normalize(ta - ro);
    let cu = normalize(cross(cw, vec3f(0.0, 1.0, 0.0)));
    let cv = cross(cu, cw);
    let rd = normalize(uv.x * cu + uv.y * cv + focal * cw);

    var col = shadeScene(ro, rd);

    col *= 0.78;
    col = acesToneMap(col);

    let vig = 1.0 - 0.12 * dot(uv, uv);
    col *= vig;

    col = pow(max(col, vec3f(0.0)), vec3f(1.0 / 2.2));

    if (u.light_mode == 1) {
        col = vec3f(dot(col, vec3f(0.2126, 0.7152, 0.0722)));
    }

    return vec4f(col, 1.0);
}
