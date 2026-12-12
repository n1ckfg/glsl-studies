// Ported from vfx_stylized/lib/05_frost_teal_ice_nova_spikes.glsl by tools/wgsl mechanical translation + manual review.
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
const COL_INK: vec3f = vec3f(0.032,  0.042,  0.062);
const COL_ABYSS: vec3f = vec3f(0.045,  0.22,  0.34);
const COL_ICE_SHADOW: vec3f = vec3f(0.11,  0.44,  0.66);
const COL_ICE_MID: vec3f = vec3f(0.36,  0.81,  0.96);
const COL_ICE_LIGHT: vec3f = vec3f(0.82,  0.95,  1.00);
const COL_ICE_WHITE: vec3f = vec3f(0.95,  0.99,  1.00);
const COL_SLAB_TOP: vec3f = vec3f(0.68,  0.86,  0.95);
const COL_SLAB_SIDE: vec3f = vec3f(0.24,  0.64,  0.84);
const COL_CORE_CYAN: vec3f = vec3f(0.18,  0.88,  1.00);
const MAT_FLOOR: f32 = 1.0;
const MAT_SLAB: f32 = 2.0;
const MAT_SPIKE: f32 = 3.0;
const MAT_SHARD: f32 = 4.0;
const MAT_ABYSS: f32 = 5.0;
const MAT_RIM: f32 = 6.0;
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
fn hash12(_arg_p: vec2f) -> f32 {
    var p = _arg_p;

var p3: vec3f = fract(vec3f(p.xyx) * 0.1031);
p3 += dot(p3, p3.yzx + 33.33);
return fract((p3.x + p3.y) * p3.z);}
fn vnoise2(_arg_p: vec2f) -> f32 {
    var p = _arg_p;

var i: vec2f = floor(p);
var f: vec2f = fract(p);
var u: vec2f = f * f * (3.0 - 2.0 * f);
return mix(mix(hash12(i + vec2f(0.0, 0.0)), hash12(i + vec2f(1.0, 0.0)), u.x), mix(hash12(i + vec2f(0.0, 1.0)), hash12(i + vec2f(1.0, 1.0)), u.x), u.y);}
fn fbm2(_arg_p: vec2f) -> f32 {
    var p = _arg_p;

var v: f32 = 0.0;
var a: f32 = 0.5;
var m: mat2x2f = mat2x2f(0.80, -0.60, 0.60, 0.80);
for(var i: i32 = 0; i < 4; i = i + 1) {
v += a * vnoise2(p);
p =  m * p * 2.03 + vec2f(11.3, 7.1);
a *= 0.5;
}
return v;}
fn safeNorm(_arg_v: vec3f) -> vec3f {
    var v = _arg_v;

var l: f32 = length(v);
return select(vec3f(0.0, 1.0, 0.0), v / l, l > 1e-6);}
fn sdHex2D(_arg_p: vec2f) -> f32 {
    var p = _arg_p;

p =  abs(p);
return max(p.x * 0.8660254 + p.y * 0.5, p.y);}
fn sdHexCrystal(_arg_p: vec3f,  _arg_r: f32,  _arg_h: f32,  _arg_tipFrac: f32) -> f32 {
    var p = _arg_p;
    var r = _arg_r;
    var h = _arg_h;
    var tipFrac = _arg_tipFrac;

var tipY: f32 = h * (1.0 - tipFrac);
var tipH: f32 = max(h * tipFrac, 0.05);
var hexD: f32 = sdHex2D(p.xz);
var shaftSlope: f32 = 0.05;
var rAtY: f32 = r * (0.90 + 0.14 * clamp(p.y / max(tipY, 0.05), 0.0, 1.0));
var dShaft: f32 = (hexD - rAtY) * 0.998;
var rTop: f32 = r * 1.04;
var tipN: vec2f = normalize(vec2f(tipH, rTop));
var dTip: f32 = dot(vec2f(hexD, p.y - tipY), tipN) - rTop * tipN.x;
var dBase: f32 = -p.y;
return max(max(dShaft, dTip), dBase);}
fn sdHexShard(_arg_p: vec3f,  _arg_r: f32,  _arg_hTop: f32,  _arg_hBot: f32) -> f32 {
    var p = _arg_p;
    var r = _arg_r;
    var hTop = _arg_hTop;
    var hBot = _arg_hBot;

var hexD: f32 = sdHex2D(p.xz);
var nTop: vec2f = normalize(vec2f(hTop, r));
var nBot: vec2f = normalize(vec2f(hBot, r));
var dTop: f32 = dot(vec2f(hexD, p.y), nTop) - r * nTop.x;
var dBot: f32 = dot(vec2f(hexD, -p.y), nBot) - r * nBot.x;
return max(dTop, dBot);}
fn toSpikeLocal(_arg_p: vec3f,  _arg_basePos: vec3f,  _arg_yaw: f32,  _arg_tilt: f32,  _arg_spin: f32) -> vec3f {
    var p = _arg_p;
    var basePos = _arg_basePos;
    var yaw = _arg_yaw;
    var tilt = _arg_tilt;
    var spin = _arg_spin;

var q: vec3f = p - basePos;
let _tmp0: vec2f = rot2(-yaw) * q.xz;
q = vec3f(_tmp0.x, q.y, _tmp0.y);
let _tmp1: vec2f = rot2(-tilt) * q.xy;
q = vec3f(_tmp1.x, _tmp1.y, q.z);
let _tmp2: vec2f = rot2(spin) * q.xz;
q = vec3f(_tmp2.x, q.y, _tmp2.y);
return q;}
fn getPhase() -> f32 {
return u.time * (TAU / 3.0);}
fn getErupt() -> f32 {
var o: f32 = clamp(u.open, 0.0, 1.0);
var pulse: f32 = 0.045 * sin(getPhase());
return mix(0.58, 1.12, o) + pulse;}
fn craterInnerR(_arg_ang: f32) -> f32 {
    var ang = _arg_ang;

var j: f32 = 0.11 * sin(ang * 5.0 + 0.4)
            + 0.07 * cos(ang * 9.0 - 1.1)
            + 0.04 * sin(ang * 13.0 + 2.3);
return 1.18 + j;}
fn craterOuterR(_arg_ang: f32) -> f32 {
    var ang = _arg_ang;

var j: f32 = 0.16 * sin(ang * 4.0 - 0.7)
            + 0.10 * cos(ang * 7.0 + 1.5)
            + 0.06 * sin(ang * 11.0 + 0.2);
return 1.88 + j;}
fn slabCrackDist(_arg_ang: f32,  _arg_r: f32) -> f32 {
    var ang = _arg_ang;
    var r = _arg_r;

var aNorm: f32 = fract(ang / TAU + 1.0);
var seg: f32 = aNorm * 9.0;
var id: f32 = floor(seg);
var f: f32 = fract(seg);
var jitter: f32 = (hash11(id * 17.3 + 3.1) - 0.5) * 0.24;
var zig: f32 = 0.055 * sin(r * 14.0 + id * 4.7) + 0.03 * cos(r * 25.0 - id * 2.1);
var dEdge: f32 = min(abs(f - 0.5 + jitter + zig), min(abs(f + jitter + zig), abs(f - 1.0 + jitter + zig)));
var seam: f32 = abs(fract(seg + 0.5 + jitter + zig) - 0.5);
return seam * (TAU / 9.0) * max(r, 0.8);}
fn opMin(_arg_a: vec2f,  _arg_b: vec2f) -> vec2f {
    var a = _arg_a;
    var b = _arg_b;

return select(b, a, a.x < b.x);}
fn mapCrystals(_arg_p: vec3f) -> vec2f {
    var p = _arg_p;

var erupt: f32 = getErupt();
var phase: f32 = getPhase();
var res: vec2f = vec2f(1e5, MAT_SPIKE);
var boundAll: f32 = length(p - vec3f(0.0, 1.35, 0.0)) - 4.1;
if(boundAll > 0.25) {
return vec2f(boundAll, MAT_SPIKE);
}
var rXZ: f32 = length(p.xz);
if(rXZ < 0.85 && p.y > -0.35 && p.y < 3.65) {
var q: vec3f = p - vec3f(0.0, -0.15, 0.0);
let _tmp3: vec2f = rot2(0.28) * q.xz;
q = vec3f(_tmp3.x, q.y, _tmp3.y);
var h: f32 = 2.95 * erupt;
var r: f32 = 0.31;
var dMain: f32 = sdHexCrystal(q, r, h, 0.28);
var notch1: f32 = length(q - vec3f(0.29, 0.92 * erupt, 0.10)) - 0.14;
var notch2: f32 = length(q - vec3f(-0.27, 1.25 * erupt, -0.06)) - 0.12;
dMain =  max(dMain, -min(notch1, notch2));
res =  opMin(res, vec2f(dMain, MAT_SPIKE));
}
if(rXZ > 0.65 && rXZ < 3.95 && p.y > -0.35 && p.y < 2.65) {
var spAngles: array<f32, 10> = array<f32, 10>(
            -0.55, 0.08, 0.62, 1.28, 1.95, 2.52, 3.05, 3.68, 4.32, 5.02
        );
var spHeights: array<f32, 10> = array<f32, 10>(
            1.78, 1.65, 1.48, 1.35, 1.85, 1.68, 1.32, 1.45, 1.92, 1.15
        );
var spRadii: array<f32, 10> = array<f32, 10>(
            0.24, 0.22, 0.19, 0.18, 0.23, 0.22, 0.18, 0.19, 0.25, 0.16
        );
var spTilts: array<f32, 10> = array<f32, 10>(
            0.96, 1.16, 0.86, 0.62, 0.78, 0.92, 1.12, 1.05, 1.08, 1.22
        );
var spDist: array<f32, 10> = array<f32, 10>(
            1.48, 1.55, 1.42, 1.26, 1.38, 1.46, 1.50, 1.45, 1.52, 1.58
        );
for(var i: i32 = 0; i < 10; i = i + 1) {
var ang: f32 = spAngles[i];
var ca: f32 = cos(ang);
var sa: f32 = sin(ang);
var base: vec3f = vec3f(ca * spDist[i], -0.04, sa * spDist[i]);
var breathe: f32 = 1.0 + 0.03 * sin(phase + f32(i) * 0.9);
var h: f32 = spHeights[i] * erupt * breathe;
var mid: vec3f = base + vec3f(ca * sin(spTilts[i]), cos(spTilts[i]), sa * sin(spTilts[i])) * (h * 0.5);
if(length(p - mid) < h * 0.60 + 0.30) {
var q: vec3f = toSpikeLocal(p, base, -ang, spTilts[i], f32(i) * 0.53);
var d: f32 = sdHexCrystal(q, spRadii[i], h, 0.36);
res =  opMin(res, vec2f(d, MAT_SPIKE));
}
}
}
if(rXZ > 0.35 && rXZ < 2.15 && p.y > -0.25 && p.y < 2.25) {
for(var i: i32 = 0; i < 6; i = i + 1) {
var fi: f32 = f32(i);
var ang: f32 = fi * (TAU / 6.0) + 0.36;
var ca: f32 = cos(ang);
var sa: f32 = sin(ang);
var base: vec3f = vec3f(ca * 0.82, -0.05, sa * 0.82);
var h: f32 = (1.30 + 0.38 * hash11(fi * 5.7 + 1.2)) * erupt;
var tilt: f32 = 0.34 + 0.14 * hash11(fi * 9.3 + 2.4);
var mid: vec3f = base + vec3f(ca * sin(tilt), cos(tilt), sa * sin(tilt)) * (h * 0.5);
if(length(p - mid) < h * 0.60 + 0.22) {
var q: vec3f = toSpikeLocal(p, base, -ang, tilt, fi * 0.8);
var d: f32 = sdHexCrystal(q, 0.115, h, 0.42);
res =  opMin(res, vec2f(d, MAT_SPIKE));
}
}
}
if(rXZ > 1.45 && rXZ < 3.40 && p.y > 0.35 && p.y < 3.25) {
var shAngles: array<f32, 8> = array<f32, 8>(
            -2.25, -1.55, -0.82, 0.35, 1.12, 2.08, 2.75, 3.85
        );
var shR: array<f32, 8> = array<f32, 8>(
            2.15, 2.55, 2.25, 2.35, 2.60, 2.30, 2.45, 2.20
        );
var shY: array<f32, 8> = array<f32, 8>(
            1.85, 2.35, 1.55, 1.10, 2.10, 1.75, 0.95, 1.35
        );
var shSize: array<f32, 8> = array<f32, 8>(
            0.21, 0.15, 0.17, 0.13, 0.18, 0.14, 0.12, 0.16
        );
var openY: f32 = mix(0.75, 1.05, clamp(u.open, 0.0, 1.0));
for(var i: i32 = 0; i < 8; i = i + 1) {
var fi: f32 = f32(i);
var ang: f32 = shAngles[i] + 0.08 * sin(phase + fi * 1.1);
var bob: f32 = 0.18 * sin(phase + fi * 1.37);
var rad: f32 = shR[i] + 0.08 * cos(phase + fi * 0.83);
var cPos: vec3f = vec3f(cos(ang) * rad, shY[i] * openY + bob, sin(ang) * rad);
var sz: f32 = shSize[i];
if(length(p - cPos) < sz * 3.1 + 0.18) {
var q: vec3f = p - cPos;
let _tmp4: vec2f = rot2(-ang + phase * 0.25 * (select(-1.0, 1.0, (fi - (2.0)*floor((fi)/(2.0))) < 0.5))) * q.xz;
q = vec3f(_tmp4.x, q.y, _tmp4.y);
let _tmp5: vec2f = rot2(0.45 + 0.2 * sin(fi * 2.1)) * q.xy;
q = vec3f(_tmp5.x, _tmp5.y, q.z);
var d: f32 = sdHexShard(q, sz * 0.72, sz * 2.35, sz * 1.65);
res =  opMin(res, vec2f(d, MAT_SHARD));
}
}
}
return res;}
fn mapScene(_arg_p: vec3f) -> vec2f {
    var p = _arg_p;

var res: vec2f = mapCrystals(p);
var r: f32 = length(p.xz);
var ang: f32 = atan2(p.z, p.x);
var rIn: f32 = craterInnerR(ang);
var rOut: f32 = craterOuterR(ang);
var dFloorPlane: f32 = p.y;
var dCraterHole: f32 = r - rIn;
var dAbyss: f32 = max(p.y + 0.56, dCraterHole);
var dFloor: f32 = max(dFloorPlane, -dCraterHole);
var dRim: f32 = max(abs(r - 5.65) - 0.32, p.y - 0.24);
dRim =  max(dRim, -p.y - 0.1);
res =  opMin(res, vec2f(dFloor, MAT_FLOOR));
res =  opMin(res, vec2f(dAbyss, MAT_ABYSS));
res =  opMin(res, vec2f(dRim, MAT_RIM));
if(r > rIn - 0.35 && r < rOut + 0.35 && abs(p.y) < 0.65) {
var crack: f32 = slabCrackDist(ang, r);
var slabId: f32 = floor(fract(ang / TAU + 1.0) * 9.0);
var slabTilt: f32 = (hash11(slabId * 13.1 + 2.0) - 0.5) * 0.09;
var slabH: f32 = 0.17 + 0.06 * hash11(slabId * 7.3 + 5.0) + slabTilt * (r - 1.5);
var dOuter: f32 = r - rOut;
var dInner: f32 = rIn - r;
var dTop: f32 = p.y - slabH;
var dBot: f32 = -p.y - 0.58;
var dSlab: f32 = max(max(dOuter, dInner), max(dTop, dBot));
var crackWidth: f32 = 0.055 + 0.02 * (r - rIn);
var dCrackCarve: f32 = crackWidth - crack;
dSlab =  max(dSlab, dCrackCarve);
dSlab =  max(dSlab, (p.y - slabH + 0.03) * 0.707 + max(dInner, dOuter) * 0.707);
res =  opMin(res, vec2f(dSlab, MAT_SLAB));
}
return res;}
fn calcNormal(_arg_p: vec3f) -> vec3f {
    var p = _arg_p;

var e: vec2f = vec2f(0.0022, -0.0022);
return safeNorm(e.xyy * mapScene(p + e.xyy).x +
        e.yyx * mapScene(p + e.yyx).x +
        e.yxy * mapScene(p + e.yxy).x +
        e.xxx * mapScene(p + e.xxx).x);}
fn calcShadow(_arg_ro: vec3f,  _arg_rd: vec3f,  _arg_maxT: f32) -> f32 {
    var ro = _arg_ro;
    var rd = _arg_rd;
    var maxT = _arg_maxT;

if(length(ro.xz) > 4.6) { return 1.0; }
var t: f32 = 0.05;
var sh: f32 = 1.0;
for(var i: i32 = 0; i < 16; i = i + 1) {
var h: f32 = mapCrystals(ro + rd * t).x;
if(h < 0.005) { return 0.0; }
sh =  min(sh, 16.0 * h / t);
t += clamp(h, 0.05, 0.45);
if(t > maxT) { break; }
}
return smoothstep(0.15, 0.55, sh);}
fn evalStarburst(_arg_ro: vec3f,   _arg_rd: vec3f,   _arg_camRight: vec3f,   _arg_camUp: vec3f,   _arg_camFwd: vec3f, tStar: ptr<function, f32>) -> vec4f {
    var ro = _arg_ro;
    var rd = _arg_rd;
    var camRight = _arg_camRight;
    var camUp = _arg_camUp;
    var camFwd = _arg_camFwd;

var phase: f32 = getPhase();
var erupt: f32 = getErupt();
var center: vec3f = vec3f(0.0, 0.42 * erupt, 0.0);
var denom: f32 = dot(rd, camFwd);
*tStar =  1e5;
if(abs(denom) < 1e-4) { return vec4f(0.0); }
var t: f32 = dot(center - ro, camFwd) / denom;
if(t <= 0.05) { return vec4f(0.0); }
*tStar =  t;
var hitP: vec3f = ro + rd * t;
var rel: vec3f = hitP - center;
var uv: vec2f = vec2f(dot(rel, camRight), dot(rel, camUp));
var r: f32 = length(uv);
var ang: f32 = atan2(uv.y, uv.x);
var scale: f32 = mix(0.72, 1.08, clamp(u.open, 0.0, 1.0)) * (1.0 + 0.075 * sin(phase));
var rn: f32 = r / max(scale, 0.1);
if(rn > 1.75) { return vec4f(0.0); }
var a1: f32 = ang + 0.06 * sin(phase);
var spike1: f32 = pow(abs(cos(a1 * 8.0 + 0.35 * sin(a1 * 3.0))), 6.0);
var spike2: f32 = pow(abs(sin(a1 * 5.0 - 0.65)), 8.0);
var spike3: f32 = pow(abs(cos(a1 * 13.0 + 1.2 - 0.12 * cos(phase))), 9.0);
var dirBias: f32 = 0.85 + 0.25 * abs(cos(ang)) + 0.22 * max(sin(ang), 0.0);
var outerR: f32 = (0.34 + 0.92 * max(spike1, 0.78 * spike2) + 0.38 * spike3) * dirBias;
var innerR: f32 = (0.20 + 0.58 * max(spike1, 0.72 * spike2) + 0.22 * spike3) * dirBias;
var dOut: f32 = rn - outerR;
var dIn: f32 = rn - innerR;
var aa: f32 = 0.018;
var inkMask: f32 = 1.0 - smoothstep(0.015, 0.015 + aa, dOut);
var cyanMask: f32 = 1.0 - smoothstep(-0.022, -0.022 + aa, dOut);
var whiteMask: f32 = 1.0 - smoothstep(0.0, aa, dIn);
var glow: f32 = exp(-rn * 2.2) * 0.42;
var col: vec3f = COL_INK;
col =  mix(col, COL_CORE_CYAN, cyanMask);
col =  mix(col, COL_ICE_WHITE, whiteMask);
var alpha: f32 = clamp(inkMask + glow * (1.0 - inkMask), 0.0, 1.0);
var outCol: vec3f = mix(COL_CORE_CYAN, col, inkMask);
return vec4f(outCol, alpha);}
fn evalSparkles(_arg_ro: vec3f,  _arg_rd: vec3f,  _arg_camRight: vec3f,  _arg_camUp: vec3f,  _arg_sceneT: f32) -> vec3f {
    var ro = _arg_ro;
    var rd = _arg_rd;
    var camRight = _arg_camRight;
    var camUp = _arg_camUp;
    var sceneT = _arg_sceneT;

var phase: f32 = getPhase();
var acc: vec3f = vec3f(0.0);
for(var i: i32 = 0; i < 14; i = i + 1) {
var fi: f32 = f32(i);
var ang: f32 = fi * (TAU / 14.0) + 0.21;
var rad: f32 = 1.95 + 1.25 * hash11(fi * 11.7 + 3.0);
var h: f32 = 0.22 + 2.35 * hash11(fi * 7.3 + 9.1);
var bob: f32 = 0.14 * sin(phase + fi * 1.6);
var spPos: vec3f = vec3f(cos(ang) * rad, h + bob, sin(ang) * rad);
var t: f32 = dot(spPos - ro, rd);
if(t < 0.2 || t > sceneT) { continue; }
var dVec: vec3f = ro + rd * t - spPos;
var uv: vec2f = vec2f(dot(dVec, camRight), dot(dVec, camUp));
var twinkle: f32 = 0.65 + 0.35 * sin(phase * 2.0 + fi * 2.3);
var sz: f32 = (0.08 + 0.06 * hash11(fi * 4.1)) * twinkle;
var a: vec2f = abs(uv) / max(sz, 0.01);
var starD: f32 = pow(max(a.x, 1e-4), 0.55) + pow(max(a.y, 1e-4), 0.55);
var fill: f32 = 1.0 - smoothstep(0.82, 0.96, starD);
var halo: f32 = exp(-length(a) * 1.8) * 0.45;
acc += COL_ICE_WHITE * fill + COL_CORE_CYAN * halo;
}
return acc;}
fn shadeFloor(_arg_p: vec3f,  _arg_N: vec3f,  _arg_L: vec3f,  _arg_sh: f32,  _arg_matID: f32) -> vec3f {
    var p = _arg_p;
    var N = _arg_N;
    var L = _arg_L;
    var sh = _arg_sh;
    var matID = _arg_matID;

var r: f32 = length(p.xz);
var ang: f32 = atan2(p.z, p.x);
var tileUV: vec2f = p.xz * 0.62;
var tileId: vec2f = floor(tileUV);
var tileF: vec2f = fract(tileUV);
var groutX: f32 = min(tileF.x, 1.0 - tileF.x);
var groutY: f32 = min(tileF.y, 1.0 - tileF.y);
var grout: f32 = min(groutX, groutY);
var tileTone: f32 = 0.90 + 0.22 * hash12(tileId * 13.7);
var baseCol: vec3f = COL_FLOOR_BASE * tileTone;
var grain: f32 = (vnoise2(p.xz * 7.5) - 0.5) * 0.018;
baseCol += vec3f(grain);
if(matID == MAT_RIM) {
var seg: f32 = fract(ang * 12.0 / TAU);
var rimGrout: f32 = min(seg, 1.0 - seg);
baseCol =  COL_FLOOR_BASE * (select(1.15, 1.45, N.y > 0.5));
var gMask: f32 = 1.0 - smoothstep(0.02, 0.05, rimGrout);
baseCol =  mix(baseCol, COL_INK, gMask);
var edgeInk: f32 = smoothstep(0.28, 0.32, abs(r - 5.65));
baseCol =  mix(baseCol, COL_INK, edgeInk * 0.85);
}
 else {
var groutMask: f32 = 1.0 - smoothstep(0.018, 0.038, grout);
baseCol =  mix(baseCol, COL_INK, groutMask * 0.92);
}
if(r > 1.55 && r < 4.35 && matID == MAT_FLOOR) {
var crackD: f32 = slabCrackDist(ang, r);
var fade: f32 = smoothstep(4.2, 1.9, r);
var crackW: f32 = 0.028 * fade;
var crackLine: f32 = (1.0 - smoothstep(crackW * 0.5, crackW + 0.014, crackD)) * fade;
baseCol =  mix(baseCol, COL_INK, crackLine * 0.95);
if(u.light_mode != 1) {
var frostLip: f32 = smoothstep(crackW + 0.06, crackW, crackD) * (1.0 - crackLine) * smoothstep(3.1, 1.75, r);
baseCol += COL_CORE_CYAN * frostLip * 0.14;
}
}
var ndl: f32 = max(dot(N, L), 0.0);
var celLit: f32 = mix(0.68, 1.28, step(0.35, ndl) * sh);
var col: vec3f = baseCol * celLit;
if(u.light_mode != 1) {
var coreDist: f32 = max(r - 1.2, 0.0);
var bounce: f32 = exp(-coreDist * 0.85);
var bounceBand: f32 = floor(bounce * 3.0 + 0.2) / 3.0;
col += COL_CORE_CYAN * bounceBand * 0.22 * (0.45 + 0.55 * sh);
}
return col;}
fn shadeSlab(_arg_p: vec3f,  _arg_N: vec3f,  _arg_V: vec3f,  _arg_L: vec3f,  _arg_sh: f32) -> vec3f {
    var p = _arg_p;
    var N = _arg_N;
    var V = _arg_V;
    var L = _arg_L;
    var sh = _arg_sh;

var ndl: f32 = dot(N, L);
var col: vec3f;
if(N.y > 0.55) {
var speckle: f32 = fbm2(p.xz * 4.5);
col =  mix(COL_SLAB_TOP * 0.84, COL_ICE_LIGHT, smoothstep(0.45, 0.72, speckle));
col *= mix(0.74, 1.06, sh * smoothstep(-0.1, 0.15, ndl));
}
 else {
var band: f32 = step(0.15, ndl * sh);
col =  mix(COL_ICE_SHADOW, COL_SLAB_SIDE, band);
if(u.light_mode != 1) {
col += COL_CORE_CYAN * 0.22 * smoothstep(1.65, 1.15, length(p.xz));
}
}
var fres: f32 = 1.0 - max(dot(N, V), 0.0);
var inkF: f32 = smoothstep(0.68, 0.82, fres);
col =  mix(col, COL_INK, inkF * 0.88);
return col;}
fn shadeAbyss(_arg_p: vec3f) -> vec3f {
    var p = _arg_p;

var r: f32 = length(p.xz);
var ang: f32 = atan2(p.z, p.x);
var swirl: f32 = fbm2(p.xz * 3.2 + vec2f(0.0, u.time * 0.25));
var coreGlow: f32 = exp(-r * 1.15);
var glowAmt: f32 = select(clamp(coreGlow * 0.85 + swirl * 0.25, 0.0, 1.0), 0.15, (u.light_mode == 1));
var col: vec3f = mix(COL_ABYSS, COL_CORE_CYAN, glowAmt);
var flecks: f32 = smoothstep(0.76, 0.82, vnoise2(p.xz * 12.0 + ang));
col =  mix(col, COL_ICE_LIGHT, flecks * (select(0.65, 0.20, (u.light_mode == 1))));
return col;}
fn shadeCrystal(_arg_p: vec3f,  _arg_N: vec3f,  _arg_V: vec3f,  _arg_L: vec3f,  _arg_sh: f32,  _arg_matID: f32) -> vec3f {
    var p = _arg_p;
    var N = _arg_N;
    var V = _arg_V;
    var L = _arg_L;
    var sh = _arg_sh;
    var matID = _arg_matID;

var ndl: f32 = dot(N, L);
var shadowFactor: f32 = mix(0.45, 1.0, sh);
var lit: f32 = ndl * shadowFactor;
var col: vec3f;
if(lit > 0.42) {
col =  COL_ICE_LIGHT;
}
 else if(lit > -0.08) {
col =  COL_ICE_MID;
}
 else {
col =  COL_ICE_SHADOW;
}
var frostTex: f32 = fbm2(p.xy * 5.2 + p.zz * 3.7);
if(lit > -0.08 && lit <= 0.42) {
col =  mix(col, COL_ICE_LIGHT, smoothstep(0.58, 0.72, frostTex) * 0.55);
col =  mix(col, COL_ICE_SHADOW, smoothstep(0.32, 0.22, frostTex) * 0.35);
}
 else if(lit <= -0.08) {
col =  mix(col, COL_ICE_MID, smoothstep(0.62, 0.75, frostTex) * 0.35);
}
var H: vec3f = safeNorm(L + V);
var spec: f32 = pow(max(dot(N, H), 0.0), 24.0);
var specBand: f32 = step(0.45, spec) * sh;
col =  mix(col, COL_ICE_WHITE, specBand * 0.88);
if(u.light_mode != 1) {
var coreDist: f32 = length(p - vec3f(0.0, 0.45, 0.0));
var coreGlow: f32 = exp(-coreDist * 0.72);
col =  mix(col, COL_ICE_WHITE, smoothstep(0.42, 0.88, coreGlow) * 0.55);
}
var fres: f32 = 1.0 - max(dot(N, V), 0.0);
var rimStr: f32 = select((select(0.40, 0.20, (u.light_mode == 1))), 0.85, (u.light_mode == 3));
var rimBand: f32 = step(0.58, fres) * step(-0.2, dot(N, vec3f(0.0, 1.0, 0.0)));
col =  mix(col, COL_ICE_WHITE, rimBand * rimStr * 0.55);
var t1: vec3f = safeNorm(cross(N, select(vec3f(1.0, 0.0, 0.0), vec3f(0.0, 1.0, 0.0), abs(N.y) < 0.9)));
var t2: vec3f = safeNorm(cross(N, t1));
var eps: f32 = select(0.028, 0.018, (matID == MAT_SHARD));
var dLap: f32 = max(mapCrystals(p + t1 * eps).x, mapCrystals(p - t1 * eps).x)
               + max(mapCrystals(p + t2 * eps).x, 0.0);
var creaseInk: f32 = smoothstep(eps * 0.16, eps * 0.46, dLap);
var fresInk: f32 = smoothstep(0.76, 0.88, fres);
var totalInk: f32 = clamp(max(creaseInk * 0.88, fresInk), 0.0, 1.0);
col =  mix(col, COL_INK, totalInk);
return col;}
@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
var res: vec2f = max(vec2f(u.res), vec2f(1.0));
var uv: vec2f = (vec2f(frag_coord.x, u.res.y - frag_coord.y) - 0.5 * res) / min(res.x, res.y);
var ro: vec3f;
var ta: vec3f;
var fov: f32 = 1.28;
if(u.cam_mode == 1) {
ro =  vec3f(2.8, 1.55, 4.3);
ta =  vec3f(0.0, 1.05, 0.0);
fov =  1.22;
}
 else if(u.cam_mode == 2) {
ro =  vec3f(0.0, 7.6, 1.85);
ta =  vec3f(0.0, 0.2, 0.0);
fov =  1.32;
}
 else {
ro =  vec3f(0.0, 4.35, 5.25);
ta =  vec3f(0.0, 0.72, 0.0);
fov =  1.26;
}
var camFwd: vec3f = safeNorm(ta - ro);
var camRight: vec3f = safeNorm(cross(camFwd, vec3f(0.0, 1.0, 0.0)));
var camUp: vec3f = safeNorm(cross(camRight, camFwd));
var rd: vec3f = safeNorm(camFwd * fov + camRight * uv.x + camUp * uv.y);
var L: vec3f;
if(u.light_mode == 3) {
L =  safeNorm(vec3f(-0.35, 0.65, -0.75));
}
 else if(u.light_mode == 2) {
L =  safeNorm(vec3f(0.65, 0.82, 0.45));
}
 else {
L =  safeNorm(vec3f(-0.62, 0.85, 0.48));
}
var t: f32 = 0.0;
var tMax: f32 = 22.0;
var matID: f32 = 0.0;
var hit: bool = false;
var minCrysRatio: f32 = 1e5;
var minCrysT: f32 = 1e5;
var passedCrystal: bool = false;
for(var i: i32 = 0; i < 64; i = i + 1) {
var p: vec3f = ro + rd * t;
var h: vec2f = mapScene(p);
if((h.y == MAT_SPIKE || h.y == MAT_SHARD) && h.x < 0.16 && t > 0.2) {
var ratio: f32 = h.x / max(t, 0.5);
if(ratio < minCrysRatio) {
minCrysRatio =  ratio;
minCrysT =  t;
}
if(h.x < 0.05) { passedCrystal =  true; }
}
if(h.x < 0.0028) {
hit =  true;
matID =  h.y;
break;
}
t += clamp(h.x, 0.012, 0.72);
if(t > tMax) { break; }
}
var skyGrad: f32 = clamp(rd.y * 2.2 + 0.25, 0.0, 1.0);
var col: vec3f = mix(vec3f(0.14, 0.18, 0.24), vec3f(0.28, 0.36, 0.46), skyGrad);
if(u.light_mode != 1) {
var horizonGlow: f32 = exp(-abs(rd.y + 0.08) * 14.0);
col += COL_CORE_CYAN * horizonGlow * 0.12;
}
var sceneT: f32 = select(tMax, t, hit);
if(hit) {
var p: vec3f = ro + rd * t;
var N: vec3f = calcNormal(p);
var V: vec3f = -rd;
var sh: f32 = select(calcShadow(p + N * 0.015, L, 6.0), 1.0, (matID == MAT_ABYSS));
if(matID == MAT_FLOOR || matID == MAT_RIM) {
col =  shadeFloor(p, N, L, sh, matID);
}
 else if(matID == MAT_SLAB) {
col =  shadeSlab(p, N, V, L, sh);
}
 else if(matID == MAT_ABYSS) {
col =  shadeAbyss(p);
}
 else {
col =  shadeCrystal(p, N, V, L, sh, matID);
}
if(passedCrystal && ((matID != MAT_SPIKE && matID != MAT_SHARD) || t > minCrysT + 0.18)) {
var outlineMask: f32 = 1.0 - smoothstep(0.0045, 0.0078, minCrysRatio);
col =  mix(col, COL_INK, outlineMask * 0.96);
}
}
 else if(passedCrystal) {
var outlineMask: f32 = 1.0 - smoothstep(0.0045, 0.0078, minCrysRatio);
col =  mix(col, COL_INK, outlineMask * 0.96);
}
if(u.light_mode != 1) {
var tStar: f32;
var star: vec4f = evalStarburst(ro,  rd,  camRight,  camUp,  camFwd, &tStar);
if(star.a > 0.001) {
var depthFade: f32 = smoothstep(-0.35, 0.28, sceneT - tStar);
if(hit && matID == MAT_ABYSS) { depthFade =  1.0; }
col =  mix(col, star.rgb, star.a * depthFade);
}
var sparks: vec3f = evalSparkles(ro, rd, camRight, camUp, sceneT);
col += sparks;
}
var vig: f32 = 1.0 - 0.14 * dot(uv, uv);
col *= clamp(vig, 0.82, 1.0);
col =  max(col, vec3f(0.0));
col =  col / (1.0 + col * 0.16);
col =  clamp(col, vec3f(0.025, 0.032, 0.048), vec3f(0.975));
if(u.light_mode == 1) {
var lum: f32 = dot(col, vec3f(0.2126, 0.7152, 0.0722));
col =  vec3f(lum);
}
return vec4f(col, 1.0);}
