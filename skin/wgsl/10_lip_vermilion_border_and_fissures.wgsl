// Ported from skin/lib/10_lip_vermilion_border_and_fissures.glsl with glsl-to-wgsl (naga-backed)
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
const u_LIP_SPAN: f32 = 0.84f;
struct t_LipFields {
  u_vermilionMask: f32,
  u_upperMask: f32,
  u_lowerMask: f32,
  u_upBell: f32,
  u_loBell: f32,
  u_whiteRoll: f32,
  u_cleftDepth: f32,
  u_uUpper: f32,
  u_uLower: f32,
  u_spanEnv: f32,
}
struct st__Out {
  @location(0) u_fragColor: vec4f,
}
fn st__smoothstep_f32(a: f32, b: f32, x: f32) -> f32 { let up = select(x >= a, x <= a, (bitcast<u32>(b) & ~bitcast<u32>(a) & u32(0x80000000u)) != u32(0u)); let t = select(clamp((x - a) / (b - a), f32(0.0f), f32(1.0f)), select(f32(0.0f), f32(1.0f), up), a == b); return t * t * (3.0f - 2.0f * t); }
fn u_sat(st__a0: f32) -> f32 {
var u_x: f32 = st__a0;
return min(max(u_x, 0.0f), 1.0f);
}
fn u_sq(st__a0: f32) -> f32 {
var u_x: f32 = st__a0;
return (u_x * u_x);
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
fn u_rot2(st__a0: f32) -> mat2x2f {
var u_a: f32 = st__a0;
var u_c: f32 = cos(u_a);
var u_s: f32 = sin(u_a);
return mat2x2f(u_c, u_s, (-u_s), u_c);
}
fn u_safeNorm(st__a0: vec3f) -> vec3f {
var u_v: vec3f = st__a0;
var u_l: f32 = length(u_v);
return select(vec3f(0.0f, 1.0f, 0.0f), (u_v / u_l), (u_l > 1e-6f));
}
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
fn u_hash13(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_k: vec3u = vec3u(vec3i(floor(u_p)));
var u_v: u32 = ((((u_k).x * 2246822519u) ^ ((u_k).y * 3266489917u)) ^ ((u_k).z * 668265263u));
u_v = ((u_v ^ (u_v >> 13u)) * 2246822519u);
return (f32((u_v >> 8u)) / 16777216.0f);
}
fn u_vnoise(st__a0: vec2f) -> f32 {
var u_p: vec2f = st__a0;
var u_i: vec2f = floor(u_p);
var u_f: vec2f = (u_p - u_i);
var u_u: vec2f = ((u_f * u_f) * (3.0f - (2.0f * u_f)));
var u_a: f32 = u_hash12(u_i);
var u_b: f32 = u_hash12((u_i + vec2f(1.0f, 0.0f)));
var u_c: f32 = u_hash12((u_i + vec2f(0.0f, 1.0f)));
var u_d: f32 = u_hash12((u_i + vec2f(1.0f, 1.0f)));
return mix(mix(u_a, u_b, (u_u).x), mix(u_c, u_d, (u_u).x), (u_u).y);
}
fn u_fbm2(st__a0: vec2f) -> f32 {
var u_p: vec2f = st__a0;
var u_s: f32 = 0.0f;
var u_a: f32 = 0.54f;
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 4i))) { break; }
{
{
u_s = (u_s + (u_a * u_vnoise(u_p)));
u_p = (((u_rot2(0.58f) * u_p) * 2.03f) + vec2f(11.4f, (-7.8f)));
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
fn u_voronoiEdge(st__a0: vec2f) -> vec3f {
var u_x: vec2f = st__a0;
var u_n: vec2f = floor(u_x);
var u_f: vec2f = (u_x - u_n);
var u_mg: vec2f = vec2f(0.0f);
var u_mr: vec2f = vec2f(0.0f);
var u_md: f32 = 8.0f;
var u_bestCell: vec2f = vec2f(0.0f);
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
var u_o: vec2f = (0.14f + (0.72f * u_hash22((u_n + u_g))));
var u_r: vec2f = ((u_g + u_o) - u_f);
var u_d: f32 = dot(u_r, u_r);
if ((u_d < u_md)) {
{
u_md = u_d;
u_mr = u_r;
u_mg = u_g;
u_bestCell = (u_n + u_g);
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
var u_me: f32 = 8.0f;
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
var u_o: vec2f = (0.14f + (0.72f * u_hash22((u_n + u_g))));
var u_r: vec2f = ((u_g + u_o) - u_f);
var u_dr: vec2f = (u_r - u_mr);
var u_dr2: f32 = dot(u_dr, u_dr);
if ((u_dr2 > 1e-5f)) {
{
var u_e: f32 = ((0.5f * (dot(u_r, u_r) - u_md)) * inverseSqrt(u_dr2));
u_me = min(u_me, u_e);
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
return vec3f(sqrt(max(u_md, 0.0f)), u_me, u_hash12(u_bestCell));
}
fn u_spanProfile(st__a0: f32) -> f32 {
var u_x: f32 = st__a0;
var u_t: f32 = min(max((abs(u_x) / u_LIP_SPAN), 0.0f), 1.0f);
var u_s: f32 = (1.0f - (u_t * u_t));
return (u_s * u_s);
}
fn u_cleftZ(st__a0: f32) -> f32 {
var u_x: f32 = st__a0;
var u_nx: f32 = min(max((u_x / u_LIP_SPAN), (-1.2f)), 1.2f);
return (((0.012f + (0.032f * exp((-u_sq((u_x / 0.18f)))))) - (0.020f * exp((-u_sq(((abs(u_x) - 0.42f) / 0.25f)))))) - (0.022f * u_sq(min(abs(u_nx), 1.0f))));
}
fn u_upperBorderZ(st__a0: f32) -> f32 {
var u_x: f32 = st__a0;
var u_env: f32 = u_spanProfile(u_x);
var u_bow: f32 = (((0.32f * u_env) - ((0.072f * exp((-u_sq((u_x / 0.135f))))) * u_env)) + ((0.048f * exp((-u_sq(((abs(u_x) - 0.22f) / 0.14f))))) * u_env));
return (u_cleftZ(u_x) - max(u_bow, 0.0f));
}
fn u_lowerBorderZ(st__a0: f32) -> f32 {
var u_x: f32 = st__a0;
var u_env: f32 = u_spanProfile(u_x);
var u_arc: f32 = ((0.40f * u_env) - ((0.014f * exp((-u_sq((u_x / 0.16f))))) * u_env));
return (u_cleftZ(u_x) + max(u_arc, 0.0f));
}
fn u_evalLipFields(st__a0: vec2f) -> t_LipFields {
var u_xz: vec2f = st__a0;
var u_lf: t_LipFields;
var u_x: f32 = (u_xz).x;
var u_z: f32 = (u_xz).y;
var u_ax: f32 = (abs(u_x) / u_LIP_SPAN);
u_lf.u_spanEnv = u_spanProfile(u_x);
var u_zc: f32 = u_cleftZ(u_x);
var u_zu: f32 = u_upperBorderZ(u_x);
var u_zl: f32 = u_lowerBorderZ(u_x);
var u_upH: f32 = max((u_zc - u_zu), 0.04f);
var u_loH: f32 = max((u_zl - u_zc), 0.04f);
u_lf.u_uUpper = u_sat(((u_z - u_zu) / u_upH));
u_lf.u_uLower = u_sat(((u_z - u_zc) / u_loH));
var u_tUp: f32 = min(max(((u_z - (0.5f * (u_zu + u_zc))) / (0.5f * u_upH)), (-1.0f)), 1.0f);
var u_tLo: f32 = min(max(((u_z - (0.5f * (u_zc + u_zl))) / (0.5f * u_loH)), (-1.0f)), 1.0f);
u_lf.u_upBell = (u_sq((1.0f - (u_tUp * u_tUp))) * st__smoothstep_f32(1.0f, 0.72f, u_ax));
u_lf.u_loBell = (u_sq((1.0f - (u_tLo * u_tLo))) * st__smoothstep_f32(1.0f, 0.70f, u_ax));
var u_inSpan: f32 = st__smoothstep_f32(0.99f, 0.88f, u_ax);
var u_inUpper: f32 = ((st__smoothstep_f32((u_zu - 0.016f), (u_zu + 0.016f), u_z) * st__smoothstep_f32((u_zc + 0.014f), (u_zc - 0.014f), u_z)) * u_inSpan);
var u_inLower: f32 = ((st__smoothstep_f32((u_zc - 0.014f), (u_zc + 0.014f), u_z) * st__smoothstep_f32((u_zl + 0.022f), (u_zl - 0.022f), u_z)) * u_inSpan);
u_lf.u_upperMask = u_inUpper;
u_lf.u_lowerMask = u_inLower;
u_lf.u_vermilionMask = u_sat((u_inUpper + u_inLower));
var u_dUp: f32 = abs((u_z - u_zu));
var u_dLo: f32 = abs((u_z - u_zl));
var u_upperRoll: f32 = (exp((-u_sq((u_dUp / 0.032f)))) * st__smoothstep_f32(0.92f, 0.55f, u_ax));
var u_lowerRoll: f32 = ((exp((-u_sq((u_dLo / 0.042f)))) * st__smoothstep_f32(0.86f, 0.42f, u_ax)) * 0.36f);
u_lf.u_whiteRoll = u_sat((u_upperRoll + u_lowerRoll));
var u_dCleft: f32 = abs((u_z - u_zc));
u_lf.u_cleftDepth = (exp((-u_sq((u_dCleft / 0.052f)))) * st__smoothstep_f32(1.02f, 0.74f, u_ax));
return u_lf;
}
fn u_lipFissures(st__a0: vec2f, st__a1: t_LipFields, st__a2: f32) -> vec2f {
var u_xz: vec2f = st__a0;
var u_lf: t_LipFields = st__a1;
var u_dry: f32 = st__a2;
var u_zc: f32 = u_cleftZ((u_xz).x);
var u_dz: f32 = ((u_xz).y - u_zc);
var u_fanX: f32 = (((u_xz).x * (1.0f + (0.36f * abs(u_dz)))) + (0.036f * sin((((u_xz).y * 4.8f) + ((u_xz).x * 2.0f)))));
var u_warp: f32 = ((u_vnoise(vec2f((u_fanX * 5.2f), ((u_xz).y * 3.8f))) - 0.5f) * 0.12f);
var u_p1: f32 = ((((u_fanX * 14.0f) + (u_warp * 7.5f)) * 2.0f) * u_PI);
var u_p2: f32 = (((((u_fanX * 26.0f) - (u_warp * 5.5f)) + (1.4f * u_vnoise(vec2f((u_fanX * 8.0f), ((u_xz).y * 6.0f))))) * 2.0f) * u_PI);
var u_c1: f32 = (0.5f + (0.5f * cos(u_p1)));
var u_c2: f32 = (0.5f + (0.5f * cos(u_p2)));
var u_mod1: f32 = (0.55f + (0.45f * u_vnoise(vec2f((u_fanX * 4.2f), 1.7f))));
var u_mod2: f32 = (0.40f + (0.60f * u_vnoise(vec2f((u_fanX * 7.5f), 5.3f))));
var u_exp1: f32 = mix(2.2f, 4.6f, u_dry);
var u_exp2: f32 = mix(2.4f, 5.0f, u_dry);
var u_g1: f32 = (pow(max(u_c1, 1e-5f), u_exp1) * u_mod1);
var u_g2: f32 = ((pow(max(u_c2, 1e-5f), u_exp2) * u_mod2) * 0.52f);
var u_bodyEnv: f32 = (u_sat(((u_lf.u_upBell * 0.80f) + u_lf.u_loBell)) * (1.0f - (0.55f * u_lf.u_cleftDepth)));
var u_depth: f32 = (max((u_g1 * (1.0f + ((0.35f * u_dry) * u_mod1))), u_g2) * u_bodyEnv);
var u_shoulder: f32 = (((pow(max(((4.0f * u_c1) * (1.0f - u_c1)), 1e-5f), 2.0f) * u_mod1) * u_dry) * u_bodyEnv);
return vec2f(u_sat(u_depth), u_sat(u_shoulder));
}
fn u_perioralFurrows(st__a0: vec2f, st__a1: f32) -> f32 {
var u_xz: vec2f = st__a0;
var u_vermilionMask: f32 = st__a1;
var u_w: vec2f = (u_xz + (0.022f * vec2f((u_vnoise((u_xz * 4.2f)) - 0.5f), (u_vnoise(((u_xz * 4.2f) + 8.3f)) - 0.5f))));
var u_p1: vec2f = (u_rot2(0.42f) * u_w);
var u_p2: vec2f = (u_rot2((-0.62f)) * u_w);
var u_c1: f32 = pow(max((0.5f + (0.5f * cos((((u_p1).y * 56.0f) + (1.4f * u_vnoise((u_w * 5.5f))))))), 1e-5f), 3.5f);
var u_c2: f32 = (pow(max((0.5f + (0.5f * cos((((u_p2).y * 48.0f) + (1.2f * u_vnoise(((u_w * 6.0f) + 4.0f))))))), 1e-5f), 3.8f) * 0.65f);
return (max(u_c1, u_c2) * (1.0f - st__smoothstep_f32(0.05f, 0.50f, u_vermilionMask)));
}
fn u_surfaceHeight(st__a0: vec2f) -> f32 {
var u_xz: vec2f = st__a0;
var u_e: vec2f = vec2f(((u_xz).x / 1.18f), ((u_xz).y / 0.90f));
var u_r2: f32 = dot(u_e, u_e);
var u_arch: f32 = max(0.0f, (1.0f - u_r2));
var u_baseH: f32 = (0.05f + (pow(max(u_arch, 1e-5f), 0.78f) * 0.35f));
var u_mento: f32 = ((-0.036f) * exp(((-u_sq((((u_xz).y - 0.62f) / 0.18f))) - u_sq(((u_xz).x / 0.58f)))));
var u_domeMask: f32 = st__smoothstep_f32(0.98f, 0.22f, u_r2);
var u_dry: f32 = u_sat(u_uOpen);
var u_lf: t_LipFields = u_evalLipFields(u_xz);
var u_zc: f32 = u_cleftZ((u_xz).x);
var u_zu: f32 = u_upperBorderZ((u_xz).x);
var u_zl: f32 = u_lowerBorderZ((u_xz).x);
var u_outerMound: f32 = (0.088f * exp(((-u_sq((((u_xz).y - (u_zc + 0.04f)) / 0.44f))) - u_sq(((u_xz).x / 0.74f)))));
var u_plump: f32 = mix(1.0f, 0.86f, u_dry);
var u_tubercle: f32 = ((0.048f * exp(((-u_sq(((u_xz).x / 0.20f))) - u_sq((((u_xz).y - (u_zc - 0.11f)) / 0.11f))))) * u_lf.u_spanEnv);
var u_upBody: f32 = (((0.125f * u_lf.u_upBell) + u_tubercle) * u_plump);
var u_bilobe: f32 = ((1.0f + (0.14f * exp((-u_sq(((abs((u_xz).x) - 0.22f) / 0.24f)))))) - (0.06f * exp((-u_sq(((u_xz).x / 0.10f))))));
var u_loBody: f32 = (((0.172f * u_lf.u_loBell) * u_bilobe) * u_plump);
var u_aboveBow: f32 = (st__smoothstep_f32((u_zu + 0.03f), (u_zu - 0.11f), (u_xz).y) * st__smoothstep_f32((u_zu - 0.44f), (u_zu - 0.16f), (u_xz).y));
var u_philCol: f32 = ((0.028f * exp((-u_sq(((abs((u_xz).x) - 0.21f) / 0.09f))))) * u_aboveBow);
var u_philDimple: f32 = (((-0.024f) * exp((-u_sq(((u_xz).x / 0.13f))))) * u_aboveBow);
var u_whiteRollH: f32 = (0.022f * u_lf.u_whiteRoll);
var u_cleftH: f32 = ((-0.074f) * u_lf.u_cleftDepth);
var u_commPocket: f32 = ((-0.028f) * exp(((-u_sq(((abs((u_xz).x) - (u_LIP_SPAN * 0.94f)) / 0.11f))) - u_sq((((u_xz).y - u_zc) / 0.095f)))));
var u_fiss: vec2f = u_lipFissures(u_xz, u_lf, u_dry);
var u_fissAmp: f32 = mix(0.011f, 0.027f, u_dry);
var u_fissH: f32 = (((-u_fissAmp) * (u_fiss).x) + (0.0065f * (u_fiss).y));
var u_skinFur: f32 = ((-0.0036f) * u_perioralFurrows(u_xz, u_lf.u_vermilionMask));
return (u_baseH + (((((((((((u_mento + u_outerMound) + u_upBody) + u_loBody) + u_philCol) + u_philDimple) + u_whiteRollH) + u_cleftH) + u_commPocket) + u_fissH) + u_skinFur) * u_domeMask));
}
fn u_map(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_bc: vec3f = (u_p - vec3f(0.0f, 0.30f, 0.0f));
var u_boundR: f32 = (length((u_bc * vec3f(0.72f, 1.25f, 0.92f))) - 1.18f);
if ((u_boundR > 0.45f)) {
return (u_boundR * 0.72f);
}
var u_xz: vec2f = (u_p).xz;
var u_ell: vec2f = vec2f(((u_xz).x / 1.14f), ((u_xz).y / 0.86f));
var u_ang: f32 = atan2((u_ell).y, ((u_ell).x + 1e-6f));
var u_perimWarp: f32 = ((0.018f * cos((u_ang * 2.0f))) + (0.012f * sin((u_ang * 3.0f))));
var u_wallDist: f32 = ((length(u_ell) - (1.0f + u_perimWarp)) * 0.78f);
var u_topH: f32 = u_surfaceHeight(u_xz);
var u_dTop: f32 = (((u_p).y - u_topH) * 0.38f);
var u_dMacro: f32 = u_smax(u_dTop, u_wallDist, 0.14f);
u_dMacro = u_smax(u_dMacro, (-(u_p).y), 0.042f);
return u_dMacro;
}
fn u_calcNormal(st__a0: vec3f) -> vec3f {
var u_p: vec3f = st__a0;
const u_e: vec2f = vec2f(0.0014f, 0.0f);
return u_safeNorm(vec3f((u_map((u_p + (u_e).xyy)) - u_map((u_p - (u_e).xyy))), (u_map((u_p + (u_e).yxy)) - u_map((u_p - (u_e).yxy))), (u_map((u_p + (u_e).yyx)) - u_map((u_p - (u_e).yyx)))));
}
fn u_trace(st__a0: vec3f, st__a1: vec3f, st__a2: f32) -> f32 {
var u_ro: vec3f = st__a0;
var u_rd: vec3f = st__a1;
var u_maxT: f32 = st__a2;
var u_t: f32 = 0.004f;
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 190i))) { break; }
{
{
var u_d: f32 = u_map((u_ro + (u_rd * u_t)));
if ((u_d < 0.00055f)) {
return u_t;
}
u_t = (u_t + max(0.00045f, (u_d * 0.85f)));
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
fn u_calcShadow(st__a0: vec3f, st__a1: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_l: vec3f = st__a1;
var u_t: f32 = 0.014f;
var u_vis: f32 = 1.0f;
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 40i))) { break; }
{
{
var u_d: f32 = u_map((u_p + (u_l * u_t)));
u_vis = min(u_vis, min(max(((5.2f * u_d) / max(u_t, 1e-4f)), 0.04f), 1.0f));
if ((u_vis < 0.05f)) {
break;
}
u_t = (u_t + min(max((u_d * 0.84f), 0.010f), 0.15f));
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
return u_vis;
}
fn u_calcAO(st__a0: vec3f, st__a1: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_n: vec3f = st__a1;
var u_ao: f32 = 1.0f;
{
var u_i: i32 = 1i;
loop {
if (!((u_i <= 4i))) { break; }
{
{
var u_s: f32 = (0.022f * f32((u_i * u_i)));
var u_d: f32 = u_map((u_p + (u_n * u_s)));
u_ao = (u_ao - ((max(0.0f, (u_s - u_d)) / u_s) * (0.22f / f32(u_i))));
}
}
continuing {
u_i = (u_i + 1i);
}
}
}
return u_sat(u_ao);
}
fn u_studioSky(st__a0: vec3f, st__a1: vec3f, st__a2: f32, st__a3: i32) -> vec3f {
var u_d: vec3f = st__a0;
var u_p: vec3f = st__a1;
var u_rough: f32 = st__a2;
var u_lightMode: i32 = st__a3;
var u_base: vec3f = mix(vec3f(0.036f, 0.040f, 0.050f), vec3f(0.20f, 0.24f, 0.29f), vec3f(st__smoothstep_f32((-0.22f), 0.82f, (u_d).y)));
var u_a: vec3f = u_safeNorm((u_d + vec3f((0.06f * (u_p).x), (0.02f * (u_p).y), (0.07f * (u_p).z))));
var u_uv: vec2f = ((u_a).xz / max(0.15f, (u_a).y));
var u_blur: f32 = (0.055f + (u_rough * 0.86f));
var u_keyPanel: f32 = (1.0f - st__smoothstep_f32((-u_blur), u_blur, max((abs(((u_uv).x + 0.45f)) - 0.56f), (abs(((u_uv).y + 0.24f)) - 0.70f))));
var u_sideStrip: f32 = (1.0f - st__smoothstep_f32((-u_blur), u_blur, max((abs(((u_uv).x - 1.22f)) - 0.16f), (abs(((u_uv).y - 0.18f)) - 1.40f))));
var u_negFlag: f32 = (1.0f - st__smoothstep_f32((-u_blur), u_blur, max((abs(((u_uv).y - 1.48f)) - 0.30f), (abs((u_uv).x) - 1.65f))));
var u_above: f32 = st__smoothstep_f32(0.04f, 0.24f, (u_a).y);
var u_az: f32 = atan2((u_a).z, ((u_a).x + 1e-6f));
var u_rimWindow: f32 = ((exp((-u_sq(((u_az - 2.38f) / (0.16f + (u_rough * 0.52f)))))) * st__smoothstep_f32((-0.18f), 0.06f, (u_a).y)) * (1.0f - st__smoothstep_f32(0.45f, 0.78f, (u_a).y)));
if ((u_lightMode == 1i)) {
{
var u_g: vec3f = (vec3f(dot(u_base, vec3f(0.333f))) * 0.72f);
u_g = (((u_g * (1.0f - ((0.84f * u_negFlag) * u_above))) + (u_above * ((1.08f * u_keyPanel) + (0.72f * u_sideStrip)))) + (0.52f * u_rimWindow));
return u_g;
}
}
if ((u_lightMode == 2i)) {
{
var u_rake: f32 = ((exp((-u_sq(((u_az + 1.88f) / (0.14f + (u_rough * 0.44f)))))) * st__smoothstep_f32((-0.08f), 0.08f, (u_a).y)) * (1.0f - st__smoothstep_f32(0.24f, 0.48f, (u_a).y)));
return (((u_base * 0.40f) + (vec3f(2.65f, 2.40f, 2.12f) * u_rake)) + ((u_above * vec3f(0.42f, 0.48f, 0.58f)) * u_sideStrip));
}
}
if ((u_lightMode == 3i)) {
{
var u_backBox: f32 = ((exp((-u_sq(((u_az + 1.57f) / (0.26f + (u_rough * 0.48f)))))) * st__smoothstep_f32((-0.05f), 0.16f, (u_a).y)) * (1.0f - st__smoothstep_f32(0.55f, 0.88f, (u_a).y)));
return (((u_base * 0.36f) + (vec3f(2.80f, 2.55f, 2.25f) * u_backBox)) + ((u_above * vec3f(0.36f, 0.42f, 0.52f)) * u_keyPanel));
}
}
var u_col: vec3f = ((u_base * 0.78f) * (1.0f - ((0.86f * u_negFlag) * u_above)));
u_col = (u_col + (u_above * ((vec3f(1.62f, 1.54f, 1.44f) * u_keyPanel) + (vec3f(1.02f, 1.24f, 1.56f) * u_sideStrip))));
u_col = (u_col + (vec3f(0.98f, 0.86f, 0.72f) * u_rimWindow));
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
var u_a2: f32 = max(0.004f, pow(min(max(u_rough, 0.05f), 0.98f), 4.0f));
var u_d: f32 = (u_a2 / (u_PI * u_sq((((u_ndh * u_ndh) * (u_a2 - 1.0f)) + 1.0f))));
return min(5.5f, ((u_d * u_ndl) / ((4.0f * (u_ndl + 0.14f)) * (u_ndv + 0.14f))));
}
fn u_groundShadow(st__a0: vec3f, st__a1: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_lightDir: vec3f = st__a1;
var u_shift: vec2f = (((-(u_lightDir).xz) / max((u_lightDir).y, 0.28f)) * 0.17f);
var u_q: vec2f = ((u_p).xz - u_shift);
var u_ell: vec2f = vec2f(((u_q).x / 1.15f), ((u_q).y / 0.87f));
var u_d: f32 = ((length(u_ell) - 1.0f) * 0.78f);
var u_tight: f32 = st__smoothstep_f32((-0.06f), 0.12f, u_d);
var u_soft: f32 = st__smoothstep_f32((-0.18f), 0.52f, u_d);
return ((0.14f + (0.44f * u_tight)) + (0.42f * u_soft));
}
fn u_benchColor(st__a0: vec3f, st__a1: vec3f, st__a2: i32) -> vec3f {
var u_p: vec3f = st__a0;
var u_lightDir: vec3f = st__a1;
var u_lightMode: i32 = st__a2;
var u_grain: f32 = (u_hash13((u_p * 210.0f)) - 0.5f);
var u_base: vec3f = select(vec3f(0.15f, 0.16f, 0.175f), vec3f(0.165f), (u_lightMode == 1i));
u_base = (u_base * (1.0f + (0.020f * u_grain)));
var u_sh: f32 = u_groundShadow(u_p, u_lightDir);
var u_pool: f32 = (0.46f + (0.54f * exp(((-0.15f) * dot(((u_p).xz - vec2f((-0.32f), 0.45f)), ((u_p).xz - vec2f((-0.32f), 0.45f)))))));
if ((u_lightMode == 2i)) {
u_pool = (u_pool * 0.76f);
}
if ((u_lightMode == 3i)) {
u_pool = (u_pool * 0.70f);
}
return ((u_base * (0.22f + (0.78f * u_sh))) * u_pool);
}
fn u_shadeLip(st__a0: vec3f, st__a1: vec3f, st__a2: vec3f, st__a3: f32) -> vec3f {
var u_p: vec3f = st__a0;
var u_n: vec3f = st__a1;
var u_rd: vec3f = st__a2;
var u_fw: f32 = st__a3;
var u_lightMode: i32 = u_uLightMode;
var u_dry: f32 = u_sat(u_uOpen);
var u_wet: f32 = (1.0f - u_dry);
var u_xz: vec2f = (u_p).xz;
var u_lf: t_LipFields = u_evalLipFields(u_xz);
var u_fiss: vec2f = u_lipFissures(u_xz, u_lf, u_dry);
var u_topMask: f32 = st__smoothstep_f32(0.07f, 0.20f, (u_p).y);
var u_verm: f32 = (u_lf.u_vermilionMask * u_topMask);
var u_perioral: f32 = ((1.0f - u_verm) * u_topMask);
var u_microVis1: f32 = (1.0f - st__smoothstep_f32(0.007f, 0.024f, u_fw));
var u_microVis2: f32 = (1.0f - st__smoothstep_f32(0.0035f, 0.013f, u_fw));
var u_poreVor: vec3f = u_voronoiEdge(((u_xz * 34.0f) + (0.14f * u_vnoise((u_xz * 10.0f)))));
var u_pores: f32 = (((st__smoothstep_f32(0.24f, 0.05f, (u_poreVor).x) * st__smoothstep_f32(0.32f, 0.80f, (u_poreVor).z)) * u_perioral) * u_microVis2);
var u_skinGrid: f32 = (((1.0f - st__smoothstep_f32(0.0f, 0.15f, (u_poreVor).y)) * u_perioral) * u_microVis1);
var u_flakeVor: vec3f = u_voronoiEdge(((u_xz * vec2f(22.0f, 17.0f)) + (0.25f * u_fbm2((u_xz * 8.0f)))));
var u_flakeEdge: f32 = ((1.0f - st__smoothstep_f32(0.0f, 0.16f, (u_flakeVor).y)) * st__smoothstep_f32(0.28f, 0.82f, (u_flakeVor).z));
var u_dryFlakes: f32 = ((((u_flakeEdge * u_dry) * u_verm) * (1.0f - (0.65f * u_lf.u_cleftDepth))) * u_microVis1);
var u_flakePeel: f32 = ((((st__smoothstep_f32(0.45f, 0.90f, (u_flakeVor).z) * st__smoothstep_f32(0.18f, 0.02f, (u_flakeVor).y)) * u_dry) * u_verm) * u_microVis1);
var u_fineStriation: f32 = ((sin((((u_xz).x * 165.0f) + (2.5f * u_vnoise((u_xz * 14.0f))))) * 0.5f) + 0.5f);
var u_wetMicro: f32 = ((((u_vnoise(((u_xz * 26.0f) + vec2f(0.0f, (u_iTime * 0.15f)))) - 0.5f) * u_wet) * u_verm) * u_microVis2);
var u_upRef: vec3f = select(vec3f(1.0f, 0.0f, 0.0f), vec3f(0.0f, 1.0f, 0.0f), (abs((u_n).y) < 0.95f));
var u_tang: vec3f = u_safeNorm(cross(u_upRef, u_n));
var u_bitang: vec3f = cross(u_n, u_tang);
var u_eps: f32 = max(0.0020f, (u_fw * 0.45f));
var u_h0: f32 = ((((((-0.0032f) * u_pores) - (0.0018f * u_skinGrid)) + (0.0042f * u_dryFlakes)) + (((0.0012f * u_fineStriation) * u_verm) * u_microVis2)) + (0.0008f * u_wetMicro));
var u_xzX: vec2f = (u_xz + ((u_tang).xz * u_eps));
var u_xzZ: vec2f = (u_xz + ((u_bitang).xz * u_eps));
var u_hx: f32 = ((((((-0.0032f) * st__smoothstep_f32(0.24f, 0.05f, (u_voronoiEdge(((u_xzX * 34.0f) + (0.14f * u_vnoise((u_xzX * 10.0f)))))).x)) * u_perioral) * u_microVis2) + ((((0.0042f * (1.0f - st__smoothstep_f32(0.0f, 0.16f, (u_voronoiEdge(((u_xzX * vec2f(22.0f, 17.0f)) + (0.25f * u_fbm2((u_xzX * 8.0f)))))).y))) * u_dry) * u_verm) * u_microVis1)) + (((0.0012f * (0.5f + (0.5f * sin((((u_xzX).x * 165.0f) + (2.5f * u_vnoise((u_xzX * 14.0f)))))))) * u_verm) * u_microVis2));
var u_hz: f32 = ((((((-0.0032f) * st__smoothstep_f32(0.24f, 0.05f, (u_voronoiEdge(((u_xzZ * 34.0f) + (0.14f * u_vnoise((u_xzZ * 10.0f)))))).x)) * u_perioral) * u_microVis2) + ((((0.0042f * (1.0f - st__smoothstep_f32(0.0f, 0.16f, (u_voronoiEdge(((u_xzZ * vec2f(22.0f, 17.0f)) + (0.25f * u_fbm2((u_xzZ * 8.0f)))))).y))) * u_dry) * u_verm) * u_microVis1)) + (((0.0012f * (0.5f + (0.5f * sin((((u_xzZ).x * 165.0f) + (2.5f * u_vnoise((u_xzZ * 14.0f)))))))) * u_verm) * u_microVis2));
var u_nMicro: vec3f = u_safeNorm(((u_n - ((u_tang * ((u_hx - u_h0) / u_eps)) * 0.40f)) - ((u_bitang * ((u_hz - u_h0) / u_eps)) * 0.40f)));
var u_nCoat: vec3f = u_safeNorm(mix(u_n, u_nMicro, vec3f(mix(0.20f, 0.88f, u_dry))));
var u_mottle: f32 = u_fbm2((u_xz * 5.2f));
var u_fineMottle: f32 = u_fbm2(((u_xz * 18.0f) + 4.1f));
var u_skinBase: vec3f = mix(vec3f(0.49f, 0.30f, 0.22f), vec3f(0.62f, 0.41f, 0.31f), vec3f(u_mottle));
u_skinBase = mix(u_skinBase, vec3f(0.46f, 0.24f, 0.20f), vec3f((0.16f * u_fineMottle)));
u_skinBase = (u_skinBase * ((1.0f - (0.18f * u_pores)) - (0.12f * u_skinGrid)));
var u_whiteRollCol: vec3f = mix(u_skinBase, vec3f(0.74f, 0.57f, 0.48f), vec3f(0.38f));
var u_vermFresh: vec3f = mix(vec3f(0.48f, 0.11f, 0.13f), vec3f(0.62f, 0.19f, 0.20f), vec3f((0.46f + (0.38f * u_mottle))));
var u_vermDeep: vec3f = vec3f(0.20f, 0.032f, 0.048f);
var u_vermCol: vec3f = mix(u_vermFresh, u_vermDeep, vec3f(u_sat(((0.66f * u_lf.u_cleftDepth) + ((0.60f * (u_fiss).x) * mix(0.65f, 1.15f, u_dry))))));
var u_vermDryTint: vec3f = mix(vec3f(0.46f, 0.18f, 0.19f), vec3f(0.58f, 0.27f, 0.27f), vec3f(u_mottle));
u_vermCol = mix(u_vermCol, mix(u_vermDryTint, u_vermDeep, vec3f(u_sat(((0.60f * u_lf.u_cleftDepth) + (0.74f * (u_fiss).x))))), vec3f((u_dry * 0.65f)));
var u_flakeCol: vec3f = vec3f(0.74f, 0.56f, 0.52f);
u_vermCol = mix(u_vermCol, u_flakeCol, vec3f(u_sat(((((u_dryFlakes * 0.64f) + (u_flakePeel * 0.56f)) + ((u_fiss).y * 0.38f)) * u_dry))));
var u_albedo: vec3f = mix(u_skinBase, u_whiteRollCol, vec3f((u_lf.u_whiteRoll * (1.0f - (u_verm * 0.55f)))));
u_albedo = mix(u_albedo, u_vermCol, vec3f(u_verm));
var u_baseRough: f32 = mix(0.46f, mix(0.24f, 0.64f, u_dry), u_verm);
u_baseRough = min(max(((u_baseRough + (0.14f * u_dryFlakes)) + (0.08f * u_pores)), 0.14f), 0.86f);
var u_wetLine: f32 = ((exp((-u_sq((u_lf.u_uLower / 0.64f)))) * u_lf.u_lowerMask) + (exp((-u_sq(((1.0f - u_lf.u_uUpper) / 0.58f)))) * u_lf.u_upperMask));
var u_salivaPool: f32 = ((u_sat(((0.48f + (0.52f * u_wetLine)) + (0.35f * (u_fiss).x))) * u_wet) * u_verm);
var u_coatWeight: f32 = mix(0.14f, ((0.94f * u_salivaPool) + (0.05f * u_dry)), u_verm);
var u_coatRough: f32 = mix(0.24f, mix(0.062f, 0.44f, u_dry), u_verm);
var u_sssTint: vec3f = mix(vec3f(0.82f, 0.26f, 0.16f), vec3f(0.96f, 0.13f, 0.12f), vec3f(u_verm));
var u_sssStrength: f32 = mix(0.30f, mix(0.54f, 0.34f, u_dry), u_verm);
var u_keyDir: vec3f;
var u_fillDir: vec3f;
var u_keyCol: vec3f;
var u_fillCol: vec3f;
if ((u_lightMode == 1i)) {
{
u_keyDir = u_safeNorm((vec3f((-2.6f), 3.2f, 2.0f) - (u_p * 0.22f)));
u_fillDir = u_safeNorm((vec3f(2.8f, 1.6f, (-0.9f)) - (u_p * 0.18f)));
u_keyCol = vec3f(1.06f);
u_fillCol = vec3f(0.24f);
u_albedo = (vec3f(0.43f) * (((1.0f - (0.20f * u_lf.u_cleftDepth)) - (0.18f * (u_fiss).x)) - (0.12f * u_pores)));
u_baseRough = 0.44f;
u_coatWeight = 0.06f;
u_sssStrength = 0.0f;
}
} else {
if ((u_lightMode == 2i)) {
{
u_keyDir = u_safeNorm((vec3f((-3.3f), 0.85f, 0.85f) - (u_p * 0.18f)));
u_fillDir = u_safeNorm(vec3f(2.4f, 1.9f, (-1.2f)));
u_keyCol = vec3f(1.94f, 1.78f, 1.56f);
u_fillCol = vec3f(0.25f, 0.31f, 0.40f);
}
} else {
if ((u_lightMode == 3i)) {
{
u_keyDir = u_safeNorm((vec3f(0.35f, 1.50f, (-3.2f)) - (u_p * 0.20f)));
u_fillDir = u_safeNorm(vec3f((-2.0f), 2.2f, 2.0f));
u_keyCol = vec3f(2.04f, 1.86f, 1.62f);
u_fillCol = vec3f(0.26f, 0.32f, 0.40f);
}
} else {
{
var u_sway: f32 = (0.07f * sin((u_iTime * 0.65f)));
u_keyDir = u_safeNorm((vec3f(((-2.5f) + u_sway), 3.5f, 2.1f) - (u_p * 0.22f)));
u_fillDir = u_safeNorm((vec3f(2.8f, 1.65f, (-0.85f)) - (u_p * 0.18f)));
u_keyCol = vec3f(1.18f, 1.12f, 1.04f);
u_fillCol = vec3f(0.22f, 0.27f, 0.35f);
}
}
}
}
var u_sh: f32 = u_calcShadow((u_p + (u_n * 0.004f)), u_keyDir);
var u_ao: f32 = u_calcAO(u_p, u_n);
u_ao = (u_ao * ((1.0f - (0.38f * u_lf.u_cleftDepth)) - ((0.24f * (u_fiss).x) * u_dry)));
u_ao = u_sat(u_ao);
var u_v: vec3f = (-u_rd);
var u_ndl: f32 = dot(u_nMicro, u_keyDir);
var u_ndlDiff: f32 = max(u_ndl, 0.0f);
var u_ndlFill: f32 = max(dot(u_nMicro, u_fillDir), 0.0f);
var u_wrap: f32 = u_sat(((u_ndl + 0.54f) / 1.54f));
var u_backScatter: f32 = (pow(max(u_sat(dot(u_v, ((-u_keyDir) + (u_n * 0.46f)))), 1e-5f), 2.5f) * (0.45f + (0.55f * st__smoothstep_f32(0.06f, 0.55f, (u_p).y))));
var u_thick: f32 = u_sat((1.0f + (u_map((u_p - (u_keyDir * 0.13f))) * 5.0f)));
var u_sss: vec3f = ((u_sssTint * u_sssStrength) * ((((u_wrap * (1.0f - u_ndlDiff)) * 0.85f) * (0.25f + (0.75f * u_sh))) + ((u_backScatter * (0.32f + (0.88f * u_thick))) * select(0.76f, 2.10f, (u_lightMode == 3i)))));
var u_amb: vec3f = select(mix(vec3f(0.052f, 0.048f, 0.056f), vec3f(0.14f, 0.145f, 0.165f), vec3f((0.5f + (0.5f * (u_nMicro).y)))), vec3f((0.11f + (0.09f * max((u_nMicro).y, 0.0f)))), (u_lightMode == 1i));
var u_diffuse: vec3f = ((u_albedo * ((u_amb + ((u_keyCol * u_ndlDiff) * u_sh)) + ((u_fillCol * u_ndlFill) * 0.65f))) + (u_sss * u_keyCol));
var u_cosI: f32 = u_sat(dot(u_nMicro, u_v));
var u_cosICoat: f32 = u_sat(dot(u_nCoat, u_v));
var u_fresBase: f32 = (0.028f + (0.972f * pow(max((1.0f - u_cosI), 1e-5f), 5.0f)));
var u_fresCoat: f32 = (0.024f + (0.976f * pow(max((1.0f - u_cosICoat), 1e-5f), 5.0f)));
var u_reflBase: vec3f = reflect(u_rd, u_nMicro);
var u_reflCoat: vec3f = reflect(u_rd, u_nCoat);
var u_envBase: vec3f = u_studioSky(u_reflBase, u_p, u_baseRough, u_lightMode);
var u_envCoat: vec3f = u_studioSky(u_reflCoat, u_p, u_coatRough, u_lightMode);
var u_specBase: f32 = (u_ggxSpec(u_nMicro, u_v, u_keyDir, u_baseRough) * u_sh);
var u_specFill: f32 = u_ggxSpec(u_nMicro, u_v, u_fillDir, u_baseRough);
var u_specCoatKey: f32 = (u_ggxSpec(u_nCoat, u_v, u_keyDir, u_coatRough) * u_sh);
var u_specCoatFill: f32 = u_ggxSpec(u_nCoat, u_v, u_fillDir, u_coatRough);
var u_spec: vec3f = (u_fresBase * (((u_envBase * (0.30f + (0.70f * u_sh))) + ((u_keyCol * u_specBase) * 0.72f)) + ((u_fillCol * u_specFill) * 0.48f)));
u_spec = (u_spec + ((u_coatWeight * (0.32f + (0.68f * u_fresCoat))) * ((((u_envCoat * (0.42f + (0.58f * u_sh))) * 0.68f) + ((u_keyCol * u_specCoatKey) * 1.20f)) + ((u_fillCol * u_specCoatFill) * 0.55f))));
var u_fuzz: f32 = ((pow(max((1.0f - u_cosI), 1e-5f), 3.4f) * ((0.07f * u_perioral) + (0.06f * u_lf.u_whiteRoll))) * (0.30f + (0.70f * u_sh)));
var u_fuzzCol: vec3f = select(vec3f(0.84f, 0.70f, 0.60f), vec3f(0.65f), (u_lightMode == 1i));
var u_col: vec3f = max(vec3f(0.0f), (u_ao * ((u_diffuse + u_spec) + (u_fuzz * u_fuzzCol))));
if ((u_lightMode == 1i)) {
{
var u_l: f32 = dot(u_col, vec3f(0.299f, 0.587f, 0.114f));
u_col = vec3f(u_l);
}
}
return u_col;
}
fn u_acesToneMap(st__a0: vec3f) -> vec3f {
var u_x: vec3f = st__a0;
u_x = max(u_x, vec3f(0.0f));
const u_a: f32 = 2.51f;
const u_b: f32 = 0.03f;
const u_c: f32 = 2.43f;
const u_d: f32 = 0.59f;
const u_e: f32 = 0.14f;
return min(max(((u_x * ((u_a * u_x) + u_b)) / max(((u_x * ((u_c * u_x) + u_d)) + u_e), vec3f(1e-5f))), vec3f(0.0f)), vec3f(1.0f));
}
fn u_renderSample(st__a0: vec2f) -> vec3f {
var u_offset: vec2f = st__a0;
var u_orbit: f32 = (0.04f * sin((u_iTime * 0.5f)));
var u_eye: vec3f;
var u_at: vec3f;
var u_focal: f32;
if ((u_uCamMode == 1i)) {
{
u_eye = vec3f(((-0.08f) + (u_orbit * 0.35f)), 1.04f, 1.08f);
u_at = vec3f(0.04f, 0.44f, 0.04f);
u_focal = 3.05f;
}
} else {
{
u_eye = vec3f(((-0.28f) + u_orbit), 2.26f, 2.52f);
u_at = vec3f(0.0f, 0.27f, 0.02f);
u_focal = 2.68f;
}
}
var u_fwd: vec3f = u_safeNorm((u_at - u_eye));
var u_right: vec3f = u_safeNorm(cross(u_fwd, vec3f(0.0f, 1.0f, 0.0f)));
var u_up: vec3f = cross(u_right, u_fwd);
var u_minRes: f32 = max(1.0f, min(((u_iResolution).xy).y, (((u_iResolution).xy).x * 0.75f)));
var u_uv: vec2f = (((2.0f * ((st__fragCoord).xy + u_offset)) - (u_iResolution).xy) / u_minRes);
var u_rd: vec3f = u_safeNorm((((u_focal * u_fwd) + ((u_uv).x * u_right)) + ((u_uv).y * u_up)));
var u_groundT: f32 = select(u_FAR, min(u_FAR, ((-(u_eye).y) / (u_rd).y)), ((u_rd).y < (-0.002f)));
var u_t: f32 = u_trace(u_eye, u_rd, u_groundT);
var u_pHit: vec3f = (u_eye + (u_rd * select(min(u_groundT, u_FAR), u_t, (u_t > 0.0f))));
var u_pxEst: f32 = (select(u_groundT, u_t, (u_t > 0.0f)) * (2.0f / (u_focal * u_minRes)));
var u_fw: f32 = min(max(length(fwidth((u_pHit).xz)), (u_pxEst * 0.65f)), (u_pxEst * 5.0f));
var st__t1: vec3f;
if ((u_uLightMode == 2i)) {
st__t1 = u_safeNorm(vec3f((-3.3f), 0.85f, 0.85f));
} else {
var st__t0: vec3f;
if ((u_uLightMode == 3i)) {
st__t0 = u_safeNorm(vec3f(0.35f, 1.50f, (-3.2f)));
} else {
st__t0 = u_safeNorm(vec3f((-2.5f), 3.5f, 2.1f));
}
st__t1 = st__t0;
}
var u_keyDir: vec3f = st__t1;
if ((u_t < 0.0f)) {
{
if ((u_groundT >= u_FAR)) {
{
return (u_benchColor(vec3f(0.0f, 0.0f, (-9.0f)), u_keyDir, u_uLightMode) * 0.68f);
}
}
return u_benchColor(u_pHit, u_keyDir, u_uLightMode);
}
}
var u_n: vec3f = u_calcNormal(u_pHit);
return u_shadeLip(u_pHit, u_n, u_rd, u_fw);
}
fn u_main() {
var u_c0: vec3f = u_renderSample(vec2f((-0.24f), 0.18f));
var u_c1: vec3f = u_renderSample(vec2f(0.24f, (-0.18f)));
var u_lin: vec3f = (0.5f * (u_c0 + u_c1));
var u_mapped: vec3f = u_acesToneMap((u_lin * 0.94f));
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
