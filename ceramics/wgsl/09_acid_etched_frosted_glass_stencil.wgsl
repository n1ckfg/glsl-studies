// Ported from ceramics/lib/09_acid_etched_frosted_glass_stencil.glsl with glsl-to-wgsl (naga-backed)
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
const u_PI: f32 = 3.14159265f;
const u_FAR: f32 = 22.0f;
const u_GLASS_HX: f32 = 0.80f;
const u_GLASS_HY: f32 = 0.60f;
const u_GLASS_HZ: f32 = 0.068f;
const u_GLASS_BEVEL: f32 = 0.036f;
const u_GLASS_YAW: f32 = (-0.21f);
const u_GLASS_TILT: f32 = 0.055f;
const u_GLASS_PIVOT: vec3f = vec3f(0.0f, 0.0f, 0.14f);
const u_CARD_HX: f32 = 1.32f;
const u_CARD_H: f32 = 1.56f;
const u_CARD_HZ: f32 = 0.022f;
struct st__Out {
  @location(0) u_fragColor: vec4f,
}
fn st__smoothstep_f32(a: f32, b: f32, x: f32) -> f32 { let up = select(x >= a, x <= a, (bitcast<u32>(b) & ~bitcast<u32>(a) & u32(0x80000000u)) != u32(0u)); let t = select(clamp((x - a) / (b - a), f32(0.0f), f32(1.0f)), select(f32(0.0f), f32(1.0f), up), a == b); return t * t * (3.0f - 2.0f * t); }
fn u_sat(st__a0: f32) -> f32 {
var u_x: f32 = st__a0;
return min(max(u_x, 0.0f), 1.0f);
}
fn u_sq(st__a0: f32) -> f32 {
var u_x: f32 = st__a0;
return (u_x * u_x);
}
fn u_smin(st__a0: f32, st__a1: f32, st__a2: f32) -> f32 {
var u_a: f32 = st__a0;
var u_b: f32 = st__a1;
var u_k: f32 = st__a2;
var u_h: f32 = (max((u_k - abs((u_a - u_b))), 0.0f) / max(u_k, 1e-6f));
return (min(u_a, u_b) - (((u_h * u_h) * u_k) * 0.25f));
}
fn u_smax(st__a0: f32, st__a1: f32, st__a2: f32) -> f32 {
var u_a: f32 = st__a0;
var u_b: f32 = st__a1;
var u_k: f32 = st__a2;
return (-u_smin((-u_a), (-u_b), u_k));
}
fn u_rot2(st__a0: f32) -> mat2x2f {
var u_a: f32 = st__a0;
var u_c: f32 = cos(u_a);
var u_s: f32 = sin(u_a);
return mat2x2f(u_c, u_s, (-u_s), u_c);
}
fn u_safeNorm(st__a0: vec3f) -> vec3f {
var u_v: vec3f = st__a0;
var u_l: f32 = length(u_v);
return select(vec3f(0.0f, 1.0f, 0.0f), (u_v / u_l), (u_l > 1e-6f));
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
fn u_hash13(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_k: vec3u = vec3u(vec3i(floor(u_p)));
var u_v: u32 = ((((u_k).x * 2246822519u) ^ ((u_k).y * 3266489917u)) ^ ((u_k).z * 668265263u));
u_v = ((u_v ^ (u_v >> 13u)) * 2246822519u);
return (f32((u_v >> 8u)) / 16777216.0f);
}
fn u_vnoise(st__a0: vec2f) -> f32 {
var u_p: vec2f = st__a0;
var u_i: vec2f = floor(u_p);
var u_f: vec2f = (u_p - u_i);
var u_u: vec2f = ((u_f * u_f) * (3.0f - (2.0f * u_f)));
var u_a: f32 = u_hash12(u_i);
var u_b: f32 = u_hash12((u_i + vec2f(1.0f, 0.0f)));
var u_c: f32 = u_hash12((u_i + vec2f(0.0f, 1.0f)));
var u_d: f32 = u_hash12((u_i + vec2f(1.0f, 1.0f)));
return mix(mix(u_a, u_b, (u_u).x), mix(u_c, u_d, (u_u).x), (u_u).y);
}
fn u_voronoiPit(st__a0: vec2f) -> vec2f {
var u_x: vec2f = st__a0;
var u_n: vec2f = floor(u_x);
var u_f: vec2f = (u_x - u_n);
var u_md: f32 = 8.0f;
var u_bestCell: vec2f = vec2f(0.0f);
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
var u_o: vec2f = (0.12f + (0.76f * u_hash22((u_n + u_g))));
var u_r: vec2f = ((u_g + u_o) - u_f);
var u_d: f32 = dot(u_r, u_r);
if ((u_d < u_md)) {
{
u_md = u_d;
u_bestCell = (u_n + u_g);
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
return vec2f(sqrt(max(u_md, 0.0f)), u_hash12(u_bestCell));
}
fn u_sdBox(st__a0: vec3f, st__a1: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_b: vec3f = st__a1;
var u_q: vec3f = (abs(u_p) - u_b);
return (length(max(u_q, vec3f(0.0f))) + min(max((u_q).x, max((u_q).y, (u_q).z)), 0.0f));
}
fn u_sdBox2(st__a0: vec2f, st__a1: vec2f) -> f32 {
var u_p: vec2f = st__a0;
var u_b: vec2f = st__a1;
var u_q: vec2f = (abs(u_p) - u_b);
return (length(max(u_q, vec2f(0.0f))) + min(max((u_q).x, (u_q).y), 0.0f));
}
fn u_getCardZ() -> f32 {
return mix((-0.44f), (-1.66f), u_sat(u_uOpen));
}
fn u_toGlassLocal(st__a0: vec3f) -> vec3f {
var u_p: vec3f = st__a0;
var u_q: vec3f = (u_p - u_GLASS_PIVOT);
let st__t0: vec2f = (u_rot2((-u_GLASS_YAW)) * (u_q).xz);
u_q.x = st__t0.x;
u_q.z = st__t0.y;
let st__t1: vec2f = (u_rot2((-u_GLASS_TILT)) * (u_q).yz);
u_q.y = st__t1.x;
u_q.z = st__t1.y;
return u_q;
}
fn u_glassDirToWorld(st__a0: vec3f) -> vec3f {
var u_d: vec3f = st__a0;
var u_q: vec3f = u_d;
let st__t2: vec2f = (u_rot2(u_GLASS_TILT) * (u_q).yz);
u_q.y = st__t2.x;
u_q.z = st__t2.y;
let st__t3: vec2f = (u_rot2(u_GLASS_YAW) * (u_q).xz);
u_q.x = st__t3.x;
u_q.z = st__t3.y;
return u_q;
}
fn u_stencilSDF(st__a0: vec2f) -> f32 {
var u_uv: vec2f = st__a0;
var u_innerFrame: f32 = u_sdBox2(u_uv, vec2f(((u_GLASS_HX - u_GLASS_BEVEL) - 0.055f), ((u_GLASS_HY - u_GLASS_BEVEL) - 0.055f)));
var u_dDiag: f32 = ((((u_uv).x * 0.80f) + ((u_uv).y * 0.60f)) - 0.02f);
var u_dOculus: f32 = (length((u_uv - vec2f((-0.27f), 0.07f))) - 0.225f);
var u_dInnerRing: f32 = (abs((length((u_uv - vec2f((-0.27f), 0.07f))) - 0.115f)) - 0.022f);
var u_frost: f32 = max(u_dDiag, (-u_dOculus));
u_frost = min(u_frost, u_dInnerRing);
var u_bar1: f32 = u_sdBox2((u_uv - vec2f(0.32f, 0.25f)), vec2f(0.24f, 0.042f));
var u_bar2: f32 = u_sdBox2((u_uv - vec2f(0.35f, 0.09f)), vec2f(0.21f, 0.042f));
var u_bar3: f32 = u_sdBox2((u_uv - vec2f(0.38f, (-0.07f))), vec2f(0.18f, 0.042f));
var u_fiducial: f32 = u_sdBox2((u_uv - vec2f(0.42f, (-0.30f))), vec2f(0.11f, 0.11f));
var u_fidHole: f32 = u_sdBox2((u_uv - vec2f(0.42f, (-0.30f))), vec2f(0.052f, 0.052f));
var u_fidRing: f32 = max(u_fiducial, (-u_fidHole));
u_frost = min(u_frost, min(min(u_bar1, u_bar2), min(u_bar3, u_fidRing)));
return max(u_frost, u_innerFrame);
}
fn u_frostMask(st__a0: vec3f, st__a1: f32) -> f32 {
var u_g: vec3f = st__a0;
var u_edgeW: f32 = st__a1;
var u_onFront: f32 = st__smoothstep_f32((u_GLASS_HZ - (u_GLASS_BEVEL * 0.65f)), (u_GLASS_HZ - 0.012f), (u_g).z);
if ((u_onFront <= 0.001f)) {
return 0.0f;
}
var u_uv: vec2f = vec2f((u_g).x, ((u_g).y - u_GLASS_HY));
var u_s: f32 = u_stencilSDF(u_uv);
return (u_onFront * (1.0f - st__smoothstep_f32((-u_edgeW), u_edgeW, u_s)));
}
fn u_mapGlass(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_bc: vec3f = (u_p - vec3f(0.0f, 0.62f, 0.14f));
var u_bSph: f32 = (length(u_bc) - 1.18f);
if ((u_bSph > 0.25f)) {
return u_bSph;
}
var u_g: vec3f = u_toGlassLocal(u_p);
var u_q: vec3f = abs(vec3f((u_g).x, ((u_g).y - u_GLASS_HY), (u_g).z));
var u_dBox: f32 = u_sdBox(u_q, vec3f(u_GLASS_HX, u_GLASS_HY, u_GLASS_HZ));
var u_dBevelXZ: f32 = (((((u_q).x - u_GLASS_HX) + ((u_q).z - u_GLASS_HZ)) + u_GLASS_BEVEL) * 0.70710678f);
var u_dBevelYZ: f32 = (((((u_q).y - u_GLASS_HY) + ((u_q).z - u_GLASS_HZ)) + u_GLASS_BEVEL) * 0.70710678f);
var u_dBevelXY: f32 = (((((u_q).x - u_GLASS_HX) + ((u_q).y - u_GLASS_HY)) + 0.018f) * 0.70710678f);
var u_d: f32 = u_smax(u_dBox, max(u_dBevelXZ, u_dBevelYZ), 0.0045f);
u_d = u_smax(u_d, u_dBevelXY, 0.004f);
u_d = u_smax(u_d, (-(u_p).y), 0.003f);
if (((u_d < 0.04f) & ((u_g).z > (u_GLASS_HZ - 0.025f)))) {
{
var u_uv: vec2f = vec2f((u_g).x, ((u_g).y - u_GLASS_HY));
var u_s: f32 = u_stencilSDF(u_uv);
var u_stepMask: f32 = (1.0f - st__smoothstep_f32((-0.0032f), 0.0032f, u_s));
var u_frontWeight: f32 = st__smoothstep_f32((u_GLASS_HZ - 0.025f), (u_GLASS_HZ - 0.004f), (u_g).z);
u_d = (u_d + ((0.0048f * u_stepMask) * u_frontWeight));
}
}
return (u_d * 0.85f);
}
fn u_mapCard(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_cz: f32 = u_getCardZ();
var u_q: vec3f = (u_p - vec3f(0.0f, (u_CARD_H * 0.5f), (u_cz - u_CARD_HZ)));
var u_d: f32 = u_sdBox(u_q, vec3f(u_CARD_HX, (u_CARD_H * 0.5f), u_CARD_HZ));
return u_smax(u_d, (-(u_p).y), 0.002f);
}
fn u_map(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
return min(u_mapGlass(u_p), u_mapCard(u_p));
}
fn u_mapSceneMat(st__a0: vec3f) -> vec2f {
var u_p: vec3f = st__a0;
var u_dg: f32 = u_mapGlass(u_p);
var u_dc: f32 = u_mapCard(u_p);
return select(vec2f(u_dc, 2.0f), vec2f(u_dg, 1.0f), (u_dg < u_dc));
}
fn u_calcGlassNormal(st__a0: vec3f) -> vec3f {
var u_p: vec3f = st__a0;
const u_e: vec2f = vec2f(0.0009f, 0.0f);
return u_safeNorm(vec3f((u_mapGlass((u_p + (u_e).xyy)) - u_mapGlass((u_p - (u_e).xyy))), (u_mapGlass((u_p + (u_e).yxy)) - u_mapGlass((u_p - (u_e).yxy))), (u_mapGlass((u_p + (u_e).yyx)) - u_mapGlass((u_p - (u_e).yyx)))));
}
fn u_calcCardNormal(st__a0: vec3f) -> vec3f {
var u_p: vec3f = st__a0;
const u_e: vec2f = vec2f(0.0012f, 0.0f);
return u_safeNorm(vec3f((u_mapCard((u_p + (u_e).xyy)) - u_mapCard((u_p - (u_e).xyy))), (u_mapCard((u_p + (u_e).yxy)) - u_mapCard((u_p - (u_e).yxy))), (u_mapCard((u_p + (u_e).yyx)) - u_mapCard((u_p - (u_e).yyx)))));
}
fn u_tracePrimary(st__a0: vec3f, st__a1: vec3f, st__a2: f32) -> vec2f {
var u_ro: vec3f = st__a0;
var u_rd: vec3f = st__a1;
var u_maxT: f32 = st__a2;
var u_t: f32 = 0.002f;
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 150i))) { break; }
{
{
var u_m: vec2f = u_mapSceneMat((u_ro + (u_rd * u_t)));
if (((u_m).x < 0.00055f)) {
return vec2f(u_t, (u_m).y);
}
u_t = (u_t + max(0.0005f, ((u_m).x * 0.90f)));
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
return vec2f((-1.0f), 0.0f);
}
fn u_traceGlassExit(st__a0: vec3f, st__a1: vec3f) -> f32 {
var u_ro: vec3f = st__a0;
var u_rd: vec3f = st__a1;
var u_t: f32 = 0.008f;
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 72i))) { break; }
{
{
var u_d: f32 = u_mapGlass((u_ro + (u_rd * u_t)));
if ((u_d > (-0.0004f))) {
return u_t;
}
u_t = (u_t + max(0.0018f, ((-u_d) * 0.85f)));
if ((u_t > 2.2f)) {
break;
}
}
}
continuing {
u_i = (u_i + 1i);
}
}
}
return u_t;
}
fn u_getKeyDir(st__a0: i32) -> vec3f {
var u_lightMode: i32 = st__a0;
if ((u_lightMode == 2i)) {
return u_safeNorm(vec3f((-3.6f), 0.92f, 1.05f));
}
if ((u_lightMode == 3i)) {
return u_safeNorm(vec3f(0.25f, 1.55f, (-3.4f)));
}
var u_sway: f32 = (0.07f * sin((u_iTime * 0.6f)));
return u_safeNorm(vec3f(((-2.3f) + u_sway), 3.6f, 2.3f));
}
fn u_studioSky(st__a0: vec3f, st__a1: vec3f, st__a2: f32, st__a3: i32) -> vec3f {
var u_d: vec3f = st__a0;
var u_p: vec3f = st__a1;
var u_rough: f32 = st__a2;
var u_lightMode: i32 = st__a3;
var u_base: vec3f = mix(vec3f(0.036f, 0.042f, 0.052f), vec3f(0.21f, 0.25f, 0.30f), vec3f(st__smoothstep_f32((-0.22f), 0.82f, (u_d).y)));
var u_a: vec3f = u_safeNorm((u_d + vec3f((0.05f * (u_p).x), (0.02f * (u_p).y), (0.06f * (u_p).z))));
var u_uv: vec2f = ((u_a).xz / max(0.15f, (u_a).y));
var u_blur: f32 = (0.055f + (u_rough * 0.85f));
var u_keyPanel: f32 = (1.0f - st__smoothstep_f32((-u_blur), u_blur, max((abs(((u_uv).x + 0.56f)) - 0.62f), (abs(((u_uv).y + 0.25f)) - 0.78f))));
var u_sideStrip: f32 = (1.0f - st__smoothstep_f32((-u_blur), u_blur, max((abs(((u_uv).x - 1.32f)) - 0.16f), (abs(((u_uv).y - 0.18f)) - 1.50f))));
var u_negFlag: f32 = (1.0f - st__smoothstep_f32((-u_blur), u_blur, max((abs(((u_uv).y - 1.48f)) - 0.30f), (abs((u_uv).x) - 1.75f))));
var u_above: f32 = st__smoothstep_f32(0.04f, 0.22f, (u_a).y);
var u_az: f32 = atan2((u_a).z, ((u_a).x + 1e-6f));
var u_sideWindow: f32 = ((exp((-u_sq(((u_az - 2.38f) / (0.16f + (u_rough * 0.52f)))))) * st__smoothstep_f32((-0.18f), 0.06f, (u_a).y)) * (1.0f - st__smoothstep_f32(0.48f, 0.82f, (u_a).y)));
if ((u_lightMode == 1i)) {
{
var u_g: vec3f = (vec3f(dot(u_base, vec3f(0.333f))) * 0.72f);
u_g = (((u_g * (1.0f - ((0.86f * u_negFlag) * u_above))) + (u_above * ((1.18f * u_keyPanel) + (0.78f * u_sideStrip)))) + (0.62f * u_sideWindow));
return u_g;
}
}
if ((u_lightMode == 2i)) {
{
var u_rake: f32 = ((exp((-u_sq(((u_az + 2.05f) / (0.13f + (u_rough * 0.42f)))))) * st__smoothstep_f32((-0.08f), 0.08f, (u_a).y)) * (1.0f - st__smoothstep_f32(0.24f, 0.48f, (u_a).y)));
return (((u_base * 0.42f) + (vec3f(2.85f, 2.62f, 2.32f) * u_rake)) + ((u_above * vec3f(0.45f, 0.54f, 0.66f)) * u_sideStrip));
}
}
if ((u_lightMode == 3i)) {
{
var u_backBox: f32 = ((exp((-u_sq(((u_az + 1.57f) / (0.34f + (u_rough * 0.52f)))))) * st__smoothstep_f32((-0.06f), 0.16f, (u_a).y)) * (1.0f - st__smoothstep_f32(0.58f, 0.90f, (u_a).y)));
return (((u_base * 0.34f) + (vec3f(3.15f, 2.98f, 2.75f) * u_backBox)) + ((u_above * vec3f(0.42f, 0.48f, 0.58f)) * u_keyPanel));
}
}
var u_col: vec3f = ((u_base * 0.76f) * (1.0f - ((0.88f * u_negFlag) * u_above)));
u_col = (u_col + (u_above * ((vec3f(1.68f, 1.62f, 1.54f) * u_keyPanel) + (vec3f(1.08f, 1.32f, 1.62f) * u_sideStrip))));
u_col = (u_col + (vec3f(1.05f, 0.96f, 0.86f) * u_sideWindow));
return u_col;
}
fn u_ggxSpec(st__a0: vec3f, st__a1: vec3f, st__a2: vec3f, st__a3: f32) -> f32 {
var u_n: vec3f = st__a0;
var u_v: vec3f = st__a1;
var u_l: vec3f = st__a2;
var u_rough: f32 = st__a3;
var u_h: vec3f = u_safeNorm((u_v + u_l));
var u_ndl: f32 = max(dot(u_n, u_l), 0.0f);
var u_ndv: f32 = max(dot(u_n, u_v), 0.01f);
var u_ndh: f32 = max(dot(u_n, u_h), 0.0f);
var u_a2: f32 = max(0.0008f, pow(min(max(u_rough, 0.025f), 0.98f), 4.0f));
var u_d: f32 = (u_a2 / (u_PI * u_sq((((u_ndh * u_ndh) * (u_a2 - 1.0f)) + 1.0f))));
return min(8.0f, ((u_d * u_ndl) / ((4.0f * (u_ndl + 0.12f)) * (u_ndv + 0.12f))));
}
fn u_evalCardPattern(st__a0: vec2f, st__a1: f32, st__a2: i32) -> vec3f {
var u_pXY: vec2f = st__a0;
var u_blurR: f32 = st__a1;
var u_lightMode: i32 = st__a2;
var u_bw: f32 = max(0.0022f, u_blurR);
var u_paper: vec3f = vec3f(0.91f, 0.90f, 0.865f);
var u_ink: vec3f = vec3f(0.048f, 0.052f, 0.060f);
var u_redAccent: vec3f = vec3f(0.76f, 0.15f, 0.11f);
var u_blueAccent: vec3f = vec3f(0.12f, 0.31f, 0.58f);
var u_grainVis: f32 = exp((-u_sq((u_bw * 45.0f))));
var u_paperGrain: f32 = (((u_vnoise((u_pXY * 95.0f)) - 0.5f) * 0.022f) * u_grainVis);
var u_col: vec3f = (u_paper + u_paperGrain);
var u_majorStep: f32 = 0.32f;
var u_gMaj: vec2f = (abs((fract(((u_pXY / u_majorStep) + 0.5f)) - 0.5f)) * u_majorStep);
var u_dMaj: f32 = min((u_gMaj).x, (u_gMaj).y);
var u_majHW: f32 = 0.0075f;
var u_majCov: f32 = ((1.0f - st__smoothstep_f32(max(0.0f, (u_majHW - u_bw)), (u_majHW + (u_bw * 1.35f)), u_dMaj)) * (u_majHW / max(u_majHW, (u_bw * 0.65f))));
var u_minorStep: f32 = 0.16f;
var u_gMin: vec2f = (abs((fract(((u_pXY / u_minorStep) + 0.5f)) - 0.5f)) * u_minorStep);
var u_dMin: f32 = min((u_gMin).x, (u_gMin).y);
var u_minHW: f32 = 0.0032f;
var u_minCov: f32 = (((1.0f - st__smoothstep_f32(max(0.0f, (u_minHW - u_bw)), (u_minHW + (u_bw * 1.35f)), u_dMin)) * (u_minHW / max(u_minHW, (u_bw * 0.85f)))) * exp((-u_sq((u_bw * 16.0f)))));
u_col = mix(u_col, u_ink, vec3f(u_sat(max((u_majCov * 0.88f), (u_minCov * 0.55f)))));
var u_barUV: vec2f = (u_pXY - vec2f((-0.56f), 0.86f));
var u_inBarBox: f32 = (1.0f - st__smoothstep_f32((-u_bw), u_bw, u_sdBox2(u_barUV, vec2f(0.46f, 0.34f))));
var u_barPeriod: f32 = 0.11f;
var u_barPhase: f32 = sin(((u_barUV).x * ((2.0f * u_PI) / u_barPeriod)));
var u_barAtten: f32 = exp(((-0.5f) * u_sq(((((2.0f * u_PI) / u_barPeriod) * u_bw) * 0.55f))));
var u_barVal: f32 = (0.5f + ((0.5f * min(max((u_barPhase / max(0.06f, (u_bw * 10.0f))), (-1.0f)), 1.0f)) * u_barAtten));
u_col = mix(u_col, mix(u_ink, u_paper, vec3f(u_barVal)), vec3f((u_inBarBox * 0.94f)));
var u_hBarUV: vec2f = (u_pXY - vec2f(0.54f, 0.80f));
var u_inHBox: f32 = (1.0f - st__smoothstep_f32((-u_bw), u_bw, u_sdBox2(u_hBarUV, vec2f(0.46f, 0.36f))));
var u_hPeriod: f32 = 0.125f;
var u_hPhase: f32 = sin(((u_hBarUV).y * ((2.0f * u_PI) / u_hPeriod)));
var u_hAtten: f32 = exp(((-0.5f) * u_sq(((((2.0f * u_PI) / u_hPeriod) * u_bw) * 0.55f))));
var u_hVal: f32 = (0.5f + ((0.5f * min(max((u_hPhase / max(0.06f, (u_bw * 10.0f))), (-1.0f)), 1.0f)) * u_hAtten));
u_col = mix(u_col, mix(u_ink, u_paper, vec3f(u_hVal)), vec3f((u_inHBox * 0.94f)));
var u_bullPos: vec2f = vec2f((-0.24f), 0.66f);
var u_rBull: f32 = length((u_pXY - u_bullPos));
var u_redDisk: f32 = (1.0f - st__smoothstep_f32((0.115f - u_bw), (0.115f + u_bw), u_rBull));
var u_whiteRing: f32 = (1.0f - st__smoothstep_f32((0.068f - u_bw), (0.068f + u_bw), u_rBull));
var u_centerDot: f32 = (1.0f - st__smoothstep_f32((0.030f - u_bw), (0.030f + u_bw), u_rBull));
var u_redRing: f32 = u_sat(((u_redDisk - u_whiteRing) + u_centerDot));
u_col = mix(u_col, u_redAccent, vec3f((u_redRing * 0.96f)));
var u_blueBar: f32 = (1.0f - st__smoothstep_f32((-u_bw), u_bw, u_sdBox2((u_pXY - vec2f(0.12f, 0.32f)), vec2f(0.72f, 0.055f))));
u_col = mix(u_col, u_blueAccent, vec3f((u_blueBar * 0.92f)));
var u_blackBlock: f32 = (1.0f - st__smoothstep_f32((-u_bw), u_bw, u_sdBox2((u_pXY - vec2f((-0.42f), 0.24f)), vec2f(0.24f, 0.13f))));
u_col = mix(u_col, u_ink, vec3f((u_blackBlock * 0.94f)));
var u_frameD: f32 = (abs(u_sdBox2((u_pXY - vec2f(0.0f, (u_CARD_H * 0.5f))), vec2f((u_CARD_HX - 0.08f), ((u_CARD_H * 0.5f) - 0.08f)))) - 0.016f);
var u_frameCov: f32 = (1.0f - st__smoothstep_f32((-u_bw), u_bw, u_frameD));
u_col = mix(u_col, u_ink, vec3f((u_frameCov * 0.90f)));
if ((u_lightMode == 1i)) {
{
u_col = vec3f(dot(u_col, vec3f(0.299f, 0.587f, 0.114f)));
}
}
return u_col;
}
fn u_shadeCard(st__a0: vec3f, st__a1: vec3f, st__a2: f32, st__a3: i32) -> vec3f {
var u_p: vec3f = st__a0;
var u_n: vec3f = st__a1;
var u_blurR: f32 = st__a2;
var u_lightMode: i32 = st__a3;
var u_cz: f32 = u_getCardZ();
var u_isFront: bool = (((u_p).z > (u_cz - 0.008f)) & ((u_n).z > 0.5f));
var u_albedo: vec3f;
if (u_isFront) {
{
u_albedo = u_evalCardPattern((u_p).xy, u_blurR, u_lightMode);
}
} else {
{
u_albedo = select(vec3f(0.09f, 0.095f, 0.105f), vec3f(0.12f), (u_lightMode == 1i));
}
}
var u_keyDir: vec3f = u_getKeyDir(u_lightMode);
var u_ndl: f32 = max(dot(u_n, u_keyDir), 0.0f);
var u_shadowTint: vec3f = vec3f(1.0f);
if ((u_isFront & (u_lightMode != 3i))) {
{
var u_tHit: f32 = (((u_GLASS_PIVOT).z - (u_p).z) / max((u_keyDir).z, 0.15f));
if (((u_tHit > 0.0f) & (u_tHit < 3.5f))) {
{
var u_pProj: vec3f = (u_p + (u_keyDir * u_tHit));
var u_gProj: vec3f = u_toGlassLocal(u_pProj);
var u_dG: f32 = u_sdBox2(vec2f((u_gProj).x, ((u_gProj).y - u_GLASS_HY)), vec2f(u_GLASS_HX, u_GLASS_HY));
var u_shBlur: f32 = (0.06f + (0.10f * u_tHit));
var u_inGlass: f32 = (1.0f - st__smoothstep_f32((-u_shBlur), u_shBlur, u_dG));
var u_fM: f32 = u_frostMask(vec3f((u_gProj).x, (u_gProj).y, u_GLASS_HZ), (0.04f + (0.06f * u_tHit)));
var u_transTint: vec3f = mix(vec3f(0.84f, 0.92f, 0.88f), vec3f(0.66f, 0.70f, 0.72f), vec3f(u_fM));
u_shadowTint = mix(vec3f(1.0f), u_transTint, vec3f((u_inGlass * 0.85f)));
}
}
}
}
var u_keyCol: vec3f = select(select(select(vec3f(1.05f, 1.02f, 0.98f), vec3f(0.65f, 0.68f, 0.74f), (u_lightMode == 3i)), vec3f(1.35f, 1.24f, 1.12f), (u_lightMode == 2i)), vec3f(0.95f), (u_lightMode == 1i));
var u_amb: vec3f = select(select(vec3f(0.24f, 0.26f, 0.29f), vec3f(0.42f, 0.44f, 0.48f), (u_lightMode == 3i)), vec3f(0.28f), (u_lightMode == 1i));
var u_grad: f32 = (0.84f + (0.24f * st__smoothstep_f32(0.0f, u_CARD_H, (u_p).y)));
var u_baseAO: f32 = (0.62f + (0.38f * st__smoothstep_f32(0.0f, 0.14f, (u_p).y)));
return (((u_albedo * (u_amb + (((u_keyCol * u_ndl) * u_shadowTint) * 0.78f))) * u_grad) * u_baseAO);
}
fn u_benchColor(st__a0: vec3f, st__a1: i32) -> vec3f {
var u_p: vec3f = st__a0;
var u_lightMode: i32 = st__a1;
var u_grain: f32 = (u_hash13((u_p * 220.0f)) - 0.5f);
var u_base: vec3f = select(vec3f(0.175f, 0.185f, 0.198f), vec3f(0.185f), (u_lightMode == 1i));
u_base = (u_base * (1.0f + (0.018f * u_grain)));
var u_keyDir: vec3f = u_getKeyDir(u_lightMode);
var u_shift: vec2f = ((-(u_keyDir).xz) / max((u_keyDir).y, 0.25f));
var u_gBase: vec3f = u_toGlassLocal(u_p);
var u_dContactG: f32 = u_sdBox2((u_gBase).xz, vec2f(u_GLASS_HX, u_GLASS_HZ));
var u_tightAO: f32 = st__smoothstep_f32((-0.02f), 0.08f, u_dContactG);
var u_gProj: vec3f = u_toGlassLocal(vec3f(((u_p).x - ((u_shift).x * 0.34f)), 0.0f, ((u_p).z - ((u_shift).y * 0.34f))));
var u_dCastG: f32 = u_sdBox2((u_gProj).xz, vec2f((u_GLASS_HX * 1.02f), (u_GLASS_HZ + 0.16f)));
var u_castMask: f32 = (1.0f - st__smoothstep_f32((-0.08f), 0.28f, u_dCastG));
var u_fProj: f32 = (1.0f - st__smoothstep_f32((-0.15f), 0.15f, (u_gProj).x));
var u_glassShadowTint: vec3f = mix(vec3f(0.76f, 0.88f, 0.82f), vec3f(0.54f, 0.57f, 0.60f), vec3f(u_fProj));
var u_shGlass: vec3f = (mix(vec3f(1.0f), u_glassShadowTint, vec3f((u_castMask * 0.75f))) * (0.28f + (0.72f * u_tightAO)));
var u_cz: f32 = u_getCardZ();
var u_dContactC: f32 = u_sdBox2(((u_p).xz - vec2f(0.0f, (u_cz - u_CARD_HZ))), vec2f(u_CARD_HX, u_CARD_HZ));
var u_cardAO: f32 = (0.26f + (0.74f * st__smoothstep_f32((-0.02f), 0.12f, u_dContactC)));
var u_dCastC: f32 = u_sdBox2((((u_p).xz - vec2f(0.0f, (u_cz - u_CARD_HZ))) - (u_shift * 0.42f)), vec2f(u_CARD_HX, 0.26f));
var u_cardCast: f32 = (0.58f + (0.42f * st__smoothstep_f32((-0.12f), 0.38f, u_dCastC)));
var u_pool: f32 = (0.44f + (0.56f * exp(((-0.12f) * dot(((u_p).xz - vec2f((-0.2f), 0.35f)), ((u_p).xz - vec2f((-0.2f), 0.35f)))))));
if ((u_lightMode == 2i)) {
u_pool = (u_pool * 0.76f);
}
if ((u_lightMode == 3i)) {
u_pool = (u_pool * 0.68f);
}
var u_col: vec3f = ((((u_base * u_shGlass) * u_cardAO) * u_cardCast) * u_pool);
if ((u_lightMode == 1i)) {
u_col = vec3f(dot(u_col, vec3f(0.299f, 0.587f, 0.114f)));
}
return u_col;
}
fn u_evalBackgroundRay(st__a0: vec3f, st__a1: vec3f, st__a2: f32, st__a3: i32) -> vec4f {
var u_ro: vec3f = st__a0;
var u_rd: vec3f = st__a1;
var u_blurR: f32 = st__a2;
var u_lightMode: i32 = st__a3;
var u_cz: f32 = u_getCardZ();
var u_tBest: f32 = u_FAR;
var u_hitType: i32 = 0i;
if (((u_rd).y < (-0.001f))) {
{
var u_tB: f32 = ((-(u_ro).y) / (u_rd).y);
if (((u_tB > 0.0f) & (u_tB < u_tBest))) {
{
u_tBest = u_tB;
u_hitType = 1i;
}
}
}
}
if (((u_rd).z < (-0.001f))) {
{
var u_tC: f32 = ((u_cz - (u_ro).z) / (u_rd).z);
if (((u_tC > 0.0f) & (u_tC < u_tBest))) {
{
var u_pC: vec3f = (u_ro + (u_rd * u_tC));
if ((((abs((u_pC).x) <= u_CARD_HX) & ((u_pC).y >= 0.0f)) & ((u_pC).y <= u_CARD_H))) {
{
u_tBest = u_tC;
u_hitType = 2i;
}
}
}
}
}
}
if ((u_hitType == 2i)) {
{
var u_pC: vec3f = (u_ro + (u_rd * u_tBest));
return vec4f(u_shadeCard(u_pC, vec3f(0.0f, 0.0f, 1.0f), u_blurR, u_lightMode), u_tBest);
}
}
if ((u_hitType == 1i)) {
{
var u_pB: vec3f = (u_ro + (u_rd * u_tBest));
return vec4f(u_benchColor(u_pB, u_lightMode), u_tBest);
}
}
var u_skyCol: vec3f = u_studioSky(u_rd, u_ro, min(max((0.08f + (u_blurR * 1.4f)), 0.08f), 0.92f), u_lightMode);
var u_bg: vec3f = mix((u_benchColor(vec3f(0.0f, 0.0f, (-9.0f)), u_lightMode) * 0.72f), (u_skyCol * 0.48f), vec3f(st__smoothstep_f32((-0.08f), 0.35f, (u_rd).y)));
return vec4f(u_bg, 2.2f);
}
fn u_shadeGlass(st__a0: vec3f, st__a1: vec3f, st__a2: vec3f, st__a3: f32) -> vec3f {
var u_p: vec3f = st__a0;
var u_n: vec3f = st__a1;
var u_rd: vec3f = st__a2;
var u_fw: f32 = st__a3;
var u_lightMode: i32 = u_uLightMode;
var u_g: vec3f = u_toGlassLocal(u_p);
var u_nLocal: vec3f = u_safeNorm(vec3f(dot(u_n, u_glassDirToWorld(vec3f(1.0f, 0.0f, 0.0f))), dot(u_n, u_glassDirToWorld(vec3f(0.0f, 1.0f, 0.0f))), dot(u_n, u_glassDirToWorld(vec3f(0.0f, 0.0f, 1.0f)))));
var u_edgeAA: f32 = min(max((u_fw * 0.75f), 0.0008f), 0.0045f);
var u_isFrontFace: f32 = st__smoothstep_f32(0.75f, 0.92f, (u_nLocal).z);
var u_frosted: f32 = (u_frostMask(u_g, u_edgeAA) * u_isFrontFace);
var u_uv: vec2f = vec2f((u_g).x, ((u_g).y - u_GLASS_HY));
var u_sDist: f32 = u_stencilSDF(u_uv);
var u_stepEdge: f32 = (exp((-u_sq((u_sDist / max(0.0038f, (u_fw * 1.1f)))))) * st__smoothstep_f32((u_GLASS_HZ - 0.025f), (u_GLASS_HZ - 0.005f), (u_g).z));
var u_nShade: vec3f = u_n;
var u_microSparkle: f32 = 0.0f;
if ((u_frosted > 0.005f)) {
{
var u_microVis: f32 = (1.0f - st__smoothstep_f32(0.004f, 0.022f, u_fw));
var u_fineVis: f32 = (1.0f - st__smoothstep_f32(0.002f, 0.010f, u_fw));
var u_tX: vec3f = u_glassDirToWorld(vec3f(1.0f, 0.0f, 0.0f));
var u_tY: vec3f = u_glassDirToWorld(vec3f(0.0f, 1.0f, 0.0f));
var u_eps: f32 = max(0.0014f, (u_fw * 0.45f));
var u_vp0: vec2f = u_voronoiPit((u_uv * 115.0f));
var u_vpx: vec2f = u_voronoiPit(((u_uv + vec2f(u_eps, 0.0f)) * 115.0f));
var u_vpy: vec2f = u_voronoiPit(((u_uv + vec2f(0.0f, u_eps)) * 115.0f));
var u_g0: f32 = (((u_vp0).x * 0.65f) + (u_vnoise((u_uv * 240.0f)) * 0.35f));
var u_gx: f32 = (((u_vpx).x * 0.65f) + (u_vnoise(((u_uv + vec2f(u_eps, 0.0f)) * 240.0f)) * 0.35f));
var u_gy: f32 = (((u_vpy).x * 0.65f) + (u_vnoise(((u_uv + vec2f(0.0f, u_eps)) * 240.0f)) * 0.35f));
var u_bumpAmp: f32 = (((0.0011f * u_microVis) + (0.0005f * u_fineVis)) * u_frosted);
u_nShade = u_safeNorm(((u_n - ((u_tX * ((u_gx - u_g0) / u_eps)) * u_bumpAmp)) - ((u_tY * ((u_gy - u_g0) / u_eps)) * u_bumpAmp)));
u_microSparkle = ((st__smoothstep_f32(0.76f, 0.99f, (u_vp0).y) * u_fineVis) * u_frosted);
}
}
const u_IOR: f32 = 1.52f;
var u_rdIn: vec3f = refract(u_rd, u_n, (1.0f / u_IOR));
if ((dot(u_rdIn, u_rdIn) < 0.01f)) {
u_rdIn = reflect(u_rd, u_n);
}
u_rdIn = u_safeNorm(u_rdIn);
var u_pathLen: f32 = u_traceGlassExit((u_p - (u_n * 0.0035f)), u_rdIn);
var u_pOut: vec3f = ((u_p - (u_n * 0.0035f)) + (u_rdIn * u_pathLen));
var u_nOut: vec3f = u_calcGlassNormal(u_pOut);
var u_rdOut: vec3f = refract(u_rdIn, (-u_nOut), u_IOR);
if ((dot(u_rdOut, u_rdOut) < 0.01f)) {
{
var u_rdTir: vec3f = u_safeNorm(reflect(u_rdIn, (-u_nOut)));
var u_path2: f32 = u_traceGlassExit((u_pOut - (u_nOut * 0.0035f)), u_rdTir);
u_pathLen = (u_pathLen + u_path2);
u_pOut = ((u_pOut - (u_nOut * 0.0035f)) + (u_rdTir * u_path2));
u_nOut = u_calcGlassNormal(u_pOut);
u_rdOut = refract(u_rdTir, (-u_nOut), u_IOR);
if ((dot(u_rdOut, u_rdOut) < 0.01f)) {
{
u_rdOut = u_safeNorm(reflect(u_rdTir, (-u_nOut)));
}
} else {
{
u_rdOut = u_safeNorm(u_rdOut);
}
}
}
} else {
{
u_rdOut = u_safeNorm(u_rdOut);
}
}
var u_sigma: vec3f = select(vec3f(1.52f, 0.25f, 0.44f), vec3f(0.55f), (u_lightMode == 1i));
var u_beerTint: vec3f = exp(((-u_sigma) * u_pathLen));
var u_centerHit: vec4f = u_evalBackgroundRay(u_pOut, u_rdOut, 0.0f, u_lightMode);
var u_clearTrans: vec3f = (u_centerHit).xyz;
var u_transCol: vec3f = u_clearTrans;
if ((u_frosted > 0.005f)) {
{
var u_opticalDist: f32 = min(max((u_centerHit).w, 0.18f), 2.4f);
var u_blurR: f32 = (0.010f + (u_opticalDist * 0.148f));
var u_coneAngle: f32 = 0.118f;
var u_upRef: vec3f = select(vec3f(1.0f, 0.0f, 0.0f), vec3f(0.0f, 1.0f, 0.0f), (abs((u_rdOut).y) < 0.92f));
var u_bU: vec3f = u_safeNorm(cross(u_upRef, u_rdOut));
var u_bV: vec3f = cross(u_rdOut, u_bU);
var u_acc: vec3f = ((u_evalBackgroundRay(u_pOut, u_rdOut, u_blurR, u_lightMode)).xyz * 0.20f);
var u_wSum: f32 = 0.20f;
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 8i))) { break; }
{
{
var u_fi: f32 = f32(u_i);
var u_ang: f32 = ((u_fi * 2.3999632f) + 0.35f);
var u_rad: f32 = (sqrt(((u_fi + 0.5f) / 8.0f)) * u_coneAngle);
var u_dirTap: vec3f = u_safeNorm((u_rdOut + (((u_bU * cos(u_ang)) + (u_bV * sin(u_ang))) * u_rad)));
var u_w: f32 = mix(1.0f, 0.65f, (u_rad / u_coneAngle));
u_acc = (u_acc + ((u_evalBackgroundRay(u_pOut, u_dirTap, u_blurR, u_lightMode)).xyz * u_w));
u_wSum = (u_wSum + u_w);
}
}
continuing {
u_i = (u_i + 1i);
}
}
}
var u_frostTrans: vec3f = (u_acc / u_wSum);
var u_keyDir: vec3f = u_getKeyDir(u_lightMode);
var u_backGlow: f32 = pow(max(u_sat(dot((-u_rd), (-u_keyDir))), 1e-5f), 2.2f);
var u_milkBoost: f32 = select(select(0.14f, 0.18f, (u_lightMode == 2i)), (0.34f + (0.42f * u_backGlow)), (u_lightMode == 3i));
var u_milkTint: vec3f = select(vec3f(0.84f, 0.88f, 0.87f), vec3f(0.84f), (u_lightMode == 1i));
u_frostTrans = (mix(u_frostTrans, u_milkTint, vec3f(0.16f)) + (u_milkTint * u_milkBoost));
u_transCol = mix(u_clearTrans, u_frostTrans, vec3f(u_frosted));
}
}
u_transCol = (u_transCol * u_beerTint);
var u_v: vec3f = (-u_rd);
var u_cosI: f32 = u_sat(dot(u_nShade, u_v));
var u_fresnel: f32 = (0.042f + (0.958f * pow(max((1.0f - u_cosI), 1e-5f), 5.0f)));
var u_rough: f32 = mix(0.028f, 0.38f, u_frosted);
var u_reflDir: vec3f = reflect(u_rd, u_nShade);
var u_env: vec3f = u_studioSky(u_reflDir, u_p, u_rough, u_lightMode);
var u_keyDir: vec3f = u_getKeyDir(u_lightMode);
var u_fillDir: vec3f = u_safeNorm(vec3f(2.8f, 1.8f, 0.6f));
var u_keyCol: vec3f = select(select(select(vec3f(1.38f, 1.32f, 1.24f), vec3f(2.25f, 2.08f, 1.88f), (u_lightMode == 3i)), vec3f(2.15f, 1.96f, 1.72f), (u_lightMode == 2i)), vec3f(1.15f), (u_lightMode == 1i));
var u_fillCol: vec3f = select(vec3f(0.32f, 0.38f, 0.48f), vec3f(0.32f), (u_lightMode == 1i));
var u_specK: f32 = u_ggxSpec(u_nShade, u_v, u_keyDir, u_rough);
var u_specF: f32 = u_ggxSpec(u_nShade, u_v, u_fillDir, u_rough);
var u_ndl: f32 = max(dot(u_nShade, u_keyDir), 0.0f);
var u_frostSurface: vec3f = ((vec3f(0.76f, 0.80f, 0.79f) * (0.045f + (0.095f * u_ndl))) * u_frosted);
if ((u_lightMode == 1i)) {
u_frostSurface = vec3f(dot(u_frostSurface, vec3f(0.333f)));
}
var u_stepHighlight: f32 = ((u_stepEdge * (0.14f + (0.32f * max(dot(u_n, u_keyDir), 0.0f)))) * select(1.0f, 2.1f, (u_lightMode == 2i)));
var u_stepCol: vec3f = select(vec3f(0.86f, 0.92f, 0.90f), vec3f(0.88f), (u_lightMode == 1i));
var u_sparkle: f32 = ((u_microSparkle * (0.10f + (0.25f * u_specK))) * select(1.0f, 1.8f, (u_lightMode == 2i)));
var u_reflWeight: f32 = mix(u_fresnel, mix(0.08f, 0.58f, u_fresnel), u_frosted);
var u_specTotal: vec3f = ((u_env * u_reflWeight) + (u_fresnel * (((u_keyCol * u_specK) * 0.72f) + ((u_fillCol * u_specF) * 0.42f))));
var u_col: vec3f = ((((u_transCol * (1.0f - (u_reflWeight * 0.82f))) + u_specTotal) + u_frostSurface) + (u_stepCol * (u_stepHighlight + u_sparkle)));
var u_isBevel: f32 = ((1.0f - u_isFrontFace) * st__smoothstep_f32(0.15f, 0.85f, abs((u_nLocal).z)));
var u_bevelGlow: vec3f = select(vec3f(0.02f, 0.11f, 0.075f), vec3f(0.08f), (u_lightMode == 1i));
u_col = (u_col + ((u_bevelGlow * u_isBevel) * select(0.75f, 1.85f, (u_lightMode == 3i))));
if ((u_lightMode == 1i)) {
{
u_col = vec3f(dot(u_col, vec3f(0.299f, 0.587f, 0.114f)));
}
}
return max(vec3f(0.0f), u_col);
}
fn u_acesToneMap(st__a0: vec3f) -> vec3f {
var u_x: vec3f = st__a0;
u_x = max(u_x, vec3f(0.0f));
const u_a: f32 = 2.51f;
const u_b: f32 = 0.03f;
const u_c: f32 = 2.43f;
const u_d: f32 = 0.59f;
const u_e: f32 = 0.14f;
return min(max(((u_x * ((u_a * u_x) + u_b)) / max(((u_x * ((u_c * u_x) + u_d)) + u_e), vec3f(1e-5f))), vec3f(0.0f)), vec3f(1.0f));
}
fn u_renderSample(st__a0: vec2f) -> vec3f {
var u_offset: vec2f = st__a0;
var u_orbit: f32 = (0.035f * sin((u_iTime * 0.5f)));
var u_eye: vec3f;
var u_at: vec3f;
var u_focal: f32;
if ((u_uCamMode == 1i)) {
{
u_eye = vec3f((0.10f + (u_orbit * 0.35f)), 0.74f, 1.48f);
u_at = vec3f((-0.04f), 0.66f, 0.12f);
u_focal = 3.15f;
}
} else {
{
u_eye = vec3f((0.72f + u_orbit), 1.06f, 2.82f);
u_at = vec3f((-0.02f), 0.60f, 0.04f);
u_focal = 2.58f;
}
}
var u_fwd: vec3f = u_safeNorm((u_at - u_eye));
var u_right: vec3f = u_safeNorm(cross(u_fwd, vec3f(0.0f, 1.0f, 0.0f)));
var u_up: vec3f = cross(u_right, u_fwd);
var u_minRes: f32 = max(1.0f, min(((u_iResolution).xy).y, (((u_iResolution).xy).x * 0.75f)));
var u_uv: vec2f = (((2.0f * ((st__fragCoord).xy + u_offset)) - (u_iResolution).xy) / u_minRes);
var u_rd: vec3f = u_safeNorm((((u_focal * u_fwd) + ((u_uv).x * u_right)) + ((u_uv).y * u_up)));
var u_groundT: f32 = select(u_FAR, min(u_FAR, ((-(u_eye).y) / (u_rd).y)), ((u_rd).y < (-0.002f)));
var u_h: vec2f = u_tracePrimary(u_eye, u_rd, u_groundT);
var u_hitT: f32 = select(min(u_groundT, u_FAR), (u_h).x, ((u_h).x > 0.0f));
var u_pHit: vec3f = (u_eye + (u_rd * u_hitT));
var u_pxEst: f32 = (u_hitT * (2.0f / (u_focal * u_minRes)));
var u_fw: f32 = min(max(length(fwidth(u_pHit)), (u_pxEst * 0.65f)), (u_pxEst * 4.5f));
if (((u_h).x < 0.0f)) {
{
if ((u_groundT >= u_FAR)) {
{
var u_sky: vec3f = (u_studioSky(u_rd, u_eye, 0.45f, u_uLightMode) * 0.36f);
var u_bg: vec3f = (u_benchColor(vec3f(0.0f, 0.0f, (-9.0f)), u_uLightMode) * 0.68f);
return mix(u_bg, u_sky, vec3f(st__smoothstep_f32((-0.02f), 0.35f, (u_rd).y)));
}
}
return u_benchColor(u_pHit, u_uLightMode);
}
}
if (((u_h).y < 1.5f)) {
{
var u_n: vec3f = u_calcGlassNormal(u_pHit);
return u_shadeGlass(u_pHit, u_n, u_rd, u_fw);
}
} else {
{
var u_n: vec3f = u_calcCardNormal(u_pHit);
return u_shadeCard(u_pHit, u_n, 0.0f, u_uLightMode);
}
}
return vec3f();
}
fn u_main() {
var u_c0: vec3f = u_renderSample(vec2f((-0.24f), 0.18f));
var u_c1: vec3f = u_renderSample(vec2f(0.24f, (-0.18f)));
var u_lin: vec3f = (0.5f * (u_c0 + u_c1));
var u_mapped: vec3f = u_acesToneMap((u_lin * 0.96f));
var u_srgb: vec3f = pow(max(u_mapped, vec3f(1e-6f)), vec3f((1.0f / 2.2f)));
u_fragColor = vec4f(min(max(u_srgb, vec3f(0.0f)), vec3f(1.0f)), 1.0f);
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
