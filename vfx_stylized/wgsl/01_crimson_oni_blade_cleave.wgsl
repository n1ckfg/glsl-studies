// Ported from vfx_stylized/lib/01_crimson_oni_blade_cleave.glsl by tools/wgsl mechanical translation + manual review.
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
const COL_FLOOR: vec3f = vec3f(0.0040,  0.0052,  0.0095);
const COL_GROUT: vec3f = vec3f(0.00022,  0.00022,  0.00028);
const COL_INK: vec3f = vec3f(0.00020,  0.00018,  0.00026);
const COL_BLOOD_DARK: vec3f = vec3f(0.0065,  0.0003,  0.0006);
const COL_CRIMSON_MID: vec3f = vec3f(0.320,   0.0022,  0.0045);
const COL_VERMILION: vec3f = vec3f(0.860,   0.0110,  0.0160);
const COL_HOT_EDGE: vec3f = vec3f(1.18,    1.06,    1.02);
const COL_GOLD_LIT: vec3f = vec3f(0.720,   0.390,   0.072);
const COL_GOLD_SHAD: vec3f = vec3f(0.175,   0.062,   0.011);
const COL_SMOKE_LIT: vec3f = vec3f(0.540,   0.435,   0.385);
const COL_SMOKE_SHAD: vec3f = vec3f(0.165,   0.120,   0.112);
const MAT_FLOOR: f32 = 1.0;
const MAT_BLADE: f32 = 2.0;
const MAT_TSUKA: f32 = 3.0;
const MAT_GOLD: f32 = 4.0;
const MAT_SMOKE: f32 = 5.0;
const MAT_DIAMOND: f32 = 6.0;
const MAT_RIM: f32 = 7.0;
fn loopPhase() -> f32 {
return fract(u.time / 3.0);}
fn rot2(_arg_a: f32) -> mat2x2f {
    var a = _arg_a;

var c: f32 = cos(a);
var s: f32 = sin(a);
return mat2x2f(c, -s, s, c);}
fn hash21(_arg_p: vec2f) -> f32 {
    var p = _arg_p;

p =  fract(p * vec2f(234.34, 435.345));
p += dot(p, p + 34.23);
return fract(p.x * p.y);}
fn noise2(_arg_p: vec2f) -> f32 {
    var p = _arg_p;

var i: vec2f = floor(p);
var f: vec2f = fract(p);
f =  f * f * (3.0 - 2.0 * f);
var a: f32 = hash21(i);
var b: f32 = hash21(i + vec2f(1.0, 0.0));
var c: f32 = hash21(i + vec2f(0.0, 1.0));
var d: f32 = hash21(i + vec2f(1.0, 1.0));
return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);}
fn smin(_arg_a: f32,  _arg_b: f32,  _arg_k: f32) -> f32 {
    var a = _arg_a;
    var b = _arg_b;
    var k = _arg_k;

var h: f32 = max(k - abs(a - b), 0.0) / max(k, 1e-4);
return min(a, b) - h * h * k * 0.25;}
fn opU(_arg_a: vec2f,  _arg_b: vec2f) -> vec2f {
    var a = _arg_a;
    var b = _arg_b;

return select(b, a, (a.x < b.x));}
fn sdSegment2(_arg_p: vec2f,  _arg_a: vec2f,  _arg_b: vec2f) -> f32 {
    var p = _arg_p;
    var a = _arg_a;
    var b = _arg_b;

var pa: vec2f = p - a;
var ba: vec2f = b - a;
var h: f32 = clamp(dot(pa, ba) / max(dot(ba, ba), 1e-5), 0.0, 1.0);
return length(pa - ba * h);}
fn sdCapsule(_arg_p: vec3f,  _arg_a: vec3f,  _arg_b: vec3f,  _arg_r: f32) -> f32 {
    var p = _arg_p;
    var a = _arg_a;
    var b = _arg_b;
    var r = _arg_r;

var pa: vec3f = p - a;
var ba: vec3f = b - a;
var h: f32 = clamp(dot(pa, ba) / max(dot(ba, ba), 1e-5), 0.0, 1.0);
return length(pa - ba * h) - r;}
fn sdBox(_arg_p: vec3f,  _arg_b: vec3f) -> f32 {
    var p = _arg_p;
    var b = _arg_b;

var q: vec3f = abs(p) - b;
return length(max(q, vec3f(0.0))) + min(max(q.x, max(q.y, q.z)), 0.0);}
fn sdDiamond(_arg_p: vec3f,  _arg_s: vec3f) -> f32 {
    var p = _arg_p;
    var s = _arg_s;

var q: vec3f = abs(p) / s;
var m: f32 = q.x + q.y + q.z - 1.0;
return m * min(s.x, min(s.y, s.z)) * 0.57735;}
fn toCleaveLocal(_arg_p: vec3f) -> vec3f {
    var p = _arg_p;

var ph: f32 = loopPhase();
var sweep: f32 = sin(ph * TAU) * 0.055;
var bob: f32 = sin(ph * TAU) * 0.025;
var q: vec3f = p - vec3f(0.30, 0.86 + bob, 0.05);
let _tmp0: vec2f = rot2(-0.12 + sweep * 0.35) * q.xz;
q = vec3f(_tmp0.x, q.y, _tmp0.y);
let _tmp1: vec2f = rot2(0.52) * q.yz;
q = vec3f(q.x, _tmp1.x, _tmp1.y);
let _tmp2: vec2f = rot2(0.08 + sweep) * q.xy;
q = vec3f(_tmp2.x, _tmp2.y, q.z);
return q;}
fn jaggedEdgeSDF(_arg_uArc: f32) -> f32 {
    var uArc = _arg_uArc;

var ph: f32 = loopPhase();
var flow: f32 = uArc * 7.0 - ph * 2.0;
var w1: f32 = sin(flow * TAU) * 0.5 + 0.5;
var w2: f32 = sin(flow * TAU * 2.0 + 1.1) * 0.5 + 0.5;
var spike: f32 = pow(w1, 2.2) * 0.075 + pow(w2, 2.6) * 0.042;
var crestBoost: f32 = 1.0 + 0.65 * exp(-pow((uArc - 0.72) / 0.20, 2.0));
var env: f32 = smoothstep(0.04, 0.18, uArc) * smoothstep(1.0, 0.85, uArc);
return spike * crestBoost * env;}
fn jaggedEdgeGraphic(_arg_uArc: f32) -> f32 {
    var uArc = _arg_uArc;

var ph: f32 = loopPhase();
var flow: f32 = uArc * 9.0 - ph * 3.0;
var s1: f32 = abs(fract(flow) - 0.20);
var s2: f32 = abs(fract(flow * 1.65 + 0.41) - 0.18);
var spike: f32 = smoothstep(0.34, 0.0, s1) * 0.16 + smoothstep(0.28, 0.0, s2) * 0.09;
var crestBoost: f32 = 1.0 + 0.75 * exp(-pow((uArc - 0.72) / 0.18, 2.0));
var env: f32 = smoothstep(0.03, 0.15, uArc) * smoothstep(1.0, 0.86, uArc);
return spike * crestBoost * env;}
fn evalCleaveArc(_arg_p2: vec2f, uArc: ptr<function, f32>, vRadial: ptr<function, f32>, d2d: ptr<function, f32>) {
    var p2 = _arg_p2;

var openAmt: f32 = clamp(u.open, 0.0, 1.0);
var cOut: vec2f = vec2f(0.42, -0.04);
var dOut: vec2f = p2 - cOut;
var rOut: f32 = length(dOut);
var ang: f32 = atan2(dOut.y, dOut.x);
if(ang < 0.35) { ang += TAU; }
var angStart: f32 = 1.22;
var angEnd: f32 = 4.20 + 0.14 * openAmt;
var angSpan: f32 = angEnd - angStart;
*uArc =  clamp((ang - angStart) / angSpan, 0.0, 1.0);
var R_base: f32 = 1.36 + 0.20 * openAmt;
var jag: f32 = jaggedEdgeSDF(*uArc);
var R_out: f32 = R_base + jag - 0.05 * smoothstep(0.84, 1.0, *uArc);
var bellyWidth: f32 = 0.50 + 0.18 * openAmt;
var taper: f32 = sin(*uArc * PI);
var widthAtU: f32 = mix(0.045, bellyWidth, pow(max(taper, 0.0), 0.70));
widthAtU *= smoothstep(1.005, 0.90, *uArc) * 0.92 + 0.08;
widthAtU =  max(widthAtU, 0.105 * smoothstep(0.18, 0.0, *uArc));
var R_in: f32 = R_out - widthAtU;
var dRad: f32 = max(rOut - R_out, R_in - rOut);
var dAngStart: f32 = (angStart - ang) * max(rOut, 0.35);
var dAngEnd: f32 = (ang - angEnd) * max(rOut, 0.35);
var dAng: f32 = max(dAngStart, dAngEnd);
*d2d =  max(dRad, dAng);
*vRadial =  clamp((rOut - R_in) / max(R_out - R_in, 1e-4), 0.0, 1.0);}
fn mapHilt(_arg_q: vec3f) -> vec2f {
    var q = _arg_q;

var openAmt: f32 = clamp(u.open, 0.0, 1.0);
var R_base: f32 = 1.36 + 0.20 * openAmt;
var angStart: f32 = 1.22;
var anchor2: vec2f = vec2f(0.42, -0.04) + (R_base - 0.055) * vec2f(cos(angStart), sin(angStart));
var tang: vec2f = normalize(vec2f(sin(angStart), -cos(angStart)));
var norm: vec2f = vec2f(-tang.y, tang.x);
var rel: vec3f = q - vec3f(anchor2, 0.0);
var h: vec3f = vec3f(dot(rel.xy, tang), dot(rel.xy, norm), rel.z);
var res: vec2f = vec2f(1e5, MAT_GOLD);
var hb: vec3f = h - vec3f(0.06, 0.0, 0.0);
var dHabaki: f32 = sdBox(hb, vec3f(0.08, 0.056, 0.042)) - 0.008;
res =  opU(res, vec2f(dHabaki, MAT_GOLD));
var tb: vec3f = h - vec3f(0.155, 0.0, 0.0);
var tYZ: vec2f = vec2f(tb.y * 0.85, tb.z * 1.12);
var tAng: f32 = atan2(tYZ.y, tYZ.x);
var lobe: f32 = 0.018 * cos(tAng * 4.0);
var dTsuba: f32 = max(abs(tb.x) - 0.030, length(tYZ) - (0.155 + lobe)) - 0.008;
res =  opU(res, vec2f(dTsuba, MAT_GOLD));
var tsukaLen: f32 = 0.80;
var ts: vec3f = h - vec3f(0.18 + tsukaLen * 0.5, 0.0, 0.0);
ts.y += 0.028 * (ts.x * ts.x);
var tsOval: vec3f = vec3f(ts.x, ts.y * 0.88, ts.z * 1.25);
var dTsukaCore: f32 = sdCapsule(tsOval, vec3f(-tsukaLen * 0.5, 0.0, 0.0), vec3f(tsukaLen * 0.5, 0.0, 0.0), 0.060) * 0.78;
var braidU: f32 = ts.x * 26.0;
var braidV: f32 = atan2(ts.z, ts.y) * 2.0 / PI;
var diamondWave: f32 = abs(fract(braidU + braidV) - 0.5) + abs(fract(braidU - braidV) - 0.5);
var cordRelief: f32 = smoothstep(0.45, 0.65, diamondWave) * 0.005;
var dTsuka: f32 = dTsukaCore - cordRelief;
res =  opU(res, vec2f(dTsuka, MAT_TSUKA));
var ks: vec3f = h - vec3f(0.18 + tsukaLen + 0.036, 0.0, 0.0);
ks.y += 0.028 * (0.42 * 0.42);
var ksOval: vec3f = vec3f(ks.x, ks.y * 0.88, ks.z * 1.22);
var dKashira: f32 = sdBox(ksOval, vec3f(0.046, 0.058, 0.058)) - 0.015;
res =  opU(res, vec2f(dKashira, MAT_GOLD));
return res;}
fn mapSmoke(_arg_p: vec3f) -> f32 {
    var p = _arg_p;

var ph: f32 = loopPhase();
var openAmt: f32 = clamp(u.open, 0.0, 1.0);
var sc: f32 = 0.84 + 0.34 * openAmt;
var drift: f32 = sin(ph * TAU) * 0.065;
var drift2: f32 = cos(ph * TAU) * 0.045;
var pL: vec3f = p - vec3f(-1.42 + drift, 0.34 + drift2 * 0.35, 0.52);
pL /= sc;
var dL: f32 = length(pL - vec3f(-0.18, 0.14, -0.05)) - 0.43;
dL =  smin(dL, length(pL - vec3f(0.18, -0.05, 0.22)) - 0.31, 0.20);
dL =  smin(dL, length(pL - vec3f(-0.46, 0.36, -0.26)) - 0.35, 0.22);
dL =  smin(dL, length(pL - vec3f(0.48, -0.14, 0.46)) - 0.20, 0.16);
dL =  smin(dL, length(pL - vec3f(0.72, -0.20, 0.62)) - 0.12, 0.12);
dL =  max(dL, -(p.y - 0.02));
dL *= sc;
var pR: vec3f = p - vec3f(1.54 - drift * 0.8, 0.44 - drift2 * 0.35, -0.78);
pR /= sc;
var dR: f32 = length(pR - vec3f(0.24, 0.22, -0.12)) - 0.41;
dR =  smin(dR, length(pR - vec3f(-0.12, 0.04, 0.10)) - 0.29, 0.18);
dR =  smin(dR, length(pR - vec3f(-0.42, -0.10, 0.22)) - 0.18, 0.14);
dR =  smin(dR, length(pR - vec3f(-0.66, -0.18, 0.28)) - 0.10, 0.10);
dR =  smin(dR, length(pR - vec3f(0.46, 0.02, 0.18)) - 0.33, 0.18);
dR =  max(dR, -(p.y - 0.02));
dR *= sc;
return min(dL, dR);}
fn mapDiamonds(_arg_p: vec3f) -> f32 {
    var p = _arg_p;

var ph: f32 = loopPhase();
var openAmt: f32 = clamp(u.open, 0.0, 1.0);
var spread: f32 = 0.90 + 0.24 * openAmt;
var d: f32 = 1e5;
for(var i: i32 = 0; i < 8; i = i + 1) {
var pos: vec3f;
var sz: vec3f;
var speed: f32;
if(i == 0) {
pos =  vec3f(-1.42, 1.42, -0.68);
sz =  vec3f(0.11, 0.16, 0.036);
speed =  1.0;
}

        else if(i == 1) {
pos =  vec3f(1.28, 0.76, 1.26);
sz =  vec3f(0.13, 0.19, 0.042);
speed =  -1.0;
}

        else if(i == 2) {
pos =  vec3f(1.05, 0.56, 0.34);
sz =  vec3f(0.088, 0.135, 0.032);
speed =  2.0;
}

        else if(i == 3) {
pos =  vec3f(-1.05, 0.70, 0.22);
sz =  vec3f(0.068, 0.105, 0.026);
speed =  -2.0;
}

        else if(i == 4) {
pos =  vec3f(-0.18, 0.40, 0.50);
sz =  vec3f(0.058, 0.092, 0.024);
speed =  1.0;
}

        else if(i == 5) {
pos =  vec3f(0.62, 0.28, 0.98);
sz =  vec3f(0.055, 0.088, 0.022);
speed =  -1.0;
}

        else if(i == 6) {
pos =  vec3f(-0.72, 0.24, 1.05);
sz =  vec3f(0.065, 0.098, 0.024);
speed =  2.0;
}

        else             {
pos =  vec3f(1.18, 1.50, -1.18);
sz =  vec3f(0.072, 0.110, 0.026);
speed =  1.0;
}
let _tmp3: vec2f = pos.xz * (spread);
pos = vec3f(_tmp3.x, pos.y, _tmp3.y);
var fi: f32 = f32(i);
pos.y += 0.07 * sin(ph * TAU + fi * 1.37);
pos.x += 0.04 * cos(ph * TAU + fi * 0.91);
var q: vec3f = p - pos;
let _tmp4: vec2f = rot2(ph * TAU * 0.5 * speed + fi * 0.8) * q.xz;
q = vec3f(_tmp4.x, q.y, _tmp4.y);
let _tmp5: vec2f = rot2(0.35 + fi * 0.55) * q.xy;
q = vec3f(_tmp5.x, _tmp5.y, q.z);
d =  min(d, sdDiamond(q, sz));
}
return d;}
fn mapObjects(_arg_p: vec3f) -> vec2f {
    var p = _arg_p;

var res: vec2f = vec2f(1e5, 0.0);
var q: vec3f = toCleaveLocal(p);
var uArc: f32;
var vRad: f32;
var d2d: f32;
evalCleaveArc(q.xy, &uArc, &vRad, &d2d);
var ridgeProfile: f32 = sin(clamp(vRad, 0.0, 1.0) * PI);
var halfThick: f32 = 0.088 * (0.28 + 0.72 * ridgeProfile) * (0.45 + 0.55 * sin(uArc * PI));
halfThick =  max(halfThick, 0.018);
var dZ: f32 = abs(q.z) - halfThick;
var dBlade: f32 = length(max(vec2f(d2d, dZ), vec2f(0.0))) + min(max(d2d, dZ), 0.0) - 0.006;
dBlade *= 0.45;
res =  opU(res, vec2f(dBlade, MAT_BLADE));
res =  opU(res, mapHilt(q));
res =  opU(res, vec2f(mapSmoke(p), MAT_SMOKE));
res =  opU(res, vec2f(mapDiamonds(p), MAT_DIAMOND));
return res;}
fn map(_arg_p: vec3f) -> vec2f {
    var p = _arg_p;

var res: vec2f = vec2f(p.y, MAT_FLOOR);
var rFloor: f32 = length(p.xz);
var dRim: f32 = max(abs(rFloor - 4.45) - 0.16, p.y - 0.16);
res =  opU(res, vec2f(dRim, MAT_RIM));
res =  opU(res, mapObjects(p));
return res;}
fn calcNormal(_arg_p: vec3f) -> vec3f {
    var p = _arg_p;

const e: f32 = 0.0020;
const k: vec2f = vec2f(1.0, -1.0);
return normalize(k.xyy * map(p + k.xyy * e).x +
        k.yyx * map(p + k.yyx * e).x +
        k.yxy * map(p + k.yxy * e).x +
        k.xxx * map(p + k.xxx * e).x);}
fn calcGraphicShadow(_arg_ro: vec3f,  _arg_rd: vec3f) -> f32 {
    var ro = _arg_ro;
    var rd = _arg_rd;

var t: f32 = 0.04;
var minD: f32 = 1.0;
for(var i: i32 = 0; i < 48; i = i + 1) {
var h: f32 = mapObjects(ro + rd * t).x;
if(h < 0.002) { return 0.0; }
minD =  min(minD, 14.0 * h / t);
t += clamp(h * 0.65, 0.015, 0.20);
if(t > 6.0) { break; }
}
return smoothstep(0.18, 0.36, minD);}
fn evalOniInkPattern(_arg_uArc: f32,  _arg_vRad: f32) -> f32 {
    var uArc = _arg_uArc;
    var vRad = _arg_vRad;

var ink: f32 = 0.0;
var flameWave: f32 = 0.30 + 0.13 * sin(uArc * 22.0) + 0.07 * sin(uArc * 41.0 + 1.2);
var upperMask: f32 = smoothstep(0.05, 0.12, uArc) * smoothstep(0.46, 0.34, uArc);
var flameBar: f32 = smoothstep(0.055, 0.022, abs(vRad - flameWave)) * upperMask;
var innerFlame: f32 = smoothstep(flameWave - 0.03, flameWave - 0.07, vRad) * upperMask;
ink =  max(ink, max(flameBar, innerFlame * 0.95));
var m: vec2f = vec2f((uArc - 0.56) * 6.4, (vRad - 0.42) * 3.2);
var horn: f32 = sdSegment2(m, vec2f(-0.55, 0.24), vec2f(-1.05, 0.90)) - 0.09;
var hornTip: f32 = sdSegment2(m, vec2f(-1.05, 0.90), vec2f(-1.35, 1.15)) - 0.045;
ink =  max(ink, smoothstep(0.03, 0.0, min(horn, hornTip)));
var brow: f32 = sdSegment2(m, vec2f(-0.52, 0.15), vec2f(-0.08, 0.42)) - 0.07;
var eyeOuter: f32 = length((m - vec2f(-0.22, 0.16)) * vec2f(1.0, 1.55)) - 0.21;
var eyePupil: f32 = length((m - vec2f(-0.22, 0.16)) * vec2f(1.2, 1.2)) - 0.085;
var eyeRing: f32 = max(eyeOuter, -(eyeOuter + 0.07));
ink =  max(ink, smoothstep(0.025, 0.0, min(brow, min(eyeRing, eyePupil))));
var jawTop: f32 = sdSegment2(m, vec2f(-0.02, -0.35), vec2f(0.45, -0.05)) - 0.06;
var jawBot: f32 = sdSegment2(m, vec2f(0.18, -0.58), vec2f(0.62, -0.22)) - 0.065;
var mouthZone: f32 = smoothstep(0.30, 0.18, length(m - vec2f(0.32, -0.28)));
var teeth: f32 = smoothstep(0.44, 0.58, sin(m.x * 24.0 + m.y * 8.0));
ink =  max(ink, smoothstep(0.025, 0.0, min(jawTop, jawBot)));
ink =  max(ink, mouthZone * teeth * 0.95);
var stripe1: f32 = sdSegment2(m, vec2f(0.58, -0.55), vec2f(0.88, -0.05)) - 0.055;
var stripe2: f32 = sdSegment2(m, vec2f(0.76, -0.52), vec2f(1.04, -0.10)) - 0.05;
ink =  max(ink, smoothstep(0.025, 0.0, min(stripe1, stripe2)));
var innerSpine: f32 = smoothstep(0.17, 0.12, vRad);
ink =  max(ink, innerSpine);
return clamp(ink, 0.0, 1.0);}
fn getLightDir() -> vec3f {
if(u.light_mode == 2) { return normalize(vec3f(-0.88, 0.24, 0.42)); }
if(u.light_mode == 3) { return normalize(vec3f(-0.18, 0.48, -0.86)); }
return normalize(vec3f(0.32, 0.86, 0.39));}
fn cel3(_arg_ndl: f32) -> f32 {
    var ndl = _arg_ndl;

var b1: f32 = smoothstep(0.00, 0.05, ndl);
var b2: f32 = smoothstep(0.42, 0.47, ndl);
return 0.20 + 0.42 * b1 + 0.38 * b2;}
fn cel2(_arg_ndl: f32) -> f32 {
    var ndl = _arg_ndl;

return mix(0.30, 1.0, smoothstep(0.08, 0.14, ndl));}
fn applyLightModeTone(_arg_col: vec3f) -> vec3f {
    var col = _arg_col;

if(u.light_mode == 1) {
var l: f32 = dot(col, vec3f(0.2126, 0.7152, 0.0722));
return vec3f(l);
}
return col;}
fn shadeFloor(_arg_p: vec3f,  _arg_N: vec3f,  _arg_V: vec3f,  _arg_L: vec3f) -> vec3f {
    var p = _arg_p;
    var N = _arg_N;
    var V = _arg_V;
    var L = _arg_L;

var gridUV: vec2f = p.xz * 1.12;
var cell: vec2f = floor(gridUV);
var f: vec2f = fract(gridUV);
var groutDist: f32 = min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y));
var isGrout: f32 = smoothstep(0.036, 0.015, groutDist);
var tileVar: f32 = (hash21(cell) - 0.5) * 0.0018;
var nCrack: f32 = abs(noise2(p.xz * 4.5 + hash21(cell) * 10.0) - 0.5);
var scuff: f32 = smoothstep(0.020, 0.007, nCrack) * step(0.66, hash21(cell + 17.3)) * 0.55;
var redSeam: f32 = smoothstep(0.032, 0.012, abs(p.z + 0.22)) * smoothstep(3.8, 0.6, abs(p.x));
var baseCol: vec3f = max(COL_FLOOR + vec3f(tileVar * 0.8, tileVar * 0.9, tileVar * 1.1), COL_GROUT);
if(u.light_mode != 1) {
baseCol =  mix(baseCol, vec3f(0.14, 0.004, 0.006), redSeam * 0.55);
}
baseCol =  mix(baseCol, COL_GROUT, max(isGrout, scuff));
var ndl: f32 = max(dot(N, L), 0.0);
var floorLit: f32 = mix(0.75, 1.08, smoothstep(0.15, 0.65, ndl));
var col: vec3f = baseCol * floorLit;
var qProj: vec3f = toCleaveLocal(vec3f(p.x, 0.78, p.z));
var uA: f32;
var vR: f32;
var dArc: f32;
evalCleaveArc(qProj.xy, &uA, &vR, &dArc);
var dPool: f32 = max(dArc, 0.0);
var ph: f32 = loopPhase();
var pulse: f32 = 1.0 + 0.12 * sin(ph * TAU);
var poolInner: f32 = smoothstep(0.28 * pulse, 0.23 * pulse, dPool);
var poolOuter: f32 = smoothstep(0.58 * pulse, 0.52 * pulse, dPool);
var sh: f32 = calcGraphicShadow(p + vec3f(0.0, 0.01, 0.0), L);
if(u.light_mode != 1) {
var emitScale: f32 = select(1.0, 1.25, (u.light_mode == 3));
var spill: vec3f = vec3f(0.032, 0.0010, 0.0018) * poolOuter
                   + vec3f(0.085, 0.0025, 0.0035) * poolInner;
col += spill * emitScale * (1.0 - isGrout * 0.85);
}
col =  mix(COL_INK, col, sh);
var rFloor: f32 = length(p.xz);
var rimFade: f32 = smoothstep(4.5, 6.2, rFloor);
col =  mix(col, vec3f(0.0005, 0.00045, 0.0007), rimFade);
return applyLightModeTone(col);}
fn shadeBlade(_arg_p: vec3f,  _arg_N: vec3f,  _arg_V: vec3f,  _arg_L: vec3f) -> vec3f {
    var p = _arg_p;
    var N = _arg_N;
    var V = _arg_V;
    var L = _arg_L;

var q: vec3f = toCleaveLocal(p);
var uArc: f32;
var vRad: f32;
var d2d: f32;
evalCleaveArc(q.xy, &uArc, &vRad, &d2d);
var ph: f32 = loopPhase();
var ndl: f32 = dot(N, L);
var band: f32 = cel3(ndl);
var sweepWave: f32 = exp(-pow(fract(uArc - ph) - 0.5, 2.0) * 18.0);
var jagGfx: f32 = jaggedEdgeGraphic(uArc);
var hotThresh: f32 = clamp(0.75 - jagGfx * 0.65 - 0.05 * sweepWave, 0.42, 0.82);
var bladeCol: vec3f;
if(band < 0.34 || vRad < 0.25) {
bladeCol =  COL_BLOOD_DARK;
}
 else if(band < 0.76 || vRad < 0.42) {
bladeCol =  COL_CRIMSON_MID;
}
 else {
bladeCol =  COL_VERMILION;
}
var oniInk: f32 = evalOniInkPattern(uArc, vRad);
bladeCol =  mix(bladeCol, COL_INK, oniInk);
var edgeLine: f32 = smoothstep(0.032, 0.012, abs(vRad - (hotThresh - 0.018)));
bladeCol =  mix(bladeCol, COL_INK, edgeLine * 0.90);
var isHotEdge: f32 = smoothstep(hotThresh - 0.018, hotThresh + 0.014, vRad);
var isHotCore: f32 = smoothstep(hotThresh + 0.045, hotThresh + 0.085, vRad);
if(u.light_mode == 1) {
var grayBody: vec3f = mix(vec3f(0.06), vec3f(0.32), smoothstep(0.34, 0.76, band));
grayBody =  mix(grayBody, COL_INK, max(oniInk, edgeLine));
bladeCol =  mix(grayBody, vec3f(0.68), isHotEdge);
}
 else {
var hotCol: vec3f = mix(vec3f(0.95, 0.09, 0.04), COL_HOT_EDGE, isHotCore);
if(u.light_mode == 3) {
hotCol *= 1.18;
}
bladeCol =  mix(bladeCol, hotCol, isHotEdge);
}
var inkFresnel: f32 = smoothstep(0.26, 0.16, abs(dot(N, V)));
var outerRimInk: f32 = smoothstep(0.96, 0.995, vRad) * (1.0 - isHotCore * 0.65);
var inkOutline: f32 = max(inkFresnel * mix(1.0, 0.35, isHotCore), outerRimInk);
bladeCol =  mix(bladeCol, COL_INK, inkOutline);
return applyLightModeTone(bladeCol);}
fn shadeTsuka(_arg_p: vec3f,  _arg_N: vec3f,  _arg_V: vec3f,  _arg_L: vec3f) -> vec3f {
    var p = _arg_p;
    var N = _arg_N;
    var V = _arg_V;
    var L = _arg_L;

var q: vec3f = toCleaveLocal(p);
var openAmt: f32 = clamp(u.open, 0.0, 1.0);
var R_base: f32 = 1.36 + 0.20 * openAmt;
var angStart: f32 = 1.22;
var anchor2: vec2f = vec2f(0.42, -0.04) + (R_base - 0.055) * vec2f(cos(angStart), sin(angStart));
var tang: vec2f = normalize(vec2f(sin(angStart), -cos(angStart)));
var norm: vec2f = vec2f(-tang.y, tang.x);
var rel: vec3f = q - vec3f(anchor2, 0.0);
var h: vec3f = vec3f(dot(rel.xy, tang), dot(rel.xy, norm), rel.z);
var u: f32 = h.x * 26.0;
var v: f32 = atan2(h.z, h.y) * 2.0 / PI;
var d1: f32 = abs(fract(u + v) - 0.5);
var d2: f32 = abs(fract(u - v) - 0.5);
var isDiamond: f32 = smoothstep(0.42, 0.34, d1 + d2);
var band: f32 = cel2(dot(N, L));
var cordCol: vec3f = mix(COL_INK, vec3f(0.012, 0.012, 0.016), band);
var redPanel: vec3f = mix(COL_CRIMSON_MID, COL_VERMILION, band);
var col: vec3f = mix(cordCol, redPanel, isDiamond);
var inkOutline: f32 = smoothstep(0.26, 0.16, abs(dot(N, V)));
col =  mix(col, COL_INK, inkOutline);
return applyLightModeTone(col);}
fn shadeGold(_arg_p: vec3f,  _arg_N: vec3f,  _arg_V: vec3f,  _arg_L: vec3f) -> vec3f {
    var p = _arg_p;
    var N = _arg_N;
    var V = _arg_V;
    var L = _arg_L;

var band: f32 = cel3(dot(N, L));
var col: vec3f;
if(band < 0.35) {
col =  COL_GOLD_SHAD;
}
 else if(band < 0.78) {
col =  mix(COL_GOLD_SHAD, COL_GOLD_LIT, 0.62);
}
 else {
col =  COL_GOLD_LIT;
}
var H: vec3f = normalize(L + V);
var spec: f32 = smoothstep(0.86, 0.90, max(dot(N, H), 0.0));
col =  mix(col, vec3f(0.95, 0.84, 0.48), spec * 0.65);
var inkOutline: f32 = smoothstep(0.26, 0.16, abs(dot(N, V)));
col =  mix(col, COL_INK, inkOutline);
return applyLightModeTone(col);}
fn shadeSmoke(_arg_p: vec3f,  _arg_N: vec3f,  _arg_V: vec3f,  _arg_L: vec3f) -> vec3f {
    var p = _arg_p;
    var N = _arg_N;
    var V = _arg_V;
    var L = _arg_L;

var band: f32 = cel2(dot(N, L));
var col: vec3f = mix(COL_SMOKE_SHAD, COL_SMOKE_LIT, band);
var swirl: f32 = sin(p.x * 7.5 + p.y * 5.0 + sin(p.z * 6.0) * 1.5);
var interiorLine: f32 = smoothstep(0.94, 0.985, abs(swirl)) * smoothstep(0.35, 0.65, abs(dot(N, V)));
col =  mix(col, COL_INK, interiorLine * 0.90);
if(u.light_mode != 1) {
var bounce: f32 = smoothstep(0.18, -0.35, N.y) * 0.28;
col =  mix(col, vec3f(0.45, 0.04, 0.04), bounce);
}
var inkOutline: f32 = smoothstep(0.28, 0.17, abs(dot(N, V)));
col =  mix(col, COL_INK, inkOutline);
return applyLightModeTone(col);}
fn shadeDiamond(_arg_p: vec3f,  _arg_N: vec3f,  _arg_V: vec3f,  _arg_L: vec3f) -> vec3f {
    var p = _arg_p;
    var N = _arg_N;
    var V = _arg_V;
    var L = _arg_L;

var facet: f32 = step(0.10, dot(N, L));
var col: vec3f;
if(u.light_mode == 1) {
col =  mix(vec3f(0.14), vec3f(0.52), facet);
}
 else {
col =  mix(vec3f(0.68, 0.008, 0.015), vec3f(1.08, 0.065, 0.065), facet);
}
var inkOutline: f32 = smoothstep(0.24, 0.14, abs(dot(N, V)));
col =  mix(col, COL_INK, inkOutline * 0.78);
return applyLightModeTone(col);}
fn shadeRim(_arg_p: vec3f,  _arg_N: vec3f,  _arg_V: vec3f,  _arg_L: vec3f) -> vec3f {
    var p = _arg_p;
    var N = _arg_N;
    var V = _arg_V;
    var L = _arg_L;

var band: f32 = cel2(dot(N, L));
var col: vec3f = mix(vec3f(0.0018, 0.0020, 0.0032), vec3f(0.009, 0.011, 0.016), band);
var redTop: f32 = smoothstep(0.12, 0.145, p.y);
if(u.light_mode != 1) {
col =  mix(col, vec3f(0.42, 0.008, 0.014), redTop);
}
var inkOutline: f32 = smoothstep(0.26, 0.16, abs(dot(N, V)));
col =  mix(col, COL_INK, inkOutline);
return applyLightModeTone(col);}
fn stylizedToneMap(_arg_col: vec3f) -> vec3f {
    var col = _arg_col;

col =  max(col, vec3f(0.0));
col =  col / (1.0 + col * 0.16);
col =  min(col, vec3f(0.985));
col =  pow(col, vec3f(1.0 / 2.2));
col =  max(col, vec3f(0.015, 0.014, 0.018));
return clamp(col, vec3f(0.0), vec3f(0.992));}
@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
var uv: vec2f = (vec2f(frag_coord.x, u.res.y - frag_coord.y) - 0.5 * u.res) / max(u.res.y, 1.0);
var ro: vec3f;
var ta: vec3f;
var focal: f32;
if(u.cam_mode == 1) {
ro =  vec3f(-0.06, 1.62, 1.48);
ta =  vec3f(-0.22, 0.78, -0.02);
focal =  2.40;
}
 else {
ro =  vec3f(0.06, 3.05, 3.25);
ta =  vec3f(-0.04, 0.48, 0.02);
focal =  1.96;
}
var cw: vec3f = normalize(ta - ro);
var cu: vec3f = normalize(cross(cw, vec3f(0.0, 1.0, 0.0)));
var cv: vec3f = cross(cu, cw);
var rd: vec3f = normalize(uv.x * cu + uv.y * cv + focal * cw);
var t: f32 = 0.0;
var matId: f32 = -1.0;
var minBladeDist: f32 = 1e5;
for(var i: i32 = 0; i < 128; i = i + 1) {
var p: vec3f = ro + rd * t;
var h: vec2f = map(p);
if(h.y == MAT_BLADE || h.y == MAT_DIAMOND) {
minBladeDist =  min(minBladeDist, max(h.x, 0.0));
}
if(h.x < 0.0015) {
matId =  h.y;
break;
}
t += clamp(h.x * 0.45, 0.003, 0.22);
if(t > 14.0) { break; }
}
var col: vec3f = vec3f(0.0006, 0.0005, 0.0009);
if(matId > 0.0) {
var p: vec3f = ro + rd * t;
var N: vec3f = select(calcNormal(p), vec3f(0.0, 1.0, 0.0), (matId == MAT_FLOOR));
var V: vec3f = -rd;
var L: vec3f = getLightDir();
if(matId == MAT_FLOOR) { col =  shadeFloor(p, N, V, L); }
else if(matId == MAT_BLADE) { col =  shadeBlade(p, N, V, L); }
else if(matId == MAT_TSUKA) { col =  shadeTsuka(p, N, V, L); }
else if(matId == MAT_GOLD) { col =  shadeGold(p, N, V, L); }
else if(matId == MAT_SMOKE) { col =  shadeSmoke(p, N, V, L); }
else if(matId == MAT_DIAMOND) { col =  shadeDiamond(p, N, V, L); }
else if(matId == MAT_RIM) { col =  shadeRim(p, N, V, L); }
}
if(u.light_mode != 1) {
var emitScale: f32 = select(0.90, 1.25, (u.light_mode == 3));
var tightAura: f32 = exp(-minBladeDist * 28.0) * smoothstep(0.18, 0.0, minBladeDist);
col += vec3f(0.45, 0.006, 0.010) * tightAura * emitScale;
}
 else {
col =  applyLightModeTone(col);
}
var vig: f32 = 1.0 - 0.14 * dot(uv, uv);
col *= clamp(vig, 0.76, 1.0);
return vec4f(stylizedToneMap(col), 1.0);}
