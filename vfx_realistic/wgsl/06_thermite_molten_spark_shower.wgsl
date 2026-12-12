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

const MAT_BENCH: f32 = 1.0;

const MAT_STEEL: f32 = 2.0;

const MAT_CRUCIBLE_OUT: f32 = 3.0;

const MAT_CRUCIBLE_IN: f32 = 4.0;

const MAT_MOLTEN: f32 = 5.0;

const MAT_BOLT: f32 = 6.0;

const P_CRUC: vec3f = vec3f(0.60, 1.70, 0.10);

const P_SPOUT: vec3f = vec3f(0.02, 1.53, 0.02);

const P_IMPACT: vec3f = vec3f((-0.04), 0.02, 0.02);

fn hash12(_arg_p: vec2f) -> f32 {
var p: vec2f = _arg_p;

var p3: vec3f = fract((vec3f(p.xyx) * 0.1031));
p3 = (p3 + dot(p3, (p3.yzx + 33.33)));
return fract(((p3.x + p3.y) * p3.z));
}

fn hash31(_arg_p: f32) -> vec3f {
var p: f32 = _arg_p;

var p3: vec3f = fract((vec3f(p) * vec3f(0.1031, 0.1030, 0.0973)));
p3 = (p3 + dot(p3, (p3.yzx + 33.33)));
return fract(((p3.xxy + p3.yzz) * p3.zyx));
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
var a: f32 = 0.5;
var rot: mat3x3f = mat3x3f(0.80, 0.60, 0.00, (-0.60), 0.80, 0.00, 0.00, 0.00, 1.00);
for (var i: i32 = 0; (i < 5); i = i + 1) {
v = (v + (a * noise3(p)));
p = (((rot * p) * 2.04) + vec3f(17.1, 31.7, 11.3));
a = (a * 0.5);
}
return v;
}

fn fbm3Fast(_arg_p: vec3f) -> f32 {
var p: vec3f = _arg_p;

var v: f32 = 0.0;
var a: f32 = 0.5;
for (var i: i32 = 0; (i < 3); i = i + 1) {
v = (v + (a * noise3(p)));
p = ((p * 2.06) + vec3f(13.4, 29.1, 7.7));
a = (a * 0.5);
}
return v;
}

fn noise2(_arg_p: vec2f) -> f32 {
var p: vec2f = _arg_p;

var i: vec2f = floor(p);
var f: vec2f = fract(p);
f = ((f * f) * (3.0 - (2.0 * f)));
var a: f32 = hash12(i);
var b: f32 = hash12((i + vec2f(1.0, 0.0)));
var c: f32 = hash12((i + vec2f(0.0, 1.0)));
var d: f32 = hash12((i + vec2f(1.0, 1.0)));
return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

fn fbm2(_arg_p: vec2f) -> f32 {
var p: vec2f = _arg_p;

var v: f32 = 0.0;
var a: f32 = 0.5;
var rot: mat2x2f = mat2x2f(0.8, 0.6, (-0.6), 0.8);
for (var i: i32 = 0; (i < 4); i = i + 1) {
v = (v + (a * noise2(p)));
p = (((rot * p) * 2.04) + vec2f(11.3, 27.9));
a = (a * 0.5);
}
return v;
}

fn rot2(_arg_a: f32) -> mat2x2f {
var a: f32 = _arg_a;

var c: f32 = cos(a);
var s: f32 = sin(a);
return mat2x2f(c, (-s), s, c);
}

fn smin(_arg_a: f32, _arg_b: f32, _arg_k: f32) -> f32 {
var a: f32 = _arg_a;
var b: f32 = _arg_b;
var k: f32 = _arg_k;

var h: f32 = (max((k - abs((a - b))), 0.0) / k);
return (min(a, b) - (((h * h) * k) * 0.25));
}

fn sdRoundBox(_arg_p: vec3f, _arg_b: vec3f, _arg_r: f32) -> f32 {
var p: vec3f = _arg_p;
var b: vec3f = _arg_b;
var r: f32 = _arg_r;

var q: vec3f = (abs(p) - b);
return ((length(max(q, vec3f(0.0))) + min(max(q.x, max(q.y, q.z)), 0.0)) - r);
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

fn sdCappedCylinder(_arg_p: vec3f, _arg_h: f32, _arg_r: f32) -> f32 {
var p: vec3f = _arg_p;
var h: f32 = _arg_h;
var r: f32 = _arg_r;

var d: vec2f = (abs(vec2f(length(p.xz), p.y)) - vec2f(r, h));
return (min(max(d.x, d.y), 0.0) + length(max(d, vec2f(0.0))));
}

fn sdTorus(_arg_p: vec3f, _arg_t: vec2f) -> f32 {
var p: vec3f = _arg_p;
var t: vec2f = _arg_t;

var q: vec2f = vec2f((length(p.xz) - t.x), p.y);
return (length(q) - t.y);
}

fn sdHexPrism(_arg_p: vec3f, _arg_h: vec2f) -> f32 {
var p: vec3f = _arg_p;
var h: vec2f = _arg_h;

let k: vec3f = vec3f((-0.8660254), 0.5, 0.57735);
p = abs(p);
p = vec3f(((p.xz - ((2.0 * min(dot(k.xy, p.xz), 0.0)) * k.xy))).x, (p).y, ((p.xz - ((2.0 * min(dot(k.xy, p.xz), 0.0)) * k.xy))).y);
var d: vec2f = vec2f((length((p.xz - vec2f(clamp(p.x, ((-k.z) * h.x), (k.z * h.x)), h.x))) * sign((p.z - h.x))), (p.y - h.y));
return (min(max(d.x, d.y), 0.0) + length(max(d, vec2f(0.0))));
}

fn toCrucibleSpace(_arg_p: vec3f) -> vec3f {
var p: vec3f = _arg_p;

var q: vec3f = (p - P_CRUC);
var tiltAnim: f32 = (0.012 * sin(((u.time * TAU) * 0.333)));
q = vec3f((q).x, ((rot2(0.50) * q.yz)).x, ((rot2(0.50) * q.yz)).y);
q = vec3f(((rot2((0.96 + tiltAnim)) * q.xy)).x, ((rot2((0.96 + tiltAnim)) * q.xy)).y, (q).z);
return q;
}

fn evalStreamPos(_arg_s: f32) -> vec3f {
var s: f32 = _arg_s;

var p0: vec3f = P_SPOUT;
var p1: vec3f = vec3f(0.00, 0.92, 0.06);
var p2: vec3f = P_IMPACT;
var u_: f32 = (1.0 - s);
var pos: vec3f = ((((u_ * u_) * p0) + (((2.0 * u_) * s) * p1)) + ((s * s) * p2));
var wave: f32 = ((sin(((s * 12.0) - (u.time * 9.5))) * 0.012) + (sin(((s * 25.0) - (u.time * 16.0))) * 0.005));
var env: f32 = sin((s * PI));
pos = vec3f((pos.x + (wave * env)), (pos).y, (pos).z);
pos = vec3f((pos).x, (pos).y, (pos.z + ((cos(((s * 14.0) - (u.time * 11.0))) * 0.008) * env)));
return pos;
}

fn distToStream(_arg_p: vec3f) -> vec2f {
var p: vec3f = _arg_p;

var minD: f32 = 1e5;
var bestS: f32 = 0.0;
var a: vec3f = evalStreamPos(0.0);
for (var i: i32 = 1; (i <= 6); i = i + 1) {
var s1: f32 = (f32(i) / 6.0);
var b: vec3f = evalStreamPos(s1);
var pa: vec3f = (p - a);
var ba: vec3f = (b - a);
var h: f32 = clamp((dot(pa, ba) / max(dot(ba, ba), 1e-5)), 0.0, 1.0);
var d: f32 = length((pa - (ba * h)));
if ((d < minD)) {
minD = d;
bestS = mix((f32((i - 1)) / 6.0), s1, h);
}
a = b;
}
return vec2f(minD, bestS);
}

fn opU(_arg_a: vec2f, _arg_b: vec2f) -> vec2f {
var a: vec2f = _arg_a;
var b: vec2f = _arg_b;

return select(b, a, (a.x < b.x));
}

fn mapScene(_arg_p: vec3f) -> vec2f {
var p: vec3f = _arg_p;

var res: vec2f = vec2f(1e5, 0.0);
var benchDisp: f32 = (((fbm2((p.xz * 2.4)) - 0.5) * 0.010) + ((noise2((p.xz * 15.0)) - 0.5) * 0.0025));
var dBench: f32 = ((p.y + 0.10) + benchDisp);
res = vec2f(dBench, MAT_BENCH);
var sp: vec3f = (p - vec3f(0.0, (-0.052), 0.0));
sp = vec3f(((rot2((-0.62)) * sp.xz)).x, (sp).y, ((rot2((-0.62)) * sp.xz)).y);
var plateHalf: f32 = 0.88;
var dPlate: f32 = sdRoundBox(sp, vec3f(plateHalf, 0.042, plateHalf), 0.011);
var rImpact: f32 = length((p.xz - P_IMPACT.xz));
var crater: f32 = (smoothstep(0.24, 0.04, rImpact) * 0.020);
dPlate = (dPlate + (crater * smoothstep((-0.02), 0.05, sp.y)));
var bsp: vec3f = sp;
bsp = vec3f(((abs(bsp.xz) - vec2f((plateHalf - 0.13)))).x, (bsp).y, ((abs(bsp.xz) - vec2f((plateHalf - 0.13)))).y);
var dHole: f32 = sdCappedCylinder((bsp - vec3f(0.0, 0.015, 0.0)), 0.08, 0.046);
var dChamfer: f32 = (length(vec2f((length(bsp.xz) - 0.046), (bsp.y - 0.052))) - 0.010);
dPlate = max(dPlate, (-min(dHole, dChamfer)));
res = opU(res, vec2f(dPlate, MAT_STEEL));
var dBoltHead: f32 = sdHexPrism((bsp - vec3f(0.0, 0.014, 0.0)), vec2f(0.030, 0.014));
var dBoltWash: f32 = sdCappedCylinder((bsp - vec3f(0.0, 0.001, 0.0)), 0.007, 0.040);
res = opU(res, vec2f(min(dBoltHead, dBoltWash), MAT_BOLT));
var dCrucBound: f32 = (length((p - P_CRUC)) - 1.45);
if ((dCrucBound < res.x)) {
var cp: vec3f = toCrucibleSpace(p);
var hNorm: f32 = clamp(((cp.y + 0.44) / 0.88), 0.0, 1.0);
var rOuter: f32 = mix(0.35, 0.49, smoothstep(0.0, 1.0, hNorm));
rOuter = (rOuter + (0.042 * exp((-pow(((cp.y - 0.39) * 11.0), 2.0)))));
var spoutAngle: f32 = atan2(cp.z, (-cp.x));
var spoutLobe: f32 = (exp((((-spoutAngle) * spoutAngle) * 6.5)) * smoothstep(0.16, 0.42, cp.y));
rOuter = (rOuter + (0.078 * spoutLobe));
var pit: f32 = ((fbm3Fast((cp * 10.5)) - 0.5) * 0.018);
var dOuter: f32 = max((length(cp.xz) - (rOuter + pit)), (abs(cp.y) - 0.44));
var dBaseRound: f32 = (length((cp - vec3f(0.0, (-0.18), 0.0))) - 0.43);
dOuter = smin(dOuter, dBaseRound, 0.08);
var rInner: f32 = ((rOuter - 0.080) - (0.014 * spoutLobe));
var dCavity: f32 = max((length(cp.xz) - rInner), (-(cp.y + 0.24)));
var dSpoutNotch: f32 = sdCapsule(cp, vec3f((-0.32), 0.38, 0.0), vec3f((-0.62), 0.44, 0.0), 0.095);
dCavity = min(dCavity, dSpoutNotch);
var dCrucWall: f32 = max(dOuter, (-dCavity));
var matCruc: f32 = select(MAT_CRUCIBLE_OUT, MAT_CRUCIBLE_IN, (((length(cp.xz) < (rInner + 0.016)) && (cp.y > (-0.25))) && (cp.y < 0.39)));
res = opU(res, vec2f(dCrucWall, matCruc));
var dBand: f32 = sdTorus((cp - vec3f(0.0, 0.02, 0.0)), vec2f(0.46, 0.036));
var dHandle: f32 = sdCapsule(p, (P_CRUC + vec3f(0.32, 0.02, 0.00)), (P_CRUC + vec3f(1.65, 0.14, 0.04)), 0.064);
var dCollar: f32 = sdCapsule(p, (P_CRUC + vec3f(0.34, 0.02, 0.00)), (P_CRUC + vec3f(0.50, 0.04, 0.01)), 0.094);
var dTrunnion: f32 = min(dBand, min(dHandle, dCollar));
var lugL: vec3f = (P_CRUC + vec3f((-0.68), 0.36, (-0.10)));
var lugR: vec3f = (P_CRUC + vec3f(0.54, 0.14, 0.02));
var dLugL: f32 = sdCapsule(p, (P_CRUC + vec3f((-0.54), 0.30, (-0.06))), lugL, 0.032);
var dLugR: f32 = sdCapsule(p, (P_CRUC + vec3f(0.44, 0.10, 0.02)), lugR, 0.034);
var cL: vec3f = (p - lugL);
var dChainL: f32 = 1e5;
if (((cL.y > 0.0) && (length(cL.xz) < 0.16))) {
var q: vec3f = cL;
var idx: f32 = floor((q.y / 0.092));
q = vec3f((q).x, ((q.y - 0.092*floor(q.y/0.092)) - 0.046), (q).z);
if (((idx - 2.0*floor(idx/2.0)) > 0.5)) {
q = vec3f((q.zx).x, (q).y, (q.zx).y);
}
dChainL = sdTorus(q.xzy, vec2f(0.036, 0.013));
}
var cR: vec3f = (p - lugR);
var dChainR: f32 = 1e5;
if (((cR.y > 0.0) && (length(cR.xz) < 0.16))) {
var q: vec3f = cR;
var idx: f32 = floor((q.y / 0.092));
q = vec3f((q).x, ((q.y - 0.092*floor(q.y/0.092)) - 0.046), (q).z);
if (((idx - 2.0*floor(idx/2.0)) > 0.5)) {
q = vec3f((q.zx).x, (q).y, (q.zx).y);
}
dChainR = sdTorus(q.xzy, vec2f(0.036, 0.013));
}
var dHardware: f32 = min(dTrunnion, min(min(dLugL, dLugR), min(dChainL, dChainR)));
res = opU(res, vec2f(dHardware, MAT_CRUCIBLE_OUT));
var poolSurf: f32 = ((p.y - (P_SPOUT.y + 0.04)) + ((0.008 * sin(((p.x * 24.0) + (u.time * 6.0)))) * cos(((p.z * 22.0) - (u.time * 5.0)))));
var dCrucPool: f32 = max(poolSurf, (length(cp.xz) - (rInner + 0.01)));
dCrucPool = max(dCrucPool, (-(cp.y + 0.22)));
res = opU(res, vec2f(dCrucPool, MAT_MOLTEN));
}
var st: vec2f = distToStream(p);
var sParam: f32 = st.y;
var baseRad: f32 = (mix(0.068, 0.036, smoothstep(0.0, 0.65, sParam)) + (0.020 * smoothstep(0.78, 1.0, sParam)));
var flowPhase: f32 = ((p.y * 6.5) + (u.time * 9.5));
var turb: f32 = ((fbm3Fast(vec3f((p.x * 14.0), flowPhase, (p.z * 14.0))) - 0.5) * 0.032);
var dStream: f32 = (st.x - (baseRad + turb));
var ip: vec3f = (p - P_IMPACT);
var rPool: f32 = length(ip.xz);
var angPool: f32 = atan2(ip.z, ip.x);
var poolRipple: f32 = ((0.014 * sin(((rPool * 36.0) - (u.time * 11.5)))) + ((0.012 * sin(((angPool * 6.0) + (u.time * 6.0)))) * smoothstep(0.04, 0.22, rPool)));
var poolRad: f32 = (0.20 + (0.025 * sin(((angPool * 3.0) - (u.time * 3.2)))));
var dPool: f32 = (length(vec3f(ip.x, ((ip.y + 0.005) * 3.8), ip.z)) - (poolRad + poolRipple));
var splashRing: f32 = (length(vec2f((rPool - 0.12), ((ip.y - 0.032) - (0.022 * sin(((angPool * 7.0) + (u.time * 9.5))))))) - 0.028);
var dMolten: f32 = smin(dStream, smin(dPool, splashRing, 0.055), 0.075);
res = opU(res, vec2f(dMolten, MAT_MOLTEN));
return res;
}

fn calcNormal(_arg_p: vec3f) -> vec3f {
var p: vec3f = _arg_p;

let eps: f32 = 0.0018;
let k: vec2f = vec2f(1.0, (-1.0));
return normalize(((((k.xyy * mapScene((p + (k.xyy * eps))).x) + (k.yyx * mapScene((p + (k.yyx * eps))).x)) + (k.yxy * mapScene((p + (k.yxy * eps))).x)) + (k.xxx * mapScene((p + (k.xxx * eps))).x)));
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
if ((h < 0.0015)) {
return 0.0;
}
res = min(res, ((k * h) / t));
t = (t + clamp(h, 0.02, 0.22));
if ((t > maxt)) {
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
for (var i: i32 = 0; (i < 4); i = i + 1) {
var h: f32 = (0.025 + (0.075 * f32(i)));
var d: f32 = mapScene((p + (n * h))).x;
occ = (occ + ((h - d) * sca));
sca = (sca * 0.65);
}
return clamp((1.0 - (2.2 * occ)), 0.15, 1.0);
}

fn sampleSmokeDensity(_arg_p: vec3f) -> f32 {
var p: vec3f = _arg_p;

if (((((((p.y < (-0.06)) || (p.y > 2.15)) || (p.x < (-1.45))) || (p.x > 1.75)) || (p.z < (-1.10))) || (p.z > 1.20))) {
return 0.0;
}
var openBoost: f32 = (1.0 + (0.15 * clamp(u.open, 0.0, 1.0)));
var adv: vec3f = (vec3f((-0.22), (-0.58), (-0.06)) * u.time);
var wp: vec3f = (p + (0.28 * (vec3f(fbm3Fast(((p * 1.65) + adv)), fbm3Fast((((p * 1.65) + adv) + vec3f(5.2, 1.3, 8.7))), fbm3Fast((((p * 1.65) + adv) + vec3f(9.1, 6.4, 2.3)))) - 0.5)));
var pRight1: vec3f = ((wp - vec3f(0.45, 0.68, (-0.02))) / vec3f(0.78, 0.54, 0.64));
var pRight2: vec3f = ((wp - vec3f(0.95, 1.08, (-0.12))) / vec3f(0.68, 0.48, 0.58));
var pLeft: vec3f = ((wp - vec3f((-0.42), 0.34, 0.14)) / vec3f(0.56, 0.34, 0.46));
var pBase: vec3f = ((wp - vec3f(0.08, 0.26, 0.06)) / vec3f(0.52, 0.32, 0.44));
var pUpper: vec3f = ((wp - vec3f(0.14, 1.06, 0.02)) / vec3f(0.44, 0.40, 0.40));
var env: f32 = max((1.0 - dot(pRight1, pRight1)), (1.0 - dot(pRight2, pRight2)));
env = max(env, max((1.0 - dot(pLeft, pLeft)), (1.0 - dot(pBase, pBase))));
env = max(env, (0.78 * (1.0 - dot(pUpper, pUpper))));
if ((env <= (-0.18))) {
return 0.0;
}
var q: vec3f = ((wp * 2.55) + (adv * 1.35));
var fBase: f32 = fbm3(q);
var ridge: f32 = (1.0 - abs(((2.0 * fbm3Fast(((q * 2.15) + vec3f((fBase * 1.6), ((-fBase) * 1.1), (fBase * 0.8))))) - 1.0)));
var fineWisp: f32 = fbm3Fast(((q * 4.4) + vec3f(0.0, ((-u.time) * 1.1), 0.0)));
var turb: f32 = (((fBase * 0.52) + (ridge * 0.30)) + (fineWisp * 0.18));
var d: f32 = smoothstep(0.36, 0.84, ((env * 0.72) + ((turb - 0.36) * 1.15)));
d = (d * smoothstep((-0.02), 0.09, p.y));
var st: vec2f = distToStream(p);
d = (d * smoothstep(0.05, 0.17, st.x));
var rImp: f32 = length((p - (P_IMPACT + vec3f(0.0, 0.05, 0.0))));
d = (d * smoothstep(0.16, 0.34, rImp));
return ((d * 1.95) * openBoost);
}

fn hgPhase(_arg_cosTheta: f32, _arg_g: f32) -> f32 {
var cosTheta: f32 = _arg_cosTheta;
var g: f32 = _arg_g;

var g2: f32 = (g * g);
return ((1.0 - g2) / ((4.0 * PI) * pow(max(((1.0 + g2) - ((2.0 * g) * cosTheta)), 0.01), 1.5)));
}

fn marchSmoke(_arg_ro: vec3f, _arg_rd: vec3f, _arg_tMax: f32, _arg_jitter: f32, _arg_keyDir: vec3f, _arg_keyCol: vec3f, _arg_glowScale: f32) -> vec4f {
var ro: vec3f = _arg_ro;
var rd: vec3f = _arg_rd;
var tMax: f32 = _arg_tMax;
var jitter: f32 = _arg_jitter;
var keyDir: vec3f = _arg_keyDir;
var keyCol: vec3f = _arg_keyCol;
var glowScale: f32 = _arg_glowScale;

var bMin: vec3f = vec3f((-1.45), (-0.06), (-1.10));
var bMax: vec3f = vec3f(1.75, 2.15, 1.20);
var invRd: vec3f = (1.0 / (rd + vec3f(1e-6)));
var t0s: vec3f = ((bMin - ro) * invRd);
var t1s: vec3f = ((bMax - ro) * invRd);
var tsm: vec3f = min(t0s, t1s);
var tsM: vec3f = max(t0s, t1s);
var tNear: f32 = max(max(tsm.x, tsm.y), max(tsm.z, 0.08));
var tFar: f32 = min(min(tsM.x, tsM.y), min(tsM.z, tMax));
if ((tNear >= tFar)) {
return vec4f(0.0, 0.0, 0.0, 1.0);
}
let STEPS: i32 = 56;
var dt: f32 = ((tFar - tNear) / f32(STEPS));
var t: f32 = (tNear + (dt * jitter));
var accum: vec3f = vec3f(0.0);
var T: f32 = 1.0;
var smokeAlbedo: vec3f = select(vec3f(0.84, 0.86, 0.90), vec3f(0.76), (u.light_mode == 1));
var coolTopCol: vec3f = select(select(vec3f(0.13, 0.16, 0.20), vec3f(0.18, 0.21, 0.26), (u.light_mode == 3)), vec3f(0.24), (u.light_mode == 1));
var shadowCol: vec3f = select(vec3f(0.026, 0.032, 0.044), vec3f(0.06), (u.light_mode == 1));
for (var i: i32 = 0; (i < STEPS); i = i + 1) {
if ((T < 0.015)) {
break;
}
var p: vec3f = (ro + (rd * t));
var dens: f32 = sampleSmokeDensity(p);
if ((dens > 0.004)) {
var toImp: vec3f = ((P_IMPACT + vec3f(0.0, 0.06, 0.0)) - p);
var distImp2: f32 = dot(toImp, toImp);
var distImp: f32 = sqrt(distImp2);
var lImpDir: vec3f = (toImp / max(distImp, 1e-4));
var odImp: f32 = ((sampleSmokeDensity((p + (lImpDir * min(0.14, (distImp * 0.35))))) * 0.28) + (sampleSmokeDensity((p + (lImpDir * min(0.32, (distImp * 0.70))))) * 0.42));
var attenImp: f32 = (exp(((-odImp) * 2.6)) / (0.12 + (distImp2 * 4.2)));
var phaseImp: f32 = mix(0.32, (hgPhase(dot(rd, lImpDir), 0.45) * 2.6), 0.55);
var st: vec2f = distToStream(p);
var attenStream: f32 = (exp(((-st.x) * 2.6)) / (0.14 + ((st.x * st.x) * 7.5)));
var streamCol: vec3f = (((vec3f(1.0, 0.48, 0.12) * attenStream) * 0.95) * glowScale);
var warmUnder: vec3f = (((((vec3f(1.0, 0.52, 0.15) * attenImp) * phaseImp) * 3.2) * glowScale) + streamCol);
var odKey: f32 = ((sampleSmokeDensity((p + (keyDir * 0.18))) * 0.38) + (sampleSmokeDensity((p + (keyDir * 0.42))) * 0.52));
var transKey: f32 = exp(((-odKey) * 2.4));
var phaseKey: f32 = mix(0.45, (hgPhase(dot(rd, keyDir), 0.42) * 2.8), 0.45);
var dirLight: vec3f = ((keyCol * transKey) * phaseKey);
var odUp: f32 = (sampleSmokeDensity((p + vec3f(0.0, 0.22, 0.0))) * 0.55);
var topVis: f32 = (exp(((-odUp) * 2.2)) * smoothstep((-0.02), 1.15, p.y));
var coolAmbient: vec3f = mix(shadowCol, coolTopCol, vec3f(topVis));
var powder: f32 = (1.0 - exp(((-dens) * 2.2)));
var totalLight: vec3f = (((warmUnder + (dirLight * (0.45 + (0.55 * powder)))) + coolAmbient) * smokeAlbedo);
var sigmaT: f32 = 1.95;
var stepT: f32 = exp((((-sigmaT) * dens) * dt));
var stepScat: vec3f = (((totalLight * (1.0 - stepT)) / sigmaT) * 1.45);
accum = (accum + (T * stepScat));
T = (T * stepT);
}
t = (t + dt);
}
return vec4f(accum, T);
}

fn raySegmentDist(_arg_ro: vec3f, _arg_rd: vec3f, _arg_a: vec3f, _arg_b: vec3f) -> vec3f {
var ro: vec3f = _arg_ro;
var rd: vec3f = _arg_rd;
var a: vec3f = _arg_a;
var b: vec3f = _arg_b;

var u_: vec3f = rd;
var v: vec3f = (b - a);
var w: vec3f = (ro - a);
var bDot: f32 = dot(u_, v);
var cDot: f32 = dot(v, v);
var dDot: f32 = dot(u_, w);
var eDot: f32 = dot(v, w);
var denom: f32 = (cDot - (bDot * bDot));
var tN: f32 = select((eDot - (bDot * dDot)), eDot, (denom < 1e-6));
var s: f32 = clamp((tN / max(select(denom, cDot, (denom < 1e-6)), 1e-6)), 0.0, 1.0);
var segPt: vec3f = (a + (v * s));
var rayT: f32 = max(dot((segPt - ro), rd), 0.0);
var rayPt: vec3f = (ro + (rd * rayT));
return vec3f(length((rayPt - segPt)), s, rayT);
}

fn evalSparkPos(_arg_pStart: vec3f, _arg_v0: vec3f, _arg_tau: f32) -> vec3f {
var pStart: vec3f = _arg_pStart;
var v0: vec3f = _arg_v0;
var tau: f32 = _arg_tau;

let G: f32 = 4.5;
let drag: f32 = 0.48;
var e: f32 = ((1.0 - exp(((-drag) * tau))) / drag);
var p: vec3f = (pStart + (v0 * e));
p = vec3f((p).x, (p.y - (((0.5 * G) * tau) * tau)), (p).z);
if ((p.y < 0.008)) {
var over: f32 = (0.008 - p.y);
p = vec3f((p).x, (0.008 + (over * 0.40)), (p).z);
}
return p;
}

fn renderSparks(_arg_ro: vec3f, _arg_rd: vec3f, _arg_sceneT: f32, _arg_glowScale: f32) -> vec3f {
var ro: vec3f = _arg_ro;
var rd: vec3f = _arg_rd;
var sceneT: f32 = _arg_sceneT;
var glowScale: f32 = _arg_glowScale;

if ((glowScale < 0.05)) {
return vec3f(0.0);
}
var sparkAccum: vec3f = vec3f(0.0);
var openSpread: f32 = (1.0 + (0.25 * clamp(u.open, 0.0, 1.0)));
var radScale: f32 = select(1.0, 0.65, (u.cam_mode == 1));
for (var i: i32 = 0; (i < 10); i = i + 1) {
var fi: f32 = f32(i);
var h1: vec3f = hash31(((fi * 17.31) + 3.7));
var h2: vec3f = hash31(((fi * 43.17) + 19.1));
var life: f32 = mix(0.88, 1.32, h1.x);
var age: f32 = (((u.time * 0.90) + (h1.y * life)) - life*floor(((u.time * 0.90) + (h1.y * life))/life));
var azim: f32;
var elev: f32;
var speed: f32;
if ((i < 7)) {
azim = mix(2.55, 3.55, h2.x);
elev = mix(0.56, 1.12, h2.y);
speed = (mix(2.1, 3.3, h2.z) * openSpread);
} else {
azim = mix((-0.75), 1.05, h2.x);
elev = mix(0.42, 0.96, h2.y);
speed = (mix(1.8, 2.8, h2.z) * openSpread);
}
var v0: vec3f = (vec3f((cos(azim) * cos(elev)), sin(elev), (sin(azim) * cos(elev))) * speed);
var pStart: vec3f = (P_IMPACT + vec3f(((h1.z - 0.5) * 0.10), 0.03, ((h2.z - 0.5) * 0.10)));
var dtShutter: f32 = 0.22;
var t0: f32 = max((age - dtShutter), 0.0);
var t1: f32 = age;
if (((t1 - t0) < 0.012)) {
continue;
}
var lifeFade: f32 = (smoothstep(0.0, 0.05, age) * smoothstep(life, (life * 0.58), age));
var coreRad: f32 = (0.0019 * radScale);
var haloRad: f32 = (0.0068 * radScale);
for (var sIdx: i32 = 0; (sIdx < 5); sIdx = sIdx + 1) {
var f0: f32 = (f32(sIdx) / 5.0);
var f1: f32 = (f32((sIdx + 1)) / 5.0);
var a: vec3f = evalSparkPos(pStart, v0, mix(t0, t1, f0));
var b: vec3f = evalSparkPos(pStart, v0, mix(t0, t1, f1));
var rs: vec3f = raySegmentDist(ro, rd, a, b);
if ((rs.z > (sceneT + 0.025))) {
continue;
}
if ((rs.x < (haloRad * 2.8))) {
var segS: f32 = mix(f0, f1, rs.y);
var core: f32 = exp(((-(rs.x * rs.x)) / (coreRad * coreRad)));
var halo: f32 = (exp(((-(rs.x * rs.x)) / (haloRad * haloRad))) * 0.24);
var trailRamp: f32 = ((pow(segS, 1.2) * 0.85) + 0.15);
var sCol: vec3f = mix(vec3f(3.4, 0.72, 0.06), vec3f(6.2, 4.1, 1.55), vec3f(pow(segS, 1.7)));
sparkAccum = (sparkAccum + ((((sCol * (core + halo)) * trailRamp) * lifeFade) * glowScale));
}
}
}
for (var i: i32 = 0; (i < 28); i = i + 1) {
var fi: f32 = (f32(i) + 20.0);
var h1: vec3f = hash31(((fi * 23.71) + 7.1));
var h2: vec3f = hash31(((fi * 59.13) + 31.4));
var isFleck: bool = (i >= 16);
var life: f32 = select(mix(0.45, 0.85, h1.x), mix(0.35, 0.75, h1.x), isFleck);
var age: f32 = (((u.time * 1.10) + (h1.y * life)) - life*floor(((u.time * 1.10) + (h1.y * life))/life));
var azim: f32 = select((h2.x * TAU), mix(2.15, 3.85, h2.x), (h1.z < 0.62));
var elev: f32 = mix(0.20, 1.28, h2.y);
var speed: f32 = (select(mix(1.5, 3.5, h2.z), mix(0.85, 2.35, h2.z), isFleck) * openSpread);
var v0: vec3f = (vec3f((cos(azim) * cos(elev)), sin(elev), (sin(azim) * cos(elev))) * speed);
var pStart: vec3f = (P_IMPACT + vec3f(((h1.z - 0.5) * 0.14), 0.03, ((h2.z - 0.5) * 0.14)));
var dtShutter: f32 = select(0.052, 0.018, isFleck);
var t0: f32 = max((age - dtShutter), 0.0);
var t1: f32 = age;
if (((t1 - t0) < 0.004)) {
continue;
}
var a: vec3f = evalSparkPos(pStart, v0, t0);
var b: vec3f = evalSparkPos(pStart, v0, t1);
var rs: vec3f = raySegmentDist(ro, rd, a, b);
if ((rs.z > (sceneT + 0.025))) {
continue;
}
var coreRad: f32 = (select(0.0018, 0.0015, isFleck) * radScale);
var haloRad: f32 = (select(0.0060, 0.0048, isFleck) * radScale);
if ((rs.x < (haloRad * 2.8))) {
var lifeFade: f32 = (smoothstep(0.0, 0.04, age) * smoothstep(life, (life * 0.55), age));
var core: f32 = exp(((-(rs.x * rs.x)) / (coreRad * coreRad)));
var halo: f32 = (exp(((-(rs.x * rs.x)) / (haloRad * haloRad))) * 0.22);
var trailRamp: f32 = ((pow(rs.y, 1.3) * 0.8) + 0.2);
var sCol: vec3f = mix(vec3f(3.2, 0.68, 0.05), vec3f(5.8, 3.6, 1.25), vec3f(pow(rs.y, 1.6)));
sparkAccum = (sparkAccum + ((((sCol * (core + halo)) * trailRamp) * lifeFade) * glowScale));
}
}
return sparkAccum;
}

fn evalBackground(_arg_rd: vec3f) -> vec3f {
var rd: vec3f = _arg_rd;

if ((u.light_mode == 1)) {
var grad: f32 = smoothstep((-0.3), 0.7, rd.y);
return vec3f(mix(0.13, 0.22, grad));
}
var gradY: f32 = smoothstep((-0.35), 0.70, rd.y);
var rightHaze: f32 = (smoothstep((-0.15), 0.85, rd.x) * smoothstep((-0.25), 0.55, rd.y));
var baseBg: vec3f = mix(vec3f(0.0045, 0.0055, 0.0080), vec3f(0.009, 0.013, 0.020), vec3f(gradY));
baseBg = (baseBg + ((vec3f(0.048, 0.062, 0.082) * rightHaze) * (0.55 + (0.45 * fbm2(((rd.xy * 4.5) + vec2f(0.0, ((-u.time) * 0.06))))))));
var beamX: f32 = smoothstep(0.065, 0.015, abs((fract(((rd.x * 2.5) + 0.35)) - 0.5)));
var beamY: f32 = smoothstep(0.050, 0.015, abs((fract(((rd.y * 3.0) + 0.20)) - 0.5)));
var girders: f32 = (clamp(((beamX * 0.7) + (beamY * 0.5)), 0.0, 1.0) * smoothstep((-0.1), 0.4, rd.y));
baseBg = (baseBg * (1.0 - (0.50 * girders)));
if ((u.light_mode == 3)) {
var backGlow: f32 = pow(max(dot(rd, normalize(vec3f((-0.22), 0.38, (-0.90)))), 0.0), 6.0);
baseBg = (baseBg + (vec3f(0.28, 0.32, 0.38) * backGlow));
}
return baseBg;
}

fn D_GGX(_arg_ndh: f32, _arg_rough: f32) -> f32 {
var ndh: f32 = _arg_ndh;
var rough: f32 = _arg_rough;

var a: f32 = (rough * rough);
var a2: f32 = (a * a);
var d: f32 = (((ndh * ndh) * (a2 - 1.0)) + 1.0);
return (a2 / (((PI * d) * d) + 1e-6));
}

fn G_SchlickGGX(_arg_ndv: f32, _arg_rough: f32) -> f32 {
var ndv: f32 = _arg_ndv;
var rough: f32 = _arg_rough;

var r: f32 = (rough + 1.0);
var k: f32 = ((r * r) / 8.0);
return (ndv / (((ndv * (1.0 - k)) + k) + 1e-6));
}

fn fresnelSchlick(_arg_cosTheta: f32, _arg_F0: vec3f) -> vec3f {
var cosTheta: f32 = _arg_cosTheta;
var F0: vec3f = _arg_F0;

return (F0 + ((1.0 - F0) * pow(clamp((1.0 - cosTheta), 0.0, 1.0), 5.0)));
}

fn evalBRDF(_arg_n: vec3f, _arg_v: vec3f, _arg_l: vec3f, _arg_albedo: vec3f, _arg_rough: f32, _arg_metallic: f32) -> vec3f {
var n: vec3f = _arg_n;
var v: vec3f = _arg_v;
var l: vec3f = _arg_l;
var albedo: vec3f = _arg_albedo;
var rough: f32 = _arg_rough;
var metallic: f32 = _arg_metallic;

var h: vec3f = normalize((v + l));
var ndl: f32 = max(dot(n, l), 0.0);
var ndv: f32 = max(dot(n, v), 0.001);
var ndh: f32 = max(dot(n, h), 0.0);
var vdh: f32 = max(dot(v, h), 0.0);
var F0: vec3f = mix(vec3f(0.04), albedo, vec3f(metallic));
var D: f32 = D_GGX(ndh, rough);
var G: f32 = (G_SchlickGGX(ndv, rough) * G_SchlickGGX(ndl, rough));
var F: vec3f = fresnelSchlick(vdh, F0);
var spec: vec3f = (((D * G) * F) / (((4.0 * ndv) * ndl) + 0.001));
var kD: vec3f = ((1.0 - F) * (1.0 - metallic));
return ((((kD * albedo) / PI) + spec) * ndl);
}

fn thermiteColor(_arg_temp: f32) -> vec3f {
var temp: f32 = _arg_temp;

temp = clamp(temp, 0.0, 1.0);
var c0: vec3f = vec3f(0.45, 0.04, 0.005);
var c1: vec3f = vec3f(2.20, 0.40, 0.025);
var c2: vec3f = vec3f(4.60, 1.95, 0.22);
var c3: vec3f = vec3f(7.40, 6.20, 3.60);
if ((temp < 0.35)) {
return mix(c0, c1, vec3f((temp / 0.35)));
}
if ((temp < 0.72)) {
return mix(c1, c2, vec3f(((temp - 0.35) / 0.37)));
}
return mix(c2, c3, vec3f(((temp - 0.72) / 0.28)));
}

fn shadeSurface(_arg_p: vec3f, _arg_n: vec3f, _arg_v: vec3f, _arg_mat: f32, _arg_keyDir: vec3f, _arg_keyCol: vec3f, _arg_glowScale: f32) -> vec3f {
var p: vec3f = _arg_p;
var n: vec3f = _arg_n;
var v: vec3f = _arg_v;
var mat: f32 = _arg_mat;
var keyDir: vec3f = _arg_keyDir;
var keyCol: vec3f = _arg_keyCol;
var glowScale: f32 = _arg_glowScale;

var albedo: vec3f = vec3f(0.15);
var rough: f32 = 0.65;
var metallic: f32 = 0.0;
var emissive: vec3f = vec3f(0.0);
if ((mat == MAT_BENCH)) {
var g1: f32 = fbm2((p.xz * 3.8));
var g2: f32 = fbm2((p.xz * 22.0));
albedo = mix(vec3f(0.042, 0.042, 0.045), vec3f(0.125, 0.122, 0.120), vec3f(((g1 * 0.65) + (g2 * 0.35))));
rough = mix(0.86, 0.58, g2);
metallic = 0.04;
var ashPatch: f32 = (smoothstep(0.55, 0.05, length((p.xz - vec2f((-0.48), 0.72)))) * smoothstep(0.32, 0.74, fbm2((p.xz * 8.5))));
albedo = mix(albedo, vec3f(0.42, 0.44, 0.47), vec3f((ashPatch * 0.75)));
rough = mix(rough, 0.94, ashPatch);
} else {
if ((mat == MAT_STEEL)) {
var sp: vec3f = (p - vec3f(0.0, (-0.052), 0.0));
sp = vec3f(((rot2((-0.62)) * sp.xz)).x, (sp).y, ((rot2((-0.62)) * sp.xz)).y);
var brush: f32 = fbm2(vec2f((sp.x * 52.0), (sp.z * 7.0)));
var millScale: f32 = fbm2((sp.xz * 4.6));
albedo = mix(vec3f(0.085, 0.095, 0.11), vec3f(0.22, 0.235, 0.255), vec3f(((brush * 0.55) + (millScale * 0.45))));
rough = mix(0.22, 0.46, ((millScale * 0.65) + (brush * 0.35)));
metallic = 0.84;
var rImp: f32 = length((p.xz - P_IMPACT.xz));
var scorch: f32 = smoothstep(0.52, 0.20, rImp);
albedo = mix(albedo, vec3f(0.035, 0.038, 0.052), vec3f((scorch * 0.60)));
var ashDust: f32 = (smoothstep(0.54, 0.82, fbm2((sp.xz * 10.5))) * smoothstep(0.20, 0.60, rImp));
var ashSpecks: f32 = (smoothstep(0.76, 0.88, noise2((sp.xz * 48.0))) * smoothstep(0.18, 0.72, rImp));
var ashAmt: f32 = clamp(((ashDust * 0.55) + (ashSpecks * 0.65)), 0.0, 0.85);
albedo = mix(albedo, vec3f(0.48, 0.50, 0.53), vec3f(ashAmt));
rough = mix(rough, 0.90, ashAmt);
metallic = mix(metallic, 0.10, ashAmt);
var hotRim: f32 = (smoothstep(0.30, 0.17, rImp) * smoothstep((-0.015), 0.0, p.y));
var slagNoise: f32 = fbm2((p.xz * 26.0));
emissive = (emissive + (((thermiteColor((hotRim * (0.45 + (0.35 * slagNoise)))) * hotRim) * 0.78) * glowScale));
} else {
if ((mat == MAT_BOLT)) {
albedo = vec3f(0.13, 0.14, 0.15);
rough = 0.34;
metallic = 0.86;
} else {
if ((mat == MAT_CRUCIBLE_OUT)) {
var pit: f32 = fbm3((p * 11.5));
var fine: f32 = noise3((p * 38.0));
albedo = mix(vec3f(0.050, 0.048, 0.048), vec3f(0.145, 0.140, 0.138), vec3f(((pit * 0.65) + (fine * 0.35))));
rough = mix(0.42, 0.82, pit);
metallic = 0.58;
var cp: vec3f = toCrucibleSpace(p);
var nearLip: f32 = smoothstep(0.24, 0.43, cp.y);
var vein: f32 = smoothstep(0.76, 0.90, fbm3Fast((cp * 15.0)));
emissive = (emissive + ((((vec3f(1.9, 0.42, 0.04) * vein) * nearLip) * 0.45) * glowScale));
} else {
if ((mat == MAT_CRUCIBLE_IN)) {
var cp: vec3f = toCrucibleSpace(p);
var depthHeat: f32 = smoothstep(0.42, (-0.18), cp.y);
var wallTex: f32 = fbm3(((cp * 9.5) + vec3f(0.0, ((-u.time) * 0.12), 0.0)));
var crack: f32 = (1.0 - smoothstep(0.0, 0.14, abs((fbm3Fast((cp * 15.0)) - 0.52))));
albedo = vec3f(0.16, 0.10, 0.06);
rough = 0.78;
metallic = 0.08;
var temp: f32 = clamp((((0.24 + (0.36 * depthHeat)) + (0.24 * (wallTex - 0.35))) + (0.26 * crack)), 0.08, 0.86);
emissive = ((thermiteColor(temp) * ((0.48 + (0.35 * depthHeat)) + (0.28 * crack))) * glowScale);
} else {
if ((mat == MAT_MOLTEN)) {
var flow1: f32 = fbm3(vec3f((p.x * 13.0), ((p.y * 7.0) + (u.time * 10.0)), (p.z * 13.0)));
var flow2: f32 = fbm3Fast(vec3f((p.x * 26.0), ((p.y * 14.0) + (u.time * 16.0)), (p.z * 26.0)));
var ndv: f32 = max(dot(n, v), 0.0);
var coreMask: f32 = pow(ndv, 1.55);
var temp: f32 = clamp((((0.32 + (0.52 * coreMask)) + (0.26 * (flow1 - 0.46))) + (0.12 * (flow2 - 0.5))), 0.18, 1.0);
var impBoost: f32 = smoothstep(0.26, 0.04, length((p - P_IMPACT)));
temp = clamp((temp + (0.18 * impBoost)), 0.0, 1.0);
albedo = select(vec3f(0.22, 0.12, 0.06), vec3f(0.74), (u.light_mode == 1));
rough = 0.24;
metallic = 0.12;
emissive = ((thermiteColor(temp) * (0.85 + (0.35 * impBoost))) * glowScale);
}
}
}
}
}
}
if ((u.light_mode == 1)) {
var aLum: f32 = dot(albedo, vec3f(0.299, 0.587, 0.114));
albedo = vec3f(((aLum * 1.15) + 0.06));
emissive = (vec3f(dot(emissive, vec3f(0.299, 0.587, 0.114))) * 0.06);
}
var ao: f32 = calcAO(p, n);
var col: vec3f = vec3f(0.0);
var shKey: f32 = calcSoftShadow((p + (n * 0.006)), keyDir, 0.03, 4.5, 10.0);
col = (col + ((evalBRDF(n, v, keyDir, albedo, rough, metallic) * keyCol) * shKey));
var toImp: vec3f = ((P_IMPACT + vec3f(0.0, 0.10, 0.0)) - p);
var dImp2: f32 = dot(toImp, toImp);
var dImp: f32 = sqrt(dImp2);
var lImp: vec3f = (toImp / max(dImp, 1e-4));
var attenImp: f32 = (1.0 / (0.14 + (dImp2 * 2.6)));
var shImp: f32 = select(calcSoftShadow((p + (n * 0.008)), lImp, 0.04, max((dImp - 0.15), 0.05), 8.0), 1.0, (mat == MAT_MOLTEN));
var impLightCol: vec3f = ((((vec3f(1.0, 0.48, 0.12) * 5.2) * attenImp) * shImp) * glowScale);
col = (col + (evalBRDF(n, v, lImp, albedo, rough, metallic) * impLightCol));
var pMidStream: vec3f = vec3f(0.01, 0.78, 0.05);
var toSt: vec3f = (pMidStream - p);
var dSt2: f32 = dot(toSt, toSt);
var lSt: vec3f = (toSt / max(sqrt(dSt2), 1e-4));
var attenSt: f32 = (1.0 / (0.26 + (dSt2 * 2.4)));
var stLightCol: vec3f = (((vec3f(1.0, 0.52, 0.15) * 2.2) * attenSt) * glowScale);
col = (col + (evalBRDF(n, v, lSt, albedo, rough, metallic) * stLightCol));
var skyFill: vec3f = select(select(vec3f(0.052, 0.068, 0.090), vec3f(0.14, 0.17, 0.22), (u.light_mode == 3)), vec3f(0.32), (u.light_mode == 1));
var gndFill: vec3f = select(vec3f(0.022, 0.018, 0.015), vec3f(0.12), (u.light_mode == 1));
var amb: vec3f = (mix(gndFill, skyFill, vec3f(((n.y * 0.5) + 0.5))) * ao);
col = (col + ((albedo * amb) * (1.0 - (metallic * 0.65))));
var fres: f32 = pow((1.0 - max(dot(n, v), 0.0)), 4.0);
col = (col + ((((mix(vec3f(0.04), albedo, vec3f(metallic)) * skyFill) * (0.35 + (0.75 * fres))) * (1.0 - (rough * 0.72))) * ao));
col = (col + emissive);
return col;
}

fn acesFilmic(_arg_x: vec3f) -> vec3f {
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
var uv: vec2f = ((gFragCoord - (0.5 * u.res.xy)) / min(u.res.x, u.res.y));
var ro: vec3f;
var ta: vec3f;
var focal: f32;
if ((u.cam_mode == 1)) {
ro = vec3f(0.34, 0.48, 1.32);
ta = vec3f((-0.02), 0.08, 0.02);
focal = 2.05;
} else {
ro = vec3f((-0.02), 1.44, 3.68);
ta = vec3f(0.04, 0.80, 0.0);
focal = 1.62;
}
var ww: vec3f = normalize((ta - ro));
var uu: vec3f = normalize(cross(ww, vec3f(0.0, 1.0, 0.0)));
var vv: vec3f = cross(uu, ww);
var rd: vec3f = normalize((((uv.x * uu) + (uv.y * vv)) + (focal * ww)));
var keyDir: vec3f;
var keyCol: vec3f;
var glowScale: f32 = 1.0;
if ((u.light_mode == 1)) {
keyDir = normalize(vec3f(0.45, 0.78, 0.42));
keyCol = vec3f(1.55);
glowScale = 0.14;
} else {
if ((u.light_mode == 2)) {
keyDir = normalize(vec3f((-0.90), 0.22, 0.37));
keyCol = vec3f(1.85, 1.68, 1.48);
glowScale = 0.72;
} else {
if ((u.light_mode == 3)) {
keyDir = normalize(vec3f((-0.22), 0.42, (-0.88)));
keyCol = vec3f(1.95, 2.05, 2.25);
glowScale = 0.82;
} else {
keyDir = normalize(vec3f(0.55, 0.72, 0.42));
keyCol = vec3f(0.38, 0.44, 0.54);
glowScale = 1.0;
}
}
}
var t: f32 = 0.05;
var maxT: f32 = 16.0;
var hitMat: f32 = 0.0;
for (var i: i32 = 0; (i < 110); i = i + 1) {
var h: vec2f = mapScene((ro + (rd * t)));
if ((h.x < 0.0014)) {
hitMat = h.y;
break;
}
t = (t + (h.x * 0.85));
if ((t > maxT)) {
break;
}
}
var col: vec3f;
var sceneT: f32 = maxT;
if ((hitMat > 0.5)) {
sceneT = t;
var p: vec3f = (ro + (rd * t));
var n: vec3f = calcNormal(p);
col = shadeSurface(p, n, (-rd), hitMat, keyDir, keyCol, glowScale);
var fog: f32 = (1.0 - exp(((-max((t - 3.4), 0.0)) * 0.12)));
col = mix(col, evalBackground(rd), vec3f(clamp(fog, 0.0, 0.85)));
} else {
col = evalBackground(rd);
}
var jitter: f32 = hash12((gFragCoord + (fract((u.time * 17.3)) * 100.0)));
var smoke: vec4f = marchSmoke(ro, rd, sceneT, jitter, keyDir, keyCol, glowScale);
col = ((col * smoke.w) + smoke.xyz);
var sparks: vec3f = renderSparks(ro, rd, sceneT, select(glowScale, 0.16, (u.light_mode == 1)));
if ((u.light_mode == 1)) {
sparks = vec3f(dot(sparks, vec3f(0.299, 0.587, 0.114)));
}
col = (col + sparks);
if ((u.light_mode != 1)) {
var toImpRay: vec3f = ((P_IMPACT + vec3f(0.0, 0.05, 0.0)) - ro);
var tProj: f32 = max(dot(toImpRay, rd), 0.0);
if ((tProj < (sceneT + 0.18))) {
var dImpRay: f32 = length((toImpRay - (rd * tProj)));
var haloGain: f32 = select(0.48, 0.28, (u.cam_mode == 1));
var impGlow: f32 = ((exp(((-dImpRay) * 6.5)) * haloGain) + (exp(((-dImpRay) * 2.4)) * (haloGain * 0.18)));
col = (col + ((vec3f(1.0, 0.48, 0.12) * impGlow) * glowScale));
}
}
var exposure: f32 = select(select(0.86, 0.68, (u.cam_mode == 1)), 1.05, (u.light_mode == 1));
col = (col * exposure);
col = acesFilmic(col);
col = min(col, (vec3f(0.955) + (0.030 * tanh((max((col - 0.955), vec3f(0.0)) * 20.0)))));
var vig: f32 = (1.0 - (0.16 * dot(uv, uv)));
col = (col * clamp(vig, 0.78, 1.0));
col = max(col, vec3f(0.0016));
col = pow(clamp(col, vec3f(0.0), vec3f(1.0)), vec3f((1.0 / 2.2)));
if ((u.light_mode == 1)) {
col = vec3f(dot(col, vec3f(0.299, 0.587, 0.114)));
}
fragColor = vec4f(col, 1.0);
}
return fragColor;
}
