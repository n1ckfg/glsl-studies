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

fn hash31(_arg_p: f32) -> vec3f {
var p: f32 = _arg_p;

var p3: vec3f = fract((vec3f(p) * vec3f(0.1031, 0.1030, 0.0973)));
p3 = (p3 + dot(p3, (p3.yzx + 33.33)));
return fract(((p3.xxy + p3.yzz) * p3.zyx));
}

fn hash33(_arg_p3: vec3f) -> vec3f {
var p3: vec3f = _arg_p3;

p3 = fract((p3 * vec3f(0.1031, 0.1030, 0.0973)));
p3 = (p3 + dot(p3, (p3.yxz + 33.33)));
return fract(((p3.xxy + p3.yxx) * p3.zyx));
}

fn ign(_arg_p: vec2f) -> f32 {
var p: vec2f = _arg_p;

return fract((52.9829189 * fract(dot(p, vec2f(0.06711056, 0.00583715)))));
}

fn noise2(_arg_p: vec2f) -> f32 {
var p: vec2f = _arg_p;

var i: vec2f = floor(p);
var f: vec2f = fract(p);
var u_: vec2f = ((f * f) * (3.0 - (2.0 * f)));
var a: f32 = hash12(i);
var b: f32 = hash12((i + vec2f(1.0, 0.0)));
var c: f32 = hash12((i + vec2f(0.0, 1.0)));
var d: f32 = hash12((i + vec2f(1.0, 1.0)));
return mix(mix(a, b, u_.x), mix(c, d, u_.x), u_.y);
}

fn noise3(_arg_p: vec3f) -> f32 {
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
return mix(mix(mix(n000, n100, u_.x), mix(n010, n110, u_.x), u_.y), mix(mix(n001, n101, u_.x), mix(n011, n111, u_.x), u_.y), u_.z);
}

const ROT2: mat2x2f = mat2x2f(0.80, (-0.60), 0.60, 0.80);

fn fbm2(_arg_p: vec2f) -> f32 {
var p: vec2f = _arg_p;

var v: f32 = 0.0;
var a: f32 = 0.5;
for (var i: i32 = 0; (i < 5); i = i + 1) {
v = (v + (a * noise2(p)));
p = (((ROT2 * p) * 2.04) + vec2f(17.1, 31.7));
a = (a * 0.5);
}
return v;
}

fn fbm3(_arg_p: vec3f) -> f32 {
var p: vec3f = _arg_p;

var v: f32 = 0.0;
var a: f32 = 0.5;
for (var i: i32 = 0; (i < 4); i = i + 1) {
v = (v + (a * noise3(p)));
p = ((vec3f(((0.80 * p.x) - (0.60 * p.z)), ((p.y * 1.02) + 13.7), ((0.60 * p.x) + (0.80 * p.z))) * 2.03) + vec3f(7.3, 19.1, 11.4));
a = (a * 0.5);
}
return v;
}

fn billow3(_arg_p: vec3f) -> f32 {
var p: vec3f = _arg_p;

var v: f32 = 0.0;
var a: f32 = 0.52;
for (var i: i32 = 0; (i < 4); i = i + 1) {
var n: f32 = noise3(p);
var b: f32 = (1.0 - abs(((n * 2.0) - 1.0)));
v = (v + ((a * b) * b));
p = ((vec3f(((0.80 * p.x) - (0.60 * p.z)), ((p.y * 1.04) + 9.2), ((0.60 * p.x) + (0.80 * p.z))) * 2.08) + vec3f(11.7, 5.3, 23.1));
a = (a * 0.48);
}
return v;
}

fn gritSpeck(_arg_p: vec3f) -> f32 {
var p: vec3f = _arg_p;

var cell: vec3f = floor(p);
var f: vec3f = fract(p);
var rnd: vec3f = hash33(cell);
if ((rnd.z < 0.58)) {
return 0.0;
}
var center: vec3f = (0.22 + (0.56 * rnd));
var d: f32 = length((f - center));
var r: f32 = mix(0.06, 0.145, hash13((cell + 19.3)));
return (1.0 - smoothstep((r * 0.55), r, d));
}

fn rotAxis(_arg_ax: vec3f, _arg_a: f32) -> mat3x3f {
var ax: vec3f = _arg_ax;
var a: f32 = _arg_a;

var s: f32 = sin(a);
var c: f32 = cos(a);
var oc: f32 = (1.0 - c);
return mat3x3f((((oc * ax.x) * ax.x) + c), (((oc * ax.x) * ax.y) - (ax.z * s)), (((oc * ax.z) * ax.x) + (ax.y * s)), (((oc * ax.x) * ax.y) + (ax.z * s)), (((oc * ax.y) * ax.y) + c), (((oc * ax.y) * ax.z) - (ax.x * s)), (((oc * ax.z) * ax.x) - (ax.y * s)), (((oc * ax.y) * ax.z) + (ax.x * s)), (((oc * ax.z) * ax.z) + c));
}

fn craterRadiusAt(_arg_xz: vec2f) -> f32 {
var xz: vec2f = _arg_xz;

var ang: f32 = atan2(xz.y, xz.x);
var jag: f32 = ((((0.11 * sin(((ang * 3.0) + 0.7))) + (0.075 * cos(((ang * 5.0) - 1.3)))) + (0.05 * sin(((ang * 9.0) + 2.1)))) + (0.035 * cos(((ang * 15.0) - 0.4))));
return (1.48 + jag);
}

fn groundHeight(_arg_xz: vec2f) -> f32 {
var xz: vec2f = _arg_xz;

var r: f32 = length(xz);
var rC: f32 = craterRadiusAt(xz);
var rNorm: f32 = (r / rC);
var pitMask: f32 = (1.0 - smoothstep(0.60, 1.02, rNorm));
var wallSteep: f32 = (smoothstep(0.55, 0.98, rNorm) * (1.0 - smoothstep(0.98, 1.14, rNorm)));
var pit: f32 = ((-0.98) * pitMask);
var ang: f32 = atan2(xz.y, xz.x);
var wallGouge: f32 = (((abs(((noise2(vec2f((ang * 11.0), (r * 5.0))) * 2.0) - 1.0)) - 0.45) * 0.24) * wallSteep);
var rim: f32 = (0.26 * exp((-pow(((rNorm - 1.12) / 0.34), 2.0))));
var radialStrata: f32 = (((noise2(vec2f((ang * 8.0), (r * 2.5))) - 0.45) * 0.15) * exp((-pow(((rNorm - 1.18) / 0.55), 2.0))));
var macroRoll: f32 = (((fbm2(((xz * 0.45) + vec2f(3.1, (-1.7)))) - 0.5) * 0.22) * smoothstep(0.8, 2.4, rNorm));
var clodsMed: f32 = (pow((1.0 - abs(((noise2((xz * 2.6)) * 2.0) - 1.0))), 1.6) * 0.13);
var clodsFine: f32 = (pow((1.0 - abs(((noise2(((xz * 7.5) + 4.3)) * 2.0) - 1.0))), 1.5) * 0.055);
var grit: f32 = ((noise2((xz * 21.0)) - 0.5) * 0.026);
var soilRough: f32 = (((clodsMed + clodsFine) + grit) * (0.45 + (0.80 * smoothstep(0.55, 1.05, rNorm))));
return ((((((pit + wallGouge) + rim) + radialStrata) + macroRoll) + soilRough) - 0.05);
}

fn sdGround(_arg_p: vec3f) -> f32 {
var p: vec3f = _arg_p;

var h: f32 = groundHeight(p.xz);
return ((p.y - h) * 0.54);
}

struct ClodKin {
    pos: vec3f,
    rad: f32,
    axis: vec3f,
    angle: f32,
    seed: f32,
}

fn getClod(_arg_id: i32) -> ClodKin {
var id: i32 = _arg_id;

var fid: f32 = f32(id);
var h: vec3f = hash31(((fid * 13.71) + 4.19));
var h2: vec3f = hash31(((fid * 29.37) + 11.83));
var blastOpen: f32 = (1.0 + (0.08 * u.open));
var grav: f32 = 2.15;
var period: f32 = 3.0;
var p0: vec3f = vec3f(0.0);
var vel: vec3f = vec3f(0.0);
var rad: f32 = 0.15;
var phase: f32 = 0.0;
if ((id == 0)) {
phase = 0.05;
p0 = vec3f(0.04, (-0.32), 0.18);
vel = (vec3f(0.24, 3.02, 0.68) * blastOpen);
rad = 0.33;
} else {
if ((id == 1)) {
phase = 0.25;
p0 = vec3f(0.18, (-0.30), 0.22);
vel = (vec3f(0.58, 2.58, 0.56) * blastOpen);
rad = 0.26;
} else {
if ((id == 2)) {
phase = 0.38;
p0 = vec3f((-0.18), (-0.28), 0.10);
vel = (vec3f((-0.92), 3.92, 0.36) * blastOpen);
rad = 0.24;
} else {
if ((id == 3)) {
phase = 0.12;
p0 = vec3f((-0.22), (-0.30), 0.25);
vel = (vec3f((-1.32), 2.38, 0.42) * blastOpen);
rad = 0.19;
} else {
if ((id == 4)) {
phase = 0.52;
p0 = vec3f((-0.28), (-0.25), 0.30);
vel = (vec3f((-0.98), 2.26, 0.62) * blastOpen);
rad = 0.17;
} else {
if ((id == 5)) {
phase = 0.18;
p0 = vec3f((-0.08), (-0.35), 0.20);
vel = (vec3f((-0.16), 2.52, 0.65) * blastOpen);
rad = 0.18;
} else {
var side: f32 = select((-1.0), 1.0, ((fid - 2.0*floor(fid/2.0)) < 0.5));
var az: f32 = (((((h.x * 0.85) + 0.15) * PI) * side) + ((h2.x - 0.5) * 0.5));
var spread: f32 = mix(0.55, 1.75, h.y);
phase = (fract(((fid * 0.231) + 0.17)) * period);
p0 = vec3f((cos(az) * 0.32), (-0.34), (sin(az) * 0.28));
vel = (vec3f((cos(az) * spread), mix(2.35, 3.95, h.z), (((sin(az) * spread) * 0.62) + 0.22)) * blastOpen);
rad = mix(0.08, 0.165, (h2.y * h2.y));
}
}
}
}
}
}
var tau: f32 = ((u.time + phase) - period*floor((u.time + phase)/period));
var env: f32 = (smoothstep(0.0, 0.16, tau) * (1.0 - smoothstep(2.45, 2.92, tau)));
var pos: vec3f = ((p0 + (vel * tau)) + vec3f(0.0, ((((-0.5) * grav) * tau) * tau), 0.0));
var axis: vec3f = normalize((((h2 * 2.0) - 1.0) + vec3f(0.01, 0.02, (-0.01))));
var spinRate: f32 = (mix(1.8, 4.6, h.x) * select((-1.0), 1.0, (h.z > 0.5)));
var angle: f32 = ((u.time * spinRate) + (fid * 2.17));
var k: ClodKin;
k.pos = pos;
k.rad = (rad * env);
k.axis = axis;
k.angle = angle;
k.seed = ((fid * 7.31) + 1.13);
return k;
}

fn sdJaggedClod(_arg_p: vec3f, _arg_k: ClodKin) -> f32 {
var p: vec3f = _arg_p;
var k: ClodKin = _arg_k;

if ((k.rad < 0.01)) {
return 1e5;
}
var q: vec3f = (p - k.pos);
var bound: f32 = (length(q) - (k.rad * 1.45));
if ((bound > 0.20)) {
return bound;
}
q = (rotAxis(k.axis, k.angle) * q);
var s: vec3f = (q / k.rad);
var h: vec3f = hash31(k.seed);
var dims: vec3f = vec3f(mix(0.70, 1.15, h.x), mix(0.55, 0.96, h.y), mix(0.68, 1.10, h.z));
var bq: vec3f = (abs(s) - dims);
var d: f32 = (length(max(bq, vec3f(0.0))) + min(max(bq.x, max(bq.y, bq.z)), 0.0));
var c1: f32 = (dot(s, normalize(vec3f(0.66, 0.54, (-0.52)))) - 0.66);
var c2: f32 = (dot(s, normalize(vec3f((-0.74), 0.40, 0.54))) - 0.62);
var c3: f32 = (dot(s, normalize(vec3f(0.18, (-0.82), 0.54))) - 0.60);
var c4: f32 = (dot(s, normalize(vec3f((-0.42), (-0.60), (-0.68)))) - 0.64);
var c5: f32 = (dot(s, normalize(vec3f(0.78, (-0.25), 0.57))) - 0.68);
d = max(d, max(max(c1, c2), max(c3, max(c4, c5))));
var n1: f32 = (noise3(((s * 3.4) + vec3f(k.seed))) - 0.5);
var n2: f32 = (abs(((noise3(((s * 7.8) + vec3f((k.seed * 1.7)))) * 2.0) - 1.0)) - 0.5);
var n3: f32 = (noise3(((s * 15.5) + vec3f((k.seed * 2.9)))) - 0.5);
var strata: f32 = (sin(((s.y * 13.0) + (n1 * 5.0))) * 0.045);
d = (d + ((((n1 * 0.26) + (n2 * 0.14)) + (n3 * 0.055)) + strata));
return ((d * k.rad) * 0.58);
}

fn mapScene(_arg_p: vec3f) -> vec2f {
var p: vec3f = _arg_p;

var dG: f32 = sdGround(p);
var res: vec2f = vec2f(dG, 0.0);
if ((((p.y > (-0.6)) && (p.y < 5.6)) && (dot(p.xz, p.xz) < 28.0))) {
for (var i: i32 = 0; (i < 16); i = i + 1) {
var ck: ClodKin = getClod(i);
if ((ck.rad < 0.01)) {
continue;
}
var dC: f32 = sdJaggedClod(p, ck);
if ((dC < res.x)) {
res = vec2f(dC, 1.0);
}
}
}
return res;
}

fn calcNormal(_arg_p: vec3f) -> vec3f {
var p: vec3f = _arg_p;

let eps: f32 = 0.0024;
let k: vec2f = vec2f(1.0, (-1.0));
return normalize(((((k.xyy * mapScene((p + (k.xyy * eps))).x) + (k.yyx * mapScene((p + (k.yyx * eps))).x)) + (k.yxy * mapScene((p + (k.yxy * eps))).x)) + (k.xxx * mapScene((p + (k.xxx * eps))).x)));
}

fn bumpNormal(_arg_p: vec3f, _arg_n: vec3f, _arg_scale: f32, _arg_strength: f32) -> vec3f {
var p: vec3f = _arg_p;
var n: vec3f = _arg_n;
var scale: f32 = _arg_scale;
var strength: f32 = _arg_strength;

var e: f32 = 0.006;
var c1: f32 = noise3((p * scale));
var g1: vec3f = (vec3f((noise3(((p + vec3f(e, 0.0, 0.0)) * scale)) - c1), (noise3(((p + vec3f(0.0, e, 0.0)) * scale)) - c1), (noise3(((p + vec3f(0.0, 0.0, e)) * scale)) - c1)) / e);
var s2: f32 = (scale * 2.4);
var c2: f32 = noise3((p * s2));
var g2: vec3f = (vec3f((noise3(((p + vec3f(e, 0.0, 0.0)) * s2)) - c2), (noise3(((p + vec3f(0.0, e, 0.0)) * s2)) - c2), (noise3(((p + vec3f(0.0, 0.0, e)) * s2)) - c2)) / e);
var grad: vec3f = ((g1 * 0.65) + (g2 * 0.35));
grad = (grad - (n * dot(grad, n)));
return normalize((n - (grad * strength)));
}

const VOL_CENTER: vec3f = vec3f(0.15, 2.05, 0.0);

const VOL_RADIUS: f32 = 4.95;

fn evalPlume(_arg_p: vec3f) -> vec3f {
var p: vec3f = _arg_p;

var distCenter: f32 = length((p - VOL_CENTER));
if ((distCenter >= VOL_RADIUS)) {
return vec3f(0.0);
}
var boundFade: f32 = (1.0 - smoothstep((VOL_RADIUS * 0.66), (VOL_RADIUS * 0.94), distCenter));
if ((boundFade < 0.001)) {
return vec3f(0.0);
}
var t: f32 = u.time;
var h: f32 = max((p.y + 0.35), 0.0);
var blastScale: f32 = (1.0 + (0.06 * u.open));
var vRad: f32 = ((0.94 + (0.42 * pow(h, 1.04))) * blastScale);
var rCore: f32 = length((p.xz - vec2f((0.05 * h), ((-0.05) * h))));
var envCore: f32 = (1.0 - smoothstep((0.24 * vRad), (0.90 * vRad), rCore));
envCore = (envCore * (smoothstep((-0.48), 0.22, p.y) * (1.0 - smoothstep(2.45, 4.15, p.y))));
var dR: vec2f = (p.xz - vec2f((0.22 + (0.22 * h)), ((-0.10) - (0.04 * h))));
var rRight: f32 = length(dR);
var envRight: f32 = (1.0 - smoothstep(0.30, (1.18 + (0.16 * h)), rRight));
envRight = (envRight * (smoothstep(0.45, 1.45, p.y) * (1.0 - smoothstep(3.45, 4.75, p.y))));
var cLeft: vec3f = vec3f((-0.96), 1.98, 0.14);
var rLeft: f32 = length(((p - cLeft) * vec3f(0.86, 0.72, 0.92)));
var envLeft: f32 = (1.0 - smoothstep(0.28, 1.20, rLeft));
var rCollar: f32 = length(p.xz);
var envCollar: f32 = (((1.0 - smoothstep(0.62, 1.78, rCollar)) * smoothstep((-0.35), 0.12, p.y)) * (1.0 - smoothstep(0.32, 1.08, p.y)));
var env: f32 = max(max(envCore, (envRight * 0.96)), max((envLeft * 0.94), (envCollar * 0.76)));
var radDir: vec3f = (vec3f(p.x, 0.0, p.z) / (length(p.xz) + 0.35));
var advP: vec3f = ((p - vec3f(0.0, (t * 1.10), 0.0)) - (radDir * ((t * 0.20) * clamp((h * 0.4), 0.0, 1.0))));
var dust: f32 = 0.0;
var grit: f32 = 0.0;
if ((env > 0.005)) {
var warp: vec3f = vec3f((noise3(((advP * 0.88) + vec3f(1.2, 0.0, 3.4))) - 0.5), (noise3(((advP * 0.88) + vec3f(5.7, 2.1, 0.8))) - 0.5), (noise3(((advP * 0.88) + vec3f(2.9, 6.4, 4.1))) - 0.5));
var q: vec3f = (advP + (warp * (0.48 + (0.11 * h))));
var b: f32 = billow3((q * 0.98));
var detail: f32 = fbm3(((q * 2.35) + vec3f(0.0, ((-t) * 0.55), 0.0)));
var shape: f32 = ((env * (0.62 + (0.82 * b))) - (0.36 - (0.18 * detail)));
dust = (smoothstep(0.04, 0.42, shape) * (1.85 + (1.55 * b)));
var cp: vec3f = (p - vec3f((-0.10), (-0.04), 0.06));
var coreClear: f32 = (1.0 - (0.62 * exp(((-dot(cp, cp)) * 2.4))));
dust = (dust * coreClear);
}
var gritEnv: f32 = (((1.0 - smoothstep((0.65 * vRad), (1.48 * vRad), length(p.xz))) * smoothstep((-0.10), 0.45, p.y)) * (1.0 - smoothstep(3.2, 4.6, p.y)));
if ((gritEnv > 0.01)) {
var gritP: vec3f = ((p - vec3f(0.0, (t * 1.65), 0.0)) - (radDir * (t * 0.55)));
var g1: f32 = gritSpeck((gritP * 5.2));
var g2: f32 = gritSpeck(((gritP * 9.4) + vec3f(7.1, 3.3, 11.7)));
grit = (((g1 * 1.0) + (g2 * 0.7)) * gritEnv);
}
var pulse: f32 = ((0.90 + (0.14 * sin((t * 7.5)))) + (0.08 * sin((t * 17.3))));
var fp: vec3f = (p - vec3f((-0.12), (-0.20), 0.06));
var fDist: f32 = length((fp * vec3f(1.12, 0.86, 1.12)));
var fireTurb: f32 = fbm3(((p * 2.7) - vec3f(0.0, (t * 2.8), 0.0)));
var fireCore: f32 = smoothstep(1.12, 0.06, (fDist + ((fireTurb - 0.48) * 0.50)));
var innerCrater: f32 = (((1.0 - smoothstep(0.60, 1.46, length(p.xz))) * smoothstep((-0.72), (-0.25), p.y)) * (1.0 - smoothstep((-0.04), 0.72, p.y)));
var fireTongues: f32 = ((innerCrater * smoothstep(0.34, 0.76, fireTurb)) * 0.72);
var fire: f32 = (((fireCore * 2.15) + fireTongues) * pulse);
return vec3f((max(dust, 0.0) * boundFade), (max(fire, 0.0) * boundFade), (grit * boundFade));
}

fn hgPhase(_arg_cosTheta: f32, _arg_g: f32) -> f32 {
var cosTheta: f32 = _arg_cosTheta;
var g: f32 = _arg_g;

var g2: f32 = (g * g);
return ((1.0 - g2) / ((4.0 * PI) * pow(max(((1.0 + g2) - ((2.0 * g) * cosTheta)), 0.001), 1.5)));
}

fn raySegDist(_arg_ro: vec3f, _arg_rd: vec3f, _arg_a: vec3f, _arg_b: vec3f) -> vec3f {
var ro: vec3f = _arg_ro;
var rd: vec3f = _arg_rd;
var a: vec3f = _arg_a;
var b: vec3f = _arg_b;

var u_: vec3f = rd;
var v: vec3f = (b - a);
var w: vec3f = (ro - a);
var aDot: f32 = dot(u_, u_);
var bDot: f32 = dot(u_, v);
var cDot: f32 = dot(v, v);
var dDot: f32 = dot(u_, w);
var eDot: f32 = dot(v, w);
var denom: f32 = ((aDot * cDot) - (bDot * bDot));
var sc: f32;
var tc: f32;
if ((denom < 1e-6)) {
sc = 0.0;
tc = select((eDot / cDot), (dDot / bDot), (bDot > cDot));
} else {
sc = (((bDot * eDot) - (cDot * dDot)) / denom);
tc = (((aDot * eDot) - (bDot * dDot)) / denom);
}
tc = clamp(tc, 0.0, 1.0);
sc = max((((bDot * tc) - dDot) / aDot), 0.0);
var dp: vec3f = ((ro + (rd * sc)) - (a + (v * tc)));
return vec3f(length(dp), sc, tc);
}

fn evalShrapnel(_arg_ro: vec3f, _arg_rd: vec3f, _arg_maxT: f32, _arg_flashMult: f32) -> vec3f {
var ro: vec3f = _arg_ro;
var rd: vec3f = _arg_rd;
var maxT: f32 = _arg_maxT;
var flashMult: f32 = _arg_flashMult;

if ((flashMult < 0.05)) {
return vec3f(0.0);
}
var glow: vec3f = vec3f(0.0);
for (var i: i32 = 0; (i < 26); i = i + 1) {
var fi: f32 = f32(i);
var h: vec3f = hash31(((fi * 19.31) + 7.13));
var h2: vec3f = hash31(((fi * 41.17) + 2.71));
var az: f32 = (((h.x * 2.0) - 1.0) * PI);
var elev: f32 = mix(0.28, 1.38, h.y);
if ((i < 8)) {
az = (mix((-0.32), 0.32, h.x) + select(PI, 0.0, ((fi - 2.0*floor(fi/2.0)) < 0.5)));
elev = mix(0.30, 1.24, h.y);
} else {
if ((i < 15)) {
elev = mix(0.95, 1.50, h.y);
}
}
var dir: vec3f = normalize(vec3f((cos(elev) * cos(az)), sin(elev), ((cos(elev) * sin(az)) * 0.55)));
var speed: f32 = select(mix(5.2, 9.6, h2.x), mix(2.2, 4.4, h2.x), ((i < 15) && (i >= 8)));
var cycle: f32 = select(1.30, 0.72, ((i < 15) && (i >= 8)));
var tau: f32 = (((u.time * 1.05) + (h2.y * cycle)) - cycle*floor(((u.time * 1.05) + (h2.y * cycle))/cycle));
var origin: vec3f = vec3f(((h2.z - 0.5) * 0.60), (-0.25), ((h.z - 0.5) * 0.42));
var head: vec3f = ((origin + (dir * (speed * tau))) + vec3f(0.0, (((-0.75) * tau) * tau), 0.0));
var streakLen: f32 = (mix(0.24, 0.68, h.z) * (speed * 0.10));
var velNow: vec3f = normalize(((dir * speed) + vec3f(0.0, ((-1.5) * tau), 0.0)));
var tail: vec3f = (head - (velNow * streakLen));
var ds: vec3f = raySegDist(ro, rd, tail, head);
if (((ds.y > 0.1) && (ds.y < maxT))) {
var lifeFade: f32 = (smoothstep(0.0, 0.08, tau) * (1.0 - smoothstep((cycle * 0.65), cycle, tau)));
var taper: f32 = smoothstep(0.0, 0.85, ds.z);
var tipFade: f32 = (1.0 - (smoothstep(0.92, 1.0, ds.z) * 0.25));
var w: f32 = ((mix(0.0011, 0.0028, h2.z) * (0.45 + (0.55 * taper))) * (0.65 + (0.10 * ds.y)));
var core: f32 = exp((-pow((ds.x / w), 2.0)));
var halo: f32 = (exp(((-ds.x) / (w * 3.2))) * 0.09);
var sCol: vec3f = mix(vec3f(1.0, 0.40, 0.06), vec3f(1.0, 0.94, 0.78), vec3f((core * taper)));
glow = (glow + (((((sCol * ((core * 2.6) + halo)) * (0.20 + (0.80 * taper))) * tipFade) * lifeFade) * flashMult));
}
}
return glow;
}

struct LightRig {
    keyDir: vec3f,
    keyCol: vec3f,
    fillCol: vec3f,
    rimDir: vec3f,
    rimCol: vec3f,
    craterPos: vec3f,
    craterCol: vec3f,
    flashMult: f32,
}

fn getLightRig() -> LightRig {
var r: LightRig;
r.craterPos = vec3f((-0.08), (-0.14), 0.06);
var pulse: f32 = ((0.92 + (0.10 * sin((u.time * 7.5)))) + (0.06 * sin((u.time * 17.3))));
if ((u.light_mode == 1)) {
r.keyDir = normalize(vec3f((-0.58), 0.72, 0.38));
r.keyCol = vec3f(1.18);
r.fillCol = vec3f(0.038);
r.rimDir = normalize(vec3f(0.45, 0.55, (-0.70)));
r.rimCol = vec3f(0.58);
r.craterCol = vec3f(0.10);
r.flashMult = 0.02;
} else {
if ((u.light_mode == 2)) {
r.keyDir = normalize(vec3f(0.92, 0.18, 0.34));
r.keyCol = vec3f(1.65, 1.38, 1.05);
r.fillCol = vec3f(0.015, 0.019, 0.026);
r.rimDir = normalize(vec3f((-0.82), 0.28, (-0.48)));
r.rimCol = vec3f(0.28, 0.38, 0.54);
r.craterCol = (vec3f(1.8, 0.80, 0.22) * pulse);
r.flashMult = 0.38;
} else {
if ((u.light_mode == 3)) {
r.keyDir = normalize(vec3f((-0.35), 0.65, 0.65));
r.keyCol = vec3f(0.14, 0.17, 0.22);
r.fillCol = vec3f(0.012, 0.016, 0.024);
r.rimDir = normalize(vec3f((-0.22), 0.42, (-0.88)));
r.rimCol = vec3f(1.85, 1.48, 1.05);
r.craterCol = (vec3f(3.2, 1.25, 0.28) * pulse);
r.flashMult = 0.68;
} else {
r.keyDir = normalize(vec3f((-0.62), 0.70, 0.35));
r.keyCol = vec3f(0.22, 0.27, 0.35);
r.fillCol = vec3f(0.014, 0.018, 0.025);
r.rimDir = normalize(vec3f((-0.48), 0.55, (-0.68)));
r.rimCol = vec3f(0.18, 0.23, 0.32);
r.craterCol = (vec3f(7.2, 2.85, 0.62) * pulse);
r.flashMult = 1.0;
}
}
}
return r;
}

fn evalBackdrop(_arg_rd: vec3f, _arg_rig: LightRig) -> vec3f {
var rd: vec3f = _arg_rd;
var rig: LightRig = _arg_rig;

if ((u.light_mode == 1)) {
var g: f32 = mix(0.012, 0.036, smoothstep((-0.15), 0.65, rd.y));
var cloud: f32 = fbm2(((rd.xy * 3.0) + vec2f((u.time * 0.03), 0.0)));
return vec3f((g + ((cloud - 0.5) * 0.008)));
}
var h: f32 = clamp(((rd.y * 0.5) + 0.5), 0.0, 1.0);
var skyDark: vec3f = vec3f(0.0028, 0.0036, 0.0052);
var skyMid: vec3f = vec3f(0.0065, 0.0088, 0.0125);
var skyMist: vec3f = vec3f(0.026, 0.033, 0.044);
var col: vec3f = mix(skyDark, skyMid, vec3f(smoothstep(0.35, 0.85, h)));
var leftMist: f32 = (smoothstep(0.35, (-0.60), rd.x) * smoothstep(0.02, 0.62, rd.y));
var smokeTex: f32 = fbm2(((rd.xy * 3.2) + vec2f((-0.4), (u.time * 0.02))));
col = mix(col, skyMist, vec3f((leftMist * (0.40 + (0.50 * smokeTex)))));
var horizGlow: f32 = (exp(((-abs((rd.y + 0.09))) * 8.5)) * exp((((-rd.x) * rd.x) * 2.6)));
col = (col + ((vec3f(0.045, 0.018, 0.006) * horizGlow) * rig.flashMult));
if ((u.light_mode == 3)) {
var backSun: f32 = pow(max(dot(rd, rig.rimDir), 0.0), 6.0);
col = (col + ((rig.rimCol * backSun) * 0.35));
}
return col;
}

fn calcSoftShadow(_arg_ro: vec3f, _arg_rd: vec3f, _arg_tMin: f32, _arg_tMax: f32) -> f32 {
var ro: vec3f = _arg_ro;
var rd: vec3f = _arg_rd;
var tMin: f32 = _arg_tMin;
var tMax: f32 = _arg_tMax;

var res: f32 = 1.0;
var t: f32 = tMin;
for (var i: i32 = 0; (i < 20); i = i + 1) {
var h: f32 = mapScene((ro + (rd * t))).x;
res = min(res, ((6.0 * h) / t));
t = (t + clamp(h, 0.04, 0.32));
if (((res < 0.02) || (t > tMax))) {
break;
}
}
return clamp(res, 0.0, 1.0);
}

fn orenNayar(_arg_n: vec3f, _arg_l: vec3f, _arg_v: vec3f, _arg_rough: f32) -> f32 {
var n: vec3f = _arg_n;
var l: vec3f = _arg_l;
var v: vec3f = _arg_v;
var rough: f32 = _arg_rough;

var ndl: f32 = max(dot(n, l), 0.0);
if ((ndl <= 0.0)) {
return 0.0;
}
var ndv: f32 = max(dot(n, v), 0.0);
var r2: f32 = (rough * rough);
var A: f32 = (1.0 - (0.5 * (r2 / (r2 + 0.33))));
var B: f32 = (0.45 * (r2 / (r2 + 0.09)));
var lProj: vec3f = (l - (n * ndl));
var vProj: vec3f = (v - (n * ndv));
var cosPhi: f32 = max(dot(normalize((lProj + 1e-4)), normalize((vProj + 1e-4))), 0.0);
var sinAlpha: f32 = sqrt(max((1.0 - (min(ndl, ndv) * min(ndl, ndv))), 0.0));
var tanBeta: f32 = (sqrt(max((1.0 - (max(ndl, ndv) * max(ndl, ndv))), 0.0)) / max(max(ndl, ndv), 0.05));
return (ndl * (A + (((B * cosPhi) * sinAlpha) * tanBeta)));
}

fn shadeSolid(_arg_p: vec3f, _arg_n: vec3f, _arg_v: vec3f, _arg_matID: f32, _arg_rig: LightRig) -> vec3f {
var p: vec3f = _arg_p;
var n: vec3f = _arg_n;
var v: vec3f = _arg_v;
var matID: f32 = _arg_matID;
var rig: LightRig = _arg_rig;

var nb: vec3f = bumpNormal(p, n, select(9.0, 13.5, (matID > 0.5)), select(0.28, 0.38, (matID > 0.5)));
var nMacro: f32 = fbm3((p * 1.5));
var nFine: f32 = noise3((p * 12.5));
var nCrumb: f32 = noise3((p * 30.0));
var soilDark: vec3f = vec3f(0.028, 0.022, 0.017);
var soilMid: vec3f = vec3f(0.072, 0.056, 0.042);
var soilDust: vec3f = vec3f(0.135, 0.106, 0.078);
var albedo: vec3f = mix(soilDark, soilMid, vec3f(nMacro));
albedo = mix(albedo, soilDust, vec3f((smoothstep(0.54, 0.88, nFine) * 0.42)));
albedo = (albedo * (0.72 + (0.52 * nCrumb)));
if ((matID > 0.5)) {
albedo = (albedo * 0.85);
} else {
var rC: f32 = (length(p.xz) / craterRadiusAt(p.xz));
var scorch: f32 = (1.0 - smoothstep(0.58, 1.15, rC));
albedo = mix(albedo, vec3f(0.14, 0.09, 0.05), vec3f((scorch * 0.50)));
}
if ((u.light_mode == 1)) {
var g: f32 = dot(albedo, vec3f(0.299, 0.587, 0.114));
albedo = vec3f(mix(0.10, 0.36, (g * 4.5)));
}
var ao: f32 = clamp((0.38 + ((0.62 * mapScene((p + (nb * 0.16))).x) / 0.16)), 0.14, 1.0);
ao = (ao * clamp((0.45 + (0.55 * nb.y)), 0.22, 1.0));
var rough: f32 = 0.94;
var diffKey: f32 = orenNayar(nb, rig.keyDir, v, rough);
var shKey: f32 = calcSoftShadow((p + (nb * 0.03)), rig.keyDir, 0.05, 5.5);
var col: vec3f = (((albedo * rig.keyCol) * diffKey) * (0.20 + (0.80 * shKey)));
var diffRim: f32 = orenNayar(nb, rig.rimDir, v, rough);
var dustRim: f32 = ((pow((1.0 - max(dot(nb, v), 0.0)), 3.0) * 0.06) * diffRim);
col = (col + ((albedo * rig.rimCol) * ((diffRim * 0.72) + (dustRim * 2.0))));
var toCrater: vec3f = (rig.craterPos - p);
var dCrater: f32 = length(toCrater);
var lCrater: vec3f = (toCrater / max(dCrater, 0.001));
var atten: f32 = (1.0 / (0.26 + ((0.55 * dCrater) * dCrater)));
var diffCrater: f32 = orenNayar(nb, lCrater, v, rough);
var wrapCrater: f32 = clamp(((dot(nb, lCrater) + 0.22) / 1.22), 0.0, 1.0);
var innerBoost: f32 = 1.0;
if ((matID < 0.5)) {
var rC: f32 = (length(p.xz) / craterRadiusAt(p.xz));
var inWall: f32 = (1.0 - smoothstep(0.84, 1.06, rC));
innerBoost = (1.0 + (2.35 * inWall));
var rimShadow: f32 = mix(1.0, 0.16, (smoothstep(1.04, 1.50, rC) * smoothstep(0.26, (-0.05), p.y)));
atten = (atten * rimShadow);
}
var craterLight: vec3f = ((rig.craterCol * atten) * innerBoost);
col = (col + ((albedo * ((diffCrater * 0.92) + (wrapCrater * 0.25))) * craterLight));
col = (col + ((albedo * rig.fillCol) * (0.40 + (0.60 * ao))));
if ((matID < 0.5)) {
var dist: f32 = length(p.xz);
var fog: f32 = (1.0 - exp(((-max((dist - 2.6), 0.0)) * 0.16)));
var fogCol: vec3f = evalBackdrop(normalize(vec3f(p.x, 0.04, p.z)), rig);
col = mix(col, fogCol, vec3f(clamp(fog, 0.0, 0.95)));
}
return col;
}

fn marchPlume(_arg_ro: vec3f, _arg_rd: vec3f, _arg_tMaxSolid: f32, _arg_jitter: f32, _arg_rig: LightRig, accumLight: ptr<function, vec3f>, transmittance: ptr<function, f32>) {
var ro: vec3f = _arg_ro;
var rd: vec3f = _arg_rd;
var tMaxSolid: f32 = _arg_tMaxSolid;
var jitter: f32 = _arg_jitter;
var rig: LightRig = _arg_rig;

var oc: vec3f = (ro - VOL_CENTER);
var b: f32 = dot(oc, rd);
var c: f32 = (dot(oc, oc) - (VOL_RADIUS * VOL_RADIUS));
var disc: f32 = ((b * b) - c);
if ((disc < 0.0)) {
return;
}
var sq: f32 = sqrt(disc);
var t0: f32 = max(((-b) - sq), 0.05);
var t1: f32 = min(((-b) + sq), tMaxSolid);
if ((t1 <= t0)) {
return;
}
let STEPS: i32 = 60;
var dt: f32 = ((t1 - t0) / f32(STEPS));
var t: f32 = (t0 + (dt * jitter));
var sigmaT: f32 = 3.15;
var dustUpper: vec3f = select(vec3f(0.38, 0.285, 0.205), vec3f(0.46), (u.light_mode == 1));
var dustDark: vec3f = select(vec3f(0.055, 0.038, 0.026), vec3f(0.14), (u.light_mode == 1));
var gritCol: vec3f = select(vec3f(0.024, 0.018, 0.013), vec3f(0.08), (u.light_mode == 1));
var cosKey: f32 = dot(rd, rig.keyDir);
var phaseKey: f32 = mix(hgPhase(cosKey, 0.35), hgPhase(cosKey, (-0.15)), 0.35);
var cosRim: f32 = dot(rd, rig.rimDir);
var phaseRim: f32 = hgPhase(cosRim, select(0.45, 0.68, (u.light_mode == 3)));
for (var i: i32 = 0; (i < STEPS); i = i + 1) {
var p: vec3f = (ro + (rd * t));
var dfg: vec3f = evalPlume(p);
var dens: f32 = dfg.x;
var fire: f32 = dfg.y;
var grit: f32 = dfg.z;
var totalDens: f32 = (dens + (grit * 4.8));
if (((totalDens > 0.002) || (fire > 0.002))) {
if ((totalDens > 0.002)) {
var stepExt: f32 = ((totalDens * sigmaT) * dt);
var stepT: f32 = exp((-stepExt));
var toCrater: vec3f = (rig.craterPos - p);
var dCrater: f32 = length(toCrater);
var lCrater: vec3f = (toCrater / max(dCrater, 0.001));
var odCrater: f32 = ((evalPlume((p + (lCrater * 0.30))).x * 0.58) + (evalPlume((p + (lCrater * 0.82))).x * 0.92));
var trCrater: f32 = exp(((-odCrater) * 2.35));
var msCrater: f32 = (exp(((-odCrater) * 0.55)) * 0.26);
var cosCrater: f32 = dot(rd, lCrater);
var phaseCrater: f32 = (0.40 + ((0.60 * hgPhase(cosCrater, 0.42)) * 3.2));
var craterAtten: f32 = (1.0 / (0.30 + ((0.46 * dCrater) * dCrater)));
var litCrater: vec3f = (((rig.craterCol * craterAtten) * (trCrater + msCrater)) * phaseCrater);
var odKey: f32 = (evalPlume((p + (rig.keyDir * 0.50))).x * 1.15);
var trKey: f32 = exp(((-odKey) * 1.85));
var powder: f32 = (1.0 - (0.70 * exp(((-dens) * 2.6))));
var litKey: vec3f = (((rig.keyCol * ((trKey * 0.88) + 0.12)) * (0.40 + (1.8 * phaseKey))) * powder);
var odRim: f32 = (evalPlume((p + (rig.rimDir * 0.46))).x * 1.05);
var trRim: f32 = exp(((-odRim) * 1.55));
var litRim: vec3f = ((rig.rimCol * trRim) * (0.32 + (2.5 * phaseRim)));
var hNorm: f32 = clamp(((p.y + 0.15) / 4.0), 0.0, 1.0);
var dustAlbedo: vec3f = mix(dustDark, dustUpper, vec3f((0.22 + (0.78 * hNorm))));
var gritWeight: f32 = ((grit * 4.8) / max(totalDens, 1e-4));
var localAlbedo: vec3f = mix(dustAlbedo, gritCol, vec3f(gritWeight));
var scatter: vec3f = (localAlbedo * (((litCrater + litKey) + litRim) + (rig.fillCol * 0.75)));
(*accumLight) = ((*accumLight) + (((*transmittance) * scatter) * (1.0 - stepT)));
(*transmittance) = ((*transmittance) * stepT);
}
if (((fire > 0.002) && (rig.flashMult > 0.01))) {
var fTemp: f32 = clamp(fire, 0.0, 2.0);
var fireCol: vec3f = mix(vec3f(1.0, 0.28, 0.03), mix(vec3f(1.0, 0.70, 0.18), vec3f(1.0, 0.97, 0.88), vec3f(smoothstep(0.60, 1.35, fTemp))), vec3f(smoothstep(0.10, 0.70, fTemp)));
(*accumLight) = ((*accumLight) + ((((((*transmittance) * fireCol) * fire) * 2.85) * rig.flashMult) * dt));
}
if (((*transmittance) < 0.012)) {
(*transmittance) = 0.0;
break;
}
}
t = (t + dt);
}
}

fn acesToneMap(_arg_x: vec3f) -> vec3f {
var x: vec3f = _arg_x;

let a: f32 = 2.51;
let b: f32 = 0.03;
let c: f32 = 2.43;
let d: f32 = 0.59;
let e: f32 = 0.14;
var mapped: vec3f = clamp(((x * ((a * x) + b)) / ((x * ((c * x) + d)) + e)), vec3f(0.0), vec3f(1.0));
return (mapped / (1.0 + (0.035 * mapped)));
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
gFragCoord = vec2f(frag_coord.x, u.res.y - frag_coord.y);
var fragColor: vec4f = vec4f(0.0);
{
var uv: vec2f = ((gFragCoord - (0.5 * u.res)) / u.res.y);
var ro: vec3f;
var ta: vec3f;
var fl: f32;
if ((u.cam_mode == 1)) {
ro = vec3f((-0.32), 0.88, 2.88);
ta = vec3f(0.08, 0.56, 0.02);
fl = 1.52;
} else {
ro = vec3f(0.0, 1.22, 5.25);
ta = vec3f(0.0, 1.86, 0.0);
fl = 1.02;
}
var shakeAmp: f32 = select(0.012, 0.008, (u.cam_mode == 1));
ro = vec3f((ro.x + ((sin((u.time * 23.0)) * shakeAmp) * 0.5)), (ro).y, (ro).z);
ro = vec3f((ro).x, (ro.y + ((cos((u.time * 29.0)) * shakeAmp) * 0.5)), (ro).z);
var cw: vec3f = normalize((ta - ro));
var cu: vec3f = normalize(cross(cw, vec3f(0.0, 1.0, 0.0)));
var cv: vec3f = cross(cu, cw);
var rd: vec3f = normalize((((uv.x * cu) + (uv.y * cv)) + (fl * cw)));
var rig: LightRig = getLightRig();
var t: f32 = 0.05;
var tMax: f32 = 24.0;
var hitMat: f32 = (-1.0);
for (var i: i32 = 0; (i < 96); i = i + 1) {
var p: vec3f = (ro + (rd * t));
var h: vec2f = mapScene(p);
if ((h.x < (0.0020 * (1.0 + (0.15 * t))))) {
hitMat = h.y;
break;
}
t = (t + h.x);
if ((t > tMax)) {
break;
}
}
var bgCol: vec3f = evalBackdrop(rd, rig);
var solidCol: vec3f = bgCol;
var tSolid: f32 = tMax;
if ((hitMat >= 0.0)) {
tSolid = t;
var p: vec3f = (ro + (rd * t));
var n: vec3f = calcNormal(p);
solidCol = shadeSolid(p, n, (-rd), hitMat, rig);
}
var volLight: vec3f = vec3f(0.0);
var volTrans: f32 = 1.0;
var jitter: f32 = ign((gFragCoord + (fract((u.time * 13.7)) * 64.0)));
marchPlume(ro, rd, tSolid, jitter, rig, &volLight, &volTrans);
var col: vec3f = ((solidCol * volTrans) + volLight);
var streaks: vec3f = evalShrapnel(ro, rd, tSolid, rig.flashMult);
col = (col + (streaks * mix(0.28, 1.0, volTrans)));
if ((rig.flashMult > 0.05)) {
var toCore: vec3f = normalize((rig.craterPos - ro));
var coreAlign: f32 = max(dot(rd, toCore), 0.0);
var halo: f32 = ((pow(coreAlign, 12.0) * 0.22) * rig.flashMult);
col = (col + (vec3f(1.0, 0.48, 0.12) * halo));
}
col = acesToneMap((col * 1.12));
col = pow(max(col, vec3f(0.0)), vec3f((1.0 / 2.2)));
var qv: vec2f = (gFragCoord / u.res);
var vig: f32 = (0.84 + (0.16 * pow(((((16.0 * qv.x) * qv.y) * (1.0 - qv.x)) * (1.0 - qv.y)), 0.18)));
col = (col * vig);
col = max(col, vec3f(0.025));
if ((u.light_mode == 1)) {
var lum: f32 = dot(col, vec3f(0.2126, 0.7152, 0.0722));
col = vec3f(lum);
}
fragColor = vec4f(col, 1.0);
}
return fragColor;
}
