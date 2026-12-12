// Sacred lotus leaf
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-leaves-lib-05-lotus
// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Ported from leaves/lib/05_lotus.glsl. Optional studio camera and light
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
const TAU: f32 = 6.28318530718;

fn gmod(x: f32, y: f32) -> f32 { return x - y * floor(x / y); }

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

fn toLeafLocal(p: vec3f) -> vec3f {
    var q = p - vec3f(0.0, 0.16, 0.0);
    let cx = cos(0.46);
    let sx = sin(0.46);
    let yz = mat2x2f(cx, -sx, sx, cx) * q.yz;
    q = vec3f(q.x, yz.x, yz.y);
    let cz = cos(-0.20);
    let sz = sin(-0.20);
    let xy = mat2x2f(cz, -sz, sz, cz) * q.xy;
    q = vec3f(xy.x, xy.y, q.z);
    return q;
}

fn evalLotusBlade(
    p: vec2f,
    dPlan: ptr<function, f32>,
    veinMask: ptr<function, f32>,
    vHeight: ptr<function, f32>,
    rNorm: ptr<function, f32>,
    hubMask: ptr<function, f32>,
) {
    let pEcc = p - vec2f(0.02, -0.04);
    let r = length(p);
    let ang = atan2(p.y, p.x);

    let outerR = 0.78
        + 0.024 * cos(ang * 2.0 + 0.4)
        + 0.016 * sin(ang * 5.0 - 0.8)
        + 0.010 * cos(ang * 9.0 + 1.1)
        + 0.005 * sin(ang * 21.0);
    *dPlan = (length(pEcc) - outerR) * 0.90;
    *rNorm = clamp(r / 0.80, 0.0, 1.0);

    *hubMask = smoothstep(-0.085, -0.032, -r);

    let N_VEINS = 21.0;
    let sector = TAU / N_VEINS;
    let cellAng = ang + 0.015 * sin(r * 5.5 + ang * 3.0);
    let aMod = gmod(cellAng + 0.5 * sector, sector) - 0.5 * sector;
    let dPrimary = abs(aMod) * max(r, 0.035);

    let forkS = smoothstep(0.48, 0.74, r);
    let forkOff = 0.25 * sector * forkS;
    let dFork = abs(abs(aMod) - forkOff) * max(r, 0.04);

    let wPrim = mix(0.012, 0.0032, *rNorm);
    let wFork = mix(0.006, 0.0022, smoothstep(0.48, 1.0, r));

    let mPrim = exp(-(dPrimary * dPrimary) / (wPrim * wPrim)) * smoothstep(0.025, 0.06, r) * (1.0 - 0.85 * forkS);
    let mFork = exp(-(dFork * dFork) / (wFork * wFork)) * smoothstep(0.44, 0.54, r);

    let conc = abs(fract(r * 13.0 + 0.15 * sin(ang * N_VEINS)) - 0.5);
    let mConc = exp(-(conc * conc) / 0.0045) * smoothstep(0.15, 0.4, r) * 0.22;

    *veinMask = clamp(max(max(mPrim, mFork), max(*hubMask * 0.9, mConc)), 0.0, 1.0);
    *vHeight = max(mPrim * mix(0.009, 0.0025, *rNorm), mFork * 0.0035) + (*hubMask) * 0.006;
}

fn petioleSDF(q: vec3f) -> f32 {
    let yc = clamp(q.y, -0.92, -0.036);
    let s = clamp(-yc / 0.92, 0.0, 1.0);
    let cl = vec3f(-0.08 * s * s, yc, -0.14 * s * s);
    let rad = mix(0.032, 0.024, s) + 0.010 * exp(-s * 16.0);
    return length(q - cl) - rad;
}

fn leafSDF(p: vec3f, attr: ptr<function, vec4f>) -> vec2f {
    let q = toLeafLocal(p);
    var dPlan = 0.0;
    var veinMask = 0.0;
    var vHeight = 0.0;
    var rNorm = 0.0;
    var hubMask = 0.0;
    evalLotusBlade(q.xz, &dPlan, &veinMask, &vHeight, &rNorm, &hubMask);

    let ang = atan2(q.z, q.x);
    let funnel = 0.24 * pow(rNorm, 1.45) - 0.065 * pow(rNorm, 3.2);
    let ruffle = (0.042 * sin(ang * 5.0 + 0.5) + 0.024 * cos(ang * 9.0 - 0.7)) * smoothstep(0.30, 0.98, rNorm);
    let pillow = 0.0045 * cos(ang * 21.0) * smoothstep(0.18, 0.85, rNorm);
    let ym = funnel + ruffle + pillow;

    let halfT = mix(0.010, 0.0048, rNorm) + vHeight * 0.50;
    let dy = q.y - ym;
    let ridge = select(vHeight * 1.45, -vHeight * 0.15, dy >= 0.0);
    let dSlab = abs(dy) - max(halfT + ridge, 0.0032);

    let w = vec2f(dPlan, dSlab);
    let dBlade = (min(max(w.x, w.y), 0.0) + length(max(w, vec2f(0.0))) - 0.0024) * 0.78;

    let dPet = petioleSDF(q);
    let d = smin(dBlade, dPet, 0.032);
    let part = select(0.0, 1.0, dPet < dBlade);

    *attr = vec4f(veinMask, sign(dy + 1e-6), halfT * 2.0, hubMask);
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
    l.bgTop = vec3f(0.10, 0.125, 0.125);
    l.bgBot = vec3f(0.038, 0.048, 0.050);
    var preset = 0;
    if (u.light_mode == 2) { preset = 2; }
    if (u.light_mode == 3) { preset = 1; }
    if (preset == 1) {
        l.keyDir = normalize(vec3f(-0.15, -0.55, -0.82));
        l.keyCol = vec3f(3.5, 3.25, 2.7);
        l.fillDir = normalize(vec3f(0.4, 0.8, 0.45));
        l.fillCol = vec3f(0.45, 0.54, 0.58);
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
        l.keyDir = normalize(vec3f(0.56, 0.76, 0.33));
        l.keyCol = vec3f(2.55, 2.42, 2.2);
        l.fillDir = normalize(vec3f(-0.72, 0.46, 0.52));
        l.fillCol = vec3f(0.48, 0.58, 0.64);
        l.backDir = normalize(vec3f(-0.20, -0.45, -0.87));
        l.backCol = vec3f(1.50, 1.42, 1.12);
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
    let hubMask = attr.w;

    let detailFade = clamp(1.0 - pxScale * t * 180.0, 0.0, 1.0);
    let micro = (vnoise(p.xz * 85.0) - 0.5) * detailFade;

    let L = getLighting();

    let topCol = vec3f(0.11, 0.255, 0.175);
    let botCol = vec3f(0.21, 0.315, 0.215);
    let veinCol = vec3f(0.34, 0.43, 0.21);
    let hubCol = vec3f(0.46, 0.48, 0.24);
    let petCol = vec3f(0.22, 0.29, 0.14);

    var albedo = mix(botCol, topCol, step(0.0, side));
    albedo = mix(albedo, veinCol, veinMask * 0.50);
    albedo = mix(albedo, hubCol, hubMask * 0.72);
    albedo = albedo + micro * 0.02;
    if (part > 0.5) { albedo = petCol + micro * 0.02; }

    var rough = select(mix(0.68, 0.74, veinMask), mix(0.56, 0.64, veinMask), side > 0.0);
    if (part > 0.5) { rough = 0.54; }
    let F0 = 0.028;

    let sh = softShadow(p + Nf * 0.004, L.keyDir, 0.01, 1.3);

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

    let waxSheen = pow(1.0 - NoV, 3.2) * select(0.0, 1.0, side > 0.0 && part < 0.5);
    let bloom = vec3f(0.32, 0.44, 0.40) * waxSheen * (0.20 + 0.35 * NoL * sh);

    let sigma = vec3f(19.0, 9.5, 38.0) * select(1.0, 6.0, part > 0.5);
    let pathLen = thick / max(abs(dot(Nf, L.backDir)), 0.35);
    let trans = exp(-sigma * pathLen);
    let backWrap = max(dot(-Nf, L.backDir), 0.0) * 0.72 + 0.20 * pow(max(dot(V, -L.backDir), 0.0), 3.0);
    let keyBackWrap = max(dot(-Nf, L.keyDir), 0.0) * 0.42;
    var sss = albedo * trans * (L.backCol * backWrap * 0.80 + L.keyCol * keyBackWrap * 0.35);
    sss = sss * mix(1.0, 0.45, veinMask);

    let amb = albedo * mix(vec3f(0.05, 0.07, 0.065), vec3f(0.13, 0.16, 0.16), Nf.y * 0.5 + 0.5);
    return amb + diff + spec + bloom + fill + sss;
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    let res = select(vec2f(960.0, 720.0), u.res, u.res.x > 1.0 && u.res.y > 1.0);
    var uv = (fc - 0.5 * res) / res.y;
    if (u.cam_mode == 1) { uv = uv * 0.4; }

    let camPos = vec3f(2.25, 1.3, -0.65);
    let camTar = vec3f(0.0, 0.04, 0.0);
    let fov = 38.0;

    let ww = normalize(camTar - camPos);
    let up = select(vec3f(0.0, 1.0, 0.0), vec3f(0.0, 0.0, 1.0), abs(ww.y) > 0.98);
    let uu = normalize(cross(ww, up));
    let vv = cross(uu, ww);
    let fl = 0.5 / tan(fov * PI / 360.0);
    let rd = normalize(uu * uv.x + vv * uv.y + ww * fl);
    let pxScale = 1.0 / (res.y * fl);

    let L = getLighting();
    var col = mix(L.bgBot, L.bgTop, smoothstep(-0.45, 0.55, uv.y)) * (1.0 - 0.25 * dot(uv, uv));

    let box = boxIntersect(camPos, rd, vec3f(-0.96, -0.82, -0.96), vec3f(0.96, 0.72, 0.96));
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
