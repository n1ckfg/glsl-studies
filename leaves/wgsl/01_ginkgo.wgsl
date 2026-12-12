// Ginkgo leaf
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-leaves-lib-01-ginkgo
// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Ported from leaves/lib/01_ginkgo.glsl. The optional wind and dew uniforms
// are left at their off defaults; the standard Uniforms block supplies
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
    let a = hash21(i);
    let b = hash21(i + vec2f(1.0, 0.0));
    let c = hash21(i + vec2f(0.0, 1.0));
    let d = hash21(i + vec2f(1.0, 1.0));
    return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

fn smin(a: f32, b: f32, k: f32) -> f32 {
    let h = max(k - abs(a - b), 0.0) / k;
    return min(a, b) - h * h * k * 0.25;
}

fn smax(a: f32, b: f32, k: f32) -> f32 {
    return -smin(-a, -b, k);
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
    let tmin = max(max(tsm.x, tsm.y), tsm.z);
    let tmax = min(min(tbg.x, tbg.y), tbg.z);
    return vec2f(tmin, tmax);
}

fn leafVeins(p: vec2f, r: f32, ang: f32) -> vec3f {
    let FAN_HALF = 1.18;
    var uu = (ang / FAN_HALF) * 0.5 + 0.5;
    uu = clamp(uu, 0.0, 1.0);

    let x = uu * 4.0;
    var cell = floor(x);
    var lx = fract(x) - 0.5;
    var span = 2.0 * FAN_HALF / 4.0;

    var minDist = 1e5;
    var bestTier = 0.0;

    let rBase = 0.07;
    for (var i: i32 = 0; i < 5; i = i + 1) {
        let fi = f32(i);
        let jitter = (hash11(cell * 17.3 + fi * 31.7 + 1.1) - 0.5) * 0.075;
        let rSplit = rBase + fi * 0.145 + jitter;
        let s = smoothstep(rSplit - 0.035, rSplit + 0.085, r);

        let offset = 0.25 * s;
        let dBranch = abs(abs(lx) - offset) * span * max(r, 0.045);
        let w = mix(0.0085, 0.0022, fi / 4.5) * mix(1.0, 0.65, smoothstep(0.5, 1.0, r));
        let normD = dBranch / max(w, 1e-4);
        minDist = normD;
        bestTier = fi;

        if (s < 1.0) { break; }

        let side = step(0.0, lx);
        cell = cell * 2.0 + side;
        lx = (lx - (side - 0.5) * 0.5) * 2.0;
        span = span * 0.5;
    }

    let fine = sin(ang * 190.0) * 0.5 + 0.5;
    let mask = exp(-minDist * minDist * 1.15);
    let h = mask * mix(0.0018, 0.00048, bestTier / 4.5) + fine * 0.00035 * smoothstep(0.15, 0.6, r);
    return vec3f(mask, h, bestTier / 4.5);
}

fn leafPlanform(p: vec2f, cleftMask: ptr<function, f32>) -> f32 {
    let r = length(p);
    let ang = atan2(p.x, p.y);

    let fanHalf = 1.16 + 0.04 * sin(r * 4.2 + 0.4) - 0.08 * exp(-r * 7.0);
    let sideDist = (abs(ang) - fanHalf) * max(r, 0.06);

    let outerR = 0.88
        + 0.028 * cos(ang * 2.1 - 0.18)
        + 0.018 * sin(ang * 5.0 + 0.6)
        + 0.011 * sin(ang * 11.0 - 0.3)
        + 0.006 * sin(ang * 21.0 + 1.2);
    let outerDist = r - outerR;

    var dFan = smax(sideDist, outerDist, 0.055);
    dFan = smax(dFan, -p.y - 0.02, 0.025);

    let cleftAng = 0.045 + 0.022 * sin(r * 7.0);
    let cleftW = mix(0.010, 0.068, smoothstep(0.50, 0.92, r));
    let dCleftSide = abs(ang - cleftAng) * max(r, 0.1) - cleftW;
    let dCleftTip = 0.52 - r;
    var dCleft = smax(dCleftSide, dCleftTip, 0.028);

    let n2Ang = -0.44;
    let dNotch2 = smax(abs(ang - n2Ang) * max(r, 0.1) - mix(0.004, 0.024, smoothstep(0.76, 0.92, r)), 0.77 - r, 0.02);
    dCleft = min(dCleft, dNotch2);

    *cleftMask = smoothstep(-0.035, 0.005, -dCleft);
    let d = smax(dFan, -dCleft, 0.018);
    return d;
}

fn leafHeight(p: vec2f, vHeight: f32, halfThick: ptr<function, f32>) -> f32 {
    let r = length(p);
    let ang = atan2(p.x, p.y);
    let uu = clamp(r / 0.90, 0.0, 1.0);

    let cup = 0.14 * (1.0 - cos(ang * 1.15)) * smoothstep(0.0, 0.65, uu);
    let arch = 0.11 * sin(uu * PI * 0.85) - 0.10 * uu * uu * uu;
    let lobeWave = 0.032 * sin(ang * 2.4 + 0.45) * smoothstep(0.35, 0.95, uu);
    let plicate = 0.006 * sin(ang * 16.0) * smoothstep(0.2, 0.85, uu);

    *halfThick = mix(0.0125, 0.0042, smoothstep(0.0, 0.85, uu)) + vHeight * 0.75;
    return cup + arch + lobeWave + plicate;
}

fn petioleSDF(p: vec3f, tPet: ptr<function, f32>) -> f32 {
    let s = clamp(-p.z / 0.72, 0.0, 1.0);
    *tPet = s;
    let zc = clamp(p.z, -0.72, 0.035);
    let sc = clamp(-zc / 0.72, 0.0, 1.0);
    let closest = vec3f(0.045 * sc * sc, -0.14 * sc * sc - 0.012 * sc, zc);
    let rad = mix(0.020, 0.013, sc) + 0.004 * smoothstep(0.85, 1.0, sc);
    return length(p - closest) - rad;
}

fn leafSDF(p: vec3f, attr: ptr<function, vec4f>) -> vec2f {
    let q = p.xz - vec2f(0.0, -0.18);
    let r = length(q);
    let ang = atan2(q.x, q.y);

    var cleftMask = 0.0;
    let d2 = leafPlanform(q, &cleftMask);
    let v = leafVeins(q, r, ang);

    var halfT = 0.0;
    let ym = leafHeight(q, v.y, &halfT);
    let dy = p.y - ym;
    let ridge = v.y * select(0.95, 0.55, dy >= 0.0);
    let dSlab = abs(dy) - (halfT + ridge);

    let w = vec2f(d2, dSlab);
    var dBlade = min(max(w.x, w.y), 0.0) + length(max(w, vec2f(0.0))) - 0.0022;
    dBlade = dBlade * 0.78;

    var tPet = 0.0;
    let dPet = petioleSDF(p - vec3f(0.0, 0.0, -0.18), &tPet);

    let d = smin(dBlade, dPet, 0.022);
    let part = select(0.0, 1.0, dPet < dBlade);

    *attr = vec4f(v.x, sign(dy + 1e-6), halfT * 2.0, clamp(r / 0.90, 0.0, 1.0));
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
    l.bgTop = vec3f(0.11, 0.13, 0.12);
    l.bgBot = vec3f(0.045, 0.052, 0.048);
    var preset = 0;
    if (u.light_mode == 2) { preset = 2; }
    if (u.light_mode == 3) { preset = 1; }
    if (preset == 1) {
        l.keyDir = normalize(vec3f(-0.15, -0.65, -0.74));
        l.keyCol = vec3f(3.4, 3.15, 2.55);
        l.fillDir = normalize(vec3f(0.4, 0.8, 0.45));
        l.fillCol = vec3f(0.45, 0.52, 0.58);
        l.backDir = l.keyDir;
        l.backCol = l.keyCol * 1.25;
        l.bgTop = vec3f(0.08, 0.095, 0.085);
        l.bgBot = vec3f(0.03, 0.035, 0.032);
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
        l.fillCol = vec3f(0.48, 0.56, 0.62);
        l.backDir = normalize(vec3f(-0.25, -0.55, -0.79));
        l.backCol = vec3f(1.55, 1.48, 1.15);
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
    let rNorm = attr.w;

    let detailFade = clamp(1.0 - pxScale * t * 180.0, 0.0, 1.0);
    let micro = (vnoise(p.xz * 75.0) - 0.5) * detailFade;

    let L = getLighting();

    let topCol = mix(vec3f(0.16, 0.33, 0.085), vec3f(0.24, 0.40, 0.095), smoothstep(0.55, 1.0, rNorm));
    let botCol = mix(vec3f(0.22, 0.36, 0.14), vec3f(0.29, 0.42, 0.15), smoothstep(0.55, 1.0, rNorm));
    let veinCol = vec3f(0.32, 0.45, 0.14);
    let petCol = vec3f(0.28, 0.36, 0.13);

    var albedo = mix(botCol, topCol, step(0.0, side));
    albedo = mix(albedo, veinCol, veinMask * 0.45);
    albedo = albedo + micro * 0.025;
    if (part > 0.5) { albedo = petCol + micro * 0.02; }

    var rough = select(mix(0.58, 0.66, veinMask), mix(0.34, 0.44, veinMask), side > 0.0);
    if (part > 0.5) { rough = 0.52; }
    let F0 = select(0.024, 0.042, side > 0.0);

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

    let NoF = max(dot(Nf, L.fillDir), 0.0);
    let fill = (albedo / PI) * NoF * L.fillCol;

    let sigma = vec3f(16.0, 7.5, 42.0) * select(1.0, 6.0, part > 0.5);
    let pathLen = thick / max(abs(dot(Nf, L.backDir)), 0.35);
    let trans = exp(-sigma * pathLen);
    let backWrap = max(dot(-Nf, L.backDir), 0.0) * 0.75 + 0.25 * pow(max(dot(V, -L.backDir), 0.0), 3.0);
    let keyBackWrap = max(dot(-Nf, L.keyDir), 0.0) * 0.55;
    var sss = albedo * trans * (L.backCol * backWrap * 0.85 + L.keyCol * keyBackWrap * 0.45);
    sss = sss * mix(1.0, 0.58, veinMask);

    let amb = albedo * mix(vec3f(0.06, 0.075, 0.055), vec3f(0.14, 0.16, 0.15), Nf.y * 0.5 + 0.5);

    return amb + diff + spec + fill + sss;
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    let res = select(vec2f(960.0, 720.0), u.res, u.res.x > 1.0 && u.res.y > 1.0);
    var uv = (fc - 0.5 * res) / res.y;
    if (u.cam_mode == 1) { uv = uv * 0.4; }

    let camPos = vec3f(0.62, 1.95, -1.62);
    let camTar = vec3f(0.0, -0.01, -0.22);
    let fov = 40.0;

    let ww = normalize(camTar - camPos);
    let up = select(vec3f(0.0, 1.0, 0.0), vec3f(0.0, 0.0, 1.0), abs(ww.y) > 0.98);
    let uu = normalize(cross(ww, up));
    let vv = cross(uu, ww);
    let fl = 0.5 / tan(fov * PI / 360.0);
    let rd = normalize(uu * uv.x + vv * uv.y + ww * fl);
    let pxScale = 1.0 / (res.y * fl);

    let L = getLighting();
    var col = mix(L.bgBot, L.bgTop, smoothstep(-0.45, 0.55, uv.y));
    col = col * (1.0 - 0.25 * dot(uv, uv));

    let box = boxIntersect(camPos, rd, vec3f(-1.02, -0.32, -0.96), vec3f(1.02, 0.34, 0.82));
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
            if (hit.x < 0.0 && hit.y < 1.5) {
                var lo = prevT;
                var hi = t;
                for (var j: i32 = 0; j < 5; j = j + 1) {
                    let mid = 0.5 * (lo + hi);
                    var ma = vec4f(0.0);
                    let dm = leafSDF(camPos + rd * mid, &ma).x;
                    if (dm < 0.0) { hi = mid; } else { lo = mid; }
                }
                t = 0.5 * (lo + hi);
                hit = leafSDF(camPos + rd * t, &attr);
            }
            col = shadeLeaf(camPos, rd, t, hit.y, attr, pxScale);
        }
    }

    col = aces(col);
    col = pow(col, vec3f(1.0 / 2.2));
    return finish(clamp(col, vec3f(0.0), vec3f(1.0)));
}
