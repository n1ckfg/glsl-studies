// Ported from ceramics/lib/03_kintsugi_gold_lacquer_seam.glsl with glsl-to-wgsl (naga-backed)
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
const u_MAT_GLAZE: f32 = 1.0f;
const u_MAT_FOOT: f32 = 2.0f;
const u_MAT_FRACTURE: f32 = 3.0f;
const u_MAT_GOLD: f32 = 4.0f;
struct t_HitInfo {
  u_matId: f32,
  u_shardIdx: i32,
  u_q: vec3f,
  u_dCell: f32,
  u_dDish: f32,
  u_wSeam: f32,
}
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
fn u_safePow(st__a0: f32, st__a1: f32) -> f32 {
var u_x: f32 = st__a0;
var u_e: f32 = st__a1;
return pow(max(u_x, 0.0f), u_e);
}
fn u_safeNorm(st__a0: vec3f) -> vec3f {
var u_v: vec3f = st__a0;
return (u_v * inverseSqrt(max(dot(u_v, u_v), 1e-12f)));
}
fn u_safeNorm2(st__a0: vec2f) -> vec2f {
var u_v: vec2f = st__a0;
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
u_p = (((u_m * u_p) * 2.03f) + vec2f(13.7f, (-9.2f)));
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
fn u_shardSeed(st__a0: i32) -> vec2f {
var u_i: i32 = st__a0;
if ((u_i == 0i)) {
return vec2f((-0.42f), 0.34f);
}
if ((u_i == 1i)) {
return vec2f(0.45f, 0.25f);
}
if ((u_i == 2i)) {
return vec2f((-0.34f), (-0.42f));
}
return vec2f(0.37f, (-0.34f));
}
fn u_shardShift(st__a0: i32) -> vec3f {
var u_i: i32 = st__a0;
var u_op: f32 = st__smoothstep_f32(0.0f, 1.0f, u_sat(u_uOpen));
if ((u_op <= 0.0001f)) {
return vec3f(0.0f);
}
var u_dir: vec2f;
if ((u_i == 0i)) {
u_dir = vec2f((-0.115f), 0.088f);
} else {
if ((u_i == 1i)) {
u_dir = vec2f(0.125f, 0.068f);
} else {
if ((u_i == 2i)) {
u_dir = vec2f((-0.088f), (-0.108f));
} else {
u_dir = vec2f(0.105f, (-0.092f));
}
}
}
return (vec3f((u_dir).x, 0.0f, (u_dir).y) * u_op);
}
fn u_warpFractureXZ(st__a0: vec3f) -> vec2f {
var u_q: vec3f = st__a0;
var u_p: vec2f = (u_q).xz;
var u_w1: vec2f = (vec2f((sin((((u_p).y * 3.8f) + 0.65f)) + (0.45f * cos((((u_p).x * 5.2f) - 0.9f)))), (cos((((u_p).x * 4.1f) - 0.45f)) + (0.45f * sin((((u_p).y * 4.9f) + 1.1f))))) * 0.058f);
var u_w2: vec2f = (vec2f((u_vnoise2(((u_p * 6.2f) + vec2f(3.1f, 7.4f))) - 0.5f), (u_vnoise2(((u_p * 6.2f) + vec2f(17.8f, 2.3f))) - 0.5f)) * 0.056f);
var u_w3: vec2f = (vec2f((u_vnoise2(((u_p * 17.5f) + vec2f(((u_q).y * 5.5f), 4.2f))) - 0.5f), (u_vnoise2(((u_p * 17.5f) + vec2f(9.6f, ((u_q).y * 5.5f)))) - 0.5f)) * 0.014f);
return (((u_p + u_w1) + u_w2) + u_w3);
}
fn u_shardCellSDF(st__a0: vec3f, st__a1: i32) -> f32 {
var u_q: vec3f = st__a0;
var u_idx: i32 = st__a1;
var u_w: vec2f = u_warpFractureXZ(u_q);
var u_si: vec2f = u_shardSeed(u_idx);
var u_d: f32 = (-1e5f);
{
var u_j: i32 = 0i;
loop {
if (!((u_j < 4i))) { break; }
{
{
if ((u_j == u_idx)) {
continue;
}
var u_sj: vec2f = u_shardSeed(u_j);
var u_mid: vec2f = (0.5f * (u_si + u_sj));
var u_nrm: vec2f = u_safeNorm2((u_sj - u_si));
var u_plane: f32 = dot((u_w - u_mid), u_nrm);
u_d = max(u_d, u_plane);
}
}
continuing {
u_j = (u_j + 1i);
}
}
}
return u_d;
}
fn u_dishBodySDF(st__a0: vec3f) -> f32 {
var u_q: vec3f = st__a0;
var u_r: f32 = length((u_q).xz);
var u_ang: f32 = atan2((u_q).z, ((u_q).x + 1e-7f));
var u_sphC: vec3f = vec3f(0.0f, 1.46f, 0.0f);
var u_sphR: f32 = 1.40f;
var u_dSph: f32 = (length((u_q - u_sphC)) - u_sphR);
var u_rimT: f32 = u_sat((u_r / 0.88f));
var u_halfT: f32 = (mix(0.036f, 0.024f, st__smoothstep_f32(0.0f, 0.78f, u_rimT)) + (0.0045f * st__smoothstep_f32(0.84f, 1.0f, u_rimT)));
var u_throwRibs: f32 = ((0.0014f * sin(((u_r * 54.0f) + (0.4f * sin((u_ang * 2.0f)))))) * st__smoothstep_f32(0.14f, 0.35f, u_r));
var u_dShell: f32 = ((abs(u_dSph) - u_halfT) - u_throwRibs);
var u_yRim: f32 = ((0.355f + (0.011f * sin(((3.0f * u_ang) + 0.55f)))) + (0.005f * cos(((5.0f * u_ang) - 0.35f))));
var u_dTop: f32 = ((u_q).y - u_yRim);
var u_dDish: f32 = u_smax(u_dShell, u_dTop, 0.019f);
var u_footMidR: f32 = 0.375f;
var u_footHalfW: f32 = 0.036f;
var u_dFootRad: f32 = (abs((u_r - u_footMidR)) - u_footHalfW);
var u_dFootY: f32 = max((-(u_q).y), ((u_q).y - 0.088f));
var u_dFoot: f32 = max(u_dFootRad, u_dFootY);
u_dFoot = u_smax(u_dFoot, (((abs((u_r - u_footMidR)) - u_footHalfW) + 0.008f) - ((u_q).y * 1.15f)), 0.005f);
return u_smin(u_dDish, u_dFoot, 0.016f);
}
fn u_seamHalfWidth(st__a0: vec3f) -> f32 {
var u_q: vec3f = st__a0;
var u_n: f32 = u_vnoise2((((u_q).xz * 12.0f) + vec2f(4.7f, (-3.1f))));
return (0.0155f + (0.0055f * u_n));
}
fn u_shardAndBeadDist(st__a0: vec3f, st__a1: i32) -> vec2f {
var u_p: vec3f = st__a0;
var u_idx: i32 = st__a1;
var u_q: vec3f = (u_p - u_shardShift(u_idx));
var u_dDish: f32 = u_dishBodySDF(u_q);
var u_dCell: f32 = u_shardCellSDF(u_q, u_idx);
var u_chip: f32 = ((u_vnoise2((vec2f(((u_q).x + (u_q).z), (u_q).y) * 48.0f)) - 0.5f) * 0.0018f);
var u_crackGap: f32 = (0.0042f + u_chip);
var u_dShard: f32 = u_smax(u_dDish, (u_dCell + u_crackGap), 0.0052f);
var u_wSeam: f32 = u_seamHalfWidth(u_q);
var u_dAcross: f32 = max((u_dCell + 0.0005f), (-(u_dCell + u_wSeam)));
var u_dBeadSurf: f32 = (abs(u_dDish) - 0.0068f);
var u_edgeT: f32 = u_sat(((-u_dCell) / max(u_wSeam, 0.004f)));
var u_archLift: f32 = ((0.0066f * sin(((u_edgeT * u_PI) * 0.88f))) * st__smoothstep_f32(0.004f, 0.025f, (u_q).y));
var u_dBead: f32 = max((u_dDish - u_archLift), u_dAcross);
u_dBead = min(u_dBead, max((u_dDish - 0.0015f), max((u_dCell + 0.0005f), (-(u_dCell + 0.0075f)))));
u_dBead = u_smax(u_dBead, (u_dDish - 0.0085f), 0.003f);
u_dBead = u_smax(u_dBead, (u_dBeadSurf - 0.0035f), 0.004f);
u_dBead = max(u_dBead, ((-(u_q).y) + 0.001f));
return vec2f(u_dShard, u_dBead);
}
fn u_mapDist(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_bp: vec3f = (abs((u_p - vec3f(0.0f, 0.22f, 0.0f))) - vec3f(1.18f, 0.30f, 1.18f));
var u_boxLB: f32 = (length(max(u_bp, vec3f(0.0f))) + min(max((u_bp).x, max((u_bp).y, (u_bp).z)), 0.0f));
if ((u_boxLB > 0.22f)) {
return u_boxLB;
}
var u_dMin: f32 = 1e5f;
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 4i))) { break; }
{
{
var u_sb: vec2f = u_shardAndBeadDist(u_p, u_i);
var u_dCombined: f32 = u_smin((u_sb).x, (u_sb).y, 0.0022f);
u_dMin = min(u_dMin, u_dCombined);
}
}
continuing {
u_i = (u_i + 1i);
}
}
}
return (u_dMin * 0.76f);
}
fn u_classifyHit(st__a0: vec3f) -> t_HitInfo {
var u_p: vec3f = st__a0;
var u_info: t_HitInfo;
u_info.u_matId = u_MAT_GLAZE;
u_info.u_shardIdx = 0i;
u_info.u_q = u_p;
u_info.u_dCell = (-1.0f);
u_info.u_dDish = 0.0f;
u_info.u_wSeam = 0.016f;
var u_bestD: f32 = 1e5f;
var u_bestShardD: f32 = 1e5f;
var u_bestBeadD: f32 = 1e5f;
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 4i))) { break; }
{
{
var u_sb: vec2f = u_shardAndBeadDist(u_p, u_i);
var u_dComb: f32 = u_smin((u_sb).x, (u_sb).y, 0.0022f);
if ((u_dComb < u_bestD)) {
{
u_bestD = u_dComb;
u_bestShardD = (u_sb).x;
u_bestBeadD = (u_sb).y;
u_info.u_shardIdx = u_i;
}
}
}
}
continuing {
u_i = (u_i + 1i);
}
}
}
var u_q: vec3f = (u_p - u_shardShift(u_info.u_shardIdx));
u_info.u_q = u_q;
u_info.u_dDish = u_dishBodySDF(u_q);
u_info.u_dCell = u_shardCellSDF(u_q, u_info.u_shardIdx);
u_info.u_wSeam = u_seamHalfWidth(u_q);
if ((u_bestBeadD < (u_bestShardD + 0.0014f))) {
{
u_info.u_matId = u_MAT_GOLD;
return u_info;
}
}
if (((u_info.u_dCell + 0.0068f) > u_info.u_dDish)) {
{
u_info.u_matId = u_MAT_FRACTURE;
return u_info;
}
}
var u_r: f32 = length((u_q).xz);
if ((((u_q).y < 0.052f) & (abs((u_r - 0.375f)) < 0.062f))) {
{
u_info.u_matId = u_MAT_FOOT;
return u_info;
}
}
u_info.u_matId = u_MAT_GLAZE;
return u_info;
}
fn u_calcNormal(st__a0: vec3f) -> vec3f {
var u_p: vec3f = st__a0;
const u_e: f32 = 0.0011f;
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
if (!((u_i < 180i))) { break; }
{
{
var u_d: f32 = u_mapDist((u_ro + (u_rd * u_t)));
if ((u_d < 0.00045f)) {
return u_t;
}
u_t = (u_t + max(0.00042f, (u_d * 0.86f)));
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
u_res = min(u_res, min(max(((6.5f * u_h) / max(u_t, 0.01f)), 0.04f), 1.0f));
if ((u_res < 0.045f)) {
break;
}
u_t = (u_t + min(max((u_h * 0.84f), 0.009f), 0.16f));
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
return min(max((1.0f - (2.9f * u_occ)), 0.14f), 1.0f);
}
fn u_benchContactShadow(st__a0: vec3f, st__a1: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_lDir: vec3f = st__a1;
var u_dNear: f32 = u_mapDist((u_p + vec3f(0.0f, 0.012f, 0.0f)));
var u_dMid: f32 = u_mapDist((u_p + vec3f(0.0f, 0.075f, 0.0f)));
var u_contactAO: f32 = (st__smoothstep_f32(0.002f, 0.11f, u_dNear) * (0.45f + (0.55f * st__smoothstep_f32(0.02f, 0.24f, u_dMid))));
var u_raySh: f32 = u_calcSoftShadow((u_p + vec3f(0.0f, 0.008f, 0.0f)), u_lDir, 3.0f);
return mix(0.14f, 1.0f, ((0.35f + (0.65f * u_contactAO)) * (0.24f + (0.76f * u_raySh))));
}
fn u_studioEnv(st__a0: vec3f, st__a1: vec3f, st__a2: f32) -> vec3f {
var u_d: vec3f = st__a0;
var u_p: vec3f = st__a1;
var u_rough: f32 = st__a2;
var u_bg: vec3f = mix(vec3f(0.030f, 0.034f, 0.040f), vec3f(0.18f, 0.20f, 0.23f), vec3f(st__smoothstep_f32((-0.20f), 0.80f, (u_d).y)));
var u_a: vec3f = u_safeNorm((u_d + vec3f((0.06f * (u_p).x), (0.03f * (u_p).y), (0.06f * (u_p).z))));
var u_uv: vec2f = ((u_a).xz / max(0.14f, (u_a).y));
var u_blur: f32 = (0.055f + (u_rough * 0.85f));
var u_keyBox: f32 = (1.0f - st__smoothstep_f32((-u_blur), u_blur, max((abs(((u_uv).x + 0.54f)) - 0.58f), (abs(((u_uv).y + 0.20f)) - 0.76f))));
var u_rimStrip: f32 = (1.0f - st__smoothstep_f32((-u_blur), u_blur, max((abs(((u_uv).x - 1.24f)) - 0.18f), (abs(((u_uv).y - 0.16f)) - 1.48f))));
var u_negFlag: f32 = (1.0f - st__smoothstep_f32((-u_blur), u_blur, max((abs(((u_uv).y - 1.32f)) - 0.34f), (abs(((u_uv).x - 0.10f)) - 1.65f))));
var u_above: f32 = st__smoothstep_f32(0.04f, 0.22f, (u_a).y);
var u_az: f32 = atan2((u_a).z, ((u_a).x + 1e-7f));
var u_leftStrip: f32 = ((exp((-u_sq(((u_az + 1.12f) / (0.12f + (u_rough * 0.48f)))))) * st__smoothstep_f32((-0.30f), 0.05f, (u_a).y)) * (1.0f - st__smoothstep_f32(0.48f, 0.84f, (u_a).y)));
var u_rightStrip: f32 = ((exp((-u_sq(((u_az - 0.62f) / (0.15f + (u_rough * 0.52f)))))) * st__smoothstep_f32((-0.25f), 0.08f, (u_a).y)) * (1.0f - st__smoothstep_f32(0.50f, 0.85f, (u_a).y)));
var u_backPanel: f32 = ((exp((-u_sq(((u_az - 2.60f) / (0.28f + (u_rough * 0.56f)))))) * st__smoothstep_f32((-0.15f), 0.12f, (u_a).y)) * (1.0f - st__smoothstep_f32(0.56f, 0.86f, (u_a).y)));
if ((u_uLightMode == 1i)) {
{
var u_col: vec3f = (u_bg * (1.0f - ((0.82f * u_negFlag) * u_above)));
u_col = (u_col + (u_above * ((vec3f(1.25f) * u_keyBox) + (vec3f(0.90f) * u_rimStrip))));
u_col = (u_col + ((vec3f(0.88f) * u_leftStrip) + (vec3f(0.60f) * u_rightStrip)));
return vec3f(dot(u_col, vec3f(0.299f, 0.587f, 0.114f)));
}
}
if ((u_uLightMode == 2i)) {
{
var u_col: vec3f = ((u_bg * 0.50f) * (1.0f - ((0.86f * u_negFlag) * u_above)));
u_col = (u_col + ((vec3f(2.85f, 2.48f, 2.05f) * u_leftStrip) + (vec3f(0.68f, 0.80f, 0.96f) * u_rightStrip)));
u_col = (u_col + ((u_above * vec3f(0.38f, 0.42f, 0.48f)) * u_keyBox));
return u_col;
}
}
if ((u_uLightMode == 3i)) {
{
var u_col: vec3f = ((u_bg * 0.40f) * (1.0f - ((0.78f * u_negFlag) * u_above)));
u_col = (u_col + ((vec3f(3.15f, 2.68f, 2.15f) * u_backPanel) + (vec3f(0.76f, 0.88f, 1.08f) * u_rightStrip)));
u_col = (u_col + (u_above * ((vec3f(0.32f, 0.36f, 0.44f) * u_keyBox) + (vec3f(1.95f, 1.74f, 1.48f) * u_rimStrip))));
return u_col;
}
}
var u_col: vec3f = (u_bg * (1.0f - ((0.88f * u_negFlag) * u_above)));
u_col = (u_col + (u_above * ((vec3f(1.62f, 1.54f, 1.42f) * u_keyBox) + (vec3f(1.02f, 1.18f, 1.44f) * u_rimStrip))));
u_col = (u_col + ((vec3f(1.22f, 1.16f, 1.08f) * u_leftStrip) + (vec3f(0.78f, 0.86f, 0.98f) * u_rightStrip)));
u_col = (u_col + (vec3f(0.86f, 0.76f, 0.64f) * u_backPanel));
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
return min(6.5f, (((u_a2 / max(u_denom, 1e-5f)) * u_ndl) / ((4.0f * (u_ndl + 0.12f)) * (u_ndv + 0.12f))));
}
fn u_ggxAnisoSpec(st__a0: vec3f, st__a1: vec3f, st__a2: vec3f, st__a3: vec3f, st__a4: vec3f, st__a5: f32, st__a6: f32) -> f32 {
var u_n: vec3f = st__a0;
var u_t: vec3f = st__a1;
var u_b: vec3f = st__a2;
var u_v: vec3f = st__a3;
var u_l: vec3f = st__a4;
var u_roughT: f32 = st__a5;
var u_roughB: f32 = st__a6;
var u_h: vec3f = u_safeNorm((u_v + u_l));
var u_ndl: f32 = max(dot(u_n, u_l), 0.0f);
var u_ndv: f32 = max(dot(u_n, u_v), 0.01f);
var u_ndh: f32 = max(dot(u_n, u_h), 0.0f);
var u_tdh: f32 = dot(u_t, u_h);
var u_bdh: f32 = dot(u_b, u_h);
var u_aT: f32 = max(0.04f, (u_roughT * u_roughT));
var u_aB: f32 = max(0.04f, (u_roughB * u_roughB));
var u_e: f32 = ((u_sq((u_tdh / u_aT)) + u_sq((u_bdh / u_aB))) + (u_ndh * u_ndh));
var u_D: f32 = (1.0f / max(((((u_PI * u_aT) * u_aB) * u_e) * u_e), 1e-5f));
return min(7.0f, ((u_D * u_ndl) / ((4.0f * (u_ndl + 0.12f)) * (u_ndv + 0.12f))));
}
fn u_getLights(st__a0: vec3f, u_lKey: ptr<function, vec3f>, u_keyCol: ptr<function, vec3f>, u_lFill: ptr<function, vec3f>, u_fillCol: ptr<function, vec3f>, u_lRim: ptr<function, vec3f>, u_rimCol: ptr<function, vec3f>) {
var u_p: vec3f = st__a0;
if ((u_uLightMode == 1i)) {
{
(*u_lKey) = u_safeNorm((vec3f((-2.1f), 3.6f, 2.2f) - (0.16f * u_p)));
(*u_keyCol) = vec3f(0.92f);
(*u_lFill) = u_safeNorm(vec3f(2.8f, 1.9f, 1.3f));
(*u_fillCol) = vec3f(0.26f);
(*u_lRim) = u_safeNorm(vec3f(0.4f, 2.1f, (-3.2f)));
(*u_rimCol) = vec3f(0.32f);
}
} else {
if ((u_uLightMode == 2i)) {
{
(*u_lKey) = u_safeNorm((vec3f((-3.8f), 0.85f, 0.85f) - (0.10f * u_p)));
(*u_keyCol) = vec3f(1.88f, 1.66f, 1.38f);
(*u_lFill) = u_safeNorm(vec3f(2.6f, 1.4f, 1.8f));
(*u_fillCol) = vec3f(0.20f, 0.24f, 0.30f);
(*u_lRim) = u_safeNorm(vec3f(1.4f, 1.1f, (-2.5f)));
(*u_rimCol) = vec3f(0.45f, 0.50f, 0.60f);
}
} else {
if ((u_uLightMode == 3i)) {
{
(*u_lKey) = u_safeNorm((vec3f(0.25f, 1.45f, (-3.6f)) - (0.12f * u_p)));
(*u_keyCol) = vec3f(2.05f, 1.74f, 1.36f);
(*u_lFill) = u_safeNorm(vec3f((-2.1f), 2.1f, 2.6f));
(*u_fillCol) = vec3f(0.28f, 0.35f, 0.44f);
(*u_lRim) = u_safeNorm(vec3f(2.4f, 1.5f, (-1.8f)));
(*u_rimCol) = vec3f(0.84f, 0.76f, 0.64f);
}
} else {
{
(*u_lKey) = u_safeNorm((vec3f((-2.2f), 3.4f, 2.1f) - (0.16f * u_p)));
(*u_keyCol) = vec3f(1.12f, 1.06f, 0.98f);
(*u_lFill) = u_safeNorm((vec3f(2.7f, 1.8f, 1.2f) - (0.12f * u_p)));
(*u_fillCol) = vec3f(0.24f, 0.29f, 0.36f);
(*u_lRim) = u_safeNorm(vec3f(0.65f, 1.9f, (-3.1f)));
(*u_rimCol) = vec3f(0.52f, 0.56f, 0.64f);
}
}
}
}
}
fn u_glazeMicroHeight(st__a0: vec3f, st__a1: f32) -> f32 {
var u_q: vec3f = st__a0;
var u_fw: f32 = st__a1;
var u_r: f32 = length((u_q).xz);
var u_f1: f32 = (1.0f - st__smoothstep_f32(0.15f, 0.85f, (u_fw * 110.0f)));
var u_wheel: f32 = ((sin(((u_r * 135.0f) + (1.8f * u_vnoise2(((u_q).xz * 12.0f))))) * 0.42f) * u_f1);
var u_f2: f32 = (1.0f - st__smoothstep_f32(0.12f, 0.72f, (u_fw * 210.0f)));
var u_ripple: f32 = (((u_vnoise2((((u_q).xz * 48.0f) + vec2f(((u_q).y * 22.0f), (-3.4f)))) - 0.5f) * 0.55f) * u_f2);
return (u_wheel + u_ripple);
}
fn u_perturbGlazeNormal(st__a0: vec3f, st__a1: vec3f, st__a2: f32, st__a3: f32) -> vec3f {
var u_q: vec3f = st__a0;
var u_n: vec3f = st__a1;
var u_rayT: f32 = st__a2;
var u_focal: f32 = st__a3;
var u_fwRaw: f32 = min(length(fwidth((u_q).xz)), 0.06f);
var u_fw: f32 = max(u_fwRaw, (u_rayT / max((u_focal * min(((u_iResolution).xy).x, ((u_iResolution).xy).y)), 1.0f)));
var u_eps: f32 = max(0.0014f, (u_fw * 0.65f));
var u_h0: f32 = u_glazeMicroHeight(u_q, u_fw);
var u_hx: f32 = u_glazeMicroHeight((u_q + vec3f(u_eps, 0.0f, 0.0f)), u_fw);
var u_hz: f32 = u_glazeMicroHeight((u_q + vec3f(0.0f, 0.0f, u_eps)), u_fw);
var u_grad: vec3f = (vec3f(((u_hx - u_h0) / u_eps), 0.0f, ((u_hz - u_h0) / u_eps)) * 0.00055f);
u_grad = (u_grad - (u_n * dot(u_grad, u_n)));
return u_safeNorm((u_n - u_grad));
}
fn u_seamFrame(st__a0: vec3f, st__a1: i32, st__a2: vec3f, u_tSeam: ptr<function, vec3f>, u_bSeam: ptr<function, vec3f>) {
var u_q: vec3f = st__a0;
var u_idx: i32 = st__a1;
var u_n: vec3f = st__a2;
const u_e: f32 = 0.003f;
var u_gx: f32 = (u_shardCellSDF((u_q + vec3f(u_e, 0.0f, 0.0f)), u_idx) - u_shardCellSDF((u_q - vec3f(u_e, 0.0f, 0.0f)), u_idx));
var u_gz: f32 = (u_shardCellSDF((u_q + vec3f(0.0f, 0.0f, u_e)), u_idx) - u_shardCellSDF((u_q - vec3f(0.0f, 0.0f, u_e)), u_idx));
var u_across: vec3f = u_safeNorm(vec3f(u_gx, 0.0f, u_gz));
(*u_bSeam) = (u_across - (u_n * dot(u_across, u_n)));
if ((dot((*u_bSeam), (*u_bSeam)) < 1e-6f)) {
{
(*u_bSeam) = u_safeNorm(cross(u_n, select(vec3f(1.0f, 0.0f, 0.0f), vec3f(0.0f, 1.0f, 0.0f), (abs((u_n).y) < 0.9f))));
}
} else {
{
(*u_bSeam) = u_safeNorm((*u_bSeam));
}
}
(*u_tSeam) = u_safeNorm(cross(u_n, (*u_bSeam)));
}
fn u_shadeObject(st__a0: vec3f, st__a1: vec3f, st__a2: vec3f, st__a3: t_HitInfo, st__a4: f32, st__a5: f32) -> vec3f {
var u_p: vec3f = st__a0;
var u_n: vec3f = st__a1;
var u_rd: vec3f = st__a2;
var u_hit: t_HitInfo = st__a3;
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
var u_q: vec3f = u_hit.u_q;
var u_fwRaw: f32 = min(length(fwidth((u_q).xz)), 0.06f);
var u_fw: f32 = max(u_fwRaw, (u_rayT / max((u_focal * min(((u_iResolution).xy).x, ((u_iResolution).xy).y)), 1.0f)));
var u_albedo: vec3f = vec3f(0.04f);
var u_roughBase: f32 = 0.25f;
var u_roughCoat: f32 = 0.06f;
var u_coatWeight: f32 = 0.0f;
var u_metal: f32 = 0.0f;
var u_f0: f32 = 0.045f;
var u_isAnisoGold: bool = false;
var u_tSeam: vec3f = vec3f(1.0f, 0.0f, 0.0f);
var u_bSeam: vec3f = vec3f(0.0f, 0.0f, 1.0f);
var u_roughT: f32 = 0.16f;
var u_roughB: f32 = 0.34f;
var u_Ns: vec3f = u_n;
if ((u_hit.u_matId == u_MAT_GLAZE)) {
{
u_Ns = u_perturbGlazeNormal(u_q, u_n, u_rayT, u_focal);
var u_r: f32 = length((u_q).xz);
var u_rimBreak: f32 = (st__smoothstep_f32(0.68f, 0.90f, u_r) * st__smoothstep_f32(0.24f, 0.36f, (u_q).y));
var u_glazeVar: f32 = u_fbm2((((u_q).xz * 7.5f) + vec2f(2.1f, (-4.3f))));
var u_oilSpots: f32 = st__smoothstep_f32(0.70f, 0.88f, u_vnoise2((((u_q).xz * 34.0f) + vec2f(((u_q).y * 12.0f), 5.1f))));
var u_oilFilt: f32 = (1.0f - st__smoothstep_f32(0.18f, 0.90f, (u_fw * 140.0f)));
var u_darkGlaze: vec3f = mix(vec3f(0.022f, 0.021f, 0.023f), vec3f(0.048f, 0.036f, 0.028f), vec3f(u_glazeVar));
var u_rustBreak: vec3f = vec3f(0.145f, 0.068f, 0.032f);
var u_oilSpotCol: vec3f = vec3f(0.11f, 0.085f, 0.065f);
u_albedo = mix(u_darkGlaze, u_rustBreak, vec3f(((0.65f * u_rimBreak) * (0.55f + (0.45f * u_glazeVar)))));
u_albedo = mix(u_albedo, u_oilSpotCol, vec3f(((0.35f * u_oilSpots) * u_oilFilt)));
var u_nearSeam: f32 = exp((-u_sq((max(((-u_hit.u_dCell) - u_hit.u_wSeam), 0.0f) / 0.025f))));
u_albedo = (u_albedo * mix(1.0f, 0.82f, (u_nearSeam * 0.5f)));
u_roughBase = mix(0.20f, 0.28f, u_rimBreak);
u_roughCoat = 0.058f;
u_coatWeight = 0.88f;
u_f0 = 0.048f;
}
} else {
if ((u_hit.u_matId == u_MAT_FOOT)) {
{
var u_grain: f32 = u_fbm2((((u_q).xz * 32.0f) + vec2f(((u_q).y * 40.0f), 1.3f)));
var u_grog: f32 = st__smoothstep_f32(0.76f, 0.92f, u_vnoise2(((u_q).xz * 95.0f)));
var u_grogFilt: f32 = (1.0f - st__smoothstep_f32(0.15f, 0.85f, (u_fw * 240.0f)));
u_albedo = mix(vec3f(0.19f, 0.145f, 0.115f), vec3f(0.28f, 0.22f, 0.175f), vec3f(u_grain));
u_albedo = mix(u_albedo, vec3f(0.08f, 0.06f, 0.05f), vec3f(((0.45f * u_grog) * u_grogFilt)));
u_roughBase = 0.76f;
u_f0 = 0.032f;
}
} else {
if ((u_hit.u_matId == u_MAT_FRACTURE)) {
{
var u_fNoise: f32 = u_fbm2((vec2f(((u_q).x + (u_q).z), (u_q).y) * 44.0f));
var u_grog: f32 = u_vnoise2((vec2f(((u_q).x - (u_q).z), (u_q).y) * 140.0f));
var u_grogFilt: f32 = (1.0f - st__smoothstep_f32(0.12f, 0.78f, (u_fw * 260.0f)));
var u_clayCore: vec3f = mix(vec3f(0.21f, 0.165f, 0.135f), vec3f(0.32f, 0.26f, 0.21f), vec3f(u_fNoise));
u_clayCore = (u_clayCore * mix(0.88f, 1.12f, ((u_grog * u_grogFilt) + (0.5f * (1.0f - u_grogFilt)))));
var u_edgeDist: f32 = abs(u_hit.u_dDish);
var u_glazeCrust: f32 = st__smoothstep_f32(0.007f, 0.001f, u_edgeDist);
u_albedo = mix(u_clayCore, vec3f(0.045f, 0.035f, 0.030f), vec3f((0.75f * u_glazeCrust)));
var u_primer: f32 = (st__smoothstep_f32(0.011f, 0.002f, u_edgeDist) * st__smoothstep_f32(0.38f, 0.72f, u_fbm2((((u_q).xz * 26.0f) + ((u_q).y * 18.0f)))));
u_albedo = mix(u_albedo, vec3f(0.42f, 0.055f, 0.030f), vec3f((0.55f * u_primer)));
var u_eps: f32 = max(0.0015f, (u_fw * 0.7f));
var u_gx: f32 = (u_vnoise2((vec2f((((u_q).x + u_eps) + (u_q).z), (u_q).y) * 90.0f)) - u_vnoise2((vec2f((((u_q).x - u_eps) + (u_q).z), (u_q).y) * 90.0f)));
var u_gy: f32 = (u_vnoise2((vec2f(((u_q).x + (u_q).z), ((u_q).y + u_eps)) * 90.0f)) - u_vnoise2((vec2f(((u_q).x + (u_q).z), ((u_q).y - u_eps)) * 90.0f)));
var u_gritG: vec3f = ((vec3f(u_gx, u_gy, (u_gx * 0.5f)) * 0.16f) * u_grogFilt);
u_gritG = (u_gritG - (u_n * dot(u_gritG, u_n)));
u_Ns = u_safeNorm((u_n - u_gritG));
u_roughBase = mix(0.78f, 0.24f, ((u_primer * 0.6f) + (u_glazeCrust * 0.4f)));
u_coatWeight = (0.25f * u_primer);
u_roughCoat = 0.12f;
u_f0 = 0.036f;
}
} else {
{
var st__t6: vec3f = u_tSeam;
var st__t7: vec3f = u_bSeam;
u_seamFrame(u_q, u_hit.u_shardIdx, u_n, &st__t6, &st__t7);
u_tSeam = st__t6;
u_bSeam = st__t7;
var u_edgeFrac: f32 = u_sat(((-u_hit.u_dCell) / max(u_hit.u_wSeam, 0.004f)));
var u_brushNoise: f32 = u_fbm2(vec2f((dot(u_q, u_tSeam) * 24.0f), (dot(u_q, u_bSeam) * 65.0f)));
var u_streak: f32 = u_vnoise2(vec2f((dot(u_q, u_tSeam) * 14.0f), (dot(u_q, u_bSeam) * 110.0f)));
var u_shoulder: f32 = (st__smoothstep_f32(0.68f, 0.96f, u_edgeFrac) + (st__smoothstep_f32(0.14f, 0.0f, u_edgeFrac) * 0.55f));
var u_redPeek: f32 = st__smoothstep_f32(0.46f, 0.76f, (u_shoulder * (0.65f + (0.55f * u_brushNoise))));
var u_jointCut: f32 = (st__smoothstep_f32((-0.002f), (-0.010f), u_hit.u_dDish) * u_sat((u_uOpen * 1.4f)));
u_redPeek = u_sat(max((u_redPeek * 0.85f), (u_jointCut * 0.75f)));
var u_glintFilt: f32 = (1.0f - st__smoothstep_f32(0.10f, 0.70f, (u_fw * 190.0f)));
var u_gCell: vec2f = floor((vec2f(dot(u_q, u_tSeam), dot(u_q, u_bSeam)) * 220.0f));
var u_gHash1: f32 = u_hash21(u_gCell);
var u_gHash2: f32 = u_hash21((u_gCell + vec2f(17.3f, 41.9f)));
var u_sparkle: f32 = (st__smoothstep_f32(0.78f, 0.98f, u_gHash1) * u_glintFilt);
var u_brushPerturb: vec3f = ((u_bSeam * (((u_streak - 0.5f) * 0.09f) + (((u_gHash2 - 0.5f) * 0.14f) * u_glintFilt))) + (u_tSeam * (((u_gHash1 - 0.5f) * 0.08f) * u_glintFilt)));
u_Ns = u_safeNorm((u_n + (u_brushPerturb * (1.0f - (0.7f * u_redPeek)))));
var u_goldCol: vec3f = mix(vec3f(0.88f, 0.67f, 0.22f), vec3f(0.99f, 0.83f, 0.36f), vec3f(((0.45f + (0.35f * u_brushNoise)) + (0.20f * u_sparkle))));
var u_redUrushi: vec3f = vec3f(0.46f, 0.052f, 0.026f);
u_albedo = mix(u_goldCol, u_redUrushi, vec3f(u_redPeek));
u_metal = mix(0.95f, 0.0f, u_redPeek);
u_roughBase = mix(0.22f, 0.14f, u_redPeek);
u_roughT = mix(0.13f, 0.14f, u_redPeek);
u_roughB = mix(0.34f, 0.16f, u_redPeek);
u_coatWeight = mix(0.18f, 0.72f, u_redPeek);
u_roughCoat = 0.07f;
u_f0 = mix(0.88f, 0.046f, u_redPeek);
u_isAnisoGold = (u_redPeek < 0.65f);
}
}
}
}
if ((u_uLightMode == 1i)) {
{
var u_lum: f32 = dot(u_albedo, vec3f(0.299f, 0.587f, 0.114f));
if ((u_hit.u_matId == u_MAT_GOLD)) {
{
u_albedo = vec3f(mix(0.48f, 0.68f, u_sat(u_lum)));
u_metal = (u_metal * 0.45f);
}
} else {
{
u_albedo = vec3f(mix(0.16f, 0.38f, u_sat((u_lum * 1.4f))));
u_metal = (u_metal * 0.30f);
}
}
}
}
var u_ndlKey: f32 = max(dot(u_Ns, u_lKey), 0.0f);
var u_ndlFill: f32 = max(dot(u_Ns, u_lFill), 0.0f);
var u_ndlRim: f32 = max(dot(u_Ns, u_lRim), 0.0f);
var u_diff: vec3f = ((u_albedo * (1.0f - (0.88f * u_metal))) * ((((u_keyCol * (u_ndlKey * u_shKey)) + (u_fillCol * (0.42f + (0.58f * u_ndlFill)))) + (u_rimCol * (0.45f * u_ndlRim))) + (vec3f(0.065f, 0.072f, 0.082f) * (0.50f + (0.50f * (u_Ns).y)))));
var u_cosI: f32 = u_sat(dot(u_Ns, u_v));
var u_F0vec: vec3f = mix(vec3f(u_f0), u_albedo, vec3f(u_metal));
var u_F: vec3f = (u_F0vec + ((vec3f(1.0f) - u_F0vec) * u_safePow((1.0f - u_cosI), 5.0f)));
var u_Fcoat: f32 = (0.048f + (0.952f * u_safePow((1.0f - u_cosI), 5.0f)));
var u_refl: vec3f = reflect(u_rd, u_Ns);
var u_envReflDir: vec3f = u_refl;
if (u_isAnisoGold) {
{
var u_anisoN: vec3f = u_safeNorm((u_Ns + (u_bSeam * (dot(u_v, u_bSeam) * 0.22f))));
u_envReflDir = reflect(u_rd, u_anisoN);
}
}
var u_envBase: vec3f = u_studioEnv(u_envReflDir, u_p, u_roughBase);
var u_envCoat: vec3f = u_studioEnv(u_refl, u_p, u_roughCoat);
if ((u_metal > 0.35f)) {
{
var u_selfOcc: f32 = 1.0f;
{
var u_j: i32 = 1i;
loop {
if (!((u_j <= 3i))) { break; }
{
{
var u_s: f32 = (0.06f * f32((u_j * u_j)));
u_selfOcc = (u_selfOcc * mix(0.68f, 1.0f, st__smoothstep_f32(0.002f, 0.38f, (u_mapDist(((u_p + (u_Ns * 0.006f)) + (u_refl * u_s))) / u_s))));
}
}
continuing {
u_j = (u_j + 1i);
}
}
}
u_envBase = (u_envBase * u_selfOcc);
}
}
var u_specKey: f32;
var u_specFill: f32;
var u_specRim: f32;
if (u_isAnisoGold) {
{
u_specKey = u_ggxAnisoSpec(u_Ns, u_tSeam, u_bSeam, u_v, u_lKey, u_roughT, u_roughB);
u_specFill = u_ggxAnisoSpec(u_Ns, u_tSeam, u_bSeam, u_v, u_lFill, u_roughT, u_roughB);
u_specRim = u_ggxAnisoSpec(u_Ns, u_tSeam, u_bSeam, u_v, u_lRim, u_roughT, u_roughB);
}
} else {
{
u_specKey = u_ggxSpec(u_Ns, u_v, u_lKey, u_roughBase);
u_specFill = u_ggxSpec(u_Ns, u_v, u_lFill, u_roughBase);
u_specRim = u_ggxSpec(u_Ns, u_v, u_lRim, u_roughBase);
}
}
var u_specCoatKey: f32 = u_ggxSpec(u_Ns, u_v, u_lKey, u_roughCoat);
var u_specCoatRim: f32 = u_ggxSpec(u_Ns, u_v, u_lRim, u_roughCoat);
var u_specDirect: vec3f = ((u_F * ((((u_keyCol * u_specKey) * u_shKey) + ((u_fillCol * u_specFill) * 0.55f)) + ((u_rimCol * u_specRim) * 0.70f))) + ((u_coatWeight * (0.28f + (0.72f * u_Fcoat))) * (((u_keyCol * u_specCoatKey) * u_shKey) + ((u_rimCol * u_specCoatRim) * 0.80f))));
var u_specEnv: vec3f = ((((u_F * u_envBase) * (0.65f + (0.35f * u_metal))) + (((u_coatWeight * u_Fcoat) * u_envCoat) * 0.88f)) * (0.55f + (0.45f * u_shKey)));
var u_col: vec3f = (((u_ao * u_diff) + u_specDirect) + (u_specEnv * u_ao));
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
var st__t8: vec3f = u_lKey;
var st__t9: vec3f = u_keyCol;
var st__t10: vec3f = u_lFill;
var st__t11: vec3f = u_fillCol;
var st__t12: vec3f = u_lRim;
var st__t13: vec3f = u_rimCol;
u_getLights(u_p, &st__t8, &st__t9, &st__t10, &st__t11, &st__t12, &st__t13);
u_lKey = st__t8;
u_keyCol = st__t9;
u_lFill = st__t10;
u_fillCol = st__t11;
u_lRim = st__t12;
u_rimCol = st__t13;
var u_grain: f32 = (u_hash31((u_p * 230.0f)) - 0.5f);
var u_slateVar: f32 = (u_fbm2(((u_p).xz * 2.2f)) - 0.5f);
var u_base: vec3f = select(vec3f(0.18f, 0.185f, 0.195f), vec3f(0.23f), (u_uLightMode == 1i));
u_base = (u_base * ((1.0f + (0.025f * u_grain)) + (0.045f * u_slateVar)));
var u_sh: f32 = u_benchContactShadow(u_p, u_lKey);
var u_pool: f32 = (0.38f + (0.70f * exp(((-0.15f) * dot(((u_p).xz - vec2f((-0.15f), 0.12f)), ((u_p).xz - vec2f((-0.15f), 0.12f)))))));
var u_ndl: f32 = max((u_lKey).y, 0.08f);
var u_diff: vec3f = ((u_base * ((((u_keyCol * u_ndl) * (0.24f + (0.76f * u_sh))) + (u_fillCol * 0.32f)) + vec3f(0.10f))) * u_pool);
var u_refl: vec3f = reflect(u_rd, vec3f(0.0f, 1.0f, 0.0f));
var u_F: f32 = (0.024f + (0.976f * u_safePow((1.0f - u_sat((-(u_rd).y))), 5.0f)));
var u_env: vec3f = (((u_studioEnv(u_refl, u_p, 0.62f) * u_F) * 0.36f) * u_sh);
var u_col: vec3f = (u_diff + u_env);
var u_fog: f32 = st__smoothstep_f32(3.4f, 11.5f, length((u_p).xz));
var u_bg: vec3f = select(vec3f(0.065f, 0.072f, 0.084f), vec3f(0.10f), (u_uLightMode == 1i));
u_col = mix(u_col, u_bg, vec3f(u_fog));
if ((u_uLightMode == 1i)) {
{
u_col = vec3f(dot(u_col, vec3f(0.299f, 0.587f, 0.114f)));
}
}
return max(u_col, vec3f(0.0f));
}
fn u_getCamera(u_eye: ptr<function, vec3f>, u_target: ptr<function, vec3f>, u_focal: ptr<function, f32>) {
var u_drift: f32 = select(0.0f, (0.045f * sin((u_iTime * 0.42f))), (u_iTime > 0.0f));
if ((u_uCamMode == 1i)) {
{
(*u_eye) = vec3f((0.32f + (u_drift * 0.4f)), 0.88f, 0.76f);
(*u_target) = vec3f((-0.02f), 0.10f, (-0.02f));
(*u_focal) = 4.10f;
}
} else {
{
(*u_eye) = vec3f((0.88f + u_drift), 1.66f, 1.98f);
(*u_target) = vec3f(0.0f, 0.13f, (-0.02f));
(*u_focal) = 2.68f;
}
}
}
fn u_renderSample(st__a0: vec2f) -> vec3f {
var u_offset: vec2f = st__a0;
var u_eye: vec3f;
var u_target: vec3f;
var u_focal: f32;
var st__t14: vec3f = u_eye;
var st__t15: vec3f = u_target;
var st__t16: f32 = u_focal;
u_getCamera(&st__t14, &st__t15, &st__t16);
u_eye = st__t14;
u_target = st__t15;
u_focal = st__t16;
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
var u_hit: t_HitInfo = u_classifyHit(u_p);
return u_shadeObject(u_p, u_n, u_rd, u_hit, u_hitT, u_focal);
}
}
if ((u_benchT < u_FAR)) {
{
var u_p: vec3f = (u_eye + (u_rd * u_benchT));
return u_shadeBench(u_p, u_rd);
}
}
var u_bgLow: vec3f = select(vec3f(0.065f, 0.072f, 0.084f), vec3f(0.10f), (u_uLightMode == 1i));
var u_bgHigh: vec3f = select(vec3f(0.032f, 0.038f, 0.048f), vec3f(0.05f), (u_uLightMode == 1i));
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
