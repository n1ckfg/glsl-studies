// Ported from deformation/lib/09_hertzian_indentation_rim_pileup.glsl with glsl-to-wgsl (naga-backed)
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
const u_MAT_BLOCK: i32 = 1i;
const u_MAT_SPHERE: i32 = 2i;
const u_BLOCK_HALF_XZ: f32 = 1.18f;
const u_BLOCK_HEIGHT: f32 = 0.72f;
const u_BLOCK_ROUND: f32 = 0.075f;
const u_BALL_RADIUS: f32 = 0.60f;
const u_INDENT_DEPTH: f32 = 0.275f;
const u_BALL_Y_SEATED: f32 = ((u_BLOCK_HEIGHT - u_INDENT_DEPTH) + u_BALL_RADIUS);
const u_CONTACT_R: f32 = 0.506f;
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
fn u_hash13(st__a0: vec3f) -> f32 {
var u_p3: vec3f = st__a0;
u_p3 = fract((u_p3 * 0.1031f));
u_p3 = (u_p3 + dot(u_p3, ((u_p3).zyx + 31.32f)));
return fract((((u_p3).x + (u_p3).y) * (u_p3).z));
}
fn u_noise2(st__a0: vec2f) -> f32 {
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
fn u_noise3(st__a0: vec3f) -> f32 {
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
u_v = (u_v + (u_a * u_noise2(u_p)));
u_p = ((u_m * u_p) * 2.04f);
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
u_p = ((u_p * 2.03f) + vec3f(13.7f, 7.3f, 19.1f));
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
fn u_sdRoundedBox(st__a0: vec3f, st__a1: vec3f, st__a2: f32) -> f32 {
var u_p: vec3f = st__a0;
var u_b: vec3f = st__a1;
var u_r: f32 = st__a2;
var u_q: vec3f = ((abs(u_p) - u_b) + u_r);
return ((length(max(u_q, vec3f(0.0f))) + min(max((u_q).x, max((u_q).y, (u_q).z)), 0.0f)) - u_r);
}
fn u_opSmoothSubtraction(st__a0: f32, st__a1: f32, st__a2: f32) -> f32 {
var u_dSub: f32 = st__a0;
var u_dBase: f32 = st__a1;
var u_k: f32 = st__a2;
var u_h: f32 = min(max((0.5f - ((0.5f * (u_dBase + u_dSub)) / u_k)), 0.0f), 1.0f);
return (mix(u_dBase, (-u_dSub), u_h) + ((u_k * u_h) * (1.0f - u_h)));
}
fn u_getLift() -> f32 {
var u_o: f32 = min(max(u_uOpen, 0.0f), 1.0f);
return ((u_o * u_o) * (3.0f - (2.0f * u_o)));
}
fn u_getBallCenterY() -> f32 {
return (u_BALL_Y_SEATED + (u_getLift() * 0.84f));
}
fn u_radialStretchPattern(st__a0: vec2f) -> f32 {
var u_xz: vec2f = st__a0;
var u_r: f32 = length(u_xz);
var u_dir: vec2f = (u_xz / max(u_r, 1e-4f));
var u_maskIn: f32 = st__smoothstep_f32((u_CONTACT_R - 0.02f), (u_CONTACT_R + 0.055f), u_r);
var u_maskOut: f32 = (1.0f - st__smoothstep_f32(0.76f, 1.06f, u_r));
var u_rimMask: f32 = (u_maskIn * u_maskOut);
if ((u_rimMask < 0.001f)) {
return 0.0f;
}
var u_ang: f32 = atan2((u_dir).y, (u_dir).x);
var u_radialCoord: vec2f = vec2f(cos(u_ang), sin(u_ang));
var u_warp: f32 = ((u_fbm2(((u_xz * 3.8f) + vec2f(4.1f, (-2.7f)))) - 0.5f) * 0.14f);
var u_aW: f32 = (u_ang + u_warp);
var u_s1: f32 = u_noise2(((vec2f(cos(u_aW), sin(u_aW)) * 18.0f) + vec2f((u_r * 2.2f), 1.3f)));
var u_s2: f32 = u_noise2(((vec2f(cos(u_aW), sin(u_aW)) * 42.0f) + vec2f((u_r * 4.5f), 7.9f)));
var u_s3: f32 = (0.5f + (0.5f * sin(((u_aW * 38.0f) + (u_s1 * 5.2f)))));
var u_craze: f32 = pow(min(max((((u_s1 * 0.52f) + (u_s2 * 0.30f)) + (u_s3 * 0.18f)), 0.0f), 1.0f), 1.65f);
var u_slipRing: f32 = (0.5f + (0.5f * sin((((u_r - u_CONTACT_R) * 58.0f) + ((u_s1 - 0.5f) * 2.8f)))));
var u_slipMask: f32 = exp((-pow(((u_r - 0.61f) / 0.12f), 2.0f)));
return (u_rimMask * ((u_craze * 0.85f) + ((u_slipRing * u_slipMask) * 0.25f)));
}
fn u_pileupHeight(st__a0: vec2f) -> f32 {
var u_xz: vec2f = st__a0;
var u_r: f32 = length(u_xz);
var u_flowAsym: f32 = (1.0f + (0.045f * (u_fbm2(((u_xz * 1.9f) + vec2f(2.3f, 5.1f))) - 0.5f)));
var u_rPeak: f32 = 0.585f;
var u_dr: f32 = (u_r - u_rPeak);
var u_w: f32 = select(0.215f, 0.145f, (u_dr < 0.0f));
var u_ridge: f32 = exp(((-(u_dr * u_dr)) / (u_w * u_w)));
var u_outerSwell: f32 = (0.24f * exp((-pow(((u_r - 0.72f) / 0.25f), 2.0f))));
var u_edgeFade: f32 = (1.0f - st__smoothstep_f32(0.96f, 1.12f, max(abs((u_xz).x), abs((u_xz).y))));
var u_h: f32 = ((((0.118f * u_ridge) + (0.028f * u_outerSwell)) * u_flowAsym) * u_edgeFade);
var u_stretch: f32 = u_radialStretchPattern(u_xz);
u_h = (u_h - ((u_stretch * 0.0085f) * u_edgeFade));
var u_topClay: f32 = (((u_fbm2(((u_xz * 2.6f) + vec2f((-3.1f), 1.7f))) - 0.5f) * 0.0045f) * u_edgeFade);
return (u_h + u_topClay);
}
fn u_mapBlock(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_pile: f32 = u_pileupHeight((u_p).xz);
var u_topWeight: f32 = st__smoothstep_f32(0.18f, (u_BLOCK_HEIGHT - 0.05f), (u_p).y);
var u_q: vec3f = u_p;
u_q.y = (u_q.y - (u_pile * u_topWeight));
var u_boxCenter: vec3f = vec3f(0.0f, (u_BLOCK_HEIGHT * 0.5f), 0.0f);
var u_boxHalf: vec3f = vec3f(u_BLOCK_HALF_XZ, (u_BLOCK_HEIGHT * 0.5f), u_BLOCK_HALF_XZ);
var u_dBox: f32 = u_sdRoundedBox((u_q - u_boxCenter), u_boxHalf, u_BLOCK_ROUND);
var u_r: f32 = length((u_p).xz);
var u_craterExclusion: f32 = st__smoothstep_f32((u_CONTACT_R - 0.04f), (u_CONTACT_R + 0.05f), u_r);
var u_grain: f32 = (((u_noise3((u_p * 26.0f)) - 0.5f) * 0.0014f) * u_craterExclusion);
var u_dDeformed: f32 = ((u_dBox + u_grain) * 0.74f);
var u_craterCenter: vec3f = vec3f(0.0f, u_BALL_Y_SEATED, 0.0f);
var u_dCrater: f32 = (length((u_p - u_craterCenter)) - (u_BALL_RADIUS + 0.003f));
var u_dSpecimen: f32 = u_opSmoothSubtraction(u_dCrater, u_dDeformed, 0.036f);
return u_dSpecimen;
}
fn u_mapSphere(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_ballCenter: vec3f = vec3f(0.0f, u_getBallCenterY(), 0.0f);
return (length((u_p - u_ballCenter)) - u_BALL_RADIUS);
}
fn u_mapHero(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
return min(u_mapBlock(u_p), u_mapSphere(u_p));
}
fn u_heroMaterial(st__a0: vec3f) -> i32 {
var u_p: vec3f = st__a0;
var u_dB: f32 = u_mapBlock(u_p);
var u_dS: f32 = u_mapSphere(u_p);
return select(u_MAT_BLOCK, u_MAT_SPHERE, (u_dS < u_dB));
}
fn u_calcNormalHero(st__a0: vec3f) -> vec3f {
var u_p: vec3f = st__a0;
const u_k: vec2f = vec2f(1.0f, (-1.0f));
const u_h: f32 = 0.00075f;
return normalize((((((u_k).xyy * u_mapHero((u_p + ((u_k).xyy * st__rt_f32(u_h))))) + ((u_k).yyx * u_mapHero((u_p + ((u_k).yyx * st__rt_f32(u_h)))))) + ((u_k).yxy * u_mapHero((u_p + ((u_k).yxy * st__rt_f32(u_h)))))) + ((u_k).xxx * u_mapHero((u_p + ((u_k).xxx * st__rt_f32(u_h)))))));
}
fn u_softShadowHero(st__a0: vec3f, st__a1: vec3f, st__a2: f32, st__a3: f32) -> f32 {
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
var u_h: f32 = (0.022f + (0.085f * f32(u_i)));
var u_sp: vec3f = (u_p + (u_n * u_h));
var u_d: f32 = min(u_mapHero(u_sp), (u_sp).y);
u_occ = (u_occ + ((u_h - u_d) * u_sca));
u_sca = (u_sca * 0.72f);
}
}
continuing {
u_i = (u_i + 1i);
}
}
}
return min(max((1.0f - (2.35f * u_occ)), 0.14f), 1.0f);
}
fn u_softboxMask(st__a0: vec3f, st__a1: vec3f, st__a2: vec3f, st__a3: vec2f, st__a4: f32) -> f32 {
var u_rd: vec3f = st__a0;
var u_centerDir: vec3f = st__a1;
var u_upHint: vec3f = st__a2;
var u_halfSize: vec2f = st__a3;
var u_edgeSoft: f32 = st__a4;
var u_f: vec3f = normalize(u_centerDir);
var u_r: vec3f = normalize(cross(u_upHint, u_f));
var u_u: vec3f = cross(u_f, u_r);
var u_d: f32 = dot(u_rd, u_f);
if ((u_d <= 0.05f)) {
return 0.0f;
}
var u_uv: vec2f = (vec2f(dot(u_rd, u_r), dot(u_rd, u_u)) / u_d);
var u_dist: vec2f = (abs(u_uv) - u_halfSize);
var u_box: f32 = (length(max(u_dist, vec2f(0.0f))) + min(max((u_dist).x, (u_dist).y), 0.0f));
return (1.0f - st__smoothstep_f32((-u_edgeSoft), u_edgeSoft, u_box));
}
fn u_evalStudioEnv(st__a0: vec3f, st__a1: i32) -> vec3f {
var u_rd: vec3f = st__a0;
var u_lightMode: i32 = st__a1;
var u_d: vec3f = normalize(u_rd);
var u_up: f32 = min(max((u_d).y, (-1.0f)), 1.0f);
var u_domeLow: vec3f = vec3f(0.075f, 0.078f, 0.085f);
var u_domeMid: vec3f = vec3f(0.135f, 0.140f, 0.152f);
var u_domeHigh: vec3f = vec3f(0.095f, 0.102f, 0.115f);
var u_col: vec3f = mix(u_domeLow, u_domeMid, vec3f(st__smoothstep_f32((-0.15f), 0.25f, u_up)));
u_col = mix(u_col, u_domeHigh, vec3f(st__smoothstep_f32(0.25f, 0.85f, u_up)));
var u_floorBounce: vec3f = vec3f(0.085f, 0.082f, 0.080f);
u_col = mix(u_floorBounce, u_col, vec3f(st__smoothstep_f32((-0.08f), 0.06f, u_up)));
if ((u_lightMode == 0i)) {
{
var u_sbKey: f32 = u_softboxMask(u_d, vec3f((-0.62f), 0.62f, 0.48f), vec3f(0.0f, 1.0f, 0.0f), vec2f(0.46f, 0.34f), 0.09f);
var u_sbRim: f32 = u_softboxMask(u_d, vec3f(0.72f, 0.42f, (-0.55f)), vec3f(0.0f, 1.0f, 0.0f), vec2f(0.32f, 0.50f), 0.08f);
var u_sbTop: f32 = u_softboxMask(u_d, vec3f(0.05f, 0.96f, 0.22f), vec3f(0.0f, 0.0f, 1.0f), vec2f(0.60f, 0.18f), 0.08f);
var u_sbFill: f32 = u_softboxMask(u_d, vec3f(0.68f, 0.26f, 0.68f), vec3f(0.0f, 1.0f, 0.0f), vec2f(0.38f, 0.24f), 0.14f);
u_col = (u_col + (u_sbKey * vec3f(2.85f, 2.72f, 2.52f)));
u_col = (u_col + (u_sbRim * vec3f(1.65f, 1.85f, 2.15f)));
u_col = (u_col + (u_sbTop * vec3f(1.95f, 1.98f, 2.02f)));
u_col = (u_col + (u_sbFill * vec3f(0.42f, 0.46f, 0.52f)));
var u_nf1: f32 = u_softboxMask(u_d, vec3f(0.35f, 0.22f, 0.91f), vec3f(0.0f, 1.0f, 0.0f), vec2f(0.24f, 0.48f), 0.05f);
var u_nf2: f32 = u_softboxMask(u_d, vec3f((-0.88f), 0.18f, (-0.44f)), vec3f(0.0f, 1.0f, 0.0f), vec2f(0.34f, 0.52f), 0.06f);
u_col = (u_col * (1.0f - (0.84f * u_nf1)));
u_col = (u_col * (1.0f - (0.86f * u_nf2)));
}
} else {
if ((u_lightMode == 1i)) {
{
var u_sbKey: f32 = u_softboxMask(u_d, vec3f((-0.62f), 0.62f, 0.48f), vec3f(0.0f, 1.0f, 0.0f), vec2f(0.46f, 0.34f), 0.09f);
var u_sbRim: f32 = u_softboxMask(u_d, vec3f(0.72f, 0.42f, (-0.55f)), vec3f(0.0f, 1.0f, 0.0f), vec2f(0.32f, 0.50f), 0.08f);
var u_sbTop: f32 = u_softboxMask(u_d, vec3f(0.05f, 0.96f, 0.22f), vec3f(0.0f, 0.0f, 1.0f), vec2f(0.60f, 0.18f), 0.08f);
var u_nf1: f32 = u_softboxMask(u_d, vec3f(0.35f, 0.22f, 0.91f), vec3f(0.0f, 1.0f, 0.0f), vec2f(0.24f, 0.48f), 0.05f);
var u_nf2: f32 = u_softboxMask(u_d, vec3f((-0.88f), 0.18f, (-0.44f)), vec3f(0.0f, 1.0f, 0.0f), vec2f(0.34f, 0.52f), 0.06f);
u_col = vec3f(dot(u_col, vec3f(0.299f, 0.587f, 0.114f)));
u_col = (u_col + vec3f((((u_sbKey * 2.65f) + (u_sbRim * 1.75f)) + (u_sbTop * 1.85f))));
u_col = (u_col * (1.0f - (0.84f * u_nf1)));
u_col = (u_col * (1.0f - (0.86f * u_nf2)));
}
} else {
if ((u_lightMode == 2i)) {
{
var u_sbRake: f32 = u_softboxMask(u_d, vec3f((-0.94f), 0.23f, 0.24f), vec3f(0.0f, 1.0f, 0.0f), vec2f(0.26f, 0.18f), 0.06f);
var u_sbBack: f32 = u_softboxMask(u_d, vec3f(0.80f, 0.28f, (-0.52f)), vec3f(0.0f, 1.0f, 0.0f), vec2f(0.30f, 0.34f), 0.10f);
var u_sbTop: f32 = u_softboxMask(u_d, vec3f(0.00f, 0.98f, 0.15f), vec3f(0.0f, 0.0f, 1.0f), vec2f(0.42f, 0.12f), 0.09f);
var u_nf1: f32 = u_softboxMask(u_d, vec3f(0.15f, 0.35f, 0.92f), vec3f(0.0f, 1.0f, 0.0f), vec2f(0.36f, 0.48f), 0.06f);
u_col = (u_col * 0.72f);
u_col = (u_col + (u_sbRake * vec3f(3.35f, 3.00f, 2.55f)));
u_col = (u_col + (u_sbBack * vec3f(1.10f, 1.25f, 1.50f)));
u_col = (u_col + (u_sbTop * vec3f(0.85f, 0.88f, 0.94f)));
u_col = (u_col * (1.0f - (0.85f * u_nf1)));
}
} else {
{
var u_sbBack: f32 = u_softboxMask(u_d, vec3f((-0.22f), 0.48f, (-0.85f)), vec3f(0.0f, 1.0f, 0.0f), vec2f(0.65f, 0.44f), 0.10f);
var u_sbSide: f32 = u_softboxMask(u_d, vec3f(0.82f, 0.34f, (-0.46f)), vec3f(0.0f, 1.0f, 0.0f), vec2f(0.28f, 0.42f), 0.08f);
var u_sbFill: f32 = u_softboxMask(u_d, vec3f(0.32f, 0.32f, 0.89f), vec3f(0.0f, 1.0f, 0.0f), vec2f(0.36f, 0.22f), 0.14f);
var u_nf1: f32 = u_softboxMask(u_d, vec3f((-0.78f), 0.25f, 0.56f), vec3f(0.0f, 1.0f, 0.0f), vec2f(0.34f, 0.52f), 0.06f);
u_col = (u_col * 0.78f);
u_col = (u_col + (u_sbBack * vec3f(3.40f, 3.28f, 3.05f)));
u_col = (u_col + (u_sbSide * vec3f(1.65f, 1.82f, 2.05f)));
u_col = (u_col + (u_sbFill * vec3f(0.62f, 0.66f, 0.74f)));
u_col = (u_col * (1.0f - (0.84f * u_nf1)));
}
}
}
}
return u_col;
}
fn u_D_GGX(st__a0: f32, st__a1: f32) -> f32 {
var u_NoH: f32 = st__a0;
var u_rough: f32 = st__a1;
var u_a: f32 = (u_rough * u_rough);
var u_a2: f32 = (u_a * u_a);
var u_d: f32 = (((u_NoH * u_NoH) * (u_a2 - 1.0f)) + 1.0f);
return (u_a2 / max(((u_PI * u_d) * u_d), 1e-5f));
}
fn u_G_Smith(st__a0: f32, st__a1: f32, st__a2: f32) -> f32 {
var u_NoV: f32 = st__a0;
var u_NoL: f32 = st__a1;
var u_rough: f32 = st__a2;
var u_r: f32 = (u_rough + 1.0f);
var u_k: f32 = ((u_r * u_r) * 0.125f);
var u_gv: f32 = (u_NoV / ((u_NoV * (1.0f - u_k)) + u_k));
var u_gl: f32 = (u_NoL / ((u_NoL * (1.0f - u_k)) + u_k));
return (u_gv * u_gl);
}
fn u_F_Schlick(st__a0: f32, st__a1: vec3f) -> vec3f {
var u_cosTheta: f32 = st__a0;
var u_F0: vec3f = st__a1;
return (u_F0 + ((1.0f - u_F0) * pow(min(max((1.0f - u_cosTheta), 0.0f), 1.0f), 5.0f)));
}
fn u_F_SchlickRough(st__a0: f32, st__a1: vec3f, st__a2: f32) -> vec3f {
var u_cosTheta: f32 = st__a0;
var u_F0: vec3f = st__a1;
var u_rough: f32 = st__a2;
return (u_F0 + ((max(vec3f((1.0f - u_rough)), u_F0) - u_F0) * pow(min(max((1.0f - u_cosTheta), 0.0f), 1.0f), 5.0f)));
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
var u_NoV: f32 = max(dot(u_N, u_V), 1e-4f);
var u_H: vec3f = normalize((u_V + u_L));
var u_NoH: f32 = max(dot(u_N, u_H), 0.0f);
var u_VoH: f32 = max(dot(u_V, u_H), 0.0f);
var u_D: f32 = u_D_GGX(u_NoH, u_rough);
var u_G: f32 = u_G_Smith(u_NoV, u_NoL, u_rough);
var u_F: vec3f = u_F_Schlick(u_VoH, u_F0);
var u_spec: vec3f = (((u_D * u_G) * u_F) / max(((4.0f * u_NoV) * u_NoL), 1e-4f));
var u_kD: vec3f = ((1.0f - u_F) * (1.0f - u_metallic));
var u_diff: vec3f = ((u_kD * u_albedo) / u_PI);
return (((u_diff + u_spec) * u_lightCol) * u_NoL);
}
fn u_sampleStudioIBL(st__a0: vec3f, st__a1: f32, st__a2: i32) -> vec3f {
var u_R: vec3f = st__a0;
var u_rough: f32 = st__a1;
var u_lightMode: i32 = st__a2;
var u_sharp: vec3f = u_evalStudioEnv(u_R, u_lightMode);
if ((u_rough < 0.08f)) {
return u_sharp;
}
var u_up: vec3f = select(vec3f(1.0f, 0.0f, 0.0f), vec3f(0.0f, 1.0f, 0.0f), (abs((u_R).y) < 0.9f));
var u_T: vec3f = normalize(cross(u_up, u_R));
var u_B: vec3f = cross(u_R, u_T);
var u_spread: f32 = ((u_rough * u_rough) * 0.65f);
var u_blurred: vec3f = (u_sharp * 0.28f);
u_blurred = (u_blurred + (u_evalStudioEnv(normalize((u_R + (u_T * u_spread))), u_lightMode) * 0.18f));
u_blurred = (u_blurred + (u_evalStudioEnv(normalize((u_R - (u_T * u_spread))), u_lightMode) * 0.18f));
u_blurred = (u_blurred + (u_evalStudioEnv(normalize((u_R + (u_B * u_spread))), u_lightMode) * 0.18f));
u_blurred = (u_blurred + (u_evalStudioEnv(normalize((u_R - (u_B * u_spread))), u_lightMode) * 0.18f));
return mix(u_sharp, u_blurred, vec3f(st__smoothstep_f32(0.06f, 0.45f, u_rough)));
}
fn u_getBlockMaterial(st__a0: vec3f, st__a1: vec3f, u_albedo: ptr<function, vec3f>, u_metallic: ptr<function, f32>, u_rough: ptr<function, f32>, u_F0: ptr<function, vec3f>, u_Nmod: ptr<function, vec3f>) {
var u_p: vec3f = st__a0;
var u_N: vec3f = st__a1;
var u_r: f32 = length((u_p).xz);
var u_craterCenter: vec3f = vec3f(0.0f, u_BALL_Y_SEATED, 0.0f);
var u_distToCrater: f32 = abs((length((u_p - u_craterCenter)) - (u_BALL_RADIUS + 0.003f)));
var u_inCrater: f32 = (((1.0f - st__smoothstep_f32(0.012f, 0.055f, u_distToCrater)) * (1.0f - st__smoothstep_f32((u_CONTACT_R - 0.01f), (u_CONTACT_R + 0.045f), u_r))) * st__smoothstep_f32(0.32f, 0.42f, (u_p).y));
var u_onRim: f32 = ((st__smoothstep_f32((u_CONTACT_R - 0.02f), (u_CONTACT_R + 0.05f), u_r) * (1.0f - st__smoothstep_f32(0.75f, 1.05f, u_r))) * st__smoothstep_f32(0.58f, 0.71f, (u_p).y));
var u_stretch: f32 = u_radialStretchPattern((u_p).xz);
var u_mottle: f32 = u_fbm3((u_p * 3.4f));
var u_fineGrain: f32 = u_noise3((u_p * 42.0f));
var u_microSpeck: f32 = u_noise3((u_p * 95.0f));
var u_clayBase: vec3f = vec3f(0.54f, 0.235f, 0.135f);
var u_clayWarm: vec3f = vec3f(0.64f, 0.305f, 0.175f);
var u_clayStain: vec3f = vec3f(0.45f, 0.190f, 0.110f);
var u_clayStretch: vec3f = vec3f(0.69f, 0.365f, 0.225f);
(*u_albedo) = mix(u_clayBase, u_clayWarm, vec3f(st__smoothstep_f32(0.28f, 0.74f, u_mottle)));
(*u_albedo) = mix((*u_albedo), u_clayStain, vec3f((st__smoothstep_f32(0.62f, 0.92f, u_fineGrain) * 0.22f)));
(*u_albedo) = mix((*u_albedo), u_clayStretch, vec3f(min(max(((u_stretch * 0.58f) + (u_onRim * 0.12f)), 0.0f), 0.72f)));
var u_craterCol: vec3f = vec3f(0.48f, 0.205f, 0.118f);
(*u_albedo) = mix((*u_albedo), u_craterCol, vec3f((u_inCrater * 0.78f)));
var u_edgeProx: f32 = st__smoothstep_f32((u_BLOCK_HALF_XZ - 0.09f), (u_BLOCK_HALF_XZ + 0.01f), max(abs((u_p).x), abs((u_p).z)));
(*u_albedo) = ((*u_albedo) * (1.0f + ((0.06f * u_edgeProx) * st__smoothstep_f32(0.55f, 0.72f, (u_p).y))));
(*u_metallic) = mix(0.06f, 0.26f, u_inCrater);
(*u_rough) = mix(0.62f, 0.70f, ((u_fineGrain * 0.6f) + (u_stretch * 0.4f)));
(*u_rough) = mix((*u_rough), (0.22f + (0.05f * u_microSpeck)), u_inCrater);
var u_gN: vec3f = vec3f((u_noise3(((u_p * 36.0f) + vec3f(1.7f, 0.0f, 0.0f))) - 0.5f), (u_noise3(((u_p * 36.0f) + vec3f(0.0f, 2.3f, 0.0f))) - 0.5f), (u_noise3(((u_p * 36.0f) + vec3f(0.0f, 0.0f, 3.1f))) - 0.5f));
var u_grainAmp: f32 = mix(0.032f, 0.006f, u_inCrater);
var u_ringWave: f32 = (((sin((u_r * 92.0f)) * 0.010f) * u_inCrater) * st__smoothstep_f32(0.08f, 0.46f, u_r));
var u_radDir: vec3f = (vec3f((u_p).x, 0.0f, (u_p).z) / max(u_r, 1e-4f));
(*u_Nmod) = normalize(((u_N + (u_gN * u_grainAmp)) + (u_radDir * u_ringWave)));
var u_F0_dielectric: vec3f = vec3f(0.045f);
var u_F0_copper: vec3f = vec3f(0.84f, 0.52f, 0.36f);
(*u_F0) = mix(u_F0_dielectric, u_F0_copper, vec3f((*u_metallic)));
}
fn u_traceSphereReflection(st__a0: vec3f, st__a1: vec3f, st__a2: i32) -> vec3f {
var u_ro: vec3f = st__a0;
var u_rd: vec3f = st__a1;
var u_lightMode: i32 = st__a2;
var u_t: f32 = 0.015f;
var u_tMax: f32 = 6.5f;
var u_hit: bool = false;
var u_hitBench: bool = false;
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 36i))) { break; }
{
{
var u_p: vec3f = (u_ro + (u_rd * u_t));
var u_dBlock: f32 = u_mapBlock(u_p);
var u_dBench: f32 = (u_p).y;
var u_d: f32 = min(u_dBlock, u_dBench);
if ((u_d < 0.0025f)) {
{
u_hit = true;
u_hitBench = (u_dBench <= (u_dBlock + 0.001f));
break;
}
}
u_t = (u_t + max(u_d, 0.012f));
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
if ((!u_hit)) {
{
return u_evalStudioEnv(u_rd, u_lightMode);
}
}
var u_p: vec3f = (u_ro + (u_rd * u_t));
var u_col: vec3f;
if (u_hitBench) {
{
var u_dist: f32 = length((u_p).xz);
var u_benchAlb: vec3f = (vec3f(0.20f, 0.205f, 0.215f) * mix(1.0f, 0.65f, st__smoothstep_f32(1.2f, 5.5f, u_dist)));
var u_sh: f32 = u_softShadowHero((u_p + vec3f(0.0f, 0.014f, 0.0f)), normalize(vec3f((-0.62f), 0.65f, 0.48f)), 4.0f, 8.0f);
u_col = (u_benchAlb * (0.28f + (0.72f * u_sh)));
}
} else {
{
var u_N: vec3f = u_calcNormalHero(u_p);
var u_alb: vec3f;
var u_F0: vec3f;
var u_Nmod: vec3f;
var u_met: f32;
var u_rough: f32;
var st__t0: vec3f = u_alb;
var st__t1: f32 = u_met;
var st__t2: f32 = u_rough;
var st__t3: vec3f = u_F0;
var st__t4: vec3f = u_Nmod;
u_getBlockMaterial(u_p, u_N, &st__t0, &st__t1, &st__t2, &st__t3, &st__t4);
u_alb = st__t0;
u_met = st__t1;
u_rough = st__t2;
u_F0 = st__t3;
u_Nmod = st__t4;
var u_L: vec3f = normalize(vec3f((-0.62f), 0.65f, 0.48f));
var u_ndl: f32 = max(dot(u_Nmod, u_L), 0.0f);
var u_ao: f32 = u_calcAO(u_p, u_Nmod);
u_col = (u_alb * ((0.24f * u_ao) + ((0.95f * u_ndl) * (0.35f + (0.65f * u_ao)))));
var u_H: vec3f = normalize((u_L - u_rd));
u_col = (u_col + ((vec3f(0.25f) * pow(max(dot(u_Nmod, u_H), 0.0f), 24.0f)) * (1.0f - u_rough)));
}
}
if ((u_lightMode == 1i)) {
{
u_col = vec3f(dot(u_col, vec3f(0.299f, 0.587f, 0.114f)));
}
}
return u_col;
}
fn u_getLightRig(st__a0: i32, u_keyDir: ptr<function, vec3f>, u_keyCol: ptr<function, vec3f>, u_fillDir: ptr<function, vec3f>, u_fillCol: ptr<function, vec3f>, u_rimDir: ptr<function, vec3f>, u_rimCol: ptr<function, vec3f>) {
var u_lightMode: i32 = st__a0;
if ((u_lightMode == 0i)) {
{
(*u_keyDir) = normalize(vec3f((-0.62f), 0.64f, 0.46f));
(*u_keyCol) = vec3f(2.55f, 2.42f, 2.24f);
(*u_fillDir) = normalize(vec3f(0.68f, 0.36f, 0.64f));
(*u_fillCol) = vec3f(0.52f, 0.58f, 0.68f);
(*u_rimDir) = normalize(vec3f(0.70f, 0.44f, (-0.56f)));
(*u_rimCol) = vec3f(1.15f, 1.30f, 1.52f);
}
} else {
if ((u_lightMode == 1i)) {
{
(*u_keyDir) = normalize(vec3f((-0.62f), 0.64f, 0.46f));
(*u_keyCol) = vec3f(2.40f);
(*u_fillDir) = normalize(vec3f(0.68f, 0.36f, 0.64f));
(*u_fillCol) = vec3f(0.56f);
(*u_rimDir) = normalize(vec3f(0.70f, 0.44f, (-0.56f)));
(*u_rimCol) = vec3f(1.22f);
}
} else {
if ((u_lightMode == 2i)) {
{
(*u_keyDir) = normalize(vec3f((-0.94f), 0.24f, 0.25f));
(*u_keyCol) = vec3f(3.15f, 2.82f, 2.38f);
(*u_fillDir) = normalize(vec3f(0.55f, 0.62f, 0.55f));
(*u_fillCol) = vec3f(0.38f, 0.42f, 0.48f);
(*u_rimDir) = normalize(vec3f(0.80f, 0.30f, (-0.52f)));
(*u_rimCol) = vec3f(0.95f, 1.10f, 1.32f);
}
} else {
{
(*u_keyDir) = normalize(vec3f((-0.22f), 0.50f, (-0.84f)));
(*u_keyCol) = vec3f(3.10f, 2.98f, 2.76f);
(*u_fillDir) = normalize(vec3f(0.35f, 0.42f, 0.84f));
(*u_fillCol) = vec3f(0.68f, 0.72f, 0.80f);
(*u_rimDir) = normalize(vec3f(0.80f, 0.36f, (-0.48f)));
(*u_rimCol) = vec3f(1.35f, 1.50f, 1.72f);
}
}
}
}
}
fn u_shadeSurface(st__a0: vec3f, st__a1: vec3f, st__a2: bool, st__a3: i32) -> vec3f {
var u_p: vec3f = st__a0;
var u_V: vec3f = st__a1;
var u_isBench: bool = st__a2;
var u_lightMode: i32 = st__a3;
var u_keyDir: vec3f;
var u_keyCol: vec3f;
var u_fillDir: vec3f;
var u_fillCol: vec3f;
var u_rimDir: vec3f;
var u_rimCol: vec3f;
var st__t5: vec3f = u_keyDir;
var st__t6: vec3f = u_keyCol;
var st__t7: vec3f = u_fillDir;
var st__t8: vec3f = u_fillCol;
var st__t9: vec3f = u_rimDir;
var st__t10: vec3f = u_rimCol;
u_getLightRig(u_lightMode, &st__t5, &st__t6, &st__t7, &st__t8, &st__t9, &st__t10);
u_keyDir = st__t5;
u_keyCol = st__t6;
u_fillDir = st__t7;
u_fillCol = st__t8;
u_rimDir = st__t9;
u_rimCol = st__t10;
var u_N: vec3f;
var u_albedo: vec3f;
var u_metallic: f32;
var u_rough: f32;
var u_F0: vec3f;
var u_matId: i32 = u_MAT_BENCH;
if (u_isBench) {
{
u_N = vec3f(0.0f, 1.0f, 0.0f);
var u_dist: f32 = length((u_p).xz);
var u_benchGrain: f32 = ((u_fbm2(((u_p).xz * 4.2f)) * 0.025f) + (u_noise2(((u_p).xz * 24.0f)) * 0.012f));
u_albedo = (vec3f(0.225f, 0.230f, 0.242f) + vec3f((u_benchGrain - 0.018f)));
u_albedo = (u_albedo * mix(1.0f, 0.64f, st__smoothstep_f32(1.6f, 8.5f, u_dist)));
u_metallic = 0.0f;
u_rough = 0.74f;
u_F0 = vec3f(0.04f);
}
} else {
{
u_N = u_calcNormalHero(u_p);
u_matId = u_heroMaterial(u_p);
if ((u_matId == u_MAT_SPHERE)) {
{
u_albedo = vec3f(0.02f);
u_metallic = 1.0f;
var u_microPolish: f32 = u_noise3((u_p * 34.0f));
u_rough = (0.040f + (0.022f * u_microPolish));
u_F0 = vec3f(0.75f, 0.77f, 0.81f);
}
} else {
{
var u_Nmod: vec3f;
var st__t11: vec3f = u_albedo;
var st__t12: f32 = u_metallic;
var st__t13: f32 = u_rough;
var st__t14: vec3f = u_F0;
var st__t15: vec3f = u_Nmod;
u_getBlockMaterial(u_p, u_N, &st__t11, &st__t12, &st__t13, &st__t14, &st__t15);
u_albedo = st__t11;
u_metallic = st__t12;
u_rough = st__t13;
u_F0 = st__t14;
u_Nmod = st__t15;
u_N = u_Nmod;
}
}
}
}
if ((u_lightMode == 1i)) {
{
var u_lumA: f32 = dot(u_albedo, vec3f(0.299f, 0.587f, 0.114f));
u_albedo = vec3f(u_lumA);
var u_lumF: f32 = dot(u_F0, vec3f(0.299f, 0.587f, 0.114f));
u_F0 = vec3f(u_lumF);
}
}
var u_shOrigin: vec3f = (u_p + (u_N * 0.014f));
var u_kShadow: f32 = select(7.5f, 10.0f, (u_lightMode == 2i));
var u_shKey: f32 = u_softShadowHero(u_shOrigin, u_keyDir, 6.0f, u_kShadow);
var u_shRim: f32 = u_softShadowHero(u_shOrigin, u_rimDir, 5.5f, 6.0f);
var u_ao: f32 = u_calcAO(u_p, u_N);
if (u_isBench) {
{
var u_dFoot: vec2f = (abs((u_p).xz) - vec2f((u_BLOCK_HALF_XZ - 0.02f)));
var u_footDist: f32 = length(max(u_dFoot, vec2f(0.0f)));
var u_contactAO: f32 = mix(0.32f, 1.0f, st__smoothstep_f32(0.0f, 0.32f, u_footDist));
u_ao = min(u_ao, u_contactAO);
}
}
var u_col: vec3f = vec3f(0.0f);
u_col = (u_col + (u_evalDirectLight(u_N, u_V, u_keyDir, u_keyCol, u_albedo, u_metallic, u_rough, u_F0) * u_shKey));
u_col = (u_col + (u_evalDirectLight(u_N, u_V, u_fillDir, u_fillCol, u_albedo, u_metallic, u_rough, u_F0) * (0.45f + (0.55f * u_ao))));
u_col = (u_col + (u_evalDirectLight(u_N, u_V, u_rimDir, u_rimCol, u_albedo, u_metallic, u_rough, u_F0) * u_shRim));
var u_R: vec3f = reflect((-u_V), u_N);
var u_NoV: f32 = max(dot(u_N, u_V), 1e-4f);
var u_F_ibl: vec3f = u_F_SchlickRough(u_NoV, u_F0, u_rough);
var u_kD_ibl: vec3f = ((1.0f - u_F_ibl) * (1.0f - u_metallic));
var u_irrUp: vec3f = u_evalStudioEnv(normalize((u_N + vec3f(0.0f, 0.35f, 0.0f))), u_lightMode);
var u_irrSide: vec3f = u_evalStudioEnv(normalize(vec3f((u_N).x, 0.18f, (u_N).z)), u_lightMode);
var u_diffuseIBL: vec3f = ((((((u_irrUp * 0.55f) + (u_irrSide * 0.45f)) * 0.24f) * u_kD_ibl) * u_albedo) * u_ao);
var u_specEnv: vec3f;
if ((u_matId == u_MAT_SPHERE)) {
{
u_specEnv = u_traceSphereReflection((u_p + (u_N * 0.008f)), u_R, u_lightMode);
var u_envOcc: f32 = mix(0.42f, 1.0f, u_ao);
u_col = (u_col + ((u_specEnv * u_F_ibl) * u_envOcc));
}
} else {
{
u_specEnv = u_sampleStudioIBL(u_R, u_rough, u_lightMode);
u_col = (u_col + (u_diffuseIBL + ((u_specEnv * u_F_ibl) * (0.42f + (0.58f * u_ao)))));
}
}
if ((u_lightMode != 1i)) {
{
if (u_isBench) {
{
var u_nearBlock: f32 = (1.0f - st__smoothstep_f32(1.10f, 1.75f, max(abs((u_p).x), abs((u_p).z))));
u_col = (u_col + ((vec3f(0.024f, 0.010f, 0.005f) * u_nearBlock) * u_shKey));
}
} else {
if ((u_matId == u_MAT_BLOCK)) {
{
var u_r: f32 = length((u_p).xz);
var u_craterBounce: f32 = ((1.0f - st__smoothstep_f32(0.0f, (u_CONTACT_R + 0.05f), u_r)) * st__smoothstep_f32(0.35f, 0.68f, (u_p).y));
u_col = (u_col + ((vec3f(0.030f, 0.011f, 0.005f) * u_craterBounce) * (1.0f - (u_ao * 0.5f))));
}
}
}
}
}
return u_col;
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
fn u_setupCamera(u_ro: ptr<function, vec3f>, u_ta: ptr<function, vec3f>, u_fl: ptr<function, f32>) {
var u_lift: f32 = u_getLift();
var u_tLive: f32 = (0.00001f * sin(u_iTime));
if ((u_uCamMode == 1i)) {
{
(*u_ta) = vec3f(0.24f, mix(0.75f, 0.72f, u_lift), 0.28f);
(*u_ro) = vec3f(1.38f, (mix(1.48f, 1.62f, u_lift) + u_tLive), 1.66f);
(*u_fl) = 2.65f;
}
} else {
{
(*u_ta) = vec3f(0.0f, mix(0.76f, 0.96f, u_lift), 0.0f);
(*u_ro) = vec3f(2.85f, (mix(2.38f, 2.74f, u_lift) + u_tLive), 3.35f);
(*u_fl) = 2.15f;
}
}
}
fn u_main() {
var u_uv: vec2f = (((st__fragCoord).xy - (0.5f * ((u_iResolution).xy).xy)) / ((u_iResolution).xy).y);
var u_ro: vec3f;
var u_ta: vec3f;
var u_fl: f32;
var st__t16: vec3f = u_ro;
var st__t17: vec3f = u_ta;
var st__t18: f32 = u_fl;
u_setupCamera(&st__t16, &st__t17, &st__t18);
u_ro = st__t16;
u_ta = st__t17;
u_fl = st__t18;
var u_cw: vec3f = normalize((u_ta - u_ro));
var u_cu: vec3f = normalize(cross(u_cw, vec3f(0.0f, 1.0f, 0.0f)));
var u_cv: vec3f = cross(u_cu, u_cw);
var u_rd: vec3f = normalize(((((u_uv).x * u_cu) + ((u_uv).y * u_cv)) + (u_fl * u_cw)));
var u_t: f32 = 0.0f;
var u_tMax: f32 = 24.0f;
var u_hit: bool = false;
var u_isBench: bool = false;
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 128i))) { break; }
{
{
var u_p: vec3f = (u_ro + (u_rd * u_t));
var u_dHero: f32 = u_mapHero(u_p);
var u_dBench: f32 = (u_p).y;
var u_d: f32 = min(u_dHero, u_dBench);
if ((u_d < 0.00075f)) {
{
u_hit = true;
u_isBench = ((u_p).y <= (u_dHero + 0.001f));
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
u_col = u_shadeSurface(u_p, (-u_rd), u_isBench, u_uLightMode);
if (u_isBench) {
{
var u_fog: f32 = (1.0f - exp((((-0.0095f) * u_t) * u_t)));
var u_bgCol: vec3f = (u_evalStudioEnv(vec3f((u_rd).x, max((u_rd).y, 0.02f), (u_rd).z), u_uLightMode) * 0.45f);
if ((u_uLightMode == 1i)) {
{
u_bgCol = vec3f(dot(u_bgCol, vec3f(0.299f, 0.587f, 0.114f)));
}
}
u_col = mix(u_col, u_bgCol, vec3f(min(max(u_fog, 0.0f), 1.0f)));
}
}
}
} else {
{
u_col = (u_evalStudioEnv(u_rd, u_uLightMode) * 0.45f);
if ((u_uLightMode == 1i)) {
{
u_col = vec3f(dot(u_col, vec3f(0.299f, 0.587f, 0.114f)));
}
}
}
}
var u_exposure: f32 = select(1.02f, 0.96f, (u_uLightMode == 2i));
u_col = (u_col * u_exposure);
u_col = u_acesFilm(u_col);
var u_q: vec2f = ((st__fragCoord).xy / ((u_iResolution).xy).xy);
var u_vig: f32 = (0.88f + (0.12f * pow(((((16.0f * (u_q).x) * (u_q).y) * (1.0f - (u_q).x)) * (1.0f - (u_q).y)), 0.18f)));
u_col = (u_col * u_vig);
u_col = min(max(u_col, vec3f(0.006f)), vec3f(0.96f));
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
