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
const TILE_TILT: f32 = 0.44;
const COS_TILT: f32 = 0.90475166;
const SIN_TILT: f32 = 0.42593947;
const FRAME_HALF: vec3f = vec3f(0.82, 0.045, 0.82);
const FRAME_RAD: f32 = 0.010;
const TILE_Y_CENTER: f32 = (((((FRAME_HALF.y - FRAME_RAD)) * COS_TILT) + (((FRAME_HALF.z - FRAME_RAD)) * SIN_TILT)) + FRAME_RAD);
const MAT_BENCH: i32 = 0;
const MAT_FRAME: i32 = 1;
const MAT_BACKSHEET: i32 = 2;
const MAT_SILICON: i32 = 3;
const MAT_BUSBAR: i32 = 4;
const MAT_STAND: i32 = 5;
fn hash12(p_in: vec2f) -> f32 {
    var p: vec2f = p_in;
var p3: vec3f = fract((vec3f(p.xyx) * vec3f(0.1031)));
p3 = p3 + (dot(p3, (p3.yzx + vec3f(33.33))));
return fract((((p3.x + p3.y)) * p3.z));
}
fn hash22(p_in: vec2f) -> vec2f {
    var p: vec2f = p_in;
var p3: vec3f = fract((vec3f(p.xyx) * vec3f(0.1031, 0.1030, 0.0973)));
p3 = p3 + (dot(p3, (p3.yzx + vec3f(33.33))));
return fract((((p3.xx + p3.yz)) * p3.zy));
}
fn valueNoise(p_in: vec2f) -> f32 {
    var p: vec2f = p_in;
var i: vec2f = floor(p);
var f: vec2f = fract(p);
var u: vec2f = ((f * f) * ((vec2f(3.0) - (vec2f(2.0) * f))));
var a: f32 = hash12(i);
var b: f32 = hash12((i + vec2f(1.0, 0.0)));
var c: f32 = hash12((i + vec2f(0.0, 1.0)));
var d: f32 = hash12((i + vec2f(1.0, 1.0)));
return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}
fn fbm2(p_in: vec2f) -> f32 {
    var p: vec2f = p_in;
var v: f32 = 0.0;
var a: f32 = 0.5;
var m: mat2x2f = mat2x2f(0.80, (-0.60), 0.60, 0.80);
for (var i: i32 = 0; (i < 4); i = i + 1) {
v = v + ((a * valueNoise(p)));
p = (((m * p) * vec2f(2.03)) + vec2f(17.1, 31.7));
a = a * (0.5);
}
return v;
}
fn voronoiCrystal(x_in: vec2f) -> vec4f {
    var x: vec2f = x_in;
var n: vec2f = floor(x);
var f: vec2f = fract(x);
var mg: vec2f;
var mr: vec2f;
var bestCell: vec2f = vec2f(0.0);
var md: f32 = 8.0;
for (var j: i32 = (-1); (j <= 1); j = j + 1) {
for (var i: i32 = (-1); (i <= 1); i = i + 1) {
var g: vec2f = vec2f(f32(i), f32(j));
var o: vec2f = hash22((n + g));
var r: vec2f = ((g + ((vec2f(0.12) + (vec2f(0.76) * o)))) - f);
var d: f32 = dot(r, r);
if ((d < md)) {
md = d;
mr = r;
mg = g;
bestCell = (n + g);
}
}
}
md = 8.0;
for (var j: i32 = (-1); (j <= 1); j = j + 1) {
for (var i: i32 = (-1); (i <= 1); i = i + 1) {
var g: vec2f = (mg + vec2f(f32(i), f32(j)));
var o: vec2f = hash22((n + g));
var r: vec2f = ((g + ((vec2f(0.12) + (vec2f(0.76) * o)))) - f);
if ((dot((mr - r), (mr - r)) > 0.00001)) {
md = min(md, dot((vec2f(0.5) * ((mr + r))), normalize((r - mr))));
}
}
}
return vec4f(bestCell, md, hash12(bestCell));
}
fn worldToTile(p_in: vec3f) -> vec3f {
    var p: vec3f = p_in;
var w: vec3f = (p - vec3f(0.0, TILE_Y_CENTER, 0.0));
return vec3f(w.x, ((w.y * COS_TILT) + (w.z * SIN_TILT)), (((-w.y) * SIN_TILT) + (w.z * COS_TILT)));
}
fn tileDirToWorld(d_in: vec3f) -> vec3f {
    var d: vec3f = d_in;
return vec3f(d.x, ((d.y * COS_TILT) - (d.z * SIN_TILT)), ((d.y * SIN_TILT) + (d.z * COS_TILT)));
}
fn sdRoundBox(p_in: vec3f, b_in: vec3f, r_in: f32) -> f32 {
    var p: vec3f = p_in;
    var b: vec3f = b_in;
    var r: f32 = r_in;
var q: vec3f = (abs(p) - ((b - vec3f(r))));
return ((length(max(q, vec3f(0.0))) + min(max(q.x, max(q.y, q.z)), 0.0)) - r);
}
fn sdBox(p_in: vec3f, b_in: vec3f) -> f32 {
    var p: vec3f = p_in;
    var b: vec3f = b_in;
var q: vec3f = (abs(p) - b);
return (length(max(q, vec3f(0.0))) + min(max(q.x, max(q.y, q.z)), 0.0));
}
fn sdPseudoSquare2D(p_in: vec2f, halfSize_in: f32, chamferSum_in: f32) -> f32 {
    var p: vec2f = p_in;
    var halfSize: f32 = halfSize_in;
    var chamferSum: f32 = chamferSum_in;
var a: vec2f = abs(p);
var dSquare: f32 = (max(a.x, a.y) - halfSize);
var dChamfer: f32 = ((((a.x + a.y) - chamferSum)) * 0.70710678);
return max(dSquare, dChamfer);
}
fn sdExtrude2D(d2d_in: f32, y_in: f32, halfH_in: f32, r_in: f32) -> f32 {
    var d2d: f32 = d2d_in;
    var y: f32 = y_in;
    var halfH: f32 = halfH_in;
    var r: f32 = r_in;
var w: vec2f = vec2f((d2d + r), (abs(y) - ((halfH - r))));
return ((min(max(w.x, w.y), 0.0) + length(max(w, vec2f(0.0)))) - r);
}
fn mapHeroMat(p_in: vec3f, matId: ptr<function, i32>) -> f32 {
    var p: vec3f = p_in;
var q: vec3f = worldToTile(p);
var dOuter: f32 = sdRoundBox(q, FRAME_HALF, FRAME_RAD);
var bevelExpand: f32 = clamp((((q.y - 0.028)) * 0.85), 0.0, 0.016);
var dWell: f32 = sdBox((q - vec3f(0.0, 0.055, 0.0)), vec3f((0.760 + bevelExpand), 0.044, (0.760 + bevelExpand)));
var dFrame: f32 = max(dOuter, (-dWell));
var sideGroove: f32 = max((abs(q.y) - 0.006), (0.816 - max(abs(q.x), abs(q.z))));
dFrame = max(dFrame, ((-sideGroove) * 0.45));
var dMin: f32 = dFrame;
*matId = MAT_FRAME;
var dBack: f32 = sdRoundBox((q - vec3f(0.0, 0.012, 0.0)), vec3f(0.768, 0.005, 0.768), 0.002);
if ((dBack < dMin)) {
dMin = dBack;
*matId = MAT_BACKSHEET;
}
var dWafer2D: f32 = sdPseudoSquare2D(q.xz, 0.742, 1.245);
var dWafer: f32 = sdExtrude2D(dWafer2D, (q.y - 0.021), 0.007, 0.003);
if ((dWafer < dMin)) {
dMin = dWafer;
*matId = MAT_SILICON;
}
var bx: f32 = min(abs(q.x), abs((abs(q.x) - 0.45)));
var dBus: f32 = sdRoundBox(vec3f(bx, (q.y - 0.0308), q.z), vec3f(0.0235, 0.0038, 0.728), 0.0022);
if ((dBus < dMin)) {
dMin = dBus;
*matId = MAT_BUSBAR;
}
var sp: vec3f = (p - vec3f(0.0, 0.145, (-0.34)));
var dFoot: f32 = sdRoundBox(sp, vec3f(0.46, 0.145, 0.08), 0.012);
dFoot = max(dFoot, (q.y + 0.025));
if ((dFoot < dMin)) {
dMin = dFoot;
*matId = MAT_STAND;
}
return dMin;
}
fn mapHero(p_in: vec3f) -> f32 {
    var p: vec3f = p_in;
var dummy: i32;
return mapHeroMat(p, &dummy);
}
fn mapScene(p_in: vec3f) -> f32 {
    var p: vec3f = p_in;
return min(p.y, mapHero(p));
}
fn calcNormal(p_in: vec3f) -> vec3f {
    var p: vec3f = p_in;
let k: vec2f = vec2f(1.0, (-1.0));
let e: f32 = 0.0005;
return normalize(((((k.xyy * vec3f(mapHero((p + (k.xyy * vec3f(e)))))) + (k.yyx * vec3f(mapHero((p + (k.yyx * vec3f(e))))))) + (k.yxy * vec3f(mapHero((p + (k.yxy * vec3f(e))))))) + (k.xxx * vec3f(mapHero((p + (k.xxx * vec3f(e))))))));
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
fn calcAO(pos_in: vec3f, nor_in: vec3f) -> f32 {
    var pos: vec3f = pos_in;
    var nor: vec3f = nor_in;
var occ: f32 = 0.0;
var sca: f32 = 1.0;
for (var i: i32 = 0; (i < 5); i = i + 1) {
var h: f32 = (0.015 + (0.045 * f32(i)));
var d: f32 = mapScene((pos + (vec3f(h) * nor)));
occ = occ + ((((h - d)) * sca));
sca = sca * (0.72);
}
return clamp((1.0 - (2.6 * occ)), 0.12, 1.0);
}
struct LightRig {
    keyDir: vec3f,
    keyCol: vec3f,
    fillDir: vec3f,
    fillCol: vec3f,
    rimDir: vec3f,
    rimCol: vec3f,
    envScale: f32,
    neutral: f32,
};
fn getLightRig(mode_in: i32) -> LightRig {
    var mode: i32 = mode_in;
var r: LightRig;
r.neutral = select(0.0, 1.0, ((mode == 1)));
if ((mode == 1)) {
r.keyDir = normalize(vec3f((-0.52), 0.78, 0.35));
r.keyCol = vec3f(2.55);
r.fillDir = normalize(vec3f(0.75, 0.42, 0.51));
r.fillCol = vec3f(0.82);
r.rimDir = normalize(vec3f(0.18, 0.62, (-0.76)));
r.rimCol = vec3f(1.15);
r.envScale = 1.05;
}
else {
if ((mode == 2)) {
r.keyDir = normalize(vec3f((-0.92), 0.24, 0.31));
r.keyCol = vec3f(3.15, 2.98, 2.78);
r.fillDir = normalize(vec3f(0.68, 0.52, 0.52));
r.fillCol = vec3f(0.50, 0.56, 0.65);
r.rimDir = normalize(vec3f(0.35, 0.42, (-0.84)));
r.rimCol = vec3f(1.25, 1.32, 1.45);
r.envScale = 0.78;
}
else {
if ((mode == 3)) {
r.keyDir = normalize(vec3f((-0.18), 0.44, (-0.88)));
r.keyCol = vec3f(3.10, 3.22, 3.40);
r.fillDir = normalize(vec3f((-0.45), 0.72, 0.53));
r.fillCol = vec3f(0.85, 0.88, 0.94);
r.rimDir = normalize(vec3f(0.72, 0.38, (-0.58)));
r.rimCol = vec3f(1.65, 1.60, 1.55);
r.envScale = 0.92;
}
else {
r.keyDir = normalize(vec3f((-0.48), 0.79, 0.38));
r.keyCol = vec3f(2.65, 2.58, 2.48);
r.fillDir = normalize(vec3f(0.76, 0.44, 0.48));
r.fillCol = vec3f(0.78, 0.85, 0.96);
r.rimDir = normalize(vec3f(0.16, 0.58, (-0.80)));
r.rimCol = vec3f(1.25, 1.32, 1.45);
r.envScale = 1.05;
}
}
}
return r;
}
fn softboxMask(d_in: vec3f, center_in: vec3f, axisU_in: vec3f, axisV_in: vec3f, halfExt_in: vec2f, edgeSoft_in: f32) -> f32 {
    var d: vec3f = d_in;
    var center: vec3f = center_in;
    var axisU: vec3f = axisU_in;
    var axisV: vec3f = axisV_in;
    var halfExt: vec2f = halfExt_in;
    var edgeSoft: f32 = edgeSoft_in;
var proj: f32 = dot(d, center);
if ((proj <= 0.05)) {
return 0.0;
}
var p: vec3f = ((d / vec3f(proj)) - center);
var uv: vec2f = vec2f(dot(p, axisU), dot(p, axisV));
var dist: vec2f = (abs(uv) - halfExt);
var sd: f32 = max(dist.x, dist.y);
return (1.0 - smoothstep((-edgeSoft), edgeSoft, sd));
}
fn sampleStudioEnv(dir_in: vec3f, rough_in: f32, lightMode_in: i32) -> vec3f {
    var dir: vec3f = dir_in;
    var rough: f32 = rough_in;
    var lightMode: i32 = lightMode_in;
var d: vec3f = normalize(dir);
var blur: f32 = mix(0.06, 0.65, (rough * rough));
var neutral: bool = ((lightMode == 1));
var floorCol: vec3f = select(vec3f(0.088, 0.092, 0.100), vec3f(0.095), neutral);
var wallCol: vec3f = select(vec3f(0.175, 0.185, 0.205), vec3f(0.185), neutral);
var ceilCol: vec3f = select(vec3f(0.220, 0.235, 0.260), vec3f(0.240), neutral);
var col: vec3f = mix(floorCol, wallCol, smoothstep((-0.20), 0.18, d.y));
col = mix(col, ceilCol, smoothstep(0.18, 0.85, d.y));
var sb1Center: vec3f = normalize(vec3f((-0.30), 0.86, 0.40));
if ((lightMode == 2)) {
sb1Center = normalize(vec3f((-0.82), 0.34, 0.45));
}
if ((lightMode == 3)) {
sb1Center = normalize(vec3f((-0.12), 0.55, (-0.82)));
}
var sb1U: vec3f = normalize(cross(vec3f(0.0, 0.0, 1.0), sb1Center));
if ((length(cross(vec3f(0.0, 0.0, 1.0), sb1Center)) < 0.01)) {
sb1U = vec3f(1.0, 0.0, 0.0);
}
var sb1V: vec3f = normalize(cross(sb1Center, sb1U));
var sb1: f32 = softboxMask(d, sb1Center, sb1U, sb1V, (vec2f(0.55, 0.38) + vec2f((blur * 0.4))), (0.08 + blur));
var sb1Tint: vec3f = select(vec3f(2.45, 2.38, 2.28), vec3f(2.35), neutral);
col = col + (((vec3f(sb1) * sb1Tint) * vec3f(((1.0 - (0.55 * rough))))));
var sb2Center: vec3f = normalize(vec3f(0.84, 0.38, 0.38));
var sb2U: vec3f = normalize(cross(vec3f(0.0, 1.0, 0.0), sb2Center));
var sb2V: vec3f = normalize(cross(sb2Center, sb2U));
var sb2: f32 = softboxMask(d, sb2Center, sb2U, sb2V, (vec2f(0.18, 0.62) + vec2f((blur * 0.3))), (0.07 + blur));
var sb2Tint: vec3f = select(vec3f(1.42, 1.56, 1.78), vec3f(1.55), neutral);
col = col + (((vec3f(sb2) * sb2Tint) * vec3f(((1.0 - (0.50 * rough))))));
var sb3Center: vec3f = normalize(vec3f(0.08, 0.48, (-0.87)));
var sb3U: vec3f = normalize(cross(vec3f(0.0, 1.0, 0.0), sb3Center));
var sb3V: vec3f = normalize(cross(sb3Center, sb3U));
var sb3: f32 = softboxMask(d, sb3Center, sb3U, sb3V, (vec2f(0.68, 0.20) + vec2f((blur * 0.3))), (0.08 + blur));
var sb3Tint: vec3f = select(vec3f(1.60, 1.68, 1.82), vec3f(1.65), neutral);
var rimBoost: f32 = select(1.0, 1.85, ((lightMode == 3)));
col = col + ((((vec3f(sb3) * sb3Tint) * vec3f(rimBoost)) * vec3f(((1.0 - (0.45 * rough))))));
var nf1Center: vec3f = normalize(vec3f((-0.85), 0.25, (-0.45)));
var nf1U: vec3f = normalize(cross(vec3f(0.0, 1.0, 0.0), nf1Center));
var nf1V: vec3f = normalize(cross(nf1Center, nf1U));
var nf1: f32 = softboxMask(d, nf1Center, nf1U, nf1V, vec2f(0.45, 0.55), (0.12 + blur));
var nf2Center: vec3f = normalize(vec3f(0.52, 0.72, (-0.45)));
var nf2U: vec3f = normalize(cross(vec3f(0.0, 0.0, 1.0), nf2Center));
var nf2V: vec3f = normalize(cross(nf2Center, nf2U));
var nf2: f32 = softboxMask(d, nf2Center, nf2U, nf2V, vec2f(0.32, 0.35), (0.12 + blur));
var negFill: f32 = (clamp(max(nf1, (nf2 * 0.85)), 0.0, 1.0) * ((1.0 - (0.55 * rough))));
col = mix(col, select(vec3f(0.028, 0.031, 0.038), vec3f(0.032), neutral), (negFill * 0.82));
return max(col, vec3f(0.025));
}
fn D_GGX(NdotH_in: f32, rough_in: f32) -> f32 {
    var NdotH: f32 = NdotH_in;
    var rough: f32 = rough_in;
var a: f32 = max((rough * rough), 0.002);
var a2: f32 = (a * a);
var d: f32 = ((((NdotH * NdotH)) * ((a2 - 1.0))) + 1.0);
return (a2 / ((((PI * d) * d) + 1e-6)));
}
fn G_Smith(NdotV_in: f32, NdotL_in: f32, rough_in: f32) -> f32 {
    var NdotV: f32 = NdotV_in;
    var NdotL: f32 = NdotL_in;
    var rough: f32 = rough_in;
var k: f32 = ((rough + 1.0));
k = (((k * k)) * 0.125);
var gv: f32 = (NdotV / (((NdotV * ((1.0 - k))) + k)));
var gl: f32 = (NdotL / (((NdotL * ((1.0 - k))) + k)));
return (gv * gl);
}
fn F_Schlick(cosTheta_in: f32, F0_in: vec3f) -> vec3f {
    var cosTheta: f32 = cosTheta_in;
    var F0: vec3f = F0_in;
return (F0 + (((vec3f(1.0) - F0)) * vec3f(pow(clamp((1.0 - cosTheta), 0.0, 1.0), 5.0))));
}
fn evalDirectLight(N_in: vec3f, V_in: vec3f, L_in: vec3f, lightCol_in: vec3f, albedo_in: vec3f, metallic_in: f32, rough_in: f32, F0_in: vec3f) -> vec3f {
    var N: vec3f = N_in;
    var V: vec3f = V_in;
    var L: vec3f = L_in;
    var lightCol: vec3f = lightCol_in;
    var albedo: vec3f = albedo_in;
    var metallic: f32 = metallic_in;
    var rough: f32 = rough_in;
    var F0: vec3f = F0_in;
var NdotL: f32 = max(dot(N, L), 0.0);
if ((NdotL <= 0.0)) {
return vec3f(0.0);
}
var H: vec3f = normalize((V + L));
var NdotV: f32 = max(dot(N, V), 0.001);
var NdotH: f32 = max(dot(N, H), 0.0);
var HdotV: f32 = max(dot(H, V), 0.0);
var D: f32 = D_GGX(NdotH, rough);
var G: f32 = G_Smith(NdotV, NdotL, rough);
var F: vec3f = F_Schlick(HdotV, F0);
var spec: vec3f = (((vec3f((D * G)) * F)) / vec3f(((((4.0 * NdotV) * NdotL) + 0.001))));
var kD: vec3f = (((vec3f(1.0) - F)) * vec3f(((1.0 - metallic))));
return ((((((kD * albedo) / vec3f(PI)) + spec)) * lightCol) * vec3f(NdotL));
}
fn shadeSiliconWafer(q_in: vec3f, Nworld_in: vec3f, V_in: vec3f, polyBlend_in: f32, albedo: ptr<function, vec3f>, metallic: ptr<function, f32>, rough: ptr<function, f32>, F0: ptr<function, vec3f>, Nout: ptr<function, vec3f>) {
    var q: vec3f = q_in;
    var Nworld: vec3f = Nworld_in;
    var V: vec3f = V_in;
    var polyBlend: f32 = polyBlend_in;
var T: vec3f = vec3f(1.0, 0.0, 0.0);
var B: vec3f = tileDirToWorld(vec3f(0.0, 0.0, 1.0));
var uv: vec2f = q.xz;
var vor: vec4f = voronoiCrystal(((uv * vec2f(4.35)) + vec2f(1.7, (-0.9))));
var cellId: vec2f = vor.xy;
var edgeDist: f32 = vor.z;
var cellHash: f32 = vor.w;
var cellRand: vec2f = hash22((cellId + vec2f(11.3, 27.9)));
var twinAngle: f32 = (cellRand.x * PI);
var twinDir: vec2f = vec2f(cos(twinAngle), sin(twinAngle));
var twinCoord: f32 = (dot(uv, twinDir) * ((9.0 + (8.0 * cellRand.y))));
var twinBand: f32 = smoothstep(0.42, 0.58, ((sin((twinCoord + (cellHash * 6.2831))) * 0.5) + 0.5));
var hasTwins: f32 = step(0.52, hash12((cellId + vec2f(43.1, 7.3))));
var twinState: f32 = (twinBand * hasTwins);
var grainTilt2D: vec2f = ((((cellRand * vec2f(2.0)) - vec2f(1.0))) * vec2f(0.24));
grainTilt2D = grainTilt2D + ((vec2f((((twinState - 0.5)) * 0.11)) * vec2f((-twinDir.y), twinDir.x)));
var fwEdge: f32 = max(fwidth(edgeDist), 0.002);
var grainBoundary: f32 = (1.0 - smoothstep(0.006, (0.006 + (fwEdge * 1.6)), edgeDist));
var pyrAngle: f32 = mix(0.0, (cellRand.y * 1.5707), polyBlend);
var ca: f32 = cos(pyrAngle);
var sa: f32 = sin(pyrAngle);
var puv: vec2f = (mat2x2f(ca, (-sa), sa, ca) * uv);
var pyrFreq: f32 = 210.0;
var pf: vec2f = (fract((puv * vec2f(pyrFreq))) - vec2f(0.5));
var fwPyr: f32 = length(fwidth((puv * vec2f(pyrFreq))));
var pyrFade: f32 = (1.0 - smoothstep(0.18, 0.85, fwPyr));
var pyrGrad: vec2f = select(vec2f(0.0, sign(pf.y)), vec2f(sign(pf.x), 0.0), ((abs(pf.x) > abs(pf.y))));
var pyrTilt: vec2f = (mat2x2f(ca, sa, (-sa), ca) * (((pyrGrad * vec2f(0.14)) * vec2f(pyrFade))));
var rWafer: f32 = length(uv);
var czRing: f32 = ((sin((rWafer * 38.0)) * 0.5) + 0.5);
var siTilt: vec2f = (pyrTilt + (grainTilt2D * vec2f(polyBlend)));
var Nsi: vec3f = normalize(((Nworld + (T * vec3f(siTilt.x))) + (B * vec3f(siTilt.y))));
var NdotV_si: f32 = max(dot(Nsi, V), 0.001);
var grazing: f32 = pow((1.0 - NdotV_si), 2.4);
var monoDeep: vec3f = vec3f(0.006, 0.020, 0.095);
var monoMid: vec3f = vec3f(0.011, 0.038, 0.155);
var monoGraze: vec3f = vec3f(0.022, 0.068, 0.225);
var siAlbedo: vec3f = mix(monoDeep, monoMid, (0.35 + (0.14 * czRing)));
siAlbedo = mix(siAlbedo, monoGraze, (grazing * 0.50));
var polyColA: vec3f = vec3f(0.005, 0.016, 0.075);
var polyColB: vec3f = vec3f(0.012, 0.048, 0.195);
var polyColC: vec3f = vec3f(0.024, 0.088, 0.260);
var polyColD: vec3f = vec3f(0.018, 0.028, 0.145);
var grainCol: vec3f = mix(mix(polyColA, polyColB, smoothstep(0.0, 0.55, cellHash)), mix(polyColC, polyColD, smoothstep(0.45, 1.0, cellHash)), cellRand.x);
grainCol = mix(grainCol, ((grainCol * vec3f(1.42)) + vec3f(0.005, 0.015, 0.042)), (twinState * 0.55));
grainCol = grainCol * (((1.0 - (0.42 * grainBoundary))));
siAlbedo = mix(siAlbedo, grainCol, polyBlend);
var siF0: vec3f = mix(vec3f(0.030, 0.058, 0.160), vec3f(0.048, 0.112, 0.260), (polyBlend * ((0.35 + (0.65 * cellRand.y)))));
var siRough: f32 = mix(0.18, 0.27, (1.0 - pyrFade));
siRough = mix(siRough, mix(0.14, 0.29, cellRand.x), (polyBlend * 0.65));
var dWaferInner: f32 = sdPseudoSquare2D(uv, 0.722, 1.215);
var insideGrid: f32 = (1.0 - smoothstep((-0.004), 0.004, dWaferInner));
var fingerPitch: f32 = 0.0245;
var fCoord: f32 = (uv.y / fingerPitch);
var fFrac: f32 = abs((fract((fCoord + 0.5)) - 0.5));
var fwF: f32 = max(fwidth(fCoord), 0.002);
var fingerHalfW: f32 = 0.068;
var aaWidth: f32 = max((fwF * 0.85), 0.015);
var fingerMask: f32 = (((1.0 - smoothstep((fingerHalfW - aaWidth), (fingerHalfW + aaWidth), fFrac))) * insideGrid);
var subpixelFade: f32 = clamp((0.85 / max((fwF * 2.2), 0.85)), 0.22, 1.0);
fingerMask = fingerMask * (subpixelFade);
var edgeTraceDist: f32 = abs((dWaferInner + 0.005));
var fwTrace: f32 = max(fwidth(dWaferInner), 0.0006);
var edgeTrace: f32 = (1.0 - smoothstep(0.0022, (0.0022 + (fwTrace * 1.4)), edgeTraceDist));
var silverMask: f32 = clamp(max(fingerMask, (edgeTrace * 0.92)), 0.0, 1.0);
var fSigned: f32 = (fract((fCoord + 0.5)) - 0.5);
var fingerSlope: f32 = clamp((fSigned / max(fingerHalfW, 0.02)), (-1.0), 1.0);
var slopeMask: f32 = ((smoothstep((fingerHalfW + (aaWidth * 1.5)), (fingerHalfW * 0.35), abs(fSigned)) * insideGrid) * subpixelFade);
var Nsilver: vec3f = normalize((Nworld + (B * vec3f((((fingerSlope * 0.30) * slopeMask))))));
var agGrain: f32 = valueNoise((uv * vec2f(160.0)));
var agAlbedo: vec3f = (vec3f(0.86, 0.87, 0.89) * vec3f(((0.94 + (0.10 * agGrain)))));
var agRough: f32 = (0.24 + (0.07 * agGrain));
var agF0: vec3f = agAlbedo;
*albedo = mix(siAlbedo, agAlbedo, silverMask);
*metallic = mix(0.08, 0.96, silverMask);
*rough = mix(siRough, agRough, silverMask);
*F0 = mix(siF0, agF0, silverMask);
*Nout = normalize(mix(Nsi, Nsilver, silverMask));
}
fn shadeBench(p_in: vec3f, V_in: vec3f, rig_in: LightRig, lightMode_in: i32) -> vec3f {
    var p: vec3f = p_in;
    var V: vec3f = V_in;
    var rig: LightRig = rig_in;
    var lightMode: i32 = lightMode_in;
var N: vec3f = vec3f(0.0, 1.0, 0.0);
var neutral: bool = ((lightMode == 1));
var micro: f32 = fbm2((p.xz * vec2f(7.5)));
var fine: f32 = valueNoise((p.xz * vec2f(42.0)));
var radial: f32 = smoothstep(0.2, 4.8, length(p.xz));
var baseCol: vec3f = select(mix(vec3f(0.215, 0.220, 0.232), vec3f(0.130, 0.136, 0.150), radial), mix(vec3f(0.225), vec3f(0.145), radial), neutral);
baseCol = baseCol * ((((0.94 + (0.08 * micro)) + (0.03 * fine))));
var rough: f32 = clamp((0.46 + (0.10 * micro)), 0.32, 0.72);
var F0: vec3f = vec3f(0.04);
var shKey: f32 = softShadow((p + (N * vec3f(0.014))), rig.keyDir, 5.5, 11.0);
var shFill: f32 = softShadow((p + (N * vec3f(0.014))), rig.fillDir, 5.5, 6.0);
var shRim: f32 = softShadow((p + (N * vec3f(0.014))), rig.rimDir, 5.5, 9.0);
var ao: f32 = calcAO(p, N);
var col: vec3f = vec3f(0.0);
col = col + ((evalDirectLight(N, V, rig.keyDir, rig.keyCol, baseCol, 0.0, rough, F0) * vec3f(shKey)));
col = col + ((evalDirectLight(N, V, rig.fillDir, rig.fillCol, baseCol, 0.0, rough, F0) * vec3f(mix(0.35, 1.0, shFill))));
col = col + ((evalDirectLight(N, V, rig.rimDir, rig.rimCol, baseCol, 0.0, rough, F0) * vec3f(mix(0.25, 1.0, shRim))));
var R: vec3f = reflect((-V), N);
var envDiff: vec3f = (sampleStudioEnv(N, 0.92, lightMode) * vec3f(rig.envScale));
var envSpec: vec3f = (sampleStudioEnv(R, rough, lightMode) * vec3f(rig.envScale));
var F: vec3f = F_Schlick(max(dot(N, V), 0.0), F0);
col = col + ((((baseCol * envDiff) * vec3f(0.65)) * vec3f(ao)));
col = col + (((envSpec * F) * vec3f((((0.45 * ao) * mix(0.30, 1.0, shKey))))));
var fog: f32 = smoothstep(3.8, 12.5, length(p.xz));
var bgCol: vec3f = (sampleStudioEnv(normalize(vec3f((-V.x), max((-V.y), 0.06), (-V.z))), 0.75, lightMode) * vec3f(rig.envScale));
return mix(col, bgCol, fog);
}
fn shadeHero(p_in: vec3f, N_in: vec3f, V_in: vec3f, matId_in: i32, rig_in: LightRig, lightMode_in: i32) -> vec3f {
    var p: vec3f = p_in;
    var N: vec3f = N_in;
    var V: vec3f = V_in;
    var matId: i32 = matId_in;
    var rig: LightRig = rig_in;
    var lightMode: i32 = lightMode_in;
var q: vec3f = worldToTile(p);
var T: vec3f = vec3f(1.0, 0.0, 0.0);
var B: vec3f = tileDirToWorld(vec3f(0.0, 0.0, 1.0));
var albedo: vec3f = vec3f(0.5);
var metallic: f32 = 0.0;
var rough: f32 = 0.35;
var F0: vec3f = vec3f(0.04);
var Nshade: vec3f = N;
var polyBlend: f32 = clamp(uOpen, 0.0, 1.0);
if ((matId == MAT_SILICON)) {
var topMask: f32 = smoothstep(0.45, 0.85, dot(N, tileDirToWorld(vec3f(0.0, 1.0, 0.0))));
var wAlb: vec3f;
var wF0: vec3f;
var wN: vec3f;
var wMet: f32;
var wRough: f32;
shadeSiliconWafer(q, N, V, polyBlend, &wAlb, &wMet, &wRough, &wF0, &wN);
albedo = mix(vec3f(0.025, 0.045, 0.115), wAlb, topMask);
metallic = mix(0.12, wMet, topMask);
rough = mix(0.28, wRough, topMask);
F0 = mix(vec3f(0.08, 0.12, 0.22), wF0, topMask);
Nshade = normalize(mix(N, wN, topMask));
}
else {
if ((matId == MAT_BUSBAR)) {
var padRipple: f32 = ((sin((((q.z / 0.0245) * 2.0) * PI)) * 0.5) + 0.5);
var fluxNoise: f32 = fbm2(vec2f((q.x * 90.0), (q.z * 28.0)));
var brushed: f32 = valueNoise(vec2f((q.x * 240.0), (q.z * 14.0)));
var zGrad: f32 = (cos((((q.z / 0.0245) * 2.0) * PI)) * 0.035);
var xGrad: f32 = (((fluxNoise - 0.5)) * 0.045);
Nshade = normalize(((N + (T * vec3f(xGrad))) + (B * vec3f(zGrad))));
albedo = (vec3f(0.84, 0.83, 0.81) * vec3f(((0.93 + (0.09 * brushed)))));
metallic = 0.98;
rough = clamp(((0.13 + (0.08 * fluxNoise)) + (0.03 * padRipple)), 0.09, 0.28);
F0 = albedo;
}
else {
if ((matId == MAT_FRAME)) {
var brushAxis: f32 = select(q.x, q.z, ((abs(q.x) > abs(q.z))));
var brushPerp: f32 = select(q.z, q.x, ((abs(q.x) > abs(q.z))));
var brush: f32 = valueNoise(vec2f((brushAxis * 18.0), (brushPerp * 190.0)));
var bead: f32 = fbm2(((q.xz * vec2f(55.0)) + vec2f((q.y * 55.0))));
var miterDist: f32 = abs((abs(q.x) - abs(q.z)));
var onBezel: f32 = step(0.755, max(abs(q.x), abs(q.z)));
var fwMiter: f32 = max(fwidth(miterDist), 0.001);
var miterSeam: f32 = (((1.0 - smoothstep(0.002, (0.002 + (fwMiter * 1.4)), miterDist))) * onBezel);
albedo = ((vec3f(0.56, 0.58, 0.61) * vec3f(((0.92 + (0.10 * brush))))) * vec3f(((1.0 - (0.45 * miterSeam)))));
metallic = 0.92;
rough = clamp(((0.24 + (0.09 * bead)) - (0.04 * brush)), 0.16, 0.42);
F0 = albedo;
}
else {
if ((matId == MAT_BACKSHEET)) {
var weave: f32 = fbm2((q.xz * vec2f(48.0)));
albedo = (vec3f(0.82, 0.83, 0.84) * vec3f(((0.96 + (0.06 * weave)))));
metallic = 0.0;
rough = (0.48 + (0.08 * weave));
F0 = vec3f(0.04);
}
else {
var bead: f32 = fbm2(((p.xz * vec2f(40.0)) + vec2f((p.y * 40.0))));
albedo = (vec3f(0.18, 0.19, 0.21) * vec3f(((0.92 + (0.10 * bead)))));
metallic = 0.85;
rough = (0.36 + (0.08 * bead));
F0 = albedo;
}
}
}
}
var shKey: f32 = softShadow((p + (N * vec3f(0.014))), rig.keyDir, 4.5, 14.0);
var shFill: f32 = softShadow((p + (N * vec3f(0.014))), rig.fillDir, 4.5, 8.0);
var shRim: f32 = softShadow((p + (N * vec3f(0.014))), rig.rimDir, 4.5, 10.0);
var ao: f32 = calcAO(p, N);
var col: vec3f = vec3f(0.0);
col = col + ((evalDirectLight(Nshade, V, rig.keyDir, rig.keyCol, albedo, metallic, rough, F0) * vec3f(shKey)));
col = col + ((evalDirectLight(Nshade, V, rig.fillDir, rig.fillCol, albedo, metallic, rough, F0) * vec3f(mix(0.35, 1.0, shFill))));
col = col + ((evalDirectLight(Nshade, V, rig.rimDir, rig.rimCol, albedo, metallic, rough, F0) * vec3f(mix(0.25, 1.0, shRim))));
var R: vec3f = reflect((-V), Nshade);
var NdotV: f32 = max(dot(Nshade, V), 0.001);
var F_env: vec3f = F_Schlick(NdotV, F0);
var kD_env: vec3f = (((vec3f(1.0) - F_env)) * vec3f(((1.0 - metallic))));
var envDiff: vec3f = (sampleStudioEnv(Nshade, 0.92, lightMode) * vec3f(rig.envScale));
var envSpec: vec3f = (sampleStudioEnv(R, rough, lightMode) * vec3f(rig.envScale));
col = col + (((((kD_env * albedo) * envDiff) * vec3f(0.52)) * vec3f(ao)));
col = col + ((((envSpec * F_env) * vec3f(mix(0.55, 0.96, metallic))) * vec3f(ao)));
var downMask: f32 = clamp((((-Nshade.y) * 0.5) + 0.5), 0.0, 1.0);
var bounceCol: vec3f = select(vec3f(0.10, 0.11, 0.13), vec3f(0.11), ((lightMode == 1)));
col = col + ((((((albedo * vec3f(((1.0 - (metallic * 0.5))))) * bounceCol) * vec3f(downMask)) * vec3f(0.25)) * vec3f(ao)));
return col;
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
var focal: f32;
if ((uCamMode == 1)) {
ro = vec3f(0.76, 1.35, 0.96);
ta = vec3f(0.36, 0.48, (-0.20));
focal = 1.90;
}
else {
ro = vec3f(0.85, 2.20, 3.45);
ta = vec3f(0.00, 0.30, 0.06);
focal = 1.80;
}
var cw: vec3f = normalize((ta - ro));
var cu: vec3f = normalize(cross(cw, vec3f(0.0, 1.0, 0.0)));
var cv: vec3f = cross(cu, cw);
var rd: vec3f = normalize((((vec3f(uv.x) * cu) + (vec3f(uv.y) * cv)) + (vec3f(focal) * cw)));
var rig: LightRig = getLightRig(uLightMode);
var t: f32 = 0.0;
var tMax: f32 = 18.0;
var hit: bool = false;
for (var i: i32 = 0; (i < 128); i = i + 1) {
var p: vec3f = (ro + (rd * vec3f(t)));
var d: f32 = mapScene(p);
if ((d < 0.0005)) {
hit = true;
break;
}
t = t + ((d * 0.92));
if ((t > tMax)) {
break;
}
}
var col: vec3f;
if (hit) {
var p: vec3f = (ro + (rd * vec3f(t)));
var matId: i32;
var dHero: f32 = mapHeroMat(p, &matId);
var isBench: bool = ((p.y <= (dHero + 0.001)));
if (isBench) {
col = shadeBench(p, (-rd), rig, uLightMode);
}
else {
var N: vec3f = calcNormal(p);
col = shadeHero(p, N, (-rd), matId, rig, uLightMode);
}
}
else {
col = (sampleStudioEnv(rd, 0.65, uLightMode) * vec3f(rig.envScale));
}
if ((uLightMode == 1)) {
col = vec3f(dot(col, vec3f(0.2126, 0.7152, 0.0722)));
}
col = col * (0.92);
col = acesToneMap(col);
var vig: f32 = (1.0 - (0.14 * dot(uv, uv)));
col = col * (clamp(vig, 0.80, 1.0));
col = mix(vec3f(0.005), vec3f(0.880), col);
col = pow(max(col, vec3f(0.0)), vec3f((1.0 / 2.2)));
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
