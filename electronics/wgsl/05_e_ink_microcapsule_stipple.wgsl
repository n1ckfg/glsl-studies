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
var<private> uResolution: vec2f;
var<private> uTime: f32;
var<private> uOpen: f32;
var<private> uLightMode: i32;
var<private> uCamMode: i32;
var<private> frag_coord_bu: vec4f;
var<private> fragColor_out: vec4f;
fn glsl_refract3(i: vec3f, n: vec3f, eta: f32) -> vec3f {
    let ndoti = dot(n, i);
    let k = 1.0 - eta * eta * (1.0 - ndoti * ndoti);
    if (k < 0.0) {
        return vec3f(0.0);
    }
    return eta * i - (eta * ndoti + sqrt(k)) * n;
}
const PI: f32 = 3.14159265359;
const TILT_ANGLE: f32 = 0.21;
const BODY_HALF: vec3f = vec3f(0.44, 0.017, 0.57);
const CORNER_R: f32 = 0.042;
const EDGE_BEVEL: f32 = 0.0045;
const SCR_MIN: vec2f = vec2f((-0.385), (-0.505));
const SCR_MAX: vec2f = vec2f(0.315, 0.475);
fn hash12(p_in: vec2f) -> f32 {
    var p: vec2f = p_in;
var p3: vec3f = fract((vec3f(p.xyx) * vec3f(0.1031)));
p3 = p3 + (dot(p3, (p3.yzx + vec3f(33.33))));
return fract((((p3.x + p3.y)) * p3.z));
}
fn hash22(p_in: vec2f) -> vec2f {
    var p: vec2f = p_in;
var p3: vec3f = fract((vec3f(p.xyx) * vec3f(0.1031, 0.1030, 0.0973)));
p3 = p3 + (dot(p3, (p3.yzx + vec3f(33.33))));
return fract((((p3.xx + p3.yz)) * p3.zy));
}
fn vnoise(p_in: vec2f) -> f32 {
    var p: vec2f = p_in;
var i: vec2f = floor(p);
var f: vec2f = fract(p);
var u: vec2f = ((f * f) * ((vec2f(3.0) - (vec2f(2.0) * f))));
return mix(mix(hash12((i + vec2f(0.0, 0.0))), hash12((i + vec2f(1.0, 0.0))), u.x), mix(hash12((i + vec2f(0.0, 1.0))), hash12((i + vec2f(1.0, 1.0))), u.x), u.y);
}
fn fbm2(p_in: vec2f) -> f32 {
    var p: vec2f = p_in;
var v: f32 = 0.0;
var a: f32 = 0.5;
var m: mat2x2f = mat2x2f(0.80, (-0.60), 0.60, 0.80);
for (var i: i32 = 0; (i < 4); i = i + 1) {
v = v + ((a * vnoise(p)));
p = (((m * p) * vec2f(2.03)) + vec2f(13.7, 9.2));
a = a * (0.5);
}
return v;
}
fn rot2(a_in: f32) -> mat2x2f {
    var a: f32 = a_in;
var c: f32 = cos(a);
var s: f32 = sin(a);
return mat2x2f(c, (-s), s, c);
}
fn sdRoundedBox2D(p_in: vec2f, b_in: vec2f, r_in: f32) -> f32 {
    var p: vec2f = p_in;
    var b: vec2f = b_in;
    var r: f32 = r_in;
var q: vec2f = ((abs(p) - b) + vec2f(r));
return ((length(max(q, vec2f(0.0))) + min(max(q.x, q.y), 0.0)) - r);
}
fn sdSegment2D(p_in: vec2f, a_in: vec2f, b_in: vec2f) -> f32 {
    var p: vec2f = p_in;
    var a: vec2f = a_in;
    var b: vec2f = b_in;
var pa: vec2f = (p - a);
var ba: vec2f = (b - a);
var h: f32 = clamp((dot(pa, ba) / max(dot(ba, ba), 1e-6)), 0.0, 1.0);
return length((pa - (ba * vec2f(h))));
}
fn sdBox3D(p_in: vec3f, b_in: vec3f) -> f32 {
    var p: vec3f = p_in;
    var b: vec3f = b_in;
var q: vec3f = (abs(p) - b);
return (length(max(q, vec3f(0.0))) + min(max(q.x, max(q.y, q.z)), 0.0));
}
fn toLocal(p_in: vec3f) -> vec3f {
    var p: vec3f = p_in;
var c: f32 = cos(TILT_ANGLE);
var s: f32 = sin(TILT_ANGLE);
var yOff: f32 = (((BODY_HALF.y * c) + (BODY_HALF.z * s)) + (EDGE_BEVEL * 0.85));
var q: vec3f = (p - vec3f(0.0, yOff, 0.0));
var yz: vec2f = vec2f(((q.y * c) + (q.z * s)), (((-q.y) * s) + (q.z * c)));
return vec3f(q.x, yz.x, yz.y);
}
fn mapHero(p_in: vec3f) -> f32 {
    var p: vec3f = p_in;
var q: vec3f = toLocal(p);
var dPlan: f32 = sdRoundedBox2D(q.xz, (BODY_HALF.xz - vec2f(EDGE_BEVEL)), CORNER_R);
var w: vec2f = vec2f(dPlan, (abs(q.y) - ((BODY_HALF.y - EDGE_BEVEL))));
var dBody: f32 = ((min(max(w.x, w.y), 0.0) + length(max(w, vec2f(0.0)))) - EDGE_BEVEL);
var scrCenter: vec2f = (vec2f(0.5) * ((SCR_MIN + SCR_MAX)));
var scrHalf: vec2f = (vec2f(0.5) * ((SCR_MAX - SCR_MIN)));
var dScrPlan: f32 = sdRoundedBox2D((q.xz - scrCenter), scrHalf, 0.008);
var scrRecess: f32 = (smoothstep(0.004, (-0.004), dScrPlan) * smoothstep(0.004, 0.014, q.y));
dBody = dBody + ((0.00055 * scrRecess));
var bezelSeam: f32 = (exp(((-abs((dPlan + 0.006))) * 260.0)) * smoothstep(0.008, 0.015, q.y));
dBody = dBody + ((0.0004 * bezelSeam));
var btn1Pos: vec2f = vec2f(0.378, (-0.095));
var btn2Pos: vec2f = vec2f(0.378, 0.055);
var dBtn1XZ: f32 = sdRoundedBox2D((q.xz - btn1Pos), vec2f(0.014, 0.058), 0.012);
var dBtn2XZ: f32 = sdRoundedBox2D((q.xz - btn2Pos), vec2f(0.014, 0.058), 0.012);
var dBtnXZ: f32 = min(dBtn1XZ, dBtn2XZ);
var wBtn: vec2f = vec2f(dBtnXZ, (abs((q.y - ((BODY_HALF.y + 0.0012)))) - 0.0022));
var dButtons: f32 = ((min(max(wBtn.x, wBtn.y), 0.0) + length(max(wBtn, vec2f(0.0)))) - 0.0014);
var backYAtZ: f32 = ((((BODY_HALF.y * cos(TILT_ANGLE)) + (BODY_HALF.z * sin(TILT_ANGLE))) - (((-0.28)) * sin(TILT_ANGLE))) - (BODY_HALF.y * cos(TILT_ANGLE)));
var footH: f32 = max((backYAtZ * 0.5), 0.02);
var pFoot: vec3f = (p - vec3f(0.0, footH, (-0.27)));
var dFoot: f32 = (sdBox3D(pFoot, vec3f(0.28, (footH - 0.004), 0.045)) - 0.004);
dFoot = max(dFoot, (q.y + (BODY_HALF.y * 0.5)));
var pPwr: vec3f = (q - vec3f(0.31, 0.0, ((-BODY_HALF.z) - 0.001)));
var dPwr: f32 = (sdBox3D(pPwr, vec3f(0.028, 0.0032, 0.0025)) - 0.0015);
var d: f32 = min(dBody, dButtons);
d = min(d, dFoot);
d = min(d, dPwr);
return d;
}
fn mapScene(p_in: vec3f) -> f32 {
    var p: vec3f = p_in;
return min(p.y, mapHero(p));
}
fn calcNormalHero(p_in: vec3f) -> vec3f {
    var p: vec3f = p_in;
let h: f32 = 0.0011;
let k: vec2f = vec2f(1.0, (-1.0));
return normalize(((((k.xyy * vec3f(mapHero((p + (k.xyy * vec3f(h)))))) + (k.yyx * vec3f(mapHero((p + (k.yyx * vec3f(h))))))) + (k.yxy * vec3f(mapHero((p + (k.yxy * vec3f(h))))))) + (k.xxx * vec3f(mapHero((p + (k.xxx * vec3f(h))))))));
}
fn calcSoftShadow(p_in: vec3f, N_in: vec3f, rd_in: vec3f, tMax_in: f32, k_in: f32) -> f32 {
    var p: vec3f = p_in;
    var N: vec3f = N_in;
    var rd: vec3f = rd_in;
    var tMax: f32 = tMax_in;
    var k: f32 = k_in;
var ro: vec3f = (p + (N * vec3f(0.014)));
var res: f32 = 1.0;
var t: f32 = 0.025;
for (var i: i32 = 0; (i < 48); i = i + 1) {
var h: f32 = mapHero((ro + (rd * vec3f(t))));
res = min(res, ((k * h) / t));
t = t + (max(h, 0.015));
if (((res < 0.002) || (t > tMax))) {
break;
}
}
return clamp(res, 0.0, 1.0);
}
fn calcAO(p_in: vec3f, N_in: vec3f) -> f32 {
    var p: vec3f = p_in;
    var N: vec3f = N_in;
var occ: f32 = 0.0;
var sca: f32 = 1.0;
for (var i: i32 = 0; (i < 5); i = i + 1) {
var h: f32 = (0.014 + (0.042 * f32(i)));
var d: f32 = mapScene((p + (vec3f(h) * N)));
occ = occ + ((((h - d)) * sca));
sca = sca * (0.72);
}
return clamp((1.0 - (2.2 * occ)), 0.15, 1.0);
}
fn sdLetterE(p_in: vec2f) -> f32 {
    var p: vec2f = p_in;
var d: f32 = sdSegment2D(p, vec2f((-0.32), (-0.45)), vec2f((-0.32), 0.45));
d = min(d, sdSegment2D(p, vec2f((-0.32), 0.45), vec2f(0.30, 0.45)));
d = min(d, sdSegment2D(p, vec2f((-0.32), 0.02), vec2f(0.20, 0.02)));
d = min(d, sdSegment2D(p, vec2f((-0.32), (-0.45)), vec2f(0.32, (-0.45))));
return (d - 0.095);
}
fn sdLetterI(p_in: vec2f) -> f32 {
    var p: vec2f = p_in;
var d: f32 = sdSegment2D(p, vec2f(0.0, (-0.45)), vec2f(0.0, 0.45));
d = min(d, sdSegment2D(p, vec2f((-0.20), 0.45), vec2f(0.20, 0.45)));
d = min(d, sdSegment2D(p, vec2f((-0.20), (-0.45)), vec2f(0.20, (-0.45))));
return (d - 0.090);
}
fn sdLetterN(p_in: vec2f) -> f32 {
    var p: vec2f = p_in;
var d: f32 = sdSegment2D(p, vec2f((-0.32), (-0.45)), vec2f((-0.32), 0.45));
d = min(d, sdSegment2D(p, vec2f((-0.32), 0.45), vec2f(0.32, (-0.45))));
d = min(d, sdSegment2D(p, vec2f(0.32, (-0.45)), vec2f(0.32, 0.45)));
return (d - 0.090);
}
fn sdLetterK(p_in: vec2f) -> f32 {
    var p: vec2f = p_in;
var d: f32 = sdSegment2D(p, vec2f((-0.32), (-0.45)), vec2f((-0.32), 0.45));
d = min(d, sdSegment2D(p, vec2f((-0.30), (-0.02)), vec2f(0.30, 0.45)));
d = min(d, sdSegment2D(p, vec2f((-0.10), 0.14), vec2f(0.32, (-0.45))));
return (d - 0.090);
}
fn sdDigit0(p_in: vec2f) -> f32 {
    var p: vec2f = p_in;
var q: vec2f = vec2f((p.x * 1.25), p.y);
return (abs(sdRoundedBox2D(q, vec2f(0.34, 0.45), 0.24)) - 0.085);
}
fn sdDigit5(p_in: vec2f) -> f32 {
    var p: vec2f = p_in;
var d: f32 = sdSegment2D(p, vec2f(0.28, 0.45), vec2f((-0.26), 0.45));
d = min(d, sdSegment2D(p, vec2f((-0.26), 0.45), vec2f((-0.26), 0.04)));
d = min(d, sdSegment2D(p, vec2f((-0.26), 0.04), vec2f(0.14, 0.04)));
var arc: f32 = abs((length((p - vec2f(0.06, (-0.20)))) - 0.24));
if (((p.x < 0.06) && (p.y > (-0.18)))) {
arc = 1.0;
}
d = min(d, arc);
d = min(d, sdSegment2D(p, vec2f((-0.26), (-0.44)), vec2f(0.08, (-0.44))));
return (d - 0.085);
}
fn sampleEditorialPage(uv_in: vec2f, aa_in: f32) -> f32 {
    var uv: vec2f = uv_in;
    var aa: f32 = aa_in;
var ink: f32 = 0.0;
var topRule: f32 = (abs((uv.y - 0.905)) - 0.0022);
var midRule: f32 = (abs((uv.y - 0.430)) - 0.0018);
var botRule: f32 = (abs((uv.y - 0.085)) - 0.0018);
var inMargins: f32 = (step(0.08, uv.x) * step(uv.x, 0.92));
ink = max(ink, (inMargins * smoothstep(aa, (-aa), min(topRule, min(midRule, botRule)))));
var pFolio: vec2f = ((((uv - vec2f(0.84, 0.935))) * vec2f(1.0, 1.40)) / vec2f(0.036));
var dF0: f32 = sdDigit0((pFolio + vec2f(0.55, 0.0)));
var dF5: f32 = sdDigit5((pFolio - vec2f(0.55, 0.0)));
ink = max(ink, smoothstep((aa * 28.0), ((-aa) * 28.0), min(dF0, dF5)));
if (((((uv.y > 0.922) && (uv.y < 0.948)) && (uv.x > 0.08)) && (uv.x < 0.46))) {
var wIdx: f32 = floor((uv.x * 24.0));
var wHash: f32 = hash12(vec2f(wIdx, 7.0));
if ((wHash > 0.25)) {
var bar: f32 = (abs((uv.y - 0.935)) - 0.0045);
ink = max(ink, (smoothstep(aa, (-aa), bar) * 0.88));
}
}
var aspect: vec2f = vec2f(1.0, 1.40);
var cDia: vec2f = vec2f(0.36, 0.67);
var pDia: vec2f = (((uv - cDia)) * aspect);
var rDia: f32 = length(pDia);
var ring1: f32 = (abs((rDia - 0.245)) - 0.0055);
var ring2: f32 = (abs((rDia - 0.195)) - 0.0022);
var ring3: f32 = (abs((rDia - 0.145)) - 0.0022);
var dRings: f32 = min(ring1, min(ring2, ring3));
ink = max(ink, smoothstep((aa * 1.4), ((-aa) * 1.4), dRings));
var solidCircle: f32 = (length((pDia - vec2f((-0.045), 0.035))) - 0.115);
var cutCircle: f32 = (length((pDia - vec2f(0.025, 0.065))) - 0.095);
var crescent: f32 = max(solidCircle, (-cutCircle));
ink = max(ink, smoothstep((aa * 1.4), ((-aa) * 1.4), crescent));
var grayDisk: f32 = (length((pDia - vec2f(0.085, (-0.055)))) - 0.105);
var grayMask: f32 = smoothstep((aa * 1.4), ((-aa) * 1.4), grayDisk);
ink = mix(ink, max(ink, 0.48), grayMask);
var crossH: f32 = max((abs(pDia.y) - 0.0016), (abs(pDia.x) - 0.28));
var crossV: f32 = max((abs(pDia.x) - 0.0016), (abs(pDia.y) - 0.28));
var diagL: f32 = (sdSegment2D(pDia, vec2f((-0.22), (-0.20)), vec2f(0.24, 0.22)) - 0.0018);
ink = max(ink, (smoothstep((aa * 1.4), ((-aa) * 1.4), min(diagL, min(crossH, crossV))) * 0.85));
var pWord: vec2f = ((((uv - vec2f(0.755, 0.72))) * aspect) / vec2f(0.095));
var dI: f32 = sdLetterI((pWord - vec2f((-0.92), 0.0)));
var dN: f32 = sdLetterN((pWord - vec2f((-0.14), 0.0)));
var dK: f32 = sdLetterK((pWord - vec2f(0.72, 0.0)));
var dWord: f32 = min(dI, min(dN, dK));
ink = max(ink, smoothstep((aa * 12.0), ((-aa) * 12.0), dWord));
var pSub: vec2f = ((((uv - vec2f(0.755, 0.575))) * aspect) / vec2f(0.062));
var dE: f32 = sdLetterE((pSub - vec2f((-0.95), 0.0)));
var dDot: f32 = (length((pSub - vec2f((-0.34), 0.0))) - 0.11);
var d0: f32 = sdDigit0((pSub - vec2f(0.24, 0.0)));
var d5: f32 = sdDigit5((pSub - vec2f(0.98, 0.0)));
var dSub: f32 = min(min(dE, dDot), min(d0, d5));
ink = max(ink, smoothstep((aa * 18.0), ((-aa) * 18.0), dSub));
if (((((uv.x > 0.56) && (uv.x < 0.92)) && (uv.y > 0.455)) && (uv.y < 0.498))) {
var tStep: f32 = (((uv.x - 0.56)) / 0.36);
var stepIdx: f32 = floor((tStep * 5.0));
var tone: f32 = (stepIdx / 4.0);
var cellUV: vec2f = vec2f(fract((tStep * 5.0)), (((uv.y - 0.455)) / 0.043));
var border: f32 = max((abs((cellUV.x - 0.5)) - 0.45), (abs((cellUV.y - 0.5)) - 0.44));
var boxFill: f32 = smoothstep(0.02, (-0.02), border);
var outline: f32 = smoothstep(0.03, 0.0, (abs(border) - 0.015));
ink = max(ink, mix(0.0, tone, boxFill));
ink = max(ink, (outline * 0.75));
}
if (((((uv.x > 0.08) && (uv.x < 0.92)) && (uv.y > 0.115)) && (uv.y < 0.402))) {
var colGap: f32 = abs((uv.x - 0.50));
if ((colGap > 0.028)) {
var colId: f32 = select(0.0, 1.0, (uv.x > 0.50));
var rowF: f32 = (((0.402 - uv.y)) / 0.024);
var rowIdx: f32 = floor(rowF);
var rowLocal: f32 = fract(rowF);
if ((abs((rowIdx - 5.0)) > 0.1)) {
var colX: f32 = select((((uv.x - 0.08)) / 0.392), (((uv.x - 0.528)) / 0.392), (colId > 0.5));
var lineLen: f32 = select(0.98, 0.62, (((rowIdx == 4.0) || (rowIdx == 11.0))));
if (((colX > 0.0) && (colX < lineLen))) {
var wordCoord: f32 = ((colX * 8.5) + (hash12(vec2f(rowIdx, (colId * 17.0))) * 3.0));
var wordCell: f32 = fract(wordCoord);
var wordId: f32 = floor(wordCoord);
var isSpace: f32 = step(0.84, wordCell);
if ((isSpace < 0.5)) {
var charCoord: f32 = (colX * 48.0);
var charId: f32 = floor(charCoord);
var charF: f32 = fract(charCoord);
var hGlyph: f32 = hash12(vec2f((charId + (rowIdx * 31.0)), ((colId * 11.0) + wordId)));
var yTop: f32 = (0.28 - (0.14 * step(0.75, hGlyph)));
var yBot: f32 = (0.74 + (0.12 * step(0.85, fract((hGlyph * 7.3)))));
var inGlyphY: f32 = (smoothstep((yTop - 0.08), (yTop + 0.04), rowLocal) * smoothstep((yBot + 0.08), (yBot - 0.04), rowLocal));
var strokeX: f32 = (smoothstep(0.10, 0.25, charF) * smoothstep(0.92, 0.76, charF));
var counter: f32 = (1.0 - (((((0.45 * smoothstep(0.32, 0.45, charF)) * smoothstep(0.68, 0.55, charF)) * smoothstep(0.42, 0.50, rowLocal)) * smoothstep(0.64, 0.56, rowLocal)) * step(0.35, hGlyph)));
ink = max(ink, (((inGlyphY * strokeX) * counter) * 0.94));
}
}
}
}
}
if (((((uv.y > 0.046) && (uv.y < 0.062)) && (uv.x > 0.08)) && (uv.x < 0.42))) {
var bar: f32 = (abs((uv.y - 0.054)) - 0.0028);
var gap: f32 = step(0.18, fract((uv.x * 16.0)));
ink = max(ink, ((smoothstep(aa, (-aa), bar) * gap) * 0.65));
}
return clamp(ink, 0.0, 1.0);
}
fn sampleGhostPage(uv_in: vec2f) -> f32 {
    var uv: vec2f = uv_in;
var g: f32 = 0.0;
var p: vec2f = (((uv - vec2f(0.44, 0.62))) * vec2f(1.0, 1.40));
var ring: f32 = (abs((length(p) - 0.29)) - 0.014);
g = max(g, smoothstep(0.008, (-0.008), ring));
var rule: f32 = (abs((uv.y - 0.52)) - 0.005);
g = max(g, ((smoothstep(0.005, (-0.005), rule) * step(0.12, uv.x)) * step(uv.x, 0.88)));
if (((((uv.x > 0.14) && (uv.x < 0.84)) && (uv.y > 0.20)) && (uv.y < 0.46))) {
var band: f32 = smoothstep(0.35, 0.55, sin((uv.y * 190.0)));
g = max(g, (band * 0.6));
}
return g;
}
struct EInkSample {
    albedo: vec3f,
    microBump: f32,
    wallMask: f32,
    refreshGlow: f32,
};
fn evalEInkSurface(uv_in: vec2f, openVal_in: f32, lightModeF_in: f32) -> EInkSample {
    var uv: vec2f = uv_in;
    var openVal: f32 = openVal_in;
    var lightModeF: f32 = lightModeF_in;
var outS: EInkSample;
var capScale: vec2f = vec2f(155.0, (155.0 * 1.40));
var pCap: vec2f = (uv * capScale);
var fwCap: f32 = max(length(fwidth(pCap)), 0.001);
var fwUV: f32 = max(length(fwidth(uv)), 0.0004);
var macroVis: f32 = (1.0 - smoothstep(0.32, 1.35, fwCap));
var iCell: vec2f = floor(pCap);
var fCell: vec2f = fract(pCap);
var minDist: f32 = 8.0;
var secondDist: f32 = 8.0;
var bestOffset: vec2f = vec2f(0.0);
var bestCellId: vec2f = vec2f(0.0);
for (var y: i32 = (-1); (y <= 1); y = y + 1) {
for (var x: i32 = (-1); (x <= 1); x = x + 1) {
var nb: vec2f = vec2f(f32(x), f32(y));
var id: vec2f = (iCell + nb);
var rnd: vec2f = hash22(id);
var center: vec2f = ((nb + vec2f(0.18)) + (vec2f(0.64) * rnd));
var diff: vec2f = (center - fCell);
var d: f32 = length(diff);
if ((d < minDist)) {
secondDist = minDist;
minDist = d;
bestOffset = diff;
bestCellId = id;
}
else {
if ((d < secondDist)) {
secondDist = d;
}
}
}
}
var capCenterUV: vec2f = ((((iCell + fCell) + bestOffset)) / capScale);
var capRand: f32 = hash12((bestCellId + vec2f(41.3, 19.7)));
var capRand2: f32 = hash12(((bestCellId * vec2f(1.7)) + vec2f(7.1, 83.2)));
var capRadius: f32 = (0.43 + (0.045 * capRand));
var edgeDist: f32 = (secondDist - minDist);
var wallAA: f32 = max((fwCap * 0.85), 0.02);
var insideCircle: f32 = smoothstep((capRadius + wallAA), (capRadius - wallAA), minDist);
var insideCell: f32 = smoothstep(0.0, (wallAA * 1.5), (edgeDist - 0.055));
var capsuleMask: f32 = (insideCircle * insideCell);
var sweepCoord: f32 = ((((1.0 - uv.y)) * 0.82) + (uv.x * 0.18));
var sweepFront: f32 = mix((-0.18), 1.18, clamp(openVal, 0.0, 1.0));
var distToFront: f32 = (sweepCoord - sweepFront);
var flippedMask: f32 = smoothstep(0.015, (-0.015), distToFront);
var frontBand: f32 = ((exp((-pow((distToFront / 0.042), 2.0))) * smoothstep(0.0, 0.04, openVal)) * smoothstep(1.0, 0.96, openVal));
var flashPulse: f32 = (sin((distToFront * 95.0)) * frontBand);
var pageAA: f32 = max((fwUV * 0.75), 0.00055);
var inkPixel: f32 = sampleEditorialPage(uv, pageAA);
var inkCenter: f32 = sampleEditorialPage(capCenterUV, 0.0012);
var gradStep: vec2f = (vec2f(1.0) / capScale);
var gx: f32 = (sampleEditorialPage((capCenterUV + vec2f((gradStep.x * 0.6), 0.0)), 0.0012) - sampleEditorialPage((capCenterUV - vec2f((gradStep.x * 0.6), 0.0)), 0.0012));
var gy: f32 = (sampleEditorialPage((capCenterUV + vec2f(0.0, (gradStep.y * 0.6))), 0.0012) - sampleEditorialPage((capCenterUV - vec2f(0.0, (gradStep.y * 0.6))), 0.0012));
var inkGrad: vec2f = vec2f(gx, gy);
var ghost: f32 = (sampleGhostPage(capCenterUV) * ((0.032 + (0.025 * flippedMask))));
var inkPolPixel: f32 = mix(inkPixel, (1.0 - inkPixel), flippedMask);
var inkPolCenter: f32 = mix(inkCenter, (1.0 - inkCenter), flippedMask);
inkPolCenter = clamp(((inkPolCenter + (ghost * ((1.0 - (2.0 * inkPolCenter))))) + (flashPulse * 0.55)), 0.0, 1.0);
inkPolPixel = clamp(((inkPolPixel + (ghost * ((1.0 - (2.0 * inkPolPixel))))) + (flashPulse * 0.55)), 0.0, 1.0);
var localCap: vec2f = ((-bestOffset) / vec2f(max(capRadius, 0.01)));
var gradLen: f32 = length(inkGrad);
var splitDir: vec2f = select(vec2f(cos((capRand * 6.2831)), sin((capRand * 6.2831))), (normalize(inkGrad) * vec2f((select(1.0, (-1.0), (flippedMask > 0.5))))), (gradLen > 0.04));
var domainNoise: f32 = ((((vnoise(((localCap * vec2f(3.8)) + (bestCellId * vec2f(2.3)))) - 0.5)) * 0.62) + (((vnoise(((localCap * vec2f(9.5)) + (bestCellId * vec2f(5.7)))) - 0.5)) * 0.28));
var signedCoord: f32 = ((dot(localCap, splitDir) * 0.52) + domainNoise);
var thresh: f32 = (((inkPolCenter - 0.5)) * 1.45);
var pigmentAA: f32 = max((fwCap * 0.9), 0.06);
var blackPigment: f32 = smoothstep((signedCoord - pigmentAA), (signedCoord + pigmentAA), thresh);
var granules: f32 = (((vnoise(((pCap * vec2f(4.5)) + vec2f(3.1, 7.4))) - 0.5)) * 0.14);
blackPigment = mix(blackPigment, fract(((capRand2 + (granules * 4.0)) + (openVal * 5.0))), (frontBand * 0.65));
var heroStipple: f32 = clamp(((inkPolPixel + (((capRand - 0.5)) * 0.035)) + (granules * 0.25)), 0.0, 1.0);
var finalBlack: f32 = mix(heroStipple, clamp((blackPigment + (granules * 0.5)), 0.0, 1.0), macroVis);
var whiteTiO2: vec3f = mix(vec3f(0.755, 0.742, 0.706), vec3f(0.740, 0.740, 0.740), lightModeF);
var blackCarbon: vec3f = mix(vec3f(0.048, 0.050, 0.055), vec3f(0.050, 0.050, 0.050), lightModeF);
var binderTint: vec3f = mix(vec3f(0.460, 0.454, 0.436), vec3f(0.455, 0.455, 0.455), lightModeF);
var capVar: f32 = (1.0 + ((((capRand - 0.5)) * 0.06) * macroVis));
var domeShade: f32 = (1.0 - ((0.11 * smoothstep(0.18, 0.46, minDist)) * macroVis));
var capColor: vec3f = ((mix(whiteTiO2, blackCarbon, finalBlack) * vec3f(capVar)) * vec3f(domeShade));
var wallBlend: f32 = mix(1.0, capsuleMask, (macroVis * 0.82));
var surfaceCol: vec3f = mix((binderTint * vec3f(mix(0.92, 0.42, inkPolCenter))), capColor, wallBlend);
var sheetGrain: f32 = (((fbm2((uv * vec2f(28.0))) - 0.5)) * 0.018);
surfaceCol = surfaceCol * (((1.0 + sheetGrain)));
outS.albedo = max(surfaceCol, vec3f(0.025));
outS.microBump = ((((1.0 - smoothstep(0.0, capRadius, minDist))) * macroVis) * 0.35);
outS.wallMask = (1.0 - wallBlend);
outS.refreshGlow = frontBand;
return outS;
}
fn evalStudioEnv(rd_in: vec3f, lightMode_in: i32) -> vec3f {
    var rd: vec3f = rd_in;
    var lightMode: i32 = lightMode_in;
var isNeutral: bool = ((lightMode == 1));
var up: f32 = clamp(rd.y, (-1.0), 1.0);
var floorCol: vec3f = select(vec3f(0.15, 0.155, 0.165), vec3f(0.16), isNeutral);
var ceilCol: vec3f = select(vec3f(0.28, 0.295, 0.32), vec3f(0.30), isNeutral);
var env: vec3f = mix(floorCol, ceilCol, smoothstep((-0.25), 0.65, up));
var keyBoxDir: vec3f = normalize(vec3f(0.32, 0.85, 0.42));
var keyBox: f32 = smoothstep(0.76, 0.94, dot(rd, keyBoxDir));
var keyCol: vec3f = select(vec3f(1.92, 1.86, 1.76), vec3f(1.85), isNeutral);
var fillBoxDir: vec3f = normalize(vec3f((-0.75), 0.52, 0.40));
var fillBox: f32 = smoothstep(0.72, 0.92, dot(rd, fillBoxDir));
var fillCol: vec3f = select(vec3f(0.76, 0.84, 0.96), vec3f(0.85), isNeutral);
var rimBoxDir: vec3f = normalize(vec3f((-0.20), 0.48, (-0.85)));
var rimBox: f32 = smoothstep(0.84, 0.97, dot(rd, rimBoxDir));
var rimCol: vec3f = select(vec3f(1.22, 1.28, 1.38), vec3f(1.30), isNeutral);
var negFlagL: f32 = smoothstep(0.68, 0.90, dot(rd, normalize(vec3f((-0.96), 0.12, (-0.22)))));
var negFlagR: f32 = smoothstep(0.72, 0.92, dot(rd, normalize(vec3f(0.96, 0.10, (-0.18)))));
env = env * ((((1.0 - (0.58 * negFlagL))) * ((1.0 - (0.52 * negFlagR)))));
if ((lightMode == 2)) {
env = env * (0.55);
var grazeDir: vec3f = normalize(vec3f(0.92, 0.24, 0.30));
var grazeBox: f32 = smoothstep(0.82, 0.97, dot(rd, grazeDir));
env = env + ((vec3f(grazeBox) * vec3f(2.35, 2.24, 2.08)));
env = env + (((vec3f(fillBox) * fillCol) * vec3f(0.35)));
}
else {
if ((lightMode == 3)) {
env = env * (0.48);
env = env + ((vec3f(rimBox) * vec3f(2.80, 2.86, 2.95)));
env = env + (((vec3f(keyBox) * keyCol) * vec3f(0.25)));
}
else {
env = env + ((((vec3f(keyBox) * keyCol) + (vec3f(fillBox) * fillCol)) + ((vec3f(rimBox) * rimCol) * vec3f(0.55))));
}
}
return env;
}
fn D_GGX(NoH_in: f32, a_in: f32) -> f32 {
    var NoH: f32 = NoH_in;
    var a: f32 = a_in;
var a2: f32 = (a * a);
var d: f32 = (((NoH * NoH) * ((a2 - 1.0))) + 1.0);
return (a2 / max(((PI * d) * d), 1e-5));
}
fn G_Smith(NoV_in: f32, NoL_in: f32, a_in: f32) -> f32 {
    var NoV: f32 = NoV_in;
    var NoL: f32 = NoL_in;
    var a: f32 = a_in;
var k: f32 = ((((a + 1.0)) * ((a + 1.0))) * 0.125);
var gv: f32 = (NoV / (((NoV * ((1.0 - k))) + k)));
var gl: f32 = (NoL / (((NoL * ((1.0 - k))) + k)));
return (gv * gl);
}
fn F_Schlick(VoH_in: f32, F0_in: vec3f) -> vec3f {
    var VoH: f32 = VoH_in;
    var F0: vec3f = F0_in;
return (F0 + (((vec3f(1.0) - F0)) * vec3f(pow(clamp((1.0 - VoH), 0.0, 1.0), 5.0))));
}
fn shadePBR(N_in: vec3f, V_in: vec3f, L_in: vec3f, lightCol_in: vec3f, albedo_in: vec3f, rough_in: f32, metallic_in: f32) -> vec3f {
    var N: vec3f = N_in;
    var V: vec3f = V_in;
    var L: vec3f = L_in;
    var lightCol: vec3f = lightCol_in;
    var albedo: vec3f = albedo_in;
    var rough: f32 = rough_in;
    var metallic: f32 = metallic_in;
var H: vec3f = normalize((V + L));
var NoL: f32 = max(dot(N, L), 0.0);
var NoV: f32 = max(dot(N, V), 0.001);
var NoH: f32 = max(dot(N, H), 0.0);
var VoH: f32 = max(dot(V, H), 0.0);
if ((NoL <= 0.0)) {
return vec3f(0.0);
}
var F0: vec3f = mix(vec3f(0.04), albedo, metallic);
var a: f32 = max((rough * rough), 0.004);
var D: f32 = D_GGX(NoH, a);
var G: f32 = G_Smith(NoV, NoL, rough);
var F: vec3f = F_Schlick(VoH, F0);
var spec: vec3f = (((vec3f((D * G)) * F)) / vec3f(max(((4.0 * NoV) * NoL), 0.001)));
var kD: vec3f = (((vec3f(1.0) - F)) * vec3f(((1.0 - metallic))));
var diff: vec3f = ((kD * albedo) / vec3f(PI));
return ((((diff + spec)) * lightCol) * vec3f(NoL));
}
fn acesToneMap(x_in: vec3f) -> vec3f {
    var x: vec3f = x_in;
let a: f32 = 2.51;
let b: f32 = 0.03;
let c: f32 = 2.43;
let d: f32 = 0.59;
let e: f32 = 0.14;
return clamp((((x * (((vec3f(a) * x) + vec3f(b))))) / (((x * (((vec3f(c) * x) + vec3f(d)))) + vec3f(e)))), vec3f(0.0), vec3f(1.0));
}
fn glsl_main() {
var uv: vec2f = (((frag_coord_bu.xy - vec2f((0.5 * uResolution)))) / vec2f(min(uResolution.x, uResolution.y)));
var ro: vec3f;
var ta: vec3f;
var fl: f32;
if ((uCamMode == 1)) {
ro = vec3f(0.24, 0.64, 0.54);
ta = vec3f(0.11, 0.185, (-0.02));
fl = 2.50;
}
else {
ro = vec3f(0.36, 1.54, 1.48);
ta = vec3f(0.0, 0.14, 0.02);
fl = 2.18;
}
var ww: vec3f = normalize((ta - ro));
var uu: vec3f = normalize(cross(ww, vec3f(0.0, 1.0, 0.0)));
var vv: vec3f = cross(uu, ww);
var rd: vec3f = normalize((((uu * vec3f(uv.x)) + (vv * vec3f(uv.y))) + (ww * vec3f(fl))));
var t: f32 = 0.0;
var hit: bool = false;
for (var i: i32 = 0; (i < 112); i = i + 1) {
var p: vec3f = (ro + (rd * vec3f(t)));
var d: f32 = mapScene(p);
if ((d < 0.00045)) {
hit = true;
break;
}
t = t + ((d * 0.92));
if ((t > 16.0)) {
break;
}
}
var isNeutral: bool = ((uLightMode == 1));
var lightModeF: f32 = select(0.0, 1.0, isNeutral);
var col: vec3f = (evalStudioEnv(rd, uLightMode) * vec3f(0.72));
if (hit) {
var p: vec3f = (ro + (rd * vec3f(t)));
var dHero: f32 = mapHero(p);
var isBench: bool = ((p.y <= (dHero + 0.001)));
var N: vec3f = select(calcNormalHero(p), vec3f(0.0, 1.0, 0.0), isBench);
var V: vec3f = (-rd);
var L1: vec3f;
var L1Col: vec3f;
var L2: vec3f;
var L2Col: vec3f;
var shadowSoft: f32 = 14.0;
if ((uLightMode == 1)) {
L1 = normalize(vec3f(0.45, 0.82, 0.36));
L1Col = vec3f(2.45);
L2 = normalize(vec3f((-0.72), 0.54, 0.44));
L2Col = vec3f(0.75);
}
else {
if ((uLightMode == 2)) {
L1 = normalize(vec3f(0.92, 0.24, 0.30));
L1Col = vec3f(2.95, 2.82, 2.64);
L2 = normalize(vec3f((-0.65), 0.55, 0.52));
L2Col = vec3f(0.42, 0.47, 0.56);
shadowSoft = 18.0;
}
else {
if ((uLightMode == 3)) {
L1 = normalize(vec3f((-0.28), 0.44, (-0.85)));
L1Col = vec3f(3.15, 3.22, 3.35);
L2 = normalize(vec3f(0.48, 0.72, 0.50));
L2Col = vec3f(0.68, 0.70, 0.74);
shadowSoft = 16.0;
}
else {
L1 = normalize(vec3f(0.46, 0.82, 0.35));
L1Col = vec3f(2.55, 2.48, 2.36);
L2 = normalize(vec3f((-0.72), 0.52, 0.46));
L2Col = vec3f(0.68, 0.76, 0.88);
}
}
}
var sh1: f32 = calcSoftShadow(p, N, L1, 5.0, shadowSoft);
var sh2: f32 = calcSoftShadow(p, N, L2, 5.0, 8.0);
var ao: f32 = calcAO(p, N);
var albedo: vec3f = vec3f(0.30);
var rough: f32 = 0.55;
var metallic: f32 = 0.0;
var emissive: vec3f = vec3f(0.0);
if (isBench) {
var grain: f32 = ((((fbm2((p.xz * vec2f(7.5))) - 0.5)) * 0.025) + (((vnoise((p.xz * vec2f(65.0))) - 0.5)) * 0.012));
var benchBase: vec3f = select(vec3f(0.275, 0.278, 0.286), vec3f(0.28), isNeutral);
var distFade: f32 = exp(((-dot(p.xz, p.xz)) * 0.065));
albedo = clamp(((benchBase * vec3f(((0.76 + (0.24 * distFade))))) + vec3f(grain)), vec3f(0.08), vec3f(0.45));
rough = (0.68 + (0.06 * vnoise((p.xz * vec2f(18.0)))));
metallic = 0.0;
}
else {
var q: vec3f = toLocal(p);
var scrUV: vec2f = (((q.xz - SCR_MIN)) / ((SCR_MAX - SCR_MIN)));
var pageUV: vec2f = vec2f(scrUV.x, (1.0 - scrUV.y));
var scrCenter: vec2f = (vec2f(0.5) * ((SCR_MIN + SCR_MAX)));
var scrHalf: vec2f = (vec2f(0.5) * ((SCR_MAX - SCR_MIN)));
var dScr: f32 = sdRoundedBox2D((q.xz - scrCenter), scrHalf, 0.008);
var isTopFace: bool = ((q.y > (BODY_HALF.y - 0.0045)));
var dBtn1: f32 = sdRoundedBox2D((q.xz - vec2f(0.378, (-0.095))), vec2f(0.015, 0.059), 0.012);
var dBtn2: f32 = sdRoundedBox2D((q.xz - vec2f(0.378, 0.055)), vec2f(0.015, 0.059), 0.012);
var isButton: bool = (((min(dBtn1, dBtn2) < 0.002) && (q.y > (BODY_HALF.y - 0.001))));
var isRearFoot: bool = ((q.y < ((-BODY_HALF.y) - 0.002)));
if ((isTopFace && (dScr < (-0.001)))) {
var eink: EInkSample = evalEInkSurface(pageUV, uOpen, lightModeF);
albedo = eink.albedo;
var etchP: vec2f = (q.xz * vec2f(320.0));
var etchX: f32 = (vnoise((etchP + vec2f(0.5, 0.0))) - vnoise((etchP - vec2f(0.5, 0.0))));
var etchZ: f32 = (vnoise((etchP + vec2f(0.0, 0.5))) - vnoise((etchP - vec2f(0.0, 0.5))));
var fwEtch: f32 = length(fwidth(etchP));
var etchFade: f32 = (1.0 - smoothstep(0.6, 2.2, fwEtch));
var microN: vec3f = normalize(vec3f(((etchX * 0.075) * etchFade), 1.0, ((etchZ * 0.075) * etchFade)));
var cT: f32 = cos(TILT_ANGLE);
var sT: f32 = sin(TILT_ANGLE);
var worldMicroN: vec3f = vec3f(microN.x, ((microN.y * cT) - (microN.z * sT)), ((microN.y * sT) + (microN.z * cT)));
N = normalize(mix(N, worldMicroN, (0.42 + (eink.microBump * 0.25))));
rough = (0.44 + (0.08 * eink.wallMask));
metallic = 0.0;
if ((uLightMode == 3)) {
var edgeProx: f32 = smoothstep(0.45, 0.0, min(min(pageUV.x, (1.0 - pageUV.x)), min(pageUV.y, (1.0 - pageUV.y))));
var frontLight: vec3f = (vec3f(0.18, 0.165, 0.14) * vec3f(((0.72 + (0.38 * edgeProx)))));
emissive = emissive + ((albedo * frontLight));
}
emissive = emissive + ((vec3f(0.035) * vec3f(eink.refreshGlow)));
}
else {
if (isButton) {
albedo = select(vec3f(0.125, 0.128, 0.134), vec3f(0.13), isNeutral);
rough = 0.34;
metallic = 0.35;
}
else {
if (isTopFace) {
var bezelGrain: f32 = (((vnoise((q.xz * vec2f(260.0))) - 0.5)) * 0.008);
albedo = ((select(vec3f(0.075, 0.078, 0.084), vec3f(0.078), isNeutral)) + vec3f(bezelGrain));
rough = 0.48;
metallic = 0.04;
var dMark: f32 = (length((q.xz - vec2f((-0.035), 0.522))) - 0.0065);
var markMask: f32 = smoothstep(0.0012, (-0.0012), (abs(dMark) - 0.0012));
albedo = mix(albedo, vec3f(0.24), (markMask * 0.55));
var recessAO: f32 = smoothstep(0.0, 0.006, abs(dScr));
albedo = albedo * (((0.72 + (0.28 * recessAO))));
}
else {
if (isRearFoot) {
albedo = select(vec3f(0.105, 0.108, 0.115), vec3f(0.11), isNeutral);
rough = 0.42;
metallic = 0.65;
}
else {
var brush: f32 = (((vnoise(vec2f(((q.x * 90.0) + (q.z * 90.0)), (q.y * 420.0))) - 0.5)) * 0.025);
albedo = ((select(vec3f(0.57, 0.575, 0.585), vec3f(0.56), isNeutral)) + vec3f(brush));
rough = 0.30;
metallic = 0.84;
}
}
}
}
}
var direct: vec3f = ((shadePBR(N, V, L1, L1Col, albedo, rough, metallic) * vec3f(sh1)) + (shadePBR(N, V, L2, L2Col, albedo, rough, metallic) * vec3f(sh2)));
var R: vec3f = reflect((-V), N);
var envDiff: vec3f = evalStudioEnv(N, uLightMode);
var envSpec: vec3f = evalStudioEnv(mix(R, N, ((rough * rough) * 0.72)), uLightMode);
var F0: vec3f = mix(vec3f(0.04), albedo, metallic);
var Fenv: vec3f = (F0 + (((max(vec3f((1.0 - rough)), F0) - F0)) * vec3f(pow(clamp((1.0 - max(dot(N, V), 0.0)), 0.0, 1.0), 5.0))));
var kD: vec3f = (((vec3f(1.0) - Fenv)) * vec3f(((1.0 - metallic))));
var ambient: vec3f = ((((((kD * albedo) * envDiff) * vec3f(0.58)) + ((Fenv * envSpec) * vec3f(((0.48 - (0.24 * rough))))))) * vec3f(ao));
col = ((direct + ambient) + emissive);
if (isBench) {
var fog: f32 = (1.0 - exp((((-t) * t) * 0.012)));
var bgCol: vec3f = (evalStudioEnv(rd, uLightMode) * vec3f(0.72));
col = mix(col, bgCol, clamp(fog, 0.0, 0.85));
}
}
col = col * (1.05);
col = acesToneMap(col);
col = pow(max(col, vec3f(0.0)), vec3f((1.0 / 2.2)));
var vig: f32 = (1.0 - (0.14 * dot(uv, uv)));
col = col * (clamp(vig, 0.82, 1.0));
fragColor_out = vec4f(col, 1.0);
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    uResolution = u.res;
    uTime = u.time;
    uOpen = u.open;
    uLightMode = u.light_mode;
    uCamMode = u.cam_mode;
    frag_coord_bu = vec4f(frag_coord.x, u.res.y - frag_coord.y, frag_coord.z, frag_coord.w);
    fragColor_out = vec4f(0.0);
    glsl_main();
    var c = fragColor_out;
    if (u.light_mode == 1) {
        let g = dot(c.rgb, vec3f(0.2126, 0.7152, 0.0722));
        c = vec4f(g, g, g, c.a);
    }
    return c;
}
