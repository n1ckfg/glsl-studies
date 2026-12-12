// Ported from ceramics/lib/02_tenmoku_oil_spot_glaze.glsl with glsl-to-wgsl (naga-backed)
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
u_p = (((u_m * u_p) * 2.03f) + vec2f(15.3f, 27.9f));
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
fn u_stateOpen() -> f32 {
var u_drift: f32 = select(0.0f, (0.015f * sin((u_iTime * 0.85f))), (u_iTime != 0.0f));
return u_sat((u_uOpen + u_drift));
}
fn u_chawanPolar(st__a0: vec3f) -> vec2f {
var u_p: vec3f = st__a0;
var u_q: vec2f = ((u_p).xz - vec2f(0.0f, 0.44f));
var u_r: f32 = length(u_q);
var u_ang: f32 = atan2((u_q).x, ((-(u_q).y) + 1e-7f));
return vec2f(u_r, u_ang);
}
fn u_chawanMidR(st__a0: f32) -> f32 {
var u_y: f32 = st__a0;
var u_t: f32 = u_sat((u_y / 0.82f));
var u_r: f32 = (0.60f + (0.44f * pow(max(u_t, 1e-4f), 0.68f)));
u_r = (u_r - (0.018f * exp((-u_sq(((u_y - 0.725f) / 0.048f))))));
return u_r;
}
fn u_tenmokuGlazeLine(st__a0: f32) -> f32 {
var u_ang: f32 = st__a0;
var u_w1: f32 = (0.016f * sin(((u_ang * 6.0f) + 0.5f)));
var u_w2: f32 = (0.010f * cos(((u_ang * 13.0f) - 1.1f)));
var u_drip1: f32 = ((-0.042f) * pow(u_sat((0.5f + (0.5f * sin(((u_ang * 4.5f) + 0.4f))))), 7.0f));
var u_drip2: f32 = ((-0.030f) * pow(u_sat((0.5f + (0.5f * sin(((u_ang * 8.5f) - 1.6f))))), 9.0f));
var u_drip3: f32 = ((-0.022f) * pow(u_sat((0.5f + (0.5f * sin(((u_ang * 14.0f) + 2.2f))))), 10.0f));
return (((((0.185f + u_w1) + u_w2) + u_drip1) + u_drip2) + u_drip3);
}
fn u_oilSpotField(st__a0: vec2f, st__a1: f32) -> vec4f {
var u_uv: vec2f = st__a0;
var u_open: f32 = st__a1;
var u_flowWarp: vec2f = vec2f(((u_vnoise(((u_uv * 3.5f) + vec2f(2.1f, 6.4f))) - 0.5f) * 0.035f), ((u_vnoise(((u_uv * 3.5f) + vec2f(8.7f, 1.9f))) - 0.5f) * 0.055f));
var u_p: vec2f = (u_uv + u_flowWarp);
var u_prob1: f32 = mix(0.56f, 0.90f, u_open);
var u_prob2: f32 = mix(0.38f, 0.82f, u_open);
var u_radScale: f32 = mix(0.86f, 1.16f, u_open);
var u_stretch: vec2f = vec2f(1.0f, 0.84f);
var u_q1: vec2f = ((u_p * u_stretch) * 10.2f);
var u_n1: vec2f = floor(u_q1);
var u_f1: vec2f = (u_q1 - u_n1);
var u_bestNorm1: f32 = 4.0f;
var u_bestHash1: f32 = 0.5f;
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
var u_cell: vec2f = (u_n1 + u_g);
var u_h: f32 = u_hash12((u_cell + vec2f(11.3f, 23.7f)));
if ((u_h > u_prob1)) {
continue;
}
var u_o: vec2f = u_hash22((u_cell + vec2f(3.7f, 9.1f)));
var u_r: vec2f = (((u_g + 0.16f) + (0.68f * u_o)) - u_f1);
var u_angCell: f32 = (u_h * 6.2831f);
var u_rr: vec2f = (u_rot2((u_angCell * 0.25f)) * u_r);
var u_d: f32 = length((u_rr * vec2f(1.06f, 0.94f)));
var u_spotR: f32 = ((0.24f + (0.18f * fract((u_h * 13.7f)))) * u_radScale);
var u_dNorm: f32 = (u_d / max(u_spotR, 1e-4f));
if ((u_dNorm < u_bestNorm1)) {
{
u_bestNorm1 = u_dNorm;
u_bestHash1 = u_h;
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
var u_q2: vec2f = (((u_p + vec2f(0.17f, 0.29f)) * u_stretch) * 18.5f);
var u_n2: vec2f = floor(u_q2);
var u_f2: vec2f = (u_q2 - u_n2);
var u_bestNorm2: f32 = 4.0f;
var u_bestHash2: f32 = 0.5f;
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
var u_cell: vec2f = (u_n2 + u_g);
var u_h: f32 = u_hash12((u_cell + vec2f(47.1f, 13.9f)));
if ((u_h > u_prob2)) {
continue;
}
var u_o: vec2f = u_hash22((u_cell + vec2f(19.2f, 5.4f)));
var u_r: vec2f = (((u_g + 0.18f) + (0.64f * u_o)) - u_f2);
var u_d: f32 = length(u_r);
var u_spotR: f32 = ((0.22f + (0.15f * fract((u_h * 19.3f)))) * u_radScale);
var u_dNorm: f32 = (u_d / max(u_spotR, 1e-4f));
if ((u_dNorm < u_bestNorm2)) {
{
u_bestNorm2 = u_dNorm;
u_bestHash2 = u_h;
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
var u_useSec: f32 = select(0.0f, 1.0f, ((u_bestNorm2 < (u_bestNorm1 * 0.92f)) & (u_bestNorm1 > 0.85f)));
var u_dNorm: f32 = mix(u_bestNorm1, u_bestNorm2, u_useSec);
var u_seedH: f32 = mix(u_bestHash1, u_bestHash2, u_useSec);
var u_sizeFactor: f32 = mix(1.0f, 0.62f, u_useSec);
var u_dimple: f32 = exp((((-2.3f) * u_dNorm) * u_dNorm));
var u_rim: f32 = exp(((-5.8f) * u_sq((u_dNorm - 1.08f))));
var u_disp: f32 = ((((-0.0046f) * u_dimple) + (0.0020f * u_rim)) * u_sizeFactor);
var u_core: f32 = (1.0f - st__smoothstep_f32(0.45f, 0.96f, u_dNorm));
return vec4f(u_disp, u_core, u_dNorm, u_seedH);
}
fn u_mapScene(st__a0: vec3f) -> vec2f {
var u_p: vec3f = st__a0;
var u_pol: vec2f = u_chawanPolar(u_p);
var u_r: f32 = (u_pol).x;
var u_ang: f32 = (u_pol).y;
var u_yClamped: f32 = min(max((u_p).y, 0.0f), 0.82f);
var u_rMid: f32 = u_chawanMidR(u_yClamped);
var u_halfThick: f32 = mix(0.056f, 0.036f, u_sat((u_yClamped / 0.82f)));
var u_rib: f32 = (((0.0028f * sin((((u_p).y * 54.0f) + (0.5f * sin((u_ang * 3.0f)))))) * st__smoothstep_f32(0.14f, 0.24f, (u_p).y)) * st__smoothstep_f32(0.80f, 0.70f, (u_p).y));
var u_gLine: f32 = u_tenmokuGlazeLine(u_ang);
var u_glazeMask: f32 = st__smoothstep_f32((u_gLine - 0.010f), (u_gLine + 0.016f), (u_p).y);
var u_weltBead: f32 = (0.0165f * exp((-u_sq((((u_p).y - (u_gLine + 0.024f)) / 0.026f)))));
var u_glazeThick: f32 = ((0.0085f * u_glazeMask) + u_weltBead);
var u_dRad: f32 = (abs((u_r - (u_rMid + u_rib))) - (u_halfThick + u_glazeThick));
var u_dTop: f32 = ((u_p).y - 0.82f);
var u_dBot: f32 = ((-(u_p).y) + 0.002f);
var u_arcHalf: f32 = 1.27f;
var u_dArc: f32 = ((abs(u_ang) - u_arcHalf) * max(u_r, 0.45f));
var u_dWall: f32 = u_smax(u_dRad, u_dTop, 0.026f);
u_dWall = u_smax(u_dWall, u_dBot, 0.010f);
var u_dWallCut: f32 = u_smax(u_dWall, u_dArc, 0.012f);
var u_footR: f32 = (u_chawanMidR(0.05f) + 0.006f);
var u_dFootRad: f32 = (abs((u_r - u_footR)) - 0.072f);
var u_dFootY: f32 = max(((-(u_p).y) + 0.002f), ((u_p).y - 0.145f));
var u_dFootArc: f32 = ((abs(u_ang) - (u_arcHalf - 0.02f)) * max(u_r, 0.45f));
var u_dFoot: f32 = u_smax(u_smax(u_dFootRad, u_dFootY, 0.012f), u_dFootArc, 0.012f);
var u_dFinal: f32 = u_smin(u_dWallCut, u_dFoot, 0.014f);
var u_open: f32 = u_stateOpen();
var u_spotZone: f32 = ((st__smoothstep_f32((u_gLine + 0.012f), (u_gLine + 0.055f), (u_p).y) * st__smoothstep_f32(0.81f, 0.74f, (u_p).y)) * st__smoothstep_f32((u_arcHalf - 0.015f), (u_arcHalf - 0.07f), abs(u_ang)));
var u_nearSurf: f32 = st__smoothstep_f32(0.06f, 0.01f, abs(u_dFinal));
if (((u_nearSurf > 0.001f) & (u_spotZone > 0.001f))) {
{
var u_wallUV: vec2f = vec2f((u_ang * 0.88f), (u_p).y);
var u_spot: vec4f = u_oilSpotField(u_wallUV, u_open);
u_dFinal = (u_dFinal - (((u_spot).x * u_spotZone) * u_nearSurf));
}
}
var u_matId: f32 = 1.0f;
if (((u_dArc > (u_dWall - 0.011f)) & ((u_p).y > 0.02f))) {
{
u_matId = 3.0f;
}
} else {
if (((u_p).y < u_gLine)) {
{
u_matId = 2.0f;
}
}
}
return vec2f((u_dFinal * 0.70f), u_matId);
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
var u_h: f32 = (0.018f * f32((u_i * u_i)));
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
var u_pol: vec2f = u_chawanPolar(u_p);
var u_dFootRad: f32 = (abs(((u_pol).x - 0.635f)) - 0.085f);
var u_dFootArc: f32 = ((abs((u_pol).y) - 1.26f) * max((u_pol).x, 0.45f));
var u_dFoot: f32 = max(u_dFootRad, u_dFootArc);
var u_contact: f32 = st__smoothstep_f32((-0.03f), 0.09f, u_dFoot);
var u_shift: vec2f = ((-(u_keyDir).xz) * 0.30f);
var u_ps: vec3f = vec3f(((u_p).x - (u_shift).x), 0.0f, ((u_p).z - (u_shift).y));
var u_polS: vec2f = u_chawanPolar(u_ps);
var u_dCanopy: f32 = max((abs(((u_polS).x - 0.80f)) - 0.24f), ((abs((u_polS).y) - 1.28f) * max((u_polS).x, 0.45f)));
var u_canopy: f32 = st__smoothstep_f32((-0.14f), 0.45f, u_dCanopy);
return ((0.16f + (0.84f * u_contact)) * (0.50f + (0.50f * u_canopy)));
}
fn u_studioSky(st__a0: vec3f, st__a1: vec3f, st__a2: f32) -> vec3f {
var u_d: vec3f = st__a0;
var u_p: vec3f = st__a1;
var u_rough: f32 = st__a2;
var u_neutral: f32 = select(0.0f, 1.0f, (u_uLightMode == 1i));
var u_baseLow: vec3f = mix(vec3f(0.025f, 0.028f, 0.035f), vec3f(0.036f), vec3f(u_neutral));
var u_baseHigh: vec3f = mix(vec3f(0.20f, 0.23f, 0.27f), vec3f(0.24f), vec3f(u_neutral));
var u_c: vec3f = mix(u_baseLow, u_baseHigh, vec3f(st__smoothstep_f32((-0.20f), 0.85f, (u_d).y)));
var u_a: vec3f = normalize((u_d + vec3f((0.06f * (u_p).x), (0.02f * (u_p).y), (0.06f * (u_p).z))));
var u_uv: vec2f = ((u_a).xz / max(0.15f, (u_a).y));
var u_blur: f32 = (0.04f + (u_rough * 0.86f));
var u_above: f32 = st__smoothstep_f32(0.03f, 0.22f, (u_a).y);
var u_keyPanel: f32 = (1.0f - st__smoothstep_f32((-u_blur), u_blur, max((abs(((u_uv).x + 0.45f)) - 0.55f), (abs(((u_uv).y + 0.20f)) - 0.72f))));
var u_rimStrip: f32 = (1.0f - st__smoothstep_f32((-u_blur), u_blur, max((abs(((u_uv).x - 1.25f)) - 0.16f), (abs(((u_uv).y - 0.18f)) - 1.50f))));
var u_negFlag1: f32 = (1.0f - st__smoothstep_f32((-u_blur), u_blur, max((abs(((u_uv).y - 1.45f)) - 0.26f), (abs((u_uv).x) - 1.75f))));
var u_negFlag2: f32 = (1.0f - st__smoothstep_f32((-u_blur), u_blur, max((abs(((u_uv).x - 0.48f)) - 0.18f), (abs(((u_uv).y + 0.15f)) - 1.10f))));
var u_az: f32 = atan2((u_a).z, ((u_a).x + 1e-7f));
var u_sideWin: f32 = ((exp((-u_sq(((u_az + 0.94f) / (0.09f + (u_rough * 0.48f)))))) * st__smoothstep_f32((-0.55f), (-0.10f), (u_a).y)) * (1.0f - st__smoothstep_f32(0.45f, 0.80f, (u_a).y)));
var u_frontBounce: f32 = ((exp((-u_sq(((u_az - 1.48f) / (0.22f + (u_rough * 0.60f)))))) * st__smoothstep_f32((-0.20f), 0.12f, (u_a).y)) * (1.0f - st__smoothstep_f32(0.45f, 0.85f, (u_a).y)));
var u_keyCol: vec3f = mix(vec3f(2.25f, 2.12f, 1.94f), vec3f(2.00f), vec3f(u_neutral));
var u_rimCol: vec3f = mix(vec3f(1.40f, 1.65f, 2.05f), vec3f(1.55f), vec3f(u_neutral));
var u_winCol: vec3f = mix(vec3f(1.30f, 1.38f, 1.48f), vec3f(1.25f), vec3f(u_neutral));
var u_bncCol: vec3f = mix(vec3f(0.85f, 0.80f, 0.74f), vec3f(0.80f), vec3f(u_neutral));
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
u_c = (u_c + (((u_winCol * u_sideWin) * 0.78f) + ((u_bncCol * u_frontBounce) * 0.48f)));
var u_flagAtten: f32 = ((1.0f - ((0.84f * u_negFlag1) * u_above)) * (1.0f - ((0.68f * u_negFlag2) * u_above)));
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
var u_a2: f32 = max(0.002f, pow(max(u_rough, 0.032f), 4.0f));
var u_denom: f32 = (u_PI * u_sq((((u_ndh * u_ndh) * (u_a2 - 1.0f)) + 1.0f)));
return min(7.0f, (((u_a2 / max(u_denom, 1e-5f)) * u_ndl) / max(((4.0f * (u_ndl + 0.11f)) * (u_ndv + 0.11f)), 1e-4f)));
}
fn u_getLightRig(st__a0: vec3f, u_keyDir: ptr<function, vec3f>, u_keyCol: ptr<function, vec3f>, u_fillDir: ptr<function, vec3f>, u_fillCol: ptr<function, vec3f>, u_rimDir: ptr<function, vec3f>, u_rimCol: ptr<function, vec3f>) {
var u_p: vec3f = st__a0;
if ((u_uLightMode == 1i)) {
{
(*u_keyDir) = normalize((vec3f((-2.3f), 3.4f, 2.2f) - (u_p * 0.2f)));
(*u_keyCol) = vec3f(1.30f);
(*u_fillDir) = normalize(vec3f(2.8f, 1.6f, 1.0f));
(*u_fillCol) = vec3f(0.34f);
(*u_rimDir) = normalize(vec3f(0.6f, 1.9f, (-2.9f)));
(*u_rimCol) = vec3f(0.48f);
}
} else {
if ((u_uLightMode == 2i)) {
{
(*u_keyDir) = normalize(vec3f((-3.8f), 0.82f, 0.70f));
(*u_keyCol) = vec3f(1.70f, 1.56f, 1.38f);
(*u_fillDir) = normalize(vec3f(2.4f, 1.1f, 1.5f));
(*u_fillCol) = vec3f(0.16f, 0.19f, 0.24f);
(*u_rimDir) = normalize(vec3f(1.2f, 0.9f, (-2.8f)));
(*u_rimCol) = vec3f(0.35f, 0.42f, 0.50f);
}
} else {
if ((u_uLightMode == 3i)) {
{
(*u_keyDir) = normalize(vec3f((-1.0f), 1.35f, (-3.4f)));
(*u_keyCol) = vec3f(1.95f, 1.74f, 1.50f);
(*u_fillDir) = normalize(vec3f((-1.8f), 2.2f, 2.5f));
(*u_fillCol) = vec3f(0.18f, 0.21f, 0.26f);
(*u_rimDir) = normalize(vec3f(2.4f, 1.2f, (-2.5f)));
(*u_rimCol) = vec3f(1.20f, 1.36f, 1.56f);
}
} else {
{
(*u_keyDir) = normalize((vec3f((-2.2f), 3.3f, 2.3f) - (u_p * 0.2f)));
(*u_keyCol) = vec3f(1.38f, 1.30f, 1.18f);
(*u_fillDir) = normalize(vec3f(2.7f, 1.7f, 1.1f));
(*u_fillCol) = vec3f(0.30f, 0.38f, 0.48f);
(*u_rimDir) = normalize(vec3f(0.7f, 1.8f, (-3.0f)));
(*u_rimCol) = vec3f(0.60f, 0.70f, 0.82f);
}
}
}
}
}
fn u_thinFilmIridescence(st__a0: f32, st__a1: f32) -> vec3f {
var u_cosI: f32 = st__a0;
var u_filmThick: f32 = st__a1;
var u_sinT2: f32 = ((1.0f - (u_cosI * u_cosI)) / (2.1f * 2.1f));
var u_cosT: f32 = sqrt(max((1.0f - u_sinT2), 0.05f));
var u_opd: f32 = (((2.0f * 2.1f) * u_filmThick) * u_cosT);
var u_phase: vec3f = (((2.0f * u_PI) * u_opd) / vec3f(0.65f, 0.53f, 0.44f));
return (0.5f + (0.5f * cos(u_phase)));
}
fn u_shadeIronStoneware(st__a0: vec3f, st__a1: vec3f, st__a2: vec3f, st__a3: vec3f, st__a4: vec3f, st__a5: vec3f, st__a6: vec3f, st__a7: vec3f, st__a8: vec3f, st__a9: f32, st__a10: f32, st__a11: f32) -> vec3f {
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
var u_pol: vec2f = u_chawanPolar(u_p);
var u_grogUV: vec2f = (vec2f(((u_pol).y * 9.0f), ((u_p).y * 16.0f)) + ((u_p).xz * 10.0f));
var u_fw: f32 = min((fwidth((u_grogUV).x) + fwidth((u_grogUV).y)), 4.0f);
var u_filt: f32 = (1.0f - st__smoothstep_f32(0.35f, 1.6f, u_fw));
var u_clayVar: f32 = u_fbm2((((u_p).xz * 16.0f) + ((u_p).y * 20.0f)));
var u_quartz: f32 = (st__smoothstep_f32(0.76f, 0.90f, u_hash12(floor((u_grogUV * 15.0f)))) * u_filt);
var u_ironNod: f32 = (st__smoothstep_f32(0.78f, 0.93f, u_hash12(floor(((u_grogUV * 10.5f) + 21.7f)))) * u_filt);
var u_clay: vec3f = mix(vec3f(0.11f, 0.095f, 0.088f), vec3f(0.17f, 0.145f, 0.128f), vec3f(u_clayVar));
var u_flash: f32 = exp((-u_sq((((u_p).y - (u_gLine - 0.015f)) / 0.032f))));
u_clay = mix(u_clay, vec3f(0.32f, 0.16f, 0.09f), vec3f((0.58f * u_flash)));
u_clay = mix(u_clay, vec3f(0.42f, 0.37f, 0.32f), vec3f((0.32f * u_quartz)));
u_clay = mix(u_clay, vec3f(0.05f, 0.04f, 0.038f), vec3f((0.55f * u_ironNod)));
var u_t1: vec3f = normalize(cross(u_n, vec3f(0.0f, 1.0f, 0.01f)));
var u_t2: vec3f = cross(u_n, u_t1);
var u_gn1: f32 = ((u_vnoise((u_grogUV * 12.0f)) - 0.5f) * u_filt);
var u_gn2: f32 = ((u_vnoise(((u_grogUV * 12.0f) + 7.1f)) - 0.5f) * u_filt);
u_n = normalize((u_n + (0.12f * ((u_gn1 * u_t1) + (u_gn2 * u_t2)))));
if ((u_uLightMode == 1i)) {
{
u_clay = (vec3f(0.34f) * (0.90f + (0.16f * u_clayVar)));
}
}
var u_ndl: f32 = max(dot(u_n, u_keyDir), 0.0f);
var u_ndf: f32 = max(((dot(u_n, u_fillDir) * 0.5f) + 0.5f), 0.0f);
var u_ndr: f32 = max(dot(u_n, u_rimDir), 0.0f);
var u_hemi: vec3f = mix(vec3f(0.04f, 0.038f, 0.038f), vec3f(0.13f, 0.135f, 0.145f), vec3f((0.5f + (0.5f * (u_n).y))));
if ((u_uLightMode == 3i)) {
u_hemi = (u_hemi * 0.45f);
}
var u_diff: vec3f = (u_clay * (((((u_keyCol * u_ndl) * u_sh) + ((u_fillCol * u_ndf) * 0.50f)) + ((u_rimCol * u_ndr) * 0.30f)) + u_hemi));
var u_cosI: f32 = u_sat(dot(u_n, u_v));
var u_F: f32 = (0.032f + (0.968f * pow(max((1.0f - u_cosI), 1e-5f), 5.0f)));
var u_spec: f32 = (u_ggxSpec(u_n, u_v, u_keyDir, 0.72f) * u_sh);
var u_env: vec3f = (u_studioSky(reflect((-u_v), u_n), u_p, 0.75f) * 0.22f);
return max(vec3f(0.0f), ((u_ao * u_diff) + (u_F * (u_env + ((u_keyCol * u_spec) * 0.35f)))));
}
fn u_shadeTenmoku(st__a0: vec3f, st__a1: vec3f, st__a2: vec3f, st__a3: f32, st__a4: f32) -> vec3f {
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
var u_sh: f32 = u_softShadow((u_p + (u_n * 0.003f)), u_keyDir, 3.0f);
var u_ao: f32 = u_calcAO(u_p, u_n);
var u_open: f32 = u_stateOpen();
var u_pol: vec2f = u_chawanPolar(u_p);
var u_gLine: f32 = u_tenmokuGlazeLine((u_pol).y);
if (((u_matId > 1.5f) & (u_matId < 2.5f))) {
{
return u_shadeIronStoneware(u_p, u_n, u_v, u_keyDir, u_keyCol, u_fillDir, u_fillCol, u_rimDir, u_rimCol, u_sh, u_ao, u_gLine);
}
}
if ((u_matId > 2.5f)) {
{
var u_rMid: f32 = u_chawanMidR(min(max((u_p).y, 0.0f), 0.82f));
var u_halfThick: f32 = mix(0.056f, 0.036f, u_sat(((u_p).y / 0.82f)));
var u_dFromCore: f32 = abs(((u_pol).x - u_rMid));
var u_inGlaze: bool = (((u_p).y > u_gLine) & ((u_dFromCore > (u_halfThick - 0.004f)) | ((u_p).y > 0.795f)));
if ((!u_inGlaze)) {
{
return u_shadeIronStoneware(u_p, u_n, u_v, u_keyDir, u_keyCol, u_fillDir, u_fillCol, u_rimDir, u_rimCol, u_sh, u_ao, u_gLine);
}
}
var u_blk: vec3f = select(vec3f(0.045f, 0.032f, 0.024f), vec3f(0.44f), (u_uLightMode == 1i));
var u_ndl: f32 = max(dot(u_n, u_keyDir), 0.0f);
var u_cosI: f32 = u_sat(dot(u_n, u_v));
var u_F: f32 = (0.046f + (0.954f * pow(max((1.0f - u_cosI), 1e-5f), 5.0f)));
var u_env: vec3f = u_studioSky(reflect(u_rd, u_n), u_p, 0.12f);
var u_spec: f32 = (u_ggxSpec(u_n, u_v, u_keyDir, 0.12f) * u_sh);
var u_diff: vec3f = (u_blk * ((((u_keyCol * u_ndl) * u_sh) + (u_fillCol * 0.45f)) + vec3f(0.08f)));
return max(vec3f(0.0f), ((u_ao * u_diff) + (u_F * ((u_env * 0.82f) + (u_keyCol * u_spec)))));
}
}
var u_wallUV: vec2f = vec2f(((u_pol).y * 0.88f), (u_p).y);
var u_spot: vec4f = u_oilSpotField(u_wallUV, u_open);
var u_spotCore: f32 = (u_spot).y;
var u_dNorm: f32 = (u_spot).z;
var u_seedH: f32 = (u_spot).w;
var u_spotZone: f32 = (st__smoothstep_f32((u_gLine + 0.015f), (u_gLine + 0.065f), (u_p).y) * st__smoothstep_f32(0.805f, 0.725f, (u_p).y));
u_spotCore = (u_spotCore * u_spotZone);
var u_spotOuterHalo: f32 = ((1.0f - st__smoothstep_f32(0.70f, 1.32f, u_dNorm)) * u_spotZone);
var u_spotRimRing: f32 = (exp(((-6.0f) * u_sq((u_dNorm - 0.88f)))) * u_spotZone);
var u_furUV: vec2f = vec2f(((u_wallUV).x * 26.0f), ((u_wallUV).y * 2.8f));
var u_furFW: f32 = min((fwidth((u_furUV).x) + fwidth((u_furUV).y)), 4.0f);
var u_furFilter: f32 = (1.0f - st__smoothstep_f32(0.45f, 2.0f, u_furFW));
var u_furRaw: f32 = u_fbm2((u_furUV + vec2f(0.0f, (2.2f * u_vnoise((u_wallUV * 4.5f))))));
var u_furStreak: f32 = (((st__smoothstep_f32(0.50f, 0.78f, u_furRaw) * u_furFilter) * mix(0.62f, 0.10f, u_open)) * u_spotZone);
var u_rimThin: f32 = st__smoothstep_f32(0.68f, 0.815f, (u_p).y);
var u_weltPool: f32 = exp((-u_sq((((u_p).y - (u_gLine + 0.025f)) / 0.045f))));
var u_ribThin: f32 = (0.5f + (0.5f * sin((((u_p).y * 54.0f) + (0.5f * sin(((u_pol).y * 3.0f)))))));
var u_glazePath: f32 = min(max(((mix(1.35f, 0.18f, u_rimThin) + (0.65f * u_weltPool)) - (0.16f * u_ribThin)), 0.12f), 2.2f);
var u_sigmaIron: vec3f = vec3f(2.1f, 3.8f, 6.2f);
var u_ironTrans: vec3f = exp(((-u_sigmaIron) * u_glazePath));
var u_kakiUnder: vec3f = vec3f(0.48f, 0.24f, 0.10f);
var u_baseTenmoku: vec3f = mix(vec3f(0.012f, 0.010f, 0.011f), u_kakiUnder, u_ironTrans);
var u_furCol: vec3f = vec3f(0.38f, 0.21f, 0.10f);
u_baseTenmoku = mix(u_baseTenmoku, u_furCol, vec3f((u_furStreak * (1.0f - (0.85f * u_spotCore)))));
var u_crysUV: vec2f = (u_wallUV * 78.0f);
var u_fwCrys: f32 = min(length(fwidth(u_crysUV)), 4.0f);
var u_crysFilter: f32 = (1.0f - st__smoothstep_f32(0.40f, 1.8f, u_fwCrys));
var u_crysSpark: f32 = (u_hash12(floor(u_crysUV)) * u_crysFilter);
var u_crysNoiseX: f32 = ((u_vnoise((u_crysUV * 0.65f)) - 0.5f) * u_crysFilter);
var u_crysNoiseY: f32 = ((u_vnoise(((u_crysUV * 0.65f) + 9.3f)) - 0.5f) * u_crysFilter);
var u_nSpot: vec3f = u_n;
if ((u_spotOuterHalo > 0.01f)) {
{
var u_t1: vec3f = normalize(cross(u_n, vec3f(0.0f, 1.0f, 0.01f)));
var u_t2: vec3f = cross(u_n, u_t1);
var u_jitAmp: f32 = ((0.065f * u_spotCore) * mix(0.85f, 1.15f, u_open));
u_nSpot = normalize((u_n + (u_jitAmp * ((u_crysNoiseX * u_t1) + (u_crysNoiseY * u_t2)))));
}
}
var u_cosI: f32 = u_sat(dot(u_nSpot, u_v));
var u_filmThick: f32 = (((0.36f + (0.24f * u_seedH)) + (0.18f * u_sat(u_dNorm))) * mix(0.95f, 1.08f, u_open));
var u_irid: vec3f = u_thinFilmIridescence(u_cosI, u_filmThick);
var u_iridTint: vec3f = mix(vec3f(0.28f, 0.44f, 0.72f), vec3f(0.76f, 0.46f, 0.26f), vec3f((u_irid).x));
u_iridTint = mix(u_iridTint, vec3f(0.78f, 0.83f, 0.90f), vec3f((0.42f + (0.28f * (u_irid).z))));
var u_silverCore: vec3f = mix(vec3f(0.54f, 0.58f, 0.64f), vec3f(0.76f, 0.80f, 0.86f), vec3f(u_open));
u_silverCore = mix(u_silverCore, u_iridTint, vec3f(0.48f));
u_silverCore = (u_silverCore * (0.86f + (0.28f * u_crysSpark)));
var u_rustHaloCol: vec3f = mix(vec3f(0.36f, 0.17f, 0.08f), vec3f(0.24f, 0.30f, 0.46f), vec3f(((0.38f * (u_irid).z) * u_open)));
var u_spotMetal: f32 = (u_spotCore * mix(0.68f, 0.92f, u_open));
var u_albedo: vec3f = mix(u_baseTenmoku, u_rustHaloCol, vec3f((u_spotRimRing * 0.72f)));
u_albedo = mix(u_albedo, (u_silverCore * 0.42f), vec3f(u_spotCore));
if ((u_uLightMode == 1i)) {
{
u_albedo = mix(vec3f(0.34f), vec3f(0.56f), vec3f(u_spotCore));
u_silverCore = vec3f(0.62f);
u_iridTint = vec3f(0.55f);
}
}
var u_ndl: f32 = max(dot(u_n, u_keyDir), 0.0f);
var u_ndf: f32 = max(((dot(u_n, u_fillDir) * 0.5f) + 0.5f), 0.0f);
var u_ndr: f32 = max(dot(u_n, u_rimDir), 0.0f);
var u_hemi: vec3f = mix(vec3f(0.035f, 0.036f, 0.042f), vec3f(0.14f, 0.15f, 0.165f), vec3f((0.5f + (0.5f * (u_n).y))));
if ((u_uLightMode == 1i)) {
u_hemi = mix(vec3f(0.05f), vec3f(0.16f), vec3f((0.5f + (0.5f * (u_n).y))));
}
if ((u_uLightMode == 3i)) {
u_hemi = (u_hemi * 0.40f);
}
var u_diffuse: vec3f = ((u_albedo * (1.0f - (0.75f * u_spotMetal))) * ((((((u_keyCol * u_ndl) * u_sh) * 0.95f) + ((u_fillCol * u_ndf) * 0.52f)) + ((u_rimCol * u_ndr) * 0.38f)) + u_hemi));
var u_cosIGlass: f32 = u_sat(dot(u_n, u_v));
var u_fresnelGlass: f32 = (0.046f + (0.954f * pow(max((1.0f - u_cosIGlass), 1e-5f), 5.0f)));
var u_fresnelMetal: vec3f = mix(u_silverCore, vec3f(0.96f), vec3f(pow(max((1.0f - u_cosI), 1e-5f), 5.0f)));
var u_roughGlass: f32 = (0.048f + (0.04f * u_rimThin));
var u_roughCrys: f32 = (mix(0.22f, 0.15f, u_open) + (0.06f * (1.0f - u_crysSpark)));
var u_reflGlass: vec3f = reflect(u_rd, u_n);
var u_reflCrys: vec3f = reflect(u_rd, u_nSpot);
var u_envGlass: vec3f = (u_studioSky(u_reflGlass, u_p, u_roughGlass) * (0.48f + (0.52f * u_sh)));
var u_envCrys: vec3f = (u_studioSky(u_reflCrys, u_p, u_roughCrys) * (0.50f + (0.50f * u_sh)));
var u_specKeyG: f32 = (u_ggxSpec(u_n, u_v, u_keyDir, u_roughGlass) * u_sh);
var u_specFillG: f32 = u_ggxSpec(u_n, u_v, u_fillDir, 0.14f);
var u_specRimG: f32 = u_ggxSpec(u_n, u_v, u_rimDir, u_roughGlass);
var u_specKeyC: f32 = (u_ggxSpec(u_nSpot, u_v, u_keyDir, u_roughCrys) * u_sh);
var u_specFillC: f32 = u_ggxSpec(u_nSpot, u_v, u_fillDir, (u_roughCrys + 0.08f));
var u_specRimC: f32 = u_ggxSpec(u_nSpot, u_v, u_rimDir, u_roughCrys);
var u_glassSpec: vec3f = (u_fresnelGlass * ((((u_envGlass * 0.95f) + ((u_keyCol * u_specKeyG) * 0.90f)) + ((u_fillCol * u_specFillG) * 0.45f)) + ((u_rimCol * u_specRimG) * select(0.65f, 1.65f, (u_uLightMode == 3i)))));
var u_metalSpec: vec3f = ((u_spotMetal * u_fresnelMetal) * ((((u_envCrys * 0.88f) + ((u_keyCol * u_specKeyC) * 0.95f)) + ((u_fillCol * u_specFillC) * 0.50f)) + ((u_rimCol * u_specRimC) * select(0.60f, 1.50f, (u_uLightMode == 3i)))));
var u_rimIrid: f32 = ((u_spotRimRing * pow(max((1.0f - u_cosI), 1e-5f), 2.2f)) * (0.28f + (0.35f * u_open)));
var u_haloGlow: vec3f = ((u_iridTint * (((u_keyCol * u_sh) * 0.45f) + (u_rimCol * 0.55f))) * u_rimIrid);
var u_col: vec3f = ((((u_ao * u_diffuse) + u_glassSpec) + (u_metalSpec * (0.65f + (0.35f * u_ao)))) + u_haloGlow);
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
var u_baseCol: vec3f = select((vec3f(0.18f, 0.19f, 0.21f) * (1.0f + (0.018f * u_grain))), (vec3f(0.24f) * (1.0f + (0.015f * u_grain))), (u_uLightMode == 1i));
var u_contact: f32 = u_groundContactShadow(u_p, u_keyDir);
var u_raySh: f32 = u_softShadow((u_p + vec3f(0.0f, 0.004f, 0.0f)), u_keyDir, 3.2f);
var u_sh: f32 = min(u_contact, (0.24f + (0.76f * u_raySh)));
var u_r2: f32 = dot(((u_p).xz - vec2f((-0.12f), 0.05f)), ((u_p).xz - vec2f((-0.12f), 0.05f)));
var u_pool: f32 = (0.44f + (0.64f * exp(((-0.18f) * u_r2))));
var u_n: vec3f = vec3f(0.0f, 1.0f, 0.0f);
var u_spec: f32 = ((u_ggxSpec(u_n, (-u_rd), u_keyDir, 0.54f) * u_sh) * 0.13f);
var u_env: vec3f = ((u_studioSky(reflect(u_rd, u_n), u_p, 0.62f) * 0.04f) * u_sh);
var u_col: vec3f = (((((u_baseCol * (0.28f + (0.72f * u_sh))) * u_pool) * select(1.0f, 0.55f, (u_uLightMode == 3i))) + (u_keyCol * u_spec)) + u_env);
var u_fog: f32 = st__smoothstep_f32(5.5f, 16.0f, length((u_p).xz));
var u_bg: vec3f = select(vec3f(0.068f, 0.074f, 0.086f), vec3f(0.10f), (u_uLightMode == 1i));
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
u_eye = vec3f(0.24f, 0.68f, 0.96f);
u_at = vec3f((-0.04f), 0.44f, (-0.42f));
u_focal = 3.85f;
}
} else {
{
u_eye = vec3f(0.72f, 1.48f, 2.38f);
u_at = vec3f((-0.02f), 0.36f, (-0.14f));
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
return select(vec3f(0.068f, 0.074f, 0.086f), vec3f(0.10f), (u_uLightMode == 1i));
}
}
var u_gp: vec3f = (u_eye + (u_rd * u_groundT));
return u_shadeBench(u_gp, u_rd);
}
}
var u_p: vec3f = (u_eye + (u_rd * (u_hit).x));
var u_n: vec3f = u_calcNormal(u_p, (u_hit).x);
return u_shadeTenmoku(u_p, u_n, u_rd, (u_hit).x, (u_hit).y);
}
fn u_main() {
var u_c0: vec3f = u_render(vec2f((-0.24f), 0.18f));
var u_c1: vec3f = u_render(vec2f(0.24f, (-0.18f)));
var u_linear: vec3f = max(vec3f(0.0f), (0.5f * (u_c0 + u_c1)));
var u_expScale: f32 = select(0.96f, 1.05f, ((u_uLightMode == 2i) | (u_uLightMode == 3i)));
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
