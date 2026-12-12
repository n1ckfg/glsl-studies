// Trabecular spongy bone cutaway
// Ported from skin/lib/07_trabecular_spongy_bone_cutaway.glsl.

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

const PI: f32 = 3.14159265;
const FAR: f32 = 18.0;

fn sq(x: f32) -> f32 { return x * x; }
fn sat(x: f32) -> f32 { return clamp(x, 0.0, 1.0); }
fn safeNorm(v: vec3f) -> vec3f {
    let l2 = dot(v, v);
    return select(vec3f(0.0, 1.0, 0.0), v * inverseSqrt(l2), l2 > 1e-12);
}
fn safePow(x: f32, e: f32) -> f32 { return pow(max(x, 1e-6), e); }
fn rot2(a: f32) -> mat2x2f {
    let c = cos(a);
    let s = sin(a);
    return mat2x2f(c, s, -s, c);
}

fn smin(a: f32, b: f32, k: f32) -> f32 {
    let h = clamp(0.5 + 0.5 * (b - a) / max(k, 1e-5), 0.0, 1.0);
    return mix(b, a, h) - k * h * (1.0 - h);
}
fn smax(a: f32, b: f32, k: f32) -> f32 { return -smin(-a, -b, k); }

fn hash31(p: vec3f) -> f32 {
    var q = fract(p * vec3f(0.1031, 0.1030, 0.0973));
    q = q + vec3f(dot(q, q.yzx + 33.33));
    return fract((q.x + q.y) * q.z);
}

fn vnoise3(p: vec3f) -> f32 {
    let i = floor(p);
    var f = p - i;
    f = f * f * (3.0 - 2.0 * f);
    let n000 = hash31(i + vec3f(0.0, 0.0, 0.0));
    let n100 = hash31(i + vec3f(1.0, 0.0, 0.0));
    let n010 = hash31(i + vec3f(0.0, 1.0, 0.0));
    let n110 = hash31(i + vec3f(1.0, 1.0, 0.0));
    let n001 = hash31(i + vec3f(0.0, 0.0, 1.0));
    let n101 = hash31(i + vec3f(1.0, 0.0, 1.0));
    let n011 = hash31(i + vec3f(0.0, 1.0, 1.0));
    let n111 = hash31(i + vec3f(1.0, 1.0, 1.0));
    let nx00 = mix(n000, n100, f.x);
    let nx10 = mix(n010, n110, f.x);
    let nx01 = mix(n001, n101, f.x);
    let nx11 = mix(n011, n111, f.x);
    return mix(mix(nx00, nx10, f.y), mix(nx01, nx11, f.y), f.z);
}

fn fbm3(p: vec3f) -> f32 {
    var s = 0.55 * vnoise3(p);
    s = s + 0.29 * vnoise3(p * 2.07 + vec3f(11.3, 5.7, 3.1));
    s = s + 0.16 * vnoise3(p * 4.19 + vec3f(2.9, 17.1, 8.3));
    return s;
}

fn sdCapsule(p: vec3f, a: vec3f, b: vec3f, ra: f32, rb: f32) -> f32 {
    let ba = b - a;
    let baba = max(dot(ba, ba), 1e-6);
    let h = clamp(dot(p - a, ba) / baba, 0.0, 1.0);
    return length(p - a - ba * h) - mix(ra, rb, h);
}

const P_SHAFT: vec3f = vec3f(-0.96, 0.24, 0.16);
const P_TROCH: vec3f = vec3f(-0.24, 0.28, -0.04);
const P_GTROC: vec3f = vec3f(-0.38, 0.34, -0.25);
const P_NECK: vec3f = vec3f(0.28, 0.34, 0.02);
const P_HEAD: vec3f = vec3f(0.62, 0.32, 0.07);

fn boneOuter(p: vec3f) -> f32 {
    let dShaft = sdCapsule(p, P_SHAFT, P_TROCH, 0.225, 0.255);
    let dNeck = sdCapsule(p, P_TROCH, P_NECK, 0.225, 0.182);
    let dHead = length(p - P_HEAD) - 0.315;
    let dGTroc = length((p - P_GTROC) * vec3f(1.0, 1.08, 0.92)) - 0.205;
    let dLTroc = length(p - vec3f(-0.34, 0.17, 0.19)) - 0.125;

    var d = smin(dShaft, dNeck, 0.13);
    d = smin(d, dGTroc, 0.14);
    d = smin(d, dLTroc, 0.09);
    d = smin(d, dHead, 0.11);

    let undul = 0.008 * sin(p.x * 6.5 + p.z * 4.2) * cos(p.y * 7.0 - p.x * 3.0);
    d = d + undul;

    let sawN = safeNorm(vec3f(-0.94, 0.08, 0.33));
    let distalCut = dot(p - vec3f(-0.92, 0.24, 0.14), sawN);
    d = smax(d, distalCut, 0.012);

    d = smax(d, -p.y + 0.002, 0.015);
    return d;
}

fn cutawayPlane(p: vec3f) -> f32 {
    let openShift = 0.065 * sat(u.open);
    let cutN = safeNorm(vec3f(-0.08, 0.66, 0.75));
    let cutOrigin = vec3f(0.06, 0.34, 0.06) - cutN * openShift;
    let plane = dot(p - cutOrigin, cutN);
    let windowMask = smoothstep(-0.70, -0.26, p.x);
    return mix(plane - 0.24, plane, windowMask);
}

fn corticalThickness(p: vec3f) -> f32 {
    let headFade = smoothstep(0.10, 0.56, p.x);
    let calcarBoost = (1.0 - smoothstep(0.12, 0.32, p.y)) * smoothstep(-0.55, 0.15, p.x) * (1.0 - headFade);
    return mix(0.048, 0.024, headFade) + 0.018 * calcarBoost;
}

fn stressWarp(p: vec3f) -> vec3f {
    var q = p;
    let neckT = clamp((p.x + 0.35) / 0.95, 0.0, 1.0);
    let arch = 0.24 * sin(neckT * PI * 0.95) - 0.14 * neckT;
    q = vec3f(q.x, q.y - arch, q.z);
    let hd = p - P_HEAD;
    let hr = length(hd);
    let headW = exp(-hr * hr * 6.5);
    let yz = q.yz + headW * 0.18 * hd.yz;
    q = vec3f(q.x, yz.x, yz.y);
    let w = vec3f(
        sin(p.y * 9.3 + p.z * 7.1),
        sin(p.z * 8.7 - p.x * 6.9),
        sin(p.x * 7.8 + p.y * 8.4),
    );
    q = q + 0.022 * w;
    return q;
}

fn trabecularLattice(p: vec3f, dInnerShell: f32) -> f32 {
    let q = stressWarp(p);

    var q1 = q;
    let xy1 = rot2(0.28) * q1.xy;
    q1 = vec3f(xy1.x, xy1.y, q1.z);
    let f1 = vec3f(19.0, 31.0, 29.0);
    let s1 = q1 * f1;
    let g1 = dot(sin(s1), cos(s1.yzx));

    var q2 = q;
    let xy2 = rot2(-0.62) * q2.xy;
    q2 = vec3f(xy2.x, xy2.y, q2.z);
    let yz2 = rot2(0.45) * q2.yz;
    q2 = vec3f(q2.x, yz2.x, yz2.y);
    let f2 = vec3f(26.0, 24.0, 33.0);
    let s2 = q2 * f2 + vec3f(1.7, 2.9, 0.8);
    let g2 = dot(sin(s2), cos(s2.yzx));

    let s3 = q * vec3f(46.0, 44.0, 48.0) + vec3f(4.1, 1.3, 2.7);
    let g3 = dot(sin(s3), cos(s3.yzx));

    let endosteal = exp(-max(-dInnerShell, 0.0) * 26.0);
    let wardsOpen = exp(-dot(p - vec3f(-0.08, 0.30, 0.02), p - vec3f(-0.08, 0.30, 0.02)) * 18.0);
    let marrowCanal = 1.0 - smoothstep(-0.78, -0.32, p.x);

    let wallT = 0.40 + 0.24 * endosteal - 0.07 * wardsOpen - 0.16 * marrowCanal;
    let poreCut = 0.42 - 0.18 * endosteal + 0.12 * wardsOpen + 0.28 * marrowCanal;

    let dSheet = (abs(g1) - wallT) / 48.0;
    let dFenest = (poreCut - g2) / 48.0;
    let dPrimary = smax(dSheet, dFenest, 0.008);

    let dSheet2 = (abs(g2) - (wallT * 0.82)) / 50.0;
    let dFenest2 = ((poreCut + 0.08) - g1) / 50.0;
    let dSecondary = smax(dSheet2, dFenest2, 0.008);

    var dStruts = smin(dPrimary, dSecondary, 0.006);

    let dFine = (abs(g3) - 0.22) / 76.0;
    let dFineBridge = smax(dFine, (0.35 - g1) / 48.0, 0.005);
    dStruts = smin(dStruts, dFineBridge + 0.003, 0.004);

    dStruts = dStruts + 0.0018 * sin(p.x * 55.0 + p.y * 43.0) * cos(p.z * 51.0);

    return dStruts;
}

fn map(p: vec3f) -> f32 {
    let dOut = boneOuter(p);
    let dCut = cutawayPlane(p);
    let thick = corticalThickness(p);
    let dInner = dOut + thick;

    var dShell = max(dOut, -dInner);
    dShell = smax(dShell, dCut, 0.0045);

    let coreLB = max(dInner - 0.006, dCut + 0.003);
    if (coreLB >= dShell + 0.0035) {
        return dShell;
    }

    let dTrab = trabecularLattice(p, dInner);
    let dTrabClipped = smax(dTrab, dCut + 0.003, 0.003);
    var dCore = max(dInner - 0.006, dTrabClipped);
    let dMarrowFloor = max(dInner + 0.02, dCut + 0.155);
    dCore = min(dCore, dMarrowFloor);
    return smin(dShell, dCore, 0.0035);
}

fn classifyHit(p: vec3f) -> vec3f {
    let dOut = boneOuter(p);
    let dCut = cutawayPlane(p);
    let thick = corticalThickness(p);
    let dInner = dOut + thick;

    let cavityDepth = max(0.0, -dCut);
    let sawN = safeNorm(vec3f(-0.94, 0.08, 0.33));
    let distalCut = dot(p - vec3f(-0.92, 0.24, 0.14), sawN);

    let inCore = dInner < 0.002;
    let onCutRim = (!inCore) && (abs(dCut) < 0.0085 || abs(distalCut) < 0.012);

    if (inCore) {
        let dMarrowFloor = max(dInner + 0.02, dCut + 0.155);
        if (dMarrowFloor < 0.005 && cavityDepth > 0.13) {
            return vec3f(3.0, cavityDepth, 0.0);
        }
        return vec3f(2.0, cavityDepth, 0.0);
    }
    if (onCutRim) {
        return vec3f(1.0, cavityDepth, 1.0);
    }
    return vec3f(0.0, cavityDepth, 0.0);
}

fn trace(ro: vec3f, rd: vec3f, maxT: f32) -> f32 {
    var t = 0.002;
    for (var i: i32 = 0; i < 165; i = i + 1) {
        let p = ro + rd * t;
        let d = map(p);
        if (d < 0.00045) { return t; }
        let stepScale = select(0.85, 0.68, d < 0.04);
        t = t + max(0.00035, d * stepScale);
        if (t > maxT) { break; }
    }
    return -1.0;
}

fn calcNormal(p: vec3f, eps: f32) -> vec3f {
    let e = vec2f(eps, -eps);
    return safeNorm(
        e.xyy * map(p + e.xyy) +
        e.yyx * map(p + e.yyx) +
        e.yxy * map(p + e.yxy) +
        e.xxx * map(p + e.xxx),
    );
}

fn softShadow(ro: vec3f, rd: vec3f, maxT: f32, k: f32) -> f32 {
    var res = 1.0;
    var t = 0.012;
    for (var i: i32 = 0; i < 38; i = i + 1) {
        let d = map(ro + rd * t);
        if (d < 0.0003) { return 0.04; }
        res = min(res, clamp(k * d / t, 0.04, 1.0));
        t = t + clamp(d * 0.72, 0.006, 0.14);
        if (t > maxT) { break; }
    }
    return res;
}

fn calcAO(p: vec3f, n: vec3f) -> f32 {
    var occ = 0.0;
    var weight = 1.0;
    var r = 0.008;
    for (var i: i32 = 0; i < 5; i = i + 1) {
        let d = map(p + n * r);
        occ = occ + max(0.0, (r - d) / r) * weight;
        r = r * 2.15;
        weight = weight * 0.62;
    }
    return clamp(1.0 - 0.56 * occ, 0.06, 1.0);
}

fn studioSky(d: vec3f, p: vec3f, rough: f32) -> vec3f {
    var c = mix(vec3f(0.04, 0.044, 0.052), vec3f(0.24, 0.27, 0.31), smoothstep(-0.22, 0.85, d.y));
    let a = safeNorm(d + vec3f(0.06 * p.x, 0.025 * p.y, 0.07 * p.z));
    let uv = a.xz / max(0.14, a.y);
    let blur = 0.08 + rough * 0.82;

    let keyPanel = 1.0 - smoothstep(-blur, blur, max(abs(uv.x + 0.55) - 0.68, abs(uv.y - 0.25) - 0.78));
    let fillStrip = 1.0 - smoothstep(-blur, blur, max(abs(uv.x - 1.28) - 0.22, abs(uv.y + 0.20) - 1.35));
    let negFlag = 1.0 - smoothstep(-blur, blur, max(abs(uv.y + 1.55) - 0.30, abs(uv.x - 0.10) - 1.65));
    let above = smoothstep(0.04, 0.24, a.y);

    let az = select(0.0, atan2(a.z, a.x), abs(a.x) + abs(a.z) > 1e-6);
    let sideWin = exp(-sq((az + 1.15) / (0.14 + rough * 0.52)))
                * smoothstep(-0.35, 0.0, a.y) * (1.0 - smoothstep(0.45, 0.82, a.y));

    let keyCol = select(vec3f(1.85, 1.74, 1.58), vec3f(1.65), u.light_mode == 1);
    let fillCol = select(vec3f(1.25, 1.48, 1.82), vec3f(1.15), u.light_mode == 1);
    let winCol = select(vec3f(1.35, 1.28, 1.15), vec3f(1.20), u.light_mode == 1);

    c = c + winCol * sideWin;
    c = c * (1.0 - 0.78 * negFlag * above) + above * (keyCol * keyPanel + fillCol * fillStrip);

    if (u.light_mode == 3) {
        let backPanel = exp(-sq((az + 1.60) / (0.32 + rough * 0.45))) * smoothstep(-0.15, 0.35, a.y);
        c = c * 0.45 + vec3f(2.8, 2.55, 2.2) * backPanel;
    }
    return c;
}

fn ggxSpec(n: vec3f, v: vec3f, l: vec3f, rough: f32) -> f32 {
    let h = safeNorm(v + l);
    let ndl = max(dot(n, l), 0.0);
    let ndv = max(dot(n, v), 0.02);
    let ndh = max(dot(n, h), 0.0);
    let a2 = max(0.008, safePow(rough, 4.0));
    let denom = PI * sq(ndh * ndh * (a2 - 1.0) + 1.0);
    return min(4.0, a2 * ndl / max(denom * 4.0 * (ndl + 0.14) * (ndv + 0.14), 1e-5));
}

fn benchColor(p: vec3f) -> vec3f {
    let grain = vnoise3(vec3f(p.xz * 85.0, 0.5)) * 0.5 + vnoise3(vec3f(p.xz * 210.0, 1.7)) * 0.5;
    let base = select(vec3f(0.175, 0.180, 0.192), vec3f(0.24), u.light_mode == 1);
    return base * (0.94 + 0.10 * grain);
}

struct Lights {
    keyDir: vec3f,
    keyCol: vec3f,
    fillDir: vec3f,
    fillCol: vec3f,
    rimDir: vec3f,
    rimCol: vec3f,
};

fn getLights(p: vec3f) -> Lights {
    var r: Lights;
    if (u.light_mode == 1) {
        r.keyDir = safeNorm(vec3f(-1.8, 3.2, 2.4) - p * 0.25);
        r.keyCol = vec3f(1.18);
        r.fillDir = safeNorm(vec3f(2.4, 1.8, 1.0) - p * 0.2);
        r.fillCol = vec3f(0.42);
        r.rimDir = safeNorm(vec3f(0.4, 2.0, -2.8) - p * 0.2);
        r.rimCol = vec3f(0.38);
    } else if (u.light_mode == 2) {
        r.keyDir = safeNorm(vec3f(-3.4, 0.92, 1.35) - p * 0.2);
        r.keyCol = vec3f(1.55, 1.44, 1.28);
        r.fillDir = safeNorm(vec3f(2.2, 1.6, 1.5) - p * 0.2);
        r.fillCol = vec3f(0.22, 0.26, 0.34);
        r.rimDir = safeNorm(vec3f(1.2, 1.2, -2.6) - p * 0.2);
        r.rimCol = vec3f(0.35, 0.38, 0.44);
    } else if (u.light_mode == 3) {
        r.keyDir = safeNorm(vec3f(0.3, 1.45, -3.2) - p * 0.2);
        r.keyCol = vec3f(1.65, 1.42, 1.12);
        r.fillDir = safeNorm(vec3f(-2.0, 2.2, 2.2) - p * 0.2);
        r.fillCol = vec3f(0.26, 0.30, 0.38);
        r.rimDir = safeNorm(vec3f(2.4, 1.1, -1.8) - p * 0.2);
        r.rimCol = vec3f(0.85, 0.72, 0.56);
    } else {
        r.keyDir = safeNorm(vec3f(-1.9, 3.1, 2.3) - p * 0.22);
        r.keyCol = vec3f(1.32, 1.22, 1.08);
        r.fillDir = safeNorm(vec3f(2.6, 1.9, 0.8) - p * 0.2);
        r.fillCol = vec3f(0.34, 0.41, 0.52);
        r.rimDir = safeNorm(vec3f(0.6, 2.1, -2.7) - p * 0.2);
        r.rimCol = vec3f(0.55, 0.52, 0.48);
    }
    return r;
}

fn shadeBone(p: vec3f, nIn: vec3f, rd: vec3f, tHit: f32, pxSize: f32, fwGrad: f32) -> vec3f {
    let cls = classifyHit(p);
    let matID = cls.x;
    let cavityDepth = cls.y;

    let aaScale = clamp(fwGrad, pxSize * 0.6, pxSize * 3.5);
    let microFade = 1.0 - smoothstep(0.0012, 0.0075, aaScale);

    let mottle = fbm3(p * 6.5);
    let stria = sin(p.x * 18.0 + p.y * 85.0 + 3.0 * mottle) * 0.5 + 0.5;
    let osteon = vnoise3(p * 110.0);
    let finePore = smoothstep(0.76, 0.90, vnoise3(p * 155.0 + vec3f(3.2, 1.7, 5.1)));

    let nPerturb = vec3f(
        vnoise3(p * 95.0 + vec3f(0.3, 0.0, 0.0)) - vnoise3(p * 95.0 - vec3f(0.3, 0.0, 0.0)),
        vnoise3(p * 95.0 + vec3f(0.0, 0.3, 0.0)) - vnoise3(p * 95.0 - vec3f(0.0, 0.3, 0.0)),
        vnoise3(p * 95.0 + vec3f(0.0, 0.0, 0.3)) - vnoise3(p * 95.0 - vec3f(0.0, 0.0, 0.3)),
    );
    let bumpAmp = select(select(0.14, 0.09, matID == 1.0), 0.06, matID == 0.0);
    let n = safeNorm(nIn + nPerturb * bumpAmp * microFade);

    var albedo: vec3f;
    var rough: f32;
    var sssAmt: f32;

    if (matID < 0.5) {
        let ivoryLight = vec3f(0.86, 0.80, 0.69);
        let ivoryWarm = vec3f(0.72, 0.63, 0.49);
        albedo = mix(ivoryWarm, ivoryLight, 0.45 + 0.45 * mottle);
        albedo = albedo * (0.96 + 0.05 * stria * microFade);
        albedo = albedo * (1.0 - 0.14 * finePore * microFade);
        rough = 0.31 + 0.08 * (1.0 - mottle);
        sssAmt = 0.32;
    } else if (matID < 1.5) {
        let lamella = 0.5 + 0.5 * sin(boneOuter(p) * 320.0 + mottle * 4.5);
        let cutIvory = mix(vec3f(0.84, 0.77, 0.64), vec3f(0.92, 0.86, 0.74), 0.5 + 0.4 * lamella * microFade);
        let haversian = smoothstep(0.80, 0.93, osteon);
        albedo = cutIvory * (1.0 - 0.22 * haversian * microFade);
        rough = 0.36;
        sssAmt = 0.28;
    } else if (matID < 2.5) {
        let depthT = sat(cavityDepth / 0.125);
        let strutOuter = vec3f(0.83, 0.74, 0.58);
        let strutMid = vec3f(0.62, 0.44, 0.26);
        let strutDeep = vec3f(0.24, 0.13, 0.07);
        albedo = mix(strutOuter, strutMid, smoothstep(0.0, 0.58, depthT));
        albedo = mix(albedo, strutDeep, smoothstep(0.52, 1.0, depthT));
        albedo = albedo * (0.90 + 0.18 * mottle);
        rough = 0.42 + 0.12 * depthT;
        sssAmt = 0.55 * (1.0 - 0.65 * depthT);
    } else {
        albedo = vec3f(0.11, 0.055, 0.032) * (0.85 + 0.3 * mottle);
        rough = 0.62;
        sssAmt = 0.08;
    }

    if (u.light_mode == 1) {
        let lum = dot(albedo, vec3f(0.299, 0.587, 0.114));
        albedo = vec3f(mix(0.18, 0.74, sat(lum)));
    }

    let rig = getLights(p);
    let keyDir = rig.keyDir;
    let keyCol = rig.keyCol;
    let fillDir = rig.fillDir;
    let fillCol = rig.fillCol;
    let rimDir = rig.rimDir;
    let rimCol = rig.rimCol;

    let sh = softShadow(p + n * 0.0028, keyDir, 2.2, 6.5);
    let ao = calcAO(p, n);

    let cavityAtten = select(1.0, exp(-cavityDepth * 7.5), matID >= 2.0);
    let combinedAO = ao * mix(0.22, 1.0, cavityAtten);

    let v = -rd;
    let ndl = max(dot(n, keyDir), 0.0);
    let ndf = max(dot(n, fillDir), 0.0);
    let ndr = max(dot(n, rimDir), 0.0);

    let wrapKey = sat((dot(n, keyDir) + 0.42) / 1.42);
    let sssTint = select(vec3f(0.88, 0.52, 0.24), vec3f(0.55), u.light_mode == 1);
    let backScatter = safePow(sat(dot(v, -keyDir) * 0.5 + 0.5), 3.0) * (0.35 + 0.65 * (1.0 - ndl));
    let thinCheck = sat(1.0 + map(p + keyDir * 0.025) * 28.0);
    let sss = sssTint * sssAmt * (
        0.24 * wrapKey * (0.35 + 0.65 * sh) * keyCol +
        0.48 * backScatter * thinCheck * keyCol * select(0.7, 1.8, u.light_mode == 3)
    );

    let hemiAmb = select(
        mix(vec3f(0.12, 0.10, 0.09), vec3f(0.28, 0.30, 0.34), 0.5 + 0.5 * n.y),
        mix(vec3f(0.14), vec3f(0.30), 0.5 + 0.5 * n.y),
        u.light_mode == 1,
    );

    let diff = albedo * (
        hemiAmb * combinedAO +
        keyCol * ndl * sh +
        fillCol * ndf * (0.35 + 0.65 * combinedAO) +
        rimCol * ndr * (0.45 + 0.55 * combinedAO)
    );

    let ndv = sat(dot(n, v));
    let F = 0.036 + 0.964 * safePow(1.0 - ndv, 5.0);
    let refl = reflect(rd, n);
    let env = studioSky(refl, p, rough);

    let spec = (
        keyCol * ggxSpec(n, v, keyDir, rough) * sh +
        fillCol * ggxSpec(n, v, fillDir, rough) * 0.75 +
        rimCol * ggxSpec(n, v, rimDir, rough) * 0.85
    );

    let col = diff + sss * combinedAO + F * (env * (0.32 + 0.68 * sh) * combinedAO + spec * (0.55 + 0.45 * combinedAO));
    return max(vec3f(0.0), col);
}

fn acesFilm(x0: vec3f) -> vec3f {
    let x = max(x0, vec3f(0.0));
    let a = 2.51;
    let b = 0.03;
    let c = 2.43;
    let d = 0.59;
    let e = 0.14;
    return clamp((x * (a * x + b)) / max(x * (c * x + d) + e, vec3f(1e-5)), vec3f(0.0), vec3f(1.0));
}

struct Camera {
    ro: vec3f,
    ta: vec3f,
    focal: f32,
};

fn getCamera() -> Camera {
    let sway = 0.06 * sin(u.time * 0.7);
    var c: Camera;
    if (u.cam_mode == 1) {
        c.ro = vec3f(0.02 + sway * 0.4, 1.02, 1.06);
        c.ta = vec3f(0.14, 0.34, 0.02);
        c.focal = 4.35;
    } else {
        c.ro = vec3f(-0.08 + sway, 1.78, 2.28);
        c.ta = vec3f(-0.08, 0.27, 0.02);
        c.focal = 2.55;
    }
    return c;
}

fn renderSample(offset: vec2f, fwHint: f32, fc: vec2f) -> vec3f {
    let cam = getCamera();
    let ro = cam.ro;
    let ta = cam.ta;
    let focal = cam.focal;

    let fwd = safeNorm(ta - ro);
    let right = safeNorm(cross(fwd, vec3f(0.0, 1.0, 0.0)));
    let up = cross(right, fwd);

    let minRes = max(1.0, min(u.res.y, u.res.x * 0.75));
    let uv = (2.0 * (fc + offset) - u.res) / minRes;
    let rd = safeNorm(focal * fwd + uv.x * right + uv.y * up);

    var floorT = FAR;
    if (rd.y < -0.001) { floorT = min(FAR, -ro.y / rd.y); }
    let t = trace(ro, rd, floorT);

    if (t > 0.0) {
        let p = ro + rd * t;
        let pxSize = t / (focal * 0.5 * minRes);
        let n = calcNormal(p, clamp(pxSize * 0.75, 0.0005, 0.0022));
        return shadeBone(p, n, rd, t, pxSize, fwHint);
    }

    if (floorT >= FAR) {
        let bg = studioSky(rd, vec3f(0.0), 0.75) * 0.22;
        return bg;
    }

    let fp = ro + rd * floorT;
    let rig = getLights(fp);
    let keyDir = rig.keyDir;
    let keyCol = rig.keyCol;
    let fillDir = rig.fillDir;
    let fillCol = rig.fillCol;

    let sh = softShadow(fp + vec3f(0.0, 0.004, 0.0), keyDir, 2.6, 5.2);
    let contactD = boneOuter(fp + vec3f(0.0, 0.015, 0.0));
    var contactAO = smoothstep(-0.01, 0.22, contactD);
    contactAO = mix(0.32, 1.0, contactAO);

    let vig = 0.42 + 0.65 * exp(-0.14 * dot(fp.xz - vec2f(-0.05, 0.05), fp.xz - vec2f(-0.05, 0.05)));
    let bCol = benchColor(fp);
    let nFloor = vec3f(0.0, 1.0, 0.0);

    var floorLit = bCol * vig * (
        0.26 * contactAO +
        0.74 * max(keyDir.y, 0.0) * keyCol * sh * (0.45 + 0.55 * contactAO) +
        0.22 * max(fillDir.y, 0.0) * fillCol * contactAO
    );

    let ndv = sat(-rd.y);
    let F = 0.02 + 0.16 * safePow(1.0 - ndv, 4.0);
    floorLit = floorLit + F * studioSky(reflect(rd, nFloor), fp, 0.68) * 0.18 * sh * contactAO * vig;

    let fog = smoothstep(3.8, 13.5, floorT);
    let bgCol = select(vec3f(0.085, 0.090, 0.102), vec3f(0.11), u.light_mode == 1);
    return mix(max(vec3f(0.0), floorLit), bgCol, fog);
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);

    let screenUV = frag_coord.xy / max(u.res, vec2f(1.0));
    let fwHint = length(fwidth(screenUV)) * 1.4;

    let c0 = renderSample(vec2f(-0.24, 0.18), fwHint, fc);
    let c1 = renderSample(vec2f(0.24, -0.18), fwHint, fc);
    var linear = max(vec3f(0.0), 0.5 * (c0 + c1));

    let mapped = acesFilm(linear * 1.12);
    var srgb = pow(max(mapped, vec3f(0.0)), vec3f(1.0 / 2.2));
    srgb = clamp(srgb, vec3f(0.0), vec3f(1.0));
    if (u.light_mode == 1) {
        srgb = vec3f(dot(srgb, vec3f(0.2126, 0.7152, 0.0722)));
    }
    return vec4f(srgb, 1.0);
}
