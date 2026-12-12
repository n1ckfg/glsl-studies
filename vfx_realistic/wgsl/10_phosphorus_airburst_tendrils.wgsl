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

const NUM_TRAILS: i32 = 12;

const NUM_SHRAP: i32 = 16;

const BURST_ORIGIN: vec3f = vec3f(0.0, 0.14, 0.0);

const GRAVITY: vec3f = vec3f(0.0, (-0.74), 0.0);

struct Trail {
    p0: vec3f,
    p1: vec3f,
    p2: vec3f,
    a: vec3f,
    b: vec3f,
    bCenter: vec3f,
    bRad: f32,
    thick: f32,
    phase: f32,
    heat: f32,
}

var<private> gTrails: array<Trail, NUM_TRAILS>;

var<private> gAge: f32;

var<private> gTime: f32;

fn hash11(_arg_p: f32) -> f32 {
var p: f32 = _arg_p;

p = fract((p * 0.1031));
p = (p * (p + 33.33));
p = (p * (p + p));
return fract(p);
}

fn hash13(_arg_p3: vec3f) -> f32 {
var p3: vec3f = _arg_p3;

p3 = fract((p3 * 0.1031));
p3 = (p3 + dot(p3, (p3.zyx + 31.32)));
return fract(((p3.x + p3.y) * p3.z));
}

fn hash33(_arg_p3: vec3f) -> vec3f {
var p3: vec3f = _arg_p3;

p3 = fract((p3 * vec3f(0.1031, 0.1030, 0.0973)));
p3 = (p3 + dot(p3, (p3.yxz + 33.33)));
return fract(((p3.xxy + p3.yxx) * p3.zyx));
}

fn ign(_arg_fragCoord: vec2f) -> f32 {
var fragCoord: vec2f = _arg_fragCoord;

var magic: vec3f = vec3f(0.06711056, 0.00583715, 52.9829189);
return fract((magic.z * fract(dot(fragCoord, magic.xy))));
}

fn noise3D(_arg_p: vec3f) -> f32 {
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

fn noise2D(_arg_p: vec2f) -> f32 {
var p: vec2f = _arg_p;

var i: vec2f = floor(p);
var f: vec2f = fract(p);
var u_: vec2f = ((f * f) * (3.0 - (2.0 * f)));
var a: f32 = hash13(vec3f(i, 0.0));
var b: f32 = hash13(vec3f((i + vec2f(1.0, 0.0)), 0.0));
var c: f32 = hash13(vec3f((i + vec2f(0.0, 1.0)), 0.0));
var d: f32 = hash13(vec3f((i + vec2f(1.0, 1.0)), 0.0));
return mix(mix(a, b, u_.x), mix(c, d, u_.x), u_.y);
}

const OCT_ROT: mat3x3f = mat3x3f(0.00, 0.80, 0.60, (-0.80), 0.36, (-0.48), (-0.60), (-0.48), 0.64);

fn billowFbm3(_arg_p: vec3f) -> f32 {
var p: vec3f = _arg_p;

var v: f32 = 0.0;
var a: f32 = 0.54;
for (var i: i32 = 0; (i < 3); i = i + 1) {
var n: f32 = noise3D(p);
var puff: f32 = (1.0 - abs(((n * 2.0) - 1.0)));
puff = (puff * puff);
v = (v + (a * mix(n, puff, 0.68)));
p = (((OCT_ROT * p) * 2.12) + vec3f(13.7, (-9.2), 5.4));
a = (a * 0.48);
}
return v;
}

fn billowFbm5(_arg_p: vec3f) -> f32 {
var p: vec3f = _arg_p;

var v: f32 = 0.0;
var a: f32 = 0.50;
for (var i: i32 = 0; (i < 5); i = i + 1) {
var n: f32 = noise3D(p);
var puff: f32 = (1.0 - abs(((n * 2.0) - 1.0)));
puff = (puff * puff);
v = (v + (a * mix(n, puff, 0.72)));
p = (((OCT_ROT * p) * 2.14) + vec3f(11.3, (-7.1), 19.4));
a = (a * 0.50);
}
return v;
}

fn curlWarp(_arg_p: vec3f) -> vec3f {
var p: vec3f = _arg_p;

var q1: vec3f = (p + vec3f(0.0, ((-gTime) * 0.16), 0.0));
var w1: vec3f = vec3f((noise3D((q1 + vec3f(0.0, 0.0, 0.0))) - 0.5), (noise3D((q1 + vec3f(19.3, 7.1, 11.7))) - 0.5), (noise3D((q1 + vec3f(5.9, 23.4, 15.2))) - 0.5));
var q2: vec3f = (((OCT_ROT * q1) * 2.25) + vec3f(4.2, (-3.7), 8.1));
var w2: vec3f = vec3f((noise3D((q2 + vec3f(0.0, 0.0, 0.0))) - 0.5), (noise3D((q2 + vec3f(13.1, 17.5, 3.9))) - 0.5), (noise3D((q2 + vec3f(29.2, 2.7, 21.8))) - 0.5));
return ((w1 * 1.45) + (w2 * 0.72));
}

fn evalRawBallistic(_arg_v0: vec3f, _arg_s: f32, _arg_phase: f32) -> vec3f {
var v0: vec3f = _arg_v0;
var s: f32 = _arg_s;
var phase: f32 = _arg_phase;

var drag: f32 = ((1.0 - exp(((-0.46) * s))) / 0.46);
var p: vec3f = ((BURST_ORIGIN + (v0 * drag)) + (((0.5 * GRAVITY) * s) * s));
var dir: vec3f = normalize((v0 + vec3f(0.001)));
var ref_: vec3f = select(vec3f(0.0, 1.0, 0.0), vec3f(1.0, 0.0, 0.0), (abs(dir.y) > 0.9));
var uAx: vec3f = normalize(cross(dir, ref_));
var vAx: vec3f = cross(dir, uAx);
var wAmp: f32 = ((0.068 * s) * smoothstep(0.0, 0.35, s));
p = (p + (((uAx * sin(((s * 5.1) + phase))) * wAmp) + ((vAx * cos(((s * 4.3) + (phase * 1.6)))) * wAmp)));
return p;
}

fn initTrails() {
gTime = u.time;
var tCycle: f32 = (u.time - 4.2*floor(u.time/4.2));
gAge = ((0.72 + (tCycle * 0.38)) + (0.15 * u.open));
var vels: array<vec3f, NUM_TRAILS>;
vels[0] = vec3f(1.28, 1.44, (-0.18));
vels[1] = vec3f((-1.04), 1.36, 0.14);
vels[2] = vec3f((-1.34), 0.74, 0.26);
vels[3] = vec3f((-0.42), 0.54, 0.96);
vels[4] = vec3f(0.86, 0.94, 0.52);
vels[5] = vec3f(1.48, 0.52, (-0.06));
vels[6] = vec3f(0.16, 1.28, 0.24);
vels[7] = vec3f(0.44, 0.14, 0.60);
vels[8] = vec3f((-1.12), 0.02, (-0.24));
vels[9] = vec3f(1.08, (-0.04), 0.34);
vels[10] = vec3f((-0.20), 1.72, (-0.34));
vels[11] = vec3f(1.06, 1.14, (-0.58));
var thicks: array<f32, NUM_TRAILS>;
thicks[0] = 0.068;
thicks[1] = 0.078;
thicks[2] = 0.084;
thicks[3] = 0.080;
thicks[4] = 0.082;
thicks[5] = 0.068;
thicks[6] = 0.076;
thicks[7] = 0.066;
thicks[8] = 0.086;
thicks[9] = 0.064;
thicks[10] = 0.024;
thicks[11] = 0.026;
var speeds: array<f32, NUM_TRAILS>;
speeds[0] = 1.08;
speeds[1] = 0.98;
speeds[2] = 1.02;
speeds[3] = 1.06;
speeds[4] = 0.90;
speeds[5] = 1.04;
speeds[6] = 0.92;
speeds[7] = 1.12;
speeds[8] = 0.96;
speeds[9] = 1.00;
speeds[10] = 1.16;
speeds[11] = 1.08;
var heats: array<f32, NUM_TRAILS>;
heats[0] = 1.15;
heats[1] = 1.10;
heats[2] = 1.22;
heats[3] = 1.28;
heats[4] = 1.32;
heats[5] = 1.12;
heats[6] = 1.15;
heats[7] = 1.18;
heats[8] = 0.55;
heats[9] = 1.08;
heats[10] = 0.85;
heats[11] = 0.78;
for (var i: i32 = 0; (i < NUM_TRAILS); i = i + 1) {
var sTip: f32 = (gAge * speeds[i]);
var ph: f32 = ((f32(i) * 2.17) + 0.5);
var p0: vec3f = BURST_ORIGIN;
var p1: vec3f = evalRawBallistic(vels[i], (0.5 * sTip), ph);
var p2: vec3f = evalRawBallistic(vels[i], sTip, ph);
var a: vec3f = (((4.0 * p1) - (3.0 * p0)) - p2);
var b: vec3f = (((2.0 * p0) - (4.0 * p1)) + (2.0 * p2));
var bc: vec3f = (((p0 + p1) + p2) * 0.333333);
var r0: f32 = length((p0 - bc));
var r1: f32 = length((p1 - bc));
var r2: f32 = length((p2 - bc));
var br: f32 = ((max(r0, max(r1, r2)) + (thicks[i] * 4.2)) + 0.24);
gTrails[i].p0 = p0;
gTrails[i].p1 = p1;
gTrails[i].p2 = p2;
gTrails[i].a = a;
gTrails[i].b = b;
gTrails[i].bCenter = bc;
gTrails[i].bRad = br;
gTrails[i].thick = thicks[i];
gTrails[i].phase = ph;
gTrails[i].heat = heats[i];
}
}

fn closestOnTrail(_arg_tr: Trail, _arg_pos: vec3f) -> vec2f {
var tr: Trail = _arg_tr;
var pos: vec3f = _arg_pos;

var e1: vec3f = (tr.p1 - tr.p0);
var t1: f32 = clamp((dot((pos - tr.p0), e1) / max(dot(e1, e1), 1e-5)), 0.0, 1.0);
var d1v: vec3f = (pos - (tr.p0 + (e1 * t1)));
var d1sq: f32 = dot(d1v, d1v);
var e2: vec3f = (tr.p2 - tr.p1);
var t2: f32 = clamp((dot((pos - tr.p1), e2) / max(dot(e2, e2), 1e-5)), 0.0, 1.0);
var d2v: vec3f = (pos - (tr.p1 + (e2 * t2)));
var d2sq: f32 = dot(d2v, d2v);
var u_: f32 = select((0.5 + (0.5 * t2)), (0.5 * t1), (d1sq < d2sq));
var cu: vec3f = (tr.p0 + (u_ * (tr.a + (u_ * tr.b))));
var dcu: vec3f = (tr.a + ((2.0 * u_) * tr.b));
var diff: vec3f = (cu - pos);
var num: f32 = dot(diff, dcu);
var den: f32 = (dot(dcu, dcu) + dot(diff, (2.0 * tr.b)));
if ((den > 1e-4)) {
u_ = clamp((u_ - (num / den)), 0.0, 1.0);
}
var finalP: vec3f = (tr.p0 + (u_ * (tr.a + (u_ * tr.b))));
return vec2f(length((pos - finalP)), u_);
}

fn insideSmokeEnvelope(_arg_pos: vec3f) -> bool {
var pos: vec3f = _arg_pos;

if ((length((pos - BURST_ORIGIN)) > 3.15)) {
return false;
}
if ((length((pos - (BURST_ORIGIN + vec3f(0.0, (-0.05), 0.04)))) < 0.72)) {
return true;
}
var lp: vec3f = (pos - vec3f((-0.04), (-0.78), (-0.08)));
lp = vec3f((lp.x * 1.45), (lp).y, (lp).z);
lp = vec3f((lp).x, (lp).y, (lp.z * 1.35));
if ((length(lp) < 0.85)) {
return true;
}
for (var i: i32 = 0; (i < NUM_TRAILS); i = i + 1) {
var toC: vec3f = (pos - gTrails[i].bCenter);
var br: f32 = gTrails[i].bRad;
if ((dot(toC, toC) > (br * br))) {
continue;
}
var du: vec2f = closestOnTrail(gTrails[i], pos);
var maxRad: f32 = ((gTrails[i].thick * 3.4) + 0.16);
if ((du.x < maxRad)) {
return true;
}
}
return false;
}

fn sampleSmokeField(_arg_pos: vec3f, _arg_highDetail: bool) -> vec2f {
var pos: vec3f = _arg_pos;
var highDetail: bool = _arg_highDetail;

if ((length((pos - BURST_ORIGIN)) > 3.15)) {
return vec2f(0.0);
}
var warp: vec3f = curlWarp((pos * 1.95));
var maxField: f32 = 0.0;
var heatFactor: f32 = 0.0;
var bestAgeWeight: f32 = 0.5;
for (var i: i32 = 0; (i < NUM_TRAILS); i = i + 1) {
var toCenter: vec3f = (pos - gTrails[i].bCenter);
var br: f32 = gTrails[i].bRad;
if ((dot(toCenter, toCenter) > (br * br))) {
continue;
}
var duRaw: vec2f = closestOnTrail(gTrails[i], pos);
if ((duRaw.x > ((gTrails[i].thick * 3.6) + 0.18))) {
continue;
}
var smokeAge: f32 = (1.0 - duRaw.y);
var curlAmp: f32 = (gTrails[i].thick * (0.45 + (2.35 * pow(smokeAge, 0.82))));
var q: vec3f = (pos + (warp * curlAmp));
var du: vec2f = closestOnTrail(gTrails[i], q);
var d: f32 = du.x;
var u_: f32 = du.y;
var ageU: f32 = (1.0 - u_);
var puffBeads: f32 = ((1.0 + (0.38 * sin(((u_ * 24.0) + gTrails[i].phase)))) + (0.22 * cos(((u_ * 41.0) - (gTrails[i].phase * 1.7)))));
var radiusProfile: f32 = (mix(0.32, 1.85, smoothstep(0.0, 0.78, ageU)) * puffBeads);
radiusProfile = (radiusProfile * ((smoothstep(1.02, 0.93, u_) * 0.80) + 0.20));
var rad: f32 = (gTrails[i].thick * radiusProfile);
var tube: f32 = (1.0 - smoothstep((rad * 0.15), (rad * 1.32), d));
if ((tube > 0.001)) {
var densityScale: f32 = mix(1.30, 0.78, (ageU * ageU));
var contrib: f32 = (tube * densityScale);
if ((contrib > maxField)) {
maxField = contrib;
bestAgeWeight = ageU;
}
var tipProx: f32 = ((smoothstep(0.76, 0.995, u_) * tube) * gTrails[i].heat);
heatFactor = max(heatFactor, tipProx);
}
}
var qCore: vec3f = (pos + (warp * 0.24));
var dCore: f32 = length((qCore - (BURST_ORIGIN + vec3f(0.0, (-0.04), 0.04))));
var coreCloud: f32 = ((1.0 - smoothstep(0.10, 0.62, dCore)) * 0.98);
var lowerPos: vec3f = (qCore - vec3f((-0.04), (-0.78), (-0.08)));
lowerPos = vec3f((lowerPos.x * 1.55), (lowerPos).y, (lowerPos).z);
lowerPos = vec3f((lowerPos).x, (lowerPos).y, (lowerPos.z * 1.45));
var dLower: f32 = length(lowerPos);
var lowerPlume: f32 = ((1.0 - smoothstep(0.10, 0.78, dLower)) * 0.64);
var baseField: f32 = max(maxField, max(coreCloud, lowerPlume));
if ((baseField <= 0.002)) {
return vec2f(0.0, heatFactor);
}
var noiseCoord: vec3f = (((pos * 4.65) + (warp * 0.85)) - vec3f(0.0, (gTime * 0.24), 0.0));
var n: f32 = select(billowFbm3(noiseCoord), billowFbm5(noiseCoord), highDetail);
var erode: f32 = mix(0.28, 0.48, bestAgeWeight);
var dens: f32 = smoothstep(erode, (erode + 0.28), (baseField + ((n - 0.47) * 0.98)));
dens = (dens * (0.45 + (1.15 * n)));
dens = mix(dens, (dens * 1.30), (heatFactor * 0.45));
return vec2f(dens, heatFactor);
}

fn sampleSmokeShadow(_arg_pos: vec3f) -> f32 {
var pos: vec3f = _arg_pos;

return sampleSmokeField(pos, false).x;
}

fn rotEuler(_arg_a: vec3f) -> mat3x3f {
var a: vec3f = _arg_a;

var s: vec3f = sin(a);
var c: vec3f = cos(a);
var rx: mat3x3f = mat3x3f(1.0, 0.0, 0.0, 0.0, c.x, (-s.x), 0.0, s.x, c.x);
var ry: mat3x3f = mat3x3f(c.y, 0.0, s.y, 0.0, 1.0, 0.0, (-s.y), 0.0, c.y);
var rz: mat3x3f = mat3x3f(c.z, (-s.z), 0.0, s.z, c.z, 0.0, 0.0, 0.0, 1.0);
return ((rz * ry) * rx);
}

fn intersectBox(_arg_ro: vec3f, _arg_rd: vec3f, _arg_boxSize: vec3f, outN: ptr<function, vec3f>) -> f32 {
var ro: vec3f = _arg_ro;
var rd: vec3f = _arg_rd;
var boxSize: vec3f = _arg_boxSize;

var m: vec3f = (1.0 / (rd + (sign(rd) * 1e-6)));
var n: vec3f = (m * ro);
var k: vec3f = (abs(m) * boxSize);
var t1: vec3f = ((-n) - k);
var t2: vec3f = ((-n) + k);
var tN: f32 = max(max(t1.x, t1.y), t1.z);
var tF: f32 = min(min(t2.x, t2.y), t2.z);
if (((tN > tF) || (tF < 0.0))) {
return (-1.0);
}
(*outN) = (((-sign(rd)) * step(t1.yzx, t1.xyz)) * step(t1.zxy, t1.xyz));
return select(tF, tN, (tN > 0.0));
}

fn traceShrapnel(_arg_ro: vec3f, _arg_rd: vec3f, _arg_keyDir: vec3f, bestT: ptr<function, f32>, bestCol: ptr<function, vec3f>) -> bool {
var ro: vec3f = _arg_ro;
var rd: vec3f = _arg_rd;
var keyDir: vec3f = _arg_keyDir;

(*bestT) = 1e5;
(*bestCol) = vec3f(0.0);
var hitAny: bool = false;
for (var i: i32 = 0; (i < NUM_SHRAP); i = i + 1) {
var fi: f32 = f32(i);
var rnd1: vec3f = ((hash33(vec3f((fi * 3.17), (fi * 7.41), 1.23)) * 2.0) - 1.0);
var rnd2: vec3f = hash33(vec3f((fi * 5.83), 2.71, (fi * 9.13)));
var dir: vec3f = normalize((rnd1 + vec3f(0.001)));
var dist: f32 = (mix(0.65, 2.25, rnd2.x) * (0.72 + (0.30 * gAge)));
var pos: vec3f = ((BURST_ORIGIN + (dir * dist)) + (((0.25 * GRAVITY) * gAge) * gAge));
if ((i == 0)) {
pos = vec3f((-0.92), (-1.05), 1.85);
}
if ((i == 1)) {
pos = vec3f(1.25, (-0.78), 1.55);
}
var scale: f32 = select(mix(0.018, 0.042, rnd2.y), 0.065, (i < 2));
var halfExt: vec3f = (scale * vec3f(1.15, 0.65, (0.28 + (0.25 * rnd2.z))));
var oc: vec3f = (ro - pos);
var b: f32 = dot(oc, rd);
var rBound: f32 = (length(halfExt) * 1.15);
var c: f32 = (dot(oc, oc) - (rBound * rBound));
if ((((b * b) - c) < 0.0)) {
continue;
}
var ang: vec3f = ((rnd2 * TAU) + (gTime * ((rnd1 * 3.2) + vec3f(0.8))));
var rot: mat3x3f = rotEuler(ang);
var invRot: mat3x3f = transpose(rot);
var lro: vec3f = (invRot * (ro - pos));
var lrd: vec3f = (invRot * rd);
var localN: vec3f;
var tHit: f32 = intersectBox(lro, lrd, halfExt, &localN);
if (((tHit > 0.08) && (tHit < (*bestT)))) {
(*bestT) = tHit;
hitAny = true;
var worldN: vec3f = normalize((rot * localN));
var hitP: vec3f = (ro + (rd * tHit));
var toBurst: vec3f = normalize((BURST_ORIGIN - hitP));
var burstDiff: f32 = max(dot(worldN, toBurst), 0.0);
var keyDiff: f32 = max(dot(worldN, keyDir), 0.0);
var fres: f32 = pow((1.0 - max(dot(worldN, (-rd)), 0.0)), 3.0);
if ((u.light_mode == 1)) {
var g: f32 = ((0.015 + (0.08 * keyDiff)) + (0.04 * fres));
(*bestCol) = vec3f(g);
} else {
var baseSteel: vec3f = vec3f(0.004, 0.0045, 0.006);
var rimWarm: vec3f = ((vec3f(0.28, 0.11, 0.025) * pow(burstDiff, 2.0)) * (0.35 + (0.65 * fres)));
var skyRim: vec3f = (vec3f(0.018, 0.032, 0.055) * ((keyDiff * 0.5) + (fres * 0.6)));
(*bestCol) = ((baseSteel + rimWarm) + skyRim);
}
}
}
return hitAny;
}

fn hgPhase(_arg_cosTheta: f32, _arg_g: f32) -> f32 {
var cosTheta: f32 = _arg_cosTheta;
var g: f32 = _arg_g;

var g2: f32 = (g * g);
var denom: f32 = ((1.0 + g2) - ((2.0 * g) * cosTheta));
return ((1.0 - g2) / ((4.0 * PI) * pow(max(denom, 1e-3), 1.5)));
}

fn evalNightSky(_arg_rd: vec3f, _arg_uv: vec2f) -> vec3f {
var rd: vec3f = _arg_rd;
var uv: vec2f = _arg_uv;

if ((u.light_mode == 1)) {
var grad: f32 = ((0.011 + (0.008 * smoothstep((-0.85), 0.85, rd.y))) - (0.003 * dot(uv, uv)));
return vec3f(clamp(grad, 0.008, 0.022));
}
var rightBias: f32 = smoothstep((-0.65), 0.90, ((rd.x * 0.85) - (rd.y * 0.32)));
var skyDark: vec3f = vec3f(0.0006, 0.0012, 0.0028);
var skySteel: vec3f = vec3f(0.0042, 0.0130, 0.0335);
var skyBase: vec3f = mix(skyDark, skySteel, vec3f(rightBias));
if ((u.light_mode == 2)) {
skyBase = (skyBase * 0.80);
} else {
if ((u.light_mode == 3)) {
skyBase = mix(skyBase, vec3f(0.003, 0.007, 0.016), vec3f(0.35));
}
}
var skyUV: vec2f = (rd.xy / (abs(rd.z) + 0.45));
var p: vec2f = ((skyUV * 2.3) + vec2f((gTime * 0.012), ((-gTime) * 0.006)));
var c1: f32 = 0.0;
var amp: f32 = 0.52;
for (var i: i32 = 0; (i < 4); i = i + 1) {
c1 = (c1 + (amp * noise2D(p)));
p = (((mat2x2f(0.8, (-0.6), 0.6, 0.8) * p) * 2.08) + vec2f(7.3, 11.1));
amp = (amp * 0.5);
}
var cloudMask: f32 = smoothstep(0.38, 0.78, c1);
var cloudDark: vec3f = vec3f(0.0005, 0.0009, 0.0022);
var cloudLit: vec3f = vec3f(0.0085, 0.0220, 0.0520);
var cloudCol: vec3f = mix(cloudDark, cloudLit, vec3f(((rightBias * 0.85) + 0.15)));
var toBurst: vec3f = normalize((BURST_ORIGIN - vec3f(0.0, 0.0, 3.6)));
var burstGlow: f32 = exp(((-length((rd.xy - toBurst.xy))) * 2.8));
cloudCol = (cloudCol + ((vec3f(0.014, 0.024, 0.044) * burstGlow) * (0.4 + (0.6 * cloudMask))));
var col: vec3f = mix(skyBase, cloudCol, vec3f((cloudMask * 0.70)));
if ((u.light_mode == 3)) {
var backRim: f32 = exp(((-length(rd.xy)) * 3.2));
col = (col + (vec3f(0.022, 0.036, 0.060) * backRim));
}
return col;
}

fn raySegmentDistSq(_arg_ro: vec3f, _arg_rd: vec3f, _arg_a: vec3f, _arg_b: vec3f, tRay: ptr<function, f32>) -> vec2f {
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
tc = clamp((eDot / max(cDot, 1e-6)), 0.0, 1.0);
} else {
sc = max((((bDot * eDot) - (cDot * dDot)) / denom), 0.0);
tc = clamp((((aDot * eDot) - (bDot * dDot)) / denom), 0.0, 1.0);
sc = max(dot(((a + (v * tc)) - ro), rd), 0.0);
}
(*tRay) = sc;
var diff: vec3f = ((ro + (rd * sc)) - (a + (v * tc)));
return vec2f(dot(diff, diff), tc);
}

fn evalTipsAndSparks(_arg_ro: vec3f, _arg_rd: vec3f, _arg_maxT: f32, _arg_smokeTransAtCenter: f32) -> vec3f {
var ro: vec3f = _arg_ro;
var rd: vec3f = _arg_rd;
var maxT: f32 = _arg_maxT;
var smokeTransAtCenter: f32 = _arg_smokeTransAtCenter;

if ((u.light_mode == 1)) {
return vec3f(0.0);
}
var accum: vec3f = vec3f(0.0);
var lightScale: f32 = select(select(1.0, 0.78, (u.light_mode == 3)), 0.88, (u.light_mode == 2));
var camRight: vec3f = normalize(cross(rd, vec3f(0.0, 1.0, 0.0)));
var camUp: vec3f = cross(camRight, rd);
for (var i: i32 = 0; (i < NUM_TRAILS); i = i + 1) {
var tip: vec3f = gTrails[i].p2;
var toTip: vec3f = (tip - ro);
var tProj: f32 = dot(toTip, rd);
if (((tProj <= 0.1) || (tProj > maxT))) {
continue;
}
var offset: vec3f = ((ro + (rd * tProj)) - tip);
var d2: f32 = dot(offset, offset);
var d: f32 = sqrt(d2);
var heat: f32 = (gTrails[i].heat * lightScale);
var vis: f32 = mix(0.55, 1.0, smokeTransAtCenter);
if ((d < 0.55)) {
var headSize: f32 = select(0.028, 0.016, (i >= 10));
var core: f32 = exp(((-d2) / ((headSize * headSize) * 0.55)));
var innerGlow: f32 = exp(((-d) / (headSize * 2.1)));
var tightHalo: f32 = (exp(((-d) * 10.5)) * 0.18);
var p2d: vec2f = vec2f(dot(offset, camRight), dot(offset, camUp));
var ang: f32 = atan2(p2d.y, p2d.x);
var spikes: f32 = ((pow(abs(cos(((ang * 3.0) + (f32(i) * 0.4)))), 24.0) * exp(((-d) * 26.0))) * 0.45);
var streak: f32 = ((exp(((-abs(p2d.y)) * 95.0)) * exp(((-abs(p2d.x)) * 22.0))) * 0.25);
var tipCol: vec3f = ((((vec3f(3.40, 2.95, 2.10) * core) + ((vec3f(2.10, 0.78, 0.12) * innerGlow) * 0.85)) + (vec3f(1.10, 0.36, 0.05) * tightHalo)) + (vec3f(1.85, 1.05, 0.42) * (spikes + streak)));
accum = (accum + ((tipCol * heat) * vis));
}
var numSparks: i32 = select(7, 5, (i >= 10));
for (var s: i32 = 0; (s < 7); s = s + 1) {
if ((s >= numSparks)) {
break;
}
var sf: f32 = f32(s);
var seed: f32 = ((f32(i) * 19.3) + (sf * 6.7));
var drift: f32 = fract((hash11(seed) + (gTime * (0.48 + (0.32 * hash11((seed + 1.1)))))));
var uSpark: f32 = clamp((0.992 - (drift * 0.26)), 0.68, 0.995);
var spBase: vec3f = (gTrails[i].p0 + (uSpark * (gTrails[i].a + (uSpark * gTrails[i].b))));
var spVel: vec3f = normalize(((gTrails[i].a + ((2.0 * uSpark) * gTrails[i].b)) + vec3f(1e-4)));
var jitter: vec3f = ((hash33(vec3f(seed, f32(i), 3.1)) - 0.5) * 2.0);
var spHead: vec3f = ((spBase + (jitter * (0.025 + (0.11 * drift)))) + vec3f(0.0, (((-0.12) * drift) * drift), 0.0));
var spTail: vec3f = (spHead - (normalize((spVel - vec3f(0.0, (0.35 * drift), 0.0))) * (0.035 + (0.03 * (1.0 - drift)))));
var toSp: vec3f = (spHead - ro);
var tQuick: f32 = dot(toSp, rd);
if (((tQuick <= 0.1) || (tQuick > maxT))) {
continue;
}
var qOff: vec3f = ((ro + (rd * tQuick)) - spHead);
if ((dot(qOff, qOff) > 0.015)) {
continue;
}
var tRay: f32;
var seg: vec2f = raySegmentDistSq(ro, rd, spHead, spTail, &tRay);
var sd2: f32 = seg.x;
var taper: f32 = (1.0 - (seg.y * 0.7));
var sparkLife: f32 = ((1.0 - drift) * smoothstep(0.0, 0.06, drift));
var sparkCore: f32 = exp(((-sd2) / ((0.000038 * taper) * taper)));
var sparkHalo: f32 = (exp(((-sd2) / 0.00035)) * 0.22);
var sparkCol: vec3f = mix(vec3f(1.9, 0.48, 0.05), vec3f(2.8, 2.0, 0.95), vec3f((sparkLife * (1.0 - seg.y))));
accum = (accum + (((((sparkCol * (sparkCore + sparkHalo)) * sparkLife) * heat) * vis) * 0.95));
}
}
return accum;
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

fn intersectSphere(_arg_ro: vec3f, _arg_rd: vec3f, _arg_center: vec3f, _arg_rad: f32) -> vec2f {
var ro: vec3f = _arg_ro;
var rd: vec3f = _arg_rd;
var center: vec3f = _arg_center;
var rad: f32 = _arg_rad;

var oc: vec3f = (ro - center);
var b: f32 = dot(oc, rd);
var c: f32 = (dot(oc, oc) - (rad * rad));
var h: f32 = ((b * b) - c);
if ((h < 0.0)) {
return vec2f((-1.0));
}
h = sqrt(h);
return vec2f(((-b) - h), ((-b) + h));
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
gFragCoord = vec2f(frag_coord.x, u.res.y - frag_coord.y);
var fragColor: vec4f = vec4f(0.0);
{
initTrails();
var uv: vec2f = ((gFragCoord - (0.5 * u.res.xy)) / min(u.res.x, u.res.y));
var ro: vec3f;
var ta: vec3f;
var focal: f32;
if ((u.cam_mode == 1)) {
var sway: f32 = (sin((gTime * 0.35)) * 0.05);
ro = vec3f((0.46 + sway), 0.44, 2.12);
ta = vec3f(0.50, 0.52, 0.18);
focal = 2.42;
} else {
var sway: f32 = (sin((gTime * 0.28)) * 0.07);
ro = vec3f(sway, 0.08, 3.65);
ta = vec3f(0.02, 0.08, 0.0);
focal = 1.82;
}
var cw: vec3f = normalize((ta - ro));
var cu: vec3f = normalize(cross(cw, vec3f(0.0, 1.0, 0.0)));
var cv: vec3f = cross(cu, cw);
var rd: vec3f = normalize((((uv.x * cu) + (uv.y * cv)) + (focal * cw)));
var keyDir: vec3f;
var keyCol: vec3f;
var ambTop: vec3f;
var ambBot: vec3f;
if ((u.light_mode == 1)) {
keyDir = normalize(vec3f(0.68, 0.72, 0.35));
keyCol = vec3f(1.55);
ambTop = vec3f(0.085);
ambBot = vec3f(0.016);
} else {
if ((u.light_mode == 2)) {
keyDir = normalize(vec3f((-0.92), 0.28, 0.24));
keyCol = vec3f(1.15, 1.24, 1.42);
ambTop = vec3f(0.032, 0.056, 0.105);
ambBot = vec3f(0.008, 0.015, 0.032);
} else {
if ((u.light_mode == 3)) {
keyDir = normalize(vec3f(0.12, 0.22, (-0.96)));
keyCol = vec3f(1.45, 1.65, 2.00);
ambTop = vec3f(0.035, 0.062, 0.118);
ambBot = vec3f(0.010, 0.018, 0.038);
} else {
keyDir = normalize(vec3f(0.56, 0.70, 0.44));
keyCol = vec3f(0.76, 0.86, 1.04);
ambTop = vec3f(0.065, 0.115, 0.215);
ambBot = vec3f(0.014, 0.028, 0.058);
}
}
}
var bgCol: vec3f = evalNightSky(rd, uv);
var tShrap: f32;
var shrapCol: vec3f;
var hitShrap: bool = traceShrapnel(ro, rd, keyDir, &tShrap, &shrapCol);
var cosKey: f32 = dot(rd, keyDir);
var phaseKey: f32 = mix(hgPhase(cosKey, 0.32), hgPhase(cosKey, 0.74), select(0.22, 0.85, (u.light_mode == 3)));
var hit: vec2f = intersectSphere(ro, rd, BURST_ORIGIN, 3.10);
var accumLight: vec3f = vec3f(0.0);
var transmittance: f32 = 1.0;
var midTrans: f32 = 1.0;
if ((hit.y > 0.0)) {
var tNear: f32 = max(hit.x, 0.05);
var tFar: f32 = min(hit.y, select(hit.y, tShrap, hitShrap));
var tMid: f32 = (0.5 * (tNear + hit.y));
var dtFine: f32 = select(0.026, 0.020, (u.cam_mode == 1));
var dtSkip: f32 = 0.085;
var jitter: f32 = ign((gFragCoord + (fract((gTime * 7.13)) * 64.0)));
var t: f32 = (tNear + (jitter * dtFine));
var sigmaT: f32 = select(6.8, 7.4, (u.light_mode == 1));
for (var s: i32 = 0; (s < 128); s = s + 1) {
if (((t >= tFar) || (transmittance < 0.012))) {
break;
}
var pos: vec3f = (ro + (rd * t));
if ((!insideSmokeEnvelope(pos))) {
t = (t + dtSkip);
continue;
}
var field: vec2f = sampleSmokeField(pos, true);
var dens: f32 = field.x;
if ((dens > 0.004)) {
var sh1: f32 = sampleSmokeShadow((pos + (keyDir * 0.06)));
var sh2: f32 = sampleSmokeShadow((pos + (keyDir * 0.16)));
var sh3: f32 = sampleSmokeShadow((pos + (keyDir * 0.34)));
var shadowOpt: f32 = ((((sh1 * 0.45) + (sh2 * 0.35)) + (sh3 * 0.20)) * 5.2);
var keyShadow: f32 = exp((-shadowOpt));
var powder: f32 = (1.0 - (0.55 * exp(((-dens) * 4.5))));
var multiScatt: f32 = mix(keyShadow, exp(((-shadowOpt) * 0.28)), 0.24);
var upOcc: f32 = exp(((-sampleSmokeShadow((pos + vec3f(0.0, 0.14, 0.0)))) * 2.4));
var upMask: f32 = clamp((((pos.y - BURST_ORIGIN.y) * 0.45) + 0.55), 0.0, 1.0);
var ambLight: vec3f = mix(ambBot, ambTop, vec3f((upMask * upOcc)));
var directLight: vec3f = (((keyCol * multiScatt) * (0.48 + (1.95 * phaseKey))) * powder);
var warmLight: vec3f = vec3f(0.0);
if ((u.light_mode != 1)) {
var toCore: vec3f = (BURST_ORIGIN - pos);
var dCore2: f32 = dot(toCore, toCore);
if ((dCore2 < 1.2)) {
var coreAtten: f32 = (exp(((-dCore2) * 3.8)) / (0.16 + (dCore2 * 3.2)));
var coreShadow: f32 = exp(((-sampleSmokeShadow((pos + (normalize((toCore + vec3f(1e-4))) * 0.10)))) * 2.4));
warmLight = (warmLight + (((vec3f(1.15, 0.88, 0.62) * coreAtten) * coreShadow) * 0.68));
}
for (var i: i32 = 0; (i < NUM_TRAILS); i = i + 1) {
var toTip: vec3f = (gTrails[i].p2 - pos);
var d2: f32 = dot(toTip, toTip);
if ((d2 > 0.72)) {
continue;
}
var atten: f32 = (exp(((-d2) * 4.2)) / (0.015 + (d2 * 10.5)));
var tipHue: vec3f = mix(vec3f(1.0, 0.38, 0.06), vec3f(1.0, 0.86, 0.52), vec3f(exp(((-d2) * 24.0))));
warmLight = (warmLight + (((tipHue * atten) * gTrails[i].heat) * 0.46));
}
var wakeHeat: f32 = field.y;
warmLight = (warmLight + (((vec3f(1.45, 0.55, 0.09) * wakeHeat) * wakeHeat) * 1.35));
if ((u.light_mode == 2)) {
warmLight = (warmLight * 0.70);
}
if ((u.light_mode == 3)) {
warmLight = (warmLight * 0.60);
}
}
var albedo: vec3f = select(mix(vec3f(0.58, 0.68, 0.82), vec3f(0.96, 0.94, 0.91), vec3f(clamp(((multiScatt * 1.15) + field.y), 0.0, 1.0))), vec3f(0.86), (u.light_mode == 1));
var S: vec3f = ((albedo * ((ambLight + directLight) + warmLight)) * (dens * sigmaT));
var stepTrans: f32 = exp((((-dens) * sigmaT) * dtFine));
var integ: vec3f = ((S - (S * stepTrans)) / max((dens * sigmaT), 1e-4));
accumLight = (accumLight + (transmittance * integ));
transmittance = (transmittance * stepTrans);
}
if ((t < tMid)) {
midTrans = transmittance;
}
t = (t + dtFine);
}
}
var backdrop: vec3f = select(bgCol, shrapCol, hitShrap);
var col: vec3f = ((backdrop * transmittance) + accumLight);
var tipMaxT: f32 = select(1e5, tShrap, hitShrap);
col = (col + evalTipsAndSparks(ro, rd, tipMaxT, midTrans));
var vig: f32 = (1.0 - (0.14 * dot(uv, uv)));
col = (col * clamp(vig, 0.80, 1.0));
var exposure: f32 = select(1.02, 1.18, (u.light_mode == 1));
col = acesFilm((col * exposure));
col = (col / (1.0 + (0.018 * col)));
if ((u.light_mode == 1)) {
var lum: f32 = dot(col, vec3f(0.2126, 0.7152, 0.0722));
col = vec3f(lum);
} else {
col = max(col, vec3f(0.0005, 0.0008, 0.0016));
}
col = pow(clamp(col, vec3f(0.0), vec3f(1.0)), vec3f((1.0 / 2.2)));
var dither: f32 = ((ign(gFragCoord) - 0.5) / 255.0);
col = clamp((col + vec3f(dither)), vec3f(0.0), vec3f(1.0));
fragColor = vec4f(col, 1.0);
}
return fragColor;
}
