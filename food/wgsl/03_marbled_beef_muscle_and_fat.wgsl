// 03_marbled_beef_muscle_and_fat.wgsl
// Marbled Wagyu ribeye cut, muscle fascicles, fat cap and branching marbling.
// Faithful port of food/lib/03_marbled_beef_muscle_and_fat.glsl.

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

struct TissueSample {
    fatMask: f32,
    fatCapMask: f32,
    marblingVein: f32,
    fibreRidge: f32,
    fascicleId: f32,
    septumCrevice: f32,
    wetness: f32,
    fibreTangent: vec3f,
};
struct LightRig {
    keyDir: vec3f,
    keyCol: vec3f,
    fillDir: vec3f,
    fillCol: vec3f,
    rimDir: vec3f,
    rimCol: vec3f,
    envScale: f32,
};
struct Camera {
    ro: vec3f,
    ta: vec3f,
    fov: f32,
};

fn safeSqrt(x: f32) -> f32 { return sqrt(max(x, 0.0)); }
fn safePow(x: f32, y: f32) -> f32 { return pow(max(x, 1e-6), y); }
fn safePow3(x: vec3f, y: vec3f) -> vec3f { return pow(max(x, vec3f(1e-6)), y); }

fn safeNorm(v: vec3f) -> vec3f {
    let l2 = dot(v, v);
    if (l2 > 1e-12) {
        return v * inverseSqrt(l2);
    }
    return vec3f(0.0, 1.0, 0.0);
}

fn safeNorm2(v: vec2f) -> vec2f {
    let l2 = dot(v, v);
    if (l2 > 1e-12) {
        return v * inverseSqrt(l2);
    }
    return vec2f(1.0, 0.0);
}

fn rot2(a: f32) -> mat2x2f {
    let c = cos(a);
    let s = sin(a);
    return mat2x2f(c, -s, s, c);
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
    let nxy0 = mix(nx00, nx10, uu.y);
    let nxy1 = mix(nx01, nx11, uu.y);
    return mix(nxy0, nxy1, uu.z);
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

fn fbm3(p0: vec3f) -> f32 {
    var p = p0;
    var v = 0.0;
    var a = 0.5;
    for (var i: i32 = 0; i < 3; i++) {
        v += a * vnoise3(p);
        p = p * 2.05 + vec3f(13.7, 29.3, 47.1);
        a *= 0.5;
    }
    return v;
}

fn voronoiEdge(x: vec2f) -> vec2f {
    let n = floor(x);
    let f = fract(x);

    var mg = vec2f(0.0);
    var mr = vec2f(0.0);
    var md = 8.0;
    var id = 0.0;

    for (var j: i32 = -1; j <= 1; j++) {
        for (var i: i32 = -1; i <= 1; i++) {
            let g = vec2f(f32(i), f32(j));
            let o = hash22(n + g);
            let r = g + o - f;
            let d = dot(r, r);
            if (d < md) {
                md = d;
                mr = r;
                mg = g;
                id = o.x;
            }
        }
    }

    md = 8.0;
    for (var j: i32 = -1; j <= 1; j++) {
        for (var i: i32 = -1; i <= 1; i++) {
            let g = mg + vec2f(f32(i), f32(j));
            let o = hash22(n + g);
            let r = g + o - f;
            let diff = r - mr;
            if (dot(diff, diff) > 1e-5) {
                let d = dot(0.5 * (mr + r), safeNorm2(diff));
                md = min(md, d);
            }
        }
    }
    return vec2f(md, id);
}

fn sdEllipseApprox(p: vec2f, ab: vec2f) -> f32 {
    let q = p / max(ab, vec2f(1e-4));
    let k0 = length(q);
    let k1 = length(q / max(ab, vec2f(1e-4)));
    if (k0 < 1e-5) {
        return -min(ab.x, ab.y);
    }
    return k0 * (k0 - 1.0) / max(k1, 1e-5);
}

fn steakContour2D(xz: vec2f) -> f32 {
    let w1 = sin(xz.x * 3.1 + 0.4) * 0.035 + cos(xz.y * 4.2 - 0.5) * 0.024;
    let w2 = (vnoise2(xz * 3.4 + vec2f(4.2, 1.7)) - 0.5) * 0.045;
    let p = xz + vec2f(w2 * 0.65, w1);

    let p1 = rot2(-0.12) * (p - vec2f(-0.08, 0.07));
    let dEye = sdEllipseApprox(p1, vec2f(0.58, 0.37));

    let p2 = rot2(0.24) * (p - vec2f(-0.18, -0.24));
    let dCap = sdEllipseApprox(p2, vec2f(0.52, 0.22));

    let p3 = rot2(0.18) * (p - vec2f(0.46, 0.05));
    let dTail = sdEllipseApprox(p3, vec2f(0.32, 0.23));

    var d = smin(dEye, dCap, 0.14);
    d = smin(d, dTail, 0.16);
    return d;
}

fn intermuscularSeamDist(xz: vec2f) -> f32 {
    let arcY = -0.12 - 0.16 * (xz.x + 0.15) * (xz.x + 0.15)
        + 0.04 * sin(xz.x * 5.2 + 0.7)
        + (vnoise2(xz * 4.5 + vec2f(2.1, 8.3)) - 0.5) * 0.045;
    return xz.y - arcY;
}

fn muscleFibreCoords(p: vec3f, seamSigned: f32) -> vec2f {
    let q = vec2f(p.x + p.y * 0.38, p.z - p.y * 0.22);

    let swirl = 0.22 * sin(q.x * 2.4 + q.y * 1.9);
    let regionMix = smoothstep(-0.04, 0.04, seamSigned);

    let eyeUV = rot2(0.42 + swirl * 0.45) * q;
    let capUV = rot2(-0.48 - swirl * 0.55) * q;

    var uv = mix(capUV, eyeUV, regionMix);
    uv.y += 0.032 * sin(uv.x * 9.5 + vnoise2(q * 6.0) * 2.2);
    return uv;
}

fn mapSteak(p: vec3f) -> f32 {
    let d2 = steakContour2D(vec2f(p.x, p.z));

    let cc = vec2f(p.x, p.z) - vec2f(-0.05, 0.02);
    let crown = 0.024 * exp(-dot(cc, cc) * 2.8);
    let wave = (vnoise2(vec2f(p.x, p.z) * 2.8 + vec2f(9.1, 3.4)) - 0.5) * 0.018;
    let capArc = smoothstep(0.12, -0.22, p.z - 0.22 * p.x);
    let capPlump = 0.012 * smoothstep(-0.20, 0.0, d2) * capArc;
    let topY = 0.435 + crown + wave + capPlump;

    let halfH = 0.5 * topY;
    let dy = abs(p.y - halfH) - halfH;

    let bevel = mix(0.024, 0.040, smoothstep(0.08, 0.36, p.y));
    let w = vec2f(d2 + bevel, dy + bevel);
    var dBase = min(max(w.x, w.y), 0.0) + length(max(w, vec2f(0.0))) - bevel;

    if (dBase < 0.045) {
        let reliefFade = smoothstep(0.045, 0.012, dBase);
        let seam = intermuscularSeamDist(vec2f(p.x, p.z));
        let topMask = smoothstep(0.18, 0.38, p.y);

        let seamCrease = exp(-(seam * seam) / 0.0022) * smoothstep(0.02, -0.10, d2);
        dBase += 0.0060 * seamCrease * topMask * reliefFade;

        let fuv = muscleFibreCoords(p, seam);
        let fatCapRegion = smoothstep(-0.14, -0.02, d2) * capArc;

        let bundleWave = sin(fuv.y * 58.0 + 1.8 * vnoise2(fuv * vec2f(5.0, 22.0)));
        let fineGroove = sin(fuv.y * 165.0 + 3.0 * vnoise2(fuv * vec2f(12.0, 40.0)));
        let muscleRelief = (0.0024 * bundleWave + 0.0010 * fineGroove) * (1.0 - 0.75 * fatCapRegion);

        let fatDimple = (vnoise3(p * 18.0) - 0.5) * 0.0032 * fatCapRegion;

        let veinWarp = vnoise2(fuv * vec2f(4.5, 9.0));
        let veinBump = abs(sin(fuv.y * 28.0 + veinWarp * 4.5));
        let veinRelief = 0.0013 * smoothstep(0.82, 0.98, veinBump) * (0.35 + 0.65 * clamp(u.open, 0.0, 1.0));

        let contactGuard = smoothstep(0.015, 0.09, p.y);
        dBase -= (muscleRelief + fatDimple + veinRelief) * contactGuard * (0.45 + 0.55 * topMask) * reliefFade;
    }

    dBase = max(dBase, -p.y);
    return dBase;
}

fn map(p: vec3f) -> f32 {
    let dBench = p.y;
    let dSteak = mapSteak(p);
    return min(dBench, dSteak);
}

fn calcNormalSteak(p: vec3f) -> vec3f {
    let k = vec2f(1.0, -1.0);
    let e = 0.0011;
    return safeNorm(
        vec3f(k.x, k.y, k.y) * mapSteak(p + vec3f(k.x, k.y, k.y) * e) +
        vec3f(k.y, k.y, k.x) * mapSteak(p + vec3f(k.y, k.y, k.x) * e) +
        vec3f(k.y, k.x, k.y) * mapSteak(p + vec3f(k.y, k.x, k.y) * e) +
        vec3f(k.x, k.x, k.x) * mapSteak(p + vec3f(k.x, k.x, k.x) * e)
    );
}

fn raymarch(ro: vec3f, rd: vec3f) -> vec2f {
    var t = 0.0;
    let tMax = 14.0;
    var hitMat = 0.0;

    let tBench = select(tMax, -ro.y / rd.y, rd.y < -1e-4);

    for (var i: i32 = 0; i < 112; i++) {
        let p = ro + rd * t;
        let dS = mapSteak(p);
        let dB = p.y;
        let d = min(dS, dB);

        if (d < 0.00055 * (1.0 + 0.15 * t)) {
            hitMat = select(1.0, 2.0, dS <= dB + 0.0008);
            return vec2f(t, hitMat);
        }
        t += d * 0.88;
        if (t > tMax || t > tBench + 0.02) {
            break;
        }
    }

    if (tBench > 0.0 && tBench < tMax) {
        return vec2f(tBench, 1.0);
    }
    return vec2f(tMax, 0.0);
}

fn calcSoftShadow(ro: vec3f, rd: vec3f, mint: f32, maxt: f32, k: f32) -> f32 {
    var res = 1.0;
    var t = mint;
    var ph = 1e10;
    for (var i: i32 = 0; i < 48; i++) {
        let h = mapSteak(ro + rd * t);
        if (h < 0.0005) {
            return 0.0;
        }
        let y = (h * h) / max(2.0 * ph, 1e-6);
        let d = safeSqrt(h * h - y * y);
        res = min(res, k * d / max(0.002, t - y));
        ph = h;
        t += clamp(h, 0.010, 0.24);
        if (t > maxt) {
            break;
        }
    }
    return smoothstep(0.0, 1.0, clamp(res, 0.0, 1.0));
}

fn calcAO(p: vec3f, n: vec3f) -> f32 {
    var occ = 0.0;
    var sca = 1.0;
    for (var i: i32 = 1; i <= 5; i++) {
        let h = 0.015 + 0.042 * f32(i);
        let d = map(p + h * n);
        occ += (h - d) * sca;
        sca *= 0.72;
    }
    return clamp(1.0 - 2.35 * occ, 0.12, 1.0);
}

fn evalTissue(p: vec3f, n: vec3f) -> TissueSample {
    var ts: TissueSample;
    let grade = clamp(u.open, 0.0, 1.0);

    let d2 = steakContour2D(vec2f(p.x, p.z));
    let seam = intermuscularSeamDist(vec2f(p.x, p.z));

    let capNoise = (fbm2(vec2f(p.x, p.z) * 4.8 + vec2f(3.1, 7.4)) - 0.5) * 0.055;
    let capArc = smoothstep(0.08, -0.24, p.z - 0.24 * p.x);
    let capThickness = mix(0.0, 0.165, capArc) * mix(0.85, 1.12, grade);
    let outerCap = smoothstep(-capThickness - 0.022, -capThickness + 0.020, d2 + capNoise)
        * smoothstep(0.06, 0.36, capArc);

    let kernelPos = vec2f(p.x, p.z) - vec2f(0.04, -0.14);
    let kernelDist = length(kernelPos * vec2f(1.15, 1.85)) + capNoise * 0.65;
    let fatKernel = smoothstep(0.115 + 0.035 * grade, 0.035, kernelDist);

    let seamWidth = mix(0.016, 0.032, grade) + 0.012 * vnoise2(vec2f(p.x, p.z) * 7.0);
    let seamMask = smoothstep(seamWidth + 0.018, seamWidth * 0.25, abs(seam))
        * smoothstep(0.38, 0.08, p.x);

    let macroFat = clamp(max(outerCap, max(fatKernel, seamMask * 0.92)), 0.0, 1.0);

    let fuv = muscleFibreCoords(p, seam);
    let regionMix = smoothstep(-0.04, 0.04, seam);
    let flowAngle = mix(-0.48, 0.42, regionMix);
    ts.fibreTangent = safeNorm(vec3f(cos(flowAngle), 0.18, sin(flowAngle)));

    let warp = vec2f(
        fbm2(fuv * 3.8 + vec2f(1.3, 5.7)) - 0.5,
        fbm2(fuv * 3.8 + vec2f(8.9, 2.4)) - 0.5
    );
    let wuv = fuv + warp * 0.16;

    let fascicleCell = voronoiEdge(wuv * vec2f(3.6, 13.5));
    let perimysiumEdge = fascicleCell.x;
    ts.fascicleId = fascicleCell.y;

    let striation1 = 0.5 + 0.5 * sin(wuv.y * 150.0 + 3.2 * vnoise2(wuv * vec2f(10.0, 35.0)));
    let striation2 = 0.5 + 0.5 * sin(wuv.y * 290.0 + 2.4 * vnoise2(wuv * vec2f(18.0, 62.0)));
    let bundleCross = smoothstep(0.0, 0.18, perimysiumEdge);
    ts.fibreRidge = mix(0.25, 1.0, bundleCross) * (0.62 * striation1 + 0.38 * striation2);
    ts.septumCrevice = 1.0 - smoothstep(0.0, 0.14, perimysiumEdge);

    let vPrimary = voronoiEdge(wuv * vec2f(2.6, 5.2) + warp * 0.45);
    let w1 = mix(0.024, 0.088, grade);
    var vein1 = 1.0 - smoothstep(w1 * 0.25, w1, vPrimary.x);
    let branchMod1 = smoothstep(0.28 - 0.18 * grade, 0.72 - 0.15 * grade,
        fbm2(wuv * 4.2 + vec2f(5.1, 1.9)));
    vein1 *= mix(0.35, 1.0, branchMod1);

    let vSecondary = voronoiEdge(wuv * vec2f(5.8, 11.8) + warp * 0.72 + vec2f(3.7, 9.1));
    let w2 = mix(0.010, 0.085, safePow(grade, 0.85));
    var vein2 = (1.0 - smoothstep(w2 * 0.2, w2, vSecondary.x))
        * smoothstep(0.05, 0.45, grade);
    let branchMod2 = smoothstep(0.36 - 0.24 * grade, 0.78 - 0.22 * grade,
        fbm2(wuv * 8.5 + vec2f(11.3, 4.7)));
    vein2 *= mix(0.2, 1.0, branchMod2);

    let vSashi = voronoiEdge(wuv * vec2f(12.5, 22.0) + warp * 1.05 + vec2f(17.2, 6.4));
    let w3 = mix(0.004, 0.082, smoothstep(0.28, 1.0, grade));
    var vein3 = (1.0 - smoothstep(w3 * 0.15, w3, vSashi.x))
        * smoothstep(0.25, 0.92, grade);
    let sashiLace = smoothstep(0.32, 0.72, vnoise2(wuv * 16.0 + vec2f(2.8, 14.1)));
    vein3 *= sashiLace;

    let seamBoost = 0.22 * exp(-(seam * seam) / 0.018);
    let intraMarbling0 = clamp(max(vein1, max(vein2 * 0.94, vein3 * 0.86)) + seamBoost * vein1, 0.0, 1.0);

    let sideFade = mix(0.88, 1.0, smoothstep(0.2, 0.8, abs(n.y)));
    let intraMarbling = intraMarbling0 * sideFade;

    ts.fatCapMask = macroFat;
    ts.marblingVein = intraMarbling * (1.0 - macroFat);
    ts.fatMask = clamp(max(macroFat, intraMarbling), 0.0, 1.0);

    let moistNoise = fbm2(vec2f(p.x, p.z) * 12.0 + vec2f(6.4, 2.1));
    ts.wetness = clamp(
        0.58 + 0.24 * smoothstep(0.15, 0.85, n.y)
        + 0.18 * ts.septumCrevice
        + 0.12 * (moistNoise - 0.5)
        - 0.18 * ts.fatCapMask,
        0.25, 1.0
    );
    return ts;
}

fn perturbSteakNormal(p: vec3f, n: vec3f, ts: TissueSample) -> vec3f {
    let e = 0.0022;
    let seam = intermuscularSeamDist(vec2f(p.x, p.z));
    let fuv0 = muscleFibreCoords(p, seam);
    let fuvX = muscleFibreCoords(p + vec3f(e, 0.0, 0.0), seam);
    let fuvZ = muscleFibreCoords(p + vec3f(0.0, 0.0, e), seam);

    let h0 = 0.0022 * sin(fuv0.y * 160.0 + 2.8 * vnoise2(fuv0 * vec2f(10.0, 34.0))) * (1.0 - ts.fatMask * 0.78)
        + 0.0012 * sin(fuv0.y * 310.0 + 1.8 * vnoise2(fuv0 * vec2f(18.0, 58.0))) * (1.0 - ts.fatMask * 0.85)
        + 0.0014 * (vnoise3(p * 32.0) - 0.5) * ts.fatMask
        + 0.0016 * ts.marblingVein;
    let hx = 0.0022 * sin(fuvX.y * 160.0 + 2.8 * vnoise2(fuvX * vec2f(10.0, 34.0))) * (1.0 - ts.fatMask * 0.78)
        + 0.0012 * sin(fuvX.y * 310.0 + 1.8 * vnoise2(fuvX * vec2f(18.0, 58.0))) * (1.0 - ts.fatMask * 0.85)
        + 0.0014 * (vnoise3((p + vec3f(e, 0.0, 0.0)) * 32.0) - 0.5) * ts.fatMask
        + 0.0016 * ts.marblingVein;
    let hz = 0.0022 * sin(fuvZ.y * 160.0 + 2.8 * vnoise2(fuvZ * vec2f(10.0, 34.0))) * (1.0 - ts.fatMask * 0.78)
        + 0.0012 * sin(fuvZ.y * 310.0 + 1.8 * vnoise2(fuvZ * vec2f(18.0, 58.0))) * (1.0 - ts.fatMask * 0.85)
        + 0.0014 * (vnoise3((p + vec3f(0.0, 0.0, e)) * 32.0) - 0.5) * ts.fatMask
        + 0.0016 * ts.marblingVein;

    var grad = vec3f((hx - h0) / e, 0.0, (hz - h0) / e);
    grad -= n * dot(grad, n);
    return safeNorm(n - grad * 0.55);
}

fn sampleStudioEnv(rd0: vec3f, lightMode: i32) -> vec3f {
    let d = safeNorm(rd0);
    let up = clamp(d.y, -1.0, 1.0);

    var skyLow = vec3f(0.075, 0.078, 0.085);
    var skyMid = vec3f(0.145, 0.148, 0.158);
    var skyHigh = vec3f(0.21, 0.215, 0.23);

    if (lightMode == 1) {
        skyLow = vec3f(0.11);
        skyMid = vec3f(0.19);
        skyHigh = vec3f(0.25);
    } else if (lightMode == 2) {
        skyLow = vec3f(0.055, 0.058, 0.064);
        skyMid = vec3f(0.095, 0.098, 0.108);
        skyHigh = vec3f(0.135, 0.138, 0.148);
    } else if (lightMode == 3) {
        skyLow = vec3f(0.048, 0.046, 0.052);
        skyMid = vec3f(0.082, 0.078, 0.088);
        skyHigh = vec3f(0.12, 0.115, 0.128);
    }

    var env = mix(skyLow, skyMid, smoothstep(-0.15, 0.25, up));
    env = mix(env, skyHigh, smoothstep(0.25, 0.85, up));

    let ohBox = smoothstep(0.62, 0.92, d.y) * smoothstep(0.65, 0.15, abs(d.x)) * smoothstep(0.65, 0.15, abs(d.z));
    let keyDir = safeNorm(vec3f(-0.62, 0.62, 0.48));
    let keyBox = smoothstep(0.76, 0.95, dot(d, keyDir));
    let rimDir = safeNorm(vec3f(0.45, 0.48, -0.75));
    let rimBox = smoothstep(0.78, 0.96, dot(d, rimDir));
    let negDir1 = safeNorm(vec3f(0.82, 0.25, 0.50));
    let negFlag1 = smoothstep(0.72, 0.90, dot(d, negDir1));
    let negDir2 = safeNorm(vec3f(-0.88, 0.20, -0.42));
    let negFlag2 = smoothstep(0.74, 0.91, dot(d, negDir2));

    if (lightMode == 0) {
        env += vec3f(1.15, 1.12, 1.08) * ohBox * 1.15;
        env += vec3f(1.45, 1.38, 1.28) * keyBox * 1.55;
        env += vec3f(1.15, 1.22, 1.35) * rimBox * 1.10;
        env *= (1.0 - 0.58 * negFlag1) * (1.0 - 0.45 * negFlag2);
    } else if (lightMode == 1) {
        env += vec3f(1.25) * ohBox * 1.20;
        env += vec3f(1.35) * keyBox * 1.35;
        env += vec3f(1.05) * rimBox * 0.90;
        env *= (1.0 - 0.42 * negFlag1);
    } else if (lightMode == 2) {
        let rakeDir = safeNorm(vec3f(-0.90, 0.28, 0.32));
        let rakeBox = smoothstep(0.80, 0.96, dot(d, rakeDir));
        env += vec3f(1.65, 1.52, 1.38) * rakeBox * 1.85;
        env += vec3f(0.75, 0.80, 0.88) * ohBox * 0.55;
        env *= (1.0 - 0.65 * negFlag1);
    } else {
        let backDir = safeNorm(vec3f(-0.18, 0.42, -0.89));
        let backBox = smoothstep(0.74, 0.95, dot(d, backDir));
        env += vec3f(1.85, 1.62, 1.38) * backBox * 2.15;
        env += vec3f(0.95, 1.00, 1.12) * rimBox * 1.10;
        env += vec3f(0.65, 0.68, 0.74) * ohBox * 0.45;
        env *= (1.0 - 0.55 * negFlag1);
    }

    if (d.y < 0.0) {
        env = mix(env, vec3f(0.06, 0.062, 0.068), smoothstep(0.0, -0.35, d.y));
    }
    return env;
}

fn D_GGX(NoH: f32, a: f32) -> f32 {
    let a2 = a * a;
    let d = (NoH * NoH) * (a2 - 1.0) + 1.0;
    return a2 / max(PI * d * d, 1e-5);
}

fn G_Smith(NoV: f32, NoL: f32, r: f32) -> f32 {
    var k = (r + 1.0);
    k = (k * k) * 0.125;
    let gv = NoV / max(NoV * (1.0 - k) + k, 1e-5);
    let gl = NoL / max(NoL * (1.0 - k) + k, 1e-5);
    return gv * gl;
}

fn F_Schlick(cosTheta: f32, F0: vec3f) -> vec3f {
    let f = safePow(clamp(1.0 - cosTheta, 0.0, 1.0), 5.0);
    return F0 + (vec3f(1.0) - F0) * f;
}

fn getLightRig(mode: i32) -> LightRig {
    var lr: LightRig;
    if (mode == 1) {
        lr.keyDir = safeNorm(vec3f(-0.55, 0.70, 0.46));
        lr.keyCol = vec3f(2.35);
        lr.fillDir = safeNorm(vec3f(0.72, 0.52, 0.45));
        lr.fillCol = vec3f(0.85);
        lr.rimDir = safeNorm(vec3f(0.28, 0.55, -0.78));
        lr.rimCol = vec3f(1.10);
        lr.envScale = 0.85;
    } else if (mode == 2) {
        lr.keyDir = safeNorm(vec3f(-0.91, 0.27, 0.30));
        lr.keyCol = vec3f(3.15, 2.92, 2.65);
        lr.fillDir = safeNorm(vec3f(0.65, 0.62, 0.44));
        lr.fillCol = vec3f(0.42, 0.46, 0.54);
        lr.rimDir = safeNorm(vec3f(0.42, 0.36, -0.83));
        lr.rimCol = vec3f(1.45, 1.48, 1.58);
        lr.envScale = 0.62;
    } else if (mode == 3) {
        lr.keyDir = safeNorm(vec3f(-0.22, 0.44, -0.87));
        lr.keyCol = vec3f(3.45, 2.95, 2.48);
        lr.fillDir = safeNorm(vec3f(-0.48, 0.58, 0.65));
        lr.fillCol = vec3f(0.62, 0.64, 0.72);
        lr.rimDir = safeNorm(vec3f(0.62, 0.46, -0.63));
        lr.rimCol = vec3f(1.75, 1.65, 1.55);
        lr.envScale = 0.58;
    } else {
        lr.keyDir = safeNorm(vec3f(-0.56, 0.68, 0.47));
        lr.keyCol = vec3f(2.65, 2.52, 2.36);
        lr.fillDir = safeNorm(vec3f(0.74, 0.48, 0.46));
        lr.fillCol = vec3f(0.72, 0.77, 0.86);
        lr.rimDir = safeNorm(vec3f(0.32, 0.52, -0.79));
        lr.rimCol = vec3f(1.55, 1.58, 1.68);
        lr.envScale = 0.82;
    }
    return lr;
}

fn estimateSubsurface(p: vec3f, n: vec3f, lDir: vec3f) -> f32 {
    let s1 = clamp(mapSteak(p + lDir * 0.055) / 0.055, 0.0, 1.0);
    let s2 = clamp(mapSteak(p + lDir * 0.145) / 0.145, 0.0, 1.0);
    let s3 = clamp(mapSteak(p + (lDir - n * 0.35) * 0.11) / 0.11, 0.0, 1.0);
    return clamp(0.45 * s1 + 0.35 * s2 + 0.20 * s3, 0.0, 1.0);
}

fn shadeSteak(p: vec3f, v: vec3f, nGeom: vec3f, lr: LightRig) -> vec3f {
    let ts = evalTissue(p, nGeom);
    var n = perturbSteakNormal(p, nGeom, ts);

    if (dot(n, v) < 0.02) {
        n = safeNorm(mix(n, nGeom, 0.55));
    }

    let ao = calcAO(p, nGeom);

    let muscleCore = vec3f(0.175, 0.011, 0.010);
    let muscleBright = vec3f(0.315, 0.026, 0.020);
    let muscleDeep = vec3f(0.082, 0.006, 0.006);

    var muscleCol = mix(muscleCore, muscleBright, 0.30 + 0.48 * ts.fibreRidge + 0.22 * ts.fascicleId);
    muscleCol = mix(muscleCol, muscleDeep, 0.52 * ts.septumCrevice);
    muscleCol += vec3f(0.018, 0.007, 0.007) * smoothstep(0.58, 0.96, ts.septumCrevice) * (1.0 - ts.fatMask);

    let fatWarmth = fbm2(vec2f(p.x, p.z) * 7.5 + vec2f(4.1, 8.2));
    let fatIvory = mix(vec3f(0.84, 0.78, 0.68), vec3f(0.93, 0.89, 0.80), fatWarmth);
    let veinCol = mix(vec3f(0.58, 0.26, 0.22), fatIvory, smoothstep(0.10, 0.58, ts.marblingVein));
    let fatCol = mix(veinCol, fatIvory, ts.fatCapMask);

    var albedo = mix(muscleCol, fatCol, ts.fatMask);

    let baseRough = mix(
        mix(0.30, 0.45, ts.septumCrevice),
        mix(0.26, 0.36, fatWarmth),
        ts.fatMask
    );
    let coatRough = mix(0.135, 0.072, ts.wetness);
    let coatWeight = mix(0.62, 0.38, ts.fatCapMask) * ts.wetness;

    let F0Base = mix(vec3f(0.025), vec3f(0.030), ts.fatMask);
    let F0Coat = vec3f(0.022);

    var sssTint = mix(vec3f(0.68, 0.055, 0.012), vec3f(0.94, 0.74, 0.48), ts.fatMask);

    if (u.light_mode == 1) {
        albedo = vec3f(dot(albedo, vec3f(0.2126, 0.7152, 0.0722)));
        sssTint = vec3f(dot(sssTint, vec3f(0.2126, 0.7152, 0.0722)));
    }

    var col = vec3f(0.0);
    let NoV = max(dot(n, v), 0.001);

    let lDirs = array<vec3f, 3>(lr.keyDir, lr.fillDir, lr.rimDir);
    let lCols = array<vec3f, 3>(lr.keyCol, lr.fillCol, lr.rimCol);

    for (var i: i32 = 0; i < 3; i++) {
        let l = lDirs[i];
        let lc = lCols[i];
        var sh = 1.0;
        if (i == 0) {
            sh = calcSoftShadow(p + nGeom * 0.004, l, 0.015, 3.5, 9.0);
        } else if (i == 2) {
            sh = calcSoftShadow(p + nGeom * 0.004, l, 0.015, 3.5, 7.0);
        }

        let NoL = max(dot(n, l), 0.0);
        let h = safeNorm(v + l);
        let NoH = max(dot(n, h), 0.0);
        let VoH = max(dot(v, h), 0.0);

        let wrap = mix(0.28, 0.42, ts.fatMask);
        let diffWrap = clamp((dot(n, l) + wrap) / ((1.0 + wrap) * (1.0 + wrap)), 0.0, 1.0);

        let D = D_GGX(NoH, baseRough * baseRough);
        let G = G_Smith(NoV, max(NoL, 0.001), baseRough);
        let F = F_Schlick(VoH, F0Base);
        let specBase = (D * G * F) / max(4.0 * NoV * max(NoL, 0.001), 1e-4);

        let Dc = D_GGX(NoH, coatRough * coatRough);
        let Gc = G_Smith(NoV, max(NoL, 0.001), coatRough);
        let Fc = F_Schlick(VoH, F0Coat);
        let specCoat = coatWeight * (Dc * Gc * Fc) / max(4.0 * NoV * max(NoL, 0.001), 1e-4);

        let kD = (vec3f(1.0) - F) * (1.0 - 0.35 * Fc * coatWeight);

        let sssThick = estimateSubsurface(p, nGeom, l);
        let backScatter = safePow(clamp(dot(v, -safeNorm(l + n * 0.45)), 0.0, 1.0), 3.4);
        var sssStrength = mix(0.22, 0.36, ts.fatMask);
        if (u.light_mode == 3 && i != 1) {
            sssStrength *= 2.05;
        }
        let sss = sssTint * sssStrength * (0.34 * sssThick + 0.66 * backScatter * (0.35 + 0.65 * sssThick));

        let direct = (kD * albedo / PI) * (NoL * sh + 0.18 * diffWrap * (0.35 + 0.65 * sh))
            + (specBase + specCoat) * NoL * sh
            + sss * (0.25 + 0.75 * sh);

        col += direct * lc;
    }

    let r = reflect(-v, n);
    let envSpecBase = sampleStudioEnv(mix(r, n, baseRough * 0.55), u.light_mode);
    let envSpecCoat = sampleStudioEnv(mix(r, n, coatRough * 0.35), u.light_mode);
    let envDiff = sampleStudioEnv(n, u.light_mode);

    let FvBase = F_Schlick(NoV, F0Base);
    let FvCoat = F_Schlick(NoV, F0Coat);

    let fresnelRim = safePow(1.0 - NoV, 4.0);
    let ambientDiff = albedo * envDiff * 0.48 * ao;
    let ambientSpec = envSpecBase * FvBase * (1.0 - 0.55 * baseRough) * ao
        + envSpecCoat * FvCoat * coatWeight * (0.72 + 0.28 * fresnelRim) * ao;

    let ambientSSS = sssTint * albedo * 0.06 * ao;

    col += (ambientDiff + ambientSpec + ambientSSS) * lr.envScale;
    return col;
}

fn shadeBench(p: vec3f, v: vec3f, lr: LightRig) -> vec3f {
    let n = vec3f(0.0, 1.0, 0.0);

    let micro = fbm2(vec2f(p.x, p.z) * 7.5 + vec2f(2.3, 5.1));
    let fine = vnoise2(vec2f(p.x, p.z) * 42.0);
    let distCenter = length(vec2f(p.x, p.z));

    var benchBase = mix(vec3f(0.095, 0.098, 0.105), vec3f(0.132, 0.135, 0.142), micro);
    benchBase *= 0.94 + 0.12 * fine;
    if (u.light_mode == 1) {
        let g = dot(benchBase, vec3f(0.3333));
        benchBase = vec3f(g * 1.15);
    }

    let vig = smoothstep(5.5, 0.8, distCenter);
    benchBase *= mix(0.68, 1.0, vig);

    let dContour = steakContour2D(vec2f(p.x, p.z));
    let dampRing = smoothstep(0.085, -0.01, dContour) * smoothstep(-0.08, 0.015, dContour);
    let dampNoise = smoothstep(0.28, 0.78, fbm2(vec2f(p.x, p.z) * 14.0 + vec2f(1.7, 9.2)));
    let damp = dampRing * (0.45 + 0.55 * dampNoise);

    benchBase = mix(benchBase, benchBase * vec3f(0.76, 0.52, 0.50), damp * 0.65);
    let rough = mix(0.62 - 0.08 * micro, 0.14, damp * 0.82);

    var ao = calcAO(p + vec3f(0.0, 0.002, 0.0), n);
    let contactTight = smoothstep(-0.03, 0.09, dContour);
    ao *= mix(0.34, 1.0, contactTight);

    let shKey = calcSoftShadow(p + vec3f(0.0, 0.003, 0.0), lr.keyDir, 0.012, 4.5, 8.5);
    let shRim = calcSoftShadow(p + vec3f(0.0, 0.003, 0.0), lr.rimDir, 0.012, 4.5, 7.0);

    var col = vec3f(0.0);
    let NoV = max(dot(n, v), 0.001);
    let F0 = mix(vec3f(0.035), vec3f(0.025), damp);

    let lDirs = array<vec3f, 3>(lr.keyDir, lr.fillDir, lr.rimDir);
    let lCols = array<vec3f, 3>(lr.keyCol, lr.fillCol, lr.rimCol);
    let shs = array<f32, 3>(shKey, 1.0, shRim);

    for (var i: i32 = 0; i < 3; i++) {
        let l = lDirs[i];
        let NoL = max(dot(n, l), 0.0);
        let h = safeNorm(v + l);
        let NoH = max(dot(n, h), 0.0);
        let VoH = max(dot(v, h), 0.0);

        let D = D_GGX(NoH, rough * rough);
        let G = G_Smith(NoV, max(NoL, 0.001), rough);
        let F = F_Schlick(VoH, F0);
        let spec = (D * G * F) / max(4.0 * NoV * max(NoL, 0.001), 1e-4);

        col += ((vec3f(1.0) - F) * benchBase / PI + spec) * NoL * shs[i] * lCols[i];
    }

    let r = reflect(-v, n);
    let envDiff = sampleStudioEnv(n, u.light_mode);
    let envSpec = sampleStudioEnv(mix(r, n, rough * 0.72), u.light_mode);
    let Fv = F_Schlick(NoV, F0);

    col += (benchBase * envDiff * 0.58 + envSpec * Fv * (1.0 - 0.55 * rough)) * ao * lr.envScale;

    let fog = smoothstep(3.2, 11.5, distCenter);
    let bg = sampleStudioEnv(vec3f(v.x, max(-v.y, 0.02), v.z), u.light_mode) * lr.envScale;
    col = mix(col, bg, fog * 0.85);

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

fn getCamera() -> Camera {
    let drift = 0.14 * sin(u.time * 0.28);

    if (u.cam_mode == 1) {
        let ta = vec3f(-0.02, 0.36, -0.05);
        let yaw = 0.32 + drift * 0.45;
        let dist = 0.82;
        let ro = ta + vec3f(sin(yaw) * dist, 0.58, cos(yaw) * dist);
        return Camera(ro, ta, 0.72);
    } else {
        let ta = vec3f(0.02, 0.20, -0.02);
        let yaw = 0.24 + drift;
        let dist = 2.08;
        let ro = ta + vec3f(sin(yaw) * dist, 1.24, cos(yaw) * dist);
        return Camera(ro, ta, 0.76);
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

    let ww = safeNorm(ta - ro);
    let uu = safeNorm(cross(ww, vec3f(0.0, 1.0, 0.0)));
    let vv = safeNorm(cross(uu, ww));
    let rd = safeNorm(uv.x * uu + uv.y * vv + (1.0 / max(fov, 0.1)) * ww);

    let lr = getLightRig(u.light_mode);

    let hit = raymarch(ro, rd);
    var col: vec3f;

    if (hit.y > 1.5) {
        let p = ro + rd * hit.x;
        let nGeom = calcNormalSteak(p);
        col = shadeSteak(p, -rd, nGeom, lr);
    } else if (hit.y > 0.5) {
        let p = ro + rd * hit.x;
        col = shadeBench(p, -rd, lr);
    } else {
        col = sampleStudioEnv(rd, u.light_mode) * lr.envScale;
    }

    let exposure = select(0.92, 1.00, u.light_mode == 3);
    col *= exposure;
    col = acesFilm(col);

    if (u.light_mode == 1) {
        col = vec3f(dot(col, vec3f(0.2126, 0.7152, 0.0722)));
    }

    let q = vec2f(frag_coord.x, frag_coord.y) / res - 0.5;
    col *= 1.0 - 0.14 * dot(q, q);

    col = safePow3(col, vec3f(1.0 / 2.2));
    col = mix(vec3f(0.045), vec3f(0.910), col);

    return vec4f(col, 1.0);
}
