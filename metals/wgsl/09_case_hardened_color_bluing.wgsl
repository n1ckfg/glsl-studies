// Ported from metals/lib/09_case_hardened_color_bluing.glsl with glsl-to-wgsl (naga-backed)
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
var<private> st__fragCoord: vec4f;
var<private> u_uOpen: f32;
var<private> u_uLightMode: i32;
var<private> u_uCamMode: i32;
var<private> u_fragColor: vec4f;
const u_PI: f32 = 3.14159265359f;
const u_INV_PI: f32 = 0.31830988618f;
struct t_OxideSample {
  u_f0: vec3f,
  u_diffuseTint: vec3f,
  u_roughness: f32,
  u_oxideThickness: f32,
  u_microN: vec3f,
}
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
fn u_noise3D(st__a0: vec3f) -> f32 {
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
fn u_fbm3D(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_v: f32 = 0.0f;
var u_a: f32 = 0.5f;
const u_m: mat3x3f = mat3x3f(0.00f, 0.80f, 0.60f, (-0.80f), 0.36f, (-0.48f), (-0.60f), (-0.48f), 0.64f);
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 5i))) { break; }
{
{
u_v = (u_v + (u_a * u_noise3D(u_p)));
u_p = (((u_m * u_p) * 2.03f) + vec3f(13.7f, 29.1f, 7.3f));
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
fn u_fbm3DLow(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_v: f32 = 0.0f;
var u_a: f32 = 0.5f;
const u_m: mat3x3f = mat3x3f(0.00f, 0.80f, 0.60f, (-0.80f), 0.36f, (-0.48f), (-0.60f), (-0.48f), 0.64f);
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 3i))) { break; }
{
{
u_v = (u_v + (u_a * u_noise3D(u_p)));
u_p = (((u_m * u_p) * 2.05f) + vec3f(5.2f, 11.4f, 3.8f));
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
fn u_sdBox(st__a0: vec3f, st__a1: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_b: vec3f = st__a1;
var u_q: vec3f = (abs(u_p) - u_b);
return (length(max(u_q, vec3f(0.0f))) + min(max((u_q).x, max((u_q).y, (u_q).z)), 0.0f));
}
fn u_sdChamferBlock(st__a0: vec3f, st__a1: vec3f, st__a2: f32, st__a3: f32, st__a4: f32, st__a5: f32) -> f32 {
var u_p: vec3f = st__a0;
var u_b: vec3f = st__a1;
var u_topCh: f32 = st__a2;
var u_sideCh: f32 = st__a3;
var u_botCh: f32 = st__a4;
var u_rFillet: f32 = st__a5;
var u_q: vec3f = (abs(u_p) - u_b);
var u_dBox: f32 = (length(max(u_q, vec3f(0.0f))) + min(max((u_q).x, max((u_q).y, (u_q).z)), 0.0f));
var u_qTop: f32 = ((u_p).y - (u_b).y);
var u_cTopX: f32 = ((((u_q).x + u_qTop) + u_topCh) * 0.70710678f);
var u_cTopZ: f32 = ((((u_q).z + u_qTop) + u_topCh) * 0.70710678f);
var u_qBot: f32 = ((-(u_p).y) - (u_b).y);
var u_cBotX: f32 = ((((u_q).x + u_qBot) + u_botCh) * 0.70710678f);
var u_cBotZ: f32 = ((((u_q).z + u_qBot) + u_botCh) * 0.70710678f);
var u_cSideXZ: f32 = ((((u_q).x + (u_q).z) + u_sideCh) * 0.70710678f);
var u_cCorner: f32 = (((((u_q).x + (u_q).z) + u_qTop) + ((u_topCh + u_sideCh) * 0.68f)) * 0.57735027f);
var u_d: f32 = u_dBox;
u_d = u_smax(u_d, u_cTopX, u_rFillet);
u_d = u_smax(u_d, u_cTopZ, u_rFillet);
u_d = u_smax(u_d, u_cBotX, (u_rFillet * 0.7f));
u_d = u_smax(u_d, u_cBotZ, (u_rFillet * 0.7f));
u_d = u_smax(u_d, u_cSideXZ, u_rFillet);
u_d = u_smax(u_d, u_cCorner, u_rFillet);
return u_d;
}
fn u_sdCountersunkHoleY(st__a0: vec3f, st__a1: vec2f, st__a2: f32, st__a3: f32, st__a4: f32, st__a5: f32) -> f32 {
var u_p: vec3f = st__a0;
var u_xz: vec2f = st__a1;
var u_yTop: f32 = st__a2;
var u_rBore: f32 = st__a3;
var u_rSink: f32 = st__a4;
var u_depth: f32 = st__a5;
var u_r: f32 = length(((u_p).xz - u_xz));
var u_dy: f32 = (u_yTop - (u_p).y);
var u_dCyl: f32 = (u_r - u_rBore);
var u_dCone: f32 = ((u_r - (u_rSink - u_dy)) * 0.70710678f);
var u_dHole: f32 = min(u_dCyl, u_dCone);
var u_dBottom: f32 = ((u_yTop - u_depth) - (u_p).y);
return max(u_dHole, u_dBottom);
}
fn u_sdCountersunkHoleZ(st__a0: vec3f, st__a1: vec2f, st__a2: f32, st__a3: f32, st__a4: f32, st__a5: f32) -> f32 {
var u_p: vec3f = st__a0;
var u_xy: vec2f = st__a1;
var u_zFace: f32 = st__a2;
var u_rBore: f32 = st__a3;
var u_rSink: f32 = st__a4;
var u_depth: f32 = st__a5;
var u_r: f32 = length(((u_p).xy - u_xy));
var u_dz: f32 = (u_zFace - (u_p).z);
var u_dCyl: f32 = (u_r - u_rBore);
var u_dCone: f32 = ((u_r - (u_rSink - u_dz)) * 0.70710678f);
var u_dHole: f32 = min(u_dCyl, u_dCone);
var u_dBack: f32 = ((u_zFace - u_depth) - (u_p).z);
return max(u_dHole, u_dBack);
}
fn u_mapHero(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_pMain: vec3f = (u_p - vec3f(0.0f, 0.22f, 0.0f));
var u_dMain: f32 = u_sdChamferBlock(u_pMain, vec3f(0.88f, 0.22f, 0.48f), 0.048f, 0.068f, 0.014f, 0.008f);
var u_pBolster: vec3f = (u_p - vec3f((-0.56f), 0.28f, 0.0f));
var u_dBolster: f32 = u_sdChamferBlock(u_pBolster, vec3f(0.32f, 0.28f, 0.46f), 0.046f, 0.062f, 0.014f, 0.008f);
var u_d: f32 = u_smin(u_dMain, u_dBolster, 0.022f);
var u_pGroove: vec3f = (u_p - vec3f(0.28f, 0.44f, 0.0f));
var u_dOuterFrame: f32 = u_sdBox(u_pGroove, vec3f(0.47f, 0.016f, 0.34f));
var u_dInnerFrame: f32 = u_sdBox(u_pGroove, vec3f(0.445f, 0.026f, 0.315f));
var u_dBorderChannel: f32 = max(u_dOuterFrame, (-u_dInnerFrame));
u_d = u_smax(u_d, (-u_dBorderChannel), 0.003f);
var u_pScallop: vec3f = vec3f(((u_p).x - 0.14f), ((u_p).y - 0.22f), (abs((u_p).z) - 0.535f));
var u_dScallop: f32 = (u_sdBox(u_pScallop, vec3f(0.38f, 0.11f, 0.075f)) - 0.022f);
u_d = u_smax(u_d, (-u_dScallop), 0.012f);
var u_h1: f32 = u_sdCountersunkHoleY(u_p, vec2f((-0.08f), 0.22f), 0.44f, 0.046f, 0.092f, 0.36f);
var u_h2: f32 = u_sdCountersunkHoleY(u_p, vec2f((-0.08f), (-0.22f)), 0.44f, 0.046f, 0.092f, 0.36f);
var u_h3: f32 = u_sdCountersunkHoleY(u_p, vec2f(0.64f, 0.22f), 0.44f, 0.046f, 0.092f, 0.36f);
var u_h4: f32 = u_sdCountersunkHoleY(u_p, vec2f(0.64f, (-0.22f)), 0.44f, 0.046f, 0.092f, 0.36f);
var u_h5: f32 = u_sdCountersunkHoleY(u_p, vec2f(0.28f, 0.00f), 0.44f, 0.072f, 0.125f, 0.38f);
var u_h6: f32 = u_sdCountersunkHoleY(u_p, vec2f((-0.56f), 0.21f), 0.56f, 0.048f, 0.096f, 0.44f);
var u_h7: f32 = u_sdCountersunkHoleY(u_p, vec2f((-0.56f), (-0.21f)), 0.56f, 0.048f, 0.096f, 0.44f);
var u_dTopHoles: f32 = min(min(min(u_h1, u_h2), min(u_h3, u_h4)), min(u_h5, min(u_h6, u_h7)));
u_d = u_smax(u_d, (-u_dTopHoles), 0.0035f);
var u_hz1: f32 = u_sdCountersunkHoleZ(u_p, vec2f((-0.56f), 0.26f), 0.46f, 0.042f, 0.082f, 0.36f);
var u_hz2: f32 = u_sdCountersunkHoleZ(u_p, vec2f(0.28f, 0.22f), 0.48f, 0.038f, 0.074f, 0.34f);
var u_dSideHoles: f32 = min(u_hz1, u_hz2);
u_d = u_smax(u_d, (-u_dSideHoles), 0.0035f);
u_d = max(u_d, (-(u_p).y));
return u_d;
}
fn u_mapScene(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
return min(u_mapHero(u_p), (u_p).y);
}
fn u_calcNormal(st__a0: vec3f) -> vec3f {
var u_p: vec3f = st__a0;
const u_e: f32 = 0.0008f;
const u_k: vec2f = vec2f(1.0f, (-1.0f));
return normalize((((((u_k).xyy * u_mapScene((u_p + ((u_k).xyy * st__rt_f32(u_e))))) + ((u_k).yyx * u_mapScene((u_p + ((u_k).yyx * st__rt_f32(u_e)))))) + ((u_k).yxy * u_mapScene((u_p + ((u_k).yxy * st__rt_f32(u_e)))))) + ((u_k).xxx * u_mapScene((u_p + ((u_k).xxx * st__rt_f32(u_e)))))));
}
fn u_softShadowHero(st__a0: vec3f, st__a1: vec3f, st__a2: f32, st__a3: f32) -> f32 {
var u_ro: vec3f = st__a0;
var u_rd: vec3f = st__a1;
var u_tMax: f32 = st__a2;
var u_k: f32 = st__a3;
var u_res: f32 = 1.0f;
var u_t: f32 = 0.025f;
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 64i))) { break; }
{
{
var u_h: f32 = u_mapHero((u_ro + (u_rd * u_t)));
u_res = min(u_res, ((u_k * u_h) / u_t));
u_t = (u_t + max(u_h, 0.015f));
if (((u_res < 0.002f) | (u_t > u_tMax))) {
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
if (!((u_i < 5i))) { break; }
{
{
var u_h: f32 = (0.012f + (0.042f * f32(u_i)));
var u_d: f32 = u_mapScene((u_p + (u_h * u_n)));
u_occ = (u_occ + ((u_h - u_d) * u_sca));
u_sca = (u_sca * 0.72f);
}
}
continuing {
u_i = (u_i + 1i);
}
}
}
return min(max((1.0f - (2.6f * u_occ)), 0.08f), 1.0f);
}
fn u_thinFilmCasePalette(st__a0: f32, st__a1: f32) -> vec3f {
var u_phase: f32 = st__a0;
var u_vividness: f32 = st__a1;
var u_t: f32 = fract(u_phase);
var u_cCharcoal: vec3f = vec3f(0.14f, 0.15f, 0.17f);
var u_cSilver: vec3f = vec3f(0.56f, 0.58f, 0.62f);
var u_cStraw: vec3f = vec3f(0.76f, 0.56f, 0.25f);
var u_cAmber: vec3f = vec3f(0.68f, 0.36f, 0.14f);
var u_cViolet: vec3f = vec3f(0.36f, 0.14f, 0.54f);
var u_cCobalt: vec3f = vec3f(0.08f, 0.24f, 0.68f);
var u_cPeacock: vec3f = vec3f(0.10f, 0.44f, 0.58f);
var u_col: vec3f;
if ((u_t < 0.16f)) {
{
u_col = mix(u_cCharcoal, u_cSilver, vec3f(st__smoothstep_f32(0.0f, 0.16f, u_t)));
}
} else {
if ((u_t < 0.32f)) {
{
u_col = mix(u_cSilver, u_cStraw, vec3f(st__smoothstep_f32(0.16f, 0.32f, u_t)));
}
} else {
if ((u_t < 0.46f)) {
{
u_col = mix(u_cStraw, u_cAmber, vec3f(st__smoothstep_f32(0.32f, 0.46f, u_t)));
}
} else {
if ((u_t < 0.62f)) {
{
u_col = mix(u_cAmber, u_cViolet, vec3f(st__smoothstep_f32(0.46f, 0.62f, u_t)));
}
} else {
if ((u_t < 0.78f)) {
{
u_col = mix(u_cViolet, u_cCobalt, vec3f(st__smoothstep_f32(0.62f, 0.78f, u_t)));
}
} else {
if ((u_t < 0.90f)) {
{
u_col = mix(u_cCobalt, u_cPeacock, vec3f(st__smoothstep_f32(0.78f, 0.90f, u_t)));
}
} else {
{
u_col = mix(u_cPeacock, u_cCharcoal, vec3f(st__smoothstep_f32(0.90f, 1.0f, u_t)));
}
}
}
}
}
}
}
var u_luma: f32 = dot(u_col, vec3f(0.2126f, 0.7152f, 0.0722f));
u_col = mix(vec3f(u_luma), u_col, vec3f(mix(0.62f, 1.32f, u_vividness)));
return min(max(u_col, vec3f(0.04f)), vec3f(0.92f));
}
fn u_sampleCaseHardenedSteel(st__a0: vec3f, st__a1: vec3f, st__a2: vec3f) -> t_OxideSample {
var u_p: vec3f = st__a0;
var u_N: vec3f = st__a1;
var u_V: vec3f = st__a2;
var u_s: t_OxideSample;
var u_openVal: f32 = min(max(u_uOpen, 0.0f), 1.0f);
var u_contrast: f32 = mix(0.72f, 1.42f, u_openVal);
var u_iridStrength: f32 = mix(0.08f, 0.24f, u_openVal);
var u_qPos: vec3f = ((u_p * 2.15f) + vec3f(0.35f, (-0.18f), 0.62f));
var u_warp1: vec3f = (vec3f(u_fbm3DLow((u_qPos + vec3f(1.7f, 9.2f, 4.1f))), u_fbm3DLow((u_qPos + vec3f(8.3f, 2.8f, 6.7f))), u_fbm3DLow((u_qPos + vec3f(4.9f, 6.1f, 1.3f)))) - 0.5f);
var u_warp2: vec3f = (vec3f(u_fbm3DLow((((u_qPos * 1.8f) + (u_warp1 * 2.4f)) + vec3f(3.1f, 5.4f, 2.2f))), u_fbm3DLow((((u_qPos * 1.8f) + (u_warp1 * 2.4f)) + vec3f(7.6f, 1.9f, 8.5f))), u_fbm3DLow((((u_qPos * 1.8f) + (u_warp1 * 2.4f)) + vec3f(2.4f, 8.3f, 4.9f)))) - 0.5f);
var u_flowP: vec3f = ((u_qPos + (u_warp1 * 1.55f)) + (u_warp2 * 0.95f));
var u_baseMarble: f32 = u_fbm3D((u_flowP * 1.15f));
var u_ridgeBand: f32 = (1.0f - abs(((u_baseMarble * 2.0f) - 1.0f)));
u_ridgeBand = pow(min(max(u_ridgeBand, 0.0f), 1.0f), 1.6f);
var u_secondaryCloud: f32 = u_fbm3D(((u_flowP * 2.35f) + vec3f(12.4f, 3.7f, 8.1f)));
var u_charcoalGrain: f32 = u_noise3D(((u_p * 26.0f) + (u_warp1 * 2.2f)));
var u_fineSpeckle: f32 = u_noise3D((u_p * 64.0f));
var u_oxideField: f32 = (((u_baseMarble * 0.68f) + (u_secondaryCloud * 0.26f)) + (u_ridgeBand * 0.16f));
u_oxideField = (((u_oxideField - 0.5f) * u_contrast) + 0.5f);
var u_charcoalMask: f32 = st__smoothstep_f32(0.24f, 0.42f, ((u_baseMarble * 0.7f) + (u_charcoalGrain * 0.3f)));
var u_NdotV: f32 = max(dot(u_N, u_V), 0.0f);
var u_sin2Theta: f32 = max(0.0f, (1.0f - (u_NdotV * u_NdotV)));
var u_cosFilm: f32 = sqrt(max(0.05f, (1.0f - (u_sin2Theta / (2.25f * 2.25f)))));
var u_angleShift: f32 = (((1.0f - u_cosFilm) * u_iridStrength) * 2.8f);
var u_phase: f32 = (((u_oxideField * 1.32f) + u_angleShift) + ((u_charcoalGrain - 0.5f) * 0.07f));
var u_oxideColor: vec3f = u_thinFilmCasePalette(u_phase, u_openVal);
var u_bareSteel: vec3f = vec3f(0.58f, 0.60f, 0.64f);
var u_deepCharcoal: vec3f = vec3f(0.11f, 0.12f, 0.14f);
var u_silverVein: f32 = st__smoothstep_f32(0.70f, 0.86f, ((u_ridgeBand * 0.65f) + (u_secondaryCloud * 0.45f)));
var u_metalF0: vec3f = mix(u_deepCharcoal, u_oxideColor, vec3f(mix(0.32f, 1.0f, u_charcoalMask)));
u_metalF0 = mix(u_metalF0, u_bareSteel, vec3f((u_silverVein * mix(0.45f, 0.28f, u_openVal))));
u_metalF0 = (u_metalF0 * mix(0.86f, 1.08f, u_fineSpeckle));
var u_insideBore: f32 = (st__smoothstep_f32(0.36f, 0.26f, (u_p).y) * st__smoothstep_f32(0.42f, 0.35f, abs((u_p).z)));
var u_rH: f32 = min(min(length(((u_p).xz - vec2f((-0.08f), 0.22f))), length(((u_p).xz - vec2f((-0.08f), (-0.22f))))), min(length(((u_p).xz - vec2f(0.64f, 0.22f))), length(((u_p).xz - vec2f(0.64f, (-0.22f))))));
u_rH = min(u_rH, length(((u_p).xz - vec2f(0.28f, 0.00f))));
u_rH = min(u_rH, min(length(((u_p).xz - vec2f((-0.56f), 0.21f))), length(((u_p).xz - vec2f((-0.56f), (-0.21f))))));
var u_inHoleRim: f32 = (1.0f - st__smoothstep_f32(0.055f, 0.105f, u_rH));
u_metalF0 = mix(u_metalF0, mix(u_metalF0, (u_bareSteel * 0.82f), vec3f(0.35f)), vec3f(((u_inHoleRim * (1.0f - abs((u_N).y))) * 0.7f)));
u_metalF0 = mix(u_metalF0, (u_bareSteel * 0.72f), vec3f((u_insideBore * 0.12f)));
var u_lapGrain: f32 = (u_noise3D(vec3f(((u_p).x * 24.0f), ((u_p).y * 140.0f), ((u_p).z * 140.0f))) - 0.5f);
var u_lapCross: f32 = (u_noise3D(vec3f(((u_p).x * 110.0f), ((u_p).y * 110.0f), ((u_p).z * 28.0f))) - 0.5f);
var u_grainVal: f32 = mix(u_lapGrain, u_lapCross, abs((u_N).x));
var u_quenchBump: vec3f = ((u_hash33(floor((u_p * 95.0f))) - 0.5f) * 0.012f);
var u_tangentX: vec3f = normalize(cross(u_N, select(vec3f(1.0f, 0.0f, 0.0f), vec3f(0.0f, 1.0f, 0.0f), (abs((u_N).y) < 0.9f))));
var u_tangentZ: vec3f = cross(u_N, u_tangentX);
u_s.u_microN = normalize((((u_N + (u_tangentX * (u_grainVal * 0.022f))) + (u_tangentZ * ((u_charcoalGrain - 0.5f) * 0.018f))) + (u_quenchBump * 0.4f)));
var u_baseRough: f32 = mix(0.26f, 0.165f, u_charcoalMask);
u_baseRough = (u_baseRough + ((u_fineSpeckle - 0.5f) * 0.035f));
u_baseRough = mix(u_baseRough, 0.24f, (u_inHoleRim * 0.45f));
u_s.u_roughness = min(max(u_baseRough, 0.14f), 0.34f);
u_s.u_f0 = min(max(u_metalF0, vec3f(0.05f)), vec3f(0.90f));
u_s.u_diffuseTint = (u_s.u_f0 * 0.09f);
u_s.u_oxideThickness = u_oxideField;
return u_s;
}
fn u_sampleStudioEnv(st__a0: vec3f, st__a1: f32, st__a2: i32) -> vec3f {
var u_R: vec3f = st__a0;
var u_rough: f32 = st__a1;
var u_mode: i32 = st__a2;
var u_y: f32 = (u_R).y;
var u_blur: f32 = (u_rough * u_rough);
var u_skyBase: vec3f = mix(vec3f(0.028f, 0.030f, 0.035f), vec3f(0.095f, 0.102f, 0.115f), vec3f(st__smoothstep_f32((-0.15f), 0.75f, u_y)));
var u_horizonGlow: vec3f = (vec3f(0.11f, 0.115f, 0.125f) * exp(((-abs(u_y)) * 5.5f)));
var u_env: vec3f = (u_skyBase + u_horizonGlow);
var u_sb1Dir: vec3f = normalize(vec3f((-0.28f), 0.88f, 0.36f));
var u_sb1Align: f32 = dot(u_R, u_sb1Dir);
var u_sb1Width: f32 = mix(0.82f, 0.52f, u_blur);
var u_sb1: f32 = st__smoothstep_f32(u_sb1Width, min(0.995f, (u_sb1Width + mix(0.08f, 0.32f, u_blur))), u_sb1Align);
var u_sb2Dir: vec3f = normalize(vec3f(0.84f, 0.42f, 0.32f));
var u_sb2Align: f32 = dot(u_R, u_sb2Dir);
var u_sb2Width: f32 = mix(0.88f, 0.58f, u_blur);
var u_sb2: f32 = st__smoothstep_f32(u_sb2Width, min(0.995f, (u_sb2Width + mix(0.06f, 0.28f, u_blur))), u_sb2Align);
var u_sb3Dir: vec3f = normalize(vec3f((-0.15f), 0.52f, (-0.84f)));
var u_sb3Align: f32 = dot(u_R, u_sb3Dir);
var u_sb3Width: f32 = mix(0.86f, 0.55f, u_blur);
var u_sb3: f32 = st__smoothstep_f32(u_sb3Width, min(0.995f, (u_sb3Width + mix(0.07f, 0.30f, u_blur))), u_sb3Align);
var u_sbGrazDir: vec3f = normalize(vec3f(0.92f, 0.20f, (-0.32f)));
var u_sbGrazAlign: f32 = dot(u_R, u_sbGrazDir);
var u_sbGrazW: f32 = mix(0.87f, 0.56f, u_blur);
var u_sbGraz: f32 = st__smoothstep_f32(u_sbGrazW, min(0.995f, (u_sbGrazW + mix(0.07f, 0.28f, u_blur))), u_sbGrazAlign);
var u_flag1Dir: vec3f = normalize(vec3f((-0.82f), 0.28f, 0.48f));
var u_flag1: f32 = st__smoothstep_f32(0.62f, 0.88f, dot(u_R, u_flag1Dir));
var u_flag2Dir: vec3f = normalize(vec3f(0.32f, 0.22f, 0.92f));
var u_flag2: f32 = st__smoothstep_f32(0.68f, 0.92f, dot(u_R, u_flag2Dir));
var u_negFill: f32 = max(u_flag1, u_flag2);
var u_keyTint: vec3f = vec3f(1.03f, 0.99f, 0.95f);
var u_fillTint: vec3f = vec3f(0.92f, 0.97f, 1.05f);
var u_rimTint: vec3f = vec3f(0.96f, 0.99f, 1.04f);
if ((u_mode == 1i)) {
{
u_env = vec3f(dot(u_env, vec3f(0.2126f, 0.7152f, 0.0722f)));
u_keyTint = vec3f(1.0f);
u_fillTint = vec3f(1.0f);
u_rimTint = vec3f(1.0f);
u_env = (u_env + ((u_keyTint * u_sb1) * 2.15f));
u_env = (u_env + ((u_fillTint * u_sb2) * 1.45f));
u_env = (u_env + ((u_rimTint * u_sb3) * 0.95f));
}
} else {
if ((u_mode == 2i)) {
{
u_env = (u_env * 0.65f);
u_env = (u_env + ((vec3f(1.05f, 0.98f, 0.90f) * u_sbGraz) * 2.85f));
u_env = (u_env + ((vec3f(0.88f, 0.94f, 1.04f) * u_sb1) * 0.75f));
u_env = (u_env + ((vec3f(0.95f, 0.97f, 1.02f) * u_sb3) * 0.85f));
}
} else {
if ((u_mode == 3i)) {
{
u_env = (u_env * 0.58f);
u_env = (u_env + ((vec3f(1.02f, 1.04f, 1.08f) * u_sb3) * 3.10f));
u_env = (u_env + ((vec3f(0.98f, 0.95f, 0.92f) * u_sb1) * 0.72f));
u_env = (u_env + ((vec3f(0.90f, 0.95f, 1.02f) * u_sb2) * 0.68f));
}
} else {
{
u_env = (u_env + ((u_keyTint * u_sb1) * 2.25f));
u_env = (u_env + ((u_fillTint * u_sb2) * 1.50f));
u_env = (u_env + ((u_rimTint * u_sb3) * 1.15f));
}
}
}
}
u_env = mix(u_env, vec3f(0.018f), vec3f((u_negFill * mix(0.78f, 0.35f, u_blur))));
return u_env;
}
fn u_D_GGX(st__a0: f32, st__a1: f32) -> f32 {
var u_NdotH: f32 = st__a0;
var u_alpha: f32 = st__a1;
var u_a2: f32 = (u_alpha * u_alpha);
var u_d: f32 = (((u_NdotH * u_NdotH) * (u_a2 - 1.0f)) + 1.0f);
return (u_a2 / max(((u_PI * u_d) * u_d), 1e-5f));
}
fn u_G_SmithGGX(st__a0: f32, st__a1: f32, st__a2: f32) -> f32 {
var u_NdotV: f32 = st__a0;
var u_NdotL: f32 = st__a1;
var u_roughness: f32 = st__a2;
var u_r: f32 = (u_roughness + 1.0f);
var u_k: f32 = ((u_r * u_r) * 0.125f);
var u_gv: f32 = (u_NdotV / max(((u_NdotV * (1.0f - u_k)) + u_k), 1e-5f));
var u_gl: f32 = (u_NdotL / max(((u_NdotL * (1.0f - u_k)) + u_k), 1e-5f));
return (u_gv * u_gl);
}
fn u_F_Schlick(st__a0: f32, st__a1: vec3f) -> vec3f {
var u_cosTheta: f32 = st__a0;
var u_F0: vec3f = st__a1;
var u_f: f32 = pow(min(max((1.0f - u_cosTheta), 0.0f), 1.0f), 5.0f);
return (u_F0 + ((1.0f - u_F0) * u_f));
}
fn u_evalDirectLight(st__a0: vec3f, st__a1: vec3f, st__a2: vec3f, st__a3: vec3f, st__a4: vec3f, st__a5: vec3f, st__a6: f32, st__a7: f32) -> vec3f {
var u_N: vec3f = st__a0;
var u_V: vec3f = st__a1;
var u_L: vec3f = st__a2;
var u_lightCol: vec3f = st__a3;
var u_diffuseCol: vec3f = st__a4;
var u_F0: vec3f = st__a5;
var u_roughness: f32 = st__a6;
var u_metallic: f32 = st__a7;
var u_NdotL: f32 = max(dot(u_N, u_L), 0.0f);
if ((u_NdotL <= 0.0f)) {
return vec3f(0.0f);
}
var u_NdotV: f32 = max(dot(u_N, u_V), 0.001f);
var u_H: vec3f = normalize((u_V + u_L));
var u_NdotH: f32 = max(dot(u_N, u_H), 0.0f);
var u_HdotV: f32 = max(dot(u_H, u_V), 0.0f);
var u_alpha: f32 = max((u_roughness * u_roughness), 0.012f);
var u_D: f32 = u_D_GGX(u_NdotH, u_alpha);
var u_G: f32 = u_G_SmithGGX(u_NdotV, u_NdotL, u_roughness);
var u_F: vec3f = u_F_Schlick(u_HdotV, u_F0);
var u_spec: vec3f = (((u_D * u_G) * u_F) / max(((4.0f * u_NdotV) * u_NdotL), 1e-4f));
var u_kD: vec3f = ((1.0f - u_F) * (1.0f - u_metallic));
var u_diff: vec3f = ((u_kD * u_diffuseCol) * u_INV_PI);
return (((u_diff + u_spec) * u_lightCol) * u_NdotL);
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
fn u_main() {
var u_uv: vec2f = (((st__fragCoord).xy - (0.5f * (u_iResolution).xy)) / min(((u_iResolution).xy).x, ((u_iResolution).xy).y));
var u_drift: f32 = (sin((u_iTime * 0.25f)) * 0.06f);
var u_ro: vec3f;
var u_ta: vec3f;
var u_fov: f32;
if ((u_uCamMode == 1i)) {
{
u_ro = vec3f((0.56f + (u_drift * 0.35f)), 0.96f, (0.88f - (u_drift * 0.2f)));
u_ta = vec3f((-0.08f), 0.38f, 0.04f);
u_fov = 2.65f;
}
} else {
{
u_ro = vec3f((1.74f + u_drift), 1.80f, (2.38f - (u_drift * 0.4f)));
u_ta = vec3f(0.0f, 0.22f, 0.0f);
u_fov = 1.85f;
}
}
var u_ww: vec3f = normalize((u_ta - u_ro));
var u_uu: vec3f = normalize(cross(u_ww, vec3f(0.0f, 1.0f, 0.0f)));
var u_vv: vec3f = cross(u_uu, u_ww);
var u_rd: vec3f = normalize((((u_uu * (u_uv).x) + (u_vv * (u_uv).y)) + (u_ww * u_fov)));
var u_t: f32 = 0.0f;
var u_hit: bool = false;
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 128i))) { break; }
{
{
var u_p: vec3f = (u_ro + (u_rd * u_t));
var u_d: f32 = u_mapScene(u_p);
if ((u_d < 0.0005f)) {
{
u_hit = true;
break;
}
}
u_t = (u_t + (u_d * 0.92f));
if ((u_t > 18.0f)) {
break;
}
}
}
continuing {
u_i = (u_i + 1i);
}
}
}
var u_bgCol: vec3f = (u_sampleStudioEnv(u_rd, 0.72f, u_uLightMode) * 0.55f);
var u_vig: f32 = (1.0f - (0.28f * dot(u_uv, u_uv)));
var u_col: vec3f = (u_bgCol * min(max(u_vig, 0.55f), 1.0f));
if (u_hit) {
{
var u_p: vec3f = (u_ro + (u_rd * u_t));
var u_N: vec3f = u_calcNormal(u_p);
var u_V: vec3f = (-u_rd);
var u_dHero: f32 = u_mapHero(u_p);
var u_isBench: bool = ((u_p).y <= (u_dHero + 0.001f));
var u_keyDir: vec3f;
var u_fillDir: vec3f;
var u_rimDir: vec3f;
var u_keyCol: vec3f;
var u_fillCol: vec3f;
var u_rimCol: vec3f;
if ((u_uLightMode == 1i)) {
{
u_keyDir = normalize(vec3f((-0.35f), 0.84f, 0.42f));
u_fillDir = normalize(vec3f(0.80f, 0.46f, 0.38f));
u_rimDir = normalize(vec3f((-0.18f), 0.55f, (-0.82f)));
u_keyCol = vec3f(2.55f);
u_fillCol = vec3f(1.05f);
u_rimCol = vec3f(1.15f);
}
} else {
if ((u_uLightMode == 2i)) {
{
u_keyDir = normalize(vec3f(0.90f, 0.24f, (-0.36f)));
u_fillDir = normalize(vec3f((-0.55f), 0.72f, 0.42f));
u_rimDir = normalize(vec3f((-0.20f), 0.48f, (-0.85f)));
u_keyCol = vec3f(3.15f, 2.94f, 2.68f);
u_fillCol = vec3f(0.68f, 0.74f, 0.84f);
u_rimCol = vec3f(1.10f, 1.14f, 1.22f);
}
} else {
if ((u_uLightMode == 3i)) {
{
u_keyDir = normalize(vec3f((-0.18f), 0.48f, (-0.86f)));
u_fillDir = normalize(vec3f(0.72f, 0.58f, 0.38f));
u_rimDir = normalize(vec3f((-0.78f), 0.42f, 0.46f));
u_keyCol = vec3f(3.20f, 3.26f, 3.38f);
u_fillCol = vec3f(0.82f, 0.80f, 0.78f);
u_rimCol = vec3f(0.95f, 1.00f, 1.08f);
}
} else {
{
u_keyDir = normalize(vec3f((-0.34f), 0.84f, 0.43f));
u_fillDir = normalize(vec3f(0.82f, 0.45f, 0.36f));
u_rimDir = normalize(vec3f((-0.18f), 0.54f, (-0.82f)));
u_keyCol = vec3f(2.68f, 2.58f, 2.46f);
u_fillCol = vec3f(0.96f, 1.04f, 1.16f);
u_rimCol = vec3f(1.22f, 1.26f, 1.34f);
}
}
}
}
var u_shadowOrig: vec3f = (u_p + (u_N * 0.014f));
var u_shKey: f32 = u_softShadowHero(u_shadowOrig, u_keyDir, 5.0f, 9.0f);
var u_shFill: f32 = u_softShadowHero(u_shadowOrig, u_fillDir, 5.0f, 6.5f);
var u_ao: f32 = u_calcAO(u_p, u_N);
if (u_isBench) {
{
var u_g1: f32 = u_fbm3DLow(((u_p * 4.5f) + vec3f(2.1f, 0.0f, 5.4f)));
var u_g2: f32 = u_noise3D((u_p * 38.0f));
var u_radial: f32 = st__smoothstep_f32(3.8f, 0.4f, length((u_p).xz));
var u_benchAlbedo: vec3f = ((vec3f(0.052f, 0.054f, 0.058f) * mix(0.82f, 1.18f, u_g1)) * mix(0.92f, 1.08f, u_g2));
if ((u_uLightMode == 1i)) {
{
u_benchAlbedo = vec3f(dot(u_benchAlbedo, vec3f(0.2126f, 0.7152f, 0.0722f)));
}
}
var u_benchRough: f32 = min(max(((0.44f + ((u_g1 - 0.5f) * 0.12f)) + ((u_g2 - 0.5f) * 0.05f)), 0.32f), 0.58f);
var u_benchF0: vec3f = vec3f(0.04f);
var u_lit: vec3f = vec3f(0.0f);
u_lit = (u_lit + u_evalDirectLight(u_N, u_V, u_keyDir, (u_keyCol * u_shKey), u_benchAlbedo, u_benchF0, u_benchRough, 0.0f));
u_lit = (u_lit + u_evalDirectLight(u_N, u_V, u_fillDir, (u_fillCol * u_shFill), u_benchAlbedo, u_benchF0, u_benchRough, 0.0f));
u_lit = (u_lit + u_evalDirectLight(u_N, u_V, u_rimDir, (u_rimCol * (0.35f + (0.65f * u_shKey))), u_benchAlbedo, u_benchF0, u_benchRough, 0.0f));
var u_R: vec3f = reflect((-u_V), u_N);
var u_envSpec: vec3f = u_sampleStudioEnv(u_R, u_benchRough, u_uLightMode);
var u_envDiff: vec3f = u_sampleStudioEnv(u_N, 0.92f, u_uLightMode);
var u_F: vec3f = u_F_Schlick(max(dot(u_N, u_V), 0.0f), u_benchF0);
var u_blockProx: f32 = st__smoothstep_f32(0.0f, 0.55f, u_dHero);
u_lit = (u_lit + (((u_benchAlbedo * u_envDiff) * u_ao) * 0.65f));
u_lit = (u_lit + (((u_envSpec * u_F) * u_ao) * mix(0.22f, 0.55f, u_blockProx)));
var u_fog: f32 = (1.0f - exp((((-0.022f) * u_t) * u_t)));
u_col = mix((u_lit * mix(0.68f, 1.0f, u_radial)), u_bgCol, vec3f(min(max(u_fog, 0.0f), 1.0f)));
}
} else {
{
var u_mat: t_OxideSample = u_sampleCaseHardenedSteel(u_p, u_N, u_V);
var u_mN: vec3f = u_mat.u_microN;
var u_lit: vec3f = vec3f(0.0f);
u_lit = (u_lit + u_evalDirectLight(u_mN, u_V, u_keyDir, (u_keyCol * u_shKey), u_mat.u_diffuseTint, u_mat.u_f0, u_mat.u_roughness, 0.92f));
u_lit = (u_lit + u_evalDirectLight(u_mN, u_V, u_fillDir, (u_fillCol * u_shFill), u_mat.u_diffuseTint, u_mat.u_f0, u_mat.u_roughness, 0.92f));
u_lit = (u_lit + u_evalDirectLight(u_mN, u_V, u_rimDir, u_rimCol, u_mat.u_diffuseTint, u_mat.u_f0, u_mat.u_roughness, 0.92f));
var u_R: vec3f = reflect((-u_V), u_mN);
var u_NdotV: f32 = max(dot(u_mN, u_V), 0.0f);
var u_F_env: vec3f = u_F_Schlick(u_NdotV, u_mat.u_f0);
var u_envSharp: vec3f = u_sampleStudioEnv(u_R, u_mat.u_roughness, u_uLightMode);
var u_envBroad: vec3f = u_sampleStudioEnv(u_R, min(0.85f, ((u_mat.u_roughness * 2.1f) + 0.14f)), u_uLightMode);
var u_envSpec: vec3f = mix(u_envSharp, u_envBroad, vec3f(0.32f));
var u_benchBounceMask: f32 = st__smoothstep_f32(0.15f, (-0.45f), (u_R).y);
var u_benchBounce: vec3f = (vec3f(0.045f, 0.048f, 0.054f) * (1.0f + (0.35f * u_shKey)));
if ((u_uLightMode == 1i)) {
{
u_benchBounce = vec3f(dot(u_benchBounce, vec3f(0.2126f, 0.7152f, 0.0722f)));
}
}
u_envSpec = mix(u_envSpec, u_benchBounce, vec3f((u_benchBounceMask * 0.55f)));
var u_specAO: f32 = min(max(pow(u_ao, 0.85f), 0.14f), 1.0f);
u_lit = (u_lit + (((u_envSpec * u_F_env) * u_specAO) * 1.18f));
var u_envDiff: vec3f = u_sampleStudioEnv(u_mN, 0.95f, u_uLightMode);
u_lit = (u_lit + (((u_mat.u_diffuseTint * u_envDiff) * u_ao) * 0.55f));
u_col = u_lit;
}
}
}
}
if ((u_uLightMode == 1i)) {
{
u_col = vec3f(dot(u_col, vec3f(0.2126f, 0.7152f, 0.0722f)));
}
}
u_col = (u_col * 0.96f);
u_col = (u_acesToneMap(u_col) * 0.88f);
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
