// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Ported from fungi_marine/lib/04_sphagnum_moss_star_carpet.glsl to WGSL for tools/wgsl.
// The five standard uniforms are supplied by the harness; the study's uniforms
// are all core (uResolution, uTime, uOpen, uLightMode, uCamMode).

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

fn glslRefract(i: vec3f, n: vec3f, eta: f32) -> vec3f {
    let d = dot(n, i);
    let k = 1.0 - eta * eta * (1.0 - d * d);
    if (k < 0.0) { return vec3f(0.0); }
    return eta * i - (eta * d + sqrt(k)) * n;
}

const PI: f32 = 3.14159265359;
const TAU: f32 = 6.28318530718;




fn hash12(p: vec2f) -> f32 {
    var p3: vec3f = fract(vec3f(p.xyx) * 0.1031);
    p3 += dot(p3, p3.yzx + 33.33);
    return fract((p3.x + p3.y) * p3.z);
}

fn hash22(p: vec2f) -> vec2f {
    var p3: vec3f = fract(vec3f(p.xyx) * vec3f(0.1031, 0.1030, 0.0973));
    p3 += dot(p3, p3.yzx + 33.33);
    return fract((p3.xx + p3.yz) * p3.zy);
}

fn hash32(p: vec2f) -> vec3f {
    var p3: vec3f = fract(vec3f(p.xyx) * vec3f(0.1031, 0.1030, 0.0973));
    p3 += dot(p3, p3.yxz + 33.33);
    return fract((p3.xxy + p3.yzz) * p3.zyx);
}

fn noise2(p: vec2f) -> f32 {
    var i: vec2f = floor(p);
    var f: vec2f = fract(p);
    var uu: vec2f = f * f * (3.0 - 2.0 * f);
    var a: f32 = hash12(i);
    var b: f32 = hash12(i + vec2f(1.0, 0.0));
    var c: f32 = hash12(i + vec2f(0.0, 1.0));
    var d: f32 = hash12(i + vec2f(1.0, 1.0));
    return mix(mix(a, b, uu.x), mix(c, d, uu.x), uu.y);
}

fn fbm2(p_in: vec2f) -> f32 {
    var p = p_in;
    var v: f32 = 0.0;
    var a: f32 = 0.5;
    var rot: mat2x2f = mat2x2f(0.8, 0.6, -0.6, 0.8);
    for (var i: i32 = 0; i < 4; i = i + 1) {
        v += a * noise2(p);
        p = rot * p * 2.03 + vec2f(17.1, 31.7);
        a *= 0.5;
    }
    return v;
}

fn smin(a: f32, b: f32, k: f32) -> f32 {
    var h: f32 = max(k - abs(a - b), 0.0) / k;
    return min(a, b) - h * h * k * 0.25;
}

fn smax(a: f32, b: f32, k: f32) -> f32 {
    return -smin(-a, -b, k);
}





fn swatchRadius(xz: vec2f) -> f32 {
    var ang: f32 = atan2(xz.y, xz.x);
    var r: f32 = 1.04;
    r += 0.08 * sin(ang * 2.0 + 0.55);
    r += 0.05 * cos(ang * 3.0 - 1.10);
    r += 0.03 * sin(ang * 5.0 + 2.20);
    return r;
}


fn hummockHeight(xz: vec2f) -> f32 {
    var rad: f32 = swatchRadius(xz);
    var uu: f32 = length(xz) / rad;
    var dome: f32 = max(0.0, 1.0 - uu * uu);
    
    var d1: vec2f = xz - vec2f(-0.28,  0.18);
    var d2: vec2f = xz - vec2f( 0.30,  0.14);
    var d3: vec2f = xz - vec2f( 0.02, -0.32);
    var lobes: f32 = 0.058 * exp(-dot(d1, d1) * 3.8)
                + 0.052 * exp(-dot(d2, d2) * 4.2)
                + 0.048 * exp(-dot(d3, d3) * 4.0);
    var ripple: f32 = 0.018 * sin(xz.x * 5.4 + 0.6) * cos(xz.y * 4.9 - 0.4);
    var h: f32 = 0.44 * pow(dome, 0.72) + (lobes + ripple) * smoothstep(1.0, 0.35, uu);
    return max(0.0, h);
}


fn sdPeatBase(p: vec3f) -> f32 {
    var rad: f32 = swatchRadius(p.xz);
    var r: f32 = length(p.xz);
    var hTop: f32 = hummockHeight(p.xz);

    
    var rimBevel: f32 = 0.045 * (1.0 - smoothstep(0.0, 0.13, p.y));
    var dSide: f32 = r - (rad - rimBevel);
    var dTop: f32 = (p.y - hTop) * 0.78;
    var dBot: f32 = -p.y;

    var dBody: f32 = smax(dSide, dTop, 0.065);
    dBody = smax(dBody, dBot, 0.014);

    
    if (dBody < 0.06) {
        var peatMask: f32 = smoothstep(0.18, 0.02, p.y) + 0.30;
        var fiber: f32 = (noise2(vec2f(atan2(p.z, p.x) * 6.0, p.y * 26.0) + p.xz * 4.5) - 0.5) * 0.014 * peatMask;
        dBody += fiber;
    }
    return dBody;
}




struct MossEval {
    dist: f32,
    matId: f32,
    tipFactor: f32,
    starVar: f32,
    axilWet: f32,
};



fn evalCapitulum(lp_in: vec3f, sc: f32, nArms: f32, rot: f32, seed: f32) -> vec3f {
    var lp = lp_in;
    
    var sway: f32 = sin(u.time * 0.8 + seed * TAU) * 0.0025 * smoothstep(0.0, 0.05, lp.y + 0.03);
    lp = vec3f(lp.x + sway, lp.y, lp.z);

    var rad: f32 = length(lp.xz);
    var ang: f32 = atan2(lp.z, lp.x) + rot;

    
    var sector: f32 = TAU / nArms;
    var a1: f32 = ((ang + 0.5 * sector) - (sector)*floor((ang + 0.5 * sector)/(sector))) - 0.5 * sector;
    var q1: vec2f = vec2f(cos(a1), sin(a1)) * rad;

    var L1: f32 = 0.076 * sc;
    var t1: f32 = clamp(q1.x / L1, 0.0, 1.0);
    
    var arch1: f32 = sc * (0.015 * sin(t1 * 2.55) - 0.024 * t1 * t1);
    
    var flute1: f32 = 1.0 + 0.11 * sin(t1 * 18.0 + seed * 10.0);
    var w1: f32 = sc * 0.0165 * (1.0 - 0.78 * t1) * (0.55 + 0.45 * sin(t1 * 2.8 + 0.35)) * flute1;
    
    var bp1: vec3f = vec3f(q1.x - t1 * L1, (lp.y - arch1) * 1.18, q1.y);
    var dOuter: f32 = length(bp1) - w1;

    
    var a2: f32 = ((ang + sector) - (sector)*floor((ang + sector)/(sector))) - 0.5 * sector;
    var q2: vec2f = vec2f(cos(a2), sin(a2)) * rad;
    var L2: f32 = 0.044 * sc;
    var t2: f32 = clamp(q2.x / L2, 0.0, 1.0);
    var arch2: f32 = sc * (0.019 + 0.012 * sin(t2 * 2.4) - 0.014 * t2 * t2);
    var w2: f32 = sc * 0.0135 * (1.0 - 0.72 * t2) * (0.65 + 0.35 * sin(t2 * 3.0 + 0.4));
    var bp2: vec3f = vec3f(q2.x - t2 * L2, (lp.y - arch2) * 1.15, q2.y);
    var dInner: f32 = length(bp2) - w2;

    
    var dBud: f32 = length(lp - vec3f(0.0, 0.017 * sc, 0.0)) - 0.019 * sc;

    
    var stemTop: f32 = 0.008 * sc;
    var stemBot: f32 = -0.105 * sc;
    var sy: f32 = clamp(lp.y, stemBot, stemTop);
    var dStem: f32 = length(vec2f(rad, lp.y - sy)) - 0.0135 * sc;

    
    var dStar: f32 = smin(dOuter, dInner, 0.0075 * sc);
    dStar = smin(dStar, dBud, 0.0065 * sc);
    var dFull: f32 = smin(dStar, dStem, 0.009 * sc);

    
    var outerTip: f32 = smoothstep(0.15, 0.95, t1) * smoothstep(-0.025 * sc, 0.022 * sc, lp.y);
    var crownBoost: f32 = smoothstep(0.055 * sc, 0.0, rad) * smoothstep(0.0, 0.028 * sc, lp.y);
    var tipFactor: f32 = clamp(max(outerTip, crownBoost * 0.92), 0.0, 1.0);
    
    tipFactor *= smoothstep(-0.045 * sc, 0.005 * sc, lp.y);

    
    var axil: f32 = smoothstep(0.055 * sc, 0.010 * sc, rad) * smoothstep(0.026 * sc, -0.006 * sc, lp.y);
    var groove: f32 = smoothstep(0.016 * sc, 0.001 * sc, abs(q1.y)) * (1.0 - t1 * 0.5);
    var axilWet: f32 = clamp(axil * 0.85 + groove * 0.35, 0.0, 1.0);

    return vec3f(dFull, tipFactor, axilWet);
}

fn evalHero(p: vec3f) -> MossEval {
    var res: MossEval;
    res.matId = 0.0;
    res.tipFactor = 0.0;
    res.starVar = 0.5;
    res.axilWet = 0.25;

    
    var dB: f32 = length(p - vec3f(0.0, 0.25, 0.0)) - 1.32;
    if (dB > 0.12) {
        res.dist = dB;
        return res;
    }

    var dPeat: f32 = sdPeatBase(p);
    res.dist = dPeat;

    
    if (dPeat > 0.17) {
        res.dist = dPeat - 0.095;
        return res;
    }

    
    var rad: f32 = swatchRadius(p.xz);
    var uRad: f32 = length(p.xz) / rad;
    var canopyMask: f32 = smoothstep(0.99, 0.84, uRad) * smoothstep(0.035, 0.115, p.y);
    var dPeatRecessed: f32 = dPeat + 0.038 * canopyMask;

    res.dist = dPeatRecessed;
    res.matId = 0.0;

    
    if (uRad > 1.08 || p.y < 0.015) {
        return res;
    }

    
    const cellSize: f32 = 0.094;
    var gPos: vec2f = p.xz / cellSize;
    var gId: vec2f = floor(gPos);

    var dMoss: f32 = 1e5;
    var bestTip: f32 = 0.0;
    var bestVar: f32 = 0.5;
    var bestWet: f32 = 0.0;

    var dDew: f32 = 1e5;
    var dewScale: f32 = mix(1.0, 0.52, u.open);

    for (var j: i32 = -1; j <= 1; j = j + 1) {
        for (var i: i32 = -1; i <= 1; i = i + 1) {
            var id: vec2f = gId + vec2f(f32(i), f32(j));
            var rnd: vec3f = hash32(id);

            
            var cXZ: vec2f = (id + 0.18 + 0.64 * rnd.xy) * cellSize;
            
            var dxz: vec2f = p.xz - cXZ;
            if (dot(dxz, dxz) > 0.028) { continue; }

            var cRad: f32 = swatchRadius(cXZ);
            var cU: f32 = length(cXZ) / cRad;
            if (cU > 0.965) { continue; }

            
            var baseH: f32 = hummockHeight(cXZ);
            var edgeTaper: f32 = smoothstep(0.97, 0.80, cU);
            var plushOff: f32 = (rnd.z - 0.32) * 0.060 * edgeTaper + 0.034 * edgeTaper;
            var cPos: vec3f = vec3f(cXZ.x, baseH + plushOff, cXZ.y);

            
            var dp: vec3f = p - cPos;
            if (dot(dp, dp) > 0.034) { continue; }

            var rnd2: vec2f = hash22(id + vec2f(19.3, 47.1));

            
            var hN: vec3f = normalize(vec3f(cXZ.x * 0.85, 1.0, cXZ.y * 0.85));
            var up: vec3f = normalize(mix(vec3f(0.0, 1.0, 0.0), hN, 0.58)
                                + vec3f(rnd2.x - 0.5, 0.0, rnd2.y - 0.5) * 0.24);
            var side: vec3f = normalize(cross(up, vec3f(0.0, 0.0, 1.0)));
            var fwd: vec3f = cross(side, up);
            var lp: vec3f = vec3f(dot(dp, side), dot(dp, up), dot(dp, fwd));

            var sc: f32 = (1.06 + 0.44 * rnd2.x) * (0.80 + 0.20 * edgeTaper);
            var nArms: f32 = select(6.0, 5.0, (rnd2.y > 0.42));
            var rot: f32 = rnd.z * TAU;

            var cap: vec3f = evalCapitulum(lp, sc, nArms, rot, rnd.x);

            if (cap.x < dMoss) {
                dMoss = cap.x;
                bestTip = cap.y;
                bestVar = rnd2.y;
                bestWet = cap.z;
            }

            
            if (rnd.x > 0.62 && dewScale > 0.2) {
                var beadAng: f32 = rot + floor(rnd.y * nArms) * (TAU / nArms);
                var beadR: f32 = (0.026 + 0.028 * rnd2.x) * sc;
                var beadPos: vec3f = vec3f(cos(beadAng) * beadR, 0.017 * sc, sin(beadAng) * beadR);
                var beadRad: f32 = (0.0082 + 0.0045 * rnd.z) * sc * dewScale;
                var db: f32 = length(lp - beadPos) - beadRad;
                dDew = min(dDew, db);
            }
        }
    }

    
    if (dMoss < res.dist) {
        res.dist = dMoss;
        res.matId = 1.0;
        res.tipFactor = bestTip;
        res.starVar = bestVar;
        res.axilWet = bestWet;
    }
    if (dDew < res.dist) {
        res.dist = dDew;
        res.matId = 2.0;
        res.tipFactor = 1.0;
        res.starVar = 1.0;
        res.axilWet = 1.0;
    }

    return res;
}

fn mapHero(p: vec3f) -> f32 {
    return evalHero(p).dist;
}

fn mapScene(p: vec3f) -> f32 {
    return min(mapHero(p), p.y);
}





fn calcHeroNormal(p: vec3f) -> vec3f {
    const h: f32 = 0.0014;
    const k: vec2f = vec2f(1.0, -1.0);
    return normalize(
        k.xyy * mapHero(p + k.xyy * h) +
        k.yyx * mapHero(p + k.yyx * h) +
        k.yxy * mapHero(p + k.yxy * h) +
        k.xxx * mapHero(p + k.xxx * h)
    );
}


fn softShadow(p: vec3f, N: vec3f, rd: vec3f, tMax: f32, k: f32) -> f32 {
    var ro: vec3f = p + N * 0.014;
    var res: f32 = 1.0;
    var t: f32 = 0.025;
    for (var i: i32 = 0; i < 30; i = i + 1) {
        var q: vec3f = ro + rd * t;
        var h: f32 = select(mapHero(q), (sdPeatBase(q) - 0.035), (t > 0.15));
        if (h < 0.0008) { return 0.0; }
        res = min(res, k * h / t);
        t += max(h, 0.015);
        if (t > tMax) { break; }
    }
    return clamp(res, 0.0, 1.0);
}

fn calcAO(p: vec3f, N: vec3f) -> f32 {
    var occ: f32 = 0.0;
    var sca: f32 = 1.0;
    for (var i: i32 = 0; i < 4; i = i + 1) {
        var h: f32 = 0.018 + 0.038 * f32(i);
        var q: vec3f = p + N * h;
        var d: f32 = select(min(sdPeatBase(q) - 0.035, q.y), mapScene(q), (i < 2));
        occ += (h - d) * sca;
        sca *= 0.72;
    }
    return clamp(1.0 - 2.35 * occ, 0.08, 1.0);
}




fn sampleStudioEnv(rd: vec3f, lightMode: i32) -> vec3f {
    var y: f32 = clamp(rd.y, -1.0, 1.0);

    
    var botCol: vec3f = vec3f(0.11, 0.115, 0.11);
    var midCol: vec3f = vec3f(0.24, 0.25, 0.245);
    var topCol: vec3f = vec3f(0.38, 0.40, 0.42);
    if (lightMode == 1) {
        botCol = vec3f(0.13);
        midCol = vec3f(0.26);
        topCol = vec3f(0.40);
    } else if (lightMode == 2) {
        botCol = vec3f(0.08, 0.085, 0.09);
        midCol = vec3f(0.16, 0.175, 0.19);
        topCol = vec3f(0.24, 0.27, 0.31);
    } else if (lightMode == 3) {
        botCol = vec3f(0.09, 0.095, 0.09);
        midCol = vec3f(0.19, 0.20, 0.19);
        topCol = vec3f(0.28, 0.30, 0.32);
    }

    var env: vec3f = mix(botCol, midCol, smoothstep(-0.25, 0.18, y));
    env = mix(env, topCol, smoothstep(0.18, 0.85, y));

    
    var sb1Dir: vec3f = normalize(vec3f(0.25, 0.90, 0.35));
    var sb1: f32 = smoothstep(0.76, 0.95, dot(rd, sb1Dir));
    var sb1Col: vec3f = select(vec3f(1.45, 1.42, 1.35), vec3f(1.45), (lightMode == 1));
    env += sb1 * sb1Col * (select(0.95, 0.45, lightMode == 2));

    
    var sb2Dir: vec3f = normalize(vec3f(-0.82, 0.42, 0.38));
    var sb2: f32 = smoothstep(0.78, 0.96, dot(rd, sb2Dir));
    var sb2Col: vec3f = select(vec3f(0.78, 0.88, 1.02), vec3f(0.85), (lightMode == 1));
    env += sb2 * sb2Col * 0.75;

    
    var sb3Dir: vec3f = normalize(vec3f(-0.20, 0.42, -0.88));
    var sb3: f32 = smoothstep(0.80, 0.97, dot(rd, sb3Dir));
    var sb3Col: vec3f = select(vec3f(1.35, 1.28, 1.12), vec3f(1.25), (lightMode == 1));
    env += sb3 * sb3Col * (select(0.70, 1.85, lightMode == 3));

    
    if (lightMode == 2) {
        var sbGDir: vec3f = normalize(vec3f(0.92, 0.24, 0.28));
        var sbG: f32 = smoothstep(0.84, 0.97, dot(rd, sbGDir));
        env += sbG * vec3f(1.75, 1.62, 1.40);
    }

    
    var negFlag1: f32 = smoothstep(0.70, 0.90, dot(rd, normalize(vec3f(0.88, 0.05, -0.45))));
    var negFlag2: f32 = smoothstep(0.74, 0.92, dot(rd, normalize(vec3f(-0.90, 0.02, -0.40))));
    env *= (1.0 - 0.62 * negFlag1) * (1.0 - 0.55 * negFlag2);

    return env;
}


fn acesToneMap(x: vec3f) -> vec3f {
    const a: f32 = 2.51;
    const b: f32 = 0.03;
    const c: f32 = 2.43;
    const d: f32 = 0.59;
    const e: f32 = 0.14;
    return clamp((x * (a * x + b)) / (x * (c * x + d) + e), vec3f(0.0), vec3f(1.0));
}




fn getLightRig(lightMode: i32, keyDir: ptr<function, vec3f>, keyCol: ptr<function, vec3f>, fillDir: ptr<function, vec3f>, fillCol: ptr<function, vec3f>, rimDir: ptr<function, vec3f>, rimCol: ptr<function, vec3f>) {
    if (lightMode == 1) {
        
        (*keyDir)  = normalize(vec3f(0.55, 0.78, 0.42));
        (*keyCol)  = vec3f(2.05);
        (*fillDir) = normalize(vec3f(-0.75, 0.45, 0.48));
        (*fillCol) = vec3f(0.65);
        (*rimDir)  = normalize(vec3f(-0.25, 0.52, -0.82));
        (*rimCol)  = vec3f(0.85);
    } else if (lightMode == 2) {
        
        (*keyDir)  = normalize(vec3f(0.92, 0.25, 0.30));
        (*keyCol)  = vec3f(2.45, 2.28, 1.98);
        (*fillDir) = normalize(vec3f(-0.72, 0.55, 0.42));
        (*fillCol) = vec3f(0.52, 0.60, 0.72);
        (*rimDir)  = normalize(vec3f(-0.45, 0.40, -0.80));
        (*rimCol)  = vec3f(0.72, 0.76, 0.82);
    } else if (lightMode == 3) {
        
        (*keyDir)  = normalize(vec3f(-0.18, 0.46, -0.87));
        (*keyCol)  = vec3f(2.65, 2.42, 2.02);
        (*fillDir) = normalize(vec3f(0.42, 0.68, 0.60));
        (*fillCol) = vec3f(0.68, 0.74, 0.80);
        (*rimDir)  = normalize(vec3f(0.65, 0.40, -0.64));
        (*rimCol)  = vec3f(1.15, 1.12, 0.98);
    } else {
        
        (*keyDir)  = normalize(vec3f(0.54, 0.78, 0.44));
        (*keyCol)  = vec3f(2.15, 2.06, 1.90);
        (*fillDir) = normalize(vec3f(-0.78, 0.46, 0.42));
        (*fillCol) = vec3f(0.58, 0.67, 0.80);
        (*rimDir)  = normalize(vec3f(-0.28, 0.52, -0.81));
        (*rimCol)  = vec3f(0.95, 0.92, 0.82);
    }
}

fn shadeBench(p: vec3f, V: vec3f, lightMode: i32) -> vec3f {
    var N: vec3f = vec3f(0.0, 1.0, 0.0);
    var keyDir: vec3f; var keyCol: vec3f; var fillDir: vec3f; var fillCol: vec3f; var rimDir: vec3f; var rimCol: vec3f;
    getLightRig(lightMode, &keyDir, &keyCol, &fillDir, &fillCol, &rimDir, &rimCol);

    
    var grain: f32 = fbm2(p.xz * 7.5) * 0.5 + noise2(p.xz * 34.0) * 0.5;
    var baseCol: vec3f = select(vec3f(0.37, 0.365, 0.35) * (0.94 + 0.12 * grain), vec3f(0.36) * (0.94 + 0.12 * grain), (lightMode == 1));

    
    var r: f32 = length(p.xz) / swatchRadius(p.xz);
    var dampRing: f32 = smoothstep(1.14, 0.96, r) * mix(0.28, 0.12, u.open);
    baseCol *= (1.0 - dampRing);

    var shKey: f32 = softShadow(p, N, keyDir, 3.5, 9.0);
    var ao: f32 = calcAO(p, N);

    var ndlKey: f32 = max(dot(N, keyDir), 0.0);
    var ndlFill: f32 = max(dot(N, fillDir), 0.0);
    var ndlRim: f32 = max(dot(N, rimDir), 0.0);

    var diff: vec3f = baseCol / PI * (
        keyCol * ndlKey * shKey +
        fillCol * ndlFill * (0.45 + 0.55 * ao) +
        rimCol * ndlRim * 0.35 * ao
    );

    
    var envDiff: vec3f = sampleStudioEnv(N, lightMode);
    var col: vec3f = diff + baseCol * envDiff * 0.52 * ao;

    var R: vec3f = reflect(-V, N);
    var fres: f32 = pow(1.0 - max(dot(N, V), 0.0), 4.0);
    var benchSpec: f32 = mix(0.06, 0.24, dampRing);
    col += sampleStudioEnv(R, lightMode) * fres * benchSpec * ao;

    
    var distFade: f32 = smoothstep(2.4, 8.5, length(p.xz));
    var horizonCol: vec3f = sampleStudioEnv(normalize(vec3f(p.x, 0.12, p.z)), lightMode) * 0.72;
    col = mix(col, horizonCol, distFade);

    return col;
}

fn shadeHero(p: vec3f, V: vec3f, m: MossEval, lightMode: i32) -> vec3f {
    var N: vec3f = calcHeroNormal(p);
    var keyDir: vec3f; var keyCol: vec3f; var fillDir: vec3f; var fillCol: vec3f; var rimDir: vec3f; var rimCol: vec3f;
    getLightRig(lightMode, &keyDir, &keyCol, &fillDir, &fillCol, &rimDir, &rimCol);

    var ao: f32 = calcAO(p, N);
    var shKey: f32 = softShadow(p, N, keyDir, 2.5, 11.0);

    
    var micro: f32 = fbm2(p.xz * 26.0 + p.y * 14.0);
    var fineCell: f32 = noise2(p.xz * 78.0 + p.y * 55.0);

    
    var albedo: vec3f;
    var sssTint: vec3f;
    var sssStrength: f32 = 0.0;
    var roughness: f32 = 0.55;
    var specBoost: f32 = 1.0;
    var wetness: f32 = 0.0;

    if (m.matId < 0.5) {
        
        var peatDark: vec3f = vec3f(0.032, 0.024, 0.016);
        var peatWarm: vec3f = vec3f(0.092, 0.065, 0.040);
        albedo = mix(peatDark, peatWarm, micro * 0.78 + fineCell * 0.22);
        
        var underCanopy: f32 = smoothstep(0.06, 0.22, p.y);
        albedo = mix(albedo, vec3f(0.030, 0.046, 0.018), underCanopy * 0.72);
        roughness = mix(0.68, 0.42, mix(0.75, 0.35, u.open) * (1.0 - micro * 0.4));
        sssTint = vec3f(0.08, 0.05, 0.03);
        sssStrength = 0.04;
        wetness = mix(0.45, 0.18, u.open);
    } else if (m.matId < 1.5) {
        
        var openT: f32 = clamp(u.open, 0.0, 1.0);

        
        var stemEmerald: vec3f = vec3f(0.048, 0.125, 0.028);
        var midEmerald: vec3f = vec3f(0.135, 0.355, 0.062);
        var limeTip: vec3f = vec3f(0.395, 0.575, 0.115);
        var coolMintVar: vec3f = vec3f(0.115, 0.315, 0.105);

        var emeraldCol: vec3f = mix(stemEmerald, midEmerald, smoothstep(0.08, 0.58, m.tipFactor));
        emeraldCol = mix(emeraldCol, limeTip, smoothstep(0.55, 0.98, m.tipFactor));
        emeraldCol = mix(emeraldCol, coolMintVar, m.starVar * 0.22 * (1.0 - m.tipFactor * 0.5));

        
        var bogOlive: vec3f = vec3f(0.085, 0.132, 0.032);
        var amberOchre: vec3f = vec3f(0.315, 0.235, 0.055);
        var bogCrimson: vec3f = vec3f(0.510, 0.058, 0.064);
        var wineRoseTip: vec3f = vec3f(0.675, 0.108, 0.098);

        
        var sunBlush: f32 = smoothstep(0.18, 0.86, m.tipFactor) * (0.62 + 0.38 * smoothstep(0.08, 0.42, p.y));
        sunBlush = clamp(sunBlush + (m.starVar - 0.45) * 0.26, 0.0, 1.0);

        var autumnCol: vec3f = mix(bogOlive, amberOchre, smoothstep(0.08, 0.48, m.tipFactor));
        autumnCol = mix(autumnCol, bogCrimson, smoothstep(0.28, 0.72, sunBlush));
        autumnCol = mix(autumnCol, wineRoseTip, smoothstep(0.66, 0.98, sunBlush));

        albedo = mix(emeraldCol, autumnCol, openT);
        
        albedo *= (0.88 + 0.24 * fineCell);

        
        var hydration: f32 = mix(1.0, 0.32, openT);
        wetness = clamp((m.axilWet * 0.85 + 0.28) * hydration, 0.08, 0.95);
        roughness = mix(0.46, 0.14, wetness);

        
        sssTint = mix(vec3f(0.58, 0.82, 0.18), vec3f(0.88, 0.17, 0.10), openT * smoothstep(0.20, 0.82, m.tipFactor));
        sssStrength = (0.32 + 0.48 * m.tipFactor) * (0.75 + 0.25 * fineCell);
    } else {
        
        albedo = vec3f(0.06, 0.09, 0.06);
        roughness = 0.035;
        specBoost = 1.65;
        wetness = 1.0;
        sssTint = mix(vec3f(0.65, 0.88, 0.35), vec3f(0.85, 0.42, 0.28), u.open);
        sssStrength = 0.65;
    }

    
    if (lightMode == 1) {
        var luma: f32 = dot(albedo, vec3f(0.2126, 0.7152, 0.0722));
        
        luma = clamp(luma * 1.18 + 0.03, 0.04, 0.72);
        albedo = vec3f(luma);
        sssTint = vec3f(0.55);
    }

    
    var wrap: f32 = select(0.10, 0.34, (m.matId > 0.5 && m.matId < 1.5));
    var ndlKey: f32 = max(0.0, (dot(N, keyDir)  + wrap) / (1.0 + wrap));
    var ndlFill: f32 = max(0.0, (dot(N, fillDir) + wrap) / (1.0 + wrap));
    var ndlRim: f32 = max(0.0, (dot(N, rimDir)  + wrap) / (1.0 + wrap));

    
    var bogAO: f32 = mix(ao * ao, ao, 0.45);
    var diff: vec3f = albedo / PI * (
        keyCol * ndlKey * shKey +
        fillCol * ndlFill * (0.35 + 0.65 * bogAO) +
        rimCol * ndlRim * 0.45 * bogAO
    );

    
    var thickKey: f32 = clamp(mapHero(p + keyDir * 0.045) / 0.045, 0.0, 1.0);
    var thickRim: f32 = clamp(mapHero(p + rimDir * 0.045) / 0.045, 0.0, 1.0);
    var backKey: f32 = pow(clamp(dot(V, -keyDir), 0.0, 1.0), 3.0);
    var backRim: f32 = pow(clamp(dot(V, -rimDir), 0.0, 1.0), 2.5);
    var sssMult: f32 = select(0.85, 1.55, (lightMode == 3));
    var sss: vec3f = sssTint * sssStrength * sssMult * (
        keyCol * (0.28 * thickKey + 0.72 * backKey * (0.4 + 0.6 * thickKey)) * (0.25 + 0.75 * shKey) +
        rimCol * (0.25 * thickRim + 0.65 * backRim)
    ) * (0.35 + 0.65 * ao);

    
    var Hkey: vec3f = normalize(keyDir + V);
    var Hrim: vec3f = normalize(rimDir + V);
    var ndv: f32 = max(dot(N, V), 0.001);
    var fres: f32 = mix(0.025, 0.045, wetness) + (1.0 - mix(0.025, 0.045, wetness)) * pow(1.0 - ndv, 5.0);

    var shininess: f32 = mix(14.0, 180.0, (1.0 - roughness) * (1.0 - roughness));
    var specNorm: f32 = (shininess + 2.0) / (8.0 * PI);
    var sKey: f32 = pow(max(dot(N, Hkey), 0.0), shininess) * specNorm * shKey;
    var sRim: f32 = pow(max(dot(N, Hrim), 0.0), shininess * 0.7) * specNorm * 0.65;

    var spec: vec3f = (keyCol * sKey + rimCol * sRim) * fres * specBoost * (0.45 + 0.55 * wetness);

    
    var envDiff: vec3f = sampleStudioEnv(N, lightMode);
    var R: vec3f = reflect(-V, N);
    var envSpec: vec3f = sampleStudioEnv(R, lightMode);

    var col: vec3f = diff + sss + spec;
    col += albedo * envDiff * 0.46 * bogAO;
    col += envSpec * fres * mix(0.18, 1.05, wetness) * (1.0 - roughness * 0.65) * (0.35 + 0.65 * ao);

    
    if (m.matId > 1.5) {
        var coreGlint: f32 = pow(ndv, 2.2) * (0.35 + 0.65 * shKey);
        var dewCore: vec3f = select(mix(vec3f(0.45, 0.72, 0.20), vec3f(0.65, 0.25, 0.16), u.open), vec3f(0.45), (lightMode == 1));
        col += dewCore * coreGlint * 0.55;
    }

    return col;
}




fn getCamera(camMode: i32, ro: ptr<function, vec3f>, ta: ptr<function, vec3f>, fov: ptr<function, f32>) {
    if (camMode == 1) {
        
        (*ro) = vec3f(0.58, 0.78, 0.88);
        (*ta) = vec3f(0.03, 0.34, 0.04);
        (*fov) = 0.82;
    } else {
        
        (*ro) = vec3f(1.32, 1.18, 1.82);
        (*ta) = vec3f(0.0, 0.25, 0.0);
        (*fov) = 1.10;
    }
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let frag_xy = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    var uv: vec2f = (frag_xy - 0.5 * u.res.xy) / u.res.y;

    var ro: vec3f; var ta: vec3f;
    var fov: f32;
    getCamera(u.cam_mode, &ro, &ta, &fov);

    var ww: vec3f = normalize(ta - ro);
    var uu: vec3f = normalize(cross(ww, vec3f(0.0, 1.0, 0.0)));
    var vv: vec3f = cross(uu, ww);
    var rd: vec3f = normalize(uv.x * uu + uv.y * vv + fov * ww);

    
    var t: f32 = 0.0;
    var tMax: f32 = 12.0;
    var hit: bool = false;

    for (var i: i32 = 0; i < 88; i = i + 1) {
        var p: vec3f = ro + rd * t;
        if (p.y > 1.7 && rd.y > 0.0) { break; }
        var d: f32 = mapScene(p);
        if (d < 0.0010) {
            hit = true;
            break;
        }
        
        t += select(d * 0.95, d * 0.82, (d < 0.03));
        if (t > tMax) { break; }
    }

    var col: vec3f;
    if (hit) {
        var p: vec3f = ro + rd * t;
        var m: MossEval = evalHero(p);
        var dHero: f32 = m.dist;
        var isBench: bool = (p.y <= dHero + 0.001);

        if (isBench) {
            col = shadeBench(p, -rd, u.light_mode);
        } else {
            col = shadeHero(p, -rd, m, u.light_mode);
        }
    } else {
        col = sampleStudioEnv(rd, u.light_mode) * 0.74;
    }

    
    col *= 1.08;
    col = acesToneMap(col);

    
    var q: vec2f = frag_xy / u.res.xy;
    var vig: f32 = 0.88 + 0.12 * pow(16.0 * q.x * q.y * (1.0 - q.x) * (1.0 - q.y), 0.18);
    col *= vig;

    
    if (u.light_mode == 1) {
        var g: f32 = dot(col, vec3f(0.2126, 0.7152, 0.0722));
        col = vec3f(g);
    }

    col = pow(clamp(col, vec3f(0.0), vec3f(1.0)), vec3f(1.0 / 2.2));
    return vec4f(col, 1.0);
}
