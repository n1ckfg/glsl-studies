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
const TAU: f32 = 6.28318530718;
const MAT_BENCH: f32 = 1.0;
const MAT_BAKELITE: f32 = 2.0;
const MAT_PIN: f32 = 3.0;
const MAT_CERAMIC: f32 = 4.0;
const MAT_ANODE: f32 = 5.0;
const MAT_CATH_7: f32 = 6.0;
const MAT_CATH_3: f32 = 7.0;
const MAT_CATH_8: f32 = 8.0;
const MAT_SUPPORT: f32 = 9.0;
fn rot2(a_in: f32) -> mat2x2f {
    var a: f32 = a_in;
var c: f32 = cos(a);
var s: f32 = sin(a);
return mat2x2f(c, (-s), s, c);
}
fn smin(a_in: f32, b_in: f32, k_in: f32) -> f32 {
    var a: f32 = a_in;
    var b: f32 = b_in;
    var k: f32 = k_in;
var h: f32 = clamp((0.5 + ((0.5 * ((b - a))) / k)), 0.0, 1.0);
return (mix(b, a, h) - ((k * h) * ((1.0 - h))));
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
fn sdArc2D(p_in: vec2f, center_in: vec2f, radius_in: f32, aStart_in: f32, aEnd_in: f32) -> f32 {
    var p: vec2f = p_in;
    var center: vec2f = center_in;
    var radius: f32 = radius_in;
    var aStart: f32 = aStart_in;
    var aEnd: f32 = aEnd_in;
var q: vec2f = (p - center);
var a: f32 = atan2(q.y, q.x);
var mid: f32 = (0.5 * ((aStart + aEnd)));
var halfSpan: f32 = (0.5 * ((aEnd - aStart)));
var da: f32 = (((((a - mid) + PI)) - (TAU) * floor((((a - mid) + PI)) / (TAU))) - PI);
if ((abs(da) <= halfSpan)) {
return abs((length(q) - radius));
}
var p1: vec2f = (center + (vec2f(radius) * vec2f(cos(aStart), sin(aStart))));
var p2: vec2f = (center + (vec2f(radius) * vec2f(cos(aEnd), sin(aEnd))));
return min(length((p - p1)), length((p - p2)));
}
fn sdCappedCylinder(p_in: vec3f, r_in: f32, h_in: f32) -> f32 {
    var p: vec3f = p_in;
    var r: f32 = r_in;
    var h: f32 = h_in;
var d: vec2f = (abs(vec2f(length(p.xz), p.y)) - vec2f(r, h));
return (min(max(d.x, d.y), 0.0) + length(max(d, vec2f(0.0))));
}
fn sdTorus(p_in: vec3f, t_in: vec2f) -> f32 {
    var p: vec3f = p_in;
    var t: vec2f = t_in;
var q: vec2f = vec2f((length(p.xz) - t.x), p.y);
return (length(q) - t.y);
}
fn sdCapsule(p_in: vec3f, a_in: vec3f, b_in: vec3f, r_in: f32) -> f32 {
    var p: vec3f = p_in;
    var a: vec3f = a_in;
    var b: vec3f = b_in;
    var r: f32 = r_in;
var pa: vec3f = (p - a);
var ba: vec3f = (b - a);
var h: f32 = clamp((dot(pa, ba) / dot(ba, ba)), 0.0, 1.0);
return (length((pa - (ba * vec3f(h)))) - r);
}
fn hash21(p_in: vec2f) -> f32 {
    var p: vec2f = p_in;
p = fract((p * vec2f(123.34, 456.21)));
p = p + (dot(p, (p + vec2f(45.32))));
return fract((p.x * p.y));
}
fn noise2D(p_in: vec2f) -> f32 {
    var p: vec2f = p_in;
var i: vec2f = floor(p);
var f: vec2f = fract(p);
f = ((f * f) * ((vec2f(3.0) - (vec2f(2.0) * f))));
var a: f32 = hash21(i);
var b: f32 = hash21((i + vec2f(1.0, 0.0)));
var c: f32 = hash21((i + vec2f(0.0, 1.0)));
var d: f32 = hash21((i + vec2f(1.0, 1.0)));
return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}
fn sdDigit7_2D(p_in: vec2f) -> f32 {
    var p: vec2f = p_in;
var d: f32 = sdSegment2D(p, vec2f((-0.175), 0.33), vec2f(0.185, 0.33));
d = min(d, sdSegment2D(p, vec2f((-0.175), 0.33), vec2f((-0.175), 0.255)));
d = min(d, sdSegment2D(p, vec2f(0.185, 0.33), vec2f(0.02, 0.02)));
d = min(d, sdSegment2D(p, vec2f(0.02, 0.02), vec2f((-0.075), (-0.34))));
return d;
}
fn sdDigit3_2D(p_in: vec2f) -> f32 {
    var p: vec2f = p_in;
var d: f32 = sdSegment2D(p, vec2f((-0.155), 0.33), vec2f(0.165, 0.33));
d = min(d, sdSegment2D(p, vec2f(0.165, 0.33), vec2f(0.005, 0.065)));
var arc: f32 = sdArc2D(p, vec2f(0.0, (-0.135)), 0.20, (-2.55), 1.52);
d = min(d, arc);
return d;
}
fn sdDigit8_2D(p_in: vec2f) -> f32 {
    var p: vec2f = p_in;
var qTop: vec2f = (((p - vec2f(0.0, 0.175))) * vec2f(1.05, 1.0));
var dTop: f32 = (abs((length(qTop) - 0.152)) / 1.05);
var qBot: vec2f = (((p - vec2f(0.0, (-0.155)))) * vec2f(1.02, 1.0));
var dBot: f32 = (abs((length(qBot) - 0.182)) / 1.02);
return min(dTop, dBot);
}
fn sdCathodeWire(d2d_in: f32, dz_in: f32, wireR_in: f32) -> f32 {
    var d2d: f32 = d2d_in;
    var dz: f32 = dz_in;
    var wireR: f32 = wireR_in;
var q: vec2f = vec2f(d2d, max((abs(dz) - 0.004), 0.0));
return (length(q) - wireR);
}
fn sdCathode7(p_in: vec3f) -> f32 {
    var p: vec3f = p_in;
var q: vec2f = (p.xy - vec2f(0.0, 1.04));
var d: f32 = sdCathodeWire(sdDigit7_2D(q), (p.z - 0.105), 0.0175);
var stem: f32 = sdCapsule(p, vec3f((-0.075), 0.70, 0.105), vec3f((-0.075), 0.38, 0.105), 0.0085);
return min(d, stem);
}
fn sdCathode3(p_in: vec3f) -> f32 {
    var p: vec3f = p_in;
var q: vec2f = (p.xy - vec2f(0.0, 1.04));
var d: f32 = sdCathodeWire(sdDigit3_2D(q), (p.z - 0.0), 0.0175);
var stem: f32 = sdCapsule(p, vec3f(0.0, 0.705, 0.0), vec3f(0.0, 0.38, 0.0), 0.0085);
return min(d, stem);
}
fn sdCathode8(p_in: vec3f) -> f32 {
    var p: vec3f = p_in;
var q: vec2f = (p.xy - vec2f(0.0, 1.04));
var d: f32 = sdCathodeWire(sdDigit8_2D(q), (p.z + 0.105), 0.0175);
var stem: f32 = sdCapsule(p, vec3f(0.09, 0.71, (-0.105)), vec3f(0.09, 0.38, (-0.105)), 0.0085);
return min(d, stem);
}
fn getActiveMix() -> f32 {
return smoothstep(0.12, 0.88, clamp(uOpen, 0.0, 1.0));
}
fn sdActiveGlowWire(p_in: vec3f, w7: ptr<function, f32>, w3: ptr<function, f32>) -> f32 {
    var p: vec3f = p_in;
var m: f32 = getActiveMix();
*w7 = (1.0 - m);
*w3 = m;
var q: vec2f = (p.xy - vec2f(0.0, 1.04));
var d7: f32 = sdCathodeWire(sdDigit7_2D(q), (p.z - 0.105), 0.0175);
var d3: f32 = sdCathodeWire(sdDigit3_2D(q), (p.z - 0.0), 0.0175);
return select(d7, d3, (((*w3) > 0.5)));
}
fn hexEdgeDist(uv_in: vec2f, sx_in: f32) -> f32 {
    var uv: vec2f = uv_in;
    var sx: f32 = sx_in;
var r: vec2f = vec2f(sx, (sx * 1.7320508));
var h: vec2f = (r * vec2f(0.5));
var a: vec2f = (((uv) - (r) * floor((uv) / (r))) - h);
var b: vec2f = ((((uv - h)) - (r) * floor(((uv - h)) / (r))) - h);
var gv: vec2f = select(b, a, ((dot(a, a) < dot(b, b))));
var q: vec2f = abs(gv);
var dCenter: f32 = max(dot(q, vec2f(0.5, 0.8660254)), q.x);
return max(0.0, (h.x - dCenter));
}
fn sdAnodeCage(p_in: vec3f) -> f32 {
    var p: vec3f = p_in;
let R: f32 = 0.375;
var r: f32 = length(p.xz);
var dShell: f32 = max((abs((r - R)) - 0.016), (abs((p.y - 1.04)) - 0.56));
if ((dShell > 0.08)) {
return dShell;
}
let sx: f32 = (((TAU * R)) / 18.0);
var theta: f32 = atan2(p.z, p.x);
var uv: vec2f = vec2f((theta * R), (p.y - 1.04));
var edge: f32 = hexEdgeDist(uv, sx);
var dy: f32 = max((abs((p.y - 1.04)) - 0.52), 0.0);
var dHex: f32 = (length(vec2f(length(vec2f((r - R), edge)), dy)) - 0.0052);
var dRingBot: f32 = sdTorus((p - vec3f(0.0, 0.52, 0.0)), vec2f(R, 0.0105));
var dRingTop: f32 = sdTorus((p - vec3f(0.0, 1.56, 0.0)), vec2f(R, 0.0105));
var dStrutL: f32 = sdCapsule(p, vec3f((-R), 0.38, 0.0), vec3f((-R), 1.56, 0.0), 0.009);
var dStrutR: f32 = sdCapsule(p, vec3f(R, 0.38, 0.0), vec3f(R, 1.56, 0.0), 0.009);
return min(min(dHex, min(dRingBot, dRingTop)), min(dStrutL, dStrutR));
}
fn sdBakeliteSocket(p_in: vec3f) -> f32 {
    var p: vec3f = p_in;
var dBase: f32 = (sdCappedCylinder((p - vec3f(0.0, 0.06, 0.0)), 0.585, 0.06) - 0.015);
var ang: f32 = atan2(p.z, p.x);
var flute: f32 = (((0.0045 * cos((ang * 24.0))) * smoothstep(0.08, 0.14, p.y)) * smoothstep(0.35, 0.29, p.y));
var dBody: f32 = (sdCappedCylinder((p - vec3f(0.0, 0.21, 0.0)), (0.535 + flute), 0.145) - 0.014);
var dCollar: f32 = (sdCappedCylinder((p - vec3f(0.0, 0.355, 0.0)), 0.505, 0.032) - 0.012);
var d: f32 = smin(dBase, dBody, 0.018);
d = smin(d, dCollar, 0.016);
var dGroove: f32 = sdTorus((p - vec3f(0.0, 0.065, 0.0)), vec2f(0.585, 0.020));
d = max(d, (-dGroove));
return d;
}
fn sdSocketPins(p_in: vec3f) -> f32 {
    var p: vec3f = p_in;
var r: f32 = length(p.xz);
if (((abs((r - 0.565)) > 0.12) || (p.y > 0.16))) {
return 1e4;
}
var ang: f32 = atan2(p.z, p.x);
var sector: f32 = (TAU / 11.0);
var a: f32 = ((((ang + (0.5 * sector))) - (sector) * floor(((ang + (0.5 * sector))) / (sector))) - (0.5 * sector));
var q: vec3f = vec3f(((r * cos(a)) - 0.565), (p.y - 0.055), (r * sin(a)));
return (sdCappedCylinder(q, 0.018, 0.048) - 0.004);
}
fn sdCeramicAndSupports(p_in: vec3f, isCeramic: ptr<function, f32>) -> f32 {
    var p: vec3f = p_in;
var dWafer: f32 = (sdCappedCylinder((p - vec3f(0.0, 0.40, 0.0)), 0.415, 0.022) - 0.006);
var ps: vec3f = vec3f((abs(p.x) - 0.285), (p.y - 1.04), p.z);
var dBeadBot: f32 = (sdCappedCylinder((ps - vec3f(0.0, (-0.42), 0.0)), 0.026, 0.022) - 0.004);
var dBeadTop: f32 = (sdCappedCylinder((ps - vec3f(0.0, 0.42, 0.0)), 0.026, 0.022) - 0.004);
var dCer: f32 = min(dWafer, min(dBeadBot, dBeadTop));
var dRod: f32 = sdCapsule(vec3f(abs(p.x), p.y, p.z), vec3f(0.285, 0.40, 0.0), vec3f(0.285, 1.54, 0.0), 0.011);
var dTopRing: f32 = sdTorus((p - vec3f(0.0, 1.62, 0.0)), vec2f(0.24, 0.012));
var dShield: f32 = (length(max((abs((p - vec3f(0.0, 1.04, (-0.215)))) - vec3f(0.22, 0.40, 0.006)), vec3f(0.0))) - 0.006);
var dSup: f32 = min(min(dRod, dTopRing), dShield);
*isCeramic = select(0.0, 1.0, ((dCer < dSup)));
return min(dCer, dSup);
}
fn sdGlassOuter(p_in: vec3f) -> f32 {
    var p: vec3f = p_in;
var dCyl: f32 = sdCappedCylinder((p - vec3f(0.0, 0.96, 0.0)), 0.485, 0.62);
var qDome: vec3f = (((p - vec3f(0.0, 1.55, 0.0))) * vec3f(1.0, 1.28, 1.0));
var dDome: f32 = (((length(qDome) - 0.485)) / 1.28);
var dBody: f32 = smin(dCyl, dDome, 0.085);
var tPip: f32 = clamp((((p.y - 1.90)) / 0.22), 0.0, 1.0);
var rPip: f32 = mix(0.082, 0.026, smoothstep(0.0, 1.0, tPip));
var dPip: f32 = sdCapsule(p, vec3f(0.0, 1.88, 0.0), vec3f(0.0, 2.11, 0.0), rPip);
var d: f32 = smin(dBody, dPip, 0.055);
d = max(d, (0.33 - p.y));
return d;
}
fn calcGlassNormal(p_in: vec3f) -> vec3f {
    var p: vec3f = p_in;
let k: vec2f = vec2f(1.0, (-1.0));
let h: f32 = 0.0014;
return normalize(((((k.xyy * vec3f(sdGlassOuter((p + (k.xyy * vec3f(h)))))) + (k.yyx * vec3f(sdGlassOuter((p + (k.yyx * vec3f(h))))))) + (k.yxy * vec3f(sdGlassOuter((p + (k.yxy * vec3f(h))))))) + (k.xxx * vec3f(sdGlassOuter((p + (k.xxx * vec3f(h))))))));
}
fn mapHeroMat(p_in: vec3f) -> vec2f {
    var p: vec3f = p_in;
var res: vec2f = vec2f(sdBakeliteSocket(p), MAT_BAKELITE);
var dPin: f32 = sdSocketPins(p);
if ((dPin < res.x)) {
res = vec2f(dPin, MAT_PIN);
}
if ((((length(p.xz) < 0.56) && (p.y > 0.30)) && (p.y < 1.80))) {
var isCer: f32 = 0.0;
var dCS: f32 = sdCeramicAndSupports(p, &isCer);
if ((dCS < res.x)) {
res = vec2f(dCS, select(MAT_SUPPORT, MAT_CERAMIC, ((isCer > 0.5))));
}
var dAn: f32 = sdAnodeCage(p);
if ((dAn < res.x)) {
res = vec2f(dAn, MAT_ANODE);
}
var d7: f32 = sdCathode7(p);
if ((d7 < res.x)) {
res = vec2f(d7, MAT_CATH_7);
}
var d3: f32 = sdCathode3(p);
if ((d3 < res.x)) {
res = vec2f(d3, MAT_CATH_3);
}
var d8: f32 = sdCathode8(p);
if ((d8 < res.x)) {
res = vec2f(d8, MAT_CATH_8);
}
}
return res;
}
fn mapHero(p_in: vec3f) -> f32 {
    var p: vec3f = p_in;
return mapHeroMat(p).x;
}
fn mapScene(p_in: vec3f) -> f32 {
    var p: vec3f = p_in;
return min(p.y, mapHero(p));
}
fn calcNormal(p_in: vec3f) -> vec3f {
    var p: vec3f = p_in;
let k: vec2f = vec2f(1.0, (-1.0));
let h: f32 = 0.0012;
return normalize(((((k.xyy * vec3f(mapHero((p + (k.xyy * vec3f(h)))))) + (k.yyx * vec3f(mapHero((p + (k.yyx * vec3f(h))))))) + (k.yxy * vec3f(mapHero((p + (k.yxy * vec3f(h))))))) + (k.xxx * vec3f(mapHero((p + (k.xxx * vec3f(h))))))));
}
fn calcSoftShadow(ro_in: vec3f, rd_in: vec3f, k_in: f32) -> f32 {
    var ro: vec3f = ro_in;
    var rd: vec3f = rd_in;
    var k: f32 = k_in;
var res: f32 = 1.0;
var t: f32 = 0.025;
for (var i: i32 = 0; (i < 48); i = i + 1) {
var h: f32 = mapHero((ro + (rd * vec3f(t))));
if ((h < 0.0005)) {
return 0.0;
}
res = min(res, ((k * h) / t));
t = t + (max(h, 0.015));
if ((t > 6.0)) {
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
for (var i: i32 = 0; (i < 5); i = i + 1) {
var h: f32 = (0.02 + (0.055 * f32(i)));
var d: f32 = mapScene((p + (n * vec3f(h))));
occ = occ + ((((h - d)) * sca));
sca = sca * (0.72);
}
return clamp((1.0 - (2.4 * occ)), 0.15, 1.0);
}
fn evalStudioEnv(rd_in: vec3f, mode_in: i32) -> vec3f {
    var rd: vec3f = rd_in;
    var mode: i32 = mode_in;
var y: f32 = clamp(rd.y, (-1.0), 1.0);
var baseCol: vec3f = mix(vec3f(0.055, 0.058, 0.064), vec3f(0.11, 0.118, 0.132), smoothstep((-0.2), 0.75, y));
if ((mode == 1)) {
baseCol = mix(vec3f(0.11), vec3f(0.24), smoothstep((-0.2), 0.75, y));
}
else {
if ((mode == 2)) {
baseCol = mix(vec3f(0.045, 0.047, 0.052), vec3f(0.09, 0.095, 0.105), smoothstep((-0.2), 0.7, y));
}
else {
if ((mode == 3)) {
baseCol = mix(vec3f(0.06, 0.065, 0.075), vec3f(0.14, 0.15, 0.17), smoothstep((-0.2), 0.7, y));
}
}
}
var az: f32 = atan2(rd.z, rd.x);
var keyStrip: f32 = ((smoothstep(0.32, 0.06, abs((az - 2.25))) * smoothstep((-0.15), 0.12, y)) * smoothstep(0.88, 0.55, y));
var rimStrip: f32 = ((smoothstep(0.26, 0.05, abs((az + 0.65))) * smoothstep((-0.10), 0.18, y)) * smoothstep(0.86, 0.50, y));
var topBox: f32 = smoothstep(0.62, 0.88, y);
var backPanel: f32 = ((smoothstep(0.42, 0.08, abs(((((((az + PI) + PI)) - (TAU) * floor((((az + PI) + PI)) / (TAU))) - PI) - ((-1.57))))) * smoothstep((-0.1), 0.2, y)) * smoothstep(0.85, 0.45, y));
var negFlagL: f32 = ((smoothstep(0.22, 0.04, abs((az - 1.15))) * smoothstep((-0.2), 0.1, y)) * smoothstep(0.75, 0.45, y));
var negFlagR: f32 = ((smoothstep(0.22, 0.04, abs((az - 2.95))) * smoothstep((-0.2), 0.1, y)) * smoothstep(0.75, 0.45, y));
baseCol = baseCol * (((1.0 - (0.62 * max(negFlagL, negFlagR)))));
var keyCol: vec3f = select(vec3f(1.15, 1.08, 0.98), vec3f(1.15), ((mode == 1)));
var rimCol: vec3f = select(vec3f(0.78, 0.88, 1.05), vec3f(0.95), ((mode == 1)));
var topCol: vec3f = select(vec3f(0.72, 0.76, 0.84), vec3f(0.80), ((mode == 1)));
if ((mode == 0)) {
baseCol = baseCol + (((((vec3f(keyStrip) * keyCol) * vec3f(1.35)) + ((vec3f(rimStrip) * rimCol) * vec3f(1.10))) + ((vec3f(topBox) * topCol) * vec3f(0.65))));
}
else {
if ((mode == 1)) {
baseCol = baseCol + (((((vec3f(keyStrip) * keyCol) * vec3f(1.45)) + ((vec3f(rimStrip) * rimCol) * vec3f(1.15))) + ((vec3f(topBox) * topCol) * vec3f(0.85))));
}
else {
if ((mode == 2)) {
var grazeStrip: f32 = ((smoothstep(0.24, 0.04, abs((az - 0.08))) * smoothstep((-0.08), 0.12, y)) * smoothstep(0.55, 0.25, y));
baseCol = baseCol + ((((vec3f(grazeStrip) * vec3f(1.45, 1.32, 1.18)) + ((vec3f(rimStrip) * rimCol) * vec3f(0.45))) + ((vec3f(topBox) * topCol) * vec3f(0.25))));
}
else {
baseCol = baseCol + (((((vec3f(backPanel) * vec3f(1.55, 1.62, 1.75)) + ((vec3f(keyStrip) * keyCol) * vec3f(0.45))) + ((vec3f(rimStrip) * rimCol) * vec3f(1.35))) + ((vec3f(topBox) * topCol) * vec3f(0.55))));
}
}
}
return baseCol;
}
fn getLights(mode_in: i32, l1Dir: ptr<function, vec3f>, l1Col: ptr<function, vec3f>, l2Dir: ptr<function, vec3f>, l2Col: ptr<function, vec3f>) {
    var mode: i32 = mode_in;
if ((mode == 0)) {
*l1Dir = normalize(vec3f((-0.72), 0.78, 0.58));
*l1Col = vec3f(1.45, 1.38, 1.28);
*l2Dir = normalize(vec3f(0.82, 0.45, (-0.55)));
*l2Col = vec3f(0.70, 0.82, 1.02);
}
else {
if ((mode == 1)) {
*l1Dir = normalize(vec3f((-0.68), 0.82, 0.62));
*l1Col = vec3f(1.65);
*l2Dir = normalize(vec3f(0.78, 0.52, (-0.45)));
*l2Col = vec3f(0.95);
}
else {
if ((mode == 2)) {
*l1Dir = normalize(vec3f(0.95, 0.22, 0.20));
*l1Col = vec3f(1.85, 1.68, 1.48);
*l2Dir = normalize(vec3f((-0.75), 0.35, (-0.55)));
*l2Col = vec3f(0.45, 0.52, 0.65);
}
else {
*l1Dir = normalize(vec3f(0.18, 0.42, (-0.92)));
*l1Col = vec3f(1.95, 2.02, 2.15);
*l2Dir = normalize(vec3f((-0.78), 0.58, 0.35));
*l2Col = vec3f(0.65, 0.70, 0.78);
}
}
}
}
fn fresnelSchlick(cosTheta_in: f32, F0_in: vec3f) -> vec3f {
    var cosTheta: f32 = cosTheta_in;
    var F0: vec3f = F0_in;
return (F0 + (((vec3f(1.0) - F0)) * vec3f(pow(clamp((1.0 - cosTheta), 0.0, 1.0), 5.0))));
}
fn distGGX(NdotH_in: f32, rough_in: f32) -> f32 {
    var NdotH: f32 = NdotH_in;
    var rough: f32 = rough_in;
var a: f32 = (rough * rough);
var a2: f32 = (a * a);
var d: f32 = ((((NdotH * NdotH)) * ((a2 - 1.0))) + 1.0);
return (a2 / ((((PI * d) * d) + 1e-5)));
}
fn geomSmith(NdotV_in: f32, NdotL_in: f32, rough_in: f32) -> f32 {
    var NdotV: f32 = NdotV_in;
    var NdotL: f32 = NdotL_in;
    var rough: f32 = rough_in;
var r: f32 = (rough + 1.0);
var k: f32 = (((r * r)) * 0.125);
var g1: f32 = (NdotV / (((NdotV * ((1.0 - k))) + k)));
var g2: f32 = (NdotL / (((NdotL * ((1.0 - k))) + k)));
return (g1 * g2);
}
fn pbrLight(N_in: vec3f, V_in: vec3f, L_in: vec3f, lCol_in: vec3f, albedo_in: vec3f, rough_in: f32, metal_in: f32) -> vec3f {
    var N: vec3f = N_in;
    var V: vec3f = V_in;
    var L: vec3f = L_in;
    var lCol: vec3f = lCol_in;
    var albedo: vec3f = albedo_in;
    var rough: f32 = rough_in;
    var metal: f32 = metal_in;
var NdotL: f32 = max(dot(N, L), 0.0);
if ((NdotL <= 0.0)) {
return vec3f(0.0);
}
var NdotV: f32 = max(dot(N, V), 0.001);
var H: vec3f = normalize((V + L));
var NdotH: f32 = max(dot(N, H), 0.0);
var VdotH: f32 = max(dot(V, H), 0.0);
var F0: vec3f = mix(vec3f(0.04), albedo, metal);
var F: vec3f = fresnelSchlick(VdotH, F0);
var D: f32 = distGGX(NdotH, rough);
var G: f32 = geomSmith(NdotV, NdotL, rough);
var spec: vec3f = (((vec3f((D * G)) * F)) / vec3f(((((4.0 * NdotV) * NdotL) + 0.001))));
var kD: vec3f = (((vec3f(1.0) - F)) * vec3f(((1.0 - metal))));
return ((((((kD * albedo) / vec3f(PI)) + spec)) * lCol) * vec3f(NdotL));
}
fn evalNeonIllumination(p_in: vec3f, N_in: vec3f, V_in: vec3f, albedo_in: vec3f, rough_in: f32, metal_in: f32, neonGain_in: f32) -> vec3f {
    var p: vec3f = p_in;
    var N: vec3f = N_in;
    var V: vec3f = V_in;
    var albedo: vec3f = albedo_in;
    var rough: f32 = rough_in;
    var metal: f32 = metal_in;
    var neonGain: f32 = neonGain_in;
if ((neonGain <= 0.001)) {
return vec3f(0.0);
}
var m: f32 = getActiveMix();
var w7: f32 = (1.0 - m);
var w3: f32 = m;
var c7: vec3f = vec3f(0.0, 1.04, 0.105);
var c3: vec3f = vec3f(0.0, 1.04, 0.000);
var neonCenter: vec3f = mix(c7, c3, m);
var q: vec2f = (p.xy - vec2f(0.0, 1.04));
var d7: f32 = sdCathodeWire(sdDigit7_2D(q), (p.z - 0.105), 0.0175);
var d3: f32 = sdCathodeWire(sdDigit3_2D(q), (p.z - 0.0), 0.0175);
var dAct: f32 = mix(d7, d3, m);
var toCenter: vec3f = (neonCenter - p);
var distC: f32 = length(toCenter);
var L: vec3f = (toCenter / vec3f(max(distC, 0.001)));
var attenLocal: f32 = (1.0 / (((1.0 + ((18.0 * max(dAct, 0.0)) * max(dAct, 0.0))) + (4.5 * max(dAct, 0.0)))));
var attenWide: f32 = (1.0 / ((1.0 + ((1.45 * distC) * distC))));
var pulse: f32 = (0.97 + (0.03 * sin(((uTime * 11.0) + (p.y * 4.0)))));
var neonCol: vec3f = ((vec3f(1.0, 0.30, 0.035) * vec3f(neonGain)) * vec3f(pulse));
var wrapDiff: f32 = clamp((((dot(N, L) + 0.45)) / 1.45), 0.0, 1.0);
var specContrib: vec3f = pbrLight(N, V, L, (neonCol * vec3f((((1.8 * attenLocal) + (0.85 * attenWide))))), albedo, max(rough, 0.18), metal);
var diffContrib: vec3f = ((((((albedo * vec3f(((1.0 - (metal * 0.55))))) / vec3f(PI))) * neonCol) * vec3f(wrapDiff)) * vec3f((((1.35 * attenLocal) + (0.65 * attenWide)))));
return (diffContrib + specContrib);
}
fn shadeSolid(p_in: vec3f, N_in: vec3f, V_in: vec3f, matID_in: f32, isBench_in: bool, mode_in: i32, neonGain_in: f32) -> vec3f {
    var p: vec3f = p_in;
    var N: vec3f = N_in;
    var V: vec3f = V_in;
    var matID: f32 = matID_in;
    var isBench: bool = isBench_in;
    var mode: i32 = mode_in;
    var neonGain: f32 = neonGain_in;
var albedo: vec3f = vec3f(0.2);
var rough: f32 = 0.4;
var metal: f32 = 0.0;
var emissive: vec3f = vec3f(0.0);
var mOpen: f32 = getActiveMix();
var w7: f32 = (1.0 - mOpen);
var w3: f32 = mOpen;
if (isBench) {
var g1: f32 = noise2D((p.xz * vec2f(18.0)));
var g2: f32 = noise2D((p.xz * vec2f(75.0)));
var grain: f32 = (0.88 + (0.12 * (((0.65 * g1) + (0.35 * g2)))));
albedo = ((select(vec3f(0.085, 0.090, 0.100), vec3f(0.14), ((mode == 1)))) * vec3f(grain));
rough = mix(0.32, 0.44, g1);
metal = 0.08;
}
else {
if ((matID < 2.5)) {
var micro: f32 = noise2D(((p.xz * vec2f(40.0)) + vec2f((p.y * 25.0))));
albedo = select((vec3f(0.055, 0.050, 0.048) * vec3f(((0.9 + (0.2 * micro))))), vec3f((0.14 + (0.02 * micro))), ((mode == 1)));
rough = mix(0.20, 0.28, micro);
metal = 0.02;
}
else {
if ((matID < 3.5)) {
albedo = select(vec3f(0.76, 0.64, 0.42), vec3f(0.68), ((mode == 1)));
rough = 0.22;
metal = 0.92;
}
else {
if ((matID < 4.5)) {
albedo = select(vec3f(0.78, 0.75, 0.70), vec3f(0.74), ((mode == 1)));
rough = 0.62;
metal = 0.0;
}
else {
if ((matID < 5.5)) {
albedo = select(vec3f(0.56, 0.58, 0.62), vec3f(0.64), ((mode == 1)));
rough = 0.26;
metal = 0.88;
}
else {
if ((matID < 8.5)) {
albedo = select(vec3f(0.34, 0.35, 0.38), vec3f(0.52), ((mode == 1)));
rough = 0.28;
metal = 0.85;
var act: f32 = 0.0;
if ((abs((matID - MAT_CATH_7)) < 0.4)) {
act = w7;
}
if ((abs((matID - MAT_CATH_3)) < 0.4)) {
act = w3;
}
if (((act > 0.001) && (neonGain > 0.001))) {
var bodyMask: f32 = smoothstep(0.67, 0.73, p.y);
var pulse: f32 = (0.96 + (0.04 * sin(((uTime * 13.0) + (p.y * 8.0)))));
var rimBoost: f32 = (0.75 + (0.45 * ((1.0 - max(dot(N, V), 0.0)))));
emissive = (vec3f(1.0, 0.44, 0.09) * vec3f(((((((2.6 * act) * bodyMask) * neonGain) * pulse) * rimBoost))));
}
}
else {
albedo = select(vec3f(0.24, 0.25, 0.28), vec3f(0.42), ((mode == 1)));
rough = 0.34;
metal = 0.82;
}
}
}
}
}
}
var l1Dir: vec3f;
var l1Col: vec3f;
var l2Dir: vec3f;
var l2Col: vec3f;
getLights(mode, &l1Dir, &l1Col, &l2Dir, &l2Col);
var sh1: f32 = calcSoftShadow((p + (N * vec3f(0.014))), l1Dir, 10.0);
var sh2: f32 = calcSoftShadow((p + (N * vec3f(0.014))), l2Dir, 8.0);
var ao: f32 = calcAO(p, N);
var col: vec3f = vec3f(0.0);
col = col + ((pbrLight(N, V, l1Dir, l1Col, albedo, rough, metal) * vec3f(sh1)));
col = col + ((pbrLight(N, V, l2Dir, l2Col, albedo, rough, metal) * vec3f(sh2)));
var R: vec3f = reflect((-V), N);
var envSpec: vec3f = evalStudioEnv(R, mode);
var envDiff: vec3f = evalStudioEnv(N, mode);
var F0: vec3f = mix(vec3f(0.04), albedo, metal);
var F: vec3f = fresnelSchlick(max(dot(N, V), 0.0), F0);
var specAtten: f32 = mix(1.0, 0.25, rough);
col = col + ((((((((((vec3f(1.0) - F)) * vec3f(((1.0 - metal)))) * albedo) * envDiff) * vec3f(0.55)) + (((F * envSpec) * vec3f(specAtten)) * vec3f(0.75)))) * vec3f(ao)));
var neonLight: vec3f = evalNeonIllumination(p, N, V, albedo, rough, metal, neonGain);
if (isBench) {
var rBench: f32 = length(p.xz);
var benchShadow: f32 = smoothstep(0.45, 0.78, rBench);
var benchSpill: f32 = (exp((((-0.85) * rBench) * rBench)) * ((0.35 + (0.65 * benchShadow))));
neonLight = neonLight * (0.85);
neonLight = neonLight + (((vec3f(1.0, 0.28, 0.03) * vec3f((((0.28 * neonGain) * benchSpill)))) * ((vec3f(0.4) + ((vec3f(0.6) * albedo) * vec3f(4.0))))));
}
col = col + (neonLight);
col = col + (emissive);
return col;
}
fn integrateNeonPlasma(ro_in: vec3f, rd_in: vec3f, tStart_in: f32, tEnd_in: f32, neonGain_in: f32) -> vec3f {
    var ro: vec3f = ro_in;
    var rd: vec3f = rd_in;
    var tStart: f32 = tStart_in;
    var tEnd: f32 = tEnd_in;
    var neonGain: f32 = neonGain_in;
if (((neonGain <= 0.001) || (tEnd <= tStart))) {
return vec3f(0.0);
}
var m: f32 = getActiveMix();
var w7: f32 = (1.0 - m);
var w3: f32 = m;
let STEPS: i32 = 28;
var dt: f32 = (((tEnd - tStart)) / f32(STEPS));
var accum: vec3f = vec3f(0.0);
for (var i: i32 = 0; (i < STEPS); i = i + 1) {
var t: f32 = (tStart + (((f32(i) + 0.5)) * dt));
var p: vec3f = (ro + (rd * vec3f(t)));
if ((((length(p.xz) > 0.44) || (p.y < 0.62)) || (p.y > 1.48))) {
continue;
}
var q: vec2f = (p.xy - vec2f(0.0, 1.04));
var dens: f32 = 0.0;
if ((w7 > 0.01)) {
var d7: f32 = sdCathodeWire(sdDigit7_2D(q), (p.z - 0.105), 0.0175);
var core7: f32 = exp(((-max(d7, 0.0)) * 52.0));
var halo7: f32 = exp(((-max(d7, 0.0)) * 14.5));
dens = dens + ((w7 * (((1.35 * core7) + (0.42 * halo7)))));
}
if ((w3 > 0.01)) {
var d3: f32 = sdCathodeWire(sdDigit3_2D(q), (p.z - 0.0), 0.0175);
var core3: f32 = exp(((-max(d3, 0.0)) * 52.0));
var halo3: f32 = exp(((-max(d3, 0.0)) * 14.5));
dens = dens + ((w3 * (((1.35 * core3) + (0.42 * halo3)))));
}
if ((dens > 0.001)) {
var shimmer: f32 = (0.94 + (0.06 * sin((((uTime * 9.5) + (p.y * 14.0)) + (p.x * 9.0)))));
var plasmaCol: vec3f = mix(vec3f(0.95, 0.14, 0.01), vec3f(1.0, 0.50, 0.11), clamp((dens * 0.65), 0.0, 1.0));
accum = accum + ((plasmaCol * vec3f(((((dens * shimmer) * dt) * 3.1)))));
}
}
return (accum * vec3f(neonGain));
}
fn marchGlass(ro_in: vec3f, rd_in: vec3f, tMax_in: f32, tHit: ptr<function, f32>) -> bool {
    var ro: vec3f = ro_in;
    var rd: vec3f = rd_in;
    var tMax: f32 = tMax_in;
var t: f32 = 0.02;
for (var i: i32 = 0; (i < 64); i = i + 1) {
var p: vec3f = (ro + (rd * vec3f(t)));
var d: f32 = sdGlassOuter(p);
if ((d < 0.0008)) {
*tHit = t;
return true;
}
t = t + ((d * 0.92));
if ((t > tMax)) {
break;
}
}
*tHit = tMax;
return false;
}
fn marchSolid(ro_in: vec3f, rd_in: vec3f, tMin_in: f32, tMax_in: f32, tHit: ptr<function, f32>, matID: ptr<function, f32>, isBench: ptr<function, bool>) -> bool {
    var ro: vec3f = ro_in;
    var rd: vec3f = rd_in;
    var tMin: f32 = tMin_in;
    var tMax: f32 = tMax_in;
var t: f32 = tMin;
*isBench = false;
*matID = 0.0;
for (var i: i32 = 0; (i < 110); i = i + 1) {
var p: vec3f = (ro + (rd * vec3f(t)));
var hm: vec2f = mapHeroMat(p);
var dHero: f32 = hm.x;
var d: f32 = min(p.y, dHero);
if ((d < 0.0007)) {
*tHit = t;
*isBench = ((p.y <= (dHero + 0.001)));
*matID = select(hm.y, MAT_BENCH, (*isBench));
return true;
}
var stepScale: f32 = select(0.92, 0.72, ((((length(p.xz) < 0.46) && (p.y > 0.42)) && (p.y < 1.65))));
t = t + ((d * stepScale));
if ((t > tMax)) {
break;
}
}
*tHit = tMax;
return false;
}
fn estimateGlassExit(ro_in: vec3f, rd_in: vec3f) -> f32 {
    var ro: vec3f = ro_in;
    var rd: vec3f = rd_in;
var t: f32 = 0.08;
for (var i: i32 = 0; (i < 32); i = i + 1) {
var p: vec3f = (ro + (rd * vec3f(t)));
var d: f32 = (-sdGlassOuter(p));
if ((d < 0.002)) {
return t;
}
t = t + (max((d * 0.9), 0.02));
if ((t > 1.8)) {
break;
}
}
return 1.2;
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
fn glsl_main() {
var uv: vec2f = (((frag_coord_bu.xy - vec2f((0.5 * uResolution)))) / vec2f(min(uResolution.x, uResolution.y)));
var sway: f32 = (sin((uTime * 0.35)) * 0.08);
var ro: vec3f;
var ta: vec3f;
var focal: f32;
if ((uCamMode == 1)) {
ro = vec3f((0.46 + (sway * 0.35)), 1.08, 1.48);
ta = vec3f(0.0, 1.04, 0.0);
focal = 2.45;
}
else {
ro = vec3f((0.62 + sway), 1.24, 3.15);
ta = vec3f(0.0, 1.02, 0.0);
focal = 1.65;
}
var cw: vec3f = normalize((ta - ro));
var cu: vec3f = normalize(cross(cw, vec3f(0.0, 1.0, 0.0)));
var cv: vec3f = cross(cu, cw);
var rd: vec3f = normalize((((vec3f(uv.x) * cu) + (vec3f(uv.y) * cv)) + (vec3f(focal) * cw)));
var mode: i32 = uLightMode;
var neonGain: f32 = select(1.0, 0.0, ((mode == 1)));
var col: vec3f = evalStudioEnv(rd, mode);
var tGlass: f32;
var hitGlass: bool = marchGlass(ro, rd, 12.0, &tGlass);
var tSolid: f32;
var matID: f32;
var isBench: bool;
var hitSolid: bool = marchSolid(ro, rd, 0.02, 12.0, &tSolid, &matID, &isBench);
if ((hitGlass && (((!hitSolid) || (tGlass < tSolid))))) {
var pG: vec3f = (ro + (rd * vec3f(tGlass)));
var nG: vec3f = calcGlassNormal(pG);
var Vg: vec3f = (-rd);
var NdotV: f32 = max(dot(nG, Vg), 0.0);
var rdRefr: vec3f = glsl_refract3(rd, nG, (1.0 / 1.47));
var rdIn: vec3f = normalize(mix(rd, rdRefr, 0.28));
var pInStart: vec3f = (pG + (rdIn * vec3f(0.018)));
var tInSolid: f32;
var inMatID: f32;
var inIsBench: bool;
var hitIn: bool = marchSolid(pInStart, rdIn, 0.005, 8.0, &tInSolid, &inMatID, &inIsBench);
var tGlassExit: f32 = estimateGlassExit(pInStart, rdIn);
var tPlasmaEnd: f32 = select(tGlassExit, min(tInSolid, tGlassExit), hitIn);
var interiorCol: vec3f;
if (hitIn) {
var pIn: vec3f = (pInStart + (rdIn * vec3f(tInSolid)));
var nIn: vec3f = select(calcNormal(pIn), vec3f(0.0, 1.0, 0.0), inIsBench);
interiorCol = shadeSolid(pIn, nIn, (-rdIn), inMatID, inIsBench, mode, neonGain);
}
else {
interiorCol = evalStudioEnv(rdIn, mode);
}
var plasma: vec3f = integrateNeonPlasma(pInStart, rdIn, 0.01, tPlasmaEnd, neonGain);
interiorCol = interiorCol + (plasma);
var edgeRim: f32 = pow((1.0 - NdotV), 3.0);
var pipGlow: f32 = smoothstep(1.65, 2.08, pG.y);
var glassTint: vec3f = select(mix(vec3f(0.95, 0.97, 0.96), vec3f(0.68, 0.78, 0.76), edgeRim), mix(vec3f(0.96), vec3f(0.76), edgeRim), ((mode == 1)));
var F: f32 = (0.045 + (0.955 * pow((1.0 - NdotV), 4.6)));
var R: vec3f = reflect(rd, nG);
var reflCol: vec3f = evalStudioEnv(R, mode);
var l1Dir: vec3f;
var l1Col: vec3f;
var l2Dir: vec3f;
var l2Col: vec3f;
getLights(mode, &l1Dir, &l1Col, &l2Dir, &l2Col);
var H1: vec3f = normalize((Vg + l1Dir));
var H2: vec3f = normalize((Vg + l2Dir));
var spec1: f32 = pow(max(dot(nG, H1), 0.0), 180.0);
var spec2: f32 = pow(max(dot(nG, H2), 0.0), 140.0);
reflCol = reflCol + ((((l1Col * vec3f(spec1)) * vec3f(1.45)) + ((l2Col * vec3f(spec2)) * vec3f(1.05))));
var verticalBand: f32 = (smoothstep(0.32, 0.65, pG.y) * smoothstep(2.14, 1.55, pG.y));
var neonGlassRim: vec3f = ((vec3f(1.0, 0.32, 0.04) * vec3f(neonGain)) * vec3f(((((0.48 * edgeRim) * verticalBand) + ((0.22 * edgeRim) * pipGlow)))));
col = ((((interiorCol * glassTint) * vec3f(((1.0 - (F * 0.82))))) + (reflCol * vec3f(F))) + neonGlassRim);
}
else {
if (hitSolid) {
var p: vec3f = (ro + (rd * vec3f(tSolid)));
var N: vec3f = select(calcNormal(p), vec3f(0.0, 1.0, 0.0), isBench);
col = shadeSolid(p, N, (-rd), matID, isBench, mode, neonGain);
if (isBench) {
var fog: f32 = (1.0 - exp((((-0.022) * tSolid) * tSolid)));
var bg: vec3f = evalStudioEnv(rd, mode);
col = mix(col, bg, clamp(fog, 0.0, 0.88));
}
}
}
if ((mode == 1)) {
var lum: f32 = dot(col, vec3f(0.2126, 0.7152, 0.0722));
col = vec3f(lum);
}
col = col * (select(0.92, 0.98, ((mode == 1))));
col = acesToneMap(col);
var vig: f32 = (1.0 - (0.14 * dot(uv, uv)));
col = col * (clamp(vig, 0.72, 1.0));
col = pow(clamp(col, vec3f(0.0), vec3f(1.0)), vec3f((1.0 / 2.2)));
col = mix(vec3f(0.045), vec3f(0.955), col);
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
