// Ported from ceramics/lib/04_translucent_bone_china_backlit.glsl with glsl-to-wgsl (naga-backed)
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
const u_PI: f32 = 3.14159265f;
const u_FAR: f32 = 18.0f;
const u_MAT_PORCELAIN_OUT: f32 = 1.0f;
const u_MAT_PORCELAIN_IN: f32 = 2.0f;
const u_MAT_BISQUE_FOOT: f32 = 3.0f;
const u_VESSEL_H: f32 = 0.92f;
struct st__Out {
  @location(0) u_fragColor: vec4f,
}
fn st__smoothstep_f32(a: f32, b: f32, x: f32) -> f32 { let up = select(x >= a, x <= a, (bitcast<u32>(b) & ~bitcast<u32>(a) & u32(0x80000000u)) != u32(0u)); let t = select(clamp((x - a) / (b - a), f32(0.0f), f32(1.0f)), select(f32(0.0f), f32(1.0f), up), a == b); return t * t * (3.0f - 2.0f * t); }
fn st__mod_f32(x: f32, y: f32) -> f32 { return x - y * floor(x / y); }
fn u_sq(st__a0: f32) -> f32 {
var u_x: f32 = st__a0;
return (u_x * u_x);
}
fn u_sat(st__a0: f32) -> f32 {
var u_x: f32 = st__a0;
return min(max(u_x, 0.0f), 1.0f);
}
fn u_safePow(st__a0: f32, st__a1: f32) -> f32 {
var u_x: f32 = st__a0;
var u_e: f32 = st__a1;
return pow(max(u_x, 0.0f), u_e);
}
fn u_safeNorm(st__a0: vec3f) -> vec3f {
var u_v: vec3f = st__a0;
return (u_v * inverseSqrt(max(dot(u_v, u_v), 1e-12f)));
}
fn u_smin(st__a0: f32, st__a1: f32, st__a2: f32) -> f32 {
var u_a: f32 = st__a0;
var u_b: f32 = st__a1;
var u_k: f32 = st__a2;
var u_h: f32 = (max((u_k - abs((u_a - u_b))), 0.0f) / max(u_k, 1e-6f));
return (min(u_a, u_b) - (((u_h * u_h) * u_k) * 0.25f));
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
var u_k: vec3u = vec3u(vec3i(floor(u_p)));
var u_v: u32 = ((((u_k).x * 2246822519u) ^ ((u_k).y * 3266489917u)) ^ ((u_k).z * 668265263u));
u_v = ((u_v ^ (u_v >> 13u)) * 2246822519u);
return (f32((u_v >> 8u)) / 16777216.0f);
}
fn u_vnoise2(st__a0: vec2f) -> f32 {
var u_p: vec2f = st__a0;
var u_i: vec2f = floor(u_p);
var u_f: vec2f = (u_p - u_i);
var u_u: vec2f = ((u_f * u_f) * (3.0f - (2.0f * u_f)));
return mix(mix(u_hash21(u_i), u_hash21((u_i + vec2f(1.0f, 0.0f))), (u_u).x), mix(u_hash21((u_i + vec2f(0.0f, 1.0f))), u_hash21((u_i + vec2f(1.0f, 1.0f))), (u_u).x), (u_u).y);
}
fn u_fbm2(st__a0: vec2f) -> f32 {
var u_p: vec2f = st__a0;
var u_s: f32 = 0.0f;
var u_a: f32 = 0.52f;
var u_m: mat2x2f = mat2x2f(0.80f, 0.60f, (-0.60f), 0.80f);
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 4i))) { break; }
{
{
u_s = (u_s + (u_a * u_vnoise2(u_p)));
u_p = (((u_m * u_p) * 2.02f) + vec2f(11.4f, (-8.3f)));
u_a = (u_a * 0.48f);
}
}
continuing {
u_i = (u_i + 1i);
}
}
}
return u_s;
}
fn u_vesselOuterRadius(st__a0: f32) -> f32 {
var u_y: f32 = st__a0;
var u_t: f32 = u_sat((u_y / u_VESSEL_H));
var u_r: f32 = ((0.305f + (0.185f * sin((u_t * 2.18f)))) + (0.028f * st__smoothstep_f32(0.66f, 1.0f, u_t)));
u_r = (u_r - (0.016f * exp((-u_sq(((u_t - 0.065f) / 0.045f))))));
return u_r;
}
fn u_vesselBaseThickness(st__a0: f32) -> f32 {
var u_y: f32 = st__a0;
var u_t: f32 = u_sat((u_y / u_VESSEL_H));
return mix(0.048f, 0.024f, st__smoothstep_f32(0.08f, 0.96f, u_t));
}
fn u_reliefOffset(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_ang: f32 = atan2((u_p).x, ((u_p).z + 1e-7f));
var u_tY: f32 = u_sat(((u_p).y / u_VESSEL_H));
var u_lowerFluteMask: f32 = (st__smoothstep_f32(0.055f, 0.13f, u_tY) * (1.0f - st__smoothstep_f32(0.24f, 0.35f, u_tY)));
var u_upperFluteMask: f32 = (st__smoothstep_f32(0.79f, 0.85f, u_tY) * (1.0f - st__smoothstep_f32(0.93f, 0.98f, u_tY)));
var u_fluteWave: f32 = cos((u_ang * 24.0f));
var u_scallop: f32 = (u_safePow((0.5f + (0.5f * u_fluteWave)), 1.6f) - 0.45f);
var u_dFlute: f32 = ((0.0085f * u_scallop) * (u_lowerFluteMask + (0.65f * u_upperFluteMask)));
var u_bandMask: f32 = (st__smoothstep_f32(0.20f, 0.25f, u_tY) * (1.0f - st__smoothstep_f32(0.79f, 0.84f, u_tY)));
if ((u_bandMask <= 0.001f)) {
return u_dFlute;
}
var u_panelSpan: f32 = (0.5f * u_PI);
var u_localAng: f32 = (st__mod_f32((u_ang + (0.25f * u_PI)), u_panelSpan) - (0.25f * u_PI));
var u_u: f32 = (u_localAng / (0.25f * u_PI));
var u_v: f32 = ((u_tY - 0.52f) / 0.30f);
var u_au: f32 = abs(u_u);
var u_topMold: f32 = exp((-u_sq(((u_v - 0.90f) / 0.065f))));
var u_botMold: f32 = exp((-u_sq(((u_v + 0.90f) / 0.065f))));
var u_moldings: f32 = (0.0062f * (u_topMold + u_botMold));
var u_archW: f32 = (0.84f * (1.0f - (0.32f * u_sq(max((u_v + 0.10f), 0.0f)))));
var u_archDist: f32 = (u_au - u_archW);
var u_inArch: f32 = ((st__smoothstep_f32(0.08f, (-0.06f), u_archDist) * st__smoothstep_f32((-0.88f), (-0.78f), u_v)) * (1.0f - st__smoothstep_f32(0.78f, 0.88f, u_v)));
var u_archRib: f32 = ((exp((-u_sq((u_archDist / 0.055f)))) * st__smoothstep_f32((-0.90f), (-0.82f), u_v)) * (1.0f - st__smoothstep_f32(0.82f, 0.90f, u_v)));
var u_spUV: vec2f = vec2f((u_au - 0.80f), (u_v - 0.58f));
var u_diamondD: f32 = ((abs((u_spUV).x) * 1.4f) + (abs((u_spUV).y) * 1.1f));
var u_spandrelCarve: f32 = (st__smoothstep_f32(0.24f, 0.06f, u_diamondD) * st__smoothstep_f32((-0.02f), 0.08f, u_archDist));
var u_spandrelRim: f32 = (exp((-u_sq(((u_diamondD - 0.22f) / 0.045f)))) * st__smoothstep_f32((-0.02f), 0.08f, u_archDist));
var u_fieldCarve: f32 = ((-0.0042f) * u_inArch);
var u_pC: vec2f = vec2f((u_u / 0.22f), ((u_v - 0.24f) / 0.38f));
var u_cShape: f32 = length(vec2f(((u_pC).x / max(0.35f, (1.0f - (0.42f * max((u_pC).y, 0.0f))))), (u_pC).y));
var u_cPetalCarve: f32 = st__smoothstep_f32(1.02f, 0.72f, u_cShape);
var u_cPetalVein: f32 = ((exp((-u_sq((u_u / 0.026f)))) * st__smoothstep_f32((-0.14f), 0.02f, u_v)) * (1.0f - st__smoothstep_f32(0.42f, 0.58f, u_v)));
var u_cPetalRim: f32 = exp((-u_sq(((u_cShape - 0.96f) / 0.095f))));
var u_qS: vec2f = vec2f((u_au - 0.26f), (u_v - 0.14f));
var u_cs: f32 = cos(0.46f);
var u_sn: f32 = sin(0.46f);
var u_pS: vec2f = vec2f(((u_cs * (u_qS).x) - (u_sn * (u_qS).y)), ((u_sn * (u_qS).x) + (u_cs * (u_qS).y)));
u_pS = (u_pS / vec2f(0.19f, 0.34f));
var u_sShape: f32 = length(vec2f(((u_pS).x / max(0.38f, (1.0f - (0.38f * max((u_pS).y, 0.0f))))), (u_pS).y));
var u_sPetalCarve: f32 = st__smoothstep_f32(1.02f, 0.70f, u_sShape);
var u_sPetalVein: f32 = ((exp((-u_sq(((u_pS).x / 0.14f)))) * st__smoothstep_f32((-0.85f), (-0.5f), (u_pS).y)) * (1.0f - st__smoothstep_f32(0.60f, 0.90f, (u_pS).y)));
var u_sPetalRim: f32 = exp((-u_sq(((u_sShape - 0.96f) / 0.10f))));
var u_qL: vec2f = vec2f((u_au - 0.34f), (u_v + 0.42f));
var u_cl: f32 = cos(0.95f);
var u_sl: f32 = sin(0.95f);
var u_pL: vec2f = vec2f(((u_cl * (u_qL).x) - (u_sl * (u_qL).y)), ((u_sl * (u_qL).x) + (u_cl * (u_qL).y)));
u_pL.x = (u_pL.x - (0.06f * u_sq(((u_pL).y / 0.28f))));
u_pL = (u_pL / vec2f(0.14f, 0.32f));
var u_lShape: f32 = length(u_pL);
var u_leafCarve: f32 = st__smoothstep_f32(1.00f, 0.66f, u_lShape);
var u_leafVein: f32 = ((exp((-u_sq(((u_pL).x / 0.15f)))) * st__smoothstep_f32((-0.90f), (-0.55f), (u_pL).y)) * (1.0f - st__smoothstep_f32(0.60f, 0.92f, (u_pL).y)));
var u_latVein: f32 = (((0.5f + (0.5f * cos(((((u_pL).y * 5.5f) - (abs((u_pL).x) * 3.8f)) * u_PI)))) * u_leafCarve) * st__smoothstep_f32(0.10f, 0.28f, abs((u_pL).x)));
var u_stem: f32 = ((exp((-u_sq((u_u / 0.032f)))) * st__smoothstep_f32((-0.84f), (-0.74f), u_v)) * (1.0f - st__smoothstep_f32((-0.14f), (-0.04f), u_v)));
var u_calyx: f32 = exp((-u_sq(length(vec2f((u_u / 0.09f), ((u_v + 0.16f) / 0.07f))))));
var u_deepCarve: f32 = max(max(u_cPetalCarve, (u_sPetalCarve * 0.92f)), max((u_leafCarve * 0.88f), (u_spandrelCarve * 0.90f)));
var u_raisedBot: f32 = max(max(u_cPetalVein, (u_sPetalVein * 0.85f)), max((u_leafVein * 0.85f), max(u_stem, u_calyx)));
var u_raisedRim: f32 = max(max(u_cPetalRim, (u_sPetalRim * 0.85f)), max(u_archRib, (u_spandrelRim * 0.80f)));
var u_litho: f32 = ((((((u_fieldCarve - ((0.0115f * u_deepCarve) * u_inArch)) - (0.0095f * u_spandrelCarve)) + ((0.0068f * u_raisedBot) * u_inArch)) + (0.0052f * u_raisedRim)) + ((0.0020f * u_latVein) * u_inArch)) + u_moldings);
return (u_dFlute + (u_litho * u_bandMask));
}
fn u_localWallThickness(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_baseT: f32 = u_vesselBaseThickness((u_p).y);
var u_rel: f32 = u_reliefOffset(u_p);
var u_minWall: f32 = 0.012f;
var u_effRel: f32 = max(u_rel, (u_minWall - u_baseT));
var u_floorThick: f32 = (0.055f * (1.0f - st__smoothstep_f32(0.04f, 0.13f, (u_p).y)));
return min(max(((u_baseT + u_effRel) + u_floorThick), u_minWall), 0.11f);
}
fn u_mapDist(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_bp: vec3f = (abs((u_p - vec3f(0.0f, 0.46f, 0.0f))) - vec3f(0.62f, 0.52f, 0.62f));
var u_boxLB: f32 = (length(max(u_bp, vec3f(0.0f))) + min(max((u_bp).x, max((u_bp).y, (u_bp).z)), 0.0f));
if ((u_boxLB > 0.22f)) {
return u_boxLB;
}
var u_r: f32 = length((u_p).xz);
var u_rOut: f32 = u_vesselOuterRadius((u_p).y);
var u_baseT: f32 = u_vesselBaseThickness((u_p).y);
var u_rel: f32 = u_reliefOffset(u_p);
var u_effRel: f32 = max(u_rel, (0.012f - u_baseT));
var u_dOuter: f32 = (u_r - (u_rOut + u_effRel));
var u_rIn: f32 = (u_rOut - u_baseT);
var u_dInnerRad: f32 = (u_r - u_rIn);
var u_dInnerFloor: f32 = (0.068f - (u_p).y);
var u_dCav: f32 = u_smax(u_dInnerRad, u_dInnerFloor, 0.032f);
var u_dTop: f32 = ((u_p).y - u_VESSEL_H);
var u_dBot: f32 = (-(u_p).y);
var u_dSolid: f32 = u_smax(u_dOuter, max(u_dTop, u_dBot), 0.008f);
var u_dCup: f32 = u_smax(u_dSolid, (-u_dCav), 0.0038f);
var u_dFootRecess: f32 = max((u_r - 0.235f), ((u_p).y - 0.022f));
u_dCup = u_smax(u_dCup, (-u_dFootRecess), 0.006f);
return (u_dCup * 0.74f);
}
fn u_classifyMat(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_r: f32 = length((u_p).xz);
if ((((u_p).y < 0.034f) & (u_r > 0.22f))) {
return u_MAT_BISQUE_FOOT;
}
var u_rOut: f32 = u_vesselOuterRadius((u_p).y);
var u_baseT: f32 = u_vesselBaseThickness((u_p).y);
var u_effRel: f32 = max(u_reliefOffset(u_p), (0.012f - u_baseT));
var u_dOutAbs: f32 = abs((u_r - (u_rOut + u_effRel)));
var u_dInAbs: f32 = min(abs((u_r - (u_rOut - u_baseT))), abs(((u_p).y - 0.068f)));
if ((((u_p).y > 0.055f) & (u_dInAbs < u_dOutAbs))) {
return u_MAT_PORCELAIN_IN;
}
return u_MAT_PORCELAIN_OUT;
}
fn u_calcNormal(st__a0: vec3f) -> vec3f {
var u_p: vec3f = st__a0;
const u_e: f32 = 0.0010f;
var u_k: vec2f = vec2f(1.0f, (-1.0f));
return u_safeNorm((((((u_k).xyy * u_mapDist((u_p + ((u_k).xyy * u_e)))) + ((u_k).yyx * u_mapDist((u_p + ((u_k).yyx * u_e))))) + ((u_k).yxy * u_mapDist((u_p + ((u_k).yxy * u_e))))) + ((u_k).xxx * u_mapDist((u_p + ((u_k).xxx * u_e))))));
}
fn u_traceScene(st__a0: vec3f, st__a1: vec3f, st__a2: f32) -> f32 {
var u_ro: vec3f = st__a0;
var u_rd: vec3f = st__a1;
var u_tMax: f32 = st__a2;
var u_t: f32 = 0.004f;
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 185i))) { break; }
{
{
var u_d: f32 = u_mapDist((u_ro + (u_rd * u_t)));
if ((u_d < 0.00042f)) {
return u_t;
}
u_t = (u_t + max(0.00040f, (u_d * 0.86f)));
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
return (-1.0f);
}
fn u_calcSoftShadow(st__a0: vec3f, st__a1: vec3f, st__a2: f32) -> f32 {
var u_ro: vec3f = st__a0;
var u_rd: vec3f = st__a1;
var u_tMax: f32 = st__a2;
var u_res: f32 = 1.0f;
var u_t: f32 = 0.012f;
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 36i))) { break; }
{
{
var u_h: f32 = u_mapDist((u_ro + (u_rd * u_t)));
u_res = min(u_res, min(max(((6.0f * u_h) / max(u_t, 0.01f)), 0.06f), 1.0f));
if ((u_res < 0.065f)) {
break;
}
u_t = (u_t + min(max((u_h * 0.85f), 0.009f), 0.16f));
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
var u_h: f32 = (0.015f * f32((u_i * u_i)));
var u_d: f32 = u_mapDist((u_p + (u_n * u_h)));
u_occ = (u_occ + (max(0.0f, (u_h - u_d)) * u_sca));
u_sca = (u_sca * 0.65f);
}
}
continuing {
u_i = (u_i + 1i);
}
}
}
return min(max((1.0f - (2.6f * u_occ)), 0.18f), 1.0f);
}
fn u_benchContactShadow(st__a0: vec3f, st__a1: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_lDir: vec3f = st__a1;
var u_r: f32 = length((u_p).xz);
var u_baseContact: f32 = st__smoothstep_f32(0.28f, 0.44f, u_r);
var u_raySh: f32 = u_calcSoftShadow((u_p + vec3f(0.0f, 0.008f, 0.0f)), u_lDir, 3.2f);
return mix(0.18f, 1.0f, (((0.38f * u_baseContact) + 0.62f) * (0.28f + (0.72f * u_raySh))));
}
fn u_studioEnv(st__a0: vec3f, st__a1: vec3f, st__a2: f32) -> vec3f {
var u_d: vec3f = st__a0;
var u_p: vec3f = st__a1;
var u_rough: f32 = st__a2;
var u_bg: vec3f = mix(vec3f(0.026f, 0.028f, 0.034f), vec3f(0.16f, 0.18f, 0.21f), vec3f(st__smoothstep_f32((-0.22f), 0.78f, (u_d).y)));
var u_a: vec3f = u_safeNorm((u_d + vec3f((0.06f * (u_p).x), (0.03f * (u_p).y), (0.06f * (u_p).z))));
var u_uv: vec2f = ((u_a).xz / max(0.14f, (u_a).y));
var u_blur: f32 = (0.055f + (u_rough * 0.84f));
var u_keyBox: f32 = (1.0f - st__smoothstep_f32((-u_blur), u_blur, max((abs(((u_uv).x + 0.56f)) - 0.52f), (abs(((u_uv).y + 0.22f)) - 0.74f))));
var u_rimStrip: f32 = (1.0f - st__smoothstep_f32((-u_blur), u_blur, max((abs(((u_uv).x - 1.22f)) - 0.16f), (abs(((u_uv).y - 0.14f)) - 1.44f))));
var u_negFlag: f32 = (1.0f - st__smoothstep_f32((-u_blur), u_blur, max((abs(((u_uv).y - 1.35f)) - 0.32f), (abs(((u_uv).x - 0.12f)) - 1.60f))));
var u_above: f32 = st__smoothstep_f32(0.04f, 0.22f, (u_a).y);
var u_az: f32 = atan2((u_a).z, ((u_a).x + 1e-7f));
var u_leftStrip: f32 = ((exp((-u_sq(((u_az + 1.16f) / (0.11f + (u_rough * 0.48f)))))) * st__smoothstep_f32((-0.32f), 0.04f, (u_a).y)) * (1.0f - st__smoothstep_f32(0.46f, 0.82f, (u_a).y)));
var u_rightStrip: f32 = ((exp((-u_sq(((u_az - 0.64f) / (0.14f + (u_rough * 0.52f)))))) * st__smoothstep_f32((-0.26f), 0.08f, (u_a).y)) * (1.0f - st__smoothstep_f32(0.48f, 0.84f, (u_a).y)));
var u_backPanel: f32 = ((exp((-u_sq(((u_az - 2.62f) / (0.28f + (u_rough * 0.56f)))))) * st__smoothstep_f32((-0.18f), 0.10f, (u_a).y)) * (1.0f - st__smoothstep_f32(0.55f, 0.86f, (u_a).y)));
if ((u_uLightMode == 1i)) {
{
var u_col: vec3f = (u_bg * (1.0f - ((0.82f * u_negFlag) * u_above)));
u_col = (u_col + (u_above * ((vec3f(1.20f) * u_keyBox) + (vec3f(0.86f) * u_rimStrip))));
u_col = (u_col + ((vec3f(0.84f) * u_leftStrip) + (vec3f(0.58f) * u_rightStrip)));
return vec3f(dot(u_col, vec3f(0.299f, 0.587f, 0.114f)));
}
}
if ((u_uLightMode == 2i)) {
{
var u_col: vec3f = ((u_bg * 0.48f) * (1.0f - ((0.86f * u_negFlag) * u_above)));
u_col = (u_col + ((vec3f(2.70f, 2.40f, 2.02f) * u_leftStrip) + (vec3f(0.62f, 0.76f, 0.94f) * u_rightStrip)));
u_col = (u_col + ((u_above * vec3f(0.36f, 0.40f, 0.46f)) * u_keyBox));
return u_col;
}
}
if ((u_uLightMode == 3i)) {
{
var u_col: vec3f = ((u_bg * 0.34f) * (1.0f - ((0.78f * u_negFlag) * u_above)));
u_col = (u_col + ((vec3f(3.20f, 2.60f, 1.92f) * u_backPanel) + (vec3f(0.68f, 0.80f, 1.00f) * u_rightStrip)));
u_col = (u_col + (u_above * ((vec3f(0.28f, 0.32f, 0.38f) * u_keyBox) + (vec3f(1.85f, 1.62f, 1.32f) * u_rimStrip))));
return u_col;
}
}
var u_col: vec3f = (u_bg * (1.0f - ((0.86f * u_negFlag) * u_above)));
u_col = (u_col + (u_above * ((vec3f(1.32f, 1.28f, 1.24f) * u_keyBox) + (vec3f(0.92f, 1.08f, 1.34f) * u_rimStrip))));
u_col = (u_col + ((vec3f(1.06f, 1.02f, 0.98f) * u_leftStrip) + (vec3f(0.68f, 0.78f, 0.92f) * u_rightStrip)));
u_col = (u_col + (vec3f(0.88f, 0.74f, 0.56f) * u_backPanel));
return u_col;
}
fn u_ggxSpec(st__a0: vec3f, st__a1: vec3f, st__a2: vec3f, st__a3: f32) -> f32 {
var u_n: vec3f = st__a0;
var u_v: vec3f = st__a1;
var u_l: vec3f = st__a2;
var u_rough: f32 = st__a3;
var u_h: vec3f = u_safeNorm((u_v + u_l));
var u_ndl: f32 = max(dot(u_n, u_l), 0.0f);
var u_ndv: f32 = max(dot(u_n, u_v), 0.01f);
var u_ndh: f32 = max(dot(u_n, u_h), 0.0f);
var u_a2: f32 = max(0.0012f, u_sq(u_sq(u_rough)));
var u_denom: f32 = (u_PI * u_sq((((u_ndh * u_ndh) * (u_a2 - 1.0f)) + 1.0f)));
return min(6.0f, (((u_a2 / max(u_denom, 1e-5f)) * u_ndl) / ((4.0f * (u_ndl + 0.12f)) * (u_ndv + 0.12f))));
}
fn u_glazeMicroHeight(st__a0: vec3f, st__a1: f32) -> f32 {
var u_p: vec3f = st__a0;
var u_fw: f32 = st__a1;
var u_ang: f32 = atan2((u_p).x, ((u_p).z + 1e-7f));
var u_f1: f32 = (1.0f - st__smoothstep_f32(0.16f, 0.90f, (u_fw * 140.0f)));
var u_wheel: f32 = ((sin((((u_p).y * 195.0f) + (1.4f * sin((u_ang * 3.0f))))) * 0.45f) * u_f1);
var u_f2: f32 = (1.0f - st__smoothstep_f32(0.12f, 0.72f, (u_fw * 240.0f)));
var u_peel: f32 = (((u_vnoise2(vec2f((u_ang * 42.0f), ((u_p).y * 78.0f))) - 0.5f) * 0.42f) * u_f2);
return (u_wheel + u_peel);
}
fn u_perturbPorcelainNormal(st__a0: vec3f, st__a1: vec3f, st__a2: f32, st__a3: f32) -> vec3f {
var u_p: vec3f = st__a0;
var u_n: vec3f = st__a1;
var u_rayT: f32 = st__a2;
var u_focal: f32 = st__a3;
var u_fwRaw: f32 = min(length(fwidth((u_p).xy)), 0.06f);
var u_fw: f32 = max(u_fwRaw, (u_rayT / max((u_focal * min(((u_iResolution).xy).x, ((u_iResolution).xy).y)), 1.0f)));
var u_eps: f32 = max(0.0011f, (u_fw * 0.65f));
var u_h0: f32 = u_glazeMicroHeight(u_p, u_fw);
var u_hx: f32 = u_glazeMicroHeight((u_p + vec3f(u_eps, 0.0f, 0.0f)), u_fw);
var u_hy: f32 = u_glazeMicroHeight((u_p + vec3f(0.0f, u_eps, 0.0f)), u_fw);
var u_hz: f32 = u_glazeMicroHeight((u_p + vec3f(0.0f, 0.0f, u_eps)), u_fw);
var u_grad: vec3f = (vec3f(((u_hx - u_h0) / u_eps), ((u_hy - u_h0) / u_eps), ((u_hz - u_h0) / u_eps)) * 0.00028f);
u_grad = (u_grad - (u_n * dot(u_grad, u_n)));
return u_safeNorm((u_n - u_grad));
}
fn u_getLights(st__a0: vec3f, u_lKey: ptr<function, vec3f>, u_keyCol: ptr<function, vec3f>, u_lFill: ptr<function, vec3f>, u_fillCol: ptr<function, vec3f>, u_lRim: ptr<function, vec3f>, u_rimCol: ptr<function, vec3f>) {
var u_p: vec3f = st__a0;
if ((u_uLightMode == 1i)) {
{
(*u_lKey) = u_safeNorm((vec3f((-2.1f), 3.6f, 2.4f) - (0.16f * u_p)));
(*u_keyCol) = vec3f(0.86f);
(*u_lFill) = u_safeNorm(vec3f(2.8f, 1.8f, 1.4f));
(*u_fillCol) = vec3f(0.24f);
(*u_lRim) = u_safeNorm(vec3f(0.5f, 2.0f, (-3.2f)));
(*u_rimCol) = vec3f(0.28f);
}
} else {
if ((u_uLightMode == 2i)) {
{
(*u_lKey) = u_safeNorm((vec3f((-3.8f), 1.05f, 0.85f) - (0.12f * u_p)));
(*u_keyCol) = vec3f(1.68f, 1.54f, 1.38f);
(*u_lFill) = u_safeNorm(vec3f(2.6f, 1.5f, 1.9f));
(*u_fillCol) = vec3f(0.18f, 0.22f, 0.28f);
(*u_lRim) = u_safeNorm(vec3f(1.2f, 1.3f, (-2.6f)));
(*u_rimCol) = vec3f(0.42f, 0.48f, 0.58f);
}
} else {
if ((u_uLightMode == 3i)) {
{
(*u_lKey) = u_safeNorm((vec3f(0.12f, 1.30f, (-3.6f)) - (0.14f * u_p)));
(*u_keyCol) = vec3f(2.10f, 1.66f, 1.18f);
(*u_lFill) = u_safeNorm(vec3f((-2.0f), 2.2f, 2.7f));
(*u_fillCol) = vec3f(0.22f, 0.28f, 0.36f);
(*u_lRim) = u_safeNorm(vec3f(2.2f, 1.6f, (-1.9f)));
(*u_rimCol) = vec3f(0.86f, 0.74f, 0.58f);
}
} else {
{
(*u_lKey) = u_safeNorm((vec3f((-2.2f), 3.2f, 2.2f) - (0.16f * u_p)));
(*u_keyCol) = vec3f(0.76f, 0.74f, 0.72f);
(*u_lFill) = u_safeNorm((vec3f(2.7f, 1.8f, 1.2f) - (0.14f * u_p)));
(*u_fillCol) = vec3f(0.18f, 0.22f, 0.29f);
(*u_lRim) = u_safeNorm(vec3f(0.45f, 1.85f, (-3.2f)));
(*u_rimCol) = vec3f(0.48f, 0.50f, 0.56f);
}
}
}
}
}
fn u_shadeObject(st__a0: vec3f, st__a1: vec3f, st__a2: vec3f, st__a3: f32, st__a4: f32, st__a5: f32) -> vec3f {
var u_p: vec3f = st__a0;
var u_n: vec3f = st__a1;
var u_rd: vec3f = st__a2;
var u_matId: f32 = st__a3;
var u_rayT: f32 = st__a4;
var u_focal: f32 = st__a5;
var u_v: vec3f = (-u_rd);
var u_lKey: vec3f;
var u_keyCol: vec3f;
var u_lFill: vec3f;
var u_fillCol: vec3f;
var u_lRim: vec3f;
var u_rimCol: vec3f;
var st__t0: vec3f = u_lKey;
var st__t1: vec3f = u_keyCol;
var st__t2: vec3f = u_lFill;
var st__t3: vec3f = u_fillCol;
var st__t4: vec3f = u_lRim;
var st__t5: vec3f = u_rimCol;
u_getLights(u_p, &st__t0, &st__t1, &st__t2, &st__t3, &st__t4, &st__t5);
u_lKey = st__t0;
u_keyCol = st__t1;
u_lFill = st__t2;
u_fillCol = st__t3;
u_lRim = st__t4;
u_rimCol = st__t5;
var u_shKey: f32 = u_calcSoftShadow((u_p + (u_n * 0.004f)), u_lKey, 2.8f);
var u_ao: f32 = u_calcAO(u_p, u_n);
var u_Ns: vec3f = u_n;
var u_albedo: vec3f = vec3f(0.88f, 0.85f, 0.80f);
var u_roughBase: f32 = 0.20f;
var u_roughCoat: f32 = 0.052f;
var u_coatWeight: f32 = 0.78f;
var u_f0: f32 = 0.046f;
if ((u_matId == u_MAT_BISQUE_FOOT)) {
{
var u_grain: f32 = (u_hash31((u_p * 320.0f)) - 0.5f);
u_albedo = (vec3f(0.64f, 0.61f, 0.56f) * (1.0f + (0.03f * u_grain)));
u_roughBase = 0.66f;
u_coatWeight = 0.04f;
u_f0 = 0.032f;
}
} else {
{
u_Ns = u_perturbPorcelainNormal(u_p, u_n, u_rayT, u_focal);
var u_glazeVar: f32 = u_fbm2(vec2f((atan2((u_p).x, ((u_p).z + 1e-7f)) * 4.0f), ((u_p).y * 8.0f)));
u_albedo = mix(vec3f(0.66f, 0.63f, 0.58f), vec3f(0.75f, 0.72f, 0.67f), vec3f(u_glazeVar));
if ((u_matId == u_MAT_PORCELAIN_IN)) {
{
u_roughCoat = 0.046f;
u_coatWeight = 0.85f;
}
}
}
}
if ((u_uLightMode == 1i)) {
{
var u_lum: f32 = dot(u_albedo, vec3f(0.299f, 0.587f, 0.114f));
u_albedo = vec3f(mix(0.36f, 0.50f, u_sat(u_lum)));
}
}
var u_ndlKey: f32 = max(dot(u_Ns, u_lKey), 0.0f);
var u_ndlFill: f32 = max(dot(u_Ns, u_lFill), 0.0f);
var u_ndlRim: f32 = max(dot(u_Ns, u_lRim), 0.0f);
var u_diff: vec3f = (u_albedo * ((((u_keyCol * (u_ndlKey * u_shKey)) + (u_fillCol * (0.42f + (0.58f * u_ndlFill)))) + (u_rimCol * (0.42f * u_ndlRim))) + (vec3f(0.06f, 0.065f, 0.075f) * (0.55f + (0.45f * (u_Ns).y)))));
var u_op: f32 = st__smoothstep_f32(0.0f, 1.0f, u_sat(u_uOpen));
var u_modeBackScale: f32 = 1.0f;
if ((u_uLightMode == 1i)) {
u_modeBackScale = 0.14f;
} else {
if ((u_uLightMode == 2i)) {
u_modeBackScale = 0.28f;
} else {
if ((u_uLightMode == 3i)) {
u_modeBackScale = 1.65f;
}
}
}
var u_backIntensity: f32 = (mix(0.62f, 2.05f, u_op) * u_modeBackScale);
var u_thick: f32 = u_localWallThickness(u_p);
var u_sigmaT: vec3f = select(vec3f(44.0f, 78.0f, 132.0f), vec3f(52.0f), (u_uLightMode == 1i));
var u_beerLambert: vec3f = exp(((-u_thick) * u_sigmaT));
var u_innerLightPos: vec3f = vec3f(0.0f, 0.48f, (-0.02f));
var u_toInner: vec3f = (u_innerLightPos - u_p);
var u_innerDist2: f32 = dot(u_toInner, u_toInner);
var u_innerDir: vec3f = (u_toInner * inverseSqrt(max(u_innerDist2, 1e-6f)));
var u_innerAtten: f32 = (1.0f / (0.68f + (1.85f * u_innerDist2)));
var u_warmBulb: vec3f = select(vec3f(1.22f, 0.80f, 0.42f), vec3f(0.85f), (u_uLightMode == 1i));
var u_sssGlow: vec3f = vec3f(0.0f);
if ((u_matId == u_MAT_PORCELAIN_OUT)) {
{
var u_throughWall: f32 = (0.42f + (0.58f * u_sat(dot((-u_Ns), u_innerDir))));
var u_rearDir: vec3f = u_safeNorm(vec3f(0.0f, 0.35f, (-1.0f)));
var u_rearWrap: f32 = (0.32f + (0.68f * u_sat(dot((-u_rearDir), u_v))));
var u_rimThin: f32 = st__smoothstep_f32(0.76f, 0.92f, (u_p).y);
u_sssGlow = (((u_warmBulb * u_beerLambert) * u_backIntensity) * (((1.15f * u_innerAtten) * u_throughWall) + ((0.34f * u_rearWrap) * (0.40f + (0.60f * u_rimThin)))));
var u_innerScatter: vec3f = select(vec3f(1.10f, 0.82f, 0.44f), vec3f(0.30f), (u_uLightMode == 1i));
u_sssGlow = (u_sssGlow + (((((u_innerScatter * u_beerLambert) * u_beerLambert) * u_backIntensity) * 0.55f) * u_innerAtten));
}
} else {
if ((u_matId == u_MAT_PORCELAIN_IN)) {
{
var u_ndlInner: f32 = max(dot(u_Ns, u_innerDir), 0.0f);
var u_floorGlow: f32 = (0.45f + (0.55f * st__smoothstep_f32(0.88f, 0.15f, (u_p).y)));
var u_cavityLight: vec3f = ((((u_warmBulb * u_backIntensity) * u_innerAtten) * (0.32f + (0.72f * u_ndlInner))) * u_floorGlow);
u_sssGlow = (((u_albedo * u_cavityLight) * 0.52f) + (((u_warmBulb * u_beerLambert) * u_backIntensity) * 0.25f));
}
} else {
{
u_sssGlow = (((u_warmBulb * u_beerLambert) * u_backIntensity) * 0.12f);
}
}
}
var u_cosI: f32 = u_sat(dot(u_Ns, u_v));
var u_Fbase: f32 = (u_f0 + ((1.0f - u_f0) * u_safePow((1.0f - u_cosI), 5.0f)));
var u_Fcoat: f32 = (0.048f + (0.952f * u_safePow((1.0f - u_cosI), 5.0f)));
var u_refl: vec3f = reflect(u_rd, u_Ns);
var u_envBase: vec3f = u_studioEnv(u_refl, u_p, u_roughBase);
var u_envCoat: vec3f = u_studioEnv(u_refl, u_p, u_roughCoat);
var u_specBaseKey: f32 = u_ggxSpec(u_Ns, u_v, u_lKey, u_roughBase);
var u_specCoatKey: f32 = u_ggxSpec(u_Ns, u_v, u_lKey, u_roughCoat);
var u_specCoatRim: f32 = u_ggxSpec(u_Ns, u_v, u_lRim, u_roughCoat);
var u_specDirect: vec3f = ((((u_Fbase * u_keyCol) * u_specBaseKey) * u_shKey) + ((u_coatWeight * (0.26f + (0.74f * u_Fcoat))) * (((u_keyCol * u_specCoatKey) * u_shKey) + ((u_rimCol * u_specCoatRim) * 0.75f))));
var u_specEnv: vec3f = (((u_Fbase * u_envBase) + (((u_coatWeight * u_Fcoat) * u_envCoat) * 0.86f)) * (0.55f + (0.45f * u_shKey)));
var u_col: vec3f = ((((u_ao * u_diff) + u_sssGlow) + u_specDirect) + (u_specEnv * u_ao));
if ((u_uLightMode == 1i)) {
{
u_col = vec3f(dot(u_col, vec3f(0.299f, 0.587f, 0.114f)));
}
}
return max(u_col, vec3f(0.0f));
}
fn u_shadeBench(st__a0: vec3f, st__a1: vec3f) -> vec3f {
var u_p: vec3f = st__a0;
var u_rd: vec3f = st__a1;
var u_lKey: vec3f;
var u_keyCol: vec3f;
var u_lFill: vec3f;
var u_fillCol: vec3f;
var u_lRim: vec3f;
var u_rimCol: vec3f;
var st__t6: vec3f = u_lKey;
var st__t7: vec3f = u_keyCol;
var st__t8: vec3f = u_lFill;
var st__t9: vec3f = u_fillCol;
var st__t10: vec3f = u_lRim;
var st__t11: vec3f = u_rimCol;
u_getLights(u_p, &st__t6, &st__t7, &st__t8, &st__t9, &st__t10, &st__t11);
u_lKey = st__t6;
u_keyCol = st__t7;
u_lFill = st__t8;
u_fillCol = st__t9;
u_lRim = st__t10;
u_rimCol = st__t11;
var u_grain: f32 = (u_hash31((u_p * 225.0f)) - 0.5f);
var u_base: vec3f = select(vec3f(0.145f, 0.155f, 0.172f), vec3f(0.22f), (u_uLightMode == 1i));
u_base = (u_base * (1.0f + (0.025f * u_grain)));
var u_sh: f32 = u_benchContactShadow(u_p, u_lKey);
var u_pool: f32 = (0.36f + (0.68f * exp(((-0.18f) * dot(((u_p).xz - vec2f((-0.16f), 0.14f)), ((u_p).xz - vec2f((-0.16f), 0.14f)))))));
var u_ndl: f32 = max((u_lKey).y, 0.08f);
var u_diff: vec3f = ((u_base * ((((u_keyCol * u_ndl) * (0.24f + (0.76f * u_sh))) + (u_fillCol * 0.30f)) + vec3f(0.09f))) * u_pool);
var u_op: f32 = st__smoothstep_f32(0.0f, 1.0f, u_sat(u_uOpen));
var u_spillMode: f32 = select(select(1.0f, 1.55f, (u_uLightMode == 3i)), 0.05f, (u_uLightMode == 1i));
var u_r: f32 = length((u_p).xz);
var u_glowRing: f32 = (exp((-u_sq(((u_r - 0.42f) / 0.36f)))) * st__smoothstep_f32(0.26f, 0.38f, u_r));
var u_spillCol: vec3f = select(vec3f(0.42f, 0.21f, 0.065f), vec3f(0.20f), (u_uLightMode == 1i));
u_diff = (u_diff + ((((u_base * u_spillCol) * u_glowRing) * mix(0.65f, 2.15f, u_op)) * u_spillMode));
var u_refl: vec3f = reflect(u_rd, vec3f(0.0f, 1.0f, 0.0f));
var u_F: f32 = (0.024f + (0.976f * u_safePow((1.0f - u_sat((-(u_rd).y))), 5.0f)));
var u_env: vec3f = (((u_studioEnv(u_refl, u_p, 0.60f) * u_F) * 0.34f) * u_sh);
var u_col: vec3f = (u_diff + u_env);
var u_fog: f32 = st__smoothstep_f32(3.0f, 11.0f, length((u_p).xz));
var u_bg: vec3f = select(vec3f(0.052f, 0.058f, 0.070f), vec3f(0.10f), (u_uLightMode == 1i));
u_col = mix(u_col, u_bg, vec3f(u_fog));
if ((u_uLightMode == 1i)) {
{
u_col = vec3f(dot(u_col, vec3f(0.299f, 0.587f, 0.114f)));
}
}
return max(u_col, vec3f(0.0f));
}
fn u_getCamera(u_eye: ptr<function, vec3f>, u_target: ptr<function, vec3f>, u_focal: ptr<function, f32>) {
var u_drift: f32 = select(0.0f, (0.045f * sin((u_iTime * 0.45f))), (u_iTime > 0.0f));
if ((u_uCamMode == 1i)) {
{
(*u_eye) = vec3f((0.16f + (u_drift * 0.35f)), 0.55f, 1.08f);
(*u_target) = vec3f(0.00f, 0.49f, 0.34f);
(*u_focal) = 4.65f;
}
} else {
{
(*u_eye) = vec3f((0.46f + u_drift), 0.94f, 1.98f);
(*u_target) = vec3f(0.00f, 0.43f, 0.00f);
(*u_focal) = 3.05f;
}
}
}
fn u_renderSample(st__a0: vec2f) -> vec3f {
var u_offset: vec2f = st__a0;
var u_eye: vec3f;
var u_target: vec3f;
var u_focal: f32;
var st__t12: vec3f = u_eye;
var st__t13: vec3f = u_target;
var st__t14: f32 = u_focal;
u_getCamera(&st__t12, &st__t13, &st__t14);
u_eye = st__t12;
u_target = st__t13;
u_focal = st__t14;
var u_fwd: vec3f = u_safeNorm((u_target - u_eye));
var u_right: vec3f = u_safeNorm(cross(u_fwd, vec3f(0.0f, 1.0f, 0.0f)));
var u_up: vec3f = cross(u_right, u_fwd);
var u_res: vec2f = max((u_iResolution).xy, vec2f(1.0f));
var u_uv: vec2f = (((2.0f * ((st__fragCoord).xy + u_offset)) - u_res) / max(1.0f, min((u_res).y, ((u_res).x * 0.75f))));
var u_rd: vec3f = u_safeNorm((((u_focal * u_fwd) + ((u_uv).x * u_right)) + ((u_uv).y * u_up)));
var u_benchT: f32 = select(u_FAR, min(u_FAR, ((-(u_eye).y) / (u_rd).y)), ((u_rd).y < (-0.001f)));
var u_hitT: f32 = u_traceScene(u_eye, u_rd, u_benchT);
if ((u_hitT > 0.0f)) {
{
var u_p: vec3f = (u_eye + (u_rd * u_hitT));
var u_n: vec3f = u_calcNormal(u_p);
var u_matId: f32 = u_classifyMat(u_p);
return u_shadeObject(u_p, u_n, u_rd, u_matId, u_hitT, u_focal);
}
}
if ((u_benchT < u_FAR)) {
{
var u_p: vec3f = (u_eye + (u_rd * u_benchT));
return u_shadeBench(u_p, u_rd);
}
}
var u_bgLow: vec3f = select(vec3f(0.052f, 0.058f, 0.070f), vec3f(0.10f), (u_uLightMode == 1i));
var u_bgHigh: vec3f = select(vec3f(0.024f, 0.028f, 0.036f), vec3f(0.05f), (u_uLightMode == 1i));
return mix(u_bgLow, u_bgHigh, vec3f(st__smoothstep_f32(0.0f, 0.45f, (u_rd).y)));
}
fn u_acesToneMap(st__a0: vec3f) -> vec3f {
var u_x: vec3f = st__a0;
u_x = max(u_x, vec3f(0.0f));
const u_a: f32 = 2.51f;
const u_b: f32 = 0.03f;
const u_c: f32 = 2.43f;
const u_d: f32 = 0.59f;
const u_e: f32 = 0.14f;
return min(max(vec3f((((u_x).x * ((u_a * (u_x).x) + u_b)) / max((((u_x).x * ((u_c * (u_x).x) + u_d)) + u_e), 1e-5f)), (((u_x).y * ((u_a * (u_x).y) + u_b)) / max((((u_x).y * ((u_c * (u_x).y) + u_d)) + u_e), 1e-5f)), (((u_x).z * ((u_a * (u_x).z) + u_b)) / max((((u_x).z * ((u_c * (u_x).z) + u_d)) + u_e), 1e-5f))), vec3f(0.0f)), vec3f(1.0f));
}
fn u_main() {
var u_c0: vec3f = u_renderSample(vec2f((-0.24f), 0.18f));
var u_c1: vec3f = u_renderSample(vec2f(0.24f, (-0.18f)));
var u_lin: vec3f = (0.5f * (u_c0 + u_c1));
var u_q: vec2f = (((st__fragCoord).xy / max((u_iResolution).xy, vec2f(1.0f))) - 0.5f);
u_lin = (u_lin * (1.0f - (0.16f * dot(u_q, u_q))));
var u_mapped: vec3f = u_acesToneMap((u_lin * 0.90f));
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
