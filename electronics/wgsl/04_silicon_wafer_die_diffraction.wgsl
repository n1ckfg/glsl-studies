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
const TAU: f32 = 6.28318530718;
const WAFER_R: f32 = 1.50;
const WAFER_H: f32 = 0.044;
const WAFER_BEVEL: f32 = 0.011;
const EDGE_EXCL_R: f32 = 1.415;
fn rot2(a_in: f32) -> mat2x2f {
    var a: f32 = a_in;
var c: f32 = cos(a);
var s: f32 = sin(a);
return mat2x2f(c, (-s), s, c);
}
fn hash21(p_in: vec2f) -> f32 {
    var p: vec2f = p_in;
p = fract((p * vec2f(123.34, 456.21)));
p = p + (dot(p, (p + vec2f(45.32))));
return fract((p.x * p.y));
}
fn vnoise(p_in: vec2f) -> f32 {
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
fn fbm(p_in: vec2f) -> f32 {
    var p: vec2f = p_in;
var v: f32 = 0.0;
var a: f32 = 0.5;
for (var i: i32 = 0; (i < 4); i = i + 1) {
v = v + ((a * vnoise(p)));
p = ((p * vec2f(2.03)) + vec2f(17.1, 31.7));
a = a * (0.5);
}
return v;
}
fn smin(a_in: f32, b_in: f32, k_in: f32) -> f32 {
    var a: f32 = a_in;
    var b: f32 = b_in;
    var k: f32 = k_in;
var h: f32 = clamp((0.5 + ((0.5 * ((b - a))) / k)), 0.0, 1.0);
return (mix(b, a, h) - ((k * h) * ((1.0 - h))));
}
fn smax(a_in: f32, b_in: f32, k_in: f32) -> f32 {
    var a: f32 = a_in;
    var b: f32 = b_in;
    var k: f32 = k_in;
return (-smin((-a), (-b), k));
}
fn getWaferAngle() -> f32 {
return (0.24 + (uOpen * PI));
}
fn mapHero(p_in: vec3f) -> f32 {
    var p: vec3f = p_in;
var q: vec2f = (rot2((-getWaferAngle())) * p.xz);
var r: f32 = length(q);
var dRad: f32 = (r - ((WAFER_R - WAFER_BEVEL)));
var dY: f32 = (abs((p.y - (WAFER_H * 0.5))) - (((WAFER_H * 0.5) - WAFER_BEVEL)));
var d2: vec2f = vec2f(dRad, dY);
var dDisc: f32 = ((length(max(d2, vec2f(0.0))) + min(max(d2.x, d2.y), 0.0)) - WAFER_BEVEL);
var nq: vec2f = (q - vec2f(0.0, (WAFER_R + 0.014)));
var vLeft: f32 = dot(nq, normalize(vec2f(0.86, 0.51)));
var vRight: f32 = dot(nq, normalize(vec2f((-0.86), 0.51)));
var dNotch2D: f32 = (max(max(vLeft, vRight), ((-nq.y) - 0.068)) - 0.012);
var dWafer: f32 = smax(dDisc, (-dNotch2D), 0.008);
return dWafer;
}
fn mapScene(p_in: vec3f) -> f32 {
    var p: vec3f = p_in;
return min(p.y, mapHero(p));
}
fn calcHeroNormal(p_in: vec3f) -> vec3f {
    var p: vec3f = p_in;
let e: f32 = 0.0008;
let k: vec2f = vec2f(1.0, (-1.0));
return normalize(((((k.xyy * vec3f(mapHero((p + (k.xyy * vec3f(e)))))) + (k.yyx * vec3f(mapHero((p + (k.yyx * vec3f(e))))))) + (k.yxy * vec3f(mapHero((p + (k.yxy * vec3f(e))))))) + (k.xxx * vec3f(mapHero((p + (k.xxx * vec3f(e))))))));
}
fn softShadow(ro_in: vec3f, rd_in: vec3f, k_in: f32) -> f32 {
    var ro: vec3f = ro_in;
    var rd: vec3f = rd_in;
    var k: f32 = k_in;
var res: f32 = 1.0;
var t: f32 = 0.025;
for (var i: i32 = 0; (i < 48); i = i + 1) {
var h: f32 = mapHero((ro + (rd * vec3f(t))));
if ((h < 0.0004)) {
return 0.0;
}
res = min(res, ((k * h) / t));
t = t + (max(h, 0.015));
if ((t > 6.5)) {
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
var h: f32 = (0.012 + (0.032 * f32(i)));
var d: f32 = mapScene((p + (n * vec3f(h))));
occ = occ + ((((h - d)) * sca));
sca = sca * (0.72);
}
return clamp((1.0 - (2.4 * occ)), 0.15, 1.0);
}
fn spectralRGB(nm_in: f32) -> vec3f {
    var nm: f32 = nm_in;
var r: f32 = ((exp(((-0.5) * pow((((nm - 606.0)) / 42.0), 2.0))) * 1.16) + (exp(((-0.5) * pow((((nm - 434.0)) / 22.0), 2.0))) * 0.30));
var g: f32 = (exp(((-0.5) * pow((((nm - 536.0)) / 38.0), 2.0))) * 1.08);
var b: f32 = (exp(((-0.5) * pow((((nm - 452.0)) / 30.0), 2.0))) * 1.18);
var edge: f32 = (smoothstep(375.0, 410.0, nm) * ((1.0 - smoothstep(658.0, 705.0, nm))));
return max((vec3f(r, g, b) * vec3f(edge)), vec3f(0.0));
}
fn evalGrating1D(sinTerm_in: f32, pitchNm_in: f32, bw_in: f32, fwScale_in: f32) -> vec3f {
    var sinTerm: f32 = sinTerm_in;
    var pitchNm: f32 = pitchNm_in;
    var bw: f32 = bw_in;
    var fwScale: f32 = fwScale_in;
var u: f32 = abs(sinTerm);
if ((u < 0.02)) {
return vec3f(0.0);
}
var aaAtten: f32 = (1.0 / ((1.0 + (fwScale * 0.45))));
var col: vec3f = vec3f(0.0);
for (var m: i32 = 1; (m <= 4); m = m + 1) {
var fm: f32 = f32(m);
var lambda: f32 = (((pitchNm * u)) / fm);
if (((lambda > 350.0) && (lambda < 740.0))) {
var orderWeight: f32 = (1.0 / pow(fm, 0.85));
var dLam: f32 = (bw * ((1.0 + (fwScale * 0.35))));
var c0: vec3f = spectralRGB(lambda);
var c1: vec3f = spectralRGB((lambda - dLam));
var c2: vec3f = spectralRGB((lambda + dLam));
var spec: vec3f = ((vec3f(0.52) * c0) + (vec3f(0.24) * ((c1 + c2))));
col = col + ((spec * vec3f(orderWeight)));
}
}
return (col * vec3f(aaAtten));
}
fn filteredStripe(x_in: f32, duty_in: f32, fw_in: f32) -> f32 {
    var x: f32 = x_in;
    var duty: f32 = duty_in;
    var fw: f32 = fw_in;
var w: f32 = max(fw, 0.0005);
var x0: f32 = (x - (0.5 * w));
var x1: f32 = (x + (0.5 * w));
var i0: f32 = ((floor(x0) * duty) + min(fract(x0), duty));
var i1: f32 = ((floor(x1) * duty) + min(fract(x1), duty));
return clamp((((i1 - i0)) / w), 0.0, 1.0);
}
struct DieSample {
    activeMask: f32,
    dieMask: f32,
    padMask: f32,
    memMask: f32,
    logicMask: f32,
    fiducialMask: f32,
    height: f32,
    pitchNm: vec2f,
    gratingGain: vec2f,
    thinFilmPhase: f32,
    lineTex: f32,
    fwDie: f32,
};
fn evalWaferDie(q_in: vec2f, dqdx_in: vec2f, dqdy_in: vec2f) -> DieSample {
    var q: vec2f = q_in;
    var dqdx: vec2f = dqdx_in;
    var dqdy: vec2f = dqdy_in;
var ds: DieSample;
ds.activeMask = 0.0;
ds.dieMask = 0.0;
ds.padMask = 0.0;
ds.memMask = 0.0;
ds.logicMask = 0.0;
ds.fiducialMask = 0.0;
ds.height = 0.0;
ds.pitchNm = vec2f(1400.0);
ds.gratingGain = vec2f(0.0);
ds.thinFilmPhase = 0.0;
ds.lineTex = 0.0;
ds.fwDie = 0.0;
var r: f32 = length(q);
var fwR: f32 = max(length(dqdx), length(dqdy));
var inActive: f32 = (1.0 - smoothstep((EDGE_EXCL_R - (fwR * 1.2)), (EDGE_EXCL_R + (fwR * 1.2)), r));
ds.activeMask = inActive;
if ((inActive <= 0.001)) {
return ds;
}
var dieSize: vec2f = vec2f(0.24, 0.18);
var g: vec2f = ((q / dieSize) + vec2f(0.5, 0.5));
var dieID: vec2f = floor(g);
var uv: vec2f = fract(g);
var fwUV: vec2f = (abs((dqdx / dieSize)) + abs((dqdy / dieSize)));
var fw: f32 = max(fwUV.x, fwUV.y);
ds.fwDie = fw;
var streetW: f32 = 0.042;
var dEdge: vec2f = min(uv, (vec2f(1.0) - uv));
var inDieX: f32 = smoothstep((streetW - (fwUV.x * 1.1)), (streetW + (fwUV.x * 1.1)), dEdge.x);
var inDieY: f32 = smoothstep((streetW - (fwUV.y * 1.1)), (streetW + (fwUV.y * 1.1)), dEdge.y);
var inDie: f32 = (inDieX * inDieY);
ds.dieMask = inDie;
var streetZone: f32 = (1.0 - inDie);
var keyX: f32 = filteredStripe((uv.x * 14.0), 0.28, (fwUV.x * 14.0));
var keyY: f32 = filteredStripe((uv.y * 10.0), 0.28, (fwUV.y * 10.0));
var centerStreetX: f32 = (1.0 - smoothstep(0.008, (0.016 + fwUV.x), abs((dEdge.x - (streetW * 0.5)))));
var centerStreetY: f32 = (1.0 - smoothstep(0.008, (0.016 + fwUV.y), abs((dEdge.y - (streetW * 0.5)))));
ds.fiducialMask = (streetZone * clamp(((centerStreetX * keyY) + (centerStreetY * keyX)), 0.0, 1.0));
var iuv: vec2f = clamp((((uv - vec2f(streetW))) / vec2f(((1.0 - (2.0 * streetW))))), vec2f(0.0), vec2f(1.0));
var fwI: vec2f = (fwUV / vec2f(((1.0 - (2.0 * streetW)))));
var padBand: f32 = 0.055;
var pDist: vec2f = min(iuv, (vec2f(1.0) - iuv));
var inPadRing: f32 = (inDie * ((1.0 - smoothstep((padBand - fwI.x), (padBand + fwI.x), min(pDist.x, pDist.y)))));
var padInset: f32 = smoothstep(0.010, (0.018 + fw), min(pDist.x, pDist.y));
var padsH: f32 = (filteredStripe((iuv.x * 22.0), 0.52, (fwI.x * 22.0)) * ((1.0 - smoothstep((padBand - fwI.y), (padBand + fwI.y), pDist.y))));
var padsV: f32 = (filteredStripe((iuv.y * 16.0), 0.52, (fwI.y * 16.0)) * ((1.0 - smoothstep((padBand - fwI.x), (padBand + fwI.x), pDist.x))));
var cornerCut: f32 = step(0.045, max(pDist.x, pDist.y));
ds.padMask = ((((inDie * inPadRing) * padInset) * cornerCut) * clamp((padsH + padsV), 0.0, 1.0));
var coreMargin: f32 = 0.072;
var inCore: f32 = ((inDie * smoothstep((coreMargin - fwI.x), (coreMargin + fwI.x), pDist.x)) * smoothstep((coreMargin - fwI.y), (coreMargin + fwI.y), pDist.y));
var cuv: vec2f = clamp((((iuv - vec2f(coreMargin))) / vec2f(((1.0 - (2.0 * coreMargin))))), vec2f(0.0), vec2f(1.0));
var fwC: vec2f = (fwI / vec2f(((1.0 - (2.0 * coreMargin)))));
var splitX: f32 = smoothstep((0.54 - fwC.x), (0.54 + fwC.x), cuv.x);
var splitY: f32 = smoothstep((0.46 - fwC.y), (0.46 + fwC.y), cuv.y);
var isMemRegion: f32 = clamp((((1.0 - splitX)) + (splitX * splitY)), 0.0, 1.0);
var isLogicRegion: f32 = (1.0 - isMemRegion);
var memGrid: vec2f = (cuv * vec2f(4.0, 4.0));
var memFrac: vec2f = fract(memGrid);
var memEdge: vec2f = min(memFrac, (vec2f(1.0) - memFrac));
var memSubBank: f32 = (smoothstep((0.045 - (fwC.x * 4.0)), (0.045 + (fwC.x * 4.0)), memEdge.x) * smoothstep((0.055 - (fwC.y * 4.0)), (0.055 + (fwC.y * 4.0)), memEdge.y));
var logGrid: vec2f = (cuv * vec2f(6.0, 5.0));
var logFrac: vec2f = fract(logGrid);
var logEdge: vec2f = min(logFrac, (vec2f(1.0) - logFrac));
var logSubBlock: f32 = (smoothstep((0.06 - (fwC.x * 6.0)), (0.06 + (fwC.x * 6.0)), logEdge.x) * smoothstep((0.06 - (fwC.y * 5.0)), (0.06 + (fwC.y * 5.0)), logEdge.y));
ds.memMask = ((inCore * isMemRegion) * memSubBank);
ds.logicMask = ((inCore * isLogicRegion) * logSubBlock);
var memLinesX: f32 = filteredStripe((cuv.x * 96.0), 0.48, (fwC.x * 96.0));
var memLinesY: f32 = filteredStripe((cuv.y * 72.0), 0.45, (fwC.y * 72.0));
var logLinesX: f32 = filteredStripe((cuv.x * 64.0), 0.50, (fwC.x * 64.0));
var logLinesY: f32 = filteredStripe((cuv.y * 52.0), 0.50, (fwC.y * 52.0));
ds.lineTex = ((ds.memMask * (((0.65 * memLinesX) + (0.35 * memLinesY)))) + (ds.logicMask * (((0.50 * logLinesX) + (0.50 * logLinesY)))));
var subID: vec2f = floor((cuv * vec2f(4.0, 4.0)));
var hSub: f32 = hash21((subID + vec2f(3.7, 9.1)));
var hDie: f32 = hash21(((dieID * vec2f(0.13)) + vec2f(1.9, 4.3)));
var memPitch: vec2f = vec2f((1280.0 + (140.0 * hSub)), (1520.0 - (110.0 * hSub)));
var logPitch: vec2f = vec2f((1640.0 + (180.0 * hSub)), (1180.0 + (130.0 * hSub)));
var ioPitch: vec2f = vec2f(1950.0, 1950.0);
var busMask: f32 = (inCore * ((1.0 - max(ds.memMask, ds.logicMask))));
ds.pitchNm = mix(ioPitch, memPitch, ds.memMask);
ds.pitchNm = mix(ds.pitchNm, logPitch, ds.logicMask);
ds.pitchNm = ds.pitchNm * (((0.992 + (0.016 * hDie))));
ds.gratingGain = ((((vec2f(ds.memMask) * vec2f(1.18, 0.88)) + (vec2f(ds.logicMask) * vec2f(0.84, 0.96))) + (vec2f(busMask) * vec2f(0.32, 0.32))) + (vec2f(ds.fiducialMask) * vec2f(0.28, 0.28)));
ds.thinFilmPhase = ((((0.45 * ds.memMask) + (0.82 * ds.logicMask)) + (0.22 * busMask)) + (0.12 * hSub));
ds.height = (((((0.0 + (inDie * 0.38)) + (ds.memMask * ((0.28 + (0.10 * memLinesX))))) + (ds.logicMask * ((0.22 + (0.10 * (((logLinesX * 0.5) + (logLinesY * 0.5)))))))) + (ds.padMask * 0.55)) + (ds.fiducialMask * 0.22));
return ds;
}
fn sampleStudioSky(rd_in: vec3f, neutralMode_in: bool) -> vec3f {
    var rd: vec3f = rd_in;
    var neutralMode: bool = neutralMode_in;
var y: f32 = clamp(rd.y, (-1.0), 1.0);
var baseCool: vec3f = vec3f(0.032, 0.038, 0.050);
var baseTop: vec3f = vec3f(0.072, 0.082, 0.102);
var baseBot: vec3f = vec3f(0.016, 0.019, 0.024);
var env: vec3f = mix(baseBot, mix(baseCool, baseTop, smoothstep(0.0, 0.85, y)), smoothstep((-0.25), 0.08, y));
var sb1Dir: vec3f = normalize(vec3f(0.42, 0.80, 0.43));
var sb1T: vec3f = normalize(cross(vec3f(0.0, 0.0, 1.0), sb1Dir));
var sb1B: vec3f = cross(sb1Dir, sb1T);
var d1: f32 = dot(rd, sb1Dir);
if ((d1 > 0.0)) {
var uv1: vec2f = (vec2f(dot(rd, sb1T), dot(rd, sb1B)) / vec2f(max(d1, 0.15)));
var box1: f32 = (smoothstep(0.50, 0.36, abs(uv1.x)) * smoothstep(0.20, 0.11, abs(uv1.y)));
var col1: vec3f = select(vec3f(1.03, 1.00, 0.97), vec3f(1.0), neutralMode);
env = env + (((col1 * vec3f(box1)) * vec3f(1.48)));
}
var sb2Dir: vec3f = normalize(vec3f((-0.72), 0.56, (-0.40)));
var sb2T: vec3f = normalize(cross(vec3f(0.0, 1.0, 0.0), sb2Dir));
var sb2B: vec3f = cross(sb2Dir, sb2T);
var d2: f32 = dot(rd, sb2Dir);
if ((d2 > 0.0)) {
var uv2: vec2f = (vec2f(dot(rd, sb2T), dot(rd, sb2B)) / vec2f(max(d2, 0.15)));
var box2: f32 = (smoothstep(0.36, 0.22, abs(uv2.x)) * smoothstep(0.16, 0.08, abs(uv2.y)));
var col2: vec3f = select(vec3f(0.86, 0.94, 1.08), vec3f(1.0), neutralMode);
env = env + (((col2 * vec3f(box2)) * vec3f(0.58)));
}
var sb3Dir: vec3f = normalize(vec3f((-0.10), 0.36, (-0.92)));
var sb3T: vec3f = normalize(cross(vec3f(0.0, 1.0, 0.0), sb3Dir));
var sb3B: vec3f = cross(sb3Dir, sb3T);
var d3: f32 = dot(rd, sb3Dir);
if ((d3 > 0.0)) {
var uv3: vec2f = (vec2f(dot(rd, sb3T), dot(rd, sb3B)) / vec2f(max(d3, 0.15)));
var box3: f32 = (smoothstep(0.72, 0.54, abs(uv3.x)) * smoothstep(0.12, 0.06, abs(uv3.y)));
var col3: vec3f = select(vec3f(0.95, 0.98, 1.04), vec3f(1.0), neutralMode);
var rimBoost: f32 = select(0.88, 2.10, ((uLightMode == 3)));
env = env + (((col3 * vec3f(box3)) * vec3f(rimBoost)));
}
var nf1Dir: vec3f = normalize(vec3f((-0.28), 0.82, 0.50));
var nf1: f32 = smoothstep(0.84, 0.94, dot(rd, nf1Dir));
var nf2Dir: vec3f = normalize(vec3f(0.76, 0.48, (-0.44)));
var nf2: f32 = smoothstep(0.84, 0.94, dot(rd, nf2Dir));
env = env * (((1.0 - (0.78 * max(nf1, nf2)))));
if (neutralMode) {
var l: f32 = dot(env, vec3f(0.2126, 0.7152, 0.0722));
env = vec3f(l);
}
return env;
}
fn D_GGX(NoH_in: f32, a_in: f32) -> f32 {
    var NoH: f32 = NoH_in;
    var a: f32 = a_in;
var a2: f32 = (a * a);
var d: f32 = ((((NoH * NoH)) * ((a2 - 1.0))) + 1.0);
return (a2 / max(((PI * d) * d), 1e-5));
}
fn G_Smith(NoV_in: f32, NoL_in: f32, r_in: f32) -> f32 {
    var NoV: f32 = NoV_in;
    var NoL: f32 = NoL_in;
    var r: f32 = r_in;
var k: f32 = ((r + 1.0));
k = (((k * k)) * 0.125);
var gv: f32 = (NoV / (((NoV * ((1.0 - k))) + k)));
var gl: f32 = (NoL / (((NoL * ((1.0 - k))) + k)));
return (gv * gl);
}
fn F_Schlick(VoH_in: f32, F0_in: vec3f) -> vec3f {
    var VoH: f32 = VoH_in;
    var F0: vec3f = F0_in;
return (F0 + (((vec3f(1.0) - F0)) * vec3f(pow(clamp((1.0 - VoH), 0.0, 1.0), 5.0))));
}
fn evalDirectPBR(N_in: vec3f, V_in: vec3f, L_in: vec3f, lightCol_in: vec3f, albedo_in: vec3f, F0_in: vec3f, rough_in: f32, metallic_in: f32) -> vec3f {
    var N: vec3f = N_in;
    var V: vec3f = V_in;
    var L: vec3f = L_in;
    var lightCol: vec3f = lightCol_in;
    var albedo: vec3f = albedo_in;
    var F0: vec3f = F0_in;
    var rough: f32 = rough_in;
    var metallic: f32 = metallic_in;
var NoL: f32 = max(dot(N, L), 0.0);
if ((NoL <= 0.0)) {
return vec3f(0.0);
}
var NoV: f32 = max(dot(N, V), 0.001);
var H: vec3f = normalize((L + V));
var NoH: f32 = max(dot(N, H), 0.0);
var VoH: f32 = max(dot(V, H), 0.0);
var a: f32 = max((rough * rough), 0.002);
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
var uv: vec2f = (((frag_coord_bu.xy - (vec2f(0.5) * uResolution.xy))) / vec2f(uResolution.y));
var ro: vec3f;
var ta: vec3f;
var fov: f32;
if ((uCamMode == 1)) {
ro = vec3f(0.72, 0.88, 1.56);
ta = vec3f(0.28, 0.03, 0.58);
fov = 1.65;
}
else {
ro = vec3f(0.38, 2.38, 3.22);
ta = vec3f(0.00, 0.02, 0.05);
fov = 1.52;
}
var cw: vec3f = normalize((ta - ro));
var cu: vec3f = normalize(cross(cw, vec3f(0.0, 1.0, 0.0)));
var cv: vec3f = cross(cu, cw);
var rd: vec3f = normalize((((vec3f(uv.x) * cu) + (vec3f(uv.y) * cv)) + (vec3f(fov) * cw)));
var t: f32 = 0.0;
var tMax: f32 = 16.0;
var hit: bool = false;
for (var i: i32 = 0; (i < 110); i = i + 1) {
var p: vec3f = (ro + (rd * vec3f(t)));
var d: f32 = mapScene(p);
if ((d < 0.0005)) {
hit = true;
break;
}
t = t + ((d * 0.92));
if ((t > tMax)) {
break;
}
}
var neutralMode: bool = ((uLightMode == 1));
var col: vec3f = (sampleStudioSky(rd, neutralMode) * vec3f(0.42));
if (hit) {
var p: vec3f = (ro + (rd * vec3f(t)));
var dHero: f32 = mapHero(p);
var isBench: bool = ((p.y <= (dHero + 0.001)));
var lPos0: vec3f;
var lPos1: vec3f;
var lPos2: vec3f;
var lCol0: vec3f;
var lCol1: vec3f;
var lCol2: vec3f;
if ((uLightMode == 2)) {
lPos0 = vec3f(4.2, 0.95, 2.4);
lCol0 = vec3f(2.85, 2.75, 2.62);
lPos1 = vec3f((-3.8), 1.15, (-2.0));
lCol1 = vec3f(1.10, 1.20, 1.38);
lPos2 = vec3f(0.2, 2.2, (-3.5));
lCol2 = vec3f(0.70, 0.76, 0.85);
}
else {
if ((uLightMode == 3)) {
lPos0 = vec3f((-0.3), 1.45, (-3.6));
lCol0 = vec3f(3.15, 3.10, 3.05);
lPos1 = vec3f(2.8, 2.1, (-1.8));
lCol1 = vec3f(1.35, 1.42, 1.55);
lPos2 = vec3f((-2.4), 1.8, 2.2);
lCol2 = vec3f(0.65, 0.72, 0.82);
}
else {
lPos0 = vec3f(2.15, 3.25, 2.35);
lCol0 = vec3f(2.45, 2.38, 2.30);
lPos1 = vec3f((-2.85), 2.55, (-1.95));
lCol1 = vec3f(1.25, 1.35, 1.52);
lPos2 = vec3f((-0.45), 1.65, (-3.40));
lCol2 = vec3f(1.15, 1.20, 1.28);
}
}
if (neutralMode) {
lCol0 = vec3f(dot(lCol0, vec3f(0.2126, 0.7152, 0.0722)));
lCol1 = vec3f(dot(lCol1, vec3f(0.2126, 0.7152, 0.0722)));
lCol2 = vec3f(dot(lCol2, vec3f(0.2126, 0.7152, 0.0722)));
}
var V: vec3f = (-rd);
var L0: vec3f = normalize((lPos0 - p));
var L1: vec3f = normalize((lPos1 - p));
var L2: vec3f = normalize((lPos2 - p));
if (isBench) {
var N: vec3f = vec3f(0.0, 1.0, 0.0);
var bUV: vec2f = p.xz;
var fwB: f32 = max(length(dpdx(bUV)), length(dpdy(bUV)));
var grain: f32 = ((fbm((bUV * vec2f(26.0))) * 0.5) + (vnoise((bUV * vec2f(95.0))) * 0.5));
var gx: f32 = filteredStripe((bUV.x * 1.25), 0.014, (fwB * 1.25));
var gz: f32 = filteredStripe((bUV.y * 1.25), 0.014, (fwB * 1.25));
var esdGrid: f32 = (clamp((gx + gz), 0.0, 1.0) * 0.16);
var nPerturb: vec3f = vec3f((vnoise(((bUV * vec2f(70.0)) + vec2f(0.1, 0.0))) - vnoise(((bUV * vec2f(70.0)) - vec2f(0.1, 0.0)))), 0.0, (vnoise(((bUV * vec2f(70.0)) + vec2f(0.0, 0.1))) - vnoise(((bUV * vec2f(70.0)) - vec2f(0.0, 0.1)))));
N = normalize((N + ((nPerturb * vec3f(0.04)) / vec3f(((1.0 + (fwB * 18.0)))))));
var benchAlbedo: vec3f = select(((vec3f(0.030, 0.036, 0.046) + vec3f((((grain - 0.5)) * 0.009))) + (vec3f(esdGrid) * vec3f(0.016, 0.022, 0.028))), ((vec3f(0.044) + vec3f((((grain - 0.5)) * 0.010))) + vec3f((esdGrid * 0.018))), neutralMode);
var benchF0: vec3f = vec3f(0.032);
var benchRough: f32 = (0.60 + (0.10 * grain));
var sh0: f32 = softShadow((p + (N * vec3f(0.014))), L0, 10.0);
var sh1: f32 = softShadow((p + (N * vec3f(0.014))), L1, 8.0);
var sh2: f32 = softShadow((p + (N * vec3f(0.014))), L2, 8.0);
var ao: f32 = calcAO(p, N);
var direct: vec3f = vec3f(0.0);
direct = direct + ((evalDirectPBR(N, V, L0, lCol0, benchAlbedo, benchF0, benchRough, 0.0) * vec3f(sh0)));
direct = direct + ((evalDirectPBR(N, V, L1, lCol1, benchAlbedo, benchF0, benchRough, 0.0) * vec3f(sh1)));
direct = direct + ((evalDirectPBR(N, V, L2, lCol2, benchAlbedo, benchF0, benchRough, 0.0) * vec3f(sh2)));
var R: vec3f = reflect((-V), N);
var envSpec: vec3f = ((sampleStudioSky(R, neutralMode) * F_Schlick(max(dot(N, V), 0.0), benchF0)) * vec3f(0.34));
var envDiff: vec3f = ((benchAlbedo * sampleStudioSky(vec3f(0.0, 1.0, 0.0), neutralMode)) * vec3f(0.42));
var edgeProx: f32 = exp(((-max((length(p.xz) - WAFER_R), 0.0)) * 5.2));
var waferBounce: vec3f = select(vec3f(0.008, 0.011, 0.016), vec3f(0.009), neutralMode);
col = ((direct + (((envDiff + envSpec)) * vec3f(ao))) + ((waferBounce * vec3f(edgeProx)) * vec3f(ao)));
var distFade: f32 = exp(((-0.048) * dot(p.xz, p.xz)));
col = mix((sampleStudioSky(rd, neutralMode) * vec3f(0.30)), col, clamp((distFade * 1.15), 0.14, 1.0));
}
else {
var N: vec3f = calcHeroNormal(p);
var topMask: f32 = smoothstep(0.82, 0.96, N.y);
var ang: f32 = getWaferAngle();
var invRot: mat2x2f = rot2((-ang));
var q: vec2f = (invRot * p.xz);
var dqdx: vec2f = (invRot * dpdx(p.xz));
var dqdy: vec2f = (invRot * dpdy(p.xz));
var ds: DieSample = evalWaferDie(q, dqdx, dqdy);
if (((topMask > 0.01) && (ds.activeMask > 0.01))) {
var eps: f32 = max(0.00045, (max(length(dqdx), length(dqdy)) * 0.65));
var hC: f32 = ds.height;
var hX: f32 = evalWaferDie((q + vec2f(eps, 0.0)), dqdx, dqdy).height;
var hZ: f32 = evalWaferDie((q + vec2f(0.0, eps)), dqdx, dqdy).height;
var gradLocal: vec2f = (vec2f((hX - hC), (hZ - hC)) / vec2f(eps));
var gradWorld: vec2f = (rot2(ang) * gradLocal);
var bumpStrength: f32 = (((0.0042 * topMask) * ds.activeMask) / ((1.0 + (ds.fwDie * 3.5))));
N = normalize((N - (vec3f(gradWorld.x, 0.0, gradWorld.y) * vec3f(bumpStrength))));
}
var siF0: vec3f = select(vec3f(0.38, 0.41, 0.46), vec3f(0.42), neutralMode);
var siAlbedo: vec3f = select(vec3f(0.16, 0.18, 0.22), vec3f(0.24), neutralMode);
var rough: f32 = 0.055;
var metallic: f32 = 0.86;
if (((topMask > 0.01) && (ds.activeMask > 0.01))) {
var m: f32 = (topMask * ds.activeMask);
var filmTint: vec3f = select(((vec3f(0.86) + (vec3f(0.18) * cos((vec3f(TAU) * ((vec3f(ds.thinFilmPhase) + vec3f(0.0, 0.33, 0.67)))))))), vec3f(1.0), neutralMode);
var street: f32 = (1.0 - ds.dieMask);
var dieF0: vec3f = (siF0 * mix(vec3f(1.0), filmTint, 0.35));
dieF0 = mix(dieF0, select(vec3f(0.54, 0.56, 0.60), vec3f(0.55), neutralMode), (street * 0.45));
var lineMod: f32 = (0.88 + (0.24 * ds.lineTex));
dieF0 = dieF0 * (mix(1.0, lineMod, (ds.memMask + ds.logicMask)));
var padF0: vec3f = select(vec3f(0.88, 0.76, 0.44), vec3f(0.76), neutralMode);
var padAlb: vec3f = select(vec3f(0.76, 0.64, 0.36), vec3f(0.58), neutralMode);
var fidF0: vec3f = select(vec3f(0.74, 0.77, 0.82), vec3f(0.72), neutralMode);
var targetF0: vec3f = mix(dieF0, fidF0, ds.fiducialMask);
targetF0 = mix(targetF0, padF0, ds.padMask);
var targetAlb: vec3f = (siAlbedo * vec3f(mix(1.0, (0.75 + (0.35 * ds.lineTex)), (ds.memMask + ds.logicMask))));
targetAlb = mix(targetAlb, padAlb, ds.padMask);
var targetRough: f32 = mix(0.075, 0.165, ((ds.memMask * 0.85) + (ds.logicMask * 0.95)));
targetRough = mix(targetRough, 0.11, ds.padMask);
targetRough = mix(targetRough, 0.09, street);
siF0 = mix(siF0, targetF0, m);
siAlbedo = mix(siAlbedo, targetAlb, m);
rough = mix(rough, targetRough, m);
}
var edgeMask: f32 = (1.0 - topMask);
rough = mix(rough, 0.125, edgeMask);
var sh0: f32 = softShadow((p + (N * vec3f(0.014))), L0, 12.0);
var sh1: f32 = softShadow((p + (N * vec3f(0.014))), L1, 10.0);
var sh2: f32 = softShadow((p + (N * vec3f(0.014))), L2, 10.0);
var ao: f32 = calcAO(p, N);
var direct: vec3f = vec3f(0.0);
direct = direct + ((evalDirectPBR(N, V, L0, lCol0, siAlbedo, siF0, rough, metallic) * vec3f(sh0)));
direct = direct + ((evalDirectPBR(N, V, L1, lCol1, siAlbedo, siF0, rough, metallic) * vec3f(sh1)));
direct = direct + ((evalDirectPBR(N, V, L2, lCol2, siAlbedo, siF0, rough, metallic) * vec3f(sh2)));
var R: vec3f = reflect((-V), N);
var NoV: f32 = max(dot(N, V), 0.001);
var Fenv: vec3f = F_Schlick(NoV, siF0);
var envSharp: vec3f = sampleStudioSky(R, neutralMode);
var envSoft: vec3f = sampleStudioSky(normalize(mix(R, N, (rough * 0.75))), neutralMode);
var dieEnvAtten: f32 = mix(0.86, 0.56, ((topMask * ds.activeMask) * ds.dieMask));
var envSpec: vec3f = ((mix(envSharp, envSoft, smoothstep(0.05, 0.28, rough)) * Fenv) * vec3f(dieEnvAtten));
var envDiff: vec3f = (((siAlbedo * vec3f(((1.0 - metallic)))) * sampleStudioSky(N, neutralMode)) * vec3f(0.48));
var diffSpec: vec3f = vec3f(0.0);
if (((topMask > 0.01) && (ds.activeMask > 0.01))) {
var gx2: vec2f = (rot2(ang) * vec2f(1.0, 0.0));
var gy2: vec2f = (rot2(ang) * vec2f(0.0, 1.0));
var Gx: vec3f = vec3f(gx2.x, 0.0, gx2.y);
var Gy: vec3f = vec3f(gy2.x, 0.0, gy2.y);
var Ldiff0: vec3f = L0;
var Ldiff1: vec3f = L1;
var Ldiff2: vec3f = L2;
var Ldiff3: vec3f = normalize((vec3f(0.35, 2.60, 0.45) - p));
var fwScale: f32 = (ds.fwDie * 10.0);
var bw: f32 = mix(15.0, 23.0, ds.logicMask);
var h0: vec3f = (Ldiff0 + V);
var d0: vec3f = ((evalGrating1D(dot(h0, Gx), ds.pitchNm.x, bw, fwScale) * vec3f(ds.gratingGain.x)) + (evalGrating1D(dot(h0, Gy), ds.pitchNm.y, bw, fwScale) * vec3f(ds.gratingGain.y)));
diffSpec = diffSpec + ((((d0 * vec3f(sh0)) * vec3f(0.76)) * vec3f(max(dot(N, Ldiff0), 0.0))));
var h1: vec3f = (Ldiff1 + V);
var d1: vec3f = ((evalGrating1D(dot(h1, Gx), ds.pitchNm.x, (bw + 5.0), fwScale) * vec3f(ds.gratingGain.x)) + (evalGrating1D(dot(h1, Gy), ds.pitchNm.y, (bw + 5.0), fwScale) * vec3f(ds.gratingGain.y)));
diffSpec = diffSpec + ((((d1 * vec3f(sh1)) * vec3f(0.52)) * vec3f(max(dot(N, Ldiff1), 0.0))));
var h2: vec3f = (Ldiff2 + V);
var d2: vec3f = ((evalGrating1D(dot(h2, Gx), ds.pitchNm.x, (bw + 4.0), fwScale) * vec3f(ds.gratingGain.x)) + (evalGrating1D(dot(h2, Gy), ds.pitchNm.y, (bw + 4.0), fwScale) * vec3f(ds.gratingGain.y)));
var backBoost: f32 = select(0.42, 0.94, ((uLightMode == 3)));
diffSpec = diffSpec + ((((d2 * vec3f(sh2)) * vec3f(backBoost)) * vec3f(max(dot(N, Ldiff2), 0.0))));
var h3: vec3f = (Ldiff3 + V);
var d3: vec3f = ((evalGrating1D(dot(h3, Gx), ds.pitchNm.x, (bw + 8.0), fwScale) * vec3f(ds.gratingGain.x)) + (evalGrating1D(dot(h3, Gy), ds.pitchNm.y, (bw + 8.0), fwScale) * vec3f(ds.gratingGain.y)));
diffSpec = diffSpec + (((d3 * vec3f(0.44)) * vec3f(max(dot(N, Ldiff3), 0.0))));
var fresnelBoost: f32 = mix(0.75, 1.32, pow((1.0 - NoV), 1.4));
diffSpec = diffSpec * (((topMask * ds.activeMask) * fresnelBoost));
if (neutralMode) {
var dl: f32 = dot(diffSpec, vec3f(0.2126, 0.7152, 0.0722));
diffSpec = vec3f((dl * 0.42));
}
}
col = ((direct + (((envDiff + envSpec)) * vec3f(ao))) + (diffSpec * vec3f(ao)));
}
}
col = col * (0.94);
col = acesToneMap(col);
col = max(col, vec3f(0.0020));
col = min(col, vec3f(0.875));
if (neutralMode) {
var l: f32 = dot(col, vec3f(0.2126, 0.7152, 0.0722));
col = vec3f(l);
}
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
