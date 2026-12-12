// Ported from vfx_stylized/lib/04_violet_void_blackhole_pull.glsl by tools/wgsl mechanical translation + manual review.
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
const COL_INK: vec3f = vec3f(0.018,  0.012,  0.030);
const COL_VOID_CORE: vec3f = vec3f(0.016,  0.008,  0.026);
const COL_DEEP_VIOLET: vec3f = vec3f(0.24,  0.06,  0.50);
const COL_MID_VIOLET: vec3f = vec3f(0.52,  0.14,  0.84);
const COL_MAGENTA: vec3f = vec3f(0.92,  0.28,  0.96);
const COL_LAVENDER: vec3f = vec3f(0.98,  0.68,  1.00);
const COL_CRESCENT: vec3f = vec3f(0.96,  0.95,  0.99);
const COL_CRIMSON_DK: vec3f = vec3f(0.46,  0.05,  0.11);
const COL_CRIMSON_MID: vec3f = vec3f(0.88,  0.14,  0.22);
const COL_CRIMSON_HI: vec3f = vec3f(1.00,  0.46,  0.50);
const MAT_NONE: i32 = 0;
const MAT_HORIZON: i32 = 1;
const MAT_CRESCENT: i32 = 2;
const MAT_CRYSTAL_PURPLE: i32 = 3;
const MAT_CRYSTAL_CRIMSON: i32 = 4;
const VORTEX_Y: f32 = 1.18;
fn sat(_arg_x: f32) -> f32 {
    var x = _arg_x;

return clamp(x, 0.0, 1.0);}
fn rot2(_arg_a: f32) -> mat2x2f {
    var a = _arg_a;

var c: f32 = cos(a);
var s: f32 = sin(a);
return mat2x2f(c, -s, s, c);}
fn safeNorm(_arg_v: vec3f) -> vec3f {
    var v = _arg_v;

var l: f32 = length(v);
return select(vec3f(0.0, 1.0, 0.0), v / l, l > 1e-5);}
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
var a: f32 = hash21(i);
var b: f32 = hash21(i + vec2f(1.0, 0.0));
var c: f32 = hash21(i + vec2f(0.0, 1.0));
var d: f32 = hash21(i + vec2f(1.0, 1.0));
return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);}
fn fbm2(_arg_p: vec2f) -> f32 {
    var p = _arg_p;

var v: f32 = 0.0;
var a: f32 = 0.55;
for(var i: i32 = 0; i < 3; i = i + 1) {
v += a * vnoise2(p);
p =  p * 2.07 + vec2f(13.1, 7.7);
a *= 0.48;
}
return v;}
fn cel3(_arg_x: f32) -> f32 {
    var x = _arg_x;

var b1: f32 = smoothstep(0.22, 0.26, x);
var b2: f32 = smoothstep(0.60, 0.64, x);
return 0.18 + 0.44 * b1 + 0.38 * b2;}
fn loopPhase() -> f32 {
return fract(u.time / 3.0);}
fn pullOpen() -> f32 {
return clamp(u.open, 0.0, 1.0);}
fn sdCrystalLong(_arg_p: vec3f,  _arg_size: vec2f) -> f32 {
    var p = _arg_p;
    var size = _arg_size;

var q: vec3f = p;
var ay: f32 = q.y;
var rScale: f32 = select(max(0.001, 1.0 + ay / (size.y * 0.85)), max(0.001, 1.0 - ay / (size.y * 1.15)), ay > 0.0);
var xz: vec2f = q.xz;
var d1: f32 = abs(xz.x) * 0.92 + abs(xz.y) * 0.42;
var d2: f32 = abs(xz.x) * 0.35 + abs(xz.y) * 0.94;
var d3: f32 = dot(abs(xz), vec2f(0.7071, 0.7071));
var hexR: f32 = max(max(d1, d2), d3 * 0.96);
var sideD: f32 = (hexR - size.x * rScale) * 0.78;
var capTop: f32 = q.y - size.y * 1.15;
var capBot: f32 = -q.y - size.y * 0.85;
return max(sideD, max(capTop, capBot));}
fn sdDiamondShard(_arg_p: vec3f,  _arg_rad: vec3f) -> f32 {
    var p = _arg_p;
    var rad = _arg_rad;

var q: vec3f = abs(p) / max(rad, vec3f(0.001));
var d: f32 = (q.x + q.y + q.z - 1.0) * min(rad.x, min(rad.y, rad.z)) * 0.58;
return d;}
fn sdCrescents(_arg_p: vec3f,  _arg_phase: f32,  _arg_openAmt: f32) -> f32 {
    var p = _arg_p;
    var phase = _arg_phase;
    var openAmt = _arg_openAmt;

var q: vec3f = p - vec3f(0.0, VORTEX_Y, 0.0);
let _tmp0: vec2f = rot2(0.10) * q.yz;
q = vec3f(q.x, _tmp0.x, _tmp0.y);
var spin: f32 = -phase * (TAU * 0.25);
let _tmp1: vec2f = rot2(spin) * q.xz;
q = vec3f(_tmp1.x, q.y, _tmp1.y);
var r: f32 = length(q.xz);
var a: f32 = atan2(q.z, q.x);
var sector: f32 = TAU * 0.25;
var aMod: f32 = (a + PI + sector * 0.5 - (sector)*floor((a + PI + sector * 0.5)/(sector))) - sector * 0.5;
var dBest: f32 = 1e5;
var scaleR: f32 = 0.88 + 0.34 * openAmt;
var pulse: f32 = 1.0 - 0.06 * sin(phase * TAU);
for(var k: i32 = -1; k <= 1; k = k + 1) {
var ang: f32 = aMod + f32(k) * sector;
var u: f32 = clamp(ang / 1.15, -1.0, 1.0);
var rMid: f32 = (0.76 + 0.52 * smoothstep(-1.0, 0.75, u) + 0.14 * (1.0 - u * u)) * scaleR * pulse;
var taper: f32 = max(0.0, 1.0 - u * u);
var halfW: f32 = 0.215 * pow(taper, 0.78) * (0.85 + 0.30 * (0.5 + 0.5 * u)) * scaleR;
var dr: f32 = abs(r - rMid) - halfW;
var dAng: f32 = max(0.0, abs(ang) - 1.15) * max(r, 0.4);
var d2D: f32 = max(dr, dAng);
var yOff: f32 = 0.09 * sin(u * 2.2) * scaleR;
var halfThick: f32 = (0.018 + 0.024 * taper);
var dy: f32 = abs(q.y - yOff) - halfThick;
var w: vec2f = vec2f(max(d2D, 0.0), max(dy, 0.0));
var d3D: f32 = min(max(d2D, dy), 0.0) + length(w);
dBest =  min(dBest, d3D * 0.72);
}
return dBest;}
struct Hit {
    d: f32,
    mat: i32,
    id: f32,
}
fn opMin(_arg_a: Hit,  _arg_b: Hit) -> Hit {
    var a = _arg_a;
    var b = _arg_b;

if(a.d < b.d) {
return a;
}
return b;}
fn mapScene(_arg_p: vec3f,  _arg_phase: f32,  _arg_openAmt: f32) -> Hit {
    var p = _arg_p;
    var phase = _arg_phase;
    var openAmt = _arg_openAmt;

var res: Hit;
res.d =  1e5;
res.mat =  MAT_NONE;
res.id =  0.0;
var horizonR: f32 = 0.40 + 0.04 * openAmt + 0.012 * sin(phase * TAU);
var dHorizon: f32 = length(p - vec3f(0.0, VORTEX_Y, 0.0)) - horizonR;
res =  opMin(res, Hit(dHorizon, MAT_HORIZON, 0.0));
var dCresc: f32 = sdCrescents(p, phase, openAmt);
res =  opMin(res, Hit(dCresc, MAT_CRESCENT, 1.0));
var spread: f32 = 0.86 + 0.38 * openAmt;
for(var i: i32 = 0; i < 8; i = i + 1) {
var fi: f32 = f32(i);
var isHero: bool = (i < 4);
var baseAng: f32 = fi * (TAU / 4.0) + (select(0.12, 0.55, isHero));
var cyc: f32 = fract(phase + fi * 0.25);
var pullWave: f32 = 0.5 - 0.5 * cos(cyc * TAU);
var orbitAng: f32 = baseAng - phase * TAU * (select(0.5, 0.25, isHero)) - pullWave * 0.35;
var rBase: f32 = select((1.12 - 0.22 * pullWave), (2.15 - 0.30 * pullWave), isHero);
var rad: f32 = rBase * spread;
var hOff: f32 = select((0.14 * cos(fi * 2.3 - phase * TAU) + 0.05), (0.28 * sin(fi * 1.9 + phase * TAU) + 0.25), isHero);
var cPos: vec3f = vec3f(cos(orbitAng) * rad, VORTEX_Y + hOff, sin(orbitAng) * rad);
var q: vec3f = p - cPos;
var toCenter: vec3f = safeNorm(vec3f(0.0, VORTEX_Y, 0.0) - cPos);
var upRef: vec3f = vec3f(0.0, 1.0, 0.0);
var rightV: vec3f = safeNorm(cross(upRef, toCenter));
var upV: vec3f = cross(toCenter, rightV);
var lp: vec3f = vec3f(dot(q, rightV), dot(q, toCenter), dot(q, upV));
let _tmp2: vec2f = rot2(phase * TAU + fi * 1.1) * lp.xz;
lp = vec3f(_tmp2.x, lp.y, _tmp2.y);
var cSize: vec2f = select(vec2f(0.088, 0.22), vec2f(0.185, 0.48), isHero);
var dCry: f32 = sdCrystalLong(lp, cSize);
res =  opMin(res, Hit(dCry, MAT_CRYSTAL_PURPLE, 10.0 + fi));
}
for(var i: i32 = 0; i < 6; i = i + 1) {
var fi: f32 = f32(i);
var baseAng: f32 = fi * (TAU / 6.0) + 0.38;
var cyc: f32 = fract(phase + fi / 6.0);
var pullWave: f32 = 0.5 - 0.5 * cos(cyc * TAU);
var orbitAng: f32 = baseAng - phase * TAU * (1.0 / 3.0);
var rad: f32 = (1.68 + 0.55 * (fi - (2.0)*floor((fi)/(2.0))) - 0.24 * pullWave) * spread;
var hOff: f32 = 0.22 * sin(fi * 2.1 + phase * TAU) + 0.12;
var cPos: vec3f = vec3f(cos(orbitAng) * rad, VORTEX_Y + hOff, sin(orbitAng) * rad);
var q: vec3f = p - cPos;
let _tmp3: vec2f = rot2(orbitAng + phase * TAU) * q.xz;
q = vec3f(_tmp3.x, q.y, _tmp3.y);
let _tmp4: vec2f = rot2(0.55 + fi * 0.4) * q.xy;
q = vec3f(_tmp4.x, _tmp4.y, q.z);
var sc: f32 = select(0.72, 1.18, (i == 0 || i == 3));
var dRad: vec3f = vec3f(0.15, 0.21, 0.085) * sc;
var dDia: f32 = sdDiamondShard(q, dRad);
res =  opMin(res, Hit(dDia, MAT_CRYSTAL_CRIMSON, 30.0 + fi));
}
return res;}
fn calcNormal(_arg_p: vec3f,  _arg_phase: f32,  _arg_openAmt: f32) -> vec3f {
    var p = _arg_p;
    var phase = _arg_phase;
    var openAmt = _arg_openAmt;

const h: f32 = 0.0018;
const k: vec2f = vec2f(1.0, -1.0);
var n: vec3f = k.xyy * mapScene(p + k.xyy * h, phase, openAmt).d
           + k.yyx * mapScene(p + k.yyx * h, phase, openAmt).d
           + k.yxy * mapScene(p + k.yxy * h, phase, openAmt).d
           + k.xxx * mapScene(p + k.xxx * h, phase, openAmt).d;
return safeNorm(n);}
fn evalVortexLayer(_arg_p: vec3f,  _arg_phase: f32,  _arg_openAmt: f32) -> vec4f {
    var p = _arg_p;
    var phase = _arg_phase;
    var openAmt = _arg_openAmt;

var q: vec3f = p - vec3f(0.0, VORTEX_Y, 0.0);
var r: f32 = length(q.xz);
var a: f32 = atan2(q.z, q.x);
var scaleR: f32 = 0.88 + 0.34 * openAmt;
var rn: f32 = r / max(scaleR, 0.1);
if(rn > 2.25 || rn < 0.32) {
return vec4f(0.0);
}
var spin: f32 = phase * TAU;
var logR: f32 = log(max(rn, 0.05));
var sw1: f32 = a + 3.4 * logR + spin * 0.5;
var arm1: f32 = sin(sw1 * 4.0) * 0.5 + 0.5;
var sw2: f32 = a + 5.2 * logR + spin;
var arm2: f32 = sin(sw2 * 7.0 + 1.4) * 0.5 + 0.5;
var nUV: vec2f = vec2f(cos(a + logR * 2.2), sin(a + logR * 2.2)) * (1.8 + rn * 1.4);
var nPer: f32 = fbm2(nUV + vec2f(cos(spin), sin(spin)) * 0.35);
var outerReach: f32 = 1.42 + 0.34 * arm1 + 0.18 * arm2 + 0.22 * (nPer - 0.5);
var edgeDist: f32 = outerReach - rn;
var alpha: f32 = smoothstep(-0.02, 0.025, edgeDist);
if(alpha < 0.001) { return vec4f(0.0); }
var outerInk: f32 = 1.0 - smoothstep(0.0, 0.085, edgeDist);
var innerHeat: f32 = exp(-max(0.0, rn - 0.42) * 3.1);
var swirlVal: f32 = innerHeat * 1.15
                   + (0.52 * arm1 + 0.30 * arm2) * smoothstep(1.65, 0.48, rn)
                   + 0.18 * (nPer - 0.5);
var col: vec3f = COL_INK;
var band1: f32 = smoothstep(0.24, 0.28, swirlVal);
var band2: f32 = smoothstep(0.54, 0.58, swirlVal);
var band3: f32 = smoothstep(0.84, 0.89, swirlVal);
col =  mix(col, COL_DEEP_VIOLET, band1);
col =  mix(col, COL_MID_VIOLET, band2);
col =  mix(col, COL_LAVENDER, band3);
var inkCrease: f32 = smoothstep(0.18, 0.23, abs(fract(sw1 * 4.0 / TAU) - 0.5))
                    * smoothstep(0.50, 0.95, rn);
col =  mix(col, COL_INK, (1.0 - inkCrease) * 0.65 * (1.0 - band3));
var photonRing: f32 = exp(-pow((rn - 0.48) / 0.12, 2.0));
var ringStreak: f32 = 0.65 + 0.35 * sin(a * 6.0 + logR * 12.0 + spin);
col =  mix(col, mix(COL_MAGENTA, COL_LAVENDER, 0.65), sat(photonRing * ringStreak));
var arcTotal: f32 = 0.0;
for(var i: i32 = 0; i < 4; i = i + 1) {
var fi: f32 = f32(i);
var arcAngle: f32 = a + 2.6 * logR + fi * (TAU * 0.25) + spin * 0.5;
var zig: f32 = (vnoise2(vec2f(rn * 9.5 + fi * 3.1, cos(spin) * 0.4 + 1.7)) - 0.5) * 0.42;
var dArc: f32 = abs(sin((arcAngle + zig) * 0.5));
var boltWidth: f32 = 0.016 + 0.012 * (1.0 - sat((rn - 0.45) / 1.1));
var bolt: f32 = (1.0 - smoothstep(boltWidth * 0.35, boltWidth, dArc))
                   * smoothstep(0.42, 0.52, rn)
                   * smoothstep(1.45, 0.68, rn);
arcTotal =  max(arcTotal, bolt);
}
col =  mix(col, COL_LAVENDER, sat(arcTotal));
col += COL_MAGENTA * arcTotal * 0.28;
col =  mix(col, COL_INK, outerInk * 0.92);
return vec4f(col, alpha);}
fn renderFloor(_arg_p: vec3f,  _arg_rd: vec3f,  _arg_phase: f32,  _arg_openAmt: f32,  _arg_lightDir: vec3f) -> vec3f {
    var p = _arg_p;
    var rd = _arg_rd;
    var phase = _arg_phase;
    var openAmt = _arg_openAmt;
    var lightDir = _arg_lightDir;

var r: f32 = length(p.xz);
var a: f32 = atan2(p.z, p.x);
var tileUV: vec2f = p.xz * 0.58;
var tileF: vec2f = abs(fract(tileUV + 0.5) - 0.5);
var dGrid: f32 = min(tileF.x, tileF.y);
var dRing1: f32 = abs(r - 3.95);
var dRing2: f32 = abs(r - 4.35);
var fw: f32 = max(0.008, length(p.xz) * 0.0045);
var grout: f32 = 1.0 - smoothstep(0.016, 0.016 + fw, dGrid);
var ringSeam: f32 = 1.0 - smoothstep(0.03, 0.03 + fw * 2.0, min(dRing1, dRing2));
grout =  max(grout, ringSeam);
var tileID: vec2f = floor(tileUV + 0.5);
var tileVar: f32 = (hash21(tileID) - 0.5) * 0.018;
var grunge: f32 = (fbm2(p.xz * 3.8) - 0.5) * 0.022;
var fineSpeck: f32 = (vnoise2(p.xz * 19.0) - 0.5) * 0.010;
var baseCol: vec3f = COL_FLOOR_BASE + vec3f(tileVar + grunge + fineSpeck);
var crimsonBand: f32 = smoothstep(3.98, 4.02, r) * (1.0 - smoothstep(4.26, 4.30, r));
var trimSeg: f32 = smoothstep(0.08, 0.12, abs(fract(a * 6.0 / TAU) - 0.5));
baseCol =  mix(baseCol, vec3f(0.42, 0.09, 0.14), crimsonBand * trimSeg * 0.85);
var spread: f32 = 0.88 + 0.34 * openAmt;
var vortexGlow: f32 = exp(-r * r / (3.8 * spread * spread));
var glowCel: f32 = smoothstep(0.18, 0.24, vortexGlow) * 0.55
                  + smoothstep(0.55, 0.62, vortexGlow) * 0.45;
var lightTint: vec3f = select(select(vec3f(0.52, 0.16, 0.82), vec3f(0.75, 0.18, 0.62), (u.light_mode == 2)), vec3f(0.42, 0.20, 0.78), (u.light_mode == 1));
var col: vec3f = baseCol * (0.88 + 0.25 * sat(lightDir.y))
             + lightTint * glowCel * 0.14;
var shadowR: f32 = 1.45 * spread;
var castShadow: f32 = 1.0 - smoothstep(shadowR * 0.55, shadowR * 1.15, r);
col *= (1.0 - 0.42 * castShadow);
col =  mix(col, vec3f(0.022, 0.020, 0.032), grout * 0.88);
var fog: f32 = 1.0 - exp(-r * r * 0.018);
col =  mix(col, vec3f(0.032, 0.030, 0.045), fog * 0.72);
return col;}
fn shadeObject(_arg_p: vec3f,  _arg_N: vec3f,  _arg_V: vec3f,  _arg_h: Hit,  _arg_lightDir: vec3f,  _arg_phase: f32,  _arg_openAmt: f32) -> vec3f {
    var p = _arg_p;
    var N = _arg_N;
    var V = _arg_V;
    var h = _arg_h;
    var lightDir = _arg_lightDir;
    var phase = _arg_phase;
    var openAmt = _arg_openAmt;

var ndl: f32 = sat(dot(N, lightDir) * 0.5 + 0.5);
var ndv: f32 = sat(dot(N, V));
var fresnel: f32 = pow(1.0 - ndv, 2.4);
var inkRim: f32 = smoothstep(0.56, 0.74, 1.0 - ndv);
if(h.mat == MAT_HORIZON) {
var col: vec3f = COL_VOID_CORE;
var photonRim: f32 = smoothstep(0.52, 0.86, 1.0 - ndv);
var innerGlow: f32 = pow(1.0 - ndv, 3.5);
col =  mix(col, COL_MID_VIOLET, photonRim * 0.55);
col =  mix(col, COL_LAVENDER, innerGlow * 0.95);
return col;
}
if(h.mat == MAT_CRESCENT) {
var cel: f32 = cel3(ndl);
var col: vec3f = mix(vec3f(0.84, 0.78, 0.94), COL_CRESCENT, smoothstep(0.35, 0.45, cel));
col =  mix(col, COL_LAVENDER, smoothstep(0.45, 0.65, 1.0 - ndv) * 0.45);
col =  mix(col, COL_INK, smoothstep(0.62, 0.78, 1.0 - ndv));
return col;
}
if(h.mat == MAT_CRYSTAL_PURPLE) {
var cel: f32 = cel3(ndl);
var col: vec3f = mix(COL_DEEP_VIOLET, COL_MID_VIOLET, smoothstep(0.25, 0.35, cel));
col =  mix(col, COL_LAVENDER, smoothstep(0.72, 0.82, cel));
var H: vec3f = safeNorm(lightDir + V);
var spec: f32 = pow(sat(dot(N, H)), 18.0);
col =  mix(col, vec3f(0.98, 0.88, 1.00), smoothstep(0.35, 0.45, spec) * 0.75);
var toVoid: vec3f = safeNorm(vec3f(0.0, VORTEX_Y, 0.0) - p);
var voidBounce: f32 = sat(dot(N, toVoid));
col += COL_MAGENTA * smoothstep(0.35, 0.65, voidBounce) * 0.26;
col =  mix(col, COL_INK, inkRim * 0.95);
return col;
}
if(h.mat == MAT_CRYSTAL_CRIMSON) {
var cel: f32 = cel3(ndl);
var col: vec3f = mix(COL_CRIMSON_DK, COL_CRIMSON_MID, smoothstep(0.25, 0.35, cel));
col =  mix(col, COL_CRIMSON_HI, smoothstep(0.70, 0.80, cel));
var H: vec3f = safeNorm(lightDir + V);
var spec: f32 = pow(sat(dot(N, H)), 14.0);
col =  mix(col, vec3f(1.00, 0.76, 0.78), smoothstep(0.40, 0.50, spec) * 0.65);
col =  mix(col, COL_INK, inkRim * 0.95);
return col;
}
return COL_FLOOR_BASE;}
fn getCamera(_arg_camMode: i32, ro: ptr<function, vec3f>, ta: ptr<function, vec3f>, fov: ptr<function, f32>) {
    var camMode = _arg_camMode;

if(camMode == 1) {
*ro =  vec3f(2.55, 2.15, 3.45);
*ta =  vec3f(0.0, 1.12, 0.0);
*fov =  1.65;
}
 else if(camMode == 2) {
*ro =  vec3f(-1.35, 3.10, 2.05);
*ta =  vec3f(0.0, 1.18, 0.0);
*fov =  1.55;
}
 else {
*ro =  vec3f(0.0, 4.35, 2.05);
*ta =  vec3f(0.0, 1.12, 0.0);
*fov =  1.52;
}}
fn getLightDir(_arg_lightMode: i32) -> vec3f {
    var lightMode = _arg_lightMode;

if(lightMode == 1) {
return safeNorm(vec3f(-0.65, 0.80, 0.45));
}
 else if(lightMode == 2) {
return safeNorm(vec3f(0.35, 0.65, -0.70));
}
return safeNorm(vec3f(0.55, 0.85, 0.42));}
@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
var res: vec2f = max(vec2f(u.res), vec2f(1.0));
var uv: vec2f = (vec2f(frag_coord.x, u.res.y - frag_coord.y) - 0.5 * res) / min(res.x, res.y);
var phase: f32 = loopPhase();
var openAmt: f32 = pullOpen();
var ro: vec3f;
var ta: vec3f;
var fov: f32;
getCamera(u.cam_mode, &ro, &ta, &fov);
var fwd: vec3f = safeNorm(ta - ro);
var rightV: vec3f = safeNorm(cross(fwd, vec3f(0.0, 1.0, 0.0)));
var upV: vec3f = cross(rightV, fwd);
var rd: vec3f = safeNorm(fwd * fov + rightV * uv.x + upV * uv.y);
var lightDir: vec3f = getLightDir(u.light_mode);
var tFloor: f32 = select(40.0, (-ro.y / rd.y), (rd.y < -1e-4));
var bgCol: vec3f = vec3f(0.032, 0.030, 0.048);
if(rd.y < -1e-4 && tFloor < 35.0) {
bgCol =  renderFloor(ro + rd * tFloor, rd, phase, openAmt, lightDir);
}
var vNorm: vec3f = safeNorm(vec3f(0.0, cos(0.10), -sin(0.10)));
var denom: f32 = dot(rd, vNorm);
var tVortex: f32 = 1e5;
var vortexCol: vec4f = vec4f(0.0);
if(abs(denom) > 1e-4) {
var tv: f32 = dot(vec3f(0.0, VORTEX_Y, 0.0) - ro, vNorm) / denom;
if(tv > 0.1 && tv < tFloor) {
tVortex =  tv;
vortexCol =  evalVortexLayer(ro + rd * tv, phase, openAmt);
}
}
var t: f32 = 0.0;
var tMax: f32 = min(tFloor, 18.0);
var hit: Hit = Hit(1e5, MAT_NONE, 0.0);
var minOutlineD: f32 = 1e5;
var minOutlineT: f32 = 1e5;
for(var i: i32 = 0; i < 96; i = i + 1) {
var p: vec3f = ro + rd * t;
var h: Hit = mapScene(p, phase, openAmt);
if(h.mat != MAT_HORIZON && h.d < minOutlineD) {
minOutlineD =  h.d;
minOutlineT =  t;
}
if(h.d < 0.0022) {
hit =  h;
break;
}
t += max(h.d * 0.85, 0.006);
if(t > tMax) { break; }
}
var col: vec3f = bgCol;
var vortexInFront: bool = (vortexCol.a > 0.001) && (tVortex < t && hit.mat != MAT_NONE);
if(vortexCol.a > 0.001 && !vortexInFront) {
col =  mix(col, vortexCol.rgb, vortexCol.a);
}
if(hit.mat == MAT_NONE && minOutlineD < 0.036) {
var inkStroke: f32 = 1.0 - smoothstep(0.010, 0.032, minOutlineD);
if(minOutlineT < tFloor) {
col =  mix(col, COL_INK, inkStroke * 0.94);
}
}
if(hit.mat != MAT_NONE) {
var p: vec3f = ro + rd * t;
var N: vec3f = calcNormal(p, phase, openAmt);
var V: vec3f = -rd;
var objCol: vec3f = shadeObject(p, N, V, hit, lightDir, phase, openAmt);
col =  objCol;
}
if(vortexInFront) {
var vAlpha: f32 = select(vortexCol.a, vortexCol.a * 0.08, (hit.mat == MAT_HORIZON || hit.mat == MAT_CRESCENT));
col =  mix(col, vortexCol.rgb, vAlpha);
}
var toCenter: vec3f = vec3f(0.0, VORTEX_Y, 0.0) - ro;
var tClosest: f32 = max(0.0, dot(toCenter, rd));
var dCenter: f32 = length(ro + rd * tClosest - vec3f(0.0, VORTEX_Y, 0.0));
var auraR: f32 = 0.72 + 0.18 * openAmt;
var halo: f32 = exp(-pow(max(0.0, dCenter - 0.36) / auraR, 2.0));
if(hit.mat != MAT_HORIZON) {
col += vec3f(0.46, 0.12, 0.72) * halo * 0.16;
}
col =  max(col, vec3f(0.0));
col =  col / (vec3f(1.0) + col * 0.10) * 1.04;
col =  clamp(col, vec3f(0.018, 0.014, 0.028), vec3f(0.975));
if(u.light_mode == 1) {
var lum: f32 = dot(col, vec3f(0.2126, 0.7152, 0.0722));
col =  vec3f(clamp(lum, 0.018, 0.96));
}
return vec4f(col, 1.0);}
