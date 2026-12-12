// Ported from vfx_animated/lib/08_spiraling_water_dragon_vortex.glsl
// Mechanical GLSL ES 3.00 -> WGSL port; loop counts and constants preserved.

struct Uniforms {
    res: vec2f,        // offset 0
    time: f32,         // offset 8
    open: f32,         // offset 12
    light_mode: i32,   // offset 16
    cam_mode: i32,     // offset 20
    _pad0: i32,
    _pad1: i32,
};
@group(0) @binding(0) var<uniform> _uniforms: Uniforms;

fn glslMod2(a: vec2f, b: vec2f) -> vec2f { return a - b*floor(a/b); }
fn glslMod3(a: vec3f, b: vec3f) -> vec3f { return a - b*floor(a/b); }
fn glslModS(a: f32, b: f32) -> f32 { return a - b*floor(a/b); }
fn refract3(I: vec3f, N: vec3f, eta: f32) -> vec3f {
    let d = dot(N, I);
    let k = 1.0 - eta*eta*(1.0 - d*d);
    return select(vec3f(0.0), eta*I - (eta*d + sqrt(max(k, 0.0)))*N, k >= 0.0);
}

struct Res_perturbLiquidNormal {
    ret: vec3f,
    scaleEdge: f32,
};

const PI: f32 = 3.14159265359;

const TAU: f32 = 6.28318530718;

const LOOP_DUR: f32 = 3.0;

fn sq(_arg_x: f32) -> f32 {
    var x: f32 = _arg_x;
return (x * x);
}

fn hash12(_arg_p: vec2f) -> f32 {
    var p: vec2f = _arg_p;
    var p3: vec3f = fract((vec3f(p.xyx) * 0.1031));
p3 += dot(p3, (p3.yzx + 33.33));
return fract(((p3.x + p3.y) * p3.z));
}

fn hash13(_arg_p3: vec3f) -> f32 {
    var p3: vec3f = _arg_p3;
p3 = fract((p3 * 0.1031));
p3 += dot(p3, (p3.zyx + 31.32));
return fract(((p3.x + p3.y) * p3.z));
}

fn vnoise2(_arg_p: vec2f) -> f32 {
    var p: vec2f = _arg_p;
    var i: vec2f = floor(p);
    var f: vec2f = fract(p);
f = ((f * f) * (3.0 - (2.0 * f)));
    var a: f32 = hash12(i);
    var b: f32 = hash12((i + vec2f(1.0, 0.0)));
    var c: f32 = hash12((i + vec2f(0.0, 1.0)));
    var d: f32 = hash12((i + vec2f(1.0, 1.0)));
return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

fn vnoise3(_arg_p: vec3f) -> f32 {
    var p: vec3f = _arg_p;
    var i: vec3f = floor(p);
    var f: vec3f = fract(p);
f = ((f * f) * (3.0 - (2.0 * f)));
    var n000: f32 = hash13((i + vec3f(0.0, 0.0, 0.0)));
    var n100: f32 = hash13((i + vec3f(1.0, 0.0, 0.0)));
    var n010: f32 = hash13((i + vec3f(0.0, 1.0, 0.0)));
    var n110: f32 = hash13((i + vec3f(1.0, 1.0, 0.0)));
    var n001: f32 = hash13((i + vec3f(0.0, 0.0, 1.0)));
    var n101: f32 = hash13((i + vec3f(1.0, 0.0, 1.0)));
    var n011: f32 = hash13((i + vec3f(0.0, 1.0, 1.0)));
    var n111: f32 = hash13((i + vec3f(1.0, 1.0, 1.0)));
    var nx00: f32 = mix(n000, n100, f.x);
    var nx10: f32 = mix(n010, n110, f.x);
    var nx01: f32 = mix(n001, n101, f.x);
    var nx11: f32 = mix(n011, n111, f.x);
return mix(mix(nx00, nx10, f.y), mix(nx01, nx11, f.y), f.z);
}

fn fbm2(_arg_p: vec2f) -> f32 {
    var p: vec2f = _arg_p;
    var v: f32 = 0.0;
    var a: f32 = 0.5;
    var rot: mat2x2f = mat2x2f(0.8, 0.6, (-0.6), 0.8);
for (var i: i32 = 0; (i < 4); i++) {
    v += (a * vnoise2(p));
    p = (((rot * p) * 2.03) + vec2f(11.3, 27.9));
    a *= 0.5;
}
return v;
}

fn fbm3(_arg_p: vec3f) -> f32 {
    var p: vec3f = _arg_p;
    var v: f32 = 0.0;
    var a: f32 = 0.5;
for (var i: i32 = 0; (i < 3); i++) {
    v += (a * vnoise3(p));
    p = ((p * 2.05) + vec3f(17.1, 31.7, 13.3));
    a *= 0.5;
}
return v;
}

fn fluidTurbulence(_arg_sMat: f32, _arg_phi: f32, _arg_y: f32) -> f32 {
    var sMat: f32 = _arg_sMat;
    var phi: f32 = _arg_phi;
    var y: f32 = _arg_y;
    var a1: f32 = (TAU * sMat);
    var a2: f32 = phi;
    var n: f32 = 0.0;
n += (0.45 * sin((((a1 * 3.0) + (a2 * 2.0)) + sin(((a1 * 2.0) - a2)))));
n += (0.30 * cos((((a1 * 5.0) - (a2 * 3.0)) + cos(((a1 * 4.0) + (a2 * 2.0))))));
n += (0.16 * sin((((a1 * 9.0) + (a2 * 4.0)) + (y * 1.8))));
n += (0.09 * cos((((a1 * 13.0) - (a2 * 5.0)) - (y * 2.4))));
return n;
}

fn smin(_arg_a: f32, _arg_b: f32, _arg_k: f32) -> f32 {
    var a: f32 = _arg_a;
    var b: f32 = _arg_b;
    var k: f32 = _arg_k;
    var h: f32 = clamp((0.5 + ((0.5 * (b - a)) / k)), 0.0, 1.0);
return (mix(b, a, h) - ((k * h) * (1.0 - h)));
}

fn smax(_arg_a: f32, _arg_b: f32, _arg_k: f32) -> f32 {
    var a: f32 = _arg_a;
    var b: f32 = _arg_b;
    var k: f32 = _arg_k;
return (-smin((-a), (-b), k));
}

fn sdCapsule(_arg_p: vec3f, _arg_a: vec3f, _arg_b: vec3f, _arg_r: f32) -> f32 {
    var p: vec3f = _arg_p;
    var a: vec3f = _arg_a;
    var b: vec3f = _arg_b;
    var r: f32 = _arg_r;
    var pa: vec3f = (p - a);
    var ba: vec3f = (b - a);
    var h: f32 = clamp((dot(pa, ba) / max(dot(ba, ba), 1e-6)), 0.0, 1.0);
return (length((pa - (ba * h))) - r);
}

fn getPhase() -> f32 {
return fract((_uniforms.time / LOOP_DUR));
}

fn helixRadius(_arg_y: f32) -> f32 {
    var y: f32 = _arg_y;
    var h: f32 = clamp((y / 4.4), 0.0, 1.0);
return ((0.20 + (1.68 * pow(max(h, 1e-6), 1.18))) + (0.14 * sin(((h * TAU) * 0.85))));
}

fn helixTubeR(_arg_y: f32) -> f32 {
    var y: f32 = _arg_y;
    var h: f32 = clamp((y / 4.4), 0.0, 1.0);
    var base: f32 = mix(0.18, 0.36, smoothstep(0.0, 0.50, h));
    var topTaper: f32 = (1.0 - (0.38 * smoothstep(0.68, 1.05, h)));
return (base * topTaper);
}

fn waterDragonScales(_arg_sMat: f32, _arg_phi: f32) -> vec2f {
    var sMat: f32 = _arg_sMat;
    var phi: f32 = _arg_phi;
    var uv: vec2f = vec2f((sMat * 18.0), ((phi / TAU) * 7.0));
    var f1: vec2f = (fract(uv) - 0.5);
    var f2: vec2f = (fract((uv + 0.5)) - 0.5);
    var d1: f32 = (length((f1 * vec2f(1.0, 1.3))) + (0.08 * abs(f1.x)));
    var d2: f32 = (length((f2 * vec2f(1.0, 1.3))) + (0.08 * abs(f2.x)));
    var u1: bool = (d1 < d2);
    var d: f32 = select(d2, d1, u1);
    var f: vec2f = select(f2, f1, u1);
    var dome: f32 = smoothstep(0.54, 0.16, d);
    var edge: f32 = (smoothstep(0.52, 0.42, d) * smoothstep(0.30, 0.44, d));
    var overlap: f32 = clamp((0.5 - (f.x * 0.55)), 0.0, 1.0);
return vec2f((dome * (0.65 + (0.35 * overlap))), edge);
}

fn liquidCaustics(_arg_uv: vec2f, _arg_phase: f32) -> f32 {
    var uv: vec2f = _arg_uv;
    var phase: f32 = _arg_phase;
    var t: f32 = (TAU * phase);
    var w: vec2f = (uv + (0.35 * vec2f(sin(((uv.y * 2.2) + t)), cos(((uv.x * 2.1) - t)))));
    var c1: f32 = abs(sin(((w.x * 2.8) + cos(((w.y * 2.5) + t)))));
    var c2: f32 = abs(cos(((w.y * 3.1) - sin(((w.x * 2.6) - t)))));
    var web: f32 = (1.0 - min(c1, c2));
return pow(max(web, 1e-6), 4.0);
}

struct HitInfo {
    d: f32,
    matId: f32,
    sMat: f32,
    phi: f32,
    foam: f32,
    scaleZone: f32,
};

fn sdWaterDragonVortex(_arg_p: vec3f, _arg_phase: f32) -> HitInfo {
    var p: vec3f = _arg_p;
    var phase: f32 = _arg_phase;
    var res: HitInfo;
res.d = 1e5;
res.matId = 1.0;
res.sMat = 0.0;
res.phi = 0.0;
res.foam = 0.0;
res.scaleZone = 0.0;
    var r: f32 = length(p.xz);
    var ang: f32 = atan2(p.z, (p.x + 1e-6));
    let pitch: f32 = 1.72;
    var turn: f32 = ((p.y / pitch) - ((ang / TAU) + phase));
    var kBase: f32 = floor((turn + 0.5));
    var kAlt: f32 = (kBase + select((-1.0), 1.0, (turn > kBase)));
    var bestD: f32 = 1e5;
    var bestS: f32 = 0.0;
    var bestPhi: f32 = 0.0;
    var bestFoam: f32 = 0.0;
    var bestZone: f32 = 0.0;
for (var i: i32 = 0; (i < 2); i++) {
        var k: f32 = select(kAlt, kBase, (i == 0));
        var sMat: f32 = (k + (ang / TAU));
        var yk: f32 = ((sMat + phase) * pitch);
        var yClamped: f32 = clamp(yk, 0.04, 4.85);
        var endCap: f32 = abs((yk - yClamped));
        var Rk: f32 = helixRadius(yClamped);
        var tubeR: f32 = helixTubeR(yClamped);
        var surge: f32 = ((0.14 * sin(((TAU * 2.0) * sMat))) + (0.07 * cos((((TAU * 3.0) * sMat) + 1.1))));
    Rk += (surge * smoothstep(0.25, 1.1, yClamped));
    tubeR *= (0.86 + (0.22 * sin((((TAU * 3.0) * sMat) + 0.5))));
        var slope: f32 = (pitch / (TAU * max(Rk, 0.22)));
        var invCos: f32 = inverseSqrt((1.0 + (slope * slope)));
        var q: vec2f = vec2f((r - Rk), ((p.y - yClamped) * invCos));
        var phi: f32 = atan2(q.y, (q.x + 1e-6));
        var turb: f32 = fluidTurbulence(sMat, phi, yClamped);
        var outerFin: f32 = smoothstep(0.05, 0.88, cos((phi - 0.35)));
        var finBillow: f32 = (0.5 + (0.5 * sin(((((TAU * 5.0) * sMat) + (phi * 1.5)) + (turb * 1.2)))));
        var sheetExt: f32 = ((((tubeR * 0.62) * outerFin) * (0.35 + (0.65 * finBillow))) * smoothstep(0.30, 1.35, yClamped));
        var qRib: vec2f = vec2f((q.x * 0.85), (q.y * 1.22));
        var dBody: f32 = ((length(qRib) - (tubeR + sheetExt)) / 1.22);
    dBody -= ((0.028 * turb) * smoothstep(0.18, 0.9, yClamped));
    dBody = ((sqrt((sq(max(dBody, 0.0)) + sq(endCap))) + min(dBody, 0.0)) * 0.62);
        var sTend: f32 = (sMat + 0.24);
        var tendBreak: f32 = smoothstep((-0.20), 0.70, sin((((TAU * 3.0) * sTend) + 0.8)));
        var Rtend: f32 = ((Rk + (tubeR * 1.48)) + (0.22 * sin(((TAU * 2.0) * sTend))));
        var yTend: f32 = (yClamped + (0.22 * cos(((TAU * 3.0) * sTend))));
        var tendR: f32 = ((0.014 + (0.048 * tendBreak)) * smoothstep(0.45, 1.4, yClamped));
        var qt: vec2f = vec2f((r - Rtend), ((p.y - yTend) * invCos));
        var dTend: f32 = (length(qt) - tendR);
    dTend = (sqrt((sq(max(dTend, 0.0)) + sq(endCap))) + min(dTend, 0.0));
        var sTend2: f32 = (sMat - 0.38);
        var Rtend2: f32 = ((Rk + (tubeR * 1.18)) + (0.16 * cos(((TAU * 4.0) * sTend2))));
        var yTend2: f32 = (yClamped - (0.18 * sin(((TAU * 2.0) * sTend2))));
        var tendR2: f32 = ((0.010 + (0.028 * (0.5 + (0.5 * cos(((TAU * 5.0) * sTend2)))))) * smoothstep(0.7, 1.8, yClamped));
        var dTend2: f32 = (length(vec2f((r - Rtend2), ((p.y - yTend2) * invCos))) - tendR2);
    dTend2 = (sqrt((sq(max(dTend2, 0.0)) + sq(endCap))) + min(dTend2, 0.0));
        var dComb: f32 = smin(dBody, dTend, 0.09);
    dComb = smin(dComb, dTend2, 0.06);
        var foam: f32 = ((outerFin * smoothstep(0.42, 0.95, (finBillow + (0.25 * turb)))) * 0.85);
    if ((dTend < (dBody + 0.04))) {
        foam = max(foam, (0.72 * tendBreak));
    }
    if ((dTend2 < (dBody + 0.03))) {
        foam = max(foam, 0.65);
    }
        var scaleZone: f32 = (smoothstep(0.55, 1.45, yClamped) * smoothstep(4.55, 3.60, yClamped));
    scaleZone *= smoothstep((-0.3), 0.75, cos((phi + 0.65)));
    if ((dComb < bestD)) {
        bestD = dComb;
        bestS = sMat;
        bestPhi = phi;
        bestFoam = clamp(foam, 0.0, 1.0);
        bestZone = scaleZone;
    }
}
res.d = bestD;
res.sMat = bestS;
res.phi = bestPhi;
res.foam = bestFoam;
res.scaleZone = bestZone;
return res;
}

fn sdMaelstromWaves(_arg_p: vec3f, _arg_phase: f32) -> HitInfo {
    var p: vec3f = _arg_p;
    var phase: f32 = _arg_phase;
    var res: HitInfo;
res.d = 1e5;
res.matId = 2.0;
res.sMat = 0.0;
res.phi = 0.0;
res.foam = 0.0;
res.scaleZone = 0.0;
if ((p.y > 1.55)) {
    return res;
}
    var r: f32 = length(p.xz);
    var ang: f32 = atan2(p.z, (p.x + 1e-6));
    var t: f32 = (TAU * phase);
    var swirl: f32 = (((ang * 4.0) - (r * 3.4)) - t);
    var spiralRidge: f32 = pow(max((0.5 + (0.5 * sin(swirl))), 1e-6), 2.2);
    var radialFade: f32 = (exp((-sq(((r - 0.85) * 0.72)))) * smoothstep(2.65, 1.15, r));
    var eyeSurge: f32 = (0.24 * exp((((-r) * r) * 1.4)));
    var waveFloorH: f32 = ((eyeSurge + ((0.04 + (0.18 * spiralRidge)) * radialFade)) - 0.035);
    var dSwirl: f32 = (p.y - waveFloorH);
dSwirl = max(dSwirl, (r - ((2.48 + (0.28 * sin(((ang * 5.0) - t)))) + (0.14 * cos(((ang * 9.0) + t))))));
    var dAngR: f32 = atan2(sin((ang - 0.12)), cos((ang - 0.12)));
    var envR: f32 = exp((-sq((dAngR * 1.45))));
    var crestR: f32 = (((0.98 + (0.14 * sin(((ang * 6.0) - t)))) + (0.08 * cos(((ang * 13.0) + (t * 2.0))))) * envR);
    var yNormR: f32 = clamp((p.y / max(crestR, 0.12)), 0.0, 1.0);
    var archR: f32 = (((1.72 + ((0.42 * yNormR) * yNormR)) - (0.18 * sin((yNormR * PI)))) + (0.08 * sin(((ang * 7.0) - t))));
    var thickR: f32 = (mix(0.24, 0.045, yNormR) * smoothstep(0.08, 0.45, envR));
    var ragR: f32 = ((0.065 * sin(((ang * 14.0) - (t * 2.0)))) + (0.04 * cos((((ang * 23.0) + t) + (p.y * 5.0)))));
    var dWaveR: f32 = (length(vec2f((r - archR), max(0.0, (p.y - (crestR + (ragR * envR)))))) - max(thickR, 0.012));
    var dBarrelR: f32 = (-(length(vec2f((r - (archR - 0.22)), (p.y - (0.34 * envR)))) - (0.28 * envR)));
dWaveR = smax(dWaveR, dBarrelR, 0.06);
dWaveR = max(dWaveR, (abs(dAngR) - 1.35));
    var dAngL: f32 = atan2(sin((ang - 2.82)), cos((ang - 2.82)));
    var envL: f32 = exp((-sq((dAngL * 1.55))));
    var crestL: f32 = (((0.76 + (0.12 * sin(((ang * 5.0) - t)))) + (0.06 * cos(((ang * 11.0) + t)))) * envL);
    var yNormL: f32 = clamp((p.y / max(crestL, 0.12)), 0.0, 1.0);
    var archL: f32 = ((1.65 + ((0.38 * yNormL) * yNormL)) + (0.07 * sin(((ang * 6.0) - t))));
    var thickL: f32 = (mix(0.20, 0.042, yNormL) * smoothstep(0.08, 0.45, envL));
    var ragL: f32 = ((0.055 * sin(((ang * 12.0) - (t * 2.0)))) + (0.035 * cos(((ang * 19.0) - t))));
    var dWaveL: f32 = (length(vec2f((r - archL), max(0.0, (p.y - (crestL + (ragL * envL)))))) - max(thickL, 0.012));
dWaveL = max(dWaveL, (abs(dAngL) - 1.25));
    var arcAng: f32 = atan2(sin((ang - 2.55)), cos((ang - 2.55)));
    var arcT: f32 = clamp(((arcAng + 0.92) / 1.84), 0.0, 1.0);
    var arcR: f32 = (mix(1.38, 2.72, arcT) + (0.06 * sin(((arcT * TAU) - t))));
    var arcY: f32 = ((0.06 + (0.96 * pow(max(arcT, 1e-6), 1.55))) + (0.04 * sin((((arcT * PI) * 3.0) - t))));
    var arcRad: f32 = ((mix(0.095, 0.022, arcT) * smoothstep(0.0, 0.08, arcT)) * smoothstep(1.0, 0.88, arcT));
    var dArc: f32 = (length(vec2f((r - arcR), (p.y - arcY))) - max(arcRad, 0.008));
dArc = max(dArc, (abs(arcAng) - 0.94));
    var dAngB: f32 = atan2(sin((ang + 1.55)), cos((ang + 1.55)));
    var envB: f32 = exp((-sq((dAngB * 1.8))));
    var crestB: f32 = (0.58 * envB);
    var yNormB: f32 = clamp((p.y / max(crestB, 0.12)), 0.0, 1.0);
    var dWaveB: f32 = (length(vec2f((r - (1.68 + (0.25 * yNormB))), max(0.0, (p.y - crestB)))) - (mix(0.18, 0.04, yNormB) * envB));
dWaveB = max(dWaveB, (abs(dAngB) - 1.1));
    var d: f32 = smin(dSwirl, dWaveR, 0.14);
d = smin(d, dWaveL, 0.14);
d = smin(d, dWaveB, 0.14);
d = smin(d, dArc, 0.09);
    var crestFoamR: f32 = (smoothstep(0.58, 0.92, yNormR) * smoothstep(0.25, 0.72, envR));
    var crestFoamL: f32 = (smoothstep(0.60, 0.94, yNormL) * smoothstep(0.25, 0.72, envL));
    var swirlFoam: f32 = ((pow(max(sin(swirl), 1e-6), 10.0) * smoothstep(2.3, 0.35, r)) * 0.65);
    var arcFoam: f32 = ((smoothstep(0.62, 0.95, arcT) * 0.55) * step(dArc, (dSwirl + 0.05)));
res.d = d;
res.sMat = (swirl / TAU);
res.phi = (max(yNormR, yNormL) * PI);
res.foam = clamp(max(max(crestFoamR, crestFoamL), max(swirlFoam, arcFoam)), 0.0, 1.0);
return res;
}

fn sdSprayAndShards(_arg_p: vec3f, _arg_phase: f32) -> HitInfo {
    var p: vec3f = _arg_p;
    var phase: f32 = _arg_phase;
    var res: HitInfo;
res.d = 1e5;
res.matId = 3.0;
res.sMat = 0.0;
res.phi = 0.0;
res.foam = 0.0;
res.scaleZone = 0.0;
if (((p.y < 0.30) || (p.y > 4.75))) {
    return res;
}
    var r: f32 = length(p.xz);
    var R_ref: f32 = helixRadius(p.y);
if ((abs((r - (R_ref + 0.52))) > 1.35)) {
    return res;
}
    var t: f32 = (TAU * phase);
    let nSec: f32 = 11.0;
    let tierH: f32 = 0.88;
    var ang: f32 = atan2(p.z, (p.x + 1e-6));
    var angShift: f32 = (ang - ((TAU / nSec) * phase));
    var secId: f32 = floor(((angShift + PI) / (TAU / nSec)));
    var secWrap: f32 = glslModS(secId, nSec);
    var secCenterAng: f32 = ((((secId + 0.5) * (TAU / nSec)) - PI) + ((TAU / nSec) * phase));
    var tierId: f32 = floor(((p.y - 0.35) / tierH));
    var h1: f32 = hash12(vec2f(secWrap, tierId));
    var h2: f32 = hash12(vec2f((secWrap + 17.3), (tierId + 5.9)));
    var h3: f32 = hash12(vec2f((secWrap + 31.1), (tierId + 13.7)));
if ((h3 > 0.30)) {
        var dAng: f32 = ((secCenterAng + ((h1 - 0.5) * 0.36)) + (0.07 * sin((t + (h2 * TAU)))));
        var dY: f32 = (((0.35 + ((tierId + 0.5) * tierH)) + ((h2 - 0.5) * 0.44)) + (0.09 * cos((t + (h1 * TAU)))));
        var dR: f32 = ((helixRadius(clamp(dY, 0.25, 4.5)) + 0.34) + (0.42 * h1));
        var cPos: vec3f = vec3f((dR * cos(dAng)), dY, (dR * sin(dAng)));
        var tang: vec3f = normalize(vec3f((-sin(dAng)), 0.54, cos(dAng)));
        var halfLen: f32 = (0.006 + (0.022 * h2));
        var rad: f32 = (0.004 + (0.0075 * h3));
        var dStreak: f32 = sdCapsule(p, (cPos - (tang * halfLen)), (cPos + (tang * halfLen)), rad);
    if ((dStreak < res.d)) {
        res.d = dStreak;
        res.matId = 3.0;
    }
}
    var shardPos: array<vec3f, 4>;
shardPos[0] = vec3f((-2.15), 1.32, 0.78);
shardPos[1] = vec3f(2.35, 1.55, 0.58);
shardPos[2] = vec3f(1.92, 3.32, 0.28);
shardPos[3] = vec3f((-1.58), 3.62, 0.38);
for (var i: i32 = 0; (i < 4); i++) {
        var fi: f32 = f32(i);
        var sp: vec3f = shardPos[i];
    sp = vec3f((sp).x, ((sp).y) + ((0.11 * sin((t + (fi * 1.57))))), (sp).z);
    sp = vec3f(((sp).x) + ((0.08 * cos((t + (fi * 2.1))))), (sp).y, (sp).z);
        var q: vec3f = (p - sp);
    if ((dot(q, q) < 0.25)) {
            var ca: f32 = cos((t + (fi * 1.2)));
            var sa: f32 = sin((t + (fi * 1.2)));
        q = vec3f(((mat2x2f(ca, (-sa), sa, ca) * q.xz)).x, (q).y, ((mat2x2f(ca, (-sa), sa, ca) * q.xz)).y);
        q = vec3f(((mat2x2f(0.866, (-0.5), 0.5, 0.866) * q.xy)).x, ((mat2x2f(0.866, (-0.5), 0.5, 0.866) * q.xy)).y, (q).z);
        q = vec3f((q).x, ((q).y) * (0.66), (q).z);
            var sz: f32 = select(0.078, 0.11, (i < 2));
            var dShard: f32 = ((((abs(q.x) + abs(q.y)) + abs(q.z)) - sz) * 0.57735);
        if ((dShard < res.d)) {
            res.d = dShard;
            res.matId = 4.0;
        }
    }
}
return res;
}

fn mapScene(_arg_p: vec3f, _arg_phase: f32) -> HitInfo {
    var p: vec3f = _arg_p;
    var phase: f32 = _arg_phase;
    var hDragon: HitInfo = sdWaterDragonVortex(p, phase);
    var hWaves: HitInfo = sdMaelstromWaves(p, phase);
    var res: HitInfo = hDragon;
    var dBlend: f32 = smin(hDragon.d, hWaves.d, 0.18);
if ((hWaves.d < hDragon.d)) {
    res = hWaves;
    res.d = dBlend;
}
else {
    res.d = dBlend;
        var baseMix: f32 = smoothstep(0.65, 0.12, p.y);
    res.foam = max(res.foam, (hWaves.foam * baseMix));
}
    var hSpray: HitInfo = sdSprayAndShards(p, phase);
if ((hSpray.d < res.d)) {
    res = hSpray;
}
return res;
}

fn mapDist(_arg_p: vec3f, _arg_phase: f32) -> f32 {
    var p: vec3f = _arg_p;
    var phase: f32 = _arg_phase;
return mapScene(p, phase).d;
}

fn calcNormal(_arg_p: vec3f, _arg_phase: f32) -> vec3f {
    var p: vec3f = _arg_p;
    var phase: f32 = _arg_phase;
    let e: f32 = 0.0022;
    let k: vec2f = vec2f(1.0, (-1.0));
return normalize(((((k.xyy * mapDist((p + (k.xyy * e)), phase)) + (k.yyx * mapDist((p + (k.yyx * e)), phase))) + (k.yxy * mapDist((p + (k.yxy * e)), phase))) + (k.xxx * mapDist((p + (k.xxx * e)), phase))));
}

fn perturbLiquidNormal(_arg_p: vec3f, _arg_n: vec3f, _arg_h: HitInfo, _arg_phase: f32, _arg_scaleEdge: f32) -> Res_perturbLiquidNormal {
    var p: vec3f = _arg_p;
    var n: vec3f = _arg_n;
    var h: HitInfo = _arg_h;
    var phase: f32 = _arg_phase;
    var scaleEdge: f32 = _arg_scaleEdge;
scaleEdge = 0.0;
if (((h.matId != 1.0) && (h.matId != 2.0))) {
    return Res_perturbLiquidNormal(n, scaleEdge);
}
    var ang: f32 = atan2(p.z, (p.x + 1e-6));
    var tAzim: vec3f = normalize(vec3f((-sin(ang)), 0.38, cos(ang)));
    var T: vec3f = normalize((tAzim - (n * dot(tAzim, n))));
    var B: vec3f = normalize(cross(n, T));
if ((h.matId == 1.0)) {
        let epsS: f32 = 0.005;
        let epsP: f32 = 0.030;
        var r0: f32 = fluidTurbulence((h.sMat * 1.5), h.phi, p.y);
        var rS: f32 = fluidTurbulence(((h.sMat + epsS) * 1.5), h.phi, p.y);
        var rP: f32 = fluidTurbulence((h.sMat * 1.5), (h.phi + epsP), p.y);
        var sc0: vec2f = waterDragonScales(h.sMat, h.phi);
        var scS: vec2f = waterDragonScales((h.sMat + epsS), h.phi);
        var scP: vec2f = waterDragonScales(h.sMat, (h.phi + epsP));
    scaleEdge = (sc0.y * h.scaleZone);
        var dS: f32 = ((((rS - r0) / epsS) * 0.012) + ((((scS.x - sc0.x) / epsS) * 0.016) * h.scaleZone));
        var dP: f32 = ((((rP - r0) / epsP) * 0.014) + ((((scP.x - sc0.x) / epsP) * 0.014) * h.scaleZone));
    return Res_perturbLiquidNormal(normalize((n - ((T * dS) + ((B * dP) * 0.35)))), scaleEdge);
}
else {
        var t: f32 = (TAU * phase);
        var w1: f32 = ((sin((((p.x * 7.5) + (p.z * 5.5)) - t)) + (0.5 * cos((((p.x * 13.0) - (p.z * 9.0)) + (t * 2.0))))) * 0.055);
        var w2: f32 = ((cos((((p.z * 8.5) - (p.x * 6.0)) + t)) + (0.5 * sin((((p.z * 14.0) + (p.x * 11.0)) - (t * 2.0))))) * 0.055);
    return Res_perturbLiquidNormal(normalize(((n + (T * w1)) + (B * w2))), scaleEdge);
}
}

fn calcAO(_arg_p: vec3f, _arg_n: vec3f, _arg_phase: f32) -> f32 {
    var p: vec3f = _arg_p;
    var n: vec3f = _arg_n;
    var phase: f32 = _arg_phase;
    var occ: f32 = 0.0;
    var sca: f32 = 1.0;
for (var i: i32 = 0; (i < 4); i++) {
        var h: f32 = (0.06 + (0.16 * f32(i)));
        var d: f32 = mapDist((p + (n * h)), phase);
    occ += (max((h - d), 0.0) * sca);
    sca *= 0.62;
}
return clamp((1.0 - (1.10 * occ)), 0.25, 1.0);
}

fn intersectCylinderY(_arg_ro: vec3f, _arg_rd: vec3f, _arg_rad: f32, _arg_yMin: f32, _arg_yMax: f32) -> vec2f {
    var ro: vec3f = _arg_ro;
    var rd: vec3f = _arg_rd;
    var rad: f32 = _arg_rad;
    var yMin: f32 = _arg_yMin;
    var yMax: f32 = _arg_yMax;
    var a: f32 = dot(rd.xz, rd.xz);
    var b: f32 = (2.0 * dot(ro.xz, rd.xz));
    var c: f32 = (dot(ro.xz, ro.xz) - (rad * rad));
    var disc: f32 = ((b * b) - ((4.0 * a) * c));
if ((disc < 0.0)) {
    return vec2f(1e5, (-1e5));
}
    var sqd: f32 = sqrt(disc);
    var t0: f32 = (((-b) - sqd) / (2.0 * max(a, 1e-6)));
    var t1: f32 = (((-b) + sqd) / (2.0 * max(a, 1e-6)));
    var ty0: f32 = ((yMin - ro.y) / select(rd.y, 1e-5, (abs(rd.y) < 1e-5)));
    var ty1: f32 = ((yMax - ro.y) / select(rd.y, 1e-5, (abs(rd.y) < 1e-5)));
if ((ty0 > ty1)) {
        var tmp: f32 = ty0;
    ty0 = ty1;
    ty1 = tmp;
}
return vec2f(max(max(t0, ty0), 0.0), min(t1, ty1));
}

fn renderArenaBackdrop(_arg_rd: vec3f, _arg_phase: f32) -> vec3f {
    var rd: vec3f = _arg_rd;
    var phase: f32 = _arg_phase;
if ((_uniforms.light_mode == 1)) {
        var g: f32 = mix(0.018, 0.055, smoothstep((-0.15), 0.65, rd.y));
    return vec3f(g);
}
    var ang: f32 = atan2(rd.z, (rd.x + 1e-6));
    var elev: f32 = rd.y;
    var col: vec3f = mix(vec3f(0.0020, 0.0036, 0.0056), vec3f(0.0010, 0.0018, 0.0030), smoothstep(0.0, 0.65, elev));
    var barrier: f32 = (smoothstep((-0.01), 0.01, elev) * smoothstep(0.06, 0.03, elev));
col += (vec3f(0.0030, 0.0050, 0.0072) * barrier);
    var trimLine: f32 = exp((-sq(((elev - 0.044) * 145.0))));
col += (vec3f(0.028, 0.016, 0.005) * trimLine);
    var seatingBand: f32 = (smoothstep(0.055, 0.085, elev) * smoothstep(0.24, 0.18, elev));
    var rows: f32 = (0.5 + (0.5 * sin((elev * 175.0))));
col += ((vec3f(0.0014, 0.0025, 0.0040) * seatingBand) * (0.35 + (0.65 * rows)));
    var trussBand: f32 = (smoothstep(0.27, 0.29, elev) * smoothstep(0.39, 0.36, elev));
    var trussBars: f32 = smoothstep(0.78, 0.96, abs(sin(((ang * 24.0) + (elev * 42.0)))));
    var trussRails: f32 = (exp((-sq(((elev - 0.295) * 95.0)))) + exp((-sq(((elev - 0.375) * 95.0)))));
col += (vec3f(0.0055, 0.0085, 0.0125) * (((trussBand * trussBars) * 0.55) + (trussRails * 0.65)));
    var lampAng: f32 = fract(((ang / TAU) * 16.0));
    var lampSpot: f32 = (exp((-sq(((lampAng - 0.5) * 11.0)))) * exp((-sq(((elev - 0.335) * 52.0)))));
    var sideMask: f32 = smoothstep(0.28, 0.62, abs(rd.x));
col += ((vec3f(0.46, 0.64, 0.78) * lampSpot) * (0.14 + (0.86 * sideMask)));
    var sL: vec2f = normalize(vec2f((-0.76), 0.44));
    var sR: vec2f = normalize(vec2f(0.76, 0.44));
    var beamL: f32 = ((pow(max(1e-6, (1.0 - (abs((dot(rd.xy, vec2f(sL.y, (-sL.x))) + 0.14)) * 4.4))), 3.5) * smoothstep(0.40, 0.02, elev)) * smoothstep((-0.08), 0.35, (-rd.x)));
    var beamR: f32 = ((pow(max(1e-6, (1.0 - (abs((dot(rd.xy, vec2f(sR.y, (-sR.x))) - 0.14)) * 4.4))), 3.5) * smoothstep(0.40, 0.02, elev)) * smoothstep((-0.08), 0.35, rd.x));
col += (vec3f(0.009, 0.022, 0.030) * (beamL + beamR));
    var t: f32 = (TAU * phase);
for (var i: i32 = 0; (i < 6); i++) {
        var fi: f32 = f32(i);
        var a0: f32 = (((-2.55) + (fi * 0.46)) + select(0.0, 2.15, (i >= 3)));
        var e0: f32 = ((0.12 + (0.14 * fract((fi * 0.618)))) + (0.012 * sin((t + (fi * 1.7)))));
        var da: f32 = atan2(sin((ang - a0)), cos((ang - a0)));
        var dist2: f32 = ((da * da) + (sq((elev - e0)) * 1.6));
        var bokeh: f32 = exp(((-dist2) * 850.0));
        var bCol: vec3f = select(select(vec3f(0.08, 0.58, 0.78), vec3f(0.75, 0.44, 0.12), (i == 2)), vec3f(0.05, 0.74, 0.52), ((i == 1) || (i == 4)));
    col += ((bCol * bokeh) * 0.42);
}
return clamp(col, vec3f(0.0), vec3f(4.0));
}

fn renderArenaFloor(_arg_p: vec3f, _arg_rd: vec3f, _arg_phase: f32) -> vec3f {
    var p: vec3f = _arg_p;
    var rd: vec3f = _arg_rd;
    var phase: f32 = _arg_phase;
    var r: f32 = length(p.xz);
    var ang: f32 = atan2(p.z, (p.x + 1e-6));
if ((_uniforms.light_mode == 1)) {
        var base: f32 = mix(0.048, 0.020, smoothstep(0.8, 7.0, r));
        var shadow: f32 = (1.0 - (0.55 * exp((((-r) * r) * 0.28))));
        var ring: f32 = smoothstep(0.015, 0.0, (abs((fract((r * 0.45)) - 0.5)) - 0.485));
    return vec3f(((base * shadow) + (ring * 0.012)));
}
    var col: vec3f = vec3f(0.0018, 0.0032, 0.0052);
    var ringSeam: f32 = smoothstep(0.022, 0.0, (abs((fract((r * 0.52)) - 0.5)) - 0.482));
    var radSeam: f32 = (smoothstep(0.010, 0.0, (abs((fract(((ang / TAU) * 16.0)) - 0.5)) - 0.493)) * smoothstep(1.3, 2.2, r));
    var seam: f32 = (max(ringSeam, radSeam) * exp(((-r) * 0.14)));
col += (vec3f(0.018, 0.038, 0.054) * seam);
    var caust: f32 = liquidCaustics((p.xz * 1.15), phase);
    var caustFade: f32 = (exp(((-r) * 0.42)) * smoothstep(7.0, 1.2, r));
col += (((vec3f(0.025, 0.42, 0.52) * caust) * caustFade) * 0.85);
    var tFl: f32 = (TAU * phase);
    var nFloor: vec3f = normalize(vec3f((sin((((p.x * 6.0) + (p.z * 4.5)) - tFl)) * 0.014), 1.0, (cos((((p.z * 6.0) - (p.x * 4.5)) + tFl)) * 0.014)));
    var rDir: vec3f = reflect(rd, nFloor);
    var fres: f32 = pow(max((1.0 - max(dot((-rd), nFloor), 0.0)), 1e-6), 4.0);
    var reflSpiral: f32 = (0.55 + (0.45 * sin((((p.z * 4.5) - (TAU * phase)) + sin((p.x * 3.8))))));
    var reflColGlow: f32 = (exp((-sq((p.x * 0.72)))) * exp((-sq(((r - 2.45) * 0.48)))));
    var vortexRefl: vec3f = (((vec3f(0.02, 0.54, 0.62) * reflColGlow) * reflSpiral) * 1.05);
    var eyeRefl: f32 = exp((((-r) * r) * 0.30));
vortexRefl += ((vec3f(0.10, 0.72, 0.76) * eyeRefl) * 0.65);
    var ledStrip: f32 = (exp((-sq(((r - 3.55) * 6.5)))) * exp((-sq((sin(((ang - 2.18) * 0.5)) * 6.5)))));
col += ((vec3f(0.04, 0.76, 0.48) * ledStrip) * 0.65);
    var skyRefl: vec3f = renderArenaBackdrop(rDir, phase);
col += (((skyRefl * 0.55) + vortexRefl) * (0.28 + (0.72 * fres)));
    var fog: f32 = (1.0 - exp(((-r) * 0.075)));
col = mix(col, vec3f(0.0016, 0.0030, 0.0048), clamp(fog, 0.0, 0.85));
return clamp(col, vec3f(0.0), vec3f(4.0));
}

fn shadeTranslucentWater(_arg_p: vec3f, _arg_nGeom: vec3f, _arg_rd: vec3f, _arg_h: HitInfo, _arg_phase: f32) -> vec3f {
    var p: vec3f = _arg_p;
    var nGeom: vec3f = _arg_nGeom;
    var rd: vec3f = _arg_rd;
    var h: HitInfo = _arg_h;
    var phase: f32 = _arg_phase;
    var v: vec3f = (-rd);
    var scaleEdge: f32 = 0.0;
    var _t1 = perturbLiquidNormal(p, nGeom, h, phase, scaleEdge);
    var n: vec3f = _t1.ret;
scaleEdge = _t1.scaleEdge;
if ((dot(n, v) < 0.02)) {
    n = normalize((n - (v * (dot(n, v) - 0.04))));
}
    var ao: f32 = calcAO(p, nGeom, phase);
    var NdotV: f32 = max(dot(n, v), 0.0);
    var fres: f32 = (0.02 + (0.98 * pow(max((1.0 - NdotV), 1e-6), 4.2)));
    var L1: vec3f;
    var L2: vec3f;
    var L1Col: vec3f;
    var L2Col: vec3f;
    var specBoost: f32 = 1.0;
    var backSSS: f32 = 0.0;
if ((_uniforms.light_mode == 1)) {
    L1 = normalize(vec3f(0.55, 0.78, 0.42));
    L2 = normalize(vec3f((-0.72), 0.35, (-0.45)));
    L1Col = vec3f(1.25);
    L2Col = vec3f(0.42);
}
else {
    if ((_uniforms.light_mode == 2)) {
        L1 = normalize(vec3f(0.94, 0.18, 0.28));
        L2 = normalize(vec3f((-0.65), 0.52, (-0.42)));
        L1Col = vec3f(1.50, 1.42, 1.30);
        L2Col = vec3f(0.14, 0.38, 0.50);
        specBoost = 1.50;
    }
    else {
        if ((_uniforms.light_mode == 3)) {
            L1 = normalize(vec3f((-0.18), 0.42, (-0.89)));
            L2 = normalize(vec3f(0.55, 0.65, 0.45));
            L1Col = vec3f(1.25, 1.60, 1.70);
            L2Col = vec3f(0.22, 0.44, 0.55);
            backSSS = 1.0;
        }
        else {
            L1 = normalize(vec3f(0.58, 0.76, 0.44));
            L2 = normalize(vec3f((-0.66), 0.60, (-0.36)));
            L1Col = vec3f(1.00, 1.22, 1.32);
            L2Col = vec3f(0.42, 0.82, 0.95);
        }
    }
}
    var diff1: f32 = max(dot(n, L1), 0.0);
    var diff2: f32 = max(dot(n, L2), 0.0);
    var wrapDiff1: f32 = max(((dot(n, L1) + 0.35) / 1.35), 0.0);
    var H1: vec3f = normalize((L1 + v));
    var H2: vec3f = normalize((L2 + v));
    var spec1: f32 = ((pow(max(dot(n, H1), 1e-6), 160.0) * 1.85) + (pow(max(dot(n, H1), 1e-6), 28.0) * 0.24));
    var spec2: f32 = (pow(max(dot(n, H2), 1e-6), 96.0) * 0.85);
    var foamNoise: f32 = fbm2(vec2f((h.sMat * 16.0), ((h.phi * 3.2) + (p.y * 3.8))));
    var fineBubbles: f32 = vnoise2(vec2f((h.sMat * 42.0), ((p.y * 14.0) + (h.phi * 8.0))));
    var foamSignal: f32 = ((h.foam + ((foamNoise - 0.52) * 0.55)) + ((fineBubbles - 0.5) * 0.25));
    var foamAmt: f32 = smoothstep(0.54, 0.88, foamSignal);
if ((h.matId >= 3.0)) {
    foamAmt = 0.0;
}
if ((_uniforms.light_mode == 1)) {
        var baseVal: f32 = mix(0.14, 0.62, foamAmt);
        var rim: f32 = (pow(max((1.0 - NdotV), 1e-6), 3.0) * 0.68);
        var lum: f32 = ((((baseVal * (((0.12 * ao) + (0.72 * wrapDiff1)) + (0.25 * diff2))) + (((spec1 * 0.72) + (spec2 * 0.32)) * (1.0 - (0.45 * foamAmt)))) + (rim * (0.65 + (0.35 * ao)))) + (scaleEdge * 0.08));
    return vec3f(lum);
}
    var rdRefr: vec3f = refract3(rd, n, (1.0 / 1.333));
if ((dot(rdRefr, rdRefr) < 0.01)) {
    rdRefr = rd;
}
    var dIn1: f32 = (-mapDist((p + (rdRefr * 0.16)), phase));
    var dIn2: f32 = (-mapDist((p + (rdRefr * 0.42)), phase));
    var thickness: f32 = clamp(((max(dIn1, 0.0) * 1.5) + (max(dIn2, 0.0) * 1.9)), 0.04, 1.25);
    var bgBehind: vec3f;
if ((rdRefr.y < (-0.01))) {
        var tF: f32 = ((-p.y) / rdRefr.y);
    bgBehind = select(renderArenaBackdrop(rdRefr, phase), renderArenaFloor((p + (rdRefr * tF)), rdRefr, phase), ((tF > 0.0) && (tF < 25.0)));
}
else {
    bgBehind = renderArenaBackdrop(rdRefr, phase);
}
    var absorption: vec3f = exp(((-thickness) * vec3f(6.2, 1.85, 1.15)));
    var deepTeal: vec3f = vec3f(0.002, 0.044, 0.105);
    var emeraldMid: vec3f = vec3f(0.008, 0.25, 0.37);
    var bioAqua: vec3f = vec3f(0.10, 0.88, 0.86);
    var iceRim: vec3f = vec3f(0.76, 0.98, 1.00);
    var foamCol: vec3f = vec3f(0.88, 0.96, 1.00);
    var r: f32 = length(p.xz);
    var coreProx: f32 = (exp(((-p.y) * 0.95)) * exp(((-r) * 1.45)));
    var caustUV: vec2f = select(vec2f((p.x * 1.4), (p.z * 1.4)), vec2f((h.sMat * 4.5), (h.phi * 1.1)), (h.matId == 1.0));
    var caust: f32 = liquidCaustics(caustUV, phase);
    var bioScale: f32 = select(select(1.0, 0.78, (_uniforms.light_mode == 3)), 0.42, (_uniforms.light_mode == 2));
    var macroAtten: f32 = select(1.0, 0.82, (_uniforms.cam_mode == 1));
    var baseDepthBoost: f32 = select(1.0, 0.65, (h.matId == 2.0));
    var scatterDepth: f32 = (1.0 - exp(((-thickness) * 2.4)));
    var volumeScatter: vec3f = ((mix(deepTeal, emeraldMid, clamp(((wrapDiff1 * 0.62) + ((1.0 - NdotV) * 0.32)), 0.0, 1.0)) * (((0.24 * ao) + ((0.74 * wrapDiff1) * L1Col)) + ((0.30 * diff2) * L2Col))) * baseDepthBoost);
    var sss: f32 = pow(max(clamp(dot(v, ((-L1) + (n * 0.42))), 0.0, 1.0), 1e-6), 3.0);
    var sssWeight: f32 = select(select(0.58, 0.35, (_uniforms.light_mode == 2)), 1.55, (_uniforms.light_mode == 3));
volumeScatter += ((((bioAqua * sss) * sssWeight) * (0.42 + (0.58 * (1.0 - scatterDepth)))) * baseDepthBoost);
    var internalGlow: vec3f = (((((bioAqua * caust) * (0.30 + (0.36 * (1.0 - scatterDepth)))) * bioScale) * macroAtten) * baseDepthBoost);
internalGlow += ((((vec3f(0.20, 0.94, 0.94) * coreProx) * 0.95) * bioScale) * macroAtten);
internalGlow += (((iceRim * scaleEdge) * 0.22) * macroAtten);
    var transmitted: vec3f = ((((bgBehind * absorption) * 1.20) + (volumeScatter * scatterDepth)) + internalGlow);
if ((h.matId == 3.0)) {
    transmitted = (((bgBehind * 0.85) + (iceRim * (0.28 + (0.95 * fres)))) + ((L1Col * spec1) * 1.4));
}
if ((h.matId == 4.0)) {
    transmitted = mix(vec3f(0.14, 0.36, 0.78), iceRim, clamp(((fres * 0.85) + (spec1 * 0.55)), 0.0, 1.0));
}
    var envRefl: vec3f = renderArenaBackdrop(reflect(rd, n), phase);
    var rimPower: f32 = select(1.05, 1.65, (_uniforms.light_mode == 3));
    var reflected: vec3f = ((envRefl * 0.95) + ((iceRim * rimPower) * (0.35 + (0.65 * ao))));
    var waterLit: vec3f = mix(transmitted, reflected, clamp((fres * 1.15), 0.0, 0.92));
waterLit += ((((L1Col * spec1) + (L2Col * spec2)) * specBoost) * (1.0 - (0.50 * foamAmt)));
if ((backSSS > 0.5)) {
        var backRim: f32 = (pow(max((1.0 - NdotV), 1e-6), 2.2) * (0.4 + (0.6 * max(dot(n, L1), 0.0))));
    waterLit += ((vec3f(0.52, 0.98, 1.0) * backRim) * 0.95);
}
    var foamLit: vec3f = ((foamCol * (((0.24 * ao) + ((0.74 * wrapDiff1) * ((L1Col * 0.75) + 0.25))) + (0.22 * diff2))) + (((bioAqua * coreProx) * 0.25) * bioScale));
return mix(waterLit, foamLit, foamAmt);
}

fn acesTonemap(_arg_x: vec3f) -> vec3f {
    var x: vec3f = _arg_x;
x = (x / (1.0 + (0.08 * x)));
    let a: f32 = 2.51;
    let b: f32 = 0.03;
    let c: f32 = 2.43;
    let d: f32 = 0.59;
    let e: f32 = 0.14;
return (clamp(((x * ((a * x) + b)) / ((x * ((c * x) + d)) + e)), vec3f(0.0), vec3f(1.0)) * 0.965);
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let _fc = vec2f(frag_coord.x, _uniforms.res.y - frag_coord.y);
    var uv: vec2f = ((_fc.xy - (0.5 * _uniforms.res)) / min(_uniforms.res.x, _uniforms.res.y));
    var phase: f32 = getPhase();
    var ro: vec3f;
    var ta: vec3f;
    var fov: f32;
if ((_uniforms.cam_mode == 1)) {
    ro = vec3f(0.72, 2.30, 3.25);
    ta = vec3f(0.62, 2.20, 0.15);
    fov = 2.05;
}
else {
    ro = vec3f(0.0, 1.98, 7.25);
    ta = vec3f(0.0, 1.88, 0.0);
    fov = 1.40;
}
    var cw: vec3f = normalize((ta - ro));
    var cu: vec3f = normalize(cross(cw, vec3f(0.0, 1.0, 0.0)));
    var cv: vec3f = cross(cu, cw);
    var rd: vec3f = normalize((((uv.x * cu) + (uv.y * cv)) + (fov * cw)));
    var tFloor: f32 = select(1e5, ((-ro.y) / rd.y), (rd.y < (-0.0005)));
if ((tFloor < 0.0)) {
    tFloor = 1e5;
}
    var bnd: vec2f = intersectCylinderY(ro, rd, 3.55, (-0.02), 5.05);
    var tStart: f32 = bnd.x;
    var tEnd: f32 = min(bnd.y, tFloor);
    var hit: bool = false;
    var t: f32 = tStart;
    var hitInfo: HitInfo;
hitInfo.d = 1e5;
hitInfo.matId = 0.0;
hitInfo.sMat = 0.0;
hitInfo.phi = 0.0;
hitInfo.foam = 0.0;
hitInfo.scaleZone = 0.0;
    var sprayMist: f32 = 0.0;
    var eyeMist: f32 = 0.0;
if ((tStart < tEnd)) {
        var tPrev: f32 = tStart;
    for (var i: i32 = 0; (i < 120); i++) {
            var p: vec3f = (ro + (rd * t));
            var h: HitInfo = mapScene(p, phase);
        if ((h.d < 0.0015)) {
            if (((h.d < 0.0) && (i > 0))) {
                    var a: f32 = tPrev;
                    var b: f32 = t;
                for (var j: i32 = 0; (j < 5); j++) {
                        var m: f32 = (0.5 * (a + b));
                    if ((mapDist((ro + (rd * m)), phase) < 0.0)) {
                        b = m;
                    }
                    else {
                        a = m;
                    }
                }
                t = (0.5 * (a + b));
                h = mapScene((ro + (rd * t)), phase);
            }
            hit = true;
            hitInfo = h;
            break;
        }
            var stepLen: f32 = clamp((h.d * 0.30), 0.0005, 0.28);
        if ((h.d < 0.34)) {
                var near: f32 = (1.0 - (h.d / 0.34));
                var mistNoise: f32 = (0.5 + (0.5 * sin(((((p.y * 5.0) - (TAU * phase)) + sin((p.x * 4.2))) + cos((p.z * 4.2))))));
            sprayMist += (((near * near) * stepLen) * (0.08 + (0.16 * mistNoise)));
        }
            var eyeDiff: vec3f = (p - vec3f(0.0, 0.30, 0.0));
            var eyeD2: f32 = dot(eyeDiff, eyeDiff);
        if ((eyeD2 < 2.1)) {
            eyeMist += ((exp(((-eyeD2) * 2.3)) * stepLen) * 0.22);
        }
        tPrev = t;
        t += stepLen;
        if ((t > tEnd)) {
            break;
        }
    }
}
    var col: vec3f;
if (hit) {
        var p: vec3f = (ro + (rd * t));
        var n: vec3f = calcNormal(p, phase);
    col = shadeTranslucentWater(p, n, rd, hitInfo, phase);
}
else {
    if ((tFloor < 45.0)) {
            var pFloor: vec3f = (ro + (rd * tFloor));
        col = renderArenaFloor(pFloor, rd, phase);
    }
    else {
        col = renderArenaBackdrop(rd, phase);
    }
}
if ((_uniforms.light_mode != 1)) {
        var glowScale: f32 = select(select(1.0, 0.85, (_uniforms.light_mode == 3)), 0.45, (_uniforms.light_mode == 2));
    if ((_uniforms.cam_mode == 1)) {
        glowScale *= 0.65;
    }
    col += (((vec3f(0.04, 0.42, 0.50) * min(sprayMist, 0.52)) * 0.52) * glowScale);
    col += (((vec3f(0.16, 0.90, 0.92) * min(eyeMist, 0.78)) * 0.54) * glowScale);
}
    var vig: f32 = (1.0 - (0.20 * dot(uv, uv)));
col *= clamp(vig, 0.76, 1.0);
col = acesTonemap(max(col, vec3f(0.0)));
col = pow(max(col, vec3f(1e-6)), vec3f((1.0 / 2.2)));
if ((_uniforms.light_mode == 1)) {
        var lum: f32 = dot(col, vec3f(0.2126, 0.7152, 0.0722));
    col = vec3f(lum);
}
else {
    col = max(col, vec3f(0.022, 0.030, 0.042));
}
return vec4f(col, 1.0);
}

