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
const PCB_HALF: vec3f = vec3f(1.16, 0.055, 0.80);
const PCB_TOP: f32 = 0.11;
fn hash21(p_in: vec2f) -> f32 {
    var p: vec2f = p_in;
p = fract((p * vec2f(123.34, 456.21)));
p = p + (dot(p, (p + vec2f(45.32))));
return fract((p.x * p.y));
}
fn noise2(p_in: vec2f) -> f32 {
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
fn fbm2(p_in: vec2f) -> f32 {
    var p: vec2f = p_in;
var v: f32 = 0.0;
var a: f32 = 0.5;
var m: mat2x2f = mat2x2f(0.8, 0.6, (-0.6), 0.8);
for (var i: i32 = 0; (i < 4); i = i + 1) {
v = v + ((a * noise2(p)));
p = (((m * p) * vec2f(2.03)) + vec2f(17.1, 31.7));
a = a * (0.5);
}
return v;
}
fn sdBox2(p_in: vec2f, b_in: vec2f) -> f32 {
    var p: vec2f = p_in;
    var b: vec2f = b_in;
var d: vec2f = (abs(p) - b);
return (length(max(d, vec2f(0.0))) + min(max(d.x, d.y), 0.0));
}
fn sdRoundBox2(p_in: vec2f, b_in: vec2f, r_in: f32) -> f32 {
    var p: vec2f = p_in;
    var b: vec2f = b_in;
    var r: f32 = r_in;
return (sdBox2(p, (b - vec2f(r))) - r);
}
fn sdBox3(p_in: vec3f, b_in: vec3f) -> f32 {
    var p: vec3f = p_in;
    var b: vec3f = b_in;
var q: vec3f = (abs(p) - b);
return (length(max(q, vec3f(0.0))) + min(max(q.x, max(q.y, q.z)), 0.0));
}
fn sdSegment(p_in: vec2f, a_in: vec2f, b_in: vec2f) -> f32 {
    var p: vec2f = p_in;
    var a: vec2f = a_in;
    var b: vec2f = b_in;
var pa: vec2f = (p - a);
var ba: vec2f = (b - a);
var h: f32 = clamp((dot(pa, ba) / dot(ba, ba)), 0.0, 1.0);
return length((pa - (ba * vec2f(h))));
}
fn sdChamferBox3(p_in: vec3f, b_in: vec3f, ch_in: f32, r_in: f32) -> f32 {
    var p: vec3f = p_in;
    var b: vec3f = b_in;
    var ch: f32 = ch_in;
    var r: f32 = r_in;
var q: vec3f = (abs(p) - ((b - vec3f(r))));
var dBox: f32 = ((length(max(q, vec3f(0.0))) + min(max(q.x, max(q.y, q.z)), 0.0)) - r);
var dEdgeXZ: f32 = max((abs(p.x) - b.x), (abs(p.z) - b.z));
var dBevel: f32 = (((((dEdgeXZ + abs(p.y)) - b.y) + ch)) * 0.70710678);
return max(dBox, dBevel);
}
fn getPeelSignedDist(q_in: vec2f) -> f32 {
    var q: vec2f = q_in;
var openAmt: f32 = clamp(uOpen, 0.0, 1.0);
if ((openAmt <= 0.001)) {
return (-10.0);
}
var peelX: f32 = mix(1.24, (-0.02), smoothstep(0.0, 1.0, openAmt));
var wave: f32 = ((0.018 * sin(((q.y * 9.0) + 0.6))) + (0.009 * sin(((q.y * 23.0) - 1.1))));
var edge: f32 = ((peelX + (q.y * 0.14)) + wave);
return (q.x - edge);
}
fn mountingHoleData(q_in: vec2f) -> vec2f {
    var q: vec2f = q_in;
var m: vec2f = (abs(q) - vec2f(0.98, 0.63));
var d: f32 = length(m);
return vec2f((d - 0.068), (d - 0.118));
}
const QFN_C: vec2f = vec2f((-0.32), (-0.03));
const QFN_H: vec2f = vec2f(0.22, 0.22);
const QFP_C: vec2f = vec2f(0.46, 0.04);
fn sdQFNPads(q_in: vec2f) -> f32 {
    var q: vec2f = q_in;
var p: vec2f = (q - QFN_C);
var ap: vec2f = abs(p);
var pitch: f32 = 0.046;
var idxX: f32 = clamp(round((p.x / pitch)), (-3.5), 3.5);
var gx: f32 = (p.x - ((clamp((floor((p.x / pitch)) + 0.5), (-3.5), 3.5)) * pitch));
var dTB: f32 = sdRoundBox2(vec2f(gx, (ap.y - 0.242)), vec2f(0.012, 0.036), 0.003);
var gz: f32 = (p.y - ((clamp((floor((p.y / pitch)) + 0.5), (-3.5), 3.5)) * pitch));
var dLR: f32 = sdRoundBox2(vec2f((ap.x - 0.242), gz), vec2f(0.036, 0.012), 0.003);
return min(dTB, dLR);
}
fn sdQFPPads(q_in: vec2f) -> f32 {
    var q: vec2f = q_in;
var p: vec2f = (q - QFP_C);
var ap: vec2f = abs(p);
var pitch: f32 = 0.040;
var gx: f32 = (p.x - ((clamp((floor((p.x / pitch)) + 0.5), (-4.5), 4.5)) * pitch));
var dTB: f32 = sdRoundBox2(vec2f(gx, (ap.y - 0.268)), vec2f(0.010, 0.042), 0.003);
var gz: f32 = (p.y - ((clamp((floor((p.y / pitch)) + 0.5), (-4.5), 4.5)) * pitch));
var dLR: f32 = sdRoundBox2(vec2f((ap.x - 0.268), gz), vec2f(0.042, 0.010), 0.003);
var dTherm: f32 = sdRoundBox2(p, vec2f(0.145, 0.145), 0.012);
return min(min(dTB, dLR), dTherm);
}
fn sdPassivePads(q_in: vec2f) -> f32 {
    var q: vec2f = q_in;
var d: f32 = 1e5;
for (var i: i32 = 0; (i < 3); i = i + 1) {
var c: vec2f = vec2f((-0.74), ((-0.22) + (f32(i) * 0.18)));
var p: vec2f = (q - c);
var pair: f32 = sdRoundBox2(vec2f((abs(p.x) - 0.034), p.y), vec2f(0.022, 0.028), 0.004);
d = min(d, pair);
}
for (var i: i32 = 0; (i < 2); i = i + 1) {
var c: vec2f = vec2f((0.46 + (f32(i) * 0.14)), (-0.46));
var p: vec2f = (q - c);
var pair: f32 = sdRoundBox2(vec2f(p.x, (abs(p.y) - 0.032)), vec2f(0.026, 0.020), 0.004);
d = min(d, pair);
}
return d;
}
fn viaData(q_in: vec2f) -> vec2f {
    var q: vec2f = q_in;
var dMin: f32 = 1e5;
var qp: vec2f = (q - QFP_C);
var qg: vec2f = (qp - (clamp(round((qp / vec2f(0.075))), vec2f((-1.0)), vec2f(1.0)) * vec2f(0.075)));
dMin = min(dMin, length(qg));
var v0: vec2f = vec2f(0.08, (-0.44));
var v1: vec2f = vec2f(0.16, (-0.44));
var v2: vec2f = vec2f(0.24, (-0.44));
var v3: vec2f = vec2f(0.04, 0.44);
var v4: vec2f = vec2f(0.13, 0.44);
var v5: vec2f = vec2f(0.22, 0.44);
var v6: vec2f = vec2f(0.31, 0.44);
var v7: vec2f = vec2f((-0.62), 0.42);
var v8: vec2f = vec2f((-0.52), 0.42);
var v9: vec2f = vec2f((-0.82), (-0.42));
dMin = min(dMin, length((q - v0)));
dMin = min(dMin, length((q - v1)));
dMin = min(dMin, length((q - v2)));
dMin = min(dMin, length((q - v3)));
dMin = min(dMin, length((q - v4)));
dMin = min(dMin, length((q - v5)));
dMin = min(dMin, length((q - v6)));
dMin = min(dMin, length((q - v7)));
dMin = min(dMin, length((q - v8)));
dMin = min(dMin, length((q - v9)));
var fx: f32 = (q.x - (clamp(round((q.x / 0.14)), (-5.0), 5.0) * 0.14));
var dFenceTB: f32 = length(vec2f(fx, (abs(q.y) - 0.69)));
dMin = min(dMin, dFenceTB);
var fz: f32 = (q.y - (clamp(round((q.y / 0.14)), (-3.0), 3.0) * 0.14));
var dFenceR: f32 = length(vec2f((q.x - 1.03), fz));
dMin = min(dMin, dFenceR);
return vec2f((dMin - 0.013), (dMin - 0.029));
}
fn fiducialData(q_in: vec2f) -> vec2f {
    var q: vec2f = q_in;
var d1: f32 = length((q - vec2f((-0.84), 0.46)));
var d2: f32 = length((q - vec2f(0.84, (-0.46))));
var d: f32 = min(d1, d2);
return vec2f((d - 0.026), (d - 0.056));
}
fn sdCopperTraces(q_in: vec2f) -> f32 {
    var q: vec2f = q_in;
var d: f32 = 1e5;
var wDiff: f32 = 0.0085;
var wPwr: f32 = 0.016;
for (var i: i32 = 0; (i < 2); i = i + 1) {
var o: f32 = (f32(i) * 0.030);
var p0: vec2f = vec2f((-0.07), ((-0.14) + o));
var p1: vec2f = vec2f(0.01, ((-0.14) + o));
var p2: vec2f = vec2f(0.09, ((-0.06) + o));
var p3: vec2f = vec2f(0.19, ((-0.06) + o));
d = min(d, (sdSegment(q, p0, p1) - wDiff));
d = min(d, (sdSegment(q, p1, p2) - wDiff));
d = min(d, (sdSegment(q, p2, p3) - wDiff));
}
for (var i: i32 = 0; (i < 2); i = i + 1) {
var o: f32 = (f32(i) * 0.030);
var p0: vec2f = vec2f((-0.07), (0.04 + o));
var p1: vec2f = vec2f((-0.01), (0.04 + o));
var p2: vec2f = vec2f(0.04, (0.09 + o));
var p3: vec2f = vec2f(0.09, (0.09 + o));
var p4: vec2f = vec2f(0.14, (0.04 + o));
var p5: vec2f = vec2f(0.19, (0.04 + o));
d = min(d, (sdSegment(q, p0, p1) - wDiff));
d = min(d, (sdSegment(q, p1, p2) - wDiff));
d = min(d, (sdSegment(q, p2, p3) - wDiff));
d = min(d, (sdSegment(q, p3, p4) - wDiff));
d = min(d, (sdSegment(q, p4, p5) - wDiff));
}
for (var i: i32 = 0; (i < 2); i = i + 1) {
var o: f32 = (f32(i) * 0.030);
var p0: vec2f = vec2f((-0.07), (0.14 + o));
var p1: vec2f = vec2f(0.03, (0.14 + o));
var p2: vec2f = vec2f(0.11, (0.22 + o));
var p3: vec2f = vec2f(0.19, (0.22 + o));
d = min(d, (sdSegment(q, p0, p1) - wDiff));
d = min(d, (sdSegment(q, p1, p2) - wDiff));
d = min(d, (sdSegment(q, p2, p3) - wDiff));
}
for (var i: i32 = 0; (i < 3); i = i + 1) {
var fi: f32 = f32(i);
var x0: f32 = ((-0.22) + (fi * 0.046));
var p0: vec2f = vec2f(x0, (-0.28));
var p1: vec2f = vec2f(x0, ((-0.35) - (fi * 0.02)));
var p2: vec2f = vec2f((0.08 + (fi * 0.08)), (-0.44));
var dy: f32 = abs((p2.y - p1.y));
var elbow: vec2f = vec2f((p1.x + dy), p2.y);
d = min(d, (sdSegment(q, p0, p1) - wDiff));
d = min(d, (sdSegment(q, p1, elbow) - wDiff));
d = min(d, (sdSegment(q, elbow, p2) - wDiff));
}
for (var i: i32 = 0; (i < 2); i = i + 1) {
var fi: f32 = f32(i);
var p0: vec2f = vec2f((0.46 + (fi * 0.14)), (-0.24));
var p1: vec2f = vec2f((0.46 + (fi * 0.14)), (-0.43));
d = min(d, (sdSegment(q, p0, p1) - wDiff));
}
for (var i: i32 = 0; (i < 4); i = i + 1) {
var fi: f32 = f32(i);
var z0: f32 = ((-0.10) + (fi * 0.065));
var p0: vec2f = vec2f(0.74, z0);
var p1: vec2f = vec2f(0.81, z0);
var p2: vec2f = vec2f(0.89, (z0 + 0.08));
var p3: vec2f = vec2f(0.96, (z0 + 0.08));
d = min(d, (sdSegment(q, p0, p1) - wDiff));
d = min(d, (sdSegment(q, p1, p2) - wDiff));
d = min(d, (sdSegment(q, p2, p3) - wDiff));
}
for (var i: i32 = 0; (i < 4); i = i + 1) {
var fi: f32 = f32(i);
var x0: f32 = ((-0.27) + (fi * 0.046));
var p0: vec2f = vec2f(x0, 0.22);
var p1: vec2f = vec2f(x0, (0.28 + (fi * 0.015)));
var p3: vec2f = vec2f((0.04 + (fi * 0.09)), 0.44);
var dy: f32 = abs((p3.y - p1.y));
var p2: vec2f = vec2f((p1.x + dy), p3.y);
d = min(d, (sdSegment(q, p0, p1) - wDiff));
d = min(d, (sdSegment(q, p1, p2) - wDiff));
d = min(d, (sdSegment(q, p2, p3) - wDiff));
}
for (var i: i32 = 0; (i < 3); i = i + 1) {
var z0: f32 = ((-0.22) + (f32(i) * 0.18));
var p0: vec2f = vec2f((-0.56), z0);
var p1: vec2f = vec2f((-0.70), z0);
d = min(d, (sdSegment(q, p0, p1) - wPwr));
}
d = min(d, (sdSegment(q, vec2f((-0.78), (-0.22)), vec2f((-0.82), (-0.26))) - wPwr));
d = min(d, (sdSegment(q, vec2f((-0.82), (-0.26)), vec2f((-0.82), (-0.42))) - wPwr));
d = min(d, (sdSegment(q, vec2f((-0.78), 0.14), vec2f((-0.62), 0.30)) - wPwr));
d = min(d, (sdSegment(q, vec2f((-0.62), 0.30), vec2f((-0.62), 0.42)) - wPwr));
for (var i: i32 = 0; (i < 3); i = i + 1) {
var fi: f32 = f32(i);
var x0: f32 = (0.38 + (fi * 0.08));
var p0: vec2f = vec2f(x0, 0.31);
var p1: vec2f = vec2f(x0, 0.44);
var p2: vec2f = vec2f((x0 + 0.09), 0.53);
var p3: vec2f = vec2f((x0 + 0.24), 0.53);
d = min(d, (sdSegment(q, p0, p1) - wDiff));
d = min(d, (sdSegment(q, p1, p2) - wDiff));
d = min(d, (sdSegment(q, p2, p3) - wDiff));
}
return d;
}
fn sdSilkscreen(q_in: vec2f) -> f32 {
    var q: vec2f = q_in;
var d: f32 = 1e5;
var w: f32 = 0.0055;
var pQFN: vec2f = abs((q - QFN_C));
var dQFNBox: f32 = (abs(sdBox2(pQFN, vec2f(0.30, 0.30))) - w);
var qfnCornerCut: f32 = min((pQFN.x - 0.18), (pQFN.y - 0.18));
d = min(d, max(dQFNBox, (-qfnCornerCut)));
d = min(d, (length((((q - QFN_C)) - vec2f((-0.33), (-0.33)))) - 0.015));
var pQFP: vec2f = abs((q - QFP_C));
var dQFPBox: f32 = (abs(sdBox2(pQFP, vec2f(0.33, 0.33))) - w);
var qfpCornerCut: f32 = min((pQFP.x - 0.20), (pQFP.y - 0.20));
d = min(d, max(dQFPBox, (-qfpCornerCut)));
d = min(d, (length((((q - QFP_C)) - vec2f((-0.35), (-0.35)))) - 0.015));
var f1: vec2f = (q - vec2f((-0.84), 0.46));
var f2: vec2f = (q - vec2f(0.84, (-0.46)));
for (var i: i32 = 0; (i < 2); i = i + 1) {
var fp: vec2f = select(f2, f1, ((i == 0)));
var ring: f32 = (abs((length(fp) - 0.068)) - 0.0045);
var tickH: f32 = (sdSegment(abs(fp), vec2f(0.062, 0.0), vec2f(0.090, 0.0)) - 0.004);
var tickV: f32 = (sdSegment(abs(fp), vec2f(0.0, 0.062), vec2f(0.0, 0.090)) - 0.004);
d = min(d, min(ring, min(tickH, tickV)));
}
var u1: vec2f = (q - vec2f((-0.44), (-0.39)));
d = min(d, (sdSegment(u1, vec2f(0.0, (-0.025)), vec2f(0.0, 0.020)) - 0.0045));
d = min(d, (sdSegment(u1, vec2f(0.0, 0.020), vec2f(0.028, 0.020)) - 0.0045));
d = min(d, (sdSegment(u1, vec2f(0.028, 0.020), vec2f(0.028, (-0.025))) - 0.0045));
d = min(d, (sdSegment(u1, vec2f(0.056, (-0.025)), vec2f(0.056, 0.020)) - 0.0045));
d = min(d, (sdSegment(u1, vec2f(0.046, (-0.015)), vec2f(0.056, (-0.025))) - 0.0045));
d = min(d, (sdSegment(u1, vec2f(0.044, 0.020), vec2f(0.068, 0.020)) - 0.0045));
var u2: vec2f = (q - vec2f(0.24, (-0.39)));
d = min(d, (sdSegment(u2, vec2f(0.0, (-0.025)), vec2f(0.0, 0.020)) - 0.0045));
d = min(d, (sdSegment(u2, vec2f(0.0, 0.020), vec2f(0.028, 0.020)) - 0.0045));
d = min(d, (sdSegment(u2, vec2f(0.028, 0.020), vec2f(0.028, (-0.025))) - 0.0045));
d = min(d, (sdSegment(u2, vec2f(0.044, (-0.025)), vec2f(0.072, (-0.025))) - 0.0045));
d = min(d, (sdSegment(u2, vec2f(0.072, (-0.025)), vec2f(0.072, (-0.002))) - 0.0045));
d = min(d, (sdSegment(u2, vec2f(0.072, (-0.002)), vec2f(0.044, (-0.002))) - 0.0045));
d = min(d, (sdSegment(u2, vec2f(0.044, (-0.002)), vec2f(0.044, 0.020)) - 0.0045));
d = min(d, (sdSegment(u2, vec2f(0.044, 0.020), vec2f(0.072, 0.020)) - 0.0045));
var borderLine: f32 = (sdSegment(q, vec2f((-1.05), (-0.46)), vec2f((-1.05), 0.46)) - 0.0038);
d = min(d, borderLine);
return d;
}
fn mapHero(p_in: vec3f) -> f32 {
    var p: vec3f = p_in;
var pBoard: vec3f = (p - vec3f(0.0, PCB_HALF.y, 0.0));
var dBoard: f32 = sdChamferBox3(pBoard, PCB_HALF, 0.011, 0.032);
var mHole: vec2f = mountingHoleData(p.xz);
dBoard = max(dBoard, (-mHole.x));
if (((((p.y > 0.06) && (p.y < 0.22)) && (abs(p.x) < 1.20)) && (abs(p.z) < 0.84))) {
var q: vec2f = p.xz;
var dTraces: f32 = sdCopperTraces(q);
var dPads: f32 = min(min(sdQFNPads(q), sdQFPPads(q)), sdPassivePads(q));
var vData: vec2f = viaData(q);
var fData: vec2f = fiducialData(q);
var dGold: f32 = min(min(dPads, min(vData.y, fData.x)), mHole.y);
var traceMask: f32 = smoothstep(0.005, (-0.003), dTraces);
var goldMask: f32 = smoothstep(0.004, (-0.003), dGold);
var peelSD: f32 = getPeelSignedDist(q);
var maskPresent: f32 = smoothstep(0.006, (-0.004), peelSD);
var peelActive: f32 = smoothstep(0.01, 0.05, uOpen);
var peelLip: f32 = ((peelActive * exp((-pow((((peelSD + 0.005)) * 90.0), 2.0)))) * 0.0045);
var topRelief: f32 = ((((traceMask * 0.0065) + (goldMask * 0.0045)) + (maskPresent * 0.0028)) + peelLip);
var topGate: f32 = (smoothstep(0.08, 0.105, p.y) * smoothstep(0.02, (-0.02), max((abs(q.x) - 1.12), (abs(q.y) - 0.76))));
dBoard = dBoard - (((topRelief * topGate) * 0.72));
var dViaHole: f32 = max((-vData.x), (0.075 - p.y));
dBoard = max(dBoard, dViaHole);
}
var pQFN: vec3f = (p - vec3f(QFN_C.x, (PCB_TOP + 0.032), QFN_C.y));
var dQFN: f32 = sdChamferBox3(pQFN, vec3f(QFN_H.x, 0.032, QFN_H.y), 0.008, 0.006);
var pDimple: vec3f = (p - vec3f((QFN_C.x - 0.155), (PCB_TOP + 0.068), (QFN_C.y - 0.155)));
var dDimple: f32 = (length(pDimple) - 0.022);
dQFN = max(dQFN, (-dDimple));
return min(dBoard, dQFN);
}
fn mapScene(p_in: vec3f) -> f32 {
    var p: vec3f = p_in;
return min(p.y, mapHero(p));
}
fn calcNormalHero(p_in: vec3f) -> vec3f {
    var p: vec3f = p_in;
let h: f32 = 0.0005;
let k: vec2f = vec2f(1.0, (-1.0));
return normalize(((((k.xyy * vec3f(mapHero((p + (k.xyy * vec3f(h)))))) + (k.yyx * vec3f(mapHero((p + (k.yyx * vec3f(h))))))) + (k.yxy * vec3f(mapHero((p + (k.yxy * vec3f(h))))))) + (k.xxx * vec3f(mapHero((p + (k.xxx * vec3f(h))))))));
}
fn softShadow(ro_in: vec3f, rd_in: vec3f, k_in: f32) -> f32 {
    var ro: vec3f = ro_in;
    var rd: vec3f = rd_in;
    var k: f32 = k_in;
var res: f32 = 1.0;
var t: f32 = 0.025;
for (var i: i32 = 0; (i < 48); i = i + 1) {
var h: f32 = mapHero((ro + (rd * vec3f(t))));
if ((h < 0.0005)) {
return 0.0;
}
res = min(res, ((k * h) / t));
t = t + (max(h, 0.015));
if ((t > 7.5)) {
break;
}
}
return clamp(res, 0.0, 1.0);
}
fn calcAO(pos_in: vec3f, nor_in: vec3f) -> f32 {
    var pos: vec3f = pos_in;
    var nor: vec3f = nor_in;
var occ: f32 = 0.0;
var sca: f32 = 1.0;
for (var i: i32 = 0; (i < 5); i = i + 1) {
var h: f32 = (0.015 + (0.038 * f32(i)));
var d: f32 = mapScene((pos + (vec3f(h) * nor)));
occ = occ + ((((h - d)) * sca));
sca = sca * (0.72);
}
return clamp((1.0 - (2.6 * occ)), 0.12, 1.0);
}
fn fr4Weave(q_in: vec2f) -> vec3f {
    var q: vec2f = q_in;
var freq: f32 = 58.0;
var uv: vec2f = (q * vec2f(freq));
var cell: vec2f = floor(uv);
var f: vec2f = (fract(uv) - vec2f(0.5));
var checker: f32 = (((cell.x + cell.y)) - (2.0) * floor(((cell.x + cell.y)) / (2.0)));
var warpProfile: f32 = (cos((f.y * PI)) * ((0.65 + (0.35 * cos((f.x * PI))))));
var weftProfile: f32 = (cos((f.x * PI)) * ((0.65 + (0.35 * cos((f.y * PI))))));
var h: f32 = mix(warpProfile, weftProfile, checker);
var eps: f32 = 0.03;
var dx: f32 = select((((-sin((f.x * PI))) * ((0.65 + (0.35 * cos((f.y * PI))))))), ((((-sin((f.x * PI))) * 0.35) * cos((f.y * PI)))), ((checker < 0.5)));
var dz: f32 = select(((((-sin((f.y * PI))) * 0.35) * cos((f.x * PI)))), (((-sin((f.y * PI))) * ((0.65 + (0.35 * cos((f.x * PI))))))), ((checker < 0.5)));
return vec3f(h, dx, dz);
}
fn studioEnv(rd_in: vec3f) -> vec3f {
    var rd: vec3f = rd_in;
var y: f32 = clamp(rd.y, (-1.0), 1.0);
var skyLow: vec3f = vec3f(0.075, 0.078, 0.085);
var skyMid: vec3f = vec3f(0.16, 0.165, 0.178);
var skyHigh: vec3f = vec3f(0.24, 0.25, 0.27);
var col: vec3f = mix(skyLow, skyMid, smoothstep((-0.15), 0.25, y));
col = mix(col, skyHigh, smoothstep(0.25, 0.85, y));
if ((uLightMode == 1)) {
var gLow: f32 = 0.08;
var gMid: f32 = 0.17;
var gHigh: f32 = 0.25;
var g: f32 = mix(gLow, gMid, smoothstep((-0.15), 0.25, y));
g = mix(g, gHigh, smoothstep(0.25, 0.85, y));
col = vec3f(g);
}
var keyDir: vec3f = normalize(vec3f((-0.35), 0.85, 0.38));
if ((uLightMode == 2)) {
keyDir = normalize(vec3f((-0.92), 0.26, 0.28));
}
if ((uLightMode == 3)) {
keyDir = normalize(vec3f(0.05, 0.36, (-0.93)));
}
var keyDot: f32 = max(dot(rd, keyDir), 0.0);
var keyBox: f32 = smoothstep(0.76, 0.92, keyDot);
var keyTint: vec3f = select(vec3f(1.04, 1.01, 0.96), vec3f(1.0), ((uLightMode == 1)));
var keyPow: f32 = select(1.50, 1.80, ((uLightMode == 3)));
col = col + (((keyTint * vec3f(keyBox)) * vec3f(keyPow)));
var fillDir: vec3f = normalize(vec3f(0.72, 0.56, 0.42));
if ((uLightMode == 3)) {
fillDir = normalize(vec3f((-0.55), 0.55, 0.62));
}
var fillBox: f32 = smoothstep(0.72, 0.90, max(dot(rd, fillDir), 0.0));
var fillTint: vec3f = select(vec3f(0.92, 0.97, 1.05), vec3f(1.0), ((uLightMode == 1)));
col = col + (((fillTint * vec3f(fillBox)) * vec3f(0.70)));
var rimDir: vec3f = normalize(vec3f(0.18, 0.42, (-0.88)));
var rimBox: f32 = smoothstep(0.84, 0.96, max(dot(rd, rimDir), 0.0));
var rimTint: vec3f = select(vec3f(0.96, 1.0, 1.04), vec3f(1.0), ((uLightMode == 1)));
col = col + (((rimTint * vec3f(rimBox)) * vec3f((select(0.82, 1.25, ((uLightMode == 3)))))));
var negFlagL: f32 = smoothstep(0.75, 0.93, max(dot(rd, normalize(vec3f((-0.88), 0.22, (-0.42)))), 0.0));
var negFlagR: f32 = smoothstep(0.78, 0.95, max(dot(rd, normalize(vec3f(0.88, 0.16, (-0.45)))), 0.0));
if ((uLightMode != 2)) {
col = col * (((1.0 - (0.72 * negFlagL))));
}
col = col * (((1.0 - (0.65 * negFlagR))));
if ((rd.y < 0.0)) {
var bounce: vec3f = select(vec3f(0.068, 0.072, 0.078), vec3f(0.07), ((uLightMode == 1)));
col = mix(col, bounce, smoothstep(0.0, (-0.35), rd.y));
}
return col;
}
fn D_GGX(NoH_in: f32, a_in: f32) -> f32 {
    var NoH: f32 = NoH_in;
    var a: f32 = a_in;
var a2: f32 = (a * a);
var d: f32 = (((NoH * NoH) * ((a2 - 1.0))) + 1.0);
return (a2 / ((((PI * d) * d) + 1e-6)));
}
fn G_SchlickGGX(NoV_in: f32, NoL_in: f32, roughness_in: f32) -> f32 {
    var NoV: f32 = NoV_in;
    var NoL: f32 = NoL_in;
    var roughness: f32 = roughness_in;
var r: f32 = (roughness + 1.0);
var k: f32 = (((r * r)) / 8.0);
var gv: f32 = (NoV / (((NoV * ((1.0 - k))) + k)));
var gl: f32 = (NoL / (((NoL * ((1.0 - k))) + k)));
return (gv * gl);
}
fn F_Schlick(cosTheta_in: f32, F0_in: vec3f) -> vec3f {
    var cosTheta: f32 = cosTheta_in;
    var F0: vec3f = F0_in;
return (F0 + (((vec3f(1.0) - F0)) * vec3f(pow(clamp((1.0 - cosTheta), 0.0, 1.0), 5.0))));
}
fn shadeLight(N_in: vec3f, V_in: vec3f, L_in: vec3f, lightCol_in: vec3f, albedo_in: vec3f, metallic_in: f32, roughness_in: f32, clearcoat_in: f32, clearcoatRough_in: f32, shadow_in: f32) -> vec3f {
    var N: vec3f = N_in;
    var V: vec3f = V_in;
    var L: vec3f = L_in;
    var lightCol: vec3f = lightCol_in;
    var albedo: vec3f = albedo_in;
    var metallic: f32 = metallic_in;
    var roughness: f32 = roughness_in;
    var clearcoat: f32 = clearcoat_in;
    var clearcoatRough: f32 = clearcoatRough_in;
    var shadow: f32 = shadow_in;
var NoL: f32 = max(dot(N, L), 0.0);
if (((NoL <= 0.0) || (shadow <= 0.001))) {
return vec3f(0.0);
}
var H: vec3f = normalize((V + L));
var NoV: f32 = max(dot(N, V), 0.001);
var NoH: f32 = max(dot(N, H), 0.0);
var HoV: f32 = max(dot(H, V), 0.0);
var F0: vec3f = mix(vec3f(0.04), albedo, metallic);
var a: f32 = max((roughness * roughness), 0.004);
var D: f32 = D_GGX(NoH, a);
var G: f32 = G_SchlickGGX(NoV, NoL, roughness);
var F: vec3f = F_Schlick(HoV, F0);
var spec: vec3f = (((vec3f((D * G)) * F)) / vec3f(((((4.0 * NoV) * NoL) + 0.001))));
var kD: vec3f = (((vec3f(1.0) - F)) * vec3f(((1.0 - metallic))));
var diff: vec3f = ((kD * albedo) / vec3f(PI));
var res: vec3f = (((((diff + spec)) * lightCol) * vec3f(NoL)) * vec3f(shadow));
if ((clearcoat > 0.01)) {
var ac: f32 = max((clearcoatRough * clearcoatRough), 0.003);
var Dc: f32 = D_GGX(NoH, ac);
var Gc: f32 = G_SchlickGGX(NoV, NoL, clearcoatRough);
var Fc: vec3f = F_Schlick(HoV, vec3f(0.045));
var ccSpec: vec3f = (((vec3f((Dc * Gc)) * Fc)) / vec3f(((((4.0 * NoV) * NoL) + 0.001))));
res = res + (((((ccSpec * vec3f(clearcoat)) * lightCol) * vec3f(NoL)) * vec3f(shadow)));
}
return res;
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
var uv: vec2f = (((frag_coord_bu.xy - vec2f((0.5 * uResolution)))) / vec2f(uResolution.y));
var gentleSway: f32 = (sin((uTime * 0.25)) * 0.035);
var ro: vec3f;
var ta: vec3f;
var focal: f32;
if ((uCamMode == 1)) {
ro = vec3f((0.24 + (gentleSway * 0.35)), 0.72, 0.88);
ta = vec3f(0.04, 0.09, 0.01);
focal = 2.15;
}
else {
ro = vec3f((0.22 + gentleSway), 1.62, 2.28);
ta = vec3f(0.0, 0.05, 0.02);
focal = 1.95;
}
var fw: vec3f = normalize((ta - ro));
var rt: vec3f = normalize(cross(fw, vec3f(0.0, 1.0, 0.0)));
var up: vec3f = cross(rt, fw);
var rd: vec3f = normalize((((fw * vec3f(focal)) + (rt * vec3f(uv.x))) + (up * vec3f(uv.y))));
var t: f32 = 0.0;
var tMax: f32 = 18.0;
var hit: bool = false;
for (var i: i32 = 0; (i < 128); i = i + 1) {
var p: vec3f = (ro + (rd * vec3f(t)));
var d: f32 = mapScene(p);
if ((d < 0.00045)) {
hit = true;
break;
}
t = t + ((d * 0.92));
if ((t > tMax)) {
break;
}
}
var col: vec3f = studioEnv(rd);
if (hit) {
var p: vec3f = (ro + (rd * vec3f(t)));
var dHero: f32 = mapHero(p);
var isBench: bool = ((p.y <= (dHero + 0.001)));
var N: vec3f = select(calcNormalHero(p), vec3f(0.0, 1.0, 0.0), isBench);
var V: vec3f = (-rd);
var albedo: vec3f = vec3f(0.11, 0.115, 0.122);
var metallic: f32 = 0.0;
var roughness: f32 = 0.44;
var clearcoat: f32 = 0.0;
var clearcoatRough: f32 = 0.12;
var sssTint: vec3f = vec3f(0.0);
if (isBench) {
var grain: f32 = fbm2((p.xz * vec2f(18.0)));
var fine: f32 = noise2((p.xz * vec2f(120.0)));
albedo = (vec3f(0.105, 0.110, 0.118) * vec3f(((0.94 + (0.10 * grain)))));
if ((uLightMode == 1)) {
albedo = (vec3f(0.112) * vec3f(((0.94 + (0.10 * grain)))));
}
roughness = (0.42 + (0.06 * fine));
N = normalize((N + (vec3f((fine - 0.5), 0.0, (grain - 0.5)) * vec3f(0.012))));
}
else {
var q: vec2f = p.xz;
var pQFN: vec3f = (p - vec3f(QFN_C.x, (PCB_TOP + 0.032), QFN_C.y));
var dQFN: f32 = sdChamferBox3(pQFN, vec3f(QFN_H.x, 0.032, QFN_H.y), 0.008, 0.006);
var isQFN: bool = (((dQFN < 0.003) && (p.y > (PCB_TOP + 0.002))));
if (isQFN) {
var ql: vec2f = (q - QFN_C);
var pebble: f32 = noise2((ql * vec2f(260.0)));
var micro: f32 = fbm2((ql * vec2f(75.0)));
albedo = (vec3f(0.048, 0.050, 0.055) * vec3f(((0.90 + (0.20 * micro)))));
roughness = (0.54 + (0.10 * pebble));
metallic = 0.0;
if ((N.y > 0.7)) {
N = normalize((N + (vec3f((pebble - 0.5), 0.0, (noise2(((ql * vec2f(260.0)) + vec2f(9.3))) - 0.5)) * vec3f(0.045))));
var dMark: f32 = 1e5;
dMark = min(dMark, sdBox2((ql - vec2f(0.01, (-0.055))), vec2f(0.115, 0.012)));
dMark = min(dMark, sdBox2((ql - vec2f((-0.02), 0.005)), vec2f(0.085, 0.008)));
dMark = min(dMark, sdBox2((ql - vec2f(0.02, 0.055)), vec2f(0.105, 0.008)));
var segBreak: f32 = smoothstep(0.15, 0.45, sin((ql.x * 135.0)));
var markMask: f32 = (smoothstep(0.003, (-0.002), dMark) * ((0.35 + (0.65 * segBreak))));
albedo = mix(albedo, vec3f(0.30, 0.31, 0.33), (markMask * 0.85));
roughness = mix(roughness, 0.42, markMask);
var dimpleM: f32 = smoothstep(0.024, 0.016, length((ql - vec2f((-0.155), (-0.155)))));
albedo = albedo * (((1.0 - (0.25 * dimpleM))));
}
else {
var pitch: f32 = 0.046;
var leadCoord: f32 = select(ql.x, ql.y, ((abs(N.x) > abs(N.z))));
var gLead: f32 = (leadCoord - (clamp((floor((leadCoord / pitch)) + 0.5), (-3.5), 3.5) * pitch));
var inLead: f32 = (smoothstep(0.013, 0.009, abs(gLead)) * smoothstep((PCB_TOP + 0.024), (PCB_TOP + 0.014), p.y));
albedo = mix(albedo, vec3f(0.82, 0.83, 0.85), inLead);
metallic = mix(metallic, 0.95, inLead);
roughness = mix(roughness, 0.22, inLead);
}
}
else {
var weave: vec3f = fr4Weave(q);
var weaveVal: f32 = clamp(((weave.x * 0.5) + 0.5), 0.0, 1.0);
if ((N.y < 0.72)) {
var mHole: vec2f = mountingHoleData(q);
var vData: vec2f = viaData(q);
var inPlatedBarrel: bool = (((mHole.x < 0.012) || (vData.x < 0.008)));
if (inPlatedBarrel) {
albedo = vec3f(0.92, 0.70, 0.32);
metallic = 0.96;
roughness = 0.24;
}
else {
var yNorm: f32 = clamp((p.y / PCB_TOP), 0.0, 1.0);
var strata: f32 = ((sin(((yNorm * PI) * 14.0)) * 0.5) + 0.5);
var edgeGrain: f32 = noise2((vec2f((p.x + p.z), (p.y * 8.0)) * vec2f(45.0)));
var fr4Edge: vec3f = mix(vec3f(0.32, 0.30, 0.18), vec3f(0.49, 0.45, 0.27), ((strata * 0.65) + (edgeGrain * 0.35)));
var innerCu1: f32 = exp((-pow((((yNorm - 0.34)) * 55.0), 2.0)));
var innerCu2: f32 = exp((-pow((((yNorm - 0.66)) * 55.0), 2.0)));
var innerCu: f32 = clamp((innerCu1 + innerCu2), 0.0, 1.0);
albedo = mix(fr4Edge, vec3f(0.92, 0.56, 0.40), (innerCu * 0.85));
metallic = (innerCu * 0.85);
roughness = mix((0.46 + (0.10 * edgeGrain)), 0.24, innerCu);
N = normalize((N + vec3f(0.0, (((strata - 0.5)) * 0.08), 0.0)));
}
}
else {
var dTraces: f32 = sdCopperTraces(q);
var dPads: f32 = min(min(sdQFNPads(q), sdQFPPads(q)), sdPassivePads(q));
var vData: vec2f = viaData(q);
var fData: vec2f = fiducialData(q);
var mHole: vec2f = mountingHoleData(q);
var dGold: f32 = min(min(dPads, min(vData.y, fData.x)), mHole.y);
var dSilk: f32 = sdSilkscreen(q);
var traceMask: f32 = smoothstep(0.0025, (-0.0020), dTraces);
var goldMask: f32 = smoothstep(0.0020, (-0.0018), dGold);
var fidClear: f32 = smoothstep(0.0025, (-0.0020), fData.y);
var silkMask: f32 = smoothstep(0.0020, (-0.0015), dSilk);
var peelSD: f32 = getPeelSignedDist(q);
var peelMask: f32 = smoothstep(0.0035, (-0.0035), peelSD);
var hasSolderMask: f32 = (peelMask * ((1.0 - max(goldMask, fidClear))));
var fr4Dark: vec3f = vec3f(0.30, 0.28, 0.15);
var fr4Light: vec3f = vec3f(0.52, 0.48, 0.28);
var epoxyVar: f32 = fbm2((q * vec2f(12.0)));
var rawFR4: vec3f = mix(fr4Dark, fr4Light, ((weaveVal * 0.78) + (epoxyVar * 0.22)));
var fr4Rough: f32 = (0.36 + (0.14 * ((1.0 - weaveVal))));
var cuGrain: f32 = noise2((q * vec2f(180.0, 45.0)));
var bareCopper: vec3f = (vec3f(0.95, 0.56, 0.41) * vec3f(((0.94 + (0.10 * cuGrain)))));
var cuRough: f32 = (0.19 + (0.05 * cuGrain));
var baseAlbedo: vec3f = mix(rawFR4, bareCopper, traceMask);
var baseMetal: f32 = (traceMask * 0.98);
var baseRough: f32 = mix(fr4Rough, cuRough, traceMask);
var maskOverFR4: vec3f = mix(vec3f(0.004, 0.062, 0.022), vec3f(0.014, 0.128, 0.044), ((weaveVal * 0.85) + (epoxyVar * 0.15)));
var maskOverCu: vec3f = (vec3f(0.022, 0.225, 0.078) * vec3f(((0.94 + (0.10 * cuGrain)))));
var maskAlbedo: vec3f = mix(maskOverFR4, maskOverCu, traceMask);
albedo = mix(baseAlbedo, maskAlbedo, hasSolderMask);
metallic = mix(baseMetal, (traceMask * 0.12), hasSolderMask);
roughness = mix(baseRough, mix(0.24, 0.18, traceMask), hasSolderMask);
clearcoat = (hasSolderMask * 0.88);
clearcoatRough = 0.11;
sssTint = (vec3f(hasSolderMask) * mix(vec3f(0.008, 0.085, 0.028), vec3f(0.024, 0.185, 0.062), traceMask));
if ((uOpen > 0.01)) {
var lip: f32 = exp((-pow((peelSD * 110.0), 2.0)));
albedo = mix(albedo, vec3f(0.09, 0.30, 0.12), ((lip * 0.55) * ((1.0 - goldMask))));
clearcoat = max(clearcoat, (lip * 0.75));
}
var silkFinal: f32 = (silkMask * hasSolderMask);
albedo = mix(albedo, vec3f(0.86, 0.87, 0.85), silkFinal);
metallic = mix(metallic, 0.0, silkFinal);
roughness = mix(roughness, 0.38, silkFinal);
clearcoat = mix(clearcoat, 0.15, silkFinal);
var goldMicro: f32 = noise2((q * vec2f(210.0)));
var enigGold: vec3f = (vec3f(0.98, 0.77, 0.33) * vec3f(((0.95 + (0.08 * goldMicro)))));
albedo = mix(albedo, enigGold, goldMask);
metallic = mix(metallic, 0.99, goldMask);
roughness = mix(roughness, (0.14 + (0.04 * goldMicro)), goldMask);
clearcoat = mix(clearcoat, 0.0, goldMask);
sssTint = sssTint * (((1.0 - goldMask)));
var weaveNormalAmp: f32 = ((mix(0.065, 0.024, hasSolderMask) * ((1.0 - goldMask))) * ((1.0 - (traceMask * 0.65))));
N = normalize((N + (vec3f(weave.y, 0.0, weave.z) * vec3f(weaveNormalAmp))));
}
}
}
if ((uLightMode == 1)) {
albedo = vec3f(dot(albedo, vec3f(0.2126, 0.7152, 0.0722)));
sssTint = vec3f(dot(sssTint, vec3f(0.2126, 0.7152, 0.0722)));
}
var L1: vec3f;
var L2: vec3f;
var L3: vec3f;
var C1: vec3f;
var C2: vec3f;
var C3: vec3f;
var shK: f32 = 14.0;
if ((uLightMode == 1)) {
L1 = normalize(vec3f((-0.38), 0.82, 0.42));
L2 = normalize(vec3f(0.70, 0.55, 0.45));
L3 = normalize(vec3f(0.15, 0.45, (-0.88)));
C1 = vec3f(1.85);
C2 = vec3f(0.68);
C3 = vec3f(0.76);
}
else {
if ((uLightMode == 2)) {
L1 = normalize(vec3f((-0.92), 0.25, 0.29));
L2 = normalize(vec3f(0.65, 0.62, 0.44));
L3 = normalize(vec3f(0.25, 0.32, (-0.91)));
C1 = vec3f(2.45, 2.34, 2.18);
C2 = vec3f(0.45, 0.49, 0.56);
C3 = vec3f(0.75, 0.80, 0.86);
shK = 18.0;
}
else {
if ((uLightMode == 3)) {
L1 = normalize(vec3f(0.06, 0.36, (-0.93)));
L2 = normalize(vec3f((-0.55), 0.62, 0.56));
L3 = normalize(vec3f(0.68, 0.48, (-0.55)));
C1 = vec3f(2.35, 2.31, 2.25);
C2 = vec3f(0.58, 0.63, 0.70);
C3 = vec3f(0.90, 0.93, 0.96);
shK = 12.0;
}
else {
L1 = normalize(vec3f((-0.36), 0.83, 0.42));
L2 = normalize(vec3f(0.72, 0.54, 0.44));
L3 = normalize(vec3f(0.18, 0.44, (-0.88)));
C1 = vec3f(1.90, 1.85, 1.76);
C2 = vec3f(0.62, 0.68, 0.75);
C3 = vec3f(0.82, 0.86, 0.91);
}
}
}
var sh1: f32 = softShadow((p + (N * vec3f(0.014))), L1, shK);
var sh2: f32 = softShadow((p + (N * vec3f(0.014))), L2, 10.0);
var ao: f32 = calcAO(p, N);
var Lo: vec3f = vec3f(0.0);
Lo = Lo + (shadeLight(N, V, L1, C1, albedo, metallic, roughness, clearcoat, clearcoatRough, sh1));
Lo = Lo + (shadeLight(N, V, L2, C2, albedo, metallic, roughness, clearcoat, clearcoatRough, sh2));
Lo = Lo + (shadeLight(N, V, L3, C3, albedo, metallic, roughness, clearcoat, clearcoatRough, 1.0));
if ((dot(sssTint, vec3f(1.0)) > 0.001)) {
var rim: f32 = pow(clamp((1.0 - max(dot(N, V), 0.0)), 0.0, 1.0), 2.5);
var backGlow: f32 = ((pow(clamp(dot(V, (-L1)), 0.0, 1.0), 3.0) * 0.5) + 0.5);
Lo = Lo + (((((sssTint * vec3f((((0.28 * rim) + (0.16 * backGlow))))) * C1) * vec3f(0.35)) * vec3f(ao)));
}
var R: vec3f = reflect((-V), N);
var NoV: f32 = max(dot(N, V), 0.001);
var F0: vec3f = mix(vec3f(0.04), albedo, metallic);
var F_env: vec3f = (F0 + (((max(vec3f((1.0 - roughness)), F0) - F0)) * vec3f(pow(clamp((1.0 - NoV), 0.0, 1.0), 5.0))));
var envDiff: vec3f = ((((studioEnv(N) * vec3f(((1.0 - metallic)))) * ((vec3f(1.0) - F_env))) * albedo) * vec3f(0.85));
var envSpecDir: vec3f = normalize(mix(R, N, ((roughness * roughness) * 0.65)));
var envSpec: vec3f = ((studioEnv(envSpecDir) * F_env) * vec3f(mix(1.0, 0.38, roughness)));
var envCC: vec3f = vec3f(0.0);
if ((clearcoat > 0.01)) {
var F_cc: vec3f = F_Schlick(NoV, vec3f(0.045));
envCC = (((studioEnv(R) * F_cc) * vec3f(clearcoat)) * vec3f(0.68));
}
if (isBench) {
var boardProx: f32 = smoothstep(0.65, 0.0, sdRoundBox2(p.xz, PCB_HALF.xz, 0.05));
envSpec = envSpec * (((1.0 - (0.55 * boardProx))));
}
col = (Lo + ((((envDiff + envSpec) + envCC)) * vec3f(ao)));
var fog: f32 = (1.0 - exp((((-0.0045) * t) * t)));
col = mix(col, studioEnv(rd), clamp(fog, 0.0, 0.65));
}
var vig: f32 = (1.0 - (0.18 * dot(uv, uv)));
col = col * (clamp(vig, 0.78, 1.0));
col = acesToneMap((col * vec3f(0.80)));
col = col * (0.915);
col = pow(max(col, vec3f(0.0)), vec3f((1.0 / 2.2)));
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
