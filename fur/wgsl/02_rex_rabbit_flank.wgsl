// Rex rabbit flank
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-fur-lib-02-rex-rabbit-flank
// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Ported from fur/lib/02_rex_rabbit_flank.glsl. Optional camera/coat uniforms
// are left at their on-page defaults; the standard Uniforms block supplies
// grayscale and macro modes.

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

fn finish(c: vec3f) -> vec4f {
    var col = c;
    if (u.light_mode == 1) {
        let g = dot(col, vec3f(0.299, 0.587, 0.114));
        col = vec3f(g);
    }
    return vec4f(col, 1.0);
}

const PI: f32 = 3.14159265359;

struct FurSpec {
    furHeight: f32,
    pileBreak: f32,
    density: f32,
    beta: f32,
    seed: f32,
    colorMode: i32,
    lightMode: i32,
};

fn furSpecDefault() -> FurSpec {
    var s: FurSpec;
    let lenMul = 1.0;
    let denMul = 1.0;
    s.furHeight = 0.072 * lenMul;
    s.pileBreak = 0.35 + 0.55 * 0.0;
    s.density = denMul;
    s.beta = 0.34;
    s.seed = 0.0;
    s.colorMode = 0;
    s.lightMode = u.light_mode;
    return s;
}

fn hash12(p: vec2f) -> f32 {
    var q = fract(vec3f(p.xyx) * 0.1031);
    q = q + vec3f(dot(q, q.yzx + 33.33));
    return fract((q.x + q.y) * q.z);
}
fn hash13(q_in: vec3f) -> f32 {
    var q = fract(q_in * 0.1031);
    q = q + vec3f(dot(q, q.zyx + 31.32));
    return fract((q.x + q.y) * q.z);
}
fn hash33(q_in: vec3f) -> vec3f {
    var q = fract(q_in * vec3f(0.1031, 0.1030, 0.0973));
    q = q + vec3f(dot(q, q.yxz + 33.33));
    return fract((q.xxy + q.yxx) * q.zyx);
}
fn vnoise3(p: vec3f) -> f32 {
    let i = floor(p);
    var f = p - i;
    f = f * f * (3.0 - 2.0 * f);
    return mix(
        mix(mix(hash13(i), hash13(i + vec3f(1.0, 0.0, 0.0)), f.x),
            mix(hash13(i + vec3f(0.0, 1.0, 0.0)), hash13(i + vec3f(1.0, 1.0, 0.0)), f.x), f.y),
        mix(mix(hash13(i + vec3f(0.0, 0.0, 1.0)), hash13(i + vec3f(1.0, 0.0, 1.0)), f.x),
            mix(hash13(i + vec3f(0.0, 1.0, 1.0)), hash13(i + vec3f(1.0, 1.0, 1.0)), f.x), f.y),
        f.z);
}
fn fbm3(p_in: vec3f) -> f32 {
    var a = 0.5;
    var s = 0.0;
    var p = p_in;
    for (var i: i32 = 0; i < 4; i = i + 1) {
        s += a * vnoise3(p);
        p = p * 2.04 + vec3f(1.7, 3.1, 2.3);
        a *= 0.5;
    }
    return s;
}

struct Voro3 {
    values: vec3f,
    center: vec3f,
};

fn voronoi3Fast(x: vec3f, jitter: f32) -> Voro3 {
    let n = floor(x);
    let f = x - n;
    var md = 8.0;
    var md2 = 8.0;
    var mr = vec3f(0.0);
    var mg = vec3f(0.0);
    for (var k: i32 = -1; k <= 1; k = k + 1) {
        for (var j: i32 = -1; j <= 1; j = j + 1) {
            for (var i: i32 = -1; i <= 1; i = i + 1) {
                let g = vec3f(f32(i), f32(j), f32(k));
                let o = hash33(n + g);
                let r = g + 0.5 + jitter * (o - 0.5) - f;
                let d = dot(r, r);
                if (d < md) {
                    md2 = md;
                    md = d;
                    mr = r;
                    mg = g;
                } else if (d < md2) {
                    md2 = d;
                }
            }
        }
    }
    let center = n + mg;
    let d1 = sqrt(md);
    let d2 = sqrt(md2);
    var out: Voro3;
    out.values = vec3f(d2 - d1, d1, hash13(center));
    out.center = center;
    return out;
}

fn furBaseSDF(p: vec3f, s: FurSpec) -> f32 {
    var q = p;
    q = vec3f(q.x, q.y + 0.04 * q.x * q.x - 0.03, q.z);
    var r = vec3f(0.76, 0.58, 0.64);
    r.y *= 1.0 + 0.08 * smoothstep(0.3, -0.5, q.x);
    let qn = q / r;
    let k0 = length(qn);
    let k1 = length(qn / r);
    return k0 * (k0 - 1.0) / max(k1, 1e-4);
}

fn furOuterBound(p: vec3f, s: FurSpec) -> f32 {
    return furBaseSDF(p, s) - s.furHeight * 1.10;
}

fn baseNormal(p: vec3f, s: FurSpec) -> vec3f {
    let e = vec2f(1.5e-3, -1.5e-3);
    return normalize(
        e.xyy * furBaseSDF(p + e.xyy, s) +
        e.yyx * furBaseSDF(p + e.yyx, s) +
        e.yxy * furBaseSDF(p + e.yxy, s) +
        e.xxx * furBaseSDF(p + e.xxx, s));
}

fn furFlowDir(p: vec3f, n: vec3f, s: FurSpec) -> vec3f {
    let drift = vec3f(0.65, -0.35, 0.0);
    var t = drift - n * dot(drift, n);
    let l = length(t);
    t = select(vec3f(1.0, 0.0, 0.0), t / l, l > 1e-4);
    return normalize(n * 0.94 + t * 0.18);
}

struct Sample {
    albedo: vec3f,
    density: f32,
    tangent: vec3f,
    rough: f32,
    compId: i32,
};

fn furSample(p: vec3f, n: vec3f, h: f32, hNorm: f32, s: FurSpec) -> Sample {
    let upFlow = furFlowDir(p, n, s);
    let pRoot = p - upFlow * (h * 0.96);

    let warp = vec3f(
        vnoise3(pRoot * 7.5 + vec3f(s.seed, 1.3, 4.1)) - 0.5,
        vnoise3(pRoot * 7.5 + vec3f(5.2, s.seed + 2.7, 1.9)) - 0.5,
        vnoise3(pRoot * 7.5 + vec3f(2.8, 6.1, s.seed + 8.3)) - 0.5);
    let pNap = pRoot + warp * 0.085;

    var napTilt = vec3f(
        vnoise3(pNap * 14.0 + vec3f(1.1, 3.4, 7.2)) - 0.5,
        vnoise3(pNap * 14.0 + vec3f(6.3, 1.8, 2.9)) - 0.5,
        vnoise3(pNap * 14.0 + vec3f(3.7, 8.2, 5.1)) - 0.5);
    napTilt -= n * dot(napTilt, n);

    let partField = 0.55 * vnoise3(pNap * 16.0 + vec3f(s.seed * 2.1, 0.7, 3.3))
                  + 0.45 * vnoise3(pNap * 32.0 + vec3f(4.3, s.seed + 1.9, 7.1));
    let partDip = smoothstep(0.24, 0.66, partField);
    let partDepth = mix(1.0, 0.86 + 0.14 * partDip, s.pileBreak * smoothstep(0.35, 0.95, hNorm));

    let fScale = 148.0 * sqrt(s.density);
    let pFibre = pRoot * fScale + napTilt * (hNorm * 2.2);
    let v1 = voronoi3Fast(pFibre, 0.92);
    let c1 = v1.center;
    let fineGrain = vnoise3(pRoot * fScale * 1.9 + vec3f(4.1, 2.7, 8.3));
    let mesoGrain = vnoise3(pNap * 38.0 + vec3f(9.1, 2.2, 5.4));

    let tipHeight = (0.86 + 0.11 * v1.values.z + 0.03 * mesoGrain) * partDepth;

    let relH = clamp(hNorm / max(tipHeight, 0.1), 0.0, 1.0);
    let rad = mix(0.58, 0.30, pow(relH, 2.2));
    let strandCov = smoothstep(rad + 0.16, rad - 0.08, v1.values.y);
    let tipCut = smoothstep(tipHeight + 0.025, tipHeight - 0.055, hNorm);

    let plushFill = mix(0.92, 0.42, pow(relH, 1.4)) * (0.76 + 0.24 * fineGrain) * mix(0.55, 1.0, partDip);
    var density = clamp(max(strandCov * 0.92, plushFill) * tipCut, 0.0, 1.0);
    density *= smoothstep(1.0, 0.88, hNorm);
    density *= clamp(s.density, 0.35, 2.0);

    let microJitter = (hash33(c1 + 19.1) - 0.5) * 0.26;
    let tangent = normalize(upFlow + napTilt * (0.48 + 0.25 * hNorm) + microJitter);

    let tone = 0.55 * v1.values.z + 0.25 * fineGrain + 0.20 * mesoGrain;

    var out: Sample;
    if (s.colorMode == 1) {
        var g = mix(0.28, 0.52, smoothstep(0.05, 0.90, hNorm)) * (0.86 + 0.14 * tone);
        g *= mix(0.84, 1.0, partDip);
        out.albedo = vec3f(g);
        out.rough = s.beta;
        out.compId = 0;
    } else if (s.colorMode == 2) {
        let baseC = vec3f(0.42, 0.38, 0.35) * (0.88 + 0.14 * tone);
        out.albedo = baseC * mix(0.68, 1.02, smoothstep(0.0, 0.88, hNorm));
        out.rough = s.beta * 0.92;
        out.compId = 0;
    } else {
        let slateBase = vec3f(0.11, 0.12, 0.14);
        let fawnMid = vec3f(0.42, 0.25, 0.13);
        let mahogTip = mix(vec3f(0.26, 0.145, 0.082), vec3f(0.15, 0.088, 0.052), smoothstep(0.50, 0.95, tone));
        var col = mix(slateBase, fawnMid, smoothstep(0.16, 0.48, hNorm));
        col = mix(col, mahogTip, smoothstep(0.54, 0.85, hNorm));
        let ventral = smoothstep(0.18, -0.46, pRoot.y);
        col = mix(col, col * vec3f(1.20, 1.14, 1.04) + vec3f(0.05, 0.035, 0.02), ventral * 0.42);
        out.albedo = col;
        out.rough = s.beta;
        out.compId = select(0, 1, partDip < 0.35);
    }
    out.density = density;
    out.tangent = tangent;
    return out;
}

fn gaussLobe(x: f32, b: f32) -> f32 {
    return exp(-0.5 * x * x / (b * b)) / (b * 2.5066283);
}

fn furShadeFibre(T: vec3f, N: vec3f, L: vec3f, V: vec3f, albedo: vec3f,
                 rough: f32, shadow: f32, scatter: f32, compId: i32) -> vec3f {
    let sI = clamp(dot(L, T), -1.0, 1.0);
    let sR = clamp(dot(V, T), -1.0, 1.0);
    let tI = asin(sI);
    let tR = asin(sR);
    let th = 0.5 * (tI + tR);

    let cI = sqrt(max(1.0 - sI * sI, 0.0));
    let cR = sqrt(max(1.0 - sR * sR, 0.0));

    let ndv = clamp(dot(N, V), 0.0, 1.0);
    let wrapNL = clamp((dot(N, L) + 0.46) / 1.46, 0.0, 1.0);
    let velvetGrazing = pow(1.0 - ndv, 2.8) * smoothstep(0.0, 0.28, ndv) * (0.30 + 0.70 * wrapNL);

    let rLobe = gaussLobe(th + 0.02, rough) * cI * cR * 0.22;
    let spec = (vec3f(0.40) + 0.60 * albedo) * clamp(rLobe, 0.0, 0.45);

    let tuftBreak = 0.55 + 0.45 * clamp(dot(T, N), 0.0, 1.0);
    let sheen = mix(albedo * 1.30 + vec3f(0.04), vec3f(0.82, 0.78, 0.72), 0.26) * velvetGrazing * 0.42 * tuftBreak;

    let diff = albedo * (0.70 * wrapNL + 0.30 * cI * wrapNL) * 0.92;

    let backRim = pow(clamp(dot(-L, V), 0.0, 1.0), 3.2) * pow(1.0 - ndv, 2.2);
    let trans = (albedo * 0.85 + vec3f(0.06)) * backRim * scatter * 0.38;

    return (diff + spec + sheen) * shadow + trans;
}

struct Lights {
    L1: vec3f,
    C1: vec3f,
    L2: vec3f,
    C2: vec3f,
    amb: vec3f,
};

fn getLights(mode: i32) -> Lights {
    var l: Lights;
    if (mode == 1) {
        l.L1 = normalize(vec3f(0.58, 0.72, 0.62));
        l.C1 = vec3f(1.55);
        l.L2 = normalize(vec3f(-0.70, 0.35, -0.45));
        l.C2 = vec3f(0.55);
        l.amb = vec3f(0.22);
    } else if (mode == 2) {
        l.L1 = normalize(vec3f(0.92, 0.18, -0.32));
        l.C1 = vec3f(2.15, 2.06, 1.94);
        l.L2 = normalize(vec3f(-0.65, 0.45, 0.55));
        l.C2 = vec3f(0.22, 0.24, 0.28);
        l.amb = vec3f(0.10);
    } else if (mode == 3) {
        l.L1 = normalize(vec3f(-0.22, 0.48, -0.88));
        l.C1 = vec3f(2.35, 2.25, 2.10);
        l.L2 = normalize(vec3f(0.55, 0.35, 0.75));
        l.C2 = vec3f(0.32, 0.34, 0.38);
        l.amb = vec3f(0.11);
    } else {
        l.L1 = normalize(vec3f(0.62, 0.74, 0.58));
        l.C1 = vec3f(1.68, 1.60, 1.48);
        l.L2 = normalize(vec3f(-0.72, 0.38, -0.58));
        l.C2 = vec3f(0.58, 0.64, 0.74);
        l.amb = vec3f(0.21, 0.21, 0.22);
    }
    return l;
}

fn studioBackdrop(ro: vec3f, rd: vec3f, s: FurSpec) -> vec3f {
    let g = clamp(rd.y * 0.5 + 0.5, 0.0, 1.0);
    let sky = mix(vec3f(0.21, 0.21, 0.22), vec3f(0.33, 0.34, 0.36), smoothstep(0.25, 0.9, g));
    if (rd.y < -0.001) {
        let tf = (-0.70 - ro.y) / rd.y;
        if (tf > 0.0 && tf < 18.0) {
            let fp = ro + rd * tf;
            let r2 = dot(fp.xz, fp.xz);
            let sh = 1.0 - 0.50 * exp(-r2 * 1.35);
            let flr = vec3f(0.245, 0.24, 0.23) * sh;
            return mix(sky, flr, exp(-tf * 0.14));
        }
    }
    return sky;
}

fn furRender(ro: vec3f, rd: vec3f, s: FurSpec, fc: vec2f) -> vec3f {
    let bg = studioBackdrop(ro, rd, s);

    let bRad = 1.08 + s.furHeight;
    let b = dot(ro, rd);
    let c = dot(ro, ro) - bRad * bRad;
    let disc = b * b - c;
    if (disc < 0.0) { return bg; }
    let tNear = max(0.0, -b - sqrt(disc));
    let tFar = -b + sqrt(disc);
    if (tFar <= 0.0) { return bg; }

    var t = tNear;
    var hitEnv = false;
    for (var i: i32 = 0; i < 48; i = i + 1) {
        let d = furOuterBound(ro + rd * t, s);
        if (d < 0.0015) { hitEnv = true; break; }
        t += max(d * 0.85, 0.004);
        if (t > tFar) { break; }
    }
    if (!hitEnv) { return bg; }

    let rig = getLights(s.lightMode);
    let L1 = rig.L1;
    let C1 = rig.C1;
    let L2 = rig.L2;
    let C2 = rig.C2;
    let amb = rig.amb;

    let jitter = hash12(fc + fract(u.time) * 19.0);
    let stepBase = clamp(s.furHeight / 26.0, 0.0022, 0.0068);
    t += jitter * stepBase;

    var accum = vec3f(0.0);
    var trans = 1.0;
    var volSteps = 0;
    var hitSkin = false;
    var skinPos = vec3f(0.0);

    for (var i: i32 = 0; i < 72; i = i + 1) {
        volSteps = i;
        if (trans < 0.012 || t > tFar) { break; }
        let p = ro + rd * t;
        let dBase = furBaseSDF(p, s);

        if (dBase <= 0.0) {
            hitSkin = true;
            skinPos = p - rd * (dBase * 0.5);
            break;
        }
        if (dBase >= s.furHeight) {
            t += max((dBase - s.furHeight) * 0.75, stepBase * 1.5);
            continue;
        }

        let hNorm = clamp(dBase / max(s.furHeight, 1e-4), 0.0, 1.0);
        let n = baseNormal(p, s);

        let samp = furSample(p, n, dBase, hNorm, s);

        if (samp.density > 0.005) {
            let selfDepth = (1.0 - hNorm) * (1.15 * s.density);
            let nDotL1 = dot(n, L1);
            let bodyVis1 = smoothstep(-0.24, 0.28, nDotL1);
            let sh1 = exp(-2.15 * selfDepth / max(0.32, nDotL1 + 0.38)) * bodyVis1;
            let sh2 = exp(-1.55 * selfDepth) * smoothstep(-0.30, 0.35, dot(n, L2));
            let rimScatter = smoothstep(0.45, 0.98, hNorm) * (1.0 - 0.55 * selfDepth);

            let lit = furShadeFibre(samp.tangent, n, L1, -rd, samp.albedo, samp.rough, sh1, rimScatter, samp.compId) * C1
                    + furShadeFibre(samp.tangent, n, L2, -rd, samp.albedo, samp.rough, sh2, rimScatter * 0.45, samp.compId) * C2
                    + samp.albedo * amb * mix(0.28, 1.0, hNorm);

            let sigmaT = samp.density * 42.0 * (0.072 / max(s.furHeight, 0.02));
            let alpha = 1.0 - exp(-sigmaT * stepBase);
            accum += trans * alpha * lit;
            trans *= (1.0 - alpha);
        }

        t += stepBase;
    }

    if (hitSkin && trans > 0.008) {
        let n = baseNormal(skinPos, s);
        var skinCol: vec3f;
        if (s.colorMode == 1) {
            skinCol = vec3f(0.16);
        } else if (s.colorMode == 2) {
            skinCol = vec3f(0.16, 0.14, 0.13);
        } else {
            skinCol = vec3f(0.08, 0.085, 0.095);
        }
        let nl1 = max(dot(n, L1), 0.0);
        let nl2 = max(dot(n, L2), 0.0);
        let skinLit = skinCol * (C1 * nl1 * 0.28 + C2 * nl2 * 0.25 + amb * 0.35);
        accum += trans * skinLit;
        trans = 0.0;
    }

    return accum + trans * bg;
}

fn acesToneMap(x: vec3f) -> vec3f {
    return (x * (2.51 * x + 0.03)) / (x * (2.43 * x + 0.59) + 0.14);
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let res = max(u.res, vec2f(1.0));
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    var uv = (fc - 0.5 * res) / res.y;
    if (u.cam_mode == 1) { uv = uv * 0.4; }

    let ro = vec3f(0.42, 0.48, 2.55);
    let ta = vec3f(0.0);
    let fov = 34.0;

    let cw = normalize(ta - ro);
    let cu = normalize(cross(cw, vec3f(0.0, 1.0, 0.0)));
    let cv = cross(cu, cw);
    let fl = 0.5 / tan(radians(fov) * 0.5);
    let rd = normalize(cu * uv.x + cv * uv.y + cw * fl);

    let s = furSpecDefault();
    var col = furRender(ro, rd, s, fc);
    col = acesToneMap(max(col, vec3f(0.0)));
    col = pow(clamp(col, vec3f(0.0), vec3f(1.0)), vec3f(1.0 / 2.2));

    return finish(col);
}
