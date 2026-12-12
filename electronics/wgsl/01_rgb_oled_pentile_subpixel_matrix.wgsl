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
const MODULE_YAW: f32 = (-0.32);
const CHASSIS_HALF: vec2f = vec2f(1.04, 0.52);
const CHASSIS_H: f32 = 0.112;
const CHASSIS_R: f32 = 0.145;
const GLASS_HALF: vec2f = vec2f(1.012, 0.492);
const GLASS_TOP_Y: f32 = 0.132;
const GLASS_R: f32 = 0.125;
const DISP_HALF: vec2f = vec2f(0.955, 0.440);
const DISP_R: f32 = 0.085;
const GLASS_THICK: f32 = 0.022;
fn rot2(a_in: f32) -> mat2x2f {
    var a: f32 = a_in;
var c: f32 = cos(a);
var s: f32 = sin(a);
return mat2x2f(c, (-s), s, c);
}
fn toLocal(p_in: vec3f) -> vec3f {
    var p: vec3f = p_in;
var q: vec3f = p;
{
var _sw0: vec2f = (rot2((-MODULE_YAW)) * q.xz);
q = vec3f(_sw0.x, q.y, _sw0.y);
}
return q;
}
fn vecToLocal(v_in: vec3f) -> vec3f {
    var v: vec3f = v_in;
var q: vec3f = v;
{
var _sw1: vec2f = (rot2((-MODULE_YAW)) * q.xz);
q = vec3f(_sw1.x, q.y, _sw1.y);
}
return q;
}
fn sdRoundBox2D(p_in: vec2f, b_in: vec2f, r_in: f32) -> f32 {
    var p: vec2f = p_in;
    var b: vec2f = b_in;
    var r: f32 = r_in;
var q: vec2f = ((abs(p) - b) + vec2f(r));
return ((min(max(q.x, q.y), 0.0) + length(max(q, vec2f(0.0)))) - r);
}
fn sdRoundedPlate(p_in: vec3f, b_in: vec2f, halfH_in: f32, rCorner_in: f32, rBevel_in: f32) -> f32 {
    var p: vec3f = p_in;
    var b: vec2f = b_in;
    var halfH: f32 = halfH_in;
    var rCorner: f32 = rCorner_in;
    var rBevel: f32 = rBevel_in;
var d2: f32 = sdRoundBox2D(p.xz, (b - vec2f(rBevel)), max((rCorner - rBevel), 0.001));
var w: vec2f = vec2f(d2, (abs(p.y) - ((halfH - rBevel))));
return ((min(max(w.x, w.y), 0.0) + length(max(w, vec2f(0.0)))) - rBevel);
}
fn sdCapsule2D(p_in: vec2f, a_in: vec2f, b_in: vec2f, r_in: f32) -> f32 {
    var p: vec2f = p_in;
    var a: vec2f = a_in;
    var b: vec2f = b_in;
    var r: f32 = r_in;
var pa: vec2f = (p - a);
var ba: vec2f = (b - a);
var h: f32 = clamp((dot(pa, ba) / dot(ba, ba)), 0.0, 1.0);
return (length((pa - (ba * vec2f(h)))) - r);
}
fn hash21(p_in: vec2f) -> f32 {
    var p: vec2f = p_in;
p = fract((p * vec2f(123.34, 456.21)));
p = p + (dot(p, (p + vec2f(45.32))));
return fract((p.x * p.y));
}
fn valueNoise(p_in: vec2f) -> f32 {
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
fn mapHeroDetail(p_in: vec3f, matId: ptr<function, i32>) -> f32 {
    var p: vec3f = p_in;
var q: vec3f = toLocal(p);
var dFoot: f32 = sdRoundedPlate((q - vec3f(0.0, 0.005, 0.0)), (CHASSIS_HALF - vec2f(0.018)), 0.005, (CHASSIS_R - 0.015), 0.003);
var dChassis: f32 = sdRoundedPlate((q - vec3f(0.0, 0.059, 0.0)), CHASSIS_HALF, 0.053, CHASSIS_R, 0.012);
var qb1: vec3f = (q - vec3f(0.28, 0.058, ((-CHASSIS_HALF.y) - 0.004)));
var dBtn1: f32 = sdRoundedPlate(qb1.xzy, vec2f(0.085, 0.016), 0.008, 0.006, 0.004);
var qb2: vec3f = (q - vec3f((-0.08), 0.058, ((-CHASSIS_HALF.y) - 0.004)));
var dBtn2: f32 = sdRoundedPlate(qb2.xzy, vec2f(0.145, 0.016), 0.008, 0.006, 0.004);
var dButtons: f32 = min(dBtn1, dBtn2);
var dGlass: f32 = sdRoundedPlate((q - vec3f(0.0, 0.115, 0.0)), GLASS_HALF, 0.017, GLASS_R, 0.014);
var dSlit: f32 = sdRoundedPlate((q - vec3f((-0.986), (GLASS_TOP_Y + 0.002), 0.0)), vec2f(0.006, 0.085), 0.005, 0.004, 0.002);
dGlass = max(dGlass, (-dSlit));
var dMetal: f32 = min(dChassis, dButtons);
var d: f32 = dMetal;
*matId = 1;
if ((dFoot < d)) {
d = dFoot;
*matId = 2;
}
if ((dGlass < d)) {
d = dGlass;
*matId = 3;
}
return d;
}
fn mapHero(p_in: vec3f) -> f32 {
    var p: vec3f = p_in;
var dummy: i32;
return mapHeroDetail(p, &dummy);
}
fn map(p_in: vec3f) -> f32 {
    var p: vec3f = p_in;
return min(mapHero(p), p.y);
}
fn calcNormal(p_in: vec3f) -> vec3f {
    var p: vec3f = p_in;
let e: f32 = 0.0005;
let k: vec2f = vec2f(1.0, (-1.0));
return normalize(((((k.xyy * vec3f(map((p + (k.xyy * vec3f(e)))))) + (k.yyx * vec3f(map((p + (k.yyx * vec3f(e))))))) + (k.yxy * vec3f(map((p + (k.yxy * vec3f(e))))))) + (k.xxx * vec3f(map((p + (k.xxx * vec3f(e))))))));
}
fn softShadow(ro_in: vec3f, rd_in: vec3f, tMax_in: f32, k_in: f32) -> f32 {
    var ro: vec3f = ro_in;
    var rd: vec3f = rd_in;
    var tMax: f32 = tMax_in;
    var k: f32 = k_in;
var res: f32 = 1.0;
var t: f32 = 0.025;
for (var i: i32 = 0; (i < 64); i = i + 1) {
var h: f32 = mapHero((ro + (rd * vec3f(t))));
res = min(res, ((k * h) / t));
if (((res < 0.005) || (t > tMax))) {
break;
}
t = t + (max(h, 0.015));
}
return clamp(res, 0.0, 1.0);
}
fn calcAO(p_in: vec3f, n_in: vec3f) -> f32 {
    var p: vec3f = p_in;
    var n: vec3f = n_in;
var occ: f32 = 0.0;
var sca: f32 = 1.0;
for (var i: i32 = 1; (i <= 5); i = i + 1) {
var h: f32 = ((((0.018 * f32(i)) * f32(i)) * 0.45) + 0.012);
var d: f32 = map((p + (n * vec3f(h))));
occ = occ + ((((h - d)) * sca));
sca = sca * (0.72);
}
return clamp((1.0 - (2.4 * occ)), 0.12, 1.0);
}
fn rectSoftbox(d_in: vec3f, center_in: vec3f, uAxis_in: vec3f, vAxis_in: vec3f, halfSize_in: vec2f, softness_in: f32) -> f32 {
    var d: vec3f = d_in;
    var center: vec3f = center_in;
    var uAxis: vec3f = uAxis_in;
    var vAxis: vec3f = vAxis_in;
    var halfSize: vec2f = halfSize_in;
    var softness: f32 = softness_in;
var denom: f32 = dot(d, center);
if ((denom <= 0.05)) {
return 0.0;
}
var proj: vec3f = ((d / vec3f(denom)) - center);
var uv: vec2f = vec2f(dot(proj, uAxis), dot(proj, vAxis));
var q: vec2f = (abs(uv) - halfSize);
var dist: f32 = (length(max(q, vec2f(0.0))) + min(max(q.x, q.y), 0.0));
return (1.0 - smoothstep((-softness), softness, dist));
}
fn evalStudioEnv(dir_in: vec3f, lightMode_in: i32) -> vec3f {
    var dir: vec3f = dir_in;
    var lightMode: i32 = lightMode_in;
var d: vec3f = normalize(dir);
var y: f32 = clamp(d.y, (-1.0), 1.0);
var env: vec3f = mix(vec3f(0.028, 0.031, 0.038), vec3f(0.068, 0.074, 0.088), smoothstep((-0.15), 0.65, y));
var keyDir: vec3f = normalize(vec3f((-0.35), 0.86, 0.36));
var keyU: vec3f = normalize(cross(vec3f(0.0, 0.0, 1.0), keyDir));
var keyV: vec3f = cross(keyDir, keyU);
var sbKey: f32 = rectSoftbox(d, keyDir, keyU, keyV, vec2f(0.58, 0.24), 0.065);
var stripDir: vec3f = normalize(vec3f(0.76, 0.48, (-0.44)));
var stripU: vec3f = normalize(cross(vec3f(0.0, 1.0, 0.0), stripDir));
var stripV: vec3f = cross(stripDir, stripU);
var sbStrip: f32 = rectSoftbox(d, stripDir, stripU, stripV, vec2f(0.68, 0.11), 0.045);
var fillDir: vec3f = normalize(vec3f((-0.68), 0.34, 0.65));
var fillU: vec3f = normalize(cross(vec3f(0.0, 1.0, 0.0), fillDir));
var fillV: vec3f = cross(fillDir, fillU);
var sbFill: f32 = rectSoftbox(d, fillDir, fillU, fillV, vec2f(0.45, 0.22), 0.12);
var grazeDir: vec3f = normalize(vec3f(0.94, 0.18, 0.28));
var grazeU: vec3f = normalize(cross(vec3f(0.0, 1.0, 0.0), grazeDir));
var grazeV: vec3f = cross(grazeDir, grazeU);
var sbGraze: f32 = rectSoftbox(d, grazeDir, grazeU, grazeV, vec2f(0.55, 0.09), 0.035);
var backDir: vec3f = normalize(vec3f((-0.18), 0.32, (-0.93)));
var backU: vec3f = normalize(cross(vec3f(0.0, 1.0, 0.0), backDir));
var backV: vec3f = cross(backDir, backU);
var sbBack: f32 = rectSoftbox(d, backDir, backU, backV, vec2f(0.92, 0.26), 0.06);
var flag1Dir: vec3f = normalize(vec3f(0.32, 0.68, 0.66));
var f1U: vec3f = normalize(cross(vec3f(0.0, 1.0, 0.0), flag1Dir));
var f1V: vec3f = cross(flag1Dir, f1U);
var negFlag1: f32 = rectSoftbox(d, flag1Dir, f1U, f1V, vec2f(0.38, 0.34), 0.04);
var flag2Dir: vec3f = normalize(vec3f((-0.85), 0.42, (-0.30)));
var f2U: vec3f = normalize(cross(vec3f(0.0, 1.0, 0.0), flag2Dir));
var f2V: vec3f = cross(flag2Dir, f2U);
var negFlag2: f32 = rectSoftbox(d, flag2Dir, f2U, f2V, vec2f(0.34, 0.42), 0.04);
if ((lightMode == 0)) {
env = env + ((vec3f(1.55, 1.52, 1.48) * vec3f(sbKey)));
env = env + ((vec3f(1.25, 1.38, 1.58) * vec3f(sbStrip)));
env = env + ((vec3f(0.42, 0.40, 0.38) * vec3f(sbFill)));
env = env + ((vec3f(0.48, 0.52, 0.60) * vec3f(sbBack)));
}
else {
if ((lightMode == 1)) {
var baseG: f32 = dot(env, vec3f(0.2126, 0.7152, 0.0722));
env = vec3f((baseG * 1.15));
env = env + ((vec3f(1.65) * vec3f(sbKey)));
env = env + ((vec3f(1.35) * vec3f(sbStrip)));
env = env + ((vec3f(0.55) * vec3f(sbFill)));
env = env + ((vec3f(0.45) * vec3f(sbBack)));
}
else {
if ((lightMode == 2)) {
env = env * (0.62);
env = env + ((vec3f(0.32, 0.34, 0.38) * vec3f(sbKey)));
env = env + ((vec3f(2.35, 2.22, 2.02) * vec3f(sbGraze)));
env = env + ((vec3f(0.85, 0.95, 1.15) * vec3f(sbStrip)));
env = env + ((vec3f(0.24, 0.26, 0.30) * vec3f(sbFill)));
}
else {
env = env * (0.55);
env = env + ((vec3f(0.26, 0.28, 0.34) * vec3f(sbKey)));
env = env + ((vec3f(2.55, 2.68, 2.95) * vec3f(sbBack)));
env = env + ((vec3f(1.15, 1.28, 1.48) * vec3f(sbStrip)));
env = env + ((vec3f(0.28, 0.27, 0.26) * vec3f(sbFill)));
}
}
}
var negMask: f32 = clamp(max(negFlag1, negFlag2), 0.0, 1.0);
env = mix(env, vec3f(0.016, 0.017, 0.020), (negMask * 0.85));
if ((lightMode == 1)) {
env = vec3f(dot(env, vec3f(0.2126, 0.7152, 0.0722)));
}
return env;
}
fn hsv2rgb(c_in: vec3f) -> vec3f {
    var c: vec3f = c_in;
var K: vec4f = vec4f(1.0, (2.0 / 3.0), (1.0 / 3.0), 3.0);
var p: vec3f = abs(((fract((c.xxx + K.xyz)) * vec3f(6.0)) - K.www));
return (vec3f(c.z) * mix(K.xxx, clamp((p - K.xxx), vec3f(0.0), vec3f(1.0)), c.y));
}
fn sampleColorGradientPattern(uv_in: vec2f) -> vec3f {
    var uv: vec2f = uv_in;
var col: vec3f = vec3f(0.0);
var drift: f32 = (0.025 * sin((uTime * 0.35)));
if ((uv.y < 0.47)) {
var hue: f32 = fract((((uv.x * 0.94) + 0.01) + drift));
var sat: f32 = mix(0.88, 1.0, smoothstep(0.0, 0.38, uv.y));
var val: f32 = mix(0.96, 0.62, smoothstep(0.32, 0.47, uv.y));
col = hsv2rgb(vec3f(hue, sat, val));
}
else {
if ((uv.y < 0.49)) {
var tick: f32 = step(0.92, fract((uv.x * 16.0)));
col = vec3f((0.04 + (0.35 * tick)));
}
else {
if ((uv.y < 0.84)) {
var idx: f32 = floor((uv.x * 7.0));
if ((idx < 0.5)) {
col = vec3f(0.94, 0.95, 0.96);
}
else {
if ((idx < 1.5)) {
col = vec3f(0.96, 0.84, 0.04);
}
else {
if ((idx < 2.5)) {
col = vec3f(0.02, 0.88, 0.96);
}
else {
if ((idx < 3.5)) {
col = vec3f(0.06, 0.92, 0.14);
}
else {
if ((idx < 4.5)) {
col = vec3f(0.94, 0.08, 0.88);
}
else {
if ((idx < 5.5)) {
col = vec3f(0.96, 0.06, 0.05);
}
else {
col = vec3f(0.06, 0.22, 0.98);
}
}
}
}
}
}
var barV: f32 = (((uv.y - 0.49)) / 0.35);
col = col * (mix(1.0, 0.72, (barV * barV)));
}
else {
if ((uv.y < 0.86)) {
col = vec3f(0.025);
}
else {
var stepVal: f32 = (floor((uv.x * 10.0)) / 9.0);
col = vec3f(mix(0.02, 0.94, pow(stepVal, 1.35)));
}
}
}
}
var edgeD: vec2f = min(uv, (vec2f(1.0) - uv));
var frameLine: f32 = (1.0 - smoothstep(0.004, 0.008, min((edgeD.x * 2.0), edgeD.y)));
col = mix(col, vec3f(0.28, 0.30, 0.34), (frameLine * 0.45));
return col;
}
fn sampleWhiteCyanPattern(uv_in: vec2f) -> vec3f {
    var uv: vec2f = uv_in;
var pureWhite: vec3f = vec3f(0.98, 0.99, 1.00);
var pureCyan: vec3f = vec3f(0.00, 0.94, 1.00);
var jetBlack: vec3f = vec3f(0.015, 0.02, 0.025);
var col: vec3f = jetBlack;
if ((uv.y < 0.50)) {
var stripe: f32 = floor((uv.x * 12.0));
var m: f32 = ((stripe) - (3.0) * floor((stripe) / (3.0)));
if ((m < 0.5)) {
col = pureWhite;
}
else {
if ((m < 1.5)) {
col = pureCyan;
}
else {
col = jetBlack;
}
}
var hLine: f32 = (1.0 - smoothstep(0.004, 0.010, abs((uv.y - 0.25))));
col = mix(col, pureWhite, hLine);
}
else {
if ((uv.y < 0.53)) {
col = pureCyan;
}
else {
var grid: vec2f = floor((uv * vec2f(18.0, 8.0)));
var chk: f32 = (((grid.x + grid.y)) - (2.0) * floor(((grid.x + grid.y)) / (2.0)));
var sub: f32 = ((grid.x) - (3.0) * floor((grid.x) / (3.0)));
if ((chk > 0.5)) {
col = select(pureCyan, pureWhite, ((sub < 1.5)));
}
else {
col = select((pureCyan * vec3f(0.22)), jetBlack, ((sub < 0.5)));
}
}
}
var pRet: vec2f = (((uv - vec2f(0.66, 0.58))) * vec2f(2.15, 1.0));
var r: f32 = length(pRet);
var ring: f32 = (1.0 - smoothstep(0.008, 0.015, abs((r - 0.14))));
var crossH: f32 = (((1.0 - smoothstep(0.005, 0.010, abs(pRet.y)))) * step(abs(pRet.x), 0.19));
var crossV: f32 = (((1.0 - smoothstep(0.005, 0.010, abs(pRet.x)))) * step(abs(pRet.y), 0.19));
var reticle: f32 = clamp(max(ring, max(crossH, crossV)), 0.0, 1.0);
col = mix(col, pureWhite, (reticle * 0.92));
return col;
}
struct OledSample {
    emission: vec3f,
    matrixMask: f32,
    subpixelTopo: f32,
};
fn evalPenTileOLED(dispPos_in: vec2f, rdLocal_in: vec3f, openMix_in: f32) -> OledSample {
    var dispPos: vec2f = dispPos_in;
    var rdLocal: vec3f = rdLocal_in;
    var openMix: f32 = openMix_in;
var res: OledSample;
res.emission = vec3f(0.0);
res.matrixMask = 0.0;
res.subpixelTopo = 0.0;
var parallax: vec2f = (rdLocal.xz * vec2f(((GLASS_THICK / max((-rdLocal.y), 0.28)))));
var pSub: vec2f = (dispPos + parallax);
var uv: vec2f = (((pSub / ((vec2f(2.0) * DISP_HALF)))) + vec2f(0.5));
var pat0: vec3f = sampleColorGradientPattern(clamp(uv, vec2f(0.0), vec2f(1.0)));
var pat1: vec3f = sampleWhiteCyanPattern(clamp(uv, vec2f(0.0), vec2f(1.0)));
var targetCol: vec3f = mix(pat0, pat1, smoothstep(0.0, 1.0, openMix));
var cellsY: f32 = 64.0;
var pitch: f32 = (((2.0 * DISP_HALF.y)) / cellsY);
var cellCoord: vec2f = (pSub / vec2f(pitch));
var dcx: vec2f = dpdx(cellCoord);
var dcy: vec2f = dpdy(cellCoord);
var fw: f32 = max(length(dcx), length(dcy));
var aa: f32 = clamp((fw * 0.85), 0.006, 0.25);
var detailFade: f32 = (1.0 - smoothstep(0.085, 0.23, fw));
var rbCell: vec2f = floor((cellCoord + vec2f(0.5)));
var rbLocal: vec2f = (cellCoord - rbCell);
var parity: f32 = (((rbCell.x + rbCell.y)) - (2.0) * floor(((rbCell.x + rbCell.y)) / (2.0)));
var dL1: f32 = (abs(rbLocal.x) + abs(rbLocal.y));
var dL2: f32 = length(rbLocal);
var dDiamond: f32 = mix(dL1, (dL2 * 1.18), 0.16);
var rRed: f32 = 0.315;
var rBlue: f32 = 0.365;
var maskR: f32 = (((1.0 - parity)) * ((1.0 - smoothstep((rRed - aa), (rRed + aa), dDiamond))));
var maskB: f32 = (parity * ((1.0 - smoothstep((rBlue - aa), (rBlue + aa), dDiamond))));
var coreR: f32 = (((1.0 - parity)) * ((1.0 - smoothstep(0.04, rRed, dDiamond))));
var coreB: f32 = (parity * ((1.0 - smoothstep(0.04, rBlue, dDiamond))));
var gCell: vec2f = floor(cellCoord);
var gLocal: vec2f = (cellCoord - ((gCell + vec2f(0.5))));
var gParity: f32 = (((gCell.x + gCell.y)) - (2.0) * floor(((gCell.x + gCell.y)) / (2.0)));
var gAngle: f32 = select((((-PI) * 0.25)), ((PI * 0.25)), ((gParity < 0.5)));
var gRot: vec2f = (rot2(gAngle) * gLocal);
var dGreen: f32 = sdCapsule2D(gRot, vec2f((-0.085), 0.0), vec2f(0.085, 0.0), 0.105);
var maskG: f32 = (1.0 - smoothstep((-aa), aa, dGreen));
var coreG: f32 = (1.0 - smoothstep((-0.10), 0.02, dGreen));
let avgR: f32 = 0.115;
let avgG: f32 = 0.155;
let avgB: f32 = 0.150;
var subCenterR: vec2f = (((((rbCell) * vec2f(pitch))) / ((vec2f(2.0) * DISP_HALF))) + vec2f(0.5));
var subCenterG: vec2f = ((((((gCell + vec2f(0.5))) * vec2f(pitch))) / ((vec2f(2.0) * DISP_HALF))) + vec2f(0.5));
var colRB: vec3f = mix(sampleColorGradientPattern(clamp(subCenterR, vec2f(0.0), vec2f(1.0))), sampleWhiteCyanPattern(clamp(subCenterR, vec2f(0.0), vec2f(1.0))), smoothstep(0.0, 1.0, openMix));
var colG: vec3f = mix(sampleColorGradientPattern(clamp(subCenterG, vec2f(0.0), vec2f(1.0))), sampleWhiteCyanPattern(clamp(subCenterG, vec2f(0.0), vec2f(1.0))), smoothstep(0.0, 1.0, openMix));
var driveR: vec3f = mix(targetCol, colRB, detailFade);
var driveG: vec3f = mix(targetCol, colG, detailFade);
var driveB: vec3f = mix(targetCol, colRB, detailFade);
var boostR: f32 = mix(1.0, (((maskR * ((0.82 + (0.36 * coreR))))) / ((avgR * 3.1))), detailFade);
var boostG: f32 = mix(1.0, (((maskG * ((0.82 + (0.36 * coreG))))) / ((avgG * 2.5))), detailFade);
var boostB: f32 = mix(1.0, (((maskB * ((0.82 + (0.36 * coreB))))) / ((avgB * 2.6))), detailFade);
var haloR: f32 = (((((1.0 - parity)) * exp(((-max((dDiamond - rRed), 0.0)) * 14.0))) * 0.16) * detailFade);
var haloG: f32 = ((exp(((-max(dGreen, 0.0)) * 16.0)) * 0.14) * detailFade);
var haloB: f32 = (((parity * exp(((-max((dDiamond - rBlue), 0.0)) * 14.0))) * 0.16) * detailFade);
var emit: vec3f;
emit.r = (driveR.r * ((boostR + haloR)));
emit.g = (driveG.g * ((boostG + haloG)));
emit.b = (driveB.b * ((boostB + haloB)));
emit = (pow(max(emit, vec3f(0.0)), vec3f(1.55)) * vec3f(1.45));
var dDisp: f32 = sdRoundBox2D(pSub, DISP_HALF, DISP_R);
var activeMask: f32 = (1.0 - smoothstep((-0.0025), 0.0025, dDisp));
res.emission = (emit * vec3f(activeMask));
res.matrixMask = (clamp(((maskR + maskG) + maskB), 0.0, 1.0) * activeMask);
res.subpixelTopo = (mix(0.28, res.matrixMask, detailFade) * activeMask);
return res;
}
fn D_GGX(NoH_in: f32, rough_in: f32) -> f32 {
    var NoH: f32 = NoH_in;
    var rough: f32 = rough_in;
var a: f32 = (rough * rough);
var a2: f32 = (a * a);
var d: f32 = (((NoH * NoH) * ((a2 - 1.0))) + 1.0);
return (a2 / ((((PI * d) * d) + 1e-6)));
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
fn F_Schlick(cosTheta_in: f32, F0_in: vec3f) -> vec3f {
    var cosTheta: f32 = cosTheta_in;
    var F0: vec3f = F0_in;
return (F0 + (((vec3f(1.0) - F0)) * vec3f(pow(clamp((1.0 - cosTheta), 0.0, 1.0), 5.0))));
}
fn shadeDirectLight(N_in: vec3f, V_in: vec3f, L_in: vec3f, lightCol_in: vec3f, baseCol_in: vec3f, metallic_in: f32, rough_in: f32, F0_in: vec3f) -> vec3f {
    var N: vec3f = N_in;
    var V: vec3f = V_in;
    var L: vec3f = L_in;
    var lightCol: vec3f = lightCol_in;
    var baseCol: vec3f = baseCol_in;
    var metallic: f32 = metallic_in;
    var rough: f32 = rough_in;
    var F0: vec3f = F0_in;
var H: vec3f = normalize((V + L));
var NoL: f32 = max(dot(N, L), 0.0);
var NoV: f32 = max(dot(N, V), 0.001);
var NoH: f32 = max(dot(N, H), 0.0);
var HoV: f32 = max(dot(H, V), 0.0);
var D: f32 = D_GGX(NoH, rough);
var G: f32 = G_SchlickGGX(NoV, NoL, rough);
var F: vec3f = F_Schlick(HoV, F0);
var spec: vec3f = (((vec3f((D * G)) * F)) / vec3f(max(((4.0 * NoV) * NoL), 0.001)));
var kD: vec3f = (((vec3f(1.0) - F)) * vec3f(((1.0 - metallic))));
var diff: vec3f = ((kD * baseCol) / vec3f(PI));
return ((((diff + spec)) * lightCol) * vec3f(NoL));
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
var uv: vec2f = (((frag_coord_bu.xy - vec2f((0.5 * uResolution)))) / vec2f(uResolution.y));
var ro: vec3f;
var ta: vec3f;
var fl: f32;
if ((uCamMode == 0)) {
var subtleOrbit: f32 = (0.03 * sin((uTime * 0.25)));
ro = vec3f((1.06 + subtleOrbit), 1.82, 2.52);
ta = vec3f(0.0, 0.04, 0.02);
fl = 2.20;
}
else {
var macroLocal: vec3f = vec3f(0.28, GLASS_TOP_Y, 0.13);
var macroWorld: vec3f = macroLocal;
{
var _sw2: vec2f = (rot2(MODULE_YAW) * macroWorld.xz);
macroWorld = vec3f(_sw2.x, macroWorld.y, _sw2.y);
}
ta = macroWorld;
ro = (macroWorld + vec3f(0.32, 0.96, 0.94));
fl = 2.35;
}
var ww: vec3f = normalize((ta - ro));
var uu: vec3f = normalize(cross(ww, vec3f(0.0, 1.0, 0.0)));
var vv: vec3f = cross(uu, ww);
var rd: vec3f = normalize((((vec3f(uv.x) * uu) + (vec3f(uv.y) * vv)) + (vec3f(fl) * ww)));
var t: f32 = 0.0;
let tMax: f32 = 18.0;
var hit: bool = false;
for (var i: i32 = 0; (i < 128); i = i + 1) {
var p: vec3f = (ro + (rd * vec3f(t)));
var d: f32 = map(p);
if ((d < 0.00035)) {
hit = true;
break;
}
t = t + ((d * 0.92));
if ((t > tMax)) {
break;
}
}
var col: vec3f = evalStudioEnv(rd, uLightMode);
if (hit) {
var p: vec3f = (ro + (rd * vec3f(t)));
var matId: i32 = 0;
var dHero: f32 = mapHeroDetail(p, &matId);
var isBench: bool = ((p.y <= (dHero + 0.001)));
var N: vec3f = select(calcNormal(p), vec3f(0.0, 1.0, 0.0), isBench);
var V: vec3f = (-rd);
var ao: f32 = calcAO(p, N);
var keyL: vec3f;
var keyCol: vec3f;
var rimL: vec3f;
var rimCol: vec3f;
if ((uLightMode == 0)) {
keyL = normalize(vec3f((-0.35), 0.86, 0.36));
keyCol = vec3f(1.50, 1.48, 1.44);
rimL = normalize(vec3f(0.76, 0.48, (-0.44)));
rimCol = vec3f(0.85, 0.94, 1.10);
}
else {
if ((uLightMode == 1)) {
keyL = normalize(vec3f((-0.35), 0.86, 0.36));
keyCol = vec3f(1.55);
rimL = normalize(vec3f(0.76, 0.48, (-0.44)));
rimCol = vec3f(0.95);
}
else {
if ((uLightMode == 2)) {
keyL = normalize(vec3f(0.94, 0.22, 0.28));
keyCol = vec3f(2.25, 2.12, 1.95);
rimL = normalize(vec3f((-0.65), 0.32, (-0.68)));
rimCol = vec3f(0.55, 0.62, 0.74);
}
else {
keyL = normalize(vec3f((-0.18), 0.38, (-0.91)));
keyCol = vec3f(2.40, 2.52, 2.75);
rimL = normalize(vec3f(0.78, 0.45, (-0.42)));
rimCol = vec3f(0.95, 1.05, 1.25);
}
}
}
var shKey: f32 = softShadow((p + (N * vec3f(0.014))), keyL, 6.0, 12.0);
var shRim: f32 = softShadow((p + (N * vec3f(0.014))), rimL, 6.0, 10.0);
if (isBench) {
var g1: f32 = valueNoise((p.xz * vec2f(26.0)));
var g2: f32 = valueNoise((p.xz * vec2f(110.0)));
var grain: f32 = ((g1 * 0.65) + (g2 * 0.35));
var benchBase: vec3f = (vec3f(0.044, 0.047, 0.054) * vec3f(((0.88 + (0.22 * grain)))));
if ((uLightMode == 1)) {
benchBase = vec3f((0.056 * ((0.90 + (0.18 * grain)))));
}
var rough: f32 = mix(0.42, 0.56, grain);
var F0: vec3f = vec3f(0.04);
var direct: vec3f = (shadeDirectLight(N, V, keyL, keyCol, benchBase, 0.0, rough, F0) * vec3f(shKey));
direct = direct + ((shadeDirectLight(N, V, rimL, rimCol, benchBase, 0.0, rough, F0) * vec3f(shRim)));
var R: vec3f = reflect((-V), N);
var envSpec: vec3f = evalStudioEnv(R, uLightMode);
var envDiff: vec3f = evalStudioEnv(N, uLightMode);
var F: vec3f = F_Schlick(max(dot(N, V), 0.0), F0);
var lit: vec3f = ((direct + (((benchBase * envDiff) * vec3f(0.55)) * vec3f(ao))) + ((((envSpec * F) * vec3f(((1.0 - rough)))) * vec3f(0.55)) * vec3f(ao)));
var pool: f32 = exp(((-dot(p.xz, p.xz)) * 0.16));
lit = lit * (mix(0.55, 1.08, pool));
if ((uLightMode != 1)) {
var ql: vec3f = toLocal(p);
var dMod: f32 = sdRoundBox2D(ql.xz, CHASSIS_HALF, CHASSIS_R);
var spill: f32 = (exp(((-max(dMod, 0.0)) * 3.8)) * 0.045);
var spillTint: vec3f = mix(vec3f(0.35, 0.55, 0.72), vec3f(0.35, 0.85, 0.98), smoothstep(0.0, 1.0, uOpen));
lit = lit + ((spillTint * vec3f(spill)));
}
var fog: f32 = (1.0 - exp((((-t) * t) * 0.0085)));
var bgCol: vec3f = evalStudioEnv(rd, uLightMode);
col = mix(lit, bgCol, clamp(fog, 0.0, 0.85));
}
else {
var q: vec3f = toLocal(p);
var rdLocal: vec3f = vecToLocal(rd);
if ((matId == 1)) {
var micro: f32 = valueNoise(((q.xz * vec2f(180.0)) + vec2f((q.y * 220.0))));
var baseCol: vec3f = (vec3f(0.145, 0.152, 0.168) * vec3f(((0.93 + (0.14 * micro)))));
var metallic: f32 = 0.88;
var rough: f32 = (0.24 + (0.05 * micro));
var antBand: f32 = (smoothstep(0.012, 0.008, abs((abs(q.x) - 0.78))) * step(0.46, abs(q.z)));
if ((antBand > 0.5)) {
baseCol = vec3f(0.055, 0.058, 0.064);
metallic = 0.10;
rough = 0.36;
}
if ((uLightMode == 1)) {
baseCol = vec3f((dot(baseCol, vec3f(0.2126, 0.7152, 0.0722)) * 1.15));
}
var F0: vec3f = mix(vec3f(0.04), baseCol, metallic);
var direct: vec3f = (shadeDirectLight(N, V, keyL, keyCol, baseCol, metallic, rough, F0) * vec3f(shKey));
direct = direct + ((shadeDirectLight(N, V, rimL, rimCol, baseCol, metallic, rough, F0) * vec3f(shRim)));
var R: vec3f = reflect((-V), N);
var envSpec: vec3f = evalStudioEnv(R, uLightMode);
var envDiff: vec3f = evalStudioEnv(N, uLightMode);
var F: vec3f = F_Schlick(max(dot(N, V), 0.0), F0);
col = ((direct + ((((baseCol * vec3f(((1.0 - metallic)))) * envDiff) * vec3f(0.45)) * vec3f(ao))) + (((envSpec * F) * vec3f(mix(0.85, 0.45, rough))) * vec3f(ao)));
}
else {
if ((matId == 2)) {
var baseCol: vec3f = vec3f(0.032, 0.034, 0.038);
if ((uLightMode == 1)) {
baseCol = vec3f(0.045);
}
var direct: vec3f = (shadeDirectLight(N, V, keyL, keyCol, baseCol, 0.0, 0.65, vec3f(0.03)) * vec3f(shKey));
col = (direct + (((baseCol * evalStudioEnv(N, uLightMode)) * vec3f(0.45)) * vec3f(ao)));
}
else {
var NoV: f32 = max(dot(N, V), 0.001);
var F0_glass: vec3f = vec3f(0.043);
var F_glass: vec3f = F_Schlick(NoV, F0_glass);
var Nlocal: vec3f = vecToLocal(N);
var rdInLocal: vec3f = glsl_refract3(rdLocal, Nlocal, (1.0 / 1.52));
var topFaceMask: f32 = smoothstep(0.86, 0.985, Nlocal.y);
var oled: OledSample = evalPenTileOLED(q.xz, rdInLocal, uOpen);
var dDisp: f32 = sdRoundBox2D((q.xz + (rdInLocal.xz * vec2f(((GLASS_THICK / max((-rdInLocal.y), 0.28)))))), DISP_HALF, DISP_R);
var inDisplay: f32 = (1.0 - smoothstep((-0.003), 0.003, dDisp));
var camPos: vec2f = vec2f((-0.885), 0.0);
var dCam: f32 = length((q.xz - camPos));
var camRing: f32 = (1.0 - smoothstep(0.022, 0.025, dCam));
var camLens: f32 = (1.0 - smoothstep(0.011, 0.013, dCam));
var underBase: vec3f = mix(vec3f(0.018, 0.020, 0.024), vec3f(0.010, 0.011, 0.014), inDisplay);
var matrixSheen: f32 = oled.subpixelTopo;
if ((uLightMode == 1)) {
underBase = mix(vec3f(0.055), vec3f((0.028 + (0.095 * matrixSheen))), inDisplay);
}
else {
underBase = underBase + (((vec3f(0.008, 0.010, 0.014) * vec3f(matrixSheen)) * vec3f(inDisplay)));
}
if ((camRing > 0.01)) {
oled.emission = oled.emission * (((1.0 - camRing)));
var lensCol: vec3f = select(vec3f(0.012, 0.018, 0.042), vec3f(0.025), ((uLightMode == 1)));
underBase = mix(underBase, lensCol, camRing);
if (((camLens > 0.01) && (uLightMode != 1))) {
var arGlint: f32 = pow(max(dot(reflect((-V), N), keyL), 0.0), 24.0);
underBase = underBase + (((vec3f(0.12, 0.18, 0.55) * vec3f(arGlint)) * vec3f(camLens)));
}
}
var underLit: vec3f = (shadeDirectLight(N, V, keyL, keyCol, underBase, 0.05, 0.34, vec3f(0.04)) * vec3f(shKey));
underLit = underLit + ((shadeDirectLight(N, V, rimL, rimCol, underBase, 0.05, 0.34, vec3f(0.04)) * vec3f(shRim)));
underLit = underLit + ((((underBase * evalStudioEnv(N, uLightMode)) * vec3f(0.42)) * vec3f(ao)));
var bevelMask: f32 = (1.0 - topFaceMask);
var bevelTint: vec3f = select(vec3f(0.09, 0.14, 0.15), vec3f(0.18), ((uLightMode == 1)));
underLit = underLit + (((bevelTint * vec3f(bevelMask)) * vec3f(((0.25 + (0.55 * pow((1.0 - NoV), 2.5)))))));
var emission: vec3f = ((oled.emission * vec3f(topFaceMask)) * ((vec3f(1.0) - F_glass)));
if ((uLightMode == 1)) {
emission = vec3f(0.0);
}
else {
if (((uLightMode == 2) || (uLightMode == 3))) {
emission = emission * (0.85);
}
}
var R: vec3f = reflect((-V), N);
var envSharp: vec3f = evalStudioEnv(R, uLightMode);
var envBroad: vec3f = evalStudioEnv(normalize(mix(R, N, 0.18)), uLightMode);
var glassSpec: vec3f = (mix(envSharp, envBroad, 0.14) * F_glass);
var directSpec: vec3f = (shadeDirectLight(N, V, keyL, keyCol, vec3f(0.0), 0.0, 0.045, F0_glass) * vec3f(shKey));
directSpec = directSpec + ((shadeDirectLight(N, V, rimL, rimCol, vec3f(0.0), 0.0, 0.055, F0_glass) * vec3f(shRim)));
col = ((((underLit * ((vec3f(1.0) - F_glass))) + emission) + (glassSpec * vec3f(1.15))) + (directSpec * vec3f(0.65)));
}
}
}
}
var vig: f32 = (1.0 - (0.16 * dot(uv, uv)));
col = col * (clamp(vig, 0.78, 1.0));
if ((uLightMode == 1)) {
col = vec3f(dot(col, vec3f(0.2126, 0.7152, 0.0722)));
}
col = acesToneMap((col * vec3f(0.96)));
col = clamp(col, vec3f(0.004), vec3f(0.945));
col = pow(col, vec3f((1.0 / 2.2)));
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
