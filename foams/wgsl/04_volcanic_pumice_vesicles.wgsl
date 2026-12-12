// Ported from foams/lib/04_volcanic_pumice_vesicles.glsl with glsl-to-wgsl (naga-backed)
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
struct st__Out {
  @location(0) u_fragColor: vec4f,
}
fn st__rt_f32(x: f32) -> f32 { return x; }
fn st__smoothstep_f32(a: f32, b: f32, x: f32) -> f32 { let up = select(x >= a, x <= a, (bitcast<u32>(b) & ~bitcast<u32>(a) & u32(0x80000000u)) != u32(0u)); let t = select(clamp((x - a) / (b - a), f32(0.0f), f32(1.0f)), select(f32(0.0f), f32(1.0f), up), a == b); return t * t * (3.0f - 2.0f * t); }
fn u_hash13(st__a0: vec3f) -> f32 {
var u_p3: vec3f = st__a0;
u_p3 = fract((u_p3 * 0.1031f));
u_p3 = (u_p3 + dot(u_p3, ((u_p3).zyx + 31.32f)));
return fract((((u_p3).x + (u_p3).y) * (u_p3).z));
}
fn u_hash33(st__a0: vec3f) -> vec3f {
var u_p3: vec3f = st__a0;
u_p3 = fract((u_p3 * vec3f(0.1031f, 0.1030f, 0.0973f)));
u_p3 = (u_p3 + dot(u_p3, ((u_p3).yxz + 33.33f)));
return fract((((u_p3).xxy + (u_p3).yxx) * (u_p3).zyx));
}
fn u_vnoise(st__a0: vec3f) -> f32 {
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
fn u_fbm3(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_v: f32 = 0.0f;
var u_a: f32 = 0.5f;
var u_rot: mat3x3f = mat3x3f(0.80f, 0.60f, 0.00f, (-0.60f), 0.80f, 0.00f, 0.00f, 0.00f, 1.00f);
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 3i))) { break; }
{
{
u_v = (u_v + (u_a * u_vnoise(u_p)));
u_p = (((u_rot * u_p) * 2.04f) + vec3f(13.7f, 7.1f, 19.3f));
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
fn u_fbm4(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_v: f32 = 0.0f;
var u_a: f32 = 0.5f;
var u_rot: mat3x3f = mat3x3f(0.80f, 0.60f, 0.00f, (-0.60f), 0.80f, 0.00f, 0.00f, 0.00f, 1.00f);
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 4i))) { break; }
{
{
u_v = (u_v + (u_a * u_vnoise(u_p)));
u_p = (((u_rot * u_p) * 2.03f) + vec3f(11.3f, 5.7f, 17.9f));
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
fn u_smin(st__a0: f32, st__a1: f32, st__a2: f32) -> f32 {
var u_a: f32 = st__a0;
var u_b: f32 = st__a1;
var u_k: f32 = st__a2;
var u_h: f32 = min(max((0.5f + ((0.5f * (u_b - u_a)) / u_k)), 0.0f), 1.0f);
return (mix(u_b, u_a, u_h) - ((u_k * u_h) * (1.0f - u_h)));
}
fn u_smax(st__a0: f32, st__a1: f32, st__a2: f32) -> f32 {
var u_a: f32 = st__a0;
var u_b: f32 = st__a1;
var u_k: f32 = st__a2;
return (-u_smin((-u_a), (-u_b), u_k));
}
fn u_toFlowSpace(st__a0: vec3f) -> vec3f {
var u_p: vec3f = st__a0;
const u_flowMat: mat3x3f = mat3x3f(0.832f, 0.416f, 0.367f, (-0.464f), 0.884f, 0.056f, (-0.301f), (-0.217f), 0.929f);
var u_q: vec3f = (u_flowMat * (u_p - vec3f(0.0f, 0.58f, 0.0f)));
u_q.y = (u_q.y + (0.055f * sin((((u_q).x * 2.6f) + ((u_q).z * 1.4f)))));
u_q.z = (u_q.z + (0.045f * cos((((u_q).x * 2.2f) - ((u_q).y * 1.7f)))));
return u_q;
}
fn u_vesicleLayer(st__a0: vec3f, st__a1: f32, st__a2: f32, st__a3: f32, st__a4: vec3f) -> vec2f {
var u_p: vec3f = st__a0;
var u_density: f32 = st__a1;
var u_rMin: f32 = st__a2;
var u_rMax: f32 = st__a3;
var u_seedOffset: vec3f = st__a4;
var u_base: vec3f = floor((u_p - 0.5f));
var u_d1: f32 = 1e5f;
var u_d2: f32 = 1e5f;
{
var u_z: i32 = 0i;
loop {
if (!((u_z <= 1i))) { break; }
{
{
{
var u_y: i32 = 0i;
loop {
if (!((u_y <= 1i))) { break; }
{
{
{
var u_x: i32 = 0i;
loop {
if (!((u_x <= 1i))) { break; }
{
{
var u_cell: vec3f = (u_base + vec3f(f32(u_x), f32(u_y), f32(u_z)));
var u_h: vec3f = u_hash33((u_cell + u_seedOffset));
var u_occ: f32 = u_hash13((((u_cell * 1.73f) + u_seedOffset) + 4.19f));
if ((u_occ > u_density)) {
continue;
}
var u_center: vec3f = (u_cell + mix(vec3f(0.20f), vec3f(0.80f), u_h));
var u_rad: f32 = mix(u_rMin, u_rMax, fract((((u_h).x * 7.13f) + ((u_h).z * 3.71f))));
var u_d: f32 = (length((u_p - u_center)) - u_rad);
if ((u_d < u_d1)) {
{
u_d2 = u_d1;
u_d1 = u_d;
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
return vec2f(u_d1, u_d2);
}
fn u_mapRockHull(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_q: vec3f = (u_p - vec3f(0.0f, 0.58f, 0.0f));
var u_nLow: f32 = (u_fbm3(((u_q * 1.75f) + vec3f(2.4f, 1.1f, 3.7f))) - 0.5f);
var u_nRidge: f32 = abs((u_vnoise(((u_q * 3.8f) + vec3f(5.2f, 2.9f, 1.4f))) - 0.5f));
var u_disp: f32 = ((u_nLow * 0.145f) + ((0.25f - u_nRidge) * 0.045f));
var u_d: f32 = (-1e5f);
u_d = u_smax(u_d, (dot(u_q, normalize(vec3f(0.00f, 0.96f, 0.28f))) - 0.54f), 0.055f);
u_d = u_smax(u_d, (dot(u_q, normalize(vec3f(0.35f, 0.88f, (-0.32f)))) - 0.50f), 0.055f);
u_d = u_smax(u_d, (dot(u_q, normalize(vec3f((-0.78f), 0.56f, 0.26f))) - 0.56f), 0.048f);
u_d = u_smax(u_d, (dot(u_q, normalize(vec3f(0.86f, 0.34f, 0.38f))) - 0.62f), 0.048f);
u_d = u_smax(u_d, (dot(u_q, normalize(vec3f(0.72f, 0.22f, (-0.66f)))) - 0.58f), 0.050f);
u_d = u_smax(u_d, (dot(u_q, normalize(vec3f((-0.88f), (-0.18f), (-0.44f)))) - 0.56f), 0.048f);
u_d = u_smax(u_d, (dot(u_q, normalize(vec3f((-0.62f), (-0.22f), 0.75f))) - 0.58f), 0.045f);
u_d = u_smax(u_d, (dot(u_q, normalize(vec3f(0.18f, (-0.12f), 0.98f))) - 0.55f), 0.045f);
u_d = u_smax(u_d, (dot(u_q, normalize(vec3f((-0.14f), 0.08f, (-0.98f)))) - 0.54f), 0.050f);
u_d = u_smax(u_d, (dot(u_q, normalize(vec3f(0.58f, (-0.68f), 0.44f))) - 0.56f), 0.050f);
u_d = u_smax(u_d, (dot(u_q, normalize(vec3f((-0.55f), (-0.72f), (-0.42f)))) - 0.56f), 0.050f);
u_d = (u_d + u_disp);
var u_basePlane: f32 = (((-(u_p).y) + 0.002f) + (0.008f * u_vnoise((u_p * 7.0f))));
u_d = u_smax(u_d, u_basePlane, 0.022f);
return u_d;
}
fn u_mapSlicePlane(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_openAmt: f32 = min(max(u_uOpen, 0.0f), 1.0f);
if ((u_openAmt <= 0.0001f)) {
return (-10.0f);
}
var u_nSlice: vec3f = normalize(vec3f(0.28f, 0.18f, 0.943f));
var u_offset: f32 = mix(0.84f, (-0.06f), u_openAmt);
var u_microSaw: f32 = ((u_vnoise((u_p * 18.0f)) - 0.5f) * 0.003f);
return ((dot((u_p - vec3f(0.0f, 0.56f, 0.0f)), u_nSlice) - u_offset) + u_microSaw);
}
fn u_mapVesicles(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_q: vec3f = u_toFlowSpace(u_p);
var u_s1: vec3f = vec3f(2.25f, 4.95f, 4.95f);
var u_v1: vec2f = u_vesicleLayer((u_q * u_s1), 0.68f, 0.24f, 0.44f, vec3f(1.3f, 4.7f, 9.1f));
var u_d1: f32 = ((u_v1).x / 4.95f);
var u_s2: vec3f = vec3f(5.6f, 10.4f, 10.4f);
var u_v2: vec2f = u_vesicleLayer((u_q * u_s2), 0.82f, 0.22f, 0.41f, vec3f(21.7f, 13.2f, 5.9f));
var u_d2: f32 = ((u_v2).x / 10.4f);
var u_s3: vec3f = vec3f(14.5f, 21.0f, 21.0f);
var u_v3: vec2f = u_vesicleLayer((u_q * u_s3), 0.86f, 0.20f, 0.37f, vec3f(47.1f, 31.8f, 19.4f));
var u_d3: f32 = ((u_v3).x / 21.0f);
var u_dCav: f32 = u_smin(u_d1, u_d2, 0.008f);
u_dCav = u_smin(u_dCav, u_d3, 0.0035f);
return u_dCav;
}
fn u_mapHero(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_dBound: f32 = (length((u_p - vec3f(0.0f, 0.58f, 0.0f))) - 1.18f);
if ((u_dBound > 0.14f)) {
return u_dBound;
}
var u_dHull: f32 = u_mapRockHull(u_p);
var u_dSlice: f32 = u_mapSlicePlane(u_p);
var u_dBody: f32 = u_smax(u_dHull, u_dSlice, 0.006f);
if ((u_dBody > 0.08f)) {
return u_dBody;
}
var u_dCav: f32 = u_mapVesicles(u_p);
var u_dPumice: f32 = u_smax(u_dBody, (-u_dCav), 0.0045f);
return u_dPumice;
}
fn u_map(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_dBench: f32 = (u_p).y;
var u_dHero: f32 = u_mapHero(u_p);
return min(u_dBench, u_dHero);
}
fn u_calcNormal(st__a0: vec3f) -> vec3f {
var u_p: vec3f = st__a0;
const u_e: f32 = 0.00075f;
const u_k: vec2f = vec2f(1.0f, (-1.0f));
return normalize((((((u_k).xyy * u_map((u_p + ((u_k).xyy * st__rt_f32(u_e))))) + ((u_k).yyx * u_map((u_p + ((u_k).yyx * st__rt_f32(u_e)))))) + ((u_k).yxy * u_map((u_p + ((u_k).yxy * st__rt_f32(u_e)))))) + ((u_k).xxx * u_map((u_p + ((u_k).xxx * st__rt_f32(u_e)))))));
}
fn u_calcSoftShadow(st__a0: vec3f, st__a1: vec3f, st__a2: f32, st__a3: f32, st__a4: f32) -> f32 {
var u_ro: vec3f = st__a0;
var u_rd: vec3f = st__a1;
var u_tMin: f32 = st__a2;
var u_tMax: f32 = st__a3;
var u_k: f32 = st__a4;
var u_res: f32 = 1.0f;
var u_t: f32 = u_tMin;
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 48i))) { break; }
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
var u_i: i32 = 0i;
loop {
if (!((u_i < 6i))) { break; }
{
{
var u_h: f32 = (0.012f + (((0.038f * f32(u_i)) * f32(u_i)) * 0.42f));
var u_d: f32 = u_map((u_p + (u_n * u_h)));
u_occ = (u_occ + (min(max(((u_h - u_d) / u_h), 0.0f), 1.0f) * u_sca));
u_sca = (u_sca * 0.68f);
}
}
continuing {
u_i = (u_i + 1i);
}
}
}
return min(max((1.0f - (0.72f * u_occ)), 0.06f), 1.0f);
}
fn u_sampleStudioEnv(st__a0: vec3f, st__a1: i32) -> vec3f {
var u_rd: vec3f = st__a0;
var u_lightMode: i32 = st__a1;
var u_y: f32 = (u_rd).y;
var u_col: vec3f = mix(vec3f(0.032f, 0.033f, 0.036f), vec3f(0.078f, 0.080f, 0.085f), vec3f(st__smoothstep_f32((-0.2f), 0.75f, u_y)));
if ((u_lightMode == 0i)) {
{
var u_keyBox: f32 = st__smoothstep_f32(0.68f, 0.90f, dot(u_rd, normalize(vec3f((-0.62f), 0.66f, 0.42f))));
var u_fillBox: f32 = st__smoothstep_f32(0.55f, 0.86f, dot(u_rd, normalize(vec3f(0.76f, 0.42f, 0.49f))));
var u_rimStrip: f32 = st__smoothstep_f32(0.74f, 0.93f, dot(u_rd, normalize(vec3f(0.18f, 0.58f, (-0.79f)))));
var u_topScrim: f32 = st__smoothstep_f32(0.50f, 0.92f, u_y);
u_col = (u_col + ((vec3f(1.15f, 1.11f, 1.05f) * u_keyBox) * 1.45f));
u_col = (u_col + ((vec3f(0.52f, 0.57f, 0.65f) * u_fillBox) * 0.55f));
u_col = (u_col + ((vec3f(0.95f, 0.97f, 1.02f) * u_rimStrip) * 0.95f));
u_col = (u_col + (vec3f(0.22f, 0.23f, 0.25f) * u_topScrim));
var u_negLeft: f32 = st__smoothstep_f32(0.72f, 0.94f, dot(u_rd, normalize(vec3f((-0.92f), (-0.05f), (-0.38f)))));
var u_negRight: f32 = st__smoothstep_f32(0.72f, 0.94f, dot(u_rd, normalize(vec3f(0.94f, (-0.08f), (-0.32f)))));
u_col = (u_col * (1.0f - (0.72f * max(u_negLeft, u_negRight))));
}
} else {
if ((u_lightMode == 1i)) {
{
var u_keyBox: f32 = st__smoothstep_f32(0.68f, 0.90f, dot(u_rd, normalize(vec3f((-0.58f), 0.68f, 0.45f))));
var u_fillBox: f32 = st__smoothstep_f32(0.55f, 0.86f, dot(u_rd, normalize(vec3f(0.74f, 0.44f, 0.50f))));
var u_rimStrip: f32 = st__smoothstep_f32(0.75f, 0.94f, dot(u_rd, normalize(vec3f(0.12f, 0.58f, (-0.80f)))));
u_col = vec3f(mix(0.036f, 0.085f, st__smoothstep_f32((-0.2f), 0.8f, u_y)));
u_col = (u_col + (vec3f(1.38f) * u_keyBox));
u_col = (u_col + (vec3f(0.42f) * u_fillBox));
u_col = (u_col + (vec3f(0.82f) * u_rimStrip));
var u_negFlag: f32 = st__smoothstep_f32(0.74f, 0.95f, (abs((u_rd).x) * (1.0f - abs((u_rd).y))));
u_col = (u_col * (1.0f - (0.65f * u_negFlag)));
}
} else {
if ((u_lightMode == 2i)) {
{
var u_rakeBox: f32 = st__smoothstep_f32(0.76f, 0.94f, dot(u_rd, normalize(vec3f((-0.94f), 0.24f, 0.24f))));
var u_weakFill: f32 = st__smoothstep_f32(0.50f, 0.85f, dot(u_rd, normalize(vec3f(0.68f, 0.55f, 0.48f))));
u_col = (u_col * 0.65f);
u_col = (u_col + ((vec3f(1.25f, 1.18f, 1.08f) * u_rakeBox) * 1.65f));
u_col = (u_col + ((vec3f(0.28f, 0.31f, 0.36f) * u_weakFill) * 0.45f));
var u_negTop: f32 = st__smoothstep_f32(0.65f, 0.92f, dot(u_rd, normalize(vec3f(0.25f, 0.88f, (-0.40f)))));
u_col = (u_col * (1.0f - (0.60f * u_negTop)));
}
} else {
{
var u_backBox: f32 = st__smoothstep_f32(0.60f, 0.88f, dot(u_rd, normalize(vec3f((-0.12f), 0.42f, (-0.90f)))));
var u_bounceFill: f32 = st__smoothstep_f32(0.45f, 0.85f, dot(u_rd, normalize(vec3f(0.10f, 0.32f, 0.94f))));
u_col = (u_col * 0.70f);
u_col = (u_col + ((vec3f(1.32f, 1.24f, 1.12f) * u_backBox) * 1.85f));
u_col = (u_col + ((vec3f(0.32f, 0.34f, 0.38f) * u_bounceFill) * 0.48f));
var u_negSide: f32 = st__smoothstep_f32(0.70f, 0.94f, abs((u_rd).x));
u_col = (u_col * (1.0f - (0.68f * u_negSide)));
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
return (u_a2 / (((u_PI * u_d) * u_d) + 1e-5f));
}
fn u_G_SchlickGGX(st__a0: f32, st__a1: f32, st__a2: f32) -> f32 {
var u_NoV: f32 = st__a0;
var u_NoL: f32 = st__a1;
var u_rough: f32 = st__a2;
var u_r: f32 = (u_rough + 1.0f);
var u_k: f32 = ((u_r * u_r) / 8.0f);
var u_gv: f32 = (u_NoV / ((u_NoV * (1.0f - u_k)) + u_k));
var u_gl: f32 = (u_NoL / ((u_NoL * (1.0f - u_k)) + u_k));
return (u_gv * u_gl);
}
fn u_F_Schlick(st__a0: f32, st__a1: vec3f) -> vec3f {
var u_cosTheta: f32 = st__a0;
var u_F0: vec3f = st__a1;
return (u_F0 + ((1.0f - u_F0) * pow(min(max((1.0f - u_cosTheta), 0.0f), 1.0f), 5.0f)));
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
fn u_perturbPumiceNormal(st__a0: vec3f, st__a1: vec3f, st__a2: f32) -> vec3f {
var u_p: vec3f = st__a0;
var u_N: vec3f = st__a1;
var u_cavityMask: f32 = st__a2;
var u_q: vec3f = u_toFlowSpace(u_p);
var u_qs: vec3f = (u_q * vec3f(28.0f, 48.0f, 48.0f));
const u_e: f32 = 0.08f;
var u_c0: f32 = u_fbm3(u_qs);
var u_cx: f32 = (u_fbm3((u_qs + vec3f(u_e, 0.0f, 0.0f))) - u_c0);
var u_cy: f32 = (u_fbm3((u_qs + vec3f(0.0f, u_e, 0.0f))) - u_c0);
var u_cz: f32 = (u_fbm3((u_qs + vec3f(0.0f, 0.0f, u_e))) - u_c0);
var u_grad: vec3f = (vec3f(u_cx, u_cy, u_cz) / u_e);
u_grad = (u_grad - (u_N * dot(u_grad, u_N)));
var u_strength: f32 = mix(0.20f, 0.12f, u_cavityMask);
return normalize((u_N - (u_grad * u_strength)));
}
fn u_inspectPumicePoint(st__a0: vec3f, u_cavityDepth: ptr<function, f32>, u_rimMask: ptr<function, f32>, u_septumMask: ptr<function, f32>, u_cutMask: ptr<function, f32>) {
var u_p: vec3f = st__a0;
var u_dHull: f32 = u_mapRockHull(u_p);
var u_dSlice: f32 = u_mapSlicePlane(u_p);
var u_dBody: f32 = u_smax(u_dHull, u_dSlice, 0.006f);
(*u_cavityDepth) = min(max(((-u_dBody) / 0.16f), 0.0f), 1.0f);
(*u_cutMask) = select(0.0f, (st__smoothstep_f32(0.025f, 0.002f, abs(u_dSlice)) * step(u_dHull, 0.01f)), (u_uOpen > 0.001f));
var u_q: vec3f = u_toFlowSpace(u_p);
var u_v1: vec2f = u_vesicleLayer((u_q * vec3f(2.25f, 4.95f, 4.95f)), 0.68f, 0.24f, 0.44f, vec3f(1.3f, 4.7f, 9.1f));
var u_v2: vec2f = u_vesicleLayer((u_q * vec3f(5.6f, 10.4f, 10.4f)), 0.82f, 0.22f, 0.41f, vec3f(21.7f, 13.2f, 5.9f));
var u_sep1: f32 = st__smoothstep_f32(0.28f, 0.02f, abs(((u_v1).y - (u_v1).x)));
var u_sep2: f32 = st__smoothstep_f32(0.32f, 0.03f, abs(((u_v2).y - (u_v2).x)));
(*u_septumMask) = min(max(max(u_sep1, (u_sep2 * 0.85f)), 0.0f), 1.0f);
(*u_rimMask) = (st__smoothstep_f32(0.032f, 0.002f, abs(u_dBody)) * st__smoothstep_f32(0.04f, 0.0f, min(((u_v1).x / 4.95f), ((u_v2).x / 10.4f))));
(*u_rimMask) = min(max(((*u_rimMask) + ((*u_septumMask) * 0.55f)), 0.0f), 1.0f);
}
fn u_getLights(st__a0: i32, u_L1: ptr<function, vec3f>, u_C1: ptr<function, vec3f>, u_L2: ptr<function, vec3f>, u_C2: ptr<function, vec3f>, u_L3: ptr<function, vec3f>, u_C3: ptr<function, vec3f>) {
var u_mode: i32 = st__a0;
if ((u_mode == 0i)) {
{
(*u_L1) = normalize(vec3f((-0.62f), 0.66f, 0.42f));
(*u_C1) = vec3f(2.35f, 2.26f, 2.12f);
(*u_L2) = normalize(vec3f(0.78f, 0.42f, 0.46f));
(*u_C2) = vec3f(0.68f, 0.74f, 0.84f);
(*u_L3) = normalize(vec3f(0.18f, 0.54f, (-0.82f)));
(*u_C3) = vec3f(1.35f, 1.38f, 1.44f);
}
} else {
if ((u_mode == 1i)) {
{
(*u_L1) = normalize(vec3f((-0.58f), 0.68f, 0.45f));
(*u_C1) = vec3f(2.30f);
(*u_L2) = normalize(vec3f(0.75f, 0.44f, 0.49f));
(*u_C2) = vec3f(0.68f);
(*u_L3) = normalize(vec3f(0.14f, 0.56f, (-0.82f)));
(*u_C3) = vec3f(1.15f);
}
} else {
if ((u_mode == 2i)) {
{
(*u_L1) = normalize(vec3f((-0.94f), 0.22f, 0.25f));
(*u_C1) = vec3f(2.85f, 2.68f, 2.45f);
(*u_L2) = normalize(vec3f(0.68f, 0.54f, 0.49f));
(*u_C2) = vec3f(0.45f, 0.49f, 0.56f);
(*u_L3) = normalize(vec3f(0.28f, 0.42f, (-0.86f)));
(*u_C3) = vec3f(0.82f, 0.85f, 0.90f);
}
} else {
{
(*u_L1) = normalize(vec3f((-0.14f), 0.42f, (-0.90f)));
(*u_C1) = vec3f(2.95f, 2.78f, 2.52f);
(*u_L2) = normalize(vec3f(0.52f, 0.58f, 0.62f));
(*u_C2) = vec3f(0.55f, 0.58f, 0.64f);
(*u_L3) = normalize(vec3f((-0.76f), 0.36f, (-0.54f)));
(*u_C3) = vec3f(1.45f, 1.40f, 1.32f);
}
}
}
}
}
fn u_shadePBR(st__a0: vec3f, st__a1: vec3f, st__a2: vec3f, st__a3: vec3f, st__a4: vec3f, st__a5: f32, st__a6: vec3f, st__a7: f32) -> vec3f {
var u_N: vec3f = st__a0;
var u_V: vec3f = st__a1;
var u_L: vec3f = st__a2;
var u_lightCol: vec3f = st__a3;
var u_albedo: vec3f = st__a4;
var u_rough: f32 = st__a5;
var u_F0: vec3f = st__a6;
var u_shadow: f32 = st__a7;
var u_H: vec3f = normalize((u_V + u_L));
var u_NoL: f32 = max(dot(u_N, u_L), 0.0f);
var u_NoV: f32 = max(dot(u_N, u_V), 0.001f);
var u_NoH: f32 = max(dot(u_N, u_H), 0.0f);
var u_VoH: f32 = max(dot(u_V, u_H), 0.0f);
var u_F: vec3f = u_F_Schlick(u_VoH, u_F0);
var u_D: f32 = u_D_GGX(u_NoH, u_rough);
var u_G: f32 = u_G_SchlickGGX(u_NoV, u_NoL, u_rough);
var u_spec: vec3f = (((u_D * u_G) * u_F) / (((4.0f * u_NoV) * u_NoL) + 0.001f));
var u_kD: vec3f = (1.0f - u_F);
var u_diff: vec3f = ((u_kD * u_albedo) / u_PI);
return ((((u_diff + u_spec) * u_lightCol) * u_NoL) * u_shadow);
}
fn u_main() {
var u_uv: vec2f = (((st__fragCoord).xy - (0.5f * (u_iResolution).xy)) / ((u_iResolution).xy).y);
var u_sway: f32 = (sin((u_iTime * 0.24f)) * 0.14f);
var u_target: vec3f;
var u_ro: vec3f;
var u_focal: f32;
if ((u_uCamMode == 1i)) {
{
var u_ang: f32 = (0.38f + (u_sway * 0.55f));
u_target = vec3f(0.06f, 0.62f, (0.18f - (u_uOpen * 0.16f)));
u_ro = (u_target + vec3f((sin(u_ang) * 1.28f), 0.34f, (cos(u_ang) * 1.28f)));
u_focal = 2.65f;
}
} else {
{
var u_ang: f32 = (0.42f + u_sway);
u_target = vec3f(0.0f, 0.54f, 0.0f);
u_ro = vec3f((sin(u_ang) * 3.05f), 1.38f, (cos(u_ang) * 3.05f));
u_focal = 2.15f;
}
}
var u_fwd: vec3f = normalize((u_target - u_ro));
var u_right: vec3f = normalize(cross(u_fwd, vec3f(0.0f, 1.0f, 0.0f)));
var u_up: vec3f = cross(u_right, u_fwd);
var u_rd: vec3f = normalize((((u_fwd * u_focal) + (u_right * (u_uv).x)) + (u_up * (u_uv).y)));
var u_t: f32 = 0.0f;
var u_tMax: f32 = 14.0f;
var u_hit: bool = false;
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 140i))) { break; }
{
{
var u_p: vec3f = (u_ro + (u_rd * u_t));
var u_d: f32 = u_map(u_p);
if ((u_d < 0.00055f)) {
{
u_hit = true;
break;
}
}
u_t = (u_t + (u_d * 0.78f));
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
if ((!u_hit)) {
{
u_col = u_sampleStudioEnv(u_rd, u_uLightMode);
}
} else {
{
var u_p: vec3f = (u_ro + (u_rd * u_t));
var u_dHero: f32 = u_mapHero(u_p);
var u_isBench: bool = ((u_p).y <= (u_dHero + 0.001f));
var st__t0: vec3f;
if (u_isBench) {
st__t0 = vec3f(0.0f, 1.0f, 0.0f);
} else {
st__t0 = u_calcNormal(u_p);
}
var u_N: vec3f = st__t0;
var u_V: vec3f = (-u_rd);
var u_L1: vec3f;
var u_C1: vec3f;
var u_L2: vec3f;
var u_C2: vec3f;
var u_L3: vec3f;
var u_C3: vec3f;
var st__t1: vec3f = u_L1;
var st__t2: vec3f = u_C1;
var st__t3: vec3f = u_L2;
var st__t4: vec3f = u_C2;
var st__t5: vec3f = u_L3;
var st__t6: vec3f = u_C3;
u_getLights(u_uLightMode, &st__t1, &st__t2, &st__t3, &st__t4, &st__t5, &st__t6);
u_L1 = st__t1;
u_C1 = st__t2;
u_L2 = st__t3;
u_C2 = st__t4;
u_L3 = st__t5;
u_C3 = st__t6;
var u_ao: f32 = u_calcAO(u_p, u_N);
var u_sh1: f32 = u_calcSoftShadow((u_p + (u_N * 0.014f)), u_L1, 0.025f, 4.5f, 14.0f);
var u_sh3: f32 = u_calcSoftShadow((u_p + (u_N * 0.014f)), u_L3, 0.025f, 4.5f, 10.0f);
if (u_isBench) {
{
var u_grain: f32 = u_fbm4((u_p * 11.5f));
var u_microGrain: f32 = u_vnoise((u_p * 52.0f));
var u_radial: f32 = exp(((-dot((u_p).xz, (u_p).xz)) * 0.14f));
var u_benchAlbedo: vec3f = ((vec3f(0.044f, 0.046f, 0.050f) * (0.86f + (0.28f * u_grain))) * (0.94f + (0.12f * u_microGrain)));
u_benchAlbedo = (u_benchAlbedo * mix(0.65f, 1.08f, u_radial));
var u_benchRough: f32 = mix(0.52f, 0.68f, u_grain);
var u_F0: vec3f = vec3f(0.035f);
var u_Nb: vec3f = normalize((u_N + (vec3f((u_vnoise((u_p * 38.0f)) - 0.5f), 0.0f, (u_vnoise(((u_p * 38.0f) + 7.1f)) - 0.5f)) * 0.035f)));
u_col = vec3f(0.0f);
u_col = (u_col + u_shadePBR(u_Nb, u_V, u_L1, u_C1, u_benchAlbedo, u_benchRough, u_F0, u_sh1));
u_col = (u_col + u_shadePBR(u_Nb, u_V, u_L2, u_C2, u_benchAlbedo, u_benchRough, u_F0, 0.85f));
u_col = (u_col + u_shadePBR(u_Nb, u_V, u_L3, u_C3, u_benchAlbedo, u_benchRough, u_F0, u_sh3));
var u_R: vec3f = reflect((-u_V), u_Nb);
var u_envSpec: vec3f = u_sampleStudioEnv(u_R, u_uLightMode);
var u_envDiff: vec3f = u_sampleStudioEnv(u_Nb, u_uLightMode);
var u_Fv: vec3f = u_F_Schlick(max(dot(u_Nb, u_V), 0.0f), u_F0);
u_col = (u_col + (((u_benchAlbedo * u_envDiff) * 0.55f) * u_ao));
u_col = (u_col + ((((u_envSpec * u_Fv) * (1.0f - u_benchRough)) * 0.55f) * u_ao));
var u_distFade: f32 = st__smoothstep_f32(4.0f, 12.5f, u_t);
u_col = mix(u_col, u_sampleStudioEnv(u_rd, u_uLightMode), vec3f(u_distFade));
}
} else {
{
var u_cavityDepth: f32;
var u_rimMask: f32;
var u_septumMask: f32;
var u_cutMask: f32;
var st__t7: f32 = u_cavityDepth;
var st__t8: f32 = u_rimMask;
var st__t9: f32 = u_septumMask;
var st__t10: f32 = u_cutMask;
u_inspectPumicePoint(u_p, &st__t7, &st__t8, &st__t9, &st__t10);
u_cavityDepth = st__t7;
u_rimMask = st__t8;
u_septumMask = st__t9;
u_cutMask = st__t10;
var u_qFlow: vec3f = u_toFlowSpace(u_p);
var u_Np: vec3f = u_perturbPumiceNormal(u_p, u_N, u_cavityDepth);
var u_band: f32 = u_fbm3(vec3f(((u_qFlow).x * 1.4f), ((u_qFlow).y * 5.8f), ((u_qFlow).z * 5.8f)));
var u_fineVar: f32 = u_fbm4((u_qFlow * 16.0f));
var u_speck: f32 = st__smoothstep_f32(0.86f, 0.94f, u_vnoise((u_qFlow * 42.0f)));
var u_creamGlass: vec3f = vec3f(0.79f, 0.76f, 0.70f);
var u_ashGray: vec3f = vec3f(0.58f, 0.57f, 0.54f);
var u_paleRim: vec3f = vec3f(0.86f, 0.84f, 0.79f);
var u_deepDust: vec3f = vec3f(0.16f, 0.155f, 0.148f);
var u_albedo: vec3f = mix(u_ashGray, u_creamGlass, vec3f(st__smoothstep_f32(0.28f, 0.72f, u_band)));
u_albedo = (u_albedo * (0.90f + (0.20f * u_fineVar)));
u_albedo = mix(u_albedo, (vec3f(0.82f, 0.80f, 0.75f) * (0.92f + (0.16f * u_fineVar))), vec3f((u_cutMask * 0.45f)));
u_albedo = mix(u_albedo, u_paleRim, vec3f((u_rimMask * 0.32f)));
u_albedo = mix(u_albedo, u_deepDust, vec3f((st__smoothstep_f32(0.08f, 0.88f, u_cavityDepth) * 0.78f)));
u_albedo = mix(u_albedo, vec3f(0.11f, 0.105f, 0.10f), vec3f(((u_speck * 0.55f) * (1.0f - u_cavityDepth))));
var u_baseRough: f32 = mix(0.66f, 0.42f, u_rimMask);
u_baseRough = mix(u_baseRough, 0.78f, (u_cavityDepth * 0.65f));
u_baseRough = min(max((u_baseRough - (0.10f * u_septumMask)), 0.22f), 0.85f);
var u_F0: vec3f = vec3f(0.042f);
u_col = vec3f(0.0f);
u_col = (u_col + u_shadePBR(u_Np, u_V, u_L1, u_C1, u_albedo, u_baseRough, u_F0, u_sh1));
u_col = (u_col + u_shadePBR(u_Np, u_V, u_L2, u_C2, u_albedo, u_baseRough, u_F0, 0.82f));
u_col = (u_col + u_shadePBR(u_Np, u_V, u_L3, u_C3, u_albedo, u_baseRough, u_F0, u_sh3));
var u_sparkleNoise: f32 = u_vnoise(((u_qFlow * 78.0f) + (u_Np * 2.4f)));
var u_glintMask: f32 = ((st__smoothstep_f32(0.68f, 0.92f, u_sparkleNoise) * (0.35f + (0.65f * u_rimMask))) * (1.0f - (u_cavityDepth * 0.65f)));
var u_H1: vec3f = normalize((u_V + u_L1));
var u_H3: vec3f = normalize((u_V + u_L3));
var u_glint1: f32 = (pow(max(dot(u_Np, u_H1), 0.0f), 96.0f) * u_sh1);
var u_glint3: f32 = (pow(max(dot(u_Np, u_H3), 0.0f), 80.0f) * u_sh3);
u_col = (u_col + ((((u_C1 * u_glint1) + (u_C3 * u_glint3)) * u_glintMask) * 0.55f));
var u_thick1: f32 = min(max((1.0f + (u_mapHero((u_p + (u_L1 * 0.055f))) * 14.0f)), 0.0f), 1.0f);
var u_thick3: f32 = min(max((1.0f + (u_mapHero((u_p + (u_L3 * 0.055f))) * 14.0f)), 0.0f), 1.0f);
var u_thinness: f32 = min(max(((0.35f + (0.65f * u_rimMask)) * (0.4f + (0.6f * u_septumMask))), 0.0f), 1.0f);
var u_backScatter1: f32 = (pow(min(max(dot(u_V, ((-u_L1) + (u_Np * 0.35f))), 0.0f), 1.0f), 3.0f) * u_thick1);
var u_backScatter3: f32 = (pow(min(max(dot(u_V, ((-u_L3) + (u_Np * 0.35f))), 0.0f), 1.0f), 3.0f) * u_thick3);
var u_sssTint: vec3f = vec3f(0.95f, 0.86f, 0.72f);
var u_sssBoost: f32 = select(0.72f, 1.55f, (u_uLightMode == 3i));
u_col = (u_col + ((((u_sssTint * ((u_C1 * u_backScatter1) + (u_C3 * u_backScatter3))) * u_thinness) * u_sssBoost) * 0.42f));
var u_R: vec3f = reflect((-u_V), u_Np);
var u_envDiff: vec3f = u_sampleStudioEnv(u_Np, u_uLightMode);
var u_envSpec: vec3f = u_sampleStudioEnv(u_R, u_uLightMode);
var u_Fv: vec3f = u_F_Schlick(max(dot(u_Np, u_V), 0.0f), u_F0);
var u_cavAO: f32 = (u_ao * mix(1.0f, 0.34f, st__smoothstep_f32(0.15f, 0.95f, u_cavityDepth)));
u_col = (u_col + (((u_albedo * u_envDiff) * 0.68f) * u_cavAO));
u_col = (u_col + (((u_envSpec * u_Fv) * mix(0.28f, 0.85f, u_rimMask)) * u_ao));
var u_downMask: f32 = min(max((((-(u_Np).y) * 0.5f) + 0.5f), 0.0f), 1.0f);
u_col = (u_col + (((u_albedo * vec3f(0.05f, 0.052f, 0.056f)) * u_downMask) * u_ao));
}
}
}
}
if ((u_uLightMode == 1i)) {
{
var u_lum: f32 = dot(u_col, vec3f(0.2126f, 0.7152f, 0.0722f));
u_col = vec3f(u_lum);
}
}
u_col = (u_col * 0.92f);
u_col = u_acesToneMap(u_col);
u_col = mix(vec3f(0.022f), u_col, vec3f(0.978f));
u_col = pow(max(u_col, vec3f(0.0f)), vec3f((1.0f / 2.2f)));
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
