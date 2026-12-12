// Ported from deformation/lib/05_crumpled_foil_developable_ridges.glsl with glsl-to-wgsl (naga-backed)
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
const u_FOIL_HALF_THICK: f32 = 0.0042f;
struct t_TriSample {
  u_h: f32,
  u_grad: vec2f,
  u_ridgeProx: f32,
  u_dConeProx: f32,
  u_facetId: f32,
}
struct t_FoilEval {
  u_height: f32,
  u_grad: vec2f,
  u_ridgeProx: f32,
  u_dConeProx: f32,
  u_facetId: f32,
  u_dEdge: f32,
  u_sheetUV: vec2f,
}
struct st__Out {
  @location(0) u_fragColor: vec4f,
}
fn st__smoothstep_f32(a: f32, b: f32, x: f32) -> f32 { let up = select(x >= a, x <= a, (bitcast<u32>(b) & ~bitcast<u32>(a) & u32(0x80000000u)) != u32(0u)); let t = select(clamp((x - a) / (b - a), f32(0.0f), f32(1.0f)), select(f32(0.0f), f32(1.0f), up), a == b); return t * t * (3.0f - 2.0f * t); }
fn st__mod_f32(x: f32, y: f32) -> f32 { return x - y * floor(x / y); }
fn st__rt_f32(x: f32) -> f32 { return x; }
fn st__rt_vec3f(x: vec3f) -> vec3f { return x; }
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
fn u_vnoise(st__a0: vec2f) -> f32 {
var u_p: vec2f = st__a0;
var u_i: vec2f = floor(u_p);
var u_f: vec2f = fract(u_p);
var u_u: vec2f = ((u_f * u_f) * (3.0f - (2.0f * u_f)));
var u_a: f32 = u_hash12(u_i);
var u_b: f32 = u_hash12((u_i + vec2f(1.0f, 0.0f)));
var u_c: f32 = u_hash12((u_i + vec2f(0.0f, 1.0f)));
var u_d: f32 = u_hash12((u_i + vec2f(1.0f, 1.0f)));
return mix(mix(u_a, u_b, (u_u).x), mix(u_c, u_d, (u_u).x), (u_u).y);
}
fn u_rot2(st__a0: f32) -> mat2x2f {
var u_a: f32 = st__a0;
var u_c: f32 = cos(u_a);
var u_s: f32 = sin(u_a);
return mat2x2f(u_c, (-u_s), u_s, u_c);
}
fn u_sheetVertex(st__a0: vec2f, st__a1: f32, st__a2: f32) -> vec3f {
var u_id: vec2f = st__a0;
var u_seed: f32 = st__a1;
var u_sharpness: f32 = st__a2;
var u_rnd: vec2f = u_hash22((u_id + u_seed));
var u_jitter: vec2f = ((u_rnd - 0.5f) * 0.54f);
var u_h: f32 = u_hash12(((u_id * 1.37f) + (u_seed * 7.13f)));
var u_hContrast: f32 = mix(u_h, st__smoothstep_f32(0.12f, 0.88f, u_h), (0.35f + (0.45f * u_sharpness)));
var u_alt: f32 = st__mod_f32(((u_id).x + (u_id).y), 2.0f);
u_hContrast = mix(u_hContrast, mix(0.12f, 0.94f, u_alt), 0.22f);
return vec3f((u_id + u_jitter), u_hContrast);
}
fn u_evalTriLayer(st__a0: vec2f, st__a1: f32, st__a2: f32, st__a3: f32, st__a4: f32, st__a5: f32) -> t_TriSample {
var u_p: vec2f = st__a0;
var u_scale: f32 = st__a1;
var u_seed: f32 = st__a2;
var u_amp: f32 = st__a3;
var u_bowAmt: f32 = st__a4;
var u_sharpness: f32 = st__a5;
var u_gp: vec2f = (u_p * u_scale);
var u_base: vec2f = floor((u_gp - 0.5f));
var u_V: array<vec3f, 9>;
{
var u_j: i32 = 0i;
loop {
if (!((u_j < 3i))) { break; }
{
{
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 3i))) { break; }
{
{
var u_id: vec2f = (u_base + vec2f(f32(u_i), f32(u_j)));
u_V[((u_j * 3i) + u_i)] = u_sheetVertex(u_id, u_seed, u_sharpness);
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
var u_bestMinBary: f32 = (-1e9f);
var u_bestBary: vec3f = vec3f(1.0f, 0.0f, 0.0f);
var u_bA: vec3f = u_V[0i];
var u_bB: vec3f = u_V[1i];
var u_bC: vec3f = u_V[3i];
var u_bestGrad: vec2f = vec2f(0.0f);
var u_bestFacetId: f32 = 0.0f;
{
var u_qy: i32 = 0i;
loop {
if (!((u_qy < 2i))) { break; }
{
{
{
var u_qx: i32 = 0i;
loop {
if (!((u_qx < 2i))) { break; }
{
{
var u_v00: vec3f = u_V[((u_qy * 3i) + u_qx)];
var u_v10: vec3f = u_V[(((u_qy * 3i) + u_qx) + 1i)];
var u_v01: vec3f = u_V[(((u_qy + 1i) * 3i) + u_qx)];
var u_v11: vec3f = u_V[((((u_qy + 1i) * 3i) + u_qx) + 1i)];
var u_d0: vec2f = ((u_v11).xy - (u_v00).xy);
var u_d1: vec2f = ((u_v10).xy - (u_v01).xy);
var u_splitMain: bool = (dot(u_d0, u_d0) <= dot(u_d1, u_d1));
{
var u_t: i32 = 0i;
loop {
if (!((u_t < 2i))) { break; }
{
{
var u_A: vec3f;
var u_B: vec3f;
var u_C: vec3f;
if (u_splitMain) {
{
if ((u_t == 0i)) {
{
u_A = u_v00;
u_B = u_v10;
u_C = u_v11;
}
} else {
{
u_A = u_v00;
u_B = u_v11;
u_C = u_v01;
}
}
}
} else {
{
if ((u_t == 0i)) {
{
u_A = u_v00;
u_B = u_v10;
u_C = u_v01;
}
} else {
{
u_A = u_v10;
u_B = u_v11;
u_C = u_v01;
}
}
}
}
var u_e0: vec2f = ((u_B).xy - (u_A).xy);
var u_e1: vec2f = ((u_C).xy - (u_A).xy);
var u_ep: vec2f = (u_gp - (u_A).xy);
var u_det: f32 = (((u_e0).x * (u_e1).y) - ((u_e1).x * (u_e0).y));
var u_invDet: f32 = (1.0f / (u_det + 1e-7f));
var u_v: f32 = ((((u_ep).x * (u_e1).y) - ((u_e1).x * (u_ep).y)) * u_invDet);
var u_w: f32 = ((((u_e0).x * (u_ep).y) - ((u_ep).x * (u_e0).y)) * u_invDet);
var u_u: f32 = ((1.0f - u_v) - u_w);
var u_mB: f32 = min(u_u, min(u_v, u_w));
if ((u_mB > u_bestMinBary)) {
{
u_bestMinBary = u_mB;
u_bestBary = vec3f(u_u, u_v, u_w);
u_bA = u_A;
u_bB = u_B;
u_bC = u_C;
var u_dBA: f32 = ((u_B).z - (u_A).z);
var u_dCA: f32 = ((u_C).z - (u_A).z);
u_bestGrad = vec2f(((((u_e1).y * u_dBA) - ((u_e0).y * u_dCA)) * u_invDet), ((((-(u_e1).x) * u_dBA) + ((u_e0).x * u_dCA)) * u_invDet));
u_bestFacetId = u_hash12((floor(((((u_A).xy + (u_B).xy) + (u_C).xy) * 3.17f)) + u_seed));
}
}
}
}
continuing {
u_t = (u_t + 1i);
}
}
}
}
}
continuing {
u_qx = (u_qx + 1i);
}
}
}
}
}
continuing {
u_qy = (u_qy + 1i);
}
}
}
var u_bw: vec3f = max(u_bestBary, vec3f(0.0f));
u_bw = (u_bw / max((((u_bw).x + (u_bw).y) + (u_bw).z), 1e-6f));
var u_hLin: f32 = ((((u_bw).x * (u_bA).z) + ((u_bw).y * (u_bB).z)) + ((u_bw).z * (u_bC).z));
var u_bowSign: f32 = ((u_bestFacetId - 0.5f) * 2.0f);
var u_hBow: f32 = ((u_bowSign * u_bowAmt) * ((((u_bw).x * (u_bw).y) * (u_bw).z) * 27.0f));
var u_ts: t_TriSample;
u_ts.u_h = ((u_hLin + u_hBow) * u_amp);
u_ts.u_grad = (u_bestGrad * (u_scale * u_amp));
u_ts.u_ridgeProx = min(max((min((u_bw).x, min((u_bw).y, (u_bw).z)) * 3.0f), 0.0f), 1.0f);
u_ts.u_dConeProx = min(max(((max((u_bw).x, max((u_bw).y, (u_bw).z)) - 0.55f) / 0.45f), 0.0f), 1.0f);
u_ts.u_facetId = u_bestFacetId;
return u_ts;
}
fn u_toSheetCoords(st__a0: vec2f) -> vec2f {
var u_xz: vec2f = st__a0;
return (u_rot2(0.24f) * u_xz);
}
fn u_evalFoil(st__a0: vec2f) -> t_FoilEval {
var u_xz: vec2f = st__a0;
var u_openVal: f32 = min(max(u_uOpen, 0.0f), 1.0f);
var u_q: vec2f = u_toSheetCoords(u_xz);
var u_shrink: f32 = (1.0f - (0.11f * u_openVal));
var u_qSheet: vec2f = (u_q / u_shrink);
var u_amp1: f32 = mix(0.115f, 0.275f, u_openVal);
var u_bow1: f32 = mix(0.055f, 0.028f, u_openVal);
var u_t1: t_TriSample = u_evalTriLayer((u_qSheet + vec2f(0.18f, (-0.11f))), 2.55f, 11.7f, u_amp1, u_bow1, u_openVal);
var u_q2: vec2f = (u_rot2(0.66f) * u_qSheet);
var u_amp2: f32 = mix(0.028f, 0.072f, u_openVal);
var u_bow2: f32 = mix(0.04f, 0.018f, u_openVal);
var u_t2: t_TriSample = u_evalTriLayer((u_q2 + vec2f((-0.42f), 0.31f)), 5.4f, 37.3f, u_amp2, u_bow2, u_openVal);
var u_q3: vec2f = (u_rot2(1.27f) * u_qSheet);
var u_amp3: f32 = mix(0.005f, 0.016f, u_openVal);
var u_t3: t_TriSample = u_evalTriLayer((u_q3 + vec2f(0.73f, 0.19f)), 11.8f, 83.1f, u_amp3, 0.0f, u_openVal);
var u_cornerField: f32 = st__smoothstep_f32(0.18f, 0.92f, (((u_q).x * 0.78f) + ((u_q).y * 0.65f)));
var u_liftCorner: f32 = ((u_cornerField * u_cornerField) * mix(0.14f, 0.25f, u_openVal));
var u_gradLift: vec2f = ((((2.0f * u_cornerField) * mix(0.14f, 0.25f, u_openVal)) * vec2f(0.78f, 0.65f)) * 1.1f);
var u_backLiftF: f32 = st__smoothstep_f32(0.32f, 0.98f, (((-(u_q).x) * 0.70f) - ((u_q).y * 0.72f)));
var u_liftBack: f32 = ((u_backLiftF * u_backLiftF) * mix(0.06f, 0.12f, u_openVal));
var u_hTotal: f32 = (((((0.0055f + u_t1.u_h) + u_t2.u_h) + u_t3.u_h) + u_liftCorner) + u_liftBack);
var u_anchorDip: f32 = (0.022f * exp(((-dot((u_q - vec2f((-0.18f), 0.12f)), (u_q - vec2f((-0.18f), 0.12f)))) * 3.2f)));
u_hTotal = max((u_FOIL_HALF_THICK + 0.0012f), (u_hTotal - u_anchorDip));
var u_g2: vec2f = (u_rot2((-0.66f)) * u_t2.u_grad);
var u_g3: vec2f = (u_rot2((-1.27f)) * u_t3.u_grad);
var u_gradSheet: vec2f = ((((u_t1.u_grad + u_g2) + u_g3) / u_shrink) + u_gradLift);
var u_gradWorld: vec2f = (u_rot2((-0.24f)) * u_gradSheet);
var u_halfSize: vec2f = (vec2f(0.76f, 0.56f) * u_shrink);
var u_crinkleWarp: vec2f = vec2f(((0.028f * sin((((u_q).y * 5.2f) + 0.7f))) + (0.014f * ((u_t1.u_h / max(u_amp1, 0.01f)) - 0.5f))), ((0.026f * cos((((u_q).x * 4.7f) - 0.4f))) + (0.012f * ((u_t2.u_h / max(u_amp2, 0.01f)) - 0.5f))));
var u_bq: vec2f = (abs((u_q + u_crinkleWarp)) - u_halfSize);
var u_dBox: f32 = ((length(max(u_bq, vec2f(0.0f))) + min(max((u_bq).x, (u_bq).y), 0.0f)) - 0.012f);
var u_tear: f32 = ((u_vnoise((u_q * 34.0f)) - 0.5f) * 0.0045f);
var u_dEdge: f32 = (u_dBox + u_tear);
var u_fe: t_FoilEval;
u_fe.u_height = u_hTotal;
u_fe.u_grad = u_gradWorld;
u_fe.u_ridgeProx = min(u_t1.u_ridgeProx, mix(1.0f, u_t2.u_ridgeProx, 0.65f));
u_fe.u_dConeProx = max(u_t1.u_dConeProx, (u_t2.u_dConeProx * 0.55f));
u_fe.u_facetId = u_t1.u_facetId;
u_fe.u_dEdge = u_dEdge;
u_fe.u_sheetUV = u_qSheet;
return u_fe;
}
fn u_mapHero(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_bp: vec3f = (abs((u_p - vec3f(0.0f, 0.30f, 0.0f))) - vec3f(1.10f, 0.36f, 0.92f));
var u_dBound: f32 = (length(max(u_bp, vec3f(0.0f))) + min(max((u_bp).x, max((u_bp).y, (u_bp).z)), 0.0f));
if ((u_dBound > 0.12f)) {
{
return u_dBound;
}
}
var u_fe: t_FoilEval = u_evalFoil((u_p).xz);
var u_invLip: f32 = (1.0f / sqrt((1.0f + dot(u_fe.u_grad, u_fe.u_grad))));
u_invLip = min(max(u_invLip, 0.32f), 1.0f);
var u_dSurf: f32 = ((abs(((u_p).y - u_fe.u_height)) * u_invLip) - u_FOIL_HALF_THICK);
var u_w: vec2f = vec2f(u_fe.u_dEdge, u_dSurf);
var u_dFoil: f32 = ((min(max((u_w).x, (u_w).y), 0.0f) + length(max(u_w, vec2f(0.0f)))) - 0.0006f);
return u_dFoil;
}
fn u_mapScene(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
return min((u_p).y, u_mapHero(u_p));
}
fn u_calcHeroNormal(st__a0: vec3f) -> vec3f {
var u_p: vec3f = st__a0;
const u_k: vec2f = vec2f(1.0f, (-1.0f));
const u_h: f32 = 0.00065f;
return normalize((((((u_k).xyy * u_mapHero((u_p + ((u_k).xyy * st__rt_f32(u_h))))) + ((u_k).yyx * u_mapHero((u_p + ((u_k).yyx * st__rt_f32(u_h)))))) + ((u_k).yxy * u_mapHero((u_p + ((u_k).yxy * st__rt_f32(u_h)))))) + ((u_k).xxx * u_mapHero((u_p + ((u_k).xxx * st__rt_f32(u_h)))))));
}
fn u_calcSoftShadow(st__a0: vec3f, st__a1: vec3f, st__a2: vec3f, st__a3: f32, st__a4: f32) -> f32 {
var u_p: vec3f = st__a0;
var u_N: vec3f = st__a1;
var u_rd: vec3f = st__a2;
var u_tMax: f32 = st__a3;
var u_k: f32 = st__a4;
var u_res: f32 = 1.0f;
var u_t: f32 = 0.025f;
var u_ro: vec3f = (u_p + (u_N * 0.014f));
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 64i))) { break; }
{
{
var u_h: f32 = u_mapHero((u_ro + (u_rd * u_t)));
u_res = min(u_res, ((u_k * u_h) / u_t));
if (((u_res < 0.005f) | (u_t > u_tMax))) {
break;
}
u_t = (u_t + max(u_h, 0.015f));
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
var u_N: vec3f = st__a1;
var u_occ: f32 = 0.0f;
var u_sca: f32 = 1.0f;
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 5i))) { break; }
{
{
var u_h: f32 = (0.014f + (0.032f * f32(u_i)));
var u_d: f32 = u_mapScene((u_p + (u_N * u_h)));
u_occ = (u_occ + ((u_h - u_d) * u_sca));
u_sca = (u_sca * 0.72f);
}
}
continuing {
u_i = (u_i + 1i);
}
}
}
return min(max((1.0f - (2.4f * u_occ)), 0.14f), 1.0f);
}
fn u_softboxPatch(st__a0: vec3f, st__a1: vec3f, st__a2: vec3f, st__a3: vec3f, st__a4: vec2f, st__a5: f32) -> f32 {
var u_rd: vec3f = st__a0;
var u_centerDir: vec3f = st__a1;
var u_rightAxis: vec3f = st__a2;
var u_upAxis: vec3f = st__a3;
var u_halfExt: vec2f = st__a4;
var u_edgeSoft: f32 = st__a5;
var u_denom: f32 = dot(u_rd, u_centerDir);
if ((u_denom <= 0.05f)) {
return 0.0f;
}
var u_proj: vec3f = ((u_rd / u_denom) - u_centerDir);
var u_u: f32 = abs(dot(u_proj, u_rightAxis));
var u_v: f32 = abs(dot(u_proj, u_upAxis));
var u_sx: f32 = (1.0f - st__smoothstep_f32(((u_halfExt).x - u_edgeSoft), ((u_halfExt).x + u_edgeSoft), u_u));
var u_sy: f32 = (1.0f - st__smoothstep_f32(((u_halfExt).y - u_edgeSoft), ((u_halfExt).y + u_edgeSoft), u_v));
var u_radial: f32 = (1.0f - (0.22f * min(max(length(vec2f((u_u / (u_halfExt).x), (u_v / (u_halfExt).y))), 0.0f), 1.0f)));
return ((u_sx * u_sy) * u_radial);
}
fn u_sampleStudioEnv(st__a0: vec3f, st__a1: f32) -> vec3f {
var u_rd: vec3f = st__a0;
var u_rough: f32 = st__a1;
u_rd = normalize(u_rd);
var u_edge: f32 = mix(0.035f, 0.38f, (u_rough * u_rough));
var u_drift: f32 = (0.04f * sin((u_iTime * 0.35f)));
var u_upGrad: f32 = st__smoothstep_f32((-0.15f), 0.85f, (u_rd).y);
var u_col: vec3f = mix(vec3f(0.048f, 0.050f, 0.056f), vec3f(0.115f, 0.122f, 0.135f), vec3f(u_upGrad));
if (((u_rd).y < 0.0f)) {
{
var u_fl: f32 = st__smoothstep_f32(0.0f, (-0.55f), (u_rd).y);
u_col = mix(u_col, vec3f(0.038f, 0.040f, 0.045f), vec3f(u_fl));
}
}
if (((u_uLightMode == 0i) | (u_uLightMode == 1i))) {
{
var u_keyDir: vec3f = normalize(vec3f(((-0.42f) + u_drift), 0.78f, 0.45f));
var u_keyR: vec3f = normalize(cross(vec3f(0.0f, 1.0f, 0.0f), u_keyDir));
var u_keyU: vec3f = cross(u_keyDir, u_keyR);
var u_keyBox: f32 = u_softboxPatch(u_rd, u_keyDir, u_keyR, u_keyU, vec2f(0.56f, 0.38f), u_edge);
var u_rimDir: vec3f = normalize(vec3f(0.76f, 0.46f, (-0.45f)));
var u_rimR: vec3f = normalize(cross(vec3f(0.0f, 1.0f, 0.0f), u_rimDir));
var u_rimU: vec3f = cross(u_rimDir, u_rimR);
var u_rimStrip: f32 = u_softboxPatch(u_rd, u_rimDir, u_rimR, u_rimU, vec2f(0.16f, 0.62f), (u_edge * 0.85f));
var u_fillDir: vec3f = normalize(vec3f((-0.82f), 0.30f, (-0.48f)));
var u_fillR: vec3f = normalize(cross(vec3f(0.0f, 1.0f, 0.0f), u_fillDir));
var u_fillU: vec3f = cross(u_fillDir, u_fillR);
var u_fillCard: f32 = u_softboxPatch(u_rd, u_fillDir, u_fillR, u_fillU, vec2f(0.45f, 0.34f), (u_edge * 1.3f));
var u_flag1Dir: vec3f = normalize(vec3f(0.18f, 0.56f, 0.78f));
var u_f1R: vec3f = normalize(cross(vec3f(0.0f, 1.0f, 0.0f), u_flag1Dir));
var u_f1U: vec3f = cross(u_flag1Dir, u_f1R);
var u_negFlag1: f32 = u_softboxPatch(u_rd, u_flag1Dir, u_f1R, u_f1U, vec2f(0.32f, 0.46f), (u_edge * 0.75f));
var u_flag2Dir: vec3f = normalize(vec3f(0.38f, 0.78f, (-0.46f)));
var u_f2R: vec3f = normalize(cross(vec3f(0.0f, 1.0f, 0.0f), u_flag2Dir));
var u_f2U: vec3f = cross(u_flag2Dir, u_f2R);
var u_negFlag2: f32 = u_softboxPatch(u_rd, u_flag2Dir, u_f2R, u_f2U, vec2f(0.28f, 0.38f), (u_edge * 0.75f));
var u_keyTint: vec3f = select(vec3f(1.03f, 0.99f, 0.95f), vec3f(1.0f), (u_uLightMode == 1i));
var u_rimTint: vec3f = select(vec3f(0.92f, 0.96f, 1.04f), vec3f(1.0f), (u_uLightMode == 1i));
var u_fillTint: vec3f = select(vec3f(0.86f, 0.91f, 1.00f), vec3f(1.0f), (u_uLightMode == 1i));
u_col = (u_col + ((u_keyTint * u_keyBox) * 2.25f));
u_col = (u_col + ((u_rimTint * u_rimStrip) * 2.05f));
u_col = (u_col + ((u_fillTint * u_fillCard) * 0.52f));
var u_flagMask: f32 = min(max(max(u_negFlag1, u_negFlag2), 0.0f), 1.0f);
u_col = mix(u_col, vec3f(0.034f, 0.036f, 0.041f), vec3f((u_flagMask * (0.88f - (0.35f * u_rough)))));
}
} else {
if ((u_uLightMode == 2i)) {
{
var u_rakeDir: vec3f = normalize(vec3f(0.92f, 0.24f, 0.28f));
var u_rR: vec3f = normalize(cross(vec3f(0.0f, 1.0f, 0.0f), u_rakeDir));
var u_rU: vec3f = cross(u_rakeDir, u_rR);
var u_rakeStrip: f32 = u_softboxPatch(u_rd, u_rakeDir, u_rR, u_rU, vec2f(0.70f, 0.16f), (u_edge * 0.8f));
var u_oppDir: vec3f = normalize(vec3f((-0.88f), 0.28f, (-0.35f)));
var u_oR: vec3f = normalize(cross(vec3f(0.0f, 1.0f, 0.0f), u_oppDir));
var u_oU: vec3f = cross(u_oppDir, u_oR);
var u_oppBounce: f32 = u_softboxPatch(u_rd, u_oppDir, u_oR, u_oU, vec2f(0.52f, 0.24f), (u_edge * 1.4f));
u_col = (u_col * 0.65f);
u_col = (u_col + ((vec3f(1.08f, 0.97f, 0.88f) * u_rakeStrip) * 2.55f));
u_col = (u_col + ((vec3f(0.75f, 0.85f, 1.00f) * u_oppBounce) * 0.42f));
}
} else {
{
var u_backDir: vec3f = normalize(vec3f((-0.08f), 0.38f, (-0.92f)));
var u_bR: vec3f = normalize(cross(vec3f(0.0f, 1.0f, 0.0f), u_backDir));
var u_bU: vec3f = cross(u_backDir, u_bR);
var u_backBox: f32 = u_softboxPatch(u_rd, u_backDir, u_bR, u_bU, vec2f(0.78f, 0.42f), u_edge);
var u_frontDir: vec3f = normalize(vec3f(0.22f, 0.48f, 0.85f));
var u_fR: vec3f = normalize(cross(vec3f(0.0f, 1.0f, 0.0f), u_frontDir));
var u_fU: vec3f = cross(u_frontDir, u_fR);
var u_frontCard: f32 = u_softboxPatch(u_rd, u_frontDir, u_fR, u_fU, vec2f(0.45f, 0.30f), (u_edge * 1.5f));
u_col = (u_col * 0.72f);
u_col = (u_col + ((vec3f(1.04f, 0.99f, 0.94f) * u_backBox) * 2.45f));
u_col = (u_col + ((vec3f(0.84f, 0.90f, 1.00f) * u_frontCard) * 0.38f));
}
}
}
if ((u_uLightMode == 1i)) {
{
var u_g: f32 = dot(u_col, vec3f(0.2126f, 0.7152f, 0.0722f));
u_col = vec3f(u_g);
}
}
return u_col;
}
fn u_fresnelSchlick(st__a0: f32, st__a1: vec3f) -> vec3f {
var u_cosTheta: f32 = st__a0;
var u_F0: vec3f = st__a1;
return (u_F0 + ((1.0f - u_F0) * pow(min(max((1.0f - u_cosTheta), 0.0f), 1.0f), 5.0f)));
}
fn u_fresnelSchlickRoughness(st__a0: f32, st__a1: vec3f, st__a2: f32) -> vec3f {
var u_cosTheta: f32 = st__a0;
var u_F0: vec3f = st__a1;
var u_rough: f32 = st__a2;
return (u_F0 + ((max(vec3f((1.0f - u_rough)), u_F0) - u_F0) * pow(min(max((1.0f - u_cosTheta), 0.0f), 1.0f), 5.0f)));
}
fn u_distributionGGX(st__a0: vec3f, st__a1: vec3f, st__a2: f32) -> f32 {
var u_N: vec3f = st__a0;
var u_H: vec3f = st__a1;
var u_rough: f32 = st__a2;
var u_a: f32 = (u_rough * u_rough);
var u_a2: f32 = (u_a * u_a);
var u_NdotH: f32 = max(dot(u_N, u_H), 0.0f);
var u_denom: f32 = (((u_NdotH * u_NdotH) * (u_a2 - 1.0f)) + 1.0f);
return (u_a2 / (((u_PI * u_denom) * u_denom) + 1e-6f));
}
fn u_geometrySmith(st__a0: f32, st__a1: f32, st__a2: f32) -> f32 {
var u_NdotV: f32 = st__a0;
var u_NdotL: f32 = st__a1;
var u_rough: f32 = st__a2;
var u_r: f32 = (u_rough + 1.0f);
var u_k: f32 = ((u_r * u_r) * 0.125f);
var u_gv: f32 = (u_NdotV / ((u_NdotV * (1.0f - u_k)) + u_k));
var u_gl: f32 = (u_NdotL / ((u_NdotL * (1.0f - u_k)) + u_k));
return (u_gv * u_gl);
}
fn u_evalDirectLight(st__a0: vec3f, st__a1: vec3f, st__a2: vec3f, st__a3: vec3f, st__a4: vec3f, st__a5: vec3f, st__a6: f32, st__a7: f32) -> vec3f {
var u_N: vec3f = st__a0;
var u_V: vec3f = st__a1;
var u_L: vec3f = st__a2;
var u_radiance: vec3f = st__a3;
var u_albedo: vec3f = st__a4;
var u_F0: vec3f = st__a5;
var u_metallic: f32 = st__a6;
var u_rough: f32 = st__a7;
var u_NdotL: f32 = max(dot(u_N, u_L), 0.0f);
if ((u_NdotL <= 0.0f)) {
return vec3f(0.0f);
}
var u_NdotV: f32 = max(dot(u_N, u_V), 0.001f);
var u_H: vec3f = normalize((u_V + u_L));
var u_D: f32 = u_distributionGGX(u_N, u_H, u_rough);
var u_G: f32 = u_geometrySmith(u_NdotV, u_NdotL, u_rough);
var u_F: vec3f = u_fresnelSchlick(max(dot(u_H, u_V), 0.0f), u_F0);
var u_spec: vec3f = (((u_D * u_G) * u_F) / (((4.0f * u_NdotV) * u_NdotL) + 0.001f));
var u_kD: vec3f = ((1.0f - u_F) * (1.0f - u_metallic));
return (((((u_kD * u_albedo) / u_PI) + u_spec) * u_radiance) * u_NdotL);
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
fn u_getCamera(u_ro: ptr<function, vec3f>, u_ta: ptr<function, vec3f>, u_fov: ptr<function, f32>) {
var u_sway: f32 = (0.035f * sin((u_iTime * 0.28f)));
if ((u_uCamMode == 1i)) {
{
(*u_ro) = vec3f((0.62f + (u_sway * 0.4f)), 0.36f, 0.72f);
(*u_ta) = vec3f(0.24f, 0.14f, 0.16f);
(*u_fov) = 0.72f;
}
} else {
{
(*u_ro) = vec3f((0.55f + u_sway), 1.18f, 1.88f);
(*u_ta) = vec3f(0.02f, 0.11f, (-0.02f));
(*u_fov) = 0.68f;
}
}
}
fn u_main() {
var u_uv: vec2f = (((st__fragCoord).xy - (0.5f * (u_iResolution).xy)) / ((u_iResolution).xy).y);
var u_ro: vec3f;
var u_ta: vec3f;
var u_fov: f32;
var st__t0: vec3f = u_ro;
var st__t1: vec3f = u_ta;
var st__t2: f32 = u_fov;
u_getCamera(&st__t0, &st__t1, &st__t2);
u_ro = st__t0;
u_ta = st__t1;
u_fov = st__t2;
var u_fw: vec3f = normalize((u_ta - u_ro));
var u_rt: vec3f = normalize(cross(u_fw, vec3f(0.0f, 1.0f, 0.0f)));
var u_up: vec3f = cross(u_rt, u_fw);
var u_rd: vec3f = normalize(((u_fw + (((u_uv).x * u_rt) * u_fov)) + (((u_uv).y * u_up) * u_fov)));
var u_t: f32 = 0.0f;
var u_tMax: f32 = 14.0f;
var u_hit: bool = false;
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 140i))) { break; }
{
{
var u_p: vec3f = (u_ro + (u_rd * u_t));
var u_d: f32 = u_mapScene(u_p);
if ((u_d < 0.00045f)) {
{
u_hit = true;
break;
}
}
var u_stepScale: f32 = select(0.95f, 0.72f, (((u_p).y < 0.55f) & (length((u_p).xz) < 1.35f)));
u_t = (u_t + (u_d * u_stepScale));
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
var u_col: vec3f = (u_sampleStudioEnv(u_rd, 0.62f) * 0.68f);
if (u_hit) {
{
var u_p: vec3f = (u_ro + (u_rd * u_t));
var u_dHero: f32 = u_mapHero(u_p);
var u_isBench: bool = ((u_p).y <= (u_dHero + 0.001f));
var u_L1: vec3f;
var u_L2: vec3f;
var u_C1: vec3f;
var u_C2: vec3f;
if ((u_uLightMode == 2i)) {
{
u_L1 = normalize(vec3f(0.92f, 0.24f, 0.28f));
u_L2 = normalize(vec3f((-0.75f), 0.35f, (-0.45f)));
u_C1 = vec3f(2.40f, 2.18f, 1.98f);
u_C2 = vec3f(0.45f, 0.52f, 0.64f);
}
} else {
if ((u_uLightMode == 3i)) {
{
u_L1 = normalize(vec3f((-0.10f), 0.42f, (-0.90f)));
u_L2 = normalize(vec3f(0.32f, 0.55f, 0.77f));
u_C1 = vec3f(2.35f, 2.24f, 2.12f);
u_C2 = vec3f(0.48f, 0.54f, 0.62f);
}
} else {
{
u_L1 = normalize(vec3f((-0.42f), 0.78f, 0.45f));
u_L2 = normalize(vec3f(0.76f, 0.46f, (-0.45f)));
u_C1 = select(vec3f(2.12f, 2.04f, 1.96f), vec3f(2.05f), (u_uLightMode == 1i));
u_C2 = select(vec3f(1.08f, 1.15f, 1.26f), vec3f(1.15f), (u_uLightMode == 1i));
}
}
}
var u_V: vec3f = (-u_rd);
if (u_isBench) {
{
var u_N: vec3f = vec3f(0.0f, 1.0f, 0.0f);
var u_grain: f32 = ((u_vnoise(((u_p).xz * 42.0f)) * 0.5f) + (u_vnoise(((u_p).xz * 125.0f)) * 0.5f));
var u_benchAlbedo: vec3f = (vec3f(0.052f, 0.055f, 0.062f) * (0.90f + (0.20f * u_grain)));
if ((u_uLightMode == 1i)) {
{
u_benchAlbedo = (vec3f(0.056f) * (0.90f + (0.20f * u_grain)));
}
}
var u_rough: f32 = (0.52f + (0.14f * u_grain));
var u_F0: vec3f = vec3f(0.04f);
var u_sh1: f32 = u_calcSoftShadow(u_p, u_N, u_L1, 3.2f, 10.0f);
var u_sh2: f32 = u_calcSoftShadow(u_p, u_N, u_L2, 3.2f, 8.0f);
var u_ao: f32 = u_calcAO(u_p, u_N);
var u_direct: vec3f = ((u_evalDirectLight(u_N, u_V, u_L1, u_C1, u_benchAlbedo, u_F0, 0.0f, u_rough) * u_sh1) + (u_evalDirectLight(u_N, u_V, u_L2, u_C2, u_benchAlbedo, u_F0, 0.0f, u_rough) * u_sh2));
var u_R: vec3f = reflect((-u_V), u_N);
var u_envSpec: vec3f = (u_sampleStudioEnv(u_R, u_rough) * u_fresnelSchlickRoughness(max(dot(u_N, u_V), 0.0f), u_F0, u_rough));
var u_envDiff: vec3f = ((u_sampleStudioEnv(u_N, 0.95f) * u_benchAlbedo) * 0.45f);
var u_feBench: t_FoilEval = u_evalFoil((u_p).xz);
var u_underMask: f32 = (st__smoothstep_f32(0.18f, (-0.05f), u_feBench.u_dEdge) * exp(((-u_feBench.u_height) * 4.5f)));
var u_bounceTint: vec3f = select(vec3f(0.16f, 0.085f, 0.052f), vec3f(0.11f), (u_uLightMode == 1i));
var u_bounce: vec3f = ((u_bounceTint * u_underMask) * (0.45f + (0.55f * u_sh1)));
u_col = ((((u_direct + u_envDiff) + (u_envSpec * 0.55f)) + u_bounce) * u_ao);
var u_distFade: f32 = st__smoothstep_f32(2.4f, 9.5f, length((u_p).xz));
var u_bgCol: vec3f = (u_sampleStudioEnv(u_rd, 0.62f) * 0.68f);
u_col = mix(u_col, u_bgCol, vec3f(u_distFade));
}
} else {
{
var u_N: vec3f = u_calcHeroNormal(u_p);
var u_fe: t_FoilEval = u_evalFoil((u_p).xz);
var u_signedY: f32 = ((u_p).y - u_fe.u_height);
var u_isUnderside: f32 = st__smoothstep_f32(0.0005f, (-0.0018f), u_signedY);
var u_isRim: f32 = (st__smoothstep_f32((-0.0085f), (-0.0010f), u_fe.u_dEdge) * (1.0f - (abs((u_N).y) * 0.65f)));
var u_brushUV: vec2f = (u_fe.u_sheetUV * vec2f(22.0f, 210.0f));
var u_brush: f32 = (u_vnoise(u_brushUV) - 0.5f);
var u_microGrain: f32 = (u_vnoise((u_fe.u_sheetUV * 95.0f)) - 0.5f);
var u_tangent: vec3f = normalize(cross(u_N, (vec3f(0.0f, 0.0f, 1.0f) + st__rt_vec3f(vec3f(0.001f, 0.0f, 0.0f)))));
var u_bitangent: vec3f = normalize(cross(u_N, u_tangent));
var u_ridgeLine: f32 = (1.0f - st__smoothstep_f32(0.0f, 0.09f, u_fe.u_ridgeProx));
u_N = normalize(((u_N + (u_bitangent * (u_brush * 0.022f))) + (u_tangent * (u_microGrain * 0.008f))));
var u_silverF0: vec3f = vec3f(0.91f, 0.925f, 0.945f);
var u_copperF0: vec3f = vec3f(0.95f, 0.61f, 0.46f);
var u_rimF0: vec3f = vec3f(0.96f, 0.88f, 0.80f);
if ((u_uLightMode == 1i)) {
{
u_silverF0 = vec3f(0.92f);
u_copperF0 = vec3f(0.74f);
u_rimF0 = vec3f(0.88f);
}
}
var u_F0: vec3f = mix(u_silverF0, u_copperF0, vec3f(u_isUnderside));
u_F0 = mix(u_F0, u_rimF0, vec3f(min(max((u_isRim * 0.8f), 0.0f), 1.0f)));
var u_baseRough: f32 = mix(0.115f, 0.165f, u_isUnderside);
var u_rough: f32 = min(max(((((u_baseRough + (0.032f * (u_fe.u_facetId - 0.5f))) + (0.055f * u_ridgeLine)) + (0.025f * u_fe.u_dConeProx)) + (0.015f * u_brush)), 0.075f), 0.30f);
var u_sh1: f32 = u_calcSoftShadow(u_p, u_N, u_L1, 2.4f, 14.0f);
var u_sh2: f32 = u_calcSoftShadow(u_p, u_N, u_L2, 2.4f, 12.0f);
var u_ao: f32 = u_calcAO(u_p, u_N);
var u_direct: vec3f = ((u_evalDirectLight(u_N, u_V, u_L1, u_C1, vec3f(0.02f), u_F0, 0.98f, u_rough) * u_sh1) + (u_evalDirectLight(u_N, u_V, u_L2, u_C2, vec3f(0.02f), u_F0, 0.98f, u_rough) * u_sh2));
var u_R: vec3f = reflect((-u_V), u_N);
var u_NdotV: f32 = max(dot(u_N, u_V), 0.001f);
var u_Fenv: vec3f = u_fresnelSchlickRoughness(u_NdotV, u_F0, u_rough);
var u_envRefl: vec3f = u_sampleStudioEnv(u_R, u_rough);
var u_valleyOcc: f32 = st__smoothstep_f32(0.95f, 0.25f, u_ao);
var u_multiBounce: vec3f = (((u_F0 * u_F0) * u_sampleStudioEnv(normalize(mix(u_R, u_N, vec3f(0.55f))), 0.55f)) * (0.38f * u_valleyOcc));
var u_rimGlint: f32 = ((u_isRim * pow((1.0f - u_NdotV), 2.2f)) * (0.45f + (0.55f * u_sh1)));
u_col = ((u_direct + (((u_envRefl * u_Fenv) + u_multiBounce) * mix(0.32f, 1.0f, u_ao))) + ((u_F0 * u_rimGlint) * 0.48f));
}
}
}
}
u_col = (u_col * 0.86f);
u_col = u_acesToneMap(u_col);
var u_vigUV: vec2f = (((st__fragCoord).xy / (u_iResolution).xy) - 0.5f);
var u_vig: f32 = (1.0f - (0.22f * dot(u_vigUV, u_vigUV)));
u_col = (u_col * u_vig);
if ((u_uLightMode == 1i)) {
{
var u_lum: f32 = dot(u_col, vec3f(0.2126f, 0.7152f, 0.0722f));
u_col = vec3f(u_lum);
}
}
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
