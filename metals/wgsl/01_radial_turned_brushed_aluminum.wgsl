// Ported from metals/lib/01_radial_turned_brushed_aluminum.glsl with glsl-to-wgsl (naga-backed)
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
const u_TAU: f32 = 6.28318530718f;
struct st__Out {
  @location(0) u_fragColor: vec4f,
}
fn st__smoothstep_f32(a: f32, b: f32, x: f32) -> f32 { let up = select(x >= a, x <= a, (bitcast<u32>(b) & ~bitcast<u32>(a) & u32(0x80000000u)) != u32(0u)); let t = select(clamp((x - a) / (b - a), f32(0.0f), f32(1.0f)), select(f32(0.0f), f32(1.0f), up), a == b); return t * t * (3.0f - 2.0f * t); }
fn st__rt_f32(x: f32) -> f32 { return x; }
fn u_hash11(st__a0: f32) -> f32 {
var u_p: f32 = st__a0;
u_p = fract((u_p * 0.1031f));
u_p = (u_p * (u_p + 33.33f));
u_p = (u_p * (u_p + u_p));
return fract(u_p);
}
fn u_hash12(st__a0: vec2f) -> f32 {
var u_p: vec2f = st__a0;
var u_p3: vec3f = fract(((u_p).xyx * 0.1031f));
u_p3 = (u_p3 + dot(u_p3, ((u_p3).yzx + 33.33f)));
return fract((((u_p3).x + (u_p3).y) * (u_p3).z));
}
fn u_noise1D(st__a0: f32) -> f32 {
var u_x: f32 = st__a0;
var u_i: f32 = floor(u_x);
var u_f: f32 = fract(u_x);
var u_u: f32 = ((u_f * u_f) * (3.0f - (2.0f * u_f)));
return mix(u_hash11(u_i), u_hash11((u_i + 1.0f)), u_u);
}
fn u_noise2D(st__a0: vec2f) -> f32 {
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
fn u_rot2(st__a0: f32) -> mat2x2f {
var u_a: f32 = st__a0;
var u_c: f32 = cos(u_a);
var u_s: f32 = sin(u_a);
return mat2x2f(u_c, (-u_s), u_s, u_c);
}
fn u_mapHero(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_r: f32 = length((u_p).xz);
var u_ang: f32 = atan2((u_p).z, (u_p).x);
var u_knurlMask: f32 = ((st__smoothstep_f32(0.032f, 0.058f, (u_p).y) * st__smoothstep_f32(0.328f, 0.298f, (u_p).y)) * st__smoothstep_f32(0.92f, 1.02f, u_r));
var u_knurl: f32 = ((sin((u_ang * 108.0f)) * 0.0042f) * u_knurlMask);
var u_dCyl: f32 = max(((u_r - 1.05f) + u_knurl), (abs(((u_p).y - 0.195f)) - 0.195f));
var u_dTopChamfer: f32 = (((u_r + (u_p).y) - 1.385f) * 0.70710678f);
var u_dBotChamfer: f32 = (((u_r - (u_p).y) - 1.034f) * 0.70710678f);
var u_dLower: f32 = max(u_dCyl, max(u_dTopChamfer, u_dBotChamfer));
var u_dDeck: f32 = max((u_r - 0.855f), (abs(((u_p).y - 0.395f)) - 0.045f));
var u_dDeckChamfer: f32 = (((u_r + (u_p).y) - 1.268f) * 0.70710678f);
u_dDeck = max(u_dDeck, u_dDeckChamfer);
var u_dBody: f32 = u_smin(u_dLower, u_dDeck, 0.007f);
var u_dCountersink: f32 = (((u_r - (u_p).y) + 0.155f) * 0.70710678f);
var u_dUpperBore: f32 = max(min((u_r - 0.235f), u_dCountersink), (0.175f - (u_p).y));
var u_dLowerBore: f32 = (u_r - 0.155f);
var u_dHole: f32 = min(u_dUpperBore, u_dLowerBore);
var u_d: f32 = u_smax(u_dBody, (-u_dHole), 0.003f);
var u_dimplePos: vec3f = vec3f((0.92f * st__rt_f32(cos(0.42f))), 0.412f, (0.92f * st__rt_f32(sin(0.42f))));
var u_dDimple: f32 = (length((u_p - u_dimplePos)) - 0.030f);
u_d = u_smax(u_d, (-u_dDimple), 0.0025f);
return u_d;
}
fn u_map(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
return min(u_mapHero(u_p), (u_p).y);
}
fn u_calcNormal(st__a0: vec3f) -> vec3f {
var u_p: vec3f = st__a0;
const u_e: f32 = 0.0005f;
const u_k: vec2f = vec2f(1.0f, (-1.0f));
return normalize((((((u_k).xyy * u_map((u_p + ((u_k).xyy * st__rt_f32(u_e))))) + ((u_k).yyx * u_map((u_p + ((u_k).yyx * st__rt_f32(u_e)))))) + ((u_k).yxy * u_map((u_p + ((u_k).yxy * st__rt_f32(u_e)))))) + ((u_k).xxx * u_map((u_p + ((u_k).xxx * st__rt_f32(u_e)))))));
}
fn u_calcSoftShadow(st__a0: vec3f, st__a1: vec3f, st__a2: f32, st__a3: f32) -> f32 {
var u_ro: vec3f = st__a0;
var u_rd: vec3f = st__a1;
var u_tMax: f32 = st__a2;
var u_k: f32 = st__a3;
var u_res: f32 = 1.0f;
var u_t: f32 = 0.025f;
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 48i))) { break; }
{
{
var u_h: f32 = u_mapHero((u_ro + (u_rd * u_t)));
if ((u_h < 0.0005f)) {
return 0.0f;
}
u_res = min(u_res, ((u_k * u_h) / u_t));
u_t = (u_t + max(u_h, 0.015f));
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
var u_h: f32 = (0.012f + (0.048f * f32(u_i)));
var u_d: f32 = u_map((u_p + (u_h * u_n)));
u_occ = (u_occ + ((u_h - u_d) * u_sca));
u_sca = (u_sca * 0.72f);
}
}
continuing {
u_i = (u_i + 1i);
}
}
}
return min(max((1.0f - (2.4f * u_occ)), 0.12f), 1.0f);
}
fn u_evalStudioSky(st__a0: vec3f, st__a1: f32) -> vec3f {
var u_dir: vec3f = st__a0;
var u_envAngle: f32 = st__a1;
var u_d: vec3f = normalize(u_dir);
let st__t0: vec2f = (u_rot2(u_envAngle) * (u_d).xz);
u_d.x = st__t0.x;
u_d.z = st__t0.y;
var u_neutral: bool = (u_uLightMode == 1i);
var u_grazing: bool = (u_uLightMode == 2i);
var u_backlit: bool = (u_uLightMode == 3i);
var u_up: f32 = min(max((((u_d).y * 0.5f) + 0.5f), 0.0f), 1.0f);
var u_col: vec3f = mix(vec3f(0.036f, 0.039f, 0.045f), vec3f(0.095f, 0.102f, 0.115f), vec3f(st__smoothstep_f32(0.35f, 0.92f, u_up)));
if (u_neutral) {
{
u_col = vec3f(dot(u_col, vec3f(0.2126f, 0.7152f, 0.0722f)));
}
}
var u_keyDir: vec3f = select(select(normalize(vec3f(0.58f, 0.68f, 0.45f)), normalize(vec3f(0.14f, 0.22f, (-0.96f))), u_backlit), normalize(vec3f(0.88f, 0.24f, 0.40f)), u_grazing);
var u_keyRight: vec3f = normalize(cross(vec3f(0.0f, 1.0f, 0.0f), u_keyDir));
var u_keyUp: vec3f = cross(u_keyDir, u_keyRight);
var u_kd: f32 = dot(u_d, u_keyDir);
if ((u_kd > 0.0f)) {
{
var u_uv: vec2f = (vec2f(dot(u_d, u_keyRight), dot(u_d, u_keyUp)) / max(u_kd, 0.15f));
var u_boxSize: vec2f = select(select(vec2f(0.52f, 0.34f), vec2f(0.46f, 0.20f), u_backlit), vec2f(0.65f, 0.16f), u_grazing);
var u_q: vec2f = (abs(u_uv) - u_boxSize);
var u_distBox: f32 = (length(max(u_q, vec2f(0.0f))) + min(max((u_q).x, (u_q).y), 0.0f));
var u_softbox: f32 = st__smoothstep_f32(0.06f, (-0.02f), u_distBox);
var u_falloff: f32 = (1.0f - (0.22f * min(max(length((u_uv / max(u_boxSize, vec2f(0.01f)))), 0.0f), 1.0f)));
var u_keyTint: vec3f = select(vec3f(1.03f, 1.00f, 0.96f), vec3f(1.0f), u_neutral);
var u_keyPower: f32 = select(2.95f, 1.55f, u_backlit);
u_col = (u_col + (((u_keyTint * u_keyPower) * u_softbox) * u_falloff));
}
}
var u_rimDir: vec3f = select(select(normalize(vec3f((-0.72f), 0.48f, (-0.50f))), normalize(vec3f((-0.82f), 0.28f, (-0.50f))), u_grazing), normalize(vec3f((-0.38f), 0.34f, (-0.86f))), u_backlit);
var u_rimRight: vec3f = normalize(cross(vec3f(0.0f, 1.0f, 0.0f), u_rimDir));
var u_rimUp: vec3f = cross(u_rimDir, u_rimRight);
var u_rd: f32 = dot(u_d, u_rimDir);
if ((u_rd > 0.0f)) {
{
var u_uv: vec2f = (vec2f(dot(u_d, u_rimRight), dot(u_d, u_rimUp)) / max(u_rd, 0.15f));
var u_boxSize: vec2f = vec2f(0.62f, 0.18f);
var u_q: vec2f = (abs(u_uv) - u_boxSize);
var u_distBox: f32 = (length(max(u_q, vec2f(0.0f))) + min(max((u_q).x, (u_q).y), 0.0f));
var u_strip: f32 = st__smoothstep_f32(0.05f, (-0.015f), u_distBox);
var u_rimTint: vec3f = select(vec3f(0.94f, 0.98f, 1.05f), vec3f(1.0f), u_neutral);
u_col = (u_col + ((u_rimTint * select(1.95f, 1.05f, u_backlit)) * u_strip));
}
}
var u_topPanel: f32 = (st__smoothstep_f32(0.76f, 0.94f, (u_d).y) * st__smoothstep_f32(0.55f, 0.12f, abs((u_d).x)));
var u_fillTint: vec3f = select(vec3f(0.98f, 0.99f, 1.01f), vec3f(1.0f), u_neutral);
u_col = (u_col + ((u_fillTint * select(0.78f, 0.22f, u_backlit)) * u_topPanel));
var u_horizonBand: f32 = (exp((-pow((((u_d).y - 0.08f) * 11.0f), 2.0f))) * (0.45f + (0.55f * st__smoothstep_f32((-0.2f), 0.7f, (u_d).z))));
u_col = (u_col + ((u_fillTint * select(select(0.38f, 0.26f, u_backlit), 0.50f, u_grazing)) * u_horizonBand));
var u_flag1Dir: vec3f = normalize(vec3f((-0.68f), 0.24f, 0.69f));
var u_flag1: f32 = st__smoothstep_f32(0.72f, 0.86f, dot(u_d, u_flag1Dir));
var u_flag2Dir: vec3f = normalize(vec3f(0.74f, 0.26f, (-0.62f)));
var u_flag2: f32 = st__smoothstep_f32(0.74f, 0.88f, dot(u_d, u_flag2Dir));
var u_negFill: f32 = min(max((u_flag1 + u_flag2), 0.0f), 1.0f);
u_col = mix(u_col, vec3f(0.026f), vec3f((u_negFill * 0.85f)));
if (((u_d).y < 0.0f)) {
{
u_col = mix(u_col, vec3f(0.028f), vec3f(st__smoothstep_f32(0.0f, (-0.35f), (u_d).y)));
}
}
if (u_neutral) {
{
u_col = vec3f(dot(u_col, vec3f(0.2126f, 0.7152f, 0.0722f)));
}
}
return u_col;
}
fn u_D_GGX_Aniso(st__a0: f32, st__a1: f32, st__a2: f32, st__a3: f32, st__a4: f32) -> f32 {
var u_NoH: f32 = st__a0;
var u_ToH: f32 = st__a1;
var u_BoH: f32 = st__a2;
var u_at: f32 = st__a3;
var u_ab: f32 = st__a4;
var u_a2: f32 = (u_at * u_ab);
var u_v: vec3f = vec3f((u_ab * u_ToH), (u_at * u_BoH), (u_a2 * u_NoH));
var u_v2: f32 = dot(u_v, u_v);
var u_w2: f32 = (u_a2 / max(u_v2, 1e-7f));
return (((u_a2 * u_w2) * u_w2) / u_PI);
}
fn u_V_SmithGGXCorrelated_Aniso(st__a0: f32, st__a1: f32, st__a2: f32, st__a3: f32, st__a4: f32, st__a5: f32, st__a6: f32, st__a7: f32) -> f32 {
var u_NoV: f32 = st__a0;
var u_NoL: f32 = st__a1;
var u_ToV: f32 = st__a2;
var u_BoV: f32 = st__a3;
var u_ToL: f32 = st__a4;
var u_BoL: f32 = st__a5;
var u_at: f32 = st__a6;
var u_ab: f32 = st__a7;
var u_lambdaV: f32 = (u_NoL * length(vec3f((u_at * u_ToV), (u_ab * u_BoV), u_NoV)));
var u_lambdaL: f32 = (u_NoV * length(vec3f((u_at * u_ToL), (u_ab * u_BoL), u_NoL)));
return (0.5f / max((u_lambdaV + u_lambdaL), 1e-5f));
}
fn u_F_Schlick(st__a0: f32, st__a1: vec3f) -> vec3f {
var u_VoH: f32 = st__a0;
var u_F0: vec3f = st__a1;
var u_f: f32 = pow(min(max((1.0f - u_VoH), 0.0f), 1.0f), 5.0f);
return (u_F0 + ((1.0f - u_F0) * u_f));
}
fn u_evalAnisoLight(st__a0: vec3f, st__a1: vec3f, st__a2: vec3f, st__a3: vec3f, st__a4: vec3f, st__a5: vec3f, st__a6: vec3f, st__a7: vec3f, st__a8: f32, st__a9: f32, st__a10: f32) -> vec3f {
var u_N: vec3f = st__a0;
var u_T: vec3f = st__a1;
var u_B: vec3f = st__a2;
var u_V: vec3f = st__a3;
var u_L: vec3f = st__a4;
var u_radiance: vec3f = st__a5;
var u_F0: vec3f = st__a6;
var u_diffuseAlbedo: vec3f = st__a7;
var u_at: f32 = st__a8;
var u_ab: f32 = st__a9;
var u_metallic: f32 = st__a10;
var u_NoL: f32 = max(dot(u_N, u_L), 0.0f);
var u_NoV: f32 = max(dot(u_N, u_V), 1e-4f);
if ((u_NoL <= 0.0f)) {
return vec3f(0.0f);
}
var u_H: vec3f = normalize((u_V + u_L));
var u_NoH: f32 = max(dot(u_N, u_H), 0.0f);
var u_VoH: f32 = max(dot(u_V, u_H), 0.0f);
var u_ToH: f32 = dot(u_T, u_H);
var u_BoH: f32 = dot(u_B, u_H);
var u_ToV: f32 = dot(u_T, u_V);
var u_BoV: f32 = dot(u_B, u_V);
var u_ToL: f32 = dot(u_T, u_L);
var u_BoL: f32 = dot(u_B, u_L);
var u_D: f32 = u_D_GGX_Aniso(u_NoH, u_ToH, u_BoH, u_at, u_ab);
var u_G: f32 = u_V_SmithGGXCorrelated_Aniso(u_NoV, u_NoL, u_ToV, u_BoV, u_ToL, u_BoL, u_at, u_ab);
var u_F: vec3f = u_F_Schlick(u_VoH, u_F0);
var u_spec: vec3f = ((u_D * u_G) * u_F);
var u_kD: vec3f = ((1.0f - u_F) * (1.0f - u_metallic));
var u_diff: vec3f = ((u_kD * u_diffuseAlbedo) / u_PI);
return (((u_diff + u_spec) * u_radiance) * u_NoL);
}
fn u_evalAnisoIBL(st__a0: vec3f, st__a1: vec3f, st__a2: vec3f, st__a3: vec3f, st__a4: vec3f, st__a5: f32, st__a6: f32, st__a7: f32) -> vec3f {
var u_N: vec3f = st__a0;
var u_T: vec3f = st__a1;
var u_B: vec3f = st__a2;
var u_V: vec3f = st__a3;
var u_F0: vec3f = st__a4;
var u_at: f32 = st__a5;
var u_ab: f32 = st__a6;
var u_envAngle: f32 = st__a7;
var u_NoV: f32 = max(dot(u_N, u_V), 0.001f);
var u_F: vec3f = u_F_Schlick(u_NoV, u_F0);
var u_acc: vec3f = vec3f(0.0f);
var u_wSum: f32 = 0.0f;
const u_offsets: array<f32, 5> = array<f32, 5>((-1.0f), (-0.48f), 0.0f, 0.48f, 1.0f);
const u_weights: array<f32, 5> = array<f32, 5>(0.14f, 0.24f, 0.30f, 0.24f, 0.14f);
var u_spreadB: f32 = min(max((u_ab * 0.85f), 0.03f), 0.65f);
var u_spreadT: f32 = min(max((u_at * 0.35f), 0.005f), 0.15f);
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 5i))) { break; }
{
{
var u_o: f32 = u_offsets[u_i];
var u_nPert: vec3f = normalize(((u_N + (u_B * (u_o * u_spreadB))) + (u_T * (((u_o * u_o) - 0.35f) * u_spreadT))));
var u_R: vec3f = reflect((-u_V), u_nPert);
if (((u_R).y < (-0.15f))) {
u_R.y = mix((u_R).y, (-0.15f), 0.5f);
}
var u_env: vec3f = u_evalStudioSky(u_R, u_envAngle);
u_acc = (u_acc + (u_env * u_weights[u_i]));
u_wSum = (u_wSum + u_weights[u_i]);
}
}
continuing {
u_i = (u_i + 1i);
}
}
}
var u_envColor: vec3f = (u_acc / u_wSum);
var u_avgRough: f32 = sqrt((u_at * u_ab));
var u_energyComp: vec3f = mix(vec3f(1.0f), (1.0f + (u_F0 * (0.28f * u_avgRough))), vec3f(u_avgRough));
return ((u_envColor * u_F) * u_energyComp);
}
fn u_computeMetalMicrostructure(st__a0: vec3f, st__a1: vec3f, st__a2: f32, u_N: ptr<function, vec3f>, u_T: ptr<function, vec3f>, u_B: ptr<function, vec3f>, u_at: ptr<function, f32>, u_ab: ptr<function, f32>, u_ringTone: ptr<function, f32>) {
var u_p: vec3f = st__a0;
var u_geomN: vec3f = st__a1;
var u_openVal: f32 = st__a2;
var u_r: f32 = length((u_p).xz);
var u_ang: f32 = atan2((u_p).z, (u_p).x);
var u_isSideWall: f32 = (st__smoothstep_f32(0.45f, 0.15f, abs((u_geomN).y)) * st__smoothstep_f32(0.90f, 1.01f, u_r));
var u_isBoreWall: f32 = (st__smoothstep_f32(0.45f, 0.15f, abs((u_geomN).y)) * st__smoothstep_f32(0.30f, 0.22f, u_r));
var u_tCirc: vec3f = select(vec3f(1.0f, 0.0f, 0.0f), vec3f(((-(u_p).z) / u_r), 0.0f, ((u_p).x / u_r)), (u_r > 1e-4f));
var u_tVert: vec3f = vec3f(0.0f, 1.0f, 0.0f);
var u_rawT: vec3f = normalize(mix(u_tCirc, u_tVert, vec3f(u_isSideWall)));
(*u_T) = normalize((u_rawT - (u_geomN * dot(u_rawT, u_geomN))));
(*u_B) = normalize(cross(u_geomN, (*u_T)));
var u_dr: f32 = max(fwidth(u_r), 1e-5f);
var u_w1: f32 = (230.0f * u_TAU);
var u_w2: f32 = (580.0f * u_TAU);
var u_w3: f32 = (52.0f * u_TAU);
var u_aa1: f32 = exp(((-0.5f) * pow(((u_dr * u_w1) * 0.42f), 2.0f)));
var u_aa2: f32 = exp(((-0.5f) * pow(((u_dr * u_w2) * 0.42f), 2.0f)));
var u_aa3: f32 = exp(((-0.5f) * pow(((u_dr * u_w3) * 0.35f), 2.0f)));
var u_g1: f32 = (cos((u_r * u_w1)) * u_aa1);
var u_g2: f32 = (cos(((u_r * u_w2) + 1.37f)) * u_aa2);
var u_g3: f32 = (cos((u_r * u_w3)) * u_aa3);
var u_ringFreq: f32 = 180.0f;
var u_ringAA: f32 = exp(((-0.5f) * pow(((u_dr * u_ringFreq) * 1.8f), 2.0f)));
var u_ringRand: f32 = ((u_noise1D((u_r * u_ringFreq)) - 0.5f) * u_ringAA);
var u_coarseRand: f32 = ((u_noise1D(((u_r * 42.0f) + 7.1f)) - 0.5f) * u_aa3);
var u_dy: f32 = max(fwidth((u_p).y), 1e-5f);
var u_wSide: f32 = (160.0f * u_TAU);
var u_aaSide: f32 = exp(((-0.5f) * pow(((u_dy * u_wSide) * 0.42f), 2.0f)));
var u_sideGroove: f32 = (cos(((u_p).y * u_wSide)) * u_aaSide);
var u_knurlMicro: f32 = (cos((u_ang * 324.0f)) * exp(((-0.5f) * pow(((max(fwidth(u_ang), 1e-5f) * 324.0f) * 0.45f), 2.0f))));
var u_grooveAmp: f32 = mix(0.028f, 0.145f, u_openVal);
var u_radialSlope: f32 = (((((u_g1 * 0.55f) + (u_g2 * 0.25f)) + (u_g3 * 0.12f)) + (u_ringRand * 0.45f)) * u_grooveAmp);
var u_sideSlope: f32 = (((u_sideGroove * 0.30f) + (u_knurlMicro * 0.55f)) * mix(0.035f, 0.11f, u_openVal));
var u_nPert: vec3f = ((u_geomN + ((*u_B) * (u_radialSlope * (1.0f - u_isSideWall)))) + ((*u_B) * (u_sideSlope * u_isSideWall)));
(*u_N) = normalize(u_nPert);
(*u_T) = normalize(((*u_T) - ((*u_N) * dot((*u_T), (*u_N)))));
(*u_B) = normalize(cross((*u_N), (*u_T)));
var u_baseAT: f32 = mix(0.022f, 0.115f, u_openVal);
var u_baseAB: f32 = mix(0.155f, 0.560f, u_openVal);
var u_ringMod: f32 = ((1.0f + (0.18f * u_ringRand)) + (0.10f * u_coarseRand));
if ((u_isSideWall > 0.5f)) {
{
(*u_at) = mix(0.055f, 0.14f, u_openVal);
(*u_ab) = mix(0.20f, 0.44f, u_openVal);
}
} else {
if ((u_isBoreWall > 0.5f)) {
{
(*u_at) = mix(0.07f, 0.18f, u_openVal);
(*u_ab) = mix(0.24f, 0.48f, u_openVal);
}
} else {
{
(*u_at) = min(max((u_baseAT * u_ringMod), 0.015f), 0.25f);
(*u_ab) = min(max((u_baseAB * u_ringMod), 0.10f), 0.72f);
}
}
}
(*u_ringTone) = (1.0f + (((0.045f * u_ringRand) + (0.03f * u_coarseRand)) * (1.0f - u_isSideWall)));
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
var u_uv: vec2f = (((st__fragCoord).xy - (0.5f * ((u_iResolution).xy).xy)) / ((u_iResolution).xy).y);
var u_openVal: f32 = min(max(u_uOpen, 0.0f), 1.0f);
var u_neutral: bool = (u_uLightMode == 1i);
var u_grazing: bool = (u_uLightMode == 2i);
var u_backlit: bool = (u_uLightMode == 3i);
var u_envAngle: f32 = (u_iTime * 0.28f);
var u_ro: vec3f;
var u_ta: vec3f;
var u_focal: f32;
if ((u_uCamMode == 1i)) {
{
u_ro = vec3f(0.42f, 0.88f, 1.16f);
u_ta = vec3f(0.24f, 0.35f, 0.18f);
u_focal = 2.35f;
}
} else {
{
u_ro = vec3f(0.0f, 2.55f, 4.65f);
u_ta = vec3f(0.0f, 0.16f, 0.0f);
u_focal = 1.80f;
}
}
var u_ww: vec3f = normalize((u_ta - u_ro));
var u_uu: vec3f = normalize(cross(u_ww, vec3f(0.0f, 1.0f, 0.0f)));
var u_vv: vec3f = cross(u_uu, u_ww);
var u_rd: vec3f = normalize(((((u_uv).x * u_uu) + ((u_uv).y * u_vv)) + (u_focal * u_ww)));
var u_t: f32 = 0.0f;
var u_tMax: f32 = 22.0f;
var u_hit: bool = false;
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 110i))) { break; }
{
{
var u_p: vec3f = (u_ro + (u_rd * u_t));
var u_d: f32 = u_map(u_p);
if ((u_d < 0.0004f)) {
{
u_hit = true;
break;
}
}
u_t = (u_t + (u_d * 0.88f));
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
var u_col: vec3f = (u_evalStudioSky(u_rd, u_envAngle) * 0.20f);
var u_bgGrad: f32 = st__smoothstep_f32((-0.25f), 0.55f, (u_rd).y);
var u_studioBg: vec3f = mix(vec3f(0.038f, 0.041f, 0.047f), vec3f(0.068f, 0.073f, 0.082f), vec3f(u_bgGrad));
if (u_neutral) {
u_studioBg = vec3f(dot(u_studioBg, vec3f(0.2126f, 0.7152f, 0.0722f)));
}
u_col = mix(u_studioBg, u_col, vec3f(0.18f));
if (u_hit) {
{
var u_p: vec3f = (u_ro + (u_rd * u_t));
var u_geomN: vec3f = u_calcNormal(u_p);
var u_V: vec3f = (-u_rd);
var u_dHero: f32 = u_mapHero(u_p);
var u_isBench: bool = ((u_p).y <= (u_dHero + 0.001f));
var u_ao: f32 = u_calcAO(u_p, u_geomN);
var u_lKeyBase: vec3f = select(select(normalize(vec3f(0.58f, 0.68f, 0.45f)), normalize(vec3f(0.14f, 0.22f, (-0.96f))), u_backlit), normalize(vec3f(0.88f, 0.24f, 0.40f)), u_grazing);
var u_lRimBase: vec3f = select(select(normalize(vec3f((-0.72f), 0.48f, (-0.50f))), normalize(vec3f((-0.82f), 0.28f, (-0.50f))), u_grazing), normalize(vec3f((-0.38f), 0.34f, (-0.86f))), u_backlit);
var u_L1: vec3f = u_lKeyBase;
let st__t1: vec2f = (u_rot2((-u_envAngle)) * (u_L1).xz);
u_L1.x = st__t1.x;
u_L1.z = st__t1.y;
var u_L2: vec3f = u_lRimBase;
let st__t2: vec2f = (u_rot2((-u_envAngle)) * (u_L2).xz);
u_L2.x = st__t2.x;
u_L2.z = st__t2.y;
var u_keyCol: vec3f = select(vec3f(1.03f, 1.00f, 0.96f), vec3f(1.0f), u_neutral);
var u_rimCol: vec3f = select(vec3f(0.94f, 0.98f, 1.05f), vec3f(1.0f), u_neutral);
var u_keyInt: f32 = select(select(2.55f, 2.85f, u_grazing), 1.05f, u_backlit);
var u_rimInt: f32 = select(1.40f, 0.90f, u_backlit);
var u_sh1: f32 = u_calcSoftShadow((u_p + (u_geomN * 0.014f)), u_L1, 6.0f, 12.0f);
var u_sh2: f32 = u_calcSoftShadow((u_p + (u_geomN * 0.014f)), u_L2, 6.0f, 10.0f);
if (u_isBench) {
{
var u_dp: f32 = max((fwidth((u_p).x) + fwidth((u_p).z)), 1e-4f);
var u_grainAA: f32 = exp(((-0.5f) * pow((u_dp * 35.0f), 2.0f)));
var u_grain: f32 = (((u_noise2D(((u_p).xz * 48.0f)) - 0.5f) * 0.006f) * u_grainAA);
var u_benchAlbedo: vec3f = select(vec3f(0.040f, 0.043f, 0.048f), vec3f(0.044f), u_neutral);
u_benchAlbedo = max((u_benchAlbedo + u_grain), vec3f(0.022f));
var u_T: vec3f = vec3f(1.0f, 0.0f, 0.0f);
var u_B: vec3f = vec3f(0.0f, 0.0f, 1.0f);
var u_benchRough: f32 = 0.58f;
var u_benchF0: vec3f = vec3f(0.035f);
var u_lit: vec3f = vec3f(0.0f);
u_lit = (u_lit + u_evalAnisoLight(u_geomN, u_T, u_B, u_V, u_L1, ((u_keyCol * u_keyInt) * u_sh1), u_benchF0, u_benchAlbedo, u_benchRough, u_benchRough, 0.0f));
u_lit = (u_lit + u_evalAnisoLight(u_geomN, u_T, u_B, u_V, u_L2, ((u_rimCol * u_rimInt) * u_sh2), u_benchF0, u_benchAlbedo, u_benchRough, u_benchRough, 0.0f));
var u_R: vec3f = reflect((-u_V), u_geomN);
var u_envSpec: vec3f = ((u_evalStudioSky(u_R, u_envAngle) * u_F_Schlick(max(dot(u_geomN, u_V), 0.0f), u_benchF0)) * 0.25f);
var u_envDiff: vec3f = ((u_benchAlbedo * select(vec3f(0.60f, 0.62f, 0.66f), vec3f(0.62f), u_neutral)) * u_ao);
var u_rBench: f32 = length((u_p).xz);
var u_contactAO: f32 = st__smoothstep_f32(0.96f, 1.42f, u_rBench);
var u_underShadow: f32 = mix(0.46f, 1.0f, u_contactAO);
u_col = (((u_lit + u_envDiff) + (u_envSpec * u_ao)) * u_underShadow);
var u_distFade: f32 = st__smoothstep_f32(3.2f, 12.0f, length((u_p).xz));
u_col = mix(u_col, u_studioBg, vec3f(u_distFade));
}
} else {
{
var u_N: vec3f;
var u_T: vec3f;
var u_B: vec3f;
var u_at: f32;
var u_ab: f32;
var u_ringTone: f32;
var st__t3: vec3f = u_N;
var st__t4: vec3f = u_T;
var st__t5: vec3f = u_B;
var st__t6: f32 = u_at;
var st__t7: f32 = u_ab;
var st__t8: f32 = u_ringTone;
u_computeMetalMicrostructure(u_p, u_geomN, u_openVal, &st__t3, &st__t4, &st__t5, &st__t6, &st__t7, &st__t8);
u_N = st__t3;
u_T = st__t4;
u_B = st__t5;
u_at = st__t6;
u_ab = st__t7;
u_ringTone = st__t8;
var u_F0: vec3f = select(vec3f(0.913f, 0.921f, 0.925f), vec3f(0.918f), u_neutral);
u_F0 = min(max((u_F0 * u_ringTone), vec3f(0.75f)), vec3f(0.98f));
var u_lit: vec3f = vec3f(0.0f);
u_lit = (u_lit + u_evalAnisoLight(u_N, u_T, u_B, u_V, u_L1, ((u_keyCol * u_keyInt) * u_sh1), u_F0, vec3f(0.0f), u_at, u_ab, 1.0f));
u_lit = (u_lit + u_evalAnisoLight(u_N, u_T, u_B, u_V, u_L2, ((u_rimCol * u_rimInt) * u_sh2), u_F0, vec3f(0.0f), u_at, u_ab, 1.0f));
var u_ibl: vec3f = u_evalAnisoIBL(u_N, u_T, u_B, u_V, u_F0, u_at, u_ab, u_envAngle);
var u_multiBounce: vec3f = (u_F0 * select(vec3f(0.042f, 0.044f, 0.048f), vec3f(0.044f), u_neutral));
var u_specAO: f32 = min(max(pow(u_ao, 1.30f), 0.22f), 1.0f);
u_col = (((u_lit * mix(0.38f, 1.0f, u_ao)) + (u_ibl * u_specAO)) + (u_multiBounce * u_ao));
}
}
}
}
u_col = (u_col * 0.76f);
u_col = u_acesToneMap(u_col);
var u_vig: f32 = (1.0f - (0.12f * dot(u_uv, u_uv)));
u_col = (u_col * min(max(u_vig, 0.84f), 1.0f));
if (u_neutral) {
{
u_col = vec3f(dot(u_col, vec3f(0.2126f, 0.7152f, 0.0722f)));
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
