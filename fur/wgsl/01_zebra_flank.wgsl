// Zebra flank
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-fur-lib-01-zebra-flank
// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Ported from fur/lib/01_zebra_flank.glsl. Optional camera/coat uniforms are
// left at their on-page defaults; the standard Uniforms block supplies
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
const TAU: f32 = 6.28318530718;

struct FurSpec {
    furHeight: f32,
    layRatio: f32,
    strandFreq: f32,
    density: f32,
    beta: f32,
    cuticleTilt: f32,
    seed: f32,
    colorMode: i32,
    lightMode: i32,
    modeParam: f32,
};

fn furSpecDefault() -> FurSpec {
    var s: FurSpec;
    let lenMul = 1.0;
    let denMul = 1.0;
    s.furHeight = 0.030 * lenMul;
    s.layRatio = 2.85;
    s.strandFreq = 64.0 * pow(denMul, 0.35);
    s.density = denMul;
    s.beta = 0.115;
    s.cuticleTilt = 0.052;
    s.seed = 0.0;
    s.colorMode = 0;
    s.lightMode = u.light_mode;
    s.modeParam = 0.0;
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
        p = p * 2.03 + vec3f(3.1, 1.7, 5.3);
        a *= 0.5;
    }
    return s;
}

fn furBaseSDF(p: vec3f, s: FurSpec) -> f32 {
    var q = p;
    q = vec3f(q.x, q.y - 0.055 * (1.0 - q.x * q.x), q.z);
    let r = vec3f(0.86, 0.52, 0.46);
    let qn = q / r;
    let k0 = length(qn);
    let k1 = length(qn / r);
    let dEll = k0 * (k0 - 1.0) / max(k1, 1e-4);
    let ribs = 0.004 * sin(q.x * 17.0 + q.y * 2.2) * exp(-q.y * q.y * 5.0);
    return dEll - ribs;
}

fn furOuterBound(p: vec3f, s: FurSpec) -> f32 {
    return furBaseSDF(p, s) - s.furHeight * 1.12;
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
    let whorl = 0.20 * sin(p.x * 2.2 - p.y * 1.5 + s.seed * 1.7);
    let desired = normalize(vec3f(0.84, -0.50 + whorl * 0.28, -0.15 * p.x));
    var t = desired - n * dot(desired, n);
    let tl = length(t);
    if (tl < 1e-4) {
        t = normalize(cross(n, vec3f(0.0, 1.0, 0.0)));
    } else {
        t /= tl;
    }
    return t;
}

fn zebraStripeAtRoot(pRoot: vec3f, s: FurSpec) -> f32 {
    let warp = 0.16 * (fbm3(pRoot * 2.6 + vec3f(s.seed, 1.3, 2.7)) - 0.5);
    let hipTilt = smoothstep(0.05, 0.72, pRoot.x) * 0.55 * pRoot.y;
    var phase = (pRoot.x * 4.6 + hipTilt + warp * 2.8) * PI;
    let forkZone = exp(-pow((pRoot.x - 0.10) * 3.8, 2.0)) * smoothstep(-0.08, 0.36, pRoot.y);
    phase += forkZone * 1.15 * sin(pRoot.y * 5.5 + 0.4);
    let wave = sin(phase);
    let bias = mix(-0.08, 0.08, smoothstep(-0.42, 0.42, pRoot.y));
    let stripe = smoothstep(-0.18 + bias, 0.18 + bias, wave);
    let shadowStripe = s.modeParam * 0.38 * smoothstep(0.55, 0.95, -sin(phase * 2.0)) * (1.0 - stripe);
    return clamp(stripe + shadowStripe, 0.0, 1.0);
}

struct Strand {
    dist: f32,
    cellRnd: vec3f,
};

fn nearestStrand3D(uvw: vec3f, n: vec3f, jitter: f32) -> Strand {
    let i = floor(uvw);
    let f = uvw - i;
    var md = 8.0;
    var bestR = vec3f(0.5);
    for (var z: i32 = -1; z <= 1; z = z + 1) {
        for (var y: i32 = -1; y <= 1; y = y + 1) {
            for (var x: i32 = -1; x <= 1; x = x + 1) {
                let g = vec3f(f32(x), f32(y), f32(z));
                let r = hash33(i + g);
                let d = g + 0.5 + jitter * (r - 0.5) - f;
                let dt = d - n * dot(d, n);
                let l2 = dot(dt, dt) + 0.25 * dot(d, n) * dot(d, n);
                if (l2 < md) {
                    md = l2;
                    bestR = r;
                }
            }
        }
    }
    var out: Strand;
    out.dist = sqrt(md);
    out.cellRnd = bestR;
    return out;
}

struct Sample {
    albedo: vec3f,
    density: f32,
    tangent: vec3f,
    rough: f32,
    compId: i32,
};

fn furSample(p: vec3f, n: vec3f, h: f32, hNorm: f32, s: FurSpec) -> Sample {
    let flow = furFlowDir(p, n, s);
    let bitan = normalize(cross(n, flow));

    let curveBack = h * s.layRatio * (0.62 + 0.38 * hNorm);
    let pRoot = p - flow * curveBack;

    let stripeMask = zebraStripeAtRoot(pRoot, s);
    let heightVar = 1.0 + 0.06 * stripeMask;

    var uvw = pRoot * s.strandFreq;
    uvw += 0.22 * (vnoise3(pRoot * 16.0 + s.seed) - 0.5) * bitan;

    let st = nearestStrand3D(uvw, n, 0.80);
    let rnd1 = st.cellRnd;

    let len1 = (0.72 + 0.34 * rnd1.x) * heightVar;
    let rad1 = mix(0.52, 0.07, clamp(hNorm / max(len1, 0.05), 0.0, 1.0));
    let occ1 = select(0.0, smoothstep(rad1 + 0.16, rad1 - 0.10, st.dist), hNorm < len1);

    let micro = vnoise3((pRoot - flow * h * 0.8) * (s.strandFreq * 1.85) + vec3f(7.1, 3.3, 5.9));
    let occ2 = smoothstep(0.32, 0.78, micro) * smoothstep(1.0, 0.25, hNorm) * 0.82;

    let basePack = smoothstep(0.42, 0.04, hNorm) * 0.85;
    var density = clamp(max(max(occ1, occ2), basePack), 0.0, 1.0);
    density *= smoothstep(1.02, 0.82, hNorm);
    density *= clamp(s.density, 0.35, 2.0);

    let lift = mix(0.38, 0.13, hNorm);
    let tangent = normalize(flow + n * lift + bitan * ((rnd1.y - 0.5) * 0.14));

    let hairTone = mix(rnd1.z, micro, 0.45);

    var out: Sample;
    if (s.colorMode == 1) {
        let v = mix(0.36, 0.56, hairTone) * mix(0.74, 1.04, hNorm);
        out.albedo = vec3f(v);
        out.rough = s.beta;
        out.compId = 0;
    } else if (s.colorMode == 2) {
        let baseU = mix(vec3f(0.32, 0.27, 0.22), vec3f(0.46, 0.40, 0.34), hairTone);
        out.albedo = baseU * mix(0.76, 1.05, hNorm);
        out.rough = s.beta;
        out.compId = 0;
    } else {
        let darkCol = mix(vec3f(0.028, 0.025, 0.023), vec3f(0.055, 0.046, 0.040), hairTone);
        let lightCol = mix(vec3f(0.70, 0.67, 0.61), vec3f(0.84, 0.81, 0.75), hairTone);
        out.albedo = mix(lightCol, darkCol, stripeMask);
        out.albedo *= mix(0.72, 1.02, hNorm);
        out.rough = mix(s.beta * 1.08, s.beta * 0.86, stripeMask);
        out.compId = select(0, 1, stripeMask > 0.5);
    }
    out.density = density;
    out.tangent = tangent;
    return out;
}

fn gaussLobe(x: f32, b: f32) -> f32 {
    return exp(-0.5 * x * x / (b * b)) / (b * 2.5066283);
}

fn fibrePigment(c: vec3f, beta: f32) -> vec3f {
    let b2 = beta * beta;
    let k = 5.969 - 0.215 * beta + 2.532 * b2 - 10.73 * b2 * beta + 5.574 * b2 * b2;
    let l = log(clamp(c, vec3f(1e-4), vec3f(0.999))) / k;
    return l * l;
}

fn furShadeFibre(T: vec3f, N: vec3f, L: vec3f, V: vec3f, albedo: vec3f,
                 rough: f32, shadow: f32, scatter: f32, compId: i32) -> vec3f {
    let sI = clamp(dot(L, T), -1.0, 1.0);
    let sR = clamp(dot(V, T), -1.0, 1.0);
    let tI = asin(sI);
    let tR = asin(sR);
    let th = 0.5 * (tI + tR);
    let td = 0.5 * (tI - tR);

    let Lp = L - T * sI;
    let Vp = V - T * sR;
    let cphi = clamp(dot(Lp, Vp) * inverseSqrt(max(dot(Lp, Lp) * dot(Vp, Vp), 1e-8)), -1.0, 1.0);
    let chalf = sqrt(0.5 + 0.5 * cphi);
    let shalf = sqrt(0.5 - 0.5 * cphi);
    let cd = max(cos(td), 0.28);
    let cI = sqrt(max(1.0 - sI * sI, 0.0));
    let norm = cI / (cd * cd);

    let F = 0.046 + 0.954 * pow(clamp(1.0 - cd * chalf, 0.0, 1.0), 5.0);
    let sigma = fibrePigment(albedo, rough);
    let ct = sqrt(max(1.0 - (1.0 - cd * cd) / 2.4, 0.22));
    let A1 = exp(-sigma * (0.85 + 0.35 * chalf * chalf) / ct);

    let tilt = 0.052;
    let R = vec3f(F * 0.30 * chalf * gaussLobe(th + 2.0 * tilt, rough)) * norm;
    let nTT = exp(-8.0 * chalf * chalf) * 0.45 + pow(shalf, 16.0) * 0.7;
    let TT = (1.0 - F) * (1.0 - F) * A1 * sqrt(A1) * 0.35 * nTT * gaussLobe(th - tilt, 0.6 * rough + 0.04) * norm;
    let TRT = (1.0 - F) * (1.0 - F) * 0.14 * A1 * A1 * (0.4 + 0.6 * chalf) * gaussLobe(th - 3.0 * tilt, 2.0 * rough) * norm;

    let nl = clamp((dot(N, L) + 0.35) / 1.35, 0.0, 1.0);
    let diff = albedo * (0.55 * nl + 0.45 * cI * nl) * 0.85;

    let spec = clamp(R * 1.45 + TRT, vec3f(0.0), vec3f(1.95)) * 0.65;
    let trans = clamp(TT, vec3f(0.0), vec3f(1.2)) * scatter;

    return (diff * shadow + spec * shadow + trans);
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
        l.C1 = vec3f(2.10, 2.02, 1.90);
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
        l.amb = vec3f(0.20, 0.21, 0.23);
    }
    return l;
}

fn studioBackdrop(ro: vec3f, rd: vec3f, s: FurSpec) -> vec3f {
    let g = clamp(rd.y * 0.5 + 0.5, 0.0, 1.0);
    let sky = mix(vec3f(0.20, 0.20, 0.21), vec3f(0.32, 0.33, 0.35), smoothstep(0.25, 0.9, g));
    if (rd.y < -0.001) {
        let tf = (-0.64 - ro.y) / rd.y;
        if (tf > 0.0 && tf < 18.0) {
            let fp = ro + rd * tf;
            let r2 = dot(fp.xz, fp.xz);
            let sh = 1.0 - 0.48 * exp(-r2 * 1.25);
            let flr = vec3f(0.24, 0.235, 0.225) * sh;
            let fog = exp(-tf * 0.14);
            return mix(sky, flr, fog);
        }
    }
    return sky;
}

fn furRender(ro: vec3f, rd: vec3f, s: FurSpec, fc: vec2f) -> vec3f {
    let bg = studioBackdrop(ro, rd, s);

    let bRad = 1.12 + s.furHeight;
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

    let jitter = hash12(fc + fract(u.time) * 17.0);
    let stepBase = clamp(s.furHeight / 20.0, 0.0014, 0.005);
    t += jitter * stepBase;

    var accum = vec3f(0.0);
    var trans = 1.0;
    var volSteps = 0;
    var hitSkin = false;
    var skinPos = vec3f(0.0);

    for (var i: i32 = 0; i < 64; i = i + 1) {
        volSteps = i;
        if (trans < 0.015 || t > tFar) { break; }
        let p = ro + rd * t;
        let dBase = furBaseSDF(p, s);

        if (dBase <= 0.0) {
            hitSkin = true;
            skinPos = p - rd * (dBase * 0.5);
            break;
        }
        if (dBase > s.furHeight * 1.15) {
            t += max((dBase - s.furHeight) * 0.75, stepBase * 1.5);
            continue;
        }

        let hNorm = clamp(dBase / max(s.furHeight, 1e-4), 0.0, 1.0);
        let n = baseNormal(p, s);

        let samp = furSample(p, n, dBase, hNorm, s);

        if (samp.density > 0.005) {
            let selfDepth = (1.0 - hNorm) * s.density;
            let nDotL1 = dot(n, L1);
            let bodyVis1 = smoothstep(-0.22, 0.25, nDotL1);
            let sh1 = exp(-1.65 * selfDepth / max(0.30, nDotL1 + 0.35)) * bodyVis1;
            let sh2 = exp(-1.25 * selfDepth) * smoothstep(-0.30, 0.35, dot(n, L2));

            let rimScatter = smoothstep(0.35, 0.95, hNorm) * (1.0 - 0.65 * selfDepth);

            var lit = furShadeFibre(samp.tangent, n, L1, -rd, samp.albedo, samp.rough, sh1, rimScatter, samp.compId) * C1
                    + furShadeFibre(samp.tangent, n, L2, -rd, samp.albedo, samp.rough, sh2, rimScatter * 0.5, samp.compId) * C2
                    + samp.albedo * amb * mix(0.45, 1.0, hNorm);

            let sigmaT = samp.density * 52.0 * (0.030 / max(s.furHeight, 0.010));
            let alpha = 1.0 - exp(-sigmaT * stepBase);
            accum += trans * alpha * lit;
            trans *= (1.0 - alpha);
        }

        t += stepBase;
    }

    if (hitSkin && trans > 0.01) {
        let n = baseNormal(skinPos, s);
        let st = zebraStripeAtRoot(skinPos, s);
        var skinCol: vec3f;
        if (s.colorMode == 1) {
            skinCol = vec3f(0.22);
        } else if (s.colorMode == 2) {
            skinCol = vec3f(0.18, 0.15, 0.12);
        } else {
            skinCol = mix(vec3f(0.28, 0.25, 0.23), vec3f(0.03, 0.028, 0.026), st);
        }
        let nl1 = max(dot(n, L1), 0.0);
        let nl2 = max(dot(n, L2), 0.0);
        var skinLit = skinCol * (C1 * nl1 * 0.35 + C2 * nl2 * 0.30 + amb * 0.45);
        accum += trans * skinLit;
        trans = 0.0;
    }

    return accum + trans * bg;
}

fn acesToneMap(x: vec3f) -> vec3f {
    let a = 2.51;
    let b = 0.03;
    let c = 2.43;
    let d = 0.59;
    let e = 0.14;
    return clamp((x * (a * x + b)) / (x * (c * x + d) + e), vec3f(0.0), vec3f(1.0));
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

    let fw = normalize(ta - ro);
    let rt = normalize(cross(fw, vec3f(0.0, 1.0, 0.0)));
    let up = cross(rt, fw);
    let fl = 0.5 / tan(radians(fov) * 0.5);
    let rd = normalize(rt * uv.x + up * uv.y + fw * fl);

    let s = furSpecDefault();
    var col = furRender(ro, rd, s, fc);

    col = acesToneMap(col);
    col = pow(max(col, vec3f(0.0)), vec3f(1.0 / 2.2));

    return finish(col);
}
