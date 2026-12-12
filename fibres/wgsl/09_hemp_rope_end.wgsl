// Hemp rope end
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-fibres-lib-09-hemp-rope-end
// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Ported from fibres/lib/09_hemp_rope_end.glsl. The optional wind rig is left
// at its still default. Reference camera and hero light values come from
// fibres/README.md.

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
const X_MIN: f32 = -1.18;
const X_UNRAVEL: f32 = -0.02;
const NUM_WHISKERS: i32 = 48;

fn hash11(p0: f32) -> f32 {
    var p = fract(p0 * 0.1031);
    p = p * (p + 33.33);
    p = p * (p + p);
    return fract(p);
}

fn hash31(p0: f32) -> vec3f {
    var p3 = fract(vec3f(p0) * vec3f(0.1031, 0.1030, 0.0973));
    p3 = p3 + vec3f(dot(p3, p3.yzx + 33.33));
    return fract((p3.xxy + p3.yzz) * p3.zyx);
}

fn vnoise3(p: vec3f) -> f32 {
    let i = floor(p);
    var f = p - i;
    f = f * f * (3.0 - 2.0 * f);
    let n = i.x + i.y * 57.0 + i.z * 113.0;
    return mix(
        mix(mix(hash11(n + 0.0), hash11(n + 1.0), f.x),
            mix(hash11(n + 57.0), hash11(n + 58.0), f.x), f.y),
        mix(mix(hash11(n + 113.0), hash11(n + 114.0), f.x),
            mix(hash11(n + 170.0), hash11(n + 171.0), f.x), f.y), f.z);
}

fn ropeAxisYZ(x: f32) -> vec2f {
    let uu = clamp((x - X_MIN) / 2.2, 0.0, 1.0);
    return vec2f(-0.045 * uu * uu + 0.02 * sin(x * 1.4), 0.025 * sin(x * 1.2 + 0.4));
}

fn yarnEndX(sIdx: i32, yIdx: i32, seed: f32) -> f32 {
    let id = f32(sIdx * 3 + yIdx);
    let r = hash11(id * 5.37 + seed * 11.7 + 2.1);
    return 0.62 + 0.34 * r;
}

fn unlayIntegral(x: f32, a: f32, w: f32) -> f32 {
    let t = (x - a) / w;
    if (t <= 0.0) { return 0.0; }
    if (t >= 1.0) { return w * (0.5 + (t - 1.0)); }
    return w * (t * t * t - 0.5 * t * t * t * t);
}

fn yarnCenterRaw(sIdx: i32, yIdx: i32, x: f32, seed: f32, rad: ptr<function, f32>) -> vec3f {
    let id = f32(sIdx * 3 + yIdx);
    let rndS = hash31(f32(sIdx) * 3.71 + seed * 7.3 + 1.1);
    let rndY = hash31(id * 6.13 + seed * 13.1 + 4.7);

    let baseYZ = ropeAxisYZ(x);

    let uFray = clamp((x - X_UNRAVEL) / 0.85, 0.0, 1.0);
    let uStrand = uFray * uFray;
    let uYarnStart = clamp((x - (X_UNRAVEL + 0.14 + 0.10 * rndY.x)) / 0.72, 0.0, 1.0);
    let uYarn = uYarnStart * uYarnStart;

    let layRate = 4.65;
    let xEffLay = x - 0.85 * unlayIntegral(x, X_UNRAVEL, 0.55);
    let phiS = f32(sIdx) * (TAU / 3.0) + xEffLay * layRate + 0.35;
    let rLay = 0.094 + 0.24 * uStrand * (0.85 + 0.30 * rndS.x);
    var strandOff = vec2f(cos(phiS), sin(phiS)) * rLay;
    strandOff = vec2f(strandOff.x, strandOff.y - 0.075 * uStrand * (0.7 + 0.6 * rndS.y));

    let yarnRate = -9.2;
    let xEffYarn = x - 0.95 * unlayIntegral(x, X_UNRAVEL + 0.14, 0.45);
    let phiY = f32(yIdx) * (TAU / 3.0) + xEffYarn * yarnRate + f32(sIdx) * 0.9;
    let rYarnOrbit = 0.042 + 0.135 * uYarn * (0.78 + 0.44 * rndY.y);
    var yarnOff = vec2f(cos(phiY), sin(phiY)) * rYarnOrbit;

    let kink = sin(x * 7.0 + id * 2.3) * 0.010 * uYarn;
    yarnOff = yarnOff + vec2f(-sin(phiY), cos(phiY)) * kink;
    yarnOff = vec2f(yarnOff.x, yarnOff.y - 0.055 * uYarn * rndY.z);

    let xEnd = yarnEndX(sIdx, yIdx, seed);
    let tipFade = 1.0 - smoothstep(xEnd - 0.24, xEnd, x);
    *rad = 0.035 * mix(0.28, 1.0, tipFade) * (0.94 + 0.12 * rndY.x);

    return vec3f(x, baseYZ.x + strandOff.y + yarnOff.y, baseYZ.y + strandOff.x + yarnOff.x);
}

fn yarnPos(
    sIdx: i32,
    yIdx: i32,
    x: f32,
    seed: f32,
    tanDir: ptr<function, vec3f>,
    rad: ptr<function, f32>,
) -> vec3f {
    var r0 = 0.0;
    var r1 = 0.0;
    let p0 = yarnCenterRaw(sIdx, yIdx, x, seed, &r0);
    let p1 = yarnCenterRaw(sIdx, yIdx, x + 0.008, seed, &r1);
    *tanDir = normalize(p1 - p0 + vec3f(1e-6));
    *rad = r0;
    return p0;
}

fn ropeSDF(
    p: vec3f,
    matId: ptr<function, i32>,
    fibreTan: ptr<function, vec3f>,
    alongYarn: ptr<function, f32>,
) -> f32 {
    *matId = 0;
    *fibreTan = vec3f(1.0, 0.0, 0.0);
    *alongYarn = 0.0;

    if (p.x < X_MIN - 0.12 || p.x > 1.15) {
        let q = max(abs(p - vec3f(-0.02, -0.02, 0.0)) - vec3f(1.18, 0.56, 0.56), vec3f(0.0));
        return length(q) + 0.05;
    }

    var dBest = 1e5;

    for (var s: i32 = 0; s < 3; s = s + 1) {
        for (var y: i32 = 0; y < 3; y = y + 1) {
            let xEnd = yarnEndX(s, y, u.seed);
            var xQ = clamp(p.x, X_MIN, xEnd);
            var tanD = vec3f(0.0);
            var rY = 0.0;
            var c = yarnPos(s, y, xQ, u.seed, &tanD, &rY);
            let axial0 = dot(p - c, tanD);
            let xR = clamp(xQ + axial0 * tanD.x, X_MIN, xEnd);
            c = yarnPos(s, y, xR, u.seed, &tanD, &rY);
            xQ = xR;

            let dp = p - c;
            let perp = dp - tanD * dot(dp, tanD);
            let dTube = length(dp) - rY;
            var dY = max(dTube, X_MIN - p.x);

            if (dY < 0.028) {
                let uB = normalize(select(cross(tanD, vec3f(0.0, 0.0, 1.0)), cross(tanD, vec3f(0.0, 1.0, 0.0)), abs(tanD.y) < 0.9));
                let vB = cross(tanD, uB);
                let ang = atan2(dot(perp, vB), dot(perp, uB));
                let microTwist = ang * 7.0 + xQ * 38.0 + f32(s * 3 + y) * 1.7;
                let fibril = sin(microTwist) * 0.0024 + sin(microTwist * 2.0 + 1.1) * 0.0009;
                let frayBoost = mix(1.0, 1.35, smoothstep(X_UNRAVEL, 0.65, xQ));
                dY = dY + fibril * frayBoost;
            }

            if (dY < dBest) {
                dBest = dY;
                *matId = 1 + s * 3 + y;
                *fibreTan = tanD;
                *alongYarn = clamp((xQ - X_MIN) / max(xEnd - X_MIN, 0.1), 0.0, 1.0);
            }
        }
    }

    let xWrap = p.x + 0.88;
    if (abs(xWrap) < 0.12) {
        let cYZ = ropeAxisYZ(-0.88);
        let rCyl = length(p.yz - cYZ);
        let turnRib = sin(xWrap * 220.0) * 0.0022;
        let dWrap = max(abs(xWrap) - 0.055, rCyl - (0.178 + turnRib));
        if (dWrap < dBest) {
            dBest = dWrap;
            *matId = 10;
            let radial = normalize(p.yz - cYZ + vec2f(1e-5));
            *fibreTan = normalize(vec3f(0.08, -radial.y, radial.x));
            *alongYarn = 0.0;
        }
    }

    return dBest;
}

fn ropeSDFOnly(p: vec3f) -> f32 {
    var mid = 0;
    var t = vec3f(0.0);
    var uu = 0.0;
    return ropeSDF(p, &mid, &t, &uu);
}

fn ropeNormal(p: vec3f) -> vec3f {
    let e = vec2f(0.0014, -0.0014);
    return normalize(
        e.xyy * ropeSDFOnly(p + e.xyy) +
        e.yyx * ropeSDFOnly(p + e.yyx) +
        e.yxy * ropeSDFOnly(p + e.yxy) +
        e.xxx * ropeSDFOnly(p + e.xxx)
    );
}

fn evalWhisker(
    id: i32,
    seed: f32,
    p0: ptr<function, vec3f>,
    p1: ptr<function, vec3f>,
    p2: ptr<function, vec3f>,
    rRoot: ptr<function, f32>,
) {
    let fid = f32(id);
    let rA = hash31(fid * 2.17 + seed * 17.3 + 0.9);
    let rB = hash31(fid * 4.91 + seed * 9.1 + 5.3);

    let sIdx = id % 3;
    let yIdx = (id / 3) % 3;
    let xEnd = yarnEndX(sIdx, yIdx, seed);

    let isFrayTip = id < 34;
    let xRoot = select(mix(-0.76, X_UNRAVEL + 0.14, rA.x), mix(X_UNRAVEL + 0.16, xEnd - 0.03, pow(rA.x, 0.72)), isFrayTip);

    var yTan = vec3f(0.0);
    var yRad = 0.0;
    let yCen = yarnPos(sIdx, yIdx, xRoot, seed, &yTan, &yRad);

    let uB = normalize(select(cross(yTan, vec3f(0.0, 0.0, 1.0)), cross(yTan, vec3f(0.0, 1.0, 0.0)), abs(yTan.y) < 0.9));
    let vB = cross(yTan, uB);
    let theta = rA.y * TAU;
    let outDir = normalize(cos(theta) * uB + sin(theta) * vB);

    *p0 = yCen + outDir * (yRad * 0.88);
    let len = select(mix(0.045, 0.11, rA.z), mix(0.14, 0.34, rA.z), isFrayTip);
    let launch = normalize(yTan * select(0.45, 0.82, isFrayTip) + outDir * select(0.90, 0.58, isFrayTip));

    var p1v = *p0 + launch * (len * 0.52) + vec3f(0.0, (rB.x - 0.5) * 0.05, (rB.y - 0.5) * 0.05);
    var p2v = *p0 + launch * len + vec3f(0.02, -0.05 * len + (rB.z - 0.5) * 0.09, (rB.x - 0.5) * 0.10);
    *p1 = p1v;
    *p2 = p2v;
    *rRoot = select(mix(0.0014, 0.0024, rB.y), mix(0.0022, 0.0042, rB.y), isFrayTip);
}

fn raySegClosest(ro: vec3f, rd: vec3f, a: vec3f, b: vec3f) -> vec3f {
    let ab = b - a;
    let ao = ro - a;
    let ab2 = dot(ab, ab);
    let rdab = dot(rd, ab);
    let rdao = dot(rd, ao);
    let abao = dot(ab, ao);
    let denom = max(ab2 - rdab * rdab, 1e-8);
    var uu = clamp((abao - rdab * rdao) / denom, 0.0, 1.0);
    let t = max(uu * rdab - rdao, 0.0);
    uu = clamp((abao + t * rdab) / max(ab2, 1e-8), 0.0, 1.0);
    let diff = (ro + rd * t) - (a + ab * uu);
    return vec3f(length(diff), t, uu);
}

fn fibreCoverage(dist: f32, rad: f32, pxWorld: f32) -> f32 {
    let halfW = max(rad, 0.55 * pxWorld);
    let edge = 1.0 - smoothstep(halfW - 0.65 * pxWorld, halfW + 0.65 * pxWorld, dist);
    let thin = clamp((2.0 * rad) / max(pxWorld, 1e-5), 0.0, 1.0);
    return edge * pow(thin, 0.78);
}

struct LightRig {
    keyDir: vec3f,
    keyCol: vec3f,
    fillDir: vec3f,
    fillCol: vec3f,
    rimDir: vec3f,
    rimCol: vec3f,
};

fn getLightRig() -> LightRig {
    var rig: LightRig;
    let mKey = select(0.0, 1.0, (u.light_mask & 1) != 0);
    let mFill = select(0.0, 1.0, (u.light_mask & 2) != 0);
    let mRim = select(0.0, 1.0, (u.light_mask & 4) != 0);
    let rimBoost = clamp(u.internal_light, 0.0, 2.0);

    var preset = u.light_preset;
    if (preset == 0 && u.light_mode == 2) { preset = 2; }
    if (preset == 0 && u.light_mode == 3) { preset = 3; }

    if (preset == 1) {
        rig.keyDir = normalize(vec3f(0.38, 0.58, 0.72));
        rig.keyCol = vec3f(1.00, 0.96, 0.90) * 3.1 * mKey;
        rig.fillDir = normalize(vec3f(-0.70, 0.30, 0.55));
        rig.fillCol = vec3f(0.50, 0.62, 0.80) * 0.50 * mFill;
        rig.rimDir = normalize(vec3f(0.0, 0.2, -1.0));
        rig.rimCol = vec3f(0.0);
    } else if (preset == 2) {
        rig.keyDir = normalize(vec3f(0.92, 0.26, 0.28));
        rig.keyCol = vec3f(1.00, 0.90, 0.76) * 3.6 * mKey;
        rig.fillDir = normalize(vec3f(-0.65, 0.30, 0.50));
        rig.fillCol = vec3f(0.40, 0.52, 0.74) * 0.28 * mFill;
        rig.rimDir = normalize(vec3f(-0.88, 0.22, -0.40));
        rig.rimCol = vec3f(0.85, 0.90, 1.00) * 0.35 * mRim;
    } else if (preset == 3) {
        rig.keyDir = normalize(vec3f(0.15, 0.32, -0.93));
        rig.keyCol = vec3f(1.00, 0.92, 0.78) * (3.4 + 1.5 * rimBoost) * mKey;
        rig.fillDir = normalize(vec3f(-0.35, 0.35, 0.85));
        rig.fillCol = vec3f(0.45, 0.56, 0.76) * 0.24 * mFill;
        rig.rimDir = normalize(vec3f(-0.45, 0.28, -0.85));
        rig.rimCol = vec3f(0.98, 0.92, 0.82) * (1.4 + 0.8 * rimBoost) * mRim;
    } else {
        rig.keyDir = normalize(vec3f(0.48, 0.62, 0.62));
        rig.keyCol = vec3f(1.00, 0.94, 0.85) * 3.0 * mKey;
        rig.fillDir = normalize(vec3f(-0.72, 0.26, 0.56));
        rig.fillCol = vec3f(0.44, 0.58, 0.80) * 0.44 * mFill;
        rig.rimDir = normalize(vec3f(0.28, 0.36, -0.89));
        rig.rimCol = vec3f(1.00, 0.92, 0.78) * (2.2 + 1.1 * rimBoost) * mRim;
    }
    return rig;
}

fn ropeShadow(p: vec3f, L: vec3f) -> f32 {
    var t = 0.012;
    var res = 1.0;
    for (var i: i32 = 0; i < 20; i = i + 1) {
        let d = ropeSDFOnly(p + L * t);
        if (d < 0.0008) { return 0.04; }
        res = min(res, 10.0 * d / t);
        t = t + clamp(d, 0.010, 0.12);
        if (t > 1.0) { break; }
    }
    return clamp(res, 0.04, 1.0);
}

fn ropeAO(p: vec3f, N: vec3f) -> f32 {
    var occ = 0.0;
    var sca = 1.0;
    for (var i: i32 = 1; i <= 5; i = i + 1) {
        let h = 0.012 * f32(i) * f32(i);
        let d = ropeSDFOnly(p + N * h);
        occ = occ + (h - d) * sca;
        sca = sca * 0.68;
    }
    return clamp(1.0 - 2.6 * occ, 0.08, 1.0);
}

fn gaussLobe(x: f32, b: f32) -> f32 {
    return exp(-0.5 * x * x / (b * b)) / (b * 2.5066283);
}

fn shadeBast(p: vec3f, N: vec3f, T: vec3f, V: vec3f, matId: i32, alongU: f32, rig: LightRig, ao: f32) -> vec3f {
    let materialPoint = p;
    let nFine = vnoise3(materialPoint * 38.0 + vec3f(materialPoint.x * 16.0, 0.0, 0.0));
    let yVar = hash11(f32(matId) * 3.17 + 0.5);

    let hempA = vec3f(0.36, 0.27, 0.16);
    let hempB = vec3f(0.49, 0.39, 0.24);
    var albedo = mix(hempA, hempB, clamp(0.45 * yVar + 0.55 * nFine, 0.0, 1.0));
    albedo = mix(albedo, vec3f(0.55, 0.45, 0.29), smoothstep(0.65, 1.0, alongU) * 0.35);

    if (matId == 10) {
        albedo = mix(vec3f(0.065, 0.052, 0.042), vec3f(0.11, 0.085, 0.065), nFine);
    }

    var col = vec3f(0.0);
    for (var i: i32 = 0; i < 3; i = i + 1) {
        var L = rig.keyDir;
        var lc = rig.keyCol;
        if (i == 1) { L = rig.fillDir; lc = rig.fillCol; }
        if (i == 2) { L = rig.rimDir; lc = rig.rimCol; }
        if (dot(lc, lc) < 1e-6) { continue; }

        let sh = select(ropeShadow(p + N * 0.004, L), 0.45 + 0.55 * ao, i == 1);
        let nl = max(dot(N, L), 0.0);
        let wrap = clamp((dot(N, L) + 0.22) / 1.22, 0.0, 1.0);

        let H = normalize(L + V);
        let th = dot(T, H);
        let sinTH = sqrt(max(1.0 - th * th, 0.0));
        let roughSpec = pow(sinTH, select(12.0, 22.0, matId == 10)) * 0.14 * nl;

        let nv = max(dot(N, V), 0.0);
        let fuzzRim = pow(1.0 - nv, 3.2) * (0.22 + 0.45 * smoothstep(0.55, 1.0, alongU)) * max(dot(N, L) + 0.35, 0.0);

        let tipTrans = smoothstep(0.62, 1.0, alongU) * pow(max(dot(-V, L), 0.0), 3.0) * 0.45 * select(1.0, 0.0, matId == 10);

        col = col + (albedo * (mix(nl, wrap, 0.35) / PI) * mix(0.25, 1.0, ao)
             + vec3f(roughSpec) * vec3f(1.0, 0.93, 0.82)
             + albedo * (fuzzRim * 0.55 + tipTrans)) * lc * sh;
    }
    return col;
}

fn shadeWhiskerLight(T: vec3f, V: vec3f, L: vec3f, lCol: vec3f, sh: f32) -> vec3f {
    if (dot(lCol, lCol) < 1e-6) { return vec3f(0.0); }
    let sI = clamp(dot(L, T), -1.0, 1.0);
    let sR = clamp(dot(V, T), -1.0, 1.0);
    let th = 0.5 * (asin(sI) + asin(sR));
    let td = 0.5 * (asin(sI) - asin(sR));
    let Lp = L - T * sI;
    let Vp = V - T * sR;
    let cphi = clamp(dot(Lp, Vp) * inverseSqrt(max(dot(Lp, Lp) * dot(Vp, Vp), 1e-8)), -1.0, 1.0);
    let chalf = sqrt(0.5 + 0.5 * cphi);
    let shalf = sqrt(0.5 - 0.5 * cphi);
    let cd = max(cos(td), 0.28);
    let cI = sqrt(max(1.0 - sI * sI, 0.0));
    let norm = cI / (cd * cd);

    let F = 0.042 + 0.958 * pow(1.0 - cd * chalf, 5.0);
    let beta = 0.24;
    let tint = vec3f(0.74, 0.58, 0.36);

    let R = vec3f(F * 0.24 * chalf * gaussLobe(th, beta)) * norm;
    let TT = (1.0 - F) * (1.0 - F) * tint * 0.72 * (exp(-4.5 * chalf * chalf) * 0.55 + pow(shalf, 8.0) * 1.3) * gaussLobe(th, 0.85 * beta) * norm;
    let diff = tint * 0.26 * cI;
    return ((R + diff) * sh + TT * mix(0.28, 1.0, sh)) * lCol;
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
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    var uv = (fc - 0.5 * u.res) / max(u.res.y, 1.0);
    if (u.cam_mode == 1) { uv = uv * 0.4; }

    let ro = u.cam_pos;
    let fw = normalize(u.cam_target - ro);
    let rt = normalize(cross(fw, vec3f(0.0, 1.0, 0.0)));
    let up = cross(rt, fw);
    let fovDeg = select(35.0, u.cam_fov, u.cam_fov > 1.0);
    let fovRad = (fovDeg * PI) / 180.0;
    let fLen = 0.5 / tan(0.5 * fovRad);
    let rd = normalize(fw * fLen + rt * uv.x + up * uv.y);
    let pxScale = (2.0 * tan(0.5 * fovRad)) / max(u.res.y, 1.0);

    let rig = getLightRig();

    var bg = mix(vec3f(0.018, 0.018, 0.021), vec3f(0.036, 0.037, 0.043), clamp(uv.y + 0.5, 0.0, 1.0));
    bg = bg * clamp(1.0 - 0.22 * dot(uv, uv), 0.6, 1.0);

    var tHit = 1e5;
    var matId = 0;
    var hitTan = vec3f(1.0, 0.0, 0.0);
    var alongU = 0.0;
    var hit = false;

    let oc = ro - vec3f(0.0, -0.02, 0.0);
    let b = dot(oc, rd);
    let c = dot(oc, oc) - 1.48 * 1.48;
    if (b * b - c > 0.0) {
        var t = max(0.01, -b - sqrt(b * b - c));
        let tMax = -b + sqrt(b * b - c);
        for (var i: i32 = 0; i < 96; i = i + 1) {
            let p = ro + rd * t;
            var mid = 0;
            var ft = vec3f(0.0);
            var au = 0.0;
            let d = ropeSDF(p, &mid, &ft, &au);
            if (d < 0.0007) {
                tHit = t;
                matId = mid;
                hitTan = ft;
                alongU = au;
                hit = true;
                break;
            }
            t = t + d * 0.78;
            if (t > tMax) { break; }
        }
    }

    var baseCol = bg;
    var bestNorm = vec3f(0.0);
    var bestAO = 1.0;
    var bestId = 0.0;
    if (hit) {
        let pHit = ro + rd * tHit;
        bestNorm = ropeNormal(pHit);
        bestAO = ropeAO(pHit, bestNorm);
        baseCol = shadeBast(pHit, bestNorm, hitTan, -rd, matId, alongU, rig, bestAO);
        bestId = f32(matId) / 11.0;
    }

    var accumW = vec3f(0.0);
    var alphaW = 0.0;
    var bestTW = tHit;
    if (b * b - c > 0.0) {
        let V = -rd;
        for (var i: i32 = 0; i < NUM_WHISKERS; i = i + 1) {
            var p0 = vec3f(0.0);
            var p1 = vec3f(0.0);
            var p2 = vec3f(0.0);
            var rRoot = 0.0;
            evalWhisker(i, u.seed, &p0, &p1, &p2, &rRoot);

            var bestD = 1e5;
            var bestTS = 1e5;
            var bestS = 0.0;
            var bestTDir = vec3f(1.0, 0.0, 0.0);
            var qPrev = p0;
            for (var seg: i32 = 1; seg <= 3; seg = seg + 1) {
                let s1 = f32(seg) / 3.0;
                let om = 1.0 - s1;
                let qCur = om * om * p0 + 2.0 * om * s1 * p1 + s1 * s1 * p2;
                let res = raySegClosest(ro, rd, qPrev, qCur);
                if (res.x < bestD) {
                    bestD = res.x;
                    bestTS = res.y;
                    bestS = mix(f32(seg - 1) / 3.0, s1, res.z);
                    bestTDir = normalize(qCur - qPrev + vec3f(1e-6));
                }
                qPrev = qCur;
            }

            if (bestTS < tHit) {
                let rad = rRoot * mix(1.0, 0.20, bestS);
                let cov = fibreCoverage(bestD, rad, bestTS * pxScale);
                if (cov > 0.005) {
                    let pW = ro + rd * bestTS;
                    let shK = ropeShadow(pW, rig.keyDir);
                    let shR = ropeShadow(pW, rig.rimDir);
                    let wCol = shadeWhiskerLight(bestTDir, V, rig.keyDir, rig.keyCol, shK)
                             + shadeWhiskerLight(bestTDir, V, rig.fillDir, rig.fillCol, 0.85)
                             + shadeWhiskerLight(bestTDir, V, rig.rimDir, rig.rimCol, shR);
                    let w = cov * (1.0 - alphaW * 0.72);
                    accumW = accumW + wCol * w;
                    alphaW = clamp(alphaW + cov * (1.0 - alphaW), 0.0, 1.0);
                    if (bestTS < bestTW && cov > 0.25) {
                        bestTW = bestTS;
                        bestNorm = bestTDir;
                        bestId = 0.92;
                    }
                }
            }
        }
    }

    var col = baseCol * (1.0 - alphaW) + accumW;
    col = col * select(1.0, u.exposure, u.exposure > 0.05);
    col = acesToneMap(max(col, vec3f(0.0)));
    col = pow(col, vec3f(1.0 / 2.2));
    return finish(col);
}
