// 10_deep_fried_blistered_batter.wgsl
// Deep-fried blistered batter with cutaway interior and crumbs. Faithful port of
// food/lib/10_deep_fried_blistered_batter.glsl.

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
const SURF_EPS: f32 = 0.0007;

struct StudioLights {
    keyDir: vec3f,
    keyCol: vec3f,
    fillDir: vec3f,
    fillCol: vec3f,
    rimDir: vec3f,
    rimCol: vec3f,
    envTint: vec3f,
    envGain: f32,
    shadowSharpness: f32,
};
struct Perturb {
    n: vec3f,
    microCrevice: f32,
    blisterPop: f32,
    ridgePeak: f32,
};

fn safeNormalize(v: vec3f) -> vec3f {
    let l2 = dot(v, v);
    return v * inverseSqrt(max(l2, 1e-12));
}

fn safeSqrt(x: f32) -> f32 { return sqrt(max(x, 0.0)); }
fn safePow(x: f32, y: f32) -> f32 { return pow(max(x, 1e-6), y); }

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

fn hash13(p0: vec3f) -> f32 {
    var p = fract(p0 * 0.1031);
    p += vec3f(dot(p, p.yzx + 33.33));
    return fract((p.x + p.y) * p.z);
}

fn hash33(p0: vec3f) -> vec3f {
    var p = fract(p0 * vec3f(0.1031, 0.1030, 0.0973));
    p += vec3f(dot(p, p.yxz + 33.33));
    return fract((p.xxy + p.yxx) * p.zyx);
}

fn vnoise(p: vec3f) -> f32 {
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
    let nxy0 = mix(nx00, nx10, uu.y);
    let nxy1 = mix(nx01, nx11, uu.y);
    return mix(nxy0, nxy1, uu.z);
}

fn fbm3(p0: vec3f) -> f32 {
    var p = p0;
    var v = 0.0;
    var a = 0.5;
    for (var i: i32 = 0; i < 3; i++) {
        v += a * vnoise(p);
        p = p * 2.07 + vec3f(13.1, 7.7, 5.3);
        a *= 0.5;
    }
    return v;
}

fn ridgedFbm3(p0: vec3f) -> f32 {
    var p = p0;
    var v = 0.0;
    var a = 0.5;
    for (var i: i32 = 0; i < 3; i++) {
        let n = 1.0 - abs(vnoise(p) * 2.0 - 1.0);
        v += a * n * n;
        p = p * 2.13 + vec3f(5.7, 11.3, 9.1);
        a *= 0.5;
    }
    return v;
}

fn blisterField(p: vec3f) -> vec3f {
    let i = floor(p);
    let f = fract(p);

    var minD2 = 8.0;
    var secondD2 = 8.0;
    var bestId = 0.0;

    for (var z: i32 = -1; z <= 1; z++) {
        for (var y: i32 = -1; y <= 1; y++) {
            for (var x: i32 = -1; x <= 1; x++) {
                let g = vec3f(f32(x), f32(y), f32(z));
                let rnd = hash33(i + g);
                let o = 0.14 + 0.72 * rnd;
                let r = g + o - f;
                let d2 = dot(r, r);
                if (d2 < minD2) {
                    secondD2 = minD2;
                    minD2 = d2;
                    bestId = rnd.x;
                } else if (d2 < secondD2) {
                    secondD2 = d2;
                }
            }
        }
    }

    let d = safeSqrt(minD2);
    var dome = smoothstep(0.62, 0.0, d);
    dome = safeSqrt(dome);

    let isBurst = smoothstep(0.58, 0.68, bestId);
    let craterRim = smoothstep(0.38, 0.22, d) * smoothstep(0.08, 0.22, d);
    let craterPit = smoothstep(0.24, 0.05, d);

    var h = dome * (1.0 - 0.55 * isBurst) + isBurst * (craterRim * 0.42 - craterPit * 0.52);
    let crevice = smoothstep(0.02, 0.22, safeSqrt(secondD2) - d);
    h *= (0.45 + 0.55 * crevice);

    return vec3f(h, isBurst * craterPit, bestId);
}

fn blisterDispFast(p: vec3f) -> f32 {
    let b = blisterField(p);
    return b.x;
}

fn cutawayPlane(p: vec3f) -> f32 {
    let q = p - vec3f(0.42, 0.34, 0.14);
    let d = dot(q, safeNormalize(vec3f(0.86, 0.16, 0.48)));
    let scallop = 0.022 * sin(q.z * 7.5 + 0.6) * cos(q.y * 6.0)
        + 0.012 * (vnoise(p * 9.0) - 0.5);
    return d + scallop;
}

fn baseSpecimenSDF(p: vec3f) -> f32 {
    var q = p - vec3f(-0.08, 0.34, 0.0);
    q.z -= 0.12 * sin(q.x * 1.45);
    q.y -= 0.04 * cos(q.x * 1.7);

    let taper = clamp(1.0 + 0.22 * q.x - 0.10 * q.x * q.x, 0.58, 1.18);
    let s = vec3f(0.96, 0.36 * taper, 0.44 * taper);

    let ps = q / s;
    let k0 = length(ps);
    let k1 = length(ps / s);
    let ell = k0 * (k0 - 1.0) / max(k1, 1e-4);

    let bottomFlat = -(p.y - 0.012);
    return smax(ell, bottomFlat, 0.075);
}

fn crumbsSDF(p: vec3f) -> f32 {
    if (p.y > 0.16 || p.y < -0.05) {
        return 0.5;
    }
    var d = 1e5;

    let c0 = p - vec3f(0.68, 0.024, 0.26);
    d = min(d, length(c0 * vec3f(1.0, 1.5, 1.2)) - 0.036);

    let c1 = p - vec3f(0.56, 0.018, 0.44);
    d = min(d, length(c1 * vec3f(1.2, 1.6, 0.9)) - 0.026);

    let c2 = p - vec3f(0.82, 0.014, 0.08);
    d = min(d, length(c2 * vec3f(0.9, 1.7, 1.3)) - 0.022);

    let c3 = p - vec3f(0.44, 0.015, 0.53);
    d = min(d, length(c3 * vec3f(1.3, 1.6, 1.1)) - 0.020);

    let c4 = p - vec3f(0.74, 0.012, 0.37);
    d = min(d, length(c4 * vec3f(1.1, 1.8, 1.0)) - 0.016);

    if (d < 0.06) {
        d -= (vnoise(p * 34.0) - 0.5) * 0.014;
    }
    return d * 0.85;
}

fn specimenSDF(p: vec3f) -> f32 {
    let base = baseSpecimenSDF(p);
    if (base > 0.34) {
        return base * 0.52;
    }

    let cut = cutawayPlane(p);

    let cutMask = smoothstep(-0.04, -0.14, cut);
    let boundFade = smoothstep(0.32, 0.16, base);

    let warp = p + 0.09 * vec3f(
        vnoise(p * 3.8 + vec3f(1.2, 3.4, 2.1)) - 0.5,
        vnoise(p * 3.8 + vec3f(5.1, 0.7, 4.3)) - 0.5,
        vnoise(p * 3.8 + vec3f(2.8, 6.2, 1.9)) - 0.5
    );
    let ridges = ridgedFbm3(warp * 3.6);
    let overhang = smoothstep(0.32, 0.85, ridges) * 0.082;

    let blistLarge = blisterDispFast(p * 5.2 + vec3f(0.3, 0.7, 1.1));
    let blistMed = blisterDispFast(p * 10.5 + vec3f(4.2, 1.9, 3.3));

    let groundCalm = smoothstep(0.0, 0.12, p.y);
    let disp = (overhang + blistLarge * 0.060 + blistMed * 0.025) * groundCalm * cutMask * boundFade;

    let cutRelief = (fbm3(p * vec3f(14.0, 22.0, 16.0)) - 0.5) * 0.011 * (1.0 - cutMask) * boundFade;

    let crusty = (base - disp) * 0.52;
    let sliced = smax(crusty, cut + cutRelief, 0.015);

    return smax(sliced, -p.y, 0.008);
}

fn map(p: vec3f) -> f32 {
    let bench = p.y;
    let spec = specimenSDF(p);
    let crumbs = crumbsSDF(p);
    return min(bench, min(spec, crumbs));
}

fn calcNormal(p: vec3f, eps: f32) -> vec3f {
    let k = vec2f(1.0, -1.0);
    let n = vec3f(k.x, k.y, k.y) * map(p + vec3f(k.x, k.y, k.y) * eps)
        + vec3f(k.y, k.y, k.x) * map(p + vec3f(k.y, k.y, k.x) * eps)
        + vec3f(k.y, k.x, k.y) * map(p + vec3f(k.y, k.x, k.y) * eps)
        + vec3f(k.x, k.x, k.x) * map(p + vec3f(k.x, k.x, k.x) * eps);
    return safeNormalize(n);
}

fn perturbCrustNormal(p: vec3f, n: vec3f, cutFactor: f32) -> Perturb {
    var out: Perturb;
    let b1 = blisterField(p * 5.2 + vec3f(0.3, 0.7, 1.1));
    let b2 = blisterField(p * 11.2 + vec3f(4.2, 1.9, 3.3));
    let b3 = blisterField(p * 22.0 + vec3f(8.1, 2.3, 6.7));

    out.blisterPop = clamp(b1.y * 0.85 + b2.y * 0.65, 0.0, 1.0);
    out.ridgePeak = ridgedFbm3(p * 3.8);
    out.microCrevice = clamp(1.0 - (b1.x * 0.5 + b2.x * 0.35 + b3.x * 0.25), 0.0, 1.0);

    let e = 0.0022;
    var grad = vec3f(0.0);

    if (cutFactor < 0.85) {
        let c0 = fbm3(p * 32.0) * 0.55 + b3.x * 0.45;
        let cx = fbm3((p + vec3f(e, 0.0, 0.0)) * 32.0) * 0.55 + blisterField((p + vec3f(e, 0.0, 0.0)) * 22.0 + vec3f(8.1, 2.3, 6.7)).x * 0.45;
        let cy = fbm3((p + vec3f(0.0, e, 0.0)) * 32.0) * 0.55 + blisterField((p + vec3f(0.0, e, 0.0)) * 22.0 + vec3f(8.1, 2.3, 6.7)).x * 0.45;
        let cz = fbm3((p + vec3f(0.0, 0.0, e)) * 32.0) * 0.55 + blisterField((p + vec3f(0.0, 0.0, e)) * 22.0 + vec3f(8.1, 2.3, 6.7)).x * 0.45;
        grad = (vec3f(cx, cy, cz) - c0) / e * 0.0022 * (1.0 - cutFactor);
    }

    if (cutFactor > 0.15) {
        let fp = p * vec3f(24.0, 42.0, 28.0);
        let f0 = fbm3(fp);
        let fx = fbm3(fp + vec3f(e * 24.0, 0.0, 0.0));
        let fy = fbm3(fp + vec3f(0.0, e * 42.0, 0.0));
        let fz = fbm3(fp + vec3f(0.0, 0.0, e * 28.0));
        grad += (vec3f(fx, fy, fz) - f0) / e * 0.0009 * cutFactor;
    }

    grad -= n * dot(grad, n);
    out.n = safeNormalize(n - grad);
    return out;
}

fn calcSoftShadow(ro: vec3f, rd: vec3f, mint: f32, maxt: f32, k: f32) -> f32 {
    var res = 1.0;
    var t = mint;
    for (var i: i32 = 0; i < 64; i++) {
        let h = map(ro + rd * t);
        if (h < 0.0006) {
            return 0.0;
        }
        res = min(res, k * h / max(t, 0.001));
        t += clamp(h, 0.015, 0.20);
        if (t > maxt || res < 0.004) {
            break;
        }
    }
    return smoothstep(0.0, 1.0, clamp(res, 0.0, 1.0));
}

fn calcAO(pos: vec3f, nor: vec3f) -> f32 {
    var occ = 0.0;
    var sca = 1.0;
    for (var i: i32 = 0; i < 6; i++) {
        let h = 0.018 + 0.055 * f32(i) * f32(i) / 5.0;
        let d = map(pos + h * nor);
        occ += (h - d) * sca;
        sca *= 0.72;
    }
    return clamp(1.0 - 2.4 * occ, 0.08, 1.0);
}

fn calcSSS(pos: vec3f, ldir: vec3f) -> f32 {
    let d1 = map(pos + ldir * 0.055);
    let d2 = map(pos + ldir * 0.14);
    let t1 = clamp(1.0 + d1 / 0.055, 0.0, 1.0);
    let t2 = clamp(1.0 + d2 / 0.14, 0.0, 1.0);
    return clamp(t1 * 0.6 + t2 * 0.4, 0.0, 1.0);
}

fn getStudioLights(mode: i32) -> StudioLights {
    var L: StudioLights;
    if (mode == 1) {
        L.keyDir = safeNormalize(vec3f(-0.62, 0.76, 0.55));
        L.keyCol = vec3f(2.35);
        L.fillDir = safeNormalize(vec3f(0.78, 0.42, 0.46));
        L.fillCol = vec3f(0.85);
        L.rimDir = safeNormalize(vec3f(-0.35, 0.55, -0.82));
        L.rimCol = vec3f(1.55);
        L.envTint = vec3f(1.0);
        L.envGain = 0.72;
        L.shadowSharpness = 6.5;
    } else if (mode == 2) {
        L.keyDir = safeNormalize(vec3f(-0.92, 0.24, 0.31));
        L.keyCol = vec3f(3.10, 2.75, 2.35);
        L.fillDir = safeNormalize(vec3f(0.75, 0.48, 0.45));
        L.fillCol = vec3f(0.32, 0.36, 0.44);
        L.rimDir = safeNormalize(vec3f(0.45, 0.32, -0.84));
        L.rimCol = vec3f(1.25, 1.10, 0.92);
        L.envTint = vec3f(0.95, 0.93, 0.90);
        L.envGain = 0.46;
        L.shadowSharpness = 9.0;
    } else if (mode == 3) {
        L.keyDir = safeNormalize(vec3f(-0.22, 0.46, -0.86));
        L.keyCol = vec3f(3.40, 2.95, 2.40);
        L.fillDir = safeNormalize(vec3f(0.68, 0.52, 0.52));
        L.fillCol = vec3f(0.50, 0.55, 0.64);
        L.rimDir = safeNormalize(vec3f(0.72, 0.38, -0.58));
        L.rimCol = vec3f(2.15, 1.80, 1.42);
        L.envTint = vec3f(0.92, 0.90, 0.88);
        L.envGain = 0.50;
        L.shadowSharpness = 5.8;
    } else {
        L.keyDir = safeNormalize(vec3f(-0.56, 0.78, 0.52));
        L.keyCol = vec3f(2.65, 2.44, 2.15);
        L.fillDir = safeNormalize(vec3f(0.80, 0.38, 0.46));
        L.fillCol = vec3f(0.62, 0.70, 0.82);
        L.rimDir = safeNormalize(vec3f(-0.32, 0.52, -0.80));
        L.rimCol = vec3f(1.95, 1.65, 1.28);
        L.envTint = vec3f(1.0, 0.98, 0.95);
        L.envGain = 0.68;
        L.shadowSharpness = 6.0;
    }
    return L;
}

fn softbox(rd: vec3f, centerDir: vec3f, halfSize: vec2f, softness: f32) -> f32 {
    let up = select(vec3f(0.0, 1.0, 0.0), vec3f(1.0, 0.0, 0.0), abs(centerDir.y) > 0.9);
    let right = safeNormalize(cross(up, centerDir));
    let orthoUp = safeNormalize(cross(centerDir, right));
    let d = dot(rd, centerDir);
    if (d <= 0.05) {
        return 0.0;
    }
    let uv = vec2f(dot(rd, right), dot(rd, orthoUp)) / d;
    let q = abs(uv) - halfSize;
    let dist = length(max(q, vec2f(0.0))) + min(max(q.x, q.y), 0.0);
    return smoothstep(softness, -softness * 0.4, dist);
}

fn evalStudioEnv(rd: vec3f, L: StudioLights, roughness: f32, isBackground: bool) -> vec3f {
    let y = clamp(rd.y, -1.0, 1.0);

    var lowCol: vec3f;
    var midCol: vec3f;
    var topCol: vec3f;
    if (u.light_mode == 1) {
        lowCol = vec3f(0.11, 0.11, 0.11);
        midCol = vec3f(0.19, 0.19, 0.19);
        topCol = vec3f(0.27, 0.27, 0.27);
    } else if (u.light_mode == 2) {
        lowCol = vec3f(0.07, 0.065, 0.06);
        midCol = vec3f(0.13, 0.125, 0.12);
        topCol = vec3f(0.18, 0.175, 0.17);
    } else if (u.light_mode == 3) {
        lowCol = vec3f(0.08, 0.075, 0.07);
        midCol = vec3f(0.16, 0.15, 0.14);
        topCol = vec3f(0.24, 0.22, 0.20);
    } else {
        lowCol = vec3f(0.09, 0.082, 0.074);
        midCol = vec3f(0.17, 0.158, 0.145);
        topCol = vec3f(0.24, 0.228, 0.215);
    }

    var col = mix(lowCol, midCol, smoothstep(-0.15, 0.28, y));
    col = mix(col, topCol, smoothstep(0.25, 0.85, y));

    if (isBackground) {
        let backGlow = smoothstep(0.55, -0.35, length(vec2f(rd.x, rd.y) - vec2f(0.0, 0.12)));
        col *= (0.78 + 0.34 * backGlow);
        if (u.light_mode == 3) {
            let halo = safePow(max(dot(rd, safeNormalize(vec3f(-0.12, 0.16, -0.98))), 0.0), 6.0);
            col += vec3f(0.26, 0.21, 0.16) * halo;
        }
        return col;
    }

    let blur = mix(0.05, 0.42, roughness);

    let sbTop = softbox(rd, safeNormalize(vec3f(-0.22, 0.94, 0.24)), vec2f(0.55, 0.38), blur);
    let sbKey = softbox(rd, L.keyDir, vec2f(0.42, 0.34), blur);
    let sbRim = softbox(rd, L.rimDir, vec2f(0.58, 0.18), blur);
    let sbStrip = softbox(rd, safeNormalize(vec3f(0.58, 0.66, 0.48)), vec2f(0.14, 0.55), blur * 0.7);

    let negFlag1 = softbox(rd, safeNormalize(vec3f(0.92, 0.18, -0.34)), vec2f(0.32, 0.65), 0.15 + blur * 0.5);
    let negFlag2 = softbox(rd, safeNormalize(vec3f(-0.88, 0.16, -0.44)), vec2f(0.28, 0.55), 0.15 + blur * 0.5);

    col *= (1.0 - 0.68 * max(negFlag1, negFlag2));
    col += L.envTint * sbTop * 1.45 * (1.0 - 0.5 * roughness);
    col += L.keyCol * sbKey * 0.85;
    col += L.rimCol * sbRim * 0.90;
    col += L.fillCol * sbStrip * 1.15;

    return col * L.envGain;
}

fn D_GGX(NoH: f32, a: f32) -> f32 {
    let a2 = a * a;
    let d = (NoH * a2 - NoH) * NoH + 1.0;
    return a2 / (PI * max(d * d, 1e-6));
}

fn V_SmithGGX(NoV: f32, NoL: f32, a: f32) -> f32 {
    let a2 = a * a;
    let ggxV = NoL * safeSqrt(NoV * NoV * (1.0 - a2) + a2);
    let ggxL = NoV * safeSqrt(NoL * NoL * (1.0 - a2) + a2);
    return 0.5 / max(ggxV + ggxL, 1e-5);
}

fn F_Schlick(VoH: f32, f0: vec3f) -> vec3f {
    return f0 + (vec3f(1.0) - f0) * safePow(1.0 - VoH, 5.0);
}

fn shadeDirectLight(
    N: vec3f, V: vec3f, L: vec3f, lightCol: vec3f,
    albedo: vec3f, roughBase: f32, roughOil: f32, oilWeight: f32,
    sssCol: vec3f, sssAmt: f32, shadow: f32
) -> vec3f {
    let NoL = max(dot(N, L), 0.0);
    let NoV = max(dot(N, V), 1e-4);
    let H = safeNormalize(V + L);
    let NoH = max(dot(N, H), 0.0);
    let VoH = max(dot(V, H), 0.0);

    let wrapDiff = clamp((dot(N, L) + 0.18) / 1.18, 0.0, 1.0);
    let diff = (albedo / PI) * mix(NoL, wrapDiff, 0.25);

    let a1 = max(roughBase * roughBase, 0.015);
    let F1 = F_Schlick(VoH, vec3f(0.032));
    let D1 = D_GGX(NoH, a1);
    let V1 = V_SmithGGX(NoV, max(NoL, 1e-4), a1);
    let spec1 = D1 * V1 * F1 * NoL;

    let a2 = max(roughOil * roughOil, 0.004);
    let F2 = F_Schlick(VoH, vec3f(0.048));
    let D2 = D_GGX(NoH, a2);
    let V2 = V_SmithGGX(NoV, max(NoL, 1e-4), a2);
    let spec2 = D2 * V2 * F2 * NoL * oilWeight;

    let backH = safeNormalize(L + N * 0.42);
    let backScatter = safePow(clamp(dot(V, -backH), 0.0, 1.0), 3.0);
    let sss = sssCol * sssAmt * (0.28 + 0.95 * backScatter) * (0.35 + 0.65 * shadow);

    return (diff * (1.0 - 0.5 * F2 * oilWeight) + spec1 + spec2) * lightCol * shadow + sss * lightCol;
}

fn shadeSpecimen(p: vec3f, nGeo: vec3f, rd: vec3f, L: StudioLights) -> vec3f {
    let V = -rd;
    let fry = clamp(u.open, 0.0, 1.0);

    let cutD = cutawayPlane(p);
    let cutFace = smoothstep(-0.042, -0.006, cutD);

    let baseD = baseSpecimenSDF(p);
    let shellDepth = smoothstep(-0.025, -0.105, baseD);
    let interiorCore = cutFace * shellDepth;
    let batterWallRing = cutFace * (1.0 - shellDepth);

    let pert = perturbCrustNormal(p, nGeo, cutFace);
    let N = pert.n;
    let microCrevice = pert.microCrevice;
    let blisterPop = pert.blisterPop;
    let ridgePeak = pert.ridgePeak;

    let maillardNoise = fbm3(p * 4.5 + vec3f(2.1, 0.8, 5.4));
    let tipExposure = clamp(ridgePeak * 0.68 + (1.0 - microCrevice) * 0.45 + maillardNoise * 0.25, 0.0, 1.0);

    let paleCrevice = vec3f(0.76, 0.62, 0.36);
    let paleMid = vec3f(0.66, 0.47, 0.21);
    let paleTip = vec3f(0.46, 0.27, 0.10);

    let darkCrevice = vec3f(0.44, 0.22, 0.075);
    let darkMid = vec3f(0.28, 0.115, 0.032);
    let darkTip = vec3f(0.11, 0.038, 0.011);

    let cCrevice = mix(paleCrevice, darkCrevice, fry);
    let cMid = mix(paleMid, darkMid, fry);
    let cTip = mix(paleTip, darkTip, fry);

    var crustAlbedo = mix(cCrevice, cMid, smoothstep(0.20, 0.68, tipExposure));
    crustAlbedo = mix(crustAlbedo, cTip, smoothstep(0.62, 0.96, tipExposure));

    let burstInnerCol = mix(vec3f(0.72, 0.56, 0.31), vec3f(0.46, 0.25, 0.09), fry);
    crustAlbedo = mix(crustAlbedo, burstInnerCol * 0.72, blisterPop * 0.65);

    let starchSpeck = smoothstep(0.64, 0.88, vnoise(p * 46.0));
    crustAlbedo = mix(crustAlbedo, crustAlbedo * 1.18 + vec3f(0.05, 0.035, 0.015), starchSpeck * 0.35 * (1.0 - fry * 0.4));

    let pore = smoothstep(0.32, 0.68, vnoise(p * 52.0));
    var wallAlbedo = mix(vec3f(0.78, 0.67, 0.46), vec3f(0.62, 0.46, 0.24), fry * 0.75);
    wallAlbedo *= (0.76 + 0.28 * pore);

    let fiber = fbm3(p * vec3f(18.0, 38.0, 22.0));
    let flakeSeam = smoothstep(0.66, 0.86, ridgedFbm3(p * vec3f(10.0, 18.0, 14.0)));
    var tenderAlbedo = mix(vec3f(0.79, 0.73, 0.62), vec3f(0.87, 0.82, 0.72), fiber);
    tenderAlbedo = mix(tenderAlbedo, vec3f(0.70, 0.62, 0.50), flakeSeam * 0.38);

    var albedo = mix(crustAlbedo, wallAlbedo, batterWallRing);
    albedo = mix(albedo, tenderAlbedo, interiorCore);

    let oilPool = clamp(microCrevice * 0.85 + (1.0 - tipExposure) * 0.30, 0.0, 1.0);
    let oilFilm = mix(0.48, 0.95, oilPool) * (1.0 - blisterPop * 0.45);
    var oilWeight = mix(oilFilm * (0.85 + 0.25 * fry), 0.25, batterWallRing);
    oilWeight = mix(oilWeight, 0.52, interiorCore);

    var roughBase = mix(0.64, 0.56, fry);
    roughBase = mix(roughBase, 0.72, batterWallRing);
    roughBase = mix(roughBase, 0.42, interiorCore);

    var roughOil = mix(0.12, 0.065, oilPool);
    roughOil = mix(roughOil, 0.22, interiorCore);

    let sssThick = calcSSS(p, L.keyDir);
    let crustSSS = mix(vec3f(0.88, 0.52, 0.14), vec3f(0.62, 0.22, 0.04), fry);
    let tenderSSS = vec3f(0.86, 0.68, 0.52);
    let sssCol = mix(crustSSS, tenderSSS, interiorCore);
    var sssAmt = mix(0.18 + 0.28 * tipExposure, 0.34, interiorCore) * sssThick;
    if (u.light_mode == 3) {
        sssAmt *= 1.65;
    }

    var ao = calcAO(p, nGeo);
    let microAO = mix(1.0, 0.55 + 0.45 * (1.0 - microCrevice), 1.0 - cutFace);
    ao *= microAO * (1.0 - 0.35 * blisterPop);

    let shKey = calcSoftShadow(p + nGeo * 0.004, L.keyDir, 0.015, 3.2, L.shadowSharpness);
    let shRim = calcSoftShadow(p + nGeo * 0.004, L.rimDir, 0.02, 2.8, 4.5);

    var col = vec3f(0.0);
    col += shadeDirectLight(N, V, L.keyDir, L.keyCol, albedo, roughBase, roughOil, oilWeight, sssCol, sssAmt, shKey);
    col += shadeDirectLight(N, V, L.fillDir, L.fillCol, albedo, roughBase, roughOil, oilWeight, sssCol, sssAmt * 0.35, 0.55 + 0.45 * ao);
    col += shadeDirectLight(N, V, L.rimDir, L.rimCol, albedo, roughBase, roughOil, oilWeight, sssCol, sssAmt * 0.90, shRim);

    let R = reflect(-V, N);
    let NoV = max(dot(N, V), 0.0);
    let Fenv = F_Schlick(NoV, vec3f(0.045));

    let envDiff = evalStudioEnv(N, L, 0.92, false);
    let envSpecBase = evalStudioEnv(R, L, roughBase, false);
    let envSpecOil = evalStudioEnv(R, L, roughOil, false);

    col += albedo * envDiff * ao * 0.52;
    col += envSpecBase * Fenv * ao * 0.35;
    col += envSpecOil * Fenv * oilWeight * (0.38 + 0.62 * ao) * 0.85;

    return col;
}

fn shadeBench(p: vec3f, rd: vec3f, L: StudioLights) -> vec3f {
    let V = -rd;

    let g1 = fbm3(vec3f(p.x * 3.2, 0.0, p.z * 3.2));
    let g2 = vnoise(vec3f(p.x * 26.0, 1.3, p.z * 26.0));
    let grain = g1 * 0.65 + g2 * 0.35;

    let e = 0.006;
    let gx = vnoise(vec3f((p.x + e) * 26.0, 1.3, p.z * 26.0)) - g2;
    let gz = vnoise(vec3f(p.x * 26.0, 1.3, (p.z + e) * 26.0)) - g2;
    let N = safeNormalize(vec3f(-gx * 0.08, 1.0, -gz * 0.08));

    var baseCol: vec3f;
    if (u.light_mode == 1) {
        baseCol = mix(vec3f(0.125), vec3f(0.165), grain);
    } else {
        baseCol = mix(vec3f(0.105, 0.098, 0.092), vec3f(0.148, 0.138, 0.128), grain);
    }

    let dist = length(vec2f(p.x, p.z));
    let rough = mix(0.38, 0.50, grain);

    let ao = calcAO(p, vec3f(0.0, 1.0, 0.0));
    let benchK = L.shadowSharpness * 0.58;
    let shKey = calcSoftShadow(p + vec3f(0.0, 0.012, 0.0), L.keyDir, 0.024, 6.5, benchK);
    let shRim = calcSoftShadow(p + vec3f(0.0, 0.012, 0.0), L.rimDir, 0.024, 6.0, 3.2);

    let dBase = smax(baseSpecimenSDF(p + vec3f(0.0, 0.02, 0.0)), cutawayPlane(p), 0.06);
    let contactAO = smoothstep(-0.06, 0.52, dBase);
    let combinedAO = mix(ao, contactAO, 0.55) * (0.34 + 0.66 * contactAO);

    var col = vec3f(0.0);
    col += shadeDirectLight(N, V, L.keyDir, L.keyCol, baseCol, rough, 0.18, 0.14, vec3f(0.0), 0.0, shKey);
    col += shadeDirectLight(N, V, L.fillDir, L.fillCol, baseCol, rough, 0.18, 0.10, vec3f(0.0), 0.0, 0.45 + 0.55 * combinedAO);
    col += shadeDirectLight(N, V, L.rimDir, L.rimCol, baseCol, rough, 0.18, 0.14, vec3f(0.0), 0.0, shRim);

    let R = reflect(-V, N);
    let NoV = max(dot(N, V), 0.0);
    let F = F_Schlick(NoV, vec3f(0.038));

    let envDiff = evalStudioEnv(N, L, 0.9, false);
    let envSpec = evalStudioEnv(R, L, rough, false);
    col += baseCol * envDiff * combinedAO * 0.50;
    col += envSpec * F * (0.35 + 0.65 * combinedAO) * 0.65;

    let bounceMask = smoothstep(0.75, 0.02, dBase) * (1.0 - smoothstep(-0.02, 0.08, -dBase));
    var bounceCol = mix(vec3f(0.26, 0.16, 0.06), vec3f(0.18, 0.08, 0.02), clamp(u.open, 0.0, 1.0));
    if (u.light_mode == 1) {
        bounceCol = vec3f(0.10);
    }
    col += bounceCol * bounceMask * 0.16 * (0.4 + 0.6 * shKey);

    let fog = smoothstep(3.2, 11.5, dist);
    let bg = evalStudioEnv(rd, L, 0.5, true);
    return mix(col, bg, fog);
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
    let res = max(u.res, vec2f(1.0));
    let fc = vec2f(frag_coord.x, res.y - frag_coord.y);
    let uv = (fc - 0.5 * res) / res.y;

    let sway = sin(u.time * 0.35) * 0.14;

    var ro: vec3f;
    var ta: vec3f;
    var focal: f32;
    if (u.cam_mode == 1) {
        ta = vec3f(-0.14, 0.42, 0.20);
        var off = vec3f(0.08, 0.54, 1.02);
        off = rot2xz(off, sway * 0.55);
        ro = ta + off;
        focal = 2.45;
    } else {
        ta = vec3f(0.06, 0.27, 0.04);
        var off = vec3f(1.18, 0.98, 2.22);
        off = rot2xz(off, sway);
        ro = ta + off;
        focal = 1.92;
    }

    let ww = safeNormalize(ta - ro);
    let uu = safeNormalize(cross(ww, vec3f(0.0, 1.0, 0.0)));
    let vv = safeNormalize(cross(uu, ww));
    let rd = safeNormalize(uv.x * uu + uv.y * vv + focal * ww);

    let L = getStudioLights(u.light_mode);

    var t = 0.0;
    var hit = false;
    for (var i: i32 = 0; i < 150; i++) {
        let p = ro + rd * t;
        let d = map(p);
        if (d < SURF_EPS * (1.0 + t * 0.35)) {
            hit = true;
            break;
        }
        t += d;
        if (t > MAX_DIST) {
            break;
        }
    }

    var col: vec3f;
    if (!hit) {
        col = evalStudioEnv(rd, L, 0.5, true);
    } else {
        let p = ro + rd * t;
        let dBench = p.y;
        let dFood = min(specimenSDF(p), crumbsSDF(p));

        if (dBench < dFood) {
            col = shadeBench(p, rd, L);
        } else {
            let eps = mix(0.0012, 0.0022, clamp(t * 0.25, 0.0, 1.0));
            let nGeo = calcNormal(p, eps);
            col = shadeSpecimen(p, nGeo, rd, L);
        }
    }

    if (u.light_mode == 1) {
        let lum = dot(col, vec3f(0.2126, 0.7152, 0.0722));
        col = vec3f(lum);
    }

    let q = vec2f(frag_coord.x, frag_coord.y) / res;
    let vig = 0.86 + 0.14 * safePow(16.0 * q.x * q.y * (1.0 - q.x) * (1.0 - q.y), 0.18);
    col *= vig;

    col *= 1.02;
    col = acesToneMap(col);

    col = mix(vec3f(0.0045), vec3f(0.88), col);

    col = vec3f(
        safePow(col.r, 1.0 / 2.2),
        safePow(col.g, 1.0 / 2.2),
        safePow(col.b, 1.0 / 2.2)
    );

    return vec4f(col, 1.0);
}
