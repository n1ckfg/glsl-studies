// 05_bubbling_broiled_cheese_crust.wgsl
// Bubbling broiled cheese gratin in a fluted ceramic dish. Faithful port of
// food/lib/05_bubbling_broiled_cheese_crust.glsl.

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

const PI: f32 = 3.14159265359;
const TAU: f32 = 6.28318530718;

const MAT_BENCH: i32 = 0;
const MAT_CERAMIC: i32 = 1;
const MAT_CHEESE: i32 = 2;
const MAT_OIL: i32 = 3;

struct MatEval {
    matID: i32,
    cheeseData: vec4f,
};

fn safeSqrt(x: f32) -> f32 { return sqrt(max(x, 0.0)); }
fn safePow(x: f32, y: f32) -> f32 { return pow(max(x, 1e-6), y); }
fn safePow3(v: vec3f, p: vec3f) -> vec3f { return pow(max(v, vec3f(1e-6)), p); }

fn safeNorm(v: vec3f) -> vec3f {
    let l = length(v);
    if (l > 1e-6) {
        return v / l;
    }
    return vec3f(0.0, 1.0, 0.0);
}

fn hash12(p: vec2f) -> f32 {
    var p3 = fract(vec3f(p.x, p.y, p.x) * 0.1031);
    p3 += vec3f(dot(p3, p3.yzx + 33.33));
    return fract((p3.x + p3.y) * p3.z);
}

fn hash22(p: vec2f) -> vec2f {
    var p3 = fract(vec3f(p.x, p.y, p.x) * vec3f(0.1031, 0.1030, 0.0973));
    p3 += vec3f(dot(p3, p3.yzx + 33.33));
    return fract((p3.xx + p3.yz) * p3.zy);
}

fn vnoise(p: vec2f) -> f32 {
    let i = floor(p);
    let f = fract(p);
    let uu = f * f * (3.0 - 2.0 * f);
    let a = hash12(i + vec2f(0.0, 0.0));
    let b = hash12(i + vec2f(1.0, 0.0));
    let c = hash12(i + vec2f(0.0, 1.0));
    let d = hash12(i + vec2f(1.0, 1.0));
    return mix(mix(a, b, uu.x), mix(c, d, uu.x), uu.y);
}

fn fbm2(p0: vec2f) -> f32 {
    var p = p0;
    var s = 0.0;
    var a = 0.5;
    let m = mat2x2f(0.80, -0.60, 0.60, 0.80);
    for (var i: i32 = 0; i < 4; i++) {
        s += a * vnoise(p);
        p = m * p * 2.04 + vec2f(13.7, 7.3);
        a *= 0.5;
    }
    return s;
}

fn fbm2Fast(p0: vec2f) -> f32 {
    var p = p0;
    var s = 0.0;
    var a = 0.55;
    let m = mat2x2f(0.80, -0.60, 0.60, 0.80);
    for (var i: i32 = 0; i < 3; i++) {
        s += a * vnoise(p);
        p = m * p * 2.07 + vec2f(5.2, 9.1);
        a *= 0.48;
    }
    return s;
}

fn smin(a: f32, b: f32, k: f32) -> f32 {
    let h = clamp(0.5 + 0.5 * (b - a) / max(k, 1e-5), 0.0, 1.0);
    return mix(b, a, h) - k * h * (1.0 - h);
}

fn smax(a: f32, b: f32, k: f32) -> f32 {
    return -smin(-a, -b, k);
}

fn evalCheeseField(xz: vec2f) -> vec4f {
    let r = length(xz);
    let broil = clamp(u.open, 0.0, 1.0);
    let blisterScale = mix(0.84, 1.32, broil);

    let warp = vec2f(
        fbm2Fast(xz * 1.45 + vec2f(1.7, 3.1)) - 0.5,
        fbm2Fast(xz * 1.45 + vec2f(8.3, 2.4)) - 0.5
    ) * 0.17;
    let p = xz + warp;

    var dome1 = 0.0;
    var peak1 = 0.0;

    let g1 = p * 2.20;
    let gi1 = floor(g1);
    let gf1 = fract(g1);
    for (var j: i32 = -1; j <= 1; j++) {
        for (var i: i32 = -1; i <= 1; i++) {
            let nb = vec2f(f32(i), f32(j));
            let cell = gi1 + nb;
            let rnd = hash22(cell);
            let pt = nb + 0.18 + 0.64 * rnd;
            let d = gf1 - pt;
            let dist2 = dot(d, d);

            let rad = mix(0.30, 0.54, rnd.x);
            let hCell = mix(0.55, 1.05, rnd.y);
            let phase = rnd.x * TAU + rnd.y * 4.7;
            let pulse = 1.0 + 0.11 * sin(u.time * 1.45 + phase)
                + 0.04 * sin(u.time * 2.90 - phase * 1.3);

            let t = clamp(1.0 - dist2 / (rad * rad), 0.0, 1.0);
            let dome = t * t * t * (2.5 - 1.5 * t) * hCell * pulse;
            dome1 = smax(dome1, dome, 0.08);
            peak1 = max(peak1, t * t * t * hCell * pulse);
        }
    }

    var dome2 = 0.0;
    let g2 = p * 4.15 + vec2f(4.2, 1.9);
    let gi2 = floor(g2);
    let gf2 = fract(g2);
    for (var j: i32 = -1; j <= 1; j++) {
        for (var i: i32 = -1; i <= 1; i++) {
            let nb = vec2f(f32(i), f32(j));
            let cell = gi2 + nb;
            let rnd = hash22(cell + vec2f(17.3, 9.1));
            let pt = nb + 0.22 + 0.56 * rnd;
            let d = gf2 - pt;
            let dist2 = dot(d, d);
            let rad = mix(0.26, 0.46, rnd.y);
            let phase = rnd.y * TAU + rnd.x * 5.3;
            let pulse = 1.0 + 0.13 * sin(u.time * 1.95 + phase);
            let t = clamp(1.0 - dist2 / (rad * rad), 0.0, 1.0);
            let dome = t * t * t * (2.2 - 1.2 * t) * mix(0.45, 0.95, rnd.x) * pulse;
            dome2 = smax(dome2, dome, 0.06);
        }
    }

    let curdFold = fbm2Fast(p * 3.3 + vec2f(0.0, 2.5));
    let slowWave = fbm2Fast(xz * 1.20 - vec2f(1.2, 0.8));

    let rimMask = smoothstep(0.84, 1.13, r);
    let rimCling = 0.036 * rimMask * (0.75 + 0.5 * curdFold);

    let centerCrown = 0.020 * smoothstep(1.12, 0.0, r);

    var combinedDomes = (dome1 * 0.105 + dome2 * 0.038) * blisterScale;
    let wallTaper = smoothstep(1.16, 0.96, r);
    combinedDomes *= mix(0.42, 1.0, wallTaper);

    let baseH = 0.432 + centerCrown + (slowWave - 0.5) * 0.032 + (curdFold - 0.5) * 0.022 + rimCling;
    var cheeseH = baseH + combinedDomes;

    let dimpleNoise = vnoise(p * 11.0);
    let crestMask = smoothstep(0.70, 0.96, peak1);
    cheeseH -= crestMask * smoothstep(0.64, 0.86, dimpleNoise) * 0.008 * blisterScale;

    let oilLevel = 0.460 + 0.009 * smoothstep(1.08, 0.0, r)
        + 0.004 * (slowWave - 0.5)
        + 0.0010 * sin(u.time * 1.1 + xz.x * 5.0 + xz.y * 4.0);

    let domeMask = clamp((dome1 * 0.88 + dome2 * 0.40) * mix(0.92, 1.32, broil) + rimMask * 0.42, 0.0, 1.45);

    return vec4f(cheeseH, domeMask, oilLevel, peak1);
}

fn sdCeramicDish(p: vec3f) -> f32 {
    let r = length(vec2f(p.x, p.z));
    let ang = select(0.0, atan2(p.z, p.x), r > 1e-4);

    let tY = clamp((p.y - 0.04) / 0.49, 0.0, 1.0);
    let outerR = mix(1.06, 1.30, smoothstep(0.0, 1.0, tY));

    let fluteMask = smoothstep(0.08, 0.19, p.y) * smoothstep(0.49, 0.39, p.y);
    let flute = 0.011 * cos(ang * 32.0) * fluteMask;

    let qOut = vec2f(r - (outerR + flute), abs(p.y - 0.275) - 0.245);
    var dOuter = length(max(qOut, vec2f(0.0))) + min(max(qOut.x, qOut.y), 0.0) - 0.030;

    let qFoot = vec2f(r - 0.99, p.y - 0.025);
    let dFoot = length(max(abs(qFoot) - vec2f(0.05, 0.025), vec2f(0.0))) - 0.008;
    dOuter = smin(dOuter, dFoot, 0.02);

    let qRim = vec2f(r - 1.295, p.y - 0.535);
    let dRim = length(qRim) - 0.056;
    dOuter = smin(dOuter, dRim, 0.035);

    var ph = vec3f(abs(p.x) - 1.39, p.y - 0.455, p.z);
    ph.y -= max(ph.x, 0.0) * 0.16;
    let eh = abs(ph) - vec3f(0.11, 0.022, 0.24);
    let dHandle = length(max(eh, vec3f(0.0))) + min(max(eh.x, max(eh.y, eh.z)), 0.0) - 0.026;
    dOuter = smin(dOuter, dHandle, 0.045);

    let innerR = mix(0.94, 1.185, smoothstep(0.0, 1.0, clamp((p.y - 0.09) / 0.46, 0.0, 1.0)));
    let qInCorner = max(vec2f(r - (innerR - 0.07), -(p.y - 0.17)), vec2f(0.0));
    let dInner = length(qInCorner) + min(max(r - (innerR - 0.07), -(p.y - 0.17)), 0.0) - 0.07;

    let dDish = smax(dOuter, -dInner, 0.022);
    return dDish * 0.85;
}

fn sdCheeseAndOil(p: vec3f) -> f32 {
    let r = length(vec2f(p.x, p.z));
    if (r > 1.30 || p.y > 0.88 || p.y < 0.20) {
        let qb = vec2f(max(r - 1.16, 0.0), max(abs(p.y - 0.48) - 0.18, 0.0));
        return length(qb) + 0.02;
    }

    let cf = evalCheeseField(vec2f(p.x, p.z));
    let cheeseH = cf.x;
    let oilLevel = cf.z;

    let meniscus = smax(cheeseH, oilLevel, 0.014);

    let dHeight = (p.y - meniscus) * 0.42;

    let innerClipR = mix(0.92, 1.155, clamp((p.y - 0.10) / 0.44, 0.0, 1.0));
    let dClip = r - innerClipR;
    let dBottom = 0.22 - p.y;

    return smax(max(dHeight, dBottom), dClip, 0.015);
}

fn map(p: vec3f) -> f32 {
    let dBench = p.y;
    let dDish = sdCeramicDish(p);
    let dFood = sdCheeseAndOil(p);
    return min(dBench, min(dDish, dFood));
}

fn evalMaterial(p: vec3f) -> MatEval {
    let dBench = p.y;
    let dDish = sdCeramicDish(p);
    let dFood = sdCheeseAndOil(p);

    if (dBench <= dDish && dBench <= dFood) {
        return MatEval(MAT_BENCH, vec4f(0.0));
    }
    if (dDish <= dFood) {
        return MatEval(MAT_CERAMIC, vec4f(0.0));
    }

    let cheeseData = evalCheeseField(vec2f(p.x, p.z));
    let cheeseH = cheeseData.x;
    let oilLevel = cheeseData.z;
    let r = length(vec2f(p.x, p.z));

    if (r < 1.14 && (oilLevel - cheeseH) > 0.0022 && abs(p.y - oilLevel) < 0.020) {
        return MatEval(MAT_OIL, cheeseData);
    }
    return MatEval(MAT_CHEESE, cheeseData);
}

fn calcNormal(p: vec3f) -> vec3f {
    let e = 0.0010;
    let k = vec2f(1.0, -1.0);
    return safeNorm(
        vec3f(k.x, k.y, k.y) * map(p + vec3f(k.x, k.y, k.y) * e) +
        vec3f(k.y, k.y, k.x) * map(p + vec3f(k.y, k.y, k.x) * e) +
        vec3f(k.y, k.x, k.y) * map(p + vec3f(k.y, k.x, k.y) * e) +
        vec3f(k.x, k.x, k.x) * map(p + vec3f(k.x, k.x, k.x) * e)
    );
}

fn raymarch(ro: vec3f, rd: vec3f, maxDist: f32) -> f32 {
    var t = 0.0;
    for (var i: i32 = 0; i < 160; i++) {
        let p = ro + rd * t;
        let d = map(p);
        if (d < 0.00045 * (1.0 + 0.25 * t)) {
            return t;
        }
        t += d;
        if (t > maxDist) {
            break;
        }
    }
    return -1.0;
}

fn calcSoftShadow(ro: vec3f, rd: vec3f, tMin: f32, tMax: f32, k: f32, dishOnly: bool) -> f32 {
    var res = 1.0;
    var t = tMin;
    for (var i: i32 = 0; i < 40; i++) {
        let sp = ro + rd * t;
        let h = select(map(sp), sdCeramicDish(sp), dishOnly);
        if (h < 0.0005) {
            return 0.0;
        }
        res = min(res, k * h / max(t, 1e-4));
        t += clamp(h, 0.014, 0.22);
        if (t > tMax || res < 0.005) {
            break;
        }
    }
    return smoothstep(0.0, 1.0, clamp(res, 0.0, 1.0));
}

fn calcAO(pos: vec3f, nor: vec3f) -> f32 {
    var occ = 0.0;
    var sca = 1.0;
    for (var i: i32 = 0; i < 5; i++) {
        let h = 0.016 + 0.042 * f32(i);
        let d = map(pos + h * nor);
        occ += (h - d) * sca;
        sca *= 0.72;
    }
    return clamp(1.0 - 2.3 * occ, 0.14, 1.0);
}

fn softboxPanel(d: vec3f, centerDir: vec3f, halfSize: vec2f, softness: f32) -> f32 {
    let w = safeNorm(centerDir);
    let upRef = select(vec3f(0.0, 1.0, 0.0), vec3f(1.0, 0.0, 0.0), abs(w.y) > 0.92);
    let uu = safeNorm(cross(upRef, w));
    let vv = cross(w, uu);
    let fwd = dot(d, w);
    if (fwd <= 0.05) {
        return 0.0;
    }
    let proj = vec2f(dot(d, uu), dot(d, vv)) / fwd;
    let q = abs(proj) - halfSize;
    let dist = length(max(q, vec2f(0.0))) + min(max(q.x, q.y), 0.0);
    return smoothstep(softness, -softness * 0.5, dist) * smoothstep(0.05, 0.35, fwd);
}

fn evalStudioEnv(rd0: vec3f) -> vec3f {
    let d = safeNorm(rd0);
    let y = d.y;

    var skyLow: vec3f;
    var skyMid: vec3f;
    var skyTop: vec3f;
    if (u.light_mode == 1) {
        skyLow = vec3f(0.11, 0.11, 0.11);
        skyMid = vec3f(0.19, 0.19, 0.19);
        skyTop = vec3f(0.25, 0.25, 0.25);
    } else if (u.light_mode == 2) {
        skyLow = vec3f(0.055, 0.053, 0.052);
        skyMid = vec3f(0.095, 0.092, 0.088);
        skyTop = vec3f(0.135, 0.135, 0.142);
    } else if (u.light_mode == 3) {
        skyLow = vec3f(0.065, 0.062, 0.058);
        skyMid = vec3f(0.115, 0.112, 0.108);
        skyTop = vec3f(0.165, 0.168, 0.175);
    } else {
        skyLow = vec3f(0.095, 0.090, 0.085);
        skyMid = vec3f(0.165, 0.160, 0.155);
        skyTop = vec3f(0.225, 0.230, 0.238);
    }

    var col = mix(skyLow, skyMid, smoothstep(-0.15, 0.28, y));
    col = mix(col, skyTop, smoothstep(0.25, 0.85, y));

    var keyDir: vec3f;
    var fillDir: vec3f;
    var rimDir: vec3f;
    var keyCol: vec3f;
    var fillCol: vec3f;
    var rimCol: vec3f;

    if (u.light_mode == 1) {
        keyDir = safeNorm(vec3f(-0.55, 0.72, 0.42));
        fillDir = safeNorm(vec3f(0.70, 0.45, 0.55));
        rimDir = safeNorm(vec3f(0.25, 0.52, -0.82));
        keyCol = vec3f(1.55);
        fillCol = vec3f(0.72);
        rimCol = vec3f(0.95);
    } else if (u.light_mode == 2) {
        keyDir = safeNorm(vec3f(-0.92, 0.24, 0.30));
        fillDir = safeNorm(vec3f(0.80, 0.32, 0.50));
        rimDir = safeNorm(vec3f(0.55, 0.35, -0.76));
        keyCol = vec3f(1.95, 1.72, 1.45);
        fillCol = vec3f(0.32, 0.35, 0.40);
        rimCol = vec3f(1.05, 0.90, 0.72);
    } else if (u.light_mode == 3) {
        keyDir = safeNorm(vec3f(-0.35, 0.46, -0.82));
        fillDir = safeNorm(vec3f(0.45, 0.55, 0.70));
        rimDir = safeNorm(vec3f(0.25, 0.38, -0.89));
        keyCol = vec3f(2.10, 1.80, 1.48);
        fillCol = vec3f(0.38, 0.41, 0.46);
        rimCol = vec3f(1.65, 1.38, 1.08);
    } else {
        keyDir = safeNorm(vec3f(-0.58, 0.70, 0.42));
        fillDir = safeNorm(vec3f(0.75, 0.46, 0.47));
        rimDir = safeNorm(vec3f(0.32, 0.48, -0.82));
        keyCol = vec3f(1.75, 1.62, 1.44);
        fillCol = vec3f(0.62, 0.67, 0.75);
        rimCol = vec3f(1.30, 1.14, 0.92);
    }

    let sbKey = softboxPanel(d, keyDir, vec2f(0.46, 0.30), 0.32);
    let sbFill = softboxPanel(d, fillDir, vec2f(0.52, 0.36), 0.38);
    let sbRim = softboxPanel(d, rimDir, vec2f(0.58, 0.24), 0.28);

    col += keyCol * sbKey + fillCol * sbFill + rimCol * sbRim;

    let scrim = smoothstep(0.62, 0.95, y);
    col += vec3f(0.20, 0.195, 0.19) * scrim;

    let negFlag1 = smoothstep(0.70, 0.90, dot(d, safeNorm(vec3f(-0.92, 0.12, -0.36))));
    let negFlag2 = smoothstep(0.74, 0.92, dot(d, safeNorm(vec3f(0.88, 0.08, -0.45))));
    col *= (1.0 - 0.62 * negFlag1) * (1.0 - 0.55 * negFlag2);

    let groundMask = smoothstep(0.05, -0.25, y);
    col = mix(col, vec3f(0.07, 0.068, 0.065), groundMask);

    return max(col, vec3f(0.015));
}

fn D_GGX(NoH: f32, a: f32) -> f32 {
    let a2 = a * a;
    let d = (NoH * NoH) * (a2 - 1.0) + 1.0;
    return a2 / max(PI * d * d, 1e-6);
}

fn G_Smith(NoV: f32, NoL: f32, r: f32) -> f32 {
    var k = (r + 1.0);
    k = (k * k) / 8.0;
    let gv = NoV / max(NoV * (1.0 - k) + k, 1e-5);
    let gl = NoL / max(NoL * (1.0 - k) + k, 1e-5);
    return gv * gl;
}

fn F_Schlick(cosTheta: f32, F0: vec3f) -> vec3f {
    return F0 + (vec3f(1.0) - F0) * safePow(1.0 - clamp(cosTheta, 0.0, 1.0), 5.0);
}

fn evalDirectLight(
    N: vec3f, V: vec3f, L: vec3f, Lcol: vec3f, shadow: f32,
    albedo: vec3f, roughness: f32, F0: vec3f, clearcoat: f32, ccRough: f32,
    sssTint: vec3f, sssStrength: f32
) -> vec3f {
    let H = safeNorm(V + L);
    let NoL = max(dot(N, L), 0.0);
    let NoV = max(dot(N, V), 0.001);
    let NoH = max(dot(N, H), 0.0);
    let VoH = max(dot(V, H), 0.0);

    let a = max(roughness * roughness, 0.003);
    let D = D_GGX(NoH, a);
    let G = G_Smith(NoV, NoL, roughness);
    let F = F_Schlick(VoH, F0);

    let spec = (D * G * F) / max(4.0 * NoV * NoL, 0.001);
    let kD = (vec3f(1.0) - F);
    let diff = kD * albedo / PI;

    var outCol = (diff + spec) * Lcol * NoL * shadow;

    if (clearcoat > 0.01) {
        let acc = max(ccRough * ccRough, 0.004);
        let Dcc = D_GGX(NoH, acc);
        let Gcc = G_Smith(NoV, NoL, ccRough);
        let Fcc = 0.04 + 0.96 * safePow(1.0 - VoH, 5.0);
        let specCC = (Dcc * Gcc * Fcc) / max(4.0 * NoV * NoL, 0.001);
        outCol += vec3f(specCC * clearcoat) * Lcol * NoL * shadow;
    }

    if (sssStrength > 0.001) {
        let wrap = clamp((dot(N, L) + 0.50) / 1.50, 0.0, 1.0);
        let backScatter = safePow(clamp(dot(V, -L + N * 0.45), 0.0, 1.0), 2.6);
        let sssShadow = mix(0.30, 1.0, shadow);
        outCol += sssTint * Lcol * (wrap * 0.36 + backScatter * 0.58) * sssStrength * sssShadow;
    }

    return outCol;
}

fn benchContactShadow(p: vec3f) -> f32 {
    let r = length(vec2f(p.x, p.z));
    let footOcc = smoothstep(0.95, 1.52, r);
    let eh = vec2f(abs(p.x) - 1.35, p.z);
    let handleDist = length(max(abs(eh) - vec2f(0.14, 0.24), vec2f(0.0)));
    let handleOcc = smoothstep(0.0, 0.44, handleDist);
    return mix(0.18, 1.0, footOcc) * mix(0.60, 1.0, handleOcc);
}

fn shade(p: vec3f, N: vec3f, V: vec3f, matID: i32, cheeseData: vec4f) -> vec3f {
    var albedo = vec3f(0.5);
    var roughness = 0.5;
    var F0 = vec3f(0.04);
    var clearcoat = 0.0;
    var ccRough = 0.12;
    var sssTint = vec3f(0.0);
    var sssStrength = 0.0;
    var Nmod = N;

    let broil = clamp(u.open, 0.0, 1.0);

    if (matID == MAT_BENCH) {
        let n1 = fbm2(vec2f(p.x, p.z) * 1.6);
        let n2 = fbm2(vec2f(p.x, p.z) * 7.5 + vec2f(3.1, 6.4));
        let vein = smoothstep(0.46, 0.56, fbm2(vec2f(p.x, p.z) * 0.85 + vec2f(n1 * 1.4)));
        let stoneDark = vec3f(0.095, 0.092, 0.088);
        let stoneMid = vec3f(0.145, 0.138, 0.132);
        albedo = mix(stoneDark, stoneMid, n1 * 0.75 + n2 * 0.25);
        albedo = mix(albedo, vec3f(0.185, 0.178, 0.170), vein * 0.22);
        roughness = mix(0.44, 0.60, n2);
        F0 = vec3f(0.036);

        let eps = 0.01;
        let bx = fbm2((vec2f(p.x, p.z) + vec2f(eps, 0.0)) * 7.5) - n2;
        let bz = fbm2((vec2f(p.x, p.z) + vec2f(0.0, eps)) * 7.5) - n2;
        Nmod = safeNorm(N + vec3f(-bx, 0.0, -bz) * 0.22);
    } else if (matID == MAT_CERAMIC) {
        let r = length(vec2f(p.x, p.z));
        let speck = vnoise(vec2f(p.x, p.z) * 26.0 + p.y * 18.0);
        let glazeRipple = fbm2Fast(vec2f(atan2(p.z, p.x + 1e-5) * 4.0, p.y * 10.0));

        let footMask = 1.0 - smoothstep(0.035, 0.075, p.y);
        var glazeCol = mix(vec3f(0.72, 0.69, 0.64), vec3f(0.78, 0.75, 0.70), glazeRipple);
        let rimPatina = smoothstep(0.47, 0.56, p.y) * smoothstep(1.30, 1.18, r);
        let bakeSpot = smoothstep(0.55, 0.82, fbm2Fast(vec2f(p.x, p.z) * 5.2 + vec2f(2.0, 1.3)));
        glazeCol = mix(glazeCol, vec3f(0.48, 0.26, 0.10), rimPatina * bakeSpot * mix(0.26, 0.52, broil));
        glazeCol *= mix(1.0, 0.80, smoothstep(0.86, 0.95, speck) * 0.45);

        let footCol = vec3f(0.46, 0.40, 0.33);
        albedo = mix(glazeCol, footCol, footMask);
        roughness = mix(0.18, 0.72, footMask);
        F0 = vec3f(0.044);
        clearcoat = mix(0.72, 0.0, footMask);
        ccRough = 0.095;
    } else if (matID == MAT_OIL) {
        let oilDepth = max(cheeseData.z - cheeseData.x, 0.0);
        let depthT = clamp(oilDepth * 24.0, 0.0, 1.0);
        let shallowGold = vec3f(0.58, 0.34, 0.065);
        let deepAmber = vec3f(0.32, 0.135, 0.018);
        albedo = mix(shallowGold, deepAmber, depthT);

        let shimmer = fbm2(vec2f(p.x, p.z) * 10.5 + vec2f(u.time * 0.07, -u.time * 0.05));
        roughness = 0.075 + 0.025 * shimmer;
        F0 = vec3f(0.038);
        clearcoat = 0.82;
        ccRough = 0.068 + 0.018 * shimmer;

        sssTint = vec3f(0.85, 0.48, 0.09);
        sssStrength = 0.24;

        let eps = 0.008;
        let rx = fbm2((vec2f(p.x, p.z) + vec2f(eps, 0.0)) * 10.5 + vec2f(u.time * 0.07, -u.time * 0.05)) - shimmer;
        let rz = fbm2((vec2f(p.x, p.z) + vec2f(0.0, eps)) * 10.5 + vec2f(u.time * 0.07, -u.time * 0.05)) - shimmer;
        Nmod = safeNorm(N + vec3f(-rx, 0.0, -rz) * 0.16);
    } else {
        let domeMask = cheeseData.y;
        let peakMask = cheeseData.w;
        let r = length(vec2f(p.x, p.z));

        let mottle = fbm2(vec2f(p.x, p.z) * 4.8 + vec2f(1.3, 5.7));
        let fineCrinkle = fbm2(vec2f(p.x, p.z) * 18.0 + vec2f(7.1, 2.9));
        let stretchGrain = fbm2Fast(vec2f(p.x, p.z) * 9.5 + vec2f(mottle * 1.6));

        let upExposure = clamp(N.y * 0.72 + 0.28, 0.0, 1.0);
        let maillardRaw = domeMask * upExposure * mix(0.75, 1.28, mottle)
            + peakMask * mix(0.32, 0.68, broil)
            + smoothstep(1.00, 1.15, r) * mix(0.32, 0.58, broil);
        let maillard = clamp(maillardRaw, 0.0, 1.45);

        let colCreamy = vec3f(0.76, 0.56, 0.23);
        let colGolden = vec3f(0.62, 0.32, 0.075);
        let colAmber = vec3f(0.36, 0.115, 0.022);
        let colMahogany = vec3f(0.135, 0.036, 0.011);
        let colChar = vec3f(0.038, 0.014, 0.008);

        var c = mix(colCreamy, colGolden, smoothstep(0.12, 0.42, maillard));
        c = mix(c, colAmber, smoothstep(0.38, 0.66, maillard));
        c = mix(c, colMahogany, smoothstep(0.62, 0.88, maillard));
        let charAmount = smoothstep(mix(0.92, 0.74, broil), mix(1.18, 0.98, broil), maillard + (fineCrinkle - 0.5) * 0.18);
        c = mix(c, colChar, charAmount);

        c = mix(c, colCreamy * 1.06, (1.0 - smoothstep(0.18, 0.50, maillard)) * smoothstep(0.52, 0.78, stretchGrain) * 0.22);

        albedo = c;

        let dryCrust = smoothstep(0.48, 0.98, maillard);
        roughness = mix(0.20, 0.54, dryCrust) + (fineCrinkle - 0.5) * 0.09;
        roughness = clamp(roughness, 0.14, 0.68);
        F0 = vec3f(0.038);

        clearcoat = (1.0 - dryCrust * 0.80) * 0.48;
        ccRough = mix(0.15, 0.30, dryCrust);

        sssTint = mix(vec3f(0.90, 0.56, 0.18), vec3f(0.65, 0.20, 0.035), smoothstep(0.26, 0.78, maillard));
        sssStrength = mix(0.32, 0.04, dryCrust);

        let eps = 0.0045;
        let h0 = fineCrinkle;
        let hx = fbm2((vec2f(p.x, p.z) + vec2f(eps, 0.0)) * 18.0 + vec2f(7.1, 2.9));
        let hz = fbm2((vec2f(p.x, p.z) + vec2f(0.0, eps)) * 18.0 + vec2f(7.1, 2.9));
        let bumpAmt = mix(0.16, 0.38, dryCrust);
        Nmod = safeNorm(N + vec3f(-(hx - h0), 0.0, -(hz - h0)) * bumpAmt * 6.5);
    }

    if (u.light_mode == 1) {
        let lumaW = vec3f(0.299, 0.587, 0.114);
        albedo = vec3f(dot(albedo, lumaW));
        sssTint = vec3f(dot(sssTint, lumaW));
    }

    var keyDir: vec3f;
    var fillDir: vec3f;
    var rimDir: vec3f;
    var keyCol: vec3f;
    var fillCol: vec3f;
    var rimCol: vec3f;
    var keyShadowK = 8.5;

    if (u.light_mode == 1) {
        keyDir = safeNorm(vec3f(-0.55, 0.72, 0.42));
        fillDir = safeNorm(vec3f(0.70, 0.45, 0.55));
        rimDir = safeNorm(vec3f(0.25, 0.52, -0.82));
        keyCol = vec3f(1.65);
        fillCol = vec3f(0.62);
        rimCol = vec3f(0.90);
    } else if (u.light_mode == 2) {
        keyDir = safeNorm(vec3f(-0.92, 0.24, 0.30));
        fillDir = safeNorm(vec3f(0.80, 0.32, 0.50));
        rimDir = safeNorm(vec3f(0.55, 0.35, -0.76));
        keyCol = vec3f(2.20, 1.90, 1.55);
        fillCol = vec3f(0.32, 0.36, 0.42);
        rimCol = vec3f(1.08, 0.92, 0.72);
        keyShadowK = 7.0;
    } else if (u.light_mode == 3) {
        keyDir = safeNorm(vec3f(-0.35, 0.46, -0.82));
        fillDir = safeNorm(vec3f(0.45, 0.55, 0.70));
        rimDir = safeNorm(vec3f(0.25, 0.38, -0.89));
        keyCol = vec3f(2.35, 1.98, 1.58);
        fillCol = vec3f(0.40, 0.43, 0.50);
        rimCol = vec3f(1.70, 1.40, 1.05);
        keyShadowK = 8.0;
    } else {
        keyDir = safeNorm(vec3f(-0.58, 0.70, 0.42));
        fillDir = safeNorm(vec3f(0.75, 0.46, 0.47));
        rimDir = safeNorm(vec3f(0.32, 0.48, -0.82));
        keyCol = vec3f(1.85, 1.68, 1.46);
        fillCol = vec3f(0.55, 0.60, 0.68);
        rimCol = vec3f(1.30, 1.12, 0.88);
    }

    var ao = calcAO(p, N);
    if (matID == MAT_BENCH) {
        ao *= benchContactShadow(p);
    }

    let dishOnlyShadow = (matID == MAT_CHEESE || matID == MAT_OIL);
    var shKey = calcSoftShadow(p + N * 0.016, keyDir, 0.028, 5.0, keyShadowK, dishOnlyShadow);
    var shRim = calcSoftShadow(p + N * 0.016, rimDir, 0.028, 4.5, 6.0, dishOnlyShadow);
    if (matID == MAT_BENCH) {
        shKey = mix(0.22, 1.0, shKey);
        shRim = mix(0.42, 1.0, shRim);
    }

    var sssMod = 1.0;
    if (matID == MAT_CHEESE) {
        let thick1 = clamp(map(p + keyDir * 0.045) * 14.0 + 0.5, 0.15, 1.0);
        let thick2 = clamp(map(p + rimDir * 0.045) * 14.0 + 0.5, 0.15, 1.0);
        sssMod = mix(thick1, thick2, 0.45);
    }

    var col = vec3f(0.0);
    col += evalDirectLight(Nmod, V, keyDir, keyCol, shKey, albedo, roughness, F0, clearcoat, ccRough, sssTint, sssStrength * sssMod);
    col += evalDirectLight(Nmod, V, fillDir, fillCol, mix(0.55, 1.0, ao), albedo, roughness, F0, clearcoat, ccRough, sssTint, sssStrength * 0.40);
    col += evalDirectLight(Nmod, V, rimDir, rimCol, shRim, albedo, roughness, F0, clearcoat, ccRough, sssTint, sssStrength * 1.10 * sssMod);

    let R = reflect(-V, Nmod);
    let NoV = max(dot(Nmod, V), 0.001);
    let Fenv = F_Schlick(NoV, F0);

    let envDiff = evalStudioEnv(Nmod) * 0.48 + evalStudioEnv(vec3f(0.0, 1.0, 0.0)) * 0.18;
    col += (vec3f(1.0) - Fenv) * albedo * envDiff * ao * 0.58;

    let envSpecSharp = evalStudioEnv(R);
    let envSpecSoft = evalStudioEnv(safeNorm(mix(R, Nmod, roughness * 0.88)));
    let envSpec = mix(envSpecSharp, envSpecSoft, clamp(roughness * 1.15, 0.0, 1.0));
    let specOcc = mix(ao, 1.0, 0.32);
    col += Fenv * envSpec * (1.0 - roughness * 0.68) * specOcc * 0.72;

    if (clearcoat > 0.01) {
        let Fcc = 0.04 + 0.96 * safePow(1.0 - NoV, 5.0);
        let envCC = mix(evalStudioEnv(R), envSpecSoft, clamp(ccRough * 1.8, 0.0, 1.0));
        col += vec3f(Fcc * clearcoat) * envCC * specOcc * 0.78;
    }

    if (matID == MAT_CERAMIC && u.light_mode != 1) {
        let r = length(vec2f(p.x, p.z));
        let innerBounce = smoothstep(1.26, 1.14, r) * smoothstep(0.38, 0.56, p.y);
        col += vec3f(0.18, 0.095, 0.02) * innerBounce * 0.28 * ao;
    }

    return col;
}

fn acesToneMap(x: vec3f) -> vec3f {
    let a = 2.51;
    let b = 0.03;
    let c = 2.43;
    let d = 0.59;
    let e = 0.14;
    return clamp((x * (a * x + b)) / max(x * (c * x + d) + vec3f(e), vec3f(1e-5)), vec3f(0.0), vec3f(1.0));
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    let uv = (fc - 0.5 * u.res) / max(u.res.y, 1.0);

    var ro: vec3f;
    var ta: vec3f;
    var fov: f32;
    if (u.cam_mode == 1) {
        ro = vec3f(0.18, 1.16, 1.26);
        ta = vec3f(-0.04, 0.46, 0.06);
        fov = 1.95;
    } else {
        ro = vec3f(0.28, 2.15, 3.28);
        ta = vec3f(0.0, 0.34, 0.02);
        fov = 1.58;
    }

    let cw = safeNorm(ta - ro);
    let cu = safeNorm(cross(cw, vec3f(0.0, 1.0, 0.0)));
    let cv = cross(cu, cw);
    let rd = safeNorm(uv.x * cu + uv.y * cv + fov * cw);

    var col = evalStudioEnv(rd) * 0.46;

    let maxDist = 18.0;
    let t = raymarch(ro, rd, maxDist);

    if (t > 0.0) {
        let p = ro + rd * t;
        let N = calcNormal(p);
        let V = -rd;
        let me = evalMaterial(p);
        let matID = me.matID;
        let cheeseData = me.cheeseData;
        col = shade(p, N, V, matID, cheeseData);

        if (matID == MAT_BENCH) {
            let fog = 1.0 - exp(-0.016 * t * t);
            let bgCol = evalStudioEnv(vec3f(rd.x, max(rd.y, 0.02), rd.z)) * 0.46;
            col = mix(col, bgCol, clamp(fog, 0.0, 0.92));
        }
    }

    var exposure = select(0.66, 0.72, u.light_mode == 2);
    if (u.light_mode == 3) {
        exposure = 0.68;
    }
    if (u.cam_mode == 1) {
        exposure *= 0.92;
    }
    col *= exposure;
    col = acesToneMap(col);

    if (u.light_mode == 1) {
        col = vec3f(dot(col, vec3f(0.299, 0.587, 0.114)));
    }

    let vig = 1.0 - 0.14 * dot(uv, uv);
    col *= clamp(vig, 0.80, 1.0);

    col = safePow3(col, vec3f(1.0 / 2.2));

    col = clamp(col, vec3f(0.045), vec3f(0.915));

    return vec4f(col, 1.0);
}
