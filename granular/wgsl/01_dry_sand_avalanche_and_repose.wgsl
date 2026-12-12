// Ported from granular/lib/01_dry_sand_avalanche_and_repose.glsl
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
const TAN_34: f32 = 0.6745085;

fn hash11(p_in: f32) -> f32 {
    var p = fract(p_in * 0.1031);
    p = p * (p + 33.33);
    p = p * (p + p);
    return fract(p);
}

fn hash12(p: vec2f) -> f32 {
    var p3 = fract(vec3f(p.x, p.y, p.x) * 0.1031);
    p3 += vec3f(dot(p3, vec3f(p3.y, p3.z, p3.x) + 33.33));
    return fract((p3.x + p3.y) * p3.z);
}

fn hash22(p: vec2f) -> vec2f {
    var p3 = fract(vec3f(p.x, p.y, p.x) * vec3f(0.1031, 0.1030, 0.0973));
    p3 += vec3f(dot(p3, vec3f(p3.y, p3.z, p3.x) + 33.33));
    return fract(vec2f((p3.x + p3.y) * p3.z, (p3.x + p3.z) * p3.y));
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
    let a = hash12(i);
    let b = hash12(i + vec2f(1.0, 0.0));
    let c = hash12(i + vec2f(0.0, 1.0));
    let d = hash12(i + vec2f(1.0, 1.0));
    return mix(mix(a, b, uu.x), mix(c, d, uu.x), uu.y);
}

fn fbm2(p_in: vec2f) -> f32 {
    var p = p_in;
    var v = 0.0;
    var a = 0.5;
    let rot = mat2x2f(0.80, -0.60, 0.60, 0.80);
    for (var i: i32 = 0; i < 4; i = i + 1) {
        v += a * vnoise2(p);
        p = rot * p * 2.03 + vec2f(17.1, 31.7);
        a *= 0.5;
    }
    return v;
}

fn smin(a: f32, b: f32, k: f32) -> f32 {
    let h = max(k - abs(a - b), 0.0) / k;
    return min(a, b) - h * h * k * 0.25;
}

fn smax(a: f32, b: f32, k: f32) -> f32 {
    return -smin(-a, -b, k);
}

struct SandFieldInfo {
    height: f32,
    slipActivity: f32,
    slumpFresh: f32,
    lobeLevee: f32,
    flowPhase: f32,
};

fn evalSandPile(xz: vec2f) -> SandFieldInfo {
    var info: SandFieldInfo;
    info.slipActivity = 0.0;
    info.slumpFresh = 0.0;
    info.lobeLevee = 0.0;
    info.flowPhase = 0.0;

    let openVal = clamp(u.open, 0.0, 1.0);
    let openEase = openVal * openVal * (3.0 - 2.0 * openVal);

    let ridgeA = vec2f(-0.11, -0.03);
    let ridgeB = vec2f(0.11, 0.04);
    let pa = xz - ridgeA;
    let ba = ridgeB - ridgeA;
    let hSeg = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
    let dRidge = length(pa - ba * hSeg);

    let r = length(xz);
    let ang = atan2(xz.x, xz.y);

    let baseR = 1.35
        + 0.045 * cos(ang * 2.0 - 0.6)
        + 0.030 * cos(ang * 3.0 + 1.1)
        + 0.022 * cos(ang * 5.0 - 0.4);

    let rEff = sqrt(dRidge * dRidge + 0.00055) - 0.02345;
    var coneH = (baseR - rEff) * TAN_34;

    let toeFactor = smoothstep(0.68, 1.08, r / baseR);
    let apronFlare = 0.055 * pow(max(0.0, 1.0 - abs(r / baseR - 0.96) * 2.8), 2.0);
    coneH += apronFlare * toeFactor;

    let rn = r / max(baseR, 0.001);
    var lobeRelief = 0.0;
    var leveeAccum = 0.0;

    for (var i: i32 = 0; i < 6; i = i + 1) {
        let fi = f32(i);
        let cAng = -2.6 + fi * 1.0472 + 0.18 * sin(fi * 2.7);
        let dAng = atan2(sin(ang - cAng), cos(ang - cAng));
        let width = 0.16 + 0.05 * hash11(fi + 3.1) + 0.09 * smoothstep(0.2, 0.95, rn);
        let crossProfile = exp(-(dAng * dAng) / (2.0 * width * width));

        let chuteCut = -0.022 * crossProfile * smoothstep(0.08, 0.25, rn) * (1.0 - smoothstep(0.45, 0.72, rn));
        let snoutEnd = 0.78 + 0.16 * hash11(fi + 11.4);
        let lobeBody = 0.034 * crossProfile * smoothstep(0.32, 0.62, rn) * (1.0 - smoothstep(snoutEnd - 0.08, snoutEnd + 0.05, rn));

        let flank = exp(-pow((abs(dAng) - width * 0.92) / (width * 0.34), 2.0));
        let levee = 0.011 * flank * smoothstep(0.22, 0.55, rn) * (1.0 - smoothstep(snoutEnd - 0.05, snoutEnd + 0.04, rn));

        lobeRelief += chuteCut + lobeBody + levee;
        leveeAccum += levee * 30.0;
    }

    var slipRelief = 0.0;
    for (var i: i32 = 0; i < 3; i = i + 1) {
        let fi = f32(i);
        let sAng = -0.58 + fi * 0.62;
        let dAng = atan2(sin(ang - sAng), cos(ang - sAng));
        let cycle = fract(u.time * (0.11 + 0.025 * fi) + fi * 0.37);
        let headR = mix(0.16, 0.96, cycle);
        let tailR = max(0.08, headR - 0.36);

        let w = 0.075 + 0.04 * smoothstep(0.15, 0.9, rn);
        let angMask = exp(-(dAng * dAng) / (2.0 * w * w));
        let radMask = smoothstep(tailR, tailR + 0.12, rn) * (1.0 - smoothstep(headR - 0.05, headR + 0.03, rn));
        let snoutBump = exp(-pow((rn - (headR - 0.03)) / 0.045, 2.0));

        let tongue = angMask * (radMask * 0.011 + snoutBump * 0.008) * sin(cycle * PI);
        let stria = sin(dAng * 55.0 + fbm2(xz * 8.0) * 2.5) * 0.0022 * angMask * radMask;

        slipRelief += tongue + stria;
        info.slipActivity = max(info.slipActivity, angMask * radMask * sin(cycle * PI));
        info.flowPhase += angMask * radMask * cycle * 0.55;
    }

    var slumpRelief = 0.0;
    if (openVal > 0.001) {
        let slumpAng = 0.10;
        let dAng = atan2(sin(ang - slumpAng), cos(ang - slumpAng));
        let slumpW = mix(0.18, 0.34, smoothstep(0.10, 1.05, rn));

        let scarpR = 0.15 + 0.12 * (dAng / slumpW) * (dAng / slumpW);
        let inChute = exp(-pow(dAng / slumpW, 4.0));
        let scarpMask = smoothstep(scarpR - 0.03, scarpR + 0.06, rn) * (1.0 - smoothstep(0.48, 0.78, rn));

        let scarDepth = -0.145 * openEase * inChute * scarpMask;

        let surgeFront = mix(0.45, 1.18, openEase);
        let surgeTail = mix(0.28, 0.54, openEase);
        let lobeLong = smoothstep(surgeTail, surgeTail + 0.16, rn) * (1.0 - smoothstep(surgeFront - 0.11, surgeFront + 0.04, rn));
        let lobeWidth = mix(0.22, 0.42, smoothstep(0.45, 1.15, rn));
        let lobeLat = exp(-pow(dAng / lobeWidth, 4.0));

        let snoutArch = 0.115 * openEase * lobeLat * lobeLong;
        let wrinkles = 0.011 * openEase * lobeLat * lobeLong * sin((rn - surgeFront) * 48.0 + dAng * 4.0);

        let shearSide = exp(-pow((abs(dAng) - slumpW * 0.96) / 0.075, 2.0));
        let shearLevee = 0.032 * openEase * shearSide * smoothstep(0.18, 0.35, rn) * (1.0 - smoothstep(surgeFront - 0.05, surgeFront + 0.05, rn));

        let crestBite = -0.028 * openEase * exp(-pow(dAng / 0.24, 2.0)) * (1.0 - smoothstep(0.0, 0.24, rn));

        slumpRelief = scarDepth + snoutArch + wrinkles + shearLevee + crestBite;

        let freshMask = max(inChute * scarpMask, lobeLat * lobeLong);
        info.slumpFresh = clamp(freshMask * openEase * 1.35, 0.0, 1.0);
        info.flowPhase += freshMask * openEase * 1.25;
        leveeAccum += shearLevee * 28.0;
    }

    let microRipple = (fbm2(vec2f(ang * 5.5, r * 11.0)) - 0.5) * 0.014 * smoothstep(0.05, 0.35, rn);
    let fineGrainBump = (vnoise2(xz * 68.0) - 0.5) * 0.0038;

    let h = coneH + lobeRelief + slipRelief + slumpRelief + microRipple + fineGrainBump;

    info.height = h;
    info.lobeLevee = clamp(leveeAccum, 0.0, 1.0);
    return info;
}

fn mapStrayGrains(p: vec3f) -> f32 {
    let r = length(p.xz);
    if (p.y > 0.08 || r < 1.02 || r > 2.38) {
        return max(p.y - 0.05, max(1.02 - r, r - 2.38)) + 0.025;
    }

    let openVal = clamp(u.open, 0.0, 1.0);
    let ang = atan2(p.x, p.z);
    let frontBoost = smoothstep(0.55, 0.0, abs(ang - 0.10)) * openVal * 0.35;

    let density = smoothstep(2.25, 1.22, r - frontBoost);

    let cellScale = 14.5;
    let g = p.xz * cellScale;
    let id = floor(g);
    let f = fract(g);

    var dMin = 1e5;
    for (var y: i32 = -1; y <= 1; y = y + 1) {
        for (var x: i32 = -1; x <= 1; x = x + 1) {
            let nb = vec2f(f32(x), f32(y));
            let cid = id + nb;
            let rnd = hash22(cid);
            let hExist = hash12(cid + vec2f(41.7));

            if (hExist < density * 0.72) {
                let center = nb + vec2f(0.18) + 0.64 * rnd;
                let diffXZ = (f - center) / cellScale;

                let sizeRnd = hash12(cid + vec2f(93.2));
                let rad = mix(0.0048, 0.0135, sizeRnd * sizeRnd);
                let flatY = mix(0.68, 0.92, hash12(cid + vec2f(17.9)));

                let q = vec3f(diffXZ.x, (p.y - rad * flatY * 0.88) / flatY, diffXZ.y);
                let dGrain = (length(q) - rad) * flatY;
                dMin = min(dMin, dGrain);
            }
        }
    }
    return dMin;
}

fn mapHero(p: vec3f) -> f32 {
    let dBound = length(p - vec3f(0.0, 0.35, 0.0)) - 2.55;
    if (dBound > 0.25) { return dBound; }

    let s = evalSandPile(p.xz);
    let dPile = (p.y - s.height) * 0.56;

    let dStray = mapStrayGrains(p);
    return min(dPile, dStray);
}

fn map(p: vec3f) -> f32 {
    return min(mapHero(p), p.y);
}

fn calcNormal(p: vec3f, eps: f32) -> vec3f {
    let k = vec2f(1.0, -1.0);
    let kxyy = vec3f(k.x, k.y, k.y);
    let kyyx = vec3f(k.y, k.y, k.x);
    let kyxy = vec3f(k.y, k.x, k.y);
    let kxxx = vec3f(k.x, k.x, k.x);
    return normalize(
        kxyy * map(p + kxyy * eps) +
        kyyx * map(p + kyyx * eps) +
        kyxy * map(p + kyxy * eps) +
        kxxx * map(p + kxxx * eps)
    );
}

fn calcSoftShadow(ro: vec3f, rd: vec3f, tMax: f32, k: f32) -> f32 {
    var res = 1.0;
    var t = 0.025;
    for (var i: i32 = 0; i < 64; i = i + 1) {
        let h = mapHero(ro + rd * t);
        if (h < 0.0005) { return 0.0; }
        res = min(res, k * h / t);
        t += max(h, 0.015);
        if (t > tMax) { break; }
    }
    return clamp(res, 0.0, 1.0);
}

fn calcAO(p: vec3f, n: vec3f) -> f32 {
    var occ = 0.0;
    var sca = 1.0;
    for (var i: i32 = 0; i < 5; i = i + 1) {
        let h = 0.018 + 0.055 * f32(i);
        let d = map(p + n * h);
        occ += (h - d) * sca;
        sca *= 0.68;
    }
    return clamp(1.0 - 2.6 * occ, 0.12, 1.0);
}

struct GrainSample {
    distCenter: f32,
    edgeDist: f32,
    grainDir: vec3f,
    cellId: vec3f,
};

fn evalVoronoi3D(p: vec3f) -> GrainSample {
    let i = floor(p);
    let f = fract(p);

    var md = 8.0;
    var md2 = 8.0;
    var mr = vec3f(0.0);
    var mid = vec3f(0.0);

    for (var z: i32 = -1; z <= 1; z = z + 1) {
        for (var y: i32 = -1; y <= 1; y = y + 1) {
            for (var x: i32 = -1; x <= 1; x = x + 1) {
                let g = vec3f(f32(x), f32(y), f32(z));
                let o = hash33(i + g);
                let r = g + (0.15 + 0.70 * o) - f;
                let d = dot(r, r);
                if (d < md) {
                    md2 = md;
                    md = d;
                    mr = r;
                    mid = i + g;
                } else if (d < md2) {
                    md2 = d;
                }
            }
        }
    }

    var gs: GrainSample;
    gs.distCenter = sqrt(md);
    gs.edgeDist = sqrt(md2) - sqrt(md);
    gs.grainDir = normalize(-mr + vec3f(1e-5));
    gs.cellId = mid;
    return gs;
}

fn evalStudioEnv(rd: vec3f, mode: i32) -> vec3f {
    let y = clamp(rd.y, -1.0, 1.0);
    var zenith = vec3f(0.24, 0.25, 0.27);
    var horizon = vec3f(0.42, 0.41, 0.39);
    var floorBounce = vec3f(0.14, 0.13, 0.12);

    if (mode == 1) {
        zenith = vec3f(0.25);
        horizon = vec3f(0.42);
        floorBounce = vec3f(0.14);
    } else if (mode == 2) {
        zenith = vec3f(0.13, 0.14, 0.16);
        horizon = vec3f(0.26, 0.25, 0.24);
        floorBounce = vec3f(0.08, 0.08, 0.08);
    } else if (mode == 3) {
        zenith = vec3f(0.16, 0.17, 0.20);
        horizon = vec3f(0.32, 0.31, 0.30);
        floorBounce = vec3f(0.10, 0.10, 0.10);
    }

    var col = select(
        mix(horizon, floorBounce, pow(max(-y, 0.0), 0.65)),
        mix(horizon, zenith, pow(max(y, 0.0), 0.55)),
        y >= 0.0
    );

    var keyDir = normalize(vec3f(-0.72, 0.78, 0.56));
    var keyCol = vec3f(1.55, 1.44, 1.28);
    var fillDir = normalize(vec3f(0.82, 0.48, 0.42));
    var fillCol = vec3f(0.68, 0.74, 0.84);
    var rimDir = normalize(vec3f(0.28, 0.52, -0.82));
    var rimCol = vec3f(0.85, 0.88, 0.94);

    if (mode == 1) {
        keyCol = vec3f(1.45);
        fillCol = vec3f(0.72);
        rimCol = vec3f(0.80);
    } else if (mode == 2) {
        keyDir = normalize(vec3f(-0.94, 0.25, 0.24));
        keyCol = vec3f(1.90, 1.72, 1.45);
        fillDir = normalize(vec3f(0.75, 0.42, 0.52));
        fillCol = vec3f(0.36, 0.40, 0.48);
        rimCol = vec3f(0.45, 0.48, 0.52);
    } else if (mode == 3) {
        keyDir = normalize(vec3f(0.12, 0.54, -0.83));
        keyCol = vec3f(2.15, 2.02, 1.82);
        fillDir = normalize(vec3f(-0.55, 0.55, 0.72));
        fillCol = vec3f(0.54, 0.56, 0.60);
        rimDir = normalize(vec3f(-0.65, 0.38, -0.68));
        rimCol = vec3f(1.10, 1.05, 0.98);
    }

    let keyBox = smoothstep(0.80, 0.96, dot(rd, keyDir));
    let fillBox = smoothstep(0.72, 0.94, dot(rd, fillDir));
    let rimBox = smoothstep(0.82, 0.97, dot(rd, rimDir));
    let topStrip = smoothstep(0.88, 0.98, rd.y);

    col += keyCol * keyBox * 1.15;
    col += fillCol * fillBox * 0.70;
    col += rimCol * rimBox * 0.85;
    col += vec3f(0.42) * topStrip;

    let negDir1 = normalize(vec3f(0.88, 0.14, -0.45));
    let negDir2 = normalize(vec3f(-0.82, 0.12, -0.56));
    let negFlag1 = smoothstep(0.76, 0.92, dot(rd, negDir1));
    let negFlag2 = smoothstep(0.80, 0.94, dot(rd, negDir2));
    col *= (1.0 - 0.62 * negFlag1) * (1.0 - 0.48 * negFlag2);

    return col;
}

fn orenNayarDiffuse(N: vec3f, V: vec3f, L: vec3f, roughness: f32) -> f32 {
    let NdotL = max(dot(N, L), 0.0);
    let NdotV = max(dot(N, V), 0.0);
    let s2 = roughness * roughness;
    let A = 1.0 - 0.5 * (s2 / (s2 + 0.33));
    let B = 0.45 * (s2 / (s2 + 0.09));
    let Lperp = L - N * NdotL;
    let Vperp = V - N * NdotV;
    let cosPhi = dot(Lperp, Vperp) / max(length(Lperp) * length(Vperp), 1e-4);
    let sinAlpha = sqrt(max(0.0, 1.0 - min(NdotL, NdotV) * min(NdotL, NdotV)));
    let tanBeta = sqrt(max(0.0, 1.0 - max(NdotL, NdotV) * max(NdotL, NdotV))) / max(max(NdotL, NdotV), 0.05);
    return NdotL * (A + B * max(0.0, cosPhi) * sinAlpha * tanBeta);
}

fn ggxD(NdotH: f32, alpha: f32) -> f32 {
    let a2 = alpha * alpha;
    let d = (NdotH * NdotH) * (a2 - 1.0) + 1.0;
    return a2 / (PI * d * d + 1e-5);
}

fn fresnelSchlick(cosTheta: f32, F0: f32) -> f32 {
    return F0 + (1.0 - F0) * pow(clamp(1.0 - cosTheta, 0.0, 1.0), 5.0);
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
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    let uv = (fc - 0.5 * u.res.xy) / u.res.y;

    var ro: vec3f;
    var ta: vec3f;
    var fl: f32;
    if (u.cam_mode == 1) {
        ro = vec3f(0.30, 0.88, 1.32);
        ta = vec3f(0.04, 0.44, 0.24);
        fl = 2.65;
    } else {
        ro = vec3f(0.35, 1.95, 4.45);
        ta = vec3f(0.0, 0.28, 0.0);
        fl = 1.95;
    }

    let cw = normalize(ta - ro);
    let cu = normalize(cross(cw, vec3f(0.0, 1.0, 0.0)));
    let cv = cross(cu, cw);
    let rd = normalize(uv.x * cu + uv.y * cv + fl * cw);

    var t = 0.0;
    let tMax = 14.0;
    var hit = false;
    for (var i: i32 = 0; i < 140; i = i + 1) {
        let p = ro + rd * t;
        let d = map(p);
        if (d < 0.00045 * (1.0 + t * 0.45)) {
            hit = true;
            break;
        }
        t += d;
        if (t > tMax) { break; }
    }

    var col = evalStudioEnv(rd, u.light_mode);
    let bgGrad = smoothstep(-0.35, 0.55, rd.y);
    col = mix(col * 0.78, col, bgGrad);

    if (hit) {
        let p = ro + rd * t;
        let dHero = mapHero(p);
        let isBench = (p.y <= dHero + 0.001);

        let normEps = mix(0.0012, 0.0028, clamp(t / 5.0, 0.0, 1.0));
        var N: vec3f;
        if (isBench) {
            N = vec3f(0.0, 1.0, 0.0);
        } else {
            N = calcNormal(p, normEps);
        }
        let V = -rd;

        var keyDir: vec3f;
        var fillDir: vec3f;
        var rimDir: vec3f;
        var keyCol: vec3f;
        var fillCol: vec3f;
        var rimCol: vec3f;
        var shadowSoftK = 14.0;

        if (u.light_mode == 1) {
            keyDir = normalize(vec3f(-0.72, 0.78, 0.56));
            fillDir = normalize(vec3f(0.82, 0.48, 0.42));
            rimDir = normalize(vec3f(0.28, 0.52, -0.82));
            keyCol = vec3f(2.25);
            fillCol = vec3f(0.58);
            rimCol = vec3f(0.45);
        } else if (u.light_mode == 2) {
            keyDir = normalize(vec3f(-0.94, 0.25, 0.24));
            fillDir = normalize(vec3f(0.75, 0.42, 0.52));
            rimDir = normalize(vec3f(0.22, 0.45, -0.86));
            keyCol = vec3f(3.10, 2.72, 2.25);
            fillCol = vec3f(0.32, 0.36, 0.44);
            rimCol = vec3f(0.42, 0.44, 0.48);
            shadowSoftK = 20.0;
        } else if (u.light_mode == 3) {
            keyDir = normalize(vec3f(0.12, 0.54, -0.83));
            fillDir = normalize(vec3f(-0.55, 0.55, 0.72));
            rimDir = normalize(vec3f(-0.65, 0.38, -0.68));
            keyCol = vec3f(3.15, 2.90, 2.55);
            fillCol = vec3f(0.62, 0.64, 0.68);
            rimCol = vec3f(0.95, 0.90, 0.82);
            shadowSoftK = 12.0;
        } else {
            keyDir = normalize(vec3f(-0.72, 0.78, 0.56));
            fillDir = normalize(vec3f(0.82, 0.48, 0.42));
            rimDir = normalize(vec3f(0.28, 0.52, -0.82));
            keyCol = vec3f(2.45, 2.24, 1.96);
            fillCol = vec3f(0.56, 0.62, 0.72);
            rimCol = vec3f(0.62, 0.65, 0.70);
        }

        let shKey = calcSoftShadow(p + N * 0.014, keyDir, 5.0, shadowSoftK);
        let ao = calcAO(p, N);

        let pixFoot = max(length(fwidth(p)), 0.0006);

        if (isBench) {
            let r = length(p.xz);
            let stoneTex = fbm2(p.xz * 6.5) * 0.5 + fbm2(p.xz * 24.0) * 0.5;
            let microPore = vnoise2(p.xz * 95.0);

            var benchAlbedo = mix(vec3f(0.16, 0.155, 0.15), vec3f(0.22, 0.215, 0.205), stoneTex);
            benchAlbedo *= 0.94 + 0.12 * microPore;

            let openVal = clamp(u.open, 0.0, 1.0);
            let ang = atan2(p.x, p.z);
            let frontSurge = smoothstep(0.60, 0.0, abs(ang - 0.10)) * openVal * 0.38;
            var dustMask = smoothstep(1.98 + frontSurge, 1.24, r);
            dustMask *= smoothstep(0.28, 0.78, fbm2(p.xz * 5.2 + vec2f(3.1, 7.4)));
            var dustCol = vec3f(0.58, 0.48, 0.36);

            if (u.light_mode == 1) {
                benchAlbedo = vec3f(mix(0.18, 0.23, stoneTex));
                dustCol = vec3f(0.50);
            }

            let albedo = mix(benchAlbedo, dustCol, dustMask * 0.52);

            let bN = normalize(vec3f(
                (vnoise2(p.xz * 42.0 + vec2f(0.1, 0.0)) - vnoise2(p.xz * 42.0 - vec2f(0.1, 0.0))) * 0.06,
                1.0,
                (vnoise2(p.xz * 42.0 + vec2f(0.0, 0.1)) - vnoise2(p.xz * 42.0 - vec2f(0.0, 0.1))) * 0.06
            ));

            let diffKey = max(dot(bN, keyDir), 0.0) * shKey;
            let diffFill = max(dot(bN, fillDir), 0.0);
            let diffRim = max(dot(bN, rimDir), 0.0);

            let Hkey = normalize(keyDir + V);
            let benchRough = mix(0.58, 0.85, dustMask);
            let specKey = ggxD(max(dot(bN, Hkey), 0.0), benchRough) * fresnelSchlick(max(dot(Hkey, V), 0.0), 0.04) * 0.22 * shKey;

            let envDiff = evalStudioEnv(bN, u.light_mode) * 0.42 * ao;
            let envSpec = evalStudioEnv(reflect(-V, bN), u.light_mode) * fresnelSchlick(max(dot(bN, V), 0.0), 0.035) * (1.0 - benchRough) * 0.35 * ao;

            col = albedo * (keyCol * diffKey / PI + fillCol * diffFill / PI * 0.55 + rimCol * diffRim / PI * 0.4 + envDiff);
            col += keyCol * specKey + envSpec;

            let fade = smoothstep(3.6, 8.8, r);
            let bgCol = evalStudioEnv(vec3f(rd.x, max(rd.y, 0.02), rd.z), u.light_mode) * 0.65;
            col = mix(col, bgCol, fade);
        } else {
            let sInfo = evalSandPile(p.xz);

            let radialDir = normalize(p.xz + vec2f(1e-5));
            var advP = p;
            advP = vec3f(advP.x - radialDir.x * sInfo.flowPhase * 0.28, advP.y + sInfo.flowPhase * 0.18, advP.z - radialDir.y * sInfo.flowPhase * 0.28);

            let grainFreq = 86.0;
            let g1 = evalVoronoi3D(advP * grainFreq);
            let h1 = hash33(g1.cellId);

            let g2 = evalVoronoi3D(advP * 195.0 + vec3f(13.7));

            let detailFade = 1.0 - smoothstep(0.004, 0.026, pixFoot);

            let gN = normalize(N + g1.grainDir * (0.48 * detailFade) + g2.grainDir * (0.18 * detailFade));

            var sandCol: vec3f;
            let mineral = h1.x;
            if (mineral < 0.045) {
                sandCol = mix(vec3f(0.14, 0.11, 0.09), vec3f(0.24, 0.20, 0.17), h1.y);
            } else if (mineral < 0.14) {
                sandCol = mix(vec3f(0.56, 0.34, 0.19), vec3f(0.68, 0.45, 0.26), h1.y);
            } else if (mineral < 0.28) {
                sandCol = mix(vec3f(0.76, 0.68, 0.56), vec3f(0.86, 0.79, 0.68), h1.y);
            } else {
                sandCol = mix(vec3f(0.62, 0.48, 0.33), vec3f(0.76, 0.61, 0.43), h1.y);
            }

            let macroVar = fbm2(p.xz * 3.8 + vec2f(2.4, -1.7));
            sandCol *= mix(0.90, 1.08, macroVar);

            sandCol = mix(sandCol, sandCol * vec3f(1.06, 1.01, 0.94), sInfo.slumpFresh * 0.55);
            sandCol *= 1.0 + 0.06 * sInfo.slipActivity;

            let grainCrevice = smoothstep(0.0, 0.22, g1.edgeDist);
            let grainAO = mix(1.0, mix(0.52, 1.04, grainCrevice), detailFade);

            if (u.light_mode == 1) {
                sandCol = vec3f(mix(0.46, 0.62, h1.y));
            }

            let diffKey = orenNayarDiffuse(gN, V, keyDir, 0.78) * shKey;
            let diffFill = orenNayarDiffuse(gN, V, fillDir, 0.78);
            let diffRim = orenNayarDiffuse(gN, V, rimDir, 0.78);

            let wrapKey = max(0.0, (dot(N, keyDir) + 0.45) / 1.45);
            let multiBounceTint = select(vec3f(0.74, 0.48, 0.26), vec3f(0.52), u.light_mode == 1);
            let multiScatter = multiBounceTint * sandCol * (0.24 * wrapKey * (0.35 + 0.65 * shKey) + 0.14 * ao);

            let Hkey = normalize(keyDir + V);
            let broadSpec = ggxD(max(dot(gN, Hkey), 0.0), 0.48) * fresnelSchlick(max(dot(Hkey, V), 0.0), 0.045) * 0.28 * shKey;

            let randTilt = normalize(h1 * 2.0 - vec3f(1.0));
            let facetN = normalize(N + randTilt * 0.62);

            let isMica = smoothstep(0.62, 0.97, h1.z);
            let glintRough = mix(0.085, 0.032, isMica);
            let grainWorldSize = 1.0 / grainFreq;
            let aaRatio = clamp(pixFoot / grainWorldSize, 0.0, 2.5);
            let effRough = sqrt(glintRough * glintRough + aaRatio * aaRatio * 0.018);
            let aaEnergy = 1.0 / (1.0 + aaRatio * 0.85);

            let fNdotH_k = max(dot(facetN, Hkey), 0.0);
            let glintK = ggxD(fNdotH_k, effRough) * 0.018 * (0.35 + 2.4 * isMica) * aaEnergy * shKey;
            let Hrim = normalize(rimDir + V);
            let fNdotH_r = max(dot(facetN, Hrim), 0.0);
            let glintR = ggxD(fNdotH_r, effRough) * 0.012 * (0.35 + 2.2 * isMica) * aaEnergy;

            let glintTint = select(mix(vec3f(1.0, 0.95, 0.86), vec3f(0.95, 0.98, 1.05), h1.y), vec3f(1.0), u.light_mode == 1);

            let glintAccum = glintTint * (keyCol * min(glintK, 1.55) + rimCol * min(glintR, 1.15));

            var backGlow = vec3f(0.0);
            if (u.light_mode == 3) {
                let rimFres = pow(1.0 - max(dot(N, V), 0.0), 3.0);
                let backAlign = pow(max(dot(-V, keyDir), 0.0), 2.5);
                backGlow = vec3f(1.0, 0.82, 0.58) * sandCol * (rimFres * 0.85 + backAlign * 0.45) * (0.35 + 0.65 * shKey);
            }

            let envDiff = evalStudioEnv(N, u.light_mode) * 0.36 * ao * grainAO;
            let rimSpec = fresnelSchlick(max(dot(N, V), 0.0), 0.04) * 0.16;
            let envSpec = evalStudioEnv(reflect(-V, gN), u.light_mode) * rimSpec * ao;

            col = sandCol * grainAO * (
                keyCol * diffKey / PI +
                fillCol * diffFill / PI * 0.58 +
                rimCol * diffRim / PI * 0.42 +
                envDiff
            );
            col += multiScatter + keyCol * broadSpec + glintAccum + envSpec + backGlow;
        }
    }

    col *= 0.96;
    col = acesToneMap(col);

    let q = fc / u.res;
    let vig = 0.88 + 0.12 * pow(16.0 * q.x * q.y * (1.0 - q.x) * (1.0 - q.y), 0.18);
    col *= vig;

    col = pow(max(col, vec3f(0.0)), vec3f(1.0 / 2.2));

    if (u.light_mode == 1) {
        col = vec3f(dot(col, vec3f(0.2126, 0.7152, 0.0722)));
    }

    return vec4f(col, 1.0);
}
