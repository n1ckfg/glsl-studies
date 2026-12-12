// Ported from vfx_stylized/lib/03_solar_gold_holy_smite_pillar.glsl by tools/wgsl mechanical translation + manual review.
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
const COL_INK: vec3f = vec3f(0.0045,  0.0042,  0.0060);
const COL_CRIMSON_TRIM: vec3f = vec3f(0.24,  0.035,  0.045);
const COL_CREAM_WHITE: vec3f = vec3f(1.00,  0.97,  0.86);
const COL_GOLD_HI: vec3f = vec3f(1.00,  0.86,  0.34);
const COL_GOLD_MID: vec3f = vec3f(0.95,  0.56,  0.08);
const COL_GOLD_SHAD: vec3f = vec3f(0.46,  0.19,  0.03);
const COL_OCHRE_SPILL: vec3f = vec3f(0.96,  0.54,  0.10);
const COL_LEMON_GLOW: vec3f = vec3f(1.00,  0.92,  0.42);
fn rot2(_arg_a: f32) -> mat2x2f {
    var a = _arg_a;

var c: f32 = cos(a);
var s: f32 = sin(a);
return mat2x2f(c, -s, s, c);}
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
p =  m * p * 2.04 + vec2f(11.3, 7.1);
a *= 0.5;
}
return v;}
fn sdOctagon(_arg_p: vec2f,  _arg_r: f32) -> f32 {
    var p = _arg_p;
    var r = _arg_r;

const k: vec3f = vec3f(-0.9238795325, 0.3826834323, 0.4142135623);
p =  abs(p);
p -= 2.0 * min(dot(vec2f(k.x, k.y), p), 0.0) * vec2f(k.x, k.y);
p -= 2.0 * min(dot(vec2f(-k.x, k.y), p), 0.0) * vec2f(-k.x, k.y);
p -= vec2f(clamp(p.x, -k.z * r, k.z * r), r);
return length(p) * sign(p.y);}
fn sdOctRing(_arg_p: vec3f,  _arg_r: f32,  _arg_halfW: f32,  _arg_halfH: f32,  _arg_bevel: f32) -> f32 {
    var p = _arg_p;
    var r = _arg_r;
    var halfW = _arg_halfW;
    var halfH = _arg_halfH;
    var bevel = _arg_bevel;

var d2: f32 = abs(sdOctagon(p.xz, r)) - halfW;
var w: vec2f = vec2f(d2, abs(p.y) - halfH);
return min(max(w.x, w.y), 0.0) + length(max(w, vec2f(0.0))) - bevel;}
fn sdOctPrism(_arg_p: vec3f,  _arg_r: f32,  _arg_halfH: f32,  _arg_bevel: f32) -> f32 {
    var p = _arg_p;
    var r = _arg_r;
    var halfH = _arg_halfH;
    var bevel = _arg_bevel;

var d2: f32 = sdOctagon(p.xz, r);
var w: vec2f = vec2f(d2, abs(p.y) - halfH);
return min(max(w.x, w.y), 0.0) + length(max(w, vec2f(0.0))) - bevel;}
fn sdHaloBridges(_arg_p: vec3f,  _arg_rIn: f32,  _arg_rOut: f32,  _arg_halfW: f32,  _arg_halfH: f32) -> f32 {
    var p = _arg_p;
    var rIn = _arg_rIn;
    var rOut = _arg_rOut;
    var halfW = _arg_halfW;
    var halfH = _arg_halfH;

var q: vec2f = abs(p.xz);
var b1: vec2f = vec2f(abs(q.x - 0.5 * (rIn + rOut)) - 0.5 * (rOut - rIn), q.y - halfW);
var b2: vec2f = vec2f(abs(q.y - 0.5 * (rIn + rOut)) - 0.5 * (rOut - rIn), q.x - halfW);
var d1: f32 = min(max(b1.x, b1.y), 0.0) + length(max(b1, vec2f(0.0)));
var d2: f32 = min(max(b2.x, b2.y), 0.0) + length(max(b2, vec2f(0.0)));
var dXZ: f32 = min(d1, d2);
var w: vec2f = vec2f(dXZ, abs(p.y) - halfH);
return min(max(w.x, w.y), 0.0) + length(max(w, vec2f(0.0))) - 0.008;}
fn sdDoubleHalo(_arg_p: vec3f,  _arg_rOut: f32,  _arg_wOut: f32,  _arg_rIn: f32,  _arg_wIn: f32,  _arg_halfH: f32,  _arg_ang: f32) -> f32 {
    var p = _arg_p;
    var rOut = _arg_rOut;
    var wOut = _arg_wOut;
    var rIn = _arg_rIn;
    var wIn = _arg_wIn;
    var halfH = _arg_halfH;
    var ang = _arg_ang;

var q: vec3f = p;
let _tmp0: vec2f = rot2(ang) * q.xz;
q = vec3f(_tmp0.x, q.y, _tmp0.y);
var outerR: f32 = sdOctRing(q, rOut, wOut, halfH, 0.010);
var innerR: f32 = sdOctRing(q, rIn, wIn, halfH * 0.78, 0.008);
var bridges: f32 = sdHaloBridges(q, rIn, rOut, 0.032, halfH * 0.65);
return min(min(outerR, innerR), bridges);}
fn opMin(_arg_a: vec2f,  _arg_b: vec2f) -> vec2f {
    var a = _arg_a;
    var b = _arg_b;

return select(b, a, (a.x < b.x));}
fn mapScene(_arg_p: vec3f,  _arg_tLoop: f32,  _arg_openAmt: f32) -> vec2f {
    var p = _arg_p;
    var tLoop = _arg_tLoop;
    var openAmt = _arg_openAmt;

var res: vec2f = vec2f(p.y, 1.0);
var pPed: vec3f = p;
let _tmp1: vec2f = rot2(PI / 8.0) * pPed.xz;
pPed = vec3f(_tmp1.x, pPed.y, _tmp1.y);
var rOuter: f32 = sdOctRing(pPed - vec3f(0.0, 0.125, 0.0), 1.38, 0.115, 0.115, 0.012);
var rMid: f32 = sdOctRing(pPed - vec3f(0.0, 0.145, 0.0), 0.94, 0.098, 0.135, 0.011);
var rInner: f32 = sdOctRing(pPed - vec3f(0.0, 0.165, 0.0), 0.56, 0.082, 0.155, 0.010);
var rFoot: f32 = sdOctRing(pPed - vec3f(0.0, 0.032, 0.0), 1.48, 0.045, 0.025, 0.006);
var dPed: f32 = min(min(rOuter, rMid), min(rInner, rFoot));
res =  opMin(res, vec2f(dPed, 2.0));
var dGlowBed: f32 = sdOctPrism(pPed - vec3f(0.0, 0.042, 0.0), 1.32, 0.038, 0.005);
res =  opMin(res, vec2f(dGlowBed, 3.0));
var bobUp: f32 = 0.045 * sin(tLoop) + 0.10 * openAmt;
var bobLo: f32 = 0.040 * sin(tLoop + 2.094) + 0.05 * openAmt;
var haloScale: f32 = 1.0 + 0.055 * openAmt + 0.012 * sin(tLoop);
var pUp: vec3f = p - vec3f(0.0, 2.52 + bobUp, 0.0);
var angUp: f32 = tLoop * 0.25 + PI / 8.0;
var dUpHalo: f32 = sdDoubleHalo(pUp, 1.24 * haloScale, 0.078, 0.94 * haloScale, 0.046, 0.058, angUp);
res =  opMin(res, vec2f(dUpHalo, 4.0));
var pLo: vec3f = p - vec3f(0.0, 1.80 + bobLo, 0.0);
var angLo: f32 = -tLoop * 0.25;
var dLoHalo: f32 = sdDoubleHalo(pLo, 0.88 * haloScale, 0.062, 0.67 * haloScale, 0.036, 0.048, angLo);
res =  opMin(res, vec2f(dLoHalo, 5.0));
return res;}
fn mapGoldGeom(_arg_p: vec3f,  _arg_tLoop: f32,  _arg_openAmt: f32) -> f32 {
    var p = _arg_p;
    var tLoop = _arg_tLoop;
    var openAmt = _arg_openAmt;

var pPed: vec3f = p;
let _tmp2: vec2f = rot2(PI / 8.0) * pPed.xz;
pPed = vec3f(_tmp2.x, pPed.y, _tmp2.y);
var rOuter: f32 = sdOctRing(pPed - vec3f(0.0, 0.125, 0.0), 1.38, 0.115, 0.115, 0.012);
var rMid: f32 = sdOctRing(pPed - vec3f(0.0, 0.145, 0.0), 0.94, 0.098, 0.135, 0.011);
var rInner: f32 = sdOctRing(pPed - vec3f(0.0, 0.165, 0.0), 0.56, 0.082, 0.155, 0.010);
var rFoot: f32 = sdOctRing(pPed - vec3f(0.0, 0.032, 0.0), 1.48, 0.045, 0.025, 0.006);
var dPed: f32 = min(min(rOuter, rMid), min(rInner, rFoot));
var bobUp: f32 = 0.045 * sin(tLoop) + 0.10 * openAmt;
var bobLo: f32 = 0.040 * sin(tLoop + 2.094) + 0.05 * openAmt;
var haloScale: f32 = 1.0 + 0.055 * openAmt + 0.012 * sin(tLoop);
var pUp: vec3f = p - vec3f(0.0, 2.52 + bobUp, 0.0);
var dUpHalo: f32 = sdDoubleHalo(pUp, 1.24 * haloScale, 0.078, 0.94 * haloScale, 0.046, 0.058, tLoop * 0.25 + PI / 8.0);
var pLo: vec3f = p - vec3f(0.0, 1.80 + bobLo, 0.0);
var dLoHalo: f32 = sdDoubleHalo(pLo, 0.88 * haloScale, 0.062, 0.67 * haloScale, 0.036, 0.048, -tLoop * 0.25);
return min(dPed, min(dUpHalo, dLoHalo));}
fn calcNormal(_arg_p: vec3f,  _arg_tLoop: f32,  _arg_openAmt: f32) -> vec3f {
    var p = _arg_p;
    var tLoop = _arg_tLoop;
    var openAmt = _arg_openAmt;

const h: f32 = 0.0016;
const k: vec2f = vec2f(1.0, -1.0);
var n: vec3f = k.xyy * mapScene(p + k.xyy * h, tLoop, openAmt).x
           + k.yyx * mapScene(p + k.yyx * h, tLoop, openAmt).x
           + k.yxy * mapScene(p + k.yxy * h, tLoop, openAmt).x
           + k.xxx * mapScene(p + k.xxx * h, tLoop, openAmt).x;
return normalize(n + vec3f(0.0, 1e-6, 0.0));}
fn calcCreaseInk(_arg_p: vec3f,  _arg_n: vec3f,  _arg_tLoop: f32,  _arg_openAmt: f32,  _arg_distToCam: f32) -> f32 {
    var p = _arg_p;
    var n = _arg_n;
    var tLoop = _arg_tLoop;
    var openAmt = _arg_openAmt;
    var distToCam = _arg_distToCam;

var eps: f32 = clamp(0.0065 * distToCam, 0.012, 0.032);
var t1: vec3f = normalize(select(cross(n, vec3f(1.0, 0.0, 0.0)), cross(n, vec3f(0.0, 1.0, 0.0)), abs(n.y) < 0.9));
var t2: vec3f = cross(n, t1);
var n1: vec3f = calcNormal(p + t1 * eps, tLoop, openAmt);
var n2: vec3f = calcNormal(p - t1 * eps, tLoop, openAmt);
var n3: vec3f = calcNormal(p + t2 * eps, tLoop, openAmt);
var n4: vec3f = calcNormal(p - t2 * eps, tLoop, openAmt);
var diff: f32 = max(max(1.0 - dot(n, n1), 1.0 - dot(n, n2)), max(1.0 - dot(n, n3), 1.0 - dot(n, n4)));
return smoothstep(0.11, 0.26, diff);}
fn getKeyLightDir(_arg_lightMode: i32) -> vec3f {
    var lightMode = _arg_lightMode;

if(lightMode == 2) { return normalize(vec3f(-0.72, 0.65, 0.35)); }
if(lightMode == 3) { return normalize(vec3f(0.15, 0.45, -0.88)); }
return normalize(vec3f(0.55, 0.78, 0.38));}
fn shadeFloor(_arg_pos: vec3f,  _arg_nor: vec3f,  _arg_rd: vec3f,  _arg_tLoop: f32,  _arg_openAmt: f32,  _arg_lightMode: i32) -> vec3f {
    var pos = _arg_pos;
    var nor = _arg_nor;
    var rd = _arg_rd;
    var tLoop = _arg_tLoop;
    var openAmt = _arg_openAmt;
    var lightMode = _arg_lightMode;

var gPos: vec2f = rot2(-0.30) * pos.xz;
var tileSize: vec2f = vec2f(1.42, 1.42);
var tileId: vec2f = floor(gPos / tileSize);
var tileUv: vec2f = fract(gPos / tileSize);
var camDist: f32 = length(pos);
var groutW: f32 = mix(0.022, 0.032, clamp(camDist * 0.08, 0.0, 1.0));
var gx: f32 = min(tileUv.x, 1.0 - tileUv.x);
var gy: f32 = min(tileUv.y, 1.0 - tileUv.y);
var groutInk: f32 = 1.0 - smoothstep(groutW * 0.55, groutW, min(gx, gy));
var subSeam: f32 = 1.0 - smoothstep(0.004, 0.010, abs(tileUv.y - 0.5));
var subMask: f32 = step(0.45, hash12(tileId + 7.1));
var tileTone: f32 = 0.88 + 0.24 * hash12(tileId * 1.37);
var scuff: f32 = fbm2(gPos * 5.2);
var speck: f32 = smoothstep(0.68, 0.76, scuff) * 0.22;
var floorCol: vec3f = pow(COL_FLOOR_BASE, vec3f(2.2)) * tileTone * (1.0 - speck * 0.45);
floorCol += vec3f(0.002, 0.0022, 0.003) * (1.0 - scuff);
var rWorld: f32 = length(pos.xz);
var arenaRimLine: f32 = 1.0 - smoothstep(0.04, 0.08, abs(rWorld - 5.15));
var arenaCrimson: f32 = 1.0 - smoothstep(0.06, 0.14, abs(rWorld - 5.38));
floorCol =  mix(floorCol, COL_CRIMSON_TRIM * 0.42, arenaCrimson * 0.85);
floorCol =  mix(floorCol, COL_INK, arenaRimLine * 0.9);
floorCol =  mix(floorCol, COL_INK, subSeam * subMask * 0.45);
floorCol =  mix(floorCol, COL_INK, groutInk * 0.92);
if(lightMode == 1) {
var lum: f32 = dot(floorCol, vec3f(0.299, 0.587, 0.114));
var clay: vec3f = vec3f(lum * 2.8 + 0.04);
clay =  mix(clay, vec3f(0.025), groutInk * 0.85);
return clay;
}
var pulse: f32 = 1.0 + 0.08 * sin(tLoop) + 0.28 * openAmt;
var rSpill: f32 = rWorld / pulse;
var bandOuter: f32 = 1.0 - smoothstep(2.65, 2.78, rSpill);
var bandMid: f32 = 1.0 - smoothstep(2.05, 2.16, rSpill);
var bandInner: f32 = 1.0 - smoothstep(1.66, 1.74, rSpill);
var spillRing: f32 = 1.0 - smoothstep(0.015, 0.032, abs(rSpill - 1.92));
var frontMask: f32 = smoothstep(-0.2, 0.6, pos.z);
var reflStripe: f32 = (1.0 - smoothstep(0.26, 0.34, abs(pos.x))) * frontMask * (1.0 - smoothstep(1.2, 3.6, pos.z));
var spillCol: vec3f = vec3f(0.0);
spillCol =  mix(spillCol, COL_OCHRE_SPILL * 0.42, bandOuter);
spillCol =  mix(spillCol, COL_GOLD_MID * 0.78, bandMid);
spillCol =  mix(spillCol, COL_LEMON_GLOW * 1.15, bandInner);
spillCol += COL_LEMON_GLOW * reflStripe * 0.42 * (0.85 + 0.35 * openAmt);
spillCol =  mix(spillCol, COL_GOLD_HI * 0.95, spillRing * 0.55);
var pPed: vec2f = rot2(PI / 8.0) * pos.xz;
var octD: f32 = sdOctagon(pPed, 1.52);
var pedShadow: f32 = 1.0 - smoothstep(-0.02, 0.14, octD);
spillCol *= (1.0 - 0.68 * pedShadow * smoothstep(-0.08, 0.02, octD));
var litFloor: vec3f = floorCol + spillCol * (0.95 + 0.35 * openAmt);
litFloor =  mix(litFloor, COL_INK * 1.5, groutInk * 0.88);
litFloor =  mix(litFloor, COL_INK * 2.2, subSeam * subMask * 0.38);
var fog: f32 = smoothstep(5.5, 11.5, rWorld);
var skyCharcoal: vec3f = pow(vec3f(0.06, 0.068, 0.095), vec3f(2.2));
litFloor =  mix(litFloor, skyCharcoal, fog * 0.82);
return litFloor;}
fn shadeGoldCel(_arg_pos: vec3f,  _arg_nor: vec3f,  _arg_rd: vec3f,  _arg_matId: f32,  _arg_tLoop: f32,  _arg_openAmt: f32,  _arg_lightMode: i32,  _arg_hitT: f32) -> vec3f {
    var pos = _arg_pos;
    var nor = _arg_nor;
    var rd = _arg_rd;
    var matId = _arg_matId;
    var tLoop = _arg_tLoop;
    var openAmt = _arg_openAmt;
    var lightMode = _arg_lightMode;
    var hitT = _arg_hitT;

var V: vec3f = -rd;
var L: vec3f = getKeyLightDir(lightMode);
if(matId > 2.5 && matId < 3.5) {
if(lightMode == 1) { return vec3f(0.45); }
var r: f32 = length(pos.xz);
var coreGlow: f32 = 1.0 - smoothstep(0.35, 1.25, r);
var pulse: f32 = 1.0 + 0.12 * sin(tLoop) + 0.45 * openAmt;
var gCol: vec3f = mix(COL_GOLD_HI * 0.95, COL_CREAM_WHITE * 1.45, coreGlow) * pulse;
return gCol;
}
var toCenter: vec3f = normalize(vec3f(-pos.x, 0.15, -pos.z) + vec3f(1e-5, 0.0, 0.0));
var pillarBounce: f32 = max(dot(nor, toCenter), 0.0);
var ndl: f32 = dot(nor, L);
var topBias: f32 = smoothstep(0.65, 0.85, nor.y);
var celInput: f32 = clamp(ndl * 0.65 + 0.35 + topBias * 0.32 + pillarBounce * 0.25, 0.0, 1.0);
var band1: f32 = smoothstep(0.34, 0.37, celInput);
var band2: f32 = smoothstep(0.70, 0.73, celInput);
var H: vec3f = normalize(L + V);
var spec: f32 = smoothstep(0.90, 0.92, dot(nor, H));
var col: vec3f;
if(lightMode == 1) {
col =  mix(vec3f(0.14), vec3f(0.38), band1);
col =  mix(col, vec3f(0.68), band2);
col += vec3f(0.10) * spec;
}
 else {
col =  mix(COL_GOLD_SHAD, COL_GOLD_MID, band1);
col =  mix(col, COL_GOLD_HI, band2);
var innerRim: f32 = topBias * (1.0 - smoothstep(0.45, 1.35, length(pos.xz)));
col =  mix(col, COL_CREAM_WHITE * 1.08, clamp(innerRim * 0.75 + spec * 0.65, 0.0, 1.0));
var smiteBoost: f32 = 0.85 + 0.12 * sin(tLoop) + 0.38 * openAmt;
col += COL_LEMON_GLOW * smoothstep(0.45, 0.65, pillarBounce) * 0.35 * smiteBoost;
if(lightMode == 3) {
var fres: f32 = pow(1.0 - max(dot(nor, V), 0.0), 3.0);
col += COL_CREAM_WHITE * fres * 0.55;
}
}
var creaseInk: f32 = calcCreaseInk(pos, nor, tLoop, openAmt, hitT);
var ndv: f32 = max(dot(nor, V), 0.0);
var fresInk: f32 = 1.0 - smoothstep(0.14, 0.24, ndv);
var inkMask: f32 = clamp(max(creaseInk * 0.95, fresInk * 0.85), 0.0, 1.0);
col =  mix(col, COL_INK, inkMask);
return col;}
fn evalSmitePillar(_arg_ro: vec3f,  _arg_rd: vec3f,  _arg_hitT: f32,  _arg_tLoop: f32,  _arg_openAmt: f32,  _arg_lightMode: i32) -> vec4f {
    var ro = _arg_ro;
    var rd = _arg_rd;
    var hitT = _arg_hitT;
    var tLoop = _arg_tLoop;
    var openAmt = _arg_openAmt;
    var lightMode = _arg_lightMode;

if(lightMode == 1) { return vec4f(0.0); }
var pulse: f32 = 1.0 + 0.045 * sin(tLoop) + 0.18 * openAmt;
var rBeam: f32 = 0.38 * pulse;
var rGlow: f32 = 0.78 * pulse;
var ro2: vec2f = ro.xz;
var rd2: vec2f = rd.xz;
var a: f32 = dot(rd2, rd2);
if(a < 1e-6) { return vec4f(0.0); }
var tClosest: f32 = -dot(ro2, rd2) / a;
if(tClosest < 0.0) { return vec4f(0.0); }
var pClosest: vec3f = ro + rd * tClosest;
if(pClosest.y < 0.08) { return vec4f(0.0); }
var dAxis: f32 = length(pClosest.xz);
var yMask: f32 = smoothstep(0.10, 0.22, pClosest.y);
var disc: f32 = rBeam * rBeam - dAxis * dAxis;
var pillarCol: vec3f = vec3f(0.0);
var alpha: f32 = 0.0;
if(disc > 0.0) {
var halfChord: f32 = sqrt(max(disc, 0.0)) / sqrt(max(a, 1e-6));
var tNear: f32 = tClosest - halfChord;
var tFar: f32 = tClosest + halfChord;
if(tNear < hitT && tFar > 0.0) {
var depthVis: f32 = smoothstep(tNear - 0.02, tNear + 0.08, hitT);
var u: f32 = clamp(dAxis / max(rBeam, 1e-5), 0.0, 1.0);
var scrollY: f32 = pClosest.y * 1.15 - (tLoop / TAU) * 3.0;
var panelY: f32 = fract(scrollY * 0.5);
var chev: f32 = abs(u - 0.55) * 1.8 + abs(panelY - 0.5);
var techLine: f32 = 1.0 - smoothstep(0.015, 0.030, abs(u - 0.62));
var diagCut: f32 = 1.0 - smoothstep(0.02, 0.045, abs(fract(scrollY * 0.5 + u * 0.65) - 0.5));
var coreBand: f32 = 1.0 - smoothstep(0.35, 0.39, u);
var midBand: f32 = 1.0 - smoothstep(0.71, 0.75, u);
var outBand: f32 = 1.0 - smoothstep(0.95, 1.00, u);
var c: vec3f = mix(COL_GOLD_MID * 1.15, COL_GOLD_HI * 1.25, midBand);
c =  mix(c, COL_GOLD_MID * 0.72, (techLine * 0.45 + diagCut * 0.25) * (1.0 - coreBand) * midBand);
c =  mix(c, COL_CREAM_WHITE * (1.85 + 0.55 * openAmt), coreBand);
var rimLine: f32 = (1.0 - smoothstep(0.02, 0.05, abs(u - 0.94))) * 0.55;
c += COL_LEMON_GLOW * rimLine;
var shimmer: f32 = 0.94 + 0.06 * sin(pClosest.y * 4.0 - tLoop * 2.0);
pillarCol =  c * shimmer * (0.95 + 0.32 * openAmt);
alpha =  outBand * depthVis * yMask;
}
}
if(tClosest < hitT + 0.45 && dAxis < rGlow) {
var gVis: f32 = smoothstep(tClosest - 0.55, tClosest + 0.15, hitT);
var g: f32 = 1.0 - smoothstep(rBeam * 0.75, rGlow, dAxis);
var haloGlow: f32 = pow(max(g, 0.0), 2.4) * (0.58 + 0.35 * openAmt) * yMask * gVis;
pillarCol += mix(COL_GOLD_MID, COL_LEMON_GLOW, g) * haloGlow;
alpha =  max(alpha, clamp(haloGlow * 0.65, 0.0, 1.0));
}
return vec4f(pillarCol, alpha);}
fn evalComicStar2D(_arg_d: vec2f,  _arg_radius: f32,  _arg_diagScale: f32,  _arg_rotAng: f32,  _arg_intensity: f32) -> vec3f {
    var d = _arg_d;
    var radius = _arg_radius;
    var diagScale = _arg_diagScale;
    var rotAng = _arg_rotAng;
    var intensity = _arg_intensity;

var p: vec2f = rot2(rotAng) * d;
var r: f32 = length(p);
if(r > radius * 1.45) { return vec3f(0.0); }
var a: vec2f = abs(p);
var sCard: f32 = (a.x * a.y) / max(radius * radius * 0.032, 1e-6) + (r / max(radius, 1e-5));
var cardShape: f32 = 1.0 - smoothstep(0.72, 0.96, sCard);
var pd: vec2f = abs(rot2(PI * 0.25) * p);
var rDiag: f32 = radius * diagScale;
var sDiag: f32 = (pd.x * pd.y) / max(rDiag * rDiag * 0.028, 1e-6) + (r / max(rDiag, 1e-5));
var diagShape: f32 = 1.0 - smoothstep(0.72, 0.96, sDiag);
var starBody: f32 = max(cardShape, diagShape);
var rimCard: f32 = 1.0 - smoothstep(0.92, 1.24, sCard);
var rimDiag: f32 = 1.0 - smoothstep(0.92, 1.24, sDiag);
var starRim: f32 = max(rimCard, rimDiag);
var glow: f32 = exp(-r * (5.2 / max(radius, 1e-4))) * 0.55;
var col: vec3f = COL_GOLD_MID * glow;
col =  mix(col, COL_GOLD_HI * 1.25, starRim);
col =  mix(col, COL_CREAM_WHITE * 1.95, starBody);
return col * intensity;}
fn evalUpperStarburst(_arg_uv: vec2f,  _arg_ro: vec3f,  _arg_cu: vec3f,  _arg_cv: vec3f,  _arg_cw: vec3f,  _arg_fov: f32,  _arg_tLoop: f32,  _arg_openAmt: f32) -> vec3f {
    var uv = _arg_uv;
    var ro = _arg_ro;
    var cu = _arg_cu;
    var cv = _arg_cv;
    var cw = _arg_cw;
    var fov = _arg_fov;
    var tLoop = _arg_tLoop;
    var openAmt = _arg_openAmt;

var bobUp: f32 = 0.045 * sin(tLoop) + 0.10 * openAmt;
var burstWorld: vec3f = vec3f(0.0, 2.50 + bobUp, 0.0);
var rel: vec3f = burstWorld - ro;
var z: f32 = dot(rel, cw);
if(z <= 0.1) { return vec3f(0.0); }
var screenPos: vec2f = vec2f(dot(rel, cu), dot(rel, cv)) * (fov / z);
var d: vec2f = uv - screenPos;
var r: f32 = length(d);
var scale: f32 = (0.34 + 0.04 * sin(tLoop) + 0.12 * openAmt) * (4.2 / z);
if(r > scale * 1.8) { return vec3f(0.0); }
var ang: f32 = atan2(d.y, d.x);
var raysPrimary: f32 = pow(max(abs(cos(ang * 4.0 + tLoop * 0.125)), 0.0), 10.0);
var raysSecondary: f32 = pow(max(abs(cos(ang * 4.0 + PI * 0.25 - tLoop * 0.125)), 0.0), 14.0) * 0.72;
var rayLen: f32 = scale * (0.36 + 0.85 * max(raysPrimary, raysSecondary));
var coreMask: f32 = 1.0 - smoothstep(scale * 0.18, scale * 0.34, r);
var spikeMask: f32 = 1.0 - smoothstep(rayLen * 0.78, rayLen, r);
var outerFlare: f32 = exp(-r / max(scale * 0.42, 1e-4));
var col: vec3f = COL_GOLD_MID * outerFlare * 0.78;
col += COL_LEMON_GLOW * spikeMask * 1.05;
col =  mix(col, COL_CREAM_WHITE * (2.05 + 0.45 * openAmt), clamp(coreMask + spikeMask * 0.52, 0.0, 1.0));
return col * (0.95 + 0.30 * openAmt);}
fn evalFloatingStars(_arg_uv: vec2f,  _arg_ro: vec3f,  _arg_cu: vec3f,  _arg_cv: vec3f,  _arg_cw: vec3f,  _arg_fov: f32,  _arg_tLoop: f32,  _arg_openAmt: f32) -> vec3f {
    var uv = _arg_uv;
    var ro = _arg_ro;
    var cu = _arg_cu;
    var cv = _arg_cv;
    var cw = _arg_cw;
    var fov = _arg_fov;
    var tLoop = _arg_tLoop;
    var openAmt = _arg_openAmt;

var total: vec3f = vec3f(0.0);
var p1: vec3f = vec3f(-1.05, 1.56 + 0.06 * sin(tLoop + 0.4), 0.35);
var p2: vec3f = vec3f(-0.78, 0.96 + 0.05 * sin(tLoop + 2.5), 0.55);
var p3: vec3f = vec3f(1.04, 1.18 + 0.06 * sin(tLoop + 4.4), 0.22);
var stars: array<vec3f, 3>;
stars[0] =  p1;
stars[1] =  p2;
stars[2] =  p3;
var radii: array<f32, 3>;
radii[0] =  0.125;
radii[1] =  0.082;
radii[2] =  0.112;
var phases: array<f32, 3>;
phases[0] =  0.0;
phases[1] =  2.094;
phases[2] =  4.188;
for(var i: i32 = 0; i < 3; i = i + 1) {
var rel: vec3f = stars[i] - ro;
var z: f32 = dot(rel, cw);
if(z > 0.1) {
var sp: vec2f = vec2f(dot(rel, cu), dot(rel, cv)) * (fov / z);
var twinkle: f32 = 0.86 + 0.22 * sin(tLoop + phases[i]) + 0.28 * openAmt;
var rad: f32 = radii[i] * (4.4 / z) * (0.92 + 0.12 * sin(tLoop + phases[i]) + 0.16 * openAmt);
total += evalComicStar2D(uv - sp, rad, 0.56, 0.0, twinkle);
}
}
return total;}
fn acesToneMap(_arg_x: vec3f) -> vec3f {
    var x = _arg_x;

x =  max(x, vec3f(0.0));
const a: f32 = 2.51;
const b: f32 = 0.03;
const c: f32 = 2.43;
const d: f32 = 0.59;
const e: f32 = 0.14;
return clamp((x * (a * x + b)) / (x * (c * x + d) + e), vec3f(0.0), vec3f(0.985));}
@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
var uv: vec2f = (vec2f(frag_coord.x, u.res.y - frag_coord.y) - 0.5 * u.res.xy) / max(u.res.y, 1.0);
var tLoop: f32 = (u.time - (3.0)*floor((u.time)/(3.0))) * (TAU / 3.0);
var openAmt: f32 = clamp(u.open, 0.0, 1.0);
var ro: vec3f;
var ta: vec3f;
var fov: f32;
if(u.cam_mode == 1) {
ro =  vec3f(0.08, 2.75, 2.38);
ta =  vec3f(0.00, 2.12, 0.00);
fov =  1.65;
}
 else {
ro =  vec3f(0.00, 3.45, 4.35);
ta =  vec3f(0.00, 1.48, 0.00);
fov =  1.45;
}
var cw: vec3f = normalize(ta - ro);
var cu: vec3f = normalize(cross(cw, vec3f(0.0, 1.0, 0.0)));
var cv: vec3f = cross(cu, cw);
var rd: vec3f = normalize(uv.x * cu + uv.y * cv + fov * cw);
var t: f32 = 0.0;
var matId: f32 = 0.0;
var minGeomD: f32 = 1e5;
var minGeomT: f32 = 1e5;
const tMax: f32 = 16.0;
for(var i: i32 = 0; i < 96; i = i + 1) {
var p: vec3f = ro + rd * t;
var h: vec2f = mapScene(p, tLoop, openAmt);
var dg: f32 = mapGoldGeom(p, tLoop, openAmt);
if(dg < minGeomD) {
minGeomD =  dg;
minGeomT =  t;
}
if(h.x < 0.0012) {
matId =  h.y;
break;
}
t += h.x * 0.85;
if(t > tMax) { break; }
}
var col: vec3f;
var hitT: f32 = tMax;
if(matId > 0.5) {
hitT =  t;
var pos: vec3f = ro + rd * t;
var nor: vec3f = calcNormal(pos, tLoop, openAmt);
if(matId < 1.5) {
col =  shadeFloor(pos, nor, rd, tLoop, openAmt, u.light_mode);
}
 else {
col =  shadeGoldCel(pos, nor, rd, matId, tLoop, openAmt, u.light_mode, hitT);
}
}
 else {
col = select(pow(vec3f(0.06, 0.066, 0.092), vec3f(2.2)), vec3f(0.08), (u.light_mode == 1));
}
if(matId < 1.5 || matId > 2.5) {
var inkWidth: f32 = clamp(0.0042 * minGeomT, 0.009, 0.024);
var silInk: f32 = 1.0 - smoothstep(inkWidth * 0.45, inkWidth, minGeomD);
if(minGeomT < hitT + 0.05) {
col =  mix(col, COL_INK, silInk * 0.94);
}
}
var pillar: vec4f = evalSmitePillar(ro, rd, hitT, tLoop, openAmt, u.light_mode);
col =  mix(col, pillar.rgb, clamp(pillar.a, 0.0, 1.0));
if(u.light_mode != 1) {
col += pillar.rgb * pillar.a * 0.14;
}
if(u.light_mode != 1) {
col += evalUpperStarburst(uv, ro, cu, cv, cw, fov, tLoop, openAmt);
col += evalFloatingStars(uv, ro, cu, cv, cw, fov, tLoop, openAmt);
}
var vig: f32 = 1.0 - 0.16 * dot(uv, uv);
col *= clamp(vig, 0.72, 1.0);
col =  max(col, vec3f(0.0038, 0.0040, 0.0055));
col =  acesToneMap(col * 0.88);
col =  pow(max(col, vec3f(0.0)), vec3f(1.0 / 2.2));
if (u.light_mode == 1) {
    let g: f32 = dot(col, vec3f(0.2126, 0.7152, 0.0722));
    col = vec3f(g);
}
return vec4f(col, 1.0);}
