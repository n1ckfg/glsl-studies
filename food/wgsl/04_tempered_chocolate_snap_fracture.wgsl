// 04_tempered_chocolate_snap_fracture.wgsl
// Tempered dark chocolate bar snapped open with conchoidal fracture faces.
// Faithful port of food/lib/04_tempered_chocolate_snap_fracture.glsl.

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
const MAX_DIST: f32 = 18.0;
const MAX_STEPS: i32 = 128;
const SURF_EPS: f32 = 0.0005;

const MAT_BENCH: i32 = 0;
const MAT_CHOC_MOLDED: i32 = 1;
const MAT_CHOC_FRACTURE: i32 = 2;

struct HitClass {
    matId: i32,
    localP: vec3f,
    fracEdge: f32,
};
struct LightRig {
    l1Dir: vec3f,
    l1Col: vec3f,
    l2Dir: vec3f,
    l2Col: vec3f,
    l3Dir: vec3f,
    l3Col: vec3f,
};
struct Camera {
    ro: vec3f,
    ta: vec3f,
    focal: f32,
};

fn safeSqrt(x: f32) -> f32 { return sqrt(max(x, 0.0)); }
fn safePow(x: f32, y: f32) -> f32 { return pow(max(x, 1e-6), y); }

fn safeNormalize(v: vec3f) -> vec3f {
    let l = length(v);
    if (l > 1e-6) {
        return v / l;
    }
    return vec3f(0.0, 1.0, 0.0);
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

fn rot2xy(q: vec3f, a: f32) -> vec3f {
    let c = cos(a);
    let s = sin(a);
    return vec3f(c * q.x + s * q.y, -s * q.x + c * q.y, q.z);
}

fn smin(a: f32, b: f32, k: f32) -> f32 {
    let h = max(k - abs(a - b), 0.0) / max(k, 1e-5);
    return min(a, b) - h * h * k * 0.25;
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

fn vnoise2(p: vec2f) -> f32 {
    let i = floor(p);
    let f = fract(p);
    let uu = f * f * (3.0 - 2.0 * f);
    let a = hash12(i + vec2f(0.0, 0.0));
    let b = hash12(i + vec2f(1.0, 0.0));
    let c = hash12(i + vec2f(0.0, 1.0));
    let d = hash12(i + vec2f(1.0, 1.0));
    return mix(mix(a, b, uu.x), mix(c, d, uu.x), uu.y);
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

fn fbm2(p0: vec2f) -> f32 {
    var p = p0;
    var v = 0.0;
    var a = 0.5;
    let m = mat2x2f(0.80, -0.60, 0.60, 0.80);
    for (var i: i32 = 0; i < 4; i++) {
        v += a * vnoise2(p);
        p = m * p * 2.03 + vec2f(13.7, 7.3);
        a *= 0.5;
    }
    return v;
}

fn fbm3(p0: vec3f) -> f32 {
    var p = p0;
    var v = 0.0;
    var a = 0.5;
    for (var i: i32 = 0; i < 4; i++) {
        v += a * vnoise3(p);
        p = p * 2.02 + vec3f(11.3, 5.7, 17.1);
        a *= 0.5;
    }
    return v;
}

fn sdRoundBox(p: vec3f, b: vec3f, r: f32) -> f32 {
    let q = abs(p) - b;
    return length(max(q, vec3f(0.0))) + min(max(q.x, max(q.y, q.z)), 0.0) - r;
}

fn fracturePlaneX(yz: vec2f) -> f32 {
    let y = yz.x;
    let z = yz.y;
    let base = 0.055 * z + 0.032 * sin(z * 2.8 + 0.5);
    let dish = -0.048 * sin((y - 0.16) * 8.5) * (0.65 + 0.35 * cos(z * 3.4));
    let stepWave = 0.022 * tanh(sin(z * 4.6 + y * 5.2 - 0.4) * 3.2);
    let rib = 0.010 * sin(length(vec2f(z - 0.25, y - 0.32)) * 22.0);
    return base + dish + stepWave + rib;
}

fn sdMoldedPip(p: vec3f) -> f32 {
    let yLocal = p.y - 0.22;
    let h = 0.135;
    let taper = clamp((p.y - 0.085) / 0.27, 0.0, 1.0);
    let halfSize = mix(vec2f(0.325, 0.350), vec2f(0.215, 0.235), taper);
    let q = abs(vec2f(p.x, p.z)) - halfSize;
    let dXZ = length(max(q, vec2f(0.0))) + min(max(q.x, q.y), 0.0);
    let dY = abs(yLocal) - h;
    var d = max(dXZ * 0.78, dY);

    d -= 0.012;

    let frameQ = abs(abs(vec2f(p.x, p.z)) - vec2f(0.165, 0.180));
    let groove = min(
        max(frameQ.x, abs(p.z) - 0.185),
        max(frameQ.y, abs(p.x) - 0.170)
    );
    let topMask = smoothstep(0.31, 0.355, p.y);
    let grooveCut = smoothstep(0.018, 0.004, groove) * topMask * 0.011;
    d += grooveCut;

    return d;
}

fn sdChocolateBar(p: vec3f) -> f32 {
    let baseFlange = sdRoundBox(p - vec3f(0.0, 0.058, 0.0), vec3f(1.16, 0.048, 0.77), 0.010);

    let skirtTaper = clamp(p.y / 0.14, 0.0, 1.0);
    let skirtHalf = mix(vec2f(1.17, 0.78), vec2f(1.13, 0.74), skirtTaper);
    let sq = abs(vec2f(p.x, p.z)) - skirtHalf;
    let dSkirt = max(length(max(sq, vec2f(0.0))) + min(max(sq.x, sq.y), 0.0), abs(p.y - 0.07) - 0.062) - 0.008;
    var bar = min(baseFlange, dSkirt);

    var q = p;
    q.x -= clamp(round(q.x / 0.76), -1.0, 1.0) * 0.76;
    q.z -= select(-0.385, 0.385, q.z >= 0.0);

    let pips = sdMoldedPip(q);
    bar = smin(bar, pips, 0.022);
    return bar;
}

fn toRightLocal(p: vec3f) -> vec3f {
    let open = clamp(u.open, 0.0, 1.0);
    let gap = mix(0.19, 0.44, open);
    let yaw = mix(0.24, 0.38, open);
    let pivot = vec3f(gap, 0.0, -0.72);
    var q = p - pivot;
    q = rot2xz(q, yaw);
    q += vec3f(0.0, 0.0, -0.72);
    return q;
}

fn toLeftLocal(p: vec3f) -> vec3f {
    let open = clamp(u.open, 0.0, 1.0);
    let shift = mix(-0.07, -0.14, open);
    var q = p - vec3f(shift, 0.0, 0.0);
    q = rot2xz(q, -0.05);
    return q;
}

fn sdShard(p: vec3f, center: vec3f, size: vec3f, yaw: f32, pitch: f32) -> f32 {
    var q = p - center;
    q = rot2xz(q, yaw);
    q = rot2xy(q, pitch);
    let b = sdRoundBox(q, size, 0.004);
    let cut = dot(q, safeNormalize(vec3f(0.65, 0.72, -0.25))) - size.y * 0.55;
    return smax(b, cut, 0.003);
}

fn sdLeftPiece(p: vec3f) -> f32 {
    let q = toLeftLocal(p);
    let bound = sdRoundBox(q - vec3f(-0.55, 0.19, 0.0), vec3f(0.75, 0.25, 0.90), 0.05);
    if (bound > 0.25) {
        return bound;
    }
    let bar = sdChocolateBar(q);
    let cut = (q.x - fracturePlaneX(vec2f(q.y, q.z))) * 0.72;
    return smax(bar, cut, 0.0035);
}

fn sdRightPiece(p: vec3f) -> f32 {
    let q = toRightLocal(p);
    let bound = sdRoundBox(q - vec3f(0.55, 0.19, 0.0), vec3f(0.75, 0.25, 0.90), 0.05);
    if (bound > 0.25) {
        return bound;
    }
    let bar = sdChocolateBar(q);
    let cut = (fracturePlaneX(vec2f(q.y, q.z)) - q.x) * 0.72;
    return smax(bar, cut, 0.0035);
}

fn sdShards(p: vec3f) -> f32 {
    let open = clamp(u.open, 0.0, 1.0);
    let s1 = sdShard(p, vec3f(0.08 + open * 0.06, 0.022, 0.62), vec3f(0.048, 0.020, 0.032), 0.55, 0.12);
    let s2 = sdShard(p, vec3f(0.19 + open * 0.10, 0.014, 0.42), vec3f(0.026, 0.012, 0.022), -0.85, -0.08);
    let s3 = sdShard(p, vec3f(0.02 + open * 0.04, 0.011, 0.84), vec3f(0.020, 0.010, 0.016), 1.25, 0.05);
    return min(s1, min(s2, s3));
}

fn map(p: vec3f) -> f32 {
    let dBench = p.y;
    let dL = sdLeftPiece(p);
    let dR = sdRightPiece(p);
    let dS = sdShards(p);
    return min(dBench, min(min(dL, dR), dS));
}

fn calcNormal(p: vec3f) -> vec3f {
    let k = vec2f(1.0, -1.0);
    let e = 0.00075;
    return safeNormalize(
        vec3f(k.x, k.y, k.y) * map(p + vec3f(k.x, k.y, k.y) * e) +
        vec3f(k.y, k.y, k.x) * map(p + vec3f(k.y, k.y, k.x) * e) +
        vec3f(k.y, k.x, k.y) * map(p + vec3f(k.y, k.x, k.y) * e) +
        vec3f(k.x, k.x, k.x) * map(p + vec3f(k.x, k.x, k.x) * e)
    );
}

fn classifyHit(p: vec3f) -> HitClass {
    let dBench = p.y;
    let dL = sdLeftPiece(p);
    let dR = sdRightPiece(p);
    let dS = sdShards(p);

    let dChoc = min(min(dL, dR), dS);

    if (dBench < dChoc + 0.0004) {
        return HitClass(MAT_BENCH, p, 0.0);
    }

    if (dS < min(dL, dR)) {
        return HitClass(MAT_CHOC_FRACTURE, p * 2.5, 0.5);
    }

    let isLeft = dL <= dR;
    let localP = select(toRightLocal(p), toLeftLocal(p), isLeft);
    let fx = fracturePlaneX(vec2f(localP.y, localP.z));
    let distToFrac = abs(localP.x - fx);

    if (distToFrac < 0.011) {
        let barD = abs(sdChocolateBar(localP));
        let fracEdge = smoothstep(0.030, 0.002, barD);
        return HitClass(MAT_CHOC_FRACTURE, localP, fracEdge);
    } else {
        let fracEdge = smoothstep(0.045, 0.008, distToFrac);
        return HitClass(MAT_CHOC_MOLDED, localP, fracEdge);
    }
}

fn raymarch(ro: vec3f, rd: vec3f) -> f32 {
    var t = 0.0;
    for (var i: i32 = 0; i < MAX_STEPS; i++) {
        let p = ro + rd * t;
        let d = map(p);
        if (d < SURF_EPS * (1.0 + t * 0.25)) {
            return t;
        }
        t += d;
        if (t > MAX_DIST) {
            break;
        }
    }
    return -1.0;
}

fn calcSoftShadow(ro: vec3f, rd: vec3f, mint: f32, maxt: f32, k: f32) -> f32 {
    var res = 1.0;
    var t = mint;
    var ph = 1e10;
    for (var i: i32 = 0; i < 40; i++) {
        let h = map(ro + rd * t);
        if (h < 0.0005) {
            return 0.0;
        }
        let y = h * h / (2.0 * ph);
        let d = safeSqrt(h * h - y * y);
        res = min(res, k * d / max(0.001, t - y));
        ph = h;
        t += clamp(h, 0.015, 0.25);
        if (t > maxt) {
            break;
        }
    }
    return clamp(res, 0.0, 1.0);
}

fn calcAO(p: vec3f, n: vec3f) -> f32 {
    var occ = 0.0;
    var sca = 1.0;
    for (var i: i32 = 0; i < 5; i++) {
        let h = 0.018 + 0.055 * f32(i);
        let d = map(p + n * h);
        occ += (h - d) * sca;
        sca *= 0.68;
    }
    return clamp(1.0 - 2.4 * occ, 0.05, 1.0);
}

fn fractureMicroHeight(lp: vec3f) -> f32 {
    let yz = vec2f(lp.y, lp.z);
    let origin = vec2f(0.36, 0.55);
    let r = length(yz - origin);
    let wallner = sin(r * 74.0 + fbm2(yz * 9.0) * 2.2) * 0.45;

    let ang = atan2(yz.y - origin.y, yz.x - origin.x + 1e-5);
    let hackle = (vnoise2(vec2f(ang * 28.0, r * 15.0)) - 0.5) * 0.55;

    let micro = (fbm2(yz * 56.0) - 0.5) * 0.60;
    let grain = (vnoise2(yz * 150.0) - 0.5) * 0.35;

    return wallner * 0.34 + hackle * 0.38 + micro * 0.48 + grain * 0.28;
}

fn bumpFractureNormal(n: vec3f, lp: vec3f) -> vec3f {
    let e = 0.0035;
    let h0 = fractureMicroHeight(lp);
    let hy = fractureMicroHeight(lp + vec3f(0.0, e, 0.0));
    let hz = fractureMicroHeight(lp + vec3f(0.0, 0.0, e));
    let grad = vec3f(0.0, (hy - h0) / e, (hz - h0) / e);
    return safeNormalize(n - grad * 0.024);
}

fn bumpMoldedNormal(n: vec3f, lp: vec3f, bloomMask: f32) -> vec3f {
    let e = 0.008;
    let p = vec2f(lp.x, lp.z) * 8.0 + lp.y * 3.0;
    let h0 = vnoise2(p);
    let hx = vnoise2(p + vec2f(e * 8.0, 0.0));
    let hz = vnoise2(p + vec2f(0.0, e * 8.0));
    let b0 = vnoise2(vec2f(lp.x, lp.z) * 75.0 + lp.y * 40.0);
    let bx = vnoise2((vec2f(lp.x, lp.z) + vec2f(0.005, 0.0)) * 75.0 + lp.y * 40.0);
    let bz = vnoise2((vec2f(lp.x, lp.z) + vec2f(0.0, 0.005)) * 75.0 + lp.y * 40.0);

    let gMold = vec3f(hx - h0, 0.0, hz - h0) * 0.012;
    let gBloom = vec3f(bx - b0, 0.0, bz - b0) * 0.095 * bloomMask;
    return safeNormalize(n - gMold - gBloom);
}

fn evalFatBloom(lp: vec3f, n: vec3f, isFracture: bool) -> f32 {
    let open = clamp(u.open, 0.0, 1.0);
    if (open < 0.001) {
        return 0.0;
    }

    let flowCoord = vec2f(lp.x * 2.6 + lp.z * 0.85, lp.z * 7.8 - lp.x * 1.4);
    let warp = fbm2(vec2f(lp.x, lp.z) * 3.2 + vec2f(1.7, 4.1));
    let streaks = fbm2(flowCoord + vec2f(warp * 2.1, -warp * 1.3));

    let clusters = fbm3(lp * 7.5 + vec3f(warp * 1.2));
    let crystals = vnoise3(lp * 42.0);

    let bevelBias = smoothstep(0.40, 0.94, abs(n.x) + abs(n.z)) * 0.14;
    let ridgeBias = smoothstep(0.30, 0.355, lp.y) * 0.08;

    let field = streaks * 0.54 + clusters * 0.34 + crystals * 0.12 + bevelBias + ridgeBias;
    let thresh = mix(0.95, 0.56, safePow(open, 0.85));
    var bloom = smoothstep(thresh, thresh + 0.22, field);

    let fineStreak = smoothstep(0.36, 0.80, vnoise2(flowCoord * 3.8 + vec2f(0.0, warp * 4.2)));
    bloom *= mix(0.45, 1.0, fineStreak);

    if (isFracture) {
        bloom *= 0.35;
    }

    return clamp(bloom * smoothstep(0.0, 0.12, open), 0.0, 0.85);
}

fn studioEnv(dir0: vec3f, lightMode: i32) -> vec3f {
    let d = safeNormalize(dir0);
    let y = d.y;

    var skyTop = vec3f(0.26, 0.27, 0.29);
    var skyHoriz = vec3f(0.16, 0.155, 0.15);
    let floorBounce = vec3f(0.06, 0.058, 0.055);

    if (lightMode == 0) {
        skyTop = vec3f(0.27, 0.26, 0.25);
        skyHoriz = vec3f(0.18, 0.17, 0.16);
    } else if (lightMode == 1) {
        skyTop = vec3f(0.28, 0.28, 0.28);
        skyHoriz = vec3f(0.18, 0.18, 0.18);
    } else if (lightMode == 2) {
        skyTop = vec3f(0.16, 0.17, 0.19);
        skyHoriz = vec3f(0.13, 0.125, 0.12);
    } else {
        skyTop = vec3f(0.15, 0.16, 0.18);
        skyHoriz = vec3f(0.11, 0.115, 0.125);
    }

    var col: vec3f;
    if (y > 0.0) {
        col = mix(skyHoriz, skyTop, smoothstep(0.0, 0.75, y));
    } else {
        col = mix(skyHoriz, floorBounce, smoothstep(0.0, -0.55, y));
    }

    let sbDir1 = safeNormalize(vec3f(-0.35, 0.85, 0.35));
    let sb1 = smoothstep(0.74, 0.93, dot(d, sbDir1));

    let sbDir2 = select(safeNormalize(vec3f(-0.62, 0.56, 0.54)), safeNormalize(vec3f(-0.92, 0.22, 0.30)), lightMode == 2);
    let sb2 = smoothstep(0.80, 0.95, dot(d, sbDir2));

    let rimDir = safeNormalize(vec3f(0.28, 0.38, -0.88));
    let rimStrip = smoothstep(0.84, 0.965, dot(d, rimDir));

    let fillDir = safeNormalize(vec3f(0.82, 0.36, 0.44));
    let fillCard = smoothstep(0.68, 0.90, dot(d, fillDir));

    let negDir1 = safeNormalize(vec3f(0.45, 0.18, 0.87));
    let negFlag1 = smoothstep(0.72, 0.90, dot(d, negDir1));
    let negDir2 = safeNormalize(vec3f(-0.85, 0.12, -0.50));
    let negFlag2 = smoothstep(0.75, 0.92, dot(d, negDir2));

    let warmKey = select(vec3f(1.04, 0.98, 0.91), vec3f(1.0), lightMode == 1);
    let coolFill = select(vec3f(0.90, 0.95, 1.04), vec3f(1.0), lightMode == 1);
    let rimTint = select(vec3f(1.05, 1.01, 0.96), vec3f(1.0), lightMode == 1);

    if (lightMode == 0) {
        col += sb1 * warmKey * 1.45;
        col += sb2 * warmKey * 1.95;
        col += rimStrip * rimTint * 1.85;
        col += fillCard * coolFill * 0.55;
    } else if (lightMode == 1) {
        col += sb1 * 1.55 + sb2 * 1.75 + rimStrip * 1.45 + fillCard * 0.60;
    } else if (lightMode == 2) {
        col += sb1 * warmKey * 0.45;
        col += sb2 * warmKey * 2.85;
        col += rimStrip * coolFill * 0.90;
        col += fillCard * coolFill * 0.25;
    } else {
        col += sb1 * coolFill * 0.45;
        col += sb2 * warmKey * 0.55;
        col += rimStrip * rimTint * 3.40;
        col += fillCard * coolFill * 0.42;
    }

    col *= (1.0 - 0.62 * negFlag1) * (1.0 - 0.50 * negFlag2);
    return max(col, vec3f(0.02));
}

fn D_GGX(NoH: f32, rough: f32) -> f32 {
    let a = rough * rough;
    let a2 = a * a;
    let d = NoH * NoH * (a2 - 1.0) + 1.0;
    return a2 / max(PI * d * d, 1e-5);
}

fn G_Smith(NoV: f32, NoL: f32, rough: f32) -> f32 {
    let r = rough + 1.0;
    let k = (r * r) / 8.0;
    let gv = NoV / max(NoV * (1.0 - k) + k, 1e-5);
    let gl = NoL / max(NoL * (1.0 - k) + k, 1e-5);
    return gv * gl;
}

fn F_Schlick(cosTheta: f32, F0: vec3f) -> vec3f {
    let m = clamp(1.0 - cosTheta, 0.0, 1.0);
    let m2 = m * m;
    return F0 + (vec3f(1.0) - F0) * (m2 * m2 * m);
}

fn evalDirectLight(
    N: vec3f, V: vec3f, L: vec3f, lightCol: vec3f,
    albedo: vec3f, rough: f32, F0: f32,
    coatWeight: f32, coatRough: f32, sheenWeight: f32, sheenCol: vec3f
) -> vec3f {
    let NoL = max(dot(N, L), 0.0);
    if (NoL <= 0.0) {
        return vec3f(0.0);
    }

    let NoV = max(dot(N, V), 0.001);
    let H = safeNormalize(V + L);
    let NoH = max(dot(N, H), 0.0);
    let VoH = max(dot(V, H), 0.0);

    let F = F_Schlick(VoH, vec3f(F0));
    let D = D_GGX(NoH, rough);
    let G = G_Smith(NoV, NoL, rough);
    let spec = (D * G * F) / max(4.0 * NoV * NoL, 1e-4);

    let kD = vec3f(1.0) - F;
    let diff = kD * albedo / PI;

    var coatSpec = vec3f(0.0);
    if (coatWeight > 0.001) {
        let Fc = F_Schlick(VoH, vec3f(0.045));
        let Dc = D_GGX(NoH, coatRough);
        let Gc = G_Smith(NoV, NoL, coatRough);
        coatSpec = coatWeight * (Dc * Gc * Fc) / max(4.0 * NoV * NoL, 1e-4);
    }

    let sheenTerm = safePow(1.0 - NoH, 3.0) * sheenWeight;
    let sheen = sheenCol * sheenTerm * 0.22;

    return (diff + spec + coatSpec + sheen) * lightCol * NoL;
}

fn getLightRig(mode: i32) -> LightRig {
    var rig: LightRig;
    if (mode == 0) {
        rig.l1Dir = safeNormalize(vec3f(-0.56, 0.72, 0.42));
        rig.l1Col = vec3f(2.85, 2.68, 2.48);
        rig.l2Dir = safeNormalize(vec3f(0.75, 0.48, 0.46));
        rig.l2Col = vec3f(0.95, 1.02, 1.12);
        rig.l3Dir = safeNormalize(vec3f(0.24, 0.44, -0.86));
        rig.l3Col = vec3f(1.85, 1.76, 1.65);
    } else if (mode == 1) {
        rig.l1Dir = safeNormalize(vec3f(-0.52, 0.75, 0.40));
        rig.l1Col = vec3f(2.75);
        rig.l2Dir = safeNormalize(vec3f(0.74, 0.46, 0.48));
        rig.l2Col = vec3f(1.05);
        rig.l3Dir = safeNormalize(vec3f(0.22, 0.45, -0.86));
        rig.l3Col = vec3f(1.65);
    } else if (mode == 2) {
        rig.l1Dir = safeNormalize(vec3f(-0.92, 0.24, 0.30));
        rig.l1Col = vec3f(3.60, 3.30, 2.95);
        rig.l2Dir = safeNormalize(vec3f(0.65, 0.58, 0.48));
        rig.l2Col = vec3f(0.55, 0.60, 0.68);
        rig.l3Dir = safeNormalize(vec3f(0.32, 0.26, -0.91));
        rig.l3Col = vec3f(1.45, 1.38, 1.32);
    } else {
        rig.l1Dir = safeNormalize(vec3f(0.20, 0.40, -0.89));
        rig.l1Col = vec3f(3.85, 3.65, 3.40);
        rig.l2Dir = safeNormalize(vec3f(-0.68, 0.52, 0.52));
        rig.l2Col = vec3f(1.15, 1.10, 1.06);
        rig.l3Dir = safeNormalize(vec3f(0.72, 0.36, 0.58));
        rig.l3Col = vec3f(0.85, 0.90, 0.98);
    }
    return rig;
}

fn shadeSurface(p: vec3f, V: vec3f) -> vec3f {
    var N = calcNormal(p);
    let cls = classifyHit(p);
    let matId = cls.matId;
    let lp = cls.localP;
    let fracEdge = cls.fracEdge;

    let ao = calcAO(p, N);

    let rig = getLightRig(u.light_mode);
    let l1Dir = rig.l1Dir;
    let l1Col = rig.l1Col;
    let l2Dir = rig.l2Dir;
    let l2Col = rig.l2Col;
    let l3Dir = rig.l3Dir;
    let l3Col = rig.l3Col;

    let sh1 = calcSoftShadow(p + N * 0.0025, l1Dir, 0.012, 5.5, 10.0);
    let sh3 = calcSoftShadow(p + N * 0.0025, l3Dir, 0.012, 5.5, 12.0);
    let sh2 = mix(0.35, 1.0, calcSoftShadow(p + N * 0.0025, l2Dir, 0.015, 4.5, 7.0));

    var albedo = vec3f(0.18);
    var rough = 0.5;
    var F0 = 0.04;
    var coatWeight = 0.0;
    var coatRough = 0.12;
    var sheenWeight = 0.0;
    var sheenCol = vec3f(0.8);

    if (matId == MAT_BENCH) {
        let microGrain = fbm2(vec2f(p.x, p.z) * 14.0) * 0.08 + vnoise2(vec2f(p.x, p.z) * 85.0) * 0.03;
        let radialFalloff = smoothstep(4.5, 0.4, length(vec2f(p.x, p.z)));
        let baseBench = select(vec3f(0.195, 0.182, 0.170), vec3f(0.20, 0.20, 0.20), u.light_mode == 1);
        albedo = baseBench * (0.90 + 0.16 * radialFalloff) + vec3f(microGrain - 0.055) * 0.18;
        rough = clamp(0.66 - 0.08 * microGrain, 0.52, 0.78);
        F0 = 0.032;

        let dustMask = smoothstep(0.65, 0.10, length(vec2f(p.x, p.z) - vec2f(0.08, 0.35)));
        let dustSpecks = smoothstep(0.76, 0.90, vnoise2(vec2f(p.x, p.z) * 78.0)) * dustMask;
        albedo = mix(albedo, vec3f(0.05, 0.025, 0.016), dustSpecks * 0.65);
    } else if (matId == MAT_CHOC_MOLDED) {
        let bloom = evalFatBloom(lp, N, false);
        N = bumpMoldedNormal(N, lp, bloom);

        var cacaoBase = select(vec3f(0.044, 0.018, 0.010), vec3f(0.032, 0.032, 0.032), u.light_mode == 1);
        let cacaoVar = fbm2(vec2f(lp.x, lp.z) * 4.5);
        cacaoBase *= mix(0.88, 1.14, cacaoVar);

        let bloomCol = select(vec3f(0.36, 0.34, 0.315), vec3f(0.34, 0.34, 0.34), u.light_mode == 1);
        let lipCol = select(vec3f(0.095, 0.055, 0.038), vec3f(0.11), u.light_mode == 1);

        albedo = mix(cacaoBase, bloomCol, bloom * 0.56);
        albedo = mix(albedo, lipCol, fracEdge * 0.28);

        rough = mix(0.24, 0.72, bloom);
        F0 = mix(0.042, 0.028, bloom);
        coatWeight = (1.0 - bloom * 0.85) * 0.88;
        coatRough = mix(0.105, 0.22, cacaoVar * 0.35);
        sheenWeight = bloom * 0.55;
        sheenCol = bloomCol;
    } else {
        let bloom = evalFatBloom(lp, N, true);
        N = bumpFractureNormal(N, lp);

        let microFacet = vnoise2(vec2f(lp.y, lp.z) * 110.0);
        let wallnerShade = fractureMicroHeight(lp);

        var fracBase = select(vec3f(0.070, 0.033, 0.020), vec3f(0.056, 0.056, 0.056), u.light_mode == 1);
        fracBase *= (0.86 + 0.28 * microFacet + 0.16 * wallnerShade);

        let rimDust = select(vec3f(0.14, 0.088, 0.066), vec3f(0.15), u.light_mode == 1);
        fracBase = mix(fracBase, rimDust, fracEdge * 0.42);

        let bloomCol = select(vec3f(0.34, 0.32, 0.295), vec3f(0.32, 0.32, 0.32), u.light_mode == 1);

        albedo = mix(fracBase, bloomCol, bloom * 0.48);
        rough = clamp(0.72 + 0.14 * microFacet + 0.08 * bloom, 0.62, 0.92);
        F0 = 0.032;
        coatWeight = 0.0;
        sheenWeight = 0.32 + 0.35 * bloom + 0.20 * smoothstep(0.65, 0.95, microFacet);
        sheenCol = mix(vec3f(0.22, 0.15, 0.11), bloomCol, bloom);
        if (u.light_mode == 1) {
            sheenCol = vec3f(0.24);
        }
    }

    var col = vec3f(0.0);
    col += evalDirectLight(N, V, l1Dir, l1Col * sh1, albedo, rough, F0, coatWeight, coatRough, sheenWeight, sheenCol);
    col += evalDirectLight(N, V, l2Dir, l2Col * sh2, albedo, rough, F0, coatWeight, coatRough, sheenWeight, sheenCol);
    col += evalDirectLight(N, V, l3Dir, l3Col * sh3, albedo, rough, F0, coatWeight, coatRough, sheenWeight, sheenCol);

    let NoV = max(dot(N, V), 0.001);
    let R = reflect(-V, N);
    let envDiff = studioEnv(N, u.light_mode);
    let envSpec = studioEnv(R, u.light_mode);
    let envSpecRough = mix(envSpec, envDiff, clamp(rough * rough, 0.0, 1.0));

    let Fenv = F_Schlick(NoV, vec3f(F0));
    let iblDiff = (vec3f(1.0) - Fenv) * albedo * envDiff * 0.50;
    let iblSpec = Fenv * envSpecRough * (1.0 - rough * 0.55) * 0.88;

    var iblCoat = vec3f(0.0);
    if (coatWeight > 0.001) {
        let Fc = F_Schlick(NoV, vec3f(0.042));
        let envCoat = mix(envSpec, envDiff, coatRough * coatRough * 1.4);
        iblCoat = coatWeight * Fc * envCoat * 1.02;
    }

    let specAO = clamp(mix(ao, 1.0, 0.25), 0.12, 1.0);
    col += iblDiff * ao + (iblSpec + iblCoat) * specAO;

    if (matId != MAT_BENCH && u.light_mode != 1) {
        let rimWrap = safePow(1.0 - NoV, 3.2) * (0.3 + 0.7 * sh3);
        col += vec3f(0.045, 0.015, 0.006) * rimWrap * (1.0 - 0.5 * clamp(u.open, 0.0, 1.0));
    }

    return col;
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
    let sway = sin(u.time * 0.35) * 0.045;
    let open = clamp(u.open, 0.0, 1.0);

    if (u.cam_mode == 1) {
        let xLeftFace = mix(-0.07, -0.14, open);
        let ta = vec3f(xLeftFace, 0.185, 0.22);
        let ro = vec3f(0.42 + open * 0.24 + sway * 0.35, 0.48, 1.48);
        return Camera(ro, ta, 2.60);
    } else {
        let ta = vec3f(0.14 + open * 0.10, 0.12, 0.04);
        let ro = vec3f(1.75 + sway * 1.10, 2.38, 4.55);
        return Camera(ro, ta, 1.90);
    }
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    let uv = (fc - 0.5 * u.res) / max(u.res.y, 1.0);

    let cam = getCamera();
    let ro = cam.ro;
    let ta = cam.ta;
    let focal = cam.focal;

    let ww = safeNormalize(ta - ro);
    let uu = safeNormalize(cross(ww, vec3f(0.0, 1.0, 0.0)));
    let vv = cross(uu, ww);
    let rd = safeNormalize(uv.x * uu + uv.y * vv + focal * ww);

    var col = studioEnv(rd, u.light_mode) * 0.72;

    let t = raymarch(ro, rd);
    if (t > 0.0) {
        let p = ro + rd * t;
        let V = -rd;
        let surfCol = shadeSurface(p, V);

        let fog = 1.0 - exp(-0.012 * t * t);
        col = mix(surfCol, col, clamp(fog, 0.0, 0.90));
    }

    let vig = 1.0 - 0.18 * dot(uv, uv);
    col *= clamp(vig, 0.72, 1.0);

    col *= 0.98;
    col = acesFilm(col);
    col = pow(max(col, vec3f(0.0)), vec3f(1.0 / 2.2));

    col = mix(vec3f(0.032), vec3f(0.895), col);

    if (u.light_mode == 1) {
        col = vec3f(dot(col, vec3f(0.2126, 0.7152, 0.0722)));
    }

    return vec4f(col, 1.0);
}
