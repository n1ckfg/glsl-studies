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
const MAT_BENCH: i32 = 0;
const MAT_PVC: i32 = 1;
const MAT_BRAID: i32 = 2;
const MAT_PTFE: i32 = 3;
const MAT_CORE: i32 = 4;
const R_ARC: f32 = 6.80;
const Y_CENTER: f32 = 0.360;
const R_PVC: f32 = 0.360;
const R_PVC_BORE: f32 = 0.244;
const R_PTFE: f32 = 0.185;
const R_CORE: f32 = 0.068;
const S_PVC_START: f32 = (-2.45);
const S_PVC_END: f32 = (-0.76);
const S_PTFE_END: f32 = 1.20;
const S_CORE_END: f32 = 1.88;
fn hash12(p_in: vec2f) -> f32 {
    var p: vec2f = p_in;
var p3: vec3f = fract((vec3f(p.xyx) * vec3f(0.1031)));
p3 = p3 + (dot(p3, (p3.yzx + vec3f(33.33))));
return fract((((p3.x + p3.y)) * p3.z));
}
fn vnoise(p_in: vec2f) -> f32 {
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
fn fbm(p_in: vec2f) -> f32 {
    var p: vec2f = p_in;
var v: f32 = 0.0;
var a: f32 = 0.5;
var rot: mat2x2f = mat2x2f(0.80, (-0.60), 0.60, 0.80);
for (var i: i32 = 0; (i < 4); i = i + 1) {
v = v + ((a * vnoise(p)));
p = (((rot * p) * vec2f(2.04)) + vec2f(11.3, 7.1));
a = a * (0.5);
}
return v;
}
struct CableCoord {
    s: f32,
    r: f32,
    theta: f32,
    T: vec3f,
    Nrad: vec3f,
    Bup: vec3f,
};
fn getCableCoord(p_in: vec3f) -> CableCoord {
    var p: vec3f = p_in;
var c: CableCoord;
var q: vec2f = vec2f(p.x, (p.z + R_ARC));
var rho: f32 = length(q);
var phi: f32 = atan2(q.x, q.y);
c.s = (phi * R_ARC);
var u: f32 = (rho - R_ARC);
var v: f32 = (p.y - Y_CENTER);
c.r = length(vec2f(u, v));
c.theta = atan2(v, u);
var sp: f32 = sin(phi);
var cp: f32 = cos(phi);
c.T = vec3f(cp, 0.0, (-sp));
c.Nrad = vec3f(sp, 0.0, cp);
c.Bup = vec3f(0.0, 1.0, 0.0);
return c;
}
struct BraidInfo {
    dist: f32,
    perp: f32,
    along: f32,
    family: f32,
    alpha: f32,
    rNom: f32,
    wave: f32,
};
fn getBraidEnd() -> f32 {
var op: f32 = clamp(uOpen, 0.0, 1.0);
return mix(0.64, 0.38, op);
}
fn evalBraid(c_in: CableCoord) -> BraidInfo {
    var c: CableCoord = c_in;
var b: BraidInfo;
var op: f32 = clamp(uOpen, 0.0, 1.0);
var sStart: f32 = (S_PVC_END - 0.045);
var sEnd: f32 = getBraidEnd();
var tExp: f32 = clamp((((c.s - S_PVC_END)) / max((sEnd - S_PVC_END), 0.05)), 0.0, 1.0);
var bulge: f32 = pow(sin((clamp(tExp, 0.0, 1.0) * PI)), 0.72);
var endTaper: f32 = (smoothstep(0.78, 1.0, tExp) * mix((-0.014), 0.012, op));
var jacketTuck: f32 = smoothstep((S_PVC_END + 0.04), (S_PVC_END - 0.03), c.s);
var rNom: f32 = ((0.226 + ((op * 0.102) * bulge)) + endTaper);
rNom = mix(rNom, 0.232, jacketTuck);
b.rNom = rNom;
var alphaBase: f32 = mix(0.49, 0.80, op);
var alpha: f32 = mix(0.49, alphaBase, (smoothstep(0.0, 0.18, tExp) * ((0.35 + (0.65 * bulge)))));
b.alpha = alpha;
var twistRate: f32 = (tan(alphaBase) / max((0.226 + (op * 0.095)), 0.18));
var dAxial: f32 = max((sStart - c.s), (c.s - sEnd));
var dShell: f32 = (abs((c.r - rNom)) - 0.028);
var dBound: f32 = max(dAxial, dShell);
if ((dBound > 0.085)) {
b.dist = dBound;
b.perp = 0.0;
b.along = 0.0;
b.family = 1.0;
b.wave = 0.0;
return b;
}
let N: f32 = 10.0;
var sLocal: f32 = (c.s - S_PVC_END);
var nTheta: f32 = (c.theta * ((N / TAU)));
var nS: f32 = (sLocal * (((N * twistRate) / TAU)));
var uA: f32 = (nTheta + nS);
var uB: f32 = (nTheta - nS);
var kA: f32 = floor((uA + 0.5));
var kB: f32 = floor((uB + 0.5));
var gradLen: f32 = (((N / TAU)) * sqrt(((twistRate * twistRate) + (1.0 / ((rNom * rNom))))));
var perpA: f32 = (((uA - kA)) / gradLen);
var perpB: f32 = (((uB - kB)) / gradLen);
var amp: f32 = 0.0105;
var waveA: f32 = sin(((((kA + uB)) * ((PI * 0.5))) + (PI * 0.25)));
var waveB: f32 = (-sin(((((uA + kB)) * ((PI * 0.5))) + (PI * 0.25))));
var halfW: f32 = 0.0365;
var halfT: f32 = 0.0082;
var wireScallopA: f32 = (0.0014 * cos(((clamp((perpA / halfW), (-1.0), 1.0) * 6.0) * PI)));
var wireScallopB: f32 = (0.0014 * cos(((clamp((perpB / halfW), (-1.0), 1.0) * 6.0) * PI)));
var rA: f32 = (rNom + (amp * waveA));
var rB: f32 = (rNom + (amp * waveB));
var qA: vec2f = vec2f(max((abs(perpA) - halfW), 0.0), (((c.r - rA)) * 1.15));
var qB: vec2f = vec2f(max((abs(perpB) - halfW), 0.0), (((c.r - rB)) * 1.15));
var dA: f32 = (length(qA) - ((halfT + wireScallopA)));
var dB: f32 = (length(qB) - ((halfT + wireScallopB)));
var capR: f32 = 0.006;
var dAEnd: f32 = (length(vec2f(max((dA + capR), 0.0), max((dAxial + capR), 0.0))) - capR);
var dBEnd: f32 = (length(vec2f(max((dB + capR), 0.0), max((dAxial + capR), 0.0))) - capR);
dA = max(dA, dAxial);
dB = max(dB, dAxial);
if (((dA > (-capR)) && (dAxial > (-capR)))) {
dA = dAEnd;
}
if (((dB > (-capR)) && (dAxial > (-capR)))) {
dB = dBEnd;
}
if ((dA < dB)) {
b.dist = (dA * 0.72);
b.perp = perpA;
b.along = uB;
b.family = 1.0;
b.wave = waveA;
}
else {
b.dist = (dB * 0.72);
b.perp = perpB;
b.along = uA;
b.family = (-1.0);
b.wave = waveB;
}
return b;
}
fn sdHollowTube(r_in: f32, s_in: f32, rIn_in: f32, rOut_in: f32, s0_in: f32, s1_in: f32, bevel_in: f32) -> f32 {
    var r: f32 = r_in;
    var s: f32 = s_in;
    var rIn: f32 = rIn_in;
    var rOut: f32 = rOut_in;
    var s0: f32 = s0_in;
    var s1: f32 = s1_in;
    var bevel: f32 = bevel_in;
var rMid: f32 = (0.5 * ((rIn + rOut)));
var rHalf: f32 = (0.5 * ((rOut - rIn)));
var sMid: f32 = (0.5 * ((s0 + s1)));
var sHalf: f32 = (0.5 * ((s1 - s0)));
var q: vec2f = (abs(vec2f((r - rMid), (s - sMid))) - vec2f((rHalf - bevel), (sHalf - bevel)));
return ((length(max(q, vec2f(0.0))) + min(max(q.x, q.y), 0.0)) - bevel);
}
fn sdSolidCyl(r_in: f32, s_in: f32, rad_in: f32, s0_in: f32, s1_in: f32, bevel_in: f32) -> f32 {
    var r: f32 = r_in;
    var s: f32 = s_in;
    var rad: f32 = rad_in;
    var s0: f32 = s0_in;
    var s1: f32 = s1_in;
    var bevel: f32 = bevel_in;
var sMid: f32 = (0.5 * ((s0 + s1)));
var sHalf: f32 = (0.5 * ((s1 - s0)));
var q: vec2f = vec2f((r - ((rad - bevel))), (abs((s - sMid)) - ((sHalf - bevel))));
return ((length(max(q, vec2f(0.0))) + min(max(q.x, q.y), 0.0)) - bevel);
}
fn mapHeroMat(p_in: vec3f, matId: ptr<function, i32>, cc: ptr<function, CableCoord>, bi: ptr<function, BraidInfo>) -> f32 {
    var p: vec3f = p_in;
*cc = getCableCoord(p);
var dPvc: f32 = sdHollowTube((*cc).r, (*cc).s, R_PVC_BORE, R_PVC, S_PVC_START, S_PVC_END, 0.009);
*bi = evalBraid((*cc));
var dBraid: f32 = (*bi).dist;
var dPtfe: f32 = sdHollowTube((*cc).r, (*cc).s, (R_CORE - 0.002), R_PTFE, (S_PVC_END - 0.05), S_PTFE_END, 0.006);
var dCore: f32 = sdSolidCyl((*cc).r, (*cc).s, R_CORE, (S_PTFE_END - 0.06), S_CORE_END, 0.006);
var d: f32 = dPvc;
*matId = MAT_PVC;
if ((dBraid < d)) {
d = dBraid;
*matId = MAT_BRAID;
}
if ((dPtfe < d)) {
d = dPtfe;
*matId = MAT_PTFE;
}
if ((dCore < d)) {
d = dCore;
*matId = MAT_CORE;
}
return d;
}
fn mapHero(p_in: vec3f) -> f32 {
    var p: vec3f = p_in;
var m: i32;
var cc: CableCoord;
var bi: BraidInfo;
return mapHeroMat(p, &m, &cc, &bi);
}
fn calcNormal(p_in: vec3f) -> vec3f {
    var p: vec3f = p_in;
let k: vec2f = vec2f(1.0, (-1.0));
let h: f32 = 0.00055;
return normalize(((((k.xyy * vec3f(mapHero((p + (k.xyy * vec3f(h)))))) + (k.yyx * vec3f(mapHero((p + (k.yyx * vec3f(h))))))) + (k.yxy * vec3f(mapHero((p + (k.yxy * vec3f(h))))))) + (k.xxx * vec3f(mapHero((p + (k.xxx * vec3f(h))))))));
}
fn softShadow(ro_in: vec3f, rd_in: vec3f, tMax_in: f32, k_in: f32) -> f32 {
    var ro: vec3f = ro_in;
    var rd: vec3f = rd_in;
    var tMax: f32 = tMax_in;
    var k: f32 = k_in;
var res: f32 = 1.0;
var t: f32 = 0.025;
for (var i: i32 = 0; (i < 48); i = i + 1) {
var h: f32 = mapHero((ro + (rd * vec3f(t))));
if ((h < 0.0008)) {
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
for (var i: i32 = 0; (i < 5); i = i + 1) {
var h: f32 = (0.018 + (0.055 * f32(i)));
var d: f32 = min(mapHero((p + (n * vec3f(h)))), (p.y + (n.y * h)));
occ = occ + ((((h - d)) * sca));
sca = sca * (0.72);
}
return clamp((1.0 - (2.3 * occ)), 0.08, 1.0);
}
fn evalStudioEnv(rd_in: vec3f, rough_in: f32) -> vec3f {
    var rd: vec3f = rd_in;
    var rough: f32 = rough_in;
var d: vec3f = normalize(rd);
var up: f32 = clamp(((d.y * 0.5) + 0.5), 0.0, 1.0);
var skyLow: vec3f = vec3f(0.11, 0.115, 0.125);
var skyMid: vec3f = vec3f(0.20, 0.215, 0.235);
var skyHigh: vec3f = vec3f(0.30, 0.320, 0.355);
if ((uLightMode == 1)) {
skyLow = vec3f(0.12);
skyMid = vec3f(0.22);
skyHigh = vec3f(0.33);
}
else {
if ((uLightMode == 2)) {
skyLow = vec3f(0.06, 0.065, 0.075);
skyMid = vec3f(0.11, 0.12, 0.135);
skyHigh = vec3f(0.16, 0.17, 0.19);
}
else {
if ((uLightMode == 3)) {
skyLow = vec3f(0.07, 0.075, 0.085);
skyMid = vec3f(0.14, 0.145, 0.16);
skyHigh = vec3f(0.22, 0.23, 0.25);
}
}
}
var col: vec3f = mix(skyLow, skyMid, smoothstep(0.0, 0.55, up));
col = mix(col, skyHigh, smoothstep(0.50, 1.0, up));
var gnd: f32 = smoothstep(0.05, (-0.25), d.y);
col = mix(col, vec3f(0.055, 0.058, 0.064), (gnd * 0.85));
var blur: f32 = mix(0.03, 0.28, (rough * rough));
var sbTop: f32 = (smoothstep((0.76 - blur), (0.90 + blur), d.y) * smoothstep((0.55 + blur), (0.18 - blur), abs(d.z)));
var topTint: vec3f = select(vec3f(0.98, 0.99, 1.03), vec3f(1.0), ((uLightMode == 1)));
var topInt: f32 = select((select(1.75, 0.95, (uLightMode == 3))), 0.85, ((uLightMode == 2)));
col = col + (((topTint * vec3f(sbTop)) * vec3f(topInt)));
var keyDir: vec3f = normalize(vec3f((-0.55), 0.62, 0.56));
var keyTint: vec3f = vec3f(1.04, 0.99, 0.93);
var keyInt: f32 = 2.1;
if ((uLightMode == 1)) {
keyTint = vec3f(1.0);
keyInt = 1.9;
}
else {
if ((uLightMode == 2)) {
keyDir = normalize(vec3f((-0.88), 0.24, 0.41));
keyTint = vec3f(1.06, 0.98, 0.90);
keyInt = 2.6;
}
else {
if ((uLightMode == 3)) {
keyDir = normalize(vec3f(0.15, 0.42, (-0.89)));
keyTint = vec3f(1.05, 1.00, 0.94);
keyInt = 3.0;
}
}
}
var sbKey: f32 = smoothstep((0.84 - blur), (0.95 + (blur * 0.5)), dot(d, keyDir));
col = col + (((keyTint * vec3f(sbKey)) * vec3f(keyInt)));
var rimDir: vec3f = normalize(vec3f(0.70, 0.44, (-0.56)));
var rimTint: vec3f = select(vec3f(0.86, 0.93, 1.05), vec3f(1.0), ((uLightMode == 1)));
var rimInt: f32 = select(1.15, 1.85, ((uLightMode == 3)));
var sbRim: f32 = smoothstep((0.80 - blur), (0.93 + (blur * 0.5)), dot(d, rimDir));
col = col + (((rimTint * vec3f(sbRim)) * vec3f(rimInt)));
var flag1: f32 = smoothstep((0.86 - blur), 0.96, dot(d, normalize(vec3f(0.55, 0.16, 0.82))));
var flag2: f32 = smoothstep((0.85 - blur), 0.96, dot(d, normalize(vec3f((-0.78), 0.12, (-0.61)))));
col = col * ((((1.0 - (0.72 * flag1))) * ((1.0 - (0.65 * flag2)))));
return col;
}
fn fresnelSchlick(cosTheta_in: f32, F0_in: vec3f) -> vec3f {
    var cosTheta: f32 = cosTheta_in;
    var F0: vec3f = F0_in;
return (F0 + (((vec3f(1.0) - F0)) * vec3f(pow(clamp((1.0 - cosTheta), 0.0, 1.0), 5.0))));
}
fn fresnelSchlickRough(cosTheta_in: f32, F0_in: vec3f, rough_in: f32) -> vec3f {
    var cosTheta: f32 = cosTheta_in;
    var F0: vec3f = F0_in;
    var rough: f32 = rough_in;
return (F0 + (((max(vec3f((1.0 - rough)), F0) - F0)) * vec3f(pow(clamp((1.0 - cosTheta), 0.0, 1.0), 5.0))));
}
fn D_GGX(NoH_in: f32, a_in: f32) -> f32 {
    var NoH: f32 = NoH_in;
    var a: f32 = a_in;
var a2: f32 = (a * a);
var d: f32 = ((((NoH * NoH)) * ((a2 - 1.0))) + 1.0);
return (a2 / ((((PI * d) * d) + 1e-5)));
}
fn G_Smith(NoV_in: f32, NoL_in: f32, rough_in: f32) -> f32 {
    var NoV: f32 = NoV_in;
    var NoL: f32 = NoL_in;
    var rough: f32 = rough_in;
var r: f32 = (rough + 1.0);
var k: f32 = (((r * r)) * 0.125);
var gv: f32 = (NoV / (((NoV * ((1.0 - k))) + k)));
var gl: f32 = (NoL / (((NoL * ((1.0 - k))) + k)));
return (gv * gl);
}
fn D_GGX_Aniso(NoH_in: f32, ToH_in: f32, BoH_in: f32, ax_in: f32, ay_in: f32) -> f32 {
    var NoH: f32 = NoH_in;
    var ToH: f32 = ToH_in;
    var BoH: f32 = BoH_in;
    var ax: f32 = ax_in;
    var ay: f32 = ay_in;
var d: f32 = (((((ToH * ToH)) / ((ax * ax))) + (((BoH * BoH)) / ((ay * ay)))) + (NoH * NoH));
return (1.0 / ((((((PI * ax) * ay) * d) * d) + 1e-5)));
}
fn shadeLight(N_in: vec3f, V_in: vec3f, L_in: vec3f, lightCol_in: vec3f, albedo_in: vec3f, metallic_in: f32, rough_in: f32, isAniso_in: bool, T_aniso_in: vec3f, B_aniso_in: vec3f, ax_in: f32, ay_in: f32, sssWrap_in: f32) -> vec3f {
    var N: vec3f = N_in;
    var V: vec3f = V_in;
    var L: vec3f = L_in;
    var lightCol: vec3f = lightCol_in;
    var albedo: vec3f = albedo_in;
    var metallic: f32 = metallic_in;
    var rough: f32 = rough_in;
    var isAniso: bool = isAniso_in;
    var T_aniso: vec3f = T_aniso_in;
    var B_aniso: vec3f = B_aniso_in;
    var ax: f32 = ax_in;
    var ay: f32 = ay_in;
    var sssWrap: f32 = sssWrap_in;
var H: vec3f = normalize((V + L));
var NoL: f32 = max(dot(N, L), 0.0);
var NoV: f32 = max(dot(N, V), 0.001);
var NoH: f32 = max(dot(N, H), 0.0);
var VoH: f32 = max(dot(V, H), 0.0);
var F0: vec3f = mix(vec3f(0.04), albedo, metallic);
var F: vec3f = fresnelSchlick(VoH, F0);
var D: f32;
if (isAniso) {
var ToH: f32 = dot(T_aniso, H);
var BoH: f32 = dot(B_aniso, H);
D = D_GGX_Aniso(NoH, ToH, BoH, ax, ay);
}
else {
D = D_GGX(NoH, max((rough * rough), 0.004));
}
var G: f32 = G_Smith(NoV, max(NoL, 0.001), rough);
var spec: vec3f = (((vec3f((D * G)) * F)) / vec3f(max(((4.0 * NoV) * max(NoL, 0.001)), 0.001)));
var kD: vec3f = (((vec3f(1.0) - F)) * vec3f(((1.0 - metallic))));
var wrapDiff: f32 = max((((dot(N, L) + sssWrap)) / ((1.0 + sssWrap))), 0.0);
var diffTerm: f32 = mix(NoL, wrapDiff, step(0.001, sssWrap));
var diff: vec3f = ((kD * albedo) * vec3f(((diffTerm / PI))));
return (((diff + (spec * vec3f(NoL)))) * lightCol);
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
fn getCamera(ro: ptr<function, vec3f>, ta: ptr<function, vec3f>, focal: ptr<function, f32>) {
if ((uCamMode == 1)) {
*ro = vec3f((-0.18), 0.92, 1.48);
*ta = vec3f((-0.08), 0.37, (-0.02));
*focal = 3.15;
}
else {
*ro = vec3f(0.46, 2.10, 5.15);
*ta = vec3f(0.24, 0.34, (-0.10));
*focal = 1.50;
}
}
fn glsl_main() {
var uv: vec2f = (((frag_coord_bu.xy - (vec2f(0.5) * uResolution.xy))) / vec2f(uResolution.y));
var ro: vec3f;
var ta: vec3f;
var focal: f32;
getCamera(&ro, &ta, &focal);
var cw: vec3f = normalize((ta - ro));
var cu: vec3f = normalize(cross(cw, vec3f(0.0, 1.0, 0.0)));
var cv: vec3f = cross(cu, cw);
var rd: vec3f = normalize((((vec3f(uv.x) * cu) + (vec3f(uv.y) * cv)) + (vec3f(focal) * cw)));
var t: f32 = 0.0;
var tMax: f32 = 14.0;
var tBench: f32 = select(tMax, (((-ro.y) / rd.y)), ((rd.y < (-1e-4))));
if ((tBench < 0.0)) {
tBench = tMax;
}
var hit: bool = false;
for (var i: i32 = 0; (i < 128); i = i + 1) {
var p: vec3f = (ro + (rd * vec3f(t)));
var dHero: f32 = mapHero(p);
var d: f32 = min(dHero, p.y);
if ((d < 0.0005)) {
hit = true;
break;
}
t = t + (d);
if ((t > min(tMax, (tBench + 0.05)))) {
break;
}
}
if (((!hit) && (tBench >= tMax))) {
var bg: vec3f = (evalStudioEnv(rd, 0.55) * vec3f(0.65));
bg = acesToneMap((bg * vec3f(0.95)));
bg = pow(bg, vec3f((1.0 / 2.2)));
if ((uLightMode == 1)) {
bg = vec3f(dot(bg, vec3f(0.2126, 0.7152, 0.0722)));
}
fragColor_out = vec4f(bg, 1.0);
return;
}
if ((!hit)) {
t = tBench;
}
var p: vec3f = (ro + (rd * vec3f(t)));
var matId: i32 = MAT_BENCH;
var cc: CableCoord;
var bi: BraidInfo;
var dHero: f32 = mapHeroMat(p, &matId, &cc, &bi);
var isBench: bool = ((p.y <= (dHero + 0.001)));
if (isBench) {
matId = MAT_BENCH;
}
var N: vec3f = select(calcNormal(p), vec3f(0.0, 1.0, 0.0), isBench);
var V: vec3f = (-rd);
var albedo: vec3f = vec3f(0.5);
var metallic: f32 = 0.0;
var rough: f32 = 0.5;
var isAniso: bool = false;
var T_aniso: vec3f = vec3f(1.0, 0.0, 0.0);
var B_aniso: vec3f = vec3f(0.0, 0.0, 1.0);
var ax: f32 = 0.2;
var ay: f32 = 0.2;
var sssWrap: f32 = 0.0;
var microAO: f32 = 1.0;
if ((matId == MAT_BENCH)) {
var g1: f32 = fbm((p.xz * vec2f(7.5)));
var g2: f32 = vnoise((p.xz * vec2f(48.0)));
albedo = mix(vec3f(0.095, 0.100, 0.108), vec3f(0.130, 0.136, 0.146), ((g1 * 0.7) + (g2 * 0.3)));
if ((uLightMode == 1)) {
albedo = vec3f(dot(albedo, vec3f(0.333)));
}
metallic = 0.04;
rough = (0.44 + (0.10 * g1));
var distFade: f32 = smoothstep(3.0, 10.5, length(p.xz));
albedo = mix(albedo, vec3f(0.11, 0.115, 0.125), distFade);
}
else {
if ((matId == MAT_PVC)) {
var extrude: f32 = vnoise(vec2f((cc.s * 3.5), (cc.theta * 32.0)));
var pebble: f32 = fbm(vec2f((cc.s * 28.0), (cc.theta * 24.0)));
albedo = (vec3f(0.036, 0.038, 0.042) * vec3f(((0.88 + (0.24 * pebble)))));
metallic = 0.0;
rough = ((0.42 + (0.10 * pebble)) - (0.04 * extrude));
var cutFace: f32 = smoothstep((S_PVC_END - 0.015), (S_PVC_END - 0.002), cc.s);
rough = mix(rough, 0.34, cutFace);
albedo = mix(albedo, vec3f(0.048, 0.050, 0.054), (cutFace * 0.6));
var T_c: vec3f = cc.T;
var B_c: vec3f = normalize(cross(N, T_c));
var nx: f32 = ((vnoise(vec2f(((cc.s * 42.0) + 0.2), (cc.theta * 36.0))) - 0.5));
var ny: f32 = ((vnoise(vec2f((cc.s * 42.0), ((cc.theta * 36.0) + 0.2))) - 0.5));
N = normalize((N + ((((T_c * vec3f(nx)) + (B_c * vec3f(ny)))) * vec3f(0.045))));
}
else {
if ((matId == MAT_BRAID)) {
var eCirc: vec3f = normalize(cross(cc.T, normalize(((cc.Nrad * vec3f(cos(cc.theta))) + (cc.Bup * vec3f(sin(cc.theta)))))));
var sgn: f32 = bi.family;
var wireT: vec3f = normalize(((cc.T * vec3f(cos(bi.alpha))) - (eCirc * vec3f(((sgn * sin(bi.alpha)))))));
T_aniso = normalize((wireT - (N * vec3f(dot(wireT, N)))));
B_aniso = normalize(cross(N, T_aniso));
var wireCoord: f32 = (bi.perp * ((6.0 / 0.074)));
var fw: f32 = max(fwidth(wireCoord), 0.0005);
var aa: f32 = exp((((-fw) * fw) * 3.6));
var phase: f32 = (wireCoord * TAU);
var wireSin: f32 = sin(phase);
var wireCos: f32 = cos(phase);
N = normalize((N + (B_aniso * vec3f((((wireSin * 0.38) * aa))))));
T_aniso = normalize((T_aniso - (N * vec3f(dot(T_aniso, N)))));
B_aniso = normalize(cross(N, T_aniso));
var groove: f32 = mix(1.0, (0.72 + (0.28 * ((0.5 + (0.5 * wireCos))))), aa);
var underAO: f32 = (0.68 + (0.32 * clamp(((bi.wave * 0.5) + 0.5), 0.0, 1.0)));
microAO = (groove * underAO);
var strandVar: f32 = hash12(vec2f(floor(wireCoord), ((bi.family * 13.7) + floor((bi.along * 0.5)))));
var tinBright: vec3f = vec3f(0.86, 0.85, 0.83);
var tinWarm: vec3f = vec3f(0.84, 0.79, 0.73);
albedo = mix(tinBright, tinWarm, (0.22 + (0.25 * strandVar)));
metallic = 0.96;
rough = (0.19 + (0.06 * strandVar));
isAniso = true;
ax = (0.085 + (0.03 * strandVar));
ay = (0.34 + (0.06 * ((1.0 - aa))));
}
else {
if ((matId == MAT_PTFE)) {
var grain: f32 = fbm(vec2f((cc.s * 18.0), (cc.theta * 14.0)));
albedo = (vec3f(0.84, 0.85, 0.835) * vec3f(((0.96 + (0.05 * grain)))));
metallic = 0.0;
rough = (0.27 + (0.06 * grain));
sssWrap = 0.38;
var cutFace: f32 = smoothstep((S_PTFE_END - 0.012), (S_PTFE_END - 0.002), cc.s);
rough = mix(rough, 0.34, cutFace);
}
else {
if ((matId == MAT_CORE)) {
var drawLines: f32 = vnoise(vec2f((cc.s * 4.0), (cc.theta * 64.0)));
albedo = (vec3f(0.95, 0.61, 0.43) * vec3f(((0.94 + (0.10 * drawLines)))));
metallic = 0.98;
rough = (0.17 + (0.06 * drawLines));
isAniso = true;
T_aniso = normalize((cc.T - (N * vec3f(dot(cc.T, N)))));
B_aniso = normalize(cross(N, T_aniso));
ax = 0.11;
ay = 0.26;
}
}
}
}
}
if ((uLightMode == 1)) {
albedo = vec3f(dot(albedo, vec3f(0.2126, 0.7152, 0.0722)));
}
var L_key: vec3f;
var C_key: vec3f;
var L_fill: vec3f;
var C_fill: vec3f;
var L_rim: vec3f;
var C_rim: vec3f;
var shK: f32 = 14.0;
if ((uLightMode == 1)) {
L_key = normalize(vec3f((-0.55), 0.65, 0.52));
C_key = vec3f(2.35);
L_fill = normalize(vec3f(0.65, 0.45, 0.60));
C_fill = vec3f(0.75);
L_rim = normalize(vec3f(0.25, 0.55, (-0.80)));
C_rim = vec3f(1.15);
}
else {
if ((uLightMode == 2)) {
L_key = normalize(vec3f((-0.88), 0.24, 0.41));
C_key = vec3f(3.10, 2.86, 2.58);
L_fill = normalize(vec3f(0.55, 0.50, 0.66));
C_fill = vec3f(0.42, 0.46, 0.54);
L_rim = normalize(vec3f(0.72, 0.30, (-0.62)));
C_rim = vec3f(1.40, 1.48, 1.65);
shK = 18.0;
}
else {
if ((uLightMode == 3)) {
L_key = normalize(vec3f(0.15, 0.44, (-0.88)));
C_key = vec3f(3.40, 3.22, 2.98);
L_fill = normalize(vec3f((-0.45), 0.55, 0.70));
C_fill = vec3f(0.62, 0.66, 0.74);
L_rim = normalize(vec3f((-0.72), 0.36, (-0.59)));
C_rim = vec3f(1.55, 1.62, 1.78);
shK = 12.0;
}
else {
L_key = normalize(vec3f((-0.55), 0.62, 0.56));
C_key = vec3f(2.55, 2.42, 2.26);
L_fill = normalize(vec3f(0.68, 0.42, 0.60));
C_fill = vec3f(0.68, 0.75, 0.86);
L_rim = normalize(vec3f(0.32, 0.54, (-0.78)));
C_rim = vec3f(1.35, 1.42, 1.56);
}
}
}
var shKey: f32 = softShadow((p + (N * vec3f(0.014))), L_key, 6.0, shK);
var shRim: f32 = softShadow((p + (N * vec3f(0.014))), L_rim, 5.0, 10.0);
var ao: f32 = (calcAO(p, N) * microAO);
var col: vec3f = vec3f(0.0);
col = col + (shadeLight(N, V, L_key, (C_key * vec3f(shKey)), albedo, metallic, rough, isAniso, T_aniso, B_aniso, ax, ay, sssWrap));
col = col + (shadeLight(N, V, L_fill, C_fill, albedo, metallic, rough, isAniso, T_aniso, B_aniso, ax, ay, sssWrap));
col = col + (shadeLight(N, V, L_rim, (C_rim * vec3f(shRim)), albedo, metallic, rough, isAniso, T_aniso, B_aniso, ax, ay, sssWrap));
if (((matId == MAT_PTFE) && (uLightMode == 3))) {
var backGlow: f32 = (pow(clamp(dot(V, (-L_key)), 0.0, 1.0), 2.5) * ((0.35 + (0.65 * ((1.0 - max(dot(N, V), 0.0)))))));
col = col + (((vec3f(0.32, 0.31, 0.28) * vec3f(backGlow)) * vec3f(((0.4 + (0.6 * shKey))))));
}
var NoV: f32 = max(dot(N, V), 0.001);
var F0: vec3f = mix(vec3f(0.04), albedo, metallic);
var F_env: vec3f = fresnelSchlickRough(NoV, F0, rough);
var R: vec3f = reflect((-V), N);
if (isAniso) {
var anisoDir: vec3f = B_aniso;
var anisoT: vec3f = cross(anisoDir, V);
var anisoN: vec3f = normalize(cross(anisoT, anisoDir));
var bentN: vec3f = normalize(mix(N, anisoN, 0.35));
R = reflect((-V), bentN);
}
var envSpec: vec3f = evalStudioEnv(R, rough);
var envDiff: vec3f = evalStudioEnv(N, 0.85);
if (isBench) {
var cableReflect: f32 = softShadow((p + (N * vec3f(0.014))), R, 2.5, 4.5);
envSpec = envSpec * (mix(0.28, 1.0, cableReflect));
}
var kD_env: vec3f = (((vec3f(1.0) - F_env)) * vec3f(((1.0 - metallic))));
col = col + ((((kD_env * albedo) * envDiff) * vec3f(((0.55 * ao)))));
col = col + (((F_env * envSpec) * vec3f(((0.72 * mix(0.35, 1.0, ao))))));
if (isBench) {
var fog: f32 = smoothstep(4.2, 12.5, t);
var fogCol: vec3f = (evalStudioEnv(rd, 0.60) * vec3f(0.62));
col = mix(col, fogCol, fog);
}
var exposure: f32 = select((select(0.86, 0.78, (uLightMode == 3))), 0.84, ((uLightMode == 2)));
col = (acesToneMap((col * vec3f(exposure))) * vec3f(0.905));
var vig: f32 = (1.0 - (0.14 * dot(uv, uv)));
col = col * (clamp(vig, 0.82, 1.0));
col = pow(clamp(col, vec3f(0.0), vec3f(1.0)), vec3f((1.0 / 2.2)));
if ((uLightMode == 1)) {
col = vec3f(dot(col, vec3f(0.2126, 0.7152, 0.0722)));
}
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
