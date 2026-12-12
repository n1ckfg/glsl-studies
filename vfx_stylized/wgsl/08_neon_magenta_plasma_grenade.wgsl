// Ported from vfx_stylized/lib/08_neon_magenta_plasma_grenade.glsl by tools/wgsl mechanical translation + manual review.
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
const COL_FLOOR_DARK: vec3f = vec3f(0.048,  0.052,  0.075);
const COL_INK: vec3f = vec3f(0.012,  0.010,  0.020);
const COL_ARENA_TRIM: vec3f = vec3f(0.68,  0.09,  0.36);
const COL_MAGENTA_HOT: vec3f = vec3f(1.00,  0.11,  0.62);
const COL_MAGENTA_NEON: vec3f = vec3f(1.00,  0.28,  0.78);
const COL_MAGENTA_DEEP: vec3f = vec3f(0.55,  0.04,  0.38);
const COL_WHITE_CORE: vec3f = vec3f(1.00,  0.94,  0.99);
const COL_SMOKE_LIT: vec3f = vec3f(0.62,  0.25,  0.96);
const COL_SMOKE_MID: vec3f = vec3f(0.36,  0.12,  0.72);
const COL_SMOKE_SHAD: vec3f = vec3f(0.17,  0.055,  0.40);
const COL_SMOKE_RIM: vec3f = vec3f(0.95,  0.32,  0.88);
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
fn hash31(_arg_p3: vec3f) -> f32 {
    var p3 = _arg_p3;

p3 =  fract(p3 * 0.1031);
p3 += dot(p3, p3.zyx + 31.32);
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
var a: f32 = 0.5;
var m: mat2x2f = mat2x2f(0.80, -0.60, 0.60, 0.80);
for(var i: i32 = 0; i < 4; i = i + 1) {
v += a * vnoise2(p);
p =  m * p * 2.03 + vec2f(17.1, 31.7);
a *= 0.5;
}
return v;}
fn smin(_arg_a: f32,  _arg_b: f32,  _arg_k: f32) -> f32 {
    var a = _arg_a;
    var b = _arg_b;
    var k = _arg_k;

var h: f32 = max(k - abs(a - b), 0.0) / max(k, 1e-5);
return min(a, b) - h * h * k * 0.25;}
fn segDist2D(_arg_p: vec2f,  _arg_a: vec2f,  _arg_b: vec2f) -> vec2f {
    var p = _arg_p;
    var a = _arg_a;
    var b = _arg_b;

var pa: vec2f = p - a;
var ba: vec2f = b - a;
var denom: f32 = max(dot(ba, ba), 1e-6);
var t: f32 = clamp(dot(pa, ba) / denom, 0.0, 1.0);
return vec2f(length(pa - ba * t), t);}
fn raySegDist(_arg_ro: vec3f,  _arg_rd: vec3f,  _arg_a: vec3f,  _arg_b: vec3f) -> vec3f {
    var ro = _arg_ro;
    var rd = _arg_rd;
    var a = _arg_a;
    var b = _arg_b;

var u: vec3f = rd;
var v: vec3f = b - a;
var w: vec3f = ro - a;
var aDot: f32 = dot(u, u);
var bDot: f32 = dot(u, v);
var cDot: f32 = dot(v, v);
var dDot: f32 = dot(u, w);
var eDot: f32 = dot(v, w);
var D: f32 = aDot * cDot - bDot * bDot;
var sc: f32;
var tc: f32;
if(D < 1e-6) {
sc =  0.0;
tc =  (select(eDot / max(cDot, 1e-6), dDot / max(bDot, 1e-6), bDot > cDot));
}
 else {
sc =  (bDot * eDot - cDot * dDot) / D;
tc =  (aDot * eDot - bDot * dDot) / D;
}
tc =  clamp(tc, 0.0, 1.0);
sc =  max(dot(a + v * tc - ro, u), 0.0);
var pRay: vec3f = ro + u * sc;
var pSeg: vec3f = a + v * tc;
return vec3f(length(pRay - pSeg), tc, sc);}
struct AnimState {
    phase: f32,
    openAmt: f32,
    blastScale: f32,
    pulse: f32,
    boltJitter: f32,
}
fn getAnim() -> AnimState {
var a: AnimState;
a.phase =  loopPhase();
a.openAmt =  clamp(u.open, 0.0, 1.0);
var breathe: f32 = 0.035 * sin(TAU * a.phase);
a.blastScale =  mix(0.58, 1.12, smoothstep(0.0, 1.0, a.openAmt)) + breathe;
a.pulse =  0.5 + 0.5 * sin(TAU * a.phase);
var frameIdx: f32 = floor(a.phase * 12.0);
a.boltJitter =  frameIdx;
return a;}
fn addPuff(d: ptr<function, f32>, seam: ptr<function, f32>,   _arg_p: vec3f,   _arg_c: vec3f,   _arg_r: f32,   _arg_k: f32) {
    var p = _arg_p;
    var c = _arg_c;
    var r = _arg_r;
    var k = _arg_k;

var dp: f32 = length(p - c) - r;
var diff: f32 = abs(*d - dp);
var nearBoth: f32 = smoothstep(0.14, 0.0, max(*d, dp) - 0.02);
var crease: f32 = smoothstep(0.09, 0.01, diff) * nearBoth;
*seam =  max(*seam, crease);
*d =  smin(*d, dp, k);}
fn addTail(d: ptr<function, f32>, seam: ptr<function, f32>,   _arg_p: vec3f,   _arg_a: vec3f,   _arg_b: vec3f,   _arg_ra: f32,   _arg_rb: f32,   _arg_k: f32) {
    var p = _arg_p;
    var a = _arg_a;
    var b = _arg_b;
    var ra = _arg_ra;
    var rb = _arg_rb;
    var k = _arg_k;

var pa: vec3f = p - a;
var ba: vec3f = b - a;
var h: f32 = clamp(dot(pa, ba) / max(dot(ba, ba), 1e-6), 0.0, 1.0);
var q: vec3f = pa - ba * h;
var r: f32 = mix(ra, rb, h);
var dp: f32 = length(q) - r;
var diff: f32 = abs(*d - dp);
var nearBoth: f32 = smoothstep(0.12, 0.0, max(*d, dp) - 0.02);
*seam =  max(*seam, smoothstep(0.07, 0.01, diff) * nearBoth);
*d =  smin(*d, dp, k);}
fn mapSmoke(_arg_p: vec3f,  _arg_anim: AnimState) -> vec2f {
    var p = _arg_p;
    var anim = _arg_anim;

if(p.y > 2.2 || p.y < -0.5) {
return vec2f(max(p.y - 2.0, -0.35 - p.y) + 0.4, 0.0);
}
var d: f32 = 1e5;
var seam: f32 = 0.0;
var sc: f32 = anim.blastScale;
var drift: f32 = 0.06 * sin(TAU * anim.phase);
var drift2: f32 = 0.05 * cos(TAU * anim.phase);
var pw: vec3f = p;
pw.x += 0.04 * sin(p.z * 2.5 + TAU * anim.phase);
pw.z += 0.04 * cos(p.x * 2.5 - TAU * anim.phase);
var ringR: f32 = 1.48 * sc;
var bl: vec3f = vec3f(-1.18 * sc, 0.24, -0.78 * sc);
addPuff(&d, &seam,  pw,  bl + vec3f(0.0, 0.05 + drift * 0.4, 0.0),  0.44 * sc,  0.14);
addPuff(&d, &seam,  pw,  bl + vec3f(-0.34 * sc, -0.02, 0.24 * sc),  0.34 * sc,  0.12);
addPuff(&d, &seam,  pw,  bl + vec3f(0.36 * sc, -0.04, -0.18 * sc),  0.30 * sc,  0.12);
var br: vec3f = vec3f(1.12 * sc, 0.22, -0.76 * sc);
addPuff(&d, &seam,  pw,  br + vec3f(0.0, 0.04 - drift * 0.4, 0.0),  0.40 * sc,  0.14);
addPuff(&d, &seam,  pw,  br + vec3f(0.32 * sc, -0.04, 0.22 * sc),  0.30 * sc,  0.12);
addPuff(&d, &seam,  pw,  br + vec3f(-0.32 * sc, -0.06, -0.16 * sc),  0.26 * sc,  0.12);
addPuff(&d, &seam,  pw,  vec3f(-0.55 * sc, 0.10, 1.22 * sc),  0.32 * sc,  0.13);
addPuff(&d, &seam,  pw,  vec3f(0.04 * sc, 0.08, 1.32 * sc),  0.34 * sc,  0.13);
addPuff(&d, &seam,  pw,  vec3f(0.62 * sc, 0.11, 1.18 * sc),  0.31 * sc,  0.13);
addPuff(&d, &seam,  pw,  vec3f(-1.05 * sc, 0.12, 0.88 * sc),  0.29 * sc,  0.12);
addPuff(&d, &seam,  pw,  vec3f(1.05 * sc, 0.12, 0.84 * sc),  0.28 * sc,  0.12);
var flBase: vec3f = vec3f(-2.35 - 0.25 * anim.openAmt, 0.46, 0.92 + drift2);
addPuff(&d, &seam,  pw,  flBase + vec3f(-0.22, 0.16, -0.12),  0.66,  0.18);
addPuff(&d, &seam,  pw,  flBase + vec3f(0.28, -0.05, 0.14),  0.50,  0.16);
addPuff(&d, &seam,  pw,  flBase + vec3f(0.68, -0.18, -0.12),  0.36,  0.14);
addPuff(&d, &seam,  pw,  flBase + vec3f(0.52, -0.16, 0.48),  0.38,  0.15);
addTail(&d, &seam,  pw,  flBase + vec3f(0.58, -0.24, 0.55),  flBase + vec3f(1.38, -0.34, 1.08),  0.26,  0.04,  0.12);
var mrBase: vec3f = vec3f(2.58 + 0.20 * anim.openAmt, 0.44, 0.15 - drift2);
addPuff(&d, &seam,  pw,  mrBase + vec3f(0.25, 0.18, -0.06),  0.62,  0.18);
addPuff(&d, &seam,  pw,  mrBase + vec3f(-0.26, -0.04, 0.16),  0.42,  0.15);
addTail(&d, &seam,  pw,  mrBase + vec3f(-0.38, -0.16, 0.16),  mrBase + vec3f(-1.05, -0.26, 0.18),  0.24,  0.04,  0.12);
var urBase: vec3f = vec3f(2.45 + 0.18 * anim.openAmt, 0.58, -1.85 + drift);
addPuff(&d, &seam,  pw,  urBase + vec3f(0.30, 0.26, -0.18),  0.72,  0.20);
addPuff(&d, &seam,  pw,  urBase + vec3f(-0.28, 0.02, 0.14),  0.48,  0.16);
addPuff(&d, &seam,  pw,  urBase + vec3f(0.15, -0.08, 0.32),  0.42,  0.15);
addTail(&d, &seam,  pw,  urBase + vec3f(-0.48, -0.18, 0.22),  urBase + vec3f(-1.35, -0.36, 0.34),  0.22,  0.035,  0.12);
d =  max(d, -p.y + 0.02);
return vec2f(d, clamp(seam, 0.0, 1.0));}
fn mapSmokeDist(_arg_p: vec3f,  _arg_anim: AnimState) -> f32 {
    var p = _arg_p;
    var anim = _arg_anim;

return mapSmoke(p, anim).x;}
fn calcSmokeNormal(_arg_p: vec3f,  _arg_anim: AnimState) -> vec3f {
    var p = _arg_p;
    var anim = _arg_anim;

const e: vec2f = vec2f(0.004, -0.004);
var n: vec3f = e.xyy * mapSmokeDist(p + e.xyy, anim)
           + e.yyx * mapSmokeDist(p + e.yyx, anim)
           + e.yxy * mapSmokeDist(p + e.yxy, anim)
           + e.xxx * mapSmokeDist(p + e.xxx, anim);
return normalize(n + vec3f(1e-6));}
struct BlastGround {
    emissive: vec3f,
    alpha: f32,
    inkMask: f32,
    floorGlow: f32,
}
fn evalGroundBlast(_arg_xz: vec2f,  _arg_anim: AnimState) -> BlastGround {
    var xz = _arg_xz;
    var anim = _arg_anim;

var res: BlastGround;
res.emissive =  vec3f(0.0);
res.alpha =  0.0;
res.inkMask =  0.0;
res.floorGlow =  0.0;
var sc: f32 = anim.blastScale;
var p: vec2f = xz / max(sc, 0.15);
var r: f32 = length(p);
var ang: f32 = atan2(p.y, p.x);
var wavePhase: f32 = anim.phase;
var r1: f32 = 0.56 + 0.03 * sin(TAU * wavePhase);
var r2: f32 = 0.88 + 0.035 * sin(TAU * wavePhase - 0.9);
var r3: f32 = 1.18 + 0.03 * sin(TAU * wavePhase - 1.8);
var r4: f32 = 1.38 + 0.025 * sin(TAU * wavePhase - 2.6);
var ringWob: f32 = 0.012 * sin(ang * 7.0 + TAU * wavePhase) + 0.008 * cos(ang * 13.0);
var d1: f32 = abs(r - r1 + ringWob * 0.6);
var d2: f32 = abs(r - r2 - ringWob * 0.8);
var d3: f32 = abs(r - r3 + ringWob * 0.7);
var d4: f32 = abs(r - r4 - ringWob * 0.5);
var ringCore: f32 = 0.0;
ringCore =  max(ringCore, 1.0 - smoothstep(0.018, 0.030, d1));
ringCore =  max(ringCore, 1.0 - smoothstep(0.024, 0.038, d2));
ringCore =  max(ringCore, 1.0 - smoothstep(0.016, 0.028, d3));
ringCore =  max(ringCore, 1.0 - smoothstep(0.044, 0.062, d4));
var ringGlow: f32 = 0.0;
ringGlow =  max(ringGlow, 1.0 - smoothstep(0.026, 0.085, d1));
ringGlow =  max(ringGlow, 1.0 - smoothstep(0.034, 0.105, d2));
ringGlow =  max(ringGlow, 1.0 - smoothstep(0.024, 0.075, d3));
ringGlow =  max(ringGlow, 1.0 - smoothstep(0.056, 0.155, d4));
var pulseR: f32 = mix(0.25, 1.50, fract(wavePhase * 2.0));
var pulseBand: f32 = exp(-pow((r - pulseR) * 5.0, 2.0)) * smoothstep(1.58, 1.28, r);
var outerInk: f32 = smoothstep(0.11, 0.06, abs(r - (r4 + 0.095)));
var spikeCore: f32 = 0.0;
var spikeGlow: f32 = 0.0;
var spikeInk: f32 = 0.0;
const NUM_SPIKES: i32 = 10;
for(var i: i32 = 0; i < NUM_SPIKES; i = i + 1) {
var fi: f32 = f32(i);
var baseAng: f32 = fi * (TAU / f32(NUM_SPIKES)) + 0.18 * sin(fi * 2.7) + 0.16;
var ca: f32 = cos(baseAng);
var sa: f32 = sin(baseAng);
var lx: f32 = p.x * ca + p.y * sa;
var ly: f32 = -p.x * sa + p.y * ca;
var spikeLen: f32 = mix(1.88, 2.38, hash11(fi * 7.31 + 1.2));
if(i == 2) { spikeLen =  2.52; }
spikeLen += 0.08 * sin(TAU * wavePhase + fi * 1.7);
var startR: f32 = 1.18;
var t: f32 = (lx - startR) / max(spikeLen - startR, 0.1);
if(t > -0.08 && t < 1.08) {
var tClamped: f32 = clamp(t, 0.0, 1.0);
var baseW: f32 = mix(0.115, 0.155, hash11(fi * 3.1 + 4.0));
var notch: f32 = 1.0 - 0.35 * exp(-pow((tClamped - 0.14) * 14.0, 2.0));
var halfW: f32 = baseW * pow(max(1.0 - tClamped, 0.0), 1.15) * notch;
halfW *= smoothstep(-0.06, 0.08, t);
var dSpike: f32 = abs(ly) - halfW;
var tipMask: f32 = smoothstep(1.03, 0.96, t) * smoothstep(-0.06, 0.04, t);
var scMask: f32 = (1.0 - smoothstep(-0.012, 0.008, dSpike)) * tipMask;
var sgMask: f32 = (1.0 - smoothstep(0.005, 0.068, dSpike)) * tipMask;
var siMask: f32 = smoothstep(0.075, 0.035, abs(dSpike - 0.045)) * smoothstep(0.02, 0.15, t) * tipMask;
spikeCore =  max(spikeCore, scMask);
spikeGlow =  max(spikeGlow, sgMask);
spikeInk =  max(spikeInk, siMask * 0.75);
}
}
for(var i: i32 = 0; i < 8; i = i + 1) {
var fi: f32 = f32(i);
var baseAng: f32 = (fi + 0.5) * (TAU / 8.0) + 0.25 * cos(fi * 4.1);
var ca: f32 = cos(baseAng);
var sa: f32 = sin(baseAng);
var lx: f32 = p.x * ca + p.y * sa;
var ly: f32 = -p.x * sa + p.y * ca;
var t: f32 = (lx - 1.32) / 0.42;
if(t > 0.0 && t < 1.0) {
var halfW: f32 = 0.035 * (1.0 - t);
var dMini: f32 = abs(ly) - halfW;
spikeCore =  max(spikeCore, 1.0 - smoothstep(-0.004, 0.008, dMini));
spikeGlow =  max(spikeGlow, 1.0 - smoothstep(0.004, 0.035, dMini));
}
}
var starRays: f32 = 0.28
                   + 0.22 * pow(0.5 + 0.5 * sin(ang * 9.0 + 0.4), 3.0)
                   + 0.18 * pow(0.5 + 0.5 * sin(ang * 15.0 - 1.2 + TAU * wavePhase * 0.0), 4.0)
                   + 0.10 * sin(ang * 5.0 + 2.1);
starRays *= (0.94 + 0.10 * anim.pulse);
var dStar: f32 = r - starRays;
var centerCore: f32 = 1.0 - smoothstep(-0.03, 0.02, dStar);
var centerGlow: f32 = 1.0 - smoothstep(0.01, 0.19, dStar);
var boltCore: f32 = 0.0;
var boltGlow: f32 = 0.0;
const NUM_BOLTS: i32 = 6;
for(var i: i32 = 0; i < NUM_BOLTS; i = i + 1) {
var fi: f32 = f32(i);
var bAng: f32 = fi * (TAU / f32(NUM_BOLTS)) + 0.35 + 0.22 * sin(fi * 3.7);
var ca: f32 = cos(bAng);
var sa: f32 = sin(bAng);
var lx: f32 = p.x * ca + p.y * sa;
var ly: f32 = -p.x * sa + p.y * ca;
if(lx > 0.12 && lx < 1.85) {
var segPos: f32 = lx * 4.2;
var segIdx: f32 = floor(segPos);
var segF: f32 = fract(segPos);
var j0: f32 = (hash11(segIdx * 13.7 + fi * 41.3 + anim.boltJitter * 0.17) - 0.5) * 0.26;
var j1: f32 = (hash11((segIdx + 1.0) * 13.7 + fi * 41.3 + anim.boltJitter * 0.17) - 0.5) * 0.26;
var zigY: f32 = mix(j0, j1, segF) * smoothstep(0.12, 0.45, lx) * smoothstep(1.85, 1.45, lx);
var dBolt: f32 = abs(ly - zigY);
var thick: f32 = mix(0.024, 0.008, lx / 1.85);
boltCore =  max(boltCore, 1.0 - smoothstep(thick * 0.5, thick * 1.4, dBolt));
boltGlow =  max(boltGlow, 1.0 - smoothstep(thick, thick * 4.5, dBolt));
}
}
var sparkMask: f32 = 0.0;
for(var i: i32 = 0; i < 8; i = i + 1) {
var fi: f32 = f32(i);
var sAng: f32 = fi * (TAU / 8.0) + 0.65;
var ca: f32 = cos(sAng);
var sa: f32 = sin(sAng);
var lx: f32 = p.x * ca + p.y * sa;
var ly: f32 = -p.x * sa + p.y * ca;
var travel: f32 = fract(wavePhase + hash11(fi * 5.9));
var sr: f32 = mix(1.52, 2.15, travel);
var sd: vec2f = segDist2D(vec2f(lx, ly), vec2f(sr, 0.0), vec2f(sr + 0.18, 0.0));
var fade: f32 = smoothstep(0.0, 0.15, travel) * smoothstep(1.0, 0.65, travel);
sparkMask =  max(sparkMask, (1.0 - smoothstep(0.008, 0.022, sd.x)) * fade);
}
var totalCore: f32 = clamp(max(max(ringCore, spikeCore), max(centerCore, max(boltCore, sparkMask))), 0.0, 1.0);
var totalGlow: f32 = clamp(max(max(ringGlow, spikeGlow), max(centerGlow, boltGlow)), 0.0, 1.0);
var glowCol: vec3f = mix(COL_MAGENTA_DEEP, COL_MAGENTA_HOT, smoothstep(0.15, 0.65, totalGlow));
glowCol =  mix(glowCol, COL_MAGENTA_NEON, smoothstep(0.55, 0.92, totalGlow));
var coreCol: vec3f = mix(glowCol, COL_WHITE_CORE, smoothstep(0.25, 0.72, totalCore));
var energyBoost: f32 = 1.35 + 0.25 * pulseBand + 0.20 * centerCore;
res.emissive =  coreCol * energyBoost * max(totalGlow, totalCore);
res.alpha =  clamp(max(totalCore, totalGlow * 0.92), 0.0, 1.0);
res.inkMask =  clamp(max(outerInk, spikeInk) * (1.0 - totalGlow * 0.85), 0.0, 1.0);
var rawGlow: f32 = exp(-r * 0.78) * 1.15 + 0.35 * exp(-abs(r - r4) * 2.4);
var qGlow: f32 = floor(clamp(rawGlow, 0.0, 1.0) * 3.5) / 3.5;
res.floorGlow =  mix(rawGlow, qGlow, 0.65);
return res;}
fn evalVerticalLightning(_arg_ro: vec3f,  _arg_rd: vec3f,  _arg_maxT: f32,  _arg_anim: AnimState) -> vec4f {
    var ro = _arg_ro;
    var rd = _arg_rd;
    var maxT = _arg_maxT;
    var anim = _arg_anim;

var j: f32 = anim.boltJitter;
var sway: f32 = 0.06 * sin(TAU * anim.phase);
var flick1: f32 = (hash11(j * 3.7 + 1.1) - 0.5) * 0.08;
var flick2: f32 = (hash11(j * 5.3 + 2.7) - 0.5) * 0.08;
var flick3: f32 = (hash11(j * 7.1 + 4.3) - 0.5) * 0.06;
var pts: array<vec3f, 6>;
pts[0] =  vec3f(0.00, 0.02, 0.00);
pts[1] =  vec3f(0.07 + sway + flick1, 0.52, -0.04);
pts[2] =  vec3f(-0.08 - sway + flick2, 1.04, 0.05);
pts[3] =  vec3f(0.16 + sway + flick3, 1.56, -0.05);
pts[4] =  vec3f(-0.09 + flick1 * 0.7, 2.12, 0.03);
pts[5] =  vec3f(0.02, 2.82, 0.00);
var coreMask: f32 = 0.0;
var glowMask: f32 = 0.0;
var hitT: f32 = maxT;
for(var i: i32 = 0; i < 5; i = i + 1) {
var dInfo: vec3f = raySegDist(ro, rd, pts[i], pts[i + 1]);
var dist: f32 = dInfo.x;
var segT: f32 = dInfo.y;
var rayT: f32 = dInfo.z;
if(rayT < maxT && rayT > 0.05) {
var hFrac: f32 = (f32(i) + segT) / 5.0;
var baseRad: f32 = mix(0.085, 0.008, pow(hFrac, 0.85));
var elbow: f32 = 1.0 + 0.25 * exp(-pow((segT - 0.5) * 4.0, 2.0)) * (1.0 - hFrac);
var rad: f32 = baseRad * elbow;
var c: f32 = 1.0 - smoothstep(rad * 0.55, rad * 1.15, dist);
var g: f32 = 1.0 - smoothstep(rad * 1.05, rad * 3.20, dist);
if(g > glowMask) { hitT =  min(hitT, rayT); }
coreMask =  max(coreMask, c);
glowMask =  max(glowMask, g);
}
}
var f1a: vec3f = pts[1];
var f1b: vec3f = pts[1] + vec3f(0.24, 0.38, 0.08);
var f1c: vec3f = f1b + vec3f(-0.06, 0.34, -0.05);
var f2a: vec3f = pts[2];
var f2b: vec3f = pts[2] + vec3f(-0.26, 0.34, -0.06);
var f2c: vec3f = f2b + vec3f(-0.10, 0.36, 0.08);
var f3a: vec3f = pts[3];
var f3b: vec3f = pts[3] + vec3f(-0.22, -0.26, 0.06);
var forksA: array<vec3f, 5>;
var forksB: array<vec3f, 5>;
forksA[0] =  f1a;
forksB[0] =  f1b;
forksA[1] =  f1b;
forksB[1] =  f1c;
forksA[2] =  f2a;
forksB[2] =  f2b;
forksA[3] =  f2b;
forksB[3] =  f2c;
forksA[4] =  f3a;
forksB[4] =  f3b;
for(var i: i32 = 0; i < 5; i = i + 1) {
var dInfo: vec3f = raySegDist(ro, rd, forksA[i], forksB[i]);
if(dInfo.z < maxT && dInfo.z > 0.05) {
var rad: f32 = mix(0.016, 0.004, dInfo.y);
coreMask =  max(coreMask, 1.0 - smoothstep(rad * 0.5, rad * 1.2, dInfo.x));
glowMask =  max(glowMask, 1.0 - smoothstep(rad, rad * 3.8, dInfo.x));
}
}
for(var i: i32 = 0; i < 6; i = i + 1) {
var fi: f32 = f32(i);
var a: f32 = fi * 1.15 + 0.4;
var radR: f32 = mix(0.32, 0.58, hash11(fi * 9.3 + 1.0));
var rise: f32 = fract(anim.phase + hash11(fi * 4.7));
var y0: f32 = mix(0.55, 2.05, rise);
var sa: vec3f = vec3f(cos(a) * radR, y0, sin(a) * radR * 0.55);
var sb: vec3f = sa + vec3f(cos(a) * 0.05, 0.22, sin(a) * 0.03);
var dInfo: vec3f = raySegDist(ro, rd, sa, sb);
if(dInfo.z < maxT && dInfo.z > 0.05) {
var fade: f32 = smoothstep(0.0, 0.15, rise) * smoothstep(1.0, 0.7, rise);
var sc: f32 = (1.0 - smoothstep(0.006, 0.015, dInfo.x)) * fade;
var sg: f32 = (1.0 - smoothstep(0.012, 0.045, dInfo.x)) * fade;
coreMask =  max(coreMask, sc);
glowMask =  max(glowMask, sg);
}
}
var boltCol: vec3f = mix(COL_MAGENTA_HOT * 1.35, COL_MAGENTA_NEON * 1.55, smoothstep(0.25, 0.8, glowMask));
boltCol =  mix(boltCol, COL_WHITE_CORE * 1.75, smoothstep(0.18, 0.72, coreMask));
var alpha: f32 = clamp(max(coreMask, glowMask * 0.95), 0.0, 1.0);
return vec4f(boltCol * alpha, alpha);}
fn shadeArenaFloor(_arg_p: vec3f,  _arg_rd: vec3f,  _arg_anim: AnimState,  _arg_lightDir: vec3f) -> vec3f {
    var p = _arg_p;
    var rd = _arg_rd;
    var anim = _arg_anim;
    var lightDir = _arg_lightDir;

var gPos: vec2f = rot2(0.32) * p.xz;
var tileScale: vec2f = vec2f(1.45, 1.45);
var cellId: vec2f = floor(gPos / tileScale);
var cellUv: vec2f = fract(gPos / tileScale) - 0.5;
var edgeDist: vec2f = 0.5 - abs(cellUv);
var minEdge: f32 = min(edgeDist.x, edgeDist.y);
var groutWidth: f32 = 0.022;
var groutInk: f32 = 1.0 - smoothstep(groutWidth * 0.75, groutWidth * 1.35, minEdge);
var bevelEdge: f32 = smoothstep(groutWidth * 1.2, groutWidth * 2.2, minEdge)
                    * (1.0 - smoothstep(groutWidth * 2.2, groutWidth * 4.0, minEdge));
var tileVar: f32 = (hash21(cellId) - 0.5) * 0.022;
var grunge: f32 = fbm2(gPos * 3.8);
var grungeQ: f32 = floor(grunge * 3.0) / 3.0;
var floorCol: vec3f = COL_FLOOR_BASE + vec3f(tileVar) + (grungeQ - 0.5) * vec3f(0.018, 0.019, 0.024);
floorCol += bevelEdge * vec3f(0.025, 0.028, 0.038);
var arenaR: f32 = length(p.xz);
var rimInner: f32 = 4.35;
var rimOuter: f32 = 4.75;
if(arenaR > rimInner - 0.15) {
var rimBand: f32 = smoothstep(rimInner - 0.04, rimInner + 0.02, arenaR)
                      * (1.0 - smoothstep(rimOuter - 0.02, rimOuter + 0.04, arenaR));
var rimAng: f32 = atan2(p.z, p.x);
var panelSeg: f32 = fract(rimAng * 12.0 / TAU);
var panelSeam: f32 = 1.0 - smoothstep(0.03, 0.06, min(panelSeg, 1.0 - panelSeg));
var litPanel: f32 = step(0.18, hash11(floor(rimAng * 12.0 / TAU) * 7.3 + 2.0));
var rimCol: vec3f = mix(vec3f(0.11, 0.12, 0.16), COL_ARENA_TRIM * 0.85, litPanel);
rimCol =  mix(rimCol, COL_INK, panelSeam * 0.9);
floorCol =  mix(floorCol, rimCol, rimBand);
var curbInk: f32 = (1.0 - smoothstep(0.02, 0.05, abs(arenaR - rimInner)))
                      + (1.0 - smoothstep(0.02, 0.05, abs(arenaR - rimOuter)));
floorCol =  mix(floorCol, COL_INK, clamp(curbInk, 0.0, 1.0));
var beyond: f32 = smoothstep(rimOuter, rimOuter + 0.15, arenaR);
floorCol =  mix(floorCol, COL_FLOOR_DARK, beyond);
}
var insideArena: f32 = 1.0 - smoothstep(rimInner - 0.05, rimInner + 0.02, arenaR);
floorCol =  mix(floorCol, COL_INK, groutInk * insideArena * 0.92);
if(u.light_mode == 2) {
floorCol *= vec3f(0.92, 1.00, 1.18);
}
var shPos: vec3f = p + vec3f(lightDir.x * 0.18, 0.18, lightDir.z * 0.18);
var dSmoke: f32 = mapSmokeDist(shPos, anim);
var dropShadow: f32 = 1.0 - smoothstep(0.02, 0.16, dSmoke);
floorCol =  mix(floorCol, COL_INK * 1.15, dropShadow * 0.78);
var blast: BlastGround = evalGroundBlast(p.xz, anim);
var emitScale: f32 = select(1.0, 0.38, (u.light_mode == 1));
var bounceCol: vec3f = mix(COL_MAGENTA_DEEP, COL_MAGENTA_HOT, 0.6) * blast.floorGlow * 0.42 * emitScale;
var neonGrout: f32 = groutInk * insideArena * smoothstep(2.6, 1.2, arenaR) * 0.55 * emitScale;
floorCol += bounceCol * (1.0 - dropShadow * 0.5) + COL_MAGENTA_HOT * neonGrout * 0.35;
floorCol =  mix(floorCol, COL_INK, blast.inkMask * 0.85);
floorCol =  mix(floorCol, blast.emissive * mix(0.55, 1.0, emitScale), blast.alpha);
var distFade: f32 = smoothstep(5.5, 12.5, length(p.xz));
var farBg: vec3f = vec3f(0.042, 0.040, 0.062);
floorCol =  mix(floorCol, farBg, distFade);
return floorCol;}
fn shadeSmoke(_arg_p: vec3f,  _arg_N: vec3f,  _arg_V: vec3f,  _arg_crease: f32,  _arg_anim: AnimState,  _arg_keyDir: vec3f) -> vec3f {
    var p = _arg_p;
    var N = _arg_N;
    var V = _arg_V;
    var crease = _arg_crease;
    var anim = _arg_anim;
    var keyDir = _arg_keyDir;

var toCenter: vec3f = vec3f(0.0, 0.35, 0.0) - p;
var distCenter: f32 = length(toCenter);
var blastDir: vec3f = toCenter / max(distCenter, 1e-5);
var ndlKey: f32 = dot(N, keyDir);
var ndlBlast: f32 = dot(N, blastDir);
var blastAtten: f32 = 1.0 / (1.0 + 0.18 * distCenter * distCenter);
var lit: f32 = ndlKey * 0.55 + ndlBlast * blastAtten * 0.85 + 0.25;
var band1: f32 = smoothstep(0.14, 0.18, lit);
var band2: f32 = smoothstep(0.54, 0.59, lit);
var col: vec3f = mix(COL_SMOKE_SHAD, COL_SMOKE_MID, band1);
col =  mix(col, COL_SMOKE_LIT, band2);
if(u.light_mode == 2) {
col =  mix(col, col * vec3f(0.84, 0.96, 1.22), 0.7);
}
var ndv: f32 = clamp(dot(N, V), 0.0, 1.0);
var fresnel: f32 = 1.0 - ndv;
var rimScale: f32 = select(0.85, 0.25, (u.light_mode == 1));
var blastRim: f32 = smoothstep(0.45, 0.75, fresnel) * smoothstep(0.05, 0.45, ndlBlast) * blastAtten;
col =  mix(col, COL_SMOKE_RIM * 1.15, clamp(blastRim * rimScale, 0.0, 0.85));
var inkFresnel: f32 = smoothstep(0.27, 0.17, ndv);
var inkCrease: f32 = smoothstep(0.42, 0.72, crease) * 0.92;
var inkMask: f32 = clamp(max(inkFresnel, inkCrease), 0.0, 1.0);
col =  mix(col, COL_INK, inkMask);
return col;}
fn setupCamera(ro: ptr<function, vec3f>, ta: ptr<function, vec3f>, fl: ptr<function, f32>,   _arg_anim: AnimState) {
    var anim = _arg_anim;

if(u.cam_mode == 1) {
*ro =  vec3f(0.45, 1.42, 3.95);
*ta =  vec3f(0.00, 0.62, 0.00);
*fl =  1.45;
}
 else if(u.cam_mode == 2) {
*ro =  vec3f(0.00, 5.10, 1.55);
*ta =  vec3f(0.00, 0.05, 0.10);
*fl =  1.60;
}
 else if(u.cam_mode == 3) {
var a: f32 = TAU * anim.phase * 0.5 - 0.35;
*ro =  vec3f(sin(a) * 3.85, 2.75, cos(a) * 3.85);
*ta =  vec3f(0.00, 0.38, 0.00);
*fl =  1.55;
}
 else {
*ro =  vec3f(0.00, 3.12, 3.62);
*ta =  vec3f(0.00, 0.34, 0.05);
*fl =  1.56;
}}
fn stylizedTonemap(_arg_c: vec3f) -> vec3f {
    var c = _arg_c;

c =  max(c, vec3f(0.0));
if(u.light_mode == 1) {
var lum: f32 = dot(c, vec3f(0.2126, 0.7152, 0.0722));
c =  vec3f(lum);
}
var mapped: vec3f = (c * (2.51 * c + 0.03)) / (c * (2.43 * c + 0.59) + 0.14);
mapped =  mapped * 0.965;
var srgb: vec3f = pow(clamp(mapped, vec3f(0.0), vec3f(0.98)), vec3f(1.0 / 2.2));
var inkFloor: vec3f = select(vec3f(0.032, 0.030, 0.044), vec3f(0.036), (u.light_mode == 1));
srgb =  max(srgb, inkFloor);
if(u.light_mode == 1) {
srgb =  vec3f(dot(srgb, vec3f(0.2126, 0.7152, 0.0722)));
}
return clamp(srgb, vec3f(0.0), vec3f(0.985));}
@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
var res: vec2f = max(vec2f(u.res), vec2f(1.0));
var uv: vec2f = (vec2f(frag_coord.x, u.res.y - frag_coord.y) - 0.5 * res) / min(res.x, res.y);
var anim: AnimState = getAnim();
var ro: vec3f;
var ta: vec3f;
var fl: f32;
setupCamera(&ro, &ta, &fl,  anim);
var ww: vec3f = normalize(ta - ro);
var uu: vec3f = normalize(cross(ww, vec3f(0.0, 1.0, 0.0)));
var vv: vec3f = cross(uu, ww);
var rd: vec3f = normalize(uv.x * uu + uv.y * vv + fl * ww);
var keyDir: vec3f = normalize(vec3f(-0.35, 0.85, 0.40));
if(u.light_mode == 1) {
keyDir =  normalize(vec3f(0.45, 0.78, 0.42));
}
 else if(u.light_mode == 2) {
keyDir =  normalize(vec3f(-0.62, 0.65, -0.44));
}
var skyGrad: f32 = clamp(rd.y * 1.5 + 0.35, 0.0, 1.0);
var col: vec3f = mix(vec3f(0.042, 0.040, 0.062), vec3f(0.022, 0.020, 0.036), skyGrad);
var bgGlow: f32 = exp(-length(uv - vec2f(0.0, 0.10)) * 2.2) * (select(0.12, 0.03, (u.light_mode == 1)));
col += COL_MAGENTA_DEEP * bgGlow;
var tFloor: f32 = 1e5;
if(rd.y < -1e-4) {
var tf: f32 = -ro.y / rd.y;
if(tf > 0.0 && tf < 30.0) {
tFloor =  tf;
var pFloor: vec3f = ro + rd * tFloor;
col =  shadeArenaFloor(pFloor, rd, anim, keyDir);
}
}
var tMax: f32 = min(tFloor, 14.0);
var t: f32 = 0.25;
var hitSmoke: bool = false;
var pHit: vec3f = vec3f(0.0);
var hitCrease: f32 = 0.0;
var minRatio: f32 = 1e5;
var prevD: f32 = 1e5;
for(var i: i32 = 0; i < 68; i = i + 1) {
if(t > tMax) { break; }
var p: vec3f = ro + rd * t;
var m: vec2f = mapSmoke(p, anim);
var d: f32 = m.x;
if(d > prevD && t > 0.5) {
minRatio =  min(minRatio, prevD / t);
}
prevD =  d;
if(d < 0.0035) {
hitSmoke =  true;
pHit =  p;
hitCrease =  m.y;
break;
}
t += max(d * 0.85, 0.015);
}
var sceneDepth: f32 = tFloor;
if(hitSmoke) {
sceneDepth =  t;
var N: vec3f = calcSmokeNormal(pHit, anim);
var smokeCol: vec3f = shadeSmoke(pHit, N, -rd, hitCrease, anim, keyDir);
var edgeKiss: f32 = smoothstep(0.28, 0.02, pHit.y) * smoothstep(2.0, 1.2, length(pHit.xz));
smokeCol += COL_MAGENTA_HOT * edgeKiss * (select(0.28, 0.06, (u.light_mode == 1)));
col =  smokeCol;
}
 else if(minRatio < 0.011) {
var outlineMask: f32 = 1.0 - smoothstep(0.004, 0.011, minRatio);
col =  mix(col, COL_INK, outlineMask * 0.90);
}
var bolt: vec4f = evalVerticalLightning(ro, rd, sceneDepth + 0.35, anim);
var boltScale: f32 = select(1.0, 0.55, (u.light_mode == 1));
var boltRgb: vec3f = bolt.rgb * boltScale;
col =  mix(col, col + boltRgb, clamp(bolt.a, 0.0, 1.0));
col =  mix(col, boltRgb, smoothstep(0.65, 0.95, bolt.a));
var vig: f32 = 1.0 - 0.18 * dot(uv, uv);
col *= clamp(vig, 0.72, 1.0);
return vec4f(stylizedTonemap(col), 1.0);}
