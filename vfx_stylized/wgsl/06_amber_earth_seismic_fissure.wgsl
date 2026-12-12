// Ported from vfx_stylized/lib/06_amber_earth_seismic_fissure.glsl by tools/wgsl mechanical translation + manual review.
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
const COL_FLOOR: vec3f = vec3f(0.08,  0.09,  0.12);
const COL_FLOOR_HI: vec3f = vec3f(0.14,  0.145,  0.175);
const COL_INK: vec3f = vec3f(0.026,  0.020,  0.026);
const COL_CLIFF_DARK: vec3f = vec3f(0.24,  0.09,  0.06);
const COL_CLIFF_MID: vec3f = vec3f(0.48,  0.17,  0.09);
const COL_ROCK_SHADOW: vec3f = vec3f(0.26,  0.12,  0.09);
const COL_ROCK_MID: vec3f = vec3f(0.68,  0.34,  0.19);
const COL_ROCK_HI: vec3f = vec3f(0.91,  0.65,  0.45);
const COL_LAVA_RED: vec3f = vec3f(0.80,  0.14,  0.04);
const COL_LAVA_ORANGE: vec3f = vec3f(0.98,  0.45,  0.06);
const COL_LAVA_YELLOW: vec3f = vec3f(1.00,  0.78,  0.18);
const COL_LAVA_CORE: vec3f = vec3f(1.00,  0.94,  0.62);
const COL_DUST_SHADOW: vec3f = vec3f(0.64,  0.32,  0.16);
const COL_DUST_MID: vec3f = vec3f(0.88,  0.55,  0.29);
const COL_DUST_HI: vec3f = vec3f(0.96,  0.77,  0.52);
const MAT_FLOOR: f32 = 1.0;
const MAT_LAVA: f32 = 2.0;
const MAT_SPIKE: f32 = 3.0;
const MAT_DEBRIS: f32 = 4.0;
const MAT_DUST: f32 = 5.0;
fn loopPhase() -> f32 {
return fract(u.time / 3.0);}
fn rot2(_arg_a: f32) -> mat2x2f {
    var a = _arg_a;

var c: f32 = cos(a);
var s: f32 = sin(a);
return mat2x2f(c, -s, s, c);}
fn hash21(_arg_p: vec2f) -> f32 {
    var p = _arg_p;

var p3: vec3f = fract(vec3f(p.xyx) * 0.1031);
p3 += dot(p3, p3.yzx + 33.33);
return fract((p3.x + p3.y) * p3.z);}
fn hash22(_arg_p: vec2f) -> vec2f {
    var p = _arg_p;

var p3: vec3f = fract(vec3f(p.xyx) * vec3f(0.1031, 0.1030, 0.0973));
p3 += dot(p3, p3.yzx + 33.33);
return fract((p3.xx + p3.yz) * p3.zy);}
fn valueNoise2(_arg_p: vec2f) -> f32 {
    var p = _arg_p;

var i: vec2f = floor(p);
var f: vec2f = fract(p);
var u: vec2f = f * f * (3.0 - 2.0 * f);
var a: f32 = hash21(i);
var b: f32 = hash21(i + vec2f(1.0, 0.0));
var c: f32 = hash21(i + vec2f(0.0, 1.0));
var d: f32 = hash21(i + vec2f(1.0, 1.0));
return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);}
fn fbm2(_arg_p: vec2f) -> f32 {
    var p = _arg_p;

var v: f32 = 0.0;
var a: f32 = 0.5;
var m: mat2x2f = mat2x2f(0.8, 0.6, -0.6, 0.8);
for(var i: i32 = 0; i < 3; i = i + 1) {
v += a * valueNoise2(p);
p =  m * p * 2.07 + vec2f(13.1, 7.7);
a *= 0.5;
}
return v;}
fn voronoiCrack(_arg_x: vec2f) -> vec2f {
    var x = _arg_x;

var n: vec2f = floor(x);
var f: vec2f = fract(x);
var mg: vec2f;
var mr: vec2f;
var md: f32 = 8.0;
for(var j: i32 = -1; j <= 1; j = j + 1) {
for(var i: i32 = -1; i <= 1; i = i + 1) {
var g: vec2f = vec2f(f32(i), f32(j));
var o: vec2f = hash22(n + g);
var r: vec2f = g + o - f;
var d: f32 = dot(r, r);
if(d < md) {
md =  d;
mr =  r;
mg =  g;
}
}
}
var md2: f32 = 8.0;
for(var j: i32 = -1; j <= 1; j = j + 1) {
for(var i: i32 = -1; i <= 1; i = i + 1) {
var g: vec2f = mg + vec2f(f32(i), f32(j));
var o: vec2f = hash22(n + g);
var r: vec2f = g + o - f;
if(dot(mr - r, mr - r) > 0.0001) {
md2 =  min(md2, dot(0.5 * (mr + r), normalize(r - mr)));
}
}
}
return vec2f(sqrt(md), md2);}
fn smin(_arg_a: f32,  _arg_b: f32,  _arg_k: f32) -> f32 {
    var a = _arg_a;
    var b = _arg_b;
    var k = _arg_k;

var h: f32 = clamp(0.5 + 0.5 * (b - a) / max(k, 1e-4), 0.0, 1.0);
return mix(b, a, h) - k * h * (1.0 - h);}
fn smax(_arg_a: f32,  _arg_b: f32,  _arg_k: f32) -> f32 {
    var a = _arg_a;
    var b = _arg_b;
    var k = _arg_k;

return -smin(-a, -b, k);}
fn cel3(_arg_v: f32,  _arg_t1: f32,  _arg_t2: f32) -> f32 {
    var v = _arg_v;
    var t1 = _arg_t1;
    var t2 = _arg_t2;

var b1: f32 = smoothstep(t1 - 0.03, t1 + 0.03, v);
var b2: f32 = smoothstep(t2 - 0.03, t2 + 0.03, v);
return 0.5 * b1 + 0.5 * b2;}
struct SceneParams {
    openErupt: f32,
    tLoop: f32,
    magmaPulse: f32,
    emitScale: f32,
}
fn makeParams() -> SceneParams {
var sp: SceneParams;
var o: f32 = clamp(u.open, 0.0, 1.0);
sp.openErupt =  mix(0.78, 1.15, smoothstep(0.0, 1.0, o));
sp.tLoop =  loopPhase() * TAU;
sp.magmaPulse =  0.5 + 0.5 * sin(sp.tLoop);
sp.emitScale = select(1.0, 0.0, (u.light_mode == 1));
return sp;}
fn fissureCenterX(_arg_z: f32) -> f32 {
    var z = _arg_z;

return 0.18 * sin(z * 1.45 + 0.35)
         + 0.09 * sin(z * 3.6 - 0.9)
         + 0.04 * cos(z * 7.1 + 0.4);}
fn fissureSDF2D(_arg_xz: vec2f,  _arg_openErupt: f32) -> f32 {
    var xz = _arg_xz;
    var openErupt = _arg_openErupt;

var jag: f32 = (valueNoise2(xz * 3.2 + vec2f(2.1, -1.3)) - 0.5) * 0.16
              + (valueNoise2(xz * 7.5 + vec2f(-4.2, 5.1)) - 0.5) * 0.06;
var craterP: vec2f = xz - vec2f(0.0, -0.52);
craterP.x *= 0.88;
var dCrater: f32 = length(craterP) - (0.76 * openErupt) + jag * 0.85;
var cx: f32 = fissureCenterX(xz.y);
var halfW: f32 = (0.16 + 0.12 * smoothstep(-0.2, 2.3, xz.y)) * openErupt;
var trenchEnd: f32 = smoothstep(-0.75, -0.25, xz.y);
var dTrench: f32 = abs(xz.x - cx) - halfW * trenchEnd + jag * 0.72;
dTrench =  max(dTrench, -0.68 - xz.y);
var branchR: vec2f = xz - vec2f(0.65, 1.55);
branchR =  rot2(0.55) * branchR;
var dBranchR: f32 = max(abs(branchR.y) - 0.11 * openErupt, abs(branchR.x) - 0.75) + jag * 0.55;
var branchL: vec2f = xz - vec2f(-0.75, 0.75);
branchL =  rot2(-0.35) * branchL;
var dBranchL: f32 = max(abs(branchL.y) - 0.055 * openErupt, abs(branchL.x) - 0.65) + jag * 0.45;
var d: f32 = smin(dCrater, dTrench, 0.10);
d =  smin(d, dBranchR, 0.08);
d =  smin(d, dBranchL, 0.06);
return d;}
fn sdFacetedSpike(_arg_p: vec3f,  _arg_basePos: vec3f,  _arg_tiltZ: f32,  _arg_tiltX: f32,  _arg_yaw: f32,  _arg_height: f32,  _arg_baseRad: f32) -> f32 {
    var p = _arg_p;
    var basePos = _arg_basePos;
    var tiltZ = _arg_tiltZ;
    var tiltX = _arg_tiltX;
    var yaw = _arg_yaw;
    var height = _arg_height;
    var baseRad = _arg_baseRad;

var q: vec3f = p - basePos;
let _tmp0: vec2f = rot2(yaw) * q.xz;
q = vec3f(_tmp0.x, q.y, _tmp0.y);
let _tmp1: vec2f = rot2(tiltZ) * q.xy;
q = vec3f(_tmp1.x, _tmp1.y, q.z);
let _tmp2: vec2f = rot2(tiltX) * q.yz;
q = vec3f(q.x, _tmp2.x, _tmp2.y);
var h: f32 = max(height, 0.15);
var b: f32 = length(q - vec3f(0.0, h * 0.45, 0.0)) - (h * 0.62 + baseRad);
if(b > 0.35) { return b; }
var t: f32 = clamp(q.y / h, 0.0, 1.0);
var chisel: f32 = 1.0 - 0.09 * smoothstep(0.42, 0.55, t) + 0.04 * smoothstep(0.68, 0.76, t);
var r: f32 = baseRad * (1.0 - 0.96 * pow(t, 1.08)) * chisel;
var f0: f32 = dot(q.xz, vec2f(0.00, 1.00)) - r * 0.92;
var f1: f32 = dot(q.xz, vec2f(0.94, 0.34)) - r * 0.88;
var f2: f32 = dot(q.xz, vec2f(0.58, -0.81)) - r * 0.95;
var f3: f32 = dot(q.xz, vec2f(-0.62, -0.78)) - r * 0.86;
var f4: f32 = dot(q.xz, vec2f(-0.95, 0.31)) - r * 0.90;
var notch: f32 = 0.018 * sin(q.y * 5.2 + yaw * 3.0) * (1.0 - t);
var dSide: f32 = smax(f0, f1, 0.014);
dSide =  smax(dSide, f2, 0.014);
dSide =  smax(dSide, f3, 0.014);
dSide =  smax(dSide, f4, 0.014);
dSide += notch;
var dCapTop: f32 = q.y - h;
var dCapBot: f32 = -q.y - 0.28;
return smax(dSide, max(dCapTop, dCapBot), 0.012);}
fn sdRockChunk(_arg_p: vec3f,  _arg_pos: vec3f,  _arg_rad: f32,  _arg_yaw: f32) -> f32 {
    var p = _arg_p;
    var pos = _arg_pos;
    var rad = _arg_rad;
    var yaw = _arg_yaw;

var q: vec3f = p - pos;
let _tmp3: vec2f = rot2(yaw) * q.xz;
q = vec3f(_tmp3.x, q.y, _tmp3.y);
let _tmp4: vec2f = rot2(0.32) * q.xy;
q = vec3f(_tmp4.x, _tmp4.y, q.z);
var d: f32 = dot(abs(q), normalize(vec3f(0.75, 1.0, 0.65))) - rad;
d =  smax(d, abs(q.x) - rad * 0.88, 0.015);
d =  smax(d, abs(q.z) - rad * 0.82, 0.015);
d =  smax(d, q.y - rad * 0.68, 0.015);
d =  smax(d, -q.y - rad * 0.55, 0.015);
return d;}
fn opU(_arg_a: vec2f,  _arg_b: vec2f) -> vec2f {
    var a = _arg_a;
    var b = _arg_b;

return select(b, a, (a.x < b.x));}
fn mapScene(_arg_p: vec3f,  _arg_sp: SceneParams) -> vec2f {
    var p = _arg_p;
    var sp = _arg_sp;

var oe: f32 = sp.openErupt;
var tL: f32 = sp.tLoop;
var dFloor: f32;
var dLava: f32;
if(p.y > 0.35) {
dFloor =  p.y - 0.14;
dLava =  p.y + 0.36 * oe;
}
 else {
var fis: f32 = fissureSDF2D(p.xz, oe);
var heave: f32 = 0.085 * oe * exp(-max(fis, 0.0) * 2.1) * step(-0.15, fis);
var slabStep: f32 = 0.015 * floor(valueNoise2(p.xz * 2.8) * 3.0) * smoothstep(2.2, 0.2, abs(fis));
var floorTopY: f32 = heave + slabStep;
dFloor =  smax(p.y - floorTopY, -fis, 0.025);
var lavaWave: f32 = 0.014 * sin(p.x * 5.0 + tL) * cos(p.z * 4.0 - tL);
dLava =  p.y - (-0.36 * oe + lavaWave);
}
var res: vec2f = opU(vec2f(dFloor, MAT_FLOOR), vec2f(dLava, MAT_LAVA));
if(length(p - vec3(0.0, 1.0, -0.2)) < 3.0) {
var dSpikes: f32 = 1e5;
dSpikes =  min(dSpikes, sdFacetedSpike(p, vec3f(-0.62, -0.18, -0.45), 0.34, 0.08, 0.42, 2.38 * oe, 0.34));
dSpikes =  min(dSpikes, sdFacetedSpike(p, vec3f(0.64, -0.18, -0.48), -0.36, 0.07, -0.38, 2.46 * oe, 0.36));
dSpikes =  min(dSpikes, sdFacetedSpike(p, vec3f(-0.34, -0.22, -0.82), 0.14, -0.06, 1.10, 1.26 * oe, 0.20));
dSpikes =  min(dSpikes, sdFacetedSpike(p, vec3f(0.32, -0.22, -0.85), -0.15, -0.05, -0.95, 1.32 * oe, 0.21));
dSpikes =  min(dSpikes, sdFacetedSpike(p, vec3f(-1.02, -0.12, 0.36), 0.40, 0.18, 0.75, 1.15 * oe, 0.21));
dSpikes =  min(dSpikes, sdFacetedSpike(p, vec3f(0.94, -0.12, 0.44), -0.34, 0.16, -0.65, 0.94 * oe, 0.18));
dSpikes =  min(dSpikes, sdFacetedSpike(p, vec3f(-1.26, -0.10, -0.26), 0.46, 0.05, 1.65, 0.70 * oe, 0.14));
dSpikes =  min(dSpikes, sdFacetedSpike(p, vec3f(1.24, -0.10, -0.24), -0.44, 0.04, -1.55, 0.72 * oe, 0.14));
res =  opU(res, vec2f(dSpikes, MAT_SPIKE));
}
if(abs(p.y) < 1.6 && length(p.xz) < 2.8) {
var dDebris: f32 = 1e5;
dDebris =  min(dDebris, sdRockChunk(p, vec3f(-0.32, 0.08, 1.52), 0.14, 0.4));
dDebris =  min(dDebris, sdRockChunk(p, vec3f(-1.38, 0.05, 0.85), 0.12, 1.2));
dDebris =  min(dDebris, sdRockChunk(p, vec3f(1.32, 0.06, 0.88), 0.13, 2.1));
dDebris =  min(dDebris, sdRockChunk(p, vec3f(0.88, 0.04, 1.92), 0.10, 0.9));
var floatY: f32 = 0.07 * sin(tL + 0.8);
dDebris =  min(dDebris, sdRockChunk(p, vec3f(-0.22, 1.05 * oe + floatY, -0.52), 0.075, tL * 0.2 + 0.5));
res =  opU(res, vec2f(dDebris, MAT_DEBRIS));
}
var dDust: f32 = 1e5;
var bob1: f32 = 0.05 * sin(tL);
var bob2: f32 = 0.05 * cos(tL + 1.2);
if(length(p - vec3(-1.25, 0.28, 2.10)) < 1.35) {
var c: f32 = length(p - vec3f(-1.38, 0.30 + bob1, 2.02)) - 0.44 * oe;
c =  smin(c, length(p - vec3f(-1.02, 0.16 + bob2, 2.18)) - 0.34 * oe, 0.16);
c =  smin(c, length(p - vec3f(-1.72, 0.48 - bob1, 1.85)) - 0.40 * oe, 0.18);
c =  smin(c, length(p - vec3f(-0.78, 0.08 + bob1, 2.42)) - 0.26 * oe, 0.14);
dDust =  min(dDust, c);
}
if(length(p - vec3(1.65, 0.60, 0.18)) < 1.35) {
var c: f32 = length(p - vec3f(1.42, 0.46 + bob2, 0.32)) - 0.28 * oe;
c =  smin(c, length(p - vec3f(1.76, 0.62 + bob1, 0.12)) - 0.36 * oe, 0.16);
c =  smin(c, length(p - vec3f(2.10, 0.82 - bob2, -0.08)) - 0.42 * oe, 0.18);
c =  smin(c, length(p - vec3f(1.12, 0.34 + bob1, 0.46)) - 0.18 * oe, 0.12);
dDust =  min(dDust, c);
}
if(length(p - vec3(0.05, 1.18 * oe, -0.57)) < 0.72) {
var rise: f32 = 0.09 * sin(tL - 0.5);
var c: f32 = length(p - vec3f(0.06, 1.22 * oe + rise, -0.58)) - 0.22 * oe;
c =  smin(c, length(p - vec3f(-0.08, 1.14 * oe - rise * 0.6, -0.54)) - 0.16 * oe, 0.11);
c =  smin(c, length(p - vec3f(0.18, 1.12 * oe + rise * 0.5, -0.60)) - 0.15 * oe, 0.11);
dDust =  min(dDust, c);
}
res =  opU(res, vec2f(dDust, MAT_DUST));
return res;}
fn raymarch(_arg_ro: vec3f,  _arg_rd: vec3f,  _arg_sp: SceneParams) -> vec2f {
    var ro = _arg_ro;
    var rd = _arg_rd;
    var sp = _arg_sp;

var t: f32 = 0.0;
var matID: f32 = 0.0;
for(var i: i32 = 0; i < 64; i = i + 1) {
var p: vec3f = ro + rd * t;
if(p.y > 3.2 && rd.y > 0.0) { break; }
var h: vec2f = mapScene(p, sp);
if(h.x < 0.003) {
matID =  h.y;
break;
}
t += h.x * 0.92;
if(t > 16.0) { break; }
}
return vec2f(t, matID);}
fn calcNormal(_arg_p: vec3f,  _arg_sp: SceneParams) -> vec3f {
    var p = _arg_p;
    var sp = _arg_sp;

const h: f32 = 0.0028;
const k: vec2f = vec2f(1.0, -1.0);
var n: vec3f = k.xyy * mapScene(p + k.xyy * h, sp).x +
             k.yyx * mapScene(p + k.yyx * h, sp).x +
             k.yxy * mapScene(p + k.yxy * h, sp).x +
             k.xxx * mapScene(p + k.xxx * h, sp).x;
var len: f32 = length(n);
return select(vec3f(0.0, 1.0, 0.0), (n / len), (len > 1e-6));}
fn calcShadow(_arg_ro: vec3f,  _arg_rd: vec3f,  _arg_mint: f32,  _arg_maxt: f32,  _arg_sp: SceneParams) -> f32 {
    var ro = _arg_ro;
    var rd = _arg_rd;
    var mint = _arg_mint;
    var maxt = _arg_maxt;
    var sp = _arg_sp;

var res: f32 = 1.0;
var t: f32 = mint;
for(var i: i32 = 0; i < 16; i = i + 1) {
var h: f32 = mapScene(ro + rd * t, sp).x;
res =  min(res, 10.0 * h / t);
t += clamp(h, 0.05, 0.35);
if(res < 0.02 || t > maxt) { break; }
}
return clamp(res, 0.0, 1.0);}
fn calcCrease(_arg_p: vec3f,  _arg_n: vec3f,  _arg_sp: SceneParams) -> f32 {
    var p = _arg_p;
    var n = _arg_n;
    var sp = _arg_sp;

var e: f32 = 0.018;
var d0: f32 = mapScene(p, sp).x;
var t1: vec3f = normalize(select(cross(n, vec3f(1.0, 0.0, 0.0)), cross(n, vec3f(0.0, 1.0, 0.0)), abs(n.y) < 0.9));
var t2: vec3f = cross(n, t1);
var lap: f32 = abs(mapScene(p + t1 * e, sp).x + mapScene(p - t1 * e, sp).x - 2.0 * d0)
              + abs(mapScene(p + t2 * e, sp).x + mapScene(p - t2 * e, sp).x - 2.0 * d0);
return smoothstep(0.0045, 0.016, lap);}
fn shadeLava(_arg_p: vec3f,  _arg_sp: SceneParams) -> vec3f {
    var p = _arg_p;
    var sp = _arg_sp;

var uv: vec2f = p.xz * 1.85;
var drift: vec2f = vec2f(0.12 * sin(sp.tLoop), 0.14 * cos(sp.tLoop));
var warp: vec2f = vec2f(fbm2(uv * 1.4 + drift), fbm2(uv * 1.4 - drift + 4.3));
var vor: vec2f = voronoiCrack(uv * 1.55 + warp * 0.55);
var coreDist: f32 = length(p.xz - vec2f(0.0, -0.52));
var coreBoost: f32 = exp(-coreDist * 1.15);
var vein: f32 = 1.0 - smoothstep(0.02, 0.14, vor.y);
var heat: f32 = clamp(0.42 + 0.34 * vein + 0.32 * coreBoost + 0.14 * sp.magmaPulse - 0.22 * vor.x, 0.0, 1.0);
var col: vec3f = COL_LAVA_RED;
col =  mix(col, COL_LAVA_ORANGE, smoothstep(0.24, 0.29, heat));
col =  mix(col, COL_LAVA_YELLOW, smoothstep(0.50, 0.56, heat));
col =  mix(col, COL_LAVA_CORE, smoothstep(0.76, 0.83, heat));
var crustLine: f32 = smoothstep(0.04, 0.01, abs(vor.y - 0.18)) * (1.0 - coreBoost);
col =  mix(col, COL_LAVA_RED * 0.65, crustLine * 0.65);
if(sp.emitScale < 0.5) {
var g: f32 = mix(0.22, 0.46, heat);
col =  vec3f(g);
}
return col;}
fn shadeFloor(_arg_p: vec3f,  _arg_n: vec3f,  _arg_rd: vec3f,  _arg_lightDir: vec3f,  _arg_sh: f32,  _arg_sp: SceneParams, frag_coord: vec4f) -> vec3f {
    var p = _arg_p;
    var n = _arg_n;
    var rd = _arg_rd;
    var lightDir = _arg_lightDir;
    var sh = _arg_sh;
    var sp = _arg_sp;

var fis: f32 = fissureSDF2D(p.xz, sp.openErupt);
var isCliff: f32 = 1.0 - smoothstep(0.45, 0.72, n.y);
var gridUV: vec2f = p.xz * 0.85;
var gFrac: vec2f = abs(fract(gridUV - 0.5) - 0.5) / max(vec2f(fwidth(gridUV)), vec2f(0.004));
var gridLine: f32 = 1.0 - smoothstep(0.0, 2.2, min(gFrac.x, gFrac.y));
var tileId: f32 = hash21(floor(gridUV));
var baseFloor: vec3f = mix(COL_FLOOR, COL_FLOOR_HI, 0.28 + 0.45 * tileId);
var arenaR: f32 = length(p.xz - vec2f(0.0, -0.35));
var rimRing: f32 = smoothstep(3.85, 3.92, arenaR) * (1.0 - smoothstep(4.28, 4.35, arenaR));
var rimInk: f32 = smoothstep(0.05, 0.01, abs(arenaR - 3.88)) + smoothstep(0.05, 0.01, abs(arenaR - 4.32));
baseFloor =  mix(baseFloor, vec3f(0.54, 0.15, 0.11), rimRing * 0.85);
var ndotl: f32 = dot(n, lightDir);
var lit: f32 = cel3(ndotl * (0.45 + 0.55 * sh), 0.15, 0.55);
var topCol: vec3f = mix(baseFloor * 0.72, baseFloor * 1.38, lit);
topCol =  mix(topCol, COL_INK, clamp(gridLine * 0.85 + rimInk * 0.9, 0.0, 1.0));
var magmaUp: f32 = clamp(0.65 - p.y * 1.4, 0.0, 1.0);
var cliffCel: f32 = cel3(dot(n, normalize(vec3f(-p.x, 0.2, 0.4))) * 0.5 + 0.5, 0.35, 0.72);
var cliffCol: vec3f = mix(COL_CLIFF_DARK, COL_CLIFF_MID, cliffCel);
var striation: f32 = smoothstep(0.06, 0.015, abs(fract(p.x * 3.8 + p.z * 3.8 + fbm2(p.xz * 4.0) * 0.4) - 0.5));
cliffCol =  mix(cliffCol, COL_INK, striation * 0.55);
cliffCol += mix(COL_LAVA_ORANGE, COL_LAVA_YELLOW, magmaUp) * (0.42 + 0.25 * sp.magmaPulse) * magmaUp * sp.emitScale;
var col: vec3f = mix(topCol, cliffCol, isCliff);
var lipGlow: f32 = exp(-max(fis, 0.0) * 5.2) * (0.75 + 0.25 * sp.magmaPulse);
var vor: vec2f = voronoiCrack(p.xz * 2.1 + vec2f(0.4, -0.7));
var nearFissure: f32 = exp(-max(fis, 0.0) * 1.65);
var crackMask: f32 = (1.0 - smoothstep(0.012, 0.055, vor.y)) * smoothstep(0.22, 0.65, nearFissure);
var crackCol: vec3f = mix(COL_LAVA_ORANGE, COL_LAVA_YELLOW, smoothstep(0.04, 0.012, vor.y));
col += COL_LAVA_ORANGE * lipGlow * 0.48 * (1.0 - isCliff) * sp.emitScale;
col =  mix(col, mix(COL_INK, crackCol, sp.emitScale), crackMask * 0.92);
var craterGlow: f32 = exp(-length(p.xz - vec2f(0.0, -0.45)) * 0.52);
col += vec3f(0.42, 0.14, 0.04) * craterGlow * (0.35 + 0.15 * sp.magmaPulse) * sp.emitScale;
var lipInk: f32 = smoothstep(0.065, 0.012, abs(fis)) * (1.0 - isCliff * 0.4);
col =  mix(col, COL_INK, lipInk * 0.72 * (1.0 - crackMask));
var stp: vec2f = floor(vec2f(frag_coord.x, u.res.y - frag_coord.y) * 0.5);
var stipple: f32 = step(0.65, hash21(stp)) * (1.0 - sh) * (1.0 - isCliff) * 0.08;
col += vec3f(0.28, 0.12, 0.05) * stipple;
return col;}
fn shadeSpike(_arg_p: vec3f,  _arg_n: vec3f,  _arg_rd: vec3f,  _arg_lightDir: vec3f,  _arg_sh: f32,  _arg_crease: f32,  _arg_sp: SceneParams) -> vec3f {
    var p = _arg_p;
    var n = _arg_n;
    var rd = _arg_rd;
    var lightDir = _arg_lightDir;
    var sh = _arg_sh;
    var crease = _arg_crease;
    var sp = _arg_sp;

var ndotl: f32 = dot(n, lightDir);
var band: f32 = cel3(ndotl * (0.35 + 0.65 * sh), 0.16, 0.58);
var col: vec3f = mix(COL_ROCK_SHADOW, COL_ROCK_MID, smoothstep(0.0, 0.5, band));
col =  mix(col, COL_ROCK_HI, smoothstep(0.5, 1.0, band));
var tipDark: f32 = smoothstep(1.2, 2.3, p.y);
col =  mix(col, col * vec3f(0.88, 0.85, 0.88), tipDark * 0.35);
var hFactor: f32 = clamp(1.0 - (p.y + 0.15) / (1.35 * sp.openErupt + 0.1), 0.0, 1.0);
var downFacing: f32 = clamp(0.55 - 0.55 * n.y, 0.0, 1.0);
var magmaBounce: vec3f = mix(COL_LAVA_ORANGE, COL_LAVA_YELLOW, hFactor * 0.6);
col += magmaBounce * hFactor * (0.38 + 0.32 * downFacing) * (0.8 + 0.2 * sp.magmaPulse) * sp.emitScale;
var vor: vec2f = voronoiCrack(vec2f(p.x * 2.4 + p.z * 1.9, p.y * 2.1));
var veinReach: f32 = clamp(1.0 - (p.y + 0.05) / (1.15 * sp.openErupt + 0.15), 0.0, 1.0);
var vein: f32 = (1.0 - smoothstep(0.015, 0.065, vor.y)) * smoothstep(0.18, 0.58, veinReach);
var veinCol: vec3f = mix(COL_LAVA_ORANGE, COL_LAVA_CORE, smoothstep(0.05, 0.015, vor.y) * (0.7 + 0.3 * sp.magmaPulse));
col =  mix(col, mix(COL_INK, veinCol, sp.emitScale), vein * 0.95);
var dryCrack: f32 = (1.0 - smoothstep(0.012, 0.032, vor.y)) * smoothstep(0.35, 0.05, veinReach);
col =  mix(col, COL_INK, dryCrack * 0.65);
var ndotv: f32 = max(dot(n, -rd), 0.0);
var fresnelInk: f32 = 1.0 - smoothstep(0.14, 0.25, ndotv);
var inkMask: f32 = clamp(max(fresnelInk, crease * 0.85), 0.0, 1.0);
col =  mix(col, COL_INK, inkMask * (1.0 - vein * 0.7));
return col;}
fn shadeDust(_arg_p: vec3f,  _arg_n: vec3f,  _arg_rd: vec3f,  _arg_lightDir: vec3f,  _arg_sp: SceneParams) -> vec3f {
    var p = _arg_p;
    var n = _arg_n;
    var rd = _arg_rd;
    var lightDir = _arg_lightDir;
    var sp = _arg_sp;

var ndotl: f32 = dot(n, lightDir);
var band: f32 = cel3(ndotl, 0.05, 0.48);
var col: vec3f = mix(COL_DUST_SHADOW, COL_DUST_MID, smoothstep(0.0, 0.5, band));
col =  mix(col, COL_DUST_HI, smoothstep(0.5, 1.0, band));
var under: f32 = clamp(0.5 - 0.5 * n.y, 0.0, 1.0) * exp(-length(p.xz) * 0.45);
col += COL_LAVA_ORANGE * under * (0.28 + 0.12 * sp.magmaPulse) * sp.emitScale;
var ndotv: f32 = max(dot(n, -rd), 0.0);
var rimInk: f32 = 1.0 - smoothstep(0.12, 0.24, ndotv);
col =  mix(col, vec3f(0.24, 0.10, 0.06), rimInk * 0.78);
return col;}
fn addAtmosphereAndEmbers(_arg_col: vec3f,  _arg_ro: vec3f,  _arg_rd: vec3f,  _arg_hitT: f32,  _arg_sp: SceneParams) -> vec3f {
    var col = _arg_col;
    var ro = _arg_ro;
    var rd = _arg_rd;
    var hitT = _arg_hitT;
    var sp = _arg_sp;

var corePos: vec3f = vec3f(0.0, 0.22 * sp.openErupt, -0.52);
var tProj: f32 = clamp(dot(corePos - ro, rd), 0.0, hitT);
var closest: vec3f = ro + rd * tProj;
var dCore: f32 = length((closest - corePos) * vec3f(1.0, 0.62, 1.0));
var glow: f32 = exp(-dCore * 1.45) * sp.openErupt * (0.78 + 0.22 * sp.magmaPulse);
col += mix(COL_LAVA_ORANGE, COL_LAVA_YELLOW, exp(-dCore * 2.4)) * glow * 0.42;
for(var i: i32 = 0; i < 10; i = i + 1) {
var fi: f32 = f32(i);
var seed: f32 = hash21(vec2f(fi * 17.3, 4.1));
var life: f32 = fract(loopPhase() + seed);
var angle: f32 = fi * 2.39996 + life * 2.4;
var rad: f32 = (0.10 + 0.36 * life) * sp.openErupt;
var ep: vec3f = vec3f(cos(angle) * rad, 0.12 + life * 2.25 * sp.openErupt, -0.52 + sin(angle) * rad * 0.7);
var te: f32 = dot(ep - ro, rd);
if(te > 0.1 && te < hitT) {
var d: f32 = length((ro + rd * te) - ep);
var sz: f32 = mix(0.036, 0.012, life);
var ember: f32 = 1.0 - smoothstep(sz * 0.45, sz, d);
var fade: f32 = smoothstep(0.0, 0.12, life) * (1.0 - smoothstep(0.75, 1.0, life));
var eCol: vec3f = mix(COL_LAVA_YELLOW, COL_LAVA_ORANGE, life);
col =  mix(col, eCol, ember * fade * 0.92);
}
}
return col;}
@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
var uv: vec2f = (vec2f(frag_coord.x, u.res.y - frag_coord.y) - 0.5 * u.res.xy) / max(u.res.y, 1.0);
var sp: SceneParams = makeParams();
var ro: vec3f;
var ta: vec3f;
var fl: f32 = 1.58;
if(u.cam_mode == 1) {
ro =  vec3f(-1.35, 1.55, 2.75);
ta =  vec3f(0.05, 0.52, -0.15);
fl =  1.48;
}
 else if(u.cam_mode == 2) {
var a: f32 = 0.55 * sin(sp.tLoop);
ro =  vec3f(2.85 * sin(a), 3.15, 3.65 * cos(a));
ta =  vec3f(0.0, 0.32, -0.15);
fl =  1.55;
}
 else {
ro =  vec3f(0.0, 2.52, 3.62);
ta =  vec3f(0.0, 0.42, -0.22);
fl =  1.58;
}
var cw: vec3f = normalize(ta - ro);
var cu: vec3f = normalize(cross(cw, vec3f(0.0, 1.0, 0.0)));
var cv: vec3f = cross(cu, cw);
var rd: vec3f = normalize(uv.x * cu + uv.y * cv + fl * cw);
var lightDir: vec3f;
if(u.light_mode == 1) {
lightDir =  normalize(vec3f(-0.65, 0.72, -0.45));
}
 else if(u.light_mode == 2) {
lightDir =  normalize(vec3f(0.25, 0.42, -0.65));
}
 else {
lightDir =  normalize(vec3f(0.58, 0.78, 0.36));
}
var bgCol: vec3f = mix(vec3f(0.055, 0.052, 0.068), vec3f(0.11, 0.075, 0.070), smoothstep(-0.1, 0.55, uv.y));
var hit: vec2f = raymarch(ro, rd, sp);
var t: f32 = hit.x;
var matID: f32 = hit.y;
var col: vec3f = bgCol;
if(matID > 0.5) {
var p: vec3f = ro + rd * t;
var n: vec3f = calcNormal(p, sp);
if(matID < 1.5) {
var sh: f32 = calcShadow(p + n * 0.02, lightDir, 0.04, 5.5, sp);
col =  shadeFloor(p, n, rd, lightDir, sh, sp, frag_coord);
}
 else if(matID < 2.5) {
col =  shadeLava(p, sp);
}
 else if(matID < 3.5) {
var sh: f32 = calcShadow(p + n * 0.02, lightDir, 0.04, 4.5, sp);
var crease: f32 = calcCrease(p, n, sp);
col =  shadeSpike(p, n, rd, lightDir, sh, crease, sp);
}
 else if(matID < 4.5) {
var sh: f32 = calcShadow(p + n * 0.02, lightDir, 0.04, 3.5, sp);
var crease: f32 = calcCrease(p, n, sp);
col =  shadeSpike(p, n, rd, lightDir, sh, crease, sp) * 0.82;
}
 else {
col =  shadeDust(p, n, rd, lightDir, sp);
}
var fog: f32 = 1.0 - exp(-max(t - 4.2, 0.0) * 0.16);
col =  mix(col, bgCol, clamp(fog, 0.0, 0.75));
}
if(sp.emitScale > 0.5) {
col =  addAtmosphereAndEmbers(col, ro, rd, select(12.0, t, (matID > 0.5)), sp);
}
var vig: f32 = 1.0 - 0.16 * dot(uv, uv);
col *= clamp(vig, 0.76, 1.0);
var peak: f32 = max(col.r, max(col.g, col.b));
if(peak > 0.85) {
var compressed: f32 = 0.85 + 0.135 * tanh((peak - 0.85) * 2.2);
col *= compressed / peak;
}
if(u.light_mode == 1) {
var lum: f32 = dot(col, vec3f(0.2126, 0.7152, 0.0722));
col =  max(vec3f(lum), vec3f(0.022));
}
 else {
col =  max(col, vec3f(0.022, 0.018, 0.024));
}
col =  clamp(col, vec3f(0.0), vec3f(0.992));
if (any(col != col) || any(abs(col) > vec3f(3.402823e38))) {
col = select(COL_FLOOR, vec3f(0.09), (u.light_mode == 1));
}
return vec4f(col, 1.0);}
