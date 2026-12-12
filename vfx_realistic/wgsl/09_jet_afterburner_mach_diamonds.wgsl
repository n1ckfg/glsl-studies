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

var<private> gFragCoord: vec2f = vec2f(0.0, 0.0);

fn refract3(I: vec3f, N: vec3f, eta: f32) -> vec3f {
    let d = dot(N, I);
    let k = 1.0 - eta*eta*(1.0 - d*d);
    return select(vec3f(0.0), eta*I - (eta*d + sqrt(max(k, 0.0)))*N, k >= 0.0);
}


const PI: f32 = 3.14159265359;

const TAU: f32 = 6.28318530718;

const X_EXIT: f32 = (-0.46);

const Y_NOZZLE: f32 = 0.05;

const R_EXIT: f32 = 0.36;

const Y_GROUND: f32 = (-0.94);

fn hash11(_arg_p: f32) -> f32 {
var p: f32 = _arg_p;

p = fract((p * 0.1031));
p = (p * (p + 33.33));
p = (p * (p + p));
return fract(p);
}

fn hash12(_arg_p: vec2f) -> f32 {
var p: vec2f = _arg_p;

var p3: vec3f = fract((vec3f(p.xyx) * 0.1031));
p3 = (p3 + dot(p3, (p3.yzx + 33.33)));
return fract(((p3.x + p3.y) * p3.z));
}

fn hash13(_arg_p3: vec3f) -> f32 {
var p3: vec3f = _arg_p3;

p3 = fract((p3 * 0.1031));
p3 = (p3 + dot(p3, (p3.zyx + 31.32)));
return fract(((p3.x + p3.y) * p3.z));
}

fn vnoise2(_arg_p: vec2f) -> f32 {
var p: vec2f = _arg_p;

var i: vec2f = floor(p);
var f: vec2f = fract(p);
var u_: vec2f = ((f * f) * (3.0 - (2.0 * f)));
var a: f32 = hash12((i + vec2f(0.0, 0.0)));
var b: f32 = hash12((i + vec2f(1.0, 0.0)));
var c: f32 = hash12((i + vec2f(0.0, 1.0)));
var d: f32 = hash12((i + vec2f(1.0, 1.0)));
return mix(mix(a, b, u_.x), mix(c, d, u_.x), u_.y);
}

fn vnoise3(_arg_p: vec3f) -> f32 {
var p: vec3f = _arg_p;

var i: vec3f = floor(p);
var f: vec3f = fract(p);
var u_: vec3f = ((f * f) * (3.0 - (2.0 * f)));
var n000: f32 = hash13((i + vec3f(0.0, 0.0, 0.0)));
var n100: f32 = hash13((i + vec3f(1.0, 0.0, 0.0)));
var n010: f32 = hash13((i + vec3f(0.0, 1.0, 0.0)));
var n110: f32 = hash13((i + vec3f(1.0, 1.0, 0.0)));
var n001: f32 = hash13((i + vec3f(0.0, 0.0, 1.0)));
var n101: f32 = hash13((i + vec3f(1.0, 0.0, 1.0)));
var n011: f32 = hash13((i + vec3f(0.0, 1.0, 1.0)));
var n111: f32 = hash13((i + vec3f(1.0, 1.0, 1.0)));
var nx00: f32 = mix(n000, n100, u_.x);
var nx10: f32 = mix(n010, n110, u_.x);
var nx01: f32 = mix(n001, n101, u_.x);
var nx11: f32 = mix(n011, n111, u_.x);
var nxy0: f32 = mix(nx00, nx10, u_.y);
var nxy1: f32 = mix(nx01, nx11, u_.y);
return mix(nxy0, nxy1, u_.z);
}

fn fbm2(_arg_p: vec2f) -> f32 {
var p: vec2f = _arg_p;

var v: f32 = 0.0;
var a: f32 = 0.5;
var m: mat2x2f = mat2x2f(0.80, (-0.60), 0.60, 0.80);
for (var i: i32 = 0; (i < 4); i = i + 1) {
v = (v + (a * vnoise2(p)));
p = (((m * p) * 2.03) + vec2f(17.1, 31.7));
a = (a * 0.5);
}
return v;
}

fn fbm3(_arg_p: vec3f) -> f32 {
var p: vec3f = _arg_p;

var v: f32 = 0.0;
var a: f32 = 0.50;
for (var i: i32 = 0; (i < 4); i = i + 1) {
v = (v + (a * vnoise3(p)));
p = ((p * 2.04) + vec3f(13.7, 29.3, 7.1));
a = (a * 0.48);
}
return v;
}

fn sdBox(_arg_p: vec3f, _arg_b: vec3f) -> f32 {
var p: vec3f = _arg_p;
var b: vec3f = _arg_b;

var q: vec3f = (abs(p) - b);
return (length(max(q, vec3f(0.0))) + min(max(q.x, max(q.y, q.z)), 0.0));
}

fn sdCapsule(_arg_p: vec3f, _arg_a: vec3f, _arg_b: vec3f, _arg_r: f32) -> f32 {
var p: vec3f = _arg_p;
var a: vec3f = _arg_a;
var b: vec3f = _arg_b;
var r: f32 = _arg_r;

var pa: vec3f = (p - a);
var ba: vec3f = (b - a);
var h: f32 = clamp((dot(pa, ba) / dot(ba, ba)), 0.0, 1.0);
return (length((pa - (ba * h))) - r);
}

fn smin(_arg_a: f32, _arg_b: f32, _arg_k: f32) -> f32 {
var a: f32 = _arg_a;
var b: f32 = _arg_b;
var k: f32 = _arg_k;

var h: f32 = clamp((0.5 + ((0.5 * (b - a)) / k)), 0.0, 1.0);
return (mix(b, a, h) - ((k * h) * (1.0 - h)));
}

fn minMat(_arg_a: vec2f, _arg_b: vec2f) -> vec2f {
var a: vec2f = _arg_a;
var b: vec2f = _arg_b;

return select(b, a, (a.x < b.x));
}

fn nozzleOuterRadius(_arg_x: f32, _arg_irisOpen: f32) -> f32 {
var x: f32 = _arg_x;
var irisOpen: f32 = _arg_irisOpen;

var t: f32 = clamp(((x - (-1.42)) / (X_EXIT - (-1.42))), 0.0, 1.0);
var rBase: f32 = 0.47;
var rTip: f32 = (R_EXIT + (0.022 * irisOpen));
var curve: f32 = (sin((t * PI)) * 0.016);
return (mix(rBase, rTip, pow(t, 1.12)) + curve);
}

fn mapScene(_arg_p: vec3f) -> vec2f {
var p: vec3f = _arg_p;

var iris: f32 = clamp(u.open, 0.0, 1.0);
var res: vec2f = vec2f(1e5, 0.0);
var pn: vec3f = vec3f(p.x, (p.y - Y_NOZZLE), p.z);
{
var r: f32 = length(pn.yz);
var ang: f32 = atan2(pn.z, pn.y);
var xClamped: f32 = clamp(pn.x, (-1.55), X_EXIT);
var rOut: f32 = nozzleOuterRadius(xClamped, iris);
var wallThick: f32 = 0.038;
var petalCount: f32 = 16.0;
var sector: f32 = (TAU / petalCount);
var localAng: f32 = (((ang + PI) - sector*floor((ang + PI)/sector)) / sector);
var groove: f32 = (smoothstep(0.0, 0.14, localAng) * smoothstep(1.0, 0.86, localAng));
var overlapStep: f32 = ((localAng - 0.5) * 0.0045);
var petalMask: f32 = (smoothstep((-1.26), (-1.16), pn.x) * smoothstep((X_EXIT + 0.005), (X_EXIT - 0.035), pn.x));
var petalRelief: f32 = (petalMask * ((0.0075 * groove) + overlapStep));
var collarBand: f32 = (smoothstep((-1.46), (-1.38), pn.x) * smoothstep((-1.14), (-1.22), pn.x));
var lug: f32 = (smoothstep(0.28, 0.44, localAng) * smoothstep(0.72, 0.56, localAng));
var collarRelief: f32 = (collarBand * (0.015 + (0.008 * lug)));
var cowlBand: f32 = smoothstep((-1.34), (-1.44), pn.x);
var rOuterFinal: f32 = (((rOut + petalRelief) + collarRelief) + (cowlBand * 0.022));
var innerMask: f32 = (smoothstep((-1.45), (-1.30), pn.x) * smoothstep((X_EXIT + 0.005), (X_EXIT - 0.03), pn.x));
var innerRib: f32 = ((0.004 * sin((ang * 32.0))) * innerMask);
var rInnerFinal: f32 = ((rOut - wallThick) + innerRib);
var rMid: f32 = (0.5 * (rOuterFinal + rInnerFinal));
var rHalf: f32 = (0.5 * (rOuterFinal - rInnerFinal));
var dRad: f32 = (abs((r - rMid)) - rHalf);
var dAxial: f32 = max((pn.x - X_EXIT), ((-2.50) - pn.x));
var bevel: f32 = 0.005;
var w: vec2f = vec2f((dRad + bevel), (dAxial + bevel));
var dShell: f32 = (((length(max(w, vec2f(0.0))) + min(max(w.x, w.y), 0.0)) - bevel) * 0.72);
var dBack: f32 = max((r - (rInnerFinal + 0.02)), (abs((pn.x + 1.52)) - 0.09));
var dFlameRing: f32 = max((abs((r - 0.21)) - 0.022), (abs((pn.x + 1.28)) - 0.04));
var dCoreCone: f32 = (length(vec2f(r, ((pn.x + 1.38) * 0.65))) - 0.11);
var dInnerParts: f32 = min(dBack, min(dFlameRing, dCoreCone));
var isInner: f32 = (step(r, (rMid - 0.003)) * step(pn.x, (X_EXIT - 0.006)));
var matNozzle: f32 = select(1.0, 2.0, (isInner > 0.5));
res = minMat(res, vec2f(dShell, matNozzle));
res = minMat(res, vec2f(dInnerParts, 2.0));
}
{
var dPodMain: f32 = sdCapsule(p, vec3f((-2.60), 0.76, 0.0), vec3f((-0.56), 0.74, 0.0), 0.175);
var dPodBox: f32 = (sdBox((p - vec3f((-1.55), 0.76, 0.0)), vec3f(0.95, 0.155, 0.165)) - 0.04);
var dPod: f32 = smin(dPodMain, dPodBox, 0.055);
var dSensor: f32 = sdCapsule(p, vec3f((-1.60), 0.89, 0.0), vec3f((-0.62), 0.89, 0.0), 0.052);
var dNub: f32 = (length((p - vec3f((-0.39), 0.74, 0.0))) - 0.032);
dPod = smin(dPod, dSensor, 0.03);
dPod = min(dPod, dNub);
var f: vec3f = (p - vec3f((-1.45), 1.26, 0.0));
f = vec3f((f.x - (f.y * 0.45)), (f).y, (f).z);
var dFin: f32 = (sdBox(f, vec3f(0.50, 0.42, 0.032)) - 0.012);
dPod = smin(dPod, dFin, 0.045);
var dSpine: f32 = (sdBox((p - vec3f((-1.82), 0.38, 0.0)), vec3f(0.68, 0.38, 0.24)) - 0.08);
dPod = smin(dPod, dSpine, 0.06);
res = minMat(res, vec2f(dPod, 3.0));
}
{
var s: vec3f = vec3f(p.x, (p.y - Y_NOZZLE), abs(p.z));
var st: vec3f = (s - vec3f((-0.68), (-0.25), 0.64));
st = vec3f((st.x - ((s.z - 0.36) * 0.50)), (st).y, (st).z);
var angS: f32 = (-0.09);
var rS: mat2x2f = mat2x2f(cos(angS), (-sin(angS)), sin(angS), cos(angS));
st = vec3f((st).x, ((rS * st.yz)).x, ((rS * st.yz)).y);
var spanT: f32 = clamp(((s.z - 0.28) / 0.85), 0.0, 1.0);
var halfChord: f32 = mix(0.42, 0.16, spanT);
var halfThick: f32 = mix(0.022, 0.008, spanT);
var dStab: f32 = (sdBox(st, vec3f(halfChord, halfThick, 0.42)) - 0.006);
dStab = max(dStab, (0.30 - s.z));
res = minMat(res, vec2f(dStab, 3.0));
}
return res;
}

fn calcNormal(_arg_p: vec3f) -> vec3f {
var p: vec3f = _arg_p;

let eps: f32 = 0.0014;
let k: vec2f = vec2f(1.0, (-1.0));
return normalize(((((k.xyy * mapScene((p + (k.xyy * eps))).x) + (k.yyx * mapScene((p + (k.yyx * eps))).x)) + (k.yxy * mapScene((p + (k.yxy * eps))).x)) + (k.xxx * mapScene((p + (k.xxx * eps))).x)));
}

fn calcAO(_arg_p: vec3f, _arg_n: vec3f) -> f32 {
var p: vec3f = _arg_p;
var n: vec3f = _arg_n;

var occ: f32 = 0.0;
var sca: f32 = 1.0;
for (var i: i32 = 0; (i < 5); i = i + 1) {
var h: f32 = (0.018 + (0.065 * f32(i)));
var d: f32 = mapScene((p + (n * h))).x;
occ = (occ + ((h - d) * sca));
sca = (sca * 0.68);
}
return clamp((1.0 - (2.6 * occ)), 0.14, 1.0);
}

fn calcSoftShadow(_arg_ro: vec3f, _arg_rd: vec3f, _arg_mint: f32, _arg_maxt: f32, _arg_k: f32) -> f32 {
var ro: vec3f = _arg_ro;
var rd: vec3f = _arg_rd;
var mint: f32 = _arg_mint;
var maxt: f32 = _arg_maxt;
var k: f32 = _arg_k;

var res: f32 = 1.0;
var t: f32 = mint;
for (var i: i32 = 0; (i < 28); i = i + 1) {
var h: f32 = mapScene((ro + (rd * t))).x;
res = min(res, ((k * h) / max(t, 0.001)));
t = (t + clamp(h, 0.02, 0.20));
if (((res < 0.01) || (t > maxt))) {
break;
}
}
return clamp(res, 0.0, 1.0);
}

fn D_GGX(_arg_NdotH: f32, _arg_alpha: f32) -> f32 {
var NdotH: f32 = _arg_NdotH;
var alpha: f32 = _arg_alpha;

var a2: f32 = (alpha * alpha);
var d: f32 = (((NdotH * NdotH) * (a2 - 1.0)) + 1.0);
return (a2 / (((PI * d) * d) + 1e-6));
}

fn D_GGX_Aniso(_arg_NdotH: f32, _arg_TdotH: f32, _arg_BdotH: f32, _arg_ax: f32, _arg_ay: f32) -> f32 {
var NdotH: f32 = _arg_NdotH;
var TdotH: f32 = _arg_TdotH;
var BdotH: f32 = _arg_BdotH;
var ax: f32 = _arg_ax;
var ay: f32 = _arg_ay;

var d: f32 = ((((TdotH * TdotH) / (ax * ax)) + ((BdotH * BdotH) / (ay * ay))) + (NdotH * NdotH));
return (1.0 / (((((PI * ax) * ay) * d) * d) + 1e-6));
}

fn G_SchlickGGX(_arg_NdotV: f32, _arg_k: f32) -> f32 {
var NdotV: f32 = _arg_NdotV;
var k: f32 = _arg_k;

return (NdotV / (((NdotV * (1.0 - k)) + k) + 1e-6));
}

fn G_Smith(_arg_NdotV: f32, _arg_NdotL: f32, _arg_rough: f32) -> f32 {
var NdotV: f32 = _arg_NdotV;
var NdotL: f32 = _arg_NdotL;
var rough: f32 = _arg_rough;

var r: f32 = (rough + 1.0);
var k: f32 = ((r * r) * 0.125);
return (G_SchlickGGX(NdotV, k) * G_SchlickGGX(NdotL, k));
}

fn F_Schlick(_arg_cosTheta: f32, _arg_F0: vec3f) -> vec3f {
var cosTheta: f32 = _arg_cosTheta;
var F0: vec3f = _arg_F0;

return (F0 + ((1.0 - F0) * pow(clamp((1.0 - cosTheta), 0.0, 1.0), 5.0)));
}

fn sampleAfterburnerVolume(_arg_p: vec3f, _arg_t: f32, _arg_iris: f32, _arg_isGray: bool, emitOut: ptr<function, vec3f>, sigmaOut: ptr<function, f32>) {
var p: vec3f = _arg_p;
var t: f32 = _arg_t;
var iris: f32 = _arg_iris;
var isGray: bool = _arg_isGray;

(*emitOut) = vec3f(0.0);
(*sigmaOut) = 0.0;
var dx: f32 = (p.x - (X_EXIT - 0.05));
if (((dx < 0.0) || (dx > 2.85))) {
return;
}
var pyz: vec2f = vec2f((p.y - Y_NOZZLE), p.z);
var r: f32 = length(pyz);
var ang: f32 = atan2(pyz.y, pyz.x);
var pulse: f32 = ((1.0 + (0.022 * sin((t * 15.0)))) + (0.015 * sin(((t * 29.0) + 1.2))));
var slowBreath: f32 = (1.0 + (0.03 * sin(((t * TAU) / 3.0))));
var throttle: f32 = (mix(0.95, 1.16, iris) * pulse);
var cellLen: f32 = ((0.44 * mix(1.0, 1.06, iris)) * slowBreath);
var phase: f32 = ((dx / cellLen) + ((0.025 * dx) * dx));
var cellIdx: f32 = floor(phase);
var u_: f32 = fract(phase);
var rExitNow: f32 = (R_EXIT * (0.94 + (0.04 * iris)));
var rJet: f32 = ((rExitNow * mix(1.0, 0.84, clamp((dx / 2.6), 0.0, 1.0))) * (1.0 + ((0.025 * sin((u_ * TAU))) * exp(((-dx) * 0.5)))));
var rShear: f32 = (rJet * (1.04 + (0.22 * pow(clamp((dx / 2.4), 0.0, 1.0), 1.05))));
if ((r > (rShear * 1.45))) {
return;
}
var flowLow: vec3f = vec3f(((p.x * 2.2) - (t * 9.5)), (pyz.x * 5.2), (pyz.y * 5.2));
var nLow: f32 = fbm3(flowLow);
var flowHigh: vec3f = vec3f(((p.x * 5.4) - (t * 19.0)), ((pyz.x * 11.5) + ((nLow - 0.5) * 1.8)), ((pyz.y * 11.5) + ((nLow - 0.5) * 1.8)));
var nHigh: f32 = fbm3(flowHigh);
var turb: f32 = ((nLow * 0.58) + (nHigh * 0.42));
var edgeWarp: f32 = (((turb - 0.48) * 0.20) * smoothstep(0.0, 0.45, dx));
var slip: f32 = (0.5 + (0.5 * sin(((ang * 16.0) + (nLow * 2.6)))));
var entryFade: f32 = smoothstep(0.0, 0.05, dx);
var exitFade: f32 = exp((-pow((max((dx - 0.30), 0.0) / (2.25 * mix(1.0, 1.10, iris))), 1.95)));
var env: f32 = (entryFade * exitFade);
var cellFade: f32 = (exp(((-cellIdx) * 0.22)) * smoothstep(5.3, 4.0, cellIdx));
var cellFlicker: f32 = (0.94 + ((0.06 * sin(((t * 33.0) + (cellIdx * 2.3)))) * cos(((t * 21.0) - (cellIdx * 1.7)))));
var du: f32 = (u_ - 0.50);
var axScale: f32 = select(0.215, 0.135, (du < 0.0));
var radCore: f32 = mix(0.115, 0.082, clamp((cellIdx / 4.2), 0.0, 1.0));
var dDiamond: f32 = ((abs(du) / axScale) + (r / (radCore * (1.0 + (0.07 * (nHigh - 0.5))))));
var diamondCore: f32 = ((exp((-pow((dDiamond * 1.65), 2.3))) * cellFade) * cellFlicker);
var machDisk: f32 = ((exp(((-pow((du / 0.042), 2.0)) - pow((r / (radCore * 0.48)), 2.0))) * cellFade) * cellFlicker);
var duTip: f32 = (u_ - 0.535);
var dTip: f32 = ((abs(duTip) / 0.155) + (r / (radCore * 0.92)));
var orangeTip: f32 = ((exp((-pow((dTip * 1.25), 1.9))) * cellFade) * (0.88 + (0.28 * smoothstep(0.0, 2.5, cellIdx))));
var rCone: f32 = mix((radCore * 0.45), (rJet * 0.86), clamp((abs(du) * 2.15), 0.0, 1.0));
var shockCone: f32 = exp((-pow(((r - rCone) / (0.015 + (0.005 * cellIdx))), 2.0)));
shockCone = (shockCone * ((smoothstep((rJet * 0.96), (rJet * 0.52), r) * cellFade) * entryFade));
var rNorm: f32 = (r / max((rShear + edgeWarp), 0.05));
var shearEdge: f32 = exp((-pow(((rNorm - 0.78) / 0.28), 2.0)));
var shearCore: f32 = exp((-pow(rNorm, 2.4)));
var wispDetail: f32 = smoothstep(0.26, 0.80, turb);
var shearPlume: f32 = ((((shearEdge * 0.92) + (shearCore * 0.28)) * (0.42 + (0.88 * wispDetail))) * env);
shearPlume = (shearPlume * mix((0.76 + (0.36 * slip)), 1.0, clamp((dx / 1.4), 0.0, 1.0)));
var coreStreams: f32 = (((exp((-pow((r / (rJet * 0.78)), 2.6))) * (0.45 + (0.55 * slip))) * env) * 0.42);
var throatSpill: f32 = ((exp(((-dx) * 6.5)) * exp((-pow((r / (rExitNow * 0.88)), 2.8)))) * smoothstep((-0.04), 0.03, dx));
var colBlueCH: vec3f = vec3f(0.12, 0.44, 1.00);
var colViolet: vec3f = vec3f(0.52, 0.18, 0.98);
var colCyanShock: vec3f = vec3f(0.48, 0.80, 1.00);
var colWhiteHot: vec3f = vec3f(1.00, 0.97, 0.92);
var colOrangeTip: vec3f = vec3f(1.00, 0.48, 0.07);
var colThroat: vec3f = vec3f(1.00, 0.50, 0.09);
var violetMix: f32 = ((smoothstep(0.25, 1.75, dx) * 0.68) + (0.32 * smoothstep(0.60, 1.10, rNorm)));
var shearCol: vec3f = mix(colBlueCH, colViolet, vec3f(clamp(violetMix, 0.0, 1.0)));
var emit: vec3f = vec3f(0.0);
emit = (emit + (((shearCol * shearPlume) * 0.92) * throttle));
emit = (emit + (((mix(colBlueCH, colCyanShock, vec3f(0.5)) * coreStreams) * 0.48) * throttle));
emit = (emit + (((mix(colCyanShock, colViolet, vec3f(0.25)) * shockCone) * 1.45) * throttle));
emit = (emit + ((colWhiteHot * ((diamondCore * 3.20) + (machDisk * 3.80))) * throttle));
emit = (emit + (((colOrangeTip * orangeTip) * 2.50) * throttle));
emit = (emit + (((colThroat * throatSpill) * 2.10) * throttle));
var density: f32 = (((shearPlume * 0.25) + (shockCone * 0.35)) + (diamondCore * 0.55));
if (isGray) {
var structVal: f32 = ((((shockCone * 0.85) + (diamondCore * 1.25)) + (shearPlume * 0.32)) + (coreStreams * 0.20));
(*emitOut) = vec3f((structVal * 0.62));
(*sigmaOut) = (density * 0.72);
} else {
(*emitOut) = emit;
(*sigmaOut) = (density * 0.22);
}
}

fn intersectPlumeBounds(_arg_ro: vec3f, _arg_rd: vec3f) -> vec2f {
var ro: vec3f = _arg_ro;
var rd: vec3f = _arg_rd;

var ron: vec3f = vec3f(ro.x, (ro.y - Y_NOZZLE), ro.z);
var invX: f32 = (1.0 / select(rd.x, 1e-5, (abs(rd.x) < 1e-5)));
var tx0: f32 = (((X_EXIT - 0.06) - ron.x) * invX);
var tx1: f32 = ((2.40 - ron.x) * invX);
var tMinX: f32 = min(tx0, tx1);
var tMaxX: f32 = max(tx0, tx1);
var R: f32 = 0.66;
var a: f32 = dot(rd.yz, rd.yz);
var b: f32 = dot(ron.yz, rd.yz);
var c: f32 = (dot(ron.yz, ron.yz) - (R * R));
var tMinC: f32 = (-1e5);
var tMaxC: f32 = 1e5;
if ((a > 1e-6)) {
var disc: f32 = ((b * b) - (a * c));
if ((disc < 0.0)) {
return vec2f(1.0, (-1.0));
}
var s: f32 = sqrt(disc);
tMinC = (((-b) - s) / a);
tMaxC = (((-b) + s) / a);
} else {
if ((c > 0.0)) {
return vec2f(1.0, (-1.0));
}
}
var tNear: f32 = max(max(tMinX, tMinC), 0.04);
var tFar: f32 = min(tMaxX, tMaxC);
return vec2f(tNear, tFar);
}

fn renderBackground(_arg_rd: vec3f, _arg_uvShimmer: vec2f, _arg_lightMode: i32) -> vec3f {
var rd: vec3f = _arg_rd;
var uvShimmer: vec2f = _arg_uvShimmer;
var lightMode: i32 = _arg_lightMode;

var rds: vec3f = normalize((rd + vec3f(0.0, uvShimmer.y, uvShimmer.x)));
var elev: f32 = clamp(((rds.y * 0.5) + 0.5), 0.0, 1.0);
var horiz: f32 = smoothstep((-0.04), 0.28, rds.y);
var skyLow: vec3f = vec3f(0.0042, 0.0058, 0.0105);
var skyHigh: vec3f = vec3f(0.0014, 0.0019, 0.0036);
var col: vec3f = mix(skyLow, skyHigh, vec3f(pow(horiz, 0.72)));
if ((lightMode == 2)) {
col = mix(vec3f(0.0065, 0.0070, 0.0105), vec3f(0.0020, 0.0025, 0.0045), vec3f(pow(horiz, 0.8)));
} else {
if ((lightMode == 3)) {
var rimDir: vec3f = normalize(vec3f(0.45, 0.35, (-0.82)));
var rimHalo: f32 = pow(max(dot(rds, rimDir), 0.0), 7.0);
col = (col + (vec3f(0.055, 0.085, 0.155) * rimHalo));
}
}
var az: f32 = atan2(rds.x, (-rds.z));
var trussX: f32 = fract(((az * 8.0) + 0.32));
var trussY: f32 = fract((rds.y * 15.0));
var vBeam: f32 = smoothstep(0.085, 0.025, abs((trussX - 0.5)));
var hBeam: f32 = smoothstep(0.065, 0.02, abs((trussY - 0.5)));
var diagBeam: f32 = smoothstep(0.055, 0.015, abs((fract(((az * 8.0) + (rds.y * 7.5))) - 0.5)));
var hangarMask: f32 = (smoothstep(0.38, 0.16, rds.y) * smoothstep((-0.02), 0.03, rds.y));
var truss: f32 = (max(vBeam, max((hBeam * 0.65), (diagBeam * 0.40))) * hangarMask);
var plumeAlign: f32 = (exp(((-pow((rds.y - 0.02), 2.0)) * 28.0)) * smoothstep((-0.45), 0.55, rds.x));
var trussCol: vec3f = (vec3f(0.0012, 0.0015, 0.0028) + (vec3f(0.006, 0.008, 0.022) * plumeAlign));
col = mix(col, trussCol, vec3f((truss * 0.65)));
var bayRow: f32 = smoothstep(0.022, 0.004, abs((rds.y - 0.025)));
var bayCell: f32 = smoothstep(0.24, 0.06, abs((fract(((az * 4.5) + 0.18)) - 0.5)));
var bayLight: f32 = ((bayRow * bayCell) * smoothstep((-0.25), 0.5, rds.x));
col = (col + (vec3f(0.024, 0.020, 0.016) * bayLight));
var beaconDir: vec3f = normalize(vec3f((-0.08), 0.165, (-0.983)));
var bDot: f32 = max(dot(rds, beaconDir), 0.0);
var beaconCore: f32 = pow(bDot, 5500.0);
var beaconHalo: f32 = pow(bDot, 260.0);
var beaconPulse: f32 = (0.85 + (0.15 * sin(((u.time * TAU) / 3.0))));
col = (col + ((vec3f(1.0, 0.14, 0.04) * ((beaconCore * 1.2) + (beaconHalo * 0.055))) * beaconPulse));
if ((lightMode == 1)) {
var bgLum: f32 = mix(0.095, 0.045, pow(elev, 0.7));
bgLum = mix(bgLum, (bgLum * 0.78), (truss * 0.35));
return vec3f(bgLum);
}
return col;
}

fn shadeTarmac(_arg_p: vec3f, _arg_V: vec3f, _arg_lightMode: i32, _arg_iris: f32) -> vec3f {
var p: vec3f = _arg_p;
var V: vec3f = _arg_V;
var lightMode: i32 = _arg_lightMode;
var iris: f32 = _arg_iris;

var N: vec3f = vec3f(0.0, 1.0, 0.0);
var gUV: vec2f = p.xz;
var slabX: f32 = smoothstep(0.020, 0.004, abs((fract(((gUV.x * 0.52) + 0.15)) - 0.5)));
var slabZ: f32 = smoothstep(0.022, 0.005, abs((fract(((gUV.y * 0.45) + 0.10)) - 0.5)));
var joint: f32 = max(slabX, slabZ);
var macroTex: f32 = fbm2((gUV * 0.90));
var microTex: f32 = vnoise2((gUV * 20.0));
var grain: f32 = vnoise2((gUV * 58.0));
var bumpX: f32 = (vnoise2(((gUV * 26.0) + vec2f(0.03, 0.0))) - vnoise2(((gUV * 26.0) - vec2f(0.03, 0.0))));
var bumpZ: f32 = (vnoise2(((gUV * 26.0) + vec2f(0.0, 0.03))) - vnoise2(((gUV * 26.0) - vec2f(0.0, 0.03))));
N = normalize(vec3f((bumpX * 0.16), 1.0, (bumpZ * 0.16)));
var stripeCoord: f32 = ((p.z - 0.75) - (0.05 * p.x));
var stripeA: f32 = smoothstep(0.032, 0.018, abs(stripeCoord));
var stripeB: f32 = smoothstep(0.032, 0.018, abs((stripeCoord - 0.095)));
var stripeFar: f32 = smoothstep(0.045, 0.024, abs(((p.z + 1.35) - (0.12 * p.x))));
var paintWear: f32 = smoothstep(0.22, 0.78, ((macroTex * 0.65) + (microTex * 0.35)));
var yellowMask: f32 = clamp((((stripeA + stripeB) + (stripeFar * 0.85)) * (0.68 + (0.32 * paintWear))), 0.0, 1.0);
var concreteCol: vec3f = mix(vec3f(0.085, 0.086, 0.090), vec3f(0.145, 0.140, 0.132), vec3f(macroTex));
concreteCol = (concreteCol * ((0.86 + (0.24 * microTex)) * (0.93 + (0.10 * grain))));
concreteCol = (concreteCol * (1.0 - (0.62 * joint)));
var skid: f32 = smoothstep(0.55, 0.85, fbm2(vec2f((p.x * 0.3), (p.z * 2.4))));
concreteCol = (concreteCol * (1.0 - (0.20 * skid)));
var paintCol: vec3f = (vec3f(0.56, 0.36, 0.05) * (0.85 + (0.25 * microTex)));
var albedo: vec3f = mix(concreteCol, paintCol, vec3f(yellowMask));
var rough: f32 = clamp((mix(0.56, 0.36, skid) - (0.10 * (1.0 - microTex))), 0.24, 0.76);
var F0: vec3f = vec3f(0.04);
if ((lightMode == 1)) {
var lumAlb: f32 = dot(albedo, vec3f(0.2126, 0.7152, 0.0722));
albedo = vec3f((lumAlb * 1.15));
}
var col: vec3f = vec3f(0.0);
var Lkey: vec3f = normalize(vec3f((-0.32), 0.82, 0.48));
var keyCol: vec3f = vec3f(0.30, 0.33, 0.40);
if ((lightMode == 1)) {
Lkey = normalize(vec3f(0.35, 0.78, 0.52));
keyCol = vec3f(0.95);
} else {
if ((lightMode == 2)) {
Lkey = normalize(vec3f((-0.82), 0.24, 0.52));
keyCol = vec3f(0.88, 0.80, 0.68);
} else {
if ((lightMode == 3)) {
Lkey = normalize(vec3f(0.45, 0.42, (-0.78)));
keyCol = vec3f(0.60, 0.72, 0.94);
}
}
}
var NdotV: f32 = max(dot(N, V), 0.001);
var NdotL: f32 = max(dot(N, Lkey), 0.0);
var sh: f32 = calcSoftShadow((p + (N * 0.018)), Lkey, 0.06, 5.5, 5.5);
var H: vec3f = normalize((V + Lkey));
var F: vec3f = F_Schlick(max(dot(V, H), 0.0), F0);
var D: f32 = D_GGX(max(dot(N, H), 0.0), (rough * rough));
var G: f32 = G_Smith(NdotV, NdotL, rough);
var spec: vec3f = (((D * G) * F) / (((4.0 * NdotV) * NdotL) + 0.001));
var diff: vec3f = (((1.0 - F) * albedo) / PI);
col = (col + ((((diff + spec) * keyCol) * NdotL) * sh));
var ambCol: vec3f = select(vec3f(0.018, 0.022, 0.034), vec3f(0.14), (lightMode == 1));
col = (col + (albedo * ambCol));
if ((lightMode != 1)) {
var flicker: f32 = (0.96 + (0.04 * sin((u.time * 23.0))));
var throttle: f32 = (mix(0.95, 1.15, iris) * flicker);
var pThroat: vec3f = vec3f((X_EXIT + 0.22), Y_NOZZLE, 0.0);
var toT: vec3f = (pThroat - p);
var distT: f32 = length(toT);
var Lt: vec3f = (toT / max(distT, 0.001));
var NdotLt: f32 = max(dot(N, Lt), 0.0);
var attenT: f32 = (1.0 / (1.0 + ((0.85 * distT) * distT)));
var coneT: f32 = smoothstep((-0.40), 0.35, (-Lt.x));
var Ht: vec3f = normalize((V + Lt));
var specT: vec3f = (((D_GGX(max(dot(N, Ht), 0.0), (rough * rough)) * G_Smith(NdotV, NdotLt, rough)) * F_Schlick(max(dot(V, Ht), 0.0), F0)) / (((4.0 * NdotV) * NdotLt) + 0.001));
var throatLight: vec3f = ((((vec3f(1.00, 0.44, 0.09) * 1.15) * throttle) * attenT) * (0.30 + (0.70 * coneT)));
col = (col + ((((albedo / PI) + (specT * 1.4)) * throatLight) * NdotLt));
var xClamped: f32 = clamp(p.x, (X_EXIT + 0.08), 1.75);
var pPlume: vec3f = vec3f(xClamped, Y_NOZZLE, 0.0);
var toP: vec3f = (pPlume - p);
var distP: f32 = length(toP);
var Lp: vec3f = (toP / max(distP, 0.001));
var NdotLp: f32 = max(dot(N, Lp), 0.0);
var attenP: f32 = (1.0 / (1.0 + ((0.75 * distP) * distP)));
var diamondWave: f32 = (0.5 + (0.5 * cos(((((xClamped - X_EXIT) * TAU) / 0.44) - PI))));
var plumeCol: vec3f = mix(vec3f(0.24, 0.40, 1.00), vec3f(1.00, 0.52, 0.16), vec3f((0.48 * diamondWave)));
var Hp: vec3f = normalize((V + Lp));
var specP: vec3f = (((D_GGX(max(dot(N, Hp), 0.0), (rough * rough)) * G_Smith(NdotV, NdotLp, rough)) * F_Schlick(max(dot(V, Hp), 0.0), F0)) / (((4.0 * NdotV) * NdotLp) + 0.001));
col = (col + (((((((albedo / PI) + (specP * 1.35)) * plumeCol) * 0.78) * throttle) * attenP) * NdotLp));
}
var distCam: f32 = length(p.xz);
var fog: f32 = (1.0 - exp((-pow((max((distCam - 5.2), 0.0) * 0.11), 1.6))));
var fogCol: vec3f = select(vec3f(0.0045, 0.0060, 0.0105), vec3f(0.08), (lightMode == 1));
col = mix(col, fogCol, vec3f(clamp(fog, 0.0, 0.90)));
return col;
}

fn shadeAircraft(_arg_p: vec3f, _arg_N: vec3f, _arg_V: vec3f, _arg_matId: f32, _arg_lightMode: i32, _arg_iris: f32) -> vec3f {
var p: vec3f = _arg_p;
var N: vec3f = _arg_N;
var V: vec3f = _arg_V;
var matId: f32 = _arg_matId;
var lightMode: i32 = _arg_lightMode;
var iris: f32 = _arg_iris;

var ao: f32 = calcAO(p, N);
var pn: vec3f = vec3f(p.x, (p.y - Y_NOZZLE), p.z);
var ang: f32 = atan2(pn.z, pn.y);
var NdotV: f32 = max(dot(N, V), 0.001);
var albedo: vec3f = vec3f(0.30, 0.33, 0.37);
var metallic: f32 = 0.0;
var rough: f32 = 0.44;
var emission: vec3f = vec3f(0.0);
var useAniso: bool = false;
if ((matId < 1.5)) {
useAniso = true;
metallic = 0.88;
var tAxial: f32 = clamp(((pn.x - (-1.42)) / (X_EXIT - (-1.42))), 0.0, 1.0);
var petalSector: f32 = (((ang + PI) - (TAU / 16.0)*floor((ang + PI)/(TAU / 16.0))) / (TAU / 16.0));
var petalId: f32 = floor(((ang + PI) / (TAU / 16.0)));
var petalRand: f32 = hash11(((petalId * 13.7) + 4.1));
var brush: f32 = fbm2(vec2f((pn.x * 3.8), (ang * 44.0)));
var patina: f32 = fbm2(vec2f(((pn.x * 8.0) + (petalRand * 5.0)), (ang * 10.0)));
var tiBase: vec3f = mix(vec3f(0.28, 0.26, 0.24), vec3f(0.46, 0.43, 0.39), vec3f(((brush * 0.65) + (petalRand * 0.35))));
var heatBand: f32 = (tAxial + ((patina - 0.5) * 0.16));
var oxStraw: vec3f = vec3f(0.58, 0.44, 0.24);
var oxBronze: vec3f = vec3f(0.44, 0.24, 0.16);
var oxViolet: vec3f = vec3f(0.24, 0.24, 0.42);
var tiTinted: vec3f = mix(tiBase, oxStraw, vec3f((smoothstep(0.22, 0.54, heatBand) * 0.48)));
tiTinted = mix(tiTinted, oxBronze, vec3f((smoothstep(0.52, 0.78, heatBand) * 0.52)));
tiTinted = mix(tiTinted, oxViolet, vec3f((smoothstep(0.72, 0.94, heatBand) * 0.42)));
var grooveDark: f32 = (smoothstep(0.0, 0.12, petalSector) * smoothstep(1.0, 0.88, petalSector));
var lipSoot: f32 = (smoothstep(0.82, 1.0, tAxial) * (0.50 + (0.50 * patina)));
albedo = ((tiTinted * mix(0.36, 1.0, grooveDark)) * (1.0 - (0.42 * lipSoot)));
var rivetBand: f32 = smoothstep(0.025, 0.008, abs((pn.x + 1.22)));
var rivetDot: f32 = smoothstep(0.18, 0.08, abs((fract((petalSector * 3.0)) - 0.5)));
albedo = (albedo * (1.0 - ((0.35 * rivetBand) * rivetDot)));
rough = clamp((((0.24 + (0.22 * patina)) + (0.18 * lipSoot)) - (0.06 * brush)), 0.16, 0.64);
var lipHot: f32 = (smoothstep((X_EXIT - 0.025), X_EXIT, pn.x) * smoothstep((-0.2), 0.6, N.x));
if ((lightMode != 1)) {
emission = (emission + (((vec3f(1.0, 0.44, 0.08) * lipHot) * 0.72) * mix(0.92, 1.15, iris)));
}
} else {
if ((matId < 2.5)) {
metallic = 0.60;
rough = 0.40;
albedo = vec3f(0.20, 0.15, 0.12);
var depth: f32 = clamp(((X_EXIT - pn.x) / 0.95), 0.0, 1.0);
var corrug: f32 = (0.5 + (0.5 * sin((ang * 32.0))));
var linerRings: f32 = (0.5 + (0.5 * sin((pn.x * 38.0))));
var flicker: f32 = (0.95 + (0.05 * sin((((u.time * 27.0) + (pn.x * 10.0)) + (ang * 3.0)))));
var colLip: vec3f = vec3f(0.95, 0.36, 0.04);
var colMid: vec3f = vec3f(1.00, 0.64, 0.14);
var colDeep: vec3f = vec3f(1.00, 0.90, 0.56);
var glowCol: vec3f = mix(colLip, colMid, vec3f(smoothstep(0.0, 0.48, depth)));
glowCol = mix(glowCol, colDeep, vec3f(smoothstep(0.45, 0.92, depth)));
var lipBlue: f32 = smoothstep(0.14, 0.0, depth);
glowCol = mix(glowCol, vec3f(0.55, 0.65, 1.00), vec3f((lipBlue * 0.24)));
var ribMod: f32 = (0.74 + (0.26 * corrug));
var ringMod: f32 = (0.86 + (0.14 * linerRings));
var intensity: f32 = ((((mix(0.95, 2.25, pow(depth, 0.75)) * ribMod) * ringMod) * flicker) * mix(0.95, 1.16, iris));
if ((lightMode == 1)) {
emission = vec3f((0.20 + ((0.22 * depth) * ribMod)));
albedo = vec3f(0.32);
} else {
emission = (glowCol * intensity);
}
} else {
metallic = 0.20;
var panelNoise: f32 = fbm2(((p.xy * 4.5) + (p.z * 2.5)));
var micro: f32 = vnoise2((p.xy * 32.0));
var seamX: f32 = smoothstep(0.010, 0.0025, abs((fract(((p.x * 1.9) + 0.1)) - 0.5)));
var seamY: f32 = smoothstep(0.010, 0.0025, abs((fract((p.y * 2.4)) - 0.5)));
var seam: f32 = max(seamX, seamY);
var paintBase: vec3f = mix(vec3f(0.28, 0.31, 0.35), vec3f(0.36, 0.39, 0.44), vec3f(panelNoise));
paintBase = (paintBase * ((0.94 + (0.10 * micro)) * (1.0 - (0.42 * seam))));
albedo = paintBase;
rough = clamp(((0.38 + (0.14 * panelNoise)) + (0.15 * seam)), 0.24, 0.64);
}
}
if ((lightMode == 1)) {
var lumA: f32 = dot(albedo, vec3f(0.2126, 0.7152, 0.0722));
albedo = vec3f((lumA * 1.15));
}
var F0: vec3f = mix(vec3f(0.04), albedo, vec3f(metallic));
var col: vec3f = vec3f(0.0);
var T: vec3f = normalize((vec3f(1.0, 0.0, 0.0) - (N * N.x)));
var B: vec3f = normalize(cross(N, T));
var Lkey: vec3f = normalize(vec3f((-0.25), 0.80, 0.54));
var keyCol: vec3f = vec3f(0.46, 0.52, 0.64);
if ((lightMode == 1)) {
Lkey = normalize(vec3f(0.35, 0.78, 0.52));
keyCol = vec3f(1.25);
} else {
if ((lightMode == 2)) {
Lkey = normalize(vec3f((-0.85), 0.25, 0.46));
keyCol = vec3f(1.40, 1.25, 1.05);
} else {
if ((lightMode == 3)) {
Lkey = normalize(vec3f(0.55, 0.42, (-0.72)));
keyCol = vec3f(1.35, 1.50, 1.85);
}
}
}
{
var NdotL: f32 = max(dot(N, Lkey), 0.0);
var sh: f32 = calcSoftShadow((p + (N * 0.012)), Lkey, 0.03, 3.0, 6.0);
var H: vec3f = normalize((V + Lkey));
var F: vec3f = F_Schlick(max(dot(V, H), 0.0), F0);
var D: f32 = select(D_GGX(max(dot(N, H), 0.0), (rough * rough)), D_GGX_Aniso(max(dot(N, H), 0.0), dot(T, H), dot(B, H), ((rough * rough) * 0.52), ((rough * rough) * 1.65)), useAniso);
var G: f32 = G_Smith(NdotV, NdotL, rough);
var spec: vec3f = (((D * G) * F) / (((4.0 * NdotV) * NdotL) + 0.001));
var diff: vec3f = ((((1.0 - F) * (1.0 - metallic)) * albedo) / PI);
col = (col + ((((diff + spec) * keyCol) * NdotL) * sh));
}
{
var Lfill: vec3f = normalize(vec3f((-0.55), 0.22, 0.80));
var fillCol: vec3f = select(vec3f(0.11, 0.14, 0.22), vec3f(0.42), (lightMode == 1));
if ((lightMode == 3)) {
fillCol = vec3f(0.05, 0.07, 0.12);
}
var NdotL: f32 = max(dot(N, Lfill), 0.0);
var H: vec3f = normalize((V + Lfill));
var F: vec3f = F_Schlick(max(dot(V, H), 0.0), F0);
var D: f32 = D_GGX(max(dot(N, H), 0.0), (rough * rough));
var G: f32 = G_Smith(NdotV, NdotL, rough);
var spec: vec3f = (((D * G) * F) / (((4.0 * NdotV) * NdotL) + 0.001));
var diff: vec3f = ((((1.0 - F) * (1.0 - metallic)) * albedo) / PI);
col = (col + ((((diff + spec) * fillCol) * NdotL) * ao));
}
if ((lightMode != 1)) {
var flicker: f32 = (0.96 + (0.04 * sin((u.time * 23.0))));
var throttle: f32 = (mix(0.95, 1.15, iris) * flicker);
var pBurn: vec3f = vec3f((X_EXIT + 0.14), Y_NOZZLE, 0.0);
var toBurn: vec3f = (pBurn - p);
var dB: f32 = length(toBurn);
var Lb: vec3f = (toBurn / max(dB, 0.001));
var NdotLb: f32 = max(dot(N, Lb), 0.0);
var attenB: f32 = (1.0 / (1.0 + ((1.10 * dB) * dB)));
var Hb: vec3f = normalize((V + Lb));
var Fb: vec3f = F_Schlick(max(dot(V, Hb), 0.0), F0);
var Db: f32 = D_GGX(max(dot(N, Hb), 0.0), (rough * rough));
var Gb: f32 = G_Smith(NdotV, NdotLb, rough);
var specB: vec3f = (((Db * Gb) * Fb) / (((4.0 * NdotV) * NdotLb) + 0.001));
var diffB: vec3f = ((((1.0 - Fb) * (1.0 - metallic)) * albedo) / PI);
col = (col + ((((((diffB + (specB * 1.2)) * vec3f(1.00, 0.45, 0.08)) * 1.85) * throttle) * attenB) * NdotLb));
var pJet: vec3f = vec3f((X_EXIT + 0.72), Y_NOZZLE, 0.0);
var toJet: vec3f = (pJet - p);
var dJ: f32 = length(toJet);
var Lj: vec3f = (toJet / max(dJ, 0.001));
var NdotLj: f32 = max(dot(N, Lj), 0.0);
var attenJ: f32 = (1.0 / (1.0 + ((0.75 * dJ) * dJ)));
var Hj: vec3f = normalize((V + Lj));
var Fj: vec3f = F_Schlick(max(dot(V, Hj), 0.0), F0);
var Dj: f32 = D_GGX(max(dot(N, Hj), 0.0), (rough * rough));
var Gj: f32 = G_Smith(NdotV, NdotLj, rough);
var specJ: vec3f = (((Dj * Gj) * Fj) / (((4.0 * NdotV) * NdotLj) + 0.001));
var diffJ: vec3f = ((((1.0 - Fj) * (1.0 - metallic)) * albedo) / PI);
col = (col + ((((((diffJ + (specJ * 1.3)) * vec3f(0.32, 0.48, 1.00)) * 1.35) * throttle) * attenJ) * NdotLj));
}
var R: vec3f = reflect((-V), N);
var fres: f32 = pow((1.0 - NdotV), 5.0);
var envSky: vec3f = mix(vec3f(0.015, 0.022, 0.038), vec3f(0.075, 0.105, 0.165), vec3f(smoothstep((-0.2), 0.7, R.y)));
if ((lightMode == 1)) {
envSky = vec3f(mix(0.14, 0.34, smoothstep((-0.2), 0.8, R.y)));
} else {
if ((lightMode == 3)) {
envSky = (envSky + ((vec3f(0.30, 0.40, 0.62) * fres) * 1.6));
}
}
var envGround: vec3f = select(vec3f(0.045, 0.034, 0.028), vec3f(0.10), (lightMode == 1));
var envCol: vec3f = mix(envGround, envSky, vec3f(smoothstep((-0.15), 0.15, R.y)));
col = (col + (((envCol * mix(F0, vec3f(1.0), vec3f((fres * (1.0 - rough))))) * (1.0 - (rough * 0.65))) * ao));
col = (col + (((albedo * (1.0 - metallic)) * select(vec3f(0.024, 0.030, 0.046), vec3f(0.14), (lightMode == 1))) * ao));
col = (col + emission);
return col;
}

fn acesFilm(_arg_x: vec3f) -> vec3f {
var x: vec3f = _arg_x;

let a: f32 = 2.51;
let b: f32 = 0.03;
let c: f32 = 2.43;
let d: f32 = 0.59;
let e: f32 = 0.14;
return clamp(((x * ((a * x) + b)) / ((x * ((c * x) + d)) + e)), vec3f(0.0), vec3f(1.0));
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
gFragCoord = vec2f(frag_coord.x, u.res.y - frag_coord.y);
var fragColor: vec4f = vec4f(0.0);
{
var fragCoord: vec2f = gFragCoord;
var uv: vec2f = ((fragCoord - (0.5 * u.res)) / min(u.res.x, u.res.y));
var iris: f32 = clamp(u.open, 0.0, 1.0);
var isGray: bool = (u.light_mode == 1);
var camPos: vec3f;
var camTarget: vec3f;
var focalLen: f32;
if ((u.cam_mode == 1)) {
camPos = vec3f(0.42, 0.06, 2.28);
camTarget = vec3f((-0.26), 0.05, 0.0);
focalLen = 2.15;
} else {
camPos = vec3f(1.15, (-0.02), 5.20);
camTarget = vec3f(0.18, (-0.14), 0.0);
focalLen = 1.88;
}
var cw: vec3f = normalize((camTarget - camPos));
var cu: vec3f = normalize(cross(cw, vec3f(0.0, 1.0, 0.0)));
var cv: vec3f = cross(cu, cw);
var rd: vec3f = normalize((((uv.x * cu) + (uv.y * cv)) + (focalLen * cw)));
var tHit: f32 = 1e5;
var matHit: f32 = 0.0;
{
var t: f32 = 0.05;
for (var i: i32 = 0; (i < 96); i = i + 1) {
var p: vec3f = (camPos + (rd * t));
var h: vec2f = mapScene(p);
if ((h.x < 0.0009)) {
tHit = t;
matHit = h.y;
break;
}
t = (t + h.x);
if ((t > 16.0)) {
break;
}
}
}
var tGround: f32 = 1e5;
if ((rd.y < (-0.0005))) {
var tg: f32 = ((Y_GROUND - camPos.y) / rd.y);
if (((tg > 0.05) && (tg < 48.0))) {
tGround = tg;
}
}
var tScene: f32 = min(tHit, tGround);
var bounds: vec2f = intersectPlumeBounds(camPos, rd);
var heatShimmer: vec2f = vec2f(0.0);
if (((bounds.x < bounds.y) && (bounds.x < tScene))) {
var tMid: f32 = (0.5 * (bounds.x + min(bounds.y, tScene)));
var pMid: vec3f = (camPos + (rd * tMid));
var dxM: f32 = (pMid.x - X_EXIT);
if (((dxM > (-0.04)) && (dxM < 2.4))) {
var rM: f32 = length(vec2f((pMid.y - Y_NOZZLE), pMid.z));
var shimmerEnv: f32 = ((exp((-pow((rM / 0.52), 2.0))) * smoothstep(0.0, 0.2, dxM)) * smoothstep(2.4, 0.8, dxM));
var sx: f32 = (vnoise2(vec2f(((pMid.x * 9.0) - (u.time * 24.0)), (pMid.y * 12.0))) - 0.5);
var sy: f32 = (vnoise2(vec2f((((pMid.x * 9.0) - (u.time * 24.0)) + 13.7), ((pMid.y * 12.0) + 5.3))) - 0.5);
heatShimmer = ((vec2f(sx, sy) * 0.014) * shimmerEnv);
}
}
var col: vec3f = vec3f(0.0);
if (((tHit < tGround) && (tHit < 16.0))) {
var p: vec3f = (camPos + (rd * tHit));
var N: vec3f = calcNormal(p);
col = shadeAircraft(p, N, (-rd), matHit, u.light_mode, iris);
} else {
if ((tGround < 48.0)) {
var p: vec3f = (camPos + (rd * tGround));
col = shadeTarmac(p, (-rd), u.light_mode, iris);
} else {
col = renderBackground(rd, heatShimmer, u.light_mode);
}
}
if (((bounds.x < bounds.y) && (bounds.x < tScene))) {
var tStart: f32 = bounds.x;
var tEnd: f32 = min(bounds.y, tScene);
let STEPS: i32 = 56;
var dt: f32 = ((tEnd - tStart) / f32(STEPS));
var dither: f32 = hash12((fragCoord + (fract((u.time * 17.3)) * 100.0)));
var t: f32 = (tStart + (dt * dither));
var accumEmit: vec3f = vec3f(0.0);
var transmittance: f32 = 1.0;
for (var i: i32 = 0; (i < STEPS); i = i + 1) {
var p: vec3f = (camPos + (rd * t));
var emit: vec3f;
var sigma: f32;
sampleAfterburnerVolume(p, u.time, iris, isGray, &emit, &sigma);
if (((sigma > 1e-4) || (dot(emit, emit) > 1e-6))) {
var stepAtten: f32 = exp(((-sigma) * dt));
accumEmit = (accumEmit + ((transmittance * emit) * dt));
transmittance = (transmittance * stepAtten);
if ((transmittance < 0.02)) {
break;
}
}
t = (t + dt);
}
col = ((col * transmittance) + accumEmit);
}
var exposure: f32 = select(0.96, 1.05, isGray);
col = acesFilm((col * exposure));
col = (col / (1.0 + (0.022 * col)));
col = max(col, vec3f(0.0008));
col = pow(clamp(col, vec3f(0.0), vec3f(1.0)), vec3f((1.0 / 2.2)));
if (isGray) {
var g: f32 = dot(col, vec3f(0.2126, 0.7152, 0.0722));
col = vec3f(g);
}
fragColor = vec4f(col, 1.0);
}
return fragColor;
}
