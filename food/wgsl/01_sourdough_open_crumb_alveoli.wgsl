// 01_sourdough_open_crumb_alveoli.wgsl
// Artisan sourdough boule half-loaf. Faithful port of
// food/lib/01_sourdough_open_crumb_alveoli.glsl.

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
const MAX_DIST: f32 = 14.0;
const SURF_EPS: f32 = 0.00055;

struct Shell {
    d: f32,
    earMask: f32,
    grigneMask: f32,
};
struct Cav {
    d: f32,
    macroWall: f32,
    microCell: f32,
};
struct RayHit {
    t: f32,
    hitBench: bool,
};
struct Camera {
    ro: vec3f,
    ta: vec3f,
    focal: f32,
};
struct SurfaceMat {
    albedo: vec3f,
    roughness: f32,
    F0: vec3f,
    coatWeight: f32,
    coatRough: f32,
    sssCol: vec3f,
    sssAmount: f32,
    bumpN: vec3f,
};

fn hash11(p0: f32) -> f32 {
    var p = fract(p0 * 0.1031);
    p *= p + 33.33;
    p *= p + p;
    return fract(p);
}

fn hash13(p3in: vec3f) -> f32 {
    var p3 = fract(p3in * 0.1031);
    p3 += vec3f(dot(p3, p3.zyx + 31.32));
    return fract((p3.x + p3.y) * p3.z);
}

fn hash33(p3in: vec3f) -> vec3f {
    var p3 = fract(p3in * vec3f(0.1031, 0.1030, 0.0973));
    p3 += vec3f(dot(p3, p3.yxz + 33.33));
    return fract((p3.xxy + p3.yxx) * p3.zyx);
}

fn vnoise(p: vec3f) -> f32 {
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
    let m = mat3x3f(
        0.00, 0.80, 0.60,
        -0.80, 0.36, -0.48,
        -0.60, -0.48, 0.64
    );
    for (var i: i32 = 0; i < 3; i++) {
        v += a * vnoise(p);
        p = m * p * 2.03 + vec3f(13.1, 7.7, 5.3);
        a *= 0.5;
    }
    return v;
}

fn fbm4(p0: vec3f) -> f32 {
    var p = p0;
    var v = 0.0;
    var a = 0.5;
    let m = mat3x3f(
        0.00, 0.80, 0.60,
        -0.80, 0.36, -0.48,
        -0.60, -0.48, 0.64
    );
    for (var i: i32 = 0; i < 4; i++) {
        v += a * vnoise(p);
        p = m * p * 2.02 + vec3f(9.2, 5.4, 11.7);
        a *= 0.5;
    }
    return v;
}

fn voronoi3D(x: vec3f) -> vec3f {
    let n = floor(x);
    let f = fract(x);

    var md1 = 8.0;
    var md2 = 8.0;
    var id = 0.0;

    for (var k: i32 = -1; k <= 1; k++) {
        for (var j: i32 = -1; j <= 1; j++) {
            for (var i: i32 = -1; i <= 1; i++) {
                let g = vec3f(f32(i), f32(j), f32(k));
                let cell = n + g;
                var o = hash33(cell);
                o = 0.12 + 0.76 * o;
                let r = g + o - f;
                let d = dot(r, r);
                if (d < md1) {
                    md2 = md1;
                    md1 = d;
                    id = hash13(cell + 17.3);
                } else if (d < md2) {
                    md2 = d;
                }
            }
        }
    }
    return vec3f(sqrt(max(md1, 0.0)), sqrt(max(md2, 0.0)), id);
}

fn voronoiBlister(x: vec3f) -> f32 {
    let n = floor(x);
    let f = fract(x);
    var md = 8.0;
    for (var k: i32 = -1; k <= 1; k++) {
        for (var j: i32 = -1; j <= 1; j++) {
            for (var i: i32 = -1; i <= 1; i++) {
                let g = vec3f(f32(i), f32(j), f32(k));
                let o = 0.15 + 0.70 * hash33(n + g);
                let r = g + o - f;
                md = min(md, dot(r, r));
            }
        }
    }
    return sqrt(max(md, 0.0));
}

fn smin(a: f32, b: f32, k: f32) -> f32 {
    let h = max(k - abs(a - b), 0.0) / max(k, 1e-6);
    return min(a, b) - h * h * k * 0.25;
}

fn smax(a: f32, b: f32, k: f32) -> f32 {
    return -smin(-a, -b, k);
}

fn slashCoord(p: vec3f) -> f32 {
    let curve = 0.10 * sin(p.z * 2.6 + 0.3) - 0.06 * p.z;
    return (p.x - 0.08) + curve;
}

fn loafOuterShell(p: vec3f) -> Shell {
    var q = p - vec3f(0.0, 0.05, -0.22);
    let w1 = sin(q.x * 2.9 + q.z * 1.7) * 0.018;
    let w2 = cos(q.z * 3.1 - q.x * 2.1) * 0.014;
    q.x += w2;
    q.z += w1;

    let yNorm = clamp(p.y / 0.56, 0.0, 1.0);
    let belly = 1.0 + 0.07 * sin(yNorm * PI) - 0.05 * yNorm * yNorm;
    let rad = vec3f(0.86 * belly, 0.53, 0.76 * belly);

    let rp = q / rad;
    let k0 = length(rp);
    let k1 = length(rp / rad);
    let dDome = (k0 * (k0 - 1.0)) / max(k1, 1e-5);

    let dBottom = -p.y;
    let dBase = smax(dDome, dBottom, 0.045);

    let sc = slashCoord(p);
    let topMask = smoothstep(0.24, 0.44, p.y) * smoothstep(0.75, 0.25, abs(p.z + 0.12));

    let er = (sc - 0.055) / 0.075;
    let earRidge = exp(-(er * er)) * smoothstep(-0.02, 0.04, sc);
    let gv = (sc + 0.085) / 0.11;
    let grigneValley = exp(-(gv * gv)) * smoothstep(0.03, -0.04, sc);

    let earMask = earRidge * topMask;
    let grigneMask = grigneValley * topMask;

    let earLift = 0.068 * earMask - 0.026 * grigneMask;
    var d = dBase - earLift;

    if (d < 0.09) {
        let macroCrust = (fbm3(p * 4.2 + vec3f(1.3, 0.0, 2.7)) - 0.5) * 0.018;
        d += macroCrust * smoothstep(0.02, 0.14, p.y);
    }

    return Shell(d, earMask, grigneMask);
}

fn cutPlaneSDF(p: vec3f) -> f32 {
    let knifeWave = 0.0045 * sin(p.x * 13.0 + p.y * 4.5)
        + 0.0022 * sin(p.y * 28.0 - p.x * 7.0);
    return (p.z - 0.175) + knifeWave;
}

fn evalAlveoliCavity(p: vec3f, openAmt: f32) -> Cav {
    var ap = p;
    let warp = vec3f(
        fbm3(p * 3.8 + vec3f(1.7, 3.1, 0.5)) - 0.5,
        fbm3(p * 3.8 + vec3f(6.3, 1.2, 4.9)) - 0.5,
        fbm3(p * 3.8 + vec3f(2.9, 5.7, 8.1)) - 0.5
    );
    ap += warp * mix(0.045, 0.078, openAmt);

    let p1 = vec3f(ap.x * 0.92, ap.y * 0.78, ap.z * 1.05);
    let freq1 = mix(11.8, 5.8, openAmt);
    let v1 = voronoi3D(p1 * freq1 + vec3f(2.4, 1.1, 3.7));
    let edge1 = v1.y - v1.x;

    let cellProb = v1.z;
    let isBigPocket = smoothstep(mix(0.68, 0.12, openAmt), mix(0.92, 0.36, openAmt), cellProb);
    var wall1 = mix(0.32, 0.078, openAmt) - 0.045 * isBigPocket * openAmt;
    wall1 = max(wall1, 0.055);

    let roundedEdge1 = edge1 - 0.10 * (v1.x * v1.x);
    var cav1 = (roundedEdge1 - wall1) / freq1;
    cav1 -= (1.0 - isBigPocket) * mix(0.024, 0.004, openAmt);

    let p2 = vec3f(ap.x * 1.05, ap.y * 0.90, ap.z * 1.08);
    let freq2 = mix(22.0, 15.5, openAmt);
    let v2 = voronoi3D(p2 * freq2 + vec3f(9.1, 4.3, 6.2));
    let edge2 = v2.y - v2.x;
    let wall2 = mix(0.24, 0.13, openAmt);
    let cav2 = (edge2 - wall2) / freq2;

    var cav = smax(cav1, cav2, 0.007);

    let gp = p * 52.0;
    let gyr = dot(sin(gp), cos(gp.yzx));
    let microPore = (gyr - 0.55) * 0.0022;
    cav = smax(cav, microPore, 0.003);

    return Cav(cav, edge1, edge2);
}

fn mapLoaf(p: vec3f) -> f32 {
    let bCenter = vec3f(0.0, 0.25, -0.22);
    let dBound = length(p - bCenter) - 1.06;
    if (dBound > 0.15) {
        return dBound;
    }

    let shell = loafOuterShell(p);

    var dOuter = shell.d;

    if (abs(dOuter) < 0.045 && p.z < 0.19) {
        let blisterMask = smoothstep(0.03, 0.14, p.y) * (1.0 - 0.75 * shell.grigneMask);
        let vb = voronoiBlister(p * 26.0 + vec3f(3.1, 1.7, 5.4));
        let blister = smoothstep(0.42, 0.08, vb) * 0.0042 * blisterMask;
        dOuter -= blister;
    }

    let dCut = cutPlaneSDF(p);
    var dLoaf = smax(dOuter, dCut, 0.006);

    let crustThickness = mix(0.034, 0.024, smoothstep(0.05, 0.35, p.y));
    let crustRim = -dOuter - crustThickness;

    if (dLoaf < 0.045 && crustRim > -0.015 && p.z > -0.18) {
        let openAmt = clamp(u.open, 0.0, 1.0);
        let cav = evalAlveoliCavity(p, openAmt);

        let crumbMask = smoothstep(-0.004, 0.022, crustRim);
        let depthFade = smoothstep(-0.16, 0.04, p.z);
        let maskedCav = mix(-0.04, cav.d, crumbMask * depthFade);

        dLoaf = smax(dLoaf, maskedCav, 0.0055);
    }

    return dLoaf;
}

fn map(p: vec3f) -> f32 {
    return min(p.y, mapLoaf(p));
}

fn calcNormal(p: vec3f, e: f32) -> vec3f {
    let k = vec2f(1.0, -1.0);
    return normalize(
        vec3f(k.x, k.y, k.y) * map(p + vec3f(k.x, k.y, k.y) * e) +
        vec3f(k.y, k.y, k.x) * map(p + vec3f(k.y, k.y, k.x) * e) +
        vec3f(k.y, k.x, k.y) * map(p + vec3f(k.y, k.x, k.y) * e) +
        vec3f(k.x, k.x, k.x) * map(p + vec3f(k.x, k.x, k.x) * e)
    );
}

fn calcSoftShadow(ro: vec3f, rd: vec3f, mint: f32, maxt: f32, k: f32) -> f32 {
    var res = 1.0;
    var t = mint;
    var ph = 1e10;
    for (var i: i32 = 0; i < 48; i++) {
        let h = mapLoaf(ro + rd * t);
        if (h < 0.0004) {
            return 0.0;
        }
        let y = h * h / max(2.0 * ph, 1e-6);
        let d = sqrt(max(h * h - y * y, 0.0));
        res = min(res, k * d / max(0.0001, t - y));
        ph = h;
        t += clamp(h * 0.85, 0.012, 0.18);
        if (t > maxt) {
            break;
        }
    }
    res = clamp(res, 0.0, 1.0);
    return res * res * (3.0 - 2.0 * res);
}

fn benchContactShadow(p: vec3f) -> f32 {
    let q = vec2f(p.x, p.z) - vec2f(0.0, -0.22);
    let dEll = (length(q / vec2f(0.84, 0.74)) - 1.0) * 0.78;
    let dCut = p.z - 0.175;
    let dFoot = smax(dEll, dCut, 0.05);
    let tight = 1.0 - 0.62 * exp(-max(dFoot, 0.0) * 18.0);
    let broad = 1.0 - 0.28 * exp(-max(dFoot, 0.0) * 3.8);
    return clamp(tight * broad, 0.18, 1.0);
}

fn calcAO(p: vec3f, n: vec3f) -> f32 {
    var occ = 0.0;
    var sca = 1.0;
    for (var i: i32 = 0; i < 6; i++) {
        let h = 0.007 + 0.026 * f32(i * i) * 0.35;
        let d = map(p + h * n);
        occ += (h - d) * sca;
        sca *= 0.72;
    }
    return clamp(1.0 - 2.4 * occ, 0.06, 1.0);
}

fn calcSSS(p: vec3f, n: vec3f, l: vec3f) -> f32 {
    var sss = 0.0;
    let t1 = map(p + l * 0.028 + n * 0.008);
    let t2 = map(p + l * 0.072 + n * 0.012);
    let t3 = map(p + l * 0.140 + n * 0.016);
    sss += clamp(0.028 - max(-t1, 0.0), 0.0, 0.028) / 0.028 * 0.45;
    sss += clamp(0.072 - max(-t2, 0.0), 0.0, 0.072) / 0.072 * 0.35;
    sss += clamp(0.140 - max(-t3, 0.0), 0.0, 0.140) / 0.140 * 0.20;
    return clamp(sss, 0.0, 1.0);
}

fn sampleStudioEnv(rd: vec3f, lightMode: i32) -> vec3f {
    let up = clamp(rd.y * 0.5 + 0.5, 0.0, 1.0);
    let floorBounce = vec3f(0.07, 0.065, 0.062);
    let horizon = vec3f(0.16, 0.152, 0.145);
    let ceiling = vec3f(0.10, 0.105, 0.115);

    var col = mix(floorBounce, horizon, smoothstep(0.18, 0.52, up));
    col = mix(col, ceiling, smoothstep(0.52, 0.92, up));

    if (lightMode == 1) {
        let g = dot(col, vec3f(0.2126, 0.7152, 0.0722));
        col = vec3f(g);
    }

    if (rd.y > 0.05) {
        let sbPos = vec2f(rd.x, rd.z) / max(rd.y, 0.05) * 2.4;
        let sbBox = abs(sbPos - vec2f(-0.35, 0.35)) - vec2f(1.15, 0.85);
        let sbMask = 1.0 - smoothstep(0.0, 0.22, max(sbBox.x, sbBox.y));
        let sbCol = select(vec3f(1.20, 1.15, 1.08), vec3f(1.15), lightMode == 1);
        let sbStrength = select(select(0.85, 0.35, lightMode == 3), 0.28, lightMode == 2);
        col += sbCol * sbMask * sbStrength;
    }

    var keyDir: vec3f;
    if (lightMode == 2) {
        keyDir = normalize(vec3f(-0.92, 0.24, 0.30));
    } else if (lightMode == 3) {
        keyDir = normalize(vec3f(-0.22, 0.52, -0.82));
    } else {
        keyDir = normalize(vec3f(-0.68, 0.58, 0.44));
    }
    let keyAng = dot(rd, keyDir);
    let keyBox = smoothstep(0.86, 0.96, keyAng);
    var keyCol: vec3f;
    if (lightMode == 1) {
        keyCol = vec3f(1.4);
    } else if (lightMode == 3) {
        keyCol = vec3f(1.9, 1.35, 0.85);
    } else {
        keyCol = vec3f(1.55, 1.42, 1.24);
    }
    col += keyCol * keyBox * 1.15;

    let rimDir = normalize(vec3f(0.62, 0.52, -0.58));
    let rimStrip = smoothstep(0.90, 0.975, dot(rd, rimDir));
    let rimCol = select(vec3f(1.10, 0.92, 0.72), vec3f(0.95), lightMode == 1);
    col += rimCol * rimStrip * select(0.55, 1.1, lightMode == 3);

    let flagDir = normalize(vec3f(0.84, 0.12, 0.52));
    let negFlag = smoothstep(0.72, 0.90, dot(rd, flagDir));
    col *= (1.0 - 0.68 * negFlag);

    return col;
}

fn D_GGX(NoH: f32, roughness: f32) -> f32 {
    let a = roughness * roughness;
    let a2 = a * a;
    let denom = NoH * NoH * (a2 - 1.0) + 1.0;
    return a2 / max(PI * denom * denom, 1e-6);
}

fn G_Smith(NoV: f32, NoL: f32, roughness: f32) -> f32 {
    var k = (roughness + 1.0);
    k = (k * k) / 8.0;
    let g1 = NoV / max(NoV * (1.0 - k) + k, 1e-5);
    let g2 = NoL / max(NoL * (1.0 - k) + k, 1e-5);
    return g1 * g2;
}

fn F_Schlick(VoH: f32, F0: vec3f) -> vec3f {
    let f = pow(clamp(1.0 - VoH, 0.0, 1.0), 5.0);
    return F0 + (vec3f(1.0) - F0) * f;
}

fn evalDirectLight(
    N: vec3f, V: vec3f, L: vec3f, lightCol: vec3f,
    albedo: vec3f, roughness: f32, F0: vec3f,
    coatWeight: f32, coatRough: f32,
    sssCol: vec3f, sssAmount: f32
) -> vec3f {
    let NoL_raw = dot(N, L);
    let NoL = max(NoL_raw, 0.0);
    let NoV = max(dot(N, V), 0.001);
    let H = normalize(V + L + vec3f(1e-6));
    let NoH = max(dot(N, H), 0.0);
    let VoH = max(dot(V, H), 0.0);

    let F = F_Schlick(VoH, F0);
    let kD = (vec3f(1.0) - F);
    let diff = kD * albedo / PI;

    let D = D_GGX(NoH, roughness);
    let G = G_Smith(NoV, NoL, roughness);
    let spec = (D * G * F) / max(4.0 * NoV * NoL, 1e-4);

    var coat = vec3f(0.0);
    if (coatWeight > 0.001) {
        let Dc = D_GGX(NoH, coatRough);
        let Gc = G_Smith(NoV, NoL, coatRough);
        let Fc = F_Schlick(VoH, vec3f(0.045));
        coat = coatWeight * (Dc * Gc * Fc) / max(4.0 * NoV * NoL, 1e-4);
    }

    let wrapDiff = max(0.0, (NoL_raw + 0.55) / 1.55);
    let backScatter = pow(clamp(dot(V, -L + N * 0.45), 0.0, 1.0), 2.5);
    let sss = sssCol * sssAmount * (0.45 * wrapDiff + 0.85 * backScatter);

    return (diff + spec + coat) * lightCol * NoL + sss * lightCol;
}

fn acesFilm(x: vec3f) -> vec3f {
    let a = 2.51;
    let b = 0.03;
    let c = 2.43;
    let d = 0.59;
    let e = 0.14;
    return clamp((x * (a * x + b)) / max(x * (c * x + d) + vec3f(e), vec3f(1e-5)), vec3f(0.0), vec3f(1.0));
}

fn evalMaterial(p: vec3f, N: vec3f, isBench: bool) -> SurfaceMat {
    var m: SurfaceMat;
    m.F0 = vec3f(0.035);
    m.coatWeight = 0.0;
    m.coatRough = 0.22;
    m.sssCol = vec3f(0.0);
    m.sssAmount = 0.0;
    m.bumpN = N;

    if (isBench) {
        let radialDist = length(vec2f(p.x, p.z));
        let detailFade = 1.0 - smoothstep(1.4, 3.8, radialDist);
        let grain = mix(0.45, fbm4(vec3f(p.x * 7.5, p.z * 7.5, 1.2)), detailFade);
        let fine = mix(0.5, vnoise(vec3f(p.x * 48.0, p.z * 48.0, 3.7)), detailFade * detailFade);
        let slateA = vec3f(0.135, 0.130, 0.126);
        let slateB = vec3f(0.185, 0.178, 0.172);
        var col = mix(slateA, slateB, grain * 0.75 + fine * 0.25);

        let fp = vec2f(p.x, p.z) - vec2f(0.04, 0.06);
        let nearLoaf = exp(-dot(fp, fp) * 2.1) * detailFade;
        let flourPatch = smoothstep(0.56, 0.82, fbm4(vec3f(p.x * 5.2 + 2.1, p.z * 5.2 + 2.1, 0.4)));
        let flourSpeck = smoothstep(0.74, 0.90, vnoise(vec3f(p.x * 42.0, p.z * 42.0, 5.1)));
        let flour = clamp((flourPatch * 0.45 + flourSpeck * 0.55) * nearLoaf * 0.50, 0.0, 0.52);

        col = mix(col, vec3f(0.76, 0.72, 0.66), flour);
        m.albedo = col;
        m.roughness = mix(0.62 + 0.14 * grain, 0.92, flour);
        m.F0 = vec3f(0.032);
        return m;
    }

    let shell = loafOuterShell(p);
    let dOuter = shell.d;

    let crustThickness = mix(0.034, 0.024, smoothstep(0.05, 0.35, p.y));
    let crustRim = -dOuter;
    let isCutRegion = smoothstep(-0.012, 0.004, p.z - 0.165) * smoothstep(0.002, 0.014, crustRim);
    let isInteriorAlveoli = smoothstep(0.018, 0.036, crustRim) * smoothstep(-0.18, 0.12, p.z);
    let crumbFactor = clamp(max(isCutRegion, isInteriorAlveoli), 0.0, 1.0);

    let crustNoise = fbm4(p * 6.5 + vec3f(2.1, 0.7, 4.3));
    let fineCrust = vnoise(p * 34.0);
    let vb = voronoiBlister(p * 26.0 + vec3f(3.1, 1.7, 5.4));
    let blisterPeak = smoothstep(0.36, 0.06, vb);

    let hearthBrown = vec3f(0.28, 0.14, 0.065);
    let maillardMid = vec3f(0.38, 0.165, 0.062);
    let maillardDark = vec3f(0.16, 0.058, 0.022);
    let earChar = vec3f(0.055, 0.024, 0.012);
    let grigneGold = vec3f(0.68, 0.44, 0.20);

    let heightFactor = smoothstep(0.02, 0.48, p.y);
    var crustCol = mix(hearthBrown, maillardMid, smoothstep(0.0, 0.45, heightFactor));
    crustCol = mix(crustCol, maillardDark, smoothstep(0.35, 0.92, heightFactor + 0.25 * crustNoise));
    crustCol = mix(crustCol, maillardDark * 0.72, blisterPeak * 0.55);
    crustCol = mix(crustCol, grigneGold, smoothstep(0.18, 0.72, shell.grigneMask) * (0.75 + 0.25 * crustNoise));
    crustCol = mix(crustCol, earChar, smoothstep(0.32, 0.85, shell.earMask));

    let topUp = smoothstep(0.20, 0.78, N.y);
    let flourNoise = fbm4(p * 5.8 + vec3f(7.4, 2.2, 1.9));
    let flourCrack = smoothstep(0.45, 0.78, vnoise(p * 24.0 + vec3f(4.0)));
    var flourMask = topUp * smoothstep(0.28, 0.68, flourNoise) * (1.0 - 0.88 * shell.grigneMask);
    flourMask *= (1.0 - 0.55 * smoothstep(0.45, 0.90, shell.earMask));
    flourMask *= (1.0 - 0.35 * blisterPeak);
    flourMask = clamp(flourMask * (0.65 + 0.35 * flourCrack), 0.0, 0.88);

    let flourCol = vec3f(0.85, 0.81, 0.74);
    crustCol = mix(crustCol, flourCol, flourMask);

    var crustRough = mix(0.44 + 0.16 * fineCrust - 0.10 * blisterPeak, 0.92, flourMask);
    crustRough = mix(crustRough, 0.68, shell.grigneMask * 0.7);

    let openAmt = clamp(u.open, 0.0, 1.0);
    let cav = evalAlveoliCavity(p, openAmt);

    let pocketDepth = clamp((0.170 - p.z) * 5.2, 0.0, 1.0);
    let isBubbleWall = smoothstep(0.015, 0.14, pocketDepth);

    let crumbTex = fbm4(p * 22.0 + vec3f(3.2, 5.1, 1.4));
    let fineGluten = vnoise(p * 78.0);
    let crumbIvory = vec3f(0.84, 0.76, 0.62);
    let crumbCustard = vec3f(0.74, 0.62, 0.44);
    let crumbDeep = vec3f(0.56, 0.41, 0.25);

    var crumbCol = mix(crumbIvory, crumbCustard, 0.35 * crumbTex + 0.45 * isBubbleWall);
    crumbCol = mix(crumbCol, crumbDeep, pocketDepth * 0.58);
    let bran = smoothstep(0.84, 0.94, vnoise(p * 95.0 + vec3f(11.0, 4.0, 7.0)));
    crumbCol = mix(crumbCol, vec3f(0.36, 0.24, 0.14), bran * 0.45);

    let subCrust = 1.0 - smoothstep(0.008, 0.036, crustRim);
    let collarCol = mix(vec3f(0.24, 0.11, 0.045), vec3f(0.62, 0.42, 0.22), smoothstep(0.006, 0.024, crustRim));
    crumbCol = mix(crumbCol, collarCol, subCrust * 0.85);

    let crumbRough = mix(0.60, 0.34, isBubbleWall) + 0.08 * fineGluten;
    let crumbCoat = mix(0.14, 0.72, isBubbleWall) * (1.0 - subCrust * 0.7);
    let crumbCoatRough = mix(0.28, 0.16, isBubbleWall);

    let thinWall = 1.0 - smoothstep(0.04, 0.28, cav.macroWall);
    let crumbSSS = (0.35 + 0.55 * thinWall) * (1.0 - subCrust * 0.8);

    m.albedo = mix(crustCol, crumbCol, crumbFactor);
    m.roughness = clamp(mix(crustRough, crumbRough, crumbFactor), 0.14, 0.96);
    m.F0 = mix(vec3f(0.036), vec3f(0.044), crumbFactor);
    m.coatWeight = crumbCoat * crumbFactor;
    m.coatRough = crumbCoatRough;
    m.sssCol = vec3f(0.95, 0.54, 0.20);
    m.sssAmount = crumbSSS * crumbFactor;

    let bScale = mix(0.025, 0.035, crumbFactor);
    let bFreq = mix(42.0, 68.0, crumbFactor);
    let eps = vec3f(0.002, 0.0, 0.0);
    let n0 = vnoise(p * bFreq);
    let grad = vec3f(
        vnoise((p + vec3f(eps.x, eps.y, eps.y)) * bFreq) - n0,
        vnoise((p + vec3f(eps.y, eps.x, eps.y)) * bFreq) - n0,
        vnoise((p + vec3f(eps.y, eps.y, eps.x)) * bFreq) - n0
    ) / eps.x;
    m.bumpN = normalize(N - grad * bScale * 0.004);

    return m;
}

fn raymarch(ro: vec3f, rd: vec3f) -> RayHit {
    var t = 0.0;
    var hitBench = false;
    for (var i: i32 = 0; i < 120; i++) {
        let p = ro + rd * t;
        let d = map(p);
        if (d < SURF_EPS * (1.0 + 0.35 * t)) {
            hitBench = (p.y <= mapLoaf(p) + 0.001);
            return RayHit(t, hitBench);
        }
        let stepScale = select(0.92, 0.72, (t > 0.2 && p.z > -0.3 && p.z < 0.35 && p.y < 0.65));
        t += d * stepScale;
        if (t > MAX_DIST) {
            break;
        }
    }
    return RayHit(-1.0, false);
}

fn setupCamera(camMode: i32) -> Camera {
    let gentle = sin(u.time * 0.22) * 0.055;
    if (camMode == 1) {
        return Camera(
            vec3f(0.12 + gentle * 0.35, 0.30, 1.15),
            vec3f(-0.02, 0.25, 0.15),
            1.40
        );
    } else {
        return Camera(
            vec3f(0.55 + gentle, 0.74, 2.55),
            vec3f(0.0, 0.23, -0.08),
            1.32
        );
    }
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    let uv = (fc - 0.5 * u.res) / max(u.res.y, 1.0);

    let cam = setupCamera(u.cam_mode);

    let ww = normalize(cam.ta - cam.ro);
    let uu = normalize(cross(ww, vec3f(0.0, 1.0, 0.0)));
    let vv = cross(uu, ww);
    let rd = normalize(uv.x * uu + uv.y * vv + cam.focal * ww);

    let hit = raymarch(cam.ro, rd);

    var col: vec3f;

    if (hit.t < 0.0) {
        col = sampleStudioEnv(rd, u.light_mode);
        let vig = 1.0 - 0.16 * dot(uv, uv);
        col *= max(vig, 0.65);
    } else {
        let p = cam.ro + rd * hit.t;
        let V = -rd;

        let normEps = select(0.00075, 0.00045, u.cam_mode == 1);
        var N = select(calcNormal(p, normEps), vec3f(0.0, 1.0, 0.0), hit.hitBench);

        var mat = evalMaterial(p, N, hit.hitBench);
        N = mat.bumpN;

        if (u.light_mode == 1) {
            let lum = dot(mat.albedo, vec3f(0.2126, 0.7152, 0.0722));
            mat.albedo = vec3f(lum);
            mat.sssCol = vec3f(0.75);
        }

        var keyDir: vec3f;
        var keyCol: vec3f;
        var fillDir: vec3f;
        var fillCol: vec3f;
        var rimDir: vec3f;
        var rimCol: vec3f;
        var shadowK = 10.0;

        if (u.light_mode == 1) {
            keyDir = normalize(vec3f(-0.62, 0.64, 0.45));
            keyCol = vec3f(2.35);
            fillDir = normalize(vec3f(0.68, 0.42, 0.58));
            fillCol = vec3f(0.65);
            rimDir = normalize(vec3f(0.50, 0.55, -0.66));
            rimCol = vec3f(0.85);
        } else if (u.light_mode == 2) {
            keyDir = normalize(vec3f(-0.92, 0.24, 0.30));
            keyCol = vec3f(2.85, 2.45, 2.02);
            fillDir = normalize(vec3f(0.55, 0.65, 0.52));
            fillCol = vec3f(0.42, 0.44, 0.48);
            rimDir = normalize(vec3f(0.62, 0.42, -0.66));
            rimCol = vec3f(0.75, 0.64, 0.52);
            shadowK = 14.0;
        } else if (u.light_mode == 3) {
            keyDir = normalize(vec3f(-0.22, 0.52, -0.82));
            keyCol = vec3f(3.40, 2.40, 1.45);
            fillDir = normalize(vec3f(-0.35, 0.48, 0.80));
            fillCol = vec3f(0.72, 0.74, 0.80);
            rimDir = normalize(vec3f(0.68, 0.48, -0.55));
            rimCol = vec3f(1.55, 1.18, 0.82);
            shadowK = 8.0;
        } else {
            keyDir = normalize(vec3f(-0.64, 0.60, 0.48));
            keyCol = vec3f(2.55, 2.34, 2.06);
            fillDir = normalize(vec3f(0.70, 0.44, 0.56));
            fillCol = vec3f(0.52, 0.56, 0.64);
            rimDir = normalize(vec3f(0.56, 0.54, -0.62));
            rimCol = vec3f(1.15, 0.92, 0.68);
        }

        var shKey = calcSoftShadow(p + N * 0.003, keyDir, 0.02, 4.5, shadowK);
        let ao = select(calcAO(p, N), benchContactShadow(p), hit.hitBench);

        if (hit.hitBench) {
            shKey = mix(shKey, shKey * ao, 0.55);
        }

        var sssKey = 0.0;
        var sssRim = 0.0;
        if (!hit.hitBench && mat.sssAmount > 0.01) {
            sssKey = mat.sssAmount * calcSSS(p, N, keyDir);
            sssRim = mat.sssAmount * calcSSS(p, N, rimDir);
        }

        col = vec3f(0.0);
        col += evalDirectLight(N, V, keyDir, keyCol * mix(0.18, 1.0, shKey),
            mat.albedo, mat.roughness, mat.F0,
            mat.coatWeight, mat.coatRough,
            mat.sssCol, sssKey);
        col += evalDirectLight(N, V, fillDir, fillCol * ao,
            mat.albedo, mat.roughness, mat.F0,
            mat.coatWeight * 0.5, mat.coatRough,
            mat.sssCol, mat.sssAmount * 0.15);
        col += evalDirectLight(N, V, rimDir, rimCol * mix(0.35, 1.0, ao),
            mat.albedo, mat.roughness, mat.F0,
            mat.coatWeight * 0.75, mat.coatRough,
            mat.sssCol, sssRim);

        let R = reflect(-V, N);
        let envSpec = sampleStudioEnv(R, u.light_mode);
        let envDiff = sampleStudioEnv(N, u.light_mode);

        let NoV = max(dot(N, V), 0.001);
        let Fenv = mat.F0 + (max(vec3f(1.0 - mat.roughness), mat.F0) - mat.F0)
            * pow(clamp(1.0 - NoV, 0.0, 1.0), 5.0);

        var multiBounceAO = mix(mat.albedo * vec3f(0.95, 0.72, 0.45) * 0.32, vec3f(1.0), ao);
        if (u.light_mode == 1) {
            multiBounceAO = vec3f(mix(0.22, 1.0, ao));
        }

        let iblDiff = envDiff * mat.albedo * multiBounceAO * 0.52;
        let specOcc = clamp(ao * 0.85 + 0.15, 0.0, 1.0);
        let iblSpec = envSpec * Fenv * (1.0 - mat.roughness * 0.72) * specOcc * 0.65;
        let iblCoat = envSpec * F_Schlick(NoV, vec3f(0.045)) * mat.coatWeight * (1.0 - mat.coatRough) * specOcc * 0.45;

        col += iblDiff + iblSpec + iblCoat;

        if (hit.hitBench) {
            let radialDist = length(vec2f(p.x, p.z));
            let fog = smoothstep(2.0, 5.8, radialDist);
            let bg = sampleStudioEnv(rd, u.light_mode);
            col = mix(col, bg, fog);
        }
    }

    col *= 1.05;
    col = acesFilm(col);

    col = mix(vec3f(0.0035), vec3f(0.84), col);

    col = pow(max(col, vec3f(0.0)), vec3f(1.0 / 2.2));

    return vec4f(col, 1.0);
}
