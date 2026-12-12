// Ported from vfx_animated/lib/02_orbiting_elemental_trinity_rings.glsl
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

struct Res_evalVolumetricStreams {
    ret: vec4f,
    trans: f32,
};

const PI: f32 = 3.14159265359;

const TAU: f32 = 6.28318530718;

var<private> gPhase: f32;

var<private> gLoop: f32;

var<private> gR1: mat3x3f;
var<private> gR2: mat3x3f;
var<private> gR3: mat3x3f;

var<private> gC1: vec3f;
var<private> gC2: vec3f;
var<private> gC3: vec3f;

var<private> gCrysPos: vec3f;

var<private> gCrysRot: mat2x2f;

fn rot2(_arg_a: f32) -> mat2x2f {
    var a: f32 = _arg_a;
    var c: f32 = cos(a);
    var s: f32 = sin(a);
return mat2x2f(c, (-s), s, c);
}

fn rotX(_arg_a: f32) -> mat3x3f {
    var a: f32 = _arg_a;
    var c: f32 = cos(a);
    var s: f32 = sin(a);
return mat3x3f(1.0, 0.0, 0.0, 0.0, c, s, 0.0, (-s), c);
}

fn rotZ(_arg_a: f32) -> mat3x3f {
    var a: f32 = _arg_a;
    var c: f32 = cos(a);
    var s: f32 = sin(a);
return mat3x3f(c, s, 0.0, (-s), c, 0.0, 0.0, 0.0, 1.0);
}

fn smin(_arg_a: f32, _arg_b: f32, _arg_k: f32) -> f32 {
    var a: f32 = _arg_a;
    var b: f32 = _arg_b;
    var k: f32 = _arg_k;
    var h: f32 = (max((k - abs((a - b))), 0.0) / k);
return (min(a, b) - (((h * h) * k) * 0.25));
}

fn smax(_arg_a: f32, _arg_b: f32, _arg_k: f32) -> f32 {
    var a: f32 = _arg_a;
    var b: f32 = _arg_b;
    var k: f32 = _arg_k;
return (-smin((-a), (-b), k));
}

fn sdBox2(_arg_p: vec2f, _arg_b: vec2f, _arg_r: f32) -> f32 {
    var p: vec2f = _arg_p;
    var b: vec2f = _arg_b;
    var r: f32 = _arg_r;
    var d: vec2f = (abs(p) - b);
return ((length(max(d, vec2f(0.0))) + min(max(d.x, d.y), 0.0)) - r);
}

fn triWave(_arg_x: f32) -> f32 {
    var x: f32 = _arg_x;
return ((abs(((fract((x / TAU)) * 2.0) - 1.0)) * 2.0) - 1.0);
}

fn hash21(_arg_p: vec2f) -> f32 {
    var p: vec2f = _arg_p;
p = fract((p * vec2f(123.34, 456.21)));
p += dot(p, (p + 45.32));
return fract((p.x * p.y));
}

fn vnoise2(_arg_p: vec2f) -> f32 {
    var p: vec2f = _arg_p;
    var i: vec2f = floor(p);
    var f: vec2f = fract(p);
f = ((f * f) * (3.0 - (2.0 * f)));
    var a: f32 = hash21(i);
    var b: f32 = hash21((i + vec2f(1.0, 0.0)));
    var c: f32 = hash21((i + vec2f(0.0, 1.0)));
    var d: f32 = hash21((i + vec2f(1.0, 1.0)));
return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

fn gyroid(_arg_p: vec3f) -> f32 {
    var p: vec3f = _arg_p;
return dot(sin(p), cos(p.yzx));
}

fn fbmCurl(_arg_p: vec3f) -> f32 {
    var p: vec3f = _arg_p;
    var w: vec3f = vec3f(gyroid(p), gyroid((p + vec3f(1.7, 3.1, 2.3))), gyroid((p - vec3f(2.4, 1.3, 3.7))));
p += (0.45 * w);
    var v: f32 = 0.0;
    var a: f32 = 0.54;
    let mRot: mat3x3f = mat3x3f(0.80, 0.48, 0.36, (-0.60), 0.64, 0.48, 0.00, (-0.60), 0.80);
for (var i: i32 = 0; (i < 3); i++) {
    v += (a * gyroid(p));
    p = (((mRot * p) * 2.05) + vec3f(1.3, 2.7, 0.9));
    a *= 0.48;
}
return v;
}

fn fbmLace(_arg_p: vec3f) -> f32 {
    var p: vec3f = _arg_p;
    var g1: f32 = (1.0 - abs((gyroid(p) * 0.65)));
p = ((p * 2.15) + vec3f(1.9, (-2.3), 1.1));
    var g2: f32 = (1.0 - abs((gyroid(p) * 0.65)));
return clamp(((g1 * 0.60) + (g2 * 0.40)), 0.0, 1.0);
}

fn setupRig() {
gPhase = fract((_uniforms.time / 3.0));
gLoop = (gPhase * TAU);
gCrysPos = vec3f(0.0, (0.02 + (0.045 * sin(gLoop))), 0.0);
gCrysRot = rot2(gLoop);
gC1 = vec3f(0.0, (0.74 + (0.04 * sin(gLoop))), 0.0);
    var r1x: f32 = (0.25 + (0.08 * cos(gLoop)));
    var r1z: f32 = ((-0.14) + (0.10 * sin(gLoop)));
gR1 = (rotZ((-r1z)) * rotX(r1x));
gC2 = vec3f(0.0, (0.04 + (0.03 * cos(gLoop))), 0.0);
    var r2x: f32 = ((-0.32) + (0.12 * sin(gLoop)));
    var r2z: f32 = (0.42 - (0.14 * cos(gLoop)));
gR2 = (rotZ((-r2z)) * rotX(r2x));
gC3 = vec3f(0.0, ((-0.80) + (0.04 * sin((gLoop + 2.094395)))), 0.0);
    var r3x: f32 = ((-0.27) - (0.07 * cos((gLoop + 1.047198))));
    var r3z: f32 = (0.15 + (0.10 * sin((gLoop + 1.047198))));
gR3 = (rotZ((-r3z)) * rotX(r3x));
}

fn sdCrystal(_arg_p: vec3f) -> f32 {
    var p: vec3f = _arg_p;
    var q: vec3f = (p - gCrysPos);
q = vec3f(((gCrysRot * q.xz)).x, (q).y, ((gCrysRot * q.xz)).y);
    var ay: f32 = abs(q.y);
    let h1: vec2f = vec2f(1.0, 0.0);
    let h2: vec2f = vec2f(0.5, 0.8660254);
    let h3: vec2f = vec2f((-0.5), 0.8660254);
    var hexR: f32 = max(abs(dot(q.xz, h1)), max(abs(dot(q.xz, h2)), abs(dot(q.xz, h3))));
    var qRot: vec2f = vec2f(((q.x * 0.8660254) - (q.z * 0.5)), ((q.x * 0.5) + (q.z * 0.8660254)));
    var hexR2: f32 = max(abs(dot(qRot, h1)), max(abs(dot(qRot, h2)), abs(dot(qRot, h3))));
    var dPrism: f32 = (hexR - 0.255);
    var dPyr: f32 = (((hexR * 0.76822) + ((ay - 0.255) * 0.64018)) - (0.255 * 0.76822));
    var dCrown: f32 = (((hexR2 * 0.83205) + ((ay - 0.205) * 0.55470)) - (0.266 * 0.83205));
    var dBelt: f32 = (hexR2 - 0.266);
    var d: f32 = smax(dPrism, dPyr, 0.003);
d = smax(d, dCrown, 0.0025);
d = smax(d, dBelt, 0.0025);
return d;
}

fn sdRing1(_arg_p: vec3f) -> vec2f {
    var p: vec3f = _arg_p;
    var q: vec3f = (gR1 * (p - gC1));
    var r: f32 = length(q.xz);
    var cp: vec2f = vec2f((r - 1.62), q.y);
    var bound: f32 = (length(cp) - 0.44);
if ((bound > 0.24)) {
    return vec2f(bound, 11.0);
}
    var dRim: f32 = sdBox2((cp - vec2f((-0.105), (-0.020))), vec2f(0.011, 0.030), 0.004);
if ((_uniforms.light_mode != 1)) {
    return vec2f(dRim, 11.0);
}
    var th: f32 = atan2(q.z, q.x);
    var thSpin: f32 = (th - (1.0 * gLoop));
    var wCoord: vec3f = vec3f((cos(thSpin) * 2.8), (sin(thSpin) * 2.8), ((cp.y * 4.5) + (cp.x * 3.0)));
    var turb: f32 = fbmCurl(wCoord);
    var swell: f32 = (0.5 + (0.5 * sin((((th * 4.0) - (2.0 * gLoop)) + (0.7 * turb)))));
    var wp: vec2f = (cp - vec2f(((0.055 + (0.050 * swell)) + (0.035 * turb)), ((0.025 + (0.055 * swell)) + (0.028 * turb))));
wp = (rot2(((-0.26) + (0.16 * swell))) * wp);
    var dWave: f32 = ((sdBox2(wp, vec2f((0.140 + (0.032 * swell)), (0.042 + (0.020 * swell))), 0.024) - (0.022 * turb)) * 0.52);
if ((dRim < dWave)) {
    return vec2f(dRim, 11.0);
}
return vec2f(dWave, 2.0);
}

fn sdRing2(_arg_p: vec3f) -> vec2f {
    var p: vec3f = _arg_p;
    var q: vec3f = (gR2 * (p - gC2));
    var r: f32 = length(q.xz);
    var cp: vec2f = vec2f((r - 1.18), q.y);
    var bound: f32 = (length(cp) - 0.42);
if ((bound > 0.22)) {
    return vec2f(bound, 12.0);
}
    var dRim: f32 = sdBox2((cp - vec2f((-0.075), (-0.015))), vec2f(0.009, 0.026), 0.003);
if ((_uniforms.light_mode != 1)) {
    return vec2f(dRim, 12.0);
}
    var th: f32 = atan2(q.z, q.x);
    var thSpin: f32 = (th + (1.0 * gLoop));
    var fCoord: vec3f = vec3f((cos(thSpin) * 3.2), (sin(thSpin) * 3.2), (cp.y * 5.0));
    var turb: f32 = fbmCurl(fCoord);
    var tongue: f32 = pow((0.5 + (0.5 * sin((((th * 5.0) + (2.0 * gLoop)) + (0.9 * turb))))), 1.6);
    var fp: vec2f = (cp - vec2f((0.040 + (0.030 * tongue)), ((0.045 * tongue) + (0.025 * turb))));
fp = (rot2((0.18 - (0.16 * tongue))) * fp);
    var dFire: f32 = ((sdBox2(fp, vec2f((0.115 + (0.028 * tongue)), (0.040 + (0.075 * tongue))), 0.018) - (0.024 * turb)) * 0.52);
if ((dRim < dFire)) {
    return vec2f(dRim, 12.0);
}
return vec2f(dFire, 3.0);
}

fn sdRing3(_arg_p: vec3f) -> vec2f {
    var p: vec3f = _arg_p;
    var q: vec3f = (gR3 * (p - gC3));
    var r: f32 = length(q.xz);
    var cp: vec2f = vec2f((r - 1.74), q.y);
    var bound: f32 = (length(cp) - 0.42);
if ((bound > 0.22)) {
    return vec2f(bound, 13.0);
}
    var dRim: f32 = sdBox2((cp - vec2f((-0.105), 0.010)), vec2f(0.010, 0.028), 0.003);
if ((_uniforms.light_mode != 1)) {
    return vec2f(dRim, 13.0);
}
    var th: f32 = atan2(q.z, q.x);
    var thSpin: f32 = (th - (1.0 * gLoop));
    var eCoord: vec3f = vec3f((cos(thSpin) * 3.0), (sin(thSpin) * 3.0), ((cp.y * 4.5) + (cp.x * 3.0)));
    var turb: f32 = fbmCurl(eCoord);
    var gust: f32 = (0.5 + (0.5 * sin((((th * 4.0) - (2.0 * gLoop)) + (0.6 * turb)))));
    var ep: vec2f = (cp - vec2f((0.055 + (0.032 * gust)), (0.020 * turb)));
ep = (rot2((0.24 + (0.12 * gust))) * ep);
    var dWind: f32 = ((sdBox2(ep, vec2f((0.135 + (0.030 * gust)), (0.038 + (0.016 * gust))), 0.016) - (0.020 * turb)) * 0.55);
if ((dRim < dWind)) {
    return vec2f(dRim, 13.0);
}
return vec2f(dWind, 4.0);
}

fn sdFloor(_arg_p: vec3f) -> f32 {
    var p: vec3f = _arg_p;
    var yFloor: f32 = (-1.82);
    var d: f32 = (p.y - yFloor);
if ((d < 0.16)) {
        var r: f32 = length(p.xz);
        var a: f32 = atan2(p.z, p.x);
        var g1: f32 = abs((r - 1.15));
        var g2: f32 = abs((r - 1.94));
        var g3: f32 = abs((r - 2.74));
        var g4: f32 = abs((r - 3.62));
        var groove: f32 = smoothstep(0.034, 0.007, min(min(g1, g2), min(g3, g4)));
        var rad: f32 = (abs(sin((a * 6.0))) * r);
        var seam: f32 = (smoothstep(0.026, 0.006, rad) * smoothstep(1.12, 1.28, r));
    d += (0.012 * max(groove, (seam * 0.72)));
}
return d;
}

fn mapScene(_arg_p: vec3f) -> vec2f {
    var p: vec3f = _arg_p;
    var res: vec2f = vec2f(sdFloor(p), 5.0);
    var dC: f32 = sdCrystal(p);
if ((dC < res.x)) {
    res = vec2f(dC, 1.0);
}
    var d1: vec2f = sdRing1(p);
if ((d1.x < res.x)) {
    res = d1;
}
    var d2: vec2f = sdRing2(p);
if ((d2.x < res.x)) {
    res = d2;
}
    var d3: vec2f = sdRing3(p);
if ((d3.x < res.x)) {
    res = d3;
}
return res;
}

fn mapDist(_arg_p: vec3f) -> f32 {
    var p: vec3f = _arg_p;
    var d: f32 = sdFloor(p);
d = min(d, sdCrystal(p));
d = min(d, sdRing1(p).x);
d = min(d, sdRing2(p).x);
d = min(d, sdRing3(p).x);
return d;
}

fn calcNormal(_arg_p: vec3f) -> vec3f {
    var p: vec3f = _arg_p;
    let h: f32 = 0.0014;
    let k: vec2f = vec2f(1.0, (-1.0));
return normalize(((((k.xyy * mapDist((p + (k.xyy * h)))) + (k.yyx * mapDist((p + (k.yyx * h))))) + (k.yxy * mapDist((p + (k.yxy * h))))) + (k.xxx * mapDist((p + (k.xxx * h))))));
}

fn calcAO(_arg_p: vec3f, _arg_n: vec3f) -> f32 {
    var p: vec3f = _arg_p;
    var n: vec3f = _arg_n;
    var occ: f32 = 0.0;
    var sca: f32 = 1.0;
for (var i: i32 = 0; (i < 4); i++) {
        var h: f32 = (0.03 + (0.085 * f32(i)));
        var d: f32 = mapDist((p + (n * h)));
    occ += ((h - d) * sca);
    sca *= 0.65;
}
return clamp((1.0 - (2.6 * occ)), 0.12, 1.0);
}

fn calcShadow(_arg_ro: vec3f, _arg_rd: vec3f, _arg_maxT: f32) -> f32 {
    var ro: vec3f = _arg_ro;
    var rd: vec3f = _arg_rd;
    var maxT: f32 = _arg_maxT;
    var res: f32 = 1.0;
    var t: f32 = 0.05;
for (var i: i32 = 0; (i < 24); i++) {
        var h: f32 = mapDist((ro + (rd * t)));
    res = min(res, ((7.0 * h) / t));
    t += clamp(h, 0.04, 0.35);
    if (((res < 0.02) || (t > maxT))) {
        break;
    }
}
return clamp(res, 0.0, 1.0);
}

fn evalVolumetricStreams(_arg_p: vec3f, _arg_trans: f32) -> Res_evalVolumetricStreams {
    var p: vec3f = _arg_p;
    var trans: f32 = _arg_trans;
    var acc: vec3f = vec3f(0.0);
    var maxStep: f32 = 0.36;
    var dC: f32 = length((p - gCrysPos));
if ((dC < 0.90)) {
        var pulse: f32 = (0.90 + (0.10 * sin((gLoop * 2.0))));
    acc += (((vec3f(0.16, 0.68, 1.00) * exp(((-dC) * 6.2))) * 0.34) * pulse);
}
    var q1: vec3f = (gR1 * (p - gC1));
    var cp1: vec2f = vec2f((length(q1.xz) - 1.62), q1.y);
    var d1: f32 = length(cp1);
if ((d1 < 0.56)) {
    maxStep = min(maxStep, select(0.044, 0.024, (d1 < 0.36)));
        var th: f32 = atan2(q1.z, q1.x);
        var thSpin: f32 = (th - (1.0 * gLoop));
        var wCoord: vec3f = vec3f((cos(thSpin) * 3.4), (sin(thSpin) * 3.4), ((cp1.y * 4.8) + (cp1.x * 3.4)));
        var wTurb: f32 = fbmCurl(wCoord);
        var swell: f32 = (0.5 + (0.5 * sin((((th * 4.0) - (2.0 * gLoop)) + (0.85 * wTurb)))));
        var wp: vec2f = (cp1 - vec2f(((0.085 + (0.055 * swell)) + (0.040 * wTurb)), ((0.025 + (0.065 * swell)) + (0.032 * wTurb))));
    wp = (rot2(((-0.28) + (0.18 * swell))) * wp);
        var barrelD: f32 = (length((wp * vec2f(1.0, 2.35))) - (0.145 + (0.035 * swell)));
        var liquidEnv: f32 = (exp(((-max(barrelD, 0.0)) * 18.0)) * smoothstep((-0.11), 0.02, cp1.x));
        var waveBody: f32 = smoothstep(0.08, 0.72, (liquidEnv * (0.78 + (0.52 * wTurb))));
        var foamCoord: vec3f = vec3f((cos(thSpin) * 7.5), (sin(thSpin) * 7.5), ((cp1.y * 13.0) + (cp1.x * 9.5)));
        var lace: f32 = fbmLace(foamCoord);
        var crestZone: f32 = (smoothstep((-0.02), 0.14, (cp1.y + (0.06 * swell))) * exp(((-abs(barrelD)) * 26.0)));
        var foam: f32 = ((pow(lace, 2.6) * (0.35 + (0.65 * crestZone))) * smoothstep((-0.06), 0.06, cp1.x));
        var deepCobalt: vec3f = vec3f(0.012, 0.12, 0.58);
        var vividAzure: vec3f = vec3f(0.06, 0.58, 1.00);
        var seafoam: vec3f = vec3f(0.84, 0.96, 1.00);
        var sheet: f32 = clamp(((0.45 + (0.55 * wTurb)) + (0.30 * crestZone)), 0.0, 1.0);
        var wCol: vec3f = mix(deepCobalt, vividAzure, sheet);
    wCol = mix(wCol, seafoam, clamp((foam * 1.15), 0.0, 0.92));
        var wEmit: f32 = ((waveBody * (0.85 + (0.95 * sheet))) + (foam * 2.2));
    acc += ((wCol * wEmit) * trans);
    trans *= exp(((-waveBody) * 0.065));
}
    var q2: vec3f = (gR2 * (p - gC2));
    var cp2: vec2f = vec2f((length(q2.xz) - 1.18), q2.y);
    var d2: f32 = length(cp2);
if ((d2 < 0.56)) {
    maxStep = min(maxStep, 0.028);
        var th: f32 = atan2(q2.z, q2.x);
        var thSpin: f32 = (th + (1.0 * gLoop));
        var fCoord: vec3f = vec3f((cos(thSpin) * 4.0), (sin(thSpin) * 4.0), ((cp2.y * 4.6) - (0.60 * cp2.x)));
        var turb: f32 = fbmCurl(fCoord);
        var fine: f32 = gyroid(((fCoord * 2.6) + vec3f(0.0, (2.0 * sin(gLoop)), (2.0 * cos(gLoop)))));
        var yRise: f32 = (cp2.y + 0.05);
        var flameH: f32 = ((0.22 + (0.22 * (0.5 + (0.5 * turb)))) + (0.08 * fine));
        var yNorm: f32 = clamp((yRise / max(flameH, 0.08)), 0.0, 1.4);
        var radCenter: f32 = ((0.040 + (0.105 * yNorm)) + ((0.055 * turb) * yNorm));
        var radHalfW: f32 = mix(0.105, 0.028, clamp(yNorm, 0.0, 1.0));
        var radD: f32 = (abs((cp2.x - radCenter)) / max(radHalfW, 0.02));
        var baseEnv: f32 = ((smoothstep((-0.07), 0.03, yRise) * smoothstep(1.22, 0.12, yNorm)) * exp((((-radD) * radD) * 1.75)));
        var dens: f32 = smoothstep(0.16, 0.78, (baseEnv * ((0.85 + (0.75 * turb)) + (0.32 * fine))));
        var coreBand: f32 = (exp(((-length((cp2 - vec2f(0.022, 0.008)))) * 24.0)) * (0.65 + (0.35 * turb)));
        var temp: f32 = clamp((((1.0 - (yNorm * 1.05)) + (0.28 * coreBand)) + (0.16 * fine)), 0.0, 1.0);
        var fCol: vec3f = mix(vec3f(0.72, 0.025, 0.004), vec3f(1.00, 0.22, 0.010), smoothstep(0.08, 0.52, temp));
    fCol = mix(fCol, vec3f(1.00, 0.60, 0.05), smoothstep(0.54, 0.86, temp));
    fCol = mix(fCol, vec3f(1.00, 0.90, 0.42), smoothstep(0.88, 0.99, temp));
        var emit: f32 = ((dens * 2.25) + (coreBand * 1.15));
    acc += ((fCol * emit) * trans);
    trans *= exp(((-dens) * 0.095));
}
    var q3: vec3f = (gR3 * (p - gC3));
    var cp3: vec2f = vec2f((length(q3.xz) - 1.74), q3.y);
    var d3: f32 = length(cp3);
if ((d3 < 0.54)) {
    maxStep = min(maxStep, select(0.042, 0.019, (d3 < 0.34)));
        var th: f32 = atan2(q3.z, q3.x);
        var thSpin: f32 = (th - (2.0 * gLoop));
        var wCoord: vec3f = vec3f((cos(thSpin) * 3.2), (sin(thSpin) * 3.2), ((cp3.y * 5.2) + (cp3.x * 3.5)));
        var wTurb: f32 = fbmCurl(wCoord);
        var wp3: vec2f = (cp3 - vec2f((0.075 + (0.035 * wTurb)), (0.025 * wTurb)));
    wp3 = (rot2(0.22) * wp3);
        var vortexEnv: f32 = (exp(((-length((wp3 * vec2f(1.0, 2.3)))) * 8.5)) * smoothstep((-0.10), 0.04, cp3.x));
        var windStreaks: f32 = smoothstep((-0.25), 0.75, (wTurb + (0.35 * sin((((th * 9.0) - (3.0 * gLoop)) + (cp3.x * 16.0))))));
        var vortexCol: vec3f = mix(vec3f(0.02, 0.44, 0.24), vec3f(0.14, 0.95, 0.56), windStreaks);
    acc += (((vortexCol * vortexEnv) * (0.75 + (1.35 * windStreaks))) * 1.45);
        var b1: vec2f = vec2f((((0.055 + (0.105 * triWave(((th * 6.0) - (3.0 * gLoop))))) + (0.048 * triWave(((th * 17.0) + (4.0 * gLoop))))) + (0.020 * triWave(((th * 35.0) - (5.0 * gLoop))))), (((0.010 + (0.090 * triWave((((th * 8.0) - (3.0 * gLoop)) + 1.1)))) + (0.038 * triWave(((th * 21.0) - (4.0 * gLoop))))) + (0.016 * triWave(((th * 43.0) + (3.0 * gLoop))))));
        var db1: f32 = length((cp3 - b1));
        var m1: f32 = (0.45 + (0.55 * smoothstep((-0.35), 0.45, (sin(((th * 2.0) - gLoop)) + (0.45 * sin(((th * 5.0) + (2.0 * gLoop))))))));
    acc += ((((vec3f(0.92, 1.00, 0.97) * exp(((-db1) * 76.0))) * 9.5) + ((vec3f(0.08, 1.00, 0.52) * exp(((-db1) * 20.0))) * 1.85)) * m1);
        var b2: vec2f = vec2f((((0.085 - (0.095 * triWave((((th * 7.0) + (2.0 * gLoop)) + 0.7)))) + (0.042 * triWave(((th * 19.0) - (3.0 * gLoop))))) + (0.018 * triWave(((th * 39.0) + (5.0 * gLoop))))), (((-0.015) - (0.075 * triWave(((th * 10.0) + (2.0 * gLoop))))) + (0.034 * triWave(((th * 23.0) + (4.0 * gLoop))))));
        var db2: f32 = length((cp3 - b2));
        var m2: f32 = (0.40 + (0.60 * smoothstep((-0.25), 0.50, (cos(((th * 3.0) - (2.0 * gLoop))) + (0.35 * sin(((th * 7.0) - gLoop)))))));
    acc += ((((vec3f(0.88, 1.00, 0.95) * exp(((-db2) * 74.0))) * 8.5) + ((vec3f(0.06, 0.98, 0.50) * exp(((-db2) * 19.0))) * 1.65)) * m2);
        var b3: vec2f = vec2f(((0.185 + (0.110 * triWave(((th * 11.0) - (4.0 * gLoop))))) + (0.045 * triWave(((th * 27.0) + (5.0 * gLoop))))), ((0.065 * triWave((((th * 13.0) - (3.0 * gLoop)) + 2.2))) + (0.028 * triWave(((th * 31.0) - (4.0 * gLoop))))));
        var db3: f32 = length((cp3 - b3));
        var m3: f32 = pow(max(0.0, sin((((th * 3.0) - (2.0 * gLoop)) + 0.6))), 1.8);
    acc += ((((vec3f(0.94, 1.00, 0.97) * exp(((-db3) * 82.0))) * 8.0) + ((vec3f(0.10, 1.00, 0.56) * exp(((-db3) * 22.0))) * 1.35)) * m3);
        var b4: vec2f = vec2f((((-0.025) + (0.060 * triWave(((th * 13.0) + (3.0 * gLoop))))) + (0.025 * triWave(((th * 29.0) - (4.0 * gLoop))))), (0.045 * triWave((((th * 9.0) + (3.0 * gLoop)) + 1.7))));
        var db4: f32 = length((cp3 - b4));
        var m4: f32 = pow(max(0.0, cos((((th * 4.0) + gLoop) - 0.5))), 2.0);
    acc += ((((vec3f(0.90, 1.00, 0.96) * exp(((-db4) * 85.0))) * 7.2) + ((vec3f(0.12, 1.00, 0.60) * exp(((-db4) * 24.0))) * 1.20)) * m4);
}
return Res_evalVolumetricStreams(vec4f(acc, maxStep), trans);
}

fn evalElementalSparks(_arg_ro: vec3f, _arg_rd: vec3f, _arg_maxT: f32) -> vec3f {
    var ro: vec3f = _arg_ro;
    var rd: vec3f = _arg_rd;
    var maxT: f32 = _arg_maxT;
    var col: vec3f = vec3f(0.0);
for (var i: i32 = 0; (i < 36); i++) {
        var fi: f32 = f32(i);
        var family: i32 = (i % 3);
        var seed: f32 = (fi * 1.6180339);
        var speed: f32 = select(select(2.0, (-1.0), (family == 1)), 1.0, (family == 0));
        var ang: f32 = ((fract(seed) * TAU) + (speed * gLoop));
        var rad: f32 = select(select((1.45 + (0.95 * fract((seed * 3.17)))), (1.05 + (1.15 * fract((seed * 3.17)))), (family == 0)), (1.42 + (0.68 * fract((seed * 3.17)))), (family == 1));
        var yBase: f32 = select(select(((-0.78) + (0.60 * sin((seed * 9.7)))), (0.14 + (0.85 * cos((seed * 5.1)))), (family == 0)), (0.68 + (0.58 * sin((seed * 7.3)))), (family == 1));
        var yPos: f32 = (yBase + (0.16 * sin((gLoop + (seed * TAU)))));
        var sp: vec3f = vec3f((cos(ang) * rad), yPos, (sin(ang) * rad));
        var tang: vec3f = normalize(vec3f(((-sin(ang)) * speed), (0.14 * cos((gLoop + (seed * TAU)))), (cos(ang) * speed)));
        var w: vec3f = (sp - ro);
        var tRay: f32 = dot(w, rd);
    if (((tRay < 0.25) || (tRay > maxT))) {
        continue;
    }
        var closest: vec3f = (ro + (rd * tRay));
        var diff: vec3f = (closest - sp);
        var streakLen: f32 = select(0.085, 0.022, (family == 1));
        var along: f32 = clamp(dot(diff, tang), (-streakLen), streakLen);
        var d: f32 = length((diff - (tang * along)));
        var core: f32 = exp(((-d) * 98.0));
        var halo: f32 = (exp(((-d) * 24.0)) * 0.18);
        var twinkle: f32 = (0.60 + (0.40 * sin(((gLoop * 3.0) + (fi * 2.7)))));
        var sCol: vec3f = select(select(vec3f(0.45, 1.00, 0.72), vec3f(0.65, 0.94, 1.00), (family == 1)), vec3f(1.00, 0.54, 0.12), (family == 0));
    col += ((sCol * ((core * 1.65) + halo)) * twinkle);
}
return col;
}

fn evalBackdrop(_arg_rd: vec3f) -> vec3f {
    var rd: vec3f = _arg_rd;
if ((_uniforms.light_mode == 1)) {
        var grad: f32 = (0.22 + (0.12 * clamp(((rd.y * 0.8) + 0.5), 0.0, 1.0)));
    return vec3f(grad);
}
    var up: f32 = clamp(((rd.y * 0.5) + 0.5), 0.0, 1.0);
    var col: vec3f = mix(vec3f(0.0026, 0.0038, 0.0058), vec3f(0.0012, 0.0018, 0.0032), up);
    var az: f32 = atan2(rd.z, rd.x);
    var tier1: f32 = smoothstep(0.16, 0.03, abs((rd.y + 0.03)));
    var tier2: f32 = smoothstep(0.12, 0.02, abs((rd.y - 0.18)));
    var pillars: f32 = (0.5 + (0.5 * cos((az * 24.0))));
col += ((vec3f(0.0032, 0.0044, 0.0066) * (tier1 + (0.6 * tier2))) * (0.35 + (0.65 * pillars)));
    var spotBand: f32 = smoothstep(0.16, 0.04, abs((rd.y - 0.36)));
    var spots: f32 = pow(max(0.0, cos(((az * 8.0) + 0.35))), 26.0);
col += ((vec3f(0.032, 0.044, 0.062) * spotBand) * spots);
    var centerGlow: f32 = exp(((-length((rd.xy - vec2f(0.0, (-0.02))))) * 3.0));
if ((_uniforms.light_mode == 3)) {
    col += (vec3f(0.14, 0.24, 0.38) * pow(centerGlow, 1.3));
}
else {
    if ((_uniforms.light_mode == 2)) {
        col += (vec3f(0.007, 0.011, 0.018) * centerGlow);
    }
    else {
        col += (vec3f(0.005, 0.011, 0.020) * centerGlow);
    }
}
return col;
}

fn acesTonemap(_arg_x: vec3f) -> vec3f {
    var x: vec3f = _arg_x;
    let a: f32 = 2.51;
    let b: f32 = 0.03;
    let c: f32 = 2.43;
    let d: f32 = 0.59;
    let e: f32 = 0.14;
    var y: vec3f = clamp(((x * ((a * x) + b)) / ((x * ((c * x) + d)) + e)), vec3f(0.0), vec3f(1.0));
return (y * 0.965);
}

fn shadeSurface(_arg_p: vec3f, _arg_n: vec3f, _arg_v: vec3f, _arg_matID: f32, _arg_tHit: f32) -> vec3f {
    var p: vec3f = _arg_p;
    var n: vec3f = _arg_n;
    var v: vec3f = _arg_v;
    var matID: f32 = _arg_matID;
    var tHit: f32 = _arg_tHit;
    var ao: f32 = calcAO(p, n);
    var keyDir: vec3f;
    var keyCol: vec3f;
    var fillDir: vec3f;
    var fillCol: vec3f;
    var rimDir: vec3f;
    var rimCol: vec3f;
if ((_uniforms.light_mode == 1)) {
    keyDir = normalize(vec3f(0.62, 0.72, 0.52));
    keyCol = vec3f(1.15);
    fillDir = normalize(vec3f((-0.75), 0.30, 0.45));
    fillCol = vec3f(0.36);
    rimDir = normalize(vec3f((-0.20), 0.55, (-0.82)));
    rimCol = vec3f(0.55);
}
else {
    if ((_uniforms.light_mode == 2)) {
        keyDir = normalize(vec3f(0.92, 0.22, 0.32));
        keyCol = vec3f(1.75, 1.52, 1.28);
        fillDir = normalize(vec3f((-0.70), 0.38, 0.50));
        fillCol = vec3f(0.12, 0.18, 0.28);
        rimDir = normalize(vec3f((-0.35), 0.50, (-0.80)));
        rimCol = vec3f(0.30, 0.50, 0.78);
    }
    else {
        if ((_uniforms.light_mode == 3)) {
            keyDir = normalize(vec3f(0.18, 0.42, (-0.89)));
            keyCol = vec3f(1.65, 1.80, 2.00);
            fillDir = normalize(vec3f(0.35, 0.45, 0.80));
            fillCol = vec3f(0.10, 0.15, 0.22);
            rimDir = normalize(vec3f((-0.28), 0.35, (-0.89)));
            rimCol = vec3f(0.95, 1.10, 1.35);
        }
        else {
            keyDir = normalize(vec3f(0.52, 0.78, 0.48));
            keyCol = vec3f(0.95, 1.02, 1.18);
            fillDir = normalize(vec3f((-0.68), 0.35, 0.52));
            fillCol = vec3f(0.14, 0.22, 0.36);
            rimDir = normalize(vec3f((-0.25), 0.55, (-0.80)));
            rimCol = vec3f(0.45, 0.70, 1.05);
        }
    }
}
    var sh: f32 = calcShadow((p + (n * 0.015)), keyDir, 5.5);
    var ndl: f32 = max(dot(n, keyDir), 0.0);
    var ndf: f32 = max(dot(n, fillDir), 0.0);
    var ndv: f32 = max(dot(n, v), 0.0);
    var fres: f32 = pow((1.0 - ndv), 3.8);
    var hKey: vec3f = normalize((keyDir + v));
    var hRim: vec3f = normalize((rimDir + v));
if ((_uniforms.light_mode == 1)) {
        var alb: f32 = 0.56;
        var specPow: f32 = 28.0;
        var specStr: f32 = 0.22;
    if ((matID < 1.5)) {
        alb = 0.76;
        specPow = 72.0;
        specStr = 0.42;
    }
    else {
        if ((matID > 10.5)) {
            alb = 0.38;
            specPow = 48.0;
            specStr = 0.32;
        }
        else {
            if ((matID > 4.5)) {
                alb = 0.44;
                specPow = 18.0;
                specStr = 0.12;
            }
            else {
                if ((matID < 2.5)) {
                    alb = 0.68;
                    specPow = 42.0;
                    specStr = 0.32;
                }
                else {
                    if ((matID < 3.5)) {
                        alb = 0.62;
                        specPow = 24.0;
                        specStr = 0.24;
                    }
                    else {
                        alb = 0.65;
                        specPow = 32.0;
                        specStr = 0.26;
                    }
                }
            }
        }
    }
        var diff: f32 = (alb * ((((ndl * sh) * keyCol.x) + (ndf * fillCol.x)) + (0.15 * ao)));
        var spec: f32 = ((pow(max(dot(n, hKey), 0.0), specPow) * specStr) * sh);
        var rim: f32 = ((fres * (0.26 + (0.48 * max(dot(n, rimDir), 0.0)))) * rimCol.x);
    return vec3f(((diff + spec) + rim));
}
    var emitScale: f32 = select(select(1.0, 0.85, (_uniforms.light_mode == 3)), 0.72, (_uniforms.light_mode == 2));
    var col: vec3f = vec3f(0.0);
if ((matID < 1.5)) {
        var pulse: f32 = (0.90 + (0.10 * sin((gLoop * 2.0))));
        var tAxis: vec3f = normalize(select(cross(n, vec3f(1.0, 0.0, 0.0)), cross(n, vec3f(0.0, 1.0, 0.0)), (abs(n.y) < 0.9)));
        var bAxis: vec3f = cross(n, tAxis);
        var edgeCurv: f32 = (length((n - calcNormal((p + (tAxis * 0.0045))))) + length((n - calcNormal((p + (bAxis * 0.0045))))));
        var bevelGlint: f32 = smoothstep(0.18, 0.75, edgeCurv);
        var rIn: vec3f = refract3((-v), n, (1.0 / 1.60));
        var pMid: vec3f = (p + (rIn * 0.16));
        var pFar: vec3f = (p + (rIn * 0.32));
        var coreDist: f32 = length(((pMid - (gCrysPos - vec3f(0.0, 0.06, 0.0))) * vec3f(2.2, 1.35, 2.2)));
        var coreGlow: f32 = (exp(((-coreDist) * 5.2)) * pulse);
        var qFar: vec3f = (pFar - gCrysPos);
    qFar = vec3f(((gCrysRot * qFar.xz)).x, (qFar).y, ((gCrysRot * qFar.xz)).y);
        var caustic: f32 = pow(abs((sin(((qFar.x * 18.0) + (qFar.y * 14.0))) * cos(((qFar.z * 18.0) - (qFar.y * 12.0))))), 2.2);
        var backFacet: f32 = smoothstep((-0.07), 0.015, sdCrystal(pFar));
        var dispPhase: f32 = ((dot(n, v) * 6.5) + (dot(rIn, vec3f(1.2, 2.1, (-1.6))) * 3.2));
        var prism: vec3f = (0.50 + (0.50 * cos((vec3f(0.0, 1.9, 3.8) + dispPhase))));
        var facetBase: vec3f = mix(vec3f(0.015, 0.055, 0.20), vec3f(0.12, 0.54, 0.98), ((pow(ndl, 1.3) * 0.85) + (ndf * 0.25)));
        var internalLight: vec3f = (mix(vec3f(0.08, 0.62, 1.00), vec3f(0.95, 0.99, 1.00), coreGlow) * (0.12 + (1.85 * coreGlow)));
    internalLight += ((prism * ((0.32 * caustic) + (0.42 * backFacet))) * emitScale);
        var spec: f32 = (pow(max(dot(n, hKey), 0.0), 160.0) * 3.0);
        var rimSpec: f32 = (pow(max(dot(n, hRim), 0.0), 72.0) * 1.5);
    col = ((facetBase * (0.50 + (0.50 * ao))) + (internalLight * emitScale));
    col += ((vec3f(0.45, 0.85, 1.00) * fres) * 1.15);
    col += (vec3f(0.96, 0.99, 1.00) * (((spec * sh) + rimSpec) + (bevelGlint * 0.85)));
    col += (((vec3f(1.00, 0.36, 0.08) * pow(max(dot(n, normalize(vec3f(0.7, 0.1, 0.5))), 0.0), 3.5)) * 0.42) * emitScale);
    col += (((vec3f(0.10, 0.95, 0.52) * pow(max((-n.y), 0.0), 2.4)) * 0.36) * emitScale);
    return col;
}
if ((matID < 2.5)) {
        var q1: vec3f = (gR1 * (p - gC1));
        var th: f32 = atan2(q1.z, q1.x);
        var thSpin: f32 = (th - (1.0 * gLoop));
        var cp1: vec2f = vec2f((length(q1.xz) - 1.62), q1.y);
        var foamCoord: vec3f = vec3f((cos(thSpin) * 6.5), (sin(thSpin) * 6.5), ((cp1.y * 12.0) + (cp1.x * 9.0)));
        var lace: f32 = fbmLace(foamCoord);
        var crestHeight: f32 = smoothstep((-0.02), 0.12, (cp1.y + (0.05 * n.y)));
        var foam: f32 = smoothstep(0.48, 0.88, (((lace * 0.72) + (crestHeight * 0.48)) + (fres * 0.25)));
        var thinEdge: f32 = pow((1.0 - ndv), 2.0);
        var refrCol: vec3f = evalBackdrop(refract3((-v), n, (1.0 / 1.333)));
        var deepWater: vec3f = vec3f(0.015, 0.14, 0.52);
        var brightAqua: vec3f = vec3f(0.14, 0.76, 1.00);
        var waterBody: vec3f = mix(deepWater, brightAqua, clamp((((thinEdge * 0.75) + (crestHeight * 0.45)) + (ndl * 0.35)), 0.0, 1.0));
    waterBody = mix(waterBody, (refrCol + vec3f(0.06, 0.36, 0.82)), (0.32 * (1.0 - foam)));
        var spec: f32 = (pow(max(dot(n, hKey), 0.0), 128.0) * 2.4);
        var rimS: f32 = (pow(max(dot(n, hRim), 0.0), 56.0) * 1.25);
    col = (waterBody * ((0.45 + ((0.75 * ndl) * sh)) + (0.35 * emitScale)));
    col = mix(col, (vec3f(0.86, 0.97, 1.00) * (0.85 + (0.55 * ndl))), (foam * 0.86));
    col += (((vec3f(0.55, 0.90, 1.00) * fres) * 1.05) * emitScale);
    col += (vec3f(0.95, 0.99, 1.00) * ((spec * sh) + (rimS * 0.8)));
    col += (((vec3f(1.00, 0.40, 0.08) * pow(max((-n.y), 0.0), 2.0)) * 0.22) * emitScale);
    return col;
}
if ((matID > 10.5)) {
        var elemTint: vec3f = select(select(vec3f(0.14, 0.96, 0.54), vec3f(1.00, 0.42, 0.06), (matID < 12.5)), vec3f(0.25, 0.78, 1.00), (matID < 11.5));
        var darkChrome: vec3f = vec3f(0.018, 0.022, 0.028);
        var spec: f32 = (pow(max(dot(n, hKey), 0.0), 120.0) * 2.2);
        var rimS: f32 = (pow(max(dot(n, hRim), 0.0), 64.0) * 1.1);
    col = (darkChrome * ((((ndl * sh) * keyCol) + (ndf * fillCol)) + (0.18 * ao)));
    col += (elemTint * ((fres * 0.65) + (0.08 * emitScale)));
    col += (vec3f(0.92, 0.96, 1.00) * ((spec * sh) + (rimS * 0.65)));
    return col;
}
    var r: f32 = length(p.xz);
    var a: f32 = atan2(p.z, p.x);
    var grain: f32 = ((vnoise2((p.xz * 7.5)) * 0.55) + (vnoise2((p.xz * 21.0)) * 0.45));
    var gLine: f32 = smoothstep(0.034, 0.008, min(min(abs((r - 1.15)), abs((r - 1.94))), min(abs((r - 2.74)), abs((r - 3.62)))));
    var radLine: f32 = (smoothstep(0.028, 0.007, (abs(sin((a * 6.0))) * r)) * smoothstep(1.12, 1.28, r));
    var stone: vec3f = mix(vec3f(0.013, 0.017, 0.024), vec3f(0.026, 0.032, 0.042), grain);
stone *= (1.0 - (0.55 * max(gLine, (radLine * 0.75))));
    var spec: f32 = (pow(max(dot(n, hKey), 0.0), 36.0) * (0.22 + (0.28 * grain)));
col = (stone * ((((ndl * sh) * keyCol) + (ndf * fillCol)) + (0.28 * ao)));
col += ((vec3f(0.28, 0.36, 0.48) * spec) * sh);
    var emeraldBounce: f32 = (exp(((-abs((r - 1.74))) * 1.45)) * 0.38);
    var crysBounce: f32 = (exp(((-r) * 1.15)) * 0.22);
    var fireBounce: f32 = (exp(((-abs((r - 1.18))) * 1.75)) * 0.18);
    var waterBounce: f32 = (exp(((-abs((r - 1.62))) * 1.20)) * 0.12);
col += (((vec3f(0.06, 0.94, 0.50) * emeraldBounce) * (0.45 + (0.55 * grain))) * emitScale);
col += ((vec3f(0.20, 0.78, 1.00) * crysBounce) * emitScale);
col += ((vec3f(1.00, 0.34, 0.04) * fireBounce) * emitScale);
col += ((vec3f(0.12, 0.54, 1.00) * waterBounce) * emitScale);
    var fog: f32 = (1.0 - exp(((-max((tHit - 5.2), 0.0)) * 0.16)));
col = mix(col, vec3f(0.0026, 0.0038, 0.0058), clamp(fog, 0.0, 0.95));
return col;
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let _fc = vec2f(frag_coord.x, _uniforms.res.y - frag_coord.y);
setupRig();
    var uv: vec2f = ((_fc.xy - (0.5 * _uniforms.res.xy)) / _uniforms.res.y);
    var ro: vec3f;
    var ta: vec3f;
    var focal: f32;
if ((_uniforms.cam_mode == 1)) {
    ro = vec3f((0.38 + (0.08 * sin(gLoop))), (0.18 + (0.03 * cos(gLoop))), 2.74);
    ta = vec3f(0.0, 0.02, 0.0);
    focal = 1.72;
}
else {
    ro = vec3f((0.12 * sin(gLoop)), (0.38 + (0.04 * cos(gLoop))), 6.42);
    ta = vec3f(0.0, (-0.06), 0.0);
    focal = 1.48;
}
    var ww: vec3f = normalize((ta - ro));
    var uu: vec3f = normalize(cross(ww, vec3f(0.0, 1.0, 0.0)));
    var vv: vec3f = cross(uu, ww);
    var rd: vec3f = normalize((((uu * uv.x) + (vv * uv.y)) + (ww * focal)));
    var t: f32 = 0.0;
    var tMax: f32 = 20.0;
    var matID: f32 = (-1.0);
    var volVFX: vec3f = vec3f(0.0);
    var trans: f32 = 1.0;
    var doVol: bool = (_uniforms.light_mode != 1);
    var volScale: f32 = select(select(1.0, 0.86, (_uniforms.light_mode == 3)), 0.72, (_uniforms.light_mode == 2));
for (var i: i32 = 0; (i < 112); i++) {
        var p: vec3f = (ro + (rd * t));
        var h: vec2f = mapScene(p);
        var d: f32 = h.x;
    if ((d < 0.0016)) {
        matID = h.y;
        break;
    }
        var stepLen: f32 = clamp(d, 0.018, 0.38);
    if ((((doVol && (t > 0.30)) && (t < 10.8)) && (length(p) < 2.95))) {
            var _t1 = evalVolumetricStreams(p, trans);
            var vfx: vec4f = _t1.ret;
        trans = _t1.trans;
        stepLen = min(stepLen, vfx.w);
        volVFX += (vfx.rgb * stepLen);
    }
    t += select(stepLen, min(d, stepLen), (d < 0.08));
    if ((t > tMax)) {
        break;
    }
}
    var col: vec3f;
if ((matID > 0.0)) {
        var p: vec3f = (ro + (rd * t));
        var n: vec3f = calcNormal(p);
    col = shadeSurface(p, n, (-rd), matID, t);
}
else {
    col = evalBackdrop(rd);
}
if (doVol) {
    col = ((col * mix(1.0, trans, 0.55)) + (volVFX * volScale));
    col += (evalElementalSparks(ro, rd, select(tMax, t, (matID > 0.0))) * volScale);
}
if ((_uniforms.light_mode == 1)) {
        var g: f32 = acesTonemap(col).x;
    g = pow(clamp(g, 0.0, 1.0), (1.0 / 2.2));
    return vec4f(vec3f(g), 1.0);
}
else {
    col = acesTonemap(col);
    col = max(col, vec3f(0.0014, 0.0019, 0.0028));
    col = pow(clamp(col, vec3f(0.0), vec3f(1.0)), vec3f((1.0 / 2.2)));
    return vec4f(col, 1.0);
}
}

