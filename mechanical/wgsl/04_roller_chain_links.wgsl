// Ported from mechanical/lib/04_roller_chain_links.glsl with glsl-to-wgsl (naga-backed)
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
var<private> u_fragColor: vec4f;
const u_PI: f32 = 3.14159265f;
const u_TAU: f32 = 6.28318531f;
const u_STEEL: f32 = 1.0f;
const u_BRASS: f32 = 2.0f;
const u_OXIDE: f32 = 3.0f;
const u_ALLOY: f32 = 4.0f;
const u_RUBBER: f32 = 5.0f;
const u_ENAMEL: f32 = 6.0f;
const u_GROUND: f32 = 7.0f;
const u_POLISHED: f32 = 8.0f;
var<private> u_pixel: f32;
const u_ROLL: f32 = 0.530f;
const u_CAMERA: vec3f = vec3f(1.14f, (-3.05f), 1.99f);
const u_TARGET: vec3f = vec3f(f32(0i), f32(0i), 0.43f);
const u_BOUNDS_MIN: vec3f = vec3f((-2.18f), (-0.77f), 0.0f);
const u_BOUNDS_MAX: vec3f = vec3f(2.19f, 0.83f, 1.12f);
const u_FRAME: vec2f = vec2f(4.53f, 2.68f);
const u_FLOOR_TINT: vec3f = vec3f(0.26f, 0.234f, 0.19f);
const u_pitch: f32 = 0.76f;
const u_pins: array<vec2f, 6> = array<vec2f, 6>(vec2f((-1.785f), 0.14f), vec2f((-1.114f), (-0.217f)), vec2f((-0.368f), (-0.362f)), vec2f(0.369f, (-0.177f)), vec2f(1.008f, 0.234f), vec2f(1.754f, 0.379f));
struct st__Out {
  @location(0) u_fragColor: vec4f,
}
fn st__rt_vec2f(x: vec2f) -> vec2f { return x; }
fn st__smoothstep_f32(a: f32, b: f32, x: f32) -> f32 { let up = select(x >= a, x <= a, (bitcast<u32>(b) & ~bitcast<u32>(a) & u32(0x80000000u)) != u32(0u)); let t = select(clamp((x - a) / (b - a), f32(0.0f), f32(1.0f)), select(f32(0.0f), f32(1.0f), up), a == b); return t * t * (3.0f - 2.0f * t); }
fn st__rt_vec3f(x: vec3f) -> vec3f { return x; }
fn u_turn(st__a0: f32) -> mat2x2f {
var u_a: f32 = st__a0;
return mat2x2f(cos(u_a), sin(u_a), (-sin(u_a)), cos(u_a));
}
fn u_squared(st__a0: f32) -> f32 {
var u_v: f32 = st__a0;
return (u_v * u_v);
}
fn u_extrude(st__a0: f32, st__a1: f32) -> f32 {
var u_shape: f32 = st__a0;
var u_ends: f32 = st__a1;
var u_d: vec2f = vec2f(u_shape, u_ends);
return (min(max((u_d).x, (u_d).y), 0.0f) + length(max(u_d, vec2f(0.0f))));
}
fn u_box2(st__a0: vec2f, st__a1: vec2f) -> f32 {
var u_p: vec2f = st__a0;
var u_b: vec2f = st__a1;
var u_v: vec2f = (abs(u_p) - u_b);
return (length(max(u_v, vec2f(0.0f))) + min(max((u_v).x, (u_v).y), 0.0f));
}
fn u_segment(st__a0: vec2f, st__a1: vec2f, st__a2: vec2f) -> f32 {
var u_p: vec2f = st__a0;
var u_a: vec2f = st__a1;
var u_b: vec2f = st__a2;
var u_axis: vec2f = (u_b - u_a);
return length(((u_p - u_a) - (u_axis * min(max((dot((u_p - u_a), u_axis) / dot(u_axis, u_axis)), 0.0f), 1.0f))));
}
fn u_roundDisk(st__a0: vec3f, st__a1: f32, st__a2: f32, st__a3: f32) -> f32 {
var u_p: vec3f = st__a0;
var u_radius: f32 = st__a1;
var u_halfWidth: f32 = st__a2;
var u_bevel: f32 = st__a3;
return (u_extrude((length((u_p).xy) - (u_radius - u_bevel)), (abs((u_p).z) - (u_halfWidth - u_bevel))) - u_bevel);
}
fn u_unite(st__a0: vec2f, st__a1: vec2f) -> vec2f {
var u_a: vec2f = st__a0;
var u_b: vec2f = st__a1;
return select(u_b, u_a, ((u_a).x < (u_b).x));
}
fn u_cheek(st__a0: vec3f, st__a1: vec2f, st__a2: vec2f, st__a3: f32, st__a4: f32) -> f32 {
var u_p: vec3f = st__a0;
var u_a: vec2f = st__a1;
var u_b: vec2f = st__a2;
var u_level: f32 = st__a3;
var u_radius: f32 = st__a4;
var u_dir: vec2f = ((u_b - u_a) / u_pitch);
var u_mid: vec2f = ((u_p).xy - ((u_a + u_b) * 0.5f));
var u_uv: vec2f = vec2f(dot(u_mid, u_dir), dot(u_mid, vec2f((-(u_dir).y), (u_dir).x)));
var u_profile: f32 = (u_segment(u_uv, vec2f(((-0.5f) * u_pitch), f32(0i)), vec2f((0.5f * u_pitch), f32(0i))) - u_radius);
u_profile = max(u_profile, (0.485f - length(vec2f((u_uv).x, (abs((u_uv).y) - (0.485f + (u_radius * 0.67f)))))));
return (u_extrude((u_profile + 0.014f), (abs(((u_p).z - u_level)) - 0.037f)) - 0.014f);
}
fn u_scene(st__a0: vec3f) -> vec2f {
var u_p: vec3f = st__a0;
var u_assembly: vec2f = vec2f(10.0f, u_STEEL);
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 5i))) { break; }
{
{
var u_a: vec2f = u_pins[u_i];
var u_b: vec2f = u_pins[(u_i + 1i)];
if (((abs(((u_p).x - (0.5f * ((u_a).x + (u_b).x)))) - 0.69f) > (u_assembly).x)) {
continue;
}
var u_outer: bool = ((u_i % 2i) == 0i);
var u_lo: f32 = select(0.169f, 0.059f, u_outer);
var u_hi: f32 = select(0.750f, 0.860f, u_outer);
var u_r: f32 = select(0.278f, 0.267f, u_outer);
var u_metal: f32 = min(u_cheek(u_p, u_a, u_b, u_lo, u_r), u_cheek(u_p, u_a, u_b, u_hi, u_r));
u_assembly = u_unite(u_assembly, vec2f(u_metal, select(u_STEEL, u_OXIDE, (u_outer & (u_i != 4i)))));
}
}
continuing {
u_i = (u_i + 1i);
}
}
}
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 6i))) { break; }
{
{
var u_q: vec2f = ((u_p).xy - u_pins[u_i]);
if (((abs((u_q).x) - 0.235f) > (u_assembly).x)) {
continue;
}
var u_roller: f32 = u_roundDisk(vec3f(u_q, ((u_p).z - 0.46f)), 0.230f, 0.233f, 0.020f);
if (((u_i > 0i) & (u_i < 5i))) {
u_assembly = u_unite(u_assembly, vec2f(u_roller, u_POLISHED));
}
var u_bush: f32 = u_roundDisk(vec3f(u_q, ((u_p).z - 0.459f)), 0.162f, 0.339f, 0.008f);
if (((u_i > 0i) & (u_i < 5i))) {
u_assembly = u_unite(u_assembly, vec2f(u_bush, u_BRASS));
}
var u_pin: f32 = u_roundDisk(vec3f(u_q, ((u_p).z - 0.462f)), 0.127f, 0.464f, 0.016f);
var u_mark: vec2f = vec2f((abs((u_q).x) - 0.069f), (u_q).y);
if ((u_i < 4i)) {
u_pin = max(u_pin, (-u_extrude(u_box2(u_mark, vec2f(0.014f, 0.047f)), (0.912f - (u_p).z))));
}
if ((u_i >= 4i)) {
{
u_pin = u_roundDisk(vec3f(u_q, ((u_p).z - 0.488f)), 0.120f, 0.487f, 0.011f);
u_pin = max(u_pin, (-max((abs(((u_p).z - 0.933f)) - 0.016f), (0.095f - length(u_q)))));
}
}
u_assembly = u_unite(u_assembly, vec2f(u_pin, u_ALLOY));
}
}
continuing {
u_i = (u_i + 1i);
}
}
}
var u_dir: vec2f = normalize((u_pins[5i] - st__rt_vec2f(u_pins[4i])));
var u_rel: vec2f = ((u_p).xy - u_pins[4i]);
var u_uv: vec2f = vec2f(dot(u_rel, u_dir), dot(u_rel, vec2f((-(u_dir).y), (u_dir).x)));
var u_clip: f32 = (u_segment(u_uv, vec2f(f32(0i)), vec2f(u_pitch, f32(0i))) - 0.161f);
var u_eyes: f32 = (min(length(u_uv), length((u_uv - vec2f(u_pitch, f32(0i))))) - 0.099f);
var u_slit: f32 = (u_segment(u_uv, vec2f(0.02f, f32(0i)), vec2f((u_pitch + 0.19f), f32(0i))) - 0.045f);
u_clip = max(u_clip, (-min(u_eyes, u_slit)));
return u_unite(u_assembly, vec2f((u_extrude((u_clip + 0.003f), (abs(((u_p).z - 0.933f)) - 0.009f)) - 0.003f), u_OXIDE));
}
fn u_toolPhase(st__a0: vec3f, st__a1: f32) -> f32 {
var u_p: vec3f = st__a0;
var u_m: f32 = st__a1;
return select((((u_p).x * 154.0f) + ((u_p).y * 90.0f)), ((u_p).z * 220.0f), (u_m == u_POLISHED));
}
fn u_card(st__a0: vec3f, st__a1: vec3f, st__a2: vec2f, st__a3: f32) -> f32 {
var u_r: vec3f = st__a0;
var u_direction: vec3f = st__a1;
var u_halfSize: vec2f = st__a2;
var u_blur: f32 = st__a3;
var u_w: vec3f = normalize(u_direction);
var u_u: vec3f = normalize(cross(vec3f(f32(0i), f32(0i), f32(1i)), u_w));
var u_v: vec3f = cross(u_w, u_u);
var u_forward: f32 = dot(u_r, u_w);
var u_q: vec2f = (vec2f(dot(u_r, u_u), dot(u_r, u_v)) / max(u_forward, 0.01f));
return ((1.0f - st__smoothstep_f32((-u_blur), u_blur, u_box2(u_q, u_halfSize))) * st__smoothstep_f32(0.05f, 0.25f, u_forward));
}
fn u_studio(st__a0: vec3f, st__a1: f32) -> vec3f {
var u_r: vec3f = st__a0;
var u_rough: f32 = st__a1;
var u_b: f32 = (0.065f + (u_rough * 0.65f));
var u_c: vec3f = mix(vec3f(0.055f, 0.070f, 0.090f), vec3f(0.44f, 0.51f, 0.61f), vec3f(st__smoothstep_f32((-0.16f), 1.0f, (u_r).z)));
u_c = (u_c * (1.0f - (0.60f * u_card(u_r, vec3f(0.7f, (-0.85f), 0.29f), vec2f(1.22f, 0.44f), u_b))));
u_c = (u_c + (vec3f(3.3f, 2.98f, 2.65f) * u_card(u_r, vec3f((-0.68f), (-0.54f), 1.05f), vec2f(0.91f, 0.34f), u_b)));
u_c = (u_c + (vec3f(1.38f, 1.76f, 2.1f) * u_card(u_r, vec3f(0.65f, 0.76f, 0.68f), vec2f(0.34f, 1.04f), u_b)));
u_c = (u_c + (vec3f(1.25f, 1.19f, 1.0f) * u_card(u_r, vec3f(0.45f, (-1.0f), 0.15f), vec2f(0.66f, 0.055f), u_b)));
return u_c;
}
fn u_normalAt(st__a0: vec3f) -> vec3f {
var u_p: vec3f = st__a0;
const u_e: vec2f = vec2f(0.0011f, 0.0f);
return normalize(vec3f(((u_scene((u_p + (u_e).xyy))).x - (u_scene((u_p - (u_e).xyy))).x), ((u_scene((u_p + (u_e).yxy))).x - (u_scene((u_p - (u_e).yxy))).x), ((u_scene((u_p + (u_e).yyx))).x - (u_scene((u_p - (u_e).yyx))).x)));
}
fn u_visibility(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_light: vec3f = normalize(vec3f((-0.64f), (-0.51f), 1.2f));
var u_shadow: f32 = 1.0f;
var u_t: f32 = 0.024f;
{
var u_j: i32 = 0i;
loop {
if (!((u_j < 38i))) { break; }
{
{
var u_d: f32 = (u_scene((u_p + (u_t * u_light)))).x;
u_shadow = min(u_shadow, ((5.0f * u_d) / u_t));
if (((u_d < 0.0008f) | (u_t > 4.0f))) {
break;
}
u_t = (u_t + min(max(u_d, 0.012f), 0.32f));
}
}
continuing {
u_j = (u_j + 1i);
}
}
}
return min(max(u_shadow, 0.0f), 1.0f);
}
fn u_nearbyReflection(st__a0: vec3f, st__a1: vec3f, st__a2: vec3f) -> vec3f {
var u_p: vec3f = st__a0;
var u_ray: vec3f = st__a1;
var u_environment: vec3f = st__a2;
var u_t: f32 = 0.015f;
{
var u_k: i32 = 0i;
loop {
if (!((u_k < 32i))) { break; }
{
{
var u_q: vec3f = (u_p + (u_ray * u_t));
var u_h: vec2f = u_scene(u_q);
if (((u_h).x < 0.0013f)) {
{
var u_n: vec3f = u_normalAt(u_q);
var u_albedo: vec3f = vec3f(0.50f, 0.57f, 0.64f);
if ((((u_h).y == u_BRASS) | ((u_h).y == u_GROUND))) {
u_albedo = vec3f(0.68f, 0.35f, 0.11f);
}
if ((((u_h).y == u_OXIDE) | ((u_h).y == u_RUBBER))) {
u_albedo = vec3f(0.079f, 0.097f, 0.105f);
}
if (((u_h).y == u_ENAMEL)) {
u_albedo = vec3f(0.046f, 0.15f, 0.14f);
}
var u_key: f32 = max(dot(u_n, normalize(vec3f((-0.64f), (-0.51f), 1.2f))), 0.0f);
var u_bounce: vec3f = (u_albedo * ((0.16f + (0.35f * u_key)) + (0.45f * u_studio(reflect(u_ray, u_n), 0.38f))));
return mix(u_environment, u_bounce, vec3f((0.78f * (1.0f - st__smoothstep_f32(0.35f, 1.35f, u_t)))));
}
}
u_t = (u_t + max(0.004f, ((u_h).x * 0.87f)));
if ((u_t > 1.35f)) {
break;
}
}
}
continuing {
u_k = (u_k + 1i);
}
}
}
return u_environment;
}
fn u_exposure(st__a0: vec3f) -> vec3f {
var u_c: vec3f = st__a0;
return pow(min(max(((u_c * ((2.51f * u_c) + 0.03f)) / ((u_c * ((2.43f * u_c) + 0.59f)) + 0.14f)), vec3f(0.0f)), vec3f(1.0f)), vec3f(0.454545f));
}
fn u_render(st__a0: vec2f) -> vec3f {
var u_samplePos: vec2f = st__a0;
var u_eye: vec3f = normalize(st__rt_vec3f(u_CAMERA));
var u_right: vec3f = normalize(cross(vec3f(f32(0i), f32(0i), f32(1i)), u_eye));
var u_up: vec3f = cross(u_eye, u_right);
var u_uv: vec2f = ((u_turn((-u_ROLL)) * (u_samplePos - ((u_iResolution).xy * 0.5f))) * u_pixel);
var u_origin: vec3f = (((u_TARGET + (u_eye * 6.5f)) + (u_right * (u_uv).x)) + (u_up * (u_uv).y));
var u_ray: vec3f = (-u_eye);
var u_floorT: f32 = ((-(u_origin).z) / (u_ray).z);
var u_a: vec3f = ((u_BOUNDS_MIN - u_origin) / u_ray);
var u_b: vec3f = ((u_BOUNDS_MAX - u_origin) / u_ray);
var u_enter: vec3f = min(u_a, u_b);
var u_leave: vec3f = max(u_a, u_b);
var u_t: f32 = max(0.0f, max((u_enter).x, max((u_enter).y, (u_enter).z)));
var u_stop: f32 = min(u_floorT, min((u_leave).x, min((u_leave).y, (u_leave).z)));
var u_hit: vec2f = vec2f(1.0f, 0.0f);
{
var u_k: i32 = 0i;
loop {
if (!((u_k < 140i))) { break; }
{
{
if ((u_t > u_stop)) {
break;
}
u_hit = u_scene((u_origin + (u_ray * u_t)));
if (((u_hit).x < 0.00065f)) {
break;
}
u_t = (u_t + max(((u_hit).x * 0.85f), 0.0003f));
}
}
continuing {
u_k = (u_k + 1i);
}
}
}
var u_object: bool = ((u_t <= u_stop) & ((u_hit).x < 0.00065f));
var u_p: vec3f = (u_origin + (u_ray * select(u_floorT, u_t, u_object)));
var st__t0: vec3f;
if (u_object) {
st__t0 = u_normalAt(u_p);
} else {
st__t0 = vec3f(f32(0i), f32(0i), f32(1i));
}
var u_n: vec3f = st__t0;
var u_shadow: f32 = u_visibility((u_p + (u_n * 0.004f)));
var u_ao: f32 = 1.0f;
{
var u_j: i32 = 1i;
loop {
if (!((u_j <= 3i))) { break; }
{
{
var u_s: f32 = (0.055f * f32((u_j * u_j)));
u_ao = (u_ao - ((max(0.0f, (u_s - (u_scene((u_p + (u_n * u_s)))).x)) / u_s) * (0.22f / f32(u_j))));
}
}
continuing {
u_j = (u_j + 1i);
}
}
}
u_ao = min(max(u_ao, 0.32f), 1.0f);
var u_key: f32 = max(0.0f, dot(u_n, normalize(vec3f((-0.64f), (-0.51f), 1.2f))));
if ((!u_object)) {
{
var u_pool: vec2f = ((u_p).xy - vec2f((-1.50f), (-0.60f)));
var u_falloff: f32 = exp(((-0.071f) * dot(u_pool, u_pool)));
var u_tooth: f32 = fract((52.9829189f * fract(dot(u_samplePos, vec2f(0.06711056f, 0.00583715f)))));
return u_exposure(((((u_FLOOR_TINT * (0.44f + (0.61f * u_falloff))) * (0.29f + (0.71f * u_shadow))) * u_ao) * (0.985f + (0.030f * u_tooth))));
}
}
var u_tint: vec3f = vec3f(0.56f, 0.61f, 0.65f);
var u_rough: f32 = 0.20f;
var u_metal: f32 = 0.94f;
if (((u_hit).y == u_BRASS)) {
{
u_tint = vec3f(0.76f, 0.365f, 0.116f);
u_rough = 0.24f;
}
}
if (((u_hit).y == u_OXIDE)) {
{
u_tint = vec3f(0.090f, 0.119f, 0.139f);
u_rough = 0.32f;
}
}
if (((u_hit).y == u_ALLOY)) {
{
u_tint = vec3f(0.72f, 0.75f, 0.76f);
u_rough = 0.29f;
}
}
if (((u_hit).y == u_RUBBER)) {
{
u_tint = vec3f(0.034f, 0.038f, 0.041f);
u_rough = 0.64f;
u_metal = 0.03f;
}
}
if (((u_hit).y == u_ENAMEL)) {
{
u_tint = vec3f(0.044f, 0.146f, 0.14f);
u_rough = 0.40f;
u_metal = 0.2f;
}
}
if (((u_hit).y == u_GROUND)) {
{
u_tint = vec3f(0.82f, 0.65f, 0.40f);
u_rough = 0.40f;
}
}
if (((u_hit).y == u_POLISHED)) {
{
u_tint = vec3f(0.69f, 0.73f, 0.76f);
u_rough = 0.065f;
}
}
var u_lay: f32 = u_toolPhase(u_p, (u_hit).y);
var u_filtering: f32 = (1.0f - st__smoothstep_f32(0.7f, 2.8f, (u_pixel * 215.0f)));
var u_grain: f32 = (sin(u_lay) * u_filtering);
u_rough = (u_rough + (0.014f * u_grain));
var u_facing: f32 = max(dot(u_n, u_eye), 0.0f);
var u_fresnel: f32 = pow((1.0f - min(u_facing, 1.0f)), 5.0f);
var u_reflection: vec3f = reflect(u_ray, u_n);
var u_lookup: vec3f = normalize((u_reflection + vec3f((0.24f * (u_p).xy), (0.14f * ((u_p).z - 0.4f)))));
var u_reflected: vec3f = u_studio(u_lookup, u_rough);
var u_de: vec3f = vec3f(0.001f, 0.0f, 0.0f);
var u_grad: vec3f = vec3f((u_toolPhase((u_p + (u_de).xyy), (u_hit).y) - u_lay), (u_toolPhase((u_p + (u_de).yxy), (u_hit).y) - u_lay), (u_toolPhase((u_p + (u_de).yyx), (u_hit).y) - u_lay));
var u_tangent: vec3f = cross(u_n, u_grad);
var u_axisWeight: f32 = st__smoothstep_f32(0.002f, 0.045f, length(u_tangent));
u_tangent = (u_tangent / max(length(u_tangent), 0.0001f));
var u_halfVector: vec3f = normalize((u_eye + normalize((vec3f((-1.5f), (-1.7f), 2.1f) - (0.22f * u_p)))));
var u_brushed: f32 = (exp((-u_squared((dot(u_tangent, u_halfVector) / 0.23f)))) * u_axisWeight);
var u_turned: f32 = select(0.0f, 1.0f, ((((u_hit).y == u_STEEL) | ((u_hit).y == u_ALLOY)) | ((u_hit).y == u_BRASS)));
u_reflected = (u_reflected + (((u_turned * u_brushed) * vec3f(0.42f, 0.37f, 0.30f)) * (0.22f + (0.78f * u_key))));
var u_blocked: f32 = 1.0f;
{
var u_j: i32 = 1i;
loop {
if (!((u_j <= 3i))) { break; }
{
{
var u_distanceAlong: f32 = (0.064f * f32((u_j * u_j)));
var u_clearance: f32 = (u_scene(((u_p + (u_n * 0.005f)) + (u_reflection * u_distanceAlong)))).x;
u_blocked = min(u_blocked, st__smoothstep_f32((-0.04f), 0.32f, (u_clearance / u_distanceAlong)));
}
}
continuing {
u_j = (u_j + 1i);
}
}
}
u_reflected = (u_reflected * (0.38f + (0.62f * u_blocked)));
if ((((u_hit).y == u_POLISHED) | ((u_hit).y == u_STEEL))) {
{
var u_clarity: f32 = select(0.36f, 0.78f, ((u_hit).y == u_POLISHED));
u_reflected = mix(u_reflected, u_nearbyReflection((u_p + (u_n * 0.008f)), u_reflection, u_reflected), vec3f(u_clarity));
}
}
var u_f0: vec3f = mix(vec3f(0.042f), u_tint, vec3f(u_metal));
var u_spec: vec3f = (u_reflected * mix(u_f0, vec3f(0.91f), vec3f(u_fresnel)));
var u_diffuse: vec3f = ((u_tint * (1.0f - (0.80f * u_metal))) * (0.28f + ((0.84f * u_key) * (0.19f + (0.81f * u_shadow)))));
var u_c: vec3f = (((u_diffuse + (u_spec * (0.49f + (0.51f * u_shadow)))) * u_ao) * (1.0f + (0.009f * u_grain)));
return u_exposure((u_c * 0.89f));
}
fn u_main() {
var u_resolution: vec2f = max((u_iResolution).xy, vec2f(1.0f));
u_pixel = max(((u_FRAME).x / (u_resolution).x), ((u_FRAME).y / (u_resolution).y));
var u_a: vec3f = u_render(((st__fragCoord).xy + vec2f((-0.24f), 0.19f)));
var u_b: vec3f = u_render(((st__fragCoord).xy + vec2f(0.24f, (-0.19f))));
u_fragColor = vec4f(((u_a + u_b) * 0.5f), 1.0f);
}
@fragment
fn fs_main(@builtin(position) st__pos: vec4f) -> st__Out {
u_iResolution = vec3f(u.res, 0.0);
u_iTime = u.time;
st__fragCoord = vec4f(st__pos.x, u_iResolution.y - st__pos.y, st__pos.z, st__pos.w);
u_main();
var _c = u_fragColor;
if (u.light_mode == 1) {
    let _g = dot(_c.rgb, vec3f(0.299, 0.587, 0.114));
    _c = vec4f(_g, _g, _g, _c.a);
}
return st__Out(_c);
}
