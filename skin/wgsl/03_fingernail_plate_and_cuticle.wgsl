// Ported from skin/lib/03_fingernail_plate_and_cuticle.glsl with glsl-to-wgsl (naga-backed)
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
const u_FAR: f32 = 18.0f;
const u_MAT_SKIN: f32 = 1.0f;
const u_MAT_NAIL: f32 = 2.0f;
const u_MAT_CUTICLE: f32 = 3.0f;
struct t_LightRig {
  u_keyDir: vec3f,
  u_keyCol: vec3f,
  u_fillDir: vec3f,
  u_fillCol: vec3f,
  u_rimDir: vec3f,
  u_rimCol: vec3f,
  u_envScale: f32,
  u_ambScale: f32,
  u_shadowK: f32,
  u_sssBoost: f32,
}
struct st__Out {
  @location(0) u_fragColor: vec4f,
}
fn st__smoothstep_f32(a: f32, b: f32, x: f32) -> f32 { let up = select(x >= a, x <= a, (bitcast<u32>(b) & ~bitcast<u32>(a) & u32(0x80000000u)) != u32(0u)); let t = select(clamp((x - a) / (b - a), f32(0.0f), f32(1.0f)), select(f32(0.0f), f32(1.0f), up), a == b); return t * t * (3.0f - 2.0f * t); }
fn u_sq(st__a0: f32) -> f32 {
var u_x: f32 = st__a0;
return (u_x * u_x);
}
fn u_sat(st__a0: f32) -> f32 {
var u_x: f32 = st__a0;
return min(max(u_x, 0.0f), 1.0f);
}
fn u_safePow(st__a0: f32, st__a1: f32) -> f32 {
var u_x: f32 = st__a0;
var u_y: f32 = st__a1;
return pow(max(u_x, 1e-6f), u_y);
}
fn u_safeNorm(st__a0: vec3f) -> vec3f {
var u_v: vec3f = st__a0;
return (u_v * inverseSqrt(max(dot(u_v, u_v), 1e-12f)));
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
fn u_hash21(st__a0: vec2f) -> f32 {
var u_p: vec2f = st__a0;
var u_q: vec3f = fract(((u_p).xyx * vec3f(0.1031f, 0.1030f, 0.0973f)));
u_q = (u_q + dot(u_q, ((u_q).yzx + 33.33f)));
return fract((((u_q).x + (u_q).y) * (u_q).z));
}
fn u_noise2(st__a0: vec2f) -> f32 {
var u_p: vec2f = st__a0;
var u_i: vec2f = floor(u_p);
var u_f: vec2f = (u_p - u_i);
var u_u: vec2f = ((u_f * u_f) * (3.0f - (2.0f * u_f)));
var u_a: f32 = u_hash21(u_i);
var u_b: f32 = u_hash21((u_i + vec2f(1.0f, 0.0f)));
var u_c: f32 = u_hash21((u_i + vec2f(0.0f, 1.0f)));
var u_d: f32 = u_hash21((u_i + vec2f(1.0f, 1.0f)));
return mix(mix(u_a, u_b, (u_u).x), mix(u_c, u_d, (u_u).x), (u_u).y);
}
fn u_fbm2(st__a0: vec2f) -> f32 {
var u_p: vec2f = st__a0;
var u_v: f32 = 0.0f;
var u_a: f32 = 0.52f;
var u_rot: mat2x2f = mat2x2f(0.80f, 0.60f, (-0.60f), 0.80f);
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 4i))) { break; }
{
{
u_v = (u_v + (u_a * u_noise2(u_p)));
u_p = (((u_rot * u_p) * 2.04f) + vec2f(11.3f, 7.1f));
u_a = (u_a * 0.48f);
}
}
continuing {
u_i = (u_i + 1i);
}
}
}
return u_v;
}
fn u_phaseNoise(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_k: vec3u = vec3u(vec3i(floor(u_p)));
var u_v: u32 = ((((u_k).x * 2246822519u) ^ ((u_k).y * 3266489917u)) ^ ((u_k).z * 668265263u));
u_v = ((u_v ^ (u_v >> 13u)) * 2246822519u);
return ((f32((u_v >> 8u)) / 16777216.0f) - 0.5f);
}
fn u_sdRoundBox2(st__a0: vec2f, st__a1: vec2f, st__a2: f32) -> f32 {
var u_p: vec2f = st__a0;
var u_b: vec2f = st__a1;
var u_r: f32 = st__a2;
var u_q: vec2f = ((abs(u_p) - u_b) + vec2f(u_r));
return ((length(max(u_q, vec2f(0.0f))) + min(max((u_q).x, (u_q).y), 0.0f)) - u_r);
}
fn u_applyFlex(st__a0: vec3f) -> vec3f {
var u_p: vec3f = st__a0;
var u_flex: f32 = (u_sat(u_uOpen) * 0.14f);
if ((u_flex < 1e-4f)) {
return u_p;
}
var u_s: f32 = max(((u_p).z + 0.45f), 0.0f);
var u_bend: f32 = (((u_flex * u_s) * u_s) * 0.25f);
u_p.y = (u_p.y + u_bend);
return u_p;
}
fn u_nailHalfWidth(st__a0: f32) -> f32 {
var u_z: f32 = st__a0;
var u_t: f32 = u_sat(((u_z + 0.36f) / 1.22f));
return ((0.305f + (0.032f * sin(((u_t * u_PI) * 0.85f)))) - ((0.018f * u_t) * u_t));
}
fn u_cuticleArcZ(st__a0: f32) -> f32 {
var u_x: f32 = st__a0;
var u_xn: f32 = min(max((u_x / 0.33f), (-1.3f)), 1.3f);
return (((-0.33f) + ((0.135f * u_xn) * u_xn)) + ((((0.028f * u_xn) * u_xn) * u_xn) * u_xn));
}
fn u_freeEdgeArcZ(st__a0: f32) -> f32 {
var u_x: f32 = st__a0;
var u_xn: f32 = min(max((u_x / 0.335f), (-1.3f)), 1.3f);
return ((0.835f - ((0.145f * u_xn) * u_xn)) - (0.065f * pow(max(abs(u_xn), 1e-4f), 3.6f)));
}
fn u_detachArcZ(st__a0: f32) -> f32 {
var u_x: f32 = st__a0;
var u_xn: f32 = min(max((u_x / 0.33f), (-1.3f)), 1.3f);
return ((0.625f - ((0.120f * u_xn) * u_xn)) - ((((0.030f * u_xn) * u_xn) * u_xn) * u_xn));
}
fn u_nailTopY(st__a0: f32, st__a1: f32) -> f32 {
var u_x: f32 = st__a0;
var u_z: f32 = st__a1;
var u_xn: f32 = (u_x / max(u_nailHalfWidth(u_z), 0.15f));
var u_cArch: f32 = ((((-0.112f) * u_xn) * u_xn) - ((((0.016f * u_xn) * u_xn) * u_xn) * u_xn));
var u_zn: f32 = min(max(((u_z + 0.33f) / 1.16f), 0.0f), 1.0f);
var u_spineY: f32 = (mix(0.576f, 0.506f, u_zn) + (0.020f * sin((u_zn * u_PI))));
return (u_spineY + u_cArch);
}
fn u_nailPlanformSD(st__a0: vec2f) -> f32 {
var u_xz: vec2f = st__a0;
var u_hw: f32 = u_nailHalfWidth((u_xz).y);
var u_dx: f32 = (abs((u_xz).x) - u_hw);
var u_dProx: f32 = (u_cuticleArcZ((u_xz).x) - (u_xz).y);
var u_dDist: f32 = ((u_xz).y - u_freeEdgeArcZ((u_xz).x));
var u_dEnds: f32 = u_smax(u_dProx, u_dDist, 0.03f);
return u_smax(u_dx, u_dEnds, 0.055f);
}
fn u_sdNailPlate(st__a0: vec3f, st__a1: f32) -> f32 {
var u_p: vec3f = st__a0;
var u_dBest: f32 = st__a1;
var u_boxQ: vec3f = (abs((u_p - vec3f(0.0f, 0.45f, 0.25f))) - vec3f(0.42f, 0.24f, 0.68f));
var u_lb: f32 = (length(max(u_boxQ, vec3f(0.0f))) + min(max((u_boxQ).x, max((u_boxQ).y, (u_boxQ).z)), 0.0f));
if ((u_lb >= u_dBest)) {
return u_dBest;
}
var u_planSD: f32 = u_nailPlanformSD((u_p).xz);
var u_topY: f32 = u_nailTopY((u_p).x, (u_p).z);
var u_ridgeMask: f32 = (st__smoothstep_f32(0.02f, (-0.06f), u_planSD) * st__smoothstep_f32((-0.32f), (-0.12f), (u_p).z));
var u_ridge: f32 = (((0.0014f * sin((((u_p).x * 165.0f) + (0.6f * sin(((u_p).z * 7.0f)))))) + (0.0008f * sin((((u_p).x * 290.0f) - (0.4f * (u_p).z))))) * u_ridgeMask);
var u_tZ: f32 = u_sat((((u_p).z + 0.34f) / 1.15f));
var u_thick: f32 = mix(0.020f, 0.031f, u_tZ);
var u_midY: f32 = ((u_topY + u_ridge) - (0.5f * u_thick));
var u_halfT: f32 = (0.5f * u_thick);
var u_slopeX: f32 = (((-0.30f) * (u_p).x) / max(u_sq(u_nailHalfWidth((u_p).z)), 0.05f));
var u_gradScale: f32 = inverseSqrt((1.0f + (u_slopeX * u_slopeX)));
var u_dy: f32 = ((abs(((u_p).y - u_midY)) - u_halfT) * u_gradScale);
var u_edgeR: f32 = mix(0.006f, 0.011f, st__smoothstep_f32(0.50f, 0.78f, (u_p).z));
var u_w: vec2f = vec2f((u_planSD + u_edgeR), (u_dy + (u_edgeR * 0.45f)));
var u_d: f32 = ((length(max(u_w, vec2f(0.0f))) + min(max((u_w).x, (u_w).y), 0.0f)) - u_edgeR);
return u_d;
}
fn u_sdCuticleLip(st__a0: vec3f, st__a1: f32) -> f32 {
var u_p: vec3f = st__a0;
var u_dBest: f32 = st__a1;
var u_boxQ: vec3f = (abs((u_p - vec3f(0.0f, 0.49f, (-0.25f)))) - vec3f(0.42f, 0.20f, 0.26f));
var u_lb: f32 = (length(max(u_boxQ, vec3f(0.0f))) + min(max((u_boxQ).x, max((u_boxQ).y, (u_boxQ).z)), 0.0f));
if ((u_lb >= (u_dBest + 0.020f))) {
return (u_dBest + 0.020f);
}
var u_hw: f32 = (u_nailHalfWidth((u_p).z) + 0.025f);
var u_zArc: f32 = (u_cuticleArcZ((u_p).x) + 0.016f);
var u_irreg: f32 = ((0.006f * sin(((u_p).x * 34.0f))) + (0.004f * cos((((u_p).x * 71.0f) + 1.2f))));
var u_dz: f32 = ((u_p).z - (u_zArc + u_irreg));
var u_baseY: f32 = (u_nailTopY((u_p).x, (u_p).z) + 0.005f);
var u_widthMask: f32 = (abs((u_p).x) - u_hw);
var u_lipLen: f32 = (abs((u_dz + 0.022f)) - 0.038f);
var u_lipH: f32 = (abs(((u_p).y - (u_baseY + (0.008f * st__smoothstep_f32(0.02f, (-0.04f), u_dz))))) - 0.013f);
var u_dTube: f32 = max((u_lipLen * 0.85f), u_lipH);
u_dTube = u_smax(u_dTube, u_widthMask, 0.025f);
return (u_dTube - 0.005f);
}
fn u_sdFingerBody(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_z: f32 = (u_p).z;
var u_zClamped: f32 = min(max(u_z, (-1.08f)), 0.68f);
var u_tTip: f32 = u_sat(((u_zClamped + 1.08f) / 1.76f));
var u_rx: f32 = mix(0.470f, 0.380f, st__smoothstep_f32(0.30f, 1.0f, u_tTip));
var u_ry: f32 = mix(0.305f, 0.252f, st__smoothstep_f32(0.40f, 1.0f, u_tTip));
var u_centerY: f32 = ((0.295f - (0.038f * st__smoothstep_f32(0.30f, 1.0f, u_tTip))) + (0.014f * exp((-u_sq(((u_z + 0.44f) / 0.24f))))));
var u_q: vec3f = (u_p - vec3f(0.0f, u_centerY, u_zClamped));
var u_padFull: f32 = select(0.96f, 1.06f, ((u_p).y < u_centerY));
var u_r: vec3f = vec3f(u_rx, (u_ry * u_padFull), 0.300f);
var u_dFinger: f32 = ((length((u_q / u_r)) - 1.0f) * min((u_r).x, min((u_r).y, (u_r).z)));
var u_dCut: f32 = ((-1.12f) - (u_p).z);
u_dFinger = u_smax(u_dFinger, u_dCut, 0.085f);
var u_dBenchFlat: f32 = (-(u_p).y);
u_dFinger = u_smax(u_dFinger, u_dBenchFlat, 0.036f);
var u_zArc: f32 = u_cuticleArcZ((u_p).x);
var u_proxMound: f32 = (((0.018f * exp((-u_sq((((u_p).z - (u_zArc - 0.08f)) / 0.11f))))) * st__smoothstep_f32(0.42f, 0.20f, abs((u_p).x))) * st__smoothstep_f32(0.28f, 0.46f, (u_p).y));
u_dFinger = (u_dFinger - u_proxMound);
var u_hw: f32 = u_nailHalfWidth((u_p).z);
var u_latDist: f32 = abs((abs((u_p).x) - (u_hw + 0.034f)));
var u_latZMask: f32 = (st__smoothstep_f32((-0.42f), (-0.20f), (u_p).z) * st__smoothstep_f32(0.64f, 0.42f, (u_p).z));
var u_latFold: f32 = (((0.022f * exp((-u_sq((u_latDist / 0.052f))))) * u_latZMask) * st__smoothstep_f32(0.24f, 0.42f, (u_p).y));
u_dFinger = (u_dFinger - u_latFold);
var u_planSD: f32 = u_nailPlanformSD((u_p).xz);
var u_bedMask: f32 = (st__smoothstep_f32(0.028f, (-0.024f), u_planSD) * st__smoothstep_f32(0.18f, 0.30f, (u_p).y));
if ((u_bedMask > 0.0001f)) {
{
var u_nailBottom: f32 = (u_nailTopY((u_p).x, (u_p).z) - 0.024f);
var u_freeMask: f32 = st__smoothstep_f32((u_detachArcZ((u_p).x) - 0.04f), (u_detachArcZ((u_p).x) + 0.10f), (u_p).z);
var u_recessY: f32 = ((u_nailBottom - 0.006f) - (0.068f * u_freeMask));
var u_dCarved: f32 = u_smax(u_dFinger, ((u_p).y - u_recessY), 0.020f);
u_dFinger = mix(u_dFinger, u_dCarved, u_bedMask);
}
}
if ((((u_p).z < (-0.52f)) & ((u_p).y > 0.34f))) {
{
var u_crease1: f32 = exp((-u_sq(((((u_p).z + 0.72f) - (0.05f * u_sq(((u_p).x / 0.4f)))) / 0.028f))));
var u_crease2: f32 = exp((-u_sq(((((u_p).z + 0.85f) - (0.04f * u_sq(((u_p).x / 0.4f)))) / 0.024f))));
var u_dorsalMask: f32 = (st__smoothstep_f32(0.42f, 0.14f, abs((u_p).x)) * st__smoothstep_f32(0.36f, 0.52f, (u_p).y));
u_dFinger = (u_dFinger + (((0.007f * u_crease1) + (0.005f * u_crease2)) * u_dorsalMask));
}
}
return u_dFinger;
}
fn u_mapDist(st__a0: vec3f) -> f32 {
var u_pWorld: vec3f = st__a0;
var u_p: vec3f = u_applyFlex(u_pWorld);
var u_dFinger: f32 = u_sdFingerBody(u_p);
var u_dCuticle: f32 = u_sdCuticleLip(u_p, u_dFinger);
var u_dSkinAll: f32 = u_smin(u_dFinger, u_dCuticle, 0.016f);
var u_dNail: f32 = u_sdNailPlate(u_p, u_dSkinAll);
return min(u_dSkinAll, u_dNail);
}
fn u_mapMat(st__a0: vec3f) -> f32 {
var u_pWorld: vec3f = st__a0;
var u_p: vec3f = u_applyFlex(u_pWorld);
var u_dFinger: f32 = u_sdFingerBody(u_p);
var u_dCuticle: f32 = u_sdCuticleLip(u_p, 1e3f);
var u_dNail: f32 = u_sdNailPlate(u_p, 1e3f);
var u_dSkinAll: f32 = u_smin(u_dFinger, u_dCuticle, 0.016f);
if ((u_dNail <= (u_dSkinAll + 0.0012f))) {
return u_MAT_NAIL;
}
if ((((u_dCuticle < (u_dFinger + 0.012f)) && ((u_p).z > (u_cuticleArcZ((u_p).x) - 0.075f))) && ((u_p).z < (u_cuticleArcZ((u_p).x) + 0.055f)))) {
{
return u_MAT_CUTICLE;
}
}
return u_MAT_SKIN;
}
fn u_calcNormal(st__a0: vec3f) -> vec3f {
var u_p: vec3f = st__a0;
const u_e: vec2f = vec2f(0.0009f, (-0.0009f));
return u_safeNorm((((((u_e).xyy * u_mapDist((u_p + (u_e).xyy))) + ((u_e).yyx * u_mapDist((u_p + (u_e).yyx)))) + ((u_e).yxy * u_mapDist((u_p + (u_e).yxy)))) + ((u_e).xxx * u_mapDist((u_p + (u_e).xxx)))));
}
fn u_traceSpecimen(st__a0: vec3f, st__a1: vec3f, st__a2: f32) -> f32 {
var u_ro: vec3f = st__a0;
var u_rd: vec3f = st__a1;
var u_tMax: f32 = st__a2;
var u_oc: vec3f = (u_ro - vec3f(0.0f, 0.35f, (-0.10f)));
var u_b: f32 = dot(u_oc, u_rd);
var u_c: f32 = (dot(u_oc, u_oc) - (1.45f * 1.45f));
var u_disc: f32 = ((u_b * u_b) - u_c);
if ((u_disc < 0.0f)) {
return (-1.0f);
}
var u_sqD: f32 = sqrt(max(u_disc, 0.0f));
var u_t: f32 = max(0.002f, ((-u_b) - u_sqD));
var u_tEnd: f32 = min(u_tMax, ((-u_b) + u_sqD));
if ((u_t > u_tEnd)) {
return (-1.0f);
}
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 160i))) { break; }
{
{
var u_d: f32 = u_mapDist((u_ro + (u_rd * u_t)));
if ((u_d < 0.00045f)) {
return u_t;
}
u_t = (u_t + max(0.00035f, (u_d * 0.78f)));
if ((u_t > u_tEnd)) {
break;
}
}
}
continuing {
u_i = (u_i + 1i);
}
}
}
return (-1.0f);
}
fn u_softShadow(st__a0: vec3f, st__a1: vec3f, st__a2: f32) -> f32 {
var u_p: vec3f = st__a0;
var u_l: vec3f = st__a1;
var u_kSoft: f32 = st__a2;
var u_res: f32 = 1.0f;
var u_t: f32 = 0.012f;
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 40i))) { break; }
{
{
var u_d: f32 = u_mapDist((u_p + (u_l * u_t)));
u_res = min(u_res, min(max(((u_kSoft * u_d) / max(u_t, 0.005f)), 0.03f), 1.0f));
if ((u_res < 0.04f)) {
break;
}
u_t = (u_t + min(max((u_d * 0.80f), 0.008f), 0.16f));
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
return u_sat(u_res);
}
fn u_calcAO(st__a0: vec3f, st__a1: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_n: vec3f = st__a1;
var u_occ: f32 = 0.0f;
var u_weight: f32 = 0.55f;
{
var u_i: i32 = 1i;
loop {
if (!((u_i <= 4i))) { break; }
{
{
var u_h: f32 = (0.014f * f32((u_i * u_i)));
var u_d: f32 = u_mapDist((u_p + (u_n * u_h)));
u_occ = (u_occ + ((max(0.0f, (u_h - u_d)) * u_weight) / max(u_h, 1e-4f)));
u_weight = (u_weight * 0.58f);
}
}
continuing {
u_i = (u_i + 1i);
}
}
}
return min(max((1.0f - (0.72f * u_occ)), 0.12f), 1.0f);
}
fn u_getLightRig(st__a0: vec3f) -> t_LightRig {
var u_p: vec3f = st__a0;
var u_r: t_LightRig;
if ((u_uLightMode == 1i)) {
{
u_r.u_keyDir = u_safeNorm((vec3f((-2.4f), 4.2f, 2.0f) - (u_p * 0.20f)));
u_r.u_keyCol = vec3f(0.92f);
u_r.u_fillDir = u_safeNorm((vec3f(2.8f, 2.2f, 0.8f) - (u_p * 0.15f)));
u_r.u_fillCol = vec3f(0.28f);
u_r.u_rimDir = u_safeNorm((vec3f(0.4f, 1.8f, (-3.2f)) - (u_p * 0.15f)));
u_r.u_rimCol = vec3f(0.26f);
u_r.u_envScale = 0.65f;
u_r.u_ambScale = 0.19f;
u_r.u_shadowK = 6.5f;
u_r.u_sssBoost = 0.0f;
}
} else {
if ((u_uLightMode == 2i)) {
{
u_r.u_keyDir = u_safeNorm((vec3f((-4.2f), 0.72f, 0.65f) - (u_p * 0.10f)));
u_r.u_keyCol = vec3f(1.92f, 1.78f, 1.60f);
u_r.u_fillDir = u_safeNorm((vec3f(2.6f, 1.4f, 1.8f) - (u_p * 0.10f)));
u_r.u_fillCol = vec3f(0.18f, 0.24f, 0.32f);
u_r.u_rimDir = u_safeNorm((vec3f(1.6f, 0.55f, (-2.8f)) - (u_p * 0.10f)));
u_r.u_rimCol = vec3f(0.36f, 0.40f, 0.48f);
u_r.u_envScale = 0.50f;
u_r.u_ambScale = 0.15f;
u_r.u_shadowK = 10.0f;
u_r.u_sssBoost = 0.72f;
}
} else {
if ((u_uLightMode == 3i)) {
{
u_r.u_keyDir = u_safeNorm((vec3f((-0.6f), 1.35f, (-3.6f)) - (u_p * 0.12f)));
u_r.u_keyCol = vec3f(2.10f, 1.80f, 1.50f);
u_r.u_fillDir = u_safeNorm((vec3f((-2.2f), 2.4f, 2.2f) - (u_p * 0.12f)));
u_r.u_fillCol = vec3f(0.26f, 0.30f, 0.36f);
u_r.u_rimDir = u_safeNorm((vec3f(1.4f, 0.95f, (-2.9f)) - (u_p * 0.12f)));
u_r.u_rimCol = vec3f(1.30f, 1.18f, 1.05f);
u_r.u_envScale = 0.60f;
u_r.u_ambScale = 0.17f;
u_r.u_shadowK = 7.5f;
u_r.u_sssBoost = 2.25f;
}
} else {
{
u_r.u_keyDir = u_safeNorm((vec3f((-2.3f), 4.1f, 2.1f) - (u_p * 0.22f)));
u_r.u_keyCol = vec3f(0.98f, 0.93f, 0.87f);
u_r.u_fillDir = u_safeNorm((vec3f(2.8f, 2.0f, 0.4f) - (u_p * 0.18f)));
u_r.u_fillCol = vec3f(0.24f, 0.31f, 0.40f);
u_r.u_rimDir = u_safeNorm((vec3f(0.5f, 1.7f, (-3.2f)) - (u_p * 0.15f)));
u_r.u_rimCol = vec3f(0.46f, 0.43f, 0.40f);
u_r.u_envScale = 0.78f;
u_r.u_ambScale = 0.16f;
u_r.u_shadowK = 6.0f;
u_r.u_sssBoost = 1.0f;
}
}
}
}
return u_r;
}
fn u_studioSky(st__a0: vec3f, st__a1: vec3f, st__a2: f32) -> vec3f {
var u_d: vec3f = st__a0;
var u_p: vec3f = st__a1;
var u_rough: f32 = st__a2;
var u_baseSky: vec3f = mix(vec3f(0.038f, 0.042f, 0.052f), vec3f(0.24f, 0.28f, 0.33f), vec3f(st__smoothstep_f32((-0.22f), 0.78f, (u_d).y)));
var u_a: vec3f = u_safeNorm((u_d + vec3f((0.06f * (u_p).x), (0.02f * (u_p).y), (0.06f * (u_p).z))));
var u_uv: vec2f = ((u_a).xz / max(0.16f, (u_a).y));
var u_blur: f32 = (0.075f + (u_rough * 0.85f));
var u_keyBox: f32 = (1.0f - st__smoothstep_f32((-u_blur), u_blur, max((abs(((u_uv).x + 0.58f)) - 0.58f), (abs(((u_uv).y + 0.32f)) - 0.78f))));
var u_sideStrip: f32 = (1.0f - st__smoothstep_f32((-u_blur), u_blur, max((abs(((u_uv).x - 1.22f)) - 0.16f), (abs(((u_uv).y - 0.22f)) - 1.48f))));
var u_negFlag: f32 = (1.0f - st__smoothstep_f32((-u_blur), u_blur, max((abs(((u_uv).y - 1.55f)) - 0.24f), (abs((u_uv).x) - 1.65f))));
var u_above: f32 = st__smoothstep_f32(0.04f, 0.24f, (u_a).y);
var u_az: f32 = atan2((u_a).z, ((u_a).x + 1e-6f));
var u_vertBank: f32 = ((exp((-u_sq(((u_az + 0.92f) / (0.09f + (u_rough * 0.50f)))))) * st__smoothstep_f32((-0.55f), (-0.12f), (u_a).y)) * (1.0f - st__smoothstep_f32(0.42f, 0.82f, (u_a).y)));
var u_rimBank: f32 = ((exp((-u_sq(((u_az - 2.35f) / (0.18f + (u_rough * 0.55f)))))) * st__smoothstep_f32((-0.20f), 0.02f, (u_a).y)) * (1.0f - st__smoothstep_f32(0.48f, 0.84f, (u_a).y)));
var u_col: vec3f = ((u_baseSky + (vec3f(1.45f, 1.52f, 1.62f) * u_vertBank)) + (vec3f(1.08f, 0.92f, 0.78f) * u_rimBank));
u_col = ((u_col * (1.0f - ((0.88f * u_negFlag) * u_above))) + (u_above * ((vec3f(1.65f, 1.56f, 1.46f) * u_keyBox) + (vec3f(1.16f, 1.38f, 1.70f) * u_sideStrip))));
if ((u_uLightMode == 1i)) {
{
var u_lum: f32 = dot(u_col, vec3f(0.299f, 0.587f, 0.114f));
u_col = vec3f(u_lum);
}
} else {
if ((u_uLightMode == 2i)) {
{
u_col = (u_col * 0.45f);
}
} else {
if ((u_uLightMode == 3i)) {
{
u_col = ((u_col * 0.42f) + ((vec3f(1.4f, 1.15f, 0.92f) * exp((-u_sq(((u_az + 1.57f) / (0.28f + (u_rough * 0.6f))))))) * st__smoothstep_f32((-0.1f), 0.35f, (u_a).y)));
}
}
}
}
return u_col;
}
fn u_ggxSpec(st__a0: vec3f, st__a1: vec3f, st__a2: vec3f, st__a3: f32) -> f32 {
var u_n: vec3f = st__a0;
var u_v: vec3f = st__a1;
var u_l: vec3f = st__a2;
var u_rough: f32 = st__a3;
var u_h: vec3f = u_safeNorm((u_v + u_l));
var u_ndl: f32 = max(dot(u_n, u_l), 0.0f);
var u_ndv: f32 = max(dot(u_n, u_v), 0.015f);
var u_ndh: f32 = max(dot(u_n, u_h), 0.0f);
var u_a2: f32 = max(0.004f, pow(max(u_rough, 0.04f), 4.0f));
var u_d: f32 = (u_a2 / (u_PI * u_sq((((u_ndh * u_ndh) * (u_a2 - 1.0f)) + 1.0f))));
var u_vis: f32 = (u_ndl / ((4.0f * (u_ndl + 0.14f)) * (u_ndv + 0.14f)));
return min(4.5f, (u_d * u_vis));
}
fn u_perturbNailNormal(st__a0: vec3f, st__a1: vec3f) -> vec3f {
var u_p: vec3f = st__a0;
var u_n: vec3f = st__a1;
var u_phase1: f32 = ((((u_p).x * 230.0f) + (0.9f * sin(((u_p).z * 8.0f)))) + (1.4f * u_noise2(vec2f(((u_p).x * 28.0f), ((u_p).z * 3.5f)))));
var u_phase2: f32 = (((u_p).x * 460.0f) - (0.7f * (u_p).z));
var u_fw1: f32 = fwidth(u_phase1);
var u_fw2: f32 = fwidth(u_phase2);
var u_atten1: f32 = (1.0f - st__smoothstep_f32(0.65f, 2.5f, u_fw1));
var u_atten2: f32 = (1.0f - st__smoothstep_f32(0.65f, 2.5f, u_fw2));
var u_dRdx: f32 = (((cos(u_phase1) * 0.026f) * u_atten1) + ((cos(u_phase2) * 0.012f) * u_atten2));
var u_proxFade: f32 = st__smoothstep_f32((u_cuticleArcZ((u_p).x) - 0.01f), (u_cuticleArcZ((u_p).x) + 0.09f), (u_p).z);
var u_tX: vec3f = u_safeNorm(cross(vec3f(0.0f, 0.0f, 1.0f), u_n));
return u_safeNorm((u_n - (u_tX * (u_dRdx * u_proxFade))));
}
fn u_perturbSkinNormal(st__a0: vec3f, st__a1: vec3f, u_furrowMask: ptr<function, f32>) -> vec3f {
var u_p: vec3f = st__a0;
var u_n: vec3f = st__a1;
var u_distFactor: f32 = st__smoothstep_f32((-0.10f), 0.55f, (u_p).z);
var u_rVec: vec2f = vec2f(((u_p).x * 1.15f), (((u_p).z - 0.42f) * 0.85f));
var u_rDist: f32 = sqrt((dot(u_rVec, u_rVec) + 1e-5f));
var u_ridgePhase: f32 = ((u_rDist * 140.0f) + (2.0f * u_noise2(((u_p).xz * 7.5f))));
var u_attenR: f32 = (1.0f - st__smoothstep_f32(0.65f, 2.5f, fwidth(u_ridgePhase)));
var u_dRidgeXZ: vec2f = ((((((u_rVec / u_rDist) * vec2f(1.15f, 0.85f)) * cos(u_ridgePhase)) * 0.055f) * u_attenR) * u_distFactor);
var u_u1: f32 = ((((u_p).x * 0.82f) + ((u_p).z * 0.57f)) * 52.0f);
var u_u2: f32 = ((((u_p).x * 0.82f) - ((u_p).z * 0.57f)) * 44.0f);
var u_attenF: f32 = (1.0f - st__smoothstep_f32(0.30f, 1.2f, max(fwidth(u_u1), fwidth(u_u2))));
var u_ph1: f32 = (((u_u1 + (0.22f * sin(((u_p).z * 18.0f)))) * 2.0f) * u_PI);
var u_ph2: f32 = (((u_u2 + (0.22f * cos(((u_p).x * 18.0f)))) * 2.0f) * u_PI);
var u_c1: f32 = (0.5f + (0.5f * cos(u_ph1)));
var u_c2: f32 = (0.5f + (0.5f * cos(u_ph2)));
var u_groove1: f32 = pow(max(u_c1, 1e-4f), 4.0f);
var u_groove2: f32 = pow(max(u_c2, 1e-4f), 4.0f);
(*u_furrowMask) = u_sat(((max(u_groove1, u_groove2) * u_attenF) * (1.0f - (0.45f * u_distFactor))));
var u_dG1: f32 = ((-sin(u_ph1)) * pow(max(u_c1, 1e-4f), 3.0f));
var u_dG2: f32 = ((-sin(u_ph2)) * pow(max(u_c2, 1e-4f), 3.0f));
var u_dFurrowXZ: vec2f = (((((vec2f(0.82f, 0.57f) * u_dG1) + (vec2f(0.82f, (-0.57f)) * u_dG2)) * 0.065f) * u_attenF) * (1.0f - (0.50f * u_distFactor)));
var u_gXZ: vec2f = (u_dRidgeXZ + u_dFurrowXZ);
var u_tX: vec3f = u_safeNorm(cross(vec3f(0.0f, 0.0f, 1.0f), u_n));
var u_tZ: vec3f = u_safeNorm(cross(u_n, u_tX));
return u_safeNorm(((u_n - (u_tX * (u_gXZ).x)) - (u_tZ * (u_gXZ).y)));
}
fn u_shadeSpecimen(st__a0: vec3f, st__a1: vec3f, st__a2: vec3f, st__a3: f32) -> vec3f {
var u_pWorld: vec3f = st__a0;
var u_nGeom: vec3f = st__a1;
var u_rd: vec3f = st__a2;
var u_matId: f32 = st__a3;
var u_p: vec3f = u_applyFlex(u_pWorld);
var u_v: vec3f = (-u_rd);
var u_rig: t_LightRig = u_getLightRig(u_pWorld);
var u_shKey: f32 = u_softShadow((u_pWorld + (u_nGeom * 0.0025f)), u_rig.u_keyDir, u_rig.u_shadowK);
var u_ao: f32 = u_calcAO(u_pWorld, u_nGeom);
var u_n: vec3f = u_nGeom;
var u_furrowMask: f32 = 0.0f;
if ((u_matId == u_MAT_NAIL)) {
{
u_n = u_perturbNailNormal(u_p, u_nGeom);
}
} else {
{
var st__t0: f32 = u_furrowMask;
let st__t1: vec3f = u_perturbSkinNormal(u_p, u_nGeom, &st__t0);
u_furrowMask = st__t0;
u_n = st__t1;
}
}
var u_ndlKey: f32 = dot(u_n, u_rig.u_keyDir);
var u_ndlFill: f32 = max(dot(u_n, u_rig.u_fillDir), 0.0f);
var u_ndlRim: f32 = max(dot(u_n, u_rig.u_rimDir), 0.0f);
var u_cosI: f32 = u_sat(dot(u_n, u_v));
var u_col: vec3f = vec3f(0.0f);
if ((u_matId == u_MAT_NAIL)) {
{
var u_zCut: f32 = u_cuticleArcZ((u_p).x);
var u_zDet: f32 = u_detachArcZ((u_p).x);
var u_hw: f32 = u_nailHalfWidth((u_p).z);
var u_xRel: f32 = (abs((u_p).x) / max(u_hw, 0.15f));
var u_lunulaArc: f32 = (u_zCut + (0.215f * sqrt(max((1.0f - u_sq(min(max(((u_p).x / (u_hw * 0.88f)), (-1.0f)), 1.0f))), 0.0f))));
var u_lunulaMask: f32 = (st__smoothstep_f32((u_lunulaArc + 0.045f), (u_lunulaArc - 0.035f), (u_p).z) * st__smoothstep_f32((u_zCut - 0.02f), (u_zCut + 0.03f), (u_p).z));
var u_freeMask: f32 = st__smoothstep_f32((u_zDet - 0.032f), (u_zDet + 0.045f), (u_p).z);
var u_onychoBand: f32 = (exp((-u_sq((((u_p).z - (u_zDet - 0.022f)) / 0.042f)))) * (1.0f - (u_freeMask * 0.6f)));
var u_capStreak: f32 = u_noise2(vec2f(((u_p).x * 58.0f), ((u_p).z * 6.5f)));
var u_fineMottle: f32 = u_fbm2((((u_p).xz * 12.0f) + vec2f(3.1f, 1.7f)));
var u_vascularBed: vec3f = mix(vec3f(0.55f, 0.25f, 0.23f), vec3f(0.66f, 0.34f, 0.30f), vec3f((0.5f + (0.35f * u_capStreak))));
u_vascularBed = mix(u_vascularBed, vec3f(0.68f, 0.46f, 0.41f), vec3f(((u_sat(u_uOpen) * 0.28f) * st__smoothstep_f32((-0.1f), 0.5f, (u_p).z))));
u_vascularBed = mix(u_vascularBed, vec3f(0.49f, 0.19f, 0.18f), vec3f((0.38f * u_onychoBand)));
u_vascularBed = mix(u_vascularBed, vec3f(0.64f, 0.47f, 0.40f), vec3f((0.28f * st__smoothstep_f32(0.72f, 1.0f, u_xRel))));
var u_lunulaCol: vec3f = mix(vec3f(0.74f, 0.67f, 0.61f), vec3f(0.82f, 0.76f, 0.70f), vec3f(u_fineMottle));
var u_freeEdgeCol: vec3f = mix(vec3f(0.74f, 0.69f, 0.59f), vec3f(0.83f, 0.78f, 0.69f), vec3f((0.4f + (0.4f * u_fineMottle))));
var u_albedo: vec3f = mix(u_vascularBed, u_lunulaCol, vec3f((u_lunulaMask * 0.82f)));
u_albedo = mix(u_albedo, u_freeEdgeCol, vec3f((u_freeMask * 0.92f)));
var u_edgeAO: f32 = (1.0f - ((0.16f * st__smoothstep_f32(0.82f, 1.02f, u_xRel)) * (1.0f - u_freeMask)));
u_albedo = (u_albedo * u_edgeAO);
if ((u_uLightMode == 1i)) {
{
var u_l: f32 = dot(u_albedo, vec3f(0.299f, 0.587f, 0.114f));
u_albedo = vec3f(mix(0.42f, 0.82f, u_sat(u_l)));
}
}
var u_wrapKey: vec3f = vec3f(u_sat(((u_ndlKey + 0.48f) / 1.48f)), u_sat(((u_ndlKey + 0.26f) / 1.26f)), u_sat(((u_ndlKey + 0.14f) / 1.14f)));
var u_sssTint: vec3f = mix(vec3f(0.92f, 0.34f, 0.26f), vec3f(0.96f, 0.80f, 0.58f), vec3f(u_freeMask));
if ((u_uLightMode == 1i)) {
u_sssTint = vec3f(0.5f);
}
var u_backLight: f32 = ((u_safePow(u_sat(dot(u_v, ((-u_rig.u_keyDir) + (u_n * 0.35f)))), 2.6f) * (0.28f + (0.85f * u_freeMask))) + (u_safePow(u_sat(dot(u_v, ((-u_rig.u_rimDir) + (u_n * 0.35f)))), 2.2f) * (0.32f + (0.75f * u_freeMask))));
var u_trans: vec3f = (((u_sssTint * u_backLight) * (0.38f * u_rig.u_sssBoost)) * ((u_rig.u_keyCol * 0.65f) + (u_rig.u_rimCol * 0.85f)));
var u_diff: vec3f = (u_albedo * (((((u_rig.u_keyCol * u_wrapKey) * mix(0.26f, 1.0f, u_shKey)) + (u_rig.u_fillCol * (0.25f + (0.75f * u_ndlFill)))) + (u_rig.u_rimCol * (0.30f * u_ndlRim))) + vec3f((u_rig.u_ambScale * (0.72f + (0.28f * max((u_n).y, 0.0f)))))));
var u_ridgeRough: f32 = (((0.095f + (0.055f * u_freeMask)) + (0.025f * u_lunulaMask)) + (0.020f * u_fineMottle));
var u_broadRough: f32 = (0.28f + (0.06f * u_freeMask));
var u_F: f32 = (0.043f + (0.957f * u_safePow((1.0f - u_cosI), 5.0f)));
var u_refl: vec3f = reflect(u_rd, u_n);
var u_envSharp: vec3f = (u_studioSky(u_refl, u_pWorld, u_ridgeRough) * u_rig.u_envScale);
var u_envBroad: vec3f = (u_studioSky(u_refl, u_pWorld, u_broadRough) * u_rig.u_envScale);
var u_specDirect: vec3f = ((((u_rig.u_keyCol * ((0.85f * u_ggxSpec(u_n, u_v, u_rig.u_keyDir, u_ridgeRough)) + (0.28f * u_ggxSpec(u_n, u_v, u_rig.u_keyDir, u_broadRough)))) * u_shKey) + ((u_rig.u_fillCol * 0.55f) * u_ggxSpec(u_n, u_v, u_rig.u_fillDir, u_ridgeRough))) + ((u_rig.u_rimCol * 0.65f) * u_ggxSpec(u_n, u_v, u_rig.u_rimDir, u_ridgeRough)));
u_col = ((u_ao * (u_diff + u_trans)) + ((u_F * ((mix(u_envBroad, u_envSharp, vec3f(0.78f)) * (0.55f + (0.45f * u_shKey))) + u_specDirect)) * (0.70f + (0.30f * u_ao))));
}
} else {
{
var u_isCuticle: f32 = select(0.0f, 1.0f, (u_matId == u_MAT_CUTICLE));
var u_mottle1: f32 = u_fbm2((((u_p).xz * 4.5f) + vec2f(1.4f, (-2.3f))));
var u_mottle2: f32 = u_fbm2((((u_p).xz * 14.0f) + vec2f((-3.7f), 5.2f)));
var u_pinkZone: f32 = (st__smoothstep_f32((-0.55f), 0.45f, (u_p).z) * st__smoothstep_f32(0.05f, 0.45f, (u_p).y));
var u_skinBase: vec3f = mix(vec3f(0.54f, 0.35f, 0.27f), vec3f(0.64f, 0.42f, 0.33f), vec3f(u_mottle1));
u_skinBase = mix(u_skinBase, vec3f(0.58f, 0.33f, 0.28f), vec3f((0.30f * u_pinkZone)));
u_skinBase = (u_skinBase * ((0.94f + (0.11f * u_mottle2)) * (1.0f - (0.16f * u_furrowMask))));
var u_cutZone: f32 = st__smoothstep_f32((-1.02f), (-1.11f), (u_p).z);
u_skinBase = mix(u_skinBase, vec3f(0.48f, 0.35f, 0.30f), vec3f((0.35f * u_cutZone)));
var u_cuticleCol: vec3f = mix(vec3f(0.68f, 0.56f, 0.48f), vec3f(0.76f, 0.66f, 0.59f), vec3f(u_mottle2));
var u_albedo: vec3f = mix(u_skinBase, u_cuticleCol, vec3f((u_isCuticle * 0.85f)));
if ((u_uLightMode == 1i)) {
{
var u_l: f32 = dot(u_albedo, vec3f(0.299f, 0.587f, 0.114f));
u_albedo = vec3f(mix(0.32f, 0.72f, u_sat(u_l)));
}
}
var u_wrapKey: vec3f = vec3f(u_sat(((u_ndlKey + 0.55f) / 1.55f)), u_sat(((u_ndlKey + 0.28f) / 1.28f)), u_sat(((u_ndlKey + 0.14f) / 1.14f)));
var u_termBand: f32 = (exp((-u_sq(((u_ndlKey - 0.05f) / 0.38f)))) * u_shKey);
var u_sssCol: vec3f = ((((vec3f(0.75f, 0.24f, 0.16f) * u_termBand) * 0.22f) * u_rig.u_sssBoost) * (1.0f - (0.5f * u_isCuticle)));
var u_backRim: f32 = (u_safePow((1.0f - u_cosI), 2.6f) * (0.35f + (0.65f * u_safePow(u_sat(dot(u_v, ((-u_rig.u_keyDir) + (u_n * 0.4f)))), 2.0f))));
var u_backTrans: vec3f = ((((vec3f(0.82f, 0.26f, 0.16f) * u_backRim) * 0.26f) * u_rig.u_sssBoost) * ((u_rig.u_keyCol * 0.5f) + (u_rig.u_rimCol * 0.8f)));
if ((u_uLightMode == 1i)) {
{
u_sssCol = vec3f(0.0f);
u_backTrans = vec3f(0.0f);
}
}
var u_diff: vec3f = (((u_albedo * (((((u_rig.u_keyCol * u_wrapKey) * mix(0.24f, 1.0f, u_shKey)) + (u_rig.u_fillCol * (0.28f + (0.72f * u_ndlFill)))) + (u_rig.u_rimCol * (0.35f * u_ndlRim))) + vec3f((u_rig.u_ambScale * (0.68f + (0.32f * max((u_n).y, 0.0f))))))) + u_sssCol) + u_backTrans);
var u_rough: f32 = mix(((0.36f + (0.09f * u_furrowMask)) + (0.05f * u_mottle2)), 0.54f, u_isCuticle);
var u_F: f32 = (0.028f + (0.972f * u_safePow((1.0f - u_cosI), 5.0f)));
var u_refl: vec3f = reflect(u_rd, u_n);
var u_env: vec3f = (u_studioSky(u_refl, u_pWorld, u_rough) * u_rig.u_envScale);
var u_specDirect: vec3f = (((((u_rig.u_keyCol * 0.52f) * u_ggxSpec(u_n, u_v, u_rig.u_keyDir, u_rough)) * u_shKey) + ((u_rig.u_fillCol * 0.35f) * u_ggxSpec(u_n, u_v, u_rig.u_fillDir, u_rough))) + ((u_rig.u_rimCol * 0.50f) * u_ggxSpec(u_n, u_v, u_rig.u_rimDir, u_rough)));
u_col = ((u_ao * u_diff) + ((u_F * ((u_env * (0.50f + (0.50f * u_shKey))) + u_specDirect)) * u_ao));
}
}
return max(u_col, vec3f(0.0f));
}
fn u_shadeBench(st__a0: vec3f, st__a1: vec3f) -> vec3f {
var u_p: vec3f = st__a0;
var u_rd: vec3f = st__a1;
var u_rig: t_LightRig = u_getLightRig(u_p);
var u_baseCol: vec3f = (vec3f(0.24f, 0.25f, 0.26f) * (0.985f + (0.025f * u_phaseNoise((u_p * 220.0f)))));
if ((u_uLightMode == 1i)) {
u_baseCol = vec3f(0.26f);
}
if ((u_uLightMode == 2i)) {
u_baseCol = (u_baseCol * 0.78f);
}
if ((u_uLightMode == 3i)) {
u_baseCol = (u_baseCol * 0.65f);
}
var u_shRay: f32 = u_softShadow((u_p + vec3f(0.0f, 0.004f, 0.0f)), u_rig.u_keyDir, (u_rig.u_shadowK * 0.85f));
var u_dFingerNear: f32 = u_mapDist(vec3f((u_p).x, 0.02f, (u_p).z));
var u_contactAO: f32 = st__smoothstep_f32((-0.02f), 0.24f, u_dFingerNear);
var u_sh: f32 = mix(0.18f, 1.0f, (u_shRay * (0.48f + (0.52f * u_contactAO))));
var u_r2: f32 = dot(((u_p).xz - vec2f((-0.15f), 0.05f)), ((u_p).xz - vec2f((-0.15f), 0.05f)));
var u_pool: f32 = (0.42f + (0.68f * exp(((-0.14f) * u_r2))));
var u_cosI: f32 = u_sat((-(u_rd).y));
var u_F: f32 = (0.025f + (0.25f * u_safePow((1.0f - u_cosI), 4.0f)));
var u_refl: vec3f = ((u_studioSky(reflect(u_rd, vec3f(0.0f, 1.0f, 0.0f)), u_p, 0.65f) * u_rig.u_envScale) * 0.16f);
var u_col: vec3f = (((u_baseCol * u_sh) * u_pool) + ((u_F * u_refl) * u_sh));
return max(u_col, vec3f(0.0f));
}
fn u_renderSample(st__a0: vec2f) -> vec3f {
var u_offset: vec2f = st__a0;
var u_eye: vec3f;
var u_at: vec3f;
var u_focal: f32;
if ((u_uCamMode == 1i)) {
{
u_eye = vec3f(0.68f, 1.08f, 0.72f);
u_at = vec3f(0.02f, 0.44f, (-0.05f));
u_focal = 4.65f;
}
} else {
{
u_eye = vec3f(1.52f, 2.02f, 1.92f);
u_at = vec3f((-0.02f), 0.26f, (-0.02f));
u_focal = 3.10f;
}
}
var u_fwd: vec3f = u_safeNorm((u_at - u_eye));
var u_right: vec3f = u_safeNorm(cross(u_fwd, vec3f(0.0f, 1.0f, 0.0f)));
var u_up: vec3f = cross(u_right, u_fwd);
var u_res: vec2f = max((u_iResolution).xy, vec2f(1.0f));
var u_uv: vec2f = (((2.0f * ((st__fragCoord).xy + u_offset)) - u_res) / min((u_res).y, ((u_res).x * 0.75f)));
var u_rd: vec3f = u_safeNorm((((u_focal * u_fwd) + ((u_uv).x * u_right)) + ((u_uv).y * u_up)));
var u_tBench: f32 = select(u_FAR, min(u_FAR, ((-(u_eye).y) / (u_rd).y)), ((u_rd).y < (-0.0015f)));
var u_tHit: f32 = u_traceSpecimen(u_eye, u_rd, u_tBench);
if ((u_tHit > 0.0f)) {
{
var u_p: vec3f = (u_eye + (u_rd * u_tHit));
var u_n: vec3f = u_calcNormal(u_p);
var u_matId: f32 = u_mapMat(u_p);
return u_shadeSpecimen(u_p, u_n, u_rd, u_matId);
}
}
if ((u_tBench < u_FAR)) {
{
var u_pBench: vec3f = (u_eye + (u_rd * u_tBench));
var u_bench: vec3f = u_shadeBench(u_pBench, u_rd);
var u_fog: f32 = st__smoothstep_f32(3.5f, 13.5f, u_tBench);
var u_bg: vec3f = (vec3f(0.09f, 0.10f, 0.115f) * select(1.0f, 0.55f, (u_uLightMode == 3i)));
return mix(u_bench, u_bg, vec3f(u_fog));
}
}
var u_bg: vec3f = mix(vec3f(0.08f, 0.09f, 0.105f), vec3f(0.14f, 0.155f, 0.175f), vec3f(u_sat((((u_rd).y * 1.5f) + 0.2f))));
return (u_bg * select(1.0f, 0.55f, (u_uLightMode == 3i)));
}
fn u_acesToneMap(st__a0: vec3f) -> vec3f {
var u_x: vec3f = st__a0;
const u_a: f32 = 2.51f;
const u_b: f32 = 0.03f;
const u_c: f32 = 2.43f;
const u_d: f32 = 0.59f;
const u_e: f32 = 0.14f;
return min(max(((u_x * ((u_a * u_x) + u_b)) / max(((u_x * ((u_c * u_x) + u_d)) + u_e), vec3f(1e-5f))), vec3f(0.0f)), vec3f(1.0f));
}
fn u_main() {
var u_c0: vec3f = u_renderSample(vec2f((-0.24f), 0.18f));
var u_c1: vec3f = u_renderSample(vec2f(0.24f, (-0.18f)));
var u_linear: vec3f = max((0.5f * (u_c0 + u_c1)), vec3f(0.0f));
var u_mapped: vec3f = u_acesToneMap((u_linear * 0.90f));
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
