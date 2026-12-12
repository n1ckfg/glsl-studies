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
const ENV_HALF: vec3f = vec3f(1.28, 0.46, 0.102);
const ENV_TILT: f32 = 0.15;
const PIN_Y_BOT: f32 = (-0.78);
const PIN_RAD: f32 = 0.013;
const VFD_Y_CTR: f32 = ((0.78 * 0.9887710779360422) + 0.013);
fn rot2(a_in: f32) -> mat2x2f {
    var a: f32 = a_in;
var c: f32 = cos(a);
var s: f32 = sin(a);
return mat2x2f(c, (-s), s, c);
}
fn toVfdLocal(p_in: vec3f) -> vec3f {
    var p: vec3f = p_in;
var q: vec3f = (p - vec3f(0.0, VFD_Y_CTR, 0.0));
{
var _sw0: vec2f = (rot2(ENV_TILT) * q.yz);
q = vec3f(q.x, _sw0.x, _sw0.y);
}
return q;
}
fn toVfdDir(d_in: vec3f) -> vec3f {
    var d: vec3f = d_in;
var q: vec3f = d;
{
var _sw1: vec2f = (rot2(ENV_TILT) * q.yz);
q = vec3f(q.x, _sw1.x, _sw1.y);
}
return q;
}
fn hash21(p_in: vec2f) -> f32 {
    var p: vec2f = p_in;
p = fract((p * vec2f(234.34, 435.345)));
p = p + (dot(p, (p + vec2f(34.23))));
return fract((p.x * p.y));
}
fn valueNoise(p_in: vec2f) -> f32 {
    var p: vec2f = p_in;
var i: vec2f = floor(p);
var f: vec2f = fract(p);
f = ((f * f) * ((vec2f(3.0) - (vec2f(2.0) * f))));
var a: f32 = hash21(i);
var b: f32 = hash21((i + vec2f(1.0, 0.0)));
var c: f32 = hash21((i + vec2f(0.0, 1.0)));
var d: f32 = hash21((i + vec2f(1.0, 1.0)));
return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}
fn sdRoundBox(p_in: vec3f, b_in: vec3f, r_in: f32) -> f32 {
    var p: vec3f = p_in;
    var b: vec3f = b_in;
    var r: f32 = r_in;
var q: vec3f = ((abs(p) - b) + vec3f(r));
return ((length(max(q, vec3f(0.0))) + min(max(q.x, max(q.y, q.z)), 0.0)) - r);
}
fn sdBox2D(p_in: vec2f, b_in: vec2f) -> f32 {
    var p: vec2f = p_in;
    var b: vec2f = b_in;
var d: vec2f = (abs(p) - b);
return (length(max(d, vec2f(0.0))) + min(max(d.x, d.y), 0.0));
}
fn sdCapsule(p_in: vec3f, a_in: vec3f, b_in: vec3f, r_in: f32) -> f32 {
    var p: vec3f = p_in;
    var a: vec3f = a_in;
    var b: vec3f = b_in;
    var r: f32 = r_in;
var pa: vec3f = (p - a);
var ba: vec3f = (b - a);
var h: f32 = clamp((dot(pa, ba) / dot(ba, ba)), 0.0, 1.0);
return (length((pa - (ba * vec3f(h)))) - r);
}
fn sdTaperedCapsule(p_in: vec3f, a_in: vec3f, b_in: vec3f, r1_in: f32, r2_in: f32) -> f32 {
    var p: vec3f = p_in;
    var a: vec3f = a_in;
    var b: vec3f = b_in;
    var r1: f32 = r1_in;
    var r2: f32 = r2_in;
var pa: vec3f = (p - a);
var ba: vec3f = (b - a);
var h: f32 = clamp((dot(pa, ba) / dot(ba, ba)), 0.0, 1.0);
return (length((pa - (ba * vec3f(h)))) - mix(r1, r2, h));
}
fn mapHeroMat(p_in: vec3f) -> vec2f {
    var p: vec3f = p_in;
var q: vec3f = toVfdLocal(p);
var dGlass: f32 = sdRoundBox(q, ENV_HALF, 0.022);
var dFlange: f32 = sdRoundBox(q, vec3f((ENV_HALF.x + 0.012), (ENV_HALF.y + 0.012), 0.024), 0.010);
dGlass = min(dGlass, dFlange);
var dPip: f32 = sdTaperedCapsule(q, vec3f((ENV_HALF.x - 0.02), 0.02, (-0.01)), vec3f((ENV_HALF.x + 0.14), 0.02, (-0.01)), 0.042, 0.016);
dGlass = min(dGlass, dPip);
var res: vec2f = vec2f(dGlass, 1.0);
var dFrit: f32 = sdRoundBox((q - vec3f(0.0, ((-ENV_HALF.y) - 0.018), 0.0)), vec3f(1.16, 0.026, 0.036), 0.008);
if ((dFrit < res.x)) {
res = vec2f(dFrit, 3.0);
}
let pinPitch: f32 = 0.138;
var pinIdx: f32 = clamp(round((q.x / pinPitch)), (-8.0), 8.0);
var qp: vec3f = q;
qp.x = qp.x - ((pinIdx * pinPitch));
var dPinShoulder: f32 = sdRoundBox((qp - vec3f(0.0, ((-ENV_HALF.y) - 0.048), 0.0)), vec3f(0.024, 0.036, 0.015), 0.005);
var pinMidY: f32 = (0.5 * ((((-ENV_HALF.y) - 0.06) + PIN_Y_BOT)));
var pinHalfH: f32 = (0.5 * (((((-ENV_HALF.y) - 0.06)) - PIN_Y_BOT)));
var dPinBody: f32 = sdRoundBox((qp - vec3f(0.0, pinMidY, 0.0)), vec3f(0.015, pinHalfH, 0.011), 0.004);
var dPinTip: f32 = sdCapsule(qp, vec3f(0.0, (PIN_Y_BOT + 0.02), 0.0), vec3f(0.0, PIN_Y_BOT, 0.0), PIN_RAD);
var dPins: f32 = min(min(dPinShoulder, dPinBody), dPinTip);
if ((abs(pinIdx) > 7.5)) {
var dStab: f32 = sdCapsule(qp, vec3f(0.0, ((-ENV_HALF.y) - 0.05), (-0.02)), vec3f(0.0, (PIN_Y_BOT + 0.025), (-0.14)), 0.012);
dPins = min(dPins, dStab);
}
if ((dPins < res.x)) {
res = vec2f(dPins, 2.0);
}
return res;
}
fn mapHero(p_in: vec3f) -> f32 {
    var p: vec3f = p_in;
return mapHeroMat(p).x;
}
fn mapScene(p_in: vec3f) -> f32 {
    var p: vec3f = p_in;
return min(p.y, mapHero(p));
}
fn calcNormalHero(p_in: vec3f) -> vec3f {
    var p: vec3f = p_in;
let h: f32 = 0.0008;
let k: vec2f = vec2f(1.0, (-1.0));
return normalize(((((k.xyy * vec3f(mapHero((p + (k.xyy * vec3f(h)))))) + (k.yyx * vec3f(mapHero((p + (k.yyx * vec3f(h))))))) + (k.yxy * vec3f(mapHero((p + (k.yxy * vec3f(h))))))) + (k.xxx * vec3f(mapHero((p + (k.xxx * vec3f(h))))))));
}
fn calcSoftShadow(ro_in: vec3f, rd_in: vec3f, tMax_in: f32, k_in: f32) -> f32 {
    var ro: vec3f = ro_in;
    var rd: vec3f = rd_in;
    var tMax: f32 = tMax_in;
    var k: f32 = k_in;
var res: f32 = 1.0;
var t: f32 = 0.025;
for (var i: i32 = 0; (i < 52); i = i + 1) {
var h: f32 = mapHero((ro + (rd * vec3f(t))));
res = min(res, ((k * h) / t));
t = t + (max(h, 0.015));
if (((res < 0.004) || (t > tMax))) {
break;
}
}
return clamp(res, 0.0, 1.0);
}
fn calcAO(p_in: vec3f, n_in: vec3f) -> f32 {
    var p: vec3f = p_in;
    var n: vec3f = n_in;
var occ: f32 = 0.0;
var sca: f32 = 1.0;
for (var i: i32 = 1; (i <= 5); i = i + 1) {
var h: f32 = (0.02 + (0.045 * f32(i)));
var d: f32 = mapScene((p + (vec3f(h) * n)));
occ = occ + ((((h - d)) * sca));
sca = sca * (0.68);
}
return clamp((1.0 - (2.4 * occ)), 0.15, 1.0);
}
fn studioEnv(rd_in: vec3f) -> vec3f {
    var rd: vec3f = rd_in;
var dir: vec3f = normalize(rd);
var up: f32 = clamp(((dir.y * 0.5) + 0.5), 0.0, 1.0);
var col: vec3f = mix(vec3f(0.032, 0.035, 0.040), vec3f(0.095, 0.102, 0.115), smoothstep(0.35, 0.95, up));
var sbKeyDir: vec3f = normalize(vec3f((-0.35), 0.78, 0.52));
var keyDot: f32 = dot(dir, sbKeyDir);
var keyUV: vec2f = vec2f(dot(dir, normalize(vec3f(0.83, 0.0, 0.56))), dot(dir, normalize(vec3f((-0.28), 0.62, (-0.73)))));
var keyBox: f32 = ((smoothstep(0.46, 0.36, abs(keyUV.x)) * smoothstep(0.26, 0.18, abs(keyUV.y))) * step(0.0, keyDot));
var sbRimDir: vec3f = normalize(vec3f(0.68, 0.52, (-0.52)));
var rimDot: f32 = dot(dir, sbRimDir);
var rimUV: vec2f = vec2f(dot(dir, normalize(vec3f(0.61, 0.0, 0.79))), dot(dir, normalize(vec3f((-0.38), 0.85, 0.35))));
var rimBox: f32 = ((smoothstep(0.18, 0.11, abs(rimUV.x)) * smoothstep(0.50, 0.38, abs(rimUV.y))) * step(0.0, rimDot));
var sbFillDir: vec3f = normalize(vec3f((-0.62), 0.30, 0.72));
var fillDot: f32 = dot(dir, sbFillDir);
var fillSoft: f32 = smoothstep(0.76, 0.94, fillDot);
var negFlagL: f32 = smoothstep(0.70, 0.88, dot(dir, normalize(vec3f((-0.88), (-0.05), 0.47))));
var negFlagR: f32 = smoothstep(0.72, 0.90, dot(dir, normalize(vec3f(0.88, 0.08, 0.46))));
if ((uLightMode == 0)) {
col = col + (((vec3f(1.18, 1.14, 1.08) * vec3f(keyBox)) * vec3f(0.95)));
col = col + (((vec3f(0.78, 0.88, 1.05) * vec3f(rimBox)) * vec3f(0.85)));
col = col + ((vec3f(0.32, 0.35, 0.40) * vec3f(fillSoft)));
col = col * ((1.0 - (0.62 * max(negFlagL, negFlagR))));
}
else {
if ((uLightMode == 1)) {
col = vec3f(mix(0.07, 0.18, smoothstep(0.35, 0.95, up)));
col = col + (((vec3f(1.10) * vec3f(keyBox)) * vec3f(0.95)));
col = col + (((vec3f(0.90) * vec3f(rimBox)) * vec3f(0.80)));
col = col + ((vec3f(0.45) * vec3f(fillSoft)));
col = col * ((1.0 - (0.50 * max(negFlagL, negFlagR))));
}
else {
if ((uLightMode == 2)) {
var grazeStrip: f32 = smoothstep(0.82, 0.97, dot(dir, normalize(vec3f(0.92, 0.25, 0.30))));
col = col * (0.65);
col = col + ((vec3f(1.55, 1.46, 1.32) * vec3f(grazeStrip)));
col = col + (((vec3f(0.28, 0.31, 0.36) * vec3f(keyBox)) * vec3f(0.5)));
col = col * ((1.0 - (0.65 * negFlagL)));
}
else {
var backBox: f32 = smoothstep(0.65, 0.92, dot(dir, normalize(vec3f((-0.15), 0.40, (-0.90)))));
col = col * (0.72);
col = col + ((vec3f(1.65, 1.72, 1.85) * vec3f(backBox)));
col = col + (((vec3f(0.35, 0.38, 0.42) * vec3f(fillSoft)) * vec3f(0.6)));
col = col * ((1.0 - (0.55 * max(negFlagL, negFlagR))));
}
}
}
return col;
}
fn sdHexSeg(p_in: vec2f, halfLen_in: f32, halfThick_in: f32) -> f32 {
    var p: vec2f = p_in;
    var halfLen: f32 = halfLen_in;
    var halfThick: f32 = halfThick_in;
p = abs(p);
var dRect: f32 = max((p.y - halfThick), (p.x - halfLen));
var dMiter: f32 = (((((p.x - ((halfLen - halfThick))) + p.y)) * 0.70710678) - (halfThick * 0.70710678));
return max(dRect, dMiter);
}
fn digitMask(d_in: i32) -> i32 {
    var d: i32 = d_in;
if ((d == 0)) {
return 0x3F;
}
if ((d == 1)) {
return 0x06;
}
if ((d == 2)) {
return 0x5B;
}
if ((d == 3)) {
return 0x4F;
}
if ((d == 4)) {
return 0x66;
}
if ((d == 5)) {
return 0x6D;
}
if ((d == 6)) {
return 0x7D;
}
if ((d == 7)) {
return 0x07;
}
if ((d == 8)) {
return 0x7F;
}
return 0x6F;
}
fn evalDigit(uv_in: vec2f, maskA_in: i32, maskB_in: i32, blendT_in: f32, fw_in: f32) -> vec2f {
    var uv: vec2f = uv_in;
    var maskA: i32 = maskA_in;
    var maskB: i32 = maskB_in;
    var blendT: f32 = blendT_in;
    var fw: f32 = fw_in;
uv.x = uv.x - ((uv.y * 0.115));
let W: f32 = 0.088;
let H: f32 = 0.165;
let T: f32 = 0.019;
let Lh: f32 = (W - 0.011);
let Lv: f32 = ((H * 0.5) - 0.012);
var dMin: f32 = 1e5;
var litCov: f32 = 0.0;
var allCov: f32 = 0.0;
var segD: array<f32, 7>;
segD[0] = sdHexSeg((uv - vec2f(0.0, H)), Lh, T);
segD[1] = sdHexSeg(((uv - vec2f(W, (H * 0.5)))).yx, Lv, T);
segD[2] = sdHexSeg(((uv - vec2f(W, ((-H) * 0.5)))).yx, Lv, T);
segD[3] = sdHexSeg((uv - vec2f(0.0, (-H))), Lh, T);
segD[4] = sdHexSeg(((uv - vec2f((-W), ((-H) * 0.5)))).yx, Lv, T);
segD[5] = sdHexSeg(((uv - vec2f((-W), (H * 0.5)))).yx, Lv, T);
segD[6] = sdHexSeg(uv, Lh, T);
for (var i: i32 = 0; (i < 7); i = i + 1) {
var d: f32 = segD[i];
dMin = min(dMin, d);
var cov: f32 = (1.0 - smoothstep((-fw), fw, d));
allCov = max(allCov, cov);
var onA: f32 = f32((((maskA >> u32(i))) & 1));
var onB: f32 = f32((((maskB >> u32(i))) & 1));
var on: f32 = mix(onA, onB, blendT);
litCov = max(litCov, (cov * on));
}
return vec2f(allCov, litCov);
}
fn evalHexGrid(p_in: vec2f, scale_in: f32, wireHalfW_in: f32) -> f32 {
    var p: vec2f = p_in;
    var scale: f32 = scale_in;
    var wireHalfW: f32 = wireHalfW_in;
var uv: vec2f = (p * vec2f(scale));
let s: vec2f = vec2f(1.0, 1.7320508);
var a: vec2f = (((uv) - (s) * floor((uv) / (s))) - (vec2f(0.5) * s));
var b: vec2f = ((((uv - (vec2f(0.5) * s))) - (s) * floor(((uv - (vec2f(0.5) * s))) / (s))) - (vec2f(0.5) * s));
var gv: vec2f = select(b, a, ((dot(a, a) < dot(b, b))));
var q: vec2f = abs(gv);
var hexDist: f32 = max(dot(q, normalize(vec2f(1.0, 1.7320508))), q.x);
var dEdge: f32 = (0.5 - hexDist);
var fw: f32 = clamp(fwidth(dEdge), 0.002, 0.22);
var wire: f32 = (1.0 - smoothstep((wireHalfW - fw), (wireHalfW + fw), dEdge));
var subFade: f32 = clamp((wireHalfW / max(fw, wireHalfW)), 0.35, 1.0);
return (wire * subFade);
}
fn shadeVfdInterior(qHit_in: vec3f, rdLocal_in: vec3f, nLocal_in: vec3f, keyDirLocal_in: vec3f, emitInfo: ptr<function, vec2f>) -> vec3f {
    var qHit: vec3f = qHit_in;
    var rdLocal: vec3f = rdLocal_in;
    var nLocal: vec3f = nLocal_in;
    var keyDirLocal: vec3f = keyDirLocal_in;
var rdIn: vec3f = glsl_refract3(rdLocal, nLocal, (1.0 / 1.52));
if ((length(rdIn) < 0.01)) {
rdIn = rdLocal;
}
rdIn = normalize(rdIn);
var zGlass: f32 = qHit.z;
var invZ: f32 = (1.0 / min(rdIn.z, (-0.08)));
var pWire: vec2f = (qHit.xy + (rdIn.xy * vec2f(((((0.056 - zGlass)) * invZ)))));
var pGrid: vec2f = (qHit.xy + (rdIn.xy * vec2f(((((0.024 - zGlass)) * invZ)))));
var pAnode: vec2f = (qHit.xy + (rdIn.xy * vec2f((((((-0.024) - zGlass)) * invZ)))));
var fwAnode: f32 = clamp((length(fwidth(pAnode)) * 0.72), 0.0007, 0.014);
var subBase: vec3f = vec3f(0.036, 0.042, 0.048);
var traceX: f32 = (abs((fract((((pAnode.x + 0.069)) / 0.138)) - 0.5)) * 0.138);
var fwTrace: f32 = clamp(fwidth(pAnode.x), 0.0006, 0.012);
var traceLine: f32 = ((((1.0 - smoothstep((0.006 - fwTrace), (0.006 + fwTrace), traceX))) * smoothstep(0.22, (-0.22), pAnode.y)) * step(abs(pAnode.x), 1.12));
var cerGrain: f32 = (valueNoise((pAnode * vec2f(140.0))) * 0.012);
var col: vec3f = ((subBase + vec3f(cerGrain)) + (vec3f(0.035, 0.040, 0.046) * vec3f(traceLine)));
var bezelIn: f32 = sdBox2D(pAnode, vec2f(1.14, 0.35));
var windowMask: f32 = (1.0 - smoothstep((-0.008), 0.008, bezelIn));
var blendT: f32 = smoothstep(0.32, 0.68, uOpen);
var allSegCov: f32 = 0.0;
var litCyanCov: f32 = 0.0;
var litAmberCov: f32 = 0.0;
var unlitAmberCov: f32 = 0.0;
var d0: vec2f = evalDigit((pAnode - vec2f((-0.88), (-0.01))), digitMask(1), digitMask(0), blendT, fwAnode);
var d1: vec2f = evalDigit((pAnode - vec2f((-0.56), (-0.01))), digitMask(2), digitMask(9), blendT, fwAnode);
var d2: vec2f = evalDigit((pAnode - vec2f((-0.14), (-0.01))), digitMask(4), digitMask(3), blendT, fwAnode);
var d3: vec2f = evalDigit((pAnode - vec2f(0.18, (-0.01))), digitMask(8), digitMask(5), blendT, fwAnode);
allSegCov = max(max(d0.x, d1.x), max(d2.x, d3.x));
litCyanCov = max(max(d0.y, d1.y), max(d2.y, d3.y));
var colUV: vec2f = (pAnode - vec2f((-0.35), (-0.01)));
colUV.x = colUV.x - ((colUV.y * 0.115));
var dColonTop: f32 = sdBox2D((colUV - vec2f(0.0, 0.072)), vec2f(0.019, 0.021));
var dColonBot: f32 = sdBox2D((colUV - vec2f(0.0, (-0.072))), vec2f(0.019, 0.021));
var colonCov: f32 = (1.0 - smoothstep((-fwAnode), fwAnode, min(dColonTop, dColonBot)));
var colonPulse: f32 = (0.82 + (0.18 * sin((uTime * 3.14159))));
allSegCov = max(allSegCov, colonCov);
litCyanCov = max(litCyanCov, (colonCov * colonPulse));
var annX0: f32 = sdBox2D((pAnode - vec2f((-0.88), 0.255)), vec2f(0.075, 0.014));
var annX1: f32 = sdBox2D((pAnode - vec2f((-0.56), 0.255)), vec2f(0.055, 0.014));
var annX2: f32 = sdBox2D((pAnode - vec2f((-0.14), 0.255)), vec2f(0.065, 0.014));
var annCov0: f32 = (1.0 - smoothstep((-fwAnode), fwAnode, annX0));
var annCov1: f32 = (1.0 - smoothstep((-fwAnode), fwAnode, annX1));
var annCov2: f32 = (1.0 - smoothstep((-fwAnode), fwAnode, annX2));
allSegCov = max(allSegCov, max(annCov0, max(annCov1, annCov2)));
litCyanCov = max(litCyanCov, ((annCov0 * ((1.0 - (0.55 * blendT)))) + (annCov1 * ((0.25 + (0.75 * blendT))))));
var mUV: vec2f = (pAnode - vec2f(0.74, (-0.01)));
var barPitchY: f32 = 0.044;
var barIdx: f32 = floor((((mUV.y + 0.198)) / barPitchY));
if (((barIdx >= 0.0) && (barIdx <= 8.0))) {
var barCenterY: f32 = ((-0.198) + (((barIdx + 0.5)) * barPitchY));
var dBarL: f32 = sdBox2D(vec2f((mUV.x + 0.135), (mUV.y - barCenterY)), vec2f(0.095, 0.0135));
var dBarR: f32 = sdBox2D(vec2f((mUV.x - 0.135), (mUV.y - barCenterY)), vec2f(0.095, 0.0135));
var covL: f32 = (1.0 - smoothstep((-fwAnode), fwAnode, dBarL));
var covR: f32 = (1.0 - smoothstep((-fwAnode), fwAnode, dBarR));
var barCov: f32 = max(covL, covR);
var flutterL: f32 = ((0.28 * sin(((uTime * 4.2) + 0.5))) + (0.14 * sin((uTime * 9.7))));
var flutterR: f32 = ((0.28 * sin(((uTime * 3.8) + 1.9))) + (0.14 * sin((uTime * 8.3))));
var levelL: f32 = (mix(6.15, 8.65, uOpen) + flutterL);
var levelR: f32 = (mix(4.35, 7.55, uOpen) + flutterR);
var onL: f32 = smoothstep((barIdx - 0.25), (barIdx + 0.15), levelL);
var onR: f32 = smoothstep((barIdx - 0.25), (barIdx + 0.15), levelR);
var barLit: f32 = max((covL * onL), (covR * onR));
var isPeakZone: bool = ((barIdx >= 5.5));
if (isPeakZone) {
unlitAmberCov = max(unlitAmberCov, barCov);
litAmberCov = max(litAmberCov, barLit);
}
else {
allSegCov = max(allSegCov, barCov);
litCyanCov = max(litCyanCov, barLit);
}
}
var tickY: f32 = (abs((fract((((mUV.y + 0.198)) / barPitchY)) - 0.5)) * barPitchY);
var dTick: f32 = max((abs(mUV.x) - 0.012), (tickY - 0.003));
var tickMask: f32 = (step(abs(mUV.y), 0.195) * ((1.0 - smoothstep((-fwAnode), fwAnode, dTick))));
allSegCov = max(allSegCov, (tickMask * 0.75));
litCyanCov = max(litCyanCov, (tickMask * 0.55));
var phosGrain: f32 = (0.90 + (0.18 * valueNoise((pAnode * vec2f(260.0)))));
var nDotL: f32 = clamp(dot(vec3f(0.0, 0.0, 1.0), keyDirLocal), 0.15, 1.0);
var lightBoost: f32 = select(0.85, 1.55, ((uLightMode == 1)));
var unlitCyanMat: vec3f = (((vec3f(0.19, 0.22, 0.21) * vec3f(phosGrain)) * vec3f(nDotL)) * vec3f(lightBoost));
var unlitAmberMat: vec3f = (((vec3f(0.22, 0.17, 0.16) * vec3f(phosGrain)) * vec3f(nDotL)) * vec3f(lightBoost));
col = mix(col, unlitCyanMat, (allSegCov * windowMask));
col = mix(col, unlitAmberMat, (unlitAmberCov * windowMask));
var emitScale: f32 = select((select(1.0, 1.15, ((uLightMode == 3)))), 0.14, ((uLightMode == 1)));
var cyanGlow: vec3f = (((vec3f(0.14, 0.98, 0.86) * vec3f(2.15)) * vec3f(phosGrain)) * vec3f(emitScale));
var amberGlow: vec3f = (((vec3f(1.00, 0.26, 0.06) * vec3f(2.35)) * vec3f(phosGrain)) * vec3f(emitScale));
col = col + (((cyanGlow * vec3f(litCyanCov)) * vec3f(windowMask)));
col = col + (((amberGlow * vec3f(litAmberCov)) * vec3f(windowMask)));
var digBloom: f32 = exp(((-12.0) * length(max((abs((pAnode - vec2f((-0.35), (-0.01)))) - vec2f(0.62, 0.16)), vec2f(0.0)))));
var metBloom: f32 = exp(((-18.0) * length(max((abs((pAnode - vec2f(0.74, 0.06))) - vec2f(0.22, 0.14)), vec2f(0.0)))));
col = col + (((((vec3f(0.04, 0.24, 0.21) * vec3f(digBloom)) * vec3f(0.24)) * vec3f(emitScale)) * vec3f(windowMask)));
col = col + (((((vec3f(0.28, 0.08, 0.02) * vec3f(metBloom)) * vec3f(((0.14 + (0.18 * uOpen))))) * vec3f(emitScale)) * vec3f(windowMask)));
var hexCov: f32 = evalHexGrid(pGrid, 28.0, 0.068);
var fwGrid: f32 = clamp(fwidth(pGrid.x), 0.0006, 0.012);
var frameBar: f32 = (1.0 - smoothstep((0.005 - fwGrid), (0.005 + fwGrid), abs((pGrid.x - 0.39))));
var gridMask: f32 = (max(hexCov, (frameBar * 0.85)) * windowMask);
var Hgrid: vec3f = normalize((keyDirLocal - rdIn));
var gridSpec: f32 = pow(max(dot(vec3f(0.0, 0.0, 1.0), Hgrid), 0.0), 28.0);
var gridCol: vec3f = ((vec3f(0.16, 0.17, 0.18) * vec3f(((0.45 + (0.75 * nDotL))))) + (vec3f(0.42, 0.44, 0.48) * vec3f(gridSpec)));
gridCol = gridCol + ((((vec3f(0.07, 0.36, 0.32) * vec3f(digBloom)) * vec3f(0.45)) * vec3f(emitScale)));
gridCol = gridCol + ((((vec3f(0.32, 0.10, 0.03) * vec3f(metBloom)) * vec3f(((0.25 + (0.25 * uOpen))))) * vec3f(emitScale)));
col = mix(col, gridCol, (gridMask * 0.74));
var wireDist: f32 = min(abs((pWire.y - 0.155)), min(abs(pWire.y), abs((pWire.y + 0.155))));
var fwWire: f32 = clamp(fwidth(pWire.y), 0.0004, 0.008);
var wireCov: f32 = (((1.0 - smoothstep((0.0022 - fwWire), (0.0022 + fwWire), wireDist))) * windowMask);
var endGlow: f32 = ((smoothstep(0.75, 1.12, abs(pWire.x)) * 0.22) * emitScale);
var wireCol: vec3f = ((vec3f(0.14, 0.13, 0.13) + (vec3f(0.32, 0.30, 0.28) * vec3f(gridSpec))) + (vec3f(0.55, 0.16, 0.05) * vec3f(endGlow)));
col = mix(col, wireCol, (wireCov * 0.82));
var fritMask: f32 = smoothstep((-0.006), 0.012, bezelIn);
var fritCol: vec3f = (vec3f(0.028, 0.030, 0.033) * vec3f(((0.6 + (0.6 * nDotL)))));
var getterD: f32 = length((((qHit.xy - vec2f((-1.12), 0.33))) * vec2f(0.85, 1.15)));
var getterSpot: f32 = smoothstep(0.16, 0.06, getterD);
var getterCol: vec3f = (vec3f(0.32, 0.35, 0.38) * vec3f(((0.5 + (0.8 * gridSpec)))));
fritCol = mix(fritCol, getterCol, (getterSpot * 0.72));
col = mix(col, fritCol, fritMask);
var smokeTint: vec3f = select(vec3f(0.66, 0.74, 0.72), vec3f(0.76), ((uLightMode == 1)));
col = col * (smokeTint);
*emitInfo = vec2f(litCyanCov, litAmberCov);
return col;
}
fn acesToneMap(x_in: vec3f) -> vec3f {
    var x: vec3f = x_in;
x = max(x, vec3f(0.0));
let a: f32 = 2.51;
let b: f32 = 0.03;
let c: f32 = 2.43;
let d: f32 = 0.59;
let e: f32 = 0.14;
var mapped: vec3f = clamp((((x * (((vec3f(a) * x) + vec3f(b))))) / (((x * (((vec3f(c) * x) + vec3f(d)))) + vec3f(e)))), vec3f(0.0), vec3f(1.0));
return (vec3f(0.0045) + (mapped * vec3f(0.945)));
}
fn glsl_main() {
var uv: vec2f = (((frag_coord_bu.xy - vec2f((0.5 * uResolution)))) / vec2f(uResolution.y));
var ro: vec3f;
var ta: vec3f;
var fl: f32;
if ((uCamMode == 1)) {
ro = vec3f(0.28, 0.78, 1.32);
ta = vec3f(0.26, 0.67, 0.02);
fl = 2.75;
}
else {
ro = vec3f((-1.05), 1.48, 5.65);
ta = vec3f(0.06, 0.58, 0.00);
fl = 1.75;
}
var cw: vec3f = normalize((ta - ro));
var cu: vec3f = normalize(cross(cw, vec3f(0.0, 1.0, 0.0)));
var cv: vec3f = cross(cu, cw);
var rd: vec3f = normalize((((vec3f(uv.x) * cu) + (vec3f(uv.y) * cv)) + (vec3f(fl) * cw)));
var keyDir: vec3f;
var keyCol: vec3f;
var fillDir: vec3f;
var fillCol: vec3f;
if ((uLightMode == 1)) {
keyDir = normalize(vec3f((-0.42), 0.78, 0.46));
keyCol = vec3f(1.25);
fillDir = normalize(vec3f(0.65, 0.48, 0.58));
fillCol = vec3f(0.45);
}
else {
if ((uLightMode == 2)) {
keyDir = normalize(vec3f(0.92, 0.24, 0.30));
keyCol = vec3f(1.55, 1.44, 1.28);
fillDir = normalize(vec3f((-0.55), 0.55, 0.62));
fillCol = vec3f(0.24, 0.27, 0.32);
}
else {
if ((uLightMode == 3)) {
keyDir = normalize(vec3f((-0.18), 0.42, (-0.89)));
keyCol = vec3f(1.65, 1.72, 1.88);
fillDir = normalize(vec3f(0.35, 0.55, 0.75));
fillCol = vec3f(0.30, 0.33, 0.38);
}
else {
keyDir = normalize(vec3f((-0.42), 0.76, 0.49));
keyCol = vec3f(1.25, 1.20, 1.14);
fillDir = normalize(vec3f(0.68, 0.46, (-0.56)));
fillCol = vec3f(0.46, 0.52, 0.64);
}
}
}
var t: f32 = 0.0;
var tMax: f32 = 24.0;
var hit: bool = false;
for (var i: i32 = 0; (i < 96); i = i + 1) {
var p: vec3f = (ro + (rd * vec3f(t)));
var d: f32 = mapScene(p);
if ((d < 0.0006)) {
hit = true;
break;
}
t = t + (d);
if ((t > tMax)) {
break;
}
}
var col: vec3f = studioEnv(rd);
if (hit) {
var p: vec3f = (ro + (rd * vec3f(t)));
var dHero: f32 = mapHero(p);
var isBench: bool = ((p.y <= (dHero + 0.001)));
if (isBench) {
var N: vec3f = vec3f(0.0, 1.0, 0.0);
var grain: f32 = ((valueNoise((p.xz * vec2f(42.0))) * 0.015) + (valueNoise((p.xz * vec2f(140.0))) * 0.008));
var albedo: vec3f = select((vec3f(0.048, 0.052, 0.058) + vec3f(grain)), vec3f((0.11 + grain)), ((uLightMode == 1)));
var sh: f32 = calcSoftShadow((p + (N * vec3f(0.014))), keyDir, 6.0, 11.0);
var ao: f32 = calcAO(p, N);
var ndl: f32 = max(dot(N, keyDir), 0.0);
var ndf: f32 = max(dot(N, fillDir), 0.0);
var H: vec3f = normalize((keyDir - rd));
var spec: f32 = ((pow(max(dot(N, H), 0.0), 34.0) * 0.22) * sh);
var fres: f32 = pow((1.0 - max(dot(N, (-rd)), 0.0)), 5.0);
col = (albedo * ((((((keyCol * vec3f(ndl)) * vec3f(sh)) * vec3f(0.85)) + ((fillCol * vec3f(ndf)) * vec3f(0.35))) + (vec3f(0.12) * vec3f(ao)))));
col = col + ((keyCol * vec3f(spec)));
col = col + (((studioEnv(reflect(rd, N)) * vec3f(mix(0.03, 0.24, fres))) * vec3f(ao)));
if ((uLightMode != 1)) {
var toCyan: vec3f = (vec3f((-0.30), 0.72, 0.22) - p);
var distC: f32 = length(toCyan);
var frontC: f32 = smoothstep((-0.15), 0.35, p.z);
var bounceC: f32 = (frontC / ((1.0 + ((1.8 * distC) * distC))));
var toAmber: vec3f = (vec3f(0.76, 0.78, 0.22) - p);
var distA: f32 = length(toAmber);
var bounceA: f32 = (frontC / ((1.0 + ((2.4 * distA) * distA))));
var benchGlowScale: f32 = select(0.42, 0.55, ((uLightMode == 3)));
col = col + ((((vec3f(0.06, 0.48, 0.42) * vec3f(bounceC)) * vec3f(benchGlowScale)) * vec3f(((0.45 + (0.55 * fres))))));
col = col + (((((vec3f(0.42, 0.11, 0.03) * vec3f(bounceA)) * vec3f(((0.18 + (0.24 * uOpen))))) * vec3f(benchGlowScale)) * vec3f(((0.45 + (0.55 * fres))))));
}
var fogT: f32 = max((t - 6.2), 0.0);
var fog: f32 = (1.0 - exp((((-0.016) * fogT) * fogT)));
col = mix(col, studioEnv(rd), clamp(fog, 0.0, 0.85));
}
else {
var hm: vec2f = mapHeroMat(p);
var matId: i32 = i32((hm.y + 0.5));
var N: vec3f = calcNormalHero(p);
var V: vec3f = (-rd);
var ndv: f32 = max(dot(N, V), 0.0);
var sh: f32 = calcSoftShadow((p + (N * vec3f(0.014))), keyDir, 5.0, 12.0);
var ao: f32 = calcAO(p, N);
var q: vec3f = toVfdLocal(p);
var nLocal: vec3f = normalize(toVfdDir(N));
var rdLocal: vec3f = normalize(toVfdDir(rd));
var keyLocal: vec3f = normalize(toVfdDir(keyDir));
if ((matId == 1)) {
var fres: f32 = (0.045 + (0.955 * pow((1.0 - ndv), 5.0)));
var R: vec3f = reflect(rd, N);
var envRefl: vec3f = studioEnv(R);
var Hk: vec3f = normalize((keyDir + V));
var specK: f32 = (pow(max(dot(N, Hk), 0.0), 180.0) * sh);
var Hf: vec3f = normalize((fillDir + V));
var specF: f32 = pow(max(dot(N, Hf), 0.0), 96.0);
var isFrontFace: bool = (((nLocal.z > 0.55) && (q.x < (ENV_HALF.x - 0.01))));
var interiorCol: vec3f;
var emitInfo: vec2f = vec2f(0.0);
if (isFrontFace) {
interiorCol = shadeVfdInterior(q, rdLocal, nLocal, keyLocal, &emitInfo);
}
else {
var edgeRim: f32 = pow((1.0 - ndv), 2.5);
interiorCol = select((vec3f(0.032, 0.056, 0.052) + (vec3f(0.05, 0.14, 0.12) * vec3f(edgeRim))), vec3f((0.14 + (0.18 * edgeRim))), ((uLightMode == 1)));
if ((uLightMode != 1)) {
var pipingCyan: f32 = (smoothstep(0.65, (-0.4), q.x) * 0.16);
var pipingAmber: f32 = (smoothstep(0.35, 1.15, q.x) * ((0.08 + (0.12 * uOpen))));
interiorCol = interiorCol + (((vec3f(0.08, 0.45, 0.40) * vec3f(pipingCyan)) * vec3f(((0.4 + (0.6 * edgeRim))))));
interiorCol = interiorCol + (((vec3f(0.45, 0.12, 0.03) * vec3f(pipingAmber)) * vec3f(((0.4 + (0.6 * edgeRim))))));
}
if ((q.x > ENV_HALF.x)) {
interiorCol = interiorCol + ((vec3f(0.08, 0.10, 0.11) * vec3f(((0.5 + (0.5 * sh))))));
}
}
var reflWeight: f32 = select(mix(0.28, 0.94, fres), mix(0.16, 0.88, fres), isFrontFace);
col = mix(interiorCol, envRefl, reflWeight);
col = col + ((((keyCol * vec3f(specK)) * vec3f(0.95)) + ((fillCol * vec3f(specF)) * vec3f(0.40))));
if ((uLightMode == 3)) {
col = col + (((vec3f(0.38, 0.45, 0.52) * vec3f(pow((1.0 - ndv), 3.0))) * vec3f(0.75)));
}
}
else {
if ((matId == 2)) {
var baseMetal: vec3f = select(vec3f(0.74, 0.75, 0.77), vec3f(0.68), ((uLightMode == 1)));
var brush: f32 = (0.92 + (0.12 * valueNoise(vec2f((q.x * 220.0), (q.y * 24.0)))));
baseMetal = baseMetal * (brush);
var R: vec3f = reflect(rd, N);
var envRefl: vec3f = studioEnv(R);
var fres: f32 = (0.72 + (0.28 * pow((1.0 - ndv), 4.0)));
var ndl: f32 = max(dot(N, keyDir), 0.0);
var Hk: vec3f = normalize((keyDir + V));
var specK: f32 = (pow(max(dot(N, Hk), 0.0), 48.0) * sh);
var Hf: vec3f = normalize((fillDir + V));
var specF: f32 = pow(max(dot(N, Hf), 0.0), 32.0);
col = ((baseMetal * ((((envRefl * vec3f(fres)) * vec3f(0.92)) + (((keyCol * vec3f(ndl)) * vec3f(sh)) * vec3f(0.28))))) * vec3f(ao));
col = col + ((baseMetal * ((((keyCol * vec3f(specK)) * vec3f(0.85)) + ((fillCol * vec3f(specF)) * vec3f(0.35))))));
if ((uLightMode != 1)) {
var nearGlass: f32 = smoothstep((-0.74), (-0.48), q.y);
var isRight: f32 = smoothstep(0.25, 0.85, q.x);
var pinGlow: vec3f = mix(vec3f(0.05, 0.32, 0.28), (vec3f(0.30, 0.09, 0.02) * vec3f(((0.4 + (0.6 * uOpen))))), isRight);
col = col + (((pinGlow * vec3f(nearGlass)) * vec3f(0.35)));
}
}
else {
var fritAlbedo: vec3f = select(vec3f(0.09, 0.095, 0.105), vec3f(0.22), ((uLightMode == 1)));
var ndl: f32 = max(dot(N, keyDir), 0.0);
var ndf: f32 = max(dot(N, fillDir), 0.0);
var Hk: vec3f = normalize((keyDir + V));
var specK: f32 = (pow(max(dot(N, Hk), 0.0), 22.0) * sh);
col = (fritAlbedo * ((((((keyCol * vec3f(ndl)) * vec3f(sh)) * vec3f(0.9)) + ((fillCol * vec3f(ndf)) * vec3f(0.4))) + (vec3f(0.18) * vec3f(ao)))));
col = col + (((keyCol * vec3f(specK)) * vec3f(0.18)));
}
}
}
}
if ((uLightMode == 1)) {
var g: f32 = dot(col, vec3f(0.299, 0.587, 0.114));
col = vec3f(g);
}
col = acesToneMap(col);
col = pow(col, vec3f((1.0 / 2.2)));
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
