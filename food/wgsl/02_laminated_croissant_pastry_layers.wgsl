// 02_laminated_croissant_pastry_layers.wgsl
// Laminated croissant halves with laminated honeycomb cutaway. Faithful port of
// food/lib/02_laminated_croissant_pastry_layers.glsl.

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

struct CroissantPose {
    posA: vec3f,
    angA: f32,
    posB: vec3f,
    angB: f32,
    openAmt: f32,
};
struct StudioLights {
    keyDir: vec3f,
    keyCol: vec3f,
    fillDir: vec3f,
    fillCol: vec3f,
    rimDir: vec3f,
    rimCol: vec3f,
};
struct SurfaceMat {
    albedo: vec3f,
    rough: f32,
    f0: vec3f,
    coatWeight: f32,
    coatRough: f32,
    sssWeight: f32,
    sssCol: vec3f,
    bumpN: vec3f,
    cavityAO: f32,
};
struct Camera {
    ro: vec3f,
    ta: vec3f,
    fov: f32,
};

fn safeNormalize(v: vec3f) -> vec3f {
    let l = length(v);
    if (l > 1e-6) {
        return v / l;
    }
    return vec3f(0.0, 1.0, 0.0);
}

fn safeNormalize2(v: vec2f) -> vec2f {
    let l = length(v);
    if (l > 1e-6) {
        return v / l;
    }
    return vec2f(1.0, 0.0);
}

fn safeSqrt(x: f32) -> f32 {
    return sqrt(max(x, 0.0));
}

fn safePow(x: f32, y: f32) -> f32 {
    return pow(max(x, 0.0), y);
}

fn safeAtan(y: f32, x: f32) -> f32 {
    return atan2(y, select(x, 1e-6, abs(x) < 1e-6 && abs(y) < 1e-6));
}

fn rotXZ(v: vec2f, a: f32) -> vec2f {
    let c = cos(a);
    let s = sin(a);
    return vec2f(v.x * c - v.y * s, v.x * s + v.y * c);
}

fn rotXZ3(v: vec3f, a: f32) -> vec3f {
    let r = rotXZ(vec2f(v.x, v.z), a);
    return vec3f(r.x, v.y, r.y);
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

fn hash22(p: vec2f) -> vec2f {
    var p3 = fract(vec3f(p.x, p.y, p.x) * vec3f(0.1031, 0.1030, 0.0973));
    p3 += vec3f(dot(p3, p3.yzx + 33.33));
    return fract((p3.xx + p3.yz) * p3.zy);
}

fn hash13(p3in: vec3f) -> f32 {
    var p3 = fract(p3in * 0.1031);
    p3 += vec3f(dot(p3, p3.zyx + 31.32));
    return fract((p3.x + p3.y) * p3.z);
}

fn noise2(p: vec2f) -> f32 {
    let i = floor(p);
    let f = fract(p);
    let u = f * f * (3.0 - 2.0 * f);
    let a = hash12(i);
    let b = hash12(i + vec2f(1.0, 0.0));
    let c = hash12(i + vec2f(0.0, 1.0));
    let d = hash12(i + vec2f(1.0, 1.0));
    return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

fn noise3(p: vec3f) -> f32 {
    let i = floor(p);
    let f = fract(p);
    let u = f * f * (3.0 - 2.0 * f);
    let n000 = hash13(i + vec3f(0.0, 0.0, 0.0));
    let n100 = hash13(i + vec3f(1.0, 0.0, 0.0));
    let n010 = hash13(i + vec3f(0.0, 1.0, 0.0));
    let n110 = hash13(i + vec3f(1.0, 1.0, 0.0));
    let n001 = hash13(i + vec3f(0.0, 0.0, 1.0));
    let n101 = hash13(i + vec3f(1.0, 0.0, 1.0));
    let n011 = hash13(i + vec3f(0.0, 1.0, 1.0));
    let n111 = hash13(i + vec3f(1.0, 1.0, 1.0));
    let nx00 = mix(n000, n100, u.x);
    let nx10 = mix(n010, n110, u.x);
    let nx01 = mix(n001, n101, u.x);
    let nx11 = mix(n011, n111, u.x);
    let nxy0 = mix(nx00, nx10, u.y);
    let nxy1 = mix(nx01, nx11, u.y);
    return mix(nxy0, nxy1, u.z);
}

fn fbm2(p0: vec2f) -> f32 {
    var p = p0;
    var v = 0.0;
    var a = 0.5;
    let m = mat2x2f(0.80, -0.60, 0.60, 0.80);
    for (var i: i32 = 0; i < 4; i++) {
        v += a * noise2(p);
        p = m * p * 2.03 + vec2f(17.1, 31.7);
        a *= 0.5;
    }
    return v;
}

fn fbm3(p0: vec3f) -> f32 {
    var p = p0;
    var v = 0.0;
    var a = 0.5;
    for (var i: i32 = 0; i < 3; i++) {
        v += a * noise3(p);
        p = p * 2.04 + vec3f(13.7, 29.3, 41.1);
        a *= 0.5;
    }
    return v;
}

fn voronoiAlveoli(x: vec2f) -> vec2f {
    let n = floor(x);
    let f = fract(x);
    var md1 = 8.0;
    var md2 = 8.0;
    for (var j: i32 = -1; j <= 1; j++) {
        for (var i: i32 = -1; i <= 1; i++) {
            let g = vec2f(f32(i), f32(j));
            let o = hash22(n + g);
            let r = g + (0.14 + 0.72 * o) - f;
            let d = dot(r, r);
            if (d < md1) {
                md2 = md1;
                md1 = d;
            } else if (d < md2) {
                md2 = d;
            }
        }
    }
    let d1 = safeSqrt(md1);
    let d2 = safeSqrt(md2);
    return vec2f(d1, d2 - d1);
}

fn getPose() -> CroissantPose {
    let op = clamp(u.open, 0.0, 1.0);
    return CroissantPose(
        vec3f(-0.24 - 0.14 * op, 0.0, 0.06 - 0.02 * op),
        0.62 + 0.12 * op,
        vec3f(0.24 + 0.15 * op, 0.0, 0.14 + 0.04 * op),
        -0.88 - 0.12 * op,
        op
    );
}

fn toLocalHalf(p: vec3f, pos: vec3f, ang: f32) -> vec3f {
    var q = p - pos;
    q = rotXZ3(q, -ang);
    return q;
}

fn evalCrossSectionField(uv: vec2f, openAmt: f32, halfSign: f32) -> vec4f {
    let core = vec2f(0.02 * halfSign, -0.10);
    let p2 = uv - core;

    let warp = vec2f(
        sin(p2.y * 4.8 + 0.7 * halfSign) * 0.055 + (noise2(p2 * 3.4 + vec2f(2.1)) - 0.5) * 0.09,
        cos(p2.x * 4.4 - 0.5 * halfSign) * 0.055 + (noise2(p2 * 3.4 + vec2f(9.3)) - 0.5) * 0.09
    );
    let pw = p2 + warp;

    let r = length(pw);
    let ang = safeAtan(pw.y, pw.x);
    let rCrust = length(uv);

    let spiralPhase = r * 11.2 + (ang / TAU) * 1.0 * halfSign;
    let spiralWave = abs(sin(spiralPhase * PI));
    let sheetWall = 1.0 - smoothstep(0.05, 0.24, spiralWave);
    let sheetOpen = smoothstep(0.10, 0.36, spiralWave);

    let fineWave = abs(sin((r * 26.0 + (ang / TAU) * 2.0 * halfSign + 0.35 * noise2(pw * 6.0)) * PI));
    let fineSheet = 1.0 - smoothstep(0.04, 0.22, fineWave);

    let v1 = voronoiAlveoli(pw * vec2f(6.4, 7.6) + vec2f(3.1 * halfSign, 1.7));
    let v2 = voronoiAlveoli(pw * vec2f(13.2, 14.8) + vec2f(7.3, -2.4 * halfSign));

    let cellOpen1 = smoothstep(0.07, 0.26, v1.y);
    let cellOpen2 = smoothstep(0.06, 0.24, v2.y);

    let crumbZone = smoothstep(0.93, 0.72, rCrust);
    let airiness = mix(0.65, 1.0, smoothstep(0.75, 0.15, r));

    let macroAlv = sheetOpen * cellOpen1 * crumbZone * airiness;
    let microAlv = (1.0 - fineSheet * 0.7) * cellOpen2 * crumbZone * 0.65;
    let alv = clamp(macroAlv * 0.88 + microAlv * 0.42, 0.0, 1.0);

    let crustRing = smoothstep(0.76, 0.96, rCrust);

    var depth = (macroAlv * (0.046 + 0.026 * openAmt) + microAlv * (0.016 + 0.008 * openAmt));
    let crustGroove = (1.0 - smoothstep(0.05, 0.20, fineWave)) * crustRing * (0.009 + 0.007 * openAmt);
    depth += crustGroove;

    return vec4f(depth, clamp(sheetWall + fineSheet * 0.45, 0.0, 1.0), alv, crustRing);
}

fn sdCroissantHalf(q: vec3f, halfSign: f32, openAmt: f32) -> f32 {
    let bCenter = vec3f(0.48 * halfSign, 0.30, 0.04);
    let dBound = length(q - bCenter) - 0.88;
    if (dBound > 0.25) {
        return dBound;
    }

    let halfLen = 1.08;
    let s = q.x / halfLen;
    let sClamped = clamp(s, -0.97, 0.97);
    let dxEnd = (s - sClamped) * halfLen;

    let zSpine = 0.25 * q.x * q.x - 0.08;
    let slope = 0.50 * q.x;
    let invSlope = 1.0 / safeSqrt(1.0 + slope * slope);
    let uu = (q.z - zSpine) * invSlope;

    let t = clamp(abs(sClamped), 0.0, 1.0);
    let taper = safePow(max(1.0 - t * t, 0.0), 0.58);
    let rx = 0.38 * taper + 0.035;
    let ry = 0.34 * taper + 0.032;
    let yCenter = 0.285 * taper + 0.040;
    let v = q.y - yCenter;

    let uv = vec2f(uu / max(rx, 0.01), v / max(ry, 0.01));

    let k0 = length(vec3f(dxEnd / max(rx, 0.04), uv.x, uv.y));
    var dBody = (k0 - 1.0) * min(rx, ry) * 0.92;

    let wrapCoord = abs(s) * 4.4 - 0.14 * clamp(uv.x, -1.0, 1.0) + 0.06 * sin(q.z * 5.0);
    let bandF = fract(wrapCoord);
    let lip = smoothstep(0.0, 0.16, bandF) * (1.0 - 0.35 * smoothstep(0.16, 0.88, bandF));
    let curlLip = exp(-safePow((bandF - 0.88) * 7.5, 2.0)) * (0.014 + 0.010 * openAmt);
    let wrapDisp = (lip - 0.52) * 0.034 * taper + curlLip * taper;

    let crown = exp(-s * s * 14.0) * smoothstep(0.15, 0.85, uv.y) * 0.022;

    let edgeMask = smoothstep(0.72, 0.94, bandF) + smoothstep(0.14, 0.0, bandF);
    let flakeNoise = noise3(q * vec3f(14.0, 22.0, 14.0) + vec3f(0.0, halfSign * 3.1, 0.0));
    let flakeLift = smoothstep(0.58, 0.92, flakeNoise) * edgeMask * (0.012 + 0.014 * openAmt) * taper;

    let blister = (noise3(q * 9.5) - 0.5) * 0.011 * taper;

    let topMask = smoothstep(0.02, 0.14, q.y);
    dBody -= (wrapDisp + crown + flakeLift + blister) * topMask;

    dBody = smax(dBody, -q.y, 0.042);

    var dPlane = -q.x * halfSign;
    if (abs(dPlane) < 0.14 && k0 < 1.25) {
        let cs = evalCrossSectionField(uv, openAmt, halfSign);
        let cutDepth = cs.x;
        let rimCollar = cs.w * (0.008 + 0.006 * openAmt) * topMask;
        dPlane += (cutDepth - rimCollar) * 0.72;
    }

    let dHalf = smax(dBody, dPlane, 0.008);
    return dHalf * 0.72;
}

fn sdCrumbs(p: vec3f, openAmt: f32) -> f32 {
    if (p.y > 0.09) {
        return p.y - 0.05;
    }

    var d = 1e5;
    let c0 = vec3f(0.01, 0.009, 0.36 + 0.04 * openAmt);
    let c1 = vec3f(-0.12 - 0.04 * openAmt, 0.007, 0.44);
    let c2 = vec3f(0.16 + 0.04 * openAmt, 0.008, 0.47);
    let c3 = vec3f(0.04, 0.006, 0.56);
    let c4 = vec3f(-0.28, 0.007, 0.34);
    let c5 = vec3f(0.32 + 0.05 * openAmt, 0.006, 0.38);

    var q = rotXZ3(p - c0, 0.5);
    d = min(d, length(q / vec3f(0.032, 0.008, 0.020)) * 0.008 - 0.008);

    q = rotXZ3(p - c1, -0.8);
    d = min(d, length(q / vec3f(0.024, 0.006, 0.015)) * 0.006 - 0.006);

    q = rotXZ3(p - c2, 1.1);
    d = min(d, length(q / vec3f(0.028, 0.007, 0.017)) * 0.007 - 0.007);

    q = rotXZ3(p - c3, 0.2);
    d = min(d, length(q / vec3f(0.018, 0.005, 0.012)) * 0.005 - 0.005);

    q = rotXZ3(p - c4, -0.4);
    d = min(d, length(q / vec3f(0.022, 0.006, 0.013)) * 0.006 - 0.006);

    q = rotXZ3(p - c5, 0.9);
    d = min(d, length(q / vec3f(0.020, 0.005, 0.014)) * 0.005 - 0.005);

    return max(d, -p.y);
}

fn mapHero(p: vec3f) -> f32 {
    let cp = getPose();
    let qA = toLocalHalf(p, cp.posA, cp.angA);
    let qB = toLocalHalf(p, cp.posB, cp.angB);
    let dA = sdCroissantHalf(qA, -1.0, cp.openAmt);
    let dB = sdCroissantHalf(qB, 1.0, cp.openAmt);
    let dC = sdCrumbs(p, cp.openAmt);
    return min(min(dA, dB), dC);
}

fn map(p: vec3f) -> f32 {
    return min(p.y, mapHero(p));
}

fn calcNormal(p: vec3f, eps: f32) -> vec3f {
    let k = vec2f(1.0, -1.0);
    return safeNormalize(
        vec3f(k.x, k.y, k.y) * map(p + vec3f(k.x, k.y, k.y) * eps) +
        vec3f(k.y, k.y, k.x) * map(p + vec3f(k.y, k.y, k.x) * eps) +
        vec3f(k.y, k.x, k.y) * map(p + vec3f(k.y, k.x, k.y) * eps) +
        vec3f(k.x, k.x, k.x) * map(p + vec3f(k.x, k.x, k.x) * eps)
    );
}

fn calcSoftShadow(ro: vec3f, rd: vec3f, tMin: f32, tMax: f32, k: f32) -> f32 {
    var res = 1.0;
    var t = tMin;
    var ph = 1e10;
    for (var i: i32 = 0; i < 42; i++) {
        let h = mapHero(ro + rd * t);
        if (h < 0.0005) {
            return 0.0;
        }
        let y = h * h / max(2.0 * ph, 1e-6);
        let d = safeSqrt(h * h - y * y);
        res = min(res, k * d / max(t - y, 1e-4));
        ph = h;
        t += clamp(h, 0.012, 0.16);
        if (t > tMax || res < 0.002) {
            break;
        }
    }
    res = clamp(res, 0.0, 1.0);
    return res * res * (3.0 - 2.0 * res);
}

fn calcAO(p: vec3f, n: vec3f) -> f32 {
    var occ = 0.0;
    var sca = 1.0;
    for (var i: i32 = 0; i < 5; i++) {
        let h = 0.014 + 0.042 * f32(i) * f32(i);
        let d = map(p + n * h);
        occ += max(h - d, 0.0) * sca;
        sca *= 0.68;
    }
    return clamp(1.0 - 2.1 * occ, 0.12, 1.0);
}

fn calcBenchContactAO(p: vec3f) -> f32 {
    let d1 = mapHero(p + vec3f(0.0, 0.035, 0.0));
    let d2 = mapHero(p + vec3f(0.0, 0.12, 0.0));
    let d3 = mapHero(p + vec3f(0.0, 0.28, 0.0));
    let ao = smoothstep(0.0, 0.18, d1) * 0.45
        + smoothstep(0.0, 0.34, d2) * 0.35
        + smoothstep(0.0, 0.58, d3) * 0.20;
    return clamp(0.18 + 0.82 * ao, 0.18, 1.0);
}

fn sampleStudioEnv(rd0: vec3f, lightMode: i32) -> vec3f {
    let dir = safeNormalize(rd0);
    let y = dir.y;

    var skyLow = vec3f(0.11, 0.106, 0.102);
    var skyHigh = vec3f(0.23, 0.225, 0.220);
    if (lightMode == 1) {
        skyLow = vec3f(0.13, 0.13, 0.13);
        skyHigh = vec3f(0.25, 0.25, 0.25);
    } else if (lightMode == 2) {
        skyLow = vec3f(0.065, 0.062, 0.058);
        skyHigh = vec3f(0.14, 0.14, 0.145);
    } else if (lightMode == 3) {
        skyLow = vec3f(0.05, 0.052, 0.058);
        skyHigh = vec3f(0.11, 0.115, 0.13);
    }
    var col = mix(skyLow, skyHigh, smoothstep(-0.35, 0.78, y));

    var keyDir = safeNormalize(vec3f(-0.62, 0.68, 0.40));
    var fillDir = safeNormalize(vec3f(0.78, 0.46, 0.44));
    var rimDir = safeNormalize(vec3f(0.28, 0.66, -0.70));
    let topDir = safeNormalize(vec3f(-0.05, 0.96, 0.25));

    var keyCol = vec3f(1.18, 1.07, 0.94);
    var fillCol = vec3f(0.42, 0.47, 0.54);
    var rimCol = vec3f(1.05, 0.95, 0.82);

    if (lightMode == 1) {
        keyCol = vec3f(1.05);
        fillCol = vec3f(0.50);
        rimCol = vec3f(0.85);
    } else if (lightMode == 2) {
        keyDir = safeNormalize(vec3f(-0.92, 0.24, 0.30));
        fillDir = safeNormalize(vec3f(0.85, 0.28, 0.44));
        rimDir = safeNormalize(vec3f(0.52, 0.36, -0.78));
        keyCol = vec3f(1.38, 1.18, 0.96);
        fillCol = vec3f(0.22, 0.25, 0.30);
        rimCol = vec3f(0.88, 0.82, 0.74);
    } else if (lightMode == 3) {
        keyDir = safeNormalize(vec3f(-0.45, 0.45, 0.77));
        fillDir = safeNormalize(vec3f(0.60, 0.35, 0.72));
        rimDir = safeNormalize(vec3f(0.08, 0.42, -0.90));
        keyCol = vec3f(0.40, 0.42, 0.46);
        fillCol = vec3f(0.26, 0.29, 0.34);
        rimCol = vec3f(1.75, 1.50, 1.18);
    }

    let sKey = smoothstep(0.76, 0.96, dot(dir, keyDir));
    let sFill = smoothstep(0.68, 0.94, dot(dir, fillDir));
    let sRim = smoothstep(0.72, 0.95, dot(dir, rimDir));
    let sTop = smoothstep(0.78, 0.97, dot(dir, topDir));

    col += keyCol * sKey * 1.65;
    col += fillCol * sFill * 0.95;
    col += rimCol * sRim * 1.45;
    col += vec3f(0.55, 0.54, 0.52) * sTop * select(0.75, 0.35, lightMode == 3);

    let negFlagL = smoothstep(0.70, 0.94, dot(dir, safeNormalize(vec3f(-0.92, 0.08, -0.35))));
    let negFlagR = smoothstep(0.72, 0.95, dot(dir, safeNormalize(vec3f(0.94, 0.06, -0.25))));
    col *= (1.0 - 0.52 * negFlagL) * (1.0 - 0.46 * negFlagR);

    return max(col, vec3f(0.02));
}

fn getLights(mode: i32) -> StudioLights {
    var L: StudioLights;
    if (mode == 1) {
        L.keyDir = safeNormalize(vec3f(-0.60, 0.70, 0.39));
        L.keyCol = vec3f(2.15);
        L.fillDir = safeNormalize(vec3f(0.76, 0.44, 0.48));
        L.fillCol = vec3f(0.72);
        L.rimDir = safeNormalize(vec3f(0.26, 0.55, -0.79));
        L.rimCol = vec3f(1.15);
    } else if (mode == 2) {
        L.keyDir = safeNormalize(vec3f(-0.92, 0.25, 0.30));
        L.keyCol = vec3f(2.85, 2.42, 1.96);
        L.fillDir = safeNormalize(vec3f(0.80, 0.36, 0.48));
        L.fillCol = vec3f(0.36, 0.40, 0.46);
        L.rimDir = safeNormalize(vec3f(0.48, 0.34, -0.81));
        L.rimCol = vec3f(1.25, 1.12, 0.96);
    } else if (mode == 3) {
        L.keyDir = safeNormalize(vec3f(-0.48, 0.48, 0.74));
        L.keyCol = vec3f(0.78, 0.80, 0.84);
        L.fillDir = safeNormalize(vec3f(0.64, 0.36, 0.68));
        L.fillCol = vec3f(0.42, 0.46, 0.52);
        L.rimDir = safeNormalize(vec3f(0.06, 0.40, -0.91));
        L.rimCol = vec3f(3.40, 2.82, 2.12);
    } else {
        L.keyDir = safeNormalize(vec3f(-0.58, 0.70, 0.42));
        L.keyCol = vec3f(2.38, 2.14, 1.86);
        L.fillDir = safeNormalize(vec3f(0.78, 0.44, 0.45));
        L.fillCol = vec3f(0.62, 0.70, 0.80);
        L.rimDir = safeNormalize(vec3f(0.26, 0.56, -0.79));
        L.rimCol = vec3f(1.65, 1.46, 1.20);
    }
    return L;
}

fn D_GGX(NoH: f32, rough: f32) -> f32 {
    let a = rough * rough;
    let a2 = a * a;
    let d = NoH * NoH * (a2 - 1.0) + 1.0;
    return a2 / max(PI * d * d, 1e-5);
}

fn G_Smith(NoV: f32, NoL: f32, rough: f32) -> f32 {
    let r = rough + 1.0;
    let k = (r * r) * 0.125;
    let gv = NoV / max(NoV * (1.0 - k) + k, 1e-5);
    let gl = NoL / max(NoL * (1.0 - k) + k, 1e-5);
    return gv * gl;
}

fn F_Schlick(VoH: f32, f0: vec3f) -> vec3f {
    return f0 + (vec3f(1.0) - f0) * safePow(1.0 - clamp(VoH, 0.0, 1.0), 5.0);
}

fn evalDirectBRDF(
    N: vec3f, V: vec3f, L: vec3f, lightCol: vec3f,
    albedo: vec3f, rough: f32, f0: vec3f,
    coatWeight: f32, coatRough: f32,
    sssWeight: f32, sssCol: vec3f
) -> vec3f {
    let H = safeNormalize(V + L);
    let NoL = max(dot(N, L), 0.0);
    let NoV = max(dot(N, V), 0.001);
    let NoH = max(dot(N, H), 0.0);
    let VoH = max(dot(V, H), 0.0);

    let D = D_GGX(NoH, rough);
    let G = G_Smith(NoV, NoL, rough);
    let F = F_Schlick(VoH, f0);
    let spec = (D * G * F) / max(4.0 * NoV * NoL, 1e-4);
    let diff = (vec3f(1.0) - F) * albedo / PI;

    var coat = vec3f(0.0);
    if (coatWeight > 0.001) {
        let Dc = D_GGX(NoH, coatRough);
        let Gc = G_Smith(NoV, NoL, coatRough);
        let Fc = F_Schlick(VoH, vec3f(0.045));
        coat = coatWeight * (Dc * Gc * Fc) / max(4.0 * NoV * NoL, 1e-4);
    }

    let wrap = max((dot(N, L) + 0.45) / 1.45, 0.0);
    let backLit = safePow(max(dot(V, -L + N * 0.35), 0.0), 2.5);
    let sss = sssWeight * sssCol * (wrap * 0.28 + backLit * 0.55) / PI;

    return ((diff + spec + coat) * NoL + sss) * lightCol;
}

fn evalCroissantMaterial(p: vec3f, N: vec3f, q: vec3f, halfSign: f32, openAmt: f32, isCrumb: bool) -> SurfaceMat {
    var m: SurfaceMat;
    m.f0 = vec3f(0.04);
    m.coatWeight = 0.0;
    m.coatRough = 0.24;
    m.sssWeight = 0.0;
    m.sssCol = vec3f(0.95, 0.62, 0.22);
    m.bumpN = N;
    m.cavityAO = 1.0;

    if (isCrumb) {
        let g = fbm3(p * 38.0);
        m.albedo = mix(vec3f(0.58, 0.32, 0.11), vec3f(0.84, 0.58, 0.26), g);
        m.rough = mix(0.42, 0.68, g);
        m.coatWeight = 0.25;
        m.coatRough = 0.30;
        m.sssWeight = 0.25;
        return m;
    }

    let halfLen = 1.08;
    let s = q.x / halfLen;
    let sClamped = clamp(s, -0.97, 0.97);
    let zSpine = 0.25 * q.x * q.x - 0.08;
    let slope = 0.50 * q.x;
    let invSlope = 1.0 / safeSqrt(1.0 + slope * slope);
    let uu = (q.z - zSpine) * invSlope;
    let t = clamp(abs(sClamped), 0.0, 1.0);
    let taper = safePow(max(1.0 - t * t, 0.0), 0.58);
    let rx = 0.38 * taper + 0.035;
    let ry = 0.34 * taper + 0.032;
    let yCenter = 0.285 * taper + 0.040;
    let v = q.y - yCenter;
    let uv = vec2f(uu / max(rx, 0.01), v / max(ry, 0.01));

    let cutDist = q.x * halfSign;
    let cutMask = smoothstep(0.115, 0.025, cutDist);
    var cutNormalWorld = vec3f(-halfSign, 0.0, 0.0);
    let cp = getPose();
    let ang = select(cp.angB, cp.angA, halfSign < 0.0);
    cutNormalWorld = rotXZ3(cutNormalWorld, ang);
    cutNormalWorld = safeNormalize(cutNormalWorld);
    let cutFacing = smoothstep(0.05, 0.50, dot(N, cutNormalWorld));
    let isCut = clamp(cutMask * (0.55 + 0.45 * cutFacing), 0.0, 1.0);

    let wrapCoord = abs(s) * 4.4 - 0.14 * clamp(uv.x, -1.0, 1.0) + 0.06 * sin(q.z * 5.0);
    let bandF = fract(wrapCoord);
    let creaseMask = smoothstep(0.24, 0.0, bandF);
    let ridgeMask = smoothstep(0.55, 0.92, bandF);

    let bakeVar = fbm3(q * 7.5 + vec3f(1.2, 0.4, 2.7));
    let microBlister = noise3(q * 36.0);
    let fineFlake = noise3(q * vec3f(22.0, 48.0, 22.0));

    let heightBake = smoothstep(0.03, 0.52, q.y) * (0.65 + 0.35 * bakeVar);
    let tipBake = smoothstep(0.55, 0.98, abs(s)) * 0.28;
    let brownFactor = clamp(heightBake * 0.85 + ridgeMask * 0.25 + tipBake - creaseMask * 0.52, 0.0, 1.0);

    let colCrease = vec3f(0.84, 0.63, 0.31);
    let colGolden = vec3f(0.62, 0.33, 0.11);
    let colDark = vec3f(0.30, 0.11, 0.032);
    var extAlbedo = mix(colCrease, colGolden, smoothstep(0.05, 0.55, brownFactor));
    extAlbedo = mix(extAlbedo, colDark, smoothstep(0.52, 0.96, brownFactor));

    let shardEdge = smoothstep(0.76, 0.94, bandF) * smoothstep(0.56, 0.86, fineFlake);
    extAlbedo = mix(extAlbedo, vec3f(0.78, 0.54, 0.24), shardEdge * 0.45);
    extAlbedo *= mix(0.88, 1.08, smoothstep(0.35, 0.82, microBlister));

    var extRough = mix(0.46, 0.25, brownFactor);
    extRough = mix(extRough, 0.62, shardEdge * 0.75 + creaseMask * 0.45);
    let extCoat = clamp((0.80 - creaseMask * 0.70 - shardEdge * 0.60) * smoothstep(0.05, 0.25, q.y), 0.05, 0.80);
    let extCoatRough = mix(0.24, 0.14, brownFactor);

    let cs = evalCrossSectionField(uv, openAmt, halfSign);
    let sheetWall = cs.y;
    let alvMask = cs.z;
    let crustRing = cs.w;

    let crumbTex = fbm2(uv * 16.0 + vec2f(halfSign * 3.7, 1.4));
    let colDoughSheet = vec3f(0.94, 0.81, 0.52);
    let colButterGlow = vec3f(0.82, 0.58, 0.24);
    let colCavityDeep = vec3f(0.36, 0.19, 0.055);

    var cutAlbedo = mix(colButterGlow, colDoughSheet, clamp(sheetWall * 0.88 + 0.12 * crumbTex, 0.0, 1.0));
    cutAlbedo = mix(cutAlbedo, colCavityDeep, alvMask * 0.64);
    cutAlbedo = mix(cutAlbedo, extAlbedo * 0.95, smoothstep(0.48, 0.95, crustRing));

    var cutRough = mix(0.56, 0.34, alvMask * 0.7);
    cutRough = mix(cutRough, 0.48, crustRing);
    let cutAO = mix(1.0, 0.38, alvMask * 0.85);

    m.albedo = mix(extAlbedo, cutAlbedo, isCut);
    m.rough = mix(extRough, cutRough, isCut);
    m.coatWeight = mix(extCoat, 0.06 * (1.0 - crustRing), isCut);
    m.coatRough = mix(extCoatRough, 0.32, isCut);
    m.sssWeight = mix(0.18, 0.72 * (1.0 - crustRing * 0.65), isCut);
    m.sssCol = mix(vec3f(0.82, 0.42, 0.12), vec3f(1.0, 0.76, 0.30), isCut);
    m.cavityAO = mix(1.0 - creaseMask * 0.32, cutAO, isCut);

    let eps = 0.0025;
    if (isCut > 0.5) {
        let p2 = uv - vec2f(0.02 * halfSign, -0.10);
        let r0 = length(p2);
        let lam0 = sin(r0 * 140.0 + fbm2(uv * 18.0) * 4.0) * 0.35 + fbm2(uv * 32.0) * 0.65;
        let uvX = uv + vec2f(eps * 2.5, 0.0);
        let uvY = uv + vec2f(0.0, eps * 2.5);
        let lamX = sin(length(uvX - vec2f(0.02 * halfSign, -0.10)) * 140.0 + fbm2(uvX * 18.0) * 4.0) * 0.35 + fbm2(uvX * 32.0) * 0.65;
        let lamY = sin(length(uvY - vec2f(0.02 * halfSign, -0.10)) * 140.0 + fbm2(uvY * 18.0) * 4.0) * 0.35 + fbm2(uvY * 32.0) * 0.65;
        var localGrad = vec3f(0.0, lamY - lam0, lamX - lam0);
        localGrad = rotXZ3(localGrad, ang);
        m.bumpN = safeNormalize(N - localGrad * (0.28 + 0.14 * openAmt));
    } else {
        let b0 = noise3(q * 42.0) * 0.6 + noise3(q * vec3f(18.0, 56.0, 18.0)) * 0.4;
        let bx = noise3((q + vec3f(eps, 0.0, 0.0)) * 42.0) * 0.6 + noise3((q + vec3f(eps, 0.0, 0.0)) * vec3f(18.0, 56.0, 18.0)) * 0.4;
        let by = noise3((q + vec3f(0.0, eps, 0.0)) * 42.0) * 0.6 + noise3((q + vec3f(0.0, eps, 0.0)) * vec3f(18.0, 56.0, 18.0)) * 0.4;
        let bz = noise3((q + vec3f(0.0, 0.0, eps)) * 42.0) * 0.6 + noise3((q + vec3f(0.0, 0.0, eps)) * vec3f(18.0, 56.0, 18.0)) * 0.4;
        var gLoc = vec3f(bx - b0, by - b0, bz - b0);
        gLoc = rotXZ3(gLoc, ang);
        m.bumpN = safeNormalize(N - gLoc * 0.42);
    }

    return m;
}

fn acesFilm(x: vec3f) -> vec3f {
    let a = 2.51;
    let b = 0.03;
    let c = 2.43;
    let d = 0.59;
    let e = 0.14;
    return clamp((x * (a * x + b)) / (x * (c * x + d) + vec3f(e)), vec3f(0.0), vec3f(1.0));
}

fn getCamera() -> Camera {
    let cp = getPose();
    let sway = sin(u.time * 0.25) * 0.025;

    if (u.cam_mode == 1) {
        let localCutCenterXZ = rotXZ(vec2f(0.0, -0.08), cp.angB);
        let ta = cp.posB + vec3f(localCutCenterXZ.x, 0.31, localCutCenterXZ.y);
        let cutNormalXZ = rotXZ(vec2f(-1.0, 0.0), cp.angB);
        let viewDir = safeNormalize(vec3f(cutNormalXZ.x + sway * 0.4, 0.14, cutNormalXZ.y));
        let ro = ta + viewDir * 0.96;
        return Camera(ro, ta, 0.72);
    } else {
        let ta = vec3f(-0.04, 0.22, -0.06);
        let ro = vec3f(0.02 + sway * 1.4, 1.18, 3.05);
        return Camera(ro, ta, 0.92);
    }
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let res = max(u.res, vec2f(1.0));
    let fc = vec2f(frag_coord.x, res.y - frag_coord.y);
    let uv = (fc - 0.5 * res) / res.y;

    let cam = getCamera();
    let ro = cam.ro;
    let ta = cam.ta;
    let fov = cam.fov;

    let ww = safeNormalize(ta - ro);
    let uu = safeNormalize(cross(ww, vec3f(0.0, 1.0, 0.0)));
    let vv = cross(uu, ww);
    let rd = safeNormalize(uv.x * uu + uv.y * vv + (1.0 / max(fov, 0.1)) * ww);

    var t = 0.0;
    let tMax = 22.0;
    var hit = false;
    for (var i: i32 = 0; i < 115; i++) {
        let p = ro + rd * t;
        let d = map(p);
        if (d < 0.00055 * (1.0 + 0.35 * t)) {
            hit = true;
            break;
        }
        t += d;
        if (t > tMax) {
            break;
        }
    }

    let L = getLights(u.light_mode);
    var col = sampleStudioEnv(rd, u.light_mode);

    if (hit) {
        let p = ro + rd * t;
        let V = -rd;

        let dHero = mapHero(p);
        let isBench = (p.y <= dHero + 0.001);

        if (isBench) {
            let N = vec3f(0.0, 1.0, 0.0);
            let grain = fbm2(vec2f(p.x * 7.5, p.z * 7.5)) * 0.55 + noise2(vec2f(p.x * 28.0, p.z * 28.0)) * 0.45;
            var benchCol = mix(vec3f(0.16, 0.155, 0.148), vec3f(0.20, 0.193, 0.184), grain);
            if (u.light_mode == 1) {
                benchCol = mix(vec3f(0.18), vec3f(0.22), grain);
            } else if (u.light_mode == 3) {
                benchCol = mix(vec3f(0.10, 0.102, 0.108), vec3f(0.135, 0.138, 0.145), grain);
            }
            let benchRough = mix(0.58, 0.72, grain);

            let shKey = calcSoftShadow(p + N * 0.004, L.keyDir, 0.018, 3.2, 6.5);
            let shFill = calcSoftShadow(p + N * 0.004, L.fillDir, 0.022, 3.2, 4.5);
            let shRim = calcSoftShadow(p + N * 0.004, L.rimDir, 0.022, 3.2, 5.5);
            let cAO = calcBenchContactAO(p);

            var direct = vec3f(0.0);
            direct += evalDirectBRDF(N, V, L.keyDir, L.keyCol, benchCol, benchRough, vec3f(0.03), 0.0, 0.4, 0.0, vec3f(0.0)) * shKey;
            direct += evalDirectBRDF(N, V, L.fillDir, L.fillCol, benchCol, benchRough, vec3f(0.03), 0.0, 0.4, 0.0, vec3f(0.0)) * shFill;
            direct += evalDirectBRDF(N, V, L.rimDir, L.rimCol, benchCol, benchRough, vec3f(0.03), 0.0, 0.4, 0.0, vec3f(0.0)) * shRim;

            let R = reflect(-V, N);
            let envDiff = sampleStudioEnv(N, u.light_mode) * benchCol * 0.48;
            let envSpec = sampleStudioEnv(R, u.light_mode) * F_Schlick(max(dot(N, V), 0.0), vec3f(0.03)) * (1.0 - benchRough) * 0.55;

            col = (direct + envDiff + envSpec) * cAO;

            let distFade = smoothstep(2.0, 7.2, length(vec2f(p.x, p.z)));
            let horizonCol = sampleStudioEnv(rd, u.light_mode);
            col = mix(col, horizonCol, distFade);
        } else {
            let cp = getPose();
            let qA = toLocalHalf(p, cp.posA, cp.angA);
            let qB = toLocalHalf(p, cp.posB, cp.angB);
            let dA = sdCroissantHalf(qA, -1.0, cp.openAmt);
            let dB = sdCroissantHalf(qB, 1.0, cp.openAmt);
            let dC = sdCrumbs(p, cp.openAmt);

            let isCrumb = (dC < dA) && (dC < dB);
            let isHalfA = (!isCrumb) && (dA < dB);
            let q = select(qB, qA, isHalfA);
            let halfSign = select(1.0, -1.0, isHalfA);

            let nEps = select(0.0014, 0.0008, u.cam_mode == 1);
            let N = calcNormal(p, nEps);
            let mat = evalCroissantMaterial(p, N, q, halfSign, cp.openAmt, isCrumb);
            let Nb = mat.bumpN;

            let shKey = calcSoftShadow(p + N * 0.005, L.keyDir, 0.015, 2.8, 9.0);
            let shFill = calcSoftShadow(p + N * 0.005, L.fillDir, 0.020, 2.8, 6.0);
            let shRim = calcSoftShadow(p + N * 0.005, L.rimDir, 0.020, 2.8, 7.5);
            let ao = calcAO(p, N) * mat.cavityAO;

            var direct = vec3f(0.0);
            direct += evalDirectBRDF(Nb, V, L.keyDir, L.keyCol, mat.albedo, mat.rough, mat.f0, mat.coatWeight, mat.coatRough, mat.sssWeight, mat.sssCol) * mix(0.18, 1.0, shKey);
            direct += evalDirectBRDF(Nb, V, L.fillDir, L.fillCol, mat.albedo, mat.rough, mat.f0, mat.coatWeight, mat.coatRough, mat.sssWeight, mat.sssCol) * mix(0.28, 1.0, shFill);
            direct += evalDirectBRDF(Nb, V, L.rimDir, L.rimCol, mat.albedo, mat.rough, mat.f0, mat.coatWeight, mat.coatRough, mat.sssWeight, mat.sssCol) * mix(0.16, 1.0, shRim);

            let R = reflect(-V, Nb);
            let NoV = max(dot(Nb, V), 0.0);
            let envDiff = sampleStudioEnv(Nb, u.light_mode) * mat.albedo * 0.42;
            let envBaseSpec = sampleStudioEnv(R, u.light_mode) * F_Schlick(NoV, mat.f0) * (1.0 - mat.rough * 0.72) * 0.50;
            let envCoatSpec = sampleStudioEnv(R, u.light_mode) * F_Schlick(NoV, vec3f(0.045)) * mat.coatWeight * (1.0 - mat.coatRough * 0.65) * 0.70;

            let bounceMask = clamp(-Nb.y * 0.5 + 0.5, 0.0, 1.0);
            let benchBounce = mat.albedo * vec3f(0.16, 0.14, 0.12) * bounceMask * 0.55;

            col = direct * mix(0.55, 1.0, ao) + (envDiff + envBaseSpec + envCoatSpec + benchBounce) * ao;
        }
    }

    let exposure = select(0.85, 0.88, u.light_mode == 3);
    col *= exposure;
    col = acesFilm(col);

    let vig = 1.0 - 0.14 * dot(uv, uv);
    col *= clamp(vig, 0.82, 1.0);

    if (u.light_mode == 1) {
        let luma = dot(col, vec3f(0.2126, 0.7152, 0.0722));
        col = vec3f(luma);
    }

    col = pow(max(col, vec3f(0.0)), vec3f(1.0 / 2.2));
    col = clamp(col * 0.90 + 0.025, vec3f(0.025), vec3f(0.915));

    return vec4f(col, 1.0);
}
