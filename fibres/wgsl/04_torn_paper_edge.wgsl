// Torn paper edge
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-fibres-lib-04-torn-paper-edge
// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Ported from fibres/lib/04_torn_paper_edge.glsl. Reference camera and hero
// light values come from fibres/README.md.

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
const NUM_FIBRILS: i32 = 64;
const SEED: f32 = 0.0;
const INTERNAL: f32 = 0.50;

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

fn hash12(p: vec2f) -> f32 {
    var q = fract(vec3f(p.xyx) * 0.1031);
    q = q + vec3f(dot(q, q.yzx + 33.33));
    return fract((q.x + q.y) * q.z);
}

fn vnoise2(p: vec2f) -> f32 {
    let i = floor(p);
    var f = p - i;
    f = f * f * (3.0 - 2.0 * f);
    return mix(
        mix(hash12(i + vec2f(0.0, 0.0)), hash12(i + vec2f(1.0, 0.0)), f.x),
        mix(hash12(i + vec2f(0.0, 1.0)), hash12(i + vec2f(1.0, 1.0)), f.x),
        f.y
    );
}

fn fbm2(p0: vec2f) -> f32 {
    var s = 0.0;
    var a = 0.5;
    var p = p0;
    let rot = mat2x2f(0.8, -0.6, 0.6, 0.8);
    for (var i: i32 = 0; i < 4; i = i + 1) {
        s = s + a * vnoise2(p);
        p = rot * p * 2.05 + vec2f(5.7, 11.3);
        a = a * 0.5;
    }
    return s;
}

fn tearLineX(y: f32, seed: f32) -> f32 {
    let macroW = 0.08 * sin(y * 2.6 + seed * 1.7) + 0.05 * cos(y * 5.8 - seed);
    let jagged = (fbm2(vec2f(y * 6.5 + seed * 3.1, 1.7)) - 0.5) * 0.16;
    return 0.10 + macroW + jagged - y * 0.14;
}

fn sheetZ(xy: vec2f) -> f32 {
    let curl = 0.16 * xy.x * xy.x - 0.06 * xy.y * xy.y;
    let edgeLift = 0.05 * smoothstep(-0.2, 0.35, xy.x) * sin(xy.y * 2.4 + 0.5);
    return curl + edgeLift;
}

fn paperSDF(p: vec3f, bevelMask: ptr<function, f32>, localThick: ptr<function, f32>) -> f32 {
    let zMid = sheetZ(p.xy);
    let dz = p.z - zMid;

    let tx = tearLineX(p.y, SEED);
    let bevelWidth = 0.11 + 0.05 * fbm2(vec2f(p.y * 9.0 + SEED, 4.2));
    let dEdge = p.x - tx;

    let bevelT = clamp(-dEdge / bevelWidth, 0.0, 1.0);
    let fullHalfT = 0.022;
    let microFelt = (fbm2(p.xy * 36.0 + vec2f(SEED * 2.1)) - 0.5) * 0.0045;
    let fineFloc = (vnoise2(p.xy * 110.0) - 0.5) * 0.0018;
    let topH = fullHalfT * smoothstep(0.18, 0.95, bevelT) + microFelt + fineFloc;
    let botH = fullHalfT * smoothstep(0.0, 0.45, bevelT) + microFelt * 0.8;

    let dZ = max(dz - topH, -dz - botH);

    let dBounds = max(max(abs(p.y) - 0.78, -p.x - 1.05), dEdge);
    var d = max(dZ, dBounds);

    if (dEdge > 0.0 && dZ > 0.0) { d = length(vec2f(dEdge, dZ)); }

    *bevelMask = 1.0 - smoothstep(0.0, 0.92, bevelT);
    *localThick = clamp((topH + botH) / (2.0 * fullHalfT), 0.02, 1.0);
    return d * 0.85;
}

fn paperSDFOnly(p: vec3f) -> f32 {
    var bm = 0.0;
    var lt = 0.0;
    return paperSDF(p, &bm, &lt);
}

fn paperNormal(p: vec3f) -> vec3f {
    let e = vec2f(0.0018, -0.0018);
    return normalize(
        e.xyy * paperSDFOnly(p + e.xyy) +
        e.yyx * paperSDFOnly(p + e.yyx) +
        e.yxy * paperSDFOnly(p + e.yxy) +
        e.xxx * paperSDFOnly(p + e.xxx)
    );
}

fn evalFibril(
    id: i32,
    s: f32,
    seed: f32,
    tanDir: ptr<function, vec3f>,
    rad: ptr<function, f32>,
) -> vec3f {
    let fid = f32(id);
    let r1 = hash31(fid * 2.13 + seed * 17.3 + 1.5);
    let r2 = hash31(fid * 4.71 + seed * 9.1 + 5.2);

    let y0 = mix(-0.74, 0.74, (fid + 0.5 + (r1.x - 0.5) * 0.7) / f32(NUM_FIBRILS));
    let tx = tearLineX(y0, seed);
    let x0 = tx - mix(0.012, 0.055, r1.y);
    let z0 = sheetZ(vec2f(x0, y0)) + (r1.z - 0.5) * 0.014;
    let p0 = vec3f(x0, y0, z0);

    let len = mix(0.075, 0.23, pow(r2.x, 1.35));
    let angY = (r2.y - 0.5) * 1.15;
    let angZ = (r2.z - 0.5) * 0.65;
    let dir = normalize(vec3f(cos(angY), sin(angY), angZ));

    let p1 = p0 + dir * (len * 0.52) + vec3f(0.0, (r1.z - 0.5) * 0.045, (r2.y - 0.5) * 0.03);
    let p2 = p0 + dir * len + vec3f(0.0, (r1.x - 0.5) * 0.09, (r1.y - 0.5) * 0.06);

    let om = 1.0 - s;
    let pos = om * om * p0 + 2.0 * om * s * p1 + s * s * p2;
    let dpos = 2.0 * om * (p1 - p0) + 2.0 * s * (p2 - p1);
    *tanDir = normalize(dpos + vec3f(1e-6));

    let rBase = mix(0.0018, 0.0042, r1.y);
    *rad = rBase * mix(1.0, 0.28, pow(s, 0.75));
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
    let mKey = 1.0;
    let mFill = 1.0;
    let mRim = 1.0;
    let transBoost = clamp(INTERNAL, 0.0, 2.0);

    var preset = 0;
    if (u.light_mode == 2) { preset = 2; }
    if (u.light_mode == 3) { preset = 3; }

    if (preset == 1) {
        rig.keyDir = normalize(vec3f(-0.35, 0.45, 0.82));
        rig.keyCol = vec3f(1.00, 0.96, 0.90) * 3.1 * mKey;
        rig.fillDir = normalize(vec3f(0.65, 0.25, 0.65));
        rig.fillCol = vec3f(0.58, 0.66, 0.82) * 0.45 * mFill;
        rig.rimDir = normalize(vec3f(0.0, 0.1, -1.0));
        rig.rimCol = vec3f(0.0);
    } else if (preset == 2) {
        rig.keyDir = normalize(vec3f(0.96, 0.18, 0.20));
        rig.keyCol = vec3f(1.00, 0.91, 0.78) * 3.6 * mKey;
        rig.fillDir = normalize(vec3f(-0.60, 0.35, 0.50));
        rig.fillCol = vec3f(0.45, 0.56, 0.76) * 0.25 * mFill;
        rig.rimDir = normalize(vec3f(0.45, -0.15, -0.88));
        rig.rimCol = vec3f(1.00, 0.88, 0.70) * 0.75 * mRim;
    } else if (preset == 3) {
        rig.keyDir = normalize(vec3f(0.18, 0.20, -0.96));
        rig.keyCol = vec3f(1.00, 0.92, 0.76) * (3.4 + 1.2 * transBoost) * mKey;
        rig.fillDir = normalize(vec3f(-0.35, 0.40, 0.85));
        rig.fillCol = vec3f(0.44, 0.54, 0.72) * 0.24 * mFill;
        rig.rimDir = normalize(vec3f(0.52, 0.15, -0.84));
        rig.rimCol = vec3f(1.00, 0.88, 0.66) * (1.4 + 0.8 * transBoost) * mRim;
    } else {
        rig.keyDir = normalize(vec3f(0.76, 0.44, 0.48));
        rig.keyCol = vec3f(1.00, 0.94, 0.85) * 2.9 * mKey;
        rig.fillDir = normalize(vec3f(-0.70, 0.32, 0.55));
        rig.fillCol = vec3f(0.48, 0.58, 0.78) * 0.36 * mFill;
        rig.rimDir = normalize(vec3f(0.32, 0.18, -0.93));
        rig.rimCol = vec3f(1.00, 0.88, 0.68) * (2.2 + 1.1 * transBoost) * mRim;
    }
    return rig;
}

fn paperShadow(p: vec3f, L: vec3f) -> f32 {
    var t = 0.008;
    var res = 1.0;
    for (var i: i32 = 0; i < 18; i = i + 1) {
        let d = paperSDFOnly(p + L * t);
        if (d < 0.0006) { return 0.08; }
        res = min(res, 12.0 * d / t);
        t = t + clamp(d, 0.008, 0.08);
        if (t > 0.65) { break; }
    }
    return clamp(res, 0.08, 1.0);
}

fn shadePaper(p: vec3f, N: vec3f, V: vec3f, bevelMask: f32, localThick: f32, rig: LightRig) -> vec3f {
    let floc = fbm2(p.xy * 18.0 + vec2f(SEED));
    let fine = vnoise2(p.xy * 95.0);
    let sheetAlb = mix(vec3f(0.76, 0.72, 0.64), vec3f(0.85, 0.81, 0.73), floc * 0.7 + fine * 0.3);
    let albedo = mix(sheetAlb, vec3f(0.89, 0.85, 0.77), bevelMask * 0.55);

    let ao = mix(0.74, 1.0, smoothstep(0.0, 0.35, localThick));

    var col = vec3f(0.0);
    for (var i: i32 = 0; i < 3; i = i + 1) {
        var L = rig.keyDir;
        var lc = rig.keyCol;
        if (i == 1) { L = rig.fillDir; lc = rig.fillCol; }
        if (i == 2) { L = rig.rimDir; lc = rig.rimCol; }
        if (dot(lc, lc) < 1e-6) { continue; }

        let sh = select(1.0, paperShadow(p + N * 0.004, L), i == 0);
        let nl = max(dot(N, L), 0.0);
        let wrapNL = clamp((dot(N, L) + 0.08) / 1.08, 0.0, 1.0);
        let diff = albedo * (mix(nl, wrapNL, 0.25) / PI) * sh * ao;

        let H = normalize(L + V);
        let spec = pow(max(dot(N, H), 0.0), 10.0) * 0.035 * nl * sh;

        let backNL = max(dot(-N, L), 0.0);
        let fwd = pow(max(dot(-V, L), 0.0), 2.2) * 0.75 + 0.25;
        let transAtten = exp(-vec3f(1.1, 1.55, 2.35) * (localThick * 2.4));
        let trans = transAtten * (0.25 + 0.75 * backNL) * fwd * (0.45 + 0.95 * bevelMask) * 0.65;

        col = col + (diff + vec3f(spec) + trans) * lc;
    }
    return col;
}

fn shadeFibril(T: vec3f, V: vec3f, rig: LightRig, s: f32) -> vec3f {
    var col = vec3f(0.0);
    let celAlb = vec3f(0.90, 0.86, 0.78);
    let rootAO = mix(0.55, 1.0, smoothstep(0.0, 0.28, s));
    for (var i: i32 = 0; i < 3; i = i + 1) {
        var L = rig.keyDir;
        var lc = rig.keyCol;
        if (i == 1) { L = rig.fillDir; lc = rig.fillCol; }
        if (i == 2) { L = rig.rimDir; lc = rig.rimCol; }
        if (dot(lc, lc) < 1e-6) { continue; }
        let sI = clamp(dot(L, T), -1.0, 1.0);
        let cI = sqrt(max(1.0 - sI * sI, 0.0));
        let H = normalize(L + V);
        let sinTH = sqrt(max(1.0 - dot(T, H) * dot(T, H), 0.0));
        let diff = cI * 0.28 * rootAO;
        let spec = pow(sinTH, 18.0) * 0.12 * cI;
        let trans = pow(max(dot(-V, L), 0.0), 2.5) * 0.52 * cI;
        col = col + (celAlb * (diff + trans) + vec3f(spec)) * lc;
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

    let ro = vec3f(0.10, 0.42, 2.25);
    let fw = normalize(vec3f(0, 0, 0) - ro);
    let rt = normalize(cross(fw, vec3f(0.0, 1.0, 0.0)));
    let up = cross(rt, fw);
    let fovRad = (34.0 * PI) / 180.0;
    let fLen = 0.5 / tan(0.5 * fovRad);
    let rd = normalize(fw * fLen + rt * uv.x + up * uv.y);
    let pxScale = (2.0 * tan(0.5 * fovRad)) / max(u.res.y, 1.0);

    let rig = getLightRig();
    let V = -rd;

    let bg = mix(vec3f(0.018, 0.019, 0.023), vec3f(0.034, 0.036, 0.042), clamp(uv.y + 0.5, 0.0, 1.0));

    var tPaper = 1e5;
    var paperCol = bg;
    var paperN = vec3f(0.0);
    var paperThick = 0.0;
    var paperBevel = 0.0;
    var hitPaper = false;
    {
        let bc = vec3f(-0.35, 0.0, 0.05);
        let oc = ro - bc;
        let bb = dot(oc, rd);
        let cc = dot(oc, oc) - 1.25 * 1.25;
        let disc = bb * bb - cc;
        if (disc > 0.0) {
            var t = max(0.05, -bb - sqrt(disc));
            let tMax = -bb + sqrt(disc);
            for (var i: i32 = 0; i < 84; i = i + 1) {
                let p = ro + rd * t;
                let d = paperSDFOnly(p);
                if (d < 0.0005) {
                    tPaper = t;
                    hitPaper = true;
                    break;
                }
                t = t + clamp(d, 0.001, 0.08);
                if (t > tMax) { break; }
            }
        }
    }
    if (hitPaper) {
        let pHit = ro + rd * tPaper;
        paperSDF(pHit, &paperBevel, &paperThick);
        paperN = paperNormal(pHit);
        paperCol = shadePaper(pHit, paperN, V, paperBevel, paperThick, rig);
    }

    var fibAccum = vec3f(0.0);
    var fibAlpha = 0.0;
    var bestT = tPaper;
    var bestTan = paperN;
    var bestId = select(0.0, mix(0.18, 0.42, paperBevel), hitPaper);

    let tearCenter = vec3f(0.12, 0.0, 0.02);
    let ocF = ro - tearCenter;
    let bF = dot(ocF, rd);
    let cF = dot(ocF, ocF) - 0.92 * 0.92;
    if (bF * bF - cF > 0.0) {
        for (var i: i32 = 0; i < NUM_FIBRILS; i = i + 1) {
            var tPrev = vec3f(0.0);
            var rPrev = 0.0;
            var pPrev = evalFibril(i, 0.0, SEED, &tPrev, &rPrev);
            var bestD = 1e5;
            var bestTS = 1e5;
            var bestS = 0.0;
            var bestR = rPrev;
            var bestTD = tPrev;
            for (var seg: i32 = 1; seg <= 4; seg = seg + 1) {
                let s1 = f32(seg) * 0.25;
                var tCur = vec3f(0.0);
                var rCur = 0.0;
                let pCur = evalFibril(i, s1, SEED, &tCur, &rCur);
                let res = raySegClosest(ro, rd, pPrev, pCur);
                if (res.x < bestD) {
                    bestD = res.x;
                    bestTS = res.y;
                    bestS = mix(s1 - 0.25, s1, res.z);
                    bestTD = normalize(mix(tPrev, tCur, res.z));
                    bestR = mix(rPrev, rCur, res.z);
                }
                pPrev = pCur;
                tPrev = tCur;
                rPrev = rCur;
            }
            if (bestTS < tPaper + 0.008) {
                let pxW = bestTS * pxScale;
                let halfW = max(bestR, 0.55 * pxW);
                let cov = smoothstep(halfW + 0.65 * pxW, halfW - 0.65 * pxW, bestD)
                        * pow(clamp(2.0 * bestR / max(pxW, 1e-5), 0.0, 1.0), 0.78);
                if (cov > 0.005) {
                    let fcol = shadeFibril(bestTD, V, rig, bestS);
                    let w = cov * (1.0 - fibAlpha);
                    fibAccum = fibAccum + fcol * w;
                    fibAlpha = clamp(fibAlpha + w, 0.0, 1.0);
                    if (bestTS < bestT && cov > 0.18) {
                        bestT = bestTS;
                        bestTan = bestTD;
                        bestId = 0.65 + 0.30 * hash11(f32(i) * 2.71);
                    }
                }
            }
        }
    }

    var col = paperCol * (1.0 - fibAlpha) + fibAccum;
    col = acesToneMap(max(col, vec3f(0.0)));
    col = pow(col, vec3f(1.0 / 2.2));
    return finish(col);
}
