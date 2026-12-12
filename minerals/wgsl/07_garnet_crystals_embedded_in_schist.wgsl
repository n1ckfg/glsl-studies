// Ported from minerals/lib/07_garnet_crystals_embedded_in_schist.glsl with glsl-to-wgsl (naga-backed)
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
const u_TAU: f32 = 6.28318530718f;
const u_gems: array<vec3f, 9> = array<vec3f, 9>(vec3f((-0.41f), 0.07f, 0.183f), vec3f(0.40f, 0.29f, 0.137f), vec3f(0.24f, (-0.36f), 0.084f), vec3f((-0.92f), (-0.24f), 0.10f), vec3f(0.85f, 0.08f, 0.055f), vec3f((-0.19f), 0.44f, 0.046f), vec3f(0.03f, (-0.21f), 0.043f), vec3f((-0.70f), 0.38f, 0.064f), vec3f(0.58f, (-0.34f), 0.074f));
struct st__Out {
  @location(0) u_fragColor: vec4f,
}
fn st__smoothstep_f32(a: f32, b: f32, x: f32) -> f32 { let up = select(x >= a, x <= a, (bitcast<u32>(b) & ~bitcast<u32>(a) & u32(0x80000000u)) != u32(0u)); let t = select(clamp((x - a) / (b - a), f32(0.0f), f32(1.0f)), select(f32(0.0f), f32(1.0f), up), a == b); return t * t * (3.0f - 2.0f * t); }
fn u_rot(st__a0: f32) -> mat2x2f {
var u_a: f32 = st__a0;
return mat2x2f(cos(u_a), sin(u_a), (-sin(u_a)), cos(u_a));
}
fn u_randCell(st__a0: vec2f) -> f32 {
var u_id: vec2f = st__a0;
var u_k: vec2u = vec2u(vec2i(floor(u_id)));
var u_b: u32 = ((((u_k).x * 1664525u) + 1013904223u) ^ ((u_k).y * 747796405u));
u_b = ((u_b ^ (u_b >> 16u)) * 2246822519u);
u_b = ((u_b ^ (u_b >> 13u)) * 3266489917u);
return (f32((u_b >> 8u)) * (1.0f / 16777216.0f));
}
fn u_field(st__a0: vec2f) -> f32 {
var u_p: vec2f = st__a0;
var u_k: vec2f = floor(u_p);
var u_s: vec2f = fract(u_p);
u_s = ((u_s * u_s) * (3.0f - (2.0f * u_s)));
return mix(mix(u_randCell(u_k), u_randCell((u_k + vec2f(f32(1i), f32(0i)))), (u_s).x), mix(u_randCell((u_k + vec2f(f32(0i), f32(1i)))), u_randCell((u_k + 1.0f)), (u_s).x), (u_s).y);
}
fn u_stone(st__a0: vec2f) -> f32 {
var u_p: vec2f = st__a0;
var u_octave: mat2x2f = mat2x2f(1.82f, 1.07f, (-1.07f), 1.82f);
var u_v: f32 = (0.55f * u_field(u_p));
u_p = ((u_octave * u_p) + 8.3f);
u_v = (u_v + (0.26f * u_field(u_p)));
u_p = ((u_octave * u_p) + 5.7f);
u_v = (u_v + (0.13f * u_field(u_p)));
return (u_v + (0.06f * u_field((u_octave * u_p))));
}
fn u_pixel() -> f32 {
return (2.0f / min(((u_iResolution).xy).x, ((u_iResolution).xy).y));
}
fn u_inside(st__a0: f32, st__a1: f32) -> f32 {
var u_d: f32 = st__a0;
var u_w: f32 = st__a1;
return (1.0f - st__smoothstep_f32((-u_w), u_w, u_d));
}
fn u_clipPlane(st__a0: vec2f, st__a1: vec3f, st__a2: f32, u_top: ptr<function, f32>, u_bottom: ptr<function, f32>, u_face: ptr<function, vec3f>) {
var u_xy: vec2f = st__a0;
var u_n: vec3f = st__a1;
var u_offset: f32 = st__a2;
var u_room: f32 = (u_offset - dot(u_xy, (u_n).xy));
if ((abs((u_n).z) < 0.00001f)) {
{
if ((u_room < 0.0f)) {
(*u_bottom) = 10000.0f;
}
}
} else {
if (((u_n).z > 0.0f)) {
{
var u_z: f32 = (u_room / (u_n).z);
if ((u_z < (*u_top))) {
{
(*u_top) = u_z;
(*u_face) = u_n;
}
}
}
} else {
(*u_bottom) = max((*u_bottom), (u_room / (u_n).z));
}
}
}
fn u_stream(st__a0: vec2f) -> f32 {
var u_p: vec2f = st__a0;
var u_beds: f32 = (((u_p).y + (0.087f * sin(((3.2f * (u_p).x) + 0.4f)))) + (0.039f * sin((8.2f * (u_p).x))));
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 9i))) { break; }
{
{
var u_s: vec2f = ((u_p - (u_gems[u_i]).xy) / (u_gems[u_i]).z);
u_beds = (u_beds - ((((u_gems[u_i]).z * 0.79f) * (u_s).y) / (0.80f + (0.67f * dot((u_s / vec2f(1.61f, 1.0f)), (u_s / vec2f(1.61f, 1.0f)))))));
}
}
continuing {
u_i = (u_i + 1i);
}
}
}
return u_beds;
}
fn u_edge(st__a0: vec2f) -> f32 {
var u_p: vec2f = st__a0;
return ((max((abs(((u_p).y + (0.12f * sin((2.7f * (u_p).x))))) - 0.67f), (((u_p).x + (0.43f * abs(((u_p).y + 0.07f)))) - 1.25f)) + (0.098f * (u_stone((u_p * 9.0f)) - 0.5f))) + (0.042f * (u_stone((u_p * 48.0f)) - 0.5f)));
}
fn u_hostHeight(st__a0: vec2f) -> f32 {
var u_p: vec2f = st__a0;
var u_b: f32 = u_stream(u_p);
var u_bend: f32 = u_stone((u_p * 7.0f));
var u_s: vec2f = vec2f((u_p).x, u_b);
var u_grain: f32 = u_stone((u_s * vec2f(4.2f, 25.0f)));
var u_leaf: f32 = u_field(((u_s * vec2f(14.0f, 106.0f)) + vec2f(0.0f, (1.3f * u_bend))));
var u_quartz: f32 = st__smoothstep_f32(0.56f, 0.77f, (u_grain + (0.059f * cos((u_b * 85.0f)))));
return ((((((0.032f * u_grain) + (0.010f * u_leaf)) + (0.012f * u_bend)) + (0.018f * u_quartz)) + (0.010f * u_field(((u_rot(0.39f) * u_p) * vec2f(41.0f, 95.0f))))) - (0.065f * st__smoothstep_f32((-0.07f), 0.005f, u_edge(u_p))));
}
fn u_study(st__a0: vec2f) -> vec3f {
var u_uv: vec2f = st__a0;
var u_p: vec2f = (u_rot((-0.31f)) * (u_uv - vec2f(0.0f, 0.05f)));
var u_margin: f32 = u_edge(u_p);
var u_floorCol: vec3f = (vec3f(0.26f, 0.253f, 0.229f) * (0.92f + (0.10f * u_field((u_uv * 38.0f)))));
var u_shadow: f32 = exp(((-max(0.0f, u_edge((u_p + vec2f(0.011f, 0.16f))))) * 13.0f));
u_floorCol = (u_floorCol * (1.0f - (0.49f * u_shadow)));
var u_underside: f32 = u_edge((u_p + vec2f(0.027f, 0.104f)));
var u_bed: f32 = u_stream(u_p);
var u_bend: f32 = u_stone((u_p * 7.0f));
var u_schist: vec2f = vec2f((u_p).x, u_bed);
var u_coarse: f32 = u_stone((u_schist * vec2f(4.2f, 25.0f)));
var u_leaf: f32 = u_field(((u_schist * vec2f(14.0f, 106.0f)) + vec2f(0.0f, (1.3f * u_bend))));
var u_mica: f32 = u_field(((u_schist * vec2f(58.0f, 163.0f)) + (0.36f * u_coarse)));
var u_quartz: f32 = st__smoothstep_f32(0.56f, 0.77f, (u_coarse + (0.059f * cos((u_bed * 85.0f)))));
var u_terrain: f32 = u_hostHeight(u_p);
var u_e: f32 = 0.0043f;
var u_gradient: vec2f = (vec2f((u_hostHeight((u_p + vec2f(u_e, 0.0f))) - u_hostHeight((u_p - vec2f(u_e, 0.0f)))), (u_hostHeight((u_p + vec2f(0.0f, u_e))) - u_hostHeight((u_p - vec2f(0.0f, u_e))))) / (2.0f * u_e));
var u_hostN: vec3f = normalize(vec3f(((u_rot(0.31f) * -1.0f) * u_gradient), 1.0f));
var u_lamp: vec3f = normalize(vec3f((-0.42f), 0.66f, 0.70f));
var u_reflectance: f32 = pow(max(0.0f, dot(u_hostN, normalize((u_lamp + vec3f((0.27f * sin(u_iTime)), 0.02f, 1.0f))))), 11.0f);
var u_host: vec3f = mix(vec3f(0.226f, 0.238f, 0.23f), vec3f(0.63f, 0.615f, 0.54f), vec3f(((0.68f * u_quartz) + (0.28f * u_coarse))));
u_host = (u_host * (0.46f + (0.56f * max(0.0f, dot(u_hostN, u_lamp)))));
u_host = (u_host + ((vec3f(0.31f, 0.31f, 0.29f) * u_reflectance) * (0.10f + (0.73f * st__smoothstep_f32(0.44f, 0.70f, u_mica)))));
var u_result: vec3f = mix(u_floorCol, (u_host * (0.37f + (0.12f * u_leaf))), vec3f(u_inside(u_underside, u_pixel())));
u_result = mix(u_result, u_host, vec3f(u_inside(u_margin, u_pixel())));
if ((u_margin > (-0.002f))) {
return u_result;
}
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 9i))) { break; }
{
{
var u_rel: vec2f = (u_p - (u_gems[u_i]).xy);
var u_r: f32 = (u_gems[u_i]).z;
if ((length(u_rel) > (1.43f * u_r))) {
continue;
}
var u_b: f32 = (0.36f + (f32(u_i) * 1.79f));
var u_ax: vec3f = normalize(vec3f(cos(u_b), sin(u_b), (0.33f + (0.66f * fract(((0.58f * f32(u_i)) + 0.22f))))));
var u_ay: vec3f = normalize(cross(vec3f((-0.32f), 0.57f, 0.78f), u_ax));
var u_basis: mat3x3f = mat3x3f(u_ax, u_ay, cross(u_ax, u_ay));
var u_hi: f32 = 4.0f;
var u_lo: f32 = (-4.0f);
var u_face: vec3f = u_ax;
{
var u_j: i32 = 0i;
loop {
if (!((u_j < 3i))) { break; }
{
{
var u_h: i32 = 0i;
loop {
if (!((u_h < 4i))) { break; }
{
{
var u_plane: vec3f = normalize(((u_basis[u_j] * select((-1.0f), 1.0f, (u_h < 2i))) + (u_basis[((u_j + 1i) % 3i)] * select((-1.0f), 1.0f, ((u_h % 2i) == 0i)))));
var st__t0: f32 = u_hi;
var st__t1: f32 = u_lo;
var st__t2: vec3f = u_face;
u_clipPlane(u_rel, u_plane, u_r, &st__t0, &st__t1, &st__t2);
u_hi = st__t0;
u_lo = st__t1;
u_face = st__t2;
}
}
continuing {
u_h = (u_h + 1i);
}
}
}
}
continuing {
u_j = (u_j + 1i);
}
}
}
{
var u_j: i32 = 0i;
loop {
if (!((u_j < 3i))) { break; }
{
{
var u_h: i32 = 0i;
loop {
if (!((u_h < 8i))) { break; }
{
{
var u_weights: vec3f = vec3f(select((-1.0f), 1.0f, ((u_h % 2i) == 0i)), select((-1.0f), 1.0f, (((u_h / 2i) % 2i) == 0i)), select((-1.0f), 1.0f, (u_h < 4i)));
u_weights[u_j] = (u_weights[u_j] * 2.0f);
var st__t3: f32 = u_hi;
var st__t4: f32 = u_lo;
var st__t5: vec3f = u_face;
u_clipPlane(u_rel, normalize((u_basis * u_weights)), (u_r * 1.092f), &st__t3, &st__t4, &st__t5);
u_hi = st__t3;
u_lo = st__t4;
u_face = st__t5;
}
}
continuing {
u_h = (u_h + 1i);
}
}
}
}
continuing {
u_j = (u_j + 1i);
}
}
}
var u_buried: f32 = ((((0.39f * u_r) + 0.032f) - (0.16f * (u_rel).y)) + (0.12f * (u_rel).x));
var u_above: f32 = (((((u_hi - u_buried) - u_terrain) + 0.061f) - (0.021f * u_leaf)) - (0.017f * u_coarse));
if (((u_hi < u_lo) | (u_above <= 0.0f))) {
continue;
}
var u_depth: f32 = ((u_hi - u_lo) / u_r);
var u_ray: vec3f = refract(vec3f(f32(0i), f32(0i), f32((-1i))), u_face, (1.0f / 1.80f));
var u_cloud: f32 = u_stone(((u_rel + (((u_hi - u_lo) * 0.43f) * (u_ray).xy)) * 43.0f));
var u_body: vec3f = (vec3f(0.52f, 0.15f, 0.13f) * exp(((-u_depth) * vec3f(0.42f, 1.45f, 1.71f))));
u_body = (u_body + (vec3f(0.12f, 0.033f, 0.021f) * pow(abs(u_cloud), 2.0f)));
var u_split: f32 = abs(((((u_rel).x - (0.60f * (u_rel).y)) + (0.015f * u_stone((u_rel * 66.0f)))) - (0.32f * u_r)));
u_body = (u_body + ((vec3f(0.13f, 0.046f, 0.034f) * exp(((-u_split) * 260.0f))) * u_cloud));
var u_ref: vec3f = reflect(vec3f(f32(0i), f32(0i), f32((-1i))), u_face);
var u_broad: f32 = (0.077f * max(0.0f, dot(u_face, normalize(vec3f((-0.39f), 0.71f, 0.73f)))));
u_body = (u_body + vec3f(u_broad, (u_broad * 0.78f), (u_broad * 0.73f)));
var u_pane: f32 = (exp((-pow(abs((((((u_ref).x + (0.30f * (u_ref).y)) + (0.42f * sin(u_iTime))) - 0.03f) * 2.6f)), 4.0f))) * st__smoothstep_f32((-0.44f), 0.25f, (u_ref).y));
u_body = (u_body + ((vec3f(0.48f, 0.396f, 0.373f) * u_pane) * (0.40f + (0.60f * pow(abs((1.0f - (u_face).z)), 2.0f)))));
u_body = (u_body * (0.66f + (0.33f * st__smoothstep_f32(0.0f, 0.035f, u_above))));
u_result = mix(u_result, u_body, vec3f(st__smoothstep_f32(0.0f, 0.009f, u_above)));
}
}
continuing {
u_i = (u_i + 1i);
}
}
}
return u_result;
}
fn u_main() {
var u_p: vec2f = (((2.0f * (st__fragCoord).xy) - (u_iResolution).xy) / min(((u_iResolution).xy).x, ((u_iResolution).xy).y));
var u_offset: vec2f = (vec2f(0.28f, (-0.19f)) * u_pixel());
var u_rgb: vec3f = ((u_study((u_p - u_offset)) + u_study((u_p + u_offset))) * 0.5f);
u_fragColor = vec4f(min(max(u_rgb, vec3f(0.0f)), vec3f(1.0f)), 1.0f);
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
