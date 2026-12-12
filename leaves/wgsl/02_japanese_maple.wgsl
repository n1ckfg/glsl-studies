// Japanese maple leaf
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-leaves-lib-02-japanese-maple
// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Ported from leaves/lib/02_japanese_maple.glsl. Optional studio camera and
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

const ANG = array<f32, 7>(0.02, 0.60, -0.62, 1.22, -1.25, 1.88, -1.92);
const LEN = array<f32, 7>(0.96, 0.86, 0.84, 0.68, 0.65, 0.42, 0.40);
const WID = array<f32, 7>(0.127, 0.110, 0.108, 0.091, 0.093, 0.064, 0.060);
const CRV = array<f32, 7>(0.025, 0.045, -0.040, 0.055, -0.050, 0.040, -0.035);

fn evalMapleLobes(
    p: vec2f,
    dPlan: ptr<function, f32>,
    veinMask: ptr<function, f32>,
    vHeight: ptr<function, f32>,
    tipMask: ptr<function, f32>,
    camber: ptr<function, f32>,
) {
    *dPlan = 1e5;
    *veinMask = 0.0;
    *vHeight = 0.0;
    *tipMask = 0.0;
    *camber = 0.0;
    var wSum = 1e-5;

    for (var i: i32 = 0; i < 7; i = i + 1) {
        let ca = cos(ANG[i]);
        let sa = sin(ANG[i]);
        var uu = p.y * ca + p.x * sa;
        var v = p.x * ca - p.y * sa;
        let L = LEN[i];
        let s = clamp(uu / L, 0.0, 1.0);
        v = v - CRV[i] * s * s;

        let wBase = sin(pow(s, 0.72) * PI);
        let acuminate = mix(1.0, 0.42, smoothstep(0.55, 0.96, s));
        var halfW = WID[i] * wBase * acuminate + 0.012 * (1.0 - smoothstep(0.0, 0.22, s));

        let serrFade = smoothstep(0.14, 0.30, s) * smoothstep(-0.96, -0.78, -s);
        let phase = s * 11.5 * PI;
        let tooth1 = pow(0.5 + 0.5 * sin(phase - 0.55 * sin(phase)), 1.6);
        let tooth2 = 0.42 * pow(0.5 + 0.5 * sin(phase * 2.0 + 0.4), 1.4);
        let serr = (tooth1 + tooth2) * 0.026 * (WID[i] / 0.155) * serrFade;
        halfW = halfW + serr;

        let du = max(-uu, uu - L);
        let dv = abs(v) - halfW;
        var dLobe = max(du, dv);
        if (du > 0.0 && dv > 0.0) { dLobe = length(vec2f(du, dv)); }

        *dPlan = smin(*dPlan, dLobe, 0.026);

        let w = exp(-max(dLobe, 0.0) * 18.0) * smoothstep(-0.04, 0.06, uu);
        *tipMask = *tipMask + w * smoothstep(0.52, 0.95, s);

        let vFold = 0.022 * abs(v) / max(WID[i], 0.05) * smoothstep(0.0, 0.3, s) * (1.0 - 0.5 * s);
        let lArch = 0.085 * sin(s * PI * 0.85) - 0.11 * s * s * s * (L / 0.96);
        *camber = *camber + w * (vFold + lArch);
        wSum = wSum + w;

        if (uu > -0.02 && uu < L * 0.98 && abs(v) < halfW) {
            let mw = mix(0.011, 0.0020, s);
            let mMask = exp(-(v * v) / (mw * mw));
            *veinMask = max(*veinMask, mMask);
            *vHeight = max(*vHeight, mMask * mix(0.0065, 0.0012, s));

            let secCoord = uu * 16.5 - abs(v) * 14.0 - 1.5 * abs(v) * abs(v);
            let secWave = abs(fract(secCoord) - 0.5);
            let secW = mix(0.065, 0.035, s);
            var secMask = exp(-(secWave * secWave) / (secW * secW))
                * smoothstep(0.06, 0.22, s) * smoothstep(-0.94, -0.72, -s)
                * smoothstep(0.005, 0.022, abs(v)) * (1.0 - smoothstep(halfW * 0.75, halfW + 0.01, abs(v)));
            secMask = secMask * (1.0 - smoothstep(0.19, 0.30, abs(v) / max(uu, 0.02)));
            *veinMask = max(*veinMask, secMask * 0.62);
            *vHeight = max(*vHeight, secMask * 0.0013);
        }
    }

    let dHub = length(p - vec2f(0.0, 0.02)) - 0.065;
    *dPlan = smin(*dPlan, dHub, 0.025);

    *tipMask = *tipMask / wSum;
    *camber = *camber / wSum;
}

fn petioleSDF(p: vec3f) -> f32 {
    let zc = clamp(p.z, -0.78, 0.03);
    let s = clamp(-zc / 0.78, 0.0, 1.0);
    let cl = vec3f(-0.04 * s * s, -0.15 * s * s - 0.015 * s, zc);
    let rad = mix(0.017, 0.010, s) + 0.004 * smoothstep(0.85, 1.0, s);
    return length(p - cl) - rad;
}

fn leafSDF(p: vec3f, attr: ptr<function, vec4f>) -> vec2f {
    let po = p - vec3f(0.0, 0.0, -0.12);
    var dPlan = 0.0;
    var veinMask = 0.0;
    var vHeight = 0.0;
    var tipMask = 0.0;
    var camber = 0.0;
    evalMapleLobes(po.xz, &dPlan, &veinMask, &vHeight, &tipMask, &camber);

    let halfT = mix(0.0075, 0.0032, tipMask) + vHeight * 0.75;
    let dy = po.y - camber;
    let ridge = vHeight * select(1.0, 0.45, dy >= 0.0);
    let dSlab = abs(dy) - (halfT + ridge);

    let w = vec2f(dPlan, dSlab);
    let dBlade = (min(max(w.x, w.y), 0.0) + length(max(w, vec2f(0.0))) - 0.0018) * 0.76;

    let dPet = petioleSDF(po);
    let d = smin(dBlade, dPet, 0.018);
    let part = select(0.0, 1.0, dPet < dBlade);

    *attr = vec4f(veinMask, sign(dy + 1e-6), halfT * 2.0, tipMask);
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
        if (h < 0.0005) { return 0.0; }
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
    l.bgTop = vec3f(0.11, 0.11, 0.12);
    l.bgBot = vec3f(0.042, 0.040, 0.045);
    var preset = 0;
    if (u.light_mode == 2) { preset = 2; }
    if (u.light_mode == 3) { preset = 1; }
    if (preset == 1) {
        l.keyDir = normalize(vec3f(-0.15, -0.65, -0.74));
        l.keyCol = vec3f(3.6, 3.2, 2.6);
        l.fillDir = normalize(vec3f(0.4, 0.8, 0.45));
        l.fillCol = vec3f(0.45, 0.50, 0.56);
        l.backDir = l.keyDir;
        l.backCol = l.keyCol * 1.3;
    } else if (preset == 2) {
        l.keyDir = normalize(vec3f(0.92, 0.24, 0.30));
        l.keyCol = vec3f(2.9, 2.7, 2.35);
        l.fillDir = normalize(vec3f(-0.6, 0.55, -0.55));
        l.fillCol = vec3f(0.32, 0.38, 0.44);
        l.backDir = normalize(vec3f(-0.7, -0.25, -0.65));
        l.backCol = vec3f(0.75, 0.65, 0.5);
    } else {
        l.keyDir = normalize(vec3f(0.52, 0.80, 0.28));
        l.keyCol = vec3f(2.6, 2.45, 2.2);
        l.fillDir = normalize(vec3f(-0.72, 0.48, 0.50));
        l.fillCol = vec3f(0.48, 0.54, 0.60);
        l.backDir = normalize(vec3f(-0.22, -0.55, -0.80));
        l.backCol = vec3f(1.65, 1.45, 1.15);
    }
    return l;
}

fn shadeLeaf(ro: vec3f, rd: vec3f, t: f32, part: f32, attr: vec4f, pxScale: f32) -> vec3f {
    let p = ro + rd * t;
    let eps = clamp(t * pxScale * 0.72, 0.00045, 0.0028);
    let N = leafNormal(p, eps);
    let V = -rd;
    let side = attr.y;
    let Nf = faceForward(N, rd, N);

    let veinMask = attr.x;
    let thick = attr.z;
    let tipMask = attr.w;

    let detailFade = clamp(1.0 - pxScale * t * 180.0, 0.0, 1.0);
    let micro = (vnoise(p.xz * 90.0) - 0.5) * detailFade;

    let L = getLighting();

    let topBody = vec3f(0.28, 0.045, 0.038);
    let topTip = vec3f(0.62, 0.145, 0.055);
    let botBody = vec3f(0.32, 0.085, 0.075);
    let botTip = vec3f(0.58, 0.185, 0.095);
    let veinCol = vec3f(0.45, 0.11, 0.06);
    let petCol = vec3f(0.36, 0.09, 0.06);

    var albedo = mix(mix(botBody, botTip, tipMask), mix(topBody, topTip, tipMask), step(0.0, side));
    albedo = mix(albedo, veinCol, veinMask * 0.42);
    albedo = albedo + micro * 0.022;
    if (part > 0.5) { albedo = petCol + micro * 0.015; }

    var rough = select(mix(0.60, 0.68, veinMask), mix(0.45, 0.51, veinMask), side > 0.0);
    if (part > 0.5) { rough = 0.48; }
    let F0 = select(0.022, 0.040, side > 0.0);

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

    let sigma = vec3f(8.0, 38.0, 52.0) * select(1.0, 6.0, part > 0.5);
    let pathLen = thick / max(abs(dot(Nf, L.backDir)), 0.35);
    let trans = exp(-sigma * pathLen);
    let backWrap = max(dot(-Nf, L.backDir), 0.0) * 0.80 + 0.22 * pow(max(dot(V, -L.backDir), 0.0), 3.0);
    let keyBackWrap = max(dot(-Nf, L.keyDir), 0.0) * 0.50;
    var sss = mix(albedo, vec3f(0.85, 0.20, 0.06), 0.45) * trans * (L.backCol * backWrap * 0.90 + L.keyCol * keyBackWrap * 0.40);
    sss = sss * mix(1.0, 0.55, veinMask);

    let amb = albedo * mix(vec3f(0.055, 0.05, 0.055), vec3f(0.14, 0.13, 0.14), Nf.y * 0.5 + 0.5);
    return amb + diff + spec + fill + sss;
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    let res = select(vec2f(960.0, 720.0), u.res, u.res.x > 1.0 && u.res.y > 1.0);
    var uv = (fc - 0.5 * res) / res.y;
    if (u.cam_mode == 1) { uv = uv * 0.4; }

    let camPos = vec3f(0.30, 2.52, -1.42);
    let camTar = vec3f(0.0, 0.0, -0.12);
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

    let box = boxIntersect(camPos, rd, vec3f(-0.92, -0.32, -0.96), vec3f(0.92, 0.26, 0.92));
    if (box.y > max(box.x, 0.0)) {
        var t = max(box.x, 0.001);
        let tMax = box.y;
        var prevT = t;
        var attr = vec4f(0.0);
        var hit = vec2f(1e5, 0.0);
        var found = false;

        for (var i: i32 = 0; i < 128; i = i + 1) {
            hit = leafSDF(camPos + rd * t, &attr);
            if (hit.x < 0.0005) { found = true; break; }
            prevT = t;
            t = t + max(hit.x, 0.0022);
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
