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
const SCREEN_YC: f32 = 0.99;
const SCREEN_HW: f32 = 0.85;
const SCREEN_HH: f32 = 0.62;
const GLASS_THICK: f32 = 0.088;
const MAT_BEZEL: f32 = 1.0;
const MAT_BEZEL_TRIM: f32 = 2.0;
const MAT_GLASS: f32 = 3.0;
const MAT_METAL: f32 = 4.0;
const MAT_RUBBER: f32 = 5.0;
const MAT_LED: f32 = 6.0;
const MAT_KNOB: f32 = 7.0;
fn hash12(p_in: vec2f) -> f32 {
    var p: vec2f = p_in;
var p3: vec3f = fract((vec3f(p.xyx) * vec3f(0.1031)));
p3 = p3 + (dot(p3, (p3.yzx + vec3f(33.33))));
return fract((((p3.x + p3.y)) * p3.z));
}
fn valueNoise(p_in: vec2f) -> f32 {
    var p: vec2f = p_in;
var i: vec2f = floor(p);
var f: vec2f = fract(p);
f = ((f * f) * ((vec2f(3.0) - (vec2f(2.0) * f))));
var a: f32 = hash12(i);
var b: f32 = hash12((i + vec2f(1.0, 0.0)));
var c: f32 = hash12((i + vec2f(0.0, 1.0)));
var d: f32 = hash12((i + vec2f(1.0, 1.0)));
return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}
fn fbm2(p_in: vec2f) -> f32 {
    var p: vec2f = p_in;
var v: f32 = 0.0;
var a: f32 = 0.5;
var m: mat2x2f = mat2x2f(0.80, 0.60, (-0.60), 0.80);
for (var i: i32 = 0; (i < 3); i = i + 1) {
v = v + ((a * valueNoise(p)));
p = (((m * p) * vec2f(2.03)) + vec2f(17.1));
a = a * (0.5);
}
return v;
}
fn sdBox(p_in: vec3f, b_in: vec3f) -> f32 {
    var p: vec3f = p_in;
    var b: vec3f = b_in;
var q: vec3f = (abs(p) - b);
return (length(max(q, vec3f(0.0))) + min(max(q.x, max(q.y, q.z)), 0.0));
}
fn sdRoundBox(p_in: vec3f, b_in: vec3f, r_in: f32) -> f32 {
    var p: vec3f = p_in;
    var b: vec3f = b_in;
    var r: f32 = r_in;
var q: vec3f = (abs(p) - b);
return ((length(max(q, vec3f(0.0))) + min(max(q.x, max(q.y, q.z)), 0.0)) - r);
}
fn sdRoundRect2D(p_in: vec2f, b_in: vec2f, r_in: f32) -> f32 {
    var p: vec2f = p_in;
    var b: vec2f = b_in;
    var r: f32 = r_in;
var q: vec2f = (abs(p) - b);
return ((length(max(q, vec2f(0.0))) + min(max(q.x, q.y), 0.0)) - r);
}
fn sdCylinderZ(p_in: vec3f, r_in: f32, h_in: f32) -> f32 {
    var p: vec3f = p_in;
    var r: f32 = r_in;
    var h: f32 = h_in;
var d: vec2f = (abs(vec2f(length(p.xy), p.z)) - vec2f(r, h));
return (min(max(d.x, d.y), 0.0) + length(max(d, vec2f(0.0))));
}
fn sdCylinderY(p_in: vec3f, r_in: f32, h_in: f32) -> f32 {
    var p: vec3f = p_in;
    var r: f32 = r_in;
    var h: f32 = h_in;
var d: vec2f = (abs(vec2f(length(p.xz), p.y)) - vec2f(r, h));
return (min(max(d.x, d.y), 0.0) + length(max(d, vec2f(0.0))));
}
fn smin(a_in: f32, b_in: f32, k_in: f32) -> f32 {
    var a: f32 = a_in;
    var b: f32 = b_in;
    var k: f32 = k_in;
var h: f32 = clamp((0.5 + ((0.5 * ((b - a))) / k)), 0.0, 1.0);
return (mix(b, a, h) - ((k * h) * ((1.0 - h))));
}
fn smax(a_in: f32, b_in: f32, k_in: f32) -> f32 {
    var a: f32 = a_in;
    var b: f32 = b_in;
    var k: f32 = k_in;
return (-smin((-a), (-b), k));
}
fn opU(a_in: vec2f, b_in: vec2f) -> vec2f {
    var a: vec2f = a_in;
    var b: vec2f = b_in;
return select(b, a, ((a.x < b.x)));
}
fn crtFrontZ(xy_in: vec2f) -> f32 {
    var xy: vec2f = xy_in;
var dy: f32 = (xy.y - SCREEN_YC);
return ((0.448 - ((0.148 * xy.x) * xy.x)) - ((0.018 * dy) * dy));
}
fn mapHero(p_in: vec3f) -> vec2f {
    var p: vec3f = p_in;
var pf: vec3f = p;
pf.x = (abs(pf.x) - 0.84);
pf.z = (abs(pf.z) - 0.30);
pf.y = pf.y - (0.032);
var dFeet: f32 = (sdCylinderY(pf, 0.115, 0.032) - 0.006);
var res: vec2f = vec2f(dFeet, MAT_RUBBER);
var pb: vec3f = (p - vec3f(0.0, 0.92, 0.22));
var dFrontCab: f32 = sdRoundBox(pb, vec3f(1.04, 0.80, 0.20), 0.06);
var pr: vec3f = (p - vec3f(0.0, 0.91, (-0.18)));
var dRearCab: f32 = sdRoundBox(pr, vec3f(0.95, 0.74, 0.24), 0.055);
var dBody: f32 = smin(dFrontCab, dRearCab, 0.035);
var dSeam: f32 = sdBox((p - vec3f(0.0, 0.92, 0.04)), vec3f(1.12, 0.88, 0.008));
dBody = max(dBody, (-dSeam));
var pv: vec3f = p;
pv.x = (abs(pv.x) - 0.985);
pv.y = pv.y - (1.02);
pv.z = pv.z + (0.19);
var slotIdx: f32 = clamp(round((pv.y / 0.055)), (-5.0), 5.0);
var pSlot: vec3f = vec3f(pv.x, (pv.y - (slotIdx * 0.055)), pv.z);
var dVents: f32 = sdRoundBox(pSlot, vec3f(0.045, 0.011, 0.16), 0.004);
dBody = max(dBody, (-dVents));
var qScr: vec2f = (p.xy - vec2f(0.0, SCREEN_YC));
var bevelExpand: f32 = clamp((((p.z - 0.36)) * 0.42), 0.0, 0.075);
var dOpening2D: f32 = sdRoundRect2D(qScr, (vec2f((SCREEN_HW - 0.055), (SCREEN_HH - 0.055)) + vec2f(bevelExpand)), 0.065);
var dCavity: f32 = max(dOpening2D, (0.24 - p.z));
dBody = smax(dBody, (-dCavity), 0.014);
var dCtrlRecess: f32 = sdRoundBox((p - vec3f(0.0, 0.22, 0.485)), vec3f(0.86, 0.052, 0.028), 0.012);
dBody = smax(dBody, (-dCtrlRecess), 0.008);
res = opU(res, vec2f(dBody, MAT_BEZEL));
var dMaskOuter: f32 = sdRoundRect2D(qScr, vec2f((SCREEN_HW + 0.015), (SCREEN_HH + 0.015)), 0.072);
var dMaskInner: f32 = sdRoundRect2D(qScr, vec2f((SCREEN_HW - 0.032), (SCREEN_HH - 0.032)), 0.058);
var zFront: f32 = crtFrontZ(p.xy);
var dTrimRing: f32 = max(max(dMaskOuter, (-dMaskInner)), (abs((p.z - ((zFront - 0.015)))) - 0.038));
res = opU(res, vec2f(dTrimRing, MAT_BEZEL_TRIM));
var dGlassBounds: f32 = sdRoundRect2D(qScr, vec2f((SCREEN_HW + 0.005), (SCREEN_HH + 0.005)), 0.062);
var gradLen: f32 = sqrt(((1.0 + (((0.296 * p.x)) * ((0.296 * p.x)))) + (((0.036 * qScr.y)) * ((0.036 * qScr.y)))));
var dGlassFace: f32 = (((p.z - zFront)) / gradLen);
var dGlassBack: f32 = ((((zFront - 0.16) - p.z)) / gradLen);
var dGlass: f32 = max(max(dGlassFace, dGlassBack), dGlassBounds);
res = opU(res, vec2f(dGlass, MAT_GLASS));
var dPwrBtn: f32 = sdRoundBox((p - vec3f((-0.75), 0.22, 0.468)), vec3f(0.028, 0.022, 0.016), 0.004);
res = opU(res, vec2f(dPwrBtn, MAT_BEZEL_TRIM));
var dLed: f32 = (sdCylinderZ((p - vec3f((-0.64), 0.22, 0.465)), 0.013, 0.008) - 0.003);
res = opU(res, vec2f(dLed, MAT_LED));
var dBadge: f32 = sdRoundBox((p - vec3f(0.0, 0.22, 0.462)), vec3f(0.145, 0.016, 0.006), 0.003);
res = opU(res, vec2f(dBadge, MAT_METAL));
for (var i: i32 = 0; (i < 3); i = i + 1) {
var kx: f32 = (0.44 + (f32(i) * 0.155));
var pk: vec3f = (p - vec3f(kx, 0.22, 0.474));
var ang: f32 = atan2(pk.y, pk.x);
var knurl: f32 = (0.0014 * sin((ang * 18.0)));
var dKnob: f32 = (sdCylinderZ(pk, (0.026 + knurl), 0.020) - 0.003);
res = opU(res, vec2f(dKnob, MAT_KNOB));
}
var pBolt: vec3f = p;
pBolt.x = (abs(pBolt.x) - 0.97);
pBolt.y = (abs((pBolt.y - 0.92)) - 0.72);
pBolt.z = pBolt.z - (0.474);
var dBolt: f32 = (sdCylinderZ(pBolt, 0.016, 0.006) - 0.002);
res = opU(res, vec2f(dBolt, MAT_METAL));
return res;
}
fn mapScene(p_in: vec3f) -> vec2f {
    var p: vec3f = p_in;
var hero: vec2f = mapHero(p);
var dBench: f32 = p.y;
return select(hero, vec2f(dBench, 0.0), ((dBench < hero.x)));
}
fn calcHeroNormal(p_in: vec3f) -> vec3f {
    var p: vec3f = p_in;
let k: vec2f = vec2f(1.0, (-1.0));
let e: f32 = 0.0008;
return normalize(((((k.xyy * vec3f(mapHero((p + (k.xyy * vec3f(e)))).x)) + (k.yyx * vec3f(mapHero((p + (k.yyx * vec3f(e)))).x))) + (k.yxy * vec3f(mapHero((p + (k.yxy * vec3f(e)))).x))) + (k.xxx * vec3f(mapHero((p + (k.xxx * vec3f(e)))).x))));
}
fn calcSoftShadow(ro_in: vec3f, rd_in: vec3f, tMax_in: f32, k_in: f32) -> f32 {
    var ro: vec3f = ro_in;
    var rd: vec3f = rd_in;
    var tMax: f32 = tMax_in;
    var k: f32 = k_in;
var res: f32 = 1.0;
var t: f32 = 0.025;
for (var i: i32 = 0; (i < 48); i = i + 1) {
var h: f32 = mapHero((ro + (rd * vec3f(t)))).x;
if ((h < 0.0005)) {
return 0.0;
}
res = min(res, ((k * h) / t));
t = t + (max(h, 0.015));
if ((t > tMax)) {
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
var h: f32 = (0.02 + (0.055 * f32(i)));
var d: f32 = mapScene((p + (vec3f(h) * n))).x;
occ = occ + ((((h - d)) * sca));
sca = sca * (0.72);
}
return clamp((1.0 - (2.6 * occ)), 0.12, 1.0);
}
fn evalSMPTE(uv_in: vec2f) -> vec3f {
    var uv: vec2f = uv_in;
var x01: f32 = clamp(((uv.x * 0.5) + 0.5), 0.0, 0.9999);
var y01: f32 = clamp(((uv.y * 0.5) + 0.5), 0.0, 0.9999);
var col: vec3f = vec3f(0.06);
if ((y01 > 0.33)) {
var idx: i32 = i32(floor((x01 * 7.0)));
if ((idx == 0)) {
col = vec3f(0.76, 0.76, 0.76);
}
else {
if ((idx == 1)) {
col = vec3f(0.76, 0.74, 0.07);
}
else {
if ((idx == 2)) {
col = vec3f(0.07, 0.75, 0.76);
}
else {
if ((idx == 3)) {
col = vec3f(0.07, 0.75, 0.09);
}
else {
if ((idx == 4)) {
col = vec3f(0.75, 0.08, 0.74);
}
else {
if ((idx == 5)) {
col = vec3f(0.76, 0.08, 0.07);
}
else {
col = vec3f(0.08, 0.10, 0.78);
}
}
}
}
}
}
}
else {
if ((y01 > 0.25)) {
var idx: i32 = i32(floor((x01 * 7.0)));
if ((idx == 0)) {
col = vec3f(0.08, 0.10, 0.78);
}
else {
if ((idx == 1)) {
col = vec3f(0.05, 0.05, 0.06);
}
else {
if ((idx == 2)) {
col = vec3f(0.75, 0.08, 0.74);
}
else {
if ((idx == 3)) {
col = vec3f(0.05, 0.05, 0.06);
}
else {
if ((idx == 4)) {
col = vec3f(0.07, 0.75, 0.76);
}
else {
if ((idx == 5)) {
col = vec3f(0.05, 0.05, 0.06);
}
else {
col = vec3f(0.76, 0.76, 0.76);
}
}
}
}
}
}
}
else {
if ((x01 < 0.178)) {
col = vec3f(0.04, 0.16, 0.34);
}
else {
if ((x01 < 0.357)) {
col = vec3f(0.95, 0.96, 0.95);
}
else {
if ((x01 < 0.536)) {
col = vec3f(0.24, 0.05, 0.42);
}
else {
if ((x01 < 0.714)) {
col = vec3f(0.04, 0.04, 0.05);
}
else {
if ((x01 < 0.762)) {
col = vec3f(0.02, 0.02, 0.03);
}
else {
if ((x01 < 0.810)) {
col = vec3f(0.05, 0.05, 0.06);
}
else {
if ((x01 < 0.857)) {
col = vec3f(0.11, 0.11, 0.12);
}
else {
col = vec3f(0.04, 0.04, 0.05);
}
}
}
}
}
}
}
}
}
var refreshY: f32 = fract(((-uTime) * 0.16));
var band: f32 = (exp(((-abs((y01 - refreshY))) * 18.0)) * 0.07);
col = col * (((1.0 + band)));
return col;
}
fn sdSegment2D(p_in: vec2f, a_in: vec2f, b_in: vec2f) -> f32 {
    var p: vec2f = p_in;
    var a: vec2f = a_in;
    var b: vec2f = b_in;
var pa: vec2f = (p - a);
var ba: vec2f = (b - a);
var h: f32 = clamp((dot(pa, ba) / max(dot(ba, ba), 1e-6)), 0.0, 1.0);
return length((pa - (ba * vec2f(h))));
}
fn evalOscilloscope(uv_in: vec2f) -> vec3f {
    var uv: vec2f = uv_in;
var col: vec3f = vec3f(0.012, 0.048, 0.042);
var gridUV: vec2f = (uv * vec2f(5.0, 4.0));
var gDist: vec2f = (abs((fract((gridUV + vec2f(0.5))) - vec2f(0.5))) / max(fwidth(gridUV), vec2f(0.015)));
var gridLine: f32 = (1.0 - smoothstep(0.6, 1.8, min(gDist.x, gDist.y)));
var axisDist: vec2f = (abs(uv) / max(fwidth(uv), vec2f(0.004)));
var axisLine: f32 = (1.0 - smoothstep(0.7, 1.9, min(axisDist.x, axisDist.y)));
col = col + ((vec3f(0.03, 0.16, 0.14) * vec3f((((gridLine * 0.38) + (axisLine * 0.45))))));
var phi: f32 = (0.65 + (uTime * 0.55));
let STEPS: i32 = 44;
var minD: f32 = 1e5;
var minD2: f32 = 1e5;
var prev: vec2f = vec2f((0.74 * sin(phi)), (0.64 * 0.5646424733950354));
var prev2: vec2f = vec2f((0.74 * sin((phi - 0.22))), (0.64 * sin((0.6 - 0.15))));
for (var i: i32 = 1; (i <= STEPS); i = i + 1) {
var t: f32 = ((((f32(i) / f32(STEPS))) * 2.0) * PI);
var cur: vec2f = vec2f((0.74 * sin(((3.0 * t) + phi))), (0.64 * sin(((2.0 * t) + 0.6))));
minD = min(minD, sdSegment2D(uv, prev, cur));
prev = cur;
var cur2: vec2f = vec2f((0.74 * sin((((3.0 * t) + phi) - 0.22))), (0.64 * sin(((2.0 * t) + 0.45))));
minD2 = min(minD2, sdSegment2D(uv, prev2, cur2));
prev2 = cur2;
}
var core: f32 = exp(((-minD) * 58.0));
var innerGlow: f32 = exp(((-minD) * 18.0));
var outerHalo: f32 = exp(((-minD) * 6.5));
var ghost: f32 = (exp(((-minD2) * 24.0)) * 0.28);
var beamCol: vec3f = (((((vec3f(0.10, 0.95, 0.72) * vec3f(innerGlow)) * vec3f(0.95)) + ((vec3f(0.05, 0.55, 0.48) * vec3f(outerHalo)) * vec3f(0.35))) + ((vec3f(0.75, 1.00, 0.95) * vec3f(core)) * vec3f(1.15))) + (vec3f(0.06, 0.68, 0.55) * vec3f(ghost)));
return (col + beamCol);
}
fn evalSignalRaw(uv_in: vec2f) -> vec3f {
    var uv: vec2f = uv_in;
var openT: f32 = smoothstep(0.0, 1.0, clamp(uOpen, 0.0, 1.0));
var smpte: vec3f = evalSMPTE(uv);
var scope: vec3f = evalOscilloscope(uv);
return mix(smpte, scope, openT);
}
fn aaPulse(phase_in: f32, duty_in: f32, fw_in: f32) -> f32 {
    var phase: f32 = phase_in;
    var duty: f32 = duty_in;
    var fw: f32 = fw_in;
var f: f32 = clamp(fw, 0.001, 2.0);
var w: f32 = clamp(duty, 0.02, 0.98);
var p: f32 = fract(phase);
var edge: f32 = clamp((f * 0.55), 0.02, 0.45);
var pulse: f32 = (smoothstep(0.0, edge, p) - smoothstep(w, (w + edge), p));
var nyq: f32 = smoothstep(0.35, 1.15, fw);
return mix(pulse, w, nyq);
}
fn evalTrinitronPhosphor(uv_in: vec2f) -> vec3f {
    var uv: vec2f = uv_in;
var edgeD: vec2f = smoothstep(vec2f(1.02), vec2f(0.955), abs(uv));
var activeMask: f32 = (edgeD.x * edgeD.y);
if ((activeMask <= 0.001)) {
return vec3f(0.015, 0.018, 0.020);
}
var sig: vec3f = evalSignalRaw(uv);
var triadCoord: f32 = ((((uv.x * 0.5) + 0.5)) * 120.0);
var fwX: f32 = fwidth(triadCoord);
var rStripe: f32 = aaPulse((triadCoord - 0.04), 0.25, fwX);
var gStripe: f32 = aaPulse((triadCoord - 0.37), 0.25, fwX);
var bStripe: f32 = aaPulse((triadCoord - 0.70), 0.25, fwX);
var triadMask: vec3f = (vec3f(rStripe, gStripe, bStripe) * vec3f(3.35));
var scanCoord: f32 = ((((uv.y * 0.5) + 0.5)) * 92.0);
var fwY: f32 = fwidth(scanCoord);
var sigLum: f32 = dot(sig, vec3f(0.299, 0.587, 0.114));
var scanDuty: f32 = mix(0.46, 0.78, clamp(sigLum, 0.0, 1.0));
var scanMask: f32 = (((aaPulse(scanCoord, scanDuty, fwY) / max(scanDuty, 0.46)) * 0.88) + 0.12);
var fwDamper: f32 = max(fwidth(uv.y), 0.0025);
var wire1: f32 = smoothstep(0.0025, (0.0025 + (fwDamper * 1.4)), abs((uv.y - 0.34)));
var wire2: f32 = smoothstep(0.0025, (0.0025 + (fwDamper * 1.4)), abs((uv.y + 0.34)));
var damperShadow: f32 = mix(0.32, 1.0, (wire1 * wire2));
var phosphor: vec3f = (((sig * triadMask) * vec3f(scanMask)) * vec3f(damperShadow));
var blurSig: vec3f = ((((((evalSignalRaw((uv + vec2f(0.055, 0.035))) + evalSignalRaw((uv + vec2f((-0.055), 0.035)))) + evalSignalRaw((uv + vec2f(0.055, (-0.035))))) + evalSignalRaw((uv + vec2f((-0.055), (-0.035))))) + sig)) * vec3f(0.20));
var halation: vec3f = ((blurSig * vec3f(0.95, 1.0, 0.98)) * vec3f(0.24));
var vig: f32 = (1.0 - (0.18 * dot((uv * vec2f(0.78, 0.82)), (uv * vec2f(0.78, 0.82)))));
var outCol: vec3f = (((phosphor + halation)) * vec3f(vig));
var phosphorBed: vec3f = vec3f(0.025, 0.030, 0.028);
return mix(phosphorBed, (phosphorBed + outCol), activeMask);
}
fn evalStudioEnv(rd_in: vec3f, lightMode_in: i32) -> vec3f {
    var rd: vec3f = rd_in;
    var lightMode: i32 = lightMode_in;
var up: f32 = clamp(((rd.y * 0.5) + 0.5), 0.0, 1.0);
var bg: vec3f = mix(vec3f(0.045, 0.048, 0.052), vec3f(0.11, 0.115, 0.125), smoothstep(0.2, 0.95, up));
var sbTopDir: vec3f = normalize(vec3f((-0.22), 0.88, 0.42));
var sbTop: f32 = smoothstep(0.84, 0.94, dot(rd, sbTopDir));
var sbLeftDir: vec3f = normalize(vec3f((-0.82), 0.26, 0.51));
var sbLeft: f32 = smoothstep(0.88, 0.96, dot(rd, sbLeftDir));
var sbRightDir: vec3f = normalize(vec3f(0.84, 0.22, 0.49));
var sbRight: f32 = smoothstep(0.90, 0.97, dot(rd, sbRightDir));
var flag1Dir: vec3f = normalize(vec3f((-0.46), 0.18, 0.87));
var flag1: f32 = smoothstep(0.86, 0.95, dot(rd, flag1Dir));
var flag2Dir: vec3f = normalize(vec3f(0.52, 0.12, 0.84));
var flag2: f32 = smoothstep(0.87, 0.95, dot(rd, flag2Dir));
if ((lightMode == 1)) {
bg = vec3f(mix(0.06, 0.15, smoothstep(0.15, 0.95, up)));
bg = bg + ((((vec3f(1.10) * vec3f(sbTop)) + (vec3f(0.65) * vec3f(sbLeft))) + (vec3f(0.50) * vec3f(sbRight))));
}
else {
if ((lightMode == 2)) {
bg = bg * (0.72);
bg = bg + ((((vec3f(0.45) * vec3f(sbTop)) + (vec3f(1.65, 1.60, 1.52) * vec3f(sbLeft))) + (vec3f(0.85, 0.92, 1.05) * vec3f(sbRight))));
}
else {
if ((lightMode == 3)) {
var backGlow: f32 = (smoothstep(0.15, 0.95, (-rd.z)) * smoothstep((-0.1), 0.55, rd.y));
bg = bg + (((vec3f(0.95, 0.97, 1.02) * vec3f(backGlow)) * vec3f(1.45)));
bg = bg + ((((vec3f(0.55) * vec3f(sbTop)) + (vec3f(0.45) * vec3f(sbLeft))) + (vec3f(0.45) * vec3f(sbRight))));
}
else {
bg = bg + ((((vec3f(1.18, 1.15, 1.10) * vec3f(sbTop)) + (vec3f(0.85, 0.90, 0.98) * vec3f(sbLeft))) + (vec3f(0.58, 0.56, 0.54) * vec3f(sbRight))));
}
}
}
bg = bg * (((1.0 - (0.72 * max(flag1, flag2)))));
return max(bg, vec3f(0.02));
}
fn D_GGX(NoH_in: f32, rough_in: f32) -> f32 {
    var NoH: f32 = NoH_in;
    var rough: f32 = rough_in;
var a: f32 = (rough * rough);
var a2: f32 = (a * a);
var d: f32 = ((((NoH * NoH)) * ((a2 - 1.0))) + 1.0);
return (a2 / max(((PI * d) * d), 1e-5));
}
fn G_Schlick(NoV_in: f32, NoL_in: f32, rough_in: f32) -> f32 {
    var NoV: f32 = NoV_in;
    var NoL: f32 = NoL_in;
    var rough: f32 = rough_in;
var r: f32 = (rough + 1.0);
var k: f32 = (((r * r)) * 0.125);
var gv: f32 = (NoV / (((NoV * ((1.0 - k))) + k)));
var gl: f32 = (NoL / (((NoL * ((1.0 - k))) + k)));
return (gv * gl);
}
fn shadeDirectLight(p_in: vec3f, N_in: vec3f, V_in: vec3f, L_in: vec3f, lightCol_in: vec3f, albedo_in: vec3f, rough_in: f32, metal_in: f32, shadow_in: f32) -> vec3f {
    var p: vec3f = p_in;
    var N: vec3f = N_in;
    var V: vec3f = V_in;
    var L: vec3f = L_in;
    var lightCol: vec3f = lightCol_in;
    var albedo: vec3f = albedo_in;
    var rough: f32 = rough_in;
    var metal: f32 = metal_in;
    var shadow: f32 = shadow_in;
var NoL: f32 = max(dot(N, L), 0.0);
if ((NoL <= 0.0001)) {
return vec3f(0.0);
}
var H: vec3f = normalize((V + L));
var NoV: f32 = max(dot(N, V), 0.001);
var NoH: f32 = max(dot(N, H), 0.0);
var VoH: f32 = max(dot(V, H), 0.0);
var F0: vec3f = mix(vec3f(0.04), albedo, metal);
var F: vec3f = (F0 + (((vec3f(1.0) - F0)) * vec3f(pow((1.0 - VoH), 5.0))));
var D: f32 = D_GGX(NoH, rough);
var G: f32 = G_Schlick(NoV, NoL, rough);
var spec: vec3f = (((vec3f((D * G)) * F)) / vec3f(max(((4.0 * NoV) * NoL), 0.001)));
var kD: vec3f = (((vec3f(1.0) - F)) * vec3f(((1.0 - metal))));
return (((((((kD * albedo) / vec3f(PI)) + spec)) * lightCol) * vec3f(NoL)) * vec3f(shadow));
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
var uv: vec2f = (((frag_coord_bu.xy - (vec2f(0.5) * uResolution.xy))) / vec2f(uResolution.y));
var ro: vec3f;
var ta: vec3f;
var fl: f32;
if ((uCamMode == 1)) {
ro = vec3f(0.76, 1.18, 1.56);
ta = vec3f(0.30, 1.07, 0.36);
fl = 2.55;
}
else {
ro = vec3f(2.15, 1.82, 4.65);
ta = vec3f(0.0, 0.80, 0.02);
fl = 2.10;
}
var fw: vec3f = normalize((ta - ro));
var rt: vec3f = normalize(cross(fw, vec3f(0.0, 1.0, 0.0)));
var up: vec3f = cross(rt, fw);
var rd: vec3f = normalize((((vec3f(uv.x) * rt) + (vec3f(uv.y) * up)) + (vec3f(fl) * fw)));
var t: f32 = 0.0;
var matId: f32 = (-1.0);
var hit: bool = false;
let TMAX: f32 = 18.0;
for (var i: i32 = 0; (i < 120); i = i + 1) {
var p: vec3f = (ro + (rd * vec3f(t)));
var h: vec2f = mapScene(p);
if ((h.x < 0.0007)) {
hit = true;
matId = h.y;
break;
}
t = t + ((h.x * 0.92));
if ((t > TMAX)) {
break;
}
}
var col: vec3f = evalStudioEnv(rd, uLightMode);
if ((uLightMode != 1)) {
var bgVig: f32 = (1.0 - (0.25 * dot(uv, uv)));
col = col * (bgVig);
}
if (hit) {
var p: vec3f = (ro + (rd * vec3f(t)));
var dHero: f32 = mapHero(p).x;
var isBench: bool = ((p.y <= (dHero + 0.001)));
var N: vec3f = select(calcHeroNormal(p), vec3f(0.0, 1.0, 0.0), isBench);
var V: vec3f = (-rd);
var NoV: f32 = max(dot(N, V), 0.001);
var ao: f32 = calcAO(p, N);
var keyDir: vec3f;
var fillDir: vec3f;
var rimDir: vec3f;
var keyCol: vec3f;
var fillCol: vec3f;
var rimCol: vec3f;
var emitScale: f32 = 1.0;
if ((uLightMode == 1)) {
keyDir = normalize(vec3f((-0.55), 0.78, 0.62));
fillDir = normalize(vec3f(0.72, 0.42, 0.55));
rimDir = normalize(vec3f(0.20, 0.65, (-0.74)));
keyCol = vec3f(1.85);
fillCol = vec3f(0.62);
rimCol = vec3f(0.75);
emitScale = 0.0;
}
else {
if ((uLightMode == 2)) {
keyDir = normalize(vec3f((-0.92), 0.28, 0.26));
fillDir = normalize(vec3f(0.75, 0.22, 0.62));
rimDir = normalize(vec3f(0.45, 0.75, (-0.48)));
keyCol = vec3f(2.35, 2.26, 2.12);
fillCol = vec3f(0.35, 0.39, 0.46);
rimCol = vec3f(1.15, 1.22, 1.35);
emitScale = 0.55;
}
else {
if ((uLightMode == 3)) {
keyDir = normalize(vec3f((-0.28), 0.62, (-0.73)));
fillDir = normalize(vec3f(0.55, 0.38, 0.74));
rimDir = normalize(vec3f(0.68, 0.52, (-0.52)));
keyCol = vec3f(2.30, 2.34, 2.42);
fillCol = vec3f(0.45, 0.47, 0.52);
rimCol = vec3f(1.75, 1.72, 1.68);
emitScale = 0.72;
}
else {
keyDir = normalize(vec3f((-0.52), 0.76, 0.64));
fillDir = normalize(vec3f(0.74, 0.40, 0.54));
rimDir = normalize(vec3f(0.26, 0.62, (-0.74)));
keyCol = vec3f(1.88, 1.84, 1.78);
fillCol = vec3f(0.56, 0.61, 0.70);
rimCol = vec3f(0.95, 1.00, 1.12);
emitScale = 1.0;
}
}
}
var shKey: f32 = calcSoftShadow((p + (N * vec3f(0.014))), keyDir, 6.0, 10.0);
if (isBench) {
var grain: f32 = ((fbm2((p.xz * vec2f(6.5))) * 0.025) + (fbm2((p.xz * vec2f(26.0))) * 0.012));
var benchAlbedo: vec3f = select((vec3f(0.085, 0.090, 0.098) + vec3f((grain * 0.45))), vec3f((0.13 + (grain * 0.4))), ((uLightMode == 1)));
var benchRough: f32 = (0.36 + (grain * 1.4));
var lit: vec3f = shadeDirectLight(p, N, V, keyDir, keyCol, benchAlbedo, benchRough, 0.0, shKey);
lit = lit + (shadeDirectLight(p, N, V, fillDir, fillCol, benchAlbedo, benchRough, 0.0, 0.85));
lit = lit + (shadeDirectLight(p, N, V, rimDir, rimCol, benchAlbedo, benchRough, 0.0, 0.85));
var R: vec3f = reflect((-V), N);
var fres: f32 = (0.035 + (0.965 * pow((1.0 - NoV), 5.0)));
var envR: vec3f = evalStudioEnv(R, uLightMode);
lit = lit + ((((benchAlbedo * evalStudioEnv(N, uLightMode)) * vec3f(0.55)) * vec3f(ao)));
lit = lit + (((((envR * vec3f(fres)) * vec3f(((1.0 - benchRough)))) * vec3f(0.55)) * vec3f(ao)));
if (((emitScale > 0.01) && (p.z > 0.25))) {
var openT: f32 = smoothstep(0.0, 1.0, clamp(uOpen, 0.0, 1.0));
var bounceTint: vec3f = mix(vec3f(0.36, 0.44, 0.48), vec3f(0.08, 0.65, 0.48), openT);
var dFront: f32 = length(vec2f((p.x * 0.72), (((p.z - 0.55)) * 0.85)));
var spill: f32 = (exp(((-dFront) * 1.35)) * smoothstep(0.22, 0.62, p.z));
lit = lit + (((((bounceTint * vec3f(spill)) * vec3f(0.14)) * vec3f(emitScale)) * vec3f(ao)));
}
var distFade: f32 = smoothstep(5.5, 14.0, length(p.xz));
col = mix(lit, evalStudioEnv(rd, uLightMode), distFade);
}
else {
if (((matId > (MAT_GLASS - 0.5)) && (matId < (MAT_GLASS + 0.5)))) {
var R: vec3f = reflect((-V), N);
var F0: f32 = 0.048;
var fresnel: f32 = (F0 + (((1.0 - F0)) * pow((1.0 - NoV), 5.0)));
var Rglass: vec3f = glsl_refract3(rd, N, (1.0 / 1.54));
var tGlass: f32 = (GLASS_THICK / max((-Rglass.z), 0.28));
var pPhos: vec3f = (p + (Rglass * vec3f(tGlass)));
var phosUV: vec2f = (((pPhos.xy - vec2f(0.0, SCREEN_YC))) / vec2f((SCREEN_HW - 0.045), (SCREEN_HH - 0.045)));
var glassTrans: vec3f = exp((((-vec3f(0.28, 0.19, 0.23)) * vec3f(tGlass)) * vec3f(2.8)));
var phosCol: vec3f = vec3f(0.085);
if ((emitScale > 0.001)) {
phosCol = (evalTrinitronPhosphor(phosUV) * vec3f(emitScale));
}
else {
var ed: vec2f = smoothstep(vec2f(1.02), vec2f(0.95), abs(phosUV));
phosCol = mix(vec3f(0.055), vec3f(0.11), (ed.x * ed.y));
}
var envSpec: vec3f = evalStudioEnv(R, uLightMode);
var directSpec: vec3f = ((shadeDirectLight(p, N, V, keyDir, keyCol, vec3f(0.02), 0.06, 0.0, shKey) + shadeDirectLight(p, N, V, fillDir, fillCol, vec3f(0.02), 0.08, 0.0, 1.0)) + shadeDirectLight(p, N, V, rimDir, rimCol, vec3f(0.02), 0.08, 0.0, 1.0));
var secSpec: vec3f = ((evalStudioEnv(normalize((R + vec3f(0.03, (-0.02), 0.0))), uLightMode) * vec3f(0.12)) * glassTrans);
col = (((((phosCol * glassTrans) * vec3f(((1.0 - (fresnel * 0.65))))) + ((((envSpec * vec3f(0.72)) + (directSpec * vec3f(0.85)))) * vec3f(fresnel))) + (directSpec * vec3f(0.22))) + (secSpec * vec3f(fresnel)));
col = col + ((vec3f(0.022) * vec3f(ao)));
}
else {
var albedo: vec3f = vec3f(0.18);
var rough: f32 = 0.42;
var metal: f32 = 0.0;
var emissive: vec3f = vec3f(0.0);
var stipple: f32 = (fbm2(((p.xy * vec2f(42.0)) + vec2f((p.z * 18.0)))) - 0.5);
if ((matId < (MAT_BEZEL + 0.5))) {
albedo = select((vec3f(0.155, 0.162, 0.172) + vec3f((stipple * 0.012))), vec3f((0.22 + (stipple * 0.015))), ((uLightMode == 1)));
rough = (0.44 + (stipple * 0.04));
}
else {
if ((matId < (MAT_BEZEL_TRIM + 0.5))) {
albedo = select(vec3f(0.085, 0.088, 0.095), vec3f(0.14), ((uLightMode == 1)));
rough = 0.34;
}
else {
if ((matId < (MAT_METAL + 0.5))) {
albedo = select(vec3f(0.56, 0.58, 0.61), vec3f(0.55), ((uLightMode == 1)));
rough = 0.26;
metal = 0.85;
}
else {
if ((matId < (MAT_RUBBER + 0.5))) {
albedo = vec3f(0.075);
rough = 0.78;
}
else {
if ((matId < (MAT_LED + 0.5))) {
albedo = vec3f(0.08, 0.14, 0.10);
rough = 0.16;
if ((emitScale > 0.01)) {
var openT: f32 = smoothstep(0.0, 1.0, clamp(uOpen, 0.0, 1.0));
emissive = (mix(vec3f(0.18, 1.15, 0.42), vec3f(0.10, 1.10, 0.85), openT) * vec3f(emitScale));
}
}
else {
albedo = select(vec3f(0.20, 0.21, 0.23), vec3f(0.26), ((uLightMode == 1)));
rough = 0.30;
metal = 0.65;
}
}
}
}
}
var lit: vec3f = shadeDirectLight(p, N, V, keyDir, keyCol, albedo, rough, metal, shKey);
lit = lit + (shadeDirectLight(p, N, V, fillDir, fillCol, albedo, rough, metal, 0.90));
lit = lit + (shadeDirectLight(p, N, V, rimDir, rimCol, albedo, rough, metal, 0.92));
var R: vec3f = reflect((-V), N);
var F0: vec3f = mix(vec3f(0.04), albedo, metal);
var fres: vec3f = (F0 + (((vec3f(1.0) - F0)) * vec3f(pow((1.0 - NoV), 5.0))));
var envDiff: vec3f = evalStudioEnv(N, uLightMode);
var envSpec: vec3f = evalStudioEnv(R, uLightMode);
lit = lit + (((((albedo * vec3f(((1.0 - metal)))) * envDiff) * vec3f(0.62)) * vec3f(ao)));
lit = lit + (((((envSpec * fres) * vec3f(((1.0 - (rough * 0.78))))) * vec3f(0.65)) * vec3f(ao)));
if ((((emitScale > 0.01) && (p.z > 0.33)) && (p.z < 0.445))) {
var qScr: vec2f = (p.xy - vec2f(0.0, SCREEN_YC));
var dEdge: f32 = sdRoundRect2D(qScr, vec2f((SCREEN_HW - 0.015), (SCREEN_HH - 0.015)), 0.060);
var inward: f32 = smoothstep(0.45, 0.90, (-dot(N.xy, normalize((qScr + vec2f(1e-4))))));
if ((((inward > 0.01) && (dEdge < 0.030)) && (dEdge > (-0.045)))) {
var openT: f32 = smoothstep(0.0, 1.0, clamp(uOpen, 0.0, 1.0));
var softTint: vec3f = mix(vec3f(0.42, 0.46, 0.50), vec3f(0.10, 0.72, 0.54), openT);
var proximity: f32 = exp(((-max(dEdge, 0.0)) * 40.0));
lit = lit + ((((((softTint * albedo) * vec3f(inward)) * vec3f(proximity)) * vec3f(emitScale)) * vec3f(0.38)));
}
}
col = (lit + emissive);
}
}
}
col = col * (1.05);
col = acesToneMap(col);
col = pow(max(col, vec3f(0.0)), vec3f((1.0 / 2.2)));
col = clamp(col, vec3f(0.035), vec3f(0.965));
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
