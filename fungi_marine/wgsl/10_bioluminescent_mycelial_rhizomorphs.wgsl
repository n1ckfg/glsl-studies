// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Ported from fungi_marine/lib/10_bioluminescent_mycelial_rhizomorphs.glsl to WGSL for tools/wgsl.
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
const MAX_DIST: f32 = 18.0;



fn hash11(p_in: f32) -> f32 {
    var p = p_in;
    p = fract(p * 0.1031);
    p *= p + 33.33;
    p *= p + p;
    return fract(p);
}

fn hash12(p: vec2f) -> f32 {
    var p3: vec3f = fract(vec3f(p.xyx) * 0.1031);
    p3 += dot(p3, p3.yzx + 33.33);
    return fract((p3.x + p3.y) * p3.z);
}

fn hash13(p3_in: vec3f) -> f32 {
    var p3 = p3_in;
    p3 = fract(p3 * 0.1031);
    p3 += dot(p3, p3.zyx + 31.32);
    return fract((p3.x + p3.y) * p3.z);
}

fn noise3(p: vec3f) -> f32 {
    var i: vec3f = floor(p);
    var f: vec3f = fract(p);
    var uu: vec3f = f * f * (3.0 - 2.0 * f);

    var n000: f32 = hash13(i + vec3f(0.0, 0.0, 0.0));
    var n100: f32 = hash13(i + vec3f(1.0, 0.0, 0.0));
    var n010: f32 = hash13(i + vec3f(0.0, 1.0, 0.0));
    var n110: f32 = hash13(i + vec3f(1.0, 1.0, 0.0));
    var n001: f32 = hash13(i + vec3f(0.0, 0.0, 1.0));
    var n101: f32 = hash13(i + vec3f(1.0, 0.0, 1.0));
    var n011: f32 = hash13(i + vec3f(0.0, 1.0, 1.0));
    var n111: f32 = hash13(i + vec3f(1.0, 1.0, 1.0));

    var nx00: f32 = mix(n000, n100, uu.x);
    var nx10: f32 = mix(n010, n110, uu.x);
    var nx01: f32 = mix(n001, n101, uu.x);
    var nx11: f32 = mix(n011, n111, uu.x);
    var nxy0: f32 = mix(nx00, nx10, uu.y);
    var nxy1: f32 = mix(nx01, nx11, uu.y);
    return mix(nxy0, nxy1, uu.z);
}

fn fbm3(p_in: vec3f) -> f32 {
    var p = p_in;
    var v: f32 = 0.0;
    var a: f32 = 0.5;
    for (var i: i32 = 0; i < 4; i = i + 1) {
        v += a * noise3(p);
        p = p * 2.04 + vec3f(13.7, 7.3, 19.1);
        a *= 0.5;
    }
    return v;
}

fn ridgedFbm3(p_in: vec3f) -> f32 {
    var p = p_in;
    var v: f32 = 0.0;
    var a: f32 = 0.52;
    for (var i: i32 = 0; i < 3; i = i + 1) {
        var n: f32 = 1.0 - abs(noise3(p) * 2.0 - 1.0);
        v += a * n * n;
        p = p * 2.12 + vec3f(5.2, 11.4, 3.7);
        a *= 0.48;
    }
    return v;
}



fn rot2(a: f32) -> mat2x2f {
    var c: f32 = cos(a);
    var s: f32 = sin(a);
    return mat2x2f(c, -s, s, c);
}

fn smin(a: f32, b: f32, k: f32) -> f32 {
    var h: f32 = max(k - abs(a - b), 0.0) / k;
    return min(a, b) - h * h * k * 0.25;
}

fn smax(a: f32, b: f32, k: f32) -> f32 {
    return -smin(-a, -b, k);
}

fn sdCapsule(p: vec3f, a: vec3f, b: vec3f, r: f32) -> f32 {
    var pa: vec3f = p - a;
    var ba: vec3f = b - a;
    var h: f32 = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
    return length(pa - ba * h) - r;
}

fn sdTaperedCapsule(p: vec3f, a: vec3f, b: vec3f, ra: f32, rb: f32) -> f32 {
    var pa: vec3f = p - a;
    var ba: vec3f = b - a;
    var h: f32 = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
    var r: f32 = mix(ra, rb, h);
    return length(pa - ba * h) - r;
}


fn sdRhizoStrand(p: vec3f, a: vec3f, b: vec3f, ra: f32, rb: f32, arch: f32, seed: f32) -> f32 {
    var pa: vec3f = p - a;
    var ba: vec3f = b - a;
    var len2: f32 = dot(ba, ba);
    var h: f32 = clamp(dot(pa, ba) / len2, 0.0, 1.0);
    var mid: vec3f = mix(a, b, h);

    
    var bow: f32 = sin(h * PI) * arch;
    var wriggle: f32 = sin(h * 11.0 + seed * 6.2831) * 0.008 * sin(h * PI);
    mid = vec3f(mid.x, mid.y + bow, mid.z);
    mid = vec3f(mid.x, mid.y, mid.z + wriggle);
    mid = vec3f(mid.x + cos(h * 9.0 + seed * 4.1) * 0.005 * sin(h * PI), mid.y, mid.z);

    
    var nodePulse: f32 = 1.0 + 0.18 * exp(-pow((h - 0.5) * 4.5, 2.0));
    var r: f32 = mix(ra, rb, h) * nodePulse;
    return length(p - mid) - r;
}


fn sdHyphalFan(p: vec3f, center: vec3f, normalDir: vec3f, fanAxis: vec3f, rad: f32, thick: f32) -> f32 {
    var q: vec3f = p - center;
    var n: vec3f = normalize(normalDir);
    var f: vec3f = normalize(fanAxis - n * dot(fanAxis, n));
    var s: vec3f = cross(n, f);

    var uu: f32 = dot(q, f);
    var v: f32 = dot(q, s);
    var w: f32 = dot(q, n);

    
    var r2d: f32 = length(vec2f(uu - rad * 0.25, v * 1.15));
    var angle: f32 = atan2(v, uu + 0.02);
    var fanMask: f32 = abs(angle) - 1.05;
    var radial: f32 = r2d - rad * (0.85 + 0.18 * cos(angle * 7.0));

    
    var ruffle: f32 = 0.005 * sin(angle * 14.0) * smoothstep(0.02, rad, r2d);
    var dPlane: f32 = abs(w - ruffle) - thick * (1.0 - 0.45 * clamp(r2d / rad, 0.0, 1.0));
    var dShape: f32 = max(radial, fanMask * rad * 0.35);

    var d2: vec2f = vec2f(max(dShape, 0.0), max(dPlane, 0.0));
    return min(max(dShape, dPlane), 0.0) + length(d2) - 0.003;
}



fn toLogSpace(p_in: vec3f) -> vec3f {
    var p = p_in;
    p = vec3f((rot2(-0.24) * p.xz).x, p.y, (rot2(-0.24) * p.xz).y);
    return p;
}





fn mapLogBody(p: vec3f) -> vec2f {
    var lp: vec3f = toLogSpace(p);

    
    var bendY: f32 = 0.035 * sin(lp.x * 1.7 + 0.4);
    var bendZ: f32 = 0.045 * cos(lp.x * 1.35 - 0.3);
    var q: vec3f = lp - vec3f(0.0, 0.34 + bendY, -0.04 + bendZ);

    
    var ang: f32 = atan2(q.y, q.z);
    var rad: f32 = length(q.yz);

    
    var baseR: f32 = 0.39 + 0.035 * sin(q.x * 2.1 + 0.8) - 0.025 * q.x * q.x;

    
    var barkRidge: f32 = ridgedFbm3(vec3f(q.x * 2.6, ang * 3.8, rad * 4.0));
    var barkCrack: f32 = noise3(vec3f(q.x * 7.5, ang * 9.0, 1.7));
    var barkDisp: f32 = (barkRidge - 0.42) * 0.048 - smoothstep(0.68, 0.88, barkCrack) * 0.022;

    var dCyl: f32 = rad - (baseR + barkDisp);

    
    var splinterEndL: f32 = 0.13 * ridgedFbm3(vec3f(q.y * 8.5, q.z * 8.5, 1.2))
                       + 0.05 * sin(ang * 5.0 + q.y * 12.0);
    var splinterEndR: f32 = 0.14 * ridgedFbm3(vec3f(q.y * 8.0 + 3.1, q.z * 8.0, 4.7))
                       + 0.05 * cos(ang * 4.0 - q.z * 10.0);
    var dEnds: f32 = max(-q.x - (0.94 + splinterEndL), q.x - (0.96 + splinterEndR));

    
    var dMain: f32 = smax(dCyl, dEnds, 0.025);

    
    
    var sp: vec3f = q;
    var splitWave: f32 = 0.045 * sin(sp.x * 3.2 + 0.7) + 0.025 * ridgedFbm3(vec3f(sp.x * 4.5, sp.y * 9.0, sp.z * 9.0));
    var splitPlaneA: f32 = dot(sp - vec3f(0.0, 0.04, 0.04), normalize(vec3f(0.06, 0.76, 0.65))) + splitWave;
    var splitPlaneB: f32 = dot(sp - vec3f(0.0, 0.02, 0.06), normalize(vec3f(-0.08, 0.32, 0.94))) - 0.04 + splitWave * 0.8;
    
    var dSplitWedge: f32 = -smin(splitPlaneA, splitPlaneB, 0.045);

    
    var woodGrain: f32 = (ridgedFbm3(vec3f(sp.x * 3.8, sp.y * 18.0, sp.z * 18.0)) - 0.45) * 0.026;
    var stepTear: f32 = (noise3(vec3f(sp.x * 6.5, sp.y * 24.0, sp.z * 24.0)) - 0.5) * 0.014;
    var dSplitCarve: f32 = dSplitWedge + woodGrain + stepTear;

    
    var hp: vec3f = q - vec3f(0.02, 0.04, 0.14);
    var hollowNoise: f32 = (fbm3(hp * vec3f(3.5, 9.0, 9.0)) - 0.45) * 0.05;
    var dHollow: f32 = length(vec3f(hp.x * 0.42, (hp.y - 0.02) * 1.55, (hp.z - 0.08) * 1.15)) - (0.21 + hollowNoise);

    
    var dCut: f32 = smin(dSplitCarve, dHollow, 0.035);
    var dLog: f32 = smax(dMain, -dCut, 0.018);

    
    var dBottom: f32 = -lp.y + 0.002;
    dLog = smax(dLog, dBottom, 0.025);

    
    var isSplit: f32 = smoothstep(-0.015, 0.02, (-dCut) - dMain);
    
    var isEnd: f32 = smoothstep(-0.02, 0.015, dEnds - dCyl);
    var woodTag: f32 = clamp(max(isSplit, isEnd), 0.0, 1.0);

    
    var cp: vec3f = lp - vec3f(0.32, 0.09, 0.50);
    cp = vec3f((rot2(0.32) * cp.xz).x, cp.y, (rot2(0.32) * cp.xz).y);
    cp = vec3f(cp.x, (rot2(0.28) * cp.yz).x, (rot2(0.28) * cp.yz).y);

    var slabGrain: f32 = (ridgedFbm3(vec3f(cp.x * 4.2, cp.y * 16.0, cp.z * 14.0)) - 0.45) * 0.018;
    var slabEnd: f32 = 0.05 * ridgedFbm3(vec3f(cp.y * 10.0, cp.z * 10.0, 2.3));
    var sb: vec3f = vec3f(0.42 + slabEnd, 0.068, 0.165);
    var sd: vec3f = abs(cp) - sb;
    var dSlab: f32 = length(max(sd, vec3f(0.0))) + min(max(sd.x, max(sd.y, sd.z)), 0.0) - 0.024 + slabGrain;
    
    var slabCurve: f32 = length(vec2f(cp.y + 0.24, cp.z)) - 0.30;
    dSlab = smax(dSlab, slabCurve, 0.02);
    
    dSlab = smax(dSlab, -lp.y + 0.002, 0.015);

    var slabWoodTag: f32 = smoothstep(-0.02, 0.03, cp.y);

    var finalD: f32 = min(dLog, dSlab);
    var finalTag: f32 = select(woodTag, slabWoodTag, (dSlab < dLog));

    
    var kp1: vec3f = lp - vec3f(-0.36, 0.022, 0.42);
    kp1 = vec3f((rot2(-0.55) * kp1.xz).x, kp1.y, (rot2(-0.55) * kp1.xz).y);
    var dChip1: f32 = length(max(abs(kp1) - vec3f(0.085, 0.014, 0.032), vec3f(0.0))) - 0.008;

    var kp2: vec3f = lp - vec3f(0.68, 0.018, 0.34);
    kp2 = vec3f((rot2(0.72) * kp2.xz).x, kp2.y, (rot2(0.72) * kp2.xz).y);
    var dChip2: f32 = length(max(abs(kp2) - vec3f(0.062, 0.011, 0.024), vec3f(0.0))) - 0.006;

    var dChips: f32 = min(dChip1, dChip2);
    if (dChips < finalD) {
        finalD = dChips;
        finalTag = 0.35;
    }

    return vec2f(finalD * 0.85, finalTag);
}





fn mapRhizomorphs(p: vec3f) -> vec2f {
    var lp: vec3f = toLogSpace(p);

    
    var dBound: f32 = length(lp - vec3f(0.05, 0.32, 0.18)) - 1.35;
    if (dBound > 0.25) {
        return vec2f(dBound, 0.0);
    }

    var dCords: f32 = 1e5;

    
    dCords = smin(dCords, sdRhizoStrand(lp, vec3f(-0.62, 0.30, 0.20), vec3f(-0.18, 0.36, 0.16), 0.017, 0.021, 0.035, 0.11), 0.018);
    dCords = smin(dCords, sdRhizoStrand(lp, vec3f(-0.18, 0.36, 0.16), vec3f(0.24, 0.33, 0.20), 0.021, 0.019, -0.028, 0.27), 0.018);
    dCords = smin(dCords, sdRhizoStrand(lp, vec3f(0.24, 0.33, 0.20), vec3f(0.68, 0.38, 0.12), 0.019, 0.013, 0.042, 0.43), 0.016);

    
    dCords = smin(dCords, sdRhizoStrand(lp, vec3f(-0.18, 0.36, 0.16), vec3f(-0.34, 0.62, 0.04), 0.016, 0.011, 0.030, 0.59), 0.015);
    dCords = smin(dCords, sdRhizoStrand(lp, vec3f(-0.34, 0.62, 0.04), vec3f(-0.56, 0.68, -0.10), 0.011, 0.008, 0.022, 0.71), 0.012);
    dCords = smin(dCords, sdRhizoStrand(lp, vec3f(-0.02, 0.35, 0.18), vec3f(0.10, 0.60, 0.02), 0.015, 0.010, 0.028, 0.83), 0.015);
    dCords = smin(dCords, sdRhizoStrand(lp, vec3f(0.10, 0.60, 0.02), vec3f(0.32, 0.69, -0.08), 0.010, 0.007, 0.025, 0.92), 0.012);
    dCords = smin(dCords, sdRhizoStrand(lp, vec3f(0.10, 0.60, 0.02), vec3f(-0.06, 0.71, -0.12), 0.009, 0.006, 0.018, 0.17), 0.012);

    
    dCords = smin(dCords, sdRhizoStrand(lp, vec3f(-0.28, 0.33, 0.18), vec3f(-0.46, 0.16, 0.34), 0.014, 0.010, -0.020, 0.31), 0.014);
    dCords = smin(dCords, sdRhizoStrand(lp, vec3f(-0.46, 0.16, 0.34), vec3f(-0.72, 0.10, 0.32), 0.010, 0.007, 0.015, 0.49), 0.012);
    dCords = smin(dCords, sdRhizoStrand(lp, vec3f(0.04, 0.34, 0.19), vec3f(0.00, 0.18, 0.36), 0.015, 0.011, -0.018, 0.64), 0.014);
    dCords = smin(dCords, sdRhizoStrand(lp, vec3f(0.00, 0.18, 0.36), vec3f(-0.18, 0.06, 0.44), 0.010, 0.007, 0.012, 0.78), 0.012);

    
    dCords = smin(dCords, sdRhizoStrand(lp, vec3f(0.16, 0.32, 0.21), vec3f(0.28, 0.17, 0.44), 0.015, 0.012, -0.032, 0.19), 0.015);
    dCords = smin(dCords, sdRhizoStrand(lp, vec3f(0.28, 0.17, 0.44), vec3f(0.50, 0.14, 0.52), 0.012, 0.008, 0.016, 0.37), 0.013);
    dCords = smin(dCords, sdRhizoStrand(lp, vec3f(0.32, 0.34, 0.19), vec3f(0.44, 0.16, 0.46), 0.012, 0.009, -0.025, 0.53), 0.013);
    dCords = smin(dCords, sdRhizoStrand(lp, vec3f(0.08, 0.24, 0.31), vec3f(0.18, 0.14, 0.48), 0.010, 0.007, -0.016, 0.68), 0.012);

    
    dCords = smin(dCords, sdRhizoStrand(lp, vec3f(0.46, 0.36, 0.16), vec3f(0.64, 0.56, 0.02), 0.012, 0.008, 0.022, 0.84), 0.013);
    dCords = smin(dCords, sdRhizoStrand(lp, vec3f(0.46, 0.36, 0.16), vec3f(0.76, 0.24, 0.24), 0.011, 0.007, -0.015, 0.96), 0.012);
    dCords = smin(dCords, sdRhizoStrand(lp, vec3f(-0.48, 0.31, 0.21), vec3f(-0.76, 0.46, 0.12), 0.012, 0.008, 0.024, 0.23), 0.012);
    dCords = smin(dCords, sdRhizoStrand(lp, vec3f(-0.18, 0.36, 0.16), vec3f(-0.08, 0.48, 0.08), 0.011, 0.007, 0.015, 0.41), 0.013);

    
    var braid: f32 = (ridgedFbm3(lp * 28.0) - 0.5) * 0.0038;
    dCords += braid;

    
    var dFans: f32 = 1e5;
    dFans = min(dFans, sdHyphalFan(lp, vec3f(-0.06, 0.47, 0.11), vec3f(0.0, 0.58, 0.81), vec3f(0.25, 0.85, -0.45), 0.13, 0.008));
    dFans = min(dFans, sdHyphalFan(lp, vec3f(0.26, 0.38, 0.17), vec3f(0.08, 0.62, 0.78), vec3f(0.75, 0.55, -0.35), 0.14, 0.008));
    dFans = min(dFans, sdHyphalFan(lp, vec3f(-0.34, 0.58, 0.07), vec3f(-0.12, 0.75, 0.65), vec3f(-0.70, 0.55, -0.45), 0.11, 0.007));
    dFans = min(dFans, sdHyphalFan(lp, vec3f(0.36, 0.17, 0.46), vec3f(0.05, 0.94, 0.34), vec3f(0.80, -0.10, 0.55), 0.12, 0.007));
    dFans = min(dFans, sdHyphalFan(lp, vec3f(-0.46, 0.22, 0.30), vec3f(-0.20, 0.42, 0.88), vec3f(-0.75, -0.50, 0.40), 0.10, 0.007));
    dFans = min(dFans, sdHyphalFan(lp, vec3f(0.58, 0.44, 0.10), vec3f(0.25, 0.68, 0.69), vec3f(0.85, 0.45, -0.25), 0.10, 0.007));

    
    var lace: f32 = (ridgedFbm3(lp * 34.0 + vec3f(2.1, 0.7, 4.3)) - 0.42) * 0.007;
    dFans += lace;

    
    var dCombined: f32 = smin(dCords, dFans, 0.014);
    var fanTag: f32 = smoothstep(-0.012, 0.012, dCords - dFans);

    
    dCombined = smax(dCombined, -lp.y + 0.003, 0.008);

    return vec2f(dCombined, fanTag);
}



fn mapHero(p: vec3f) -> f32 {
    var dLog: f32 = mapLogBody(p).x;
    var dRhizo: f32 = mapRhizomorphs(p).x;
    return min(dLog, dRhizo);
}

fn mapScene(p: vec3f) -> f32 {
    return min(p.y, mapHero(p));
}



fn calcNormal(p: vec3f) -> vec3f {
    const e: f32 = 0.0012;
    const k: vec2f = vec2f(1.0, -1.0);
    return normalize(
        k.xyy * mapScene(p + k.xyy * e) +
        k.yyx * mapScene(p + k.yyx * e) +
        k.yxy * mapScene(p + k.yxy * e) +
        k.xxx * mapScene(p + k.xxx * e)
    );
}


fn calcRhizoDir(p: vec3f) -> vec3f {
    const e: f32 = 0.008;
    const k: vec2f = vec2f(1.0, -1.0);
    var g: vec3f = k.xyy * mapRhizomorphs(p + k.xyy * e).x +
             k.yyx * mapRhizomorphs(p + k.yyx * e).x +
             k.yxy * mapRhizomorphs(p + k.yxy * e).x +
             k.xxx * mapRhizomorphs(p + k.xxx * e).x;
    var l: f32 = length(g);
    return select(vec3f(0.0, 1.0, 0.0), (-g / l), (l > 1e-5));
}



fn calcSoftShadow(ro: vec3f, rd: vec3f, tMax: f32, k: f32) -> f32 {
    var res: f32 = 1.0;
    var t: f32 = 0.025;
    for (var i: i32 = 0; i < 48; i = i + 1) {
        var h: f32 = mapHero(ro + rd * t);
        res = min(res, k * h / t);
        t += max(h, 0.015);
        if (res < 0.005 || t > tMax) { break; }
    }
    return clamp(res, 0.0, 1.0);
}



fn calcAO(pos: vec3f, nor: vec3f) -> f32 {
    var occ: f32 = 0.0;
    var sca: f32 = 1.0;
    for (var i: i32 = 0; i < 5; i = i + 1) {
        var h: f32 = 0.018 + 0.048 * f32(i);
        var d: f32 = mapScene(pos + h * nor);
        occ += (h - d) * sca;
        sca *= 0.72;
    }
    return clamp(1.0 - 2.6 * occ, 0.06, 1.0);
}



fn studioEnv(rd: vec3f) -> vec3f {
    var y: f32 = clamp(rd.y, -1.0, 1.0);

    
    var baseCol: vec3f = mix(vec3f(0.032, 0.036, 0.044), vec3f(0.068, 0.078, 0.094), smoothstep(-0.2, 0.85, y));
    if (u.light_mode == 1) {
        baseCol = vec3f(mix(0.10, 0.22, smoothstep(-0.2, 0.85, y)));
    } else if (u.light_mode == 2) {
        baseCol = mix(vec3f(0.026, 0.028, 0.034), vec3f(0.055, 0.060, 0.072), smoothstep(-0.2, 0.85, y));
    } else if (u.light_mode == 3) {
        baseCol = mix(vec3f(0.028, 0.034, 0.042), vec3f(0.062, 0.074, 0.092), smoothstep(-0.2, 0.85, y));
    }

    
    var topDir: vec3f = normalize(vec3f(-0.15, 0.94, 0.30));
    var topBox: f32 = smoothstep(0.62, 0.94, dot(rd, topDir));

    
    var keyBoxDir: vec3f = normalize(vec3f(-0.72, 0.56, 0.40));
    if (u.light_mode == 2) { keyBoxDir = normalize(vec3f(-0.92, 0.24, 0.30)); }
    if (u.light_mode == 3) { keyBoxDir = normalize(vec3f(-0.20, 0.44, -0.88)); }
    var keyBox: f32 = smoothstep(0.76, 0.96, dot(rd, keyBoxDir));

    
    var rimBoxDir: vec3f = normalize(vec3f(0.76, 0.42, -0.50));
    var rimBox: f32 = smoothstep(0.78, 0.96, dot(rd, rimBoxDir));

    
    var negFlagL: f32 = smoothstep(0.62, 0.86, dot(rd, normalize(vec3f(-0.92, 0.08, -0.38))));
    var negFlagR: f32 = smoothstep(0.58, 0.84, dot(rd, normalize(vec3f(0.90, 0.06, 0.42))));
    var negMask: f32 = 1.0 - 0.72 * clamp(negFlagL + negFlagR, 0.0, 1.0);

    var col: vec3f = baseCol * negMask;

    if (u.light_mode == 1) {
        col += vec3f(0.58) * topBox * 0.55;
        col += vec3f(0.78) * keyBox * 0.65;
        col += vec3f(0.52) * rimBox * 0.50;
    } else if (u.light_mode == 2) {
        col += vec3f(0.32, 0.35, 0.40) * topBox * 0.25;
        col += vec3f(0.92, 0.86, 0.78) * keyBox * 0.85;
        col += vec3f(0.45, 0.54, 0.62) * rimBox * 0.45;
    } else if (u.light_mode == 3) {
        col += vec3f(0.28, 0.34, 0.42) * topBox * 0.30;
        col += vec3f(0.88, 0.94, 1.00) * keyBox * 1.15;
        col += vec3f(0.55, 0.68, 0.76) * rimBox * 0.65;
    } else {
        
        col += vec3f(0.36, 0.44, 0.54) * topBox * 0.40;
        col += vec3f(0.52, 0.58, 0.66) * keyBox * 0.48;
        col += vec3f(0.62, 0.74, 0.84) * rimBox * 0.52;
    }

    return col;
}



fn bioBreath(lp: vec3f) -> f32 {
    var spread: f32 = clamp(u.open, 0.0, 1.0);
    
    var wave1: f32 = 0.5 + 0.5 * sin(u.time * 1.15 - lp.x * 2.6 + lp.z * 1.8);
    var wave2: f32 = 0.5 + 0.5 * sin(u.time * 0.72 + lp.x * 4.1 - lp.y * 3.5);
    var pulse: f32 = mix(0.76, 1.16, 0.65 * wave1 + 0.35 * wave2);
    return pulse * mix(0.75, 1.65, spread);
}

fn foxfireColor(density: f32, fanTag: f32) -> vec3f {
    
    var deepCyan: vec3f = vec3f(0.05, 0.78, 0.68);
    var emeraldCore: vec3f = vec3f(0.18, 0.98, 0.58);
    var brightNode: vec3f = vec3f(0.42, 1.00, 0.70);
    var c: vec3f = mix(emeraldCore, deepCyan, fanTag * 0.55);
    c = mix(c, brightNode, smoothstep(0.55, 1.0, density) * 0.55);
    return c;
}



fn D_GGX(NoH: f32, rough: f32) -> f32 {
    var a: f32 = rough * rough;
    var a2: f32 = a * a;
    var d: f32 = (NoH * NoH) * (a2 - 1.0) + 1.0;
    return a2 / max(PI * d * d, 1e-5);
}

fn G_SchlickGGX(NoV: f32, rough: f32) -> f32 {
    var r: f32 = rough + 1.0;
    var k: f32 = (r * r) * 0.125;
    return NoV / max(NoV * (1.0 - k) + k, 1e-5);
}

fn G_Smith(NoV: f32, NoL: f32, rough: f32) -> f32 {
    return G_SchlickGGX(NoV, rough) * G_SchlickGGX(NoL, rough);
}

fn F_Schlick(VoH: f32, F0: vec3f) -> vec3f {
    return F0 + (1.0 - F0) * pow(clamp(1.0 - VoH, 0.0, 1.0), 5.0);
}

fn evalDirectLight(N: vec3f, V: vec3f, L: vec3f, lightCol: vec3f, albedo: vec3f, rough: f32, F0: vec3f, sssAmt: f32, sssCol: vec3f) -> vec3f {
    var NoL: f32 = max(dot(N, L), 0.0);
    var NoV: f32 = max(dot(N, V), 0.001);
    var H: vec3f = normalize(V + L);
    var NoH: f32 = max(dot(N, H), 0.0);
    var VoH: f32 = max(dot(V, H), 0.0);

    var D: f32 = D_GGX(NoH, rough);
    var G: f32 = G_Smith(NoV, NoL, rough);
    var F: vec3f = F_Schlick(VoH, F0);

    var spec: vec3f = (D * G * F) / max(4.0 * NoV * NoL, 0.001);
    var kD: vec3f = (1.0 - F);
    var diff: vec3f = kD * albedo / PI;

    var outCol: vec3f = (diff + spec) * lightCol * NoL;

    
    if (sssAmt > 0.001) {
        var wrap: f32 = max(0.0, (dot(N, L) + 0.55) / 1.55);
        var back: f32 = pow(clamp(dot(V, -L + N * 0.35), 0.0, 1.0), 3.0);
        outCol += sssCol * lightCol * (wrap * 0.25 + back * 0.55) * sssAmt;
    }
    return outCol;
}



fn acesToneMap(x: vec3f) -> vec3f {
    const a: f32 = 2.51;
    const b: f32 = 0.03;
    const c: f32 = 2.43;
    const d: f32 = 0.59;
    const e: f32 = 0.14;
    return clamp((x * (a * x + b)) / (x * (c * x + d) + e), vec3f(0.0), vec3f(1.0));
}



@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let frag_xy = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    var uv: vec2f = (frag_xy - 0.5 * u.res.xy) / u.res.y;

    
    var ro: vec3f = vec3f(0.36, 1.06, 2.26);
    var ta: vec3f = vec3f(0.02, 0.30, 0.04);
    var fl: f32 = 1.85;

    if (u.cam_mode == 1) {
        ro = vec3f(0.22, 0.66, 1.02);
        ta = vec3f(0.08, 0.34, 0.14);
        fl = 2.62;
    }

    var ww: vec3f = normalize(ta - ro);
    var uu: vec3f = normalize(cross(ww, vec3f(0.0, 1.0, 0.0)));
    var vv: vec3f = cross(uu, ww);
    var rd: vec3f = normalize(uv.x * uu + uv.y * vv + fl * ww);

    
    var t: f32 = 0.0;
    var hit: bool = false;
    var haloAccum: f32 = 0.0;
    var bioScale: f32 = select(1.0, 0.0, (u.light_mode == 1));
    var spread: f32 = clamp(u.open, 0.0, 1.0);

    for (var i: i32 = 0; i < 128; i = i + 1) {
        var p: vec3f = ro + rd * t;
        var d: f32 = mapScene(p);

        
        if (bioScale > 0.5 && t > 0.25 && t < 4.5) {
            var dRh: f32 = mapRhizomorphs(p).x;
            var aura: f32 = exp(-max(dRh, 0.0) * mix(16.0, 10.5, spread));
            haloAccum += aura * min(d, 0.08) * 0.16;
        }

        if (d < 0.0008) {
            hit = true;
            break;
        }
        t += d * 0.92;
        if (t > MAX_DIST) { break; }
    }

    var col: vec3f = studioEnv(rd);

    if (hit) {
        var p: vec3f = ro + rd * t;
        var N: vec3f = calcNormal(p);
        var V: vec3f = -rd;

        
        var dHero: f32 = mapHero(p);
        var isBench: bool = (p.y <= dHero + 0.001);

        var ao: f32 = calcAO(p, N);
        var lp: vec3f = toLogSpace(p);

        
        var albedo: vec3f = vec3f(0.08);
        var rough: f32 = 0.65;
        var F0: vec3f = vec3f(0.04);
        var sssAmt: f32 = 0.0;
        var sssCol: vec3f = vec3f(0.0);
        var emissive: vec3f = vec3f(0.0);
        var isRhizoMat: bool = false;
        var dRhizoAtP: f32 = mapRhizomorphs(p).x;

        if (isBench) {
            
            var benchGrain: f32 = fbm3(vec3f(p.xz * 7.5, 1.2));
            var microSpeck: f32 = noise3(vec3f(p.xz * 42.0, 3.7));
            var radialFalloff: f32 = smoothstep(3.8, 0.4, length(p.xz));

            if (u.light_mode == 1) {
                albedo = vec3f(mix(0.16, 0.23, benchGrain)) * mix(0.82, 1.0, radialFalloff);
                rough = mix(0.46, 0.64, microSpeck);
            } else {
                albedo = mix(vec3f(0.042, 0.046, 0.052), vec3f(0.068, 0.074, 0.082), benchGrain);
                albedo *= mix(0.75, 1.05, radialFalloff);
                rough = mix(0.36, 0.56, microSpeck);
            }
            F0 = vec3f(0.045);
        } else {
            var logInfo: vec2f = mapLogBody(p);
            var rhizoInfo: vec2f = mapRhizomorphs(p);
            isRhizoMat = (rhizoInfo.x <= logInfo.x + 0.0012);

            if (isRhizoMat) {
                var fanTag: f32 = rhizoInfo.y;
                var fibreTex: f32 = ridgedFbm3(lp * 32.0);
                var cottonTex: f32 = fbm3(lp * 22.0 + vec3f(4.2));

                if (u.light_mode == 1) {
                    
                    albedo = vec3f(mix(0.56, 0.72, fanTag * 0.5 + fibreTex * 0.35));
                    rough = mix(0.42, 0.74, fanTag);
                    F0 = vec3f(0.04);
                } else {
                    
                    var cordBase: vec3f = mix(vec3f(0.24, 0.34, 0.30), vec3f(0.42, 0.56, 0.48), fibreTex);
                    var fanBase: vec3f = mix(vec3f(0.36, 0.48, 0.44), vec3f(0.58, 0.70, 0.64), cottonTex);
                    albedo = mix(cordBase, fanBase, fanTag);
                    rough = mix(0.38, 0.78, fanTag);
                    F0 = vec3f(0.042);
                    sssAmt = mix(0.55, 0.92, fanTag);
                    sssCol = vec3f(0.22, 0.95, 0.64);

                    
                    var breath: f32 = bioBreath(lp);
                    var nodeGlow: f32 = smoothstep(0.25, 0.95, fibreTex);
                    var fanLace: f32 = smoothstep(0.18, 0.85, cottonTex);
                    var intensity: f32 = mix(1.05 + 0.55 * nodeGlow, 0.65 + 0.75 * fanLace, fanTag);
                    intensity *= breath * mix(0.62, 1.35, spread);
                    if (u.light_mode == 2) { intensity *= 0.72; }
                    if (u.light_mode == 3) { intensity *= 0.88; }

                    emissive = foxfireColor(nodeGlow, fanTag) * intensity;
                }
            } else {
                
                var woodTag: f32 = logInfo.y;
                var grain: f32 = ridgedFbm3(vec3f(lp.x * 4.5, lp.y * 22.0, lp.z * 22.0));
                var fineFibre: f32 = noise3(vec3f(lp.x * 16.0, lp.y * 46.0, lp.z * 46.0));
                var decayPatch: f32 = fbm3(lp * 5.2 + vec3f(3.1, 1.4, 7.2));
                var dampness: f32 = smoothstep(0.38, 0.76, decayPatch);

                
                var webNoise: f32 = ridgedFbm3(lp * 18.0 + vec3f(0.0, 2.3, 1.1));
                var spreadRadius: f32 = mix(0.06, 0.22, spread);
                var nearCord: f32 = exp(-max(dRhizoAtP, 0.0) / spreadRadius);
                var microWeb: f32 = smoothstep(0.54 - 0.16 * spread, 0.86, webNoise) * nearCord;

                if (u.light_mode == 1) {
                    
                    var barkLum: f32 = mix(0.14, 0.24, grain * 0.7 + fineFibre * 0.3);
                    var woodLum: f32 = mix(0.28, 0.44, grain * 0.65 + fineFibre * 0.35);
                    albedo = vec3f(mix(barkLum, woodLum, woodTag));
                    rough = mix(0.76, 0.62, woodTag) - 0.12 * dampness;
                    F0 = vec3f(0.038);
                } else {
                    
                    var barkDark: vec3f = vec3f(0.048, 0.038, 0.032);
                    var barkMid: vec3f = vec3f(0.115, 0.088, 0.068);
                    var barkMoss: vec3f = vec3f(0.062, 0.082, 0.056);
                    var barkCol: vec3f = mix(barkDark, barkMid, grain * 0.75 + fineFibre * 0.25);
                    barkCol = mix(barkCol, barkMoss, smoothstep(0.52, 0.82, decayPatch) * 0.45);

                    var heartDark: vec3f = vec3f(0.072, 0.052, 0.038);
                    var heartWarm: vec3f = vec3f(0.185, 0.132, 0.088);
                    var heartRot: vec3f = vec3f(0.095, 0.076, 0.058);
                    var woodCol: vec3f = mix(heartDark, heartWarm, grain * 0.7 + fineFibre * 0.3);
                    woodCol = mix(woodCol, heartRot, dampness * 0.55);

                    albedo = mix(barkCol, woodCol, woodTag);
                    
                    albedo = mix(albedo, vec3f(0.26, 0.36, 0.31), microWeb * 0.45);

                    rough = mix(0.80, 0.64, woodTag) - 0.18 * dampness;
                    rough = clamp(rough, 0.34, 0.88);
                    F0 = vec3f(0.042);

                    
                    var breath: f32 = bioBreath(lp);
                    emissive = foxfireColor(0.3, 0.5) * microWeb * breath * mix(0.14, 0.52, spread);
                    if (u.light_mode == 2) { emissive *= 0.65; }
                }
            }
        }

        
        var keyDir: vec3f; var fillDir: vec3f; var rimDir: vec3f;
        var keyCol: vec3f; var fillCol: vec3f; var rimCol: vec3f;
        var shadowSoft: f32 = 10.0;

        if (u.light_mode == 1) {
            
            keyDir  = normalize(vec3f(-0.62, 0.72, 0.52));
            fillDir = normalize(vec3f(0.75, 0.48, 0.55));
            rimDir  = normalize(vec3f(0.28, 0.62, -0.78));
            keyCol  = vec3f(2.45);
            fillCol = vec3f(0.78);
            rimCol  = vec3f(1.15);
            shadowSoft = 10.0;
        } else if (u.light_mode == 2) {
            
            keyDir  = normalize(vec3f(-0.90, 0.26, 0.34));
            fillDir = normalize(vec3f(0.70, 0.45, 0.55));
            rimDir  = normalize(vec3f(0.42, 0.52, -0.75));
            keyCol  = vec3f(2.65, 2.45, 2.20);
            fillCol = vec3f(0.32, 0.38, 0.46);
            rimCol  = vec3f(0.85, 0.98, 1.12);
            shadowSoft = 16.0;
        } else if (u.light_mode == 3) {
            
            keyDir  = normalize(vec3f(-0.24, 0.48, -0.84));
            fillDir = normalize(vec3f(0.55, 0.55, 0.62));
            rimDir  = normalize(vec3f(0.72, 0.42, -0.55));
            keyCol  = vec3f(2.90, 3.15, 3.45);
            fillCol = vec3f(0.38, 0.44, 0.54);
            rimCol  = vec3f(1.45, 1.65, 1.85);
            shadowSoft = 12.0;
        } else {
            
            keyDir  = normalize(vec3f(-0.56, 0.76, 0.42));
            fillDir = normalize(vec3f(0.74, 0.42, 0.52));
            rimDir  = normalize(vec3f(0.34, 0.58, -0.74));
            keyCol  = vec3f(1.55, 1.66, 1.84);
            fillCol = vec3f(0.32, 0.38, 0.48);
            rimCol  = vec3f(1.18, 1.32, 1.50);
            shadowSoft = 10.0;
        }

        
        var shKey: f32 = calcSoftShadow(p + N * 0.014, keyDir, 5.5, shadowSoft);
        var shRim: f32 = calcSoftShadow(p + N * 0.014, rimDir, 4.5, 8.0);

        var Lo: vec3f = vec3f(0.0);
        Lo += evalDirectLight(N, V, keyDir, keyCol * shKey, albedo, rough, F0, sssAmt, sssCol);
        Lo += evalDirectLight(N, V, fillDir, fillCol * ao, albedo, rough, F0, sssAmt * 0.4, sssCol);
        Lo += evalDirectLight(N, V, rimDir, rimCol * mix(0.25, 1.0, shRim), albedo, rough, F0, sssAmt * 0.8, sssCol);

        
        if (u.light_mode != 1) {
            var breath: f32 = bioBreath(lp);
            var spreadBoost: f32 = mix(0.72, 1.85, spread);
            var bioCol: vec3f = vec3f(0.14, 0.98, 0.62) * breath * spreadBoost;
            if (u.light_mode == 2) { bioCol *= 0.72; }

            
            var Lrhizo: vec3f = calcRhizoDir(p);
            var dSafe: f32 = max(dRhizoAtP, 0.008);
            var atten: f32 = 1.0 / (1.0 + dSafe * dSafe * mix(46.0, 22.0, spread));
            var wrapN: f32 = max(0.12, (dot(N, Lrhizo) + 0.45) / 1.45);
            var Hbio: vec3f = normalize(V + Lrhizo);
            var specBio: f32 = pow(max(dot(N, Hbio), 0.0), mix(18.0, 6.0, rough)) * (1.0 - rough * 0.7) * 0.35;

            Lo += bioCol * atten * (albedo * wrapN * 1.45 + vec3f(specBio)) * mix(0.45, 1.0, ao);

            
            var proxyA: vec3f = vec3f(0.05, 0.34, 0.19);
            var toA: vec3f = proxyA - lp;
            var distA: f32 = length(toA);
            var dirA: vec3f = toA / max(distA, 0.001);
            var attA: f32 = 1.0 / (1.0 + distA * distA * 7.5);
            Lo += bioCol * 0.42 * attA * albedo * max(0.15, dot(N, dirA)) * ao;

            var proxyB: vec3f = vec3f(0.34, 0.18, 0.45);
            var toB: vec3f = proxyB - lp;
            var distB: f32 = length(toB);
            var dirB: vec3f = toB / max(distB, 0.001);
            var attB: f32 = 1.0 / (1.0 + distB * distB * 10.0);
            Lo += bioCol * 0.32 * attB * albedo * max(0.15, dot(N, dirB)) * ao;
        }

        
        var R: vec3f = reflect(-V, N);
        var envDiff: vec3f = studioEnv(N);
        var envSpec: vec3f = studioEnv(R);
        var Fenv: vec3f = F_Schlick(max(dot(N, V), 0.0), F0);
        var specMask: f32 = (1.0 - rough * 0.78);

        var ambient: vec3f = (1.0 - Fenv) * albedo * envDiff * ao * 0.85
                     + Fenv * envSpec * specMask * ao * 0.65;

        col = ambient + Lo + emissive;

        
        if (isBench) {
            var fog: f32 = smoothstep(3.2, 11.5, t);
            col = mix(col, studioEnv(rd), fog);
        }
    }

    
    if (u.light_mode != 1) {
        var haloScale: f32 = mix(0.32, 0.72, spread);
        if (u.light_mode == 2) { haloScale *= 0.6; }
        var haloCol: vec3f = vec3f(0.09, 0.92, 0.62) * min(haloAccum, 0.55) * haloScale;
        col += haloCol;
    }

    
    if (u.light_mode == 1) {
        var luma: f32 = dot(col, vec3f(0.2126, 0.7152, 0.0722));
        col = vec3f(luma);
    }

    
    var exposure: f32 = select(1.12, 1.05, (u.light_mode == 1));
    col = acesToneMap(col * exposure);

    
    var vig: f32 = 1.0 - 0.22 * dot(uv, uv);
    col *= clamp(vig, 0.76, 1.0);

    
    col = pow(max(col, vec3f(0.0)), vec3f(1.0 / 2.2));
    col = clamp(col, vec3f(0.045), vec3f(0.96));

    return vec4f(col, 1.0);
}
