// Ported from ceramics/lib/01_crazed_celadon_crackle_glaze.glsl with glsl-to-wgsl (naga-backed)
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
fn st__rt_f32(x: f32) -> f32 { return x; }
fn st__rt_vec3f(x: vec3f) -> vec3f { return x; }
fn u_sq(st__a0: f32) -> f32 {
var u_x: f32 = st__a0;
return (u_x * u_x);
}
fn u_sat(st__a0: f32) -> f32 {
var u_x: f32 = st__a0;
return min(max(u_x, 0.0f), 1.0f);
}
fn u_sat_1(st__a0: vec3f) -> vec3f {
var u_x: vec3f = st__a0;
return min(max(u_x, vec3f(0.0f)), vec3f(1.0f));
}
fn u_rot2(st__a0: f32) -> mat2x2f {
var u_a: f32 = st__a0;
var u_c: f32 = cos(u_a);
var u_s: f32 = sin(u_a);
return mat2x2f(u_c, u_s, (-u_s), u_c);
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
var u_a: f32 = 0.5f;
var u_m: mat2x2f = mat2x2f(0.80f, 0.60f, (-0.60f), 0.80f);
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 4i))) { break; }
{
{
u_s = (u_s + (u_a * u_vnoise(u_p)));
u_p = (((u_m * u_p) * 2.03f) + vec2f(13.7f, 29.1f));
u_a = (u_a * 0.5f);
}
}
continuing {
u_i = (u_i + 1i);
}
}
}
return u_s;
}
fn u_smin(st__a0: f32, st__a1: f32, st__a2: f32) -> f32 {
var u_a: f32 = st__a0;
var u_b: f32 = st__a1;
var u_k: f32 = st__a2;
var u_h: f32 = (max((u_k - abs((u_a - u_b))), 0.0f) / max(u_k, 1e-5f));
return (min(u_a, u_b) - (((u_h * u_h) * u_k) * 0.25f));
}
fn u_smax(st__a0: f32, st__a1: f32, st__a2: f32) -> f32 {
var u_a: f32 = st__a0;
var u_b: f32 = st__a1;
var u_k: f32 = st__a2;
return (-u_smin((-u_a), (-u_b), u_k));
}
fn u_roundSpeck(st__a0: vec2f, st__a1: f32, st__a2: f32) -> f32 {
var u_p: vec2f = st__a0;
var u_density: f32 = st__a1;
var u_rad: f32 = st__a2;
var u_ip: vec2f = floor(u_p);
var u_fp: vec2f = (u_p - u_ip);
var u_h: f32 = u_hash12(u_ip);
var u_ctr: vec2f = (0.22f + (0.56f * u_hash22((u_ip + vec2f(17.3f, 9.1f)))));
var u_d: f32 = length((u_fp - u_ctr));
return (st__smoothstep_f32(u_rad, (u_rad * 0.25f), u_d) * st__smoothstep_f32((1.0f - u_density), ((1.0f - u_density) + 0.08f), u_h));
}
fn u_stateOpen() -> f32 {
var u_drift: f32 = select(0.0f, (0.015f * sin((u_iTime * 0.9f))), (u_iTime != 0.0f));
return u_sat((u_uOpen + u_drift));
}
fn u_voronoiCrack(st__a0: vec2f) -> vec3f {
var u_x: vec2f = st__a0;
var u_n: vec2f = floor(u_x);
var u_f: vec2f = (u_x - u_n);
var u_mr: vec2f = vec2f(0.0f);
var u_mg: vec2f = vec2f(0.0f);
var u_md: f32 = 8.0f;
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
var u_o: vec2f = u_hash22((u_n + u_g));
var u_r: vec2f = (((u_g + 0.14f) + (0.72f * u_o)) - u_f);
var u_d: f32 = dot(u_r, u_r);
if ((u_d < u_md)) {
{
u_md = u_d;
u_mr = u_r;
u_mg = u_g;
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
var u_edge: f32 = 8.0f;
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
var u_o: vec2f = u_hash22((u_n + u_g));
var u_r: vec2f = (((u_g + 0.14f) + (0.72f * u_o)) - u_f);
var u_dr: vec2f = (u_r - u_mr);
var u_dr2: f32 = dot(u_dr, u_dr);
if ((u_dr2 > 1e-5f)) {
{
var u_d: f32 = ((0.5f * (dot(u_r, u_r) - u_md)) * inverseSqrt(u_dr2));
u_edge = min(u_edge, u_d);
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
var u_cid: f32 = u_hash12((u_n + u_mg));
return vec3f(max(u_edge, 0.0f), u_cid, sqrt(max(u_md, 0.0f)));
}
fn u_crazeNetwork(st__a0: vec2f) -> vec4f {
var u_uv: vec2f = st__a0;
var u_warp: vec2f = (vec2f((u_vnoise(((u_uv * 2.1f) + vec2f(4.2f, 1.7f))) - 0.5f), (u_vnoise(((u_uv * 2.1f) + vec2f(9.6f, 6.3f))) - 0.5f)) * 0.13f);
var u_q: vec2f = (u_uv + u_warp);
var u_v1: vec3f = u_voronoiCrack((u_q * 3.25f));
var u_q2: vec2f = (((u_rot2(0.52f) * u_q) * 7.1f) + vec2f(((u_v1).y * 5.7f), ((u_v1).y * 3.1f)));
var u_w2: vec2f = (vec2f((u_vnoise(((u_q2 * 0.65f) + 2.3f)) - 0.5f), (u_vnoise(((u_q2 * 0.65f) + 7.9f)) - 0.5f)) * 0.16f);
var u_v2: vec3f = u_voronoiCrack((u_q2 + u_w2));
return vec4f((u_v1).x, (u_v2).x, (u_v1).y, (u_v2).y);
}
fn u_exteriorGlazeLine(st__a0: f32) -> f32 {
var u_ang: f32 = st__a0;
var u_w1: f32 = (0.016f * sin(((u_ang * 5.0f) + 0.7f)));
var u_w2: f32 = (0.010f * cos(((u_ang * 11.0f) - 1.3f)));
var u_w3: f32 = (0.007f * sin(((u_ang * 19.0f) + 2.4f)));
var u_drip: f32 = (((-0.022f) * pow(u_sat((0.5f + (0.5f * sin(((u_ang * 4.0f) - 0.9f))))), 6.0f)) - (0.015f * pow(u_sat((0.5f + (0.5f * sin(((u_ang * 7.0f) + 1.8f))))), 8.0f)));
return ((((0.155f + u_w1) + u_w2) + u_w3) + u_drip);
}
fn u_bowlOuterR(st__a0: f32) -> f32 {
var u_y: f32 = st__a0;
var u_t: f32 = u_sat(((u_y - 0.08f) / 0.50f));
return ((0.55f + (0.50f * pow(max(u_t, 1e-4f), 0.54f))) - ((0.02f * u_t) * u_t));
}
fn u_bowlWallThick(st__a0: f32) -> f32 {
var u_y: f32 = st__a0;
var u_t: f32 = u_sat(((u_y - 0.08f) / 0.50f));
return mix(0.095f, 0.068f, u_t);
}
fn u_bowlFloorY(st__a0: f32) -> f32 {
var u_r: f32 = st__a0;
return (0.155f + (0.065f * u_sq(u_sat((u_r / 0.62f)))));
}
fn u_cutawayPlane(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_cutN: vec2f = normalize(vec2f(0.56f, 0.83f));
return (dot((u_p).xz, u_cutN) - 0.38f);
}
fn u_glazeThicknessAt(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_r: f32 = length((u_p).xz);
var u_ang: f32 = atan2((u_p).z, ((u_p).x + 1e-7f));
var u_rIn: f32 = (u_bowlOuterR(min(max((u_p).y, 0.08f), 0.58f)) - u_bowlWallThick(min(max((u_p).y, 0.08f), 0.58f)));
var u_inWell: f32 = (st__smoothstep_f32(0.05f, (-0.02f), ((u_r - u_rIn) - 0.04f)) * st__smoothstep_f32(0.52f, 0.22f, (u_p).y));
var u_wellPool: f32 = (((0.028f * exp((-u_sq(((u_r - 0.36f) / 0.38f))))) + (0.016f * exp((-u_sq((u_r / 0.32f)))))) * (0.45f + (0.55f * u_inWell)));
var u_rimDist: f32 = length(vec2f((u_r - 0.995f), ((u_p).y - 0.565f)));
var u_rimThin: f32 = st__smoothstep_f32(0.015f, 0.14f, u_rimDist);
var u_ribTrough: f32 = (0.004f * (0.5f - (0.5f * sin(((u_r * 38.0f) + ((u_p).y * 48.0f))))));
var u_gLine: f32 = u_exteriorGlazeLine(u_ang);
var u_extWelt: f32 = ((0.016f * exp((-u_sq((((u_p).y - (u_gLine + 0.028f)) / 0.036f))))) * st__smoothstep_f32(0.55f, 0.78f, u_r));
return min(max(((((0.012f + u_wellPool) + u_ribTrough) + u_extWelt) * (0.38f + (0.62f * u_rimThin))), 0.009f), 0.056f);
}
fn u_celadonSurfaceUV(st__a0: vec3f) -> vec2f {
var u_p: vec3f = st__a0;
var u_r: f32 = length((u_p).xz);
var u_s: f32 = ((1.0f + (0.32f * st__smoothstep_f32(0.42f, 1.04f, u_r))) + (0.52f * max(0.0f, ((u_p).y - 0.15f))));
return ((u_p).xz * u_s);
}
fn u_mapScene(st__a0: vec3f) -> vec2f {
var u_p: vec3f = st__a0;
var u_r: f32 = length((u_p).xz);
var u_ang: f32 = atan2((u_p).z, ((u_p).x + 1e-7f));
var u_yClamped: f32 = min(max((u_p).y, 0.08f), 0.58f);
var u_rOut: f32 = u_bowlOuterR(u_yClamped);
var u_wallT: f32 = u_bowlWallThick(u_yClamped);
var u_rIn: f32 = (u_rOut - u_wallT);
var u_ribExt: f32 = (((0.0032f * sin((((u_p).y * 54.0f) + (0.5f * sin((u_ang * 2.0f)))))) * st__smoothstep_f32(0.15f, 0.25f, (u_p).y)) * st__smoothstep_f32(0.57f, 0.48f, (u_p).y));
var u_ribInt: f32 = (((0.0028f * sin(((u_r * 42.0f) + ((u_p).y * 28.0f)))) * st__smoothstep_f32(0.08f, 0.22f, u_r)) * st__smoothstep_f32(0.98f, 0.84f, u_r));
var u_gLine: f32 = u_exteriorGlazeLine(u_ang);
var u_glazeMaskExt: f32 = st__smoothstep_f32((u_gLine - 0.008f), (u_gLine + 0.014f), (u_p).y);
var u_weltBead: f32 = ((0.013f * exp((-u_sq((((u_p).y - (u_gLine + 0.022f)) / 0.024f))))) * st__smoothstep_f32(0.48f, 0.66f, u_r));
var u_glazeStep: f32 = ((0.008f * u_glazeMaskExt) + u_weltBead);
var u_dOuterWall: f32 = ((u_r - ((u_rOut + u_ribExt) + u_glazeStep)) * 0.78f);
var u_dTopRim: f32 = ((u_p).y - 0.58f);
var u_dBodyBot: f32 = (0.075f - (u_p).y);
var u_dHull: f32 = u_smax(u_dOuterWall, u_dTopRim, 0.030f);
u_dHull = u_smax(u_dHull, u_dBodyBot, 0.028f);
var u_yFloor: f32 = (u_bowlFloorY(u_r) + u_ribInt);
var u_dFromInnerWall: f32 = (((u_rIn - u_ribInt) - u_r) * 0.78f);
var u_dFromFloor: f32 = (((u_p).y - u_yFloor) * 0.86f);
var u_dCarveAir: f32 = u_smin(u_dFromInnerWall, u_dFromFloor, 0.14f);
var u_dBowl: f32 = u_smax(u_dHull, u_dCarveAir, 0.028f);
var u_dFootRad: f32 = (abs((u_r - 0.525f)) - 0.056f);
var u_dFootY: f32 = max(((-(u_p).y) + 0.002f), ((u_p).y - 0.115f));
var u_dFoot: f32 = u_smax(u_dFootRad, u_dFootY, 0.012f);
var u_dUnderBase: f32 = max((u_r - 0.50f), max((0.055f - (u_p).y), ((u_p).y - 0.125f)));
var u_dFootAll: f32 = u_smin(u_dFoot, u_dUnderBase, 0.014f);
var u_dVessel: f32 = u_smin(u_dBowl, u_dFootAll, 0.016f);
var u_dCut: f32 = u_cutawayPlane(u_p);
var u_dFinal: f32 = u_smax(u_dVessel, u_dCut, 0.008f);
var u_isCut: f32 = st__smoothstep_f32((-0.014f), (-0.001f), (u_dCut - u_dVessel));
var u_onFoot: bool = (((u_p).y < (u_gLine + 0.004f)) & (u_dCarveAir < (-0.035f)));
var u_nearSurf: f32 = st__smoothstep_f32(0.055f, 0.01f, abs(u_dFinal));
if ((((u_nearSurf > 0.001f) & (u_isCut < 0.5f)) & (!u_onFoot))) {
{
var u_cUV: vec2f = u_celadonSurfaceUV(u_p);
var u_cr: vec4f = u_crazeNetwork(u_cUV);
var u_primarySeam: f32 = (1.0f - st__smoothstep_f32(0.0f, 0.030f, (u_cr).x));
var u_plateDome: f32 = st__smoothstep_f32(0.0f, 0.16f, (u_cr).x);
u_dFinal = (u_dFinal + (((0.0024f * u_primarySeam) - (0.0007f * u_plateDome)) * u_nearSurf));
}
}
var u_matId: f32 = 1.0f;
if ((u_dCut > (u_dVessel - 0.007f))) {
{
u_matId = 3.0f;
}
} else {
if ((((u_p).y < u_gLine) & (u_dCarveAir < (-0.03f)))) {
{
u_matId = 2.0f;
}
}
}
return vec2f((u_dFinal * 0.72f), u_matId);
}
fn u_mapDist(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
return (u_mapScene(u_p)).x;
}
fn u_calcNormal(st__a0: vec3f, st__a1: f32) -> vec3f {
var u_p: vec3f = st__a0;
var u_t: f32 = st__a1;
var u_eps: f32 = max(0.00058f, (0.00028f * u_t));
var u_e: vec2f = ((vec2f(1.0f, (-1.0f)) * st__rt_f32(0.57735027f)) * u_eps);
return normalize((((((u_e).xyy * u_mapDist((u_p + (u_e).xyy))) + ((u_e).yyx * u_mapDist((u_p + (u_e).yyx)))) + ((u_e).yxy * u_mapDist((u_p + (u_e).yxy)))) + ((u_e).xxx * u_mapDist((u_p + (u_e).xxx)))));
}
fn u_trace(st__a0: vec3f, st__a1: vec3f, st__a2: f32) -> vec2f {
var u_ro: vec3f = st__a0;
var u_rd: vec3f = st__a1;
var u_maxT: f32 = st__a2;
var u_t: f32 = 0.01f;
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 160i))) { break; }
{
{
var u_p: vec3f = (u_ro + (u_rd * u_t));
var u_h: vec2f = u_mapScene(u_p);
var u_hitEps: f32 = max(0.00038f, (0.00024f * u_t));
if (((u_h).x < u_hitEps)) {
{
return vec2f(u_t, (u_h).y);
}
}
u_t = (u_t + max(0.00038f, (u_h).x));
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
return vec2f(u_maxT, (-1.0f));
}
fn u_softShadow(st__a0: vec3f, st__a1: vec3f, st__a2: f32) -> f32 {
var u_p: vec3f = st__a0;
var u_l: vec3f = st__a1;
var u_maxT: f32 = st__a2;
var u_t: f32 = 0.014f;
var u_res: f32 = 1.0f;
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 36i))) { break; }
{
{
var u_h: f32 = u_mapDist((u_p + (u_l * u_t)));
u_res = min(u_res, min(max(((6.0f * u_h) / max(u_t, 1e-4f)), 0.04f), 1.0f));
if ((u_res < 0.045f)) {
break;
}
u_t = (u_t + min(max((u_h * 0.85f), 0.009f), 0.18f));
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
return u_res;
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
var u_h: f32 = (0.020f * f32((u_i * u_i)));
var u_d: f32 = u_mapDist((u_p + (u_n * u_h)));
u_ao = (u_ao - ((max(0.0f, (u_h - u_d)) / max(u_h, 1e-4f)) * (0.24f / f32(u_i))));
}
}
continuing {
u_i = (u_i + 1i);
}
}
}
return min(max(u_ao, 0.14f), 1.0f);
}
fn u_groundContactShadow(st__a0: vec3f, st__a1: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_keyDir: vec3f = st__a1;
var u_r: f32 = length((u_p).xz);
var u_dCut: f32 = u_cutawayPlane(u_p);
var u_footD: f32 = max((u_r - 0.59f), u_dCut);
var u_contact: f32 = st__smoothstep_f32((-0.03f), 0.08f, u_footD);
var u_shift: vec2f = ((-(u_keyDir).xz) * 0.22f);
var u_ps: vec3f = vec3f(((u_p).x - (u_shift).x), 0.0f, ((u_p).z - (u_shift).y));
var u_bowlD: f32 = max((length((u_ps).xz) - 1.04f), u_cutawayPlane(u_ps));
var u_canopy: f32 = st__smoothstep_f32((-0.14f), 0.42f, u_bowlD);
return ((0.18f + (0.82f * u_contact)) * (0.48f + (0.52f * u_canopy)));
}
fn u_studioSky(st__a0: vec3f, st__a1: vec3f, st__a2: f32) -> vec3f {
var u_d: vec3f = st__a0;
var u_p: vec3f = st__a1;
var u_rough: f32 = st__a2;
var u_neutral: f32 = select(0.0f, 1.0f, (u_uLightMode == 1i));
var u_baseLow: vec3f = mix(vec3f(0.022f, 0.026f, 0.032f), vec3f(0.032f), vec3f(u_neutral));
var u_baseHigh: vec3f = mix(vec3f(0.16f, 0.19f, 0.22f), vec3f(0.20f), vec3f(u_neutral));
var u_c: vec3f = mix(u_baseLow, u_baseHigh, vec3f(st__smoothstep_f32((-0.20f), 0.85f, (u_d).y)));
var u_a: vec3f = normalize((u_d + vec3f((0.06f * (u_p).x), (0.02f * (u_p).y), (0.06f * (u_p).z))));
var u_uv: vec2f = ((u_a).xz / max(0.15f, (u_a).y));
var u_blur: f32 = (0.032f + (u_rough * 0.85f));
var u_above: f32 = st__smoothstep_f32(0.03f, 0.22f, (u_a).y);
var u_keyPanel: f32 = (1.0f - st__smoothstep_f32((-u_blur), u_blur, max((abs(((u_uv).x + 0.54f)) - 0.46f), (abs(((u_uv).y + 0.22f)) - 0.64f))));
var u_rimStrip: f32 = (1.0f - st__smoothstep_f32((-u_blur), u_blur, max((abs(((u_uv).x - 1.24f)) - 0.15f), (abs(((u_uv).y - 0.22f)) - 1.44f))));
var u_negFlag1: f32 = (1.0f - st__smoothstep_f32((-u_blur), u_blur, max((abs(((u_uv).y - 1.28f)) - 0.30f), (abs((u_uv).x) - 1.75f))));
var u_negFlag2: f32 = (1.0f - st__smoothstep_f32((-u_blur), u_blur, max((abs(((u_uv).x - 0.38f)) - 0.24f), (abs(((u_uv).y + 0.08f)) - 1.15f))));
var u_az: f32 = atan2((u_a).z, ((u_a).x + 1e-7f));
var u_sideWin: f32 = ((exp((-u_sq(((u_az + 0.96f) / (0.08f + (u_rough * 0.48f)))))) * st__smoothstep_f32((-0.55f), (-0.10f), (u_a).y)) * (1.0f - st__smoothstep_f32(0.45f, 0.80f, (u_a).y)));
var u_keyCol: vec3f = mix(vec3f(2.25f, 2.14f, 1.98f), vec3f(1.95f), vec3f(u_neutral));
var u_rimCol: vec3f = mix(vec3f(1.38f, 1.62f, 1.98f), vec3f(1.52f), vec3f(u_neutral));
var u_winCol: vec3f = mix(vec3f(1.20f, 1.28f, 1.38f), vec3f(1.22f), vec3f(u_neutral));
if ((u_uLightMode == 2i)) {
{
u_keyPanel = (u_keyPanel * 0.20f);
u_sideWin = (u_sideWin * 2.6f);
}
} else {
if ((u_uLightMode == 3i)) {
{
u_keyPanel = (u_keyPanel * 0.15f);
u_rimStrip = (u_rimStrip * 2.3f);
u_c = (u_c * 0.42f);
}
}
}
u_c = (u_c + ((u_winCol * u_sideWin) * 0.68f));
var u_flagAtten: f32 = ((1.0f - ((0.86f * u_negFlag1) * u_above)) * (1.0f - ((0.72f * u_negFlag2) * u_above)));
return ((u_c * u_flagAtten) + (u_above * ((u_keyCol * u_keyPanel) + (u_rimCol * u_rimStrip))));
}
fn u_ggxSpec(st__a0: vec3f, st__a1: vec3f, st__a2: vec3f, st__a3: f32) -> f32 {
var u_n: vec3f = st__a0;
var u_v: vec3f = st__a1;
var u_l: vec3f = st__a2;
var u_rough: f32 = st__a3;
var u_h: vec3f = normalize((u_v + u_l));
var u_ndl: f32 = max(dot(u_n, u_l), 0.0f);
var u_ndv: f32 = max(dot(u_n, u_v), 0.01f);
var u_ndh: f32 = max(dot(u_n, u_h), 0.0f);
var u_a2: f32 = max(0.0018f, pow(max(u_rough, 0.032f), 4.0f));
var u_denom: f32 = (u_PI * u_sq((((u_ndh * u_ndh) * (u_a2 - 1.0f)) + 1.0f)));
return min(7.0f, (((u_a2 / max(u_denom, 1e-5f)) * u_ndl) / max(((4.0f * (u_ndl + 0.12f)) * (u_ndv + 0.12f)), 1e-4f)));
}
fn u_getLightRig(st__a0: vec3f, u_keyDir: ptr<function, vec3f>, u_keyCol: ptr<function, vec3f>, u_fillDir: ptr<function, vec3f>, u_fillCol: ptr<function, vec3f>, u_rimDir: ptr<function, vec3f>, u_rimCol: ptr<function, vec3f>) {
var u_p: vec3f = st__a0;
if ((u_uLightMode == 1i)) {
{
(*u_keyDir) = normalize((vec3f((-2.4f), 3.6f, 2.0f) - (u_p * 0.2f)));
(*u_keyCol) = vec3f(1.25f);
(*u_fillDir) = normalize(vec3f(2.8f, 1.7f, 0.8f));
(*u_fillCol) = vec3f(0.32f);
(*u_rimDir) = normalize(vec3f(0.6f, 1.9f, (-2.9f)));
(*u_rimCol) = vec3f(0.45f);
}
} else {
if ((u_uLightMode == 2i)) {
{
(*u_keyDir) = normalize(vec3f((-3.8f), 0.85f, 0.65f));
(*u_keyCol) = vec3f(1.65f, 1.52f, 1.35f);
(*u_fillDir) = normalize(vec3f(2.4f, 1.1f, 1.4f));
(*u_fillCol) = vec3f(0.14f, 0.17f, 0.22f);
(*u_rimDir) = normalize(vec3f(1.2f, 0.9f, (-2.8f)));
(*u_rimCol) = vec3f(0.32f, 0.38f, 0.46f);
}
} else {
if ((u_uLightMode == 3i)) {
{
(*u_keyDir) = normalize(vec3f((-1.0f), 1.35f, (-3.4f)));
(*u_keyCol) = vec3f(1.90f, 1.72f, 1.48f);
(*u_fillDir) = normalize(vec3f((-1.8f), 2.2f, 2.4f));
(*u_fillCol) = vec3f(0.15f, 0.18f, 0.22f);
(*u_rimDir) = normalize(vec3f(2.4f, 1.2f, (-2.5f)));
(*u_rimCol) = vec3f(1.15f, 1.30f, 1.48f);
}
} else {
{
(*u_keyDir) = normalize((vec3f((-2.3f), 3.4f, 2.1f) - (u_p * 0.2f)));
(*u_keyCol) = vec3f(1.30f, 1.22f, 1.10f);
(*u_fillDir) = normalize(vec3f(2.8f, 1.7f, 0.7f));
(*u_fillCol) = vec3f(0.26f, 0.34f, 0.42f);
(*u_rimDir) = normalize(vec3f(0.7f, 1.8f, (-3.0f)));
(*u_rimCol) = vec3f(0.52f, 0.62f, 0.70f);
}
}
}
}
}
fn u_shadeStoneware(st__a0: vec3f, st__a1: vec3f, st__a2: vec3f, st__a3: vec3f, st__a4: vec3f, st__a5: vec3f, st__a6: vec3f, st__a7: vec3f, st__a8: vec3f, st__a9: f32, st__a10: f32, st__a11: f32, st__a12: bool) -> vec3f {
var u_p: vec3f = st__a0;
var u_n: vec3f = st__a1;
var u_v: vec3f = st__a2;
var u_keyDir: vec3f = st__a3;
var u_keyCol: vec3f = st__a4;
var u_fillDir: vec3f = st__a5;
var u_fillCol: vec3f = st__a6;
var u_rimDir: vec3f = st__a7;
var u_rimCol: vec3f = st__a8;
var u_sh: f32 = st__a9;
var u_ao: f32 = st__a10;
var u_gLine: f32 = st__a11;
var u_isCutCore: bool = st__a12;
var u_grogUV: vec2f = (vec2f((atan2((u_p).z, ((u_p).x + 1e-7f)) * 7.5f), ((u_p).y * 15.0f)) + ((u_p).xz * 11.0f));
var u_fwGrog: f32 = min((fwidth((u_grogUV).x) + fwidth((u_grogUV).y)), 4.0f);
var u_grogFilter: f32 = (1.0f - st__smoothstep_f32(0.35f, 1.6f, u_fwGrog));
var u_clayGrain: f32 = u_fbm2((((u_p).xz * 18.0f) + ((u_p).y * 22.0f)));
var u_grogSpeck: f32 = (u_roundSpeck((u_grogUV * 12.0f), 0.26f, 0.26f) * u_grogFilter);
var u_darkIron: f32 = (u_roundSpeck(((u_grogUV * 8.5f) + vec2f(17.3f, 5.1f)), 0.18f, 0.22f) * u_grogFilter);
var u_clay: vec3f = select(mix(vec3f(0.38f, 0.32f, 0.27f), vec3f(0.48f, 0.41f, 0.34f), vec3f(u_clayGrain)), mix(vec3f(0.46f, 0.43f, 0.38f), vec3f(0.56f, 0.52f, 0.46f), vec3f(u_clayGrain)), u_isCutCore);
if ((!u_isCutCore)) {
{
var u_flashBand: f32 = exp((-u_sq((((u_p).y - (u_gLine - 0.016f)) / 0.032f))));
u_clay = mix(u_clay, vec3f(0.54f, 0.27f, 0.14f), vec3f((0.68f * u_flashBand)));
}
}
u_clay = mix(u_clay, vec3f(0.68f, 0.64f, 0.58f), vec3f((0.32f * u_grogSpeck)));
u_clay = mix(u_clay, vec3f(0.14f, 0.10f, 0.08f), vec3f((0.52f * u_darkIron)));
var u_t1: vec3f = normalize(cross(u_n, vec3f(0.0f, 1.0f, 0.01f)));
var u_t2: vec3f = cross(u_n, u_t1);
var u_gn1: f32 = ((u_vnoise((u_grogUV * 11.0f)) - 0.5f) * u_grogFilter);
var u_gn2: f32 = ((u_vnoise(((u_grogUV * 11.0f) + 5.4f)) - 0.5f) * u_grogFilter);
u_n = normalize((u_n + (0.09f * ((u_gn1 * u_t1) + (u_gn2 * u_t2)))));
if ((u_uLightMode == 1i)) {
{
u_clay = (vec3f(select(0.38f, 0.48f, u_isCutCore)) * (0.92f + (0.14f * u_clayGrain)));
}
}
var u_ndl: f32 = max(dot(u_n, u_keyDir), 0.0f);
var u_ndf: f32 = max(((dot(u_n, u_fillDir) * 0.5f) + 0.5f), 0.0f);
var u_ndr: f32 = max(dot(u_n, u_rimDir), 0.0f);
var u_hemi: vec3f = mix(vec3f(0.045f, 0.042f, 0.040f), vec3f(0.14f, 0.145f, 0.155f), vec3f((0.5f + (0.5f * (u_n).y))));
if ((u_uLightMode == 3i)) {
u_hemi = (u_hemi * 0.45f);
}
var u_diff: vec3f = (u_clay * (((((u_keyCol * u_ndl) * u_sh) + ((u_fillCol * u_ndf) * 0.52f)) + ((u_rimCol * u_ndr) * 0.30f)) + u_hemi));
var u_cosI: f32 = u_sat(dot(u_n, u_v));
var u_F: f32 = (0.03f + (0.97f * pow(max((1.0f - u_cosI), 1e-5f), 5.0f)));
var u_spec: f32 = (u_ggxSpec(u_n, u_v, u_keyDir, 0.68f) * u_sh);
var u_env: vec3f = (u_studioSky(reflect((-u_v), u_n), u_p, 0.72f) * 0.24f);
return max(vec3f(0.0f), ((u_ao * u_diff) + (u_F * (u_env + ((u_keyCol * u_spec) * 0.35f)))));
}
fn u_shadeCeladon(st__a0: vec3f, st__a1: vec3f, st__a2: vec3f, st__a3: f32, st__a4: f32) -> vec3f {
var u_p: vec3f = st__a0;
var u_n: vec3f = st__a1;
var u_rd: vec3f = st__a2;
var u_t: f32 = st__a3;
var u_matId: f32 = st__a4;
var u_v: vec3f = (-u_rd);
var u_keyDir: vec3f;
var u_keyCol: vec3f;
var u_fillDir: vec3f;
var u_fillCol: vec3f;
var u_rimDir: vec3f;
var u_rimCol: vec3f;
var st__t0: vec3f = u_keyDir;
var st__t1: vec3f = u_keyCol;
var st__t2: vec3f = u_fillDir;
var st__t3: vec3f = u_fillCol;
var st__t4: vec3f = u_rimDir;
var st__t5: vec3f = u_rimCol;
u_getLightRig(u_p, &st__t0, &st__t1, &st__t2, &st__t3, &st__t4, &st__t5);
u_keyDir = st__t0;
u_keyCol = st__t1;
u_fillDir = st__t2;
u_fillCol = st__t3;
u_rimDir = st__t4;
u_rimCol = st__t5;
var u_sh: f32 = u_softShadow((u_p + (u_n * 0.003f)), u_keyDir, 2.8f);
var u_ao: f32 = u_calcAO(u_p, u_n);
var u_open: f32 = u_stateOpen();
var u_ang: f32 = atan2((u_p).z, ((u_p).x + 1e-7f));
var u_gLine: f32 = u_exteriorGlazeLine(u_ang);
if (((u_matId > 1.5f) & (u_matId < 2.5f))) {
{
return u_shadeStoneware(u_p, u_n, u_v, u_keyDir, u_keyCol, u_fillDir, u_fillCol, u_rimDir, u_rimCol, u_sh, u_ao, u_gLine, false);
}
}
if ((u_matId > 2.5f)) {
{
var u_r: f32 = length((u_p).xz);
var u_yClamped: f32 = min(max((u_p).y, 0.08f), 0.58f);
var u_rOut: f32 = u_bowlOuterR(u_yClamped);
var u_wallT: f32 = u_bowlWallThick(u_yClamped);
var u_rIn: f32 = (u_rOut - u_wallT);
var u_yFloor: f32 = u_bowlFloorY(u_r);
var u_dFromIntWall: f32 = max(0.0f, (u_r - u_rIn));
var u_dFromFloor: f32 = max(0.0f, (u_yFloor - (u_p).y));
var u_dFromInterior: f32 = select(min(u_dFromIntWall, u_dFromFloor), max(u_dFromIntWall, u_dFromFloor), ((u_r < (u_rIn + 0.14f)) & ((u_p).y < (u_yFloor + 0.14f))));
var u_dIntSurf: f32 = max(0.0f, (-u_smin(((u_rIn - u_r) * 0.78f), (((u_p).y - u_yFloor) * 0.86f), 0.14f)));
var u_dExtSurf: f32 = select(1.0f, max(0.0f, ((u_rOut + 0.010f) - u_r)), ((u_p).y > u_gLine));
var u_dRimSurf: f32 = max(0.0f, (0.58f - (u_p).y));
var u_dToGlazeSurf: f32 = min(min(u_dIntSurf, u_dExtSurf), u_dRimSurf);
var u_skinThick: f32 = mix(0.022f, 0.014f, st__smoothstep_f32(0.42f, 0.57f, (u_p).y));
var u_glazeBand: f32 = (1.0f - st__smoothstep_f32((u_skinThick - 0.003f), (u_skinThick + 0.002f), u_dToGlazeSurf));
var u_interfaceLine: f32 = exp((-u_sq(((u_dToGlazeSurf - u_skinThick) / 0.0035f))));
var u_clayCol: vec3f = u_shadeStoneware(u_p, u_n, u_v, u_keyDir, u_keyCol, u_fillDir, u_fillCol, u_rimDir, u_rimCol, u_sh, u_ao, u_gLine, true);
if ((u_glazeBand < 0.01f)) {
{
return (u_clayCol * (1.0f - (0.38f * u_interfaceLine)));
}
}
var u_jadeSection: vec3f = select(vec3f(0.14f, 0.34f, 0.25f), vec3f(0.36f), (u_uLightMode == 1i));
var u_ndl: f32 = max(dot(u_n, u_keyDir), 0.0f);
var u_cosI: f32 = u_sat(dot(u_n, u_v));
var u_F: f32 = (0.045f + (0.955f * pow(max((1.0f - u_cosI), 1e-5f), 5.0f)));
var u_env: vec3f = u_studioSky(reflect(u_rd, u_n), u_p, 0.10f);
var u_spec: f32 = (u_ggxSpec(u_n, u_v, u_keyDir, 0.10f) * u_sh);
var u_glazeCol: vec3f = (((u_ao * u_jadeSection) * (((((u_keyCol * u_ndl) * u_sh) * 0.90f) + (u_fillCol * 0.45f)) + vec3f(0.07f, 0.10f, 0.09f))) + (u_F * ((u_env * 0.85f) + (u_keyCol * u_spec))));
return mix((u_clayCol * (1.0f - (0.38f * u_interfaceLine))), max(u_glazeCol, vec3f(0.0f)), vec3f(u_glazeBand));
}
}
var u_glazeThick: f32 = u_glazeThicknessAt(u_p);
var u_baseUV: vec2f = u_celadonSurfaceUV(u_p);
var u_refrDir: vec3f = refract(u_rd, u_n, (1.0f / 1.52f));
if ((dot(u_refrDir, u_refrDir) < 1e-4f)) {
u_refrDir = u_rd;
}
var u_refrTan: vec3f = (u_refrDir - (u_n * dot(u_refrDir, u_n)));
var u_cosT: f32 = max(abs(dot(u_refrDir, u_n)), 0.26f);
var u_uvFW: f32 = min(max(length(fwidth(u_baseUV)), 0.0004f), 0.06f);
var u_crackStainAccum: f32 = 0.0f;
var u_crackTintAccum: vec3f = vec3f(0.0f);
var u_bubbleAccum: f32 = 0.0f;
var u_surfacePrimary: f32 = 0.0f;
var u_surfaceSecondary: f32 = 0.0f;
var u_cellShade: f32 = 0.5f;
var u_stainStrength: f32 = mix(0.76f, 1.0f, u_open);
var u_secDensityMask: f32 = mix(0.48f, 0.98f, u_open);
{
var u_s: i32 = 0i;
loop {
if (!((u_s < 5i))) { break; }
{
{
var u_frac: f32 = ((f32(u_s) + 0.12f) / 5.0f);
var u_depth: f32 = ((u_frac * u_glazeThick) * 1.55f);
var u_slicePos: vec3f = (u_p + (u_refrTan * (u_depth / u_cosT)));
var u_sliceUV: vec2f = u_celadonSurfaceUV(u_slicePos);
var u_cr: vec4f = u_crazeNetwork(u_sliceUV);
if ((u_s == 0i)) {
u_cellShade = (u_cr).z;
}
var u_w1: f32 = max((0.012f + (0.009f * u_open)), (u_uvFW * 2.8f));
var u_c1: f32 = (1.0f - st__smoothstep_f32(0.0f, u_w1, (u_cr).x));
var u_halo1: f32 = ((1.0f - st__smoothstep_f32(0.0f, (u_w1 * 3.8f), (u_cr).x)) * mix(0.22f, 0.50f, u_open));
var u_secActive: f32 = st__smoothstep_f32((1.0f - u_secDensityMask), ((1.0f - u_secDensityMask) + 0.22f), (u_cr).w);
var u_w2: f32 = max((0.011f + (0.006f * u_open)), (u_uvFW * 5.0f));
var u_c2: f32 = ((1.0f - st__smoothstep_f32(0.0f, u_w2, (u_cr).y)) * u_secActive);
if ((u_s == 0i)) {
{
u_surfacePrimary = u_c1;
u_surfaceSecondary = u_c2;
}
}
var u_depthWeight: f32 = (exp(((-u_frac) * 1.25f)) * 0.48f);
var u_col1: vec3f = mix(vec3f(0.09f, 0.075f, 0.062f), vec3f(0.035f, 0.025f, 0.020f), vec3f(u_open));
var u_col2: vec3f = mix(vec3f(0.32f, 0.23f, 0.13f), vec3f(0.12f, 0.075f, 0.042f), vec3f(u_open));
var u_sliceAlpha: f32 = u_sat((((u_c1 * 0.95f) + (u_halo1 * 0.38f)) + (u_c2 * 0.70f)));
var u_sliceCol: vec3f = (((u_col1 * (u_c1 + (u_halo1 * 0.38f))) + ((u_col2 * u_c2) * 0.76f)) / max(((u_c1 + (u_halo1 * 0.38f)) + (u_c2 * 0.76f)), 1e-4f));
var u_contrib: f32 = ((((1.0f - u_crackStainAccum) * u_sliceAlpha) * u_depthWeight) * u_stainStrength);
u_crackTintAccum = (u_crackTintAccum + (u_sliceCol * u_contrib));
u_crackStainAccum = u_sat((u_crackStainAccum + u_contrib));
if (((u_s >= 1i) & (u_s <= 3i))) {
{
var u_bUV: vec2f = ((u_sliceUV * 26.0f) + vec2f((f32(u_s) * 19.3f), (f32(u_s) * 7.1f)));
var u_bFilter: f32 = (1.0f - st__smoothstep_f32(0.008f, 0.028f, u_uvFW));
var u_bDot: f32 = (u_roundSpeck(u_bUV, 0.14f, 0.18f) * u_bFilter);
u_bubbleAccum = (u_bubbleAccum + ((u_bDot * 0.18f) * exp(((-u_frac) * 1.1f))));
}
}
}
}
continuing {
u_s = (u_s + 1i);
}
}
}
var u_mUV: vec2f = ((u_rot2((-0.42f)) * u_baseUV) * 15.5f);
var u_fwMicro: f32 = min(length(fwidth(u_mUV)), 4.0f);
var u_microRes: f32 = (1.0f - st__smoothstep_f32(0.45f, 1.8f, u_fwMicro));
var u_vMicro: vec3f = u_voronoiCrack(u_mUV);
var u_microCrack: f32 = (((1.0f - st__smoothstep_f32(0.0f, 0.035f, (u_vMicro).x)) * u_microRes) * mix(0.18f, 0.62f, u_open));
var u_nGlaze: vec3f = u_n;
if (((u_surfacePrimary > 0.01f) | (u_surfaceSecondary > 0.01f))) {
{
var u_t1: vec3f = normalize(cross(u_n, (vec3f(0.0f, 0.0f, 1.0f) + st__rt_vec3f(vec3f(0.01f, 0.0f, 0.0f)))));
var u_t2: vec3f = cross(u_n, u_t1);
var u_eN: f32 = 0.0025f;
var u_crX: vec4f = u_crazeNetwork((u_baseUV + vec2f(u_eN, 0.0f)));
var u_crY: vec4f = u_crazeNetwork((u_baseUV + vec2f(0.0f, u_eN)));
var u_cr0: vec4f = u_crazeNetwork(u_baseUV);
var u_gx: f32 = (((u_crX).x - (u_cr0).x) / u_eN);
var u_gy: f32 = (((u_crY).x - (u_cr0).x) / u_eN);
u_nGlaze = normalize((u_n - (((0.052f * u_surfacePrimary) + (0.022f * u_surfaceSecondary)) * ((u_gx * u_t1) + (u_gy * u_t2)))));
}
}
var u_bodyPos: vec3f = (u_p + (u_refrTan * (u_glazeThick / u_cosT)));
var u_clayVar: f32 = u_fbm2((((u_bodyPos).xz * 7.5f) + ((u_bodyPos).y * 9.0f)));
var u_clayUnder: vec3f = mix(vec3f(0.36f, 0.35f, 0.31f), vec3f(0.46f, 0.44f, 0.39f), vec3f(u_clayVar));
var u_speckFilter: f32 = (1.0f - st__smoothstep_f32(0.012f, 0.040f, u_uvFW));
var u_ironSpeck: f32 = (u_roundSpeck((((u_bodyPos).xz * 28.0f) + vec2f(3.7f, 11.2f)), 0.11f, 0.20f) * u_speckFilter);
u_clayUnder = mix(u_clayUnder, vec3f(0.13f, 0.10f, 0.08f), vec3f((0.55f * u_ironSpeck)));
var u_lightCosT: f32 = max(dot(u_n, u_keyDir), 0.28f);
var u_opticalPath: f32 = ((u_glazeThick * ((1.0f / u_cosT) + (1.0f / u_lightCosT))) * 16.5f);
var u_sigmaCeladon: vec3f = vec3f(2.35f, 0.72f, 1.12f);
var u_transmittance: vec3f = exp(((-u_sigmaCeladon) * u_opticalPath));
var u_jadeScatterCol: vec3f = (vec3f(0.14f, 0.33f, 0.25f) * (0.92f + (0.14f * u_cellShade)));
var u_glazeBody: vec3f = ((u_clayUnder * u_transmittance) + ((u_jadeScatterCol * (vec3f(1.0f) - u_transmittance)) * 0.88f));
u_glazeBody = (u_glazeBody + (vec3f(0.16f, 0.26f, 0.22f) * u_sat(u_bubbleAccum)));
var u_crackFinalCol: vec3f = (u_crackTintAccum / max(u_crackStainAccum, 1e-4f));
u_glazeBody = mix(u_glazeBody, u_crackFinalCol, vec3f(u_sat((u_crackStainAccum * 1.22f))));
u_glazeBody = mix(u_glazeBody, vec3f(0.12f, 0.085f, 0.055f), vec3f((u_microCrack * 0.50f)));
var u_dripEdge: f32 = (exp((-u_sq((((u_p).y - (u_gLine + 0.010f)) / 0.024f)))) * st__smoothstep_f32(0.50f, 0.72f, length((u_p).xz)));
u_glazeBody = mix(u_glazeBody, vec3f(0.34f, 0.29f, 0.19f), vec3f((0.38f * u_dripEdge)));
if ((u_uLightMode == 1i)) {
{
u_glazeBody = ((vec3f(0.42f) * (1.0f - (0.32f * u_crackStainAccum))) * (1.0f - (0.14f * u_microCrack)));
}
}
var u_ndl: f32 = max(dot(u_n, u_keyDir), 0.0f);
var u_ndlWrap: f32 = u_sat(((dot(u_n, u_keyDir) + 0.24f) / 1.24f));
var u_ndf: f32 = max(((dot(u_n, u_fillDir) * 0.5f) + 0.5f), 0.0f);
var u_ndr: f32 = max(dot(u_n, u_rimDir), 0.0f);
var u_hemi: vec3f = mix(vec3f(0.038f, 0.050f, 0.045f), vec3f(0.14f, 0.17f, 0.16f), vec3f((0.5f + (0.5f * (u_n).y))));
if ((u_uLightMode == 1i)) {
u_hemi = mix(vec3f(0.05f), vec3f(0.16f), vec3f((0.5f + (0.5f * (u_n).y))));
}
if ((u_uLightMode == 3i)) {
u_hemi = (u_hemi * 0.42f);
}
var u_thinRim: f32 = (1.0f - st__smoothstep_f32(0.009f, 0.024f, u_glazeThick));
var u_backDot: f32 = pow(max(u_sat(dot(u_v, ((-u_keyDir) + (u_n * 0.35f)))), 1e-5f), 2.8f);
var u_rimGlow: vec3f = ((((select(vec3f(0.42f, 0.78f, 0.62f), vec3f(0.36f), (u_uLightMode == 1i)) * u_keyCol) * u_backDot) * u_thinRim) * select(0.25f, 1.45f, (u_uLightMode == 3i)));
var u_diffuse: vec3f = ((u_glazeBody * ((((((u_keyCol * mix(u_ndl, u_ndlWrap, 0.35f)) * u_sh) * 0.88f) + ((u_fillCol * u_ndf) * 0.48f)) + ((u_rimCol * u_ndr) * 0.34f)) + u_hemi)) + u_rimGlow);
var u_cosI: f32 = u_sat(dot(u_nGlaze, u_v));
var u_fresnel: f32 = (0.044f + (0.956f * pow(max((1.0f - u_cosI), 1e-5f), 5.0f)));
var u_roughCoat: f32 = ((0.040f + (0.14f * u_surfacePrimary)) + (0.06f * u_surfaceSecondary));
var u_roughSoft: f32 = 0.22f;
var u_refl: vec3f = reflect(u_rd, u_nGlaze);
var u_envSharp: vec3f = u_studioSky(u_refl, u_p, u_roughCoat);
var u_envSoft: vec3f = u_studioSky(u_refl, u_p, u_roughSoft);
var u_specKey: f32 = (u_ggxSpec(u_nGlaze, u_v, u_keyDir, u_roughCoat) * u_sh);
var u_specSoft: f32 = (u_ggxSpec(u_nGlaze, u_v, u_keyDir, u_roughSoft) * u_sh);
var u_specFill: f32 = u_ggxSpec(u_nGlaze, u_v, u_fillDir, 0.15f);
var u_specRim: f32 = u_ggxSpec(u_nGlaze, u_v, u_rimDir, u_roughCoat);
var u_specDirect: vec3f = (((u_keyCol * ((u_specKey * 0.92f) + (u_specSoft * 0.20f))) + ((u_fillCol * u_specFill) * 0.42f)) + ((u_rimCol * u_specRim) * select(0.62f, 1.60f, (u_uLightMode == 3i))));
var u_specEnv: vec3f = (mix(u_envSharp, u_envSoft, vec3f(0.14f)) * (0.46f + (0.54f * u_sh)));
var u_crackGlint: f32 = ((((u_surfacePrimary * 0.55f) + (u_surfaceSecondary * 0.25f)) * pow(max(u_sat(dot(u_n, normalize((u_v + u_keyDir)))), 1e-5f), 16.0f)) * u_sh);
var u_glintCol: vec3f = (((select(vec3f(0.68f, 0.86f, 0.76f), vec3f(0.35f), (u_uLightMode == 1i)) * u_keyCol) * u_crackGlint) * 0.24f);
var u_col: vec3f = ((((u_ao * u_diffuse) * (1.0f - (0.5f * u_fresnel))) + (u_fresnel * ((u_specEnv * 0.96f) + u_specDirect))) + u_glintCol);
return max(u_col, vec3f(0.0f));
}
fn u_shadeBench(st__a0: vec3f, st__a1: vec3f) -> vec3f {
var u_p: vec3f = st__a0;
var u_rd: vec3f = st__a1;
var u_keyDir: vec3f;
var u_keyCol: vec3f;
var u_fillDir: vec3f;
var u_fillCol: vec3f;
var u_rimDir: vec3f;
var u_rimCol: vec3f;
var st__t6: vec3f = u_keyDir;
var st__t7: vec3f = u_keyCol;
var st__t8: vec3f = u_fillDir;
var st__t9: vec3f = u_fillCol;
var st__t10: vec3f = u_rimDir;
var st__t11: vec3f = u_rimCol;
u_getLightRig(u_p, &st__t6, &st__t7, &st__t8, &st__t9, &st__t10, &st__t11);
u_keyDir = st__t6;
u_keyCol = st__t7;
u_fillDir = st__t8;
u_fillCol = st__t9;
u_rimDir = st__t10;
u_rimCol = st__t11;
var u_grain: f32 = (u_hash13((u_p * 220.0f)) - 0.5f);
var u_baseCol: vec3f = select((vec3f(0.18f, 0.19f, 0.205f) * (1.0f + (0.018f * u_grain))), (vec3f(0.24f) * (1.0f + (0.015f * u_grain))), (u_uLightMode == 1i));
var u_contact: f32 = u_groundContactShadow(u_p, u_keyDir);
var u_raySh: f32 = u_softShadow((u_p + vec3f(0.0f, 0.004f, 0.0f)), u_keyDir, 3.0f);
var u_sh: f32 = min(u_contact, (0.25f + (0.75f * u_raySh)));
var u_r2: f32 = dot(((u_p).xz - vec2f((-0.15f), 0.10f)), ((u_p).xz - vec2f((-0.15f), 0.10f)));
var u_pool: f32 = (0.44f + (0.62f * exp(((-0.18f) * u_r2))));
var u_n: vec3f = vec3f(0.0f, 1.0f, 0.0f);
var u_spec: f32 = ((u_ggxSpec(u_n, (-u_rd), u_keyDir, 0.56f) * u_sh) * 0.12f);
var u_env: vec3f = ((u_studioSky(reflect(u_rd, u_n), u_p, 0.64f) * 0.038f) * u_sh);
var u_col: vec3f = (((((u_baseCol * (0.28f + (0.72f * u_sh))) * u_pool) * select(1.0f, 0.55f, (u_uLightMode == 3i))) + (u_keyCol * u_spec)) + u_env);
var u_fog: f32 = st__smoothstep_f32(5.5f, 16.0f, length((u_p).xz));
var u_bg: vec3f = select(vec3f(0.070f, 0.078f, 0.088f), vec3f(0.10f), (u_uLightMode == 1i));
return mix(u_col, u_bg, vec3f(u_fog));
}
fn u_acesToneMap(st__a0: vec3f) -> vec3f {
var u_x: vec3f = st__a0;
const u_a: f32 = 2.51f;
const u_b: f32 = 0.03f;
const u_c: f32 = 2.43f;
const u_d: f32 = 0.59f;
const u_e: f32 = 0.14f;
return u_sat_1(((u_x * ((u_a * u_x) + u_b)) / max(((u_x * ((u_c * u_x) + u_d)) + u_e), vec3f(1e-5f))));
}
fn u_render(st__a0: vec2f) -> vec3f {
var u_offset: vec2f = st__a0;
var u_eye: vec3f;
var u_at: vec3f;
var u_focal: f32;
if ((u_uCamMode == 1i)) {
{
u_eye = vec3f(0.46f, 1.18f, 1.06f);
u_at = vec3f((-0.04f), 0.24f, 0.02f);
u_focal = 3.70f;
}
} else {
{
u_eye = vec3f(0.76f, 1.98f, 2.34f);
u_at = vec3f((-0.02f), 0.28f, 0.02f);
u_focal = 2.55f;
}
}
var u_fwd: vec3f = normalize((u_at - u_eye));
var u_right: vec3f = normalize(cross(u_fwd, vec3f(0.0f, 1.0f, 0.0f)));
var u_up: vec3f = cross(u_right, u_fwd);
var u_scale: f32 = max(1.0f, min(((u_iResolution).xy).y, (((u_iResolution).xy).x * 0.75f)));
var u_uv: vec2f = (((2.0f * ((st__fragCoord).xy + u_offset)) - (u_iResolution).xy) / u_scale);
var u_rd: vec3f = normalize((((u_focal * u_fwd) + ((u_uv).x * u_right)) + ((u_uv).y * u_up)));
var u_groundT: f32 = select(u_FAR, min(u_FAR, ((-(u_eye).y) / (u_rd).y)), ((u_rd).y < (-0.001f)));
var u_hit: vec2f = u_trace(u_eye, u_rd, u_groundT);
if (((u_hit).y < 0.0f)) {
{
if ((u_groundT >= u_FAR)) {
{
return select(vec3f(0.070f, 0.078f, 0.088f), vec3f(0.10f), (u_uLightMode == 1i));
}
}
var u_gp: vec3f = (u_eye + (u_rd * u_groundT));
return u_shadeBench(u_gp, u_rd);
}
}
var u_p: vec3f = (u_eye + (u_rd * (u_hit).x));
var u_n: vec3f = u_calcNormal(u_p, (u_hit).x);
return u_shadeCeladon(u_p, u_n, u_rd, (u_hit).x, (u_hit).y);
}
fn u_main() {
var u_c0: vec3f = u_render(vec2f((-0.24f), 0.18f));
var u_c1: vec3f = u_render(vec2f(0.24f, (-0.18f)));
var u_linear: vec3f = max(vec3f(0.0f), (0.5f * (u_c0 + u_c1)));
var u_expScale: f32 = select(select(0.90f, 1.02f, ((u_uLightMode == 2i) | (u_uLightMode == 3i))), 0.78f, (u_uCamMode == 1i));
var u_mapped: vec3f = u_acesToneMap((u_linear * u_expScale));
var u_srgb: vec3f = pow(max(u_mapped, vec3f(0.0f)), vec3f((1.0f / 2.2f)));
u_fragColor = vec4f(u_sat_1(u_srgb), 1.0f);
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
