// Ported from foams/lib/10_cappuccino_microfoam_drainage.glsl with glsl-to-wgsl (naga-backed)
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
const u_CUP_HEIGHT: f32 = 1.18f;
const u_INNER_BASE_Y: f32 = 0.145f;
const u_RIM_LIP_Y: f32 = 1.167f;
const u_RIM_LIP_R: f32 = 0.764f;
const u_RIM_TUBE_R: f32 = 0.013f;
struct t_LightRig {
  u_keyDir: vec3f,
  u_keyCol: vec3f,
  u_fillDir: vec3f,
  u_fillCol: vec3f,
  u_rimDir: vec3f,
  u_rimCol: vec3f,
  u_ambCol: vec3f,
}
struct st__Out {
  @location(0) u_fragColor: vec4f,
}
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
fn u_hash33(st__a0: vec3f) -> vec3f {
var u_p3: vec3f = st__a0;
u_p3 = fract((u_p3 * vec3f(0.1031f, 0.1030f, 0.0973f)));
u_p3 = (u_p3 + dot(u_p3, ((u_p3).yxz + 33.33f)));
return fract((((u_p3).xxy + (u_p3).yxx) * (u_p3).zyx));
}
fn u_noise2D(st__a0: vec2f) -> f32 {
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
fn u_fbm2D(st__a0: vec2f) -> f32 {
var u_p: vec2f = st__a0;
var u_v: f32 = 0.0f;
var u_a: f32 = 0.5f;
var u_rot: mat2x2f = mat2x2f(0.80f, 0.60f, (-0.60f), 0.80f);
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 4i))) { break; }
{
{
u_v = (u_v + (u_a * u_noise2D(u_p)));
u_p = (((u_rot * u_p) * 2.03f) + vec2f(17.1f, 31.7f));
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
fn u_noise3D(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_i: vec3f = floor(u_p);
var u_f: vec3f = fract(u_p);
var u_u: vec3f = ((u_f * u_f) * (3.0f - (2.0f * u_f)));
var u_n000: f32 = (u_hash33((u_i + vec3f(0.0f, 0.0f, 0.0f)))).x;
var u_n100: f32 = (u_hash33((u_i + vec3f(1.0f, 0.0f, 0.0f)))).x;
var u_n010: f32 = (u_hash33((u_i + vec3f(0.0f, 1.0f, 0.0f)))).x;
var u_n110: f32 = (u_hash33((u_i + vec3f(1.0f, 1.0f, 0.0f)))).x;
var u_n001: f32 = (u_hash33((u_i + vec3f(0.0f, 0.0f, 1.0f)))).x;
var u_n101: f32 = (u_hash33((u_i + vec3f(1.0f, 0.0f, 1.0f)))).x;
var u_n011: f32 = (u_hash33((u_i + vec3f(0.0f, 1.0f, 1.0f)))).x;
var u_n111: f32 = (u_hash33((u_i + vec3f(1.0f, 1.0f, 1.0f)))).x;
var u_nx00: f32 = mix(u_n000, u_n100, (u_u).x);
var u_nx10: f32 = mix(u_n010, u_n110, (u_u).x);
var u_nx01: f32 = mix(u_n001, u_n101, (u_u).x);
var u_nx11: f32 = mix(u_n011, u_n111, (u_u).x);
var u_nxy0: f32 = mix(u_nx00, u_nx10, (u_u).y);
var u_nxy1: f32 = mix(u_nx01, u_nx11, (u_u).y);
return mix(u_nxy0, u_nxy1, (u_u).z);
}
fn u_voronoi2D(st__a0: vec2f) -> vec3f {
var u_x: vec2f = st__a0;
var u_n: vec2f = floor(u_x);
var u_f: vec2f = fract(u_x);
var u_mg: vec2f = vec2f(0.0f);
var u_mr: vec2f = vec2f(0.0f);
var u_md: f32 = 8.0f;
var u_cellId: f32 = 0.0f;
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
u_o = (0.14f + (0.72f * u_o));
var u_r: vec2f = ((u_g + u_o) - u_f);
var u_d: f32 = dot(u_r, u_r);
if ((u_d < u_md)) {
{
u_md = u_d;
u_mr = u_r;
u_mg = u_g;
u_cellId = (((u_o).x * 0.63f) + ((u_o).y * 0.37f));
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
var u_edgeDist: f32 = 8.0f;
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
u_o = (0.14f + (0.72f * u_o));
var u_r: vec2f = ((u_g + u_o) - u_f);
var u_diff: vec2f = (u_r - u_mr);
if ((dot(u_diff, u_diff) > 0.00001f)) {
{
u_edgeDist = min(u_edgeDist, dot((0.5f * (u_mr + u_r)), normalize(u_diff)));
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
return vec3f(sqrt(u_md), u_edgeDist, u_cellId);
}
fn u_voronoi3D(st__a0: vec3f) -> vec3f {
var u_x: vec3f = st__a0;
var u_n: vec3f = floor(u_x);
var u_f: vec3f = fract(u_x);
var u_mr: vec3f = vec3f(0.0f);
var u_d1: f32 = 8.0f;
var u_d2: f32 = 8.0f;
var u_cellId: f32 = 0.0f;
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
var u_o: vec3f = (0.15f + (0.70f * u_hash33((u_n + u_g))));
var u_r: vec3f = ((u_g + u_o) - u_f);
var u_d: f32 = dot(u_r, u_r);
if ((u_d < u_d1)) {
{
u_d2 = u_d1;
u_d1 = u_d;
u_mr = u_r;
u_cellId = fract(((((u_o).x * 1.7f) + ((u_o).y * 2.3f)) + ((u_o).z * 3.1f)));
}
} else {
if ((u_d < u_d2)) {
{
u_d2 = u_d;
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
var u_f1: f32 = sqrt(u_d1);
var u_f2: f32 = sqrt(u_d2);
var u_edgeDist: f32 = ((u_f2 - u_f1) * 0.85f);
return vec3f(u_f1, u_edgeDist, u_cellId);
}
fn u_cupOuterR(st__a0: f32) -> f32 {
var u_y: f32 = st__a0;
var u_h: f32 = min(max((u_y / u_CUP_HEIGHT), 0.0f), 1.0f);
var u_s: f32 = st__smoothstep_f32(0.0f, 1.0f, u_h);
return ((0.485f + (0.292f * ((0.42f * u_h) + (0.58f * u_s)))) + (0.026f * sin((u_h * 3.14159265f))));
}
fn u_cupInnerR(st__a0: f32) -> f32 {
var u_y: f32 = st__a0;
var u_h: f32 = min(max(((u_y - u_INNER_BASE_Y) / (u_CUP_HEIGHT - u_INNER_BASE_Y)), 0.0f), 1.0f);
var u_wallGap: f32 = mix(0.074f, 0.026f, st__smoothstep_f32(0.10f, 0.96f, u_h));
return max(0.05f, (u_cupOuterR(u_y) - u_wallGap));
}
fn u_foamDrainageFactor(st__a0: vec2f) -> f32 {
var u_xz: vec2f = st__a0;
var u_open: f32 = min(max(u_uOpen, 0.0f), 1.0f);
var u_rNorm: f32 = min(max((length(u_xz) / 0.750f), 0.0f), 1.0f);
var u_radialBias: f32 = (pow(u_rNorm, 2.15f) * (0.46f + (0.44f * u_open)));
var u_baseDrain: f32 = ((u_open * 0.88f) - (0.14f * (1.0f - u_open)));
var u_swirlNoise: f32 = ((u_fbm2D(((u_xz * 2.8f) + vec2f(1.4f, (-0.9f)))) - 0.5f) * 0.14f);
return min(max(((u_baseDrain + u_radialBias) + u_swirlNoise), 0.0f), 1.0f);
}
fn u_evalDomeBubbles(st__a0: vec2f) -> vec3f {
var u_xz: vec2f = st__a0;
var u_open: f32 = min(max(u_uOpen, 0.0f), 1.0f);
var u_drain: f32 = u_foamDrainageFactor(u_xz);
var u_rNorm: f32 = min(max((length(u_xz) / 0.750f), 0.0f), 1.0f);
var u_p: vec2f = u_xz;
var u_vCoarse: vec3f = u_voronoi2D(((u_p * mix(9.2f, 6.2f, u_open)) + vec2f(2.3f, (-1.7f))));
var u_vMed: vec3f = u_voronoi2D(((u_p * mix(18.5f, 13.5f, u_open)) + vec2f((-4.1f), 3.2f)));
var u_vFine: vec3f = u_voronoi2D(((u_p * 34.0f) + vec2f(5.7f, 1.9f)));
var u_borderWCoarse: f32 = mix(0.11f, 0.042f, u_drain);
var u_borderWMed: f32 = mix(0.12f, 0.055f, u_drain);
var u_bCoarse: f32 = st__smoothstep_f32(0.0f, u_borderWCoarse, (u_vCoarse).y);
var u_bMed: f32 = st__smoothstep_f32(0.0f, u_borderWMed, (u_vMed).y);
var u_bFine: f32 = st__smoothstep_f32(0.0f, 0.09f, (u_vFine).y);
var u_domeCoarse: f32 = (u_bCoarse * (0.35f + (0.65f * sqrt(max(0.0f, (1.0f - min(0.95f, (((u_vCoarse).x * (u_vCoarse).x) * 1.45f))))))));
var u_domeMed: f32 = (u_bMed * (0.38f + (0.62f * sqrt(max(0.0f, (1.0f - min(0.95f, (((u_vMed).x * (u_vMed).x) * 1.40f))))))));
var u_domeFine: f32 = (u_bFine * (0.45f + (0.55f * (1.0f - min(1.0f, ((u_vFine).x * 0.9f))))));
var u_popped: f32 = (st__smoothstep_f32(0.84f, 0.90f, (u_vCoarse).z) * st__smoothstep_f32(0.55f, 0.95f, u_drain));
u_domeCoarse = mix(u_domeCoarse, ((-0.35f) * u_bCoarse), (u_popped * 0.75f));
var u_wCoarse: f32 = st__smoothstep_f32(0.28f, 0.85f, u_drain);
var u_wMed: f32 = (st__smoothstep_f32(0.05f, 0.58f, u_drain) * (1.0f - (0.50f * u_wCoarse)));
var u_wFine: f32 = ((1.0f - (0.55f * u_wCoarse)) * (0.42f + (0.58f * st__smoothstep_f32(0.0f, 0.45f, u_drain))));
var u_hCoarse: f32 = (((u_domeCoarse - 0.45f) * 0.028f) * u_wCoarse);
var u_hMed: f32 = (((u_domeMed - 0.45f) * 0.016f) * u_wMed);
var u_hFine: f32 = (((u_domeFine - 0.45f) * 0.0055f) * u_wFine);
var u_rimFade: f32 = st__smoothstep_f32(1.0f, 0.90f, u_rNorm);
var u_disp: f32 = (((u_hCoarse + u_hMed) + u_hFine) * u_rimFade);
var u_borderMask: f32 = mix(1.0f, u_bFine, (0.42f * u_wFine));
u_borderMask = mix(u_borderMask, u_bMed, (0.82f * u_wMed));
u_borderMask = mix(u_borderMask, u_bCoarse, (0.95f * u_wCoarse));
return vec3f(u_disp, min(max(u_borderMask, 0.0f), 1.0f), u_drain);
}
fn u_foamDomeHeight(st__a0: vec2f) -> f32 {
var u_xz: vec2f = st__a0;
var u_open: f32 = min(max(u_uOpen, 0.0f), 1.0f);
var u_rNorm: f32 = min(max((length(u_xz) / 0.750f), 0.0f), 1.0f);
var u_q: f32 = max(0.0f, (1.0f - (u_rNorm * u_rNorm)));
var u_peak: f32 = mix(0.205f, 0.148f, u_open);
var u_baseRimY: f32 = 1.152f;
var u_dome: f32 = ((u_q * (0.62f + (0.38f * u_q))) * u_peak);
var u_pourWave: f32 = ((((sin((((u_xz).x * 3.1f) + 0.6f)) * cos((((u_xz).y * 2.7f) - 0.4f))) * 0.009f) + ((u_fbm2D(((u_xz * 2.2f) + vec2f(0.5f))) - 0.5f) * 0.012f)) * u_q);
var u_meniscus: f32 = ((-0.010f) * st__smoothstep_f32(0.84f, 1.0f, u_rNorm));
var u_bubbles: vec3f = u_evalDomeBubbles(u_xz);
return ((((u_baseRimY + u_dome) + u_pourWave) + u_meniscus) + (u_bubbles).x);
}
fn u_sdGlassOuter(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_r: f32 = length((u_p).xz);
var u_rWall: f32 = u_cupOuterR((u_p).y);
var u_q: vec2f = vec2f((u_r - u_rWall), (abs(((u_p).y - 0.5835f)) - 0.5835f));
var u_bevel: f32 = mix(0.046f, 0.013f, st__smoothstep_f32(0.25f, 0.92f, (u_p).y));
var u_qb: vec2f = (u_q + u_bevel);
var u_d: f32 = ((length(max(u_qb, vec2f(0.0f))) + min(max((u_qb).x, (u_qb).y), 0.0f)) - u_bevel);
return (u_d * 0.85f);
}
fn u_sdGlassCup(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_dOuter: f32 = u_sdGlassOuter(u_p);
var u_r: f32 = length((u_p).xz);
var u_rIn: f32 = u_cupInnerR((u_p).y);
var u_dMouth: f32 = max((u_r - u_rIn), (1.08f - (u_p).y));
var u_dVessel: f32 = max(u_dOuter, (-u_dMouth));
var u_dRim: f32 = (length(vec2f((u_r - u_RIM_LIP_R), ((u_p).y - u_RIM_LIP_Y))) - u_RIM_TUBE_R);
return min(u_dVessel, u_dRim);
}
fn u_sdFoamDome(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_r: f32 = length((u_p).xz);
var u_hDome: f32 = u_foamDomeHeight((u_p).xz);
var u_dy: f32 = ((u_p).y - u_hDome);
var u_dr: f32 = (u_r - 0.750f);
var u_dBase: f32 = (1.04f - (u_p).y);
var u_d: f32 = max(max(u_dy, u_dr), u_dBase);
return (u_d * 0.58f);
}
fn u_sdInnerChamber(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_r: f32 = length((u_p).xz);
var u_rIn: f32 = u_cupInnerR((u_p).y);
var u_hMid: f32 = (0.5f * (u_INNER_BASE_Y + 1.155f));
var u_hHalf: f32 = (0.5f * (1.155f - u_INNER_BASE_Y));
var u_q: vec2f = vec2f((u_r - u_rIn), (abs(((u_p).y - u_hMid)) - u_hHalf));
var u_bevel: f32 = mix(0.085f, 0.012f, st__smoothstep_f32(u_INNER_BASE_Y, 0.55f, (u_p).y));
var u_qb: vec2f = (u_q + u_bevel);
var u_d: f32 = ((length(max(u_qb, vec2f(0.0f))) + min(max((u_qb).x, (u_qb).y), 0.0f)) - u_bevel);
return (u_d * 0.85f);
}
fn u_mapHero(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
return min(u_sdGlassCup(u_p), u_sdFoamDome(u_p));
}
fn u_mapScene(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
return min(u_mapHero(u_p), (u_p).y);
}
fn u_calcHeroNormal(st__a0: vec3f, st__a1: f32) -> vec3f {
var u_p: vec3f = st__a0;
var u_eps: f32 = st__a1;
const u_k: vec2f = vec2f(1.0f, (-1.0f));
return normalize((((((u_k).xyy * u_mapHero((u_p + ((u_k).xyy * u_eps)))) + ((u_k).yyx * u_mapHero((u_p + ((u_k).yyx * u_eps))))) + ((u_k).yxy * u_mapHero((u_p + ((u_k).yxy * u_eps))))) + ((u_k).xxx * u_mapHero((u_p + ((u_k).xxx * u_eps))))));
}
fn u_calcInnerNormal(st__a0: vec3f) -> vec3f {
var u_p: vec3f = st__a0;
const u_k: vec2f = vec2f(1.0f, (-1.0f));
var u_eps: f32 = 0.0025f;
return normalize((((((u_k).xyy * u_sdInnerChamber((u_p + ((u_k).xyy * u_eps)))) + ((u_k).yyx * u_sdInnerChamber((u_p + ((u_k).yyx * u_eps))))) + ((u_k).yxy * u_sdInnerChamber((u_p + ((u_k).yxy * u_eps))))) + ((u_k).xxx * u_sdInnerChamber((u_p + ((u_k).xxx * u_eps))))));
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
if (!((u_i < 48i))) { break; }
{
{
var u_h: f32 = u_mapHero((u_ro + (u_rd * u_t)));
if ((u_h < 0.001f)) {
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
var u_i: i32 = 0i;
loop {
if (!((u_i < 5i))) { break; }
{
{
var u_h: f32 = (0.018f + (0.055f * f32(u_i)));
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
return min(max((1.0f - (2.6f * u_occ)), 0.18f), 1.0f);
}
fn u_getLightRig() -> t_LightRig {
var u_rig: t_LightRig;
if ((u_uLightMode == 1i)) {
{
u_rig.u_keyDir = normalize(vec3f((-0.68f), 0.72f, 0.52f));
u_rig.u_keyCol = vec3f(1.38f);
u_rig.u_fillDir = normalize(vec3f(0.82f, 0.44f, 0.34f));
u_rig.u_fillCol = vec3f(0.36f);
u_rig.u_rimDir = normalize(vec3f(0.42f, 0.58f, (-0.80f)));
u_rig.u_rimCol = vec3f(0.68f);
u_rig.u_ambCol = vec3f(0.16f);
}
} else {
if ((u_uLightMode == 2i)) {
{
u_rig.u_keyDir = normalize(vec3f((-0.92f), 0.24f, 0.28f));
u_rig.u_keyCol = vec3f(1.95f, 1.82f, 1.64f);
u_rig.u_fillDir = normalize(vec3f(0.75f, 0.35f, 0.50f));
u_rig.u_fillCol = vec3f(0.20f, 0.22f, 0.26f);
u_rig.u_rimDir = normalize(vec3f(0.55f, 0.40f, (-0.74f)));
u_rig.u_rimCol = vec3f(0.78f, 0.72f, 0.64f);
u_rig.u_ambCol = vec3f(0.13f, 0.13f, 0.15f);
}
} else {
if ((u_uLightMode == 3i)) {
{
u_rig.u_keyDir = normalize(vec3f(0.08f, 0.42f, (-0.90f)));
u_rig.u_keyCol = vec3f(2.05f, 1.88f, 1.66f);
u_rig.u_fillDir = normalize(vec3f((-0.68f), 0.58f, 0.44f));
u_rig.u_fillCol = vec3f(0.38f, 0.40f, 0.44f);
u_rig.u_rimDir = normalize(vec3f(0.70f, 0.55f, (-0.45f)));
u_rig.u_rimCol = vec3f(0.95f, 0.88f, 0.76f);
u_rig.u_ambCol = vec3f(0.16f, 0.15f, 0.16f);
}
} else {
{
u_rig.u_keyDir = normalize(vec3f((-0.68f), 0.72f, 0.52f));
u_rig.u_keyCol = vec3f(1.45f, 1.38f, 1.28f);
u_rig.u_fillDir = normalize(vec3f(0.84f, 0.42f, 0.36f));
u_rig.u_fillCol = vec3f(0.34f, 0.37f, 0.42f);
u_rig.u_rimDir = normalize(vec3f(0.42f, 0.58f, (-0.82f)));
u_rig.u_rimCol = vec3f(0.82f, 0.75f, 0.66f);
u_rig.u_ambCol = vec3f(0.16f, 0.155f, 0.16f);
}
}
}
}
return u_rig;
}
fn u_sampleStudioEnv(st__a0: vec3f) -> vec3f {
var u_rd: vec3f = st__a0;
var u_y: f32 = (u_rd).y;
var u_baseBg: vec3f;
if ((u_uLightMode == 1i)) {
{
u_baseBg = mix(vec3f(0.032f), vec3f(0.105f), vec3f(st__smoothstep_f32((-0.2f), 0.75f, u_y)));
}
} else {
if ((u_uLightMode == 2i)) {
{
u_baseBg = mix(vec3f(0.022f, 0.022f, 0.025f), vec3f(0.075f, 0.075f, 0.082f), vec3f(st__smoothstep_f32((-0.2f), 0.75f, u_y)));
}
} else {
if ((u_uLightMode == 3i)) {
{
u_baseBg = mix(vec3f(0.035f, 0.032f, 0.030f), vec3f(0.115f, 0.108f, 0.102f), vec3f(st__smoothstep_f32((-0.2f), 0.75f, u_y)));
}
} else {
{
u_baseBg = mix(vec3f(0.030f, 0.028f, 0.028f), vec3f(0.102f, 0.098f, 0.096f), vec3f(st__smoothstep_f32((-0.2f), 0.75f, u_y)));
}
}
}
}
var u_sb1: f32 = ((st__smoothstep_f32(0.70f, 0.91f, dot(u_rd, normalize(vec3f((-0.78f), 0.42f, 0.45f)))) * st__smoothstep_f32(0.05f, 0.22f, u_y)) * st__smoothstep_f32(0.92f, 0.68f, u_y));
var u_sbTop: f32 = st__smoothstep_f32(0.78f, 0.96f, u_y);
var u_sb2: f32 = ((st__smoothstep_f32(0.74f, 0.93f, dot(u_rd, normalize(vec3f(0.84f, 0.32f, 0.44f)))) * st__smoothstep_f32(0.02f, 0.18f, u_y)) * st__smoothstep_f32(0.82f, 0.58f, u_y));
var u_sbBack: f32 = st__smoothstep_f32(0.62f, 0.92f, dot(u_rd, normalize(vec3f(0.0f, 0.35f, (-0.94f)))));
var u_negFlagL: f32 = st__smoothstep_f32(0.80f, 0.92f, dot(u_rd, normalize(vec3f((-0.96f), 0.12f, (-0.22f)))));
var u_negFlagR: f32 = st__smoothstep_f32(0.80f, 0.92f, dot(u_rd, normalize(vec3f(0.96f, 0.10f, (-0.24f)))));
var u_negMask: f32 = (1.0f - (0.85f * min(max((u_negFlagL + u_negFlagR), 0.0f), 1.0f)));
var u_col: vec3f = (u_baseBg * u_negMask);
if ((u_uLightMode == 1i)) {
{
u_col = (u_col + ((((vec3f(1.65f) * u_sb1) + (vec3f(0.85f) * u_sbTop)) + (vec3f(0.75f) * u_sb2)) + (vec3f(0.28f) * u_sbBack)));
}
} else {
if ((u_uLightMode == 2i)) {
{
u_col = (u_col + ((((vec3f(2.20f, 2.05f, 1.84f) * u_sb1) * 1.15f) + (vec3f(0.35f) * u_sbTop)) + (vec3f(0.32f, 0.35f, 0.40f) * u_sb2)));
}
} else {
if ((u_uLightMode == 3i)) {
{
u_col = (u_col + ((((vec3f(0.60f) * u_sb1) + (vec3f(0.50f) * u_sbTop)) + (vec3f(0.42f) * u_sb2)) + (vec3f(2.45f, 2.24f, 1.98f) * u_sbBack)));
}
} else {
{
u_col = (u_col + ((((vec3f(1.75f, 1.68f, 1.58f) * u_sb1) + (vec3f(0.88f, 0.86f, 0.84f) * u_sbTop)) + (vec3f(0.68f, 0.72f, 0.80f) * u_sb2)) + (vec3f(0.36f, 0.32f, 0.28f) * u_sbBack)));
}
}
}
}
return u_col;
}
fn u_shadeBench(st__a0: vec3f, st__a1: vec3f, st__a2: t_LightRig) -> vec3f {
var u_p: vec3f = st__a0;
var u_rd: vec3f = st__a1;
var u_rig: t_LightRig = st__a2;
var u_N: vec3f = vec3f(0.0f, 1.0f, 0.0f);
var u_r: f32 = length((u_p).xz);
var u_grain: f32 = ((u_fbm2D(((u_p).xz * 4.5f)) * 0.022f) + (u_noise2D(((u_p).xz * 26.0f)) * 0.008f));
var u_albedo: vec3f;
if ((u_uLightMode == 1i)) {
{
u_albedo = vec3f((0.095f + (u_grain * 0.65f)));
}
} else {
if ((u_uLightMode == 2i)) {
{
u_albedo = (vec3f(0.068f, 0.068f, 0.072f) + (u_grain * 0.55f));
}
} else {
{
u_albedo = (vec3f(0.092f, 0.088f, 0.086f) + vec3f((u_grain * 0.75f), (u_grain * 0.70f), (u_grain * 0.66f)));
}
}
}
var u_vignette: f32 = exp((((-0.11f) * u_r) * u_r));
u_albedo = (u_albedo * mix(0.45f, 1.12f, u_vignette));
var u_shKey: f32 = u_calcSoftShadow((u_p + (u_N * 0.014f)), u_rig.u_keyDir, 6.0f, 10.0f);
var u_ao: f32 = u_calcAO(u_p, u_N);
var u_causticCenter: vec2f = (((-(u_rig.u_keyDir).xz) / max(0.25f, (u_rig.u_keyDir).y)) * 0.26f);
var u_dCaustic: f32 = length(((u_p).xz - u_causticCenter));
var u_causticRing: f32 = ((exp((-pow(((u_dCaustic - 0.32f) * 5.2f), 2.0f))) * 0.14f) + (exp((((-u_dCaustic) * u_dCaustic) * 4.5f)) * 0.10f));
var u_causticTint: vec3f = select(vec3f(1.05f, 0.92f, 0.76f), vec3f(0.95f), (u_uLightMode == 1i));
var u_diffKey: f32 = max(dot(u_N, u_rig.u_keyDir), 0.0f);
var u_diffFill: f32 = max(dot(u_N, u_rig.u_fillDir), 0.0f);
var u_diffRim: f32 = max(dot(u_N, u_rig.u_rimDir), 0.0f);
var u_col: vec3f = (u_albedo * (((((u_rig.u_keyCol * u_diffKey) * (0.10f + (0.90f * u_shKey))) + ((u_rig.u_fillCol * u_diffFill) * u_ao)) + (((u_rig.u_rimCol * u_diffRim) * 0.30f) * u_ao)) + (u_rig.u_ambCol * u_ao)));
u_col = (u_col + (((u_causticTint * u_rig.u_keyCol) * u_causticRing) * (0.30f + (0.70f * (1.0f - u_shKey)))));
var u_R: vec3f = reflect(u_rd, u_N);
var u_fres: f32 = pow((1.0f - max(dot(u_N, (-u_rd)), 0.0f)), 4.0f);
u_col = (u_col + (((u_sampleStudioEnv(u_R) * u_fres) * 0.14f) * u_ao));
var u_horizonFade: f32 = st__smoothstep_f32(3.0f, 10.5f, u_r);
u_col = mix(u_col, u_sampleStudioEnv(vec3f((u_rd).x, max((u_rd).y, 0.02f), (u_rd).z)), vec3f(u_horizonFade));
return u_col;
}
fn u_shadeFoamDome(st__a0: vec3f, st__a1: vec3f, st__a2: vec3f, st__a3: t_LightRig) -> vec3f {
var u_p: vec3f = st__a0;
var u_N: vec3f = st__a1;
var u_V: vec3f = st__a2;
var u_rig: t_LightRig = st__a3;
var u_open: f32 = min(max(u_uOpen, 0.0f), 1.0f);
var u_rNorm: f32 = min(max((length((u_p).xz) / 0.750f), 0.0f), 1.0f);
var u_bInfo: vec3f = u_evalDomeBubbles((u_p).xz);
var u_borderMask: f32 = (u_bInfo).y;
var u_drain: f32 = (u_bInfo).z;
var u_mCoord: vec2f = ((u_p).xz * 72.0f);
var u_mx: f32 = (u_noise2D((u_mCoord + vec2f(0.15f, 0.0f))) - u_noise2D((u_mCoord - vec2f(0.15f, 0.0f))));
var u_mz: f32 = (u_noise2D((u_mCoord + vec2f(0.0f, 0.15f))) - u_noise2D((u_mCoord - vec2f(0.0f, 0.15f))));
var u_microAmp: f32 = mix(0.085f, 0.135f, u_drain);
u_N = normalize((u_N + (vec3f(u_mx, 0.0f, u_mz) * u_microAmp)));
var u_angle: f32 = atan2((u_p).z, (u_p).x);
var u_swirl: f32 = u_fbm2D((((u_p).xz * 3.2f) + (vec2f(cos((u_angle * 2.0f)), sin((u_angle * 2.0f))) * 0.25f)));
var u_cremaRing: f32 = st__smoothstep_f32(0.36f, 0.88f, (u_rNorm + ((u_swirl - 0.5f) * 0.30f)));
var u_wisp: f32 = st__smoothstep_f32(0.50f, 0.76f, u_fbm2D(vec2f(((u_angle * 1.6f) + (u_rNorm * 3.2f)), (u_rNorm * 2.4f))));
var u_cremaMix: f32 = min(max(((u_cremaRing * 0.88f) + ((u_wisp * 0.28f) * st__smoothstep_f32(0.08f, 0.62f, u_rNorm))), 0.0f), 1.0f);
var u_milkCol: vec3f = vec3f(0.88f, 0.83f, 0.75f);
var u_cremaCol: vec3f = vec3f(0.44f, 0.24f, 0.10f);
var u_borderCrema: vec3f = vec3f(0.52f, 0.34f, 0.18f);
var u_albedo: vec3f = mix(u_milkCol, u_cremaCol, vec3f((u_cremaMix * 0.78f)));
var u_borderShade: f32 = (1.0f - u_borderMask);
u_albedo = mix(u_albedo, mix((u_albedo * 0.56f), (u_borderCrema * 0.78f), vec3f(0.48f)), vec3f((u_borderShade * (0.38f + (0.58f * u_drain)))));
var u_speck: f32 = (st__smoothstep_f32(0.78f, 0.90f, u_noise2D(((u_p).xz * 65.0f))) * u_cremaMix);
u_albedo = mix(u_albedo, vec3f(0.24f, 0.12f, 0.05f), vec3f((u_speck * 0.42f)));
var u_shKey: f32 = u_calcSoftShadow((u_p + (u_N * 0.014f)), u_rig.u_keyDir, 4.0f, 12.0f);
var u_ao: f32 = (u_calcAO(u_p, u_N) * mix(0.42f, 1.0f, u_borderMask));
var u_wrapKey: f32 = min(max(((dot(u_N, u_rig.u_keyDir) + 0.26f) / 1.26f), 0.0f), 1.0f);
var u_wrapFill: f32 = min(max(((dot(u_N, u_rig.u_fillDir) + 0.32f) / 1.32f), 0.0f), 1.0f);
var u_wrapRim: f32 = min(max(((dot(u_N, u_rig.u_rimDir) + 0.28f) / 1.28f), 0.0f), 1.0f);
var u_fres: f32 = pow((1.0f - max(dot(u_N, u_V), 0.0f)), 4.0f);
var u_sssKey: f32 = (pow(min(max(dot(u_V, ((-u_rig.u_keyDir) + (u_N * 0.48f))), 0.0f), 1.0f), 2.8f) * (0.26f + (0.74f * u_fres)));
var u_sssRim: f32 = (pow(min(max(dot(u_V, ((-u_rig.u_rimDir) + (u_N * 0.42f))), 0.0f), 1.0f), 2.6f) * (0.22f + (0.78f * u_fres)));
var u_sssTint: vec3f = select(vec3f(1.00f, 0.82f, 0.60f), vec3f(0.92f), (u_uLightMode == 1i));
var u_diff: vec3f = (u_albedo * (((((u_rig.u_keyCol * u_wrapKey) * (0.18f + (0.82f * u_shKey))) + ((u_rig.u_fillCol * u_wrapFill) * u_ao)) + (((u_rig.u_rimCol * u_wrapRim) * 0.50f) * u_ao)) + ((u_rig.u_ambCol * u_ao) * 1.05f)));
u_diff = (u_diff + ((u_albedo * u_sssTint) * (((u_rig.u_keyCol * u_sssKey) * 0.34f) + ((u_rig.u_rimCol * u_sssRim) * 0.28f))));
var u_HKey: vec3f = normalize((u_rig.u_keyDir + u_V));
var u_HFill: vec3f = normalize((u_rig.u_fillDir + u_V));
var u_HRim: vec3f = normalize((u_rig.u_rimDir + u_V));
var u_specVelvet: f32 = (pow(max(dot(u_N, u_HKey), 0.0f), mix(20.0f, 32.0f, (1.0f - u_drain))) * mix(0.20f, 0.08f, u_drain));
var u_specBubble: f32 = ((pow(max(dot(u_N, u_HKey), 0.0f), mix(95.0f, 165.0f, u_drain)) * mix(0.28f, 0.62f, u_drain)) * u_borderMask);
var u_specFill: f32 = (pow(max(dot(u_N, u_HFill), 0.0f), 44.0f) * 0.12f);
var u_specRim: f32 = ((pow(max(dot(u_N, u_HRim), 0.0f), 68.0f) * 0.22f) * (0.4f + (0.6f * u_fres)));
var u_spec: vec3f = ((((u_rig.u_keyCol * (u_specVelvet + u_specBubble)) * (0.22f + (0.78f * u_shKey))) + (u_rig.u_fillCol * u_specFill)) + (u_rig.u_rimCol * u_specRim));
var u_envR: vec3f = u_sampleStudioEnv(reflect((-u_V), u_N));
var u_filmReflect: f32 = ((mix(0.05f, 0.11f, (1.0f - (u_open * 0.35f))) * (0.25f + (0.75f * u_fres))) * mix(0.55f, 1.0f, u_borderMask));
u_spec = (u_spec + (u_envR * u_filmReflect));
return (u_diff + u_spec);
}
fn u_shadeInteriorContents(st__a0: vec3f, st__a1: vec3f, st__a2: vec3f, st__a3: t_LightRig) -> vec3f {
var u_pIn: vec3f = st__a0;
var u_NIn: vec3f = st__a1;
var u_V: vec3f = st__a2;
var u_rig: t_LightRig = st__a3;
var u_open: f32 = min(max(u_uOpen, 0.0f), 1.0f);
var u_angle: f32 = atan2((u_pIn).z, (u_pIn).x);
var u_yWave: f32 = ((0.014f * sin(((u_angle * 3.0f) + 0.6f))) + (0.008f * cos(((u_angle * 5.0f) - 1.1f))));
var u_yInterface: f32 = (mix(0.56f, 0.66f, u_open) + u_yWave);
var u_strataT: f32 = min(max((((u_pIn).y - u_yInterface) / (1.14f - u_yInterface)), 0.0f), 1.0f);
var u_foamMask: f32 = st__smoothstep_f32((u_yInterface - 0.032f), (u_yInterface + 0.032f), (u_pIn).y);
var u_espT: f32 = min(max((((u_pIn).y - u_INNER_BASE_Y) / max(0.05f, (u_yInterface - u_INNER_BASE_Y))), 0.0f), 1.0f);
var u_swirlTime: f32 = (u_iTime * 0.04f);
var u_swirl1: f32 = u_noise3D(((u_pIn * 5.5f) + vec3f(0.0f, u_swirlTime, 0.0f)));
var u_swirl2: f32 = u_noise3D(((u_pIn * 11.0f) + vec3f((u_swirl1 * 1.4f), ((-u_swirlTime) * 0.7f), u_swirl1)));
var u_cremaBand: f32 = st__smoothstep_f32(0.62f, 1.0f, (u_espT + ((u_swirl2 - 0.5f) * 0.22f)));
var u_deepEspresso: vec3f = vec3f(0.055f, 0.024f, 0.012f);
var u_midMocha: vec3f = vec3f(0.24f, 0.11f, 0.048f);
var u_warmCrema: vec3f = vec3f(0.58f, 0.33f, 0.15f);
var u_liquidCol: vec3f = mix(u_deepEspresso, u_midMocha, vec3f(st__smoothstep_f32(0.08f, 0.72f, (u_espT + ((u_swirl1 - 0.5f) * 0.25f)))));
u_liquidCol = mix(u_liquidCol, u_warmCrema, vec3f((u_cremaBand * 0.82f)));
var u_backTrans: f32 = (pow(min(max(dot(u_V, (-u_rig.u_keyDir)), 0.0f), 1.0f), 2.5f) * (0.4f + (0.6f * u_espT)));
var u_amberGlow: vec3f = select(vec3f(0.42f, 0.16f, 0.04f), vec3f(0.28f), (u_uLightMode == 1i));
var u_coarseScale: f32 = mix(14.5f, 9.5f, u_open);
var u_fineScale: f32 = mix(29.0f, 21.0f, u_open);
var u_vWallCoarse: vec3f = u_voronoi3D(((u_pIn * u_coarseScale) + vec3f(1.3f, 0.7f, (-2.1f))));
var u_vWallFine: vec3f = u_voronoi3D(((u_pIn * u_fineScale) + vec3f((-2.4f), 1.8f, 0.9f)));
var u_strataDry: f32 = min(max(((u_strataT * 0.82f) + (u_open * 0.35f)), 0.0f), 1.0f);
var u_borderWCoarse: f32 = mix(0.14f, 0.055f, u_strataDry);
var u_borderWFine: f32 = mix(0.16f, 0.075f, u_strataDry);
var u_bCoarse: f32 = st__smoothstep_f32(0.0f, u_borderWCoarse, (u_vWallCoarse).y);
var u_bFine: f32 = st__smoothstep_f32(0.0f, u_borderWFine, (u_vWallFine).y);
var u_wallBubbleMask: f32 = mix(u_bFine, u_bCoarse, st__smoothstep_f32(0.18f, 0.85f, u_strataDry));
var u_wallF1: f32 = mix((u_vWallFine).x, (u_vWallCoarse).x, st__smoothstep_f32(0.18f, 0.85f, u_strataDry));
var u_wallCellId: f32 = mix((u_vWallFine).z, (u_vWallCoarse).z, st__smoothstep_f32(0.18f, 0.85f, u_strataDry));
var u_strataMilk: vec3f = vec3f(0.92f, 0.87f, 0.79f);
var u_strataCrema: vec3f = vec3f(0.62f, 0.39f, 0.20f);
var u_cremaWick: f32 = (exp(((-u_strataT) * 2.6f)) * (0.75f + (0.25f * (1.0f - u_wallBubbleMask))));
var u_foamBase: vec3f = mix(u_strataMilk, u_strataCrema, vec3f((u_cremaWick * 0.72f)));
var u_cellDepth: f32 = st__smoothstep_f32(0.0f, 0.55f, u_wallF1);
var u_bubbleInterior: vec3f = ((u_foamBase * mix(0.84f, 1.03f, u_cellDepth)) * (0.94f + (0.12f * u_wallCellId)));
var u_plateauBorder: vec3f = mix((u_foamBase * 0.72f), (u_strataCrema * 0.85f), vec3f((0.35f + (0.35f * u_cremaWick))));
var u_strataCol: vec3f = mix(u_plateauBorder, u_bubbleInterior, vec3f(u_wallBubbleMask));
var u_meniscusGlint: f32 = (st__smoothstep_f32(0.02f, 0.12f, u_wallBubbleMask) * (1.0f - st__smoothstep_f32(0.12f, 0.34f, u_wallBubbleMask)));
var u_matAlbedo: vec3f = mix(u_liquidCol, u_strataCol, vec3f(u_foamMask));
var u_epsX: vec3f = vec3f(0.008f, 0.0f, 0.0f);
var u_epsY: vec3f = vec3f(0.0f, 0.008f, 0.0f);
var u_gX: f32 = ((u_voronoi3D((((u_pIn + u_epsX) * u_coarseScale) + vec3f(1.3f, 0.7f, (-2.1f))))).y - (u_vWallCoarse).y);
var u_gY: f32 = ((u_voronoi3D((((u_pIn + u_epsY) * u_coarseScale) + vec3f(1.3f, 0.7f, (-2.1f))))).y - (u_vWallCoarse).y);
var u_NShaded: vec3f = normalize((u_NIn + (vec3f(u_gX, u_gY, 0.0f) * ((1.8f * u_foamMask) * (0.35f + (0.65f * u_strataDry))))));
var u_diffKey: f32 = min(max(((dot(u_NShaded, u_rig.u_keyDir) + 0.38f) / 1.38f), 0.0f), 1.0f);
var u_diffFill: f32 = min(max(((dot(u_NShaded, u_rig.u_fillDir) + 0.42f) / 1.42f), 0.0f), 1.0f);
var u_diffRim: f32 = min(max(((dot(u_NShaded, u_rig.u_rimDir) + 0.32f) / 1.32f), 0.0f), 1.0f);
var u_col: vec3f = (u_matAlbedo * (((((u_rig.u_keyCol * u_diffKey) * 0.88f) + ((u_rig.u_fillCol * u_diffFill) * 0.85f)) + ((u_rig.u_rimCol * u_diffRim) * 0.55f)) + (u_rig.u_ambCol * 1.05f)));
u_col = (u_col + ((((u_amberGlow * u_rig.u_keyCol) * u_backTrans) * (1.0f - u_foamMask)) * select(0.45f, 1.35f, (u_uLightMode == 3i))));
u_col = (u_col + ((((u_matAlbedo * u_rig.u_keyCol) * u_backTrans) * u_foamMask) * select(0.18f, 0.55f, (u_uLightMode == 3i))));
var u_HKey: vec3f = normalize((u_rig.u_keyDir + u_V));
var u_glint: f32 = ((pow(max(dot(u_NShaded, u_HKey), 0.0f), 48.0f) * u_meniscusGlint) * u_foamMask);
u_col = (u_col + ((u_rig.u_keyCol * u_glint) * 0.42f));
return u_col;
}
fn u_shadeGlassCup(st__a0: vec3f, st__a1: vec3f, st__a2: vec3f, st__a3: t_LightRig) -> vec3f {
var u_p: vec3f = st__a0;
var u_N: vec3f = st__a1;
var u_rd: vec3f = st__a2;
var u_rig: t_LightRig = st__a3;
var u_V: vec3f = (-u_rd);
var u_ndotv: f32 = min(max(dot(u_N, u_V), 0.0f), 1.0f);
var u_fresOut: f32 = (0.04f + (0.96f * pow((1.0f - u_ndotv), 5.0f)));
var u_R: vec3f = reflect(u_rd, u_N);
var u_reflCol: vec3f = u_sampleStudioEnv(u_R);
var u_HKey: vec3f = normalize((u_rig.u_keyDir + u_V));
var u_HRim: vec3f = normalize((u_rig.u_rimDir + u_V));
var u_specKey: f32 = (pow(max(dot(u_N, u_HKey), 0.0f), 220.0f) * 1.45f);
var u_specRim: f32 = (pow(max(dot(u_N, u_HRim), 0.0f), 140.0f) * 0.95f);
u_reflCol = (u_reflCol + ((u_rig.u_keyCol * u_specKey) + (u_rig.u_rimCol * u_specRim)));
var u_rdRefr: vec3f = refract(u_rd, u_N, (1.0f / 1.50f));
if ((dot(u_rdRefr, u_rdRefr) < 0.001f)) {
u_rdRefr = u_rd;
}
var u_rdAir: vec3f = normalize(mix(u_rd, u_rdRefr, vec3f(0.42f)));
var u_pStart: vec3f = (u_p + (u_rdRefr * 0.022f));
var u_hitInner: bool = false;
var u_pIn: vec3f = u_pStart;
var u_tIn: f32 = 0.0f;
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 32i))) { break; }
{
{
u_pIn = (u_pStart + (u_rdAir * u_tIn));
var u_dIn: f32 = u_sdInnerChamber(u_pIn);
if ((u_dIn < 0.0025f)) {
{
u_hitInner = true;
break;
}
}
u_tIn = (u_tIn + max((u_dIn * 0.85f), 0.008f));
if ((u_tIn > 1.65f)) {
break;
}
}
}
continuing {
u_i = (u_i + 1i);
}
}
}
var u_transCol: vec3f;
var u_glassTint: vec3f = select(mix(vec3f(0.985f, 0.995f, 0.990f), vec3f(0.84f, 0.91f, 0.89f), vec3f(pow((1.0f - u_ndotv), 2.5f))), mix(vec3f(0.97f), vec3f(0.86f), vec3f(pow((1.0f - u_ndotv), 2.5f))), (u_uLightMode == 1i));
if ((u_hitInner & ((u_pIn).y < 1.152f))) {
{
var u_NIn: vec3f = u_calcInnerNormal(u_pIn);
var u_ndotvIn: f32 = min(max(dot(u_NIn, (-u_rdAir)), 0.0f), 1.0f);
var u_fresIn: f32 = (0.04f + (0.96f * pow((1.0f - u_ndotvIn), 4.5f)));
var u_innerRefl: vec3f = u_sampleStudioEnv(reflect(u_rdAir, u_NIn));
var u_contentsCol: vec3f = u_shadeInteriorContents(u_pIn, u_NIn, (-u_rdAir), u_rig);
u_transCol = (mix(u_contentsCol, u_innerRefl, vec3f((u_fresIn * 0.48f))) * u_glassTint);
}
} else {
{
var u_rdExit: vec3f = normalize(mix(u_rd, u_rdRefr, vec3f(0.25f)));
if (((u_rdExit).y < (-0.002f))) {
{
var u_tBench: f32 = ((-(u_pStart).y) / (u_rdExit).y);
var u_pBench: vec3f = (u_pStart + (u_rdExit * min(max(u_tBench, 0.0f), 12.0f)));
u_transCol = u_shadeBench(u_pBench, u_rdExit, u_rig);
}
} else {
{
u_transCol = u_sampleStudioEnv(u_rdExit);
}
}
var u_footBand: f32 = ((st__smoothstep_f32(0.22f, 0.0f, (u_p).y) * 0.22f) + (st__smoothstep_f32(1.12f, 1.18f, (u_p).y) * 0.26f));
u_transCol = ((u_transCol * u_glassTint) + ((u_sampleStudioEnv(reflect(u_rdAir, (-u_N))) * (0.14f + u_footBand)) * 0.55f));
}
}
var u_rimGlow: f32 = (st__smoothstep_f32(1.135f, 1.175f, (u_p).y) * (0.18f + (0.35f * u_fresOut)));
var u_col: vec3f = mix(u_transCol, u_reflCol, vec3f(min(max(((u_fresOut * 0.92f) + (u_rimGlow * 0.25f)), 0.0f), 0.95f)));
var u_baseContact: f32 = st__smoothstep_f32(0.0f, 0.045f, (u_p).y);
u_col = (u_col * mix(0.68f, 1.0f, u_baseContact));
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
var u_focal: f32;
if ((u_uCamMode == 1i)) {
{
u_ro = vec3f(0.46f, 1.44f, 1.24f);
u_ta = vec3f(0.22f, 1.11f, 0.22f);
u_focal = 1.98f;
}
} else {
{
u_ro = vec3f(0.0f, 1.52f, 2.82f);
u_ta = vec3f(0.0f, 0.64f, 0.0f);
u_focal = 1.72f;
}
}
var u_ww: vec3f = normalize((u_ta - u_ro));
var u_uu: vec3f = normalize(cross(u_ww, vec3f(0.0f, 1.0f, 0.0f)));
var u_vv: vec3f = cross(u_uu, u_ww);
var u_rd: vec3f = normalize(((((u_uv).x * u_uu) + ((u_uv).y * u_vv)) + (u_focal * u_ww)));
var u_rig: t_LightRig = u_getLightRig();
var u_t: f32 = 0.0f;
var u_tMax: f32 = 14.0f;
var u_hit: bool = false;
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 128i))) { break; }
{
{
var u_p: vec3f = (u_ro + (u_rd * u_t));
var u_d: f32 = u_mapScene(u_p);
if ((u_d < 0.0008f)) {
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
if (u_isBench) {
{
u_col = u_shadeBench(u_p, u_rd, u_rig);
}
} else {
{
var u_dGlass: f32 = u_sdGlassCup(u_p);
var u_dFoam: f32 = u_sdFoamDome(u_p);
var u_isFoam: bool = (u_dFoam < u_dGlass);
var u_N: vec3f = u_calcHeroNormal(u_p, select(0.0018f, 0.0012f, u_isFoam));
if (u_isFoam) {
{
u_col = u_shadeFoamDome(u_p, u_N, (-u_rd), u_rig);
}
} else {
{
u_col = u_shadeGlassCup(u_p, u_N, u_rd, u_rig);
}
}
}
}
}
} else {
{
u_col = u_sampleStudioEnv(u_rd);
}
}
var u_exposure: f32 = select(select(0.78f, 0.74f, (u_uLightMode == 3i)), 0.86f, (u_uLightMode == 2i));
u_col = u_acesToneMap((u_col * u_exposure));
u_col = mix(vec3f(0.0028f), vec3f(0.915f), u_col);
if ((u_uLightMode == 1i)) {
{
u_col = vec3f(dot(u_col, vec3f(0.2126f, 0.7152f, 0.0722f)));
}
}
u_col = pow(u_col, vec3f((1.0f / 2.2f)));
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
