// Ported from ceramics/lib/05_unglazed_terracotta_with_grog.glsl with glsl-to-wgsl (naga-backed)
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
const u_VESSEL_H: f32 = 0.94f;
const u_FLOOR_H: f32 = 0.088f;
const u_CUT_N1: vec2f = vec2f((-0.40776f), 0.91309f);
const u_CUT_N2: vec2f = vec2f(0.98877f, (-0.14944f));
struct st__Out {
  @location(0) u_fragColor: vec4f,
}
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
fn u_rot2(st__a0: f32) -> mat2x2f {
var u_a: f32 = st__a0;
var u_c: f32 = cos(u_a);
var u_s: f32 = sin(u_a);
return mat2x2f(u_c, u_s, (-u_s), u_c);
}
fn u_smin(st__a0: f32, st__a1: f32, st__a2: f32) -> f32 {
var u_a: f32 = st__a0;
var u_b: f32 = st__a1;
var u_k: f32 = st__a2;
var u_h: f32 = min(max((0.5f + ((0.5f * (u_b - u_a)) / max(u_k, 1e-5f))), 0.0f), 1.0f);
return (mix(u_b, u_a, u_h) - ((u_k * u_h) * (1.0f - u_h)));
}
fn u_smax(st__a0: f32, st__a1: f32, st__a2: f32) -> f32 {
var u_a: f32 = st__a0;
var u_b: f32 = st__a1;
var u_k: f32 = st__a2;
return (-u_smin((-u_a), (-u_b), u_k));
}
fn u_hash21(st__a0: vec2f) -> f32 {
var u_p: vec2f = st__a0;
var u_q: vec3f = fract(((u_p).xyx * vec3f(0.1031f, 0.1030f, 0.0973f)));
u_q = (u_q + dot(u_q, ((u_q).yzx + 33.33f)));
return fract((((u_q).x + (u_q).y) * (u_q).z));
}
fn u_hash31(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
u_p = fract((u_p * vec3f(0.1031f, 0.1030f, 0.0973f)));
u_p = (u_p + dot(u_p, ((u_p).yzx + 33.33f)));
return fract((((u_p).x + (u_p).y) * (u_p).z));
}
fn u_hash33(st__a0: vec3f) -> vec3f {
var u_p: vec3f = st__a0;
u_p = fract((u_p * vec3f(0.1031f, 0.1030f, 0.0973f)));
u_p = (u_p + dot(u_p, ((u_p).yxz + 33.33f)));
return fract((((u_p).xxy + (u_p).yxx) * (u_p).zyx));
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
fn u_vnoise3(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_i: vec3f = floor(u_p);
var u_f: vec3f = (u_p - u_i);
u_f = ((u_f * u_f) * (3.0f - (2.0f * u_f)));
var u_n000: f32 = u_hash31((u_i + vec3f(0.0f, 0.0f, 0.0f)));
var u_n100: f32 = u_hash31((u_i + vec3f(1.0f, 0.0f, 0.0f)));
var u_n010: f32 = u_hash31((u_i + vec3f(0.0f, 1.0f, 0.0f)));
var u_n110: f32 = u_hash31((u_i + vec3f(1.0f, 1.0f, 0.0f)));
var u_n001: f32 = u_hash31((u_i + vec3f(0.0f, 0.0f, 1.0f)));
var u_n101: f32 = u_hash31((u_i + vec3f(1.0f, 0.0f, 1.0f)));
var u_n011: f32 = u_hash31((u_i + vec3f(0.0f, 1.0f, 1.0f)));
var u_n111: f32 = u_hash31((u_i + vec3f(1.0f, 1.0f, 1.0f)));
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
var u_s: f32 = (0.54f * u_vnoise3(u_p));
u_s = (u_s + (0.28f * u_vnoise3(((u_p * 2.07f) + vec3f(13.1f, 7.4f, 5.2f)))));
u_s = (u_s + (0.18f * u_vnoise3(((u_p * 4.19f) + vec3f(3.7f, 19.3f, 11.8f)))));
return u_s;
}
fn u_safeAtan(st__a0: f32, st__a1: f32) -> f32 {
var u_z: f32 = st__a0;
var u_x: f32 = st__a1;
return select(0.0f, atan2(u_z, u_x), ((abs(u_x) + abs(u_z)) > 1e-6f));
}
fn u_vesselOuterR(st__a0: f32) -> f32 {
var u_y: f32 = st__a0;
var u_t: f32 = u_sat((u_y / u_VESSEL_H));
var u_baseR: f32 = 0.415f;
var u_belly: f32 = (0.088f * sin(((u_t * u_PI) * 0.92f)));
var u_shoulder: f32 = ((-0.022f) * st__smoothstep_f32(0.58f, 0.88f, u_t));
var u_lipRoll: f32 = (0.024f * exp((-u_sq(((u_t - 0.955f) / 0.055f)))));
var u_footTrim: f32 = ((-0.015f) * (1.0f - st__smoothstep_f32(0.02f, 0.09f, u_t)));
var u_footGroove: f32 = ((-0.0055f) * exp((-u_sq(((u_t - 0.095f) / 0.012f)))));
return (((((u_baseR + u_belly) + u_shoulder) + u_lipRoll) + u_footTrim) + u_footGroove);
}
fn u_vesselWallThick(st__a0: f32) -> f32 {
var u_y: f32 = st__a0;
var u_t: f32 = u_sat((u_y / u_VESSEL_H));
var u_baseThick: f32 = mix(0.074f, 0.054f, st__smoothstep_f32(0.0f, 0.42f, u_t));
var u_lipThick: f32 = (0.011f * exp((-u_sq(((u_t - 0.95f) / 0.065f)))));
return (u_baseThick + u_lipThick);
}
fn u_throwingRibs(st__a0: f32, st__a1: f32, st__a2: bool) -> f32 {
var u_y: f32 = st__a0;
var u_theta: f32 = st__a1;
var u_isInner: bool = st__a2;
var u_t: f32 = u_sat((u_y / u_VESSEL_H));
var u_spiralY: f32 = (u_y + (0.0065f * (u_theta / (2.0f * u_PI))));
var u_wobble: f32 = ((0.004f * sin(((u_y * 11.5f) + 0.7f))) + (0.002f * sin(((u_theta * 2.0f) + (u_y * 5.0f)))));
var u_s: f32 = (u_spiralY + u_wobble);
var u_freq: f32 = select(54.0f, 62.0f, u_isInner);
var u_ph: f32 = (u_s * u_freq);
var u_rib: f32 = ((sin(u_ph) + (0.24f * sin(((u_ph * 2.0f) - 0.55f)))) + (0.10f * sin(((u_ph * 3.0f) + 0.2f))));
var u_subRib: f32 = (0.28f * sin(((u_s * 145.0f) + 1.1f)));
var u_mask: f32 = (st__smoothstep_f32(0.075f, 0.16f, u_t) * (1.0f - st__smoothstep_f32(0.87f, 0.96f, u_t)));
var u_amp: f32 = select(0.0052f, 0.0068f, u_isInner);
return ((((u_rib * 0.72f) + (u_subRib * 0.28f)) * u_amp) * u_mask);
}
fn u_cutawayWedgeSDF(st__a0: vec2f) -> f32 {
var u_xz: vec2f = st__a0;
var u_d1: f32 = dot(u_xz, u_CUT_N1);
var u_d2: f32 = dot(u_xz, u_CUT_N2);
return (-min((u_d1 + 0.004f), (u_d2 + 0.004f)));
}
fn u_vesselBodySDF(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_r: f32 = length((u_p).xz);
var u_theta: f32 = u_safeAtan((u_p).z, (u_p).x);
var u_handEcc: f32 = ((0.0042f * sin(((u_theta * 2.0f) + ((u_p).y * 2.2f)))) + (0.0022f * cos(((u_theta * 3.0f) - ((u_p).y * 3.5f)))));
var u_yClamped: f32 = min(max((u_p).y, 0.0f), u_VESSEL_H);
var u_rOut: f32 = ((u_vesselOuterR(u_yClamped) + u_handEcc) + u_throwingRibs(u_yClamped, u_theta, false));
var u_rIn: f32 = ((u_rOut - u_vesselWallThick(u_yClamped)) + (u_throwingRibs(u_yClamped, u_theta, true) * 0.85f));
var u_dOuterWall: f32 = (u_r - u_rOut);
var u_dTop: f32 = ((u_p).y - u_VESSEL_H);
var u_dBot: f32 = (-(u_p).y);
var u_dOuter: f32 = u_smax(u_dOuterWall, u_dTop, 0.024f);
u_dOuter = u_smax(u_dOuter, u_dBot, 0.008f);
var u_floorCurve: f32 = (u_FLOOR_H + (0.012f * u_sq((u_r / max(u_rIn, 0.1f)))));
var u_floorSpiral: f32 = ((0.0022f * sin(((u_r * 78.0f) - (u_theta * 1.0f)))) * (1.0f - st__smoothstep_f32(0.18f, 0.34f, u_r)));
var u_dCavitySide: f32 = (u_r - u_rIn);
var u_dCavityBot: f32 = ((u_floorCurve + u_floorSpiral) - (u_p).y);
var u_dCavity: f32 = u_smax(u_dCavitySide, u_dCavityBot, 0.036f);
var u_dShell: f32 = u_smax(u_dOuter, (-u_dCavity), 0.016f);
var u_footRecess: f32 = max((u_r - 0.32f), ((u_p).y - 0.014f));
u_dShell = max(u_dShell, (-u_footRecess));
var u_dCut: f32 = u_cutawayWedgeSDF((u_p).xz);
var u_dVessel: f32 = u_smax(u_dShell, (-u_dCut), 0.0035f);
return (u_dVessel * 0.88f);
}
fn u_evalGrogAndPores(st__a0: vec3f, st__a1: f32) -> vec3f {
var u_p: vec3f = st__a0;
var u_dBody: f32 = st__a1;
if ((abs(u_dBody) > 0.022f)) {
return vec3f(0.0f, 0.0f, 0.0f);
}
var u_bestProtrude: f32 = 0.0f;
var u_grogMask: f32 = 0.0f;
var u_grogType: f32 = 0.0f;
var u_pitDepth: f32 = 0.0f;
const u_cellA: f32 = 0.044f;
var u_gA: vec3f = (u_p / u_cellA);
var u_iA: vec3f = floor(u_gA);
var u_fA: vec3f = (u_gA - u_iA);
{
var u_oz: i32 = (-1i);
loop {
if (!((u_oz <= 1i))) { break; }
{
{
{
var u_oy: i32 = (-1i);
loop {
if (!((u_oy <= 1i))) { break; }
{
{
{
var u_ox: i32 = (-1i);
loop {
if (!((u_ox <= 1i))) { break; }
{
{
var u_off: vec3f = vec3f(f32(u_ox), f32(u_oy), f32(u_oz));
var u_id: vec3f = (u_iA + u_off);
var u_occ: f32 = u_hash31((u_id + vec3f(19.7f, 53.1f, 7.3f)));
if ((u_occ < 0.56f)) {
continue;
}
var u_rnd: vec3f = u_hash33((u_id + vec3f(41.2f, 11.8f, 87.4f)));
var u_dCell: vec3f = (((u_off + 0.18f) + (0.64f * u_rnd)) - u_fA);
var u_d2: f32 = dot(u_dCell, u_dCell);
if ((u_d2 > 0.42f)) {
continue;
}
var u_q: vec3f = (u_dCell * u_cellA);
var u_a1: f32 = ((u_rnd).x * 6.2831f);
var u_a2: f32 = ((u_rnd).y * 6.2831f);
let st__t0: vec2f = (u_rot2(u_a1) * (u_q).xz);
u_q.x = st__t0.x;
u_q.z = st__t0.y;
let st__t1: vec2f = (u_rot2(u_a2) * (u_q).xy);
u_q.x = st__t1.x;
u_q.y = st__t1.y;
var u_grainR: f32 = mix(0.0036f, 0.0082f, u_safePow((u_rnd).z, 1.35f));
var u_aq: vec3f = (abs(u_q) / vec3f(1.18f, 0.85f, 0.96f));
var u_dOct: f32 = ((((u_aq).x + (u_aq).y) + (u_aq).z) * 0.62f);
var u_dBox: f32 = max((u_aq).x, max((u_aq).y, (u_aq).z));
var u_dPoly: f32 = (mix(u_dBox, u_dOct, 0.45f) - u_grainR);
if ((u_dPoly < 0.0018f)) {
{
var u_protrude: f32 = (max(0.0f, (-u_dPoly)) * 0.62f);
if ((u_protrude > u_bestProtrude)) {
{
u_bestProtrude = u_protrude;
u_grogType = u_hash31((u_id + vec3f(91.3f, 3.7f, 29.1f)));
}
}
u_grogMask = max(u_grogMask, (1.0f - st__smoothstep_f32((-0.0012f), 0.0014f, u_dPoly)));
}
}
}
}
continuing {
u_ox = (u_ox + 1i);
}
}
}
}
}
continuing {
u_oy = (u_oy + 1i);
}
}
}
}
}
continuing {
u_oz = (u_oz + 1i);
}
}
}
const u_cellB: f32 = 0.019f;
var u_gB: vec3f = (u_p / u_cellB);
var u_iB: vec3f = floor(u_gB);
var u_fB: vec3f = (u_gB - u_iB);
var u_rndB: vec3f = u_hash33((u_iB + vec3f(7.1f, 63.4f, 21.9f)));
var u_occB: f32 = u_hash31((u_iB + vec3f(33.2f, 81.5f, 14.2f)));
var u_qB: vec3f = (((0.20f + (0.60f * u_rndB)) - u_fB) * u_cellB);
var u_distB: f32 = length(u_qB);
if ((u_occB > 0.72f)) {
{
var u_rB: f32 = mix(0.0016f, 0.0032f, (u_rndB).x);
var u_prB: f32 = (max(0.0f, (u_rB - u_distB)) * 0.55f);
if ((u_prB > u_bestProtrude)) {
{
u_bestProtrude = u_prB;
u_grogType = (u_rndB).z;
}
}
u_grogMask = max(u_grogMask, (1.0f - st__smoothstep_f32((u_rB * 0.65f), (u_rB * 1.15f), u_distB)));
}
} else {
if ((u_occB < 0.16f)) {
{
var u_rPit: f32 = mix(0.0020f, 0.0042f, (u_rndB).y);
u_pitDepth = (max(0.0f, (u_rPit - u_distB)) * 0.50f);
}
}
}
var u_delta: f32 = ((-u_bestProtrude) + u_pitDepth);
return vec3f(u_delta, u_sat(u_grogMask), u_grogType);
}
fn u_map(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_dBody: f32 = u_vesselBodySDF(u_p);
if ((abs(u_dBody) > 0.022f)) {
return u_dBody;
}
var u_gp: vec3f = u_evalGrogAndPores(u_p, u_dBody);
return ((u_dBody + (u_gp).x) * 0.85f);
}
fn u_evalCapillaryWetness(st__a0: vec3f) -> vec2f {
var u_p: vec3f = st__a0;
var u_open: f32 = u_sat(u_uOpen);
if ((u_open <= 0.001f)) {
return vec2f(0.0f, 0.0f);
}
var u_baseLevel: f32 = mix((-0.03f), (u_VESSEL_H * 0.59f), u_open);
var u_theta: f32 = u_safeAtan((u_p).z, (u_p).x);
var u_nLow: f32 = (u_fbm3((vec3f(((u_p).xz * 3.8f), ((u_p).y * 2.2f)) + vec3f(4.1f, 1.7f, 8.3f))) - 0.5f);
var u_nMid: f32 = (u_vnoise3(((u_p * 18.0f) + vec3f(2.3f, 9.1f, 5.4f))) - 0.5f);
var u_ribWick: f32 = (0.008f * sin((((u_p).y * 54.0f) + (u_theta * 0.5f))));
var u_localLevel: f32 = (u_baseLevel + ((((0.075f * u_nLow) + (0.022f * u_nMid)) + u_ribWick) * st__smoothstep_f32(0.0f, 0.18f, u_open)));
var u_distToLine: f32 = ((u_p).y - u_localLevel);
var u_wet: f32 = (1.0f - st__smoothstep_f32((-0.026f), 0.028f, u_distToLine));
var u_edgeBand: f32 = (exp((-u_sq((u_distToLine / 0.024f)))) * st__smoothstep_f32(0.02f, 0.15f, u_open));
return vec2f(u_sat(u_wet), u_sat(u_edgeBand));
}
fn u_trace(st__a0: vec3f, st__a1: vec3f, st__a2: f32) -> f32 {
var u_ro: vec3f = st__a0;
var u_rd: vec3f = st__a1;
var u_maxT: f32 = st__a2;
var u_t: f32 = 0.002f;
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 160i))) { break; }
{
{
var u_d: f32 = u_map((u_ro + (u_rd * u_t)));
if ((u_d < 0.00035f)) {
return u_t;
}
var u_stepScale: f32 = select(0.85f, 0.65f, (u_d < 0.028f));
u_t = (u_t + max(0.00028f, (u_d * u_stepScale)));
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
fn u_calcNormal(st__a0: vec3f, st__a1: f32) -> vec3f {
var u_p: vec3f = st__a0;
var u_eps: f32 = st__a1;
var u_e: vec2f = vec2f(u_eps, (-u_eps));
return u_safeNorm((((((u_e).xyy * u_map((u_p + (u_e).xyy))) + ((u_e).yyx * u_map((u_p + (u_e).yyx)))) + ((u_e).yxy * u_map((u_p + (u_e).yxy)))) + ((u_e).xxx * u_map((u_p + (u_e).xxx)))));
}
fn u_softShadow(st__a0: vec3f, st__a1: vec3f, st__a2: f32, st__a3: f32) -> f32 {
var u_ro: vec3f = st__a0;
var u_rd: vec3f = st__a1;
var u_maxT: f32 = st__a2;
var u_k: f32 = st__a3;
var u_res: f32 = 1.0f;
var u_t: f32 = 0.012f;
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 36i))) { break; }
{
{
var u_d: f32 = u_vesselBodySDF((u_ro + (u_rd * u_t)));
if ((u_d < 0.0004f)) {
return 0.04f;
}
u_res = min(u_res, min(max(((u_k * u_d) / u_t), 0.04f), 1.0f));
u_t = (u_t + min(max((u_d * 0.82f), 0.009f), 0.18f));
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
var u_occ: f32 = 0.0f;
var u_sca: f32 = 1.0f;
{
var u_i: i32 = 1i;
loop {
if (!((u_i <= 4i))) { break; }
{
{
var u_h: f32 = (0.018f * f32((u_i * u_i)));
var u_d: f32 = u_vesselBodySDF((u_p + (u_n * u_h)));
u_occ = (u_occ + (max(0.0f, (u_h - u_d)) * u_sca));
u_sca = (u_sca * 0.62f);
}
}
continuing {
u_i = (u_i + 1i);
}
}
}
return min(max((1.0f - (1.35f * u_occ)), 0.20f), 1.0f);
}
fn u_studioSky(st__a0: vec3f, st__a1: vec3f, st__a2: f32) -> vec3f {
var u_d: vec3f = st__a0;
var u_p: vec3f = st__a1;
var u_rough: f32 = st__a2;
var u_c: vec3f = mix(vec3f(0.045f, 0.048f, 0.055f), vec3f(0.26f, 0.28f, 0.31f), vec3f(st__smoothstep_f32((-0.20f), 0.85f, (u_d).y)));
var u_a: vec3f = u_safeNorm((u_d + vec3f((0.05f * (u_p).x), (0.02f * (u_p).y), (0.06f * (u_p).z))));
var u_uv: vec2f = ((u_a).xz / max(0.15f, (u_a).y));
var u_blur: f32 = (0.075f + (u_rough * 0.85f));
var u_keyPanel: f32 = (1.0f - st__smoothstep_f32((-u_blur), u_blur, max((abs(((u_uv).x + 0.58f)) - 0.64f), (abs(((u_uv).y - 0.25f)) - 0.72f))));
var u_fillStrip: f32 = (1.0f - st__smoothstep_f32((-u_blur), u_blur, max((abs(((u_uv).x - 1.28f)) - 0.22f), (abs(((u_uv).y + 0.10f)) - 1.35f))));
var u_negFlag: f32 = (1.0f - st__smoothstep_f32((-u_blur), u_blur, max((abs(((u_uv).y + 1.50f)) - 0.30f), (abs((u_uv).x) - 1.70f))));
var u_above: f32 = st__smoothstep_f32(0.05f, 0.24f, (u_a).y);
var u_az: f32 = u_safeAtan((u_a).z, (u_a).x);
var u_sideWin: f32 = ((exp((-u_sq(((u_az + 1.15f) / (0.14f + (u_rough * 0.52f)))))) * st__smoothstep_f32((-0.30f), 0.0f, (u_a).y)) * (1.0f - st__smoothstep_f32(0.45f, 0.82f, (u_a).y)));
var u_keyCol: vec3f = select(vec3f(2.05f, 1.94f, 1.80f), vec3f(1.9f), (u_uLightMode == 1i));
var u_fillCol: vec3f = select(vec3f(1.18f, 1.38f, 1.68f), vec3f(1.1f), (u_uLightMode == 1i));
var u_winCol: vec3f = select(vec3f(1.25f, 1.12f, 0.98f), vec3f(1.0f), (u_uLightMode == 1i));
u_c = (u_c + (u_winCol * u_sideWin));
u_c = ((u_c * (1.0f - ((0.80f * u_negFlag) * u_above))) + (u_above * ((u_keyCol * u_keyPanel) + (u_fillCol * u_fillStrip))));
if ((u_uLightMode == 3i)) {
{
var u_backPanel: f32 = (exp((-u_sq(((u_az + 1.55f) / (0.28f + (u_rough * 0.44f)))))) * st__smoothstep_f32((-0.15f), 0.35f, (u_a).y));
u_c = ((u_c * 0.40f) + (vec3f(2.8f, 2.5f, 2.15f) * u_backPanel));
}
}
return u_c;
}
fn u_getLights(st__a0: vec3f, u_keyDir: ptr<function, vec3f>, u_keyCol: ptr<function, vec3f>, u_fillDir: ptr<function, vec3f>, u_fillCol: ptr<function, vec3f>, u_rimDir: ptr<function, vec3f>, u_rimCol: ptr<function, vec3f>) {
var u_p: vec3f = st__a0;
if ((u_uLightMode == 1i)) {
{
(*u_keyDir) = u_safeNorm((vec3f((-2.1f), 2.8f, 2.0f) - (u_p * 0.20f)));
(*u_keyCol) = vec3f(1.12f);
(*u_fillDir) = u_safeNorm((vec3f(2.6f, 1.7f, 1.1f) - (u_p * 0.20f)));
(*u_fillCol) = vec3f(0.32f);
(*u_rimDir) = u_safeNorm((vec3f(0.2f, 2.1f, (-2.8f)) - (u_p * 0.20f)));
(*u_rimCol) = vec3f(0.38f);
}
} else {
if ((u_uLightMode == 2i)) {
{
(*u_keyDir) = u_safeNorm((vec3f((-3.6f), 0.92f, 0.85f) - (u_p * 0.18f)));
(*u_keyCol) = vec3f(1.58f, 1.42f, 1.24f);
(*u_fillDir) = u_safeNorm((vec3f(2.4f, 1.4f, 1.5f) - (u_p * 0.18f)));
(*u_fillCol) = vec3f(0.20f, 0.25f, 0.34f);
(*u_rimDir) = u_safeNorm((vec3f(1.2f, 1.4f, (-2.5f)) - (u_p * 0.18f)));
(*u_rimCol) = vec3f(0.36f, 0.40f, 0.48f);
}
} else {
if ((u_uLightMode == 3i)) {
{
(*u_keyDir) = u_safeNorm((vec3f((-0.3f), 1.65f, (-3.2f)) - (u_p * 0.18f)));
(*u_keyCol) = vec3f(1.68f, 1.48f, 1.22f);
(*u_fillDir) = u_safeNorm((vec3f((-2.1f), 2.0f, 2.2f) - (u_p * 0.18f)));
(*u_fillCol) = vec3f(0.26f, 0.30f, 0.38f);
(*u_rimDir) = u_safeNorm((vec3f(2.4f, 1.3f, (-1.6f)) - (u_p * 0.18f)));
(*u_rimCol) = vec3f(0.92f, 0.78f, 0.62f);
}
} else {
{
(*u_keyDir) = u_safeNorm((vec3f((-2.1f), 2.75f, 2.05f) - (u_p * 0.20f)));
(*u_keyCol) = vec3f(1.28f, 1.16f, 1.02f);
(*u_fillDir) = u_safeNorm((vec3f(2.6f, 1.75f, 1.05f) - (u_p * 0.20f)));
(*u_fillCol) = vec3f(0.28f, 0.35f, 0.46f);
(*u_rimDir) = u_safeNorm((vec3f(0.4f, 2.15f, (-2.7f)) - (u_p * 0.20f)));
(*u_rimCol) = vec3f(0.54f, 0.49f, 0.44f);
}
}
}
}
}
fn u_orenNayar(st__a0: vec3f, st__a1: vec3f, st__a2: vec3f, st__a3: f32) -> f32 {
var u_n: vec3f = st__a0;
var u_v: vec3f = st__a1;
var u_l: vec3f = st__a2;
var u_rough: f32 = st__a3;
var u_ndl: f32 = max(dot(u_n, u_l), 0.0f);
if ((u_ndl <= 0.0f)) {
return 0.0f;
}
var u_ndv: f32 = max(dot(u_n, u_v), 0.001f);
var u_s2: f32 = (u_rough * u_rough);
var u_A: f32 = (1.0f - (0.5f * (u_s2 / (u_s2 + 0.33f))));
var u_B: f32 = (0.45f * (u_s2 / (u_s2 + 0.09f)));
var u_cosPhiDiff: f32 = dot(u_safeNorm((u_l - (u_n * u_ndl))), u_safeNorm((u_v - (u_n * u_ndv))));
var u_sinAlpha: f32 = sqrt(max(0.0f, (1.0f - (min(u_ndl, u_ndv) * min(u_ndl, u_ndv)))));
var u_tanBeta: f32 = (sqrt(max(0.0f, (1.0f - (max(u_ndl, u_ndv) * max(u_ndl, u_ndv))))) / max(max(u_ndl, u_ndv), 0.02f));
return (u_ndl * (u_A + (((u_B * max(0.0f, u_cosPhiDiff)) * u_sinAlpha) * u_tanBeta)));
}
fn u_ggxSpec(st__a0: vec3f, st__a1: vec3f, st__a2: vec3f, st__a3: f32) -> f32 {
var u_n: vec3f = st__a0;
var u_v: vec3f = st__a1;
var u_l: vec3f = st__a2;
var u_rough: f32 = st__a3;
var u_h: vec3f = u_safeNorm((u_v + u_l));
var u_ndl: f32 = max(dot(u_n, u_l), 0.0f);
var u_ndv: f32 = max(dot(u_n, u_v), 0.02f);
var u_ndh: f32 = max(dot(u_n, u_h), 0.0f);
var u_a2: f32 = max(0.004f, u_safePow(u_rough, 4.0f));
var u_denom: f32 = (u_PI * u_sq((((u_ndh * u_ndh) * (u_a2 - 1.0f)) + 1.0f)));
return min(6.0f, ((u_a2 * u_ndl) / max((((u_denom * 4.0f) * (u_ndl + 0.14f)) * (u_ndv + 0.14f)), 1e-5f)));
}
fn u_terracottaMicroHeight(st__a0: vec3f, st__a1: f32, st__a2: f32, st__a3: f32) -> f32 {
var u_p: vec3f = st__a0;
var u_theta: f32 = st__a1;
var u_isCutFace: f32 = st__a2;
var u_microAA: f32 = st__a3;
var u_stria: f32 = sin(((((u_p).y * 340.0f) + (u_theta * 2.0f)) + (3.0f * u_vnoise3((u_p * 16.0f)))));
u_stria = (0.5f + (0.5f * u_stria));
var u_grain: f32 = ((u_vnoise3((u_p * 115.0f)) * 0.62f) + (u_vnoise3((u_p * 245.0f)) * 0.38f));
var u_h: f32 = mix(mix(u_grain, u_stria, 0.34f), (u_grain * 1.15f), u_isCutFace);
return mix(0.5f, u_h, u_microAA);
}
fn u_shadeTerracotta(st__a0: vec3f, st__a1: vec3f, st__a2: vec3f, st__a3: f32, st__a4: f32) -> vec3f {
var u_p: vec3f = st__a0;
var u_nBase: vec3f = st__a1;
var u_rd: vec3f = st__a2;
var u_pxSize: f32 = st__a3;
var u_fwHint: f32 = st__a4;
var u_aaScale: f32 = min(max(u_fwHint, (u_pxSize * 0.6f)), (u_pxSize * 3.5f));
var u_microAA: f32 = (1.0f - st__smoothstep_f32(0.0012f, 0.0075f, u_aaScale));
var u_theta: f32 = u_safeAtan((u_p).z, (u_p).x);
var u_dBody: f32 = u_vesselBodySDF(u_p);
var u_gp: vec3f = u_evalGrogAndPores(u_p, u_dBody);
var u_grogMask: f32 = (u_gp).y;
var u_grogType: f32 = (u_gp).z;
var u_isPit: f32 = st__smoothstep_f32(0.0002f, 0.0016f, (u_gp).x);
var u_dCut1: f32 = abs((dot((u_p).xz, u_CUT_N1) + 0.004f));
var u_dCut2: f32 = abs((dot((u_p).xz, u_CUT_N2) + 0.004f));
var u_isCutFace: f32 = (1.0f - st__smoothstep_f32(0.002f, 0.011f, min(u_dCut1, u_dCut2)));
var u_epsM: f32 = max(0.0014f, (u_pxSize * 0.80f));
var u_hC: f32 = u_terracottaMicroHeight(u_p, u_theta, u_isCutFace, u_microAA);
var u_hX: f32 = u_terracottaMicroHeight((u_p + vec3f(u_epsM, 0.0f, 0.0f)), u_theta, u_isCutFace, u_microAA);
var u_hY: f32 = u_terracottaMicroHeight((u_p + vec3f(0.0f, u_epsM, 0.0f)), u_theta, u_isCutFace, u_microAA);
var u_hZ: f32 = u_terracottaMicroHeight((u_p + vec3f(0.0f, 0.0f, u_epsM)), u_theta, u_isCutFace, u_microAA);
var u_gradM: vec3f = min(max((vec3f((u_hX - u_hC), (u_hY - u_hC), (u_hZ - u_hC)) / u_epsM), vec3f((-45.0f))), vec3f(45.0f));
u_gradM = (u_gradM - (u_nBase * dot(u_gradM, u_nBase)));
var u_cap: vec2f = u_evalCapillaryWetness(u_p);
var u_wetness: f32 = (u_cap).x;
var u_wetEdge: f32 = (u_cap).y;
var u_microAmp: f32 = (mix(0.0038f, 0.0022f, u_wetness) * (1.0f - (0.65f * u_grogMask)));
var u_n: vec3f = u_safeNorm((u_nBase - (u_gradM * u_microAmp)));
var u_blushLow: f32 = u_fbm3(((u_p * 2.1f) + vec3f(1.4f, 0.3f, 3.2f)));
var u_blushFine: f32 = u_fbm3(((u_p * 7.8f) + vec3f(6.2f, 2.5f, 1.9f)));
var u_tH: f32 = u_sat(((u_p).y / u_VESSEL_H));
var u_clayCore: vec3f = vec3f(0.41f, 0.148f, 0.076f);
var u_clayBlush: vec3f = vec3f(0.56f, 0.265f, 0.132f);
var u_clayToast: vec3f = vec3f(0.26f, 0.095f, 0.052f);
var u_blushMask: f32 = st__smoothstep_f32(0.32f, 0.78f, ((u_blushLow + (0.18f * sin((u_theta + 0.8f)))) + (0.12f * u_tH)));
var u_toastMask: f32 = st__smoothstep_f32(0.58f, 0.92f, (((1.0f - u_blushLow) * 0.7f) + (0.35f * st__smoothstep_f32(0.62f, 0.98f, u_tH))));
var u_clayAlbedo: vec3f = mix(u_clayCore, u_clayBlush, vec3f((u_blushMask * 0.62f)));
u_clayAlbedo = mix(u_clayAlbedo, u_clayToast, vec3f((u_toastMask * 0.42f)));
u_clayAlbedo = (u_clayAlbedo * (0.91f + (0.18f * u_blushFine)));
var u_ribShade: f32 = (0.5f + (0.5f * sin((((u_p).y * 54.0f) + 0.4f))));
u_clayAlbedo = (u_clayAlbedo * mix(0.93f, 1.04f, (u_ribShade * (1.0f - u_isCutFace))));
u_clayAlbedo = (u_clayAlbedo * (1.0f - (0.34f * u_isPit)));
var u_cutTint: vec3f = mix(vec3f(0.36f, 0.132f, 0.068f), vec3f(0.46f, 0.185f, 0.096f), vec3f(u_blushFine));
u_clayAlbedo = mix(u_clayAlbedo, u_cutTint, vec3f((u_isCutFace * 0.48f)));
var u_quartzCol: vec3f = vec3f(0.76f, 0.71f, 0.62f);
var u_chamotteCol: vec3f = vec3f(0.64f, 0.47f, 0.31f);
var u_ironSpeck: vec3f = vec3f(0.11f, 0.075f, 0.060f);
var u_grogCol: vec3f = select(select(u_chamotteCol, u_ironSpeck, (u_grogType < 0.14f)), mix(u_chamotteCol, u_quartzCol, vec3f(st__smoothstep_f32(0.42f, 0.88f, u_grogType))), (u_grogType > 0.42f));
var u_cutFleck: f32 = ((st__smoothstep_f32(0.76f, 0.88f, u_vnoise3((u_p * 95.0f))) * u_isCutFace) * u_microAA);
var u_baseAlbedo: vec3f = mix(u_clayAlbedo, u_grogCol, vec3f(u_sat((u_grogMask + (u_cutFleck * 0.55f)))));
var u_wetAlbedo: vec3f = (((u_safePow((u_baseAlbedo).x, 1.15f) * vec3f(1.0f, 0.0f, 0.0f)) + (u_safePow((u_baseAlbedo).y, 1.18f) * vec3f(0.0f, 1.0f, 0.0f))) + (u_safePow((u_baseAlbedo).z, 1.22f) * vec3f(0.0f, 0.0f, 1.0f)));
u_wetAlbedo = (u_wetAlbedo * mix(0.42f, 0.54f, u_grogMask));
u_baseAlbedo = mix(u_baseAlbedo, u_wetAlbedo, vec3f(u_wetness));
u_baseAlbedo = (u_baseAlbedo * (1.0f - (0.10f * u_wetEdge)));
if ((u_uLightMode == 1i)) {
{
var u_lum: f32 = dot(u_baseAlbedo, vec3f(0.299f, 0.587f, 0.114f));
u_baseAlbedo = vec3f(mix(0.08f, 0.62f, u_sat((u_lum * 1.45f))));
}
}
var u_dryRough: f32 = mix(0.86f, 0.46f, (u_grogMask * st__smoothstep_f32(0.42f, 0.85f, u_grogType)));
var u_lowerSat: f32 = (u_wetness * (1.0f - st__smoothstep_f32(0.02f, 0.32f, ((u_p).y / max(((u_VESSEL_H * 0.6f) * u_sat(u_uOpen)), 0.05f)))));
var u_wetRough: f32 = mix(0.56f, 0.28f, u_sat((0.45f + (0.55f * u_lowerSat))));
var u_rough: f32 = mix(u_dryRough, u_wetRough, u_wetness);
var u_keyDir: vec3f;
var u_keyCol: vec3f;
var u_fillDir: vec3f;
var u_fillCol: vec3f;
var u_rimDir: vec3f;
var u_rimCol: vec3f;
var st__t2: vec3f = u_keyDir;
var st__t3: vec3f = u_keyCol;
var st__t4: vec3f = u_fillDir;
var st__t5: vec3f = u_fillCol;
var st__t6: vec3f = u_rimDir;
var st__t7: vec3f = u_rimCol;
u_getLights(u_p, &st__t2, &st__t3, &st__t4, &st__t5, &st__t6, &st__t7);
u_keyDir = st__t2;
u_keyCol = st__t3;
u_fillDir = st__t4;
u_fillCol = st__t5;
u_rimDir = st__t6;
u_rimCol = st__t7;
var u_sh: f32 = u_softShadow((u_p + (u_nBase * 0.0035f)), u_keyDir, 2.4f, 5.8f);
var u_ao: f32 = u_calcAO(u_p, u_nBase);
var u_v: vec3f = (-u_rd);
var u_onKey: f32 = u_orenNayar(u_n, u_v, u_keyDir, u_rough);
var u_onFill: f32 = u_orenNayar(u_n, u_v, u_fillDir, u_rough);
var u_onRim: f32 = u_orenNayar(u_n, u_v, u_rimDir, u_rough);
var u_hemiAmb: vec3f = select(mix(vec3f(0.085f, 0.072f, 0.065f), vec3f(0.16f, 0.175f, 0.195f), vec3f((0.5f + (0.5f * (u_n).y)))), mix(vec3f(0.08f), vec3f(0.18f), vec3f((0.5f + (0.5f * (u_n).y)))), (u_uLightMode == 1i));
var u_diff: vec3f = (u_baseAlbedo * ((((u_hemiAmb * u_ao) + ((u_keyCol * u_onKey) * u_sh)) + ((u_fillCol * u_onFill) * (0.45f + (0.55f * u_ao)))) + ((u_rimCol * u_onRim) * (0.40f + (0.60f * u_ao)))));
var u_ndv: f32 = u_sat(dot(u_n, u_v));
var u_F0: f32 = mix(0.032f, 0.044f, max(u_grogMask, u_wetness));
var u_F: f32 = (u_F0 + ((1.0f - u_F0) * u_safePow((1.0f - u_ndv), 5.0f)));
var u_refl: vec3f = reflect(u_rd, u_n);
var u_env: vec3f = u_studioSky(u_refl, u_p, u_rough);
var u_spec: vec3f = ((((u_keyCol * u_ggxSpec(u_n, u_v, u_keyDir, u_rough)) * u_sh) + ((u_fillCol * u_ggxSpec(u_n, u_v, u_fillDir, u_rough)) * 0.55f)) + ((u_rimCol * u_ggxSpec(u_n, u_v, u_rimDir, u_rough)) * 0.70f));
var u_specScale: f32 = mix(0.28f, 0.92f, max((u_wetness * 0.85f), (u_grogMask * 0.45f)));
var u_specTotal: vec3f = ((u_F * (((u_env * 0.35f) * u_ao) + (u_spec * 0.85f))) * u_specScale);
return max(vec3f(0.0f), (u_diff + u_specTotal));
}
fn u_benchColor(st__a0: vec3f) -> vec3f {
var u_p: vec3f = st__a0;
var u_grain: f32 = ((u_vnoise2(((u_p).xz * 85.0f)) * 0.55f) + (u_vnoise2(((u_p).xz * 210.0f)) * 0.45f));
var u_base: vec3f = select(vec3f(0.185f, 0.182f, 0.178f), vec3f(0.24f), (u_uLightMode == 1i));
return (u_base * (0.94f + (0.10f * u_grain)));
}
fn u_acesFilm(st__a0: vec3f) -> vec3f {
var u_x: vec3f = st__a0;
const u_a: f32 = 2.51f;
const u_b: f32 = 0.03f;
const u_c: f32 = 2.43f;
const u_d: f32 = 0.59f;
const u_e: f32 = 0.14f;
return min(max(((u_x * ((u_a * u_x) + u_b)) / max(((u_x * ((u_c * u_x) + u_d)) + u_e), vec3f(1e-5f))), vec3f(0.0f)), vec3f(1.0f));
}
fn u_getCamera(u_ro: ptr<function, vec3f>, u_ta: ptr<function, vec3f>, u_focal: ptr<function, f32>) {
var u_sway: f32 = (0.045f * sin((u_iTime * 0.55f)));
if ((u_uCamMode == 1i)) {
{
(*u_ro) = vec3f((0.22f + (u_sway * 0.25f)), 0.56f, 1.18f);
(*u_ta) = vec3f((-0.16f), 0.44f, 0.24f);
(*u_focal) = 4.45f;
}
} else {
{
(*u_ro) = vec3f((0.68f + u_sway), 1.24f, 2.22f);
(*u_ta) = vec3f((-0.02f), 0.43f, 0.0f);
(*u_focal) = 2.65f;
}
}
}
fn u_renderSample(st__a0: vec2f, st__a1: f32) -> vec3f {
var u_offset: vec2f = st__a0;
var u_fwHint: f32 = st__a1;
var u_ro: vec3f;
var u_ta: vec3f;
var u_focal: f32;
var st__t8: vec3f = u_ro;
var st__t9: vec3f = u_ta;
var st__t10: f32 = u_focal;
u_getCamera(&st__t8, &st__t9, &st__t10);
u_ro = st__t8;
u_ta = st__t9;
u_focal = st__t10;
var u_fwd: vec3f = u_safeNorm((u_ta - u_ro));
var u_right: vec3f = u_safeNorm(cross(u_fwd, vec3f(0.0f, 1.0f, 0.0f)));
var u_up: vec3f = cross(u_right, u_fwd);
var u_minRes: f32 = max(1.0f, min(((u_iResolution).xy).y, (((u_iResolution).xy).x * 0.75f)));
var u_uv: vec2f = (((2.0f * ((st__fragCoord).xy + u_offset)) - (u_iResolution).xy) / u_minRes);
var u_rd: vec3f = u_safeNorm((((u_focal * u_fwd) + ((u_uv).x * u_right)) + ((u_uv).y * u_up)));
var u_floorT: f32 = select(u_FAR, min(u_FAR, ((-(u_ro).y) / (u_rd).y)), ((u_rd).y < (-0.001f)));
var u_t: f32 = u_trace(u_ro, u_rd, u_floorT);
if ((u_t > 0.0f)) {
{
var u_p: vec3f = (u_ro + (u_rd * u_t));
var u_pxSize: f32 = (u_t / ((u_focal * 0.5f) * u_minRes));
var u_n: vec3f = u_calcNormal(u_p, min(max((u_pxSize * 0.75f), 0.00045f), 0.0018f));
return u_shadeTerracotta(u_p, u_n, u_rd, u_pxSize, u_fwHint);
}
}
if ((u_floorT >= u_FAR)) {
{
return (u_studioSky(u_rd, vec3f(0.0f), 0.78f) * 0.24f);
}
}
var u_fp: vec3f = (u_ro + (u_rd * u_floorT));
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
var u_sh: f32 = u_softShadow((u_fp + vec3f(0.0f, 0.004f, 0.0f)), u_keyDir, 2.8f, 5.0f);
var u_dBase: f32 = u_vesselBodySDF(vec3f((u_fp).x, 0.02f, (u_fp).z));
var u_contactAO: f32 = mix(0.24f, 1.0f, st__smoothstep_f32((-0.01f), 0.22f, u_dBase));
var u_wetRing: f32 = (u_sat(u_uOpen) * (1.0f - st__smoothstep_f32(0.0f, ((0.14f * u_sat(u_uOpen)) + 0.02f), max(u_dBase, 0.0f))));
var u_vig: f32 = (0.44f + (0.62f * exp(((-0.14f) * dot((u_fp).xz, (u_fp).xz)))));
var u_bCol: vec3f = (u_benchColor(u_fp) * mix(1.0f, 0.56f, (u_wetRing * 0.85f)));
var u_nFloor: vec3f = vec3f(0.0f, 1.0f, 0.0f);
var u_floorLit: vec3f = ((u_bCol * u_vig) * (((0.26f * u_contactAO) + ((((0.74f * max((u_keyDir).y, 0.0f)) * u_keyCol) * u_sh) * (0.45f + (0.55f * u_contactAO)))) + (((0.22f * max((u_fillDir).y, 0.0f)) * u_fillCol) * u_contactAO)));
var u_ndv: f32 = u_sat((-(u_rd).y));
var u_floorRough: f32 = mix(0.68f, 0.16f, u_wetRing);
var u_F: f32 = (mix(0.02f, 0.04f, u_wetRing) + (0.16f * u_safePow((1.0f - u_ndv), 4.0f)));
u_floorLit = (u_floorLit + (((((u_F * u_studioSky(reflect(u_rd, u_nFloor), u_fp, u_floorRough)) * mix(0.16f, 0.55f, u_wetRing)) * u_sh) * u_contactAO) * u_vig));
var u_fog: f32 = st__smoothstep_f32(3.8f, 13.5f, u_floorT);
var u_bgCol: vec3f = select(vec3f(0.088f, 0.088f, 0.092f), vec3f(0.115f), (u_uLightMode == 1i));
return mix(max(vec3f(0.0f), u_floorLit), u_bgCol, vec3f(u_fog));
}
fn u_main() {
var u_screenUV: vec2f = ((st__fragCoord).xy / max((u_iResolution).xy, vec2f(1.0f)));
var u_fwHint: f32 = (length(fwidth(u_screenUV)) * 1.4f);
var u_c0: vec3f = u_renderSample(vec2f((-0.24f), 0.18f), u_fwHint);
var u_c1: vec3f = u_renderSample(vec2f(0.24f, (-0.18f)), u_fwHint);
var u_linear: vec3f = max(vec3f(0.0f), (0.5f * (u_c0 + u_c1)));
var u_mapped: vec3f = u_acesFilm((u_linear * 0.96f));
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
