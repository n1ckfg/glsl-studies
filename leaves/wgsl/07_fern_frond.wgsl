// Fern frond
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-leaves-lib-07-fern-frond
// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Ported from leaves/lib/07_fern_frond.glsl. The optional wind rig is left at
// its still default; the standard Uniforms block supplies grayscale/macro.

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

fn hash11(p0: f32) -> f32 {
    var p = fract(p0 * 0.1031);
    p = p * (p + 33.33);
    p = p * (p + p);
    return fract(p);
}

fn hash21(p: vec2f) -> f32 {
    var p3: vec3f = fract(vec3f(p.xyx) * 0.1031);
    p3 = p3 + vec3f(dot(p3, p3.yzx + 33.33));
    return fract((p3.x + p3.y) * p3.z);
}

fn vnoise(p: vec2f) -> f32 {
    let i = floor(p);
    var f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(
        mix(hash21(i), hash21(i + vec2f(1.0, 0.0)), f.x),
        mix(hash21(i + vec2f(0.0, 1.0)), hash21(i + vec2f(1.0, 1.0)), f.x),
        f.y
    );
}

fn smin(a: f32, b: f32, k: f32) -> f32 {
    let h = max(k - abs(a - b), 0.0) / k;
    return min(a, b) - h * h * k * 0.25;
}

fn safeDir(rd: vec3f) -> vec3f {
    return 1.0 / (rd + select(vec3f(0.0), vec3f(1.0), abs(rd) < vec3f(1e-7)) * 1e-7);
}

fn boxIntersect(ro: vec3f, rd: vec3f, bmin: vec3f, bmax: vec3f) -> vec2f {
    let inv = safeDir(rd);
    let t0 = (bmin - ro) * inv;
    let t1 = (bmax - ro) * inv;
    let tsm = min(t0, t1);
    let tbg = max(t0, t1);
    return vec2f(max(max(tsm.x, tsm.y), tsm.z), min(min(tbg.x, tbg.y), tbg.z));
}

fn rachisX(z: f32) -> f32 {
    let uu = clamp((z + 0.95) / 1.91, 0.0, 1.0);
    return 0.055 * sin(uu * PI * 1.15 - 0.35);
}

fn rachisY(z: f32) -> f32 {
    let uu = clamp((z + 0.95) / 1.91, 0.0, 1.0);
    return 0.16 * sin(uu * PI * 0.86) - 0.12 * uu * uu * uu;
}

fn evalPinnaSide(
    p: vec3f,
    sideSign: f32,
    dPinnae: ptr<function, f32>,
    bestVein: ptr<function, f32>,
    bestThick: ptr<function, f32>,
    bestSideY: ptr<function, f32>,
    bestU: ptr<function, f32>,
) {
    let Z0 = -0.58;
    let Z1 = 0.90;
    let PITCH = 0.098;
    let stagger = select(0.48 * PITCH, 0.0, sideSign > 0.0);

    let sweepEstimate = mix(0.24, 0.62, clamp((p.z - Z0) / (Z1 - Z0), 0.0, 1.0));
    let baseZ = p.z - max(sideSign * (p.x - rachisX(p.z)), 0.0) * tan(sweepEstimate);
    let kCenter = clamp(floor((baseZ - Z0 - stagger) / PITCH + 0.5), 0.0, 15.0);

    for (var dk: i32 = -1; dk <= 1; dk = dk + 1) {
        let k = kCenter + f32(dk);
        let zAttach = Z0 + stagger + k * PITCH;
        if (zAttach < Z0 - 0.02 || zAttach > Z1 + 0.02) { continue; }

        let uFrond = clamp((zAttach - Z0) / (Z1 - Z0), 0.0, 1.0);
        let lenEnv = sin(pow(uFrond, 0.62) * PI) * mix(0.68, 1.0, smoothstep(0.0, 0.18, uFrond));
        let jLen = 1.0 + (hash11(k * 13.7 + sideSign * 7.1) - 0.5) * 0.09;
        let L = max(0.42 * lenEnv * jLen, 0.032);

        let sweep = mix(0.24, 0.62, uFrond) + (hash11(k * 23.1 + sideSign * 3.7) - 0.5) * 0.06;
        let cs = cos(sweep);
        let sn = sin(sweep);

        let origin = vec3f(rachisX(zAttach), rachisY(zAttach), zAttach);
        let d = p - origin;
        let sx = d.x * sideSign;
        let s = sx * cs + d.z * sn;
        var w = d.z * cs - sx * sn;

        w = w - 0.038 * (s / max(L, 0.05)) * (s / max(L, 0.05)) * L;

        let sNorm = clamp(s / L, 0.0, 1.0);
        let baseW = mix(0.034, 0.015, uFrond) * (1.0 - 0.84 * pow(sNorm, 1.15)) * smoothstep(-0.02, 0.08, sNorm);
        let nLobes = max(3.0, floor(L * 24.0));
        let lobePhase = sNorm * nLobes * PI;
        let pinnule = (0.5 + 0.5 * cos(lobePhase * 2.0)) * 0.34 * baseW * smoothstep(0.05, 0.18, sNorm) * smoothstep(-0.98, -0.78, -sNorm);
        let auricle = select(0.0, 0.010 * exp(-pow(abs(sNorm - 0.10) / 0.08, 2.0)) * (1.0 - 0.6 * uFrond), w > 0.0);
        let halfW = baseW + pinnule + auricle;

        let ds = max(-s - 0.008, s - L);
        let dw = abs(w) - halfW;
        var d2 = max(ds, dw);
        if (ds > 0.0 && dw > 0.0) { d2 = length(vec2f(ds, dw)); }
        d2 = d2 * 0.85;

        let pinY = 0.028 * sin(sNorm * PI * 0.85) - 0.022 * sNorm * sNorm * (L / 0.42);
        let costaW = mix(0.0055, 0.0014, sNorm);
        let costa = exp(-(w * w) / (costaW * costaW)) * smoothstep(-1.0, -0.9, -sNorm);
        let subV = exp(-pow(abs(sin(lobePhase)), 2.0) * 18.0) * smoothstep(0.003, 0.012, abs(w)) * 0.45;
        let vMask = max(costa, subV);
        let vH = costa * mix(0.0038, 0.0010, sNorm) + subV * 0.0010;

        let halfT = mix(0.0046, 0.0024, sNorm) + vH * 0.6;
        let dy = d.y - pinY;
        let ridge = vH * select(1.05, 0.35, dy >= 0.0);
        let dSlab = abs(dy) - (halfT + ridge);

        let box2 = vec2f(d2, dSlab);
        let dPin = (min(max(box2.x, box2.y), 0.0) + length(max(box2, vec2f(0.0))) - 0.0012) * 0.82;

        if (dPin < *dPinnae) {
            *dPinnae = dPin;
            *bestVein = vMask;
            *bestThick = halfT * 2.0;
            *bestSideY = sign(dy + 1e-6);
            *bestU = uFrond;
        }
    }
}

fn evalFernFrond(
    p: vec3f,
    dTotal: ptr<function, f32>,
    part: ptr<function, f32>,
    attr: ptr<function, vec4f>,
) {
    let zc = clamp(p.z, -0.94, 0.95);
    let uR = clamp((zc + 0.94) / 1.89, 0.0, 1.0);
    let cl = vec3f(rachisX(zc), rachisY(zc), zc);
    let rad = mix(0.017, 0.0032, pow(uR, 0.78));
    let dRachis = length(p - cl) - rad;

    var dPinnae = 1e5;
    var bestVein = 0.0;
    var bestThick = 0.007;
    var bestSideY = 1.0;
    var bestU = uR;

    evalPinnaSide(p, 1.0, &dPinnae, &bestVein, &bestThick, &bestSideY, &bestU);
    evalPinnaSide(p, -1.0, &dPinnae, &bestVein, &bestThick, &bestSideY, &bestU);

    *dTotal = smin(dRachis, dPinnae, 0.0085);
    *part = select(0.0, 1.0, dRachis < dPinnae);
    *attr = vec4f(bestVein, bestSideY, bestThick, bestU);
}

fn leafNormal(p: vec3f, eps: f32) -> vec3f {
    var d0 = 0.0;
    var d1 = 0.0;
    var d2 = 0.0;
    var d3 = 0.0;
    var pt = 0.0;
    var a = vec4f(0.0);
    let e = vec2f(eps, -eps);
    evalFernFrond(p + e.xyy, &d0, &pt, &a);
    evalFernFrond(p + e.yyx, &d1, &pt, &a);
    evalFernFrond(p + e.yxy, &d2, &pt, &a);
    evalFernFrond(p + e.xxx, &d3, &pt, &a);
    return normalize(e.xyy * d0 + e.yyx * d1 + e.yxy * d2 + e.xxx * d3);
}

fn softShadow(ro: vec3f, rd: vec3f, mint: f32, maxt: f32) -> f32 {
    var res = 1.0;
    var t = mint;
    var h = 0.0;
    var pt = 0.0;
    var a = vec4f(0.0);
    for (var i: i32 = 0; i < 18; i = i + 1) {
        evalFernFrond(ro + rd * t, &h, &pt, &a);
        if (h < 0.0005) { return 0.0; }
        res = min(res, 10.0 * h / t);
        t = t + clamp(h, 0.006, 0.07);
        if (t > maxt) { break; }
    }
    return clamp(res, 0.0, 1.0);
}

fn aces(x: vec3f) -> vec3f {
    let a = 2.51;
    let b = 0.03;
    let c = 2.43;
    let d = 0.59;
    let e = 0.14;
    return clamp((x * (a * x + b)) / (x * (c * x + d) + e), vec3f(0.0), vec3f(1.0));
}

struct Lighting {
    keyDir: vec3f,
    keyCol: vec3f,
    fillDir: vec3f,
    fillCol: vec3f,
    backDir: vec3f,
    backCol: vec3f,
    bgTop: vec3f,
    bgBot: vec3f,
};

fn getLighting() -> Lighting {
    var l: Lighting;
    l.bgTop = vec3f(0.095, 0.120, 0.105);
    l.bgBot = vec3f(0.036, 0.046, 0.040);
    var preset = 0;
    if (u.light_mode == 2) { preset = 2; }
    if (u.light_mode == 3) { preset = 1; }
    if (preset == 1) {
        l.keyDir = normalize(vec3f(-0.15, -0.65, -0.74));
        l.keyCol = vec3f(3.5, 3.25, 2.65);
        l.fillDir = normalize(vec3f(0.4, 0.8, 0.45));
        l.fillCol = vec3f(0.42, 0.52, 0.56);
        l.backDir = l.keyDir;
        l.backCol = l.keyCol * 1.25;
    } else if (preset == 2) {
        l.keyDir = normalize(vec3f(0.92, 0.24, 0.30));
        l.keyCol = vec3f(2.9, 2.7, 2.35);
        l.fillDir = normalize(vec3f(-0.6, 0.55, -0.55));
        l.fillCol = vec3f(0.32, 0.38, 0.44);
        l.backDir = normalize(vec3f(-0.7, -0.25, -0.65));
        l.backCol = vec3f(0.7, 0.65, 0.5);
    } else {
        l.keyDir = normalize(vec3f(0.55, 0.78, 0.30));
        l.keyCol = vec3f(2.55, 2.42, 2.18);
        l.fillDir = normalize(vec3f(-0.72, 0.48, 0.50));
        l.fillCol = vec3f(0.48, 0.56, 0.60);
        l.backDir = normalize(vec3f(-0.22, -0.55, -0.80));
        l.backCol = vec3f(1.55, 1.48, 1.15);
    }
    return l;
}

fn shadeLeaf(ro: vec3f, rd: vec3f, t: f32, part: f32, attr: vec4f, pxScale: f32) -> vec3f {
    let p = ro + rd * t;
    let eps = clamp(t * pxScale * 0.72, 0.00045, 0.0025);
    let N = leafNormal(p, eps);
    let V = -rd;
    let side = attr.y;
    let Nf = faceForward(N, rd, N);

    let veinMask = attr.x;
    let thick = attr.z;
    let uFrond = attr.w;

    let detailFade = clamp(1.0 - pxScale * t * 180.0, 0.0, 1.0);
    let micro = (vnoise(p.xz * 95.0) - 0.5) * detailFade;

    let L = getLighting();

    let topCol = mix(vec3f(0.065, 0.20, 0.055), vec3f(0.13, 0.30, 0.075), uFrond);
    let botCol = mix(vec3f(0.14, 0.27, 0.11), vec3f(0.20, 0.34, 0.13), uFrond);
    let veinCol = vec3f(0.22, 0.36, 0.12);
    let stipeT = smoothstep(-0.94, -0.35, p.z);
    let rachisCol = mix(vec3f(0.18, 0.14, 0.07), vec3f(0.22, 0.34, 0.11), stipeT);

    var albedo = mix(botCol, topCol, step(0.0, side));
    albedo = mix(albedo, veinCol, veinMask * 0.42);
    albedo = albedo + micro * 0.022;
    if (part > 0.5) { albedo = rachisCol + micro * 0.02; }

    var rough = select(0.64, mix(0.32, 0.45, veinMask), side > 0.0);
    if (part > 0.5) { rough = 0.56; }
    let F0 = select(0.022, 0.040, side > 0.0);

    let sh = softShadow(p + Nf * 0.004, L.keyDir, 0.008, 1.2);

    let NoL = max(dot(Nf, L.keyDir), 0.0);
    let NoV = max(dot(Nf, V), 1e-4);
    let H = normalize(L.keyDir + V);
    let NoH = max(dot(Nf, H), 0.0);
    let VoH = max(dot(V, H), 0.0);
    let a2 = rough * rough * rough * rough;
    let denom = NoH * NoH * (a2 - 1.0) + 1.0;
    let D = a2 / (PI * denom * denom + 1e-5);
    let F = F0 + (1.0 - F0) * pow(1.0 - VoH, 5.0);
    var kG = rough + 1.0;
    kG = kG * kG * 0.125;
    let G = (NoV / (NoV * (1.0 - kG) + kG)) * (NoL / (NoL * (1.0 - kG) + kG));
    let spec = vec3f(D * F * G / (4.0 * NoV * NoL + 1e-4)) * NoL * L.keyCol * sh;
    let diff = (albedo / PI) * (1.0 - F) * NoL * L.keyCol * sh;
    let fill = (albedo / PI) * max(dot(Nf, L.fillDir), 0.0) * L.fillCol;

    let sigma = vec3f(20.0, 8.5, 46.0) * select(1.0, 7.0, part > 0.5);
    let pathLen = thick / max(abs(dot(Nf, L.backDir)), 0.35);
    let trans = exp(-sigma * pathLen);
    let backWrap = max(dot(-Nf, L.backDir), 0.0) * 0.78 + 0.22 * pow(max(dot(V, -L.backDir), 0.0), 3.0);
    let keyBackWrap = max(dot(-Nf, L.keyDir), 0.0) * 0.45;
    var sss = albedo * trans * (L.backCol * backWrap * 0.85 + L.keyCol * keyBackWrap * 0.35);
    sss = sss * mix(1.0, 0.52, veinMask);

    let amb = albedo * mix(vec3f(0.05, 0.068, 0.05), vec3f(0.13, 0.16, 0.14), Nf.y * 0.5 + 0.5);
    return amb + diff + spec + fill + sss;
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    let res = select(vec2f(960.0, 720.0), u.res, u.res.x > 1.0 && u.res.y > 1.0);
    var uv = (fc - 0.5 * res) / res.y;
    if (u.cam_mode == 1) { uv = uv * 0.4; }

    let camPos = vec3f(1.15, 2.28, -1.64);
    let camTar = vec3f(0.0, 0.01, -0.10);
    let fov = 36.0;

    let ww = normalize(camTar - camPos);
    let up = select(vec3f(0.0, 1.0, 0.0), vec3f(0.0, 0.0, 1.0), abs(ww.y) > 0.98);
    let uu = normalize(cross(ww, up));
    let vv = cross(uu, ww);
    let rd = normalize(uu * uv.x + vv * uv.y + ww * (0.5 / tan(fov * PI / 360.0)));
    let pxScale = 1.0 / (res.y * (0.5 / tan(fov * PI / 360.0)));

    let L = getLighting();
    var col = mix(L.bgBot, L.bgTop, smoothstep(-0.45, 0.55, uv.y)) * (1.0 - 0.25 * dot(uv, uv));

    let fernMin = vec3f(-0.62, -0.24, -1.04);
    let fernMax = vec3f(0.62, 0.30, 1.06);
    let box = boxIntersect(camPos, rd, fernMin, fernMax);
    if (box.y > max(box.x, 0.0)) {
        var t = max(box.x, 0.001);
        let tMax = box.y;
        var prevT = t;
        var attr = vec4f(0.0);
        var dHit = 1e5;
        var part = 0.0;
        var found = false;

        for (var i: i32 = 0; i < 128; i = i + 1) {
            evalFernFrond(camPos + rd * t, &dHit, &part, &attr);
            if (dHit < 0.0005) { found = true; break; }
            prevT = t;
            t = t + max(dHit, 0.0022);
            if (t > tMax) { break; }
        }
        if (found) {
            if (dHit < 0.0) {
                var lo = prevT;
                var hi = t;
                for (var j: i32 = 0; j < 5; j = j + 1) {
                    let mid = 0.5 * (lo + hi);
                    var dm = 0.0;
                    var pm = 0.0;
                    var ma = vec4f(0.0);
                    evalFernFrond(camPos + rd * mid, &dm, &pm, &ma);
                    if (dm < 0.0) { hi = mid; } else { lo = mid; }
                }
                t = 0.5 * (lo + hi);
                evalFernFrond(camPos + rd * t, &dHit, &part, &attr);
            }
            col = shadeLeaf(camPos, rd, t, part, attr, pxScale);
        }
    }

    col = pow(aces(col), vec3f(1.0 / 2.2));
    return finish(clamp(col, vec3f(0.0), vec3f(1.0)));
}
