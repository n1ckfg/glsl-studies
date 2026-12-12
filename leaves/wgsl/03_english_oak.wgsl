// English oak leaf
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-leaves-lib-03-english-oak
// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Ported from leaves/lib/03_english_oak.glsl. Optional studio camera and
// light presets are folded onto the standard Uniforms block.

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

fn sdSegment(p: vec2f, a: vec2f, b: vec2f, tSeg: ptr<function, f32>) -> f32 {
    let pa = p - a;
    let ba = b - a;
    *tSeg = clamp(dot(pa, ba) / max(dot(ba, ba), 1e-6), 0.0, 1.0);
    return length(pa - ba * (*tSeg));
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

const LU_R = array<f32, 5>(0.22, 0.40, 0.58, 0.75, 0.89);
const LW_R = array<f32, 5>(0.12, 0.20, 0.24, 0.22, 0.14);
const LS_R = array<f32, 5>(0.065, 0.078, 0.082, 0.074, 0.058);
const LU_L = array<f32, 5>(0.19, 0.36, 0.54, 0.72, 0.87);
const LW_L = array<f32, 5>(0.11, 0.18, 0.25, 0.20, 0.13);
const LS_L = array<f32, 5>(0.062, 0.075, 0.084, 0.072, 0.056);

fn evalOakBlade(
    p: vec2f,
    dPlan: ptr<function, f32>,
    veinMask: ptr<function, f32>,
    vHeight: ptr<function, f32>,
    uNorm: ptr<function, f32>,
) {
    let uu = clamp((p.y + 0.72) / 1.56, 0.0, 1.0);
    *uNorm = uu;
    let midX = 0.032 * sin(uu * PI * 1.15 - 0.25);
    let x = p.x - midX;
    let side = select(-1.0, 1.0, x >= 0.0);

    let envW = 0.34 * sin(pow(uu, 0.78) * PI) * mix(0.65, 1.18, smoothstep(0.1, 0.7, uu));
    let auricle = 0.055 * exp(-pow(abs(uu - 0.06) / 0.055, 2.0));

    var lobeBump = 0.0;
    *veinMask = 0.0;
    *vHeight = 0.0;

    let midW = mix(0.022, 0.0045, pow(uu, 0.85));
    let midM = exp(-(x * x) / (midW * midW)) * smoothstep(-0.04, 0.02, uu) * smoothstep(-1.01, -0.94, -uu);
    *veinMask = max(*veinMask, midM);
    *vHeight = max(*vHeight, midM * mix(0.015, 0.0025, uu));

    for (var i: i32 = 0; i < 5; i = i + 1) {
        let dr = (uu - LU_R[i]) / LS_R[i];
        let gr = exp(-dr * dr * 0.95);
        let dl = (uu - LU_L[i]) / LS_L[i];
        let gl = exp(-dl * dl * 0.95);

        if (side > 0.0) { lobeBump = lobeBump + LW_R[i] * gr; }
        else { lobeBump = lobeBump + LW_L[i] * gl; }

        {
            let z0 = -0.72 + (LU_R[i] - 0.11) * 1.56;
            let z1 = -0.72 + LU_R[i] * 1.56;
            let x1 = envW * 0.48 + LW_R[i] * 0.92;
            let a = vec2f(0.0, z0);
            let b = vec2f(x1, z1);
            var ts = 0.0;
            let pq = vec2f(x, p.y);
            var dSeg = sdSegment(pq, a, b, &ts);
            dSeg = abs(dSeg - 0.014 * sin(ts * PI));
            let vw = mix(0.010, 0.0025, ts) * mix(1.0, 0.7, f32(i) / 4.5);
            let vm = exp(-(dSeg * dSeg) / (vw * vw)) * smoothstep(-1.02, -0.9, -ts);
            *veinMask = max(*veinMask, vm * 0.88);
            *vHeight = max(*vHeight, vm * mix(0.0075, 0.0018, ts));
        }
        {
            let z0 = -0.72 + (LU_L[i] - 0.11) * 1.56;
            let z1 = -0.72 + LU_L[i] * 1.56;
            let x1 = -(envW * 0.48 + LW_L[i] * 0.92);
            let a = vec2f(0.0, z0);
            let b = vec2f(x1, z1);
            var ts = 0.0;
            let pq = vec2f(x, p.y);
            var dSeg = sdSegment(pq, a, b, &ts);
            dSeg = abs(dSeg - 0.014 * sin(ts * PI));
            let vw = mix(0.010, 0.0025, ts) * mix(1.0, 0.7, f32(i) / 4.5);
            let vm = exp(-(dSeg * dSeg) / (vw * vw)) * smoothstep(-1.02, -0.9, -ts);
            *veinMask = max(*veinMask, vm * 0.88);
            *vHeight = max(*vHeight, vm * mix(0.0075, 0.0018, ts));
        }
    }

    let baseW = envW * 0.46 + auricle + lobeBump;
    let apexBulb = 0.11 * exp(-pow(abs(uu - 0.95) / 0.065, 2.0));
    let halfW = baseW + apexBulb;

    let dX = abs(x) - halfW;
    let dZ = max(-0.72 - p.y, p.y - 0.84);
    var d = max(dX, dZ);
    if (dX > 0.0 && dZ > 0.0) { d = length(vec2f(dX, dZ)); }
    let dApex = length(vec2f(x * 1.15, p.y - 0.74)) - 0.125;
    d = smin(d, dApex, 0.03);
    d = d * 0.65;

    let ret1 = abs(sin(x * 38.0 + p.y * 22.0 + vnoise(p * 12.0) * 1.4));
    let ret2 = abs(sin(x * 26.0 - p.y * 34.0 + vnoise(p * 14.0 + vec2f(3.1)) * 1.4));
    let tert = (smoothstep(-0.16, -0.0, -ret1) + smoothstep(-0.16, -0.0, -ret2)) * 0.25;
    *veinMask = max(*veinMask, tert * smoothstep(0.02, 0.12, -d));
    *vHeight = *vHeight + tert * 0.0008;
    *dPlan = d;
}

fn petioleSDF(p: vec3f) -> f32 {
    let zc = clamp(p.z, -0.96, -0.66);
    let s = clamp((-0.66 - zc) / 0.30, 0.0, 1.0);
    let cl = vec3f(-0.015 * s, -0.055 * s * s - 0.012 * s, zc);
    let rad = mix(0.024, 0.020, s) + 0.006 * smoothstep(0.8, 1.0, s);
    return length(p - cl) - rad;
}

fn leafSDF(p: vec3f, attr: ptr<function, vec4f>) -> vec2f {
    var dPlan = 0.0;
    var veinMask = 0.0;
    var vHeight = 0.0;
    var uNorm = 0.0;
    evalOakBlade(p.xz, &dPlan, &veinMask, &vHeight, &uNorm);

    let arch = 0.095 * sin(uNorm * PI * 0.92) - 0.05 * uNorm * uNorm;
    let cup = 0.055 * abs(p.x) * (1.0 - 0.35 * uNorm);
    let wave = 0.028 * sin(p.z * 7.5 + p.x * 2.2) * smoothstep(0.05, 0.28, abs(p.x));
    let ym = arch + cup + wave;

    let halfT = mix(0.0105, 0.0062, uNorm) + vHeight * 0.55;
    let dy = p.y - ym;
    let ridge = select(vHeight * 1.35, vHeight * 0.25, dy >= 0.0);
    let dSlab = abs(dy) - (halfT + ridge);

    let w = vec2f(dPlan, dSlab);
    let dBlade = (min(max(w.x, w.y), 0.0) + length(max(w, vec2f(0.0))) - 0.0024) * 0.78;

    let dPet = petioleSDF(p);
    let d = smin(dBlade, dPet, 0.024);
    let part = select(0.0, 1.0, dPet < dBlade);

    *attr = vec4f(veinMask, sign(dy + 1e-6), halfT * 2.0, uNorm);
    return vec2f(d, part);
}

fn leafNormal(p: vec3f, eps: f32) -> vec3f {
    var a = vec4f(0.0);
    let e = vec2f(eps, -eps);
    return normalize(
        e.xyy * leafSDF(p + e.xyy, &a).x +
        e.yyx * leafSDF(p + e.yyx, &a).x +
        e.yxy * leafSDF(p + e.yxy, &a).x +
        e.xxx * leafSDF(p + e.xxx, &a).x
    );
}

fn softShadow(ro: vec3f, rd: vec3f, mint: f32, maxt: f32) -> f32 {
    var res = 1.0;
    var t = mint;
    var a = vec4f(0.0);
    for (var i: i32 = 0; i < 18; i = i + 1) {
        let h = leafSDF(ro + rd * t, &a).x;
        if (h < 0.0006) { return 0.0; }
        res = min(res, 10.0 * h / t);
        t = t + clamp(h, 0.008, 0.08);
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
    l.bgTop = vec3f(0.11, 0.125, 0.115);
    l.bgBot = vec3f(0.044, 0.050, 0.046);
    var preset = 0;
    if (u.light_mode == 2) { preset = 2; }
    if (u.light_mode == 3) { preset = 1; }
    if (preset == 1) {
        l.keyDir = normalize(vec3f(-0.15, -0.65, -0.74));
        l.keyCol = vec3f(3.5, 3.25, 2.65);
        l.fillDir = normalize(vec3f(0.4, 0.8, 0.45));
        l.fillCol = vec3f(0.42, 0.50, 0.55);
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
        l.keyDir = normalize(vec3f(0.58, 0.76, 0.28));
        l.keyCol = vec3f(2.55, 2.42, 2.18);
        l.fillDir = normalize(vec3f(-0.70, 0.50, 0.50));
        l.fillCol = vec3f(0.48, 0.55, 0.60);
        l.backDir = normalize(vec3f(-0.25, -0.55, -0.79));
        l.backCol = vec3f(1.45, 1.38, 1.05);
    }
    return l;
}

fn shadeLeaf(ro: vec3f, rd: vec3f, t: f32, part: f32, attr: vec4f, pxScale: f32) -> vec3f {
    let p = ro + rd * t;
    let eps = clamp(t * pxScale * 0.75, 0.0005, 0.003);
    let N = leafNormal(p, eps);
    let V = -rd;
    let side = attr.y;
    let Nf = faceForward(N, rd, N);

    let veinMask = attr.x;
    let thick = attr.z;
    let uNorm = attr.w;

    let detailFade = clamp(1.0 - pxScale * t * 180.0, 0.0, 1.0);
    let micro = (vnoise(p.xz * 65.0) - 0.5) * detailFade;

    let L = getLighting();

    let topCol = mix(vec3f(0.095, 0.22, 0.065), vec3f(0.13, 0.26, 0.075), uNorm);
    let botCol = mix(vec3f(0.19, 0.30, 0.14), vec3f(0.23, 0.33, 0.16), uNorm);
    let veinCol = vec3f(0.36, 0.44, 0.16);
    let petCol = vec3f(0.32, 0.34, 0.14);

    var albedo = mix(botCol, topCol, step(0.0, side));
    albedo = mix(albedo, veinCol, veinMask * 0.55);
    albedo = albedo + micro * 0.022;
    if (part > 0.5) { albedo = petCol + micro * 0.018; }

    var rough = select(mix(0.66, 0.74, veinMask), mix(0.36, 0.48, veinMask), side > 0.0);
    if (part > 0.5) { rough = 0.56; }
    let F0 = select(0.020, 0.038, side > 0.0);

    let sh = softShadow(p + Nf * 0.004, L.keyDir, 0.01, 1.2);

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

    let sigma = vec3f(22.0, 10.5, 48.0) * select(1.0, 6.0, part > 0.5);
    let pathLen = thick / max(abs(dot(Nf, L.backDir)), 0.35);
    let trans = exp(-sigma * pathLen);
    let backWrap = max(dot(-Nf, L.backDir), 0.0) * 0.72 + 0.20 * pow(max(dot(V, -L.backDir), 0.0), 3.0);
    let keyBackWrap = max(dot(-Nf, L.keyDir), 0.0) * 0.45;
    var sss = albedo * trans * (L.backCol * backWrap * 0.78 + L.keyCol * keyBackWrap * 0.35);
    sss = sss * mix(1.0, 0.42, veinMask);

    let amb = albedo * mix(vec3f(0.05, 0.065, 0.045), vec3f(0.13, 0.15, 0.13), Nf.y * 0.5 + 0.5);
    return amb + diff + spec + fill + sss;
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    let res = select(vec2f(960.0, 720.0), u.res, u.res.x > 1.0 && u.res.y > 1.0);
    var uv = (fc - 0.5 * res) / res.y;
    if (u.cam_mode == 1) { uv = uv * 0.4; }

    let camPos = vec3f(1.12, 2.03, -1.46);
    let camTar = vec3f(0.0, 0.02, -0.12);
    let fov = 36.0;

    let ww = normalize(camTar - camPos);
    let up = select(vec3f(0.0, 1.0, 0.0), vec3f(0.0, 0.0, 1.0), abs(ww.y) > 0.98);
    let uu = normalize(cross(ww, up));
    let vv = cross(uu, ww);
    let fl = 0.5 / tan(fov * PI / 360.0);
    let rd = normalize(uu * uv.x + vv * uv.y + ww * fl);
    let pxScale = 1.0 / (res.y * fl);

    let L = getLighting();
    var col = mix(L.bgBot, L.bgTop, smoothstep(-0.45, 0.55, uv.y)) * (1.0 - 0.25 * dot(uv, uv));

    let box = boxIntersect(camPos, rd, vec3f(-0.68, -0.26, -1.04), vec3f(0.68, 0.30, 0.96));
    if (box.y > max(box.x, 0.0)) {
        var t = max(box.x, 0.001);
        let tMax = box.y;
        var prevT = t;
        var attr = vec4f(0.0);
        var hit = vec2f(1e5, 0.0);
        var found = false;

        for (var i: i32 = 0; i < 128; i = i + 1) {
            hit = leafSDF(camPos + rd * t, &attr);
            if (hit.x < 0.00055) { found = true; break; }
            prevT = t;
            t = t + max(hit.x, 0.0025);
            if (t > tMax) { break; }
        }
        if (found) {
            if (hit.x < 0.0) {
                var lo = prevT;
                var hi = t;
                for (var j: i32 = 0; j < 5; j = j + 1) {
                    let mid = 0.5 * (lo + hi);
                    var ma = vec4f(0.0);
                    if (leafSDF(camPos + rd * mid, &ma).x < 0.0) { hi = mid; } else { lo = mid; }
                }
                t = 0.5 * (lo + hi);
                hit = leafSDF(camPos + rd * t, &attr);
            }
            col = shadeLeaf(camPos, rd, t, hit.y, attr, pxScale);
        }
    }

    col = pow(aces(col), vec3f(1.0 / 2.2));
    return finish(clamp(col, vec3f(0.0), vec3f(1.0)));
}
