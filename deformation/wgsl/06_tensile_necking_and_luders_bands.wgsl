// Tensile necking and Luders bands
// Ported from deformation/lib/06_tensile_necking_and_luders_bands.glsl.
// The standard Uniforms block supplies grayscale and macro modes; this study
// already uses uOpen/uLightMode/uCamMode semantics internally.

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
const SPEC_Y: f32 = 0.72;
const R_GAUGE: f32 = 0.215;
const R_GRIP: f32 = 0.340;
const VBLOCK_X: f32 = 1.24;
const VBLOCK_HX: f32 = 0.155;
const VBLOCK_HZ: f32 = 0.42;
const VBLOCK_TOP: f32 = 0.76;

fn hash13(p_in: vec3f) -> f32 {
    var p = fract(p_in * 0.1031);
    p = p + vec3f(dot(p, p.zyx + 31.32));
    return fract((p.x + p.y) * p.z);
}

fn noise3(p_in: vec3f) -> f32 {
    let i = floor(p_in);
    var f = fract(p_in);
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
    var p = p_in;
    for (var i: i32 = 0; i < 3; i = i + 1) {
        v += a * noise3(p);
        p = p * 2.03 + vec3f(17.1, 31.7, 11.3);
        a *= 0.5;
    }
    return v;
}

fn orangePeelField(p: vec3f) -> f32 {
    let i = floor(p);
    let f = fract(p);
    var d1 = 8.0;
    var d2 = 8.0;
    for (var z: i32 = -1; z <= 1; z = z + 1) {
        for (var y: i32 = -1; y <= 1; y = y + 1) {
            for (var x: i32 = -1; x <= 1; x = x + 1) {
                let g = vec3f(f32(x), f32(y), f32(z));
                let cell = i + g;
                let jitter = vec3f(
                    hash13(cell + vec3f(1.3, 4.7, 2.1)),
                    hash13(cell + vec3f(7.1, 2.3, 9.4)),
                    hash13(cell + vec3f(3.9, 8.2, 5.6)));
                let r = g + 0.15 + 0.70 * jitter - f;
                let d = dot(r, r);
                if (d < d1) {
                    d2 = d1;
                    d1 = d;
                } else if (d < d2) {
                    d2 = d;
                }
            }
        }
    }
    return sqrt(d2) - sqrt(d1);
}

fn getPull() -> f32 {
    return clamp(u.open, 0.0, 1.0);
}

fn neckingProfile(x: f32, pull: f32) -> vec2f {
    let sigma = mix(0.31, 0.215, pull);
    let uu = x / sigma;
    let g = exp(-0.5 * uu * uu);
    let core = exp(-0.5 * uu * uu * 1.65);
    let neckMask = clamp(0.68 * g + 0.32 * core, 0.0, 1.0);
    let depth = mix(0.024, 0.114, smoothstep(0.0, 1.0, pull));
    return vec2f(neckMask, depth * neckMask);
}

fn ludersBands(q: vec3f, pull: f32) -> vec2f {
    let ax = abs(q.x);
    let gaugeHalf = 0.72 + 0.11 * pull;

    let outerEnv = 1.0 - smoothstep(gaugeHalf - 0.14, gaugeHalf + 0.02, ax);
    let centerDip = smoothstep(0.03, 0.19, ax);
    let env = outerEnv * mix(0.38, 1.0, centerDip);
    if (env <= 0.001) { return vec2f(0.0); }

    let warp = (fbm3(q * 9.5 + vec3f(2.3, 1.1, 4.7)) - 0.5) * 0.026;

    let sA = (q.x + 0.88 * q.y + 0.47 * q.z) * 0.7071 + warp;
    let sB = (q.x - 0.88 * q.y + 0.47 * q.z) * 0.7071 - warp * 0.85;

    let spread = 1.0 + 0.24 * pull;
    let w1 = mix(0.017, 0.013, pull);
    let w2 = mix(0.022, 0.016, pull);

    var bandMask = 0.0;
    var relief = 0.0;

    let dA1 = sA - 0.24 * spread;
    let dA2 = sA - 0.41 * spread;
    let dA3 = sA + 0.27 * spread;
    let dA4 = sA + 0.45 * spread;

    let bA1 = exp(-(dA1 * dA1) / (w1 * w1));
    let bA2 = exp(-(dA2 * dA2) / (w2 * w2)) * 0.82;
    let bA3 = exp(-(dA3 * dA3) / (w1 * w1));
    let bA4 = exp(-(dA4 * dA4) / (w2 * w2)) * 0.78;

    let dB1 = sB - 0.29 * spread;
    let dB2 = sB - 0.47 * spread;
    let dB3 = sB + 0.23 * spread;
    let dB4 = sB + 0.40 * spread;

    let bB1 = exp(-(dB1 * dB1) / (w1 * w1)) * 0.92;
    let bB2 = exp(-(dB2 * dB2) / (w2 * w2)) * 0.72;
    let bB3 = exp(-(dB3 * dB3) / (w1 * w1)) * 0.95;
    let bB4 = exp(-(dB4 * dB4) / (w2 * w2)) * 0.76;

    relief -= 0.85 * (bA1 + bA3 + 0.85 * (bB1 + bB3)) + 0.65 * (bA2 + bA4 + bB2 + bB4);
    relief += 0.35 * (
        (dA1 / w1) * bA1 + (dA3 / w1) * bA3 +
        (dB1 / w1) * bB1 + (dB3 / w1) * bB3);

    bandMask = clamp(bA1 + bA2 + bA3 + bA4 + bB1 + bB2 + bB3 + bB4, 0.0, 1.0);
    let strength = mix(0.55, 1.0, smoothstep(0.0, 0.85, pull));
    return vec2f(relief * env * strength, bandMask * env * strength);
}

fn sdBox(p: vec3f, b: vec3f) -> f32 {
    let q = abs(p) - b;
    return length(max(q, vec3f(0.0))) + min(max(q.x, max(q.y, q.z)), 0.0);
}

fn smin(a: f32, b: f32, k: f32) -> f32 {
    let h = clamp(0.5 + 0.5 * (b - a) / k, 0.0, 1.0);
    return mix(b, a, h) - k * h * (1.0 - h);
}

fn sdSpecimen(p: vec3f) -> f32 {
    let pull = getPull();
    let q = p - vec3f(0.0, SPEC_Y, 0.0);
    let ax = abs(q.x);
    let r = length(q.yz);

    let stretch = 0.11 * pull;
    let xGaugeEnd = 0.72 + stretch;
    let xFilletEnd = 0.96 + stretch;
    let xThreadStart = 1.44 + stretch;
    let xEnd = 1.98 + stretch;

    let tFillet = clamp((ax - xGaugeEnd) / (xFilletEnd - xGaugeEnd), 0.0, 1.0);
    let filletCurve = 1.0 - sqrt(max(0.0, 1.0 - tFillet * tFillet));
    var baseR = mix(R_GAUGE, R_GRIP, smoothstep(0.0, 1.0, mix(tFillet, filletCurve, 0.55)));

    let neck = neckingProfile(q.x, pull);
    let gaugeOnly = 1.0 - smoothstep(xGaugeEnd - 0.10, xGaugeEnd + 0.05, ax);
    baseR -= neck.y * gaugeOnly;

    let lud = ludersBands(q, pull);
    baseR += lud.x * 0.0028 * gaugeOnly;

    let threadEnv = smoothstep(xThreadStart, xThreadStart + 0.045, ax)
                  * (1.0 - smoothstep(xEnd - 0.055, xEnd - 0.015, ax));
    var lipScale = 1.0;
    if (threadEnv > 0.001) {
        let pitch = 0.056;
        let phi = atan2(q.z, q.y);
        let phase = fract(q.x / pitch + phi / (2.0 * PI));
        let tri = abs(phase - 0.5) * 2.0;
        let crest = smoothstep(0.08, 0.90, tri);
        let root = smoothstep(0.0, 0.18, tri);
        let prof = mix(root, crest, 0.5);
        baseR -= (0.006 + 0.023 * (1.0 - prof)) * threadEnv;
        lipScale = 0.58;
    }

    let endChamfer = smoothstep(xEnd - 0.032, xEnd, ax) * 0.024;
    baseR -= endChamfer;

    let d2 = vec2f(r - baseR, ax - xEnd);
    var d = min(max(d2.x, d2.y), 0.0) + length(max(d2, vec2f(0.0)));

    if (ax > xEnd - 0.08 && r < 0.09) {
        let dimple = (r - 0.055 + (xEnd - ax) * 0.85) * 0.7;
        d = max(d, -dimple);
    }

    return d * lipScale;
}

fn sdVBlocks(p: vec3f) -> f32 {
    var q = p;
    q = vec3f(abs(q.x) - VBLOCK_X, q.y, q.z);

    let halfH = VBLOCK_TOP * 0.5;
    let bPos = vec3f(q.x, q.y - halfH, q.z);
    let dBlock = sdBox(bPos, vec3f(VBLOCK_HX - 0.010, halfH - 0.010, VBLOCK_HZ - 0.010)) - 0.010;

    let yVertex = SPEC_Y - R_GRIP * 1.41421356;
    let dV = (abs(q.z) - (q.y - yVertex)) * 0.70710678;
    let dRelief = sdBox(vec3f(q.x, q.y - (yVertex - 0.012), q.z), vec3f(VBLOCK_HX + 0.05, 0.035, 0.045));
    var dCut = min(dV, dRelief);

    let dSideSlot = sdBox(vec3f(q.x, q.y - 0.30, abs(q.z) - VBLOCK_HZ), vec3f(VBLOCK_HX + 0.05, 0.085, 0.065));
    dCut = min(dCut, dSideSlot);

    var d = max(dBlock, -dCut);

    let dBaseNotch = sdBox(vec3f(q.x, q.y, q.z), vec3f(VBLOCK_HX + 0.05, 0.016, 0.16));
    d = max(d, -dBaseNotch);

    return d;
}

fn mapHero(p: vec3f) -> f32 {
    return min(sdSpecimen(p), sdVBlocks(p));
}

fn map(p: vec3f) -> f32 {
    return min(p.y, mapHero(p));
}

fn calcNormal(p: vec3f) -> vec3f {
    let e = 0.00055;
    let k = vec2f(1.0, -1.0);
    return normalize(
        k.xyy * map(p + k.xyy * e) +
        k.yyx * map(p + k.yyx * e) +
        k.yxy * map(p + k.yxy * e) +
        k.xxx * map(p + k.xxx * e));
}

fn calcShadow(p: vec3f, N: vec3f, L: vec3f, maxDist: f32) -> f32 {
    let ro = p + N * 0.014;
    var res = 1.0;
    var t = 0.025;
    let k = 12.0;
    for (var i: i32 = 0; i < 48; i = i + 1) {
        let h = mapHero(ro + L * t);
        if (h < 0.0004) { return 0.0; }
        res = min(res, k * h / t);
        t += max(h, 0.015);
        if (t > maxDist) { break; }
    }
    return clamp(res, 0.0, 1.0);
}

fn calcAO(p: vec3f, N: vec3f) -> f32 {
    var occ = 0.0;
    var sca = 1.0;
    for (var i: i32 = 0; i < 5; i = i + 1) {
        let h = 0.018 + 0.042 * f32(i);
        let d = map(p + N * h);
        occ += (h - d) * sca;
        sca *= 0.68;
    }
    return clamp(1.0 - 2.3 * occ, 0.12, 1.0);
}

fn sampleStudioEnv(rd_in: vec3f, rough: f32, lightMode: i32) -> vec3f {
    let rd = normalize(rd_in);

    var env = mix(vec3f(0.055, 0.058, 0.064), vec3f(0.16, 0.17, 0.19), smoothstep(-0.15, 0.85, rd.y));

    if (rd.y < 0.0) {
        env = mix(vec3f(0.075, 0.078, 0.084), vec3f(0.032, 0.034, 0.038), smoothstep(0.0, -0.7, rd.y));
    }

    let blur = mix(0.025, 0.38, rough * rough);

    let topMask = smoothstep(0.55 - blur, 0.82 + blur, rd.y)
                * (1.0 - smoothstep(0.18 + blur, 0.52 + blur, abs(rd.z - 0.16)));
    var topCol = vec3f(1.00, 0.99, 0.97) * 3.1;

    let keyDir = normalize(vec3f(-0.52, 0.62, 0.58));
    let keySpot = smoothstep(0.76 - blur * 0.7, 0.94 + blur * 0.15, dot(rd, keyDir));
    var keyCol = vec3f(1.00, 0.96, 0.91) * 3.6;

    let rimDir = normalize(vec3f(0.58, 0.42, -0.69));
    let rimSpot = smoothstep(0.74 - blur * 0.7, 0.95 + blur * 0.15, dot(rd, rimDir));
    var rimCol = vec3f(0.86, 0.93, 1.00) * 3.2;

    let flagL = smoothstep(0.55, 0.82, dot(rd, normalize(vec3f(-0.88, 0.12, -0.20))));
    let flagR = smoothstep(0.58, 0.85, dot(rd, normalize(vec3f(0.86, 0.18, 0.35))));
    let flagFrontLow = smoothstep(0.65, 0.90, dot(rd, normalize(vec3f(0.0, 0.18, 0.98))));
    let negFill = clamp(max(max(flagL, flagR), flagFrontLow * 0.72), 0.0, 1.0);

    if (lightMode == 1) {
        topCol = vec3f(2.9);
        keyCol = vec3f(3.4);
        rimCol = vec3f(2.8);
    } else if (lightMode == 2) {
        topCol *= 0.32;
        keyCol *= 0.25;
        let grazeDir = normalize(vec3f(-0.86, 0.24, 0.44));
        let grazeSpot = smoothstep(0.78 - blur * 0.6, 0.96 + blur * 0.12, dot(rd, grazeDir));
        env += vec3f(1.00, 0.97, 0.92) * 4.4 * grazeSpot;
        rimCol *= 0.9;
    } else if (lightMode == 3) {
        topCol *= 0.45;
        keyCol *= 0.30;
        let backDir = normalize(vec3f(-0.08, 0.28, -0.95));
        let backBox = smoothstep(0.62 - blur * 0.5, 0.88 + blur * 0.15, dot(rd, backDir));
        env += vec3f(0.95, 0.97, 1.00) * 4.6 * backBox;
        rimCol *= 1.35;
    }

    env += topCol * topMask + keyCol * keySpot + rimCol * rimSpot;
    env *= mix(1.0, 0.16, negFill * (1.0 - 0.55 * rough));

    if (lightMode == 1) {
        let l = dot(env, vec3f(0.2126, 0.7152, 0.0722));
        env = vec3f(l);
    }
    return env;
}

fn D_GGX(NoH: f32, a: f32) -> f32 {
    let a2 = a * a;
    let d = (NoH * a2 - NoH) * NoH + 1.0;
    return a2 / (PI * d * d + 1e-6);
}

fn G_Smith(NoV: f32, NoL: f32, rough: f32) -> f32 {
    let r = rough + 1.0;
    let k = (r * r) / 8.0;
    let gv = NoV / (NoV * (1.0 - k) + k);
    let gl = NoL / (NoL * (1.0 - k) + k);
    return gv * gl;
}

fn F_Schlick(VoH: f32, F0: vec3f) -> vec3f {
    return F0 + (vec3f(1.0) - F0) * pow(clamp(1.0 - VoH, 0.0, 1.0), 5.0);
}

fn evalDirectLight(N: vec3f, V: vec3f, L: vec3f, lightCol: vec3f, albedo: vec3f, metallic: f32, rough: f32, shadow: f32) -> vec3f {
    let NoL = max(dot(N, L), 0.0);
    if (NoL <= 0.0001) { return vec3f(0.0); }

    let H = normalize(V + L);
    let NoV = max(dot(N, V), 0.001);
    let NoH = max(dot(N, H), 0.0);
    let VoH = max(dot(V, H), 0.0);

    let F0 = mix(vec3f(0.04), albedo, metallic);
    let a = max(rough * rough, 0.006);
    let D = D_GGX(NoH, a);
    let G = G_Smith(NoV, NoL, rough);
    let F = F_Schlick(VoH, F0);

    let spec = (D * G * F) / max(4.0 * NoV * NoL, 0.001);
    let kD = (vec3f(1.0) - F) * (1.0 - metallic);
    let diff = kD * albedo / PI;

    return (diff + spec) * lightCol * NoL * shadow;
}

fn specimenMicroHeight(q: vec3f, pull: f32, neckMask: f32, gaugeMask: f32, threadMask: f32) -> f32 {
    let latheAtten = (1.0 - 0.85 * neckMask * mix(0.45, 1.0, pull)) * (1.0 - 0.7 * threadMask);
    let lathe = (sin(q.x * 360.0) * 0.6 + sin(q.x * 740.0 + 1.3) * 0.4) * 0.00042 * latheAtten;

    let plasticMask = neckMask * gaugeMask * mix(0.38, 1.0, pull);
    var peel = 0.0;
    if (plasticMask > 0.02) {
        let grainCoord = vec3f(q.x / (1.0 + 0.45 * pull), q.y, q.z);
        let c1 = orangePeelField(grainCoord * 42.0);
        let c2 = fbm3(grainCoord * 88.0 + vec3f(3.1, 7.4, 2.2));
        peel = (c1 * 0.65 + (c2 - 0.5) * 0.55) * 0.0024 * plasticMask;
    }

    let lud = ludersBands(q, pull);
    let slipLines = sin((q.x + 0.88 * q.y + 0.47 * q.z) * 290.0) * 0.00035 * lud.y;
    let ludMicro = (lud.x * 0.0022 + slipLines) * gaugeMask;

    return lathe + peel + ludMicro;
}

fn perturbSpecimenNormal(p: vec3f, N: vec3f, pull: f32, neckMask: f32, gaugeMask: f32, threadMask: f32) -> vec3f {
    let q = p - vec3f(0.0, SPEC_Y, 0.0);
    let eps = 0.0014;
    let h0 = specimenMicroHeight(q, pull, neckMask, gaugeMask, threadMask);
    let hx = specimenMicroHeight(q + vec3f(eps, 0.0, 0.0), pull, neckMask, gaugeMask, threadMask);
    let hy = specimenMicroHeight(q + vec3f(0.0, eps, 0.0), pull, neckMask, gaugeMask, threadMask);
    let hz = specimenMicroHeight(q + vec3f(0.0, 0.0, eps), pull, neckMask, gaugeMask, threadMask);
    let grad = vec3f(hx - h0, hy - h0, hz - h0) / eps;
    let tGrad = grad - N * dot(grad, N);
    return normalize(N - tGrad * 1.35);
}

fn acesToneMap(x: vec3f) -> vec3f {
    let a = 2.51;
    let b = 0.03;
    let c = 2.43;
    let d = 0.59;
    let e = 0.14;
    return clamp((x * (a * x + b)) / (x * (c * x + d) + e), vec3f(0.0), vec3f(1.0));
}

fn shade(p: vec3f, V: vec3f, tHit: f32, lightMode: i32) -> vec3f {
    let dHero = mapHero(p);
    let isBench = (p.y <= dHero + 0.001);

    var N = calcNormal(p);
    let ao = calcAO(p, N);

    var L1 = normalize(vec3f(-0.48, 0.72, 0.50));
    var C1 = vec3f(1.00, 0.96, 0.91) * 2.35;
    var L2 = normalize(vec3f(0.62, 0.44, -0.65));
    var C2 = vec3f(0.84, 0.92, 1.00) * 1.45;
    var L3 = normalize(vec3f(0.08, 0.94, 0.33));
    var C3 = vec3f(0.98, 0.98, 1.00) * 0.95;

    if (lightMode == 1) {
        C1 = vec3f(2.25);
        C2 = vec3f(1.35);
        C3 = vec3f(0.95);
    } else if (lightMode == 2) {
        L1 = normalize(vec3f(-0.84, 0.28, 0.46));
        C1 = vec3f(1.00, 0.96, 0.90) * 3.10;
        L2 = normalize(vec3f(0.75, 0.25, -0.60));
        C2 = vec3f(0.86, 0.92, 1.00) * 1.15;
        C3 = vec3f(0.95, 0.96, 1.00) * 0.35;
    } else if (lightMode == 3) {
        L1 = normalize(vec3f(-0.15, 0.36, -0.92));
        C1 = vec3f(0.94, 0.97, 1.00) * 3.20;
        L2 = normalize(vec3f(0.68, 0.48, -0.55));
        C2 = vec3f(1.00, 0.96, 0.90) * 1.65;
        L3 = normalize(vec3f(0.12, 0.55, 0.82));
        C3 = vec3f(0.92, 0.94, 0.98) * 0.65;
    }

    var albedo: vec3f;
    var metallic: f32;
    var rough: f32;

    if (isBench) {
        let grain = fbm3(vec3f(p.x * 10.0, 0.0, p.z * 10.0));
        albedo = mix(vec3f(0.085, 0.088, 0.094), vec3f(0.115, 0.119, 0.126), grain);
        metallic = 0.04;
        rough = mix(0.68, 0.82, grain);
    } else {
        let dSpec = sdSpecimen(p);
        let dVBlk = sdVBlocks(p);
        let isSpecimen = (dSpec <= dVBlk + 0.0005);

        if (isSpecimen) {
            let pull = getPull();
            let q = p - vec3f(0.0, SPEC_Y, 0.0);
            let ax = abs(q.x);
            let stretch = 0.11 * pull;
            let xGaugeEnd = 0.72 + stretch;
            let xThreadStart = 1.44 + stretch;

            let gaugeMask = 1.0 - smoothstep(xGaugeEnd - 0.08, xGaugeEnd + 0.06, ax);
            let threadMask = smoothstep(xThreadStart - 0.01, xThreadStart + 0.04, ax);

            let neck = neckingProfile(q.x, pull);
            let plasticNeck = neck.x * gaugeMask * mix(0.32, 1.0, pull);
            let lud = ludersBands(q, pull);
            let ludMask = lud.y * gaugeMask;

            N = perturbSpecimenNormal(p, N, pull, neck.x, gaugeMask, threadMask);

            let microVar = fbm3(q * 18.0);
            let turnedSteel = mix(vec3f(0.68, 0.70, 0.73), vec3f(0.76, 0.77, 0.79), microVar);

            let frostySteel = vec3f(0.64, 0.65, 0.67);
            let ludersTint = vec3f(0.54, 0.56, 0.59);

            let r = length(q.yz);
            let threadRoot = threadMask * smoothstep(R_GRIP - 0.008, R_GRIP - 0.028, r);

            albedo = mix(turnedSteel, frostySteel, plasticNeck * 0.72);
            albedo = mix(albedo, ludersTint, ludMask * 0.52);
            albedo *= mix(1.0, 0.52, threadRoot);

            metallic = mix(0.94, 0.78, plasticNeck * 0.65);
            metallic = mix(metallic, 0.74, ludMask * 0.45);
            metallic = mix(metallic, 0.80, threadRoot);

            rough = mix(0.17, 0.49, plasticNeck);
            rough = max(rough, mix(0.17, 0.42, ludMask));
            rough = mix(rough, 0.34, threadMask * 0.55 + threadRoot * 0.45);
        } else {
            let grind = sin(p.x * 240.0 + p.z * 60.0) * 0.5 + 0.5;
            let micro = fbm3(p * 24.0);
            albedo = mix(vec3f(0.15, 0.16, 0.18), vec3f(0.21, 0.22, 0.25), 0.6 * micro + 0.4 * grind);
            metallic = 0.82;
            rough = mix(0.28, 0.38, micro);
            let gN = normalize(N + vec3f(0.0, (grind - 0.5) * 0.025, (micro - 0.5) * 0.025));
            N = gN;
        }
    }

    if (lightMode == 1) {
        albedo = vec3f(dot(albedo, vec3f(0.2126, 0.7152, 0.0722)));
    }

    let sh1 = calcShadow(p, N, L1, 6.0);
    let sh2 = calcShadow(p, N, L2, 6.0);
    let sh3 = select(1.0, calcShadow(p, N, L3, 4.5), isBench);

    var col = vec3f(0.0);
    col += evalDirectLight(N, V, L1, C1, albedo, metallic, rough, sh1);
    col += evalDirectLight(N, V, L2, C2, albedo, metallic, rough, sh2);
    col += evalDirectLight(N, V, L3, C3, albedo, metallic, rough, sh3);

    let R = reflect(-V, N);
    let NoV = max(dot(N, V), 0.001);
    let F0 = mix(vec3f(0.04), albedo, metallic);
    let F_env = F0 + (max(vec3f(1.0 - rough), F0) - F0) * pow(1.0 - NoV, 5.0);

    let envSpec = sampleStudioEnv(R, rough, lightMode);
    let envDiff = sampleStudioEnv(N, 0.92, lightMode);

    let kD_env = (vec3f(1.0) - F_env) * (1.0 - metallic);
    let specAO = clamp(mix(ao, 1.0, 0.35), 0.20, 1.0);
    col += (kD_env * albedo * envDiff * 0.42 * ao) + (F_env * envSpec * 0.68 * specAO);

    if (isBench) {
        let fog = 1.0 - exp(-0.011 * tHit * tHit);
        let bg = sampleStudioEnv(vec3f(0.0, 0.02, -1.0), 0.85, lightMode) * 0.42;
        col = mix(col, bg, clamp(fog, 0.0, 0.88));
    }

    return col;
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    let uv = (fc - 0.5 * u.res.xy) / u.res.y;

    var ro: vec3f;
    var ta: vec3f;
    var fl: f32;
    if (u.cam_mode == 1) {
        ro = vec3f(0.18, 1.04, 2.02);
        ta = vec3f(0.00, SPEC_Y, 0.00);
        fl = 2.15;
    } else {
        ro = vec3f(0.60, 1.66, 5.25);
        ta = vec3f(0.00, 0.62, 0.00);
        fl = 1.90;
    }

    let ww = normalize(ta - ro);
    let uu = normalize(cross(ww, vec3f(0.0, 1.0, 0.0)));
    let vv = cross(uu, ww);
    let rd = normalize(uv.x * uu + uv.y * vv + fl * ww);

    var t = 0.0;
    let tMax = 22.0;
    var hit = false;
    for (var i: i32 = 0; i < 128; i = i + 1) {
        let p = ro + rd * t;
        let d = map(p);
        if (d < 0.00045) { hit = true; break; }
        t += d;
        if (t > tMax) { break; }
    }

    var col: vec3f;
    if (hit) {
        let p = ro + rd * t;
        col = shade(p, -rd, t, u.light_mode);
    } else {
        col = sampleStudioEnv(rd, 0.85, u.light_mode) * 0.42;
        let backGlow = exp(-6.0 * abs(rd.y - 0.02)) * exp(-1.8 * rd.x * rd.x);
        col += vec3f(0.06, 0.065, 0.075) * backGlow * select(1.0, 2.4, u.light_mode == 3);
        if (u.light_mode == 1) {
            col = vec3f(dot(col, vec3f(0.2126, 0.7152, 0.0722)));
        }
    }

    let qv = fc / u.res.xy - 0.5;
    col *= 1.0 - 0.16 * dot(qv, qv);

    col = acesToneMap(col * 1.05);
    col = pow(col, vec3f(1.0 / 2.2));

    if (u.light_mode == 1) {
        let g = dot(col, vec3f(0.2126, 0.7152, 0.0722));
        col = vec3f(g);
    }

    return finish(col);
}
