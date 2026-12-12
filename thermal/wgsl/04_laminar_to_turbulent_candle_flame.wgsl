// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Laminar-to-turbulent candle flame. Ported from
// thermal/lib/04_laminar_to_turbulent_candle_flame.glsl. The GLSL study
// declares only the five core uniforms, so the 32-byte Uniforms block covers it.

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

const MAT_BENCH: f32 = 0.0;
const MAT_WAX: f32 = 1.0;
const MAT_POOL: f32 = 2.0;
const MAT_WICK: f32 = 3.0;
const PI: f32 = 3.14159265359;

fn hash12(p: vec2f) -> f32 {
    var p3 = fract(vec3f(p.x, p.y, p.x) * 0.1031);
    p3 = p3 + vec3f(dot(p3, p3.yzx + 33.33));
    return fract((p3.x + p3.y) * p3.z);
}

fn hash13(p3_in: vec3f) -> f32 {
    var p3 = fract(p3_in * 0.1031);
    p3 = p3 + vec3f(dot(p3, p3.zyx + 31.32));
    return fract((p3.x + p3.y) * p3.z);
}

fn ign(p: vec2f) -> f32 {
    return fract(52.9829189 * fract(dot(p, vec2f(0.06711056, 0.00583715))));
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

fn fbm3(p_in: vec3f) -> f32 {
    var v = 0.0;
    var a = 0.5;
    let m = mat3x3f(
         0.00,  0.80,  0.60,
        -0.80,  0.36, -0.48,
        -0.60, -0.48,  0.64
    );
    var p = p_in;
    for (var i: i32 = 0; i < 4; i = i + 1) {
        v = v + a * noise3(p);
        p = m * p * 2.03 + vec3f(17.1, 31.7, 11.3);
        a = a * 0.5;
    }
    return v;
}

fn noise2(p: vec2f) -> f32 {
    let i = floor(p);
    var f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    let a = hash12(i);
    let b = hash12(i + vec2f(1.0, 0.0));
    let c = hash12(i + vec2f(0.0, 1.0));
    let d = hash12(i + vec2f(1.0, 1.0));
    return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

fn smin(a: f32, b: f32, k: f32) -> f32 {
    let h = clamp(0.5 + 0.5 * (b - a) / k, 0.0, 1.0);
    return mix(b, a, h) - k * h * (1.0 - h);
}

fn smax(a: f32, b: f32, k: f32) -> f32 {
    return -smin(-a, -b, k);
}

fn sdCapsule(p: vec3f, a: vec3f, b: vec3f, r: f32) -> f32 {
    let pa = p - a;
    let ba = b - a;
    let h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
    return length(pa - ba * h) - r;
}

fn flameFlicker(t: f32, turb: f32) -> f32 {
    let calm = 0.025 * sin(t * 3.1) + 0.015 * sin(t * 7.4 + 1.2);
    let gust = 0.12 * sin(t * 11.3) + 0.08 * sin(t * 17.9 + 0.7) + 0.06 * sin(t * 5.7 - 2.1);
    return 1.0 + calm + turb * gust;
}

fn flameCenterline(h: f32, t: f32, turb: f32) -> vec2f {
    let hc = max(h, 0.0);
    let calmSway = vec2f(
        0.012 * sin(t * 2.3 - hc * 2.5),
        0.008 * cos(t * 1.9 - hc * 2.1)
    ) * pow(hc, 1.3);

    let draftGust = 0.65 + 0.35 * sin(t * 3.4) * cos(t * 1.7 + 0.6);
    let lean = vec2f(0.24 * draftGust, -0.07 * draftGust) * pow(hc, 1.55);

    let wavePhase = hc * 6.8 - t * 10.5;
    let wave = vec2f(
        0.075 * sin(wavePhase) + 0.035 * sin(wavePhase * 1.9 + 1.4),
        0.055 * cos(wavePhase * 0.85 - 0.8) + 0.025 * sin(wavePhase * 2.1)
    ) * pow(hc, 1.25);

    return calmSway + turb * (lean + wave);
}

fn sdWick(p: vec3f) -> f32 {
    let w0 = vec3f(0.000, 1.18, 0.000);
    let w1 = vec3f(0.008, 1.33, 0.004);
    let w2 = vec3f(0.024, 1.46, 0.010);
    let w3 = vec3f(0.048, 1.545, 0.014);

    var d = sdCapsule(p, w0, w1, 0.025);
    d = smin(d, sdCapsule(p, w1, w2, 0.022), 0.012);
    d = smin(d, sdCapsule(p, w2, w3, 0.018), 0.012);

    let dTip = length(p - w3) - 0.0255;
    d = smin(d, dTip, 0.010);

    if (d < 0.05 && p.y > 1.19 && p.y < 1.525) {
        let cAxis = mix(w0.xz, w3.xz, clamp((p.y - 1.18) / 0.365, 0.0, 1.0));
        let rel = p.xz - cAxis;
        let ang = atan2(rel.y, rel.x);
        let braid = sin(3.0 * ang + p.y * 110.0) * sin(p.y * 55.0 - ang);
        let mask = smoothstep(1.20, 1.26, p.y) * smoothstep(1.53, 1.48, p.y);
        d = d - 0.0022 * braid * mask;
    }
    return d;
}

fn mapHero(p: vec3f) -> vec2f {
    let r = length(p.xz);
    let ang = atan2(p.z, p.x);

    let rimWave = 0.042 * sin(2.0 * ang + 0.65)
                + 0.024 * cos(3.0 * ang - 1.15)
                + 0.012 * sin(5.0 * ang + 2.10);
    let topY = 1.37 + rimWave;

    let yNorm = clamp(p.y / 1.38, 0.0, 1.0);
    let baseRadius = 0.605 - 0.018 * yNorm + 0.012 * sin(yNorm * PI);
    let wallOrganic = 0.008 * sin(3.0 * ang + p.y * 2.4)
                    + 0.005 * cos(5.0 * ang - p.y * 3.8);

    let s1 = sin(0.5 * (ang - 0.85));
    let s2 = sin(0.5 * (ang + 1.75));
    let s3 = sin(0.5 * (ang - 2.35));
    let drip1 = exp(-(s1 * s1) * 58.0)
              * smoothstep(0.52, 0.88, p.y) * smoothstep(1.40, 1.22, p.y);
    let drip2 = exp(-(s2 * s2) * 72.0)
              * smoothstep(0.74, 1.05, p.y) * smoothstep(1.38, 1.24, p.y);
    let drip3 = exp(-(s3 * s3) * 85.0)
              * smoothstep(0.62, 0.96, p.y) * smoothstep(1.39, 1.25, p.y);
    let drips = 0.026 * drip1 + 0.022 * drip2 + 0.018 * drip3;

    let by1 = (p.y - 0.64) * 14.0;
    let by2 = (p.y - 0.84) * 16.0;
    let bead1 = exp(-(s1 * s1) * 90.0) * exp(-(by1 * by1)) * 0.016;
    let bead2 = exp(-(s2 * s2) * 110.0) * exp(-(by2 * by2)) * 0.013;

    let waxR = baseRadius + wallOrganic + drips + bead1 + bead2;

    let dCyl = vec2f(r - waxR, abs(p.y - 0.5 * topY) - 0.5 * topY);
    var dPillar = length(max(dCyl, vec2f(0.0))) + min(max(dCyl.x, dCyl.y), 0.0);
    dPillar = dPillar - 0.022;
    dPillar = smax(dPillar, -p.y, 0.014);

    var bowlP = p - vec3f(0.0, 1.44, 0.0);
    let bpxz = bowlP.xz * vec2f(1.0, 1.03);
    bowlP = vec3f(bpxz.x, bowlP.y, bpxz.y);
    let dBowl = length(bowlP * vec3f(1.0, 1.72, 1.0)) - 0.485;
    var dWax = smax(dPillar, -dBowl, 0.055);

    if (dWax < 0.08) {
        let waxGrain = (noise3(p * 18.0) - 0.5) * 0.0018;
        dWax = dWax + waxGrain;
    }

    let meniscus = 0.024 * smoothstep(0.24, 0.47, r);
    let poolH = 1.235 + meniscus;
    var dPool = max(p.y - poolH, r - 0.495);
    dPool = max(dPool, 1.05 - p.y);

    let dWick = sdWick(p);

    var res = vec2f(dWax, MAT_WAX);
    if (dPool < res.x) {
        res = vec2f(dPool, MAT_POOL);
    }
    if (dWick < res.x) {
        res = vec2f(dWick, MAT_WICK);
    }
    return res;
}

fn mapScene(p: vec3f) -> f32 {
    return min(p.y, mapHero(p).x);
}

fn calcNormalHero(p: vec3f) -> vec3f {
    let e = 0.0012;
    let k = vec2f(1.0, -1.0);
    return normalize(
        k.xyy * mapHero(p + k.xyy * e).x +
        k.yyx * mapHero(p + k.yyx * e).x +
        k.yxy * mapHero(p + k.yxy * e).x +
        k.xxx * mapHero(p + k.xxx * e).x
    );
}

fn softShadow(ro: vec3f, rd: vec3f, tMax: f32, k: f32) -> f32 {
    var res = 1.0;
    var t = 0.025;
    for (var i: i32 = 0; i < 44; i = i + 1) {
        let h = mapHero(ro + rd * t).x;
        res = min(res, k * h / t);
        if (res < 0.004 || t > tMax) { break; }
        t = t + max(h, 0.015);
    }
    return clamp(res, 0.0, 1.0);
}

fn calcAO(p: vec3f, n: vec3f) -> f32 {
    var occ = 0.0;
    var sca = 1.0;
    for (var i: i32 = 0; i < 5; i = i + 1) {
        let h = 0.02 + 0.08 * f32(i);
        let d = mapScene(p + h * n);
        occ = occ + (h - d) * sca;
        sca = sca * 0.72;
    }
    return clamp(1.0 - 1.85 * occ, 0.12, 1.0);
}

fn studioSky(rd: vec3f, lightMode: i32) -> vec3f {
    let up = clamp(rd.y, -1.0, 1.0);
    var baseSky = mix(vec3f(0.024, 0.025, 0.029), vec3f(0.052, 0.056, 0.066), smoothstep(-0.15, 0.75, up));

    if (lightMode == 1) {
        baseSky = vec3f(mix(0.06, 0.14, smoothstep(-0.2, 0.8, up)));
    } else if (lightMode == 3) {
        baseSky = mix(vec3f(0.022, 0.024, 0.030), vec3f(0.048, 0.054, 0.068), smoothstep(-0.15, 0.75, up));
    }

    let topBox = smoothstep(0.62, 0.88, rd.y) * smoothstep(0.65, 0.15, abs(rd.x)) * smoothstep(0.65, 0.15, abs(rd.z));

    let keyDir = normalize(vec3f(-0.75, 0.45, 0.48));
    let keyBox = smoothstep(0.84, 0.96, dot(rd, keyDir));

    let fillDir = normalize(vec3f(0.82, 0.30, 0.48));
    let fillBox = smoothstep(0.82, 0.96, dot(rd, fillDir));

    let backDir = normalize(vec3f(-0.10, 0.28, -0.95));
    let backBox = smoothstep(0.76, 0.95, dot(rd, backDir));

    let negFlagL = smoothstep(0.78, 0.93, dot(rd, normalize(vec3f(-0.92, -0.05, -0.38))));
    let negFlagR = smoothstep(0.78, 0.93, dot(rd, normalize(vec3f(0.92, -0.05, -0.38))));
    let negMask = 1.0 - 0.55 * max(negFlagL, negFlagR);

    var col = baseSky * negMask;
    if (lightMode == 0) {
        col = col + vec3f(0.32, 0.34, 0.38) * topBox * 0.45;
        col = col + vec3f(0.40, 0.42, 0.48) * keyBox * 0.38;
        col = col + vec3f(0.24, 0.30, 0.40) * fillBox * 0.35;
        col = col + vec3f(0.28, 0.32, 0.38) * backBox * 0.22;
    } else if (lightMode == 1) {
        col = col + vec3f(0.55) * topBox * 0.55;
        col = col + vec3f(0.70) * keyBox * 0.65;
        col = col + vec3f(0.32) * fillBox * 0.45;
    } else if (lightMode == 2) {
        let grazeDir = normalize(vec3f(-0.94, 0.18, 0.28));
        let grazeBox = smoothstep(0.86, 0.97, dot(rd, grazeDir));
        col = col + vec3f(0.95, 0.92, 0.88) * grazeBox * 0.72;
        col = col + vec3f(0.18, 0.21, 0.26) * topBox * 0.22;
    } else {
        col = col + vec3f(1.15, 1.08, 0.98) * backBox * 0.85;
        col = col + vec3f(0.22, 0.26, 0.34) * topBox * 0.28;
    }
    return col;
}

fn intersectBox(ro: vec3f, rd: vec3f, bMin: vec3f, bMax: vec3f) -> vec2f {
    let invD = 1.0 / (rd + vec3f(1e-7));
    let t0 = (bMin - ro) * invD;
    let t1 = (bMax - ro) * invD;
    let tsm = min(t0, t1);
    let tbg = max(t0, t1);
    let tNear = max(max(tsm.x, tsm.y), tsm.z);
    let tFar = min(min(tbg.x, tbg.y), tbg.z);
    return vec2f(tNear, tFar);
}

struct FlameResult {
    emit: vec3f,
    trans: f32,
};

fn renderFlameVolume(ro: vec3f, rd: vec3f, tMax: f32, t: f32, turb: f32, lightMode: i32, fc: vec2f) -> FlameResult {
    var outEmit = vec3f(0.0);
    var outTrans = 1.0;

    let y0 = 1.355;
    let H_f = mix(1.08, 1.62, turb);
    let R_f = mix(0.205, 0.235, turb);

    let bMin = vec3f(-0.78, 1.24, -0.78);
    let bMax = vec3f(0.92, y0 + H_f * 1.42, 0.78);
    let boxHit = intersectBox(ro, rd, bMin, bMax);

    let tStart = max(boxHit.x, 0.02);
    let tEnd = min(boxHit.y, tMax);
    let flicker = flameFlicker(t, turb);

    var accum = vec3f(0.0);
    var trans = 1.0;

    if (tEnd > tStart) {
        let STEPS = 48;
        let dt = (tEnd - tStart) / f32(STEPS);
        let jitter = ign(fc);

        for (var i: i32 = 0; i < STEPS; i = i + 1) {
            let s = tStart + (f32(i) + jitter) * dt;
            let q = ro + rd * s;

            let h = (q.y - y0) / H_f;
            if (h < -0.06 || h > 1.38) { continue; }

            let cXZ = flameCenterline(h, t, turb);
            let relXZ = q.xz - cXZ;

            let turbAmp = smoothstep(0.16, 0.78, h) * (0.015 + 0.165 * turb);
            let flowP = vec3f(relXZ * 4.6, q.y * 3.0 - t * (3.8 + 2.8 * turb));
            let nA = fbm3(flowP) - 0.5;
            let nB = fbm3(flowP * 1.45 + vec3f(5.2, -t * 1.8, 8.7)) - 0.5;
            let turbDisp = vec2f(nA, nB) * turbAmp;

            let pLocal = relXZ + turbDisp;
            let rad = length(pLocal);

            let hClamped = clamp(h, 0.0, 1.0);
            var profile = R_f * pow(max(hClamped + 0.015, 0.0), 0.42) * pow(max(1.0 - hClamped, 0.0), 0.76) * 2.02;
            profile = profile * (1.0 + 0.04 * (flicker - 1.0));

            let coneH = clamp((h - 0.01) / 0.39, 0.0, 1.0);
            let coneR = profile * 0.58 * (1.0 - coneH);
            let inVaporCone = smoothstep(coneR + 0.028, coneR - 0.015, rad)
                            * smoothstep(-0.02, 0.05, h)
                            * smoothstep(0.42, 0.24, h);

            let rn = rad / max(profile, 0.008);
            let rnD = (rn - 0.90) / 0.18;
            let blueShell = exp(-(rnD * rnD));
            let hb = h / 0.045;
            let blueBottom = exp(-(hb * hb)) * smoothstep(1.08, 0.35, rn);
            let blueHeight = smoothstep(-0.04, 0.03, h) * smoothstep(0.36, 0.11, h);
            let blueDensity = (blueShell * blueHeight + blueBottom * 0.65) * (1.0 - 0.75 * inVaporCone);

            let sootEnv = smoothstep(1.04, 0.68, rn) * smoothstep(0.09, 0.26, h) * smoothstep(1.03, 0.84, h);
            let shellBoost = mix(0.72, 1.28, smoothstep(0.15, 0.72, rn));
            var sootDensity = sootEnv * shellBoost * (1.0 - 0.92 * inVaporCone);
            let eddyMod = mix(1.0, 0.62 + 0.85 * clamp(nA + 0.55, 0.0, 1.0), smoothstep(0.35, 0.85, h) * turb);
            sootDensity = sootDensity * eddyMod;

            var pinchDensity = 0.0;
            if (h > 0.68 && turb > 0.02) {
                let pinchH = (h - 0.70) / 0.62;
                let pinchRad = R_f * 0.42 * (1.0 - 0.72 * clamp(pinchH, 0.0, 1.0));
                let puffWave = sin(q.y * 11.5 - t * 14.5 + nA * 3.5);
                let puffMask = smoothstep(0.05, 0.68, puffWave * 0.5 + 0.5);
                let wispNoise = fbm3(vec3f(relXZ * 5.8, q.y * 3.8 - t * 6.5));
                let wispShape = smoothstep(pinchRad + 0.05, pinchRad * 0.2, length(relXZ + turbDisp * 1.35));
                pinchDensity = wispShape * smoothstep(0.42, 0.74, wispNoise) * puffMask
                             * smoothstep(0.68, 0.85, h) * smoothstep(1.34, 0.88, h)
                             * smoothstep(0.02, 0.45, turb);
            }

            let temp = clamp(1.0 - 0.68 * hClamped - 0.22 * rn + 0.16 * (1.0 - rn) * smoothstep(0.2, 0.55, h), 0.0, 1.0);
            let colHot = vec3f(1.00, 0.94, 0.74);
            let colGold = vec3f(1.00, 0.62, 0.15);
            let colAmber = vec3f(0.95, 0.27, 0.03);
            let sootCol = mix(colAmber, mix(colGold, colHot, smoothstep(0.42, 0.92, temp)), smoothstep(0.05, 0.58, temp));

            let blueCol = mix(vec3f(0.14, 0.36, 1.25), vec3f(0.28, 0.62, 1.48), smoothstep(0.0, 0.25, h));

            let pinchCol = mix(vec3f(0.92, 0.24, 0.03), vec3f(1.00, 0.52, 0.10), clamp(1.0 - (h - 0.75) * 1.8, 0.0, 1.0));

            var stepEmit = sootCol * sootDensity * 9.5 * flicker
                         + blueCol * blueDensity * 4.8
                         + pinchCol * pinchDensity * 6.2 * flicker;

            var sigmaA = sootDensity * 1.35 + inVaporCone * 1.85 + blueDensity * 0.35 + pinchDensity * 0.95;

            if (lightMode == 1) {
                let sil = clamp(sootDensity * 0.45 + blueDensity * 0.28 + pinchDensity * 0.35, 0.0, 1.0);
                stepEmit = vec3f(sil * 0.55);
                sigmaA = sil * 0.55 + inVaporCone * 0.25;
            }

            let stepTrans = exp(-sigmaA * dt);
            accum = accum + trans * stepEmit * dt;
            trans = trans * stepTrans;
            if (trans < 0.02) { break; }
        }
    }

    if (lightMode != 1) {
        let cMid = flameCenterline(0.38, t, turb);
        let glowCenter = vec3f(cMid.x, y0 + H_f * 0.38, cMid.y);
        let toG = glowCenter - ro;
        let tProj = clamp(dot(toG, rd), 0.0, tMax);
        let dLine = length((ro + rd * tProj) - glowCenter);
        let halo = exp(-dLine * 3.4) * 0.14 * flicker + exp(-dLine * 1.4) * 0.038 * flicker;
        accum = accum + vec3f(1.00, 0.56, 0.18) * halo;
    }

    outEmit = accum;
    outTrans = trans;
    return FlameResult(outEmit, outTrans);
}

fn D_GGX(NoH: f32, rough: f32) -> f32 {
    let a = rough * rough;
    let a2 = a * a;
    let d = NoH * NoH * (a2 - 1.0) + 1.0;
    return a2 / (PI * d * d + 1e-6);
}

fn G_SchlickGGX(NoV: f32, rough: f32) -> f32 {
    let r = rough + 1.0;
    let k = (r * r) / 8.0;
    return NoV / (NoV * (1.0 - k) + k);
}

fn G_Smith(NoV: f32, NoL: f32, rough: f32) -> f32 {
    return G_SchlickGGX(NoV, rough) * G_SchlickGGX(NoL, rough);
}

fn F_Schlick(VoH: f32, F0: vec3f) -> vec3f {
    return F0 + (vec3f(1.0) - F0) * pow(clamp(1.0 - VoH, 0.0, 1.0), 5.0);
}

fn evalDirectBRDF(N: vec3f, V: vec3f, L: vec3f, albedo: vec3f, rough: f32, F0: vec3f) -> vec3f {
    let H = normalize(V + L);
    let NoL = max(dot(N, L), 0.0);
    let NoV = max(dot(N, V), 0.001);
    let NoH = max(dot(N, H), 0.0);
    let VoH = max(dot(V, H), 0.0);
    if (NoL <= 0.0) { return vec3f(0.0); }

    let D = D_GGX(NoH, rough);
    let G = G_Smith(NoV, NoL, rough);
    let F = F_Schlick(VoH, F0);

    let spec = (D * G * F) / (4.0 * NoV * NoL + 1e-5);
    let kD = (vec3f(1.0) - F);
    let diff = kD * albedo / PI;
    return (diff + spec) * NoL;
}

fn evalWaxSSS(p: vec3f, N: vec3f, V: vec3f, flamePos: vec3f, flameCol: vec3f, turb: f32) -> vec3f {
    let toFlame = flamePos - p;
    let dist = length(toFlame);
    let L = toFlame / max(dist, 0.001);

    var thick = 0.0;
    let d1 = mapHero(p + L * 0.09).x;
    let d2 = mapHero(p + L * 0.22).x;
    let d3 = mapHero(p + L * 0.40).x;
    thick = thick + max(-d1, 0.0) * 1.15;
    thick = thick + max(-d2, 0.0) * 1.65;
    thick = thick + max(-d3, 0.0) * 2.10;

    let depthFromTop = max(1.34 - p.y, 0.0);
    let optDepth = thick * 3.8 + depthFromTop * 2.15 + dist * 0.45;

    let sigmaWax = vec3f(1.05, 2.55, 5.85);
    let transmittance = exp(-sigmaWax * optDepth);

    let wrap = clamp(dot(N, L) * 0.5 + 0.5, 0.0, 1.0);
    let backScatter = pow(clamp(dot(V, -L) * 0.5 + 0.5, 0.0, 1.0), 2.0);
    let rimThin = smoothstep(0.92, 1.38, p.y);

    let atten = 1.0 / (0.35 + dist * dist * 1.35);
    let sss = flameCol * transmittance * atten * (0.65 + 0.55 * wrap + 0.45 * backScatter + 0.85 * rimThin);
    return sss * 2.65;
}

fn acesToneMap(x: vec3f) -> vec3f {
    let a = 2.51;
    let b = 0.03;
    let c = 2.43;
    let d = 0.59;
    let e = 0.14;
    let mapped = clamp((x * (a * x + b)) / (x * (c * x + d) + e), vec3f(0.0), vec3f(1.0));
    return mapped * 0.945;
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    let uv = (fc - 0.5 * u.res) / u.res.y;
    let t = u.time;
    let turb = clamp(u.open, 0.0, 1.0);
    let flicker = flameFlicker(t, turb);

    var ro: vec3f;
    var ta: vec3f;
    var focal: f32;
    if (u.cam_mode == 1) {
        ro = vec3f(0.30, 1.88, 1.78);
        ta = vec3f(0.01, 1.46, 0.00);
        focal = 2.35;
    } else {
        ro = vec3f(0.55, 1.55, 5.85);
        ta = vec3f(0.02, 1.15, 0.00);
        focal = 1.65;
    }

    let cw = normalize(ta - ro);
    let cu = normalize(cross(cw, vec3f(0.0, 1.0, 0.0)));
    let cv = cross(cu, cw);
    let rd = normalize(uv.x * cu + uv.y * cv + focal * cw);

    var tHit = 0.0;
    var hit = false;
    for (var i: i32 = 0; i < 120; i = i + 1) {
        let p = ro + rd * tHit;
        let d = mapScene(p);
        if (d < 0.0006) {
            hit = true;
            break;
        }
        tHit = tHit + d * 0.85;
        if (tHit > 18.0) { break; }
    }

    let fMidXZ = flameCenterline(0.36, t, turb);
    let flamePos = vec3f(fMidXZ.x, 1.68 + 0.14 * turb, fMidXZ.y);
    var flameCol = vec3f(1.00, 0.62, 0.22) * (1.85 * flicker);
    if (u.light_mode == 1) {
        flameCol = vec3f(0.0);
    }

    var keyDir: vec3f;
    var keyCol: vec3f;
    var fillDir: vec3f;
    var fillCol: vec3f;
    var rimDir: vec3f;
    var rimCol: vec3f;
    if (u.light_mode == 0) {
        keyDir = normalize(vec3f(-0.72, 0.56, 0.42));
        keyCol = vec3f(0.42, 0.46, 0.54);
        fillDir = normalize(vec3f(0.78, 0.34, 0.52));
        fillCol = vec3f(0.22, 0.27, 0.36);
        rimDir = normalize(vec3f(-0.18, 0.42, -0.89));
        rimCol = vec3f(0.34, 0.38, 0.48);
    } else if (u.light_mode == 1) {
        keyDir = normalize(vec3f(-0.68, 0.62, 0.40));
        keyCol = vec3f(1.25);
        fillDir = normalize(vec3f(0.75, 0.35, 0.55));
        fillCol = vec3f(0.42);
        rimDir = normalize(vec3f(-0.12, 0.45, -0.88));
        rimCol = vec3f(0.48);
    } else if (u.light_mode == 2) {
        keyDir = normalize(vec3f(-0.95, 0.18, 0.25));
        keyCol = vec3f(1.55, 1.48, 1.38);
        fillDir = normalize(vec3f(0.85, 0.22, 0.48));
        fillCol = vec3f(0.16, 0.19, 0.24);
        rimDir = normalize(vec3f(0.20, 0.35, -0.91));
        rimCol = vec3f(0.32, 0.36, 0.42);
    } else {
        keyDir = normalize(vec3f(-0.60, 0.45, 0.65));
        keyCol = vec3f(0.24, 0.27, 0.32);
        fillDir = normalize(vec3f(0.70, 0.28, 0.65));
        fillCol = vec3f(0.18, 0.22, 0.28);
        rimDir = normalize(vec3f(-0.08, 0.26, -0.96));
        rimCol = vec3f(2.15, 2.02, 1.84);
    }

    var col = studioSky(rd, u.light_mode);

    if (hit) {
        let p = ro + rd * tHit;
        let heroHit = mapHero(p);
        let dHero = heroHit.x;

        let isBench = (p.y <= dHero + 0.001);
        let matID = select(heroHit.y, MAT_BENCH, isBench);

        var N = select(calcNormalHero(p), vec3f(0.0, 1.0, 0.0), isBench);
        let V = -rd;

        var albedo = vec3f(0.5);
        var rough = 0.45;
        var F0 = vec3f(0.04);
        var emissive = vec3f(0.0);

        if (matID < 0.5) {
            let g1 = noise2(p.xz * 7.5);
            let g2 = noise2(p.xz * 28.0);
            let grain = g1 * 0.65 + g2 * 0.35;
            albedo = mix(vec3f(0.052, 0.054, 0.060), vec3f(0.082, 0.084, 0.092), grain);
            rough = mix(0.46, 0.32, grain);
            F0 = vec3f(0.038);
            N = normalize(N + vec3f(g2 - 0.5, 0.0, g1 - 0.5) * 0.018);
        } else if (matID < 1.5) {
            let strata = 0.5 + 0.5 * sin(p.y * 16.0 + noise3(p * 6.0) * 2.2);
            let fine = noise3(p * 24.0);
            albedo = mix(vec3f(0.84, 0.69, 0.38), vec3f(0.92, 0.78, 0.47), strata * 0.6 + fine * 0.4);
            albedo = mix(albedo, vec3f(0.82, 0.58, 0.24), smoothstep(1.12, 1.38, p.y) * 0.35);
            rough = mix(0.36, 0.20, smoothstep(1.05, 1.36, p.y));
            F0 = vec3f(0.036);
        } else if (matID < 2.5) {
            albedo = vec3f(0.54, 0.33, 0.11);
            rough = 0.055;
            F0 = vec3f(0.042);
        } else {
            let charT = smoothstep(1.26, 1.44, p.y);
            let fiber = 0.5 + 0.5 * sin(p.y * 130.0 + atan2(p.z, p.x) * 4.0);
            let cottonCol = mix(vec3f(0.42, 0.35, 0.24), vec3f(0.56, 0.48, 0.34), fiber);
            let charCol = vec3f(0.035, 0.032, 0.030);
            albedo = mix(cottonCol, charCol, charT);
            rough = mix(0.86, 0.72, charT);
            F0 = vec3f(0.025);

            let tipGlow = smoothstep(1.505, 1.545, p.y);
            if (u.light_mode != 1) {
                emissive = vec3f(1.00, 0.28, 0.04) * tipGlow * (2.6 * flicker);
            }
        }

        if (u.light_mode == 1) {
            let lum = dot(albedo, vec3f(0.299, 0.587, 0.114));
            if (matID < 0.5) {
                albedo = vec3f(mix(0.14, 0.19, lum * 4.0));
            } else if (matID < 1.5) {
                albedo = vec3f(0.56);
            } else if (matID < 2.5) {
                albedo = vec3f(0.34);
            } else {
                albedo = vec3f(mix(0.32, 0.12, smoothstep(1.28, 1.45, p.y)));
            }
        }

        let ao = calcAO(p, N);
        let shOrigin = p + N * 0.014;

        let shKey = softShadow(shOrigin, keyDir, 6.0, 12.0);
        var direct = evalDirectBRDF(N, V, keyDir, albedo, rough, F0) * keyCol * shKey;
        direct = direct + evalDirectBRDF(N, V, fillDir, albedo, rough, F0) * fillCol * (0.5 + 0.5 * ao);
        direct = direct + evalDirectBRDF(N, V, rimDir, albedo, rough, F0) * rimCol * softShadow(shOrigin, rimDir, 6.0, 10.0);

        if (u.light_mode != 1) {
            let toF = flamePos - p;
            let fDist = length(toF);
            let Lf = toF / max(fDist, 0.001);
            let fAtten = 1.0 / (0.28 + fDist * fDist * 1.15);
            let shFlame = softShadow(shOrigin, Lf, fDist - 0.12, 7.0);
            direct = direct + evalDirectBRDF(N, V, Lf, albedo, rough, F0) * flameCol * fAtten * shFlame;

            if (isBench) {
                let rBench = length(p.xz);
                let waxBounce = exp(-max(rBench - 0.60, 0.0) * 1.65) * smoothstep(0.45, 0.66, rBench);
                let bounceCol = vec3f(1.00, 0.52, 0.16) * 0.24 * flicker;
                direct = direct + (albedo / PI) * bounceCol * waxBounce * ao;
                let broad = exp(-rBench * 0.62) * 0.28 * flicker;
                direct = direct + (albedo / PI) * vec3f(1.00, 0.58, 0.22) * broad * (0.35 + 0.65 * shFlame);
            }

            if (matID > 0.5 && matID < 1.5) {
                direct = direct + evalWaxSSS(p, N, V, flamePos, flameCol, turb) * albedo;
                if (u.light_mode == 3) {
                    let backThick = max(-mapHero(p + rimDir * 0.24).x, 0.0) * 3.2;
                    let backTrans = exp(-vec3f(1.05, 2.55, 5.85) * (backThick + 0.45));
                    let backPhase = pow(clamp(dot(V, -rimDir) * 0.5 + 0.5, 0.0, 1.0), 2.5);
                    direct = direct + rimCol * backTrans * albedo * (0.55 + 1.25 * backPhase) * 0.85;
                }
            }

            if (matID > 1.5 && matID < 2.5) {
                let rPool = length(p.xz);
                let poolGlow = exp(-rPool * 2.4) * 0.55 * flicker;
                direct = direct + vec3f(1.00, 0.54, 0.14) * poolGlow;
            }
        }

        let R = reflect(-V, N);
        let envSpec = studioSky(R, u.light_mode);
        let envDiff = studioSky(N, u.light_mode);
        let F = F_Schlick(max(dot(N, V), 0.0), F0);
        let ambient = (vec3f(1.0) - F) * albedo * envDiff * 0.52 * ao
                    + F * envSpec * mix(0.85, 0.18, rough) * ao;

        col = direct + ambient + emissive;

        if (isBench) {
            let fogT = smoothstep(3.8, 13.5, tHit);
            col = mix(col, studioSky(rd, u.light_mode), fogT);
        }
    }

    let tVolMax = select(12.0, tHit, hit);
    let flameRes = renderFlameVolume(ro, rd, tVolMax, t, turb, u.light_mode, fc);
    col = col * flameRes.trans + flameRes.emit;

    let exposure = select(1.05, 1.08, u.light_mode == 1);
    col = col * exposure;
    col = acesToneMap(col);

    let vUv = fc / u.res - 0.5;
    let vig = 1.0 - 0.16 * dot(vUv, vUv);
    col = col * vig;

    col = pow(max(col, vec3f(0.0)), vec3f(1.0 / 2.2));
    col = max(col, vec3f(0.042));

    if (u.light_mode == 1) {
        let g = dot(col, vec3f(0.299, 0.587, 0.114));
        col = vec3f(g);
    }

    return vec4f(col, 1.0);
}
