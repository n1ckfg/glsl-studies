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

var<private> gFragCoord: vec2f = vec2f(0.0, 0.0);

fn refract3(I: vec3f, N: vec3f, eta: f32) -> vec3f {
    let d = dot(N, I);
    let k = 1.0 - eta*eta*(1.0 - d*d);
    return select(vec3f(0.0), eta*I - (eta*d + sqrt(max(k, 0.0)))*N, k >= 0.0);
}


const PI: f32 = 3.14159265359;

const TAU: f32 = 6.28318530718;

const LINE_ORIGIN: vec2f = vec2f((-0.10), 0.38);

const LINE_DIR: vec2f = vec2f(0.75257669, (-0.65850461));

const LINE_NORM: vec2f = vec2f(0.65850461, 0.75257669);

fn hash12(_arg_p: vec2f) -> f32 {
var p: vec2f = _arg_p;

var p3: vec3f = fract((vec3f(p.xyx) * 0.1031));
p3 = (p3 + dot(p3, (p3.yzx + 33.33)));
return fract(((p3.x + p3.y) * p3.z));
}

fn hash13(_arg_p3: vec3f) -> f32 {
var p3: vec3f = _arg_p3;

p3 = fract((p3 * 0.1031));
p3 = (p3 + dot(p3, (p3.zyx + 31.32)));
return fract(((p3.x + p3.y) * p3.z));
}

fn hash33(_arg_p3: vec3f) -> vec3f {
var p3: vec3f = _arg_p3;

p3 = fract((p3 * vec3f(0.1031, 0.1030, 0.0973)));
p3 = (p3 + dot(p3, (p3.yxz + 33.33)));
return fract(((p3.xxy + p3.yxx) * p3.zyx));
}

fn ign(_arg_fragCoord: vec2f) -> f32 {
var fragCoord: vec2f = _arg_fragCoord;

var magic: vec3f = vec3f(0.06711056, 0.00583715, 52.9829189);
return fract((magic.z * fract(dot(fragCoord, magic.xy))));
}

fn noise2(_arg_p: vec2f) -> f32 {
var p: vec2f = _arg_p;

var i: vec2f = floor(p);
var f: vec2f = fract(p);
var u_: vec2f = ((f * f) * (3.0 - (2.0 * f)));
var a: f32 = hash12((i + vec2f(0.0, 0.0)));
var b: f32 = hash12((i + vec2f(1.0, 0.0)));
var c: f32 = hash12((i + vec2f(0.0, 1.0)));
var d: f32 = hash12((i + vec2f(1.0, 1.0)));
return mix(mix(a, b, u_.x), mix(c, d, u_.x), u_.y);
}

fn noise3(_arg_p: vec3f) -> f32 {
var p: vec3f = _arg_p;

var i: vec3f = floor(p);
var f: vec3f = fract(p);
var u_: vec3f = ((f * f) * (3.0 - (2.0 * f)));
var n000: f32 = hash13((i + vec3f(0.0, 0.0, 0.0)));
var n100: f32 = hash13((i + vec3f(1.0, 0.0, 0.0)));
var n010: f32 = hash13((i + vec3f(0.0, 1.0, 0.0)));
var n110: f32 = hash13((i + vec3f(1.0, 1.0, 0.0)));
var n001: f32 = hash13((i + vec3f(0.0, 0.0, 1.0)));
var n101: f32 = hash13((i + vec3f(1.0, 0.0, 1.0)));
var n011: f32 = hash13((i + vec3f(0.0, 1.0, 1.0)));
var n111: f32 = hash13((i + vec3f(1.0, 1.0, 1.0)));
var nx00: f32 = mix(n000, n100, u_.x);
var nx10: f32 = mix(n010, n110, u_.x);
var nx01: f32 = mix(n001, n101, u_.x);
var nx11: f32 = mix(n011, n111, u_.x);
var nxy0: f32 = mix(nx00, nx10, u_.y);
var nxy1: f32 = mix(nx01, nx11, u_.y);
return mix(nxy0, nxy1, u_.z);
}

const M2: mat2x2f = mat2x2f(0.80, (-0.60), 0.60, 0.80);

fn fbm2(_arg_p: vec2f) -> f32 {
var p: vec2f = _arg_p;

var v: f32 = 0.0;
var a: f32 = 0.5;
for (var i: i32 = 0; (i < 4); i = i + 1) {
v = (v + (a * noise2(p)));
p = (((M2 * p) * 2.04) + vec2f(17.1, 31.7));
a = (a * 0.5);
}
return v;
}

fn fbm3(_arg_p: vec3f) -> f32 {
var p: vec3f = _arg_p;

var v: f32 = 0.0;
var a: f32 = 0.5;
for (var i: i32 = 0; (i < 4); i = i + 1) {
v = (v + (a * noise3(p)));
p = ((p * 2.06) + vec3f(13.7, 29.3, 41.1));
a = (a * 0.5);
}
return v;
}

fn fbm3Low(_arg_p: vec3f) -> f32 {
var p: vec3f = _arg_p;

var v: f32 = (0.50 * noise3(p));
p = ((p * 2.05) + vec3f(19.1, 7.3, 31.9));
v = (v + (0.25 * noise3(p)));
p = ((p * 2.02) + vec3f(5.7, 23.1, 11.4));
v = (v + (0.125 * noise3(p)));
return (v * 1.142857);
}

fn billowFbm3(_arg_p: vec3f) -> f32 {
var p: vec3f = _arg_p;

var v: f32 = 0.0;
var a: f32 = 0.52;
for (var i: i32 = 0; (i < 4); i = i + 1) {
var n: f32 = noise3(p);
var b: f32 = (1.0 - abs(((2.0 * n) - 1.0)));
v = (v + (a * (b * b)));
p = ((p * 2.08) + vec3f(17.3, 29.1, 11.7));
a = (a * 0.50);
}
return v;
}

fn curlTurbulence(_arg_p: vec3f) -> vec3f {
var p: vec3f = _arg_p;

var q: vec3f = (p * 1.75);
var a: f32 = (noise3(q) - 0.5);
var b: f32 = (noise3((q + vec3f(11.3, 5.7, 19.1))) - 0.5);
var c: f32 = (noise3((q + vec3f(27.1, 14.2, 3.9))) - 0.5);
var v1: vec3f = vec3f((b - c), (c - a), (a - b));
var q2: vec3f = ((p * 3.85) + vec3f(4.2, (-7.1), 9.5));
var d: f32 = (noise3(q2) - 0.5);
var e: f32 = (noise3((q2 + vec3f(17.4, 9.2, 21.8))) - 0.5);
var f: f32 = (noise3((q2 + vec3f(6.1, 29.7, 13.3))) - 0.5);
var v2: vec3f = vec3f((e - f), (f - d), (d - e));
return ((v1 * 0.62) + (v2 * 0.38));
}

fn asphaltCracks(_arg_p: vec2f) -> f32 {
var p: vec2f = _arg_p;

var n: vec2f = floor(p);
var f: vec2f = fract(p);
var md1: f32 = 8.0;
var md2: f32 = 8.0;
for (var j: i32 = (-1); (j <= 1); j = j + 1) {
for (var i: i32 = (-1); (i <= 1); i = i + 1) {
var g: vec2f = vec2f(f32(i), f32(j));
var o: vec2f = vec2f(hash12((n + g)), hash12(((n + g) + vec2f(43.7, 19.3))));
var r: vec2f = ((g + o) - f);
var d: f32 = dot(r, r);
if ((d < md1)) {
md2 = md1;
md1 = d;
} else {
if ((d < md2)) {
md2 = d;
}
}
}
}
return (sqrt(md2) - sqrt(md1));
}

fn smin(_arg_a: f32, _arg_b: f32, _arg_k: f32) -> f32 {
var a: f32 = _arg_a;
var b: f32 = _arg_b;
var k: f32 = _arg_k;

var h: f32 = clamp((0.5 + ((0.5 * (b - a)) / k)), 0.0, 1.0);
return (mix(b, a, h) - ((k * h) * (1.0 - h)));
}

fn blackbodyFire(_arg_temp01: f32) -> vec3f {
var temp01: f32 = _arg_temp01;

var t: f32 = clamp(temp01, 0.0, 1.0);
var c0: vec3f = vec3f(0.45, 0.012, 0.0004);
var c1: vec3f = vec3f(1.00, 0.095, 0.0018);
var c2: vec3f = vec3f(1.00, 0.285, 0.0090);
var c3: vec3f = vec3f(1.00, 0.560, 0.0420);
var c4: vec3f = vec3f(1.00, 0.820, 0.1700);
var col: vec3f = mix(c0, c1, vec3f(smoothstep(0.00, 0.26, t)));
col = mix(col, c2, vec3f(smoothstep(0.22, 0.54, t)));
col = mix(col, c3, vec3f(smoothstep(0.50, 0.82, t)));
col = mix(col, c4, vec3f(smoothstep(0.78, 1.00, t)));
return col;
}

fn toLineCoords(_arg_xz: vec2f) -> vec2f {
var xz: vec2f = _arg_xz;

var q: vec2f = (xz - LINE_ORIGIN);
return vec2f(dot(q, LINE_DIR), dot(q, LINE_NORM));
}

fn evalPuddleHeight(_arg_xz: vec2f) -> f32 {
var xz: vec2f = _arg_xz;

var lp: vec2f = toLineCoords(xz);
var s: f32 = lp.x;
var d: f32 = lp.y;
var w: vec2f = (vec2f(fbm2(((xz * 1.55) + vec2f(3.1, 7.4))), fbm2(((xz * 1.55) + vec2f(15.2, 2.8)))) - 0.5);
var sW: f32 = (s + (w.x * 0.36));
var dW: f32 = (d + (w.y * 0.30));
var p1: vec2f = vec2f(((sW - 0.32) / 1.32), ((dW - 0.64) / 0.62));
var pool1: f32 = (1.0 - length(p1));
var p2: vec2f = vec2f(((sW - 0.98) / 0.84), ((dW - 0.88) / 0.40));
var pool2: f32 = (1.0 - length(p2));
var alongEnv: f32 = (smoothstep((-2.45), (-1.75), sW) * (1.0 - smoothstep(1.95, 2.65, sW)));
var slick: f32 = (((0.18 - abs((dW - 0.08))) * 2.4) * alongEnv);
var p3: vec2f = vec2f(((sW + 1.35) / 0.68), ((dW - 0.34) / 0.30));
var pool3: f32 = (1.0 - length(p3));
var h: f32 = max(max(pool1, pool2), max(slick, pool3));
var edgeNoise: f32 = ((fbm2(((xz * 5.2) + vec2f(9.2, 4.1))) - 0.48) * 0.22);
return (h + edgeNoise);
}

fn smokeCrownBaseSDF(_arg_p: vec3f, _arg_t: f32, _arg_openBoost: f32) -> f32 {
var p: vec3f = _arg_p;
var t: f32 = _arg_t;
var openBoost: f32 = _arg_openBoost;

var orig: vec2f = (LINE_ORIGIN + (LINE_DIR * 0.22));
var q: vec3f = (p - vec3f(orig.x, 0.0, orig.y));
var w1: f32 = (0.07 * sin((t * 0.75)));
var w2: f32 = (0.07 * cos((t * 0.62)));
var d0: f32 = (length((q - vec3f(((-0.14) + w1), 1.25, (-0.14)))) - (0.56 * openBoost));
var d1: f32 = (length((q - vec3f((0.28 - w2), 1.52, (-0.05)))) - (0.50 * openBoost));
var d2: f32 = (length((q - vec3f(((-0.36) + w2), 2.28, (-0.08)))) - (0.68 * openBoost));
var d3: f32 = (length((q - vec3f((0.38 + w1), 2.42, 0.10))) - (0.66 * openBoost));
var d4: f32 = (length((q - vec3f(((-0.08) - w1), 3.08, (-0.10)))) - (0.84 * openBoost));
var d5: f32 = (length((q - vec3f((0.26 + w2), 3.68, (-0.04)))) - (0.78 * openBoost));
var d6: f32 = (length((q - vec3f(0.46, 1.08, 0.04))) - (0.34 * openBoost));
var d: f32 = smin(d0, d1, 0.26);
d = smin(d, d2, 0.32);
d = smin(d, d3, 0.30);
d = smin(d, d4, 0.36);
d = smin(d, d5, 0.36);
d = smin(d, d6, 0.22);
return d;
}

struct VolSample {
    fireDensity: f32,
    fireTemp: f32,
    smokeDensity: f32,
    sootDarkness: f32,
    sparkGlow: f32,
}

fn evalVolume(_arg_p: vec3f, _arg_t: f32, _arg_highDetail: bool) -> VolSample {
var p: vec3f = _arg_p;
var t: f32 = _arg_t;
var highDetail: bool = _arg_highDetail;

var vs: VolSample;
vs.fireDensity = 0.0;
vs.fireTemp = 0.0;
vs.smokeDensity = 0.0;
vs.sootDarkness = 0.88;
vs.sparkGlow = 0.0;
if (((p.y < (-0.02)) || (p.y > 4.35))) {
return vs;
}
var openBoost: f32 = (1.0 + (0.14 * clamp(u.open, 0.0, 1.0)));
var lp: vec2f = toLineCoords(p.xz);
var s: f32 = lp.x;
var d: f32 = lp.y;
if ((((s < (-2.9)) || (s > 3.0)) || (abs(d) > 2.0))) {
return vs;
}
if (((p.y < 2.25) && (abs(d) < 0.72))) {
var pAdv: vec3f = (p - vec3f((0.05 * p.y), (t * 2.95), ((-0.04) * p.y)));
var turb: vec3f = curlTurbulence((pAdv * vec3f(1.85, 1.15, 1.85)));
var hScale: f32 = smoothstep(0.0, 0.28, p.y);
var pFlame: vec3f = (p + (turb * (0.10 + (0.17 * hScale))));
var lpF: vec2f = toLineCoords(pFlame.xz);
var sF: f32 = lpF.x;
var dF: f32 = lpF.y;
var trenchEnv: f32 = (smoothstep((-2.45), (-1.95), sF) * (1.0 - smoothstep(2.05, 2.65, sF)));
var heartBell: f32 = exp((-pow(((sF - 0.18) / 0.48), 2.0)));
var fgPeak1: f32 = (exp((-pow(((sF + 1.82) / 0.22), 2.0))) * 0.44);
var fgPeak2: f32 = (exp((-pow(((sF + 0.92) / 0.20), 2.0))) * 0.36);
var bgPeak: f32 = (exp((-pow(((sF - 1.25) / 0.24), 2.0))) * 0.28);
var tWave1: f32 = noise3(vec3f((sF * 4.2), ((p.y * 0.95) - (t * 3.4)), 1.7));
var tWave2: f32 = noise3(vec3f(((sF * 9.2) + 5.3), ((p.y * 1.65) - (t * 5.0)), 4.9));
var tongueHeight: f32 = (((0.24 + (0.36 * tWave1)) + (0.24 * tWave2)) * trenchEnv);
tongueHeight = (tongueHeight + ((heartBell * (1.08 + (0.40 * tWave1))) * openBoost));
tongueHeight = (tongueHeight + (((fgPeak1 + fgPeak2) + bgPeak) * (0.50 + (0.50 * tWave2))));
var hNorm: f32 = (p.y / max(tongueHeight, 0.05));
var halfWidth: f32 = (((0.052 + (0.140 * heartBell)) * mix(1.0, 0.28, clamp(hNorm, 0.0, 1.0))) * openBoost);
var trenchCurve: f32 = ((0.042 * sin(((sF * 2.5) + 0.5))) + (0.024 * cos(((sF * 5.4) - (t * 1.4)))));
var radial: f32 = (abs((dF - trenchCurve)) / max(halfWidth, 0.025));
var baseFade: f32 = smoothstep((-0.01), 0.035, p.y);
var topFade: f32 = (1.0 - smoothstep(0.24, 1.00, hNorm));
var nCoord: vec3f = vec3f((pFlame.x * 4.2), ((pFlame.y * 2.1) - (t * 4.6)), (pFlame.z * 4.2));
var fNoise: f32 = select(fbm3Low(nCoord), fbm3(nCoord), highDetail);
var ridgedFil: f32 = (1.0 - abs(((2.0 * noise3(((nCoord * 2.15) + vec3f(7.1, ((-t) * 2.8), 3.2)))) - 1.0)));
var fineLick: f32 = select(0.6, (1.0 - abs(((2.0 * noise3(((nCoord * 4.2) + vec3f(1.9, ((-t) * 5.5), 9.4)))) - 1.0))), highDetail);
var coreShape: f32 = ((((1.0 - (radial * radial)) * baseFade) * topFade) * trenchEnv);
var flameMask: f32 = (((coreShape - (mix(0.22, 0.64, hNorm) * (1.0 - fNoise))) - (0.17 * (1.0 - ridgedFil))) - ((0.08 * (1.0 - fineLick)) * hNorm));
if ((((heartBell > 0.08) && (p.y > 0.62)) && (p.y < 1.98))) {
var sp: vec3f = (p - vec3f(0.04, 1.18, 0.24));
var ang: f32 = ((p.y * 2.2) - (t * 1.55));
var rXZ: vec2f = (mat2x2f(cos(ang), (-sin(ang)), sin(ang), cos(ang)) * sp.xz);
var ln: f32 = fbm3Low(vec3f((rXZ * 3.6), ((p.y * 2.0) - (t * 3.6))));
var env: f32 = ((exp(((-dot(sp.xz, sp.xz)) * 5.4)) * smoothstep(0.62, 1.08, p.y)) * (1.0 - smoothstep(1.38, 1.98, p.y)));
flameMask = max(flameMask, (((ln - 0.50) * 1.9) * env));
}
if ((flameMask > 0.0)) {
var filMod: f32 = mix(0.35, 1.0, smoothstep(0.18, 0.80, (((fNoise * 0.55) + (ridgedFil * 0.30)) + (fineLick * 0.15))));
vs.fireDensity = clamp(((flameMask * 3.4) * filMod), 0.0, 2.2);
var temp: f32 = clamp(((((flameMask * 1.15) + (0.22 * (1.0 - hNorm))) + ((0.20 * heartBell) * ridgedFil)) - (0.30 * radial)), 0.0, 0.96);
vs.fireTemp = temp;
}
}
var smokeBaseEnv: f32 = (smoothstep(0.28, 0.85, p.y) * (1.0 - smoothstep(3.75, 4.30, p.y)));
if ((smokeBaseEnv > 0.001)) {
var baseSDF: f32 = smokeCrownBaseSDF(p, t, openBoost);
if ((baseSDF < 0.72)) {
var sp: vec3f = (p - vec3f(0.0, (t * 0.86), 0.0));
var sTurb: vec3f = curlTurbulence(((sp * 0.95) + vec3f(0.0, ((-t) * 0.22), 0.0)));
var spW: vec3f = (sp + (sTurb * 0.28));
var bLarge: f32 = select(fbm3Low((spW * 1.45)), billowFbm3((spW * 1.45)), highDetail);
var bFine: f32 = noise3(((spW * 3.85) + vec3f(11.2, ((-t) * 0.72), 5.4)));
var displace: f32 = (((bLarge * 0.58) + (bFine * 0.20)) - 0.24);
var rawSoot: f32 = (((-baseSDF) + displace) * smokeBaseEnv);
var heartWindow: f32 = ((exp((-pow(((p.y - 0.78) / 0.44), 2.0))) * smoothstep((-0.08), 0.28, d)) * exp((-pow(((s - 0.18) / 0.44), 2.0))));
rawSoot = (rawSoot - (heartWindow * 0.56));
if ((rawSoot > 0.0)) {
var crispSoot: f32 = (smoothstep(0.0, 0.16, rawSoot) * (0.75 + (0.95 * rawSoot)));
vs.smokeDensity = (vs.smokeDensity + (crispSoot * 8.2));
vs.sootDarkness = clamp(((smoothstep(0.03, 0.28, rawSoot) * 0.95) + 0.05), 0.0, 1.0);
}
}
}
if ((((p.y > 0.15) && (p.y < 3.4)) && (abs(d) < 1.50))) {
var wispAlong: f32 = (smoothstep((-2.3), (-1.4), s) * (1.0 - smoothstep(1.7, 2.5, s)));
var wp: vec3f = vec3f(((p.x * 1.05) - (0.14 * t)), ((p.y * 0.90) - (t * 0.70)), (p.z * 1.05));
var wn: f32 = fbm3Low((wp * 1.28));
var wispEnv: f32 = (((wispAlong * exp(((-abs(d)) * 1.80))) * smoothstep(0.18, 0.62, p.y)) * (1.0 - smoothstep(1.45, 3.1, p.y)));
var wisp: f32 = (max(0.0, ((wn - 0.52) * 1.75)) * wispEnv);
if ((wisp > 0.0)) {
var prev: f32 = vs.smokeDensity;
vs.smokeDensity = (vs.smokeDensity + (wisp * 0.60));
vs.sootDarkness = mix(0.26, vs.sootDarkness, (prev / max(vs.smokeDensity, 0.001)));
}
}
if (((highDetail && (p.y > 0.40)) && (p.y < 3.0))) {
var orig: vec2f = (LINE_ORIGIN + (LINE_DIR * 0.22));
var distPlume: f32 = length((p.xz - orig));
if ((distPlume < 1.15)) {
var spGrid: vec3f = ((p * 5.8) + vec3f((0.35 * sin(((p.y * 2.2) + (t * 2.1)))), ((-t) * 5.0), (0.35 * cos(((p.y * 1.9) - (t * 1.7))))));
var cell: vec3f = floor(spGrid);
var f: vec3f = (fract(spGrid) - 0.5);
var rnd: vec3f = hash33(cell);
if ((rnd.x > 0.970)) {
var offset: vec3f = ((rnd - 0.5) * 0.58);
var dSpark: f32 = length((f - offset));
var spark: f32 = smoothstep(0.068, 0.012, dSpark);
var env: f32 = (smoothstep(1.15, 0.25, distPlume) * (1.0 - smoothstep(2.1, 3.0, p.y)));
vs.sparkGlow = ((spark * env) * 1.75);
}
}
}
return vs;
}

fn evalSmokeOnly(_arg_p: vec3f, _arg_t: f32) -> f32 {
var p: vec3f = _arg_p;
var t: f32 = _arg_t;

if (((p.y < 0.22) || (p.y > 4.35))) {
return 0.0;
}
var smokeBaseEnv: f32 = (smoothstep(0.28, 0.85, p.y) * (1.0 - smoothstep(3.75, 4.30, p.y)));
var openBoost: f32 = (1.0 + (0.14 * clamp(u.open, 0.0, 1.0)));
var baseSDF: f32 = smokeCrownBaseSDF(p, t, openBoost);
if ((baseSDF > 0.68)) {
return 0.0;
}
var sp: vec3f = (p - vec3f(0.0, (t * 0.86), 0.0));
var bLarge: f32 = billowFbm3((sp * 1.45));
var rawSoot: f32 = max(0.0, (((-baseSDF) + ((bLarge * 0.58) - 0.14)) * smokeBaseEnv));
return ((smoothstep(0.0, 0.16, rawSoot) * (0.75 + (0.95 * rawSoot))) * 8.2);
}

fn hgPhase(_arg_cosTheta: f32, _arg_g: f32) -> f32 {
var cosTheta: f32 = _arg_cosTheta;
var g: f32 = _arg_g;

var g2: f32 = (g * g);
var denom: f32 = ((1.0 + g2) - ((2.0 * g) * cosTheta));
return ((1.0 - g2) / ((4.0 * PI) * pow(max(denom, 0.001), 1.5)));
}

struct LightRig {
    keyDir: vec3f,
    keyCol: vec3f,
    rimDir: vec3f,
    rimCol: vec3f,
    ambTop: vec3f,
    ambHorizon: vec3f,
    fireEmissionScale: f32,
    smokeAlbedoBoost: f32,
}

fn getLightRig() -> LightRig {
var rig: LightRig;
if ((u.light_mode == 1)) {
rig.keyDir = normalize(vec3f(0.62, 0.66, 0.42));
rig.keyCol = vec3f(0.95);
rig.rimDir = normalize(vec3f((-0.42), 0.52, (-0.74)));
rig.rimCol = vec3f(0.75);
rig.ambTop = vec3f(0.0032);
rig.ambHorizon = vec3f(0.0052);
rig.fireEmissionScale = 0.24;
rig.smokeAlbedoBoost = 2.6;
} else {
if ((u.light_mode == 2)) {
rig.keyDir = normalize(vec3f(0.92, 0.18, 0.34));
rig.keyCol = vec3f(1.25, 1.15, 1.02);
rig.rimDir = normalize(vec3f((-0.65), 0.35, (-0.68)));
rig.rimCol = vec3f(0.28, 0.38, 0.55);
rig.ambTop = vec3f(0.0010, 0.0014, 0.0022);
rig.ambHorizon = vec3f(0.0016, 0.0021, 0.0030);
rig.fireEmissionScale = 0.90;
rig.smokeAlbedoBoost = 1.45;
} else {
if ((u.light_mode == 3)) {
rig.keyDir = normalize(vec3f(0.25, 0.55, 0.79));
rig.keyCol = vec3f(0.16, 0.22, 0.32);
rig.rimDir = normalize(vec3f((-0.12), 0.38, (-0.92)));
rig.rimCol = vec3f(1.55, 1.80, 2.25);
rig.ambTop = vec3f(0.0012, 0.0018, 0.0030);
rig.ambHorizon = vec3f(0.0018, 0.0025, 0.0040);
rig.fireEmissionScale = 0.90;
rig.smokeAlbedoBoost = 1.65;
} else {
rig.keyDir = normalize(vec3f(0.60, 0.72, (-0.35)));
rig.keyCol = vec3f(0.62, 0.72, 0.92);
rig.rimDir = normalize(vec3f(0.35, 0.58, (-0.73)));
rig.rimCol = vec3f(0.48, 0.60, 0.82);
rig.ambTop = vec3f(0.00085, 0.00125, 0.00210);
rig.ambHorizon = vec3f(0.00135, 0.00185, 0.00285);
rig.fireEmissionScale = 1.0;
rig.smokeAlbedoBoost = 1.0;
}
}
}
return rig;
}

fn marchFireAndSmoke(_arg_ro: vec3f, _arg_rd: vec3f, _arg_tMin: f32, _arg_tMax: f32, _arg_jitter: f32, _arg_time: f32, _arg_rig: LightRig, _arg_isReflection: bool) -> vec4f {
var ro: vec3f = _arg_ro;
var rd: vec3f = _arg_rd;
var tMin: f32 = _arg_tMin;
var tMax: f32 = _arg_tMax;
var jitter: f32 = _arg_jitter;
var time: f32 = _arg_time;
var rig: LightRig = _arg_rig;
var isReflection: bool = _arg_isReflection;

var bMin: vec3f = vec3f((-2.35), (-0.02), (-1.95));
var bMax: vec3f = vec3f(2.35, 4.25, 2.15);
var invRd: vec3f = (1.0 / (rd + vec3f(1e-6)));
var t0s: vec3f = ((bMin - ro) * invRd);
var t1s: vec3f = ((bMax - ro) * invRd);
var tSm: vec3f = min(t0s, t1s);
var tBg: vec3f = max(t0s, t1s);
var tEnter: f32 = max(tMin, max(tSm.x, max(tSm.y, tSm.z)));
var tExit: f32 = min(tMax, min(tBg.x, min(tBg.y, tBg.z)));
if ((tEnter >= tExit)) {
return vec4f(0.0, 0.0, 0.0, 1.0);
}
var dsFine: f32 = select(0.036, 0.055, isReflection);
var dsCoarse: f32 = select(0.105, 0.145, isReflection);
var maxSteps: i32 = select(112, 48, isReflection);
var tCur: f32 = (tEnter + (dsFine * (0.25 + (0.50 * jitter))));
var accum: vec3f = vec3f(0.0);
var trans: f32 = 1.0;
var fireHeartPos: vec3f = vec3f((LINE_ORIGIN.x + (LINE_DIR.x * 0.18)), 0.62, (LINE_ORIGIN.y + (LINE_DIR.y * 0.18)));
var flicker: f32 = (0.93 + ((0.07 * sin((time * 13.7))) * cos((time * 7.3))));
var cosKey: f32 = dot(rd, rig.keyDir);
var cosRim: f32 = dot(rd, rig.rimDir);
var phaseKey: f32 = mix(hgPhase(cosKey, 0.35), hgPhase(cosKey, (-0.15)), 0.35);
var phaseRim: f32 = hgPhase(cosRim, 0.62);
var plumeOrig: vec2f = (LINE_ORIGIN + (LINE_DIR * 0.22));
for (var i: i32 = 0; (i < 112); i = i + 1) {
if ((((i >= maxSteps) || (tCur >= tExit)) || (trans < 0.008))) {
break;
}
var p: vec3f = (ro + (rd * tCur));
var lpQ: vec2f = toLineCoords(p.xz);
var nearTrench: f32 = abs(lpQ.y);
var nearPlume: f32 = length((p.xz - plumeOrig));
var inActiveZone: bool = (((nearTrench < 0.62) && (p.y < 2.25)) || ((nearPlume < 1.38) && (p.y > 0.20)));
var ds: f32 = select(dsCoarse, dsFine, inActiveZone);
ds = min(ds, (tExit - tCur));
if ((inActiveZone || (nearTrench < 1.35))) {
var vs: VolSample = evalVolume(p, time, (!isReflection));
if ((((vs.smokeDensity > 0.002) || (vs.fireDensity > 0.002)) || (vs.sparkGlow > 0.001))) {
var fireEmit: vec3f = vec3f(0.0);
if ((vs.fireDensity > 0.002)) {
var fireCol: vec3f = blackbodyFire(vs.fireTemp);
var fireLum: f32 = (((0.55 + (2.65 * pow(vs.fireTemp, 1.55))) * vs.fireDensity) * rig.fireEmissionScale);
if ((u.light_mode == 1)) {
var g: f32 = dot(fireCol, vec3f(0.299, 0.587, 0.114));
fireCol = vec3f(g);
}
fireEmit = (fireCol * fireLum);
}
if ((vs.sparkGlow > 0.001)) {
var spCol: vec3f = select(vec3f(1.0, 0.45, 0.06), vec3f(0.80), (u.light_mode == 1));
fireEmit = (fireEmit + (((spCol * vs.sparkGlow) * 1.65) * rig.fireEmissionScale));
}
var smokeScatter: vec3f = vec3f(0.0);
if ((vs.smokeDensity > 0.002)) {
var baseAlbedo: f32 = (mix(0.15, 0.017, vs.sootDarkness) * rig.smokeAlbedoBoost);
baseAlbedo = clamp(baseAlbedo, 0.012, 0.44);
var tauKey: f32 = 0.0;
var tauFire: f32 = 0.0;
if ((!isReflection)) {
tauKey = (tauKey + (evalSmokeOnly((p + (rig.keyDir * 0.14)), time) * 0.14));
tauKey = (tauKey + (evalSmokeOnly((p + (rig.keyDir * 0.36)), time) * 0.22));
var toFire: vec3f = (fireHeartPos - p);
var fDir: vec3f = normalize((toFire + vec3f(1e-5)));
tauFire = (tauFire + (evalSmokeOnly((p + (fDir * 0.15)), time) * 0.15));
tauFire = (tauFire + (evalSmokeOnly((p + (fDir * 0.38)), time) * 0.23));
}
var lightKey: f32 = exp(((-tauKey) * 2.35));
var multiKey: f32 = (0.16 * exp(((-tauKey) * 0.45)));
var toHeart: vec3f = (fireHeartPos - p);
var distHeart2: f32 = (dot(toHeart, toHeart) + 0.14);
var fireAtten: f32 = (1.0 / ((distHeart2 * 1.05) + 0.24));
var nearestXZ: vec2f = (LINE_ORIGIN + (LINE_DIR * clamp(lpQ.x, (-2.2), 2.2)));
var distLine2: f32 = ((dot((p.xz - nearestXZ), (p.xz - nearestXZ)) + (p.y * p.y)) + 0.12);
var lineAtten: f32 = (0.35 / ((distLine2 * 1.45) + 0.22));
var fireTransmit: f32 = exp(((-tauFire) * 1.50));
var fireLightCol: vec3f = select(vec3f(1.0, 0.28, 0.024), vec3f(0.55), (u.light_mode == 1));
var fireBounce: vec3f = ((((fireLightCol * ((fireAtten * 2.35) + (lineAtten * 0.90))) * fireTransmit) * flicker) * (0.35 + (0.65 * rig.fireEmissionScale)));
var oilySpec: vec3f = vec3f(0.0);
if (((((!isReflection) && (vs.sootDarkness > 0.45)) && (trans > 0.10)) && (lightKey > 0.15))) {
var eps: f32 = 0.055;
var gx: f32 = (evalSmokeOnly((p + vec3f(eps, 0.0, 0.0)), time) - vs.smokeDensity);
var gy: f32 = (evalSmokeOnly((p + vec3f(0.0, eps, 0.0)), time) - vs.smokeDensity);
var gz: f32 = (evalSmokeOnly((p + vec3f(0.0, 0.0, eps)), time) - vs.smokeDensity);
var grad: vec3f = vec3f(gx, gy, gz);
var gLen: f32 = length(grad);
if ((gLen > 0.12)) {
var nSmoke: vec3f = ((-grad) / gLen);
var hKey: vec3f = normalize((rig.keyDir - rd));
var spec: f32 = pow(max(dot(nSmoke, hKey), 0.0), 32.0);
var fres: f32 = pow((1.0 - max(dot(nSmoke, (-rd)), 0.0)), 3.5);
oilySpec = (((rig.keyCol * ((spec * 0.58) + (fres * 0.075))) * lightKey) * vs.sootDarkness);
if ((u.light_mode == 3)) {
var hRim: vec3f = normalize((rig.rimDir - rd));
var rSpec: f32 = pow(max(dot(nSmoke, hRim), 0.0), 18.0);
oilySpec = (oilySpec + ((rig.rimCol * ((rSpec * 0.36) + (fres * 0.18))) * exp(((-tauKey) * 0.8))));
}
}
}
var amb: vec3f = mix(rig.ambHorizon, rig.ambTop, vec3f(clamp((p.y * 0.30), 0.0, 1.0)));
var directKey: vec3f = (rig.keyCol * ((lightKey * (0.42 + (1.8 * phaseKey))) + (multiKey * 0.24)));
var directRim: vec3f = ((rig.rimCol * exp(((-tauKey) * 1.15))) * (0.18 + (2.0 * phaseRim)));
var sootTint: vec3f = select(mix(vec3f(0.84, 0.88, 0.94), vec3f(0.66, 0.62, 0.60), vec3f(vs.sootDarkness)), vec3f(1.0), (u.light_mode == 1));
smokeScatter = ((((((directKey + directRim) + fireBounce) + (amb * 2.2)) * baseAlbedo) * sootTint) + oilySpec);
}
var sigmaSmoke: f32 = (vs.smokeDensity * 4.10);
var sigmaFire: f32 = (vs.fireDensity * 0.55);
var sigmaT: f32 = (sigmaSmoke + sigmaFire);
var stepTrans: f32 = exp(((-sigmaT) * ds));
var smokeWeight: f32 = ((sigmaSmoke / max(sigmaT, 1e-4)) * (1.0 - stepTrans));
var stepCol: vec3f = ((smokeScatter * smokeWeight) + ((fireEmit * ds) * (0.5 + (0.5 * stepTrans))));
accum = (accum + (trans * stepCol));
trans = (trans * stepTrans);
}
}
tCur = (tCur + ds);
}
return vec4f(accum, trans);
}

fn evalHangarBackground(_arg_rd: vec3f, _arg_rig: LightRig, _arg_time: f32) -> vec3f {
var rd: vec3f = _arg_rd;
var rig: LightRig = _arg_rig;
var time: f32 = _arg_time;

var y: f32 = max(rd.y, 0.0);
var bg: vec3f = mix(rig.ambHorizon, rig.ambTop, vec3f(smoothstep(0.0, 0.65, y)));
var az: f32 = atan2(rd.x, (-rd.z));
var elev: f32 = rd.y;
var cols: f32 = smoothstep(0.80, 0.97, abs(sin(((az * 7.5) + 0.4))));
var wallRibs: f32 = smoothstep(0.76, 0.96, abs(sin((elev * 34.0))));
var ceilingMask: f32 = smoothstep(0.26, 0.44, elev);
var wallMask: f32 = ((1.0 - ceilingMask) * smoothstep(0.0, 0.05, elev));
var arch: f32 = (((cols * 0.45) + (wallRibs * 0.25)) * wallMask);
var bayGlow: f32 = ((exp((-pow(((az - 0.55) / 0.55), 2.0))) * smoothstep(0.02, 0.28, elev)) * (1.0 - smoothstep(0.28, 0.58, elev)));
var upperHaze: f32 = (exp((-pow(((az + 0.32) / 0.65), 2.0))) * smoothstep(0.10, 0.45, elev));
var archTint: vec3f = select(vec3f(0.0018, 0.0024, 0.0038), vec3f(0.005), (u.light_mode == 1));
bg = (bg + ((archTint * arch) * 0.75));
bg = (bg + (rig.keyCol * ((bayGlow * 0.0042) + (upperHaze * 0.0028))));
var fireHorizon: f32 = (exp((-pow((az / 0.78), 2.0))) * exp(((-elev) * 8.5)));
var fireHazeCol: vec3f = select(vec3f(0.032, 0.009, 0.0018), vec3f(0.008), (u.light_mode == 1));
var flick: f32 = (0.94 + (0.06 * sin((time * 9.3))));
bg = (bg + (((fireHazeCol * fireHorizon) * flick) * rig.fireEmissionScale));
if ((u.light_mode == 3)) {
var sunDot: f32 = max(dot(rd, rig.rimDir), 0.0);
bg = (bg + (rig.rimCol * ((pow(sunDot, 14.0) * 0.025) + (pow(sunDot, 64.0) * 0.08))));
}
var bgSmoke: f32 = fbm2(vec2f(((az * 2.5) - (time * 0.05)), ((elev * 4.0) - (time * 0.09))));
bg = (bg + (((mix(rig.ambHorizon, (rig.keyCol * 0.006), vec3f(0.5)) * smoothstep(0.45, 0.85, bgSmoke)) * 0.85) * (1.0 - smoothstep(0.38, 0.85, elev))));
return bg;
}

fn ggxSpec(_arg_N: vec3f, _arg_V: vec3f, _arg_L: vec3f, _arg_rough: f32) -> f32 {
var N: vec3f = _arg_N;
var V: vec3f = _arg_V;
var L: vec3f = _arg_L;
var rough: f32 = _arg_rough;

var H: vec3f = normalize((V + L));
var NoH: f32 = max(dot(N, H), 0.0);
var NoV: f32 = max(dot(N, V), 0.001);
var NoL: f32 = max(dot(N, L), 0.001);
var a: f32 = (rough * rough);
var a2: f32 = (a * a);
var denom: f32 = (((NoH * NoH) * (a2 - 1.0)) + 1.0);
var D: f32 = (a2 / (((PI * denom) * denom) + 1e-5));
var k: f32 = (rough + 1.0);
k = ((k * k) * 0.125);
var G: f32 = ((NoV / ((NoV * (1.0 - k)) + k)) * (NoL / ((NoL * (1.0 - k)) + k)));
return ((D * G) / (((4.0 * NoV) * NoL) + 1e-4));
}

fn shadeGround(_arg_p: vec3f, _arg_rd: vec3f, _arg_dist: f32, _arg_jitter: f32, _arg_time: f32, _arg_rig: LightRig) -> vec3f {
var p: vec3f = _arg_p;
var rd: vec3f = _arg_rd;
var dist: f32 = _arg_dist;
var jitter: f32 = _arg_jitter;
var time: f32 = _arg_time;
var rig: LightRig = _arg_rig;

var V: vec3f = (-rd);
var xz: vec2f = p.xz;
var lp: vec2f = toLineCoords(xz);
var s: f32 = lp.x;
var d: f32 = lp.y;
var pH: f32 = evalPuddleHeight(xz);
var puddleMask: f32 = smoothstep(0.0, 0.032, pH);
var wetMask: f32 = smoothstep((-0.24), 0.03, pH);
var detailFade: f32 = (1.0 / (1.0 + ((dist * dist) * 0.065)));
var agg1: f32 = noise2((xz * 36.0));
var agg2: f32 = noise2(((xz * 82.0) + vec2f(11.4, 27.9)));
var macroRough: f32 = fbm2(((xz * 2.2) + vec2f(4.3, 9.1)));
var crackD: f32 = asphaltCracks(((xz * 1.9) + vec2f((macroRough * 0.35))));
var crackMask: f32 = (1.0 - smoothstep(0.012, 0.048, crackD));
var eA: f32 = 0.0065;
var h0: f32 = (((((agg1 * 0.6) + (agg2 * 0.4)) * 0.024) + (macroRough * 0.016)) - (crackMask * 0.018));
var hx: f32 = ((((noise2(((xz + vec2f(eA, 0.0)) * 36.0)) * 0.6) + (noise2((((xz + vec2f(eA, 0.0)) * 82.0) + vec2f(11.4, 27.9))) * 0.4)) * 0.024) + (fbm2((((xz + vec2f(eA, 0.0)) * 2.2) + vec2f(4.3, 9.1))) * 0.016));
var hz: f32 = ((((noise2(((xz + vec2f(0.0, eA)) * 36.0)) * 0.6) + (noise2((((xz + vec2f(0.0, eA)) * 82.0) + vec2f(11.4, 27.9))) * 0.4)) * 0.024) + (fbm2((((xz + vec2f(0.0, eA)) * 2.2) + vec2f(4.3, 9.1))) * 0.016));
var nAsphalt: vec3f = normalize(vec3f((((h0 - hx) / eA) * detailFade), 1.0, (((h0 - hz) / eA) * detailFade)));
var eP: f32 = 0.012;
var pHx: f32 = evalPuddleHeight((xz + vec2f(eP, 0.0)));
var pHz: f32 = evalPuddleHeight((xz + vec2f(0.0, eP)));
var meniscusBand: f32 = (smoothstep((-0.012), 0.020, pH) * (1.0 - smoothstep(0.020, 0.075, pH)));
var menGrad: vec2f = (vec2f((pH - pHx), (pH - pHz)) / eP);
var r1: f32 = noise2(((xz * 4.8) + vec2f((time * 0.32), ((-time) * 0.25))));
var r2: f32 = noise2(((xz * 9.8) + vec2f(((-time) * 0.40), (time * 0.48))));
var r1x: f32 = noise2((((xz + vec2f(0.028, 0.0)) * 4.8) + vec2f((time * 0.32), ((-time) * 0.25))));
var r1z: f32 = noise2((((xz + vec2f(0.0, 0.028)) * 4.8) + vec2f((time * 0.32), ((-time) * 0.25))));
var rippleGrad: vec2f = ((vec2f((r1 - r1x), (r1 - r1z)) * 0.32) + ((r2 - 0.5) * 0.012));
var nPuddle: vec3f = normalize(vec3f((rippleGrad.x + ((menGrad.x * meniscusBand) * 0.20)), 1.0, (rippleGrad.y + ((menGrad.y * meniscusBand) * 0.20))));
var N: vec3f = normalize(mix(nAsphalt, nPuddle, vec3f(puddleMask)));
var asphaltAlbedo: vec3f = mix(vec3f(0.008, 0.009, 0.011), vec3f(0.020, 0.021, 0.024), vec3f(((agg1 * 0.55) + (macroRough * 0.45))));
asphaltAlbedo = (asphaltAlbedo * mix(1.0, 0.45, wetMask));
asphaltAlbedo = (asphaltAlbedo * (1.0 - (crackMask * 0.60)));
var yellowLine: f32 = (smoothstep(0.055, 0.015, abs(((xz.y + 1.35) - (xz.x * 0.04)))) * smoothstep(0.2, (-0.6), xz.x));
var whiteLine: f32 = (smoothstep(0.075, 0.020, abs(((xz.x - 1.75) - ((xz.y + 0.5) * 0.36)))) * smoothstep(1.2, (-0.5), xz.y));
var paintWear: f32 = smoothstep(0.28, 0.72, macroRough);
if ((u.light_mode == 1)) {
asphaltAlbedo = mix(asphaltAlbedo, vec3f(0.08), vec3f(((yellowLine * paintWear) * 0.45)));
asphaltAlbedo = mix(asphaltAlbedo, vec3f(0.14), vec3f(((whiteLine * paintWear) * 0.55)));
} else {
asphaltAlbedo = mix(asphaltAlbedo, vec3f(0.14, 0.10, 0.018), vec3f(((yellowLine * paintWear) * 0.42)));
asphaltAlbedo = mix(asphaltAlbedo, vec3f(0.16, 0.17, 0.18), vec3f(((whiteLine * paintWear) * 0.52)));
}
var nearFire: f32 = ((exp(((-abs(d)) * 1.15)) * smoothstep((-2.4), (-1.5), s)) * (1.0 - smoothstep(1.8, 2.6, s)));
var puddleDepth: f32 = smoothstep(0.0, 0.30, pH);
var fuelBody: vec3f = mix(vec3f(0.005, 0.0018, 0.0006), vec3f(0.26, 0.044, 0.002), vec3f(((nearFire * 0.75) + (0.25 * puddleDepth))));
var heroPoolGlow: f32 = (exp((-pow(((s - 0.38) / 1.10), 2.0))) * exp((-pow(((d - 0.68) / 0.58), 2.0))));
fuelBody = (fuelBody + (((vec3f(0.36, 0.068, 0.003) * heroPoolGlow) * puddleDepth) * rig.fireEmissionScale));
if ((u.light_mode == 1)) {
fuelBody = vec3f((dot(fuelBody, vec3f(0.299, 0.587, 0.114)) * 0.42));
}
var flicker: f32 = (0.93 + ((0.07 * sin(((time * 13.7) + (s * 1.7)))) * cos(((time * 7.3) - (s * 0.9)))));
var rough: f32 = mix(mix(0.44, 0.16, wetMask), 0.04, puddleMask);
var nearestLineXZ: vec2f = (LINE_ORIGIN + (LINE_DIR * clamp(s, (-2.3), 2.3)));
var toLine: vec3f = (vec3f(nearestLineXZ.x, 0.28, nearestLineXZ.y) - p);
var dLine2: f32 = (dot(toLine, toLine) + 0.08);
var L_line: vec3f = normalize(toLine);
var attenLine: f32 = (1.0 / ((dLine2 * 1.65) + 0.22));
var heartPos: vec3f = vec3f((LINE_ORIGIN.x + (LINE_DIR.x * 0.18)), 0.72, (LINE_ORIGIN.y + (LINE_DIR.y * 0.18)));
var toHeart: vec3f = (heartPos - p);
var dHeart2: f32 = (dot(toHeart, toHeart) + 0.22);
var L_heart: vec3f = normalize(toHeart);
var attenHeart: f32 = (1.0 / ((dHeart2 * 0.95) + 0.30));
var fireCol: vec3f = select(vec3f(1.0, 0.30, 0.025), vec3f(0.42), (u.light_mode == 1));
var fireStr: f32 = (flicker * (0.35 + (0.65 * rig.fireEmissionScale)));
var diffLine: f32 = ((max(dot(N, L_line), 0.0) * attenLine) * 0.95);
var diffHeart: f32 = ((max(dot(N, L_heart), 0.0) * attenHeart) * 1.35);
var specLine: f32 = ((ggxSpec(N, V, L_line, max(rough, 0.15)) * attenLine) * 0.24);
var specHeart: f32 = ((ggxSpec(N, V, L_heart, max(rough, 0.17)) * attenHeart) * 0.36);
var diffKey: f32 = max(dot(N, rig.keyDir), 0.0);
var specKey: f32 = ggxSpec(N, V, rig.keyDir, max(rough, 0.09));
var specRim: f32 = ggxSpec(N, V, rig.rimDir, max(rough, 0.11));
var NoV: f32 = max(dot(N, V), 0.001);
var F0: f32 = mix(0.032, 0.052, puddleMask);
var fresnel: f32 = (F0 + ((1.0 - F0) * pow((1.0 - NoV), 5.0)));
var surfAlbedo: vec3f = mix(asphaltAlbedo, fuelBody, vec3f(puddleMask));
var diffuseLight: vec3f = ((((rig.ambHorizon * 1.6) + (rig.ambTop * 0.9)) + ((rig.keyCol * diffKey) * 0.14)) + ((fireCol * (diffLine + diffHeart)) * fireStr));
var col: vec3f = ((surfAlbedo * diffuseLight) * mix(1.0, 0.45, puddleMask));
col = (col + (((fuelBody * puddleMask) * (0.30 + (0.42 * nearFire))) * fireStr));
var specAsphalt: vec3f = ((((rig.keyCol * specKey) * 0.22) + ((rig.rimCol * specRim) * 0.18)) * mix(0.30, 1.25, wetMask));
specAsphalt = (specAsphalt + (((fireCol * (specLine + specHeart)) * fireStr) * mix(0.22, 0.72, wetMask)));
var menSpec: f32 = ((ggxSpec(nPuddle, V, rig.keyDir, 0.065) * meniscusBand) * 0.72);
var menRim: f32 = ((ggxSpec(nPuddle, V, rig.rimDir, 0.085) * meniscusBand) * 0.55);
var meniscusGlint: vec3f = (((rig.keyCol * menSpec) + (rig.rimCol * menRim)) * (1.0 - (puddleMask * 0.30)));
col = (col + ((specAsphalt * (1.0 - (puddleMask * 0.70))) + meniscusGlint));
var reflStrength: f32 = mix((wetMask * 0.20), 1.0, puddleMask);
if ((reflStrength > 0.02)) {
var reflDir: vec3f = reflect(rd, N);
reflDir = vec3f((reflDir).x, max(reflDir.y, 0.004), (reflDir).z);
reflDir = normalize(reflDir);
var reflBg: vec3f = evalHangarBackground(reflDir, rig, time);
var reflVol: vec4f = marchFireAndSmoke((p + vec3f(0.0, 0.012, 0.0)), reflDir, 0.02, 10.5, jitter, time, rig, true);
var reflCol: vec3f = (reflVol.xyz + (reflBg * reflVol.w));
var oilTint: vec3f = select(vec3f(1.05, 0.72, 0.44), vec3f(0.88), (u.light_mode == 1));
reflCol = (reflCol * mix(vec3f(1.0), oilTint, vec3f(puddleMask)));
var reflWeight: f32 = (clamp(((fresnel * 1.25) + (0.24 * puddleMask)), 0.0, 0.90) * reflStrength);
col = (mix(col, reflCol, vec3f((reflWeight * 0.72))) + ((reflCol * reflWeight) * 0.18));
}
var trenchEmber: f32 = ((exp((-pow((d / 0.09), 2.0))) * smoothstep((-2.4), (-1.85), s)) * (1.0 - smoothstep(1.95, 2.55, s)));
var emberNoise: f32 = smoothstep(0.36, 0.84, noise2(((xz * 14.0) + vec2f(0.0, (time * 0.25)))));
var emberCol: vec3f = select(vec3f(1.0, 0.16, 0.006), vec3f(0.35), (u.light_mode == 1));
col = (col + (((((emberCol * trenchEmber) * emberNoise) * 0.90) * flicker) * rig.fireEmissionScale));
var fog: f32 = (1.0 - exp((((-dist) * dist) * 0.0055)));
col = mix(col, rig.ambHorizon, vec3f(clamp(fog, 0.0, 0.85)));
return col;
}

fn acesFilm(_arg_x: vec3f) -> vec3f {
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
gFragCoord = vec2f(frag_coord.x, u.res.y - frag_coord.y);
var fragColor: vec4f = vec4f(0.0);
{
var uv: vec2f = ((gFragCoord - (0.5 * u.res)) / min(u.res.x, u.res.y));
var time: f32 = u.time;
var ro: vec3f;
var ta: vec3f;
var fl: f32;
if ((u.cam_mode == 1)) {
ro = vec3f(0.88, 0.44, 2.32);
ta = vec3f(0.02, 0.46, 0.28);
fl = 2.40;
} else {
ro = vec3f((-0.30), 0.50, 3.85);
ta = vec3f(0.08, 0.94, (-0.35));
fl = 1.62;
}
ro = vec3f((ro).x, (ro.y + (0.003 * sin((time * 1.3)))), (ro).z);
var fw: vec3f = normalize((ta - ro));
var rt: vec3f = normalize(cross(fw, vec3f(0.0, 1.0, 0.0)));
var up: vec3f = cross(rt, fw);
var rd: vec3f = normalize((((fw * fl) + (rt * uv.x)) + (up * uv.y)));
var rig: LightRig = getLightRig();
var jitter: f32 = ign(gFragCoord);
var tGround: f32 = 1e5;
var hitGround: bool = false;
if ((rd.y < (-0.0004))) {
var tg: f32 = ((-ro.y) / rd.y);
if (((tg > 0.01) && (tg < 45.0))) {
tGround = tg;
hitGround = true;
}
}
var sceneCol: vec3f;
if (hitGround) {
var pGround: vec3f = (ro + (rd * tGround));
sceneCol = shadeGround(pGround, rd, tGround, jitter, time, rig);
} else {
sceneCol = evalHangarBackground(rd, rig, time);
}
var tMaxVol: f32 = select(14.0, tGround, hitGround);
var vol: vec4f = marchFireAndSmoke(ro, rd, 0.05, tMaxVol, jitter, time, rig, false);
var col: vec3f = (vol.xyz + (sceneCol * vol.w));
var exposure: f32 = select(0.95, 1.05, (u.light_mode == 1));
col = acesFilm((col * exposure));
col = min(col, (vec3f(0.90) + ((col - vec3f(0.90)) * 0.45)));
col = clamp(col, vec3f(0.0), vec3f(0.98));
col = max(col, vec3f(0.00038));
col = pow(col, vec3f((1.0 / 2.2)));
var vig: f32 = (1.0 - (0.14 * dot(uv, uv)));
col = (col * clamp(vig, 0.84, 1.0));
if ((u.light_mode == 1)) {
var g: f32 = dot(col, vec3f(0.299, 0.587, 0.114));
col = vec3f(g);
}
fragColor = vec4f(col, 1.0);
}
return fragColor;
}
