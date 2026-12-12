diagnostic(off, derivative_uniformity);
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
var<private> uResolution: vec2f;
var<private> uTime: f32;
var<private> uOpen: f32;
var<private> uLightMode: i32;
var<private> uCamMode: i32;
var<private> frag_coord_bu: vec4f;
var<private> fragColor_out: vec4f;
fn glsl_refract3(i: vec3f, n: vec3f, eta: f32) -> vec3f {
    let ndoti = dot(n, i);
    let k = 1.0 - eta * eta * (1.0 - ndoti * ndoti);
    if (k < 0.0) {
        return vec3f(0.0);
    }
    return eta * i - (eta * ndoti + sqrt(k)) * n;
}
const PI: f32 = 3.14159265359;
const CARD_H: f32 = 0.016;
const CARD_RAD: f32 = 0.002;
const CARD_TOP: f32 = (CARD_H + CARD_RAD);
const CARD_HALF: vec2f = vec2f(1.34, 0.96);
const CARD_CORNER: f32 = 0.038;
const PUCK_R: f32 = 0.74;
const PUCK_H: f32 = 0.54;
const PUCK_CH: f32 = 0.024;
const PUCK_RAD: f32 = 0.0035;
fn hash12(p_in: vec2f) -> f32 {
    var p: vec2f = p_in;
var p3: vec3f = fract((vec3f(p.xyx) * vec3f(0.1031)));
p3 = p3 + (dot(p3, (p3.yzx + vec3f(33.33))));
return fract((((p3.x + p3.y)) * p3.z));
}
fn hash11(p_in: f32) -> f32 {
    var p: f32 = p_in;
p = fract((p * 0.1031));
p = p * ((p + 33.33));
p = p * ((p + p));
return fract(p);
}
fn noise2D(p_in: vec2f) -> f32 {
    var p: vec2f = p_in;
var i: vec2f = floor(p);
var f: vec2f = fract(p);
var u: vec2f = ((f * f) * ((vec2f(3.0) - (vec2f(2.0) * f))));
return mix(mix(hash12((i + vec2f(0.0, 0.0))), hash12((i + vec2f(1.0, 0.0))), u.x), mix(hash12((i + vec2f(0.0, 1.0))), hash12((i + vec2f(1.0, 1.0))), u.x), u.y);
}
fn getPuckCenter() -> vec2f {
var s: f32 = smoothstep(0.0, 1.0, clamp(uOpen, 0.0, 1.0));
return vec2f(mix((-0.08), 0.56, s), mix(0.02, (-0.06), s));
}
fn sdBox2D(p_in: vec2f, b_in: vec2f) -> f32 {
    var p: vec2f = p_in;
    var b: vec2f = b_in;
var q: vec2f = (abs(p) - b);
return (length(max(q, vec2f(0.0))) + min(max(q.x, q.y), 0.0));
}
fn sdSegment2D(p_in: vec2f, a_in: vec2f, b_in: vec2f) -> f32 {
    var p: vec2f = p_in;
    var a: vec2f = a_in;
    var b: vec2f = b_in;
var pa: vec2f = (p - a);
var ba: vec2f = (b - a);
var h: f32 = clamp((dot(pa, ba) / dot(ba, ba)), 0.0, 1.0);
return length((pa - (ba * vec2f(h))));
}
fn sdRing2D(p_in: vec2f, r_in: f32, halfW_in: f32) -> f32 {
    var p: vec2f = p_in;
    var r: f32 = r_in;
    var halfW: f32 = halfW_in;
return (abs((length(p) - r)) - halfW);
}
fn glyphF(p_in: vec2f) -> f32 {
    var p: vec2f = p_in;
var d: f32 = sdSegment2D(p, vec2f((-0.36), (-0.62)), vec2f((-0.36), 0.62));
d = min(d, sdSegment2D(p, vec2f((-0.36), (-0.62)), vec2f(0.38, (-0.62))));
d = min(d, sdSegment2D(p, vec2f((-0.36), (-0.02)), vec2f(0.24, (-0.02))));
return (d - 0.125);
}
fn glyphO(p_in: vec2f) -> f32 {
    var p: vec2f = p_in;
var q: vec2f = (abs(p) - vec2f(0.02, 0.24));
var d: f32 = abs(((length(max(q, vec2f(0.0))) + min(max(q.x, q.y), 0.0)) - 0.38));
return (d - 0.125);
}
fn glyphP(p_in: vec2f) -> f32 {
    var p: vec2f = p_in;
var d: f32 = sdSegment2D(p, vec2f((-0.36), (-0.62)), vec2f((-0.36), 0.62));
d = min(d, sdSegment2D(p, vec2f((-0.36), (-0.62)), vec2f(0.10, (-0.62))));
d = min(d, sdSegment2D(p, vec2f((-0.36), 0.02), vec2f(0.10, 0.02)));
var q: vec2f = (p - vec2f(0.10, (-0.30)));
var arc: f32 = abs((length(q) - 0.32));
if ((q.x < 0.0)) {
arc = min(length((q - vec2f(0.0, (-0.32)))), length((q - vec2f(0.0, 0.32))));
}
d = min(d, arc);
return (d - 0.125);
}
fn glyph1(p_in: vec2f) -> f32 {
    var p: vec2f = p_in;
var d: f32 = sdSegment2D(p, vec2f(0.05, (-0.62)), vec2f(0.05, 0.62));
d = min(d, sdSegment2D(p, vec2f((-0.26), (-0.34)), vec2f(0.05, (-0.62))));
d = min(d, sdSegment2D(p, vec2f((-0.26), 0.62), vec2f(0.32, 0.62)));
return (d - 0.12);
}
fn glyph0(p_in: vec2f) -> f32 {
    var p: vec2f = p_in;
var q: vec2f = (abs(p) - vec2f(0.0, 0.26));
var d: f32 = abs(((length(max(q, vec2f(0.0))) + min(max(q.x, q.y), 0.0)) - 0.36));
var sl: f32 = sdSegment2D(p, vec2f((-0.20), 0.24), vec2f(0.20, (-0.24)));
return min((d - 0.12), (sl - 0.055));
}
fn sampleTargetCard(xz_in: vec2f, fw_in: f32) -> vec3f {
    var xz: vec2f = xz_in;
    var fw: f32 = fw_in;
var aa: f32 = max((fw * 0.75), 0.0006);
var grain: f32 = ((((noise2D((xz * vec2f(140.0))) - 0.5)) * 0.022) + (((noise2D((xz * vec2f(420.0))) - 0.5)) * 0.012));
var paperCol: vec3f = (vec3f(0.905, 0.892, 0.865) + vec3f(grain));
var blackInk: vec3f = vec3f(0.048, 0.050, 0.055);
var redInk: vec3f = vec3f(0.76, 0.095, 0.075);
var dBorderOut: f32 = (abs(sdBox2D(xz, (CARD_HALF - vec2f(0.075)))) - 0.009);
var dBorderIn: f32 = (abs(sdBox2D(xz, (CARD_HALF - vec2f(0.105)))) - 0.0035);
var qCorner: vec2f = (abs(xz) - ((CARD_HALF - vec2f(0.165))));
var dFid: f32 = min(sdBox2D((qCorner - vec2f(0.0, 0.03)), vec2f(0.045, 0.006)), sdBox2D((qCorner - vec2f(0.03, 0.0)), vec2f(0.006, 0.045)));
var dRedH: f32 = sdBox2D(xz, vec2f((CARD_HALF.x - 0.13), 0.0085));
var dRedV: f32 = sdBox2D(xz, vec2f(0.0085, (CARD_HALF.y - 0.13)));
var dRedCross: f32 = min(dRedH, dRedV);
var dRing1: f32 = sdRing2D(xz, 0.22, 0.0055);
var dRing2: f32 = sdRing2D(xz, 0.46, 0.0085);
var dRing3: f32 = sdRing2D(xz, 0.74, 0.0065);
var tickX: f32 = (abs((fract(((xz.x * 12.5) + 0.5)) - 0.5)) / 12.5);
var majorX: f32 = step(0.45, fract(((xz.x * 2.5) + 0.25)));
var tickH: f32 = mix(0.036, 0.022, majorX);
var dTicksX: f32 = max((tickX - 0.0032), (abs(xz.y) - tickH));
dTicksX = max(dTicksX, (abs(xz.x) - ((CARD_HALF.x - 0.16))));
dTicksX = max(dTicksX, (0.17 - abs(xz.x)));
var tickZ: f32 = (abs((fract(((xz.y * 12.5) + 0.5)) - 0.5)) / 12.5);
var majorZ: f32 = step(0.45, fract(((xz.y * 2.5) + 0.25)));
var tickW: f32 = mix(0.036, 0.022, majorZ);
var dTicksZ: f32 = max((tickZ - 0.0032), (abs(xz.x) - tickW));
dTicksZ = max(dTicksZ, (abs(xz.y) - ((CARD_HALF.y - 0.16))));
dTicksZ = max(dTicksZ, (0.17 - abs(xz.y)));
var rC: f32 = length(xz);
var quadMask: f32 = step(0.0, (xz.x * xz.y));
var dQuad: f32 = max((rC - 0.135), (0.042 - rC));
var dCenterRedDot: f32 = (rC - 0.036);
var sBig: f32 = 0.175;
var dF: f32 = (glyphF((((xz - vec2f((-0.24), (-0.33)))) / vec2f(sBig))) * sBig);
var dO: f32 = (glyphO((((xz - vec2f(0.00, (-0.33)))) / vec2f(sBig))) * sBig);
var dP: f32 = (glyphP((((xz - vec2f(0.24, (-0.33)))) / vec2f(sBig))) * sBig);
var dTextBlack: f32 = min(min(dF, dO), dP);
var sNum: f32 = 0.155;
var d1: f32 = (glyph1((((xz - vec2f((-0.12), 0.32))) / vec2f(sNum))) * sNum);
var d0: f32 = (glyph0((((xz - vec2f(0.13, 0.32))) / vec2f(sNum))) * sNum);
var dTextRed: f32 = min(d1, d0);
var dBars: f32 = 1e5;
for (var i: i32 = 0; (i < 3); i = i + 1) {
var fi: f32 = (f32(i) - 1.0);
dBars = min(dBars, sdBox2D((xz - vec2f((0.60 + (fi * 0.046)), (-0.26))), vec2f(0.0115, 0.085)));
dBars = min(dBars, sdBox2D((xz - vec2f(0.84, ((-0.26) + (fi * 0.046)))), vec2f(0.085, 0.0115)));
}
for (var i: i32 = 0; (i < 3); i = i + 1) {
var fi: f32 = (f32(i) - 1.0);
dBars = min(dBars, sdBox2D((xz - vec2f((0.60 + (fi * 0.028)), 0.26)), vec2f(0.007, 0.062)));
dBars = min(dBars, sdBox2D((xz - vec2f(0.80, (0.26 + (fi * 0.028)))), vec2f(0.062, 0.007)));
}
for (var i: i32 = 0; (i < 3); i = i + 1) {
var fi: f32 = (f32(i) - 1.0);
dBars = min(dBars, sdBox2D((xz - vec2f(((-0.76) + (fi * 0.052)), 0.26)), vec2f(0.013, 0.095)));
dBars = min(dBars, sdBox2D((xz - vec2f((-0.76), ((-0.26) + (fi * 0.052)))), vec2f(0.095, 0.013)));
}
var dStripBox: f32 = sdBox2D((xz - vec2f(0.0, 0.72)), vec2f(0.88, 0.042));
var stripCell: f32 = step(0.5, fract(((xz.x * 4.5) + 0.5)));
var dStripOutline: f32 = (abs(dStripBox) - 0.004);
var dBlack: f32 = min(dBorderOut, dFid);
dBlack = min(dBlack, min(dRing1, dRing3));
dBlack = min(dBlack, min(dTicksX, dTicksZ));
dBlack = min(dBlack, dTextBlack);
dBlack = min(dBlack, dBars);
dBlack = min(dBlack, dStripOutline);
var dRed: f32 = min(dRedCross, dRing2);
dRed = min(dRed, dBorderIn);
dRed = min(dRed, dTextRed);
dRed = min(dRed, dCenterRedDot);
var col: vec3f = paperCol;
var quadAlpha: f32 = (((1.0 - smoothstep((-aa), aa, dQuad))) * quadMask);
col = mix(col, blackInk, quadAlpha);
var stripAlpha: f32 = (((1.0 - smoothstep((-aa), aa, dStripBox))) * stripCell);
col = mix(col, blackInk, stripAlpha);
var blackAlpha: f32 = (1.0 - smoothstep((-aa), aa, dBlack));
col = mix(col, blackInk, blackAlpha);
var redAlpha: f32 = (1.0 - smoothstep((-aa), aa, dRed));
col = mix(col, redInk, redAlpha);
return col;
}
fn hexGrid(p_in: vec2f) -> vec4f {
    var p: vec2f = p_in;
let s: vec2f = vec2f(1.0, 1.73205080757);
let hs: vec2f = (s * vec2f(0.5));
var a: vec2f = (((p) - (s) * floor((p) / (s))) - hs);
var b: vec2f = ((((p - hs)) - (s) * floor(((p - hs)) / (s))) - hs);
var gv: vec2f = select(b, a, ((dot(a, a) < dot(b, b))));
var id: vec2f = (p - gv);
return vec4f(gv, id);
}
fn sdHexagon(p_in: vec2f) -> f32 {
    var p: vec2f = p_in;
p = abs(p);
return max(dot(p, vec2f(0.5, 0.86602540378)), p.x);
}
fn sdCard(p_in: vec3f) -> f32 {
    var p: vec3f = p_in;
var q: vec2f = (abs(p.xz) - ((CARD_HALF - vec2f(CARD_CORNER))));
var d2: f32 = ((length(max(q, vec2f(0.0))) + min(max(q.x, q.y), 0.0)) - CARD_CORNER);
var w: vec2f = vec2f(d2, (abs((p.y - (CARD_H * 0.5))) - (CARD_H * 0.5)));
return ((min(max(w.x, w.y), 0.0) + length(max(w, vec2f(0.0)))) - CARD_RAD);
}
fn sdFaceplate(p_in: vec3f, center_in: vec2f) -> f32 {
    var p: vec3f = p_in;
    var center: vec2f = center_in;
var x: f32 = length((p.xz - center));
var halfH: f32 = (PUCK_H * 0.5);
var y: f32 = abs((p.y - ((CARD_TOP + halfH))));
var R0: f32 = (PUCK_R - PUCK_RAD);
var H0: f32 = (halfH - PUCK_RAD);
var dx: f32 = (x - R0);
var dy: f32 = (y - H0);
var dc: f32 = ((((dx + dy) + PUCK_CH)) * 0.70710678);
if ((((dx <= 0.0) && (dy <= 0.0)) && (dc <= 0.0))) {
return (max(max(dx, dy), dc) - PUCK_RAD);
}
var dTop: f32 = length(vec2f(max((x - ((R0 - PUCK_CH))), 0.0), dy));
var dSide: f32 = length(vec2f(dx, max((y - ((H0 - PUCK_CH))), 0.0)));
var pa: vec2f = vec2f((x - ((R0 - PUCK_CH))), (y - H0));
var ba: vec2f = vec2f(PUCK_CH, (-PUCK_CH));
var t: f32 = clamp((dot(pa, ba) / dot(ba, ba)), 0.0, 1.0);
var dChamf: f32 = length((pa - (ba * vec2f(t))));
return (min(min(dTop, dSide), dChamf) - PUCK_RAD);
}
fn mapHero(p_in: vec3f) -> f32 {
    var p: vec3f = p_in;
var dCard: f32 = sdCard(p);
var dPuck: f32 = sdFaceplate(p, getPuckCenter());
return min(dCard, dPuck);
}
fn map(p_in: vec3f) -> f32 {
    var p: vec3f = p_in;
return min(p.y, mapHero(p));
}
fn calcNormal(p_in: vec3f) -> vec3f {
    var p: vec3f = p_in;
let k: vec2f = vec2f(1.0, (-1.0));
let h: f32 = 0.00075;
return normalize(((((k.xyy * vec3f(map((p + (k.xyy * vec3f(h)))))) + (k.yyx * vec3f(map((p + (k.yyx * vec3f(h))))))) + (k.yxy * vec3f(map((p + (k.yxy * vec3f(h))))))) + (k.xxx * vec3f(map((p + (k.xxx * vec3f(h))))))));
}
fn calcSoftShadow(ro_in: vec3f, rd_in: vec3f, tMax_in: f32, k_in: f32) -> f32 {
    var ro: vec3f = ro_in;
    var rd: vec3f = rd_in;
    var tMax: f32 = tMax_in;
    var k: f32 = k_in;
var res: f32 = 1.0;
var t: f32 = 0.025;
for (var i: i32 = 0; (i < 48); i = i + 1) {
var h: f32 = mapHero((ro + (rd * vec3f(t))));
res = min(res, ((k * h) / t));
t = t + (max(h, 0.015));
if (((res < 0.004) || (t > tMax))) {
break;
}
}
return clamp(res, 0.0, 1.0);
}
fn calcAO(p_in: vec3f, n_in: vec3f) -> f32 {
    var p: vec3f = p_in;
    var n: vec3f = n_in;
var occ: f32 = 0.0;
var sca: f32 = 1.0;
for (var i: i32 = 1; (i <= 5); i = i + 1) {
var h: f32 = (0.018 + (0.055 * f32(i)));
var d: f32 = map((p + (n * vec3f(h))));
occ = occ + ((((h - d)) * sca));
sca = sca * (0.68);
}
return clamp((1.0 - (2.4 * occ)), 0.08, 1.0);
}
fn studioEnv(rd_in: vec3f) -> vec3f {
    var rd: vec3f = rd_in;
var y: f32 = clamp(rd.y, (-1.0), 1.0);
var col: vec3f;
if ((uLightMode == 1)) {
col = mix(vec3f(0.11), vec3f(0.24), smoothstep((-0.1), 0.85, y));
}
else {
if ((uLightMode == 2)) {
col = mix(vec3f(0.075, 0.08, 0.09), vec3f(0.17, 0.18, 0.20), smoothstep((-0.1), 0.9, y));
}
else {
if ((uLightMode == 3)) {
col = mix(vec3f(0.08, 0.09, 0.105), vec3f(0.19, 0.21, 0.24), smoothstep((-0.1), 0.85, y));
}
else {
col = mix(vec3f(0.10, 0.105, 0.115), vec3f(0.24, 0.255, 0.275), smoothstep((-0.1), 0.85, y));
}
}
}
var keyDir: vec3f;
var fillDir: vec3f;
var rimDir: vec3f;
var keyTint: vec3f;
var fillTint: vec3f;
var rimTint: vec3f;
var keyPow: f32 = 1.0;
var fillPow: f32 = 1.0;
var rimPow: f32 = 1.0;
if ((uLightMode == 1)) {
keyDir = normalize(vec3f((-0.55), 0.72, 0.42));
fillDir = normalize(vec3f(0.72, 0.48, 0.50));
rimDir = normalize(vec3f(0.15, 0.55, (-0.82)));
keyTint = vec3f(1.0);
fillTint = vec3f(1.0);
rimTint = vec3f(1.0);
keyPow = 2.4;
fillPow = 0.85;
rimPow = 1.4;
}
else {
if ((uLightMode == 2)) {
keyDir = normalize(vec3f((-0.92), 0.24, 0.30));
fillDir = normalize(vec3f(0.78, 0.38, 0.48));
rimDir = normalize(vec3f(0.35, 0.40, (-0.85)));
keyTint = vec3f(1.05, 0.97, 0.88);
fillTint = vec3f(0.84, 0.91, 1.02);
rimTint = vec3f(0.95, 0.98, 1.05);
keyPow = 2.8;
fillPow = 0.55;
rimPow = 1.3;
}
else {
if ((uLightMode == 3)) {
keyDir = normalize(vec3f((-0.20), 0.42, (-0.88)));
fillDir = normalize(vec3f(0.65, 0.55, 0.52));
rimDir = normalize(vec3f(0.28, 0.48, (-0.83)));
keyTint = vec3f(0.96, 0.99, 1.06);
fillTint = vec3f(0.92, 0.94, 0.98);
rimTint = vec3f(1.05, 1.01, 0.95);
keyPow = 3.2;
fillPow = 0.65;
rimPow = 2.4;
}
else {
keyDir = normalize(vec3f((-0.55), 0.72, 0.42));
fillDir = normalize(vec3f(0.74, 0.45, 0.49));
rimDir = normalize(vec3f(0.18, 0.52, (-0.83)));
keyTint = vec3f(1.03, 0.99, 0.94);
fillTint = vec3f(0.88, 0.94, 1.03);
rimTint = vec3f(0.96, 0.99, 1.04);
keyPow = 2.45;
fillPow = 0.85;
rimPow = 1.5;
}
}
}
var sbKey: f32 = smoothstep(0.84, 0.95, dot(rd, keyDir));
var sbFill: f32 = smoothstep(0.76, 0.92, dot(rd, fillDir));
var sbRim: f32 = smoothstep(0.86, 0.965, dot(rd, rimDir));
var strip: f32 = (smoothstep(0.78, 0.93, rd.y) * smoothstep(0.55, 0.15, abs((rd.x + 0.18))));
col = col + (((keyTint * vec3f(sbKey)) * vec3f(keyPow)));
col = col + (((fillTint * vec3f(sbFill)) * vec3f(fillPow)));
col = col + (((rimTint * vec3f(sbRim)) * vec3f(rimPow)));
col = col + ((((select(vec3f(0.98, 0.99, 1.02), vec3f(1.0), (uLightMode == 1))) * vec3f(strip)) * vec3f(1.15)));
var flagL: f32 = smoothstep(0.72, 0.90, dot(rd, normalize(vec3f((-0.92), 0.22, (-0.32)))));
var flagR: f32 = smoothstep(0.74, 0.91, dot(rd, normalize(vec3f(0.90, 0.18, (-0.38)))));
col = col * (((1.0 - (0.62 * max(flagL, flagR)))));
col = mix(col, ((col * vec3f(0.55)) + vec3f(0.055)), smoothstep(0.05, (-0.25), y));
return col;
}
fn D_GGX(NoH_in: f32, a_in: f32) -> f32 {
    var NoH: f32 = NoH_in;
    var a: f32 = a_in;
var a2: f32 = (a * a);
var d: f32 = ((((NoH * NoH)) * ((a2 - 1.0))) + 1.0);
return (a2 / ((((PI * d) * d) + 1e-6)));
}
fn D_GGX_Aniso(NoH_in: f32, ToH_in: f32, BoH_in: f32, ax_in: f32, ay_in: f32) -> f32 {
    var NoH: f32 = NoH_in;
    var ToH: f32 = ToH_in;
    var BoH: f32 = BoH_in;
    var ax: f32 = ax_in;
    var ay: f32 = ay_in;
var d: f32 = (((((ToH * ToH)) / ((ax * ax))) + (((BoH * BoH)) / ((ay * ay)))) + (NoH * NoH));
return (1.0 / ((((((PI * ax) * ay) * d) * d) + 1e-6)));
}
fn G_SchlickGGX(NoV_in: f32, NoL_in: f32, rough_in: f32) -> f32 {
    var NoV: f32 = NoV_in;
    var NoL: f32 = NoL_in;
    var rough: f32 = rough_in;
var k: f32 = ((rough + 1.0));
k = (((k * k)) / 8.0);
var gv: f32 = (NoV / (((NoV * ((1.0 - k))) + k)));
var gl: f32 = (NoL / (((NoL * ((1.0 - k))) + k)));
return (gv * gl);
}
fn F_Schlick(VoH_in: f32, F0_in: vec3f) -> vec3f {
    var VoH: f32 = VoH_in;
    var F0: vec3f = F0_in;
return (F0 + (((vec3f(1.0) - F0)) * vec3f(pow(clamp((1.0 - VoH), 0.0, 1.0), 5.0))));
}
fn acesToneMap(x_in: vec3f) -> vec3f {
    var x: vec3f = x_in;
let a: f32 = 2.51;
let b: f32 = 0.03;
let c: f32 = 2.43;
let d: f32 = 0.59;
let e: f32 = 0.14;
return clamp((((x * (((vec3f(a) * x) + vec3f(b))))) / (((x * (((vec3f(c) * x) + vec3f(d)))) + vec3f(e)))), vec3f(0.0), vec3f(1.0));
}
fn getLightRig(keyDir: ptr<function, vec3f>, keyCol: ptr<function, vec3f>, fillDir: ptr<function, vec3f>, fillCol: ptr<function, vec3f>, rimDir: ptr<function, vec3f>, rimCol: ptr<function, vec3f>) {
if ((uLightMode == 1)) {
*keyDir = normalize(vec3f((-0.55), 0.72, 0.42));
*keyCol = vec3f(1.65);
*fillDir = normalize(vec3f(0.72, 0.48, 0.50));
*fillCol = vec3f(0.55);
*rimDir = normalize(vec3f(0.15, 0.55, (-0.82)));
*rimCol = vec3f(0.85);
}
else {
if ((uLightMode == 2)) {
*keyDir = normalize(vec3f((-0.92), 0.24, 0.30));
*keyCol = vec3f(2.15, 1.98, 1.80);
*fillDir = normalize(vec3f(0.78, 0.38, 0.48));
*fillCol = vec3f(0.42, 0.46, 0.52);
*rimDir = normalize(vec3f(0.35, 0.40, (-0.85)));
*rimCol = vec3f(0.90, 0.94, 1.02);
}
else {
if ((uLightMode == 3)) {
*keyDir = normalize(vec3f((-0.20), 0.42, (-0.88)));
*keyCol = vec3f(2.05, 2.12, 2.25);
*fillDir = normalize(vec3f(0.65, 0.55, 0.52));
*fillCol = vec3f(0.58, 0.60, 0.63);
*rimDir = normalize(vec3f(0.28, 0.48, (-0.83)));
*rimCol = vec3f(1.35, 1.30, 1.22);
}
else {
*keyDir = normalize(vec3f((-0.55), 0.72, 0.42));
*keyCol = vec3f(1.72, 1.66, 1.58);
*fillDir = normalize(vec3f(0.74, 0.45, 0.49));
*fillCol = vec3f(0.50, 0.54, 0.60);
*rimDir = normalize(vec3f(0.18, 0.52, (-0.83)));
*rimCol = vec3f(0.92, 0.96, 1.02);
}
}
}
}
fn glsl_main() {
var uv: vec2f = (((frag_coord_bu.xy - (vec2f(0.5) * uResolution.xy))) / vec2f(uResolution.y));
var puckCenter: vec2f = getPuckCenter();
var ro: vec3f;
var ta: vec3f;
var fov: f32;
if ((uCamMode == 1)) {
ta = vec3f((puckCenter.x + 0.18), (CARD_TOP + (PUCK_H * 0.76)), (puckCenter.y + 0.34));
ro = (ta + vec3f(0.32, 0.74, 0.96));
fov = 0.62;
}
else {
ta = vec3f(0.06, 0.24, (-0.02));
ro = vec3f(0.38, 1.98, 2.52);
fov = 0.60;
}
var ww: vec3f = normalize((ta - ro));
var uu: vec3f = normalize(cross(ww, vec3f(0.0, 1.0, 0.0)));
var vv: vec3f = cross(uu, ww);
var rd: vec3f = normalize((((vec3f(uv.x) * uu) + (vec3f(uv.y) * vv)) + (vec3f(((1.0 / fov))) * ww)));
var t: f32 = 0.0;
var tMax: f32 = 14.0;
var hit: bool = false;
for (var i: i32 = 0; (i < 120); i = i + 1) {
var p: vec3f = (ro + (rd * vec3f(t)));
var d: f32 = map(p);
if ((d < 0.00045)) {
hit = true;
break;
}
t = t + (d);
if ((t > tMax)) {
break;
}
}
var col: vec3f = (studioEnv(rd) * vec3f(0.45));
if (hit) {
var p: vec3f = (ro + (rd * vec3f(t)));
var N: vec3f = calcNormal(p);
var V: vec3f = (-rd);
var dHero: f32 = mapHero(p);
var isBench: bool = ((p.y <= (dHero + 0.001)));
var keyDir: vec3f;
var keyCol: vec3f;
var fillDir: vec3f;
var fillCol: vec3f;
var rimDir: vec3f;
var rimCol: vec3f;
getLightRig(&keyDir, &keyCol, &fillDir, &fillCol, &rimDir, &rimCol);
var shKey: f32 = calcSoftShadow((p + (N * vec3f(0.014))), keyDir, 4.5, 14.0);
var ao: f32 = calcAO(p, N);
var fwXZ: f32 = clamp(length(fwidth(p.xz)), 0.0005, 0.06);
if (isBench) {
var g1: f32 = (((noise2D((p.xz * vec2f(26.0))) - 0.5)) * 0.016);
var g2: f32 = (((noise2D((p.xz * vec2f(120.0))) - 0.5)) * 0.010);
var albedo: vec3f = select(((vec3f(0.138, 0.146, 0.158) + vec3f(g1)) + vec3f(g2)), vec3f(((0.155 + g1) + g2)), ((uLightMode == 1)));
var rough: f32 = 0.58;
var F0: vec3f = vec3f(0.038);
var NoL1: f32 = max(dot(N, keyDir), 0.0);
var NoL2: f32 = max(dot(N, fillDir), 0.0);
var NoL3: f32 = max(dot(N, rimDir), 0.0);
var NoV: f32 = max(dot(N, V), 0.001);
var H1: vec3f = normalize((keyDir + V));
var spec1: vec3f = ((vec3f((D_GGX(max(dot(N, H1), 0.0), (rough * rough)) * G_SchlickGGX(NoV, NoL1, rough))) * F_Schlick(max(dot(H1, V), 0.0), F0)) / vec3f(((((4.0 * NoV) * NoL1) + 1e-4))));
var diff: vec3f = (albedo / vec3f(PI));
col = (((((diff * vec3f(NoL1)) + (spec1 * vec3f(NoL1)))) * keyCol) * vec3f(shKey));
col = col + ((((diff * vec3f(NoL2)) * fillCol) * vec3f(ao)));
col = col + (((((diff * vec3f(NoL3)) * rimCol) * vec3f(0.45)) * vec3f(ao)));
var R: vec3f = reflect((-V), N);
var envSpec: vec3f = ((studioEnv(R) * F_Schlick(NoV, F0)) * vec3f(0.35));
col = col + (((((albedo * studioEnv(N)) * vec3f(0.38)) * vec3f(ao)) + (envSpec * vec3f(ao))));
var fog: f32 = smoothstep(3.5, 11.5, t);
col = mix(col, (studioEnv(rd) * vec3f(0.42)), fog);
}
else {
var dCard: f32 = sdCard(p);
var dPuck: f32 = sdFaceplate(p, puckCenter);
var isPuck: bool = ((dPuck <= (dCard + 0.0008)));
if ((!isPuck)) {
var albedo: vec3f = sampleTargetCard(p.xz, fwXZ);
if ((N.y < 0.7)) {
albedo = vec3f(0.84, 0.825, 0.79);
}
var rough: f32 = 0.46;
var F0: vec3f = vec3f(0.032);
var NoV: f32 = max(dot(N, V), 0.001);
var NoL1: f32 = max(dot(N, keyDir), 0.0);
var NoL2: f32 = max(dot(N, fillDir), 0.0);
var NoL3: f32 = max(dot(N, rimDir), 0.0);
var H1: vec3f = normalize((keyDir + V));
var spec1: vec3f = ((vec3f((D_GGX(max(dot(N, H1), 0.0), (rough * rough)) * G_SchlickGGX(NoV, NoL1, rough))) * F_Schlick(max(dot(H1, V), 0.0), F0)) / vec3f(((((4.0 * NoV) * NoL1) + 1e-4))));
var diff: vec3f = (albedo / vec3f(PI));
col = (((((diff * vec3f(NoL1)) + (spec1 * vec3f(NoL1)))) * keyCol) * vec3f(shKey));
col = col + ((((diff * vec3f(NoL2)) * fillCol) * vec3f(ao)));
col = col + (((((diff * vec3f(NoL3)) * rimCol) * vec3f(0.35)) * vec3f(ao)));
col = col + ((((albedo * studioEnv(N)) * vec3f(0.36)) * vec3f(ao)));
col = col + ((((studioEnv(reflect((-V), N)) * F_Schlick(NoV, F0)) * vec3f(0.18)) * vec3f(ao)));
}
else {
var localXZ: vec2f = (p.xz - puckCenter);
var rLocal: f32 = length(localXZ);
var NoV: f32 = max(dot(N, V), 0.001);
var topZone: f32 = smoothstep(0.82, 0.96, N.y);
var bevelZone: f32 = (smoothstep(0.25, 0.62, N.y) * ((1.0 - topZone)));
var sideZone: f32 = (1.0 - smoothstep(0.18, 0.42, N.y));
let fiberPitch: f32 = 0.0165;
var fp: vec2f = (localXZ / vec2f(fiberPitch));
var fwHex: f32 = clamp(length(fwidth(fp)), 0.005, 2.4);
var hg: vec4f = hexGrid(fp);
var dHex: f32 = sdHexagon(hg.xy);
var coreR: f32 = 0.42;
var aaHex: f32 = clamp((fwHex * 0.72), 0.008, 0.48);
var rawCore: f32 = (1.0 - smoothstep((coreR - aaHex), (coreR + aaHex), dHex));
var hexFade: f32 = smoothstep(0.32, 1.15, fwHex);
var coreMask: f32 = mix(rawCore, 0.74, hexFade);
var fiberRand: f32 = hash12(floor(((hg.zw * vec2f(2.0)) + vec2f(0.5))));
var fiberGain: f32 = mix((0.955 + (0.075 * fiberRand)), 1.0, hexFade);
var bp: vec2f = (localXZ / vec2f(((fiberPitch * 7.5))));
var fwB: f32 = clamp(length(fwidth(bp)), 0.002, 1.5);
var hb: vec4f = hexGrid(bp);
var dB: f32 = sdHexagon(hb.xy);
var aaB: f32 = clamp((fwB * 0.75), 0.004, 0.25);
var bundleSeam: f32 = mix(smoothstep((0.465 - aaB), (0.495 + aaB), dB), 0.0, smoothstep(0.28, 0.95, fwB));
var fiberWorldXZ: vec2f = (puckCenter + (hg.zw * vec2f(fiberPitch)));
var sampleXZ: vec2f = mix(fiberWorldXZ, p.xz, hexFade);
var overCard: f32 = (1.0 - smoothstep((-0.004), 0.004, sdBox2D(sampleXZ, (CARD_HALF - vec2f(0.01)))));
var underlying: vec3f = mix(vec3f(0.145, 0.152, 0.165), sampleTargetCard(sampleXZ, max(fwXZ, ((fiberPitch * 0.35) * ((1.0 - hexFade))))), overCard);
var glassTint: vec3f = select(vec3f(0.945, 0.985, 0.968), vec3f(0.96), ((uLightMode == 1)));
var cladCol: vec3f = select(vec3f(0.055, 0.068, 0.072), vec3f(0.075), ((uLightMode == 1)));
var coreProfile: f32 = mix((1.06 - (0.22 * smoothstep(0.0, coreR, dHex))), 1.0, hexFade);
var fopSurface: vec3f = mix(cladCol, (((underlying * glassTint) * vec3f(fiberGain)) * vec3f(coreProfile)), coreMask);
fopSurface = fopSurface * (((1.0 - (0.11 * bundleSeam))));
var topNoL1: f32 = max(dot(vec3f(0.0, 1.0, 0.0), keyDir), 0.0);
var topNoL2: f32 = max(dot(vec3f(0.0, 1.0, 0.0), fillDir), 0.0);
var topNoL3: f32 = max(dot(vec3f(0.0, 1.0, 0.0), rimDir), 0.0);
var topIrrad: vec3f = (((((((keyCol * vec3f(topNoL1)) * vec3f(0.92)) + ((fillCol * vec3f(topNoL2)) * vec3f(0.85))) + ((rimCol * vec3f(topNoL3)) * vec3f(0.35)))) / vec3f(PI)) + (studioEnv(vec3f(0.0, 1.0, 0.0)) * vec3f(0.36)));
var naCoupling: f32 = mix(0.68, 1.0, pow(NoV, 0.35));
var topTransmitted: vec3f = ((fopSurface * topIrrad) * vec3f(naCoupling));
var lDirs: array<vec3f, 3> = array<vec3f, 3>(keyDir, fillDir, rimDir);
var lCols: array<vec3f, 3> = array<vec3f, 3>((keyCol * vec3f(shKey)), (fillCol * vec3f(ao)), (rimCol * vec3f(0.95)));
var sideCol: vec3f = vec3f(0.0);
if (((sideZone + bevelZone) > 0.001)) {
var theta: f32 = atan2(localXZ.y, (localXZ.x + 1e-6));
var circCoord: f32 = ((theta * PUCK_R) / fiberPitch);
var fwCirc: f32 = clamp(abs(fwidth(circCoord)), 0.01, 2.5);
var striaPhase: f32 = fract(circCoord);
var striaWave: f32 = (0.5 + (0.5 * cos(((striaPhase * 2.0) * PI))));
var striaHash: f32 = hash11(floor(circCoord));
var striaFade: f32 = smoothstep(0.45, 1.6, fwCirc);
var stria: f32 = mix((0.68 + ((0.32 * striaWave) * ((0.75 + (0.5 * striaHash))))), 0.84, striaFade);
var bCoord: f32 = ((theta * PUCK_R) / ((fiberPitch * 7.5)));
var bSeam: f32 = mix(smoothstep(0.42, 0.50, abs((fract(bCoord) - 0.5))), 0.0, smoothstep(0.35, 1.2, abs(fwidth(bCoord))));
var upRef: vec3f = select(vec3f(0.0, 1.0, 0.0), vec3f(1.0, 0.0, 0.0), ((abs(N.y) > 0.99)));
var T_axis: vec3f = normalize(cross(upRef, N));
var B_axis: vec3f = normalize(cross(N, T_axis));
var sideBase: vec3f = select(vec3f(0.048, 0.060, 0.066), vec3f(0.068), ((uLightMode == 1)));
sideBase = sideBase * ((stria * ((1.0 - (0.16 * bSeam)))));
var hNorm: f32 = clamp((((p.y - CARD_TOP)) / PUCK_H), 0.0, 1.0);
var bottomBleed: f32 = (exp(((-hNorm) * 14.0)) * 0.22);
var cardEdgeCol: vec3f = sampleTargetCard(p.xz, max(fwXZ, 0.01));
sideBase = sideBase + (((cardEdgeCol * vec3f(bottomBleed)) * vec3f(0.35)));
var ax: f32 = 0.42;
var ay: f32 = 0.11;
var sideF0: vec3f = select(vec3f(0.095, 0.115, 0.125), vec3f(0.11), ((uLightMode == 1)));
for (var i: i32 = 0; (i < 3); i = i + 1) {
var L: vec3f = lDirs[i];
var NoL: f32 = max(dot(N, L), 0.0);
if ((NoL > 0.0)) {
var H: vec3f = normalize((L + V));
var NoH: f32 = max(dot(N, H), 0.0);
var ToH: f32 = dot(T_axis, H);
var BoH: f32 = dot(B_axis, H);
var VoH: f32 = max(dot(V, H), 0.0);
var D_aniso: f32 = D_GGX_Aniso(NoH, ToH, BoH, ax, ay);
var G_aniso: f32 = G_SchlickGGX(NoV, NoL, 0.26);
var F_aniso: vec3f = F_Schlick(VoH, sideF0);
var silkSpec: vec3f = (((vec3f((D_aniso * G_aniso)) * F_aniso)) / vec3f(((((4.0 * NoV) * NoL) + 1e-4))));
silkSpec = silkSpec * (mix(0.72, 1.32, stria));
sideCol = sideCol + ((((((sideBase / vec3f(PI)) + (silkSpec * vec3f(0.55)))) * vec3f(NoL)) * lCols[i]));
}
}
var R_side: vec3f = reflect((-V), N);
var envSide: vec3f = studioEnv(R_side);
sideCol = sideCol + ((((sideBase * studioEnv(N)) * vec3f(0.55)) * vec3f(ao)));
sideCol = sideCol + (((((envSide * F_Schlick(NoV, sideF0)) * vec3f(mix(0.65, 1.15, stria))) * vec3f(0.42)) * vec3f(ao)));
}
var bevelTint: vec3f = select(vec3f(0.16, 0.24, 0.22), vec3f(0.24), ((uLightMode == 1)));
var bevelCol: vec3f = mix(sideCol, ((topTransmitted * vec3f(0.72)) + ((bevelTint * studioEnv(N)) * vec3f(0.45))), 0.48);
var bodyCol: vec3f = (((topTransmitted * vec3f(topZone)) + (bevelCol * vec3f(bevelZone))) + (sideCol * vec3f(sideZone)));
var glassRough: f32 = mix(0.055, 0.024, topZone);
var glassF0: vec3f = vec3f(0.046);
var F_view: vec3f = F_Schlick(NoV, glassF0);
var coatSpec: vec3f = vec3f(0.0);
for (var i: i32 = 0; (i < 3); i = i + 1) {
var L: vec3f = lDirs[i];
var NoL: f32 = max(dot(N, L), 0.0);
if ((NoL > 0.0)) {
var H: vec3f = normalize((L + V));
var NoH: f32 = max(dot(N, H), 0.0);
var VoH: f32 = max(dot(V, H), 0.0);
var D: f32 = D_GGX(NoH, (glassRough * glassRough));
var G: f32 = G_SchlickGGX(NoV, NoL, glassRough);
var F: vec3f = F_Schlick(VoH, glassF0);
coatSpec = coatSpec + ((((((vec3f((D * G)) * F)) / vec3f(((((4.0 * NoV) * NoL) + 1e-4)))) * vec3f(NoL)) * lCols[i]));
}
}
var envRefl: vec3f = studioEnv(reflect((-V), N));
var rimCatch: f32 = ((pow((1.0 - NoV), 3.0) * bevelZone) * 0.35);
col = ((((bodyCol * ((vec3f(1.0) - (F_view * vec3f(0.85))))) + ((envRefl * F_view) * vec3f(mix(0.65, 0.92, topZone)))) + (coatSpec * vec3f(0.55))) + (envRefl * vec3f(rimCatch)));
}
}
}
if ((uLightMode == 1)) {
col = vec3f(dot(col, vec3f(0.2126, 0.7152, 0.0722)));
}
col = col * (0.96);
col = acesToneMap(col);
col = pow(clamp(col, vec3f(0.0), vec3f(1.0)), vec3f((1.0 / 2.2)));
fragColor_out = vec4f(col, 1.0);
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    uResolution = u.res;
    uTime = u.time;
    uOpen = u.open;
    uLightMode = u.light_mode;
    uCamMode = u.cam_mode;
    frag_coord_bu = vec4f(frag_coord.x, u.res.y - frag_coord.y, frag_coord.z, frag_coord.w);
    fragColor_out = vec4f(0.0);
    glsl_main();
    var c = fragColor_out;
    if (u.light_mode == 1) {
        let g = dot(c.rgb, vec3f(0.2126, 0.7152, 0.0722));
        c = vec4f(g, g, g, c.a);
    }
    return c;
}
