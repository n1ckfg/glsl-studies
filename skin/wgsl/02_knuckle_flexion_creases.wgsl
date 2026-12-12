// Knuckle flexion creases
// Ported from skin/lib/02_knuckle_flexion_creases.glsl.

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
fn sat3(x: vec3f) -> vec3f { return clamp(x, vec3f(0.0), vec3f(1.0)); }
fn rot2(a: f32) -> mat2x2f {
    let c = cos(a);
    let s = sin(a);
    return mat2x2f(c, s, -s, c);
}

fn hash12(p: vec2f) -> f32 {
    var p3 = fract(vec3f(p.xyx) * 0.1031);
    p3 = p3 + vec3f(dot(p3, p3.yzx + 33.33));
    return fract((p3.x + p3.y) * p3.z);
}

fn hash22(p: vec2f) -> vec2f {
    var p3 = fract(vec3f(p.xyx) * vec3f(0.1031, 0.1030, 0.0973));
    p3 = p3 + vec3f(dot(p3, p3.yzx + 33.33));
    return fract((p3.xx + p3.yz) * p3.zy);
}

fn hash13(p: vec3f) -> f32 {
    let kx = u32(i32(floor(p.x)));
    let ky = u32(i32(floor(p.y)));
    let kz = u32(i32(floor(p.z)));
    var v = (kx * 2246822519u) ^ (ky * 3266489917u) ^ (kz * 668265263u);
    v = (v ^ (v >> 13u)) * 2246822519u;
    return f32(v >> 8u) / 16777216.0;
}

fn vnoise(p: vec2f) -> f32 {
    let i = floor(p);
    let f = p - i;
    let e = f * f * (3.0 - 2.0 * f);
    return mix(
        mix(hash12(i), hash12(i + vec2f(1.0, 0.0)), e.x),
        mix(hash12(i + vec2f(0.0, 1.0)), hash12(i + vec2f(1.0, 1.0)), e.x),
        e.y,
    );
}

fn fbm2(p0: vec2f) -> f32 {
    var s = 0.0;
    var a = 0.5;
    var p = p0;
    let m = mat2x2f(0.80, 0.60, -0.60, 0.80);
    for (var i: i32 = 0; i < 4; i = i + 1) {
        s = s + a * vnoise(p);
        p = m * p * 2.04 + vec2f(13.7, 29.3);
        a = a * 0.5;
    }
    return s;
}

fn getFlex() -> f32 {
    let idle = select(0.0, 0.025 * sin(u.time * 0.9), u.time != 0.0);
    return sat(u.open + idle);
}

fn jointAlpha(flex: f32) -> f32 {
    return mix(0.27, 0.50, flex);
}

fn fingerFrame(p: vec3f, flex: f32) -> vec3f {
    let rXZ = rot2(-0.20) * p.xz;
    let px = rXZ.x;
    let pz = rXZ.y;
    let py = p.y;

    let alpha = jointAlpha(flex);
    let R = 0.56;
    let L_end = 1.24;
    let rEnd = 0.285;

    let ca = cos(alpha);
    let sa = sin(alpha);

    let yC = 0.006 + rEnd * ca + (L_end - R * alpha) * sa - R * ca;

    let sx = select(-1.0, 1.0, px >= 0.0);
    let ax = abs(px);

    let C = vec2f(0.0, yC);
    let J = C + R * vec2f(sa, ca);
    let T = vec2f(ca, -sa);
    let Ntan = vec2f(sa, ca);

    let P = vec2f(ax, py);
    let v = P - C;
    let addY = select(0.0, 1e-6, abs(v.y) < 1e-6);
    let phi = clamp(atan2(v.x, v.y + addY), 0.0, alpha);
    let Narc = vec2f(sin(phi), cos(phi));
    let Parc = C + R * Narc;
    let dArc = P - Parc;

    let along = max(dot(P - J, T), 0.0);
    let Ptan = J + along * T;
    let dTan = P - Ptan;

    var sAbs: f32;
    var uDors: f32;
    if (dot(dTan, dTan) < dot(dArc, dArc)) {
        sAbs = R * alpha + along;
        uDors = dot(dTan, Ntan);
    } else {
        sAbs = phi * R;
        uDors = dot(dArc, Narc);
    }

    return vec3f(sx * sAbs, pz, uDors);
}

fn knuckleRelief(q: vec3f, flex: f32) -> vec4f {
    let s = q.x;
    let uLat = q.y;
    let uDors = q.z;

    let dorsalMask = smoothstep(-0.06, 0.24, uDors);
    let arcLat = atan2(uLat, max(uDors, 0.04) + 0.09) * 0.36;

    let condyleLong = exp(-sq(s / 0.24));
    let condyleTwin = exp(-sq((abs(uLat) - 0.115) / 0.11)) * 0.72 + 0.45 * exp(-sq(uLat / 0.16));
    let condyleBump = dorsalMask * condyleLong * condyleTwin;
    let condyleTension = sat(condyleBump * mix(0.45, 1.15, flex));

    let rxE = mix(0.39, 0.30, flex);
    let ryE = 0.46;

    let wCoord = vec2f(s, arcLat);
    let eWarp = vec2f(
        vnoise(wCoord * 4.2 + vec2f(2.4, 7.1)) - 0.5,
        vnoise(wCoord * 4.2 + vec2f(11.3, 4.6)) - 0.5,
    ) * 0.085;

    let ePos = vec2f(s / rxE, arcLat / ryE) + eWarp;
    let rE = length(ePos);
    let angE = atan2(ePos.y, ePos.x + 1e-6);

    let asym = 1.0 + 0.07 * sin(angE) + 0.05 * cos(2.0 * angE);
    let rMod = rE * asym;

    let ringFreq = mix(4.35, 5.45, flex);
    let phaseMod = 0.14 * (vnoise(vec2f(angE * 1.6, rMod * 3.8) + vec2f(3.1)) - 0.5);
    let ringPos = rMod * ringFreq + phaseMod;

    let triRaw = abs(fract(ringPos) - 0.5) * 2.0;
    let tri = sqrt(triRaw * triRaw + 0.004) - sqrt(0.004);

    let creaseWidth = mix(0.23, 0.18, flex);
    let creaseVal = exp(-sq(tri / creaseWidth));
    let pillowVal = smoothstep(0.06, 0.76, tri);

    let subTri = abs(fract(ringPos * 2.0 + 0.5) - 0.5) * 2.0;
    let subCrease = exp(-sq(subTri / 0.18)) * 0.30 * smoothstep(0.40, 1.05, rMod);

    let centerIsland = smoothstep(0.11, 0.24, rMod);
    let outerFade = 1.0 - smoothstep(1.08, 1.56, rMod);
    let foldEnv = dorsalMask * centerIsland * outerFade;

    let creaseMask = sat((creaseVal + subCrease) * foldEnv);

    let latZone = smoothstep(0.50, 1.10, abs(s)) * (1.0 - smoothstep(1.06, 1.32, abs(s))) * dorsalMask;
    let transTri = abs(fract(s * mix(4.2, 5.2, flex) + 0.18 * vnoise(vec2f(s * 5.0, arcLat * 6.0))) - 0.5) * 2.0;
    let transCrease = exp(-sq(transTri / 0.22)) * latZone * 0.52;

    let palmarMask = smoothstep(0.04, -0.18, uDors);
    let palmarCrease = palmarMask * exp(-sq(s / 0.055)) * (0.72 + 0.28 * flex);

    let skinUV = vec2f(s * 6.8, arcLat * 8.2);
    let skWarp = vec2f(vnoise(skinUV * 0.65 + vec2f(1.2)), vnoise(skinUV * 0.65 + vec2f(6.8))) * 0.22;
    let sp = skinUV + skWarp;
    let lf1 = abs(fract((sp.x * 0.86 + sp.y * 0.50) * 1.15) - 0.5) * 2.0;
    let lf2 = abs(fract((sp.x * 0.86 - sp.y * 0.50) * 1.15) - 0.5) * 2.0;
    var langer = (1.0 - min(smoothstep(0.0, 0.24, lf1), smoothstep(0.0, 0.24, lf2)));
    langer = langer * (1.0 - 0.60 * creaseMask) * (1.0 - 0.35 * condyleTension);

    let creaseDepth = mix(0.022, 0.032, flex);
    let pillowLift = mix(0.0085, 0.0135, flex);
    var disp = 0.0;
    disp = disp + 0.022 * flex * condyleBump;
    disp = disp + pillowLift * pillowVal * foldEnv;
    disp = disp - creaseDepth * creaseMask;
    disp = disp - 0.011 * transCrease;
    disp = disp - 0.022 * palmarCrease;
    disp = disp - 0.0048 * langer;

    let totalTension = sat(condyleTension + 0.30 * pillowVal * foldEnv * flex);

    return vec4f(disp, sat(creaseMask + transCrease * 0.72 + palmarCrease * 0.82), totalTension, langer);
}

fn mapScene(p: vec3f) -> vec2f {
    let flex = getFlex();
    let q = fingerFrame(p, flex);
    let s = q.x;
    let uLat = q.y;
    let uDors = q.z;

    let proxTaper = mix(1.05, 0.93, sat(s * 0.42 + 0.5));
    let jointSwell = 1.0 + 0.095 * exp(-sq(s / 0.34));
    let rxLat = 0.335 * proxTaper * jointSwell;
    let ryDors = 0.285 * proxTaper * (1.0 + 0.045 * exp(-sq(s / 0.32)));

    let palmarFlat = select(1.0, 0.94, uDors < 0.0);
    let rad = vec2f(rxLat, ryDors * palmarFlat);

    let normCS = vec2f(uLat, uDors) / max(rad, vec2f(1e-4));
    let dTube = (length(normCS) - 1.0) * min(rad.x, rad.y);

    let L_end = 1.24;
    let dCaps = abs(s) - L_end;
    let bevelR = 0.042;
    let wCap = max(vec2f(dTube + bevelR, dCaps + bevelR), vec2f(0.0));
    var dBase = length(wCap) + min(max(dTube + bevelR, dCaps + bevelR), 0.0) - bevelR;

    dBase = max(dBase, -p.y + 0.002);

    let skinMask = smoothstep(-0.08, -0.01, dCaps);
    let reliefFade = skinMask * smoothstep(0.18, 0.03, abs(dBase));
    var dFinal = dBase;
    if (reliefFade > 0.001) {
        let rel = knuckleRelief(q, flex);
        dFinal = dBase - rel.x * reliefFade;
    }

    let matId = select(1.0, 2.0, dCaps > dTube + 0.005);
    return vec2f(dFinal * 0.48, matId);
}

fn mapDist(p: vec3f) -> f32 {
    return mapScene(p).x;
}

fn calcNormal(p: vec3f, t: f32) -> vec3f {
    let eps = max(0.00055, 0.00028 * t);
    let e = vec2f(1.0, -1.0) * 0.57735027 * eps;
    return normalize(
        e.xyy * mapDist(p + e.xyy) +
        e.yyx * mapDist(p + e.yyx) +
        e.yxy * mapDist(p + e.yxy) +
        e.xxx * mapDist(p + e.xxx),
    );
}

fn trace(ro: vec3f, rd: vec3f, maxT: f32) -> vec2f {
    var t = 0.01;
    for (var i: i32 = 0; i < 210; i = i + 1) {
        let p = ro + rd * t;
        let h = mapScene(p);
        let hitEps = max(0.00035, 0.00022 * t);
        if (h.x < hitEps) {
            return vec2f(t, h.y);
        }
        t = t + max(0.00035, h.x);
        if (t > maxT) { break; }
    }
    return vec2f(maxT, -1.0);
}

fn softShadow(p: vec3f, l: vec3f, maxT: f32) -> f32 {
    var t = 0.014;
    var res = 1.0;
    for (var i: i32 = 0; i < 36; i = i + 1) {
        let h = mapDist(p + l * t);
        res = min(res, clamp(6.0 * h / max(t, 1e-4), 0.04, 1.0));
        if (res < 0.045) { break; }
        t = t + clamp(h * 0.82, 0.009, 0.16);
        if (t > maxT) { break; }
    }
    return res;
}

fn calcAO(p: vec3f, n: vec3f) -> f32 {
    var ao = 1.0;
    for (var i: i32 = 1; i <= 4; i = i + 1) {
        let h = 0.016 * f32(i * i);
        let d = mapDist(p + n * h);
        ao = ao - max(0.0, h - d) / max(h, 1e-4) * (0.24 / f32(i));
    }
    return clamp(ao, 0.16, 1.0);
}

fn groundContactShadow(p: vec3f, keyDir: vec3f, flex: f32) -> f32 {
    let rXZ = rot2(-0.20) * p.xz;
    let alpha = jointAlpha(flex);
    let endX = 1.18 * cos(alpha);
    let archLift = smoothstep(endX, 0.0, abs(rXZ.x)) * (0.26 + 0.24 * flex);

    let shift = -keyDir.xz * (0.08 + 0.45 * archLift);
    let sXZ = rot2(-0.20) * (p.xz - shift);

    let dX = abs(sXZ.x) - (endX + 0.06);
    let dZ = abs(sXZ.y) - 0.30;
    let dFoot = max(dX, dZ);
    let penumbra = 0.075 + 0.48 * archLift;
    let archShadow = 0.24 + 0.76 * smoothstep(-penumbra, penumbra, dFoot);

    let dEndL = length((rXZ - vec2f(-endX + 0.08, 0.0)) / vec2f(0.24, 0.31)) - 1.0;
    let dEndR = length((rXZ - vec2f(endX - 0.08, 0.0)) / vec2f(0.24, 0.31)) - 1.0;
    let endContact = smoothstep(-0.12, 0.25, min(dEndL, dEndR));

    return archShadow * (0.42 + 0.58 * endContact);
}

fn studioSky(d: vec3f, p: vec3f, rough: f32) -> vec3f {
    let neutral = select(0.0, 1.0, u.light_mode == 1);

    let baseLow = mix(vec3f(0.032, 0.036, 0.044), vec3f(0.040), neutral);
    let baseHigh = mix(vec3f(0.22, 0.25, 0.29), vec3f(0.26), neutral);
    var c = mix(baseLow, baseHigh, smoothstep(-0.20, 0.85, d.y));

    let a = normalize(d + vec3f(0.06 * p.x, 0.02 * p.y, 0.07 * p.z));
    let uv = a.xz / max(0.16, a.y);
    let blur = 0.08 + rough * 0.85;
    let above = smoothstep(0.04, 0.24, a.y);

    var keyPanel = 1.0 - smoothstep(-blur, blur, max(abs(uv.x + 0.48) - 0.62, abs(uv.y + 0.30) - 0.78));
    var rimStrip = 1.0 - smoothstep(-blur, blur, max(abs(uv.x - 1.32) - 0.19, abs(uv.y - 0.24) - 1.48));
    let negFlag = 1.0 - smoothstep(-blur, blur, max(abs(uv.y - 1.55) - 0.26, abs(uv.x) - 1.65));

    let az = atan2(a.z, a.x + 1e-7);
    var sideWindow = exp(-sq((az + 0.90) / (0.11 + rough * 0.52)))
                   * smoothstep(-0.55, -0.10, a.y) * (1.0 - smoothstep(0.42, 0.78, a.y));

    let keyCol = mix(vec3f(1.85, 1.74, 1.60), vec3f(1.75), neutral);
    let rimCol = mix(vec3f(1.25, 1.48, 1.80), vec3f(1.45), neutral);
    let winCol = mix(vec3f(1.15, 1.24, 1.35), vec3f(1.20), neutral);

    if (u.light_mode == 2) {
        keyPanel = keyPanel * 0.20;
        sideWindow = sideWindow * 2.4;
    } else if (u.light_mode == 3) {
        keyPanel = keyPanel * 0.18;
        rimStrip = rimStrip * 2.2;
        c = c * 0.45;
    }

    c = c + winCol * sideWindow * 0.65;
    return c * (1.0 - 0.78 * negFlag * above) + above * (keyCol * keyPanel + rimCol * rimStrip);
}

fn ggxSpec(n: vec3f, v: vec3f, l: vec3f, rough: f32) -> f32 {
    let h = normalize(v + l);
    let ndl = max(dot(n, l), 0.0);
    let ndv = max(dot(n, v), 0.01);
    let ndh = max(dot(n, h), 0.0);
    let a2 = max(0.008, pow(max(rough, 0.05), 4.0));
    let denom = PI * sq(ndh * ndh * (a2 - 1.0) + 1.0);
    return min(4.0, (a2 / max(denom, 1e-5)) * ndl / max(4.0 * (ndl + 0.14) * (ndv + 0.14), 1e-4));
}

struct LightRig {
    keyDir: vec3f,
    keyCol: vec3f,
    fillDir: vec3f,
    fillCol: vec3f,
    rimDir: vec3f,
    rimCol: vec3f,
};

fn getLightRig(p: vec3f) -> LightRig {
    var r: LightRig;
    if (u.light_mode == 1) {
        r.keyDir = normalize(vec3f(-2.1, 3.6, 2.2) - p * 0.2);
        r.keyCol = vec3f(1.25);
        r.fillDir = normalize(vec3f(2.8, 1.8, 0.8));
        r.fillCol = vec3f(0.32);
        r.rimDir = normalize(vec3f(0.6, 1.9, -2.9));
        r.rimCol = vec3f(0.45);
    } else if (u.light_mode == 2) {
        r.keyDir = normalize(vec3f(-3.6, 0.88, 0.65));
        r.keyCol = vec3f(1.68, 1.52, 1.34);
        r.fillDir = normalize(vec3f(2.4, 1.1, 1.4));
        r.fillCol = vec3f(0.14, 0.17, 0.22);
        r.rimDir = normalize(vec3f(1.1, 0.9, -2.8));
        r.rimCol = vec3f(0.32, 0.38, 0.46);
    } else if (u.light_mode == 3) {
        r.keyDir = normalize(vec3f(-0.9, 1.45, -3.4));
        r.keyCol = vec3f(1.95, 1.62, 1.35);
        r.fillDir = normalize(vec3f(-1.8, 2.1, 2.4));
        r.fillCol = vec3f(0.16, 0.19, 0.24);
        r.rimDir = normalize(vec3f(2.4, 1.1, -2.5));
        r.rimCol = vec3f(1.15, 1.30, 1.48);
    } else {
        r.keyDir = normalize(vec3f(-2.1, 3.5, 2.2) - p * 0.2);
        r.keyCol = vec3f(1.32, 1.22, 1.10);
        r.fillDir = normalize(vec3f(2.8, 1.7, 0.7));
        r.fillCol = vec3f(0.28, 0.35, 0.44);
        r.rimDir = normalize(vec3f(0.6, 1.8, -3.0));
        r.rimCol = vec3f(0.55, 0.62, 0.72);
    }
    return r;
}

fn shadeKnuckle(p: vec3f, nIn: vec3f, rd: vec3f, t: f32, matId: f32) -> vec3f {
    let v = -rd;
    let flex = getFlex();
    let rig = getLightRig(p);
    let keyDir = rig.keyDir;
    let keyCol = rig.keyCol;
    let fillDir = rig.fillDir;
    let fillCol = rig.fillCol;
    let rimDir = rig.rimDir;
    let rimCol = rig.rimCol;

    var sh = softShadow(p + nIn * 0.003, keyDir, 2.8);
    var ao = calcAO(p, nIn);

    let q = fingerFrame(p, flex);
    let rel = knuckleRelief(q, flex);
    let creaseMask = rel.y;
    let condyleTension = rel.z;
    let langer = rel.w;

    let arcLat = atan2(q.y, max(q.z, 0.04) + 0.09) * 0.36;
    let ph1 = (q.x * 52.0 + arcLat * 24.0) + 1.4 * vnoise(vec2f(q.x, arcLat) * 14.0);
    let ph2 = (q.x * 26.0 - arcLat * 58.0) + 1.4 * vnoise(vec2f(q.x, arcLat) * 16.0 + vec2f(5.2));
    let fw1 = min(fwidth(ph1), 8.0);
    let fw2 = min(fwidth(ph2), 8.0);
    let res1 = 1.0 - smoothstep(0.65, 2.4, fw1);
    let res2 = 1.0 - smoothstep(0.65, 2.4, fw2);
    let microGrain = 0.55 * res1 * sin(ph1) + 0.45 * res2 * sin(ph2);

    var n = nIn;
    if (matId < 1.5) {
        let t1 = normalize(cross(n, vec3f(0.0, 0.0, 1.0) + vec3f(0.01, 0.0, 0.0)));
        let t2 = cross(n, t1);
        let microAmp = 0.048 * (1.0 - 0.55 * creaseMask) * (1.0 - 0.30 * condyleTension);
        n = normalize(n + microAmp * (res1 * cos(ph1) * t1 + res2 * cos(ph2) * t2));
    }

    var albedo: vec3f;
    var roughTight: f32;
    var roughBroad: f32;
    var sheenW: f32;
    var sssTint: vec3f;

    if (matId > 1.5) {
        let rNorm = length(vec2f(q.y / 0.32, q.z / 0.27));
        let tissueNoise = fbm2(vec2f(q.y, q.z) * 18.0 + sign(q.x) * 3.0);
        let boneCol = vec3f(0.76, 0.71, 0.62) * (0.92 + 0.14 * tissueNoise);
        let fasciaCol = vec3f(0.62, 0.34, 0.28) * (0.88 + 0.24 * tissueNoise);
        let epiCol = vec3f(0.65, 0.44, 0.34);

        albedo = mix(boneCol, fasciaCol, smoothstep(0.32, 0.44, rNorm));
        albedo = mix(albedo, epiCol, smoothstep(0.84, 0.96, rNorm));
        roughTight = 0.34;
        roughBroad = 0.64;
        sheenW = 0.30;
        sssTint = vec3f(0.95, 0.34, 0.20);
    } else {
        let mottle = fbm2(vec2f(q.x, arcLat) * 3.5 + vec2f(2.1, 6.4));
        let hemMottle = fbm2(vec2f(q.x, arcLat) * 5.2 + vec2f(8.7, 1.9));

        var skinBase = vec3f(0.68, 0.46, 0.35);
        skinBase = skinBase * mix(vec3f(0.93, 0.88, 0.84), vec3f(1.06, 1.03, 0.99), mottle);
        let jointFlush = exp(-sq(q.x / 0.55)) * smoothstep(-0.05, 0.22, q.z);
        skinBase = mix(skinBase, vec3f(0.73, 0.39, 0.31), 0.20 * jointFlush * (0.5 + 0.5 * hemMottle));

        let creaseCol = skinBase * vec3f(0.60, 0.46, 0.40);
        albedo = mix(skinBase, creaseCol, 0.72 * creaseMask);
        albedo = mix(albedo, skinBase * vec3f(0.80, 0.71, 0.65), 0.35 * langer);

        let paleBlanch = vec3f(0.80, 0.68, 0.58);
        albedo = mix(albedo, paleBlanch, 0.46 * condyleTension * (1.0 - 0.85 * creaseMask));
        albedo = albedo * (1.0 + 0.022 * microGrain);

        roughTight = mix(0.24, 0.17, condyleTension) + 0.18 * creaseMask;
        roughBroad = 0.54 + 0.12 * creaseMask;
        sheenW = mix(0.55, 0.82, condyleTension) * (1.0 - 0.75 * creaseMask);
        sssTint = vec3f(1.00, 0.34, 0.18);
    }

    let creaseAO = 1.0 - 0.58 * creaseMask;
    ao = ao * creaseAO;

    if (u.light_mode == 1) {
        albedo = vec3f(0.45) * (1.0 - 0.34 * creaseMask) * (1.0 + 0.12 * condyleTension);
        sssTint = vec3f(0.32);
    }

    let ndl = dot(n, keyDir);
    let ndlClamped = max(ndl, 0.0);

    let wrap = select(vec3f(0.48, 0.24, 0.14), vec3f(0.18), u.light_mode == 1);
    let diffKey = max(vec3f(0.0), (ndl + wrap) / (1.0 + wrap));
    let shRGB = mix(vec3f(sh), pow(vec3f(max(sh, 0.01)), vec3f(0.62, 0.88, 1.04)), select(0.0, 0.72, u.light_mode != 1));

    let sss1 = mapDist(p + keyDir * 0.05);
    let sss2 = mapDist(p + keyDir * 0.13);
    let thinness = sat((sss1 / 0.05) * 0.5 + (sss2 / 0.13) * 0.5);
    let backLit = pow(max(sat(dot(v, -keyDir + n * 0.45)), 1e-5), 3.0);
    var sssGlow = sssTint * keyCol * (0.14 * (1.0 - ndlClamped) * shRGB + 0.40 * backLit * thinness);
    if (u.light_mode == 3) {
        sssGlow = sssGlow * 2.5;
    }

    let ndFill = max(dot(n, fillDir) * 0.5 + 0.5, 0.0);
    let ndRim = max(dot(n, rimDir), 0.0);
    var hemiAmb = mix(vec3f(0.055, 0.050, 0.055), vec3f(0.155, 0.162, 0.175), 0.5 + 0.5 * n.y);
    if (u.light_mode == 3) { hemiAmb = hemiAmb * 0.45; }

    let diffuse = albedo * (
        keyCol * diffKey * shRGB * 0.92 +
        fillCol * ndFill * 0.55 +
        rimCol * ndRim * 0.35 +
        hemiAmb
    ) + albedo * sssGlow;

    let cosI = sat(dot(n, v));
    let fresnel = 0.028 + 0.972 * pow(max(1.0 - cosI, 1e-5), 5.0);
    let sheen = pow(max(1.0 - cosI, 1e-5), 3.8) * (0.15 + 0.12 * (1.0 - creaseMask));

    let refl = reflect(rd, n);
    let envTight = studioSky(refl, p, roughTight);
    let envBroad = studioSky(refl, p, roughBroad);

    let specKeyTight = ggxSpec(n, v, keyDir, roughTight) * sh;
    let specKeyBroad = ggxSpec(n, v, keyDir, roughBroad) * sh;
    let specFill = ggxSpec(n, v, fillDir, roughBroad);
    let specRim = ggxSpec(n, v, rimDir, roughTight);

    let specDirect = keyCol * (sheenW * specKeyTight * 0.65 + specKeyBroad * 0.35) +
                     fillCol * specFill * 0.45 +
                     rimCol * specRim * select(0.55, 1.45, u.light_mode == 3);
    let specEnv = mix(envBroad, envTight, sheenW * 0.72) * (0.45 + 0.55 * sh);

    let col = ao * diffuse + fresnel * (specEnv * 0.68 + specDirect) + sheen * (rimCol * 0.28 + keyCol * 0.10 * sh);
    return max(col, vec3f(0.0));
}

fn shadeBench(p: vec3f, rd: vec3f) -> vec3f {
    let flex = getFlex();
    let rig = getLightRig(p);
    let keyDir = rig.keyDir;
    let keyCol = rig.keyCol;

    let grain = hash13(p * 220.0) - 0.5;
    let baseCol = select(
        vec3f(0.20, 0.21, 0.23) * (1.0 + 0.018 * grain),
        vec3f(0.24) * (1.0 + 0.015 * grain),
        u.light_mode == 1,
    );

    let contact = groundContactShadow(p, keyDir, flex);
    let raySh = softShadow(p + vec3f(0.0, 0.005, 0.0), keyDir, 3.2);
    let sh = min(contact, 0.26 + 0.74 * raySh);

    let r2 = dot(p.xz - vec2f(-0.15, 0.12), p.xz - vec2f(-0.15, 0.12));
    let pool = 0.46 + 0.62 * exp(-0.17 * r2);

    let n = vec3f(0.0, 1.0, 0.0);
    let spec = ggxSpec(n, -rd, keyDir, 0.58) * sh * 0.12;
    let env = studioSky(reflect(rd, n), p, 0.65) * 0.035 * sh;

    let col = baseCol * (0.28 + 0.72 * sh) * pool * select(1.0, 0.55, u.light_mode == 3) + keyCol * spec + env;
    let fog = smoothstep(5.5, 16.0, length(p.xz));
    let bg = select(vec3f(0.075, 0.082, 0.095), vec3f(0.10), u.light_mode == 1);
    return mix(col, bg, fog);
}

fn acesToneMap(x: vec3f) -> vec3f {
    let a = 2.51;
    let b = 0.03;
    let c = 2.43;
    let d = 0.59;
    let e = 0.14;
    return sat3((x * (a * x + b)) / max(x * (c * x + d) + e, vec3f(1e-5)));
}

fn render(offset: vec2f, fc: vec2f) -> vec3f {
    let flex = getFlex();
    let apexLift = 0.18 * flex;

    var eye: vec3f;
    var at: vec3f;
    var focal: f32;
    if (u.cam_mode == 1) {
        eye = vec3f(0.32, 1.62 + apexLift, 1.08);
        at = vec3f(0.00, 0.78 + apexLift, 0.00);
        focal = 3.65;
    } else {
        eye = vec3f(0.62, 2.25 + 0.10 * flex, 2.75);
        at = vec3f(0.00, 0.46 + 0.08 * flex, 0.00);
        focal = 2.55;
    }

    let fwd = normalize(at - eye);
    let right = normalize(cross(fwd, vec3f(0.0, 1.0, 0.0)));
    let up = cross(right, fwd);

    let scale = max(1.0, min(u.res.y, u.res.x * 0.75));
    let uv = (2.0 * (fc + offset) - u.res) / scale;
    let rd = normalize(focal * fwd + uv.x * right + uv.y * up);

    var groundT = FAR;
    if (rd.y < -0.001) { groundT = min(FAR, -eye.y / rd.y); }
    let hit = trace(eye, rd, groundT);

    if (hit.y < 0.0) {
        if (groundT >= FAR) {
            return select(vec3f(0.075, 0.082, 0.095), vec3f(0.10), u.light_mode == 1);
        }
        let gp = eye + rd * groundT;
        return shadeBench(gp, rd);
    }

    let p = eye + rd * hit.x;
    let n = calcNormal(p, hit.x);
    return shadeKnuckle(p, n, rd, hit.x, hit.y);
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    let c0 = render(vec2f(-0.24, 0.18), fc);
    let c1 = render(vec2f(0.24, -0.18), fc);
    let linear = max(vec3f(0.0), 0.5 * (c0 + c1));
    let expScale = select(0.86, 1.04, u.light_mode == 2 || u.light_mode == 3);
    let mapped = acesToneMap(linear * expScale);
    var srgb = pow(max(mapped, vec3f(0.0)), vec3f(1.0 / 2.2));
    srgb = sat3(srgb);
    if (u.light_mode == 1) {
        srgb = vec3f(dot(srgb, vec3f(0.2126, 0.7152, 0.0722)));
    }
    return vec4f(srgb, 1.0);
}
