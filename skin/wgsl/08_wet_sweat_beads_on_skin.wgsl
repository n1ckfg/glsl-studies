// Ported from skin/lib/08_wet_sweat_beads_on_skin.glsl with glsl-to-wgsl (naga-backed)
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
const u_G_DIR: vec2f = vec2f(0.7071f, 0.7071f);
const u_G_PERP: vec2f = vec2f((-0.7071f), 0.7071f);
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
fn u_fbm2(st__a0: vec2f) -> f32 {
var u_p: vec2f = st__a0;
var u_s: f32 = (0.54f * u_vnoise2(u_p));
u_s = (u_s + (0.28f * u_vnoise2(((u_p * 2.09f) + vec2f(11.4f, 5.2f)))));
u_s = (u_s + (0.18f * u_vnoise2(((u_p * 4.17f) + vec2f(3.7f, 17.8f)))));
return u_s;
}
fn u_sdRoundBox2(st__a0: vec2f, st__a1: vec2f, st__a2: f32) -> f32 {
var u_p: vec2f = st__a0;
var u_b: vec2f = st__a1;
var u_r: f32 = st__a2;
var u_q: vec2f = ((abs(u_p) - u_b) + u_r);
return ((length(max(u_q, vec2f(0.0f))) + min(max((u_q).x, (u_q).y), 0.0f)) - u_r);
}
fn u_skinMacroY(st__a0: vec2f) -> f32 {
var u_xz: vec2f = st__a0;
var u_rx: f32 = ((u_xz).x / 0.92f);
var u_rz: f32 = ((u_xz).y / 0.72f);
var u_dome: f32 = (0.315f * exp(((-0.48f) * ((u_rx * u_rx) + (u_rz * u_rz)))));
var u_tilt: f32 = ((-0.055f) * dot(u_xz, u_G_DIR));
var u_contour: f32 = (0.016f * sin((((u_xz).x * 2.4f) - ((u_xz).y * 1.6f))));
return max(0.05f, (((0.055f + u_dome) + u_tilt) + u_contour));
}
fn u_skinMicroRelief(st__a0: vec2f, st__a1: f32) -> vec2f {
var u_xz: vec2f = st__a0;
var u_aaFilter: f32 = st__a1;
var u_warp: vec2f = (vec2f(u_fbm2(((u_xz * 3.8f) + 1.3f)), u_fbm2(((u_xz * 3.8f) + vec2f(9.2f, 4.1f)))) - 0.5f);
var u_q: vec2f = (u_xz + (0.075f * u_warp));
var u_p1: vec2f = ((u_rot2(0.32f) * u_q) * 24.0f);
var u_p2: vec2f = ((u_rot2((-0.74f)) * u_q) * 22.0f);
var u_p3: vec2f = ((u_rot2(1.38f) * u_q) * 28.0f);
var u_g1: f32 = (abs((fract(((u_p1).y + (0.18f * sin(((u_p1).x * 0.9f))))) - 0.5f)) * 2.0f);
var u_g2: f32 = (abs((fract(((u_p2).y + (0.16f * sin(((u_p2).x * 0.85f))))) - 0.5f)) * 2.0f);
var u_g3: f32 = (abs((fract(((u_p3).y + (0.14f * sin(((u_p3).x * 1.1f))))) - 0.5f)) * 2.0f);
var u_f1: f32 = st__smoothstep_f32(0.0f, 0.24f, u_g1);
var u_f2: f32 = st__smoothstep_f32(0.0f, 0.26f, u_g2);
var u_f3: f32 = st__smoothstep_f32(0.0f, 0.30f, u_g3);
var u_primary: f32 = min(u_f1, u_f2);
var u_secondary: f32 = mix(1.0f, u_f3, 0.45f);
var u_furrow: f32 = (u_primary * u_secondary);
var u_inter: f32 = ((1.0f - u_f1) * (1.0f - u_f2));
var u_poreCell: vec2f = floor((u_p1 * 0.5f));
var u_poreRnd: f32 = u_hash21(u_poreCell);
var u_pore: f32 = (u_inter * st__smoothstep_f32(0.42f, 0.85f, u_poreRnd));
var u_h: f32 = (mix(0.75f, u_furrow, u_aaFilter) - ((0.38f * u_pore) * u_aaFilter));
return vec2f(u_h, (u_pore * u_aaFilter));
}
fn u_skinFootprint(st__a0: vec2f) -> f32 {
var u_xz: vec2f = st__a0;
var u_q: vec2f = (u_rot2((-0.08f)) * u_xz);
return u_sdRoundBox2(u_q, vec2f(0.84f, 0.64f), 0.24f);
}
fn u_skinSDF(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_fp: f32 = u_skinFootprint((u_p).xz);
var u_topY: f32 = u_skinMacroY((u_p).xz);
var u_topMask: f32 = (1.0f - st__smoothstep_f32((-0.14f), (-0.02f), u_fp));
var u_rel: vec2f = u_skinMicroRelief((u_p).xz, 0.55f);
var u_surfY: f32 = (u_topY + ((((u_rel).x - 0.85f) * 0.0022f) * u_topMask));
var u_edgeTaper: f32 = st__smoothstep_f32((-0.22f), 0.02f, u_fp);
var u_dTop: f32 = ((u_p).y - (u_surfY - ((0.045f * u_edgeTaper) * u_edgeTaper)));
var u_dSide: f32 = u_fp;
var u_dBot: f32 = ((-(u_p).y) + 0.001f);
var u_dPad: f32 = u_smax(u_dTop, u_dSide, 0.055f);
u_dPad = u_smax(u_dPad, u_dBot, 0.018f);
return u_dPad;
}
fn u_getHeroDrop(st__a0: i32) -> vec4f {
var u_idx: i32 = st__a0;
var u_openBoost: f32 = (1.0f + (0.16f * u_sat(u_uOpen)));
var u_t: f32 = u_iTime;
var u_u0: f32;
var u_v0: f32;
var u_spd: f32;
var u_r: f32;
var u_ph: f32;
if ((u_idx == 0i)) {
{
u_u0 = (-0.06f);
u_v0 = (-0.09f);
u_spd = 0.075f;
u_r = 0.082f;
u_ph = 0.4f;
}
} else {
if ((u_idx == 1i)) {
{
u_u0 = 0.02f;
u_v0 = 0.015f;
u_spd = 0.045f;
u_r = 0.068f;
u_ph = 1.7f;
}
} else {
if ((u_idx == 2i)) {
{
u_u0 = (-0.34f);
u_v0 = 0.12f;
u_spd = 0.088f;
u_r = 0.092f;
u_ph = 2.6f;
}
} else {
if ((u_idx == 3i)) {
{
u_u0 = 0.30f;
u_v0 = (-0.18f);
u_spd = 0.065f;
u_r = 0.064f;
u_ph = 3.9f;
}
} else {
if ((u_idx == 4i)) {
{
u_u0 = 0.24f;
u_v0 = 0.20f;
u_spd = 0.080f;
u_r = 0.072f;
u_ph = 5.1f;
}
} else {
{
u_u0 = (-0.26f);
u_v0 = (-0.28f);
u_spd = 0.055f;
u_r = 0.056f;
u_ph = 0.9f;
}
}
}
}
}
}
var u_slide: f32 = (u_spd * (u_t + (0.14f * sin(((u_t * 1.35f) + u_ph)))));
var u_v: f32 = (u_v0 + u_slide);
u_v = (st__mod_f32((u_v + 0.52f), 1.04f) - 0.52f);
var u_u: f32 = ((u_u0 + (0.032f * sin(((u_v * 5.4f) + u_ph)))) + (0.012f * sin(((u_v * 11.2f) - (u_ph * 1.3f)))));
var u_c: vec2f = ((u_G_PERP * u_u) + (u_G_DIR * u_v));
var u_trailLen: f32 = (0.34f + (0.16f * u_sat((((u_slide * 2.5f) + 0.35f) + (0.3f * u_sat(u_uOpen))))));
return vec4f((u_c).x, (u_c).y, (u_r * u_openBoost), u_trailLen);
}
fn u_sessileDropSDF(st__a0: vec3f, st__a1: vec2f, st__a2: f32, st__a3: f32) -> f32 {
var u_p: vec3f = st__a0;
var u_c: vec2f = st__a1;
var u_R: f32 = st__a2;
var u_topY: f32 = st__a3;
var u_dxy: vec2f = ((u_p).xz - u_c);
var u_vAlong: f32 = dot(u_dxy, u_G_DIR);
var u_uCross: f32 = dot(u_dxy, u_G_PERP);
var u_bigMask: f32 = st__smoothstep_f32(0.025f, 0.095f, u_R);
var u_sagShift: f32 = ((0.14f * u_R) * u_bigMask);
var u_vShifted: f32 = (u_vAlong - u_sagShift);
var u_elongV: f32 = (1.0f + (0.14f * u_bigMask));
var u_elongU: f32 = (1.0f - (0.05f * u_bigMask));
var u_hScale: f32 = mix(0.72f, 0.45f, u_bigMask);
var u_dropCenterH: f32 = (((-0.14f) * u_R) * u_hScale);
var u_h: f32 = ((u_p).y - u_topY);
var u_tailTaper: f32 = (1.0f - ((0.12f * u_bigMask) * (1.0f - st__smoothstep_f32((-u_R), 0.0f, u_vAlong))));
var u_q: vec3f = vec3f((u_uCross / max(((u_R * u_elongU) * u_tailTaper), 1e-4f)), (u_vShifted / max((u_R * u_elongV), 1e-4f)), ((u_h - u_dropCenterH) / max((u_R * u_hScale), 1e-4f)));
return ((length(u_q) - 1.0f) * ((u_R * u_hScale) * 0.80f));
}
fn u_evalWetTrails(st__a0: vec2f) -> vec2f {
var u_xz: vec2f = st__a0;
var u_wet: f32 = 0.0f;
var u_wake: f32 = 0.0f;
var u_vP: f32 = dot(u_xz, u_G_DIR);
var u_uP: f32 = dot(u_xz, u_G_PERP);
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 6i))) { break; }
{
{
var u_hd: vec4f = u_getHeroDrop(u_i);
var u_c: vec2f = (u_hd).xy;
var u_R: f32 = (u_hd).z;
var u_trailLen: f32 = (u_hd).w;
var u_distC: f32 = length((u_xz - u_c));
u_wet = max(u_wet, (1.0f - st__smoothstep_f32((u_R * 0.92f), (u_R * 1.38f), u_distC)));
var u_vC: f32 = dot(u_c, u_G_DIR);
var u_uC: f32 = dot(u_c, u_G_PERP);
var u_behind: f32 = (u_vC - u_vP);
if (((u_behind > (-0.02f)) & (u_behind < u_trailLen))) {
{
var u_age: f32 = u_sat((u_behind / max(u_trailLen, 1e-4f)));
var u_ph: f32 = ((f32(u_i) * 1.3f) + 0.4f);
var u_uPath: f32 = (u_uC + (0.032f * (sin(((u_vP * 5.4f) + u_ph)) - sin(((u_vC * 5.4f) + u_ph)))));
var u_du: f32 = abs((u_uP - u_uPath));
var u_halfW: f32 = (u_R * mix(0.68f, 0.24f, u_age));
var u_inTrail: f32 = (((1.0f - st__smoothstep_f32((u_halfW * 0.55f), (u_halfW * 1.15f), u_du)) * st__smoothstep_f32((-0.015f), 0.03f, u_behind)) * (1.0f - st__smoothstep_f32(0.65f, 1.0f, u_age)));
u_wet = max(u_wet, (u_inTrail * 0.92f));
u_wake = max(u_wake, ((1.0f - st__smoothstep_f32((u_R * 0.7f), (u_R * 1.35f), u_du)) * (1.0f - u_age)));
}
}
}
}
continuing {
u_i = (u_i + 1i);
}
}
}
return vec2f(u_sat(u_wet), u_sat(u_wake));
}
fn u_gridDropletsSDF(st__a0: vec3f, st__a1: f32, st__a2: f32) -> f32 {
var u_p: vec3f = st__a0;
var u_topY: f32 = st__a1;
var u_wakeClear: f32 = st__a2;
var u_dMin: f32 = 1e4f;
var u_fp: f32 = u_skinFootprint((u_p).xz);
if ((u_fp > (-0.06f))) {
return u_dMin;
}
var u_edgeKeep: f32 = (1.0f - st__smoothstep_f32((-0.22f), (-0.08f), u_fp));
var u_openScale: f32 = (1.0f + (0.22f * u_sat(u_uOpen)));
const u_cellA: f32 = 0.145f;
var u_gA: vec2f = ((u_p).xz / u_cellA);
var u_iA: vec2f = floor(u_gA);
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
var u_id: vec2f = (u_iA + vec2f(f32(u_ox), f32(u_oy)));
var u_rnd: vec2f = u_hash22((u_id + vec2f(17.3f, 41.9f)));
var u_occ: f32 = u_hash21((u_id + vec2f(93.1f, 12.7f)));
if ((u_occ < (0.34f - (0.14f * u_sat(u_uOpen))))) {
continue;
}
var u_center: vec2f = (((u_id + 0.20f) + (0.60f * u_rnd)) * u_cellA);
if ((u_skinFootprint(u_center) > (-0.12f))) {
continue;
}
var u_R: f32 = ((mix(0.014f, 0.038f, u_safePow((u_rnd).x, 1.4f)) * u_edgeKeep) * u_openScale);
u_R = (u_R * (1.0f - (0.72f * u_wakeClear)));
if ((u_R < 0.006f)) {
continue;
}
var u_cY: f32 = u_skinMacroY(u_center);
var u_d: f32 = u_sessileDropSDF(u_p, u_center, u_R, u_cY);
u_dMin = u_smin(u_dMin, u_d, 0.006f);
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
var u_tierBLB: f32 = max((abs(((u_p).y - u_topY)) - 0.018f), 0.0f);
if ((u_tierBLB < u_dMin)) {
{
const u_cellB: f32 = 0.064f;
var u_gB: vec2f = ((u_p).xz / u_cellB);
var u_iB: vec2f = floor(u_gB);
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
var u_id: vec2f = (u_iB + vec2f(f32(u_ox), f32(u_oy)));
var u_rnd: vec2f = u_hash22((u_id + vec2f(71.2f, 29.4f)));
var u_occ: f32 = u_hash21((u_id + vec2f(5.8f, 83.4f)));
if ((u_occ < (0.44f - (0.16f * u_sat(u_uOpen))))) {
continue;
}
var u_center: vec2f = (((u_id + 0.22f) + (0.56f * u_rnd)) * u_cellB);
if ((u_skinFootprint(u_center) > (-0.12f))) {
continue;
}
var u_R: f32 = (((mix(0.0065f, 0.0145f, (u_rnd).y) * u_edgeKeep) * u_openScale) * (1.0f - (0.90f * u_wakeClear)));
if ((u_R < 0.0045f)) {
continue;
}
var u_cY: f32 = u_skinMacroY(u_center);
var u_d: f32 = u_sessileDropSDF(u_p, u_center, u_R, u_cY);
u_dMin = min(u_dMin, u_d);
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
return u_dMin;
}
fn u_dropletsSDF(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_topY: f32 = u_skinMacroY((u_p).xz);
var u_h: f32 = ((u_p).y - u_topY);
if (((u_h > 0.13f) | (u_h < (-0.05f)))) {
return max((abs(u_h) - 0.11f), 0.02f);
}
var u_fp: f32 = u_skinFootprint((u_p).xz);
if ((u_fp > 0.08f)) {
return u_fp;
}
var u_dHero: f32 = 1e4f;
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 6i))) { break; }
{
{
var u_hd: vec4f = u_getHeroDrop(u_i);
var u_cY: f32 = u_skinMacroY((u_hd).xy);
var u_d: f32 = u_sessileDropSDF(u_p, (u_hd).xy, (u_hd).z, u_cY);
u_dHero = u_smin(u_dHero, u_d, 0.022f);
}
}
continuing {
u_i = (u_i + 1i);
}
}
}
var u_trails: vec2f = u_evalWetTrails((u_p).xz);
var u_dGrid: f32 = u_gridDropletsSDF(u_p, u_topY, (u_trails).y);
var u_dAll: f32 = u_smin(u_dHero, u_dGrid, 0.008f);
return (u_dAll * 0.85f);
}
fn u_map(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_dSkin: f32 = u_skinSDF(u_p);
if ((u_dSkin > 0.14f)) {
return u_dSkin;
}
var u_dDrop: f32 = u_dropletsSDF(u_p);
return min(u_dSkin, u_dDrop);
}
fn u_trace(st__a0: vec3f, st__a1: vec3f, st__a2: f32) -> f32 {
var u_ro: vec3f = st__a0;
var u_rd: vec3f = st__a1;
var u_maxT: f32 = st__a2;
var u_t: f32 = 0.002f;
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 150i))) { break; }
{
{
var u_d: f32 = u_map((u_ro + (u_rd * u_t)));
if ((u_d < 0.00038f)) {
return u_t;
}
var u_stepScale: f32 = select(0.85f, 0.68f, (u_d < 0.03f));
u_t = (u_t + max(0.0003f, (u_d * u_stepScale)));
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
fn u_calcSkinNormal(st__a0: vec3f, st__a1: f32) -> vec3f {
var u_p: vec3f = st__a0;
var u_eps: f32 = st__a1;
var u_e: vec2f = vec2f(u_eps, (-u_eps));
return u_safeNorm((((((u_e).xyy * u_skinSDF((u_p + (u_e).xyy))) + ((u_e).yyx * u_skinSDF((u_p + (u_e).yyx)))) + ((u_e).yxy * u_skinSDF((u_p + (u_e).yxy)))) + ((u_e).xxx * u_skinSDF((u_p + (u_e).xxx)))));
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
if (!((u_i < 32i))) { break; }
{
{
var u_d: f32 = u_skinSDF((u_ro + (u_rd * u_t)));
if ((u_d < 0.0003f)) {
return 0.05f;
}
u_res = min(u_res, min(max(((u_k * u_d) / u_t), 0.05f), 1.0f));
u_t = (u_t + min(max((u_d * 0.80f), 0.008f), 0.16f));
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
fn u_studioSky(st__a0: vec3f, st__a1: vec3f, st__a2: f32) -> vec3f {
var u_d: vec3f = st__a0;
var u_p: vec3f = st__a1;
var u_rough: f32 = st__a2;
var u_c: vec3f = mix(vec3f(0.04f, 0.044f, 0.052f), vec3f(0.24f, 0.27f, 0.31f), vec3f(st__smoothstep_f32((-0.22f), 0.85f, (u_d).y)));
var u_a: vec3f = u_safeNorm((u_d + vec3f((0.06f * (u_p).x), (0.025f * (u_p).y), (0.07f * (u_p).z))));
var u_uv: vec2f = ((u_a).xz / max(0.14f, (u_a).y));
var u_blur: f32 = (0.055f + (u_rough * 0.85f));
var u_keyPanel: f32 = (1.0f - st__smoothstep_f32((-u_blur), u_blur, max((abs(((u_uv).x + 0.52f)) - 0.62f), (abs(((u_uv).y - 0.22f)) - 0.72f))));
var u_fillStrip: f32 = (1.0f - st__smoothstep_f32((-u_blur), u_blur, max((abs(((u_uv).x - 1.25f)) - 0.20f), (abs(((u_uv).y + 0.15f)) - 1.35f))));
var u_negFlag: f32 = (1.0f - st__smoothstep_f32((-u_blur), u_blur, max((abs(((u_uv).y + 1.48f)) - 0.32f), (abs((u_uv).x) - 1.65f))));
var u_above: f32 = st__smoothstep_f32(0.04f, 0.22f, (u_a).y);
var u_az: f32 = select(0.0f, atan2((u_a).z, (u_a).x), ((abs((u_a).x) + abs((u_a).z)) > 1e-6f));
var u_sideWin: f32 = ((exp((-u_sq(((u_az + 1.15f) / (0.12f + (u_rough * 0.48f)))))) * st__smoothstep_f32((-0.30f), 0.0f, (u_a).y)) * (1.0f - st__smoothstep_f32(0.45f, 0.82f, (u_a).y)));
var u_keyCol: vec3f = select(vec3f(2.25f, 2.15f, 2.02f), vec3f(2.1f), (u_uLightMode == 1i));
var u_fillCol: vec3f = select(vec3f(1.35f, 1.58f, 1.92f), vec3f(1.3f), (u_uLightMode == 1i));
var u_winCol: vec3f = select(vec3f(1.42f, 1.32f, 1.18f), vec3f(1.2f), (u_uLightMode == 1i));
u_c = (u_c + (u_winCol * u_sideWin));
u_c = ((u_c * (1.0f - ((0.82f * u_negFlag) * u_above))) + (u_above * ((u_keyCol * u_keyPanel) + (u_fillCol * u_fillStrip))));
if ((u_uLightMode == 3i)) {
{
var u_backPanel: f32 = (exp((-u_sq(((u_az + 1.55f) / (0.28f + (u_rough * 0.42f)))))) * st__smoothstep_f32((-0.15f), 0.35f, (u_a).y));
u_c = ((u_c * 0.42f) + (vec3f(3.1f, 2.8f, 2.4f) * u_backPanel));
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
var u_ndv: f32 = max(dot(u_n, u_v), 0.02f);
var u_ndh: f32 = max(dot(u_n, u_h), 0.0f);
var u_a2: f32 = max(0.0025f, u_safePow(u_rough, 4.0f));
var u_denom: f32 = (u_PI * u_sq((((u_ndh * u_ndh) * (u_a2 - 1.0f)) + 1.0f)));
return min(8.0f, ((u_a2 * u_ndl) / max((((u_denom * 4.0f) * (u_ndl + 0.12f)) * (u_ndv + 0.12f)), 1e-5f)));
}
fn u_getLights(st__a0: vec3f, u_keyDir: ptr<function, vec3f>, u_keyCol: ptr<function, vec3f>, u_fillDir: ptr<function, vec3f>, u_fillCol: ptr<function, vec3f>, u_rimDir: ptr<function, vec3f>, u_rimCol: ptr<function, vec3f>) {
var u_p: vec3f = st__a0;
if ((u_uLightMode == 1i)) {
{
(*u_keyDir) = u_safeNorm((vec3f((-1.8f), 3.0f, 2.2f) - (u_p * 0.22f)));
(*u_keyCol) = vec3f(0.98f);
(*u_fillDir) = u_safeNorm((vec3f(2.5f, 1.8f, 0.9f) - (u_p * 0.2f)));
(*u_fillCol) = vec3f(0.28f);
(*u_rimDir) = u_safeNorm((vec3f(0.3f, 1.9f, (-2.8f)) - (u_p * 0.2f)));
(*u_rimCol) = vec3f(0.32f);
}
} else {
if ((u_uLightMode == 2i)) {
{
(*u_keyDir) = u_safeNorm((vec3f((-3.5f), 0.85f, 1.15f) - (u_p * 0.2f)));
(*u_keyCol) = vec3f(1.42f, 1.30f, 1.14f);
(*u_fillDir) = u_safeNorm((vec3f(2.2f, 1.6f, 1.4f) - (u_p * 0.2f)));
(*u_fillCol) = vec3f(0.18f, 0.22f, 0.30f);
(*u_rimDir) = u_safeNorm((vec3f(1.1f, 1.2f, (-2.5f)) - (u_p * 0.2f)));
(*u_rimCol) = vec3f(0.32f, 0.36f, 0.44f);
}
} else {
if ((u_uLightMode == 3i)) {
{
(*u_keyDir) = u_safeNorm((vec3f(0.2f, 1.35f, (-3.2f)) - (u_p * 0.2f)));
(*u_keyCol) = vec3f(1.58f, 1.36f, 1.08f);
(*u_fillDir) = u_safeNorm((vec3f((-2.0f), 2.2f, 2.2f) - (u_p * 0.2f)));
(*u_fillCol) = vec3f(0.22f, 0.26f, 0.34f);
(*u_rimDir) = u_safeNorm((vec3f(2.3f, 1.1f, (-1.8f)) - (u_p * 0.2f)));
(*u_rimCol) = vec3f(0.82f, 0.68f, 0.54f);
}
} else {
{
(*u_keyDir) = u_safeNorm((vec3f((-1.8f), 3.0f, 2.1f) - (u_p * 0.22f)));
(*u_keyCol) = vec3f(1.12f, 1.03f, 0.92f);
(*u_fillDir) = u_safeNorm((vec3f(2.6f, 1.9f, 0.8f) - (u_p * 0.2f)));
(*u_fillCol) = vec3f(0.24f, 0.31f, 0.42f);
(*u_rimDir) = u_safeNorm((vec3f(0.5f, 2.0f, (-2.7f)) - (u_p * 0.2f)));
(*u_rimCol) = vec3f(0.46f, 0.43f, 0.40f);
}
}
}
}
}
fn u_evalDropletCaustics(st__a0: vec2f, st__a1: vec3f) -> vec2f {
var u_xz: vec2f = st__a0;
var u_keyDir: vec3f = st__a1;
var u_lightXZ: vec2f = ((u_keyDir).xz / max((u_keyDir).y, 0.28f));
var u_lightShift: f32 = min(max(length(u_lightXZ), 0.15f), 1.35f);
var u_shiftDir: vec2f = select(vec2f(0.7f, (-0.7f)), ((-u_lightXZ) / length(u_lightXZ)), (length(u_lightXZ) > 1e-4f));
var u_sh: f32 = 1.0f;
var u_caustic: f32 = 0.0f;
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 6i))) { break; }
{
{
var u_hd: vec4f = u_getHeroDrop(u_i);
var u_c: vec2f = (u_hd).xy;
var u_R: f32 = (u_hd).z;
var u_shC: vec2f = (u_c + (u_shiftDir * ((u_R * 0.36f) * u_lightShift)));
var u_dSh: f32 = (length((u_xz - u_shC)) / max(u_R, 1e-4f));
var u_ringSh: f32 = (1.0f - ((0.54f * exp((-u_sq(((u_dSh - 0.86f) / 0.38f))))) * (1.0f - st__smoothstep_f32(0.75f, 1.45f, u_dSh))));
var u_coreSh: f32 = (1.0f - (0.32f * (1.0f - st__smoothstep_f32(0.0f, 1.05f, u_dSh))));
u_sh = min(u_sh, (u_ringSh * u_coreSh));
var u_caustC: vec2f = (u_c + (u_shiftDir * ((u_R * 0.58f) * u_lightShift)));
var u_dCaust: f32 = (length((u_xz - u_caustC)) / max((u_R * 0.46f), 1e-4f));
u_caustic = (u_caustic + (1.65f * exp((((-u_dCaust) * u_dCaust) * 1.35f))));
}
}
continuing {
u_i = (u_i + 1i);
}
}
}
const u_cellA: f32 = 0.145f;
var u_iA: vec2f = floor((u_xz / u_cellA));
var u_openScale: f32 = (1.0f + (0.22f * u_sat(u_uOpen)));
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
var u_id: vec2f = (u_iA + vec2f(f32(u_ox), f32(u_oy)));
var u_occ: f32 = u_hash21((u_id + vec2f(93.1f, 12.7f)));
if ((u_occ < (0.34f - (0.14f * u_sat(u_uOpen))))) {
continue;
}
var u_rnd: vec2f = u_hash22((u_id + vec2f(17.3f, 41.9f)));
var u_c: vec2f = (((u_id + 0.20f) + (0.60f * u_rnd)) * u_cellA);
if ((u_skinFootprint(u_c) > (-0.12f))) {
continue;
}
var u_R: f32 = (mix(0.014f, 0.038f, u_safePow((u_rnd).x, 1.4f)) * u_openScale);
var u_shC: vec2f = (u_c + (u_shiftDir * ((u_R * 0.38f) * u_lightShift)));
var u_dSh: f32 = (length((u_xz - u_shC)) / max(u_R, 1e-4f));
u_sh = min(u_sh, (1.0f - ((0.40f * exp(((-u_sq((u_dSh - 0.75f))) * 3.5f))) * (1.0f - st__smoothstep_f32(0.60f, 1.35f, u_dSh)))));
var u_caustC: vec2f = (u_c + (u_shiftDir * ((u_R * 0.56f) * u_lightShift)));
var u_dCaust: f32 = (length((u_xz - u_caustC)) / max((u_R * 0.48f), 1e-4f));
u_caustic = (u_caustic + (1.05f * exp((((-u_dCaust) * u_dCaust) * 1.6f))));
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
return vec2f(min(max(u_sh, 0.22f), 1.0f), min(u_caustic, 2.6f));
}
fn u_shadeSkin(st__a0: vec3f, st__a1: vec3f, st__a2: vec3f, st__a3: f32, st__a4: f32, st__a5: bool) -> vec3f {
var u_p: vec3f = st__a0;
var u_nBase: vec3f = st__a1;
var u_rd: vec3f = st__a2;
var u_pxSize: f32 = st__a3;
var u_fwHint: f32 = st__a4;
var u_underDroplet: bool = st__a5;
var u_aaScale: f32 = min(max(u_fwHint, (u_pxSize * 0.6f)), (u_pxSize * 3.5f));
var u_microAA: f32 = (1.0f - st__smoothstep_f32(0.0014f, 0.0085f, u_aaScale));
var u_fp: f32 = u_skinFootprint((u_p).xz);
var u_topMask: f32 = ((1.0f - st__smoothstep_f32((-0.14f), (-0.02f), u_fp)) * st__smoothstep_f32(0.35f, 0.78f, (u_nBase).y));
var u_epsM: f32 = max(0.0016f, (u_pxSize * 0.85f));
var u_relC: vec2f = u_skinMicroRelief((u_p).xz, u_microAA);
var u_relX: vec2f = u_skinMicroRelief(((u_p).xz + vec2f(u_epsM, 0.0f)), u_microAA);
var u_relZ: vec2f = u_skinMicroRelief(((u_p).xz + vec2f(0.0f, u_epsM)), u_microAA);
var u_dhdx: f32 = min(max((((u_relX).x - (u_relC).x) / u_epsM), (-55.0f)), 55.0f);
var u_dhdz: f32 = min(max((((u_relZ).x - (u_relC).x) / u_epsM), (-55.0f)), 55.0f);
var u_trails: vec2f = u_evalWetTrails((u_p).xz);
var u_wetness: f32 = (max((u_trails).x, (0.14f * u_sat(u_uOpen))) * u_topMask);
if (u_underDroplet) {
u_wetness = 1.0f;
}
var u_bumpAmp: f32 = (mix(0.0030f, 0.0012f, u_wetness) * u_topMask);
var u_n: vec3f = u_safeNorm((u_nBase + (vec3f((-u_dhdx), 0.0f, (-u_dhdz)) * u_bumpAmp)));
var u_mottle: f32 = u_fbm2((((u_p).xz * 4.5f) + vec2f(2.1f, 6.4f)));
var u_fineVar: f32 = u_vnoise2(((u_p).xz * 26.0f));
var u_skinLight: vec3f = vec3f(0.46f, 0.29f, 0.21f);
var u_skinWarm: vec3f = vec3f(0.35f, 0.20f, 0.14f);
var u_baseAlbedo: vec3f = mix(u_skinWarm, u_skinLight, vec3f((0.35f + (0.50f * u_mottle))));
u_baseAlbedo = mix(u_baseAlbedo, vec3f(0.44f, 0.21f, 0.16f), vec3f((0.16f * u_fineVar)));
u_baseAlbedo = (u_baseAlbedo * mix(1.0f, (0.87f + (0.15f * (u_relC).x)), u_topMask));
u_baseAlbedo = (u_baseAlbedo * (1.0f - ((0.18f * (u_relC).y) * u_topMask)));
u_baseAlbedo = (u_baseAlbedo * mix(1.0f, 0.70f, u_wetness));
if ((u_uLightMode == 1i)) {
{
var u_lum: f32 = dot(u_baseAlbedo, vec3f(0.299f, 0.587f, 0.114f));
u_baseAlbedo = vec3f(mix(0.14f, 0.44f, u_sat((u_lum * 1.45f))));
}
}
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
u_getLights(u_p, &st__t0, &st__t1, &st__t2, &st__t3, &st__t4, &st__t5);
u_keyDir = st__t0;
u_keyCol = st__t1;
u_fillDir = st__t2;
u_fillCol = st__t3;
u_rimDir = st__t4;
u_rimCol = st__t5;
var u_sh: f32 = u_softShadow((u_p + (u_nBase * 0.003f)), u_keyDir, 2.0f, 5.5f);
var u_caust: vec2f = u_evalDropletCaustics((u_p).xz, u_keyDir);
var u_dropSh: f32 = select(mix(1.0f, (u_caust).x, u_topMask), 0.80f, u_underDroplet);
var u_causticAmt: f32 = (((u_caust).y * u_sh) * u_topMask);
var u_v: vec3f = (-u_rd);
var u_ndl: f32 = max(dot(u_n, u_keyDir), 0.0f);
var u_ndf: f32 = max(dot(u_n, u_fillDir), 0.0f);
var u_ndr: f32 = max(dot(u_n, u_rimDir), 0.0f);
var u_sssTint: vec3f = select(vec3f(0.72f, 0.22f, 0.12f), vec3f(0.32f), (u_uLightMode == 1i));
var u_wrapKey: f32 = u_sat(((dot(u_nBase, u_keyDir) + 0.46f) / 1.46f));
var u_sssTerm: f32 = (u_safePow(u_wrapKey, 1.4f) * (1.0f - (0.55f * u_ndl)));
var u_rimSSS: f32 = (u_safePow((1.0f - u_sat(dot(u_nBase, u_v))), 2.8f) * (0.35f + (0.65f * u_sat(((dot(u_v, (-u_keyDir)) * 0.5f) + 0.5f)))));
var u_sss: vec3f = (u_sssTint * ((((0.20f * u_sssTerm) * u_keyCol) * (0.4f + (0.6f * u_sh))) + ((0.28f * u_rimSSS) * ((u_keyCol * select(0.45f, 1.6f, (u_uLightMode == 3i))) + (u_rimCol * 0.65f)))));
var u_hemiAmb: vec3f = select(mix(vec3f(0.09f, 0.065f, 0.055f), vec3f(0.16f, 0.18f, 0.21f), vec3f((0.5f + (0.5f * (u_n).y)))), mix(vec3f(0.09f), vec3f(0.18f), vec3f((0.5f + (0.5f * (u_n).y)))), (u_uLightMode == 1i));
var u_causticLight: vec3f = (((u_keyCol * u_causticAmt) * select(0.85f, 0.62f, u_underDroplet)) * (0.45f + (0.55f * u_ndl)));
var u_diff: vec3f = (u_baseAlbedo * ((((u_hemiAmb + (((u_keyCol * u_ndl) * u_sh) * u_dropSh)) + u_causticLight) + ((u_fillCol * u_ndf) * 0.80f)) + ((u_rimCol * u_ndr) * 0.72f)));
var u_ndv: f32 = u_sat(dot(u_n, u_v));
var u_F_sebum: f32 = (0.026f + (0.974f * u_safePow((1.0f - u_ndv), 5.0f)));
var u_F_water: f32 = (0.020f + (0.980f * u_safePow((1.0f - u_ndv), 5.0f)));
var u_dryRough: f32 = (0.44f + (0.06f * (1.0f - ((u_relC).x * u_topMask))));
var u_wetRough: f32 = 0.072f;
var u_refl: vec3f = reflect(u_rd, u_n);
var u_envDry: vec3f = u_studioSky(u_refl, u_p, u_dryRough);
var u_envWet: vec3f = u_studioSky(u_refl, u_p, u_wetRough);
var u_specDry: vec3f = (((((u_keyCol * u_ggxSpec(u_n, u_v, u_keyDir, u_dryRough)) * u_sh) * u_dropSh) + ((u_fillCol * u_ggxSpec(u_n, u_v, u_fillDir, u_dryRough)) * 0.65f)) + ((u_rimCol * u_ggxSpec(u_n, u_v, u_rimDir, u_dryRough)) * 0.75f));
var u_specWet: vec3f = (((((u_keyCol * u_ggxSpec(u_n, u_v, u_keyDir, u_wetRough)) * u_sh) * u_dropSh) + ((u_fillCol * u_ggxSpec(u_n, u_v, u_fillDir, u_wetRough)) * 0.85f)) + ((u_rimCol * u_ggxSpec(u_n, u_v, u_rimDir, u_wetRough)) * 0.95f));
var u_specTotal: vec3f = mix((u_F_sebum * ((u_envDry * 0.30f) + (u_specDry * 0.55f))), (u_F_water * ((u_envWet * 0.88f) + (u_specWet * 1.25f))), vec3f(u_wetness));
var u_sideMask: f32 = st__smoothstep_f32((-0.08f), 0.02f, u_fp);
var u_col: vec3f = ((u_diff + u_sss) + u_specTotal);
u_col = (u_col * mix(1.0f, 0.80f, u_sideMask));
return max(vec3f(0.0f), u_col);
}
fn u_shadeDroplet(st__a0: vec3f, st__a1: vec3f, st__a2: vec3f, st__a3: f32, st__a4: f32) -> vec3f {
var u_p: vec3f = st__a0;
var u_n: vec3f = st__a1;
var u_rd: vec3f = st__a2;
var u_pxSize: f32 = st__a3;
var u_fwHint: f32 = st__a4;
var u_v: vec3f = (-u_rd);
var u_ndv: f32 = u_sat(dot(u_n, u_v));
var u_F: f32 = (0.0204f + (0.9796f * u_safePow((1.0f - u_ndv), 5.0f)));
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
u_getLights(u_p, &st__t6, &st__t7, &st__t8, &st__t9, &st__t10, &st__t11);
u_keyDir = st__t6;
u_keyCol = st__t7;
u_fillDir = st__t8;
u_fillCol = st__t9;
u_rimDir = st__t10;
u_rimCol = st__t11;
var u_refl: vec3f = reflect(u_rd, u_n);
var u_envRefl: vec3f = u_studioSky(u_refl, u_p, 0.022f);
var u_spec: vec3f = ((((u_keyCol * u_ggxSpec(u_n, u_v, u_keyDir, 0.028f)) * 1.35f) + ((u_fillCol * u_ggxSpec(u_n, u_v, u_fillDir, 0.036f)) * 0.90f)) + ((u_rimCol * u_ggxSpec(u_n, u_v, u_rimDir, 0.032f)) * 1.10f));
var u_reflectedCol: vec3f = ((u_envRefl * 0.92f) + u_spec);
var u_refrDir: vec3f = refract(u_rd, u_n, (1.0f / 1.333f));
if ((dot(u_refrDir, u_refrDir) < 1e-6f)) {
u_refrDir = u_rd;
}
u_refrDir = u_safeNorm(u_refrDir);
var u_tIn: f32 = 0.002f;
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 5i))) { break; }
{
{
var u_ds: f32 = u_skinSDF((u_p + (u_refrDir * u_tIn)));
if ((u_ds < 0.0004f)) {
break;
}
u_tIn = (u_tIn + max(0.001f, (u_ds * 0.9f)));
if ((u_tIn > 0.14f)) {
break;
}
}
}
continuing {
u_i = (u_i + 1i);
}
}
}
var u_pSkin: vec3f = (u_p + (u_refrDir * u_tIn));
var u_nSkin: vec3f = u_calcSkinNormal(u_pSkin, 0.0015f);
if ((dot(u_nSkin, (-u_refrDir)) < 0.08f)) {
u_nSkin = vec3f(0.0f, 1.0f, 0.0f);
}
var u_refractedSkin: vec3f = u_shadeSkin(u_pSkin, u_nSkin, u_refrDir, (u_pxSize * 0.85f), u_fwHint, true);
var u_oppLight: f32 = u_sat(((dot((-u_n), u_keyDir) * 0.65f) + 0.35f));
var u_domeEdge: f32 = st__smoothstep_f32(0.15f, 0.85f, (1.0f - u_ndv));
var u_internalCrescent: f32 = (u_safePow(u_oppLight, 2.2f) * u_domeEdge);
var u_internalGlow: vec3f = ((u_keyCol * (0.48f + (0.55f * select(0.6f, 1.4f, (u_uLightMode == 3i))))) * u_internalCrescent);
var u_transTint: vec3f = exp((((-vec3f(0.45f, 0.25f, 0.18f)) * u_tIn) * 1.2f));
var u_transmitted: vec3f = ((u_refractedSkin * u_transTint) + (u_internalGlow * mix(vec3f(0.88f, 0.72f, 0.60f), vec3f(0.95f), vec3f(select(0.45f, 1.0f, (u_uLightMode == 1i))))));
return max(vec3f(0.0f), (mix(u_transmitted, u_reflectedCol, vec3f(min(max((u_F * 1.15f), 0.02f), 0.96f))) + (u_spec * 0.35f)));
}
fn u_benchColor(st__a0: vec3f) -> vec3f {
var u_p: vec3f = st__a0;
var u_grain: f32 = ((u_vnoise2(((u_p).xz * 90.0f)) * 0.55f) + (u_vnoise2(((u_p).xz * 220.0f)) * 0.45f));
var u_base: vec3f = select(vec3f(0.165f, 0.172f, 0.186f), vec3f(0.23f), (u_uLightMode == 1i));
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
var u_sway: f32 = (0.04f * sin((u_iTime * 0.6f)));
if ((u_uCamMode == 1i)) {
{
(*u_ro) = vec3f(((-0.08f) + (u_sway * 0.3f)), 0.96f, 0.88f);
(*u_ta) = vec3f((-0.02f), 0.31f, (-0.02f));
(*u_focal) = 4.65f;
}
} else {
{
(*u_ro) = vec3f(((-0.18f) + u_sway), 1.72f, 2.08f);
(*u_ta) = vec3f(0.0f, 0.23f, 0.02f);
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
var st__t12: vec3f = u_ro;
var st__t13: vec3f = u_ta;
var st__t14: f32 = u_focal;
u_getCamera(&st__t12, &st__t13, &st__t14);
u_ro = st__t12;
u_ta = st__t13;
u_focal = st__t14;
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
var u_dSkin: f32 = u_skinSDF(u_p);
var u_dDrop: f32 = u_dropletsSDF(u_p);
if ((u_dDrop < (u_dSkin + 0.0006f))) {
{
var u_n: vec3f = u_calcNormal(u_p, min(max((u_pxSize * 0.65f), 0.00035f), 0.0015f));
return u_shadeDroplet(u_p, u_n, u_rd, u_pxSize, u_fwHint);
}
} else {
{
var u_n: vec3f = u_calcSkinNormal(u_p, min(max((u_pxSize * 0.85f), 0.0005f), 0.0020f));
return u_shadeSkin(u_p, u_n, u_rd, u_pxSize, u_fwHint, false);
}
}
}
}
if ((u_floorT >= u_FAR)) {
{
return (u_studioSky(u_rd, vec3f(0.0f), 0.75f) * 0.22f);
}
}
var u_fp: vec3f = (u_ro + (u_rd * u_floorT));
var u_keyDir: vec3f;
var u_keyCol: vec3f;
var u_fillDir: vec3f;
var u_fillCol: vec3f;
var u_rimDir: vec3f;
var u_rimCol: vec3f;
var st__t15: vec3f = u_keyDir;
var st__t16: vec3f = u_keyCol;
var st__t17: vec3f = u_fillDir;
var st__t18: vec3f = u_fillCol;
var st__t19: vec3f = u_rimDir;
var st__t20: vec3f = u_rimCol;
u_getLights(u_fp, &st__t15, &st__t16, &st__t17, &st__t18, &st__t19, &st__t20);
u_keyDir = st__t15;
u_keyCol = st__t16;
u_fillDir = st__t17;
u_fillCol = st__t18;
u_rimDir = st__t19;
u_rimCol = st__t20;
var u_sh: f32 = u_softShadow((u_fp + vec3f(0.0f, 0.004f, 0.0f)), u_keyDir, 2.4f, 5.2f);
var u_contactAO: f32 = mix(0.28f, 1.0f, st__smoothstep_f32((-0.01f), 0.20f, u_skinFootprint((u_fp).xz)));
var u_vig: f32 = (0.42f + (0.64f * exp(((-0.15f) * dot((u_fp).xz, (u_fp).xz)))));
var u_bCol: vec3f = u_benchColor(u_fp);
var u_nFloor: vec3f = vec3f(0.0f, 1.0f, 0.0f);
var u_floorLit: vec3f = ((u_bCol * u_vig) * (((0.25f * u_contactAO) + ((((0.75f * max((u_keyDir).y, 0.0f)) * u_keyCol) * u_sh) * (0.45f + (0.55f * u_contactAO)))) + (((0.22f * max((u_fillDir).y, 0.0f)) * u_fillCol) * u_contactAO)));
var u_ndv: f32 = u_sat((-(u_rd).y));
var u_F: f32 = (0.02f + (0.16f * u_safePow((1.0f - u_ndv), 4.0f)));
u_floorLit = (u_floorLit + (((((u_F * u_studioSky(reflect(u_rd, u_nFloor), u_fp, 0.68f)) * 0.18f) * u_sh) * u_contactAO) * u_vig));
var u_fog: f32 = st__smoothstep_f32(3.6f, 13.0f, u_floorT);
var u_bgCol: vec3f = select(vec3f(0.082f, 0.088f, 0.100f), vec3f(0.11f), (u_uLightMode == 1i));
return mix(max(vec3f(0.0f), u_floorLit), u_bgCol, vec3f(u_fog));
}
fn u_main() {
var u_screenUV: vec2f = ((st__fragCoord).xy / max((u_iResolution).xy, vec2f(1.0f)));
var u_fwHint: f32 = (length(fwidth(u_screenUV)) * 1.4f);
var u_c0: vec3f = u_renderSample(vec2f((-0.24f), 0.18f), u_fwHint);
var u_c1: vec3f = u_renderSample(vec2f(0.24f, (-0.18f)), u_fwHint);
var u_linear: vec3f = max(vec3f(0.0f), (0.5f * (u_c0 + u_c1)));
var u_mapped: vec3f = u_acesFilm((u_linear * 0.94f));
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
