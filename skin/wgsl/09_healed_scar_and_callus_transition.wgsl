// Ported from skin/lib/09_healed_scar_and_callus_transition.glsl with glsl-to-wgsl (naga-backed)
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
u_p = (((u_rot2(0.57f) * u_p) * 2.04f) + vec2f(13.7f, (-9.2f)));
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
fn u_scarCurveZ(st__a0: f32) -> f32 {
var u_u: f32 = st__a0;
return (((0.24f * u_u) + (0.085f * sin(((u_u * 2.55f) - 0.35f)))) - 0.03f);
}
fn u_scarCurveSlope(st__a0: f32) -> f32 {
var u_u: f32 = st__a0;
return (0.24f + ((0.085f * 2.55f) * cos(((u_u * 2.55f) - 0.35f))));
}
fn u_scarCoords(st__a0: vec2f) -> vec4f {
var u_uv: vec2f = st__a0;
var u_u: f32 = min(max((u_uv).x, (-0.82f)), 0.54f);
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 2i))) { break; }
{
{
var u_zc: f32 = u_scarCurveZ(u_u);
var u_dz: f32 = u_scarCurveSlope(u_u);
var u_num: f32 = (((u_uv).x - u_u) + (((u_uv).y - u_zc) * u_dz));
var u_den: f32 = (1.0f + (u_dz * u_dz));
u_u = min(max((u_u + (u_num / u_den)), (-0.82f)), 0.54f);
}
}
continuing {
u_i = (u_i + 1i);
}
}
}
var u_zc: f32 = u_scarCurveZ(u_u);
var u_dz: f32 = u_scarCurveSlope(u_u);
var u_tang: vec2f = normalize(vec2f(1.0f, u_dz));
var u_norm: vec2f = vec2f((-(u_tang).y), (u_tang).x);
var u_diff: vec2f = (u_uv - vec2f(u_u, u_zc));
var u_signedD: f32 = dot(u_diff, u_norm);
var u_endDist: f32 = length(u_diff);
var u_sDist: f32 = select(u_signedD, (u_endDist * select((-1.0f), 1.0f, (u_signedD >= 0.0f))), ((u_u <= (-0.819f)) | (u_u >= 0.539f)));
var u_alongT: f32 = u_sat(((u_u + 0.80f) / 1.32f));
var u_taper: f32 = (st__smoothstep_f32(0.0f, 0.16f, u_alongT) * st__smoothstep_f32(1.0f, 0.82f, u_alongT));
var u_halfW: f32 = (((0.068f + (0.014f * sin(((u_alongT * 14.0f) + 0.7f)))) + (0.008f * cos((u_alongT * 27.0f)))) * (0.45f + (0.55f * u_taper)));
var u_core: f32 = (exp((-u_sq((u_sDist / max(u_halfW, 0.015f))))) * u_taper);
return vec4f(u_sDist, u_alongT, u_taper, u_core);
}
fn u_sutureMarks(st__a0: f32, st__a1: f32, st__a2: f32) -> vec2f {
var u_sDist: f32 = st__a0;
var u_alongT: f32 = st__a1;
var u_taper: f32 = st__a2;
var u_freq: f32 = 8.2f;
var u_phase: f32 = ((u_alongT * u_freq) + (0.18f * sin((u_alongT * 11.3f))));
var u_idx: f32 = floor((u_phase + 0.5f));
var u_local: f32 = (u_phase - u_idx);
var u_jitter: f32 = ((u_hash12(vec2f(u_idx, 3.7f)) - 0.5f) * 0.14f);
var u_dt: f32 = (u_local - u_jitter);
var u_span: f32 = ((st__smoothstep_f32(0.08f, 0.18f, u_alongT) * st__smoothstep_f32(0.92f, 0.80f, u_alongT)) * u_taper);
var u_across: f32 = exp((-u_sq((u_sDist / 0.115f))));
var u_groove: f32 = ((exp((-u_sq((u_dt / 0.115f)))) * u_across) * u_span);
var u_sideOffset: f32 = (0.095f + (0.012f * (u_hash12(vec2f(u_idx, 9.1f)) - 0.5f)));
var u_dSide: f32 = (abs(u_sDist) - u_sideOffset);
var u_dimple: f32 = (exp((-(u_sq((u_dSide / 0.022f)) + u_sq((u_dt / 0.16f))))) * u_span);
return vec2f(u_groove, u_dimple);
}
fn u_callusField(st__a0: vec2f) -> f32 {
var u_uv: vec2f = st__a0;
var u_q: vec2f = (u_rot2((-0.28f)) * (u_uv - vec2f(0.56f, 0.24f)));
var u_warp: f32 = ((u_fbm2(((u_uv * 3.4f) + vec2f(2.1f, (-1.3f)))) - 0.5f) * 0.28f);
var u_r: f32 = (length((u_q * vec2f(1.05f, 1.38f))) + u_warp);
return (1.0f - st__smoothstep_f32(0.28f, 0.68f, u_r));
}
fn u_skinFurrows(st__a0: vec2f, st__a1: f32, st__a2: f32) -> f32 {
var u_uv: vec2f = st__a0;
var u_scarSuppress: f32 = st__a1;
var u_callusSuppress: f32 = st__a2;
var u_w: vec2f = (u_uv + (0.035f * vec2f((u_vnoise((u_uv * 3.2f)) - 0.5f), (u_vnoise(((u_uv * 3.2f) + 7.4f)) - 0.5f))));
var u_p1: vec2f = (u_rot2(0.32f) * u_w);
var u_p2: vec2f = (u_rot2((-0.74f)) * u_w);
var u_f1: f32 = abs(sin((((u_p1).y * 34.0f) + (1.8f * u_vnoise((u_w * 4.5f))))));
var u_f2: f32 = abs(sin((((u_p2).y * 28.0f) + (1.5f * u_vnoise(((u_w * 5.2f) + 3.1f))))));
var u_crease1: f32 = pow(max(u_sat((1.0f - u_f1)), 1e-5f), 5.5f);
var u_crease2: f32 = (pow(max(u_sat((1.0f - u_f2)), 1e-5f), 6.0f) * 0.72f);
var u_vor: vec3f = u_voronoiEdge(((u_w * 11.5f) + (0.22f * vec2f(u_vnoise((u_w * 6.0f)), u_vnoise(((u_w * 6.0f) + 11.0f))))));
var u_polyGroove: f32 = (1.0f - st__smoothstep_f32(0.0f, 0.13f, (u_vor).y));
var u_raw: f32 = max(max(u_crease1, u_crease2), (u_polyGroove * 0.78f));
var u_mask: f32 = ((1.0f - st__smoothstep_f32(0.15f, 0.72f, u_scarSuppress)) * (1.0f - (0.86f * st__smoothstep_f32(0.25f, 0.85f, u_callusSuppress))));
return (u_raw * u_mask);
}
fn u_baseSpecimenHeight(st__a0: vec2f) -> f32 {
var u_xz: vec2f = st__a0;
var u_q: vec2f = u_xz;
var u_palmBulge: f32 = (0.08f * exp(((-u_sq((((u_xz).x - 0.42f) / 0.52f))) - u_sq((((u_xz).y - 0.16f) / 0.48f)))));
var u_wristTaper: f32 = (1.0f - (0.16f * st__smoothstep_f32((-0.2f), (-1.05f), (u_xz).x)));
var u_e: vec2f = vec2f(((u_q).x / 1.16f), ((u_q).y / (0.82f * u_wristTaper)));
var u_r2: f32 = dot(u_e, u_e);
var u_arch: f32 = (0.44f * max(0.0f, (1.0f - u_r2)));
var u_h: f32 = ((0.06f + (pow(max(u_arch, 1e-5f), 0.72f) * 0.56f)) + (u_palmBulge * st__smoothstep_f32(1.05f, 0.25f, u_r2)));
return u_h;
}
fn u_map(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_bc: vec3f = (u_p - vec3f(0.0f, 0.24f, 0.0f));
var u_boundR: f32 = (length((u_bc * vec3f(0.76f, 1.45f, 1.02f))) - 1.08f);
if ((u_boundR > 0.35f)) {
return (u_boundR * 0.72f);
}
var u_xz: vec2f = (u_p).xz;
var u_wristTaper: f32 = (1.0f - (0.15f * st__smoothstep_f32((-0.15f), (-1.05f), (u_xz).x)));
var u_ell: vec2f = vec2f(((u_xz).x / 1.12f), ((u_xz).y / (0.78f * u_wristTaper)));
var u_perimWarp: f32 = ((0.025f * sin(((atan2((u_ell).y, ((u_ell).x + 1e-6f)) * 3.0f) + 0.5f))) + (0.015f * cos(((atan2((u_ell).y, ((u_ell).x + 1e-6f)) * 5.0f) - 0.8f))));
var u_rEll: f32 = (length(u_ell) - (1.0f + u_perimWarp));
var u_wallDist: f32 = (u_rEll * 0.76f);
var u_topH: f32 = u_baseSpecimenHeight(u_xz);
var u_dBottom: f32 = (-(u_p).y);
var u_dTop: f32 = ((u_p).y - u_topH);
var u_dMacro: f32 = u_smax(u_dTop, u_wallDist, 0.18f);
u_dMacro = u_smax(u_dMacro, u_dBottom, 0.045f);
if (((u_dMacro < 0.14f) & ((u_p).y > 0.08f))) {
{
var u_topMask: f32 = (st__smoothstep_f32(0.10f, 0.26f, (u_p).y) * st__smoothstep_f32(0.02f, (-0.14f), u_wallDist));
var u_maturity: f32 = u_sat(u_uOpen);
var u_sc: vec4f = u_scarCoords(u_xz);
var u_sDist: f32 = (u_sc).x;
var u_alongT: f32 = (u_sc).y;
var u_taper: f32 = (u_sc).z;
var u_scarCore: f32 = (u_sc).w;
var u_ridgeAmp: f32 = mix(0.046f, 0.032f, u_maturity);
var u_scarRidge: f32 = (u_ridgeAmp * u_scarCore);
var u_flankTrough: f32 = (((-0.0085f) * exp((-u_sq(((abs(u_sDist) - 0.095f) / 0.038f))))) * u_taper);
var u_axialBump: f32 = ((0.004f * (u_vnoise(vec2f((u_alongT * 18.0f), 2.3f)) - 0.5f)) * u_scarCore);
var u_sut: vec2f = u_sutureMarks(u_sDist, u_alongT, u_taper);
var u_sutureDisp: f32 = ((((-0.010f) * (u_sut).x) * mix(1.0f, 0.72f, u_maturity)) - ((0.009f * (u_sut).y) * mix(1.0f, 0.75f, u_maturity)));
var u_cal: f32 = u_callusField(u_xz);
var u_calPlaque: f32 = (0.026f * st__smoothstep_f32(0.08f, 0.85f, u_cal));
var u_calNodules: f32 = ((0.008f * (u_fbm2(((u_xz * 6.5f) + 1.4f)) - 0.45f)) * st__smoothstep_f32(0.15f, 0.85f, u_cal));
var u_calVor: vec3f = u_voronoiEdge(((u_xz * 7.2f) + (0.3f * u_fbm2((u_xz * 4.0f)))));
var u_calCrack: f32 = (((-0.0075f) * (1.0f - st__smoothstep_f32(0.0f, 0.09f, (u_calVor).y))) * st__smoothstep_f32(0.45f, 0.92f, u_cal));
var u_fur: f32 = u_skinFurrows(u_xz, u_scarCore, u_cal);
var u_furDisp: f32 = ((-0.0095f) * u_fur);
var u_palmLineD: f32 = abs((((((u_xz).x - 0.14f) * 0.85f) + (((u_xz).y + 0.08f) * 0.52f)) - (0.06f * sin(((u_xz).y * 4.0f)))));
var u_palmCrease: f32 = ((((-0.012f) * exp((-u_sq((u_palmLineD / 0.024f))))) * (1.0f - st__smoothstep_f32(0.15f, 0.65f, u_scarCore))) * st__smoothstep_f32((-0.65f), 0.45f, (u_xz).y));
var u_meso: f32 = (((((((((u_scarRidge + u_flankTrough) + u_axialBump) + u_sutureDisp) + u_calPlaque) + u_calNodules) + u_calCrack) + u_furDisp) + u_palmCrease) * u_topMask);
u_dMacro = (u_dMacro - u_meso);
}
}
return (u_dMacro * 0.62f);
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
if (!((u_i < 160i))) { break; }
{
{
var u_d: f32 = u_map((u_ro + (u_rd * u_t)));
if ((u_d < 0.0007f)) {
return u_t;
}
u_t = (u_t + max(0.0006f, (u_d * 0.88f)));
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
if (!((u_i < 36i))) { break; }
{
{
var u_d: f32 = u_map((u_p + (u_l * u_t)));
u_vis = min(u_vis, min(max(((5.2f * u_d) / max(u_t, 1e-4f)), 0.04f), 1.0f));
if ((u_vis < 0.05f)) {
break;
}
u_t = (u_t + min(max((u_d * 0.85f), 0.012f), 0.18f));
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
var u_s: f32 = (0.024f * f32((u_i * u_i)));
var u_d: f32 = u_map((u_p + (u_n * u_s)));
u_ao = (u_ao - ((max(0.0f, (u_s - u_d)) / u_s) * (0.20f / f32(u_i))));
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
var u_base: vec3f = mix(vec3f(0.042f, 0.048f, 0.058f), vec3f(0.24f, 0.28f, 0.33f), vec3f(st__smoothstep_f32((-0.22f), 0.82f, (u_d).y)));
var u_a: vec3f = u_safeNorm((u_d + vec3f((0.06f * (u_p).x), (0.02f * (u_p).y), (0.07f * (u_p).z))));
var u_uv: vec2f = ((u_a).xz / max(0.16f, (u_a).y));
var u_blur: f32 = (0.075f + (u_rough * 0.86f));
var u_keyPanel: f32 = (1.0f - st__smoothstep_f32((-u_blur), u_blur, max((abs(((u_uv).x + 0.52f)) - 0.62f), (abs(((u_uv).y + 0.28f)) - 0.78f))));
var u_sideStrip: f32 = (1.0f - st__smoothstep_f32((-u_blur), u_blur, max((abs(((u_uv).x - 1.28f)) - 0.18f), (abs(((u_uv).y - 0.22f)) - 1.45f))));
var u_negFlag: f32 = (1.0f - st__smoothstep_f32((-u_blur), u_blur, max((abs(((u_uv).y - 1.55f)) - 0.28f), (abs((u_uv).x) - 1.70f))));
var u_above: f32 = st__smoothstep_f32(0.04f, 0.24f, (u_a).y);
var u_az: f32 = atan2((u_a).z, ((u_a).x + 1e-6f));
var u_rimWindow: f32 = ((exp((-u_sq(((u_az - 2.35f) / (0.18f + (u_rough * 0.55f)))))) * st__smoothstep_f32((-0.20f), 0.05f, (u_a).y)) * (1.0f - st__smoothstep_f32(0.45f, 0.80f, (u_a).y)));
if ((u_lightMode == 1i)) {
{
var u_g: vec3f = (vec3f(dot(u_base, vec3f(0.333f))) * 0.72f);
u_g = (((u_g * (1.0f - ((0.84f * u_negFlag) * u_above))) + (u_above * ((1.05f * u_keyPanel) + (0.72f * u_sideStrip)))) + (0.55f * u_rimWindow));
return u_g;
}
}
if ((u_lightMode == 2i)) {
{
var u_rake: f32 = ((exp((-u_sq(((u_az + 1.85f) / (0.14f + (u_rough * 0.45f)))))) * st__smoothstep_f32((-0.08f), 0.08f, (u_a).y)) * (1.0f - st__smoothstep_f32(0.24f, 0.48f, (u_a).y)));
return (((u_base * 0.42f) + (vec3f(2.65f, 2.42f, 2.12f) * u_rake)) + ((u_above * vec3f(0.45f, 0.52f, 0.62f)) * u_sideStrip));
}
}
if ((u_lightMode == 3i)) {
{
var u_backBox: f32 = ((exp((-u_sq(((u_az + 1.57f) / (0.28f + (u_rough * 0.50f)))))) * st__smoothstep_f32((-0.05f), 0.16f, (u_a).y)) * (1.0f - st__smoothstep_f32(0.55f, 0.88f, (u_a).y)));
return (((u_base * 0.38f) + (vec3f(2.75f, 2.52f, 2.22f) * u_backBox)) + ((u_above * vec3f(0.40f, 0.46f, 0.56f)) * u_keyPanel));
}
}
var u_col: vec3f = ((u_base * 0.78f) * (1.0f - ((0.86f * u_negFlag) * u_above)));
u_col = (u_col + (u_above * ((vec3f(1.52f, 1.44f, 1.34f) * u_keyPanel) + (vec3f(0.96f, 1.18f, 1.48f) * u_sideStrip))));
u_col = (u_col + (vec3f(0.95f, 0.84f, 0.72f) * u_rimWindow));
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
var u_a2: f32 = max(0.008f, pow(min(max(u_rough, 0.06f), 0.98f), 4.0f));
var u_d: f32 = (u_a2 / (u_PI * u_sq((((u_ndh * u_ndh) * (u_a2 - 1.0f)) + 1.0f))));
return min(4.0f, ((u_d * u_ndl) / ((4.0f * (u_ndl + 0.15f)) * (u_ndv + 0.15f))));
}
fn u_groundShadow(st__a0: vec3f, st__a1: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_lightDir: vec3f = st__a1;
var u_shift: vec2f = (((-(u_lightDir).xz) / max((u_lightDir).y, 0.28f)) * 0.16f);
var u_q: vec2f = ((u_p).xz - u_shift);
var u_wristTaper: f32 = (1.0f - (0.15f * st__smoothstep_f32((-0.15f), (-1.05f), (u_q).x)));
var u_ell: vec2f = vec2f(((u_q).x / 1.13f), ((u_q).y / (0.79f * u_wristTaper)));
var u_d: f32 = ((length(u_ell) - 1.0f) * 0.76f);
var u_tight: f32 = st__smoothstep_f32((-0.06f), 0.12f, u_d);
var u_soft: f32 = st__smoothstep_f32((-0.18f), 0.52f, u_d);
return ((0.16f + (0.44f * u_tight)) + (0.40f * u_soft));
}
fn u_benchColor(st__a0: vec3f, st__a1: vec3f, st__a2: i32) -> vec3f {
var u_p: vec3f = st__a0;
var u_lightDir: vec3f = st__a1;
var u_lightMode: i32 = st__a2;
var u_grain: f32 = (u_hash13((u_p * 210.0f)) - 0.5f);
var u_base: vec3f = select(vec3f(0.15f, 0.16f, 0.175f), vec3f(0.165f), (u_lightMode == 1i));
u_base = (u_base * (1.0f + (0.020f * u_grain)));
var u_sh: f32 = u_groundShadow(u_p, u_lightDir);
var u_pool: f32 = (0.46f + (0.54f * exp(((-0.15f) * dot(((u_p).xz - vec2f((-0.35f), 0.45f)), ((u_p).xz - vec2f((-0.35f), 0.45f)))))));
if ((u_lightMode == 2i)) {
u_pool = (u_pool * 0.78f);
}
if ((u_lightMode == 3i)) {
u_pool = (u_pool * 0.72f);
}
return ((u_base * (0.22f + (0.78f * u_sh))) * u_pool);
}
fn u_shadeSpecimen(st__a0: vec3f, st__a1: vec3f, st__a2: vec3f, st__a3: f32, st__a4: f32) -> vec3f {
var u_p: vec3f = st__a0;
var u_n: vec3f = st__a1;
var u_rd: vec3f = st__a2;
var u_t: f32 = st__a3;
var u_fw: f32 = st__a4;
var u_lightMode: i32 = u_uLightMode;
var u_maturity: f32 = u_sat(u_uOpen);
var u_uv: vec2f = (u_p).xz;
var u_sc: vec4f = u_scarCoords(u_uv);
var u_sDist: f32 = (u_sc).x;
var u_alongT: f32 = (u_sc).y;
var u_taper: f32 = (u_sc).z;
var u_scarCore: f32 = (u_sc).w;
var u_sut: vec2f = u_sutureMarks(u_sDist, u_alongT, u_taper);
var u_cal: f32 = u_callusField(u_uv);
var u_topMask: f32 = st__smoothstep_f32(0.08f, 0.22f, (u_p).y);
var u_microVis1: f32 = (1.0f - st__smoothstep_f32(0.008f, 0.026f, u_fw));
var u_microVis2: f32 = (1.0f - st__smoothstep_f32(0.004f, 0.014f, u_fw));
var u_normalSkinMask: f32 = (((1.0f - st__smoothstep_f32(0.14f, 0.68f, u_scarCore)) * (1.0f - st__smoothstep_f32(0.28f, 0.82f, u_cal))) * u_topMask);
var u_poreVor: vec3f = u_voronoiEdge(((u_uv * 28.0f) + (0.15f * u_vnoise((u_uv * 9.0f)))));
var u_porePit: f32 = (((st__smoothstep_f32(0.26f, 0.06f, (u_poreVor).x) * st__smoothstep_f32(0.35f, 0.78f, (u_poreVor).z)) * u_normalSkinMask) * u_microVis2);
var u_microGrid: f32 = (((1.0f - st__smoothstep_f32(0.0f, 0.16f, (u_poreVor).y)) * u_normalSkinMask) * u_microVis1);
var u_scarLines: f32 = sin(((u_sDist * 210.0f) + (2.2f * u_vnoise(vec2f((u_alongT * 24.0f), (u_sDist * 18.0f))))));
var u_scarMicro: f32 = (((0.5f + (0.5f * u_scarLines)) * u_scarCore) * u_microVis2);
var u_calPlate: vec3f = u_voronoiEdge(((u_uv * 16.5f) + (0.25f * u_fbm2((u_uv * 7.5f)))));
var u_calEdge: f32 = ((((1.0f - st__smoothstep_f32(0.0f, 0.14f, (u_calPlate).y)) * st__smoothstep_f32(0.25f, 0.85f, u_cal)) * u_topMask) * u_microVis1);
var u_calGrain: f32 = ((((u_fbm2((u_uv * 42.0f)) - 0.5f) * st__smoothstep_f32(0.20f, 0.80f, u_cal)) * u_topMask) * u_microVis2);
var u_upRef: vec3f = select(vec3f(1.0f, 0.0f, 0.0f), vec3f(0.0f, 1.0f, 0.0f), (abs((u_n).y) < 0.95f));
var u_tang: vec3f = u_safeNorm(cross(u_upRef, u_n));
var u_bitang: vec3f = cross(u_n, u_tang);
var u_eps: f32 = max(0.0022f, (u_fw * 0.45f));
var u_h0: f32 = ((((((-0.0038f) * u_porePit) - (0.0022f * u_microGrid)) + (0.0014f * u_scarMicro)) - (0.0034f * u_calEdge)) + (0.0028f * u_calGrain));
var u_uvX: vec2f = (u_uv + ((u_tang).xz * u_eps));
var u_uvZ: vec2f = (u_uv + ((u_bitang).xz * u_eps));
var u_hx: f32 = ((((((-0.0038f) * st__smoothstep_f32(0.26f, 0.06f, (u_voronoiEdge(((u_uvX * 28.0f) + (0.15f * u_vnoise((u_uvX * 9.0f)))))).x)) * u_normalSkinMask) * u_microVis2) - ((((0.0034f * (1.0f - st__smoothstep_f32(0.0f, 0.14f, (u_voronoiEdge(((u_uvX * 16.5f) + (0.25f * u_fbm2((u_uvX * 7.5f)))))).y))) * st__smoothstep_f32(0.25f, 0.85f, u_cal)) * u_topMask) * u_microVis1)) + ((((0.0028f * (u_fbm2((u_uvX * 42.0f)) - 0.5f)) * st__smoothstep_f32(0.20f, 0.80f, u_cal)) * u_topMask) * u_microVis2));
var u_hz: f32 = ((((((-0.0038f) * st__smoothstep_f32(0.26f, 0.06f, (u_voronoiEdge(((u_uvZ * 28.0f) + (0.15f * u_vnoise((u_uvZ * 9.0f)))))).x)) * u_normalSkinMask) * u_microVis2) - ((((0.0034f * (1.0f - st__smoothstep_f32(0.0f, 0.14f, (u_voronoiEdge(((u_uvZ * 16.5f) + (0.25f * u_fbm2((u_uvZ * 7.5f)))))).y))) * st__smoothstep_f32(0.25f, 0.85f, u_cal)) * u_topMask) * u_microVis1)) + ((((0.0028f * (u_fbm2((u_uvZ * 42.0f)) - 0.5f)) * st__smoothstep_f32(0.20f, 0.80f, u_cal)) * u_topMask) * u_microVis2));
var u_nMicro: vec3f = u_safeNorm(((u_n - ((u_tang * ((u_hx - u_h0) / u_eps)) * 0.42f)) - ((u_bitang * ((u_hz - u_h0) / u_eps)) * 0.42f)));
var u_fur: f32 = u_skinFurrows(u_uv, u_scarCore, u_cal);
var u_mottle: f32 = u_fbm2((u_uv * 4.8f));
var u_fineMottle: f32 = u_fbm2(((u_uv * 16.0f) + 5.2f));
var u_skinBase: vec3f = mix(vec3f(0.56f, 0.35f, 0.26f), vec3f(0.68f, 0.46f, 0.35f), vec3f(u_mottle));
u_skinBase = mix(u_skinBase, vec3f(0.52f, 0.27f, 0.22f), vec3f((0.18f * st__smoothstep_f32(0.35f, 0.85f, u_fineMottle))));
u_skinBase = (u_skinBase * ((1.0f - (0.18f * u_fur)) - (0.22f * u_porePit)));
var u_callusBase: vec3f = mix(vec3f(0.70f, 0.57f, 0.34f), vec3f(0.81f, 0.71f, 0.48f), vec3f(u_fbm2(((u_uv * 6.0f) + 3.1f))));
u_callusBase = mix(u_callusBase, vec3f(0.86f, 0.81f, 0.68f), vec3f((0.42f * u_calEdge)));
var u_calMix: f32 = (st__smoothstep_f32(0.14f, 0.78f, u_cal) * u_topMask);
var u_scarFresh: vec3f = mix(vec3f(0.66f, 0.29f, 0.28f), vec3f(0.76f, 0.41f, 0.38f), vec3f(((0.55f * u_scarCore) + (0.25f * u_fineMottle))));
var u_scarMature: vec3f = mix(vec3f(0.75f, 0.67f, 0.60f), vec3f(0.84f, 0.78f, 0.71f), vec3f(((0.60f * u_scarCore) + (0.20f * u_scarMicro))));
var u_scarBase: vec3f = mix(u_scarFresh, u_scarMature, vec3f(u_maturity));
var u_periHalo: f32 = ((exp((-u_sq(((abs(u_sDist) - 0.088f) / 0.045f)))) * u_taper) * u_topMask);
var u_haloCol: vec3f = mix(vec3f(0.62f, 0.28f, 0.26f), vec3f(0.69f, 0.56f, 0.49f), vec3f(u_maturity));
var u_sutureCol: vec3f = mix(vec3f(0.54f, 0.23f, 0.23f), vec3f(0.82f, 0.76f, 0.70f), vec3f(u_maturity));
var u_albedo: vec3f = mix(u_skinBase, u_callusBase, vec3f(u_calMix));
u_albedo = mix(u_albedo, u_haloCol, vec3f((u_periHalo * mix(0.45f, 0.16f, u_maturity))));
var u_scarBlend: f32 = (st__smoothstep_f32(0.12f, 0.72f, u_scarCore) * u_topMask);
u_albedo = mix(u_albedo, u_scarBase, vec3f(u_scarBlend));
u_albedo = mix(u_albedo, u_sutureCol, vec3f(u_sat(((((u_sut).x * 0.52f) + ((u_sut).y * 0.68f)) * u_topMask))));
var u_rough: f32 = mix(0.44f, 0.76f, u_calMix);
u_rough = mix(u_rough, mix(0.21f, 0.29f, u_maturity), u_scarBlend);
u_rough = min(max((((u_rough + (0.10f * u_fur)) + (0.12f * u_calEdge)) - (0.05f * u_scarMicro)), 0.14f), 0.88f);
var u_coatWeight: f32 = mix(0.28f, 0.04f, u_calMix);
u_coatWeight = mix(u_coatWeight, mix(0.58f, 0.36f, u_maturity), u_scarBlend);
var u_coatRough: f32 = mix(0.18f, 0.26f, u_maturity);
var u_sssTint: vec3f = mix(vec3f(0.86f, 0.28f, 0.16f), vec3f(0.52f, 0.36f, 0.14f), vec3f(u_calMix));
u_sssTint = mix(u_sssTint, mix(vec3f(0.95f, 0.24f, 0.18f), vec3f(0.76f, 0.52f, 0.40f), vec3f(u_maturity)), vec3f(u_scarBlend));
var u_sssStrength: f32 = mix(0.36f, 0.14f, u_calMix);
u_sssStrength = mix(u_sssStrength, mix(0.48f, 0.22f, u_maturity), u_scarBlend);
var u_keyDir: vec3f;
var u_fillDir: vec3f;
var u_keyCol: vec3f;
var u_fillCol: vec3f;
if ((u_lightMode == 1i)) {
{
u_keyDir = u_safeNorm((vec3f((-2.6f), 3.3f, 2.0f) - (u_p * 0.22f)));
u_fillDir = u_safeNorm((vec3f(2.8f, 1.6f, (-0.9f)) - (u_p * 0.18f)));
u_keyCol = vec3f(1.06f);
u_fillCol = vec3f(0.24f);
u_albedo = (vec3f(0.43f) * (((1.0f - (0.18f * u_fur)) - (0.14f * u_porePit)) - (0.12f * u_calEdge)));
u_rough = 0.46f;
u_coatWeight = 0.06f;
u_sssStrength = 0.0f;
}
} else {
if ((u_lightMode == 2i)) {
{
u_keyDir = u_safeNorm((vec3f((-3.4f), 0.82f, 0.75f) - (u_p * 0.18f)));
u_fillDir = u_safeNorm(vec3f(2.5f, 1.9f, (-1.2f)));
u_keyCol = vec3f(1.92f, 1.76f, 1.54f);
u_fillCol = vec3f(0.26f, 0.32f, 0.40f);
}
} else {
if ((u_lightMode == 3i)) {
{
u_keyDir = u_safeNorm((vec3f(0.4f, 1.55f, (-3.2f)) - (u_p * 0.20f)));
u_fillDir = u_safeNorm(vec3f((-2.1f), 2.2f, 2.0f));
u_keyCol = vec3f(2.02f, 1.84f, 1.60f);
u_fillCol = vec3f(0.28f, 0.32f, 0.40f);
}
} else {
{
var u_sway: f32 = (0.08f * sin((u_iTime * 0.65f)));
u_keyDir = u_safeNorm((vec3f(((-2.6f) + u_sway), 3.5f, 2.0f) - (u_p * 0.22f)));
u_fillDir = u_safeNorm((vec3f(2.8f, 1.65f, (-0.85f)) - (u_p * 0.18f)));
u_keyCol = vec3f(1.16f, 1.10f, 1.02f);
u_fillCol = vec3f(0.22f, 0.27f, 0.35f);
}
}
}
}
var u_sh: f32 = u_calcShadow((u_p + (u_n * 0.004f)), u_keyDir);
var u_ao: f32 = u_calcAO(u_p, u_n);
var u_v: vec3f = (-u_rd);
var u_ndl: f32 = dot(u_nMicro, u_keyDir);
var u_ndlDiff: f32 = max(u_ndl, 0.0f);
var u_ndlFill: f32 = max(dot(u_nMicro, u_fillDir), 0.0f);
var u_wrap: f32 = u_sat(((u_ndl + 0.52f) / 1.52f));
var u_backScatter: f32 = (pow(max(u_sat(dot(u_v, ((-u_keyDir) + (u_n * 0.48f)))), 1e-5f), 2.6f) * (0.45f + (0.55f * st__smoothstep_f32(0.05f, 0.52f, (u_p).y))));
var u_thick: f32 = u_sat((1.0f + (u_map((u_p - (u_keyDir * 0.14f))) * 5.2f)));
var u_sss: vec3f = ((u_sssTint * u_sssStrength) * ((((u_wrap * (1.0f - u_ndlDiff)) * 0.80f) * (0.25f + (0.75f * u_sh))) + ((u_backScatter * (0.30f + (0.85f * u_thick))) * select(0.72f, 1.95f, (u_lightMode == 3i)))));
var u_amb: vec3f = select(mix(vec3f(0.055f, 0.050f, 0.058f), vec3f(0.14f, 0.15f, 0.17f), vec3f((0.5f + (0.5f * (u_nMicro).y)))), vec3f((0.11f + (0.09f * max((u_nMicro).y, 0.0f)))), (u_lightMode == 1i));
var u_diffuse: vec3f = ((u_albedo * ((u_amb + ((u_keyCol * u_ndlDiff) * u_sh)) + ((u_fillCol * u_ndlFill) * 0.65f))) + (u_sss * u_keyCol));
var u_cosI: f32 = u_sat(dot(u_nMicro, u_v));
var u_fresnel: f32 = (0.028f + (0.972f * pow(max((1.0f - u_cosI), 1e-5f), 5.0f)));
var u_reflDir: vec3f = reflect(u_rd, u_nMicro);
var u_env: vec3f = u_studioSky(u_reflDir, u_p, u_rough, u_lightMode);
var u_envCoat: vec3f = u_studioSky(u_reflDir, u_p, u_coatRough, u_lightMode);
var u_specBase: f32 = (u_ggxSpec(u_nMicro, u_v, u_keyDir, u_rough) * u_sh);
var u_specFill: f32 = u_ggxSpec(u_nMicro, u_v, u_fillDir, u_rough);
var u_specCoat: f32 = (u_ggxSpec(u_nMicro, u_v, u_keyDir, u_coatRough) * u_sh);
var u_spec: vec3f = (u_fresnel * (((u_env * (0.30f + (0.70f * u_sh))) + ((u_keyCol * u_specBase) * 0.78f)) + ((u_fillCol * u_specFill) * 0.50f)));
u_spec = (u_spec + ((u_coatWeight * u_fresnel) * (((u_envCoat * (0.28f + (0.72f * u_sh))) * 0.42f) + ((u_keyCol * u_specCoat) * 0.85f))));
var u_sheen: f32 = ((pow(max((1.0f - u_cosI), 1e-5f), 3.2f) * (0.06f + (0.05f * u_calMix))) * (0.35f + (0.65f * u_sh)));
var u_sheenCol: vec3f = select(mix(vec3f(0.82f, 0.68f, 0.58f), vec3f(0.88f, 0.82f, 0.65f), vec3f(u_calMix)), vec3f(0.65f), (u_lightMode == 1i));
var u_col: vec3f = max(vec3f(0.0f), (u_ao * ((u_diffuse + u_spec) + (u_sheen * u_sheenCol))));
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
u_eye = vec3f(((-0.08f) + (u_orbit * 0.4f)), 1.06f, 1.04f);
u_at = vec3f(0.10f, 0.43f, 0.06f);
u_focal = 3.05f;
}
} else {
{
u_eye = vec3f(((-0.34f) + u_orbit), 2.28f, 2.52f);
u_at = vec3f(0.02f, 0.25f, 0.02f);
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
st__t1 = u_safeNorm(vec3f((-3.4f), 0.82f, 0.75f));
} else {
var st__t0: vec3f;
if ((u_uLightMode == 3i)) {
st__t0 = u_safeNorm(vec3f(0.4f, 1.55f, (-3.2f)));
} else {
st__t0 = u_safeNorm(vec3f((-2.4f), 4.1f, 2.2f));
}
st__t1 = st__t0;
}
var u_keyDir: vec3f = st__t1;
if ((u_t < 0.0f)) {
{
if ((u_groundT >= u_FAR)) {
{
var u_bg: vec3f = (u_benchColor(vec3f(0.0f, 0.0f, (-9.0f)), u_keyDir, u_uLightMode) * 0.68f);
return u_bg;
}
}
return u_benchColor(u_pHit, u_keyDir, u_uLightMode);
}
}
var u_n: vec3f = u_calcNormal(u_pHit);
return u_shadeSpecimen(u_pHit, u_n, u_rd, u_t, u_fw);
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
