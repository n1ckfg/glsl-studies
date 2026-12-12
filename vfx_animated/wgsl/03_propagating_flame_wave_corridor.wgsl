// Ported from vfx_animated/lib/03_propagating_flame_wave_corridor.glsl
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

struct Res_evalFlameVolume {
    ret: vec2f,
    temp: f32,
};

struct Res_marchFlameSegment {
    accumCol: vec3f,
    trans: f32,
};

struct Res_renderFlameCorridors {
    accumCol: vec3f,
    trans: f32,
};

const PI: f32 = 3.14159265359;

const TAU: f32 = 6.28318530718;

const PERIOD: f32 = 3.0;

const DZ: f32 = 2.65;

const PILLAR_X: f32 = 2.48;

const WAVE_K: f32 = (TAU / (4.0 * DZ));

const WAVE_OFFSET: f32 = 1.45;

fn hash11(_arg_p: f32) -> f32 {
    var p: f32 = _arg_p;
p = fract((p * 0.1031));
p *= (p + 33.33);
p *= (p + p);
return fract(p);
}

fn hash12(_arg_p: vec2f) -> f32 {
    var p: vec2f = _arg_p;
    var p3: vec3f = fract((vec3f(p.xyx) * 0.1031));
p3 += dot(p3, (p3.yzx + 33.33));
return fract(((p3.x + p3.y) * p3.z));
}

fn hash22(_arg_p: vec2f) -> vec2f {
    var p: vec2f = _arg_p;
    var p3: vec3f = fract((vec3f(p.xyx) * vec3f(0.1031, 0.1030, 0.0973)));
p3 += dot(p3, (p3.yzx + 33.33));
return fract(((p3.xx + p3.yz) * p3.zy));
}

fn hash13(_arg_p3: vec3f) -> f32 {
    var p3: vec3f = _arg_p3;
p3 = fract((p3 * 0.1031));
p3 += dot(p3, (p3.zyx + 31.32));
return fract(((p3.x + p3.y) * p3.z));
}

fn ign(_arg_p: vec2f) -> f32 {
    var p: vec2f = _arg_p;
return fract((52.9829189 * fract(dot(p, vec2f(0.06711056, 0.00583715)))));
}

fn noise2(_arg_p: vec2f) -> f32 {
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

fn fbm2(_arg_p: vec2f) -> f32 {
    var p: vec2f = _arg_p;
    var v: f32 = 0.0;
    var a: f32 = 0.5;
    var rot: mat2x2f = mat2x2f(0.80, 0.60, (-0.60), 0.80);
for (var i: i32 = 0; (i < 4); i++) {
    v += (a * noise2(p));
    p = (((rot * p) * 2.04) + vec2f(17.1, 31.7));
    a *= 0.5;
}
return v;
}

fn noise3(_arg_p: vec3f) -> f32 {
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
    var nxy0: f32 = mix(nx00, nx10, f.y);
    var nxy1: f32 = mix(nx01, nx11, f.y);
return mix(nxy0, nxy1, f.z);
}

fn fbmFireRidged(_arg_p: vec3f) -> f32 {
    var p: vec3f = _arg_p;
    var v: f32 = 0.0;
    var a: f32 = 0.52;
for (var i: i32 = 0; (i < 4); i++) {
        var n: f32 = noise3(p);
        var ridge: f32 = (1.0 - abs(((2.0 * n) - 1.0)));
    v += (a * mix(n, (ridge * ridge), 0.52));
    p = ((vec3f(((0.80 * p.x) - (0.60 * p.z)), (p.y * 0.92), ((0.60 * p.x) + (0.80 * p.z))) * 2.15) + vec3f(13.7, 29.3, 47.1));
    a *= 0.49;
}
return v;
}

fn flameCurlSeamless(_arg_p: vec3f, _arg_phase: f32) -> vec2f {
    var p: vec3f = _arg_p;
    var phase: f32 = _arg_phase;
    var p0: f32 = phase;
    var p1: f32 = fract((phase + 0.5));
    var w0: f32 = (1.0 - abs(((2.0 * p0) - 1.0)));
    var w1: f32 = (1.0 - w0);
    var ang: f32 = (TAU * phase);
    var swirl: vec3f = vec3f((0.32 * sin((ang + (p.y * 0.85)))), 0.0, (0.22 * cos((ang + (p.x * 0.7)))));
    var q0: vec3f = ((p + swirl) + vec3f(0.0, ((-p0) * 4.8), ((-p0) * 1.6)));
    var q1: vec3f = ((p + swirl) + vec3f(11.3, (((-p1) * 4.8) + 5.7), (((-p1) * 1.6) + 19.1)));
    var wv0: vec3f = vec3f((noise3(((q0 * 0.72) + vec3f(0.0, 3.1, 7.4))) - 0.5), (noise3(((q0 * 0.72) + vec3f(5.2, 0.0, 2.8))) - 0.5), (noise3(((q0 * 0.72) + vec3f(9.7, 6.3, 0.0))) - 0.5));
    var wv1: vec3f = vec3f((noise3(((q1 * 0.72) + vec3f(0.0, 3.1, 7.4))) - 0.5), (noise3(((q1 * 0.72) + vec3f(5.2, 0.0, 2.8))) - 0.5), (noise3(((q1 * 0.72) + vec3f(9.7, 6.3, 0.0))) - 0.5));
    var b0: f32 = fbmFireRidged((q0 + (wv0 * 1.45)));
    var b1: f32 = fbmFireRidged((q1 + (wv1 * 1.45)));
    var billow: f32 = ((w0 * b0) + (w1 * b1));
    var f0: f32 = noise3(((q0 + (wv0 * 1.85)) * 2.65));
    var f1: f32 = noise3(((q1 + (wv1 * 1.85)) * 2.65));
    var fn_r: f32 = ((w0 * f0) + (w1 * f1));
    var ridge: f32 = pow((1.0 - abs(((2.0 * fn_r) - 1.0))), 2.4);
return vec2f(billow, ridge);
}

fn flameWave(_arg_z: f32, _arg_phase: f32) -> f32 {
    var z: f32 = _arg_z;
    var phase: f32 = _arg_phase;
    var w: f32 = (0.5 + (0.5 * sin((((z * WAVE_K) - (TAU * phase)) + WAVE_OFFSET))));
return pow(w, 1.55);
}

fn smin(_arg_a: f32, _arg_b: f32, _arg_k: f32) -> f32 {
    var a: f32 = _arg_a;
    var b: f32 = _arg_b;
    var k: f32 = _arg_k;
    var h: f32 = (max((k - abs((a - b))), 0.0) / k);
return (min(a, b) - (((h * h) * k) * 0.25));
}

fn sdBox(_arg_p: vec3f, _arg_b: vec3f) -> f32 {
    var p: vec3f = _arg_p;
    var b: vec3f = _arg_b;
    var q: vec3f = (abs(p) - b);
return (length(max(q, vec3f(0.0))) + min(max(q.x, max(q.y, q.z)), 0.0));
}

fn mapScene(_arg_p: vec3f) -> vec2f {
    var p: vec3f = _arg_p;
    var dFloor: f32 = p.y;
    var res: vec2f = vec2f(dFloor, 1.0);
    var ax: f32 = abs(p.x);
    var dCurb: f32 = (sdBox(vec3f((ax - 3.65), (p.y - 0.06), 0.0), vec3f(1.62, 0.075, 1e4)) - 0.015);
if ((dCurb < res.x)) {
    res = vec2f(dCurb, 2.0);
}
if (((((ax > 1.35) && (ax < 3.65)) && (p.y < 4.25)) && (p.z > 0.8))) {
        var idZ: f32 = max(1.0, round((p.z / DZ)));
        var q: vec3f = vec3f((ax - PILLAR_X), p.y, (p.z - (idZ * DZ)));
        var dBase1: f32 = (sdBox((q - vec3f(0.0, 0.14, 0.0)), vec3f(0.62, 0.14, 0.62)) - 0.025);
        var tMid: f32 = clamp(((q.y - 0.22) / 0.42), 0.0, 1.0);
        var wMid: f32 = mix(0.54, 0.44, tMid);
        var dBase2: f32 = (sdBox((q - vec3f(0.0, 0.43, 0.0)), vec3f(wMid, 0.22, wMid)) - 0.02);
        var dLip: f32 = (sdBox((q - vec3f(0.0, 0.67, 0.0)), vec3f(0.49, 0.055, 0.49)) - 0.018);
        var dPlinth: f32 = min(dBase1, min(dBase2, dLip));
        var yShaft: f32 = clamp(((q.y - 0.68) / 2.94), 0.0, 1.0);
        var rBase: f32 = mix(0.41, 0.31, yShaft);
        var finial: f32 = smoothstep(0.70, 1.0, yShaft);
    rBase *= (1.0 - ((0.94 * finial) * finial));
        var ang: f32 = atan2(q.z, q.x);
        var twist: f32 = ((q.y * 2.65) + (idZ * 0.65));
        var rib1: f32 = sin(((3.0 * ang) - twist));
        var rib2: f32 = sin((((6.0 * ang) - (2.0 * twist)) + 0.55));
        var rib3: f32 = sin((((9.0 * ang) - (3.0 * twist)) + 1.15));
        var carving: f32 = ((((0.092 * rib1) + (0.032 * abs(rib1))) + (0.024 * rib2)) + (0.011 * rib3));
    carving *= (smoothstep(0.0, 0.10, yShaft) * (1.0 - (0.88 * finial)));
        var dCyl: f32 = (length(q.xz) - (rBase + carving));
        var dCap: f32 = max((0.66 - q.y), (q.y - 3.64));
        var dShaft: f32 = max((dCyl * 0.62), dCap);
        var dPillar: f32 = smin(dPlinth, dShaft, 0.055);
    if ((dPillar < res.x)) {
            var matP: f32 = select(3.0, 2.0, (dPlinth < (dShaft + 0.02)));
        res = vec2f(dPillar, matP);
    }
}
if (((ax > 5.1) && (p.y < 3.4))) {
        var dWall: f32 = sdBox(vec3f((ax - 7.1), (p.y - 1.40), 0.0), vec3f(0.95, 1.50, 1e4));
        var ledge: f32 = (0.09 * sin((p.y * 4.8)));
    dWall += ledge;
    if ((dWall < res.x)) {
        res = vec2f(dWall, 4.0);
    }
}
return res;
}

fn mapDist(_arg_p: vec3f) -> f32 {
    var p: vec3f = _arg_p;
return mapScene(p).x;
}

fn calcNormal(_arg_p: vec3f) -> vec3f {
    var p: vec3f = _arg_p;
    let h: f32 = 0.0028;
    let k: vec2f = vec2f(1.0, (-1.0));
return normalize(((((k.xyy * mapDist((p + (k.xyy * h)))) + (k.yyx * mapDist((p + (k.yyx * h))))) + (k.yxy * mapDist((p + (k.yxy * h))))) + (k.xxx * mapDist((p + (k.xxx * h))))));
}

fn calcAO(_arg_p: vec3f, _arg_n: vec3f) -> f32 {
    var p: vec3f = _arg_p;
    var n: vec3f = _arg_n;
    var occ: f32 = 0.0;
    var sca: f32 = 1.0;
for (var i: i32 = 1; (i <= 4); i++) {
        var h: f32 = (0.06 + (0.16 * f32(i)));
        var d: f32 = mapDist((p + (n * h)));
    occ += ((h - d) * sca);
    sca *= 0.62;
}
return clamp((1.0 - (1.45 * occ)), 0.12, 1.0);
}

struct FloorInfo {
    grout: f32,
    wetness: f32,
    slabTone: f32,
    normal: vec3f,
};

fn evalFloor(_arg_xz: vec2f, _arg_phase: f32) -> FloorInfo {
    var xz: vec2f = _arg_xz;
    var phase: f32 = _arg_phase;
    var fi: FloorInfo;
    var row: f32 = floor((xz.y / 0.94));
    var rowOff: f32 = (hash11((row * 17.31)) * 0.88);
    var st: vec2f = vec2f((xz.x + rowOff), xz.y);
    var cellSize: vec2f = vec2f((0.86 + (0.22 * hash11((row * 5.7)))), 0.94);
    var cid: vec2f = floor((st / cellSize));
    var f: vec2f = fract((st / cellSize));
    var edgeWarp: f32 = ((noise2((xz * 4.8)) - 0.5) * 0.022);
    var dEdge: vec2f = ((min(f, (1.0 - f)) * cellSize) + edgeWarp);
    var minEdge: f32 = min(dEdge.x, dEdge.y);
fi.grout = (1.0 - smoothstep(0.010, 0.038, minEdge));
fi.slabTone = (0.64 + (0.46 * hash12((cid + vec2f((row * 3.1), 1.7)))));
    var pMacro: f32 = fbm2(((xz * vec2f(0.62, 0.44)) + vec2f(2.3, 1.1)));
    var pDetail: f32 = fbm2(((xz * vec2f(2.1, 1.7)) + vec2f(7.1, 3.8)));
    var puddleField: f32 = ((pMacro * 0.78) + (pDetail * 0.22));
    var centerBias: f32 = (0.09 * (1.0 - smoothstep(0.25, 2.05, abs(xz.x))));
fi.wetness = (smoothstep(0.43, 0.57, (puddleField + centerBias)) * (1.0 - (0.85 * fi.grout)));
    var randTilt: vec2f = ((hash22(cid) - 0.5) * 0.055);
    var h0: f32 = fbm2((xz * 6.0));
    var hx: f32 = fbm2(((xz * 6.0) + vec2f(0.035, 0.0)));
    var hz: f32 = fbm2(((xz * 6.0) + vec2f(0.0, 0.035)));
    var stoneN: vec3f = normalize(vec3f((((h0 - hx) * 1.75) + randTilt.x), 1.0, (((h0 - hz) * 1.75) + randTilt.y)));
    var edgeDir: vec2f = vec2f((smoothstep(0.07, 0.01, (f.x * cellSize.x)) - smoothstep(0.07, 0.01, ((1.0 - f.x) * cellSize.x))), (smoothstep(0.07, 0.01, (f.y * cellSize.y)) - smoothstep(0.07, 0.01, ((1.0 - f.y) * cellSize.y))));
stoneN = normalize((stoneN + (vec3f(edgeDir.x, 0.0, edgeDir.y) * 0.24)));
    var waveRip: f32 = ((sin(((((xz.y * WAVE_K) * 3.0) - ((TAU * phase) * 2.0)) + (xz.x * 2.6))) * 0.012) + (sin((((xz.x * 7.2) + (xz.y * 4.5)) - (TAU * phase))) * 0.008));
    var puddleNorm: vec3f = normalize(vec3f((waveRip * 0.9), 1.0, (waveRip * 1.2)));
fi.normal = normalize(mix(stoneN, puddleNorm, (fi.wetness * 0.92)));
return fi;
}

fn intersectBox(_arg_ro: vec3f, _arg_invRd: vec3f, _arg_bmin: vec3f, _arg_bmax: vec3f) -> vec2f {
    var ro: vec3f = _arg_ro;
    var invRd: vec3f = _arg_invRd;
    var bmin: vec3f = _arg_bmin;
    var bmax: vec3f = _arg_bmax;
    var t0: vec3f = ((bmin - ro) * invRd);
    var t1: vec3f = ((bmax - ro) * invRd);
    var tmin: vec3f = min(t0, t1);
    var tmax: vec3f = max(t0, t1);
    var tn: f32 = max(max(tmin.x, tmin.y), tmin.z);
    var tf: f32 = min(min(tmax.x, tmax.y), tmax.z);
return vec2f(tn, tf);
}

fn firePalette(_arg_temp: f32) -> vec3f {
    var temp: f32 = _arg_temp;
    var cCrimson: vec3f = vec3f(0.42, 0.016, 0.002);
    var cRedOrg: vec3f = vec3f(1.38, 0.14, 0.008);
    var cOrange: vec3f = vec3f(2.15, 0.46, 0.022);
    var cAmber: vec3f = vec3f(2.65, 1.12, 0.095);
    var cWhite: vec3f = vec3f(3.25, 2.25, 0.62);
    var c: vec3f = mix(cCrimson, cRedOrg, smoothstep(0.05, 0.32, temp));
c = mix(c, cOrange, smoothstep(0.30, 0.62, temp));
c = mix(c, cAmber, smoothstep(0.60, 0.86, temp));
c = mix(c, cWhite, smoothstep(0.85, 1.00, temp));
return c;
}

fn evalFlameVolume(_arg_p: vec3f, _arg_phase: f32, _arg_temp: f32) -> Res_evalFlameVolume {
    var p: vec3f = _arg_p;
    var phase: f32 = _arg_phase;
    var temp: f32 = _arg_temp;
    var ax: f32 = abs(p.x);
    var z: f32 = p.z;
temp = 0.0;
if (((((((z < 1.3) || (z > 34.0)) || (ax < 1.05)) || (ax > 5.35)) || (p.y < 0.0)) || (p.y > 7.8))) {
    return Res_evalFlameVolume(vec2f(0.0), temp);
}
    var surge: f32 = flameWave(z, phase);
    var pillarMod: f32 = pow((0.5 + (0.5 * cos(((TAU * z) / DZ)))), 1.65);
    var idZ: f32 = max(1.0, round((p.z / DZ)));
    var zLocal: f32 = (p.z - (idZ * DZ));
    var fireDens: f32 = 0.0;
    var smokeDens: f32 = 0.0;
    var rFromPillar: f32 = length(vec2f((ax - PILLAR_X), zLocal));
    var shaftKeepout: f32 = mix(smoothstep(0.40, 0.68, rFromPillar), 1.0, smoothstep(2.90, 3.58, p.y));
    var yUpperMask: f32 = smoothstep(2.10, 2.72, p.y);
if ((yUpperMask > 0.01)) {
        var yRel: f32 = (p.y - 2.85);
        var pillarVar: f32 = (0.80 + (0.42 * hash11(((idZ * 13.7) + 2.3))));
        var plumeH: f32 = (((0.95 + (2.05 * surge)) + ((1.35 * pillarMod) * (0.35 + (0.65 * surge)))) * pillarVar);
        var yNormRaw: f32 = clamp((yRel / max(0.8, plumeH)), (-0.40), 1.45);
        var waveSway: f32 = (0.34 * sin((((z * WAVE_K) - (TAU * phase)) + (p.y * 0.95))));
        var xCenter0: f32 = (((PILLAR_X + 0.24) + (0.42 * max(0.0, yRel))) + (0.20 * waveSway));
    if (((abs((ax - xCenter0)) < 1.85) && (yNormRaw < 1.38))) {
            var np: vec3f = vec3f((ax * 1.45), (p.y * 0.95), (z * 1.15));
            var ct: vec2f = flameCurlSeamless(np, phase);
            var billow: f32 = ct.x;
            var ridge: f32 = ct.y;
            var warpStrength: f32 = (0.35 + (0.85 * max(0.0, yNormRaw)));
            var axWarped: f32 = (ax + (((billow - 0.48) * 1.15) * warpStrength));
            var yWarped: f32 = ((yRel - (((billow - 0.36) * 1.65) * warpStrength)) - (((ridge - 0.35) * 0.75) * warpStrength));
            var yNorm: f32 = clamp((yWarped / max(0.8, plumeH)), (-0.40), 1.40);
            var xWidth: f32 = (((0.36 + (0.24 * surge)) * (1.0 - (0.48 * max(0.0, yNorm)))) + (0.18 * pillarMod));
            var dx: f32 = ((axWarped - xCenter0) / max(0.18, xWidth));
            var yStart: f32 = (mix(0.32, (-0.14), pillarMod) - (0.08 * surge));
            var vEnv: f32 = (smoothstep((yStart - 0.20), (yStart + 0.16), yNorm) * (1.0 - smoothstep(0.28, 0.98, yNorm)));
            var rEnv: f32 = exp((((-dx) * dx) * 2.15));
            var macroEnv: f32 = (((vEnv * rEnv) * yUpperMask) * shaftKeepout);
            var carved: f32 = (((macroEnv * 1.25) + ((billow - 0.50) * 0.95)) - (0.26 * max(0.0, yNorm)));
        fireDens = (smoothstep(0.28, 0.54, carved) * (1.05 + (1.05 * surge)));
            var innerCore: f32 = smoothstep(0.32, 0.82, carved);
            var hotVeins: f32 = (pow(ridge, 1.55) * smoothstep(0.26, 0.62, carved));
        temp = clamp((((innerCore * (0.48 + (0.26 * surge))) + (hotVeins * 0.58)) - (0.34 * max(0.0, yNorm))), 0.0, 1.0);
            var smokeEnv: f32 = ((smoothstep(0.38, 0.80, yNorm) * (1.0 - smoothstep(0.85, 1.35, yNorm))) * rEnv);
        smokeDens = ((smokeEnv * smoothstep(0.36, 0.66, billow)) * 1.05);
    }
}
    var yBaseMask: f32 = smoothstep(0.68, 0.08, p.y);
if (((yBaseMask > 0.01) && (abs(zLocal) < 0.85))) {
        var rx: f32 = (ax - PILLAR_X);
        var rEdge: f32 = max(abs(rx), abs(zLocal));
        var ring: f32 = exp((-pow(((rEdge - 0.64) / 0.12), 2.0)));
        var cornerBias: f32 = smoothstep(0.25, 0.60, min(abs(rx), abs(zLocal)));
        var hBase: f32 = (0.24 + (0.32 * surge));
        var yEnv: f32 = (smoothstep(0.0, 0.06, p.y) * (1.0 - smoothstep(0.08, hBase, p.y)));
        var baseEnv: f32 = ((ring * yEnv) * (0.25 + (0.75 * cornerBias)));
    if ((baseEnv > 0.04)) {
            var bct: vec2f = flameCurlSeamless(vec3f((ax * 3.2), (p.y * 2.6), (z * 3.2)), phase);
            var bCarved: f32 = ((baseEnv * 1.15) + ((bct.x - 0.56) * 0.85));
            var bFire: f32 = (smoothstep(0.32, 0.56, bCarved) * (0.90 + (0.75 * surge)));
        if ((bFire > fireDens)) {
            fireDens = bFire;
            temp = clamp(((smoothstep(0.32, 0.78, bCarved) * 0.62) + (bct.y * 0.30)), 0.0, 0.84);
        }
    }
}
return Res_evalFlameVolume(vec2f(fireDens, smokeDens), temp);
}

fn marchFlameSegment(_arg_ro: vec3f, _arg_rd: vec3f, _arg_t0: f32, _arg_t1: f32, _arg_phase: f32, _arg_maxSteps: i32, _arg_stepScale: f32, _arg_emScale: f32, _arg_accumCol: vec3f, _arg_trans: f32) -> Res_marchFlameSegment {
    var ro: vec3f = _arg_ro;
    var rd: vec3f = _arg_rd;
    var t0: f32 = _arg_t0;
    var t1: f32 = _arg_t1;
    var phase: f32 = _arg_phase;
    var maxSteps: i32 = _arg_maxSteps;
    var stepScale: f32 = _arg_stepScale;
    var emScale: f32 = _arg_emScale;
    var accumCol: vec3f = _arg_accumCol;
    var trans: f32 = _arg_trans;
if (((t1 <= t0) || (trans < 0.02))) {
    return Res_marchFlameSegment(accumCol, trans);
}
    var t: f32 = t0;
for (var i: i32 = 0; (i < 60); i++) {
    if ((((i >= maxSteps) || (t >= t1)) || (trans < 0.02))) {
        break;
    }
        var dt: f32 = ((0.068 + (0.025 * t)) * stepScale);
        var tSample: f32 = (t + (0.5 * dt));
    if ((tSample > t1)) {
        break;
    }
        var p: vec3f = (ro + (rd * tSample));
        var temp: f32;
        var _t1 = evalFlameVolume(p, phase, temp);
        var dens: vec2f = _t1.ret;
    temp = _t1.temp;
        var fd: f32 = dens.x;
        var sd: f32 = dens.y;
    if (((fd > 0.005) || (sd > 0.005))) {
            var distAtten: f32 = exp(((-tSample) * 0.032));
            var sigma: f32 = (((fd * 2.35) + (sd * 1.35)) * dt);
            var stepT: f32 = exp((-sigma));
            var weight: f32 = (trans * (1.0 - stepT));
        if ((_uniforms.light_mode == 1)) {
                var g: f32 = (((fd * 0.48) + (sd * 0.16)) / max(((fd * 2.35) + (sd * 1.35)), 1e-4));
            accumCol += ((weight * vec3f((g * 1.20))) * distAtten);
        }
        else {
                var fireC: vec3f = (firePalette(temp) * emScale);
                var sootC: vec3f = vec3f(0.032, 0.012, 0.006);
                var scatterCol: vec3f = ((((fireC * fd) * 2.35) + ((sootC * sd) * 1.35)) / max(((fd * 2.35) + (sd * 1.35)), 1e-4));
            accumCol += ((weight * scatterCol) * distAtten);
        }
        trans *= stepT;
    }
    t += dt;
}
    return Res_marchFlameSegment(accumCol, trans);
}

fn renderFlameCorridors(_arg_ro: vec3f, _arg_rd: vec3f, _arg_tMax: f32, _arg_phase: f32, _arg_maxSteps: i32, _arg_stepScale: f32, _arg_emScale: f32, _arg_accumCol: vec3f, _arg_trans: f32) -> Res_renderFlameCorridors {
    var ro: vec3f = _arg_ro;
    var rd: vec3f = _arg_rd;
    var tMax: f32 = _arg_tMax;
    var phase: f32 = _arg_phase;
    var maxSteps: i32 = _arg_maxSteps;
    var stepScale: f32 = _arg_stepScale;
    var emScale: f32 = _arg_emScale;
    var accumCol: vec3f = _arg_accumCol;
    var trans: f32 = _arg_trans;
    var invRd: vec3f = (1.0 / (rd + vec3f(1e-6)));
    var hL: vec2f = intersectBox(ro, invRd, vec3f((-5.35), 0.0, 1.25), vec3f((-1.05), 7.75, 34.0));
    var hR: vec2f = intersectBox(ro, invRd, vec3f(1.05, 0.0, 1.25), vec3f(5.35, 7.75, 34.0));
hL = vec2f(max(hL.x, 0.15), (hL).y);
hL = vec2f((hL).x, min(hL.y, tMax));
hR = vec2f(max(hR.x, 0.15), (hR).y);
hR = vec2f((hR).x, min(hR.y, tMax));
    var hitL: bool = (hL.y > hL.x);
    var hitR: bool = (hR.y > hR.x);
if ((hitL && hitR)) {
    if ((hL.x < hR.x)) {
            var _t2 = marchFlameSegment(ro, rd, hL.x, hL.y, phase, maxSteps, stepScale, emScale, accumCol, trans);
        accumCol = _t2.accumCol;
        trans = _t2.trans;
            var _t3 = marchFlameSegment(ro, rd, hR.x, hR.y, phase, maxSteps, stepScale, emScale, accumCol, trans);
        accumCol = _t3.accumCol;
        trans = _t3.trans;
    }
    else {
            var _t4 = marchFlameSegment(ro, rd, hR.x, hR.y, phase, maxSteps, stepScale, emScale, accumCol, trans);
        accumCol = _t4.accumCol;
        trans = _t4.trans;
            var _t5 = marchFlameSegment(ro, rd, hL.x, hL.y, phase, maxSteps, stepScale, emScale, accumCol, trans);
        accumCol = _t5.accumCol;
        trans = _t5.trans;
    }
}
else {
    if (hitL) {
            var _t6 = marchFlameSegment(ro, rd, hL.x, hL.y, phase, maxSteps, stepScale, emScale, accumCol, trans);
        accumCol = _t6.accumCol;
        trans = _t6.trans;
    }
    else {
        if (hitR) {
                var _t7 = marchFlameSegment(ro, rd, hR.x, hR.y, phase, maxSteps, stepScale, emScale, accumCol, trans);
            accumCol = _t7.accumCol;
            trans = _t7.trans;
        }
    }
}
    return Res_renderFlameCorridors(accumCol, trans);
}

fn renderEmbers(_arg_uv: vec2f, _arg_phase: f32) -> vec3f {
    var uv: vec2f = _arg_uv;
    var phase: f32 = _arg_phase;
    var glow: vec3f = vec3f(0.0);
for (var i: i32 = 0; (i < 42); i++) {
        var fi: f32 = f32(i);
        var seedA: f32 = hash11(((fi * 19.13) + 1.7));
        var seedB: f32 = hash11(((fi * 43.71) + 5.3));
        var seedC: f32 = hash11(((fi * 71.29) + 9.1));
        var seedD: f32 = hash11(((fi * 97.37) + 3.1));
        var speed: f32 = select(2.0, 1.0, (i < 16));
        var life: f32 = fract((seedA + (phase * speed)));
        var side: f32 = select(1.0, (-1.0), (glslModS(fi, 2.0) < 0.5));
        var ex: f32 = (((side * mix(0.10, 1.24, seedB)) + (0.11 * sin(((TAU * life) + (fi * 1.7))))) - ((side * 0.14) * life));
        var ey: f32 = mix((-0.78), 1.02, life);
        var d: vec2f = (uv - vec2f(ex, ey));
        var ang: f32 = ((side * (0.28 + (0.35 * seedD))) + (0.25 * cos(((TAU * life) + fi))));
        var r: mat2x2f = mat2x2f(cos(ang), (-sin(ang)), sin(ang), cos(ang));
    d = (r * d);
        var isStreak: bool = (i >= 30);
    d = vec2f(((d).x) * (select(2.2, 6.5, isStreak)), (d).y);
        var sz: f32 = select(mix(0.0032, 0.011, (seedC * seedC)), mix(0.0045, 0.009, seedC), isStreak);
    if ((i < 3)) {
        sz *= 2.4;
    }
        var dist2: f32 = dot(d, d);
        var fade: f32 = sin((PI * life));
        var spark: f32 = (exp(((-dist2) / (sz * sz))) * fade);
        var eCol: vec3f = mix(vec3f(2.4, 0.32, 0.03), vec3f(3.4, 1.85, 0.38), seedC);
    glow += ((eCol * spark) * select(1.05, 0.50, (i < 3)));
}
return glow;
}

fn shadeSurface(_arg_p: vec3f, _arg_n: vec3f, _arg_v: vec3f, _arg_matId: f32, _arg_phase: f32) -> vec3f {
    var p: vec3f = _arg_p;
    var n: vec3f = _arg_n;
    var v: vec3f = _arg_v;
    var matId: f32 = _arg_matId;
    var phase: f32 = _arg_phase;
    var ao: f32 = calcAO(p, n);
    var albedo: vec3f = vec3f(0.058, 0.048, 0.044);
    var rough: f32 = 0.50;
    var wet: f32 = 0.0;
    var f0: f32 = 0.04;
if ((matId < 1.5)) {
        var fi: FloorInfo = evalFloor(p.xz, phase);
    n = fi.normal;
    wet = fi.wetness;
        var stoneCol: vec3f = (vec3f(0.052, 0.048, 0.047) * fi.slabTone);
    albedo = mix(stoneCol, vec3f(0.011, 0.010, 0.011), fi.grout);
    albedo *= mix(1.0, 0.42, wet);
    rough = mix(0.46, 0.035, wet);
    f0 = mix(0.04, 0.16, wet);
}
else {
    if ((matId < 2.5)) {
            var grain: f32 = fbm2(((p.xz * 4.5) + (p.y * 2.8)));
        albedo = (vec3f(0.048, 0.040, 0.036) * (0.68 + (0.52 * grain)));
        rough = 0.44;
    }
    else {
        if ((matId < 3.5)) {
                var ang: f32 = atan2(p.z, (abs(p.x) - PILLAR_X));
                var grain: f32 = fbm2(vec2f((ang * 3.0), (p.y * 4.2)));
            albedo = (vec3f(0.042, 0.032, 0.028) * (0.65 + (0.58 * grain)));
            rough = (0.19 + (0.15 * grain));
            f0 = 0.085;
        }
        else {
                var tier: f32 = smoothstep(0.45, 0.55, sin((p.y * 5.2)));
            albedo = (vec3f(0.018, 0.016, 0.020) * (0.55 + (0.45 * tier)));
            rough = 0.68;
        }
    }
}
if ((_uniforms.light_mode == 1)) {
    albedo = ((vec3f(dot(albedo, vec3f(0.333))) * 3.4) + vec3f(0.08));
        var lKey: vec3f = normalize(vec3f(0.35, 0.78, (-0.52)));
        var lFill: vec3f = normalize(vec3f((-0.65), 0.35, (-0.45)));
        var lRim: vec3f = normalize(vec3f(0.0, 0.25, 0.97));
        var ndl1: f32 = max(dot(n, lKey), 0.0);
        var ndl2: f32 = max(dot(n, lFill), 0.0);
        var h1: vec3f = normalize((lKey + v));
        var spec1: f32 = pow(max(dot(n, h1), 0.0), mix(14.0, 96.0, (1.0 - rough)));
        var rim: f32 = (pow((1.0 - max(dot(n, v), 0.0)), 3.0) * max(dot(n, lRim), 0.0));
        var shade: f32 = (((((0.14 + (0.68 * ndl1)) + (0.22 * ndl2)) * ao) + (0.35 * spec1)) + (0.22 * rim));
    return (((vec3f(shade) * albedo) * 1.45) + vec3f((0.035 * ao)));
}
    var col: vec3f = vec3f(0.0);
    var zNearest: f32 = max(DZ, (round((p.z / DZ)) * DZ));
    var surgeNear: f32 = flameWave(zNearest, phase);
    var firePower: f32 = (0.68 + (1.32 * surgeNear));
    var fireCol: vec3f = mix(vec3f(1.55, 0.38, 0.045), vec3f(2.45, 0.98, 0.16), surgeNear);
for (var s: i32 = 0; (s < 2); s++) {
        var side: f32 = select(1.0, (-1.0), (s == 0));
        var lPos: vec3f = vec3f((side * (PILLAR_X + 0.22)), (3.60 + (0.45 * surgeNear)), zNearest);
        var lVec: vec3f = (lPos - p);
        var dist2: f32 = (dot(lVec, lVec) + 0.80);
        var lDir: vec3f = normalize(lVec);
        var atten: f32 = ((firePower * 3.3) / dist2);
        var ndl: f32 = max(dot(n, lDir), 0.0);
        var h: vec3f = normalize((lDir + v));
        var shininess: f32 = mix(14.0, 140.0, (1.0 - rough));
        var spec: f32 = (pow(max(dot(n, h), 0.0), shininess) * (0.28 + (0.72 * (1.0 - rough))));
        var fres: f32 = (f0 + ((1.0 - f0) * pow((1.0 - max(dot(n, v), 0.0)), 4.0)));
    col += (((((albedo * ndl) * 1.15) + vec3f(((spec * fres) * 1.55))) * fireCol) * atten);
}
{
    var side: f32 = select((-1.0), 1.0, (p.x >= 0.0));
    var bPos: vec3f = vec3f((side * (PILLAR_X - 0.60)), 0.24, zNearest);
    var bVec: vec3f = (bPos - p);
    var bDist2: f32 = (dot(bVec, bVec) + 0.35);
    var bDir: vec3f = normalize(bVec);
    var bNdl: f32 = max(dot(n, bDir), 0.0);
col += ((((albedo * bNdl) * vec3f(1.65, 0.44, 0.05)) * (0.42 + (0.48 * surgeNear))) / bDist2);
}
{
    var fDir: vec3f = normalize(vec3f(0.0, 0.14, 1.0));
    var ndlF: f32 = max(dot(n, fDir), 0.0);
    var hF: vec3f = normalize((fDir + v));
    var specF: f32 = pow(max(dot(n, hF), 0.0), mix(18.0, 130.0, (1.0 - rough)));
    var fres: f32 = (f0 + ((1.0 - f0) * pow((1.0 - max(dot(n, v), 0.0)), 4.0)));
    var backBoost: f32 = select(0.85, 3.1, (_uniforms.light_mode == 3));
    var furnaceCol: vec3f = (vec3f(1.45, 0.68, 0.18) * backBoost);
col += ((((albedo * ndlF) * 0.32) + vec3f(((specF * fres) * 0.90))) * furnaceCol);
if (((matId > 2.5) && (matId < 3.5))) {
        var rim: f32 = pow((1.0 - max(dot(n, v), 0.0)), 2.5);
        var rimBoost: f32 = select(1.35, 2.55, (_uniforms.light_mode == 3));
        var grooveCatch: f32 = (0.42 + (0.58 * max(0.0, ((n.y * 0.55) + (abs(n.x) * 0.45)))));
    col += (((((fireCol * rim) * rimBoost) * grooveCatch) * (0.48 + (0.52 * surgeNear))) * ao);
}
}
if ((_uniforms.light_mode == 2)) {
    col *= 0.38;
        var gDir: vec3f = normalize(vec3f(0.88, 0.25, (-0.40)));
        var gNdl: f32 = max(dot(n, gDir), 0.0);
        var gH: vec3f = normalize((gDir + v));
        var gSpec: f32 = pow(max(dot(n, gH), 0.0), mix(18.0, 96.0, (1.0 - rough)));
    col += ((((albedo * gNdl) * 2.5) + vec3f((gSpec * 0.65))) * vec3f(1.55, 0.88, 0.42));
}
if (((matId < 1.5) && (wet > 0.02))) {
        var rDir: vec3f = reflect((-v), n);
    rDir = vec3f((rDir).x, max(rDir.y, 0.015), (rDir).z);
        var reflFire: vec3f = vec3f(0.0);
        var reflT: f32 = 1.0;
        var emScale: f32 = select(1.05, 0.55, (_uniforms.light_mode == 2));
        var _t8 = renderFlameCorridors((p + (n * 0.03)), rDir, 26.0, phase, 26, 1.45, emScale, reflFire, reflT);
    reflFire = _t8.accumCol;
    reflT = _t8.trans;
        var vpAlign: f32 = pow(max(dot(rDir, normalize(vec3f(0.0, 0.04, 1.0))), 0.0), 16.0);
        var reflBg: vec3f = (vec3f(0.008, 0.005, 0.006) + (vec3f(1.25, 0.55, 0.14) * vpAlign));
        var reflCol: vec3f = (reflFire + (reflT * reflBg));
        var fres: f32 = (f0 + ((1.0 - f0) * pow((1.0 - max(dot(n, v), 0.0)), 3.2)));
    col += ((reflCol * fres) * (0.14 + (1.35 * wet)));
}
    var amb: vec3f = (vec3f(0.006, 0.0048, 0.0058) * (0.45 + (0.55 * ao)));
col = ((col * ao) + amb);
return col;
}

fn acesTonemap(_arg_x: vec3f) -> vec3f {
    var x: vec3f = _arg_x;
    let a: f32 = 2.51;
    let b: f32 = 0.03;
    let c: f32 = 2.43;
    let d: f32 = 0.59;
    let e: f32 = 0.14;
return clamp(((x * ((a * x) + b)) / ((x * ((c * x) + d)) + e)), vec3f(0.0), vec3f(1.0));
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let _fc = vec2f(frag_coord.x, _uniforms.res.y - frag_coord.y);
    var uv: vec2f = (((2.0 * _fc.xy) - _uniforms.res.xy) / _uniforms.res.y);
    var phase: f32 = fract((_uniforms.time / PERIOD));
    var ro: vec3f;
    var ta: vec3f;
    var focal: f32;
if ((_uniforms.cam_mode == 1)) {
    ro = vec3f(0.28, 1.56, 0.12);
    ta = vec3f(2.38, 1.92, 2.68);
    focal = 1.90;
}
else {
    ro = vec3f(0.0, 1.22, (-1.18));
    ta = vec3f(0.0, 1.38, 12.0);
    focal = 1.25;
}
    var cw: vec3f = normalize((ta - ro));
    var cu: vec3f = normalize(cross(cw, vec3f(0.0, 1.0, 0.0)));
    var cv: vec3f = cross(cu, cw);
    var rd: vec3f = normalize((((uv.x * cu) + (uv.y * cv)) + (focal * cw)));
    var t: f32 = 0.0;
    var matId: f32 = (-1.0);
    let MAX_DIST: f32 = 40.0;
for (var i: i32 = 0; (i < 72); i++) {
        var p: vec3f = (ro + (rd * t));
        var h: vec2f = mapScene(p);
    if ((h.x < (0.0018 * (1.0 + (t * 0.25))))) {
        matId = h.y;
        break;
    }
    t += (h.x * 0.85);
    if ((t > MAX_DIST)) {
        break;
    }
}
    var vpAlign: f32 = max(dot(rd, normalize(vec3f(0.0, 0.01, 1.0))), 0.0);
    var vpGlow1: f32 = pow(vpAlign, 20.0);
    var vpGlow2: f32 = pow(vpAlign, 72.0);
    var waveBgPulse: f32 = (0.88 + (0.12 * sin((TAU * phase))));
    var bgCol: vec3f;
if ((_uniforms.light_mode == 1)) {
    bgCol = vec3f(((0.14 + (0.22 * vpGlow1)) + (0.14 * smoothstep((-0.3), 0.5, (-rd.y)))));
}
else {
        var skyTop: vec3f = vec3f(0.0035, 0.0030, 0.0040);
        var skyLow: vec3f = vec3f(0.018, 0.008, 0.005);
    bgCol = mix(skyLow, skyTop, smoothstep((-0.02), 0.38, rd.y));
        var skyUV: vec2f = (rd.xy / (rd.z + 0.65));
        var skyN: f32 = fbm2(((skyUV * 3.6) + (vec2f(sin((TAU * phase)), cos((TAU * phase))) * 0.14)));
    bgCol += (((vec3f(0.028, 0.010, 0.004) * skyN) * smoothstep((-0.05), 0.32, rd.y)) * smoothstep(0.62, 0.08, rd.y));
        var backMult: f32 = select(select(1.0, 0.55, (_uniforms.light_mode == 2)), 1.85, (_uniforms.light_mode == 3));
    bgCol += ((((vec3f(0.75, 0.28, 0.05) * vpGlow1) + (vec3f(1.65, 0.88, 0.24) * vpGlow2)) * waveBgPulse) * backMult);
}
    var surfCol: vec3f = bgCol;
    var tHit: f32 = select(MAX_DIST, t, (matId > 0.0));
if ((matId > 0.0)) {
        var p: vec3f = (ro + (rd * t));
        var n: vec3f = calcNormal(p);
    surfCol = shadeSurface(p, n, (-rd), matId, phase);
        var fogAmt: f32 = (1.0 - exp((((-t) * t) * 0.0018)));
        var fogCol: vec3f = select((vec3f(0.04, 0.018, 0.008) + ((vec3f(1.25, 0.54, 0.12) * vpGlow1) * waveBgPulse)), vec3f((0.22 + (0.16 * vpGlow1))), (_uniforms.light_mode == 1));
    surfCol = mix(surfCol, fogCol, clamp(fogAmt, 0.0, 0.90));
}
    var flameCol: vec3f = vec3f(0.0);
    var flameTrans: f32 = 1.0;
    var emScale: f32 = select(select(1.04, 0.90, (_uniforms.light_mode == 3)), 0.58, (_uniforms.light_mode == 2));
    var volSteps: i32 = select(52, 56, (_uniforms.cam_mode == 1));
    var stepScale: f32 = select(1.0, 0.85, (_uniforms.cam_mode == 1));
    var _t9 = renderFlameCorridors(ro, rd, tHit, phase, volSteps, stepScale, emScale, flameCol, flameTrans);
flameCol = _t9.accumCol;
flameTrans = _t9.trans;
    var col: vec3f = ((surfCol * flameTrans) + flameCol);
if ((_uniforms.light_mode != 1)) {
        var emberScale: f32 = select(1.0, 0.55, (_uniforms.light_mode == 2));
    col += (renderEmbers(uv, phase) * emberScale);
}
    var exposure: f32 = select(0.74, 0.92, (_uniforms.light_mode == 1));
col = acesTonemap((col * exposure));
    var floorLift: f32 = select(0.0014, 0.008, (_uniforms.light_mode == 1));
col = ((col * 0.98) + floorLift);
    var vig: f32 = (1.0 - (0.16 * dot((uv * vec2f(0.75, 0.85)), (uv * vec2f(0.75, 0.85)))));
col *= clamp(vig, 0.76, 1.0);
col = pow(clamp(col, vec3f(0.0), vec3f(1.0)), vec3f((1.0 / 2.2)));
if ((_uniforms.light_mode == 1)) {
        var g: f32 = dot(col, vec3f(0.2126, 0.7152, 0.0722));
    col = vec3f(g);
}
return vec4f(col, 1.0);
}

