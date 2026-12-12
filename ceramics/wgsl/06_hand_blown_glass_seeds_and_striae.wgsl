// Ported from ceramics/lib/06_hand_blown_glass_seeds_and_striae.glsl with glsl-to-wgsl (naga-backed)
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
const u_IOR: f32 = 1.52f;
const u_GLASS_CENTER: vec3f = vec3f(0.0f, 0.31f, 0.0f);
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
var u_z: f32 = st__a0;
var u_x: f32 = st__a1;
return select(0.0f, atan2(u_z, u_x), ((abs(u_x) + abs(u_z)) > 1e-6f));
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
u_p = fract((u_p * vec3f(0.1031f, 0.1030f, 0.0973f)));
u_p = (u_p + dot(u_p, ((u_p).yzx + 33.33f)));
return fract((((u_p).x + (u_p).y) * (u_p).z));
}
fn u_hash33(st__a0: vec3f) -> vec3f {
var u_p: vec3f = st__a0;
u_p = fract((u_p * vec3f(0.1031f, 0.1030f, 0.0973f)));
u_p = (u_p + dot(u_p, ((u_p).yxz + 33.33f)));
return fract((((u_p).xxy + (u_p).yxx) * (u_p).zyx));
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
fn u_vnoise3(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_i: vec3f = floor(u_p);
var u_f: vec3f = (u_p - u_i);
u_f = ((u_f * u_f) * (3.0f - (2.0f * u_f)));
var u_n000: f32 = u_hash31((u_i + vec3f(0.0f, 0.0f, 0.0f)));
var u_n100: f32 = u_hash31((u_i + vec3f(1.0f, 0.0f, 0.0f)));
var u_n010: f32 = u_hash31((u_i + vec3f(0.0f, 1.0f, 0.0f)));
var u_n110: f32 = u_hash31((u_i + vec3f(1.0f, 1.0f, 0.0f)));
var u_n001: f32 = u_hash31((u_i + vec3f(0.0f, 0.0f, 1.0f)));
var u_n101: f32 = u_hash31((u_i + vec3f(1.0f, 0.0f, 1.0f)));
var u_n011: f32 = u_hash31((u_i + vec3f(0.0f, 1.0f, 1.0f)));
var u_n111: f32 = u_hash31((u_i + vec3f(1.0f, 1.0f, 1.0f)));
var u_nx00: f32 = mix(u_n000, u_n100, (u_f).x);
var u_nx10: f32 = mix(u_n010, u_n110, (u_f).x);
var u_nx01: f32 = mix(u_n001, u_n101, (u_f).x);
var u_nx11: f32 = mix(u_n011, u_n111, (u_f).x);
var u_nxy0: f32 = mix(u_nx00, u_nx10, (u_f).y);
var u_nxy1: f32 = mix(u_nx01, u_nx11, (u_f).y);
return mix(u_nxy0, u_nxy1, (u_f).z);
}
fn u_sdRoundBox(st__a0: vec3f, st__a1: vec3f, st__a2: f32) -> f32 {
var u_p: vec3f = st__a0;
var u_b: vec3f = st__a1;
var u_r: f32 = st__a2;
var u_q: vec3f = ((abs(u_p) - u_b) + u_r);
return ((length(max(u_q, vec3f(0.0f))) + min(max((u_q).x, max((u_q).y, (u_q).z)), 0.0f)) - u_r);
}
fn u_sdRoundBox2(st__a0: vec2f, st__a1: vec2f, st__a2: f32) -> f32 {
var u_p: vec2f = st__a0;
var u_b: vec2f = st__a1;
var u_r: f32 = st__a2;
var u_q: vec2f = ((abs(u_p) - u_b) + u_r);
return ((length(max(u_q, vec2f(0.0f))) + min(max((u_q).x, (u_q).y), 0.0f)) - u_r);
}
fn u_glassFootprint(st__a0: vec2f) -> f32 {
var u_xz: vec2f = st__a0;
var u_q: vec2f = (u_rot2((-0.14f)) * u_xz);
return u_sdRoundBox2(u_q, vec2f(0.59f, 0.48f), 0.16f);
}
fn u_glassSDF(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_q: vec3f = (u_p - u_GLASS_CENTER);
let st__t0: vec2f = (u_rot2((-0.14f)) * (u_q).xz);
u_q.x = st__t0.x;
u_q.z = st__t0.y;
var u_hNorm: f32 = min(max(((u_p).y / 0.62f), 0.0f), 1.0f);
var u_slump: f32 = mix(1.065f, 0.945f, st__smoothstep_f32(0.0f, 1.0f, u_hNorm));
var u_qs: vec3f = vec3f(((u_q).x / u_slump), (u_q).y, ((u_q).z / u_slump));
var u_r2: f32 = dot((u_qs).xz, (u_qs).xz);
var u_crownDome: f32 = (0.045f * exp(((-2.2f) * u_r2)));
var u_gatherWave: f32 = (((0.0085f * sin((((u_qs).x * 4.2f) + 0.4f))) * cos((((u_qs).z * 4.6f) - 0.3f))) + (0.0045f * sin(((((u_qs).x * 7.5f) - ((u_qs).z * 6.2f)) + ((u_p).y * 5.0f)))));
var u_boxHalf: vec3f = vec3f(0.55f, 0.31f, 0.445f);
var u_dBox: f32 = u_sdRoundBox((u_qs - vec3f(0.0f, (u_crownDome * 0.5f), 0.0f)), u_boxHalf, 0.145f);
u_dBox = (u_dBox - ((u_crownDome * 0.45f) + u_gatherWave));
var u_dBot: f32 = (-(u_p).y);
var u_dGlass: f32 = u_smax(u_dBox, u_dBot, 0.022f);
var u_pontilR: f32 = length((u_q).xz);
var u_pontilRecess: f32 = max((u_pontilR - 0.24f), ((u_p).y - (0.016f * (1.0f - st__smoothstep_f32(0.0f, 0.24f, u_pontilR)))));
u_dGlass = u_smax(u_dGlass, (-u_pontilRecess), 0.014f);
return (u_dGlass * 0.86f);
}
fn u_map(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
return u_glassSDF(u_p);
}
fn u_gatherTwistPhase() -> f32 {
return ((u_sat(u_uOpen) * u_PI) + (0.10f * sin((u_iTime * 0.45f))));
}
fn u_gatherCoords(st__a0: vec3f) -> vec3f {
var u_p: vec3f = st__a0;
var u_q: vec3f = (u_p - u_GLASS_CENTER);
let st__t1: vec2f = (u_rot2((-0.14f)) * (u_q).xz);
u_q.x = st__t1.x;
u_q.z = st__t1.y;
var u_r: f32 = length((u_q).xz);
var u_openTwist: f32 = u_gatherTwistPhase();
var u_ang: f32 = ((u_openTwist + ((u_q).y * (3.8f + (2.4f * u_sat(u_uOpen))))) + (1.45f * exp((((-2.8f) * u_r) * u_r))));
let st__t2: vec2f = (u_rot2(u_ang) * (u_q).xz);
u_q.x = st__t2.x;
u_q.z = st__t2.y;
u_q.y = (u_q.y + ((0.055f * sin((((u_q).x * 4.8f) + (u_openTwist * 0.5f)))) * cos(((u_q).z * 4.4f))));
return u_q;
}
fn u_striaeField(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_q: vec3f = u_gatherCoords(u_p);
var u_r: f32 = length((u_q).xz);
var u_phi: f32 = u_safeAtan((u_q).z, (u_q).x);
var u_s1: f32 = sin(((((u_r * 19.0f) - (u_phi * 2.0f)) + ((u_q).y * 14.0f)) + (1.8f * u_vnoise3((u_q * 4.5f)))));
var u_s2: f32 = sin(((((u_r * 31.0f) + (u_phi * 3.0f)) - ((u_q).y * 22.0f)) + (1.5f * u_vnoise3(((u_q * 8.2f) + 3.1f)))));
var u_cord1: f32 = exp((-u_sq((u_s1 * 2.6f))));
var u_cord2: f32 = (exp((-u_sq((u_s2 * 3.2f)))) * 0.58f);
var u_env: f32 = (1.0f - st__smoothstep_f32(0.28f, 0.54f, length((u_q * vec3f(1.0f, 1.55f, 1.15f)))));
return ((u_cord1 + u_cord2) * u_env);
}
fn u_striaeGrad(st__a0: vec3f) -> vec3f {
var u_p: vec3f = st__a0;
const u_e: f32 = 0.008f;
var u_c: f32 = u_striaeField(u_p);
return (vec3f((u_striaeField((u_p + vec3f(u_e, 0.0f, 0.0f))) - u_c), (u_striaeField((u_p + vec3f(0.0f, u_e, 0.0f))) - u_c), (u_striaeField((u_p + vec3f(0.0f, 0.0f, u_e))) - u_c)) / u_e);
}
fn u_stretchedSeedSDF(st__a0: vec3f, st__a1: vec3f, st__a2: vec3f, st__a3: f32, st__a4: f32) -> f32 {
var u_q: vec3f = st__a0;
var u_c: vec3f = st__a1;
var u_axis: vec3f = st__a2;
var u_rad: f32 = st__a3;
var u_stretch: f32 = st__a4;
var u_d: vec3f = (u_q - u_c);
var u_along: f32 = dot(u_d, u_axis);
var u_perp: vec3f = (u_d - (u_axis * u_along));
var u_taper: f32 = (1.0f - (0.18f * min(max((u_along / max((u_rad * u_stretch), 1e-4f)), (-1.0f)), 1.0f)));
var u_e: vec3f = vec3f((length(u_perp) / max((u_rad * u_taper), 1e-4f)), (u_along / max((u_rad * u_stretch), 1e-4f)), 0.0f);
return (((length((u_e).xy) - 1.0f) * u_rad) * 0.85f);
}
fn u_seedsSDF(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_q: vec3f = u_gatherCoords(u_p);
var u_envDist: f32 = (length((u_q * vec3f(1.0f, 1.65f, 1.18f))) - 0.42f);
if ((u_envDist > 0.08f)) {
return (u_envDist + 0.02f);
}
var u_dMin: f32 = 1e4f;
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 8i))) { break; }
{
{
var u_fi: f32 = f32(u_i);
var u_a: f32 = ((u_fi * 0.82f) + 0.35f);
var u_radOrbit: f32 = (0.075f + (0.24f * fract(((u_fi * 0.618f) + 0.17f))));
var u_yOff: f32 = (((-0.14f) + (0.28f * (u_fi / 7.0f))) + (0.03f * sin((u_fi * 2.3f))));
var u_c: vec3f = vec3f((cos(u_a) * u_radOrbit), u_yOff, ((sin(u_a) * u_radOrbit) * 0.85f));
var u_axis: vec3f = u_safeNorm(vec3f((-sin(u_a)), (0.42f + (0.22f * sin((u_fi * 1.9f)))), (cos(u_a) * 0.85f)));
var u_r: f32 = mix(0.013f, 0.026f, fract(((u_fi * 0.731f) + 0.29f)));
var u_stretch: f32 = mix(2.1f, 3.6f, fract(((u_fi * 0.419f) + 0.51f)));
u_dMin = min(u_dMin, u_stretchedSeedSDF(u_q, u_c, u_axis, u_r, u_stretch));
}
}
continuing {
u_i = (u_i + 1i);
}
}
}
const u_cell: f32 = 0.135f;
var u_g: vec3f = (u_q / u_cell);
var u_ic: vec3f = floor(u_g);
var u_fc: vec3f = (u_g - u_ic);
{
var u_oz: i32 = (-1i);
loop {
if (!((u_oz <= 1i))) { break; }
{
{
{
var u_oy: i32 = (-1i);
loop {
if (!((u_oy <= 1i))) { break; }
{
{
{
var u_ox: i32 = (-1i);
loop {
if (!((u_ox <= 1i))) { break; }
{
{
var u_off: vec3f = vec3f(f32(u_ox), f32(u_oy), f32(u_oz));
var u_id: vec3f = (u_ic + u_off);
var u_occ: f32 = u_hash31((u_id + vec3f(13.7f, 47.2f, 29.5f)));
if ((u_occ < 0.58f)) {
continue;
}
var u_rnd: vec3f = u_hash33((u_id + vec3f(61.4f, 19.8f, 83.1f)));
var u_center: vec3f = (((u_id + 0.22f) + (0.56f * u_rnd)) * u_cell);
if ((length((u_center * vec3f(1.0f, 1.65f, 1.18f))) > 0.39f)) {
continue;
}
var u_dCell: vec3f = (((u_off + 0.22f) + (0.56f * u_rnd)) - u_fc);
if ((dot(u_dCell, u_dCell) > 0.45f)) {
continue;
}
var u_axis: vec3f = u_safeNorm(vec3f((-(u_center).z), ((0.36f * length((u_center).xz)) + 0.08f), (u_center).x));
var u_r: f32 = mix(0.0042f, 0.0115f, u_safePow((u_rnd).x, 1.6f));
var u_stretch: f32 = mix(1.5f, 2.9f, (u_rnd).y);
u_dMin = min(u_dMin, u_stretchedSeedSDF(u_q, u_center, u_axis, u_r, u_stretch));
}
}
continuing {
u_ox = (u_ox + 1i);
}
}
}
}
}
continuing {
u_oy = (u_oy + 1i);
}
}
}
}
}
continuing {
u_oz = (u_oz + 1i);
}
}
}
return (max(u_dMin, u_envDist) * 0.72f);
}
fn u_traceGlass(st__a0: vec3f, st__a1: vec3f, st__a2: f32) -> f32 {
var u_ro: vec3f = st__a0;
var u_rd: vec3f = st__a1;
var u_maxT: f32 = st__a2;
var u_t: f32 = 0.002f;
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 140i))) { break; }
{
{
var u_d: f32 = u_glassSDF((u_ro + (u_rd * u_t)));
if ((u_d < 0.00032f)) {
return u_t;
}
u_t = (u_t + max(0.00028f, (u_d * 0.85f)));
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
fn u_calcGlassNormal(st__a0: vec3f, st__a1: f32) -> vec3f {
var u_p: vec3f = st__a0;
var u_eps: f32 = st__a1;
const u_k: vec2f = vec2f(1.0f, (-1.0f));
return u_safeNorm((((((u_k).xyy * u_glassSDF((u_p + ((u_k).xyy * u_eps)))) + ((u_k).yyx * u_glassSDF((u_p + ((u_k).yyx * u_eps))))) + ((u_k).yxy * u_glassSDF((u_p + ((u_k).yxy * u_eps))))) + ((u_k).xxx * u_glassSDF((u_p + ((u_k).xxx * u_eps))))));
}
fn u_calcSeedNormal(st__a0: vec3f, st__a1: f32) -> vec3f {
var u_p: vec3f = st__a0;
var u_eps: f32 = st__a1;
const u_k: vec2f = vec2f(1.0f, (-1.0f));
return u_safeNorm((((((u_k).xyy * u_seedsSDF((u_p + ((u_k).xyy * u_eps)))) + ((u_k).yyx * u_seedsSDF((u_p + ((u_k).yyx * u_eps))))) + ((u_k).yxy * u_seedsSDF((u_p + ((u_k).yxy * u_eps))))) + ((u_k).xxx * u_seedsSDF((u_p + ((u_k).xxx * u_eps))))));
}
fn u_studioSky(st__a0: vec3f, st__a1: vec3f, st__a2: f32) -> vec3f {
var u_d: vec3f = st__a0;
var u_p: vec3f = st__a1;
var u_rough: f32 = st__a2;
var u_c: vec3f = mix(vec3f(0.032f, 0.038f, 0.046f), vec3f(0.22f, 0.25f, 0.29f), vec3f(st__smoothstep_f32((-0.22f), 0.85f, (u_d).y)));
var u_a: vec3f = u_safeNorm((u_d + vec3f((0.06f * (u_p).x), (0.025f * (u_p).y), (0.07f * (u_p).z))));
var u_uv: vec2f = ((u_a).xz / max(0.14f, (u_a).y));
var u_blur: f32 = (0.045f + (u_rough * 0.85f));
var u_keyPanel: f32 = (1.0f - st__smoothstep_f32((-u_blur), u_blur, max((abs(((u_uv).x + 0.56f)) - 0.64f), (abs(((u_uv).y - 0.18f)) - 0.78f))));
var u_fillStrip: f32 = (1.0f - st__smoothstep_f32((-u_blur), u_blur, max((abs(((u_uv).x - 1.32f)) - 0.20f), (abs(((u_uv).y + 0.10f)) - 1.48f))));
var u_negFlag: f32 = (1.0f - st__smoothstep_f32((-u_blur), u_blur, max((abs(((u_uv).y + 1.42f)) - 0.36f), (abs((u_uv).x) - 1.75f))));
var u_negSide: f32 = (1.0f - st__smoothstep_f32((-u_blur), u_blur, max((abs(((u_uv).x + 1.75f)) - 0.28f), (abs((u_uv).y) - 1.60f))));
var u_above: f32 = st__smoothstep_f32(0.03f, 0.20f, (u_a).y);
var u_az: f32 = u_safeAtan((u_a).z, (u_a).x);
var u_sideWin: f32 = ((exp((-u_sq(((u_az + 1.05f) / (0.11f + (u_rough * 0.45f)))))) * st__smoothstep_f32((-0.25f), 0.02f, (u_a).y)) * (1.0f - st__smoothstep_f32(0.42f, 0.80f, (u_a).y)));
var u_leftWin: f32 = ((exp((-u_sq(((u_az - 2.35f) / (0.15f + (u_rough * 0.50f)))))) * st__smoothstep_f32((-0.22f), 0.05f, (u_a).y)) * (1.0f - st__smoothstep_f32(0.45f, 0.82f, (u_a).y)));
var u_keyCol: vec3f = select(vec3f(2.45f, 2.38f, 2.28f), vec3f(2.3f), (u_uLightMode == 1i));
var u_fillCol: vec3f = select(vec3f(1.45f, 1.72f, 2.05f), vec3f(1.5f), (u_uLightMode == 1i));
var u_winCol: vec3f = select(vec3f(1.65f, 1.56f, 1.45f), vec3f(1.4f), (u_uLightMode == 1i));
u_c = (u_c + (u_winCol * (u_sideWin + (0.72f * u_leftWin))));
var u_flagMask: f32 = max(u_negFlag, (u_negSide * 0.85f));
u_c = ((u_c * (1.0f - ((0.88f * u_flagMask) * u_above))) + (u_above * ((u_keyCol * u_keyPanel) + (u_fillCol * u_fillStrip))));
if ((u_uLightMode == 3i)) {
{
var u_backPanel: f32 = (exp((-u_sq(((u_az + 1.55f) / (0.34f + (u_rough * 0.40f)))))) * st__smoothstep_f32((-0.18f), 0.35f, (u_a).y));
u_c = ((u_c * 0.35f) + (vec3f(2.45f, 2.30f, 2.08f) * u_backPanel));
}
}
return u_c;
}
fn u_getLights(st__a0: vec3f, u_keyDir: ptr<function, vec3f>, u_keyCol: ptr<function, vec3f>, u_fillDir: ptr<function, vec3f>, u_fillCol: ptr<function, vec3f>, u_rimDir: ptr<function, vec3f>, u_rimCol: ptr<function, vec3f>) {
var u_p: vec3f = st__a0;
if ((u_uLightMode == 1i)) {
{
(*u_keyDir) = u_safeNorm((vec3f((-2.0f), 3.1f, 1.9f) - (u_p * 0.20f)));
(*u_keyCol) = vec3f(1.10f);
(*u_fillDir) = u_safeNorm((vec3f(2.6f, 1.8f, 0.9f) - (u_p * 0.20f)));
(*u_fillCol) = vec3f(0.32f);
(*u_rimDir) = u_safeNorm((vec3f(0.3f, 2.0f, (-2.8f)) - (u_p * 0.20f)));
(*u_rimCol) = vec3f(0.45f);
}
} else {
if ((u_uLightMode == 2i)) {
{
(*u_keyDir) = u_safeNorm((vec3f((-3.6f), 1.05f, 1.0f) - (u_p * 0.18f)));
(*u_keyCol) = vec3f(1.55f, 1.46f, 1.32f);
(*u_fillDir) = u_safeNorm((vec3f(2.3f, 1.5f, 1.4f) - (u_p * 0.18f)));
(*u_fillCol) = vec3f(0.20f, 0.26f, 0.35f);
(*u_rimDir) = u_safeNorm((vec3f(1.0f, 1.4f, (-2.5f)) - (u_p * 0.18f)));
(*u_rimCol) = vec3f(0.42f, 0.46f, 0.52f);
}
} else {
if ((u_uLightMode == 3i)) {
{
(*u_keyDir) = u_safeNorm((vec3f((-0.2f), 1.45f, (-3.2f)) - (u_p * 0.18f)));
(*u_keyCol) = vec3f(1.52f, 1.42f, 1.24f);
(*u_fillDir) = u_safeNorm((vec3f((-2.1f), 2.0f, 2.2f) - (u_p * 0.18f)));
(*u_fillCol) = vec3f(0.22f, 0.28f, 0.36f);
(*u_rimDir) = u_safeNorm((vec3f(2.3f, 1.2f, (-1.7f)) - (u_p * 0.18f)));
(*u_rimCol) = vec3f(0.82f, 0.78f, 0.72f);
}
} else {
{
(*u_keyDir) = u_safeNorm((vec3f((-2.0f), 3.05f, 1.95f) - (u_p * 0.20f)));
(*u_keyCol) = vec3f(1.26f, 1.20f, 1.12f);
(*u_fillDir) = u_safeNorm((vec3f(2.6f, 1.85f, 0.95f) - (u_p * 0.20f)));
(*u_fillCol) = vec3f(0.28f, 0.36f, 0.48f);
(*u_rimDir) = u_safeNorm((vec3f(0.4f, 2.05f, (-2.7f)) - (u_p * 0.20f)));
(*u_rimCol) = vec3f(0.56f, 0.54f, 0.50f);
}
}
}
}
}
fn u_ggxSpec(st__a0: vec3f, st__a1: vec3f, st__a2: vec3f, st__a3: f32) -> f32 {
var u_n: vec3f = st__a0;
var u_v: vec3f = st__a1;
var u_l: vec3f = st__a2;
var u_rough: f32 = st__a3;
var u_h: vec3f = u_safeNorm((u_v + u_l));
var u_ndl: f32 = max(dot(u_n, u_l), 0.0f);
var u_ndv: f32 = max(dot(u_n, u_v), 0.02f);
var u_ndh: f32 = max(dot(u_n, u_h), 0.0f);
var u_a2: f32 = max(0.0012f, u_safePow(u_rough, 4.0f));
var u_denom: f32 = (u_PI * u_sq((((u_ndh * u_ndh) * (u_a2 - 1.0f)) + 1.0f)));
return min(6.5f, ((u_a2 * u_ndl) / max((((u_denom * 4.0f) * (u_ndl + 0.10f)) * (u_ndv + 0.10f)), 1e-5f)));
}
fn u_benchColor(st__a0: vec3f) -> vec3f {
var u_p: vec3f = st__a0;
var u_grain: f32 = ((u_vnoise2(((u_p).xz * 85.0f)) * 0.55f) + (u_vnoise2(((u_p).xz * 210.0f)) * 0.45f));
var u_base: vec3f = select(vec3f(0.195f, 0.202f, 0.210f), vec3f(0.24f), (u_uLightMode == 1i));
return (u_base * (0.94f + (0.10f * u_grain)));
}
fn u_evalGlassBenchCaustics(st__a0: vec2f, st__a1: vec3f) -> vec4f {
var u_xz: vec2f = st__a0;
var u_keyDir: vec3f = st__a1;
var u_lightXZ: vec2f = ((u_keyDir).xz / max((u_keyDir).y, 0.30f));
var u_shiftAmt: f32 = min(max(length(u_lightXZ), 0.18f), 1.35f);
var u_shiftDir: vec2f = select(vec2f(0.7f, (-0.7f)), ((-u_lightXZ) / length(u_lightXZ)), (length(u_lightXZ) > 1e-4f));
var u_pSh: vec2f = (u_xz - (u_shiftDir * (0.28f * u_shiftAmt)));
var u_fpSh: f32 = u_glassFootprint(u_pSh);
var u_rimShadow: f32 = (1.0f - ((0.58f * exp((-u_sq(((u_fpSh + 0.04f) / 0.13f))))) * (1.0f - st__smoothstep_f32(0.04f, 0.26f, u_fpSh))));
var u_bodyShadow: f32 = (1.0f - (0.34f * (1.0f - st__smoothstep_f32((-0.08f), 0.16f, u_fpSh))));
var u_sh: f32 = min(max((u_rimShadow * u_bodyShadow), 0.28f), 1.0f);
var u_pC: vec2f = (u_xz - (u_shiftDir * (0.36f * u_shiftAmt)));
var u_fpC: f32 = u_glassFootprint(u_pC);
var u_inCaustic: f32 = (1.0f - st__smoothstep_f32((-0.02f), 0.22f, u_fpC));
var u_pR: vec2f = (u_pC - (u_shiftDir * 0.014f));
var u_pG: vec2f = u_pC;
var u_pB: vec2f = (u_pC + (u_shiftDir * 0.014f));
var u_twist: f32 = u_gatherTwistPhase();
var u_arcR: f32 = exp((-u_sq(((u_glassFootprint(u_pR) + 0.11f) / 0.085f))));
var u_arcG: f32 = exp((-u_sq(((u_glassFootprint(u_pG) + 0.11f) / 0.085f))));
var u_arcB: f32 = exp((-u_sq(((u_glassFootprint(u_pB) + 0.11f) / 0.085f))));
var u_qR: vec2f = (u_rot2((u_twist * 0.85f)) * u_pR);
var u_qG: vec2f = (u_rot2((u_twist * 0.85f)) * u_pG);
var u_qB: vec2f = (u_rot2((u_twist * 0.85f)) * u_pB);
var u_swR: f32 = (0.5f + (0.5f * sin((((length(u_qR) * 20.0f) - (u_safeAtan((u_qR).y, (u_qR).x) * 2.0f)) + (1.8f * u_vnoise2((u_qR * 4.2f)))))));
var u_swG: f32 = (0.5f + (0.5f * sin((((length(u_qG) * 20.0f) - (u_safeAtan((u_qG).y, (u_qG).x) * 2.0f)) + (1.8f * u_vnoise2((u_qG * 4.2f)))))));
var u_swB: f32 = (0.5f + (0.5f * sin((((length(u_qB) * 20.0f) - (u_safeAtan((u_qB).y, (u_qB).x) * 2.0f)) + (1.8f * u_vnoise2((u_qB * 4.2f)))))));
var u_filR: f32 = u_safePow(u_swR, 3.2f);
var u_filG: f32 = u_safePow(u_swG, 3.2f);
var u_filB: f32 = u_safePow(u_swB, 3.2f);
var u_core: f32 = (exp(((-2.8f) * dot(u_pC, u_pC))) * 0.55f);
var u_sodaTint: vec3f = select(vec3f(0.76f, 1.06f, 0.98f), vec3f(1.0f), (u_uLightMode == 1i));
var u_cR: f32 = (((((1.35f * u_arcR) + ((0.95f * u_filR) * u_inCaustic)) + u_core) * (u_sodaTint).x) * u_inCaustic);
var u_cG: f32 = (((((1.35f * u_arcG) + ((0.95f * u_filG) * u_inCaustic)) + u_core) * (u_sodaTint).y) * u_inCaustic);
var u_cB: f32 = (((((1.35f * u_arcB) + ((0.95f * u_filB) * u_inCaustic)) + u_core) * (u_sodaTint).z) * u_inCaustic);
var u_modeBoost: f32 = select(select(1.0f, 1.18f, (u_uLightMode == 2i)), 1.35f, (u_uLightMode == 3i));
return vec4f(u_sh, (u_cR * u_modeBoost), (u_cG * u_modeBoost), (u_cB * u_modeBoost));
}
fn u_shadeBenchPoint(st__a0: vec3f, st__a1: vec3f, st__a2: f32) -> vec3f {
var u_fp: vec3f = st__a0;
var u_rd: vec3f = st__a1;
var u_distT: f32 = st__a2;
var u_keyDir: vec3f;
var u_keyCol: vec3f;
var u_fillDir: vec3f;
var u_fillCol: vec3f;
var u_rimDir: vec3f;
var u_rimCol: vec3f;
var st__t3: vec3f = u_keyDir;
var st__t4: vec3f = u_keyCol;
var st__t5: vec3f = u_fillDir;
var st__t6: vec3f = u_fillCol;
var st__t7: vec3f = u_rimDir;
var st__t8: vec3f = u_rimCol;
u_getLights(u_fp, &st__t3, &st__t4, &st__t5, &st__t6, &st__t7, &st__t8);
u_keyDir = st__t3;
u_keyCol = st__t4;
u_fillDir = st__t5;
u_fillCol = st__t6;
u_rimDir = st__t7;
u_rimCol = st__t8;
var u_sc: vec4f = u_evalGlassBenchCaustics((u_fp).xz, u_keyDir);
var u_sh: f32 = (u_sc).x;
var u_caust: vec3f = (u_sc).yzw;
var u_fpDist: f32 = u_glassFootprint((u_fp).xz);
var u_contactAO: f32 = mix(0.42f, 1.0f, st__smoothstep_f32((-0.02f), 0.16f, abs(u_fpDist)));
var u_underGlass: f32 = (1.0f - st__smoothstep_f32((-0.04f), 0.04f, u_fpDist));
u_contactAO = mix(u_contactAO, 0.82f, (u_underGlass * 0.55f));
var u_vig: f32 = (0.44f + (0.62f * exp(((-0.14f) * dot((u_fp).xz, (u_fp).xz)))));
var u_bCol: vec3f = u_benchColor(u_fp);
var u_nFloor: vec3f = vec3f(0.0f, 1.0f, 0.0f);
var u_floorLit: vec3f = ((u_bCol * u_vig) * (((0.26f * u_contactAO) + ((((0.74f * max((u_keyDir).y, 0.0f)) * u_keyCol) * u_sh) * (0.48f + (0.52f * u_contactAO)))) + (((0.24f * max((u_fillDir).y, 0.0f)) * u_fillCol) * u_contactAO)));
u_floorLit = (u_floorLit + ((((u_bCol * u_keyCol) * u_caust) * 1.45f) * u_vig));
var u_ndv: f32 = u_sat((-(u_rd).y));
var u_F: f32 = (0.022f + (0.16f * u_safePow((1.0f - u_ndv), 4.0f)));
u_floorLit = (u_floorLit + (((((u_F * u_studioSky(reflect(u_rd, u_nFloor), u_fp, 0.65f)) * 0.18f) * u_sh) * u_contactAO) * u_vig));
var u_fog: f32 = st__smoothstep_f32(3.8f, 13.5f, u_distT);
var u_bgCol: vec3f = select(vec3f(0.082f, 0.088f, 0.095f), vec3f(0.115f), (u_uLightMode == 1i));
return mix(max(vec3f(0.0f), u_floorLit), u_bgCol, vec3f(u_fog));
}
fn u_traceExternalExit(st__a0: vec3f, st__a1: vec3f) -> vec3f {
var u_ro: vec3f = st__a0;
var u_rd: vec3f = st__a1;
if (((u_rd).y < (-0.002f))) {
{
var u_tFloor: f32 = ((-(u_ro).y) / (u_rd).y);
if (((u_tFloor > 0.0f) & (u_tFloor < u_FAR))) {
{
var u_fp: vec3f = (u_ro + (u_rd * u_tFloor));
return u_shadeBenchPoint(u_fp, u_rd, (u_tFloor + 1.8f));
}
}
}
}
return u_studioSky(u_rd, u_ro, 0.04f);
}
fn u_beerLambert(st__a0: f32) -> vec3f {
var u_pathLen: f32 = st__a0;
var u_sigma: vec3f = select(vec3f(0.46f, 0.105f, 0.145f), vec3f(0.22f), (u_uLightMode == 1i));
return exp(((-u_sigma) * max(u_pathLen, 0.0f)));
}
fn u_fresnelDielectric(st__a0: f32, st__a1: f32) -> f32 {
var u_cosI: f32 = st__a0;
var u_eta: f32 = st__a1;
var u_sin2I: f32 = max(0.0f, (1.0f - (u_cosI * u_cosI)));
var u_sin2T: f32 = ((u_eta * u_eta) * u_sin2I);
if ((u_sin2T >= 1.0f)) {
return 1.0f;
}
var u_cosT: f32 = sqrt(max(0.0f, (1.0f - u_sin2T)));
var u_rs: f32 = (((u_eta * u_cosI) - u_cosT) / max(((u_eta * u_cosI) + u_cosT), 1e-5f));
var u_rp: f32 = ((u_cosI - (u_eta * u_cosT)) / max((u_cosI + (u_eta * u_cosT)), 1e-5f));
return min(max((0.5f * ((u_rs * u_rs) + (u_rp * u_rp))), 0.0f), 1.0f);
}
fn u_traceGlassInterior(st__a0: vec3f, st__a1: vec3f, st__a2: vec3f, st__a3: vec3f, st__a4: vec3f, st__a5: vec3f) -> vec3f {
var u_pStart: vec3f = st__a0;
var u_rdStart: vec3f = st__a1;
var u_keyDir: vec3f = st__a2;
var u_keyCol: vec3f = st__a3;
var u_rimDir: vec3f = st__a4;
var u_rimCol: vec3f = st__a5;
var u_p: vec3f = u_pStart;
var u_rd: vec3f = u_rdStart;
var u_pathLen: f32 = 0.0f;
var u_accumGlow: vec3f = vec3f(0.0f);
var u_throughput: vec3f = vec3f(1.0f);
{
var u_bounce: i32 = 0i;
loop {
if (!((u_bounce < 2i))) { break; }
{
{
var u_hitSeed: bool = false;
var u_hitExit: bool = false;
var u_prevP: vec3f = u_p;
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 96i))) { break; }
{
{
var u_dGlass: f32 = u_glassSDF(u_p);
if (((u_dGlass > (-0.00025f)) & (u_i > 1i))) {
{
u_hitExit = true;
break;
}
}
var u_dSeed: f32 = u_seedsSDF(u_p);
if ((u_dSeed < 0.00025f)) {
{
u_hitSeed = true;
break;
}
}
var u_stepD: f32 = min(abs(u_dGlass), u_dSeed);
u_stepD = min(max((u_stepD * 0.68f), 0.0004f), 0.026f);
var u_gradS: vec3f = u_striaeGrad(u_p);
var u_gMag: f32 = length(u_gradS);
if ((u_gMag > 0.05f)) {
{
u_rd = u_safeNorm((u_rd + (u_gradS * (0.0022f * u_stepD))));
var u_gDir: vec3f = (u_gradS / u_gMag);
var u_graze: f32 = (1.0f - abs(dot(u_rd, u_gDir)));
var u_sheen: f32 = (u_safePow(u_graze, 4.0f) * min((u_gMag * 0.06f), 1.0f));
var u_cordTint: vec3f = select(vec3f(0.76f, 0.96f, 0.94f), vec3f(0.85f), (u_uLightMode == 1i));
var u_lightBoost: f32 = ((0.45f + (0.55f * u_sat(((dot(u_rd, (-u_keyDir)) * 0.5f) + 0.5f)))) + select(0.0f, 0.60f, (u_uLightMode == 3i)));
u_accumGlow = (u_accumGlow + ((((((u_throughput * u_beerLambert(u_pathLen)) * u_cordTint) * u_sheen) * u_lightBoost) * u_stepD) * 2.1f));
}
}
u_prevP = u_p;
u_p = (u_p + (u_rd * u_stepD));
u_pathLen = (u_pathLen + u_stepD);
if ((u_pathLen > 2.6f)) {
break;
}
}
}
continuing {
u_i = (u_i + 1i);
}
}
}
if (u_hitSeed) {
{
if ((u_seedsSDF(u_p) < 0.0f)) {
{
var u_lo: vec3f = u_prevP;
var u_hi: vec3f = u_p;
{
var u_b: i32 = 0i;
loop {
if (!((u_b < 4i))) { break; }
{
{
var u_mid: vec3f = (0.5f * (u_lo + u_hi));
if ((u_seedsSDF(u_mid) < 0.0f)) {
u_hi = u_mid;
} else {
u_lo = u_mid;
}
}
}
continuing {
u_b = (u_b + 1i);
}
}
}
u_p = (0.5f * (u_lo + u_hi));
}
}
var u_nSeed: vec3f = u_calcSeedNormal(u_p, 0.0006f);
if ((dot(u_nSeed, u_rd) > 0.0f)) {
u_nSeed = (-u_nSeed);
}
var u_cosI: f32 = u_sat(dot((-u_rd), u_nSeed));
var u_F_tir: f32 = u_fresnelDielectric(u_cosI, u_IOR);
var u_reflDir: vec3f = reflect(u_rd, u_nSeed);
var u_envSeed: vec3f = u_studioSky(u_reflDir, u_p, 0.022f);
var u_specSeed: f32 = ((u_ggxSpec(u_nSeed, (-u_rd), u_keyDir, 0.028f) * 1.45f) + (u_ggxSpec(u_nSeed, (-u_rd), u_rimDir, 0.034f) * 1.15f));
var u_tirRim: f32 = st__smoothstep_f32(0.84f, 0.55f, u_cosI);
var u_silverTint: vec3f = mix(vec3f(0.92f, 1.0f, 0.98f), vec3f(1.0f), vec3f(select(0.30f, 1.0f, (u_uLightMode == 1i))));
var u_silverRim: vec3f = ((((u_envSeed * (1.10f + (0.45f * u_tirRim))) + (u_keyCol * u_specSeed)) + ((u_rimCol * 0.35f) * u_tirRim)) * u_silverTint);
var u_refrAir: vec3f = refract(u_rd, u_nSeed, u_IOR);
var st__t9: vec3f;
if ((dot(u_refrAir, u_refrAir) > 1e-6f)) {
st__t9 = u_safeNorm(u_refrAir);
} else {
st__t9 = u_reflDir;
}
var u_refrDir: vec3f = st__t9;
var u_coreWindow: f32 = st__smoothstep_f32(0.74f, 0.96f, u_cosI);
var u_transCol: vec3f = (u_traceExternalExit((u_p + (u_refrDir * 0.04f)), u_refrDir) * (0.18f + (0.52f * u_coreWindow)));
u_transCol = (u_transCol + ((u_keyCol * u_ggxSpec(u_nSeed, (-u_rd), u_keyDir, 0.045f)) * 0.55f));
var u_bubbleCol: vec3f = mix(u_transCol, u_silverRim, vec3f(min(max(((u_F_tir * 0.95f) + (0.18f * u_tirRim)), 0.08f), 1.0f)));
return (u_accumGlow + ((u_throughput * u_beerLambert(u_pathLen)) * u_bubbleCol));
}
}
if (u_hitExit) {
{
if ((u_glassSDF(u_p) > 0.0f)) {
{
var u_lo: vec3f = u_prevP;
var u_hi: vec3f = u_p;
{
var u_b: i32 = 0i;
loop {
if (!((u_b < 4i))) { break; }
{
{
var u_mid: vec3f = (0.5f * (u_lo + u_hi));
if ((u_glassSDF(u_mid) > 0.0f)) {
u_hi = u_mid;
} else {
u_lo = u_mid;
}
}
}
continuing {
u_b = (u_b + 1i);
}
}
}
u_p = (0.5f * (u_lo + u_hi));
}
}
var u_nOut: vec3f = u_calcGlassNormal(u_p, 0.0008f);
var u_nIn: vec3f = (-u_nOut);
if ((dot(u_nIn, u_rd) > 0.0f)) {
u_nIn = (-u_nIn);
}
var u_cosI: f32 = u_sat(dot((-u_rd), u_nIn));
var u_F_exit: f32 = u_fresnelDielectric(u_cosI, u_IOR);
if (((u_F_exit >= 0.995f) | ((u_bounce == 0i) & (u_F_exit > 0.65f)))) {
{
var u_reflIn: vec3f = reflect(u_rd, u_nIn);
if ((u_F_exit < 0.995f)) {
{
var u_refrOut: vec3f = refract(u_rd, u_nIn, u_IOR);
if ((dot(u_refrOut, u_refrOut) > 1e-6f)) {
{
var u_exitCol: vec3f = u_traceExternalExit((u_p + (u_nOut * 0.004f)), u_safeNorm(u_refrOut));
u_accumGlow = (u_accumGlow + (((u_throughput * u_beerLambert(u_pathLen)) * u_exitCol) * (1.0f - u_F_exit)));
}
}
}
}
u_throughput = (u_throughput * u_F_exit);
u_rd = u_safeNorm(u_reflIn);
u_p = (u_p + (u_nIn * 0.0035f));
continue;
}
} else {
{
var u_refrR: vec3f = refract(u_rd, u_nIn, (u_IOR - 0.012f));
var u_refrG: vec3f = refract(u_rd, u_nIn, u_IOR);
var u_refrB: vec3f = refract(u_rd, u_nIn, (u_IOR + 0.012f));
if ((dot(u_refrG, u_refrG) < 1e-6f)) {
{
var u_tirSky: vec3f = u_studioSky(reflect(u_rd, u_nIn), u_p, 0.03f);
return (u_accumGlow + ((u_throughput * u_beerLambert(u_pathLen)) * u_tirSky));
}
}
var st__t10: vec3f;
if ((dot(u_refrR, u_refrR) > 1e-6f)) {
st__t10 = u_safeNorm(u_refrR);
} else {
st__t10 = u_safeNorm(u_refrG);
}
var u_dR: vec3f = st__t10;
var u_dG: vec3f = u_safeNorm(u_refrG);
var st__t11: vec3f;
if ((dot(u_refrB, u_refrB) > 1e-6f)) {
st__t11 = u_safeNorm(u_refrB);
} else {
st__t11 = u_safeNorm(u_refrG);
}
var u_dB: vec3f = st__t11;
var u_colG: vec3f = u_traceExternalExit((u_p + (u_nOut * 0.004f)), u_dG);
var u_exitCol: vec3f = u_colG;
if ((u_uLightMode != 1i)) {
{
var u_cR: f32 = (u_traceExternalExit((u_p + (u_nOut * 0.004f)), u_dR)).x;
var u_cB: f32 = (u_traceExternalExit((u_p + (u_nOut * 0.004f)), u_dB)).z;
u_exitCol = vec3f(u_cR, (u_colG).y, u_cB);
}
}
var u_intRefl: vec3f = (u_studioSky(reflect(u_rd, u_nIn), u_p, 0.04f) * 0.55f);
var u_finalCol: vec3f = mix(u_exitCol, u_intRefl, vec3f(u_F_exit));
return (u_accumGlow + ((u_throughput * u_beerLambert(u_pathLen)) * u_finalCol));
}
}
}
}
break;
}
}
continuing {
u_bounce = (u_bounce + 1i);
}
}
}
return (u_accumGlow + ((u_throughput * u_beerLambert(u_pathLen)) * u_traceExternalExit(u_p, u_rd)));
}
fn u_shadeGlass(st__a0: vec3f, st__a1: vec3f, st__a2: vec3f, st__a3: f32, st__a4: f32) -> vec3f {
var u_p: vec3f = st__a0;
var u_nBase: vec3f = st__a1;
var u_rd: vec3f = st__a2;
var u_pxSize: f32 = st__a3;
var u_fwHint: f32 = st__a4;
var u_aaScale: f32 = min(max(u_fwHint, (u_pxSize * 0.6f)), (u_pxSize * 3.5f));
var u_microAA: f32 = (1.0f - st__smoothstep_f32(0.0012f, 0.0075f, u_aaScale));
var u_epsM: f32 = max(0.0022f, (u_pxSize * 1.1f));
var u_wC: f32 = u_vnoise3((u_p * 11.0f));
var u_wX: f32 = u_vnoise3(((u_p * 11.0f) + vec3f((u_epsM * 11.0f), 0.0f, 0.0f)));
var u_wY: f32 = u_vnoise3(((u_p * 11.0f) + vec3f(0.0f, (u_epsM * 11.0f), 0.0f)));
var u_wZ: f32 = u_vnoise3(((u_p * 11.0f) + vec3f(0.0f, 0.0f, (u_epsM * 11.0f))));
var u_gradW: vec3f = (vec3f((u_wX - u_wC), (u_wY - u_wC), (u_wZ - u_wC)) / max(u_epsM, 1e-4f));
u_gradW = (u_gradW - (u_nBase * dot(u_gradW, u_nBase)));
var u_n: vec3f = u_safeNorm((u_nBase - (u_gradW * (0.0016f * u_microAA))));
var u_keyDir: vec3f;
var u_keyCol: vec3f;
var u_fillDir: vec3f;
var u_fillCol: vec3f;
var u_rimDir: vec3f;
var u_rimCol: vec3f;
var st__t12: vec3f = u_keyDir;
var st__t13: vec3f = u_keyCol;
var st__t14: vec3f = u_fillDir;
var st__t15: vec3f = u_fillCol;
var st__t16: vec3f = u_rimDir;
var st__t17: vec3f = u_rimCol;
u_getLights(u_p, &st__t12, &st__t13, &st__t14, &st__t15, &st__t16, &st__t17);
u_keyDir = st__t12;
u_keyCol = st__t13;
u_fillDir = st__t14;
u_fillCol = st__t15;
u_rimDir = st__t16;
u_rimCol = st__t17;
var u_v: vec3f = (-u_rd);
var u_cosI: f32 = u_sat(dot(u_n, u_v));
var u_F: f32 = u_fresnelDielectric(u_cosI, (1.0f / u_IOR));
var u_refl: vec3f = reflect(u_rd, u_n);
var u_envRefl: vec3f = u_studioSky(u_refl, u_p, 0.018f);
var u_spec: vec3f = ((((u_keyCol * u_ggxSpec(u_n, u_v, u_keyDir, 0.022f)) * 1.30f) + ((u_fillCol * u_ggxSpec(u_n, u_v, u_fillDir, 0.030f)) * 0.85f)) + ((u_rimCol * u_ggxSpec(u_n, u_v, u_rimDir, 0.026f)) * 1.15f));
var u_reflectedCol: vec3f = ((u_envRefl * 0.94f) + u_spec);
var u_refrDir: vec3f = refract(u_rd, u_n, (1.0f / u_IOR));
if ((dot(u_refrDir, u_refrDir) < 1e-6f)) {
u_refrDir = u_rd;
}
u_refrDir = u_safeNorm(u_refrDir);
var u_refractedCol: vec3f = u_traceGlassInterior((u_p - (u_nBase * 0.005f)), u_refrDir, u_keyDir, u_keyCol, u_rimDir, u_rimCol);
return max(vec3f(0.0f), (mix(u_refractedCol, u_reflectedCol, vec3f(min(max(u_F, 0.04f), 0.98f))) + (u_spec * 0.22f)));
}
fn u_acesFilm(st__a0: vec3f) -> vec3f {
var u_x: vec3f = st__a0;
var u_y: vec3f = (u_x / (1.0f + (0.035f * u_x)));
const u_a: f32 = 2.51f;
const u_b: f32 = 0.03f;
const u_c: f32 = 2.43f;
const u_d: f32 = 0.59f;
const u_e: f32 = 0.14f;
return min(max((((u_y * ((u_a * u_y) + u_b)) / max(((u_y * ((u_c * u_y) + u_d)) + u_e), vec3f(1e-5f))) * 0.96f), vec3f(0.0f)), vec3f(0.995f));
}
fn u_getCamera(u_ro: ptr<function, vec3f>, u_ta: ptr<function, vec3f>, u_focal: ptr<function, f32>) {
var u_sway: f32 = (0.04f * sin((u_iTime * 0.5f)));
if ((u_uCamMode == 1i)) {
{
(*u_ro) = vec3f((0.24f + (u_sway * 0.25f)), 0.64f, 0.96f);
(*u_ta) = vec3f((-0.02f), 0.30f, 0.0f);
(*u_focal) = 4.45f;
}
} else {
{
(*u_ro) = vec3f((0.62f + u_sway), 1.16f, 2.04f);
(*u_ta) = vec3f(0.03f, 0.26f, 0.02f);
(*u_focal) = 2.58f;
}
}
}
fn u_renderSample(st__a0: vec2f, st__a1: f32) -> vec3f {
var u_offset: vec2f = st__a0;
var u_fwHint: f32 = st__a1;
var u_ro: vec3f;
var u_ta: vec3f;
var u_focal: f32;
var st__t18: vec3f = u_ro;
var st__t19: vec3f = u_ta;
var st__t20: f32 = u_focal;
u_getCamera(&st__t18, &st__t19, &st__t20);
u_ro = st__t18;
u_ta = st__t19;
u_focal = st__t20;
var u_fwd: vec3f = u_safeNorm((u_ta - u_ro));
var u_right: vec3f = u_safeNorm(cross(u_fwd, vec3f(0.0f, 1.0f, 0.0f)));
var u_up: vec3f = cross(u_right, u_fwd);
var u_minRes: f32 = max(1.0f, min(((u_iResolution).xy).y, (((u_iResolution).xy).x * 0.75f)));
var u_uv: vec2f = (((2.0f * ((st__fragCoord).xy + u_offset)) - (u_iResolution).xy) / u_minRes);
var u_rd: vec3f = u_safeNorm((((u_focal * u_fwd) + ((u_uv).x * u_right)) + ((u_uv).y * u_up)));
var u_floorT: f32 = select(u_FAR, min(u_FAR, ((-(u_ro).y) / (u_rd).y)), ((u_rd).y < (-0.001f)));
var u_t: f32 = u_traceGlass(u_ro, u_rd, u_floorT);
if ((u_t > 0.0f)) {
{
var u_p: vec3f = (u_ro + (u_rd * u_t));
var u_pxSize: f32 = (u_t / ((u_focal * 0.5f) * u_minRes));
var u_n: vec3f = u_calcGlassNormal(u_p, min(max((u_pxSize * 0.70f), 0.00038f), 0.0016f));
return u_shadeGlass(u_p, u_n, u_rd, u_pxSize, u_fwHint);
}
}
if ((u_floorT >= u_FAR)) {
{
return (u_studioSky(u_rd, vec3f(0.0f), 0.76f) * 0.24f);
}
}
var u_fp: vec3f = (u_ro + (u_rd * u_floorT));
return u_shadeBenchPoint(u_fp, u_rd, u_floorT);
}
fn u_main() {
var u_screenUV: vec2f = ((st__fragCoord).xy / max((u_iResolution).xy, vec2f(1.0f)));
var u_fwHint: f32 = (length(fwidth(u_screenUV)) * 1.4f);
var u_c0: vec3f = u_renderSample(vec2f((-0.24f), 0.18f), u_fwHint);
var u_c1: vec3f = u_renderSample(vec2f(0.24f, (-0.18f)), u_fwHint);
var u_linear: vec3f = max(vec3f(0.0f), (0.5f * (u_c0 + u_c1)));
var u_mapped: vec3f = u_acesFilm((u_linear * 0.94f));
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
