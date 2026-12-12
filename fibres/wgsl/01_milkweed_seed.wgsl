// Milkweed seed with coma tuft
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-fibres-lib-01-milkweed-seed
// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Ported from fibres/lib/01_milkweed_seed.glsl. The reference camera, light
// mask and hero internal-light value come from fibres/README.md; the standard
// Uniforms block supplies grayscale and macro modes.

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
const NUM_FILAMENTS: i32 = 84;
const CROWN_POS: vec3f = vec3f(0.0, -0.04, 0.0);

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

fn seedSDF(p: vec3f, wingMask: ptr<function, f32>) -> f32 {
    var q = p - vec3f(0.0, -0.33, 0.0);
    q = vec3f(q.x - 0.022 * (q.y + 0.28) * (q.y + 0.28), q.y, q.z);
    let uu = clamp((q.y + 0.28) / 0.56, 0.0, 1.0);

    let wBase = sin(pow(uu, 0.62) * PI) * 0.165 + smoothstep(0.0, 0.15, uu) * 0.008;
    let width = mix(0.016, max(wBase, 0.018), smoothstep(1.0, 0.88, uu));
    let thick = width * mix(0.45, 0.28, uu);

    let sc = vec3f(max(width * 0.72, 0.014), 0.275, max(thick, 0.012));
    let dCore = (length(q / sc) - 1.0) * min(sc.x, sc.z);

    let rXZ = length(vec2f(q.x / max(width, 0.018), q.y / 0.28));
    let wingHalf = 0.008 + 0.0035 * (1.0 - uu);
    var dWing = max((rXZ - 1.0) * width * 0.85, abs(q.z) - wingHalf);
    dWing = max(dWing, max(q.y - 0.27, -0.278 - q.y));

    let k = 0.016;
    let h = clamp(0.5 + 0.5 * (dWing - dCore) / k, 0.0, 1.0);
    var d = mix(dWing, dCore, h) - k * h * (1.0 - h);

    let qc = p - CROWN_POS;
    let dCrown = length(vec2f(length(qc.xz) - 0.013, qc.y)) - 0.011;
    let hc = clamp(0.5 + 0.5 * (dCrown - d) / 0.013, 0.0, 1.0);
    d = mix(dCrown, d, hc) - 0.013 * hc * (1.0 - hc);

    let ridge = sin(q.x * 95.0 + vnoise3(p * 14.0) * 2.5) * 0.0013 * smoothstep(0.05, 0.3, uu) * smoothstep(0.95, 0.7, uu);
    d = d + ridge;

    *wingMask = smoothstep(0.012, -0.006, dWing - dCore);
    return d;
}

fn seedSDFOnly(p: vec3f) -> f32 {
    var wm = 0.0;
    return seedSDF(p, &wm);
}

fn seedNormal(p: vec3f) -> vec3f {
    let e = vec2f(0.0015, -0.0015);
    return normalize(
        e.xyy * seedSDFOnly(p + e.xyy) +
        e.yyx * seedSDFOnly(p + e.yyx) +
        e.yxy * seedSDFOnly(p + e.yxy) +
        e.xxx * seedSDFOnly(p + e.xxx)
    );
}

fn evalFilament(
    id: i32,
    s: f32,
    seed: f32,
    tangent: ptr<function, vec3f>,
    rad: ptr<function, f32>,
) -> vec3f {
    let fid = f32(id);
    let rnd = hash31(fid * 1.37 + seed * 19.7 + 3.1);
    let rnd2 = hash31(fid * 2.91 + seed * 11.3 + 7.7);

    let frac = (fid + 0.5) / f32(NUM_FILAMENTS);
    let az = fid * 2.39996323 + (rnd.x - 0.5) * 0.14;
    let polar = mix(0.14, 1.38, pow(frac, 0.62)) + (rnd.y - 0.5) * 0.12;
    let dir = vec3f(sin(polar) * cos(az), cos(polar), sin(polar) * sin(az));

    let rootR = mix(0.003, 0.015, pow(frac, 0.5));
    let p0 = CROWN_POS + vec3f(cos(az) * rootR, -0.003 * frac, sin(az) * rootR);

    let len = mix(0.64, 0.96, 0.35 + 0.65 * sin(frac * PI)) * (0.86 + 0.28 * rnd.z);
    let riseDir = normalize(mix(vec3f(0.0, 1.0, 0.0), dir, 0.56));
    let p1 = p0 + riseDir * (len * 0.52);

    let perp = normalize(vec3f(-sin(az), 0.0, cos(az)));
    let droop = (0.08 + 0.22 * pow(sin(polar), 1.6)) * len;
    let p2 = p0 + dir * len
            + vec3f(0.0, -droop, 0.0)
            + perp * ((rnd2.x - 0.5) * 0.14 * len)
            + vec3f(rnd2.y - 0.5, rnd2.z - 0.5, rnd.x - 0.5) * 0.055;

    let om = 1.0 - s;
    let pos = om * om * p0 + 2.0 * om * s * p1 + s * s * p2;
    let dpos = 2.0 * om * (p1 - p0) + 2.0 * s * (p2 - p1);
    *tangent = normalize(dpos + vec3f(1e-6));

    let rRoot = 0.0024 * (0.82 + 0.36 * rnd2.z);
    *rad = rRoot * mix(1.0, 0.12, pow(s, 0.62));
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
    return vec3f(length((ro + rd * t) - (a + ab * uu)), t, uu);
}

fn fibreCoverage(dist: f32, r: f32, pxWorld: f32) -> f32 {
    let halfW = max(r, 0.55 * pxWorld);
    let edge = smoothstep(halfW + 0.65 * pxWorld, halfW - 0.65 * pxWorld, dist);
    let thinScale = clamp((2.0 * r) / max(pxWorld, 1e-5), 0.0, 1.0);
    return edge * pow(thinScale, 0.78);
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
        rig.keyDir = normalize(vec3f(0.45, 0.55, 0.70));
        rig.keyCol = vec3f(1.00, 0.96, 0.90) * 3.1 * mKey;
        rig.fillDir = normalize(vec3f(-0.70, 0.25, 0.55));
        rig.fillCol = vec3f(0.55, 0.66, 0.85) * 0.45 * mFill;
        rig.rimDir = normalize(vec3f(0.0, 0.2, -1.0));
        rig.rimCol = vec3f(0.0);
    } else if (preset == 2) {
        rig.keyDir = normalize(vec3f(0.96, 0.16, 0.18));
        rig.keyCol = vec3f(1.00, 0.90, 0.76) * 3.4 * mKey;
        rig.fillDir = normalize(vec3f(-0.65, 0.30, 0.45));
        rig.fillCol = vec3f(0.42, 0.55, 0.78) * 0.25 * mFill;
        rig.rimDir = normalize(vec3f(-0.90, 0.12, -0.35));
        rig.rimCol = vec3f(0.85, 0.90, 1.00) * 0.30 * mRim;
    } else if (preset == 3) {
        rig.keyDir = normalize(vec3f(-0.18, 0.35, -0.92));
        rig.keyCol = vec3f(1.00, 0.95, 0.86) * (3.0 + 1.2 * rimBoost) * mKey;
        rig.fillDir = normalize(vec3f(0.35, 0.30, 0.85));
        rig.fillCol = vec3f(0.45, 0.56, 0.76) * 0.22 * mFill;
        rig.rimDir = normalize(vec3f(0.32, 0.22, -0.92));
        rig.rimCol = vec3f(0.92, 0.96, 1.00) * (1.1 + 0.7 * rimBoost) * mRim;
    } else {
        rig.keyDir = normalize(vec3f(0.58, 0.52, 0.62));
        rig.keyCol = vec3f(1.00, 0.93, 0.84) * 2.5 * mKey;
        rig.fillDir = normalize(vec3f(-0.72, 0.28, 0.52));
        rig.fillCol = vec3f(0.45, 0.58, 0.82) * 0.34 * mFill;
        rig.rimDir = normalize(vec3f(-0.26, 0.42, -0.87));
        rig.rimCol = vec3f(0.98, 0.96, 0.92) * (2.2 + 1.1 * rimBoost) * mRim;
    }
    return rig;
}

fn seedShadow(p: vec3f, L: vec3f) -> f32 {
    var t = 0.015;
    var res = 1.0;
    for (var i: i32 = 0; i < 16; i = i + 1) {
        let d = seedSDFOnly(p + L * t);
        if (d < 0.001) { return 0.04; }
        res = min(res, 10.0 * d / t);
        t = t + clamp(d, 0.015, 0.14);
        if (t > 1.2) { break; }
    }
    return clamp(res, 0.04, 1.0);
}

fn gaussLobe(x: f32, b: f32) -> f32 {
    return exp(-0.5 * x * x / (b * b)) / (b * 2.5066283);
}

fn shadeFilamentLight(p: vec3f, T: vec3f, V: vec3f, L: vec3f, lCol: vec3f, sh: f32) -> vec3f {
    if (dot(lCol, lCol) < 1e-6) { return vec3f(0.0); }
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

    let F = 0.045 + 0.955 * pow(1.0 - cd * chalf, 5.0);
    let beta = 0.135;
    let tint = vec3f(0.97, 0.94, 0.88);

    let R = vec3f(F * 0.22 * chalf * gaussLobe(th, beta)) * norm;
    let nTT = exp(-6.0 * chalf * chalf) * 0.45 + pow(shalf, 12.0) * 1.05;
    let TT = (1.0 - F) * (1.0 - F) * tint * 0.38 * nTT * gaussLobe(th, 0.72 * beta + 0.03) * norm;
    let TRT = (1.0 - F) * (1.0 - F) * tint * tint * 0.10 * (0.4 + 0.6 * chalf) * gaussLobe(th, 1.8 * beta) * norm;
    let diff = tint * 0.09 * cI * (0.50 + 0.50 * sh);

    let direct = (R + TRT) * sh + TT * mix(0.20, 1.0, sh) + diff;
    return direct * lCol;
}

fn shadeSeed(p: vec3f, N: vec3f, V: vec3f, wingMask: f32, rig: LightRig) -> vec3f {
    let grain = vnoise3(p * 26.0 + vec3f(0.0, p.y * 12.0, 0.0));
    let coreCol = mix(vec3f(0.055, 0.028, 0.015), vec3f(0.095, 0.048, 0.024), grain);
    let wingCol = mix(vec3f(0.14, 0.085, 0.042), vec3f(0.20, 0.125, 0.062), grain);
    let albedo = mix(coreCol, wingCol, wingMask);
    let rough = mix(0.68, 0.52, wingMask);

    var col = vec3f(0.0);
    for (var i: i32 = 0; i < 3; i = i + 1) {
        var L = rig.keyDir;
        var lc = rig.keyCol;
        if (i == 1) { L = rig.fillDir; lc = rig.fillCol; }
        if (i == 2) { L = rig.rimDir; lc = rig.rimCol; }
        if (dot(lc, lc) < 1e-6) { continue; }
        let nl = max(dot(N, L), 0.0);
        let H = normalize(L + V);
        let nh = max(dot(N, H), 0.0);
        let nv = max(dot(N, V), 0.02);
        let F = 0.04 + 0.96 * pow(1.0 - max(dot(H, V), 0.0), 5.0);
        let a2 = rough * rough * rough * rough;
        let denom = nh * nh * (a2 - 1.0) + 1.0;
        let D = a2 / max(PI * denom * denom, 1e-5);
        let spec = F * D / max(4.0 * nl * nv + 0.1, 0.1) * nl;
        let trans = wingMask * pow(max(dot(-V, L), 0.0), 3.0) * 0.42;
        col = col + (albedo * (nl / PI) + vec3f(spec) + wingCol * trans) * lc;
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

    var bg = mix(vec3f(0.012, 0.014, 0.019), vec3f(0.026, 0.030, 0.040), clamp(uv.y + 0.5, 0.0, 1.0));
    bg = bg * clamp(1.0 - 0.25 * dot(uv, uv), 0.55, 1.0);

    var tSeed = 1e5;
    var seedCol = bg;
    var seedN = vec3f(0.0);
    var hitSeed = false;
    {
        let sc = vec3f(0.0, -0.33, 0.0);
        let oc = ro - sc;
        let bb = dot(oc, rd);
        let cc = dot(oc, oc) - 0.40 * 0.40;
        let disc = bb * bb - cc;
        if (disc > 0.0) {
            var t = max(0.01, -bb - sqrt(disc));
            let tMax = -bb + sqrt(disc);
            for (var i: i32 = 0; i < 64; i = i + 1) {
                let p = ro + rd * t;
                let d = seedSDFOnly(p);
                if (d < 0.0006) {
                    tSeed = t;
                    hitSeed = true;
                    break;
                }
                t = t + d * 0.92;
                if (t > tMax) { break; }
            }
        }
    }
    if (hitSeed) {
        let pHit = ro + rd * tSeed;
        var wm = 0.0;
        seedSDF(pHit, &wm);
        seedN = seedNormal(pHit);
        seedCol = shadeSeed(pHit, seedN, -rd, wm, rig);
    }

    let tuftCenter = vec3f(0.0, 0.34, 0.0);
    let ocT = ro - tuftCenter;
    let bT = dot(ocT, rd);
    let cT = dot(ocT, ocT) - 1.22 * 1.22;

    var accumCol = vec3f(0.0);
    var accumAlpha = 0.0;
    var bestT = tSeed;
    var bestTan = seedN;
    var bestId = select(0.0, 0.15, hitSeed);

    if (bT * bT - cT > 0.0) {
        let V = -rd;
        for (var i: i32 = 0; i < NUM_FILAMENTS; i = i + 1) {
            var tPrev = vec3f(0.0);
            var rPrev = 0.0;
            var pPrev = evalFilament(i, 0.0, u.seed, &tPrev, &rPrev);

            var bestD = 1e5;
            var bestTSeg = 1e5;
            var bestS = 0.0;
            var bestTDir = tPrev;
            var bestRad = rPrev;

            for (var seg: i32 = 1; seg <= 8; seg = seg + 1) {
                let s1 = f32(seg) * 0.125;
                var tCur = vec3f(0.0);
                var rCur = 0.0;
                let pCur = evalFilament(i, s1, u.seed, &tCur, &rCur);

                let res = raySegClosest(ro, rd, pPrev, pCur);
                if (res.x < bestD) {
                    bestD = res.x;
                    bestTSeg = res.y;
                    bestS = mix(s1 - 0.125, s1, res.z);
                    bestTDir = normalize(mix(tPrev, tCur, res.z));
                    bestRad = mix(rPrev, rCur, res.z);
                }
                pPrev = pCur;
                tPrev = tCur;
                rPrev = rCur;
            }

            if (bestTSeg < tSeed) {
                let pxW = bestTSeg * pxScale;
                let cov = fibreCoverage(bestD, bestRad, pxW);
                if (cov > 0.004) {
                    let pF = ro + rd * bestTSeg;
                    let crownAO = mix(0.28, 1.0, smoothstep(0.0, 0.26, bestS));
                    let shKey = seedShadow(pF, rig.keyDir) * crownAO;
                    let shRim = seedShadow(pF, rig.rimDir) * mix(0.45, 1.0, smoothstep(0.0, 0.18, bestS));

                    let fCol = shadeFilamentLight(pF, bestTDir, V, rig.keyDir, rig.keyCol, shKey)
                              + shadeFilamentLight(pF, bestTDir, V, rig.fillDir, rig.fillCol, crownAO)
                              + shadeFilamentLight(pF, bestTDir, V, rig.rimDir, rig.rimCol, shRim);

                    let w = cov * (1.0 - accumAlpha);
                    accumCol = accumCol + fCol * w;
                    accumAlpha = clamp(accumAlpha + w, 0.0, 1.0);

                    if (bestTSeg < bestT && cov > 0.18) {
                        bestT = bestTSeg;
                        bestTan = bestTDir;
                        bestId = 0.28 + 0.72 * hash11(f32(i) * 3.17 + 1.0);
                    }
                }
            }
        }
    }

    var col = seedCol * (1.0 - accumAlpha) + accumCol;
    col = col * select(1.0, u.exposure, u.exposure > 0.05);
    col = acesToneMap(max(col, vec3f(0.0)));
    col = pow(col, vec3f(1.0 / 2.2));
    return finish(col);
}
