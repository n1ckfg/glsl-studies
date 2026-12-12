// Lion mane
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-fur-lib-05-lion-mane
// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Ported from fur/lib/05_lion_mane.glsl. The hero camera comes from the page
// defaults; the standard Uniforms block supplies grayscale and macro modes.

struct Uniforms {
    res: vec2f,
    time: f32,
    open: f32,
    light_mode: i32,
    cam_mode: i32,
    _pad0: i32,
    _pad1: i32,
    cam_pos: vec3f,
    cam_target: vec3f,
    light_dir: vec3f,
    cam_fov: f32,
    internal_light: f32,
    exposure: f32,
    light_preset: i32,
    light_mask: i32,
    seed: f32,
    debug_mode: i32,
    density: f32,
    length: f32,
    mode_param: f32,
    bg_color: vec3f,
    pressure: f32,
    dilation: f32,
    dew: f32,
    wind_strength: f32,
    wind_dir: vec3f,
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
    maxLen: f32,
    gravitySag: f32,
    lockScale: f32,
    strandFreq: f32,
    density: f32,
    beta: f32,
    melanism: f32,
    seed: f32,
    colorMode: i32,
    lightMode: i32,
};

fn furSpecDefault() -> FurSpec {
    var s: FurSpec;
    let lenMul = clamp(select(1.0, u.length, u.length > 0.0), 0.35, 2.0);
    let denMul = clamp(select(1.0, u.density, u.density > 0.0), 0.35, 2.0);
    s.maxLen = 0.25 * lenMul;
    s.gravitySag = 0.18 * lenMul;
    s.lockScale = 4.6;
    s.strandFreq = 42.0 * sqrt(denMul);
    s.density = denMul;
    s.beta = 0.19;
    s.melanism = clamp(u.mode_param, 0.0, 1.0);
    s.seed = u.seed;
    s.colorMode = 0;
    s.lightMode = u.light_mode;
    return s;
}

fn hash12(p: vec2f) -> f32 {
    var q = fract(vec3f(p.xyx) * 0.1031);
    q = q + vec3f(dot(q, q.yzx + 33.33));
    return fract((q.x + q.y) * q.z);
}
fn hash13(q_in: vec3f) -> f32 {
    var q = fract(q_in * 0.1031);
    q = q + vec3f(dot(q, q.zyx + 31.32));
    return fract((q.x + q.y) * q.z);
}
fn hash33(q_in: vec3f) -> vec3f {
    var q = fract(q_in * vec3f(0.1031, 0.1030, 0.0973));
    q = q + vec3f(dot(q, q.yxz + 33.33));
    return fract((q.xxy + q.yxx) * q.zyx);
}
fn vnoise3(p: vec3f) -> f32 {
    let i = floor(p);
    var f = p - i;
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(mix(hash13(i), hash13(i + vec3f(1.0, 0.0, 0.0)), f.x),
                   mix(hash13(i + vec3f(0.0, 1.0, 0.0)), hash13(i + vec3f(1.0, 1.0, 0.0)), f.x), f.y),
               mix(mix(hash13(i + vec3f(0.0, 0.0, 1.0)), hash13(i + vec3f(1.0, 0.0, 1.0)), f.x),
                   mix(hash13(i + vec3f(0.0, 1.0, 1.0)), hash13(i + vec3f(1.0, 1.0, 1.0)), f.x), f.y), f.z);
}
fn fbm3(p_in: vec3f) -> f32 {
    var a = 0.5;
    var s = 0.0;
    var p = p_in;
    for (var i: i32 = 0; i < 4; i = i + 1) {
        s += a * vnoise3(p);
        p = p * 2.03 + vec3f(2.3, 4.1, 1.7);
        a *= 0.5;
    }
    return s;
}

struct Locks {
    f1: f32,
    f2: f32,
    cellRnd: vec3f,
    toCenter: vec3f,
};

fn voronoiLocks3D(x: vec3f, jitter: f32) -> Locks {
    let n = floor(x);
    let f = x - n;
    var d1 = 8.0;
    var d2 = 8.0;
    var bestR = vec3f(0.5);
    var bestV = vec3f(0.0);
    for (var k: i32 = -1; k <= 1; k = k + 1) {
        for (var j: i32 = -1; j <= 1; j = j + 1) {
            for (var i: i32 = -1; i <= 1; i = i + 1) {
                let g = vec3f(f32(i), f32(j), f32(k));
                let r = hash33(n + g);
                let v = g + 0.5 + jitter * (r - 0.5) - f;
                let d = dot(v, v);
                if (d < d1) {
                    d2 = d1;
                    d1 = d;
                    bestR = r;
                    bestV = v;
                } else if (d < d2) {
                    d2 = d;
                }
            }
        }
    }
    var out: Locks;
    out.f1 = sqrt(d1);
    out.f2 = sqrt(d2);
    out.cellRnd = bestR;
    out.toCenter = bestV;
    return out;
}

fn furBaseSDF(p: vec3f, s: FurSpec) -> f32 {
    var q = p - vec3f(0.0, 0.08, 0.0);
    q = vec3f(q.x + 0.025 * sin(q.y * 2.8 + 0.4), q.y, q.z + 0.020 * cos(q.x * 2.4 - 0.3));
    var r = vec3f(0.32, 0.30, 0.27);
    r.x *= mix(1.16, 0.84, smoothstep(-0.24, 0.26, q.y));
    let qn = q / r;
    let k0 = length(qn);
    let k1 = length(qn / r);
    return k0 * (k0 - 1.0) / max(k1, 1e-4);
}

fn furOuterBound(p: vec3f, s: FurSpec) -> f32 {
    let extraDown = smoothstep(0.18, -0.45, p.y) * s.gravitySag * 0.45;
    return furBaseSDF(p, s) - (s.maxLen * 1.12 + extraDown);
}

fn baseNormal(p: vec3f, s: FurSpec) -> vec3f {
    let e = vec2f(2.0e-3, -2.0e-3);
    return normalize(
        e.xyy * furBaseSDF(p + e.xyy, s) +
        e.yyx * furBaseSDF(p + e.yyx, s) +
        e.yxy * furBaseSDF(p + e.yxy, s) +
        e.xxx * furBaseSDF(p + e.xxx, s));
}

fn furFlowDir(p: vec3f, n: vec3f, s: FurSpec) -> vec3f {
    let partLine = 0.055 + 0.045 * sin(p.y * 3.2 + p.z * 2.1 + s.seed);
    let side = smoothstep(-0.22, 0.22, p.x - partLine) * 2.0 - 1.0;
    let sway = 0.22 * sin(p.y * 3.4 + p.z * 2.6 + s.seed * 1.3);
    let sweep = vec3f(side * (0.48 + 0.16 * sway), -0.86, -0.26 + 0.18 * sin(p.x * 3.1));
    let tang = sweep - n * min(dot(sweep, n), 0.12);
    let l = length(tang);
    return select(vec3f(0.0, -1.0, 0.0), tang / l, l > 1e-4);
}

struct Sample {
    albedo: vec3f,
    density: f32,
    tangent: vec3f,
    rough: f32,
    compId: i32,
};

fn furSample(p: vec3f, n: vec3f, h: f32, hNorm: f32, s: FurSpec) -> Sample {
    let flow = furFlowDir(p, n, s);
    var sideDir = cross(flow, n);
    let sl = length(sideDir);
    sideDir = select(normalize(cross(flow, vec3f(1.0, 0.0, 0.0))), sideDir / sl, sl > 1e-4);

    let grav = vec3f(0.0, -1.0, 0.0);
    let sag = pow(hNorm, 1.55) * s.gravitySag;
    let pRoot = p - n * (h * 0.92) - flow * (h * 0.58) - grav * (sag * 0.72);

    let collarCenter = vec3f(0.0, 0.08, 0.0);
    let uRoot = normalize(pRoot - collarCenter);

    let wavePhase = uRoot * 4.2 + vec3f(s.seed * 3.1, 1.7, 2.9);
    let curlFreq = 4.2;
    let phA = hNorm * curlFreq + vnoise3(wavePhase) * TAU;
    let phB = hNorm * (curlFreq * 0.82) + vnoise3(wavePhase + 7.3) * TAU;
    let curlTan = (sideDir * sin(phA) + cross(uRoot, sideDir) * cos(phB)) * (0.09 * hNorm * hNorm);
    let uCurled = normalize(uRoot + curlTan);

    let lockCoord = uCurled * s.lockScale + vec3f(s.seed * 1.3, 0.0, s.seed * 0.7);
    let lk = voronoiLocks3D(lockCoord, 0.88);
    let lockRnd = lk.cellRnd;

    let regionLen = mix(1.08, 0.72, smoothstep(-0.45, 0.65, uRoot.y));
    let asym = 1.0 + 0.16 * sin(uRoot.x * 3.8 - uRoot.z * 2.6 + s.seed);
    let lockLen = clamp((0.48 + 0.56 * lockRnd.x) * regionLen * asym, 0.28, 1.06);

    let uu = clamp(hNorm / max(lockLen, 0.08), 0.0, 1.0);
    let lockRad = mix(0.46, 0.04, pow(uu, 0.80));
    let ribbonWarp = 1.0 + 0.22 * sin(lockRnd.y * TAU + uu * 3.6);
    let lockDist = lk.f1 * ribbonWarp;
    let lockMask = select(0.0, smoothstep(lockRad + 0.05, lockRad - 0.06, lockDist), hNorm < lockLen);

    let subCoord = normalize(uRoot + curlTan * 1.4) * (s.lockScale * 1.75) + vec3f(5.3, 2.7, 9.1);
    let sk = voronoiLocks3D(subCoord, 0.90);
    let subRnd = sk.cellRnd;
    let subLen = clamp((0.52 + 0.52 * subRnd.x) * regionLen, 0.28, 1.04);
    let us = clamp(hNorm / max(subLen, 0.08), 0.0, 1.0);
    let subRad = mix(0.32, 0.03, pow(us, 0.75));
    let subMask = select(0.0, smoothstep(subRad + 0.04, subRad - 0.05, sk.f1), hNorm < subLen && subRnd.z > 0.40);

    let strandCoord = uCurled * s.strandFreq;
    let str1 = vnoise3(strandCoord);
    let str2 = vnoise3(strandCoord * 2.15 + 11.3);
    let strandTex = mix(str1, str2, 0.45);

    let fibreCarve = smoothstep(0.12 + 0.36 * uu, 0.60 + 0.24 * uu, strandTex);
    let mainDens = lockMask * mix(0.48, 1.0, fibreCarve) * smoothstep(1.0, 0.80, uu);
    let subDens = subMask * smoothstep(0.22 + 0.34 * us, 0.70 + 0.20 * us, strandTex) * smoothstep(1.0, 0.78, us);

    let underLen = 0.26 + 0.08 * lockRnd.z;
    let underMask = smoothstep(underLen, 0.02, hNorm) * mix(0.68, 1.0, str1);

    let rawDens = max(max(mainDens, subDens * 0.90), underMask * 0.88);
    var density = clamp(rawDens * s.density, 0.0, 1.0);
    density *= smoothstep(1.04, 0.88, hNorm);

    let dCurlA = cos(phA) * 0.26 * hNorm;
    let activeRnd = select(lockRnd, subRnd, subDens > mainDens);
    let lockT = normalize(mix(n * 0.75 + flow * 0.65, flow * 0.68 + grav * 0.74, smoothstep(0.0, 0.72, hNorm))
                          + sideDir * dCurlA + (activeRnd - 0.5) * 0.16);
    let tangent = lockT;

    let isUnder = (underMask * 0.85 > max(mainDens, subDens * 0.92));
    let compId = select(1, 0, isUnder);
    let activeU = select(uu, us, subDens > mainDens);

    let darkZone0 = smoothstep(0.26, -0.32, pRoot.y) * 0.62
                  + smoothstep(0.18, 0.88, activeU) * 0.36
                  + (activeRnd.z - 0.5) * 0.30;
    let darkZone = clamp(darkZone0 + s.melanism * 0.48, 0.0, 1.0);

    let tawny = vec3f(0.60, 0.38, 0.14);
    let chestnut = vec3f(0.24, 0.115, 0.050);
    let umber = vec3f(0.048, 0.032, 0.022);

    var lockCol = mix(tawny, chestnut, smoothstep(0.14, 0.62, darkZone));
    lockCol = mix(lockCol, umber, smoothstep(0.54, 0.96, darkZone));
    lockCol *= mix(0.68, 1.24, strandTex);
    lockCol *= mix(0.50, 1.06, smoothstep(0.0, 0.42, hNorm));

    var out: Sample;
    out.albedo = lockCol;
    out.density = density;
    out.tangent = tangent;
    out.rough = mix(s.beta * 1.15, s.beta * 0.85, activeU);
    out.compId = compId;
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

    let tilt = 0.042;
    let R = vec3f(F * 0.22 * chalf * gaussLobe(th + 2.0 * tilt, rough * 1.15)) * norm;
    let nTT = exp(-7.5 * chalf * chalf) * 0.45 + pow(shalf, 14.0) * 0.75;
    let TT = (1.0 - F) * (1.0 - F) * A1 * sqrt(A1) * 0.48 * nTT * gaussLobe(th - tilt, 0.7 * rough + 0.05) * norm;
    let TRT = (1.0 - F) * (1.0 - F) * 0.16 * A1 * A1 * (0.4 + 0.6 * chalf) * gaussLobe(th - 3.0 * tilt, 2.0 * rough) * norm;

    let nl = clamp((dot(N, L) + 0.38) / 1.38, 0.0, 1.0);
    let diff = albedo * (0.52 * nl + 0.48 * cI * nl) * 0.92;
    let spec = clamp(R + TRT, vec3f(0.0), vec3f(1.25)) * 0.42;
    let trans = clamp(TT, vec3f(0.0), vec3f(1.45)) * scatter;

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
        l.C1 = vec3f(2.10, 2.00, 1.88);
        l.L2 = normalize(vec3f(-0.65, 0.45, 0.55));
        l.C2 = vec3f(0.24, 0.26, 0.30);
        l.amb = vec3f(0.11);
    } else if (mode == 3) {
        l.L1 = normalize(vec3f(-0.22, 0.45, -0.88));
        l.C1 = vec3f(2.45, 2.28, 2.05);
        l.L2 = normalize(vec3f(0.55, 0.35, 0.75));
        l.C2 = vec3f(0.32, 0.34, 0.38);
        l.amb = vec3f(0.11);
    } else {
        l.L1 = normalize(vec3f(0.60, 0.74, 0.56));
        l.C1 = vec3f(1.70, 1.60, 1.44);
        l.L2 = normalize(vec3f(-0.74, 0.36, -0.56));
        l.C2 = vec3f(0.56, 0.62, 0.74);
        l.amb = vec3f(0.20, 0.20, 0.22);
    }
    return l;
}

fn studioBackdrop(ro: vec3f, rd: vec3f) -> vec3f {
    if (u.bg_color.x >= 0.0) { return u.bg_color; }
    let g = clamp(rd.y * 0.5 + 0.5, 0.0, 1.0);
    let sky = mix(vec3f(0.20, 0.20, 0.21), vec3f(0.32, 0.33, 0.35), smoothstep(0.25, 0.9, g));
    if (rd.y < -0.001) {
        let tf = (-0.98 - ro.y) / rd.y;
        if (tf > 0.0 && tf < 18.0) {
            let fp = ro + rd * tf;
            let r2 = dot(fp.xz, fp.xz);
            let sh = 1.0 - 0.50 * exp(-r2 * 0.95);
            let flr = vec3f(0.24, 0.235, 0.225) * sh;
            return mix(sky, flr, exp(-tf * 0.14));
        }
    }
    return sky;
}

fn furRender(ro: vec3f, rd: vec3f, s: FurSpec, fc: vec2f) -> vec3f {
    let bg = studioBackdrop(ro, rd);

    let bRad = 0.55 + s.maxLen + s.gravitySag * 0.65;
    let b = dot(ro, rd);
    let c = dot(ro, ro) - bRad * bRad;
    let disc = b * b - c;
    if (disc < 0.0) { return bg; }
    let tNear = max(0.0, -b - sqrt(disc));
    let tFar = -b + sqrt(disc);
    if (tFar <= 0.0) { return bg; }

    var t = tNear;
    var hitEnv = false;
    for (var i: i32 = 0; i < 48; i = i + 1) {
        let d = furOuterBound(ro + rd * t, s);
        if (d < 0.003) { hitEnv = true; break; }
        t += max(d * 0.85, 0.005);
        if (t > tFar) { break; }
    }
    if (!hitEnv) { return bg; }

    let rig = getLights(s.lightMode);
    let L1 = rig.L1;
    let C1 = rig.C1;
    let L2 = rig.L2;
    let C2 = rig.C2;
    let amb = rig.amb;

    let jitter = hash12(fc + fract(u.time) * 17.0);
    let stepBase = clamp(s.maxLen / 34.0, 0.006, 0.016);
    t += jitter * stepBase;

    var accum = vec3f(0.0);
    var trans = 1.0;
    var hitSkin = false;
    var skinPos = vec3f(0.0);

    for (var i: i32 = 0; i < 80; i = i + 1) {
        if (trans < 0.015 || t > tFar) { break; }
        let p = ro + rd * t;
        let dBase = furBaseSDF(p, s);

        if (dBase <= 0.0) {
            hitSkin = true;
            skinPos = p - rd * (dBase * 0.5);
            break;
        }
        let localEnv = s.maxLen * (1.12 + smoothstep(0.25, -0.55, p.y) * 0.35);
        if (dBase > localEnv) {
            t += max((dBase - localEnv) * 0.72, stepBase * 1.4);
            continue;
        }

        let hNorm = clamp(dBase / max(localEnv, 1e-4), 0.0, 1.0);
        let n = baseNormal(p, s);
        let samp = furSample(p, n, dBase, hNorm, s);

        if (samp.density > 0.008) {
            // V3D codegen is unstable with a second in-loop furSample probe at this
            // depth; the analytic selfDepth term below carries the lock occlusion.
            let shOcc = 0.0;
            let selfDepth = (1.0 - hNorm) * s.density;
            let nDotL1 = dot(n, L1);
            let bodyVis1 = smoothstep(-0.28, 0.28, nDotL1);
            let sh1 = exp(-1.55 * selfDepth - 1.45 * shOcc) * bodyVis1;
            let sh2 = exp(-1.15 * selfDepth) * smoothstep(-0.32, 0.35, dot(n, L2));

            let rimScatter = smoothstep(0.25, 0.92, hNorm) * (1.0 - 0.55 * shOcc);

            let lit = furShadeFibre(samp.tangent, n, L1, -rd, samp.albedo, samp.rough, sh1, rimScatter, samp.compId) * C1
                    + furShadeFibre(samp.tangent, n, L2, -rd, samp.albedo, samp.rough, sh2, rimScatter * 0.45, samp.compId) * C2
                    + samp.albedo * amb * mix(0.32, 1.0, hNorm);

            let litSafe = select(vec3f(0.0), lit, lit == lit);
            let sigmaT = samp.density * 48.0 * (0.25 / max(s.maxLen, 0.08));
            let alpha = 1.0 - exp(-sigmaT * stepBase);
            let alphaSafe = select(0.0, alpha, alpha == alpha);
            accum += trans * alphaSafe * litSafe;
            trans *= (1.0 - alphaSafe);
        }

        t += stepBase;
    }

    if (hitSkin && trans > 0.01) {
        let n = baseNormal(skinPos, s);
        let skinCol = vec3f(0.14, 0.09, 0.05);
        let nl1 = max(dot(n, L1), 0.0);
        let nl2 = max(dot(n, L2), 0.0);
        let skinLit = skinCol * (C1 * nl1 * 0.28 + C2 * nl2 * 0.25 + amb * 0.38);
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

    let ro = u.cam_pos;
    let fwd = normalize(u.cam_target - ro);
    let right = normalize(cross(fwd, vec3f(0.0, 1.0, 0.0)));
    let up = cross(right, fwd);
    let f = 1.0 / tan(radians(clamp(u.cam_fov, 15.0, 75.0)) * 0.5);
    let rd = normalize(fwd * f + right * uv.x + up * uv.y);

    var col = furRender(ro, rd, s, fc);
    col = select(vec3f(0.0), col, col == col);
    col = acesToneMap(col);
    col = pow(col, vec3f(1.0 / 2.2));

    return finish(col);
}
