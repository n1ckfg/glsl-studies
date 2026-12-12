// Ported from metals/lib/02_galvanized_zinc_spangle.glsl with glsl-to-wgsl (naga-backed)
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
const u_SHEET_HT: f32 = 0.028f;
const u_EDGE_BEVEL: f32 = 0.0065f;
const u_BEND_RC: f32 = 0.165f;
const u_X_BEND: f32 = (-0.18f);
const u_X_MAX: f32 = 0.64f;
const u_Y_MAX: f32 = 1.06f;
const u_HALF_W: f32 = 0.68f;
const u_C_Y: f32 = (u_SHEET_HT + u_BEND_RC);
const u_X_VERT: f32 = (u_X_BEND - u_BEND_RC);
const u_LEN_V: f32 = (u_Y_MAX - u_C_Y);
const u_LEN_ARC: f32 = ((0.5f * u_PI) * u_BEND_RC);
const u_LEN_H: f32 = (u_X_MAX - u_X_BEND);
struct t_SheetFrame {
  u_uv: vec2f,
  u_T: vec3f,
  u_B: vec3f,
  u_edgeMask: f32,
  u_sideId: f32,
}
struct t_SpangleData {
  u_grainId: vec2f,
  u_edgeDist: f32,
  u_dendrite: f32,
  u_microSlope: vec2f,
  u_facetTilt: vec2f,
  u_grainBright: f32,
  u_grainRough: f32,
  u_grainTint: vec3f,
}
struct st__Out {
  @location(0) u_fragColor: vec4f,
}
fn st__rt_f32(x: f32) -> f32 { return x; }
fn st__smoothstep_f32(a: f32, b: f32, x: f32) -> f32 { let up = select(x >= a, x <= a, (bitcast<u32>(b) & ~bitcast<u32>(a) & u32(0x80000000u)) != u32(0u)); let t = select(clamp((x - a) / (b - a), f32(0.0f), f32(1.0f)), select(f32(0.0f), f32(1.0f), up), a == b); return t * t * (3.0f - 2.0f * t); }
fn st__mod_f32(x: f32, y: f32) -> f32 { return x - y * floor(x / y); }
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
fn u_hash32(st__a0: vec2f) -> vec3f {
var u_p: vec2f = st__a0;
var u_p3: vec3f = fract(((u_p).xyx * vec3f(0.1031f, 0.1030f, 0.0973f)));
u_p3 = (u_p3 + dot(u_p3, ((u_p3).yxz + 33.33f)));
return fract((((u_p3).xxy + (u_p3).yzz) * (u_p3).zyx));
}
fn u_valueNoise(st__a0: vec2f) -> f32 {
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
fn u_fbm2(st__a0: vec2f) -> f32 {
var u_p: vec2f = st__a0;
var u_v: f32 = 0.0f;
var u_a: f32 = 0.5f;
var u_rot: mat2x2f = mat2x2f(0.8f, 0.6f, (-0.6f), 0.8f);
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 4i))) { break; }
{
{
u_v = (u_v + (u_a * u_valueNoise(u_p)));
u_p = (((u_rot * u_p) * 2.03f) + 11.7f);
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
fn u_rot2(st__a0: f32) -> mat2x2f {
var u_a: f32 = st__a0;
var u_c: f32 = cos(u_a);
var u_s: f32 = sin(u_a);
return mat2x2f(u_c, (-u_s), u_s, u_c);
}
fn u_toBracketLocal(st__a0: vec3f) -> vec3f {
var u_p: vec3f = st__a0;
var u_q: vec3f = u_p;
let st__t0: vec2f = (u_rot2((-0.46f)) * (u_q).xz);
u_q.x = st__t0.x;
u_q.z = st__t0.y;
return u_q;
}
fn u_dirToBracketLocal(st__a0: vec3f) -> vec3f {
var u_d: vec3f = st__a0;
var u_q: vec3f = u_d;
let st__t1: vec2f = (u_rot2((-0.46f)) * (u_q).xz);
u_q.x = st__t1.x;
u_q.z = st__t1.y;
return u_q;
}
fn u_dirFromBracketLocal(st__a0: vec3f) -> vec3f {
var u_d: vec3f = st__a0;
var u_q: vec3f = u_d;
let st__t2: vec2f = (u_rot2(0.46f) * (u_q).xz);
u_q.x = st__t2.x;
u_q.z = st__t2.y;
return u_q;
}
fn u_sdSegment2D(st__a0: vec2f, st__a1: vec2f, st__a2: vec2f) -> f32 {
var u_p: vec2f = st__a0;
var u_a: vec2f = st__a1;
var u_b: vec2f = st__a2;
var u_pa: vec2f = (u_p - u_a);
var u_ba: vec2f = (u_b - u_a);
var u_h: f32 = min(max((dot(u_pa, u_ba) / dot(u_ba, u_ba)), 0.0f), 1.0f);
return length((u_pa - (u_ba * u_h)));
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
fn u_mapHero(st__a0: vec3f) -> f32 {
var u_pWorld: vec3f = st__a0;
var u_p: vec3f = u_toBracketLocal(u_pWorld);
var u_q: vec2f = (u_p).xy;
var u_dHoriz: f32 = u_sdSegment2D(u_q, vec2f(u_X_BEND, u_SHEET_HT), vec2f(u_X_MAX, u_SHEET_HT));
var u_dVert: f32 = u_sdSegment2D(u_q, vec2f(u_X_VERT, u_C_Y), vec2f(u_X_VERT, u_Y_MAX));
var u_vc: vec2f = (u_q - vec2f(u_X_BEND, u_C_Y));
var u_dCenter: f32 = min(u_dHoriz, u_dVert);
if ((((u_vc).x < 0.0f) & ((u_vc).y < 0.0f))) {
{
var u_dArc: f32 = abs((length(u_vc) - u_BEND_RC));
u_dCenter = min(u_dCenter, u_dArc);
}
}
var u_dCross: f32 = (u_dCenter - (u_SHEET_HT - u_EDGE_BEVEL));
var u_dWidth: f32 = (abs((u_p).z) - (u_HALF_W - u_EDGE_BEVEL));
var u_dPlate: f32 = ((length(max(vec2f(u_dCross, u_dWidth), vec2f(0.0f))) + min(max(u_dCross, u_dWidth), 0.0f)) - u_EDGE_BEVEL);
var u_hBase: vec2f = vec2f(((u_p).x - 0.32f), (abs((u_p).z) - 0.34f));
var u_dHoleBase: f32 = (length(u_hBase) - 0.082f);
var u_holeCylBase: f32 = max(u_dHoleBase, (abs(((u_p).y - u_SHEET_HT)) - 0.12f));
var u_hVert: vec2f = vec2f(((u_p).y - 0.74f), (abs((u_p).z) - 0.34f));
var u_dHoleVert: f32 = (length(u_hVert) - 0.082f);
var u_holeCylVert: f32 = max(u_dHoleVert, (abs(((u_p).x - u_X_VERT)) - 0.12f));
var u_dBracket: f32 = u_smax(u_dPlate, (-u_holeCylBase), 0.006f);
u_dBracket = u_smax(u_dBracket, (-u_holeCylVert), 0.006f);
return u_dBracket;
}
fn u_mapScene(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
return min(u_mapHero(u_p), (u_p).y);
}
fn u_calcNormalHero(st__a0: vec3f) -> vec3f {
var u_p: vec3f = st__a0;
const u_e: f32 = 0.0005f;
const u_k: vec2f = vec2f(1.0f, (-1.0f));
return normalize((((((u_k).xyy * u_mapHero((u_p + ((u_k).xyy * st__rt_f32(u_e))))) + ((u_k).yyx * u_mapHero((u_p + ((u_k).yyx * st__rt_f32(u_e)))))) + ((u_k).yxy * u_mapHero((u_p + ((u_k).yxy * st__rt_f32(u_e)))))) + ((u_k).xxx * u_mapHero((u_p + ((u_k).xxx * st__rt_f32(u_e)))))));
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
var u_pos: vec3f = st__a0;
var u_nor: vec3f = st__a1;
var u_occ: f32 = 0.0f;
var u_sca: f32 = 1.0f;
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 5i))) { break; }
{
{
var u_h: f32 = (0.018f + (0.065f * f32(u_i)));
var u_d: f32 = u_mapScene((u_pos + (u_h * u_nor)));
u_occ = (u_occ + ((u_h - u_d) * u_sca));
u_sca = (u_sca * 0.72f);
}
}
continuing {
u_i = (u_i + 1i);
}
}
}
return min(max((1.0f - (2.2f * u_occ)), 0.08f), 1.0f);
}
fn u_getSheetFrame(st__a0: vec3f, st__a1: vec3f) -> t_SheetFrame {
var u_pWorld: vec3f = st__a0;
var u_nWorld: vec3f = st__a1;
var u_p: vec3f = u_toBracketLocal(u_pWorld);
var u_n: vec3f = normalize(u_dirToBracketLocal(u_nWorld));
var u_q: vec2f = (u_p).xy;
var u_dHoriz: f32 = u_sdSegment2D(u_q, vec2f(u_X_BEND, u_SHEET_HT), vec2f(u_X_MAX, u_SHEET_HT));
var u_dVert: f32 = u_sdSegment2D(u_q, vec2f(u_X_VERT, u_C_Y), vec2f(u_X_VERT, u_Y_MAX));
var u_vc: vec2f = (u_q - vec2f(u_X_BEND, u_C_Y));
var u_dArc: f32 = 1e5f;
if ((((u_vc).x < 0.0f) & ((u_vc).y < 0.0f))) {
{
u_dArc = abs((length(u_vc) - u_BEND_RC));
}
}
var u_s: f32 = 0.0f;
var u_T_loc: vec3f = vec3f(1.0f, 0.0f, 0.0f);
var u_N_ideal: vec3f = vec3f(0.0f, 1.0f, 0.0f);
var u_side: f32 = 1.0f;
if (((u_dArc <= u_dHoriz) & (u_dArc <= u_dVert))) {
{
var u_ang: f32 = atan2((u_vc).y, (u_vc).x);
var u_frac: f32 = min(max(((u_ang + u_PI) / (0.5f * u_PI)), 0.0f), 1.0f);
u_s = (u_LEN_V + (u_frac * u_LEN_ARC));
var u_rad: vec2f = normalize(u_vc);
u_T_loc = vec3f((-(u_rad).y), (u_rad).x, 0.0f);
u_side = select((-1.0f), 1.0f, (length(u_vc) > u_BEND_RC));
u_N_ideal = vec3f((u_rad * u_side), 0.0f);
}
} else {
if ((u_dVert <= u_dHoriz)) {
{
u_s = (u_Y_MAX - min(max((u_q).y, u_C_Y), u_Y_MAX));
u_T_loc = vec3f(0.0f, (-1.0f), 0.0f);
u_side = select((-1.0f), 1.0f, ((u_q).x < u_X_VERT));
u_N_ideal = vec3f((-u_side), 0.0f, 0.0f);
}
} else {
{
u_s = ((u_LEN_V + u_LEN_ARC) + min(max(((u_q).x - u_X_BEND), 0.0f), u_LEN_H));
u_T_loc = vec3f(1.0f, 0.0f, 0.0f);
u_side = select((-1.0f), 1.0f, ((u_q).y < u_SHEET_HT));
u_N_ideal = vec3f(0.0f, (-u_side), 0.0f);
}
}
}
var u_B_loc: vec3f = vec3f(0.0f, 0.0f, 1.0f);
if ((dot(cross(u_T_loc, u_B_loc), u_n) < 0.0f)) {
{
u_B_loc = (-u_B_loc);
}
}
var u_faceAlign: f32 = abs(dot(u_n, u_N_ideal));
var u_edgeMask: f32 = (1.0f - st__smoothstep_f32(0.55f, 0.88f, u_faceAlign));
var u_sf: t_SheetFrame;
u_sf.u_uv = vec2f(u_s, (u_p).z);
u_sf.u_T = normalize(u_dirFromBracketLocal(u_T_loc));
u_sf.u_B = normalize(u_dirFromBracketLocal(u_B_loc));
u_sf.u_edgeMask = u_edgeMask;
u_sf.u_sideId = u_side;
return u_sf;
}
fn u_evalZincSpangle(st__a0: vec2f, st__a1: f32, st__a2: f32) -> t_SpangleData {
var u_uv: vec2f = st__a0;
var u_sideId: f32 = st__a1;
var u_openParam: f32 = st__a2;
var u_scale: f32 = (17.5f * pow((3.6f / 17.5f), min(max(u_openParam, 0.0f), 1.0f)));
var u_p: vec2f = ((u_uv * u_scale) + select(vec2f(0.0f), vec2f(37.4f, (-19.2f)), (u_sideId < 0.0f)));
var u_nCell: vec2f = floor(u_p);
var u_fCell: vec2f = fract(u_p);
var u_d1: f32 = 8.0f;
var u_bestOffset: vec2f = vec2f(0.0f);
var u_bestCell: vec2f = vec2f(0.0f);
var u_bestR: vec2f = vec2f(0.0f);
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
var u_cell: vec2f = (u_nCell + u_g);
var u_o: vec2f = (0.07f + (0.86f * u_hash22(u_cell)));
var u_r: vec2f = ((u_g + u_o) - u_fCell);
var u_d: f32 = dot(u_r, u_r);
if ((u_d < u_d1)) {
{
u_d1 = u_d;
u_bestOffset = u_o;
u_bestCell = u_cell;
u_bestR = u_r;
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
var u_edgeDist: f32 = 8.0f;
{
var u_j: i32 = (-2i);
loop {
if (!((u_j <= 2i))) { break; }
{
{
{
var u_i: i32 = (-2i);
loop {
if (!((u_i <= 2i))) { break; }
{
{
var u_g: vec2f = vec2f(f32(u_i), f32(u_j));
var u_cell: vec2f = (u_nCell + u_g);
if ((dot((u_cell - u_bestCell), (u_cell - u_bestCell)) < 0.5f)) {
continue;
}
var u_o: vec2f = (0.07f + (0.86f * u_hash22(u_cell)));
var u_r: vec2f = ((u_g + u_o) - u_fCell);
var u_diff: vec2f = (u_r - u_bestR);
var u_lenD: f32 = length(u_diff);
if ((u_lenD > 1e-4f)) {
{
var u_dEdge: f32 = dot((0.5f * (u_bestR + u_r)), (u_diff / u_lenD));
u_edgeDist = min(u_edgeDist, u_dEdge);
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
var u_h3: vec3f = u_hash32((u_bestCell + vec2f(13.7f, 5.3f)));
var u_h3b: vec3f = u_hash32(((u_bestCell * 1.37f) + vec2f(41.1f, 29.8f)));
var u_lp: vec2f = (-u_bestR);
var u_theta: f32 = ((u_h3).x * u_TAU);
var u_rlp: vec2f = (u_rot2(u_theta) * u_lp);
var u_rad: f32 = length(u_rlp);
var u_ang: f32 = atan2((u_rlp).y, (u_rlp).x);
var u_sector: f32 = (st__mod_f32((u_ang + u_PI), (u_PI / 3.0f)) - (u_PI / 6.0f));
var u_armP: vec2f = vec2f((u_rad * cos(u_sector)), (u_rad * sin(u_sector)));
var u_primaryArm: f32 = (exp(((-abs((u_armP).y)) * 26.0f)) * st__smoothstep_f32(0.02f, 0.14f, (u_armP).x));
var u_branchCoord: f32 = (((u_armP).x * 16.0f) - (abs((u_armP).y) * 9.2f));
var u_featherWave: f32 = (0.5f + (0.5f * cos(((u_branchCoord * u_TAU) + ((u_h3).y * 6.0f)))));
var u_secondary: f32 = ((pow(u_featherWave, 1.7f) * exp(((-abs((u_armP).y)) * 5.5f))) * st__smoothstep_f32(0.03f, 0.18f, u_rad));
var u_striaFreq: f32 = mix(24.0f, 44.0f, (u_h3b).x);
var u_stria: f32 = (0.5f + (0.5f * sin((((u_rlp).x * u_striaFreq) + (0.35f * sin(((u_rlp).y * 14.0f)))))));
var u_sectorIdx: f32 = floor(((u_ang + u_PI) / (u_PI / 3.0f)));
var u_petalHash: f32 = u_hash12(((u_bestCell * 7.13f) + vec2f(u_sectorIdx, 3.1f)));
var u_dendrite: f32 = min(max((((0.45f * u_primaryArm) + (0.42f * u_secondary)) + (0.25f * u_stria)), 0.0f), 1.0f);
var u_dBranch: f32 = ((-sin(((u_branchCoord * u_TAU) + ((u_h3).y * 6.0f)))) * exp(((-abs((u_armP).y)) * 5.5f)));
var u_dStria: f32 = (cos(((u_rlp).x * u_striaFreq)) * 0.45f);
var u_localSlope: vec2f = vec2f((u_dStria + (u_dBranch * 0.55f)), ((((-sign((u_armP).y)) * u_primaryArm) * 1.1f) + (u_dBranch * 0.35f)));
var u_microSlope: vec2f = (u_rot2((-u_theta)) * u_localSlope);
var u_tiltDir: vec2f = vec2f(cos(((u_h3).y * u_TAU)), sin(((u_h3).y * u_TAU)));
var u_tiltMag: f32 = mix(0.05f, 0.24f, pow((u_h3).z, 0.85f));
var u_petalTilt: vec2f = (vec2f(cos((u_petalHash * u_TAU)), sin((u_petalHash * u_TAU))) * 0.035f);
var u_facetTilt: vec2f = ((u_tiltDir * u_tiltMag) + u_petalTilt);
var u_tier: f32 = (u_h3b).y;
var u_grainBright: f32;
var u_grainRough: f32;
if ((u_tier > 0.68f)) {
{
u_grainBright = mix(0.96f, 1.12f, ((u_tier - 0.68f) / 0.32f));
u_grainRough = mix(0.11f, 0.19f, (u_h3b).z);
}
} else {
if ((u_tier > 0.34f)) {
{
u_grainBright = mix(0.76f, 0.92f, ((u_tier - 0.34f) / 0.34f));
u_grainRough = mix(0.24f, 0.36f, (u_h3b).z);
}
} else {
{
u_grainBright = mix(0.56f, 0.72f, (u_tier / 0.34f));
u_grainRough = mix(0.40f, 0.56f, (u_h3b).z);
}
}
}
u_grainRough = min(max((u_grainRough + ((0.5f - u_dendrite) * 0.065f)), 0.09f), 0.65f);
var u_tintA: vec3f = vec3f(0.84f, 0.87f, 0.91f);
var u_tintB: vec3f = vec3f(0.75f, 0.79f, 0.84f);
var u_tintC: vec3f = vec3f(0.87f, 0.86f, 0.84f);
var u_grainTint: vec3f = mix(mix(u_tintA, u_tintB, vec3f((u_h3).z)), u_tintC, vec3f(((u_h3b).x * 0.45f)));
var u_sd: t_SpangleData;
u_sd.u_grainId = u_bestCell;
u_sd.u_edgeDist = u_edgeDist;
u_sd.u_dendrite = u_dendrite;
u_sd.u_microSlope = u_microSlope;
u_sd.u_facetTilt = u_facetTilt;
u_sd.u_grainBright = u_grainBright;
u_sd.u_grainRough = u_grainRough;
u_sd.u_grainTint = u_grainTint;
return u_sd;
}
fn u_evalStudioEnv(st__a0: vec3f) -> vec3f {
var u_rd: vec3f = st__a0;
var u_d: vec3f = normalize(u_rd);
var u_drift: f32 = (0.06f * sin((u_iTime * 0.35f)));
var u_dRot: vec3f = u_d;
let st__t3: vec2f = (u_rot2(u_drift) * (u_dRot).xz);
u_dRot.x = st__t3.x;
u_dRot.z = st__t3.y;
var u_up: f32 = min(max((((u_d).y * 0.5f) + 0.5f), 0.0f), 1.0f);
var u_env: vec3f = mix(vec3f(0.055f, 0.058f, 0.064f), vec3f(0.14f, 0.148f, 0.162f), vec3f(st__smoothstep_f32(0.35f, 0.95f, u_up)));
var u_keyCol: vec3f = vec3f(1.00f, 0.985f, 0.96f);
var u_fillCol: vec3f = vec3f(0.90f, 0.95f, 1.00f);
var u_rimCol: vec3f = vec3f(0.96f, 0.98f, 1.00f);
if ((u_uLightMode == 1i)) {
{
u_keyCol = vec3f(1.0f);
u_fillCol = vec3f(1.0f);
u_rimCol = vec3f(1.0f);
u_env = vec3f(dot(u_env, vec3f(0.3333f)));
}
}
if (((u_uLightMode == 0i) | (u_uLightMode == 1i))) {
{
var u_kDir: vec3f = normalize(vec3f((-0.55f), 0.72f, 0.42f));
var u_kDot: f32 = max(dot(u_dRot, u_kDir), 0.0f);
var u_softbox1: f32 = st__smoothstep_f32(0.78f, 0.92f, u_kDot);
u_env = (u_env + ((u_keyCol * u_softbox1) * 4.2f));
var u_stripAz: f32 = abs((atan2((u_dRot).x, (u_dRot).z) - 1.18f));
var u_stripEl: f32 = abs(((u_dRot).y - 0.32f));
var u_stripBox: f32 = ((1.0f - st__smoothstep_f32(0.12f, 0.22f, u_stripAz)) * (1.0f - st__smoothstep_f32(0.28f, 0.40f, u_stripEl)));
u_env = (u_env + ((u_fillCol * u_stripBox) * 2.8f));
var u_ceilBox: f32 = st__smoothstep_f32(0.84f, 0.94f, (u_dRot).y);
u_env = (u_env + ((u_keyCol * u_ceilBox) * 1.45f));
var u_rDir: vec3f = normalize(vec3f(0.25f, 0.42f, (-0.87f)));
var u_rimBox: f32 = st__smoothstep_f32(0.84f, 0.95f, max(dot(u_dRot, u_rDir), 0.0f));
u_env = (u_env + ((u_rimCol * u_rimBox) * 2.6f));
var u_flag1Dir: vec3f = normalize(vec3f((-0.85f), 0.12f, (-0.35f)));
var u_flag1: f32 = st__smoothstep_f32(0.72f, 0.86f, max(dot(u_dRot, u_flag1Dir), 0.0f));
var u_flag2Dir: vec3f = normalize(vec3f(0.35f, 0.18f, 0.92f));
var u_flag2: f32 = st__smoothstep_f32(0.76f, 0.90f, max(dot(u_dRot, u_flag2Dir), 0.0f));
u_env = (u_env * (1.0f - (0.82f * u_flag1)));
u_env = (u_env * (1.0f - (0.75f * u_flag2)));
}
} else {
if ((u_uLightMode == 2i)) {
{
u_env = (u_env * 0.65f);
var u_gDir: vec3f = normalize(vec3f((-0.92f), 0.24f, 0.30f));
var u_gBox: f32 = st__smoothstep_f32(0.84f, 0.95f, max(dot(u_dRot, u_gDir), 0.0f));
u_env = (u_env + ((vec3f(1.0f, 0.97f, 0.92f) * u_gBox) * 5.8f));
var u_fDir: vec3f = normalize(vec3f(0.75f, 0.45f, 0.48f));
var u_fBox: f32 = st__smoothstep_f32(0.75f, 0.92f, max(dot(u_dRot, u_fDir), 0.0f));
u_env = (u_env + ((vec3f(0.82f, 0.90f, 1.0f) * u_fBox) * 1.1f));
var u_topFlag: f32 = st__smoothstep_f32(0.70f, 0.88f, (u_dRot).y);
u_env = (u_env * (1.0f - (0.70f * u_topFlag)));
}
} else {
{
u_env = (u_env * 0.48f);
var u_bDir: vec3f = normalize(vec3f((-0.15f), 0.36f, (-0.92f)));
var u_backScrim: f32 = st__smoothstep_f32(0.72f, 0.88f, max(dot(u_dRot, u_bDir), 0.0f));
u_env = (u_env + ((vec3f(0.98f, 0.99f, 1.0f) * u_backScrim) * 2.4f));
var u_tDir: vec3f = normalize(vec3f(0.35f, 0.82f, (-0.45f)));
var u_topKick: f32 = st__smoothstep_f32(0.84f, 0.95f, max(dot(u_dRot, u_tDir), 0.0f));
u_env = (u_env + ((vec3f(0.92f, 0.96f, 1.0f) * u_topKick) * 1.4f));
var u_frontBounce: vec3f = normalize(vec3f((-0.35f), 0.22f, 0.91f));
var u_fb: f32 = st__smoothstep_f32(0.76f, 0.92f, max(dot(u_dRot, u_frontBounce), 0.0f));
u_env = (u_env + ((vec3f(0.88f, 0.91f, 0.95f) * u_fb) * 0.75f));
}
}
}
var u_below: f32 = st__smoothstep_f32(0.05f, (-0.25f), (u_d).y);
var u_groundBounce: vec3f = select(vec3f(0.05f, 0.053f, 0.058f), vec3f(0.055f), (u_uLightMode == 1i));
u_env = mix(u_env, u_groundBounce, vec3f((u_below * 0.82f)));
return u_env;
}
fn u_D_GGX(st__a0: f32, st__a1: f32) -> f32 {
var u_NoH: f32 = st__a0;
var u_a: f32 = st__a1;
var u_a2: f32 = (u_a * u_a);
var u_d: f32 = (((u_NoH * u_NoH) * (u_a2 - 1.0f)) + 1.0f);
return (u_a2 / (((u_PI * u_d) * u_d) + 1e-6f));
}
fn u_V_SmithGGX(st__a0: f32, st__a1: f32, st__a2: f32) -> f32 {
var u_NoV: f32 = st__a0;
var u_NoL: f32 = st__a1;
var u_a: f32 = st__a2;
var u_a2: f32 = (u_a * u_a);
var u_gv: f32 = (u_NoL * sqrt((((u_NoV * u_NoV) * (1.0f - u_a2)) + u_a2)));
var u_gl: f32 = (u_NoV * sqrt((((u_NoL * u_NoL) * (1.0f - u_a2)) + u_a2)));
return (0.5f / ((u_gv + u_gl) + 1e-5f));
}
fn u_F_Schlick(st__a0: f32, st__a1: vec3f) -> vec3f {
var u_VoH: f32 = st__a0;
var u_F0: vec3f = st__a1;
var u_f: f32 = pow(min(max((1.0f - u_VoH), 0.0f), 1.0f), 5.0f);
return (u_F0 + ((1.0f - u_F0) * u_f));
}
fn u_F_SchlickRough(st__a0: f32, st__a1: vec3f, st__a2: f32) -> vec3f {
var u_NoV: f32 = st__a0;
var u_F0: vec3f = st__a1;
var u_rough: f32 = st__a2;
var u_f: f32 = pow(min(max((1.0f - u_NoV), 0.0f), 1.0f), 5.0f);
return (u_F0 + ((max(vec3f((1.0f - u_rough)), u_F0) - u_F0) * u_f));
}
fn u_sampleStudioSpecular(st__a0: vec3f, st__a1: vec3f, st__a2: f32) -> vec3f {
var u_R: vec3f = st__a0;
var u_N: vec3f = st__a1;
var u_rough: f32 = st__a2;
var u_r2: f32 = (u_rough * u_rough);
var u_c0: vec3f = u_evalStudioEnv(u_R);
if ((u_rough < 0.14f)) {
return u_c0;
}
var u_up: vec3f = select(vec3f(1.0f, 0.0f, 0.0f), vec3f(0.0f, 1.0f, 0.0f), (abs((u_R).y) < 0.95f));
var u_rx: vec3f = normalize(cross(u_up, u_R));
var u_ry: vec3f = cross(u_R, u_rx);
var u_spread: f32 = (u_r2 * 0.55f);
var u_acc: vec3f = (u_c0 * 0.28f);
u_acc = (u_acc + (u_evalStudioEnv(normalize((u_R + (u_rx * u_spread)))) * 0.14f));
u_acc = (u_acc + (u_evalStudioEnv(normalize((u_R - (u_rx * u_spread)))) * 0.14f));
u_acc = (u_acc + (u_evalStudioEnv(normalize((u_R + (u_ry * u_spread)))) * 0.14f));
u_acc = (u_acc + (u_evalStudioEnv(normalize((u_R - (u_ry * u_spread)))) * 0.14f));
u_acc = (u_acc + (u_evalStudioEnv(normalize(mix(u_R, u_N, vec3f((u_r2 * 0.65f))))) * 0.16f));
return u_acc;
}
fn u_getLightRig(u_L1: ptr<function, vec3f>, u_C1: ptr<function, vec3f>, u_L2: ptr<function, vec3f>, u_C2: ptr<function, vec3f>) {
if ((u_uLightMode == 0i)) {
{
(*u_L1) = normalize(vec3f((-0.55f), 0.72f, 0.42f));
(*u_C1) = (vec3f(1.00f, 0.985f, 0.96f) * st__rt_f32(2.55f));
(*u_L2) = normalize(vec3f(0.72f, 0.40f, 0.56f));
(*u_C2) = (vec3f(0.90f, 0.95f, 1.00f) * st__rt_f32(1.15f));
}
} else {
if ((u_uLightMode == 1i)) {
{
(*u_L1) = normalize(vec3f((-0.55f), 0.72f, 0.42f));
(*u_C1) = (vec3f(1.0f) * st__rt_f32(2.55f));
(*u_L2) = normalize(vec3f(0.72f, 0.40f, 0.56f));
(*u_C2) = (vec3f(1.0f) * st__rt_f32(1.15f));
}
} else {
if ((u_uLightMode == 2i)) {
{
(*u_L1) = normalize(vec3f((-0.92f), 0.24f, 0.30f));
(*u_C1) = (vec3f(1.00f, 0.97f, 0.92f) * st__rt_f32(3.10f));
(*u_L2) = normalize(vec3f(0.70f, 0.48f, 0.52f));
(*u_C2) = (vec3f(0.84f, 0.91f, 1.00f) * st__rt_f32(0.80f));
}
} else {
{
(*u_L1) = normalize(vec3f((-0.15f), 0.38f, (-0.91f)));
(*u_C1) = (vec3f(0.98f, 0.99f, 1.00f) * st__rt_f32(1.55f));
(*u_L2) = normalize(vec3f((-0.35f), 0.35f, 0.87f));
(*u_C2) = (vec3f(0.88f, 0.92f, 0.96f) * st__rt_f32(0.65f));
}
}
}
}
}
fn u_evalDirectMetal(st__a0: vec3f, st__a1: vec3f, st__a2: vec3f, st__a3: vec3f, st__a4: vec3f, st__a5: f32, st__a6: f32) -> vec3f {
var u_N: vec3f = st__a0;
var u_V: vec3f = st__a1;
var u_L: vec3f = st__a2;
var u_Lcol: vec3f = st__a3;
var u_F0: vec3f = st__a4;
var u_rough: f32 = st__a5;
var u_shadow: f32 = st__a6;
var u_NoL: f32 = max(dot(u_N, u_L), 0.0f);
if (((u_NoL <= 0.0f) | (u_shadow <= 0.001f))) {
return vec3f(0.0f);
}
var u_H: vec3f = normalize((u_V + u_L));
var u_NoV: f32 = max(dot(u_N, u_V), 0.02f);
var u_NoH: f32 = max(dot(u_N, u_H), 0.0f);
var u_VoH: f32 = max(dot(u_V, u_H), 0.0f);
var u_a: f32 = max((u_rough * u_rough), 0.012f);
var u_D: f32 = u_D_GGX(u_NoH, u_a);
var u_G: f32 = u_V_SmithGGX(u_NoV, u_NoL, u_a);
var u_F: vec3f = u_F_Schlick(u_VoH, u_F0);
var u_spec: vec3f = ((u_D * u_G) * u_F);
var u_diff: vec3f = ((u_F0 * (0.045f / u_PI)) * (1.0f - u_F));
return ((((u_spec + u_diff) * u_Lcol) * u_NoL) * u_shadow);
}
fn u_shadeBench(st__a0: vec3f, st__a1: vec3f) -> vec3f {
var u_p: vec3f = st__a0;
var u_V: vec3f = st__a1;
var u_N: vec3f = vec3f(0.0f, 1.0f, 0.0f);
var u_g1: f32 = u_valueNoise(((u_p).xz * 26.0f));
var u_g2: f32 = u_valueNoise(((u_p).xz * 110.0f));
var u_micro: f32 = (((u_g1 * 0.65f) + (u_g2 * 0.35f)) - 0.5f);
var u_r2: f32 = dot((u_p).xz, (u_p).xz);
var u_pool: f32 = exp(((-u_r2) * 0.16f));
var u_baseCol: vec3f = select(vec3f(0.105f, 0.112f, 0.122f), vec3f(0.115f), (u_uLightMode == 1i));
u_baseCol = (u_baseCol * ((0.85f + (0.30f * u_pool)) + (0.04f * u_micro)));
var u_L1: vec3f;
var u_C1: vec3f;
var u_L2: vec3f;
var u_C2: vec3f;
var st__t4: vec3f = u_L1;
var st__t5: vec3f = u_C1;
var st__t6: vec3f = u_L2;
var st__t7: vec3f = u_C2;
u_getLightRig(&st__t4, &st__t5, &st__t6, &st__t7);
u_L1 = st__t4;
u_C1 = st__t5;
u_L2 = st__t6;
u_C2 = st__t7;
var u_sh1: f32 = u_softShadowHero((u_p + (u_N * 0.014f)), u_L1, 4.5f, 10.0f);
var u_sh2: f32 = u_softShadowHero((u_p + (u_N * 0.014f)), u_L2, 4.5f, 7.0f);
var u_ao: f32 = u_calcAO(u_p, u_N);
var u_rough: f32 = (0.68f + (0.04f * u_micro));
var u_F0: vec3f = vec3f(0.032f);
var u_col: vec3f = vec3f(0.0f);
var u_NoL1: f32 = max(dot(u_N, u_L1), 0.0f);
var u_NoL2: f32 = max(dot(u_N, u_L2), 0.0f);
u_col = (u_col + ((u_baseCol / u_PI) * (((u_C1 * u_NoL1) * u_sh1) + ((u_C2 * u_NoL2) * u_sh2))));
var u_H1: vec3f = normalize((u_V + u_L1));
var u_a: f32 = (u_rough * u_rough);
var u_specDamp: f32 = select(0.75f, 0.35f, (u_uLightMode == 3i));
u_col = (u_col + ((((((u_D_GGX(max(dot(u_N, u_H1), 0.0f), u_a) * u_V_SmithGGX(max(dot(u_N, u_V), 0.02f), u_NoL1, u_a)) * u_F_Schlick(max(dot(u_V, u_H1), 0.0f), u_F0)) * u_C1) * u_NoL1) * u_sh1) * u_specDamp));
var u_R: vec3f = reflect((-u_V), u_N);
var u_envDiff: vec3f = ((u_evalStudioEnv(u_N) * 0.38f) + (u_evalStudioEnv(normalize(vec3f((-0.3f), 0.85f, 0.3f))) * 0.16f));
var u_envSpec: vec3f = u_sampleStudioSpecular(u_R, u_N, u_rough);
var u_kS: vec3f = u_F_SchlickRough(max(dot(u_N, u_V), 0.02f), u_F0, u_rough);
u_col = (u_col + ((((u_baseCol * u_envDiff) * (1.0f - u_kS)) + (((u_envSpec * u_kS) * 0.35f) * u_specDamp)) * u_ao));
var u_dHero: f32 = u_mapHero(u_p);
var u_bounce: f32 = ((exp(((-u_dHero) * 3.8f)) * 0.08f) * (0.4f + (0.6f * u_sh1)));
u_col = (u_col + (select(vec3f(0.85f, 0.90f, 0.96f), vec3f(0.9f), (u_uLightMode == 1i)) * u_bounce));
return u_col;
}
fn u_shadeGalvanizedBracket(st__a0: vec3f, st__a1: vec3f, st__a2: vec3f) -> vec3f {
var u_p: vec3f = st__a0;
var u_Ngeom: vec3f = st__a1;
var u_V: vec3f = st__a2;
var u_sf: t_SheetFrame = u_getSheetFrame(u_p, u_Ngeom);
var u_sp: t_SpangleData = u_evalZincSpangle(u_sf.u_uv, u_sf.u_sideId, u_uOpen);
var u_grainBoundary: f32 = (1.0f - st__smoothstep_f32(0.0f, 0.028f, u_sp.u_edgeDist));
var u_faceWeight: f32 = (1.0f - u_sf.u_edgeMask);
var u_totalTilt: vec2f = ((u_sp.u_facetTilt * u_faceWeight) + (u_sp.u_microSlope * (0.042f * u_faceWeight)));
var u_pLoc: vec3f = u_toBracketLocal(u_p);
var u_shearLine: f32 = sin(((((u_pLoc).x + (u_pLoc).y) * 260.0f) + (u_fbm2(((u_pLoc).xz * 45.0f)) * 3.0f)));
var u_edgePerturb: vec3f = (((u_sf.u_T * u_shearLine) * 0.045f) * u_sf.u_edgeMask);
var u_N: vec3f = normalize((((u_Ngeom + (u_sf.u_T * (u_totalTilt).x)) + (u_sf.u_B * (u_totalTilt).y)) + u_edgePerturb));
if ((dot(u_N, u_V) < 0.05f)) {
{
u_N = normalize(mix(u_N, u_Ngeom, vec3f(0.65f)));
}
}
var u_zincF0: vec3f = select(u_sp.u_grainTint, vec3f(0.82f), (u_uLightMode == 1i));
var u_brightFactor: f32 = mix(u_sp.u_grainBright, 0.94f, u_sf.u_edgeMask);
u_brightFactor = (u_brightFactor * (0.94f + ((0.12f * u_sp.u_dendrite) * u_faceWeight)));
u_brightFactor = (u_brightFactor * (1.0f - ((0.16f * u_grainBoundary) * u_faceWeight)));
var u_F0: vec3f = min(max((u_zincF0 * u_brightFactor), vec3f(0.32f)), vec3f(0.97f));
var u_rough: f32 = mix(u_sp.u_grainRough, (0.28f + (0.06f * u_shearLine)), u_sf.u_edgeMask);
u_rough = min(max((u_rough + ((0.08f * u_grainBoundary) * u_faceWeight)), 0.09f), 0.68f);
var u_L1: vec3f;
var u_C1: vec3f;
var u_L2: vec3f;
var u_C2: vec3f;
var st__t8: vec3f = u_L1;
var st__t9: vec3f = u_C1;
var st__t10: vec3f = u_L2;
var st__t11: vec3f = u_C2;
u_getLightRig(&st__t8, &st__t9, &st__t10, &st__t11);
u_L1 = st__t8;
u_C1 = st__t9;
u_L2 = st__t10;
u_C2 = st__t11;
var u_sh1: f32 = u_softShadowHero((u_p + (u_Ngeom * 0.014f)), u_L1, 3.5f, 12.0f);
var u_sh2: f32 = u_softShadowHero((u_p + (u_Ngeom * 0.014f)), u_L2, 3.5f, 8.0f);
var u_ao: f32 = u_calcAO(u_p, u_Ngeom);
var u_col: vec3f = vec3f(0.0f);
u_col = (u_col + u_evalDirectMetal(u_N, u_V, u_L1, u_C1, u_F0, u_rough, u_sh1));
u_col = (u_col + u_evalDirectMetal(u_N, u_V, u_L2, u_C2, u_F0, u_rough, u_sh2));
var u_R: vec3f = reflect((-u_V), u_N);
var u_NoV: f32 = max(dot(u_N, u_V), 0.02f);
var u_Fenv: vec3f = u_F_SchlickRough(u_NoV, u_F0, u_rough);
var u_envSpec: vec3f = u_sampleStudioSpecular(u_R, u_N, u_rough);
var u_selfOcc: f32 = mix(0.35f, 1.0f, u_ao);
var u_envDiff: vec3f = ((u_evalStudioEnv(u_N) * u_F0) * 0.09f);
u_col = (u_col + (((u_envSpec * u_Fenv) * u_selfOcc) + (u_envDiff * u_ao)));
var u_fresnelRim: f32 = pow((1.0f - u_NoV), 4.0f);
u_col = (u_col + ((((u_F0 * u_fresnelRim) * u_evalStudioEnv(u_R)) * 0.14f) * u_ao));
return u_col;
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
fn u_evalStudioBackdrop(st__a0: vec3f) -> vec3f {
var u_rd: vec3f = st__a0;
var u_vGrad: f32 = st__smoothstep_f32((-0.15f), 0.65f, (u_rd).y);
var u_studioWall: vec3f = select(mix(vec3f(0.066f, 0.072f, 0.082f), vec3f(0.118f, 0.126f, 0.140f), vec3f(u_vGrad)), mix(vec3f(0.072f), vec3f(0.125f), vec3f(u_vGrad)), (u_uLightMode == 1i));
if ((u_uLightMode == 3i)) {
{
u_studioWall = (u_studioWall * 0.85f);
}
}
return u_studioWall;
}
fn u_getCamera(u_ro: ptr<function, vec3f>, u_ta: ptr<function, vec3f>, u_fov: ptr<function, f32>) {
if ((u_uCamMode == 1i)) {
{
(*u_ro) = vec3f(0.86f, 0.62f, 0.92f);
(*u_ta) = vec3f((-0.04f), 0.24f, 0.14f);
(*u_fov) = 0.56f;
}
} else {
{
(*u_ro) = vec3f(1.68f, 1.24f, 1.82f);
(*u_ta) = vec3f(0.06f, 0.46f, 0.02f);
(*u_fov) = 0.68f;
}
}
}
fn u_main() {
var u_uv: vec2f = (((st__fragCoord).xy - (0.5f * ((u_iResolution).xy).xy)) / ((u_iResolution).xy).y);
var u_ro: vec3f;
var u_ta: vec3f;
var u_fov: f32;
var st__t12: vec3f = u_ro;
var st__t13: vec3f = u_ta;
var st__t14: f32 = u_fov;
u_getCamera(&st__t12, &st__t13, &st__t14);
u_ro = st__t12;
u_ta = st__t13;
u_fov = st__t14;
var u_cw: vec3f = normalize((u_ta - u_ro));
var u_cu: vec3f = normalize(cross(u_cw, vec3f(0.0f, 1.0f, 0.0f)));
var u_cv: vec3f = cross(u_cu, u_cw);
var u_rd: vec3f = normalize(((((u_uv).x * u_cu) + ((u_uv).y * u_cv)) + ((1.0f / u_fov) * u_cw)));
var u_t: f32 = 0.0f;
var u_tMax: f32 = 14.0f;
var u_hit: bool = false;
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 120i))) { break; }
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
var u_backdrop: vec3f = u_evalStudioBackdrop(u_rd);
var u_col: vec3f;
if (u_hit) {
{
var u_p: vec3f = (u_ro + (u_rd * u_t));
var u_dHero: f32 = u_mapHero(u_p);
var u_isBench: bool = ((u_p).y <= (u_dHero + 0.001f));
if (u_isBench) {
{
u_col = u_shadeBench(u_p, (-u_rd));
var u_fog: f32 = (1.0f - exp((((-0.045f) * u_t) * u_t)));
u_col = mix(u_col, u_backdrop, vec3f(min(max(u_fog, 0.0f), 1.0f)));
}
} else {
{
var u_Ngeom: vec3f = u_calcNormalHero(u_p);
u_col = u_shadeGalvanizedBracket(u_p, u_Ngeom, (-u_rd));
}
}
}
} else {
{
u_col = u_backdrop;
}
}
var u_q: vec2f = ((st__fragCoord).xy / ((u_iResolution).xy).xy);
var u_vig: f32 = (1.0f - (0.16f * dot((u_q - 0.5f), (u_q - 0.5f))));
u_col = (u_col * u_vig);
u_col = (u_col * 0.98f);
u_col = (u_acesToneMap(u_col) * 0.90f);
if ((u_uLightMode == 1i)) {
{
var u_lum: f32 = dot(u_col, vec3f(0.2126f, 0.7152f, 0.0722f));
u_col = vec3f(u_lum);
}
}
u_col = pow(min(max(u_col, vec3f(0.0f)), vec3f(1.0f)), vec3f((1.0f / 2.2f)));
var u_dither: f32 = ((u_hash12((st__fragCoord).xy) - 0.5f) / 255.0f);
u_col = min(max((u_col + u_dither), vec3f(0.0f)), vec3f(1.0f));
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
