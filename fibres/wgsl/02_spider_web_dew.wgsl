// Spider web with dew
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-fibres-lib-02-spider-web-dew
// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Ported from fibres/lib/02_spider_web_dew.glsl. Reference camera and hero
// light values come from fibres/README.md; the Uniforms block supplies
// grayscale and macro modes.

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
const NUM_SPOKES: i32 = 14;
const NUM_RINGS: i32 = 9;
const HUB_XY: vec2f = vec2f(-0.04, 0.04);

fn gmod(x: f32, y: f32) -> f32 { return x - y * floor(x / y); }

fn hash11(p0: f32) -> f32 {
    var p = fract(p0 * 0.1031);
    p = p * (p + 33.33);
    p = p * (p + p);
    return fract(p);
}

fn webSurfaceZ(xy: vec2f) -> f32 {
    let d = xy - HUB_XY;
    let r2 = dot(d, d);
    return -0.09 * r2 + 0.035 * d.x * d.y;
}

fn spokeAngle(idx: i32, seed: f32) -> f32 {
    let i = ((idx % NUM_SPOKES) + NUM_SPOKES) % NUM_SPOKES;
    let base = (f32(i) / f32(NUM_SPOKES)) * TAU;
    let jitter = (hash11(f32(i) * 5.71 + seed * 13.3 + 2.1) - 0.5) * 0.11;
    return base + jitter;
}

fn ringRadius(k: i32, seed: f32) -> f32 {
    let fk = f32(k) / f32(NUM_RINGS - 1);
    let r = mix(0.14, 1.02, pow(fk, 1.18));
    return r + (hash11(f32(k) * 7.13 + seed * 9.7) - 0.5) * 0.015;
}

fn spokePoint(idx: i32, r: f32, seed: f32) -> vec3f {
    let a = spokeAngle(idx, seed);
    let xy = HUB_XY + vec2f(cos(a), sin(a)) * r;
    return vec3f(xy, webSurfaceZ(xy));
}

fn catenaryPoint(sec: i32, k: i32, uu: f32, seed: f32, tanDir: ptr<function, vec3f>) -> vec3f {
    let r0 = ringRadius(k, seed);
    let r1 = mix(r0, ringRadius(min(k + 1, NUM_RINGS - 1), seed), 0.14);
    let a = spokePoint(sec, r0, seed);
    let b = spokePoint(sec + 1, r1, seed);
    var p = mix(a, b, uu);
    var dp = b - a;

    let span = length(b - a);
    let sagAmt = span * (0.15 + 0.05 * hash11(f32(sec * 17 + k) + seed * 5.1));
    let sag = 4.0 * uu * (1.0 - uu) * sagAmt;
    let dsag = 4.0 * (1.0 - 2.0 * uu) * sagAmt;

    p = vec3f(p.x, p.y - sag, p.z);
    dp = vec3f(dp.x, dp.y - dsag, dp.z);
    *tanDir = normalize(dp + vec3f(1e-6));
    return p;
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

fn silkCoverage(dist: f32, rad: f32, pxWorld: f32) -> f32 {
    let halfW = max(rad, 0.55 * pxWorld);
    let edge = smoothstep(halfW + 0.65 * pxWorld, halfW - 0.65 * pxWorld, dist);
    let thin = clamp((2.0 * rad) / max(pxWorld, 1e-5), 0.0, 1.0);
    return edge * pow(thin, 0.75);
}

fn intersectDroplet(
    ro: vec3f,
    rd: vec3f,
    c: vec3f,
    axis: vec3f,
    rEq: f32,
    rAx: f32,
    tHit: ptr<function, f32>,
    nHit: ptr<function, vec3f>,
) -> bool {
    let oc = ro - c;
    let uu = axis;
    let v = normalize(select(cross(uu, vec3f(1.0, 0.0, 0.0)), cross(uu, vec3f(0.0, 1.0, 0.0)), abs(uu.y) < 0.9));
    let w = cross(uu, v);

    let oL = vec3f(dot(oc, uu) / rAx, dot(oc, v) / rEq, dot(oc, w) / rEq);
    let dL = vec3f(dot(rd, uu) / rAx, dot(rd, v) / rEq, dot(rd, w) / rEq);

    let A = dot(dL, dL);
    let B = dot(oL, dL);
    let C = dot(oL, oL) - 1.0;
    let disc = B * B - A * C;
    if (disc < 0.0) { return false; }
    let t = (-B - sqrt(disc)) / A;
    if (t < 0.01) { return false; }

    *tHit = t;
    let pL = oL + dL * t;
    let nL = vec3f(pL.x / rAx, pL.y / rEq, pL.z / rEq);
    *nHit = normalize(uu * nL.x + v * nL.y + w * nL.z);
    return true;
}

fn sampleBackdrop(rd: vec3f) -> vec3f {
    let p = rd.xy / max(abs(rd.z) + 0.35, 0.35);
    var base = mix(vec3f(0.010, 0.017, 0.019), vec3f(0.026, 0.040, 0.036), clamp(rd.y * 0.8 + 0.5, 0.0, 1.0));
    for (var i: i32 = 0; i < 9; i = i + 1) {
        let fi = f32(i);
        let c = vec2f(hash11(fi * 3.7 + 1.2) * 2.2 - 1.1, hash11(fi * 7.3 + 4.5) * 1.4 - 0.65);
        let r = 0.14 + 0.22 * hash11(fi * 11.1);
        let d = length(p - c);
        let bokeh = smoothstep(r, r * 0.25, d) * (0.045 + 0.04 * hash11(fi * 2.3));
        let bCol = mix(vec3f(0.22, 0.38, 0.30), vec3f(0.45, 0.38, 0.20), hash11(fi * 5.9));
        base = base + bCol * bokeh;
    }
    return base;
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
    let accent = clamp(u.internal_light, 0.0, 2.0);

    var preset = u.light_preset;
    if (preset == 0 && u.light_mode == 2) { preset = 2; }
    if (preset == 0 && u.light_mode == 3) { preset = 3; }

    if (preset == 1) {
        rig.keyDir = normalize(vec3f(0.40, 0.55, 0.73));
        rig.keyCol = vec3f(1.00, 0.96, 0.90) * 3.4 * mKey;
        rig.fillDir = normalize(vec3f(-0.65, 0.30, 0.60));
        rig.fillCol = vec3f(0.45, 0.62, 0.85) * 0.45 * mFill;
        rig.rimDir = normalize(vec3f(0.0, 0.2, -1.0));
        rig.rimCol = vec3f(0.0);
    } else if (preset == 2) {
        rig.keyDir = normalize(vec3f(0.95, 0.22, 0.20));
        rig.keyCol = vec3f(1.00, 0.90, 0.75) * 3.8 * mKey;
        rig.fillDir = normalize(vec3f(-0.55, 0.35, 0.55));
        rig.fillCol = vec3f(0.38, 0.55, 0.78) * 0.28 * mFill;
        rig.rimDir = normalize(vec3f(-0.85, 0.15, -0.45));
        rig.rimCol = vec3f(0.82, 0.92, 1.00) * 0.45 * mRim;
    } else if (preset == 3) {
        rig.keyDir = normalize(vec3f(-0.22, 0.32, -0.92));
        rig.keyCol = vec3f(1.00, 0.94, 0.82) * (3.4 + 1.2 * accent) * mKey;
        rig.fillDir = normalize(vec3f(0.30, 0.40, 0.85));
        rig.fillCol = vec3f(0.45, 0.60, 0.82) * 0.28 * mFill;
        rig.rimDir = normalize(vec3f(0.38, 0.28, -0.88));
        rig.rimCol = vec3f(0.90, 0.96, 1.00) * (1.4 + 0.7 * accent) * mRim;
    } else {
        rig.keyDir = normalize(vec3f(0.55, 0.48, 0.68));
        rig.keyCol = vec3f(1.00, 0.93, 0.82) * 3.4 * mKey;
        rig.fillDir = normalize(vec3f(-0.68, 0.32, 0.58));
        rig.fillCol = vec3f(0.42, 0.62, 0.86) * 0.40 * mFill;
        rig.rimDir = normalize(vec3f(-0.35, 0.38, -0.85));
        rig.rimCol = vec3f(0.94, 0.97, 1.00) * (2.4 + 1.0 * accent) * mRim;
    }
    return rig;
}

fn gaussLobe(x: f32, b: f32) -> f32 {
    return exp(-0.5 * x * x / (b * b)) / (b * 2.5066283);
}

fn shadeSilkLight(T: vec3f, V: vec3f, L: vec3f, lCol: vec3f, isRadial: bool) -> vec3f {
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
    let cd = max(cos(td), 0.25);
    let cI = sqrt(max(1.0 - sI * sI, 0.0));
    let norm = cI / (cd * cd);

    let F = 0.048 + 0.952 * pow(1.0 - cd * chalf, 5.0);
    let beta = select(0.115, 0.085, isRadial);
    let silkTint = select(vec3f(0.96, 0.95, 0.91), vec3f(0.95, 0.97, 1.00), isRadial);

    let R = vec3f(F * 0.38 * chalf * gaussLobe(th, beta)) * norm;
    let TT = (1.0 - F) * (1.0 - F) * silkTint * 0.48 * (exp(-6.0 * chalf * chalf) + pow(shalf, 12.0)) * gaussLobe(th, 0.7 * beta + 0.025) * norm;
    let diff = silkTint * 0.06 * cI;
    return (R + TT + diff) * lCol;
}

fn shadeSilk(T: vec3f, V: vec3f, rig: LightRig, isRadial: bool) -> vec3f {
    return shadeSilkLight(T, V, rig.keyDir, rig.keyCol, isRadial)
         + shadeSilkLight(T, V, rig.fillDir, rig.fillCol, isRadial)
         + shadeSilkLight(T, V, rig.rimDir, rig.rimCol, isRadial);
}

fn refractDir(I: vec3f, N: vec3f, eta: f32) -> vec3f {
    let d = dot(N, I);
    let k = 1.0 - eta * eta * (1.0 - d * d);
    if (k < 0.0) { return vec3f(0.0); }
    return eta * I - (eta * d + sqrt(k)) * N;
}

fn shadeDroplet(p: vec3f, N: vec3f, V: vec3f, rig: LightRig) -> vec3f {
    let nv = max(dot(N, V), 0.001);
    let F = 0.02 + 0.98 * pow(1.0 - nv, 5.0);

    let rIn = refractDir(-V, N, 1.0 / 1.333);
    let rOut = normalize(mix(-V, -N, 0.85) + rIn * 0.35);
    var refrBg = sampleBackdrop(rOut) * vec3f(0.84, 0.96, 1.00) * 1.10;
    let limbDark = smoothstep(0.02, 0.45, nv);
    refrBg = refrBg * mix(0.25, 1.0, limbDark);
    let reflBg = sampleBackdrop(reflect(-V, N)) * 1.35;

    var col = mix(refrBg, reflBg, F);

    for (var i: i32 = 0; i < 3; i = i + 1) {
        var L = rig.keyDir;
        var lc = rig.keyCol;
        if (i == 1) { L = rig.fillDir; lc = rig.fillCol; }
        if (i == 2) { L = rig.rimDir; lc = rig.rimCol; }
        if (dot(lc, lc) < 1e-6) { continue; }

        let H = normalize(L + V);
        let nh = max(dot(N, H), 0.0);
        let spec = pow(nh, 420.0) * 5.2 + pow(nh, 55.0) * 0.07;

        let backFace = max(dot(N, -L), 0.0);
        let rimMask = pow(1.0 - nv, 2.2);
        let fwd = pow(max(dot(-V, L), 0.0), 1.8) * 0.85 + 0.15;
        let caustic = pow(backFace, 6.8) * (0.22 + 1.65 * rimMask) * fwd;

        let causticCol = vec3f(1.06, 1.00, 0.90) * caustic * 0.88;
        col = col + (vec3f(spec) * (0.35 + 0.65 * F) + causticCol * (1.0 - F)) * lc;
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
    let bg = sampleBackdrop(rd);

    var tPlane = (0.0 - ro.z) / (select(1e-4, rd.z, abs(rd.z) > 1e-4));
    var pApprox = ro + rd * clamp(tPlane, 0.1, 8.0);
    for (var it: i32 = 0; it < 2; it = it + 1) {
        let fz = pApprox.z - webSurfaceZ(pApprox.xy);
        tPlane = tPlane - fz / select(1e-3, rd.z, abs(rd.z) > 1e-3);
        pApprox = ro + rd * clamp(tPlane, 0.1, 8.0);
    }

    let rel = pApprox.xy - HUB_XY;
    let rApprox = length(rel);
    let angApprox = gmod(atan2(rel.y, rel.x) + TAU, TAU);

    let secEst = i32(floor(angApprox / TAU * f32(NUM_SPOKES)));
    let kEstF = pow(clamp((rApprox - 0.14) / 0.88, 0.0, 1.0), 1.0 / 1.18) * f32(NUM_RINGS - 1);
    let kEst = i32(floor(kEstF + 0.5));

    let V = -rd;
    var silkAccum = vec3f(0.0);
    var silkAlpha = 0.0;
    var bestT = 1e5;
    var bestTan = vec3f(0.0);
    var bestId = 0.0;

    if (tPlane > 0.05 && rApprox < 1.35) {
        for (var ds: i32 = -1; ds <= 1; ds = ds + 1) {
            let sIdx = ((secEst + ds) % NUM_SPOKES + NUM_SPOKES) % NUM_SPOKES;
            let p0 = spokePoint(sIdx, 0.0, u.seed);
            let p1 = spokePoint(sIdx, 0.58, u.seed);
            let p2 = spokePoint(sIdx, 1.18, u.seed);

            let rA = raySegClosest(ro, rd, p0, p1);
            let rB = raySegClosest(ro, rd, p1, p2);
            let rBest = select(rB, rA, rA.x < rB.x);
            let tDir = select(normalize(p2 - p1), normalize(p1 - p0), rA.x < rB.x);

            let rad = 0.0014;
            let cov = silkCoverage(rBest.x, rad, rBest.y * pxScale);
            if (cov > 0.004) {
                let sc = shadeSilk(tDir, V, rig, true);
                silkAccum = silkAccum + sc * cov * (1.0 - silkAlpha);
                silkAlpha = clamp(silkAlpha + cov * (1.0 - silkAlpha), 0.0, 1.0);
                if (rBest.y < bestT && cov > 0.15) {
                    bestT = rBest.y;
                    bestTan = tDir;
                    bestId = 0.18;
                }
            }
        }

        var bestDropT = 1e5;
        var bestDropN = vec3f(0.0);
        var bestDropP = vec3f(0.0);
        var hitDrop = false;

        for (var dk: i32 = -1; dk <= 1; dk = dk + 1) {
            let k = kEst + dk;
            if (k < 0 || k >= NUM_RINGS) { continue; }
            for (var ds: i32 = -1; ds <= 1; ds = ds + 1) {
                let sec = ((secEst + ds) % NUM_SPOKES + NUM_SPOKES) % NUM_SPOKES;

                var sBest = vec3f(1e5, 1e5, 0.0);
                var sTan = vec3f(1.0, 0.0, 0.0);
                var tPrev = vec3f(0.0);
                var cPrev = catenaryPoint(sec, k, 0.0, u.seed, &tPrev);
                for (var sg: i32 = 1; sg <= 6; sg = sg + 1) {
                    let u1 = f32(sg) / 6.0;
                    var tCur = vec3f(0.0);
                    let cCur = catenaryPoint(sec, k, u1, u.seed, &tCur);
                    let res = raySegClosest(ro, rd, cPrev, cCur);
                    if (res.x < sBest.x) {
                        sBest = res;
                        sTan = normalize(mix(tPrev, tCur, res.z));
                    }
                    cPrev = cCur;
                    tPrev = tCur;
                }

                let rad = 0.00095;
                let cov = silkCoverage(sBest.x, rad, sBest.y * pxScale);
                if (cov > 0.004) {
                    let sc = shadeSilk(sTan, V, rig, false);
                    silkAccum = silkAccum + sc * cov * (1.0 - silkAlpha);
                    silkAlpha = clamp(silkAlpha + cov * (1.0 - silkAlpha), 0.0, 1.0);
                    if (sBest.y < bestT && cov > 0.15) {
                        bestT = sBest.y;
                        bestTan = sTan;
                        bestId = 0.45;
                    }
                }

                for (var b: i32 = 0; b < 3; b = b + 1) {
                    let hKey = f32(sec * 31 + k * 7 + b * 3) + u.seed * 11.7;
                    if (hash11(hKey + 0.5) > 0.62) { continue; }
                    let uDrop = clamp((f32(b) + 0.5) / 3.0 + (hash11(hKey + 3.1) - 0.5) * 0.24, 0.08, 0.92);
                    var dTan = vec3f(0.0);
                    var dPos = catenaryPoint(sec, k, uDrop, u.seed, &dTan);
                    let sizeRnd = hash11(hKey + 9.3);
                    let rEq = mix(0.007, 0.025, pow(sizeRnd, 2.2)) * mix(0.65, 1.15, f32(k) / f32(NUM_RINGS));
                    dPos = vec3f(dPos.x, dPos.y - rEq * 0.20, dPos.z);
                    let rAx = rEq * 1.18;

                    var tD = 0.0;
                    var nD = vec3f(0.0);
                    if (intersectDroplet(ro, rd, dPos, dTan, rEq, rAx, &tD, &nD)) {
                        if (tD < bestDropT) {
                            bestDropT = tD;
                            bestDropN = nD;
                            bestDropP = ro + rd * tD;
                            hitDrop = true;
                        }
                    }
                }
            }
        }

        if (rApprox < 0.16) {
            let hubCenter = vec3f(HUB_XY, webSurfaceZ(HUB_XY));
            var tH = 0.0;
            var nH = vec3f(0.0);
            if (intersectDroplet(ro, rd, hubCenter, vec3f(0.0, 1.0, 0.0), 0.015, 0.015, &tH, &nH)) {
                if (tH < bestDropT) {
                    bestDropT = tH;
                    bestDropN = nH;
                    bestDropP = ro + rd * tH;
                    hitDrop = true;
                }
            }
        }

        var col = bg * (1.0 - silkAlpha) + silkAccum;
        if (hitDrop) {
            let dropCol = shadeDroplet(bestDropP, bestDropN, V, rig);
            let rimAA = smoothstep(0.0, 0.14, abs(dot(bestDropN, V)));
            col = mix(col, dropCol, mix(0.65, 1.0, rimAA));
        }

        col = col * select(1.0, u.exposure, u.exposure > 0.05);
        col = acesToneMap(max(col, vec3f(0.0)));
        col = pow(col, vec3f(1.0 / 2.2));
        return finish(col);
    }

    let finalBg = pow(acesToneMap(max(bg, vec3f(0.0))), vec3f(1.0 / 2.2));
    return finish(finalBg);
}
