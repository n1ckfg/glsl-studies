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

const GREN_POS: vec3f = vec3f(0.42, 0.0, 0.0);

const VENT_POS: vec3f = vec3f(0.31, 0.905, 0.015);

const MAT_GROUND: i32 = 0;

const MAT_OLIVE: i32 = 1;

const MAT_GUNMETAL: i32 = 2;

const MAT_RING: i32 = 3;

fn rot2(_arg_a: f32) -> mat2x2f {
var a: f32 = _arg_a;

var c: f32 = cos(a);
var s: f32 = sin(a);
return mat2x2f(c, (-s), s, c);
}

fn hash12(_arg_p: vec2f) -> f32 {
var p: vec2f = _arg_p;

var p3: vec3f = fract((vec3f(p.xyx) * 0.1031));
p3 = (p3 + dot(p3, (p3.yzx + 33.33)));
return fract(((p3.x + p3.y) * p3.z));
}

fn hash22(_arg_p: vec2f) -> vec2f {
var p: vec2f = _arg_p;

var p3: vec3f = fract((vec3f(p.xyx) * vec3f(0.1031, 0.1030, 0.0973)));
p3 = (p3 + dot(p3, (p3.yzx + 33.33)));
return fract(((p3.xx + p3.yz) * p3.zy));
}

fn hash13(_arg_p3: vec3f) -> f32 {
var p3: vec3f = _arg_p3;

p3 = fract((p3 * 0.1031));
p3 = (p3 + dot(p3, (p3.zyx + 31.32)));
return fract(((p3.x + p3.y) * p3.z));
}

fn ign(_arg_fragCoord: vec2f) -> f32 {
var fragCoord: vec2f = _arg_fragCoord;

var magic: vec3f = vec3f(0.06711056, 0.00583715, 52.9829189);
return fract((magic.z * fract(dot(fragCoord, magic.xy))));
}

fn noise2(_arg_p: vec2f) -> f32 {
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

fn fbm2(_arg_p: vec2f) -> f32 {
var p: vec2f = _arg_p;

var v: f32 = 0.0;
var a: f32 = 0.5;
var m: mat2x2f = mat2x2f(0.80, (-0.60), 0.60, 0.80);
for (var i: i32 = 0; (i < 4); i = i + 1) {
v = (v + (a * noise2(p)));
p = (((m * p) * 2.04) + vec2f(17.1, 31.7));
a = (a * 0.5);
}
return v;
}

fn noise3(_arg_p: vec3f) -> f32 {
var p: vec3f = _arg_p;

var i: vec3f = floor(p);
var f: vec3f = fract(p);
f = ((f * f) * (3.0 - (2.0 * f)));
var n000: f32 = hash13((i + vec3f(0.0, 0.0, 0.0)));
var n100: f32 = hash13((i + vec3f(1.0, 0.0, 0.0)));
var n010: f32 = hash13((i + vec3f(0.0, 1.0, 0.0)));
var n110: f32 = hash13((i + vec3f(1.0, 1.0, 0.0)));
var n001: f32 = hash13((i + vec3f(0.0, 0.0, 1.0)));
var n101: f32 = hash13((i + vec3f(1.0, 0.0, 1.0)));
var n011: f32 = hash13((i + vec3f(0.0, 1.0, 1.0)));
var n111: f32 = hash13((i + vec3f(1.0, 1.0, 1.0)));
var nx00: f32 = mix(n000, n100, f.x);
var nx10: f32 = mix(n010, n110, f.x);
var nx01: f32 = mix(n001, n101, f.x);
var nx11: f32 = mix(n011, n111, f.x);
var nxy0: f32 = mix(nx00, nx10, f.y);
var nxy1: f32 = mix(nx01, nx11, f.y);
return mix(nxy0, nxy1, f.z);
}

fn billowFbm3(_arg_p: vec3f) -> f32 {
var p: vec3f = _arg_p;

var v: f32 = 0.0;
var a: f32 = 0.50;
var norm: f32 = 0.0;
let m: mat3x3f = mat3x3f(0.00, 0.80, 0.60, (-0.80), 0.36, (-0.48), (-0.60), (-0.48), 0.64);
for (var i: i32 = 0; (i < 5); i = i + 1) {
var n: f32 = noise3(p);
var b: f32 = (1.0 - abs(((n * 2.0) - 1.0)));
b = (b * b);
v = (v + (a * b));
norm = (norm + a);
p = (((m * p) * 2.08) + vec3f(13.7, (-9.4), 21.3));
a = (a * 0.50);
}
return (v / norm);
}

fn billowFbm3Low(_arg_p: vec3f) -> f32 {
var p: vec3f = _arg_p;

let m: mat3x3f = mat3x3f(0.00, 0.80, 0.60, (-0.80), 0.36, (-0.48), (-0.60), (-0.48), 0.64);
var n1: f32 = (1.0 - abs(((noise3(p) * 2.0) - 1.0)));
var n2: f32 = (1.0 - abs(((noise3((((m * p) * 2.08) + vec3f(13.7, (-9.4), 21.3))) * 2.0) - 1.0)));
return ((0.66 * (n1 * n1)) + (0.34 * (n2 * n2)));
}

fn curlWarp(_arg_p: vec3f, _arg_t: f32) -> vec3f {
var p: vec3f = _arg_p;
var t: f32 = _arg_t;

var q: vec3f = (p * 1.55);
var nx: f32 = (noise3((q + vec3f(0.0, (t * 0.28), 3.7))) - 0.5);
var ny: f32 = (noise3((q + vec3f(7.1, ((-t) * 0.24), 1.3))) - 0.5);
var nz: f32 = (noise3((q + vec3f((-4.3), 5.9, (t * 0.22)))) - 0.5);
var q2: vec3f = ((p * 3.4) - vec3f((t * 0.35), ((-t) * 0.42), 0.0));
var fx: f32 = (noise3((q2 + vec3f(2.1, 8.4, 0.5))) - 0.5);
var fy: f32 = (noise3((q2 + vec3f(6.3, 1.2, 4.9))) - 0.5);
var fz: f32 = (noise3((q2 + vec3f(9.7, 3.5, 2.8))) - 0.5);
return ((vec3f(nx, ny, nz) * 0.42) + (vec3f(fx, fy, fz) * 0.16));
}

fn smin(_arg_a: f32, _arg_b: f32, _arg_k: f32) -> f32 {
var a: f32 = _arg_a;
var b: f32 = _arg_b;
var k: f32 = _arg_k;

var h: f32 = (max((k - abs((a - b))), 0.0) / k);
return (min(a, b) - (((h * h) * k) * 0.25));
}

fn smax(_arg_a: f32, _arg_b: f32, _arg_k: f32) -> f32 {
var a: f32 = _arg_a;
var b: f32 = _arg_b;
var k: f32 = _arg_k;

return (-smin((-a), (-b), k));
}

fn sdRoundBox(_arg_p: vec3f, _arg_b: vec3f, _arg_r: f32) -> f32 {
var p: vec3f = _arg_p;
var b: vec3f = _arg_b;
var r: f32 = _arg_r;

var q: vec3f = ((abs(p) - b) + r);
return ((length(max(q, vec3f(0.0))) + min(max(q.x, max(q.y, q.z)), 0.0)) - r);
}

fn sdCylinder(_arg_p: vec3f, _arg_r: f32, _arg_h: f32) -> f32 {
var p: vec3f = _arg_p;
var r: f32 = _arg_r;
var h: f32 = _arg_h;

var d: vec2f = (abs(vec2f(length(p.xz), p.y)) - vec2f(r, h));
return (min(max(d.x, d.y), 0.0) + length(max(d, vec2f(0.0))));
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

fn sdTorus(_arg_p: vec3f, _arg_t: vec2f) -> f32 {
var p: vec3f = _arg_p;
var t: vec2f = _arg_t;

var q: vec2f = vec2f((length(p.xz) - t.x), p.y);
return (length(q) - t.y);
}

fn voronoiPebbles(_arg_p: vec2f) -> vec2f {
var p: vec2f = _arg_p;

var n: vec2f = floor(p);
var f: vec2f = fract(p);
var md: f32 = 8.0;
var md2: f32 = 8.0;
var mr: vec2f = vec2f(0.0);
var cid: f32 = 0.0;
for (var j: i32 = (-1); (j <= 1); j = j + 1) {
for (var i: i32 = (-1); (i <= 1); i = i + 1) {
var g: vec2f = vec2f(f32(i), f32(j));
var o: vec2f = hash22((n + g));
var r: vec2f = ((g + (0.15 + (0.70 * o))) - f);
var d: f32 = mix(length(r), (max(abs(r.x), abs(r.y)) * 1.12), 0.34);
if ((d < md)) {
md2 = md;
md = d;
mr = r;
cid = hash12(((n + g) + 19.3));
} else {
if ((d < md2)) {
md2 = d;
}
}
}
}
var edge: f32 = clamp((md2 - md), 0.0, 1.0);
var tilt: f32 = (dot(mr, normalize(vec2f((cid - 0.5), (fract((cid * 17.3)) - 0.5)))) * 0.28);
var rockMask: f32 = smoothstep(0.02, 0.22, edge);
var h: f32 = ((rockMask * (0.35 + (0.65 * fract((cid * 7.13))))) * clamp(((1.0 - (md * 1.15)) + tilt), 0.0, 1.0));
return vec2f(h, cid);
}

fn groundHeight(_arg_xz: vec2f, rockId: ptr<function, f32>) -> f32 {
var xz: vec2f = _arg_xz;

var distCam: f32 = length((xz - vec2f(0.0, 0.3)));
var dofSoft: f32 = smoothstep(3.8, 1.4, distCam);
var base: f32 = ((fbm2(((xz * 0.65) + vec2f(3.1, 1.7))) - 0.5) * 0.042);
base = (base + clamp(((-xz.y) * 0.028), (-0.04), 0.09));
var dGren: f32 = length((xz - GREN_POS.xz));
var clearFoot: f32 = smoothstep(0.18, 0.40, dGren);
var bigPeb: vec2f = voronoiPebbles(((xz * 2.15) + vec2f(4.2, (-1.9))));
var bigMask: f32 = (step(0.45, bigPeb.y) * clearFoot);
var hBig: f32 = (((bigPeb.x * 0.092) * bigMask) * (0.35 + (0.65 * dofSoft)));
var medPeb: vec2f = voronoiPebbles(((xz * 6.4) + vec2f((-2.7), 5.3)));
var hMed: f32 = (((medPeb.x * 0.034) * (0.35 + (0.65 * clearFoot))) * (0.30 + (0.70 * dofSoft)));
var hFine: f32 = (((noise2((xz * 26.0)) - 0.5) * 0.008) * dofSoft);
(*rockId) = select(medPeb.y, bigPeb.y, (hBig > (hMed * 0.9)));
return ((base + max(hBig, hMed)) + hFine);
}

fn sdGround(_arg_p: vec3f, rockId: ptr<function, f32>) -> f32 {
var p: vec3f = _arg_p;

var h: f32 = groundHeight(p.xz, rockId);
return ((p.y - h) * 0.65);
}

fn sdSpoon(_arg_q: vec3f) -> f32 {
var q: vec3f = _arg_q;

var d: f32 = 1e5;
var p1: vec3f = (q - vec3f(0.035, 1.002, 0.0));
d = min(d, sdRoundBox(p1, vec3f(0.115, 0.011, 0.048), 0.006));
var a: vec3f = vec3f(0.135, 0.996, 0.0);
var b: vec3f = vec3f(0.245, 0.855, 0.0);
var c: vec3f = vec3f(0.325, 0.560, 0.0);
var e: vec3f = vec3f(0.352, 0.220, 0.0);
var f: vec3f = vec3f(0.340, 0.135, 0.0);
var qs: vec3f = q;
qs = vec3f((qs).x, (qs).y, max((abs(q.z) - 0.036), 0.0));
var dArm: f32 = sdCapsule(qs, a, b, 0.014);
dArm = smin(dArm, sdCapsule(qs, b, c, 0.013), 0.025);
dArm = smin(dArm, sdCapsule(qs, c, e, 0.012), 0.035);
dArm = smin(dArm, sdCapsule(qs, e, f, 0.011), 0.018);
var widthTap: f32 = mix(0.042, 0.026, clamp(((0.95 - q.y) / 0.82), 0.0, 1.0));
var dZClip: f32 = (abs(q.z) - widthTap);
dArm = smax(dArm, dZClip, 0.006);
return smin(d, dArm, 0.014);
}

fn sdGrenade(_arg_p: vec3f, matId: ptr<function, i32>, grooveMask: ptr<function, f32>) -> f32 {
var p: vec3f = _arg_p;

var q: vec3f = (p - GREN_POS);
q = vec3f(((rot2((-0.14)) * q.xz)).x, (q).y, ((rot2((-0.14)) * q.xz)).y);
(*matId) = MAT_OLIVE;
(*grooveMask) = 1.0;
var cy: f32 = 0.405;
var hy: f32 = 0.385;
var yn: f32 = clamp(((q.y - cy) / hy), (-1.0), 1.0);
var rProfile: f32 = (0.278 * sqrt(max((1.0 - ((yn * yn) * 0.92)), 0.02)));
rProfile = (rProfile * mix(0.86, 1.0, smoothstep((-1.0), (-0.25), yn)));
rProfile = (rProfile * mix(1.0, 0.74, smoothstep(0.55, 1.0, yn)));
var rXZ: f32 = length(q.xz);
var dBody: f32 = (rXZ - rProfile);
dBody = smax(dBody, (q.y - 0.765), 0.055);
dBody = smax(dBody, (0.022 - q.y), 0.032);
var segBand: f32 = (smoothstep(0.08, 0.16, q.y) * smoothstep(0.74, 0.65, q.y));
if ((segBand > 0.001)) {
var ang: f32 = atan2(q.z, q.x);
var nVert: f32 = 10.0;
var uAng: f32 = (abs((fract((((ang * nVert) / TAU) + 0.5)) - 0.5)) * 2.0);
var uRow: f32 = (abs((fract(((q.y - 0.13) * 6.55)) - 0.5)) * 2.0);
var gV: f32 = smoothstep(0.03, 0.26, uAng);
var gH: f32 = smoothstep(0.04, 0.28, uRow);
var ribBlock: f32 = (gV * gH);
var pillow: f32 = ((0.008 * sin(((uAng * PI) * 0.5))) * sin(((uRow * PI) * 0.5)));
var grooveDepth: f32 = (((1.0 - ribBlock) * 0.024) - pillow);
dBody = (dBody + (grooveDepth * segBand));
(*grooveMask) = mix(1.0, ribBlock, segBand);
}
var dBasePlug: f32 = sdCylinder((q - vec3f(0.0, 0.035, 0.0)), 0.135, 0.018);
dBody = smin(dBody, dBasePlug, 0.012);
var dMin: f32 = dBody;
var dNeck: f32 = sdCylinder((q - vec3f(0.0, 0.805, 0.0)), 0.108, 0.068);
var dFlange: f32 = sdCylinder((q - vec3f(0.0, 0.772, 0.0)), 0.128, 0.016);
dNeck = smin(dNeck, dFlange, 0.008);
if ((dNeck < dMin)) {
dMin = dNeck;
(*matId) = MAT_GUNMETAL;
(*grooveMask) = 1.0;
}
var qFuse: vec3f = (q - vec3f(0.015, 0.922, 0.0));
var dFuse: f32 = sdRoundBox(qFuse, vec3f(0.112, 0.064, 0.062), 0.016);
var qVent: vec3f = (q - vec3f((-0.105), 0.905, 0.0));
var dVentBoss: f32 = sdCylinder(qVent.yxz, 0.044, 0.032);
var dVentHole: f32 = sdCylinder((qVent.yxz - vec3f(0.0, 0.025, 0.0)), 0.026, 0.035);
dFuse = smin(dFuse, dVentBoss, 0.012);
dFuse = smax(dFuse, (-dVentHole), 0.006);
if ((dFuse < dMin)) {
dMin = dFuse;
(*matId) = MAT_GUNMETAL;
(*grooveMask) = 1.0;
}
var dSp: f32 = sdSpoon(q);
if ((dSp < dMin)) {
dMin = dSp;
(*matId) = MAT_OLIVE;
(*grooveMask) = 1.0;
}
var dPin: f32 = sdCylinder((q - vec3f(0.115, 0.915, 0.068)).xzy, 0.018, 0.030);
var qRing: vec3f = (q - vec3f(0.185, 0.808, 0.118));
qRing = vec3f(((rot2((-0.42)) * qRing.xz)).x, (qRing).y, ((rot2((-0.42)) * qRing.xz)).y);
qRing = vec3f((qRing).x, ((rot2(0.28) * qRing.yz)).x, ((rot2(0.28) * qRing.yz)).y);
var dRing: f32 = sdTorus(qRing.xzy, vec2f(0.122, 0.0135));
var dHardware: f32 = min(dPin, dRing);
if ((dHardware < dMin)) {
dMin = dHardware;
(*matId) = MAT_RING;
(*grooveMask) = 1.0;
}
return dMin;
}

struct HitInfo {
    d: f32,
    matId: i32,
    aux: f32,
}

fn mapScene(_arg_p: vec3f) -> HitInfo {
var p: vec3f = _arg_p;

var rockId: f32;
var dG: f32 = sdGround(p, &rockId);
var res: HitInfo;
res.d = dG;
res.matId = MAT_GROUND;
res.aux = rockId;
if ((length((p - (GREN_POS + vec3f(0.05, 0.52, 0.02)))) < 0.92)) {
var gMat: i32;
var gMask: f32;
var dGren: f32 = sdGrenade(p, &gMat, &gMask);
if ((dGren < res.d)) {
res.d = dGren;
res.matId = gMat;
res.aux = gMask;
}
}
return res;
}

fn mapDist(_arg_p: vec3f) -> f32 {
var p: vec3f = _arg_p;

return mapScene(p).d;
}

fn calcNormal(_arg_p: vec3f, _arg_eps: f32) -> vec3f {
var p: vec3f = _arg_p;
var eps: f32 = _arg_eps;

let k: vec2f = vec2f(1.0, (-1.0));
return normalize(((((k.xyy * mapDist((p + (k.xyy * eps)))) + (k.yyx * mapDist((p + (k.yyx * eps))))) + (k.yxy * mapDist((p + (k.yxy * eps))))) + (k.xxx * mapDist((p + (k.xxx * eps))))));
}

fn calcSolidShadow(_arg_ro: vec3f, _arg_rd: vec3f, _arg_tMin: f32, _arg_tMax: f32, _arg_k: f32) -> f32 {
var ro: vec3f = _arg_ro;
var rd: vec3f = _arg_rd;
var tMin: f32 = _arg_tMin;
var tMax: f32 = _arg_tMax;
var k: f32 = _arg_k;

var res: f32 = 1.0;
var t: f32 = tMin;
for (var i: i32 = 0; (i < 36); i = i + 1) {
var h: f32 = mapDist((ro + (rd * t)));
if ((h < 0.001)) {
return 0.0;
}
res = min(res, ((k * h) / t));
t = (t + clamp(h, 0.015, 0.16));
if ((t > tMax)) {
break;
}
}
return clamp(res, 0.0, 1.0);
}

fn calcAO(_arg_p: vec3f, _arg_n: vec3f) -> f32 {
var p: vec3f = _arg_p;
var n: vec3f = _arg_n;

var occ: f32 = 0.0;
var sca: f32 = 1.0;
for (var i: i32 = 0; (i < 5); i = i + 1) {
var h: f32 = (0.018 + (0.055 * f32(i)));
var d: f32 = mapDist((p + (h * n)));
occ = (occ + ((h - d) * sca));
sca = (sca * 0.72);
}
return clamp((1.0 - (2.6 * occ)), 0.0, 1.0);
}

fn plumeSpine(_arg_s: f32) -> vec3f {
var s: f32 = _arg_s;

var x: f32 = ((VENT_POS.x - (1.32 * pow(s, 0.88))) - (0.12 * sin((s * 3.8))));
var y: f32 = ((VENT_POS.y + (1.48 * pow(s, 0.92))) + (0.06 * sin((s * 5.2))));
var z: f32 = ((VENT_POS.z + (0.16 * sin((s * 3.2)))) - ((0.22 * s) * s));
return vec3f(x, y, z);
}

fn evalPlumeEnvelope(_arg_p: vec3f, _arg_t: f32, sOut: ptr<function, f32>) -> f32 {
var p: vec3f = _arg_p;
var t: f32 = _arg_t;

var rel: vec3f = (p - VENT_POS);
var axis: vec3f = normalize(vec3f((-0.66), 0.74, (-0.09)));
var s: f32 = clamp((dot(rel, axis) / 1.98), 0.0, 1.0);
(*sOut) = s;
var sp0: vec3f = plumeSpine(s);
var sp1: vec3f = plumeSpine(clamp((s + 0.02), 0.0, 1.0));
var tang: vec3f = normalize(((sp1 - sp0) + vec3f(1e-5)));
s = clamp((s + ((dot((p - sp0), tang) / 1.98) * 0.55)), 0.0, 1.0);
(*sOut) = s;
var sp: vec3f = plumeSpine(s);
var rSpine: f32 = mix(0.048, 0.64, pow(s, 0.78));
rSpine = (rSpine + ((0.08 * sin((s * PI))) * (0.85 + (0.15 * sin(((t * 1.2) + (s * 4.0)))))));
var dSpine: f32 = (length((p - sp)) - rSpine);
var p1: f32 = (sin((t * 1.35)) * 0.025);
var p2: f32 = (cos(((t * 1.05) + 1.1)) * 0.032);
var dKnuckle: f32 = (length(((p - vec3f((-0.16), (1.38 + p1), 0.14)) * vec3f(0.95, 1.08, 1.02))) - 0.40);
var dSideLobe: f32 = (length(((p - vec3f((-0.56), (1.46 - p1), (-0.02))) * vec3f(0.92, 1.05, 1.05))) - 0.36);
var dCrown: f32 = (length(((p - vec3f((-0.74), (1.92 + p2), (-0.06))) * vec3f(0.90, 0.96, 1.08))) - 0.54);
var dShape: f32 = smin(dSpine, dKnuckle, 0.16);
dShape = smin(dShape, dSideLobe, 0.18);
dShape = smin(dShape, dCrown, 0.22);
var nozzlePlane: f32 = dot((p - (VENT_POS + vec3f(0.025, (-0.015), 0.0))), normalize(vec3f(0.84, (-0.54), 0.0)));
dShape = smax(dShape, nozzlePlane, 0.035);
var envCore: f32 = (1.0 - smoothstep((-0.18), 0.22, dShape));
var dMist: f32 = (length(((p - vec3f((-0.88), 1.16, (-0.18))) * vec3f(0.85, 1.15, 1.2))) - 0.44);
var envMist: f32 = ((1.0 - smoothstep((-0.10), 0.32, dMist)) * 0.34);
var dWisp: f32 = (length(((p - vec3f((-0.08), 1.98, (-0.22))) * vec3f(1.12, 0.88, 1.25))) - 0.36);
var envWisp: f32 = ((1.0 - smoothstep((-0.10), 0.28, dWisp)) * 0.38);
return max(envCore, max(envMist, envWisp));
}

fn sampleSmoke(_arg_p: vec3f, _arg_t: f32, age: ptr<function, f32>) -> f32 {
var p: vec3f = _arg_p;
var t: f32 = _arg_t;

var env: f32 = evalPlumeEnvelope(p, t, age);
if ((env <= 0.003)) {
return 0.0;
}
var flowDir: vec3f = normalize(vec3f((-0.64), 0.76, (-0.09)));
var advP: vec3f = (p - (flowDir * (t * 0.62)));
var warp: vec3f = (curlWarp(advP, t) * mix(0.28, 0.62, pow((*age), 0.65)));
var q: vec3f = (advP + warp);
var freq: f32 = mix(5.4, 2.55, pow((*age), 0.62));
var billow: f32 = billowFbm3((q * freq));
var microBillow: f32 = billowFbm3Low((((q * freq) * 2.45) - ((flowDir * t) * 0.95)));
var carve: f32 = mix(0.42, 0.72, smoothstep(0.02, 0.75, (*age)));
var field: f32 = ((env - (carve * (1.0 - billow))) - (0.16 * (1.0 - microBillow)));
var dens: f32 = smoothstep(0.04, 0.34, field);
var peakDens: f32 = mix(6.8, 3.8, (*age));
var openScale: f32 = mix(0.88, 1.0, clamp(u.open, 0.0, 1.0));
return ((dens * peakDens) * openScale);
}

fn sampleSmokeShadow(_arg_p: vec3f, _arg_t: f32) -> f32 {
var p: vec3f = _arg_p;
var t: f32 = _arg_t;

var age: f32;
var env: f32 = evalPlumeEnvelope(p, t, &age);
if ((env <= 0.008)) {
return 0.0;
}
var flowDir: vec3f = normalize(vec3f((-0.64), 0.76, (-0.09)));
var advP: vec3f = (p - (flowDir * (t * 0.62)));
var freq: f32 = mix(4.8, 2.45, pow(age, 0.62));
var billow: f32 = billowFbm3Low((advP * freq));
var carve: f32 = mix(0.38, 0.66, smoothstep(0.02, 0.75, age));
var field: f32 = (env - (carve * (1.0 - billow)));
var dens: f32 = smoothstep(0.04, 0.34, field);
return (dens * mix(6.0, 3.5, age));
}

fn hgPhase(_arg_cosTheta: f32, _arg_g: f32) -> f32 {
var cosTheta: f32 = _arg_cosTheta;
var g: f32 = _arg_g;

var g2: f32 = (g * g);
var denom: f32 = max(((1.0 + g2) - ((2.0 * g) * cosTheta)), 0.001);
return ((1.0 - g2) / ((4.0 * PI) * pow(denom, 1.5)));
}

fn intersectBox(_arg_ro: vec3f, _arg_rd: vec3f, _arg_bMin: vec3f, _arg_bMax: vec3f) -> vec2f {
var ro: vec3f = _arg_ro;
var rd: vec3f = _arg_rd;
var bMin: vec3f = _arg_bMin;
var bMax: vec3f = _arg_bMax;

var invR: vec3f = (1.0 / rd);
var t0s: vec3f = ((bMin - ro) * invR);
var t1s: vec3f = ((bMax - ro) * invR);
var tSmaller: vec3f = min(t0s, t1s);
var tBigger: vec3f = max(t0s, t1s);
var tNear: f32 = max(max(tSmaller.x, tSmaller.y), tSmaller.z);
var tFar: f32 = min(min(tBigger.x, tBigger.y), tBigger.z);
return vec2f(max(tNear, 0.0), tFar);
}

struct LightRig {
    keyDir: vec3f,
    keyCol: vec3f,
    ambCool: vec3f,
    ambWarm: vec3f,
    rimDir: vec3f,
    rimCol: vec3f,
    mieBoost: f32,
    bgWarm: f32,
}

fn getLightRig(_arg_mode: i32) -> LightRig {
var mode: i32 = _arg_mode;

var L: LightRig;
if ((mode == 1)) {
L.keyDir = normalize(vec3f((-0.78), 0.46, (-0.34)));
L.keyCol = vec3f(2.85);
L.ambCool = vec3f(0.22);
L.ambWarm = vec3f(0.24);
L.rimDir = normalize(vec3f((-0.72), 0.36, (-0.58)));
L.rimCol = vec3f(1.55);
L.mieBoost = 1.05;
L.bgWarm = 0.70;
} else {
if ((mode == 2)) {
L.keyDir = normalize(vec3f((-0.94), 0.17, 0.29));
L.keyCol = (vec3f(1.00, 0.90, 0.74) * 3.15);
L.ambCool = vec3f(0.14, 0.19, 0.27);
L.ambWarm = vec3f(0.38, 0.28, 0.16);
L.rimDir = normalize(vec3f((-0.80), 0.25, (-0.54)));
L.rimCol = (vec3f(1.00, 0.82, 0.52) * 1.35);
L.mieBoost = 0.90;
L.bgWarm = 0.60;
} else {
if ((mode == 3)) {
L.keyDir = normalize(vec3f((-0.56), 0.34, (-0.75)));
L.keyCol = (vec3f(1.00, 0.78, 0.44) * 3.90);
L.ambCool = vec3f(0.12, 0.17, 0.26);
L.ambWarm = vec3f(0.42, 0.28, 0.14);
L.rimDir = normalize(vec3f((-0.48), 0.30, (-0.82)));
L.rimCol = (vec3f(1.00, 0.74, 0.36) * 2.55);
L.mieBoost = 1.85;
L.bgWarm = 1.18;
} else {
L.keyDir = normalize(vec3f((-0.82), 0.42, (-0.39)));
L.keyCol = (vec3f(1.00, 0.80, 0.48) * 3.15);
L.ambCool = vec3f(0.15, 0.20, 0.29);
L.ambWarm = vec3f(0.44, 0.30, 0.14);
L.rimDir = normalize(vec3f((-0.74), 0.35, (-0.57)));
L.rimCol = (vec3f(1.00, 0.78, 0.42) * 2.10);
L.mieBoost = 1.38;
L.bgWarm = 0.95;
}
}
}
return L;
}

fn evalBackground(_arg_rd: vec3f, _arg_uv: vec2f, _arg_L: LightRig) -> vec3f {
var rd: vec3f = _arg_rd;
var uv: vec2f = _arg_uv;
var L: LightRig = _arg_L;

var darkSlate: vec3f = vec3f(0.014, 0.017, 0.023);
var midSlate: vec3f = vec3f(0.022, 0.026, 0.034);
var bg: vec3f = mix(darkSlate, midSlate, vec3f(smoothstep((-0.25), 0.45, rd.y)));
var sunAlign: f32 = max(dot(rd, L.keyDir), 0.0);
var upperLeftGlow: f32 = (smoothstep(0.12, (-0.58), uv.x) * smoothstep((-0.14), 0.48, uv.y));
var warmHaze: vec3f = mix(vec3f(0.38, 0.27, 0.14), vec3f(0.88, 0.76, 0.56), vec3f(pow(upperLeftGlow, 1.4)));
bg = (bg + ((warmHaze * ((pow(upperLeftGlow, 2.0) * 0.46) + (pow(sunAlign, 5.5) * 0.38))) * L.bgWarm));
var lowLeftMist: f32 = ((smoothstep(0.18, (-0.52), uv.x) * smoothstep((-0.36), 0.06, uv.y)) * smoothstep(0.35, (-0.05), uv.y));
bg = (bg + (((vec3f(0.085, 0.075, 0.062) * lowLeftMist) * L.bgWarm) * 0.55));
return bg;
}

fn D_GGX(_arg_NoH: f32, _arg_rough: f32) -> f32 {
var NoH: f32 = _arg_NoH;
var rough: f32 = _arg_rough;

var a: f32 = (rough * rough);
var a2: f32 = (a * a);
var d: f32 = (((NoH * NoH) * (a2 - 1.0)) + 1.0);
return (a2 / max(((PI * d) * d), 0.0001));
}

fn G_SchlickGGX(_arg_NoV: f32, _arg_NoL: f32, _arg_rough: f32) -> f32 {
var NoV: f32 = _arg_NoV;
var NoL: f32 = _arg_NoL;
var rough: f32 = _arg_rough;

var r: f32 = (rough + 1.0);
var k: f32 = ((r * r) * 0.125);
var gv: f32 = (NoV / ((NoV * (1.0 - k)) + k));
var gl: f32 = (NoL / ((NoL * (1.0 - k)) + k));
return (gv * gl);
}

fn F_Schlick(_arg_cosTheta: f32, _arg_F0: vec3f) -> vec3f {
var cosTheta: f32 = _arg_cosTheta;
var F0: vec3f = _arg_F0;

return (F0 + ((1.0 - F0) * pow(clamp((1.0 - cosTheta), 0.0, 1.0), 5.0)));
}

fn shadeSolid(_arg_p: vec3f, _arg_n: vec3f, _arg_rd: vec3f, _arg_hit: HitInfo, _arg_L: LightRig, _arg_bgCol: vec3f, _arg_t: f32) -> vec3f {
var p: vec3f = _arg_p;
var n: vec3f = _arg_n;
var rd: vec3f = _arg_rd;
var hit: HitInfo = _arg_hit;
var L: LightRig = _arg_L;
var bgCol: vec3f = _arg_bgCol;
var t: f32 = _arg_t;

var v: vec3f = (-rd);
if ((hit.matId == MAT_GROUND)) {
var distCam: f32 = length((p.xz - vec2f(0.0, 0.3)));
var dofSoft: f32 = smoothstep(3.8, 1.3, distCam);
var e: f32 = 0.006;
var b0: f32 = ((fbm2((p.xz * 24.0)) * 0.65) + (noise2((p.xz * 72.0)) * 0.35));
var bx: f32 = ((fbm2(((p.xz + vec2f(e, 0.0)) * 24.0)) * 0.65) + (noise2(((p.xz + vec2f(e, 0.0)) * 72.0)) * 0.35));
var bz: f32 = ((fbm2(((p.xz + vec2f(0.0, e)) * 24.0)) * 0.65) + (noise2(((p.xz + vec2f(0.0, e)) * 72.0)) * 0.35));
var bump: vec3f = ((vec3f(((b0 - bx) / e), 0.0, ((b0 - bz) / e)) * 0.022) * dofSoft);
n = normalize((n + bump));
} else {
if ((hit.matId == MAT_OLIVE)) {
var e: f32 = 0.004;
var b0: f32 = ((noise3((p * 68.0)) * 0.6) + (noise3((p * 150.0)) * 0.4));
var bx: f32 = ((noise3(((p + vec3f(e, 0.0, 0.0)) * 68.0)) * 0.6) + (noise3(((p + vec3f(e, 0.0, 0.0)) * 150.0)) * 0.4));
var by: f32 = ((noise3(((p + vec3f(0.0, e, 0.0)) * 68.0)) * 0.6) + (noise3(((p + vec3f(0.0, e, 0.0)) * 150.0)) * 0.4));
var bz: f32 = ((noise3(((p + vec3f(0.0, 0.0, e)) * 68.0)) * 0.6) + (noise3(((p + vec3f(0.0, 0.0, e)) * 150.0)) * 0.4));
n = normalize((n + (vec3f((b0 - bx), (b0 - by), (b0 - bz)) * 0.32)));
} else {
var b0: f32 = noise3((p * 95.0));
var bx: f32 = noise3(((p + vec3f(0.003, 0.0, 0.0)) * 95.0));
var by: f32 = noise3(((p + vec3f(0.0, 0.003, 0.0)) * 95.0));
n = normalize((n + (vec3f((b0 - bx), (b0 - by), 0.0) * 0.16)));
}
}
var albedo: vec3f = vec3f(0.10);
var rough: f32 = 0.65;
var metal: f32 = 0.0;
var cavity: f32 = 1.0;
if ((hit.matId == MAT_GROUND)) {
var rId: f32 = hit.aux;
var grit: f32 = fbm2((p.xz * 18.0));
var rockDark: vec3f = vec3f(0.048, 0.052, 0.058);
var rockLight: vec3f = vec3f(0.138, 0.135, 0.130);
var rockWarm: vec3f = vec3f(0.120, 0.104, 0.086);
albedo = mix(rockDark, rockLight, vec3f(((smoothstep(0.25, 0.85, rId) * 0.72) + (grit * 0.28))));
albedo = mix(albedo, rockWarm, vec3f((smoothstep(0.65, 0.95, fract((rId * 13.7))) * 0.35)));
rough = mix(0.58, 0.86, grit);
metal = 0.02;
} else {
if ((hit.matId == MAT_OLIVE)) {
var grime: f32 = fbm2(((p.xy * 12.0) + (p.z * 8.0)));
var oliveBase: vec3f = vec3f(0.175, 0.205, 0.088);
var oliveDark: vec3f = vec3f(0.080, 0.096, 0.044);
var edgeMetal: vec3f = vec3f(0.28, 0.29, 0.24);
cavity = mix(0.32, 1.0, hit.aux);
var edgeWear: f32 = ((smoothstep(0.62, 0.96, hit.aux) * smoothstep(0.55, 0.82, grime)) * 0.28);
albedo = mix(oliveDark, oliveBase, vec3f((cavity * (0.78 + (0.22 * grime)))));
albedo = mix(albedo, edgeMetal, vec3f(edgeWear));
rough = (mix(0.34, 0.56, (1.0 - (edgeWear * 1.4))) + ((1.0 - cavity) * 0.22));
metal = mix(0.18, 0.52, edgeWear);
} else {
if ((hit.matId == MAT_GUNMETAL)) {
var wear: f32 = fbm2(((p.xy * 22.0) + (p.z * 14.0)));
albedo = mix(vec3f(0.082, 0.088, 0.096), vec3f(0.18, 0.19, 0.20), vec3f((wear * 0.55)));
rough = mix(0.30, 0.48, wear);
metal = 0.76;
} else {
albedo = vec3f(0.58, 0.60, 0.62);
rough = 0.24;
metal = 0.92;
}
}
}
var shSolid: f32 = calcSolidShadow((p + (n * 0.004)), L.keyDir, 0.02, 3.2, 14.0);
var ao: f32 = (calcAO(p, n) * cavity);
var smokeTau: f32 = 0.0;
for (var i: i32 = 0; (i < 3); i = i + 1) {
var sd: f32 = (0.35 + (0.55 * f32(i)));
smokeTau = (smokeTau + (sampleSmokeShadow((p + (L.keyDir * sd)), t) * 0.20));
}
var shSmoke: f32 = exp(((-smokeTau) * 0.65));
var shaft: f32 = 1.0;
var shaftTint: vec3f = vec3f(1.0);
if (((hit.matId == MAT_GROUND) && (u.light_mode != 2))) {
var gRel: vec2f = (p.xz - vec2f(0.06, 0.24));
var beamDir: vec2f = normalize(vec2f(0.82, 0.57));
var across: f32 = abs(dot(gRel, vec2f((-beamDir.y), beamDir.x)));
var along: f32 = dot(gRel, beamDir);
var corridor: f32 = ((smoothstep(0.72, 0.14, across) * smoothstep((-1.45), (-0.25), along)) * smoothstep(1.85, 0.35, along));
shaft = mix(0.10, 1.55, corridor);
shaftTint = mix(vec3f(0.85, 0.90, 1.0), vec3f(1.12, 0.96, 0.72), vec3f(corridor));
}
var sh: f32 = ((shSolid * shSmoke) * shaft);
var h: vec3f = normalize((L.keyDir + v));
var NoL: f32 = max(dot(n, L.keyDir), 0.0);
var NoV: f32 = max(dot(n, v), 0.001);
var NoH: f32 = max(dot(n, h), 0.0);
var VoH: f32 = max(dot(v, h), 0.0);
var F0: vec3f = mix(vec3f(0.04), albedo, vec3f(metal));
var D: f32 = D_GGX(NoH, rough);
var G: f32 = G_SchlickGGX(NoV, NoL, rough);
var F: vec3f = F_Schlick(VoH, F0);
var spec: vec3f = (((D * G) * F) / max(((4.0 * NoV) * NoL), 0.001));
var kD: vec3f = ((1.0 - F) * (1.0 - metal));
var direct: vec3f = ((((((kD * albedo) / PI) + spec) * (L.keyCol * shaftTint)) * NoL) * sh);
var hr: vec3f = normalize((L.rimDir + v));
var fresnel: f32 = pow((1.0 - NoV), 3.8);
var rimFacing: f32 = smoothstep((-0.25), 0.85, dot(n, L.rimDir));
var rimSpec: f32 = (D_GGX(max(dot(n, hr), 0.0), max((rough * 0.85), 0.16)) * 0.25);
var rimLight: vec3f = ((((L.rimCol * ((fresnel * 0.48) + (rimSpec * (0.25 + (0.75 * metal))))) * rimFacing) * shSolid) * (0.30 + (0.70 * min(shaft, 1.2))));
var fillDir: vec3f = normalize(vec3f(0.55, 0.42, 0.72));
var fillNoL: f32 = max(dot(n, fillDir), 0.0);
var fillH: vec3f = normalize((fillDir + v));
var fillSpec: f32 = (D_GGX(max(dot(n, fillH), 0.0), max(rough, 0.25)) * 0.14);
var fillLight: vec3f = ((((((((kD * albedo) / PI) * 0.55) + (F0 * fillSpec)) * L.ambCool) * 1.45) * fillNoL) * ao);
var upMask: f32 = clamp((0.5 - (0.5 * n.y)), 0.0, 1.0);
var nearGround: f32 = exp(((-max(p.y, 0.0)) * 1.8));
var bounce: vec3f = ((((((albedo * (1.0 - (metal * 0.5))) * L.ambWarm) * upMask) * nearGround) * 0.60) * ao);
var hemi: vec3f = (((mix((L.ambCool * 0.35), (L.ambCool * 0.95), vec3f((0.5 + (0.5 * n.y)))) * albedo) * (1.0 - (metal * 0.65))) * ao);
var col: vec3f = ((((direct + rimLight) + fillLight) + bounce) + hemi);
if ((hit.matId == MAT_GROUND)) {
var dist: f32 = length((p.xz - vec2f(0.0, 0.25)));
var farFade: f32 = smoothstep(1.45, 4.10, dist);
var backFade: f32 = smoothstep((-0.35), (-2.25), p.z);
var blendBg: f32 = clamp(max(farFade, (backFade * 0.92)), 0.0, 1.0);
col = mix(col, bgCol, vec3f(blendBg));
}
return col;
}

fn marchSmokePlume(_arg_ro: vec3f, _arg_rd: vec3f, _arg_tMax: f32, _arg_jitter: f32, _arg_L: LightRig, _arg_t: f32, outScatter: ptr<function, vec3f>, outTrans: ptr<function, f32>) {
var ro: vec3f = _arg_ro;
var rd: vec3f = _arg_rd;
var tMax: f32 = _arg_tMax;
var jitter: f32 = _arg_jitter;
var L: LightRig = _arg_L;
var t: f32 = _arg_t;

(*outScatter) = vec3f(0.0);
(*outTrans) = 1.0;
var bMin: vec3f = vec3f((-2.15), 0.45, (-1.15));
var bMax: vec3f = vec3f(0.55, 2.85, 1.05);
var hitBox: vec2f = intersectBox(ro, rd, bMin, bMax);
var tStart: f32 = hitBox.x;
var tEnd: f32 = min(hitBox.y, tMax);
if ((tStart >= tEnd)) {
return;
}
let STEPS: i32 = 64;
var stepLen: f32 = ((tEnd - tStart) / f32(STEPS));
var rayT: f32 = (tStart + (jitter * stepLen));
var cosTheta: f32 = dot(rd, L.keyDir);
var hgFwd: f32 = hgPhase(cosTheta, 0.74);
var hgBack: f32 = hgPhase(cosTheta, (-0.22));
var sigmaT: f32 = 3.15;
for (var i: i32 = 0; (i < STEPS); i = i + 1) {
if (((*outTrans) < 0.012)) {
break;
}
var p: vec3f = (ro + (rd * rayT));
var age: f32 = 0.0;
var dens: f32 = sampleSmoke(p, t, &age);
if ((dens > 0.005)) {
var tauL: f32 = 0.0;
var sDist: f32 = 0.042;
for (var j: i32 = 0; (j < 6); j = j + 1) {
var sd: f32 = sampleSmokeShadow((p + (L.keyDir * sDist)), t);
tauL = (tauL + ((sd * sDist) * 1.45));
sDist = (sDist * 1.72);
}
var dLight: f32 = sampleSmokeShadow((p + (L.keyDir * 0.055)), t);
var ridgeSlope: f32 = clamp((((dens - dLight) * 0.28) + 0.5), 0.0, 1.0);
var T_direct: f32 = exp(((-tauL) * 2.15));
var T_multi: f32 = ((0.24 * exp(((-tauL) * 0.58))) + (0.055 * exp(((-tauL) * 0.16))));
var directAtten: f32 = (T_direct + T_multi);
var powder: f32 = (1.0 - (0.68 * exp(((-dens) * 1.35))));
var relief: f32 = mix(0.45, 1.25, ridgeSlope);
var backlitRim: f32 = (exp(((-tauL) * 1.35)) * smoothstep(0.10, (-0.88), p.x));
var thinSubsurf: f32 = max((exp(((-tauL) * 0.72)) - exp(((-tauL) * 2.40))), 0.0);
var ridgeCol: vec3f = mix(vec3f(0.76, 0.78, 0.82), (L.keyCol * 0.36), vec3f(clamp((T_direct * 1.4), 0.0, 1.0)));
var directLight: vec3f = ((((ridgeCol * directAtten) * relief) * (0.42 + (hgBack * 1.85))) * mix(0.65, 1.0, powder));
var goldenRim: vec3f = (L.rimCol * ((backlitRim * (0.35 + ((hgFwd * 1.65) * L.mieBoost))) + ((thinSubsurf * 0.62) * L.mieBoost)));
var topAO: f32 = smoothstep(0.72, 2.25, p.y);
var creviceAO: f32 = mix(0.32, 1.0, clamp(((ridgeSlope * 0.7) + (exp(((-dens) * 0.38)) * 0.3)), 0.0, 1.0));
var coolAmbient: vec3f = (mix((L.ambCool * 0.34), (L.ambCool * 1.18), vec3f(topAO)) * creviceAO);
var bounceMask: f32 = (exp(((-max((p.y - 0.85), 0.0)) * 1.75)) * smoothstep(0.45, (-0.75), p.x));
var groundBounce: vec3f = ((L.ambWarm * bounceMask) * 0.24);
var smokeAlbedo: vec3f = mix(vec3f(0.62, 0.65, 0.69), vec3f(0.72, 0.73, 0.75), vec3f(age));
var scatterCol: vec3f = ((smokeAlbedo * ((directLight + coolAmbient) + groundBounce)) + (goldenRim * 0.68));
var stepTrans: f32 = exp((((-dens) * stepLen) * sigmaT));
(*outScatter) = ((*outScatter) + (((*outTrans) * (1.0 - stepTrans)) * scatterCol));
(*outTrans) = ((*outTrans) * stepTrans);
}
rayT = (rayT + stepLen);
}
}

fn evalDustMotes(_arg_uv: vec2f, _arg_t: f32, _arg_L: LightRig, _arg_smokeTrans: f32) -> vec3f {
var uv: vec2f = _arg_uv;
var t: f32 = _arg_t;
var L: LightRig = _arg_L;
var smokeTrans: f32 = _arg_smokeTrans;

var col: vec3f = vec3f(0.0);
var zoneLeft: f32 = ((smoothstep(0.06, (-0.34), uv.x) * smoothstep((-0.28), 0.08, uv.y)) * smoothstep(0.42, 0.02, uv.y));
var zoneVent: f32 = exp((-length(((uv - vec2f((-0.08), 0.02)) * vec2f(3.5, 4.5)))));
var plumeMask: f32 = clamp(max(zoneLeft, (zoneVent * 0.65)), 0.0, 1.0);
if ((plumeMask < 0.01)) {
return col;
}
for (var layer: i32 = 0; (layer < 2); layer = layer + 1) {
var fl: f32 = f32(layer);
var scale: f32 = select(38.0, 22.0, (layer == 0));
var drift: vec2f = ((vec2f((-0.16), 0.22) * t) * (0.65 + (0.35 * fl)));
var p: vec2f = ((uv * scale) - drift);
var id: vec2f = floor(p);
var f: vec2f = (fract(p) - 0.5);
var h: f32 = hash12((id + (fl * 47.3)));
if ((h > 0.84)) {
var off: vec2f = ((hash22((id + (fl * 91.1))) - 0.5) * 0.66);
var d: f32 = length((f - off));
var rad: f32 = mix(0.024, 0.068, fract((h * 19.7)));
var speck: f32 = smoothstep(rad, (rad * 0.18), d);
var moteCol: vec3f = mix((L.keyCol * 0.38), (L.rimCol * 0.62), vec3f(fract((h * 7.3))));
col = (col + (((speck * plumeMask) * moteCol) * (0.25 + (0.75 * smokeTrans))));
}
}
return col;
}

fn acesToneMap(_arg_x: vec3f) -> vec3f {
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
var uv: vec2f = ((gFragCoord - (0.5 * u.res.xy)) / u.res.y);
var t: f32 = u.time;
var ro: vec3f;
var ta: vec3f;
var fl: f32;
if ((u.cam_mode == 1)) {
ta = (GREN_POS + vec3f((-0.08), 0.85, 0.02));
ro = (ta + vec3f((-0.06), 0.07, 1.38));
fl = 1.46;
} else {
ta = vec3f((-0.03), 0.72, 0.0);
ro = vec3f((-0.05), 0.88, 3.52);
fl = 1.40;
}
var ww: vec3f = normalize((ta - ro));
var uu: vec3f = normalize(cross(ww, vec3f(0.0, 1.0, 0.0)));
var vv: vec3f = cross(uu, ww);
var rd: vec3f = normalize((((uv.x * uu) + (uv.y * vv)) + (fl * ww)));
var L: LightRig = getLightRig(u.light_mode);
var tHit: f32 = 12.0;
var hitSolid: bool = false;
var hit: HitInfo;
hit.d = 1e5;
hit.matId = MAT_GROUND;
hit.aux = 0.0;
var rayT: f32 = 0.05;
for (var i: i32 = 0; (i < 110); i = i + 1) {
var p: vec3f = (ro + (rd * rayT));
var h: HitInfo = mapScene(p);
if ((h.d < (0.0008 * max(1.0, (rayT * 0.5))))) {
tHit = rayT;
hit = h;
hitSolid = true;
break;
}
rayT = (rayT + h.d);
if ((rayT > 12.0)) {
break;
}
}
var bgCol: vec3f = evalBackground(rd, uv, L);
var sceneCol: vec3f = bgCol;
if (hitSolid) {
var p: vec3f = (ro + (rd * tHit));
var eps: f32 = select(0.0012, 0.0025, (hit.matId == MAT_GROUND));
var n: vec3f = calcNormal(p, eps);
sceneCol = shadeSolid(p, n, rd, hit, L, bgCol, t);
}
var jitter: f32 = ign(gFragCoord);
var smokeLight: vec3f;
var smokeTrans: f32;
marchSmokePlume(ro, rd, tHit, jitter, L, t, &smokeLight, &smokeTrans);
var col: vec3f = ((sceneCol * smokeTrans) + smokeLight);
col = (col + evalDustMotes(uv, t, L, smokeTrans));
col = (col * 0.94);
col = acesToneMap(col);
col = min(col, vec3f(0.985));
var vig: f32 = (1.0 - (0.16 * dot(uv, uv)));
col = (col * clamp(vig, 0.82, 1.0));
col = pow(max(col, vec3f(0.0)), vec3f((1.0 / 2.2)));
col = max(col, vec3f(0.016));
if ((u.light_mode == 1)) {
var lum: f32 = dot(col, vec3f(0.2126, 0.7152, 0.0722));
col = vec3f(lum);
}
fragColor = vec4f(col, 1.0);
}
return fragColor;
}
