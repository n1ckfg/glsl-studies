// Ported from metals/lib/04_anodized_titanium_interference_finish.glsl with glsl-to-wgsl (naga-backed)
// then adapted to the harness Uniforms block.
// GLSL study materials and look credited in credit.md / THIRD_PARTY_NOTICES.md.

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
var<private> u_iResolution: vec3f;
var<private> u_iTime: f32;
var<private> u_iMouse: vec4f;
var<private> u_iDate: vec4f;
var<private> u_iTimeDelta: f32;
var<private> u_iFrameRate: f32;
var<private> u_iFrame: i32;
var<private> u_iSampleRate: f32;
var<private> u_iChannelTime: array<f32, 4>;
var<private> u_iChannelResolution: array<vec3f, 4>;
var<private> st__fragCoord: vec4f;
var<private> u_uOpen: f32;
var<private> u_uLightMode: i32;
var<private> u_uCamMode: i32;
var<private> u_fragColor: vec4f;
const u_PI: f32 = 3.14159265359f;
const u_TAU: f32 = 6.28318530718f;
struct st__Out {
  @location(0) u_fragColor: vec4f,
}
fn st__rt_f32(x: f32) -> f32 { return x; }
fn st__smoothstep_f32(a: f32, b: f32, x: f32) -> f32 { let up = select(x >= a, x <= a, (bitcast<u32>(b) & ~bitcast<u32>(a) & u32(0x80000000u)) != u32(0u)); let t = select(clamp((x - a) / (b - a), f32(0.0f), f32(1.0f)), select(f32(0.0f), f32(1.0f), up), a == b); return t * t * (3.0f - 2.0f * t); }
fn u_hash12(st__a0: vec2f) -> f32 {
var u_p: vec2f = st__a0;
var u_p3: vec3f = fract(((u_p).xyx * 0.1031f));
u_p3 = (u_p3 + dot(u_p3, ((u_p3).yzx + 33.33f)));
return fract((((u_p3).x + (u_p3).y) * (u_p3).z));
}
fn u_hash22(st__a0: vec2f) -> vec2f {
var u_p: vec2f = st__a0;
var u_p3: vec3f = fract(((u_p).xyx * vec3f(0.1031f, 0.1030f, 0.0973f)));
u_p3 = (u_p3 + dot(u_p3, ((u_p3).yzx + 33.33f)));
return fract((((u_p3).xx + (u_p3).yz) * (u_p3).zy));
}
fn u_hash32(st__a0: vec2f) -> vec3f {
var u_p: vec2f = st__a0;
var u_p3: vec3f = fract(((u_p).xyx * vec3f(0.1031f, 0.1030f, 0.0973f)));
u_p3 = (u_p3 + dot(u_p3, ((u_p3).yxz + 33.33f)));
return fract((((u_p3).xxy + (u_p3).yzz) * (u_p3).zyx));
}
fn u_valueNoise(st__a0: vec2f) -> f32 {
var u_p: vec2f = st__a0;
var u_i: vec2f = floor(u_p);
var u_f: vec2f = fract(u_p);
var u_u: vec2f = ((u_f * u_f) * (3.0f - (2.0f * u_f)));
var u_a: f32 = u_hash12(u_i);
var u_b: f32 = u_hash12((u_i + vec2f(1.0f, 0.0f)));
var u_c: f32 = u_hash12((u_i + vec2f(0.0f, 1.0f)));
var u_d: f32 = u_hash12((u_i + vec2f(1.0f, 1.0f)));
return mix(mix(u_a, u_b, (u_u).x), mix(u_c, u_d, (u_u).x), (u_u).y);
}
fn u_fbm2(st__a0: vec2f) -> f32 {
var u_p: vec2f = st__a0;
var u_s: f32 = 0.0f;
var u_a: f32 = 0.5f;
var u_m: mat2x2f = mat2x2f(0.80f, (-0.60f), 0.60f, 0.80f);
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 4i))) { break; }
{
{
u_s = (u_s + (u_a * u_valueNoise(u_p)));
u_p = (((u_m * u_p) * 2.04f) + 13.7f);
u_a = (u_a * 0.5f);
}
}
continuing {
u_i = (u_i + 1i);
}
}
}
return u_s;
}
fn u_sdBox(st__a0: vec3f, st__a1: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_b: vec3f = st__a1;
var u_q: vec3f = (abs(u_p) - u_b);
return (length(max(u_q, vec3f(0.0f))) + min(max((u_q).x, max((u_q).y, (u_q).z)), 0.0f));
}
fn u_sdRoundBox(st__a0: vec3f, st__a1: vec3f, st__a2: f32) -> f32 {
var u_p: vec3f = st__a0;
var u_b: vec3f = st__a1;
var u_r: f32 = st__a2;
var u_q: vec3f = (abs(u_p) - (u_b - u_r));
return ((length(max(u_q, vec3f(0.0f))) + min(max((u_q).x, max((u_q).y, (u_q).z)), 0.0f)) - u_r);
}
fn u_sdChamferBox(st__a0: vec3f, st__a1: vec3f, st__a2: f32) -> f32 {
var u_p: vec3f = st__a0;
var u_b: vec3f = st__a1;
var u_ch: f32 = st__a2;
var u_q: vec3f = (abs(u_p) - u_b);
var u_box: f32 = (length(max(u_q, vec3f(0.0f))) + min(max((u_q).x, max((u_q).y, (u_q).z)), 0.0f));
var u_c1: f32 = ((((u_q).x + (u_q).y) + u_ch) * 0.70710678f);
var u_c2: f32 = ((((u_q).z + (u_q).y) + u_ch) * 0.70710678f);
var u_c3: f32 = ((((u_q).x + (u_q).z) + u_ch) * 0.70710678f);
return max(u_box, max(u_c1, max(u_c2, u_c3)));
}
fn u_sdCylinderY(st__a0: vec3f, st__a1: f32, st__a2: f32) -> f32 {
var u_p: vec3f = st__a0;
var u_r: f32 = st__a1;
var u_h: f32 = st__a2;
var u_d: vec2f = (abs(vec2f(length((u_p).xz), (u_p).y)) - vec2f(u_r, u_h));
return (min(max((u_d).x, (u_d).y), 0.0f) + length(max(u_d, vec2f(0.0f))));
}
fn u_smin(st__a0: f32, st__a1: f32, st__a2: f32) -> f32 {
var u_a: f32 = st__a0;
var u_b: f32 = st__a1;
var u_k: f32 = st__a2;
var u_h: f32 = (max((u_k - abs((u_a - u_b))), 0.0f) / u_k);
return (min(u_a, u_b) - (((u_h * u_h) * u_k) * 0.25f));
}
fn u_smax(st__a0: f32, st__a1: f32, st__a2: f32) -> f32 {
var u_a: f32 = st__a0;
var u_b: f32 = st__a1;
var u_k: f32 = st__a2;
return (-u_smin((-u_a), (-u_b), u_k));
}
fn u_stepHeightForIdx(st__a0: i32) -> f32 {
var u_idx: i32 = st__a0;
return (0.16f + (f32(u_idx) * 0.07f));
}
fn u_zoneIndexFromX(st__a0: f32) -> i32 {
var u_x: f32 = st__a0;
var u_u: f32 = ((u_x + 1.30f) / 0.52f);
return min(max(i32(floor(u_u)), 0i), 4i);
}
fn u_mapHero(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_dBound: f32 = u_sdBox((u_p - vec3f(0.0f, 0.24f, 0.0f)), vec3f(1.42f, 0.34f, 0.78f));
if ((u_dBound > 0.25f)) {
return u_dBound;
}
var u_dSteps: f32 = 1e5f;
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 5i))) { break; }
{
{
var u_cx: f32 = ((-1.04f) + (f32(u_i) * 0.52f));
var u_h: f32 = u_stepHeightForIdx(u_i);
var u_halfW: f32 = select(0.266f, 0.262f, ((u_i == 0i) | (u_i == 4i)));
var u_q: vec3f = (u_p - vec3f(u_cx, (u_h * 0.5f), 0.0f));
var u_dStep: f32 = u_sdChamferBox(u_q, vec3f(u_halfW, (u_h * 0.5f), 0.66f), 0.015f);
u_dSteps = min(u_dSteps, u_dStep);
}
}
continuing {
u_i = (u_i + 1i);
}
}
}
var u_dOuter: f32 = u_sdRoundBox((u_p - vec3f(0.0f, 0.30f, 0.0f)), vec3f(1.30f, 0.34f, 0.66f), 0.028f);
var u_d: f32 = max(u_dSteps, u_dOuter);
var u_dBottomBevel: f32 = ((-(u_p).y) + (max((abs((u_p).x) - 1.288f), (abs((u_p).z) - 0.648f)) * 0.70f));
u_d = max(u_d, min(u_dBottomBevel, ((-(u_p).y) + 0.012f)));
u_d = max(u_d, (-(u_p).y));
var u_zi: i32 = u_zoneIndexFromX((u_p).x);
var u_topY: f32 = u_stepHeightForIdx(u_zi);
var u_zDiv: f32 = abs(((u_p).z - 0.02f));
var u_vGroove: f32 = max(((u_topY - (u_p).y) - 0.012f), (u_zDiv - (0.013f - (max((u_topY - (u_p).y), 0.0f) * 0.95f))));
var u_dV: f32 = max((abs(((u_p).z - 0.02f)) - 0.011f), ((u_topY - 0.010f) - (u_p).y));
var u_dGroove: f32 = max((((abs(((u_p).z - 0.02f)) + (u_topY - (u_p).y)) * 0.70710678f) - 0.0095f), (-((u_topY - (u_p).y) + 0.02f)));
var u_grooveCut: f32 = max((abs(((u_p).z - 0.02f)) - (0.010f - min(max((u_topY - (u_p).y), 0.0f), 0.010f))), ((u_topY - 0.010f) - (u_p).y));
u_d = u_smax(u_d, (-u_grooveCut), 0.0025f);
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 5i))) { break; }
{
{
var u_cx: f32 = ((-1.04f) + (f32(u_i) * 0.52f));
var u_h: f32 = u_stepHeightForIdx(u_i);
var u_pf: vec3f = (u_p - vec3f(u_cx, u_h, 0.34f));
var u_pDepthF: f32 = 0.056f;
var u_cavF: f32 = u_sdRoundBox((u_pf - vec3f(0.0f, (((-u_pDepthF) * 0.5f) + 0.04f), 0.0f)), vec3f(0.165f, ((u_pDepthF * 0.5f) + 0.04f), 0.205f), 0.032f);
var u_flareF: f32 = u_sdRoundBox((u_pf - vec3f(0.0f, 0.018f, 0.0f)), vec3f(0.184f, 0.036f, 0.224f), 0.038f);
var u_bevelF: f32 = ((u_flareF + ((-(u_pf).y) * 0.75f)) * 0.70710678f);
var u_pocketF: f32 = min(u_cavF, max(u_flareF, ((-(u_pf).y) - 0.022f)));
var u_qf2: vec2f = (abs((u_pf).xz) - vec2f((0.165f - 0.032f), (0.205f - 0.032f)));
var u_d2dF: f32 = ((length(max(u_qf2, vec2f(0.0f))) + min(max((u_qf2).x, (u_qf2).y), 0.0f)) - 0.032f);
var u_pocketLipF: f32 = max((u_d2dF - max(((u_pf).y + 0.018f), 0.0f)), ((-(u_pf).y) - u_pDepthF));
u_d = u_smax(u_d, (-u_pocketLipF), 0.003f);
var u_pb: vec3f = (u_p - vec3f(u_cx, u_h, (-0.33f)));
var u_pDepthB: f32 = 0.026f;
var u_qb2: vec2f = (abs((u_pb).xz) - vec2f((0.155f - 0.026f), (0.185f - 0.026f)));
var u_d2dB: f32 = ((length(max(u_qb2, vec2f(0.0f))) + min(max((u_qb2).x, (u_qb2).y), 0.0f)) - 0.026f);
var u_pocketLipB: f32 = max((u_d2dB - max(((u_pb).y + 0.012f), 0.0f)), ((-(u_pb).y) - u_pDepthB));
u_d = u_smax(u_d, (-u_pocketLipB), 0.0025f);
}
}
continuing {
u_i = (u_i + 1i);
}
}
}
{
var u_j: i32 = 0i;
loop {
if (!((u_j < 2i))) { break; }
{
{
var u_bx: f32 = select(1.175f, (-1.175f), (u_j == 0i));
var st__t0: f32;
if ((u_j == 0i)) {
st__t0 = u_stepHeightForIdx(0i);
} else {
st__t0 = u_stepHeightForIdx(4i);
}
var u_bh: f32 = st__t0;
var u_pb: vec3f = (u_p - vec3f(u_bx, u_bh, (-0.545f)));
var u_rCyl: f32 = length((u_pb).xz);
var u_bore: f32 = max((u_rCyl - 0.038f), ((-(u_pb).y) - 0.14f));
var u_csk: f32 = max((u_rCyl - (0.038f + (max(((u_pb).y + 0.016f), 0.0f) * 1.0f))), ((-(u_pb).y) - 0.03f));
u_d = u_smax(u_d, (-min(u_bore, u_csk)), 0.002f);
}
}
continuing {
u_j = (u_j + 1i);
}
}
}
return u_d;
}
fn u_mapScene(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
return min((u_p).y, u_mapHero(u_p));
}
fn u_calcNormalHero(st__a0: vec3f) -> vec3f {
var u_p: vec3f = st__a0;
const u_k: vec2f = vec2f(1.0f, (-1.0f));
const u_h: f32 = 0.00075f;
return normalize((((((u_k).xyy * u_mapHero((u_p + ((u_k).xyy * st__rt_f32(u_h))))) + ((u_k).yyx * u_mapHero((u_p + ((u_k).yyx * st__rt_f32(u_h)))))) + ((u_k).yxy * u_mapHero((u_p + ((u_k).yxy * st__rt_f32(u_h)))))) + ((u_k).xxx * u_mapHero((u_p + ((u_k).xxx * st__rt_f32(u_h)))))));
}
fn u_softShadow(st__a0: vec3f, st__a1: vec3f, st__a2: f32, st__a3: f32) -> f32 {
var u_ro: vec3f = st__a0;
var u_rd: vec3f = st__a1;
var u_tMax: f32 = st__a2;
var u_k: f32 = st__a3;
var u_res: f32 = 1.0f;
var u_t: f32 = 0.025f;
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 48i))) { break; }
{
{
var u_h: f32 = u_mapHero((u_ro + (u_rd * u_t)));
u_res = min(u_res, ((u_k * u_h) / u_t));
u_t = (u_t + max(u_h, 0.015f));
if (((u_res < 0.004f) | (u_t > u_tMax))) {
break;
}
}
}
continuing {
u_i = (u_i + 1i);
}
}
}
return min(max(u_res, 0.0f), 1.0f);
}
fn u_calcAO(st__a0: vec3f, st__a1: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_n: vec3f = st__a1;
var u_occ: f32 = 0.0f;
var u_sca: f32 = 1.0f;
{
var u_i: i32 = 1i;
loop {
if (!((u_i <= 5i))) { break; }
{
{
var u_h: f32 = ((0.018f * f32(u_i)) * f32(u_i));
var u_d: f32 = u_mapScene((u_p + (u_n * u_h)));
u_occ = (u_occ + ((u_h - u_d) * u_sca));
u_sca = (u_sca * 0.68f);
}
}
continuing {
u_i = (u_i + 1i);
}
}
}
return min(max((1.0f - (2.1f * u_occ)), 0.28f), 1.0f);
}
fn u_cMul(st__a0: vec2f, st__a1: vec2f) -> vec2f {
var u_a: vec2f = st__a0;
var u_b: vec2f = st__a1;
return vec2f((((u_a).x * (u_b).x) - ((u_a).y * (u_b).y)), (((u_a).x * (u_b).y) + ((u_a).y * (u_b).x)));
}
fn u_cDiv(st__a0: vec2f, st__a1: vec2f) -> vec2f {
var u_a: vec2f = st__a0;
var u_b: vec2f = st__a1;
return (vec2f((((u_a).x * (u_b).x) + ((u_a).y * (u_b).y)), (((u_a).y * (u_b).x) - ((u_a).x * (u_b).y))) / max(dot(u_b, u_b), 1e-6f));
}
fn u_airyReflectance(st__a0: f32, st__a1: f32, st__a2: f32, st__a3: f32, st__a4: f32, st__a5: f32) -> f32 {
var u_lambdaNm: f32 = st__a0;
var u_dNm: f32 = st__a1;
var u_cosTheta0: f32 = st__a2;
var u_n1: f32 = st__a3;
var u_n2: f32 = st__a4;
var u_k2: f32 = st__a5;
var u_sin2Theta0: f32 = max(0.0f, (1.0f - (u_cosTheta0 * u_cosTheta0)));
var u_cosTheta1: f32 = sqrt(max(0.001f, (1.0f - (u_sin2Theta0 / (u_n1 * u_n1)))));
var u_r01s: f32 = ((u_cosTheta0 - (u_n1 * u_cosTheta1)) / (u_cosTheta0 + (u_n1 * u_cosTheta1)));
var u_r01p: f32 = (((u_n1 * u_cosTheta0) - u_cosTheta1) / ((u_n1 * u_cosTheta0) + u_cosTheta1));
var u_nTi: vec2f = vec2f(u_n2, u_k2);
var u_nFilmS: vec2f = vec2f((u_n1 * u_cosTheta1), 0.0f);
var u_nFilmP: vec2f = vec2f((u_n1 / u_cosTheta1), 0.0f);
var u_r12s: vec2f = u_cDiv((u_nFilmS - u_nTi), (u_nFilmS + u_nTi));
var u_r12p: vec2f = u_cDiv((u_nTi - u_nFilmP), (u_nTi + u_nFilmP));
var u_delta: f32 = (((((4.0f * u_PI) * u_n1) * u_dNm) * u_cosTheta1) / u_lambdaNm);
var u_expI: vec2f = vec2f(cos(u_delta), sin(u_delta));
var u_r12sE: vec2f = u_cMul(u_r12s, u_expI);
var u_rs: vec2f = u_cDiv((vec2f(u_r01s, 0.0f) + u_r12sE), (vec2f(1.0f, 0.0f) + (u_r01s * u_r12sE)));
var u_r12pE: vec2f = u_cMul(u_r12p, u_expI);
var u_rp: vec2f = u_cDiv((vec2f(u_r01p, 0.0f) + u_r12pE), (vec2f(1.0f, 0.0f) + (u_r01p * u_r12pE)));
return (0.5f * (dot(u_rs, u_rs) + dot(u_rp, u_rp)));
}
fn u_evalTiO2Interference(st__a0: f32, st__a1: f32) -> vec3f {
var u_dNm: f32 = st__a0;
var u_cosTheta: f32 = st__a1;
var u_r640: f32 = u_airyReflectance(640.0f, u_dNm, u_cosTheta, 2.34f, 2.72f, 3.80f);
var u_r595: f32 = u_airyReflectance(595.0f, u_dNm, u_cosTheta, 2.37f, 2.60f, 3.58f);
var u_r550: f32 = u_airyReflectance(550.0f, u_dNm, u_cosTheta, 2.41f, 2.48f, 3.36f);
var u_r510: f32 = u_airyReflectance(510.0f, u_dNm, u_cosTheta, 2.45f, 2.38f, 3.18f);
var u_r475: f32 = u_airyReflectance(475.0f, u_dNm, u_cosTheta, 2.50f, 2.29f, 3.04f);
var u_r445: f32 = u_airyReflectance(445.0f, u_dNm, u_cosTheta, 2.56f, 2.22f, 2.94f);
var u_col: vec3f = ((((((u_r640 * vec3f(0.58f, 0.04f, 0.00f)) + (u_r595 * vec3f(0.42f, 0.24f, 0.00f))) + (u_r550 * vec3f(0.08f, 0.46f, 0.02f))) + (u_r510 * vec3f((-0.08f), 0.28f, 0.16f))) + (u_r475 * vec3f(0.00f, 0.04f, 0.46f))) + (u_r445 * vec3f(0.00f, (-0.06f), 0.36f)));
u_col = max(u_col, vec3f(0.035f));
if ((u_uLightMode == 1i)) {
{
var u_lum: f32 = dot(u_col, vec3f(0.2126f, 0.7152f, 0.0722f));
u_col = vec3f(mix(0.42f, 0.78f, u_lum));
}
}
return min(max(u_col, vec3f(0.035f)), vec3f(0.96f));
}
fn u_computeOxideThickness(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_u: f32 = (((u_p).x + 1.30f) / 0.52f);
var u_idxF: f32 = min(max(u_u, 0.0f), 4.999f);
var u_i0: i32 = i32(floor(u_idxF));
var u_f: f32 = fract(u_idxF);
var u_dTable: array<f32, 5>;
u_dTable[0i] = 28.0f;
u_dTable[1i] = 53.0f;
u_dTable[2i] = 120.0f;
u_dTable[3i] = 149.0f;
u_dTable[4i] = 186.0f;
var u_dBase: f32 = u_dTable[u_i0];
if (((u_i0 < 4i) & (u_f > 0.96f))) {
{
var u_t: f32 = st__smoothstep_f32(0.96f, 1.0f, u_f);
u_dBase = mix(u_dTable[u_i0], u_dTable[(u_i0 + 1i)], u_t);
}
} else {
if (((u_i0 > 0i) & (u_f < 0.04f))) {
{
var u_t: f32 = st__smoothstep_f32(0.04f, 0.0f, u_f);
u_dBase = mix(u_dTable[u_i0], u_dTable[(u_i0 - 1i)], u_t);
}
}
}
var u_bathVar: f32 = ((u_fbm2((((u_p).xz * 3.2f) + vec2f(1.7f, (-2.3f)))) - 0.5f) * 4.2f);
var u_edgeBoost: f32 = (st__smoothstep_f32(0.55f, 0.66f, abs((u_p).z)) * 3.5f);
var u_sweep: f32 = (u_uOpen * 120.0f);
return max(12.0f, (((u_dBase + u_sweep) + u_bathVar) + u_edgeBoost));
}
fn u_evalStudioEnv(st__a0: vec3f, st__a1: i32) -> vec3f {
var u_dir: vec3f = st__a0;
var u_lightMode: i32 = st__a1;
var u_d: vec3f = normalize(u_dir);
var u_y: f32 = (u_d).y;
var u_col: vec3f = mix(vec3f(0.035f, 0.038f, 0.044f), vec3f(0.065f, 0.072f, 0.084f), vec3f(st__smoothstep_f32((-0.2f), 0.8f, u_y)));
if ((u_lightMode == 1i)) {
{
u_col = mix(vec3f(0.045f), vec3f(0.085f), vec3f(st__smoothstep_f32((-0.2f), 0.8f, u_y)));
var u_sbTop: f32 = st__smoothstep_f32(0.62f, 0.90f, dot(u_d, normalize(vec3f(0.15f, 0.95f, 0.25f))));
var u_sbKey: f32 = st__smoothstep_f32(0.68f, 0.92f, dot(u_d, normalize(vec3f(0.65f, 0.58f, 0.48f))));
var u_sbRim: f32 = st__smoothstep_f32(0.76f, 0.95f, dot(u_d, normalize(vec3f((-0.72f), 0.42f, (-0.55f)))));
var u_flag1: f32 = st__smoothstep_f32(0.70f, 0.88f, dot(u_d, normalize(vec3f(0.92f, 0.18f, (-0.35f)))));
u_col = (u_col + (vec3f(1.85f) * u_sbTop));
u_col = (u_col + (vec3f(2.40f) * u_sbKey));
u_col = (u_col + (vec3f(1.50f) * u_sbRim));
u_col = (u_col * (1.0f - (0.72f * u_flag1)));
return u_col;
}
}
if ((u_lightMode == 2i)) {
{
u_col = vec3f(0.025f, 0.028f, 0.034f);
var u_sbRaking: f32 = st__smoothstep_f32(0.74f, 0.96f, dot(u_d, normalize(vec3f(0.92f, 0.24f, 0.30f))));
var u_sbCounter: f32 = st__smoothstep_f32(0.72f, 0.94f, dot(u_d, normalize(vec3f((-0.88f), 0.26f, (-0.38f)))));
var u_sbTopStrip: f32 = st__smoothstep_f32(0.84f, 0.97f, dot(u_d, normalize(vec3f(0.0f, 0.98f, 0.15f))));
u_col = (u_col + (vec3f(3.40f, 3.15f, 2.80f) * u_sbRaking));
u_col = (u_col + (vec3f(1.25f, 1.45f, 1.75f) * u_sbCounter));
u_col = (u_col + (vec3f(0.85f, 0.90f, 0.98f) * u_sbTopStrip));
return u_col;
}
}
if ((u_lightMode == 3i)) {
{
u_col = vec3f(0.028f, 0.032f, 0.040f);
var u_sbBack: f32 = st__smoothstep_f32(0.55f, 0.90f, dot(u_d, normalize(vec3f((-0.18f), 0.45f, (-0.87f)))));
var u_sbRimL: f32 = st__smoothstep_f32(0.74f, 0.94f, dot(u_d, normalize(vec3f((-0.75f), 0.50f, (-0.42f)))));
var u_sbFrontFill: f32 = st__smoothstep_f32(0.65f, 0.92f, dot(u_d, normalize(vec3f(0.35f, 0.52f, 0.78f))));
u_col = (u_col + (vec3f(3.20f, 3.25f, 3.45f) * u_sbBack));
u_col = (u_col + (vec3f(2.10f, 2.25f, 2.50f) * u_sbRimL));
u_col = (u_col + (vec3f(0.62f, 0.64f, 0.68f) * u_sbFrontFill));
return u_col;
}
}
var u_topDir: vec3f = normalize(vec3f((-0.12f), 0.94f, 0.32f));
var u_sbTop: f32 = st__smoothstep_f32(0.68f, 0.91f, dot(u_d, u_topDir));
var u_keyDir: vec3f = normalize(vec3f(0.62f, 0.56f, 0.54f));
var u_sbKey: f32 = st__smoothstep_f32(0.72f, 0.94f, dot(u_d, u_keyDir));
var u_rimDir: vec3f = normalize(vec3f((-0.70f), 0.44f, (-0.56f)));
var u_sbRim: f32 = st__smoothstep_f32(0.76f, 0.95f, dot(u_d, u_rimDir));
var u_horizonStrip: f32 = ((exp(((-abs((u_y - 0.16f))) * 14.0f)) * st__smoothstep_f32((-0.2f), 0.8f, (-(u_d).z))) * 0.45f);
var u_negFlagR: f32 = st__smoothstep_f32(0.65f, 0.86f, dot(u_d, normalize(vec3f(0.94f, 0.16f, (-0.30f)))));
var u_negFlagL: f32 = st__smoothstep_f32(0.68f, 0.88f, dot(u_d, normalize(vec3f((-0.88f), 0.14f, 0.44f))));
u_col = (u_col + (vec3f(1.95f, 1.98f, 2.08f) * u_sbTop));
u_col = (u_col + (vec3f(2.65f, 2.52f, 2.34f) * u_sbKey));
u_col = (u_col + (vec3f(1.45f, 1.65f, 2.05f) * u_sbRim));
u_col = (u_col + (vec3f(0.95f, 1.02f, 1.15f) * u_horizonStrip));
u_col = (u_col * (1.0f - (0.78f * u_negFlagR)));
u_col = (u_col * (1.0f - (0.65f * u_negFlagL)));
return u_col;
}
fn u_D_GGX_Aniso(st__a0: f32, st__a1: f32, st__a2: f32, st__a3: f32, st__a4: f32) -> f32 {
var u_NoH: f32 = st__a0;
var u_ToH: f32 = st__a1;
var u_BoH: f32 = st__a2;
var u_ax: f32 = st__a3;
var u_ay: f32 = st__a4;
var u_d: f32 = ((((u_ToH * u_ToH) / (u_ax * u_ax)) + ((u_BoH * u_BoH) / (u_ay * u_ay))) + (u_NoH * u_NoH));
return (1.0f / max(((((u_PI * u_ax) * u_ay) * u_d) * u_d), 1e-5f));
}
fn u_G_SmithGGX(st__a0: f32, st__a1: f32, st__a2: f32) -> f32 {
var u_NoV: f32 = st__a0;
var u_NoL: f32 = st__a1;
var u_alpha: f32 = st__a2;
var u_a2: f32 = (u_alpha * u_alpha);
var u_gv: f32 = (u_NoL * sqrt((((u_NoV * u_NoV) * (1.0f - u_a2)) + u_a2)));
var u_gl: f32 = (u_NoV * sqrt((((u_NoL * u_NoL) * (1.0f - u_a2)) + u_a2)));
return (0.5f / max((u_gv + u_gl), 1e-5f));
}
fn u_microSparkle(st__a0: vec3f, st__a1: vec3f, st__a2: vec3f, st__a3: vec3f, st__a4: f32) -> f32 {
var u_p: vec3f = st__a0;
var u_N: vec3f = st__a1;
var u_V: vec3f = st__a2;
var u_L: vec3f = st__a3;
var u_scale: f32 = st__a4;
var u_uv: vec2f = (((u_p).xz * u_scale) + (((u_p).y * u_scale) * 0.37f));
var u_cell: vec2f = floor(u_uv);
var u_f: vec2f = fract(u_uv);
var u_rnd: vec3f = u_hash32(u_cell);
var u_tilt: vec2f = (((u_rnd).xy - 0.5f) * 0.52f);
var u_T: vec3f = normalize(cross(select(vec3f(0.0f, 1.0f, 0.0f), vec3f(0.0f, 0.0f, 1.0f), (abs((u_N).y) > 0.9f)), u_N));
var u_B: vec3f = cross(u_N, u_T);
var u_mN: vec3f = normalize(((u_N + (u_T * (u_tilt).x)) + (u_B * (u_tilt).y)));
var u_H: vec3f = normalize((u_V + u_L));
var u_spec: f32 = pow(max(dot(u_mN, u_H), 0.0f), 90.0f);
var u_grainMask: f32 = st__smoothstep_f32(0.55f, 0.10f, length((u_f - 0.5f)));
return ((u_spec * u_grainMask) * (0.45f + (0.55f * (u_rnd).z)));
}
fn u_sampleCouponFinish(st__a0: vec3f, st__a1: vec3f, u_N_perturbed: ptr<function, vec3f>) -> vec4f {
var u_p: vec3f = st__a0;
var u_N: vec3f = st__a1;
var u_zi: i32 = u_zoneIndexFromX((u_p).x);
var u_topY: f32 = u_stepHeightForIdx(u_zi);
var u_cx: f32 = ((-1.04f) + (f32(u_zi) * 0.52f));
var u_isBlasted: f32 = st__smoothstep_f32(0.014f, 0.028f, (u_p).z);
var u_chamferMask: f32 = (st__smoothstep_f32(0.35f, 0.78f, (1.0f - abs((u_N).y))) * st__smoothstep_f32(0.15f, 0.55f, abs((u_N).y)));
var u_isSideWall: f32 = st__smoothstep_f32(0.45f, 0.15f, abs((u_N).y));
var u_pf: vec2f = ((u_p).xz - vec2f(u_cx, 0.34f));
var u_inFrontPocketFloor: f32 = (st__smoothstep_f32((u_topY - 0.042f), (u_topY - 0.052f), (u_p).y) * st__smoothstep_f32(0.75f, 0.95f, (u_N).y));
var u_blastWeight: f32 = (((u_isBlasted * (1.0f - u_chamferMask)) * (1.0f - u_isSideWall)) * (1.0f - (u_inFrontPocketFloor * 0.85f)));
var u_refAxis: vec3f = select(vec3f(0.0f, 1.0f, 0.0f), vec3f(1.0f, 0.0f, 0.0f), (abs((u_N).y) > 0.9f));
var u_T: vec3f = normalize(cross(u_N, u_refAxis));
var u_B: vec3f = cross(u_N, u_T);
var u_toolGrooveX: f32 = (sin((((u_p).z * 320.0f) + (u_fbm2(((u_p).xz * 18.0f)) * 1.4f))) * 0.5f);
var u_flyArc: f32 = (sin((length((((u_p).xz - vec2f(u_cx, (-0.33f))) * vec2f(1.0f, 1.0f))) * 240.0f)) * 0.35f);
var u_millLine: f32 = mix(u_toolGrooveX, u_flyArc, st__smoothstep_f32(0.24f, 0.14f, length(((u_p).xz - vec2f(u_cx, (-0.33f))))));
var u_sideMill: f32 = (sin(((u_p).y * 380.0f)) * 0.45f);
var u_satinBump: f32 = mix(u_millLine, u_sideMill, u_isSideWall);
var u_bp: vec2f = (((u_p).xz * 165.0f) + ((u_p).y * 90.0f));
var u_b1: f32 = (u_valueNoise(u_bp) - 0.5f);
var u_b2: f32 = (u_valueNoise(((u_bp * 2.15f) + 17.3f)) - 0.5f);
var u_bx: f32 = (u_valueNoise((u_bp + vec2f(0.35f, 0.0f))) - u_valueNoise((u_bp - vec2f(0.35f, 0.0f))));
var u_bz: f32 = (u_valueNoise((u_bp + vec2f(0.0f, 0.35f))) - u_valueNoise((u_bp - vec2f(0.0f, 0.35f))));
var u_nSatin: vec3f = normalize(((u_N + (u_B * (u_satinBump * 0.022f))) + (u_T * ((u_valueNoise(((u_p).xz * 95.0f)) - 0.5f) * 0.010f))));
var u_nBlast: vec3f = normalize(((u_N + (u_T * ((u_bx * 0.14f) + (u_b2 * 0.05f)))) + (u_B * ((u_bz * 0.14f) + (u_b1 * 0.05f)))));
(*u_N_perturbed) = normalize(mix(u_nSatin, u_nBlast, vec3f(u_blastWeight)));
var u_roughSatin: f32 = (0.155f + (0.025f * u_valueNoise(((u_p).xz * 40.0f))));
var u_roughBlast: f32 = (0.355f + (0.045f * u_valueNoise(((u_p).xz * 90.0f))));
var u_rough: f32 = mix(u_roughSatin, u_roughBlast, u_blastWeight);
u_rough = mix(u_rough, 0.115f, (u_chamferMask * 0.85f));
var u_aniso: f32 = mix(0.58f, 0.0f, u_blastWeight);
u_aniso = mix(u_aniso, 0.15f, u_chamferMask);
return vec4f(u_rough, u_aniso, u_blastWeight, u_chamferMask);
}
fn u_getLights(st__a0: i32, u_lDir: ptr<function, array<vec3f, 3>>, u_lCol: ptr<function, array<vec3f, 3>>) {
var u_lightMode: i32 = st__a0;
if ((u_lightMode == 1i)) {
{
(*u_lDir)[0i] = normalize(vec3f(0.58f, 0.68f, 0.45f));
(*u_lCol)[0i] = vec3f(2.35f);
(*u_lDir)[1i] = normalize(vec3f((-0.68f), 0.46f, (-0.56f)));
(*u_lCol)[1i] = vec3f(1.30f);
(*u_lDir)[2i] = normalize(vec3f((-0.15f), 0.92f, 0.36f));
(*u_lCol)[2i] = vec3f(1.10f);
}
} else {
if ((u_lightMode == 2i)) {
{
(*u_lDir)[0i] = normalize(vec3f(0.92f, 0.25f, 0.30f));
(*u_lCol)[0i] = vec3f(3.10f, 2.90f, 2.65f);
(*u_lDir)[1i] = normalize(vec3f((-0.88f), 0.26f, (-0.40f)));
(*u_lCol)[1i] = vec3f(1.15f, 1.32f, 1.62f);
(*u_lDir)[2i] = normalize(vec3f(0.05f, 0.86f, 0.50f));
(*u_lCol)[2i] = vec3f(0.55f, 0.58f, 0.64f);
}
} else {
if ((u_lightMode == 3i)) {
{
(*u_lDir)[0i] = normalize(vec3f((-0.22f), 0.46f, (-0.86f)));
(*u_lCol)[0i] = vec3f(3.05f, 3.12f, 3.32f);
(*u_lDir)[1i] = normalize(vec3f((-0.74f), 0.52f, (-0.42f)));
(*u_lCol)[1i] = vec3f(1.85f, 1.98f, 2.22f);
(*u_lDir)[2i] = normalize(vec3f(0.38f, 0.58f, 0.72f));
(*u_lCol)[2i] = vec3f(0.78f, 0.80f, 0.84f);
}
} else {
{
(*u_lDir)[0i] = normalize(vec3f(0.58f, 0.62f, 0.52f));
(*u_lCol)[0i] = vec3f(2.55f, 2.44f, 2.30f);
(*u_lDir)[1i] = normalize(vec3f((-0.68f), 0.46f, (-0.56f)));
(*u_lCol)[1i] = vec3f(1.38f, 1.56f, 1.92f);
(*u_lDir)[2i] = normalize(vec3f((-0.12f), 0.94f, 0.32f));
(*u_lCol)[2i] = vec3f(1.18f, 1.20f, 1.26f);
}
}
}
}
}
fn u_shadeHero(st__a0: vec3f, st__a1: vec3f, st__a2: vec3f) -> vec3f {
var u_p: vec3f = st__a0;
var u_Ngeom: vec3f = st__a1;
var u_V: vec3f = st__a2;
var u_N: vec3f;
var st__t1: vec3f = u_N;
let st__t2: vec4f = u_sampleCouponFinish(u_p, u_Ngeom, &st__t1);
u_N = st__t1;
var u_fin: vec4f = st__t2;
var u_rough: f32 = (u_fin).x;
var u_aniso: f32 = (u_fin).y;
var u_blastWeight: f32 = (u_fin).z;
var u_dOxide: f32 = u_computeOxideThickness(u_p);
var u_ao: f32 = u_calcAO(u_p, u_Ngeom);
var u_refAxis: vec3f = select(vec3f(0.0f, 1.0f, 0.0f), vec3f(1.0f, 0.0f, 0.0f), (abs((u_N).y) > 0.9f));
var u_T: vec3f = normalize(cross(u_N, u_refAxis));
var u_B: vec3f = cross(u_N, u_T);
var u_ax: f32 = max(0.04f, (u_rough * (1.0f + (u_aniso * 0.65f))));
var u_ay: f32 = max(0.04f, (u_rough * (1.0f - (u_aniso * 0.55f))));
var u_NoV: f32 = max(dot(u_N, u_V), 0.02f);
var u_lDir: array<vec3f, 3>;
var u_lCol: array<vec3f, 3>;
var st__t3: array<vec3f, 3> = u_lDir;
var st__t4: array<vec3f, 3> = u_lCol;
u_getLights(u_uLightMode, &st__t3, &st__t4);
u_lDir = st__t3;
u_lCol = st__t4;
var u_color: vec3f = vec3f(0.0f);
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 3i))) { break; }
{
{
var u_L: vec3f = u_lDir[u_i];
var u_NoL: f32 = max(dot(u_N, u_L), 0.0f);
if ((u_NoL <= 0.001f)) {
continue;
}
var st__t6: f32;
if ((u_i == 0i)) {
st__t6 = u_softShadow((u_p + (u_Ngeom * 0.014f)), u_L, 6.0f, 14.0f);
} else {
var st__t5: f32;
if ((u_i == 1i)) {
st__t5 = u_softShadow((u_p + (u_Ngeom * 0.014f)), u_L, 6.0f, 10.0f);
} else {
st__t5 = 1.0f;
}
st__t6 = st__t5;
}
var u_sh: f32 = st__t6;
var u_H: vec3f = normalize((u_V + u_L));
var u_NoH: f32 = max(dot(u_N, u_H), 0.0f);
var u_VoH: f32 = max(dot(u_V, u_H), 0.02f);
var u_ToH: f32 = dot(u_T, u_H);
var u_BoH: f32 = dot(u_B, u_H);
var u_F_film: vec3f = u_evalTiO2Interference(u_dOxide, u_VoH);
var u_D: f32 = u_D_GGX_Aniso(u_NoH, u_ToH, u_BoH, u_ax, u_ay);
var u_G: f32 = u_G_SmithGGX(u_NoV, u_NoL, u_rough);
var u_spec: vec3f = ((u_D * u_G) * u_F_film);
var u_spk: f32 = 0.0f;
if ((u_blastWeight > 0.05f)) {
{
var u_s1: f32 = u_microSparkle(u_p, u_Ngeom, u_V, u_L, 210.0f);
var u_s2: f32 = u_microSparkle((u_p + vec3f(0.13f, 0.0f, 0.27f)), u_Ngeom, u_V, u_L, 340.0f);
u_spk = (((u_s1 * 0.75f) + (u_s2 * 0.55f)) * u_blastWeight);
}
}
var u_multiScatter: vec3f = (((u_F_film * u_F_film) * (0.14f + (0.22f * u_blastWeight))) / u_PI);
u_color = (u_color + (((((u_spec + u_multiScatter) + ((u_F_film * u_spk) * 1.45f)) * u_lCol[u_i]) * u_NoL) * u_sh));
}
}
continuing {
u_i = (u_i + 1i);
}
}
}
var u_R: vec3f = reflect((-u_V), u_N);
var u_F_env: vec3f = u_evalTiO2Interference(u_dOxide, u_NoV);
var u_envSharp: vec3f = u_evalStudioEnv(u_R, u_uLightMode);
var u_envMid: vec3f = u_evalStudioEnv(normalize(mix(u_R, u_N, vec3f(0.35f))), u_uLightMode);
var u_envBroad: vec3f = u_evalStudioEnv(normalize(mix(u_R, u_N, vec3f(0.75f))), u_uLightMode);
var u_envSpec: vec3f = mix(u_envSharp, mix(u_envMid, u_envBroad, vec3f(st__smoothstep_f32(0.18f, 0.45f, u_rough))), vec3f(st__smoothstep_f32(0.08f, 0.38f, u_rough)));
var u_downFade: f32 = st__smoothstep_f32((-0.15f), 0.15f, (u_R).y);
u_envSpec = mix(vec3f(0.04f, 0.042f, 0.048f), u_envSpec, vec3f((0.35f + (0.65f * u_downFade))));
u_color = (u_color + (((u_envSpec * u_F_env) * (0.82f + (0.16f * (1.0f - u_rough)))) * u_ao));
u_color = (u_color + ((u_F_env * 0.042f) * (0.45f + (0.55f * u_ao))));
var u_fresnelRim: f32 = pow((1.0f - u_NoV), 4.0f);
var u_F_grazing: vec3f = u_evalTiO2Interference(u_dOxide, 0.18f);
u_color = (u_color + (((u_F_grazing * u_fresnelRim) * 0.13f) * u_ao));
return u_color;
}
fn u_shadeBench(st__a0: vec3f, st__a1: vec3f) -> vec3f {
var u_p: vec3f = st__a0;
var u_V: vec3f = st__a1;
var u_gUV: vec2f = ((u_p).xz * 24.0f);
var u_grain: f32 = (u_fbm2(u_gUV) - 0.5f);
var u_fine: f32 = (u_valueNoise(((u_p).xz * 140.0f)) - 0.5f);
var u_N: vec3f = normalize(vec3f(((u_grain * 0.016f) + (u_fine * 0.008f)), 1.0f, ((u_fbm2((u_gUV + 9.1f)) - 0.5f) * 0.016f)));
var u_dist: f32 = length((u_p).xz);
var u_benchFade: f32 = st__smoothstep_f32(6.5f, 1.8f, u_dist);
var u_baseCol: vec3f = mix(vec3f(0.028f, 0.030f, 0.035f), vec3f(0.046f, 0.049f, 0.055f), vec3f(u_benchFade));
if ((u_uLightMode == 1i)) {
{
u_baseCol = vec3f(dot(u_baseCol, vec3f(0.2126f, 0.7152f, 0.0722f)));
}
}
u_baseCol = (u_baseCol * (0.94f + (0.12f * u_grain)));
var u_grid: vec2f = (abs((fract((((u_p).xz * 2.0f) - 0.5f)) - 0.5f)) / 0.015f);
var u_line: f32 = (1.0f - min(min((u_grid).x, (u_grid).y), 1.0f));
u_baseCol = (u_baseCol + ((vec3f(0.007f) * u_line) * st__smoothstep_f32(3.8f, 1.2f, u_dist)));
var u_ao: f32 = u_calcAO(u_p, vec3f(0.0f, 1.0f, 0.0f));
var u_lDir: array<vec3f, 3>;
var u_lCol: array<vec3f, 3>;
var st__t7: array<vec3f, 3> = u_lDir;
var st__t8: array<vec3f, 3> = u_lCol;
u_getLights(u_uLightMode, &st__t7, &st__t8);
u_lDir = st__t7;
u_lCol = st__t8;
var u_col: vec3f = vec3f(0.0f);
var u_NoV: f32 = max(dot(u_N, u_V), 0.02f);
var u_rough: f32 = (0.36f + (0.04f * u_grain));
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 3i))) { break; }
{
{
var u_L: vec3f = u_lDir[u_i];
var u_NoL: f32 = max(dot(u_N, u_L), 0.0f);
if ((u_NoL <= 0.001f)) {
continue;
}
var st__t10: f32;
if ((u_i == 0i)) {
st__t10 = u_softShadow((u_p + vec3f(0.0f, 0.014f, 0.0f)), u_L, 6.0f, 11.0f);
} else {
var st__t9: f32;
if ((u_i == 1i)) {
st__t9 = u_softShadow((u_p + vec3f(0.0f, 0.014f, 0.0f)), u_L, 6.0f, 8.0f);
} else {
st__t9 = 1.0f;
}
st__t10 = st__t9;
}
var u_sh: f32 = st__t10;
var u_H: vec3f = normalize((u_V + u_L));
var u_NoH: f32 = max(dot(u_N, u_H), 0.0f);
var u_VoH: f32 = max(dot(u_V, u_H), 0.02f);
var u_F: f32 = (0.04f + (0.96f * pow((1.0f - u_VoH), 5.0f)));
var u_D: f32 = u_D_GGX_Aniso(u_NoH, 0.0f, 0.0f, u_rough, u_rough);
var u_G: f32 = u_G_SmithGGX(u_NoV, u_NoL, u_rough);
var u_diff: vec3f = ((u_baseCol * (1.0f - u_F)) / u_PI);
var u_spec: vec3f = (vec3f(((u_D * u_G) * u_F)) * 0.72f);
u_col = (u_col + ((((u_diff + u_spec) * u_lCol[u_i]) * u_NoL) * u_sh));
}
}
continuing {
u_i = (u_i + 1i);
}
}
}
var u_R: vec3f = reflect((-u_V), u_N);
var u_F_env: f32 = (0.04f + (0.96f * pow((1.0f - u_NoV), 5.0f)));
var u_envRefl: vec3f = u_evalStudioEnv(normalize(mix(u_R, u_N, vec3f(0.38f))), u_uLightMode);
u_col = (u_col + (((u_envRefl * u_F_env) * 0.22f) * u_ao));
u_col = (u_col + (((u_baseCol * u_evalStudioEnv(vec3f(0.0f, 1.0f, 0.0f), u_uLightMode)) * 0.16f) * u_ao));
var u_dHero: f32 = u_mapHero(u_p);
if ((u_dHero < 0.75f)) {
{
var u_bounceMask: f32 = (st__smoothstep_f32(0.75f, 0.02f, u_dHero) * (0.25f + (0.75f * u_F_env)));
var u_dOx: f32 = u_computeOxideThickness(vec3f(min(max((u_p).x, (-1.28f)), 1.28f), 0.10f, min(max((u_p).z, (-0.64f)), 0.64f)));
var u_bounceCol: vec3f = u_evalTiO2Interference(u_dOx, 0.45f);
u_col = (u_col + (((u_bounceCol * u_bounceMask) * 0.11f) * u_ao));
}
}
return u_col;
}
fn u_acesToneMap(st__a0: vec3f) -> vec3f {
var u_x: vec3f = st__a0;
const u_a: f32 = 2.51f;
const u_b: f32 = 0.03f;
const u_c: f32 = 2.43f;
const u_d: f32 = 0.59f;
const u_e: f32 = 0.14f;
return min(max(((u_x * ((u_a * u_x) + u_b)) / ((u_x * ((u_c * u_x) + u_d)) + u_e)), vec3f(0.0f)), vec3f(1.0f));
}
fn u_main() {
var u_uv: vec2f = (((st__fragCoord).xy - (0.5f * ((u_iResolution).xy).xy)) / ((u_iResolution).xy).y);
var u_ro: vec3f;
var u_ta: vec3f;
var u_fov: f32;
if ((u_uCamMode == 1i)) {
{
u_ro = vec3f(0.32f, 0.92f, 1.18f);
u_ta = vec3f(0.06f, 0.28f, 0.04f);
u_fov = 1.65f;
}
} else {
{
u_ro = vec3f((-0.72f), 1.88f, 2.75f);
u_ta = vec3f(0.02f, 0.24f, (-0.02f));
u_fov = 1.48f;
}
}
var u_cw: vec3f = normalize((u_ta - u_ro));
var u_cu: vec3f = normalize(cross(u_cw, vec3f(0.0f, 1.0f, 0.0f)));
var u_cv: vec3f = cross(u_cu, u_cw);
var u_rd: vec3f = normalize(((((u_uv).x * u_cu) + ((u_uv).y * u_cv)) + (u_fov * u_cw)));
var u_t: f32 = 0.0f;
var u_tMax: f32 = 14.0f;
var u_hit: bool = false;
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 110i))) { break; }
{
{
var u_p: vec3f = (u_ro + (u_rd * u_t));
var u_d: f32 = u_mapScene(u_p);
if ((u_d < 0.0005f)) {
{
u_hit = true;
break;
}
}
u_t = (u_t + (u_d * 0.92f));
if ((u_t > u_tMax)) {
break;
}
}
}
continuing {
u_i = (u_i + 1i);
}
}
}
var u_bg: vec3f = (u_evalStudioEnv(u_rd, u_uLightMode) * 0.18f);
var u_col: vec3f = mix(vec3f(0.038f, 0.041f, 0.048f), vec3f(0.066f, 0.071f, 0.080f), vec3f(st__smoothstep_f32((-0.25f), 0.55f, (u_uv).y)));
if ((u_uLightMode == 1i)) {
{
u_col = vec3f(dot(u_col, vec3f(0.2126f, 0.7152f, 0.0722f)));
}
}
u_col = mix(u_col, u_bg, vec3f(0.32f));
if (u_hit) {
{
var u_p: vec3f = (u_ro + (u_rd * u_t));
var u_dHero: f32 = u_mapHero(u_p);
var u_isBench: bool = ((u_p).y <= (u_dHero + 0.001f));
if (u_isBench) {
{
var u_benchCol: vec3f = u_shadeBench(u_p, (-u_rd));
var u_fog: f32 = st__smoothstep_f32(5.0f, 12.5f, u_t);
u_col = mix(u_benchCol, u_col, vec3f(u_fog));
}
} else {
{
var u_N: vec3f = u_calcNormalHero(u_p);
u_col = u_shadeHero(u_p, u_N, (-u_rd));
}
}
}
}
if ((u_uLightMode == 1i)) {
{
u_col = vec3f(dot(u_col, vec3f(0.2126f, 0.7152f, 0.0722f)));
}
}
u_col = max((u_col * 0.90f), vec3f(0.007f));
u_col = (u_acesToneMap(u_col) * 0.89f);
var u_vig: f32 = (1.0f - (0.11f * dot(u_uv, u_uv)));
u_col = (u_col * u_vig);
u_col = pow(max(u_col, vec3f(0.0f)), vec3f((1.0f / 2.2f)));
u_fragColor = vec4f(u_col, 1.0f);
}
@fragment
fn fs_main(@builtin(position) st__pos: vec4f) -> st__Out {
u_iResolution = vec3f(u.res, 0.0);
u_iTime = u.time;
u_uOpen = u.open;
u_uLightMode = u.light_mode;
u_uCamMode = u.cam_mode;
st__fragCoord = vec4f(st__pos.x, u_iResolution.y - st__pos.y, st__pos.z, st__pos.w);
u_main();
var _c = u_fragColor;
if (u.light_mode == 1) {
    let _g = dot(_c.rgb, vec3f(0.299, 0.587, 0.114));
    _c = vec4f(_g, _g, _g, _c.a);
}
return st__Out(_c);
}
