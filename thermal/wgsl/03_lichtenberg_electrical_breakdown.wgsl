// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Lichtenberg electrical breakdown in a PMMA acrylic block. Ported from
// thermal/lib/03_lichtenberg_electrical_breakdown.glsl. The GLSL study declares
// only the five core uniforms, so the standard 32-byte Uniforms block covers it.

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
const IOR_PMMA: f32 = 1.49;
const BLOCK_HALF: vec3f = vec3f(1.12, 0.74, 0.34);
const BLOCK_CENTER: vec3f = vec3f(0.0, 0.74, 0.0);
const PIT_POS: vec3f = vec3f(0.0, 1.48, 0.0);

fn hash11(p_in: f32) -> f32 {
    var p = fract(p_in * 0.1031);
    p = p * (p + 33.33);
    p = p * (p + p);
    return fract(p);
}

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

fn valueNoise3D(p: vec3f) -> f32 {
    let i = floor(p);
    let f = fract(p);
    let uv = f * f * (3.0 - 2.0 * f);

    let n000 = hash13(i + vec3f(0.0, 0.0, 0.0));
    let n100 = hash13(i + vec3f(1.0, 0.0, 0.0));
    let n010 = hash13(i + vec3f(0.0, 1.0, 0.0));
    let n110 = hash13(i + vec3f(1.0, 1.0, 0.0));
    let n001 = hash13(i + vec3f(0.0, 0.0, 1.0));
    let n101 = hash13(i + vec3f(1.0, 0.0, 1.0));
    let n011 = hash13(i + vec3f(0.0, 1.0, 1.0));
    let n111 = hash13(i + vec3f(1.0, 1.0, 1.0));

    let nx00 = mix(n000, n100, uv.x);
    let nx10 = mix(n010, n110, uv.x);
    let nx01 = mix(n001, n101, uv.x);
    let nx11 = mix(n011, n111, uv.x);

    let nxy0 = mix(nx00, nx10, uv.y);
    let nxy1 = mix(nx01, nx11, uv.y);
    return mix(nxy0, nxy1, uv.z);
}

fn lightningJitter(p: vec3f) -> vec3f {
    let a = abs(fract(p * 1.9 + vec3f(0.13, 0.47, 0.81)) - 0.5) * 2.0 - 0.5;
    let b = abs(fract(p * 4.7 + vec3f(0.61, 0.23, 0.37)) - 0.5) * 2.0 - 0.5;
    let c = abs(fract(p * 10.3 + vec3f(0.29, 0.71, 0.19)) - 0.5) * 2.0 - 0.5;
    return a * 0.55 + b * 0.30 + c * 0.15;
}

fn rot2(a: f32) -> mat2x2f {
    let c = cos(a);
    let s = sin(a);
    return mat2x2f(c, -s, s, c);
}

fn refract_(i: vec3f, n: vec3f, eta: f32) -> vec3f {
    let d = dot(n, i);
    let k = 1.0 - eta * eta * (1.0 - d * d);
    if (k < 0.0) { return vec3f(0.0); }
    return eta * i - (eta * d + sqrt(k)) * n;
}

fn sdRoundBox(p: vec3f, b: vec3f, r: f32) -> f32 {
    let q = abs(p) - b;
    return length(max(q, vec3f(0.0))) + min(max(q.x, max(q.y, q.z)), 0.0) - r;
}

fn sdAcrylicBlock(p: vec3f) -> f32 {
    let q = p - BLOCK_CENTER;
    let r = 0.016;
    let dBox = sdRoundBox(q, BLOCK_HALF - vec3f(r), r);

    let aq = abs(q);
    let bevel = 0.042;
    let cXY = (aq.x + aq.y - (BLOCK_HALF.x + BLOCK_HALF.y - bevel)) * 0.70710678;
    let cXZ = (aq.x + aq.z - (BLOCK_HALF.x + BLOCK_HALF.z - bevel)) * 0.70710678;
    let cYZ = (aq.y + aq.z - (BLOCK_HALF.y + BLOCK_HALF.z - bevel)) * 0.70710678;
    let dBevel = max(cXY, max(cXZ, cYZ));

    let k = 0.008;
    let h = clamp(0.5 - 0.5 * (dBevel - dBox) / k, 0.0, 1.0);
    let dBlock = mix(dBevel, dBox, h) + k * h * (1.0 - h);

    let pq = p - PIT_POS;
    let rPit = length(pq.xz);
    let pitDepth = 0.11;
    let pitRadius = mix(0.016, 0.095, clamp((pq.y + pitDepth) / pitDepth, 0.0, 1.0));
    var dCrater = max(rPit - pitRadius, -(pq.y + pitDepth));
    dCrater = max(dCrater, pq.y - 0.04);

    let kc = 0.012;
    let hc = clamp(0.5 - 0.5 * (dBlock + dCrater) / kc, 0.0, 1.0);
    return mix(dBlock, -dCrater, hc) + kc * hc * (1.0 - hc);
}

fn sdMetallicPit(p: vec3f) -> f32 {
    let pq = p - PIT_POS;
    let r = length(pq.xz);

    let torusQ = vec2f(r - 0.072, pq.y + 0.008);
    let dRing = length(torusQ) - 0.016;

    let cupR = mix(0.018, 0.076, clamp((pq.y + 0.095) / 0.095, 0.0, 1.0));
    var dCup = abs(r - cupR) - 0.007;
    dCup = max(dCup, abs(pq.y + 0.050) - 0.045);

    let pinR = mix(0.003, 0.018, clamp((pq.y + 0.115) / 0.115, 0.0, 1.0));
    let dPin = max(r - pinR, abs(pq.y + 0.058) - 0.060);

    return min(dRing, min(dCup, dPin));
}

fn mapHero(p: vec3f) -> f32 {
    return min(sdAcrylicBlock(p), sdMetallicPit(p));
}

fn mapScene(p: vec3f) -> f32 {
    return min(p.y, mapHero(p));
}

fn calcHeroNormal(p: vec3f) -> vec3f {
    let e = 0.0012;
    let k = vec2f(1.0, -1.0);
    return normalize(
        k.xyy * mapHero(p + k.xyy * e) +
        k.yyx * mapHero(p + k.yyx * e) +
        k.yxy * mapHero(p + k.yxy * e) +
        k.xxx * mapHero(p + k.xxx * e)
    );
}

fn calcAcrylicNormal(p: vec3f) -> vec3f {
    let e = 0.0012;
    let k = vec2f(1.0, -1.0);
    return normalize(
        k.xyy * sdAcrylicBlock(p + k.xyy * e) +
        k.yyx * sdAcrylicBlock(p + k.yyx * e) +
        k.yxy * sdAcrylicBlock(p + k.yxy * e) +
        k.xxx * sdAcrylicBlock(p + k.xxx * e)
    );
}

fn calcSoftShadow(ro: vec3f, rd: vec3f, tMin: f32, tMax: f32, k: f32) -> f32 {
    var res = 1.0;
    var t = tMin;
    for (var i: i32 = 0; i < 48; i = i + 1) {
        let h = mapHero(ro + rd * t);
        if (h < 0.001) { return 0.0; }
        res = min(res, k * h / t);
        t = t + max(h, 0.015);
        if (t > tMax) { break; }
    }
    return clamp(res, 0.0, 1.0);
}

fn sdCapsule3D(p: vec3f, a: vec3f, b: vec3f, ra: f32, rb: f32) -> f32 {
    let pa = p - a;
    let ba = b - a;
    let h = clamp(dot(pa, ba) / max(dot(ba, ba), 1e-6), 0.0, 1.0);
    return length(pa - ba * h) - mix(ra, rb, h);
}

fn evalBranchTree(q: vec3f, seed: f32, openVal: f32) -> vec4f {
    var dMin = 1e5;
    var bestOrder = 1.0;
    var bestArc = 1.0;
    var bestHash = 0.5;

    var bp = q;
    var sc = 1.0;
    var arcAccum = 0.0;
    var branchId = seed;

    for (var i: i32 = 0; i < 7; i = i + 1) {
        let fi = f32(i);
        let order = fi / 6.0;

        let kink = lightningJitter(bp * (2.3 + fi * 0.65) + vec3f(branchId * 3.7, fi * 1.9, branchId * 2.3));
        let jp = bp + vec3f(kink.x, 0.0, kink.z * 0.65) * (0.068 / (1.0 + fi * 0.08));

        let segLen = mix(0.36, 0.44, openVal) * (1.0 - fi * 0.025);
        let rTop = mix(0.0052, 0.00085, order) * mix(0.92, 1.08, openVal);
        let rBot = rTop * mix(0.45, 0.14, order);

        let hy = clamp(jp.y / segLen, 0.0, 1.0);
        let segPt = vec3f(0.0, hy * segLen, 0.0);
        let rHere = mix(rTop, rBot, pow(hy, 0.85));
        var dSeg = (length(jp - segPt) - rHere) / sc;

        if (i >= 1) {
            var sp = jp;
            sp = vec3f(sp.x, sp.y - segLen * (0.35 + 0.35 * hash11(branchId * 9.3 + fi)), sp.z);
            sp = vec3f(abs(sp.x), sp.y, sp.z);
            let spxy = rot2(-0.78) * sp.xy;
            sp = vec3f(spxy.x, spxy.y, sp.z);
            let spurLen = segLen * 0.46;
            let hs = clamp(sp.y / spurLen, 0.0, 1.0);
            let rSpur = mix(rTop * 0.52, 0.00025, hs);
            let dSpur = (length(sp - vec3f(0.0, hs * spurLen, 0.0)) - rSpur) / sc;
            dSeg = min(dSeg, dSpur);
        }

        let genFade = smoothstep(4.4 + openVal * 2.8, 2.8 + openVal * 2.5, fi);
        dSeg = dSeg + (1.0 - genFade) * 0.04;

        if (dSeg < dMin) {
            dMin = dSeg;
            bestOrder = order;
            bestArc = clamp((arcAccum + hy * segLen / sc) * 0.72, 0.0, 1.0);
            bestHash = hash11(branchId * 17.3 + floor(jp.y * 26.0));
        }

        let sgnX = select(-1.0, 1.0, bp.x >= 0.0);
        let sgnZ = select(-1.0, 1.0, bp.z >= 0.0);

        let hFork = hash11(branchId * 11.7 + sgnX * 2.31 + fi * 4.13);
        let hForkZ = hash11(branchId * 7.9 + sgnZ * 3.17 + fi * 2.71);

        let forkY = segLen * (0.54 + 0.32 * hFork);
        arcAccum = arcAccum + forkY / sc;

        bp = vec3f(bp.x, bp.y - forkY, bp.z);

        bp = vec3f(abs(bp.x) - 0.007 * (1.0 - order * 0.5), bp.y, bp.z);
        let angXY = (0.48 + 0.24 * hFork) * (1.0 - 0.04 * fi);
        let bpxy = rot2(-angXY) * bp.xy;
        bp = vec3f(bpxy.x, bpxy.y, bp.z);

        let angYZ = (0.16 + 0.14 * hForkZ) * sgnZ * (1.0 - order * 0.35);
        let bpyz = rot2(angYZ) * bp.yz;
        bp = vec3f(bp.x, bpyz.x, bpyz.y);

        let scaleStep = 1.40 + 0.07 * hFork;
        bp = bp * scaleStep;
        sc = sc * scaleStep;

        branchId = fract(branchId * 2.37 + sgnX * 0.41 + sgnZ * 0.19 + 0.13);
    }

    return vec4f(dMin, bestOrder, bestArc, bestHash);
}

fn evalLichtenberg(p: vec3f, openVal: f32) -> vec4f {
    let q = vec3f(p.x, (PIT_POS.y - 0.095) - p.y, p.z);

    let aq = abs(p - BLOCK_CENTER);
    let margin = BLOCK_HALF - vec3f(0.095, 0.085, 0.075);
    let wallMask = max(aq.x - margin.x, max(aq.y - margin.y, aq.z - margin.z));
    if (wallMask > 0.14) {
        return vec4f(wallMask, 1.0, 1.0, 0.5);
    }

    let tMain = evalBranchTree(q, 0.37, openVal);

    var qL = q;
    qL = vec3f(qL.x, qL.y - 0.05, qL.z);
    let qLxy = rot2(0.56) * qL.xy;
    qL = vec3f(qLxy.x, qLxy.y, qL.z);
    let qLyz = rot2(0.14) * qL.yz;
    qL = vec3f(qL.x, qLyz.x, qLyz.y);
    var tLeft = evalBranchTree(qL * 1.16, 0.73, openVal);
    tLeft = vec4f(tLeft.x / 1.16, tLeft.y, tLeft.z, tLeft.w);

    var qR = q;
    qR = vec3f(qR.x, qR.y - 0.08, qR.z);
    let qRxy = rot2(-0.62) * qR.xy;
    qR = vec3f(qRxy.x, qRxy.y, qR.z);
    let qRyz = rot2(-0.16) * qR.yz;
    qR = vec3f(qR.x, qRyz.x, qRyz.y);
    var tRight = evalBranchTree(qR * 1.20, 0.19, openVal);
    tRight = vec4f(tRight.x / 1.20, tRight.y, tRight.z, tRight.w);

    var res = select(tLeft, tMain, tMain.x < tLeft.x);
    res = select(tRight, res, res.x < tRight.x);

    let stemJit = lightningJitter(q * 8.5) * 0.007;
    let dStem = sdCapsule3D(q + stemJit, vec3f(0.0, -0.02, 0.0), vec3f(0.0, 0.16, 0.0), 0.0068, 0.0042);
    if (dStem < res.x) {
        res = vec4f(dStem, 0.0, clamp(q.y * 0.5, 0.0, 0.15), 0.85);
    }

    if (wallMask > 0.0) {
        res = vec4f(res.x + wallMask * 1.65, res.y, res.z, res.w);
    }

    return res;
}

fn getKeyLightDir() -> vec3f {
    if (u.light_mode == 2) {
        return normalize(vec3f(-0.92, 0.25, 0.30));
    } else if (u.light_mode == 3) {
        return normalize(vec3f(0.12, 0.44, -0.89));
    }
    return normalize(vec3f(-0.56, 0.72, 0.41));
}

fn evalStudioSky(rd: vec3f) -> vec3f {
    let isNeutral = (u.light_mode == 1);
    let y = clamp(rd.y, -1.0, 1.0);

    let zenCol = select(vec3f(0.032, 0.038, 0.052), vec3f(0.014), isNeutral);
    let horCol = select(vec3f(0.055, 0.062, 0.080), vec3f(0.030), isNeutral);
    let flrCol = select(vec3f(0.022, 0.025, 0.032), vec3f(0.011), isNeutral);

    var env: vec3f;
    if (y >= 0.0) {
        env = mix(horCol, zenCol, pow(y, 0.65));
    } else {
        env = mix(horCol, flrCol, pow(-y, 0.55));
    }

    let topBox = smoothstep(0.68, 0.86, rd.y) *
                 smoothstep(0.58, 0.28, abs(rd.x)) *
                 smoothstep(0.55, 0.25, abs(rd.z));
    let topCol = select(vec3f(1.05, 1.08, 1.16), vec3f(1.15), isNeutral);
    env = env + topBox * topCol * select(0.95, 0.55, u.light_mode == 2);

    let keyDir = getKeyLightDir();
    let keyDot = dot(rd, keyDir);
    let keyBox = smoothstep(0.84, 0.96, keyDot);
    var keyCol = select(vec3f(1.45, 1.50, 1.62), vec3f(1.55), isNeutral);
    if (u.light_mode == 2) { keyCol = vec3f(1.85, 1.78, 1.68); }
    if (u.light_mode == 3) { keyCol = vec3f(1.90, 2.05, 2.35); }
    env = env + keyBox * keyCol;

    let rimDir = normalize(vec3f(0.76, 0.42, -0.50));
    let rimBox = smoothstep(0.86, 0.97, dot(rd, rimDir));
    let rimCol = select(vec3f(0.78, 0.98, 1.35), vec3f(1.10), isNeutral);
    env = env + rimBox * rimCol * select(0.85, 1.35, u.light_mode == 3);

    if (u.light_mode == 3) {
        let backPanel = smoothstep(0.52, 0.86, -rd.z) *
                        smoothstep(0.75, 0.15, abs(rd.x)) *
                        smoothstep(-0.15, 0.22, rd.y) *
                        smoothstep(0.82, 0.45, rd.y);
        env = env + backPanel * vec3f(1.35, 1.50, 1.75);
    }

    let negFlagL = smoothstep(0.78, 0.93, dot(rd, normalize(vec3f(-0.94, 0.08, -0.32))));
    let negFlagR = smoothstep(0.78, 0.93, dot(rd, normalize(vec3f(0.95, 0.05, 0.28))));
    let negMask = clamp(negFlagL + negFlagR, 0.0, 1.0);
    env = mix(env, env * 0.24, negMask * 0.82);

    return env;
}

fn shadeBench(p: vec3f, rd: vec3f, openVal: f32) -> vec3f {
    let isNeutral = (u.light_mode == 1);
    let N = vec3f(0.0, 1.0, 0.0);
    let V = -rd;

    let grain = valueNoise3D(vec3f(p.x * 26.0, 0.0, p.z * 6.5)) * 0.5 +
                valueNoise3D(vec3f(p.x * 78.0, 0.0, p.z * 18.0)) * 0.5;
    let baseAlb = select(
        mix(vec3f(0.026, 0.029, 0.036), vec3f(0.038, 0.043, 0.054), grain),
        mix(vec3f(0.022), vec3f(0.034), grain),
        isNeutral
    );

    let rough = mix(0.28, 0.38, grain);
    let L = getKeyLightDir();
    let NdotL = max(dot(N, L), 0.0);

    let sh = calcSoftShadow(p + N * 0.014, L, 0.025, 6.0, 10.0);
    let shTrans = mix(0.42, 1.0, sh);

    let footDist = abs(p.xz) - BLOCK_HALF.xz;
    let dFoot = length(max(footDist, vec2f(0.0))) + min(max(footDist.x, footDist.y), 0.0);
    let contactAO = mix(0.45, 1.0, smoothstep(-0.02, 0.22, dFoot));

    var keyCol = select(vec3f(1.05, 1.08, 1.15), vec3f(0.95), isNeutral);
    if (u.light_mode == 2) { keyCol = vec3f(1.35, 1.28, 1.18); }
    if (u.light_mode == 3) { keyCol = vec3f(1.15, 1.28, 1.45); }

    let diff = baseAlb * (keyCol * NdotL * shTrans + select(vec3f(0.065, 0.072, 0.090), vec3f(0.085), isNeutral) * contactAO);

    let H = normalize(L + V);
    let specPow = mix(48.0, 18.0, rough);
    let spec = pow(max(dot(N, H), 0.0), specPow) * shTrans * 0.35;

    let fres = 0.04 + 0.96 * pow(1.0 - max(dot(N, V), 0.0), 5.0);
    let envRefl = evalStudioSky(reflect(rd, N));
    var col = diff + keyCol * spec + envRefl * fres * 0.42 * contactAO;

    let glowRad = length(vec2f(p.x * 0.72, p.z * 1.15));
    let causticBand = exp(-glowRad * glowRad * 1.15);
    let nearEdge = exp(-max(dFoot, 0.0) * 3.8);
    let pulse = 0.85 + 0.15 * sin(u.time * 2.4 - glowRad * 2.2);

    if (isNeutral) {
        col = col + vec3f(0.055) * causticBand * nearEdge;
    } else {
        let plasmaSpill = mix(vec3f(0.18, 0.09, 0.48), vec3f(0.06, 0.42, 0.68), exp(-glowRad * 1.4));
        let energy = mix(0.55, 1.35, openVal) * pulse;
        col = col + plasmaSpill * causticBand * nearEdge * energy * (0.28 + 0.55 * fres);
    }

    let distFade = smoothstep(5.5, 18.0, length(p.xz));
    col = mix(col, evalStudioSky(vec3f(rd.x, max(rd.y, 0.04), rd.z)), distFade);

    return col;
}

fn shadeMetallicPit(p: vec3f, N: vec3f, rd: vec3f, openVal: f32) -> vec3f {
    let isNeutral = (u.light_mode == 1);
    let V = -rd;
    let L = getKeyLightDir();
    let H = normalize(L + V);

    let micro = valueNoise3D(p * 85.0);
    var metalF0 = select(vec3f(0.62, 0.65, 0.70), vec3f(0.68), isNeutral);
    let scorch = smoothstep(-0.09, -0.01, p.y - PIT_POS.y);
    metalF0 = metalF0 * mix(0.45, 1.0, scorch);

    let NdotV = max(dot(N, V), 0.0);
    let NdotL = max(dot(N, L), 0.0);
    let F = metalF0 + (vec3f(1.0) - metalF0) * pow(1.0 - NdotV, 5.0);

    let envRefl = evalStudioSky(reflect(rd, N));
    let spec = pow(max(dot(N, H), 0.0), mix(90.0, 42.0, micro)) * 1.65;

    var col = envRefl * F * 0.95 + metalF0 * NdotL * 0.22 + F * spec;

    if (!isNeutral) {
        let pinTip = exp(-length(p - (PIT_POS - vec3f(0.0, 0.095, 0.0))) * 26.0);
        let pulse = 0.8 + 0.2 * sin(u.time * 5.0);
        col = col + vec3f(0.55, 0.88, 1.0) * pinTip * mix(0.6, 1.5, openVal) * pulse;
    }

    return col;
}

fn traceAcrylicInterior(entryPos: vec3f, rayDir: vec3f, openVal: f32) -> vec3f {
    let isNeutral = (u.light_mode == 1);
    let L = getKeyLightDir();

    var p = entryPos + rayDir * 0.008;
    var s = 0.008;
    let sMax = 2.85;

    var accumLight = vec3f(0.0);
    var transmittance = 1.0;

    for (var i: i32 = 0; i < 96; i = i + 1) {
        let dBlock = sdAcrylicBlock(p);
        if (dBlock > 0.002 && s > 0.03) {
            break;
        }

        let tree = evalLichtenberg(p, openVal);
        let dTree = tree.x;
        let order = tree.y;
        let arc = tree.z;
        let fHash = tree.w;

        var dt = clamp(dTree * 0.45, 0.0028, 0.048);
        dt = min(dt, max(-dBlock * 0.72, 0.007));

        let crackCore = exp(-max(dTree, 0.0) * mix(420.0, 740.0, order));
        let crackSheen = exp(-max(dTree, 0.0) * mix(165.0, 290.0, order));

        let facetGlint = 0.48 + 0.52 * pow(0.5 + 0.5 * sin(fHash * 23.0 + dot(p, L) * 34.0 + dot(rayDir, vec3f(13.0, 9.0, 17.0))), 3.0);
        let lightAngle = 0.55 + 0.45 * clamp(dot(normalize(p - BLOCK_CENTER + vec3f(0.001)), L), -0.3, 1.0);

        if (isNeutral) {
            let silverDensity = (crackCore * 2.25 + crackSheen * 0.35) * facetGlint * lightAngle;
            let silverCol = vec3f(0.92) * silverDensity;
            let alpha = clamp(crackCore * dt * 48.0 + crackSheen * dt * 5.0, 0.0, 0.88);
            accumLight = accumLight + transmittance * silverCol * dt * 36.0;
            transmittance = transmittance * (1.0 - alpha * 0.65);
        } else {
            let silverTIR = vec3f(0.80, 0.90, 0.98) * (crackCore * 1.95 + crackSheen * 0.30) * facetGlint * lightAngle;

            let wave1 = exp(-pow(fract(arc * 1.35 - u.time * 0.52) * 4.5, 2.0));
            let wave2 = exp(-pow(fract(arc * 2.40 - u.time * 1.08 + fHash * 0.35) * 5.8, 2.0));
            let pulse = 0.48 + 0.62 * wave1 + 0.38 * wave2;

            let energy = mix(0.65, 1.75, openVal) * pulse;

            let halo = exp(-max(dTree, 0.0) * mix(42.0, 74.0, order));
            let coreCol = vec3f(0.88, 0.98, 1.00) * crackCore * 3.40;
            let midCol = vec3f(0.10, 0.74, 1.00) * crackSheen * 1.45;
            let auraCol = vec3f(0.46, 0.16, 0.98) * halo * 0.28;

            var plasma = mix(coreCol + midCol, midCol * 0.85 + auraCol * 1.45, order * 0.48) + auraCol;
            plasma = plasma * energy;

            let pitGlow = exp(-length(p - (PIT_POS - vec3f(0.0, 0.10, 0.0))) * 16.0) * 0.55 * energy;
            plasma = plasma + vec3f(0.50, 0.88, 1.0) * pitGlow;

            accumLight = accumLight + transmittance * (silverTIR * 18.0 + plasma * 13.5) * dt;

            let alpha = clamp(crackCore * dt * 42.0 + crackSheen * dt * 4.5, 0.0, 0.78);
            transmittance = transmittance * (1.0 - alpha * 0.48);
        }

        if (transmittance < 0.03) { break; }

        s = s + dt;
        if (s > sMax) { break; }
        p = entryPos + rayDir * s;
    }

    let absorb = select(
        exp(-s * vec3f(0.068, 0.030, 0.024)),
        exp(-s * vec3f(0.055)),
        isNeutral
    );

    let exitPos = p;
    let nOut = calcAcrylicNormal(exitPos);
    let nIn = -nOut;

    let exitDir = refract_(rayDir, nIn, IOR_PMMA);
    var behindCol: vec3f;

    if (dot(exitDir, exitDir) < 0.001) {
        let tirDir = reflect(rayDir, nIn);
        let tirEnv = evalStudioSky(tirDir);
        behindCol = tirEnv * select(vec3f(0.88, 0.94, 1.02), vec3f(0.95), isNeutral);
        if (!isNeutral) {
            behindCol = behindCol + vec3f(0.10, 0.32, 0.58) * mix(0.22, 0.55, openVal);
        }
    } else {
        let cosTheta = max(dot(-rayDir, nIn), 0.0);
        let F0 = 0.039;
        let fExit = F0 + (1.0 - F0) * pow(1.0 - cosTheta, 5.0);

        var bgCol: vec3f;
        if (exitDir.y < -0.001) {
            let tBench = -exitPos.y / exitDir.y;
            if (tBench > 0.0 && tBench < 25.0) {
                let bp = exitPos + exitDir * tBench;
                bgCol = shadeBench(bp, exitDir, openVal);
            } else {
                bgCol = evalStudioSky(exitDir);
            }
        } else {
            bgCol = evalStudioSky(exitDir);
        }

        let internalRefl = evalStudioSky(reflect(rayDir, nIn));
        behindCol = mix(bgCol, internalRefl, fExit * 0.72);
    }

    return accumLight * absorb + behindCol * absorb * transmittance;
}

fn raymarchScene(ro: vec3f, rd: vec3f, tMax: f32) -> f32 {
    var t = 0.0;
    for (var i: i32 = 0; i < 110; i = i + 1) {
        let p = ro + rd * t;
        let d = mapScene(p);
        if (d < 0.0008) { return t; }
        t = t + d;
        if (t > tMax) { break; }
    }
    return -1.0;
}

fn renderPixel(uv: vec2f) -> vec3f {
    let openVal = clamp(u.open, 0.0, 1.0);
    let isNeutral = (u.light_mode == 1);

    var ro: vec3f;
    var ta: vec3f;
    var focal: f32;
    if (u.cam_mode == 1) {
        ro = vec3f(0.62, 1.46, 1.98);
        ta = vec3f(0.0, 0.94, 0.0);
        focal = 2.25;
    } else {
        ro = vec3f(1.68, 2.05, 4.95);
        ta = vec3f(0.0, 0.68, 0.0);
        focal = 2.05;
    }

    let ww = normalize(ta - ro);
    let uu = normalize(cross(ww, vec3f(0.0, 1.0, 0.0)));
    let vv = cross(uu, ww);
    let rd = normalize(uv.x * uu + uv.y * vv + focal * ww);

    let t = raymarchScene(ro, rd, 22.0);
    if (t < 0.0) {
        return evalStudioSky(rd);
    }

    let p = ro + rd * t;
    let dHero = mapHero(p);

    let isBench = (p.y <= dHero + 0.001);
    if (isBench) {
        return shadeBench(p, rd, openVal);
    }

    let dPit = sdMetallicPit(p);
    let dAcrylic = sdAcrylicBlock(p);
    let N = calcHeroNormal(p);

    if (dPit < dAcrylic + 0.0005) {
        return shadeMetallicPit(p, N, rd, openVal);
    }

    let V = -rd;
    let NdotV = max(dot(N, V), 0.0);
    let F0 = 0.039;
    let fresnel = F0 + (1.0 - F0) * pow(1.0 - NdotV, 5.0);

    let R = reflect(rd, N);
    var reflCol = evalStudioSky(R);
    if (R.y < -0.001) {
        let tb = -p.y / R.y;
        if (tb > 0.0 && tb < 18.0) {
            reflCol = mix(reflCol, shadeBench(p + R * tb, R, openVal), 0.85);
        }
    }

    let L = getKeyLightDir();
    let H = normalize(L + V);
    let specSharp = pow(max(dot(N, H), 0.0), 320.0) * 2.2;
    let specSoft = pow(max(dot(N, H), 0.0), 48.0) * 0.25;
    let keySpecCol = select(vec3f(1.10, 1.15, 1.25), vec3f(1.15), isNeutral);

    let refrDir = refract_(rd, N, 1.0 / IOR_PMMA);
    var transCol = traceAcrylicInterior(p, refrDir, openVal);

    if (!isNeutral) {
        let bevelMask = 1.0 - max(abs(N.x), max(abs(N.y), abs(N.z)));
        let disp = smoothstep(0.12, 0.34, bevelMask);
        transCol = transCol + disp * vec3f(0.08, 0.22, 0.38) * (0.35 + 0.65 * fresnel);
    }

    var col = mix(transCol, reflCol, clamp(fresnel * 1.08, 0.0, 0.94));
    col = col + keySpecCol * (specSharp + specSoft);

    if (u.light_mode == 3) {
        col = col + vec3f(0.28, 0.42, 0.62) * pow(1.0 - NdotV, 3.2) * 0.75;
    }

    return col;
}

fn acesToneMap(x_in: vec3f) -> vec3f {
    let x = x_in / (1.0 + x_in * 0.065);
    let a = 2.51;
    let b = 0.03;
    let c = 2.43;
    let d = 0.59;
    let e = 0.14;
    return clamp((x * (a * x + b)) / (x * (c * x + d) + e), vec3f(0.0), vec3f(0.965));
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    let uv = (fc - 0.5 * u.res) / max(u.res.y, 1.0);

    var col = renderPixel(uv);

    if (u.light_mode == 1) {
        let lum = dot(col, vec3f(0.2126, 0.7152, 0.0722));
        col = vec3f(lum);
    }

    col = max(col, vec3f(0.0)) + vec3f(0.0045);

    col = acesToneMap(col * 1.05);
    col = pow(col, vec3f(1.0 / 2.2));

    col = clamp(col, vec3f(0.045), vec3f(0.968));

    return vec4f(col, 1.0);
}
