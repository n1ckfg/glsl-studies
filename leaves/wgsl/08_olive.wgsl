// Olive leaf
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-leaves-lib-08-olive
// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Ported from leaves/lib/08_olive.glsl. Optional studio camera and light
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

fn evalOliveBlade(
    p: vec2f,
    dPlan: ptr<function, f32>,
    veinMask: ptr<function, f32>,
    vHeight: ptr<function, f32>,
    uNorm: ptr<function, f32>,
    qx: ptr<function, f32>,
) {
    let uu = clamp((p.y + 0.76) / 1.66, 0.0, 1.0);
    *uNorm = uu;
    let midX = 0.022 * sin(uu * PI * 1.05 - 0.15);
    let x = p.x - midX;

    let env = sin(pow(uu, 0.88) * PI);
    var halfW = 0.185 * pow(max(env, 0.0), 0.82);
    halfW = halfW + 0.003 * sin(uu * 15.0 + 0.4) * sin(uu * PI);

    let dX = abs(x) - halfW;
    let dZ = max(-0.76 - p.y, p.y - 0.90);
    var d = max(dX, dZ);
    if (dX > 0.0 && dZ > 0.0) { d = length(vec2f(dX, dZ)); }
    d = d * 0.88;

    *qx = clamp(abs(x) / max(halfW, 0.018), 0.0, 1.0);

    let midW = mix(0.015, 0.0032, pow(uu, 0.85));
    let midM = exp(-(x * x) / (midW * midW)) * smoothstep(-0.02, 0.04, uu) * smoothstep(-1.0, -0.95, -uu);

    let secU = uu * 13.0 - 0.85 * (*qx);
    let secD = abs(fract(secU) - 0.5);
    let secM = exp(-(secD * secD) / 0.0032) * smoothstep(0.08, 0.22, uu) * smoothstep(-0.92, -0.76, -uu)
               * smoothstep(0.08, 0.20, *qx) * smoothstep(-0.88, -0.65, -*qx) * 0.22;

    *veinMask = clamp(max(midM, secM), 0.0, 1.0);
    *vHeight = midM * mix(0.011, 0.0022, uu) + secM * 0.0014;
    *dPlan = d;
}

fn petioleSDF(p: vec3f) -> f32 {
    let zc = clamp(p.z, -0.96, -0.72);
    let s = clamp((-0.72 - zc) / 0.24, 0.0, 1.0);
    let cl = vec3f(-0.012 * s, -0.045 * s * s - 0.015 * s, zc);
    let rad = mix(0.016, 0.013, s) + 0.003 * smoothstep(0.75, 1.0, s);
    return length(p - cl) - rad;
}

fn leafSDF(p: vec3f, attr: ptr<function, vec4f>) -> vec2f {
    let uApprox = clamp((p.z + 0.76) / 1.66, 0.0, 1.0);
    let twistAng = 0.42 + 0.58 * (uApprox - 0.45);
    let ct = cos(twistAng);
    let st = sin(twistAng);
    let xy = mat2x2f(ct, -st, st, ct) * p.xy;
    let q = vec3f(xy.x, xy.y, p.z);

    var dPlan = 0.0;
    var veinMask = 0.0;
    var vHeight = 0.0;
    var uNorm = 0.0;
    var qx = 0.0;
    evalOliveBlade(q.xz, &dPlan, &veinMask, &vHeight, &uNorm, &qx);

    let arch = 0.14 * sin(uNorm * PI * 0.90) - 0.05 * uNorm * uNorm;
    let vTrough = 0.016 * qx * (1.0 - 0.3 * uNorm);
    let rollDown = -0.042 * pow(qx, 2.4) * sin(uNorm * PI);
    let ym = arch + vTrough + rollDown;

    let halfT = mix(0.011, 0.0055, uNorm) + vHeight * 0.45;
    let dy = q.y - ym;
    let ridge = select(vHeight * 1.45, -vHeight * 0.15, dy >= 0.0);
    let dSlab = abs(dy) - max(halfT + ridge, 0.0038);

    let w = vec2f(dPlan, dSlab);
    let dBlade = (min(max(w.x, w.y), 0.0) + length(max(w, vec2f(0.0))) - 0.0024) * 0.76;

    let dPet = petioleSDF(q);
    let d = smin(dBlade, dPet, 0.018);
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
        if (h < 0.0005) { return 0.0; }
        res = min(res, 10.0 * h / t);
        t = t + clamp(h, 0.007, 0.07);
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
    l.bgTop = vec3f(0.11, 0.12, 0.115);
    l.bgBot = vec3f(0.042, 0.046, 0.044);
    var preset = 0;
    if (u.light_mode == 2) { preset = 2; }
    if (u.light_mode == 3) { preset = 1; }
    if (preset == 1) {
        l.keyDir = normalize(vec3f(-0.15, -0.60, -0.78));
        l.keyCol = vec3f(3.5, 3.3, 2.75);
        l.fillDir = normalize(vec3f(0.4, 0.8, 0.45));
        l.fillCol = vec3f(0.45, 0.52, 0.58);
        l.backDir = l.keyDir;
        l.backCol = l.keyCol * 1.25;
    } else if (preset == 2) {
        l.keyDir = normalize(vec3f(0.92, 0.24, 0.30));
        l.keyCol = vec3f(2.9, 2.75, 2.4);
        l.fillDir = normalize(vec3f(-0.6, 0.55, -0.55));
        l.fillCol = vec3f(0.35, 0.40, 0.45);
        l.backDir = normalize(vec3f(-0.7, -0.25, -0.65));
        l.backCol = vec3f(0.7, 0.65, 0.5);
    } else {
        l.keyDir = normalize(vec3f(0.52, 0.78, 0.34));
        l.keyCol = vec3f(2.55, 2.45, 2.22);
        l.fillDir = normalize(vec3f(-0.72, 0.45, 0.52));
        l.fillCol = vec3f(0.52, 0.58, 0.62);
        l.backDir = normalize(vec3f(-0.25, -0.55, -0.79));
        l.backCol = vec3f(1.35, 1.30, 1.08);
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
    let uNorm = attr.w;

    let detailFade = clamp(1.0 - pxScale * t * 180.0, 0.0, 1.0);
    let scaleNoise = (vnoise(p.xz * 130.0) - 0.5) * detailFade;

    let L = getLighting();

    let topCol = vec3f(0.105, 0.165, 0.082);
    let botCol = vec3f(0.42, 0.47, 0.37) + scaleNoise * 0.04;
    let topVein = vec3f(0.26, 0.31, 0.17);
    let botVein = vec3f(0.35, 0.40, 0.28);
    let petCol = vec3f(0.28, 0.31, 0.20);

    var albedo = select(mix(botCol, botVein, veinMask * 0.35), mix(topCol, topVein, veinMask * 0.55), side > 0.0);
    if (part > 0.5) { albedo = petCol; }

    var rough = select(0.78, mix(0.32, 0.44, veinMask), side > 0.0);
    if (part > 0.5) { rough = 0.62; }
    let F0 = select(0.020, 0.036, side > 0.0);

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

    var sheen = vec3f(0.0);
    if (side < 0.0 && part < 0.5) {
        sheen = vec3f(0.55, 0.60, 0.52) * pow(1.0 - NoV, 2.6) * (0.18 + 0.35 * NoL * sh);
    }

    let sigma = vec3f(28.0, 16.0, 58.0) * select(1.0, 6.0, part > 0.5);
    let pathLen = thick / max(abs(dot(Nf, L.backDir)), 0.35);
    let trans = exp(-sigma * pathLen);
    let backWrap = max(dot(-Nf, L.backDir), 0.0) * 0.70 + 0.18 * pow(max(dot(V, -L.backDir), 0.0), 3.0);
    let sss = vec3f(0.24, 0.30, 0.12) * trans * L.backCol * backWrap * 0.60 * mix(1.0, 0.40, veinMask);

    let amb = albedo * mix(vec3f(0.055, 0.062, 0.055), vec3f(0.14, 0.155, 0.145), Nf.y * 0.5 + 0.5);
    return amb + diff + spec + sheen + fill + sss;
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    let res = select(vec2f(960.0, 720.0), u.res, u.res.x > 1.0 && u.res.y > 1.0);
    var uv = (fc - 0.5 * res) / res.y;
    if (u.cam_mode == 1) { uv = uv * 0.4; }

    let camPos = vec3f(1.26, 1.64, -1.35);
    let camTar = vec3f(0.0, 0.02, -0.09);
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

    let box = boxIntersect(camPos, rd, vec3f(-0.42, -0.32, -1.04), vec3f(0.42, 0.34, 0.98));
    if (box.y > max(box.x, 0.0)) {
        var t = max(box.x, 0.001);
        let tMax = box.y;
        var prevT = t;
        var attr = vec4f(0.0);
        var hit = vec2f(1e5, 0.0);
        var found = false;

        for (var i: i32 = 0; i < 72; i = i + 1) {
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
