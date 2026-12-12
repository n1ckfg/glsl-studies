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

fn noise2D(_arg_p: vec2f) -> f32 {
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
return mix(mix(nx00, nx10, u_.y), mix(nx01, nx11, u_.y), u_.z);
}

const ROT2: mat2x2f = mat2x2f(0.80, (-0.60), 0.60, 0.80);

fn fbm2(_arg_p: vec2f) -> f32 {
var p: vec2f = _arg_p;

var v: f32 = 0.0;
var a: f32 = 0.5;
for (var i: i32 = 0; (i < 4); i = i + 1) {
v = (v + (a * noise2D(p)));
p = (((ROT2 * p) * 2.07) + vec2f(17.1, 31.7));
a = (a * 0.5);
}
return v;
}

fn fbm3(_arg_p: vec3f) -> f32 {
var p: vec3f = _arg_p;

var v: f32 = 0.0;
var a: f32 = 0.5;
for (var i: i32 = 0; (i < 4); i = i + 1) {
v = (v + (a * noise3D(p)));
p = ((p * 2.06) + vec3f(13.7, 29.3, 19.1));
p = vec3f(((ROT2 * p.xz)).x, (p).y, ((ROT2 * p.xz)).y);
a = (a * 0.5);
}
return v;
}

fn fbm3Fast(_arg_p: vec3f) -> f32 {
var p: vec3f = _arg_p;

var v: f32 = 0.0;
var a: f32 = 0.5;
for (var i: i32 = 0; (i < 3); i = i + 1) {
v = (v + (a * noise3D(p)));
p = ((p * 2.11) + vec3f(11.3, 23.7, 17.9));
a = (a * 0.5);
}
return v;
}

fn ridged3(_arg_p: vec3f) -> f32 {
var p: vec3f = _arg_p;

var v: f32 = 0.0;
var a: f32 = 0.5;
for (var i: i32 = 0; (i < 4); i = i + 1) {
var n: f32 = (1.0 - abs(((noise3D(p) * 2.0) - 1.0)));
v = (v + ((a * n) * n));
p = ((p * 2.08) + vec3f(7.3, 19.1, 13.7));
p = vec3f(((ROT2 * p.xy)).x, ((ROT2 * p.xy)).y, (p).z);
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

fn sdTaperedCapsule(_arg_p: vec3f, _arg_a: vec3f, _arg_b: vec3f, _arg_ra: f32, _arg_rb: f32) -> f32 {
var p: vec3f = _arg_p;
var a: vec3f = _arg_a;
var b: vec3f = _arg_b;
var ra: f32 = _arg_ra;
var rb: f32 = _arg_rb;

var pa: vec3f = (p - a);
var ba: vec3f = (b - a);
var h: f32 = clamp((dot(pa, ba) / dot(ba, ba)), 0.0, 1.0);
return (length((pa - (ba * h))) - mix(ra, rb, h));
}

fn hgPhase(_arg_cosTheta: f32, _arg_g: f32) -> f32 {
var cosTheta: f32 = _arg_cosTheta;
var g: f32 = _arg_g;

var g2: f32 = (g * g);
return ((1.0 - g2) / ((4.0 * PI) * pow(max(((1.0 + g2) - ((2.0 * g) * cosTheta)), 0.001), 1.5)));
}

fn schlickFresnel(_arg_cosTheta: f32, _arg_f0: f32) -> f32 {
var cosTheta: f32 = _arg_cosTheta;
var f0: f32 = _arg_f0;

return (f0 + ((1.0 - f0) * pow(clamp((1.0 - cosTheta), 0.0, 1.0), 5.0)));
}

fn getSurge() -> f32 {
return ((0.94 + (0.11 * sin(((u.time * 1.45) - 0.15)))) + (0.08 * u.open));
}

fn getCorePos() -> vec3f {
var t: f32 = u.time;
return vec3f((0.02 * sin((t * 1.7))), (0.72 + (0.04 * sin(((t * 1.45) - 0.2)))), 0.06);
}

fn getFlashPos() -> vec3f {
var t: f32 = u.time;
return vec3f((0.38 + (0.03 * sin((t * 2.0)))), (1.98 + (0.06 * sin((t * 1.5)))), (-0.18));
}

fn getKeyLightDir() -> vec3f {
if ((u.light_mode == 2)) {
return normalize(vec3f((-0.92), 0.24, 0.30));
} else {
if ((u.light_mode == 3)) {
return normalize(vec3f(0.18, 0.50, (-0.84)));
} else {
if ((u.light_mode == 1)) {
return normalize(vec3f(0.55, 0.65, 0.52));
}
}
}
return normalize(vec3f(0.45, 0.60, (-0.66)));
}

fn getKeyLightColor() -> vec3f {
if ((u.light_mode == 1)) {
return vec3f(1.05);
}
if ((u.light_mode == 2)) {
return vec3f(1.30, 1.35, 1.45);
}
if ((u.light_mode == 3)) {
return vec3f(1.55, 1.75, 2.10);
}
return vec3f(0.95, 1.08, 1.28);
}

fn evalSky(_arg_rd: vec3f) -> vec3f {
var rd: vec3f = _arg_rd;

var elev: f32 = clamp(rd.y, (-0.15), 1.0);
var zenithCol: vec3f = vec3f(0.0007, 0.0012, 0.0022);
var horizonCol: vec3f = vec3f(0.0020, 0.0038, 0.0062);
if ((u.light_mode == 1)) {
zenithCol = vec3f(0.0035);
horizonCol = vec3f(0.0110);
} else {
if ((u.light_mode == 2)) {
zenithCol = vec3f(0.0010, 0.0016, 0.0026);
horizonCol = vec3f(0.0035, 0.0052, 0.0078);
} else {
if ((u.light_mode == 3)) {
zenithCol = vec3f(0.0010, 0.0020, 0.0040);
horizonCol = vec3f(0.0050, 0.0088, 0.0145);
}
}
}
var col: vec3f = mix(horizonCol, zenithCol, vec3f(pow(clamp((elev * 1.5), 0.0, 1.0), 0.72)));
if ((rd.y > (-0.02))) {
var cloudUV: vec2f = (rd.xz / (rd.y + 0.28));
cloudUV = (cloudUV + vec2f((u.time * 0.014), ((-u.time) * 0.008)));
var c1: f32 = fbm2(((cloudUV * 0.60) + vec2f(1.4, 2.1)));
var c2: f32 = fbm2(((cloudUV * 1.40) - vec2f((c1 * 0.85), 0.7)));
var cloud: f32 = smoothstep(0.34, 0.78, ((c1 * 0.65) + (c2 * 0.45)));
var rightBank: f32 = (smoothstep((-0.10), 0.58, rd.x) * smoothstep(0.06, 0.52, rd.y));
var cloudLit: vec3f = select(vec3f(0.016, 0.030, 0.044), vec3f(0.028), (u.light_mode == 1));
var cloudDark: vec3f = select(vec3f(0.0009, 0.0018, 0.0032), vec3f(0.004), (u.light_mode == 1));
col = mix(col, mix(cloudDark, cloudLit, vec3f(((rightBank * 0.88) + (0.12 * c2)))), vec3f(((cloud * 0.85) * smoothstep(0.0, 0.14, rd.y))));
var L: vec3f = getKeyLightDir();
var sunDot: f32 = max(dot(rd, L), 0.0);
var moonHalo: f32 = ((pow(sunDot, 16.0) * 0.055) + (pow(sunDot, 96.0) * 0.16));
if ((u.light_mode == 3)) {
moonHalo = ((pow(sunDot, 10.0) * 0.18) + (pow(sunDot, 56.0) * 0.65));
} else {
if ((u.light_mode == 1)) {
moonHalo = (moonHalo * 0.30);
}
}
col = (col + ((getKeyLightColor() * moonHalo) * (1.0 - (cloud * 0.55))));
}
if (((u.light_mode == 0) || (u.light_mode == 3))) {
var flashDir: vec3f = normalize((getFlashPos() - vec3f(0.0, 0.55, 5.2)));
var fd: f32 = max(dot(rd, flashDir), 0.0);
var warmGlow: f32 = ((pow(fd, 28.0) * 0.12) + (pow(fd, 120.0) * 0.18));
col = (col + ((vec3f(0.85, 0.68, 0.42) * warmGlow) * select(0.70, 0.35, (u.light_mode == 3))));
}
return col;
}

fn oceanWaveHeight(_arg_p: vec2f, foamMask: ptr<function, f32>) -> f32 {
var p: vec2f = _arg_p;

var t: f32 = (u.time * 1.25);
var h: f32 = 0.0;
var crest: f32 = 0.0;
var d1: vec2f = normalize(vec2f(0.84, 0.54));
var ph1: f32 = ((dot(p, d1) * 1.20) + (t * 1.10));
var w1: f32 = sin(ph1);
h = (h + ((0.14 * w1) + (0.045 * pow((0.5 + (0.5 * w1)), 3.0))));
crest = (crest + (pow((0.5 + (0.5 * w1)), 5.0) * 0.45));
var d2: vec2f = normalize(vec2f((-0.76), 0.65));
var ph2: f32 = ((dot(p, d2) * 1.85) - (t * 1.45));
var w2: f32 = sin(ph2);
h = (h + ((0.090 * w2) + (0.032 * pow((0.5 + (0.5 * w2)), 3.0))));
crest = (crest + (pow((0.5 + (0.5 * w2)), 5.0) * 0.40));
var d3: vec2f = normalize(vec2f(0.32, (-0.95)));
h = (h + (0.052 * sin(((dot(p, d3) * 2.80) + (t * 1.95)))));
var d4: vec2f = normalize(vec2f((-0.91), (-0.41)));
h = (h + (0.028 * sin(((dot(p, d4) * 4.40) - (t * 2.40)))));
var fgP: vec2f = (p - vec2f(1.25, 2.95));
var fgWave: f32 = exp(((-dot((fgP * vec2f(0.75, 1.35)), (fgP * vec2f(0.75, 1.35)))) * 0.55));
h = (h + ((0.21 * fgWave) * (0.78 + (0.22 * sin(((p.x * 3.2) + t))))));
crest = (crest + (fgWave * 0.15));
var lwP: vec2f = (p - vec2f((-2.25), 0.65));
var leftWave: f32 = exp(((-dot((lwP * vec2f(0.85, 1.4)), (lwP * vec2f(0.85, 1.4)))) * 0.65));
h = (h + (0.17 * leftWave));
var r: f32 = length(p);
h = (h + ((0.055 * sin(((r * 4.8) - (u.time * 3.8)))) * exp(((-r) * 0.40))));
var chop1: f32 = (fbm2(((p * 1.85) + vec2f((t * 0.35), ((-t) * 0.25)))) - 0.5);
var chop2: f32 = (fbm2(((p * 4.80) - vec2f((t * 0.65), (t * 0.45)))) - 0.5);
h = (h + ((chop1 * 0.11) + (chop2 * 0.035)));
var ang: f32 = atan2(p.y, p.x);
var flutes: f32 = ((0.06 * sin(((ang * 7.0) + (u.time * 0.8)))) + (0.04 * cos(((ang * 13.0) - (u.time * 1.2)))));
var rEff: f32 = max((r + (flutes * smoothstep(2.0, 0.7, r))), 0.001);
var skirt: f32 = ((0.58 * exp((((-rEff) * rEff) * 0.75))) * getSurge());
h = (h + skirt);
var foamN: f32 = fbm2(((p * 3.8) + vec2f(((-t) * 0.45), (t * 0.32))));
var crestFoam: f32 = (smoothstep(0.78, 0.98, (crest + (foamN * 0.38))) * smoothstep(0.42, 0.75, foamN));
var leftCrest: f32 = ((leftWave * smoothstep(0.45, 0.75, foamN)) * 0.85);
var collarStreaks: f32 = ((smoothstep(1.35, 0.78, r) * smoothstep(0.58, 0.86, foamN)) * 0.45);
(*foamMask) = clamp((((crestFoam * 0.65) + leftCrest) + collarStreaks), 0.0, 1.0);
return h;
}

fn oceanHeightSimple(_arg_p: vec2f) -> f32 {
var p: vec2f = _arg_p;

var dummy: f32;
return oceanWaveHeight(p, &dummy);
}

fn oceanNormal(_arg_p: vec2f) -> vec3f {
var p: vec2f = _arg_p;

var e: f32 = 0.020;
var hc: f32 = oceanHeightSimple(p);
var hx: f32 = oceanHeightSimple((p + vec2f(e, 0.0)));
var hz: f32 = oceanHeightSimple((p + vec2f(0.0, e)));
var N: vec3f = normalize(vec3f((hc - hx), e, (hc - hz)));
var t: f32 = (u.time * 1.4);
var r1: f32 = (noise2D(((p * 11.0) + vec2f(t, ((-t) * 0.7)))) - 0.5);
var r2: f32 = (noise2D(((p * 11.0) + vec2f((t + 3.1), (((-t) * 0.7) + 5.7)))) - 0.5);
N = normalize((N + (vec3f(r1, 0.0, r2) * 0.16)));
return N;
}

fn traceOcean(_arg_ro: vec3f, _arg_rd: vec3f, _arg_tMax: f32) -> f32 {
var ro: vec3f = _arg_ro;
var rd: vec3f = _arg_rd;
var tMax: f32 = _arg_tMax;

if (((rd.y > 0.08) && (ro.y > 1.25))) {
return (-1.0);
}
var t: f32 = 0.15;
var prevT: f32 = t;
for (var i: i32 = 0; (i < 68); i = i + 1) {
var p: vec3f = (ro + (rd * t));
var h: f32 = (p.y - oceanHeightSimple(p.xz));
if ((h < 0.0)) {
var a: f32 = prevT;
var b: f32 = t;
for (var j: i32 = 0; (j < 6); j = j + 1) {
var m: f32 = (0.5 * (a + b));
var pm: vec3f = (ro + (rd * m));
if (((pm.y - oceanHeightSimple(pm.xz)) < 0.0)) {
b = m;
} else {
a = m;
}
}
return (0.5 * (a + b));
}
prevT = t;
var stepSz: f32 = max(0.038, ((h * 0.38) + (t * 0.020)));
t = (t + stepSz);
if ((t > tMax)) {
break;
}
}
return (-1.0);
}

fn sdWaterColumn(_arg_p: vec3f) -> f32 {
var p: vec3f = _arg_p;

var surge: f32 = getSurge();
var t: f32 = u.time;
var y: f32 = clamp(p.y, (-0.1), 2.2);
var baseFlare: f32 = (0.78 * exp(((-max(y, 0.0)) * 2.55)));
var topFlare: f32 = (0.34 * pow(max((y - 0.65), 0.0), 1.55));
var profileR: f32 = (((0.74 + baseFlare) + topFlare) * (0.94 + (0.06 * surge)));
var ang: f32 = atan2(p.z, p.x);
var flutes: f32 = (((0.085 * sin((((ang * 5.0) + (y * 1.2)) - (t * 0.9)))) + (0.055 * cos((((ang * 9.0) - (y * 2.4)) + (t * 1.5))))) + (0.032 * sin((((ang * 15.0) + (y * 3.8)) - (t * 2.1)))));
var advP: vec3f = (p - vec3f(0.0, (t * 1.15), 0.0));
var turb: f32 = (((fbm3Fast((advP * 2.4)) - 0.5) * 0.28) + ((ridged3((advP * 3.6)) - 0.5) * 0.14));
var r: f32 = length(p.xz);
var dSides: f32 = (r - ((profileR + flutes) + turb));
var crownRimH: f32 = ((((1.42 + (0.38 * sin(((ang * 3.0) + 0.6)))) + (0.22 * cos(((ang * 7.0) - 0.8)))) + (turb * 1.15)) * surge);
var frontDip: f32 = ((0.28 * smoothstep((-0.2), 0.8, p.z)) * exp((((-p.x) * p.x) * 1.6)));
var dTop: f32 = (p.y - (crownRimH - frontDip));
var d: f32 = (-smin((-dSides), (-dTop), 0.26));
d = max(d, ((-p.y) - 0.18));
return (d * 0.68);
}

fn calcColumnNormal(_arg_p: vec3f) -> vec3f {
var p: vec3f = _arg_p;

var e: vec2f = vec2f(0.012, 0.0);
var N: vec3f = normalize(vec3f((sdWaterColumn((p + e.xyy)) - sdWaterColumn((p - e.xyy))), (sdWaterColumn((p + e.yxy)) - sdWaterColumn((p - e.yxy))), (sdWaterColumn((p + e.yyx)) - sdWaterColumn((p - e.yyx)))));
var adv: vec3f = ((p * 5.8) - vec3f(0.0, (u.time * 2.2), 0.0));
var nx: f32 = (noise3D((adv + vec3f(0.2, 0.0, 0.0))) - noise3D((adv - vec3f(0.2, 0.0, 0.0))));
var ny: f32 = (noise3D((adv + vec3f(0.0, 0.2, 0.0))) - noise3D((adv - vec3f(0.0, 0.2, 0.0))));
var nz: f32 = (noise3D((adv + vec3f(0.0, 0.0, 0.2))) - noise3D((adv - vec3f(0.0, 0.0, 0.2))));
return normalize((N + (vec3f(nx, ny, nz) * 0.28)));
}

fn traceWaterColumn(_arg_ro: vec3f, _arg_rd: vec3f, _arg_tMax: f32) -> f32 {
var ro: vec3f = _arg_ro;
var rd: vec3f = _arg_rd;
var tMax: f32 = _arg_tMax;

var oc: vec3f = (ro - vec3f(0.0, 0.90, 0.0));
var b: f32 = dot(oc, rd);
var c: f32 = (dot(oc, oc) - (2.05 * 2.05));
var h: f32 = ((b * b) - c);
if ((h < 0.0)) {
return (-1.0);
}
h = sqrt(h);
var tStart: f32 = max(0.05, ((-b) - h));
var tEnd: f32 = min(tMax, ((-b) + h));
if ((tStart >= tEnd)) {
return (-1.0);
}
var t: f32 = tStart;
for (var i: i32 = 0; (i < 56); i = i + 1) {
var p: vec3f = (ro + (rd * t));
var d: f32 = sdWaterColumn(p);
if ((d < 0.005)) {
return t;
}
t = (t + max(d, 0.016));
if ((t > tEnd)) {
break;
}
}
return (-1.0);
}

fn sdBubbleCluster(_arg_p: vec3f, bCenter: ptr<function, vec3f>, bRad: ptr<function, f32>, bLayer: ptr<function, f32>) -> f32 {
var p: vec3f = _arg_p;

var t: f32 = u.time;
var rise: f32 = (0.045 * sin((t * 1.6)));
var bestD: f32 = 1e5;
(*bCenter) = vec3f(0.0);
(*bRad) = 0.1;
(*bLayer) = 0.0;
var bubbles: array<vec4f, 22>;
bubbles[0] = vec4f((-0.08), (0.79 + rise), 0.54, 0.148);
bubbles[1] = vec4f(0.14, (0.64 + (rise * 0.85)), 0.58, 0.125);
bubbles[2] = vec4f(0.00, (0.54 + (rise * 1.05)), 0.60, 0.095);
bubbles[3] = vec4f((-0.18), (0.56 + (rise * 0.90)), 0.53, 0.088);
bubbles[4] = vec4f(0.28, (0.63 + (rise * 0.75)), 0.52, 0.082);
bubbles[5] = vec4f((-0.27), (0.73 + (rise * 1.15)), 0.45, 0.078);
bubbles[6] = vec4f(0.09, (0.87 + (rise * 1.25)), 0.49, 0.072);
bubbles[7] = vec4f(0.25, (0.78 + (rise * 1.00)), 0.47, 0.066);
bubbles[8] = vec4f(0.84, (1.02 + (rise * 0.90)), 0.18, 0.132);
bubbles[9] = vec4f((-0.12), (0.98 + (rise * 1.35)), 0.42, 0.056);
bubbles[10] = vec4f(0.39, (0.72 + (rise * 1.10)), 0.40, 0.054);
bubbles[11] = vec4f((-0.36), (0.62 + (rise * 0.80)), 0.38, 0.056);
bubbles[12] = vec4f(0.06, (0.44 + (rise * 0.65)), 0.58, 0.048);
bubbles[13] = vec4f((-0.04), (0.66 + (rise * 1.00)), 0.64, 0.042);
bubbles[14] = vec4f(0.46, (0.89 + (rise * 1.20)), 0.34, 0.048);
bubbles[15] = vec4f((-0.24), (0.89 + (rise * 1.30)), 0.42, 0.046);
bubbles[16] = vec4f(0.19, (0.50 + (rise * 0.95)), 0.62, 0.036);
bubbles[17] = vec4f((-0.14), (0.47 + (rise * 0.75)), 0.57, 0.034);
bubbles[18] = vec4f(0.33, (0.55 + (rise * 0.85)), 0.50, 0.038);
bubbles[19] = vec4f((-0.32), (0.82 + (rise * 1.15)), 0.40, 0.035);
bubbles[20] = vec4f(0.02, (0.95 + (rise * 1.40)), 0.46, 0.034);
bubbles[21] = vec4f(0.54, (0.79 + (rise * 1.05)), 0.28, 0.042);
for (var i: i32 = 0; (i < 22); i = i + 1) {
var c: vec3f = bubbles[i].xyz;
var fi: f32 = f32(i);
c = vec3f((c.x + (0.012 * sin(((t * 2.0) + (fi * 1.7))))), (c).y, (c).z);
c = vec3f((c).x, (c.y + (0.020 * sin(((t * 1.7) + (fi * 2.3))))), (c).z);
var r: f32 = (bubbles[i].w * (0.97 + (0.05 * sin(((t * 2.3) + fi)))));
var wobble: f32 = (0.004 * sin((((p.x * 24.0) + (p.y * 19.0)) + fi)));
var d: f32 = ((length((p - c)) - r) + wobble);
if ((d < bestD)) {
bestD = d;
(*bCenter) = c;
(*bRad) = r;
(*bLayer) = (fi / 22.0);
}
}
return bestD;
}

fn traceBubbles(_arg_ro: vec3f, _arg_rd: vec3f, _arg_tMax: f32, bCenter: ptr<function, vec3f>, bRad: ptr<function, f32>, bLayer: ptr<function, f32>) -> f32 {
var ro: vec3f = _arg_ro;
var rd: vec3f = _arg_rd;
var tMax: f32 = _arg_tMax;

(*bCenter) = vec3f(0.0);
(*bRad) = 0.1;
(*bLayer) = 0.0;
var oc: vec3f = (ro - vec3f(0.10, 0.76, 0.40));
var b: f32 = dot(oc, rd);
var c: f32 = (dot(oc, oc) - (1.25 * 1.25));
var h: f32 = ((b * b) - c);
if ((h < 0.0)) {
return (-1.0);
}
h = sqrt(h);
var tStart: f32 = max(0.05, ((-b) - h));
var tEnd: f32 = min(tMax, ((-b) + h));
if ((tStart >= tEnd)) {
return (-1.0);
}
var t: f32 = tStart;
for (var i: i32 = 0; (i < 44); i = i + 1) {
var p: vec3f = (ro + (rd * t));
var d: f32 = sdBubbleCluster(p, bCenter, bRad, bLayer);
if ((d < 0.0025)) {
return t;
}
t = (t + max(d, 0.010));
if ((t > tEnd)) {
break;
}
}
return (-1.0);
}

fn samplePlumeDensity(_arg_p: vec3f, foamRidge: ptr<function, f32>) -> f32 {
var p: vec3f = _arg_p;

var surge: f32 = getSurge();
var t: f32 = u.time;
if ((((p.y < 0.65) || (p.y > 3.80)) || (length(p.xz) > 2.45))) {
(*foamRidge) = 0.0;
return 0.0;
}
var radial: vec3f = vec3f(p.x, 0.0, p.z);
var radLen: f32 = (length(radial) + 1e-4);
var advP: vec3f = ((p - vec3f(0.0, (t * 1.20), 0.0)) - ((radial / radLen) * ((t * 0.28) * smoothstep(0.9, 2.6, p.y))));
var warp: vec3f = (vec3f(fbm3Fast(((advP * 1.55) + vec3f(0.0, 2.3, 1.1))), fbm3Fast(((advP * 1.55) + vec3f(4.7, 0.8, 3.2))), fbm3Fast(((advP * 1.55) + vec3f(2.1, 5.4, 0.5)))) - 0.5);
var q: vec3f = (p + (warp * 0.44));
var dSpire1: f32 = sdTaperedCapsule(q, vec3f((-0.10), 1.38, (-0.02)), vec3f((-0.08), (3.32 * surge), (-0.06)), 0.54, 0.08);
var dSpire2: f32 = sdTaperedCapsule(q, vec3f((-0.18), 2.05, 0.02), vec3f((-0.48), (2.98 * surge), 0.05), 0.34, 0.09);
var dCoreCloud: f32 = sdTaperedCapsule(q, vec3f(0.26, 1.50, (-0.05)), vec3f(0.36, (2.42 * surge), (-0.10)), 0.52, 0.22);
var dLeftArc1: f32 = sdTaperedCapsule(q, vec3f((-0.42), 1.48, 0.04), vec3f(((-1.35) * surge), (2.12 * surge), 0.10), 0.44, 0.14);
var dLeftArc2: f32 = sdTaperedCapsule(q, vec3f(((-1.18) * surge), (2.05 * surge), 0.08), vec3f(((-1.72) * surge), (2.68 * surge), 0.12), 0.22, 0.06);
var dLeftCurtain: f32 = sdTaperedCapsule(q, vec3f((-0.68), 1.25, 0.06), vec3f((-1.26), 1.68, 0.14), 0.34, 0.14);
var dRightWing1: f32 = sdTaperedCapsule(q, vec3f(0.46, 1.42, 0.02), vec3f((1.22 * surge), (2.05 * surge), 0.06), 0.46, 0.18);
var dRightWing2: f32 = sdTaperedCapsule(q, vec3f((1.02 * surge), (1.92 * surge), 0.05), vec3f((1.56 * surge), (2.34 * surge), 0.08), 0.24, 0.08);
var dCollarL: f32 = sdTaperedCapsule(q, vec3f((-0.68), 1.08, 0.02), vec3f((-0.45), 1.62, 0.02), 0.38, 0.34);
var dCollarR: f32 = sdTaperedCapsule(q, vec3f(0.68, 1.08, 0.02), vec3f(0.48, 1.62, 0.02), 0.38, 0.34);
var dCollarB: f32 = sdTaperedCapsule(q, vec3f(0.00, 1.25, (-0.22)), vec3f(0.00, 1.75, (-0.15)), 0.68, 0.56);
var d: f32 = smin(dSpire1, dSpire2, 0.20);
d = smin(d, dCoreCloud, 0.22);
d = smin(d, dLeftArc1, 0.22);
d = smin(d, dLeftArc2, 0.14);
d = smin(d, dLeftCurtain, 0.18);
d = smin(d, dRightWing1, 0.22);
d = smin(d, dRightWing2, 0.15);
d = smin(d, dCollarL, 0.20);
d = smin(d, dCollarR, 0.20);
d = smin(d, dCollarB, 0.22);
var cavityClear: f32 = (length(((p - vec3f(0.02, 0.80, 0.48)) * vec3f(1.05, 1.12, 0.90))) - 0.78);
d = max(d, (-cavityClear));
var billow: f32 = fbm3((advP * 2.55));
var ridge: f32 = ridged3(((advP * 4.40) + vec3f(1.9, ((-t) * 1.3), 3.1)));
var fine: f32 = noise3D(((advP * 9.50) - vec3f(0.0, (t * 2.2), 0.0)));
var shapeMask: f32 = smoothstep(0.18, (-0.22), d);
var carved: f32 = ((((shapeMask * 1.42) - ((1.0 - billow) * 0.58)) - ((1.0 - ridge) * 0.36)) - ((1.0 - fine) * 0.14));
var solidFoam: f32 = smoothstep(0.10, 0.34, carved);
var lacyMist: f32 = (smoothstep((-0.08), 0.24, carved) * 0.22);
(*foamRidge) = clamp(((ridge * 0.7) + (fine * 0.3)), 0.0, 1.0);
return clamp((solidFoam + lacyMist), 0.0, 1.0);
}

fn samplePlumeShadow(_arg_p: vec3f) -> f32 {
var p: vec3f = _arg_p;

var dummy: f32;
return samplePlumeDensity(p, &dummy);
}

fn shadeOcean(_arg_p: vec3f, _arg_N: vec3f, _arg_V: vec3f, _arg_foamMask: f32) -> vec3f {
var p: vec3f = _arg_p;
var N: vec3f = _arg_N;
var V: vec3f = _arg_V;
var foamMask: f32 = _arg_foamMask;

var L: vec3f = getKeyLightDir();
var keyCol: vec3f = getKeyLightColor();
var corePos: vec3f = getCorePos();
var NdotV: f32 = max(dot(N, V), 0.001);
var fres: f32 = schlickFresnel(NdotV, 0.02);
var R: vec3f = reflect((-V), N);
R = vec3f((R).x, max(R.y, 0.015), (R).z);
var skyRefl: vec3f = evalSky(R);
var deepWater: vec3f = select(vec3f(0.0008, 0.0028, 0.0044), vec3f(0.009), (u.light_mode == 1));
var tealBase: vec3f = select(vec3f(0.003, 0.026, 0.032), vec3f(0.024), (u.light_mode == 1));
var toCore: vec3f = (corePos - p);
var dCore: f32 = length(toCore);
var Lcore: vec3f = (toCore / max(dCore, 0.001));
var glowScale: f32 = select(select(1.0, 0.42, (u.light_mode == 2)), 0.12, (u.light_mode == 1));
var cyanCol: vec3f = select(vec3f(0.02, 0.82, 0.78), vec3f(0.55), (u.light_mode == 1));
var Hcore: vec3f = normalize((Lcore + V));
var specCore: f32 = ((pow(max(dot(N, Hcore), 0.0), 42.0) * 1.15) + (pow(max(dot(N, Hcore), 0.0), 10.0) * 0.22));
var coreAtten: f32 = (1.0 / (1.0 + ((0.48 * dCore) * dCore)));
var corridor: f32 = (exp((((-p.x) * p.x) * 0.85)) * smoothstep((-0.3), 0.9, p.z));
var cyanRefl: vec3f = (((cyanCol * ((specCore * 0.78) + (0.07 * corridor))) * coreAtten) * glowScale);
var skirtProx: f32 = exp(((-length(p.xz)) * 1.25));
var waterBody: vec3f = (mix(deepWater, tealBase, vec3f(skirtProx)) + (((cyanCol * 0.12) * exp(((-dCore) * 1.45))) * glowScale));
var Hkey: vec3f = normalize((L + V));
var specSharp: f32 = (pow(max(dot(N, Hkey), 0.0), 220.0) * 2.6);
var specMed: f32 = (pow(max(dot(N, Hkey), 0.0), 36.0) * 0.18);
var rightSheen: f32 = (((smoothstep(0.20, 1.05, p.x) * exp(((-abs((length(p.xz) - 1.05))) * 2.4))) * pow((1.0 - NdotV), 2.4)) * (0.55 + (0.45 * max(dot(N, Hkey), 0.0))));
var keySpec: vec3f = (keyCol * ((specSharp + specMed) + (rightSheen * select(0.72, 0.45, (u.light_mode == 1)))));
var NdotL: f32 = max(dot(N, L), 0.0);
var diffWater: vec3f = (waterBody * (0.40 + ((0.75 * NdotL) * keyCol)));
var col: vec3f = mix(diffWater, (skyRefl * 1.45), vec3f(clamp(((fres * 0.88) + 0.04), 0.0, 0.92)));
col = (col + (keySpec + cyanRefl));
if ((foamMask > 0.01)) {
var foamAlbedo: vec3f = select(vec3f(0.34, 0.44, 0.52), vec3f(0.32), (u.light_mode == 1));
var foamLit: vec3f = ((foamAlbedo * (0.22 + ((0.95 * NdotL) * keyCol))) + (((cyanCol * 0.14) * coreAtten) * glowScale));
col = mix(col, foamLit, vec3f((foamMask * 0.72)));
}
var dist: f32 = length(p);
var fog: f32 = (1.0 - exp(((-max((dist - 5.2), 0.0)) * 0.085)));
var fogCol: vec3f = evalSky(normalize(vec3f((-V.x), 0.02, (-V.z))));
col = mix(col, fogCol, vec3f(clamp(fog, 0.0, 0.90)));
return col;
}

fn shadeWaterColumn(_arg_p: vec3f, _arg_N: vec3f, _arg_V: vec3f) -> vec3f {
var p: vec3f = _arg_p;
var N: vec3f = _arg_N;
var V: vec3f = _arg_V;

var L: vec3f = getKeyLightDir();
var keyCol: vec3f = getKeyLightColor();
var corePos: vec3f = getCorePos();
var glowScale: f32 = select(select(1.0, 0.42, (u.light_mode == 2)), 0.12, (u.light_mode == 1));
var NdotV: f32 = max(dot(N, V), 0.001);
var fres: f32 = schlickFresnel(NdotV, 0.03);
var toCore: vec3f = (corePos - p);
var dCore: f32 = length(toCore);
var Lcore: vec3f = (toCore / max(dCore, 0.001));
var radialCore: f32 = exp((((-dCore) * dCore) * 3.4));
var frontWindow: f32 = smoothstep((-0.35), 0.55, p.z);
var thickness: f32 = (0.45 + (1.45 * (1.0 - radialCore)));
var absorb: vec3f = select(exp(((-thickness) * vec3f(2.8, 0.52, 0.45))), vec3f(exp(((-thickness) * 1.15))), (u.light_mode == 1));
var cyanCore: vec3f = select(vec3f(0.05, 1.08, 0.96), vec3f(0.55), (u.light_mode == 1));
var hg: f32 = hgPhase(dot((-V), Lcore), 0.58);
var subsurface: vec3f = (((cyanCore * absorb) * ((radialCore * (1.85 + (1.10 * frontWindow))) + ((0.45 * hg) * exp(((-dCore) * 1.35))))) * glowScale);
var darkSea: vec3f = select(vec3f(0.003, 0.022, 0.028), vec3f(0.018), (u.light_mode == 1));
var NdotL: f32 = max(dot(N, L), 0.0);
var litBody: vec3f = ((darkSea * (0.35 + ((0.95 * NdotL) * keyCol))) + subsurface);
var R: vec3f = reflect((-V), N);
var skyRefl: vec3f = evalSky(R);
var H: vec3f = normalize((L + V));
var spec: f32 = ((pow(max(dot(N, H), 0.0), 128.0) * 1.85) + (pow(max(dot(N, H), 0.0), 22.0) * 0.16));
var advP: vec3f = ((p * 4.2) - vec3f(0.0, (u.time * 1.8), 0.0));
var lace: f32 = ridged3(advP);
var upperFoam: f32 = (smoothstep(0.95, 1.52, p.y) * smoothstep(0.42, 0.76, lace));
var flankSpray: f32 = (((smoothstep(0.52, 0.85, abs(p.x)) * smoothstep(0.50, 0.82, lace)) * smoothstep(0.35, 1.10, p.y)) * 0.65);
var foamAmt: f32 = clamp((upperFoam + flankSpray), 0.0, 1.0);
var foamCol: vec3f = ((select(vec3f(0.62, 0.74, 0.84), vec3f(0.55), (u.light_mode == 1)) * (0.24 + ((0.95 * NdotL) * keyCol))) + (((cyanCore * 0.28) * radialCore) * glowScale));
var col: vec3f = mix(litBody, ((skyRefl * 1.40) + (keyCol * 0.12)), vec3f((fres * 0.72)));
col = (col + (keyCol * spec));
if ((u.light_mode == 3)) {
col = (col + ((keyCol * pow((1.0 - NdotV), 3.2)) * 0.85));
}
col = mix(col, foamCol, vec3f((foamAmt * 0.78)));
return col;
}

fn shadeBubble(_arg_p: vec3f, _arg_bCenter: vec3f, _arg_bRad: f32, _arg_bLayer: f32, _arg_V: vec3f, _arg_bgCol: vec3f) -> vec3f {
var p: vec3f = _arg_p;
var bCenter: vec3f = _arg_bCenter;
var bRad: f32 = _arg_bRad;
var bLayer: f32 = _arg_bLayer;
var V: vec3f = _arg_V;
var bgCol: vec3f = _arg_bgCol;

var N: vec3f = normalize((p - bCenter));
var L: vec3f = getKeyLightDir();
var keyCol: vec3f = getKeyLightColor();
var corePos: vec3f = getCorePos();
var glowScale: f32 = select(select(1.0, 0.48, (u.light_mode == 2)), 0.14, (u.light_mode == 1));
var NdotV: f32 = max(dot(N, V), 0.001);
var fres: f32 = schlickFresnel(NdotV, 0.05);
var toCore: vec3f = (corePos - p);
var dCore: f32 = length(toCore);
var Lcore: vec3f = (toCore / max(dCore, 0.001));
var cyanGlow: vec3f = select(vec3f(0.10, 1.05, 0.96), vec3f(0.75), (u.light_mode == 1));
var coreProx: f32 = exp((((-dCore) * dCore) * 2.8));
var darkRefract: vec3f = select(vec3f(0.008, 0.075, 0.088), vec3f(0.035), (u.light_mode == 1));
var tirRing: f32 = (smoothstep(0.62, 0.24, NdotV) * smoothstep(0.06, 0.24, NdotV));
var coreAlign: f32 = max(dot((-N), Lcore), 0.0);
var caustic: f32 = ((pow(NdotV, 1.2) * (0.35 + (0.85 * coreAlign))) * (0.45 + (0.95 * coreProx)));
var interior: vec3f = mix(darkRefract, (bgCol * 0.72), vec3f(0.45));
interior = mix(interior, ((cyanGlow * (0.75 + (0.95 * coreProx))) * glowScale), vec3f(clamp((caustic * 0.72), 0.0, 0.85)));
interior = (interior * (1.0 - (0.72 * tirRing)));
var Hkey: vec3f = normalize((L + V));
var spec1: f32 = (pow(max(dot(N, Hkey), 0.0), 180.0) * 2.8);
var Lglint: vec3f = normalize(vec3f((-0.45), 0.72, 0.52));
var Hglint: vec3f = normalize((Lglint + V));
var spec2: f32 = (pow(max(dot(N, Hglint), 0.0), 120.0) * 1.45);
var sharpRim: f32 = pow((1.0 - NdotV), 3.6);
var rimCol: vec3f = mix(((cyanGlow * glowScale) * 1.05), (keyCol * 1.45), vec3f(0.52));
var col: vec3f = mix(interior, rimCol, vec3f(clamp(((fres * 1.35) + (sharpRim * 0.45)), 0.0, 0.94)));
col = (col + (keyCol * (spec1 + (spec2 * 0.65))));
return col;
}

fn marchVolumetricPlume(_arg_ro: vec3f, _arg_rd: vec3f, _arg_tMax: f32, _arg_jitter: f32, volLight: ptr<function, vec3f>, transmittance: ptr<function, f32>) {
var ro: vec3f = _arg_ro;
var rd: vec3f = _arg_rd;
var tMax: f32 = _arg_tMax;
var jitter: f32 = _arg_jitter;

(*volLight) = vec3f(0.0);
(*transmittance) = 1.0;
var bCenter: vec3f = vec3f(0.0, 1.98, 0.0);
var oc: vec3f = (ro - bCenter);
var b: f32 = dot(oc, rd);
var c: f32 = (dot(oc, oc) - (2.55 * 2.55));
var h: f32 = ((b * b) - c);
if ((h < 0.0)) {
return;
}
h = sqrt(h);
var tStart: f32 = max(0.08, ((-b) - h));
var tEnd: f32 = min(tMax, ((-b) + h));
if ((tStart >= tEnd)) {
return;
}
let STEPS: i32 = 60;
var dt: f32 = ((tEnd - tStart) / f32(STEPS));
var t: f32 = (tStart + (dt * jitter));
var Lkey: vec3f = getKeyLightDir();
var keyCol: vec3f = getKeyLightColor();
var corePos: vec3f = getCorePos();
var flashPos: vec3f = getFlashPos();
var glowScale: f32 = select(select(1.0, 0.40, (u.light_mode == 2)), 0.10, (u.light_mode == 1));
var flashScale: f32 = select(select(select(1.0, 0.55, (u.light_mode == 3)), 0.25, (u.light_mode == 2)), 0.08, (u.light_mode == 1));
var cyanLight: vec3f = select(vec3f(0.04, 0.95, 0.88), vec3f(0.60), (u.light_mode == 1));
var flashLight: vec3f = select(vec3f(1.65, 1.30, 0.82), vec3f(0.85), (u.light_mode == 1));
var cosKey: f32 = dot(rd, Lkey);
var phaseKey: f32 = mix(hgPhase(cosKey, 0.62), hgPhase(cosKey, (-0.18)), 0.30);
if ((u.light_mode == 3)) {
phaseKey = ((hgPhase(cosKey, 0.76) * 1.55) + 0.06);
}
var ambTop: vec3f = select(vec3f(0.032, 0.052, 0.082), vec3f(0.065), (u.light_mode == 1));
var ambBot: vec3f = select(vec3f(0.008, 0.018, 0.030), vec3f(0.018), (u.light_mode == 1));
for (var i: i32 = 0; (i < STEPS); i = i + 1) {
if (((*transmittance) < 0.012)) {
break;
}
var p: vec3f = (ro + (rd * t));
var foamRidge: f32;
var dens: f32 = samplePlumeDensity(p, &foamRidge);
if ((dens > 0.005)) {
var shOpt: f32 = 0.0;
shOpt = (shOpt + (samplePlumeShadow((p + (Lkey * 0.14))) * 0.25));
shOpt = (shOpt + (samplePlumeShadow((p + (Lkey * 0.34))) * 0.38));
shOpt = (shOpt + (samplePlumeShadow((p + (Lkey * 0.64))) * 0.45));
shOpt = (shOpt + (samplePlumeShadow((p + (Lkey * 1.05))) * 0.50));
var keyShadow: f32 = exp(((-shOpt) * 3.4));
var powder: f32 = (1.0 - (0.65 * exp(((-dens) * 5.2))));
var lightKey: vec3f = (((keyCol * keyShadow) * (0.32 + (3.4 * phaseKey))) * powder);
var toFlash: vec3f = (flashPos - p);
var dFlash: f32 = length(toFlash);
var flashAtten: f32 = (exp((((-dFlash) * dFlash) * 2.15)) / (0.28 + ((0.65 * dFlash) * dFlash)));
var lightFlash: vec3f = (((flashLight * flashAtten) * 1.75) * flashScale);
var toCore: vec3f = (corePos - p);
var dCore: f32 = length(toCore);
var coreAtten: f32 = (exp(((-dCore) * 1.45)) / (0.35 + ((0.75 * dCore) * dCore)));
var underside: f32 = smoothstep(2.25, 0.90, p.y);
var lightCyan: vec3f = ((((cyanLight * coreAtten) * underside) * 1.55) * glowScale);
var hGrad: f32 = clamp(((p.y - 0.8) / 2.6), 0.0, 1.0);
var lightAmb: vec3f = (mix(ambBot, ambTop, vec3f(hGrad)) * (0.55 + (0.75 * foamRidge)));
var albedo: vec3f = select(mix(vec3f(0.58, 0.68, 0.78), vec3f(0.92, 0.96, 1.00), vec3f(foamRidge)), vec3f(mix(0.62, 0.92, foamRidge)), (u.light_mode == 1));
var stepCol: vec3f = (albedo * (((lightKey + lightFlash) + lightCyan) + lightAmb));
var sigma: f32 = (dens * 12.5);
var alpha: f32 = (1.0 - exp(((-sigma) * dt)));
(*volLight) = ((*volLight) + (((*transmittance) * stepCol) * alpha));
(*transmittance) = ((*transmittance) * (1.0 - alpha));
}
t = (t + dt);
}
}

fn evalSplashDropletsAndSparks(_arg_ro: vec3f, _arg_rd: vec3f, _arg_tLimit: f32) -> vec3f {
var ro: vec3f = _arg_ro;
var rd: vec3f = _arg_rd;
var tLimit: f32 = _arg_tLimit;

var acc: vec3f = vec3f(0.0);
var t: f32 = u.time;
var surge: f32 = getSurge();
var glowScale: f32 = select(1.0, 0.12, (u.light_mode == 1));
var tHit: f32 = ((0.04 - ro.z) / rd.z);
if (((tHit <= 0.1) || (tHit >= tLimit))) {
return acc;
}
var p: vec3f = (ro + (rd * tHit));
if ((((p.y < 0.45) || (p.y > 4.0)) || (abs(p.x) > 2.8))) {
return acc;
}
var origin: vec2f = vec2f((-0.04), 1.55);
var rel: vec2f = (p.xy - origin);
var r: f32 = length(rel);
var ang: f32 = atan2(rel.y, rel.x);
var lobeL: f32 = exp(((-pow((ang - 2.38), 2.0)) * 5.5));
var lobeC: f32 = exp(((-pow((ang - 1.62), 2.0)) * 6.0));
var lobeR: f32 = exp(((-pow((ang - 0.68), 2.0)) * 5.5));
var lobeBase: f32 = ((exp(((-pow((p.y - 1.15), 2.0)) * 3.5)) * smoothstep(0.65, 1.25, abs(p.x))) * smoothstep(1.85, 1.15, abs(p.x)));
var angularMask: f32 = clamp((((lobeL + lobeC) + lobeR) + lobeBase), 0.0, 1.0);
var radialMask: f32 = (smoothstep(0.55, 1.05, r) * smoothstep((2.25 * surge), 1.15, r));
var clusterMask: f32 = (angularMask * radialMask);
if ((clusterMask > 0.01)) {
var dir: vec2f = (rel / max(r, 0.001));
var polar: vec2f = vec2f((ang * 14.0), ((r * 11.0) - (t * 2.4)));
var cell: vec2f = floor(polar);
var f: vec2f = fract(polar);
var rnd: f32 = hash12((cell + 17.3));
if ((rnd > 0.62)) {
var ctr: vec2f = ((vec2f(hash12((cell + 41.1)), hash12((cell + 83.7))) * 0.55) + 0.22);
var dv: vec2f = (f - ctr);
var dist: f32 = length(vec2f((dv.x * 1.6), (dv.y * 0.55)));
var sz: f32 = mix(0.035, 0.095, hash12((cell + 11.9)));
var drop: f32 = smoothstep(sz, (sz * 0.18), dist);
var dropCol: vec3f = select(mix(vec3f(0.55, 0.70, 0.84), vec3f(0.95, 0.98, 1.05), vec3f(hash12((cell + 3.7)))), vec3f(0.65), (u.light_mode == 1));
if ((u.light_mode != 1)) {
var lowCyan: f32 = (smoothstep(1.55, 0.85, p.y) * glowScale);
dropCol = mix(dropCol, vec3f(0.18, 0.95, 0.90), vec3f((lowCyan * 0.65)));
}
acc = (acc + (((dropCol * drop) * clusterMask) * 0.95));
}
}
if ((u.light_mode != 2)) {
var sparkScale: f32 = select(1.0, 0.18, (u.light_mode == 1));
for (var i: i32 = 0; (i < 10); i = i + 1) {
var fi: f32 = f32(i);
var phase: f32 = fract((hash11(((fi * 13.7) + 1.3)) + (t * (0.30 + (0.12 * hash11((fi * 7.1)))))));
var startPos: vec2f = vec2f((0.12 + (0.42 * hash11((fi * 3.1)))), (2.10 + (0.30 * hash11((fi * 5.7)))));
var vel: vec2f = vec2f((0.24 * (hash11((fi * 11.3)) - 0.30)), (1.35 + (0.55 * hash11((fi * 17.9)))));
var sp: vec2f = ((startPos + (vel * phase)) - vec2f(0.0, ((0.38 * phase) * phase)));
var d: vec2f = (p.xy - sp);
var vDir: vec2f = normalize((vel - vec2f(0.0, (0.76 * phase))));
var along: f32 = dot(d, vDir);
var perp: f32 = dot(d, vec2f((-vDir.y), vDir.x));
var streak: f32 = length(vec2f((along * 0.25), (perp * 1.65)));
var fade: f32 = (smoothstep(0.0, 0.14, phase) * smoothstep(1.0, 0.32, phase));
var spark: f32 = (exp(((-streak) * 115.0)) * fade);
var sparkCol: vec3f = select(vec3f(2.3, 1.55, 0.58), vec3f(0.95), (u.light_mode == 1));
acc = (acc + ((sparkCol * spark) * sparkScale));
}
}
return acc;
}

fn getCamera(_arg_uv: vec2f, ro: ptr<function, vec3f>, rd: ptr<function, vec3f>) {
var uv: vec2f = _arg_uv;

if ((u.cam_mode == 1)) {
(*ro) = vec3f(0.10, 0.80, 2.28);
var ta: vec3f = vec3f(0.03, 0.78, 0.18);
var fwd: vec3f = normalize((ta - (*ro)));
var right: vec3f = normalize(cross(fwd, vec3f(0.0, 1.0, 0.0)));
var up: vec3f = cross(right, fwd);
(*rd) = normalize((((fwd * 2.05) + (uv.x * right)) + (uv.y * up)));
} else {
(*ro) = vec3f(0.04, 0.54, 5.25);
var ta: vec3f = vec3f((-0.02), 1.48, 0.0);
var fwd: vec3f = normalize((ta - (*ro)));
var right: vec3f = normalize(cross(fwd, vec3f(0.0, 1.0, 0.0)));
var up: vec3f = cross(right, fwd);
(*rd) = normalize((((fwd * 1.72) + (uv.x * right)) + (uv.y * up)));
}
}

fn acesToneMap(_arg_x: vec3f) -> vec3f {
var x: vec3f = _arg_x;

x = (x / (1.0 + (0.16 * max(x, vec3f(0.0)))));
let a: f32 = 2.51;
let b: f32 = 0.03;
let c: f32 = 2.43;
let d: f32 = 0.59;
let e: f32 = 0.14;
return clamp(((x * ((a * x) + b)) / ((x * ((c * x) + d)) + e)), vec3f(0.0), vec3f(0.992));
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
gFragCoord = vec2f(frag_coord.x, u.res.y - frag_coord.y);
var fragColor: vec4f = vec4f(0.0);
{
var uv: vec2f = ((gFragCoord - (0.5 * u.res.xy)) / u.res.y);
var ro: vec3f;
var rd: vec3f;
getCamera(uv, &ro, &rd);
var col: vec3f = evalSky(rd);
var tScene: f32 = 42.0;
var tOcean: f32 = traceOcean(ro, rd, tScene);
if (((tOcean > 0.0) && (tOcean < tScene))) {
var p: vec3f = (ro + (rd * tOcean));
var foamMask: f32;
oceanWaveHeight(p.xz, &foamMask);
var N: vec3f = oceanNormal(p.xz);
col = shadeOcean(p, N, (-rd), foamMask);
tScene = tOcean;
}
var tCol: f32 = traceWaterColumn(ro, rd, tScene);
if (((tCol > 0.0) && (tCol < tScene))) {
var p: vec3f = (ro + (rd * tCol));
var N: vec3f = calcColumnNormal(p);
var colWater: vec3f = shadeWaterColumn(p, N, (-rd));
var baseBlend: f32 = smoothstep((-0.02), 0.28, p.y);
col = mix(col, colWater, vec3f(baseBlend));
tScene = tCol;
}
var bCenter: vec3f;
var bRad: f32;
var bLayer: f32;
var tBub: f32 = traceBubbles(ro, rd, (tScene + 0.65), &bCenter, &bRad, &bLayer);
if ((tBub > 0.0)) {
var p: vec3f = (ro + (rd * tBub));
if (((tOcean < 0.0) || (tBub < (tOcean + 0.08)))) {
col = shadeBubble(p, bCenter, bRad, bLayer, (-rd), col);
tScene = min(tScene, tBub);
}
}
{
var corePos: vec3f = getCorePos();
var oc: vec3f = (corePos - ro);
var proj: f32 = dot(oc, rd);
if (((proj > 0.0) && (proj < (tScene + 1.0)))) {
var dRay: f32 = length((oc - (rd * proj)));
var halo: f32 = (exp((((-dRay) * dRay) * 4.2)) * smoothstep(0.0, 0.5, proj));
var glowScale: f32 = select(select(0.85, 0.30, (u.light_mode == 2)), 0.05, (u.light_mode == 1));
var cyanHalo: vec3f = select(vec3f(0.04, 0.82, 0.78), vec3f(0.45), (u.light_mode == 1));
col = (col + (((cyanHalo * halo) * 0.28) * glowScale));
}
}
var jitter: f32 = hash12((gFragCoord + (fract(u.time) * 137.0)));
var volLight: vec3f;
var volTrans: f32;
marchVolumetricPlume(ro, rd, (tScene + 0.25), jitter, &volLight, &volTrans);
col = ((col * volTrans) + volLight);
col = (col + evalSplashDropletsAndSparks(ro, rd, tScene));
var vig: f32 = (1.0 - (0.22 * dot(uv, uv)));
col = (col * clamp(vig, 0.62, 1.0));
col = max(col, vec3f(0.00055));
col = acesToneMap(col);
col = pow(col, vec3f((1.0 / 2.2)));
if ((u.light_mode == 1)) {
var lum: f32 = dot(col, vec3f(0.2126, 0.7152, 0.0722));
col = vec3f(lum);
}
fragColor = vec4f(col, 1.0);
}
return fragColor;
}
