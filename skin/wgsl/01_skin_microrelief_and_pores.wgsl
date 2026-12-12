// Ported from skin/lib/01_skin_microrelief_and_pores.glsl with glsl-to-wgsl (naga-backed)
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
u_p = (((u_m * u_p) * 2.03f) + vec2f(17.1f, 31.7f));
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
fn u_sdTaperedCapsule(st__a0: vec3f, st__a1: vec3f, st__a2: vec3f, st__a3: f32, st__a4: f32) -> f32 {
var u_p: vec3f = st__a0;
var u_a: vec3f = st__a1;
var u_b: vec3f = st__a2;
var u_ra: f32 = st__a3;
var u_rb: f32 = st__a4;
var u_pa: vec3f = (u_p - u_a);
var u_ba: vec3f = (u_b - u_a);
var u_baba: f32 = max(dot(u_ba, u_ba), 1e-8f);
var u_h: f32 = min(max((dot(u_pa, u_ba) / u_baba), 0.0f), 1.0f);
var u_r: f32 = mix(u_ra, u_rb, u_h);
return (length((u_pa - (u_ba * u_h))) - u_r);
}
fn u_swatchDome(st__a0: vec2f) -> f32 {
var u_xz: vec2f = st__a0;
var u_arch: f32 = (0.44f * exp(((((-0.24f) * (u_xz).x) * (u_xz).x) - ((0.52f * (u_xz).y) * (u_xz).y))));
var u_undul: f32 = ((0.018f * sin((((u_xz).x * 1.9f) + 0.4f))) * cos((((u_xz).y * 2.3f) - 0.3f)));
return ((0.10f + u_arch) + u_undul);
}
fn u_swatchDomeGrad(st__a0: vec2f) -> vec2f {
var u_xz: vec2f = st__a0;
var u_e: f32 = exp(((((-0.24f) * (u_xz).x) * (u_xz).x) - ((0.52f * (u_xz).y) * (u_xz).y)));
var u_gx: f32 = (((0.44f * u_e) * ((-0.48f) * (u_xz).x)) + (((0.018f * 1.9f) * cos((((u_xz).x * 1.9f) + 0.4f))) * cos((((u_xz).y * 2.3f) - 0.3f))));
var u_gz: f32 = (((0.44f * u_e) * ((-1.04f) * (u_xz).y)) - (((0.018f * 2.3f) * sin((((u_xz).x * 1.9f) + 0.4f))) * sin((((u_xz).y * 2.3f) - 0.3f))));
return vec2f(u_gx, u_gz);
}
fn u_stateOpen() -> f32 {
var u_breath: f32 = select(0.0f, (0.025f * sin((u_iTime * 1.1f))), (u_iTime != 0.0f));
return u_sat((u_uOpen + u_breath));
}
fn u_skinRelief(st__a0: vec2f) -> vec4f {
var u_uv: vec2f = st__a0;
var u_open: f32 = u_stateOpen();
var u_wUV: vec2f = (u_rot2(0.31f) * u_uv);
var u_warp: vec2f = (vec2f((u_vnoise(((u_wUV * 2.2f) + vec2f(3.1f, 7.4f))) - 0.5f), (u_vnoise(((u_wUV * 2.2f) + vec2f(11.7f, 2.9f))) - 0.5f)) * 0.14f);
var u_p: vec2f = (u_wUV + u_warp);
var u_p1: vec2f = ((u_rot2(0.06f) * u_p) * vec2f(5.4f, 7.6f));
var u_p2: vec2f = ((u_rot2((-1.04f)) * u_p) * vec2f(5.2f, 7.2f));
var u_p3: vec2f = ((u_rot2(1.06f) * u_p) * vec2f(4.6f, 6.4f));
var u_j1: f32 = (0.24f * (u_vnoise(((u_p1 * 0.45f) + 1.3f)) - 0.5f));
var u_j2: f32 = (0.24f * (u_vnoise(((u_p2 * 0.45f) + 5.7f)) - 0.5f));
var u_j3: f32 = (0.28f * (u_vnoise(((u_p3 * 0.42f) + 9.2f)) - 0.5f));
var u_f1: f32 = (abs((fract(((u_p1).y + u_j1)) - 0.5f)) * 2.0f);
var u_f2: f32 = (abs((fract(((u_p2).y + u_j2)) - 0.5f)) * 2.0f);
var u_f3: f32 = (abs((fract(((u_p3).y + u_j3)) - 0.5f)) * 2.0f);
var u_g1: f32 = st__smoothstep_f32(0.0f, 0.26f, u_f1);
var u_g2: f32 = st__smoothstep_f32(0.0f, 0.28f, u_f2);
var u_g3: f32 = st__smoothstep_f32(0.0f, 0.32f, u_f3);
var u_primaryFurrow: f32 = (1.0f - min(u_g1, u_g2));
var u_secondaryFurrow: f32 = ((1.0f - u_g3) * 0.62f);
var u_furrowLine: f32 = max(u_primaryFurrow, u_secondaryFurrow);
var u_vp: vec2f = (u_p * 5.8f);
var u_nCell: vec2f = floor(u_vp);
var u_fCell: vec2f = (u_vp - u_nCell);
var u_md1: f32 = 8.0f;
var u_md2: f32 = 8.0f;
var u_mr1: vec2f = vec2f(0.0f);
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
var u_o: vec2f = u_hash22((u_nCell + u_g));
var u_r: vec2f = (((u_g + 0.18f) + (0.64f * u_o)) - u_fCell);
var u_d2: f32 = dot(u_r, u_r);
if ((u_d2 < u_md1)) {
{
u_md2 = u_md1;
u_md1 = u_d2;
u_mr1 = u_r;
u_bestCell = (u_nCell + u_g);
}
} else {
if ((u_d2 < u_md2)) {
{
u_md2 = u_d2;
}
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
var u_edgeDist: f32 = (sqrt(max(u_md2, 0.0f)) - sqrt(max(u_md1, 0.0f)));
var u_vorFurrow: f32 = (1.0f - st__smoothstep_f32(0.0f, 0.16f, u_edgeDist));
var u_totalFurrow: f32 = u_sat(max(u_furrowLine, (u_vorFurrow * 0.88f)));
var u_islandPillow: f32 = (st__smoothstep_f32(0.0f, 0.42f, u_edgeDist) * (1.0f - (0.35f * u_totalFurrow)));
var u_cellHash: f32 = u_hash12(u_bestCell);
var u_pp: vec2f = (u_p * 3.1f);
var u_pn: vec2f = floor(u_pp);
var u_pf: vec2f = (u_pp - u_pn);
var u_poreD: f32 = 8.0f;
var u_poreRnd: f32 = 0.0f;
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
var u_o: vec2f = u_hash22(((u_pn + u_g) + vec2f(41.2f, 19.7f)));
var u_r: vec2f = (((u_g + 0.16f) + (0.68f * u_o)) - u_pf);
var u_d: f32 = length(u_r);
if ((u_d < u_poreD)) {
{
u_poreD = u_d;
u_poreRnd = u_hash12(((u_pn + u_g) + vec2f(7.3f, 13.1f)));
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
var u_hasPore: f32 = st__smoothstep_f32(0.28f, 0.38f, u_poreRnd);
var u_poreRad: f32 = (mix(0.095f, 0.145f, u_open) * (0.78f + (0.44f * fract((u_poreRnd * 7.13f)))));
var u_poreNorm: f32 = (u_poreD / max(u_poreRad, 1e-4f));
var u_poreCup: f32 = (u_hasPore * exp((((-1.85f) * u_poreNorm) * u_poreNorm)));
var u_rimRing: f32 = ((u_hasPore * exp(((-3.4f) * u_sq((u_poreNorm - 1.38f))))) * mix(0.32f, 0.95f, u_open));
var u_gooseMound: f32 = (((u_hasPore * exp((((-1.15f) * u_poreD) * u_poreD))) * u_open) * 0.0085f);
var u_disp: f32 = 0.0f;
u_disp = (u_disp + ((0.0068f * u_islandPillow) * (0.82f + (0.36f * u_cellHash))));
u_disp = (u_disp - (0.0155f * u_totalFurrow));
u_disp = (u_disp - ((0.0320f * u_poreCup) * (1.0f + (0.25f * u_open))));
u_disp = (u_disp + ((0.0048f * u_rimRing) + u_gooseMound));
return vec4f(u_disp, u_totalFurrow, u_poreCup, u_cellHash);
}
fn u_vellusHairsSDF(st__a0: vec3f, st__a1: f32, st__a2: f32) -> f32 {
var u_p: vec3f = st__a0;
var u_domeY: f32 = st__a1;
var u_open: f32 = st__a2;
var u_wUV: vec2f = (u_rot2(0.31f) * (u_p).xz);
var u_warp: vec2f = (vec2f((u_vnoise(((u_wUV * 2.2f) + vec2f(3.1f, 7.4f))) - 0.5f), (u_vnoise(((u_wUV * 2.2f) + vec2f(11.7f, 2.9f))) - 0.5f)) * 0.14f);
var u_q: vec2f = ((u_wUV + u_warp) * 3.1f);
var u_pn: vec2f = floor(u_q);
var u_invRot: mat2x2f = u_rot2((-0.31f));
var u_dMin: f32 = 1e4f;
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
var u_cell: vec2f = (u_pn + vec2f(f32(u_i), f32(u_j)));
var u_poreRnd: f32 = u_hash12((u_cell + vec2f(7.3f, 13.1f)));
if ((u_poreRnd < 0.34f)) {
continue;
}
var u_o: vec2f = u_hash22((u_cell + vec2f(41.2f, 19.7f)));
var u_poreQ: vec2f = (((u_cell + 0.16f) + (0.68f * u_o)) / 3.1f);
var u_poreXZ: vec2f = (u_invRot * (u_poreQ - u_warp));
if (((abs((u_poreXZ).x) > 0.90f) | (abs((u_poreXZ).y) > 0.63f))) {
continue;
}
var u_dXZ: vec2f = ((u_p).xz - u_poreXZ);
if ((dot(u_dXZ, u_dXZ) > 0.065f)) {
continue;
}
var u_baseY: f32 = (u_swatchDome(u_poreXZ) - 0.024f);
var u_g: vec2f = u_swatchDomeGrad(u_poreXZ);
var u_nSurf: vec3f = normalize(vec3f((-(u_g).x), 1.0f, (-(u_g).y)));
var u_ang: f32 = ((-0.31f) + (0.45f * (fract((u_poreRnd * 13.7f)) - 0.5f)));
var u_flowDir: vec3f = normalize(vec3f(cos(u_ang), 0.0f, sin(u_ang)));
u_flowDir = normalize((u_flowDir - (u_nSurf * dot(u_flowDir, u_nSurf))));
var u_hLen: f32 = ((0.095f + (0.065f * fract((u_poreRnd * 29.3f)))) * (1.0f + (0.12f * u_open)));
var u_lift: f32 = (mix(0.46f, 0.72f, u_open) + (0.14f * (fract((u_poreRnd * 5.9f)) - 0.5f)));
var u_p0: vec3f = vec3f((u_poreXZ).x, u_baseY, (u_poreXZ).y);
var u_pMid: vec3f = (u_p0 + ((u_hLen * 0.52f) * normalize((u_flowDir + (u_nSurf * (u_lift + 0.18f))))));
var u_pTip: vec3f = (u_p0 + (u_hLen * normalize((u_flowDir + (u_nSurf * u_lift)))));
var u_rBase: f32 = 0.0044f;
var u_rMid: f32 = 0.0030f;
var u_rTip: f32 = 0.0014f;
var u_dSeg1: f32 = u_sdTaperedCapsule(u_p, u_p0, u_pMid, u_rBase, u_rMid);
var u_dSeg2: f32 = u_sdTaperedCapsule(u_p, u_pMid, u_pTip, u_rMid, u_rTip);
u_dMin = min(u_dMin, min(u_dSeg1, u_dSeg2));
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
return u_dMin;
}
fn u_sdRoundBox2(st__a0: vec2f, st__a1: vec2f, st__a2: f32) -> f32 {
var u_p: vec2f = st__a0;
var u_b: vec2f = st__a1;
var u_r: f32 = st__a2;
var u_q: vec2f = ((abs(u_p) - u_b) + vec2f(u_r));
return ((length(max(u_q, vec2f(0.0f))) + min(max((u_q).x, (u_q).y), 0.0f)) - u_r);
}
fn u_mapScene(st__a0: vec3f) -> vec2f {
var u_p: vec3f = st__a0;
var u_domeY: f32 = u_swatchDome((u_p).xz);
var u_dPlan: f32 = u_sdRoundBox2((u_p).xz, vec2f(1.02f, 0.74f), 0.14f);
var u_dTop: f32 = ((u_p).y - u_domeY);
var u_dBot: f32 = ((-(u_p).y) + 0.004f);
var u_bevelR: f32 = 0.048f;
var u_dWalls: f32 = u_dPlan;
u_dWalls = (u_dWalls + (0.08f * u_sat(((u_p).y / max(u_domeY, 0.1f)))));
var u_wTopWall: vec2f = max(vec2f((u_dTop + u_bevelR), (u_dWalls + u_bevelR)), vec2f(0.0f));
var u_dSwatchBase: f32 = ((length(u_wTopWall) + min(max((u_dTop + u_bevelR), (u_dWalls + u_bevelR)), 0.0f)) - u_bevelR);
u_dSwatchBase = max(u_dSwatchBase, u_dBot);
var u_topMask: f32 = (st__smoothstep_f32((-0.08f), (-0.005f), (-u_dWalls)) * st__smoothstep_f32(0.16f, 0.03f, abs(u_dTop)));
var u_dSwatch: f32 = u_dSwatchBase;
if ((u_topMask > 0.001f)) {
{
var u_rel: vec4f = u_skinRelief((u_p).xz);
u_dSwatch = (u_dSwatchBase - ((u_rel).x * u_topMask));
}
}
var u_matId: f32 = select(1.0f, 2.0f, ((u_dWalls > (u_dTop + 0.006f)) & ((u_p).y < (u_domeY - 0.032f))));
var u_res: vec2f = vec2f((u_dSwatch * 0.68f), u_matId);
var u_hairLB: f32 = max((u_dWalls + 0.04f), max(((u_domeY - 0.05f) - (u_p).y), ((u_p).y - (u_domeY + 0.17f))));
if ((u_hairLB < (u_res).x)) {
{
var u_dHair: f32 = (u_vellusHairsSDF(u_p, u_domeY, u_stateOpen()) * 0.85f);
if ((u_dHair < (u_res).x)) {
{
u_res = vec2f(u_dHair, 3.0f);
}
}
}
}
return u_res;
}
fn u_mapDist(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
return (u_mapScene(u_p)).x;
}
fn u_calcNormal(st__a0: vec3f, st__a1: f32) -> vec3f {
var u_p: vec3f = st__a0;
var u_t: f32 = st__a1;
var u_eps: f32 = max(0.00055f, (0.00028f * u_t));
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
var u_hitEps: f32 = max(0.00035f, (0.00022f * u_t));
if (((u_h).x < u_hitEps)) {
{
return vec2f(u_t, (u_h).y);
}
}
u_t = (u_t + max(0.00035f, (u_h).x));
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
var u_t: f32 = 0.012f;
var u_res: f32 = 1.0f;
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 36i))) { break; }
{
{
var u_h: f32 = u_mapDist((u_p + (u_l * u_t)));
u_res = min(u_res, min(max(((6.5f * u_h) / max(u_t, 1e-4f)), 0.04f), 1.0f));
if ((u_res < 0.045f)) {
break;
}
u_t = (u_t + min(max((u_h * 0.85f), 0.008f), 0.16f));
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
var u_h: f32 = (0.014f * f32((u_i * u_i)));
var u_d: f32 = u_mapDist((u_p + (u_n * u_h)));
u_ao = (u_ao - ((max(0.0f, (u_h - u_d)) / max(u_h, 1e-4f)) * (0.24f / f32(u_i))));
}
}
continuing {
u_i = (u_i + 1i);
}
}
}
return min(max(u_ao, 0.15f), 1.0f);
}
fn u_groundContactShadow(st__a0: vec3f, st__a1: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_keyDir: vec3f = st__a1;
var u_shift: vec2f = ((-(u_keyDir).xz) * 0.11f);
var u_d0: f32 = u_sdRoundBox2((u_p).xz, vec2f(1.01f, 0.73f), 0.14f);
var u_d1: f32 = u_sdRoundBox2(((u_p).xz - u_shift), vec2f(1.03f, 0.75f), 0.15f);
var u_contact: f32 = st__smoothstep_f32((-0.04f), 0.09f, u_d0);
var u_castSoft: f32 = st__smoothstep_f32((-0.08f), 0.42f, u_d1);
return ((0.22f + (0.78f * u_contact)) * (0.58f + (0.42f * u_castSoft)));
}
fn u_studioSky(st__a0: vec3f, st__a1: vec3f, st__a2: f32) -> vec3f {
var u_d: vec3f = st__a0;
var u_p: vec3f = st__a1;
var u_rough: f32 = st__a2;
var u_neutral: f32 = select(0.0f, 1.0f, (u_uLightMode == 1i));
var u_baseLow: vec3f = mix(vec3f(0.032f, 0.036f, 0.044f), vec3f(0.040f), vec3f(u_neutral));
var u_baseHigh: vec3f = mix(vec3f(0.22f, 0.25f, 0.29f), vec3f(0.26f), vec3f(u_neutral));
var u_c: vec3f = mix(u_baseLow, u_baseHigh, vec3f(st__smoothstep_f32((-0.20f), 0.85f, (u_d).y)));
var u_a: vec3f = normalize((u_d + vec3f((0.06f * (u_p).x), (0.02f * (u_p).y), (0.07f * (u_p).z))));
var u_uv: vec2f = ((u_a).xz / max(0.16f, (u_a).y));
var u_blur: f32 = (0.08f + (u_rough * 0.85f));
var u_above: f32 = st__smoothstep_f32(0.04f, 0.24f, (u_a).y);
var u_keyPanel: f32 = (1.0f - st__smoothstep_f32((-u_blur), u_blur, max((abs(((u_uv).x + 0.52f)) - 0.62f), (abs(((u_uv).y + 0.28f)) - 0.78f))));
var u_rimStrip: f32 = (1.0f - st__smoothstep_f32((-u_blur), u_blur, max((abs(((u_uv).x - 1.35f)) - 0.19f), (abs(((u_uv).y - 0.25f)) - 1.45f))));
var u_negFlag: f32 = (1.0f - st__smoothstep_f32((-u_blur), u_blur, max((abs(((u_uv).y - 1.55f)) - 0.26f), (abs((u_uv).x) - 1.65f))));
var u_az: f32 = atan2((u_a).z, ((u_a).x + 1e-7f));
var u_sideWindow: f32 = ((exp((-u_sq(((u_az + 0.92f) / (0.11f + (u_rough * 0.52f)))))) * st__smoothstep_f32((-0.55f), (-0.10f), (u_a).y)) * (1.0f - st__smoothstep_f32(0.42f, 0.78f, (u_a).y)));
var u_keyCol: vec3f = mix(vec3f(1.85f, 1.74f, 1.60f), vec3f(1.75f), vec3f(u_neutral));
var u_rimCol: vec3f = mix(vec3f(1.25f, 1.48f, 1.80f), vec3f(1.45f), vec3f(u_neutral));
var u_winCol: vec3f = mix(vec3f(1.15f, 1.24f, 1.35f), vec3f(1.20f), vec3f(u_neutral));
if ((u_uLightMode == 2i)) {
{
u_keyPanel = (u_keyPanel * 0.22f);
u_sideWindow = (u_sideWindow * 2.4f);
}
} else {
if ((u_uLightMode == 3i)) {
{
u_keyPanel = (u_keyPanel * 0.18f);
u_rimStrip = (u_rimStrip * 2.1f);
u_c = (u_c * 0.45f);
}
}
}
u_c = (u_c + ((u_winCol * u_sideWindow) * 0.65f));
return ((u_c * (1.0f - ((0.78f * u_negFlag) * u_above))) + (u_above * ((u_keyCol * u_keyPanel) + (u_rimCol * u_rimStrip))));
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
var u_a2: f32 = max(0.008f, pow(max(u_rough, 0.05f), 4.0f));
var u_denom: f32 = (u_PI * u_sq((((u_ndh * u_ndh) * (u_a2 - 1.0f)) + 1.0f)));
return min(4.0f, (((u_a2 / max(u_denom, 1e-5f)) * u_ndl) / max(((4.0f * (u_ndl + 0.14f)) * (u_ndv + 0.14f)), 1e-4f)));
}
fn u_getLightRig(st__a0: vec3f, u_keyDir: ptr<function, vec3f>, u_keyCol: ptr<function, vec3f>, u_fillDir: ptr<function, vec3f>, u_fillCol: ptr<function, vec3f>, u_rimDir: ptr<function, vec3f>, u_rimCol: ptr<function, vec3f>) {
var u_p: vec3f = st__a0;
if ((u_uLightMode == 1i)) {
{
(*u_keyDir) = normalize((vec3f((-2.3f), 3.6f, 2.0f) - (u_p * 0.2f)));
(*u_keyCol) = vec3f(1.25f);
(*u_fillDir) = normalize(vec3f(2.8f, 1.8f, 0.8f));
(*u_fillCol) = vec3f(0.32f);
(*u_rimDir) = normalize(vec3f(0.6f, 1.9f, (-2.9f)));
(*u_rimCol) = vec3f(0.45f);
}
} else {
if ((u_uLightMode == 2i)) {
{
(*u_keyDir) = normalize(vec3f((-3.8f), 0.82f, 0.55f));
(*u_keyCol) = vec3f(1.65f, 1.50f, 1.32f);
(*u_fillDir) = normalize(vec3f(2.4f, 1.1f, 1.4f));
(*u_fillCol) = vec3f(0.14f, 0.17f, 0.22f);
(*u_rimDir) = normalize(vec3f(1.2f, 0.9f, (-2.8f)));
(*u_rimCol) = vec3f(0.30f, 0.36f, 0.44f);
}
} else {
if ((u_uLightMode == 3i)) {
{
(*u_keyDir) = normalize(vec3f((-1.1f), 1.35f, (-3.4f)));
(*u_keyCol) = vec3f(1.95f, 1.62f, 1.35f);
(*u_fillDir) = normalize(vec3f((-1.8f), 2.2f, 2.4f));
(*u_fillCol) = vec3f(0.16f, 0.19f, 0.24f);
(*u_rimDir) = normalize(vec3f(2.4f, 1.1f, (-2.5f)));
(*u_rimCol) = vec3f(1.10f, 1.25f, 1.45f);
}
} else {
{
(*u_keyDir) = normalize((vec3f((-2.3f), 3.4f, 2.1f) - (u_p * 0.2f)));
(*u_keyCol) = vec3f(1.32f, 1.22f, 1.10f);
(*u_fillDir) = normalize(vec3f(2.8f, 1.7f, 0.7f));
(*u_fillCol) = vec3f(0.28f, 0.35f, 0.44f);
(*u_rimDir) = normalize(vec3f(0.7f, 1.8f, (-3.0f)));
(*u_rimCol) = vec3f(0.55f, 0.62f, 0.72f);
}
}
}
}
}
fn u_shadeSkin(st__a0: vec3f, st__a1: vec3f, st__a2: vec3f, st__a3: f32, st__a4: f32) -> vec3f {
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
var u_sh: f32 = u_softShadow((u_p + (u_n * 0.0028f)), u_keyDir, 2.6f);
var u_ao: f32 = u_calcAO(u_p, u_n);
var u_rel: vec4f = u_skinRelief((u_p).xz);
var u_furrow: f32 = (u_rel).y;
var u_pore: f32 = (u_rel).z;
var u_cellHash: f32 = (u_rel).w;
var u_open: f32 = u_stateOpen();
var u_mUV: vec2f = (u_rot2(0.31f) * (u_p).xz);
var u_microPhase1: f32 = (((u_mUV).x * 58.0f) + (1.8f * u_vnoise((u_mUV * 12.0f))));
var u_microPhase2: f32 = (((((u_mUV).x * 0.6f) + ((u_mUV).y * 0.8f)) * 74.0f) + (1.5f * u_vnoise(((u_mUV * 15.0f) + 4.1f))));
var u_fw1: f32 = min(fwidth(u_microPhase1), 8.0f);
var u_fw2: f32 = min(fwidth(u_microPhase2), 8.0f);
var u_res1: f32 = (1.0f - st__smoothstep_f32(0.65f, 2.4f, u_fw1));
var u_res2: f32 = (1.0f - st__smoothstep_f32(0.65f, 2.4f, u_fw2));
var u_microStriation: f32 = (((0.55f * u_res1) * sin(u_microPhase1)) + ((0.45f * u_res2) * sin(u_microPhase2)));
if ((u_matId < 1.5f)) {
{
var u_t1: vec3f = normalize(cross(u_n, (vec3f(0.0f, 0.0f, 1.0f) + st__rt_vec3f(vec3f(0.01f, 0.0f, 0.0f)))));
var u_t2: vec3f = cross(u_n, u_t1);
var u_microAmp: f32 = ((0.055f * (1.0f - (0.6f * u_furrow))) * (1.0f - (0.7f * u_pore)));
var u_dMicroU: f32 = (u_res1 * cos(u_microPhase1));
var u_dMicroV: f32 = (u_res2 * cos(u_microPhase2));
u_n = normalize((u_n + (u_microAmp * ((u_dMicroU * u_t1) + (u_dMicroV * u_t2)))));
}
}
var u_albedo: vec3f;
var u_roughSebum: f32;
var u_roughBroad: f32;
var u_sebumWeight: f32;
var u_sssTint: vec3f;
if ((u_matId > 2.5f)) {
{
u_albedo = vec3f(0.32f, 0.25f, 0.19f);
u_roughSebum = 0.28f;
u_roughBroad = 0.55f;
u_sebumWeight = 0.55f;
u_sssTint = vec3f(0.75f, 0.58f, 0.42f);
}
} else {
if ((u_matId > 1.5f)) {
{
var u_domeY: f32 = u_swatchDome((u_p).xz);
var u_depthBelow: f32 = u_sat(((u_domeY - (u_p).y) / max(u_domeY, 0.1f)));
var u_lobule: f32 = u_fbm2((((u_p).xz * 14.0f) + ((u_p).y * 18.0f)));
var u_epiCol: vec3f = vec3f(0.62f, 0.42f, 0.32f);
var u_dermCol: vec3f = (vec3f(0.58f, 0.28f, 0.24f) * (0.90f + (0.20f * u_lobule)));
var u_fatCol: vec3f = (vec3f(0.72f, 0.58f, 0.34f) * (0.86f + (0.28f * st__smoothstep_f32(0.3f, 0.75f, u_lobule))));
u_albedo = mix(u_epiCol, u_dermCol, vec3f(st__smoothstep_f32(0.06f, 0.18f, u_depthBelow)));
u_albedo = mix(u_albedo, u_fatCol, vec3f(st__smoothstep_f32(0.42f, 0.62f, u_depthBelow)));
u_roughSebum = 0.32f;
u_roughBroad = 0.62f;
u_sebumWeight = 0.35f;
u_sssTint = vec3f(0.95f, 0.34f, 0.20f);
}
} else {
{
var u_mottleMel: f32 = u_fbm2((((u_p).xz * 2.8f) + vec2f(1.4f, 5.2f)));
var u_mottleHem: f32 = u_fbm2((((u_p).xz * 4.5f) + vec2f(9.1f, 2.3f)));
var u_skinBase: vec3f = vec3f(0.69f, 0.47f, 0.36f);
u_skinBase = (u_skinBase * mix(vec3f(0.92f, 0.87f, 0.83f), vec3f(1.06f, 1.03f, 0.99f), vec3f(u_mottleMel)));
u_skinBase = mix(u_skinBase, vec3f(0.72f, 0.39f, 0.31f), vec3f((0.18f * st__smoothstep_f32(0.35f, 0.75f, u_mottleHem))));
u_skinBase = (u_skinBase * ((0.95f + (0.08f * u_cellHash)) + (0.025f * u_microStriation)));
u_albedo = mix(u_skinBase, (u_skinBase * vec3f(0.72f, 0.62f, 0.56f)), vec3f((0.52f * u_furrow)));
u_albedo = mix(u_albedo, vec3f(0.24f, 0.14f, 0.11f), vec3f((0.72f * u_pore)));
u_roughSebum = ((mix(0.20f, 0.15f, u_open) + (0.12f * u_furrow)) + (0.18f * u_pore));
u_roughBroad = (0.54f + (0.10f * u_furrow));
u_sebumWeight = ((mix(0.62f, 0.88f, u_open) * (1.0f - (0.65f * u_furrow))) * (1.0f - (0.85f * u_pore)));
u_sssTint = vec3f(1.00f, 0.34f, 0.18f);
}
}
}
if ((u_uLightMode == 1i)) {
{
u_albedo = ((vec3f(0.46f) * (1.0f - (0.18f * u_furrow))) * (1.0f - (0.32f * u_pore)));
u_sssTint = vec3f(0.35f);
}
}
var u_ndl: f32 = dot(u_n, u_keyDir);
var u_ndlClamped: f32 = max(u_ndl, 0.0f);
var u_wrap: vec3f = select(vec3f(0.48f, 0.24f, 0.14f), vec3f(0.18f), (u_uLightMode == 1i));
var u_diffKey: vec3f = max(vec3f(0.0f), ((u_ndl + u_wrap) / (1.0f + u_wrap)));
var u_shRGB: vec3f = mix(vec3f(u_sh), pow(vec3f(max(u_sh, 0.01f)), vec3f(0.62f, 0.88f, 1.04f)), vec3f(select(0.72f, 0.0f, (u_uLightMode == 1i))));
var u_sssDist1: f32 = u_mapDist((u_p + (u_keyDir * 0.045f)));
var u_sssDist2: f32 = u_mapDist((u_p + (u_keyDir * 0.110f)));
var u_thinness: f32 = u_sat((((u_sssDist1 / 0.045f) * 0.5f) + ((u_sssDist2 / 0.110f) * 0.5f)));
var u_backLit: f32 = pow(max(u_sat(dot(u_v, ((-u_keyDir) + (u_n * 0.45f)))), 1e-5f), 3.0f);
var u_sssGlow: vec3f = ((u_sssTint * u_keyCol) * (((0.14f * (1.0f - u_ndlClamped)) * u_shRGB) + ((0.38f * u_backLit) * u_thinness)));
if ((u_uLightMode == 3i)) {
{
u_sssGlow = (u_sssGlow * 2.4f);
}
}
var u_ndFill: f32 = max(((dot(u_n, u_fillDir) * 0.5f) + 0.5f), 0.0f);
var u_ndRim: f32 = max(dot(u_n, u_rimDir), 0.0f);
var u_hemiAmb: vec3f = mix(vec3f(0.06f, 0.055f, 0.06f), vec3f(0.16f, 0.17f, 0.185f), vec3f((0.5f + (0.5f * (u_n).y))));
if ((u_uLightMode == 3i)) {
u_hemiAmb = (u_hemiAmb * 0.45f);
}
var u_diffuse: vec3f = ((u_albedo * ((((((u_keyCol * u_diffKey) * u_shRGB) * 0.92f) + ((u_fillCol * u_ndFill) * 0.55f)) + ((u_rimCol * u_ndRim) * 0.35f)) + u_hemiAmb)) + (u_albedo * u_sssGlow));
var u_cosI: f32 = u_sat(dot(u_n, u_v));
var u_fresnel: f32 = (0.028f + (0.972f * pow(max((1.0f - u_cosI), 1e-5f), 5.0f)));
var u_sheen: f32 = (pow(max((1.0f - u_cosI), 1e-5f), 3.8f) * (0.16f + (0.12f * (1.0f - u_furrow))));
var u_refl: vec3f = reflect(u_rd, u_n);
var u_envTight: vec3f = u_studioSky(u_refl, u_p, u_roughSebum);
var u_envBroad: vec3f = u_studioSky(u_refl, u_p, u_roughBroad);
var u_specKeyTight: f32 = (u_ggxSpec(u_n, u_v, u_keyDir, u_roughSebum) * u_sh);
var u_specKeyBroad: f32 = (u_ggxSpec(u_n, u_v, u_keyDir, u_roughBroad) * u_sh);
var u_specFill: f32 = u_ggxSpec(u_n, u_v, u_fillDir, u_roughBroad);
var u_specRim: f32 = u_ggxSpec(u_n, u_v, u_rimDir, u_roughSebum);
var u_specDirect: vec3f = (((u_keyCol * (((u_sebumWeight * u_specKeyTight) * 0.65f) + (u_specKeyBroad * 0.35f))) + ((u_fillCol * u_specFill) * 0.45f)) + ((u_rimCol * u_specRim) * select(0.55f, 1.45f, (u_uLightMode == 3i))));
var u_specEnv: vec3f = (mix(u_envBroad, u_envTight, vec3f((u_sebumWeight * 0.72f))) * (0.45f + (0.55f * u_sh)));
var u_hairRim: vec3f = select(vec3f(0.0f), (((u_keyCol + u_rimCol) * pow(max((1.0f - u_cosI), 1e-5f), 2.2f)) * select(0.35f, 0.95f, (u_uLightMode == 3i))), (u_matId > 2.5f));
var u_col: vec3f = ((((u_ao * u_diffuse) + (u_fresnel * ((u_specEnv * 0.68f) + u_specDirect))) + (u_sheen * ((u_rimCol * 0.28f) + ((u_keyCol * 0.10f) * u_sh)))) + u_hairRim);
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
var u_baseCol: vec3f = select((vec3f(0.20f, 0.21f, 0.23f) * (1.0f + (0.018f * u_grain))), (vec3f(0.24f) * (1.0f + (0.015f * u_grain))), (u_uLightMode == 1i));
var u_contact: f32 = u_groundContactShadow(u_p, u_keyDir);
var u_raySh: f32 = u_softShadow((u_p + vec3f(0.0f, 0.004f, 0.0f)), u_keyDir, 2.8f);
var u_sh: f32 = min(u_contact, (0.28f + (0.72f * u_raySh)));
var u_r2: f32 = dot(((u_p).xz - vec2f((-0.18f), 0.12f)), ((u_p).xz - vec2f((-0.18f), 0.12f)));
var u_pool: f32 = (0.46f + (0.62f * exp(((-0.18f) * u_r2))));
var u_n: vec3f = vec3f(0.0f, 1.0f, 0.0f);
var u_spec: f32 = ((u_ggxSpec(u_n, (-u_rd), u_keyDir, 0.58f) * u_sh) * 0.12f);
var u_env: vec3f = ((u_studioSky(reflect(u_rd, u_n), u_p, 0.65f) * 0.035f) * u_sh);
var u_col: vec3f = (((((u_baseCol * (0.28f + (0.72f * u_sh))) * u_pool) * select(1.0f, 0.55f, (u_uLightMode == 3i))) + (u_keyCol * u_spec)) + u_env);
var u_fog: f32 = st__smoothstep_f32(5.5f, 16.0f, length((u_p).xz));
var u_bg: vec3f = select(vec3f(0.075f, 0.082f, 0.095f), vec3f(0.10f), (u_uLightMode == 1i));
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
u_eye = vec3f(0.28f, 1.32f, 0.96f);
u_at = vec3f(0.04f, 0.48f, (-0.02f));
u_focal = 3.85f;
}
} else {
{
u_eye = vec3f(0.55f, 2.38f, 2.48f);
u_at = vec3f((-0.02f), 0.28f, 0.02f);
u_focal = 2.65f;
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
return select(vec3f(0.075f, 0.082f, 0.095f), vec3f(0.10f), (u_uLightMode == 1i));
}
}
var u_gp: vec3f = (u_eye + (u_rd * u_groundT));
return u_shadeBench(u_gp, u_rd);
}
}
var u_p: vec3f = (u_eye + (u_rd * (u_hit).x));
var u_n: vec3f = u_calcNormal(u_p, (u_hit).x);
return u_shadeSkin(u_p, u_n, u_rd, (u_hit).x, (u_hit).y);
}
fn u_main() {
var u_c0: vec3f = u_render(vec2f((-0.24f), 0.18f));
var u_c1: vec3f = u_render(vec2f(0.24f, (-0.18f)));
var u_linear: vec3f = max(vec3f(0.0f), (0.5f * (u_c0 + u_c1)));
var u_expScale: f32 = select(0.90f, 1.04f, ((u_uLightMode == 2i) | (u_uLightMode == 3i)));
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
