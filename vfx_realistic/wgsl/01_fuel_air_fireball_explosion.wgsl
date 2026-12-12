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


fn hash13(_arg_p3: vec3f) -> f32 {
var p3: vec3f = _arg_p3;

var q: vec3u = (vec3u(vec3i(floor(p3))) * vec3u(1597334673u, 3812015801u, 2798796415u));
var n: u32 = (((q.x ^ q.y) ^ q.z) * 1597334673u);
return (f32(n) * (1.0 / 4294967295.0));
}

fn hash12(_arg_p2: vec2f) -> f32 {
var p2: vec2f = _arg_p2;

var q: vec2u = (vec2u(vec2i(floor(p2))) * vec2u(1597334673u, 3812015801u));
var n: u32 = ((q.x ^ q.y) * 1597334673u);
return (f32(n) * (1.0 / 4294967295.0));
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
return mix(mix(nx00, nx10, u_.y), mix(nx01, nx11, u_.y), u_.z);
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

const OCT_ROT: mat3x3f = mat3x3f(0.00, 0.80, 0.60, (-0.80), 0.36, (-0.48), (-0.60), (-0.48), 0.64);

fn fbm3Low(_arg_p: vec3f) -> f32 {
var p: vec3f = _arg_p;

var v: f32 = 0.0;
var a: f32 = 0.55;
for (var i: i32 = 0; (i < 2); i = i + 1) {
v = (v + (a * vnoise3(p)));
p = (((OCT_ROT * p) * 2.06) + vec3f(5.3, 11.1, (-6.7)));
a = (a * 0.45);
}
return v;
}

fn billowFbm5(_arg_p: vec3f) -> f32 {
var p: vec3f = _arg_p;

var v: f32 = 0.0;
var a: f32 = 0.50;
for (var i: i32 = 0; (i < 5); i = i + 1) {
var n: f32 = vnoise3(p);
var b: f32 = (1.0 - abs(((2.0 * n) - 1.0)));
v = (v + (a * (b * b)));
p = (((OCT_ROT * p) * 2.11) + vec3f((-8.4), 6.2, 14.1));
a = (a * 0.49);
}
return v;
}

fn ridgedFbm4(_arg_p: vec3f) -> f32 {
var p: vec3f = _arg_p;

var v: f32 = 0.0;
var a: f32 = 0.52;
var w: f32 = 1.0;
for (var i: i32 = 0; (i < 4); i = i + 1) {
var n: f32 = (1.0 - abs(((2.0 * vnoise3(p)) - 1.0)));
n = ((n * n) * w);
w = clamp((n * 1.6), 0.25, 1.0);
v = (v + (a * n));
p = (((OCT_ROT * p) * 2.14) + vec3f(11.3, (-7.8), 5.9));
a = (a * 0.50);
}
return v;
}

fn fbm2(_arg_p: vec2f) -> f32 {
var p: vec2f = _arg_p;

var v: f32 = 0.0;
var a: f32 = 0.5;
var rot: mat2x2f = mat2x2f(0.8, 0.6, (-0.6), 0.8);
for (var i: i32 = 0; (i < 4); i = i + 1) {
v = (v + (a * vnoise2(p)));
p = (((rot * p) * 2.04) + vec2f(17.3, (-11.9)));
a = (a * 0.5);
}
return v;
}

fn smin(_arg_a: f32, _arg_b: f32, _arg_k: f32) -> f32 {
var a: f32 = _arg_a;
var b: f32 = _arg_b;
var k: f32 = _arg_k;

var h: f32 = clamp((0.5 + ((0.5 * (b - a)) / k)), 0.0, 1.0);
return (mix(b, a, h) - ((k * h) * (1.0 - h)));
}

fn sdEllipsoid(_arg_p: vec3f, _arg_c: vec3f, _arg_r: vec3f) -> f32 {
var p: vec3f = _arg_p;
var c: vec3f = _arg_c;
var r: vec3f = _arg_r;

var q: vec3f = ((p - c) / r);
var k0: f32 = length(q);
var k1: f32 = length((q / r));
return ((k0 * (k0 - 1.0)) / max(k1, 1e-4));
}

fn blackbody(_arg_temp: f32) -> vec3f {
var temp: f32 = _arg_temp;

var t: f32 = clamp(temp, 0.0, 1.65);
var c0: vec3f = vec3f(0.01, 0.002, 0.0005);
var c1: vec3f = vec3f(0.65, 0.065, 0.004);
var c2: vec3f = vec3f(2.10, 0.46, 0.025);
var c3: vec3f = vec3f(3.80, 1.58, 0.20);
var c4: vec3f = vec3f(5.60, 3.70, 1.25);
var c5: vec3f = vec3f(8.50, 7.60, 6.10);
var col: vec3f = mix(c0, c1, vec3f(smoothstep(0.06, 0.24, t)));
col = mix(col, c2, vec3f(smoothstep(0.24, 0.48, t)));
col = mix(col, c3, vec3f(smoothstep(0.48, 0.76, t)));
col = mix(col, c4, vec3f(smoothstep(0.76, 1.06, t)));
col = mix(col, c5, vec3f(smoothstep(1.06, 1.48, t)));
return (col * smoothstep(0.05, 0.16, t));
}

fn mushroomMacroSDF(_arg_p: vec3f, _arg_t: f32, _arg_scale: f32) -> f32 {
var p: vec3f = _arg_p;
var t: f32 = _arg_t;
var scale: f32 = _arg_scale;

var q: vec3f = (p / scale);
q = vec3f((q).x, (q.y - (0.03 * sin((t * 1.15)))), (q).z);
var dBase: f32 = sdEllipsoid(q, vec3f(0.00, 0.18, 0.04), vec3f(0.60, 0.38, 0.54));
var dBaseL: f32 = sdEllipsoid(q, vec3f((-0.34), 0.44, 0.05), vec3f(0.32, 0.34, 0.32));
var dBaseR: f32 = sdEllipsoid(q, vec3f(0.28, 0.36, 0.06), vec3f(0.30, 0.30, 0.30));
dBase = smin(dBase, smin(dBaseL, dBaseR, 0.20), 0.22);
var sy: f32 = clamp(q.y, 0.38, 1.56);
var stemCenter: vec2f = vec2f(((0.04 * sin(((sy * 2.6) - 0.5))) - 0.03), (0.02 * cos((sy * 2.0))));
var stemRad: f32 = (mix(0.34, 0.52, smoothstep(0.55, 1.52, sy)) + (0.14 * exp((-pow(((sy - 1.02) * 4.2), 2.0)))));
var dStem: f32 = (length(vec3f((q.x - stemCenter.x), ((q.y - sy) * 1.35), (q.z - stemCenter.y))) - stemRad);
var dCapMain: f32 = sdEllipsoid(q, vec3f(0.04, 2.16, (-0.02)), vec3f(0.98, 0.68, 0.88));
var dCapLeft: f32 = sdEllipsoid(q, vec3f((-0.80), 1.98, 0.14), vec3f(0.70, 0.58, 0.66));
var dCapMidR: f32 = sdEllipsoid(q, vec3f(0.42, 1.96, 0.24), vec3f(0.60, 0.52, 0.56));
var dCapFarR: f32 = sdEllipsoid(q, vec3f(0.98, 1.82, (-0.06)), vec3f(0.58, 0.54, 0.56));
var dCapCrown: f32 = sdEllipsoid(q, vec3f(0.14, 2.60, (-0.08)), vec3f(0.62, 0.44, 0.56));
var dCapLowL: f32 = sdEllipsoid(q, vec3f((-0.56), 1.56, 0.04), vec3f(0.46, 0.32, 0.44));
var dCap: f32 = smin(dCapMain, dCapLeft, 0.28);
dCap = smin(dCap, dCapMidR, 0.24);
dCap = smin(dCap, dCapFarR, 0.26);
dCap = smin(dCap, dCapCrown, 0.24);
dCap = smin(dCap, dCapLowL, 0.22);
var d: f32 = smin(dBase, dStem, 0.24);
d = smin(d, dCap, 0.28);
d = max(d, ((-q.y) - 0.01));
return (d * scale);
}

fn advectPos(_arg_p: vec3f, _arg_t: f32) -> vec3f {
var p: vec3f = _arg_p;
var t: f32 = _arg_t;

var capMask: f32 = smoothstep(1.10, 1.80, p.y);
var upSpeed: f32 = mix(0.75, 0.34, capMask);
var rXZ: f32 = (length(p.xz) + 1e-4);
var radDir: vec2f = (p.xz / rXZ);
var toro: vec2f = vec2f((rXZ - 0.74), (p.y - 2.00));
var rollAngle: f32 = (((t * 0.45) * capMask) * exp(((-dot(toro, toro)) * 0.95)));
var cs: f32 = cos(rollAngle);
var sn: f32 = sin(rollAngle);
var toroRot: vec2f = vec2f(((toro.x * cs) - (toro.y * sn)), ((toro.x * sn) + (toro.y * cs)));
var toroDelta: vec2f = (toroRot - toro);
var adv: vec3f = p;
adv = vec3f(((adv.xz + ((radDir * toroDelta.x) * 0.55))).x, (adv).y, ((adv.xz + ((radDir * toroDelta.x) * 0.55))).y);
adv = vec3f((adv).x, (adv.y + ((toroDelta.y * 0.55) - (t * upSpeed))), (adv).z);
return adv;
}

fn sampleVolume(_arg_p: vec3f, _arg_t: f32, _arg_scale: f32, _arg_fastShadow: bool) -> vec3f {
var p: vec3f = _arg_p;
var t: f32 = _arg_t;
var scale: f32 = _arg_scale;
var fastShadow: bool = _arg_fastShadow;

var macroD: f32 = mushroomMacroSDF(p, t, scale);
if ((macroD > 0.36)) {
return vec3f(0.0);
}
var ap: vec3f = advectPos(p, t);
if (fastShadow) {
var nLow: f32 = fbm3Low((ap * 1.75));
var d: f32 = (macroD + ((0.48 - nLow) * 0.42));
var dens: f32 = (smoothstep(0.06, (-0.14), d) * 2.2);
return vec3f(dens, 0.0, 0.0);
}
var wp: vec3f = (ap * 1.55);
var warp1: vec3f = vec3f((fbm3Low((wp + vec3f(0.0, 0.0, 0.0))) - 0.5), (fbm3Low((wp + vec3f(5.2, 1.3, 2.8))) - 0.5), (fbm3Low((wp + vec3f((-3.1), 6.7, (-4.2)))) - 0.5));
var cp: vec3f = (ap + (warp1 * 0.46));
var cpFine: vec3f = ((cp * 3.1) + (vec3f((vnoise3((cp * 4.8)) - 0.5), (vnoise3(((cp * 4.8) + 7.1)) - 0.5), (vnoise3(((cp * 4.8) - 4.3)) - 0.5)) * 0.55));
var billow: f32 = billowFbm5((cp * 2.05));
var ridges: f32 = ridgedFbm4((cpFine - vec3f(0.0, (t * 0.65), 0.0)));
var disp: f32 = (((0.44 - billow) * 0.48) + ((0.45 - ridges) * 0.16));
var d: f32 = (macroD + disp);
var dens: f32 = smoothstep(0.045, (-0.055), d);
if ((dens < 0.002)) {
return vec3f(0.0);
}
dens = (dens * (1.6 + (2.4 * smoothstep((-0.01), (-0.22), d))));
dens = (dens * mix(0.65, 1.35, billow));
var q: vec3f = (p / scale);
var temp: f32 = 0.0;
var filament: f32 = smoothstep(0.24, 0.76, ((ridges * 0.72) + ((1.0 - billow) * 0.42)));
var hotVeins: f32 = smoothstep(0.45, 0.88, ridges);
var rGround: f32 = length(vec3f((q.x * 1.25), ((q.y - 0.14) * 1.65), ((q.z - 0.06) * 1.30)));
var groundCore: f32 = (exp((((-rGround) * rGround) * 5.8)) * 1.75);
var rFlame: f32 = length(vec3f((q.x * 1.45), ((q.y - 0.38) * 1.05), (q.z * 1.40)));
var baseFlames: f32 = ((exp((((-rFlame) * rFlame) * 2.6)) * (0.35 + (1.15 * filament))) * smoothstep(0.95, 0.36, q.y));
temp = max(groundCore, baseFlames);
var pLeftFire: vec3f = (q - vec3f((-0.72), 2.02, 0.18));
var dLeftFire: f32 = length((pLeftFire / vec3f(0.64, 0.52, 0.54)));
var leftHotspot: f32 = exp((-dot(((q - vec3f((-0.56), 2.20, 0.24)) * vec3f(2.5, 2.9, 2.4)), ((q - vec3f((-0.56), 2.20, 0.24)) * vec3f(2.5, 2.9, 2.4)))));
var leftFire: f32 = ((smoothstep(1.12, 0.10, dLeftFire) * ((0.20 + (1.05 * filament)) + (0.35 * hotVeins))) + (leftHotspot * (0.55 + (0.45 * filament))));
temp = max(temp, leftFire);
var pRightFire: vec3f = (q - vec3f(0.36, 1.98, 0.28));
var dRightFire: f32 = length((pRightFire / vec3f(0.52, 0.45, 0.48)));
var rightFire: f32 = (smoothstep(1.06, 0.12, dRightFire) * ((0.18 + (0.96 * filament)) + (0.28 * hotVeins)));
temp = max(temp, rightFire);
var pBridge: vec3f = (q - vec3f((-0.14), 1.84, 0.24));
var dBridge: f32 = length((pBridge / vec3f(0.48, 0.30, 0.38)));
var bridgeFire: f32 = ((smoothstep(1.00, 0.15, dBridge) * smoothstep(0.32, 0.80, ridges)) * 0.88);
temp = max(temp, bridgeFire);
var pEdgeEmber: vec3f = (q - vec3f(0.84, 1.78, 0.14));
var edgeEmber: f32 = ((exp(((-dot(pEdgeEmber, pEdgeEmber)) * 7.5)) * smoothstep(0.38, 0.82, ridges)) * 0.78);
temp = max(temp, edgeEmber);
var sootCrevice: f32 = (smoothstep(0.54, 0.78, billow) * smoothstep(0.52, 0.18, ridges));
var stemCool: f32 = (smoothstep(0.52, 0.85, q.y) * smoothstep(1.56, 1.18, q.y));
var crownCool: f32 = smoothstep(2.26, 2.66, q.y);
var rightCool: f32 = (smoothstep(0.64, 1.08, q.x) * smoothstep(1.38, 1.78, q.y));
var coolFactor: f32 = clamp(((((stemCool * 0.94) + (crownCool * 0.92)) + (rightCool * 0.88)) + (sootCrevice * 0.72)), 0.0, 0.97);
coolFactor = (coolFactor * smoothstep(0.34, 0.56, q.y));
temp = (temp * (1.0 - coolFactor));
temp = (temp * (1.0 + (0.10 * u.open)));
return vec3f(dens, temp, billow);
}

fn intersectBox(_arg_ro: vec3f, _arg_rd: vec3f, _arg_bMin: vec3f, _arg_bMax: vec3f) -> vec2f {
var ro: vec3f = _arg_ro;
var rd: vec3f = _arg_rd;
var bMin: vec3f = _arg_bMin;
var bMax: vec3f = _arg_bMax;

var invD: vec3f = (1.0 / rd);
var t0: vec3f = ((bMin - ro) * invD);
var t1: vec3f = ((bMax - ro) * invD);
var tmin: vec3f = min(t0, t1);
var tmax: vec3f = max(t0, t1);
var tNear: f32 = max(max(tmin.x, tmin.y), tmin.z);
var tFar: f32 = min(min(tmax.x, tmax.y), tmax.z);
return vec2f(max(tNear, 0.0), tFar);
}

struct RoomHit {
    t: f32,
    pos: vec3f,
    n: vec3f,
    id: i32,
}

fn intersectRoom(_arg_ro: vec3f, _arg_rd: vec3f) -> RoomHit {
var ro: vec3f = _arg_ro;
var rd: vec3f = _arg_rd;

var h: RoomHit;
h.t = 1e6;
h.n = vec3f(0.0, 1.0, 0.0);
h.id = 0;
if ((rd.y < (-1e-4))) {
var t: f32 = ((0.0 - ro.y) / rd.y);
if (((t > 0.0) && (t < h.t))) {
h.t = t;
h.n = vec3f(0.0, 1.0, 0.0);
h.id = 0;
}
}
if ((rd.y > 1e-4)) {
var t: f32 = ((4.10 - ro.y) / rd.y);
if (((t > 0.0) && (t < h.t))) {
h.t = t;
h.n = vec3f(0.0, (-1.0), 0.0);
h.id = 3;
}
}
if ((rd.z < (-1e-4))) {
var t: f32 = (((-5.6) - ro.z) / rd.z);
if (((t > 0.0) && (t < h.t))) {
h.t = t;
h.n = vec3f(0.0, 0.0, 1.0);
h.id = 1;
}
}
if ((rd.x < (-1e-4))) {
var t: f32 = (((-4.4) - ro.x) / rd.x);
if (((t > 0.0) && (t < h.t))) {
h.t = t;
h.n = vec3f(1.0, 0.0, 0.0);
h.id = 2;
}
}
if ((rd.x > 1e-4)) {
var t: f32 = ((4.4 - ro.x) / rd.x);
if (((t > 0.0) && (t < h.t))) {
h.t = t;
h.n = vec3f((-1.0), 0.0, 0.0);
h.id = 2;
}
}
h.pos = (ro + (rd * h.t));
return h;
}

fn shadeWarehouse(_arg_h: RoomHit, _arg_ro: vec3f, _arg_rd: vec3f, _arg_t: f32) -> vec3f {
var h: RoomHit = _arg_h;
var ro: vec3f = _arg_ro;
var rd: vec3f = _arg_rd;
var t: f32 = _arg_t;

var p: vec3f = h.pos;
var n: vec3f = h.n;
var v: vec3f = (-rd);
var isClay: bool = (u.light_mode == 1);
var firePos0: vec3f = vec3f(0.00, 0.24, 0.06);
var firePos1: vec3f = vec3f((-0.70), 2.02, 0.20);
var firePos2: vec3f = vec3f(0.36, 1.98, 0.26);
var fireFlicker: f32 = (0.96 + ((0.04 * sin((t * 9.3))) * cos((t * 5.7))));
var albedo: vec3f = vec3f(0.075, 0.078, 0.084);
var rough: f32 = 0.72;
if ((h.id == 0)) {
var cLow: f32 = fbm2((p.xz * 0.55));
var cMid: f32 = fbm2(((p.xz * 2.6) + vec2f(3.1, (-1.7))));
var cFine: f32 = vnoise2((p.xz * 16.0));
var seamX: f32 = smoothstep(0.018, 0.003, abs((p.x - 0.06)));
var seamZ: f32 = smoothstep(0.018, 0.004, (abs((fract(((p.z + 1.1) * 0.35)) - 0.5)) / 0.35));
var seam: f32 = clamp((seamX + (seamZ * 0.72)), 0.0, 1.0);
var eps: f32 = 0.022;
var h0: f32 = fbm2((p.xz * 4.2));
var hx: f32 = fbm2(((p.xz + vec2f(eps, 0.0)) * 4.2));
var hz: f32 = fbm2(((p.xz + vec2f(0.0, eps)) * 4.2));
n = normalize(vec3f((((h0 - hx) * 2.4) + ((seamX * sign((p.x - 0.06))) * 0.14)), 1.0, ((h0 - hz) * 2.4)));
albedo = mix(vec3f(0.045, 0.047, 0.052), vec3f(0.095, 0.098, 0.104), vec3f(((cLow * 0.6) + (cMid * 0.4))));
albedo = (albedo * mix(0.86, 1.10, cFine));
albedo = (albedo * (1.0 - (0.72 * seam)));
var rBase: f32 = length(p.xz);
var scorch: f32 = exp((-pow((max((rBase - 0.42), 0.0) * 1.15), 2.0)));
albedo = (albedo * mix(1.0, 0.32, (scorch * select(0.80, 0.20, isClay))));
rough = clamp((((0.22 + (0.42 * cMid)) + (0.10 * cFine)) + (0.22 * seam)), 0.16, 0.85);
} else {
if (((h.id == 1) || (h.id == 2))) {
var wuv: vec2f = select(vec2f(p.z, p.y), p.xy, (h.id == 1));
var grime: f32 = fbm2(((wuv * 0.65) + vec2f(2.3, 1.1)));
var grain: f32 = fbm2((wuv * 3.4));
var pilaster: f32 = smoothstep(0.14, 0.06, (abs((fract(((wuv.x + 1.2) * 0.38)) - 0.5)) / 0.38));
var hSeam1: f32 = smoothstep(0.025, 0.006, abs((wuv.y - 1.30)));
var hSeam2: f32 = smoothstep(0.025, 0.006, abs((wuv.y - 2.55)));
var hSeam3: f32 = smoothstep(0.030, 0.008, abs((wuv.y - 3.55)));
var hSeam: f32 = clamp(((hSeam1 + hSeam2) + hSeam3), 0.0, 1.0);
var heightShade: f32 = (smoothstep(0.0, 0.30, wuv.y) * mix(0.32, 1.0, smoothstep(4.1, 2.5, wuv.y)));
albedo = mix(vec3f(0.042, 0.045, 0.050), vec3f(0.095, 0.100, 0.108), vec3f(((grime * 0.7) + (grain * 0.3))));
albedo = (albedo * mix(1.0, 0.74, (pilaster * 0.70)));
albedo = (albedo * (1.0 - (0.48 * hSeam)));
albedo = (albedo * mix(0.45, 1.0, heightShade));
rough = 0.86;
} else {
var trussX: f32 = smoothstep(0.055, 0.015, abs((fract((p.x * 0.58)) - 0.5)));
var trussZ: f32 = smoothstep(0.055, 0.015, abs((fract((p.z * 0.48)) - 0.5)));
albedo = (vec3f(0.018, 0.020, 0.025) * (1.0 - (0.38 * max(trussX, trussZ))));
rough = 0.92;
}
}
if (isClay) {
var g: f32 = dot(albedo, vec3f(0.299, 0.587, 0.114));
albedo = vec3f(mix(0.055, 0.14, clamp((g * 9.0), 0.0, 1.0)));
}
var col: vec3f = vec3f(0.0);
if (isClay) {
var keyDir: vec3f = normalize(vec3f((-0.72), 0.65, 0.42));
var ndl: f32 = max(dot(n, keyDir), 0.0);
var floorShadow: f32 = 1.0;
if ((h.id == 0)) {
var shCenter: vec2f = vec2f(0.85, (-0.45));
var dSh: f32 = length(((p.xz - shCenter) / vec2f(1.45, 1.15)));
floorShadow = mix(0.32, 1.0, smoothstep(0.35, 1.25, dSh));
}
col = (col + (albedo * (0.28 + ((0.95 * ndl) * floorShadow))));
} else {
var ceilL1: vec3f = vec3f((-1.85), 4.02, (-1.25));
var ceilL2: vec3f = vec3f(2.35, 4.02, (-1.55));
var d1: vec3f = (ceilL1 - p);
var dist1: f32 = length(d1);
var ndl1: f32 = max(dot(n, (d1 / dist1)), 0.0);
var att1: f32 = (1.0 / (1.0 + ((0.18 * dist1) * dist1)));
var d2: vec3f = (ceilL2 - p);
var dist2: f32 = length(d2);
var ndl2: f32 = max(dot(n, (d2 / dist2)), 0.0);
var att2: f32 = (1.0 / (1.0 + ((0.18 * dist2) * dist2)));
var stageGain: f32 = select(select(0.40, 0.55, (u.light_mode == 2)), 1.0, (u.light_mode == 0));
var coolLight: vec3f = ((vec3f(0.68, 0.76, 0.90) * 1.15) * stageGain);
col = (col + ((albedo * coolLight) * ((ndl1 * att1) + (ndl2 * att2))));
col = (col + ((albedo * vec3f(0.11, 0.12, 0.145)) * stageGain));
if ((u.light_mode == 2)) {
var rakeDir: vec3f = normalize(vec3f((-0.92), 0.24, 0.30));
var ndlR: f32 = max(dot(n, rakeDir), 0.0);
var hR: vec3f = normalize((rakeDir + v));
var specR: f32 = (pow(max(dot(n, hR), 0.0), mix(12.0, 56.0, (1.0 - rough))) * 0.30);
col = (col + ((((albedo * ndlR) + vec3f(specR)) * vec3f(1.15, 0.90, 0.68)) * 0.95));
} else {
if ((u.light_mode == 3)) {
var backDir: vec3f = normalize(vec3f(0.12, 0.48, (-0.86)));
var ndlB: f32 = max(dot(n, backDir), 0.0);
var hB: vec3f = normalize((backDir + v));
var specB: f32 = (pow(max(dot(n, hB), 0.0), mix(14.0, 68.0, (1.0 - rough))) * 0.45);
col = (col + ((((albedo * ndlB) + vec3f(specB)) * vec3f(0.72, 0.84, 1.08)) * 1.10));
}
}
var wallDamp: f32 = select(0.36, 1.0, (h.id == 0));
var lf0: vec3f = (firePos0 - p);
var df0: f32 = length(lf0);
var ldir0: vec3f = (lf0 / max(df0, 1e-4));
var ndl0: f32 = max(dot(n, ldir0), 0.0);
var att0: f32 = (1.0 / (0.20 + ((0.62 * df0) * df0)));
var hf0: vec3f = normalize((ldir0 + v));
var specPow0: f32 = mix(14.0, 110.0, pow((1.0 - rough), 2.0));
var spec0: f32 = (pow(max(dot(n, hf0), 0.0), specPow0) * (0.35 + (0.75 * (1.0 - rough))));
var fresnel: f32 = pow((1.0 - max(dot(n, v), 0.0)), 4.0);
var fCol0: vec3f = ((vec3f(3.8, 2.25, 0.85) * fireFlicker) * wallDamp);
col = (col + (((((albedo * ndl0) * 1.15) + vec3f((spec0 * (0.28 + (0.85 * fresnel))))) * fCol0) * att0));
var lf1: vec3f = (firePos1 - p);
var df1: f32 = length(lf1);
var ldir1: vec3f = (lf1 / max(df1, 1e-4));
var att1f: f32 = (1.0 / (1.0 + ((0.48 * df1) * df1)));
var ndl1f: f32 = max(dot(n, ldir1), 0.0);
var hf1: vec3f = normalize((ldir1 + v));
var spec1f: f32 = (pow(max(dot(n, hf1), 0.0), 22.0) * (0.14 + (0.55 * fresnel)));
col = (col + ((((((albedo * ndl1f) + vec3f(spec1f)) * vec3f(2.1, 0.88, 0.16)) * att1f) * fireFlicker) * wallDamp));
var lf2: vec3f = (firePos2 - p);
var df2: f32 = length(lf2);
var ldir2: vec3f = (lf2 / max(df2, 1e-4));
var att2f: f32 = (1.0 / (1.1 + ((0.52 * df2) * df2)));
var ndl2f: f32 = max(dot(n, ldir2), 0.0);
col = (col + (((((albedo * ndl2f) * vec3f(1.6, 0.65, 0.12)) * att2f) * fireFlicker) * wallDamp));
if ((h.id == 3)) {
var lp1: vec2f = abs((p.xz - vec2f((-1.85), (-1.25))));
var lp2: vec2f = abs((p.xz - vec2f(2.35, (-1.55))));
var panel1: f32 = (smoothstep(0.32, 0.22, lp1.x) * smoothstep(0.18, 0.11, lp1.y));
var panel2: f32 = (smoothstep(0.32, 0.22, lp2.x) * smoothstep(0.18, 0.11, lp2.y));
col = (col + ((vec3f(1.45, 1.55, 1.70) * max(panel1, panel2)) * stageGain));
}
}
if ((h.id == 0)) {
var r: f32 = length(p.xz);
var baseAO: f32 = mix(0.35, 1.0, smoothstep(0.45, 1.55, r));
baseAO = mix(1.0, baseAO, smoothstep(0.32, 0.68, r));
col = (col * baseAO);
}
var haze: f32 = (1.0 - exp(((-h.t) * 0.04)));
var hazeCol: vec3f = select(vec3f(0.010, 0.011, 0.014), vec3f(0.055), isClay);
col = mix(col, hazeCol, vec3f((haze * 0.35)));
return col;
}

fn acesFilmicSoft(_arg_x: vec3f) -> vec3f {
var x: vec3f = _arg_x;

var a: f32 = 2.51;
var b: f32 = 0.03;
var c: f32 = 2.43;
var d: f32 = 0.59;
var e: f32 = 0.14;
var y: vec3f = ((x * ((a * x) + b)) / ((x * ((c * x) + d)) + e));
return (y * (0.984 / (1.0 + (0.012 * max(max(x.x, x.y), x.z)))));
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
gFragCoord = vec2f(frag_coord.x, u.res.y - frag_coord.y);
var fragColor: vec4f = vec4f(0.0);
{
var uv: vec2f = ((gFragCoord - (0.5 * u.res)) / u.res.y);
var t: f32 = u.time;
var scale: f32 = (1.0 + (0.08 * clamp(u.open, 0.0, 1.0)));
var isClay: bool = (u.light_mode == 1);
var ro: vec3f;
var ta: vec3f;
var fl: f32;
if ((u.cam_mode == 1)) {
ro = vec3f(((-0.22) + (0.05 * sin((t * 0.6)))), 2.02, 2.95);
ta = vec3f((-0.18), 2.04, 0.15);
fl = 1.65;
} else {
ro = vec3f(0.0, 1.15, 6.20);
ta = vec3f(0.0, 1.45, 0.0);
fl = 1.48;
}
var ww: vec3f = normalize((ta - ro));
var uu: vec3f = normalize(cross(ww, vec3f(0.0, 1.0, 0.0)));
var vv: vec3f = cross(uu, ww);
var rd: vec3f = normalize((((uu * uv.x) + (vv * uv.y)) + (ww * fl)));
var hit: RoomHit = intersectRoom(ro, rd);
var bgCol: vec3f = shadeWarehouse(hit, ro, rd, t);
var bMin: vec3f = (vec3f((-1.75), 0.0, (-1.35)) * scale);
var bMax: vec3f = (vec3f(1.75, 3.15, 1.35) * scale);
var boxT: vec2f = intersectBox(ro, rd, bMin, bMax);
var accum: vec3f = vec3f(0.0);
var T: f32 = 1.0;
if (((boxT.y > boxT.x) && (boxT.x < hit.t))) {
var tStart: f32 = boxT.x;
var tEnd: f32 = min(boxT.y, hit.t);
var span: f32 = (tEnd - tStart);
let STEPS: i32 = 64;
var dt: f32 = (span / f32(STEPS));
var ign: f32 = fract((52.9829189 * fract(dot(gFragCoord, vec2f(0.06711056, 0.00583715)))));
var rayT: f32 = (tStart + (ign * dt));
var keyDir: vec3f;
var keyCol: vec3f;
var ambBot: vec3f;
var ambTop: vec3f;
if ((u.light_mode == 1)) {
keyDir = normalize(vec3f((-0.72), 0.65, 0.42));
keyCol = vec3f(2.45);
ambBot = vec3f(0.032);
ambTop = vec3f(0.088);
} else {
if ((u.light_mode == 2)) {
keyDir = normalize(vec3f((-0.95), 0.20, 0.24));
keyCol = vec3f(1.85, 1.40, 0.98);
ambBot = vec3f(0.025, 0.022, 0.024);
ambTop = vec3f(0.055, 0.062, 0.078);
} else {
if ((u.light_mode == 3)) {
keyDir = normalize(vec3f(0.14, 0.38, (-0.91)));
keyCol = vec3f(2.40, 2.25, 2.55);
ambBot = vec3f(0.024, 0.022, 0.026);
ambTop = vec3f(0.052, 0.062, 0.082);
} else {
keyDir = normalize(vec3f((-0.22), 0.93, 0.28));
keyCol = vec3f(0.75, 0.82, 0.96);
ambBot = vec3f(0.026, 0.022, 0.022);
ambTop = vec3f(0.060, 0.068, 0.082);
}
}
}
var cosTheta: f32 = dot(rd, keyDir);
var gPhase: f32 = select(select(0.22, 0.38, (u.light_mode == 2)), 0.62, (u.light_mode == 3));
var hg: f32 = ((1.0 - (gPhase * gPhase)) / ((4.0 * 3.14159) * pow(((1.0 + (gPhase * gPhase)) - ((2.0 * gPhase) * cosTheta)), 1.5)));
var phase: f32 = mix(0.70, (1.0 + (hg * 3.6)), select(0.68, 0.12, (u.light_mode == 1)));
var fCore0: vec3f = (vec3f(0.00, 0.20, 0.05) * scale);
var fCore1: vec3f = (vec3f((-0.70), 2.02, 0.18) * scale);
var fCore2: vec3f = (vec3f(0.36, 1.98, 0.26) * scale);
for (var i: i32 = 0; (i < STEPS); i = i + 1) {
if ((T < 0.015)) {
break;
}
var p: vec3f = (ro + (rd * rayT));
rayT = (rayT + dt);
var vol: vec3f = sampleVolume(p, t, scale, false);
var dens: f32 = vol.x;
if ((dens < 0.004)) {
continue;
}
var temp: f32 = vol.y;
var billow: f32 = vol.z;
var shDens: f32 = 0.0;
shDens = (shDens + (sampleVolume((p + (keyDir * 0.09)), t, scale, true).x * 0.14));
shDens = (shDens + (sampleVolume((p + (keyDir * 0.28)), t, scale, true).x * 0.26));
shDens = (shDens + (sampleVolume((p + (keyDir * 0.65)), t, scale, true).x * 0.42));
if (isClay) {
shDens = (shDens + (sampleVolume((p + (keyDir * 1.15)), t, scale, true).x * 0.50));
}
var shadowT: f32 = exp(((-shDens) * select(2.6, 3.2, isClay)));
var creviceAO: f32 = mix(0.35, 1.12, billow);
var hFrac: f32 = clamp((p.y / (3.0 * scale)), 0.0, 1.0);
var ambient: vec3f = ((mix(ambBot, ambTop, vec3f(hFrac)) * creviceAO) * (0.35 + (0.65 * shadowT)));
var sootAlbedo: vec3f = select(vec3f(0.038, 0.037, 0.042), vec3f(0.46), isClay);
var powder: f32 = (1.0 - (0.72 * exp(((-dens) * 1.6))));
var scatter: vec3f = (sootAlbedo * (((((keyCol * shadowT) * phase) * creviceAO) * (0.50 + (0.50 * powder))) + ambient));
var emit: vec3f = vec3f(0.0);
if ((!isClay)) {
emit = (blackbody(temp) * (2.6 + (1.4 * smoothstep(0.65, 1.35, temp))));
var d0: f32 = dot((p - fCore0), (p - fCore0));
var d1: f32 = dot((p - fCore1), (p - fCore1));
var d2: f32 = dot((p - fCore2), (p - fCore2));
var internalFire: f32 = (((1.25 / (0.14 + (d0 * 3.4))) + (0.95 / (0.18 + (d1 * 3.8)))) + (0.70 / (0.20 + (d2 * 4.0))));
var intAtten: f32 = (exp(((-dens) * 0.32)) * creviceAO);
scatter = (scatter + ((((vec3f(1.15, 0.36, 0.04) * sootAlbedo) * internalFire) * intAtten) * 2.4));
} else {
var rimDir: vec3f = normalize(vec3f(0.72, 0.48, (-0.50)));
var rSh: f32 = exp(((-sampleVolume((p + (rimDir * 0.25)), t, scale, true).x) * 1.8));
scatter = (scatter + (((sootAlbedo * vec3f(0.38)) * rSh) * creviceAO));
}
var sigma: f32 = (dens * select(6.4, 6.2, isClay));
var stepT: f32 = exp(((-sigma) * dt));
var stepLight: vec3f = ((((scatter * sigma) + (emit * (1.25 + (1.15 * dens)))) * (1.0 - stepT)) / max(sigma, 1e-4));
accum = (accum + (T * stepLight));
T = (T * stepT);
}
}
var col: vec3f = (accum + (T * bgCol));
if ((!isClay)) {
var corePos: vec3f = (vec3f(0.0, 0.20, 0.06) * scale);
var toCore: vec3f = (corePos - ro);
var proj: f32 = dot(toCore, rd);
if (((proj > 0.0) && (proj < (hit.t + 0.5)))) {
var perpDist: f32 = length((toCore - (rd * proj)));
var halo: f32 = ((exp((((-perpDist) * perpDist) * 4.5)) * 0.38) + (exp((((-perpDist) * perpDist) * 18.0)) * 0.65));
col = (col + ((vec3f(1.75, 0.95, 0.35) * halo) * (0.30 + (0.70 * T))));
}
var capCore: vec3f = (vec3f((-0.66), 2.06, 0.20) * scale);
var toCap: vec3f = (capCore - ro);
var projC: f32 = dot(toCap, rd);
if ((projC > 0.0)) {
var perpC: f32 = length((toCap - (rd * projC)));
var capHalo: f32 = (exp((((-perpC) * perpC) * 3.2)) * 0.14);
col = (col + ((vec3f(1.30, 0.46, 0.08) * capHalo) * (0.20 + (0.80 * T))));
}
if ((u.cam_mode == 0)) {
var baseCenter: vec2f = vec2f(0.0, (-0.28));
var blastZone: f32 = smoothstep(0.34, 0.08, length(((uv - baseCenter) * vec2f(1.0, 1.35))));
if ((blastZone > 0.01)) {
var dUV: vec2f = ((uv * 58.0) + vec2f(0.0, ((-t) * 1.4)));
var dCell: vec2f = floor(dUV);
var dF: vec2f = (fract(dUV) - 0.5);
var dRnd: f32 = hash12(dCell);
if ((dRnd > 0.87)) {
var jit: vec2f = (vec2f(hash12((dCell + 19.3)), hash12((dCell + 41.7))) - 0.5);
var qd: vec2f = (dF - (jit * 0.65));
var ang: f32 = (hash12((dCell + 7.2)) * 6.283);
var cs: f32 = cos(ang);
var sn: f32 = sin(ang);
qd = (mat2x2f(cs, (-sn), sn, cs) * qd);
var speck: f32 = smoothstep(0.11, 0.04, length((qd * vec2f(1.0, 1.65))));
col = mix(col, vec3f(0.012, 0.011, 0.012), vec3f(((speck * blastZone) * 0.85)));
}
var eUV: vec2f = ((uv * 74.0) + vec2f((sin(((uv.y * 12.0) + (t * 2.0))) * 0.35), ((-t) * 3.2)));
var eCell: vec2f = floor(eUV);
var eF: vec2f = (fract(eUV) - 0.5);
var eRnd: f32 = hash12((eCell + 101.5));
if ((eRnd > 0.93)) {
var jit: vec2f = (vec2f(hash12((eCell + 31.1)), hash12((eCell + 67.4))) - 0.5);
var dE: f32 = length((eF - (jit * 0.65)));
var emberZone: f32 = smoothstep(0.24, 0.04, length(((uv - vec2f(0.0, (-0.30))) * vec2f(1.1, 1.5))));
var ember: f32 = (smoothstep(0.075, 0.012, dE) * emberZone);
col = (col + ((vec3f(3.2, 1.35, 0.22) * ember) * (0.45 + (0.55 * T))));
}
}
}
}
var exposure: f32 = select(1.02, 1.05, isClay);
col = (col * exposure);
col = acesFilmicSoft(max(col, vec3f(0.0)));
col = max(col, vec3f(0.0010));
var vig: f32 = (1.0 - (0.18 * dot(uv, uv)));
col = (col * clamp(vig, 0.78, 1.0));
col = pow(clamp(col, vec3f(0.0), vec3f(0.992)), vec3f((1.0 / 2.2)));
if (isClay) {
var luma: f32 = dot(col, vec3f(0.2126, 0.7152, 0.0722));
col = vec3f(luma);
}
fragColor = vec4f(col, 1.0);
}
return fragColor;
}
