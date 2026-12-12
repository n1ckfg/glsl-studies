// Ported from metals/lib/08_electroplated_chrome_blistering.glsl with glsl-to-wgsl (naga-backed)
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
@group(0) @binding(1) var u_iChannel0: texture_2d<f32>;
@group(0) @binding(5) var st__smp0: sampler;
@group(0) @binding(2) var u_iChannel1: texture_2d<f32>;
@group(0) @binding(6) var st__smp1: sampler;
@group(0) @binding(3) var u_iChannel2: texture_2d<f32>;
@group(0) @binding(7) var st__smp2: sampler;
@group(0) @binding(4) var u_iChannel3: texture_2d<f32>;
@group(0) @binding(8) var st__smp3: sampler;
var<private> st__fragCoord: vec4f;
var<private> u_uOpen: f32;
var<private> u_uLightMode: i32;
var<private> u_uCamMode: i32;
var<private> u_fragColor: vec4f;
const u_PI: f32 = 3.14159265359f;
struct t_BlisterInfo {
  u_blisterHeight: f32,
  u_peelSigned: f32,
  u_flakeLift: f32,
  u_flakeMask: f32,
  u_pitDepth: f32,
  u_whiteRust: f32,
  u_stressCrack: f32,
  u_corrosionZone: f32,
}
struct st__Out {
  @location(0) u_fragColor: vec4f,
}
fn st__smoothstep_f32(a: f32, b: f32, x: f32) -> f32 { let up = select(x >= a, x <= a, (bitcast<u32>(b) & ~bitcast<u32>(a) & u32(0x80000000u)) != u32(0u)); let t = select(clamp((x - a) / (b - a), f32(0.0f), f32(1.0f)), select(f32(0.0f), f32(1.0f), up), a == b); return t * t * (3.0f - 2.0f * t); }
fn st__rt_f32(x: f32) -> f32 { return x; }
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
fn u_hash13(st__a0: vec3f) -> f32 {
var u_p3: vec3f = st__a0;
u_p3 = fract((u_p3 * 0.1031f));
u_p3 = (u_p3 + dot(u_p3, ((u_p3).zyx + 31.32f)));
return fract((((u_p3).x + (u_p3).y) * (u_p3).z));
}
fn u_vnoise2(st__a0: vec2f) -> f32 {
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
fn u_vnoise3(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_i: vec3f = floor(u_p);
var u_f: vec3f = fract(u_p);
var u_u: vec3f = ((u_f * u_f) * (3.0f - (2.0f * u_f)));
var u_n000: f32 = u_hash13((u_i + vec3f(0.0f, 0.0f, 0.0f)));
var u_n100: f32 = u_hash13((u_i + vec3f(1.0f, 0.0f, 0.0f)));
var u_n010: f32 = u_hash13((u_i + vec3f(0.0f, 1.0f, 0.0f)));
var u_n110: f32 = u_hash13((u_i + vec3f(1.0f, 1.0f, 0.0f)));
var u_n001: f32 = u_hash13((u_i + vec3f(0.0f, 0.0f, 1.0f)));
var u_n101: f32 = u_hash13((u_i + vec3f(1.0f, 0.0f, 1.0f)));
var u_n011: f32 = u_hash13((u_i + vec3f(0.0f, 1.0f, 1.0f)));
var u_n111: f32 = u_hash13((u_i + vec3f(1.0f, 1.0f, 1.0f)));
var u_nx00: f32 = mix(u_n000, u_n100, (u_u).x);
var u_nx10: f32 = mix(u_n010, u_n110, (u_u).x);
var u_nx01: f32 = mix(u_n001, u_n101, (u_u).x);
var u_nx11: f32 = mix(u_n011, u_n111, (u_u).x);
var u_nxy0: f32 = mix(u_nx00, u_nx10, (u_u).y);
var u_nxy1: f32 = mix(u_nx01, u_nx11, (u_u).y);
return mix(u_nxy0, u_nxy1, (u_u).z);
}
fn u_fbm2(st__a0: vec2f) -> f32 {
var u_p: vec2f = st__a0;
var u_v: f32 = 0.0f;
var u_a: f32 = 0.5f;
var u_m: mat2x2f = mat2x2f(0.80f, 0.60f, (-0.60f), 0.80f);
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 4i))) { break; }
{
{
u_v = (u_v + (u_a * u_vnoise2(u_p)));
u_p = (((u_m * u_p) * 2.03f) + vec2f(17.1f, 31.7f));
u_a = (u_a * 0.5f);
}
}
continuing {
u_i = (u_i + 1i);
}
}
}
return u_v;
}
fn u_fbm3(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_v: f32 = 0.0f;
var u_a: f32 = 0.5f;
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 4i))) { break; }
{
{
u_v = (u_v + (u_a * u_vnoise3(u_p)));
u_p = ((u_p * 2.04f) + vec3f(13.7f, 29.3f, 41.1f));
u_a = (u_a * 0.5f);
}
}
continuing {
u_i = (u_i + 1i);
}
}
}
return u_v;
}
fn u_voronoi2(st__a0: vec2f) -> vec4f {
var u_x: vec2f = st__a0;
var u_n: vec2f = floor(u_x);
var u_f: vec2f = fract(u_x);
var u_mg: vec2f = vec2f(0.0f);
var u_mr: vec2f = vec2f(0.0f);
var u_md: f32 = 8.0f;
var u_id: f32 = 0.0f;
{
var u_j: i32 = (-1i);
loop {
if (!((u_j <= 1i))) { break; }
{
{
{
var u_i: i32 = (-1i);
loop {
if (!((u_i <= 1i))) { break; }
{
{
var u_g: vec2f = vec2f(f32(u_i), f32(u_j));
var u_o: vec2f = u_hash22((u_n + u_g));
var u_r: vec2f = ((u_g + u_o) - u_f);
var u_d: f32 = dot(u_r, u_r);
if ((u_d < u_md)) {
{
u_md = u_d;
u_mr = u_r;
u_mg = u_g;
u_id = u_hash12(((u_n + u_g) + vec2f(7.3f, 19.1f)));
}
}
}
}
continuing {
u_i = (u_i + 1i);
}
}
}
}
}
continuing {
u_j = (u_j + 1i);
}
}
}
var u_edge: f32 = 8.0f;
{
var u_j: i32 = (-1i);
loop {
if (!((u_j <= 1i))) { break; }
{
{
{
var u_i: i32 = (-1i);
loop {
if (!((u_i <= 1i))) { break; }
{
{
var u_g: vec2f = (u_mg + vec2f(f32(u_i), f32(u_j)));
var u_o: vec2f = u_hash22((u_n + u_g));
var u_r: vec2f = ((u_g + u_o) - u_f);
if ((dot((u_mr - u_r), (u_mr - u_r)) > 0.0001f)) {
{
u_edge = min(u_edge, dot((0.5f * (u_mr + u_r)), normalize((u_r - u_mr))));
}
}
}
}
continuing {
u_i = (u_i + 1i);
}
}
}
}
}
continuing {
u_j = (u_j + 1i);
}
}
}
var u_ang: f32 = atan2((u_mr).y, (u_mr).x);
return vec4f(sqrt(u_md), u_edge, u_id, u_ang);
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
fn u_sdBox(st__a0: vec3f, st__a1: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_b: vec3f = st__a1;
var u_q: vec3f = (abs(u_p) - u_b);
return (length(max(u_q, vec3f(0.0f))) + min(max((u_q).x, max((u_q).y, (u_q).z)), 0.0f));
}
fn u_toBumperLocal(st__a0: vec3f) -> vec3f {
var u_p: vec3f = st__a0;
var u_curveZ: f32 = (((-0.17f) * (u_p).x) * (u_p).x);
return vec3f((u_p).x, ((u_p).y - 0.34f), ((u_p).z - u_curveZ));
}
fn u_sdBumperBase(st__a0: vec3f, u_lp: ptr<function, vec3f>, u_boltMask: ptr<function, f32>) -> f32 {
var u_p: vec3f = st__a0;
(*u_lp) = u_toBumperLocal(u_p);
var u_x: f32 = ((*u_lp)).x;
var u_y: f32 = ((*u_lp)).y;
var u_z: f32 = ((*u_lp)).z;
var u_endTaper: f32 = (1.0f - (0.08f * st__smoothstep_f32(0.65f, 1.55f, abs(u_x))));
var u_halfH: f32 = (0.34f * u_endTaper);
var u_halfL: f32 = 1.52f;
var u_yn: f32 = min(max((u_y / max(u_halfH, 0.001f)), (-1.0f)), 1.0f);
var u_crown: f32 = (0.145f * cos((u_yn * 1.48f)));
var u_ridge: f32 = (0.026f * exp((-pow(((u_y - 0.035f) / 0.055f), 2.0f))));
var u_lowerLip: f32 = (0.012f * exp((-pow(((u_y + 0.25f) / 0.045f), 2.0f))));
var u_zFront: f32 = (((0.16f + u_crown) + u_ridge) + u_lowerLip);
var u_q: vec3f = vec3f((abs(u_x) - (u_halfL - 0.16f)), (abs(u_y) - (u_halfH - 0.075f)), (u_z - 0.02f));
var u_endRound: f32 = ((length(max(vec2f((u_q).x, (u_q).y), vec2f(0.0f))) + min(max((u_q).x, (u_q).y), 0.0f)) - 0.075f);
var u_dFront: f32 = (u_z - u_zFront);
var u_dBack: f32 = (-((u_z + 0.14f) - (0.04f * (1.0f - (u_yn * u_yn)))));
var u_dProfile: f32 = u_smax(u_endRound, u_smax(u_dFront, u_dBack, 0.045f), 0.038f);
var u_groove: f32 = ((0.0075f * exp((-pow(((u_y - 0.175f) / 0.016f), 2.0f)))) * st__smoothstep_f32(1.38f, 1.15f, abs(u_x)));
u_dProfile = (u_dProfile + (u_groove * st__smoothstep_f32(0.05f, 0.18f, u_z)));
var u_bL: vec3f = vec3f((abs(u_x) - 0.72f), (u_y - 0.035f), (u_z - 0.315f));
var u_dBolt: f32 = (length(vec3f((u_bL).xy, ((u_bL).z * 1.65f))) - 0.068f);
u_dBolt = max(u_dBolt, ((-(u_bL).z) - 0.02f));
var u_dCollar: f32 = (length((u_bL).xy) - 0.078f);
var u_dWasher: f32 = max(u_dCollar, (abs(((u_bL).z + 0.004f)) - 0.012f));
var u_dBoltAll: f32 = min(u_dBolt, u_dWasher);
(*u_boltMask) = st__smoothstep_f32(0.02f, (-0.005f), (u_dBoltAll - u_dProfile));
var u_d: f32 = u_smin(u_dProfile, u_dBoltAll, 0.006f);
var u_padP: vec3f = vec3f((abs(u_x) - 0.85f), ((u_p).y - 0.03f), (((*u_lp)).z - 0.04f));
var u_dPad: f32 = (u_sdBox(u_padP, vec3f(0.11f, 0.03f, 0.11f)) - 0.008f);
u_d = min(u_d, u_dPad);
u_d = max(u_d, (-(u_p).y));
return (u_d * 0.86f);
}
fn u_evalBlisters(st__a0: vec3f) -> t_BlisterInfo {
var u_lp: vec3f = st__a0;
var u_info: t_BlisterInfo;
u_info.u_blisterHeight = 0.0f;
u_info.u_peelSigned = 1.0f;
u_info.u_flakeLift = 0.0f;
u_info.u_flakeMask = 0.0f;
u_info.u_pitDepth = 0.0f;
u_info.u_whiteRust = 0.0f;
u_info.u_stressCrack = 0.0f;
u_info.u_corrosionZone = 0.0f;
var u_openVal: f32 = min(max(u_uOpen, 0.0f), 1.0f);
var u_frontFace: f32 = st__smoothstep_f32((-0.02f), 0.14f, (u_lp).z);
if ((u_frontFace <= 0.001f)) {
return u_info;
}
var u_uv: vec2f = vec2f((u_lp).x, (u_lp).y);
var u_warp: vec2f = (vec2f((u_fbm2(((u_uv * 3.4f) + vec2f(2.3f, 5.1f))) - 0.5f), (u_fbm2(((u_uv * 3.4f) + vec2f(9.7f, 1.4f))) - 0.5f)) * 0.09f);
var u_wuv: vec2f = (u_uv + u_warp);
var u_c1: f32 = exp((-dot(((u_wuv - vec2f(0.32f, 0.01f)) * vec2f(1.45f, 2.3f)), ((u_wuv - vec2f(0.32f, 0.01f)) * vec2f(1.45f, 2.3f)))));
var u_cBoltR: f32 = exp((-dot(((u_uv - vec2f(0.72f, 0.035f)) * vec2f(4.2f, 4.2f)), ((u_uv - vec2f(0.72f, 0.035f)) * vec2f(4.2f, 4.2f)))));
var u_c2: f32 = exp((-dot(((u_wuv - vec2f((-0.52f), (-0.10f))) * vec2f(1.6f, 2.5f)), ((u_wuv - vec2f((-0.52f), (-0.10f))) * vec2f(1.6f, 2.5f)))));
var u_c3: f32 = exp((-dot(((u_wuv - vec2f((-0.14f), 0.13f)) * vec2f(3.0f, 3.8f)), ((u_wuv - vec2f((-0.14f), 0.13f)) * vec2f(3.0f, 3.8f)))));
var u_cEdge: f32 = ((st__smoothstep_f32((-0.10f), (-0.31f), (u_wuv).y) * st__smoothstep_f32(1.35f, 0.55f, abs((u_uv).x))) * 0.65f);
var u_zone: f32 = min(max((((((u_c1 * 1.15f) + (u_cBoltR * 0.90f)) + (u_c2 * 0.95f)) + (u_c3 * 0.68f)) + u_cEdge), 0.0f), 1.25f);
var u_zoneNoise: f32 = u_fbm2(((u_uv * 5.2f) + vec2f(4.1f, 8.2f)));
u_zone = (min(max((u_zone * (0.65f + (0.65f * u_zoneNoise))), 0.0f), 1.0f) * u_frontFace);
u_info.u_corrosionZone = u_zone;
var u_vLarge: vec4f = u_voronoi2(((u_wuv * 6.5f) + vec2f(1.2f, 3.7f)));
var u_vMed: vec4f = u_voronoi2(((u_wuv * 13.5f) + vec2f(6.4f, 2.1f)));
var u_vFine: vec4f = u_voronoi2(((u_uv * 28.0f) + vec2f(11.3f, 4.9f)));
var u_rLarge: f32 = min(max((1.0f - ((u_vLarge).x / (0.34f + (0.16f * (u_vLarge).z)))), 0.0f), 1.0f);
var u_domeLarge: f32 = ((u_rLarge * u_rLarge) * (3.0f - (2.0f * u_rLarge)));
u_domeLarge = (u_domeLarge * st__smoothstep_f32(0.18f, 0.48f, (u_zone + (0.15f * (u_vLarge).z))));
var u_rMed: f32 = min(max((1.0f - ((u_vMed).x / (0.36f + (0.14f * (u_vMed).z)))), 0.0f), 1.0f);
var u_domeMed: f32 = ((u_rMed * u_rMed) * (3.0f - (2.0f * u_rMed)));
u_domeMed = (u_domeMed * st__smoothstep_f32(0.24f, 0.56f, (u_zone + (0.12f * (u_vMed).z))));
var u_rFine: f32 = min(max((1.0f - ((u_vFine).x / 0.34f)), 0.0f), 1.0f);
var u_domeFine: f32 = (u_rFine * u_rFine);
u_domeFine = (u_domeFine * st__smoothstep_f32(0.32f, 0.70f, u_zone));
var u_swellScale: f32 = (0.016f + (0.008f * st__smoothstep_f32(0.0f, 0.45f, u_openVal)));
var u_blisterH: f32 = ((((u_domeLarge * 1.0f) + (u_domeMed * 0.52f)) + (u_domeFine * 0.22f)) * u_swellScale);
u_info.u_blisterHeight = u_blisterH;
var u_crackLine: f32 = (st__smoothstep_f32(0.055f, 0.008f, (u_vMed).y) * st__smoothstep_f32(0.25f, 0.72f, (u_domeLarge + (u_domeMed * 0.6f))));
var u_crackFine: f32 = (st__smoothstep_f32(0.04f, 0.005f, (u_vFine).y) * st__smoothstep_f32(0.42f, 0.85f, u_domeLarge));
u_info.u_stressCrack = (min(max((u_crackLine + (u_crackFine * 0.7f)), 0.0f), 1.0f) * st__smoothstep_f32(0.2f, 0.5f, u_zone));
var u_peelField: f32 = ((((u_zone * 0.85f) + (u_domeLarge * 0.42f)) + (u_domeMed * 0.22f)) + (0.16f * (u_fbm2((u_uv * 9.0f)) - 0.5f)));
var u_peelThresh: f32 = mix(1.08f, 0.38f, pow(u_openVal, 0.85f));
var u_peelSigned: f32 = ((u_peelThresh - u_peelField) * 0.24f);
var u_jag: f32 = ((((u_vMed).y - 0.16f) * 0.014f) + ((u_vnoise2((u_uv * 18.0f)) - 0.5f) * 0.007f));
u_peelSigned = (u_peelSigned + (u_jag * st__smoothstep_f32(0.08f, 0.0f, abs(u_peelSigned))));
u_info.u_peelSigned = u_peelSigned;
var u_flakeWidth: f32 = mix(0.012f, 0.048f, st__smoothstep_f32(0.05f, 0.85f, u_openVal));
var u_petalSplit: f32 = st__smoothstep_f32(0.03f, 0.095f, (u_vMed).y);
var u_petalLenMod: f32 = (0.65f + (0.45f * u_vnoise2(((u_wuv * 9.5f) + vec2f(3.1f, 7.7f)))));
var u_localFlakeW: f32 = ((u_flakeWidth * u_petalLenMod) * (0.55f + (0.45f * u_petalSplit)));
var u_flakeT: f32 = min(max(((-u_peelSigned) / max(u_localFlakeW, 0.001f)), 0.0f), 1.0f);
var u_curlProfile: f32 = ((pow(u_flakeT, 1.55f) * (0.022f + (0.024f * u_openVal))) * (0.75f + (0.35f * u_vnoise2((u_wuv * 7.0f)))));
u_info.u_flakeLift = ((u_blisterH * (1.0f - (0.35f * u_flakeT))) + u_curlProfile);
var u_inBand: f32 = (st__smoothstep_f32(0.004f, (-0.004f), u_peelSigned) * st__smoothstep_f32(((-u_localFlakeW) - 0.005f), ((-u_localFlakeW) + 0.008f), u_peelSigned));
u_info.u_flakeMask = ((u_inBand * u_petalSplit) * st__smoothstep_f32(0.02f, 0.14f, u_openVal));
var u_pitNoise: f32 = u_fbm2(((u_uv * 24.0f) + vec2f(3.7f, 9.1f)));
var u_microPits: f32 = st__smoothstep_f32(0.28f, 0.06f, (u_vFine).x);
u_info.u_pitDepth = (((0.0065f + (0.0045f * u_pitNoise)) + (0.0045f * u_microPits)) * u_frontFace);
var u_rimCrust: f32 = (exp((-pow(((u_peelSigned + 0.014f) / 0.026f), 2.0f))) * st__smoothstep_f32(0.02f, 0.25f, u_openVal));
var u_craterCrust: f32 = (st__smoothstep_f32(0.005f, (-0.028f), u_peelSigned) * st__smoothstep_f32(0.32f, 0.72f, u_fbm2(((u_uv * 22.0f) + vec2f(5.2f, 1.8f)))));
var u_crackCrust: f32 = (u_info.u_stressCrack * (0.45f + (0.55f * u_fbm2((u_uv * 34.0f)))));
var u_boltCrust: f32 = ((u_cBoltR * st__smoothstep_f32(0.45f, 0.78f, u_fbm2((u_uv * 24.0f)))) * (0.35f + (0.65f * u_openVal)));
u_info.u_whiteRust = min(max(((((u_rimCrust * 0.95f) + (u_craterCrust * 0.88f)) + (u_crackCrust * 0.65f)) + (u_boltCrust * 0.75f)), 0.0f), 1.0f);
return u_info;
}
fn u_mapHeroMat(st__a0: vec3f) -> vec2f {
var u_p: vec3f = st__a0;
var u_bp: vec3f = (u_p - vec3f(0.0f, 0.36f, (-0.14f)));
var u_dBound: f32 = u_sdBox(u_bp, vec3f(1.75f, 0.48f, 0.62f));
if ((u_dBound > 0.16f)) {
{
return vec2f(u_dBound, 0.0f);
}
}
var u_lp: vec3f;
var u_boltMask: f32;
var st__t0: vec3f = u_lp;
var st__t1: f32 = u_boltMask;
let st__t2: f32 = u_sdBumperBase(u_p, &st__t0, &st__t1);
u_lp = st__t0;
u_boltMask = st__t1;
var u_dBase: f32 = st__t2;
if ((u_dBase > 0.11f)) {
{
return vec2f(u_dBase, 0.0f);
}
}
var u_bi: t_BlisterInfo = u_evalBlisters(u_lp);
var u_rustMound: f32 = ((u_bi.u_whiteRust * 0.0028f) * (0.5f + (0.5f * u_vnoise2(((u_lp).xy * 36.0f)))));
var u_dSubstrate: f32 = (((u_dBase + u_bi.u_pitDepth) - u_rustMound) * 0.72f);
var u_dChromeIntact: f32 = (u_dBase - u_bi.u_blisterHeight);
var u_holeCut: f32 = ((-u_bi.u_peelSigned) * 0.65f);
var u_dIntactShell: f32 = (u_smax(u_dChromeIntact, u_holeCut, 0.0035f) * 0.68f);
var u_shellThickness: f32 = 0.0036f;
var u_dShell: f32 = (abs((u_dBase - u_bi.u_flakeLift)) - u_shellThickness);
var u_dFlakeBound: f32 = ((0.35f - u_bi.u_flakeMask) * 0.032f);
var u_dFlake: f32 = (u_smax(u_dShell, u_dFlakeBound, 0.0025f) * 0.58f);
var u_dChrome: f32 = min(u_dIntactShell, u_dFlake);
if ((u_dChrome < u_dSubstrate)) {
{
return vec2f(u_dChrome, 0.0f);
}
} else {
{
return vec2f(u_dSubstrate, 1.0f);
}
}
return vec2f();
}
fn u_mapHero(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
return (u_mapHeroMat(u_p)).x;
}
fn u_calcNormal(st__a0: vec3f) -> vec3f {
var u_p: vec3f = st__a0;
const u_e: f32 = 0.00075f;
const u_k: vec2f = vec2f(1.0f, (-1.0f));
return normalize((((((u_k).xyy * u_mapHero((u_p + ((u_k).xyy * st__rt_f32(u_e))))) + ((u_k).yyx * u_mapHero((u_p + ((u_k).yyx * st__rt_f32(u_e)))))) + ((u_k).yxy * u_mapHero((u_p + ((u_k).yxy * st__rt_f32(u_e)))))) + ((u_k).xxx * u_mapHero((u_p + ((u_k).xxx * st__rt_f32(u_e)))))));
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
if (!((u_i < 64i))) { break; }
{
{
var u_h: f32 = u_mapHero((u_ro + (u_rd * u_t)));
u_res = min(u_res, ((u_k * u_h) / u_t));
u_t = (u_t + max(u_h, 0.015f));
if (((u_res < 0.002f) | (u_t > u_tMax))) {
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
var u_h: f32 = (0.012f + (0.036f * f32(u_i)));
var u_d: f32 = min(u_mapHero((u_p + (u_n * u_h))), ((u_p).y + ((u_n).y * u_h)));
u_occ = (u_occ + ((u_h - u_d) * u_sca));
u_sca = (u_sca * 0.72f);
}
}
continuing {
u_i = (u_i + 1i);
}
}
}
return min(max((1.0f - (2.6f * u_occ)), 0.14f), 1.0f);
}
fn u_sampleStudioEnv(st__a0: vec3f, st__a1: f32) -> vec3f {
var u_rd: vec3f = st__a0;
var u_roughness: f32 = st__a1;
var u_dir: vec3f = normalize(u_rd);
var u_y: f32 = (u_dir).y;
var u_az: f32 = atan2((u_dir).z, (u_dir).x);
var u_drift: f32 = (0.012f * sin((u_iTime * 0.35f)));
var u_warmTint: vec3f = select(vec3f(1.04f, 1.00f, 0.94f), vec3f(1.0f), (u_uLightMode == 1i));
var u_coolTint: vec3f = select(vec3f(0.92f, 0.97f, 1.05f), vec3f(1.0f), (u_uLightMode == 1i));
var u_baseSky: vec3f = select(vec3f(0.16f, 0.175f, 0.20f), vec3f(0.18f), (u_uLightMode == 1i));
var u_floorCol: vec3f = select(vec3f(0.105f, 0.11f, 0.12f), vec3f(0.11f), (u_uLightMode == 1i));
var u_col: vec3f = mix(u_floorCol, u_baseSky, vec3f(st__smoothstep_f32((-0.18f), 0.22f, u_y)));
var u_horizonBand: f32 = exp((-pow(((u_y - 0.03f) / (0.09f + (u_roughness * 0.18f))), 2.0f)));
u_col = mix(u_col, vec3f(0.035f), vec3f((u_horizonBand * 0.72f)));
var u_blur: f32 = (0.025f + (u_roughness * 0.38f));
var u_ovZ: f32 = st__smoothstep_f32((0.45f + u_blur), (0.15f - u_blur), abs((((u_dir).z - 0.18f) - u_drift)));
var u_ovX: f32 = st__smoothstep_f32((0.88f + u_blur), (0.65f - u_blur), abs((u_dir).x));
var u_ovY: f32 = st__smoothstep_f32((0.48f - u_blur), (0.62f + u_blur), u_y);
var u_overheadBox: f32 = ((u_ovZ * u_ovX) * u_ovY);
var u_keyDir: vec3f = normalize(vec3f((-0.62f), 0.42f, 0.66f));
if ((u_uLightMode == 2i)) {
u_keyDir = normalize(vec3f((-0.92f), 0.16f, 0.35f));
}
if ((u_uLightMode == 3i)) {
u_keyDir = normalize(vec3f((-0.25f), 0.55f, (-0.79f)));
}
var u_keyDot: f32 = dot(u_dir, u_keyDir);
var u_keyBox: f32 = st__smoothstep_f32((0.80f - (u_blur * 0.6f)), (0.91f + (u_blur * 0.15f)), u_keyDot);
var u_fillDir: vec3f = normalize(vec3f(0.76f, 0.32f, 0.56f));
if ((u_uLightMode == 3i)) {
u_fillDir = normalize(vec3f(0.55f, 0.42f, (-0.72f)));
}
var u_fillBox: f32 = st__smoothstep_f32((0.84f - (u_blur * 0.5f)), (0.94f + (u_blur * 0.1f)), dot(u_dir, u_fillDir));
var u_rimStrip: f32 = ((st__smoothstep_f32((0.18f + u_blur), (0.05f - u_blur), abs((u_y - 0.34f))) * st__smoothstep_f32((0.60f + u_blur), (0.15f - u_blur), abs(((u_dir).x + 0.1f)))) * st__smoothstep_f32((-0.3f), (-0.75f), (u_dir).z));
var u_flagRight: f32 = (st__smoothstep_f32((0.28f + u_blur), (0.12f - u_blur), abs((u_az - 0.45f))) * st__smoothstep_f32((0.32f + u_blur), (0.10f - u_blur), abs((u_y - 0.22f))));
var u_flagLeft: f32 = (st__smoothstep_f32((0.24f + u_blur), (0.10f - u_blur), abs((u_az - 2.35f))) * st__smoothstep_f32((0.28f + u_blur), (0.08f - u_blur), abs((u_y - 0.18f))));
var u_negFlag: f32 = min(max((u_flagRight + u_flagLeft), 0.0f), 1.0f);
var u_ovInt: f32 = select(select(2.35f, 1.65f, (u_uLightMode == 3i)), 1.35f, (u_uLightMode == 2i));
var u_keyInt: f32 = select(select(2.40f, 2.85f, (u_uLightMode == 3i)), 2.65f, (u_uLightMode == 2i));
var u_fillInt: f32 = select(select(1.15f, 1.85f, (u_uLightMode == 3i)), 0.55f, (u_uLightMode == 2i));
var u_rimInt: f32 = select(1.45f, 3.20f, (u_uLightMode == 3i));
u_col = (u_col + ((u_overheadBox * u_ovInt) * mix(vec3f(1.0f), u_warmTint, vec3f(0.4f))));
u_col = (u_col + ((u_keyBox * u_keyInt) * u_warmTint));
u_col = (u_col + ((u_fillBox * u_fillInt) * u_coolTint));
u_col = (u_col + ((u_rimStrip * u_rimInt) * u_coolTint));
u_col = mix(u_col, vec3f(0.028f), vec3f((u_negFlag * (0.86f - (u_roughness * 0.35f)))));
var u_floorBounce: f32 = st__smoothstep_f32(0.0f, (-0.55f), u_y);
u_col = mix(u_col, (u_floorCol * 0.85f), vec3f((u_floorBounce * 0.55f)));
return u_col;
}
fn u_D_GGX(st__a0: f32, st__a1: f32) -> f32 {
var u_NoH: f32 = st__a0;
var u_a: f32 = st__a1;
var u_a2: f32 = (u_a * u_a);
var u_d: f32 = ((((u_NoH * u_a2) - u_NoH) * u_NoH) + 1.0f);
return (u_a2 / (((u_PI * u_d) * u_d) + 1e-6f));
}
fn u_G_Smith(st__a0: f32, st__a1: f32, st__a2: f32) -> f32 {
var u_NoV: f32 = st__a0;
var u_NoL: f32 = st__a1;
var u_r: f32 = st__a2;
var u_k: f32 = (((u_r + 1.0f) * (u_r + 1.0f)) * 0.125f);
var u_gv: f32 = (u_NoV / ((u_NoV * (1.0f - u_k)) + u_k));
var u_gl: f32 = (u_NoL / ((u_NoL * (1.0f - u_k)) + u_k));
return (u_gv * u_gl);
}
fn u_F_Schlick(st__a0: f32, st__a1: vec3f) -> vec3f {
var u_VoH: f32 = st__a0;
var u_F0: vec3f = st__a1;
return (u_F0 + ((1.0f - u_F0) * pow(min(max((1.0f - u_VoH), 0.0f), 1.0f), 5.0f)));
}
fn u_F_SchlickRoughness(st__a0: f32, st__a1: vec3f, st__a2: f32) -> vec3f {
var u_NoV: f32 = st__a0;
var u_F0: vec3f = st__a1;
var u_r: f32 = st__a2;
return (u_F0 + ((max(vec3f((1.0f - u_r)), u_F0) - u_F0) * pow(min(max((1.0f - u_NoV), 0.0f), 1.0f), 5.0f)));
}
fn u_evalDirectLight(st__a0: vec3f, st__a1: vec3f, st__a2: vec3f, st__a3: vec3f, st__a4: vec3f, st__a5: f32, st__a6: f32, st__a7: vec3f) -> vec3f {
var u_N: vec3f = st__a0;
var u_V: vec3f = st__a1;
var u_L: vec3f = st__a2;
var u_lightCol: vec3f = st__a3;
var u_albedo: vec3f = st__a4;
var u_metallic: f32 = st__a5;
var u_roughness: f32 = st__a6;
var u_F0: vec3f = st__a7;
var u_NoL: f32 = max(dot(u_N, u_L), 0.0f);
if ((u_NoL <= 0.0f)) {
return vec3f(0.0f);
}
var u_NoV: f32 = max(dot(u_N, u_V), 0.001f);
var u_H: vec3f = normalize((u_V + u_L));
var u_NoH: f32 = max(dot(u_N, u_H), 0.0f);
var u_VoH: f32 = max(dot(u_V, u_H), 0.0f);
var u_a: f32 = max((u_roughness * u_roughness), 0.0016f);
var u_D: f32 = u_D_GGX(u_NoH, u_a);
var u_G: f32 = u_G_Smith(u_NoV, u_NoL, u_roughness);
var u_F: vec3f = u_F_Schlick(u_VoH, u_F0);
var u_spec: vec3f = (((u_D * u_G) * u_F) / max(((4.0f * u_NoV) * u_NoL), 0.001f));
var u_kD: vec3f = ((1.0f - u_F) * (1.0f - u_metallic));
var u_diff: vec3f = ((u_kD * u_albedo) / u_PI);
return (((u_diff + u_spec) * u_lightCol) * u_NoL);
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
fn u_getCamera(u_ro: ptr<function, vec3f>, u_ta: ptr<function, vec3f>, u_fov: ptr<function, f32>) {
if ((u_uCamMode == 1i)) {
{
(*u_ro) = vec3f(0.46f, 0.44f, 1.24f);
(*u_ta) = vec3f(0.36f, 0.34f, 0.25f);
(*u_fov) = 0.85f;
}
} else {
{
(*u_ro) = vec3f(0.58f, 0.92f, 2.72f);
(*u_ta) = vec3f(0.02f, 0.33f, 0.05f);
(*u_fov) = 1.15f;
}
}
}
fn u_main() {
var u_uv: vec2f = (((st__fragCoord).xy - (0.5f * ((u_iResolution).xy).xy)) / ((u_iResolution).xy).y);
var u_ro: vec3f;
var u_ta: vec3f;
var u_fov: f32;
var st__t3: vec3f = u_ro;
var st__t4: vec3f = u_ta;
var st__t5: f32 = u_fov;
u_getCamera(&st__t3, &st__t4, &st__t5);
u_ro = st__t3;
u_ta = st__t4;
u_fov = st__t5;
var u_cw: vec3f = normalize((u_ta - u_ro));
var u_cu: vec3f = normalize(cross(u_cw, vec3f(0.0f, 1.0f, 0.0f)));
var u_cv: vec3f = cross(u_cu, u_cw);
var u_rd: vec3f = normalize(((((u_uv).x * u_cu) + ((u_uv).y * u_cv)) + (u_fov * u_cw)));
var u_tBench: f32 = select(1e5f, ((-(u_ro).y) / (u_rd).y), ((u_rd).y < (-0.0005f)));
if ((u_tBench < 0.0f)) {
u_tBench = 1e5f;
}
var u_t: f32 = 0.02f;
var u_tMax: f32 = min(u_tBench, 12.0f);
var u_hitHero: bool = false;
var u_hitMat: f32 = 0.0f;
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 180i))) { break; }
{
{
var u_p: vec3f = (u_ro + (u_rd * u_t));
var u_hm: vec2f = u_mapHeroMat(u_p);
var u_d: f32 = (u_hm).x;
if ((u_d < 0.0005f)) {
{
u_hitHero = true;
u_hitMat = (u_hm).y;
break;
}
}
var u_stepScale: f32 = select(0.78f, 0.42f, (u_d < 0.09f));
u_t = (u_t + max((u_d * u_stepScale), 0.0006f));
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
var u_col: vec3f = vec3f(0.0f);
var u_L1: vec3f;
var u_L2: vec3f;
var u_L3: vec3f;
var u_C1: vec3f;
var u_C2: vec3f;
var u_C3: vec3f;
if ((u_uLightMode == 1i)) {
{
u_L1 = normalize(vec3f((-0.55f), 0.72f, 0.42f));
u_L2 = normalize(vec3f(0.75f, 0.42f, 0.50f));
u_L3 = normalize(vec3f(0.05f, 0.52f, (-0.85f)));
u_C1 = vec3f(2.40f);
u_C2 = vec3f(0.95f);
u_C3 = vec3f(1.15f);
}
} else {
if ((u_uLightMode == 2i)) {
{
u_L1 = normalize(vec3f((-0.92f), 0.24f, 0.30f));
u_L2 = normalize(vec3f(0.82f, 0.36f, 0.44f));
u_L3 = normalize(vec3f((-0.10f), 0.55f, (-0.83f)));
u_C1 = vec3f(2.95f, 2.82f, 2.65f);
u_C2 = vec3f(0.65f, 0.72f, 0.82f);
u_C3 = vec3f(1.15f, 1.22f, 1.32f);
}
} else {
if ((u_uLightMode == 3i)) {
{
u_L1 = normalize(vec3f((-0.25f), 0.58f, (-0.77f)));
u_L2 = normalize(vec3f(0.62f, 0.44f, (-0.65f)));
u_L3 = normalize(vec3f((-0.45f), 0.48f, 0.75f));
u_C1 = vec3f(3.10f, 3.05f, 2.95f);
u_C2 = vec3f(1.85f, 1.98f, 2.20f);
u_C3 = vec3f(0.85f, 0.88f, 0.94f);
}
} else {
{
u_L1 = normalize(vec3f((-0.55f), 0.74f, 0.39f));
u_L2 = normalize(vec3f(0.76f, 0.42f, 0.49f));
u_L3 = normalize(vec3f(0.08f, 0.54f, (-0.84f)));
u_C1 = vec3f(2.55f, 2.48f, 2.38f);
u_C2 = vec3f(0.92f, 0.98f, 1.08f);
u_C3 = vec3f(1.22f, 1.28f, 1.38f);
}
}
}
}
if ((u_hitHero | (u_tBench < 11.5f))) {
{
var u_tHit: f32 = select(u_tBench, u_t, u_hitHero);
var u_p: vec3f = (u_ro + (u_rd * u_tHit));
var u_dHero: f32 = u_mapHero(u_p);
var u_isBench: bool = ((u_p).y <= (u_dHero + 0.001f));
var u_V: vec3f = (-u_rd);
var st__t6: vec3f;
if (u_isBench) {
st__t6 = vec3f(0.0f, 1.0f, 0.0f);
} else {
st__t6 = u_calcNormal(u_p);
}
var u_N: vec3f = st__t6;
var u_sh1: f32 = u_softShadow((u_p + (u_N * 0.014f)), u_L1, 4.5f, 14.0f);
var u_sh2: f32 = u_softShadow((u_p + (u_N * 0.014f)), u_L2, 4.5f, 10.0f);
var u_ao: f32 = u_calcAO(u_p, u_N);
if (u_isBench) {
{
var u_grain: f32 = u_fbm2(((u_p).xz * 18.0f));
var u_fine: f32 = u_vnoise2(((u_p).xz * 95.0f));
var u_benchBase: vec3f = select(vec3f(0.138f, 0.144f, 0.154f), vec3f(0.145f), (u_uLightMode == 1i));
var u_albedo: vec3f = (u_benchBase * ((0.90f + (0.16f * u_grain)) + (0.05f * u_fine)));
var u_nBench: vec3f = normalize(vec3f(((u_vnoise2((((u_p).xz * 42.0f) + vec2f(0.1f, 0.0f))) - u_vnoise2((((u_p).xz * 42.0f) - vec2f(0.1f, 0.0f)))) * 0.06f), 1.0f, ((u_vnoise2((((u_p).xz * 42.0f) + vec2f(0.0f, 0.1f))) - u_vnoise2((((u_p).xz * 42.0f) - vec2f(0.0f, 0.1f)))) * 0.06f)));
var u_rough: f32 = (0.58f + (0.16f * u_grain));
var u_F0: vec3f = vec3f(0.04f);
var u_lit: vec3f = vec3f(0.0f);
u_lit = (u_lit + (u_evalDirectLight(u_nBench, u_V, u_L1, u_C1, u_albedo, 0.0f, u_rough, u_F0) * u_sh1));
u_lit = (u_lit + (u_evalDirectLight(u_nBench, u_V, u_L2, u_C2, u_albedo, 0.0f, u_rough, u_F0) * u_sh2));
u_lit = (u_lit + (u_evalDirectLight(u_nBench, u_V, u_L3, u_C3, u_albedo, 0.0f, u_rough, u_F0) * (0.4f + (0.6f * u_sh1))));
var u_R: vec3f = reflect((-u_V), u_nBench);
var u_envSpec: vec3f = u_sampleStudioEnv(u_R, u_rough);
var u_envDiff: vec3f = u_sampleStudioEnv(u_nBench, 0.92f);
var u_Fenv: vec3f = u_F_SchlickRoughness(max(dot(u_nBench, u_V), 0.0f), u_F0, u_rough);
u_lit = (u_lit + ((((u_albedo * u_envDiff) * 0.42f) + ((u_envSpec * u_Fenv) * 0.65f)) * u_ao));
var u_distFade: f32 = st__smoothstep_f32(3.2f, 10.5f, length((u_p).xz));
var u_bgCol: vec3f = (u_sampleStudioEnv(u_rd, 0.45f) * 0.55f);
u_col = mix(u_lit, u_bgCol, vec3f(u_distFade));
}
} else {
{
var u_lp: vec3f = u_toBumperLocal(u_p);
var u_bi: t_BlisterInfo = u_evalBlisters(u_lp);
var u_isChrome: bool = (u_hitMat < 0.5f);
var u_microScale: f32 = select(0.14f, 0.012f, u_isChrome);
var u_mOff: vec3f = vec3f(0.0025f, 0.0f, 0.0f);
var u_n0: f32 = u_fbm3((u_lp * select(95.0f, 45.0f, u_isChrome)));
var u_nx: f32 = u_fbm3(((u_lp + (u_mOff).xyy) * select(95.0f, 45.0f, u_isChrome)));
var u_ny: f32 = u_fbm3(((u_lp + (u_mOff).yxy) * select(95.0f, 45.0f, u_isChrome)));
var u_nz: f32 = u_fbm3(((u_lp + (u_mOff).yyx) * select(95.0f, 45.0f, u_isChrome)));
var u_grad: vec3f = (vec3f((u_nx - u_n0), (u_ny - u_n0), (u_nz - u_n0)) / 0.0025f);
var u_Np: vec3f = normalize((u_N - ((u_grad * u_microScale) * 0.015f)));
var u_albedo: vec3f;
var u_metallic: f32;
var u_roughness: f32;
var u_F0: vec3f;
if (u_isChrome) {
{
var u_chromeF0: vec3f = select(vec3f(0.69f, 0.72f, 0.76f), vec3f(0.72f), (u_uLightMode == 1i));
var u_isFlakeUnder: bool = ((u_bi.u_flakeMask > 0.15f) & (dot(u_N, normalize(vec3f(0.0f, (u_lp).y, ((u_lp).z + 0.3f)))) < 0.0f));
var u_buff: f32 = ((u_vnoise2(vec2f(((u_lp).x * 18.0f), ((u_lp).y * 165.0f))) - 0.5f) * 0.025f);
var u_blisterHaze: f32 = (st__smoothstep_f32(0.003f, 0.016f, u_bi.u_blisterHeight) * 0.065f);
if (u_isFlakeUnder) {
{
u_albedo = select(vec3f(0.60f, 0.55f, 0.48f), vec3f(0.55f), (u_uLightMode == 1i));
u_metallic = 0.88f;
u_roughness = (0.28f + (0.10f * u_n0));
u_F0 = u_albedo;
}
} else {
{
u_albedo = u_chromeF0;
u_metallic = 0.99f;
u_roughness = min(max((((0.042f + u_buff) + u_blisterHaze) + (u_bi.u_stressCrack * 0.22f)), 0.032f), 0.42f);
u_F0 = u_chromeF0;
var u_crackDust: f32 = ((u_bi.u_stressCrack * u_bi.u_whiteRust) * 0.78f);
if ((u_crackDust > 0.01f)) {
{
var u_dustCol: vec3f = select(vec3f(0.80f, 0.81f, 0.78f), vec3f(0.78f), (u_uLightMode == 1i));
u_albedo = mix(u_albedo, u_dustCol, vec3f(u_crackDust));
u_metallic = mix(u_metallic, 0.0f, u_crackDust);
u_roughness = mix(u_roughness, 0.92f, u_crackDust);
u_F0 = mix(u_F0, vec3f(0.04f), vec3f(u_crackDust));
}
}
}
}
}
} else {
{
var u_pitTex: f32 = u_fbm2(((u_lp).xy * 52.0f));
var u_fineGrain: f32 = u_vnoise2(((u_lp).xy * 140.0f));
var u_zincCol: vec3f = select((vec3f(0.36f, 0.375f, 0.395f) * (0.85f + (0.32f * u_pitTex))), vec3f((0.38f + (0.12f * u_pitTex))), (u_uLightMode == 1i));
var u_nickelRim: f32 = exp((-pow((u_bi.u_peelSigned / 0.012f), 2.0f)));
var u_nickelCol: vec3f = select(vec3f(0.58f, 0.56f, 0.51f), vec3f(0.56f), (u_uLightMode == 1i));
var u_metalBase: vec3f = mix(u_zincCol, u_nickelCol, vec3f((u_nickelRim * 0.65f)));
var u_pitDark: f32 = st__smoothstep_f32(0.011f, 0.018f, u_bi.u_pitDepth);
u_metalBase = (u_metalBase * (1.0f - (0.38f * u_pitDark)));
var u_rustAmount: f32 = min(max((u_bi.u_whiteRust * (0.72f + (0.45f * u_fineGrain))), 0.0f), 1.0f);
var u_rustCol: vec3f = select((vec3f(0.81f, 0.82f, 0.79f) * (0.90f + (0.14f * u_fineGrain))), vec3f((0.76f + (0.09f * u_fineGrain))), (u_uLightMode == 1i));
u_albedo = mix(u_metalBase, u_rustCol, vec3f(u_rustAmount));
u_metallic = mix(((0.52f + (0.28f * u_nickelRim)) - (0.20f * u_pitDark)), 0.0f, u_rustAmount);
u_roughness = mix(((0.62f + (0.18f * u_pitDark)) - (0.15f * u_nickelRim)), 0.93f, u_rustAmount);
u_F0 = mix(vec3f(0.04f), u_albedo, vec3f(u_metallic));
var u_pitGrad: vec3f = vec3f((u_vnoise2((((u_lp).xy + vec2f(0.002f, 0.0f)) * 130.0f)) - u_vnoise2((((u_lp).xy - vec2f(0.002f, 0.0f)) * 130.0f))), (u_vnoise2((((u_lp).xy + vec2f(0.0f, 0.002f)) * 130.0f)) - u_vnoise2((((u_lp).xy - vec2f(0.0f, 0.002f)) * 130.0f))), 0.0f);
u_Np = normalize((u_Np + (u_pitGrad * (0.35f + (0.30f * u_rustAmount)))));
}
}
var u_lit: vec3f = vec3f(0.0f);
u_lit = (u_lit + (u_evalDirectLight(u_Np, u_V, u_L1, u_C1, u_albedo, u_metallic, u_roughness, u_F0) * u_sh1));
u_lit = (u_lit + (u_evalDirectLight(u_Np, u_V, u_L2, u_C2, u_albedo, u_metallic, u_roughness, u_F0) * u_sh2));
u_lit = (u_lit + (u_evalDirectLight(u_Np, u_V, u_L3, u_C3, u_albedo, u_metallic, u_roughness, u_F0) * (0.35f + (0.65f * u_sh1))));
var u_R: vec3f = reflect((-u_V), u_Np);
var u_NoV: f32 = max(dot(u_Np, u_V), 0.001f);
var u_envSpec: vec3f = u_sampleStudioEnv(u_R, u_roughness);
var u_envDiff: vec3f = u_sampleStudioEnv(u_Np, 0.92f);
var u_Fenv: vec3f = u_F_SchlickRoughness(u_NoV, u_F0, u_roughness);
var u_flakeEdgeBoost: f32 = select(0.0f, (0.28f * pow((1.0f - u_NoV), 2.5f)), (u_isChrome & (u_bi.u_flakeMask > 0.12f)));
var u_kD_env: vec3f = ((1.0f - u_Fenv) * (1.0f - u_metallic));
var u_specAO: f32 = mix((u_ao * u_ao), u_ao, 0.45f);
u_lit = (u_lit + ((((u_kD_env * u_albedo) * u_envDiff) * 0.48f) * u_ao));
u_lit = (u_lit + (((u_envSpec * u_Fenv) * (0.88f + u_flakeEdgeBoost)) * u_specAO));
var u_underBounce: f32 = (st__smoothstep_f32(0.15f, (-0.65f), (u_Np).y) * st__smoothstep_f32(0.45f, 0.0f, (u_p).y));
var u_bounceCol: vec3f = select(vec3f(0.13f, 0.14f, 0.15f), vec3f(0.14f), (u_uLightMode == 1i));
u_lit = (u_lit + (((u_bounceCol * u_albedo) * u_underBounce) * 0.35f));
u_col = u_lit;
}
}
}
} else {
{
u_col = (u_sampleStudioEnv(u_rd, 0.42f) * 0.48f);
}
}
u_col = (u_col * 0.78f);
u_col = u_acesToneMap(u_col);
u_col = mix(vec3f(0.016f), vec3f(0.892f), u_col);
var u_q: vec2f = ((st__fragCoord).xy / ((u_iResolution).xy).xy);
var u_vig: f32 = (0.86f + (0.14f * pow(((((16.0f * (u_q).x) * (u_q).y) * (1.0f - (u_q).x)) * (1.0f - (u_q).y)), 0.22f)));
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
