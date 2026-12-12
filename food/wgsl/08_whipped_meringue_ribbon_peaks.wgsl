// 08_whipped_meringue_ribbon_peaks.wgsl
// Whipped meringue with curling ribbon peaks on a slate plate. Faithful port of
// food/lib/08_whipped_meringue_ribbon_peaks.glsl.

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
const MAT_PLATE: i32 = 1;
const MAT_MERINGUE: i32 = 2;

fn safeSqrt(x: f32) -> f32 { return sqrt(max(x, 0.0)); }
fn safePow(x: f32, y: f32) -> f32 { return pow(max(x, 0.0), y); }

fn safeNorm(v: vec3f) -> vec3f {
    let l = length(v);
    if (l > 1e-6) {
        return v / l;
    }
    return vec3f(0.0, 1.0, 0.0);
}

fn safeAtan(y: f32, x: f32) -> f32 {
    if (abs(x) + abs(y) > 1e-6) {
        return atan2(y, x);
    }
    return 0.0;
}

fn rot2(a: f32) -> mat2x2f {
    let c = cos(a);
    let s = sin(a);
    return mat2x2f(c, -s, s, c);
}

fn rot2xz(q: vec3f, a: f32) -> vec3f {
    let c = cos(a);
    let s = sin(a);
    return vec3f(c * q.x + s * q.z, q.y, -s * q.x + c * q.z);
}

fn smin(a: f32, b: f32, k: f32) -> f32 {
    let h = clamp(0.5 + 0.5 * (b - a) / max(k, 1e-5), 0.0, 1.0);
    return mix(b, a, h) - k * h * (1.0 - h);
}

fn smax(a: f32, b: f32, k: f32) -> f32 {
    return -smin(-a, -b, k);
}

fn hash12(p: vec2f) -> f32 {
    var p3 = fract(vec3f(p.x, p.y, p.x) * 0.1031);
    p3 += vec3f(dot(p3, p3.yzx + 33.33));
    return fract((p3.x + p3.y) * p3.z);
}

fn hash13(p3in: vec3f) -> f32 {
    var p3 = fract(p3in * 0.1031);
    p3 += vec3f(dot(p3, p3.zyx + 31.32));
    return fract((p3.x + p3.y) * p3.z);
}

fn noise3(p: vec3f) -> f32 {
    let i = floor(p);
    var f = fract(p);
    f = f * f * (3.0 - 2.0 * f);

    let n000 = hash13(i + vec3f(0.0, 0.0, 0.0));
    let n100 = hash13(i + vec3f(1.0, 0.0, 0.0));
    let n010 = hash13(i + vec3f(0.0, 1.0, 0.0));
    let n110 = hash13(i + vec3f(1.0, 1.0, 0.0));
    let n001 = hash13(i + vec3f(0.0, 0.0, 1.0));
    let n101 = hash13(i + vec3f(1.0, 0.0, 1.0));
    let n011 = hash13(i + vec3f(0.0, 1.0, 1.0));
    let n111 = hash13(i + vec3f(1.0, 1.0, 1.0));

    let nx00 = mix(n000, n100, f.x);
    let nx10 = mix(n010, n110, f.x);
    let nx01 = mix(n001, n101, f.x);
    let nx11 = mix(n011, n111, f.x);

    let nxy0 = mix(nx00, nx10, f.y);
    let nxy1 = mix(nx01, nx11, f.y);
    return mix(nxy0, nxy1, f.z);
}

fn fbm3(p0: vec3f) -> f32 {
    var p = p0;
    var v = 0.0;
    var a = 0.5;
    for (var i: i32 = 0; i < 4; i++) {
        v += a * noise3(p);
        p = p * 2.03 + vec3f(13.1, 7.7, 19.3);
        a *= 0.5;
    }
    return v;
}

fn sdPlate(p: vec3f) -> f32 {
    let r = length(vec2f(p.x, p.z));
    let rimT = smoothstep(1.00, 1.46, r);
    var topY = 0.052 + 0.068 * rimT;
    let botY = 0.018 + 0.048 * smoothstep(1.06, 1.50, r);
    topY -= 0.006 * (1.0 - smoothstep(0.0, 0.95, r));

    let halfH = 0.5 * (topY - botY);
    let midY = 0.5 * (topY + botY);
    let q = vec2f(max(r - 1.48, 0.0), abs(p.y - midY) - halfH);
    return (length(max(q, vec2f(0.0))) + min(max(q.x, q.y), 0.0) - 0.018) * 0.78;
}

fn sdWhippedCurl(
    p: vec3f,
    arcCenter: vec3f,
    rStart: f32,
    rShrink: f32,
    phiMin: f32,
    phiMax: f32,
    radBase: f32,
    radTip: f32,
    twistRate: f32,
    zSway: f32
) -> f32 {
    let v = p - arcCenter;
    var phi = safeAtan(v.y, -v.x);
    if (phi < -1.25) {
        phi += TAU;
    }

    let phiC = clamp(phi, phiMin, phiMax);
    let t = clamp((phiC - phiMin) / max(phiMax - phiMin, 1e-4), 0.0, 1.0);

    let rArc = rStart * (1.0 - rShrink * t);
    let dr = length(v.xy) - rArc;
    let dz = v.z - zSway * sin(t * 2.6);

    var cs = rot2(t * twistRate) * vec2f(dr, dz);
    let ang = safeAtan(cs.y, cs.x);

    let s3 = sin(1.5 * ang);
    let flute = 1.0 - safeSqrt(s3 * s3 + 0.025);
    cs.y *= mix(1.0, 1.38, t * t);

    var rad = mix(radBase, radTip, safePow(t, 0.78));
    rad *= (0.76 + 0.42 * flute);

    let dCross = length(cs) - rad;
    let dEnd = abs(phi - phiC) * rArc;

    if (dEnd > 0.0) {
        return safeSqrt(max(dCross, 0.0) * max(dCross, 0.0) + dEnd * dEnd) + min(dCross, 0.0);
    }
    return dCross;
}

fn meringueRidgeProfile(q: vec3f) -> f32 {
    let a = safeAtan(q.z, q.x);
    let yPos = max(q.y, 0.0);
    let swirl = a + 2.35 * safePow(yPos, 0.88);
    let s7 = sin(3.5 * swirl);
    let ridge7 = 1.0 - safeSqrt(s7 * s7 + 0.020);

    let s3 = sin(1.5 * (a + 1.55 * yPos) + 0.65);
    let ridge3 = 1.0 - safeSqrt(s3 * s3 + 0.060);

    return ridge7 * 0.78 + ridge3 * 0.22;
}

fn sdMeringue(p: vec3f) -> f32 {
    let q = p - vec3f(0.0, 0.064, 0.0);

    let rBound = length(q - vec3f(0.08, 0.56, 0.0));
    if (rBound > 1.55) {
        return rBound - 1.32;
    }

    let yDom = q.y - 0.33;
    let taper = mix(1.02, 0.36, smoothstep(-0.28, 0.60, yDom));
    let pd = vec3f(q.x / taper, yDom / 0.58, q.z / taper);
    var dDome = (length(pd) - 0.94) * min(taper, 0.58);

    let hNorm = clamp(q.y / 0.92, 0.0, 1.0);
    let ridgeVal = meringueRidgeProfile(q);
    let ridgeAmp = 0.125 * smoothstep(0.0, 0.18, hNorm) * (1.0 - 0.25 * hNorm) + 0.025;
    dDome -= ridgeAmp * (ridgeVal - 0.42);

    let dBaseTuck = -(q.y + 0.004);
    dDome = smax(dDome, dBaseTuck, 0.032);

    let dPeakMain = sdWhippedCurl(
        q,
        vec3f(0.35, 0.74, 0.03),
        0.38,
        0.34,
        -0.30,
        2.12,
        0.27,
        0.011,
        2.4,
        0.075
    );

    let q2 = rot2xz(q, 2.15);
    let dPeak2 = sdWhippedCurl(
        q2,
        vec3f(0.56, 0.54, 0.02),
        0.30,
        0.30,
        -0.25,
        1.78,
        0.21,
        0.014,
        2.1,
        -0.05
    );

    let q3 = rot2xz(q, -2.05);
    let dPeak3 = sdWhippedCurl(
        q3,
        vec3f(0.58, 0.46, -0.02),
        0.27,
        0.28,
        -0.25,
        1.65,
        0.19,
        0.015,
        -1.9,
        0.04
    );

    var d = smin(dDome, dPeakMain, 0.14);
    d = smin(d, dPeak2, 0.13);
    d = smin(d, dPeak3, 0.12);

    return d * 0.62;
}

fn map(p: vec3f) -> f32 {
    let dBench = p.y;
    let dPlate = sdPlate(p);
    let dMer = sdMeringue(p);
    return min(dBench, min(dPlate, dMer));
}

fn mapShadow(p: vec3f) -> f32 {
    return min(sdPlate(p), sdMeringue(p));
}

fn mapMat(p: vec3f) -> i32 {
    let dBench = p.y;
    let dPlate = sdPlate(p);
    let dMer = sdMeringue(p);
    if (dMer <= dPlate && dMer <= dBench) {
        return MAT_MERINGUE;
    }
    if (dPlate <= dBench) {
        return MAT_PLATE;
    }
    return MAT_BENCH;
}

fn calcNormal(p: vec3f) -> vec3f {
    let e = 0.00055;
    let k = vec2f(1.0, -1.0);
    return safeNorm(
        vec3f(k.x, k.y, k.y) * map(p + vec3f(k.x, k.y, k.y) * e) +
        vec3f(k.y, k.y, k.x) * map(p + vec3f(k.y, k.y, k.x) * e) +
        vec3f(k.y, k.x, k.y) * map(p + vec3f(k.y, k.x, k.y) * e) +
        vec3f(k.x, k.x, k.x) * map(p + vec3f(k.x, k.x, k.x) * e)
    );
}

fn raymarch(ro: vec3f, rd: vec3f, tMax: f32) -> f32 {
    var t = 0.01;
    for (var i: i32 = 0; i < 128; i++) {
        let p = ro + rd * t;
        let d = map(p);
        if (d < 0.00045 * (1.0 + 0.35 * t)) {
            return t;
        }
        t += d;
        if (t > tMax) {
            break;
        }
    }
    return -1.0;
}

fn calcSoftShadow(ro: vec3f, rd: vec3f, tMin: f32, tMax: f32, k: f32) -> f32 {
    var res = 1.0;
    var t = tMin;
    var ph = 1e20;
    for (var i: i32 = 0; i < 56; i++) {
        let h = mapShadow(ro + rd * t);
        if (h < 0.0005) {
            return 0.0;
        }
        let y = select(0.0, (h * h) / max(2.0 * ph, 1e-6), i != 0);
        let d = safeSqrt(max(0.0, h * h - y * y));
        res = min(res, k * d / max(t - y, 1e-4));
        ph = h;
        t += clamp(h, 0.008, 0.18);
        if (t > tMax) {
            break;
        }
    }
    res = clamp(res, 0.0, 1.0);
    return res * res * (3.0 - 2.0 * res);
}

fn calcAO(pos: vec3f, nor: vec3f) -> f32 {
    var occ = 0.0;
    var sca = 1.0;
    for (var i: i32 = 0; i < 5; i++) {
        let h = 0.018 + 0.065 * f32(i);
        let d = map(pos + nor * h);
        occ += (h - d) * sca;
        sca *= 0.72;
    }
    return clamp(1.0 - 2.6 * occ, 0.05, 1.0);
}

fn calcThickness(p: vec3f, dir: vec3f) -> f32 {
    let d1 = map(p + dir * 0.055);
    let d2 = map(p + dir * 0.140);
    let d3 = map(p + dir * 0.260);
    let trans = clamp(d1 / 0.055, 0.0, 1.0) * 0.45
        + clamp(d2 / 0.140, 0.0, 1.0) * 0.35
        + clamp(d3 / 0.260, 0.0, 1.0) * 0.20;
    return clamp(trans, 0.0, 1.0);
}

fn studioEnv(rd: vec3f, lightMode: i32) -> vec3f {
    let y = clamp(rd.y, -1.0, 1.0);

    var skyLow = vec3f(0.11, 0.115, 0.125);
    var skyMid = vec3f(0.24, 0.245, 0.255);
    var skyHigh = vec3f(0.34, 0.35, 0.37);

    if (lightMode == 1) {
        skyLow = vec3f(0.13);
        skyMid = vec3f(0.26);
        skyHigh = vec3f(0.36);
    } else if (lightMode == 2) {
        skyLow = vec3f(0.06, 0.065, 0.075);
        skyMid = vec3f(0.13, 0.135, 0.15);
        skyHigh = vec3f(0.19, 0.20, 0.22);
    } else if (lightMode == 3) {
        skyLow = vec3f(0.05, 0.055, 0.065);
        skyMid = vec3f(0.11, 0.115, 0.13);
        skyHigh = vec3f(0.16, 0.17, 0.19);
    }

    var col = mix(skyLow, skyMid, smoothstep(-0.15, 0.25, y));
    col = mix(col, skyHigh, smoothstep(0.25, 0.85, y));

    let ovDir = safeNorm(vec3f(-0.15, 0.96, 0.22));
    let ovBox = smoothstep(0.84, 0.96, dot(rd, ovDir));

    var keyBoxDir = safeNorm(vec3f(-0.68, 0.56, 0.48));
    if (lightMode == 2) {
        keyBoxDir = safeNorm(vec3f(-0.92, 0.22, 0.32));
    }
    if (lightMode == 3) {
        keyBoxDir = safeNorm(vec3f(-0.35, 0.42, -0.84));
    }

    let kbU = safeNorm(cross(vec3f(0.0, 1.0, 0.0), keyBoxDir));
    let kbV = cross(keyBoxDir, kbU);
    let kbDot = dot(rd, keyBoxDir);
    let kbUV = vec2f(dot(rd, kbU), dot(rd, kbV)) / max(kbDot, 0.15);
    var keyRect = 0.0;
    if (kbDot > 0.0) {
        keyRect = smoothstep(0.55, 0.36, abs(kbUV.x)) * smoothstep(0.42, 0.26, abs(kbUV.y));
    }

    let fillBoxDir = safeNorm(vec3f(0.78, 0.34, 0.52));
    let fillSpot = smoothstep(0.76, 0.94, dot(rd, fillBoxDir));

    let rimBoxDir = safeNorm(vec3f(0.48, 0.46, -0.75));
    let rimSpot = smoothstep(0.82, 0.96, dot(rd, rimBoxDir));

    let keyTint = select(vec3f(1.03, 0.98, 0.92), vec3f(1.0), lightMode == 1);
    let fillTint = select(vec3f(0.86, 0.93, 1.04), vec3f(0.95), lightMode == 1);
    let rimTint = select(vec3f(1.05, 0.96, 0.86), vec3f(1.0), lightMode == 1);

    if (lightMode == 0) {
        col += keyTint * keyRect * 2.20;
        col += vec3f(0.98, 0.97, 0.96) * ovBox * 1.15;
        col += fillTint * fillSpot * 0.72;
        col += rimTint * rimSpot * 1.45;
    } else if (lightMode == 1) {
        col += vec3f(1.0) * keyRect * 2.00;
        col += vec3f(1.0) * ovBox * 1.10;
        col += vec3f(0.9) * fillSpot * 0.75;
        col += vec3f(1.0) * rimSpot * 1.20;
    } else if (lightMode == 2) {
        col += keyTint * keyRect * 2.95;
        col += vec3f(0.9) * ovBox * 0.35;
        col += fillTint * fillSpot * 0.22;
        col += rimTint * rimSpot * 0.90;
    } else {
        col += rimTint * keyRect * 3.10;
        col += rimTint * rimSpot * 2.20;
        col += vec3f(0.9) * ovBox * 0.45;
        col += fillTint * fillSpot * 0.25;
    }

    let negDir1 = safeNorm(vec3f(0.86, 0.14, -0.48));
    let neg1 = smoothstep(0.68, 0.88, dot(rd, negDir1));
    let negDir2 = safeNorm(vec3f(-0.82, 0.08, -0.56));
    let neg2 = smoothstep(0.72, 0.90, dot(rd, negDir2));
    col *= (1.0 - 0.58 * neg1) * (1.0 - 0.45 * neg2);

    if (y < 0.0) {
        col = mix(col, vec3f(0.08, 0.082, 0.088), smoothstep(0.0, -0.35, y));
    }

    return col;
}

fn D_GGX(NoH: f32, a: f32) -> f32 {
    let a2 = a * a;
    let d = (NoH * NoH) * (a2 - 1.0) + 1.0;
    return a2 / max(PI * d * d, 1e-6);
}

fn V_SmithGGX(NoV: f32, NoL: f32, a: f32) -> f32 {
    let a2 = a * a;
    let ggxV = NoL * safeSqrt(NoV * NoV * (1.0 - a2) + a2);
    let ggxL = NoV * safeSqrt(NoL * NoL * (1.0 - a2) + a2);
    return 0.5 / max(ggxV + ggxL, 1e-5);
}

fn F_Schlick(VoH: f32, F0: vec3f) -> vec3f {
    return F0 + (vec3f(1.0) - F0) * safePow(1.0 - clamp(VoH, 0.0, 1.0), 5.0);
}

fn evalDirectPBR(N: vec3f, V: vec3f, L: vec3f, albedo: vec3f, rough: f32, F0: vec3f, specScale: f32) -> vec3f {
    let NoL = max(dot(N, L), 0.0);
    if (NoL <= 0.0) {
        return vec3f(0.0);
    }
    let NoV = max(dot(N, V), 1e-4);
    let H = safeNorm(V + L);
    let NoH = max(dot(N, H), 0.0);
    let VoH = max(dot(V, H), 0.0);

    let a = max(rough * rough, 0.004);
    let D = D_GGX(NoH, a);
    let Vis = V_SmithGGX(NoV, NoL, a);
    let F = F_Schlick(VoH, F0);

    let spec = D * Vis * F * specScale;
    let diff = (vec3f(1.0) - F) * albedo / PI;
    return (diff + spec) * NoL;
}

fn meringueMicroHeight(p: vec3f) -> f32 {
    let q = p - vec3f(0.0, 0.064, 0.0);
    let a = safeAtan(q.z, q.x);
    let yPos = max(q.y, 0.0);

    let swirlPhase = a + 2.35 * safePow(yPos, 0.88);
    let stria1 = sin(swirlPhase * 42.0 + noise3(q * 7.5) * 2.4);
    let stria2 = sin(swirlPhase * 86.0 - yPos * 18.0 + noise3(q * 15.0) * 1.8);
    let striations = (0.62 * stria1 + 0.38 * stria2) * 0.0022;

    let bub1 = noise3(q * 48.0);
    let bub2 = noise3(q * 96.0 + vec3f(4.1, 8.2, 2.7));
    let microBubbles = (smoothstep(0.62, 0.92, bub1) * 0.65 + smoothstep(0.65, 0.95, bub2) * 0.35) * 0.0014;

    return striations - microBubbles;
}

fn perturbMeringueNormal(p: vec3f, N: vec3f, strength: f32) -> vec3f {
    let e = 0.0025;
    let h0 = meringueMicroHeight(p);
    let hx = meringueMicroHeight(p + vec3f(e, 0.0, 0.0));
    let hy = meringueMicroHeight(p + vec3f(0.0, e, 0.0));
    let hz = meringueMicroHeight(p + vec3f(0.0, 0.0, e));
    var g = vec3f(hx - h0, hy - h0, hz - h0) / e;
    g -= N * dot(g, N);
    return safeNorm(N - g * strength);
}

fn computeToastAmount(p: vec3f, N: vec3f) -> f32 {
    let openClamped = clamp(u.open, 0.0, 1.0);
    if (openClamped <= 0.001) {
        return 0.0;
    }

    let q = p - vec3f(0.0, 0.064, 0.0);
    let ridgeVal = meringueRidgeProfile(q);

    let hMask = smoothstep(0.24, 1.08, q.y);
    let crestMask = smoothstep(0.45, 0.95, ridgeVal);
    let peakMask = smoothstep(0.68, 1.18, q.y);
    let flameNoise = fbm3(q * 4.2 + vec3f(1.7, 0.3, 2.9));

    var exposure = hMask * 0.52 + crestMask * 0.38 * smoothstep(0.12, 0.55, q.y)
        + peakMask * 0.55 + (flameNoise - 0.48) * 0.34;
    exposure += max(N.y, 0.0) * 0.16;

    let threshold = mix(1.08, 0.28, openClamped);
    let toast = smoothstep(threshold, threshold + 0.42, exposure);
    return clamp(toast * smoothstep(0.0, 0.12, openClamped), 0.0, 1.0);
}

fn shade(p: vec3f, N: vec3f, V: vec3f, matId: i32) -> vec3f {
    var keyDir: vec3f;
    var fillDir: vec3f;
    var rimDir: vec3f;
    var keyCol: vec3f;
    var fillCol: vec3f;
    var rimCol: vec3f;

    if (u.light_mode == 0) {
        keyDir = safeNorm(vec3f(-0.62, 0.62, 0.48));
        fillDir = safeNorm(vec3f(0.76, 0.38, 0.52));
        rimDir = safeNorm(vec3f(0.44, 0.48, -0.76));
        keyCol = vec3f(1.04, 0.98, 0.91) * 2.55;
        fillCol = vec3f(0.84, 0.91, 1.02) * 0.72;
        rimCol = vec3f(1.05, 0.95, 0.84) * 1.45;
    } else if (u.light_mode == 1) {
        keyDir = safeNorm(vec3f(-0.62, 0.62, 0.48));
        fillDir = safeNorm(vec3f(0.76, 0.38, 0.52));
        rimDir = safeNorm(vec3f(0.44, 0.48, -0.76));
        keyCol = vec3f(1.0) * 2.45;
        fillCol = vec3f(0.95) * 0.78;
        rimCol = vec3f(1.0) * 1.25;
    } else if (u.light_mode == 2) {
        keyDir = safeNorm(vec3f(-0.90, 0.24, 0.36));
        fillDir = safeNorm(vec3f(0.72, 0.42, 0.55));
        rimDir = safeNorm(vec3f(0.55, 0.32, -0.77));
        keyCol = vec3f(1.06, 0.97, 0.88) * 3.15;
        fillCol = vec3f(0.80, 0.88, 1.00) * 0.36;
        rimCol = vec3f(1.02, 0.94, 0.86) * 0.95;
    } else {
        keyDir = safeNorm(vec3f(-0.32, 0.44, -0.84));
        fillDir = safeNorm(vec3f(-0.55, 0.48, 0.68));
        rimDir = safeNorm(vec3f(0.52, 0.44, -0.73));
        keyCol = vec3f(1.08, 0.96, 0.82) * 3.10;
        fillCol = vec3f(0.86, 0.92, 1.02) * 0.48;
        rimCol = vec3f(1.06, 0.94, 0.80) * 2.05;
    }

    let ao = calcAO(p, N);
    let shKey = calcSoftShadow(p + N * 0.006, keyDir, 0.024, 5.5, 8.5);
    let shRim = calcSoftShadow(p + N * 0.006, rimDir, 0.024, 5.0, 8.0);

    var col = vec3f(0.0);

    if (matId == MAT_MERINGUE) {
        let Ndet = perturbMeringueNormal(p, N, 0.85);

        let ivoryAlbedo = select(vec3f(0.96, 0.935, 0.885), vec3f(0.91), u.light_mode == 1);

        let toast = computeToastAmount(p, N);
        let toastGold = select(vec3f(0.84, 0.56, 0.24), vec3f(0.64), u.light_mode == 1);
        let toastDeep = select(vec3f(0.36, 0.16, 0.06), vec3f(0.28), u.light_mode == 1);
        let toastedCol = mix(toastGold, toastDeep, smoothstep(0.48, 0.96, toast));
        let albedo = mix(ivoryAlbedo, toastedCol, smoothstep(0.05, 0.85, toast));

        let microVar = noise3(p * 32.0);
        let roughWet = mix(0.12, 0.26, toast) + (microVar - 0.5) * 0.03;
        let roughSatin = mix(0.40, 0.52, toast);
        let F0 = vec3f(0.032);

        col += (evalDirectPBR(Ndet, V, keyDir, albedo, roughWet, F0, 0.95)
            + evalDirectPBR(Ndet, V, keyDir, vec3f(0.0), roughSatin, F0, 0.35)) * keyCol * shKey;

        col += (evalDirectPBR(Ndet, V, fillDir, albedo, roughWet, F0, 0.85)
            + evalDirectPBR(Ndet, V, fillDir, vec3f(0.0), roughSatin, F0, 0.30)) * fillCol * (0.45 + 0.55 * ao);

        col += (evalDirectPBR(Ndet, V, rimDir, albedo, roughWet, F0, 1.05)
            + evalDirectPBR(Ndet, V, rimDir, vec3f(0.0), roughSatin, F0, 0.30)) * rimCol * shRim;

        let transKey = calcThickness(p - N * 0.012, keyDir);
        let transRim = calcThickness(p - N * 0.012, rimDir);
        let transView = calcThickness(p - N * 0.010, -V);

        let wrapKey = clamp((dot(Ndet, keyDir) + 0.55) / 1.55, 0.0, 1.0);
        let backKey = safePow(clamp(dot(V, -keyDir + Ndet * 0.35), 0.0, 1.0), 2.5);
        let backRim = safePow(clamp(dot(V, -rimDir + Ndet * 0.35), 0.0, 1.0), 2.2);

        let sssTint = select(mix(vec3f(1.00, 0.86, 0.66), vec3f(0.86, 0.44, 0.16), toast * 0.75), vec3f(0.88), u.light_mode == 1);

        let sssBoost = select(0.95, 1.55, u.light_mode == 3);
        let sss = sssTint * (
            keyCol * (0.20 * wrapKey * (0.4 + 0.6 * transKey) + 0.48 * backKey * transKey)
            + rimCol * (0.22 * transRim + 0.58 * backRim * transRim)
            + fillCol * (0.14 * transView)
        ) * sssBoost * (1.0 - 0.55 * toast);
        col += sss * albedo;

        let R = reflect(-V, Ndet);
        let NoV = max(dot(Ndet, V), 0.0);
        let Fenv = F_Schlick(NoV, F0);
        let envSharp = studioEnv(R, u.light_mode);
        let envBroad = studioEnv(safeNorm(mix(R, Ndet, 0.55)), u.light_mode);
        let envDiff = studioEnv(Ndet, u.light_mode);

        col += envDiff * albedo * 0.24 * ao;
        col += mix(envSharp, envBroad, clamp(roughWet * 2.2, 0.0, 1.0)) * Fenv * mix(1.05, 0.65, toast) * (0.35 + 0.65 * ao);
        let fresnelRim = safePow(1.0 - NoV, 3.8);
        col += envBroad * ivoryAlbedo * fresnelRim * 0.14 * ao;

        let downMask = clamp(-Ndet.y * 0.5 + 0.5, 0.0, 1.0);
        col += vec3f(0.06, 0.062, 0.066) * albedo * downMask * ao;
    } else if (matId == MAT_PLATE) {
        let r = length(vec2f(p.x, p.z));
        let grain = fbm3(p * 16.0);
        let speckle = smoothstep(0.76, 0.94, noise3(p * 65.0));
        let rings = sin(r * 135.0 + grain * 2.0) * 0.5 + 0.5;

        let slateBase = select(vec3f(0.088, 0.092, 0.100), vec3f(0.105), u.light_mode == 1);
        let slateRim = select(vec3f(0.118, 0.115, 0.112), vec3f(0.135), u.light_mode == 1);
        let rimWear = smoothstep(1.36, 1.50, r);

        var albedo = mix(slateBase, slateRim, rimWear * 0.65);
        albedo *= (0.92 + 0.16 * grain);
        albedo += vec3f(0.024, 0.023, 0.021) * speckle;

        let radial = safeNorm(vec3f(p.x, 0.0, p.z));
        let Nplate = safeNorm(N + radial * ((rings - 0.5) * 0.005) + vec3f(grain - 0.5, 0.0, speckle - 0.5) * 0.010);

        let rough = mix(0.64, 0.52, rimWear) + (grain - 0.5) * 0.07;
        let F0 = vec3f(0.038);

        let domeContact = smoothstep(0.62, 1.12, r);
        let plateAO = ao * mix(0.64, 1.0, domeContact);

        col += evalDirectPBR(Nplate, V, keyDir, albedo, rough, F0, 0.75) * keyCol * shKey;
        col += evalDirectPBR(Nplate, V, fillDir, albedo, rough, F0, 0.65) * fillCol * plateAO;
        col += evalDirectPBR(Nplate, V, rimDir, albedo, rough, F0, 0.80) * rimCol * shRim;

        let R = reflect(-V, Nplate);
        let NoV = max(dot(Nplate, V), 0.0);
        let Fenv = F_Schlick(NoV, F0);
        let envRef = studioEnv(safeNorm(mix(R, Nplate, 0.65)), u.light_mode);
        let envDiff = studioEnv(Nplate, u.light_mode);

        col += envDiff * albedo * 0.38 * plateAO;
        col += envRef * Fenv * 0.55 * plateAO;

        let bounceR = exp(-r * r * 1.15) * smoothstep(0.04, 0.075, p.y);
        let merBounce = select(vec3f(0.11, 0.102, 0.092), vec3f(0.10), u.light_mode == 1);
        col += merBounce * albedo * bounceR * (0.45 + 0.55 * shKey);
    } else {
        let r = length(vec2f(p.x, p.z));
        let grain = fbm3(vec3f(p.x * 2.8, p.z * 2.8, 1.3));
        let fineG = noise3(vec3f(p.x * 26.0, p.z * 26.0, 0.5));

        let benchBase = select(vec3f(0.23, 0.225, 0.220), vec3f(0.24), u.light_mode == 1);
        let albedo = benchBase * (0.93 + 0.14 * grain + 0.04 * (fineG - 0.5));
        let rough = 0.78 + 0.08 * (grain - 0.5);
        let F0 = vec3f(0.025);

        let plateContact = smoothstep(1.18, 1.72, r);
        let benchAO = ao * mix(0.28, 1.0, plateContact);

        col += evalDirectPBR(N, V, keyDir, albedo, rough, F0, 0.40) * keyCol * shKey;
        col += evalDirectPBR(N, V, fillDir, albedo, rough, F0, 0.35) * fillCol * benchAO;
        col += evalDirectPBR(N, V, rimDir, albedo, rough, F0, 0.40) * rimCol * shRim;

        let envDiff = studioEnv(N, u.light_mode);
        col += envDiff * albedo * 0.32 * benchAO;

        let fog = 1.0 - exp(-0.011 * r * r);
        let bgCol = studioEnv(safeNorm(vec3f(-V.x, max(-V.y, 0.02), -V.z)), u.light_mode);
        col = mix(col, bgCol, clamp(fog, 0.0, 1.0));
    }

    return col;
}

fn acesFilm(x: vec3f) -> vec3f {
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

    let orbit = 0.18 * sin(u.time * 0.25);

    var ro: vec3f;
    var ta: vec3f;
    var focal: f32;

    if (u.cam_mode == 1) {
        let a = 0.35 + 0.14 * sin(u.time * 0.22);
        ro = vec3f(1.62 * sin(a), 1.34, 1.62 * cos(a));
        ta = vec3f(0.14, 0.90, 0.02);
        focal = 2.35;
    } else {
        let a = 0.42 + orbit;
        ro = vec3f(3.65 * sin(a), 1.72, 3.65 * cos(a));
        ta = vec3f(0.05, 0.54, 0.0);
        focal = 1.95;
    }

    let ww = safeNorm(ta - ro);
    let uu = safeNorm(cross(ww, vec3f(0.0, 1.0, 0.0)));
    let vv = cross(uu, ww);
    let rd = safeNorm(uv.x * uu + uv.y * vv + focal * ww);

    var col = studioEnv(rd, u.light_mode);

    let t = raymarch(ro, rd, 22.0);
    if (t > 0.0) {
        let p = ro + rd * t;
        let N = calcNormal(p);
        let matId = mapMat(p);
        col = shade(p, N, -rd, matId);
    }

    let vig = 1.0 - 0.14 * dot(uv, uv);
    col *= clamp(vig, 0.76, 1.0);

    let exposure = select(0.80, 0.84, u.light_mode == 3);
    col *= exposure;
    col = col / (1.0 + col * 0.18);

    col = acesFilm(col);
    col = col * 0.84 + 0.0045;

    if (u.light_mode == 1) {
        let luma = dot(col, vec3f(0.2126, 0.7152, 0.0722));
        col = vec3f(luma);
    }

    col = pow(max(col, vec3f(0.0)), vec3f(1.0 / 2.2));

    return vec4f(col, 1.0);
}
