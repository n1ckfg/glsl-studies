// Ported from metals/lib/05_sand_cast_iron_stipple_and_parting_line.glsl with glsl-to-wgsl (naga-backed)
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
struct t_Material {
  u_baseColor: vec3f,
  u_metallic: f32,
  u_roughness: f32,
  u_N: vec3f,
}
struct st__Out {
  @location(0) u_fragColor: vec4f,
}
fn st__smoothstep_f32(a: f32, b: f32, x: f32) -> f32 { let up = select(x >= a, x <= a, (bitcast<u32>(b) & ~bitcast<u32>(a) & u32(0x80000000u)) != u32(0u)); let t = select(clamp((x - a) / (b - a), f32(0.0f), f32(1.0f)), select(f32(0.0f), f32(1.0f), up), a == b); return t * t * (3.0f - 2.0f * t); }
fn st__rt_f32(x: f32) -> f32 { return x; }
fn u_saturate(st__a0: f32) -> f32 {
var u_x: f32 = st__a0;
return min(max(u_x, 0.0f), 1.0f);
}
fn u_saturate3(st__a0: vec3f) -> vec3f {
var u_x: vec3f = st__a0;
return min(max(u_x, vec3f(0.0f)), vec3f(1.0f));
}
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
fn u_vnoise3(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_i: vec3f = floor(u_p);
var u_f: vec3f = fract(u_p);
u_f = ((u_f * u_f) * (3.0f - (2.0f * u_f)));
var u_n000: f32 = u_hash13((u_i + vec3f(0.0f, 0.0f, 0.0f)));
var u_n100: f32 = u_hash13((u_i + vec3f(1.0f, 0.0f, 0.0f)));
var u_n010: f32 = u_hash13((u_i + vec3f(0.0f, 1.0f, 0.0f)));
var u_n110: f32 = u_hash13((u_i + vec3f(1.0f, 1.0f, 0.0f)));
var u_n001: f32 = u_hash13((u_i + vec3f(0.0f, 0.0f, 1.0f)));
var u_n101: f32 = u_hash13((u_i + vec3f(1.0f, 0.0f, 1.0f)));
var u_n011: f32 = u_hash13((u_i + vec3f(0.0f, 1.0f, 1.0f)));
var u_n111: f32 = u_hash13((u_i + vec3f(1.0f, 1.0f, 1.0f)));
var u_nx00: f32 = mix(u_n000, u_n100, (u_f).x);
var u_nx10: f32 = mix(u_n010, u_n110, (u_f).x);
var u_nx01: f32 = mix(u_n001, u_n101, (u_f).x);
var u_nx11: f32 = mix(u_n011, u_n111, (u_f).x);
var u_nxy0: f32 = mix(u_nx00, u_nx10, (u_f).y);
var u_nxy1: f32 = mix(u_nx01, u_nx11, (u_f).y);
return mix(u_nxy0, u_nxy1, (u_f).z);
}
fn u_fbm3(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_v: f32 = 0.0f;
var u_a: f32 = 0.5f;
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 4i))) { break; }
{
{
u_v = (u_v + (u_a * u_vnoise3(u_p)));
u_p = ((u_p * 2.03f) + vec3f(17.1f, 31.7f, 11.3f));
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
fn u_sandVoronoi3(st__a0: vec3f) -> vec2f {
var u_p: vec3f = st__a0;
var u_n: vec3f = floor(u_p);
var u_f: vec3f = fract(u_p);
var u_md1: f32 = 8.0f;
var u_md2: f32 = 8.0f;
{
var u_k: i32 = (-1i);
loop {
if (!((u_k <= 1i))) { break; }
{
{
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
var u_g: vec3f = vec3f(f32(u_i), f32(u_j), f32(u_k));
var u_o: vec3f = u_hash33((u_n + u_g));
var u_r: vec3f = ((u_g + u_o) - u_f);
var u_d: f32 = dot(u_r, u_r);
if ((u_d < u_md1)) {
{
u_md2 = u_md1;
u_md1 = u_d;
}
} else {
if ((u_d < u_md2)) {
{
u_md2 = u_d;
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
}
}
continuing {
u_k = (u_k + 1i);
}
}
}
return vec2f(sqrt(u_md1), sqrt(u_md2));
}
fn u_smin(st__a0: f32, st__a1: f32, st__a2: f32) -> f32 {
var u_a: f32 = st__a0;
var u_b: f32 = st__a1;
var u_k: f32 = st__a2;
var u_h: f32 = (max((u_k - abs((u_a - u_b))), 0.0f) / u_k);
return (min(u_a, u_b) - (((u_h * u_h) * u_k) * 0.25f));
}
fn u_smax(st__a0: f32, st__a1: f32, st__a2: f32) -> f32 {
var u_a: f32 = st__a0;
var u_b: f32 = st__a1;
var u_k: f32 = st__a2;
return (-u_smin((-u_a), (-u_b), u_k));
}
fn u_sdCylinderY(st__a0: vec3f, st__a1: f32, st__a2: f32) -> f32 {
var u_p: vec3f = st__a0;
var u_r: f32 = st__a1;
var u_h: f32 = st__a2;
var u_d: vec2f = (abs(vec2f(length((u_p).xz), (u_p).y)) - vec2f(u_r, u_h));
return (min(max((u_d).x, (u_d).y), 0.0f) + length(max(u_d, vec2f(0.0f))));
}
fn u_sdCappedCylinderChamfer(st__a0: vec3f, st__a1: f32, st__a2: f32, st__a3: f32) -> f32 {
var u_p: vec3f = st__a0;
var u_r: f32 = st__a1;
var u_h: f32 = st__a2;
var u_c: f32 = st__a3;
var u_dr: f32 = (length((u_p).xz) - u_r);
var u_dy: f32 = (abs((u_p).y) - u_h);
var u_dBox: f32 = (min(max(u_dr, u_dy), 0.0f) + length(max(vec2f(u_dr, u_dy), vec2f(0.0f))));
var u_dCham: f32 = (((u_dr + u_dy) + u_c) * 0.70710678f);
return max(u_dBox, u_dCham);
}
fn u_sdRoundBox(st__a0: vec3f, st__a1: vec3f, st__a2: f32) -> f32 {
var u_p: vec3f = st__a0;
var u_b: vec3f = st__a1;
var u_r: f32 = st__a2;
var u_q: vec3f = (abs(u_p) - u_b);
return ((length(max(u_q, vec3f(0.0f))) + min(max((u_q).x, max((u_q).y, (u_q).z)), 0.0f)) - u_r);
}
fn u_sdStadiumY(st__a0: vec3f, st__a1: f32, st__a2: f32, st__a3: f32, st__a4: f32) -> f32 {
var u_p: vec3f = st__a0;
var u_halfLen: f32 = st__a1;
var u_radius: f32 = st__a2;
var u_halfH: f32 = st__a3;
var u_bevel: f32 = st__a4;
var u_q: vec2f = (u_p).xz;
u_q.x = (u_q.x - min(max((u_q).x, (-u_halfLen)), u_halfLen));
var u_d2: f32 = (length(u_q) - u_radius);
var u_w: vec2f = vec2f(u_d2, (abs((u_p).y) - u_halfH));
return ((min(max((u_w).x, (u_w).y), 0.0f) + length(max(u_w, vec2f(0.0f)))) - u_bevel);
}
fn u_partingPlaneY(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_ang: f32 = atan2((u_p).z, (u_p).x);
var u_wave: f32 = ((0.008f * sin(((u_ang * 2.0f) + 0.4f))) + (0.005f * sin(((u_ang * 5.0f) - 1.1f))));
return (0.44f + u_wave);
}
fn u_getGrindMask(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_openVal: f32 = u_saturate(u_uOpen);
if ((u_openVal <= 0.001f)) {
return 0.0f;
}
var u_yPart: f32 = u_partingPlaneY(u_p);
var u_dy: f32 = abs(((u_p).y - u_yPart));
var u_angFromFront: f32 = (abs(atan2((u_p).x, (u_p).z)) / u_PI);
var u_sweepEdge: f32 = (u_openVal * 1.18f);
var u_alongSweep: f32 = st__smoothstep_f32((u_sweepEdge + 0.05f), (u_sweepEdge - 0.08f), u_angFromFront);
var u_wobble: f32 = ((u_vnoise3(((u_p * 18.0f) + vec3f(2.3f, 0.0f, 5.1f))) - 0.5f) * 0.012f);
var u_bandHalfW: f32 = (mix(0.018f, 0.042f, u_openVal) + u_wobble);
var u_acrossBand: f32 = st__smoothstep_f32((u_bandHalfW + 0.010f), (u_bandHalfW - 0.008f), u_dy);
var u_rXZ: f32 = length((u_p).xz);
var u_onBody: f32 = (st__smoothstep_f32(0.24f, 0.34f, u_rXZ) * st__smoothstep_f32(0.86f, 0.65f, (u_p).y));
return u_saturate((((u_alongSweep * u_acrossBand) * u_onBody) * st__smoothstep_f32(0.0f, 0.08f, u_openVal)));
}
fn u_mapHeroBase(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_draftBase: f32 = (((u_p).y - 0.12f) * 0.06f);
var u_pBase: vec3f = (u_p - vec3f(0.0f, 0.125f, 0.0f));
var u_dBase: f32 = u_sdStadiumY(u_pBase, 0.66f, (0.44f - u_draftBase), 0.095f, 0.030f);
var u_pEar: vec3f = vec3f((abs((u_p).x) - 0.76f), ((u_p).y - 0.135f), (u_p).z);
var u_dEar: f32 = (u_sdCylinderY(u_pEar, (0.28f - (((u_p).y - 0.13f) * 0.05f)), 0.105f) - 0.025f);
u_dBase = u_smin(u_dBase, u_dEar, 0.06f);
var u_yPart: f32 = u_partingPlaneY(u_p);
var u_copeShift: f32 = st__smoothstep_f32((u_yPart - 0.015f), (u_yPart + 0.015f), (u_p).y);
var u_pBody: vec3f = (u_p - vec3f((0.007f * (u_copeShift - 0.5f)), 0.46f, ((-0.005f) * (u_copeShift - 0.5f))));
var u_draftBody: f32 = (abs(((u_p).y - u_yPart)) * 0.075f);
var u_bodyRad: f32 = (0.515f - u_draftBody);
var u_dBody: f32 = (u_sdCylinderY(u_pBody, u_bodyRad, 0.38f) - 0.032f);
var u_pRib: vec3f = vec3f((abs((u_p).x) - 0.48f), ((u_p).y - 0.36f), (u_p).z);
var u_ribSlope: f32 = ((abs((u_p).x) - 0.35f) * 0.58f);
var u_pRibShaped: vec3f = vec3f((u_pRib).x, ((u_pRib).y + max(u_ribSlope, 0.0f)), (u_pRib).z);
var u_ribThick: f32 = (0.068f - (((u_p).y - 0.30f) * 0.025f));
var u_dRib: f32 = u_sdRoundBox(u_pRibShaped, vec3f(0.24f, 0.25f, u_ribThick), 0.028f);
var u_pButt: vec3f = vec3f((u_p).x, ((u_p).y - 0.27f), (abs((u_p).z) - 0.42f));
var u_buttSlope: f32 = ((abs((u_p).z) - 0.36f) * 0.65f);
var u_dButt: f32 = u_sdRoundBox(vec3f((u_pButt).x, ((u_pButt).y + max(u_buttSlope, 0.0f)), (u_pButt).z), vec3f(0.085f, 0.19f, 0.12f), 0.026f);
var u_dCast: f32 = u_smin(u_dBase, u_dBody, 0.11f);
u_dCast = u_smin(u_dCast, u_dRib, 0.075f);
u_dCast = u_smin(u_dCast, u_dButt, 0.065f);
var u_pTopBoss: vec3f = (u_p - vec3f(0.0f, 0.77f, 0.0f));
var u_dTopBoss: f32 = u_sdCappedCylinderChamfer(u_pTopBoss, 0.465f, 0.11f, 0.022f);
var u_dHero: f32 = u_smin(u_dCast, u_dTopBoss, 0.025f);
var u_dTopCut: f32 = ((u_p).y - 0.880f);
var u_rTop: f32 = length((u_p).xz);
var u_topChamfer: f32 = ((((u_rTop - 0.465f) + ((u_p).y - 0.880f)) + 0.018f) * 0.70710678f);
u_dHero = max(u_dHero, max(u_dTopCut, u_topChamfer));
u_dHero = max(u_dHero, (-(u_p).y));
var u_earPos: vec2f = vec2f((abs((u_p).x) - 0.76f), (u_p).z);
var u_rEar: f32 = length(u_earPos);
var u_dEarSeatCut: f32 = max(((u_p).y - 0.245f), (u_rEar - 0.215f));
var u_dSpotFace: f32 = max((-((u_p).y - 0.245f)), (u_rEar - 0.215f));
var u_dEarCarve: f32 = max((0.245f - (u_p).y), (u_rEar - 0.215f));
u_dHero = max(u_dHero, (-u_dEarCarve));
u_dHero = (u_dHero + (0.0f * (u_dEarSeatCut + u_dSpotFace)));
var u_dCenterBore: f32 = (-(length((u_p).xz) - 0.175f));
var u_dCenterChamfer: f32 = ((-(((length((u_p).xz) - 0.175f) - ((u_p).y - 0.880f)) - 0.020f)) * 0.70710678f);
u_dHero = max(u_dHero, max(u_dCenterBore, u_dCenterChamfer));
var u_dEarHole: f32 = (-(u_rEar - 0.105f));
var u_dEarHoleChamfer: f32 = ((-(((u_rEar - 0.105f) - ((u_p).y - 0.245f)) - 0.012f)) * 0.70710678f);
u_dHero = max(u_dHero, max(u_dEarHole, u_dEarHoleChamfer));
return u_dHero;
}
fn u_getMachinedMask(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_rXZ: f32 = length((u_p).xz);
var u_earPos: vec2f = vec2f((abs((u_p).x) - 0.76f), (u_p).z);
var u_rEar: f32 = length(u_earPos);
var u_topFace: f32 = (st__smoothstep_f32(0.848f, 0.864f, (u_p).y) * st__smoothstep_f32(0.495f, 0.455f, u_rXZ));
var u_centerBore: f32 = st__smoothstep_f32(0.195f, 0.178f, u_rXZ);
var u_earSeat: f32 = ((st__smoothstep_f32(0.228f, 0.205f, u_rEar) * st__smoothstep_f32(0.215f, 0.238f, (u_p).y)) * st__smoothstep_f32(0.28f, 0.25f, (u_p).y));
var u_earBore: f32 = st__smoothstep_f32(0.118f, 0.106f, u_rEar);
return u_saturate(max(max(u_topFace, u_centerBore), max(u_earSeat, u_earBore)));
}
fn u_mapHero(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_d: f32 = u_mapHeroBase(u_p);
if ((u_d > 0.085f)) {
return u_d;
}
var u_machMask: f32 = u_getMachinedMask(u_p);
var u_castMask: f32 = (1.0f - u_machMask);
var u_bottomProtect: f32 = st__smoothstep_f32(0.008f, 0.035f, (u_p).y);
u_castMask = (u_castMask * u_bottomProtect);
if ((u_castMask > 0.001f)) {
{
var u_macroWave: f32 = ((u_vnoise3(((u_p * 8.5f) + vec3f(1.2f, 4.7f, 2.9f))) - 0.5f) * 0.0045f);
var u_vor: vec2f = u_sandVoronoi3((u_p * 68.0f));
var u_pit: f32 = st__smoothstep_f32(0.14f, 0.56f, (u_vor).x);
var u_fineGrain: f32 = (u_vnoise3((u_p * 145.0f)) - 0.5f);
var u_stippleDisp: f32 = ((u_macroWave + ((u_pit - 0.52f) * 0.0048f)) + (u_fineGrain * 0.0014f));
var u_yPart: f32 = u_partingPlaneY(u_p);
var u_dy: f32 = ((u_p).y - u_yPart);
var u_ang: f32 = atan2((u_p).z, (u_p).x);
var u_nRagged1: f32 = u_vnoise3((vec3f((cos(u_ang) * 6.5f), ((u_p).y * 12.0f), (sin(u_ang) * 6.5f)) + (u_p * 8.0f)));
var u_nRagged2: f32 = u_vnoise3(((u_p * 42.0f) + vec3f(9.1f, 3.4f, 7.2f)));
var u_finWidth: f32 = mix(0.011f, 0.023f, u_nRagged1);
var u_finProfile: f32 = exp(((-(u_dy * u_dy)) / (u_finWidth * u_finWidth)));
var u_chipMask: f32 = st__smoothstep_f32(0.12f, 0.38f, ((u_nRagged1 * 0.72f) + (u_nRagged2 * 0.28f)));
var u_finHeight: f32 = (((0.016f + (0.022f * u_nRagged1)) + (0.008f * u_nRagged2)) * u_chipMask);
var u_flashRegion: f32 = (st__smoothstep_f32(0.28f, 0.38f, length((u_p).xz)) * st__smoothstep_f32(0.74f, 0.60f, (u_p).y));
var u_grindMask: f32 = u_getGrindMask(u_p);
var u_groundFin: f32 = (u_finHeight * mix(1.0f, 0.28f, u_grindMask));
var u_flashDisp: f32 = (((-u_finProfile) * u_groundFin) * u_flashRegion);
var u_grindCut: f32 = ((0.0055f * u_grindMask) * u_flashRegion);
u_d = (u_d + (u_castMask * ((u_stippleDisp + u_flashDisp) + u_grindCut)));
}
}
u_d = max(u_d, (-(u_p).y));
return u_d;
}
fn u_calcNormalHero(st__a0: vec3f) -> vec3f {
var u_p: vec3f = st__a0;
const u_e: f32 = 0.0012f;
const u_k: vec2f = vec2f(1.0f, (-1.0f));
return normalize((((((u_k).xyy * u_mapHero((u_p + ((u_k).xyy * st__rt_f32(u_e))))) + ((u_k).yyx * u_mapHero((u_p + ((u_k).yyx * st__rt_f32(u_e)))))) + ((u_k).yxy * u_mapHero((u_p + ((u_k).yxy * st__rt_f32(u_e)))))) + ((u_k).xxx * u_mapHero((u_p + ((u_k).xxx * st__rt_f32(u_e)))))));
}
fn u_calcSoftShadow(st__a0: vec3f, st__a1: vec3f, st__a2: vec3f, st__a3: f32, st__a4: f32) -> f32 {
var u_p: vec3f = st__a0;
var u_N: vec3f = st__a1;
var u_L: vec3f = st__a2;
var u_maxDist: f32 = st__a3;
var u_k: f32 = st__a4;
var u_ro: vec3f = (u_p + (u_N * 0.014f));
var u_res: f32 = 1.0f;
var u_t: f32 = 0.025f;
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 64i))) { break; }
{
{
var u_h: f32 = u_mapHero((u_ro + (u_L * u_t)));
if ((u_h < 0.0006f)) {
return 0.0f;
}
u_res = min(u_res, ((u_k * u_h) / u_t));
u_t = (u_t + max(u_h, 0.015f));
if ((u_t > u_maxDist)) {
break;
}
}
}
continuing {
u_i = (u_i + 1i);
}
}
}
return u_saturate(u_res);
}
fn u_calcAO(st__a0: vec3f, st__a1: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_N: vec3f = st__a1;
var u_occ: f32 = 0.0f;
var u_sca: f32 = 1.0f;
{
var u_i: i32 = 1i;
loop {
if (!((u_i <= 5i))) { break; }
{
{
var u_h: f32 = (0.018f + (0.042f * f32(u_i)));
var u_q: vec3f = (u_p + (u_N * u_h));
var u_d: f32 = min(u_mapHero(u_q), (u_q).y);
u_occ = (u_occ + ((u_h - u_d) * u_sca));
u_sca = (u_sca * 0.72f);
}
}
continuing {
u_i = (u_i + 1i);
}
}
}
return u_saturate((1.0f - (2.35f * u_occ)));
}
fn u_evalStudioEnv(st__a0: vec3f, st__a1: i32) -> vec3f {
var u_R: vec3f = st__a0;
var u_lightMode: i32 = st__a1;
var u_d: vec3f = normalize(u_R);
var u_y: f32 = (u_d).y;
var u_baseSky: vec3f = mix(vec3f(0.032f, 0.034f, 0.038f), vec3f(0.075f, 0.080f, 0.088f), vec3f(st__smoothstep_f32((-0.25f), 0.85f, u_y)));
var u_keyTint: vec3f = vec3f(1.04f, 0.99f, 0.94f);
var u_rimTint: vec3f = vec3f(0.88f, 0.95f, 1.06f);
var u_fillTint: vec3f = vec3f(0.95f, 0.97f, 1.01f);
if ((u_lightMode == 1i)) {
{
u_baseSky = vec3f(dot(u_baseSky, vec3f(0.2126f, 0.7152f, 0.0722f)));
u_keyTint = vec3f(1.0f);
u_rimTint = vec3f(1.0f);
u_fillTint = vec3f(1.0f);
}
}
var u_env: vec3f = u_baseSky;
if (((u_lightMode == 0i) | (u_lightMode == 1i))) {
{
var u_sb1Dir: vec3f = normalize(vec3f((-0.48f), 0.78f, 0.40f));
var u_sb1: f32 = st__smoothstep_f32(0.76f, 0.95f, dot(u_d, u_sb1Dir));
var u_sb1U: vec3f = normalize(cross(vec3f(0.0f, 1.0f, 0.0f), u_sb1Dir));
var u_sb1V: vec3f = cross(u_sb1Dir, u_sb1U);
var u_u1: f32 = abs(dot(u_d, u_sb1U));
var u_v1: f32 = abs(dot(u_d, u_sb1V));
var u_rect1: f32 = (((1.0f - st__smoothstep_f32(0.28f, 0.42f, u_u1)) * (1.0f - st__smoothstep_f32(0.18f, 0.30f, u_v1))) * step(0.0f, dot(u_d, u_sb1Dir)));
u_env = (u_env + (u_keyTint * ((2.65f * u_rect1) + (0.55f * u_sb1))));
var u_sb2Dir: vec3f = normalize(vec3f(0.84f, 0.34f, 0.42f));
var u_sb2U: vec3f = normalize(cross(vec3f(0.0f, 1.0f, 0.0f), u_sb2Dir));
var u_sb2V: vec3f = cross(u_sb2Dir, u_sb2U);
var u_rect2: f32 = (((1.0f - st__smoothstep_f32(0.11f, 0.19f, abs(dot(u_d, u_sb2U)))) * (1.0f - st__smoothstep_f32(0.32f, 0.48f, abs(dot(u_d, u_sb2V))))) * step(0.0f, dot(u_d, u_sb2Dir)));
u_env = (u_env + (u_rimTint * (2.10f * u_rect2)));
var u_sb3Dir: vec3f = normalize(vec3f(0.15f, 0.62f, (-0.77f)));
var u_sb3: f32 = st__smoothstep_f32(0.82f, 0.96f, dot(u_d, u_sb3Dir));
u_env = (u_env + (u_fillTint * (1.75f * u_sb3)));
var u_neg1: vec3f = normalize(vec3f(0.28f, 0.44f, 0.85f));
var u_flag1: f32 = st__smoothstep_f32(0.72f, 0.90f, dot(u_d, u_neg1));
var u_neg2: vec3f = normalize(vec3f((-0.88f), 0.20f, (-0.42f)));
var u_flag2: f32 = st__smoothstep_f32(0.74f, 0.92f, dot(u_d, u_neg2));
u_env = (u_env * ((1.0f - (0.78f * u_flag1)) * (1.0f - (0.72f * u_flag2))));
}
} else {
if ((u_lightMode == 2i)) {
{
var u_grazeDir: vec3f = normalize(vec3f(0.92f, 0.24f, 0.31f));
var u_grazeBox: f32 = st__smoothstep_f32(0.82f, 0.96f, dot(u_d, u_grazeDir));
u_env = (u_env + (vec3f(1.06f, 0.98f, 0.90f) * (3.40f * u_grazeBox)));
var u_kickDir: vec3f = normalize(vec3f((-0.82f), 0.36f, (-0.44f)));
u_env = (u_env + (vec3f(0.82f, 0.90f, 1.04f) * (1.10f * st__smoothstep_f32(0.80f, 0.95f, dot(u_d, u_kickDir)))));
var u_topNeg: f32 = st__smoothstep_f32(0.65f, 0.92f, u_y);
u_env = (u_env * (1.0f - (0.62f * u_topNeg)));
}
} else {
{
var u_backDir: vec3f = normalize(vec3f((-0.12f), 0.46f, (-0.88f)));
var u_backU: vec3f = normalize(cross(vec3f(0.0f, 1.0f, 0.0f), u_backDir));
var u_backV: vec3f = cross(u_backDir, u_backU);
var u_backRect: f32 = (((1.0f - st__smoothstep_f32(0.30f, 0.48f, abs(dot(u_d, u_backU)))) * (1.0f - st__smoothstep_f32(0.22f, 0.36f, abs(dot(u_d, u_backV))))) * step(0.0f, dot(u_d, u_backDir)));
u_env = (u_env + (vec3f(0.96f, 0.98f, 1.04f) * (3.60f * u_backRect)));
var u_frontCard: vec3f = normalize(vec3f(0.18f, 0.22f, 0.96f));
u_env = (u_env + (vec3f(0.94f, 0.95f, 0.98f) * (0.48f * st__smoothstep_f32(0.55f, 0.90f, dot(u_d, u_frontCard)))));
var u_sideNeg: f32 = st__smoothstep_f32(0.70f, 0.92f, abs((u_d).x));
u_env = (u_env * (1.0f - (0.65f * u_sideNeg)));
}
}
}
var u_floorBounce: f32 = st__smoothstep_f32(0.05f, (-0.55f), u_y);
var u_bounceCol: vec3f = select(vec3f(0.050f, 0.052f, 0.056f), vec3f(0.052f), (u_lightMode == 1i));
u_env = mix(u_env, u_bounceCol, vec3f((u_floorBounce * 0.72f)));
return u_env;
}
fn u_D_GGX(st__a0: f32, st__a1: f32) -> f32 {
var u_NoH: f32 = st__a0;
var u_a: f32 = st__a1;
var u_a2: f32 = (u_a * u_a);
var u_d: f32 = ((((u_NoH * u_a2) - u_NoH) * u_NoH) + 1.0f);
return (u_a2 / (((u_PI * u_d) * u_d) + 1e-6f));
}
fn u_G_SchlickGGX(st__a0: f32, st__a1: f32) -> f32 {
var u_NoV: f32 = st__a0;
var u_k: f32 = st__a1;
return (u_NoV / (((u_NoV * (1.0f - u_k)) + u_k) + 1e-6f));
}
fn u_G_Smith(st__a0: f32, st__a1: f32, st__a2: f32) -> f32 {
var u_NoV: f32 = st__a0;
var u_NoL: f32 = st__a1;
var u_rough: f32 = st__a2;
var u_r: f32 = (u_rough + 1.0f);
var u_k: f32 = ((u_r * u_r) * 0.125f);
return (u_G_SchlickGGX(u_NoV, u_k) * u_G_SchlickGGX(u_NoL, u_k));
}
fn u_F_Schlick(st__a0: f32, st__a1: vec3f) -> vec3f {
var u_cosTheta: f32 = st__a0;
var u_F0: vec3f = st__a1;
return (u_F0 + ((1.0f - u_F0) * pow(u_saturate((1.0f - u_cosTheta)), 5.0f)));
}
fn u_evalDirectLight(st__a0: vec3f, st__a1: vec3f, st__a2: vec3f, st__a3: vec3f, st__a4: vec3f, st__a5: f32, st__a6: f32, st__a7: f32) -> vec3f {
var u_N: vec3f = st__a0;
var u_V: vec3f = st__a1;
var u_L: vec3f = st__a2;
var u_lightCol: vec3f = st__a3;
var u_baseColor: vec3f = st__a4;
var u_metallic: f32 = st__a5;
var u_rough: f32 = st__a6;
var u_shadow: f32 = st__a7;
var u_NoL: f32 = u_saturate(dot(u_N, u_L));
if (((u_NoL <= 0.0f) | (u_shadow <= 0.0f))) {
return vec3f(0.0f);
}
var u_NoV: f32 = max(dot(u_N, u_V), 0.001f);
var u_H: vec3f = normalize((u_V + u_L));
var u_NoH: f32 = u_saturate(dot(u_N, u_H));
var u_VoH: f32 = u_saturate(dot(u_V, u_H));
var u_F0: vec3f = mix(vec3f(0.04f), u_baseColor, vec3f(u_metallic));
var u_a: f32 = max((u_rough * u_rough), 0.006f);
var u_D: f32 = u_D_GGX(u_NoH, u_a);
var u_G: f32 = u_G_Smith(u_NoV, u_NoL, u_rough);
var u_F: vec3f = u_F_Schlick(u_VoH, u_F0);
var u_spec: vec3f = (((u_D * u_G) * u_F) / (((4.0f * u_NoV) * u_NoL) + 0.001f));
var u_kD: vec3f = ((vec3f(1.0f) - u_F) * (1.0f - u_metallic));
var u_diff: vec3f = ((u_kD * u_baseColor) / u_PI);
return ((((u_diff + u_spec) * u_lightCol) * u_NoL) * u_shadow);
}
fn u_evalHeroMaterial(st__a0: vec3f, st__a1: vec3f) -> t_Material {
var u_p: vec3f = st__a0;
var u_Ngeom: vec3f = st__a1;
var u_m: t_Material;
u_m.u_N = u_Ngeom;
var u_machMask: f32 = u_getMachinedMask(u_p);
var u_grindMask: f32 = u_getGrindMask(u_p);
var u_yPart: f32 = u_partingPlaneY(u_p);
var u_distPart: f32 = abs(((u_p).y - u_yPart));
var u_flashRidge: f32 = (exp(((-(u_distPart * u_distPart)) / 0.00045f)) * (1.0f - u_machMask));
var u_vorCoarse: vec2f = u_sandVoronoi3((u_p * 68.0f));
var u_vorFine: vec2f = u_sandVoronoi3((u_p * 155.0f));
var u_sandPit: f32 = st__smoothstep_f32(0.14f, 0.58f, (u_vorCoarse).x);
var u_finePebble: f32 = st__smoothstep_f32(0.16f, 0.64f, (u_vorFine).x);
var u_microN: f32 = u_fbm3((u_p * 82.0f));
var u_eps: f32 = 0.0014f;
var u_h0: f32 = (((u_sandVoronoi3((u_p * 145.0f))).x * 0.45f) + (u_vnoise3((u_p * 235.0f)) * 0.55f));
var u_hx: f32 = (((u_sandVoronoi3(((u_p + vec3f(u_eps, 0.0f, 0.0f)) * 145.0f))).x * 0.45f) + (u_vnoise3(((u_p + vec3f(u_eps, 0.0f, 0.0f)) * 235.0f)) * 0.55f));
var u_hy: f32 = (((u_sandVoronoi3(((u_p + vec3f(0.0f, u_eps, 0.0f)) * 145.0f))).x * 0.45f) + (u_vnoise3(((u_p + vec3f(0.0f, u_eps, 0.0f)) * 235.0f)) * 0.55f));
var u_hz: f32 = (((u_sandVoronoi3(((u_p + vec3f(0.0f, 0.0f, u_eps)) * 145.0f))).x * 0.45f) + (u_vnoise3(((u_p + vec3f(0.0f, 0.0f, u_eps)) * 235.0f)) * 0.55f));
var u_sandGrad: vec3f = (vec3f((u_hx - u_h0), (u_hy - u_h0), (u_hz - u_h0)) / u_eps);
u_sandGrad = (u_sandGrad - (u_Ngeom * dot(u_sandGrad, u_Ngeom)));
var u_Ncast: vec3f = normalize((u_Ngeom - (u_sandGrad * 0.00135f)));
var u_pitColor: vec3f = vec3f(0.048f, 0.051f, 0.055f);
var u_crestColor: vec3f = vec3f(0.128f, 0.133f, 0.140f);
var u_oxideTint: vec3f = vec3f(0.095f, 0.082f, 0.072f);
var u_castColor: vec3f = mix(u_pitColor, u_crestColor, vec3f(u_saturate(((u_sandPit * 0.60f) + (u_finePebble * 0.40f)))));
var u_creviceWarmth: f32 = ((st__smoothstep_f32(0.35f, 0.12f, (u_p).y) * 0.25f) + ((1.0f - u_sandPit) * 0.15f));
u_castColor = mix(u_castColor, u_oxideTint, vec3f((u_creviceWarmth * 0.20f)));
u_castColor = mix(u_castColor, vec3f(0.155f, 0.160f, 0.168f), vec3f((u_flashRidge * 0.32f)));
var u_castMetal: f32 = mix(0.38f, 0.58f, ((u_sandPit * 0.60f) + (u_microN * 0.40f)));
var u_castRough: f32 = mix(0.84f, 0.68f, ((u_sandPit * 0.55f) + (u_finePebble * 0.45f)));
u_castRough = mix(u_castRough, 0.60f, (u_flashRidge * 0.40f));
var u_c1: vec2f = vec2f(0.54f, 0.36f);
var u_c2: vec2f = vec2f((-0.58f), 0.28f);
var u_d1: vec2f = ((u_p).xz - u_c1);
var u_d2: vec2f = ((u_p).xz - u_c2);
var u_r1: f32 = length(u_d1);
var u_r2: f32 = length(u_d2);
var u_arc1: f32 = ((sin((u_r1 * 215.0f)) * 0.65f) + (sin(((u_r1 * 430.0f) + 1.1f)) * 0.25f));
var u_arc2: f32 = (sin(((u_r2 * 215.0f) + 0.7f)) * 0.38f);
var u_arcPattern: f32 = (u_arc1 + u_arc2);
var u_boreRing: f32 = ((sin(((u_p).y * 320.0f)) * 0.6f) + (sin(((u_p).y * 640.0f)) * 0.25f));
var u_isTopFlat: f32 = st__smoothstep_f32(0.85f, 0.98f, (u_Ngeom).y);
var u_arcGrad: vec3f = (((vec3f(((u_d1).x / (u_r1 + 1e-4f)), 0.0f, ((u_d1).y / (u_r1 + 1e-4f))) * cos((u_r1 * 215.0f))) * 0.040f) + ((vec3f(((u_d2).x / (u_r2 + 1e-4f)), 0.0f, ((u_d2).y / (u_r2 + 1e-4f))) * cos(((u_r2 * 215.0f) + 0.7f))) * 0.022f));
var u_boreGrad: vec3f = vec3f(0.0f, (cos(((u_p).y * 320.0f)) * 0.032f), 0.0f);
var u_Nmach: vec3f = normalize((u_Ngeom + mix(u_boreGrad, u_arcGrad, vec3f(u_isTopFlat))));
var u_arcShade: f32 = (0.5f + (0.5f * min(max(u_arcPattern, (-1.0f)), 1.0f)));
var u_machColor: vec3f = mix(vec3f(0.56f, 0.58f, 0.61f), vec3f(0.71f, 0.73f, 0.76f), vec3f(((u_arcShade * u_isTopFlat) + ((0.5f + (0.5f * u_boreRing)) * (1.0f - u_isTopFlat)))));
var u_machMetal: f32 = 0.97f;
var u_machRough: f32 = mix(0.17f, 0.25f, (1.0f - u_arcShade));
var u_ang: f32 = atan2((u_p).z, (u_p).x);
var u_scratch1: f32 = u_vnoise3(vec3f((u_ang * 14.0f), ((u_p).y * 280.0f), (length((u_p).xz) * 45.0f)));
var u_scratch2: f32 = sin((((u_p).y * 420.0f) + (u_vnoise3((u_p * 32.0f)) * 4.5f)));
var u_grindStreak: f32 = u_saturate(((u_scratch1 * 0.65f) + ((0.5f + (0.5f * u_scratch2)) * 0.35f)));
var u_Ngrind: vec3f = normalize((u_Ngeom + vec3f(0.0f, (u_scratch2 * 0.055f), 0.0f)));
var u_grindColor: vec3f = mix(vec3f(0.58f, 0.60f, 0.63f), vec3f(0.76f, 0.78f, 0.81f), vec3f(u_grindStreak));
var u_grindEdge: f32 = ((u_grindMask * (1.0f - u_grindMask)) * 4.0f);
u_grindColor = mix(u_grindColor, vec3f(0.42f, 0.36f, 0.31f), vec3f((u_grindEdge * 0.28f)));
var u_grindMetal: f32 = 0.96f;
var u_grindRough: f32 = mix(0.19f, 0.31f, (1.0f - u_grindStreak));
var u_gBlend: f32 = (u_grindMask * (1.0f - u_machMask));
var u_col: vec3f = mix(u_castColor, u_grindColor, vec3f(u_gBlend));
var u_met: f32 = mix(u_castMetal, u_grindMetal, u_gBlend);
var u_rgh: f32 = mix(u_castRough, u_grindRough, u_gBlend);
var u_Nout: vec3f = normalize(mix(u_Ncast, u_Ngrind, vec3f(u_gBlend)));
u_col = mix(u_col, u_machColor, vec3f(u_machMask));
u_met = mix(u_met, u_machMetal, u_machMask);
u_rgh = mix(u_rgh, u_machRough, u_machMask);
u_Nout = normalize(mix(u_Nout, u_Nmach, vec3f(u_machMask)));
if ((u_uLightMode == 1i)) {
{
var u_lum: f32 = dot(u_col, vec3f(0.2126f, 0.7152f, 0.0722f));
u_col = vec3f(u_lum);
}
}
u_m.u_baseColor = u_col;
u_m.u_metallic = u_met;
u_m.u_roughness = u_rgh;
u_m.u_N = u_Nout;
return u_m;
}
fn u_acesToneMap(st__a0: vec3f) -> vec3f {
var u_x: vec3f = st__a0;
const u_a: f32 = 2.51f;
const u_b: f32 = 0.03f;
const u_c: f32 = 2.43f;
const u_d: f32 = 0.59f;
const u_e: f32 = 0.14f;
return u_saturate3(((u_x * ((u_a * u_x) + u_b)) / ((u_x * ((u_c * u_x) + u_d)) + u_e)));
}
fn u_getLights(st__a0: i32, u_L1: ptr<function, vec3f>, u_C1: ptr<function, vec3f>, u_L2: ptr<function, vec3f>, u_C2: ptr<function, vec3f>, u_L3: ptr<function, vec3f>, u_C3: ptr<function, vec3f>) {
var u_mode: i32 = st__a0;
if ((u_mode == 0i)) {
{
(*u_L1) = normalize(vec3f((-0.52f), 0.76f, 0.39f));
(*u_C1) = vec3f(2.35f, 2.24f, 2.12f);
(*u_L2) = normalize(vec3f(0.82f, 0.36f, 0.44f));
(*u_C2) = vec3f(0.95f, 1.04f, 1.18f);
(*u_L3) = normalize(vec3f(0.12f, 0.58f, (-0.80f)));
(*u_C3) = vec3f(0.82f, 0.85f, 0.90f);
}
} else {
if ((u_mode == 1i)) {
{
(*u_L1) = normalize(vec3f((-0.52f), 0.76f, 0.39f));
(*u_C1) = vec3f(2.26f);
(*u_L2) = normalize(vec3f(0.82f, 0.36f, 0.44f));
(*u_C2) = vec3f(1.04f);
(*u_L3) = normalize(vec3f(0.12f, 0.58f, (-0.80f)));
(*u_C3) = vec3f(0.84f);
}
} else {
if ((u_mode == 2i)) {
{
(*u_L1) = normalize(vec3f(0.92f, 0.23f, 0.31f));
(*u_C1) = vec3f(2.85f, 2.66f, 2.45f);
(*u_L2) = normalize(vec3f((-0.80f), 0.35f, (-0.48f)));
(*u_C2) = vec3f(0.68f, 0.76f, 0.88f);
(*u_L3) = normalize(vec3f((-0.15f), 0.85f, 0.50f));
(*u_C3) = vec3f(0.42f, 0.44f, 0.48f);
}
} else {
{
(*u_L1) = normalize(vec3f((-0.14f), 0.48f, (-0.86f)));
(*u_C1) = vec3f(2.95f, 3.00f, 3.12f);
(*u_L2) = normalize(vec3f(0.76f, 0.42f, (-0.49f)));
(*u_C2) = vec3f(1.15f, 1.18f, 1.24f);
(*u_L3) = normalize(vec3f(0.22f, 0.34f, 0.91f));
(*u_C3) = vec3f(0.54f, 0.55f, 0.58f);
}
}
}
}
}
fn u_main() {
var u_uv: vec2f = (((st__fragCoord).xy - (0.5f * ((u_iResolution).xy).xy)) / ((u_iResolution).xy).y);
var u_tIdle: f32 = (sin((u_iTime * 0.25f)) * 0.0f);
var u_ro: vec3f;
var u_ta: vec3f;
var u_lens: f32;
if ((u_uCamMode == 1i)) {
{
u_ro = vec3f((0.72f + u_tIdle), 0.94f, 0.98f);
u_ta = vec3f(0.05f, 0.60f, 0.22f);
u_lens = 2.55f;
}
} else {
{
u_ro = vec3f((2.15f + u_tIdle), 1.78f, 2.95f);
u_ta = vec3f(0.0f, 0.36f, 0.0f);
u_lens = 2.20f;
}
}
var u_ww: vec3f = normalize((u_ta - u_ro));
var u_uu: vec3f = normalize(cross(u_ww, vec3f(0.0f, 1.0f, 0.0f)));
var u_vv: vec3f = cross(u_uu, u_ww);
var u_rd: vec3f = normalize((((u_uu * (u_uv).x) + (u_vv * (u_uv).y)) + (u_ww * u_lens)));
var u_t: f32 = 0.0f;
const u_tMax: f32 = 14.0f;
var u_hit: bool = false;
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 128i))) { break; }
{
{
var u_p: vec3f = (u_ro + (u_rd * u_t));
var u_dHero: f32 = u_mapHero(u_p);
var u_dBench: f32 = (u_p).y;
var u_d: f32 = min((u_dHero * 0.72f), u_dBench);
if ((u_d < 0.00075f)) {
{
u_hit = true;
break;
}
}
u_t = (u_t + u_d);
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
var u_bgCol: vec3f = (u_evalStudioEnv(u_rd, u_uLightMode) * 0.58f);
var u_bgVig: f32 = u_saturate((1.0f - (0.28f * dot(u_uv, u_uv))));
var u_col: vec3f = (u_bgCol * u_bgVig);
if (u_hit) {
{
var u_p: vec3f = (u_ro + (u_rd * u_t));
var u_dHero: f32 = u_mapHero(u_p);
var u_isBench: bool = ((u_p).y <= (u_dHero + 0.001f));
var u_V: vec3f = (-u_rd);
var u_L1: vec3f;
var u_C1: vec3f;
var u_L2: vec3f;
var u_C2: vec3f;
var u_L3: vec3f;
var u_C3: vec3f;
var st__t0: vec3f = u_L1;
var st__t1: vec3f = u_C1;
var st__t2: vec3f = u_L2;
var st__t3: vec3f = u_C2;
var st__t4: vec3f = u_L3;
var st__t5: vec3f = u_C3;
u_getLights(u_uLightMode, &st__t0, &st__t1, &st__t2, &st__t3, &st__t4, &st__t5);
u_L1 = st__t0;
u_C1 = st__t1;
u_L2 = st__t2;
u_C2 = st__t3;
u_L3 = st__t4;
u_C3 = st__t5;
if (u_isBench) {
{
var u_benchGrain: f32 = u_fbm3(vec3f(((u_p).xz * 4.5f), 1.7f));
var u_benchFine: f32 = u_vnoise3(vec3f(((u_p).xz * 38.0f), 3.1f));
var u_N: vec3f = normalize(vec3f(((u_vnoise3(vec3f((((u_p).x + 0.01f) * 28.0f), 0.0f, ((u_p).z * 28.0f))) - u_vnoise3(vec3f((((u_p).x - 0.01f) * 28.0f), 0.0f, ((u_p).z * 28.0f)))) * 0.018f), 1.0f, ((u_vnoise3(vec3f(((u_p).x * 28.0f), 0.0f, (((u_p).z + 0.01f) * 28.0f))) - u_vnoise3(vec3f(((u_p).x * 28.0f), 0.0f, (((u_p).z - 0.01f) * 28.0f)))) * 0.018f)));
var u_benchCol: vec3f = mix(vec3f(0.052f, 0.054f, 0.058f), vec3f(0.078f, 0.080f, 0.085f), vec3f(((u_benchGrain * 0.75f) + (u_benchFine * 0.25f))));
if ((u_uLightMode == 1i)) {
{
u_benchCol = vec3f(dot(u_benchCol, vec3f(0.2126f, 0.7152f, 0.0722f)));
}
}
var u_benchRough: f32 = mix(0.64f, 0.80f, u_benchGrain);
var u_benchMetal: f32 = 0.04f;
var u_sh1: f32 = u_calcSoftShadow(u_p, u_N, u_L1, 5.5f, 10.0f);
var u_sh2: f32 = u_calcSoftShadow(u_p, u_N, u_L2, 5.5f, 8.0f);
var u_sh3: f32 = u_calcSoftShadow(u_p, u_N, u_L3, 5.5f, 8.0f);
var u_ao: f32 = u_calcAO(u_p, u_N);
var u_direct: vec3f = ((u_evalDirectLight(u_N, u_V, u_L1, u_C1, u_benchCol, u_benchMetal, u_benchRough, u_sh1) + u_evalDirectLight(u_N, u_V, u_L2, u_C2, u_benchCol, u_benchMetal, u_benchRough, u_sh2)) + u_evalDirectLight(u_N, u_V, u_L3, u_C3, u_benchCol, u_benchMetal, u_benchRough, u_sh3));
var u_R: vec3f = reflect((-u_V), u_N);
var u_envSpec: vec3f = u_evalStudioEnv(mix(u_R, u_N, vec3f((u_benchRough * u_benchRough))), u_uLightMode);
var u_envDiff: vec3f = u_evalStudioEnv(u_N, u_uLightMode);
var u_F: vec3f = u_F_Schlick(max(dot(u_N, u_V), 0.0f), vec3f(0.04f));
var u_ibl: vec3f = (((((u_envDiff * u_benchCol) * (1.0f - u_F)) * 0.58f) + (((u_envSpec * u_F) * (1.0f - (u_benchRough * 0.65f))) * 0.55f)) * u_ao);
var u_benchFloor: vec3f = ((u_benchCol * 0.08f) + vec3f(0.0045f));
u_col = ((u_direct + u_ibl) + u_benchFloor);
var u_distFade: f32 = st__smoothstep_f32(2.8f, 9.0f, length((u_p).xz));
u_col = mix(u_col, (u_bgCol * u_bgVig), vec3f(u_distFade));
}
} else {
{
var u_Ngeom: vec3f = u_calcNormalHero(u_p);
var u_mat: t_Material = u_evalHeroMaterial(u_p, u_Ngeom);
var u_N: vec3f = u_mat.u_N;
var u_sh1: f32 = u_calcSoftShadow(u_p, u_Ngeom, u_L1, 4.5f, 14.0f);
var u_sh2: f32 = u_calcSoftShadow(u_p, u_Ngeom, u_L2, 4.5f, 10.0f);
var u_sh3: f32 = u_calcSoftShadow(u_p, u_Ngeom, u_L3, 4.5f, 10.0f);
var u_ao: f32 = u_calcAO(u_p, u_Ngeom);
var u_direct: vec3f = ((u_evalDirectLight(u_N, u_V, u_L1, u_C1, u_mat.u_baseColor, u_mat.u_metallic, u_mat.u_roughness, u_sh1) + u_evalDirectLight(u_N, u_V, u_L2, u_C2, u_mat.u_baseColor, u_mat.u_metallic, u_mat.u_roughness, u_sh2)) + u_evalDirectLight(u_N, u_V, u_L3, u_C3, u_mat.u_baseColor, u_mat.u_metallic, u_mat.u_roughness, u_sh3));
var u_R: vec3f = reflect((-u_V), u_N);
var u_r2: f32 = (u_mat.u_roughness * u_mat.u_roughness);
var u_envRefl: vec3f = u_evalStudioEnv(normalize(mix(u_R, u_N, vec3f((u_r2 * 0.65f)))), u_uLightMode);
var u_envBroad: vec3f = u_evalStudioEnv(normalize(mix(u_R, u_N, vec3f(0.55f))), u_uLightMode);
var u_envSpec: vec3f = mix(u_envRefl, u_envBroad, vec3f(st__smoothstep_f32(0.18f, 0.72f, u_mat.u_roughness)));
var u_envDiff: vec3f = u_evalStudioEnv(u_N, u_uLightMode);
var u_F0: vec3f = mix(vec3f(0.04f), u_mat.u_baseColor, vec3f(u_mat.u_metallic));
var u_NoV: f32 = max(dot(u_N, u_V), 0.001f);
var u_F: vec3f = (u_F0 + ((max(vec3f((1.0f - u_mat.u_roughness)), u_F0) - u_F0) * pow(u_saturate((1.0f - u_NoV)), 5.0f)));
var u_specAO: f32 = u_saturate(((pow((u_NoV + u_ao), exp2((((-16.0f) * u_mat.u_roughness) - 1.0f))) - 1.0f) + u_ao));
var u_iblDiff: vec3f = (((((1.0f - u_F) * (1.0f - u_mat.u_metallic)) * u_mat.u_baseColor) * u_envDiff) * (0.62f * u_ao));
var u_iblSpec: vec3f = (((u_F * u_envSpec) * mix(0.92f, 0.45f, u_mat.u_roughness)) * u_specAO);
var u_minFill: vec3f = ((u_mat.u_baseColor * ((0.11f * u_ao) + 0.045f)) + vec3f(0.0055f));
u_col = (((u_direct + u_iblDiff) + u_iblSpec) + u_minFill);
}
}
}
}
u_col = (u_col * 0.86f);
u_col = (u_acesToneMap(u_col) * 0.90f);
u_col = pow(max(u_col, vec3f(0.0f)), vec3f((1.0f / 2.2f)));
if ((u_uLightMode == 1i)) {
{
u_col = vec3f(dot(u_col, vec3f(0.2126f, 0.7152f, 0.0722f)));
}
}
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
