// Ported from metals/lib/06_powder_coat_orange_peel_texture.glsl with glsl-to-wgsl (naga-backed)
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
struct st__Out {
  @location(0) u_fragColor: vec4f,
}
fn st__smoothstep_f32(a: f32, b: f32, x: f32) -> f32 { let up = select(x >= a, x <= a, (bitcast<u32>(b) & ~bitcast<u32>(a) & u32(0x80000000u)) != u32(0u)); let t = select(clamp((x - a) / (b - a), f32(0.0f), f32(1.0f)), select(f32(0.0f), f32(1.0f), up), a == b); return t * t * (3.0f - 2.0f * t); }
fn st__rt_f32(x: f32) -> f32 { return x; }
fn u_rot2(st__a0: f32) -> mat2x2f {
var u_a: f32 = st__a0;
var u_s: f32 = sin(u_a);
var u_c: f32 = cos(u_a);
return mat2x2f(u_c, (-u_s), u_s, u_c);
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
fn u_hash31(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
u_p = fract((u_p * 0.1031f));
u_p = (u_p + dot(u_p, ((u_p).yzx + 33.33f)));
return fract((((u_p).x + (u_p).y) * (u_p).z));
}
fn u_vnoise(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_i: vec3f = floor(u_p);
var u_f: vec3f = fract(u_p);
var u_u: vec3f = ((u_f * u_f) * (3.0f - (2.0f * u_f)));
var u_n000: f32 = u_hash31((u_i + vec3f(0.0f, 0.0f, 0.0f)));
var u_n100: f32 = u_hash31((u_i + vec3f(1.0f, 0.0f, 0.0f)));
var u_n010: f32 = u_hash31((u_i + vec3f(0.0f, 1.0f, 0.0f)));
var u_n110: f32 = u_hash31((u_i + vec3f(1.0f, 1.0f, 0.0f)));
var u_n001: f32 = u_hash31((u_i + vec3f(0.0f, 0.0f, 1.0f)));
var u_n101: f32 = u_hash31((u_i + vec3f(1.0f, 0.0f, 1.0f)));
var u_n011: f32 = u_hash31((u_i + vec3f(0.0f, 1.0f, 1.0f)));
var u_n111: f32 = u_hash31((u_i + vec3f(1.0f, 1.0f, 1.0f)));
var u_nx00: f32 = mix(u_n000, u_n100, (u_u).x);
var u_nx10: f32 = mix(u_n010, u_n110, (u_u).x);
var u_nx01: f32 = mix(u_n001, u_n101, (u_u).x);
var u_nx11: f32 = mix(u_n011, u_n111, (u_u).x);
var u_nxy0: f32 = mix(u_nx00, u_nx10, (u_u).y);
var u_nxy1: f32 = mix(u_nx01, u_nx11, (u_u).y);
return mix(u_nxy0, u_nxy1, (u_u).z);
}
fn u_orangePeelHeight(st__a0: vec3f, st__a1: f32, st__a2: f32) -> f32 {
var u_p: vec3f = st__a0;
var u_open: f32 = st__a1;
var u_aaWrinkle: f32 = st__a2;
var u_q: vec3f = (u_p * 16.0f);
var u_w1: f32 = u_vnoise(u_q);
var u_w2: f32 = u_vnoise(((u_q * 1.35f) + vec3f((u_w1 * 0.55f), ((-u_w1) * 0.40f), (u_w1 * 0.50f))));
var u_peel: f32 = ((u_w1 * 0.62f) + (u_w2 * 0.38f));
var u_pebble: f32 = u_vnoise(((u_p * 26.0f) + vec3f((u_peel * 0.85f))));
var u_wrinkle: f32 = u_vnoise(((u_p * 42.0f) + vec3f((u_pebble * 0.75f))));
var u_wrinkleRidge: f32 = (1.0f - abs(((u_wrinkle * 2.0f) - 1.0f)));
var u_h: f32 = (((u_peel * mix(0.58f, 0.95f, u_open)) + ((u_pebble * mix(0.10f, 0.44f, u_open)) * mix(0.45f, 1.0f, u_aaWrinkle))) + (((u_wrinkleRidge * st__smoothstep_f32(0.25f, 1.0f, u_open)) * 0.26f) * u_aaWrinkle));
return u_h;
}
fn u_sdRoundBox(st__a0: vec3f, st__a1: vec3f, st__a2: f32) -> f32 {
var u_p: vec3f = st__a0;
var u_b: vec3f = st__a1;
var u_r: f32 = st__a2;
var u_q: vec3f = (abs(u_p) - u_b);
return ((length(max(u_q, vec3f(0.0f))) + min(max((u_q).x, max((u_q).y, (u_q).z)), 0.0f)) - u_r);
}
fn u_sdCylinderY(st__a0: vec3f, st__a1: f32, st__a2: f32) -> f32 {
var u_p: vec3f = st__a0;
var u_r: f32 = st__a1;
var u_h: f32 = st__a2;
var u_d: vec2f = (abs(vec2f(length((u_p).xz), (u_p).y)) - vec2f(u_r, u_h));
return (min(max((u_d).x, (u_d).y), 0.0f) + length(max(u_d, vec2f(0.0f))));
}
fn u_sdCylinderX(st__a0: vec3f, st__a1: f32, st__a2: f32) -> f32 {
var u_p: vec3f = st__a0;
var u_r: f32 = st__a1;
var u_h: f32 = st__a2;
var u_d: vec2f = (abs(vec2f(length((u_p).yz), (u_p).x)) - vec2f(u_r, u_h));
return (min(max((u_d).x, (u_d).y), 0.0f) + length(max(u_d, vec2f(0.0f))));
}
fn u_chipField(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_c: vec3f = (u_p - vec3f(0.305f, 0.975f, 0.305f));
var u_q: vec3f = vec3f(((u_c).x - (u_c).z), ((u_c).y * 1.35f), (((u_c).x + (u_c).z) * 0.95f));
var u_n1: f32 = (u_vnoise((u_p * 26.0f)) - 0.5f);
var u_n2: f32 = (u_vnoise((u_p * 62.0f)) - 0.5f);
var u_jagged: f32 = ((u_n1 * 0.032f) + (u_n2 * 0.014f));
var u_d: f32 = ((length((u_q * vec3f(0.75f, 1.05f, 1.15f))) - 0.088f) + u_jagged);
return u_d;
}
fn u_chipFieldSmall(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_c: vec3f = (u_p - vec3f(0.61f, 0.085f, 0.38f));
var u_n: f32 = ((u_vnoise((u_p * 48.0f)) - 0.5f) * 0.015f);
return ((length((u_c * vec3f(1.1f, 1.6f, 0.85f))) - 0.036f) + u_n);
}
fn u_getChipSDF(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
return min(u_chipField(u_p), u_chipFieldSmall(u_p));
}
fn u_mapHeroRaw(st__a0: vec3f, u_matId: ptr<function, i32>, u_edgeBead: ptr<function, f32>) -> f32 {
var u_p: vec3f = st__a0;
(*u_matId) = 0i;
(*u_edgeBead) = 0.0f;
var u_hoodCenter: vec3f = vec3f((-0.13f), 0.54f, (-0.13f));
var u_hoodHalf: vec3f = vec3f(0.39f, 0.40f, 0.39f);
var u_dOuter: f32 = u_sdRoundBox((u_p - u_hoodCenter), u_hoodHalf, 0.10f);
var u_innerCenter: vec3f = vec3f((-0.22f), 0.49f, (-0.22f));
var u_innerHalf: vec3f = vec3f(0.39f, 0.38f, 0.39f);
var u_dInner: f32 = u_sdRoundBox((u_p - u_innerCenter), u_innerHalf, 0.065f);
var u_dHood: f32 = u_smax(u_dOuter, (-u_dInner), 0.018f);
u_dHood = max(u_dHood, (-((u_p).y - 0.03f)));
var u_flangeCenter: vec3f = vec3f(0.05f, 0.045f, 0.05f);
var u_flangeHalf: vec3f = vec3f(0.62f, 0.025f, 0.62f);
var u_dFlange: f32 = u_sdRoundBox((u_p - u_flangeCenter), u_flangeHalf, 0.020f);
var u_dFlangeCut: f32 = u_sdRoundBox((u_p - vec3f((-0.36f), 0.05f, (-0.36f))), vec3f(0.30f, 0.12f, 0.30f), 0.08f);
u_dFlange = u_smax(u_dFlange, (-u_dFlangeCut), 0.022f);
var u_dMain: f32 = u_smin(u_dHood, u_dFlange, 0.055f);
var u_pFront: vec3f = (u_p - vec3f((-0.08f), 0.56f, 0.365f));
var u_dFrontEmboss: f32 = u_sdRoundBox(u_pFront, vec3f(0.18f, 0.14f, 0.014f), 0.024f);
u_dMain = u_smin(u_dMain, u_dFrontEmboss, 0.026f);
var u_dFrontRecess: f32 = u_sdRoundBox((u_p - vec3f((-0.08f), 0.56f, 0.392f)), vec3f(0.115f, 0.075f, 0.014f), 0.014f);
u_dMain = u_smax(u_dMain, (-u_dFrontRecess), 0.014f);
var u_pRight: vec3f = (u_p - vec3f(0.362f, 0.54f, (-0.06f)));
var u_dKnockoutOuter: f32 = u_sdCylinderX(u_pRight, 0.175f, 0.018f);
u_dMain = u_smin(u_dMain, u_dKnockoutOuter, 0.024f);
var u_rRing: f32 = (abs((length((u_pRight).yz) - 0.122f)) - 0.012f);
var u_dKnockoutRing: f32 = max(u_rRing, (abs(((u_pRight).x - 0.018f)) - 0.014f));
u_dMain = u_smax(u_dMain, (-u_dKnockoutRing), 0.008f);
var u_dTopRib: f32 = u_sdRoundBox((u_p - vec3f((-0.08f), 1.035f, (-0.08f))), vec3f(0.24f, 0.010f, 0.24f), 0.018f);
u_dMain = u_smin(u_dMain, u_dTopRib, 0.022f);
var u_dHole1: f32 = u_sdCylinderY((u_p - vec3f(0.51f, 0.05f, (-0.18f))), 0.078f, 0.12f);
var u_dHole2: f32 = u_sdCylinderY((u_p - vec3f((-0.18f), 0.05f, 0.51f)), 0.078f, 0.12f);
var u_dHole3: f32 = u_sdCylinderY((u_p - vec3f(0.49f, 0.05f, 0.49f)), 0.068f, 0.12f);
var u_dHoles: f32 = min(u_dHole1, min(u_dHole2, u_dHole3));
var u_nearHole: f32 = exp((-pow((abs(u_dHoles) * 24.0f), 2.0f)));
var u_nearFlangeEdge: f32 = (exp((-pow((abs(((u_p).y - 0.085f)) * 28.0f), 2.0f))) * st__smoothstep_f32(0.35f, 0.55f, max(abs((u_p).x), abs((u_p).z))));
(*u_edgeBead) = min(max((u_nearHole + (u_nearFlangeEdge * 0.7f)), 0.0f), 1.0f);
u_dMain = (u_dMain - (u_nearHole * 0.0045f));
u_dMain = u_smax(u_dMain, (-u_dHoles), 0.016f);
var u_yPos: vec3f = (u_p - vec3f(0.45f, 0.115f, 0.45f));
var u_dYellowClip: f32 = u_sdRoundBox(u_yPos, vec3f(0.12f, 0.028f, 0.12f), 0.016f);
var u_dYellowTab: f32 = u_sdRoundBox((u_p - vec3f(0.37f, 0.18f, 0.37f)), vec3f(0.055f, 0.075f, 0.055f), 0.018f);
var u_dYellow: f32 = u_smin(u_dYellowClip, u_dYellowTab, 0.024f);
u_dYellow = u_smax(u_dYellow, (-u_dHole3), 0.012f);
var u_dFinal: f32 = u_dMain;
if ((u_dYellow < u_dFinal)) {
{
u_dFinal = u_dYellow;
(*u_matId) = 1i;
}
}
var u_dChip: f32 = u_getChipSDF(u_p);
var u_chipStep: f32 = st__smoothstep_f32(0.012f, (-0.008f), u_dChip);
u_dFinal = (u_dFinal + (u_chipStep * 0.0105f));
return u_dFinal;
}
fn u_mapHero(st__a0: vec3f) -> f32 {
var u_p: vec3f = st__a0;
var u_dummyMat: i32;
var u_dummyBead: f32;
var st__t0: i32 = u_dummyMat;
var st__t1: f32 = u_dummyBead;
let st__t2: f32 = u_mapHeroRaw(u_p, &st__t0, &st__t1);
u_dummyMat = st__t0;
u_dummyBead = st__t1;
return st__t2;
}
fn u_calcNormalHero(st__a0: vec3f) -> vec3f {
var u_p: vec3f = st__a0;
const u_e: f32 = 0.0012f;
const u_k: vec2f = vec2f(1.0f, (-1.0f));
return normalize((((((u_k).xyy * u_mapHero((u_p + ((u_k).xyy * st__rt_f32(u_e))))) + ((u_k).yyx * u_mapHero((u_p + ((u_k).yyx * st__rt_f32(u_e)))))) + ((u_k).yxy * u_mapHero((u_p + ((u_k).yxy * st__rt_f32(u_e)))))) + ((u_k).xxx * u_mapHero((u_p + ((u_k).xxx * st__rt_f32(u_e)))))));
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
u_t = (u_t + max(u_h, 0.015f));
if (((u_res < 0.004f) | (u_t > u_tMax))) {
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
var u_i: i32 = 1i;
loop {
if (!((u_i <= 5i))) { break; }
{
{
var u_h: f32 = (0.025f + (0.055f * f32(u_i)));
var u_d: f32 = min(u_mapHero((u_p + (u_h * u_n))), ((u_p).y + (u_h * (u_n).y)));
u_occ = (u_occ + ((u_h - u_d) * u_sca));
u_sca = (u_sca * 0.68f);
}
}
continuing {
u_i = (u_i + 1i);
}
}
}
return min(max((1.0f - (2.3f * u_occ)), 0.14f), 1.0f);
}
fn u_sampleStudioEnv(st__a0: vec3f, st__a1: i32) -> vec3f {
var u_rd: vec3f = st__a0;
var u_lightMode: i32 = st__a1;
var u_dir: vec3f = normalize(u_rd);
var u_up: f32 = min(max((((u_dir).y * 0.5f) + 0.5f), 0.0f), 1.0f);
var u_baseSky: vec3f = mix(vec3f(0.055f, 0.060f, 0.068f), vec3f(0.14f, 0.15f, 0.17f), vec3f(st__smoothstep_f32(0.35f, 0.95f, u_up)));
if ((u_lightMode == 1i)) {
{
u_baseSky = vec3f(mix(0.065f, 0.155f, st__smoothstep_f32(0.35f, 0.95f, u_up)));
}
} else {
if ((u_lightMode == 2i)) {
{
u_baseSky = (u_baseSky * 0.62f);
}
} else {
if ((u_lightMode == 3i)) {
{
u_baseSky = (u_baseSky * 0.58f);
}
}
}
}
var u_col: vec3f = u_baseSky;
var u_sb1Dir: vec3f = normalize(vec3f(0.28f, 0.88f, 0.38f));
var u_sb1Right: vec3f = normalize(cross(vec3f(0.0f, 0.0f, 1.0f), u_sb1Dir));
var u_sb1Up: vec3f = cross(u_sb1Dir, u_sb1Right);
var u_sb1UV: vec2f = (vec2f(dot(u_dir, u_sb1Right), dot(u_dir, u_sb1Up)) / max(dot(u_dir, u_sb1Dir), 0.001f));
var u_sb1Mask: f32 = ((step(0.0f, dot(u_dir, u_sb1Dir)) * st__smoothstep_f32(0.56f, 0.44f, abs((u_sb1UV).x))) * st__smoothstep_f32(0.34f, 0.24f, abs((u_sb1UV).y)));
var u_sb1Fall: f32 = (1.0f - (0.28f * dot(u_sb1UV, u_sb1UV)));
var u_sb2Dir: vec3f = normalize(vec3f(0.86f, 0.34f, 0.38f));
if ((u_lightMode == 2i)) {
u_sb2Dir = normalize(vec3f(0.95f, 0.16f, 0.26f));
}
var u_sb2Right: vec3f = normalize(cross(vec3f(0.0f, 1.0f, 0.0f), u_sb2Dir));
var u_sb2Up: vec3f = cross(u_sb2Dir, u_sb2Right);
var u_sb2UV: vec2f = (vec2f(dot(u_dir, u_sb2Right), dot(u_dir, u_sb2Up)) / max(dot(u_dir, u_sb2Dir), 0.001f));
var u_sb2Mask: f32 = ((step(0.0f, dot(u_dir, u_sb2Dir)) * st__smoothstep_f32(0.24f, 0.15f, abs((u_sb2UV).x))) * st__smoothstep_f32(0.62f, 0.48f, abs((u_sb2UV).y)));
var u_sb3Dir: vec3f = normalize(vec3f((-0.78f), 0.42f, 0.46f));
var u_sb3Right: vec3f = normalize(cross(vec3f(0.0f, 1.0f, 0.0f), u_sb3Dir));
var u_sb3Up: vec3f = cross(u_sb3Dir, u_sb3Right);
var u_sb3UV: vec2f = (vec2f(dot(u_dir, u_sb3Right), dot(u_dir, u_sb3Up)) / max(dot(u_dir, u_sb3Dir), 0.001f));
var u_sb3Mask: f32 = ((step(0.0f, dot(u_dir, u_sb3Dir)) * st__smoothstep_f32(0.45f, 0.30f, abs((u_sb3UV).x))) * st__smoothstep_f32(0.42f, 0.28f, abs((u_sb3UV).y)));
var u_sb4Dir: vec3f = normalize(vec3f((-0.48f), 0.52f, (-0.70f)));
var u_sb4Right: vec3f = normalize(cross(vec3f(0.0f, 1.0f, 0.0f), u_sb4Dir));
var u_sb4Up: vec3f = cross(u_sb4Dir, u_sb4Right);
var u_sb4UV: vec2f = (vec2f(dot(u_dir, u_sb4Right), dot(u_dir, u_sb4Up)) / max(dot(u_dir, u_sb4Dir), 0.001f));
var u_sb4Mask: f32 = ((step(0.0f, dot(u_dir, u_sb4Dir)) * st__smoothstep_f32(0.58f, 0.42f, abs((u_sb4UV).x))) * st__smoothstep_f32(0.45f, 0.30f, abs((u_sb4UV).y)));
var u_c1: vec3f;
var u_c2: vec3f;
var u_c3: vec3f;
var u_c4: vec3f;
if ((u_lightMode == 1i)) {
{
u_c1 = vec3f(3.2f);
u_c2 = vec3f(2.4f);
u_c3 = vec3f(1.1f);
u_c4 = vec3f(2.0f);
}
} else {
if ((u_lightMode == 2i)) {
{
u_c1 = vec3f(0.85f, 0.88f, 0.94f);
u_c2 = vec3f(4.6f, 4.35f, 4.05f);
u_c3 = vec3f(0.55f, 0.62f, 0.72f);
u_c4 = vec3f(1.4f, 1.45f, 1.55f);
}
} else {
if ((u_lightMode == 3i)) {
{
u_c1 = vec3f(1.1f, 1.12f, 1.16f);
u_c2 = vec3f(0.85f, 0.86f, 0.90f);
u_c3 = vec3f(0.75f, 0.82f, 0.92f);
u_c4 = vec3f(5.8f, 5.65f, 5.45f);
}
} else {
{
u_c1 = vec3f(3.45f, 3.35f, 3.20f);
u_c2 = vec3f(2.75f, 2.62f, 2.45f);
u_c3 = vec3f(1.05f, 1.18f, 1.38f);
u_c4 = vec3f(2.35f, 2.42f, 2.55f);
}
}
}
}
u_col = (u_col + ((u_c1 * u_sb1Mask) * max(u_sb1Fall, 0.4f)));
u_col = (u_col + (u_c2 * u_sb2Mask));
u_col = (u_col + (u_c3 * u_sb3Mask));
u_col = (u_col + (u_c4 * u_sb4Mask));
var u_nf1Dir: vec3f = normalize(vec3f(0.55f, 0.25f, 0.79f));
var u_nf1: f32 = st__smoothstep_f32(0.86f, 0.94f, dot(u_dir, u_nf1Dir));
var u_nf2Dir: vec3f = normalize(vec3f((-0.32f), 0.68f, 0.66f));
var u_nf2: f32 = st__smoothstep_f32(0.88f, 0.95f, dot(u_dir, u_nf2Dir));
u_col = (u_col * ((1.0f - (0.78f * u_nf1)) * (1.0f - (0.72f * u_nf2))));
var u_below: f32 = st__smoothstep_f32(0.04f, (-0.35f), (u_dir).y);
var u_bounceCol: vec3f = select(vec3f(0.08f, 0.085f, 0.095f), vec3f(0.085f), (u_lightMode == 1i));
u_col = mix(u_col, u_bounceCol, vec3f(u_below));
return u_col;
}
fn u_D_GGX(st__a0: f32, st__a1: f32) -> f32 {
var u_NoH: f32 = st__a0;
var u_a: f32 = st__a1;
var u_a2: f32 = (u_a * u_a);
var u_d: f32 = (((u_NoH * u_NoH) * (u_a2 - 1.0f)) + 1.0f);
return (u_a2 / (((u_PI * u_d) * u_d) + 1e-6f));
}
fn u_G_Smith(st__a0: f32, st__a1: f32, st__a2: f32) -> f32 {
var u_NoV: f32 = st__a0;
var u_NoL: f32 = st__a1;
var u_r: f32 = st__a2;
var u_k: f32 = (u_r + 1.0f);
u_k = ((u_k * u_k) * 0.125f);
var u_gv: f32 = (u_NoV / ((u_NoV * (1.0f - u_k)) + u_k));
var u_gl: f32 = (u_NoL / ((u_NoL * (1.0f - u_k)) + u_k));
return (u_gv * u_gl);
}
fn u_F_Schlick(st__a0: f32, st__a1: vec3f) -> vec3f {
var u_VoH: f32 = st__a0;
var u_F0: vec3f = st__a1;
return (u_F0 + ((1.0f - u_F0) * pow(min(max((1.0f - u_VoH), 0.0f), 1.0f), 5.0f)));
}
fn u_evalDirectLight(st__a0: vec3f, st__a1: vec3f, st__a2: vec3f, st__a3: vec3f, st__a4: vec3f, st__a5: f32, st__a6: f32, st__a7: f32, st__a8: f32, st__a9: f32) -> vec3f {
var u_N: vec3f = st__a0;
var u_V: vec3f = st__a1;
var u_L: vec3f = st__a2;
var u_lightCol: vec3f = st__a3;
var u_albedo: vec3f = st__a4;
var u_metallic: f32 = st__a5;
var u_rough: f32 = st__a6;
var u_clearcoat: f32 = st__a7;
var u_coatRough: f32 = st__a8;
var u_shadow: f32 = st__a9;
var u_NoL: f32 = max(dot(u_N, u_L), 0.0f);
if (((u_NoL <= 0.0f) | (u_shadow <= 0.001f))) {
return vec3f(0.0f);
}
var u_NoV: f32 = max(dot(u_N, u_V), 0.001f);
var u_H: vec3f = normalize((u_V + u_L));
var u_NoH: f32 = max(dot(u_N, u_H), 0.0f);
var u_VoH: f32 = max(dot(u_V, u_H), 0.0f);
var u_F0: vec3f = mix(vec3f(0.042f), u_albedo, vec3f(u_metallic));
var u_a: f32 = max((u_rough * u_rough), 0.004f);
var u_D: f32 = u_D_GGX(u_NoH, u_a);
var u_G: f32 = u_G_Smith(u_NoV, u_NoL, u_rough);
var u_F: vec3f = u_F_Schlick(u_VoH, u_F0);
var u_spec: vec3f = (((u_D * u_G) * u_F) / (((4.0f * u_NoV) * u_NoL) + 1e-5f));
var u_kD: vec3f = ((1.0f - u_F) * (1.0f - u_metallic));
var u_diff: vec3f = ((u_kD * u_albedo) / u_PI);
var u_coatSpec: vec3f = vec3f(0.0f);
if ((u_clearcoat > 0.001f)) {
{
var u_ac: f32 = max((u_coatRough * u_coatRough), 0.003f);
var u_Dc: f32 = u_D_GGX(u_NoH, u_ac);
var u_Gc: f32 = u_G_Smith(u_NoV, u_NoL, u_coatRough);
var u_Fc: vec3f = u_F_Schlick(u_VoH, vec3f(0.045f));
u_coatSpec = ((u_clearcoat * ((u_Dc * u_Gc) * u_Fc)) / (((4.0f * u_NoV) * u_NoL) + 1e-5f));
}
}
return (((((u_diff + u_spec) + u_coatSpec) * u_lightCol) * u_NoL) * u_shadow);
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
var u_open: f32 = min(max(u_uOpen, 0.0f), 1.0f);
var u_ro: vec3f;
var u_ta: vec3f;
var u_focal: f32;
var u_sway: f32 = (sin((u_iTime * 0.25f)) * 0.04f);
if ((u_uCamMode == 1i)) {
{
u_ta = vec3f(0.24f, 0.87f, 0.24f);
u_ro = vec3f(1.06f, 1.32f, 1.12f);
let st__t3: vec2f = ((u_rot2((u_sway * 0.45f)) * ((u_ro).xz - (u_ta).xz)) + (u_ta).xz);
u_ro.x = st__t3.x;
u_ro.z = st__t3.y;
u_focal = 2.95f;
}
} else {
{
u_ta = vec3f(0.06f, 0.44f, 0.06f);
u_ro = vec3f(2.85f, 1.88f, 3.05f);
let st__t4: vec2f = (u_rot2(u_sway) * (u_ro).xz);
u_ro.x = st__t4.x;
u_ro.z = st__t4.y;
u_focal = 2.45f;
}
}
var u_fw: vec3f = normalize((u_ta - u_ro));
var u_rt: vec3f = normalize(cross(u_fw, vec3f(0.0f, 1.0f, 0.0f)));
var u_up: vec3f = cross(u_rt, u_fw);
var u_rd: vec3f = normalize(((((u_uv).x * u_rt) + ((u_uv).y * u_up)) + (u_focal * u_fw)));
var u_bgCol: vec3f = ((u_sampleStudioEnv(u_rd, u_uLightMode) * 0.28f) + vec3f(0.055f, 0.060f, 0.068f));
if ((u_uLightMode == 1i)) {
{
u_bgCol = vec3f(dot(u_bgCol, vec3f(0.3333f)));
}
}
var u_col: vec3f = u_bgCol;
var u_t: f32 = 0.0f;
var u_tMax: f32 = 14.0f;
var u_hit: bool = false;
{
var u_i: i32 = 0i;
loop {
if (!((u_i < 128i))) { break; }
{
{
var u_p: vec3f = (u_ro + (u_rd * u_t));
var u_dHero: f32 = u_mapHero(u_p);
var u_dScene: f32 = min(u_dHero, (u_p).y);
if ((u_dScene < 0.0007f)) {
{
u_hit = true;
break;
}
}
u_t = (u_t + (u_dScene * 0.92f));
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
if (u_hit) {
{
var u_p: vec3f = (u_ro + (u_rd * u_t));
var u_matId: i32;
var u_edgeBead: f32;
var st__t5: i32 = u_matId;
var st__t6: f32 = u_edgeBead;
let st__t7: f32 = u_mapHeroRaw(u_p, &st__t5, &st__t6);
u_matId = st__t5;
u_edgeBead = st__t6;
var u_dHero: f32 = st__t7;
var u_isBench: bool = ((u_p).y <= (u_dHero + 0.001f));
var u_L1: vec3f;
var u_L2: vec3f;
var u_L3: vec3f;
var u_C1: vec3f;
var u_C2: vec3f;
var u_C3: vec3f;
if ((u_uLightMode == 1i)) {
{
u_L1 = normalize(vec3f(0.55f, 0.78f, 0.42f));
u_L2 = normalize(vec3f((-0.72f), 0.48f, 0.48f));
u_L3 = normalize(vec3f((-0.42f), 0.56f, (-0.70f)));
u_C1 = vec3f(2.45f);
u_C2 = vec3f(0.82f);
u_C3 = vec3f(1.35f);
}
} else {
if ((u_uLightMode == 2i)) {
{
u_L1 = normalize(vec3f(0.92f, 0.22f, 0.30f));
u_L2 = normalize(vec3f((-0.55f), 0.65f, 0.52f));
u_L3 = normalize(vec3f((-0.35f), 0.30f, (-0.88f)));
u_C1 = vec3f(3.20f, 3.02f, 2.82f);
u_C2 = vec3f(0.58f, 0.64f, 0.74f);
u_C3 = vec3f(1.15f, 1.20f, 1.28f);
}
} else {
if ((u_uLightMode == 3i)) {
{
u_L1 = normalize(vec3f((-0.46f), 0.54f, (-0.70f)));
u_L2 = normalize(vec3f(0.60f, 0.52f, 0.60f));
u_L3 = normalize(vec3f(0.75f, 0.35f, (-0.55f)));
u_C1 = vec3f(3.85f, 3.72f, 3.55f);
u_C2 = vec3f(0.88f, 0.92f, 0.98f);
u_C3 = vec3f(1.65f, 1.72f, 1.85f);
}
} else {
{
u_L1 = normalize(vec3f(0.56f, 0.76f, 0.44f));
u_L2 = normalize(vec3f((-0.74f), 0.44f, 0.50f));
u_L3 = normalize(vec3f((-0.45f), 0.58f, (-0.68f)));
u_C1 = vec3f(2.65f, 2.55f, 2.40f);
u_C2 = vec3f(0.76f, 0.86f, 1.02f);
u_C3 = vec3f(1.55f, 1.62f, 1.74f);
}
}
}
}
var u_V: vec3f = (-u_rd);
if (u_isBench) {
{
var u_N: vec3f = vec3f(0.0f, 1.0f, 0.0f);
var u_ao: f32 = u_calcAO(u_p, u_N);
var u_sh1: f32 = u_calcSoftShadow((u_p + (u_N * 0.014f)), u_L1, 5.5f, 9.0f);
var u_sh2: f32 = u_calcSoftShadow((u_p + (u_N * 0.014f)), u_L2, 5.5f, 6.0f);
var u_grain: f32 = (u_vnoise((u_p * 65.0f)) * 0.018f);
var u_radial: f32 = st__smoothstep_f32(4.2f, 0.6f, length((u_p).xz));
var u_benchAlbedo: vec3f = select(((vec3f(0.105f, 0.112f, 0.122f) * mix(0.62f, 1.0f, u_radial)) + u_grain), (vec3f((0.11f + u_grain)) * mix(0.65f, 1.0f, u_radial)), (u_uLightMode == 1i));
var u_direct: vec3f = ((u_evalDirectLight(u_N, u_V, u_L1, u_C1, u_benchAlbedo, 0.0f, 0.44f, 0.0f, 0.3f, u_sh1) + u_evalDirectLight(u_N, u_V, u_L2, u_C2, u_benchAlbedo, 0.0f, 0.44f, 0.0f, 0.3f, u_sh2)) + u_evalDirectLight(u_N, u_V, u_L3, (u_C3 * 0.45f), u_benchAlbedo, 0.0f, 0.44f, 0.0f, 0.3f, 1.0f));
var u_R: vec3f = reflect((-u_V), u_N);
var u_envR: vec3f = u_sampleStudioEnv(u_R, u_uLightMode);
var u_NoV: f32 = max(dot(u_N, u_V), 0.001f);
var u_F: vec3f = u_F_Schlick(u_NoV, vec3f(0.035f));
var u_amb: vec3f = (((u_benchAlbedo * (0.18f + (0.14f * u_radial))) * u_ao) + (((u_envR * u_F) * 0.32f) * u_ao));
u_col = (u_direct + u_amb);
var u_fog: f32 = (1.0f - exp((((-0.022f) * u_t) * u_t)));
u_col = mix(u_col, u_bgCol, vec3f(min(max(u_fog, 0.0f), 0.92f)));
}
} else {
{
var u_Ng: vec3f = u_calcNormalHero(u_p);
var u_ao: f32 = u_calcAO(u_p, u_Ng);
var u_dChip: f32 = u_getChipSDF(u_p);
var u_bareSteelMask: f32 = st__smoothstep_f32(0.002f, (-0.014f), u_dChip);
var u_primerMask: f32 = (st__smoothstep_f32(0.016f, 0.003f, u_dChip) * (1.0f - u_bareSteelMask));
var u_intactMask: f32 = (1.0f - min(max((u_bareSteelMask + u_primerMask), 0.0f), 1.0f));
var u_fp: f32 = length(fwidth(u_p));
var u_aaWrinkle: f32 = st__smoothstep_f32(0.024f, 0.003f, u_fp);
var u_aaGrad: f32 = (1.0f / (1.0f + (u_fp * 42.0f)));
var u_eps: f32 = max(0.0022f, (u_fp * 0.45f));
var u_h0: f32 = u_orangePeelHeight(u_p, u_open, u_aaWrinkle);
var u_gradPeel: vec3f = (vec3f((u_orangePeelHeight((u_p + vec3f(u_eps, 0.0f, 0.0f)), u_open, u_aaWrinkle) - u_h0), (u_orangePeelHeight((u_p + vec3f(0.0f, u_eps, 0.0f)), u_open, u_aaWrinkle) - u_h0), (u_orangePeelHeight((u_p + vec3f(0.0f, 0.0f, u_eps)), u_open, u_aaWrinkle) - u_h0)) / u_eps);
u_gradPeel = (u_gradPeel - (u_Ng * dot(u_gradPeel, u_Ng)));
var u_peelStrength: f32 = ((mix(0.0068f, 0.0195f, u_open) * u_aaGrad) * (1.0f - (u_edgeBead * 0.22f)));
var u_N: vec3f = normalize((u_Ng - ((u_gradPeel * u_peelStrength) * u_intactMask)));
if ((u_intactMask < 0.99f)) {
{
var u_ce: f32 = 0.002f;
var u_chipGrad: vec3f = (vec3f((u_getChipSDF((u_p + vec3f(u_ce, 0.0f, 0.0f))) - u_dChip), (u_getChipSDF((u_p + vec3f(0.0f, u_ce, 0.0f))) - u_dChip), (u_getChipSDF((u_p + vec3f(0.0f, 0.0f, u_ce))) - u_dChip)) / u_ce);
u_chipGrad = (u_chipGrad - (u_Ng * dot(u_chipGrad, u_Ng)));
var u_lipBand: f32 = exp((-pow(((u_dChip - 0.002f) * 85.0f), 2.0f)));
u_N = normalize((u_N - ((u_chipGrad * u_lipBand) * 0.35f)));
var u_steelGrain: f32 = (u_vnoise((u_p * vec3f(190.0f, 40.0f, 190.0f))) - 0.5f);
u_N = normalize((u_N + ((vec3f(u_steelGrain, 0.0f, (-u_steelGrain)) * 0.08f) * u_bareSteelMask)));
}
}
var u_tealBase: vec3f = vec3f(0.024f, 0.235f, 0.268f);
var u_yellowBase: vec3f = vec3f(0.76f, 0.46f, 0.018f);
var u_coatAlbedo: vec3f = select(u_tealBase, u_yellowBase, (u_matId == 1i));
if ((u_uLightMode == 1i)) {
{
u_coatAlbedo = select(vec3f(0.45f), vec3f(0.55f), (u_matId == 1i));
}
}
u_coatAlbedo = (u_coatAlbedo * mix(0.92f, 1.06f, min(max((u_h0 * 0.85f), 0.0f), 1.0f)));
u_coatAlbedo = (u_coatAlbedo * (1.0f - (u_edgeBead * 0.06f)));
var u_primerAlbedo: vec3f = vec3f(0.42f, 0.44f, 0.43f);
var u_steelAlbedo: vec3f = vec3f(0.58f, 0.60f, 0.64f);
var u_albedo: vec3f = (((u_coatAlbedo * u_intactMask) + (u_primerAlbedo * u_primerMask)) + (u_steelAlbedo * u_bareSteelMask));
var u_metallic: f32 = u_bareSteelMask;
var u_coatRough: f32 = (mix(0.085f, 0.22f, u_open) + ((1.0f - min(max(u_h0, 0.0f), 1.0f)) * 0.035f));
var u_baseRough: f32 = mix(0.24f, 0.44f, u_open);
var u_rough: f32 = (((u_baseRough * u_intactMask) + (0.74f * u_primerMask)) + (0.30f * u_bareSteelMask));
var u_clearcoat: f32 = (u_intactMask * mix(0.95f, 0.72f, u_open));
var u_sh1: f32 = u_calcSoftShadow((u_p + (u_Ng * 0.014f)), u_L1, 4.5f, 10.0f);
var u_sh2: f32 = u_calcSoftShadow((u_p + (u_Ng * 0.014f)), u_L2, 4.5f, 7.0f);
var u_sh3: f32 = u_calcSoftShadow((u_p + (u_Ng * 0.014f)), u_L3, 4.5f, 8.0f);
var u_direct: vec3f = ((u_evalDirectLight(u_N, u_V, u_L1, u_C1, u_albedo, u_metallic, u_rough, u_clearcoat, u_coatRough, u_sh1) + u_evalDirectLight(u_N, u_V, u_L2, u_C2, u_albedo, u_metallic, u_rough, u_clearcoat, u_coatRough, u_sh2)) + u_evalDirectLight(u_N, u_V, u_L3, u_C3, u_albedo, u_metallic, u_rough, u_clearcoat, u_coatRough, u_sh3));
var u_NoV: f32 = max(dot(u_N, u_V), 0.001f);
var u_R: vec3f = reflect((-u_V), u_N);
var u_envSharp: vec3f = u_sampleStudioEnv(u_R, u_uLightMode);
var u_envBroad: vec3f = (((0.50f * u_sampleStudioEnv(normalize((u_R + (u_N * 0.28f))), u_uLightMode)) + (0.25f * u_sampleStudioEnv(normalize((u_R + vec3f(0.18f, 0.14f, (-0.15f)))), u_uLightMode))) + (0.25f * u_sampleStudioEnv(normalize((u_R + vec3f((-0.16f), 0.12f, 0.18f))), u_uLightMode)));
var u_envSpec: vec3f = mix(u_envSharp, u_envBroad, vec3f(st__smoothstep_f32(0.06f, 0.42f, u_rough)));
var u_envCoat: vec3f = mix(u_envSharp, u_envBroad, vec3f(st__smoothstep_f32(0.05f, 0.26f, u_coatRough)));
var u_F0: vec3f = mix(vec3f(0.042f), u_albedo, vec3f(u_metallic));
var u_F: vec3f = u_F_Schlick(u_NoV, u_F0);
var u_Fc: vec3f = u_F_Schlick(u_NoV, vec3f(0.048f));
var u_skyDiff: vec3f = ((u_sampleStudioEnv(u_N, u_uLightMode) * 0.18f) + vec3f(0.11f, 0.12f, 0.13f));
if ((u_uLightMode == 1i)) {
u_skyDiff = vec3f(dot(u_skyDiff, vec3f(0.3333f)));
}
var u_diffIBL: vec3f = (((((1.0f - u_metallic) * (1.0f - u_F)) * u_albedo) * u_skyDiff) * u_ao);
var u_specIBL: vec3f = (((u_envSpec * u_F) * (1.0f - (u_rough * 0.55f))) * mix(0.65f, 1.0f, u_ao));
var u_coatIBL: vec3f = ((((u_envCoat * u_Fc) * u_clearcoat) * (1.0f - (u_coatRough * 0.45f))) * mix(0.70f, 1.0f, u_ao));
var u_rimFresnel: f32 = (pow((1.0f - u_NoV), 4.0f) * u_intactMask);
var u_edgeGlow: vec3f = (((u_sampleStudioEnv(u_R, u_uLightMode) * u_rimFresnel) * 0.14f) * (0.6f + (0.4f * u_edgeBead)));
u_col = ((((u_direct + u_diffIBL) + u_specIBL) + u_coatIBL) + u_edgeGlow);
}
}
}
}
var u_vig: f32 = (1.0f - (0.16f * dot(u_uv, u_uv)));
u_col = (u_col * u_vig);
u_col = (u_acesToneMap((u_col * 0.84f)) * 0.92f);
if ((u_uLightMode == 1i)) {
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
