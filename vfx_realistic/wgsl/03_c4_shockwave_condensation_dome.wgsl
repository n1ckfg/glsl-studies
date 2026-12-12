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

fn saturate(_arg_x: f32) -> f32 {
var x: f32 = _arg_x;

return clamp(x, 0.0, 1.0);
}

fn rot2(_arg_a: f32) -> mat2x2f {
var a: f32 = _arg_a;

var c: f32 = cos(a);
var s: f32 = sin(a);
return mat2x2f(c, (-s), s, c);
}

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
var nx00: f32 = mix(n000, n100, u_.x);
var nx10: f32 = mix(n010, n110, u_.x);
var nx01: f32 = mix(n001, n101, u_.x);
var nx11: f32 = mix(n011, n111, u_.x);
var nxy0: f32 = mix(nx00, nx10, u_.y);
var nxy1: f32 = mix(nx01, nx11, u_.y);
return mix(nxy0, nxy1, u_.z);
}

const M3: mat3x3f = mat3x3f(0.00, 0.80, 0.60, (-0.80), 0.36, (-0.48), (-0.60), (-0.48), 0.64);

fn fbm3(_arg_p: vec3f) -> f32 {
var p: vec3f = _arg_p;

var v: f32 = 0.0;
var a: f32 = 0.52;
for (var i: i32 = 0; (i < 4); i = i + 1) {
v = (v + (a * noise3(p)));
p = (((M3 * p) * 2.07) + vec3f(13.1, 7.7, 5.3));
a = (a * 0.49);
}
return v;
}

fn billowFbm3(_arg_p: vec3f) -> f32 {
var p: vec3f = _arg_p;

var v: f32 = 0.0;
var a: f32 = 0.54;
for (var i: i32 = 0; (i < 5); i = i + 1) {
var n: f32 = noise3(p);
var b: f32 = (1.0 - abs(((n * 2.0) - 1.0)));
b = (b * b);
v = (v + (a * b));
p = (((M3 * p) * 2.10) + vec3f(9.2, 4.1, 11.7));
a = (a * 0.48);
}
return v;
}

fn billowFbm3Fast(_arg_p: vec3f) -> f32 {
var p: vec3f = _arg_p;

var v: f32 = 0.0;
var a: f32 = 0.56;
for (var i: i32 = 0; (i < 3); i = i + 1) {
var n: f32 = noise3(p);
var b: f32 = (1.0 - abs(((n * 2.0) - 1.0)));
v = (v + (a * (b * b)));
p = (((M3 * p) * 2.10) + vec3f(9.2, 4.1, 11.7));
a = (a * 0.48);
}
return v;
}

fn fbm2(_arg_p: vec2f) -> f32 {
var p: vec2f = _arg_p;

var v: f32 = 0.0;
var a: f32 = 0.5;
var m: mat2x2f = mat2x2f(0.8, 0.6, (-0.6), 0.8);
for (var i: i32 = 0; (i < 5); i = i + 1) {
v = (v + (a * noise2(p)));
p = (((m * p) * 2.04) + vec2f(17.3, 9.1));
a = (a * 0.5);
}
return v;
}

struct BlastState {
    t: f32,
    domeCenter: vec3f,
    domeR: f32,
    ringR: f32,
    capY: f32,
    capScale: f32,
    stemBright: f32,
}

fn getBlastState() -> BlastState {
var s: BlastState;
var t: f32 = max(u.time, 0.0);
var openMod: f32 = (0.96 + (0.08 * saturate(u.open)));
s.t = t;
var shockPhase: f32 = pow(clamp(((t * 0.44) + 0.14), 0.05, 1.8), 0.58);
s.domeR = ((0.86 + (0.66 * shockPhase)) * openMod);
s.domeCenter = vec3f(0.0, (2.06 + (0.16 * smoothstep(0.0, 3.0, t))), 0.0);
var ringPhase: f32 = pow(clamp(((t * 0.46) + 0.11), 0.05, 1.8), 0.56);
s.ringR = ((0.94 + (0.64 * ringPhase)) * openMod);
s.capY = (1.86 + (0.18 * smoothstep(0.0, 3.0, t)));
s.capScale = ((0.90 + (0.16 * smoothstep(0.0, 2.8, t))) * openMod);
var flicker: f32 = (0.96 + ((0.04 * sin((t * 19.0))) * cos((t * 11.3))));
s.stemBright = (mix(1.06, 0.94, smoothstep(0.4, 3.0, t)) * flicker);
return s;
}

fn blackbodyFire(_arg_temp: f32) -> vec3f {
var temp: f32 = _arg_temp;

var t: f32 = clamp(temp, 0.0, 1.4);
var c0: vec3f = vec3f(0.14, 0.015, 0.002);
var c1: vec3f = vec3f(0.95, 0.16, 0.012);
var c2: vec3f = vec3f(2.15, 0.58, 0.055);
var c3: vec3f = vec3f(3.10, 1.48, 0.28);
var c4: vec3f = vec3f(4.60, 3.85, 2.55);
var col: vec3f = mix(c0, c1, vec3f(smoothstep(0.08, 0.36, t)));
col = mix(col, c2, vec3f(smoothstep(0.34, 0.68, t)));
col = mix(col, c3, vec3f(smoothstep(0.66, 1.02, t)));
col = mix(col, c4, vec3f(smoothstep(1.00, 1.34, t)));
return col;
}

fn hgPhase(_arg_cosTheta: f32, _arg_g: f32) -> f32 {
var cosTheta: f32 = _arg_cosTheta;
var g: f32 = _arg_g;

var g2: f32 = (g * g);
return ((1.0 - g2) / ((4.0 * PI) * pow(max(((1.0 + g2) - ((2.0 * g) * cosTheta)), 0.001), 1.5)));
}

fn intersectSphere(_arg_ro: vec3f, _arg_rd: vec3f, _arg_center: vec3f, _arg_radius: f32) -> vec2f {
var ro: vec3f = _arg_ro;
var rd: vec3f = _arg_rd;
var center: vec3f = _arg_center;
var radius: f32 = _arg_radius;

var oc: vec3f = (ro - center);
var b: f32 = dot(oc, rd);
var c: f32 = (dot(oc, oc) - (radius * radius));
var h: f32 = ((b * b) - c);
if ((h < 0.0)) {
return vec2f((-1.0));
}
h = sqrt(h);
return vec2f(((-b) - h), ((-b) + h));
}

fn intersectCylinderY(_arg_ro: vec3f, _arg_rd: vec3f, _arg_radius: f32, _arg_yMin: f32, _arg_yMax: f32) -> vec2f {
var ro: vec3f = _arg_ro;
var rd: vec3f = _arg_rd;
var radius: f32 = _arg_radius;
var yMin: f32 = _arg_yMin;
var yMax: f32 = _arg_yMax;

var a: f32 = ((rd.x * rd.x) + (rd.z * rd.z));
var b: f32 = (2.0 * ((ro.x * rd.x) + (ro.z * rd.z)));
var c: f32 = (((ro.x * ro.x) + (ro.z * ro.z)) - (radius * radius));
var disc: f32 = ((b * b) - ((4.0 * a) * c));
if ((disc < 0.0)) {
return vec2f((-1.0));
}
var s: f32 = sqrt(disc);
var t0: f32 = (((-b) - s) / max((2.0 * a), 1e-6));
var t1: f32 = (((-b) + s) / max((2.0 * a), 1e-6));
if ((abs(rd.y) > 1e-5)) {
var ty0: f32 = ((yMin - ro.y) / rd.y);
var ty1: f32 = ((yMax - ro.y) / rd.y);
var tya: f32 = min(ty0, ty1);
var tyb: f32 = max(ty0, ty1);
t0 = max(t0, tya);
t1 = min(t1, tyb);
} else {
if (((ro.y < yMin) || (ro.y > yMax))) {
return vec2f((-1.0));
}
}
if (((t1 < t0) || (t1 < 0.0))) {
return vec2f((-1.0));
}
return vec2f(max(t0, 0.0), t1);
}

struct LightRig {
    keyDir: vec3f,
    keyCol: vec3f,
    fillCol: vec3f,
    rimDir: vec3f,
    rimCol: vec3f,
    skyZenith: vec3f,
    skyHorizon: vec3f,
    fireEmissionScale: f32,
    blastLightScale: f32,
    dustAlbedoBoost: f32,
}

fn getLightRig() -> LightRig {
var L: LightRig;
if ((u.light_mode == 1)) {
L.keyDir = normalize(vec3f(0.72, 0.56, 0.41));
L.keyCol = vec3f(0.95);
L.fillCol = vec3f(0.055);
L.rimDir = normalize(vec3f((-0.62), 0.36, (-0.69)));
L.rimCol = vec3f(0.42);
L.skyZenith = vec3f(0.008);
L.skyHorizon = vec3f(0.022);
L.fireEmissionScale = 0.018;
L.blastLightScale = 0.055;
L.dustAlbedoBoost = 0.92;
} else {
if ((u.light_mode == 2)) {
L.keyDir = normalize(vec3f(0.95, 0.18, 0.25));
L.keyCol = vec3f(1.55, 1.24, 0.92);
L.fillCol = vec3f(0.020, 0.026, 0.042);
L.rimDir = normalize(vec3f((-0.82), 0.22, (-0.52)));
L.rimCol = vec3f(0.22, 0.30, 0.46);
L.skyZenith = vec3f(0.0022, 0.0032, 0.0058);
L.skyHorizon = vec3f(0.0075, 0.0080, 0.0115);
L.fireEmissionScale = 0.78;
L.blastLightScale = 0.75;
L.dustAlbedoBoost = 1.0;
} else {
if ((u.light_mode == 3)) {
L.keyDir = normalize(vec3f((-0.22), 0.34, (-0.91)));
L.keyCol = vec3f(1.45, 1.58, 1.85);
L.fillCol = vec3f(0.018, 0.024, 0.038);
L.rimDir = normalize(vec3f(0.28, 0.42, (-0.86)));
L.rimCol = vec3f(1.05, 1.15, 1.38);
L.skyZenith = vec3f(0.0024, 0.0035, 0.0065);
L.skyHorizon = vec3f(0.0085, 0.0105, 0.0155);
L.fireEmissionScale = 0.85;
L.blastLightScale = 0.82;
L.dustAlbedoBoost = 0.95;
} else {
L.keyDir = normalize(vec3f(0.62, 0.58, 0.52));
L.keyCol = vec3f(0.24, 0.29, 0.40);
L.fillCol = vec3f(0.012, 0.016, 0.026);
L.rimDir = normalize(vec3f((-0.55), 0.38, (-0.74)));
L.rimCol = vec3f(0.18, 0.24, 0.36);
L.skyZenith = vec3f(0.0015, 0.0021, 0.0036);
L.skyHorizon = vec3f(0.0038, 0.0046, 0.0068);
L.fireEmissionScale = 1.0;
L.blastLightScale = 1.0;
L.dustAlbedoBoost = 0.95;
}
}
}
return L;
}

fn desertHeight(_arg_xz: vec2f, _arg_ringR: f32) -> f32 {
var xz: vec2f = _arg_xz;
var ringR: f32 = _arg_ringR;

var r: f32 = length(xz);
var broad: f32 = ((fbm2(((xz * 0.42) + vec2f(3.1, 1.7))) - 0.5) * 0.09);
var grit: f32 = ((fbm2(((xz * 3.8) + vec2f(7.4, 2.9))) - 0.5) * 0.024);
var cell: vec2f = floor((xz * 2.4));
var f: vec2f = (fract((xz * 2.4)) - 0.5);
var rnd: f32 = hash12(cell);
var rockOff: vec2f = ((vec2f(hash12((cell + 19.1)), hash12((cell + 47.3))) - 0.5) * 0.45);
var rockD: f32 = length((f - rockOff));
var rockMask: f32 = step(0.75, rnd);
var rockSize: f32 = (0.09 + (0.11 * hash12((cell + 83.7))));
var rock: f32 = ((rockMask * smoothstep(rockSize, 0.0, rockD)) * (0.048 + (0.055 * hash12((cell + 12.4)))));
var crater: f32 = (((-0.045) * exp((((-r) * r) * 1.1))) + (0.035 * exp((-pow(((r - ringR) * 2.6), 2.0)))));
return (((broad + grit) + rock) + crater);
}

fn desertNormal(_arg_xz: vec2f, _arg_ringR: f32) -> vec3f {
var xz: vec2f = _arg_xz;
var ringR: f32 = _arg_ringR;

var e: f32 = 0.018;
var hC: f32 = desertHeight(xz, ringR);
var hX: f32 = desertHeight((xz + vec2f(e, 0.0)), ringR);
var hZ: f32 = desertHeight((xz + vec2f(0.0, e)), ringR);
return normalize(vec3f((hC - hX), e, (hC - hZ)));
}

fn shadeDesertGround(_arg_ro: vec3f, _arg_rd: vec3f, _arg_tHit: f32, _arg_bs: BlastState, _arg_L: LightRig) -> vec3f {
var ro: vec3f = _arg_ro;
var rd: vec3f = _arg_rd;
var tHit: f32 = _arg_tHit;
var bs: BlastState = _arg_bs;
var L: LightRig = _arg_L;

var p: vec3f = (ro + (rd * tHit));
for (var i: i32 = 0; (i < 4); i = i + 1) {
var h: f32 = desertHeight(p.xz, bs.ringR);
var dh: f32 = (p.y - h);
p = (p + ((rd * (dh / max((-rd.y), 0.15))) * 0.55));
}
var N: vec3f = desertNormal(p.xz, bs.ringR);
var V: vec3f = (-rd);
var r: f32 = length(p.xz);
var soilN: f32 = fbm2((p.xz * 1.45));
var fineN: f32 = fbm2((p.xz * 11.5));
var pebbleN: f32 = noise2((p.xz * 26.0));
var sandCol: vec3f = vec3f(0.30, 0.23, 0.165);
var dirtCol: vec3f = vec3f(0.15, 0.11, 0.082);
var pebbleCol: vec3f = vec3f(0.36, 0.30, 0.24);
var albedo: vec3f = mix(dirtCol, sandCol, vec3f(smoothstep(0.25, 0.78, soilN)));
albedo = mix(albedo, pebbleCol, vec3f((smoothstep(0.68, 0.90, pebbleN) * 0.45)));
albedo = (albedo * (0.74 + (0.46 * fineN)));
var scorch: f32 = smoothstep(0.85, 0.10, r);
albedo = mix(albedo, vec3f(0.11, 0.08, 0.06), vec3f((scorch * 0.45)));
albedo = (albedo * L.dustAlbedoBoost);
var toCenter: vec2f = normalize(((-p.xz) + vec2f(1e-5)));
var h0: f32 = desertHeight(p.xz, bs.ringR);
var h1: f32 = desertHeight((p.xz + (toCenter * 0.065)), bs.ringR);
var h2: f32 = desertHeight((p.xz + (toCenter * 0.14)), bs.ringR);
var microOcc: f32 = saturate((1.0 - (max((h1 - h0), ((h2 - h0) * 0.6)) * 15.0)));
var ringShadow: f32 = (1.0 - ((0.78 * smoothstep((bs.ringR - 0.06), (bs.ringR + 0.28), r)) * smoothstep((bs.ringR + 2.8), (bs.ringR + 0.40), r)));
var ang: f32 = atan2(p.z, p.x);
ringShadow = mix(ringShadow, 1.0, (0.18 * noise2(vec2f((ang * 4.5), (bs.t * 0.4)))));
var stemPos: vec3f = vec3f(0.0, 0.36, 0.0);
var toStem: vec3f = (stemPos - p);
var dStem2: f32 = dot(toStem, toStem);
var lStem: vec3f = (toStem / sqrt(dStem2));
var ndlStem: f32 = max(dot(N, lStem), 0.0);
var attStem: f32 = (1.0 / (0.18 + (dStem2 * 0.62)));
var stemLightCol: vec3f = ((vec3f(2.8, 1.55, 0.58) * bs.stemBright) * L.blastLightScale);
var capPos: vec3f = vec3f(0.0, (bs.capY + 0.10), 0.0);
var toCap: vec3f = (capPos - p);
var dCap2: f32 = dot(toCap, toCap);
var lCap: vec3f = (toCap / sqrt(dCap2));
var ndlCap: f32 = max(dot(N, lCap), 0.0);
var attCap: f32 = (1.0 / (0.95 + (dCap2 * 0.35)));
var capLightCol: vec3f = ((vec3f(1.65, 0.62, 0.16) * bs.stemBright) * L.blastLightScale);
var ndlKey: f32 = max(dot(N, L.keyDir), 0.0);
var ndlRim: f32 = max(dot(N, L.rimDir), 0.0);
var Hstem: vec3f = normalize((lStem + V));
var specStem: f32 = (((pow(max(dot(N, Hstem), 0.0), 20.0) * 0.22) * ringShadow) * microOcc);
var Hkey: vec3f = normalize((L.keyDir + V));
var specKey: f32 = (pow(max(dot(N, Hkey), 0.0), 24.0) * 0.12);
var diff: vec3f = vec3f(0.0);
diff = (diff + (stemLightCol * (((ndlStem * attStem) * ringShadow) * microOcc)));
diff = (diff + (capLightCol * ((ndlCap * attCap) * (0.42 + (0.58 * microOcc)))));
diff = (diff + (L.keyCol * (ndlKey * 0.60)));
diff = (diff + (L.rimCol * (ndlRim * 0.30)));
diff = (diff + (L.fillCol * (0.50 + (0.50 * N.y))));
var col: vec3f = (((albedo * diff) + ((stemLightCol * specStem) * attStem)) + (L.keyCol * specKey));
var footprintGlow: f32 = (((exp((((-r) * r) * 6.5)) * 0.85) * bs.stemBright) * L.blastLightScale);
col = (col + (vec3f(1.65, 0.92, 0.35) * footprintGlow));
var fog: f32 = (1.0 - exp((((-tHit) * tHit) * 0.0026)));
col = mix(col, L.skyHorizon, vec3f(saturate(fog)));
return col;
}

fn evalSky(_arg_rd: vec3f, _arg_bs: BlastState, _arg_L: LightRig) -> vec3f {
var rd: vec3f = _arg_rd;
var bs: BlastState = _arg_bs;
var L: LightRig = _arg_L;

var h: f32 = saturate(((rd.y * 1.85) + 0.06));
var sky: vec3f = mix(L.skyHorizon, L.skyZenith, vec3f(pow(h, 0.58)));
var toBlast: vec3f = normalize((vec3f(0.0, 1.85, 0.0) - vec3f(0.0, 1.24, 6.18)));
var cosB: f32 = max(dot(rd, toBlast), 0.0);
var halo: f32 = ((pow(cosB, 22.0) * 0.022) + (pow(cosB, 64.0) * 0.028));
sky = (sky + ((vec3f(0.35, 0.15, 0.05) * halo) * L.blastLightScale));
if ((u.light_mode == 3)) {
var backSun: f32 = pow(max(dot(rd, L.keyDir), 0.0), 12.0);
sky = (sky + (vec3f(0.18, 0.22, 0.30) * backSun));
}
var haze: f32 = exp(((-abs(rd.y)) * 18.0));
sky = (sky + ((L.skyHorizon * haze) * 0.28));
return sky;
}

struct VolSample {
    density: f32,
    smokeFrac: f32,
    dustFrac: f32,
    temp: f32,
    cavity: f32,
}

fn evalVolume(_arg_p: vec3f, _arg_bs: BlastState, _arg_fastShadow: bool) -> VolSample {
var p: vec3f = _arg_p;
var bs: BlastState = _arg_bs;
var fastShadow: bool = _arg_fastShadow;

var vs: VolSample;
vs.density = 0.0;
vs.smokeFrac = 0.0;
vs.dustFrac = 0.0;
vs.temp = 0.0;
vs.cavity = 0.5;
var rXZ: f32 = length(p.xz);
var t: f32 = bs.t;
if ((((p.y < (-0.02)) || (p.y > ((bs.domeCenter.y + bs.domeR) + 0.25))) || (rXZ > (bs.ringR + 0.85)))) {
return vs;
}
if ((((p.y < 0.70) && (rXZ > (bs.ringR - 0.62))) && (rXZ < (bs.ringR + 0.72)))) {
var radDir: vec2f = (p.xz / max(rXZ, 1e-4));
var dr: f32 = (rXZ - bs.ringR);
var dy: f32 = ((p.y - 0.15) * 1.32);
var torusD: f32 = length(vec2f((dr * 0.84), dy));
var dustP: vec3f = ((p * 2.55) - vec3f(((radDir.x * t) * 0.85), (t * 0.28), ((radDir.y * t) * 0.85)));
var nBillow: f32 = select(billowFbm3(dustP), billowFbm3Fast(dustP), fastShadow);
var nFine: f32 = select(fbm3(((dustP * 2.4) + vec3f(4.2, 1.7, 8.1))), 0.5, fastShadow);
var tubeR: f32 = ((0.24 + (0.17 * nBillow)) + (0.04 * nFine));
var ringDens: f32 = smoothstep(tubeR, (tubeR * 0.42), torusD);
ringDens = (ringDens * smoothstep((-0.02), 0.05, p.y));
var wisp: f32 = (((smoothstep(0.52, 0.14, abs((dr - 0.06))) * smoothstep(0.64, 0.15, p.y)) * smoothstep(0.42, 0.80, nFine)) * 0.18);
var totalDust: f32 = ((ringDens * 4.8) + (wisp * 1.2));
if ((totalDust > 0.01)) {
vs.density = (vs.density + totalDust);
vs.smokeFrac = 1.0;
vs.dustFrac = 1.0;
vs.cavity = nBillow;
}
}
if (((p.y < 1.64) && (rXZ < 0.78))) {
var yNorm: f32 = saturate((p.y / 1.52));
var stemR: f32 = (mix(0.30, 0.16, smoothstep(0.0, 0.28, yNorm)) + (0.22 * smoothstep(0.68, 1.0, yNorm)));
var stemP: vec3f = ((p * vec3f(3.3, 2.0, 3.3)) - vec3f(0.0, (t * 1.55), 0.0));
var nStem: f32 = select(billowFbm3(stemP), billowFbm3Fast(stemP), fastShadow);
var nWisp: f32 = select(fbm3(((stemP * 1.9) + vec3f(2.1, 0.0, 5.7))), 0.5, fastShadow);
var radial: f32 = (rXZ - (stemR + ((nStem - 0.46) * 0.22)));
var stemMask: f32 = ((smoothstep(0.14, (-0.10), radial) * smoothstep(1.62, 1.22, p.y)) * smoothstep((-0.02), 0.04, p.y));
if ((stemMask > 0.005)) {
var coreHeat: f32 = (smoothstep((stemR * 0.95), 0.0, rXZ) * (0.76 + (0.36 * nStem)));
var baseBoost: f32 = (0.42 * exp(((-p.y) * 1.55)));
var stemTemp: f32 = clamp((((coreHeat * 1.15) + baseBoost) * bs.stemBright), 0.0, 1.36);
var stemD: f32 = (stemMask * (4.2 + (2.4 * nWisp)));
vs.density = (vs.density + stemD);
vs.temp = max(vs.temp, stemTemp);
var edgeSmoke: f32 = smoothstep(0.58, 0.14, coreHeat);
vs.smokeFrac = mix(vs.smokeFrac, (edgeSmoke * 0.78), saturate((stemD / max(vs.density, 1e-4))));
vs.dustFrac = (vs.dustFrac * (1.0 - saturate((stemMask * 2.0))));
vs.cavity = mix(vs.cavity, nStem, saturate(stemMask));
}
}
if ((((p.y > 0.82) && (p.y < 3.05)) && (rXZ < 1.65))) {
var radDir: vec2f = (p.xz / max(rXZ, 1e-4));
var collarP: vec3f = (p - vec3f(0.0, (bs.capY - 0.44), 0.0));
var collarDist: f32 = (length(vec3f((collarP.x * 0.72), (collarP.y * 2.15), (collarP.z * 0.72))) / bs.capScale);
var cNoiseP: vec3f = ((collarP * 2.65) - vec3f(((radDir.x * t) * 0.32), (t * 0.42), ((radDir.y * t) * 0.32)));
var cBillow: f32 = select(billowFbm3(cNoiseP), billowFbm3Fast(cNoiseP), fastShadow);
var cDetail: f32 = select(fbm3(((cNoiseP * 2.3) + vec3f(6.3, 3.1, 1.9))), 0.5, fastShadow);
var collarEdge: f32 = (0.90 + (0.38 * cBillow));
var collarShape: f32 = smoothstep(collarEdge, (collarEdge - 0.34), collarDist);
var collarDens: f32 = (collarShape * (5.6 + (2.4 * cDetail)));
var capP: vec3f = (p - vec3f(0.0, (bs.capY + 0.16), 0.0));
var capR: f32 = (length(vec3f((capP.x * 0.96), (capP.y * 1.22), (capP.z * 0.96))) / bs.capScale);
var rollOut: f32 = smoothstep((-0.3), 0.4, capP.y);
var fNoiseP: vec3f = ((capP * 3.05) - vec3f((((radDir.x * rollOut) * t) * 0.28), (t * 0.58), (((radDir.y * rollOut) * t) * 0.28)));
var fBillow: f32 = select(billowFbm3(fNoiseP), billowFbm3Fast(fNoiseP), fastShadow);
var fFine: f32 = select(fbm3(((fNoiseP * 2.6) + vec3f(11.2, 4.7, 3.3))), 0.5, fastShadow);
var capEdge: f32 = (0.80 + (0.40 * fBillow));
var capShape: f32 = smoothstep(capEdge, (capEdge - 0.30), capR);
var capDens: f32 = (capShape * (6.4 + (3.0 * fFine)));
var cloudDens: f32 = (collarDens + capDens);
if ((cloudDens > 0.01)) {
var fireCenter: vec3f = vec3f((-0.08), (bs.capY + 0.10), 0.06);
var fireDist: f32 = (length(((p - fireCenter) * vec3f(1.12, 1.32, 1.12))) / bs.capScale);
var crevice: f32 = ((smoothstep(0.18, 0.78, (1.0 - (fBillow * 0.72))) * 0.65) + ((1.0 - fFine) * 0.35));
var capFireMask: f32 = (smoothstep(0.86, 0.16, fireDist) * (0.35 + (0.82 * crevice)));
var coolMantle: f32 = (smoothstep(0.10, 0.78, (((p.x * 0.72) + ((p.y - bs.capY) * 0.48)) + 0.12)) * smoothstep(0.32, 0.72, capR));
capFireMask = (capFireMask * (1.0 - (0.88 * coolMantle)));
var throatHeat: f32 = ((smoothstep(0.48, 0.10, rXZ) * smoothstep(1.80, 1.15, p.y)) * 0.62);
var fireTemp: f32 = clamp((max((capFireMask * 0.88), throatHeat) * bs.stemBright), 0.0, 0.92);
var localSmoke: f32 = mix(0.98, 0.28, smoothstep(0.28, 0.82, fireTemp));
localSmoke = max(localSmoke, (smoothstep(0.18, 0.65, (collarDens / max(cloudDens, 1e-4))) * 0.92));
vs.density = (vs.density + cloudDens);
var w: f32 = (cloudDens / max(vs.density, 1e-4));
vs.smokeFrac = mix(vs.smokeFrac, localSmoke, w);
vs.dustFrac = mix(vs.dustFrac, 0.0, w);
vs.temp = max(vs.temp, (fireTemp * smoothstep(0.06, 0.45, (capShape + throatHeat))));
var localCav: f32 = mix(fBillow, cBillow, (collarDens / max(cloudDens, 1e-4)));
vs.cavity = mix(vs.cavity, localCav, w);
}
}
return vs;
}

fn evalCondensationShell(_arg_p: vec3f, _arg_N: vec3f, _arg_rd: vec3f, _arg_isFront: bool, _arg_bs: BlastState, _arg_L: LightRig) -> vec4f {
var p: vec3f = _arg_p;
var N: vec3f = _arg_N;
var rd: vec3f = _arg_rd;
var isFront: bool = _arg_isFront;
var bs: BlastState = _arg_bs;
var L: LightRig = _arg_L;

var local: vec3f = ((p - bs.domeCenter) / bs.domeR);
var V: vec3f = (-rd);
var Nf: vec3f = select((-N), N, isFront);
var NdotV: f32 = saturate(dot(Nf, V));
var bottomFade: f32 = smoothstep((-0.78), (-0.44), local.y);
if ((bottomFade <= 0.001)) {
return vec4f(0.0);
}
var flowP: vec3f = ((local * 3.5) + vec3f(0.0, ((-bs.t) * 0.18), 0.0));
flowP = vec3f(((rot2(((local.y * 0.65) + (bs.t * 0.08))) * flowP.xz)).x, (flowP).y, ((rot2(((local.y * 0.65) + (bs.t * 0.08))) * flowP.xz)).y);
var wisp1: f32 = fbm3(flowP);
var wisp2: f32 = billowFbm3Fast(((flowP * 1.9) + vec3f(5.4, 2.2, 8.7)));
var upperCap: f32 = smoothstep(0.05, 0.78, local.y);
var mistBands: f32 = smoothstep(0.36, 0.80, ((wisp1 * 0.62) + (wisp2 * 0.38)));
var mistAlpha: f32 = (((0.025 + ((0.24 * upperCap) * mistBands)) + (0.08 * mistBands)) * bottomFade);
var fresnel: f32 = (0.035 + (0.965 * pow((1.0 - NdotV), 3.8)));
var rimGlow: f32 = ((pow((1.0 - NdotV), 2.4) * 0.58) + (pow((1.0 - NdotV), 7.0) * 0.95));
var microPerturb: vec3f = vec3f((fbm3(((local * 7.5) + vec3f(1.1, 0.0, 0.0))) - 0.5), (fbm3(((local * 7.5) + vec3f(0.0, 2.3, 0.0))) - 0.5), (fbm3(((local * 7.5) + vec3f(0.0, 0.0, 3.7))) - 0.5));
var Nspec: vec3f = normalize((Nf + (microPerturb * 0.15)));
var keySpecDir: vec3f = normalize(vec3f(0.68, 0.42, 0.60));
var H1: vec3f = normalize((keySpecDir + V));
var spec1: f32 = ((pow(max(dot(Nspec, H1), 0.0), 54.0) * 1.45) + (pow(max(dot(Nspec, H1), 0.0), 14.0) * 0.18));
var rimSpecDir: vec3f = normalize(vec3f((-0.74), (-0.16), 0.65));
var H2: vec3f = normalize((rimSpecDir + V));
var spec2: f32 = (pow(max(dot(Nspec, H2), 0.0), 38.0) * 0.68);
var lightKeyH: vec3f = normalize((L.keyDir + V));
var specRig: f32 = (pow(max(dot(Nspec, lightKeyH), 0.0), 36.0) * 0.65);
var coolMistCol: vec3f = (vec3f(0.76, 0.84, 0.95) * (0.20 + (0.36 * saturate(((dot(Nf, L.keyDir) * 0.5) + 0.5)))));
coolMistCol = (coolMistCol + (L.keyCol * ((0.22 * max(dot(Nf, L.keyDir), 0.0)) + 0.10)));
coolMistCol = (coolMistCol + (L.rimCol * (0.42 * pow((1.0 - NdotV), 2.2))));
var toFire: vec3f = normalize((vec3f(0.0, (bs.capY + 0.05), 0.0) - p));
var fireFace: f32 = saturate(((dot((-N), toFire) * 0.65) + 0.35));
var lowerWarmth: f32 = smoothstep(0.45, (-0.40), local.y);
var warmBounce: vec3f = ((((vec3f(0.95, 0.40, 0.10) * (0.12 + (0.34 * lowerWarmth))) * fireFace) * bs.stemBright) * L.blastLightScale);
var shellCol: vec3f = (coolMistCol + warmBounce);
var alpha: f32 = (saturate(((mistAlpha + (fresnel * 0.38)) * select(0.42, 1.0, isFront))) * bottomFade);
var emission: vec3f = (shellCol * ((mistAlpha * 0.92) + (rimGlow * select(0.22, 0.56, isFront))));
if (isFront) {
var specCol: vec3f = select(vec3f(0.94, 0.97, 1.0), vec3f(0.92), (u.light_mode == 1));
emission = (emission + (((specCol * ((spec1 + (spec2 * 0.65)) + (specRig * 0.38))) * bottomFade) * (0.35 + (0.65 * fresnel))));
}
return vec4f(emission, alpha);
}

fn evalSparks(_arg_ro: vec3f, _arg_rd: vec3f, _arg_maxT: f32, _arg_bs: BlastState, _arg_L: LightRig) -> vec3f {
var ro: vec3f = _arg_ro;
var rd: vec3f = _arg_rd;
var maxT: f32 = _arg_maxT;
var bs: BlastState = _arg_bs;
var L: LightRig = _arg_L;

if ((u.light_mode == 1)) {
return vec3f(0.0);
}
var sparkSum: vec3f = vec3f(0.0);
for (var i: i32 = 0; (i < 28); i = i + 1) {
var fi: f32 = f32(i);
var h1: f32 = hash11(((fi * 17.31) + 1.7));
var h2: f32 = hash11(((fi * 31.17) + 4.3));
var h3: f32 = hash11(((fi * 47.89) + 9.1));
var h4: f32 = hash11(((fi * 73.13) + 2.9));
var ang: f32 = ((h1 * TAU) + (0.25 * sin(fi)));
var cycle: f32 = fract(((bs.t * (0.34 + (0.32 * h2))) + h3));
var life: f32 = sin((cycle * PI));
var fromRing: bool = (i >= 14);
var r0: f32 = select((0.18 + (0.35 * h4)), (bs.ringR * (0.78 + (0.32 * h4))), fromRing);
var y0: f32 = select((0.35 + (1.15 * h2)), (0.08 + (0.16 * h2)), fromRing);
var speedR: f32 = select((1.35 + (1.65 * h3)), (1.1 + (1.35 * h3)), fromRing);
var speedY: f32 = select((0.45 + (1.45 * h4)), (0.85 + (1.15 * h4)), fromRing);
var vel: vec3f = vec3f((cos(ang) * speedR), (speedY - (1.35 * cycle)), (sin(ang) * speedR));
var pos: vec3f = vec3f((cos(ang) * (r0 + (speedR * cycle))), max(0.03, ((y0 + (speedY * cycle)) - ((0.68 * cycle) * cycle))), (sin(ang) * (r0 + (speedR * cycle))));
var segDir: vec3f = normalize((vel + vec3f(1e-4)));
var segLen: f32 = (0.055 + (0.065 * h2));
var pA: vec3f = (pos - ((segDir * segLen) * 0.5));
var pB: vec3f = (pos + ((segDir * segLen) * 0.5));
var tProj: f32 = dot((pos - ro), rd);
if (((tProj > 0.1) && (tProj < maxT))) {
var q: vec3f = (ro + (rd * tProj));
var ab: vec3f = (pB - pA);
var u_: f32 = saturate((dot((q - pA), ab) / max(dot(ab, ab), 1e-6)));
var d: f32 = length((q - (pA + (ab * u_))));
var size: f32 = (0.0080 + (0.0065 * h4));
var glow: f32 = exp((((-d) * d) / (size * size)));
var sCol: vec3f = mix(vec3f(2.5, 0.85, 0.16), vec3f(3.4, 1.95, 0.68), vec3f(h4));
sparkSum = (sparkSum + ((((sCol * glow) * life) * 0.90) * L.fireEmissionScale));
}
}
return sparkSum;
}

fn acesFilmicSoft(_arg_x: vec3f) -> vec3f {
var x: vec3f = _arg_x;

let a: f32 = 2.51;
let b: f32 = 0.03;
let c: f32 = 2.43;
let d: f32 = 0.59;
let e: f32 = 0.14;
var mapped: vec3f = ((x * ((a * x) + b)) / ((x * ((c * x) + d)) + e));
mapped = (mapped / (1.0 + (0.038 * mapped)));
return clamp(mapped, vec3f(0.0), vec3f(0.985));
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
gFragCoord = vec2f(frag_coord.x, u.res.y - frag_coord.y);
var fragColor: vec4f = vec4f(0.0);
{
var uv: vec2f = ((gFragCoord - (0.5 * u.res.xy)) / u.res.y);
var bs: BlastState = getBlastState();
var L: LightRig = getLightRig();
var ro: vec3f;
var ta: vec3f;
var fl: f32;
if ((u.cam_mode == 1)) {
ro = vec3f(0.92, (bs.domeCenter.y + 0.14), 3.28);
ta = vec3f(0.28, (bs.domeCenter.y + 0.02), 0.0);
fl = 1.88;
} else {
ro = vec3f(0.0, 1.24, 6.18);
ta = vec3f(0.0, 1.66, 0.0);
fl = 1.18;
}
var fw: vec3f = normalize((ta - ro));
var rt: vec3f = normalize(cross(fw, vec3f(0.0, 1.0, 0.0)));
var up: vec3f = cross(rt, fw);
var rd: vec3f = normalize((((uv.x * rt) + (uv.y * up)) + (fl * fw)));
var tGround: f32 = 1e5;
var hitGround: bool = false;
if ((rd.y < (-0.001))) {
var tg: f32 = ((-ro.y) / rd.y);
if (((tg > 0.0) && (tg < 60.0))) {
tGround = tg;
hitGround = true;
}
}
var tDome: vec2f = intersectSphere(ro, rd, bs.domeCenter, bs.domeR);
var hitDome: bool = (tDome.y > 0.0);
var tDomeFront: f32 = max(tDome.x, 0.0);
var tDomeBack: f32 = tDome.y;
var rdRefract: vec3f = rd;
if ((hitDome && (tDome.x > 0.0))) {
var pFront: vec3f = (ro + (rd * tDomeFront));
var nFront: vec3f = normalize((pFront - bs.domeCenter));
var nWave: vec3f = (nFront + (0.065 * (vec3f(noise3(((pFront * 3.8) + vec3f(0.0, ((-bs.t) * 0.4), 0.0))), noise3(((pFront * 3.8) + vec3f(4.1, ((-bs.t) * 0.4), 2.3))), noise3(((pFront * 3.8) + vec3f(1.7, ((-bs.t) * 0.4), 6.2)))) - 0.5)));
nWave = normalize(nWave);
var refr: vec3f = refract3(rd, nWave, (1.0 / 1.06));
if ((length(refr) > 0.001)) {
var edgeFade: f32 = smoothstep(0.08, 0.42, dot(nFront, (-rd)));
rdRefract = normalize(mix(rd, refr, vec3f((edgeFade * 0.88))));
}
}
var bgCol: vec3f = select(evalSky(rd, bs, L), shadeDesertGround(ro, rd, tGround, bs, L), hitGround);
var tVol: vec2f = intersectCylinderY(ro, rd, (bs.ringR + 0.92), (-0.02), ((bs.domeCenter.y + bs.domeR) + 0.25));
var accum: vec3f = vec3f(0.0);
var T: f32 = 1.0;
var drewFrontShell: bool = false;
var drewBackShell: bool = false;
if ((tVol.y > tVol.x)) {
var tStart: f32 = max(tVol.x, 0.05);
var tEnd: f32 = min(tVol.y, select(tVol.y, tGround, hitGround));
if ((tEnd > tStart)) {
let STEPS: i32 = 60;
var dt: f32 = ((tEnd - tStart) / f32(STEPS));
var jitter: f32 = fract((52.9829189 * fract(dot(gFragCoord, vec2f(0.06711056, 0.00583715)))));
var t: f32 = (tStart + (dt * jitter));
var stemLightPos: vec3f = vec3f(0.0, 0.48, 0.0);
var capLightPos: vec3f = vec3f(0.0, (bs.capY + 0.06), 0.0);
var cosKey: f32 = dot(rd, L.keyDir);
var cosRim: f32 = dot(rd, L.rimDir);
var phaseKey: f32 = mix(hgPhase(cosKey, 0.28), hgPhase(cosKey, 0.62), 0.45);
var phaseRim: f32 = hgPhase(cosRim, 0.58);
for (var i: i32 = 0; (i < STEPS); i = i + 1) {
if ((T < 0.006)) {
break;
}
if (((((hitDome && (!drewFrontShell)) && (tDome.x > 0.0)) && (t >= tDomeFront)) && (tDomeFront < tEnd))) {
var pShell: vec3f = (ro + (rd * tDomeFront));
var nShell: vec3f = normalize((pShell - bs.domeCenter));
var sh: vec4f = evalCondensationShell(pShell, nShell, rd, true, bs, L);
accum = (accum + (T * sh.xyz));
T = (T * (1.0 - sh.w));
drewFrontShell = true;
}
if ((((hitDome && (!drewBackShell)) && (t >= tDomeBack)) && (tDomeBack < tEnd))) {
var pShell: vec3f = (ro + (rd * tDomeBack));
var nShell: vec3f = normalize((pShell - bs.domeCenter));
var sh: vec4f = evalCondensationShell(pShell, nShell, rd, false, bs, L);
accum = (accum + (T * sh.xyz));
T = (T * (1.0 - sh.w));
drewBackShell = true;
}
var p: vec3f;
if (((hitDome && (t > tDomeFront)) && (t < tDomeBack))) {
var pEnter: vec3f = (ro + (rd * tDomeFront));
p = (pEnter + (rdRefract * (t - tDomeFront)));
} else {
p = (ro + (rd * t));
}
var vs: VolSample = evalVolume(p, bs, false);
if ((vs.density > 0.005)) {
var sigmaT: f32 = (vs.density * 1.75);
var stepT: f32 = exp(((-sigmaT) * dt));
var dKey1: f32 = evalVolume((p + (L.keyDir * 0.14)), bs, true).density;
var dKey2: f32 = evalVolume((p + (L.keyDir * 0.34)), bs, true).density;
var dKey3: f32 = evalVolume((p + (L.keyDir * 0.64)), bs, true).density;
var keyOD: f32 = ((((dKey1 * 0.16) + (dKey2 * 0.24)) + (dKey3 * 0.34)) * 1.45);
var keyTrans: f32 = (exp((-keyOD)) * (1.0 - (0.45 * exp(((-vs.density) * 0.45)))));
var dUp: f32 = evalVolume((p + vec3f(0.0, 0.26, 0.0)), bs, true).density;
var skyOcc: f32 = (exp(((-dUp) * 0.38)) * (0.45 + (0.55 * vs.cavity)));
var smokeAlbedo: vec3f = vec3f(0.76, 0.72, 0.68);
var dustAlbedo: vec3f = (vec3f(0.46, 0.35, 0.25) * L.dustAlbedoBoost);
var albedo: vec3f = mix(smokeAlbedo, dustAlbedo, vec3f(vs.dustFrac));
albedo = (albedo * (0.62 + (0.46 * vs.cavity)));
var scatter: vec3f = vec3f(0.0);
scatter = (scatter + (L.keyCol * (keyTrans * (0.52 + (2.0 * phaseKey)))));
scatter = (scatter + (L.rimCol * (exp(((-dKey1) * 0.24)) * (0.20 + (2.0 * phaseRim)))));
scatter = (scatter + (L.fillCol * (0.35 + (0.95 * skyOcc))));
var toStem: vec3f = (stemLightPos - p);
var dStem: f32 = length(toStem);
var dirStem: vec3f = (toStem / max(dStem, 1e-4));
var stemOcc1: f32 = evalVolume((p + (dirStem * min(0.18, (dStem * 0.35)))), bs, true).density;
var stemOcc2: f32 = evalVolume((p + (dirStem * min(0.42, (dStem * 0.65)))), bs, true).density;
var stemShadow: f32 = exp(((-((stemOcc1 * 0.22) + (stemOcc2 * 0.32))) * 1.25));
var stemAtt: f32 = (1.0 / (0.32 + ((dStem * dStem) * 0.95)));
var innerFace: f32 = smoothstep((bs.ringR + 0.22), (bs.ringR - 0.16), length(p.xz));
var ringMod: f32 = mix(1.0, (0.22 + (0.95 * innerFace)), vs.dustFrac);
scatter = (scatter + (((((vec3f(2.25, 0.98, 0.26) * stemAtt) * stemShadow) * ringMod) * bs.stemBright) * L.blastLightScale));
var toCap: vec3f = (capLightPos - p);
var dCap: f32 = length(toCap);
var dirCap: vec3f = (toCap / max(dCap, 1e-4));
var capOcc: f32 = evalVolume((p + (dirCap * min(0.22, (dCap * 0.45)))), bs, true).density;
var capShadow: f32 = exp(((-capOcc) * 0.36));
var capAtt: f32 = (1.0 / (0.48 + ((dCap * dCap) * 1.15)));
var capDustMod: f32 = mix(1.0, 0.32, vs.dustFrac);
scatter = (scatter + (((((vec3f(1.85, 0.62, 0.12) * capAtt) * capShadow) * capDustMod) * bs.stemBright) * L.blastLightScale));
var emitMask: f32 = (smoothstep(0.14, 0.48, vs.temp) * (1.0 - (vs.smokeFrac * 0.68)));
var fireEmit: vec3f = (((blackbodyFire(vs.temp) * emitMask) * 1.35) * L.fireEmissionScale);
var S: vec3f = (((albedo * scatter) * (0.28 + (0.72 * vs.smokeFrac))) + fireEmit);
accum = (accum + ((T * S) * (1.0 - stepT)));
T = (T * stepT);
}
t = (t + dt);
}
}
}
if ((((hitDome && (!drewFrontShell)) && (tDome.x > 0.0)) && (tDomeFront < tGround))) {
var pShell: vec3f = (ro + (rd * tDomeFront));
var nShell: vec3f = normalize((pShell - bs.domeCenter));
var sh: vec4f = evalCondensationShell(pShell, nShell, rd, true, bs, L);
accum = (accum + (T * sh.xyz));
T = (T * (1.0 - sh.w));
}
if ((((hitDome && (!drewBackShell)) && (tDomeBack > 0.0)) && (tDomeBack < tGround))) {
var pShell: vec3f = (ro + (rd * tDomeBack));
var nShell: vec3f = normalize((pShell - bs.domeCenter));
var sh: vec4f = evalCondensationShell(pShell, nShell, rd, false, bs, L);
accum = (accum + (T * sh.xyz));
T = (T * (1.0 - sh.w));
}
var col: vec3f = (accum + (T * bgCol));
col = (col + (evalSparks(ro, rd, select(25.0, tGround, hitGround), bs, L) * (0.45 + (0.55 * T))));
var vig: f32 = (1.0 - (0.12 * dot(uv, uv)));
col = (col * vig);
col = acesFilmicSoft(max(col, vec3f(0.0)));
col = pow(col, vec3f((1.0 / 2.2)));
col = max(col, vec3f(0.024, 0.026, 0.034));
if ((u.light_mode == 1)) {
var g: f32 = dot(col, vec3f(0.2126, 0.7152, 0.0722));
col = vec3f(g);
}
fragColor = vec4f(col, 1.0);
}
return fragColor;
}
