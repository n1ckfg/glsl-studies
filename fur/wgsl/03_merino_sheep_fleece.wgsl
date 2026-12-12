// Ported from fur/lib/03_merino_sheep_fleece.glsl with glsl-to-wgsl (naga-backed)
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
var<private> u_uCamPos: vec3f;
var<private> u_uCamTarget: vec3f;
var<private> u_uCamFov: f32;
var<private> u_uLightMode: i32;
var<private> u_uColorMode: i32;
var<private> u_uDensity: f32;
var<private> u_uLength: f32;
var<private> u_uModeParam: f32;
var<private> u_uSeed: f32;
var<private> u_uDebugMode: i32;
var<private> u_uBgColor: vec3f;
var<private> u_fragColor: vec4f;
const u_PI: f32 = 3.14159265359f;
struct t_FurSpec {
  u_furHeight: f32,
  u_stapleFreq: f32,
  u_crimpFreq: f32,
  u_density: f32,
  u_beta: f32,
  u_partAmount: f32,
  u_seed: f32,
  u_colorMode: i32,
  u_lightMode: i32,
}
struct st__Out {
  @location(0) u_fragColor: vec4f,
}
fn st__smoothstep_f32(a: f32, b: f32, x: f32) -> f32 { let up = select(x >= a, x <= a, (bitcast<u32>(b) & ~bitcast<u32>(a) & u32(0x80000000u)) != u32(0u)); let t = select(clamp((x - a) / (b - a), f32(0.0f), f32(1.0f)), select(f32(0.0f), f32(1.0f), up), a == b); return t * t * (3.0f - 2.0f * t); }
fn u_furSpecDefault() -> t_FurSpec {
var u_s: t_FurSpec;
var u_lenMul: f32 = min(max(select(1.0f, u_uLength, (u_uLength > 0.0f)), 0.35f), 2.0f);
var u_denMul: f32 = min(max(select(1.0f, u_uDensity, (u_uDensity > 0.0f)), 0.35f), 2.0f);
u_s.u_furHeight = (0.145f * u_lenMul);
u_s.u_stapleFreq = (5.4f * mix(0.85f, 1.15f, min(max(((u_denMul - 0.35f) / 1.65f), 0.0f), 1.0f)));
u_s.u_crimpFreq = (42.0f * u_lenMul);
u_s.u_density = u_denMul;
u_s.u_beta = 0.36f;
u_s.u_partAmount = min(max(u_uModeParam, 0.0f), 1.0f);
u_s.u_seed = u_uSeed;
u_s.u_colorMode = u_uColorMode;
u_s.u_lightMode = u_uLightMode;
return u_s;
}
fn u_hash12(st__a0: vec2f) -> f32 {
var u_p: vec2f = st__a0;
var u_q: vec3f = fract(((u_p).xyx * 0.1031f));
u_q = (u_q + dot(u_q, ((u_q).yzx + 33.33f)));
return fract((((u_q).x + (u_q).y) * (u_q).z));
}
fn u_hash13(st__a0: vec3f) -> f32 {
var u_q: vec3f = st__a0;
u_q = fract((u_q * 0.1031f));
u_q = (u_q + dot(u_q, ((u_q).zyx + 31.32f)));
return fract((((u_q).x + (u_q).y) * (u_q).z));
}
fn u_hash33(st__a0: vec3f) -> vec3f {
var u_q: vec3f = st__a0;
u_q = fract((u_q * vec3f(0.1031f, 0.1030f, 0.0973f)));
u_q = (u_q + dot(u_q, ((u_q).yxz + 33.33f)));
return fract((((u_q).xxy + (u_q).yxx) * (u_q).zyx));
}
fn u_vnoise3(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_i: vec3f = floor(u_p);
var u_f: vec3f = (u_p - u_i);
u_f = ((u_f * u_f) * (3.0f - (2.0f * u_f)));
return mix(mix(mix(u_hash13(u_i), u_hash13((u_i + vec3f(f32(1i), f32(0i), f32(0i)))), (u_f).x), mix(u_hash13((u_i + vec3f(f32(0i), f32(1i), f32(0i)))), u_hash13((u_i + vec3f(f32(1i), f32(1i), f32(0i)))), (u_f).x), (u_f).y), mix(mix(u_hash13((u_i + vec3f(f32(0i), f32(0i), f32(1i)))), u_hash13((u_i + vec3f(f32(1i), f32(0i), f32(1i)))), (u_f).x), mix(u_hash13((u_i + vec3f(f32(0i), f32(1i), f32(1i)))), u_hash13((u_i + vec3f(f32(1i), f32(1i), f32(1i)))), (u_f).x), (u_f).y), (u_f).z);
}
fn u_fbm3(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_a: f32 = 0.5f;
var u_s: f32 = 0.0f;
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 4i))) { break; }
{
{
u_s = (u_s + (u_a * u_vnoise3(u_p)));
u_p = ((u_p * 2.03f) + vec3f(3.1f, 1.7f, 5.3f));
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
fn u_voronoiStaple(st__a0: vec3f, st__a1: f32, u_cellRnd: ptr<function, vec3f>, u_toCenter: ptr<function, vec3f>) -> vec3f {
var u_x: vec3f = st__a0;
var u_jitter: f32 = st__a1;
var u_n: vec3f = floor(u_x);
var u_f: vec3f = (u_x - u_n);
var u_mg: vec3f = vec3f(0.0f);
var u_mr: vec3f = vec3f(0.0f);
var u_md: f32 = 8.0f;
{
var u_k: i32 = (-1i);
loop {
if (!((u_k <= 1i))) { break; }
{
{
var u_j: i32 = (-1i);
loop {
if (!((u_j <= 1i))) { break; }
{
{
var u_i: i32 = (-1i);
loop {
if (!((u_i <= 1i))) { break; }
{
{
var u_g: vec3f = vec3f(f32(u_i), f32(u_j), f32(u_k));
var u_r: vec3f = (((u_g + 0.5f) + (u_jitter * (u_hash33((u_n + u_g)) - 0.5f))) - u_f);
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
continuing {
u_j = (u_j + 1i);
}
}
}
}
continuing {
u_k = (u_k + 1i);
}
}
}
var u_me: f32 = 8.0f;
{
var u_k: i32 = (-1i);
loop {
if (!((u_k <= 1i))) { break; }
{
{
var u_j: i32 = (-1i);
loop {
if (!((u_j <= 1i))) { break; }
{
{
var u_i: i32 = (-1i);
loop {
if (!((u_i <= 1i))) { break; }
{
{
if ((((u_i == 0i) & (u_j == 0i)) & (u_k == 0i))) {
continue;
}
var u_g: vec3f = (u_mg + vec3f(f32(u_i), f32(u_j), f32(u_k)));
var u_r: vec3f = (((u_g + 0.5f) + (u_jitter * (u_hash33((u_n + u_g)) - 0.5f))) - u_f);
var u_dr: vec3f = (u_r - u_mr);
var u_dr2: f32 = dot(u_dr, u_dr);
if ((u_dr2 > 1e-5f)) {
{
u_me = min(u_me, ((0.5f * (dot(u_r, u_r) - u_md)) * inverseSqrt(u_dr2)));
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
continuing {
u_j = (u_j + 1i);
}
}
}
}
continuing {
u_k = (u_k + 1i);
}
}
}
(*u_cellRnd) = u_hash33(((u_n + u_mg) + 17.3f));
(*u_toCenter) = u_mr;
return vec3f(u_me, sqrt(u_md), u_hash13((u_n + u_mg)));
}
fn u_furBaseSDF(st__a0: vec3f, st__a1: t_FurSpec) -> f32 {
var u_p: vec3f = st__a0;
var u_s: t_FurSpec = st__a1;
var u_r: vec3f = vec3f(0.66f, 0.52f, 0.48f);
var u_qn: vec3f = (u_p / u_r);
var u_k0: f32 = length(u_qn);
var u_k1: f32 = length((u_qn / u_r));
var u_dEll: f32 = ((u_k0 * (u_k0 - 1.0f)) / max(u_k1, 1e-4f));
var u_bodyRoll: f32 = (0.010f * (u_vnoise3(((u_p * 2.5f) + u_s.u_seed)) - 0.5f));
return (u_dEll + u_bodyRoll);
}
fn u_furOuterBound(st__a0: vec3f, st__a1: t_FurSpec) -> f32 {
var u_p: vec3f = st__a0;
var u_s: t_FurSpec = st__a1;
return (u_furBaseSDF(u_p, u_s) - (u_s.u_furHeight * 1.32f));
}
fn u_baseNormal(st__a0: vec3f, st__a1: t_FurSpec) -> vec3f {
var u_p: vec3f = st__a0;
var u_s: t_FurSpec = st__a1;
var u_e: vec2f = vec2f(2.0e-3f, (-2.0e-3f));
return normalize((((((u_e).xyy * u_furBaseSDF((u_p + (u_e).xyy), u_s)) + ((u_e).yyx * u_furBaseSDF((u_p + (u_e).yyx), u_s))) + ((u_e).yxy * u_furBaseSDF((u_p + (u_e).yxy), u_s))) + ((u_e).xxx * u_furBaseSDF((u_p + (u_e).xxx), u_s))));
}
fn u_furFlowDir(st__a0: vec3f, st__a1: vec3f, st__a2: t_FurSpec) -> vec3f {
var u_p: vec3f = st__a0;
var u_n: vec3f = st__a1;
var u_s: t_FurSpec = st__a2;
var u_grav: vec3f = vec3f(0.18f, (-0.92f), (-0.05f));
var u_t: vec3f = (u_grav - (u_n * dot(u_grav, u_n)));
var u_tl: f32 = length(u_t);
if ((u_tl < 1e-4f)) {
u_t = normalize(cross(u_n, vec3f(0.0f, 0.0f, 1.0f)));
} else {
u_t = (u_t / u_tl);
}
return u_t;
}
fn u_furSample(st__a0: vec3f, st__a1: vec3f, st__a2: f32, st__a3: f32, st__a4: t_FurSpec, u_tangent: ptr<function, vec3f>, u_albedo: ptr<function, vec3f>, u_rough: ptr<function, f32>, u_compId: ptr<function, i32>) -> vec4f {
var u_p: vec3f = st__a0;
var u_n: vec3f = st__a1;
var u_h: f32 = st__a2;
var u_hNorm: f32 = st__a3;
var u_s: t_FurSpec = st__a4;
var u_flow: vec3f = u_furFlowDir(u_p, u_n, u_s);
var u_bitan: vec3f = normalize(cross(u_n, u_flow));
var u_slump: f32 = (u_h * (0.28f + (0.22f * u_hNorm)));
var u_pRoot: vec3f = ((u_p - (u_n * u_h)) - (u_flow * u_slump));
var u_warp1: vec3f = vec3f((u_fbm3(((u_pRoot * 3.1f) + vec3f(u_s.u_seed, 1.2f, 4.5f))) - 0.5f), (u_fbm3(((u_pRoot * 3.1f) + vec3f(5.3f, u_s.u_seed, 2.1f))) - 0.5f), (u_fbm3(((u_pRoot * 3.1f) + vec3f(2.7f, 6.4f, u_s.u_seed))) - 0.5f));
var u_stapleCoord: vec3f = ((u_pRoot + (u_warp1 * 0.14f)) * u_s.u_stapleFreq);
var u_cRnd: vec3f;
var u_toC: vec3f;
var st__t0: vec3f = u_cRnd;
var st__t1: vec3f = u_toC;
let st__t2: vec3f = u_voronoiStaple(u_stapleCoord, 0.88f, &st__t0, &st__t1);
u_cRnd = st__t0;
u_toC = st__t1;
var u_vor: vec3f = st__t2;
var u_edgeDist: f32 = (u_vor).x;
var u_f1: f32 = (u_vor).y;
var u_stapleId: f32 = (u_vor).z;
var u_subRnd: vec3f;
var u_subToC: vec3f;
var st__t3: vec3f = u_subRnd;
var st__t4: vec3f = u_subToC;
let st__t5: vec3f = u_voronoiStaple(((u_stapleCoord * 2.15f) + vec3f(7.1f, 3.3f, 11.4f)), 0.85f, &st__t3, &st__t4);
u_subRnd = st__t3;
u_subToC = st__t4;
var u_subVor: vec3f = st__t5;
var u_stapleTop: f32 = ((0.66f + (0.24f * (u_cRnd).x)) + (0.08f * ((u_subRnd).x - 0.5f)));
var u_crownDome: f32 = mix(0.72f, 1.00f, st__smoothstep_f32(0.0f, 0.24f, u_edgeDist));
var u_gapWidth: f32 = mix(0.010f, (0.070f + (0.085f * u_s.u_partAmount)), st__smoothstep_f32(0.18f, 0.88f, u_hNorm));
var u_subGap: f32 = mix(0.0f, (0.048f + (0.03f * u_s.u_partAmount)), st__smoothstep_f32(0.42f, 0.90f, u_hNorm));
var u_edgeNoise: f32 = (((u_vnoise3(((u_p * 24.0f) + vec3f((u_stapleId * 13.0f)))) - 0.5f) * 0.085f) + ((u_vnoise3(((u_p * 54.0f) + vec3f((u_stapleId * 7.0f)))) - 0.5f) * 0.038f));
var u_stapleMask: f32 = st__smoothstep_f32((u_gapWidth - 0.035f), (u_gapWidth + 0.075f), (u_edgeDist + u_edgeNoise));
var u_subMask: f32 = mix(0.68f, 1.0f, st__smoothstep_f32((u_subGap - 0.015f), (u_subGap + 0.045f), (u_subVor).x));
var u_crimpPhase: f32 = ((u_stapleId * 27.3f) + ((u_cRnd).y * 6.2831f));
var u_crimpAxis1: vec3f = normalize(((u_flow * cos(((u_cRnd).z * 6.2831f))) + (u_bitan * sin(((u_cRnd).z * 6.2831f)))));
var u_crimpAxis2: vec3f = normalize(cross(u_n, u_crimpAxis1));
var u_crimpWave: f32 = sin(((u_hNorm * u_s.u_crimpFreq) + u_crimpPhase));
var u_crimpWave2: f32 = cos(((((u_hNorm * u_s.u_crimpFreq) * 0.97f) + u_crimpPhase) + 1.3f));
var u_pCrimped: vec3f = ((u_pRoot + (u_crimpAxis1 * (u_crimpWave * 0.010f))) + (u_crimpAxis2 * (u_crimpWave2 * 0.0065f)));
var u_fineFibres: f32 = u_vnoise3(((u_pCrimped * 78.0f) + vec3f(0.0f, (u_hNorm * 16.0f), 0.0f)));
var u_tipCurl: f32 = u_vnoise3(((u_pRoot * 34.0f) + (u_warp1 * 3.5f)));
var u_tipMicro: f32 = u_vnoise3(((u_p * 95.0f) + ((u_crimpAxis1 * u_crimpWave) * 1.6f)));
var u_microFuzz: f32 = u_vnoise3(((u_p * 145.0f) + vec3f((u_stapleId * 9.0f))));
var u_crownFibre: f32 = (((0.45f * u_tipCurl) + (0.35f * u_tipMicro)) + (0.20f * u_microFuzz));
var u_localTop: f32 = ((((u_stapleTop * u_crownDome) + ((u_tipCurl - 0.5f) * 0.13f)) + ((u_tipMicro - 0.5f) * 0.075f)) + ((u_fineFibres - 0.5f) * 0.045f));
var u_heightMask: f32 = st__smoothstep_f32((u_localTop + 0.04f), (u_localTop - 0.065f), u_hNorm);
var u_coreWool: f32 = ((u_stapleMask * u_subMask) * u_heightMask);
var u_wallZone: f32 = (st__smoothstep_f32(0.26f, 0.03f, u_edgeDist) * st__smoothstep_f32(0.12f, 0.88f, u_hNorm));
var u_crimpRidge: f32 = (0.5f + (0.5f * sin((((u_hNorm * u_s.u_crimpFreq) + u_crimpPhase) + ((u_fineFibres - 0.5f) * 2.8f)))));
var u_texMod: f32 = mix((0.48f + (0.56f * u_crownFibre)), (0.42f + (0.60f * u_crimpRidge)), u_wallZone);
u_texMod = (u_texMod * (0.68f + (0.40f * u_fineFibres)));
var u_haloZone: f32 = (((st__smoothstep_f32((u_localTop - 0.04f), (u_localTop + 0.01f), u_hNorm) * st__smoothstep_f32((u_localTop + 0.07f), (u_localTop + 0.01f), u_hNorm)) * u_stapleMask) * st__smoothstep_f32(1.0f, 0.92f, u_hNorm));
var u_flyaway: f32 = ((u_haloZone * st__smoothstep_f32(0.50f, 0.86f, u_microFuzz)) * 0.36f);
var u_bridgeFibre: f32 = ((((((1.0f - u_stapleMask) * u_heightMask) * st__smoothstep_f32(0.0f, 0.09f, u_edgeDist)) * st__smoothstep_f32(0.18f, 0.80f, u_hNorm)) * st__smoothstep_f32(0.68f, 0.92f, u_tipMicro)) * 0.32f);
var u_baseWool: f32 = (st__smoothstep_f32(0.24f, 0.02f, u_hNorm) * 0.92f);
var u_density: f32 = max(max((u_coreWool * u_texMod), max(u_flyaway, u_bridgeFibre)), u_baseWool);
u_density = min(max((u_density * u_s.u_density), 0.0f), 1.0f);
var u_stapleLean: vec3f = (((u_cRnd).yzx - 0.5f) * 0.38f);
u_stapleLean = (u_stapleLean - (u_n * dot(u_stapleLean, u_n)));
var u_crimpDeriv: f32 = (cos(((u_hNorm * u_s.u_crimpFreq) + u_crimpPhase)) * 0.45f);
var u_crimpTilt: vec3f = ((u_crimpAxis1 * u_crimpDeriv) + (u_crimpAxis2 * ((-sin(((u_hNorm * u_s.u_crimpFreq) + u_crimpPhase))) * 0.28f)));
var u_tipBend: f32 = st__smoothstep_f32((u_localTop - 0.16f), u_localTop, u_hNorm);
var u_tipDir: vec3f = normalize((((u_toC - (u_n * dot(u_toC, u_n))) + (u_flow * 0.25f)) + 1e-4f));
(*u_tangent) = normalize((((((u_n * mix(1.0f, 0.35f, u_tipBend)) + (u_flow * 0.28f)) + u_stapleLean) + u_crimpTilt) + (u_tipDir * (0.55f * u_tipBend))));
var u_tipWeather: f32 = st__smoothstep_f32(0.55f, 0.98f, u_hNorm);
var u_fissureClean: f32 = st__smoothstep_f32(0.02f, 0.14f, u_edgeDist);
if ((u_s.u_colorMode == 1i)) {
{
var u_v: f32 = mix(0.36f, 0.55f, ((0.5f * u_tipCurl) + (0.5f * u_crimpRidge)));
u_v = (u_v * mix(0.68f, 1.04f, st__smoothstep_f32(0.0f, 0.85f, u_hNorm)));
u_v = (u_v * mix(0.76f, 1.02f, u_fissureClean));
(*u_albedo) = vec3f(u_v);
(*u_rough) = u_s.u_beta;
(*u_compId) = select(0i, 1i, (u_wallZone > 0.4f));
}
} else {
if ((u_s.u_colorMode == 2i)) {
{
(*u_albedo) = (0.35f + (0.45f * u_cRnd));
(*u_rough) = 0.35f;
(*u_compId) = i32((u_stapleId * 16.0f));
}
} else {
{
var u_innerIvory: vec3f = vec3f(0.84f, 0.81f, 0.74f);
var u_lanolinMid: vec3f = vec3f(0.77f, 0.72f, 0.61f);
var u_weatheredTip: vec3f = vec3f(0.64f, 0.59f, 0.49f);
var u_baseWoolCol: vec3f = mix(u_innerIvory, u_lanolinMid, vec3f(st__smoothstep_f32(0.2f, 0.75f, u_hNorm)));
u_baseWoolCol = mix(u_baseWoolCol, u_weatheredTip, vec3f((u_tipWeather * (0.45f + (0.45f * (u_cRnd).y)))));
u_baseWoolCol = (u_baseWoolCol * (0.90f + (0.20f * (u_cRnd).z)));
u_baseWoolCol = (u_baseWoolCol * mix((0.76f + (0.36f * u_crownFibre)), (0.70f + (0.42f * u_crimpRidge)), u_wallZone));
u_baseWoolCol = (u_baseWoolCol * mix(0.54f, 1.0f, st__smoothstep_f32(0.0f, 0.13f, u_edgeDist)));
(*u_albedo) = u_baseWoolCol;
(*u_rough) = mix(u_s.u_beta, (u_s.u_beta * 1.18f), u_tipWeather);
(*u_compId) = select(select(0i, 1i, (u_wallZone > 0.45f)), 2i, (u_flyaway > (u_coreWool * 0.5f)));
}
}
}
return vec4f((*u_albedo), u_density);
}
fn u_gaussLobe(st__a0: f32, st__a1: f32) -> f32 {
var u_x: f32 = st__a0;
var u_b: f32 = st__a1;
return (exp(((((-0.5f) * u_x) * u_x) / (u_b * u_b))) / (u_b * 2.5066283f));
}
fn u_furShadeFibre(st__a0: vec3f, st__a1: vec3f, st__a2: vec3f, st__a3: vec3f, st__a4: vec3f, st__a5: f32, st__a6: f32, st__a7: f32, st__a8: i32) -> vec3f {
var u_T: vec3f = st__a0;
var u_N: vec3f = st__a1;
var u_L: vec3f = st__a2;
var u_V: vec3f = st__a3;
var u_albedo: vec3f = st__a4;
var u_rough: f32 = st__a5;
var u_shadow: f32 = st__a6;
var u_scatter: f32 = st__a7;
var u_compId: i32 = st__a8;
var u_sI: f32 = min(max(dot(u_L, u_T), (-1.0f)), 1.0f);
var u_sR: f32 = min(max(dot(u_V, u_T), (-1.0f)), 1.0f);
var u_tI: f32 = asin(u_sI);
var u_tR: f32 = asin(u_sR);
var u_th: f32 = (0.5f * (u_tI + u_tR));
var u_td: f32 = (0.5f * (u_tI - u_tR));
var u_Lp: vec3f = (u_L - (u_T * u_sI));
var u_Vp: vec3f = (u_V - (u_T * u_sR));
var u_cphi: f32 = min(max((dot(u_Lp, u_Vp) * inverseSqrt(max((dot(u_Lp, u_Lp) * dot(u_Vp, u_Vp)), 1e-8f))), (-1.0f)), 1.0f);
var u_chalf: f32 = sqrt((0.5f + (0.5f * u_cphi)));
var u_shalf: f32 = sqrt((0.5f - (0.5f * u_cphi)));
var u_cd: f32 = max(cos(u_td), 0.32f);
var u_cI: f32 = sqrt(max((1.0f - (u_sI * u_sI)), 0.0f));
var u_norm: f32 = (u_cI / (u_cd * u_cd));
var u_F: f32 = (0.042f + (0.958f * pow(min(max((1.0f - (u_cd * u_chalf)), 0.0f), 1.0f), 5.0f)));
var u_R: vec3f = (vec3f((((u_F * 0.14f) * u_chalf) * u_gaussLobe((u_th + 0.06f), u_rough))) * u_norm);
var u_nTT: f32 = ((exp((((-4.5f) * u_chalf) * u_chalf)) * 0.45f) + (pow(u_shalf, 6.0f) * 0.45f));
var u_TT: vec3f = (((((u_albedo * (1.0f - u_F)) * 0.34f) * u_nTT) * u_gaussLobe((u_th - 0.03f), (u_rough * 0.95f))) * u_norm);
var u_nl: f32 = min(max(((dot(u_N, u_L) + 0.45f) / 1.45f), 0.0f), 1.0f);
var u_diff: vec3f = ((u_albedo * ((0.64f * u_nl) + ((0.36f * u_cI) * u_nl))) * 0.88f);
var u_wrapBack: f32 = min(max(((dot(u_N, u_L) + 0.72f) / 1.72f), 0.0f), 1.0f);
var u_ms: vec3f = (((u_albedo * u_albedo) * u_wrapBack) * 0.24f);
var u_spec: vec3f = (min(max(u_R, vec3f(0.0f)), vec3f(0.55f)) * 0.32f);
var u_trans: vec3f = ((min(max(u_TT, vec3f(0.0f)), vec3f(0.70f)) * u_scatter) * 0.72f);
return ((((u_diff + u_ms) * u_shadow) + (u_spec * u_shadow)) + u_trans);
}
fn u_getLights(st__a0: i32, u_L1: ptr<function, vec3f>, u_C1: ptr<function, vec3f>, u_L2: ptr<function, vec3f>, u_C2: ptr<function, vec3f>, u_amb: ptr<function, vec3f>) {
var u_mode: i32 = st__a0;
if ((u_mode == 1i)) {
{
(*u_L1) = normalize(vec3f(0.58f, 0.72f, 0.62f));
(*u_C1) = vec3f(1.48f);
(*u_L2) = normalize(vec3f((-0.70f), 0.35f, (-0.45f)));
(*u_C2) = vec3f(0.52f);
(*u_amb) = vec3f(0.22f);
}
} else {
if ((u_mode == 2i)) {
{
(*u_L1) = normalize(vec3f(0.92f, 0.18f, (-0.32f)));
(*u_C1) = vec3f(1.95f, 1.88f, 1.78f);
(*u_L2) = normalize(vec3f((-0.65f), 0.45f, 0.55f));
(*u_C2) = vec3f(0.20f, 0.22f, 0.25f);
(*u_amb) = vec3f(0.10f);
}
} else {
if ((u_mode == 3i)) {
{
(*u_L1) = normalize(vec3f((-0.22f), 0.48f, (-0.88f)));
(*u_C1) = vec3f(2.15f, 2.08f, 1.96f);
(*u_L2) = normalize(vec3f(0.55f, 0.35f, 0.75f));
(*u_C2) = vec3f(0.30f, 0.32f, 0.36f);
(*u_amb) = vec3f(0.11f);
}
} else {
{
(*u_L1) = normalize(vec3f(0.60f, 0.74f, 0.56f));
(*u_C1) = vec3f(1.55f, 1.49f, 1.39f);
(*u_L2) = normalize(vec3f((-0.72f), 0.38f, (-0.58f)));
(*u_C2) = vec3f(0.52f, 0.57f, 0.65f);
(*u_amb) = vec3f(0.20f, 0.21f, 0.22f);
}
}
}
}
}
fn u_studioBackdrop(st__a0: vec3f, st__a1: vec3f, st__a2: t_FurSpec) -> vec3f {
var u_ro: vec3f = st__a0;
var u_rd: vec3f = st__a1;
var u_s: t_FurSpec = st__a2;
if (((u_uBgColor).x >= 0.0f)) {
return u_uBgColor;
}
var u_g: f32 = min(max((((u_rd).y * 0.5f) + 0.5f), 0.0f), 1.0f);
var u_sky: vec3f = mix(vec3f(0.17f, 0.175f, 0.185f), vec3f(0.28f, 0.29f, 0.31f), vec3f(st__smoothstep_f32(0.25f, 0.9f, u_g)));
if (((u_rd).y < (-0.001f))) {
{
var u_tf: f32 = (((-0.78f) - (u_ro).y) / (u_rd).y);
if (((u_tf > 0.0f) & (u_tf < 18.0f))) {
{
var u_fp: vec3f = (u_ro + (u_rd * u_tf));
var u_r2: f32 = dot((u_fp).xz, (u_fp).xz);
var u_sh: f32 = (1.0f - (0.50f * exp(((-u_r2) * 1.1f))));
var u_flr: vec3f = (vec3f(0.21f, 0.21f, 0.205f) * u_sh);
return mix(u_sky, u_flr, vec3f(exp(((-u_tf) * 0.14f))));
}
}
}
}
return u_sky;
}
fn u_furRender(st__a0: vec3f, st__a1: vec3f, st__a2: t_FurSpec) -> vec3f {
var u_ro: vec3f = st__a0;
var u_rd: vec3f = st__a1;
var u_s: t_FurSpec = st__a2;
var u_bg: vec3f = u_studioBackdrop(u_ro, u_rd, u_s);
var u_bRad: f32 = (1.25f + (u_s.u_furHeight * 1.45f));
var u_b: f32 = dot(u_ro, u_rd);
var u_c: f32 = (dot(u_ro, u_ro) - (u_bRad * u_bRad));
var u_disc: f32 = ((u_b * u_b) - u_c);
if ((u_disc < 0.0f)) {
return u_bg;
}
var u_tNear: f32 = max(0.0f, ((-u_b) - sqrt(u_disc)));
var u_tFar: f32 = ((-u_b) + sqrt(u_disc));
if ((u_tFar <= 0.0f)) {
return u_bg;
}
var u_t: f32 = u_tNear;
var u_hitEnv: bool = false;
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 48i))) { break; }
{
{
var u_d: f32 = u_furOuterBound((u_ro + (u_rd * u_t)), u_s);
if ((u_d < 0.002f)) {
{
u_hitEnv = true;
break;
}
}
u_t = (u_t + max((u_d * 0.85f), 0.005f));
if ((u_t > u_tFar)) {
break;
}
}
}
continuing {
u_i = (u_i + 1i);
}
}
}
if ((!u_hitEnv)) {
return u_bg;
}
var u_L1: vec3f;
var u_C1: vec3f;
var u_L2: vec3f;
var u_C2: vec3f;
var u_amb: vec3f;
var st__t6: vec3f = u_L1;
var st__t7: vec3f = u_C1;
var st__t8: vec3f = u_L2;
var st__t9: vec3f = u_C2;
var st__t10: vec3f = u_amb;
u_getLights(u_s.u_lightMode, &st__t6, &st__t7, &st__t8, &st__t9, &st__t10);
u_L1 = st__t6;
u_C1 = st__t7;
u_L2 = st__t8;
u_C2 = st__t9;
u_amb = st__t10;
var u_jitter: f32 = u_hash12(((st__fragCoord).xy + (fract(u_iTime) * 17.0f)));
var u_stepBase: f32 = min(max((u_s.u_furHeight / 28.0f), 0.0032f), 0.0095f);
u_t = (u_t + (u_jitter * u_stepBase));
var u_accum: vec3f = vec3f(0.0f);
var u_trans: f32 = 1.0f;
var u_volSteps: i32 = 0i;
var u_hitSkin: bool = false;
var u_skinPos: vec3f = vec3f(0.0f);
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 84i))) { break; }
{
{
u_volSteps = u_i;
if (((u_trans < 0.015f) | (u_t > u_tFar))) {
break;
}
var u_p: vec3f = (u_ro + (u_rd * u_t));
var u_dBase: f32 = u_furBaseSDF(u_p, u_s);
if ((u_dBase <= 0.0f)) {
{
u_hitSkin = true;
u_skinPos = (u_p - (u_rd * (u_dBase * 0.5f)));
break;
}
}
if ((u_dBase > (u_s.u_furHeight * 1.35f))) {
{
u_t = (u_t + max(((u_dBase - (u_s.u_furHeight * 1.30f)) * 0.75f), (u_stepBase * 1.4f)));
continue;
}
}
var u_hNorm: f32 = max((u_dBase / max(u_s.u_furHeight, 1e-4f)), 0.0f);
var u_n: vec3f = u_baseNormal(u_p, u_s);
var u_T: vec3f;
var u_alb: vec3f;
var u_rough: f32;
var u_compId: i32;
var st__t11: vec3f = u_T;
var st__t12: vec3f = u_alb;
var st__t13: f32 = u_rough;
var st__t14: i32 = u_compId;
let st__t15: vec4f = u_furSample(u_p, u_n, u_dBase, u_hNorm, u_s, &st__t11, &st__t12, &st__t13, &st__t14);
u_T = st__t11;
u_alb = st__t12;
u_rough = st__t13;
u_compId = st__t14;
var u_samp: vec4f = st__t15;
if (((u_samp).w > 0.008f)) {
{
var u_pL: vec3f = (u_p + (u_L1 * (u_s.u_furHeight * 0.24f)));
var u_dBaseL: f32 = u_furBaseSDF(u_pL, u_s);
var u_hNormL: f32 = max((u_dBaseL / max(u_s.u_furHeight, 1e-4f)), 0.0f);
var u_occL: f32 = 0.0f;
if (((u_dBaseL > 0.0f) & (u_dBaseL < (u_s.u_furHeight * 1.30f)))) {
{
var u_Td: vec3f;
var u_albd: vec3f;
var u_rdum: f32;
var u_cid: i32;
var st__t16: vec3f = u_Td;
var st__t17: vec3f = u_albd;
var st__t18: f32 = u_rdum;
var st__t19: i32 = u_cid;
let st__t20: vec4f = u_furSample(u_pL, u_n, u_dBaseL, u_hNormL, u_s, &st__t16, &st__t17, &st__t18, &st__t19);
u_Td = st__t16;
u_albd = st__t17;
u_rdum = st__t18;
u_cid = st__t19;
u_occL = (st__t20).w;
}
} else {
if ((u_dBaseL <= 0.0f)) {
{
u_occL = 1.0f;
}
}
}
var u_selfDepth: f32 = ((1.0f - u_hNorm) * (0.85f + (0.55f * u_s.u_density)));
var u_nDotL1: f32 = dot(u_n, u_L1);
var u_bodyVis1: f32 = st__smoothstep_f32((-0.24f), 0.25f, u_nDotL1);
var u_sh1: f32 = (exp((((-1.25f) * u_selfDepth) - (1.35f * u_occL))) * u_bodyVis1);
var u_sh2: f32 = (exp(((-1.05f) * u_selfDepth)) * st__smoothstep_f32((-0.30f), 0.35f, dot(u_n, u_L2)));
var u_rimScatter: f32 = (st__smoothstep_f32(0.45f, 0.96f, u_hNorm) * (1.0f - (0.55f * u_selfDepth)));
var u_lit: vec3f = (((u_furShadeFibre(u_T, u_n, u_L1, (-u_rd), u_alb, u_rough, u_sh1, u_rimScatter, u_compId) * u_C1) + (u_furShadeFibre(u_T, u_n, u_L2, (-u_rd), u_alb, u_rough, u_sh2, (u_rimScatter * 0.45f), u_compId) * u_C2)) + ((u_alb * u_amb) * mix(0.32f, 1.0f, u_hNorm)));
if ((u_uDebugMode == 1i)) {
u_lit = ((u_T * 0.5f) + 0.5f);
} else {
if ((u_uDebugMode == 2i)) {
u_lit = select(select(vec3f(0.3f, 0.45f, 0.8f), vec3f(0.2f, 0.75f, 0.5f), (u_compId == 1i)), vec3f(0.9f, 0.7f, 0.2f), (u_compId == 2i));
} else {
if ((u_uDebugMode == 3i)) {
u_lit = vec3f((f32(u_volSteps) / 84.0f), u_hNorm, 0.2f);
}
}
}
var u_sigmaT: f32 = (((u_samp).w * 42.0f) * (0.145f / max(u_s.u_furHeight, 0.03f)));
var u_alpha: f32 = (1.0f - exp(((-u_sigmaT) * u_stepBase)));
u_accum = (u_accum + ((u_trans * u_alpha) * u_lit));
u_trans = (u_trans * (1.0f - u_alpha));
}
}
u_t = (u_t + u_stepBase);
}
}
continuing {
u_i = (u_i + 1i);
}
}
}
if ((u_hitSkin & (u_trans > 0.01f))) {
{
var u_n: vec3f = u_baseNormal(u_skinPos, u_s);
var u_skinCol: vec3f = select(vec3f(0.42f, 0.36f, 0.31f), vec3f(0.20f), (u_s.u_colorMode == 1i));
var u_nl1: f32 = max(dot(u_n, u_L1), 0.0f);
var u_nl2: f32 = max(dot(u_n, u_L2), 0.0f);
var u_skinLit: vec3f = (u_skinCol * ((((u_C1 * u_nl1) * 0.22f) + ((u_C2 * u_nl2) * 0.18f)) + (u_amb * 0.30f)));
u_accum = (u_accum + (u_trans * u_skinLit));
u_trans = 0.0f;
}
}
return (u_accum + (u_trans * u_bg));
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
var u_res: vec2f = max((u_iResolution).xy, vec2f(1.0f));
var u_uv: vec2f = (((st__fragCoord).xy - (0.5f * u_res)) / (u_res).y);
var u_ro: vec3f = select(vec3f(0.40f, 0.48f, 2.25f), u_uCamPos, (length(u_uCamPos) > 1e-4f));
var u_ta: vec3f = u_uCamTarget;
var u_fov: f32 = select(34.0f, u_uCamFov, (u_uCamFov > 1.0f));
var u_ww: vec3f = normalize((u_ta - u_ro));
var u_uu: vec3f = normalize(cross(u_ww, vec3f(0.0f, 1.0f, 0.0f)));
var u_vv: vec3f = cross(u_uu, u_ww);
var u_fl: f32 = (0.5f / tan((radians(u_fov) * 0.5f)));
var u_rd: vec3f = normalize((((u_uu * (u_uv).x) + (u_vv * (u_uv).y)) + (u_ww * u_fl)));
var u_spec: t_FurSpec = u_furSpecDefault();
var u_col: vec3f = u_furRender(u_ro, u_rd, u_spec);
if ((u_uDebugMode == 0i)) {
{
u_col = u_acesToneMap(u_col);
u_col = pow(max(u_col, vec3f(0.0f)), vec3f((1.0f / 2.2f)));
}
}
u_fragColor = vec4f(u_col, 1.0f);
}
@fragment
fn fs_main(@builtin(position) st__pos: vec4f) -> st__Out {
u_iResolution = vec3f(u.res, 0.0);
u_iTime = u.time;
u_uLightMode = u.light_mode;
u_uCamPos = vec3f(0.0f);
u_uCamTarget = vec3f(0.0f);
u_uCamFov = 0.0f;
u_uColorMode = 0i;
u_uDensity = 0.0f;
u_uLength = 0.0f;
u_uModeParam = 0.0f;
u_uSeed = 0.0f;
u_uDebugMode = 0i;
u_uBgColor = vec3f(-1.0f);
st__fragCoord = vec4f(st__pos.x, u_iResolution.y - st__pos.y, st__pos.z, st__pos.w);
u_main();
var _c = u_fragColor;
if (u.light_mode == 1) {
    let _g = dot(_c.rgb, vec3f(0.299, 0.587, 0.114));
    _c = vec4f(_g, _g, _g, _c.a);
}
return st__Out(_c);
}
