// Ported from metals/lib/10_lead_free_solder_fillet_and_flux.glsl with glsl-to-wgsl (naga-backed)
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
const u_TAU: f32 = 6.28318530718f;
const u_MAT_BENCH: i32 = 0i;
const u_MAT_PCB_TOP: i32 = 1i;
const u_MAT_PCB_EDGE: i32 = 2i;
const u_MAT_GOLD: i32 = 3i;
const u_MAT_SOLDER: i32 = 4i;
const u_MAT_PIN: i32 = 5i;
const u_MAT_FLUX: i32 = 6i;
const u_PCB_HX: f32 = 1.42f;
const u_PCB_HZ: f32 = 1.12f;
const u_PCB_H: f32 = 0.24f;
const u_PAD_R: f32 = 0.44f;
const u_PIN_R: f32 = 0.105f;
const u_PIN_H: f32 = 1.06f;
struct t_LightRig {
  u_keyDir: vec3f,
  u_keyCol: vec3f,
  u_fillDir: vec3f,
  u_fillCol: vec3f,
  u_rimDir: vec3f,
  u_rimCol: vec3f,
}
struct st__Out {
  @location(0) u_fragColor: vec4f,
}
fn st__smoothstep_f32(a: f32, b: f32, x: f32) -> f32 { let up = select(x >= a, x <= a, (bitcast<u32>(b) & ~bitcast<u32>(a) & u32(0x80000000u)) != u32(0u)); let t = select(clamp((x - a) / (b - a), f32(0.0f), f32(1.0f)), select(f32(0.0f), f32(1.0f), up), a == b); return t * t * (3.0f - 2.0f * t); }
fn u_hash11(st__a0: f32) -> f32 {
var u_p: f32 = st__a0;
u_p = fract((u_p * 0.1031f));
u_p = (u_p * (u_p + 33.33f));
u_p = (u_p * (u_p + u_p));
return fract(u_p);
}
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
fn u_hash33(st__a0: vec3f) -> vec3f {
var u_p3: vec3f = st__a0;
u_p3 = fract((u_p3 * vec3f(0.1031f, 0.1030f, 0.0973f)));
u_p3 = (u_p3 + dot(u_p3, ((u_p3).yxz + 33.33f)));
return fract((((u_p3).xxy + (u_p3).yxx) * (u_p3).zyx));
}
fn u_noise2(st__a0: vec2f) -> f32 {
var u_p: vec2f = st__a0;
var u_i: vec2f = floor(u_p);
var u_f: vec2f = fract(u_p);
var u_u: vec2f = ((u_f * u_f) * (3.0f - (2.0f * u_f)));
var u_a: f32 = u_hash12((u_i + vec2f(0.0f, 0.0f)));
var u_b: f32 = u_hash12((u_i + vec2f(1.0f, 0.0f)));
var u_c: f32 = u_hash12((u_i + vec2f(0.0f, 1.0f)));
var u_d: f32 = u_hash12((u_i + vec2f(1.0f, 1.0f)));
return mix(mix(u_a, u_b, (u_u).x), mix(u_c, u_d, (u_u).x), (u_u).y);
}
fn u_noise3(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_i: vec3f = floor(u_p);
var u_f: vec3f = fract(u_p);
var u_u: vec3f = ((u_f * u_f) * (3.0f - (2.0f * u_f)));
var u_n000: f32 = u_hash12(((u_i).xy + vec2f(((u_i).z * 17.0f), ((u_i).z * 31.0f))));
var u_n100: f32 = u_hash12(((u_i).xy + vec2f((1.0f + ((u_i).z * 17.0f)), ((u_i).z * 31.0f))));
var u_n010: f32 = u_hash12(((u_i).xy + vec2f(((u_i).z * 17.0f), (1.0f + ((u_i).z * 31.0f)))));
var u_n110: f32 = u_hash12(((u_i).xy + vec2f((1.0f + ((u_i).z * 17.0f)), (1.0f + ((u_i).z * 31.0f)))));
var u_z1: f32 = ((u_i).z + 1.0f);
var u_n001: f32 = u_hash12(((u_i).xy + vec2f((u_z1 * 17.0f), (u_z1 * 31.0f))));
var u_n101: f32 = u_hash12(((u_i).xy + vec2f((1.0f + (u_z1 * 17.0f)), (u_z1 * 31.0f))));
var u_n011: f32 = u_hash12(((u_i).xy + vec2f((u_z1 * 17.0f), (1.0f + (u_z1 * 31.0f)))));
var u_n111: f32 = u_hash12(((u_i).xy + vec2f((1.0f + (u_z1 * 17.0f)), (1.0f + (u_z1 * 31.0f)))));
var u_nx00: f32 = mix(u_n000, u_n100, (u_u).x);
var u_nx10: f32 = mix(u_n010, u_n110, (u_u).x);
var u_nx01: f32 = mix(u_n001, u_n101, (u_u).x);
var u_nx11: f32 = mix(u_n011, u_n111, (u_u).x);
return mix(mix(u_nx00, u_nx10, (u_u).y), mix(u_nx01, u_nx11, (u_u).y), (u_u).z);
}
fn u_fbm2(st__a0: vec2f) -> f32 {
var u_p: vec2f = st__a0;
var u_v: f32 = 0.0f;
var u_a: f32 = 0.5f;
var u_m: mat2x2f = mat2x2f(0.80f, (-0.60f), 0.60f, 0.80f);
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 4i))) { break; }
{
{
u_v = (u_v + (u_a * u_noise2(u_p)));
u_p = (((u_m * u_p) * 2.04f) + vec2f(13.1f, 7.7f));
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
u_v = (u_v + (u_a * u_noise3(u_p)));
u_p = ((u_p * 2.03f) + vec3f(7.3f, 11.7f, 5.1f));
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
fn u_voronoi3(st__a0: vec3f) -> vec3f {
var u_x: vec3f = st__a0;
var u_n: vec3f = floor(u_x);
var u_f: vec3f = fract(u_x);
var u_md1: f32 = 8.0f;
var u_md2: f32 = 8.0f;
var u_cid: f32 = 0.0f;
{
var u_k: i32 = (-1i);
loop {
if (!((u_k <= 1i))) { break; }
{
{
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
var u_g: vec3f = vec3f(f32(u_i), f32(u_j), f32(u_k));
var u_o: vec3f = u_hash33((u_n + u_g));
var u_r: vec3f = ((u_g + u_o) - u_f);
var u_d: f32 = dot(u_r, u_r);
if ((u_d < u_md1)) {
{
u_md2 = u_md1;
u_md1 = u_d;
u_cid = (u_o).x;
}
} else {
if ((u_d < u_md2)) {
{
u_md2 = u_d;
}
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
}
}
continuing {
u_k = (u_k + 1i);
}
}
}
return vec3f(sqrt(u_md1), (sqrt(u_md2) - sqrt(u_md1)), u_cid);
}
fn u_sdRoundBox(st__a0: vec3f, st__a1: vec3f, st__a2: f32) -> f32 {
var u_p: vec3f = st__a0;
var u_b: vec3f = st__a1;
var u_r: f32 = st__a2;
var u_q: vec3f = (abs(u_p) - u_b);
return ((length(max(u_q, vec3f(0.0f))) + min(max((u_q).x, max((u_q).y, (u_q).z)), 0.0f)) - u_r);
}
fn u_sdSegment2D(st__a0: vec2f, st__a1: vec2f, st__a2: vec2f) -> f32 {
var u_p: vec2f = st__a0;
var u_a: vec2f = st__a1;
var u_b: vec2f = st__a2;
var u_pa: vec2f = (u_p - u_a);
var u_ba: vec2f = (u_b - u_a);
var u_h: f32 = min(max((dot(u_pa, u_ba) / dot(u_ba, u_ba)), 0.0f), 1.0f);
return length((u_pa - (u_ba * u_h)));
}
fn u_pcbTraceMask(st__a0: vec2f) -> f32 {
var u_p: vec2f = st__a0;
var u_d: f32 = 1e5f;
u_d = min(u_d, u_sdSegment2D(u_p, vec2f(0.40f, 0.0f), vec2f(0.74f, 0.0f)));
u_d = min(u_d, u_sdSegment2D(u_p, vec2f(0.74f, 0.0f), vec2f(1.06f, (-0.32f))));
u_d = min(u_d, u_sdSegment2D(u_p, vec2f(1.06f, (-0.32f)), vec2f(1.40f, (-0.32f))));
u_d = min(u_d, u_sdSegment2D(u_p, vec2f((-0.36f), (-0.18f)), vec2f((-0.62f), (-0.44f))));
u_d = min(u_d, u_sdSegment2D(u_p, vec2f((-0.62f), (-0.44f)), vec2f((-0.88f), (-0.44f))));
u_d = min(u_d, u_sdSegment2D(u_p, vec2f((-1.40f), 0.72f), vec2f((-0.40f), 0.72f)));
u_d = min(u_d, u_sdSegment2D(u_p, vec2f((-0.40f), 0.72f), vec2f((-0.18f), 0.94f)));
u_d = min(u_d, u_sdSegment2D(u_p, vec2f((-0.18f), 0.94f), vec2f(0.68f, 0.94f)));
u_d = min(u_d, u_sdSegment2D(u_p, vec2f(0.68f, 0.94f), vec2f(0.92f, 0.70f)));
u_d = min(u_d, u_sdSegment2D(u_p, vec2f(0.92f, 0.70f), vec2f(0.92f, 0.48f)));
u_d = min(u_d, u_sdSegment2D(u_p, vec2f((-1.40f), 0.82f), vec2f((-0.46f), 0.82f)));
u_d = min(u_d, u_sdSegment2D(u_p, vec2f((-0.46f), 0.82f), vec2f((-0.24f), 1.04f)));
u_d = min(u_d, u_sdSegment2D(u_p, vec2f((-0.24f), 1.04f), vec2f(0.74f, 1.04f)));
u_d = min(u_d, u_sdSegment2D(u_p, vec2f((-1.40f), (-0.82f)), vec2f(0.55f, (-0.82f))));
u_d = min(u_d, u_sdSegment2D(u_p, vec2f(0.55f, (-0.82f)), vec2f(0.82f, (-0.55f))));
u_d = min(u_d, u_sdSegment2D(u_p, vec2f(0.82f, (-0.55f)), vec2f(1.40f, (-0.55f))));
return st__smoothstep_f32(0.036f, 0.022f, u_d);
}
fn u_fluxOuterRadius(st__a0: vec2f) -> f32 {
var u_xz: vec2f = st__a0;
var u_ang: f32 = atan2((u_xz).y, (u_xz).x);
var u_lobe: f32 = ((((0.075f * sin(((u_ang * 2.0f) + 0.6f))) + (0.055f * cos(((u_ang * 3.0f) - 1.1f)))) + (0.032f * sin(((u_ang * 5.0f) + 2.3f)))) + (0.020f * cos(((u_ang * 7.0f) - 0.4f))));
var u_n: f32 = ((u_fbm2(((u_xz * 3.2f) + vec2f(2.4f, (-1.7f)))) - 0.5f) * 0.08f);
var u_coldShrink: f32 = mix(1.0f, 0.92f, min(max(u_uOpen, 0.0f), 1.0f));
return (((0.64f + u_lobe) + u_n) * u_coldShrink);
}
fn u_filletHeight() -> f32 {
var u_cold: f32 = st__smoothstep_f32(0.0f, 1.0f, min(max(u_uOpen, 0.0f), 1.0f));
return mix(0.49f, 0.41f, u_cold);
}
fn u_filletRadiusAt(st__a0: f32, st__a1: f32, st__a2: vec3f) -> f32 {
var u_u: f32 = st__a0;
var u_ang: f32 = st__a1;
var u_p: vec3f = st__a2;
var u_cold: f32 = st__smoothstep_f32(0.0f, 1.0f, min(max(u_uOpen, 0.0f), 1.0f));
var u_rIdeal: f32 = (u_PIN_R + ((0.372f - u_PIN_R) * pow(max((1.0f - u_u), 0.0f), 2.35f)));
var u_idealWave: f32 = (((0.005f * sin(((u_ang * 3.0f) + 0.5f))) + (0.003f * cos(((u_ang * 5.0f) - 1.2f)))) * (1.0f - u_u));
u_rIdeal = (u_rIdeal + u_idealWave);
var u_bulge: f32 = sin((pow(min(max(u_u, 0.0f), 1.0f), 0.72f) * u_PI));
var u_rCold: f32 = ((u_PIN_R + (0.215f * u_bulge)) + ((0.075f * (1.0f - u_u)) * st__smoothstep_f32(0.0f, 0.14f, u_u)));
var u_coldLump: f32 = ((((0.026f * sin((((u_ang * 2.0f) - 0.7f) + (u_u * 2.2f)))) * u_bulge) + ((0.018f * cos((((u_ang * 3.0f) + 1.4f) - (u_u * 3.5f)))) * u_bulge)) + ((0.014f * (u_fbm3(((u_p * 7.5f) + vec3f(1.2f, 3.4f, 2.1f))) - 0.5f)) * (0.35f + (0.65f * u_bulge))));
u_rCold = (u_rCold + u_coldLump);
return mix(u_rIdeal, u_rCold, u_cold);
}
fn u_sdPCB(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_q: vec3f = (u_p - vec3f(0.0f, (u_PCB_H * 0.5f), 0.0f));
var u_bevel: f32 = 0.014f;
var u_d: f32 = u_sdRoundBox(u_q, vec3f((u_PCB_HX - u_bevel), ((u_PCB_H * 0.5f) - u_bevel), (u_PCB_HZ - u_bevel)), u_bevel);
if (((((u_p).y > (u_PCB_H - 0.03f)) & (abs((u_p).x) < u_PCB_HX)) & (abs((u_p).z) < u_PCB_HZ))) {
{
var u_tr: f32 = u_pcbTraceMask((u_p).xz);
u_d = (u_d - ((u_tr * 0.0042f) * st__smoothstep_f32((u_PCB_H - 0.025f), u_PCB_H, (u_p).y)));
}
}
var u_v1: f32 = (length(((u_p).xz - vec2f((-0.88f), (-0.44f)))) - 0.035f);
var u_v2: f32 = (length(((u_p).xz - vec2f(0.92f, 0.48f))) - 0.035f);
var u_holes: f32 = min(u_v1, u_v2);
u_d = max(u_d, (-u_holes));
return u_d;
}
fn u_sdGoldPads(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_r: f32 = length((u_p).xz);
var u_qMain: vec2f = vec2f((u_r - u_PAD_R), (abs(((u_p).y - (u_PCB_H + 0.004f))) - 0.005f));
var u_dMain: f32 = ((length(max(u_qMain, vec2f(0.0f))) + min(max((u_qMain).x, (u_qMain).y), 0.0f)) - 0.002f);
u_dMain = max(u_dMain, (-(u_r - (u_PIN_R - 0.005f))));
var u_r1: f32 = length(((u_p).xz - vec2f((-0.88f), (-0.44f))));
var u_q1: vec2f = vec2f((u_r1 - 0.085f), (abs(((u_p).y - (u_PCB_H + 0.0035f))) - 0.004f));
var u_d1: f32 = ((length(max(u_q1, vec2f(0.0f))) + min(max((u_q1).x, (u_q1).y), 0.0f)) - 0.0015f);
u_d1 = max(u_d1, (-(u_r1 - 0.035f)));
var u_r2: f32 = length(((u_p).xz - vec2f(0.92f, 0.48f)));
var u_q2: vec2f = vec2f((u_r2 - 0.085f), (abs(((u_p).y - (u_PCB_H + 0.0035f))) - 0.004f));
var u_d2: f32 = ((length(max(u_q2, vec2f(0.0f))) + min(max((u_q2).x, (u_q2).y), 0.0f)) - 0.0015f);
u_d2 = max(u_d2, (-(u_r2 - 0.035f)));
return min(u_dMain, min(u_d1, u_d2));
}
fn u_sdLeadPin(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_y0: f32 = (u_PCB_H - 0.02f);
var u_y1: f32 = (u_PCB_H + u_PIN_H);
var u_r: f32 = length((u_p).xz);
var u_tipTaper: f32 = (st__smoothstep_f32((u_y1 - 0.055f), u_y1, (u_p).y) * 0.028f);
var u_dCyl: f32 = (u_r - (u_PIN_R - u_tipTaper));
var u_dY: f32 = max((u_y0 - (u_p).y), ((u_p).y - u_y1));
var u_d: f32 = ((length(max(vec2f(u_dCyl, u_dY), vec2f(0.0f))) + min(max(u_dCyl, u_dY), 0.0f)) - 0.004f);
var u_shear: f32 = ((((u_p).y - (u_y1 - 0.012f)) + (0.14f * (u_p).x)) * 0.99f);
u_d = max(u_d, u_shear);
return u_d;
}
fn u_sdSolderFillet(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_y0: f32 = (u_PCB_H + 0.006f);
var u_hf: f32 = u_filletHeight();
var u_y1: f32 = (u_y0 + u_hf);
var u_r: f32 = length((u_p).xz);
var u_ang: f32 = atan2((u_p).z, (u_p).x);
var u_u: f32 = min(max((((u_p).y - u_y0) / u_hf), 0.0f), 1.0f);
var u_rProf: f32 = u_filletRadiusAt(u_u, u_ang, u_p);
var u_du: f32 = 0.015f;
var u_rPrev: f32 = u_filletRadiusAt(max((u_u - u_du), 0.0f), u_ang, u_p);
var u_rNext: f32 = u_filletRadiusAt(min((u_u + u_du), 1.0f), u_ang, u_p);
var u_drdy: f32 = ((u_rNext - u_rPrev) / (((min((u_u + u_du), 1.0f) - max((u_u - u_du), 0.0f)) * u_hf) + 1e-4f));
var u_dRad: f32 = ((u_r - u_rProf) / sqrt((1.0f + (u_drdy * u_drdy))));
var u_dCap: f32 = max((u_y0 - (u_p).y), ((u_p).y - u_y1));
var u_d: f32 = ((length(max(vec2f(u_dRad, u_dCap), vec2f(0.0f))) + min(max(u_dRad, u_dCap), 0.0f)) - 0.005f);
var u_cold: f32 = st__smoothstep_f32(0.0f, 1.0f, min(max(u_uOpen, 0.0f), 1.0f));
if (((u_cold > 0.01f) & (abs(u_d) < 0.06f))) {
{
var u_v: vec3f = u_voronoi3((u_p * 26.0f));
var u_grain: f32 = ((((u_v).x - 0.35f) * 0.009f) * u_cold);
u_d = (u_d + u_grain);
}
}
return (u_d * 0.85f);
}
fn u_sdFluxHalo(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_r: f32 = length((u_p).xz);
var u_rOut: f32 = u_fluxOuterRadius((u_p).xz);
var u_edgeDist: f32 = (u_rOut - u_r);
var u_t: f32 = min(max((u_edgeDist / max((u_rOut - 0.28f), 0.1f)), 0.0f), 1.0f);
var u_bead: f32 = ((0.0055f * st__smoothstep_f32(0.0f, 0.14f, u_t)) * st__smoothstep_f32(0.36f, 0.12f, u_t));
var u_dome: f32 = ((0.016f * st__smoothstep_f32(0.0f, 0.35f, u_t)) + u_bead);
u_dome = (u_dome + (0.010f * exp(((-max((u_r - 0.36f), 0.0f)) * 14.0f))));
var u_baseH: f32 = (u_PCB_H + select(0.001f, 0.008f, (u_r < u_PAD_R)));
var u_topY: f32 = (u_baseH + u_dome);
var u_dRadial: f32 = (u_r - u_rOut);
var u_dVert: f32 = max(((u_baseH - 0.004f) - (u_p).y), ((u_p).y - u_topY));
var u_d: f32 = ((length(max(vec2f(u_dRadial, u_dVert), vec2f(0.0f))) + min(max(u_dRadial, u_dVert), 0.0f)) - 0.003f);
return u_d;
}
fn u_mapHero(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_d: f32 = u_sdPCB(u_p);
u_d = min(u_d, u_sdGoldPads(u_p));
u_d = min(u_d, u_sdLeadPin(u_p));
u_d = min(u_d, u_sdSolderFillet(u_p));
u_d = min(u_d, u_sdFluxHalo(u_p));
return u_d;
}
fn u_mapHeroMat(st__a0: vec3f) -> vec2f {
var u_p: vec3f = st__a0;
var u_dPCB: f32 = u_sdPCB(u_p);
var u_matPCB: i32 = select(u_MAT_PCB_EDGE, u_MAT_PCB_TOP, ((u_p).y > (u_PCB_H - 0.016f)));
var u_res: vec2f = vec2f(u_dPCB, f32(u_matPCB));
var u_dGold: f32 = u_sdGoldPads(u_p);
if ((u_dGold < (u_res).x)) {
u_res = vec2f(u_dGold, f32(u_MAT_GOLD));
}
var u_dFlux: f32 = u_sdFluxHalo(u_p);
if ((u_dFlux < (u_res).x)) {
u_res = vec2f(u_dFlux, f32(u_MAT_FLUX));
}
var u_dSolder: f32 = u_sdSolderFillet(u_p);
if ((u_dSolder < (u_res).x)) {
u_res = vec2f(u_dSolder, f32(u_MAT_SOLDER));
}
var u_dPin: f32 = u_sdLeadPin(u_p);
if ((u_dPin < (u_res).x)) {
u_res = vec2f(u_dPin, f32(u_MAT_PIN));
}
return u_res;
}
fn u_mapScene(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
return min((u_p).y, u_mapHero(u_p));
}
fn u_calcNormalHero(st__a0: vec3f, st__a1: f32) -> vec3f {
var u_p: vec3f = st__a0;
var u_eps: f32 = st__a1;
const u_k: vec2f = vec2f(1.0f, (-1.0f));
return normalize((((((u_k).xyy * u_mapHero((u_p + ((u_k).xyy * u_eps)))) + ((u_k).yyx * u_mapHero((u_p + ((u_k).yyx * u_eps))))) + ((u_k).yxy * u_mapHero((u_p + ((u_k).yxy * u_eps))))) + ((u_k).xxx * u_mapHero((u_p + ((u_k).xxx * u_eps))))));
}
fn u_calcSoftShadow(st__a0: vec3f, st__a1: vec3f, st__a2: vec3f, st__a3: f32, st__a4: f32) -> f32 {
var u_p: vec3f = st__a0;
var u_N: vec3f = st__a1;
var u_rd: vec3f = st__a2;
var u_maxT: f32 = st__a3;
var u_k: f32 = st__a4;
var u_ro: vec3f = (u_p + (u_N * 0.014f));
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
if ((u_t > u_maxT)) {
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
var u_N: vec3f = st__a1;
var u_occ: f32 = 0.0f;
var u_sca: f32 = 1.0f;
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 5i))) { break; }
{
{
var u_h: f32 = (0.018f + (0.055f * f32(u_i)));
var u_d: f32 = u_mapScene((u_p + (u_N * u_h)));
u_occ = (u_occ + ((u_h - u_d) * u_sca));
u_sca = (u_sca * 0.68f);
}
}
continuing {
u_i = (u_i + 1i);
}
}
}
return min(max((1.0f - (2.2f * u_occ)), 0.12f), 1.0f);
}
fn u_getLightRig(st__a0: i32) -> t_LightRig {
var u_mode: i32 = st__a0;
var u_rig: t_LightRig;
if ((u_mode == 1i)) {
{
u_rig.u_keyDir = normalize(vec3f((-0.62f), 0.72f, 0.48f));
u_rig.u_keyCol = vec3f(3.15f);
u_rig.u_fillDir = normalize(vec3f(0.75f, 0.45f, 0.35f));
u_rig.u_fillCol = vec3f(1.15f);
u_rig.u_rimDir = normalize(vec3f(0.18f, 0.52f, (-0.84f)));
u_rig.u_rimCol = vec3f(1.75f);
}
} else {
if ((u_mode == 2i)) {
{
u_rig.u_keyDir = normalize(vec3f((-0.92f), 0.24f, 0.30f));
u_rig.u_keyCol = vec3f(4.10f, 3.85f, 3.45f);
u_rig.u_fillDir = normalize(vec3f(0.85f, 0.32f, 0.42f));
u_rig.u_fillCol = vec3f(0.62f, 0.70f, 0.82f);
u_rig.u_rimDir = normalize(vec3f(0.30f, 0.28f, (-0.91f)));
u_rig.u_rimCol = vec3f(1.55f, 1.60f, 1.70f);
}
} else {
if ((u_mode == 3i)) {
{
u_rig.u_keyDir = normalize(vec3f((-0.22f), 0.42f, (-0.88f)));
u_rig.u_keyCol = vec3f(4.35f, 3.95f, 3.40f);
u_rig.u_fillDir = normalize(vec3f((-0.65f), 0.55f, 0.52f));
u_rig.u_fillCol = vec3f(0.72f, 0.78f, 0.88f);
u_rig.u_rimDir = normalize(vec3f(0.68f, 0.48f, (-0.55f)));
u_rig.u_rimCol = vec3f(2.40f, 2.25f, 2.05f);
}
} else {
{
u_rig.u_keyDir = normalize(vec3f((-0.58f), 0.74f, 0.46f));
u_rig.u_keyCol = vec3f(3.35f, 3.22f, 3.00f);
u_rig.u_fillDir = normalize(vec3f(0.78f, 0.42f, 0.36f));
u_rig.u_fillCol = vec3f(1.00f, 1.12f, 1.28f);
u_rig.u_rimDir = normalize(vec3f(0.22f, 0.50f, (-0.84f)));
u_rig.u_rimCol = vec3f(1.85f, 1.92f, 2.05f);
}
}
}
}
return u_rig;
}
fn u_sampleStudioEnv(st__a0: vec3f, st__a1: f32, st__a2: i32) -> vec3f {
var u_rd: vec3f = st__a0;
var u_rough: f32 = st__a1;
var u_mode: i32 = st__a2;
var u_y: f32 = (u_rd).y;
var u_blur: f32 = mix(0.025f, 0.45f, (u_rough * u_rough));
var u_baseFloor: vec3f = vec3f(0.045f, 0.048f, 0.055f);
var u_baseWall: vec3f = vec3f(0.11f, 0.12f, 0.135f);
var u_baseCeil: vec3f = vec3f(0.22f, 0.23f, 0.25f);
if ((u_mode == 1i)) {
{
u_baseFloor = vec3f(0.05f);
u_baseWall = vec3f(0.12f);
u_baseCeil = vec3f(0.23f);
}
} else {
if ((u_mode == 2i)) {
{
u_baseFloor = vec3f(0.03f, 0.032f, 0.036f);
u_baseWall = vec3f(0.075f, 0.08f, 0.09f);
u_baseCeil = vec3f(0.14f, 0.145f, 0.16f);
}
} else {
if ((u_mode == 3i)) {
{
u_baseFloor = vec3f(0.035f, 0.038f, 0.042f);
u_baseWall = vec3f(0.08f, 0.085f, 0.095f);
u_baseCeil = vec3f(0.16f, 0.17f, 0.19f);
}
}
}
}
var u_col: vec3f = mix(u_baseFloor, u_baseWall, vec3f(st__smoothstep_f32((-0.20f), 0.18f, u_y)));
u_col = mix(u_col, u_baseCeil, vec3f(st__smoothstep_f32(0.20f, 0.85f, u_y)));
var u_rig: t_LightRig = u_getLightRig(u_mode);
var u_keyAlign: f32 = dot(u_rd, u_rig.u_keyDir);
var u_keyBox: f32 = st__smoothstep_f32((0.76f - (u_blur * 0.45f)), (0.90f + (u_blur * 0.08f)), u_keyAlign);
u_col = (u_col + ((u_rig.u_keyCol * 0.82f) * u_keyBox));
var u_topStripDir: vec3f = normalize(vec3f(0.05f, 0.94f, 0.18f));
var u_topStrip: f32 = st__smoothstep_f32((0.84f - (u_blur * 0.4f)), 0.95f, dot(u_rd, u_topStripDir));
var u_stripTint: vec3f = select(vec3f(0.98f, 0.99f, 1.02f), vec3f(1.0f), (u_mode == 1i));
u_col = (u_col + ((u_stripTint * 1.45f) * u_topStrip));
var u_fillBox: f32 = st__smoothstep_f32((0.74f - (u_blur * 0.45f)), 0.92f, dot(u_rd, u_rig.u_fillDir));
u_col = (u_col + ((u_rig.u_fillCol * 0.65f) * u_fillBox));
var u_rimBox: f32 = st__smoothstep_f32((0.72f - (u_blur * 0.4f)), 0.91f, dot(u_rd, u_rig.u_rimDir));
u_col = (u_col + ((u_rig.u_rimCol * 0.78f) * u_rimBox));
var u_negFlag1: f32 = st__smoothstep_f32((0.78f - (u_blur * 0.25f)), 0.92f, dot(u_rd, normalize(vec3f(0.45f, 0.26f, 0.85f))));
var u_negFlag2: f32 = st__smoothstep_f32((0.80f - (u_blur * 0.25f)), 0.93f, dot(u_rd, normalize(vec3f((-0.82f), 0.30f, (-0.48f)))));
u_col = (u_col * ((1.0f - (0.78f * u_negFlag1)) * (1.0f - (0.72f * u_negFlag2))));
return max(u_col, vec3f(0.015f));
}
fn u_D_GGX(st__a0: f32, st__a1: f32) -> f32 {
var u_NoH: f32 = st__a0;
var u_a: f32 = st__a1;
var u_a2: f32 = (u_a * u_a);
var u_d: f32 = (((u_NoH * u_NoH) * (u_a2 - 1.0f)) + 1.0f);
return (u_a2 / (((u_PI * u_d) * u_d) + 1e-6f));
}
fn u_G_Smith(st__a0: f32, st__a1: f32, st__a2: f32) -> f32 {
var u_NoV: f32 = st__a0;
var u_NoL: f32 = st__a1;
var u_rough: f32 = st__a2;
var u_r: f32 = (u_rough + 1.0f);
var u_k: f32 = ((u_r * u_r) / 8.0f);
var u_gv: f32 = (u_NoV / ((u_NoV * (1.0f - u_k)) + u_k));
var u_gl: f32 = (u_NoL / ((u_NoL * (1.0f - u_k)) + u_k));
return (u_gv * u_gl);
}
fn u_F_Schlick(st__a0: f32, st__a1: vec3f) -> vec3f {
var u_cosTheta: f32 = st__a0;
var u_F0: vec3f = st__a1;
return (u_F0 + ((1.0f - u_F0) * pow(min(max((1.0f - u_cosTheta), 0.0f), 1.0f), 5.0f)));
}
fn u_evalDirectLight(st__a0: vec3f, st__a1: vec3f, st__a2: vec3f, st__a3: vec3f, st__a4: vec3f, st__a5: f32, st__a6: f32, st__a7: vec3f) -> vec3f {
var u_N: vec3f = st__a0;
var u_V: vec3f = st__a1;
var u_L: vec3f = st__a2;
var u_lightCol: vec3f = st__a3;
var u_albedo: vec3f = st__a4;
var u_metallic: f32 = st__a5;
var u_rough: f32 = st__a6;
var u_F0: vec3f = st__a7;
var u_NoL: f32 = max(dot(u_N, u_L), 0.0f);
if ((u_NoL <= 0.0f)) {
return vec3f(0.0f);
}
var u_H: vec3f = normalize((u_V + u_L));
var u_NoV: f32 = max(dot(u_N, u_V), 0.001f);
var u_NoH: f32 = max(dot(u_N, u_H), 0.0f);
var u_VoH: f32 = max(dot(u_V, u_H), 0.0f);
var u_a: f32 = max((u_rough * u_rough), 0.002f);
var u_D: f32 = u_D_GGX(u_NoH, u_a);
var u_G: f32 = u_G_Smith(u_NoV, u_NoL, u_rough);
var u_F: vec3f = u_F_Schlick(u_VoH, u_F0);
var u_spec: vec3f = (((u_D * u_G) * u_F) / max(((4.0f * u_NoV) * u_NoL), 0.001f));
var u_kD: vec3f = ((1.0f - u_F) * (1.0f - u_metallic));
var u_diff: vec3f = ((u_kD * u_albedo) / u_PI);
return (((u_diff + u_spec) * u_lightCol) * u_NoL);
}
fn u_pcbSilkscreen(st__a0: vec2f) -> f32 {
var u_p: vec2f = st__a0;
var u_r: f32 = length(u_p);
var u_ring: f32 = st__smoothstep_f32(0.012f, 0.004f, abs((u_r - 0.56f)));
var u_ang: f32 = atan2((u_p).y, (u_p).x);
var u_arcMask: f32 = st__smoothstep_f32(0.18f, 0.25f, abs(sin((u_ang * 2.0f))));
u_ring = (u_ring * u_arcMask);
var u_dot1: f32 = st__smoothstep_f32(0.042f, 0.030f, length((u_p - vec2f((-0.66f), 0.36f))));
var u_tickX: f32 = st__smoothstep_f32(0.009f, 0.003f, abs((fract((((u_p).x * 4.0f) + 0.5f)) - 0.5f)));
var u_tickBand: f32 = st__smoothstep_f32(0.025f, 0.010f, abs((abs((u_p).y) - 0.99f)));
var u_ticks: f32 = ((u_tickX * u_tickBand) * step(abs((u_p).x), 1.20f));
var u_q: vec2f = (u_p - vec2f((-1.08f), 0.24f));
var u_s: f32 = 1e5f;
u_s = min(u_s, u_sdSegment2D(u_q, vec2f(0.0f, 0.0f), vec2f(0.0f, 0.16f)));
u_s = min(u_s, u_sdSegment2D(u_q, vec2f(0.0f, 0.16f), vec2f(0.08f, 0.16f)));
u_s = min(u_s, u_sdSegment2D(u_q, vec2f(0.08f, 0.16f), vec2f(0.08f, 0.085f)));
u_s = min(u_s, u_sdSegment2D(u_q, vec2f(0.08f, 0.085f), vec2f(0.0f, 0.085f)));
u_s = min(u_s, u_sdSegment2D(u_q, vec2f(0.16f, 0.0f), vec2f(0.16f, 0.16f)));
u_s = min(u_s, u_sdSegment2D(u_q, vec2f(0.13f, 0.13f), vec2f(0.16f, 0.16f)));
u_s = min(u_s, u_sdSegment2D(u_q, vec2f(0.13f, 0.0f), vec2f(0.19f, 0.0f)));
var u_legend: f32 = st__smoothstep_f32(0.013f, 0.006f, u_s);
return min(max(max(max(u_ring, u_dot1), max(u_ticks, u_legend)), 0.0f), 1.0f);
}
fn u_evalPCBSubstrate(st__a0: vec2f, u_albedo: ptr<function, vec3f>, u_metallic: ptr<function, f32>, u_rough: ptr<function, f32>, u_F0: ptr<function, vec3f>, u_microGrad: ptr<function, vec2f>) {
var u_xz: vec2f = st__a0;
var u_r: f32 = length(u_xz);
var u_r1: f32 = length((u_xz - vec2f((-0.88f), (-0.44f))));
var u_r2: f32 = length((u_xz - vec2f(0.92f, 0.48f)));
var u_onGold: bool = (((u_r < u_PAD_R) | (u_r1 < 0.085f)) | (u_r2 < 0.085f));
if (u_onGold) {
{
var u_radial: f32 = u_noise2(vec2f((atan2((u_xz).y, (u_xz).x) * 18.0f), (u_r * 65.0f)));
var u_fine: f32 = u_noise2((u_xz * 120.0f));
(*u_albedo) = (vec3f(0.95f, 0.76f, 0.30f) * (0.94f + (0.10f * u_radial)));
var u_heatRing: f32 = exp(((-max((u_r - 0.36f), 0.0f)) * 18.0f));
(*u_albedo) = mix((*u_albedo), vec3f(0.84f, 0.62f, 0.24f), vec3f((u_heatRing * 0.28f)));
(*u_metallic) = 1.0f;
(*u_F0) = (*u_albedo);
(*u_rough) = mix(0.18f, 0.27f, ((0.6f * u_radial) + (0.4f * u_fine)));
(*u_microGrad) = (vec2f((u_radial - 0.5f), (u_fine - 0.5f)) * 0.025f);
}
} else {
{
var u_wx: f32 = sin(((u_xz).x * 54.0f));
var u_wz: f32 = sin(((u_xz).y * 54.0f));
var u_weave: f32 = (0.5f + (0.5f * (u_wx * u_wz)));
var u_tr: f32 = u_pcbTraceMask(u_xz);
var u_maskClearance: f32 = st__smoothstep_f32((u_PAD_R + 0.032f), (u_PAD_R + 0.008f), u_r);
var u_deepEmerald: vec3f = vec3f(0.018f, 0.145f, 0.068f);
var u_lightEmerald: vec3f = vec3f(0.042f, 0.235f, 0.105f);
var u_traceEmerald: vec3f = vec3f(0.075f, 0.340f, 0.135f);
var u_baseGreen: vec3f = mix(u_deepEmerald, u_lightEmerald, vec3f(((u_weave * 0.75f) + (0.15f * u_fbm2((u_xz * 8.0f))))));
u_baseGreen = mix(u_baseGreen, u_traceEmerald, vec3f((u_tr * 0.85f)));
u_baseGreen = (u_baseGreen * (1.0f - (0.32f * u_maskClearance)));
var u_silk: f32 = u_pcbSilkscreen(u_xz);
(*u_albedo) = mix(u_baseGreen, vec3f(0.86f, 0.87f, 0.84f), vec3f(u_silk));
(*u_metallic) = 0.0f;
(*u_F0) = vec3f(0.042f);
(*u_rough) = mix((0.17f + (0.06f * (1.0f - u_weave))), 0.54f, u_silk);
(*u_microGrad) = ((vec2f((cos(((u_xz).x * 54.0f)) * u_wz), (u_wx * cos(((u_xz).y * 54.0f)))) * 0.022f) * (1.0f - u_silk));
}
}
}
fn u_shadeSurface(st__a0: vec3f, st__a1: vec3f, st__a2: vec3f, st__a3: i32, st__a4: bool) -> vec3f {
var u_p: vec3f = st__a0;
var u_N: vec3f = st__a1;
var u_V: vec3f = st__a2;
var u_matId: i32 = st__a3;
var u_isBench: bool = st__a4;
var u_rig: t_LightRig = u_getLightRig(u_uLightMode);
var u_cold: f32 = st__smoothstep_f32(0.0f, 1.0f, min(max(u_uOpen, 0.0f), 1.0f));
var u_albedo: vec3f = vec3f(0.5f);
var u_metallic: f32 = 0.0f;
var u_rough: f32 = 0.4f;
var u_F0: vec3f = vec3f(0.04f);
var u_Nmod: vec3f = u_N;
if ((u_isBench | (u_matId == u_MAT_BENCH))) {
{
var u_g1: f32 = u_noise2(((u_p).xz * 28.0f));
var u_g2: f32 = u_fbm2(((u_p).xz * 4.5f));
var u_radFade: f32 = st__smoothstep_f32(5.5f, 0.8f, length((u_p).xz));
u_albedo = mix(vec3f(0.036f, 0.039f, 0.045f), vec3f(0.062f, 0.066f, 0.074f), vec3f(((u_radFade * 0.65f) + (u_g2 * 0.35f))));
if ((u_uLightMode == 1i)) {
u_albedo = vec3f(dot(u_albedo, vec3f(0.333f)));
}
u_metallic = 0.0f;
u_F0 = vec3f(0.035f);
u_rough = (0.38f + (0.10f * u_g1));
u_Nmod = normalize((u_N + vec3f(((u_g1 - 0.5f) * 0.018f), 0.0f, ((u_noise2((((u_p).xz * 28.0f) + 7.1f)) - 0.5f) * 0.018f))));
}
} else {
if ((u_matId == u_MAT_PCB_EDGE)) {
{
var u_ply: f32 = ((sin(((u_p).y * 165.0f)) * 0.5f) + 0.5f);
var u_fib: f32 = u_fbm2((vec2f(((u_p).x + (u_p).z), (u_p).y) * 24.0f));
u_albedo = mix(vec3f(0.34f, 0.36f, 0.25f), vec3f(0.49f, 0.51f, 0.37f), vec3f(((0.55f * u_ply) + (0.45f * u_fib))));
u_metallic = 0.0f;
u_F0 = vec3f(0.04f);
u_rough = (0.68f + (0.10f * u_fib));
}
} else {
if (((u_matId == u_MAT_PCB_TOP) | (u_matId == u_MAT_GOLD))) {
{
var u_mg: vec2f;
var st__t0: vec3f = u_albedo;
var st__t1: f32 = u_metallic;
var st__t2: f32 = u_rough;
var st__t3: vec3f = u_F0;
var st__t4: vec2f = u_mg;
u_evalPCBSubstrate((u_p).xz, &st__t0, &st__t1, &st__t2, &st__t3, &st__t4);
u_albedo = st__t0;
u_metallic = st__t1;
u_rough = st__t2;
u_F0 = st__t3;
u_mg = st__t4;
u_Nmod = normalize((u_N + vec3f((u_mg).x, 0.0f, (u_mg).y)));
}
} else {
if ((u_matId == u_MAT_PIN)) {
{
var u_ang: f32 = atan2((u_p).z, (u_p).x);
var u_stria: f32 = u_noise2(vec2f((u_ang * 24.0f), ((u_p).y * 4.5f)));
var u_micro: f32 = u_noise2(vec2f((u_ang * 58.0f), ((u_p).y * 16.0f)));
var u_isCutTip: f32 = (st__smoothstep_f32(((u_PCB_H + u_PIN_H) - 0.022f), ((u_PCB_H + u_PIN_H) - 0.008f), (u_p).y) * st__smoothstep_f32(0.55f, 0.85f, (u_N).y));
var u_tinF0: vec3f = (vec3f(0.84f, 0.85f, 0.87f) * (0.94f + (0.08f * u_stria)));
var u_cuF0: vec3f = vec3f(0.93f, 0.59f, 0.42f);
u_albedo = mix(u_tinF0, u_cuF0, vec3f(u_isCutTip));
u_metallic = 1.0f;
u_F0 = u_albedo;
u_rough = mix(((0.15f + (0.09f * u_stria)) + (0.04f * u_micro)), 0.24f, u_isCutTip);
var u_tangent: vec3f = normalize((vec3f((-(u_p).z), 0.0f, (u_p).x) + 1e-4f));
u_Nmod = normalize((u_N + (((u_tangent * (u_stria - 0.5f)) * 0.055f) * (1.0f - u_isCutTip))));
}
} else {
if ((u_matId == u_MAT_SOLDER)) {
{
var u_vCoarse: vec3f = u_voronoi3((u_p * 24.0f));
var u_vFine: vec3f = u_voronoi3(((u_p * 64.0f) + vec3f(((u_vCoarse).z * 3.1f))));
var u_cellAng: f32 = ((u_vCoarse).z * u_TAU);
var u_dDir: vec2f = vec2f(cos(u_cellAng), sin(u_cellAng));
var u_dendrite: f32 = ((sin(((dot(((u_p).xz * 120.0f), u_dDir) + ((u_p).y * 95.0f)) + ((u_vFine).x * 6.0f))) * 0.5f) + 0.5f);
var u_grainEdge: f32 = st__smoothstep_f32(0.08f, 0.0f, (u_vCoarse).y);
var u_idealF0: vec3f = (vec3f(0.77f, 0.78f, 0.80f) * ((0.94f + (0.08f * (u_vCoarse).z)) - (0.07f * u_grainEdge)));
var u_coldF0: vec3f = (vec3f(0.54f, 0.55f, 0.56f) * ((0.86f + (0.16f * (u_vFine).x)) - (0.16f * u_grainEdge)));
u_albedo = mix(u_idealF0, u_coldF0, vec3f(u_cold));
u_metallic = mix(0.98f, 0.78f, u_cold);
u_F0 = mix(u_albedo, vec3f(0.56f, 0.57f, 0.58f), vec3f((u_cold * 0.25f)));
var u_idealRough: f32 = (((0.15f + (0.09f * u_grainEdge)) + (0.05f * u_dendrite)) + (0.04f * (u_vFine).x));
var u_coldRough: f32 = (((0.46f + (0.24f * u_grainEdge)) + (0.14f * (1.0f - (u_vFine).x))) + (0.08f * u_dendrite));
u_rough = mix(u_idealRough, u_coldRough, u_cold);
var u_cellTilt: vec3f = (u_hash33((floor((u_p * 24.0f)) + ((u_vCoarse).z * 11.0f))) - 0.5f);
var u_fineTilt: vec3f = (u_hash33((floor((u_p * 64.0f)) + ((u_vFine).z * 17.0f))) - 0.5f);
var u_bumpAmp: f32 = mix(0.055f, 0.28f, u_cold);
u_Nmod = normalize((u_N + (((u_cellTilt * 0.65f) + (u_fineTilt * 0.35f)) * u_bumpAmp)));
}
} else {
if ((u_matId == u_MAT_FLUX)) {
{
var u_r: f32 = length((u_p).xz);
var u_rOut: f32 = u_fluxOuterRadius((u_p).xz);
var u_edgeT: f32 = min(max(((u_rOut - u_r) / max((u_rOut - 0.30f), 0.1f)), 0.0f), 1.0f);
var u_ripple: f32 = u_fbm2(((u_p).xz * 22.0f));
var u_bubble: f32 = st__smoothstep_f32(0.86f, 0.94f, u_noise2(((u_p).xz * 65.0f)));
u_Nmod = normalize((u_N + vec3f(((u_ripple - 0.5f) * 0.03f), 0.0f, ((u_noise2((((u_p).xz * 22.0f) + 5.3f)) - 0.5f) * 0.03f))));
var u_refrDir: vec3f = refract((-u_V), u_Nmod, (1.0f / 1.54f));
var u_layerThick: f32 = ((0.015f * st__smoothstep_f32(0.0f, 0.35f, u_edgeT)) + (0.012f * exp(((-max((u_r - 0.36f), 0.0f)) * 12.0f))));
var u_pathLen: f32 = (u_layerThick / max(abs((u_refrDir).y), 0.22f));
var u_subXZ: vec2f = ((u_p).xz + (((u_refrDir).xz * u_pathLen) * 0.45f));
var u_subAlb: vec3f;
var u_subF0: vec3f;
var u_subMet: f32;
var u_subRough: f32;
var u_subMG: vec2f;
var st__t5: vec3f = u_subAlb;
var st__t6: f32 = u_subMet;
var st__t7: f32 = u_subRough;
var st__t8: vec3f = u_subF0;
var st__t9: vec2f = u_subMG;
u_evalPCBSubstrate(u_subXZ, &st__t5, &st__t6, &st__t7, &st__t8, &st__t9);
u_subAlb = st__t5;
u_subMet = st__t6;
u_subRough = st__t7;
u_subF0 = st__t8;
u_subMG = st__t9;
var u_subN: vec3f = normalize(vec3f((u_subMG).x, 1.0f, (u_subMG).y));
var u_shKey: f32 = u_calcSoftShadow(u_p, u_N, u_rig.u_keyDir, 3.0f, 14.0f);
var u_ao: f32 = u_calcAO(u_p, u_N);
var u_subCol: vec3f = vec3f(0.0f);
u_subCol = (u_subCol + (u_evalDirectLight(u_subN, u_V, u_rig.u_keyDir, u_rig.u_keyCol, u_subAlb, u_subMet, u_subRough, u_subF0) * u_shKey));
u_subCol = (u_subCol + (u_evalDirectLight(u_subN, u_V, u_rig.u_fillDir, u_rig.u_fillCol, u_subAlb, u_subMet, u_subRough, u_subF0) * (0.4f + (0.6f * u_ao))));
u_subCol = (u_subCol + (u_evalDirectLight(u_subN, u_V, u_rig.u_rimDir, u_rig.u_rimCol, u_subAlb, u_subMet, u_subRough, u_subF0) * (0.3f + (0.7f * u_ao))));
var u_subEnvDiff: vec3f = u_sampleStudioEnv(u_subN, 0.95f, u_uLightMode);
var u_subEnvSpec: vec3f = u_sampleStudioEnv(reflect((-u_V), u_subN), u_subRough, u_uLightMode);
var u_subFres: vec3f = u_F_Schlick(max(dot(u_subN, u_V), 0.0f), u_subF0);
u_subCol = (u_subCol + (((((u_subEnvDiff * u_subAlb) * (1.0f - u_subMet)) * 0.32f) + ((u_subEnvSpec * u_subFres) * 0.85f)) * u_ao));
var u_sigmaAmber: vec3f = mix(vec3f(10.0f, 26.0f, 82.0f), vec3f(18.0f, 42.0f, 105.0f), vec3f(u_cold));
var u_transmittance: vec3f = exp((((-u_sigmaAmber) * u_pathLen) * 1.45f));
var u_backAlign: f32 = pow(min(max(dot(u_V, (-u_rig.u_keyDir)), 0.0f), 1.0f), 2.5f);
var u_rimAlign: f32 = pow(min(max(dot(u_V, (-u_rig.u_rimDir)), 0.0f), 1.0f), 2.5f);
var u_amberGlow: vec3f = ((vec3f(0.85f, 0.42f, 0.06f) * ((0.14f + (0.45f * u_backAlign)) + (0.35f * u_rimAlign))) * st__smoothstep_f32(0.0f, 0.025f, u_layerThick));
if ((u_uLightMode == 3i)) {
u_amberGlow = (u_amberGlow * 2.4f);
}
var u_underLayer: vec3f = ((u_subCol * u_transmittance) + ((u_amberGlow * (1.0f - (u_transmittance).z)) * (0.4f + (0.6f * u_shKey))));
u_underLayer = mix(u_underLayer, vec3f(0.65f, 0.38f, 0.12f), vec3f((u_bubble * 0.25f)));
var u_fluxRough: f32 = (mix(0.045f, 0.14f, u_cold) + (0.02f * u_ripple));
var u_F: vec3f = u_F_Schlick(max(dot(u_Nmod, u_V), 0.0f), vec3f(0.045f));
var u_specDirect: vec3f = vec3f(0.0f);
u_specDirect = (u_specDirect + (u_evalDirectLight(u_Nmod, u_V, u_rig.u_keyDir, u_rig.u_keyCol, vec3f(0.0f), 0.0f, u_fluxRough, vec3f(0.045f)) * u_shKey));
u_specDirect = (u_specDirect + u_evalDirectLight(u_Nmod, u_V, u_rig.u_fillDir, u_rig.u_fillCol, vec3f(0.0f), 0.0f, u_fluxRough, vec3f(0.045f)));
u_specDirect = (u_specDirect + u_evalDirectLight(u_Nmod, u_V, u_rig.u_rimDir, u_rig.u_rimCol, vec3f(0.0f), 0.0f, u_fluxRough, vec3f(0.045f)));
var u_specEnv: vec3f = ((u_sampleStudioEnv(reflect((-u_V), u_Nmod), u_fluxRough, u_uLightMode) * u_F) * (0.55f + (0.45f * u_ao)));
return (((u_underLayer * (1.0f - u_F)) + u_specDirect) + u_specEnv);
}
}
}
}
}
}
}
var u_shKey: f32 = u_calcSoftShadow(u_p, u_N, u_rig.u_keyDir, 3.8f, 14.0f);
var u_shRim: f32 = u_calcSoftShadow(u_p, u_N, u_rig.u_rimDir, 3.2f, 10.0f);
var u_ao: f32 = u_calcAO(u_p, u_N);
var u_col: vec3f = vec3f(0.0f);
u_col = (u_col + (u_evalDirectLight(u_Nmod, u_V, u_rig.u_keyDir, u_rig.u_keyCol, u_albedo, u_metallic, u_rough, u_F0) * u_shKey));
u_col = (u_col + (u_evalDirectLight(u_Nmod, u_V, u_rig.u_fillDir, u_rig.u_fillCol, u_albedo, u_metallic, u_rough, u_F0) * (0.35f + (0.65f * u_ao))));
u_col = (u_col + (u_evalDirectLight(u_Nmod, u_V, u_rig.u_rimDir, u_rig.u_rimCol, u_albedo, u_metallic, u_rough, u_F0) * mix(0.25f, 1.0f, u_shRim)));
var u_R: vec3f = reflect((-u_V), u_Nmod);
var u_NoV: f32 = max(dot(u_Nmod, u_V), 0.0f);
var u_F_env: vec3f = u_F_Schlick(u_NoV, u_F0);
var u_kD: vec3f = ((1.0f - u_F_env) * (1.0f - u_metallic));
var u_envDiff: vec3f = u_sampleStudioEnv(u_Nmod, 0.96f, u_uLightMode);
var u_envSpec: vec3f = u_sampleStudioEnv(u_R, u_rough, u_uLightMode);
var u_specAO: f32 = min(max(((pow((u_NoV + u_ao), exp2((((-16.0f) * u_rough) - 1.0f))) - 1.0f) + u_ao), 0.15f), 1.0f);
u_col = (u_col + ((((u_kD * u_albedo) * u_envDiff) * 0.34f) * u_ao));
u_col = (u_col + (((u_envSpec * u_F_env) * mix(0.95f, 0.55f, u_rough)) * u_specAO));
if ((u_matId == u_MAT_SOLDER)) {
{
var u_bounceMask: f32 = (st__smoothstep_f32((u_PCB_H + 0.24f), (u_PCB_H + 0.02f), (u_p).y) * max((((-(u_Nmod).y) * 0.5f) + 0.5f), 0.0f));
var u_padBounce: vec3f = mix(vec3f(0.22f, 0.16f, 0.05f), vec3f(0.08f, 0.08f, 0.08f), vec3f(f32((u_uLightMode == 1i))));
u_col = (u_col + ((((u_padBounce * u_albedo) * u_bounceMask) * 0.22f) * u_ao));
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
var u_uv: vec2f = (((st__fragCoord).xy - (0.5f * (u_iResolution).xy)) / min(((u_iResolution).xy).x, ((u_iResolution).xy).y));
var u_orbit: f32 = (0.54f + (0.16f * sin((u_iTime * 0.28f))));
var u_ta: vec3f;
var u_ro: vec3f;
var u_focal: f32;
if ((u_uCamMode == 1i)) {
{
u_ta = vec3f(0.03f, 0.41f, 0.0f);
var u_dist: f32 = 1.32f;
u_ro = (u_ta + vec3f((sin(u_orbit) * u_dist), 0.62f, (cos(u_orbit) * u_dist)));
u_focal = 1.95f;
}
} else {
{
u_ta = vec3f(0.0f, 0.38f, 0.02f);
var u_dist: f32 = 3.10f;
u_ro = (u_ta + vec3f((sin(u_orbit) * u_dist), 1.62f, (cos(u_orbit) * u_dist)));
u_focal = 1.78f;
}
}
var u_cw: vec3f = normalize((u_ta - u_ro));
var u_cu: vec3f = normalize(cross(u_cw, vec3f(0.0f, 1.0f, 0.0f)));
var u_cv: vec3f = cross(u_cu, u_cw);
var u_rd: vec3f = normalize(((((u_uv).x * u_cu) + ((u_uv).y * u_cv)) + (u_focal * u_cw)));
var u_t: f32 = 0.0f;
var u_tMax: f32 = 16.0f;
var u_hit: bool = false;
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 128i))) { break; }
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
var u_dHero: f32 = u_mapHero(u_p);
var u_isBench: bool = ((u_p).y <= (u_dHero + 0.001f));
var u_N: vec3f;
var u_matId: i32;
if (u_isBench) {
{
u_N = vec3f(0.0f, 1.0f, 0.0f);
u_matId = u_MAT_BENCH;
}
} else {
{
var u_eps: f32 = mix(0.0008f, 0.0004f, f32((u_uCamMode == 1i)));
u_N = u_calcNormalHero(u_p, u_eps);
u_matId = i32(((u_mapHeroMat(u_p)).y + 0.5f));
}
}
u_col = u_shadeSurface(u_p, u_N, (-u_rd), u_matId, u_isBench);
if (u_isBench) {
{
var u_fog: f32 = (1.0f - exp((((-0.0045f) * u_t) * u_t)));
var u_bgCol: vec3f = (u_sampleStudioEnv(u_rd, 0.55f, u_uLightMode) * 0.45f);
u_col = mix(u_col, u_bgCol, vec3f(min(max(u_fog, 0.0f), 0.85f)));
}
}
}
} else {
{
u_col = (u_sampleStudioEnv(u_rd, 0.65f, u_uLightMode) * 0.42f);
}
}
var u_exposure: f32 = select(select(0.98f, 0.92f, (u_uLightMode == 3i)), 1.02f, (u_uLightMode == 2i));
u_col = (u_acesToneMap((u_col * u_exposure)) * 0.88f);
var u_vig: f32 = (1.0f - (0.14f * dot(u_uv, u_uv)));
u_col = (u_col * min(max(u_vig, 0.82f), 1.0f));
u_col = pow(max(u_col, vec3f(0.0f)), vec3f((1.0f / 2.2f)));
if ((u_uLightMode == 1i)) {
{
u_col = vec3f(dot(u_col, vec3f(0.2126f, 0.7152f, 0.0722f)));
}
}
var u_dither: f32 = ((u_hash12((st__fragCoord).xy) - 0.5f) / 255.0f);
u_col = min(max((u_col + u_dither), vec3f(0.0f)), vec3f(1.0f));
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
