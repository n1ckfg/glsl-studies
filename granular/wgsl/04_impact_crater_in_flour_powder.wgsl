// Ported from granular/lib/04_impact_crater_in_flour_powder.glsl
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
const TAU: f32 = 6.28318530718;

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

fn hash32(p: vec2f) -> vec3f {
    var p3 = fract(vec3f(p.x, p.y, p.x) * vec3f(0.1031, 0.1030, 0.0973));
    p3 += vec3f(dot(p3, vec3f(p3.y, p3.x, p3.z) + 33.33));
    return fract(vec3f((p3.x + p3.y) * p3.z, (p3.x + p3.z) * p3.y, (p3.y + p3.z) * p3.x));
}

fn hash13(p_in: vec3f) -> f32 {
    var p3 = fract(p_in * 0.1031);
    p3 += vec3f(dot(p3, vec3f(p3.z, p3.y, p3.x) + 31.32));
    return fract((p3.x + p3.y) * p3.z);
}

fn noise2(p: vec2f) -> f32 {
    let i = floor(p);
    let f = fract(p);
    let uu = f * f * (3.0 - 2.0 * f);
    let a = hash12(i);
    let b = hash12(i + vec2f(1.0, 0.0));
    let c = hash12(i + vec2f(0.0, 1.0));
    let d = hash12(i + vec2f(1.0, 1.0));
    return mix(mix(a, b, uu.x), mix(c, d, uu.x), uu.y);
}

fn noise3(p: vec3f) -> f32 {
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
    let ROT2 = mat2x2f(0.80, -0.60, 0.60, 0.80);
    for (var i: i32 = 0; i < 4; i = i + 1) {
        v += a * noise2(p);
        p = ROT2 * p * 2.03 + vec2f(17.1, 31.7);
        a *= 0.5;
    }
    return v;
}

fn fbm2Fine(p_in: vec2f) -> f32 {
    var p = p_in;
    var v = 0.0;
    var a = 0.5;
    let ROT2 = mat2x2f(0.80, -0.60, 0.60, 0.80);
    for (var i: i32 = 0; i < 5; i = i + 1) {
        v += a * noise2(p);
        p = ROT2 * p * 2.07 + vec2f(11.3, 23.9);
        a *= 0.5;
    }
    return v;
}

fn smin(a: f32, b: f32, k: f32) -> f32 {
    let h = clamp(0.5 + 0.5 * (b - a) / k, 0.0, 1.0);
    return mix(b, a, h) - k * h * (1.0 - h);
}

struct CraterField {
    height: f32,
    uRad: f32,
    rayStrength: f32,
    slumpMask: f32,
    compactMask: f32,
    bedMask: f32,
};

fn radialRayPattern(dir: vec2f, r: f32, openAmt: f32) -> f32 {
    let wDir = normalize(dir + 0.08 * vec2f(
        noise2(dir * 3.2 + vec2f(r * 0.9, r * 0.9)) - 0.5,
        noise2(dir * 3.2 - vec2f(r * 0.9, r * 0.9) + vec2f(9.4, 9.4)) - 0.5
    ));

    let p1 = noise2(wDir * 4.5 + vec2f(2.3, 5.1));
    let p2 = noise2(wDir * 9.5 + vec2f(11.7, 3.8));
    let primary = pow(clamp((p1 * 0.65 + p2 * 0.35 - 0.36) * 2.35, 0.0, 1.0), 1.85);

    let s1 = noise2(wDir * 19.0 + vec2f(4.1, 14.2) + vec2f(r * 0.35));
    let s2 = noise2(wDir * 34.0 + vec2f(8.6, 21.5));
    let fine = pow(clamp((s1 * 0.6 + s2 * 0.4 - 0.42) * 2.4, 0.0, 1.0), 1.6);

    let streakBreak = 0.65 + 0.35 * noise2(wDir * 7.0 + vec2f(r * 3.8, -r * 2.4));

    return (primary * 0.78 + fine * 0.38) * streakBreak * mix(0.75, 1.25, openAmt);
}

fn evalCraterField(xz: vec2f) -> CraterField {
    var cf: CraterField;
    let openAmt = clamp(u.open, 0.0, 1.0);

    let craterR = mix(0.42, 0.56, openAmt);
    let craterDepth = mix(0.24, 0.42, openAmt);
    let rimGain = mix(0.115, 0.215, openAmt);
    let rayReach = mix(1.05, 1.72, openAmt);

    let r = length(xz);
    let dir = select(vec2f(1.0, 0.0), xz / r, r > 1e-4);

    let angWarp = fbm2(dir * 2.1 + vec2f(3.4, 7.2));
    let bedR = 1.44 + 0.16 * (angWarp - 0.5) + 0.06 * openAmt;

    let bedNorm = r / bedR;
    let pillow = pow(clamp(1.0 - bedNorm * bedNorm, 0.0, 1.0), 0.72);
    let baseUndulation = (fbm2(xz * 1.65 + vec2f(1.7, 4.3)) - 0.5) * 0.045;
    let baseBed = 0.31 * pillow + baseUndulation * smoothstep(1.05, 0.25, bedNorm);

    let rimPerturb = 1.0
        + 0.045 * (noise2(dir * 2.4 + vec2f(6.1, 1.9)) - 0.5)
        + 0.032 * (noise2(dir * 5.8 + vec2f(14.3, 8.7)) - 0.5);
    let uu = r / (craterR * rimPerturb);
    cf.uRad = uu;

    let bowlMask = smoothstep(1.04, 0.94, uu);
    let uClamped = min(uu, 1.0);
    let sphereBowl = -craterDepth * pow(max(0.0, 1.0 - uClamped * uClamped), 0.82);

    let floorRipple = 0.008 * exp(-uu * uu * 16.0) * cos(uu * 18.0);
    let bowl = (sphereBowl + floorRipple) * bowlMask;
    cf.compactMask = smoothstep(0.62, 0.15, uu);

    let rimCenter = 1.03;
    let rimDelta = uu - rimCenter;
    let rimWidth = select(mix(0.36, 0.48, openAmt), 0.22, rimDelta < 0.0);
    var rimCrest = rimGain * exp(-pow(max(rimDelta / rimWidth, 0.0), 1.75));
    let rimVar = 0.82 + 0.36 * fbm2(dir * 3.5 + vec2f(9.2, 2.8));
    rimCrest *= rimVar;

    let slumpZone = smoothstep(0.52, 0.72, uu) * smoothstep(1.12, 0.92, uu);
    let slumpLobe = smoothstep(0.28, 0.78, fbm2(dir * 3.4 + vec2f(5.7, 11.4)));
    let stepPhase = (uu - 0.60) * mix(16.0, 21.0, openAmt)
                  + (fbm2(xz * 4.2 + vec2f(2.1, 6.8)) - 0.5) * 2.4;
    let terraceWave = sin(stepPhase) + 0.35 * sin(2.0 * stepPhase - 0.6);
    let slumpHeight = 0.017 * (0.65 + 0.55 * openAmt) * slumpZone * (0.45 + 0.75 * slumpLobe) * terraceWave;
    cf.slumpMask = slumpZone * (0.4 + 0.6 * slumpLobe);

    let rayPat = radialRayPattern(dir, r, openAmt);
    let rayStart = smoothstep(0.88, 1.10, uu);
    let rayDecay = exp(-max(0.0, r - craterR * 1.02) / (rayReach * 0.55));
    let rayMask = rayStart * rayDecay * smoothstep(rayReach + 0.35, rayReach * 0.45, r);
    let rayRidge = rayPat * rayMask * mix(0.032, 0.072, openAmt);
    cf.rayStrength = rayPat * rayMask;

    var h = baseBed + bowl + rimCrest + slumpHeight + rayRidge;

    let activeMask = smoothstep(bedR + 0.25, bedR - 0.18, r);
    let microClump = (fbm2(xz * 8.5 + vec2f(4.2, 9.1)) - 0.5) * 0.014;
    let fineGrain = (noise2(xz * 26.0 + vec2f(1.5, 7.3)) - 0.5) * 0.0038;
    let roughScale = mix(1.0, 0.45, cf.compactMask) + 0.45 * cf.slumpMask + 0.35 * cf.rayStrength;
    h += (microClump + fineGrain) * roughScale * activeMask;

    let skirtEdge = smoothstep(bedR + 0.12 + 0.32 * cf.rayStrength, bedR - 0.16, r);
    cf.bedMask = skirtEdge;

    let edgeDrop = (1.0 - skirtEdge) * (-0.06);
    h = max(h, 0.012 * cf.rayStrength) * skirtEdge + edgeDrop;

    h = max(h, -0.055 + 0.06 * skirtEdge);
    if (skirtEdge > 0.5) {
        h = max(h, 0.014);
    }

    cf.height = h;
    return cf;
}

fn evalBedHeight(xz: vec2f) -> f32 {
    return evalCraterField(xz).height;
}

fn evalCrumblesLayer(p: vec3f, bedH: f32, cellScale: f32, maxRad: f32, seedOffset: f32, openAmt: f32) -> f32 {
    let g = p.xz * cellScale;
    let id = floor(g);
    let gv = fract(g);

    var dMin = 1e5;
    let craterR = mix(0.42, 0.56, openAmt);

    for (var y: i32 = -1; y <= 1; y = y + 1) {
        for (var x: i32 = -1; x <= 1; x = x + 1) {
            let offs = vec2f(f32(x), f32(y));
            let cid = id + offs;
            let rnd = hash32(cid + vec2f(seedOffset));

            let cXZ = (cid + vec2f(0.18) + 0.64 * rnd.xy) / cellScale;
            let rCenter = length(cXZ);
            let uu = rCenter / craterR;

            let rimProb = exp(-pow((uu - 1.18) / 0.55, 2.0));
            let innerSlumpProb = 0.45 * exp(-pow((uu - 0.78) / 0.18, 2.0));
            let apronProb = 0.55 * smoothstep(2.05, 0.95, rCenter) * smoothstep(0.70, 1.15, uu);
            let prob = clamp(rimProb * 0.78 + innerSlumpProb + apronProb * (0.55 + 0.35 * openAmt), 0.0, 0.95);

            if (rnd.z > prob) { continue; }

            let localH = max(0.0, evalBedHeight(cXZ));
            let rad = maxRad * (0.42 + 0.58 * fract(rnd.z * 17.3));
            let cPos = vec3f(cXZ.x, localH + rad * 0.42, cXZ.y);
            var q = p - cPos;
            q = vec3f(q.x, q.y * 1.32, q.z);

            let lump = 1.0 + 0.22 * sin(q.x * 55.0 + rnd.x * TAU) * cos(q.z * 55.0 + rnd.y * TAU);
            let dSphere = (length(q) - rad * lump) * 0.65;
            dMin = min(dMin, dSphere);
        }
    }
    return dMin;
}

fn mapHero(p: vec3f) -> f32 {
    let rXZ = length(p.xz);
    if (rXZ > 2.35 || p.y > 1.15) {
        return max(rXZ - 2.25, p.y - 0.95);
    }

    let h = evalBedHeight(p.xz);
    let dBed = (p.y - h) * 0.38;

    var d = dBed;
    if (p.y < h + 0.11 && p.y > -0.04 && rXZ < 1.98) {
        let openAmt = clamp(u.open, 0.0, 1.0);
        let dMed = evalCrumblesLayer(p, h, 5.2, 0.036, 11.7, openAmt);
        let dFine = evalCrumblesLayer(p, h, 10.5, 0.017, 43.1, openAmt);
        let dCrumbles = min(dMed, dFine);

        let blendK = select(0.004, 0.016, h > 0.005);
        d = smin(dBed, dCrumbles, blendK);
    }

    return d;
}

fn mapScene(p: vec3f) -> f32 {
    let dHero = mapHero(p);
    let dBench = p.y;
    return min(dHero, dBench);
}

fn calcNormalHero(p: vec3f, eps: f32) -> vec3f {
    let k = vec2f(1.0, -1.0);
    let kxyy = vec3f(k.x, k.y, k.y);
    let kyyx = vec3f(k.y, k.y, k.x);
    let kyxy = vec3f(k.y, k.x, k.y);
    let kxxx = vec3f(k.x, k.x, k.x);
    return normalize(
        kxyy * mapHero(p + kxyy * eps) +
        kyyx * mapHero(p + kyyx * eps) +
        kyxy * mapHero(p + kyxy * eps) +
        kxxx * mapHero(p + kxxx * eps)
    );
}

fn raymarch(ro: vec3f, rd: vec3f, tMax: f32) -> f32 {
    var t = 0.0;
    for (var i: i32 = 0; i < 180; i = i + 1) {
        let p = ro + rd * t;
        let d = mapScene(p);
        if (d < 0.00055 * (1.0 + t * 0.25)) { return t; }
        t += d;
        if (t > tMax) { break; }
    }
    return -1.0;
}

fn softShadowHero(p: vec3f, N: vec3f, L: vec3f, k: f32) -> f32 {
    let ro = p + N * 0.014;
    var res = 1.0;
    var t = 0.025;
    for (var i: i32 = 0; i < 64; i = i + 1) {
        let h = mapHero(ro + L * t);
        if (h < 0.0005) { return 0.0; }
        res = min(res, k * h / t);
        t += max(h, 0.015);
        if (t > 3.2) { break; }
    }
    return clamp(res, 0.0, 1.0);
}

fn calcAO(p: vec3f, N: vec3f) -> f32 {
    var occ = 0.0;
    var sca = 1.0;
    for (var i: i32 = 1; i <= 5; i = i + 1) {
        let h = 0.018 + 0.036 * f32(i) * f32(i) * 0.25;
        let d = mapScene(p + N * h);
        occ += (h - d) * sca;
        sca *= 0.68;
    }
    return clamp(1.0 - 2.35 * occ, 0.08, 1.0);
}

fn studioEnv(rd: vec3f, lightMode: i32) -> vec3f {
    let y = rd.y;
    let baseCol = mix(vec3f(0.055, 0.058, 0.065), vec3f(0.115, 0.122, 0.135), smoothstep(-0.1, 0.65, y));

    let overhead = smoothstep(0.62, 0.92, y) * smoothstep(0.85, 0.15, abs(rd.x));
    let keyDir = normalize(vec3f(-0.72, 0.54, 0.44));
    let keyBox = smoothstep(0.76, 0.93, dot(rd, keyDir));
    let fillDir = normalize(vec3f(0.78, 0.48, 0.36));
    let fillBox = smoothstep(0.70, 0.90, dot(rd, fillDir));
    let rimDir = normalize(vec3f(0.08, 0.42, -0.90));
    let rimBox = smoothstep(0.72, 0.92, dot(rd, rimDir));

    let negFlagL = smoothstep(0.65, 0.92, dot(rd, normalize(vec3f(-0.92, 0.08, -0.35))));
    let negFlagR = smoothstep(0.68, 0.93, dot(rd, normalize(vec3f(0.95, 0.05, -0.25))));
    let negMask = 1.0 - 0.58 * max(negFlagL, negFlagR);

    var col = baseCol;
    if (lightMode == 0) {
        col += vec3f(0.98, 0.94, 0.88) * keyBox * 0.82;
        col += vec3f(0.80, 0.86, 0.95) * fillBox * 0.36;
        col += vec3f(0.90, 0.92, 0.96) * overhead * 0.34;
        col += vec3f(0.96, 0.93, 0.88) * rimBox * 0.28;
    } else if (lightMode == 1) {
        col = vec3f(dot(col, vec3f(0.299, 0.587, 0.114)));
        col += vec3f(0.92) * keyBox * 0.78;
        col += vec3f(0.85) * fillBox * 0.36;
        col += vec3f(0.88) * overhead * 0.34;
        col += vec3f(0.88) * rimBox * 0.26;
    } else if (lightMode == 2) {
        let grazeDir = normalize(vec3f(-0.93, 0.21, 0.28));
        let grazeBox = smoothstep(0.78, 0.95, dot(rd, grazeDir));
        col *= 0.78;
        col += vec3f(1.00, 0.95, 0.87) * grazeBox * 0.92;
        col += vec3f(0.75, 0.82, 0.92) * fillBox * 0.22;
        col += vec3f(0.85, 0.87, 0.90) * overhead * 0.18;
    } else {
        col *= 0.82;
        col += vec3f(1.00, 0.96, 0.90) * rimBox * 1.05;
        col += vec3f(0.84, 0.88, 0.94) * overhead * 0.30;
        col += vec3f(0.86, 0.85, 0.83) * smoothstep(0.55, 0.90, dot(rd, normalize(vec3f(0.0, 0.32, 0.94)))) * 0.28;
    }

    return col * negMask;
}

fn orenNayar(N: vec3f, V: vec3f, L: vec3f, roughness: f32) -> f32 {
    let NoL = max(dot(N, L), 0.0);
    let NoV = max(dot(N, V), 0.0);
    if (NoL <= 0.0) { return 0.0; }

    let sigma2 = roughness * roughness;
    let A = 1.0 - 0.5 * (sigma2 / (sigma2 + 0.33));
    let B = 0.45 * (sigma2 / (sigma2 + 0.09));

    let lProj = L - N * NoL;
    let vProj = V - N * NoV;
    let lenL = length(lProj);
    let lenV = length(vProj);
    let cosPhiDiff = select(0.0, max(0.0, dot(lProj / lenL, vProj / lenV)), lenL > 1e-4 && lenV > 1e-4);

    let sinAlpha = sqrt(max(0.0, 1.0 - min(NoL, NoV) * min(NoL, NoV)));
    let tanBeta = sqrt(max(0.0, 1.0 - max(NoL, NoV) * max(NoL, NoV))) / max(max(NoL, NoV), 0.001);

    return NoL * (A + B * cosPhiDiff * sinAlpha * tanBeta);
}

fn ggxSpec(N: vec3f, V: vec3f, L: vec3f, rough: f32, f0: f32) -> f32 {
    let H = normalize(V + L);
    let NoH = max(dot(N, H), 0.0);
    let NoV = max(dot(N, V), 0.001);
    let NoL = max(dot(N, L), 0.0);
    let VoH = max(dot(V, H), 0.0);

    let a = rough * rough;
    let a2 = a * a;
    let denom = NoH * NoH * (a2 - 1.0) + 1.0;
    let D = a2 / max(PI * denom * denom, 1e-5);

    let k = (rough + 1.0) * (rough + 1.0) * 0.125;
    let gV = NoV / (NoV * (1.0 - k) + k);
    let gL = NoL / (NoL * (1.0 - k) + k);
    let G = gV * gL;

    let F = f0 + (1.0 - f0) * pow(1.0 - VoH, 5.0);
    return (D * G * F) / max(4.0 * NoV * NoL, 1e-4) * NoL;
}

fn perturbPowderNormal(p: vec3f, N: vec3f, compactMask: f32) -> vec3f {
    let e = 0.0045;
    let n0 = noise3(p * 68.0) * 0.60 + noise3(p * 145.0) * 0.40;
    let nx = noise3((p + vec3f(e, 0.0, 0.0)) * 68.0) * 0.60 + noise3((p + vec3f(e, 0.0, 0.0)) * 145.0) * 0.40;
    let ny = noise3((p + vec3f(0.0, e, 0.0)) * 68.0) * 0.60 + noise3((p + vec3f(0.0, e, 0.0)) * 145.0) * 0.40;
    let nz = noise3((p + vec3f(0.0, 0.0, e)) * 68.0) * 0.60 + noise3((p + vec3f(0.0, 0.0, e)) * 145.0) * 0.40;
    var grad = vec3f(nx - n0, ny - n0, nz - n0) / e;
    grad -= N * dot(grad, N);
    let strength = mix(0.022, 0.011, compactMask);
    return normalize(N - grad * strength);
}

fn perturbSlateNormal(p: vec3f, N: vec3f) -> vec3f {
    let e = 0.008;
    let uv = p.xz * vec2f(1.8, 2.6);
    let s0 = fbm2Fine(uv * 2.2) * 0.65 + noise2(p.xz * 28.0) * 0.35;
    let sx = fbm2Fine((uv + vec2f(e, 0.0)) * 2.2) * 0.65 + noise2((p.xz + vec2f(e, 0.0)) * 28.0) * 0.35;
    let sz = fbm2Fine((uv + vec2f(0.0, e)) * 2.2) * 0.65 + noise2((p.xz + vec2f(0.0, e)) * 28.0) * 0.35;
    let grad = vec3f((sx - s0) / e, 0.0, (sz - s0) / e);
    return normalize(N - grad * 0.014);
}

struct LightRig04 {
    keyDir: vec3f,
    keyCol: vec3f,
    keyK: f32,
    fillDir: vec3f,
    fillCol: vec3f,
    rimDir: vec3f,
    rimCol: vec3f,
};

fn getLightRig(lightMode: i32) -> LightRig04 {
    var rig: LightRig04;
    if (lightMode == 0) {
        rig.keyDir = normalize(vec3f(-0.70, 0.56, 0.44));
        rig.keyCol = vec3f(1.00, 0.96, 0.90) * 0.88;
        rig.keyK = 7.5;
        rig.fillDir = normalize(vec3f(0.76, 0.52, 0.38));
        rig.fillCol = vec3f(0.84, 0.90, 0.98) * 0.26;
        rig.rimDir = normalize(vec3f(0.10, 0.42, -0.90));
        rig.rimCol = vec3f(0.98, 0.95, 0.91) * 0.24;
    } else if (lightMode == 1) {
        rig.keyDir = normalize(vec3f(-0.70, 0.56, 0.44));
        rig.keyCol = vec3f(0.86);
        rig.keyK = 7.5;
        rig.fillDir = normalize(vec3f(0.76, 0.52, 0.38));
        rig.fillCol = vec3f(0.26);
        rig.rimDir = normalize(vec3f(0.10, 0.42, -0.90));
        rig.rimCol = vec3f(0.22);
    } else if (lightMode == 2) {
        rig.keyDir = normalize(vec3f(-0.92, 0.23, 0.31));
        rig.keyCol = vec3f(1.00, 0.95, 0.87) * 1.10;
        rig.keyK = 10.0;
        rig.fillDir = normalize(vec3f(0.72, 0.58, 0.38));
        rig.fillCol = vec3f(0.80, 0.86, 0.95) * 0.22;
        rig.rimDir = normalize(vec3f(0.24, 0.36, -0.90));
        rig.rimCol = vec3f(0.95, 0.93, 0.89) * 0.20;
    } else {
        rig.keyDir = normalize(vec3f(0.08, 0.34, -0.94));
        rig.keyCol = vec3f(1.00, 0.96, 0.90) * 1.05;
        rig.keyK = 8.5;
        rig.fillDir = normalize(vec3f(-0.32, 0.52, 0.79));
        rig.fillCol = vec3f(0.88, 0.90, 0.94) * 0.36;
        rig.rimDir = normalize(vec3f(0.75, 0.44, -0.49));
        rig.rimCol = vec3f(0.98, 0.95, 0.90) * 0.26;
    }
    return rig;
}

fn acesToneMap(x: vec3f) -> vec3f {
    let a = 2.51;
    let b = 0.03;
    let c = 2.43;
    let d = 0.59;
    let e = 0.14;
    return clamp((x * (a * x + b)) / (x * (c * x + d) + e), vec3f(0.0), vec3f(1.0));
}

fn shade(p: vec3f, V: vec3f, t: f32) -> vec3f {
    let dHero = mapHero(p);
    let isBench = (p.y <= dHero + 0.001);

    let rig = getLightRig(u.light_mode);

    let cf = evalCraterField(p.xz);
    let neutral = select(0.0, 1.0, u.light_mode == 1);

    if (isBench) {
        let N = vec3f(0.0, 1.0, 0.0);
        let Nslate = perturbSlateNormal(p, N);

        let ao = calcAO(p, N);
        let shKey = softShadowHero(p, N, rig.keyDir, rig.keyK);
        let shFill = softShadowHero(p, N, rig.fillDir, 4.5);

        let slateVar = fbm2Fine(p.xz * vec2f(1.5, 2.2) + vec2f(3.1, 8.4));
        let slateMicro = noise2(p.xz * 22.0);
        var slateAlbedo = mix(vec3f(0.042, 0.046, 0.054), vec3f(0.068, 0.072, 0.082), slateVar * 0.75 + slateMicro * 0.25);
        if (neutral > 0.5) {
            slateAlbedo = vec3f(dot(slateAlbedo, vec3f(0.299, 0.587, 0.114)));
        }

        let r = length(p.xz);
        let openAmt = clamp(u.open, 0.0, 1.0);
        let apronHalo = smoothstep(2.15 + 0.25 * openAmt, 1.15, r);
        let dustNoise = fbm2Fine(p.xz * 4.8 + vec2f(7.3, 2.9));
        let fineDust = noise2(p.xz * 32.0);
        let dustMask = clamp(
            cf.rayStrength * 0.85 * apronHalo +
            apronHalo * smoothstep(0.46, 0.85, dustNoise) * 0.42 * (0.65 + 0.35 * fineDust),
            0.0, 0.78
        );

        let flourDustAlbedo = mix(vec3f(0.84, 0.81, 0.75), vec3f(0.80), neutral);
        let albedo = mix(slateAlbedo, flourDustAlbedo, dustMask * 0.82);
        let rough = mix(0.46 + 0.14 * slateVar, 0.92, dustMask);

        let diffKey = mix(max(dot(Nslate, rig.keyDir), 0.0), orenNayar(Nslate, V, rig.keyDir, 0.90), dustMask);
        let diffFill = max(dot(Nslate, rig.fillDir), 0.0);
        let diffRim = max(dot(Nslate, rig.rimDir), 0.0);

        var col = vec3f(0.0);
        col += albedo * rig.keyCol * diffKey * shKey;
        col += albedo * rig.fillCol * diffFill * shFill;
        col += albedo * rig.rimCol * diffRim * (0.4 + 0.6 * ao);

        let specMask = (1.0 - dustMask) * (1.0 - dustMask);
        let spKey = ggxSpec(Nslate, V, rig.keyDir, rough, 0.045) * shKey;
        let spFill = ggxSpec(Nslate, V, rig.fillDir, rough * 1.1, 0.045) * shFill;
        let spRim = ggxSpec(Nslate, V, rig.rimDir, rough, 0.045) * ao;
        col += (rig.keyCol * spKey + rig.fillCol * spFill + rig.rimCol * spRim) * 0.65 * specMask;

        let R = reflect(-V, Nslate);
        let envRefl = studioEnv(R, u.light_mode);
        let fres = 0.035 + 0.18 * pow(1.0 - max(dot(Nslate, V), 0.0), 4.0);
        col += envRefl * fres * specMask * ao;
        col += albedo * studioEnv(Nslate, u.light_mode) * (0.55 + 0.45 * ao);

        let benchFade = smoothstep(5.5, 14.0, t);
        col = mix(col, studioEnv(vec3f(-V.x, max(0.02, -V.y), -V.z), u.light_mode), benchFade);
        return col;
    }

    let normalEps = mix(0.0018, 0.0010, f32(u.cam_mode));
    let Ngeom = calcNormalHero(p, normalEps);
    let N = perturbPowderNormal(p, Ngeom, cf.compactMask);

    let ao = calcAO(p, Ngeom);
    let shKey = softShadowHero(p, Ngeom, rig.keyDir, rig.keyK);
    let shFill = softShadowHero(p, Ngeom, rig.fillDir, 4.5);
    let shRim = softShadowHero(p, Ngeom, rig.rimDir, 5.5);

    let microTint = fbm2Fine(p.xz * 7.5 + vec2f(3.2, 6.4));
    let ivoryBase = vec3f(0.86, 0.835, 0.785);
    let ivoryWarm = vec3f(0.81, 0.775, 0.715);
    let ivoryBright = vec3f(0.89, 0.87, 0.83);

    var albedo = mix(ivoryWarm, ivoryBase, 0.55 + 0.45 * microTint);
    albedo = mix(albedo, ivoryBright, clamp(cf.rayStrength * 0.45 + cf.slumpMask * 0.25, 0.0, 0.65));
    albedo = mix(albedo, ivoryWarm * 0.96, cf.compactMask * 0.35);

    if (neutral > 0.5) {
        let lum = dot(albedo, vec3f(0.299, 0.587, 0.114));
        albedo = vec3f(lum);
    }

    let powderRough = mix(0.94, 0.78, cf.compactMask);

    let onKey = orenNayar(N, V, rig.keyDir, powderRough);
    let onFill = orenNayar(N, V, rig.fillDir, powderRough);
    let onRim = orenNayar(N, V, rig.rimDir, powderRough);

    let wrapKey = clamp((dot(Ngeom, rig.keyDir) + 0.55) / 1.55, 0.0, 1.0);
    let wrapFill = clamp((dot(Ngeom, rig.fillDir) + 0.55) / 1.55, 0.0, 1.0);
    let bounceTint = mix(vec3f(0.96, 0.91, 0.83), vec3f(0.92), neutral);
    let multiBounce = albedo * bounceTint * (
        rig.keyCol * wrapKey * (0.14 + 0.10 * shKey) +
        rig.fillCol * wrapFill * 0.16
    ) * (0.42 + 0.58 * ao);

    let NoV = max(dot(N, V), 0.0);
    let powderVelvet = pow(1.0 - NoV, 3.0);
    let velvetGlow = albedo * (
        rig.keyCol * (0.35 + 0.65 * shKey) * (0.25 + 0.75 * max(dot(Ngeom, rig.keyDir), 0.0)) +
        rig.rimCol * (0.35 + 0.65 * shRim) * (0.35 + 0.65 * max(dot(Ngeom, rig.rimDir), 0.0))
    ) * powderVelvet * 0.14;

    let backScatter = pow(max(dot(-V, rig.keyDir), 0.0), 3.0) * (0.35 + 0.65 * shKey) * (0.4 + 0.6 * powderVelvet);
    let sssHalo = albedo * bounceTint * rig.keyCol * backScatter * select(0.08, 0.34, u.light_mode == 3);

    let skyAmb = studioEnv(Ngeom, u.light_mode) * 0.72 + studioEnv(vec3f(0.0, 1.0, 0.0), u.light_mode) * 0.28;
    let cavityAO = mix(0.26, 1.0, ao);

    var col = vec3f(0.0);
    col += albedo * rig.keyCol * onKey * shKey;
    col += albedo * rig.fillCol * onFill * shFill;
    col += albedo * rig.rimCol * onRim * shRim;
    col += multiBounce;
    col += velvetGlow;
    col += sssHalo;
    col += albedo * skyAmb * cavityAO * 0.48;

    return col;
}

fn setCamera(ro: vec3f, ta: vec3f, roll: f32) -> mat3x3f {
    let cw = normalize(ta - ro);
    let cp = vec3f(sin(roll), cos(roll), 0.0);
    let cu = normalize(cross(cw, cp));
    let cv = cross(cu, cw);
    return mat3x3f(cu, cv, cw);
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    let uv = (fc - 0.5 * u.res.xy) / u.res.y;

    let sway = 0.015 * sin(u.time * 0.22);

    var ro: vec3f;
    var ta: vec3f;
    var focal: f32;
    if (u.cam_mode == 1) {
        ro = vec3f(0.46 + sway * 0.4, 0.72, 0.94);
        ta = vec3f(-0.16, 0.16, 0.08);
        focal = 2.05;
    } else {
        ro = vec3f(0.28 + sway, 1.88, 2.52);
        ta = vec3f(0.0, 0.12, 0.02);
        focal = 1.95;
    }

    let ca = setCamera(ro, ta, 0.0);
    let rd = ca * normalize(vec3f(uv, focal));

    let t = raymarch(ro, rd, 18.0);
    var col: vec3f;
    if (t > 0.0) {
        let p = ro + rd * t;
        col = shade(p, -rd, t);
    } else {
        col = studioEnv(rd, u.light_mode);
    }

    let exposure = select(0.84, select(0.88, 0.86, u.light_mode == 3), u.light_mode == 2);
    col *= exposure;
    col = acesToneMap(col);

    let vig = 1.0 - 0.14 * dot(uv, uv);
    col *= clamp(vig, 0.82, 1.0);

    col = pow(max(col, vec3f(0.0)), vec3f(1.0 / 2.2));

    return vec4f(col, 1.0);
}
