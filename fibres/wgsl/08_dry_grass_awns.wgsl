// Dry grass awns
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-fibres-lib-08-dry-grass-awns
// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Ported from fibres/lib/08_dry_grass_awns.glsl. Reference camera and hero
// light values come from fibres/README.md.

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
const NUM_SPIKELETS: i32 = 12;
const NUM_AWNS: i32 = 44;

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

fn culmCenter(y: f32) -> vec3f {
    let t = clamp((y + 0.85) / 1.15, 0.0, 1.0);
    return vec3f(0.055 * sin(t * 2.1 - 0.3) - 0.03 * t, y, 0.035 * cos(t * 1.9) - 0.035);
}

fn spikeletPose(
    idx: i32,
    seed: f32,
    root: ptr<function, vec3f>,
    tip: ptr<function, vec3f>,
    dir: ptr<function, vec3f>,
    rad: ptr<function, f32>,
) {
    let fi = f32(idx);
    let r = hash31(fi * 4.13 + seed * 13.7 + 2.5);
    let frac = (fi + 0.4) / f32(NUM_SPIKELETS);
    let y = mix(-0.36, 0.24, pow(frac, 0.92)) + (r.x - 0.5) * 0.04;
    let az = fi * 2.39996 + (r.y - 0.5) * 0.45;
    let tilt = mix(0.68, 0.26, frac) + (r.z - 0.5) * 0.16;

    *root = culmCenter(y);
    *dir = normalize(vec3f(sin(tilt) * cos(az), cos(tilt), sin(tilt) * sin(az)));
    let len = mix(0.24, 0.16, frac) * (0.85 + 0.30 * r.x);
    *tip = *root + *dir * len;
    *rad = mix(0.042, 0.028, frac) * (0.88 + 0.24 * r.y);
}

fn spindleSDF(p: vec3f, a: vec3f, b: vec3f, rMax: f32, uOut: ptr<function, f32>) -> f32 {
    let pa = p - a;
    let ba = b - a;
    let ba2 = dot(ba, ba);
    let h = clamp(dot(pa, ba) / max(ba2, 1e-6), 0.0, 1.0);
    *uOut = h;
    let prof = sin(pow(h, 0.78) * PI) * rMax + 0.004 * (1.0 - h);
    let q = pa - ba * h;
    let d = length(q) - prof;
    return d;
}

fn clusterSDF(p: vec3f, hitPart: ptr<function, i32>, huskU: ptr<function, f32>) -> f32 {
    let yc = clamp(p.y, -0.85, 0.26);
    let cPos = culmCenter(yc);
    let rStem = mix(0.022, 0.011, clamp((yc + 0.85) / 1.11, 0.0, 1.0));
    let nodeBump = exp(-pow((yc + 0.54) * 26.0, 2.0)) * 0.005;
    let dStem = length(p - cPos) - (rStem + nodeBump);
    var bestD = dStem;
    *hitPart = 0;
    *huskU = clamp((yc + 0.85) / 1.11, 0.0, 1.0);

    for (var i: i32 = 0; i < NUM_SPIKELETS; i = i + 1) {
        var a = vec3f(0.0);
        var b = vec3f(0.0);
        var dir = vec3f(0.0);
        var rad = 0.0;
        spikeletPose(i, u.seed, &a, &b, &dir, &rad);
        let mid = 0.5 * (a + b);
        let bRad = 0.5 * length(b - a) + rad + 0.02;
        if (length(p - mid) - bRad > bestD) { continue; }

        var uu = 0.0;
        var dSp = spindleSDF(p, a, b, rad, &uu);
        let local = p - mix(a, b, uu);
        let ang = atan2(local.z, local.x);
        dSp = dSp + sin(ang * 7.0 + f32(i) * 1.7) * 0.0014 * sin(uu * PI);

        if (dSp < bestD) {
            bestD = dSp;
            *hitPart = i + 1;
            *huskU = uu;
        }
    }
    return bestD;
}

fn clusterSDFOnly(p: vec3f) -> f32 {
    var hp = 0;
    var hu = 0.0;
    return clusterSDF(p, &hp, &hu);
}

fn clusterNormal(p: vec3f) -> vec3f {
    let e = vec2f(0.0015, -0.0015);
    return normalize(
        e.xyy * clusterSDFOnly(p + e.xyy) +
        e.yyx * clusterSDFOnly(p + e.yyx) +
        e.yxy * clusterSDFOnly(p + e.yxy) +
        e.xxx * clusterSDFOnly(p + e.xxx)
    );
}

fn evalAwn(
    id: i32,
    s: f32,
    seed: f32,
    tangent: ptr<function, vec3f>,
    rad: ptr<function, f32>,
) -> vec3f {
    let fid = f32(id);
    let r1 = hash31(fid * 2.71 + seed * 19.3 + 4.1);
    let r2 = hash31(fid * 6.13 + seed * 11.9 + 8.7);

    let spIdx = id % NUM_SPIKELETS;
    var spRoot = vec3f(0.0);
    var spTip = vec3f(0.0);
    var spDir = vec3f(0.0);
    var spRad = 0.0;
    spikeletPose(spIdx, seed, &spRoot, &spTip, &spDir, &spRad);

    let uAttach = mix(0.55, 0.96, r1.x);
    let p0 = mix(spRoot, spTip, uAttach);

    let upBias = normalize(spDir + vec3f(0.0, 0.55, 0.0) + (r1 - vec3f(0.5)) * 0.38);
    let len = mix(0.52, 0.98, r1.y) * select(0.62, 1.0, id < 24);

    let pKnee = p0 + upBias * (len * 0.54);

    let bendAxis = normalize(cross(upBias, vec3f(r2.x - 0.5, 0.25, r2.y - 0.5) + vec3f(0.001)));
    let bendAmt = mix(0.32, 0.72, r2.z) * select(0.55, 1.0, id < 24);
    let tipDir = normalize(upBias * cos(bendAmt) + bendAxis * sin(bendAmt) + vec3f(0.0, -0.18 * bendAmt, 0.0));
    let pTip = pKnee + tipDir * (len * 0.52);

    let kneeS = 0.54;
    var pos = vec3f(0.0);
    var dpos = vec3f(0.0);
    if (s < kneeS) {
        let uu = s / kneeS;
        let midA = mix(p0, pKnee, 0.5) + vec3f(0.0, 0.015 * len, 0.0);
        let om = 1.0 - uu;
        pos = om * om * p0 + 2.0 * om * uu * midA + uu * uu * pKnee;
        dpos = (2.0 * om * (midA - p0) + 2.0 * uu * (pKnee - midA)) / kneeS;
    } else {
        let uu = (s - kneeS) / (1.0 - kneeS);
        let midB = mix(pKnee, pTip, 0.5) + tipDir * (0.02 * len) - vec3f(0.0, 0.025 * len, 0.0);
        let om = 1.0 - uu;
        pos = om * om * pKnee + 2.0 * om * uu * midB + uu * uu * pTip;
        dpos = (2.0 * om * (midB - pKnee) + 2.0 * uu * (pTip - midB)) / (1.0 - kneeS);
    }

    *tangent = normalize(dpos + vec3f(1e-6));
    let rBase = select(0.0034, 0.0052, id < 24) * (0.85 + 0.30 * r2.x);
    *rad = rBase * mix(1.0, 0.15, pow(s, 0.75));
    return pos;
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

fn awnCoverage(dist: f32, rad: f32, pxWorld: f32) -> f32 {
    let halfW = max(rad, 0.58 * pxWorld);
    let edge = smoothstep(halfW + 0.65 * pxWorld, halfW - 0.65 * pxWorld, dist);
    let thin = clamp((2.0 * rad) / max(pxWorld, 1e-5), 0.0, 1.0);
    return edge * pow(thin, 0.72);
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
        rig.keyDir = normalize(vec3f(0.42, 0.55, 0.72));
        rig.keyCol = vec3f(1.00, 0.94, 0.84) * 3.1 * mKey;
        rig.fillDir = normalize(vec3f(-0.70, 0.28, 0.65));
        rig.fillCol = vec3f(0.48, 0.60, 0.82) * 0.48 * mFill;
        rig.rimDir = normalize(vec3f(0.0, 0.2, -1.0));
        rig.rimCol = vec3f(0.0);
    } else if (preset == 2) {
        rig.keyDir = normalize(vec3f(0.95, 0.18, 0.24));
        rig.keyCol = vec3f(1.00, 0.88, 0.68) * 3.8 * mKey;
        rig.fillDir = normalize(vec3f(-0.65, 0.30, 0.65));
        rig.fillCol = vec3f(0.40, 0.54, 0.76) * 0.28 * mFill;
        rig.rimDir = normalize(vec3f(-0.88, 0.18, -0.44));
        rig.rimCol = vec3f(1.00, 0.92, 0.76) * 0.85 * mRim;
    } else if (preset == 3) {
        rig.keyDir = normalize(vec3f(-0.22, 0.34, -0.91));
        rig.keyCol = vec3f(1.00, 0.88, 0.66) * (3.4 + 1.4 * rimBoost) * mKey;
        rig.fillDir = normalize(vec3f(0.35, 0.32, 0.88));
        rig.fillCol = vec3f(0.45, 0.56, 0.78) * 0.28 * mFill;
        rig.rimDir = normalize(vec3f(0.38, 0.22, -0.90));
        rig.rimCol = vec3f(1.00, 0.94, 0.80) * (1.6 + 0.9 * rimBoost) * mRim;
    } else {
        rig.keyDir = normalize(vec3f(0.68, 0.42, 0.60));
        rig.keyCol = vec3f(1.00, 0.91, 0.76) * 2.9 * mKey;
        rig.fillDir = normalize(vec3f(-0.72, 0.28, 0.62));
        rig.fillCol = vec3f(0.45, 0.58, 0.80) * 0.38 * mFill;
        rig.rimDir = normalize(vec3f(-0.42, 0.36, -0.83));
        rig.rimCol = vec3f(1.00, 0.93, 0.80) * (2.6 + 1.2 * rimBoost) * mRim;
    }
    return rig;
}

fn softShadowCluster(p: vec3f, L: vec3f) -> f32 {
    var t = 0.015;
    var res = 1.0;
    for (var i: i32 = 0; i < 16; i = i + 1) {
        let d = clusterSDFOnly(p + L * t);
        if (d < 0.001) { return 0.08; }
        res = min(res, 10.0 * d / t);
        t = t + clamp(d, 0.014, 0.12);
        if (t > 1.0) { break; }
    }
    return clamp(res, 0.08, 1.0);
}

fn gaussLobe(x: f32, b: f32) -> f32 {
    return exp(-0.5 * x * x / (b * b)) / (b * 2.5066283);
}

fn shadeAwn(p: vec3f, T: vec3f, V: vec3f, strawVar: f32, sAlong: f32, rig: LightRig) -> vec3f {
    let baseCol = mix(vec3f(0.42, 0.29, 0.13), vec3f(0.66, 0.52, 0.28), strawVar);
    let albedo = mix(baseCol, vec3f(0.76, 0.66, 0.44), smoothstep(0.45, 1.0, sAlong) * 0.55);

    var col = vec3f(0.0);
    for (var i: i32 = 0; i < 3; i = i + 1) {
        var L = rig.keyDir;
        var lc = rig.keyCol;
        if (i == 1) { L = rig.fillDir; lc = rig.fillCol; }
        if (i == 2) { L = rig.rimDir; lc = rig.rimCol; }
        if (dot(lc, lc) < 1e-6) { continue; }

        let sh = select(1.0, softShadowCluster(p, L), i == 0);
        let sI = clamp(dot(L, T), -1.0, 1.0);
        let sR = clamp(dot(V, T), -1.0, 1.0);
        let th = 0.5 * (asin(sI) + asin(sR));
        let td = 0.5 * (asin(sI) - asin(sR));
        let Lp = L - T * sI;
        let Vp = V - T * sR;
        let cphi = clamp(dot(Lp, Vp) * inverseSqrt(max(dot(Lp, Lp) * dot(Vp, Vp), 1e-8)), -1.0, 1.0);
        let chalf = sqrt(0.5 + 0.5 * cphi);
        let shalf = sqrt(0.5 - 0.5 * cphi);
        let cd = max(cos(td), 0.26);
        let cI = sqrt(max(1.0 - sI * sI, 0.0));
        let norm = cI / (cd * cd);

        let F = 0.045 + 0.955 * pow(1.0 - cd * chalf, 5.0);
        let beta = 0.125;
        let R = vec3f(F * 0.36 * chalf * gaussLobe(th, beta)) * norm;
        let TT = (1.0 - F) * (1.0 - F) * albedo * 0.72 * (exp(-5.0 * chalf * chalf) + pow(shalf, 10.0)) * gaussLobe(th, 0.8 * beta + 0.03) * norm;
        let diff = albedo * 0.28 * cI;

        col = col + ((R + diff) * sh + TT * mix(0.25, 1.0, sh)) * lc;
    }
    return col;
}

fn shadeCluster(p: vec3f, N: vec3f, V: vec3f, hitPart: i32, huskU: f32, rig: LightRig) -> vec3f {
    let n1 = vnoise3(p * 28.0);
    let stemCol = mix(vec3f(0.24, 0.19, 0.10), vec3f(0.38, 0.30, 0.15), n1);
    var huskBase = mix(vec3f(0.32, 0.22, 0.10), vec3f(0.58, 0.44, 0.22), smoothstep(0.0, 0.85, huskU));
    huskBase = huskBase * (0.85 + 0.30 * hash11(f32(hitPart) * 3.71 + u.seed * 5.1));
    let albedo = select(huskBase, stemCol, hitPart == 0);
    let rough = select(0.46, 0.55, hitPart == 0);

    var col = vec3f(0.0);
    for (var i: i32 = 0; i < 3; i = i + 1) {
        var L = rig.keyDir;
        var lc = rig.keyCol;
        if (i == 1) { L = rig.fillDir; lc = rig.fillCol; }
        if (i == 2) { L = rig.rimDir; lc = rig.rimCol; }
        if (dot(lc, lc) < 1e-6) { continue; }

        let sh = select(1.0, softShadowCluster(p + N * 0.005, L), i == 0);
        let nl = max(dot(N, L), 0.0);
        let wrapNL = clamp((dot(N, L) + 0.25) / 1.25, 0.0, 1.0);
        let H = normalize(L + V);
        let nh = max(dot(N, H), 0.0);
        let nv = max(dot(N, V), 0.02);
        let F = 0.04 + 0.96 * pow(1.0 - max(dot(H, V), 0.0), 5.0);
        let a2 = rough * rough * rough * rough;
        let denom = nh * nh * (a2 - 1.0) + 1.0;
        let D = a2 / max(PI * denom * denom, 1e-5);
        let spec = F * D / max(4.0 * nl * nv + 0.1, 0.1) * nl;

        let trans = select(0.15, 1.0, hitPart > 0) * pow(max(dot(-V, L), 0.0), 3.0) * (0.35 + 0.65 * huskU) * 0.55;
        let grazingRim = pow(1.0 - nv, 3.0) * max(dot(L, -V) * 0.5 + 0.5, 0.0) * 0.22;

        col = col + ((albedo * (wrapNL / PI) + vec3f(spec)) * sh + albedo * (trans + grazingRim)) * lc;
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

    var bg = mix(vec3f(0.015, 0.014, 0.016), vec3f(0.032, 0.030, 0.034), clamp(uv.y + 0.5, 0.0, 1.0));
    bg = bg * clamp(1.0 - 0.24 * dot(uv, uv), 0.6, 1.0);

    var tClus = 1e5;
    var hitClus = false;
    var clusCol = bg;
    var bestTan = vec3f(0.0);
    var bestId = 0.0;

    {
        let oc = ro - vec3f(0.0, -0.22, 0.0);
        let bb = dot(oc, rd);
        let cc = dot(oc, oc) - 0.85 * 0.85;
        let disc = bb * bb - cc;
        if (disc > 0.0) {
            var t = max(0.01, -bb - sqrt(disc));
            let tMax = -bb + sqrt(disc);
            for (var i: i32 = 0; i < 80; i = i + 1) {
                let p = ro + rd * t;
                let d = clusterSDFOnly(p);
                if (d < 0.0006) {
                    tClus = t;
                    hitClus = true;
                    break;
                }
                t = t + d * 0.88;
                if (t > tMax) { break; }
            }
        }
    }

    if (hitClus) {
        let pHit = ro + rd * tClus;
        var hp = 0;
        var hu = 0.0;
        clusterSDF(pHit, &hp, &hu);
        let N = clusterNormal(pHit);
        clusCol = shadeCluster(pHit, N, -rd, hp, hu, rig);
        bestTan = N;
        bestId = 0.08 + 0.03 * f32(hp);
    }

    var accumCol = vec3f(0.0);
    var accumAlpha = 0.0;
    var bestT = tClus;

    {
        let oc = ro - vec3f(0.0, 0.16, 0.0);
        let bb = dot(oc, rd);
        let cc = dot(oc, oc) - 1.35 * 1.35;
        if (bb * bb - cc > 0.0) {
            let V = -rd;
            for (var i: i32 = 0; i < NUM_AWNS; i = i + 1) {
                var tPrev = vec3f(0.0);
                var rPrev = 0.0;
                var pPrev = evalAwn(i, 0.0, u.seed, &tPrev, &rPrev);

                var bestD = 1e5;
                var bestTSeg = 1e5;
                var bestS = 0.0;
                var bestRad = rPrev;
                var bestTDir = tPrev;
                for (var seg: i32 = 1; seg <= 5; seg = seg + 1) {
                    let s1 = f32(seg) * 0.20;
                    var tCur = vec3f(0.0);
                    var rCur = 0.0;
                    let pCur = evalAwn(i, s1, u.seed, &tCur, &rCur);
                    let res = raySegClosest(ro, rd, pPrev, pCur);
                    if (res.x < bestD) {
                        bestD = res.x;
                        bestTSeg = res.y;
                        bestS = mix(s1 - 0.20, s1, res.z);
                        bestTDir = normalize(mix(tPrev, tCur, res.z));
                        bestRad = mix(rPrev, rCur, res.z);
                    }
                    pPrev = pCur;
                    tPrev = tCur;
                    rPrev = rCur;
                }

                if (bestTSeg < tClus + 0.005) {
                    let pxW = bestTSeg * pxScale;
                    let cov = awnCoverage(bestD, bestRad, pxW);
                    if (cov > 0.005) {
                        let pF = ro + rd * bestTSeg;
                        let sVar = hash11(f32(i) * 5.17 + u.seed * 7.3);
                        let fCol = shadeAwn(pF, bestTDir, V, sVar, bestS, rig);
                        let w = cov * (1.0 - accumAlpha);
                        accumCol = accumCol + fCol * w;
                        accumAlpha = clamp(accumAlpha + w, 0.0, 1.0);
                        if (bestTSeg < bestT && cov > 0.20) {
                            bestT = bestTSeg;
                            bestTan = bestTDir;
                            bestId = 0.45 + 0.52 * sVar;
                        }
                    }
                }
            }
        }
    }

    var col = clusCol * (1.0 - accumAlpha) + accumCol;
    col = col * select(1.0, u.exposure, u.exposure > 0.05);
    col = acesToneMap(max(col, vec3f(0.0)));
    col = pow(col, vec3f(1.0 / 2.2));
    return finish(col);
}
