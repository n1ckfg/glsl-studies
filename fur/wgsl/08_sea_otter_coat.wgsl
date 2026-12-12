// Sea otter coat
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-fur-lib-08-sea-otter-coat
// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Ported from fur/lib/08_sea_otter_coat.glsl. Optional camera/coat uniforms are
// left at their on-page dry defaults; the standard Uniforms block supplies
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
    underRatio: f32,
    strandFreq: f32,
    clumpFreq: f32,
    clumpAmt: f32,
    sheenAmt: f32,
    density: f32,
    betaDry: f32,
    betaWet: f32,
    seed: f32,
    colorMode: i32,
    lightMode: i32,
};

fn furSpecDefault() -> FurSpec {
    var s: FurSpec;
    s.furHeight = 0.082;
    s.underRatio = 0.74;
    s.strandFreq = 135.0;
    s.clumpFreq = 9.5;
    s.clumpAmt = 0.0;
    s.sheenAmt = 0.0;
    s.density = 1.0;
    s.betaDry = 0.28;
    s.betaWet = 0.095;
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
fn hash22(p: vec2f) -> vec2f {
    var q = fract(vec3f(p.xyx) * vec3f(0.1031, 0.1030, 0.0973));
    q = q + vec3f(dot(q, q.yzx + 33.33));
    return fract((q.xx + q.yz) * q.zy);
}
fn hash33(q_in: vec3f) -> vec3f {
    var q = fract(q_in * vec3f(0.1031, 0.1030, 0.0973));
    q = q + vec3f(dot(q, q.yxz + 33.33));
    return fract((q.xxy + q.yxx) * q.zyx);
}
fn vnoise2(p: vec2f) -> f32 {
    let i = floor(p);
    var f = p - i;
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash12(i), hash12(i + vec2f(1.0, 0.0)), f.x),
               mix(hash12(i + vec2f(0.0, 1.0)), hash12(i + vec2f(1.0, 1.0)), f.x), f.y);
}
fn fbm2(p_in: vec2f) -> f32 {
    var a = 0.5;
    var s = 0.0;
    var p = p_in;
    let m = mat2x2f(1.6, 1.2, -1.2, 1.6);
    for (var i: i32 = 0; i < 4; i = i + 1) {
        s += a * vnoise2(p);
        p = m * p;
        a *= 0.5;
    }
    return s;
}

struct Clump {
    values: vec4f,
    toCenter: vec3f,
};

fn voronoiClump3D(x: vec3f, jitter: f32) -> Clump {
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
                let r = g + 0.5 + jitter * (hash33(n + g) - 0.5) - f;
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
    let f1 = sqrt(md);
    let edge = sqrt(md2) - f1;
    let cid = hash33(n + mg);
    var out: Clump;
    out.values = vec4f(f1, edge, cid.x, cid.y);
    out.toCenter = mr;
    return out;
}

fn furBaseSDF(p: vec3f, s: FurSpec) -> f32 {
    let r = vec3f(0.88, 0.58, 0.56);
    let qn = p / r;
    let k0 = length(qn);
    let k1 = length(qn / r);
    let dEll = k0 * (k0 - 1.0) / max(k1, 1e-4);
    let swell = 0.008 * sin(p.x * 3.8 + 0.4) * exp(-p.y * p.y * 2.5);
    return dEll - swell;
}

fn furOuterBound(p: vec3f, s: FurSpec) -> f32 {
    return furBaseSDF(p, s) - s.furHeight * 1.15;
}

fn baseNormal(p: vec3f, s: FurSpec) -> vec3f {
    let e = vec2f(1.8e-3, -1.8e-3);
    return normalize(
        e.xyy * furBaseSDF(p + e.xyy, s) +
        e.yyx * furBaseSDF(p + e.yyx, s) +
        e.yxy * furBaseSDF(p + e.yxy, s) +
        e.xxx * furBaseSDF(p + e.xxx, s));
}

fn furFlowDir(p: vec3f, n: vec3f, s: FurSpec) -> vec3f {
    let swirl = 0.16 * sin(p.x * 2.6 + p.z * 2.1 + s.seed * 1.9);
    let desired = normalize(vec3f(0.56, -0.80 + swirl * 0.35, -0.14 * p.x));
    var t = desired - n * dot(desired, n);
    let tl = length(t);
    if (tl < 1e-4) {
        t = normalize(cross(n, vec3f(0.0, 0.0, 1.0)));
    } else {
        t /= tl;
    }
    return t;
}

struct FineStrand { dist: f32, rnd: vec2f };

fn nearestFineStrand(uv: vec2f, jitter: f32) -> FineStrand {
    let i = floor(uv);
    let f = uv - i;
    var md = 8.0;
    var bestR = vec2f(0.5);
    for (var y: i32 = -1; y <= 1; y = y + 1) {
        for (var x: i32 = -1; x <= 1; x = x + 1) {
            let g = vec2f(f32(x), f32(y));
            let r = hash22(i + g);
            let d = g + 0.5 + jitter * (r - 0.5) - f;
            let l2 = dot(d, d);
            if (l2 < md) {
                md = l2;
                bestR = r;
            }
        }
    }
    var out: FineStrand;
    out.dist = sqrt(md);
    out.rnd = bestR;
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

    let layRatio = mix(1.15, 2.25, s.clumpAmt);
    let pRoot = p - flow * (h * layRatio * (0.55 + 0.45 * hNorm));

    var clumpCoord = pRoot * s.clumpFreq + vec3f(s.seed * 2.3, 0.0, s.seed * 1.7);
    clumpCoord -= flow * dot(clumpCoord, flow) * 0.52;
    let cl = voronoiClump3D(clumpCoord, 0.85);
    let toCenter = cl.toCenter;
    let cDist = cl.values.x;
    let cEdge = cl.values.y;
    let cLenVar = mix(0.76, 1.12, cl.values.z);

    let pullProfile = smoothstep(0.18, 0.92, hNorm) * s.clumpAmt;
    let clumpRadius = mix(1.35, mix(0.62, 0.10, pow(hNorm, 1.05)), s.clumpAmt);
    let wetClumpMask = smoothstep(clumpRadius + 0.12, clumpRadius - 0.10, cDist);
    let partCrease = mix(1.0, smoothstep(0.04, 0.32, cEdge), pullProfile * 0.94);

    let theta = atan2(pRoot.x, pRoot.z);
    let Nwrap = floor(s.strandFreq * 0.72 + 0.5);
    var stUV = vec2f((theta / TAU + 0.5) * Nwrap, pRoot.y * s.strandFreq * 0.42);
    let pullUV = vec2f(dot(toCenter, bitan), dot(toCenter, flow)) * (pullProfile * 2.4);
    stUV -= pullUV;

    let us = nearestFineStrand(stUV, 0.88);
    let dU = us.dist;
    let rndU = us.rnd;
    let uLen = s.underRatio * mix(0.86, 1.08, rndU.x) * mix(1.0, cLenVar, s.clumpAmt * 0.7);
    let uRad = mix(0.56, 0.12, clamp(hNorm / max(uLen, 0.05), 0.0, 1.0));
    let uStrand = select(0.0, smoothstep(uRad + 0.20, uRad - 0.12, dU), hNorm < uLen);
    let uPlush = smoothstep(s.underRatio * 1.02, 0.08, hNorm) * mix(0.92, 0.48, s.clumpAmt);
    var uOcc = max(uStrand * 0.92, uPlush);
    uOcc *= mix(1.0, wetClumpMask * partCrease, smoothstep(0.14, 0.56, hNorm) * s.clumpAmt);

    let gs = nearestFineStrand(stUV * 0.54 + vec2f(19.3, 11.7), 0.85);
    let dG = gs.dist;
    let rndG = gs.rnd;
    let gLen = mix(0.76, 1.06, rndG.x) * mix(1.0, cLenVar, s.clumpAmt);
    let gRad = mix(0.38, 0.06, clamp(hNorm / max(gLen, 0.05), 0.0, 1.0));
    var gOcc = select(0.0, smoothstep(gRad + 0.14, gRad - 0.08, dG) * step(0.32, rndG.y), hNorm < gLen);
    gOcc *= mix(1.0, wetClumpMask, s.clumpAmt * 0.90);

    let isGuard = (gOcc > uOcc * 0.62) && (hNorm > 0.36);
    var density = clamp(max(uOcc, gOcc) * smoothstep(1.03, 0.84, hNorm) * s.density, 0.0, 1.0);

    let clumpPullDir = select(vec3f(0.0), normalize(toCenter - n * dot(toCenter, n)), length(toCenter) > 1e-4);
    let lift = mix(mix(0.68, 0.34, hNorm), mix(0.36, 0.10, hNorm), s.clumpAmt);
    let baseTan = normalize(flow + n * lift + bitan * ((rndU.y - 0.5) * mix(0.36, 0.12, s.clumpAmt)));
    let tangent = normalize(baseTan + clumpPullDir * (pullProfile * 0.42));

    let localWetFilm = s.sheenAmt * smoothstep(0.18, 0.68, hNorm);
    let rough = mix(s.betaDry, s.betaWet, localWetFilm);

    let tone = select(rndU.y, rndG.y, isGuard);
    let underCol = mix(vec3f(0.085, 0.056, 0.038), vec3f(0.165, 0.115, 0.080), tone);
    let guardCol = mix(vec3f(0.14, 0.10, 0.072), vec3f(0.34, 0.28, 0.22), smoothstep(0.55, 0.98, hNorm) * tone);
    var col = select(underCol, guardCol, isGuard);
    col *= mix(0.58, 1.06, hNorm);
    col *= mix(1.0, 0.48, localWetFilm);

    var out: Sample;
    out.albedo = col;
    out.density = density;
    out.tangent = tangent;
    out.rough = rough;
    out.compId = select(0, 1, isGuard);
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

    let wetFilm = clamp((0.28 - rough) / 0.185, 0.0, 1.0);

    let F = 0.045 + 0.955 * pow(clamp(1.0 - cd * chalf, 0.0, 1.0), 5.0);
    let sigma = fibrePigment(albedo, max(rough, 0.14));
    let ct = sqrt(max(1.0 - (1.0 - cd * cd) / 2.4, 0.22));
    let A1 = exp(-sigma * (0.85 + 0.35 * chalf * chalf) / ct);

    let tilt = 0.040;
    let R_dry = vec3f(F * 0.22 * chalf * gaussLobe(th + 2.0 * tilt, max(rough, 0.20))) * norm;
    let Fw = 0.035 + 0.965 * pow(clamp(1.0 - max(dot(N, V), 0.0), 0.0, 1.0), 3.6);
    let R_wet = vec3f((0.40 * F + 0.60 * Fw) * 0.92 * chalf * gaussLobe(th + tilt, 0.078)) * norm;
    let R = mix(R_dry, R_wet, wetFilm);

    let nTT = exp(-8.0 * chalf * chalf) * 0.45 + pow(shalf, 16.0) * 0.65;
    let TT = (1.0 - F) * (1.0 - F) * A1 * sqrt(A1) * 0.32 * nTT * gaussLobe(th - tilt, 0.65 * rough + 0.05) * norm;
    let TRT = (1.0 - F) * (1.0 - F) * 0.12 * A1 * A1 * (0.4 + 0.6 * chalf) * gaussLobe(th - 3.0 * tilt, 2.0 * max(rough, 0.16)) * norm;

    let nl = clamp((dot(N, L) + 0.42) / 1.42, 0.0, 1.0);
    let velvetRim = pow(1.0 - clamp(dot(N, V), 0.0, 1.0), 2.4) * (1.0 - wetFilm) * 0.32;
    let diff = albedo * ((0.52 * nl + 0.48 * cI * nl) * 0.92 + velvetRim * nl);

    let spec = clamp(R + TRT, vec3f(0.0), vec3f(2.25)) * mix(0.42, 1.25, wetFilm);
    let trans = clamp(TT, vec3f(0.0), vec3f(1.1)) * scatter;

    return (diff + spec) * shadow + trans;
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
        l.C1 = vec3f(2.15, 2.05, 1.92);
        l.L2 = normalize(vec3f(-0.65, 0.45, 0.55));
        l.C2 = vec3f(0.24, 0.26, 0.30);
        l.amb = vec3f(0.10);
    } else if (mode == 3) {
        l.L1 = normalize(vec3f(-0.22, 0.48, -0.88));
        l.C1 = vec3f(2.40, 2.30, 2.15);
        l.L2 = normalize(vec3f(0.55, 0.35, 0.75));
        l.C2 = vec3f(0.32, 0.34, 0.38);
        l.amb = vec3f(0.11);
    } else {
        l.L1 = normalize(vec3f(0.62, 0.74, 0.58));
        l.C1 = vec3f(1.68, 1.60, 1.48);
        l.L2 = normalize(vec3f(-0.72, 0.38, -0.58));
        l.C2 = vec3f(0.58, 0.64, 0.74);
        l.amb = vec3f(0.21, 0.22, 0.24);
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
            let sh = 1.0 - 0.46 * exp(-r2 * 1.15);
            let flr = vec3f(0.245, 0.24, 0.23) * sh;
            return mix(sky, flr, exp(-tf * 0.14));
        }
    }
    return sky;
}

fn furRender(ro: vec3f, rd: vec3f, s: FurSpec, fc: vec2f) -> vec3f {
    let bg = studioBackdrop(ro, rd, s);

    let bRad = 1.08 + s.furHeight * 1.2;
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
        if (d < 0.0018) { hitEnv = true; break; }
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
    let stepBase = clamp(s.furHeight / 24.0, 0.0024, 0.0068);
    t += jitter * stepBase;

    var accum = vec3f(0.0);
    var trans = 1.0;
    var hitSkin = false;
    var skinPos = vec3f(0.0);

    for (var i: i32 = 0; i < 72; i = i + 1) {
        if (trans < 0.015 || t > tFar) { break; }
        let p = ro + rd * t;
        let dBase = furBaseSDF(p, s);

        if (dBase <= 0.0) {
            hitSkin = true;
            skinPos = p - rd * (dBase * 0.5);
            break;
        }
        if (dBase > s.furHeight * 1.16) {
            t += max((dBase - s.furHeight) * 0.75, stepBase * 1.5);
            continue;
        }

        let hNorm = clamp(dBase / max(s.furHeight, 1e-4), 0.0, 1.0);
        let n = baseNormal(p, s);
        let samp = furSample(p, n, dBase, hNorm, s);

        if (samp.density > 0.005) {
            let selfDepth = (1.0 - hNorm) * s.density;
            let nDotL1 = dot(n, L1);
            let bodyVis1 = smoothstep(-0.22, 0.26, nDotL1);
            let valleyOcc = mix(1.0, 0.55 + 0.45 * smoothstep(0.18, 0.85, hNorm), s.clumpAmt);
            let sh1 = exp(-1.85 * selfDepth / max(0.32, nDotL1 + 0.36)) * bodyVis1 * valleyOcc;
            let sh2 = exp(-1.35 * selfDepth) * smoothstep(-0.30, 0.36, dot(n, L2)) * valleyOcc;
            let rimScatter = smoothstep(0.32, 0.96, hNorm) * (1.0 - 0.6 * selfDepth);

            let lit = furShadeFibre(samp.tangent, n, L1, -rd, samp.albedo, samp.rough, sh1, rimScatter, samp.compId) * C1
                    + furShadeFibre(samp.tangent, n, L2, -rd, samp.albedo, samp.rough, sh2, rimScatter * 0.45, samp.compId) * C2
                    + samp.albedo * amb * mix(0.35, 1.0, hNorm) * valleyOcc;

            let sigmaT = samp.density * 54.0 * (0.082 / max(s.furHeight, 0.02));
            let alpha = 1.0 - exp(-sigmaT * stepBase);
            accum += trans * alpha * lit;
            trans *= (1.0 - alpha);
        }

        t += stepBase;
    }

    if (hitSkin && trans > 0.01) {
        let n = baseNormal(skinPos, s);
        let skinCol = vec3f(0.045, 0.032, 0.024);
        let nl1 = max(dot(n, L1), 0.0);
        let nl2 = max(dot(n, L2), 0.0);
        let skinLit = skinCol * (C1 * nl1 * 0.28 + C2 * nl2 * 0.22 + amb * 0.35);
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
    let s = furSpecDefault();
    let res = max(u.res, vec2f(1.0));
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    var uv = (fc - 0.5 * res) / res.y;
    if (u.cam_mode == 1) { uv = uv * 0.4; }

    let ro = vec3f(0.36, 0.44, 2.22);
    let ta = vec3f(0.0);
    let fov = 34.0;

    let ww = normalize(ta - ro);
    let uu = normalize(cross(ww, vec3f(0.0, 1.0, 0.0)));
    let vv = cross(uu, ww);
    let fl = 0.5 / tan(radians(fov) * 0.5);
    let rd = normalize(uv.x * uu + uv.y * vv + fl * ww);

    var col = furRender(ro, rd, s, fc);
    col = acesToneMap(col);
    col = pow(col, vec3f(1.0 / 2.2));

    return finish(col);
}
