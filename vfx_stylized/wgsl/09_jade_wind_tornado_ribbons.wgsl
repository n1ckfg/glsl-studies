// Ported from vfx_stylized/lib/09_jade_wind_tornado_ribbons.glsl by tools/wgsl mechanical translation + manual review.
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

const COL_FLOOR_LIN: vec3f = vec3f(0.011,  0.013,  0.019);
const COL_INK: vec3f = vec3f(0.0018,  0.0022,  0.0032);
const COL_JADE_DEEP: vec3f = vec3f(0.018,  0.22,  0.17);
const COL_JADE_MID: vec3f = vec3f(0.08,  0.62,  0.42);
const COL_JADE_BRIGHT: vec3f = vec3f(0.42,  0.94,  0.70);
const COL_MINT_WHITE: vec3f = vec3f(0.92,  1.00,  0.96);
const COL_LEAF_DARK: vec3f = vec3f(0.05,  0.28,  0.03);
const COL_LEAF_MID: vec3f = vec3f(0.20,  0.72,  0.08);
const COL_LEAF_BRIGHT: vec3f = vec3f(0.54,  0.95,  0.18);
const COL_ARENA_RED: vec3f = vec3f(0.48,  0.04,  0.06);
const PI: f32 = 3.14159265359;
const TAU: f32 = 6.28318530718;
const MAT_FLOOR: f32 = 1.0;
const MAT_RIBBON: f32 = 2.0;
const MAT_CRESCENT: f32 = 3.0;
const MAT_LEAF: f32 = 4.0;
const MAT_BLADE: f32 = 5.0;
fn rot2D(_arg_a: f32) -> mat2x2f {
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
fn noise2D(_arg_p: vec2f) -> f32 {
    var p = _arg_p;

var i: vec2f = floor(p);
var f: vec2f = fract(p);
var u: vec2f = f * f * (3.0 - 2.0 * f);
var a: f32 = hash12(i);
var b: f32 = hash12(i + vec2f(1.0, 0.0));
var c: f32 = hash12(i + vec2f(0.0, 1.0));
var d: f32 = hash12(i + vec2f(1.0, 1.0));
return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);}
fn smin(_arg_a: f32,  _arg_b: f32,  _arg_k: f32) -> f32 {
    var a = _arg_a;
    var b = _arg_b;
    var k = _arg_k;

var h: f32 = clamp(0.5 + 0.5 * (b - a) / max(k, 1e-5), 0.0, 1.0);
return mix(b, a, h) - k * h * (1.0 - h);}
fn opU(_arg_a: vec2f,  _arg_b: vec2f) -> vec2f {
    var a = _arg_a;
    var b = _arg_b;

return select(b, a, (a.x < b.x));}
fn tornadoSpine(_arg_y: f32,  _arg_phase: f32,  _arg_openAmt: f32) -> vec2f {
    var y = _arg_y;
    var phase = _arg_phase;
    var openAmt = _arg_openAmt;

var h: f32 = clamp(y * 0.3846, 0.0, 1.0);
var sway: f32 = (0.06 + 0.08 * openAmt) * h * h;
return vec2f(sin(h * 3.1 - phase) * sway, cos(h * 2.6 - phase) * sway * 0.85);}
fn funnelRadius(_arg_y: f32,  _arg_openAmt: f32) -> f32 {
    var y = _arg_y;
    var openAmt = _arg_openAmt;

var h: f32 = clamp(y * 0.3774, 0.0, 1.0);
var flare: f32 = mix(0.76, 1.18, openAmt);
var baseR: f32 = 0.24 * mix(0.85, 1.12, openAmt);
return baseR + (0.28 * h + 0.92 * h * sqrt(h)) * flare;}
fn sdHelixRibbons(_arg_p: vec3f,  _arg_phase: f32,  _arg_openAmt: f32) -> f32 {
    var p = _arg_p;
    var phase = _arg_phase;
    var openAmt = _arg_openAmt;

var rXZ: f32 = length(p.xz);
var dBound: f32 = max(rXZ - 2.25, max(-p.y - 0.05, p.y - 3.05));
if(dBound > 0.25) { return dBound; }
var spine: vec2f = tornadoSpine(p.y, phase, openAmt);
var q: vec3f = p;
let _tmp0: vec2f = q.xz - (spine);
q = vec3f(_tmp0.x, q.y, _tmp0.y);
var r: f32 = length(q.xz);
var ang: f32 = atan2(q.z, q.x);
var h: f32 = clamp(q.y * 0.3774, 0.0, 1.0);
var rFunnel: f32 = funnelRadius(q.y, openAmt);
var twist1: f32 = 8.4;
var phi1: f32 = 2.0 * (ang - phase) - q.y * twist1;
var dPhi1: f32 = atan2(sin(phi1), cos(phi1));
var dy1: f32 = dPhi1 / twist1;
var ripple1: f32 = 0.055 * sin(ang * 3.0 - phase * 2.0 + q.y * 2.2) * smoothstep(0.05, 0.4, h);
var dr1: f32 = r - (rFunnel + ripple1);
var tilt1: f32 = mix(0.32, 0.62, h);
var cs1: vec2f = rot2D(tilt1) * vec2f(dr1, dy1);
var endTaper1: f32 = smoothstep(0.02, 0.14, h) * smoothstep(1.02, 0.78, h);
var windNotch1: f32 = 0.85 + 0.15 * sin(ang * 5.0 - phase * 2.0 + q.y * 5.0);
var halfH1: f32 = mix(0.068, 0.150, h) * mix(0.84, 1.16, openAmt) * endTaper1 * windNotch1;
var halfT1: f32 = mix(0.024, 0.038, h) * endTaper1;
var box1: vec2f = abs(cs1) - vec2f(halfT1, halfH1);
var dRib1: f32 = length(max(box1, vec2f(0.0))) + min(max(box1.x, box1.y), 0.0) - 0.008;
dRib1 =  max(dRib1, max(0.05 - q.y, q.y - 2.68));
var twist2: f32 = 10.5;
var phi2: f32 = 2.0 * (ang - phase * 2.0) - q.y * twist2 + 1.57;
var dPhi2: f32 = atan2(sin(phi2), cos(phi2));
var dy2: f32 = dPhi2 / twist2;
var dr2: f32 = r - (rFunnel * 0.68 + 0.03 * cos(ang * 2.0 + q.y * 3.0 - phase));
var cs2: vec2f = rot2D(0.45) * vec2f(dr2, dy2);
var endTaper2: f32 = smoothstep(0.04, 0.18, h) * smoothstep(0.92, 0.68, h);
var halfH2: f32 = mix(0.044, 0.090, h) * mix(0.80, 1.15, openAmt) * endTaper2;
var halfT2: f32 = 0.019 * endTaper2;
var box2: vec2f = abs(cs2) - vec2f(halfT2, halfH2);
var dRib2: f32 = length(max(box2, vec2f(0.0))) + min(max(box2.x, box2.y), 0.0) - 0.006;
dRib2 =  max(dRib2, max(0.08 - q.y, q.y - 2.38));
var baseAng: f32 = ang - phase;
var arcMask: f32 = 0.5 + 0.5 * cos(baseAng);
var baseR: f32 = mix(0.62, 0.92, openAmt) + 0.10 * sin(baseAng * 2.0);
var csBase: vec2f = rot2D(0.28) * vec2f(r - baseR, q.y - (0.095 + 0.045 * sin(baseAng)));
var wBase: f32 = mix(0.035, 0.135, smoothstep(0.05, 0.85, arcMask));
var tBase: f32 = mix(0.015, 0.038, smoothstep(0.05, 0.75, arcMask));
var boxBase: vec2f = abs(csBase) - vec2f(wBase, tBase);
var dBaseRing: f32 = length(max(boxBase, vec2f(0.0))) + min(max(boxBase.x, boxBase.y), 0.0) - 0.007;
var plumeAng: f32 = ang - phase + 0.9;
var plumeWrap: f32 = atan2(sin(plumeAng), cos(plumeAng));
var plumeT: f32 = clamp((plumeWrap + 1.8) / 3.4, 0.0, 1.0);
var plumeArc: f32 = smoothstep(0.0, 0.22, plumeT) * smoothstep(1.0, 0.18, plumeT);
var plumeR: f32 = funnelRadius(2.45, openAmt) * (1.14 + 0.24 * plumeT);
var plumeY: f32 = 2.15 + 0.62 * sin(plumeT * PI * 0.85) - 0.28 * plumeT;
var csPlume: vec2f = rot2D(0.65) * vec2f(r - plumeR, q.y - plumeY);
var wPlume: f32 = 0.145 * plumeArc * mix(0.75, 1.15, openAmt);
var tPlume: f32 = 0.024 * plumeArc;
var boxPlume: vec2f = abs(csPlume) - vec2f(tPlume, wPlume);
var dPlume: f32 = length(max(boxPlume, vec2f(0.0))) + min(max(boxPlume.x, boxPlume.y), 0.0) - 0.006;
dPlume =  max(dPlume, abs(plumeWrap) - 1.85);
var d: f32 = min(dRib1, dRib2);
d =  smin(d, dBaseRing, 0.03);
d =  min(d, dPlume);
return d * 0.65;}
fn sdCrescentArc(_arg_p: vec3f,  _arg_rad: f32,  _arg_thick: f32,  _arg_width: f32) -> f32 {
    var p = _arg_p;
    var rad = _arg_rad;
    var thick = _arg_thick;
    var width = _arg_width;

var dOuter: f32 = length(p.xy) - rad;
var dInner: f32 = length(p.xy - vec2f(rad * 0.34, rad * 0.22)) - rad * 0.86;
var d2D: f32 = max(dOuter, -dInner);
var dZ: f32 = abs(p.z) - thick;
var w: vec2f = vec2f(d2D, dZ);
return min(max(w.x, w.y), 0.0) + length(max(w, vec2f(0.0))) - width;}
fn sdAirSlashes(_arg_p: vec3f,  _arg_phase: f32,  _arg_openAmt: f32) -> f32 {
    var p = _arg_p;
    var phase = _arg_phase;
    var openAmt = _arg_openAmt;

var dBound: f32 = max(length(p.xz) - 2.15, max(0.65 - p.y, p.y - 2.95));
if(dBound > 0.25) { return dBound; }
var scale: f32 = mix(0.84, 1.14, openAmt);
var d: f32 = 1e5;


    
    {
var q: vec3f = p - vec3f(0.0, 1.25, 0.0);
let _tmp1: vec2f = rot2D(-phase + 0.55) * q.xz;
q = vec3f(_tmp1.x, q.y, _tmp1.y);
q -= vec3f(0.0, 0.0, 0.96 * scale);
if(length(q) < 0.55 * scale) {
let _tmp2: vec2f = rot2D(0.55) * q.xy;
q = vec3f(_tmp2.x, _tmp2.y, q.z);
let _tmp3: vec2f = rot2D(-0.32) * q.yz;
q = vec3f(q.x, _tmp3.x, _tmp3.y);
d =  min(d, sdCrescentArc(q, 0.42 * scale, 0.018, 0.008));
}
}


    
    {
var q: vec3f = p - vec3f(0.0, 2.38, 0.0);
let _tmp4: vec2f = rot2D(-phase - 1.25) * q.xz;
q = vec3f(_tmp4.x, q.y, _tmp4.y);
q -= vec3f(0.0, 0.0, 1.38 * scale);
if(length(q) < 0.46 * scale) {
let _tmp5: vec2f = rot2D(-2.25) * q.xy;
q = vec3f(_tmp5.x, _tmp5.y, q.z);
let _tmp6: vec2f = rot2D(0.35) * q.xz;
q = vec3f(_tmp6.x, q.y, _tmp6.y);
d =  min(d, sdCrescentArc(q, 0.34 * scale, 0.016, 0.007));
}
}


    
    {
var q: vec3f = p - vec3f(0.0, 1.72, 0.0);
let _tmp7: vec2f = rot2D(-phase + 2.65) * q.xz;
q = vec3f(_tmp7.x, q.y, _tmp7.y);
q -= vec3f(0.0, 0.0, 1.18 * scale);
if(length(q) < 0.42 * scale) {
let _tmp8: vec2f = rot2D(1.35) * q.xy;
q = vec3f(_tmp8.x, _tmp8.y, q.z);
d =  min(d, sdCrescentArc(q, 0.30 * scale, 0.015, 0.007));
}
}
return d;}
fn sdWindBlade(_arg_p: vec3f,  _arg_sz: f32) -> f32 {
    var p = _arg_p;
    var sz = _arg_sz;

var q: vec3f = p / sz;
q.y -= 0.16 * q.x * q.x;
var t: f32 = clamp((q.x + 0.48) * 0.8197, 0.0, 1.0);
var halfW: f32 = mix(0.22, 0.006, sqrt(t));
var dHilt: f32 = (t - 0.18) * 10.0;
halfW += 0.10 * exp(-dHilt * dHilt);
var halfT: f32 = mix(0.032, 0.006, t);
var b: vec3f = abs(q - vec3f(0.12, 0.0, 0.0)) - vec3f(0.60, halfW, halfT);
var d: f32 = length(max(b, vec3f(0.0))) + min(max(b.x, max(b.y, b.z)), 0.0);
return d * sz * 0.78;}
fn sdWindBlades(_arg_p: vec3f,  _arg_phase: f32,  _arg_openAmt: f32) -> f32 {
    var p = _arg_p;
    var phase = _arg_phase;
    var openAmt = _arg_openAmt;

var dBound: f32 = max(length(p.xz) - 2.35, max(0.35 - p.y, p.y - 2.85));
if(dBound > 0.25) { return dBound; }
var scale: f32 = mix(0.84, 1.16, openAmt);
var sz: f32 = 0.42 * mix(0.85, 1.12, openAmt);
var d: f32 = 1e5;
for(var i: i32 = 0; i < 4; i = i + 1) {
var fi: f32 = f32(i);
var ang: f32 = phase + fi * (TAU * 0.25) + 0.42;
var yPos: f32 = 0.85 + fi * 0.48 + 0.08 * sin(phase + fi * 1.7);
var rad: f32 = funnelRadius(yPos, openAmt) + 0.24 * scale;
var q: vec3f = p - vec3f(cos(ang) * rad, yPos, sin(ang) * rad);
var dSph: f32 = length(q) - sz * 0.95;
if(dSph < d) {
let _tmp9: vec2f = rot2D(ang + PI * 0.5) * q.xz;
q = vec3f(_tmp9.x, q.y, _tmp9.y);
let _tmp10: vec2f = rot2D(0.28 + 0.12 * sin(fi * 2.1)) * q.xy;
q = vec3f(_tmp10.x, _tmp10.y, q.z);
let _tmp11: vec2f = rot2D(0.35 * cos(fi * 1.9)) * q.yz;
q = vec3f(q.x, _tmp11.x, _tmp11.y);
d =  min(d, sdWindBlade(q, sz));
}
}
return d;}
fn sdSingleLeaf(_arg_p: vec3f,  _arg_sz: f32) -> f32 {
    var p = _arg_p;
    var sz = _arg_sz;

var q: vec3f = p / sz;
q.y -= 0.18 * q.x * q.x - 0.12 * q.z * q.z;
var nx: f32 = abs(q.x);
var maxZ: f32 = 0.44 * max(1.0 - nx * nx, 0.0);
var dXZ: f32 = max(nx - 1.0, abs(q.z) - maxZ);
var dY: f32 = abs(q.y) - 0.035;
var w: vec2f = vec2f(dXZ, dY);
var d: f32 = min(max(w.x, w.y), 0.0) + length(max(w, vec2f(0.0))) - 0.012;
return d * sz * 0.78;}
fn sdOrbitingLeaves(_arg_p: vec3f,  _arg_phase: f32,  _arg_openAmt: f32) -> f32 {
    var p = _arg_p;
    var phase = _arg_phase;
    var openAmt = _arg_openAmt;

var dBound: f32 = max(length(p.xz) - 2.85, max(0.05 - p.y, p.y - 3.25));
if(dBound > 0.25) { return dBound; }
var d: f32 = 1e5;
var spread: f32 = mix(0.82, 1.18, openAmt);
for(var i: i32 = 0; i < 7; i = i + 1) {
var fi: f32 = f32(i);
var h0: f32 = hash11(fi * 17.31 + 3.1);
var h1: f32 = hash11(fi * 29.73 + 7.4);
var h2: f32 = hash11(fi * 43.19 + 1.9);
var speed: f32 = select(2.0, 1.0, ((fi - (2.0)*floor((fi)/(2.0))) < 0.5));
var ang: f32 = phase * speed + fi * 0.8976 + h0 * 0.8;
var yBase: f32 = 0.35 + h1 * 2.35 + 0.15 * sin(phase + fi * 1.3);
var rad: f32 = (funnelRadius(yBase, openAmt) + 0.34 + 0.52 * h2) * spread;
var q: vec3f = p - vec3f(cos(ang) * rad, yBase, sin(ang) * rad);
var leafSz: f32 = mix(0.13, 0.21, h0);
var dSph: f32 = length(q) - leafSz * 1.25;
if(dSph < d) {
let _tmp12: vec2f = rot2D(ang + phase) * q.xz;
q = vec3f(_tmp12.x, q.y, _tmp12.y);
let _tmp13: vec2f = rot2D(h1 * TAU + sin(phase + fi) * 0.65) * q.xy;
q = vec3f(_tmp13.x, _tmp13.y, q.z);
let _tmp14: vec2f = rot2D(h2 * TAU + cos(phase + fi) * 0.55) * q.yz;
q = vec3f(q.x, _tmp14.x, _tmp14.y);
d =  min(d, sdSingleLeaf(q, leafSz));
}
}
return d;}
fn mapVortex(_arg_p: vec3f,  _arg_phase: f32,  _arg_openAmt: f32) -> vec2f {
    var p = _arg_p;
    var phase = _arg_phase;
    var openAmt = _arg_openAmt;

var res: vec2f = vec2f(sdHelixRibbons(p, phase, openAmt), MAT_RIBBON);
res =  opU(res, vec2f(sdAirSlashes(p, phase, openAmt), MAT_CRESCENT));
res =  opU(res, vec2f(sdWindBlades(p, phase, openAmt), MAT_BLADE));
res =  opU(res, vec2f(sdOrbitingLeaves(p, phase, openAmt), MAT_LEAF));
return res;}
fn calcNormal(_arg_p: vec3f,  _arg_phase: f32,  _arg_openAmt: f32) -> vec3f {
    var p = _arg_p;
    var phase = _arg_phase;
    var openAmt = _arg_openAmt;

const h: f32 = 0.0022;
const k: vec2f = vec2f(1.0, -1.0);
var n: vec3f = k.xyy * mapVortex(p + k.xyy * h, phase, openAmt).x +
             k.yyx * mapVortex(p + k.yyx * h, phase, openAmt).x +
             k.yxy * mapVortex(p + k.yxy * h, phase, openAmt).x +
             k.xxx * mapVortex(p + k.xxx * h, phase, openAmt).x;
return normalize(n + vec3f(1e-7));}
fn getLightDir() -> vec3f {
if(u.light_mode == 2) {
return normalize(vec3f(-0.88, 0.36, 0.30));
}
 else if(u.light_mode == 3) {
return normalize(vec3f(-0.22, 0.52, -0.82));
}
return normalize(vec3f(0.58, 0.82, 0.48));}
fn cel3Band(_arg_ndl: f32) -> f32 {
    var ndl = _arg_ndl;

var b1: f32 = smoothstep(0.06, 0.12, ndl);
var b2: f32 = smoothstep(0.50, 0.56, ndl);
return 0.24 + 0.42 * b1 + 0.34 * b2;}
fn evalWindEddyRings(_arg_ro: vec3f,  _arg_rd: vec3f,  _arg_tMax: f32,  _arg_phase: f32,  _arg_openAmt: f32) -> vec3f {
    var ro = _arg_ro;
    var rd = _arg_rd;
    var tMax = _arg_tMax;
    var phase = _arg_phase;
    var openAmt = _arg_openAmt;

var acc: vec3f = vec3f(0.0);
var spread: f32 = mix(0.85, 1.15, openAmt);
for(var i: i32 = 0; i < 5; i = i + 1) {
var fi: f32 = f32(i);
var ang: f32 = phase + fi * 1.2566 + 0.7;
var y: f32 = 0.65 + fi * 0.44 + 0.08 * sin(phase + fi * 2.0);
var rad: f32 = (1.32 + 0.48 * hash11(fi * 11.7)) * spread;
var center: vec3f = vec3f(cos(ang) * rad, y, sin(ang) * rad);
var toC: vec3f = center - ro;
var t: f32 = dot(toC, rd);
if(t > 0.2 && t < tMax) {
var d: f32 = length(ro + rd * t - center);
var rOuter: f32 = smoothstep(0.012, 0.002, abs(d - 0.115));
var rInner: f32 = smoothstep(0.011, 0.002, abs(d - 0.065));
var pulse: f32 = 0.65 + 0.35 * sin(phase + fi * 1.9);
var ringMask: f32 = max(rOuter, rInner) * pulse;
acc += mix(COL_JADE_MID, COL_JADE_BRIGHT, rInner) * ringMask * 0.68;
}
}
return acc;}
fn shadeFloor(_arg_p: vec3f,  _arg_lightDir: vec3f,  _arg_phase: f32,  _arg_openAmt: f32) -> vec3f {
    var p = _arg_p;
    var lightDir = _arg_lightDir;
    var phase = _arg_phase;
    var openAmt = _arg_openAmt;

var fp: vec2f = rot2D(0.28) * p.xz;
var tileId: vec2f = floor(fp * 0.85);
var tileUv: vec2f = fract(fp * 0.85);
var groutD: vec2f = min(tileUv, 1.0 - tileUv);
var groutLine: f32 = 1.0 - smoothstep(0.018, 0.036, min(groutD.x, groutD.y));
var tileVar: f32 = (hash12(tileId) - 0.5) * 0.0032;
var grain: f32 = (noise2D(fp * 6.5) - 0.5) * 0.0028;
var baseFloor: vec3f = COL_FLOOR_LIN + vec3f(tileVar + grain);
var distR: f32 = length(p.xz);
var arenaTrim: f32 = smoothstep(0.065, 0.015, abs(distR - 5.15));
var trimInk: f32 = smoothstep(0.115, 0.055, abs(distR - 5.15));
if(u.light_mode != 1) {
baseFloor =  mix(baseFloor, COL_INK, trimInk * 0.75);
baseFloor =  mix(baseFloor, COL_ARENA_RED * 0.42, arenaTrim);
}
var shDir: vec2f = lightDir.xz / max(lightDir.y, 0.25);
var shCenter: vec2f = -shDir * 0.95;
var dSh: vec2f = p.xz - shCenter;
var shProj: f32 = length(dSh / vec2f(mix(1.15, 1.55, openAmt), mix(1.05, 1.45, openAmt)));
var shBand: f32 = mix(0.46, 1.0, smoothstep(0.75, 1.15, shProj));
var eyeDark: f32 = mix(0.28, 1.0, smoothstep(0.25, 0.82, distR));
var glowRing: f32 = exp(-pow((distR - mix(0.68, 1.05, openAmt)) * 1.45, 2.0));
var glowCore: f32 = exp(-distR * distR * 0.48);
var swirlCaustic: f32 = 0.5 + 0.5 * sin(atan2(p.z, p.x) * 3.0 - phase + distR * 4.5);
var bounceMask: f32 = (glowRing * 0.65 + glowCore * 0.35) * (0.72 + 0.28 * swirlCaustic) * mix(0.65, 1.15, openAmt);
var col: vec3f = baseFloor * shBand * eyeDark;
if(u.light_mode != 1) {
var bounceBand: f32 = smoothstep(0.18, 0.26, bounceMask) * 0.45 + smoothstep(0.52, 0.60, bounceMask) * 0.55;
col += mix(COL_JADE_DEEP, COL_JADE_MID, bounceBand) * bounceMask * 0.22;
}
col =  mix(col, COL_INK, groutLine * 0.94);
var fog: f32 = smoothstep(5.5, 16.0, distR);
col =  mix(col, COL_FLOOR_LIN * 0.48, fog);
if(u.light_mode == 1) {
var lum: f32 = dot(col, vec3f(0.2126, 0.7152, 0.0722));
col =  vec3f(lum);
}
return col;}
fn shadeVortex(_arg_p: vec3f,  _arg_n: vec3f,  _arg_v: vec3f,  _arg_lightDir: vec3f,  _arg_matID: f32,  _arg_minEdge: f32,  _arg_phase: f32,  _arg_openAmt: f32) -> vec3f {
    var p = _arg_p;
    var n = _arg_n;
    var v = _arg_v;
    var lightDir = _arg_lightDir;
    var matID = _arg_matID;
    var minEdge = _arg_minEdge;
    var phase = _arg_phase;
    var openAmt = _arg_openAmt;

var ndl: f32 = dot(n, lightDir);
var ndv: f32 = max(dot(n, v), 0.0);
var cel: f32 = cel3Band(ndl);
var col: vec3f = COL_JADE_MID;
if(matID < 2.5) {
var h: f32 = clamp(p.y * 0.3774, 0.0, 1.0);
var ang: f32 = atan2(p.z, p.x);
var streakVal: f32 = sin(p.y * 28.0 - ang * 4.0 + phase * 2.0);
var speedStreak: f32 = smoothstep(0.62, 0.76, streakVal);
var darkStreak: f32 = smoothstep(0.84, 0.92, -streakVal);
var cBand: vec3f = COL_JADE_DEEP;
cBand =  mix(cBand, COL_JADE_MID, smoothstep(0.32, 0.38, cel));
cBand =  mix(cBand, COL_JADE_BRIGHT, smoothstep(0.70, 0.76, cel));
var topLift: f32 = smoothstep(0.35, 0.95, h) * 0.32;
cBand =  mix(cBand, COL_MINT_WHITE, clamp(speedStreak * 0.48 + topLift * smoothstep(0.45, 0.55, cel), 0.0, 0.85));
cBand =  mix(cBand, COL_JADE_DEEP * 0.38, darkStreak * 0.58);
var fresnelInk: f32 = smoothstep(0.56, 0.72, 1.0 - ndv);
var silInk: f32 = smoothstep(0.022, 0.008, minEdge);
var inkMask: f32 = max(fresnelInk, silInk * 0.85);
col =  mix(cBand, COL_INK, inkMask * 0.95);
}

    else if(matID < 3.5) {
var slashCol: vec3f = mix(COL_JADE_BRIGHT, COL_MINT_WHITE, smoothstep(0.18, 0.42, ndv));
slashCol *= mix(1.02, 1.24, openAmt);
var inkMask: f32 = smoothstep(0.60, 0.76, 1.0 - ndv);
col =  mix(slashCol, COL_INK, inkMask * 0.94);
}

    else if(matID < 4.5) {
var leafCol: vec3f = COL_LEAF_DARK;
leafCol =  mix(leafCol, COL_LEAF_MID, smoothstep(0.32, 0.38, cel));
leafCol =  mix(leafCol, COL_LEAF_BRIGHT, smoothstep(0.72, 0.78, cel));
var vein: f32 = smoothstep(0.92, 0.98, abs(sin((p.x + p.y + p.z) * 24.0)));
leafCol =  mix(leafCol, COL_LEAF_DARK * 0.42, vein * 0.45);
var inkMask: f32 = smoothstep(0.50, 0.68, 1.0 - ndv);
col =  mix(leafCol, COL_INK, inkMask * 0.96);
}

    else {
var facet: f32 = smoothstep(0.42, 0.50, cel);
var metalCol: vec3f = mix(vec3f(0.38, 0.56, 0.52), vec3f(0.84, 0.94, 0.91), facet);
var inlay: f32 = smoothstep(0.2, 0.5, sin(p.y * 14.0 + p.x * 10.0));
var bladeCol: vec3f = mix(COL_JADE_MID, metalCol, inlay);
var inkMask: f32 = smoothstep(0.54, 0.70, 1.0 - ndv);
col =  mix(bladeCol, COL_INK, inkMask * 0.95);
}
if(u.light_mode == 1) {
var lum: f32 = dot(col, vec3f(0.2126, 0.7152, 0.0722));
col =  vec3f(lum);
}
return col;}
fn acesToneMap(_arg_x: vec3f) -> vec3f {
    var x = _arg_x;

x =  max(x, vec3f(0.0));
const a: f32 = 2.51;
const b: f32 = 0.03;
const c: f32 = 2.43;
const d: f32 = 0.59;
const e: f32 = 0.14;
return clamp((x * (a * x + b)) / (x * (c * x + d) + e), vec3f(0.0), vec3f(1.0));}
fn intersectCylinder(_arg_ro: vec3f,  _arg_rd: vec3f,  _arg_R: f32,  _arg_yMin: f32,  _arg_yMax: f32) -> vec2f {
    var ro = _arg_ro;
    var rd = _arg_rd;
    var R = _arg_R;
    var yMin = _arg_yMin;
    var yMax = _arg_yMax;

var a: f32 = dot(rd.xz, rd.xz);
var b: f32 = dot(ro.xz, rd.xz);
var c: f32 = dot(ro.xz, ro.xz) - R * R;
var tMin: f32 = 0.05;
var tMax: f32 = 1e5;
if(a > 1e-6) {
var disc: f32 = b * b - a * c;
if(disc < 0.0) { return vec2f(1.0, -1.0); }
var sq: f32 = sqrt(max(disc, 0.0));
tMin =  max(tMin, (-b - sq) / a);
tMax =  min(tMax, (-b + sq) / a);
}
 else if(c > 0.0) {
return vec2f(1.0, -1.0);
}
if(abs(rd.y) > 1e-6) {
var ty1: f32 = (yMin - ro.y) / rd.y;
var ty2: f32 = (yMax - ro.y) / rd.y;
tMin =  max(tMin, min(ty1, ty2));
tMax =  min(tMax, max(ty1, ty2));
}
 else if(ro.y < yMin || ro.y > yMax) {
return vec2f(1.0, -1.0);
}
return vec2f(tMin, tMax);}
@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
var res: vec2f = max(vec2f(u.res), vec2f(1.0));
var uv: vec2f = (vec2f(frag_coord.x, u.res.y - frag_coord.y) - 0.5 * res) / min(res.x, res.y);
var phase: f32 = TAU * fract(u.time / 3.0);
var openAmt: f32 = clamp(u.open, 0.0, 1.0);
var lightDir: vec3f = getLightDir();
var ro: vec3f;
var ta: vec3f;
var focal: f32;
if(u.cam_mode == 1) {
ro =  vec3f(0.75, 2.35, 2.35);
ta =  vec3f(-0.05, 1.55, 0.0);
focal =  1.95;
}
 else {
ro =  vec3f(0.38, 3.45, 4.35);
ta =  vec3f(-0.02, 1.18, 0.0);
focal =  1.58;
}
var cw: vec3f = normalize(ta - ro);
var cu: vec3f = normalize(cross(cw, vec3f(0.0, 1.0, 0.0)));
var cv: vec3f = cross(cu, cw);
var rd: vec3f = normalize(uv.x * cu + uv.y * cv + focal * cw);
const MAX_DIST: f32 = 24.0;
var tFloor: f32 = MAX_DIST;
var hitFloor: bool = false;
if(rd.y < -1e-4) {
var tf: f32 = -ro.y / rd.y;
if(tf > 0.05 && tf < MAX_DIST) {
tFloor =  tf;
hitFloor =  true;
}
}
var col: vec3f = mix(COL_FLOOR_LIN * 0.45, COL_FLOOR_LIN * 0.80, smoothstep(-0.15, 0.55, rd.y));
if(u.light_mode == 1) {
col =  vec3f(dot(col, vec3f(0.2126, 0.7152, 0.0722)));
}
if(hitFloor) {
col =  shadeFloor(ro + rd * tFloor, lightDir, phase, openAmt);
}
var tHit: f32 = tFloor;
var cyl: vec2f = intersectCylinder(ro, rd, 3.0, 0.0, 3.3);
var tStart: f32 = cyl.x;
var tEnd: f32 = min(cyl.y, tFloor);
if(tEnd > tStart) {
var t: f32 = tStart;
var matID: f32 = 0.0;
var hitVortex: bool = false;
var minEdge: f32 = 1e5;
for(var i: i32 = 0; i < 64; i = i + 1) {
var p: vec3f = ro + rd * t;
var m: vec2f = mapVortex(p, phase, openAmt);
minEdge =  min(minEdge, m.x);
if(m.x < 0.0018) {
matID =  m.y;
hitVortex =  true;
break;
}
t += m.x * 0.90;
if(t > tEnd) { break; }
}
if(hitVortex) {
tHit =  t;
var p: vec3f = ro + rd * t;
var n: vec3f = calcNormal(p, phase, openAmt);
col =  shadeVortex(p, n, -rd, lightDir, matID, minEdge, phase, openAmt);
}
}
if(u.light_mode != 1) {
var coreCenter: vec3f = vec3f(0.0, 1.35, 0.0);
var toCore: vec3f = coreCenter - ro;
var tCore: f32 = clamp(dot(toCore, rd), 0.0, tHit);
var dCore: f32 = length(ro + rd * tCore - coreCenter);
var aura: f32 = exp(-dCore * dCore * 0.90) * 0.12 * mix(0.65, 1.15, openAmt);
col += mix(COL_JADE_MID, COL_JADE_BRIGHT, 0.45) * aura;
col += evalWindEddyRings(ro, rd, tHit, phase, openAmt);
}
var vig: f32 = 1.0 - 0.16 * dot(uv, uv);
col *= clamp(vig, 0.74, 1.0);
col =  acesToneMap(col * 0.94);
col =  pow(max(col, vec3f(0.0)), vec3f(1.0 / 2.2));
if(u.light_mode == 1) {
var lum: f32 = dot(col, vec3f(0.2126, 0.7152, 0.0722));
col =  vec3f(max(lum, 0.032));
}
 else {
col =  max(col, vec3f(0.024, 0.030, 0.038));
}
return vec4f(col, 1.0);}
