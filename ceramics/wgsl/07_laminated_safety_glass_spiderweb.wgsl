// Ported from ceramics/lib/07_laminated_safety_glass_spiderweb.glsl with glsl-to-wgsl (naga-backed)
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
const u_FAR: f32 = 18.0f;
const u_PANE_HALF: vec2f = vec2f(0.68f, 0.50f);
const u_PANE_HZ: f32 = 0.048f;
const u_PVB_HZ: f32 = 0.0065f;
const u_PANE_BEV: f32 = 0.0095f;
const u_IMPACT_XY: vec2f = vec2f((-0.10f), 0.05f);
const u_PANE_TILT: f32 = 0.60f;
const u_PANE_YAW: f32 = (-0.15f);
struct st__Out {
  @location(0) u_fragColor: vec4f,
}
fn st__rt_f32(x: f32) -> f32 { return x; }
fn st__smoothstep_f32(a: f32, b: f32, x: f32) -> f32 { let up = select(x >= a, x <= a, (bitcast<u32>(b) & ~bitcast<u32>(a) & u32(0x80000000u)) != u32(0u)); let t = select(clamp((x - a) / (b - a), f32(0.0f), f32(1.0f)), select(f32(0.0f), f32(1.0f), up), a == b); return t * t * (3.0f - 2.0f * t); }
fn u_sq(st__a0: f32) -> f32 {
var u_x: f32 = st__a0;
return (u_x * u_x);
}
fn u_sat(st__a0: f32) -> f32 {
var u_x: f32 = st__a0;
return min(max(u_x, 0.0f), 1.0f);
}
fn u_safeNorm(st__a0: vec3f) -> vec3f {
var u_v: vec3f = st__a0;
var u_l2: f32 = dot(u_v, u_v);
return select(vec3f(0.0f, 1.0f, 0.0f), (u_v * inverseSqrt(u_l2)), (u_l2 > 1e-12f));
}
fn u_safePow(st__a0: f32, st__a1: f32) -> f32 {
var u_x: f32 = st__a0;
var u_e: f32 = st__a1;
return pow(max(u_x, 1e-6f), u_e);
}
fn u_safeAtan(st__a0: f32, st__a1: f32) -> f32 {
var u_y: f32 = st__a0;
var u_x: f32 = st__a1;
return select(0.0f, atan2(u_y, u_x), ((abs(u_x) + abs(u_y)) > 1e-6f));
}
fn u_rot2(st__a0: f32) -> mat2x2f {
var u_a: f32 = st__a0;
var u_c: f32 = cos(u_a);
var u_s: f32 = sin(u_a);
return mat2x2f(u_c, u_s, (-u_s), u_c);
}
fn u_hash11(st__a0: f32) -> f32 {
var u_p: f32 = st__a0;
u_p = fract((u_p * 0.1031f));
u_p = (u_p * (u_p + 33.33f));
u_p = (u_p * (u_p + u_p));
return fract(u_p);
}
fn u_hash21(st__a0: vec2f) -> f32 {
var u_p: vec2f = st__a0;
var u_q: vec3f = fract(((u_p).xyx * vec3f(0.1031f, 0.1030f, 0.0973f)));
u_q = (u_q + dot(u_q, ((u_q).yzx + 33.33f)));
return fract((((u_q).x + (u_q).y) * (u_q).z));
}
fn u_hash22(st__a0: vec2f) -> vec2f {
var u_p: vec2f = st__a0;
var u_q: vec3f = fract(((u_p).xyx * vec3f(0.1031f, 0.1030f, 0.0973f)));
u_q = (u_q + dot(u_q, ((u_q).yzx + 33.33f)));
return fract((((u_q).xx + (u_q).yz) * (u_q).zy));
}
fn u_vnoise2(st__a0: vec2f) -> f32 {
var u_p: vec2f = st__a0;
var u_i: vec2f = floor(u_p);
var u_f: vec2f = (u_p - u_i);
u_f = ((u_f * u_f) * (3.0f - (2.0f * u_f)));
var u_a: f32 = u_hash21(u_i);
var u_b: f32 = u_hash21((u_i + vec2f(1.0f, 0.0f)));
var u_c: f32 = u_hash21((u_i + vec2f(0.0f, 1.0f)));
var u_d: f32 = u_hash21((u_i + vec2f(1.0f, 1.0f)));
return mix(mix(u_a, u_b, (u_f).x), mix(u_c, u_d, (u_f).x), (u_f).y);
}
fn u_sdRoundBox2(st__a0: vec2f, st__a1: vec2f, st__a2: f32) -> f32 {
var u_p: vec2f = st__a0;
var u_b: vec2f = st__a1;
var u_r: f32 = st__a2;
var u_q: vec2f = ((abs(u_p) - u_b) + u_r);
return ((length(max(u_q, vec2f(0.0f))) + min(max((u_q).x, (u_q).y), 0.0f)) - u_r);
}
fn u_sdBox3(st__a0: vec3f, st__a1: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_b: vec3f = st__a1;
var u_q: vec3f = (abs(u_p) - u_b);
return (length(max(u_q, vec3f(0.0f))) + min(max((u_q).x, max((u_q).y, (u_q).z)), 0.0f));
}
fn u_paneOrigin() -> vec3f {
var u_cy: f32 = ((((u_PANE_HALF).y * st__rt_f32(sin(u_PANE_TILT))) + (u_PANE_HZ * st__rt_f32(cos(u_PANE_TILT)))) + 0.002f);
return vec3f(0.0f, u_cy, 0.04f);
}
fn u_worldToPane(st__a0: vec3f) -> vec3f {
var u_p: vec3f = st__a0;
var u_d: vec3f = (u_p - u_paneOrigin());
let st__t0: vec2f = (u_rot2((-u_PANE_YAW)) * (u_d).xz);
u_d.x = st__t0.x;
u_d.z = st__t0.y;
var u_ct: f32 = cos(u_PANE_TILT);
var u_st: f32 = sin(u_PANE_TILT);
return vec3f((u_d).x, (((u_d).y * u_st) - ((u_d).z * u_ct)), (((u_d).y * u_ct) + ((u_d).z * u_st)));
}
fn u_dirWorldToPane(st__a0: vec3f) -> vec3f {
var u_d: vec3f = st__a0;
let st__t1: vec2f = (u_rot2((-u_PANE_YAW)) * (u_d).xz);
u_d.x = st__t1.x;
u_d.z = st__t1.y;
var u_ct: f32 = cos(u_PANE_TILT);
var u_st: f32 = sin(u_PANE_TILT);
return vec3f((u_d).x, (((u_d).y * u_st) - ((u_d).z * u_ct)), (((u_d).y * u_ct) + ((u_d).z * u_st)));
}
fn u_dirPaneToWorld(st__a0: vec3f) -> vec3f {
var u_v: vec3f = st__a0;
var u_ct: f32 = cos(u_PANE_TILT);
var u_st: f32 = sin(u_PANE_TILT);
var u_w: vec3f = vec3f((u_v).x, (((u_v).y * u_st) + ((u_v).z * u_ct)), (((-(u_v).y) * u_ct) + ((u_v).z * u_st)));
let st__t2: vec2f = (u_rot2(u_PANE_YAW) * (u_w).xz);
u_w.x = st__t2.x;
u_w.z = st__t2.y;
return u_w;
}
fn u_fractureSeverity() -> f32 {
return u_sat(u_uOpen);
}
fn u_fractureMaxRadius(st__a0: f32) -> f32 {
var u_sev: f32 = st__a0;
return mix(0.45f, 0.96f, u_sev);
}
fn u_voronoiEdge2(st__a0: vec2f) -> f32 {
var u_x: vec2f = st__a0;
var u_n: vec2f = floor(u_x);
var u_f: vec2f = (u_x - u_n);
var u_mr: vec2f = vec2f(0.0f);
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
var u_r: vec2f = ((u_g + u_o) - u_f);
var u_d: f32 = dot(u_r, u_r);
if ((u_d < u_md)) {
{
u_md = u_d;
u_mr = u_r;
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
var u_g: vec2f = vec2f(f32(u_i), f32(u_j));
var u_o: vec2f = u_hash22((u_n + u_g));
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
return u_me;
}
fn u_evalCrackField(st__a0: vec3f) -> vec4f {
var u_q: vec3f = st__a0;
var u_sev: f32 = u_fractureSeverity();
var u_maxR: f32 = u_fractureMaxRadius(u_sev);
var u_isBackPly: bool = ((u_q).z < (-u_PVB_HZ));
var u_inPVB: bool = (abs((u_q).z) <= u_PVB_HZ);
if (u_inPVB) {
{
return vec4f(1.0f, 0.0f, 0.0f, 0.0f);
}
}
var u_plyZ: f32 = select((u_PANE_HZ - (u_q).z), ((-u_PVB_HZ) - (u_q).z), u_isBackPly);
var u_dp: vec2f = ((u_q).xy - u_IMPACT_XY);
var u_r0: f32 = length(u_dp);
var u_ang0: f32 = u_safeAtan((u_dp).y, (u_dp).x);
var u_wander: f32 = ((0.085f * sin(((u_r0 * 11.0f) + (u_ang0 * 3.0f)))) + (0.045f * cos(((u_r0 * 21.0f) - (u_ang0 * 5.0f)))));
var u_angW: f32 = (u_ang0 + (u_wander * st__smoothstep_f32(0.03f, 0.25f, u_r0)));
var u_nRad1: f32 = select(15.0f, 9.0f, u_isBackPly);
var u_s1: f32 = (((u_angW + u_PI) / u_TAU) * u_nRad1);
var u_id1: f32 = floor(u_s1);
var u_jitter1: f32 = ((u_hash11(((u_id1 * 17.3f) + select(3.0f, 41.0f, u_isBackPly))) - 0.5f) * 0.42f);
var u_tilt1: f32 = ((u_hash11(((u_id1 * 29.1f) + 7.4f)) - 0.5f) * 0.34f);
var u_f1: f32 = (fract(((u_s1 + 0.5f) + u_jitter1)) - 0.5f);
var u_dRad1: f32 = abs((((u_f1 * (u_TAU / u_nRad1)) * max(u_r0, 0.015f)) + (u_plyZ * u_tilt1)));
var u_reach1: f32 = (u_maxR * (0.72f + (0.36f * u_hash11(((u_id1 * 13.7f) + 1.9f)))));
if (u_isBackPly) {
u_reach1 = (u_reach1 * 0.68f);
}
var u_rad1Mask: f32 = st__smoothstep_f32((u_reach1 + 0.03f), (u_reach1 - 0.04f), u_r0);
u_dRad1 = mix(1.0f, u_dRad1, u_rad1Mask);
var u_dRad2: f32 = 1.0f;
var u_tilt2: f32 = 0.0f;
if ((!u_isBackPly)) {
{
var u_nRad2: f32 = 30.0f;
var u_s2: f32 = ((((u_angW + u_PI) + 0.13f) / u_TAU) * u_nRad2);
var u_id2: f32 = floor(u_s2);
var u_jitter2: f32 = ((u_hash11(((u_id2 * 23.7f) + 19.1f)) - 0.5f) * 0.38f);
u_tilt2 = ((u_hash11(((u_id2 * 37.3f) + 5.2f)) - 0.5f) * 0.40f);
var u_f2: f32 = (fract(((u_s2 + 0.5f) + u_jitter2)) - 0.5f);
var u_raw2: f32 = abs((((u_f2 * (u_TAU / u_nRad2)) * max(u_r0, 0.02f)) + (u_plyZ * u_tilt2)));
var u_reach2: f32 = ((u_maxR * (0.55f + (0.40f * u_hash11(((u_id2 * 11.3f) + 9.7f))))) * mix(0.82f, 1.05f, u_sev));
var u_m2: f32 = (st__smoothstep_f32(0.065f, 0.11f, u_r0) * st__smoothstep_f32((u_reach2 + 0.02f), (u_reach2 - 0.03f), u_r0));
u_dRad2 = mix(1.0f, u_raw2, u_m2);
}
}
var u_dRad: f32 = min(u_dRad1, u_dRad2);
var u_tiltSel: f32 = select(u_tilt2, u_tilt1, (u_dRad1 < u_dRad2));
var u_wedgeID: f32 = floor((((u_angW + u_PI) / u_TAU) * u_nRad1));
var u_wedgePhase: f32 = (u_hash11(((u_wedgeID * 31.7f) + select(11.0f, 73.0f, u_isBackPly))) * 0.78f);
var u_ringFreq: f32 = select(mix(3.4f, 4.7f, u_sev), 2.4f, u_isBackPly);
var u_logR: f32 = ((log((max(u_r0, 0.012f) + 0.042f)) * u_ringFreq) + u_wedgePhase);
var u_ringID: f32 = floor(u_logR);
var u_ringF: f32 = (fract(u_logR) - 0.5f);
var u_drPerLog: f32 = ((u_r0 + 0.042f) / u_ringFreq);
var u_ringTilt: f32 = ((u_hash11(((u_ringID * 19.3f) + (u_wedgeID * 7.1f))) - 0.5f) * 0.44f);
var u_dRing: f32 = abs(((u_ringF * u_drPerLog) + (u_plyZ * u_ringTilt)));
var u_ringReach: f32 = (u_maxR * select(mix(0.80f, 0.96f, u_sev), 0.54f, u_isBackPly));
var u_ringExist: f32 = step(0.18f, u_hash11(((u_ringID * 13.1f) + (u_wedgeID * 23.9f))));
var u_ringMask: f32 = ((st__smoothstep_f32(0.032f, 0.058f, u_r0) * st__smoothstep_f32((u_ringReach + 0.02f), (u_ringReach - 0.04f), u_r0)) * u_ringExist);
u_dRing = mix(1.0f, u_dRing, u_ringMask);
var u_dVor: f32 = 1.0f;
var u_coreR: f32 = mix(0.095f, 0.145f, u_sev);
if (((!u_isBackPly) & (u_r0 < (u_coreR + 0.03f)))) {
{
var u_vorScale: f32 = 24.0f;
var u_vPos: vec2f = ((u_dp + vec2f((u_plyZ * 0.18f), ((-u_plyZ) * 0.14f))) * u_vorScale);
var u_ve: f32 = (u_voronoiEdge2(u_vPos) / u_vorScale);
var u_coreMask: f32 = st__smoothstep_f32((u_coreR + 0.015f), (u_coreR * 0.55f), u_r0);
u_dVor = mix(1.0f, u_ve, u_coreMask);
}
}
var u_dMin: f32 = min(min(u_dRad, u_dRing), u_dVor);
var u_isRadial: f32 = select(0.0f, 1.0f, ((u_dRad <= u_dRing) & (u_dRad <= u_dVor)));
var u_shardID: f32 = u_hash21(vec2f(u_wedgeID, u_ringID));
var u_chosenTilt: f32 = select(u_ringTilt, u_tiltSel, (u_dRad < u_dRing));
return vec4f(u_dMin, u_shardID, u_chosenTilt, u_isRadial);
}
fn u_sdGlassPane(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_q: vec3f = u_worldToPane(u_p);
var u_dXY: f32 = u_sdRoundBox2((u_q).xy, u_PANE_HALF, 0.024f);
var u_dZ: f32 = (abs((u_q).z) - u_PANE_HZ);
var u_dBev: f32 = (((u_dXY + u_dZ) + u_PANE_BEV) * 0.70710678f);
var u_dSlab: f32 = max(max(u_dXY, u_dZ), u_dBev);
if ((u_dXY > (-0.025f))) {
{
var u_pvbGroove: f32 = (exp(((-u_sq(((u_q).z / u_PVB_HZ))) * 2.2f)) * st__smoothstep_f32((-0.012f), 0.002f, u_dXY));
u_dSlab = (u_dSlab + (0.0014f * u_pvbGroove));
}
}
if ((((u_q).z > 0.0f) & (u_dXY < 0.02f))) {
{
var u_dp: vec2f = ((u_q).xy - u_IMPACT_XY);
var u_r: f32 = length(u_dp);
var u_sev: f32 = u_fractureSeverity();
var u_craterR: f32 = mix(0.048f, 0.068f, u_sev);
if ((u_r < (u_craterR * 2.5f))) {
{
var u_cone: f32 = exp(((-u_sq((u_r / u_craterR))) * 2.4f));
var u_chip: f32 = ((0.0016f * sin(((u_safeAtan((u_dp).y, (u_dp).x) * 11.0f) + (u_r * 95.0f)))) * st__smoothstep_f32((u_craterR * 1.6f), 0.0f, u_r));
var u_craterDepth: f32 = ((mix(0.0085f, 0.0135f, u_sev) * u_cone) + u_chip);
u_dSlab = (u_dSlab + (u_craterDepth * st__smoothstep_f32(0.01f, (u_PANE_HZ - 0.005f), (u_q).z)));
}
}
if (((u_r < (u_fractureMaxRadius(u_sev) + 0.04f)) & ((u_q).z > (u_PANE_HZ - 0.018f)))) {
{
var u_cf: vec4f = u_evalCrackField(vec3f((u_q).xy, (u_PANE_HZ - 0.002f)));
var u_groove: f32 = ((1.0f - st__smoothstep_f32(0.0f, 0.0026f, (u_cf).x)) * 0.0013f);
var u_shardLift: f32 = ((((u_cf).y - 0.5f) * 0.0010f) * st__smoothstep_f32(u_fractureMaxRadius(u_sev), 0.05f, u_r));
u_dSlab = (u_dSlab + ((u_groove + u_shardLift) * st__smoothstep_f32((u_PANE_HZ - 0.016f), u_PANE_HZ, (u_q).z)));
}
}
}
}
return u_dSlab;
}
fn u_sdEaselCleats(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_pc: vec3f = u_p;
let st__t3: vec2f = (u_pc.xz - vec2f(0.0f, 0.04f));
u_pc.x = st__t3.x;
u_pc.z = st__t3.y;
let st__t4: vec2f = (u_rot2((-u_PANE_YAW)) * (u_pc).xz);
u_pc.x = st__t4.x;
u_pc.z = st__t4.y;
var u_q: vec3f = u_pc;
u_q.x = (abs((u_q).x) - 0.38f);
var u_dFoot: f32 = (u_sdBox3((u_q - vec3f(0.0f, 0.085f, (-0.22f))), vec3f(0.042f, 0.085f, 0.075f)) - 0.006f);
var u_dLip: f32 = (u_sdBox3((u_q - vec3f(0.0f, 0.016f, 0.43f)), vec3f(0.045f, 0.016f, 0.022f)) - 0.004f);
return min(u_dFoot, u_dLip);
}
fn u_map(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
return min(u_sdGlassPane(u_p), u_sdEaselCleats(u_p));
}
fn u_traceScene(st__a0: vec3f, st__a1: vec3f, st__a2: f32) -> f32 {
var u_ro: vec3f = st__a0;
var u_rd: vec3f = st__a1;
var u_maxT: f32 = st__a2;
var u_t: f32 = 0.002f;
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 165i))) { break; }
{
{
var u_d: f32 = u_map((u_ro + (u_rd * u_t)));
if ((u_d < 0.00035f)) {
return u_t;
}
u_t = (u_t + max(0.00030f, (u_d * 0.72f)));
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
fn u_calcNormalGlass(st__a0: vec3f, st__a1: f32) -> vec3f {
var u_p: vec3f = st__a0;
var u_eps: f32 = st__a1;
var u_e: vec2f = vec2f(u_eps, (-u_eps));
return u_safeNorm((((((u_e).xyy * u_sdGlassPane((u_p + (u_e).xyy))) + ((u_e).yyx * u_sdGlassPane((u_p + (u_e).yyx)))) + ((u_e).yxy * u_sdGlassPane((u_p + (u_e).yxy)))) + ((u_e).xxx * u_sdGlassPane((u_p + (u_e).xxx)))));
}
fn u_calcNormalCleat(st__a0: vec3f, st__a1: f32) -> vec3f {
var u_p: vec3f = st__a0;
var u_eps: f32 = st__a1;
var u_e: vec2f = vec2f(u_eps, (-u_eps));
return u_safeNorm((((((u_e).xyy * u_sdEaselCleats((u_p + (u_e).xyy))) + ((u_e).yyx * u_sdEaselCleats((u_p + (u_e).yyx)))) + ((u_e).yxy * u_sdEaselCleats((u_p + (u_e).yxy)))) + ((u_e).xxx * u_sdEaselCleats((u_p + (u_e).xxx)))));
}
fn u_getLights(st__a0: vec3f, u_keyDir: ptr<function, vec3f>, u_keyCol: ptr<function, vec3f>, u_fillDir: ptr<function, vec3f>, u_fillCol: ptr<function, vec3f>, u_rimDir: ptr<function, vec3f>, u_rimCol: ptr<function, vec3f>) {
var u_p: vec3f = st__a0;
if ((u_uLightMode == 1i)) {
{
(*u_keyDir) = u_safeNorm((vec3f((-1.8f), 3.2f, 2.2f) - (u_p * 0.20f)));
(*u_keyCol) = vec3f(1.02f);
(*u_fillDir) = u_safeNorm((vec3f(2.6f, 1.9f, 0.9f) - (u_p * 0.18f)));
(*u_fillCol) = vec3f(0.34f);
(*u_rimDir) = u_safeNorm((vec3f(0.5f, 1.9f, (-2.8f)) - (u_p * 0.18f)));
(*u_rimCol) = vec3f(0.42f);
}
} else {
if ((u_uLightMode == 2i)) {
{
(*u_keyDir) = u_safeNorm((vec3f((-3.6f), 0.85f, 1.15f) - (u_p * 0.18f)));
(*u_keyCol) = vec3f(1.38f, 1.30f, 1.18f);
(*u_fillDir) = u_safeNorm((vec3f(2.4f, 1.5f, 1.4f) - (u_p * 0.18f)));
(*u_fillCol) = vec3f(0.18f, 0.23f, 0.30f);
(*u_rimDir) = u_safeNorm((vec3f(1.4f, 1.2f, (-2.5f)) - (u_p * 0.18f)));
(*u_rimCol) = vec3f(0.38f, 0.42f, 0.48f);
}
} else {
if ((u_uLightMode == 3i)) {
{
(*u_keyDir) = u_safeNorm((vec3f(0.2f, 1.35f, (-3.2f)) - (u_p * 0.18f)));
(*u_keyCol) = vec3f(1.42f, 1.32f, 1.18f);
(*u_fillDir) = u_safeNorm((vec3f((-2.1f), 2.2f, 2.0f) - (u_p * 0.18f)));
(*u_fillCol) = vec3f(0.20f, 0.25f, 0.32f);
(*u_rimDir) = u_safeNorm((vec3f(2.5f, 1.2f, (-1.6f)) - (u_p * 0.18f)));
(*u_rimCol) = vec3f(0.75f, 0.72f, 0.66f);
}
} else {
{
(*u_keyDir) = u_safeNorm((vec3f((-1.7f), 3.1f, 2.1f) - (u_p * 0.20f)));
(*u_keyCol) = vec3f(1.16f, 1.12f, 1.04f);
(*u_fillDir) = u_safeNorm((vec3f(2.8f, 1.8f, 0.7f) - (u_p * 0.18f)));
(*u_fillCol) = vec3f(0.28f, 0.35f, 0.46f);
(*u_rimDir) = u_safeNorm((vec3f(0.4f, 2.0f, (-2.9f)) - (u_p * 0.18f)));
(*u_rimCol) = vec3f(0.52f, 0.55f, 0.60f);
}
}
}
}
}
fn u_studioSky(st__a0: vec3f, st__a1: vec3f, st__a2: f32) -> vec3f {
var u_d: vec3f = st__a0;
var u_p: vec3f = st__a1;
var u_rough: f32 = st__a2;
var u_c: vec3f = mix(vec3f(0.018f, 0.022f, 0.028f), vec3f(0.11f, 0.13f, 0.16f), vec3f(st__smoothstep_f32((-0.20f), 0.85f, (u_d).y)));
var u_a: vec3f = u_safeNorm((u_d + vec3f((0.05f * (u_p).x), (0.02f * (u_p).y), (0.06f * (u_p).z))));
var u_uv: vec2f = ((u_a).xz / max(0.14f, (u_a).y));
var u_blur: f32 = (0.040f + (u_rough * 0.72f));
var u_keyPanel: f32 = (1.0f - st__smoothstep_f32((-u_blur), u_blur, max((abs(((u_uv).x + 0.92f)) - 0.52f), (abs(((u_uv).y - 0.42f)) - 0.62f))));
var u_fillStrip: f32 = (1.0f - st__smoothstep_f32((-u_blur), u_blur, max((abs(((u_uv).x - 1.38f)) - 0.18f), (abs(((u_uv).y + 0.10f)) - 1.30f))));
var u_negFlag: f32 = (1.0f - st__smoothstep_f32((-u_blur), u_blur, max((abs(((u_uv).y + 0.55f)) - 0.85f), (abs(((u_uv).x - 0.05f)) - 1.35f))));
var u_above: f32 = st__smoothstep_f32(0.03f, 0.22f, (u_a).y);
var u_az: f32 = u_safeAtan((u_a).z, (u_a).x);
var u_sideStrip: f32 = ((exp((-u_sq(((u_az + 1.05f) / (0.10f + (u_rough * 0.45f)))))) * st__smoothstep_f32((-0.35f), 0.05f, (u_a).y)) * (1.0f - st__smoothstep_f32(0.45f, 0.82f, (u_a).y)));
var u_rimStrip: f32 = ((exp((-u_sq(((u_az - 2.35f) / (0.15f + (u_rough * 0.48f)))))) * st__smoothstep_f32((-0.25f), 0.08f, (u_a).y)) * (1.0f - st__smoothstep_f32(0.50f, 0.84f, (u_a).y)));
var u_keyCol: vec3f = select(vec3f(1.65f, 1.60f, 1.50f), vec3f(1.55f), (u_uLightMode == 1i));
var u_fillCol: vec3f = select(vec3f(1.12f, 1.32f, 1.60f), vec3f(1.10f), (u_uLightMode == 1i));
var u_sideCol: vec3f = select(vec3f(1.38f, 1.42f, 1.48f), vec3f(1.25f), (u_uLightMode == 1i));
var u_rimCol: vec3f = select(vec3f(1.08f, 1.00f, 0.88f), vec3f(0.95f), (u_uLightMode == 1i));
u_c = (u_c + ((u_sideCol * u_sideStrip) + (u_rimCol * u_rimStrip)));
u_c = ((u_c * (1.0f - ((0.88f * u_negFlag) * u_above))) + (u_above * ((u_keyCol * u_keyPanel) + (u_fillCol * u_fillStrip))));
if ((u_uLightMode == 3i)) {
{
var u_backBox: f32 = (exp((-u_sq(((u_az + 1.57f) / (0.34f + (u_rough * 0.42f)))))) * st__smoothstep_f32((-0.18f), 0.32f, (u_a).y));
u_c = ((u_c * 0.38f) + (vec3f(2.25f, 2.15f, 1.98f) * u_backBox));
}
}
return u_c;
}
fn u_ggxSpec(st__a0: vec3f, st__a1: vec3f, st__a2: vec3f, st__a3: f32) -> f32 {
var u_n: vec3f = st__a0;
var u_v: vec3f = st__a1;
var u_l: vec3f = st__a2;
var u_rough: f32 = st__a3;
var u_h: vec3f = u_safeNorm((u_v + u_l));
var u_ndl: f32 = max(dot(u_n, u_l), 0.0f);
var u_ndv: f32 = max(dot(u_n, u_v), 0.015f);
var u_ndh: f32 = max(dot(u_n, u_h), 0.0f);
var u_a2: f32 = max(0.0025f, u_safePow(u_rough, 4.0f));
var u_denom: f32 = (u_PI * u_sq((((u_ndh * u_ndh) * (u_a2 - 1.0f)) + 1.0f)));
return min(4.5f, ((u_a2 * u_ndl) / max((((u_denom * 4.0f) * (u_ndl + 0.12f)) * (u_ndv + 0.12f)), 1e-5f)));
}
fn u_benchBaseColor(st__a0: vec3f) -> vec3f {
var u_p: vec3f = st__a0;
var u_g1: f32 = u_vnoise2(((u_p).xz * 75.0f));
var u_g2: f32 = u_vnoise2((((u_p).xz * 195.0f) + vec2f(4.2f, 1.7f)));
var u_grain: f32 = ((0.55f * u_g1) + (0.45f * u_g2));
var u_base: vec3f = select(vec3f(0.125f, 0.132f, 0.142f), vec3f(0.18f), (u_uLightMode == 1i));
return (u_base * (0.94f + (0.10f * u_grain)));
}
fn u_shadeCleat(st__a0: vec3f, st__a1: vec3f, st__a2: vec3f) -> vec3f {
var u_p: vec3f = st__a0;
var u_n: vec3f = st__a1;
var u_rd: vec3f = st__a2;
var u_keyDir: vec3f;
var u_keyCol: vec3f;
var u_fillDir: vec3f;
var u_fillCol: vec3f;
var u_rimDir: vec3f;
var u_rimCol: vec3f;
var st__t5: vec3f = u_keyDir;
var st__t6: vec3f = u_keyCol;
var st__t7: vec3f = u_fillDir;
var st__t8: vec3f = u_fillCol;
var st__t9: vec3f = u_rimDir;
var st__t10: vec3f = u_rimCol;
u_getLights(u_p, &st__t5, &st__t6, &st__t7, &st__t8, &st__t9, &st__t10);
u_keyDir = st__t5;
u_keyCol = st__t6;
u_fillDir = st__t7;
u_fillCol = st__t8;
u_rimDir = st__t9;
u_rimCol = st__t10;
var u_v: vec3f = (-u_rd);
var u_base: vec3f = select(vec3f(0.036f, 0.040f, 0.046f), vec3f(0.06f), (u_uLightMode == 1i));
var u_ndl: f32 = max(dot(u_n, u_keyDir), 0.0f);
var u_ndf: f32 = max(dot(u_n, u_fillDir), 0.0f);
var u_ndv: f32 = u_sat(dot(u_n, u_v));
var u_F: f32 = (0.04f + (0.96f * u_safePow((1.0f - u_ndv), 5.0f)));
var u_diff: vec3f = (u_base * ((0.24f + (u_keyCol * u_ndl)) + ((0.45f * u_fillCol) * u_ndf)));
var u_spec: vec3f = (u_F * ((u_studioSky(reflect(u_rd, u_n), u_p, 0.36f) * 0.42f) + (u_keyCol * u_ggxSpec(u_n, u_v, u_keyDir, 0.32f))));
return max(vec3f(0.0f), (u_diff + u_spec));
}
fn u_benchGlassTransmission(st__a0: vec3f, st__a1: vec3f) -> vec3f {
var u_fp: vec3f = st__a0;
var u_lightDir: vec3f = st__a1;
var u_q0: vec3f = u_worldToPane(u_fp);
var u_qd: vec3f = u_dirWorldToPane(u_lightDir);
if ((abs((u_qd).z) < 1e-4f)) {
return vec3f(1.0f);
}
var u_tMid: f32 = ((-(u_q0).z) / (u_qd).z);
if ((u_tMid < 0.0f)) {
return vec3f(1.0f);
}
var u_qHit: vec3f = (u_q0 + (u_qd * u_tMid));
var u_dXY: f32 = u_sdRoundBox2((u_qHit).xy, u_PANE_HALF, 0.024f);
var u_pen: f32 = (0.025f + (0.055f * u_tMid));
var u_inPane: f32 = (1.0f - st__smoothstep_f32((-u_pen), u_pen, u_dXY));
if ((u_inPane <= 0.001f)) {
return vec3f(1.0f);
}
var u_edgeCaustic: f32 = (exp((-u_sq(((u_dXY + 0.008f) / (0.014f + (0.018f * u_tMid)))))) * 0.85f);
var u_cf: vec4f = u_evalCrackField(vec3f((u_qHit).xy, (u_PANE_HZ * 0.5f)));
var u_crackLine: f32 = (1.0f - st__smoothstep_f32(0.001f, (0.010f + (0.008f * u_tMid)), (u_cf).x));
var u_rImp: f32 = length(((u_qHit).xy - u_IMPACT_XY));
var u_craterShadow: f32 = exp((-u_sq((u_rImp / mix(0.055f, 0.085f, u_fractureSeverity())))));
var u_glassTint: vec3f = select(vec3f(0.70f, 0.90f, 0.80f), vec3f(0.82f), (u_uLightMode == 1i));
var u_trans: vec3f = (u_glassTint * ((1.0f - (0.55f * u_craterShadow)) - (0.38f * u_crackLine)));
var u_sideCaustic: f32 = ((st__smoothstep_f32(0.016f, 0.004f, (u_cf).x) * (1.0f - u_crackLine)) * 0.36f);
u_trans = (u_trans + (select(vec3f(0.72f, 1.08f, 0.88f), vec3f(1.0f), (u_uLightMode == 1i)) * (u_edgeCaustic + u_sideCaustic)));
return mix(vec3f(1.0f), min(max(u_trans, vec3f(0.12f)), vec3f(1.55f)), vec3f(u_inPane));
}
fn u_shadeBench(st__a0: vec3f, st__a1: vec3f, st__a2: f32) -> vec3f {
var u_fp: vec3f = st__a0;
var u_rd: vec3f = st__a1;
var u_floorT: f32 = st__a2;
var u_keyDir: vec3f;
var u_keyCol: vec3f;
var u_fillDir: vec3f;
var u_fillCol: vec3f;
var u_rimDir: vec3f;
var u_rimCol: vec3f;
var st__t11: vec3f = u_keyDir;
var st__t12: vec3f = u_keyCol;
var st__t13: vec3f = u_fillDir;
var st__t14: vec3f = u_fillCol;
var st__t15: vec3f = u_rimDir;
var st__t16: vec3f = u_rimCol;
u_getLights(u_fp, &st__t11, &st__t12, &st__t13, &st__t14, &st__t15, &st__t16);
u_keyDir = st__t11;
u_keyCol = st__t12;
u_fillDir = st__t13;
u_fillCol = st__t14;
u_rimDir = st__t15;
u_rimCol = st__t16;
var u_glassTrans: vec3f = u_benchGlassTransmission(u_fp, u_keyDir);
var u_dPane: f32 = u_sdGlassPane((u_fp + vec3f(0.0f, 0.012f, 0.0f)));
var u_dCleat: f32 = u_sdEaselCleats((u_fp + vec3f(0.0f, 0.012f, 0.0f)));
var u_contactAO: f32 = st__smoothstep_f32((-0.01f), 0.18f, min(u_dPane, u_dCleat));
u_contactAO = mix(0.24f, 1.0f, u_contactAO);
var u_cleatSh: f32 = 1.0f;
var u_tC: f32 = 0.01f;
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 18i))) { break; }
{
{
var u_dc: f32 = u_sdEaselCleats(((u_fp + vec3f(0.0f, 0.004f, 0.0f)) + (u_keyDir * u_tC)));
if ((u_dc < 0.001f)) {
{
u_cleatSh = 0.12f;
break;
}
}
u_cleatSh = min(u_cleatSh, min(max(((8.0f * u_dc) / u_tC), 0.12f), 1.0f));
u_tC = (u_tC + min(max((u_dc * 0.85f), 0.015f), 0.18f));
if ((u_tC > 1.5f)) {
break;
}
}
}
continuing {
u_i = (u_i + 1i);
}
}
}
var u_vig: f32 = (0.42f + (0.64f * exp(((-0.16f) * dot(((u_fp).xz - vec2f((-0.04f), 0.06f)), ((u_fp).xz - vec2f((-0.04f), 0.06f)))))));
var u_bCol: vec3f = u_benchBaseColor(u_fp);
var u_lit: vec3f = ((u_bCol * u_vig) * (((0.22f * u_contactAO) + (((((0.84f * max((u_keyDir).y, 0.0f)) * u_keyCol) * u_glassTrans) * u_cleatSh) * (0.45f + (0.55f * u_contactAO)))) + (((0.24f * max((u_fillDir).y, 0.0f)) * u_fillCol) * u_contactAO)));
var u_ndv: f32 = u_sat((-(u_rd).y));
var u_F: f32 = (0.02f + (0.14f * u_safePow((1.0f - u_ndv), 4.0f)));
u_lit = (u_lit + (((((u_F * u_studioSky(reflect(u_rd, vec3f(0.0f, 1.0f, 0.0f)), u_fp, 0.65f)) * 0.16f) * u_cleatSh) * u_contactAO) * u_vig));
var u_fog: f32 = st__smoothstep_f32(3.8f, 13.5f, u_floorT);
var u_bgCol: vec3f = select(vec3f(0.055f, 0.062f, 0.072f), vec3f(0.09f), (u_uLightMode == 1i));
return mix(max(vec3f(0.0f), u_lit), u_bgCol, vec3f(u_fog));
}
fn u_evalBackground(st__a0: vec3f, st__a1: vec3f) -> vec3f {
var u_ro: vec3f = st__a0;
var u_rd: vec3f = st__a1;
var u_floorT: f32 = select(u_FAR, min(u_FAR, ((-(u_ro).y) / (u_rd).y)), ((u_rd).y < (-0.001f)));
var u_tC: f32 = 0.005f;
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 36i))) { break; }
{
{
var u_d: f32 = u_sdEaselCleats((u_ro + (u_rd * u_tC)));
if ((u_d < 0.0008f)) {
{
var u_pc: vec3f = (u_ro + (u_rd * u_tC));
return u_shadeCleat(u_pc, u_calcNormalCleat(u_pc, 0.0012f), u_rd);
}
}
u_tC = (u_tC + max(0.002f, (u_d * 0.85f)));
if ((u_tC > min(u_floorT, 2.5f))) {
break;
}
}
}
continuing {
u_i = (u_i + 1i);
}
}
}
if ((u_floorT < u_FAR)) {
{
return u_shadeBench((u_ro + (u_rd * u_floorT)), u_rd, u_floorT);
}
}
return (u_studioSky(u_rd, u_ro, 0.25f) * 0.30f);
}
fn u_calcCrackNormalLocal(st__a0: vec3f) -> vec3f {
var u_q: vec3f = st__a0;
const u_e: vec2f = vec2f(0.0008f, 0.0f);
var u_gx: f32 = ((u_evalCrackField((u_q + (u_e).xyy))).x - (u_evalCrackField((u_q - (u_e).xyy))).x);
var u_gy: f32 = ((u_evalCrackField((u_q + (u_e).yxy))).x - (u_evalCrackField((u_q - (u_e).yxy))).x);
var u_gz: f32 = ((u_evalCrackField((u_q + (u_e).yyx))).x - (u_evalCrackField((u_q - (u_e).yyx))).x);
return u_safeNorm(vec3f(u_gx, u_gy, u_gz));
}
fn u_crackGapIridescence(st__a0: f32, st__a1: f32) -> vec3f {
var u_gapNm: f32 = st__a0;
var u_cosT: f32 = st__a1;
if ((u_uLightMode == 1i)) {
return vec3f(1.0f);
}
var u_opd: f32 = ((2.0f * u_gapNm) * u_cosT);
var u_ph: vec3f = ((u_TAU * u_opd) / vec3f(635.0f, 535.0f, 455.0f));
return (0.78f + (0.22f * cos(u_ph)));
}
fn u_shadeGlass(st__a0: vec3f, st__a1: vec3f, st__a2: vec3f, st__a3: f32, st__a4: f32) -> vec3f {
var u_pHit: vec3f = st__a0;
var u_nHit: vec3f = st__a1;
var u_rd: vec3f = st__a2;
var u_pxSize: f32 = st__a3;
var u_fwHint: f32 = st__a4;
var u_v: vec3f = (-u_rd);
var u_keyDir: vec3f;
var u_keyCol: vec3f;
var u_fillDir: vec3f;
var u_fillCol: vec3f;
var u_rimDir: vec3f;
var u_rimCol: vec3f;
var st__t17: vec3f = u_keyDir;
var st__t18: vec3f = u_keyCol;
var st__t19: vec3f = u_fillDir;
var st__t20: vec3f = u_fillCol;
var st__t21: vec3f = u_rimDir;
var st__t22: vec3f = u_rimCol;
u_getLights(u_pHit, &st__t17, &st__t18, &st__t19, &st__t20, &st__t21, &st__t22);
u_keyDir = st__t17;
u_keyCol = st__t18;
u_fillDir = st__t19;
u_fillCol = st__t20;
u_rimDir = st__t21;
u_rimCol = st__t22;
var u_qHit: vec3f = u_worldToPane(u_pHit);
var u_dXY: f32 = u_sdRoundBox2((u_qHit).xy, u_PANE_HALF, 0.024f);
var u_onEdge: bool = ((u_dXY > ((-u_PANE_BEV) * 1.15f)) & (abs((u_qHit).z) < (u_PANE_HZ - (u_PANE_BEV * 0.65f))));
var u_onPVBEdge: bool = (u_onEdge & (abs((u_qHit).z) < (u_PVB_HZ * 1.25f)));
var u_aaScale: f32 = min(max(u_fwHint, (u_pxSize * 0.5f)), (u_pxSize * 3.5f));
var u_microFade: f32 = (1.0f - st__smoothstep_f32(0.0010f, 0.0070f, u_aaScale));
var u_edgeRough: f32 = select(select(0.024f, 0.085f, u_onEdge), 0.28f, u_onPVBEdge);
if ((u_onEdge & (!u_onPVBEdge))) {
{
var u_grind: f32 = ((sin((((u_qHit).z * 920.0f) + (u_vnoise2(((u_qHit).xy * 60.0f)) * 3.0f))) * 0.5f) + 0.5f);
u_nHit = u_safeNorm((u_nHit + u_dirPaneToWorld(vec3f(0.0f, 0.0f, (((u_grind - 0.5f) * 0.035f) * u_microFade)))));
}
}
var u_rImp: f32 = length(((u_qHit).xy - u_IMPACT_XY));
var u_sev: f32 = u_fractureSeverity();
var u_craterCore: f32 = (exp((-u_sq((u_rImp / mix(0.036f, 0.052f, u_sev))))) * st__smoothstep_f32(0.0f, (u_PANE_HZ - 0.01f), (u_qHit).z));
var u_surfRough: f32 = mix(u_edgeRough, 0.34f, (u_craterCore * 0.85f));
var u_ndv: f32 = u_sat(dot(u_nHit, u_v));
var u_F0: f32 = select(0.043f, 0.038f, u_onPVBEdge);
var u_F: f32 = (u_F0 + ((1.0f - u_F0) * u_safePow((1.0f - u_ndv), 5.0f)));
var u_reflDir: vec3f = reflect(u_rd, u_nHit);
var u_reflEnv: vec3f = u_studioSky(u_reflDir, u_pHit, u_surfRough);
var u_surfSpec: vec3f = (((u_keyCol * u_ggxSpec(u_nHit, u_v, u_keyDir, u_surfRough)) + ((u_fillCol * u_ggxSpec(u_nHit, u_v, u_fillDir, u_surfRough)) * 0.70f)) + ((u_rimCol * u_ggxSpec(u_nHit, u_v, u_rimDir, u_surfRough)) * 0.85f));
var u_reflCol: vec3f = (u_reflEnv + u_surfSpec);
if (u_onPVBEdge) {
{
var u_pvbBase: vec3f = select(vec3f(0.56f, 0.62f, 0.59f), vec3f(0.45f), (u_uLightMode == 1i));
var u_ndl: f32 = max(dot(u_nHit, u_keyDir), 0.0f);
var u_pvbDiff: vec3f = (u_pvbBase * ((0.26f + ((0.70f * u_ndl) * u_keyCol)) + ((0.32f * max(dot(u_nHit, u_fillDir), 0.0f)) * u_fillCol)));
return max(vec3f(0.0f), mix(u_pvbDiff, u_reflCol, vec3f(min(max((u_F * 1.35f), 0.0f), 0.82f))));
}
}
const u_IOR: f32 = 1.52f;
var u_rdIn: vec3f = refract(u_rd, u_nHit, (1.0f / u_IOR));
if ((dot(u_rdIn, u_rdIn) < 1e-6f)) {
u_rdIn = u_reflDir;
}
var u_sigmaGlass: vec3f = select(vec3f(4.10f, 0.82f, 1.85f), vec3f(1.35f), (u_uLightMode == 1i));
var u_sigmaPVB: vec3f = select(vec3f(2.10f, 1.55f, 1.68f), vec3f(2.40f), (u_uLightMode == 1i));
var u_pos: vec3f = (u_pHit + (u_rdIn * 0.0018f));
var u_posPrev: vec3f = u_pos;
var u_throughput: vec3f = vec3f(1.0f);
var u_accumInternal: vec3f = vec3f(0.0f);
var u_glassDist: f32 = 0.0f;
var u_pvbDist: f32 = 0.0f;
var u_hitFrontCrack: bool = false;
var u_hitBackCrack: bool = false;
var u_exited: bool = false;
const u_INT_STEPS: i32 = 84i;
var u_stepLen: f32 = 0.0022f;
{
var u_i: i32 = 0i;
loop {
if (!((u_i < u_INT_STEPS))) { break; }
{
{
var u_dSlab: f32 = u_sdGlassPane(u_pos);
if (((u_dSlab > 0.0003f) & (u_i > 0i))) {
{
var u_a: vec3f = u_posPrev;
var u_b: vec3f = u_pos;
{
var u_k: i32 = 0i;
loop {
if (!((u_k < 4i))) { break; }
{
{
var u_mid: vec3f = (0.5f * (u_a + u_b));
if ((u_sdGlassPane(u_mid) > 0.0f)) {
u_b = u_mid;
} else {
u_a = u_mid;
}
}
}
continuing {
u_k = (u_k + 1i);
}
}
}
u_pos = (0.5f * (u_a + u_b));
u_exited = true;
break;
}
}
var u_q: vec3f = u_worldToPane(u_pos);
var u_inPVB: bool = (abs((u_q).z) <= u_PVB_HZ);
var u_isBackPly: bool = ((u_q).z < (-u_PVB_HZ));
var u_nextStep: f32 = 0.0065f;
if (u_inPVB) {
{
u_pvbDist = (u_pvbDist + u_stepLen);
var u_rP: f32 = length(((u_q).xy - u_IMPACT_XY));
var u_delam: f32 = (exp((-u_sq((u_rP / mix(0.052f, 0.084f, u_sev))))) * 0.24f);
var u_hazeCol: vec3f = select(vec3f(0.76f, 0.82f, 0.79f), vec3f(0.68f), (u_uLightMode == 1i));
u_accumInternal = (u_accumInternal + (((u_throughput * u_hazeCol) * u_delam) * (u_stepLen / (2.0f * u_PVB_HZ))));
u_throughput = (u_throughput * (1.0f - ((u_delam * (u_stepLen / (2.0f * u_PVB_HZ))) * 0.85f)));
u_nextStep = 0.0032f;
}
} else {
{
u_glassDist = (u_glassDist + u_stepLen);
var u_canHitCrack: bool = select((!u_hitFrontCrack), (!u_hitBackCrack), u_isBackPly);
if (u_canHitCrack) {
{
var u_cf: vec4f = u_evalCrackField(u_q);
var u_crackThick: f32 = mix(0.0010f, 0.0019f, exp(((-length(((u_q).xy - u_IMPACT_XY))) * 6.5f)));
if (((u_cf).x < u_crackThick)) {
{
var u_segA: vec3f = u_posPrev;
var u_segB: vec3f = (u_pos + (u_rdIn * min(u_stepLen, 0.0025f)));
{
var u_k: i32 = 0i;
loop {
if (!((u_k < 4i))) { break; }
{
{
var u_m1: vec3f = mix(u_segA, u_segB, vec3f(0.35f));
var u_m2: vec3f = mix(u_segA, u_segB, vec3f(0.65f));
var u_d1: f32 = (u_evalCrackField(u_worldToPane(u_m1))).x;
var u_d2: f32 = (u_evalCrackField(u_worldToPane(u_m2))).x;
if ((u_d1 < u_d2)) {
u_segB = u_m2;
} else {
u_segA = u_m1;
}
}
}
continuing {
u_k = (u_k + 1i);
}
}
}
var u_pCrack: vec3f = (0.5f * (u_segA + u_segB));
var u_qCrack: vec3f = u_worldToPane(u_pCrack);
if (u_isBackPly) {
u_hitBackCrack = true;
} else {
u_hitFrontCrack = true;
}
var u_nCrackLocal: vec3f = u_calcCrackNormalLocal(u_qCrack);
var u_nCrackWorld: vec3f = u_safeNorm(u_dirPaneToWorld(u_nCrackLocal));
if ((dot(u_nCrackWorld, u_rdIn) > 0.0f)) {
u_nCrackWorld = (-u_nCrackWorld);
}
var u_cosInc: f32 = min(max((-dot(u_rdIn, u_nCrackWorld)), 0.0f), 1.0f);
var u_tirFactor: f32 = st__smoothstep_f32(0.80f, 0.66f, u_cosInc);
var u_fresCrack: f32 = (0.043f + (0.957f * u_safePow((1.0f - u_cosInc), 5.0f)));
var u_crackReflW: f32 = mix(u_fresCrack, 0.96f, u_tirFactor);
var u_tirDir: vec3f = reflect(u_rdIn, u_nCrackWorld);
var u_tirEnv: vec3f = u_studioSky(u_tirDir, u_pCrack, 0.038f);
var u_crackSpec: vec3f = (((u_keyCol * u_ggxSpec(u_nCrackWorld, (-u_rdIn), u_keyDir, 0.042f)) * 1.85f) + ((u_rimCol * u_ggxSpec(u_nCrackWorld, (-u_rdIn), u_rimDir, 0.050f)) * 1.55f));
var u_irid: vec3f = u_crackGapIridescence((290.0f + (195.0f * (u_cf).y)), max(u_cosInc, 0.15f));
var u_atten: vec3f = exp((-((u_sigmaGlass * u_glassDist) + (u_sigmaPVB * u_pvbDist))));
var u_backBoost: f32 = select(1.0f, 1.40f, (u_uLightMode == 3i));
var u_silverFlash: vec3f = (((((u_tirEnv * 1.85f) + u_crackSpec) + (vec3f(0.18f) * u_tirFactor)) * u_irid) * u_backBoost);
u_accumInternal = (u_accumInternal + (((u_throughput * u_atten) * u_crackReflW) * u_silverFlash));
u_throughput = (u_throughput * (1.0f - (u_crackReflW * 0.86f)));
u_nextStep = 0.0045f;
}
} else {
{
var u_rCur: f32 = length(((u_q).xy - u_IMPACT_XY));
var u_maxS: f32 = select(0.012f, 0.0042f, (u_rCur < (u_fractureMaxRadius(u_sev) + 0.06f)));
u_nextStep = min(max(((u_cf).x * 0.58f), 0.00075f), u_maxS);
}
}
}
} else {
{
u_nextStep = 0.0075f;
}
}
}
}
u_stepLen = min(u_nextStep, max(0.0009f, (abs(u_dSlab) * 0.65f)));
u_posPrev = u_pos;
u_pos = (u_pos + (u_rdIn * u_stepLen));
}
}
continuing {
u_i = (u_i + 1i);
}
}
}
var u_attenTotal: vec3f = exp((-((u_sigmaGlass * u_glassDist) + (u_sigmaPVB * u_pvbDist))));
var u_exitCol: vec3f = vec3f(0.0f);
if (u_exited) {
{
var u_nExit: vec3f = u_calcNormalGlass(u_pos, 0.0010f);
if ((dot(u_nExit, u_rdIn) < 0.0f)) {
u_nExit = (-u_nExit);
}
var u_rdOut: vec3f = refract(u_rdIn, (-u_nExit), u_IOR);
if ((dot(u_rdOut, u_rdOut) < 1e-6f)) {
{
var u_tirBounce: vec3f = reflect(u_rdIn, (-u_nExit));
var u_edgeAtten: vec3f = exp(((-u_sigmaGlass) * 0.24f));
u_exitCol = ((u_studioSky(u_tirBounce, u_pos, 0.07f) * u_edgeAtten) * 1.25f);
}
} else {
{
var u_cosOut: f32 = u_sat(dot((-u_rdIn), u_nExit));
var u_Fout: f32 = (0.043f + (0.957f * u_safePow((1.0f - u_cosOut), 5.0f)));
var u_bg: vec3f = u_evalBackground((u_pos + (u_rdOut * 0.003f)), u_rdOut);
var u_intRefl: vec3f = (u_studioSky(reflect(u_rdIn, (-u_nExit)), u_pos, 0.06f) * exp(((-u_sigmaGlass) * 0.14f)));
u_exitCol = mix(u_bg, u_intRefl, vec3f(u_Fout));
}
}
}
} else {
{
u_exitCol = (u_studioSky(u_rdIn, u_pos, 0.09f) * exp(((-u_sigmaGlass) * 0.34f)));
}
}
var u_crushedCol: vec3f = select(vec3f(0.80f, 0.87f, 0.84f), vec3f(0.76f), (u_uLightMode == 1i));
var u_ndl: f32 = max(dot(u_nHit, u_keyDir), 0.0f);
var u_craterScatter: vec3f = (u_crushedCol * ((0.30f + ((0.88f * u_ndl) * u_keyCol)) + ((0.35f * max(dot(u_nHit, u_rimDir), 0.0f)) * u_rimCol)));
var u_refractedTotal: vec3f = (u_accumInternal + ((u_throughput * u_attenTotal) * u_exitCol));
u_refractedTotal = mix(u_refractedTotal, u_craterScatter, vec3f((u_craterCore * 0.72f)));
var u_finalCol: vec3f = mix(u_refractedTotal, u_reflCol, vec3f(u_F));
if ((u_uLightMode == 1i)) {
{
var u_lum: f32 = dot(u_finalCol, vec3f(0.299f, 0.587f, 0.114f));
u_finalCol = vec3f(u_lum);
}
}
return max(vec3f(0.0f), u_finalCol);
}
fn u_acesFilm(st__a0: vec3f) -> vec3f {
var u_x: vec3f = st__a0;
u_x = (u_x / (1.0f + (u_x * 0.06f)));
const u_a: f32 = 2.51f;
const u_b: f32 = 0.03f;
const u_c: f32 = 2.43f;
const u_d: f32 = 0.59f;
const u_e: f32 = 0.14f;
return min(max(((u_x * ((u_a * u_x) + u_b)) / max(((u_x * ((u_c * u_x) + u_d)) + u_e), vec3f(1e-5f))), vec3f(0.0f)), vec3f(1.0f));
}
fn u_getCamera(u_ro: ptr<function, vec3f>, u_ta: ptr<function, vec3f>, u_focal: ptr<function, f32>) {
var u_sway: f32 = (0.05f * sin((u_iTime * 0.65f)));
if ((u_uCamMode == 1i)) {
{
(*u_ro) = vec3f(((-0.04f) + (u_sway * 0.4f)), 0.86f, 0.88f);
(*u_ta) = vec3f((-0.08f), 0.34f, 0.02f);
(*u_focal) = 4.15f;
}
} else {
{
(*u_ro) = vec3f((0.46f + u_sway), 1.48f, 2.02f);
(*u_ta) = vec3f((-0.02f), 0.27f, 0.02f);
(*u_focal) = 2.55f;
}
}
}
fn u_renderSample(st__a0: vec2f, st__a1: f32) -> vec3f {
var u_offset: vec2f = st__a0;
var u_fwHint: f32 = st__a1;
var u_ro: vec3f;
var u_ta: vec3f;
var u_focal: f32;
var st__t23: vec3f = u_ro;
var st__t24: vec3f = u_ta;
var st__t25: f32 = u_focal;
u_getCamera(&st__t23, &st__t24, &st__t25);
u_ro = st__t23;
u_ta = st__t24;
u_focal = st__t25;
var u_fwd: vec3f = u_safeNorm((u_ta - u_ro));
var u_right: vec3f = u_safeNorm(cross(u_fwd, vec3f(0.0f, 1.0f, 0.0f)));
var u_up: vec3f = cross(u_right, u_fwd);
var u_minRes: f32 = max(1.0f, min(((u_iResolution).xy).y, (((u_iResolution).xy).x * 0.75f)));
var u_uv: vec2f = (((2.0f * ((st__fragCoord).xy + u_offset)) - (u_iResolution).xy) / u_minRes);
var u_rd: vec3f = u_safeNorm((((u_focal * u_fwd) + ((u_uv).x * u_right)) + ((u_uv).y * u_up)));
var u_floorT: f32 = select(u_FAR, min(u_FAR, ((-(u_ro).y) / (u_rd).y)), ((u_rd).y < (-0.001f)));
var u_t: f32 = u_traceScene(u_ro, u_rd, u_floorT);
if ((u_t > 0.0f)) {
{
var u_p: vec3f = (u_ro + (u_rd * u_t));
var u_pxSize: f32 = (u_t / ((u_focal * 0.5f) * u_minRes));
var u_eps: f32 = min(max((u_pxSize * 0.70f), 0.00045f), 0.0018f);
if ((u_sdGlassPane(u_p) <= (u_sdEaselCleats(u_p) + 0.001f))) {
{
var u_n: vec3f = u_calcNormalGlass(u_p, u_eps);
return u_shadeGlass(u_p, u_n, u_rd, u_pxSize, u_fwHint);
}
} else {
{
var u_n: vec3f = u_calcNormalCleat(u_p, u_eps);
return u_shadeCleat(u_p, u_n, u_rd);
}
}
}
}
if ((u_floorT >= u_FAR)) {
{
return (u_studioSky(u_rd, vec3f(0.0f), 0.72f) * 0.22f);
}
}
return u_shadeBench((u_ro + (u_rd * u_floorT)), u_rd, u_floorT);
}
fn u_main() {
var u_screenUV: vec2f = ((st__fragCoord).xy / max((u_iResolution).xy, vec2f(1.0f)));
var u_fwHint: f32 = (length(fwidth(u_screenUV)) * 1.4f);
var u_c0: vec3f = u_renderSample(vec2f((-0.24f), 0.18f), u_fwHint);
var u_c1: vec3f = u_renderSample(vec2f(0.24f, (-0.18f)), u_fwHint);
var u_linear: vec3f = max(vec3f(0.0f), (0.5f * (u_c0 + u_c1)));
var u_mapped: vec3f = u_acesFilm((u_linear * 1.02f));
var u_srgb: vec3f = pow(max(u_mapped, vec3f(0.0f)), vec3f((1.0f / 2.2f)));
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
