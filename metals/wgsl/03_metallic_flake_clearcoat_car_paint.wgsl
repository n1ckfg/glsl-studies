// Ported from metals/lib/03_metallic_flake_clearcoat_car_paint.glsl with glsl-to-wgsl (naga-backed)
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
const u_INV_PI: f32 = 0.31830988618f;
const u_MAX_DIST: f32 = 24.0f;
struct t_FlakeSample {
  u_normal: vec3f,
  u_mask: f32,
  u_reflVar: f32,
  u_aaFade: f32,
}
struct st__Out {
  @location(0) u_fragColor: vec4f,
}
fn st__smoothstep_f32(a: f32, b: f32, x: f32) -> f32 { let up = select(x >= a, x <= a, (bitcast<u32>(b) & ~bitcast<u32>(a) & u32(0x80000000u)) != u32(0u)); let t = select(clamp((x - a) / (b - a), f32(0.0f), f32(1.0f)), select(f32(0.0f), f32(1.0f), up), a == b); return t * t * (3.0f - 2.0f * t); }
fn st__rt_f32(x: f32) -> f32 { return x; }
fn u_rot2(st__a0: f32) -> mat2x2f {
var u_a: f32 = st__a0;
var u_c: f32 = cos(u_a);
var u_s: f32 = sin(u_a);
return mat2x2f(u_c, (-u_s), u_s, u_c);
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
fn u_sdEllipsoid(st__a0: vec3f, st__a1: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_r: vec3f = st__a1;
var u_k0: f32 = length((u_p / u_r));
var u_k1: f32 = length((u_p / (u_r * u_r)));
return ((u_k0 * (u_k0 - 1.0f)) / max(u_k1, 1e-5f));
}
fn u_hash33(st__a0: vec3f) -> vec3f {
var u_p: vec3f = st__a0;
u_p = vec3f(dot(u_p, vec3f(127.1f, 311.7f, 74.7f)), dot(u_p, vec3f(269.5f, 183.3f, 246.1f)), dot(u_p, vec3f(113.5f, 271.9f, 124.6f)));
return fract((sin(u_p) * 43758.5453123f));
}
fn u_hash12(st__a0: vec2f) -> f32 {
var u_p: vec2f = st__a0;
var u_p3: vec3f = fract(((u_p).xyx * 0.1031f));
u_p3 = (u_p3 + dot(u_p3, ((u_p3).yzx + 33.33f)));
return fract((((u_p3).x + (u_p3).y) * (u_p3).z));
}
fn u_valueNoise3D(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_i: vec3f = floor(u_p);
var u_f: vec3f = fract(u_p);
var u_u: vec3f = ((u_f * u_f) * (3.0f - (2.0f * u_f)));
var u_n000: f32 = fract((sin(dot((u_i + vec3f(f32(0i), f32(0i), f32(0i))), vec3f(127.1f, 311.7f, 74.7f))) * 43758.5453f));
var u_n100: f32 = fract((sin(dot((u_i + vec3f(f32(1i), f32(0i), f32(0i))), vec3f(127.1f, 311.7f, 74.7f))) * 43758.5453f));
var u_n010: f32 = fract((sin(dot((u_i + vec3f(f32(0i), f32(1i), f32(0i))), vec3f(127.1f, 311.7f, 74.7f))) * 43758.5453f));
var u_n110: f32 = fract((sin(dot((u_i + vec3f(f32(1i), f32(1i), f32(0i))), vec3f(127.1f, 311.7f, 74.7f))) * 43758.5453f));
var u_n001: f32 = fract((sin(dot((u_i + vec3f(f32(0i), f32(0i), f32(1i))), vec3f(127.1f, 311.7f, 74.7f))) * 43758.5453f));
var u_n101: f32 = fract((sin(dot((u_i + vec3f(f32(1i), f32(0i), f32(1i))), vec3f(127.1f, 311.7f, 74.7f))) * 43758.5453f));
var u_n011: f32 = fract((sin(dot((u_i + vec3f(f32(0i), f32(1i), f32(1i))), vec3f(127.1f, 311.7f, 74.7f))) * 43758.5453f));
var u_n111: f32 = fract((sin(dot((u_i + vec3f(f32(1i), f32(1i), f32(1i))), vec3f(127.1f, 311.7f, 74.7f))) * 43758.5453f));
var u_nx00: f32 = mix(u_n000, u_n100, (u_u).x);
var u_nx10: f32 = mix(u_n010, u_n110, (u_u).x);
var u_nx01: f32 = mix(u_n001, u_n101, (u_u).x);
var u_nx11: f32 = mix(u_n011, u_n111, (u_u).x);
var u_nxy0: f32 = mix(u_nx00, u_nx10, (u_u).y);
var u_nxy1: f32 = mix(u_nx01, u_nx11, (u_u).y);
return mix(u_nxy0, u_nxy1, (u_u).z);
}
fn u_toHeroLocal(st__a0: vec3f) -> vec3f {
var u_p: vec3f = st__a0;
var u_q: vec3f = u_p;
let st__t0: vec2f = (u_rot2((-0.32f)) * (u_q).xz);
u_q.x = st__t0.x;
u_q.z = st__t0.y;
return u_q;
}
fn u_mapHero(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_q: vec3f = u_toHeroLocal(u_p);
var u_bound: f32 = (length((u_q - vec3f(0.0f, 0.34f, 0.0f))) - 1.85f);
if ((u_bound > 0.35f)) {
return u_bound;
}
var u_qs: vec3f = vec3f((u_q).x, (u_q).y, abs((u_q).z));
var u_pBody: vec3f = (u_q - vec3f(0.02f, 0.14f, 0.0f));
u_pBody.y = (u_pBody.y - (0.06f * cos(min(max(((u_q).x * 1.05f), (-u_PI)), u_PI))));
var u_widthScale: f32 = ((1.0f - (0.14f * st__smoothstep_f32((-0.2f), 1.35f, (u_q).x))) + (0.08f * st__smoothstep_f32((-0.2f), (-1.25f), (u_q).x)));
u_pBody.z = (u_pBody.z / u_widthScale);
var u_dBody: f32 = u_sdEllipsoid(u_pBody, vec3f(1.42f, 0.40f, 0.68f));
var u_pCanopy: vec3f = (u_q - vec3f((-0.18f), 0.44f, 0.0f));
u_pCanopy.y = (u_pCanopy.y + (0.05f * (u_q).x));
var u_dCanopy: f32 = u_sdEllipsoid(u_pCanopy, vec3f(0.86f, 0.36f, 0.44f));
var u_pHood: vec3f = (u_q - vec3f(0.46f, 0.28f, 0.0f));
u_pHood.y = (u_pHood.y + (0.14f * ((u_q).x - 0.46f)));
var u_dHood: f32 = u_sdEllipsoid(u_pHood, vec3f(0.76f, 0.24f, 0.42f));
var u_pFrontFender: vec3f = (u_qs - vec3f(0.62f, 0.25f, 0.44f));
let st__t1: vec2f = (u_rot2((-0.14f)) * (u_pFrontFender).xy);
u_pFrontFender.x = st__t1.x;
u_pFrontFender.y = st__t1.y;
var u_dFrontFender: f32 = u_sdEllipsoid(u_pFrontFender, vec3f(0.56f, 0.25f, 0.27f));
var u_pRearFender: vec3f = (u_qs - vec3f((-0.62f), 0.30f, 0.47f));
let st__t2: vec2f = (u_rot2(0.10f) * (u_pRearFender).xy);
u_pRearFender.x = st__t2.x;
u_pRearFender.y = st__t2.y;
var u_dRearFender: f32 = u_sdEllipsoid(u_pRearFender, vec3f(0.62f, 0.29f, 0.31f));
var u_d: f32 = u_smin(u_dBody, u_dCanopy, 0.24f);
u_d = u_smin(u_d, u_dHood, 0.20f);
u_d = u_smin(u_d, u_dFrontFender, 0.18f);
u_d = u_smin(u_d, u_dRearFender, 0.20f);
var u_pWaist: vec3f = (u_qs - vec3f((-0.02f), 0.23f, 0.86f));
var u_dWaistCut: f32 = u_sdEllipsoid(u_pWaist, vec3f(0.56f, 0.24f, 0.28f));
u_d = u_smax(u_d, (-u_dWaistCut), 0.12f);
var u_hoodMask: f32 = ((st__smoothstep_f32(0.05f, 0.55f, (u_q).x) * st__smoothstep_f32(1.32f, 0.78f, (u_q).x)) * st__smoothstep_f32(0.15f, 0.38f, (u_q).y));
var u_creaseZ: f32 = abs(((u_qs).z - 0.24f));
var u_hoodCrease: f32 = ((exp((((-u_creaseZ) * u_creaseZ) * 140.0f)) * u_hoodMask) * 0.010f);
u_d = (u_d - u_hoodCrease);
var u_dBottom: f32 = (-(u_q).y);
u_d = u_smax(u_d, u_dBottom, 0.022f);
return (u_d * 0.78f);
}
fn u_mapScene(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_dHero: f32 = u_mapHero(u_p);
var u_dBench: f32 = (u_p).y;
return min(u_dHero, u_dBench);
}
fn u_calcNormal(st__a0: vec3f) -> vec3f {
var u_p: vec3f = st__a0;
const u_h: f32 = 0.0005f;
const u_k: vec2f = vec2f(1.0f, (-1.0f));
return normalize((((((u_k).xyy * u_mapScene((u_p + ((u_k).xyy * st__rt_f32(u_h))))) + ((u_k).yyx * u_mapScene((u_p + ((u_k).yyx * st__rt_f32(u_h)))))) + ((u_k).yxy * u_mapScene((u_p + ((u_k).yxy * st__rt_f32(u_h)))))) + ((u_k).xxx * u_mapScene((u_p + ((u_k).xxx * st__rt_f32(u_h)))))));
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
if ((u_h < 0.0004f)) {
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
var u_h: f32 = (0.018f + (0.085f * f32(u_i)));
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
return min(max((1.0f - (2.3f * u_occ)), 0.12f), 1.0f);
}
fn u_softboxRect(st__a0: vec2f, st__a1: vec2f, st__a2: f32) -> f32 {
var u_uv: vec2f = st__a0;
var u_halfSize: vec2f = st__a1;
var u_edge: f32 = st__a2;
var u_d: vec2f = (abs(u_uv) - u_halfSize);
var u_dist: f32 = (length(max(u_d, vec2f(0.0f))) + min(max((u_d).x, (u_d).y), 0.0f));
return (1.0f - st__smoothstep_f32((-u_edge), u_edge, u_dist));
}
fn u_evalStudioEnv(st__a0: vec3f, st__a1: f32) -> vec3f {
var u_rd: vec3f = st__a0;
var u_rough: f32 = st__a1;
var u_d: vec3f = normalize(u_rd);
var u_blur: f32 = mix(0.018f, 0.42f, min(max(u_rough, 0.0f), 1.0f));
var u_up: f32 = min(max((u_d).y, 0.0f), 1.0f);
var u_down: f32 = min(max((-(u_d).y), 0.0f), 1.0f);
var u_col: vec3f = mix(vec3f(0.055f, 0.062f, 0.075f), vec3f(0.028f, 0.032f, 0.040f), vec3f(pow(u_up, 0.65f)));
u_col = mix(u_col, vec3f(0.022f, 0.024f, 0.028f), vec3f(pow(u_down, 0.5f)));
var u_horizonGlow: f32 = exp(((-abs((u_d).y)) * mix(16.0f, 4.5f, u_rough)));
u_col = (u_col + (vec3f(0.09f, 0.10f, 0.12f) * u_horizonGlow));
var u_tintMain: vec3f = vec3f(0.96f, 0.98f, 1.03f);
var u_tintSide: vec3f = vec3f(1.04f, 0.98f, 0.92f);
var u_tintRim: vec3f = vec3f(0.86f, 0.93f, 1.06f);
var u_mainGain: f32 = 1.0f;
var u_sideGain: f32 = 1.0f;
var u_rimGain: f32 = 1.0f;
var u_backGain: f32 = 0.0f;
if ((u_uLightMode == 1i)) {
{
u_col = vec3f(dot(u_col, vec3f(0.299f, 0.587f, 0.114f)));
u_tintMain = vec3f(1.0f);
u_tintSide = vec3f(1.0f);
u_tintRim = vec3f(1.0f);
}
} else {
if ((u_uLightMode == 2i)) {
{
u_mainGain = 0.35f;
u_sideGain = 1.65f;
u_rimGain = 1.35f;
u_tintSide = vec3f(1.05f, 0.96f, 0.88f);
}
} else {
if ((u_uLightMode == 3i)) {
{
u_mainGain = 0.25f;
u_sideGain = 0.42f;
u_rimGain = 1.25f;
u_backGain = 1.45f;
}
}
}
}
var u_az: f32 = atan2((u_d).z, (u_d).x);
var u_el: f32 = asin(min(max((u_d).y, (-1.0f)), 1.0f));
if (((u_d).y > 0.05f)) {
{
var u_topUV: vec2f = ((u_d).xz / max((u_d).y, 0.18f));
u_topUV = (u_rot2(0.32f) * u_topUV);
var u_sbMain: f32 = u_softboxRect((u_topUV - vec2f(0.0f, 0.08f)), vec2f(1.20f, 0.30f), (u_blur * 1.6f));
var u_innerGrad: f32 = (0.78f + (0.22f * exp((-dot((u_topUV * vec2f(0.6f, 1.6f)), (u_topUV * vec2f(0.6f, 1.6f)))))));
u_col = (u_col + ((u_tintMain * (((u_sbMain * u_innerGrad) * 2.25f) * u_mainGain)) * st__smoothstep_f32(0.05f, 0.25f, (u_d).y)));
var u_sbRib: f32 = u_softboxRect(vec2f((u_topUV).x, (abs(((u_topUV).y - 0.08f)) - 0.68f)), vec2f(1.08f, 0.065f), (u_blur * 1.2f));
u_col = (u_col + ((u_tintMain * ((u_sbRib * 0.95f) * u_mainGain)) * st__smoothstep_f32(0.08f, 0.25f, (u_d).y)));
}
}
var u_sideAz: f32 = (u_az - 0.65f);
u_sideAz = atan2(sin(u_sideAz), cos(u_sideAz));
var u_sideEl: f32 = select(0.30f, 0.16f, (u_uLightMode == 2i));
var u_sbSide: f32 = u_softboxRect(vec2f(u_sideAz, (u_el - u_sideEl)), vec2f(0.86f, 0.070f), (u_blur * 0.9f));
u_col = (u_col + (u_tintSide * ((u_sbSide * 2.05f) * u_sideGain)));
var u_rimAz: f32 = (u_az + 2.35f);
u_rimAz = atan2(sin(u_rimAz), cos(u_rimAz));
var u_sbRim: f32 = u_softboxRect(vec2f(u_rimAz, (u_el - 0.36f)), vec2f(0.74f, 0.090f), (u_blur * 1.0f));
u_col = (u_col + (u_tintRim * ((u_sbRim * 1.55f) * u_rimGain)));
if ((u_backGain > 0.01f)) {
{
var u_backAz: f32 = (u_az + 2.15f);
u_backAz = atan2(sin(u_backAz), cos(u_backAz));
var u_sbBack: f32 = u_softboxRect(vec2f(u_backAz, (u_el - 0.14f)), vec2f(0.76f, 0.34f), (u_blur * 1.4f));
u_col = (u_col + (vec3f(0.95f, 0.97f, 1.02f) * (u_sbBack * u_backGain)));
}
}
var u_negFlag1: f32 = u_softboxRect(vec2f(u_sideAz, (u_el - (u_sideEl - 0.19f))), vec2f(1.05f, 0.085f), (u_blur * 0.7f));
var u_negFlag2: f32 = u_softboxRect(vec2f((u_az - 2.1f), (u_el - 0.22f)), vec2f(0.55f, 0.22f), (u_blur * 0.8f));
var u_negMask: f32 = min(max((u_negFlag1 + (u_negFlag2 * 0.8f)), 0.0f), 1.0f);
u_col = (u_col * mix(1.0f, 0.14f, (u_negMask * (1.0f - (u_rough * 0.65f)))));
if ((u_uLightMode == 1i)) {
{
u_col = vec3f(dot(u_col, vec3f(0.299f, 0.587f, 0.114f)));
}
}
return u_col;
}
fn u_D_GGX(st__a0: f32, st__a1: f32) -> f32 {
var u_NdotH: f32 = st__a0;
var u_alpha: f32 = st__a1;
var u_a2: f32 = (u_alpha * u_alpha);
var u_d: f32 = (((u_NdotH * u_NdotH) * (u_a2 - 1.0f)) + 1.0f);
return (u_a2 / (((u_PI * u_d) * u_d) + 1e-6f));
}
fn u_G_Smith(st__a0: f32, st__a1: f32, st__a2: f32) -> f32 {
var u_NdotV: f32 = st__a0;
var u_NdotL: f32 = st__a1;
var u_rough: f32 = st__a2;
var u_k: f32 = (u_rough + 1.0f);
u_k = ((u_k * u_k) * 0.125f);
var u_gv: f32 = (u_NdotV / (((u_NdotV * (1.0f - u_k)) + u_k) + 1e-5f));
var u_gl: f32 = (u_NdotL / (((u_NdotL * (1.0f - u_k)) + u_k) + 1e-5f));
return (u_gv * u_gl);
}
fn u_fresnelSchlick(st__a0: f32, st__a1: vec3f) -> vec3f {
var u_cosTheta: f32 = st__a0;
var u_F0: vec3f = st__a1;
return (u_F0 + ((1.0f - u_F0) * pow(min(max((1.0f - u_cosTheta), 0.0f), 1.0f), 5.0f)));
}
fn u_fresnelSchlickScalar(st__a0: f32, st__a1: f32) -> f32 {
var u_cosTheta: f32 = st__a0;
var u_F0: f32 = st__a1;
return (u_F0 + ((1.0f - u_F0) * pow(min(max((1.0f - u_cosTheta), 0.0f), 1.0f), 5.0f)));
}
fn u_buildBasis(st__a0: vec3f, u_T: ptr<function, vec3f>, u_B: ptr<function, vec3f>) {
var u_N: vec3f = st__a0;
var u_up: vec3f = select(vec3f(1.0f, 0.0f, 0.0f), vec3f(0.0f, 1.0f, 0.0f), (abs((u_N).y) < 0.99f));
(*u_T) = normalize(cross(u_up, u_N));
(*u_B) = cross(u_N, (*u_T));
}
fn u_sampleFlakeLayer(st__a0: vec3f, st__a1: vec3f, st__a2: vec3f, st__a3: vec3f, st__a4: f32, st__a5: f32) -> t_FlakeSample {
var u_posObj: vec3f = st__a0;
var u_N: vec3f = st__a1;
var u_T: vec3f = st__a2;
var u_B: vec3f = st__a3;
var u_scale: f32 = st__a4;
var u_tiltSpread: f32 = st__a5;
var u_q: vec3f = (u_posObj * u_scale);
var u_fw: f32 = length(fwidth(u_q));
var u_iCell: vec3f = floor(u_q);
var u_fCell: vec3f = fract(u_q);
var u_d1: f32 = 8.0f;
var u_d2: f32 = 8.0f;
var u_bestHash: vec3f = vec3f(0.5f);
{
var u_z: i32 = (-1i);
loop {
if (!((u_z <= 1i))) { break; }
{
{
{
var u_y: i32 = (-1i);
loop {
if (!((u_y <= 1i))) { break; }
{
{
{
var u_x: i32 = (-1i);
loop {
if (!((u_x <= 1i))) { break; }
{
{
var u_neighbor: vec3f = vec3f(f32(u_x), f32(u_y), f32(u_z));
var u_h: vec3f = u_hash33((u_iCell + u_neighbor));
var u_diff: vec3f = (((u_neighbor + 0.14f) + (0.72f * u_h)) - u_fCell);
var u_dist: f32 = dot(u_diff, u_diff);
if ((u_dist < u_d1)) {
{
u_d2 = u_d1;
u_d1 = u_dist;
u_bestHash = u_h;
}
} else {
if ((u_dist < u_d2)) {
{
u_d2 = u_dist;
}
}
}
}
}
continuing {
u_x = (u_x + 1i);
}
}
}
}
}
continuing {
u_y = (u_y + 1i);
}
}
}
}
}
continuing {
u_z = (u_z + 1i);
}
}
}
var u_edgeDist: f32 = (sqrt(u_d2) - sqrt(u_d1));
var u_aaWidth: f32 = max(0.06f, (u_fw * 0.35f));
var u_facetMask: f32 = st__smoothstep_f32(0.02f, (0.02f + u_aaWidth), u_edgeDist);
var u_tilt: vec2f = ((((u_bestHash).xy * 2.0f) - 1.0f) * u_tiltSpread);
var u_nFlake: vec3f = normalize(((u_N + (u_T * (u_tilt).x)) + (u_B * (u_tilt).y)));
var u_aaFade: f32 = (1.0f - st__smoothstep_f32(0.28f, 1.55f, u_fw));
var u_fs: t_FlakeSample;
u_fs.u_normal = mix(u_N, u_nFlake, vec3f(u_aaFade));
u_fs.u_mask = mix(0.75f, u_facetMask, u_aaFade);
u_fs.u_reflVar = (0.65f + (0.70f * (u_bestHash).z));
u_fs.u_aaFade = u_aaFade;
return u_fs;
}
fn u_shadeCarPaint(st__a0: vec3f, st__a1: vec3f, st__a2: vec3f) -> vec3f {
var u_p: vec3f = st__a0;
var u_N: vec3f = st__a1;
var u_V: vec3f = st__a2;
var u_pLocal: vec3f = u_toHeroLocal(u_p);
var u_T: vec3f;
var u_B: vec3f;
var st__t3: vec3f = u_T;
var st__t4: vec3f = u_B;
u_buildBasis(u_N, &st__t3, &st__t4);
u_T = st__t3;
u_B = st__t4;
var u_opPos: vec3f = (u_pLocal * 22.0f);
var u_op0: f32 = u_valueNoise3D(u_opPos);
var u_opx: f32 = (u_valueNoise3D((u_opPos + vec3f(0.08f, 0.0f, 0.0f))) - u_op0);
var u_opy: f32 = (u_valueNoise3D((u_opPos + vec3f(0.0f, 0.08f, 0.0f))) - u_op0);
var u_opz: f32 = (u_valueNoise3D((u_opPos + vec3f(0.0f, 0.0f, 0.08f))) - u_op0);
var u_opGrad: vec3f = vec3f(u_opx, u_opy, u_opz);
u_opGrad = (u_opGrad - (u_N * dot(u_opGrad, u_N)));
var u_opFade: f32 = (1.0f - st__smoothstep_f32(0.3f, 1.4f, length(fwidth(u_opPos))));
var u_Ncc: vec3f = normalize((u_N + (u_opGrad * (0.045f * u_opFade))));
var u_NdotV: f32 = max(dot(u_Ncc, u_V), 0.001f);
var u_Fcc: f32 = u_fresnelSchlickScalar(u_NdotV, 0.04f);
var u_roughCC: f32 = 0.024f;
var u_V_refr: vec3f = normalize(refract((-u_V), u_Ncc, (1.0f / 1.5f)));
var u_NdotV_base: f32 = max(dot(u_N, (-u_V_refr)), 0.001f);
var u_u: f32 = min(max(u_uOpen, 0.0f), 1.0f);
var u_sapFace: vec3f = vec3f(0.035f, 0.19f, 0.62f);
var u_sapMid: vec3f = vec3f(0.018f, 0.36f, 0.44f);
var u_sapFlop: vec3f = vec3f(0.012f, 0.035f, 0.14f);
var u_sapSpec: vec3f = vec3f(0.32f, 0.68f, 0.98f);
var u_sapAbs: vec3f = vec3f(1.15f, 0.45f, 0.12f);
var u_crmFace: vec3f = vec3f(0.72f, 0.035f, 0.085f);
var u_crmMid: vec3f = vec3f(0.84f, 0.14f, 0.045f);
var u_crmFlop: vec3f = vec3f(0.16f, 0.012f, 0.028f);
var u_crmSpec: vec3f = vec3f(1.00f, 0.42f, 0.34f);
var u_crmAbs: vec3f = vec3f(0.14f, 1.25f, 1.15f);
var u_baseFace: vec3f = mix(u_sapFace, u_crmFace, vec3f(u_u));
var u_baseMid: vec3f = mix(u_sapMid, u_crmMid, vec3f(u_u));
var u_baseFlop: vec3f = mix(u_sapFlop, u_crmFlop, vec3f(u_u));
var u_flakeTint: vec3f = mix(u_sapSpec, u_crmSpec, vec3f(u_u));
var u_candyAbs: vec3f = mix(u_sapAbs, u_crmAbs, vec3f(u_u));
var u_flopT: f32 = (1.0f - u_NdotV_base);
var u_pigmentColor: vec3f = mix(u_baseFace, u_baseMid, vec3f(st__smoothstep_f32(0.08f, 0.55f, u_flopT)));
u_pigmentColor = mix(u_pigmentColor, u_baseFlop, vec3f(st__smoothstep_f32(0.42f, 0.92f, u_flopT)));
var u_pathLen: f32 = (((1.0f / max(u_NdotV_base, 0.25f)) - 1.0f) * 0.42f);
var u_coatTransmission: vec3f = exp(((-u_candyAbs) * u_pathLen));
var u_flake1: t_FlakeSample = u_sampleFlakeLayer(u_pLocal, u_N, u_T, u_B, 152.0f, 0.24f);
var u_flake2: t_FlakeSample = u_sampleFlakeLayer((u_pLocal + vec3f(3.7f, 1.9f, 5.3f)), u_N, u_T, u_B, 296.0f, 0.32f);
var u_L0_dir: vec3f = normalize(vec3f(0.55f, 1.15f, 0.72f));
var u_L1_dir: vec3f = normalize(vec3f(1.15f, 0.34f, 0.85f));
var u_L2_dir: vec3f = normalize(vec3f((-1.10f), 0.52f, (-0.78f)));
var u_L0_col: vec3f = vec3f(1.58f, 1.62f, 1.70f);
var u_L1_col: vec3f = vec3f(1.48f, 1.40f, 1.32f);
var u_L2_col: vec3f = vec3f(1.12f, 1.22f, 1.42f);
if ((u_uLightMode == 1i)) {
{
u_L0_col = vec3f(1.62f);
u_L1_col = vec3f(1.40f);
u_L2_col = vec3f(1.22f);
}
} else {
if ((u_uLightMode == 2i)) {
{
u_L0_dir = normalize(vec3f(0.25f, 0.65f, 0.85f));
u_L1_dir = normalize(vec3f(1.35f, 0.18f, 0.55f));
u_L0_col = vec3f(0.72f, 0.75f, 0.82f);
u_L1_col = vec3f(2.25f, 2.08f, 1.90f);
u_L2_col = vec3f(1.65f, 1.78f, 2.02f);
}
} else {
if ((u_uLightMode == 3i)) {
{
u_L0_col = vec3f(0.55f, 0.58f, 0.64f);
u_L1_col = vec3f(0.78f, 0.74f, 0.70f);
u_L2_dir = normalize(vec3f((-0.75f), 0.38f, (-1.25f)));
u_L2_col = vec3f(2.75f, 2.85f, 3.05f);
}
}
}
}
var u_ao: f32 = u_calcAO(u_p, u_N);
var u_baseLayer: vec3f = vec3f(0.0f);
var u_coatLayer: vec3f = vec3f(0.0f);
var u_roughBase: f32 = 0.30f;
var u_F0_metal: vec3f = mix(vec3f(0.18f), u_flakeTint, vec3f(0.82f));
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 3i))) { break; }
{
{
var u_L: vec3f = select(select(u_L2_dir, u_L1_dir, (u_i == 1i)), u_L0_dir, (u_i == 0i));
var u_Lcol: vec3f = select(select(u_L2_col, u_L1_col, (u_i == 1i)), u_L0_col, (u_i == 0i));
var u_NdotL: f32 = max(dot(u_N, u_L), 0.0f);
var u_NccDotL: f32 = max(dot(u_Ncc, u_L), 0.0f);
if (((u_NdotL <= 0.0f) & (u_NccDotL <= 0.0f))) {
continue;
}
var st__t5: f32;
if ((u_i == 0i)) {
st__t5 = u_softShadow((u_p + (u_N * 0.014f)), u_L, 6.0f, 10.0f);
} else {
st__t5 = 1.0f;
}
var u_sh: f32 = st__t5;
var u_H: vec3f = normalize((u_V + u_L));
var u_NccDotH: f32 = max(dot(u_Ncc, u_H), 0.0f);
var u_D_cc: f32 = min(u_D_GGX(u_NccDotH, (u_roughCC * u_roughCC)), 55.0f);
var u_G_cc: f32 = u_G_Smith(u_NdotV, u_NccDotL, u_roughCC);
var u_F_cc_l: f32 = u_fresnelSchlickScalar(max(dot(u_H, u_V), 0.0f), 0.04f);
var u_specCC: vec3f = vec3f((((u_D_cc * u_G_cc) * u_F_cc_l) / (((4.0f * u_NdotV) * u_NccDotL) + 1e-4f)));
u_coatLayer = (u_coatLayer + ((((u_specCC * u_Lcol) * u_NccDotL) * u_sh) * 0.22f));
var u_NdotH: f32 = max(dot(u_N, u_H), 0.0f);
var u_D_m: f32 = u_D_GGX(u_NdotH, (u_roughBase * u_roughBase));
var u_G_m: f32 = u_G_Smith(u_NdotV_base, u_NdotL, u_roughBase);
var u_F_m: vec3f = u_fresnelSchlick(max(dot(u_H, u_V), 0.0f), u_F0_metal);
var u_broadMetal: vec3f = (((u_D_m * u_G_m) * u_F_m) / (((4.0f * u_NdotV_base) * u_NdotL) + 1e-4f));
var u_roughF1: f32 = mix(0.09f, 0.26f, (1.0f - u_flake1.u_aaFade));
var u_N1dotH: f32 = max(dot(u_flake1.u_normal, u_H), 0.0f);
var u_glint1: f32 = ((min(u_D_GGX(u_N1dotH, (u_roughF1 * u_roughF1)), 16.0f) * u_flake1.u_mask) * u_flake1.u_reflVar);
var u_roughF2: f32 = mix(0.07f, 0.24f, (1.0f - u_flake2.u_aaFade));
var u_N2dotH: f32 = max(dot(u_flake2.u_normal, u_H), 0.0f);
var u_glint2: f32 = ((min(u_D_GGX(u_N2dotH, (u_roughF2 * u_roughF2)), 16.0f) * u_flake2.u_mask) * u_flake2.u_reflVar);
var u_aluminumGlintColor: vec3f = mix(u_flakeTint, vec3f(0.95f, 0.97f, 1.0f), vec3f(0.42f));
var u_flakeSparkle: vec3f = ((u_aluminumGlintColor * ((u_glint1 * 0.068f) + (u_glint2 * 0.048f))) * (0.35f + (0.65f * u_flake1.u_aaFade)));
var u_diff: vec3f = ((u_pigmentColor * u_INV_PI) * 0.50f);
u_baseLayer = (u_baseLayer + (((((u_diff + (u_broadMetal * 0.56f)) + u_flakeSparkle) * u_Lcol) * u_NdotL) * u_sh));
}
}
continuing {
u_i = (u_i + 1i);
}
}
}
var u_envDiff: vec3f = u_evalStudioEnv(u_N, 0.92f);
var u_R_base: vec3f = reflect((-u_V), u_N);
var u_envMetal: vec3f = u_evalStudioEnv(u_R_base, 0.34f);
var u_R_f1: vec3f = reflect((-u_V), u_flake1.u_normal);
var u_R_f2: vec3f = reflect((-u_V), u_flake2.u_normal);
var u_envRoughF1: f32 = mix(0.06f, 0.34f, (1.0f - u_flake1.u_aaFade));
var u_envRoughF2: f32 = mix(0.05f, 0.34f, (1.0f - u_flake2.u_aaFade));
var u_envFlake1: vec3f = ((u_evalStudioEnv(u_R_f1, u_envRoughF1) * u_flake1.u_mask) * u_flake1.u_reflVar);
var u_envFlake2: vec3f = ((u_evalStudioEnv(u_R_f2, u_envRoughF2) * u_flake2.u_mask) * u_flake2.u_reflVar);
var u_flakeEnvCol: vec3f = ((mix(u_flakeTint, vec3f(0.94f, 0.96f, 1.0f), vec3f(0.35f)) * ((u_envFlake1 * 0.28f) + (u_envFlake2 * 0.20f))) * (0.28f + (0.72f * u_flake1.u_aaFade)));
var u_F_envMetal: vec3f = u_fresnelSchlick(u_NdotV_base, u_F0_metal);
u_baseLayer = (u_baseLayer + (((u_pigmentColor * u_envDiff) * 0.65f) * u_ao));
u_baseLayer = (u_baseLayer + (((u_envMetal * u_F_envMetal) * 0.58f) * u_ao));
u_baseLayer = (u_baseLayer + (u_flakeEnvCol * (0.45f + (0.55f * u_ao))));
u_baseLayer = (u_baseLayer * u_coatTransmission);
var u_R_cc: vec3f = reflect((-u_V), u_Ncc);
var u_envCC: vec3f = u_evalStudioEnv(u_R_cc, u_roughCC);
u_coatLayer = (u_coatLayer + ((u_envCC * u_Fcc) * mix(0.55f, 1.0f, u_ao)));
var u_total: vec3f = ((u_baseLayer * (1.0f - u_Fcc)) + u_coatLayer);
return u_total;
}
fn u_shadeBench(st__a0: vec3f, st__a1: vec3f, st__a2: vec3f) -> vec3f {
var u_p: vec3f = st__a0;
var u_N: vec3f = st__a1;
var u_V: vec3f = st__a2;
var u_grain: f32 = ((u_valueNoise3D(vec3f(((u_p).xz * 26.0f), 0.5f)) * 0.5f) + (u_valueNoise3D(vec3f(((u_p).xz * 64.0f), 1.7f)) * 0.5f));
var u_radial: f32 = exp(((-dot((u_p).xz, (u_p).xz)) * 0.085f));
var u_benchAlbedo: vec3f = mix(vec3f(0.032f, 0.035f, 0.042f), vec3f(0.068f, 0.072f, 0.082f), vec3f(u_radial));
u_benchAlbedo = (u_benchAlbedo * (0.94f + (0.12f * u_grain)));
if ((u_uLightMode == 1i)) {
{
u_benchAlbedo = vec3f(dot(u_benchAlbedo, vec3f(0.299f, 0.587f, 0.114f)));
}
}
var u_ao: f32 = u_calcAO(u_p, u_N);
var u_L0: vec3f = normalize(vec3f(0.55f, 1.15f, 0.72f));
var u_L1: vec3f = normalize(vec3f(1.15f, 0.34f, 0.85f));
if ((u_uLightMode == 2i)) {
{
u_L0 = normalize(vec3f(0.25f, 0.65f, 0.85f));
u_L1 = normalize(vec3f(1.35f, 0.18f, 0.55f));
}
}
var u_sh0: f32 = u_softShadow((u_p + (u_N * 0.014f)), u_L0, 7.0f, 7.5f);
var u_sh1: f32 = u_softShadow((u_p + (u_N * 0.014f)), u_L1, 7.0f, 9.0f);
var u_L0_col: vec3f = select(vec3f(2.35f, 2.40f, 2.52f), vec3f(2.4f), (u_uLightMode == 1i));
var u_L1_col: vec3f = select(vec3f(1.65f, 1.56f, 1.48f), vec3f(1.5f), (u_uLightMode == 1i));
if ((u_uLightMode == 2i)) {
{
u_L0_col = (u_L0_col * 0.45f);
u_L1_col = (u_L1_col * 1.55f);
}
} else {
if ((u_uLightMode == 3i)) {
{
u_L0_col = (u_L0_col * 0.35f);
u_L1_col = (u_L1_col * 0.55f);
}
}
}
var u_NdotL0: f32 = max(dot(u_N, u_L0), 0.0f);
var u_NdotL1: f32 = max(dot(u_N, u_L1), 0.0f);
var u_diff: vec3f = ((u_benchAlbedo * u_INV_PI) * ((((u_L0_col * u_NdotL0) * u_sh0) + ((u_L1_col * u_NdotL1) * u_sh1)) + ((u_evalStudioEnv(u_N, 0.88f) * 1.45f) * u_ao)));
var u_NdotV: f32 = max(dot(u_N, u_V), 0.001f);
var u_F_bench: f32 = u_fresnelSchlickScalar(u_NdotV, 0.032f);
var u_R: vec3f = reflect((-u_V), u_N);
var u_envRefl: vec3f = (((u_evalStudioEnv(u_R, 0.32f) * u_F_bench) * mix(0.35f, 1.0f, u_sh0)) * u_ao);
var u_dHero: f32 = u_mapHero(u_p);
var u_bounceMask: f32 = (exp(((-u_dHero) * 3.8f)) * (0.35f + (0.65f * u_sh0)));
var u_bounceCol: vec3f = mix(vec3f(0.04f, 0.18f, 0.48f), vec3f(0.55f, 0.06f, 0.08f), vec3f(min(max(u_uOpen, 0.0f), 1.0f)));
var u_bounce: vec3f = ((u_bounceCol * u_bounceMask) * 0.14f);
return ((u_diff + (u_envRefl * 0.72f)) + u_bounce);
}
fn u_acesFilm(st__a0: vec3f) -> vec3f {
var u_x: vec3f = st__a0;
const u_a: f32 = 2.51f;
const u_b: f32 = 0.03f;
const u_c: f32 = 2.43f;
const u_d: f32 = 0.59f;
const u_e: f32 = 0.14f;
return min(max(((u_x * ((u_a * u_x) + u_b)) / ((u_x * ((u_c * u_x) + u_d)) + u_e)), vec3f(0.0f)), vec3f(1.0f));
}
fn u_main() {
var u_uv: vec2f = (((st__fragCoord).xy - (0.5f * (u_iResolution).xy)) / ((u_iResolution).xy).y);
var u_drift: f32 = (sin((u_iTime * 0.25f)) * 0.10f);
var u_ro: vec3f;
var u_ta: vec3f;
var u_focal: f32;
if ((u_uCamMode == 1i)) {
{
u_ro = vec3f(1.16f, 0.68f, 1.28f);
let st__t6: vec2f = (u_rot2((u_drift * 0.45f)) * (u_ro).xz);
u_ro.x = st__t6.x;
u_ro.z = st__t6.y;
u_ta = vec3f(0.28f, 0.36f, 0.16f);
u_focal = 2.55f;
}
} else {
{
u_ro = vec3f(2.96f, 1.54f, 3.28f);
let st__t7: vec2f = (u_rot2(u_drift) * (u_ro).xz);
u_ro.x = st__t7.x;
u_ro.z = st__t7.y;
u_ta = vec3f(0.0f, 0.30f, 0.0f);
u_focal = 2.10f;
}
}
var u_cw: vec3f = normalize((u_ta - u_ro));
var u_cu: vec3f = normalize(cross(u_cw, vec3f(0.0f, 1.0f, 0.0f)));
var u_cv: vec3f = cross(u_cu, u_cw);
var u_rd: vec3f = normalize(((((u_uv).x * u_cu) + ((u_uv).y * u_cv)) + (u_focal * u_cw)));
var u_t: f32 = 0.0f;
var u_hit: bool = false;
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 120i))) { break; }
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
u_t = (u_t + u_d);
if ((u_t > u_MAX_DIST)) {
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
var u_bgScale: f32 = select(0.68f, 0.46f, (u_uLightMode == 3i));
if (u_hit) {
{
var u_p: vec3f = (u_ro + (u_rd * u_t));
var u_N: vec3f = u_calcNormal(u_p);
var u_V: vec3f = (-u_rd);
var u_dHero: f32 = u_mapHero(u_p);
var u_isBench: bool = ((u_p).y <= (u_dHero + 0.001f));
if (u_isBench) {
{
u_col = u_shadeBench(u_p, u_N, u_V);
var u_fog: f32 = (1.0f - exp((((-0.0045f) * u_t) * u_t)));
var u_bgCol: vec3f = (u_evalStudioEnv(u_rd, 0.55f) * u_bgScale);
u_col = mix(u_col, u_bgCol, vec3f(min(max(u_fog, 0.0f), 1.0f)));
}
} else {
{
u_col = u_shadeCarPaint(u_p, u_N, u_V);
}
}
}
} else {
{
u_col = (u_evalStudioEnv(u_rd, 0.48f) * u_bgScale);
}
}
if ((u_uLightMode == 1i)) {
{
u_col = vec3f(dot(u_col, vec3f(0.2126f, 0.7152f, 0.0722f)));
}
}
u_col = (u_col * 0.94f);
u_col = (u_acesFilm(u_col) * 0.90f);
var u_vigUV: vec2f = (((st__fragCoord).xy / (u_iResolution).xy) - 0.5f);
var u_vig: f32 = (1.0f - (0.20f * dot(u_vigUV, u_vigUV)));
u_col = (u_col * u_vig);
u_col = max(u_col, vec3f(0.005f));
u_col = pow(u_col, vec3f((1.0f / 2.2f)));
u_col = (u_col + ((u_hash12((st__fragCoord).xy) - 0.5f) / 255.0f));
u_fragColor = vec4f(min(max(u_col, vec3f(0.0f)), vec3f(1.0f)), 1.0f);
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
