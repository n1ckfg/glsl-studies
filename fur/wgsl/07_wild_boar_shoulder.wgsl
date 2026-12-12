// Wild boar shoulder
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-fur-lib-07-wild-boar-shoulder
// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Ported from fur/lib/07_wild_boar_shoulder.glsl. Optional camera/coat uniforms
// are left at their on-page defaults; the standard Uniforms block supplies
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
    bristleLen: f32,
    bristleRad: f32,
    triadFreq: f32,
    density: f32,
    beta: f32,
    seed: f32,
    colorMode: i32,
    lightMode: i32,
    modeParam: f32,
};

fn furSpecDefault() -> FurSpec {
    var s: FurSpec;
    s.bristleLen = 0.20;
    s.bristleRad = 0.0085;
    s.triadFreq = 11.5;
    s.density = 1.0;
    s.beta = 0.16;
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
fn hash32(p: vec2f) -> vec3f {
    var q = fract(vec3f(p.xyx) * vec3f(0.1031, 0.1030, 0.0973));
    q = q + vec3f(dot(q, q.yxz + 33.33));
    return fract((q.xxy + q.yzz) * q.zyx);
}
fn vnoise2(p: vec2f) -> f32 {
    let i = floor(p);
    var f = p - i;
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash12(i), hash12(i + vec2f(1.0, 0.0)), f.x),
               mix(hash12(i + vec2f(0.0, 1.0)), hash12(i + vec2f(1.0, 1.0)), f.x), f.y);
}
fn vnoise3(p: vec3f) -> f32 {
    let i = floor(p);
    var f = p - i;
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(mix(hash12(i.xy + i.z * 17.3), hash12(i.xy + vec2f(1.0, 0.0) + i.z * 17.3), f.x),
                   mix(hash12(i.xy + vec2f(0.0, 1.0) + i.z * 17.3), hash12(i.xy + vec2f(1.0, 1.0) + i.z * 17.3), f.x), f.y),
               mix(mix(hash12(i.xy + (i.z + 1.0) * 17.3), hash12(i.xy + vec2f(1.0, 0.0) + (i.z + 1.0) * 17.3), f.x),
                   mix(hash12(i.xy + vec2f(0.0, 1.0) + (i.z + 1.0) * 17.3), hash12(i.xy + vec2f(1.0, 1.0) + (i.z + 1.0) * 17.3), f.x), f.y), f.z);
}
fn fbm3(p_in: vec3f) -> f32 {
    var a = 0.5;
    var s = 0.0;
    var p = p_in;
    for (var i: i32 = 0; i < 4; i = i + 1) {
        s += a * vnoise3(p);
        p = p * 2.03 + vec3f(4.1, 2.7, 6.3);
        a *= 0.5;
    }
    return s;
}

fn furBaseSDF(p: vec3f, s: FurSpec) -> f32 {
    var q = p;
    let r = vec3f(0.84, 0.62, 0.58);
    q = vec3f(q.x, q.y - 0.05 * exp(-q.x * q.x * 2.2) * smoothstep(-0.2, 0.5, q.y), q.z);
    let qn = q / r;
    let k0 = length(qn);
    let k1 = length(qn / r);
    let dEll = k0 * (k0 - 1.0) / max(k1, 1e-4);
    let fold = 0.008 * sin(p.x * 8.5 + fbm3(p * 3.5 + s.seed) * 4.5) * exp(-p.y * p.y * 1.8);
    let pebble = 0.0035 * (fbm3(p * 18.0 + s.seed * 2.1) - 0.5);
    return dEll + fold + pebble;
}

fn smoothBaseSDF(p: vec3f, s: FurSpec) -> f32 {
    var q = p;
    let r = vec3f(0.84, 0.62, 0.58);
    q = vec3f(q.x, q.y - 0.05 * exp(-q.x * q.x * 2.2) * smoothstep(-0.2, 0.5, q.y), q.z);
    let qn = q / r;
    let k0 = length(qn);
    let k1 = length(qn / r);
    return k0 * (k0 - 1.0) / max(k1, 1e-4);
}

fn furOuterBound(p: vec3f, s: FurSpec) -> f32 {
    return smoothBaseSDF(p, s) - (s.bristleLen * 1.15 + 0.02);
}

fn smoothNormal(p: vec3f, s: FurSpec) -> vec3f {
    let e = vec2f(2.0e-3, -2.0e-3);
    return normalize(
        e.xyy * smoothBaseSDF(p + e.xyy, s) +
        e.yyx * smoothBaseSDF(p + e.yyx, s) +
        e.yxy * smoothBaseSDF(p + e.yxy, s) +
        e.xxx * smoothBaseSDF(p + e.xxx, s));
}

fn skinNormal(p: vec3f, s: FurSpec) -> vec3f {
    let e = vec2f(1.5e-3, -1.5e-3);
    return normalize(
        e.xyy * furBaseSDF(p + e.xyy, s) +
        e.yyx * furBaseSDF(p + e.yyx, s) +
        e.yxy * furBaseSDF(p + e.yxy, s) +
        e.xxx * furBaseSDF(p + e.xxx, s));
}

fn furFlowDir(p: vec3f, n: vec3f, s: FurSpec) -> vec3f {
    let crest = smoothstep(0.25, 0.62, p.y);
    let desired = normalize(vec3f(0.88, -0.36 * (1.0 - 0.55 * crest), -0.14 * p.x));
    var t = desired - n * dot(desired, n);
    let tl = length(t);
    if (tl < 1e-4) {
        t = normalize(cross(n, vec3f(0.0, 0.0, 1.0)));
    } else {
        t /= tl;
    }
    return t;
}

fn projectToSkin(p_in: vec3f, s: FurSpec) -> vec3f {
    var p = p_in;
    for (var i: i32 = 0; i < 2; i = i + 1) {
        let d = smoothBaseSDF(p, s);
        let n = smoothNormal(p, s);
        p -= n * d;
    }
    return p;
}

struct SkinCell { uv: vec2f, Nphi: f32 };

fn skinCellCoords(pSurf: vec3f, freq: f32) -> SkinCell {
    let dir = normalize(pSurf / vec3f(0.84, 0.62, 0.58));
    let theta = atan2(dir.x, dir.z);
    let phi = asin(clamp(dir.y, -0.999, 0.999));
    let Nphi = max(floor(freq * 2.4 + 0.5), 8.0);
    let uu = (theta / TAU + 0.5) * Nphi;
    let vv = (phi / PI + 0.5) * (Nphi * 0.52);
    var out: SkinCell;
    out.uv = vec2f(uu, vv);
    out.Nphi = Nphi;
    return out;
}

fn uvToSkinPos(uv: vec2f, Nphi: f32, s: FurSpec) -> vec3f {
    let theta = (uv.x / Nphi - 0.5) * TAU;
    let phi = clamp((uv.y / (Nphi * 0.52) - 0.5) * PI, -1.48, 1.48);
    let cp = cos(phi);
    let dir = vec3f(sin(theta) * cp, sin(phi), cos(theta) * cp);
    let pApprox = dir * vec3f(0.84, 0.62, 0.58);
    return projectToSkin(pApprox, s);
}

struct BristleDist { d: f32, tAlong: f32, tanOut: vec3f };

fn sdStiffBristle(p: vec3f, p0: vec3f, dir0: vec3f, bendDir: vec3f, L: f32, r0: f32, r1: f32) -> BristleDist {
    let q = p - p0;
    let proj = clamp(dot(q, dir0), -0.015, L);
    let uu = clamp(proj / max(L, 1e-4), 0.0, 1.0);
    let bow = 0.09 * L * uu * uu;
    let axisPt = p0 + dir0 * proj + bendDir * bow;
    let tanOut = normalize(dir0 + bendDir * (0.18 * uu));
    let rad = mix(r0, r1, pow(uu, 0.85));
    var out: BristleDist;
    out.d = length(p - axisPt) - rad;
    out.tAlong = uu;
    out.tanOut = tanOut;
    return out;
}

struct BristleHit {
    d: f32,
    tAlong: f32,
    tangent: vec3f,
    tone: f32,
    id: f32,
    compId: i32,
};

fn evalBristles(p: vec3f, s: FurSpec) -> BristleHit {
    var res: BristleHit;
    res.d = 1e4;
    res.tAlong = 0.0;
    res.tangent = vec3f(1.0, 0.0, 0.0);
    res.tone = 0.5;
    res.id = 0.0;
    res.compId = 0;

    let dSmooth = smoothBaseSDF(p, s);
    if (dSmooth > s.bristleLen * 1.12 || dSmooth < -0.03) { return res; }

    let nRough = smoothNormal(p, s);
    let fRough = furFlowDir(p, nRough, s);
    let pBack = p - fRough * max(dSmooth, 0.0) * 0.92;
    let pSurf = projectToSkin(pBack, s);

    let sc = skinCellCoords(pSurf, s.triadFreq);
    let uv = sc.uv;
    let Nphi = sc.Nphi;
    let baseCell = floor(uv);

    for (var iy: i32 = -1; iy <= 1; iy = iy + 1) {
        for (var ix: i32 = -1; ix <= 1; ix = ix + 1) {
            let cell = baseCell + vec2f(f32(ix), f32(iy));
            let wrapX = (cell.x + Nphi * 4.0) - Nphi * floor((cell.x + Nphi * 4.0) / Nphi);
            let cellKey = vec2f(wrapX, cell.y);

            let rnd = hash32(cellKey + vec2f(s.seed * 11.3, s.seed * 7.1));

            let patchNoise = vnoise2(cellKey * 0.35 + s.seed * 2.9);
            let keepProb = clamp(0.68 + 0.14 * (s.density - 1.0) + 0.16 * (patchNoise - 0.5), 0.30, 0.92);
            if (rnd.z > keepProb) { continue; }

            let triadUV = cell + 0.14 + 0.72 * rnd.xy;
            if (triadUV.y < 1.2 || triadUV.y > Nphi * 0.52 - 1.2) { continue; }

            let pTriad = uvToSkinPos(triadUV, Nphi, s);
            let dp = p - pTriad;
            let maxReach = s.bristleLen * 1.25 + 0.03;
            if (dot(dp, dp) > maxReach * maxReach) { continue; }

            let nT = smoothNormal(pTriad, s);
            let fT = furFlowDir(pTriad, nT, s);
            let bT = normalize(cross(nT, fT));

            let crest = smoothstep(0.18, 0.60, pTriad.y);
            let localLenScale = mix(0.66, 1.22, crest);

            let triadCount = select(2, 3, rnd.x > 0.35);
            for (var k: i32 = 0; k < 3; k = k + 1) {
                if (k >= triadCount) { break; }
                let hr = hash32(cellKey * 3.1 + vec2f(f32(k) * 19.7, s.seed * 5.3));

                let kAng = f32(k) * 2.15 + rnd.y * TAU;
                let kOff = select(0.011 + 0.008 * hr.x, 0.0, k == 0);
                var pRoot = pTriad + (bT * cos(kAng) + fT * sin(kAng)) * kOff;
                pRoot -= nT * 0.012;

                let erect = mix(0.42, 0.78, crest) + 0.14 * (hr.y - 0.5);
                let dir0 = normalize(fT * (1.0 - 0.25 * crest) + nT * erect + bT * (0.24 * (hr.z - 0.5)));
                let bendDir = normalize(-nT * 0.55 + vec3f(0.0, -0.45, 0.0) + fT * 0.35);

                let L = s.bristleLen * localLenScale * select(mix(0.58, 0.90, hr.x), mix(0.84, 1.16, hr.x), k == 0);
                let r0 = s.bristleRad * select(mix(0.65, 0.88, hr.y), mix(0.92, 1.24, hr.y), k == 0);
                let r1 = r0 * 0.16;

                let bd = sdStiffBristle(p, pRoot, dir0, bendDir, L, r0, r1);
                if (bd.d < res.d) {
                    res.d = bd.d;
                    res.tAlong = bd.tAlong;
                    res.tangent = bd.tanOut;
                    res.tone = hr.z;
                    res.id = hash12(cellKey + f32(k) * 13.7);
                    res.compId = select(2, 1, k == 0);
                }
            }
        }
    }
    return res;
}

struct SceneHit { d: f32, bHit: BristleHit };

fn sceneSDF(p: vec3f, s: FurSpec) -> SceneHit {
    let dSkin = furBaseSDF(p, s);
    var bHit = evalBristles(p, s);
    var out: SceneHit;
    if (dSkin <= bHit.d) {
        bHit.compId = 0;
        out.d = dSkin;
    } else {
        out.d = bHit.d;
    }
    out.bHit = bHit;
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
    let bh = evalBristles(p, s);
    let dSkin = furBaseSDF(p, s);
    var out: Sample;
    if (bh.d < dSkin) {
        out.compId = bh.compId;
        out.tangent = bh.tangent;
        out.rough = s.beta;
        let shaft = mix(vec3f(0.025, 0.021, 0.018), vec3f(0.068, 0.052, 0.040), bh.tone);
        let tipCol = mix(vec3f(0.24, 0.19, 0.14), vec3f(0.42, 0.35, 0.26), bh.tone);
        let tipBand = smoothstep(0.76, 0.96, bh.tAlong) * mix(0.35, 0.85, hash12(vec2f(bh.id * 91.0, 3.7)));
        out.albedo = mix(shaft, tipCol, tipBand);
        out.density = 1.0;
    } else {
        out.compId = 0;
        out.tangent = furFlowDir(p, n, s);
        out.rough = 0.62;
        let tex = fbm3(p * 14.0 + s.seed);
        var hide = mix(vec3f(0.11, 0.095, 0.088), vec3f(0.21, 0.175, 0.15), tex);
        hide = mix(hide, vec3f(0.18, 0.145, 0.115), s.modeParam * 0.55);
        out.albedo = hide;
        out.density = 1.0;
    }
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
    if (compId == 0) {
        let nl = max(dot(N, L), 0.0);
        let H = normalize(L + V);
        let nh = max(dot(N, H), 0.0);
        let F = 0.04 + 0.96 * pow(1.0 - max(dot(H, V), 0.0), 5.0);
        let spec = F * pow(nh, 22.0) * 0.22 * nl;
        let wrap = clamp((dot(N, L) + 0.18) / 1.18, 0.0, 1.0);
        return (albedo * (0.72 * nl + 0.28 * wrap) * 0.85 + vec3f(spec)) * shadow;
    }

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
    let cd = max(cos(td), 0.26);
    let cI = sqrt(max(1.0 - sI * sI, 0.0));
    let norm = cI / (cd * cd);

    let F = 0.052 + 0.948 * pow(clamp(1.0 - cd * chalf, 0.0, 1.0), 5.0);
    let sigma = fibrePigment(albedo, rough);
    let ct = sqrt(max(1.0 - (1.0 - cd * cd) / 2.4, 0.22));
    let A1 = exp(-sigma * (0.9 + 0.35 * chalf * chalf) / ct);

    let tilt = 0.042;
    let R = vec3f(F * 0.32 * chalf * gaussLobe(th + 2.0 * tilt, rough)) * norm;
    let nTT = exp(-8.5 * chalf * chalf) * 0.4 + pow(shalf, 18.0) * 0.65;
    let TT = (1.0 - F) * (1.0 - F) * A1 * sqrt(A1) * 0.25 * nTT * gaussLobe(th - tilt, 0.55 * rough + 0.04) * norm;
    let TRT = (1.0 - F) * (1.0 - F) * 0.11 * A1 * A1 * (0.4 + 0.6 * chalf) * gaussLobe(th - 3.0 * tilt, 2.0 * rough) * norm;

    let nl = clamp((dot(N, L) + 0.28) / 1.28, 0.0, 1.0);
    let diff = albedo * (0.55 * nl + 0.45 * cI * nl) * 0.85;
    let spec = clamp(R + TRT, vec3f(0.0), vec3f(1.55)) * 0.48;
    let trans = clamp(TT, vec3f(0.0), vec3f(0.9)) * scatter;

    return (diff + spec) * shadow + trans;
}

fn bristleShadow(ro: vec3f, rd: vec3f, s: FurSpec) -> f32 {
    var res = 1.0;
    var t = 0.012;
    for (var i: i32 = 0; i < 28; i = i + 1) {
        let p = ro + rd * t;
        if (furOuterBound(p, s) > 0.08 && t > 0.08) { break; }
        let d = sceneSDF(p, s).d;
        if (d < 0.0012) { return 0.14; }
        res = min(res, clamp(10.0 * d / t, 0.14, 1.0));
        t += clamp(d * 0.72, 0.004, 0.028);
        if (t > 0.65) { break; }
    }
    return res;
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
        l.C1 = vec3f(2.15, 2.05, 1.92);
        l.L2 = normalize(vec3f(-0.65, 0.45, 0.55));
        l.C2 = vec3f(0.24, 0.26, 0.30);
        l.amb = vec3f(0.11);
    } else if (mode == 3) {
        l.L1 = normalize(vec3f(-0.22, 0.48, -0.88));
        l.C1 = vec3f(2.40, 2.30, 2.15);
        l.L2 = normalize(vec3f(0.55, 0.35, 0.75));
        l.C2 = vec3f(0.32, 0.34, 0.38);
        l.amb = vec3f(0.12);
    } else {
        l.L1 = normalize(vec3f(0.62, 0.74, 0.58));
        l.C1 = vec3f(1.68, 1.60, 1.48);
        l.L2 = normalize(vec3f(-0.72, 0.38, -0.58));
        l.C2 = vec3f(0.58, 0.64, 0.74);
        l.amb = vec3f(0.21, 0.22, 0.24);
    }
    return l;
}

fn studioBackdrop(ro: vec3f, rd: vec3f, s: FurSpec) -> vec3f {
    let g = clamp(rd.y * 0.5 + 0.5, 0.0, 1.0);
    let sky = mix(vec3f(0.21, 0.21, 0.22), vec3f(0.33, 0.34, 0.36), smoothstep(0.25, 0.9, g));
    if (rd.y < -0.001) {
        let tf = (-0.70 - ro.y) / rd.y;
        if (tf > 0.0 && tf < 18.0) {
            let fp = ro + rd * tf;
            let r2 = dot(fp.xz, fp.xz);
            let sh = 1.0 - 0.46 * exp(-r2 * 1.15);
            let flr = vec3f(0.245, 0.24, 0.23) * sh;
            return mix(sky, flr, exp(-tf * 0.14));
        }
    }
    return sky;
}

fn furRender(ro: vec3f, rd: vec3f, s: FurSpec) -> vec3f {
    let bg = studioBackdrop(ro, rd, s);

    let bRad = 1.02 + s.bristleLen * 1.2;
    let b = dot(ro, rd);
    let c = dot(ro, ro) - bRad * bRad;
    let disc = b * b - c;
    if (disc < 0.0) { return bg; }
    let tNear = max(0.0, -b - sqrt(disc));
    let tFar = -b + sqrt(disc);
    if (tFar <= 0.0) { return bg; }

    var t = tNear;
    var hitEnv = false;
    for (var i: i32 = 0; i < 40; i = i + 1) {
        let dEnv = furOuterBound(ro + rd * t, s);
        if (dEnv < 0.002) { hitEnv = true; break; }
        t += max(dEnv * 0.85, 0.005);
        if (t > tFar) { break; }
    }
    if (!hitEnv) { return bg; }

    var hit = false;
    var hitInfo: BristleHit;
    for (var i: i32 = 0; i < 110; i = i + 1) {
        let p = ro + rd * t;
        let sh = sceneSDF(p, s);
        hitInfo = sh.bHit;
        if (sh.d < 0.0012) {
            hit = true;
            break;
        }
        let dEnv = furOuterBound(p, s);
        let maxStep = select(max(dEnv * 0.8, 0.02), 0.013, dEnv < 0.02);
        t += min(max(sh.d * 0.68, 0.0018), maxStep);
        if (t > tFar) { break; }
    }

    if (!hit) { return bg; }

    let p = ro + rd * t;
    var n: vec3f;
    if (hitInfo.compId == 0) {
        n = skinNormal(p, s);
    } else {
        let e = vec2f(1.2e-3, -1.2e-3);
        n = normalize(
            e.xyy * evalBristles(p + e.xyy, s).d +
            e.yyx * evalBristles(p + e.yyx, s).d +
            e.yxy * evalBristles(p + e.yxy, s).d +
            e.xxx * evalBristles(p + e.xxx, s).d);
    }

    let samp = furSample(p, n, max(smoothBaseSDF(p, s), 0.0), hitInfo.tAlong, s);

    let rig = getLights(s.lightMode);
    let L1 = rig.L1;
    let C1 = rig.C1;
    let L2 = rig.L2;
    let C2 = rig.C2;
    let amb = rig.amb;

    let sh1 = bristleShadow(p + n * 0.004, L1, s);
    let sh2 = 0.45 + 0.55 * smoothstep(-0.2, 0.4, dot(n, L2));

    let ao = select(mix(0.62, 1.0, smoothstep(0.0, 0.22, hitInfo.tAlong)),
                    (0.72 + 0.28 * smoothstep(0.0, 0.025, hitInfo.d)),
                    samp.compId == 0);
    let scatter = select(0.0, smoothstep(0.45, 1.0, hitInfo.tAlong) * 0.55, samp.compId > 0);

    var col = furShadeFibre(samp.tangent, n, L1, -rd, samp.albedo, samp.rough, sh1, scatter, samp.compId) * C1
            + furShadeFibre(samp.tangent, n, L2, -rd, samp.albedo, samp.rough, sh2, scatter * 0.4, samp.compId) * C2
            + samp.albedo * amb * ao;

    if (samp.compId == 0 && s.modeParam > 0.01) {
        let fuzz = vnoise3(p * 55.0 + s.seed);
        col += vec3f(0.06, 0.05, 0.04) * s.modeParam * fuzz * sh1;
    }

    return col;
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

    let ro = vec3f(0.42, 0.42, 2.25);
    let ta = vec3f(0.0);
    let fov = 34.0;

    let ww = normalize(ta - ro);
    let uu = normalize(cross(ww, vec3f(0.0, 1.0, 0.0)));
    let vv = cross(uu, ww);
    let fl = 0.5 / tan(radians(fov) * 0.5);
    let rd = normalize(uv.x * uu + uv.y * vv + fl * ww);

    var col = furRender(ro, rd, s);
    col = acesToneMap(col);
    col = pow(col, vec3f(1.0 / 2.2));

    return finish(col);
}
