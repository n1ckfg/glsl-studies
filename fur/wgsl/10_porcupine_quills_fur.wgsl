// Ported from fur/lib/10_porcupine_quills_fur.glsl with glsl-to-wgsl (naga-backed)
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
const u_TAU: f32 = 6.28318530718f;
struct t_FurSpec {
  u_furHeight: f32,
  u_quillLength: f32,
  u_quillFreq: f32,
  u_quillRadius: f32,
  u_quillErect: f32,
  u_density: f32,
  u_lengthMul: f32,
  u_seed: f32,
  u_colorMode: i32,
  u_lightMode: i32,
}
struct t_QuillHit {
  u_d: f32,
  u_u: f32,
  u_id: f32,
  u_axis: vec3f,
}
struct st__Out {
  @location(0) u_fragColor: vec4f,
}
fn st__smoothstep_f32(a: f32, b: f32, x: f32) -> f32 { let up = select(x >= a, x <= a, (bitcast<u32>(b) & ~bitcast<u32>(a) & u32(0x80000000u)) != u32(0u)); let t = select(clamp((x - a) / (b - a), f32(0.0f), f32(1.0f)), select(f32(0.0f), f32(1.0f), up), a == b); return t * t * (3.0f - 2.0f * t); }
fn u_furSpecDefault() -> t_FurSpec {
var u_s: t_FurSpec;
var u_lenMul: f32 = min(max(select(1.0f, u_uLength, (u_uLength > 0.0f)), 0.35f), 2.0f);
var u_denMul: f32 = min(max(select(1.0f, u_uDensity, (u_uDensity > 0.0f)), 0.35f), 2.0f);
var u_erect: f32 = select(0.46f, min(max(u_uModeParam, 0.0f), 1.0f), (u_uModeParam > 0.001f));
u_s.u_furHeight = (0.135f * mix(0.60f, 1.45f, min(max(((u_lenMul - 0.35f) / 1.65f), 0.0f), 1.0f)));
u_s.u_quillLength = (0.245f * u_lenMul);
u_s.u_quillFreq = (7.2f * pow(u_denMul, 0.34f));
u_s.u_quillRadius = (0.0054f * mix(1.10f, 0.86f, min(max(((u_denMul - 0.35f) / 1.65f), 0.0f), 1.0f)));
u_s.u_quillErect = u_erect;
u_s.u_density = u_denMul;
u_s.u_lengthMul = u_lenMul;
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
fn u_furBaseSDF(st__a0: vec3f, st__a1: t_FurSpec) -> f32 {
var u_p: vec3f = st__a0;
var u_s: t_FurSpec = st__a1;
var u_q: vec3f = (u_p - vec3f(0.0f, (-0.04f), 0.0f));
var u_r: vec3f = vec3f(0.72f, 0.50f, 0.56f);
var u_qn: vec3f = (u_q / u_r);
var u_k0: f32 = length(u_qn);
var u_k1: f32 = length((u_qn / u_r));
var u_dEll: f32 = ((u_k0 * (u_k0 - 1.0f)) / max(u_k1, 1e-4f));
var u_spine: f32 = ((0.014f * exp((((-(u_q).z) * (u_q).z) * 5.0f))) * st__smoothstep_f32((-0.25f), 0.35f, (u_q).y));
return (u_dEll - u_spine);
}
fn u_furOuterBound(st__a0: vec3f, st__a1: t_FurSpec) -> f32 {
var u_p: vec3f = st__a0;
var u_s: t_FurSpec = st__a1;
return (u_furBaseSDF(u_p, u_s) - max((u_s.u_quillLength * 1.08f), (u_s.u_furHeight * 1.15f)));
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
var u_desired: vec3f = normalize(vec3f((-0.86f), (-0.32f), (0.48f * min(max(((u_p).z / 0.45f), (-1.0f)), 1.0f))));
var u_t: vec3f = (u_desired - (u_n * dot(u_desired, u_n)));
var u_tl: f32 = length(u_t);
if ((u_tl < 1e-3f)) {
u_t = normalize(cross(u_n, vec3f(0.0f, 0.0f, 1.0f)));
} else {
u_t = (u_t / u_tl);
}
return u_t;
}
fn u_sdQuillShaft(st__a0: vec3f, st__a1: vec3f, st__a2: vec3f, st__a3: vec3f, st__a4: f32, st__a5: f32, u_uOut: ptr<function, f32>, u_tanOut: ptr<function, vec3f>) -> f32 {
var u_p: vec3f = st__a0;
var u_A: vec3f = st__a1;
var u_dir: vec3f = st__a2;
var u_bowDir: vec3f = st__a3;
var u_L: f32 = st__a4;
var u_rMid: f32 = st__a5;
var u_pa: vec3f = (u_p - u_A);
var u_h: f32 = min(max((dot(u_pa, u_dir) / max(u_L, 1e-4f)), 0.0f), 1.0f);
var u_bow: f32 = (((0.055f * u_L) * u_h) * u_h);
var u_spine: vec3f = ((u_A + (u_dir * (u_h * u_L))) + (u_bowDir * u_bow));
(*u_tanOut) = normalize((u_dir + (u_bowDir * (0.11f * u_h))));
var u_dVec: vec3f = (u_p - u_spine);
var u_dh: f32 = min(max((dot(u_dVec, (*u_tanOut)) / max(u_L, 1e-4f)), (-0.06f)), 0.06f);
u_h = min(max((u_h + u_dh), 0.0f), 1.0f);
u_spine = ((u_A + (u_dir * (u_h * u_L))) + (u_bowDir * (((0.055f * u_L) * u_h) * u_h)));
(*u_uOut) = u_h;
var u_rootSwell: f32 = mix(0.36f, 1.0f, st__smoothstep_f32(0.0f, 0.24f, u_h));
var u_tipTaper: f32 = mix(1.0f, 0.04f, pow(st__smoothstep_f32(0.56f, 1.0f, u_h), 1.30f));
var u_rad: f32 = ((u_rMid * u_rootSwell) * u_tipTaper);
return (length((u_p - u_spine)) - u_rad);
}
fn u_evalQuills(st__a0: vec3f, st__a1: t_FurSpec) -> t_QuillHit {
var u_p: vec3f = st__a0;
var u_s: t_FurSpec = st__a1;
var u_best: t_QuillHit;
u_best.u_d = 1e4f;
u_best.u_u = 0.0f;
u_best.u_id = 0.0f;
u_best.u_axis = vec3f(0.0f, 1.0f, 0.0f);
var u_dBase: f32 = u_furBaseSDF(u_p, u_s);
if ((u_dBase > (u_s.u_quillLength * 1.12f))) {
{
u_best.u_d = (u_dBase - (u_s.u_quillLength * 1.05f));
return u_best;
}
}
var u_nP: vec3f = u_baseNormal(u_p, u_s);
var u_flowP: vec3f = u_furFlowDir(u_p, u_nP, u_s);
var u_elev: f32 = mix(0.46f, 0.88f, u_s.u_quillErect);
var u_sweep: f32 = sqrt(max((1.0f - (u_elev * u_elev)), 0.05f));
var u_backH: f32 = max(u_dBase, 0.0f);
var u_pRootEst: vec3f = ((u_p - (u_nP * u_backH)) - (u_flowP * ((u_backH * (u_sweep / max(u_elev, 0.25f))) * 0.90f)));
var u_freq: f32 = u_s.u_quillFreq;
var u_cellSize: f32 = (1.0f / u_freq);
var u_baseCell: vec3f = floor((u_pRootEst * u_freq));
{
var u_kz: i32 = (-1i);
loop {
if (!((u_kz <= 1i))) { break; }
{
{
{
var u_jy: i32 = (-1i);
loop {
if (!((u_jy <= 1i))) { break; }
{
{
{
var u_ix: i32 = (-1i);
loop {
if (!((u_ix <= 1i))) { break; }
{
{
var u_cid: vec3f = (u_baseCell + vec3f(f32(u_ix), f32(u_jy), f32(u_kz)));
var u_cellCenter: vec3f = ((u_cid + 0.5f) * u_cellSize);
if ((abs(u_furBaseSDF(u_cellCenter, u_s)) > (u_cellSize * 0.85f))) {
continue;
}
{
var u_sub: i32 = 0i;
loop {
if (!((u_sub < 2i))) { break; }
{
{
var u_subSalt: vec3f = select(vec3f(23.41f, 17.83f, 11.27f), vec3f(7.13f, 3.71f, 1.9f), (u_sub == 0i));
var u_rnd: vec3f = u_hash33(((u_cid + u_subSalt) + vec3f((u_s.u_seed * 5.17f), (u_s.u_seed * 2.93f), (f32(u_sub) * 13.7f))));
var u_cellPos: vec3f = (((u_cid + 0.14f) + (0.72f * u_rnd)) * u_cellSize);
var u_dCell: f32 = u_furBaseSDF(u_cellPos, u_s);
if ((abs(u_dCell) > (u_cellSize * 0.56f))) {
continue;
}
var u_nR: vec3f = u_baseNormal(u_cellPos, u_s);
var u_pSkin: vec3f = (u_cellPos - (u_nR * u_dCell));
if (((u_pSkin).y < (-0.28f))) {
continue;
}
var u_qId: f32 = u_hash13((((u_cid * 1.19f) + u_subSalt) + vec3f(19.3f, 7.7f, (u_s.u_seed * 5.3f))));
var u_densityGate: f32 = mix(0.78f, 0.96f, st__smoothstep_f32(0.45f, (-0.35f), (u_pSkin).x));
if ((u_qId > u_densityGate)) {
continue;
}
var u_flowR: vec3f = u_furFlowDir(u_pSkin, u_nR, u_s);
var u_sideR: vec3f = normalize(cross(u_nR, u_flowR));
var u_rnd2: vec3f = u_hash33((((u_cid * 1.73f) + (u_subSalt * 0.61f)) + vec3f(41.2f, 13.8f, u_s.u_seed)));
var u_localElev: f32 = min(max((u_elev + (((u_rnd2).x - 0.5f) * 0.11f)), 0.34f), 0.94f);
var u_localSweep: f32 = sqrt(max((1.0f - (u_localElev * u_localElev)), 0.02f));
var u_dir: vec3f = normalize((((u_nR * u_localElev) + (u_flowR * u_localSweep)) + (u_sideR * (((u_rnd2).y - 0.5f) * 0.15f))));
var u_regionLen: f32 = (mix(0.72f, 1.08f, st__smoothstep_f32((-0.24f), 0.28f, (u_pSkin).y)) * mix(0.82f, 1.08f, st__smoothstep_f32(0.45f, (-0.35f), (u_pSkin).x)));
var u_L: f32 = ((u_s.u_quillLength * u_regionLen) * (0.76f + (0.36f * (u_rnd2).z)));
var u_rootPos: vec3f = (u_pSkin - (u_nR * 0.026f));
var u_midPt: vec3f = (u_rootPos + (u_dir * (0.5f * u_L)));
var u_qBound: f32 = (length((u_p - u_midPt)) - ((0.54f * u_L) + (u_s.u_quillRadius * 1.4f)));
if ((u_qBound > u_best.u_d)) {
continue;
}
var u_rMid: f32 = (u_s.u_quillRadius * (0.84f + (0.30f * (u_rnd).x)));
var u_u: f32;
var u_qTan: vec3f;
var st__t0: f32 = u_u;
var st__t1: vec3f = u_qTan;
let st__t2: f32 = u_sdQuillShaft(u_p, u_rootPos, u_dir, (u_flowR - (u_nR * 0.25f)), u_L, u_rMid, &st__t0, &st__t1);
u_u = st__t0;
u_qTan = st__t1;
var u_dq: f32 = st__t2;
if ((u_dq < u_best.u_d)) {
{
u_best.u_d = u_dq;
u_best.u_u = u_u;
u_best.u_id = u_qId;
u_best.u_axis = u_qTan;
}
}
}
}
continuing {
u_sub = (u_sub + 1i);
}
}
}
}
}
continuing {
u_ix = (u_ix + 1i);
}
}
}
}
}
continuing {
u_jy = (u_jy + 1i);
}
}
}
}
}
continuing {
u_kz = (u_kz + 1i);
}
}
}
return u_best;
}
fn u_quillNormal(st__a0: vec3f, st__a1: t_FurSpec) -> vec3f {
var u_p: vec3f = st__a0;
var u_s: t_FurSpec = st__a1;
var u_e: vec2f = vec2f(8.0e-4f, (-8.0e-4f));
return normalize((((((u_e).xyy * u_evalQuills((u_p + (u_e).xyy), u_s).u_d) + ((u_e).yyx * u_evalQuills((u_p + (u_e).yyx), u_s).u_d)) + ((u_e).yxy * u_evalQuills((u_p + (u_e).yxy), u_s).u_d)) + ((u_e).xxx * u_evalQuills((u_p + (u_e).xxx), u_s).u_d)));
}
fn u_nearestStrand3D(st__a0: vec3f, st__a1: f32, u_dist: ptr<function, f32>, u_rndOut: ptr<function, vec3f>) {
var u_p: vec3f = st__a0;
var u_jitter: f32 = st__a1;
var u_i: vec3f = floor(u_p);
var u_f: vec3f = (u_p - u_i);
var u_md: f32 = 8.0f;
var u_bestR: vec3f = vec3f(0.5f);
{
var u_z: i32 = (-1i);
loop {
if (!((u_z <= 1i))) { break; }
{
{
{
var u_y: i32 = (-1i);
loop {
if (!((u_y <= 1i))) { break; }
{
{
{
var u_x: i32 = (-1i);
loop {
if (!((u_x <= 1i))) { break; }
{
{
var u_g: vec3f = vec3f(f32(u_x), f32(u_y), f32(u_z));
var u_r: vec3f = u_hash33((u_i + u_g));
var u_d: vec3f = (((u_g + 0.5f) + (u_jitter * (u_r - 0.5f))) - u_f);
var u_l2: f32 = dot(u_d, u_d);
if ((u_l2 < u_md)) {
{
u_md = u_l2;
u_bestR = u_r;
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
(*u_dist) = sqrt(u_md);
(*u_rndOut) = u_bestR;
}
fn u_furSample(st__a0: vec3f, st__a1: vec3f, st__a2: f32, st__a3: f32, st__a4: t_FurSpec, u_tangent: ptr<function, vec3f>, u_albedo: ptr<function, vec3f>, u_rough: ptr<function, f32>, u_compId: ptr<function, i32>) -> vec4f {
var u_p: vec3f = st__a0;
var u_n: vec3f = st__a1;
var u_h: f32 = st__a2;
var u_hNorm: f32 = st__a3;
var u_s: t_FurSpec = st__a4;
var u_flow: vec3f = u_furFlowDir(u_p, u_n, u_s);
var u_side: vec3f = normalize(cross(u_n, u_flow));
var u_backSweep: f32 = ((u_h * 1.38f) * (0.38f + ((0.62f * u_hNorm) * u_hNorm)));
var u_pRoot: vec3f = (u_p - (u_flow * u_backSweep));
var u_dRoot: f32 = u_furBaseSDF(u_pRoot, u_s);
u_pRoot = (u_pRoot - (u_n * u_dRoot));
var u_clump: f32 = u_fbm3(((u_pRoot * 7.2f) + vec3f(u_s.u_seed, 1.9f, 3.4f)));
var u_clumpShift: vec3f = ((u_side * (((u_clump - 0.5f) * 0.042f) * u_hNorm)) + (u_flow * (((u_clump - 0.5f) * 0.018f) * u_hNorm)));
var u_wavePh: f32 = ((u_hNorm * 5.0f) + (u_clump * u_TAU));
var u_pQuery: vec3f = ((u_pRoot + u_clumpShift) + (u_side * ((0.008f * sin(u_wavePh)) * u_hNorm)));
var u_uFreq: f32 = (70.0f * sqrt(u_s.u_density));
var u_dUnder: f32;
var u_rUnder: vec3f;
var st__t3: f32 = u_dUnder;
var st__t4: vec3f = u_rUnder;
u_nearestStrand3D(((u_pQuery * u_uFreq) + vec3f((u_s.u_seed * 2.3f))), 0.85f, &st__t3, &st__t4);
u_dUnder = st__t3;
u_rUnder = st__t4;
var u_uLen: f32 = ((0.44f + (0.30f * (u_rUnder).x)) * (0.84f + (0.30f * u_clump)));
var u_uRad: f32 = mix(0.54f, 0.14f, min(max((u_hNorm / max(u_uLen, 0.06f)), 0.0f), 1.0f));
var u_occUnder: f32 = select(0.0f, st__smoothstep_f32((u_uRad + 0.16f), (u_uRad - 0.12f), u_dUnder), (u_hNorm < u_uLen));
var u_basePack: f32 = (st__smoothstep_f32(0.22f, 0.02f, u_hNorm) * 0.78f);
var u_densUnder: f32 = min(max(max((u_occUnder * 0.92f), u_basePack), 0.0f), 1.0f);
var u_gFreq1: f32 = (50.0f * sqrt(u_s.u_density));
var u_dG1: f32;
var u_rG1: vec3f;
var st__t5: f32 = u_dG1;
var st__t6: vec3f = u_rG1;
u_nearestStrand3D(((u_pQuery * u_gFreq1) + vec3f(11.3f, 5.7f, (u_s.u_seed * 4.1f))), 0.88f, &st__t5, &st__t6);
u_dG1 = st__t5;
u_rG1 = st__t6;
var u_gFreq2: f32 = (78.0f * sqrt(u_s.u_density));
var u_dG2: f32;
var u_rG2: vec3f;
var st__t7: f32 = u_dG2;
var st__t8: vec3f = u_rG2;
u_nearestStrand3D(((u_pQuery * u_gFreq2) + vec3f(23.1f, (u_s.u_seed * 3.7f), 9.4f)), 0.86f, &st__t7, &st__t8);
u_dG2 = st__t7;
u_rG2 = st__t8;
var u_tuftEnv: f32 = (0.74f + (0.34f * u_clump));
var u_gLen1: f32 = min(max(((0.68f + (0.38f * (u_rG1).x)) * u_tuftEnv), 0.38f), 1.05f);
var u_gLen2: f32 = min(max(((0.58f + (0.36f * (u_rG2).x)) * u_tuftEnv), 0.34f), 1.00f);
var u_gRad1: f32 = mix(0.44f, 0.05f, pow(min(max((u_hNorm / max(u_gLen1, 0.06f)), 0.0f), 1.0f), 1.15f));
var u_gRad2: f32 = mix(0.40f, 0.05f, pow(min(max((u_hNorm / max(u_gLen2, 0.06f)), 0.0f), 1.0f), 1.15f));
var u_occG1: f32 = select(0.0f, st__smoothstep_f32((u_gRad1 + 0.13f), (u_gRad1 - 0.10f), u_dG1), ((u_hNorm < u_gLen1) & ((u_rG1).z > 0.14f)));
var u_occG2: f32 = select(0.0f, st__smoothstep_f32((u_gRad2 + 0.13f), (u_gRad2 - 0.10f), u_dG2), ((u_hNorm < u_gLen2) & ((u_rG2).z > 0.22f)));
var u_occGuard: f32 = max(u_occG1, (u_occG2 * 0.90f));
var u_rGuard: vec3f = select(u_rG2, u_rG1, (u_occG1 >= u_occG2));
var u_gLen: f32 = select(u_gLen2, u_gLen1, (u_occG1 >= u_occG2));
var u_isGuard: bool = ((u_occGuard > (u_densUnder * 0.65f)) & (u_hNorm > 0.18f));
var u_density: f32 = min(max(max((u_densUnder * 0.90f), u_occGuard), 0.0f), 1.0f);
u_density = (u_density * (st__smoothstep_f32(1.03f, 0.82f, u_hNorm) * min(max(u_s.u_density, 0.35f), 2.0f)));
var u_jitter: vec3f = (select(u_rUnder, u_rGuard, u_isGuard) - 0.5f);
var u_lift: f32 = select(mix(0.84f, 0.42f, u_hNorm), mix(0.68f, 0.24f, u_hNorm), u_isGuard);
(*u_tangent) = normalize(((u_flow + (u_n * u_lift)) + (u_side * (((u_jitter).y * 0.30f) + (0.12f * cos(u_wavePh))))));
if ((u_s.u_colorMode == 1i)) {
{
var u_v: f32 = select(mix(0.22f, 0.34f, u_hNorm), mix(0.32f, 0.56f, st__smoothstep_f32(0.50f, 0.95f, (u_hNorm / max(u_gLen, 0.1f)))), u_isGuard);
(*u_albedo) = vec3f(u_v);
(*u_rough) = select(0.38f, 0.18f, u_isGuard);
(*u_compId) = select(1i, 2i, u_isGuard);
}
} else {
if ((u_s.u_colorMode == 2i)) {
{
(*u_albedo) = select(vec3f(0.16f, 0.52f, 0.68f), vec3f(0.86f, 0.56f, 0.18f), u_isGuard);
(*u_rough) = 0.30f;
(*u_compId) = select(1i, 2i, u_isGuard);
}
} else {
{
var u_underCol: vec3f = (mix(vec3f(0.038f, 0.030f, 0.024f), vec3f(0.088f, 0.072f, 0.056f), vec3f((u_rUnder).y)) * mix(0.60f, 1.0f, u_hNorm));
var u_guardBase: vec3f = mix(vec3f(0.048f, 0.038f, 0.030f), vec3f(0.105f, 0.084f, 0.062f), vec3f((u_rGuard).y));
var u_guardTip: vec3f = mix(vec3f(0.56f, 0.50f, 0.30f), vec3f(0.78f, 0.70f, 0.44f), vec3f((u_rGuard).z));
var u_tipBand: f32 = st__smoothstep_f32(0.56f, 0.86f, (u_hNorm / max(u_gLen, 0.1f)));
var u_guardCol: vec3f = mix(u_guardBase, u_guardTip, vec3f(u_tipBand));
(*u_albedo) = select(u_underCol, u_guardCol, u_isGuard);
(*u_rough) = select(0.40f, 0.18f, u_isGuard);
(*u_compId) = select(1i, 2i, u_isGuard);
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
fn u_fibrePigment(st__a0: vec3f, st__a1: f32) -> vec3f {
var u_c: vec3f = st__a0;
var u_beta: f32 = st__a1;
var u_b2: f32 = (u_beta * u_beta);
var u_k: f32 = ((((5.969f - (0.215f * u_beta)) + (2.532f * u_b2)) - ((10.73f * u_b2) * u_beta)) + ((5.574f * u_b2) * u_b2));
var u_l: vec3f = (log(min(max(u_c, vec3f(1e-4f)), vec3f(0.999f))) / u_k);
return (u_l * u_l);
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
var u_cd: f32 = max(cos(u_td), 0.28f);
var u_cI: f32 = sqrt(max((1.0f - (u_sI * u_sI)), 0.0f));
var u_norm: f32 = (u_cI / (u_cd * u_cd));
var u_F: f32 = (0.046f + (0.954f * pow(min(max((1.0f - (u_cd * u_chalf)), 0.0f), 1.0f), 5.0f)));
var u_sigma: vec3f = u_fibrePigment(u_albedo, u_rough);
var u_ct: f32 = sqrt(max((1.0f - ((1.0f - (u_cd * u_cd)) / 2.4f)), 0.22f));
var u_A1: vec3f = exp((((-u_sigma) * (0.85f + ((0.35f * u_chalf) * u_chalf))) / u_ct));
var u_tilt: f32 = 0.04f;
var u_R: vec3f = (vec3f((((u_F * 0.20f) * u_chalf) * u_gaussLobe((u_th + (2.0f * u_tilt)), u_rough))) * u_norm);
var u_nTT: f32 = ((exp((((-7.5f) * u_chalf) * u_chalf)) * 0.45f) + (pow(u_shalf, 14.0f) * 0.65f));
var u_TT: vec3f = ((((((((1.0f - u_F) * (1.0f - u_F)) * u_A1) * sqrt(u_A1)) * 0.35f) * u_nTT) * u_gaussLobe((u_th - u_tilt), ((0.65f * u_rough) + 0.05f))) * u_norm);
var u_TRT: vec3f = ((((((((1.0f - u_F) * (1.0f - u_F)) * 0.12f) * u_A1) * u_A1) * (0.4f + (0.6f * u_chalf))) * u_gaussLobe((u_th - (3.0f * u_tilt)), (2.0f * u_rough))) * u_norm);
var u_nl: f32 = min(max(((dot(u_N, u_L) + 0.42f) / 1.42f), 0.0f), 1.0f);
var u_diff: vec3f = ((u_albedo * ((0.58f * u_nl) + ((0.42f * u_cI) * u_nl))) * 0.88f);
var u_spec: vec3f = (min(max((u_R + u_TRT), vec3f(0.0f)), vec3f(1.2f)) * select(0.22f, 0.42f, (u_compId == 2i)));
var u_trans: vec3f = ((min(max(u_TT, vec3f(0.0f)), vec3f(1.0f)) * u_scatter) * 0.55f);
return (((u_diff * u_shadow) + (u_spec * u_shadow)) + u_trans);
}
fn u_shadeQuill(st__a0: vec3f, st__a1: vec3f, st__a2: vec3f, st__a3: t_QuillHit, st__a4: t_FurSpec, st__a5: vec3f, st__a6: vec3f, st__a7: vec3f, st__a8: vec3f, st__a9: vec3f, st__a10: f32, st__a11: f32) -> vec3f {
var u_p: vec3f = st__a0;
var u_N: vec3f = st__a1;
var u_V: vec3f = st__a2;
var u_q: t_QuillHit = st__a3;
var u_s: t_FurSpec = st__a4;
var u_L1: vec3f = st__a5;
var u_C1: vec3f = st__a6;
var u_L2: vec3f = st__a7;
var u_C2: vec3f = st__a8;
var u_amb: vec3f = st__a9;
var u_sh1: f32 = st__a10;
var u_sh2: f32 = st__a11;
var u_tipBand: f32 = st__smoothstep_f32((0.68f + (0.06f * u_q.u_id)), (0.77f + (0.06f * u_q.u_id)), u_q.u_u);
var u_barbRings: f32 = ((sin((u_q.u_u * 140.0f)) * 0.5f) + 0.5f);
var u_rootTint: f32 = st__smoothstep_f32(0.0f, 0.14f, u_q.u_u);
var u_col: vec3f;
var u_rough: f32;
if ((u_s.u_colorMode == 1i)) {
{
u_col = (mix(vec3f(0.76f), vec3f(0.24f), vec3f(u_tipBand)) * mix(0.78f, 1.0f, u_rootTint));
u_rough = mix(0.22f, 0.34f, u_tipBand);
}
} else {
if ((u_s.u_colorMode == 2i)) {
{
u_col = mix(vec3f(0.95f, 0.90f, 0.62f), vec3f(0.72f, 0.22f, 0.28f), vec3f(u_tipBand));
u_rough = 0.26f;
}
} else {
{
var u_shaftCol: vec3f = mix(vec3f(0.74f, 0.69f, 0.56f), vec3f(0.86f, 0.82f, 0.70f), vec3f(u_q.u_id));
var u_tipCol: vec3f = mix(vec3f(0.055f, 0.042f, 0.032f), vec3f(0.11f, 0.082f, 0.058f), vec3f(((u_barbRings * 0.5f) + (u_q.u_id * 0.5f))));
u_col = mix(u_shaftCol, u_tipCol, vec3f(u_tipBand));
u_col = (u_col * mix(vec3f(0.62f, 0.56f, 0.48f), vec3f(1.0f), vec3f(u_rootTint)));
u_rough = mix(0.20f, (0.36f + (0.08f * u_barbRings)), u_tipBand);
}
}
}
var u_nl1: f32 = max(dot(u_N, u_L1), 0.0f);
var u_nl2: f32 = max(dot(u_N, u_L2), 0.0f);
var u_H1: vec3f = normalize((u_L1 + u_V));
var u_H2: vec3f = normalize((u_L2 + u_V));
var u_specPow: f32 = mix(42.0f, 12.0f, u_rough);
var u_fres: f32 = (0.045f + (0.955f * pow(min(max((1.0f - max(dot(u_N, u_V), 0.0f)), 0.0f), 1.0f), 5.0f)));
var u_sp1: f32 = ((pow(max(dot(u_N, u_H1), 0.0f), u_specPow) * (0.28f + (0.65f * u_fres))) * u_nl1);
var u_sp2: f32 = ((pow(max(dot(u_N, u_H2), 0.0f), u_specPow) * (0.22f + (0.50f * u_fres))) * u_nl2);
var u_backLit1: f32 = ((pow(min(max(dot(u_V, (-u_L1)), 0.0f), 1.0f), 3.0f) * (1.0f - u_tipBand)) * 0.28f);
var u_backLit2: f32 = ((pow(min(max(dot(u_V, (-u_L2)), 0.0f), 1.0f), 3.0f) * (1.0f - u_tipBand)) * 0.16f);
var u_sssCol: vec3f = select(vec3f(0.92f, 0.84f, 0.64f), vec3f(0.72f), (u_s.u_colorMode == 1i));
var u_furOcc: f32 = mix(0.18f, 1.0f, st__smoothstep_f32(0.08f, 0.42f, u_q.u_u));
var u_lit: vec3f = (((u_col * (((((u_C1 * u_nl1) * u_sh1) * 0.85f) + (((u_C2 * u_nl2) * u_sh2) * 0.70f)) + ((u_amb * 0.95f) * u_furOcc))) + (vec3f(1.0f) * (((u_C1 * u_sp1) * u_sh1) + ((u_C2 * u_sp2) * u_sh2)))) + (u_sssCol * (((u_C1 * u_backLit1) * u_sh1) + ((u_C2 * u_backLit2) * u_sh2))));
return u_lit;
}
fn u_quillShadow(st__a0: vec3f, st__a1: vec3f, st__a2: t_FurSpec) -> f32 {
var u_ro: vec3f = st__a0;
var u_rd: vec3f = st__a1;
var u_s: t_FurSpec = st__a2;
var u_vis: f32 = 1.0f;
var u_t: f32 = 0.015f;
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 14i))) { break; }
{
{
var u_p: vec3f = (u_ro + (u_rd * u_t));
var u_db: f32 = u_furBaseSDF(u_p, u_s);
if ((u_db < 0.0f)) {
return 0.0f;
}
if ((u_db > (u_s.u_quillLength * 1.15f))) {
break;
}
var u_dq: f32 = u_evalQuills(u_p, u_s).u_d;
u_vis = min(u_vis, min(max(((10.0f * u_dq) / max(u_t, 0.02f)), 0.0f), 1.0f));
if ((u_vis < 0.04f)) {
return 0.04f;
}
u_t = (u_t + min(max(min(u_db, u_dq), 0.012f), 0.07f));
}
}
continuing {
u_i = (u_i + 1i);
}
}
}
return u_vis;
}
fn u_getLights(st__a0: i32, u_L1: ptr<function, vec3f>, u_C1: ptr<function, vec3f>, u_L2: ptr<function, vec3f>, u_C2: ptr<function, vec3f>, u_amb: ptr<function, vec3f>) {
var u_mode: i32 = st__a0;
if ((u_mode == 1i)) {
{
(*u_L1) = normalize(vec3f(0.58f, 0.72f, 0.62f));
(*u_C1) = vec3f(1.55f);
(*u_L2) = normalize(vec3f((-0.70f), 0.35f, (-0.45f)));
(*u_C2) = vec3f(0.55f);
(*u_amb) = vec3f(0.22f);
}
} else {
if ((u_mode == 2i)) {
{
(*u_L1) = normalize(vec3f(0.92f, 0.18f, (-0.32f)));
(*u_C1) = vec3f(2.10f, 2.02f, 1.90f);
(*u_L2) = normalize(vec3f((-0.65f), 0.45f, 0.55f));
(*u_C2) = vec3f(0.22f, 0.24f, 0.28f);
(*u_amb) = vec3f(0.10f);
}
} else {
if ((u_mode == 3i)) {
{
(*u_L1) = normalize(vec3f((-0.22f), 0.48f, (-0.88f)));
(*u_C1) = vec3f(2.35f, 2.25f, 2.10f);
(*u_L2) = normalize(vec3f(0.55f, 0.35f, 0.75f));
(*u_C2) = vec3f(0.32f, 0.34f, 0.38f);
(*u_amb) = vec3f(0.11f);
}
} else {
{
(*u_L1) = normalize(vec3f(0.62f, 0.74f, 0.58f));
(*u_C1) = vec3f(1.68f, 1.60f, 1.48f);
(*u_L2) = normalize(vec3f((-0.72f), 0.38f, (-0.58f)));
(*u_C2) = vec3f(0.58f, 0.64f, 0.74f);
(*u_amb) = vec3f(0.20f, 0.21f, 0.23f);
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
var u_sky: vec3f = mix(vec3f(0.17f, 0.18f, 0.19f), vec3f(0.29f, 0.30f, 0.33f), vec3f(st__smoothstep_f32(0.25f, 0.9f, u_g)));
if (((u_rd).y < (-0.001f))) {
{
var u_tf: f32 = (((-0.56f) - (u_ro).y) / (u_rd).y);
if (((u_tf > 0.0f) & (u_tf < 18.0f))) {
{
var u_fp: vec3f = (u_ro + (u_rd * u_tf));
var u_r2: f32 = dot((u_fp).xz, (u_fp).xz);
var u_sh: f32 = (1.0f - (0.52f * exp(((-u_r2) * 1.15f))));
var u_flr: vec3f = (vec3f(0.21f, 0.205f, 0.20f) * u_sh);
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
var u_bRad: f32 = (0.96f + (max(u_s.u_quillLength, u_s.u_furHeight) * 1.15f));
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
var u_tSolid: f32 = (u_tFar + 1.0f);
var u_hitType: i32 = 0i;
var u_bestQ: t_QuillHit;
u_bestQ.u_d = 1e4f;
u_bestQ.u_u = 0.0f;
u_bestQ.u_id = 0.0f;
u_bestQ.u_axis = vec3f(f32(0i), f32(1i), f32(0i));
var u_t: f32 = u_tNear;
var u_traceSteps: i32 = 0i;
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 84i))) { break; }
{
{
u_traceSteps = u_i;
var u_p: vec3f = (u_ro + (u_rd * u_t));
var u_dEnv: f32 = u_furOuterBound(u_p, u_s);
if ((u_dEnv > 0.02f)) {
{
u_t = (u_t + (u_dEnv * 0.90f));
if ((u_t > u_tFar)) {
break;
}
continue;
}
}
var u_dSkin: f32 = u_furBaseSDF(u_p, u_s);
var u_qh: t_QuillHit = u_evalQuills(u_p, u_s);
var u_d: f32 = min(u_dSkin, u_qh.u_d);
if ((u_d < 0.0012f)) {
{
u_tSolid = u_t;
if ((u_qh.u_d <= (u_dSkin + 0.0005f))) {
{
u_hitType = 1i;
u_bestQ = u_qh;
}
} else {
{
u_hitType = 2i;
}
}
break;
}
}
u_t = (u_t + min(max((u_d * 0.65f), 0.0022f), 0.038f));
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
var u_L1: vec3f;
var u_C1: vec3f;
var u_L2: vec3f;
var u_C2: vec3f;
var u_amb: vec3f;
var st__t9: vec3f = u_L1;
var st__t10: vec3f = u_C1;
var st__t11: vec3f = u_L2;
var st__t12: vec3f = u_C2;
var st__t13: vec3f = u_amb;
u_getLights(u_s.u_lightMode, &st__t9, &st__t10, &st__t11, &st__t12, &st__t13);
u_L1 = st__t9;
u_C1 = st__t10;
u_L2 = st__t11;
u_C2 = st__t12;
u_amb = st__t13;
var u_accum: vec3f = vec3f(0.0f);
var u_trans: f32 = 1.0f;
var u_furMax: f32 = (u_s.u_furHeight * 1.12f);
var u_tStop: f32 = min(u_tSolid, u_tFar);
var u_tF: f32 = u_tNear;
var u_inFur: bool = false;
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 36i))) { break; }
{
{
var u_d: f32 = (u_furBaseSDF((u_ro + (u_rd * u_tF)), u_s) - u_furMax);
if ((u_d < 0.002f)) {
{
u_inFur = true;
break;
}
}
u_tF = (u_tF + max((u_d * 0.85f), 0.006f));
if ((u_tF >= u_tStop)) {
break;
}
}
}
continuing {
u_i = (u_i + 1i);
}
}
}
if ((u_inFur & (u_tF < u_tStop))) {
{
var u_jitter: f32 = u_hash12(((st__fragCoord).xy + (fract(u_iTime) * 19.0f)));
var u_stepF: f32 = min(max((u_s.u_furHeight / 34.0f), 0.0022f), 0.0055f);
u_tF = (u_tF + (u_jitter * u_stepF));
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 64i))) { break; }
{
{
if (((u_trans < 0.02f) | (u_tF >= u_tStop))) {
break;
}
var u_p: vec3f = (u_ro + (u_rd * u_tF));
var u_dBase: f32 = u_furBaseSDF(u_p, u_s);
if ((u_dBase <= 0.0f)) {
break;
}
if ((u_dBase > u_furMax)) {
{
u_tF = (u_tF + max(((u_dBase - u_furMax) * 0.75f), (u_stepF * 1.5f)));
continue;
}
}
var u_hNorm: f32 = min(max((u_dBase / max(u_s.u_furHeight, 1e-4f)), 0.0f), 1.0f);
var u_n: vec3f = u_baseNormal(u_p, u_s);
var u_T: vec3f;
var u_alb: vec3f;
var u_rough: f32;
var u_compId: i32;
var st__t14: vec3f = u_T;
var st__t15: vec3f = u_alb;
var st__t16: f32 = u_rough;
var st__t17: i32 = u_compId;
let st__t18: vec4f = u_furSample(u_p, u_n, u_dBase, u_hNorm, u_s, &st__t14, &st__t15, &st__t16, &st__t17);
u_T = st__t14;
u_alb = st__t15;
u_rough = st__t16;
u_compId = st__t17;
var u_samp: vec4f = st__t18;
if (((u_samp).w > 0.005f)) {
{
var u_selfDepth: f32 = ((1.0f - u_hNorm) * u_s.u_density);
var u_nDotL1: f32 = dot(u_n, u_L1);
var u_sh1: f32 = (exp((((-1.85f) * u_selfDepth) / max(0.30f, (u_nDotL1 + 0.35f)))) * st__smoothstep_f32((-0.22f), 0.25f, u_nDotL1));
var u_sh2: f32 = (exp(((-1.35f) * u_selfDepth)) * st__smoothstep_f32((-0.30f), 0.35f, dot(u_n, u_L2)));
var u_rimScat: f32 = (st__smoothstep_f32(0.35f, 0.95f, u_hNorm) * (1.0f - (0.55f * u_selfDepth)));
var u_lit: vec3f = (((u_furShadeFibre(u_T, u_n, u_L1, (-u_rd), u_alb, u_rough, u_sh1, u_rimScat, u_compId) * u_C1) + (u_furShadeFibre(u_T, u_n, u_L2, (-u_rd), u_alb, u_rough, u_sh2, (u_rimScat * 0.5f), u_compId) * u_C2)) + ((u_alb * u_amb) * mix(0.42f, 1.0f, u_hNorm)));
if ((u_uDebugMode == 1i)) {
u_lit = ((u_T * 0.5f) + 0.5f);
} else {
if ((u_uDebugMode == 2i)) {
u_lit = select(vec3f(0.16f, 0.52f, 0.68f), vec3f(0.86f, 0.56f, 0.18f), (u_compId == 2i));
} else {
if ((u_uDebugMode == 3i)) {
u_lit = vec3f((f32(u_traceSteps) / 84.0f), u_hNorm, 0.25f);
}
}
}
var u_sigmaT: f32 = (((u_samp).w * 34.0f) * (0.135f / max(u_s.u_furHeight, 0.04f)));
var u_alpha: f32 = (1.0f - exp(((-u_sigmaT) * u_stepF)));
u_accum = (u_accum + ((u_trans * u_alpha) * u_lit));
u_trans = (u_trans * (1.0f - u_alpha));
}
}
u_tF = (u_tF + u_stepF);
}
}
continuing {
u_i = (u_i + 1i);
}
}
}
}
}
if (((u_hitType == 1i) & (u_trans > 0.01f))) {
{
var u_pHit: vec3f = (u_ro + (u_rd * u_tSolid));
var u_qN: vec3f = u_quillNormal(u_pHit, u_s);
var u_sh1: f32 = u_quillShadow((u_pHit + (u_qN * 0.003f)), u_L1, u_s);
var u_sh2: f32 = mix(0.35f, 1.0f, u_quillShadow((u_pHit + (u_qN * 0.003f)), u_L2, u_s));
var u_qLit: vec3f = u_shadeQuill(u_pHit, u_qN, (-u_rd), u_bestQ, u_s, u_L1, u_C1, u_L2, u_C2, u_amb, u_sh1, u_sh2);
if ((u_uDebugMode == 1i)) {
u_qLit = ((u_qN * 0.5f) + 0.5f);
} else {
if ((u_uDebugMode == 2i)) {
u_qLit = vec3f(0.95f, 0.90f, 0.55f);
} else {
if ((u_uDebugMode == 3i)) {
u_qLit = vec3f((f32(u_traceSteps) / 84.0f), u_bestQ.u_u, 0.85f);
}
}
}
u_accum = (u_accum + (u_trans * u_qLit));
u_trans = 0.0f;
}
} else {
if (((u_hitType == 2i) & (u_trans > 0.01f))) {
{
var u_pHit: vec3f = (u_ro + (u_rd * u_tSolid));
var u_n: vec3f = u_baseNormal(u_pHit, u_s);
var u_skinCol: vec3f = select(select(vec3f(0.045f, 0.038f, 0.032f), vec3f(0.18f, 0.19f, 0.22f), (u_s.u_colorMode == 2i)), vec3f(0.16f), (u_s.u_colorMode == 1i));
var u_nl1: f32 = max(dot(u_n, u_L1), 0.0f);
var u_nl2: f32 = max(dot(u_n, u_L2), 0.0f);
var u_sLit: vec3f = (u_skinCol * ((((u_C1 * u_nl1) * 0.35f) + ((u_C2 * u_nl2) * 0.30f)) + (u_amb * 0.45f)));
u_accum = (u_accum + (u_trans * u_sLit));
u_trans = 0.0f;
}
}
}
return (u_accum + (u_trans * u_bg));
}
fn u_main() {
var u_res: vec2f = max((u_iResolution).xy, vec2f(1.0f));
var u_uv: vec2f = (((st__fragCoord).xy - (0.5f * u_res)) / (u_res).y);
var u_camPos: vec3f = select(vec3f(0.62f, 0.44f, 2.55f), u_uCamPos, (length(u_uCamPos) > 1e-4f));
var u_target: vec3f = u_uCamTarget;
var u_fov: f32 = select(35.0f, u_uCamFov, (u_uCamFov > 1.0f));
var u_fwd: vec3f = normalize((u_target - u_camPos));
var u_right: vec3f = normalize(cross(u_fwd, vec3f(0.0f, 1.0f, 0.0f)));
var u_up: vec3f = cross(u_right, u_fwd);
var u_f: f32 = (0.5f / tan((radians(u_fov) * 0.5f)));
var u_rd: vec3f = normalize((((u_fwd * u_f) + (u_right * (u_uv).x)) + (u_up * (u_uv).y)));
var u_s: t_FurSpec = u_furSpecDefault();
var u_col: vec3f = u_furRender(u_camPos, u_rd, u_s);
if ((u_uDebugMode == 0i)) {
{
u_col = ((u_col / (u_col + vec3f(0.88f))) * 1.12f);
u_col = pow(min(max(u_col, vec3f(0.0f)), vec3f(1.0f)), vec3f((1.0f / 2.2f)));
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
