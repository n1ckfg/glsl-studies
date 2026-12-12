// Red fox brush
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-fur-lib-04-red-fox-brush
// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Ported from fur/lib/04_red_fox_brush.glsl. Optional camera/coat uniforms are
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
    maxCoatHeight: f32,
    density: f32,
    lengthMul: f32,
    guardBeta: f32,
    underBeta: f32,
    seed: f32,
    colorMode: i32,
    lightMode: i32,
    modeParam: f32,
};

fn furSpecDefault() -> FurSpec {
    var s: FurSpec;
    s.maxCoatHeight = 0.255;
    s.density = 1.0;
    s.lengthMul = 1.0;
    s.guardBeta = 0.17;
    s.underBeta = 0.38;
    s.seed = 0.0;
    s.colorMode = 0;
    s.lightMode = u.light_mode;
    s.modeParam = 0.0;
    return s;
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
fn hash33(q_in: vec3f) -> vec3f {
    var q = fract(q_in * vec3f(0.1031, 0.1030, 0.0973));
    q = q + vec3f(dot(q, q.yxz + 33.33));
    return fract((q.xxy + q.yxx) * q.zyx);
}
fn hash13(q_in: vec3f) -> f32 {
    var q = fract(q_in * 0.1031);
    q = q + vec3f(dot(q, q.zyx + 31.32));
    return fract((q.x + q.y) * q.z);
}
fn vnoise3(p: vec3f) -> f32 {
    let i = floor(p);
    var f = p - i;
    f = f * f * (3.0 - 2.0 * f);
    return mix(
        mix(mix(hash13(i), hash13(i + vec3f(1.0, 0.0, 0.0)), f.x),
            mix(hash13(i + vec3f(0.0, 1.0, 0.0)), hash13(i + vec3f(1.0, 1.0, 0.0)), f.x), f.y),
        mix(mix(hash13(i + vec3f(0.0, 0.0, 1.0)), hash13(i + vec3f(1.0, 0.0, 1.0)), f.x),
            mix(hash13(i + vec3f(0.0, 1.0, 1.0)), hash13(i + vec3f(1.0, 1.0, 1.0)), f.x), f.y),
        f.z);
}
fn fbm3(p_in: vec3f) -> f32 {
    var a = 0.5;
    var s = 0.0;
    var p = p_in;
    for (var i: i32 = 0; i < 4; i = i + 1) {
        s += a * vnoise3(p);
        p = p * 2.03 + vec3f(2.7, 1.9, 4.1);
        a *= 0.5;
    }
    return s;
}

fn tailSpine(uu: f32) -> vec3f {
    let x = mix(-0.92, 0.86, uu);
    let y = 0.11 * sin(uu * PI * 1.15 - 0.25) - 0.05 * uu;
    let z = 0.10 * sin(uu * PI * 1.65 + 0.35) * smoothstep(0.0, 0.25, uu);
    return vec3f(x, y, z);
}

fn tailSpineTan(uu: f32) -> vec3f {
    let eps = 0.01;
    return normalize(tailSpine(min(uu + eps, 1.0)) - tailSpine(max(uu - eps, 0.0)));
}

fn closestSpineU(p: vec3f) -> f32 {
    var uu = clamp((p.x + 0.92) / 1.78, 0.0, 1.0);
    for (var i: i32 = 0; i < 2; i = i + 1) {
        let c = tailSpine(uu);
        let t = tailSpine(min(uu + 0.01, 1.0)) - tailSpine(max(uu - 0.01, 0.0));
        let denom = max(dot(t, t), 1e-5);
        uu = clamp(uu + dot(p - c, t) * 0.02 / denom, 0.0, 1.0);
    }
    return uu;
}

fn tailCoreRadius(uu: f32) -> f32 {
    let rootTuck = smoothstep(-0.02, 0.08, uu);
    return mix(0.064, 0.020, pow(uu, 0.80)) * mix(0.62, 1.0, rootTuck) * smoothstep(1.02, 0.92, uu);
}

fn regionalCoatHeight(uu: f32, s: FurSpec) -> f32 {
    let rootRamp = smoothstep(0.0, 0.28, uu);
    let tipTaper = 1.0 - 0.56 * smoothstep(0.60, 1.0, uu);
    let profile = mix(0.56, 1.12, rootRamp) * tipTaper;
    return s.maxCoatHeight * profile;
}

fn furBaseSDF(p: vec3f, s: FurSpec) -> f32 {
    let uu = closestSpineU(p);
    let c = tailSpine(uu);
    let r = tailCoreRadius(uu);
    return length(p - c) - r;
}

fn furOuterBound(p: vec3f, s: FurSpec) -> f32 {
    let uu = closestSpineU(p);
    let c = tailSpine(uu);
    let rCore = tailCoreRadius(uu);
    let hCoat = regionalCoatHeight(uu, s);
    let plumeBoost = 0.065 * s.lengthMul * smoothstep(0.75, 1.0, uu);
    return length(p - c) - (rCore + hCoat * 1.12 + plumeBoost);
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
    let uu = closestSpineU(p);
    let spTan = tailSpineTan(uu);
    let grav = vec3f(0.0, -0.14 * smoothstep(0.15, 0.80, uu), 0.0);
    let flare = mix(0.32, 0.14, smoothstep(0.55, 1.0, uu));
    return normalize(spTan + n * flare + grav);
}

struct Cell3 {
    f1: f32,
    f2: f32,
    cellRnd: vec3f,
};

fn nearestCell3D(p: vec3f, jitter: f32) -> Cell3 {
    let i = floor(p);
    let f = p - i;
    var md1 = 8.0;
    var md2 = 8.0;
    var bestR = vec3f(0.5);
    for (var z: i32 = -1; z <= 1; z = z + 1) {
        for (var y: i32 = -1; y <= 1; y = y + 1) {
            for (var x: i32 = -1; x <= 1; x = x + 1) {
                let g = vec3f(f32(x), f32(y), f32(z));
                let r = hash33(i + g);
                let d = g + 0.5 + jitter * (r - 0.5) - f;
                let l2 = dot(d, d);
                if (l2 < md1) {
                    md2 = md1;
                    md1 = l2;
                    bestR = r;
                } else if (l2 < md2) {
                    md2 = l2;
                }
            }
        }
    }
    var out: Cell3;
    out.f1 = sqrt(md1);
    out.f2 = sqrt(md2);
    out.cellRnd = bestR;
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
    let uu = closestSpineU(p);
    let spTan = tailSpineTan(uu);
    let flow = furFlowDir(p, n, s);

    let sweepBack = h * mix(1.45, 2.05, hNorm);
    let pRoot = p - spTan * sweepBack;
    let uRoot = closestSpineU(pRoot);
    let cRoot = tailSpine(uRoot);
    let radDir = normalize(pRoot - cRoot + vec3f(1e-5, 0.0, 0.0));

    let upRef = vec3f(0.0, 1.0, 0.0);
    let sideDir = normalize(cross(spTan, upRef));
    let dorsalDir = normalize(cross(sideDir, spTan));
    let dorsalAmt = dot(radDir, dorsalDir);

    let clumpCoord = radDir * 9.5 + vec3f(uRoot * 6.5, 0.0, 0.0) + vec3f(s.seed * 3.1);
    let cc = nearestCell3D(clumpCoord, 0.80);
    let cRnd = cc.cellRnd;

    let fineCoord = radDir * (26.0 * sqrt(s.density))
                  + vec3f(uRoot * (14.0 * sqrt(s.density)), 0.0, 0.0)
                  + (cRnd - 0.5) * 1.4
                  + 0.45 * vec3f(fbm3(p * 7.0 + s.seed) - 0.5);
    let gc = nearestCell3D(fineCoord, 0.86);
    let gRnd = gc.cellRnd;

    let lockLen = 0.72 + 0.30 * cRnd.x;
    let hairLen = lockLen * (0.78 + 0.28 * gRnd.x);

    let tGuard = clamp(hNorm / max(hairLen, 0.08), 0.0, 1.0);
    let lockMask = smoothstep(0.84, 0.24, cc.f1 + 0.30 * tGuard);
    let guardRad = mix(0.46, 0.045, pow(tGuard, 0.82));
    let guardHair = select(0.0, smoothstep(guardRad + 0.12, guardRad - 0.07, gc.f1), hNorm < hairLen);
    let guardDen = guardHair * mix(0.48, 1.0, lockMask) * smoothstep(1.04, 0.80, tGuard);

    let underTop = 0.52 + 0.12 * fbm3(pRoot * 9.0 + s.seed);
    let underNoise = fbm3(p * 24.0 - spTan * (h * 4.0) + s.seed);
    let underDen = smoothstep(underTop + 0.08, underTop - 0.24, hNorm) * mix(0.62, 1.08, underNoise);

    let isGuard = (hNorm > underTop * 0.70) || (guardDen > underDen * 0.72);

    var totalDen = clamp(max(underDen * 0.96, guardDen * 1.10), 0.0, 1.0);
    totalDen *= clamp(s.density, 0.35, 2.0);

    let disorder = (gRnd - 0.5) * select(0.65, 0.24, isGuard);
    let tangent = normalize(flow + disorder + radDir * select(0.35, 0.14 * (1.0 - hNorm), isGuard));
    let rough = select(s.underBeta, s.guardBeta, isGuard);

    let whiteTag = smoothstep(0.70 + 0.10 * (cRnd.z - 0.5), 0.83 + 0.08 * (gRnd.z - 0.5), uRoot);
    let violetGland = exp(-pow((uRoot - 0.22) / 0.11, 2.0)) * smoothstep(0.15, 0.75, dorsalAmt);
    let ventralPale = smoothstep(-0.15, -0.78, dorsalAmt);

    let russet = vec3f(0.56, 0.21, 0.065);
    let ochre = vec3f(0.74, 0.39, 0.14);
    let charcoal = vec3f(0.055, 0.048, 0.045);
    let creamTag = mix(vec3f(0.78, 0.75, 0.69), vec3f(0.90, 0.88, 0.83), gRnd.y);

    var albedo: vec3f;
    if (!isGuard) {
        let ufBase = mix(vec3f(0.16, 0.15, 0.16), mix(russet * 0.85, ochre * 0.75, ventralPale), smoothstep(0.12, 0.55, hNorm));
        albedo = mix(ufBase, creamTag * 0.86, whiteTag);
    } else {
        var shaft = mix(vec3f(0.18, 0.16, 0.15), mix(russet, ochre, gRnd.y * 0.65 + ventralPale * 0.35), smoothstep(0.05, 0.38, tGuard));
        var blackTipStrength = mix(0.28, 0.78, smoothstep(-0.2, 0.65, dorsalAmt)) * (0.45 + 0.55 * gRnd.z);
        blackTipStrength = clamp(blackTipStrength + violetGland * 0.55, 0.0, 0.92);
        let tipBand = smoothstep(0.56, 0.86, tGuard);
        shaft = mix(shaft, charcoal, tipBand * blackTipStrength * (1.0 - whiteTag));
        albedo = mix(shaft, creamTag, whiteTag);
    }
    albedo *= mix(0.65, 1.04, smoothstep(0.0, 0.65, hNorm));

    var out: Sample;
    out.albedo = albedo;
    out.density = totalDen;
    out.tangent = tangent;
    out.rough = rough;
    out.compId = select(0, 1, isGuard);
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

    let F = 0.046 + 0.954 * pow(clamp(1.0 - cd * chalf, 0.0, 1.0), 5.0);
    let sigma = fibrePigment(albedo, rough);
    let ct = sqrt(max(1.0 - (1.0 - cd * cd) / 2.4, 0.22));
    let A1 = exp(-sigma * (0.85 + 0.35 * chalf * chalf) / ct);

    let tilt = select(0.025, 0.045, compId == 1);
    let specScale = select(0.22, 0.58, compId == 1);
    let R = vec3f(F * 0.24 * chalf * gaussLobe(th + 2.0 * tilt, rough)) * norm;
    let nTT = exp(-7.5 * chalf * chalf) * 0.50 + pow(shalf, 14.0) * 0.85;
    let TT = (1.0 - F) * (1.0 - F) * A1 * sqrt(A1) * 0.55 * nTT * gaussLobe(th - tilt, 0.65 * rough + 0.05) * norm;
    let TRT = (1.0 - F) * (1.0 - F) * 0.18 * A1 * A1 * (0.4 + 0.6 * chalf) * gaussLobe(th - 3.0 * tilt, 2.0 * rough) * norm;

    let wrap = select(0.62, 0.42, compId == 1);
    let nl = clamp((dot(N, L) + wrap) / (1.0 + wrap), 0.0, 1.0);
    let diff = albedo * (0.50 * nl + 0.50 * cI * nl) * 0.90;

    let spec = clamp(R + TRT, vec3f(0.0), vec3f(1.45)) * specScale;
    let trans = clamp(TT, vec3f(0.0), vec3f(1.35)) * scatter;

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
        l.C2 = vec3f(0.22, 0.24, 0.28);
        l.amb = vec3f(0.10);
    } else if (mode == 3) {
        l.L1 = normalize(vec3f(-0.22, 0.48, -0.88));
        l.C1 = vec3f(2.35, 2.25, 2.10);
        l.L2 = normalize(vec3f(0.55, 0.35, 0.75));
        l.C2 = vec3f(0.32, 0.34, 0.38);
        l.amb = vec3f(0.11);
    } else {
        l.L1 = normalize(vec3f(0.60, 0.74, 0.58));
        l.C1 = vec3f(1.68, 1.60, 1.48);
        l.L2 = normalize(vec3f(-0.72, 0.36, -0.58));
        l.C2 = vec3f(0.58, 0.64, 0.74);
        l.amb = vec3f(0.20, 0.21, 0.23);
    }
    return l;
}

fn studioBackdrop(ro: vec3f, rd: vec3f, s: FurSpec) -> vec3f {
    let g = clamp(rd.y * 0.5 + 0.5, 0.0, 1.0);
    let sky = mix(vec3f(0.20, 0.20, 0.21), vec3f(0.32, 0.33, 0.35), smoothstep(0.25, 0.9, g));
    if (rd.y < -0.001) {
        let tf = (-0.58 - ro.y) / rd.y;
        if (tf > 0.0 && tf < 18.0) {
            let fp = ro + rd * tf;
            let sh = 1.0 - 0.45 * exp(-(fp.x * fp.x * 0.65 + fp.z * fp.z * 2.2));
            let flr = vec3f(0.24, 0.235, 0.225) * sh;
            return mix(sky, flr, exp(-tf * 0.14));
        }
    }
    return sky;
}

fn furRender(ro: vec3f, rd: vec3f, s: FurSpec, fc: vec2f) -> vec3f {
    let bg = studioBackdrop(ro, rd, s);

    let bRad = 1.28 + s.maxCoatHeight;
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
        if (d < 0.002) { hitEnv = true; break; }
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
    let stepBase = clamp(s.maxCoatHeight / 28.0, 0.0055, 0.015);
    t += jitter * stepBase;

    var accum = vec3f(0.0);
    var trans = 1.0;
    var hitSkin = false;
    var skinPos = vec3f(0.0);

    for (var i: i32 = 0; i < 88; i = i + 1) {
        if (trans < 0.015 || t > tFar) { break; }
        let p = ro + rd * t;
        let uu = closestSpineU(p);
        let dBase = furBaseSDF(p, s);
        let localH = regionalCoatHeight(uu, s) + 0.055 * s.lengthMul * smoothstep(0.75, 1.0, uu);

        if (dBase <= 0.0) {
            hitSkin = true;
            skinPos = p - rd * (dBase * 0.5);
            break;
        }
        if (dBase > localH * 1.12) {
            t += max((dBase - localH) * 0.72, stepBase * 1.4);
            continue;
        }

        let hNorm = clamp(dBase / max(localH, 1e-4), 0.0, 1.0);
        let n = baseNormal(p, s);
        let samp = furSample(p, n, dBase, hNorm, s);

        if (samp.density > 0.005) {
            let selfDepth = (1.0 - hNorm) * (0.75 + 0.45 * s.density);
            let nDotL1 = dot(n, L1);
            let bodyVis1 = smoothstep(-0.32, 0.28, nDotL1);
            let sh1 = exp(-1.85 * selfDepth / max(0.32, nDotL1 + 0.38)) * bodyVis1;
            let sh2 = exp(-1.35 * selfDepth) * smoothstep(-0.35, 0.35, dot(n, L2));

            let rimScatter = smoothstep(0.30, 0.96, hNorm) * (1.0 - 0.55 * selfDepth) * select(0.45, 1.15, samp.compId == 1);

            let lit = furShadeFibre(samp.tangent, n, L1, -rd, samp.albedo, samp.rough, sh1, rimScatter, samp.compId) * C1
                    + furShadeFibre(samp.tangent, n, L2, -rd, samp.albedo, samp.rough, sh2, rimScatter * 0.55, samp.compId) * C2
                    + samp.albedo * amb * mix(0.38, 1.02, hNorm);

            let sigmaT = samp.density * select(30.0, 22.0, samp.compId == 1) * (0.255 / max(s.maxCoatHeight, 0.08));
            let alpha = 1.0 - exp(-sigmaT * stepBase);
            accum += trans * alpha * lit;
            trans *= (1.0 - alpha);
        }

        t += stepBase;
    }

    if (hitSkin && trans > 0.01) {
        let n = baseNormal(skinPos, s);
        let skinCol = vec3f(0.14, 0.12, 0.11);
        let nl1 = max(dot(n, L1), 0.0);
        let nl2 = max(dot(n, L2), 0.0);
        let skinLit = skinCol * (C1 * nl1 * 0.30 + C2 * nl2 * 0.25 + amb * 0.40);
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
    let res = max(u.res, vec2f(1.0));
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    var uv = (fc - 0.5 * res) / res.y;
    if (u.cam_mode == 1) { uv = uv * 0.4; }

    let ro = vec3f(0.22, 0.26, 2.65);
    let ta = vec3f(0.0);
    let fov = 34.0;

    let ww = normalize(ta - ro);
    let uu = normalize(cross(ww, vec3f(0.0, 1.0, 0.0)));
    let vv = cross(uu, ww);
    let fl = 0.5 / tan(radians(fov) * 0.5);
    let rd = normalize(uu * uv.x + vv * uv.y + ww * fl);

    let s = furSpecDefault();
    var col = furRender(ro, rd, s, fc);
    col = acesToneMap(col);
    col = pow(col, vec3f(1.0 / 2.2));

    return finish(col);
}
