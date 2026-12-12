// Carbon-fibre tow
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-fibres-lib-07-carbon-fibre-tow
// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Ported from fibres/lib/07_carbon_fibre_tow.glsl. Reference camera and hero
// light values come from fibres/README.md.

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
const NUM_SPLITS: i32 = 38;

const OFF = array<f32, 5>(-0.19, -0.095, 0.0, 0.092, 0.185);
const WID = array<f32, 5>(0.044, 0.052, 0.058, 0.048, 0.042);
const THK = array<f32, 5>(0.017, 0.021, 0.023, 0.019, 0.016);
const FAN_W = array<f32, 5>(-0.22, -0.10, 0.01, 0.11, 0.24);
const FAN_H = array<f32, 5>(0.08, -0.05, 0.03, -0.07, 0.06);
const END_U = array<f32, 5>(0.88, 0.96, 1.00, 0.93, 0.85);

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

fn vnoise1(x: f32) -> f32 {
    let i = floor(x);
    var f = x - i;
    f = f * f * (3.0 - 2.0 * f);
    return mix(hash11(i), hash11(i + 1.0), f);
}

fn towSpine(
    x: f32,
    c: ptr<function, vec3f>,
    T: ptr<function, vec3f>,
    B: ptr<function, vec3f>,
    N: ptr<function, vec3f>,
) {
    let uu = clamp((x + 1.10) / 2.05, 0.0, 1.0);
    let y = 0.14 * sin(x * 1.65 + 0.35) - 0.05 * x;
    let z = 0.11 * cos(x * 1.45 - 0.25) - 0.04;
    let dy = 0.14 * 1.65 * cos(x * 1.65 + 0.35) - 0.05;
    let dz = -0.11 * 1.45 * sin(x * 1.45 - 0.25);

    *c = vec3f(x, y, z);
    *T = normalize(vec3f(1.0, dy, dz));

    let twist = -0.58 + uu * 1.65 + 0.12 * sin(uu * PI * 2.0 + u.seed);
    let up0 = vec3f(0.0, 1.0, 0.0);
    let b0 = normalize(cross(*T, up0));
    let n0 = cross(b0, *T);

    let ct = cos(twist);
    let st = sin(twist);
    *B = b0 * ct + n0 * st;
    *N = -b0 * st + n0 * ct;
}

fn subBundleDist(wh: vec2f, halfW: f32, halfH: f32) -> f32 {
    let q = abs(wh) - vec2f(max(halfW - halfH, 0.0), 0.0);
    return length(max(q, vec2f(0.0))) + min(max(q.x, q.y), 0.0) - halfH;
}

fn towSDF(
    p: vec3f,
    outTan: ptr<function, vec3f>,
    outSubId: ptr<function, f32>,
    outCrevice: ptr<function, f32>,
    outFilamentCoord: ptr<function, f32>,
) -> f32 {
    let xClamped = clamp(p.x, -1.12, 0.72);
    var c = vec3f(0.0);
    var T = vec3f(0.0);
    var B = vec3f(0.0);
    var N = vec3f(0.0);
    towSpine(xClamped, &c, &T, &B, &N);

    let dVec = p - c;
    let w = dot(dVec, B);
    let h = dot(dVec, N);

    let uu = clamp((xClamped + 1.12) / 1.84, 0.0, 1.0);
    let countVar = 1.0 + 0.16 * sin(uu * 7.5 + u.seed * 3.1) + 0.08 * cos(uu * 13.0);
    let splay = smoothstep(0.50, 1.0, uu);
    let splay2 = splay * splay;

    var bestD = 1e5;
    var secondD = 1e5;
    var bestId = 0.0;
    var bestFil = 0.0;
    var bestTan = T;

    for (var i: i32 = 0; i < 5; i = i + 1) {
        let fi = f32(i);
        let jitter = (hash11(fi * 7.3 + u.seed * 11.7) - 0.5) * 0.025;
        let wCenter = OFF[i] * countVar + FAN_W[i] * splay2 + jitter * splay;
        let hCenter = FAN_H[i] * splay2 + 0.012 * sin(uu * 5.0 + fi * 1.9);

        let tipFade = smoothstep(END_U[i], END_U[i] - 0.22, uu);
        let hw = WID[i] * countVar * mix(0.62, 1.0, tipFade);
        let hh = THK[i] * mix(0.45, 1.0, tipFade);

        let xEnd = mix(-1.12, 0.72, END_U[i]);
        let endCap = max(p.x - xEnd, -1.12 - p.x);

        let localWH = vec2f(w - wCenter, h - hCenter);
        let d2 = subBundleDist(localWH, hw, hh);
        let dSub = select(max(d2, endCap), length(vec2f(max(d2, 0.0), endCap)), endCap > 0.0);

        let filCoord = localWH.x * 260.0 + fi * 37.0 + sin(uu * 6.0 + fi) * 2.0;
        let micro = sin(filCoord) * 0.0009 + sin(filCoord * 2.13 + 1.3) * 0.00045;
        let dSubJ = dSub + micro;

        let dSplay = 2.0 * splay * (1.0 / 0.92);
        let subTan = normalize(T + B * (FAN_W[i] * dSplay * 0.55) + N * (FAN_H[i] * dSplay * 0.55));

        if (dSubJ < bestD) {
            secondD = bestD;
            bestD = dSubJ;
            bestId = fi;
            bestFil = filCoord;
            bestTan = subTan;
        } else if (dSubJ < secondD) {
            secondD = dSubJ;
        }
    }

    var dClamp = 1e5;
    {
        var c0 = vec3f(0.0);
        var T0 = vec3f(0.0);
        var B0 = vec3f(0.0);
        var N0 = vec3f(0.0);
        towSpine(-1.05, &c0, &T0, &B0, &N0);
        let q0 = p - c0;
        let lx = dot(q0, T0);
        let lw = dot(q0, B0);
        let lh = dot(q0, N0);
        let dBand = max(abs(lx) - 0.075, subBundleDist(vec2f(lw, lh), 0.245, 0.042));
        dClamp = dBand;
        if (dClamp < bestD) {
            bestD = dClamp;
            bestId = 9.0;
            bestTan = B0;
        }
    }

    *outTan = bestTan;
    *outSubId = bestId;
    *outCrevice = smoothstep(0.0, 0.032, secondD - bestD);
    *outFilamentCoord = bestFil;
    return bestD;
}

fn towSDFOnly(p: vec3f) -> f32 {
    var t = vec3f(0.0);
    var id = 0.0;
    var cr = 0.0;
    var fc = 0.0;
    return towSDF(p, &t, &id, &cr, &fc);
}

fn towNormal(p: vec3f) -> vec3f {
    let e = vec2f(0.0014, -0.0014);
    return normalize(
        e.xyy * towSDFOnly(p + e.xyy) +
        e.yyx * towSDFOnly(p + e.yyx) +
        e.yxy * towSDFOnly(p + e.yxy) +
        e.xxx * towSDFOnly(p + e.xxx)
    );
}

fn evalSplitFilament(
    id: i32,
    s: f32,
    seed: f32,
    tangent: ptr<function, vec3f>,
    rad: ptr<function, f32>,
) -> vec3f {
    let fid = f32(id);
    let r1 = hash31(fid * 3.17 + seed * 17.3 + 1.9);
    let r2 = hash31(fid * 7.41 + seed * 23.1 + 5.3);

    let sub = id % 5;

    let isStray = id < 8;
    let xStart = select(mix(0.10, 0.45, r1.x), mix(-0.65, 0.05, r1.x), isStray);
    let len = select(mix(0.58, 0.98, r1.y), mix(0.55, 0.95, r1.y), isStray);

    var c0 = vec3f(0.0);
    var T0 = vec3f(0.0);
    var B0 = vec3f(0.0);
    var N0 = vec3f(0.0);
    towSpine(xStart, &c0, &T0, &B0, &N0);
    let u0 = clamp((xStart + 1.12) / 1.84, 0.0, 1.0);
    let sp0 = smoothstep(0.50, 1.0, u0);
    let w0 = OFF[sub] + FAN_W[sub] * sp0 * sp0 + (r1.z - 0.5) * 0.055;
    let h0 = FAN_H[sub] * sp0 * sp0 + (r2.x - 0.5) * 0.022;
    let p0 = c0 + B0 * w0 + N0 * h0;

    let xMid = min(xStart + len * 0.48, 0.72);
    var cM = vec3f(0.0);
    var TM = vec3f(0.0);
    var BM = vec3f(0.0);
    var NM = vec3f(0.0);
    towSpine(xMid, &cM, &TM, &BM, &NM);
    let peelW = (r2.y - 0.5) * select(0.34, 0.18, isStray) + FAN_W[sub] * 0.45;
    let peelH = (r2.z - 0.5) * select(0.24, 0.12, isStray) + FAN_H[sub] * 0.45;
    let p1 = p0 + T0 * (len * 0.48) + BM * (peelW * 0.35) + NM * (peelH * 0.35);

    let p2 = p0 + normalize(TM + BM * (peelW * 0.55) + NM * (peelH * 0.55)) * len
            + vec3f(0.0, (r1.z - 0.5) * 0.08, (r2.x - 0.5) * 0.08);

    let om = 1.0 - s;
    let pos = om * om * p0 + 2.0 * om * s * p1 + s * s * p2;
    let dpos = 2.0 * om * (p1 - p0) + 2.0 * s * (p2 - p1);
    *tangent = normalize(dpos + vec3f(1e-6));

    let rBase = select(mix(0.0038, 0.0020, r2.z), 0.0028, isStray);
    *rad = rBase * mix(1.0, 0.42, s * s);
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
    let diff = (ro + rd * t) - (a + ab * uu);
    return vec3f(length(diff), t, uu);
}

fn fibreCoverage(dist: f32, rad: f32, pxWorld: f32) -> f32 {
    let halfW = max(rad, 0.55 * pxWorld);
    let edge = smoothstep(halfW + 0.65 * pxWorld, halfW - 0.65 * pxWorld, dist);
    let thin = clamp((2.0 * rad) / max(pxWorld, 1e-5), 0.0, 1.0);
    return edge * pow(thin, 0.78);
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
        rig.keyDir = normalize(vec3f(0.28, 0.62, 0.73));
        rig.keyCol = vec3f(1.00, 0.98, 0.96) * 3.6 * mKey;
        rig.fillDir = normalize(vec3f(-0.68, 0.32, 0.66));
        rig.fillCol = vec3f(0.55, 0.68, 0.88) * 0.55 * mFill;
        rig.rimDir = normalize(vec3f(0.0, 0.2, -1.0));
        rig.rimCol = vec3f(0.0);
    } else if (preset == 2) {
        rig.keyDir = normalize(vec3f(0.94, 0.24, 0.24));
        rig.keyCol = vec3f(1.00, 0.94, 0.86) * 4.2 * mKey;
        rig.fillDir = normalize(vec3f(-0.75, 0.35, 0.55));
        rig.fillCol = vec3f(0.42, 0.56, 0.78) * 0.35 * mFill;
        rig.rimDir = normalize(vec3f(-0.88, 0.22, -0.42));
        rig.rimCol = vec3f(0.85, 0.92, 1.00) * 0.65 * mRim;
    } else if (preset == 3) {
        rig.keyDir = normalize(vec3f(-0.20, 0.42, -0.88));
        rig.keyCol = vec3f(0.95, 0.98, 1.00) * (3.8 + 1.4 * rimBoost) * mKey;
        rig.fillDir = normalize(vec3f(0.35, 0.35, 0.86));
        rig.fillCol = vec3f(0.45, 0.56, 0.72) * 0.30 * mFill;
        rig.rimDir = normalize(vec3f(0.42, -0.25, -0.87));
        rig.rimCol = vec3f(0.92, 0.95, 1.00) * (1.8 + 0.9 * rimBoost) * mRim;
    } else {
        rig.keyDir = normalize(vec3f(0.38, 0.66, 0.64));
        rig.keyCol = vec3f(1.00, 0.97, 0.94) * 3.5 * mKey;
        rig.fillDir = normalize(vec3f(-0.72, 0.25, 0.64));
        rig.fillCol = vec3f(0.48, 0.62, 0.86) * 0.48 * mFill;
        rig.rimDir = normalize(vec3f(-0.32, 0.48, -0.82));
        rig.rimCol = vec3f(0.88, 0.94, 1.00) * (2.2 + 1.2 * rimBoost) * mRim;
    }
    return rig;
}

fn softShadowTow(p: vec3f, L: vec3f) -> f32 {
    var t = 0.014;
    var res = 1.0;
    for (var i: i32 = 0; i < 18; i = i + 1) {
        let d = towSDFOnly(p + L * t);
        if (d < 0.001) { return 0.05; }
        res = min(res, 12.0 * d / t);
        t = t + clamp(d, 0.012, 0.12);
        if (t > 1.0) { break; }
    }
    return clamp(res, 0.05, 1.0);
}

fn shadeCarbon(p: vec3f, T: vec3f, N: vec3f, V: vec3f, rough: f32, filJitter: f32, ao: f32, isCylinder: bool, rig: LightRig) -> vec3f {
    let albedo = vec3f(0.014, 0.015, 0.017) * (0.85 + 0.30 * filJitter);
    let F0 = vec3f(0.17, 0.185, 0.21);

    var col = vec3f(0.0);
    for (var i: i32 = 0; i < 3; i = i + 1) {
        var L = rig.keyDir;
        var lc = rig.keyCol;
        if (i == 1) { L = rig.fillDir; lc = rig.fillCol; }
        if (i == 2) { L = rig.rimDir; lc = rig.rimCol; }
        if (dot(lc, lc) < 1e-6) { continue; }

        let sh = select(1.0, softShadowTow(p + N * 0.004, L), i == 0);
        let H = normalize(L + V);
        let th = dot(T, H);

        let beta1 = rough * (0.85 + 0.30 * filJitter);
        let beta2 = beta1 * 2.6;
        let lobe1 = exp(-0.5 * (th * th) / (beta1 * beta1)) / (beta1 * 2.5066);
        let lobe2 = exp(-0.5 * (th * th) / (beta2 * beta2)) / (beta2 * 2.5066);

        var geom = 1.0;
        var fresnelDot = max(dot(H, V), 0.0);
        if (isCylinder) {
            let cI = sqrt(max(1.0 - dot(L, T) * dot(L, T), 0.0));
            geom = cI;
            fresnelDot = max(dot(L, H), 0.0);
        } else {
            let nl = max(dot(N, L), 0.0);
            let wrapNL = clamp((dot(N, L) + 0.22) / 1.22, 0.0, 1.0);
            geom = mix(nl, wrapNL, 0.45);
        }

        let F = F0 + (vec3f(1.0) - F0) * pow(1.0 - fresnelDot, 5.0);
        let spec = F * (0.48 * lobe1 + 0.16 * lobe2) * geom * (0.78 + 0.44 * filJitter) * select(1.0, 0.55, isCylinder);
        let diff = albedo * geom * 0.32;
        col = col + (diff + spec) * lc * sh * ao;
    }

    let nv = select(max(dot(N, V), 0.02), sqrt(max(1.0 - dot(V, T) * dot(V, T), 0.0)), isCylinder);
    let envF = F0 + (vec3f(1.0) - F0) * pow(1.0 - nv, 4.0);
    col = col + envF * vec3f(0.018, 0.022, 0.028) * ao;
    return col;
}

fn shadeClamp(p: vec3f, N: vec3f, V: vec3f, rig: LightRig) -> vec3f {
    let albedo = vec3f(0.022, 0.024, 0.028);
    var col = vec3f(0.0);
    for (var i: i32 = 0; i < 3; i = i + 1) {
        var L = rig.keyDir;
        var lc = rig.keyCol;
        if (i == 1) { L = rig.fillDir; lc = rig.fillCol; }
        if (i == 2) { L = rig.rimDir; lc = rig.rimCol; }
        if (dot(lc, lc) < 1e-6) { continue; }
        let nl = max(dot(N, L), 0.0);
        let H = normalize(L + V);
        let spec = pow(max(dot(N, H), 0.0), 28.0) * 0.06 * nl;
        col = col + (albedo * (nl / PI) + vec3f(spec)) * lc;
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

    var bg = mix(vec3f(0.022, 0.025, 0.031), vec3f(0.044, 0.049, 0.058), clamp(uv.y + 0.5, 0.0, 1.0));
    bg = bg * clamp(1.0 - 0.22 * dot(uv, uv), 0.65, 1.0);

    var tTow = 1e5;
    var hitTow = false;
    var towCol = bg;
    var bestTan = vec3f(0.0);
    var bestId = 0.0;
    var bestCrev = 1.0;

    {
        let oc = ro - vec3f(-0.05, 0.0, 0.0);
        let bb = dot(oc, rd);
        let cc = dot(oc, oc) - 1.55 * 1.55;
        let disc = bb * bb - cc;
        if (disc > 0.0) {
            var t = max(0.01, -bb - sqrt(disc));
            let tMax = -bb + sqrt(disc);
            for (var i: i32 = 0; i < 88; i = i + 1) {
                let p = ro + rd * t;
                let d = towSDFOnly(p);
                if (d < 0.00055) {
                    tTow = t;
                    hitTow = true;
                    break;
                }
                t = t + d * 0.86;
                if (t > tMax) { break; }
            }
        }
    }

    if (hitTow) {
        let pHit = ro + rd * tTow;
        var T = vec3f(0.0);
        var subId = 0.0;
        var crev = 0.0;
        var filCoord = 0.0;
        towSDF(pHit, &T, &subId, &crev, &filCoord);
        let N = towNormal(pHit);
        if (subId > 8.0) {
            towCol = shadeClamp(pHit, N, -rd, rig);
            bestTan = N;
            bestId = 0.08;
        } else {
            let fIdx = floor(filCoord * 0.35);
            let fJit = hash11(fIdx * 1.73 + subId * 19.1 + u.seed * 5.3);
            let B = normalize(cross(T, N));
            let Tmicro = normalize(T + B * ((fJit - 0.5) * 0.06));
            let ao = mix(0.28, 1.0, crev);
            towCol = shadeCarbon(pHit, Tmicro, N, -rd, 0.115, fJit, ao, false, rig);
            bestTan = Tmicro;
            bestId = 0.20 + 0.12 * subId;
            bestCrev = crev;
        }
    }

    var accumCol = vec3f(0.0);
    var accumAlpha = 0.0;
    var bestT = tTow;
    {
        let oc = ro - vec3f(0.42, 0.0, 0.0);
        let bb = dot(oc, rd);
        let cc = dot(oc, oc) - 1.35 * 1.35;
        if (bb * bb - cc > 0.0) {
            let V = -rd;
            for (var i: i32 = 0; i < NUM_SPLITS; i = i + 1) {
                var tPrev = vec3f(0.0);
                var rPrev = 0.0;
                var pPrev = evalSplitFilament(i, 0.0, u.seed, &tPrev, &rPrev);

                var bestD = 1e5;
                var bestTSeg = 1e5;
                var bestRad = rPrev;
                var bestTDir = tPrev;
                for (var seg: i32 = 1; seg <= 4; seg = seg + 1) {
                    let s1 = f32(seg) * 0.25;
                    var tCur = vec3f(0.0);
                    var rCur = 0.0;
                    let pCur = evalSplitFilament(i, s1, u.seed, &tCur, &rCur);
                    let res = raySegClosest(ro, rd, pPrev, pCur);
                    if (res.x < bestD) {
                        bestD = res.x;
                        bestTSeg = res.y;
                        bestTDir = normalize(mix(tPrev, tCur, res.z));
                        bestRad = mix(rPrev, rCur, res.z);
                    }
                    pPrev = pCur;
                    tPrev = tCur;
                    rPrev = rCur;
                }

                if (bestTSeg < tTow + 0.008) {
                    let pxW = bestTSeg * pxScale;
                    let cov = fibreCoverage(bestD, bestRad, pxW);
                    if (cov > 0.006) {
                        let pF = ro + rd * bestTSeg;
                        let jit = hash11(f32(i) * 4.31 + u.seed * 9.7);
                        let fCol = shadeCarbon(pF, bestTDir, V, V, 0.105, jit, 1.0, true, rig);
                        let w = cov * (1.0 - accumAlpha);
                        accumCol = accumCol + fCol * w;
                        accumAlpha = clamp(accumAlpha + w, 0.0, 1.0);
                        if (bestTSeg < bestT && cov > 0.22) {
                            bestT = bestTSeg;
                            bestTan = bestTDir;
                            bestId = 0.72 + 0.26 * jit;
                        }
                    }
                }
            }
        }
    }

    var col = towCol * (1.0 - accumAlpha) + accumCol;
    col = col * select(1.0, u.exposure, u.exposure > 0.05);
    col = acesToneMap(max(col, vec3f(0.0)));
    col = pow(col, vec3f(1.0 / 2.2));
    return finish(col);
}
