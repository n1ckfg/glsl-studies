// Monstera leaf
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-leaves-lib-04-monstera
// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Ported from leaves/lib/04_monstera.glsl. Optional studio camera and light
// presets are folded onto the standard Uniforms block.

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

fn smax(a: f32, b: f32, k: f32) -> f32 {
    return -smin(-a, -b, k);
}

fn sdSegment(p: vec2f, a: vec2f, b: vec2f, tSeg: ptr<function, f32>) -> f32 {
    let pa = p - a;
    let ba = b - a;
    *tSeg = clamp(dot(pa, ba) / max(dot(ba, ba), 1e-6), 0.0, 1.0);
    return length(pa - ba * (*tSeg));
}

fn sdCapsule2D(p: vec2f, a: vec2f, b: vec2f, r: f32) -> f32 {
    var t = 0.0;
    return sdSegment(p, a, b, &t) - r;
}

fn windowField(p: vec2f, a: vec2f, b: vec2f, radius: f32) -> f32 {
    let axis = b - a;
    let span = length(axis);
    let dir = axis / span;
    let q = p - (a + b) * 0.5;
    let uv = vec2f(dot(q, dir) / (span * 0.5 + radius), dot(q, vec2f(-dir.y, dir.x)) / radius);
    return (length(uv) - 1.0) * radius;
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

const RIBS = array<vec4f, 8>(
    vec4f(0.44, 0.50, 0.66, 1.0),
    vec4f(0.14, 0.68, 0.34, 1.0),
    vec4f(-0.16, 0.72, -0.02, 1.0),
    vec4f(-0.34, 0.64, -0.46, 1.0),
    vec4f(0.50, -0.48, 0.70, -1.0),
    vec4f(0.22, -0.68, 0.42, -1.0),
    vec4f(-0.08, -0.72, 0.06, -1.0),
    vec4f(-0.32, -0.64, -0.42, -1.0)
);

fn evalMonsteraBlade(
    p: vec2f,
    dPlan: ptr<function, f32>,
    veinMask: ptr<function, f32>,
    vHeight: ptr<function, f32>,
    ribBump: ptr<function, f32>,
) {
    let q = p - vec2f(0.0, 0.05);
    let cordate = 0.26 * exp(-q.x * q.x * 16.0) * smoothstep(0.15, -0.55, q.y);
    let qc = vec2f(q.x, q.y - cordate);

    let uu = clamp((qc.y + 0.62) / 1.46, 0.0, 1.0);
    let rx = 0.72 * mix(0.95, 0.42, smoothstep(0.55, 1.0, uu));
    let ry = 0.76;
    let pe = vec2f(qc.x / max(rx, 0.08), (qc.y - 0.06) / ry);
    var dOuter = (length(pe) - 1.0) * min(rx, ry) * 0.88;
    let dTip = sdCapsule2D(q, vec2f(0.0, 0.65), vec2f(0.0, 0.88), mix(0.08, 0.012, clamp((q.y - 0.65) / 0.23, 0.0, 1.0)));
    dOuter = smin(dOuter, dTip, 0.08);

    let dSinus = sdCapsule2D(q, vec2f(0.0, -0.90), vec2f(0.0, -0.44), 0.085);
    dOuter = smax(dOuter, -dSinus, 0.045);

    let cutUV = q - vec2f(0.0, 0.17 * q.x * q.x);
    var dCut = 1e5;
    dCut = min(dCut, sdCapsule2D(cutUV, vec2f(0.24, 0.34), vec2f(0.76, 0.56), 0.012 + 0.075 * abs(q.x)));
    dCut = min(dCut, sdCapsule2D(cutUV, vec2f(0.22, 0.04), vec2f(0.84, 0.18), 0.010 + 0.075 * abs(q.x)));
    dCut = min(dCut, sdCapsule2D(cutUV, vec2f(0.26, -0.26), vec2f(0.82, -0.22), 0.009 + 0.086 * abs(q.x)));
    dCut = min(dCut, sdCapsule2D(cutUV, vec2f(-0.22, 0.42), vec2f(-0.72, 0.64), 0.008 + 0.080 * abs(q.x)));
    dCut = min(dCut, sdCapsule2D(cutUV, vec2f(-0.20, 0.12), vec2f(-0.84, 0.26), 0.010 + 0.075 * abs(q.x)));
    dCut = min(dCut, sdCapsule2D(cutUV, vec2f(-0.24, -0.18), vec2f(-0.82, -0.14), 0.009 + 0.086 * abs(q.x)));

    dCut = min(dCut, windowField(cutUV, vec2f(0.14, 0.20), vec2f(0.32, 0.28), 0.032));
    dCut = min(dCut, windowField(cutUV, vec2f(0.15, -0.09), vec2f(0.36, -0.04), 0.036));
    dCut = min(dCut, windowField(cutUV, vec2f(0.45, -0.04), vec2f(0.56, -0.01), 0.026));
    dCut = min(dCut, windowField(cutUV, vec2f(0.20, -0.40), vec2f(0.36, -0.38), 0.030));
    dCut = min(dCut, windowField(cutUV, vec2f(-0.14, 0.27), vec2f(-0.33, 0.35), 0.032));
    dCut = min(dCut, windowField(cutUV, vec2f(-0.15, -0.02), vec2f(-0.37, 0.03), 0.036));
    dCut = min(dCut, windowField(cutUV, vec2f(-0.46, 0.04), vec2f(-0.56, 0.07), 0.025));
    dCut = min(dCut, windowField(cutUV, vec2f(-0.18, -0.34), vec2f(-0.42, -0.38), 0.030));

    *dPlan = smax(dOuter, -dCut, 0.022);

    *veinMask = 0.0;
    *vHeight = 0.0;
    *ribBump = 0.0;

    let midW = mix(0.026, 0.005, smoothstep(-0.42, 0.82, q.y));
    let midM = exp(-(q.x * q.x) / (midW * midW)) * smoothstep(-0.44, -0.36, q.y) * smoothstep(0.86, 0.78, q.y);
    *veinMask = max(*veinMask, midM);
    *vHeight = max(*vHeight, midM * mix(0.017, 0.003, smoothstep(-0.42, 0.82, q.y)));

    for (var i: i32 = 0; i < 8; i = i + 1) {
        let a = vec2f(0.0, RIBS[i].x);
        let b = vec2f(RIBS[i].y, RIBS[i].z);
        var ts = 0.0;
        let dSeg = sdSegment(q, a, b, &ts);
        let vw = mix(0.014, 0.004, ts);
        let vm = exp(-(dSeg * dSeg) / (vw * vw)) * smoothstep(-1.02, -0.88, -ts);
        *veinMask = max(*veinMask, vm * 0.90);
        *vHeight = max(*vHeight, vm * mix(0.010, 0.0025, ts));
        *ribBump = *ribBump + exp(-(dSeg * dSeg) / 0.016) * (1.0 - 0.5 * ts) * 0.014;
    }
}

fn petioleSDF(p: vec3f) -> f32 {
    let zc = clamp(p.z, -1.02, -0.30);
    let s = clamp((-0.30 - zc) / 0.72, 0.0, 1.0);
    let cl = vec3f(0.03 * s * s, 0.038 - 0.25 * s * s - 0.04 * s, zc);
    let genic = 0.006 * exp(-pow(abs(s - 0.08) / 0.08, 2.0));
    let rad = mix(0.030, 0.024, s) + genic;
    return length(p - cl) - rad;
}

fn leafSDF(p: vec3f, attr: ptr<function, vec4f>) -> vec2f {
    var dPlan = 0.0;
    var veinMask = 0.0;
    var vHeight = 0.0;
    var ribBump = 0.0;
    evalMonsteraBlade(p.xz, &dPlan, &veinMask, &vHeight, &ribBump);

    let q = p.xz - vec2f(0.0, 0.05);
    let uu = clamp((q.y + 0.55) / 1.40, 0.0, 1.0);
    let arch = 0.14 * sin(uu * PI * 0.82) - 0.16 * uu * uu * uu;
    let dome = -0.095 * (q.x * q.x) * (0.6 + 0.4 * uu);
    let ym = arch + dome - ribBump * 0.65;

    let halfT = mix(0.013, 0.0075, uu) + vHeight * 0.50;
    let dy = p.y - ym;
    let ridge = select(vHeight * 1.45, -vHeight * 0.18, dy >= 0.0);
    let dSlab = abs(dy) - max(halfT + ridge, 0.004);

    let w = vec2f(dPlan, dSlab);
    let dBlade = (min(max(w.x, w.y), 0.0) + length(max(w, vec2f(0.0))) - 0.0032) * 0.76;

    let dPet = petioleSDF(p);
    let d = smin(dBlade, dPet, 0.028);
    let part = select(0.0, 1.0, dPet < dBlade);

    *attr = vec4f(veinMask, sign(dy + 1e-6), halfT * 2.0, uu);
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
    for (var i: i32 = 0; i < 20; i = i + 1) {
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
    l.bgTop = vec3f(0.105, 0.125, 0.115);
    l.bgBot = vec3f(0.040, 0.048, 0.044);
    var preset = 0;
    if (u.light_mode == 2) { preset = 2; }
    if (u.light_mode == 3) { preset = 1; }
    if (preset == 1) {
        l.keyDir = normalize(vec3f(-0.15, -0.65, -0.74));
        l.keyCol = vec3f(3.6, 3.35, 2.75);
        l.fillDir = normalize(vec3f(0.4, 0.8, 0.45));
        l.fillCol = vec3f(0.45, 0.52, 0.58);
        l.backDir = l.keyDir;
        l.backCol = l.keyCol * 1.25;
    } else if (preset == 2) {
        l.keyDir = normalize(vec3f(0.92, 0.24, 0.30));
        l.keyCol = vec3f(2.9, 2.75, 2.4);
        l.fillDir = normalize(vec3f(-0.6, 0.55, -0.55));
        l.fillCol = vec3f(0.32, 0.38, 0.44);
        l.backDir = normalize(vec3f(-0.7, -0.25, -0.65));
        l.backCol = vec3f(0.7, 0.65, 0.5);
    } else {
        l.keyDir = normalize(vec3f(0.48, 0.82, 0.30));
        l.keyCol = vec3f(2.6, 2.48, 2.25);
        l.fillDir = normalize(vec3f(-0.72, 0.48, 0.50));
        l.fillCol = vec3f(0.48, 0.56, 0.62);
        l.backDir = normalize(vec3f(-0.22, -0.55, -0.80));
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
    let micro = (vnoise(p.xz * 70.0) - 0.5) * detailFade;

    let L = getLighting();

    let topCol = vec3f(0.032, 0.135, 0.042);
    let botCol = vec3f(0.115, 0.235, 0.095);
    let veinCol = vec3f(0.145, 0.275, 0.088);
    let petCol = vec3f(0.11, 0.24, 0.075);

    var albedo = mix(botCol, topCol, step(0.0, side));
    albedo = mix(albedo, veinCol, veinMask * select(0.55, 0.35, side > 0.0));
    albedo = albedo + micro * 0.015;
    if (part > 0.5) { albedo = petCol + micro * 0.012; }

    var rough = select(mix(0.52, 0.62, veinMask), mix(0.18, 0.30, veinMask), side > 0.0);
    if (part > 0.5) { rough = 0.36; }
    let F0 = select(0.025, 0.052, side > 0.0);

    let sh = softShadow(p + Nf * 0.005, L.keyDir, 0.01, 1.3);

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
    var spec = vec3f(D * F * G / (4.0 * NoV * NoL + 1e-4)) * NoL * L.keyCol * sh;
    if (side > 0.0 && part < 0.5) {
        let a2b = 0.42 * 0.42 * 0.42 * 0.42;
        let db = NoH * NoH * (a2b - 1.0) + 1.0;
        spec = spec + vec3f(0.28 * (a2b / (PI * db * db + 1e-5)) * F * NoL) * L.keyCol * sh;
    }

    let diff = (albedo / PI) * (1.0 - F) * NoL * L.keyCol * sh;
    let fill = (albedo / PI) * max(dot(Nf, L.fillDir), 0.0) * L.fillCol;

    let sigma = vec3f(28.0, 12.0, 56.0) * select(1.0, 6.0, part > 0.5);
    let pathLen = thick / max(abs(dot(Nf, L.backDir)), 0.35);
    let trans = exp(-sigma * pathLen);
    let backWrap = max(dot(-Nf, L.backDir), 0.0) * 0.72 + 0.18 * pow(max(dot(V, -L.backDir), 0.0), 3.0);
    let keyBackWrap = max(dot(-Nf, L.keyDir), 0.0) * 0.40;
    var sss = mix(albedo, vec3f(0.14, 0.36, 0.08), 0.35) * trans * (L.backCol * backWrap * 0.75 + L.keyCol * keyBackWrap * 0.30);
    sss = sss * mix(1.0, 0.38, veinMask);

    let R = reflect(-V, Nf);
    let skyF = F0 + (1.0 - F0) * pow(1.0 - NoV, 5.0);
    let envSpec = mix(vec3f(0.05, 0.07, 0.06), vec3f(0.24, 0.28, 0.26), smoothstep(-0.1, 0.7, R.y)) * skyF * (1.0 - rough) * 0.65;

    let amb = albedo * mix(vec3f(0.05, 0.07, 0.05), vec3f(0.13, 0.16, 0.14), Nf.y * 0.5 + 0.5);
    return amb + diff + spec + envSpec + fill + sss;
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    let res = select(vec2f(960.0, 720.0), u.res, u.res.x > 1.0 && u.res.y > 1.0);
    var uv = (fc - 0.5 * res) / res.y;
    if (u.cam_mode == 1) { uv = uv * 0.4; }

    let camPos = vec3f(0.60, 2.45, -1.68);
    let camTar = vec3f(0.0, -0.035, -0.24);
    let fov = 39.0;

    let ww = normalize(camTar - camPos);
    let up = select(vec3f(0.0, 1.0, 0.0), vec3f(0.0, 0.0, 1.0), abs(ww.y) > 0.98);
    let uu = normalize(cross(ww, up));
    let vv = cross(uu, ww);
    let fl = 0.5 / tan(fov * PI / 360.0);
    let rd = normalize(uu * uv.x + vv * uv.y + ww * fl);
    let pxScale = 1.0 / (res.y * fl);

    let L = getLighting();
    var col = mix(L.bgBot, L.bgTop, smoothstep(-0.45, 0.55, uv.y)) * (1.0 - 0.25 * dot(uv, uv));

    let box = boxIntersect(camPos, rd, vec3f(-0.88, -0.38, -1.08), vec3f(0.88, 0.26, 0.98));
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
