// Ported from foams/lib/02_breaking_sea_foam_lace_web.glsl with glsl-to-wgsl (naga-backed)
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
struct t_FoamSample {
  u_height: f32,
  u_density: f32,
  u_film: f32,
  u_bubbleDome: f32,
  u_bubbleId: f32,
  u_meniscus: f32,
  u_waterRipple: f32,
}
const u_SLAB_HALF: vec3f = vec3f(1.06f, 0.22f, 0.82f);
const u_SLAB_TOP: f32 = 0.44f;
struct t_LightRig {
  u_keyDir: vec3f,
  u_keyCol: vec3f,
  u_fillDir: vec3f,
  u_fillCol: vec3f,
  u_rimDir: vec3f,
  u_rimCol: vec3f,
  u_envGain: f32,
}
struct st__Out {
  @location(0) u_fragColor: vec4f,
}
fn st__smoothstep_f32(a: f32, b: f32, x: f32) -> f32 { let up = select(x >= a, x <= a, (bitcast<u32>(b) & ~bitcast<u32>(a) & u32(0x80000000u)) != u32(0u)); let t = select(clamp((x - a) / (b - a), f32(0.0f), f32(1.0f)), select(f32(0.0f), f32(1.0f), up), a == b); return t * t * (3.0f - 2.0f * t); }
fn st__rt_f32(x: f32) -> f32 { return x; }
fn st__rt_vec2f(x: vec2f) -> vec2f { return x; }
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
fn u_vnoise(st__a0: vec2f) -> f32 {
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
fn u_fbm(st__a0: vec2f) -> f32 {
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
u_v = (u_v + (u_a * u_vnoise(u_p)));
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
fn u_voronoiEdge(st__a0: vec2f, st__a1: f32) -> vec3f {
var u_x: vec2f = st__a0;
var u_jitter: f32 = st__a1;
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
var u_o: vec2f = ((u_hash22((u_n + u_g)) * u_jitter) + ((1.0f - u_jitter) * 0.5f));
var u_r: vec2f = ((u_g + u_o) - u_f);
var u_d: f32 = dot(u_r, u_r);
if ((u_d < u_md)) {
{
u_md = u_d;
u_mr = u_r;
u_mg = u_g;
u_id = u_hash12(((u_n + u_g) + vec2f(13.7f, 29.3f)));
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
var u_o: vec2f = ((u_hash22((u_n + u_g)) * u_jitter) + ((1.0f - u_jitter) * 0.5f));
var u_r: vec2f = ((u_g + u_o) - u_f);
var u_diff: vec2f = (u_r - u_mr);
if ((dot(u_diff, u_diff) > 0.00001f)) {
{
u_edge = min(u_edge, dot((0.5f * (u_mr + u_r)), normalize(u_diff)));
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
return vec3f(u_edge, sqrt(u_md), u_id);
}
fn u_microBubbles(st__a0: vec2f) -> vec3f {
var u_x: vec2f = st__a0;
var u_n: vec2f = floor(u_x);
var u_f: vec2f = fract(u_x);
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
var u_o: vec2f = (0.15f + (0.70f * u_hash22((u_n + u_g))));
var u_r: vec2f = ((u_g + u_o) - u_f);
var u_d: f32 = dot(u_r, u_r);
if ((u_d < u_md)) {
{
u_md = u_d;
u_id = u_hash12(((u_n + u_g) + vec2f(5.1f, 19.3f)));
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
var u_rad: f32 = sqrt(u_md);
var u_rMax: f32 = mix(0.42f, 0.58f, u_id);
var u_u: f32 = min(max((u_rad / u_rMax), 0.0f), 1.0f);
var u_dome: f32 = sqrt(max(0.0f, (1.0f - (u_u * u_u))));
return vec3f(u_dome, u_id, u_u);
}
fn u_warpFoamDomain(st__a0: vec2f) -> vec2f {
var u_xz: vec2f = st__a0;
var u_t: f32 = (u_iTime * 0.12f);
var u_rot: mat2x2f = mat2x2f(0.92f, (-0.39f), 0.39f, 0.92f);
var u_p: vec2f = (u_rot * u_xz);
u_p.x = (u_p.x * 0.78f);
u_p.y = (u_p.y * 1.18f);
var u_drift: vec2f = vec2f((u_t * 0.42f), (sin(((u_t * 0.7f) + ((u_p).x * 0.6f))) * 0.08f));
var u_q: vec2f = (u_p + u_drift);
var u_w1: f32 = u_fbm(((u_q * 1.15f) + vec2f(2.3f, (-1.4f))));
var u_w2: f32 = u_fbm(((u_q * 1.15f) + vec2f((-3.1f), 4.2f)));
var u_swirl: vec2f = (vec2f((u_w1 - 0.5f), (u_w2 - 0.5f)) * 0.48f);
var u_openStretch: f32 = (1.0f + (0.16f * min(max(u_uOpen, 0.0f), 1.0f)));
return ((u_q + u_swirl) * u_openStretch);
}
fn u_evalFoamField(st__a0: vec2f, st__a1: f32) -> t_FoamSample {
var u_xz: vec2f = st__a0;
var u_slabEdgeMask: f32 = st__a1;
var u_fs: t_FoamSample;
var u_openVal: f32 = min(max(u_uOpen, 0.0f), 1.0f);
var u_wp: vec2f = u_warpFoamDomain(u_xz);
var u_t: f32 = (u_iTime * 0.75f);
var u_rip1: f32 = (sin((((u_wp).x * 6.5f) + u_t)) * cos((((u_wp).y * 5.2f) - (u_t * 0.8f))));
var u_rip2: f32 = (u_fbm(((u_wp * 3.4f) + vec2f((u_t * 0.18f), ((-u_t) * 0.12f)))) - 0.5f);
u_fs.u_waterRipple = (((u_rip1 * 0.0022f) + (u_rip2 * 0.0055f)) * u_slabEdgeMask);
var u_v1: vec3f = u_voronoiEdge((u_wp * 2.35f), 0.92f);
var u_v2: vec3f = u_voronoiEdge(((u_wp * 5.10f) + vec2f(4.7f, (-2.9f))), 0.90f);
var u_vBurst: vec3f = u_voronoiEdge(((u_wp * 1.25f) + vec2f((-1.8f), 3.4f)), 0.85f);
var u_burstNoise: f32 = u_fbm(((u_wp * 1.65f) + vec2f(7.2f, 1.9f)));
var u_clump: f32 = u_fbm(((u_wp * 2.6f) - vec2f(1.4f, 5.1f)));
var u_ribJitter: f32 = ((u_clump - 0.5f) * 0.032f);
var u_w1: f32 = (mix(0.115f, 0.052f, u_openVal) + u_ribJitter);
var u_nodeBoost: f32 = ((st__smoothstep_f32(0.30f, 0.0f, (u_v1).x) * st__smoothstep_f32(0.36f, 0.80f, (u_v1).y)) * mix(0.065f, 0.032f, u_openVal));
var u_d1: f32 = ((u_v1).x - (u_w1 + u_nodeBoost));
var u_burstMask: f32 = st__smoothstep_f32(mix(0.18f, 0.44f, u_openVal), mix(0.55f, 0.82f, u_openVal), (((u_vBurst).y * 0.65f) + (u_burstNoise * 0.55f)));
var u_primaryTear: f32 = st__smoothstep_f32(mix(0.96f, 0.52f, u_openVal), mix(1.18f, 0.86f, u_openVal), (((u_vBurst).y * 0.72f) + ((1.0f - u_clump) * 0.42f)));
var u_rib1: f32 = (st__smoothstep_f32(0.075f, (-0.045f), u_d1) * (1.0f - (0.85f * u_primaryTear)));
var u_w2: f32 = (mix(0.072f, 0.032f, u_openVal) + (u_ribJitter * 0.4f));
var u_rib2: f32 = (st__smoothstep_f32(0.065f, (-0.035f), ((u_v2).x - u_w2)) * (1.0f - (0.92f * u_burstMask)));
var u_rawWeb: f32 = max(u_rib1, (u_rib2 * 0.78f));
var u_mb1: vec3f = u_microBubbles((u_wp * 17.0f));
var u_mb2: vec3f = u_microBubbles(((u_wp * 34.0f) + vec2f(11.3f, 7.1f)));
var u_bubbleField: f32 = mix((u_mb1).x, (u_mb2).x, 0.42f);
var u_softBreakup: f32 = (((u_clump - 0.5f) * 0.14f) + (((u_mb1).x - 0.45f) * 0.07f));
var u_denseWeb: f32 = st__smoothstep_f32(0.26f, 0.78f, (u_rawWeb + u_softBreakup));
var u_thinFilm: f32 = (st__smoothstep_f32(0.06f, 0.50f, (u_rawWeb + (u_softBreakup * 0.5f))) * (1.0f - (u_denseWeb * 0.82f)));
u_denseWeb = (u_denseWeb * u_slabEdgeMask);
u_thinFilm = (u_thinFilm * u_slabEdgeMask);
var u_smoothRib: f32 = ((u_denseWeb * u_denseWeb) * (3.0f - (2.0f * u_denseWeb)));
var u_baseLift: f32 = (u_smoothRib * ((0.011f + (0.006f * u_clump)) + (0.004f * u_rib1)));
var u_filmLift: f32 = (u_thinFilm * 0.0022f);
var u_meniscus: f32 = (((st__smoothstep_f32(0.0f, 0.42f, u_rawWeb) * (1.0f - u_denseWeb)) * 0.0025f) * u_slabEdgeMask);
u_fs.u_height = (u_baseLift + u_filmLift);
u_fs.u_density = u_denseWeb;
u_fs.u_film = u_thinFilm;
u_fs.u_bubbleDome = u_bubbleField;
u_fs.u_bubbleId = mix((u_mb1).y, (u_mb2).y, 0.35f);
u_fs.u_meniscus = u_meniscus;
return u_fs;
}
fn u_sdBevelSlab(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_q: vec3f = (u_p - vec3f(0.0f, (u_SLAB_HALF).y, 0.0f));
var u_a: vec3f = (abs(u_q) - u_SLAB_HALF);
var u_r: f32 = 0.032f;
var u_dBox: f32 = ((length(max((u_a + u_r), vec3f(0.0f))) + min(max(((u_a).x + u_r), max(((u_a).y + u_r), ((u_a).z + u_r))), 0.0f)) - u_r);
var u_bevelTopX: f32 = (((abs((u_q).x) - ((u_SLAB_HALF).x - st__rt_f32(0.055f))) + ((u_q).y - ((u_SLAB_HALF).y - st__rt_f32(0.055f)))) * 0.70710678f);
var u_bevelTopZ: f32 = (((abs((u_q).z) - ((u_SLAB_HALF).z - st__rt_f32(0.055f))) + ((u_q).y - ((u_SLAB_HALF).y - st__rt_f32(0.055f)))) * 0.70710678f);
var u_bevelCorner: f32 = (((abs((u_q).x) + abs((u_q).z)) - (((u_SLAB_HALF).x + st__rt_f32((u_SLAB_HALF).z)) - 0.14f)) * 0.70710678f);
var u_d: f32 = max(u_dBox, max(u_bevelTopX, u_bevelTopZ));
u_d = max(u_d, u_bevelCorner);
return u_d;
}
fn u_slabTopMask(st__a0: vec2f) -> f32 {
var u_xz: vec2f = st__a0;
var u_d: vec2f = (abs(u_xz) - ((u_SLAB_HALF).xz - st__rt_vec2f(vec2f(0.085f))));
var u_edge: f32 = max((u_d).x, (u_d).y);
var u_corner: f32 = (((abs((u_xz).x) + abs((u_xz).y)) - (((u_SLAB_HALF).x + st__rt_f32((u_SLAB_HALF).z)) - 0.20f)) * 0.70710678f);
var u_m: f32 = max(u_edge, u_corner);
return st__smoothstep_f32(0.015f, (-0.075f), u_m);
}
fn u_mapHero(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_dSlab: f32 = u_sdBevelSlab(u_p);
if (((u_dSlab < 0.12f) & ((u_p).y > (u_SLAB_TOP - 0.10f)))) {
{
var u_mask: f32 = u_slabTopMask((u_p).xz);
if ((u_mask > 0.001f)) {
{
var u_fs: t_FoamSample = u_evalFoamField((u_p).xz, u_mask);
var u_disp: f32 = ((u_fs.u_height + u_fs.u_meniscus) + u_fs.u_waterRipple);
var u_topInfluence: f32 = st__smoothstep_f32((u_SLAB_TOP - 0.07f), (u_SLAB_TOP - 0.005f), (u_p).y);
u_dSlab = (u_dSlab - ((u_disp * u_topInfluence) * 0.85f));
}
}
}
}
return u_dSlab;
}
fn u_mapScene(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
return min((u_p).y, u_mapHero(u_p));
}
fn u_calcNormalHero(st__a0: vec3f) -> vec3f {
var u_p: vec3f = st__a0;
const u_k: vec2f = vec2f(1.0f, (-1.0f));
const u_e: f32 = 0.0009f;
return normalize((((((u_k).xyy * u_mapHero((u_p + ((u_k).xyy * st__rt_f32(u_e))))) + ((u_k).yyx * u_mapHero((u_p + ((u_k).yyx * st__rt_f32(u_e)))))) + ((u_k).yxy * u_mapHero((u_p + ((u_k).yxy * st__rt_f32(u_e)))))) + ((u_k).xxx * u_mapHero((u_p + ((u_k).xxx * st__rt_f32(u_e)))))));
}
fn u_calcSoftShadow(st__a0: vec3f, st__a1: vec3f, st__a2: f32, st__a3: f32) -> f32 {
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
if ((u_h < 0.0005f)) {
return 0.0f;
}
u_res = min(u_res, ((u_k * u_h) / u_t));
u_t = (u_t + max(u_h, 0.015f));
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
var u_h: f32 = (0.012f + (0.042f * f32(u_i)));
var u_d: f32 = u_mapScene((u_p + (u_n * u_h)));
u_occ = (u_occ + ((u_h - u_d) * u_sca));
u_sca = (u_sca * 0.72f);
}
}
continuing {
u_i = (u_i + 1i);
}
}
}
return min(max((1.0f - (2.4f * u_occ)), 0.12f), 1.0f);
}
fn u_getLightRig() -> t_LightRig {
var u_rig: t_LightRig;
if ((u_uLightMode == 1i)) {
{
u_rig.u_keyDir = normalize(vec3f((-0.62f), 0.78f, 0.45f));
u_rig.u_keyCol = vec3f(2.35f);
u_rig.u_fillDir = normalize(vec3f(0.75f, 0.48f, 0.35f));
u_rig.u_fillCol = vec3f(0.75f);
u_rig.u_rimDir = normalize(vec3f(0.32f, 0.55f, (-0.82f)));
u_rig.u_rimCol = vec3f(1.45f);
u_rig.u_envGain = 1.0f;
}
} else {
if ((u_uLightMode == 2i)) {
{
u_rig.u_keyDir = normalize(vec3f((-0.92f), 0.25f, 0.28f));
u_rig.u_keyCol = vec3f(3.10f, 2.95f, 2.75f);
u_rig.u_fillDir = normalize(vec3f(0.70f, 0.55f, 0.45f));
u_rig.u_fillCol = vec3f(0.50f, 0.58f, 0.68f);
u_rig.u_rimDir = normalize(vec3f(0.82f, 0.24f, (-0.52f)));
u_rig.u_rimCol = vec3f(1.70f, 1.85f, 2.05f);
u_rig.u_envGain = 0.78f;
}
} else {
if ((u_uLightMode == 3i)) {
{
u_rig.u_keyDir = normalize(vec3f(0.18f, 0.44f, (-0.88f)));
u_rig.u_keyCol = vec3f(2.90f, 3.05f, 3.20f);
u_rig.u_fillDir = normalize(vec3f((-0.65f), 0.72f, 0.42f));
u_rig.u_fillCol = vec3f(0.68f, 0.74f, 0.80f);
u_rig.u_rimDir = normalize(vec3f((-0.45f), 0.38f, (-0.80f)));
u_rig.u_rimCol = vec3f(1.90f, 2.05f, 2.15f);
u_rig.u_envGain = 0.85f;
}
} else {
{
u_rig.u_keyDir = normalize(vec3f((-0.58f), 0.80f, 0.46f));
u_rig.u_keyCol = vec3f(2.45f, 2.40f, 2.32f);
u_rig.u_fillDir = normalize(vec3f(0.76f, 0.50f, 0.32f));
u_rig.u_fillCol = vec3f(0.62f, 0.72f, 0.84f);
u_rig.u_rimDir = normalize(vec3f(0.38f, 0.54f, (-0.78f)));
u_rig.u_rimCol = vec3f(1.55f, 1.72f, 1.92f);
u_rig.u_envGain = 1.0f;
}
}
}
}
return u_rig;
}
fn u_sampleStudioEnv(st__a0: vec3f, st__a1: t_LightRig) -> vec3f {
var u_rd: vec3f = st__a0;
var u_rig: t_LightRig = st__a1;
var u_y: f32 = min(max((u_rd).y, (-1.0f)), 1.0f);
var u_floorBounce: vec3f = vec3f(0.10f, 0.11f, 0.12f);
var u_horizonCol: vec3f = vec3f(0.24f, 0.26f, 0.29f);
var u_zenithCol: vec3f = vec3f(0.34f, 0.37f, 0.42f);
if ((u_uLightMode == 1i)) {
{
u_floorBounce = vec3f(0.11f);
u_horizonCol = vec3f(0.25f);
u_zenithCol = vec3f(0.36f);
}
}
var u_env: vec3f = mix(u_horizonCol, u_zenithCol, vec3f(st__smoothstep_f32(0.0f, 0.75f, max(u_y, 0.0f))));
u_env = mix(u_env, u_floorBounce, vec3f(st__smoothstep_f32(0.0f, (-0.45f), min(u_y, 0.0f))));
var u_ov: vec2f = ((u_rd).xz / max((u_rd).y, 0.12f));
var u_overheadBox: f32 = ((st__smoothstep_f32(0.95f, 0.72f, abs(((u_ov).x + 0.18f))) * st__smoothstep_f32(0.75f, 0.52f, abs(((u_ov).y - 0.10f)))) * step(0.12f, (u_rd).y));
u_env = (u_env + (vec3f(1.35f, 1.38f, 1.42f) * u_overheadBox));
var u_keyAlign: f32 = dot(u_rd, u_rig.u_keyDir);
var u_keyBox: f32 = st__smoothstep_f32(0.86f, 0.955f, u_keyAlign);
u_env = (u_env + ((u_rig.u_keyCol * 0.92f) * u_keyBox));
var u_rimAlign: f32 = dot(u_rd, u_rig.u_rimDir);
var u_rimStrip: f32 = st__smoothstep_f32(0.90f, 0.975f, u_rimAlign);
u_env = (u_env + ((u_rig.u_rimCol * 0.95f) * u_rimStrip));
var u_negFlagLeft: f32 = st__smoothstep_f32(0.68f, 0.88f, dot(u_rd, normalize(vec3f((-0.92f), 0.18f, (-0.35f)))));
var u_negFlagRight: f32 = st__smoothstep_f32(0.72f, 0.90f, dot(u_rd, normalize(vec3f(0.88f, 0.14f, 0.45f))));
var u_negMask: f32 = min(max(max(u_negFlagLeft, u_negFlagRight), 0.0f), 1.0f);
u_env = (u_env * mix(1.0f, 0.16f, u_negMask));
u_env = (u_env * u_rig.u_envGain);
if ((u_uLightMode == 1i)) {
{
var u_g: f32 = dot(u_env, vec3f(0.2126f, 0.7152f, 0.0722f));
u_env = vec3f(u_g);
}
}
return u_env;
}
fn u_D_GGX(st__a0: f32, st__a1: f32) -> f32 {
var u_NoH: f32 = st__a0;
var u_a: f32 = st__a1;
var u_a2: f32 = (u_a * u_a);
var u_d: f32 = (((u_NoH * u_NoH) * (u_a2 - 1.0f)) + 1.0f);
return (u_a2 / (((u_PI * u_d) * u_d) + 1e-6f));
}
fn u_G_SchlickGGX(st__a0: f32, st__a1: f32, st__a2: f32) -> f32 {
var u_NoV: f32 = st__a0;
var u_NoL: f32 = st__a1;
var u_rough: f32 = st__a2;
var u_r: f32 = (u_rough + 1.0f);
var u_k: f32 = ((u_r * u_r) / 8.0f);
var u_gv: f32 = (u_NoV / (((u_NoV * (1.0f - u_k)) + u_k) + 1e-5f));
var u_gl: f32 = (u_NoL / (((u_NoL * (1.0f - u_k)) + u_k) + 1e-5f));
return (u_gv * u_gl);
}
fn u_F_Schlick(st__a0: f32, st__a1: vec3f) -> vec3f {
var u_VoH: f32 = st__a0;
var u_F0: vec3f = st__a1;
return (u_F0 + ((1.0f - u_F0) * pow(min(max((1.0f - u_VoH), 0.0f), 1.0f), 5.0f)));
}
fn u_evalSpec(st__a0: vec3f, st__a1: vec3f, st__a2: vec3f, st__a3: vec3f, st__a4: f32, st__a5: vec3f) -> vec3f {
var u_N: vec3f = st__a0;
var u_V: vec3f = st__a1;
var u_L: vec3f = st__a2;
var u_lightCol: vec3f = st__a3;
var u_rough: f32 = st__a4;
var u_F0: vec3f = st__a5;
var u_H: vec3f = normalize((u_V + u_L));
var u_NoL: f32 = max(dot(u_N, u_L), 0.0f);
var u_NoV: f32 = max(dot(u_N, u_V), 0.001f);
var u_NoH: f32 = max(dot(u_N, u_H), 0.0f);
var u_VoH: f32 = max(dot(u_V, u_H), 0.0f);
var u_a: f32 = max((u_rough * u_rough), 0.002f);
var u_D: f32 = u_D_GGX(u_NoH, u_a);
var u_G: f32 = u_G_SchlickGGX(u_NoV, u_NoL, u_rough);
var u_F: vec3f = u_F_Schlick(u_VoH, u_F0);
return (((((u_D * u_G) * u_F) / (((4.0f * u_NoV) * u_NoL) + 1e-4f)) * u_NoL) * u_lightCol);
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
fn u_shadeBench(st__a0: vec3f, st__a1: vec3f, st__a2: t_LightRig) -> vec3f {
var u_p: vec3f = st__a0;
var u_V: vec3f = st__a1;
var u_rig: t_LightRig = st__a2;
var u_N: vec3f = vec3f(0.0f, 1.0f, 0.0f);
var u_grain1: f32 = u_fbm(((u_p).xz * 2.4f));
var u_grain2: f32 = u_vnoise(((u_p).xz * 28.0f));
var u_radial: f32 = exp(((-0.085f) * dot((u_p).xz, (u_p).xz)));
var u_albedo: vec3f = mix(vec3f(0.055f, 0.062f, 0.072f), vec3f(0.115f, 0.125f, 0.138f), vec3f((((u_grain1 * 0.55f) + (u_grain2 * 0.12f)) + (u_radial * 0.38f))));
if ((u_uLightMode == 1i)) {
{
u_albedo = vec3f(dot(u_albedo, vec3f(0.2126f, 0.7152f, 0.0722f)));
}
}
var u_shKey: f32 = u_calcSoftShadow((u_p + (u_N * 0.014f)), u_rig.u_keyDir, 5.0f, 9.0f);
var u_shRim: f32 = u_calcSoftShadow((u_p + (u_N * 0.014f)), u_rig.u_rimDir, 5.0f, 8.0f);
var u_ao: f32 = u_calcAO(u_p, u_N);
var u_dSlabXZ: f32 = length(max((abs((u_p).xz) - (u_SLAB_HALF).xz), vec2f(0.0f)));
var u_causticBand: f32 = (exp(((-u_dSlabXZ) * 5.0f)) * (1.0f - (u_shKey * 0.55f)));
var u_causticPat: f32 = st__smoothstep_f32(0.35f, 0.85f, u_fbm((((u_p).xz * 5.0f) + vec2f((u_iTime * 0.15f), ((-u_iTime) * 0.1f)))));
var u_causticCol: vec3f = ((vec3f(0.04f, 0.16f, 0.19f) * u_causticBand) * (0.45f + (0.55f * u_causticPat)));
if ((u_uLightMode == 1i)) {
{
u_causticCol = vec3f(dot(u_causticCol, vec3f(0.2126f, 0.7152f, 0.0722f)));
}
}
var u_diff: vec3f = vec3f(0.0f);
u_diff = (u_diff + ((((u_albedo / u_PI) * u_rig.u_keyCol) * max(dot(u_N, u_rig.u_keyDir), 0.0f)) * u_shKey));
u_diff = (u_diff + ((((u_albedo / u_PI) * u_rig.u_fillCol) * max(dot(u_N, u_rig.u_fillDir), 0.0f)) * u_ao));
u_diff = (u_diff + ((((u_albedo / u_PI) * u_rig.u_rimCol) * max(dot(u_N, u_rig.u_rimDir), 0.0f)) * (0.25f + (0.75f * u_shRim))));
var u_envDiff: vec3f = (((u_sampleStudioEnv(u_N, u_rig) * u_albedo) * 0.30f) * u_ao);
var u_R: vec3f = reflect((-u_V), u_N);
var u_fres: f32 = pow((1.0f - max(dot(u_N, u_V), 0.0f)), 5.0f);
var u_envSpec: vec3f = ((u_sampleStudioEnv(u_R, u_rig) * (0.018f + (0.06f * u_fres))) * u_ao);
var u_spec: vec3f = (u_evalSpec(u_N, u_V, u_rig.u_keyDir, u_rig.u_keyCol, 0.44f, vec3f(0.025f)) * u_shKey);
return ((((u_diff + u_envDiff) + u_envSpec) + u_spec) + u_causticCol);
}
fn u_shadeSpecimen(st__a0: vec3f, st__a1: vec3f, st__a2: vec3f, st__a3: t_LightRig) -> vec3f {
var u_p: vec3f = st__a0;
var u_N: vec3f = st__a1;
var u_V: vec3f = st__a2;
var u_rig: t_LightRig = st__a3;
var u_mask: f32 = u_slabTopMask((u_p).xz);
var u_isTop: f32 = (st__smoothstep_f32(0.35f, 0.82f, (u_N).y) * st__smoothstep_f32((u_SLAB_TOP - 0.09f), (u_SLAB_TOP - 0.01f), (u_p).y));
var u_fs: t_FoamSample = u_evalFoamField((u_p).xz, (u_mask * u_isTop));
var u_Nfoam: vec3f = u_N;
if (((u_fs.u_density + u_fs.u_film) > 0.05f)) {
{
var u_eps: f32 = 0.004f;
var u_hC: f32 = u_fs.u_bubbleDome;
var u_hX: f32 = u_evalFoamField(((u_p).xz + vec2f(u_eps, 0.0f)), (u_mask * u_isTop)).u_bubbleDome;
var u_hZ: f32 = u_evalFoamField(((u_p).xz + vec2f(0.0f, u_eps)), (u_mask * u_isTop)).u_bubbleDome;
var u_bGrad: vec3f = (vec3f((u_hC - u_hX), 0.0f, (u_hC - u_hZ)) / u_eps);
u_Nfoam = normalize((u_N + (u_bGrad * (0.14f * (u_fs.u_density + (u_fs.u_film * 0.5f))))));
}
}
var u_Nwater: vec3f = u_N;
var u_foamCoverage: f32 = min(max((u_fs.u_density + (u_fs.u_film * 0.45f)), 0.0f), 1.0f);
var u_Nshade: vec3f = normalize(mix(u_Nwater, u_Nfoam, vec3f(u_foamCoverage)));
var u_shKey: f32 = u_calcSoftShadow((u_p + (u_N * 0.014f)), u_rig.u_keyDir, 4.0f, 12.0f);
var u_shRim: f32 = u_calcSoftShadow((u_p + (u_N * 0.014f)), u_rig.u_rimDir, 4.0f, 10.0f);
var u_ao: f32 = u_calcAO(u_p, u_N);
var u_R_refr: vec3f = refract((-u_V), u_Nwater, (1.0f / 1.333f));
var u_tFloor: f32 = select(1.2f, ((u_p).y / (-(u_R_refr).y)), ((u_R_refr).y < (-0.02f)));
u_tFloor = min(max(u_tFloor, 0.08f), 1.8f);
var u_floorHit: vec2f = ((u_p).xz + ((u_R_refr).xz * u_tFloor));
var u_inSlabFootprint: f32 = st__smoothstep_f32(0.15f, (-0.05f), max((abs((u_floorHit).x) - (u_SLAB_HALF).x), (abs((u_floorHit).y) - (u_SLAB_HALF).z)));
var u_underCaustic: f32 = u_fbm(((u_floorHit * 4.8f) + vec2f((u_iTime * 0.22f), ((-u_iTime) * 0.16f))));
u_underCaustic = st__smoothstep_f32(0.42f, 0.86f, u_underCaustic);
var u_subPos: vec2f = u_warpFoamDomain(((u_p).xz + ((u_R_refr).xz * 0.09f)));
var u_subVeil: f32 = (u_fbm((u_subPos * 6.5f)) * st__smoothstep_f32(0.0f, 0.65f, (u_fs.u_film + (u_fs.u_meniscus * 80.0f))));
var u_sigma: vec3f = vec3f(3.10f, 1.25f, 0.98f);
var u_transmittance: vec3f = exp((((-u_sigma) * u_tFloor) * 1.15f));
var u_floorUnder: vec3f = ((vec3f(0.08f, 0.14f, 0.16f) * (0.45f + (0.55f * u_inSlabFootprint))) + ((vec3f(0.06f, 0.24f, 0.28f) * u_underCaustic) * (0.35f + (0.65f * u_shKey))));
var u_deepScatter: vec3f = (vec3f(0.015f, 0.072f, 0.095f) * (0.55f + (0.45f * u_rig.u_envGain)));
var u_backDot: f32 = pow(min(max(dot((-u_V), u_rig.u_keyDir), 0.0f), 1.0f), 3.0f);
var u_rimBack: f32 = pow(min(max(dot((-u_V), u_rig.u_rimDir), 0.0f), 1.0f), 3.0f);
var u_edgeThin: f32 = (st__smoothstep_f32(0.28f, 0.02f, (u_p).y) + ((1.0f - u_isTop) * 0.75f));
var u_waterBackGlow: vec3f = ((vec3f(0.03f, 0.20f, 0.24f) * ((u_backDot * u_rig.u_keyCol) + ((u_rimBack * u_rig.u_rimCol) * 0.7f))) * (0.28f + (0.45f * u_edgeThin)));
var u_waterBody: vec3f = (((u_deepScatter + (u_floorUnder * u_transmittance)) + u_waterBackGlow) + ((vec3f(0.08f, 0.22f, 0.25f) * u_subVeil) * 0.35f));
var u_NoV_w: f32 = max(dot(u_Nwater, u_V), 0.001f);
var u_fresW: f32 = (0.02f + (0.98f * pow((1.0f - u_NoV_w), 5.0f)));
var u_envReflW: vec3f = u_sampleStudioEnv(reflect((-u_V), u_Nwater), u_rig);
var u_waterSpec: vec3f = (((u_evalSpec(u_Nwater, u_V, u_rig.u_keyDir, u_rig.u_keyCol, 0.045f, vec3f(0.02f)) * u_shKey) + (u_evalSpec(u_Nwater, u_V, u_rig.u_rimDir, u_rig.u_rimCol, 0.065f, vec3f(0.02f)) * u_shRim)) + u_evalSpec(u_Nwater, u_V, u_rig.u_fillDir, u_rig.u_fillCol, 0.10f, vec3f(0.02f)));
var u_waterCol: vec3f = (((u_waterBody * (1.0f - (u_fresW * 0.75f))) + ((u_envReflW * u_fresW) * 0.92f)) + u_waterSpec);
var u_foamCoreCol: vec3f = vec3f(0.88f, 0.91f, 0.93f);
var u_foamEdgeCol: vec3f = vec3f(0.36f, 0.56f, 0.61f);
var u_foamAlbedo: vec3f = mix(u_foamEdgeCol, u_foamCoreCol, vec3f(st__smoothstep_f32(0.15f, 0.85f, u_fs.u_density)));
var u_bubbleAO: f32 = mix(0.76f, 1.04f, u_fs.u_bubbleDome);
var u_totalAO: f32 = (u_ao * u_bubbleAO);
var u_wrapKey: f32 = min(max(((dot(u_Nshade, u_rig.u_keyDir) + 0.42f) / 1.42f), 0.0f), 1.0f);
var u_wrapFill: f32 = min(max(((dot(u_Nshade, u_rig.u_fillDir) + 0.50f) / 1.50f), 0.0f), 1.0f);
var u_wrapRim: f32 = min(max(((dot(u_Nshade, u_rig.u_rimDir) + 0.38f) / 1.38f), 0.0f), 1.0f);
var u_sssKey: f32 = pow(min(max(dot(u_V, ((-u_rig.u_keyDir) + (u_Nshade * 0.35f))), 0.0f), 1.0f), 2.5f);
var u_sssRim: f32 = pow(min(max(dot(u_V, ((-u_rig.u_rimDir) + (u_Nshade * 0.35f))), 0.0f), 1.0f), 2.5f);
var u_foamSSS: vec3f = ((vec3f(0.68f, 0.84f, 0.88f) * (((u_sssKey * u_rig.u_keyCol) * 0.28f) + ((u_sssRim * u_rig.u_rimCol) * 0.32f))) * (0.45f + (0.55f * u_fs.u_film)));
var u_foamDiff: vec3f = ((((u_foamAlbedo / u_PI) * ((((u_rig.u_keyCol * u_wrapKey) * (0.28f + (0.72f * u_shKey))) + ((u_rig.u_fillCol * u_wrapFill) * u_totalAO)) + ((u_rig.u_rimCol * u_wrapRim) * (0.35f + (0.65f * u_shRim))))) + (((u_foamAlbedo * u_sampleStudioEnv(u_Nshade, u_rig)) * 0.34f) * u_totalAO)) + u_foamSSS);
var u_wetRough: f32 = mix(0.14f, 0.06f, u_fs.u_bubbleDome);
var u_wetSpec: vec3f = (((u_evalSpec(u_Nfoam, u_V, u_rig.u_keyDir, u_rig.u_keyCol, u_wetRough, vec3f(0.025f)) * u_shKey) + (u_evalSpec(u_Nfoam, u_V, u_rig.u_rimDir, u_rig.u_rimCol, (u_wetRough * 1.15f), vec3f(0.025f)) * u_shRim)) + u_evalSpec(u_Nfoam, u_V, u_rig.u_fillDir, u_rig.u_fillCol, 0.18f, vec3f(0.025f)));
var u_NoV_f: f32 = max(dot(u_Nfoam, u_V), 0.001f);
var u_fresF: f32 = (0.025f + (0.975f * pow((1.0f - u_NoV_f), 5.0f)));
var u_irid: vec3f = (0.5f + (0.5f * cos((6.28318f * ((vec3f(0.0f, 0.33f, 0.67f) + (u_fs.u_bubbleId * 0.6f)) + (u_NoV_f * 1.4f))))));
var u_wetEnv: vec3f = ((u_sampleStudioEnv(reflect((-u_V), u_Nfoam), u_rig) * u_fresF) * (0.55f + ((0.20f * u_irid) * (1.0f - (u_fs.u_density * 0.5f)))));
var u_foamCol: vec3f = ((u_foamDiff + (u_wetSpec * (0.75f + (0.55f * u_fs.u_bubbleDome)))) + u_wetEnv);
var u_mixFactor: f32 = min(max((u_fs.u_density + (u_fs.u_film * 0.55f)), 0.0f), 1.0f);
var u_col: vec3f = mix(u_waterCol, u_foamCol, vec3f(u_mixFactor));
if ((u_uLightMode == 1i)) {
{
var u_g: f32 = dot(u_col, vec3f(0.2126f, 0.7152f, 0.0722f));
u_col = vec3f(u_g);
}
}
return u_col;
}
fn u_getCamera(u_ro: ptr<function, vec3f>, u_ta: ptr<function, vec3f>, u_fov: ptr<function, f32>) {
if ((u_uCamMode == 1i)) {
{
(*u_ro) = vec3f(0.82f, 1.12f, 1.04f);
(*u_ta) = vec3f(0.02f, 0.42f, 0.02f);
(*u_fov) = 0.46f;
}
} else {
{
(*u_ro) = vec3f(2.95f, 2.38f, 3.68f);
(*u_ta) = vec3f(0.0f, 0.18f, 0.0f);
(*u_fov) = 0.62f;
}
}
}
fn u_main() {
var u_uv: vec2f = (((st__fragCoord).xy - (0.5f * (u_iResolution).xy)) / ((u_iResolution).xy).y);
var u_ro: vec3f;
var u_ta: vec3f;
var u_fov: f32;
var st__t0: vec3f = u_ro;
var st__t1: vec3f = u_ta;
var st__t2: f32 = u_fov;
u_getCamera(&st__t0, &st__t1, &st__t2);
u_ro = st__t0;
u_ta = st__t1;
u_fov = st__t2;
var u_ww: vec3f = normalize((u_ta - u_ro));
var u_uu: vec3f = normalize(cross(u_ww, vec3f(0.0f, 1.0f, 0.0f)));
var u_vv: vec3f = cross(u_uu, u_ww);
var u_rd: vec3f = normalize((((u_uu * (u_uv).x) + (u_vv * (u_uv).y)) + (u_ww / tan((u_fov * 0.5f)))));
var u_rig: t_LightRig = u_getLightRig();
var u_t: f32 = 0.0f;
var u_tMax: f32 = 20.0f;
var u_hit: bool = false;
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 180i))) { break; }
{
{
var u_p: vec3f = (u_ro + (u_rd * u_t));
var u_d: f32 = u_mapScene(u_p);
if ((u_d < 0.0004f)) {
{
u_hit = true;
break;
}
}
var u_stepScale: f32 = select(0.70f, 0.45f, ((u_d < 0.14f) & ((u_p).y > (u_SLAB_TOP - 0.12f))));
u_t = (u_t + (u_d * u_stepScale));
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
if (u_isBench) {
{
u_col = u_shadeBench(u_p, (-u_rd), u_rig);
var u_fog: f32 = (1.0f - exp((((-0.018f) * u_t) * u_t)));
u_col = mix(u_col, (u_sampleStudioEnv(u_rd, u_rig) * 0.85f), vec3f(min(max(u_fog, 0.0f), 1.0f)));
}
} else {
{
var u_N: vec3f = u_calcNormalHero(u_p);
u_col = u_shadeSpecimen(u_p, u_N, (-u_rd), u_rig);
}
}
}
} else {
{
u_col = (u_sampleStudioEnv(u_rd, u_rig) * 0.85f);
}
}
u_col = (u_col * 1.05f);
u_col = u_acesToneMap(u_col);
var u_q: vec2f = ((st__fragCoord).xy / (u_iResolution).xy);
var u_vig: f32 = (0.90f + (0.10f * pow(((((16.0f * (u_q).x) * (u_q).y) * (1.0f - (u_q).x)) * (1.0f - (u_q).y)), 0.18f)));
u_col = (u_col * u_vig);
if ((u_uLightMode == 1i)) {
{
var u_g: f32 = dot(u_col, vec3f(0.2126f, 0.7152f, 0.0722f));
u_col = vec3f(u_g);
}
}
u_col = pow(min(max(u_col, vec3f(0.0f)), vec3f(1.0f)), vec3f((1.0f / 2.2f)));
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
