// Polar bear coat
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-fur-lib-09-polar-bear-coat
// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Ported from fur/lib/09_polar_bear_coat.glsl. Optional camera/coat uniforms are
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
    furHeight: f32,
    underFrac: f32,
    layRatio: f32,
    guardFreq: f32,
    underFreq: f32,
    density: f32,
    betaGuard: f32,
    betaUnder: f32,
    weather: f32,
    seed: f32,
    colorMode: i32,
    lightMode: i32,
};

fn furSpecDefault() -> FurSpec {
    var s: FurSpec;
    s.furHeight = 0.135;
    s.underFrac = 0.48;
    s.layRatio = 1.25;
    s.guardFreq = 26.0;
    s.underFreq = 58.0;
    s.density = 1.0;
    s.betaGuard = 0.22;
    s.betaUnder = 0.36;
    s.weather = 0.0;
    s.seed = 0.0;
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
        p = p * 2.03 + vec3f(3.1, 1.7, 5.3);
        a *= 0.5;
    }
    return s;
}

struct Voro { f1: f32, cellRnd: vec3f };

fn voronoi3Fast(x: vec3f, jitter: f32) -> Voro {
    let n = floor(x);
    let f = x - n;
    var md = 8.0;
    var bestR = vec3f(0.5);
    for (var k: i32 = -1; k <= 1; k = k + 1) {
        for (var j: i32 = -1; j <= 1; j = j + 1) {
            for (var i: i32 = -1; i <= 1; i = i + 1) {
                let g = vec3f(f32(i), f32(j), f32(k));
                let r = hash33(n + g);
                let d = g + 0.5 + jitter * (r - 0.5) - f;
                let l2 = dot(d, d);
                if (l2 < md) {
                    md = l2;
                    bestR = r;
                }
            }
        }
    }
    var out: Voro;
    out.f1 = sqrt(md);
    out.cellRnd = bestR;
    return out;
}

fn furBaseSDF(p: vec3f, s: FurSpec) -> f32 {
    var q = p;
    q = vec3f(q.x, q.y - 0.055 * exp(-q.x * q.x * 2.2) * smoothstep(-0.3, 0.4, q.y), q.z);
    let r = vec3f(0.84, 0.64, 0.60);
    let qn = q / r;
    let k0 = length(qn);
    let k1 = length(qn / r);
    return k0 * (k0 - 1.0) / max(k1, 1e-4);
}

fn furOuterBound(p: vec3f, s: FurSpec) -> f32 {
    return furBaseSDF(p, s) - s.furHeight * 1.15;
}

fn baseNormal(p: vec3f, s: FurSpec) -> vec3f {
    let e = vec2f(1.8e-3, -1.8e-3);
    return normalize(
        e.xyy * furBaseSDF(p + e.xyy, s) +
        e.yyx * furBaseSDF(p + e.yyx, s) +
        e.yxy * furBaseSDF(p + e.yxy, s) +
        e.xxx * furBaseSDF(p + e.xxx, s));
}

fn furFlowDir(p: vec3f, n: vec3f, s: FurSpec) -> vec3f {
    let ridgePart = smoothstep(0.15, 0.65, abs(n.y));
    var sweep = vec3f(0.52, -0.82, 0.14 * sign(p.z + 1e-4) * (1.0 - ridgePart));
    let w = fbm3(p * 2.6 + vec3f(s.seed)) - 0.5;
    sweep = vec3f(sweep.x + w * 0.35, sweep.y, sweep.z + (vnoise3(p * 3.2 + 7.1 + s.seed) - 0.5) * 0.25);
    var t = sweep - n * dot(sweep, n);
    let tl = length(t);
    if (tl < 1e-4) {
        t = normalize(cross(n, vec3f(0.0, 0.0, 1.0)));
    } else {
        t /= tl;
    }
    return t;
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
    let bitan = normalize(cross(n, flow));

    let archBack = h * s.layRatio * (0.35 + 0.65 * hNorm * hNorm);
    var pRoot = p - flow * archBack;
    let dRoot = furBaseSDF(pRoot, s);
    pRoot -= n * dRoot;

    let clumpNoise = fbm3(pRoot * 5.2 + vec3f(s.seed, 2.3, 1.1));
    let clumpWarp = (clumpNoise - 0.5) * 0.055 * hNorm;
    let pShaggy = pRoot + bitan * clumpWarp + flow * (clumpWarp * 0.4);

    let uf = voronoi3Fast(pRoot * s.underFreq + vec3f(s.seed * 3.1), 0.85);
    let ufD = uf.f1;
    let ufRnd = uf.cellRnd;
    let ufMaxH = s.underFrac * (0.82 + 0.34 * ufRnd.x);
    let ufRad = mix(0.56, 0.14, clamp(hNorm / max(ufMaxH, 0.05), 0.0, 1.0));
    let underOcc = select(0.0, smoothstep(ufRad + 0.18, ufRad - 0.12, ufD), hNorm < ufMaxH);
    let underBase = smoothstep(s.underFrac * 0.92, 0.05, hNorm) * 0.92;
    let underDensity = max(underOcc * 0.88, underBase);

    let wavePhase = hNorm * 4.2 + clumpNoise * 6.283;
    let pGuard = pShaggy + bitan * (0.012 * sin(wavePhase) * hNorm);
    let g1 = voronoi3Fast(pGuard * s.guardFreq + vec3f(s.seed * 5.7, 1.3, 4.1), 0.88);
    let g2 = voronoi3Fast(pGuard * (s.guardFreq * 1.62) + vec3f(11.3, s.seed * 2.9, 6.7), 0.86);
    let gRnd1 = g1.cellRnd;
    let gRnd2 = g2.cellRnd;

    let tuftEnv = 0.72 + 0.32 * clumpNoise;
    let gLen1 = clamp((0.68 + 0.36 * gRnd1.x) * tuftEnv, 0.35, 1.05);
    let gLen2 = clamp((0.56 + 0.42 * gRnd2.x) * tuftEnv, 0.30, 1.00);

    let gT1 = clamp(hNorm / max(gLen1, 0.05), 0.0, 1.0);
    let gT2 = clamp(hNorm / max(gLen2, 0.05), 0.0, 1.0);
    let gRad1 = mix(0.46, 0.07, pow(gT1, 1.35));
    let gRad2 = mix(0.38, 0.05, pow(gT2, 1.25));

    let gOcc1 = select(0.0, smoothstep(gRad1 + 0.14, gRad1 - 0.10, g1.f1), hNorm < gLen1);
    let gOcc2 = select(0.0, smoothstep(gRad2 + 0.14, gRad2 - 0.10, g2.f1), hNorm < gLen2);
    let guardDensity = max(gOcc1, gOcc2 * 0.82);

    let isGuard = (guardDensity > underDensity * 0.65) || (hNorm > s.underFrac * 0.85);
    var totalDen = max(underDensity, guardDensity);
    totalDen *= smoothstep(1.06, 0.86, hNorm);
    totalDen *= clamp(s.density, 0.35, 2.0);

    let rPick = select(ufRnd, select(gRnd2, gRnd1, gOcc1 >= gOcc2), isGuard);
    let lift = select(mix(0.85, 0.55, hNorm), mix(0.62, 0.22, hNorm), isGuard);
    let curlD = bitan * (0.18 * cos(wavePhase) + (rPick.y - 0.5) * 0.28);
    let tangent = normalize(flow + n * lift + curlD);

    let cleanIvory = vec3f(0.86, 0.84, 0.79);
    let warmWeath = vec3f(0.85, 0.79, 0.66);
    let baseIvory = mix(cleanIvory, warmWeath, s.weather * 0.75 + 0.25 * clumpNoise);
    let underIvory = mix(vec3f(0.74, 0.71, 0.65), vec3f(0.76, 0.69, 0.56), s.weather);
    var hairCol = select(underIvory * mix(0.88, 1.00, rPick.z), baseIvory * mix(0.92, 1.03, rPick.z), isGuard);
    hairCol *= mix(0.68, 1.02, smoothstep(0.0, 0.55, hNorm));

    var out: Sample;
    out.albedo = hairCol;
    out.density = totalDen;
    out.tangent = tangent;
    out.rough = select(s.betaUnder, s.betaGuard, isGuard);
    out.compId = select(0, 1, isGuard);
    return out;
}

fn gaussLobe(x: f32, b: f32) -> f32 {
    return exp(-0.5 * x * x / (b * b)) / (b * 2.5066283);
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
    let tilt = 0.045;

    let rScale = select(0.14, 0.26, compId == 1);
    let R = vec3f(F * rScale * chalf * gaussLobe(th + 2.0 * tilt, rough)) * norm;

    let nlWrap = clamp((dot(N, L) + 0.42) / 1.42, 0.0, 1.0);
    let medPhase = 0.45 + 0.55 * cI;
    let medullaDiff = albedo * nlWrap * medPhase * 0.72;

    let nTT = exp(-5.5 * chalf * chalf) * 0.40 + pow(shalf, 10.0) * 0.55;
    let warmTint = albedo * vec3f(1.02, 0.98, 0.90);
    let TT = (1.0 - F) * warmTint * 0.28 * nTT * gaussLobe(th - tilt, rough * 0.85 + 0.08) * norm;

    let spec = clamp(R, vec3f(0.0), vec3f(1.1)) * 0.48;
    let trans = clamp(TT, vec3f(0.0), vec3f(0.65)) * scatter;

    return medullaDiff * shadow + spec * shadow + trans;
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
        l.C1 = vec3f(1.45);
        l.L2 = normalize(vec3f(-0.70, 0.35, -0.45));
        l.C2 = vec3f(0.52);
        l.amb = vec3f(0.22);
    } else if (mode == 2) {
        l.L1 = normalize(vec3f(0.92, 0.18, -0.32));
        l.C1 = vec3f(1.85, 1.78, 1.68);
        l.L2 = normalize(vec3f(-0.65, 0.45, 0.55));
        l.C2 = vec3f(0.24, 0.27, 0.32);
        l.amb = vec3f(0.11, 0.12, 0.14);
    } else if (mode == 3) {
        l.L1 = normalize(vec3f(-0.22, 0.45, -0.88));
        l.C1 = vec3f(1.95, 1.88, 1.76);
        l.L2 = normalize(vec3f(0.55, 0.38, 0.74));
        l.C2 = vec3f(0.32, 0.36, 0.42);
        l.amb = vec3f(0.12, 0.14, 0.17);
    } else {
        l.L1 = normalize(vec3f(0.60, 0.76, 0.56));
        l.C1 = vec3f(1.42, 1.38, 1.32);
        l.L2 = normalize(vec3f(-0.74, 0.40, -0.54));
        l.C2 = vec3f(0.48, 0.56, 0.68);
        l.amb = vec3f(0.19, 0.21, 0.24);
    }
    return l;
}

fn studioBackdrop(ro: vec3f, rd: vec3f, s: FurSpec) -> vec3f {
    let g = clamp(rd.y * 0.5 + 0.5, 0.0, 1.0);
    let sky = mix(vec3f(0.14, 0.16, 0.19), vec3f(0.24, 0.27, 0.31), smoothstep(0.2, 0.9, g));
    if (rd.y < -0.001) {
        let tf = (-0.78 - ro.y) / rd.y;
        if (tf > 0.0 && tf < 18.0) {
            let fp = ro + rd * tf;
            let r2 = dot(fp.xz, fp.xz);
            let sh = 1.0 - 0.52 * exp(-r2 * 1.05);
            let flr = vec3f(0.18, 0.19, 0.21) * sh;
            let fog = exp(-tf * 0.14);
            return mix(sky, flr, fog);
        }
    }
    return sky;
}

fn furRender(ro: vec3f, rd: vec3f, s: FurSpec, fc: vec2f) -> vec3f {
    let bg = studioBackdrop(ro, rd, s);

    let bRad = 1.15 + s.furHeight * 1.2;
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
        t += max(d * 0.85, 0.004);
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
    let stepBase = clamp(s.furHeight / 26.0, 0.0032, 0.0095);
    t += jitter * stepBase;

    var accum = vec3f(0.0);
    var trans = 1.0;
    var hitSkin = false;
    var skinPos = vec3f(0.0);

    for (var i: i32 = 0; i < 56; i = i + 1) {
        if (trans < 0.015 || t > tFar) { break; }
        let p = ro + rd * t;
        let dBase = furBaseSDF(p, s);

        if (dBase <= 0.0) {
            hitSkin = true;
            skinPos = p - rd * (dBase * 0.5);
            break;
        }
        if (dBase > s.furHeight * 1.18) {
            t += max((dBase - s.furHeight) * 0.75, stepBase * 1.5);
            continue;
        }

        let hNorm = clamp(dBase / max(s.furHeight, 1e-4), 0.0, 1.0);
        let n = baseNormal(p, s);
        let samp = furSample(p, n, dBase, hNorm, s);

        if (samp.density > 0.005) {
            let selfDepth = (1.0 - hNorm) * s.density;
            let nDotL1 = dot(n, L1);
            let nDotL2 = dot(n, L2);
            let bodyVis1 = smoothstep(-0.28, 0.25, nDotL1);
            let sh1 = exp(-1.35 * selfDepth / max(0.32, nDotL1 + 0.42)) * bodyVis1;
            let ms1 = 0.22 * exp(-0.55 * selfDepth) * smoothstep(-0.45, 0.35, nDotL1);
            let sh2 = exp(-1.15 * selfDepth) * smoothstep(-0.32, 0.35, nDotL2);

            let edgeGate = smoothstep(0.45, 0.96, hNorm) * (1.0 - 0.72 * selfDepth);
            let backGate1 = smoothstep(-0.15, 0.65, -dot(rd, L1));
            let rimScatter1 = edgeGate * (0.28 + 0.72 * backGate1);

            let lit = furShadeFibre(samp.tangent, n, L1, -rd, samp.albedo, samp.rough, sh1 + ms1, rimScatter1, samp.compId) * C1
                    + furShadeFibre(samp.tangent, n, L2, -rd, samp.albedo, samp.rough, sh2, edgeGate * 0.25, samp.compId) * C2
                    + samp.albedo * amb * mix(0.36, 0.95, hNorm);

            let litSafe = select(vec3f(0.0), lit, lit == lit);
            let sigmaT = samp.density * 24.0 * (0.135 / max(s.furHeight, 0.04));
            let alpha = 1.0 - exp(-sigmaT * stepBase);
            let alphaSafe = select(0.0, alpha, alpha == alpha);
            accum += trans * alphaSafe * litSafe;
            trans *= (1.0 - alphaSafe);
        }

        t += stepBase;
    }

    if (hitSkin && trans > 0.01) {
        let n = baseNormal(skinPos, s);
        let skinCol = vec3f(0.032, 0.030, 0.034);
        let nl1 = max(dot(n, L1), 0.0);
        let nl2 = max(dot(n, L2), 0.0);
        let skinLit = skinCol * (C1 * nl1 * 0.30 + C2 * nl2 * 0.25 + amb * 0.35);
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
    let res = max(u.res, vec2f(1.0));
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    var uv = (fc - 0.5 * res) / res.y;
    if (u.cam_mode == 1) { uv = uv * 0.4; }

    let ro = vec3f(0.38, 0.36, 2.30);
    let ta = vec3f(0.0);
    let fov = 34.0;

    let fw = normalize(ta - ro);
    let rt = normalize(cross(fw, vec3f(0.0, 1.0, 0.0)));
    let up = cross(rt, fw);
    let fl = 0.5 / tan(radians(fov) * 0.5);
    let rd = normalize(rt * uv.x + up * uv.y + fw * fl);

    var col = furRender(ro, rd, s, fc);
    col = select(vec3f(0.0), col, col == col);
    col = acesToneMap(col);
    col = pow(col, vec3f(1.0 / 2.2));

    return finish(col);
}
