// Ported from granular/lib/02_wet_to_dry_sand_capillary_fringe.glsl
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
const BLOCK_HALF = vec3f(1.32, 0.58, 0.88);

fn hash12(p: vec2f) -> f32 {
    var p3 = fract(vec3f(p.x, p.y, p.x) * 0.1031);
    p3 += vec3f(dot(p3, vec3f(p3.y, p3.z, p3.x) + 33.33));
    return fract((p3.x + p3.y) * p3.z);
}

fn hash13(p_in: vec3f) -> f32 {
    var p3 = fract(p_in * 0.1031);
    p3 += vec3f(dot(p3, vec3f(p3.z, p3.y, p3.x) + 31.32));
    return fract((p3.x + p3.y) * p3.z);
}

fn hash33(p_in: vec3f) -> vec3f {
    var p3 = fract(p_in * vec3f(0.1031, 0.1030, 0.0973));
    p3 += vec3f(dot(p3, vec3f(p3.y, p3.x, p3.z) + 33.33));
    return fract(vec3f((p3.x + p3.y) * p3.z, (p3.x + p3.x) * p3.y, (p3.y + p3.x) * p3.x));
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
    let nxy0 = mix(nx00, nx10, uu.y);
    let nxy1 = mix(nx01, nx11, uu.y);
    return mix(nxy0, nxy1, uu.z);
}

fn fbm2(p_in: vec2f) -> f32 {
    var p = p_in;
    var v = 0.0;
    var a = 0.5;
    let m = mat2x2f(0.80, -0.60, 0.60, 0.80);
    for (var i: i32 = 0; i < 4; i = i + 1) {
        v += a * vnoise2(p);
        p = m * p * 2.04 + vec2f(17.1, 31.7);
        a *= 0.5;
    }
    return v;
}

fn sandVoronoi(p: vec3f) -> vec3f {
    let n = floor(p);
    let f = fract(p);
    var md1 = 8.0;
    var md2 = 8.0;
    var id = 0.0;
    for (var k: i32 = -1; k <= 1; k = k + 1) {
        for (var j: i32 = -1; j <= 1; j = j + 1) {
            for (var i: i32 = -1; i <= 1; i = i + 1) {
                let g = vec3f(f32(i), f32(j), f32(k));
                let o = hash33(n + g) * 0.78 + vec3f(0.11);
                let r = g + o - f;
                let d = dot(r, r);
                if (d < md1) {
                    md2 = md1;
                    md1 = d;
                    id = hash13(n + g);
                } else if (d < md2) {
                    md2 = d;
                }
            }
        }
    }
    return vec3f(sqrt(md1), sqrt(md2) - sqrt(md1), id);
}

fn getWaterTableY() -> f32 {
    let openVal = clamp(u.open, 0.0, 1.0);
    return mix(0.24, 0.78, openVal);
}

fn capillaryOffset(xz: vec2f) -> f32 {
    let n1 = fbm2(xz * 2.2 + vec2f(3.4, -1.7)) - 0.5;
    let n2 = vnoise2(xz * 6.5 + vec2f(-2.1, 4.3)) - 0.5;
    return n1 * 0.055 + n2 * 0.018;
}

fn sandSlopeMacro(xz: vec2f) -> f32 {
    let uu = clamp((xz.x + BLOCK_HALF.x) / (2.0 * BLOCK_HALF.x), 0.0, 1.0);
    let baseSlope = 0.15 + 0.80 * mix(uu, smoothstep(0.0, 1.0, uu), 0.35);
    let berm = 0.055 * exp(-pow((uu - 0.76) * 3.6, 2.0));
    let swashArc = 0.032 * sin(xz.y * 1.85 + 0.45) * (1.0 - 0.4 * uu);
    let macroUndul = (fbm2(xz * 1.15 + vec2f(1.2, 2.7)) - 0.5) * 0.055;
    return baseSlope + berm + swashArc + macroUndul;
}

fn sandRipples(xz: vec2f, macroY: f32) -> f32 {
    let wt = getWaterTableY();
    let dryFactor = smoothstep(wt + 0.02, wt + 0.22, macroY);
    let warp = fbm2(xz * 1.8 + vec2f(5.2, -3.1)) * 0.38;
    let phase = (xz.x * 0.92 + xz.y * 0.38) * 14.5 + warp * 5.2;
    let r = sin(phase) + 0.24 * sin(2.0 * phase - 0.65);
    let r2 = sin((xz.x * 0.85 - xz.y * 0.52) * 29.0 + warp * 3.0) * 0.15;
    return (r * 0.0135 + r2 * 0.004) * dryFactor;
}

fn sandSurfaceHeight(xz: vec2f) -> f32 {
    let macroY = sandSlopeMacro(xz);
    let ripples = sandRipples(xz, macroY);
    let micro = (vnoise2(xz * 18.0) - 0.5) * 0.0045;
    return macroY + ripples + micro;
}

fn sdRoundBox2D(p: vec2f, b: vec2f, r: f32) -> f32 {
    let q = abs(p) - b + vec2f(r);
    return length(max(q, vec2f(0.0))) + min(max(q.x, q.y), 0.0) - r;
}

fn smin(a: f32, b: f32, k: f32) -> f32 {
    let h = clamp(0.5 + 0.5 * (b - a) / k, 0.0, 1.0);
    return mix(b, a, h) - k * h * (1.0 - h);
}

fn smax(a: f32, b: f32, k: f32) -> f32 {
    return -smin(-a, -b, k);
}

fn sdHero(p: vec3f) -> f32 {
    let dPlan = sdRoundBox2D(p.xz, BLOCK_HALF.xz, 0.022);
    let dBase = -p.y;
    let hTop = sandSurfaceHeight(p.xz);
    let wt = getWaterTableY();
    let wave = 0.0012 * sin(p.x * 16.0 - u.time * 1.4) * cos(p.z * 11.0 + u.time * 0.9);
    let hWater = wt - 0.012 + wave;
    let hCombined = smax(hTop, hWater, 0.018);
    let dTop = (p.y - hCombined) * 0.65;

    var dBlock = smax(dPlan, dBase, 0.008);
    dBlock = smax(dBlock, dTop, 0.012);
    return dBlock;
}

fn map(p: vec3f) -> f32 {
    return min(sdHero(p), p.y);
}

fn calcNormal(p: vec3f) -> vec3f {
    let k = vec2f(1.0, -1.0);
    let e = 0.0012;
    let kxyy = vec3f(k.x, k.y, k.y);
    let kyyx = vec3f(k.y, k.y, k.x);
    let kyxy = vec3f(k.y, k.x, k.y);
    let kxxx = vec3f(k.x, k.x, k.x);
    return normalize(
        kxyy * map(p + kxyy * e) +
        kyyx * map(p + kyyx * e) +
        kyxy * map(p + kyxy * e) +
        kxxx * map(p + kxxx * e)
    );
}

fn calcSoftShadow(ro: vec3f, rd: vec3f, tMax: f32, k: f32) -> f32 {
    var res = 1.0;
    var t = 0.025;
    for (var i: i32 = 0; i < 64; i = i + 1) {
        let h = sdHero(ro + rd * t);
        if (h < 0.0005) { return 0.0; }
        res = min(res, k * h / t);
        t += max(h, 0.015);
        if (t > tMax) { break; }
    }
    return clamp(res, 0.0, 1.0);
}

fn calcAO(pos: vec3f, nor: vec3f) -> f32 {
    var occ = 0.0;
    var sca = 1.0;
    for (var i: i32 = 0; i < 5; i = i + 1) {
        let h = 0.02 + 0.11 * f32(i) / 4.0;
        let d = map(pos + h * nor);
        occ += (h - d) * sca;
        sca *= 0.72;
    }
    return clamp(1.0 - 2.1 * occ, 0.08, 1.0);
}

struct LightRig {
    keyDir: vec3f,
    keyCol: vec3f,
    fillDir: vec3f,
    fillCol: vec3f,
    rimDir: vec3f,
    rimCol: vec3f,
    exposure: f32,
};

fn getLightRig() -> LightRig {
    var rig: LightRig;
    if (u.light_mode == 1) {
        rig.keyDir = normalize(vec3f(0.58, 0.72, 0.38));
        rig.keyCol = vec3f(2.55);
        rig.fillDir = normalize(vec3f(-0.68, 0.55, 0.48));
        rig.fillCol = vec3f(0.75);
        rig.rimDir = normalize(vec3f(-0.25, 0.52, -0.82));
        rig.rimCol = vec3f(0.95);
        rig.exposure = 1.05;
    } else if (u.light_mode == 2) {
        rig.keyDir = normalize(vec3f(0.88, 0.24, 0.41));
        rig.keyCol = vec3f(3.15, 2.95, 2.68);
        rig.fillDir = normalize(vec3f(-0.62, 0.68, 0.39));
        rig.fillCol = vec3f(0.52, 0.58, 0.68);
        rig.rimDir = normalize(vec3f(-0.35, 0.38, -0.85));
        rig.rimCol = vec3f(0.78, 0.84, 0.94);
        rig.exposure = 1.08;
    } else if (u.light_mode == 3) {
        rig.keyDir = normalize(vec3f(-0.32, 0.48, -0.82));
        rig.keyCol = vec3f(3.35, 3.22, 3.05);
        rig.fillDir = normalize(vec3f(0.45, 0.62, 0.64));
        rig.fillCol = vec3f(0.78, 0.82, 0.88);
        rig.rimDir = normalize(vec3f(0.72, 0.44, -0.53));
        rig.rimCol = vec3f(1.10, 1.04, 0.96);
        rig.exposure = 1.02;
    } else {
        rig.keyDir = normalize(vec3f(0.56, 0.68, 0.47));
        rig.keyCol = vec3f(2.75, 2.68, 2.55);
        rig.fillDir = normalize(vec3f(-0.68, 0.54, 0.50));
        rig.fillCol = vec3f(0.68, 0.74, 0.84);
        rig.rimDir = normalize(vec3f(-0.30, 0.50, -0.81));
        rig.rimCol = vec3f(1.05, 1.08, 1.15);
        rig.exposure = 1.00;
    }
    return rig;
}

fn sampleStudioSky(rd: vec3f, rig: LightRig) -> vec3f {
    let neutral = select(0.0, 1.0, u.light_mode == 1);
    let zenCol = mix(vec3f(0.24, 0.26, 0.29), vec3f(0.26), neutral);
    let horCol = mix(vec3f(0.44, 0.45, 0.47), vec3f(0.45), neutral);
    let gndCol = mix(vec3f(0.14, 0.14, 0.15), vec3f(0.14), neutral);

    let h = clamp(rd.y, -1.0, 1.0);
    var col = mix(horCol, zenCol, smoothstep(0.0, 0.75, max(h, 0.0)));
    col = mix(col, gndCol, smoothstep(0.0, -0.35, min(h, 0.0)));

    let topDir = normalize(vec3f(0.08, 0.96, -0.25));
    let topBox = smoothstep(0.74, 0.90, dot(rd, topDir));
    col += mix(vec3f(0.95, 0.97, 1.0), vec3f(0.97), neutral) * topBox * 0.85;

    let kUp = normalize(cross(rig.keyDir, vec3f(0.0, 1.0, 0.0)));
    let kSide = cross(kUp, rig.keyDir);
    let kd = dot(rd, rig.keyDir);
    if (kd > 0.0) {
        let kUV = vec2f(dot(rd, kUp), dot(rd, kSide)) / max(kd, 0.15);
        let boxDist = max(abs(kUV.x) - 0.34, abs(kUV.y) - 0.24);
        let keyBox = smoothstep(0.08, -0.04, boxDist);
        col += rig.keyCol * keyBox * 0.85;
    }

    let stripDir = normalize(vec3f(-0.35, 0.44, -0.82));
    let sRight = normalize(cross(vec3f(0.0, 1.0, 0.0), stripDir));
    let sUp = cross(stripDir, sRight);
    let sd = dot(rd, stripDir);
    if (sd > 0.0) {
        let sUV = vec2f(dot(rd, sRight), dot(rd, sUp)) / max(sd, 0.15);
        let stripDist = max(abs(sUV.x) - 0.65, abs(sUV.y) - 0.16);
        let stripBox = smoothstep(0.09, -0.03, stripDist);
        let stripBoost = select(0.75, 1.55, u.light_mode == 3);
        col += mix(vec3f(1.05, 1.07, 1.12), vec3f(1.08), neutral) * stripBox * stripBoost;
    }

    let negFlagL = smoothstep(0.55, 0.82, dot(rd, normalize(vec3f(-0.92, 0.16, 0.34))));
    let negFlagR = smoothstep(0.62, 0.86, dot(rd, normalize(vec3f(0.94, 0.12, -0.30))));
    col *= (1.0 - 0.58 * negFlagL) * (1.0 - 0.42 * negFlagR);

    return col;
}

fn D_GGX(NoH: f32, a: f32) -> f32 {
    let a2 = a * a;
    let d = (NoH * NoH) * (a2 - 1.0) + 1.0;
    return a2 / max(PI * d * d, 1e-5);
}

fn G_Smith(NoV: f32, NoL: f32, rough: f32) -> f32 {
    let r = rough + 1.0;
    let k = (r * r) / 8.0;
    let gv = NoV / (NoV * (1.0 - k) + k);
    let gl = NoL / (NoL * (1.0 - k) + k);
    return gv * gl;
}

fn F_Schlick(cosTheta: f32, F0: vec3f) -> vec3f {
    return F0 + (vec3f(1.0) - F0) * pow(clamp(vec3f(1.0 - cosTheta), vec3f(0.0), vec3f(1.0)), vec3f(5.0));
}

fn orenNayar(N: vec3f, V: vec3f, L: vec3f, rough: f32) -> f32 {
    let NoL = max(dot(N, L), 0.0);
    let NoV = max(dot(N, V), 0.0);
    if (NoL <= 0.0) { return 0.0; }
    let s2 = rough * rough;
    let A = 1.0 - 0.5 * (s2 / (s2 + 0.33));
    let B = 0.45 * (s2 / (s2 + 0.09));
    let Vp = V - N * NoV;
    let Lp = L - N * NoL;
    var cosPhi = 0.0;
    let lenVL = length(Vp) * length(Lp);
    if (lenVL > 1e-4) { cosPhi = max(0.0, dot(Vp, Lp) / lenVL); }
    let sinAlpha = sqrt(max(0.0, 1.0 - min(NoL, NoV) * min(NoL, NoV)));
    let tanBeta = sqrt(max(0.0, 1.0 - max(NoL, NoV) * max(NoL, NoV))) / max(max(NoL, NoV), 0.05);
    return NoL * (A + B * cosPhi * sinAlpha * tanBeta);
}

fn evalDirectLight(
    N_base: vec3f, N_film: vec3f, V: vec3f, L: vec3f, lightCol: vec3f,
    albedo: vec3f, roughBase: f32, filmWeight: f32, filmRough: f32,
    sparkleMask: f32, N_sparkle: vec3f, shadow: f32
) -> vec3f {
    let NoL = max(dot(N_base, L), 0.0);
    let NoV = max(dot(N_base, V), 0.001);
    let H = normalize(V + L);
    let NoH = max(dot(N_base, H), 0.0);
    let VoH = max(dot(V, H), 0.0);

    let diffTerm = orenNayar(N_base, V, L, roughBase);
    let F_base = F_Schlick(VoH, vec3f(0.035));
    let kd = vec3f(1.0) - F_base;

    let a = max(roughBase * roughBase, 0.002);
    let D = D_GGX(NoH, a);
    let G = G_Smith(NoV, max(NoL, 0.001), roughBase);
    let specBase = (D * G * F_base) / max(4.0 * NoV * NoL, 0.001);

    let NoL_f = max(dot(N_film, L), 0.0);
    let NoV_f = max(dot(N_film, V), 0.001);
    let NoH_f = max(dot(N_film, H), 0.0);
    let F_water = F_Schlick(VoH, vec3f(0.02));

    let af = max(filmRough * filmRough, 0.0015);
    let Df = D_GGX(NoH_f, af);
    let Gf = G_Smith(NoV_f, max(NoL_f, 0.001), filmRough);
    let specFilm = (Df * Gf * F_water) / max(4.0 * NoV_f * NoL_f, 0.001);

    let NoH_s = max(dot(N_sparkle, H), 0.0);
    let glint = pow(NoH_s, 180.0) * sparkleMask * 1.65 * NoL;

    let underLayer = (kd * albedo / PI) * diffTerm + specBase * NoL + vec3f(glint);
    let waterTrans = mix(vec3f(1.0), vec3f(1.0) - F_water, filmWeight);
    let total = underLayer * waterTrans + specFilm * NoL_f * filmWeight;

    return total * lightCol * shadow;
}

fn acesToneMap(x: vec3f) -> vec3f {
    let a = 2.51;
    let b = 0.03;
    let c = 2.43;
    let d = 0.59;
    let e = 0.14;
    return clamp((x * (a * x + b)) / (x * (c * x + d) + e), vec3f(0.0), vec3f(1.0));
}

struct SandMat {
    albedo: vec3f,
    nBase: vec3f,
    nFilm: vec3f,
    roughBase: f32,
    filmWeight: f32,
    filmRough: f32,
    sparkle: f32,
    nSparkle: vec3f,
};

fn evalSandMaterial(p: vec3f, N_geom: vec3f) -> SandMat {
    let wt = getWaterTableY();
    let capVar = capillaryOffset(p.xz);

    let topMask = smoothstep(0.35, 0.72, N_geom.y);
    let sideMask = 1.0 - topMask;

    let strataWarp = fbm2(p.xz * 1.4 + vec2f(0.8, -1.3)) * 0.045;
    let strataCoord = (p.y - 0.18 * (p.x / BLOCK_HALF.x) + strataWarp) * 28.0;
    let strataBand = sin(strataCoord) * 0.5 + 0.5;
    let heavyMineralBand = smoothstep(0.78, 0.96, sin(strataCoord * 0.62 + 1.4) * 0.5 + 0.5);
    let strataWick = heavyMineralBand * 0.022 * sideMask;

    let hAboveWT = p.y - (wt + capVar + strataWick);

    var filmWeight = 1.0 - smoothstep(-0.008, 0.052, hAboveWT);
    filmWeight *= mix(0.28, 1.0, topMask);

    var moisture = 1.0 - smoothstep(0.075, 0.215, hAboveWT);
    let microWick = (vnoise3(p * 34.0) - 0.5) * 0.032;
    moisture = clamp(1.0 - smoothstep(0.065, 0.210, hAboveWT + microWick), 0.0, 1.0);

    let grainScale = 64.0;
    let vor1 = sandVoronoi(p * grainScale);
    let vor2 = sandVoronoi(p * (grainScale * 1.85) + vec3f(11.3, 4.7, -8.2));
    let grainId = vor1.z;
    let grainEdge = smoothstep(0.0, 0.26, vor1.y);
    let grainDome = clamp(1.0 - vor1.x * 1.18, 0.0, 1.0);

    let quartzPale = vec3f(0.76, 0.69, 0.56);
    let quartzClear = vec3f(0.83, 0.78, 0.67);
    let feldspar = vec3f(0.68, 0.57, 0.44);
    let shellIvory = vec3f(0.86, 0.82, 0.74);
    let darkMafic = vec3f(0.24, 0.21, 0.19);

    var dryGrainCol = mix(quartzPale, quartzClear, smoothstep(0.15, 0.72, grainId));
    dryGrainCol = mix(dryGrainCol, feldspar, smoothstep(0.62, 0.78, grainId) * 0.8);
    dryGrainCol = mix(dryGrainCol, shellIvory, smoothstep(0.82, 0.91, grainId) * 0.85);
    dryGrainCol = mix(dryGrainCol, darkMafic, smoothstep(0.935, 0.975, grainId));

    let macroVar = fbm2(p.xz * 2.6 + vec2f(-1.4, 2.3));
    dryGrainCol *= mix(0.93, 1.06, macroVar);
    dryGrainCol *= mix(0.84, 1.03, grainEdge);
    var strataTint = mix(vec3f(1.0), vec3f(0.76, 0.71, 0.64), heavyMineralBand * 0.55);
    strataTint *= mix(0.95, 1.04, strataBand);
    dryGrainCol *= mix(vec3f(1.0), strataTint, sideMask * 0.85);

    let wetGrainCol = pow(max(dryGrainCol, vec3f(0.01)), vec3f(1.52)) * 0.36;
    let satGrainCol = wetGrainCol * 0.82;
    var albedo = mix(dryGrainCol, wetGrainCol, moisture);
    albedo = mix(albedo, satGrainCol, filmWeight * 0.75);

    if (u.light_mode == 1) {
        let lum = dot(albedo, vec3f(0.2126, 0.7152, 0.0722));
        albedo = vec3f(lum);
    }

    let upRef = select(vec3f(1.0, 0.0, 0.0), vec3f(0.0, 1.0, 0.0), abs(N_geom.y) < 0.95);
    let T = normalize(cross(upRef, N_geom));
    let B = cross(N_geom, T);

    let gRand = hash33(floor(p * grainScale) + vec3f(grainId * 13.7)) * 2.0 - vec3f(1.0);
    let gRand2 = hash33(floor(p * (grainScale * 1.85)) + vec3f(vor2.z * 7.1)) * 2.0 - vec3f(1.0);
    var bumpAmp = mix(0.26, 0.34, moisture * (1.0 - filmWeight));
    bumpAmp *= mix(1.0, 0.32, filmWeight);
    bumpAmp *= mix(0.75, 1.0, topMask);

    let grainPerturb = (T * (gRand.x * 0.75 + gRand2.x * 0.35) +
                        B * (gRand.y * 0.75 + gRand2.y * 0.35)) * bumpAmp * (0.45 + 0.55 * grainDome);
    let N_base = normalize(N_geom + grainPerturb);

    let pooledMask = 1.0 - smoothstep(-0.018, 0.012, p.y - (wt - 0.012));
    let N_waterUp = vec3f(0.0, 1.0, 0.0);
    let wRip = vec2f(
        cos(p.x * 22.0 + p.z * 7.0 - u.time * 1.2),
        sin(p.z * 19.0 - p.x * 9.0 + u.time * 0.8)
    ) * 0.008;
    let N_filmTarget = normalize(mix(N_geom, N_waterUp, pooledMask * 0.75 * topMask) + vec3f(wRip.x, 0.0, wRip.y) * pooledMask);
    let N_film = normalize(mix(N_base, N_filmTarget, clamp(filmWeight * 0.92 + 0.08, 0.0, 1.0)));

    var roughBase = mix(0.89, 0.74, moisture);
    roughBase = mix(roughBase, 0.42, filmWeight);
    var filmRough = mix(0.16, 0.032, smoothstep(0.15, 0.92, filmWeight));
    filmRough = mix(filmRough, 0.022, pooledMask * topMask);

    let dryMask = (1.0 - moisture) * topMask;
    let facetSel = smoothstep(0.68, 0.92, hash13(floor(p * grainScale) + vec3f(4.1, 9.2, 2.7)));
    let N_sparkle = normalize(N_geom + (T * gRand.x + B * gRand.y) * 0.65);

    var m: SandMat;
    m.albedo = albedo;
    m.nBase = N_base;
    m.nFilm = N_film;
    m.roughBase = roughBase;
    m.filmWeight = filmWeight;
    m.filmRough = filmRough;
    m.sparkle = dryMask * facetSel * 0.55;
    m.nSparkle = N_sparkle;
    return m;
}

fn shadeBench(p: vec3f, V: vec3f, rig: LightRig) -> vec3f {
    let N = vec3f(0.0, 1.0, 0.0);
    let neutral = select(0.0, 1.0, u.light_mode == 1);

    let grain = (fbm2(p.xz * 4.5) - 0.5) * 0.035 + (vnoise2(p.xz * 38.0) - 0.5) * 0.015;
    var benchCol = mix(vec3f(0.46, 0.45, 0.43), vec3f(0.45), neutral) + vec3f(grain);

    let dPlan = sdRoundBox2D(p.xz, BLOCK_HALF.xz, 0.022);
    let wetSide = smoothstep(0.35, -0.85, p.x);
    let benchDamp = (1.0 - smoothstep(0.0, 0.16 + 0.12 * clamp(u.open, 0.0, 1.0), dPlan)) * wetSide;
    benchCol *= mix(1.0, 0.72, benchDamp * 0.65);

    let distFade = smoothstep(2.2, 11.0, length(p.xz));

    let ao = calcAO(p, N);
    let shKey = calcSoftShadow(p + N * 0.014, rig.keyDir, 6.0, 9.0);
    let shFill = calcSoftShadow(p + N * 0.014, rig.fillDir, 5.0, 5.0);

    let rough = mix(0.78, 0.34, benchDamp * 0.6);

    var col = vec3f(0.0);
    col += evalDirectLight(N, N, V, rig.keyDir, rig.keyCol, benchCol, rough, 0.0, 0.1, 0.0, N, shKey);
    col += evalDirectLight(N, N, V, rig.fillDir, rig.fillCol, benchCol, rough, 0.0, 0.1, 0.0, N, mix(0.35, 1.0, shFill));
    col += evalDirectLight(N, N, V, rig.rimDir, rig.rimCol, benchCol, rough, 0.0, 0.1, 0.0, N, 1.0) * 0.45;

    let envDiff = sampleStudioSky(N, rig);
    let R = reflect(-V, N);
    let envSpec = sampleStudioSky(R, rig);
    let NoV = max(dot(N, V), 0.001);
    let F = F_Schlick(NoV, vec3f(0.03));

    col += (benchCol / PI) * envDiff * ao * 0.85;
    col += envSpec * F * (1.0 - rough * 0.75) * ao * 0.35;

    let bgCol = sampleStudioSky(normalize(vec3f(p.x, 0.08, p.z)), rig);
    col = mix(col, bgCol, distFade * 0.85);
    return col;
}

fn shadeHero(p: vec3f, N_geom: vec3f, V: vec3f, rig: LightRig) -> vec3f {
    let sm = evalSandMaterial(p, N_geom);

    let ao = calcAO(p, N_geom);
    let shKey = calcSoftShadow(p + N_geom * 0.014, rig.keyDir, 5.5, 12.0);
    let shFill = calcSoftShadow(p + N_geom * 0.014, rig.fillDir, 4.5, 6.0);
    let shRim = calcSoftShadow(p + N_geom * 0.014, rig.rimDir, 5.0, 8.0);

    var col = vec3f(0.0);
    col += evalDirectLight(sm.nBase, sm.nFilm, V, rig.keyDir, rig.keyCol, sm.albedo, sm.roughBase, sm.filmWeight, sm.filmRough, sm.sparkle, sm.nSparkle, shKey);
    col += evalDirectLight(sm.nBase, sm.nFilm, V, rig.fillDir, rig.fillCol, sm.albedo, sm.roughBase, sm.filmWeight, sm.filmRough, sm.sparkle, sm.nSparkle, mix(0.4, 1.0, shFill));
    col += evalDirectLight(sm.nBase, sm.nFilm, V, rig.rimDir, rig.rimCol, sm.albedo, sm.roughBase, sm.filmWeight, sm.filmRough, sm.sparkle, sm.nSparkle, shRim);

    let envDiff = sampleStudioSky(sm.nBase, rig);
    let benchBounce = mix(vec3f(0.26, 0.25, 0.23), vec3f(0.25), select(0.0, 1.0, u.light_mode == 1));
    let bounceMask = clamp(0.5 - 0.5 * N_geom.y, 0.0, 1.0) * smoothstep(0.85, 0.0, p.y);
    let irr = mix(envDiff, benchBounce, bounceMask * 0.45);

    let R_film = reflect(-V, sm.nFilm);
    let envSpecSharp = sampleStudioSky(R_film, rig);
    let envSpecSoft = sampleStudioSky(normalize(mix(R_film, sm.nBase, sm.roughBase * 0.85)), rig);

    let NoV_b = max(dot(sm.nBase, V), 0.001);
    let NoV_f = max(dot(sm.nFilm, V), 0.001);
    let F_b = F_Schlick(NoV_b, vec3f(0.035));
    let F_f = F_Schlick(NoV_f, vec3f(0.02));

    let waterTrans = mix(vec3f(1.0), vec3f(1.0) - F_f, sm.filmWeight);
    let ambDiff = (sm.albedo / PI) * irr * ao * 0.92 * waterTrans;
    let ambSpecBase = envSpecSoft * F_b * (1.0 - sm.roughBase * 0.78) * ao * 0.35 * waterTrans;
    let ambSpecFilm = envSpecSharp * F_f * sm.filmWeight * (1.0 - sm.filmRough * 1.4) * mix(0.55, 1.0, ao) * 1.35;

    col += ambDiff + ambSpecBase + ambSpecFilm;
    return col;
}

struct Camera {
    ro: vec3f,
    ta: vec3f,
    fl: f32,
};

fn setupCamera() -> Camera {
    var cam: Camera;
    let wt = getWaterTableY();
    if (u.cam_mode == 1) {
        let openVal = clamp(u.open, 0.0, 1.0);
        let focusX = mix(-0.62, 0.58, openVal);
        let focusY = clamp(wt + 0.07, 0.25, 0.86);
        cam.ta = vec3f(focusX, focusY, 0.14);
        cam.ro = cam.ta + vec3f(-0.18, 0.62, 1.24);
        cam.fl = 2.65;
    } else {
        cam.ta = vec3f(0.0, 0.34, 0.0);
        cam.ro = vec3f(-0.65, 2.35, 4.95);
        cam.fl = 2.05;
    }
    return cam;
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    let uv = (fc - 0.5 * u.res.xy) / u.res.y;

    let cam = setupCamera();
    let ro = cam.ro;
    let ta = cam.ta;
    let fl = cam.fl;

    let cw = normalize(ta - ro);
    let cu = normalize(cross(cw, vec3f(0.0, 1.0, 0.0)));
    let cv = cross(cu, cw);
    let rd = normalize(uv.x * cu + uv.y * cv + fl * cw);

    let rig = getLightRig();

    var t = 0.0;
    let tMax = 18.0;
    var hit = false;
    for (var i: i32 = 0; i < 128; i = i + 1) {
        let p = ro + rd * t;
        let d = map(p);
        if (d < 0.0006) {
            hit = true;
            break;
        }
        t += d;
        if (t > tMax) { break; }
    }

    var col: vec3f;
    if (hit) {
        let p = ro + rd * t;
        let dHero = sdHero(p);
        let isBench = (p.y <= dHero + 0.001);

        if (isBench) {
            col = shadeBench(p, -rd, rig);
        } else {
            let N = calcNormal(p);
            col = shadeHero(p, N, -rd, rig);
        }
    } else {
        col = sampleStudioSky(rd, rig);
    }

    let q = fc / u.res;
    let vig = pow(16.0 * q.x * q.y * (1.0 - q.x) * (1.0 - q.y), 0.08);
    col *= mix(0.90, 1.0, vig);

    col *= rig.exposure;
    col = acesToneMap(col);
    col = pow(col, vec3f(1.0 / 2.2));

    return vec4f(col, 1.0);
}
