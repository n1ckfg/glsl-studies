// 07_caramelized_creme_brulee_crack.wgsl
// Caramelized creme brulee with cracked sugar-glass crust. Faithful port of
// food/lib/07_caramelized_creme_brulee_crack.glsl.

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

const MAT_NONE: i32 = 0;
const MAT_BENCH: i32 = 1;
const MAT_PORCELAIN: i32 = 2;
const MAT_CUSTARD: i32 = 3;
const MAT_CARAMEL: i32 = 4;
const MAT_CRUMB: i32 = 5;

const IMPACT_CENTER: vec2f = vec2f(0.14, 0.08);
const RAMEKIN_H: f32 = 0.90;
const RAMEKIN_RIN: f32 = 1.13;
const CUSTARD_Y: f32 = 0.775;

const NUM_SHARDS: i32 = 9;

const SHARD_SEEDS: array<vec2f, 9> = array<vec2f, 9>(
    vec2f(0.27, 0.22),
    vec2f(-0.08, 0.23),
    vec2f(-0.04, -0.10),
    vec2f(0.34, -0.09),
    vec2f(0.72, 0.48),
    vec2f(-0.48, 0.66),
    vec2f(-0.74, -0.22),
    vec2f(-0.10, -0.74),
    vec2f(0.76, -0.44)
);

struct CaramelProps {
    amberTint: vec3f,
    charMask: f32,
    bubbleRim: f32,
    rough: f32,
};
struct LightRig {
    keyDir: vec3f,
    keyCol: vec3f,
    fillDir: vec3f,
    fillCol: vec3f,
    rimDir: vec3f,
    rimCol: vec3f,
};

fn safeSqrt(x: f32) -> f32 { return sqrt(max(x, 0.0)); }

fn safeNorm(v: vec3f) -> vec3f {
    let l = dot(v, v);
    if (l > 1e-10) {
        return v * inverseSqrt(l);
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

fn hash13(p3in: vec3f) -> f32 {
    var p3 = fract(p3in * 0.1031);
    p3 += vec3f(dot(p3, p3.zyx + 31.32));
    return fract((p3.x + p3.y) * p3.z);
}

fn vnoise2(p: vec2f) -> f32 {
    let i = floor(p);
    let f = fract(p);
    let uu = f * f * (3.0 - 2.0 * f);
    let a = hash12(i);
    let b = hash12(i + vec2f(1.0, 0.0));
    let c = hash12(i + vec2f(0.0, 1.0));
    let d = hash12(i + vec2f(1.0, 1.0));
    return mix(mix(a, b, uu.x), mix(c, d, uu.x), uu.y);
}

fn fbm2(p0: vec2f) -> f32 {
    var p = p0;
    var v = 0.0;
    var a = 0.5;
    let m = mat2x2f(0.80, -0.60, 0.60, 0.80);
    for (var i: i32 = 0; i < 4; i++) {
        v += a * vnoise2(p);
        p = m * p * 2.03 + vec2f(17.1, 31.7);
        a *= 0.5;
    }
    return v;
}

fn vnoise3(p: vec3f) -> f32 {
    let i = floor(p);
    let f = fract(p);
    let uu = f * f * (3.0 - 2.0 * f);
    let n000 = hash13(i + vec3f(0.0, 0.0, 0.0));
    let n100 = hash13(i + vec3f(1.0, 0.0, 0.0));
    let n010 = hash13(i + vec3f(0.0, 1.0, 0.0));
    let n110 = hash13(i + vec3f(1.0, 1.0, 0.0));
    let n001 = hash13(i + vec3f(0.0, 0.0, 1.0));
    let n101 = hash13(i + vec3f(1.0, 0.0, 1.0));
    let n011 = hash13(i + vec3f(0.0, 1.0, 1.0));
    let n111 = hash13(i + vec3f(1.0, 1.0, 1.0));
    let nx00 = mix(n000, n100, uu.x);
    let nx10 = mix(n010, n110, uu.x);
    let nx01 = mix(n001, n101, uu.x);
    let nx11 = mix(n011, n111, uu.x);
    return mix(mix(nx00, nx10, uu.y), mix(nx01, nx11, uu.y), uu.z);
}

fn smin(a: f32, b: f32, k: f32) -> f32 {
    let h = max(k - abs(a - b), 0.0) / max(k, 1e-5);
    return min(a, b) - h * h * k * 0.25;
}

fn smax(a: f32, b: f32, k: f32) -> f32 {
    return -smin(-a, -b, k);
}

fn crackAmount() -> f32 {
    let o = clamp(u.open, 0.0, 1.0);
    return mix(0.32, 1.0, o);
}

fn warpCrackXZ(xz: vec2f) -> vec2f {
    let n1 = vnoise2(xz * 4.5 + vec2f(3.1, 7.4)) - 0.5;
    let n2 = vnoise2(xz * 9.2 + vec2f(11.3, 2.7)) - 0.5;
    return xz + vec2f(n1 * 0.055 + n2 * 0.018, (n2 - n1) * 0.042);
}

fn caramelBlisters(xz: vec2f) -> f32 {
    let b1 = vnoise2(xz * 8.5 + vec2f(1.7, 4.3));
    let b2 = vnoise2(xz * 19.0 + vec2f(9.2, 2.1));
    let ridge = smoothstep(0.60, 0.88, b1) * 0.015 + smoothstep(0.68, 0.94, b2) * 0.007;
    let wave = (fbm2(xz * 3.0 + vec2f(0.5, 1.9)) - 0.5) * 0.014;
    return wave + ridge;
}

fn sdShard(p: vec3f, idx: i32, wp: vec2f) -> f32 {
    let seed = SHARD_SEEDS[idx];
    let open = crackAmount();

    let fromImp = seed - IMPACT_CENTER;
    let distImp = length(fromImp);
    let dirImp = select(vec2f(1.0, 0.0), fromImp / distImp, distImp > 1e-4);

    let isInner = (idx < 4);

    var dep: f32;
    if (isInner) {
        dep = mix(0.025, 0.145, open) * (1.0 - 0.35 * distImp);
    } else {
        dep = mix(0.003, 0.028, open) * smoothstep(1.1, 0.45, distImp);
    }

    var tilt: f32;
    if (isInner) {
        tilt = mix(0.11, 0.42, open) * (0.85 + 0.30 * hash12(seed * 13.7));
    } else {
        tilt = mix(0.015, 0.075, open) * (0.7 + 0.4 * hash12(seed * 21.3));
    }

    var gap: f32;
    if (isInner) {
        gap = mix(0.008, 0.030, open);
    } else {
        gap = mix(0.005, 0.014, open);
    }

    var dPoly = -1e5;
    for (var j: i32 = 0; j < NUM_SHARDS; j++) {
        if (j == idx) {
            continue;
        }
        let sj = SHARD_SEEDS[j];
        let mid = 0.5 * (seed + sj);
        let n2 = sj - seed;
        let lenN = length(n2);
        let dirN = n2 / max(lenN, 1e-5);
        let dPlane = dot(wp - mid, dirN) + gap;
        dPoly = max(dPoly, dPlane);
    }

    let dRim = length(vec2f(p.x, p.z)) - (RAMEKIN_RIN + 0.012);
    dPoly = max(dPoly, dRim);

    if (isInner) {
        let holeR = mix(0.035, 0.155, open);
        let dHole = holeR - length(wp - IMPACT_CENTER);
        dPoly = max(dPoly, dHole);
    }

    let pivot = seed + dirImp * select(0.24, 0.16, isInner);
    let proj = dot(vec2f(p.x, p.z) - pivot, -dirImp);

    let baseY = CUSTARD_Y + 0.024 - dep;
    let tiltY = baseY - proj * tan(tilt);

    let relief = caramelBlisters(vec2f(p.x, p.z));
    let halfThick = 0.019;

    var dy = abs(p.y - (tiltY + relief * 0.5)) - (halfThick + relief * 0.5);
    dy *= cos(tilt);

    let q = vec2f(dPoly, dy);
    let bevel = 0.0045;
    let d = length(max(q, vec2f(0.0))) + min(max(q.x, q.y), 0.0) - bevel;
    return d;
}

fn sdRamekin(p: vec3f) -> f32 {
    let r = length(vec2f(p.x, p.z));
    if (r > 1.55 || p.y < -0.20 || p.y > 1.15) {
        return length(vec2f(max(r - 1.38, 0.0), max(abs(p.y - 0.46) - 0.52, 0.0))) + 0.05;
    }

    let t = clamp(p.y / RAMEKIN_H, 0.0, 1.0);
    var rOuter = mix(1.12, 1.26, smoothstep(0.0, 1.0, t));

    let footInset = 0.055 * (1.0 - smoothstep(0.035, 0.085, p.y));
    rOuter -= footInset;

    let ang = atan2(p.z, p.x + 1e-7);
    let fluteMask = smoothstep(0.10, 0.19, p.y) * (1.0 - smoothstep(0.73, 0.84, p.y));
    let fluteWave = 0.5 + 0.5 * cos(ang * 32.0);
    let fluteDepth = 0.034 * fluteMask * (fluteWave * (0.65 + 0.35 * fluteWave));
    rOuter += fluteDepth;

    let ly = (p.y - 0.875) / 0.055;
    let lipBulge = 0.020 * exp(-(ly * ly));
    rOuter += lipBulge;

    let dOuterWall = r - rOuter;
    let dBottom = -p.y;
    let dTop = p.y - RAMEKIN_H;

    var dBody = smax(dOuterWall, dBottom, 0.020);
    dBody = smax(dBody, dTop, 0.034);

    let rInner = mix(1.01, RAMEKIN_RIN, smoothstep(0.10, 0.90, t));
    let dCavWall = r - rInner;
    let dCavFloor = 0.11 - p.y;
    let dCavity = smax(dCavWall, dCavFloor, 0.06);

    let dRamekin = smax(dBody, -dCavity, 0.022);

    return dRamekin * 0.58;
}

fn sdCustard(p: vec3f) -> f32 {
    let r = length(vec2f(p.x, p.z));
    if (r > 1.25 || p.y < 0.35 || p.y > 0.95) {
        return length(vec2f(max(r - 1.14, 0.0), max(abs(p.y - 0.65) - 0.20, 0.0))) + 0.05;
    }

    let open = crackAmount();
    let dImp = length(vec2f(p.x, p.z) - IMPACT_CENTER);
    let crater = mix(0.035, 0.145, open) * exp(-dImp * dImp * 5.2);
    let rp = (dImp - 0.36) / 0.14;
    let rimPush = mix(0.004, 0.016, open) * exp(-(rp * rp));
    let meniscus = 0.014 * smoothstep(0.92, RAMEKIN_RIN, r);
    let ripple = (vnoise2(vec2f(p.x, p.z) * 7.5 + vec2f(4.2, 1.8)) - 0.5) * 0.0045;

    let surfY = CUSTARD_Y - crater + rimPush + meniscus + ripple;
    let dTop = p.y - surfY;
    let dWall = r - (RAMEKIN_RIN - 0.004);
    let dBot = 0.45 - p.y;

    return max(max(dTop, dWall), dBot);
}

fn sdCaramelCrust(p: vec3f) -> f32 {
    let r = length(vec2f(p.x, p.z));
    if (r > 1.26 || p.y < 0.48 || p.y > 0.98) {
        return length(vec2f(max(r - 1.15, 0.0), max(abs(p.y - 0.77) - 0.14, 0.0))) + 0.04;
    }

    let wp = warpCrackXZ(vec2f(p.x, p.z));

    var id0 = 0;
    var id1 = 1;
    var id2 = 2;
    var d0 = 1e9;
    var d1 = 1e9;
    var d2 = 1e9;
    for (var i: i32 = 0; i < NUM_SHARDS; i++) {
        let diff = wp - SHARD_SEEDS[i];
        let d = dot(diff, diff);
        if (d < d0) {
            d2 = d1;
            id2 = id1;
            d1 = d0;
            id1 = id0;
            d0 = d;
            id0 = i;
        } else if (d < d1) {
            d2 = d1;
            id2 = id1;
            d1 = d;
            id1 = i;
        } else if (d < d2) {
            d2 = d;
            id2 = i;
        }
    }

    let s0 = sdShard(p, id0, wp);
    let s1 = sdShard(p, id1, wp);
    let s2 = sdShard(p, id2, wp);
    var dCrust = min(s0, min(s1, s2));

    let dMen = length(vec2f(r - (RAMEKIN_RIN - 0.010), p.y - (CUSTARD_Y + 0.025))) - 0.017;
    dCrust = smin(dCrust, dMen, 0.012);

    return dCrust * 0.72;
}

fn sdSugarCrumbs(p: vec3f) -> f32 {
    let open = crackAmount();
    var d = 1e5;

    let c0 = vec3f(0.06, CUSTARD_Y + 0.024 - 0.05 * open, 0.36);
    let c1 = vec3f(0.42, CUSTARD_Y + 0.028 - 0.02 * open, 0.16);
    let c2 = vec3f(-0.18, CUSTARD_Y + 0.022 - 0.03 * open, 0.02);
    let c3 = vec3f(0.22, CUSTARD_Y + 0.015 - 0.06 * open, -0.22);

    let q0 = abs(p - c0) - vec3f(0.032, 0.010, 0.022);
    d = min(d, length(max(q0, vec3f(0.0))) + min(max(q0.x, max(q0.y, q0.z)), 0.0) - 0.004);

    let q1 = abs(p - c1) - vec3f(0.024, 0.009, 0.028);
    d = min(d, length(max(q1, vec3f(0.0))) + min(max(q1.x, max(q1.y, q1.z)), 0.0) - 0.003);

    let q2 = abs(p - c2) - vec3f(0.020, 0.008, 0.016);
    d = min(d, length(max(q2, vec3f(0.0))) + min(max(q2.x, max(q2.y, q2.z)), 0.0) - 0.003);

    let q3 = abs(p - c3) - vec3f(0.026, 0.009, 0.018);
    d = min(d, length(max(q3, vec3f(0.0))) + min(max(q3.x, max(q3.y, q3.z)), 0.0) - 0.003);

    return d;
}

fn map(p: vec3f) -> f32 {
    var d = p.y;
    d = min(d, sdRamekin(p));
    d = min(d, sdCustard(p));
    d = min(d, sdCaramelCrust(p));
    d = min(d, sdSugarCrumbs(p));
    return d;
}

fn identifyMaterial(p: vec3f) -> i32 {
    let dBench = p.y;
    let dRam = sdRamekin(p);
    let dCust = sdCustard(p);
    let dCar = sdCaramelCrust(p);
    let dCrumb = sdSugarCrumbs(p);

    var dMin = dBench;
    var mat = MAT_BENCH;

    if (dRam < dMin) {
        dMin = dRam;
        mat = MAT_PORCELAIN;
    }
    if (dCust < dMin) {
        dMin = dCust;
        mat = MAT_CUSTARD;
    }
    if (dCar < dMin) {
        dMin = dCar;
        mat = MAT_CARAMEL;
    }
    if (dCrumb < dMin) {
        dMin = dCrumb;
        mat = MAT_CRUMB;
    }

    return mat;
}

fn calcNormal(p: vec3f) -> vec3f {
    let k = vec2f(1.0, -1.0);
    let e = 0.00055;
    return safeNorm(
        vec3f(k.x, k.y, k.y) * map(p + vec3f(k.x, k.y, k.y) * e) +
        vec3f(k.y, k.y, k.x) * map(p + vec3f(k.y, k.y, k.x) * e) +
        vec3f(k.y, k.x, k.y) * map(p + vec3f(k.y, k.x, k.y) * e) +
        vec3f(k.x, k.x, k.x) * map(p + vec3f(k.x, k.x, k.x) * e)
    );
}

fn raymarch(ro: vec3f, rd: vec3f, tMax: f32) -> f32 {
    var t = 0.01;
    for (var i: i32 = 0; i < 144; i++) {
        let p = ro + rd * t;
        let d = map(p);
        if (d < 0.0004 * max(1.0, t * 0.42)) {
            return t;
        }
        t += d;
        if (t > tMax) {
            break;
        }
    }
    return -1.0;
}

fn mapShadow(p: vec3f) -> f32 {
    var d = sdRamekin(p);
    d = min(d, sdCustard(p));
    d = min(d, sdCaramelCrust(p));
    d = min(d, sdSugarCrumbs(p));
    return d;
}

fn calcSoftShadow(ro: vec3f, rd: vec3f, tMin: f32, tMax: f32, k: f32) -> f32 {
    var res = 1.0;
    var t = tMin;
    for (var i: i32 = 0; i < 48; i++) {
        let h = mapShadow(ro + rd * t);
        if (h < 0.0004) {
            return 0.0;
        }
        res = min(res, k * h / t);
        t += clamp(h, 0.015, 0.16);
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
        let h = 0.018 + 0.055 * f32(i) * f32(i) * 0.4;
        let d = map(pos + nor * h);
        occ += (h - d) * sca;
        sca *= 0.72;
    }
    return clamp(1.0 - 2.4 * occ, 0.0, 1.0);
}

fn sampleStudioEnv(dir0: vec3f, lightMode: i32) -> vec3f {
    let d = safeNorm(dir0);
    let up = clamp(d.y, -1.0, 1.0);

    var skyBot = vec3f(0.055, 0.052, 0.050);
    var skyMid = vec3f(0.14, 0.135, 0.132);
    var skyTop = vec3f(0.24, 0.235, 0.230);

    if (lightMode == 1) {
        skyBot = vec3f(0.08);
        skyMid = vec3f(0.17);
        skyTop = vec3f(0.26);
    } else if (lightMode == 2) {
        skyBot = vec3f(0.035, 0.034, 0.034);
        skyMid = vec3f(0.085, 0.082, 0.080);
        skyTop = vec3f(0.14, 0.14, 0.15);
    } else if (lightMode == 3) {
        skyBot = vec3f(0.030, 0.028, 0.026);
        skyMid = vec3f(0.075, 0.068, 0.062);
        skyTop = vec3f(0.13, 0.125, 0.12);
    }

    var col = mix(skyBot, skyMid, smoothstep(-0.15, 0.25, up));
    col = mix(col, skyTop, smoothstep(0.25, 0.85, up));

    let sbPos = d / max(d.y, 0.05);
    let sbMain = smoothstep(0.0, 0.12, d.y)
        * (1.0 - smoothstep(0.55, 0.95, abs(sbPos.x + 0.35)))
        * (1.0 - smoothstep(0.45, 0.85, abs(sbPos.z - 0.15)));

    var keyDir = safeNorm(vec3f(-0.68, 0.58, 0.45));
    if (lightMode == 2) {
        keyDir = safeNorm(vec3f(-0.92, 0.24, 0.30));
    }
    if (lightMode == 3) {
        keyDir = safeNorm(vec3f(0.22, 0.36, -0.90));
    }

    let keyBox = smoothstep(0.76, 0.94, dot(d, keyDir));

    var rimDir = safeNorm(vec3f(0.62, 0.44, -0.65));
    if (lightMode == 3) {
        rimDir = safeNorm(vec3f(-0.35, 0.30, -0.88));
    }
    let rimBox = smoothstep(0.82, 0.96, dot(d, rimDir));

    let negFlagL = smoothstep(0.55, 0.82, dot(d, safeNorm(vec3f(0.88, 0.18, 0.44))));
    let negFlagR = smoothstep(0.62, 0.86, dot(d, safeNorm(vec3f(-0.75, 0.15, -0.64))));
    col *= (1.0 - 0.65 * negFlagL) * (1.0 - 0.50 * negFlagR);

    var keyCol = vec3f(1.00, 0.95, 0.88);
    var rimCol = vec3f(0.95, 0.97, 1.00);
    var topCol = vec3f(0.98, 0.97, 0.95);

    if (lightMode == 1) {
        keyCol = vec3f(1.0);
        rimCol = vec3f(0.96);
        topCol = vec3f(0.98);
    } else if (lightMode == 2) {
        keyCol = vec3f(1.05, 0.90, 0.72);
        rimCol = vec3f(0.75, 0.84, 0.96);
    } else if (lightMode == 3) {
        keyCol = vec3f(1.15, 0.86, 0.56);
        rimCol = vec3f(1.10, 0.88, 0.64);
        topCol = vec3f(0.75, 0.78, 0.85);
    }

    let sbGain = select(select(1.05, 0.45, lightMode == 3), 0.55, lightMode == 2);
    let keyGain = select(select(1.95, 2.80, lightMode == 3), 2.40, lightMode == 2);
    let rimGain = select(1.25, 2.30, lightMode == 3);

    col += topCol * sbMain * sbGain;
    col += keyCol * keyBox * keyGain;
    col += rimCol * rimBox * rimGain;

    return col;
}

fn D_GGX(NoH: f32, rough: f32) -> f32 {
    let a = rough * rough;
    let a2 = a * a;
    let denom = NoH * NoH * (a2 - 1.0) + 1.0;
    return a2 / max(PI * denom * denom, 1e-6);
}

fn G_SchlickGGX(NoV: f32, rough: f32) -> f32 {
    let r = rough + 1.0;
    let k = (r * r) * 0.125;
    return NoV / max(NoV * (1.0 - k) + k, 1e-5);
}

fn G_Smith(NoV: f32, NoL: f32, rough: f32) -> f32 {
    return G_SchlickGGX(NoV, rough) * G_SchlickGGX(NoL, rough);
}

fn F_Schlick(cosTheta: f32, F0: vec3f) -> vec3f {
    let f = pow(clamp(1.0 - cosTheta, 0.0, 1.0), 5.0);
    return F0 + (vec3f(1.0) - F0) * f;
}

fn evalPBRLight(N: vec3f, V: vec3f, L: vec3f, lightCol: vec3f, albedo: vec3f, rough: f32, F0: vec3f, sssAmt: f32, sssCol: vec3f) -> vec3f {
    let H = safeNorm(V + L);
    let NoV = max(dot(N, V), 1e-4);
    let NoL = max(dot(N, L), 0.0);
    let NoH = max(dot(N, H), 0.0);
    let HoV = max(dot(H, V), 0.0);

    let F = F_Schlick(HoV, F0);
    let D = D_GGX(NoH, rough);
    let G = G_Smith(NoV, NoL, rough);
    let spec = (D * G * F) / max(4.0 * NoV * NoL, 1e-4);

    let kD = (vec3f(1.0) - F);
    let diff = kD * albedo * (NoL / PI);

    var sss = vec3f(0.0);
    if (sssAmt > 0.0) {
        let wrap = clamp((dot(N, L) + 0.55) / 1.55, 0.0, 1.0);
        let back = pow(clamp(dot(V, -L + N * 0.35), 0.0, 1.0), 3.0);
        sss = sssCol * sssAmt * (wrap * 0.45 + back * 0.55) / PI;
    }

    return (diff + spec + sss) * lightCol;
}

fn vanillaSpecks(p: vec3f) -> f32 {
    let g1 = floor(p * 22.0);
    let f1 = fract(p * 22.0);
    let r1 = hash13(g1 + vec3f(1.3, 7.1, 3.7));
    var speck1 = 0.0;
    if (r1 > 0.62) {
        let c = 0.18 + 0.64 * vec3f(hash13(g1 + vec3f(11.1)), hash13(g1 + vec3f(23.7)), hash13(g1 + vec3f(41.3)));
        let d = length((f1 - c) * vec3f(1.0, 1.35, 1.0));
        speck1 = 1.0 - smoothstep(0.08, 0.21, d);
    }

    let g2 = floor(p * 44.0);
    let f2 = fract(p * 44.0);
    let r2 = hash13(g2 + vec3f(5.9, 2.3, 9.1));
    var speck2 = 0.0;
    if (r2 > 0.68) {
        let c = 0.18 + 0.64 * vec3f(hash13(g2 + vec3f(19.3)), hash13(g2 + vec3f(37.9)), hash13(g2 + vec3f(53.1)));
        let d = length(f2 - c);
        speck2 = (1.0 - smoothstep(0.08, 0.23, d)) * 0.85;
    }

    return clamp(speck1 + speck2, 0.0, 1.0);
}

fn evalCaramelProperties(p: vec3f, N: vec3f) -> CaramelProps {
    var props: CaramelProps;
    let xz = vec2f(p.x, p.z);
    let r = length(xz);

    let mottle = fbm2(xz * 2.8 + vec2f(2.3, 1.1));
    let fine = fbm2(xz * 9.5 + vec2f(7.4, 5.2));

    let blis = caramelBlisters(xz);
    let blisterPeak = smoothstep(0.007, 0.019, blis);

    let edgeTorch = smoothstep(0.80, 1.13, r) * 0.62;

    let scorch = clamp(mottle * 0.86 + fine * 0.30 + blisterPeak * 0.62 + edgeTorch - 0.08, 0.0, 1.0);

    let bubNoise = vnoise2(xz * 15.5 + vec2f(3.8, 8.9));
    let darkBubbles = smoothstep(0.70, 0.88, bubNoise) * smoothstep(0.24, 0.70, scorch);
    props.charMask = clamp(smoothstep(0.60, 0.92, scorch) * 0.72 + darkBubbles * 0.88, 0.0, 1.0);

    let honeyGold = vec3f(0.68, 0.24, 0.02);
    let deepAmber = vec3f(0.26, 0.055, 0.006);
    let burntSugar = vec3f(0.038, 0.010, 0.003);

    var amberTint = mix(honeyGold, deepAmber, smoothstep(0.14, 0.66, scorch));
    amberTint = mix(amberTint, burntSugar, props.charMask);

    let edgeFacet = 1.0 - smoothstep(0.30, 0.72, abs(N.y));
    amberTint = mix(amberTint, vec3f(0.86, 0.36, 0.04), edgeFacet * 0.68);

    props.amberTint = amberTint;
    props.bubbleRim = blisterPeak;
    var rough = mix(0.038, 0.105, props.charMask * 0.68 + fine * 0.18);
    rough = mix(rough, 0.028, edgeFacet);
    props.rough = rough;
    return props;
}

fn getLightRig(lightMode: i32) -> LightRig {
    var rig: LightRig;
    if (lightMode == 1) {
        rig.keyDir = safeNorm(vec3f(-0.62, 0.68, 0.40));
        rig.keyCol = vec3f(2.55);
        rig.fillDir = safeNorm(vec3f(0.72, 0.45, 0.52));
        rig.fillCol = vec3f(0.65);
        rig.rimDir = safeNorm(vec3f(0.55, 0.48, -0.68));
        rig.rimCol = vec3f(1.15);
    } else if (lightMode == 2) {
        rig.keyDir = safeNorm(vec3f(-0.92, 0.25, 0.30));
        rig.keyCol = vec3f(3.35, 2.85, 2.20);
        rig.fillDir = safeNorm(vec3f(0.75, 0.52, 0.40));
        rig.fillCol = vec3f(0.32, 0.36, 0.42);
        rig.rimDir = safeNorm(vec3f(0.58, 0.36, -0.73));
        rig.rimCol = vec3f(1.10, 1.22, 1.38);
    } else if (lightMode == 3) {
        rig.keyDir = safeNorm(vec3f(0.20, 0.40, -0.89));
        rig.keyCol = vec3f(3.60, 2.65, 1.65);
        rig.fillDir = safeNorm(vec3f(-0.62, 0.55, 0.56));
        rig.fillCol = vec3f(0.42, 0.40, 0.38);
        rig.rimDir = safeNorm(vec3f(-0.55, 0.42, -0.72));
        rig.rimCol = vec3f(1.95, 1.55, 1.15);
    } else {
        rig.keyDir = safeNorm(vec3f(-0.64, 0.66, 0.39));
        rig.keyCol = vec3f(2.75, 2.55, 2.28);
        rig.fillDir = safeNorm(vec3f(0.72, 0.46, 0.51));
        rig.fillCol = vec3f(0.54, 0.56, 0.62);
        rig.rimDir = safeNorm(vec3f(0.56, 0.44, -0.70));
        rig.rimCol = vec3f(1.55, 1.38, 1.15);
    }
    return rig;
}

fn shade(p: vec3f, rd: vec3f, N: vec3f, mat: i32) -> vec3f {
    let V = -rd;
    let rig = getLightRig(u.light_mode);
    let keyDir = rig.keyDir;
    let keyCol = rig.keyCol;
    let fillDir = rig.fillDir;
    let fillCol = rig.fillCol;
    let rimDir = rig.rimDir;
    let rimCol = rig.rimCol;

    let ao = calcAO(p, N);
    let shKey = calcSoftShadow(p + N * 0.014, keyDir, 0.025, 5.5, 9.0);
    let shRim = calcSoftShadow(p + N * 0.014, rimDir, 0.025, 5.0, 8.0);

    var col = vec3f(0.0);

    if (mat == MAT_BENCH) {
        let grain = fbm2(vec2f(p.x, p.z) * 2.4 + vec2f(3.1, 7.2));
        let micro = vnoise2(vec2f(p.x, p.z) * 26.0);
        var baseCol = mix(vec3f(0.088, 0.084, 0.080), vec3f(0.125, 0.118, 0.112), grain);
        baseCol *= (0.94 + 0.12 * micro);
        if (u.light_mode == 1) {
            baseCol = vec3f(dot(baseCol, vec3f(0.299, 0.587, 0.114))) * 1.15;
        }

        let r = length(vec2f(p.x, p.z));
        let benchGrad = mix(1.08, 0.52, smoothstep(1.2, 7.5, r));
        baseCol *= benchGrad;

        let contactAO = smoothstep(0.95, 1.55, r);
        let softGroundAO = mix(0.24, 1.0, contactAO) * ao;

        let nBench = safeNorm(N + vec3f((micro - 0.5) * 0.025, 0.0, (grain - 0.5) * 0.025));
        let rough = mix(0.32, 0.44, grain);
        let F0 = vec3f(0.038);

        col += evalPBRLight(nBench, V, keyDir, keyCol * shKey, baseCol, rough, F0, 0.0, vec3f(0.0));
        col += evalPBRLight(nBench, V, fillDir, fillCol * softGroundAO, baseCol, rough, F0, 0.0, vec3f(0.0));
        col += evalPBRLight(nBench, V, rimDir, rimCol * shRim, baseCol, rough, F0, 0.0, vec3f(0.0));

        let R = reflect(-V, nBench);
        let envRefl = sampleStudioEnv(R, u.light_mode);
        let envDiff = sampleStudioEnv(nBench, u.light_mode);
        let Fenv = F_Schlick(max(dot(nBench, V), 0.0), F0);

        let bounceProx = exp(-max(r - 1.15, 0.0) * 1.8) * smoothstep(0.8, 1.18, r);
        let ramBounce = vec3f(0.12, 0.115, 0.105) * bounceProx * (0.4 + 0.6 * shKey);

        col += baseCol * envDiff * 0.45 * softGroundAO;
        col += envRefl * Fenv * (1.0 - rough * 0.7) * softGroundAO * 0.65;
        col += ramBounce * baseCol * 2.2;
        return col;
    }

    if (mat == MAT_PORCELAIN) {
        let r = length(vec2f(p.x, p.z));
        let unglazed = 1.0 - smoothstep(0.045, 0.075, p.y);
        let innerRimToast = smoothstep(RAMEKIN_RIN + 0.04, RAMEKIN_RIN - 0.01, r)
            * smoothstep(0.75, 0.87, p.y)
            * smoothstep(0.92, 0.85, p.y)
            * (0.45 + 0.55 * fbm2(vec2f(p.x, p.z) * 7.0));

        let glazeCol = vec3f(0.92, 0.915, 0.90);
        let footCol = vec3f(0.78, 0.76, 0.72);
        var albedo = mix(glazeCol, footCol, unglazed);
        albedo = mix(albedo, vec3f(0.55, 0.24, 0.07), innerRimToast * 0.45);

        if (u.light_mode == 1) {
            albedo = vec3f(dot(albedo, vec3f(0.299, 0.587, 0.114)));
        }

        let rough = mix(0.085, 0.52, unglazed);
        let F0 = vec3f(0.046);
        let sssCol = select(vec3f(0.92, 0.84, 0.72), vec3f(0.78), u.light_mode == 1);

        col += evalPBRLight(N, V, keyDir, keyCol * shKey, albedo, rough, F0, 0.16, sssCol);
        col += evalPBRLight(N, V, fillDir, fillCol * ao, albedo, rough, F0, 0.10, sssCol);
        col += evalPBRLight(N, V, rimDir, rimCol * shRim, albedo, rough, F0, 0.18, sssCol);

        let R = reflect(-V, N);
        let envRefl = sampleStudioEnv(R, u.light_mode);
        let envDiff = sampleStudioEnv(N, u.light_mode);
        let Fenv = F_Schlick(max(dot(N, V), 0.0), F0);

        col += albedo * envDiff * 0.42 * ao;
        col += envRefl * Fenv * mix(0.92, 0.15, unglazed) * ao;

        if (r < RAMEKIN_RIN + 0.06 && p.y > 0.72) {
            let innerFace = smoothstep(0.72, 0.85, p.y) * max(0.0, -dot(vec2f(N.x, N.z), normalize(vec2f(p.x, p.z) + vec2f(1e-6))));
            let amberBounce = select(vec3f(0.26, 0.11, 0.02), vec3f(0.12), u.light_mode == 1);
            col += amberBounce * innerFace * (0.4 + 0.6 * shKey) * 0.55;
        }
        return col;
    }

    if (mat == MAT_CUSTARD) {
        var creamCol = vec3f(0.93, 0.835, 0.61);
        let dImp = length(vec2f(p.x, p.z) - IMPACT_CENTER);
        creamCol = mix(vec3f(0.91, 0.78, 0.52), creamCol, smoothstep(0.08, 0.45, dImp));

        let specks = vanillaSpecks(p);
        let subSpecks = vanillaSpecks(p - vec3f(0.0, 0.014, 0.0)) * 0.45;
        let beanCol = vec3f(0.035, 0.020, 0.012);

        var albedo = mix(creamCol, vec3f(0.50, 0.40, 0.26), subSpecks);
        albedo = mix(albedo, beanCol, specks * 0.96);

        if (u.light_mode == 1) {
            albedo = vec3f(dot(albedo, vec3f(0.299, 0.587, 0.114)));
        }

        let micro = vnoise2(vec2f(p.x, p.z) * 42.0) - 0.5;
        let nCust = safeNorm(N + vec3f(micro * 0.025, 0.0, (vnoise2(vec2f(p.x, p.z) * 42.0 + vec2f(9.1)) - 0.5) * 0.025));

        let rough = mix(0.23, 0.36, specks);
        let F0 = vec3f(0.036);
        let sssCol = select(vec3f(0.98, 0.76, 0.38), vec3f(0.80), u.light_mode == 1);

        var shKeyTint = mix(vec3f(0.32, 0.11, 0.02), vec3f(1.0), shKey);
        if (u.light_mode == 1) {
            shKeyTint = vec3f(mix(0.22, 1.0, shKey));
        }

        col += evalPBRLight(nCust, V, keyDir, keyCol * shKeyTint, albedo, rough, F0, 0.42, sssCol);
        col += evalPBRLight(nCust, V, fillDir, fillCol * ao, albedo, rough, F0, 0.25, sssCol);
        col += evalPBRLight(nCust, V, rimDir, rimCol * shRim, albedo, rough, F0, 0.30, sssCol);

        let R = reflect(-V, nCust);
        let envRefl = sampleStudioEnv(R, u.light_mode);
        let envDiff = sampleStudioEnv(nCust, u.light_mode);
        let Fenv = F_Schlick(max(dot(nCust, V), 0.0), F0);

        col += albedo * envDiff * 0.48 * ao;
        col += envRefl * Fenv * 0.52 * ao;
        return col;
    }

    let props = evalCaramelProperties(p, N);
    var amberTint = props.amberTint;
    let charMask = props.charMask;
    let rough = props.rough;

    let edgeFacet = 1.0 - smoothstep(0.28, 0.72, abs(N.y));
    let eps = 0.003;
    let bC = caramelBlisters(vec2f(p.x, p.z));
    let bX = caramelBlisters(vec2f(p.x, p.z) + vec2f(eps, 0.0));
    let bZ = caramelBlisters(vec2f(p.x, p.z) + vec2f(0.0, eps));
    let gradB = vec3f((bX - bC) / eps, 0.0, (bZ - bC) / eps);

    let facetN = (vnoise3(p * 38.0) - 0.5) * 0.22 * edgeFacet;
    let nGlass = safeNorm(N - gradB * 0.14 + vec3f(facetN, facetN * 0.4, -facetN));

    let F0 = vec3f(0.054);
    let NoV = max(dot(nGlass, V), 1e-4);
    let F_view = F_Schlick(NoV, F0);

    let eta = 1.0 / 1.54;
    let I = -V;
    let cosi = dot(nGlass, I);
    let kRefr = 1.0 - eta * eta * (1.0 - cosi * cosi);
    var refrDir = vec3f(0.0);
    if (kRefr >= 0.0) {
        refrDir = eta * I - (eta * cosi + sqrt(kRefr)) * nGlass;
    }
    let slabDist = 0.042 / max(abs(refrDir.y), 0.24);
    let underP = p + refrDir * slabDist;

    let underSpecks = vanillaSpecks(underP);
    let underCustard = mix(vec3f(0.92, 0.80, 0.54), vec3f(0.06, 0.035, 0.018), underSpecks * 0.70);

    var sigmaA = mix(vec3f(5.8, 20.5, 56.0), vec3f(34.0, 62.0, 98.0), charMask);
    sigmaA *= mix(1.0, 0.42, edgeFacet);
    let transmittance = exp(-sigmaA * slabDist * 2.2);

    let backTrans = pow(clamp(dot(V, -keyDir + nGlass * 0.35), 0.0, 1.0), 2.5) * (0.45 + 0.55 * shKey);
    let rimTrans = pow(clamp(dot(V, -rimDir + nGlass * 0.35), 0.0, 1.0), 2.5) * (0.40 + 0.60 * shRim);
    var glowAmber = vec3f(0.98, 0.32, 0.02) * (1.0 - charMask * 0.84);

    var transmitted = underCustard * transmittance * (0.35 + 0.70 * shKey) * ao;
    transmitted += glowAmber * (backTrans * 0.72 + rimTrans * 0.65 + edgeFacet * 0.35 * (0.3 + 0.7 * shKey));

    if (u.light_mode == 1) {
        amberTint = vec3f(dot(amberTint, vec3f(0.299, 0.587, 0.114)));
        transmitted = vec3f(dot(transmitted, vec3f(0.299, 0.587, 0.114)));
        glowAmber = vec3f(dot(glowAmber, vec3f(0.299, 0.587, 0.114)));
    }

    let surfAlbedo = amberTint * 0.45;
    col += evalPBRLight(nGlass, V, keyDir, keyCol * shKey, surfAlbedo, rough, F0, 0.22, glowAmber);
    col += evalPBRLight(nGlass, V, fillDir, fillCol * ao, surfAlbedo, rough, F0, 0.08, glowAmber);
    col += evalPBRLight(nGlass, V, rimDir, rimCol * shRim, surfAlbedo, rough, F0, 0.32, glowAmber);

    col += transmitted * (vec3f(1.0) - F_view) * 0.85;

    let R = reflect(-V, nGlass);
    let envRefl = sampleStudioEnv(R, u.light_mode);
    let Hk = safeNorm(V + keyDir);
    let coatSpec = D_GGX(max(dot(nGlass, Hk), 0.0), 0.028) * 0.065 * shKey * max(dot(nGlass, keyDir), 0.0);
    col += keyCol * coatSpec;

    col += envRefl * (F_view * 1.45 + 0.032) * (1.0 - rough * 1.5) * (0.45 + 0.55 * ao);

    let sparkle = select(vec3f(0.95, 0.52, 0.14), vec3f(0.45), u.light_mode == 1);
    col += sparkle * edgeFacet * pow(1.0 - NoV, 2.0) * (0.35 + 0.65 * shKey) * 0.55;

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
    let res = max(u.res, vec2f(1.0));
    let fc = vec2f(frag_coord.x, res.y - frag_coord.y);
    let uv = (fc - 0.5 * res) / res.y;

    let drift = sin(u.time * 0.28) * 0.055;

    var ro: vec3f;
    var ta: vec3f;
    var fov: f32;

    if (u.cam_mode == 1) {
        let az = -0.35 + drift * 0.7;
        let el = 0.64;
        let dist = 1.58;
        ta = vec3f(IMPACT_CENTER.x + 0.02, CUSTARD_Y - 0.01, IMPACT_CENTER.y + 0.02);
        ro = ta + vec3f(sin(az) * cos(el), sin(el), cos(az) * cos(el)) * dist;
        fov = 2.15;
    } else {
        let az = -0.26 + drift;
        let el = 0.56;
        let dist = 3.95;
        ta = vec3f(0.0, 0.44, 0.0);
        ro = ta + vec3f(sin(az) * cos(el), sin(el), cos(az) * cos(el)) * dist;
        fov = 1.95;
    }

    let ww = safeNorm(ta - ro);
    let uu = safeNorm(cross(ww, vec3f(0.0, 1.0, 0.0)));
    let vv = cross(uu, ww);
    let rd = safeNorm(uv.x * uu + uv.y * vv + fov * ww);

    var col = sampleStudioEnv(rd, u.light_mode) * 0.65;

    let tMax = 14.0;
    let t = raymarch(ro, rd, tMax);

    if (t > 0.0) {
        let p = ro + rd * t;
        let N = calcNormal(p);
        let mat = identifyMaterial(p);
        col = shade(p, rd, N, mat);

        if (mat == MAT_BENCH) {
            let fog = 1.0 - exp(-max(t - 4.2, 0.0) * 0.14);
            let fogCol = sampleStudioEnv(vec3f(rd.x, max(rd.y, 0.04), rd.z), u.light_mode) * 0.58;
            col = mix(col, fogCol, clamp(fog, 0.0, 0.85));
        }
    }

    let vig = 1.0 - 0.18 * dot(uv, uv);
    col *= clamp(vig, 0.72, 1.0);

    if (u.light_mode == 1) {
        col = vec3f(dot(col, vec3f(0.299, 0.587, 0.114)));
    }

    col *= 1.06;
    col = acesFilm(col);

    col = mix(vec3f(0.004), vec3f(0.92), col);

    col = pow(max(col, vec3f(0.0)), vec3f(1.0 / 2.2));
    let dither = (hash12(vec2f(frag_coord.x, frag_coord.y)) - 0.5) / 255.0;
    col = clamp(col + vec3f(dither), vec3f(0.0), vec3f(1.0));

    return vec4f(col, 1.0);
}
