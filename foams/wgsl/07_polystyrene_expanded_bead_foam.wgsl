// Ported from foams/lib/07_polystyrene_expanded_bead_foam.glsl with glsl-to-wgsl (naga-backed)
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
const u_BEAD_SCALE: f32 = 8.4f;
struct t_BeadInfo {
  u_dist: f32,
  u_vorEdge: f32,
  u_beadHash: f32,
  u_isFracture: f32,
  u_beadDepth: f32,
  u_cellId: vec3f,
}
struct st__Out {
  @location(0) u_fragColor: vec4f,
}
fn st__smoothstep_f32(a: f32, b: f32, x: f32) -> f32 { let up = select(x >= a, x <= a, (bitcast<u32>(b) & ~bitcast<u32>(a) & u32(0x80000000u)) != u32(0u)); let t = select(clamp((x - a) / (b - a), f32(0.0f), f32(1.0f)), select(f32(0.0f), f32(1.0f), up), a == b); return t * t * (3.0f - 2.0f * t); }
fn st__rt_f32(x: f32) -> f32 { return x; }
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
fn u_hash12(st__a0: vec2f) -> f32 {
var u_p: vec2f = st__a0;
var u_p3: vec3f = fract(((u_p).xyx * 0.1031f));
u_p3 = (u_p3 + dot(u_p3, ((u_p3).yzx + 33.33f)));
return fract((((u_p3).x + (u_p3).y) * (u_p3).z));
}
fn u_valueNoise3D(st__a0: vec3f) -> f32 {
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
if (!((u_i < 3i))) { break; }
{
{
u_v = (u_v + (u_a * u_valueNoise3D(u_p)));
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
fn u_sdBox(st__a0: vec3f, st__a1: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_b: vec3f = st__a1;
var u_q: vec3f = (abs(u_p) - u_b);
return (length(max(u_q, vec3f(0.0f))) + min(max((u_q).x, max((u_q).y, (u_q).z)), 0.0f));
}
fn u_sdRoundBox(st__a0: vec3f, st__a1: vec3f, st__a2: f32) -> f32 {
var u_p: vec3f = st__a0;
var u_b: vec3f = st__a1;
var u_r: f32 = st__a2;
return (u_sdBox(u_p, (u_b - u_r)) - u_r);
}
fn u_rot2(st__a0: f32) -> mat2x2f {
var u_a: f32 = st__a0;
var u_c: f32 = cos(u_a);
var u_s: f32 = sin(u_a);
return mat2x2f(u_c, (-u_s), u_s, u_c);
}
fn u_fracturePlaneX(st__a0: vec2f) -> f32 {
var u_yz: vec2f = st__a0;
return (((0.24f + (0.11f * sin((((u_yz).y * 2.6f) + 0.4f)))) + (0.06f * cos((((u_yz).x * 4.5f) - ((u_yz).y * 1.9f))))) + (0.035f * sin((((u_yz).y * 6.4f) - 0.8f))));
}
fn u_sdMoldedBlock(st__a0: vec3f) -> f32 {
var u_q: vec3f = st__a0;
var u_qt: vec3f = u_q;
var u_draft: f32 = (1.0f + (0.042f * min(max(((u_q).y / 0.72f), 0.0f), 1.0f)));
let st__t0: vec2f = (u_qt.xz * u_draft);
u_qt.x = st__t0.x;
u_qt.z = st__t0.y;
var u_base: f32 = u_sdRoundBox((u_qt - vec3f(0.0f, 0.36f, 0.0f)), vec3f(1.18f, 0.36f, 0.72f), 0.042f);
var u_qr: vec3f = (u_q - vec3f((-0.46f), 0.67f, 0.0f));
let st__t1: vec2f = (u_qr.xz * (1.0f - (0.14f * min(max((((u_qr).y + 0.15f) / 0.25f), 0.0f), 1.0f))));
u_qr.x = st__t1.x;
u_qr.z = st__t1.y;
var u_recess: f32 = u_sdRoundBox(u_qr, vec3f(0.46f, 0.14f, 0.42f), 0.035f);
u_base = u_smax(u_base, (-u_recess), 0.022f);
var u_qc: vec3f = (u_q - vec3f(0.68f, 0.69f, 0.0f));
var u_chan: f32 = u_sdRoundBox(u_qc, vec3f(0.24f, 0.08f, 0.34f), 0.025f);
u_base = u_smax(u_base, (-u_chan), 0.018f);
var u_qs: vec3f = u_q;
u_qs.z = (abs((u_qs).z) - 0.72f);
var u_slotL: f32 = u_sdRoundBox((u_qs - vec3f((-0.58f), 0.36f, 0.0f)), vec3f(0.11f, 0.24f, 0.055f), 0.022f);
var u_slotR: f32 = u_sdRoundBox((u_qs - vec3f(0.66f, 0.36f, 0.0f)), vec3f(0.10f, 0.24f, 0.055f), 0.022f);
u_base = u_smax(u_base, (-min(u_slotL, u_slotR)), 0.014f);
return u_base;
}
fn u_toRightPieceLocal(st__a0: vec3f) -> vec3f {
var u_p: vec3f = st__a0;
var u_openAmt: f32 = min(max(u_uOpen, 0.0f), 1.0f);
var u_gap: f32 = (0.17f + (0.44f * u_openAmt));
var u_yaw: f32 = (-(0.11f + (0.24f * u_openAmt)));
var u_zShift: f32 = (0.05f + (0.13f * u_openAmt));
var u_pivot: vec3f = vec3f((0.55f + u_gap), 0.0f, ((-0.35f) + u_zShift));
var u_q: vec3f = (u_p - u_pivot);
let st__t2: vec2f = (u_rot2((-u_yaw)) * (u_q).xz);
u_q.x = st__t2.x;
u_q.z = st__t2.y;
u_q = (u_q + vec3f(0.55f, 0.0f, (-0.35f)));
return u_q;
}
fn u_evalEPSPiece(st__a0: vec3f, st__a1: bool) -> t_BeadInfo {
var u_q: vec3f = st__a0;
var u_sideA: bool = st__a1;
var u_info: t_BeadInfo;
u_info.u_vorEdge = 1.0f;
u_info.u_beadHash = 0.5f;
u_info.u_isFracture = 0.0f;
u_info.u_beadDepth = 0.0f;
u_info.u_cellId = vec3f(0.0f);
var u_dMold: f32 = u_sdMoldedBlock(u_q);
var u_fpx: f32 = u_fracturePlaneX((u_q).yz);
var u_planeDist: f32 = select((u_fpx - (u_q).x), ((u_q).x - u_fpx), u_sideA);
var u_dBound: f32 = max(u_dMold, (u_planeDist - 0.14f));
if ((u_dBound > 0.16f)) {
{
u_info.u_dist = (u_dBound - 0.04f);
return u_info;
}
}
var u_g: vec3f = (u_q * u_BEAD_SCALE);
var u_ip: vec3f = floor(u_g);
var u_dOwn: f32 = 1e5f;
var u_dOther: f32 = 1e5f;
var u_f1: f32 = 1e5f;
var u_f2: f32 = 1e5f;
var u_bestCell: vec3f = u_ip;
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
var u_cell: vec3f = (u_ip + vec3f(f32(u_x), f32(u_y), f32(u_z)));
var u_rnd: vec3f = u_hash33(u_cell);
var u_center: vec3f = ((u_cell + 0.19f) + (0.62f * u_rnd));
var u_diff: vec3f = (u_g - u_center);
var u_d: f32 = length(u_diff);
if ((u_d < u_f1)) {
{
u_f2 = u_f1;
u_f1 = u_d;
u_bestCell = u_cell;
}
} else {
if ((u_d < u_f2)) {
{
u_f2 = u_d;
}
}
}
var u_cWorld: vec3f = (u_center / u_BEAD_SCALE);
var u_beadOnA: bool = ((u_cWorld).x < u_fracturePlaneX((u_cWorld).yz));
var u_rad: f32 = (0.555f + (0.075f * u_hash13((u_cell + 19.7f))));
var u_dSphere: f32 = (u_d - u_rad);
if ((u_beadOnA == u_sideA)) {
{
u_dOwn = u_smin(u_dOwn, u_dSphere, 0.075f);
}
} else {
{
u_dOther = u_smin(u_dOther, (u_d - (u_rad * 0.93f)), 0.065f);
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
var u_vorEdge: f32 = max((u_f2 - u_f1), 0.0f);
var u_bHash: f32 = u_hash13((u_bestCell + 7.13f));
var u_dOwnW: f32 = (u_dOwn / u_BEAD_SCALE);
var u_dOtherW: f32 = (u_dOther / u_BEAD_SCALE);
var u_dCore: f32 = (u_planeDist + 0.044f);
var u_dFrac: f32 = u_smin(u_dCore, u_dOwnW, 0.009f);
u_dFrac = u_smax(u_dFrac, ((-u_dOtherW) - 0.002f), 0.007f);
var u_seamGroove: f32 = (0.0058f * st__smoothstep_f32(0.15f, 0.0f, u_vorEdge));
var u_tileRelief: f32 = ((u_bHash - 0.5f) * 0.0024f);
var u_pillow: f32 = (0.0018f * st__smoothstep_f32(0.0f, 0.42f, u_f1));
var u_dMoldDetailed: f32 = (((u_dMold + u_seamGroove) + u_tileRelief) + u_pillow);
var u_dPiece: f32 = u_smax(u_dMoldDetailed, u_dFrac, 0.0055f);
u_info.u_dist = u_dPiece;
u_info.u_vorEdge = u_vorEdge;
u_info.u_beadHash = u_bHash;
u_info.u_isFracture = st__smoothstep_f32((-0.012f), 0.012f, (u_dFrac - u_dMoldDetailed));
u_info.u_beadDepth = min(max(u_f1, 0.0f), 1.0f);
u_info.u_cellId = u_bestCell;
return u_info;
}
fn u_sdStrayBeads(st__a0: vec3f, u_strayHash: ptr<function, f32>) -> f32 {
var u_p: vec3f = st__a0;
var u_d: f32 = 1e5f;
(*u_strayHash) = 0.5f;
var u_openAmt: f32 = min(max(u_uOpen, 0.0f), 1.0f);
var u_beads: array<vec4f, 10>;
u_beads[0i] = vec4f((0.30f + (0.14f * u_openAmt)), 0.044f, 0.52f, 0.048f);
u_beads[1i] = vec4f((0.42f + (0.20f * u_openAmt)), 0.041f, 0.86f, 0.044f);
u_beads[2i] = vec4f((0.16f + (0.06f * u_openAmt)), 0.046f, 0.92f, 0.050f);
u_beads[3i] = vec4f((0.56f + (0.24f * u_openAmt)), 0.039f, 0.66f, 0.042f);
u_beads[4i] = vec4f((0.36f + (0.16f * u_openAmt)), 0.048f, 0.14f, 0.051f);
u_beads[5i] = vec4f((0.24f + (0.10f * u_openAmt)), 0.037f, (-0.22f), 0.040f);
u_beads[6i] = vec4f((-0.18f), 0.042f, 0.88f, 0.045f);
u_beads[7i] = vec4f((0.84f + (0.34f * u_openAmt)), 0.043f, 0.96f, 0.046f);
u_beads[8i] = vec4f((-0.04f), 0.165f, 0.745f, 0.041f);
u_beads[9i] = vec4f((0.32f + (0.14f * u_openAmt)), 0.045f, 0.62f, 0.047f);
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 10i))) { break; }
{
{
var u_c: vec3f = (u_beads[u_i]).xyz;
var u_r: f32 = (u_beads[u_i]).w;
var u_q: vec3f = (u_p - u_c);
u_q.y = (u_q.y * 1.06f);
var u_di: f32 = (length(u_q) - u_r);
if ((u_di < u_d)) {
{
u_d = u_di;
(*u_strayHash) = fract(((f32(u_i) * 0.371f) + 0.19f));
}
}
}
}
continuing {
u_i = (u_i + 1i);
}
}
}
return u_d;
}
fn u_mapHero(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_a: t_BeadInfo = u_evalEPSPiece(u_p, true);
var u_qB: vec3f = u_toRightPieceLocal(u_p);
var u_b: t_BeadInfo = u_evalEPSPiece(u_qB, false);
var u_sh: f32;
var st__t3: f32 = u_sh;
let st__t4: f32 = u_sdStrayBeads(u_p, &st__t3);
u_sh = st__t3;
var u_dStray: f32 = st__t4;
return min(min(u_a.u_dist, u_b.u_dist), u_dStray);
}
fn u_mapScene(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
return min(u_mapHero(u_p), (u_p).y);
}
fn u_evalHeroDetails(st__a0: vec3f, u_best: ptr<function, t_BeadInfo>, u_isStray: ptr<function, bool>) {
var u_p: vec3f = st__a0;
var u_a: t_BeadInfo = u_evalEPSPiece(u_p, true);
var u_qB: vec3f = u_toRightPieceLocal(u_p);
var u_b: t_BeadInfo = u_evalEPSPiece(u_qB, false);
var u_sh: f32;
var st__t5: f32 = u_sh;
let st__t6: f32 = u_sdStrayBeads(u_p, &st__t5);
u_sh = st__t5;
var u_dStray: f32 = st__t6;
(*u_isStray) = false;
if ((u_a.u_dist <= u_b.u_dist)) {
{
(*u_best) = u_a;
}
} else {
{
(*u_best) = u_b;
}
}
if ((u_dStray < (*u_best).u_dist)) {
{
(*u_isStray) = true;
(*u_best).u_dist = u_dStray;
(*u_best).u_vorEdge = 1.0f;
(*u_best).u_beadHash = u_sh;
(*u_best).u_isFracture = 1.0f;
(*u_best).u_beadDepth = 0.35f;
}
}
}
fn u_calcNormal(st__a0: vec3f) -> vec3f {
var u_p: vec3f = st__a0;
const u_k: vec2f = vec2f(1.0f, (-1.0f));
const u_h: f32 = 0.0012f;
return normalize((((((u_k).xyy * u_mapScene((u_p + ((u_k).xyy * st__rt_f32(u_h))))) + ((u_k).yyx * u_mapScene((u_p + ((u_k).yyx * st__rt_f32(u_h)))))) + ((u_k).yxy * u_mapScene((u_p + ((u_k).yxy * st__rt_f32(u_h)))))) + ((u_k).xxx * u_mapScene((u_p + ((u_k).xxx * st__rt_f32(u_h)))))));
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
u_res = min(u_res, ((u_k * u_h) / u_t));
if (((u_res < 0.002f) | (u_t > u_tMax))) {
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
var u_n: vec3f = st__a1;
var u_occ: f32 = 0.0f;
var u_sca: f32 = 1.0f;
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 5i))) { break; }
{
{
var u_h: f32 = (0.018f + (0.052f * f32(u_i)));
var u_d: f32 = u_mapScene((u_p + (u_n * u_h)));
u_occ = (u_occ + ((u_h - u_d) * u_sca));
u_sca = (u_sca * 0.72f);
}
}
continuing {
u_i = (u_i + 1i);
}
}
}
return min(max((1.0f - (2.4f * u_occ)), 0.08f), 1.0f);
}
fn u_calcSubsurface(st__a0: vec3f, st__a1: vec3f, st__a2: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_n: vec3f = st__a1;
var u_lDir: vec3f = st__a2;
var u_s1: f32 = min(max((u_mapHero((u_p + (u_lDir * 0.075f))) / 0.075f), 0.0f), 1.0f);
var u_s2: f32 = min(max((u_mapHero((u_p + (u_lDir * 0.19f))) / 0.19f), 0.0f), 1.0f);
var u_s3: f32 = min(max(((u_mapHero((u_p - (u_n * 0.09f))) / 0.09f) + 1.0f), 0.0f), 1.0f);
return min(max((((0.45f * u_s1) + (0.35f * u_s2)) + (0.20f * u_s3)), 0.0f), 1.0f);
}
fn u_studioEnv(st__a0: vec3f, st__a1: i32) -> vec3f {
var u_rd: vec3f = st__a0;
var u_lightMode: i32 = st__a1;
var u_up: f32 = min(max((u_rd).y, (-1.0f)), 1.0f);
var u_lowCol: vec3f = vec3f(0.032f, 0.035f, 0.042f);
var u_midCol: vec3f = vec3f(0.068f, 0.074f, 0.086f);
var u_highCol: vec3f = vec3f(0.135f, 0.145f, 0.165f);
if ((u_lightMode == 1i)) {
{
u_lowCol = vec3f(0.036f);
u_midCol = vec3f(0.076f);
u_highCol = vec3f(0.148f);
}
}
var u_col: vec3f = mix(u_lowCol, u_midCol, vec3f(st__smoothstep_f32((-0.25f), 0.18f, u_up)));
u_col = mix(u_col, u_highCol, vec3f(st__smoothstep_f32(0.18f, 0.85f, u_up)));
var u_topBox: f32 = (st__smoothstep_f32(0.55f, 0.88f, (u_rd).y) * st__smoothstep_f32(0.65f, 0.15f, abs((u_rd).x)));
var u_topCol: vec3f = select(vec3f(0.84f, 0.87f, 0.92f), vec3f(0.85f), (u_lightMode == 1i));
u_col = (u_col + ((u_topCol * u_topBox) * 0.65f));
var u_keyBoxDir: vec3f = normalize(vec3f((-0.62f), 0.58f, 0.52f));
if ((u_lightMode == 2i)) {
u_keyBoxDir = normalize(vec3f((-0.88f), 0.22f, 0.42f));
}
if ((u_lightMode == 3i)) {
u_keyBoxDir = normalize(vec3f(0.18f, 0.42f, (-0.88f)));
}
var u_keyBox: f32 = st__smoothstep_f32(0.76f, 0.95f, dot(u_rd, u_keyBoxDir));
var u_keyTint: vec3f = select(vec3f(1.0f, 0.98f, 0.95f), vec3f(1.0f), (u_lightMode == 1i));
u_col = (u_col + ((u_keyTint * u_keyBox) * 1.15f));
var u_fillBoxDir: vec3f = normalize(vec3f(0.76f, 0.42f, 0.48f));
var u_fillBox: f32 = st__smoothstep_f32(0.70f, 0.94f, dot(u_rd, u_fillBoxDir));
var u_fillTint: vec3f = select(vec3f(0.68f, 0.74f, 0.84f), vec3f(0.72f), (u_lightMode == 1i));
u_col = (u_col + ((u_fillTint * u_fillBox) * 0.48f));
var u_negFlagL: f32 = st__smoothstep_f32(0.75f, 0.95f, dot(u_rd, normalize(vec3f((-0.96f), 0.08f, (-0.25f)))));
var u_negFlagR: f32 = st__smoothstep_f32(0.75f, 0.95f, dot(u_rd, normalize(vec3f(0.95f, 0.06f, (-0.28f)))));
u_col = (u_col * (1.0f - (0.58f * max(u_negFlagL, u_negFlagR))));
return u_col;
}
fn u_D_GGX(st__a0: f32, st__a1: f32) -> f32 {
var u_NdotH: f32 = st__a0;
var u_rough: f32 = st__a1;
var u_a: f32 = (u_rough * u_rough);
var u_a2: f32 = (u_a * u_a);
var u_d: f32 = (((u_NdotH * u_NdotH) * (u_a2 - 1.0f)) + 1.0f);
return (u_a2 / (((u_PI * u_d) * u_d) + 1e-6f));
}
fn u_G_Smith(st__a0: f32, st__a1: f32, st__a2: f32) -> f32 {
var u_NdotV: f32 = st__a0;
var u_NdotL: f32 = st__a1;
var u_rough: f32 = st__a2;
var u_r: f32 = (u_rough + 1.0f);
var u_k: f32 = ((u_r * u_r) / 8.0f);
var u_gv: f32 = (u_NdotV / ((u_NdotV * (1.0f - u_k)) + u_k));
var u_gl: f32 = (u_NdotL / ((u_NdotL * (1.0f - u_k)) + u_k));
return (u_gv * u_gl);
}
fn u_F_Schlick(st__a0: f32, st__a1: vec3f) -> vec3f {
var u_cosTheta: f32 = st__a0;
var u_F0: vec3f = st__a1;
return (u_F0 + ((1.0f - u_F0) * pow(min(max((1.0f - u_cosTheta), 0.0f), 1.0f), 5.0f)));
}
fn u_acesFilm(st__a0: vec3f) -> vec3f {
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
var u_openAmt: f32 = min(max(u_uOpen, 0.0f), 1.0f);
var u_ro: vec3f;
var u_ta: vec3f;
var u_fov: f32;
if ((u_uCamMode == 1i)) {
{
u_ro = vec3f((0.48f + (0.14f * u_openAmt)), 0.96f, 1.56f);
u_ta = vec3f((0.28f + (0.10f * u_openAmt)), 0.42f, 0.24f);
u_fov = 1.95f;
}
} else {
{
u_ro = vec3f((0.55f + (0.15f * u_openAmt)), 1.72f, 3.05f);
u_ta = vec3f((0.12f + (0.12f * u_openAmt)), 0.34f, 0.04f);
u_fov = 1.48f;
}
}
var u_cw: vec3f = normalize((u_ta - u_ro));
var u_cu: vec3f = normalize(cross(u_cw, vec3f(0.0f, 1.0f, 0.0f)));
var u_cv: vec3f = cross(u_cu, u_cw);
var u_rd: vec3f = normalize(((((u_uv).x * u_cu) + ((u_uv).y * u_cv)) + (u_fov * u_cw)));
var u_t: f32 = 0.0f;
var u_tMax: f32 = 16.0f;
var u_hit: bool = false;
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 110i))) { break; }
{
{
var u_p: vec3f = (u_ro + (u_rd * u_t));
var u_d: f32 = u_mapScene(u_p);
if ((u_d < 0.0008f)) {
{
u_hit = true;
break;
}
}
u_t = (u_t + (u_d * 0.92f));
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
var u_col: vec3f = u_studioEnv(u_rd, u_uLightMode);
if (u_hit) {
{
var u_p: vec3f = (u_ro + (u_rd * u_t));
var u_dHero: f32 = u_mapHero(u_p);
var u_isBench: bool = ((u_p).y <= (u_dHero + 0.001f));
var u_N: vec3f = u_calcNormal(u_p);
var u_V: vec3f = (-u_rd);
var u_keyDir: vec3f;
var u_fillDir: vec3f;
var u_rimDir: vec3f;
var u_keyCol: vec3f;
var u_fillCol: vec3f;
var u_rimCol: vec3f;
var u_keyShadowK: f32 = 14.0f;
if ((u_uLightMode == 1i)) {
{
u_keyDir = normalize(vec3f((-0.62f), 0.80f, 0.56f));
u_fillDir = normalize(vec3f(0.78f, 0.48f, 0.42f));
u_rimDir = normalize(vec3f(0.15f, 0.62f, (-0.82f)));
u_keyCol = vec3f(1.58f);
u_fillCol = vec3f(0.46f);
u_rimCol = vec3f(0.62f);
}
} else {
if ((u_uLightMode == 2i)) {
{
u_keyDir = normalize(vec3f((-0.88f), 0.24f, 0.42f));
u_fillDir = normalize(vec3f(0.74f, 0.46f, 0.48f));
u_rimDir = normalize(vec3f(0.25f, 0.52f, (-0.82f)));
u_keyCol = vec3f(1.85f, 1.78f, 1.68f);
u_fillCol = vec3f(0.34f, 0.37f, 0.43f);
u_rimCol = vec3f(0.55f, 0.58f, 0.65f);
u_keyShadowK = 18.0f;
}
} else {
if ((u_uLightMode == 3i)) {
{
u_keyDir = normalize(vec3f(0.22f, 0.48f, (-0.85f)));
u_fillDir = normalize(vec3f((-0.55f), 0.65f, 0.55f));
u_rimDir = normalize(vec3f(0.75f, 0.35f, (-0.56f)));
u_keyCol = vec3f(2.05f, 1.98f, 1.90f);
u_fillCol = vec3f(0.52f, 0.55f, 0.60f);
u_rimCol = vec3f(0.85f, 0.88f, 0.94f);
u_keyShadowK = 12.0f;
}
} else {
{
u_keyDir = normalize(vec3f((-0.60f), 0.82f, 0.55f));
u_fillDir = normalize(vec3f(0.78f, 0.46f, 0.44f));
u_rimDir = normalize(vec3f(0.18f, 0.58f, (-0.80f)));
u_keyCol = vec3f(1.62f, 1.59f, 1.54f);
u_fillCol = vec3f(0.44f, 0.47f, 0.54f);
u_rimCol = vec3f(0.62f, 0.65f, 0.72f);
}
}
}
}
var u_shKey: f32 = u_calcSoftShadow((u_p + (u_N * 0.014f)), u_keyDir, 5.5f, u_keyShadowK);
var u_shFill: f32 = u_calcSoftShadow((u_p + (u_N * 0.014f)), u_fillDir, 4.5f, 7.0f);
var u_ao: f32 = u_calcAO(u_p, u_N);
if (u_isBench) {
{
var u_grain: f32 = u_fbm3(vec3f(((u_p).xz * 7.5f), 1.3f));
var u_micro: f32 = u_valueNoise3D(vec3f(((u_p).xz * 38.0f), 2.7f));
var u_baseAlbedo: vec3f = select(vec3f(0.048f, 0.051f, 0.058f), vec3f(0.052f), (u_uLightMode == 1i));
var u_albedo: vec3f = (u_baseAlbedo * ((0.86f + (0.24f * u_grain)) + (0.08f * u_micro)));
var u_bN: vec3f = normalize((u_N + vec3f(((u_valueNoise3D(vec3f(((u_p).xz * 26.0f), 0.0f)) - 0.5f) * 0.035f), 0.0f, ((u_valueNoise3D(vec3f((((u_p).xz * 26.0f) + 13.7f), 0.0f)) - 0.5f) * 0.035f))));
var u_rough: f32 = min(max((0.46f + (0.14f * u_grain)), 0.32f), 0.72f);
var u_F0: vec3f = vec3f(0.035f);
var u_NdotV: f32 = max(dot(u_bN, u_V), 0.001f);
var u_lit: vec3f = vec3f(0.0f);
var u_lDirs: array<vec3f, 3>;
var u_lCols: array<vec3f, 3>;
var u_lShs: array<f32, 3>;
u_lDirs[0i] = u_keyDir;
u_lCols[0i] = u_keyCol;
u_lShs[0i] = u_shKey;
u_lDirs[1i] = u_fillDir;
u_lCols[1i] = u_fillCol;
u_lShs[1i] = u_shFill;
u_lDirs[2i] = u_rimDir;
u_lCols[2i] = u_rimCol;
u_lShs[2i] = 1.0f;
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 3i))) { break; }
{
{
var u_L: vec3f = u_lDirs[u_i];
var u_NdotL: f32 = max(dot(u_bN, u_L), 0.0f);
var u_H: vec3f = normalize((u_V + u_L));
var u_NdotH: f32 = max(dot(u_bN, u_H), 0.0f);
var u_VdotH: f32 = max(dot(u_V, u_H), 0.0f);
var u_D: f32 = u_D_GGX(u_NdotH, u_rough);
var u_G: f32 = u_G_Smith(u_NdotV, max(u_NdotL, 0.001f), u_rough);
var u_F: vec3f = u_F_Schlick(u_VdotH, u_F0);
var u_spec: vec3f = (((u_D * u_G) * u_F) / (((4.0f * u_NdotV) * max(u_NdotL, 0.001f)) + 1e-4f));
var u_diff: vec3f = (((1.0f - u_F) * u_albedo) / u_PI);
u_lit = (u_lit + ((((u_diff + u_spec) * u_lCols[u_i]) * u_NdotL) * u_lShs[u_i]));
}
}
continuing {
u_i = (u_i + 1i);
}
}
}
var u_R: vec3f = reflect((-u_V), u_bN);
var u_envSpec: vec3f = ((u_studioEnv(u_R, u_uLightMode) * u_F_Schlick(u_NdotV, u_F0)) * (1.0f - (u_rough * 0.65f)));
var u_envDiff: vec3f = ((u_studioEnv(u_bN, u_uLightMode) * u_albedo) * 0.85f);
var u_bounceProx: f32 = exp(((-max(u_dHero, 0.0f)) * 3.8f));
var u_foamBounce: vec3f = ((select(vec3f(0.034f, 0.035f, 0.037f), vec3f(0.035f), (u_uLightMode == 1i)) * u_bounceProx) * (0.35f + (0.65f * u_shKey)));
u_col = ((u_lit + ((u_envDiff + u_envSpec) * u_ao)) + u_foamBounce);
var u_fog: f32 = st__smoothstep_f32(3.8f, 12.5f, length((u_p).xz));
u_col = mix(u_col, u_studioEnv(u_rd, u_uLightMode), vec3f(u_fog));
}
} else {
{
var u_bi: t_BeadInfo;
var u_isStray: bool;
var st__t7: t_BeadInfo = u_bi;
var st__t8: bool = u_isStray;
u_evalHeroDetails(u_p, &st__t7, &st__t8);
u_bi = st__t7;
u_isStray = st__t8;
var u_epsMicro: f32 = 0.004f;
var u_n0: f32 = u_fbm3(((u_p * 48.0f) + (u_bi.u_cellId * 1.7f)));
var u_nx: f32 = u_fbm3((((u_p + vec3f(u_epsMicro, 0.0f, 0.0f)) * 48.0f) + (u_bi.u_cellId * 1.7f)));
var u_ny: f32 = u_fbm3((((u_p + vec3f(0.0f, u_epsMicro, 0.0f)) * 48.0f) + (u_bi.u_cellId * 1.7f)));
var u_nz: f32 = u_fbm3((((u_p + vec3f(0.0f, 0.0f, u_epsMicro)) * 48.0f) + (u_bi.u_cellId * 1.7f)));
var u_microGrad: vec3f = (vec3f((u_nx - u_n0), (u_ny - u_n0), (u_nz - u_n0)) / u_epsMicro);
var u_bumpAmp: f32 = mix(0.011f, 0.018f, u_bi.u_isFracture);
var u_foamN: vec3f = normalize((u_N - (u_microGrad * u_bumpAmp)));
var u_seamMask: f32 = ((1.0f - u_bi.u_isFracture) * st__smoothstep_f32(0.16f, 0.0f, u_bi.u_vorEdge));
var u_seamAO: f32 = (1.0f - (0.34f * u_seamMask));
var u_totalAO: f32 = (u_ao * u_seamAO);
var u_baseWhite: vec3f = select(vec3f(0.835f, 0.842f, 0.852f), vec3f(0.83f), (u_uLightMode == 1i));
var u_albedo: vec3f = (u_baseWhite * (0.955f + (0.065f * u_bi.u_beadHash)));
u_albedo = (u_albedo * mix(1.0f, 1.03f, u_bi.u_isFracture));
if ((u_uLightMode != 1i)) {
{
u_albedo = mix(u_albedo, (u_albedo * vec3f(0.92f, 0.94f, 0.98f)), vec3f((u_seamMask * 0.65f)));
}
}
var u_roughMain: f32 = min(max(((mix(0.42f, 0.54f, u_bi.u_isFracture) + ((u_bi.u_beadHash - 0.5f) * 0.09f)) + ((u_n0 - 0.5f) * 0.06f)), 0.30f), 0.68f);
var u_roughSheen: f32 = 0.22f;
var u_F0: vec3f = vec3f(0.032f);
var u_NdotV: f32 = max(dot(u_foamN, u_V), 0.001f);
var u_sssKey: f32 = u_calcSubsurface(u_p, u_N, u_keyDir);
var u_sssRim: f32 = u_calcSubsurface(u_p, u_N, u_rimDir);
var u_sssTint: vec3f = select(vec3f(0.98f, 0.96f, 0.92f), vec3f(0.92f), (u_uLightMode == 1i));
var u_lit: vec3f = vec3f(0.0f);
var u_lDirs: array<vec3f, 3>;
var u_lCols: array<vec3f, 3>;
var u_lShs: array<f32, 3>;
u_lDirs[0i] = u_keyDir;
u_lCols[0i] = u_keyCol;
u_lShs[0i] = u_shKey;
u_lDirs[1i] = u_fillDir;
u_lCols[1i] = u_fillCol;
u_lShs[1i] = u_shFill;
u_lDirs[2i] = u_rimDir;
u_lCols[2i] = u_rimCol;
u_lShs[2i] = 1.0f;
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 3i))) { break; }
{
{
var u_L: vec3f = u_lDirs[u_i];
var u_rawNdotL: f32 = dot(u_foamN, u_L);
var u_NdotL: f32 = max(u_rawNdotL, 0.0f);
var u_wrap: f32 = min(max(((u_rawNdotL + 0.38f) / 1.38f), 0.0f), 1.0f);
var u_shSoft: f32 = mix(u_lShs[u_i], 1.0f, 0.14f);
var u_H: vec3f = normalize((u_V + u_L));
var u_NdotH: f32 = max(dot(u_foamN, u_H), 0.0f);
var u_VdotH: f32 = max(dot(u_V, u_H), 0.0f);
var u_D1: f32 = u_D_GGX(u_NdotH, u_roughMain);
var u_G1: f32 = u_G_Smith(u_NdotV, max(u_NdotL, 0.001f), u_roughMain);
var u_F: vec3f = u_F_Schlick(u_VdotH, u_F0);
var u_specBroad: vec3f = (((u_D1 * u_G1) * u_F) / (((4.0f * u_NdotV) * max(u_NdotL, 0.001f)) + 1e-4f));
var u_D2: f32 = u_D_GGX(u_NdotH, u_roughSheen);
var u_G2: f32 = u_G_Smith(u_NdotV, max(u_NdotL, 0.001f), u_roughSheen);
var u_specSkin: vec3f = (((u_D2 * u_G2) * u_F) / (((4.0f * u_NdotV) * max(u_NdotL, 0.001f)) + 1e-4f));
var u_skinWeight: f32 = (mix(0.24f, 0.08f, u_bi.u_isFracture) * (1.0f - u_seamMask));
var u_diff: vec3f = (((1.0f - u_F) * u_albedo) / u_PI);
u_lit = (u_lit + ((u_diff * u_lCols[u_i]) * mix((u_NdotL * u_lShs[u_i]), (u_wrap * u_shSoft), 0.34f)));
u_lit = (u_lit + ((((u_specBroad + (u_specSkin * u_skinWeight)) * u_lCols[u_i]) * u_NdotL) * u_lShs[u_i]));
}
}
continuing {
u_i = (u_i + 1i);
}
}
}
var u_backKey: f32 = pow(min(max(dot(u_V, ((-u_keyDir) + (u_foamN * 0.45f))), 0.0f), 1.0f), 2.5f);
var u_backRim: f32 = pow(min(max(dot(u_V, ((-u_rimDir) + (u_foamN * 0.45f))), 0.0f), 1.0f), 2.5f);
var u_sssBoost: f32 = select(0.28f, 0.58f, (u_uLightMode == 3i));
var u_sssGlow: vec3f = ((u_sssTint * ((((u_keyCol * (0.22f + (0.78f * u_backKey))) * u_sssKey) * u_sssBoost) + (((u_rimCol * (0.28f + (0.72f * u_backRim))) * u_sssRim) * 0.32f))) * (0.65f + (0.35f * u_bi.u_isFracture)));
var u_fresnelRim: f32 = pow((1.0f - u_NdotV), 3.2f);
var u_R: vec3f = reflect((-u_V), u_foamN);
var u_envSpec: vec3f = ((u_studioEnv(u_R, u_uLightMode) * u_F_Schlick(u_NdotV, u_F0)) * 0.75f);
var u_envDiff: vec3f = ((u_studioEnv(u_foamN, u_uLightMode) * u_albedo) * 0.92f);
var u_chalkRim: vec3f = (((u_studioEnv(normalize((u_foamN + (u_V * 0.25f))), u_uLightMode) * u_albedo) * u_fresnelRim) * 0.42f);
u_col = ((u_lit + (u_sssGlow * (0.55f + (0.45f * u_totalAO)))) + (((u_envDiff + u_envSpec) + u_chalkRim) * u_totalAO));
}
}
}
}
u_col = (u_col * 0.88f);
u_col = u_acesFilm(u_col);
var u_qv: vec2f = (((st__fragCoord).xy / ((u_iResolution).xy).xy) - 0.5f);
u_col = (u_col * (1.0f - (0.14f * dot(u_qv, u_qv))));
u_col = pow(min(max(u_col, vec3f(0.0f)), vec3f(1.0f)), vec3f((1.0f / 2.2f)));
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
