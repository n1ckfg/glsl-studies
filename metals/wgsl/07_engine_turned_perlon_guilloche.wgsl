// Ported from metals/lib/07_engine_turned_perlon_guilloche.glsl with glsl-to-wgsl (naga-backed)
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
const u_MAT_BENCH: i32 = 0i;
const u_MAT_MAINPLATE: i32 = 1i;
const u_MAT_BRIDGE_TOP: i32 = 2i;
const u_MAT_ANGLAGE: i32 = 3i;
const u_MAT_GOLD_CHATON: i32 = 4i;
const u_MAT_RUBY: i32 = 5i;
const u_MAT_BLUED_STEEL: i32 = 6i;
const u_MAT_BRASS_WHEEL: i32 = 7i;
const u_C_JEWEL: vec2f = vec2f((-0.16f), 0.08f);
const u_C_SCREW1: vec2f = vec2f(0.40f, (-0.14f));
const u_C_SCREW2: vec2f = vec2f((-0.56f), (-0.34f));
const u_C_WELL: vec2f = vec2f(0.44f, 0.46f);
struct t_PerlageData {
  u_tangent2D: vec2f,
  u_radial2D: vec2f,
  u_rNorm: f32,
  u_grooveSlope: f32,
  u_edgeLip: f32,
  u_centerDimple: f32,
  u_cellTone: f32,
  u_rosetteMask: f32,
}
struct st__Out {
  @location(0) u_fragColor: vec4f,
}
fn st__smoothstep_f32(a: f32, b: f32, x: f32) -> f32 { let up = select(x >= a, x <= a, (bitcast<u32>(b) & ~bitcast<u32>(a) & u32(0x80000000u)) != u32(0u)); let t = select(clamp((x - a) / (b - a), f32(0.0f), f32(1.0f)), select(f32(0.0f), f32(1.0f), up), a == b); return t * t * (3.0f - 2.0f * t); }
fn st__rt_f32(x: f32) -> f32 { return x; }
fn st__mod_f32(x: f32, y: f32) -> f32 { return x - y * floor(x / y); }
fn u_rot2(st__a0: f32) -> mat2x2f {
var u_a: f32 = st__a0;
var u_c: f32 = cos(u_a);
var u_s: f32 = sin(u_a);
return mat2x2f(u_c, (-u_s), u_s, u_c);
}
fn u_hash21(st__a0: vec2f) -> f32 {
var u_p: vec2f = st__a0;
u_p = fract((u_p * vec2f(123.34f, 456.21f)));
u_p = (u_p + dot(u_p, (u_p + 45.32f)));
return fract(((u_p).x * (u_p).y));
}
fn u_hash22(st__a0: vec2f) -> vec2f {
var u_p: vec2f = st__a0;
var u_p3: vec3f = fract(((u_p).xyx * vec3f(0.1031f, 0.1030f, 0.0973f)));
u_p3 = (u_p3 + dot(u_p3, ((u_p3).yzx + 33.33f)));
return fract((((u_p3).xx + (u_p3).yz) * (u_p3).zy));
}
fn u_valueNoise(st__a0: vec2f) -> f32 {
var u_p: vec2f = st__a0;
var u_i: vec2f = floor(u_p);
var u_f: vec2f = fract(u_p);
u_f = ((u_f * u_f) * (3.0f - (2.0f * u_f)));
var u_a: f32 = u_hash21(u_i);
var u_b: f32 = u_hash21((u_i + vec2f(1.0f, 0.0f)));
var u_c: f32 = u_hash21((u_i + vec2f(0.0f, 1.0f)));
var u_d: f32 = u_hash21((u_i + vec2f(1.0f, 1.0f)));
return mix(mix(u_a, u_b, (u_f).x), mix(u_c, u_d, (u_f).x), (u_f).y);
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
fn u_sdExtrudeChamfer(st__a0: f32, st__a1: f32, st__a2: f32, st__a3: f32, st__a4: f32) -> f32 {
var u_d2d: f32 = st__a0;
var u_y: f32 = st__a1;
var u_yMin: f32 = st__a2;
var u_yMax: f32 = st__a3;
var u_bevel: f32 = st__a4;
var u_h: f32 = (0.5f * (u_yMax - u_yMin));
var u_yc: f32 = (u_y - (0.5f * (u_yMin + u_yMax)));
var u_w: vec2f = vec2f(u_d2d, (abs(u_yc) - u_h));
var u_dBox: f32 = (min(max((u_w).x, (u_w).y), 0.0f) + length(max(u_w, vec2f(0.0f))));
var u_dChamfer: f32 = (((u_d2d + (u_yc - u_h)) * 0.70710678f) + (u_bevel * 0.70710678f));
return max(u_dBox, u_dChamfer);
}
fn u_sdCylinder(st__a0: vec3f, st__a1: vec2f, st__a2: f32, st__a3: f32, st__a4: f32, st__a5: f32) -> f32 {
var u_p: vec3f = st__a0;
var u_c: vec2f = st__a1;
var u_r: f32 = st__a2;
var u_yMin: f32 = st__a3;
var u_yMax: f32 = st__a4;
var u_bevel: f32 = st__a5;
var u_d2d: f32 = (length(((u_p).xz - u_c)) - u_r);
return u_sdExtrudeChamfer(u_d2d, (u_p).y, u_yMin, u_yMax, u_bevel);
}
fn u_sdBridge2D(st__a0: vec2f) -> f32 {
var u_xz: vec2f = st__a0;
var u_dOuter: f32 = (length(u_xz) - 1.10f);
var u_dCut1: f32 = (length((u_xz - vec2f(0.58f, 0.54f))) - 0.62f);
var u_dCut2: f32 = (length((u_xz - vec2f((-0.88f), 0.72f))) - 0.42f);
var u_d: f32 = u_smax(u_dOuter, (-u_dCut1), 0.09f);
u_d = u_smax(u_d, (-u_dCut2), 0.08f);
var u_dLobe: f32 = (length((u_xz - vec2f(0.42f, (-0.14f)))) - 0.34f);
u_d = u_smin(u_d, u_dLobe, 0.14f);
return u_d;
}
fn u_sdMainplate2D(st__a0: vec2f) -> f32 {
var u_xz: vec2f = st__a0;
var u_d: f32 = (length(u_xz) - 1.24f);
var u_dNotch: f32 = (length((u_xz - vec2f((-1.26f), 0.0f))) - 0.12f);
u_d = u_smax(u_d, (-u_dNotch), 0.03f);
return u_d;
}
fn u_mapMainplate(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_d2d: f32 = u_sdMainplate2D((u_p).xz);
var u_d: f32 = u_sdExtrudeChamfer(u_d2d, (u_p).y, 0.0f, 0.105f, 0.014f);
var u_rWell: f32 = length(((u_p).xz - u_C_WELL));
var u_dWell: f32 = max((u_rWell - 0.23f), (-((u_p).y - 0.055f)));
var u_dWellChamfer: f32 = (((-(u_rWell - 0.23f)) + ((u_p).y - 0.105f)) * 0.70710678f);
u_dWell = min(u_dWell, ((-u_dWellChamfer) + 0.012f));
u_d = max(u_d, (-u_dWell));
return u_d;
}
fn u_mapBridge(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_d2d: f32 = u_sdBridge2D((u_p).xz);
var u_d: f32 = u_sdExtrudeChamfer(u_d2d, (u_p).y, 0.095f, 0.225f, 0.030f);
var u_rJ: f32 = length(((u_p).xz - u_C_JEWEL));
var u_dJ: f32 = max((u_rJ - 0.188f), (-((u_p).y - 0.150f)));
var u_dJBevel: f32 = ((((u_rJ - 0.188f) - ((u_p).y - 0.225f)) * 0.70710678f) - 0.018f);
u_d = max(u_d, (-max(u_dJ, u_dJBevel)));
var u_rS1: f32 = length(((u_p).xz - u_C_SCREW1));
var u_dS1: f32 = max((u_rS1 - 0.158f), (-((u_p).y - 0.155f)));
var u_dS1Bevel: f32 = ((((u_rS1 - 0.158f) - ((u_p).y - 0.225f)) * 0.70710678f) - 0.012f);
u_d = max(u_d, (-max(u_dS1, u_dS1Bevel)));
var u_rS2: f32 = length(((u_p).xz - u_C_SCREW2));
var u_dS2: f32 = max((u_rS2 - 0.105f), (-((u_p).y - 0.165f)));
var u_dS2Bevel: f32 = ((((u_rS2 - 0.105f) - ((u_p).y - 0.225f)) * 0.70710678f) - 0.010f);
u_d = max(u_d, (-max(u_dS2, u_dS2Bevel)));
return u_d;
}
fn u_mapGoldChaton(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_q: vec2f = ((u_p).xz - u_C_JEWEL);
var u_r: f32 = length(u_q);
var u_dOuter: f32 = (u_r - 0.174f);
var u_dInner: f32 = (0.114f - u_r);
var u_d2d: f32 = max(u_dOuter, u_dInner);
var u_dRing: f32 = u_sdExtrudeChamfer(u_d2d, (u_p).y, 0.148f, 0.214f, 0.011f);
var u_tor: vec2f = vec2f((u_r - 0.144f), ((u_p).y - 0.207f));
var u_dLip: f32 = (length(u_tor) - 0.014f);
return u_smin(u_dRing, u_dLip, 0.008f);
}
fn u_mapRuby(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_q: vec2f = ((u_p).xz - u_C_JEWEL);
var u_r: f32 = length(u_q);
var u_dCyl: f32 = u_sdExtrudeChamfer((u_r - 0.116f), (u_p).y, 0.148f, 0.204f, 0.016f);
var u_dBowl: f32 = (length(vec3f((u_q).x, (((u_p).y - 0.260f) * 1.15f), (u_q).y)) - 0.088f);
var u_dRuby: f32 = max(u_dCyl, (-u_dBowl));
var u_dBore: f32 = (0.030f - u_r);
u_dRuby = max(u_dRuby, u_dBore);
return u_dRuby;
}
fn u_mapPivot(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_q: vec2f = ((u_p).xz - u_C_JEWEL);
var u_r: f32 = length(u_q);
return u_sdExtrudeChamfer((u_r - 0.025f), (u_p).y, 0.140f, 0.194f, 0.006f);
}
fn u_mapScrewSingle(st__a0: vec3f, st__a1: vec2f, st__a2: f32, st__a3: f32, st__a4: f32, st__a5: f32) -> f32 {
var u_p: vec3f = st__a0;
var u_c: vec2f = st__a1;
var u_radius: f32 = st__a2;
var u_yBase: f32 = st__a3;
var u_yTop: f32 = st__a4;
var u_angle: f32 = st__a5;
var u_q: vec2f = (((u_p).xz - u_c) * u_rot2(u_angle));
var u_r: f32 = length(u_q);
var u_dHead: f32 = u_sdExtrudeChamfer((u_r - u_radius), (u_p).y, u_yBase, u_yTop, (u_radius * 0.14f));
var u_dDome: f32 = (length(vec3f((u_q).x, (((u_p).y - (u_yTop - (u_radius * 2.2f))) * 1.0f), (u_q).y)) - (u_radius * 2.24f));
u_dHead = max(u_dHead, u_dDome);
var u_slotHalfW: f32 = (u_radius * 0.145f);
var u_slotDepth: f32 = 0.030f;
var u_dSlotBox: f32 = max((abs((u_q).y) - u_slotHalfW), (-((u_p).y - (u_yTop - u_slotDepth))));
var u_dSlotBevel: f32 = ((((abs((u_q).y) - u_slotHalfW) - ((u_p).y - u_yTop)) * 0.70710678f) - 0.005f);
var u_dSlot: f32 = max(u_dSlotBox, u_dSlotBevel);
return max(u_dHead, (-u_dSlot));
}
fn u_mapBluedScrews(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_s1: f32 = u_mapScrewSingle(u_p, u_C_SCREW1, 0.142f, 0.150f, 0.232f, 0.58f);
var u_s2: f32 = u_mapScrewSingle(u_p, u_C_SCREW2, 0.092f, 0.160f, 0.228f, (-0.82f));
return min(u_s1, u_s2);
}
fn u_mapBrassWheel(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_q: vec2f = ((u_p).xz - u_C_WELL);
var u_r: f32 = length(u_q);
var u_ang: f32 = (atan2((u_q).y, (u_q).x) + (u_iTime * 0.18f));
var u_teeth: f32 = (0.009f * st__smoothstep_f32((-0.2f), 0.6f, cos((u_ang * 18.0f))));
var u_dRim: f32 = max((u_r - (0.195f + u_teeth)), (0.132f - u_r));
var u_dHub: f32 = (u_r - 0.056f);
var u_qs: vec2f = (u_q * u_rot2((u_iTime * 0.18f)));
var u_dSpoke: f32 = (min(abs((u_qs).x), abs((u_qs).y)) - 0.016f);
u_dSpoke = max(u_dSpoke, (u_r - 0.16f));
var u_d2d: f32 = min(min(u_dRim, u_dHub), u_dSpoke);
return u_sdExtrudeChamfer(u_d2d, (u_p).y, 0.052f, 0.088f, 0.005f);
}
fn u_mapHero(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_d: f32 = u_mapMainplate(u_p);
u_d = min(u_d, u_mapBridge(u_p));
u_d = min(u_d, u_mapGoldChaton(u_p));
u_d = min(u_d, u_mapRuby(u_p));
u_d = min(u_d, u_mapPivot(u_p));
u_d = min(u_d, u_mapBluedScrews(u_p));
u_d = min(u_d, u_mapBrassWheel(u_p));
return u_d;
}
fn u_mapScene(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
return min(u_mapHero(u_p), (u_p).y);
}
fn u_calcNormal(st__a0: vec3f) -> vec3f {
var u_p: vec3f = st__a0;
const u_e: f32 = 0.00045f;
const u_k: vec2f = vec2f(1.0f, (-1.0f));
return normalize((((((u_k).xyy * u_mapScene((u_p + ((u_k).xyy * st__rt_f32(u_e))))) + ((u_k).yyx * u_mapScene((u_p + ((u_k).yyx * st__rt_f32(u_e)))))) + ((u_k).yxy * u_mapScene((u_p + ((u_k).yxy * st__rt_f32(u_e)))))) + ((u_k).xxx * u_mapScene((u_p + ((u_k).xxx * st__rt_f32(u_e)))))));
}
fn u_calcSoftShadow(st__a0: vec3f, st__a1: vec3f, st__a2: f32) -> f32 {
var u_ro: vec3f = st__a0;
var u_rd: vec3f = st__a1;
var u_k: f32 = st__a2;
var u_res: f32 = 1.0f;
var u_t: f32 = 0.025f;
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 48i))) { break; }
{
{
var u_h: f32 = u_mapHero((u_ro + (u_rd * u_t)));
if ((u_h < 0.0005f)) {
return 0.0f;
}
u_res = min(u_res, ((u_k * u_h) / u_t));
u_t = (u_t + max(u_h, 0.015f));
if ((u_t > 4.5f)) {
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
var u_i: i32 = 0i;
loop {
if (!((u_i < 5i))) { break; }
{
{
var u_h: f32 = (0.012f + (0.045f * f32(u_i)));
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
return min(max((1.0f - (2.6f * u_occ)), 0.15f), 1.0f);
}
fn u_identifyMaterial(st__a0: vec3f, st__a1: vec3f, st__a2: bool) -> i32 {
var u_p: vec3f = st__a0;
var u_N: vec3f = st__a1;
var u_isBench: bool = st__a2;
if (u_isBench) {
return u_MAT_BENCH;
}
var u_dMain: f32 = u_mapMainplate(u_p);
var u_dBrdg: f32 = u_mapBridge(u_p);
var u_dChat: f32 = u_mapGoldChaton(u_p);
var u_dRuby: f32 = u_mapRuby(u_p);
var u_dPiv: f32 = u_mapPivot(u_p);
var u_dScrew: f32 = u_mapBluedScrews(u_p);
var u_dWheel: f32 = u_mapBrassWheel(u_p);
var u_dMin: f32 = u_dMain;
var u_mat: i32 = u_MAT_MAINPLATE;
if ((u_dBrdg < u_dMin)) {
{
u_dMin = u_dBrdg;
u_mat = u_MAT_BRIDGE_TOP;
}
}
if ((u_dChat < u_dMin)) {
{
u_dMin = u_dChat;
u_mat = u_MAT_GOLD_CHATON;
}
}
if ((u_dRuby < u_dMin)) {
{
u_dMin = u_dRuby;
u_mat = u_MAT_RUBY;
}
}
if ((u_dPiv < u_dMin)) {
{
u_dMin = u_dPiv;
u_mat = u_MAT_ANGLAGE;
}
}
if ((u_dScrew < u_dMin)) {
{
u_dMin = u_dScrew;
u_mat = u_MAT_BLUED_STEEL;
}
}
if ((u_dWheel < u_dMin)) {
{
u_dMin = u_dWheel;
u_mat = u_MAT_BRASS_WHEEL;
}
}
if ((u_mat == u_MAT_BRIDGE_TOP)) {
{
if ((((u_N).y < 0.965f) | ((u_p).y < 0.219f))) {
{
u_mat = u_MAT_ANGLAGE;
}
}
}
} else {
if ((u_mat == u_MAT_MAINPLATE)) {
{
if ((((u_N).y < 0.965f) | ((u_p).y < 0.099f))) {
{
u_mat = u_MAT_ANGLAGE;
}
}
}
}
}
return u_mat;
}
fn u_evalPerlage(st__a0: vec2f, st__a1: f32, st__a2: f32) -> t_PerlageData {
var u_uv: vec2f = st__a0;
var u_openAmount: f32 = st__a1;
var u_scaleMul: f32 = st__a2;
var u_pitch: f32 = (mix(0.145f, 0.340f, min(max(u_openAmount, 0.0f), 1.0f)) * u_scaleMul);
var u_dx: f32 = u_pitch;
var u_dy: f32 = (u_pitch * 0.72f);
var u_rosetteR: f32 = (u_pitch * mix(0.74f, 0.78f, u_openAmount));
var u_fwUV: f32 = max(length(fwidth(u_uv)), 0.00055f);
var u_aaEdge: f32 = max((u_fwUV * 1.35f), 0.0007f);
var u_rowF: f32 = floor(((u_uv).y / u_dy));
var u_baseY: i32 = i32(u_rowF);
var u_outP: t_PerlageData;
u_outP.u_tangent2D = vec2f(1.0f, 0.0f);
u_outP.u_radial2D = vec2f(0.0f, 1.0f);
u_outP.u_rNorm = 0.5f;
u_outP.u_grooveSlope = 0.0f;
u_outP.u_edgeLip = 0.0f;
u_outP.u_centerDimple = 0.0f;
u_outP.u_cellTone = 0.5f;
u_outP.u_rosetteMask = 0.0f;
var u_grooveCycles: f32 = mix(15.0f, 22.0f, u_openAmount);
{
var u_iy: i32 = (-1i);
loop {
if (!((u_iy <= 2i))) { break; }
{
{
var u_gy: i32 = (u_baseY + u_iy);
var u_rowShift: f32 = select(0.0f, (0.5f * u_dx), (st__mod_f32(f32(u_gy), 2.0f) > 0.5f));
var u_baseX: i32 = i32(floor((((u_uv).x - u_rowShift) / u_dx)));
{
var u_ix: i32 = (-1i);
loop {
if (!((u_ix <= 2i))) { break; }
{
{
var u_gx: i32 = (u_baseX + u_ix);
var u_gid: vec2f = vec2f(f32(u_gx), f32(u_gy));
var u_rnd: vec2f = u_hash22((u_gid + vec2f(17.3f, 41.7f)));
var u_jitter: vec2f = (((u_rnd - 0.5f) * u_pitch) * 0.022f);
var u_center: vec2f = (vec2f((((f32(u_gx) + 0.5f) * u_dx) + u_rowShift), ((f32(u_gy) + 0.5f) * u_dy)) + u_jitter);
var u_rel: vec2f = (u_uv - u_center);
var u_dist: f32 = length(u_rel);
var u_rNorm: f32 = (u_dist / u_rosetteR);
if ((u_rNorm < 1.12f)) {
{
var u_cov: f32 = (1.0f - st__smoothstep_f32((u_rosetteR - u_aaEdge), (u_rosetteR + u_aaEdge), u_dist));
if ((u_cov > 0.001f)) {
{
var u_radDir: vec2f = select(vec2f(1.0f, 0.0f), (u_rel / u_dist), (u_dist > 1e-5f));
var u_tanDir: vec2f = vec2f((-(u_radDir).y), (u_radDir).x);
var u_phase: f32 = (((u_rNorm * u_grooveCycles) * u_TAU) + ((u_rnd).x * u_TAU));
var u_cyclesPerPx: f32 = ((u_fwUV / u_rosetteR) * u_grooveCycles);
var u_grooveFade: f32 = (1.0f - st__smoothstep_f32(0.28f, 0.95f, u_cyclesPerPx));
var u_fineFade: f32 = (1.0f - st__smoothstep_f32(0.18f, 0.65f, (u_cyclesPerPx * 2.1f)));
var u_g1: f32 = (cos(u_phase) * u_grooveFade);
var u_g2: f32 = ((cos(((u_phase * 2.13f) + ((u_rnd).y * 5.0f))) * 0.42f) * u_fineFade);
var u_ang: f32 = atan2((u_rel).y, (u_rel).x);
var u_gritMod: f32 = (0.72f + (0.28f * sin((((u_ang * 3.0f) + ((u_rnd).x * 12.0f)) + (u_rNorm * 7.0f)))));
var u_gSlope: f32 = ((u_g1 + u_g2) * u_gritMod);
var u_rimBand: f32 = exp((-pow(((u_rNorm - 0.955f) / max(0.032f, ((u_aaEdge / u_rosetteR) * 1.4f))), 2.0f)));
var u_dimple: f32 = exp((-pow((u_rNorm / 0.11f), 2.0f)));
var u_tone: f32 = (0.88f + (0.24f * (u_rnd).y));
u_outP.u_tangent2D = normalize(mix(u_outP.u_tangent2D, u_tanDir, vec2f(u_cov)));
u_outP.u_radial2D = normalize(mix(u_outP.u_radial2D, u_radDir, vec2f(u_cov)));
u_outP.u_rNorm = mix(u_outP.u_rNorm, min(max(u_rNorm, 0.0f), 1.0f), u_cov);
u_outP.u_grooveSlope = mix(u_outP.u_grooveSlope, u_gSlope, u_cov);
u_outP.u_edgeLip = mix(u_outP.u_edgeLip, u_rimBand, u_cov);
u_outP.u_centerDimple = mix(u_outP.u_centerDimple, u_dimple, u_cov);
u_outP.u_cellTone = mix(u_outP.u_cellTone, u_tone, u_cov);
u_outP.u_rosetteMask = max(u_outP.u_rosetteMask, u_cov);
}
}
}
}
}
}
continuing {
u_ix = (u_ix + 1i);
}
}
}
}
}
continuing {
u_iy = (u_iy + 1i);
}
}
}
return u_outP;
}
fn u_sampleStudioEnv(st__a0: vec3f, st__a1: i32) -> vec3f {
var u_dir: vec3f = st__a0;
var u_lightMode: i32 = st__a1;
var u_d: vec3f = normalize(u_dir);
var u_y: f32 = (u_d).y;
var u_env: vec3f = mix(vec3f(0.035f, 0.038f, 0.044f), vec3f(0.085f, 0.090f, 0.100f), vec3f(st__smoothstep_f32((-0.2f), 0.65f, u_y)));
if ((u_lightMode == 1i)) {
{
u_env = vec3f(mix(0.040f, 0.095f, st__smoothstep_f32((-0.2f), 0.65f, u_y)));
}
}
var u_sb1Dir: vec3f = normalize(vec3f(0.28f, 0.82f, 0.42f));
if ((u_lightMode == 2i)) {
u_sb1Dir = normalize(vec3f(0.86f, 0.28f, 0.38f));
}
if ((u_lightMode == 3i)) {
u_sb1Dir = normalize(vec3f((-0.18f), 0.46f, (-0.86f)));
}
var u_sb1Dot: f32 = dot(u_d, u_sb1Dir);
var u_sb1: f32 = st__smoothstep_f32(0.68f, 0.94f, u_sb1Dot);
var u_sb1Core: f32 = st__smoothstep_f32(0.88f, 0.985f, u_sb1Dot);
var u_sb2Dir: vec3f = normalize(vec3f((-0.76f), 0.46f, (-0.45f)));
if ((u_lightMode == 2i)) {
u_sb2Dir = normalize(vec3f((-0.82f), 0.22f, (-0.52f)));
}
if ((u_lightMode == 3i)) {
u_sb2Dir = normalize(vec3f(0.32f, 0.72f, 0.60f));
}
var u_sb2: f32 = st__smoothstep_f32(0.72f, 0.95f, dot(u_d, u_sb2Dir));
var u_cKey: vec3f = vec3f(1.04f, 0.99f, 0.93f);
var u_cRim: vec3f = vec3f(0.86f, 0.94f, 1.06f);
if ((u_lightMode == 1i)) {
{
u_cKey = vec3f(1.0f);
u_cRim = vec3f(1.0f);
}
} else {
if ((u_lightMode == 2i)) {
{
u_cKey = vec3f(1.08f, 0.96f, 0.84f);
u_cRim = vec3f(0.78f, 0.88f, 1.05f);
}
} else {
if ((u_lightMode == 3i)) {
{
u_cKey = vec3f(1.05f, 1.02f, 0.98f);
u_cRim = vec3f(0.92f, 0.95f, 1.02f);
}
}
}
}
var u_keyGain: f32 = select(2.6f, 2.5f, (u_lightMode == 3i));
var u_rimGain: f32 = select(1.65f, 1.15f, (u_lightMode == 3i));
u_env = (u_env + (u_cKey * ((u_sb1 * 1.15f) + (u_sb1Core * u_keyGain))));
u_env = (u_env + (u_cRim * (u_sb2 * u_rimGain)));
var u_horizonStrip: f32 = (exp((-pow(((u_y - 0.14f) * 9.5f), 2.0f))) * (0.45f + (0.55f * st__smoothstep_f32((-0.2f), 0.8f, sin(((atan2((u_d).z, (u_d).x) * 2.0f) + 0.8f))))));
var u_stripCol: vec3f = select(vec3f(0.52f, 0.56f, 0.62f), vec3f(0.55f), (u_lightMode == 1i));
u_env = (u_env + (u_stripCol * u_horizonStrip));
var u_flag1: f32 = st__smoothstep_f32(0.74f, 0.90f, dot(u_d, normalize(vec3f((-0.35f), 0.52f, 0.78f))));
var u_flag2: f32 = st__smoothstep_f32(0.78f, 0.92f, dot(u_d, normalize(vec3f(0.78f, 0.42f, (-0.45f)))));
var u_negFill: f32 = max(u_flag1, u_flag2);
u_env = (u_env * mix(1.0f, 0.14f, u_negFill));
return u_env;
}
fn u_fresnelSchlick(st__a0: f32, st__a1: vec3f) -> vec3f {
var u_cosTheta: f32 = st__a0;
var u_F0: vec3f = st__a1;
return (u_F0 + ((1.0f - u_F0) * pow(min(max((1.0f - u_cosTheta), 0.0f), 1.0f), 5.0f)));
}
fn u_D_GGX_Aniso(st__a0: f32, st__a1: f32, st__a2: f32, st__a3: f32, st__a4: f32) -> f32 {
var u_NoH: f32 = st__a0;
var u_ToH: f32 = st__a1;
var u_BoH: f32 = st__a2;
var u_ax: f32 = st__a3;
var u_ay: f32 = st__a4;
var u_a2: f32 = (u_ax * u_ay);
var u_v: vec3f = vec3f((u_ay * u_ToH), (u_ax * u_BoH), (u_a2 * u_NoH));
var u_v2: f32 = dot(u_v, u_v);
var u_w2: f32 = (u_a2 / max(u_v2, 1e-6f));
return (((u_a2 * u_w2) * u_w2) / u_PI);
}
fn u_V_SmithGGX_Aniso(st__a0: f32, st__a1: f32, st__a2: f32, st__a3: f32, st__a4: f32, st__a5: f32, st__a6: f32, st__a7: f32) -> f32 {
var u_NoV: f32 = st__a0;
var u_NoL: f32 = st__a1;
var u_ToV: f32 = st__a2;
var u_BoV: f32 = st__a3;
var u_ToL: f32 = st__a4;
var u_BoL: f32 = st__a5;
var u_ax: f32 = st__a6;
var u_ay: f32 = st__a7;
var u_lambdaV: f32 = (u_NoL * length(vec3f((u_ax * u_ToV), (u_ay * u_BoV), u_NoV)));
var u_lambdaL: f32 = (u_NoV * length(vec3f((u_ax * u_ToL), (u_ay * u_BoL), u_NoL)));
return (0.5f / max((u_lambdaV + u_lambdaL), 1e-5f));
}
fn u_evalAnisoSpecular(st__a0: vec3f, st__a1: vec3f, st__a2: vec3f, st__a3: vec3f, st__a4: vec3f, st__a5: vec3f, st__a6: f32, st__a7: f32) -> vec3f {
var u_N: vec3f = st__a0;
var u_V: vec3f = st__a1;
var u_L: vec3f = st__a2;
var u_T: vec3f = st__a3;
var u_B: vec3f = st__a4;
var u_F0: vec3f = st__a5;
var u_alphaT: f32 = st__a6;
var u_alphaB: f32 = st__a7;
var u_H: vec3f = normalize((u_V + u_L));
var u_NoV: f32 = max(dot(u_N, u_V), 0.001f);
var u_NoL: f32 = max(dot(u_N, u_L), 0.0f);
if ((u_NoL <= 0.0f)) {
return vec3f(0.0f);
}
var u_NoH: f32 = max(dot(u_N, u_H), 0.0f);
var u_VoH: f32 = max(dot(u_V, u_H), 0.0f);
var u_ToH: f32 = dot(u_T, u_H);
var u_BoH: f32 = dot(u_B, u_H);
var u_ToV: f32 = dot(u_T, u_V);
var u_BoV: f32 = dot(u_B, u_V);
var u_ToL: f32 = dot(u_T, u_L);
var u_BoL: f32 = dot(u_B, u_L);
var u_D: f32 = u_D_GGX_Aniso(u_NoH, u_ToH, u_BoH, u_alphaT, u_alphaB);
var u_G: f32 = u_V_SmithGGX_Aniso(u_NoV, u_NoL, u_ToV, u_BoV, u_ToL, u_BoL, u_alphaT, u_alphaB);
var u_F: vec3f = u_fresnelSchlick(u_VoH, u_F0);
return (((u_D * u_G) * u_F) * u_NoL);
}
fn u_evalIsoSpecular(st__a0: vec3f, st__a1: vec3f, st__a2: vec3f, st__a3: vec3f, st__a4: f32) -> vec3f {
var u_N: vec3f = st__a0;
var u_V: vec3f = st__a1;
var u_L: vec3f = st__a2;
var u_F0: vec3f = st__a3;
var u_rough: f32 = st__a4;
var u_a: f32 = max((u_rough * u_rough), 0.0018f);
var u_H: vec3f = normalize((u_V + u_L));
var u_NoV: f32 = max(dot(u_N, u_V), 0.001f);
var u_NoL: f32 = max(dot(u_N, u_L), 0.0f);
if ((u_NoL <= 0.0f)) {
return vec3f(0.0f);
}
var u_NoH: f32 = max(dot(u_N, u_H), 0.0f);
var u_VoH: f32 = max(dot(u_V, u_H), 0.0f);
var u_a2: f32 = (u_a * u_a);
var u_dDen: f32 = (((u_NoH * u_NoH) * (u_a2 - 1.0f)) + 1.0f);
var u_D: f32 = (u_a2 / max(((u_PI * u_dDen) * u_dDen), 1e-6f));
var u_k: f32 = (((u_rough + 1.0f) * (u_rough + 1.0f)) * 0.125f);
var u_gV: f32 = (u_NoV / ((u_NoV * (1.0f - u_k)) + u_k));
var u_gL: f32 = (u_NoL / ((u_NoL * (1.0f - u_k)) + u_k));
var u_F: vec3f = u_fresnelSchlick(u_VoH, u_F0);
return ((((u_D * u_gV) * u_gL) * u_F) / max((4.0f * u_NoV), 1e-4f));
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
fn u_getStudioLights(st__a0: i32, u_keyDir: ptr<function, vec3f>, u_keyCol: ptr<function, vec3f>, u_fillDir: ptr<function, vec3f>, u_fillCol: ptr<function, vec3f>, u_rimDir: ptr<function, vec3f>, u_rimCol: ptr<function, vec3f>) {
var u_lightMode: i32 = st__a0;
if ((u_lightMode == 0i)) {
{
(*u_keyDir) = normalize(vec3f(0.46f, 0.78f, 0.42f));
(*u_keyCol) = vec3f(2.85f, 2.74f, 2.60f);
(*u_fillDir) = normalize(vec3f((-0.72f), 0.54f, 0.44f));
(*u_fillCol) = vec3f(0.95f, 1.02f, 1.14f);
(*u_rimDir) = normalize(vec3f((-0.34f), 0.48f, (-0.81f)));
(*u_rimCol) = vec3f(1.65f, 1.72f, 1.85f);
}
} else {
if ((u_lightMode == 1i)) {
{
(*u_keyDir) = normalize(vec3f(0.46f, 0.78f, 0.42f));
(*u_keyCol) = vec3f(2.80f);
(*u_fillDir) = normalize(vec3f((-0.72f), 0.54f, 0.44f));
(*u_fillCol) = vec3f(1.02f);
(*u_rimDir) = normalize(vec3f((-0.34f), 0.48f, (-0.81f)));
(*u_rimCol) = vec3f(1.70f);
}
} else {
if ((u_lightMode == 2i)) {
{
(*u_keyDir) = normalize(vec3f(0.88f, 0.25f, 0.40f));
(*u_keyCol) = vec3f(3.45f, 3.10f, 2.72f);
(*u_fillDir) = normalize(vec3f((-0.82f), 0.26f, (-0.50f)));
(*u_fillCol) = vec3f(0.88f, 0.98f, 1.15f);
(*u_rimDir) = normalize(vec3f((-0.20f), 0.62f, (-0.76f)));
(*u_rimCol) = vec3f(1.25f, 1.30f, 1.40f);
}
} else {
{
(*u_keyDir) = normalize(vec3f((-0.22f), 0.42f, (-0.88f)));
(*u_keyCol) = vec3f(2.35f, 2.30f, 2.22f);
(*u_fillDir) = normalize(vec3f(0.55f, 0.64f, 0.54f));
(*u_fillCol) = vec3f(0.88f, 0.90f, 0.96f);
(*u_rimDir) = normalize(vec3f((-0.78f), 0.36f, (-0.50f)));
(*u_rimCol) = vec3f(1.25f, 1.30f, 1.40f);
}
}
}
}
}
fn u_shadeSurface(st__a0: vec3f, st__a1: vec3f, st__a2: vec3f, st__a3: bool) -> vec3f {
var u_p: vec3f = st__a0;
var u_N: vec3f = st__a1;
var u_V: vec3f = st__a2;
var u_isBench: bool = st__a3;
var u_mat: i32 = u_identifyMaterial(u_p, u_N, u_isBench);
var u_keyDir: vec3f;
var u_keyCol: vec3f;
var u_fillDir: vec3f;
var u_fillCol: vec3f;
var u_rimDir: vec3f;
var u_rimCol: vec3f;
var st__t0: vec3f = u_keyDir;
var st__t1: vec3f = u_keyCol;
var st__t2: vec3f = u_fillDir;
var st__t3: vec3f = u_fillCol;
var st__t4: vec3f = u_rimDir;
var st__t5: vec3f = u_rimCol;
u_getStudioLights(u_uLightMode, &st__t0, &st__t1, &st__t2, &st__t3, &st__t4, &st__t5);
u_keyDir = st__t0;
u_keyCol = st__t1;
u_fillDir = st__t2;
u_fillCol = st__t3;
u_rimDir = st__t4;
u_rimCol = st__t5;
var u_shKey: f32 = u_calcSoftShadow((u_p + (u_N * 0.014f)), u_keyDir, 10.0f);
var u_shRim: f32 = u_calcSoftShadow((u_p + (u_N * 0.014f)), u_rimDir, 8.0f);
var u_ao: f32 = u_calcAO(u_p, u_N);
if ((u_mat == u_MAT_BENCH)) {
{
var u_grain1: f32 = u_valueNoise(((u_p).xz * 26.0f));
var u_grain2: f32 = u_valueNoise((((u_p).xz * 82.0f) + 7.3f));
var u_micro: f32 = ((u_grain1 * 0.6f) + (u_grain2 * 0.4f));
var u_baseCol: vec3f = select((vec3f(0.038f, 0.041f, 0.048f) + (vec3f(0.010f, 0.011f, 0.013f) * u_micro)), vec3f((0.042f + (0.012f * u_micro))), (u_uLightMode == 1i));
var u_distC: f32 = length((u_p).xz);
var u_spot: f32 = exp((((-u_distC) * u_distC) * 0.14f));
var u_benchN: vec3f = normalize((u_N + vec3f(((u_grain1 - 0.5f) * 0.025f), 0.0f, ((u_grain2 - 0.5f) * 0.025f))));
var u_rough: f32 = (0.48f + (0.12f * u_micro));
var u_F0: vec3f = vec3f(0.045f);
var u_col: vec3f = vec3f(0.0f);
u_col = (u_col + (((((u_baseCol / u_PI) * max(dot(u_benchN, u_keyDir), 0.0f)) + u_evalIsoSpecular(u_benchN, u_V, u_keyDir, u_F0, u_rough)) * u_keyCol) * u_shKey));
u_col = (u_col + ((((u_baseCol / u_PI) * max(dot(u_benchN, u_fillDir), 0.0f)) + (u_evalIsoSpecular(u_benchN, u_V, u_fillDir, u_F0, u_rough) * 0.6f)) * u_fillCol));
u_col = (u_col + (((((u_baseCol / u_PI) * max(dot(u_benchN, u_rimDir), 0.0f)) + u_evalIsoSpecular(u_benchN, u_V, u_rimDir, u_F0, u_rough)) * u_rimCol) * u_shRim));
var u_R: vec3f = reflect((-u_V), u_benchN);
var u_envRefl: vec3f = u_sampleStudioEnv(u_R, u_uLightMode);
var u_Fenv: vec3f = u_fresnelSchlick(max(dot(u_benchN, u_V), 0.0f), u_F0);
u_col = (u_col + (((u_envRefl * u_Fenv) * 0.35f) * u_ao));
u_col = (u_col + ((u_baseCol * (0.28f + (0.25f * u_spot))) * u_ao));
var u_contact: f32 = st__smoothstep_f32(0.0f, 0.18f, max((length((u_p).xz) - 1.20f), 0.0f));
u_col = (u_col * mix(0.45f, 1.0f, u_contact));
return u_col;
}
}
if (((u_mat == u_MAT_BRIDGE_TOP) | (u_mat == u_MAT_MAINPLATE))) {
{
var u_scaleMul: f32 = select(1.0f, 0.78f, (u_mat == u_MAT_MAINPLATE));
var u_perl: t_PerlageData = u_evalPerlage((u_p).xz, u_uOpen, u_scaleMul);
var u_F0: vec3f = select(vec3f(0.76f, 0.775f, 0.805f), vec3f(0.77f, 0.77f, 0.77f), (u_uLightMode == 1i));
u_F0 = (u_F0 * u_perl.u_cellTone);
u_F0 = (u_F0 * ((1.0f - (0.07f * u_perl.u_edgeLip)) - (0.05f * u_perl.u_centerDimple)));
var u_T: vec3f = normalize(vec3f((u_perl.u_tangent2D).x, 0.0f, (u_perl.u_tangent2D).y));
u_T = normalize((u_T - (u_N * dot(u_T, u_N))));
var u_B: vec3f = normalize(cross(u_N, u_T));
var u_grooveAmp: f32 = mix(0.065f, 0.115f, u_uOpen);
var u_Np: vec3f = normalize((u_N + (u_B * ((u_perl.u_grooveSlope * u_grooveAmp) + (u_perl.u_edgeLip * 0.085f)))));
u_T = normalize((u_T - (u_Np * dot(u_T, u_Np))));
u_B = normalize(cross(u_Np, u_T));
var u_alphaT: f32 = (mix(0.065f, 0.052f, u_uOpen) + (u_perl.u_centerDimple * 0.08f));
var u_alphaB: f32 = (mix(0.36f, 0.44f, u_uOpen) - (u_perl.u_centerDimple * 0.14f));
var u_col: vec3f = vec3f(0.0f);
u_col = (u_col + (((u_evalAnisoSpecular(u_Np, u_V, u_keyDir, u_T, u_B, u_F0, u_alphaT, u_alphaB) * u_keyCol) * u_shKey) * 0.92f));
u_col = (u_col + ((u_evalAnisoSpecular(u_Np, u_V, u_fillDir, u_T, u_B, u_F0, u_alphaT, u_alphaB) * u_fillCol) * 0.88f));
u_col = (u_col + (((u_evalAnisoSpecular(u_Np, u_V, u_rimDir, u_T, u_B, u_F0, u_alphaT, u_alphaB) * u_rimCol) * u_shRim) * 0.90f));
var u_anisoDir: vec3f = cross(u_T, u_V);
var u_anisoN: vec3f = normalize(cross(u_anisoDir, u_T));
var u_bendAmt: f32 = min(max((u_alphaB * 0.85f), 0.0f), 0.55f);
var u_bentN: vec3f = normalize(mix(u_Np, u_anisoN, vec3f(u_bendAmt)));
var u_R0: vec3f = reflect((-u_V), u_bentN);
var u_R1: vec3f = normalize((u_R0 + (u_B * 0.16f)));
var u_R2: vec3f = normalize((u_R0 - (u_B * 0.16f)));
var u_envCol: vec3f = (((u_sampleStudioEnv(u_R0, u_uLightMode) * 0.50f) + (u_sampleStudioEnv(u_R1, u_uLightMode) * 0.25f)) + (u_sampleStudioEnv(u_R2, u_uLightMode) * 0.25f));
var u_Fenv: vec3f = u_fresnelSchlick(max(dot(u_Np, u_V), 0.0f), u_F0);
var u_Hkey: vec3f = normalize((u_V + u_keyDir));
var u_ringAlign: f32 = (1.0f - abs(dot(u_T, u_Hkey)));
var u_ringGlow: f32 = pow(min(max(u_ringAlign, 0.0f), 1.0f), mix(10.0f, 14.0f, u_uOpen));
var u_radialProfile: f32 = (st__smoothstep_f32(0.06f, 0.25f, u_perl.u_rNorm) * (1.0f - (0.25f * st__smoothstep_f32(0.82f, 1.0f, u_perl.u_rNorm))));
u_col = (u_col + (((u_envCol * u_Fenv) * (0.64f + ((0.28f * u_ringGlow) * u_radialProfile))) * u_ao));
u_col = (u_col + (((u_F0 * u_perl.u_edgeLip) * ((0.12f * u_shKey) + 0.06f)) * u_ao));
u_col = (u_col + ((u_F0 * 0.055f) * u_ao));
return u_col;
}
}
if ((u_mat == u_MAT_ANGLAGE)) {
{
var u_F0: vec3f = select(vec3f(0.82f, 0.84f, 0.87f), vec3f(0.84f), (u_uLightMode == 1i));
var u_rough: f32 = 0.055f;
var u_R: vec3f = reflect((-u_V), u_N);
var u_env: vec3f = u_sampleStudioEnv(u_R, u_uLightMode);
var u_Fenv: vec3f = u_fresnelSchlick(max(dot(u_N, u_V), 0.0f), u_F0);
var u_col: vec3f = vec3f(0.0f);
u_col = (u_col + ((u_evalIsoSpecular(u_N, u_V, u_keyDir, u_F0, u_rough) * u_keyCol) * u_shKey));
u_col = (u_col + (u_evalIsoSpecular(u_N, u_V, u_fillDir, u_F0, u_rough) * u_fillCol));
u_col = (u_col + ((u_evalIsoSpecular(u_N, u_V, u_rimDir, u_F0, u_rough) * u_rimCol) * u_shRim));
u_col = (u_col + (((u_env * u_Fenv) * 0.92f) * u_ao));
u_col = (u_col + ((u_F0 * 0.035f) * u_ao));
return u_col;
}
}
if ((u_mat == u_MAT_GOLD_CHATON)) {
{
var u_F0: vec3f = vec3f(1.00f, 0.78f, 0.34f);
var u_q: vec2f = ((u_p).xz - u_C_JEWEL);
var u_r: f32 = length(u_q);
var u_lathe: f32 = (sin((u_r * 420.0f)) * (1.0f - st__smoothstep_f32(0.002f, 0.008f, length(fwidth(u_q)))));
var u_radDir: vec3f = select(vec3f(1.0f, 0.0f, 0.0f), normalize(vec3f((u_q).x, 0.0f, (u_q).y)), (u_r > 1e-5f));
var u_Ng: vec3f = normalize((u_N + ((u_radDir * u_lathe) * 0.025f)));
var u_rough: f32 = 0.11f;
var u_R: vec3f = reflect((-u_V), u_Ng);
var u_env: vec3f = u_sampleStudioEnv(u_R, u_uLightMode);
var u_Fenv: vec3f = u_fresnelSchlick(max(dot(u_Ng, u_V), 0.0f), u_F0);
var u_col: vec3f = vec3f(0.0f);
u_col = (u_col + ((u_evalIsoSpecular(u_Ng, u_V, u_keyDir, u_F0, u_rough) * u_keyCol) * u_shKey));
u_col = (u_col + (u_evalIsoSpecular(u_Ng, u_V, u_fillDir, u_F0, u_rough) * u_fillCol));
u_col = (u_col + ((u_evalIsoSpecular(u_Ng, u_V, u_rimDir, u_F0, u_rough) * u_rimCol) * u_shRim));
u_col = (u_col + (((u_env * u_Fenv) * 0.95f) * u_ao));
u_col = (u_col + ((u_F0 * 0.05f) * u_ao));
return u_col;
}
}
if ((u_mat == u_MAT_RUBY)) {
{
var u_F0: vec3f = vec3f(0.077f);
var u_rough: f32 = 0.035f;
var u_NoV: f32 = max(dot(u_N, u_V), 0.0f);
var u_F: vec3f = u_fresnelSchlick(u_NoV, u_F0);
var u_refr: vec3f = refract((-u_V), u_N, (1.0f / 1.77f));
var u_q: vec2f = ((u_p).xz - u_C_JEWEL);
var u_rNorm: f32 = min(max((length(u_q) / 0.115f), 0.0f), 1.0f);
var u_rubyDeep: vec3f = vec3f(0.32f, 0.012f, 0.065f);
var u_rubyBright: vec3f = vec3f(0.95f, 0.055f, 0.240f);
var u_caustic: f32 = pow(min(max(((dot(normalize((-u_refr)), u_keyDir) * 0.5f) + 0.5f), 0.0f), 1.0f), 3.0f);
var u_rimGlow: f32 = st__smoothstep_f32(0.25f, 0.92f, u_rNorm);
var u_internal: vec3f = mix(u_rubyDeep, u_rubyBright, vec3f(((0.35f + ((0.45f * u_caustic) * (0.4f + (0.6f * u_shKey)))) + (0.28f * u_rimGlow))));
u_internal = (u_internal + ((vec3f(0.45f, 0.18f, 0.04f) * pow(u_rimGlow, 2.5f)) * 0.45f));
var u_R: vec3f = reflect((-u_V), u_N);
var u_env: vec3f = u_sampleStudioEnv(u_R, u_uLightMode);
var u_col: vec3f = ((u_internal * (1.0f - u_F)) * (0.55f + (0.45f * u_ao)));
u_col = (u_col + ((u_env * u_F) * 1.15f));
u_col = (u_col + (((u_evalIsoSpecular(u_N, u_V, u_keyDir, u_F0, u_rough) * u_keyCol) * u_shKey) * 1.35f));
u_col = (u_col + (u_evalIsoSpecular(u_N, u_V, u_fillDir, u_F0, u_rough) * u_fillCol));
u_col = (u_col + ((u_evalIsoSpecular(u_N, u_V, u_rimDir, u_F0, u_rough) * u_rimCol) * u_shRim));
return u_col;
}
}
if ((u_mat == u_MAT_BLUED_STEEL)) {
{
var u_NoV: f32 = max(dot(u_N, u_V), 0.0f);
var u_blueCore: vec3f = vec3f(0.08f, 0.22f, 0.66f);
var u_blueGraze: vec3f = vec3f(0.28f, 0.54f, 0.92f);
var u_F0: vec3f = mix(u_blueGraze, u_blueCore, vec3f(pow(u_NoV, 0.65f)));
var u_rough: f32 = 0.075f;
var u_R: vec3f = reflect((-u_V), u_N);
var u_env: vec3f = u_sampleStudioEnv(u_R, u_uLightMode);
var u_Fenv: vec3f = u_fresnelSchlick(u_NoV, u_F0);
var u_col: vec3f = vec3f(0.0f);
u_col = (u_col + (((u_evalIsoSpecular(u_N, u_V, u_keyDir, u_F0, u_rough) * u_keyCol) * u_shKey) * 1.2f));
u_col = (u_col + (u_evalIsoSpecular(u_N, u_V, u_fillDir, u_F0, u_rough) * u_fillCol));
u_col = (u_col + ((u_evalIsoSpecular(u_N, u_V, u_rimDir, u_F0, u_rough) * u_rimCol) * u_shRim));
u_col = (u_col + (((u_env * u_Fenv) * 0.95f) * u_ao));
u_col = (u_col + ((u_blueCore * 0.08f) * u_ao));
return u_col;
}
}
var u_F0: vec3f = vec3f(0.88f, 0.70f, 0.36f);
var u_rough: f32 = 0.18f;
var u_R: vec3f = reflect((-u_V), u_N);
var u_env: vec3f = u_sampleStudioEnv(u_R, u_uLightMode);
var u_Fenv: vec3f = u_fresnelSchlick(max(dot(u_N, u_V), 0.0f), u_F0);
var u_col: vec3f = vec3f(0.0f);
u_col = (u_col + ((u_evalIsoSpecular(u_N, u_V, u_keyDir, u_F0, u_rough) * u_keyCol) * u_shKey));
u_col = (u_col + (u_evalIsoSpecular(u_N, u_V, u_fillDir, u_F0, u_rough) * u_fillCol));
u_col = (u_col + ((u_evalIsoSpecular(u_N, u_V, u_rimDir, u_F0, u_rough) * u_rimCol) * u_shRim));
u_col = (u_col + (((u_env * u_Fenv) * 0.78f) * u_ao));
u_col = (u_col + ((u_F0 * 0.04f) * u_ao));
return u_col;
}
fn u_main() {
var u_uv: vec2f = (((st__fragCoord).xy - (0.5f * ((u_iResolution).xy).xy)) / min(((u_iResolution).xy).x, ((u_iResolution).xy).y));
var u_orbit: f32 = (0.35f + (u_iTime * 0.14f));
var u_ro: vec3f;
var u_ta: vec3f;
var u_fov: f32;
if ((u_uCamMode == 1i)) {
{
u_ta = vec3f(0.08f, 0.19f, (-0.02f));
u_ro = (u_ta + vec3f((sin(u_orbit) * 0.78f), 0.98f, (cos(u_orbit) * 0.78f)));
u_fov = 2.65f;
}
} else {
{
u_ta = vec3f(0.00f, 0.08f, 0.00f);
u_ro = vec3f((sin(u_orbit) * 3.10f), 2.95f, (cos(u_orbit) * 3.10f));
u_fov = 1.85f;
}
}
var u_ww: vec3f = normalize((u_ta - u_ro));
var u_uu: vec3f = normalize(cross(u_ww, vec3f(0.0f, 1.0f, 0.0f)));
var u_vv: vec3f = cross(u_uu, u_ww);
var u_rd: vec3f = normalize(((((u_uv).x * u_uu) + ((u_uv).y * u_vv)) + (u_fov * u_ww)));
var u_t: f32 = 0.0f;
var u_hit: bool = false;
const u_tMax: f32 = 14.0f;
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 110i))) { break; }
{
{
var u_p: vec3f = (u_ro + (u_rd * u_t));
var u_d: f32 = u_mapScene(u_p);
if ((u_d < 0.00045f)) {
{
u_hit = true;
break;
}
}
u_t = (u_t + u_d);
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
var u_col: vec3f;
if (u_hit) {
{
var u_p: vec3f = (u_ro + (u_rd * u_t));
var u_N: vec3f = u_calcNormal(u_p);
var u_dHero: f32 = u_mapHero(u_p);
var u_isBench: bool = ((u_p).y <= (u_dHero + 0.001f));
u_col = u_shadeSurface(u_p, u_N, (-u_rd), u_isBench);
var u_fog: f32 = (1.0f - exp(((-max((u_t - 4.0f), 0.0f)) * 0.12f)));
var u_bgCol: vec3f = (u_sampleStudioEnv(u_rd, u_uLightMode) * 0.32f);
u_col = mix(u_col, u_bgCol, vec3f(min(max(u_fog, 0.0f), 0.92f)));
}
} else {
{
u_col = (u_sampleStudioEnv(u_rd, u_uLightMode) * 0.32f);
}
}
var u_vig: f32 = (1.0f - (0.18f * dot(u_uv, u_uv)));
u_col = (u_col * min(max(u_vig, 0.72f), 1.0f));
if ((u_uLightMode == 1i)) {
{
u_col = vec3f(dot(u_col, vec3f(0.2126f, 0.7152f, 0.0722f)));
}
}
u_col = (u_col * 0.76f);
u_col = u_acesToneMap(u_col);
u_col = (pow(max(u_col, vec3f(0.0f)), vec3f((1.0f / 2.2f))) * 0.94f);
if ((u_uLightMode == 1i)) {
{
u_col = vec3f(dot(u_col, vec3f(0.2126f, 0.7152f, 0.0722f)));
}
}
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
