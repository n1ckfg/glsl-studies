// Ported from skin/lib/05_subdermal_veins_under_thin_skin.glsl with glsl-to-wgsl (naga-backed)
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
const u_MAT_CUT_TISSUE: f32 = 2.0f;
const u_MAT_VEIN_WALL: f32 = 3.0f;
const u_MAT_VEIN_LUMEN: f32 = 4.0f;
struct t_VeinSample {
  u_sdTube: f32,
  u_latDist: f32,
  u_depth: f32,
  u_radius: f32,
  u_valve: f32,
  u_deepLat: f32,
  u_deepDepth: f32,
  u_deepRad: f32,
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
var u_e: f32 = st__a1;
return pow(max(u_x, 0.0f), u_e);
}
fn u_safeNorm(st__a0: vec3f) -> vec3f {
var u_v: vec3f = st__a0;
return (u_v * inverseSqrt(max(dot(u_v, u_v), 1e-12f)));
}
fn u_rot2(st__a0: f32) -> mat2x2f {
var u_a: f32 = st__a0;
var u_c: f32 = cos(u_a);
var u_s: f32 = sin(u_a);
return mat2x2f(u_c, u_s, (-u_s), u_c);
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
fn u_hash31(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_k: vec3u = vec3u(vec3i(floor(u_p)));
var u_v: u32 = ((((u_k).x * 2246822519u) ^ ((u_k).y * 3266489917u)) ^ ((u_k).z * 668265263u));
u_v = ((u_v ^ (u_v >> 13u)) * 2246822519u);
return (f32((u_v >> 8u)) / 16777216.0f);
}
fn u_vnoise2(st__a0: vec2f) -> f32 {
var u_p: vec2f = st__a0;
var u_i: vec2f = floor(u_p);
var u_f: vec2f = (u_p - u_i);
var u_u: vec2f = ((u_f * u_f) * (3.0f - (2.0f * u_f)));
return mix(mix(u_hash21(u_i), u_hash21((u_i + vec2f(1.0f, 0.0f))), (u_u).x), mix(u_hash21((u_i + vec2f(0.0f, 1.0f))), u_hash21((u_i + vec2f(1.0f, 1.0f))), (u_u).x), (u_u).y);
}
fn u_fbm2(st__a0: vec2f) -> f32 {
var u_p: vec2f = st__a0;
var u_s: f32 = 0.0f;
var u_a: f32 = 0.54f;
var u_m: mat2x2f = mat2x2f(0.80f, 0.60f, (-0.60f), 0.80f);
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 4i))) { break; }
{
{
u_s = (u_s + (u_a * u_vnoise2(u_p)));
u_p = (((u_m * u_p) * 2.03f) + vec2f(13.7f, (-9.2f)));
u_a = (u_a * 0.48f);
}
}
continuing {
u_i = (u_i + 1i);
}
}
}
return u_s;
}
fn u_voronoi2(st__a0: vec2f) -> vec2f {
var u_p: vec2f = st__a0;
var u_n: vec2f = floor(u_p);
var u_f: vec2f = (u_p - u_n);
var u_md: f32 = 8.0f;
var u_md2: f32 = 8.0f;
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
var u_o: vec2f = vec2f(u_hash21((u_n + u_g)), u_hash21(((u_n + u_g) + vec2f(37.1f, 19.7f))));
var u_r: vec2f = (((u_g + 0.16f) + (0.68f * u_o)) - u_f);
var u_d: f32 = dot(u_r, u_r);
if ((u_d < u_md)) {
{
u_md2 = u_md;
u_md = u_d;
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
return vec2f(sqrt(max(u_md, 0.0f)), sqrt(max(u_md2, 0.0f)));
}
fn u_engorgement() -> f32 {
var u_pulse: f32 = select(0.0f, (0.045f * sin((u_iTime * 3.8f))), (u_iTime > 0.0f));
return (u_sat(u_uOpen) + (u_pulse * (0.4f + (0.6f * u_sat(u_uOpen)))));
}
fn u_forearmProfile(st__a0: f32) -> vec2f {
var u_x: f32 = st__a0;
var u_t: f32 = u_sat(((u_x + 1.0f) * 0.5f));
var u_halfW: f32 = (mix(0.42f, 0.58f, st__smoothstep_f32(0.0f, 0.92f, u_t)) + (0.018f * exp((-u_sq(((u_x + 0.72f) / 0.16f))))));
var u_crownH: f32 = mix(0.285f, 0.365f, st__smoothstep_f32(0.0f, 0.88f, u_t));
return vec2f(u_halfW, u_crownH);
}
fn u_volarTopY(st__a0: f32, st__a1: f32) -> f32 {
var u_x: f32 = st__a0;
var u_z: f32 = st__a1;
var u_prof: vec2f = u_forearmProfile(u_x);
var u_halfW: f32 = (u_prof).x;
var u_crownH: f32 = (u_prof).y;
var u_zn: f32 = min(max((u_z / max(u_halfW, 0.05f)), (-0.98f)), 0.98f);
var u_dome: f32 = sqrt(max((1.0f - ((u_zn * u_zn) * 0.92f)), 0.04f));
var u_wristMask: f32 = st__smoothstep_f32(0.20f, (-0.78f), u_x);
var u_tendon1: f32 = ((0.014f * exp((-u_sq(((u_z - 0.035f) / 0.058f))))) * u_wristMask);
var u_tendon2: f32 = ((0.010f * exp((-u_sq(((u_z + 0.125f) / 0.052f))))) * u_wristMask);
var u_arch: f32 = (0.018f * exp((-u_sq(((u_x + 0.10f) / 0.65f)))));
return ((((u_crownH * (0.50f + (0.50f * u_dome))) + u_tendon1) + u_tendon2) + u_arch);
}
fn u_sdSeg2(st__a0: vec2f, st__a1: vec2f, st__a2: vec2f) -> vec2f {
var u_p: vec2f = st__a0;
var u_a: vec2f = st__a1;
var u_b: vec2f = st__a2;
var u_pa: vec2f = (u_p - u_a);
var u_ba: vec2f = (u_b - u_a);
var u_h: f32 = u_sat((dot(u_pa, u_ba) / max(dot(u_ba, u_ba), 1e-6f)));
return vec2f(length((u_pa - (u_ba * u_h))), u_h);
}
fn u_accumVeinCurve(st__a0: vec3f, st__a1: f32, st__a2: f32, st__a3: f32, st__a4: f32, st__a5: f32, st__a6: f32, st__a7: f32, st__a8: f32, st__a9: f32, st__a10: f32, st__a11: f32, st__a12: f32, u_vs: ptr<function, t_VeinSample>) {
var u_p: vec3f = st__a0;
var u_x0: f32 = st__a1;
var u_x1: f32 = st__a2;
var u_zA: f32 = st__a3;
var u_zB: f32 = st__a4;
var u_zAmp: f32 = st__a5;
var u_zFreq: f32 = st__a6;
var u_zPhase: f32 = st__a7;
var u_d0: f32 = st__a8;
var u_d1: f32 = st__a9;
var u_r0: f32 = st__a10;
var u_r1: f32 = st__a11;
var u_eng: f32 = st__a12;
var u_xc: f32 = min(max((u_p).x, u_x0), u_x1);
var u_u: f32 = ((u_xc - u_x0) / max((u_x1 - u_x0), 1e-4f));
var u_zc: f32 = (mix(u_zA, u_zB, u_u) + (u_zAmp * sin(((u_xc * u_zFreq) + u_zPhase))));
var u_dzdx: f32 = (((u_zB - u_zA) / max((u_x1 - u_x0), 1e-4f)) + ((u_zAmp * u_zFreq) * cos(((u_xc * u_zFreq) + u_zPhase))));
var u_invSlope: f32 = inverseSqrt((1.0f + (u_dzdx * u_dzdx)));
var u_dx: f32 = ((u_p).x - u_xc);
var u_dz: f32 = ((u_p).z - u_zc);
var u_lat: f32 = select((abs(u_dz) * u_invSlope), length(vec2f(u_dx, u_dz)), (abs(u_dx) > 1e-5f));
var u_valve: f32 = (exp((-u_sq(((u_u - 0.44f) / 0.045f)))) + (0.7f * exp((-u_sq(((u_u - 0.76f) / 0.040f))))));
var u_rad: f32 = (mix(u_r0, u_r1, u_u) * ((1.0f + (0.36f * u_eng)) + ((0.14f * u_eng) * u_valve)));
var u_dep: f32 = max(0.004f, (mix(u_d0, u_d1, u_u) * (1.0f - (0.24f * u_eng))));
var u_surfY: f32 = u_volarTopY(u_xc, u_zc);
var u_cy: f32 = ((u_surfY - u_dep) - (u_rad * 0.55f));
var u_dy: f32 = ((u_p).y - u_cy);
var u_dist3: f32 = (length(vec2f(u_lat, u_dy)) - u_rad);
if ((u_dist3 < (*u_vs).u_sdTube)) {
{
(*u_vs).u_sdTube = u_dist3;
(*u_vs).u_latDist = u_lat;
(*u_vs).u_depth = u_dep;
(*u_vs).u_radius = u_rad;
(*u_vs).u_valve = u_valve;
}
}
var u_optScore: f32 = (u_lat / max((u_rad + (u_dep * 1.4f)), 0.01f));
var u_curDeepScore: f32 = ((*u_vs).u_deepLat / max(((*u_vs).u_deepRad + ((*u_vs).u_deepDepth * 1.4f)), 0.01f));
if (((u_dep > 0.022f) & (u_optScore < u_curDeepScore))) {
{
(*u_vs).u_deepLat = u_lat;
(*u_vs).u_deepDepth = u_dep;
(*u_vs).u_deepRad = u_rad;
}
}
}
fn u_sampleVenousTree(st__a0: vec3f, st__a1: f32) -> t_VeinSample {
var u_p: vec3f = st__a0;
var u_eng: f32 = st__a1;
var u_vs: t_VeinSample;
u_vs.u_sdTube = 10.0f;
u_vs.u_latDist = 10.0f;
u_vs.u_depth = 0.15f;
u_vs.u_radius = 0.02f;
u_vs.u_valve = 0.0f;
u_vs.u_deepLat = 10.0f;
u_vs.u_deepDepth = 0.15f;
u_vs.u_deepRad = 0.02f;
var st__t0: t_VeinSample = u_vs;
u_accumVeinCurve(u_p, (-0.92f), 0.88f, (-0.06f), 0.20f, 0.042f, 3.6f, 0.4f, 0.011f, 0.025f, 0.026f, 0.036f, u_eng, &st__t0);
u_vs = st__t0;
var st__t1: t_VeinSample = u_vs;
u_accumVeinCurve(u_p, (-0.34f), 0.76f, (-0.01f), (-0.22f), 0.034f, 4.9f, (-0.7f), 0.008f, 0.015f, 0.022f, 0.018f, u_eng, &st__t1);
u_vs = st__t1;
var st__t2: t_VeinSample = u_vs;
u_accumVeinCurve(u_p, (-0.78f), 0.56f, 0.14f, 0.34f, 0.038f, 4.1f, 1.8f, 0.036f, 0.062f, 0.024f, 0.028f, u_eng, &st__t2);
u_vs = st__t2;
var st__t3: t_VeinSample = u_vs;
u_accumVeinCurve(u_p, (-0.05f), 0.46f, 0.06f, (-0.14f), 0.022f, 6.2f, 0.9f, 0.017f, 0.029f, 0.016f, 0.015f, u_eng, &st__t3);
u_vs = st__t3;
var st__t4: t_VeinSample = u_vs;
u_accumVeinCurve(u_p, (-0.58f), 0.84f, (-0.19f), (-0.03f), 0.045f, 3.2f, 2.3f, 0.052f, 0.070f, 0.026f, 0.022f, u_eng, &st__t4);
u_vs = st__t4;
var st__t5: t_VeinSample = u_vs;
u_accumVeinCurve(u_p, (-0.88f), (-0.28f), 0.07f, (-0.02f), 0.018f, 7.5f, (-1.2f), 0.010f, 0.014f, 0.014f, 0.017f, u_eng, &st__t5);
u_vs = st__t5;
return u_vs;
}
fn u_cutawayMask(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_q: vec2f = (u_rot2((-0.34f)) * ((u_p).xz - vec2f(0.36f, 0.08f)));
var u_dPlaneX: f32 = (0.0f - (u_q).x);
var u_dPlaneZ: f32 = ((-0.05f) - (u_q).y);
var u_dFloor: f32 = (0.135f - (u_p).y);
return u_smax(max(u_dPlaneX, u_dPlaneZ), u_dFloor, 0.015f);
}
fn u_forearmBaseSDF(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_prof: vec2f = u_forearmProfile((u_p).x);
var u_halfW: f32 = (u_prof).x;
var u_crownH: f32 = (u_prof).y;
var u_cy: f32 = (u_crownH * 0.50f);
var u_ry: f32 = (u_crownH * 0.50f);
var u_q: vec2f = vec2f(((u_p).z / max(u_halfW, 0.05f)), (((u_p).y - u_cy) / max(u_ry, 0.05f)));
var u_flatBot: f32 = select(0.0f, 0.12f, ((u_p).y < u_cy));
var u_rNorm: f32 = length(vec2f((u_q).x, ((u_q).y * (1.0f + u_flatBot))));
var u_dCross: f32 = (((u_rNorm - 1.0f) * min(u_halfW, u_ry)) * 0.92f);
u_dCross = u_smax(u_dCross, (-(u_p).y), 0.028f);
var u_topMask: f32 = st__smoothstep_f32(0.08f, 0.24f, (u_p).y);
var u_wristMask: f32 = st__smoothstep_f32(0.20f, (-0.78f), (u_p).x);
var u_tendon1: f32 = ((0.014f * exp((-u_sq((((u_p).z - 0.035f) / 0.058f))))) * u_wristMask);
var u_tendon2: f32 = ((0.010f * exp((-u_sq((((u_p).z + 0.125f) / 0.052f))))) * u_wristMask);
var u_arch: f32 = (0.018f * exp((-u_sq((((u_p).x + 0.10f) / 0.65f)))));
u_dCross = (u_dCross - (((u_tendon1 + u_tendon2) + u_arch) * u_topMask));
var u_dEnds: f32 = (abs((u_p).x) - 0.96f);
return u_smax(u_dCross, u_dEnds, 0.045f);
}
fn u_skinVeinDisplacement(st__a0: vec3f, st__a1: t_VeinSample, st__a2: f32) -> f32 {
var u_p: vec3f = st__a0;
var u_vs: t_VeinSample = st__a1;
var u_eng: f32 = st__a2;
var u_topMask: f32 = st__smoothstep_f32(0.14f, 0.26f, (u_p).y);
if ((u_topMask <= 0.001f)) {
return 0.0f;
}
var u_depthAtten: f32 = exp(((-u_vs.u_depth) / 0.032f));
var u_tentWidth: f32 = (u_vs.u_radius * (1.55f + ((1.2f * u_vs.u_depth) / 0.03f)));
var u_ridge: f32 = exp((-u_sq((u_vs.u_latDist / max(u_tentWidth, 0.012f)))));
var u_engScale: f32 = mix(0.42f, 1.0f, u_eng);
var u_veinBump: f32 = ((((0.0145f + (0.006f * u_vs.u_valve)) * u_engScale) * u_depthAtten) * u_ridge);
var u_creaseEnv: f32 = (exp((-u_sq((((u_p).x + 0.58f) / 0.13f)))) * st__smoothstep_f32(0.38f, 0.12f, abs((u_p).z)));
var u_crease1: f32 = exp((-u_sq(((((u_p).x + 0.61f) + (0.018f * sin(((u_p).z * 7.0f)))) / 0.014f))));
var u_crease2: f32 = (0.65f * exp((-u_sq(((((u_p).x + 0.52f) + (0.014f * sin((((u_p).z * 6.0f) + 1.0f)))) / 0.016f)))));
var u_creases: f32 = (((-0.0042f) * u_creaseEnv) * (u_crease1 + u_crease2));
return ((u_veinBump + u_creases) * u_topMask);
}
fn u_mapDist(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_bp: vec3f = (abs((u_p - vec3f(0.0f, 0.20f, 0.0f))) - vec3f(1.16f, 0.32f, 0.76f));
var u_boxLB: f32 = (length(max(u_bp, vec3f(0.0f))) + min(max((u_bp).x, max((u_bp).y, (u_bp).z)), 0.0f));
if ((u_boxLB > 0.45f)) {
return u_boxLB;
}
var u_eng: f32 = u_engorgement();
var u_dBase: f32 = u_forearmBaseSDF(u_p);
var u_vs: t_VeinSample = u_sampleVenousTree(u_p, u_eng);
var u_disp: f32 = u_skinVeinDisplacement(u_p, u_vs, u_eng);
var u_dSkin: f32 = (u_dBase - u_disp);
var u_dCut: f32 = u_cutawayMask(u_p);
var u_dBody: f32 = u_smax(u_dSkin, (-u_dCut), 0.006f);
var u_qCut: vec2f = (u_rot2((-0.34f)) * ((u_p).xz - vec2f(0.36f, 0.08f)));
var u_dVeinClip: f32 = max(((u_qCut).x - 0.095f), ((u_qCut).y + 0.02f));
var u_dVeinCap: f32 = max(u_vs.u_sdTube, max(u_dVeinClip, (u_dBase - 0.005f)));
var u_lumenRad: f32 = max((u_vs.u_radius * 0.62f), 0.007f);
var u_dLumen: f32 = ((u_vs.u_sdTube + u_vs.u_radius) - u_lumenRad);
var u_dExposedVein: f32 = max(u_dVeinCap, (-u_dLumen));
var u_dFinal: f32 = min(u_dBody, u_dExposedVein);
return (u_dFinal * 0.72f);
}
fn u_classifyMat(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_eng: f32 = u_engorgement();
var u_dBase: f32 = u_forearmBaseSDF(u_p);
var u_vs: t_VeinSample = u_sampleVenousTree(u_p, u_eng);
var u_disp: f32 = u_skinVeinDisplacement(u_p, u_vs, u_eng);
var u_dSkin: f32 = (u_dBase - u_disp);
var u_dCut: f32 = u_cutawayMask(u_p);
var u_dBody: f32 = u_smax(u_dSkin, (-u_dCut), 0.006f);
var u_qCut: vec2f = (u_rot2((-0.34f)) * ((u_p).xz - vec2f(0.36f, 0.08f)));
var u_dVeinClip: f32 = max(((u_qCut).x - 0.095f), ((u_qCut).y + 0.02f));
var u_dVeinCap: f32 = max(u_vs.u_sdTube, max(u_dVeinClip, (u_dBase - 0.005f)));
var u_lumenRad: f32 = max((u_vs.u_radius * 0.62f), 0.007f);
var u_dLumen: f32 = ((u_vs.u_sdTube + u_vs.u_radius) - u_lumenRad);
var u_dExposedVein: f32 = max(u_dVeinCap, (-u_dLumen));
if ((u_dExposedVein < (u_dBody + 0.0012f))) {
{
if (((-u_dLumen) > (u_dVeinCap - 0.0015f))) {
return u_MAT_VEIN_LUMEN;
}
return u_MAT_VEIN_WALL;
}
}
if (((-u_dCut) > (u_dSkin - 0.003f))) {
return u_MAT_CUT_TISSUE;
}
return u_MAT_SKIN;
}
fn u_calcNormal(st__a0: vec3f) -> vec3f {
var u_p: vec3f = st__a0;
const u_e: f32 = 0.0014f;
var u_k: vec2f = vec2f(1.0f, (-1.0f));
return u_safeNorm((((((u_k).xyy * u_mapDist((u_p + ((u_k).xyy * u_e)))) + ((u_k).yyx * u_mapDist((u_p + ((u_k).yyx * u_e))))) + ((u_k).yxy * u_mapDist((u_p + ((u_k).yxy * u_e))))) + ((u_k).xxx * u_mapDist((u_p + ((u_k).xxx * u_e))))));
}
fn u_traceSpecimen(st__a0: vec3f, st__a1: vec3f, st__a2: f32) -> f32 {
var u_ro: vec3f = st__a0;
var u_rd: vec3f = st__a1;
var u_tMax: f32 = st__a2;
var u_t: f32 = 0.004f;
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 168i))) { break; }
{
{
var u_d: f32 = u_mapDist((u_ro + (u_rd * u_t)));
if ((u_d < 0.00055f)) {
return u_t;
}
u_t = (u_t + max(0.0005f, (u_d * 0.88f)));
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
return (-1.0f);
}
fn u_calcSoftShadow(st__a0: vec3f, st__a1: vec3f, st__a2: f32) -> f32 {
var u_ro: vec3f = st__a0;
var u_rd: vec3f = st__a1;
var u_tMax: f32 = st__a2;
var u_res: f32 = 1.0f;
var u_t: f32 = 0.015f;
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 36i))) { break; }
{
{
var u_h: f32 = u_mapDist((u_ro + (u_rd * u_t)));
u_res = min(u_res, min(max(((5.5f * u_h) / max(u_t, 0.01f)), 0.05f), 1.0f));
if ((u_res < 0.055f)) {
break;
}
u_t = (u_t + min(max((u_h * 0.85f), 0.012f), 0.16f));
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
return u_res;
}
fn u_calcAO(st__a0: vec3f, st__a1: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_n: vec3f = st__a1;
var u_occ: f32 = 0.0f;
var u_sca: f32 = 1.0f;
{
var u_i: i32 = 1i;
loop {
if (!((u_i <= 4i))) { break; }
{
{
var u_h: f32 = (0.018f * f32((u_i * u_i)));
var u_d: f32 = u_mapDist((u_p + (u_n * u_h)));
u_occ = (u_occ + (max(0.0f, (u_h - u_d)) * u_sca));
u_sca = (u_sca * 0.65f);
}
}
continuing {
u_i = (u_i + 1i);
}
}
}
return min(max((1.0f - (2.6f * u_occ)), 0.18f), 1.0f);
}
fn u_benchContactShadow(st__a0: vec3f, st__a1: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_lDir: vec3f = st__a1;
var u_shift: vec2f = ((-(u_lDir).xz) * (0.14f / max((u_lDir).y, 0.25f)));
var u_q: vec2f = ((u_p).xz - (u_shift * 0.55f));
var u_prof: vec2f = u_forearmProfile(min(max((u_q).x, (-0.96f)), 0.96f));
var u_dx: f32 = max((abs((u_q).x) - 0.94f), 0.0f);
var u_dz: f32 = max((abs((u_q).y) - ((u_prof).x * 0.92f)), 0.0f);
var u_dFoot: f32 = length(vec2f(u_dx, u_dz));
var u_tightContact: f32 = st__smoothstep_f32((-0.02f), 0.14f, u_dFoot);
var u_softPenumbra: f32 = st__smoothstep_f32((-0.05f), 0.42f, u_dFoot);
var u_raySh: f32 = u_calcSoftShadow((u_p + vec3f(0.0f, 0.008f, 0.0f)), u_lDir, 2.4f);
return mix(0.24f, 1.0f, (((0.38f * u_tightContact) + (0.62f * u_softPenumbra)) * (0.35f + (0.65f * u_raySh))));
}
fn u_studioEnv(st__a0: vec3f, st__a1: vec3f, st__a2: f32) -> vec3f {
var u_d: vec3f = st__a0;
var u_p: vec3f = st__a1;
var u_rough: f32 = st__a2;
var u_bg: vec3f = mix(vec3f(0.042f, 0.046f, 0.054f), vec3f(0.24f, 0.27f, 0.31f), vec3f(st__smoothstep_f32((-0.22f), 0.78f, (u_d).y)));
var u_a: vec3f = u_safeNorm((u_d + vec3f((0.06f * (u_p).x), (0.02f * (u_p).y), (0.07f * (u_p).z))));
var u_uv: vec2f = ((u_a).xz / max(0.14f, (u_a).y));
var u_blur: f32 = (0.075f + (u_rough * 0.85f));
var u_keyBox: f32 = (1.0f - st__smoothstep_f32((-u_blur), u_blur, max((abs(((u_uv).x + 0.48f)) - 0.68f), (abs(((u_uv).y + 0.30f)) - 0.78f))));
var u_rimStrip: f32 = (1.0f - st__smoothstep_f32((-u_blur), u_blur, max((abs(((u_uv).x - 1.28f)) - 0.19f), (abs(((u_uv).y - 0.22f)) - 1.48f))));
var u_negFlag: f32 = (1.0f - st__smoothstep_f32((-u_blur), u_blur, max((abs(((u_uv).y - 1.52f)) - 0.28f), (abs((u_uv).x) - 1.65f))));
var u_above: f32 = st__smoothstep_f32(0.04f, 0.24f, (u_a).y);
var u_az: f32 = atan2((u_a).z, ((u_a).x + 1e-7f));
var u_sideFill: f32 = ((exp((-u_sq(((u_az + 1.05f) / (0.14f + (u_rough * 0.55f)))))) * st__smoothstep_f32((-0.45f), (-0.05f), (u_a).y)) * (1.0f - st__smoothstep_f32(0.40f, 0.78f, (u_a).y)));
var u_backRim: f32 = ((exp((-u_sq(((u_az - 2.35f) / (0.22f + (u_rough * 0.58f)))))) * st__smoothstep_f32((-0.18f), 0.08f, (u_a).y)) * (1.0f - st__smoothstep_f32(0.45f, 0.82f, (u_a).y)));
if ((u_uLightMode == 1i)) {
{
var u_col: vec3f = (u_bg * (1.0f - ((0.75f * u_negFlag) * u_above)));
u_col = (u_col + (u_above * ((vec3f(1.55f) * u_keyBox) + (vec3f(1.10f) * u_rimStrip))));
u_col = (u_col + ((vec3f(0.85f) * u_sideFill) + (vec3f(0.70f) * u_backRim)));
return vec3f(dot(u_col, vec3f(0.299f, 0.587f, 0.114f)));
}
}
if ((u_uLightMode == 2i)) {
{
var u_col: vec3f = ((u_bg * 0.62f) * (1.0f - ((0.82f * u_negFlag) * u_above)));
u_col = (u_col + ((vec3f(2.45f, 2.15f, 1.80f) * u_sideFill) + (vec3f(0.80f, 0.92f, 1.10f) * u_backRim)));
u_col = (u_col + ((u_above * vec3f(0.45f, 0.48f, 0.54f)) * u_keyBox));
return u_col;
}
}
if ((u_uLightMode == 3i)) {
{
var u_col: vec3f = ((u_bg * 0.45f) * (1.0f - ((0.75f * u_negFlag) * u_above)));
u_col = (u_col + ((vec3f(2.80f, 2.35f, 1.95f) * u_backRim) + (vec3f(0.65f, 0.80f, 1.02f) * u_sideFill)));
u_col = (u_col + (u_above * ((vec3f(0.38f, 0.42f, 0.48f) * u_keyBox) + (vec3f(1.85f, 1.65f, 1.45f) * u_rimStrip))));
return u_col;
}
}
var u_col: vec3f = (u_bg * (1.0f - ((0.78f * u_negFlag) * u_above)));
u_col = (u_col + (u_above * ((vec3f(1.78f, 1.72f, 1.64f) * u_keyBox) + (vec3f(1.22f, 1.44f, 1.76f) * u_rimStrip))));
u_col = (u_col + ((vec3f(1.08f, 1.12f, 1.18f) * u_sideFill) + (vec3f(1.15f, 0.98f, 0.82f) * u_backRim)));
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
var u_a2: f32 = max(0.0025f, u_sq(u_sq(u_rough)));
var u_denom: f32 = (u_PI * u_sq((((u_ndh * u_ndh) * (u_a2 - 1.0f)) + 1.0f)));
return min(4.0f, (((u_a2 / max(u_denom, 1e-5f)) * u_ndl) / ((4.0f * (u_ndl + 0.14f)) * (u_ndv + 0.14f))));
}
fn u_skinMicroHeight(st__a0: vec2f, st__a1: f32) -> f32 {
var u_uv: vec2f = st__a0;
var u_filterScale: f32 = st__a1;
var u_uvL: vec2f = vec2f(((u_uv).x * 26.0f), ((u_uv).y * 17.0f));
var u_v1: vec2f = u_voronoi2((u_uvL + (0.25f * vec2f(u_vnoise2((u_uv * 8.0f)), u_vnoise2(((u_uv * 8.0f) + 19.3f))))));
var u_furrow1: f32 = (1.0f - st__smoothstep_f32(0.0f, 0.13f, ((u_v1).y - (u_v1).x)));
var u_v2: vec2f = u_voronoi2(((u_uv * 46.0f) + 7.3f));
var u_furrow2: f32 = (1.0f - st__smoothstep_f32(0.0f, 0.16f, ((u_v2).y - (u_v2).x)));
var u_pores: f32 = (st__smoothstep_f32(0.18f, 0.02f, (u_v1).x) * 0.45f);
var u_h1: f32 = ((((-0.55f) * u_furrow1) - (0.28f * u_pores)) * (1.0f - st__smoothstep_f32(0.25f, 1.10f, (u_filterScale * 22.0f))));
var u_h2: f32 = (((-0.28f) * u_furrow2) * (1.0f - st__smoothstep_f32(0.20f, 0.95f, (u_filterScale * 44.0f))));
return (u_h1 + u_h2);
}
fn u_perturbSkinNormal(st__a0: vec3f, st__a1: vec3f, st__a2: f32, st__a3: f32, st__a4: f32) -> vec3f {
var u_p: vec3f = st__a0;
var u_n: vec3f = st__a1;
var u_stretch: f32 = st__a2;
var u_rayT: f32 = st__a3;
var u_focal: f32 = st__a4;
var u_uv: vec2f = (u_p).xz;
var u_fwRaw: f32 = min(length(fwidth(u_uv)), 0.08f);
var u_fw: f32 = max(u_fwRaw, (u_rayT / max((u_focal * min(((u_iResolution).xy).x, ((u_iResolution).xy).y)), 1.0f)));
var u_eps: f32 = max(0.0018f, (u_fw * 0.75f));
var u_h0: f32 = u_skinMicroHeight(u_uv, u_fw);
var u_hx: f32 = u_skinMicroHeight((u_uv + vec2f(u_eps, 0.0f)), u_fw);
var u_hz: f32 = u_skinMicroHeight((u_uv + vec2f(0.0f, u_eps)), u_fw);
var u_amp: f32 = mix(0.0030f, 0.0014f, u_stretch);
var u_grad: vec3f = (vec3f(((u_hx - u_h0) / u_eps), 0.0f, ((u_hz - u_h0) / u_eps)) * u_amp);
u_grad = (u_grad - (u_n * dot(u_grad, u_n)));
return u_safeNorm((u_n - u_grad));
}
fn u_applySubdermalVeinOptics(st__a0: vec3f, st__a1: f32, st__a2: f32, st__a3: f32) -> vec3f {
var u_skinAlbedo: vec3f = st__a0;
var u_latDist: f32 = st__a1;
var u_depth: f32 = st__a2;
var u_radius: f32 = st__a3;
var u_blurW: f32 = ((u_radius * 0.96f) + (u_depth * 1.10f));
var u_core: f32 = exp((-u_sq((u_latDist / max(u_blurW, 0.01f)))));
var u_halo: f32 = (exp((-u_sq((u_latDist / max((u_blurW * 1.85f), 0.015f))))) * 0.34f);
var u_coverage: f32 = u_sat(((u_core * 0.96f) + u_halo));
if ((u_coverage < 0.002f)) {
return u_skinAlbedo;
}
var u_effDepth: f32 = (u_depth + ((0.40f * u_radius) * (1.0f - u_core)));
var u_sigma: vec3f = vec3f(9.5f, 34.0f, 62.0f);
var u_T_over: vec3f = exp((((-2.0f) * u_effDepth) * u_sigma));
var u_bloodReflect: vec3f = vec3f(0.042f, 0.010f, 0.026f);
var u_veinColor: vec3f = mix(u_skinAlbedo, u_bloodReflect, u_T_over);
var u_shallowBoost: f32 = st__smoothstep_f32(0.026f, 0.008f, u_effDepth);
u_veinColor = mix(u_veinColor, (u_veinColor * vec3f(0.90f, 0.62f, 1.18f)), vec3f((0.46f * u_shallowBoost)));
var u_deepBoost: f32 = st__smoothstep_f32(0.018f, 0.048f, u_effDepth);
u_veinColor = mix(u_veinColor, (u_veinColor * vec3f(0.74f, 1.06f, 1.18f)), vec3f((0.42f * u_deepBoost)));
return mix(u_skinAlbedo, u_veinColor, vec3f((u_coverage * 0.95f)));
}
fn u_getLights(st__a0: vec3f, u_lKey: ptr<function, vec3f>, u_keyCol: ptr<function, vec3f>, u_lFill: ptr<function, vec3f>, u_fillCol: ptr<function, vec3f>, u_lRim: ptr<function, vec3f>, u_rimCol: ptr<function, vec3f>) {
var u_p: vec3f = st__a0;
if ((u_uLightMode == 1i)) {
{
(*u_lKey) = u_safeNorm((vec3f((-2.0f), 4.4f, 2.2f) - (0.18f * u_p)));
(*u_keyCol) = vec3f(0.86f);
(*u_lFill) = u_safeNorm((vec3f(2.8f, 2.0f, 1.2f) - (0.15f * u_p)));
(*u_fillCol) = vec3f(0.24f);
(*u_lRim) = u_safeNorm(vec3f(0.4f, 1.8f, (-3.2f)));
(*u_rimCol) = vec3f(0.28f);
}
} else {
if ((u_uLightMode == 2i)) {
{
(*u_lKey) = u_safeNorm((vec3f((-3.6f), 0.88f, 1.15f) - (0.12f * u_p)));
(*u_keyCol) = vec3f(1.68f, 1.50f, 1.30f);
(*u_lFill) = u_safeNorm(vec3f(2.4f, 1.6f, 1.8f));
(*u_fillCol) = vec3f(0.20f, 0.24f, 0.30f);
(*u_lRim) = u_safeNorm(vec3f(1.2f, 1.1f, (-2.8f)));
(*u_rimCol) = vec3f(0.38f, 0.44f, 0.52f);
}
} else {
if ((u_uLightMode == 3i)) {
{
(*u_lKey) = u_safeNorm((vec3f(0.35f, 1.55f, (-3.4f)) - (0.15f * u_p)));
(*u_keyCol) = vec3f(1.88f, 1.54f, 1.26f);
(*u_lFill) = u_safeNorm(vec3f((-2.1f), 2.4f, 2.6f));
(*u_fillCol) = vec3f(0.30f, 0.36f, 0.46f);
(*u_lRim) = u_safeNorm(vec3f(2.8f, 1.4f, (-1.8f)));
(*u_rimCol) = vec3f(0.70f, 0.64f, 0.58f);
}
} else {
{
(*u_lKey) = u_safeNorm((vec3f((-2.2f), 4.0f, 2.0f) - (0.20f * u_p)));
(*u_keyCol) = vec3f(0.94f, 0.88f, 0.82f);
(*u_lFill) = u_safeNorm((vec3f(2.7f, 2.0f, 0.9f) - (0.15f * u_p)));
(*u_fillCol) = vec3f(0.24f, 0.28f, 0.35f);
(*u_lRim) = u_safeNorm(vec3f(0.9f, 1.7f, (-3.0f)));
(*u_rimCol) = vec3f(0.40f, 0.44f, 0.50f);
}
}
}
}
}
fn u_shadeSpecimen(st__a0: vec3f, st__a1: vec3f, st__a2: vec3f, st__a3: f32, st__a4: f32, st__a5: f32) -> vec3f {
var u_p: vec3f = st__a0;
var u_n: vec3f = st__a1;
var u_rd: vec3f = st__a2;
var u_matId: f32 = st__a3;
var u_rayT: f32 = st__a4;
var u_focal: f32 = st__a5;
var u_eng: f32 = u_engorgement();
var u_v: vec3f = (-u_rd);
var u_lKey: vec3f;
var u_keyCol: vec3f;
var u_lFill: vec3f;
var u_fillCol: vec3f;
var u_lRim: vec3f;
var u_rimCol: vec3f;
var st__t6: vec3f = u_lKey;
var st__t7: vec3f = u_keyCol;
var st__t8: vec3f = u_lFill;
var st__t9: vec3f = u_fillCol;
var st__t10: vec3f = u_lRim;
var st__t11: vec3f = u_rimCol;
u_getLights(u_p, &st__t6, &st__t7, &st__t8, &st__t9, &st__t10, &st__t11);
u_lKey = st__t6;
u_keyCol = st__t7;
u_lFill = st__t8;
u_fillCol = st__t9;
u_lRim = st__t10;
u_rimCol = st__t11;
var u_shKey: f32 = u_calcSoftShadow((u_p + (u_n * 0.004f)), u_lKey, 2.5f);
var u_ao: f32 = u_calcAO(u_p, u_n);
var u_albedo: vec3f = vec3f(0.55f);
var u_rough1: f32 = 0.42f;
var u_rough2: f32 = 0.17f;
var u_f0: f32 = 0.028f;
var u_sssAmt: f32 = 0.48f;
var u_sssTint: vec3f = vec3f(1.0f, 0.34f, 0.20f);
var u_Ns: vec3f = u_n;
if ((u_matId == u_MAT_SKIN)) {
{
var u_vs: t_VeinSample = u_sampleVenousTree(u_p, u_eng);
var u_stretch: f32 = ((exp((-u_sq((u_vs.u_latDist / max((u_vs.u_radius * 1.9f), 0.015f))))) * exp(((-u_vs.u_depth) / 0.030f))) * (0.4f + (0.6f * u_eng)));
u_Ns = u_perturbSkinNormal(u_p, u_n, u_stretch, u_rayT, u_focal);
var u_mottle1: f32 = u_fbm2((((u_p).xz * 4.2f) + vec2f(3.1f, (-1.7f))));
var u_mottle2: f32 = u_fbm2((((u_p).xz * 14.0f) - vec2f(5.4f, 2.8f)));
var u_baseSkin: vec3f = mix(vec3f(0.42f, 0.27f, 0.22f), vec3f(0.55f, 0.37f, 0.30f), vec3f(u_mottle1));
u_baseSkin = (u_baseSkin * mix(0.94f, 1.05f, u_mottle2));
var u_edgeWarm: f32 = st__smoothstep_f32(0.18f, 0.48f, abs((u_p).z));
u_baseSkin = mix(u_baseSkin, (u_baseSkin * vec3f(1.05f, 0.88f, 0.85f)), vec3f((0.34f * u_edgeWarm)));
var u_skinWithVeins: vec3f = u_baseSkin;
if ((u_vs.u_deepLat < 0.22f)) {
{
u_skinWithVeins = u_applySubdermalVeinOptics(u_skinWithVeins, u_vs.u_deepLat, u_vs.u_deepDepth, u_vs.u_deepRad);
}
}
u_skinWithVeins = u_applySubdermalVeinOptics(u_skinWithVeins, u_vs.u_latDist, u_vs.u_depth, u_vs.u_radius);
var u_uvF: vec2f = (u_p).xz;
var u_fw: f32 = max(min(length(fwidth(u_uvF)), 0.08f), (u_rayT / max((u_focal * min(((u_iResolution).xy).x, ((u_iResolution).xy).y)), 1.0f)));
var u_mh: f32 = u_skinMicroHeight(u_uvF, u_fw);
u_skinWithVeins = (u_skinWithVeins * (1.0f + (0.13f * u_mh)));
u_albedo = u_skinWithVeins;
u_rough1 = mix(0.46f, 0.34f, u_stretch);
u_rough2 = mix(0.20f, 0.13f, u_stretch);
u_f0 = 0.028f;
u_sssAmt = 0.56f;
}
} else {
if ((u_matId == u_MAT_CUT_TISSUE)) {
{
var u_topY: f32 = u_volarTopY((u_p).x, (u_p).z);
var u_subDepth: f32 = max((u_topY - (u_p).y), 0.0f);
var u_epiMask: f32 = (1.0f - st__smoothstep_f32(0.010f, 0.022f, u_subDepth));
var u_dermMask: f32 = (st__smoothstep_f32(0.012f, 0.026f, u_subDepth) * (1.0f - st__smoothstep_f32(0.062f, 0.088f, u_subDepth)));
var u_fatMask: f32 = st__smoothstep_f32(0.060f, 0.088f, u_subDepth);
var u_fatVor: vec2f = u_voronoi2((((u_p).xy * 34.0f) + ((u_p).z * 28.0f)));
var u_lobule: f32 = st__smoothstep_f32(0.02f, 0.22f, ((u_fatVor).y - (u_fatVor).x));
var u_fatCol: vec3f = mix(vec3f(0.62f, 0.36f, 0.22f), vec3f(0.84f, 0.66f, 0.34f), vec3f(u_lobule));
var u_dermCol: vec3f = mix(vec3f(0.76f, 0.50f, 0.45f), vec3f(0.84f, 0.62f, 0.55f), vec3f(u_fbm2((((u_p).xy * 18.0f) + ((u_p).z * 12.0f)))));
var u_epiCol: vec3f = vec3f(0.74f, 0.56f, 0.48f);
u_albedo = (((u_epiCol * u_epiMask) + (u_dermCol * u_dermMask)) + (u_fatCol * u_fatMask));
u_rough1 = 0.28f;
u_rough2 = 0.11f;
u_f0 = 0.036f;
u_sssAmt = 0.42f;
u_sssTint = vec3f(1.0f, 0.28f, 0.16f);
}
} else {
if ((u_matId == u_MAT_VEIN_WALL)) {
{
var u_grain: f32 = u_fbm2((((u_p).xz * 42.0f) + ((u_p).y * 30.0f)));
u_albedo = mix(vec3f(0.32f, 0.20f, 0.26f), vec3f(0.46f, 0.32f, 0.36f), vec3f(u_grain));
u_rough1 = 0.24f;
u_rough2 = 0.10f;
u_f0 = 0.04f;
u_sssAmt = 0.35f;
u_sssTint = vec3f(0.85f, 0.18f, 0.24f);
}
} else {
{
u_albedo = vec3f(0.085f, 0.014f, 0.024f);
u_rough1 = 0.16f;
u_rough2 = 0.07f;
u_f0 = 0.045f;
u_sssAmt = 0.15f;
u_sssTint = vec3f(0.75f, 0.08f, 0.10f);
}
}
}
}
if ((u_uLightMode == 1i)) {
{
var u_lum: f32 = dot(u_albedo, vec3f(0.299f, 0.587f, 0.114f));
u_albedo = vec3f(mix(0.30f, 0.42f, u_sat((u_lum * 1.4f))));
u_sssTint = vec3f(0.85f);
u_sssAmt = (u_sssAmt * 0.22f);
}
}
var u_ndlKey: f32 = dot(u_Ns, u_lKey);
var u_ndlFill: f32 = max(dot(u_Ns, u_lFill), 0.0f);
var u_ndlRim: f32 = max(dot(u_Ns, u_lRim), 0.0f);
var u_diffKey: f32 = max(u_ndlKey, 0.0f);
var u_wrapKey: f32 = u_sat(((u_ndlKey + 0.48f) / 1.48f));
var u_sssTerm: vec3f = (((u_sssAmt * u_sssTint) * u_keyCol) * ((0.20f * u_sq(u_wrapKey)) * (0.35f + (0.65f * u_shKey))));
var u_backDot: f32 = u_sat(dot((-u_lKey), u_v));
var u_fresnelRim: f32 = u_safePow((1.0f - u_sat(dot(u_Ns, u_v))), 3.2f);
var u_backBoost: f32 = select(0.22f, 1.15f, (u_uLightMode == 3i));
var u_thinness: f32 = u_sat((1.0f - (max(u_mapDist((u_p - (u_lKey * 0.16f))), (-0.22f)) * (-4.2f))));
var u_backSSS: vec3f = ((((((u_sssAmt * u_sssTint) * u_keyCol) * u_backBoost) * (0.25f + (0.75f * u_backDot))) * (0.35f + (0.65f * u_fresnelRim))) * (0.45f + (0.55f * u_thinness)));
var u_diff: vec3f = (u_albedo * ((((u_keyCol * (u_diffKey * u_shKey)) + (u_fillCol * (0.45f + (0.55f * u_ndlFill)))) + (u_rimCol * (0.42f * u_ndlRim))) + (vec3f(0.08f, 0.088f, 0.10f) * (0.55f + (0.45f * (u_Ns).y)))));
var u_cosI: f32 = u_sat(dot(u_Ns, u_v));
var u_F: f32 = (u_f0 + ((1.0f - u_f0) * u_safePow((1.0f - u_cosI), 5.0f)));
var u_refl: vec3f = reflect(u_rd, u_Ns);
var u_envBroad: vec3f = u_studioEnv(u_refl, u_p, u_rough1);
var u_envSharp: vec3f = u_studioEnv(u_refl, u_p, u_rough2);
var u_specKey: f32 = ((0.55f * u_ggxSpec(u_Ns, u_v, u_lKey, u_rough1)) + (0.45f * u_ggxSpec(u_Ns, u_v, u_lKey, u_rough2)));
var u_specRim: f32 = (0.50f * u_ggxSpec(u_Ns, u_v, u_lRim, u_rough2));
var u_specDirect: vec3f = ((((u_keyCol * u_specKey) * u_shKey) + (u_rimCol * u_specRim)) * (0.25f + (0.75f * u_F)));
var u_specEnv: vec3f = ((u_F * ((0.55f * u_envBroad) + (0.45f * u_envSharp))) * (0.55f + (0.45f * u_shKey)));
var u_col: vec3f = (((u_ao * ((u_diff + u_sssTerm) + u_backSSS)) + u_specDirect) + (u_specEnv * u_ao));
if ((u_uLightMode == 1i)) {
{
var u_g: f32 = dot(u_col, vec3f(0.299f, 0.587f, 0.114f));
u_col = vec3f(u_g);
}
}
return max(u_col, vec3f(0.0f));
}
fn u_shadeBench(st__a0: vec3f, st__a1: vec3f) -> vec3f {
var u_p: vec3f = st__a0;
var u_rd: vec3f = st__a1;
var u_lKey: vec3f;
var u_keyCol: vec3f;
var u_lFill: vec3f;
var u_fillCol: vec3f;
var u_lRim: vec3f;
var u_rimCol: vec3f;
var st__t12: vec3f = u_lKey;
var st__t13: vec3f = u_keyCol;
var st__t14: vec3f = u_lFill;
var st__t15: vec3f = u_fillCol;
var st__t16: vec3f = u_lRim;
var st__t17: vec3f = u_rimCol;
u_getLights(u_p, &st__t12, &st__t13, &st__t14, &st__t15, &st__t16, &st__t17);
u_lKey = st__t12;
u_keyCol = st__t13;
u_lFill = st__t14;
u_fillCol = st__t15;
u_lRim = st__t16;
u_rimCol = st__t17;
var u_grain: f32 = (u_hash31((u_p * 210.0f)) - 0.5f);
var u_base: vec3f = select(vec3f(0.19f, 0.20f, 0.22f), vec3f(0.24f), (u_uLightMode == 1i));
u_base = (u_base * (1.0f + (0.025f * u_grain)));
var u_sh: f32 = u_benchContactShadow(u_p, u_lKey);
var u_pool: f32 = (0.42f + (0.66f * exp(((-0.16f) * dot(((u_p).xz - vec2f((-0.25f), 0.15f)), ((u_p).xz - vec2f((-0.25f), 0.15f)))))));
var u_ndl: f32 = max((u_lKey).y, 0.08f);
var u_diff: vec3f = ((u_base * ((((u_keyCol * u_ndl) * (0.28f + (0.72f * u_sh))) + (u_fillCol * 0.35f)) + vec3f(0.12f))) * u_pool);
var u_refl: vec3f = reflect(u_rd, vec3f(0.0f, 1.0f, 0.0f));
var u_F: f32 = (0.022f + (0.978f * u_safePow((1.0f - u_sat((-(u_rd).y))), 5.0f)));
var u_env: vec3f = (((u_studioEnv(u_refl, u_p, 0.68f) * u_F) * 0.32f) * u_sh);
var u_col: vec3f = (u_diff + u_env);
var u_fog: f32 = st__smoothstep_f32(3.2f, 11.5f, length((u_p).xz));
var u_bg: vec3f = select(vec3f(0.085f, 0.092f, 0.105f), vec3f(0.11f), (u_uLightMode == 1i));
u_col = mix(u_col, u_bg, vec3f(u_fog));
if ((u_uLightMode == 1i)) {
{
u_col = vec3f(dot(u_col, vec3f(0.299f, 0.587f, 0.114f)));
}
}
return max(u_col, vec3f(0.0f));
}
fn u_getCamera(u_eye: ptr<function, vec3f>, u_target: ptr<function, vec3f>, u_focal: ptr<function, f32>) {
var u_drift: f32 = select(0.0f, (0.04f * sin((u_iTime * 0.45f))), (u_iTime > 0.0f));
if ((u_uCamMode == 1i)) {
{
(*u_eye) = vec3f((0.22f + (u_drift * 0.35f)), 1.08f, 0.86f);
(*u_target) = vec3f(0.14f, 0.27f, 0.03f);
(*u_focal) = 4.45f;
}
} else {
{
(*u_eye) = vec3f(((-0.34f) + u_drift), 2.02f, 2.18f);
(*u_target) = vec3f(0.02f, 0.19f, 0.02f);
(*u_focal) = 3.05f;
}
}
}
fn u_renderSample(st__a0: vec2f) -> vec3f {
var u_offset: vec2f = st__a0;
var u_eye: vec3f;
var u_target: vec3f;
var u_focal: f32;
var st__t18: vec3f = u_eye;
var st__t19: vec3f = u_target;
var st__t20: f32 = u_focal;
u_getCamera(&st__t18, &st__t19, &st__t20);
u_eye = st__t18;
u_target = st__t19;
u_focal = st__t20;
var u_fwd: vec3f = u_safeNorm((u_target - u_eye));
var u_right: vec3f = u_safeNorm(cross(u_fwd, vec3f(0.0f, 1.0f, 0.0f)));
var u_up: vec3f = cross(u_right, u_fwd);
var u_res: vec2f = max((u_iResolution).xy, vec2f(1.0f));
var u_uv: vec2f = (((2.0f * ((st__fragCoord).xy + u_offset)) - u_res) / max(1.0f, min((u_res).y, ((u_res).x * 0.75f))));
var u_rd: vec3f = u_safeNorm((((u_focal * u_fwd) + ((u_uv).x * u_right)) + ((u_uv).y * u_up)));
var u_benchT: f32 = select(u_FAR, min(u_FAR, ((-(u_eye).y) / (u_rd).y)), ((u_rd).y < (-0.001f)));
var u_hitT: f32 = u_traceSpecimen(u_eye, u_rd, u_benchT);
if ((u_hitT > 0.0f)) {
{
var u_p: vec3f = (u_eye + (u_rd * u_hitT));
var u_n: vec3f = u_calcNormal(u_p);
var u_matId: f32 = u_classifyMat(u_p);
return u_shadeSpecimen(u_p, u_n, u_rd, u_matId, u_hitT, u_focal);
}
}
if ((u_benchT < u_FAR)) {
{
var u_p: vec3f = (u_eye + (u_rd * u_benchT));
return u_shadeBench(u_p, u_rd);
}
}
var u_bg: vec3f = select(vec3f(0.085f, 0.092f, 0.105f), vec3f(0.11f), (u_uLightMode == 1i));
return u_bg;
}
fn u_acesToneMap(st__a0: vec3f) -> vec3f {
var u_x: vec3f = st__a0;
u_x = max(u_x, vec3f(0.0f));
const u_a: f32 = 2.51f;
const u_b: f32 = 0.03f;
const u_c: f32 = 2.43f;
const u_d: f32 = 0.59f;
const u_e: f32 = 0.14f;
return min(max(vec3f((((u_x).x * ((u_a * (u_x).x) + u_b)) / max((((u_x).x * ((u_c * (u_x).x) + u_d)) + u_e), 1e-5f)), (((u_x).y * ((u_a * (u_x).y) + u_b)) / max((((u_x).y * ((u_c * (u_x).y) + u_d)) + u_e), 1e-5f)), (((u_x).z * ((u_a * (u_x).z) + u_b)) / max((((u_x).z * ((u_c * (u_x).z) + u_d)) + u_e), 1e-5f))), vec3f(0.0f)), vec3f(1.0f));
}
fn u_main() {
var u_c0: vec3f = u_renderSample(vec2f((-0.24f), 0.18f));
var u_c1: vec3f = u_renderSample(vec2f(0.24f, (-0.18f)));
var u_lin: vec3f = (0.5f * (u_c0 + u_c1));
var u_q: vec2f = (((st__fragCoord).xy / max((u_iResolution).xy, vec2f(1.0f))) - 0.5f);
u_lin = (u_lin * (1.0f - (0.18f * dot(u_q, u_q))));
var u_mapped: vec3f = u_acesToneMap((u_lin * 0.90f));
var u_srgb: vec3f = pow(max(u_mapped, vec3f(0.0f)), vec3f((1.0f / 2.2f)));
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
