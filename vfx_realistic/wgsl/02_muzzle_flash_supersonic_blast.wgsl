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

const MAT_BRAKE: f32 = 1.0;

const MAT_BARREL: f32 = 2.0;

const MAT_HANDGUARD: f32 = 3.0;

const MAT_POLYMER: f32 = 4.0;

const MAT_FLOOR: f32 = 5.0;

var<private> gPulse: f32;

var<private> gRecoil: f32;

var<private> gFlashScale: f32;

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

fn fbm3(_arg_p: vec3f) -> f32 {
var p: vec3f = _arg_p;

var v: f32 = 0.0;
var a: f32 = 0.52;
var rot: mat3x3f = mat3x3f(0.80, 0.60, 0.00, (-0.60), 0.80, 0.00, 0.00, 0.00, 1.00);
for (var i: i32 = 0; (i < 4); i = i + 1) {
v = (v + (a * noise3(p)));
p = (((rot * p) * 2.04) + vec3f(17.1, 31.7, 11.3));
a = (a * 0.5);
}
return v;
}

fn fbm3Fast(_arg_p: vec3f) -> f32 {
var p: vec3f = _arg_p;

var v: f32 = 0.0;
var a: f32 = 0.54;
for (var i: i32 = 0; (i < 3); i = i + 1) {
v = (v + (a * noise3(p)));
p = ((p * 2.11) + vec3f(13.7, 29.3, 7.1));
a = (a * 0.48);
}
return v;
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

fn sdBox(_arg_p: vec3f, _arg_b: vec3f) -> f32 {
var p: vec3f = _arg_p;
var b: vec3f = _arg_b;

var q: vec3f = (abs(p) - b);
return (length(max(q, vec3f(0.0))) + min(max(q.x, max(q.y, q.z)), 0.0));
}

fn sdRoundBox(_arg_p: vec3f, _arg_b: vec3f, _arg_r: f32) -> f32 {
var p: vec3f = _arg_p;
var b: vec3f = _arg_b;
var r: f32 = _arg_r;

var q: vec3f = ((abs(p) - b) + r);
return ((length(max(q, vec3f(0.0))) + min(max(q.x, max(q.y, q.z)), 0.0)) - r);
}

fn sdCylX(_arg_p: vec3f, _arg_h: f32, _arg_r: f32) -> f32 {
var p: vec3f = _arg_p;
var h: f32 = _arg_h;
var r: f32 = _arg_r;

var d: vec2f = (abs(vec2f(length(p.yz), p.x)) - vec2f(r, h));
return (min(max(d.x, d.y), 0.0) + length(max(d, vec2f(0.0))));
}

fn sdCylY(_arg_p: vec3f, _arg_h: f32, _arg_r: f32) -> f32 {
var p: vec3f = _arg_p;
var h: f32 = _arg_h;
var r: f32 = _arg_r;

var d: vec2f = (abs(vec2f(length(p.xz), p.y)) - vec2f(r, h));
return (min(max(d.x, d.y), 0.0) + length(max(d, vec2f(0.0))));
}

fn sdCylZ(_arg_p: vec3f, _arg_h: f32, _arg_r: f32) -> f32 {
var p: vec3f = _arg_p;
var h: f32 = _arg_h;
var r: f32 = _arg_r;

var d: vec2f = (abs(vec2f(length(p.xy), p.z)) - vec2f(r, h));
return (min(max(d.x, d.y), 0.0) + length(max(d, vec2f(0.0))));
}

fn opU(_arg_a: vec2f, _arg_b: vec2f) -> vec2f {
var a: vec2f = _arg_a;
var b: vec2f = _arg_b;

return select(b, a, (a.x < b.x));
}

fn mapScene(_arg_p: vec3f) -> vec2f {
var p: vec3f = _arg_p;

var floorNoise: f32 = ((noise3(vec3f((p.xz * 2.5), 1.0)) - 0.5) * 0.008);
var dFloor: f32 = ((p.y + 0.88) + floorNoise);
var res: vec2f = vec2f(dFloor, MAT_FLOOR);
var rp: vec3f = (p - vec3f(gRecoil, 0.14, 0.0));
var dRifleBound: f32 = sdBox((rp - vec3f(0.32, (-0.14), 0.0)), vec3f(1.36, 0.88, 0.30));
if ((dRifleBound > 0.025)) {
return select(res, vec2f(dRifleBound, MAT_FLOOR), (dRifleBound < res.x));
}
{
var outerCyl: f32 = (sdCylX((rp - vec3f((-0.41), 0.0, 0.0)), 0.39, 0.120) - 0.004);
var crownRing: f32 = (sdCylX((rp - vec3f((-0.77), 0.0, 0.0)), 0.032, 0.126) - 0.004);
outerCyl = smin(outerCyl, crownRing, 0.008);
var diagAbs: vec2f = abs(rp.yz);
var bridgeP: vec3f = vec3f((rp.x + 0.41), (diagAbs.x - 0.076), (diagAbs.y - 0.076));
var dBridges: f32 = sdRoundBox(bridgeP, vec3f(0.39, 0.028, 0.028), 0.006);
outerCyl = smin(outerCyl, dBridges, 0.006);
var ringIdx: f32 = clamp(floor(((rp.x + 0.84) / 0.22)), 0.0, 3.0);
var xRing: f32 = ((-0.73) + (ringIdx * 0.22));
var dxRing: f32 = (rp.x - xRing);
var ang: f32 = atan2(rp.z, rp.y);
var sector: f32 = (PI * 0.25);
var aFold: f32 = (((ang + (sector * 0.5)) - sector*floor((ang + (sector * 0.5))/sector)) - (sector * 0.5));
var rad: f32 = length(rp.yz);
var y_s: f32 = (rad * cos(aFold));
var z_s: f32 = (rad * sin(aFold));
var qSp: vec3f = vec3f(abs(dxRing), (y_s - 0.094), abs(z_s));
var sp1: f32 = (((qSp.x * 0.85) + (qSp.y * 0.52)) - 0.062);
var sp2: f32 = (((qSp.z * 0.85) + (qSp.y * 0.52)) - 0.062);
var spBase: f32 = (-qSp.y);
var dSpike: f32 = (max(max(sp1, sp2), spBase) - 0.0025);
var dBody: f32 = smin(outerCyl, dSpike, 0.007);
var innerBore: f32 = sdCylX((rp - vec3f((-0.42), 0.0, 0.0)), 0.44, 0.076);
dBody = smax(dBody, (-innerBore), 0.004);
var portIdx: f32 = clamp(floor(((rp.x + 0.73) / 0.22)), 0.0, 2.0);
var xPort: f32 = ((-0.62) + (portIdx * 0.22));
var dxPort: f32 = abs((rp.x - xPort));
var dPortZ: f32 = max((((dxPort * 1.12) + (abs(rp.y) * 1.02)) - 0.076), (abs(rp.z) - 0.25));
var dPortY: f32 = max((((dxPort * 1.12) + (abs(rp.z) * 1.02)) - 0.076), (abs(rp.y) - 0.25));
var dPorts: f32 = min(dPortZ, dPortY);
var dBrake: f32 = smax(dBody, (-dPorts), 0.004);
res = opU(res, vec2f(dBrake, MAT_BRAKE));
}
{
var collar1: f32 = (sdCylX((rp - vec3f(0.03, 0.0, 0.0)), 0.062, 0.116) - 0.003);
var collar2: f32 = (sdCylX((rp - vec3f(0.11, 0.0, 0.0)), 0.036, 0.100) - 0.003);
var groove1: f32 = sdCylX((rp - vec3f(0.015, 0.0, 0.0)), 0.006, 0.125);
var groove2: f32 = sdCylX((rp - vec3f(0.075, 0.0, 0.0)), 0.006, 0.120);
var dCollar: f32 = smin(collar1, collar2, 0.004);
dCollar = max(dCollar, (-min(groove1, groove2)));
var barrel: f32 = sdCylX((rp - vec3f(0.30, 0.0, 0.0)), 0.20, 0.070);
var nut: f32 = (sdCylX((rp - vec3f(0.43, 0.0, 0.0)), 0.032, 0.092) - 0.004);
var dBarrel: f32 = smin(dCollar, min(barrel, nut), 0.004);
res = opU(res, vec2f(dBarrel, MAT_BARREL));
}
{
var hp: vec3f = (rp - vec3f(0.98, (-0.01), 0.0));
var mainBox: f32 = sdRoundBox(hp, vec3f(0.54, 0.148, 0.116), 0.014);
var chamf: f32 = (((abs(hp.y) + abs(hp.z)) * 0.7071) - 0.168);
var dGuard: f32 = smax(mainBox, chamf, 0.008);
var frontHole: f32 = sdCylX((rp - vec3f(0.45, 0.0, 0.0)), 0.06, 0.088);
dGuard = smax(dGuard, (-frontHole), 0.004);
var sideRailP: vec3f = (rp - vec3f(1.00, 0.0, 0.0));
var sideRail: f32 = sdRoundBox(vec3f(sideRailP.x, sideRailP.y, (abs(sideRailP.z) - 0.118)), vec3f(0.46, 0.056, 0.022), 0.004);
var railSlotX: f32 = max((abs((((rp.x + 0.022) - 0.044*floor((rp.x + 0.022)/0.044)) - 0.022)) - 0.011), (abs((rp.x - 1.00)) - 0.44));
var sideSlotCut: f32 = max(railSlotX, max((abs(rp.y) - 0.068), (0.122 - abs(rp.z))));
sideRail = max(sideRail, (-sideSlotCut));
dGuard = smin(dGuard, sideRail, 0.003);
var topRail: f32 = sdRoundBox((rp - vec3f(0.98, 0.156, 0.0)), vec3f(0.52, 0.022, 0.056), 0.004);
var topSlotCut: f32 = max(railSlotX, max((0.158 - rp.y), (abs(rp.z) - 0.068)));
topRail = max(topRail, (-topSlotCut));
dGuard = smin(dGuard, topRail, 0.003);
var vIdx: f32 = clamp(floor(((rp.x - 0.62) / 0.13)), 0.0, 4.0);
var vx: f32 = (rp.x - (0.685 + (vIdx * 0.13)));
var ventUp: f32 = sdRoundBox(vec3f(vx, (rp.y - 0.095), (abs(rp.z) - 0.096)), vec3f(0.042, 0.018, 0.045), 0.008);
var ventDn: f32 = sdRoundBox(vec3f(vx, (rp.y + 0.095), (abs(rp.z) - 0.096)), vec3f(0.042, 0.018, 0.045), 0.008);
dGuard = smax(dGuard, (-min(ventUp, ventDn)), 0.003);
var bolt: f32 = sdCylZ(vec3f((rp.x - 0.56), (rp.y + 0.01), (abs(rp.z) - 0.115)), 0.018, 0.022);
var boltRecess: f32 = sdCylZ(vec3f((rp.x - 0.56), (rp.y + 0.01), (abs(rp.z) - 0.132)), 0.010, 0.010);
dGuard = min(dGuard, max(bolt, (-boltRecess)));
var sp: vec3f = (rp - vec3f(0.55, 0.25, 0.0));
var sightBase: f32 = sdRoundBox((sp - vec3f(0.0, (-0.055), 0.0)), vec3f(0.062, 0.034, 0.056), 0.006);
var sightStem: f32 = sdRoundBox((sp - vec3f((-0.005), 0.025, 0.0)), vec3f(0.036, 0.062, 0.042), 0.005);
var earOuter: f32 = sdCylX((sp - vec3f((-0.005), 0.125, 0.0)), 0.026, 0.060);
var earInner: f32 = sdCylX((sp - vec3f((-0.005), 0.132, 0.0)), 0.050, 0.036);
var earTopCut: f32 = (-(sp.y - 0.165));
var ears: f32 = max(max(earOuter, (-earInner)), (-earTopCut));
var postPin: f32 = sdCylY((sp - vec3f((-0.005), 0.115, 0.0)), 0.036, 0.008);
var dSight: f32 = min(min(smin(sightBase, sightStem, 0.006), ears), postPin);
dGuard = min(dGuard, dSight);
var op: vec3f = (rp - vec3f(1.16, 0.29, 0.0));
var opticOuter: f32 = sdCylX(op, 0.12, 0.098);
var opticInner: f32 = sdCylX(op, 0.14, 0.076);
var opticMount: f32 = sdRoundBox((op - vec3f(0.0, (-0.10), 0.0)), vec3f(0.08, 0.045, 0.058), 0.006);
var dOptic: f32 = min(max(opticOuter, (-opticInner)), opticMount);
dGuard = min(dGuard, dOptic);
res = opU(res, vec2f(dGuard, MAT_HANDGUARD));
}
{
var clampBlk: f32 = sdRoundBox((rp - vec3f(0.71, (-0.175), 0.0)), vec3f(0.142, 0.042, 0.080), 0.008);
var clampBolt: f32 = sdCylZ(vec3f((rp.x - 0.78), (rp.y + 0.175), (abs(rp.z) - 0.080)), 0.012, 0.018);
var gp: vec3f = (rp - vec3f(0.72, (-0.50), 0.0));
var gripR: f32 = mix(0.092, 0.104, smoothstep(0.28, (-0.28), gp.y));
var ribMask: f32 = (smoothstep((-0.24), (-0.18), gp.y) * smoothstep(0.16, 0.08, gp.y));
var ribs: f32 = ((sin((gp.y * 105.0)) * 0.004) * ribMask);
var dGrip: f32 = (sdCylY(gp, 0.29, (gripR + ribs)) - 0.012);
dGrip = smin(dGrip, min(clampBlk, clampBolt), 0.015);
var mp: vec3f = (rp - vec3f(1.14, (-0.54), 0.0));
mp = vec3f((mp.x - ((mp.y * mp.y) * 0.20)), (mp).y, (mp).z);
var magBody: f32 = (sdRoundBox(mp, vec3f(0.102, 0.37, 0.054), 0.012) + (sin((mp.y * 42.0)) * 0.0025));
var basePlate: f32 = sdRoundBox((mp - vec3f((-0.01), (-0.36), 0.0)), vec3f(0.122, 0.026, 0.064), 0.006);
var dMag: f32 = smin(magBody, basePlate, 0.008);
res = opU(res, vec2f(min(dGrip, dMag), MAT_POLYMER));
}
return res;
}

fn calcNormal(_arg_p: vec3f) -> vec3f {
var p: vec3f = _arg_p;

let h: f32 = 0.0008;
let k: vec2f = vec2f(1.0, (-1.0));
return normalize(((((k.xyy * mapScene((p + (k.xyy * h))).x) + (k.yyx * mapScene((p + (k.yyx * h))).x)) + (k.yxy * mapScene((p + (k.yxy * h))).x)) + (k.xxx * mapScene((p + (k.xxx * h))).x)));
}

fn calcAO(_arg_p: vec3f, _arg_n: vec3f) -> f32 {
var p: vec3f = _arg_p;
var n: vec3f = _arg_n;

var occ: f32 = 0.0;
var sca: f32 = 1.0;
for (var i: i32 = 0; (i < 5); i = i + 1) {
var h: f32 = (0.012 + (0.030 * f32(i)));
var d: f32 = mapScene((p + (n * h))).x;
occ = (occ + ((h - d) * sca));
sca = (sca * 0.72);
}
return clamp((1.0 - (2.6 * occ)), 0.08, 1.0);
}

fn calcSoftShadow(_arg_ro: vec3f, _arg_rd: vec3f, _arg_tmin: f32, _arg_tmax: f32, _arg_k: f32) -> f32 {
var ro: vec3f = _arg_ro;
var rd: vec3f = _arg_rd;
var tmin: f32 = _arg_tmin;
var tmax: f32 = _arg_tmax;
var k: f32 = _arg_k;

var res: f32 = 1.0;
var t: f32 = tmin;
for (var i: i32 = 0; (i < 24); i = i + 1) {
var h: f32 = mapScene((ro + (rd * t))).x;
res = min(res, ((k * h) / t));
t = (t + clamp(h, 0.012, 0.14));
if (((res < 0.005) || (t > tmax))) {
break;
}
}
return clamp(res, 0.0, 1.0);
}

fn blackbodyFire(_arg_t: f32) -> vec3f {
var t: f32 = _arg_t;

t = clamp(t, 0.0, 1.0);
var c0: vec3f = vec3f(0.50, 0.07, 0.006);
var c1: vec3f = vec3f(1.85, 0.48, 0.035);
var c2: vec3f = vec3f(3.40, 1.75, 0.32);
var c3: vec3f = vec3f(5.20, 4.00, 2.20);
var col: vec3f = mix(c0, c1, vec3f(smoothstep(0.0, 0.34, t)));
col = mix(col, c2, vec3f(smoothstep(0.28, 0.68, t)));
col = mix(col, c3, vec3f(smoothstep(0.62, 1.0, t)));
return col;
}

fn sampleBlastVolume(_arg_p: vec3f) -> vec2f {
var p: vec3f = _arg_p;

var openBoost: f32 = (1.0 + (0.20 * u.open));
var bp: vec3f = (p - vec3f(gRecoil, 0.14, 0.0));
var flame: f32 = 0.0;
var smoke: f32 = 0.0;
var tFlow: f32 = (u.time * 2.2);
var nCoord: vec3f = ((bp * 3.4) + vec3f((tFlow * 0.5), ((-tFlow) * 0.9), (tFlow * 0.2)));
var n1: f32 = fbm3Fast(nCoord);
var n2: f32 = fbm3Fast((((bp * 7.2) + vec3f((tFlow * 1.4), ((-tFlow) * 1.3), ((-tFlow) * 0.4))) + (n1 * 0.85)));
var billow: f32 = smoothstep(0.26, 0.82, ((n1 * 0.62) + (n2 * 0.38)));
if (((bp.x > (-0.82)) && (bp.x < (-0.06)))) {
var rBore: f32 = length(bp.yz);
var boreMask: f32 = ((smoothstep(0.076, 0.018, rBore) * smoothstep((-0.82), (-0.76), bp.x)) * smoothstep((-0.06), (-0.14), bp.x));
var portPulse: f32 = (0.82 + (0.18 * sin(((bp.x * 28.0) - (u.time * 20.0)))));
flame = (flame + ((boreMask * (4.6 + (1.8 * n2))) * portPulse));
}
if (((bp.x < (-0.74)) && (bp.x > (-2.15)))) {
var dx: f32 = ((-0.76) - bp.x);
var jetR: f32 = (mix(0.048, 0.014, clamp((dx * 0.72), 0.0, 1.0)) * openBoost);
var rJet: f32 = length((bp.yz + (((vec2f(n1, n2) - 0.5) * 0.022) * dx)));
var coreJet: f32 = exp(((-(rJet * rJet)) / ((jetR * jetR) + 0.00025)));
var axialFade: f32 = (smoothstep(0.0, 0.04, dx) * exp(((-dx) * 1.45)));
var machDiamonds: f32 = (0.70 + (0.48 * pow(max(0.0, cos(((dx * 28.0) - (u.time * 24.0)))), 2.0)));
flame = (flame + (((coreJet * axialFade) * machDiamonds) * 4.4));
var shearJet: f32 = exp(((-(rJet * rJet)) / (((jetR * jetR) * 3.8) + 0.0008)));
flame = (flame + (((shearJet * axialFade) * 0.75) * (0.65 + (0.35 * n2))));
}
var rAxis: f32 = length(bp.yz);
var inFrontOfBrake: f32 = ((smoothstep((-0.84), (-0.70), bp.x) * smoothstep(0.55, 0.25, bp.x)) * smoothstep((-0.02), 0.08, bp.z));
var brakeKeepout: f32 = (1.0 - (inFrontOfBrake * smoothstep(0.28, 0.12, abs(bp.y))));
if ((brakeKeepout > 0.01)) {
var urDir: vec3f = normalize(vec3f(0.72, 0.69, (-0.12)));
var urOff: vec3f = (bp - vec3f((-0.08), 0.06, (-0.06)));
var urProj: f32 = dot(urOff, urDir);
var urPerp: vec3f = (urOff - (urDir * clamp(urProj, 0.0, (0.46 * openBoost))));
var dUR: f32 = (length(urPerp) + ((billow - 0.5) * 0.11));
var urFlame: f32 = ((smoothstep((0.15 * openBoost), 0.015, dUR) * smoothstep(0.48, 0.04, urProj)) * smoothstep((-0.02), 0.06, urProj));
flame = (flame + ((urFlame * (1.25 + (0.85 * n2))) * brakeKeepout));
var vp: vec3f = (bp - vec3f((-0.34), 0.0, (-0.02)));
var rVert: f32 = length(vec2f((vp.x * 1.65), (vp.z * 2.1)));
var vertFlame: f32 = ((exp((((-rVert) * rVert) * 16.0)) * smoothstep((0.36 * openBoost), 0.12, (abs(vp.y) + ((billow - 0.5) * 0.14)))) * smoothstep(0.08, 0.16, abs(vp.y)));
flame = (flame + ((vertFlame * (1.15 + (0.8 * n2))) * brakeKeepout));
}
if ((brakeKeepout > 0.01)) {
var upBase: vec3f = (p - vec3f(((-0.24) + gRecoil), 0.24, (-0.14)));
var upH: f32 = clamp((upBase.y / 0.95), 0.0, 1.0);
var upCenter: vec3f = vec3f(((-0.18) * upH), upBase.y, ((-0.08) * upH));
var upRad: f32 = (mix(0.13, 0.30, pow(upH, 0.72)) * openBoost);
var dUp: f32 = (length(((upBase - upCenter) * vec3f(1.1, 0.0, 1.35))) - upRad);
var upMask: f32 = (smoothstep((-0.04), 0.12, upBase.y) * smoothstep(1.02, 0.52, upBase.y));
var upDens: f32 = (smoothstep(0.10, (-0.10), (dUp + ((billow - 0.48) * 0.24))) * upMask);
smoke = (smoke + (upDens * 1.65));
var urP: vec3f = (p - vec3f((0.08 + gRecoil), 0.42, (-0.14)));
var dURS: f32 = (length((urP * vec3f(1.15, 1.25, 1.45))) - (0.20 * openBoost));
smoke = (smoke + (smoothstep(0.09, (-0.09), (dURS + ((billow - 0.48) * 0.20))) * 1.45));
var dnBase: vec3f = (p - vec3f(((-0.14) + gRecoil), 0.02, (-0.10)));
var dnH: f32 = clamp(((-dnBase.y) / 0.92), 0.0, 1.0);
var dnCenter: vec3f = vec3f((0.18 * dnH), dnBase.y, (0.02 * dnH));
var dnRad: f32 = (mix(0.11, 0.22, pow(dnH, 0.75)) * openBoost);
var dDn: f32 = (length(((dnBase - dnCenter) * vec3f(1.15, 0.0, 1.35))) - dnRad);
var dnMask: f32 = (smoothstep(0.04, (-0.08), dnBase.y) * smoothstep((-0.96), (-0.78), dnBase.y));
var dnDens: f32 = (smoothstep(0.09, (-0.09), (dDn + ((billow - 0.46) * 0.22))) * dnMask);
smoke = (smoke + (dnDens * 1.85));
var flBase: vec3f = (p - vec3f((0.04 + gRecoil), (-0.83), (-0.08)));
var dFl: f32 = (length(vec2f((length(flBase.xz) * 0.95), (flBase.y * 2.8))) - (0.25 * openBoost));
var flDens: f32 = (smoothstep(0.10, (-0.08), (dFl + ((billow - 0.48) * 0.18))) * smoothstep((-0.90), (-0.84), p.y));
smoke = (smoke + (flDens * 1.60));
var llP: vec3f = (p - vec3f(((-0.36) + gRecoil), (-0.22), (-0.12)));
var dLL: f32 = (length((llP * vec3f(1.15, 1.30, 1.45))) - (0.18 * openBoost));
smoke = (smoke + (smoothstep(0.09, (-0.08), (dLL + ((billow - 0.46) * 0.20))) * 1.25));
var wispP: vec3f = (p - vec3f(((-0.56) + gRecoil), 0.50, (-0.22)));
var dWisp: f32 = (length((wispP * vec3f(0.95, 0.85, 1.2))) - (0.34 * openBoost));
smoke = (smoke + (smoothstep(0.14, (-0.10), (dWisp + ((n1 - 0.46) * 0.34))) * 0.42));
smoke = (smoke * brakeKeepout);
}
flame = (flame * (gPulse * gFlashScale));
smoke = (smoke * (0.88 + (0.12 * gPulse)));
return vec2f(max(smoke, 0.0), max(flame, 0.0));
}

fn intersectBox(_arg_ro: vec3f, _arg_rd: vec3f, _arg_bmin: vec3f, _arg_bmax: vec3f) -> vec2f {
var ro: vec3f = _arg_ro;
var rd: vec3f = _arg_rd;
var bmin: vec3f = _arg_bmin;
var bmax: vec3f = _arg_bmax;

var invR: vec3f = (1.0 / rd);
var t0: vec3f = ((bmin - ro) * invR);
var t1: vec3f = ((bmax - ro) * invR);
var tmin: vec3f = min(t0, t1);
var tmax: vec3f = max(t0, t1);
var tNear: f32 = max(max(tmin.x, tmin.y), tmin.z);
var tFar: f32 = min(min(tmax.x, tmax.y), tmax.z);
return vec2f(tNear, tFar);
}

fn evalBackground(_arg_rd: vec3f, _arg_uv: vec2f) -> vec3f {
var rd: vec3f = _arg_rd;
var uv: vec2f = _arg_uv;

if ((u.light_mode == 1)) {
var g: f32 = mix(0.08, 0.22, clamp(((rd.y * 0.65) + 0.55), 0.0, 1.0));
var vig: f32 = (1.0 - (0.22 * dot(uv, uv)));
return vec3f((g * vig));
}
var col: vec3f = mix(vec3f(0.006, 0.008, 0.011), vec3f(0.015, 0.019, 0.025), vec3f(smoothstep((-0.35), 0.55, rd.y)));
var rightWall: f32 = smoothstep((-0.04), 0.40, rd.x);
var horizPanels: f32 = (0.88 + (0.12 * sin((rd.y * 30.0))));
var wallCol: vec3f = (vec3f(0.055, 0.070, 0.088) * horizPanels);
var winGlow: f32 = ((smoothstep(0.14, 0.36, rd.x) * smoothstep((-0.02), 0.16, rd.y)) * smoothstep(0.34, 0.16, rd.y));
wallCol = (wallCol + (vec3f(0.14, 0.17, 0.21) * winGlow));
col = mix(col, wallCol, vec3f(((rightWall * 0.78) * smoothstep((-0.28), 0.04, rd.y))));
if ((rd.y > 0.10)) {
var beam1: f32 = smoothstep(0.042, 0.010, abs(((rd.y - 0.38) - (rd.x * 0.18))));
var beam2: f32 = smoothstep(0.032, 0.008, abs(((rd.y - 0.52) - (rd.x * 0.12))));
var strut: f32 = smoothstep(0.028, 0.008, abs((((rd.x + 0.25) - 0.35*floor((rd.x + 0.25)/0.35)) - 0.175)));
var truss: f32 = clamp(((beam1 + beam2) + ((strut * 0.35) * smoothstep(0.22, 0.45, rd.y))), 0.0, 1.0);
col = mix(col, vec3f(0.0035, 0.0045, 0.006), vec3f((truss * 0.78)));
}
var flashProx: f32 = exp(((-length((uv - vec2f((-0.18), 0.12)))) * 3.0));
col = (col + (((vec3f(0.055, 0.026, 0.008) * flashProx) * gPulse) * gFlashScale));
if ((u.light_mode == 2)) {
col = (col * 0.72);
} else {
if ((u.light_mode == 3)) {
var backGlow: f32 = exp(((-length((uv - vec2f(0.05, 0.18)))) * 1.5));
col = (col + (vec3f(0.10, 0.13, 0.17) * backGlow));
}
}
return col;
}

fn D_GGX(_arg_NoH: f32, _arg_a: f32) -> f32 {
var NoH: f32 = _arg_NoH;
var a: f32 = _arg_a;

var a2: f32 = (a * a);
var d: f32 = (((NoH * NoH) * (a2 - 1.0)) + 1.0);
return (a2 / (((PI * d) * d) + 1e-5));
}

fn G_SchlickGGX(_arg_NoV: f32, _arg_k: f32) -> f32 {
var NoV: f32 = _arg_NoV;
var k: f32 = _arg_k;

return (NoV / (((NoV * (1.0 - k)) + k) + 1e-5));
}

fn fresnelSchlick(_arg_cosTheta: f32, _arg_F0: vec3f) -> vec3f {
var cosTheta: f32 = _arg_cosTheta;
var F0: vec3f = _arg_F0;

return (F0 + ((1.0 - F0) * pow(clamp((1.0 - cosTheta), 0.0, 1.0), 5.0)));
}

fn evalPBR(_arg_N: vec3f, _arg_V: vec3f, _arg_L: vec3f, _arg_lightCol: vec3f, _arg_albedo: vec3f, _arg_rough: f32, _arg_metal: f32) -> vec3f {
var N: vec3f = _arg_N;
var V: vec3f = _arg_V;
var L: vec3f = _arg_L;
var lightCol: vec3f = _arg_lightCol;
var albedo: vec3f = _arg_albedo;
var rough: f32 = _arg_rough;
var metal: f32 = _arg_metal;

var H: vec3f = normalize((V + L));
var NoL: f32 = max(dot(N, L), 0.0);
if ((NoL <= 0.0)) {
return vec3f(0.0);
}
var NoV: f32 = max(dot(N, V), 0.001);
var NoH: f32 = max(dot(N, H), 0.0);
var VoH: f32 = max(dot(V, H), 0.0);
var F0: vec3f = mix(vec3f(0.04), albedo, vec3f(metal));
var a: f32 = (rough * rough);
var D: f32 = D_GGX(NoH, a);
var k: f32 = (((rough + 1.0) * (rough + 1.0)) * 0.125);
var G: f32 = (G_SchlickGGX(NoV, k) * G_SchlickGGX(NoL, k));
var F: vec3f = fresnelSchlick(VoH, F0);
var spec: vec3f = (((D * G) * F) / (((4.0 * NoV) * NoL) + 0.001));
var kD: vec3f = ((1.0 - F) * (1.0 - metal));
return (((((kD * albedo) / PI) + spec) * lightCol) * NoL);
}

fn shadeSurface(_arg_p: vec3f, _arg_N: vec3f, _arg_V: vec3f, _arg_matID: f32, _arg_tHit: f32) -> vec3f {
var p: vec3f = _arg_p;
var N: vec3f = _arg_N;
var V: vec3f = _arg_V;
var matID: f32 = _arg_matID;
var tHit: f32 = _arg_tHit;

var ao: f32 = calcAO(p, N);
var albedo: vec3f = vec3f(0.04);
var rough: f32 = 0.42;
var metal: f32 = 0.80;
var micro: f32 = fbm3Fast((p * 38.0));
if ((matID == MAT_BRAKE)) {
var edgeWear: f32 = ((smoothstep(0.55, 0.94, (1.0 - ao)) * 0.28) + (smoothstep(0.66, 0.94, micro) * 0.10));
albedo = mix(vec3f(0.022, 0.024, 0.028), vec3f(0.12, 0.115, 0.11), vec3f(edgeWear));
rough = mix(0.24, 0.42, micro);
metal = 0.90;
} else {
if ((matID == MAT_BARREL)) {
var brush: f32 = noise3(vec3f((p.x * 16.0), (p.y * 80.0), (p.z * 80.0)));
albedo = (vec3f(0.024, 0.027, 0.032) * (0.85 + (0.35 * brush)));
rough = mix(0.22, 0.36, brush);
metal = 0.92;
} else {
if ((matID == MAT_HANDGUARD)) {
var edge: f32 = clamp((1.0 - ao), 0.0, 1.0);
albedo = mix(vec3f(0.020, 0.022, 0.026), vec3f(0.11, 0.115, 0.125), vec3f((edge * 0.45)));
rough = mix(0.32, 0.48, micro);
metal = 0.80;
} else {
if ((matID == MAT_POLYMER)) {
albedo = (vec3f(0.018, 0.020, 0.023) * (0.85 + (0.3 * micro)));
rough = mix(0.44, 0.62, micro);
metal = 0.14;
} else {
var conc: f32 = fbm3(vec3f((p.xz * 3.8), 2.1));
var speck: f32 = noise3(vec3f((p.xz * 26.0), 4.7));
albedo = mix(vec3f(0.038, 0.041, 0.040), vec3f(0.095, 0.092, 0.086), vec3f(((conc * 0.75) + (speck * 0.25))));
var scorch: f32 = exp(((-length((p.xz - vec2f(0.06, (-0.06))))) * 3.8));
albedo = (albedo * mix(1.0, 0.28, (scorch * 0.85)));
rough = mix(0.54, 0.84, conc);
metal = 0.04;
}
}
}
}
var keyDir: vec3f;
var keyCol: vec3f;
var fillDir: vec3f;
var fillCol: vec3f;
var rimDir: vec3f;
var rimCol: vec3f;
var ambCol: vec3f;
if ((u.light_mode == 1)) {
albedo = (vec3f(dot(albedo, vec3f(0.299, 0.587, 0.114))) * 1.55);
keyDir = normalize(vec3f(0.45, 0.75, 0.55));
keyCol = vec3f(2.4);
fillDir = normalize(vec3f((-0.70), 0.35, 0.65));
fillCol = vec3f(0.75);
rimDir = normalize(vec3f(0.25, 0.65, (-0.75)));
rimCol = vec3f(1.15);
ambCol = vec3f(0.16);
} else {
if ((u.light_mode == 2)) {
keyDir = normalize(vec3f(0.85, 0.42, 0.22));
keyCol = vec3f(3.4, 3.0, 2.6);
fillDir = normalize(vec3f((-0.65), 0.25, 0.72));
fillCol = vec3f(0.38, 0.48, 0.64);
rimDir = normalize(vec3f((-0.20), 0.75, (-0.65)));
rimCol = vec3f(0.85, 0.96, 1.18);
ambCol = vec3f(0.035, 0.042, 0.055);
} else {
if ((u.light_mode == 3)) {
keyDir = normalize(vec3f(0.30, 0.65, (-0.70)));
keyCol = vec3f(3.4, 3.8, 4.4);
fillDir = normalize(vec3f((-0.45), 0.30, 0.82));
fillCol = vec3f(0.28, 0.32, 0.38);
rimDir = normalize(vec3f((-0.55), 0.55, (-0.62)));
rimCol = vec3f(2.2, 2.5, 3.0);
ambCol = vec3f(0.04, 0.048, 0.062);
} else {
keyDir = normalize(vec3f(0.52, 0.72, 0.45));
keyCol = vec3f(1.30, 1.48, 1.72);
fillDir = normalize(vec3f((-0.55), 0.42, 0.72));
fillCol = vec3f(0.34, 0.40, 0.50);
rimDir = normalize(vec3f(0.40, 0.65, (-0.65)));
rimCol = vec3f(1.25, 1.42, 1.68);
ambCol = vec3f(0.042, 0.050, 0.064);
}
}
}
var shKey: f32 = calcSoftShadow((p + (N * 0.004)), keyDir, 0.015, 2.2, 10.0);
var col: vec3f = vec3f(0.0);
col = (col + evalPBR(N, V, keyDir, (keyCol * shKey), albedo, rough, metal));
col = (col + evalPBR(N, V, fillDir, fillCol, albedo, rough, metal));
col = (col + evalPBR(N, V, rimDir, rimCol, albedo, rough, metal));
var fres: f32 = pow((1.0 - max(dot(N, V), 0.0)), 4.0);
col = (col + (((albedo * ambCol) * ao) * (1.0 - (metal * 0.55))));
col = (col + ((((ambCol * mix(0.25, 1.65, metal)) * fres) * ao) * 0.90));
var flashTint: vec3f = select(vec3f(1.0, 0.48, 0.10), vec3f(1.0), (u.light_mode == 1));
var flashPower: f32 = ((2.6 * gPulse) * gFlashScale);
var flashPts: array<vec3f, 4>;
flashPts[0] = vec3f(((-0.77) + gRecoil), 0.14, 0.0);
flashPts[1] = vec3f(((-0.62) + gRecoil), 0.14, 0.0);
flashPts[2] = vec3f(((-0.40) + gRecoil), 0.14, 0.0);
flashPts[3] = vec3f(((-0.18) + gRecoil), 0.14, 0.0);
var rFromBore: f32 = length((p.yz - vec2f(0.14, 0.0)));
for (var i: i32 = 0; (i < 4); i = i + 1) {
var toL: vec3f = (flashPts[i] - p);
var dist2: f32 = (dot(toL, toL) + 0.065);
var dist: f32 = sqrt(dist2);
var L: vec3f = (toL / dist);
var atten: f32 = ((flashPower * 0.26) / (dist2 * (1.0 + (dist * 0.70))));
if ((matID == MAT_BRAKE)) {
var inward: f32 = smoothstep(0.05, 0.45, dot(N, L));
var innerPortMask: f32 = smoothstep(0.145, 0.082, rFromBore);
var brakeScale: f32 = (mix(0.18, 0.85, innerPortMask) * inward);
col = (col + evalPBR(N, V, L, ((flashTint * atten) * brakeScale), albedo, max((rough * 0.75), 0.16), metal));
} else {
col = (col + evalPBR(N, V, L, (flashTint * atten), albedo, max((rough * 0.82), 0.18), metal));
}
}
if ((matID == MAT_FLOOR)) {
var fog: f32 = (1.0 - exp(((-max((tHit - 1.5), 0.0)) * 0.45)));
var fogCol: vec3f = select(vec3f(0.012, 0.015, 0.020), vec3f(0.11), (u.light_mode == 1));
col = mix(col, fogCol, vec3f(clamp(fog, 0.0, 0.90)));
}
return col;
}

fn evalSparks(_arg_ro: vec3f, _arg_rd: vec3f, _arg_tHit: f32) -> vec3f {
var ro: vec3f = _arg_ro;
var rd: vec3f = _arg_rd;
var tHit: f32 = _arg_tHit;

if ((gFlashScale < 0.12)) {
return vec3f(0.0);
}
var sparkCol: vec3f = vec3f(0.0);
var originBase: vec3f = vec3f(((-0.36) + gRecoil), 0.14, 0.0);
for (var i: i32 = 0; (i < 38); i = i + 1) {
var fi: f32 = f32(i);
var r1: f32 = hash11(((fi * 17.31) + 1.7));
var r2: f32 = hash11(((fi * 31.17) + 5.3));
var r3: f32 = hash11(((fi * 53.79) + 9.1));
var r4: f32 = hash11(((fi * 71.23) + 3.9));
var age: f32 = fract(((u.time * 0.666667) + r1));
var lifeFade: f32 = (smoothstep(0.0, 0.05, age) * smoothstep(1.0, 0.22, age));
var theta: f32 = mix(((-PI) * 0.94), (PI * 0.94), r2);
if ((abs(theta) < 0.46)) {
theta = (theta + select((-0.54), 0.54, (theta >= 0.0)));
}
var phi: f32 = ((r3 - 0.5) * 1.10);
var dir: vec3f = normalize(vec3f((cos(theta) * cos(phi)), (sin(theta) * cos(phi)), sin(phi)));
var speed: f32 = mix(0.82, 2.35, r4);
var orig: vec3f = (originBase + vec3f(((r1 - 0.5) * 0.50), ((r3 - 0.5) * 0.05), ((r2 - 0.5) * 0.05)));
var grav: vec3f = vec3f(0.0, (-0.58), 0.0);
var dtTrail: f32 = mix(0.032, 0.072, r4);
var tHead: f32 = age;
var tTail: f32 = max(0.0, (age - dtTrail));
var pHead: vec3f = ((orig + (dir * (speed * tHead))) + (((0.5 * grav) * tHead) * tHead));
var pTail: vec3f = ((orig + (dir * (speed * tTail))) + (((0.5 * grav) * tTail) * tTail));
var seg: vec3f = (pHead - pTail);
var segLen2: f32 = (dot(seg, seg) + 1e-6);
var mid: vec3f = (0.5 * (pHead + pTail));
var tRay: f32 = dot((mid - ro), rd);
if (((tRay <= 0.15) || (tRay > (tHit + 0.015)))) {
continue;
}
var pRay: vec3f = (ro + (rd * tRay));
var s: f32 = clamp((dot((pRay - pTail), seg) / segLen2), 0.0, 1.0);
var closest: vec3f = (pTail + (seg * s));
var d: f32 = length((pRay - closest));
var coreR: f32 = mix(0.0018, 0.0044, r3);
var core: f32 = exp(((-(d * d)) / (coreR * coreR)));
var halo: f32 = (exp(((-d) / (coreR * 3.4))) * 0.30);
var cSpark: vec3f = mix(vec3f(3.0, 0.78, 0.08), vec3f(4.8, 3.6, 1.9), vec3f(((s * 0.75) + (core * 0.25))));
sparkCol = (sparkCol + ((cSpark * ((core * 2.4) + halo)) * lifeFade));
}
for (var i: i32 = 0; (i < 4); i = i + 1) {
var fi: f32 = f32(i);
var r1: f32 = hash11(((fi * 43.1) + 11.3));
var age: f32 = fract((((u.time * 0.666667) + (r1 * 0.85)) + 0.15));
var lifeFade: f32 = (smoothstep(0.0, 0.12, age) * smoothstep(1.0, 0.25, age));
var p0: vec3f = vec3f((-0.35), 0.10, 0.28);
var v0: vec3f = select(select(select(vec3f((-1.12), 0.22, 0.82), vec3f((-0.42), 1.05, 0.72), (i == 2)), vec3f((-0.88), (-0.95), 0.90), (i == 1)), vec3f((-0.95), 0.88, 0.92), (i == 0));
var pHead: vec3f = (p0 + (v0 * (0.45 + (age * 0.95))));
var pTail: vec3f = (p0 + (v0 * (0.45 + (max(0.0, (age - 0.12)) * 0.95))));
var mid: vec3f = (0.5 * (pHead + pTail));
var tRay: f32 = dot((mid - ro), rd);
if (((tRay <= 0.15) || (tRay > tHit))) {
continue;
}
var pRay: vec3f = (ro + (rd * tRay));
var seg: vec3f = (pHead - pTail);
var s: f32 = clamp((dot((pRay - pTail), seg) / (dot(seg, seg) + 1e-6)), 0.0, 1.0);
var d: f32 = length((pRay - (pTail + (seg * s))));
var bokeh: f32 = ((smoothstep(0.022, 0.006, d) * 0.85) + (exp(((-d) * 52.0)) * 0.42));
var cBokeh: vec3f = mix(vec3f(2.4, 0.85, 0.16), vec3f(3.8, 2.6, 1.15), vec3f((s * 0.6)));
sparkCol = (sparkCol + (((cBokeh * bokeh) * lifeFade) * 1.15));
}
for (var i: i32 = 0; (i < 2); i = i + 1) {
var fi: f32 = f32(i);
var phase: f32 = fract((((u.time * 0.666667) + (fi * 0.48)) + 0.12));
var burst: f32 = (smoothstep(0.0, 0.08, phase) * smoothstep(0.65, 0.12, phase));
var bPos: vec3f = select(vec3f((-0.78), 0.44, 0.10), vec3f((-0.56), (-0.34), 0.14), (i == 0));
bPos = (bPos + vec3f(((-0.18) * phase), ((-0.08) * phase), 0.0));
var tRay: f32 = dot((bPos - ro), rd);
if (((tRay <= 0.15) || (tRay > tHit))) {
continue;
}
var pRay: vec3f = (ro + (rd * tRay));
var diff: vec3f = (pRay - bPos);
var r: f32 = length(diff);
var ang: f32 = atan2(diff.y, diff.x);
var rays: f32 = (pow(abs(cos(((ang * 4.0) + (fi * 1.3)))), 10.0) * exp(((-r) * 30.0)));
var core: f32 = exp(((-r) * 80.0));
sparkCol = (sparkCol + ((vec3f(4.0, 2.9, 1.4) * ((core * 1.8) + (rays * 1.5))) * burst));
}
if ((u.light_mode == 1)) {
sparkCol = (vec3f(dot(sparkCol, vec3f(0.299, 0.587, 0.114))) * 0.25);
}
return ((sparkCol * gPulse) * gFlashScale);
}

fn acesFilm(_arg_x: vec3f) -> vec3f {
var x: vec3f = _arg_x;

x = (x / (1.0 + (x * 0.14)));
var a: f32 = 2.51;
var b: f32 = 0.03;
var c: f32 = 2.43;
var d: f32 = 0.59;
var e: f32 = 0.14;
return clamp(((x * ((a * x) + b)) / ((x * ((c * x) + d)) + e)), vec3f(0.0), vec3f(0.992));
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
gFragCoord = vec2f(frag_coord.x, u.res.y - frag_coord.y);
var fragColor: vec4f = vec4f(0.0);
{
var uv: vec2f = ((gFragCoord - (0.5 * u.res)) / min(u.res.x, u.res.y));
var basePulse: f32 = (0.78 + (0.22 * cos(((u.time - 1.2) * 4.1887902))));
var flicker: f32 = (0.94 + ((0.06 * sin(((u.time * 25.13274) + 0.8))) * cos((u.time * 16.75516))));
gPulse = ((basePulse * flicker) * (1.0 + (0.18 * u.open)));
gRecoil = (0.012 * (basePulse - 0.78));
gFlashScale = select(1.0, 0.08, (u.light_mode == 1));
var ro: vec3f;
var ta: vec3f;
var fl: f32;
if ((u.cam_mode == 1)) {
ro = vec3f((-0.64), 0.10, 1.24);
ta = vec3f((-0.44), 0.14, 0.0);
fl = 1.92;
} else {
ro = vec3f((-0.48), 0.02, 2.54);
ta = vec3f((-0.16), (-0.02), 0.0);
fl = 1.96;
}
var cw: vec3f = normalize((ta - ro));
var cu: vec3f = normalize(cross(cw, vec3f(0.0, 1.0, 0.0)));
var cv: vec3f = cross(cu, cw);
var rd: vec3f = normalize((((uv.x * cu) + (uv.y * cv)) + (fl * cw)));
var tHit: f32 = 12.0;
var matID: f32 = (-1.0);
{
var t: f32 = 0.1;
for (var i: i32 = 0; (i < 128); i = i + 1) {
var h: vec2f = mapScene((ro + (rd * t)));
if ((h.x < 0.0005)) {
tHit = t;
matID = h.y;
break;
}
t = (t + (h.x * 0.85));
if ((t > 12.0)) {
break;
}
}
}
var col: vec3f;
if ((matID > 0.0)) {
var pHit: vec3f = (ro + (rd * tHit));
var N: vec3f = calcNormal(pHit);
col = shadeSurface(pHit, N, (-rd), matID, tHit);
} else {
col = evalBackground(rd, uv);
}
var volMin: vec3f = vec3f((-2.15), (-0.90), (-0.62));
var volMax: vec3f = vec3f(0.55, 1.25, 0.34);
var boxHit: vec2f = intersectBox(ro, rd, volMin, volMax);
var tStart: f32 = max(boxHit.x, 0.08);
var tEnd: f32 = min(boxHit.y, tHit);
if ((tEnd > tStart)) {
let STEPS: i32 = 56;
var dt: f32 = ((tEnd - tStart) / f32(STEPS));
var jitter: f32 = hash12((gFragCoord + (fract((u.time * 1.37)) * 17.0)));
var t: f32 = (tStart + (dt * jitter));
var trans: f32 = 1.0;
var volAccum: vec3f = vec3f(0.0);
var flashCorePos: vec3f = vec3f(((-0.36) + gRecoil), 0.14, 0.0);
var keyLightDir: vec3f = select(select(normalize(vec3f(0.45, 0.78, 0.42)), normalize(vec3f(0.85, 0.45, 0.25)), (u.light_mode == 2)), normalize(vec3f(0.15, 0.65, (-0.75))), (u.light_mode == 3));
var cosTheta: f32 = dot(rd, keyLightDir);
var gHG: f32 = 0.44;
var phaseKey: f32 = ((1.0 - (gHG * gHG)) / ((4.0 * PI) * pow(((1.0 + (gHG * gHG)) - ((2.0 * gHG) * cosTheta)), 1.5)));
for (var i: i32 = 0; (i < STEPS); i = i + 1) {
var p: vec3f = (ro + (rd * t));
var vol: vec2f = sampleBlastVolume(p);
var dens: f32 = vol.x;
var flame: f32 = vol.y;
if (((dens > 0.002) || (flame > 0.002))) {
if ((dens > 0.002)) {
var toCore: vec3f = (flashCorePos - p);
var coreDist: f32 = (length(toCore) + 0.08);
var coreDir: vec3f = (toCore / coreDist);
var shCoreDens: f32 = sampleBlastVolume((p + (coreDir * 0.12))).x;
var shCore: f32 = exp(((-shCoreDens) * 1.65));
var shKeyDens: f32 = sampleBlastVolume((p + (keyLightDir * 0.16))).x;
var shKey: f32 = exp(((-shKeyDens) * 1.85));
var coreAtten: f32 = (1.65 / ((coreDist * coreDist) + 0.12));
var flashLit: vec3f = select(((((mix(vec3f(1.10, 0.52, 0.16), vec3f(1.30, 0.94, 0.60), vec3f(smoothstep(0.60, 0.14, coreDist))) * coreAtten) * shCore) * gPulse) * gFlashScale), ((vec3f(0.22) * coreAtten) * shCore), (u.light_mode == 1));
var extLit: vec3f = select(select((vec3f(0.18, 0.23, 0.30) * (0.20 + ((0.68 * shKey) * (0.5 + (phaseKey * 2.2))))), (vec3f(0.50, 0.64, 0.82) * (0.16 + ((1.35 * shKey) * (0.4 + (phaseKey * 3.5))))), (u.light_mode == 3)), (vec3f(0.70) * (0.24 + ((0.85 * shKey) * (0.5 + (phaseKey * 2.4))))), (u.light_mode == 1));
var smokeAlbedo: vec3f = select(mix(vec3f(0.42, 0.46, 0.52), vec3f(0.84, 0.78, 0.70), vec3f(smoothstep(0.85, 0.18, coreDist))), vec3f(0.70), (u.light_mode == 1));
var scatter: vec3f = (smokeAlbedo * (flashLit + extLit));
var sigmaT: f32 = (dens * 2.65);
var stepTrans: f32 = exp(((-sigmaT) * dt));
var integ: vec3f = (scatter * (1.0 - stepTrans));
volAccum = (volAccum + (trans * integ));
trans = (trans * stepTrans);
}
if ((flame > 0.002)) {
var fireCol: vec3f = select(((blackbodyFire(clamp((flame * 0.34), 0.0, 1.0)) * flame) * 0.85), vec3f((flame * 0.32)), (u.light_mode == 1));
volAccum = (volAccum + (((trans * fireCol) * dt) * 2.6));
}
if ((trans < 0.015)) {
break;
}
}
t = (t + dt);
}
col = ((col * trans) + volAccum);
}
col = (col + evalSparks(ro, rd, tHit));
if ((gFlashScale > 0.2)) {
var flashW: vec3f = (vec3f(((-0.46) + gRecoil), 0.14, 0.0) - ro);
var flashUV: vec2f = ((vec2f(dot(flashW, cu), dot(flashW, cv)) / dot(flashW, cw)) * fl);
var dF: vec2f = (uv - flashUV);
var glowRadial: f32 = (exp(((-length(dF)) * 4.5)) * 0.14);
var anamorphic: f32 = ((exp(((-abs(dF.y)) * 32.0)) * exp(((-abs(dF.x)) * 2.8))) * 0.10);
col = (col + (((vec3f(1.0, 0.56, 0.18) * (glowRadial + anamorphic)) * gPulse) * gFlashScale));
}
var vig: f32 = (1.0 - (0.18 * dot(uv, uv)));
col = (col * vig);
if ((u.light_mode == 1)) {
var l: f32 = dot(col, vec3f(0.299, 0.587, 0.114));
col = vec3f(l);
}
col = acesFilm((col * 1.06));
col = max(col, vec3f(0.0012));
col = pow(col, vec3f((1.0 / 2.2)));
fragColor = vec4f(col, 1.0);
}
return fragColor;
}
