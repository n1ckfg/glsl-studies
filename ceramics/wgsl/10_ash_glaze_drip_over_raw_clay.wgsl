// Ported from ceramics/lib/10_ash_glaze_drip_over_raw_clay.glsl with glsl-to-wgsl (naga-backed)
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
const u_FAR: f32 = 20.0f;
const u_JAR_H: f32 = 1.32f;
const u_WALL_THICK: f32 = 0.088f;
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
fn u_angleDiff(st__a0: f32, st__a1: f32) -> f32 {
var u_a: f32 = st__a0;
var u_b: f32 = st__a1;
var u_d: f32 = (u_a - u_b);
return (u_d - (u_TAU * floor(((u_d + u_PI) / u_TAU))));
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
u_p = (((u_rot2(0.57f) * u_p) * 2.03f) + vec2f(11.3f, (-7.8f)));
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
fn u_jarOuterRadius(st__a0: f32, st__a1: f32) -> f32 {
var u_y: f32 = st__a0;
var u_theta: f32 = st__a1;
var u_h: f32 = min(max((u_y / u_JAR_H), 0.0f), 1.0f);
var u_belly: f32 = sin((pow(min(max(u_h, 0.001f), 0.999f), 0.78f) * u_PI));
var u_r: f32 = (0.54f + (0.30f * u_belly));
var u_neckPinch: f32 = ((-0.055f) * st__smoothstep_f32(0.76f, 0.94f, u_h));
var u_lipRoll: f32 = (0.032f * exp((-u_sq(((u_h - 0.975f) / 0.038f)))));
var u_footStep: f32 = ((-0.036f) * (1.0f - st__smoothstep_f32(0.055f, 0.095f, u_y)));
var u_asym: f32 = ((0.011f * cos(((2.0f * u_theta) + 0.55f))) + (0.006f * sin(((3.0f * u_theta) - 1.1f))));
return ((((u_r + u_neckPinch) + u_lipRoll) + u_footStep) + u_asym);
}
fn u_throwingRibs(st__a0: f32, st__a1: f32) -> f32 {
var u_y: f32 = st__a0;
var u_theta: f32 = st__a1;
var u_wobble: f32 = ((0.014f * sin(((u_theta * 2.0f) + (u_y * 4.2f)))) + (0.007f * cos(((u_theta * 3.0f) - (u_y * 6.0f)))));
var u_r1: f32 = sin(((u_y + u_wobble) * 52.0f));
var u_r2: f32 = (sin((((u_y + (u_wobble * 0.6f)) * 118.0f) + 1.3f)) * 0.35f);
var u_ribMask: f32 = (st__smoothstep_f32(0.08f, 0.18f, u_y) * st__smoothstep_f32(1.29f, 1.14f, u_y));
return (((u_r1 * 0.0046f) + (u_r2 * 0.0018f)) * u_ribMask);
}
fn u_mapClay(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_r: f32 = length((u_p).xz);
var u_theta: f32 = atan2((u_p).z, ((u_p).x + 1e-6f));
var u_yClamped: f32 = min(max((u_p).y, 0.0f), u_JAR_H);
var u_rOut: f32 = u_jarOuterRadius(u_yClamped, u_theta);
var u_rIn: f32 = (u_rOut - u_WALL_THICK);
var u_dOuter: f32 = (u_r - u_rOut);
var u_dInner: f32 = (u_rIn - u_r);
var u_dCavity: f32 = max(u_dInner, (0.14f - (u_p).y));
var u_dWall: f32 = max(u_dOuter, (-u_dCavity));
var u_dTop: f32 = ((u_p).y - u_JAR_H);
var u_dBot: f32 = (-(u_p).y);
var u_d: f32 = u_smax(u_dWall, u_dTop, 0.038f);
u_d = u_smax(u_d, u_dBot, 0.014f);
if (((abs(u_d) < 0.06f) & (u_r > (u_rOut - 0.045f)))) {
{
u_d = (u_d - u_throwingRibs((u_p).y, u_theta));
}
}
return u_d;
}
fn u_glazeFrontierY(st__a0: f32) -> f32 {
var u_theta: f32 = st__a0;
var u_flow: f32 = u_sat(u_uOpen);
var u_wave: f32 = (((0.048f * sin(((u_theta * 3.0f) - 0.6f))) + (0.032f * cos(((u_theta * 5.0f) + 1.1f)))) + (0.016f * sin(((u_theta * 8.0f) + 0.3f))));
return ((0.96f + u_wave) - (0.15f * u_flow));
}
fn u_dripParams(st__a0: i32) -> vec4f {
var u_idx: i32 = st__a0;
var u_flow: f32 = u_sat(u_uOpen);
var u_theta0: f32;
var u_baseTip: f32;
var u_beadR: f32;
var u_streamW: f32;
if ((u_idx == 0i)) {
{
u_theta0 = 1.46f;
u_baseTip = 0.48f;
u_beadR = 0.068f;
u_streamW = 0.034f;
}
} else {
if ((u_idx == 1i)) {
{
u_theta0 = 1.90f;
u_baseTip = 0.60f;
u_beadR = 0.058f;
u_streamW = 0.030f;
}
} else {
if ((u_idx == 2i)) {
{
u_theta0 = 1.08f;
u_baseTip = 0.64f;
u_beadR = 0.054f;
u_streamW = 0.029f;
}
} else {
if ((u_idx == 3i)) {
{
u_theta0 = 1.68f;
u_baseTip = 0.76f;
u_beadR = 0.046f;
u_streamW = 0.026f;
}
} else {
if ((u_idx == 4i)) {
{
u_theta0 = 2.28f;
u_baseTip = 0.54f;
u_beadR = 0.060f;
u_streamW = 0.032f;
}
} else {
if ((u_idx == 5i)) {
{
u_theta0 = 0.68f;
u_baseTip = 0.58f;
u_beadR = 0.054f;
u_streamW = 0.030f;
}
} else {
if ((u_idx == 6i)) {
{
u_theta0 = 2.74f;
u_baseTip = 0.66f;
u_beadR = 0.052f;
u_streamW = 0.028f;
}
} else {
if ((u_idx == 7i)) {
{
u_theta0 = 0.18f;
u_baseTip = 0.68f;
u_beadR = 0.050f;
u_streamW = 0.028f;
}
} else {
if ((u_idx == 8i)) {
{
u_theta0 = (-2.20f);
u_baseTip = 0.58f;
u_beadR = 0.056f;
u_streamW = 0.030f;
}
} else {
{
u_theta0 = (-0.95f);
u_baseTip = 0.60f;
u_beadR = 0.054f;
u_streamW = 0.030f;
}
}
}
}
}
}
}
}
}
}
var u_tipY: f32 = max(0.18f, (u_baseTip - (u_flow * (0.28f + (0.08f * u_hash12(vec2f(f32(u_idx), 4.7f)))))));
return vec4f(u_theta0, u_tipY, u_beadR, u_streamW);
}
fn u_mapGlaze(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_r: f32 = length((u_p).xz);
var u_theta: f32 = atan2((u_p).z, ((u_p).x + 1e-6f));
var u_yClamped: f32 = min(max((u_p).y, 0.0f), u_JAR_H);
var u_rOut: f32 = u_jarOuterRadius(u_yClamped, u_theta);
var u_fY: f32 = u_glazeFrontierY(u_theta);
var u_rimPool: f32 = (0.016f * exp((-u_sq((((u_p).y - 1.24f) / 0.10f)))));
var u_edgeBead: f32 = (0.012f * exp((-u_sq((((u_p).y - (u_fY + 0.024f)) / 0.036f)))));
var u_blanketThick: f32 = ((0.014f + u_rimPool) + u_edgeBead);
var u_dShellOuter: f32 = (u_r - (u_rOut + u_blanketThick));
var u_dOuterBlanket: f32 = u_smax(max(u_dShellOuter, ((u_p).y - (u_JAR_H + 0.014f))), (u_fY - (u_p).y), 0.022f);
u_dOuterBlanket = max(u_dOuterBlanket, ((u_rOut - 0.032f) - u_r));
var u_dRimRing: f32 = max((u_r - (u_rOut + u_blanketThick)), (((u_rOut - u_WALL_THICK) - 0.010f) - u_r));
var u_dRimSpill: f32 = u_smax(max(u_dRimRing, ((u_p).y - (u_JAR_H + 0.014f))), (1.08f - (u_p).y), 0.036f);
var u_dBlanket: f32 = min(u_dOuterBlanket, u_dRimSpill);
var u_dGlaze: f32 = u_dBlanket;
if ((((abs((u_r - u_rOut)) < 0.24f) & ((u_p).y > 0.06f)) & ((u_p).y < 1.15f))) {
{
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 10i))) { break; }
{
{
var u_dp: vec4f = u_dripParams(u_i);
var u_th0: f32 = (u_dp).x;
var u_tipY: f32 = (u_dp).y;
var u_beadR: f32 = (u_dp).z;
var u_streamW: f32 = (u_dp).w;
var u_dThRough: f32 = u_angleDiff(u_theta, u_th0);
if (((abs(u_dThRough) > 0.36f) | ((u_p).y < (u_tipY - 0.16f)))) {
continue;
}
var u_fi: f32 = f32(u_i);
var u_meander: f32 = ((0.024f * sin((((u_p).y * 6.8f) + (u_fi * 2.1f)))) * st__smoothstep_f32((u_fY + 0.05f), u_tipY, (u_p).y));
var u_thCenter: f32 = (u_th0 + u_meander);
var u_dArc: f32 = (u_angleDiff(u_theta, u_thCenter) * u_rOut);
var u_beadY: f32 = (u_tipY + (u_beadR * 0.78f));
var u_rAtBead: f32 = u_jarOuterRadius(u_beadY, u_thCenter);
var u_beadCenter: vec3f = vec3f((cos(u_thCenter) * (u_rAtBead - 0.008f)), u_beadY, (sin(u_thCenter) * (u_rAtBead - 0.008f)));
var u_nRad: vec3f = vec3f(cos(u_thCenter), 0.0f, sin(u_thCenter));
var u_tTan: vec3f = vec3f((-sin(u_thCenter)), 0.0f, cos(u_thCenter));
var u_rel: vec3f = (u_p - u_beadCenter);
var u_locR: f32 = dot(u_rel, u_nRad);
var u_locT: f32 = dot(u_rel, u_tTan);
var u_locY: f32 = (u_rel).y;
var u_dropTaper: f32 = mix(1.12f, 0.72f, st__smoothstep_f32((-u_beadR), (u_beadR * 1.35f), u_locY));
var u_eScale: vec3f = vec3f(((u_beadR * 0.74f) * u_dropTaper), (u_beadR * 1.18f), ((u_beadR * 0.88f) * u_dropTaper));
var u_qDrop: vec3f = (vec3f(u_locR, u_locY, u_locT) / u_eScale);
var u_dBead: f32 = ((length(u_qDrop) - 1.0f) * min((u_eScale).x, min((u_eScale).y, (u_eScale).z)));
var u_startY: f32 = (u_fY + 0.06f);
var u_ySeg: f32 = min(max((u_p).y, u_beadY), u_startY);
var u_tAlong: f32 = u_sat(((u_startY - u_ySeg) / max((u_startY - u_beadY), 0.05f)));
var u_neckPinch: f32 = (1.0f - (0.24f * exp((-u_sq(((u_tAlong - 0.78f) / 0.18f))))));
var u_wCur: f32 = ((u_streamW * u_neckPinch) * mix(1.22f, 0.86f, u_tAlong));
var u_thickCur: f32 = ((0.021f * u_neckPinch) * mix(1.05f, 0.82f, u_tAlong));
var u_radialDist: f32 = (u_r - (u_rOut - 0.006f));
var u_qRiv: vec3f = vec3f((u_radialDist / u_thickCur), (((u_p).y - u_ySeg) / 0.032f), (u_dArc / u_wCur));
var u_dRiv: f32 = ((length(u_qRiv) - 1.0f) * min(u_thickCur, u_wCur));
var u_dDrip: f32 = u_smin(u_dBead, u_dRiv, 0.022f);
u_dGlaze = u_smin(u_dGlaze, u_dDrip, 0.024f);
}
}
continuing {
u_i = (u_i + 1i);
}
}
}
}
}
return u_dGlaze;
}
fn u_map(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_bc: vec3f = (u_p - vec3f(0.0f, 0.66f, 0.0f));
var u_bSph: f32 = (length(u_bc) - 1.24f);
if ((u_bSph > 0.25f)) {
return u_bSph;
}
var u_dClay: f32 = u_mapClay(u_p);
var u_dGlaze: f32 = u_mapGlaze(u_p);
return (u_smin(u_dClay, u_dGlaze, 0.0045f) * 0.74f);
}
fn u_calcNormal(st__a0: vec3f) -> vec3f {
var u_p: vec3f = st__a0;
const u_e: vec2f = vec2f(0.0012f, 0.0f);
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
if (!((u_i < 165i))) { break; }
{
{
var u_d: f32 = u_map((u_ro + (u_rd * u_t)));
if ((u_d < 0.00065f)) {
return u_t;
}
u_t = (u_t + max(0.00055f, (u_d * 0.88f)));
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
var u_t: f32 = 0.015f;
var u_vis: f32 = 1.0f;
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 38i))) { break; }
{
{
var u_d: f32 = u_map((u_p + (u_l * u_t)));
u_vis = min(u_vis, min(max(((5.0f * u_d) / max(u_t, 1e-4f)), 0.04f), 1.0f));
if ((u_vis < 0.05f)) {
break;
}
u_t = (u_t + min(max((u_d * 0.85f), 0.012f), 0.20f));
if ((u_t > 2.6f)) {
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
var u_s: f32 = (0.025f * f32((u_i * u_i)));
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
fn u_getKeyDir(st__a0: i32, st__a1: vec3f) -> vec3f {
var u_lightMode: i32 = st__a0;
var u_p: vec3f = st__a1;
if ((u_lightMode == 2i)) {
return u_safeNorm((vec3f((-3.6f), 0.85f, 0.95f) - (u_p * 0.16f)));
}
if ((u_lightMode == 3i)) {
return u_safeNorm((vec3f(0.35f, 1.50f, (-3.3f)) - (u_p * 0.18f)));
}
var u_sway: f32 = (0.08f * sin((u_iTime * 0.6f)));
return u_safeNorm((vec3f(((-2.5f) + u_sway), 3.45f, 2.2f) - (u_p * 0.20f)));
}
fn u_studioSky(st__a0: vec3f, st__a1: vec3f, st__a2: f32, st__a3: i32) -> vec3f {
var u_d: vec3f = st__a0;
var u_p: vec3f = st__a1;
var u_rough: f32 = st__a2;
var u_lightMode: i32 = st__a3;
var u_base: vec3f = mix(vec3f(0.038f, 0.044f, 0.054f), vec3f(0.23f, 0.27f, 0.32f), vec3f(st__smoothstep_f32((-0.22f), 0.82f, (u_d).y)));
var u_a: vec3f = u_safeNorm((u_d + vec3f((0.06f * (u_p).x), (0.02f * (u_p).y), (0.07f * (u_p).z))));
var u_uv: vec2f = ((u_a).xz / max(0.15f, (u_a).y));
var u_blur: f32 = (0.052f + (u_rough * 0.86f));
var u_keyPanel: f32 = (1.0f - st__smoothstep_f32((-u_blur), u_blur, max((abs(((u_uv).x + 0.54f)) - 0.62f), (abs(((u_uv).y + 0.26f)) - 0.80f))));
var u_sideStrip: f32 = (1.0f - st__smoothstep_f32((-u_blur), u_blur, max((abs(((u_uv).x - 1.30f)) - 0.16f), (abs(((u_uv).y - 0.20f)) - 1.52f))));
var u_negFlag: f32 = (1.0f - st__smoothstep_f32((-u_blur), u_blur, max((abs(((u_uv).y - 1.52f)) - 0.28f), (abs((u_uv).x) - 1.72f))));
var u_above: f32 = st__smoothstep_f32(0.04f, 0.23f, (u_a).y);
var u_az: f32 = atan2((u_a).z, ((u_a).x + 1e-6f));
var u_rimWindow: f32 = ((exp((-u_sq(((u_az - 2.38f) / (0.16f + (u_rough * 0.52f)))))) * st__smoothstep_f32((-0.18f), 0.06f, (u_a).y)) * (1.0f - st__smoothstep_f32(0.48f, 0.82f, (u_a).y)));
if ((u_lightMode == 1i)) {
{
var u_g: vec3f = (vec3f(dot(u_base, vec3f(0.333f))) * 0.72f);
u_g = (((u_g * (1.0f - ((0.86f * u_negFlag) * u_above))) + (u_above * ((1.22f * u_keyPanel) + (0.80f * u_sideStrip)))) + (0.62f * u_rimWindow));
return u_g;
}
}
if ((u_lightMode == 2i)) {
{
var u_rake: f32 = ((exp((-u_sq(((u_az + 1.92f) / (0.13f + (u_rough * 0.42f)))))) * st__smoothstep_f32((-0.08f), 0.08f, (u_a).y)) * (1.0f - st__smoothstep_f32(0.24f, 0.48f, (u_a).y)));
return (((u_base * 0.40f) + (vec3f(2.85f, 2.58f, 2.24f) * u_rake)) + ((u_above * vec3f(0.45f, 0.54f, 0.65f)) * u_sideStrip));
}
}
if ((u_lightMode == 3i)) {
{
var u_backBox: f32 = ((exp((-u_sq(((u_az + 1.57f) / (0.30f + (u_rough * 0.50f)))))) * st__smoothstep_f32((-0.05f), 0.16f, (u_a).y)) * (1.0f - st__smoothstep_f32(0.58f, 0.90f, (u_a).y)));
return (((u_base * 0.36f) + (vec3f(3.05f, 2.78f, 2.40f) * u_backBox)) + ((u_above * vec3f(0.42f, 0.48f, 0.58f)) * u_keyPanel));
}
}
var u_col: vec3f = ((u_base * 0.78f) * (1.0f - ((0.88f * u_negFlag) * u_above)));
u_col = (u_col + (u_above * ((vec3f(1.75f, 1.66f, 1.52f) * u_keyPanel) + (vec3f(1.06f, 1.30f, 1.60f) * u_sideStrip))));
u_col = (u_col + (vec3f(1.08f, 0.95f, 0.80f) * u_rimWindow));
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
var u_a2: f32 = max(0.0012f, pow(min(max(u_rough, 0.04f), 0.98f), 4.0f));
var u_d: f32 = (u_a2 / (u_PI * u_sq((((u_ndh * u_ndh) * (u_a2 - 1.0f)) + 1.0f))));
return min(7.0f, ((u_d * u_ndl) / ((4.0f * (u_ndl + 0.14f)) * (u_ndv + 0.14f))));
}
fn u_groundShadow(st__a0: vec3f, st__a1: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_lightDir: vec3f = st__a1;
var u_shift: vec2f = ((-(u_lightDir).xz) / max((u_lightDir).y, 0.28f));
var u_dFoot: f32 = (length((u_p).xz) - 0.53f);
var u_tight: f32 = st__smoothstep_f32((-0.04f), 0.11f, u_dFoot);
var u_dBelly: f32 = (length(((u_p).xz - (u_shift * 0.52f))) - 0.80f);
var u_soft: f32 = st__smoothstep_f32((-0.20f), 0.48f, u_dBelly);
return ((0.14f + (0.44f * u_tight)) + (0.42f * u_soft));
}
fn u_benchColor(st__a0: vec3f, st__a1: vec3f, st__a2: i32) -> vec3f {
var u_p: vec3f = st__a0;
var u_lightDir: vec3f = st__a1;
var u_lightMode: i32 = st__a2;
var u_grain: f32 = (u_hash13((u_p * 215.0f)) - 0.5f);
var u_base: vec3f = select(vec3f(0.155f, 0.162f, 0.172f), vec3f(0.165f), (u_lightMode == 1i));
u_base = (u_base * (1.0f + (0.020f * u_grain)));
var u_sh: f32 = u_groundShadow(u_p, u_lightDir);
var u_pool: f32 = (0.44f + (0.56f * exp(((-0.14f) * dot(((u_p).xz - vec2f((-0.30f), 0.45f)), ((u_p).xz - vec2f((-0.30f), 0.45f)))))));
if ((u_lightMode == 2i)) {
u_pool = (u_pool * 0.76f);
}
if ((u_lightMode == 3i)) {
u_pool = (u_pool * 0.70f);
}
var u_col: vec3f = ((u_base * (0.22f + (0.78f * u_sh))) * u_pool);
if ((u_lightMode == 1i)) {
u_col = vec3f(dot(u_col, vec3f(0.299f, 0.587f, 0.114f)));
}
return u_col;
}
fn u_shadeSpecimen(st__a0: vec3f, st__a1: vec3f, st__a2: vec3f, st__a3: f32) -> vec3f {
var u_p: vec3f = st__a0;
var u_n: vec3f = st__a1;
var u_rd: vec3f = st__a2;
var u_fw: f32 = st__a3;
var u_lightMode: i32 = u_uLightMode;
var u_theta: f32 = atan2((u_p).z, ((u_p).x + 1e-6f));
var u_cylUV: vec2f = vec2f((u_theta * 0.78f), (u_p).y);
var u_dClay: f32 = u_mapClay(u_p);
var u_dGlaze: f32 = u_mapGlaze(u_p);
var u_edgeW: f32 = min(max((u_fw * 0.8f), 0.0012f), 0.0055f);
var u_glazeMask: f32 = st__smoothstep_f32((-u_edgeW), u_edgeW, (u_dClay - u_dGlaze));
var u_glazeDepth: f32 = max(0.0f, (u_dClay - u_dGlaze));
var u_optDepth: f32 = (u_glazeDepth + (0.006f * u_glazeMask));
var u_distFromGlaze: f32 = max(0.0f, u_dGlaze);
var u_meniscusHalo: f32 = ((1.0f - u_glazeMask) * exp((-u_sq((u_distFromGlaze / 0.026f)))));
var u_tightMeniscus: f32 = ((1.0f - u_glazeMask) * exp((-u_sq((u_distFromGlaze / 0.009f)))));
var u_microVis1: f32 = (1.0f - st__smoothstep_f32(0.006f, 0.022f, u_fw));
var u_microVis2: f32 = (1.0f - st__smoothstep_f32(0.003f, 0.012f, u_fw));
var u_clayMask: f32 = (1.0f - u_glazeMask);
var u_grogCoarse: f32 = ((u_fbm2(((u_cylUV * 34.0f) + vec2f(3.1f, 1.7f))) - 0.5f) * u_microVis1);
var u_grogFine: f32 = ((u_vnoise((u_cylUV * 125.0f)) - 0.5f) * u_microVis2);
var u_turnLines: f32 = ((sin((((u_p).y * 235.0f) + (3.0f * u_fbm2((u_cylUV * 8.0f))))) * 0.5f) * u_microVis2);
var u_ironVor1: vec3f = u_voronoiEdge(((u_cylUV * 19.5f) + (0.18f * u_vnoise((u_cylUV * 6.0f)))));
var u_ironDot1: f32 = (st__smoothstep_f32(0.24f, 0.05f, (u_ironVor1).x) * st__smoothstep_f32(0.52f, 0.88f, (u_ironVor1).z));
var u_ironBleed1: f32 = (st__smoothstep_f32(0.46f, 0.14f, (u_ironVor1).x) * st__smoothstep_f32(0.55f, 0.90f, (u_ironVor1).z));
var u_ironVor2: vec3f = u_voronoiEdge(((u_cylUV * 44.0f) + (0.15f * u_vnoise((u_cylUV * 12.0f)))));
var u_ironDot2: f32 = ((st__smoothstep_f32(0.22f, 0.05f, (u_ironVor2).x) * st__smoothstep_f32(0.58f, 0.92f, (u_ironVor2).z)) * u_microVis2);
var u_ironSpeck: f32 = u_sat((u_ironDot1 + (u_ironDot2 * 0.85f)));
var u_ironHalo: f32 = u_sat((u_ironBleed1 * 0.65f));
var u_crazeVor: vec3f = u_voronoiEdge(((u_cylUV * 14.5f) + (0.25f * u_fbm2((u_cylUV * 5.0f)))));
var u_crazeLine: f32 = ((((1.0f - st__smoothstep_f32(0.0f, 0.055f, (u_crazeVor).y)) * st__smoothstep_f32(0.010f, 0.032f, u_optDepth)) * u_glazeMask) * u_microVis1);
var u_ashFlow: f32 = u_fbm2(vec2f((((u_cylUV).x * 18.0f) + (0.4f * sin(((u_cylUV).y * 7.0f)))), ((u_cylUV).y * 4.2f)));
var u_bubVor: vec3f = u_voronoiEdge((u_cylUV * 56.0f));
var u_pinhole: f32 = (((st__smoothstep_f32(0.16f, 0.04f, (u_bubVor).x) * st__smoothstep_f32(0.84f, 0.98f, (u_bubVor).z)) * u_glazeMask) * u_microVis2);
var u_upRef: vec3f = select(vec3f(1.0f, 0.0f, 0.0f), vec3f(0.0f, 1.0f, 0.0f), (abs((u_n).y) < 0.95f));
var u_tang: vec3f = u_safeNorm(cross(u_upRef, u_n));
var u_bitang: vec3f = cross(u_n, u_tang);
var u_eps: f32 = max(0.0020f, (u_fw * 0.45f));
var u_uvT: vec2f = (u_cylUV + vec2f(0.0032f, 0.0f));
var u_uvB: vec2f = (u_cylUV + vec2f(0.0f, 0.0032f));
var u_h0: f32 = ((u_clayMask * ((((0.0042f * u_grogCoarse) + (0.0022f * u_grogFine)) + (0.0012f * u_turnLines)) - (0.0020f * u_ironDot1))) + (u_glazeMask * ((((-0.0016f) * u_crazeLine) - (0.0024f * u_pinhole)) + ((0.0008f * u_ashFlow) * u_microVis1))));
var u_ht: f32 = ((u_clayMask * (((0.0042f * (u_fbm2(((u_uvT * 34.0f) + vec2f(3.1f, 1.7f))) - 0.5f)) * u_microVis1) + ((0.0022f * (u_vnoise((u_uvT * 125.0f)) - 0.5f)) * u_microVis2))) + (u_glazeMask * ((((-0.0016f) * (1.0f - st__smoothstep_f32(0.0f, 0.055f, (u_voronoiEdge(((u_uvT * 14.5f) + (0.25f * u_fbm2((u_uvT * 5.0f)))))).y))) * st__smoothstep_f32(0.010f, 0.032f, u_optDepth)) * u_microVis1)));
var u_hb: f32 = ((u_clayMask * ((((0.0042f * (u_fbm2(((u_uvB * 34.0f) + vec2f(3.1f, 1.7f))) - 0.5f)) * u_microVis1) + ((0.0022f * (u_vnoise((u_uvB * 125.0f)) - 0.5f)) * u_microVis2)) + (((0.0012f * sin(((((u_p).y + 0.0032f) * 235.0f) + (3.0f * u_fbm2((u_uvB * 8.0f)))))) * 0.5f) * u_microVis2))) + (u_glazeMask * ((((-0.0016f) * (1.0f - st__smoothstep_f32(0.0f, 0.055f, (u_voronoiEdge(((u_uvB * 14.5f) + (0.25f * u_fbm2((u_uvB * 5.0f)))))).y))) * st__smoothstep_f32(0.010f, 0.032f, u_optDepth)) * u_microVis1)));
var u_bumpGain: f32 = mix(0.55f, 0.26f, u_glazeMask);
var u_nMicro: vec3f = u_safeNorm(((u_n - ((u_tang * ((u_ht - u_h0) / 0.0032f)) * u_bumpGain)) - ((u_bitang * ((u_hb - u_h0) / 0.0032f)) * u_bumpGain)));
var u_clayVar: f32 = u_fbm2(((u_cylUV * 3.8f) + vec2f(1.2f, (-2.4f))));
var u_rawClay: vec3f = mix(vec3f(0.45f, 0.33f, 0.24f), vec3f(0.57f, 0.43f, 0.31f), vec3f(u_clayVar));
u_rawClay = (u_rawClay * ((1.0f + (0.08f * u_grogCoarse)) + (0.06f * u_grogFine)));
var u_flameAngle: f32 = (0.5f + (0.5f * cos((u_theta - 1.78f))));
var u_flameNoise: f32 = u_fbm2(((u_cylUV * 2.6f) + vec2f((-1.4f), 2.2f)));
var u_kilnBlush: f32 = (st__smoothstep_f32(0.32f, 0.85f, ((u_flameAngle * 0.72f) + (u_flameNoise * 0.48f))) * st__smoothstep_f32(0.12f, 0.92f, (u_p).y));
u_kilnBlush = u_sat((u_kilnBlush + ((0.38f * exp((-u_sq((u_distFromGlaze / 0.085f))))) * u_clayMask)));
var u_blushCol: vec3f = vec3f(0.73f, 0.34f, 0.15f);
u_rawClay = mix(u_rawClay, u_blushCol, vec3f((u_kilnBlush * 0.58f)));
var u_toastedDark: f32 = st__smoothstep_f32(0.55f, 0.95f, (((1.0f - u_flameAngle) * 0.65f) + ((1.0f - st__smoothstep_f32(0.0f, 0.42f, (u_p).y)) * 0.45f)));
u_rawClay = mix(u_rawClay, vec3f(0.26f, 0.19f, 0.14f), vec3f((u_toastedDark * 0.42f)));
u_rawClay = mix(u_rawClay, vec3f(0.38f, 0.19f, 0.10f), vec3f((u_ironHalo * 0.45f)));
u_rawClay = mix(u_rawClay, vec3f(0.075f, 0.055f, 0.045f), vec3f((u_ironSpeck * 0.90f)));
var u_meniscusCol: vec3f = mix((u_rawClay * 0.52f), vec3f(0.36f, 0.21f, 0.09f), vec3f(0.55f));
u_rawClay = mix(u_rawClay, u_meniscusCol, vec3f((u_meniscusHalo * 0.78f)));
var u_clayUnderGlaze: vec3f = mix(u_rawClay, vec3f(0.54f, 0.34f, 0.16f), vec3f(0.45f));
var u_beerSigma: vec3f = vec3f(44.0f, 22.0f, 68.0f);
var u_beerTrans: vec3f = exp((((-u_beerSigma) * u_optDepth) * 1.35f));
var u_ashMineral: vec3f = mix(vec3f(0.32f, 0.27f, 0.11f), vec3f(0.14f, 0.19f, 0.085f), vec3f(st__smoothstep_f32(0.010f, 0.042f, u_optDepth)));
var u_milkyStreak: f32 = (st__smoothstep_f32(0.52f, 0.84f, u_ashFlow) * st__smoothstep_f32(0.008f, 0.034f, u_optDepth));
u_ashMineral = mix(u_ashMineral, vec3f(0.46f, 0.47f, 0.32f), vec3f((u_milkyStreak * 0.38f)));
var u_glazeCol: vec3f = ((u_clayUnderGlaze * u_beerTrans) + (u_ashMineral * (1.0f - (u_beerTrans * 0.75f))));
u_glazeCol = mix(u_glazeCol, (u_glazeCol * 0.52f), vec3f((u_crazeLine * 0.65f)));
var u_rCur: f32 = length((u_p).xz);
var u_rOutCur: f32 = u_jarOuterRadius(min(max((u_p).y, 0.0f), u_JAR_H), u_theta);
var u_insideMask: f32 = (st__smoothstep_f32((u_rOutCur - (u_WALL_THICK * 0.75f)), (u_rOutCur - (u_WALL_THICK * 1.05f)), u_rCur) * st__smoothstep_f32(1.30f, 1.02f, (u_p).y));
var u_albedo: vec3f = mix(u_rawClay, u_glazeCol, vec3f(u_glazeMask));
u_albedo = (u_albedo * mix(1.0f, 0.34f, u_insideMask));
var u_clayRough: f32 = mix(0.87f, 0.44f, (u_ironSpeck * 0.75f));
u_clayRough = mix(u_clayRough, 0.20f, (u_tightMeniscus * 0.85f));
var u_glazeRough: f32 = min(max(((0.062f + (0.035f * u_milkyStreak)) + (0.08f * u_crazeLine)), 0.045f), 0.22f);
var u_rough: f32 = mix(u_clayRough, u_glazeRough, u_glazeMask);
var u_coatWeight: f32 = mix((0.02f + (0.42f * u_tightMeniscus)), 0.95f, u_glazeMask);
var u_coatRough: f32 = mix(0.24f, 0.055f, u_glazeMask);
var u_keyDir: vec3f = u_getKeyDir(u_lightMode, u_p);
var u_fillDir: vec3f = u_safeNorm((vec3f(2.8f, 1.75f, (-0.75f)) - (u_p * 0.16f)));
var u_keyCol: vec3f;
var u_fillCol: vec3f;
if ((u_lightMode == 1i)) {
{
u_keyCol = vec3f(1.08f);
u_fillCol = vec3f(0.26f);
u_albedo = (vec3f(mix(0.44f, 0.28f, u_glazeMask)) * ((1.0f - ((0.24f * u_ironSpeck) * u_clayMask)) - (0.18f * u_crazeLine)));
u_rough = mix(0.76f, 0.10f, u_glazeMask);
u_coatWeight = mix(0.02f, 0.78f, u_glazeMask);
}
} else {
if ((u_lightMode == 2i)) {
{
u_keyCol = vec3f(2.05f, 1.86f, 1.60f);
u_fillCol = vec3f(0.26f, 0.32f, 0.42f);
}
} else {
if ((u_lightMode == 3i)) {
{
u_fillDir = u_safeNorm((vec3f((-2.1f), 1.85f, 2.2f) - (u_p * 0.16f)));
u_keyCol = vec3f(2.05f, 1.84f, 1.56f);
u_fillCol = vec3f(0.24f, 0.28f, 0.36f);
}
} else {
{
u_keyCol = vec3f(1.26f, 1.19f, 1.09f);
u_fillCol = vec3f(0.24f, 0.30f, 0.39f);
}
}
}
}
var u_sh: f32 = u_calcShadow((u_p + (u_n * 0.0045f)), u_keyDir);
var u_ao: f32 = u_calcAO(u_p, u_n);
var u_v: vec3f = (-u_rd);
var u_ndl: f32 = dot(u_nMicro, u_keyDir);
var u_ndlDiff: f32 = max(u_ndl, 0.0f);
var u_ndlFill: f32 = max(dot(u_nMicro, u_fillDir), 0.0f);
var u_amb: vec3f = select(mix(vec3f(0.052f, 0.048f, 0.054f), vec3f(0.14f, 0.15f, 0.17f), vec3f((0.5f + (0.5f * (u_nMicro).y)))), vec3f((0.10f + (0.08f * max((u_nMicro).y, 0.0f)))), (u_lightMode == 1i));
var u_diffuse: vec3f = (u_albedo * ((u_amb + ((u_keyCol * u_ndlDiff) * u_sh)) + ((u_fillCol * u_ndlFill) * 0.62f)));
var u_cosI: f32 = u_sat(dot(u_nMicro, u_v));
var u_glazeGlow: vec3f = vec3f(0.0f);
if (((u_glazeMask > 0.01f) & (u_lightMode != 1i))) {
{
var u_rimGraze: f32 = pow(max((1.0f - u_cosI), 1e-5f), 2.8f);
var u_beadEdge: f32 = st__smoothstep_f32(0.008f, 0.036f, u_optDepth);
var u_amberGlowCol: vec3f = mix(vec3f(0.76f, 0.44f, 0.12f), vec3f(0.38f, 0.46f, 0.14f), vec3f(u_beadEdge));
if ((u_lightMode == 3i)) {
{
var u_rimLight: f32 = (u_rimGraze * st__smoothstep_f32((-0.25f), 0.55f, (dot(u_n, u_keyDir) + 0.35f)));
u_glazeGlow = (((u_amberGlowCol * u_glazeMask) * ((0.42f * u_rimLight) * (0.45f + (0.55f * u_beadEdge)))) * u_keyCol);
}
} else {
{
var u_wrap: f32 = u_sat(((u_ndl + 0.38f) / 1.38f));
u_glazeGlow = (((u_amberGlowCol * u_glazeMask) * (((0.11f * u_wrap) * (0.25f + (0.75f * u_sh))) + (((0.18f * u_rimGraze) * u_beadEdge) * u_sh))) * u_keyCol);
}
}
}
}
var u_fresnel: f32 = (mix(0.025f, 0.048f, u_glazeMask) + ((1.0f - mix(0.025f, 0.048f, u_glazeMask)) * pow(max((1.0f - u_cosI), 1e-5f), 5.0f)));
var u_reflDir: vec3f = reflect(u_rd, u_nMicro);
var u_envBase: vec3f = u_studioSky(u_reflDir, u_p, u_rough, u_lightMode);
var u_envCoat: vec3f = u_studioSky(u_reflDir, u_p, u_coatRough, u_lightMode);
var u_specBase: f32 = (u_ggxSpec(u_nMicro, u_v, u_keyDir, u_rough) * u_sh);
var u_specFill: f32 = u_ggxSpec(u_nMicro, u_v, u_fillDir, u_rough);
var u_specCoat: f32 = (u_ggxSpec(u_nMicro, u_v, u_keyDir, u_coatRough) * u_sh);
var u_specCoatFill: f32 = u_ggxSpec(u_nMicro, u_v, u_fillDir, u_coatRough);
var u_baseSpecScale: f32 = mix(0.18f, 0.68f, u_glazeMask);
var u_spec: vec3f = ((u_fresnel * u_baseSpecScale) * (((u_envBase * (0.28f + (0.72f * u_sh))) + ((u_keyCol * u_specBase) * 0.72f)) + ((u_fillCol * u_specFill) * 0.42f)));
var u_coatFres: f32 = (0.045f + (0.955f * pow(max((1.0f - u_cosI), 1e-5f), 5.0f)));
u_spec = (u_spec + ((u_coatWeight * u_coatFres) * ((((u_envCoat * (0.38f + (0.62f * u_sh))) * 0.92f) + ((u_keyCol * u_specCoat) * 1.15f)) + ((u_fillCol * u_specCoatFill) * 0.55f))));
var u_col: vec3f = max(vec3f(0.0f), ((u_ao * (u_diffuse + u_glazeGlow)) + (mix(u_ao, 1.0f, (0.45f * u_glazeMask)) * u_spec)));
if ((u_lightMode == 1i)) {
{
u_col = vec3f(dot(u_col, vec3f(0.299f, 0.587f, 0.114f)));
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
u_eye = vec3f((0.28f + (u_orbit * 0.35f)), 0.68f, 1.82f);
u_at = vec3f(0.06f, 0.58f, 0.78f);
u_focal = 3.25f;
}
} else {
{
u_eye = vec3f((0.32f + u_orbit), 1.42f, 2.74f);
u_at = vec3f(0.0f, 0.66f, 0.04f);
u_focal = 2.65f;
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
var u_hitT: f32 = select(min(u_groundT, u_FAR), u_t, (u_t > 0.0f));
var u_pHit: vec3f = (u_eye + (u_rd * u_hitT));
var u_pxEst: f32 = (u_hitT * (2.0f / (u_focal * u_minRes)));
var u_fw: f32 = min(max(length(fwidth(u_pHit)), (u_pxEst * 0.65f)), (u_pxEst * 4.5f));
var u_keyDir: vec3f = u_getKeyDir(u_uLightMode, vec3f(0.0f, 0.6f, 0.0f));
if ((u_t < 0.0f)) {
{
if ((u_groundT >= u_FAR)) {
{
var u_sky: vec3f = (u_studioSky(u_rd, u_eye, 0.50f, u_uLightMode) * 0.34f);
var u_bg: vec3f = (u_benchColor(vec3f(0.0f, 0.0f, (-9.0f)), u_keyDir, u_uLightMode) * 0.66f);
return mix(u_bg, u_sky, vec3f(st__smoothstep_f32((-0.02f), 0.38f, (u_rd).y)));
}
}
return u_benchColor(u_pHit, u_keyDir, u_uLightMode);
}
}
var u_n: vec3f = u_calcNormal(u_pHit);
return u_shadeSpecimen(u_pHit, u_n, u_rd, u_fw);
}
fn u_main() {
var u_c0: vec3f = u_renderSample(vec2f((-0.24f), 0.18f));
var u_c1: vec3f = u_renderSample(vec2f(0.24f, (-0.18f)));
var u_lin: vec3f = (0.5f * (u_c0 + u_c1));
var u_mapped: vec3f = u_acesToneMap((u_lin * 0.96f));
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
