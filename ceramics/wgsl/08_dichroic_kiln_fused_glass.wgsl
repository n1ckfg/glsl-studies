// Ported from ceramics/lib/08_dichroic_kiln_fused_glass.glsl with glsl-to-wgsl (naga-backed)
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
const u_TAU: f32 = 6.28318530f;
const u_FAR: f32 = 18.0f;
const u_IOR_GLASS: f32 = 1.52f;
const u_IOR_FILM: f32 = 2.28f;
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
fn u_safeNorm(st__a0: vec3f) -> vec3f {
var u_v: vec3f = st__a0;
var u_l2: f32 = dot(u_v, u_v);
return select(vec3f(0.0f, 1.0f, 0.0f), (u_v * inverseSqrt(u_l2)), (u_l2 > 1e-12f));
}
fn u_safePow(st__a0: f32, st__a1: f32) -> f32 {
var u_x: f32 = st__a0;
var u_e: f32 = st__a1;
return pow(max(u_x, 1e-6f), u_e);
}
fn u_safeAtan(st__a0: f32, st__a1: f32) -> f32 {
var u_y: f32 = st__a0;
var u_x: f32 = st__a1;
return select(0.0f, atan2(u_y, u_x), ((abs(u_x) + abs(u_y)) > 1e-6f));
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
var u_h: f32 = min(max((0.5f + ((0.5f * (u_b - u_a)) / max(u_k, 1e-5f))), 0.0f), 1.0f);
return (mix(u_b, u_a, u_h) - ((u_k * u_h) * (1.0f - u_h)));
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
var u_q: vec3f = fract((u_p * vec3f(0.1031f, 0.1030f, 0.0973f)));
u_q = (u_q + dot(u_q, ((u_q).yzx + 33.33f)));
return fract((((u_q).x + (u_q).y) * (u_q).z));
}
fn u_vnoise2(st__a0: vec2f) -> f32 {
var u_p: vec2f = st__a0;
var u_i: vec2f = floor(u_p);
var u_f: vec2f = (u_p - u_i);
u_f = ((u_f * u_f) * (3.0f - (2.0f * u_f)));
var u_a: f32 = u_hash21(u_i);
var u_b: f32 = u_hash21((u_i + vec2f(1.0f, 0.0f)));
var u_c: f32 = u_hash21((u_i + vec2f(0.0f, 1.0f)));
var u_d: f32 = u_hash21((u_i + vec2f(1.0f, 1.0f)));
return mix(mix(u_a, u_b, (u_f).x), mix(u_c, u_d, (u_f).x), (u_f).y);
}
fn u_sdRoundBox(st__a0: vec3f, st__a1: vec3f, st__a2: f32) -> f32 {
var u_p: vec3f = st__a0;
var u_b: vec3f = st__a1;
var u_r: f32 = st__a2;
var u_q: vec3f = ((abs(u_p) - u_b) + u_r);
return ((length(max(u_q, vec3f(0.0f))) + min(max((u_q).x, max((u_q).y, (u_q).z)), 0.0f)) - u_r);
}
fn u_map(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_q: vec3f = u_p;
let st__t0: vec2f = (u_rot2(0.24f) * (u_q).xz);
u_q.x = st__t0.x;
u_q.z = st__t0.y;
var u_dTier1: f32 = u_sdRoundBox((u_q - vec3f(0.0f, 0.115f, 0.0f)), vec3f(0.55f, 0.120f, 0.37f), 0.046f);
var u_p2: vec3f = (u_q - vec3f(0.06f, 0.275f, (-0.02f)));
let st__t1: vec2f = (u_rot2((-0.07f)) * (u_p2).xz);
u_p2.x = st__t1.x;
u_p2.z = st__t1.y;
var u_dTier2: f32 = u_sdRoundBox(u_p2, vec3f(0.37f, 0.155f, 0.27f), 0.042f);
var u_p3: vec3f = (u_q - vec3f((-0.04f), 0.445f, (-0.01f)));
let st__t2: vec2f = (u_rot2(0.05f) * (u_p3).xz);
u_p3.x = st__t2.x;
u_p3.z = st__t2.y;
var u_dCrownBox: f32 = u_sdRoundBox(u_p3, vec3f(0.245f, 0.175f, 0.205f), 0.038f);
var u_prismN: vec3f = u_safeNorm(vec3f(0.38f, 0.89f, 0.25f));
var u_dPrismCut: f32 = dot((u_p3 - vec3f(0.0f, 0.105f, 0.0f)), u_prismN);
var u_dTier3: f32 = u_smax(u_dCrownBox, u_dPrismCut, 0.034f);
var u_d: f32 = u_smin(u_dTier1, u_dTier2, 0.034f);
u_d = u_smin(u_d, u_dTier3, 0.030f);
var u_pillow: f32 = (((0.0022f * sin((((u_q).x * 7.0f) + 0.6f))) * cos((((u_q).z * 7.8f) - 0.3f))) * st__smoothstep_f32(0.08f, 0.22f, (u_q).y));
u_d = (u_d + u_pillow);
u_d = u_smax(u_d, ((-(u_p).y) + 0.001f), 0.010f);
return u_d;
}
fn u_dichroicPlane1(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_q: vec3f = u_p;
let st__t3: vec2f = (u_rot2(0.24f) * (u_q).xz);
u_q.x = st__t3.x;
u_q.z = st__t3.y;
var u_wave: f32 = ((0.044f * sin((((u_q).x * 4.2f) + 0.35f))) + (0.028f * cos((((u_q).z * 5.0f) - 0.4f))));
var u_n1: vec3f = u_safeNorm(vec3f((-0.34f), 0.78f, 0.52f));
return (dot((u_q - vec3f(0.01f, 0.255f, 0.0f)), u_n1) - u_wave);
}
fn u_dichroicPlane2(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_q: vec3f = u_p;
let st__t4: vec2f = (u_rot2(0.24f) * (u_q).xz);
u_q.x = st__t4.x;
u_q.z = st__t4.y;
var u_wave: f32 = (0.018f * sin(((((u_q).x * 5.8f) - ((u_q).z * 4.6f)) + 0.8f)));
var u_n2: vec3f = u_safeNorm(vec3f(0.20f, 0.95f, (-0.24f)));
return (dot((u_q - vec3f(0.0f, 0.172f, 0.0f)), u_n2) - u_wave);
}
fn u_calcDichroicNormal1(st__a0: vec3f) -> vec3f {
var u_p: vec3f = st__a0;
const u_e: vec2f = vec2f(0.0010f, 0.0f);
return u_safeNorm(vec3f((u_dichroicPlane1((u_p + (u_e).xyy)) - u_dichroicPlane1((u_p - (u_e).xyy))), (u_dichroicPlane1((u_p + (u_e).yxy)) - u_dichroicPlane1((u_p - (u_e).yxy))), (u_dichroicPlane1((u_p + (u_e).yyx)) - u_dichroicPlane1((u_p - (u_e).yyx)))));
}
fn u_calcDichroicNormal2(st__a0: vec3f) -> vec3f {
var u_p: vec3f = st__a0;
const u_e: vec2f = vec2f(0.0010f, 0.0f);
return u_safeNorm(vec3f((u_dichroicPlane2((u_p + (u_e).xyy)) - u_dichroicPlane2((u_p - (u_e).xyy))), (u_dichroicPlane2((u_p + (u_e).yxy)) - u_dichroicPlane2((u_p - (u_e).yxy))), (u_dichroicPlane2((u_p + (u_e).yyx)) - u_dichroicPlane2((u_p - (u_e).yyx)))));
}
fn u_stopbandR(st__a0: f32, st__a1: f32) -> f32 {
var u_opd: f32 = st__a0;
var u_lambda: f32 = st__a1;
var u_s: f32 = sin(((u_PI * u_opd) / u_lambda));
var u_s2: f32 = (u_s * u_s);
return (u_s2 * u_s2);
}
fn u_airyDichroic(st__a0: f32, st__a1: f32, u_reflRGB: ptr<function, vec3f>, u_transRGB: ptr<function, vec3f>) {
var u_cosThetaGlass: f32 = st__a0;
var u_thicknessNm: f32 = st__a1;
var u_cG: f32 = min(max(abs(u_cosThetaGlass), 0.05f), 1.0f);
var u_sinG2: f32 = max(0.0f, (1.0f - (u_cG * u_cG)));
var u_ratio: f32 = (u_IOR_GLASS / u_IOR_FILM);
var u_cosFilm: f32 = sqrt(max(1e-4f, (1.0f - ((u_ratio * u_ratio) * u_sinG2))));
var u_opd: f32 = (((2.0f * u_IOR_FILM) * u_thicknessNm) * u_cosFilm);
var u_r0: f32 = u_stopbandR(u_opd, 650.0f);
var u_r1: f32 = u_stopbandR(u_opd, 600.0f);
var u_r2: f32 = u_stopbandR(u_opd, 555.0f);
var u_r3: f32 = u_stopbandR(u_opd, 515.0f);
var u_r4: f32 = u_stopbandR(u_opd, 475.0f);
var u_r5: f32 = u_stopbandR(u_opd, 435.0f);
var u_R: f32 = ((0.56f * u_r0) + (0.44f * u_r1));
var u_G: f32 = (((0.20f * u_r1) + (0.50f * u_r2)) + (0.30f * u_r3));
var u_B: f32 = (((0.12f * u_r3) + (0.46f * u_r4)) + (0.42f * u_r5));
(*u_reflRGB) = min(max(vec3f(u_R, u_G, u_B), vec3f(0.0f)), vec3f(1.0f));
(*u_transRGB) = min(max((vec3f(1.0f) - (*u_reflRGB)), vec3f(0.0f)), vec3f(1.0f));
if ((u_uLightMode == 1i)) {
{
var u_lumR: f32 = dot((*u_reflRGB), vec3f(0.299f, 0.587f, 0.114f));
(*u_reflRGB) = vec3f(u_lumR);
(*u_transRGB) = vec3f((1.0f - u_lumR));
}
}
}
fn u_filmThicknessNm(st__a0: vec3f, st__a1: i32) -> f32 {
var u_p: vec3f = st__a0;
var u_layerIdx: i32 = st__a1;
var u_q: vec3f = u_p;
let st__t5: vec2f = (u_rot2(0.24f) * (u_q).xz);
u_q.x = st__t5.x;
u_q.z = st__t5.y;
var u_spatial: f32 = (((105.0f * (u_q).x) + (60.0f * (u_q).z)) + (28.0f * sin((((u_q).x * 4.5f) + ((u_q).y * 3.5f)))));
var u_openSweep: f32 = (210.0f * u_sat(u_uOpen));
var u_baseNm: f32 = select(302.0f, 248.0f, (u_layerIdx == 1i));
return ((u_baseNm + u_spatial) + u_openSweep);
}
fn u_traceBlock(st__a0: vec3f, st__a1: vec3f, st__a2: f32) -> f32 {
var u_ro: vec3f = st__a0;
var u_rd: vec3f = st__a1;
var u_maxT: f32 = st__a2;
var u_t: f32 = 0.002f;
var u_tPrev: f32 = u_t;
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 180i))) { break; }
{
{
var u_d: f32 = u_map((u_ro + (u_rd * u_t)));
if ((u_d < 0.00035f)) {
{
var u_a: f32 = u_tPrev;
var u_b: f32 = u_t;
{
var u_k: i32 = 0i;
loop {
if (!((u_k < 3i))) { break; }
{
{
var u_m: f32 = (0.5f * (u_a + u_b));
if ((u_map((u_ro + (u_rd * u_m))) < 0.0f)) {
u_b = u_m;
} else {
u_a = u_m;
}
}
}
continuing {
u_k = (u_k + 1i);
}
}
}
return (0.5f * (u_a + u_b));
}
}
u_tPrev = u_t;
u_t = (u_t + max(0.00028f, (u_d * 0.58f)));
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
return (-1.0f);
}
fn u_calcNormal(st__a0: vec3f, st__a1: f32) -> vec3f {
var u_p: vec3f = st__a0;
var u_eps: f32 = st__a1;
var u_e: vec2f = vec2f(u_eps, (-u_eps));
return u_safeNorm((((((u_e).xyy * u_map((u_p + (u_e).xyy))) + ((u_e).yyx * u_map((u_p + (u_e).yyx)))) + ((u_e).yxy * u_map((u_p + (u_e).yxy)))) + ((u_e).xxx * u_map((u_p + (u_e).xxx)))));
}
fn u_getLights(st__a0: vec3f, u_keyDir: ptr<function, vec3f>, u_keyCol: ptr<function, vec3f>, u_fillDir: ptr<function, vec3f>, u_fillCol: ptr<function, vec3f>, u_rimDir: ptr<function, vec3f>, u_rimCol: ptr<function, vec3f>) {
var u_p: vec3f = st__a0;
if ((u_uLightMode == 1i)) {
{
(*u_keyDir) = u_safeNorm((vec3f((-1.9f), 2.8f, (-1.3f)) - (u_p * 0.18f)));
(*u_keyCol) = vec3f(1.00f);
(*u_fillDir) = u_safeNorm((vec3f(2.4f, 2.0f, 1.4f) - (u_p * 0.18f)));
(*u_fillCol) = vec3f(0.32f);
(*u_rimDir) = u_safeNorm((vec3f(0.8f, 1.9f, (-2.8f)) - (u_p * 0.18f)));
(*u_rimCol) = vec3f(0.38f);
}
} else {
if ((u_uLightMode == 2i)) {
{
(*u_keyDir) = u_safeNorm((vec3f((-3.3f), 1.05f, (-0.85f)) - (u_p * 0.15f)));
(*u_keyCol) = vec3f(1.42f, 1.36f, 1.28f);
(*u_fillDir) = u_safeNorm((vec3f(2.4f, 1.7f, 1.6f) - (u_p * 0.15f)));
(*u_fillCol) = vec3f(0.16f, 0.21f, 0.28f);
(*u_rimDir) = u_safeNorm((vec3f(1.5f, 1.2f, (-2.4f)) - (u_p * 0.15f)));
(*u_rimCol) = vec3f(0.38f, 0.42f, 0.50f);
}
} else {
if ((u_uLightMode == 3i)) {
{
(*u_keyDir) = u_safeNorm((vec3f((-0.35f), 1.45f, (-3.1f)) - (u_p * 0.15f)));
(*u_keyCol) = vec3f(1.45f, 1.38f, 1.28f);
(*u_fillDir) = u_safeNorm((vec3f((-2.0f), 2.2f, 2.0f) - (u_p * 0.15f)));
(*u_fillCol) = vec3f(0.18f, 0.22f, 0.28f);
(*u_rimDir) = u_safeNorm((vec3f(2.2f, 1.3f, (-1.8f)) - (u_p * 0.15f)));
(*u_rimCol) = vec3f(0.68f, 0.66f, 0.62f);
}
} else {
{
(*u_keyDir) = u_safeNorm((vec3f((-1.95f), 2.65f, (-1.35f)) - (u_p * 0.18f)));
(*u_keyCol) = vec3f(1.22f, 1.18f, 1.12f);
(*u_fillDir) = u_safeNorm((vec3f(2.5f, 1.9f, 1.5f) - (u_p * 0.18f)));
(*u_fillCol) = vec3f(0.26f, 0.33f, 0.44f);
(*u_rimDir) = u_safeNorm((vec3f(0.6f, 2.1f, (-2.7f)) - (u_p * 0.18f)));
(*u_rimCol) = vec3f(0.52f, 0.52f, 0.56f);
}
}
}
}
}
fn u_studioSky(st__a0: vec3f, st__a1: vec3f, st__a2: f32) -> vec3f {
var u_d: vec3f = st__a0;
var u_p: vec3f = st__a1;
var u_rough: f32 = st__a2;
var u_c: vec3f = mix(vec3f(0.016f, 0.019f, 0.025f), vec3f(0.095f, 0.112f, 0.138f), vec3f(st__smoothstep_f32((-0.22f), 0.85f, (u_d).y)));
var u_a: vec3f = u_safeNorm((u_d + vec3f((0.05f * (u_p).x), (0.02f * (u_p).y), (0.06f * (u_p).z))));
var u_uv: vec2f = ((u_a).xz / max(0.14f, (u_a).y));
var u_blur: f32 = (0.040f + (u_rough * 0.70f));
var u_keyPanel: f32 = (1.0f - st__smoothstep_f32((-u_blur), u_blur, max((abs(((u_uv).x + 0.72f)) - 0.56f), (abs(((u_uv).y + 0.42f)) - 0.58f))));
var u_fillStrip: f32 = (1.0f - st__smoothstep_f32((-u_blur), u_blur, max((abs(((u_uv).x - 1.32f)) - 0.18f), (abs(((u_uv).y - 0.15f)) - 1.25f))));
var u_negFlag: f32 = (1.0f - st__smoothstep_f32((-u_blur), u_blur, max((abs(((u_uv).y - 0.85f)) - 0.75f), (abs(((u_uv).x + 0.05f)) - 1.45f))));
var u_above: f32 = st__smoothstep_f32(0.03f, 0.22f, (u_a).y);
var u_az: f32 = u_safeAtan((u_a).z, (u_a).x);
var u_sideStrip: f32 = ((exp((-u_sq(((u_az + 1.10f) / (0.10f + (u_rough * 0.42f)))))) * st__smoothstep_f32((-0.32f), 0.05f, (u_a).y)) * (1.0f - st__smoothstep_f32(0.45f, 0.82f, (u_a).y)));
var u_rimStrip: f32 = ((exp((-u_sq(((u_az - 2.30f) / (0.14f + (u_rough * 0.46f)))))) * st__smoothstep_f32((-0.22f), 0.08f, (u_a).y)) * (1.0f - st__smoothstep_f32(0.50f, 0.84f, (u_a).y)));
var u_keyCol: vec3f = select(vec3f(1.62f, 1.58f, 1.50f), vec3f(1.55f), (u_uLightMode == 1i));
var u_fillCol: vec3f = select(vec3f(1.08f, 1.26f, 1.52f), vec3f(1.05f), (u_uLightMode == 1i));
var u_sideCol: vec3f = select(vec3f(1.22f, 1.26f, 1.32f), vec3f(1.15f), (u_uLightMode == 1i));
var u_rimCol: vec3f = select(vec3f(1.02f, 0.96f, 0.88f), vec3f(0.95f), (u_uLightMode == 1i));
u_c = (u_c + ((u_sideCol * u_sideStrip) + (u_rimCol * u_rimStrip)));
u_c = ((u_c * (1.0f - ((0.88f * u_negFlag) * u_above))) + (u_above * ((u_keyCol * u_keyPanel) + (u_fillCol * u_fillStrip))));
if ((u_uLightMode == 3i)) {
{
var u_backBox: f32 = (exp((-u_sq(((u_az + 1.57f) / (0.34f + (u_rough * 0.40f)))))) * st__smoothstep_f32((-0.18f), 0.35f, (u_a).y));
u_c = ((u_c * 0.36f) + (vec3f(2.10f, 1.98f, 1.84f) * u_backBox));
}
}
return u_c;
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
var u_a2: f32 = max(0.0022f, u_safePow(u_rough, 4.0f));
var u_denom: f32 = (u_PI * u_sq((((u_ndh * u_ndh) * (u_a2 - 1.0f)) + 1.0f)));
return min(4.5f, ((u_a2 * u_ndl) / max((((u_denom * 4.0f) * (u_ndl + 0.12f)) * (u_ndv + 0.12f)), 1e-5f)));
}
fn u_benchBaseColor(st__a0: vec3f) -> vec3f {
var u_p: vec3f = st__a0;
var u_g1: f32 = u_vnoise2(((u_p).xz * 72.0f));
var u_g2: f32 = u_vnoise2((((u_p).xz * 190.0f) + vec2f(3.7f, 2.1f)));
var u_grain: f32 = ((0.55f * u_g1) + (0.45f * u_g2));
var u_base: vec3f = select(vec3f(0.125f, 0.130f, 0.140f), vec3f(0.18f), (u_uLightMode == 1i));
return (u_base * (0.94f + (0.10f * u_grain)));
}
fn u_evalBenchCaustic(st__a0: vec3f, st__a1: vec3f) -> vec3f {
var u_fp: vec3f = st__a0;
var u_keyDir: vec3f = st__a1;
var u_oc: vec3f = (u_fp - vec3f(0.0f, 0.30f, 0.0f));
var u_b: f32 = dot(u_oc, u_keyDir);
var u_c: f32 = (dot(u_oc, u_oc) - (0.82f * 0.82f));
if (((u_c > 0.0f) & (u_b > 0.0f))) {
return vec3f(1.0f);
}
if ((((u_b * u_b) - u_c) < 0.0f)) {
return vec3f(1.0f);
}
var u_tHit: f32 = (-1.0f);
var u_t: f32 = 0.01f;
var u_tPrev: f32 = u_t;
var u_minD: f32 = 1e4f;
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 64i))) { break; }
{
{
var u_d: f32 = u_map((u_fp + (u_keyDir * u_t)));
u_minD = min(u_minD, u_d);
if ((u_d < 0.0010f)) {
{
var u_a: f32 = u_tPrev;
var u_hi: f32 = u_t;
{
var u_k: i32 = 0i;
loop {
if (!((u_k < 3i))) { break; }
{
{
var u_m: f32 = (0.5f * (u_a + u_hi));
if ((u_map((u_fp + (u_keyDir * u_m))) < 0.0f)) {
u_hi = u_m;
} else {
u_a = u_m;
}
}
}
continuing {
u_k = (u_k + 1i);
}
}
}
u_tHit = (0.5f * (u_a + u_hi));
break;
}
}
u_tPrev = u_t;
u_t = (u_t + min(max((u_d * 0.62f), 0.005f), 0.14f));
if ((u_t > 2.4f)) {
break;
}
}
}
continuing {
u_i = (u_i + 1i);
}
}
}
if ((u_tHit < 0.0f)) {
{
var u_soft: f32 = st__smoothstep_f32(0.0f, 0.055f, u_minD);
return vec3f(mix(0.80f, 1.0f, u_soft));
}
}
var u_pIn: vec3f = (u_fp + (u_keyDir * u_tHit));
var u_nIn: vec3f = u_calcNormal(u_pIn, 0.0020f);
var u_lightIn: vec3f = refract((-u_keyDir), u_nIn, (1.0f / u_IOR_GLASS));
if ((dot(u_lightIn, u_lightIn) < 1e-5f)) {
u_lightIn = (-u_keyDir);
}
var u_transTotal: vec3f = vec3f(1.0f);
var u_prevF1: f32 = u_dichroicPlane1(u_pIn);
var u_prevF2: f32 = u_dichroicPlane2(u_pIn);
var u_pathGlass: f32 = 0.0f;
var u_causticFocus: f32 = 0.0f;
var u_pCur: vec3f = (u_pIn + (u_keyDir * 0.012f));
var u_pPrev: vec3f = u_pIn;
var u_hitAnyPlane: bool = false;
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 36i))) { break; }
{
{
var u_d: f32 = u_map(u_pCur);
if (((u_d > 0.003f) & (u_i > 0i))) {
break;
}
u_pathGlass = (u_pathGlass + 0.020f);
var u_f1: f32 = u_dichroicPlane1(u_pCur);
if ((((u_prevF1 * u_f1) <= 0.0f) & (u_d < (-0.018f)))) {
{
var u_frac: f32 = min(max((abs(u_prevF1) / max((abs(u_prevF1) + abs(u_f1)), 1e-5f)), 0.0f), 1.0f);
var u_pCross: vec3f = mix(u_pPrev, u_pCur, vec3f(u_frac));
var u_n1: vec3f = u_calcDichroicNormal1(u_pCross);
var u_cosT: f32 = abs(dot(u_lightIn, u_n1));
var u_r1: vec3f;
var u_t1: vec3f;
var st__t6: vec3f = u_r1;
var st__t7: vec3f = u_t1;
u_airyDichroic(u_cosT, u_filmThicknessNm(u_pCross, 1i), &st__t6, &st__t7);
u_r1 = st__t6;
u_t1 = st__t7;
u_transTotal = (u_transTotal * mix(vec3f(0.08f), (u_t1 * 1.65f), vec3f(0.96f)));
u_causticFocus = (u_causticFocus + 0.85f);
u_hitAnyPlane = true;
}
}
u_prevF1 = u_f1;
var u_f2: f32 = u_dichroicPlane2(u_pCur);
if ((((u_prevF2 * u_f2) <= 0.0f) & (u_d < (-0.022f)))) {
{
var u_frac: f32 = min(max((abs(u_prevF2) / max((abs(u_prevF2) + abs(u_f2)), 1e-5f)), 0.0f), 1.0f);
var u_pCross: vec3f = mix(u_pPrev, u_pCur, vec3f(u_frac));
var u_n2: vec3f = u_calcDichroicNormal2(u_pCross);
var u_cosT: f32 = abs(dot(u_lightIn, u_n2));
var u_r2: vec3f;
var u_t2: vec3f;
var st__t8: vec3f = u_r2;
var st__t9: vec3f = u_t2;
u_airyDichroic(u_cosT, u_filmThicknessNm(u_pCross, 2i), &st__t8, &st__t9);
u_r2 = st__t8;
u_t2 = st__t9;
u_transTotal = (u_transTotal * mix(vec3f(0.12f), (u_t2 * 1.50f), vec3f(0.88f)));
u_causticFocus = (u_causticFocus + 0.55f);
u_hitAnyPlane = true;
}
}
u_prevF2 = u_f2;
u_pPrev = u_pCur;
u_pCur = (u_pCur + (u_keyDir * 0.020f));
}
}
continuing {
u_i = (u_i + 1i);
}
}
}
var u_nOut: vec3f = u_calcNormal(u_pCur, 0.0025f);
var u_bend: f32 = length(cross(u_nIn, u_nOut));
var u_curvedLens: f32 = ((st__smoothstep_f32(0.06f, 0.82f, u_bend) * 1.30f) + (0.30f * abs(((u_nIn).y - (u_nOut).y))));
var u_glassAbs: vec3f = exp(((-vec3f(0.24f, 0.12f, 0.16f)) * u_pathGlass));
var u_focusGain: f32 = ((select(0.45f, 0.85f, u_hitAnyPlane) + (1.15f * u_curvedLens)) + (0.48f * u_causticFocus));
var u_caustic: vec3f = ((u_transTotal * u_glassAbs) * u_focusGain);
return min(max(u_caustic, vec3f(0.10f)), vec3f(2.40f));
}
fn u_shadeBench(st__a0: vec3f, st__a1: vec3f, st__a2: f32) -> vec3f {
var u_fp: vec3f = st__a0;
var u_rd: vec3f = st__a1;
var u_floorT: f32 = st__a2;
var u_keyDir: vec3f;
var u_keyCol: vec3f;
var u_fillDir: vec3f;
var u_fillCol: vec3f;
var u_rimDir: vec3f;
var u_rimCol: vec3f;
var st__t10: vec3f = u_keyDir;
var st__t11: vec3f = u_keyCol;
var st__t12: vec3f = u_fillDir;
var st__t13: vec3f = u_fillCol;
var st__t14: vec3f = u_rimDir;
var st__t15: vec3f = u_rimCol;
u_getLights(u_fp, &st__t10, &st__t11, &st__t12, &st__t13, &st__t14, &st__t15);
u_keyDir = st__t10;
u_keyCol = st__t11;
u_fillDir = st__t12;
u_fillCol = st__t13;
u_rimDir = st__t14;
u_rimCol = st__t15;
var u_caustic: vec3f = u_evalBenchCaustic(u_fp, u_keyDir);
var u_dBase: f32 = u_map((u_fp + vec3f(0.0f, 0.012f, 0.0f)));
var u_contactAO: f32 = st__smoothstep_f32((-0.01f), 0.20f, u_dBase);
u_contactAO = mix(0.22f, 1.0f, u_contactAO);
var u_vig: f32 = (0.42f + (0.62f * exp(((-0.15f) * dot(((u_fp).xz - vec2f(0.06f, 0.08f)), ((u_fp).xz - vec2f(0.06f, 0.08f)))))));
var u_bCol: vec3f = u_benchBaseColor(u_fp);
var u_lit: vec3f = ((u_bCol * u_vig) * (((0.22f * u_contactAO) + ((((0.92f * max((u_keyDir).y, 0.0f)) * u_keyCol) * u_caustic) * (0.40f + (0.60f * u_contactAO)))) + (((0.22f * max((u_fillDir).y, 0.0f)) * u_fillCol) * u_contactAO)));
var u_ndv: f32 = u_sat((-(u_rd).y));
var u_F: f32 = (0.02f + (0.14f * u_safePow((1.0f - u_ndv), 4.0f)));
u_lit = (u_lit + ((((u_F * u_studioSky(reflect(u_rd, vec3f(0.0f, 1.0f, 0.0f)), u_fp, 0.62f)) * 0.16f) * u_contactAO) * u_vig));
var u_fog: f32 = st__smoothstep_f32(3.8f, 13.5f, u_floorT);
var u_bgCol: vec3f = select(vec3f(0.052f, 0.058f, 0.068f), vec3f(0.09f), (u_uLightMode == 1i));
return mix(max(vec3f(0.0f), u_lit), u_bgCol, vec3f(u_fog));
}
fn u_evalKilnBubble(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
if ((abs(((u_p).y - 0.180f)) > 0.052f)) {
return 1.0f;
}
var u_cell: vec3f = floor((u_p * 26.0f));
var u_h: f32 = u_hash31(u_cell);
if ((u_h < 0.87f)) {
return 1.0f;
}
var u_offset: vec3f = vec3f(u_hash31((u_cell + 1.7f)), u_hash31((u_cell + 5.3f)), u_hash31((u_cell + 9.1f)));
var u_center: vec3f = (((u_cell + 0.25f) + (0.50f * u_offset)) / 26.0f);
var u_radius: f32 = mix(0.0020f, 0.0044f, u_hash31((u_cell + 13.7f)));
return (length((u_p - u_center)) - u_radius);
}
fn u_shadeDichroicGlass(st__a0: vec3f, st__a1: vec3f, st__a2: vec3f, st__a3: f32, st__a4: f32) -> vec3f {
var u_pHit: vec3f = st__a0;
var u_nHit: vec3f = st__a1;
var u_rd: vec3f = st__a2;
var u_pxSize: f32 = st__a3;
var u_fwHint: f32 = st__a4;
var u_v: vec3f = (-u_rd);
var u_keyDir: vec3f;
var u_keyCol: vec3f;
var u_fillDir: vec3f;
var u_fillCol: vec3f;
var u_rimDir: vec3f;
var u_rimCol: vec3f;
var st__t16: vec3f = u_keyDir;
var st__t17: vec3f = u_keyCol;
var st__t18: vec3f = u_fillDir;
var st__t19: vec3f = u_fillCol;
var st__t20: vec3f = u_rimDir;
var st__t21: vec3f = u_rimCol;
u_getLights(u_pHit, &st__t16, &st__t17, &st__t18, &st__t19, &st__t20, &st__t21);
u_keyDir = st__t16;
u_keyCol = st__t17;
u_fillDir = st__t18;
u_fillCol = st__t19;
u_rimDir = st__t20;
u_rimCol = st__t21;
var u_aaScale: f32 = min(max(u_fwHint, (u_pxSize * 0.5f)), (u_pxSize * 3.5f));
var u_microFade: f32 = (1.0f - st__smoothstep_f32(0.0010f, 0.0070f, u_aaScale));
var u_ripple: f32 = (sin((((u_pHit).x * 52.0f) + ((u_pHit).z * 46.0f))) * cos(((u_pHit).y * 58.0f)));
var u_nSurf: vec3f = u_safeNorm((u_nHit + ((vec3f(0.003f, 0.0015f, (-0.003f)) * u_ripple) * u_microFade)));
var u_ndv: f32 = u_sat(dot(u_nSurf, u_v));
var u_F0: f32 = 0.043f;
var u_F: f32 = (u_F0 + ((1.0f - u_F0) * u_safePow((1.0f - u_ndv), 5.0f)));
var u_reflDir: vec3f = reflect(u_rd, u_nSurf);
var u_reflEnv: vec3f = u_studioSky(u_reflDir, u_pHit, 0.028f);
var u_surfSpec: vec3f = (((u_keyCol * u_ggxSpec(u_nSurf, u_v, u_keyDir, 0.026f)) + ((u_fillCol * u_ggxSpec(u_nSurf, u_v, u_fillDir, 0.034f)) * 0.70f)) + ((u_rimCol * u_ggxSpec(u_nSurf, u_v, u_rimDir, 0.030f)) * 0.85f));
var u_outerRefl: vec3f = (u_reflEnv + u_surfSpec);
var u_rdIn: vec3f = refract(u_rd, u_nSurf, (1.0f / u_IOR_GLASS));
if ((dot(u_rdIn, u_rdIn) < 1e-6f)) {
u_rdIn = u_reflDir;
}
var u_sigmaGlass: vec3f = select(vec3f(0.34f, 0.16f, 0.20f), vec3f(0.32f), (u_uLightMode == 1i));
var u_pos: vec3f = (u_pHit + (u_rdIn * 0.003f));
var u_posPrev: vec3f = u_pos;
var u_throughput: vec3f = vec3f(1.0f);
var u_accumDichro: vec3f = vec3f(0.0f);
var u_totalGlassDist: f32 = 0.0f;
var u_prevF1: f32 = u_dichroicPlane1(u_pos);
var u_prevF2: f32 = u_dichroicPlane2(u_pos);
var u_hitFilm1: bool = false;
var u_hitFilm2: bool = false;
var u_exited: bool = false;
var u_tirBounces: i32 = 0i;
const u_INT_STEPS: i32 = 96i;
var u_stepLen: f32 = 0.006f;
{
var u_i: i32 = 0i;
loop {
if (!((u_i < u_INT_STEPS))) { break; }
{
{
var u_dBlock: f32 = u_map(u_pos);
if (((u_dBlock > 0.0f) & (u_i > 0i))) {
{
var u_a: vec3f = u_posPrev;
var u_b: vec3f = u_pos;
{
var u_k: i32 = 0i;
loop {
if (!((u_k < 5i))) { break; }
{
{
var u_mid: vec3f = (0.5f * (u_a + u_b));
if ((u_map(u_mid) > 0.0f)) {
u_b = u_mid;
} else {
u_a = u_mid;
}
}
}
continuing {
u_k = (u_k + 1i);
}
}
}
u_pos = (0.5f * (u_a + u_b));
var u_nExit: vec3f = u_calcNormal(u_pos, 0.0010f);
if ((dot(u_nExit, u_rdIn) < 0.0f)) {
u_nExit = (-u_nExit);
}
var u_rdOut: vec3f = refract(u_rdIn, (-u_nExit), u_IOR_GLASS);
if (((dot(u_rdOut, u_rdOut) < 1e-6f) & (u_tirBounces < 1i))) {
{
u_rdIn = reflect(u_rdIn, (-u_nExit));
u_pos = (u_pos - (u_nExit * 0.0035f));
u_posPrev = u_pos;
u_tirBounces = (u_tirBounces + 1i);
u_prevF1 = u_dichroicPlane1(u_pos);
u_prevF2 = u_dichroicPlane2(u_pos);
u_hitFilm1 = false;
u_hitFilm2 = false;
continue;
}
} else {
{
u_exited = true;
break;
}
}
}
}
u_totalGlassDist = (u_totalGlassDist + u_stepLen);
var u_f1: f32 = u_dichroicPlane1(u_pos);
if ((((!u_hitFilm1) & ((u_prevF1 * u_f1) <= 0.0f)) & (u_dBlock < (-0.022f)))) {
{
u_hitFilm1 = true;
var u_a: vec3f = u_posPrev;
var u_b: vec3f = u_pos;
var u_fa: f32 = u_prevF1;
{
var u_k: i32 = 0i;
loop {
if (!((u_k < 4i))) { break; }
{
{
var u_mid: vec3f = (0.5f * (u_a + u_b));
var u_fm: f32 = u_dichroicPlane1(u_mid);
if (((u_fa * u_fm) <= 0.0f)) {
u_b = u_mid;
} else {
{
u_a = u_mid;
u_fa = u_fm;
}
}
}
}
continuing {
u_k = (u_k + 1i);
}
}
}
var u_pFilm: vec3f = (0.5f * (u_a + u_b));
var u_nFilm: vec3f = u_calcDichroicNormal1(u_pFilm);
if ((dot(u_nFilm, u_rdIn) > 0.0f)) {
u_nFilm = (-u_nFilm);
}
var u_cosInc: f32 = min(max((-dot(u_rdIn, u_nFilm)), 0.05f), 1.0f);
var u_R_d: vec3f;
var u_T_d: vec3f;
var st__t22: vec3f = u_R_d;
var st__t23: vec3f = u_T_d;
u_airyDichroic(u_cosInc, u_filmThicknessNm(u_pFilm, 1i), &st__t22, &st__t23);
u_R_d = st__t22;
u_T_d = st__t23;
var u_filmReflDir: vec3f = reflect(u_rdIn, u_nFilm);
var u_filmSky: vec3f = u_studioSky(u_filmReflDir, u_pFilm, 0.075f);
var u_filmSpec: vec3f = ((((u_keyCol * u_ggxSpec(u_nFilm, (-u_rdIn), u_keyDir, 0.070f)) * 1.15f) + ((u_fillCol * u_ggxSpec(u_nFilm, (-u_rdIn), u_fillDir, 0.085f)) * 0.75f)) + ((u_rimCol * u_ggxSpec(u_nFilm, (-u_rdIn), u_rimDir, 0.075f)) * 0.95f));
var u_attenHere: vec3f = exp(((-u_sigmaGlass) * u_totalGlassDist));
var u_dichroLight: vec3f = min(max((((u_filmSky * 0.85f) + u_filmSpec) + vec3f(0.42f)), vec3f(0.0f)), vec3f(2.2f));
u_accumDichro = (u_accumDichro + (((u_throughput * u_attenHere) * u_R_d) * u_dichroLight));
u_throughput = (u_throughput * mix(vec3f(1.0f), u_T_d, vec3f(0.94f)));
}
}
u_prevF1 = u_f1;
var u_f2: f32 = u_dichroicPlane2(u_pos);
if ((((!u_hitFilm2) & ((u_prevF2 * u_f2) <= 0.0f)) & (u_dBlock < (-0.026f)))) {
{
u_hitFilm2 = true;
var u_a: vec3f = u_posPrev;
var u_b: vec3f = u_pos;
var u_fa: f32 = u_prevF2;
{
var u_k: i32 = 0i;
loop {
if (!((u_k < 4i))) { break; }
{
{
var u_mid: vec3f = (0.5f * (u_a + u_b));
var u_fm: f32 = u_dichroicPlane2(u_mid);
if (((u_fa * u_fm) <= 0.0f)) {
u_b = u_mid;
} else {
{
u_a = u_mid;
u_fa = u_fm;
}
}
}
}
continuing {
u_k = (u_k + 1i);
}
}
}
var u_pFilm: vec3f = (0.5f * (u_a + u_b));
var u_nFilm: vec3f = u_calcDichroicNormal2(u_pFilm);
if ((dot(u_nFilm, u_rdIn) > 0.0f)) {
u_nFilm = (-u_nFilm);
}
var u_cosInc: f32 = min(max((-dot(u_rdIn, u_nFilm)), 0.05f), 1.0f);
var u_R_d: vec3f;
var u_T_d: vec3f;
var st__t24: vec3f = u_R_d;
var st__t25: vec3f = u_T_d;
u_airyDichroic(u_cosInc, u_filmThicknessNm(u_pFilm, 2i), &st__t24, &st__t25);
u_R_d = st__t24;
u_T_d = st__t25;
var u_filmReflDir: vec3f = reflect(u_rdIn, u_nFilm);
var u_filmSky: vec3f = u_studioSky(u_filmReflDir, u_pFilm, 0.085f);
var u_filmSpec: vec3f = (((u_keyCol * u_ggxSpec(u_nFilm, (-u_rdIn), u_keyDir, 0.080f)) * 0.95f) + ((u_rimCol * u_ggxSpec(u_nFilm, (-u_rdIn), u_rimDir, 0.085f)) * 0.85f));
var u_attenHere: vec3f = exp(((-u_sigmaGlass) * u_totalGlassDist));
var u_dichroLight: vec3f = min(max((((u_filmSky * 0.78f) + u_filmSpec) + vec3f(0.36f)), vec3f(0.0f)), vec3f(1.9f));
u_accumDichro = (u_accumDichro + ((((u_throughput * u_attenHere) * u_R_d) * u_dichroLight) * 0.86f));
u_throughput = (u_throughput * mix(vec3f(1.0f), u_T_d, vec3f(0.88f)));
}
}
u_prevF2 = u_f2;
if (((u_microFade > 0.15f) & (u_dBlock < (-0.03f)))) {
{
var u_dBub: f32 = u_evalKilnBubble(u_pos);
if ((u_dBub < 0.0016f)) {
{
var u_attenHere: vec3f = exp(((-u_sigmaGlass) * u_totalGlassDist));
u_accumDichro = (u_accumDichro + ((((u_throughput * u_attenHere) * vec3f(1.05f, 1.08f, 1.12f)) * 0.35f) * u_microFade));
}
}
}
}
var u_nearPlane: f32 = min(abs(u_f1), abs(u_f2));
var u_safeBound: f32 = max(0.0022f, (abs(u_dBlock) * 0.52f));
u_stepLen = min(max(min(u_safeBound, (u_nearPlane * 0.55f)), 0.0022f), 0.014f);
u_posPrev = u_pos;
u_pos = (u_pos + (u_rdIn * u_stepLen));
}
}
continuing {
u_i = (u_i + 1i);
}
}
}
var u_attenTotal: vec3f = exp(((-u_sigmaGlass) * u_totalGlassDist));
var u_bgCol: vec3f = vec3f(0.0f);
if (u_exited) {
{
var u_nExit: vec3f = u_calcNormal(u_pos, 0.0010f);
if ((dot(u_nExit, u_rdIn) < 0.0f)) {
u_nExit = (-u_nExit);
}
var u_rdOut: vec3f = refract(u_rdIn, (-u_nExit), u_IOR_GLASS);
if ((dot(u_rdOut, u_rdOut) < 1e-6f)) {
{
u_bgCol = (u_studioSky(reflect(u_rdIn, (-u_nExit)), u_pos, 0.06f) * 0.90f);
}
} else {
{
var u_cosOut: f32 = u_sat(dot((-u_rdIn), u_nExit));
var u_Fout: f32 = (u_F0 + ((1.0f - u_F0) * u_safePow((1.0f - u_cosOut), 5.0f)));
var u_floorT: f32 = select(u_FAR, min(u_FAR, ((-(u_pos).y) / (u_rdOut).y)), ((u_rdOut).y < (-0.001f)));
var u_behind: vec3f;
if ((u_floorT < u_FAR)) {
{
u_behind = u_shadeBench((u_pos + (u_rdOut * u_floorT)), u_rdOut, u_floorT);
}
} else {
{
u_behind = (u_studioSky(u_rdOut, u_pos, 0.12f) * select(0.42f, 0.88f, (u_uLightMode == 3i)));
}
}
var u_intRefl: vec3f = u_studioSky(reflect(u_rdIn, (-u_nExit)), u_pos, 0.06f);
u_bgCol = mix(u_behind, u_intRefl, vec3f(u_Fout));
}
}
}
} else {
{
u_bgCol = (u_studioSky(u_rdIn, u_pos, 0.08f) * 0.65f);
}
}
var u_refracted: vec3f = (u_accumDichro + ((u_throughput * u_attenTotal) * u_bgCol));
var u_finalCol: vec3f = mix(u_refracted, u_outerRefl, vec3f(u_F));
if ((u_uLightMode == 1i)) {
{
var u_lum: f32 = dot(u_finalCol, vec3f(0.299f, 0.587f, 0.114f));
u_finalCol = vec3f(u_lum);
}
}
return max(vec3f(0.0f), u_finalCol);
}
fn u_acesFilm(st__a0: vec3f) -> vec3f {
var u_x: vec3f = st__a0;
u_x = (u_x / (1.0f + (u_x * 0.08f)));
const u_a: f32 = 2.51f;
const u_b: f32 = 0.03f;
const u_c: f32 = 2.43f;
const u_d: f32 = 0.59f;
const u_e: f32 = 0.14f;
return min(max(((u_x * ((u_a * u_x) + u_b)) / max(((u_x * ((u_c * u_x) + u_d)) + u_e), vec3f(1e-5f))), vec3f(0.0f)), vec3f(1.0f));
}
fn u_getCamera(u_ro: ptr<function, vec3f>, u_ta: ptr<function, vec3f>, u_focal: ptr<function, f32>) {
var u_sway: f32 = (0.055f * sin((u_iTime * 0.65f)));
if ((u_uCamMode == 1i)) {
{
(*u_ro) = vec3f((0.32f + (u_sway * 0.4f)), 0.78f, 0.96f);
(*u_ta) = vec3f(0.02f, 0.28f, 0.00f);
(*u_focal) = 4.25f;
}
} else {
{
(*u_ro) = vec3f((0.42f + u_sway), 1.46f, 2.08f);
(*u_ta) = vec3f(0.08f, 0.24f, 0.10f);
(*u_focal) = 2.55f;
}
}
}
fn u_renderSample(st__a0: vec2f, st__a1: f32) -> vec3f {
var u_offset: vec2f = st__a0;
var u_fwHint: f32 = st__a1;
var u_ro: vec3f;
var u_ta: vec3f;
var u_focal: f32;
var st__t26: vec3f = u_ro;
var st__t27: vec3f = u_ta;
var st__t28: f32 = u_focal;
u_getCamera(&st__t26, &st__t27, &st__t28);
u_ro = st__t26;
u_ta = st__t27;
u_focal = st__t28;
var u_fwd: vec3f = u_safeNorm((u_ta - u_ro));
var u_right: vec3f = u_safeNorm(cross(u_fwd, vec3f(0.0f, 1.0f, 0.0f)));
var u_up: vec3f = cross(u_right, u_fwd);
var u_minRes: f32 = max(1.0f, min(((u_iResolution).xy).y, (((u_iResolution).xy).x * 0.75f)));
var u_uv: vec2f = (((2.0f * ((st__fragCoord).xy + u_offset)) - (u_iResolution).xy) / u_minRes);
var u_rd: vec3f = u_safeNorm((((u_focal * u_fwd) + ((u_uv).x * u_right)) + ((u_uv).y * u_up)));
var u_floorT: f32 = select(u_FAR, min(u_FAR, ((-(u_ro).y) / (u_rd).y)), ((u_rd).y < (-0.001f)));
var u_t: f32 = u_traceBlock(u_ro, u_rd, u_floorT);
if ((u_t > 0.0f)) {
{
var u_p: vec3f = (u_ro + (u_rd * u_t));
var u_pxSize: f32 = (u_t / ((u_focal * 0.5f) * u_minRes));
var u_n: vec3f = u_calcNormal(u_p, min(max((u_pxSize * 0.70f), 0.00045f), 0.0018f));
return u_shadeDichroicGlass(u_p, u_n, u_rd, u_pxSize, u_fwHint);
}
}
if ((u_floorT >= u_FAR)) {
{
return (u_studioSky(u_rd, vec3f(0.0f), 0.72f) * 0.22f);
}
}
return u_shadeBench((u_ro + (u_rd * u_floorT)), u_rd, u_floorT);
}
fn u_main() {
var u_screenUV: vec2f = ((st__fragCoord).xy / max((u_iResolution).xy, vec2f(1.0f)));
var u_fwHint: f32 = (length(fwidth(u_screenUV)) * 1.4f);
var u_c0: vec3f = u_renderSample(vec2f((-0.24f), 0.18f), u_fwHint);
var u_c1: vec3f = u_renderSample(vec2f(0.24f, (-0.18f)), u_fwHint);
var u_linear: vec3f = max(vec3f(0.0f), (0.5f * (u_c0 + u_c1)));
var u_mapped: vec3f = u_acesFilm((u_linear * 1.00f));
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
