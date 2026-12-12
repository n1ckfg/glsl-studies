// Silica aerogel Rayleigh haze
// Ported from foams/lib/06_silica_aerogel_rayleigh_haze.glsl.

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
const AEROGEL_IOR: f32 = 1.03;
const BETA_RAYLEIGH: vec3f = vec3f(0.18, 0.62, 1.88);
const BETA_ABSORB: vec3f = vec3f(0.02, 0.06, 0.16);
const BACK_WALL_Z: f32 = -1.55;

fn hash13(p0: vec3f) -> f32 {
    var p3 = fract(p0 * 0.1031);
    p3 = p3 + vec3f(dot(p3, p3.zyx + 31.32));
    return fract((p3.x + p3.y) * p3.z);
}

fn noise3D(p: vec3f) -> f32 {
    let i = floor(p);
    let f = fract(p);
    let e = f * f * (3.0 - 2.0 * f);

    let n000 = hash13(i + vec3f(0.0, 0.0, 0.0));
    let n100 = hash13(i + vec3f(1.0, 0.0, 0.0));
    let n010 = hash13(i + vec3f(0.0, 1.0, 0.0));
    let n110 = hash13(i + vec3f(1.0, 1.0, 0.0));
    let n001 = hash13(i + vec3f(0.0, 0.0, 1.0));
    let n101 = hash13(i + vec3f(1.0, 0.0, 1.0));
    let n011 = hash13(i + vec3f(0.0, 1.0, 1.0));
    let n111 = hash13(i + vec3f(1.0, 1.0, 1.0));

    let nx00 = mix(n000, n100, e.x);
    let nx10 = mix(n010, n110, e.x);
    let nx01 = mix(n001, n101, e.x);
    let nx11 = mix(n011, n111, e.x);

    let nxy0 = mix(nx00, nx10, e.y);
    let nxy1 = mix(nx01, nx11, e.y);

    return mix(nxy0, nxy1, e.z);
}

fn fbm3(p0: vec3f) -> f32 {
    var v = 0.0;
    var a = 0.5;
    var p = p0;
    for (var i: i32 = 0; i < 4; i = i + 1) {
        v = v + a * noise3D(p);
        p = p * 2.03 + vec3f(13.7, 7.3, 19.1);
        a = a * 0.5;
    }
    return v;
}

fn smax(a: f32, b: f32, k: f32) -> f32 {
    let h = max(k - abs(a - b), 0.0) / k;
    return max(a, b) + h * h * k * 0.25;
}

fn sdEllipsoid(p: vec3f, r: vec3f) -> f32 {
    let k0 = length(p / r);
    let k1 = length(p / (r * r));
    return k0 * (k0 - 1.0) / max(k1, 1e-4);
}

fn mapHero(p: vec3f) -> f32 {
    let R = 0.78;
    let H = 0.37;
    let bevel = 0.032;

    let rCyl = length(p.xz);
    let topMask = smoothstep(0.35, 0.72, p.y);
    let meniscus = 0.018 * (1.0 - smoothstep(0.0, R * 0.92, rCyl)) * topMask;

    let q = vec2f(rCyl - (R - bevel), abs(p.y - H) - (H - bevel));
    var d = length(max(q, vec2f(0.0))) + min(max(q.x, q.y), 0.0) - bevel;
    d = d + meniscus;

    let moldBand = sin(p.y * 54.0 + 0.6 * sin(atan2(p.z, p.x) * 3.0)) * 0.0009;
    d = d + moldBand * smoothstep(0.04, 0.14, p.y) * smoothstep(0.73, 0.65, p.y);

    let c1 = p - vec3f(0.68, 0.72, 0.36);
    var chip1 = sdEllipsoid(c1, vec3f(0.24, 0.19, 0.22));
    chip1 = chip1 + 0.0028 * sin(length(c1) * 95.0) * smoothstep(0.26, 0.12, length(c1));

    let c2 = p - vec3f(0.46, 0.76, 0.60);
    let chip2 = sdEllipsoid(c2, vec3f(0.16, 0.13, 0.16));

    let c3 = p - vec3f(-0.56, 0.75, 0.52);
    let chip3 = sdEllipsoid(c3, vec3f(0.15, 0.11, 0.14));

    let c4 = p - vec3f(-0.78, 0.56, -0.14);
    let chip4 = sdEllipsoid(c4, vec3f(0.14, 0.17, 0.18));

    let c5 = p - vec3f(0.32, 0.75, -0.68);
    let chip5 = sdEllipsoid(c5, vec3f(0.18, 0.12, 0.15));

    let c6 = p - vec3f(0.73, 0.17, 0.32);
    let chip6 = sdEllipsoid(c6, vec3f(0.11, 0.085, 0.12));

    d = smax(d, -chip1, 0.012);
    d = smax(d, -chip2, 0.010);
    d = smax(d, -chip3, 0.010);
    d = smax(d, -chip4, 0.012);
    d = smax(d, -chip5, 0.011);
    d = smax(d, -chip6, 0.009);

    return d * 0.90;
}

fn mapScene(p: vec3f) -> f32 {
    return min(p.y, mapHero(p));
}

fn calcNormalHero(p: vec3f) -> vec3f {
    let e = 0.0006;
    let k = vec2f(1.0, -1.0);
    return normalize(
        k.xyy * mapHero(p + k.xyy * e) +
        k.yyx * mapHero(p + k.yyx * e) +
        k.yxy * mapHero(p + k.yxy * e) +
        k.xxx * mapHero(p + k.xxx * e),
    );
}

fn softShadow(ro: vec3f, rd: vec3f, tMax: f32, k: f32) -> f32 {
    var res = 1.0;
    var t = 0.025;
    for (var i: i32 = 0; i < 48; i = i + 1) {
        let h = mapHero(ro + rd * t);
        res = min(res, k * h / t);
        t = t + max(h, 0.015);
        if (res < 0.002 || t > tMax) { break; }
    }
    return clamp(res, 0.0, 1.0);
}

struct StudioRig {
    keyDir: vec3f,
    keyCol: vec3f,
    fillDir: vec3f,
    fillCol: vec3f,
    backDir: vec3f,
    backCol: vec3f,
    topCol: vec3f,
    backPanelGain: f32,
    neutralMix: f32,
};

fn getStudioRig() -> StudioRig {
    var rig: StudioRig;
    let tDrift = sin(u.time * 0.25) * 0.04;

    if (u.light_mode == 1) {
        rig.keyDir = normalize(vec3f(-0.62 + tDrift, 0.68, 0.42));
        rig.keyCol = vec3f(1.55);
        rig.fillDir = normalize(vec3f(0.75, 0.42, 0.50));
        rig.fillCol = vec3f(0.52);
        rig.backDir = normalize(vec3f(0.05, 0.24, -0.97));
        rig.backCol = vec3f(1.90);
        rig.topCol = vec3f(0.85);
        rig.backPanelGain = 1.15;
        rig.neutralMix = 1.0;
    } else if (u.light_mode == 2) {
        rig.keyDir = normalize(vec3f(0.92, 0.22 + tDrift * 0.5, 0.30));
        rig.keyCol = vec3f(2.25, 2.30, 2.40);
        rig.fillDir = normalize(vec3f(-0.82, 0.35, 0.45));
        rig.fillCol = vec3f(0.32, 0.38, 0.48);
        rig.backDir = normalize(vec3f(-0.10, 0.20, -0.97));
        rig.backCol = vec3f(1.55, 1.32, 1.02);
        rig.topCol = vec3f(0.45, 0.50, 0.58);
        rig.backPanelGain = 0.88;
        rig.neutralMix = 0.0;
    } else if (u.light_mode == 3) {
        rig.keyDir = normalize(vec3f(-0.55, 0.72, 0.42));
        rig.keyCol = vec3f(0.45, 0.50, 0.62);
        rig.fillDir = normalize(vec3f(0.68, 0.40, 0.55));
        rig.fillCol = vec3f(0.18, 0.22, 0.30);
        rig.backDir = normalize(vec3f(0.02 + tDrift, 0.22, -0.97));
        rig.backCol = vec3f(3.80, 2.85, 1.85);
        rig.topCol = vec3f(0.38, 0.42, 0.50);
        rig.backPanelGain = 2.65;
        rig.neutralMix = 0.0;
    } else {
        rig.keyDir = normalize(vec3f(-0.62 + tDrift, 0.72, 0.42));
        rig.keyCol = vec3f(1.55, 1.65, 1.82);
        rig.fillDir = normalize(vec3f(0.78, 0.38, 0.48));
        rig.fillCol = vec3f(0.35, 0.42, 0.52);
        rig.backDir = normalize(vec3f(0.04, 0.22, -0.97));
        rig.backCol = vec3f(2.85, 2.25, 1.58);
        rig.topCol = vec3f(0.78, 0.84, 0.94);
        rig.backPanelGain = 1.65;
        rig.neutralMix = 0.0;
    }
    return rig;
}

fn evalBackWall(pWall: vec3f, rig: StudioRig) -> vec3f {
    let center = vec2f(-0.22, 0.46);
    let d = (pWall.xy - center) / vec2f(1.15, 0.68);
    let r2 = dot(d, d);

    let softHalo = exp(-r2 * 0.85);
    let brightCore = exp(-r2 * 2.60);
    let floorFade = smoothstep(-0.04, 0.14, pWall.y);

    let darkCyclo = vec3f(0.008, 0.009, 0.012);
    let warmDiffuser = mix(vec3f(1.38, 1.02, 0.64), vec3f(1.15, 1.15, 1.15), rig.neutralMix);

    let negFlag = smoothstep(0.95, 2.1, abs(pWall.x));
    var col = darkCyclo + warmDiffuser * (softHalo * 0.42 + brightCore * 1.15) * floorFade * rig.backPanelGain;
    col = col * mix(1.0, 0.45, negFlag);
    return col;
}

fn evalStudioSky(rd: vec3f, rig: StudioRig) -> vec3f {
    let horizon = smoothstep(-0.15, 0.50, rd.y);
    var baseCol = mix(vec3f(0.008, 0.009, 0.012), vec3f(0.018, 0.020, 0.026), horizon);

    let topBox = smoothstep(0.62, 0.90, rd.y) * smoothstep(0.55, 0.08, abs(rd.x));
    baseCol = baseCol + rig.topCol * topBox * 0.78;

    let keySpot = pow(max(dot(rd, rig.keyDir), 0.0), 14.0);
    baseCol = baseCol + rig.keyCol * keySpot * 0.55;

    let backAxis = normalize(vec3f(-0.14, 0.05, -0.99));
    let backDot = dot(rd, backAxis);
    let backHalo = smoothstep(0.70, 0.985, backDot);
    let backCore = smoothstep(0.90, 0.992, backDot);
    let warmTint = mix(vec3f(1.32, 0.98, 0.62), vec3f(1.05, 1.05, 1.05), rig.neutralMix);
    let backZone = (backHalo * 0.42 + backCore * 1.05) * rig.backPanelGain;
    baseCol = baseCol + warmTint * backZone;

    let leftFlag = smoothstep(0.54, 0.82, -rd.x) * smoothstep(-0.10, 0.35, rd.y) * smoothstep(0.75, 0.25, rd.y);
    let rightFlag = smoothstep(0.58, 0.86, rd.x) * smoothstep(-0.10, 0.35, rd.y) * smoothstep(0.75, 0.25, rd.y);
    let negFill = max(leftFlag, rightFlag);
    baseCol = baseCol * mix(1.0, 0.38, negFill);

    return baseCol;
}

fn rayleighPhase(cosTheta: f32) -> f32 {
    return 0.75 * (1.0 + cosTheta * cosTheta);
}

fn aerogelDensity(p: vec3f, openVal: f32) -> f32 {
    let r = length(p.xz) / 0.78;
    let edgeDense = 1.0 + 0.16 * smoothstep(0.65, 1.0, r);
    let n1 = fbm3(p * 4.2 + vec3f(0.0, 0.3, 0.0));
    let n2 = noise3D(p * 11.5);
    let wisps = 0.84 + 0.32 * n1 + 0.08 * (n2 - 0.5);
    let stress = exp(-length(p - vec3f(0.54, 0.62, 0.28)) * 5.5) * 0.38;
    let baseDensity = mix(0.52, 1.95, openVal);
    return baseDensity * edgeDense * wisps + stress * mix(0.35, 1.0, openVal);
}

fn approxExitDist(p: vec3f, ldir: vec3f) -> f32 {
    var tY = 10.0;
    if (ldir.y > 0.001) {
        tY = (0.74 - p.y) / ldir.y;
    } else if (ldir.y < -0.001) {
        tY = (-p.y) / ldir.y;
    }
    let ro = p.xz;
    let rd = ldir.xz;
    let a = dot(rd, rd);
    var tR = 10.0;
    if (a > 1e-5) {
        let b = dot(ro, rd);
        let c = dot(ro, ro) - 0.78 * 0.78;
        let disc = max(b * b - a * c, 0.0);
        tR = (-b + sqrt(disc)) / a;
    }
    return clamp(min(tY, tR), 0.02, 1.65);
}

fn shadeBench(p: vec3f, rd: vec3f, rig: StudioRig, openVal: f32) -> vec3f {
    var N = vec3f(0.0, 1.0, 0.0);
    let grain1 = fbm3(vec3f(p.xz * 7.5, 1.3));
    let grain2 = noise3D(vec3f(p.xz * 34.0, 4.7));
    let albedo = vec3f(0.015, 0.016, 0.019) * (0.86 + 0.22 * grain1 + 0.07 * grain2);

    let eps = vec2f(0.015, 0.0);
    let gx = fbm3(vec3f((p.xz + eps.xy) * 7.5, 1.3)) - grain1;
    let gz = fbm3(vec3f((p.xz + eps.yx) * 7.5, 1.3)) - grain1;
    N = normalize(vec3f(-gx * 0.14, 1.0, -gz * 0.14));

    let shKey = softShadow(p + N * 0.014, rig.keyDir, 5.5, 8.0);
    let shBack = softShadow(p + N * 0.014, rig.backDir, 5.5, 6.0);

    let tauShadow = mix(0.65, 1.60, openVal);
    let transTint = exp(-(BETA_RAYLEIGH + BETA_ABSORB) * tauShadow);
    let keyShadowCol = mix(transTint * 0.45, vec3f(1.0), shKey);
    let backShadowCol = mix(transTint * 0.65, vec3f(1.0), shBack);

    let rCyl = length(p.xz);
    var contactAO = smoothstep(0.72, 1.22, rCyl);
    contactAO = mix(0.22, 1.0, contactAO);

    let diffKey = max(dot(N, rig.keyDir), 0.0);
    let diffFill = max(dot(N, rig.fillDir), 0.0);
    let diffBack = max(dot(N, rig.backDir), 0.0);

    var col = albedo * (
        rig.keyCol * diffKey * keyShadowCol * 0.52 +
        rig.fillCol * diffFill * 0.36 +
        rig.backCol * diffBack * backShadowCol * 0.48 +
        rig.topCol * 0.16 * contactAO
    );

    let R = reflect(rd, N);
    let NoV = max(dot(N, -rd), 0.0);
    let fres = 0.018 + 0.11 * pow(1.0 - NoV, 4.0);
    let envRefl = evalStudioSky(R, rig);

    let nearPuck = exp(-max(rCyl - 0.78, 0.0) * 3.0) * smoothstep(0.55, 0.80, rCyl);
    let aerogelBounce = mix(vec3f(0.12, 0.25, 0.44), vec3f(0.42, 0.22, 0.07), smoothstep(0.1, -0.5, p.z));

    col = col + envRefl * fres * (0.35 + 0.65 * shBack) * contactAO;
    col = col + aerogelBounce * nearPuck * 0.11 * (0.65 + 0.55 * openVal);

    let distFade = smoothstep(3.2, 11.5, length(p.xz));
    let horizonCol = evalStudioSky(normalize(vec3f(rd.x, max(rd.y, 0.02), rd.z)), rig);
    col = mix(col, horizonCol, distFade);

    return col;
}

fn sampleBackdrop(ro: vec3f, rd: vec3f, rig: StudioRig, openVal: f32) -> vec3f {
    var tWall = 1e6;
    if (rd.z < -0.001) {
        let tw = (BACK_WALL_Z - ro.z) / rd.z;
        if (tw > 0.0) { tWall = tw; }
    }
    var tBench = 1e6;
    if (rd.y < -0.001) {
        let tb = -ro.y / rd.y;
        if (tb > 0.0) { tBench = tb; }
    }

    if (tBench < tWall && tBench < 14.0) {
        return shadeBench(ro + rd * tBench, rd, rig, openVal);
    }
    if (tWall < 14.0) {
        let pWall = ro + rd * tWall;
        if (pWall.y >= -0.02) {
            return evalBackWall(pWall, rig);
        }
    }
    return evalStudioSky(rd, rig);
}

fn intersectSphere(ro: vec3f, rd: vec3f, center: vec3f, rad: f32) -> vec2f {
    let oc = ro - center;
    let b = dot(oc, rd);
    let c = dot(oc, oc) - rad * rad;
    var h = b * b - c;
    if (h < 0.0) { return vec2f(-1.0); }
    h = sqrt(h);
    return vec2f(-b - h, -b + h);
}

fn refractDir(I: vec3f, N: vec3f, eta: f32) -> vec3f {
    let cosi = dot(N, I);
    let k = 1.0 - eta * eta * (1.0 - cosi * cosi);
    if (k < 0.0) { return vec3f(0.0); }
    return eta * I - (eta * cosi + sqrt(k)) * N;
}

fn shadeAerogel(pEntry: vec3f, rd: vec3f, NEntry: vec3f, rig: StudioRig, openVal: f32) -> vec3f {
    var rdIn = refractDir(rd, NEntry, 1.0 / AEROGEL_IOR);
    if (length(rdIn) < 0.001) { rdIn = rd; }
    rdIn = normalize(rdIn);

    let sp = intersectSphere(pEntry, rdIn, vec3f(0.0, 0.37, 0.0), 1.02);
    var tMax = max(sp.y, 0.05);

    var hitsBenchInside = false;
    if (rdIn.y < -0.0005) {
        let tPlane = -pEntry.y / rdIn.y;
        if (tPlane > 0.005 && tPlane < tMax) {
            tMax = tPlane;
            hitsBenchInside = true;
        }
    }

    let dt = tMax / 34.0;
    var transmittance = vec3f(1.0);
    var scattered = vec3f(0.0);

    let phKey = rayleighPhase(dot(rdIn, rig.keyDir));
    let phFill = rayleighPhase(dot(rdIn, rig.fillDir));
    let phBack = rayleighPhase(dot(rdIn, rig.backDir));

    let betaExt = BETA_RAYLEIGH + BETA_ABSORB;
    let backlitAtten = select(1.0, 0.58, u.light_mode == 3);
    let scatterGain = mix(0.46, 0.76, openVal) * backlitAtten;

    var pLastInside = pEntry;

    for (var i: i32 = 0; i < 34; i = i + 1) {
        let t = (f32(i) + 0.5) * dt;
        let q = pEntry + rdIn * t;
        let d = mapHero(q);

        let inside = smoothstep(0.007, -0.014, d);
        if (inside < 0.001) { continue; }

        pLastInside = q;
        let rho = aerogelDensity(q, openVal) * inside;
        let dTau = rho * dt;

        let dKey = approxExitDist(q, rig.keyDir);
        let dFill = approxExitDist(q, rig.fillDir);
        let dBack = approxExitDist(q, rig.backDir);
        let dTop = max(0.74 - q.y, 0.03);

        let avgRho = mix(0.55, 1.75, openVal);
        let Tkey = exp(-betaExt * (dKey * avgRho * 0.72));
        let Tfill = exp(-betaExt * (dFill * avgRho * 0.75));
        let Tback = exp(-betaExt * (dBack * avgRho * 0.65));
        let Ttop = exp(-betaExt * (dTop * avgRho * 0.70));

        let directLight =
            rig.keyCol * Tkey * phKey * 0.28 +
            rig.fillCol * Tfill * phFill * 0.22 +
            rig.backCol * Tback * phBack * 0.14 +
            rig.topCol * Ttop * 0.24;

        let multiScatter = (rig.topCol * 0.16 + rig.keyCol * 0.08 + rig.backCol * 0.05) *
                           (0.22 + 0.35 * openVal);

        let edgeGlow = exp(-max(-d, 0.0) * 16.0) * 0.42;

        let dScat = BETA_RAYLEIGH * (directLight + multiScatter) * (1.0 + edgeGlow) * scatterGain * dTau;

        let stepT = exp(-betaExt * dTau);
        scattered = scattered + transmittance * dScat;
        transmittance = transmittance * stepT;
    }

    var bgTransmitted: vec3f;
    if (hitsBenchInside) {
        let pBenchHit = pEntry + rdIn * tMax;
        bgTransmitted = shadeBench(pBenchHit, rdIn, rig, openVal) * 0.55;
    } else {
        let NExit = calcNormalHero(pLastInside);
        var rdOut = refractDir(rdIn, -NExit, AEROGEL_IOR);
        if (length(rdOut) < 0.001) { rdOut = rdIn; }
        rdOut = normalize(rdOut);

        bgTransmitted = sampleBackdrop(pLastInside + rdOut * 0.015, rdOut, rig, openVal);

        let NoVExit = max(dot(NExit, rdIn), 0.0);
        let fresExit = 0.010 + 0.14 * pow(1.0 - NoVExit, 4.5);
        scattered = scattered + transmittance * evalStudioSky(reflect(rdIn, -NExit), rig) * fresExit * 0.28;
    }

    let amberBoost = mix(1.05, 1.55, openVal) * select(1.0, 1.25, u.light_mode == 3);
    let transmittedCol = bgTransmitted * transmittance * amberBoost;

    let NoV = max(dot(NEntry, -rd), 0.0);
    let fresPhys = 0.00022 + (1.0 - 0.00022) * pow(1.0 - NoV, 5.0);
    let fresRim = 0.008 + 0.22 * pow(1.0 - NoV, 4.2);

    let R = reflect(rd, NEntry);
    let envRefl = evalStudioSky(R, rig);

    let Hkey = normalize(rig.keyDir - rd);
    let Hback = normalize(rig.backDir - rd);
    let specKey = pow(max(dot(NEntry, Hkey), 0.0), 96.0) * 0.52;
    let specBack = pow(max(dot(NEntry, Hback), 0.0), 64.0) * 0.42;
    let specBroad = pow(max(dot(NEntry, Hkey), 0.0), 16.0) * 0.07;

    let chipRim = pow(1.0 - NoV, 3.2) * (0.20 + 0.26 * openVal);
    let icyEdge = vec3f(0.38, 0.68, 1.08);

    let surfaceCol =
        envRefl * (fresPhys * 0.85 + fresRim * 0.24) +
        rig.keyCol * (specKey + specBroad) * (0.35 + 0.65 * fresRim) +
        rig.backCol * specBack * (0.30 + 0.70 * fresRim) +
        icyEdge * chipRim * 0.20;

    return transmittedCol + scattered + surfaceCol;
}

fn acesToneMap(x0: vec3f) -> vec3f {
    let a = 2.51;
    let b = 0.03;
    let c = 2.43;
    let d = 0.59;
    let e = 0.14;
    return clamp((x0 * (a * x0 + b)) / (x0 * (c * x0 + d) + e), vec3f(0.0), vec3f(1.0));
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    let uv = (fc - 0.5 * u.res) / u.res.y;

    let openVal = clamp(u.open, 0.0, 1.0);
    let rig = getStudioRig();

    var ro: vec3f;
    var ta: vec3f;
    var fov: f32;
    if (u.cam_mode == 1) {
        ro = vec3f(1.16, 0.88, 1.38);
        ta = vec3f(0.36, 0.56, 0.22);
        fov = 1.95;
    } else {
        ro = vec3f(0.62, 0.78, 2.55);
        ta = vec3f(0.02, 0.36, 0.0);
        fov = 1.65;
    }

    let ww = normalize(ta - ro);
    let uu = normalize(cross(ww, vec3f(0.0, 1.0, 0.0)));
    let vv = cross(uu, ww);
    let rd = normalize(uv.x * uu + uv.y * vv + fov * ww);

    var tWall = 16.0;
    if (rd.z < -0.001) {
        let tw = (BACK_WALL_Z - ro.z) / rd.z;
        if (tw > 0.0) { tWall = min(tWall, tw); }
    }

    var t = 0.0;
    var hit = false;
    for (var i: i32 = 0; i < 110; i = i + 1) {
        let p = ro + rd * t;
        let d = mapScene(p);
        if (d < 0.0008) {
            hit = true;
            break;
        }
        t = t + d;
        if (t > tWall) { break; }
    }

    var col: vec3f;
    if (!hit) {
        if (tWall < 15.9) {
            let pWall = ro + rd * tWall;
            col = select(evalStudioSky(rd, rig), evalBackWall(pWall, rig), pWall.y >= -0.02);
        } else {
            col = evalStudioSky(rd, rig);
        }
    } else {
        let p = ro + rd * t;
        let dHero = mapHero(p);
        let isBench = (p.y <= dHero + 0.001);

        if (isBench) {
            col = shadeBench(p, rd, rig, openVal);
        } else {
            let N = calcNormalHero(p);
            col = shadeAerogel(p, rd, N, rig, openVal);
        }
    }

    let qv = frag_coord.xy / u.res;
    let vig = 0.84 + 0.16 * pow(16.0 * qv.x * qv.y * (1.0 - qv.x) * (1.0 - qv.y), 0.20);
    col = col * vig;

    col = col * 1.02;
    col = acesToneMap(col);

    if (u.light_mode == 1) {
        col = vec3f(dot(col, vec3f(0.2126, 0.7152, 0.0722)));
    }

    col = mix(vec3f(0.0025), vec3f(0.910), col);

    col = pow(col, vec3f(1.0 / 2.2));

    return vec4f(col, 1.0);
}
