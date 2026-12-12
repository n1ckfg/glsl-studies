// Ported from vfx_stylized/lib/10_indigo_shadow_smoke_decoy.glsl by tools/wgsl mechanical translation + manual review.
// Original GLSL math, loop counts, constants and march caps are preserved.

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
const COL_FLOOR_BASE: vec3f = vec3f(0.08,  0.09,  0.12);
const COL_INK: vec3f = vec3f(0.016,  0.020,  0.036);
const COL_INDIGO_DARK: vec3f = vec3f(0.032,  0.044,  0.115);
const COL_INDIGO_MID: vec3f = vec3f(0.085,  0.130,  0.305);
const COL_INDIGO_LIGHT: vec3f = vec3f(0.175,  0.255,  0.520);
const COL_COBALT: vec3f = vec3f(0.090,  0.380,  0.850);
const COL_CYAN: vec3f = vec3f(0.100,  0.880,  1.000);
const COL_CYAN_SOFT: vec3f = vec3f(0.320,  0.960,  1.000);
const COL_CORE: vec3f = vec3f(0.860,  0.985,  1.000);
const COL_ARENA_RED: vec3f = vec3f(0.460,  0.100,  0.120);
const MAT_FLOOR: f32 = 1.0;
const MAT_CLOUD: f32 = 2.0;
const MAT_TALISMAN: f32 = 3.0;
fn loopPhase() -> f32 {
return fract(u.time / 3.0);}
fn rot2(_arg_a: f32) -> mat2x2f {
    var a = _arg_a;

var c: f32 = cos(a);
var s: f32 = sin(a);
return mat2x2f(c, -s, s, c);}
fn hash11(_arg_p: f32) -> f32 {
    var p = _arg_p;

p =  fract(p * 0.1031);
p *= p + 33.33;
p *= p + p;
return fract(p);}
fn hash21(_arg_p: vec2f) -> f32 {
    var p = _arg_p;

var p3: vec3f = fract(vec3f(p.xyx) * 0.1031);
p3 += dot(p3, p3.yzx + 33.33);
return fract((p3.x + p3.y) * p3.z);}
fn vnoise2(_arg_p: vec2f) -> f32 {
    var p = _arg_p;

var i: vec2f = floor(p);
var f: vec2f = fract(p);
var u: vec2f = f * f * (3.0 - 2.0 * f);
return mix(mix(hash21(i), hash21(i + vec2f(1.0, 0.0)), u.x), mix(hash21(i + vec2f(0.0, 1.0)), hash21(i + vec2f(1.0, 1.0)), u.x), u.y);}
fn fbm2(_arg_p: vec2f) -> f32 {
    var p = _arg_p;

var v: f32 = 0.0;
var a: f32 = 0.5;
var m: mat2x2f = mat2x2f(0.8, 0.6, -0.6, 0.8);
for(var i: i32 = 0; i < 4; i = i + 1) {
v += a * vnoise2(p);
p =  m * p * 2.03 + vec2f(13.1, 7.7);
a *= 0.5;
}
return v;}
fn smin(_arg_a: f32,  _arg_b: f32,  _arg_k: f32) -> f32 {
    var a = _arg_a;
    var b = _arg_b;
    var k = _arg_k;

var h: f32 = clamp(0.5 + 0.5 * (b - a) / max(k, 1e-4), 0.0, 1.0);
return mix(b, a, h) - k * h * (1.0 - h);}
fn sdSegment2(_arg_p: vec2f,  _arg_a: vec2f,  _arg_b: vec2f) -> f32 {
    var p = _arg_p;
    var a = _arg_a;
    var b = _arg_b;

var pa: vec2f = p - a;
var ba: vec2f = b - a;
var h: f32 = clamp(dot(pa, ba) / max(dot(ba, ba), 1e-6), 0.0, 1.0);
return length(pa - ba * h);}
fn sdCapsule(_arg_p: vec3f,  _arg_a: vec3f,  _arg_b: vec3f,  _arg_ra: f32,  _arg_rb: f32) -> f32 {
    var p = _arg_p;
    var a = _arg_a;
    var b = _arg_b;
    var ra = _arg_ra;
    var rb = _arg_rb;

var pa: vec3f = p - a;
var ba: vec3f = b - a;
var h: f32 = clamp(dot(pa, ba) / max(dot(ba, ba), 1e-6), 0.0, 1.0);
var r: f32 = mix(ra, rb, h);
return length(pa - ba * h) - r;}
fn sdBox(_arg_p: vec3f,  _arg_b: vec3f) -> f32 {
    var p = _arg_p;
    var b = _arg_b;

var q: vec3f = abs(p) - b;
return length(max(q, vec3f(0.0))) + min(max(q.x, max(q.y, q.z)), 0.0);}
struct CloudSample {
    d: f32,
    crease: f32,
    tailFac: f32,
}
fn cloudCenter() -> vec3f {
var ang: f32 = loopPhase() * TAU;
var hover: f32 = 0.045 * sin(ang);
return vec3f(0.0, 1.18 + hover, 0.0);}
fn mapCloud(_arg_p: vec3f) -> CloudSample {
    var p = _arg_p;

var ang: f32 = loopPhase() * TAU;
var open: f32 = clamp(u.open, 0.0, 1.0);
var expScale: f32 = 1.0 + 0.16 * open;
var c0: vec3f = cloudCenter();
var q: vec3f = p - c0;
q.x -= 0.025 * sin(ang + q.y * 1.4);
var dMin: f32 = 1e5;
var dSec: f32 = 1e5;
var pFace: vec3f = q - vec3f(0.0, -0.02, 0.08);
pFace.z *= 1.22;
var dCore: f32 = length(pFace) - 0.56 * expScale;
dMin =  dCore;
const NUM_LOBES: i32 = 16;
var lobes: array<vec4f, NUM_LOBES>;
lobes[0] =  vec4f(0.24, 0.56, -0.04, 0.36);
lobes[1] =  vec4f(-0.08, 0.54, 0.00, 0.34);
lobes[2] =  vec4f(-0.34, 0.40, -0.05, 0.32);
lobes[3] =  vec4f(0.48, 0.34, -0.02, 0.32);
lobes[4] =  vec4f(-0.66, 0.18, 0.02, 0.36);
lobes[5] =  vec4f(0.72, 0.14, 0.03, 0.35);
lobes[6] =  vec4f(-0.74, -0.08, 0.05, 0.28);
lobes[7] =  vec4f(0.76, -0.10, 0.06, 0.27);
lobes[8] =  vec4f(-0.48, -0.34, 0.08, 0.28);
lobes[9] =  vec4f(0.50, -0.32, 0.08, 0.27);
lobes[10] =  vec4f(-0.24, -0.46, 0.06, 0.23);
lobes[11] =  vec4f(0.26, -0.46, 0.06, 0.23);
lobes[12] =  vec4f(-0.32, 0.22, 0.24, 0.26);
lobes[13] =  vec4f(0.34, 0.24, 0.22, 0.27);
lobes[14] =  vec4f(0.04, 0.34, 0.26, 0.25);
lobes[15] =  vec4f(0.00, -0.34, 0.16, 0.26);
var dSmooth: f32 = dCore;
for(var i: i32 = 0; i < NUM_LOBES; i = i + 1) {
var fi: f32 = f32(i);
var billow: vec3f = vec3f(sin(ang + fi * 1.37), cos(ang + fi * 2.11), sin(ang * 2.0 + fi * 0.93) * 0.5) * 0.024;
var lp: vec3f = lobes[i].xyz * expScale + billow;
var lr: f32 = lobes[i].w * (1.0 + 0.14 * open + 0.035 * sin(ang + fi * 1.9));
var di: f32 = length(q - lp) - lr;
if(di < dMin) {
dSec =  dMin;
dMin =  di;
}
 else if(di < dSec) {
dSec =  di;
}
dSmooth =  smin(dSmooth, di, 0.085);
}
var curlDisp: f32 = 0.016 * sin(q.x * 7.5 + q.y * 5.0 + ang) * cos(q.z * 6.0 - q.y * 4.5);
dSmooth += curlDisp;
var dTail: f32 = 1e5;
var t0: vec3f = vec3f(0.00, -0.42, 0.06);
var t1: vec3f = vec3f(-0.07 + 0.025 * sin(ang), -0.58, 0.05);
var t2: vec3f = vec3f(0.08 + 0.025 * cos(ang), -0.74, 0.04);
var t3: vec3f = vec3f(-0.05 + 0.030 * sin(ang + 1.0), -0.90, 0.03);
var t4: vec3f = vec3f(0.03 + 0.035 * cos(ang + 0.7), -1.04, 0.02);
dTail =  min(dTail, sdCapsule(q, t0, t1, 0.21, 0.16));
dTail =  smin(dTail, sdCapsule(q, t1, t2, 0.15, 0.11), 0.04);
dTail =  smin(dTail, sdCapsule(q, t2, t3, 0.10, 0.06), 0.035);
dTail =  smin(dTail, sdCapsule(q, t3, t4, 0.055, 0.012), 0.025);
var wL: vec3f = vec3f(-0.18 + 0.02 * sin(ang), -0.68, 0.05);
var wR: vec3f = vec3f(0.20 + 0.02 * cos(ang), -0.62, 0.04);
dTail =  smin(dTail, length(q - wL) - 0.095, 0.05);
dTail =  smin(dTail, length(q - wR) - 0.090, 0.05);
var dFinal: f32 = smin(dSmooth, dTail, 0.07);
var gap: f32 = abs(dSec - dMin);
var crease: f32 = 1.0 - smoothstep(0.0, 0.055, gap);
var faceClear: f32 = smoothstep(0.18, 0.42, length(q.xy - vec2f(0.0, -0.02)));
crease *= mix(0.18, 1.0, faceClear);
var tailFac: f32 = smoothstep(-0.28, -0.88, q.y);
tailFac =  clamp(tailFac + 0.35 * smoothstep(0.06, -0.04, dTail - dSmooth) * smoothstep(-0.32, -0.62, q.y), 0.0, 1.0);
var cs: CloudSample;
cs.d =  dFinal;
cs.crease =  crease;
cs.tailFac =  tailFac;
return cs;}
struct TalismanHit {
    d: f32,
    id: i32,
    uv: vec2f,
}
fn talismanLocalPos(_arg_p: vec3f,  _arg_i: i32) -> vec3f {
    var p = _arg_p;
    var i = _arg_i;

var ang: f32 = loopPhase() * TAU;
var open: f32 = clamp(u.open, 0.0, 1.0);
var fi: f32 = f32(i);
var basePos: vec3f;
var baseYaw: f32;
var baseRoll: f32;
var basePitch: f32;
if(i == 0) {
basePos =  vec3f(-1.12, 1.72, 0.14);
baseYaw =  0.24;
baseRoll =  0.42;
basePitch =  -0.14;
}
 else if(i == 1) {
basePos =  vec3f(1.14, 1.82, 0.10);
baseYaw =  -0.26;
baseRoll =  -0.34;
basePitch =  -0.12;
}
 else if(i == 2) {
basePos =  vec3f(-0.96, 0.72, 0.38);
baseYaw =  0.22;
baseRoll =  -0.48;
basePitch =  -0.24;
}
 else {
basePos =  vec3f(0.98, 0.72, 0.36);
baseYaw =  -0.22;
baseRoll =  0.46;
basePitch =  -0.22;
}
var center: vec3f = vec3f(0.0, 1.18, 0.0);
var rel: vec3f = (basePos - center) * (1.0 + 0.14 * open);
var sway: f32 = 0.11 * sin(ang + fi * 1.57);
let _tmp0: vec2f = rot2(sway) * rel.xz;
rel = vec3f(_tmp0.x, rel.y, _tmp0.y);
var pos: vec3f = center + rel + vec3f(0.04 * cos(ang + fi * 2.1), 0.075 * sin(ang + fi * 1.57), 0.04 * sin(ang + fi * 1.2));
var q: vec3f = p - pos;
let _tmp1: vec2f = rot2(-(baseYaw + 0.12 * sin(ang + fi))) * q.xz;
q = vec3f(_tmp1.x, q.y, _tmp1.y);
let _tmp2: vec2f = rot2(-(baseRoll + 0.08 * cos(ang + fi * 1.3))) * q.xy;
q = vec3f(_tmp2.x, _tmp2.y, q.z);
let _tmp3: vec2f = rot2(-(basePitch + 0.06 * sin(ang + fi * 1.7))) * q.yz;
q = vec3f(q.x, _tmp3.x, _tmp3.y);
q.z -= 0.022 * sin(q.y * 9.0 + ang + fi * 1.6);
return q;}
fn mapTalismans(_arg_p: vec3f) -> TalismanHit {
    var p = _arg_p;

var best: TalismanHit;
best.d =  1e5;
best.id =  -1;
best.uv =  vec2f(0.0);
var paperHalf: vec3f = vec3f(0.105, 0.195, 0.008);
for(var i: i32 = 0; i < 4; i = i + 1) {
var q: vec3f = talismanLocalPos(p, i);
var d: f32 = sdBox(q, paperHalf) - 0.004;
if(d < best.d) {
best.d =  d;
best.id =  i;
best.uv =  q.xy / paperHalf.xy;
}
}
return best;}
fn talismanInkPattern(_arg_uv: vec2f) -> f32 {
    var uv = _arg_uv;

var a: vec2f = abs(uv);
var border: f32 = smoothstep(0.84, 0.90, max(a.x, a.y)) * (1.0 - smoothstep(0.95, 0.99, max(a.x, a.y)));
var innerFrame: f32 = smoothstep(0.032, 0.012, abs(max(a.x * 1.06, a.y * 1.02) - 0.78));
var topRing: f32 = smoothstep(0.045, 0.018, abs(length((uv - vec2f(0.0, 0.56)) * vec2f(1.0, 1.35)) - 0.17));
var topDot: f32 = smoothstep(0.065, 0.035, length((uv - vec2f(0.0, 0.56)) * vec2f(1.0, 1.35)));
var spine: f32 = smoothstep(0.042, 0.015, sdSegment2(uv, vec2f(0.0, -0.56), vec2f(0.0, 0.34)));
var s1: f32 = smoothstep(0.040, 0.014, sdSegment2(uv, vec2f(-0.42, 0.24), vec2f(0.42, 0.18)));
var s2: f32 = smoothstep(0.038, 0.014, sdSegment2(uv, vec2f(-0.36, 0.02), vec2f(0.38, 0.07)));
var s3: f32 = smoothstep(0.038, 0.014, sdSegment2(uv, vec2f(-0.34, -0.20), vec2f(0.34, -0.15)));
var s4: f32 = smoothstep(0.036, 0.014, sdSegment2(uv, vec2f(-0.28, -0.44), vec2f(0.00, -0.34)));
var s5: f32 = smoothstep(0.036, 0.014, sdSegment2(uv, vec2f(0.28, -0.44), vec2f(0.00, -0.34)));
var bd: vec2f = uv - vec2f(0.0, -0.62);
var bDia: f32 = smoothstep(0.040, 0.015, abs(abs(bd.x) * 1.2 + abs(bd.y) * 1.6 - 0.16));
var ink: f32 = max(border * 0.9, innerFrame * 0.85);
ink =  max(ink, max(topRing, topDot * 0.8));
ink =  max(ink, spine);
ink =  max(ink, max(max(s1, s2), max(s3, max(s4, s5))));
ink =  max(ink, bDia);
return clamp(ink, 0.0, 1.0);}
fn mapScene(_arg_p: vec3f) -> vec2f {
    var p = _arg_p;

var dFloor: f32 = p.y;
var res: vec2f = vec2f(dFloor, MAT_FLOOR);
var cs: CloudSample = mapCloud(p);
if(cs.d < res.x) {
res =  vec2f(cs.d, MAT_CLOUD);
}
var th: TalismanHit = mapTalismans(p);
if(th.d < res.x) {
res =  vec2f(th.d, MAT_TALISMAN);
}
return res;}
fn calcNormal(_arg_p: vec3f,  _arg_matId: f32) -> vec3f {
    var p = _arg_p;
    var matId = _arg_matId;

if(matId < 1.5) {
return vec3f(0.0, 1.0, 0.0);
}
var e: vec2f = vec2f(0.0022, -0.0022);
var n: vec3f;
if(matId < 2.5) {
n =  e.xyy * mapCloud(p + e.xyy).d +
            e.yyx * mapCloud(p + e.yyx).d +
            e.yxy * mapCloud(p + e.yxy).d +
            e.xxx * mapCloud(p + e.xxx).d;
}
 else {
n =  e.xyy * mapTalismans(p + e.xyy).d +
            e.yyx * mapTalismans(p + e.yyx).d +
            e.yxy * mapTalismans(p + e.yxy).d +
            e.xxx * mapTalismans(p + e.xxx).d;
}
var len: f32 = length(n);
return select(vec3f(0.0, 1.0, 0.0), (n / len), (len > 1e-6));}
fn sdSpectralEye(_arg_p: vec2f,  _arg_flare: f32) -> f32 {
    var p = _arg_p;
    var flare = _arg_flare;

p /= (1.0 + 0.20 * flare);
var wing: f32 = smoothstep(0.04, 0.22, p.x) * (p.x - 0.04) * 0.55;
var q: vec2f = vec2f(p.x, p.y - wing);
var w: f32 = 0.165;
var h: f32 = 0.072 * (1.0 + 0.18 * flare);
var dTop: f32 = (q.y - h * (1.0 - (q.x * q.x) / (w * w)));
var dBot: f32 = (-q.y - h * 0.85 * (1.0 - (q.x * q.x) / (w * w)));
var d: f32 = max(dTop, dBot);
d =  max(d, abs(q.x) - w * 1.15);
return d;}
fn sdForeheadGlyph(_arg_p: vec2f) -> f32 {
    var p = _arg_p;

var d: f32 = 1e5;
d =  min(d, sdSegment2(p, vec2f(0.0, -0.115), vec2f(0.0, 0.125)));
var rRing: f32 = abs(length((p - vec2f(0.0, 0.015)) * vec2f(1.0, 0.92)) - 0.062);
d =  min(d, rRing);
var innerBar: f32 = sdSegment2(p, vec2f(-0.068, 0.015), vec2f(0.068, 0.015));
d =  min(d, innerBar);
var pt: vec2f = p - vec2f(0.0, 0.115);
d =  min(d, abs(abs(pt.x) * 1.4 + abs(pt.y) - 0.022));
var pb: vec2f = p - vec2f(0.0, -0.105);
d =  min(d, abs(abs(pb.x) * 1.4 + abs(pb.y) - 0.020));
return d;}
fn evalFaceFeatures(_arg_p: vec3f,   _arg_N: vec3f, eyeMask: ptr<function, f32>, eyeGlow: ptr<function, f32>, glyphMask: ptr<function, f32>) {
    var p = _arg_p;
    var N = _arg_N;

var open: f32 = clamp(u.open, 0.0, 1.0);
var c0: vec3f = cloudCenter();
var q: vec3f = p - c0;
var frontFace: f32 = smoothstep(0.10, 0.45, N.z) * smoothstep(-0.10, 0.15, q.z);
var ep: vec2f = vec2f(abs(q.x) - 0.205, q.y + 0.055);
ep =  rot2(-0.22) * ep;
var dEye: f32 = sdSpectralEye(ep, open);
*eyeMask =  smoothstep(0.014, -0.008, dEye) * frontFace;
*eyeGlow =  exp(-max(dEye, 0.0) * 13.0) * frontFace;
var gp: vec2f = vec2f(q.x, q.y - 0.145);
var dGlyph: f32 = sdForeheadGlyph(gp);
*glyphMask =  smoothstep(0.014, 0.003, dGlyph) * frontFace;
*glyphMask += 0.35 * exp(-max(dGlyph, 0.0) * 42.0) * frontFace;
*glyphMask =  clamp(*glyphMask, 0.0, 1.0);}
fn shadeFloor(_arg_p: vec3f,  _arg_rd: vec3f,  _arg_neutral: bool) -> vec3f {
    var p = _arg_p;
    var rd = _arg_rd;
    var neutral = _arg_neutral;

var open: f32 = clamp(u.open, 0.0, 1.0);
var ang: f32 = loopPhase() * TAU;
var gPos: vec2f = rot2(0.42) * p.xz;
var tileSize: f32 = 1.05;
var tileUV: vec2f = gPos / tileSize;
var tileID: vec2f = floor(tileUV);
var f: vec2f = fract(tileUV);
var edgeDist: vec2f = min(f, 1.0 - f);
var minEdge: f32 = min(edgeDist.x, edgeDist.y);
var grout: f32 = 1.0 - smoothstep(0.010, 0.026, minEdge);
var tileHash: f32 = hash21(tileID);
var scuffNoise: f32 = fbm2(gPos * 5.2 + tileHash * 11.0);
var edgeScuff: f32 = smoothstep(0.18, 0.02, minEdge) * smoothstep(0.46, 0.72, scuffNoise);
var baseCol: vec3f = COL_FLOOR_BASE * (0.90 + 0.22 * tileHash);
baseCol *= (1.0 - 0.24 * edgeScuff);
var bevel: f32 = smoothstep(0.02, 0.07, f.x) * smoothstep(0.02, 0.07, f.y);
baseCol *= (0.94 + 0.10 * bevel);
var rDist: f32 = length(p.xz);
var arenaRing: f32 = smoothstep(0.14, 0.04, abs(rDist - 4.75));
var thinLine: f32 = smoothstep(0.020, 0.006, abs(gPos.y - 1.55)) * smoothstep(3.8, 0.8, abs(gPos.x));
if(!neutral) {
baseCol =  mix(baseCol, COL_ARENA_RED * 0.75, arenaRing * 0.65);
baseCol =  mix(baseCol, COL_ARENA_RED * 0.55, thinLine * 0.45);
}
baseCol =  mix(baseCol, COL_INK, grout * 0.88);
var sp: vec2f = p.xz - vec2f(0.0, 0.08);
var expScale: f32 = 1.0 + 0.16 * open;
var dSh: f32 = length(sp * vec2f(0.92, 1.15)) - 0.68 * expScale;
dSh =  smin(dSh, length((sp - vec2f(-0.52, -0.05)) * vec2f(1.0, 1.15)) - 0.36 * expScale, 0.10);
dSh =  smin(dSh, length((sp - vec2f(0.54, -0.02)) * vec2f(1.0, 1.15)) - 0.35 * expScale, 0.10);
dSh =  smin(dSh, length((sp - vec2f(-0.28, 0.34)) * vec2f(1.0, 1.15)) - 0.34 * expScale, 0.10);
dSh =  smin(dSh, length((sp - vec2f(0.30, 0.32)) * vec2f(1.0, 1.15)) - 0.34 * expScale, 0.10);
dSh =  smin(dSh, length((sp - vec2f(0.02, -0.40)) * vec2f(1.0, 1.15)) - 0.32 * expScale, 0.10);
var shadowMask: f32 = 1.0 - smoothstep(-0.04, 0.14, dSh);
var shadowCol: vec3f = select(vec3f(0.022, 0.032, 0.068), vec3f(0.038), neutral);
var col: vec3f = mix(baseCol, shadowCol, shadowMask * 0.78);
var dTShL: f32 = length((p.xz - vec2f(-0.92, 0.42)) * vec2f(1.0, 1.4)) - 0.18;
var dTShR: f32 = length((p.xz - vec2f(0.94, 0.40)) * vec2f(1.0, 1.4)) - 0.18;
var tShadow: f32 = max(1.0 - smoothstep(-0.02, 0.14, dTShL), 1.0 - smoothstep(-0.02, 0.14, dTShR));
col =  mix(col, shadowCol, tShadow * 0.42);
var tailPulse: f32 = 0.92 + 0.10 * sin(ang) + 0.25 * open;
var rTail: f32 = length(p.xz - vec2f(0.02, 0.04));
var cyanPool: f32 = exp(-rTail * rTail * 5.2) * 0.48 * tailPulse
                   + exp(-rTail * rTail * 1.15) * 0.14 * tailPulse;
var glowTint: vec3f = select(COL_CYAN, vec3f(0.55), neutral);
col += glowTint * cyanPool * (1.0 - 0.45 * grout);
var arenaFalloff: f32 = 0.72 + 0.36 * exp(-rDist * rDist * 0.085);
col *= arenaFalloff;
var fog: f32 = 1.0 - exp(-rDist * rDist * 0.018);
var fogCol: vec3f = select(vec3f(0.048, 0.056, 0.082), vec3f(0.11), neutral);
col =  mix(col, fogCol, clamp(fog, 0.0, 0.72));
return col;}
fn shadeCloud(_arg_p: vec3f,  _arg_N: vec3f,  _arg_V: vec3f,  _arg_neutral: bool) -> vec3f {
    var p = _arg_p;
    var N = _arg_N;
    var V = _arg_V;
    var neutral = _arg_neutral;

var open: f32 = clamp(u.open, 0.0, 1.0);
var ang: f32 = loopPhase() * TAU;
var cs: CloudSample = mapCloud(p);
var L: vec3f = normalize(vec3f(0.45, 0.78, 0.44));
var ndl: f32 = dot(N, L);
var brush: f32 = (fbm2(p.xy * 6.5 + vec2f(p.z * 3.0, ang * 0.15)) - 0.5) * 0.18;
var tone: f32 = ndl + brush;
var bandMid: f32 = smoothstep(-0.12, -0.02, tone);
var bandLight: f32 = smoothstep(0.40, 0.50, tone);
var colDark: vec3f = select(COL_INDIGO_DARK, vec3f(0.06), neutral);
var colMid: vec3f = select(COL_INDIGO_MID, vec3f(0.16), neutral);
var colLight: vec3f = select(COL_INDIGO_LIGHT, vec3f(0.30), neutral);
var celCol: vec3f = mix(colDark, colMid, bandMid);
celCol =  mix(celCol, colLight, bandLight);
var tailMid: vec3f = select(COL_COBALT, vec3f(0.32), neutral);
var tailTip: vec3f = select(COL_CYAN, vec3f(0.75), neutral);
var tailCol: vec3f = mix(tailMid, tailTip, smoothstep(0.25, 0.92, cs.tailFac));
tailCol *= (0.72 + 0.38 * bandMid);
celCol =  mix(celCol, tailCol, smoothstep(0.08, 0.85, cs.tailFac));
var ndv: f32 = clamp(dot(N, V), 0.0, 1.0);
var fres: f32 = 1.0 - ndv;
var inkCrease: f32 = smoothstep(0.38, 0.72, cs.crease) * (1.0 - 0.65 * cs.tailFac);
var innerInkRing: f32 = smoothstep(0.56, 0.70, fres) * (1.0 - smoothstep(0.74, 0.84, fres));
var inkMask: f32 = clamp(max(inkCrease * 0.90, innerInkRing * 0.75), 0.0, 1.0);
celCol =  mix(celCol, COL_INK, inkMask);
var rimWidth: f32 = 0.70 - 0.06 * open;
var rimMask: f32 = smoothstep(rimWidth, rimWidth + 0.14, fres);
var rimPulse: f32 = 0.95 + 0.08 * sin(ang * 2.0) + 0.25 * open;
var rimCol: vec3f = select(mix(COL_CYAN, COL_CYAN_SOFT, 0.35), vec3f(0.88), neutral);
celCol =  mix(celCol, rimCol * 1.15 * rimPulse, rimMask);
var eyeMask: f32;
var eyeGlow: f32;
var glyphMask: f32;
evalFaceFeatures(p,  N, &eyeMask, &eyeGlow, &glyphMask);
var flareBoost: f32 = 1.0 + 0.45 * open + 0.08 * sin(ang);
var eyeCoreCol: vec3f = select(COL_CORE, vec3f(0.95), neutral);
var eyeHaloCol: vec3f = select(COL_CYAN, vec3f(0.60), neutral);
celCol += eyeHaloCol * eyeGlow * 0.48 * flareBoost;
celCol =  mix(celCol, eyeCoreCol * 1.35 * flareBoost, eyeMask);
var glyphCol: vec3f = select(mix(COL_CYAN, COL_CYAN_SOFT, 0.45), vec3f(0.72), neutral);
celCol =  mix(celCol, glyphCol * (0.95 + 0.35 * open), glyphMask * 0.85);
return celCol;}
fn shadeTalisman(_arg_p: vec3f,  _arg_N: vec3f,  _arg_V: vec3f,  _arg_uv: vec2f,  _arg_neutral: bool) -> vec3f {
    var p = _arg_p;
    var N = _arg_N;
    var V = _arg_V;
    var uv = _arg_uv;
    var neutral = _arg_neutral;

var open: f32 = clamp(u.open, 0.0, 1.0);
var ang: f32 = loopPhase() * TAU;
var ink: f32 = talismanInkPattern(uv);
var L: vec3f = normalize(vec3f(0.45, 0.78, 0.44));
var ndl: f32 = abs(dot(N, L));
var celPaper: f32 = 0.82 + 0.24 * smoothstep(0.35, 0.55, ndl);
var pulse: f32 = 0.94 + 0.08 * sin(ang + p.x * 2.0) + 0.22 * open;
var paperCol: vec3f = select(mix(COL_CYAN, COL_CYAN_SOFT, 0.42), vec3f(0.76), neutral);
var runeCol: vec3f = select(vec3f(0.04, 0.24, 0.42), vec3f(0.14), neutral);
var col: vec3f = paperCol * celPaper * pulse;
col =  mix(col, runeCol, ink * 0.82);
var edge: f32 = smoothstep(0.90, 0.99, max(abs(uv.x), abs(uv.y)));
col =  mix(col, COL_CORE * 1.05, edge * 0.35);
return col;}
fn evalBackdrop(_arg_rd: vec3f,  _arg_neutral: bool) -> vec3f {
    var rd = _arg_rd;
    var neutral = _arg_neutral;

var h: f32 = clamp(rd.y * 0.5 + 0.5, 0.0, 1.0);
if(neutral) {
return mix(vec3f(0.08), vec3f(0.16), h);
}
var low: vec3f = vec3f(0.042, 0.048, 0.072);
var top: vec3f = vec3f(0.055, 0.068, 0.110);
return mix(low, top, smoothstep(0.35, 0.90, h));}
fn evalSparkles(_arg_uv: vec2f,  _arg_ro: vec3f,  _arg_rd: vec3f,  _arg_tLimit: f32,  _arg_neutral: bool) -> vec3f {
    var uv = _arg_uv;
    var ro = _arg_ro;
    var rd = _arg_rd;
    var tLimit = _arg_tLimit;
    var neutral = _arg_neutral;

var ang: f32 = loopPhase() * TAU;
var open: f32 = clamp(u.open, 0.0, 1.0);
var acc: vec3f = vec3f(0.0);
const NUM_SPARKS: i32 = 10;
var spPos: array<vec3f, NUM_SPARKS>;
spPos[0] =  vec3f(-0.75, 2.05, 0.10);
spPos[1] =  vec3f(1.32, 1.28, 0.15);
spPos[2] =  vec3f(-1.18, 1.15, 0.22);
spPos[3] =  vec3f(0.82, 2.18, 0.05);
spPos[4] =  vec3f(-0.55, 0.48, 0.35);
spPos[5] =  vec3f(0.58, 0.52, 0.30);
spPos[6] =  vec3f(1.24, 0.92, 0.20);
spPos[7] =  vec3f(-1.05, 1.48, -0.05);
spPos[8] =  vec3f(0.18, 0.32, 0.25);
spPos[9] =  vec3f(-0.22, 0.38, 0.22);
var sparkCol: vec3f = select(COL_CORE, vec3f(0.85), neutral);
var moteCol: vec3f = select(COL_CYAN, vec3f(0.65), neutral);
for(var i: i32 = 0; i < NUM_SPARKS; i = i + 1) {
var fi: f32 = f32(i);
var p: vec3f = spPos[i];
p.y += 0.07 * sin(ang + fi * 1.3);
p.x += 0.04 * cos(ang + fi * 1.7);
var toP: vec3f = p - ro;
var tProj: f32 = dot(toP, rd);
if(tProj <= 0.05 || tProj > tLimit) { continue; }
var closest: vec3f = ro + rd * tProj;
var diff: vec3f = closest - p;
var right: vec3f = normalize(cross(rd, vec3f(0.0, 1.0, 0.0)));
var up: vec3f = cross(right, rd);
var bp: vec2f = vec2f(dot(diff, right), dot(diff, up));
var twinkle: f32 = 0.65 + 0.35 * sin(ang * 2.0 + fi * 2.1);
twinkle *= (1.0 + 0.35 * open);
if(i < 4) {
var sz: f32 = select(0.048, 0.075, (i == 1));
var ax: f32 = abs(bp.x);
var ay: f32 = abs(bp.y);
var star: f32 = exp(-ax * 38.0 / sz) * exp(-ay * 5.0 / sz)
                       + exp(-ay * 38.0 / sz) * exp(-ax * 5.0 / sz);
var core: f32 = exp(-dot(bp, bp) / max(sz * sz * 0.08, 1e-5));
acc += sparkCol * (star * 0.55 + core * 0.90) * twinkle;
}
 else {
var rp: vec2f = rot2(0.45 * sin(fi * 3.1)) * bp;
var dDia: f32 = abs(rp.x) * 2.2 + abs(rp.y) * 0.9;
var mote: f32 = smoothstep(0.032, 0.010, dDia);
var halo: f32 = exp(-dDia * 38.0) * 0.35;
acc += moteCol * (mote * 0.95 + halo) * twinkle;
}
}
return acc;}
struct TraceResult {
    t: f32,
    matId: f32,
    minCloudDist: f32,
    minTalismanDist: f32,
    tAtMinCloud: f32,
}
fn raymarch(_arg_ro: vec3f,  _arg_rd: vec3f,  _arg_tMax: f32) -> TraceResult {
    var ro = _arg_ro;
    var rd = _arg_rd;
    var tMax = _arg_tMax;

var tr: TraceResult;
tr.t =  -1.0;
tr.matId =  0.0;
tr.minCloudDist =  1e5;
tr.minTalismanDist =  1e5;
tr.tAtMinCloud =  tMax;
var t: f32 = 0.02;
for(var i: i32 = 0; i < 110; i = i + 1) {
var p: vec3f = ro + rd * t;
var dFloor: f32 = p.y;
var cs: CloudSample = mapCloud(p);
var th: TalismanHit = mapTalismans(p);
if(cs.d < tr.minCloudDist) {
tr.minCloudDist =  cs.d;
tr.tAtMinCloud =  t;
}
tr.minTalismanDist =  min(tr.minTalismanDist, th.d);
var d: f32 = dFloor;
var m: f32 = MAT_FLOOR;
if(cs.d < d) {
d =  cs.d;
m =  MAT_CLOUD;
}
if(th.d < d) {
d =  th.d;
m =  MAT_TALISMAN;
}
if(d < 0.0018) {
tr.t =  t;
tr.matId =  m;
break;
}
t += clamp(d * 0.85, 0.004, 0.35);
if(t > tMax) { break; }
}
return tr;}
fn acesToneMap(_arg_x: vec3f) -> vec3f {
    var x = _arg_x;

x =  max(x, vec3f(0.0));
const a: f32 = 2.51;
const b: f32 = 0.03;
const c: f32 = 2.43;
const d: f32 = 0.59;
const e: f32 = 0.14;
return clamp((x * (a * x + b)) / max(x * (c * x + d) + e, vec3f(1e-5)), vec3f(0.0), vec3f(1.0));}
@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
var uv: vec2f = (vec2f(frag_coord.x, u.res.y - frag_coord.y) - 0.5 * u.res.xy) / max(u.res.y, 1.0);
var neutral: bool = (u.light_mode == 1);
var open: f32 = clamp(u.open, 0.0, 1.0);
var ro: vec3f;
var ta: vec3f;
var fov: f32;
if(u.cam_mode == 1) {
ro =  vec3f(0.06, 1.32, 1.72);
ta =  vec3f(0.00, 1.15, 0.10);
fov =  1.85;
}
 else {
ro =  vec3f(0.04, 2.35, 3.45);
ta =  vec3f(0.00, 1.02, 0.00);
fov =  1.48;
}
var cw: vec3f = normalize(ta - ro);
var cu: vec3f = normalize(cross(cw, vec3f(0.0, 1.0, 0.0)));
var cv: vec3f = cross(cu, cw);
var rd: vec3f = normalize(uv.x * cu + uv.y * cv + fov * cw);
var tMax: f32 = 18.0;
var tr: TraceResult = raymarch(ro, rd, tMax);
var col: vec3f;
var tHit: f32 = select(tMax, tr.t, (tr.t > 0.0));
if(tr.t > 0.0) {
var p: vec3f = ro + rd * tr.t;
var N: vec3f = calcNormal(p, tr.matId);
var V: vec3f = -rd;
if(tr.matId < 1.5) {
col =  shadeFloor(p, rd, neutral);
}
 else if(tr.matId < 2.5) {
col =  shadeCloud(p, N, V, neutral);
}
 else {
var th: TalismanHit = mapTalismans(p);
col =  shadeTalisman(p, N, V, th.uv, neutral);
}
}
 else {
col =  evalBackdrop(rd, neutral);
}
if(tr.matId < 1.5 || tr.matId > 2.5) {
var dOut: f32 = max(tr.minCloudDist, 0.0);
if(tr.tAtMinCloud < tHit + 0.05) {
var rimStroke: f32 = 1.0 - smoothstep(0.002, 0.032 + 0.008 * open, dOut);
var outerHalo: f32 = exp(-dOut * 14.0) * (0.42 + 0.22 * open);
var outlineCol: vec3f = select(COL_CYAN, vec3f(0.86), neutral);
col =  mix(col, outlineCol * 1.15, rimStroke * 0.92);
col += outlineCol * outerHalo;
}
}
if(tr.matId < 2.5) {
var dTal: f32 = max(tr.minTalismanDist, 0.0);
var talGlow: f32 = exp(-dTal * 24.0) * (0.28 + 0.14 * open);
col += (select(COL_CYAN, vec3f(0.70), neutral)) * talGlow;
}
col += evalSparkles(uv, ro, rd, tHit, neutral);
var exposure: f32 = select(1.06, 1.05, neutral);
col *= exposure;
var vig: f32 = 1.0 - 0.14 * dot(uv, uv);
col *= clamp(vig, 0.80, 1.0);
col =  acesToneMap(col);
if(neutral) {
var lum: f32 = dot(col, vec3f(0.2126, 0.7152, 0.0722));
col =  vec3f(lum);
}
col =  pow(max(col, vec3f(0.0)), vec3f(1.0 / 2.2));
return vec4f(col, 1.0);}
