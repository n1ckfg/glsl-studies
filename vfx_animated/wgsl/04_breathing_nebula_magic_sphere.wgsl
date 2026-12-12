// Ported from vfx_animated/lib/04_breathing_nebula_magic_sphere.glsl
// Mechanical GLSL ES 3.00 -> WGSL port; loop counts and constants preserved.

struct Uniforms {
    res: vec2f,        // offset 0
    time: f32,         // offset 8
    open: f32,         // offset 12
    light_mode: i32,   // offset 16
    cam_mode: i32,     // offset 20
    _pad0: i32,
    _pad1: i32,
};
@group(0) @binding(0) var<uniform> _uniforms: Uniforms;

fn glslMod2(a: vec2f, b: vec2f) -> vec2f { return a - b*floor(a/b); }
fn glslMod3(a: vec3f, b: vec3f) -> vec3f { return a - b*floor(a/b); }
fn glslModS(a: f32, b: f32) -> f32 { return a - b*floor(a/b); }
fn refract3(I: vec3f, N: vec3f, eta: f32) -> vec3f {
    let d = dot(N, I);
    let k = 1.0 - eta*eta*(1.0 - d*d);
    return select(vec3f(0.0), eta*I - (eta*d + sqrt(max(k, 0.0)))*N, k >= 0.0);
}

struct Res_evalStardustOrbit {
    ret: vec4f,
    tHit: f32,
};

const PI: f32 = 3.14159265359;

const TAU: f32 = 6.28318530718;

fn rot2(_arg_a: f32) -> mat2x2f {
    var a: f32 = _arg_a;
    var c: f32 = cos(a);
    var s: f32 = sin(a);
return mat2x2f(c, (-s), s, c);
}

fn sq(_arg_x: f32) -> f32 {
    var x: f32 = _arg_x;
return (x * x);
}

fn hash11(_arg_p: f32) -> f32 {
    var p: f32 = _arg_p;
p = fract((p * 0.1031));
p *= (p + 33.33);
p *= (p + p);
return fract(p);
}

fn hash21(_arg_p: vec2f) -> f32 {
    var p: vec2f = _arg_p;
    var p3: vec3f = fract((vec3f(p.xyx) * 0.1031));
p3 += dot(p3, (p3.yzx + 33.33));
return fract(((p3.x + p3.y) * p3.z));
}

fn hash31(_arg_p: vec3f) -> f32 {
    var p: vec3f = _arg_p;
p = fract((p * 0.1031));
p += dot(p, (p.zyx + 31.32));
return fract(((p.x + p.y) * p.z));
}

fn hash33(_arg_p: vec3f) -> vec3f {
    var p: vec3f = _arg_p;
p = fract((p * vec3f(0.1031, 0.1030, 0.0973)));
p += dot(p, (p.yxz + 33.33));
return fract(((p.xxy + p.yxx) * p.zyx));
}

fn vnoise3(_arg_p: vec3f) -> f32 {
    var p: vec3f = _arg_p;
    var i: vec3f = floor(p);
    var f: vec3f = fract(p);
f = ((f * f) * (3.0 - (2.0 * f)));
    var n000: f32 = hash31((i + vec3f(0.0, 0.0, 0.0)));
    var n100: f32 = hash31((i + vec3f(1.0, 0.0, 0.0)));
    var n010: f32 = hash31((i + vec3f(0.0, 1.0, 0.0)));
    var n110: f32 = hash31((i + vec3f(1.0, 1.0, 0.0)));
    var n001: f32 = hash31((i + vec3f(0.0, 0.0, 1.0)));
    var n101: f32 = hash31((i + vec3f(1.0, 0.0, 1.0)));
    var n011: f32 = hash31((i + vec3f(0.0, 1.0, 1.0)));
    var n111: f32 = hash31((i + vec3f(1.0, 1.0, 1.0)));
    var nx00: f32 = mix(n000, n100, f.x);
    var nx10: f32 = mix(n010, n110, f.x);
    var nx01: f32 = mix(n001, n101, f.x);
    var nx11: f32 = mix(n011, n111, f.x);
    var nxy0: f32 = mix(nx00, nx10, f.y);
    var nxy1: f32 = mix(nx01, nx11, f.y);
return mix(nxy0, nxy1, f.z);
}

fn fbmStone(_arg_p: vec3f) -> f32 {
    var p: vec3f = _arg_p;
    var v: f32 = 0.0;
    var a: f32 = 0.52;
    let m: mat3x3f = mat3x3f(0.80, 0.60, 0.00, (-0.60), 0.80, 0.00, 0.00, 0.00, 1.00);
for (var i: i32 = 0; (i < 3); i++) {
    v += (a * vnoise3(p));
    p = (((m * p) * 2.06) + vec3f(17.1, 31.7, 11.3));
    a *= 0.5;
}
return v;
}

fn gyroid(_arg_p: vec3f) -> f32 {
    var p: vec3f = _arg_p;
return dot(sin(p), cos(p.yzx));
}

fn nebulaFbm(_arg_p: vec3f) -> f32 {
    var p: vec3f = _arg_p;
    var v: f32 = 0.0;
    var a: f32 = 0.50;
    var norm: f32 = 0.0;
    let m: mat3x3f = mat3x3f(0.00, 0.80, 0.60, (-0.80), 0.36, (-0.48), (-0.60), (-0.48), 0.64);
for (var i: i32 = 0; (i < 5); i++) {
        var g: f32 = gyroid(p);
    v += (a * ((0.5 + (0.35 * g)) + (0.15 * (1.0 - abs(g)))));
    norm += a;
    p = ((((m * p) * 2.08) + vec3f(1.7, (-2.3), 1.1)) + (g * 0.28));
    a *= 0.52;
}
return (v / norm);
}

fn nebulaWisps(_arg_p: vec3f) -> f32 {
    var p: vec3f = _arg_p;
    var v: f32 = 0.0;
    var a: f32 = 0.55;
    let m: mat3x3f = mat3x3f(0.80, 0.60, 0.00, (-0.48), 0.64, 0.60, 0.36, (-0.48), 0.80);
for (var i: i32 = 0; (i < 3); i++) {
        var g: f32 = gyroid(p);
    v += (a * (1.0 - (abs(g) * 0.65)));
    p = ((((m * p) * 2.18) + vec3f((-1.4), 2.1, (-0.9))) + (g * 0.42));
    a *= 0.50;
}
return clamp((v * 0.72), 0.0, 1.0);
}

fn smin(_arg_a: f32, _arg_b: f32, _arg_k: f32) -> f32 {
    var a: f32 = _arg_a;
    var b: f32 = _arg_b;
    var k: f32 = _arg_k;
    var h: f32 = clamp((0.5 + ((0.5 * (b - a)) / k)), 0.0, 1.0);
return (mix(b, a, h) - ((k * h) * (1.0 - h)));
}

fn sdCappedCylinder(_arg_p: vec3f, _arg_h: f32, _arg_r: f32) -> f32 {
    var p: vec3f = _arg_p;
    var h: f32 = _arg_h;
    var r: f32 = _arg_r;
    var d: vec2f = (abs(vec2f(length(p.xz), p.y)) - vec2f(r, h));
return (min(max(d.x, d.y), 0.0) + length(max(d, vec2f(0.0))));
}

fn sdPedestal(_arg_p: vec3f) -> f32 {
    var p: vec3f = _arg_p;
    var r: f32 = length(p.xz);
if (((r > 1.85) || (p.y > (-0.45)))) {
    return max((r - 1.40), (p.y + 0.65));
}
    var ang: f32 = atan2(p.z, p.x);
    var octFacet: f32 = (0.028 * cos(((8.0 * ang) + 0.39)));
    var chip: f32 = (((vnoise3((p * 4.2)) - 0.5) * 0.045) + ((vnoise3((p * 11.0)) - 0.5) * 0.016));
    var yTop: f32 = (p.y - (-0.79));
    var topBevel: f32 = (smoothstep((-0.11), 0.09, yTop) * 0.07);
    var rTop: f32 = (((1.24 + octFacet) + topBevel) + (chip * 1.25));
    var basin: f32 = ((smoothstep(0.72, 0.12, r) * 0.025) * smoothstep((-0.74), (-0.67), p.y));
    var dTop: f32 = (sdCappedCylinder(vec3f(p.x, (yTop + basin), p.z), 0.105, rTop) - 0.018);
    var yWaist: f32 = (p.y - (-1.09));
    var waistProfile: f32 = (0.92 + (0.16 * pow(max((abs(yWaist) / 0.21), 1e-4), 1.5)));
    var scrollA: f32 = sin(((10.0 * ang) + (sin((14.0 * yWaist)) * 1.5)));
    var scrollB: f32 = (cos((20.0 * ang)) * sin((22.0 * yWaist)));
    var friezeBand: f32 = smoothstep(0.21, 0.13, abs(yWaist));
    var reliefWaist: f32 = (((0.036 * scrollA) + (0.018 * scrollB)) * friezeBand);
    var dWaist: f32 = sdCappedCylinder(vec3f(p.x, yWaist, p.z), 0.22, (((waistProfile + (octFacet * 0.6)) + reliefWaist) + (chip * 0.5)));
    var yBase: f32 = (p.y - (-1.56));
    var baseFlare: f32 = (0.96 + (0.28 * smoothstep(0.28, (-0.30), yBase)));
    var archSector: f32 = (abs((fract((((ang * 6.0) / TAU) + 0.5)) - 0.5)) * 2.0);
    var archCurve: f32 = smoothstep(0.065, 0.0, abs(((yBase + 0.04) - (0.22 - (0.38 * sq(archSector))))));
    var archInner: f32 = smoothstep(0.045, 0.0, abs(((yBase + 0.13) - (0.15 - (0.30 * sq(archSector))))));
    var reliefBase: f32 = (((archCurve * 0.042) + (archInner * 0.028)) * smoothstep(0.29, 0.18, abs(yBase)));
    var dBase: f32 = sdCappedCylinder(vec3f(p.x, yBase, p.z), 0.30, (((baseFlare + (octFacet * 0.8)) + reliefBase) + (chip * 0.6)));
    var dRing1: f32 = (sdCappedCylinder(vec3f(p.x, (p.y + 0.91), p.z), 0.024, ((1.12 + (octFacet * 0.7)) + (chip * 0.4))) - 0.012);
    var dRing2: f32 = (sdCappedCylinder(vec3f(p.x, (p.y + 1.28), p.z), 0.030, ((1.00 + (octFacet * 0.7)) + (chip * 0.4))) - 0.014);
    var d: f32 = smin(dTop, dWaist, 0.04);
d = smin(d, dBase, 0.05);
d = smin(d, dRing1, 0.02);
d = smin(d, dRing2, 0.02);
return (d * 0.80);
}

fn mapScene(_arg_p: vec3f) -> vec2f {
    var p: vec3f = _arg_p;
    var dPed: f32 = sdPedestal(p);
    var res: vec2f = vec2f(dPed, 1.0);
    var dFloor: f32 = (p.y + 1.86);
if ((dFloor < res.x)) {
    res = vec2f(dFloor, 2.0);
}
    var r: f32 = length(p.xz);
if ((r > 3.6)) {
        var stairIdx: f32 = clamp(floor(((r - 4.1) / 0.50)), 0.0, 5.0);
        var stairH: f32 = ((-1.86) + (stairIdx * 0.18));
        var dStair: f32 = max((p.y - stairH), (4.1 - r));
        var dWall: f32 = (8.0 - r);
        var ang: f32 = atan2(p.z, p.x);
        var pAng: f32 = ((floor((((ang * 12.0) / TAU) + 0.5)) * TAU) / 12.0);
        var pPos: vec2f = (vec2f(cos(pAng), sin(pAng)) * 7.0);
        var dPillar: f32 = (length((p.xz - pPos)) - 0.38);
        var dTemple: f32 = min(min(dStair, dWall), dPillar);
    if ((dTemple < res.x)) {
        res = vec2f(dTemple, 3.0);
    }
}
return res;
}

fn calcNormal(_arg_p: vec3f) -> vec3f {
    var p: vec3f = _arg_p;
    let e: f32 = 0.0028;
    let k: vec2f = vec2f(1.0, (-1.0));
return normalize(((((k.xyy * mapScene((p + (k.xyy * e))).x) + (k.yyx * mapScene((p + (k.yyx * e))).x)) + (k.yxy * mapScene((p + (k.yxy * e))).x)) + (k.xxx * mapScene((p + (k.xxx * e))).x)));
}

fn calcSoftShadow(_arg_ro: vec3f, _arg_rd: vec3f, _arg_tMin: f32, _arg_tMax: f32) -> f32 {
    var ro: vec3f = _arg_ro;
    var rd: vec3f = _arg_rd;
    var tMin: f32 = _arg_tMin;
    var tMax: f32 = _arg_tMax;
    var res: f32 = 1.0;
    var t: f32 = tMin;
for (var i: i32 = 0; (i < 16); i++) {
        var h: f32 = mapScene((ro + (rd * t))).x;
    res = min(res, ((6.0 * h) / t));
    t += clamp(h, 0.06, 0.45);
    if (((res < 0.02) || (t > tMax))) {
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
for (var i: i32 = 0; (i < 4); i++) {
        var h: f32 = (0.04 + (0.14 * f32(i)));
        var d: f32 = mapScene((p + (h * n))).x;
    occ += ((h - d) * sca);
    sca *= 0.65;
}
return clamp((1.0 - (2.2 * occ)), 0.08, 1.0);
}

fn iSphere(_arg_ro: vec3f, _arg_rd: vec3f, _arg_rad: f32) -> vec2f {
    var ro: vec3f = _arg_ro;
    var rd: vec3f = _arg_rd;
    var rad: f32 = _arg_rad;
    var b: f32 = dot(ro, rd);
    var c: f32 = (dot(ro, ro) - (rad * rad));
    var h: f32 = ((b * b) - c);
if ((h < 0.0)) {
    return vec2f((-1.0));
}
h = sqrt(h);
return vec2f(((-b) - h), ((-b) + h));
}

fn sampleNebula(_arg_pLocal: vec3f, _arg_phase: f32, _arg_breath: f32, _arg_sphereR: f32) -> vec4f {
    var pLocal: vec3f = _arg_pLocal;
    var phase: f32 = _arg_phase;
    var breath: f32 = _arg_breath;
    var sphereR: f32 = _arg_sphereR;
    var bScale: f32 = (1.0 + (0.13 * breath));
    var q: vec3f = (pLocal / (sphereR * bScale));
q = vec3f((q).x, ((rot2(0.26) * q.yz)).x, ((rot2(0.26) * q.yz)).y);
q = vec3f(((rot2((-0.15)) * q.xz)).x, (q).y, ((rot2((-0.15)) * q.xz)).y);
    var r3: f32 = length(q);
if ((r3 > 0.96)) {
    return vec4f(0.0);
}
    var spin: f32 = (TAU * phase);
    var qRot: vec3f = q;
qRot = vec3f(((rot2((-spin)) * qRot.xy)).x, ((rot2((-spin)) * qRot.xy)).y, (qRot).z);
    var r2: f32 = length(qRot.xy);
    var ang: f32 = atan2(qRot.y, qRot.x);
    var spiralTwist: f32 = (2.85 * log((r2 + 0.14)));
    var qSwirl: vec3f = qRot;
qSwirl = vec3f(((rot2(spiralTwist) * qSwirl.xy)).x, ((rot2(spiralTwist) * qSwirl.xy)).y, (qSwirl).z);
    var nBase: f32 = nebulaFbm(((qSwirl * 3.8) + vec3f(0.0, 0.0, 1.3)));
    var nWisp: f32 = nebulaWisps(((qSwirl * 7.8) + vec3f((nBase * 2.2), ((-nBase) * 1.8), 0.7)));
    var swirlAng: f32 = (((ang - (3.7 * log((r2 + 0.11)))) + ((nBase - 0.5) * 3.1)) + ((nWisp - 0.5) * 1.1));
    var arm2: f32 = pow(max((0.5 + (0.5 * cos((2.0 * swirlAng)))), 0.0), 2.1);
    var arm3: f32 = pow(max((0.5 + (0.5 * cos(((3.0 * swirlAng) + 1.4)))), 0.0), 2.6);
    var spiralMask: f32 = ((arm2 * 0.82) + (arm3 * 0.48));
    var diskEnv: f32 = exp(((-abs(q.z)) * (2.6 + (2.2 * r2))));
    var sphereEnv: f32 = smoothstep(0.95, 0.34, r3);
    var cloudShape: f32 = smoothstep(0.36, 0.76, ((nBase * 0.62) + (nWisp * 0.48)));
    var fineFilaments: f32 = (smoothstep(0.48, 0.86, nWisp) * smoothstep(0.32, 0.72, nBase));
    var mainCloud: f32 = ((((spiralMask * diskEnv) * sphereEnv) * cloudShape) * 1.75);
    var outerPuff: f32 = ((((smoothstep(0.52, 0.84, nBase) * fineFilaments) * smoothstep(0.93, 0.42, r3)) * smoothstep(0.28, 0.65, r3)) * 1.05);
    var dens: f32 = (mainCloud + outerPuff);
    var colAbyss: vec3f = vec3f(0.02, 0.04, 0.16);
    var colIndigo: vec3f = vec3f(0.14, 0.14, 0.62);
    var colViolet: vec3f = vec3f(0.42, 0.14, 0.84);
    var colMagenta: vec3f = vec3f(0.98, 0.22, 0.54);
    var colCoral: vec3f = vec3f(1.00, 0.52, 0.32);
    var colTurq: vec3f = vec3f(0.06, 0.78, 0.98);
    var colAqua: vec3f = vec3f(0.30, 0.94, 1.00);
    var colGold: vec3f = vec3f(1.00, 0.82, 0.38);
    var magZone: f32 = clamp(((smoothstep(0.32, 0.76, nWisp) * smoothstep(0.86, 0.12, r2)) * (0.45 + (0.80 * arm2))), 0.0, 1.0);
    var goldDust: f32 = ((smoothstep(0.42, 0.08, r2) * smoothstep(0.44, 0.82, nWisp)) * (0.45 + (0.55 * arm2)));
    var turqZone: f32 = clamp(((smoothstep((-0.02), (-0.68), (pLocal.y / sphereR)) * 0.92) + ((smoothstep(0.42, 0.88, r2) * smoothstep(0.42, 0.78, nBase)) * 0.72)), 0.0, 1.0);
    var nebCol: vec3f = mix(colAbyss, colIndigo, smoothstep(0.18, 0.55, nBase));
nebCol = mix(nebCol, colViolet, smoothstep(0.38, 0.74, nBase));
nebCol = mix(nebCol, colMagenta, magZone);
nebCol = mix(nebCol, colCoral, ((smoothstep(0.34, 0.09, r2) * magZone) * 0.85));
nebCol = mix(nebCol, colGold, (goldDust * 0.85));
nebCol = mix(nebCol, mix(colTurq, colAqua, fineFilaments), (turqZone * (0.55 + (0.45 * nWisp))));
nebCol += ((mix(vec3f(1.0, 0.55, 0.78), vec3f(0.45, 0.92, 1.0), turqZone) * fineFilaments) * 0.42);
    var corePulse: f32 = (1.0 + (0.32 * breath));
    var coreHalo: f32 = ((exp((((-r3) * r3) * 72.0)) * 1.15) * corePulse);
    var coreHot: f32 = ((exp((((-r3) * r3) * 340.0)) * 2.80) * corePulse);
    var rayAngle: f32 = atan2(qRot.y, qRot.x);
    var coreRays: f32 = ((((pow(max((0.5 + (0.5 * cos(((rayAngle * 6.0) + (nBase * 2.0))))), 0.0), 4.0) * exp(((-r3) * 4.2))) * diskEnv) * 0.55) * corePulse);
    var emission: vec3f = ((((nebCol * dens) * (1.25 + (0.28 * breath))) + (colGold * (coreHalo + coreRays))) + (vec3f(1.0, 0.96, 0.82) * coreHot));
    var darkDust: f32 = (((smoothstep(0.56, 0.86, (1.0 - nBase)) * diskEnv) * smoothstep(0.90, 0.20, r3)) * 1.15);
{
    var cid: vec3f = floor((qRot * 15.0));
    var cf: vec3f = (fract((qRot * 15.0)) - 0.5);
    var rnd: vec3f = hash33(cid);
if (((rnd.x > 0.72) && (r3 < 0.89))) {
        var spos: vec3f = ((rnd - 0.5) * 0.62);
        var dS: f32 = length((cf - spos));
        var tw: f32 = (0.45 + (0.55 * sin((((TAU * phase) * (1.0 + floor((rnd.y * 3.0)))) + (rnd.z * TAU)))));
        var star: f32 = ((smoothstep(0.085, 0.008, dS) * tw) * smoothstep(0.91, 0.45, r3));
        var sCol: vec3f = mix(vec3f(0.60, 0.86, 1.0), vec3f(1.0, 0.86, 0.48), rnd.y);
    sCol = mix(sCol, vec3f(1.0, 0.45, 0.76), step(0.74, rnd.z));
    emission += ((sCol * star) * 3.8);
}
}
{
    var cid: vec3f = floor(((qRot * 28.0) + 7.3));
    var cf: vec3f = (fract(((qRot * 28.0) + 7.3)) - 0.5);
    var rnd: vec3f = hash33(cid);
if (((rnd.x > 0.66) && (r3 < 0.91))) {
        var spos: vec3f = ((rnd - 0.5) * 0.65);
        var dS: f32 = length((cf - spos));
        var tw: f32 = (0.50 + (0.50 * sin((((TAU * phase) * (1.0 + floor((rnd.z * 2.0)))) + (rnd.y * TAU)))));
        var star: f32 = ((smoothstep(0.11, 0.015, dS) * tw) * smoothstep(0.92, 0.50, r3));
        var sCol: vec3f = mix(vec3f(0.75, 0.90, 1.0), vec3f(1.0, 0.90, 0.68), rnd.y);
    emission += ((sCol * star) * 2.2);
}
}
return vec4f(emission, ((dens + darkDust) + (coreHalo * 0.25)));
}

fn evalInternalFlares(_arg_ro: vec3f, _arg_rd: vec3f, _arg_center: vec3f, _arg_R: f32, _arg_phase: f32, _arg_breath: f32) -> vec3f {
    var ro: vec3f = _arg_ro;
    var rd: vec3f = _arg_rd;
    var center: vec3f = _arg_center;
    var R: f32 = _arg_R;
    var phase: f32 = _arg_phase;
    var breath: f32 = _arg_breath;
    var oc: vec3f = (ro - center);
    var tClosest: f32 = max(0.0, (-dot(oc, rd)));
    var pClose: vec3f = (oc + (rd * tClosest));
    var pNorm: vec3f = (pClose / R);
    var coreDist: f32 = length(pNorm.xy);
    var pulse: f32 = ((1.0 + (0.30 * breath)) * (1.0 + (0.14 * _uniforms.open)));
    var goldLight: vec3f = vec3f(1.0, 0.86, 0.48);
    var col: vec3f = vec3f(0.0);
    var spikeV: f32 = (exp(((-abs(pNorm.x)) * 210.0)) * exp(((-abs(pNorm.y)) * 2.4)));
    var spikeH: f32 = (exp(((-abs(pNorm.y)) * 220.0)) * exp(((-abs(pNorm.x)) * 3.2)));
    var spikeD1: f32 = (exp(((-abs(((pNorm.x * 0.78) + (pNorm.y * 0.62)))) * 240.0)) * exp(((-coreDist) * 3.8)));
    var spikeD2: f32 = (exp(((-abs(((pNorm.x * 0.62) - (pNorm.y * 0.78)))) * 240.0)) * exp(((-coreDist) * 4.2)));
col += (((goldLight * ((((spikeV * 0.55) + (spikeH * 0.34)) + (spikeD1 * 0.24)) + (spikeD2 * 0.20))) * pulse) * smoothstep(0.88, 0.05, coreDist));
col += (((vec3f(1.0, 0.94, 0.74) * exp((((-coreDist) * coreDist) * 180.0))) * 1.15) * pulse);
    var nodes: array<vec2f, 5>;
nodes[0] = vec2f(0.00, 0.64);
nodes[1] = vec2f(0.00, (-0.58));
nodes[2] = vec2f(0.34, 0.32);
nodes[3] = vec2f((-0.34), (-0.34));
nodes[4] = vec2f(0.56, (-0.06));
for (var i: i32 = 0; (i < 5); i++) {
        var d: vec2f = (pNorm.xy - nodes[i]);
        var tw: f32 = (0.60 + (0.40 * sin((((TAU * phase) * 2.0) + (f32(i) * 1.55)))));
        var cDot: f32 = exp(((-dot(d, d)) * 1600.0));
        var cSpk: f32 = ((exp(((-abs(d.x)) * 150.0)) * exp(((-abs(d.y)) * 18.0))) + (exp(((-abs(d.y)) * 150.0)) * exp(((-abs(d.x)) * 18.0))));
    col += (((vec3f(1.0, 0.94, 0.76) * ((cDot * 1.4) + (cSpk * 0.65))) * tw) * pulse);
}
return col;
}

fn evalStardustOrbit(_arg_ro: vec3f, _arg_rd: vec3f, _arg_center: vec3f, _arg_nPlane: vec3f, _arg_uAxis: vec3f, _arg_vAxis: vec3f, _arg_ringKind: i32, _arg_phase: f32, _arg_breath: f32, _arg_grayMode: bool, _arg_tHit: f32) -> Res_evalStardustOrbit {
    var ro: vec3f = _arg_ro;
    var rd: vec3f = _arg_rd;
    var center: vec3f = _arg_center;
    var nPlane: vec3f = _arg_nPlane;
    var uAxis: vec3f = _arg_uAxis;
    var vAxis: vec3f = _arg_vAxis;
    var ringKind: i32 = _arg_ringKind;
    var phase: f32 = _arg_phase;
    var breath: f32 = _arg_breath;
    var grayMode: bool = _arg_grayMode;
    var tHit: f32 = _arg_tHit;
tHit = 1e9;
    var denom: f32 = dot(rd, nPlane);
if ((abs(denom) < 0.0015)) {
    return Res_evalStardustOrbit(vec4f(0.0), tHit);
}
    var t: f32 = (dot((center - ro), nPlane) / denom);
if ((t <= 0.05)) {
    return Res_evalStardustOrbit(vec4f(0.0), tHit);
}
    var hitP: vec3f = ((ro + (rd * t)) - center);
    var u: f32 = dot(hitP, uAxis);
    var v: f32 = dot(hitP, vAxis);
    var r: f32 = length(vec2f(u, v));
    var theta: f32 = atan2(v, u);
if (((r < 1.12) || (r > 2.48))) {
    return Res_evalStardustOrbit(vec4f(0.0), tHit);
}
tHit = t;
    var rBreath: f32 = (r / (1.0 + (0.032 * breath)));
    var px: f32 = max(0.0028, (t * 0.0014));
    var col: vec3f = vec3f(0.0);
    var alpha: f32 = 0.0;
    var goldCol: vec3f = select(vec3f(1.0, 0.80, 0.38), vec3f(0.76), grayMode);
    var starCol: vec3f = select(vec3f(1.0, 0.95, 0.76), vec3f(0.95), grayMode);
if ((ringKind == 0)) {
        var orbitA: f32 = (theta - (TAU * phase));
        var uWrap: f32 = fract((orbitA / TAU));
        var wave1: f32 = (0.014 * sin((3.0 * orbitA)));
        var wave2: f32 = (0.014 * cos(((2.0 * orbitA) + 0.7)));
        var d1: f32 = abs((rBreath - (1.53 + wave1)));
        var d2: f32 = abs((rBreath - (1.62 + wave2)));
        var sparkleMod1: f32 = (0.35 + (0.65 * pow(max((0.5 + (0.5 * sin(((5.0 * orbitA) + 0.4)))), 0.0), 1.4)));
        var sparkleMod2: f32 = (0.30 + (0.70 * pow(max((0.5 + (0.5 * sin(((4.0 * orbitA) + 2.1)))), 0.0), 1.5)));
        var line1: f32 = (smoothstep((px * 1.4), (px * 0.15), d1) * sparkleMod1);
        var line2: f32 = ((smoothstep((px * 1.2), (px * 0.15), d2) * sparkleMod2) * 0.72);
        var softGlow: f32 = (((exp(((-d1) * 38.0)) * sparkleMod1) + ((exp(((-d2) * 38.0)) * sparkleMod2) * 0.7)) * 0.16);
        var bandEnvA: f32 = exp((-sq(((rBreath - 1.57) / 0.14))));
        var dustA: vec3f = vec3f(0.0);
    {
        var nAng: f32 = 110.0;
        var nRad: f32 = 18.0;
        var aCell: f32 = floor((uWrap * nAng));
        var rCell: f32 = floor(((rBreath - 1.20) * nRad));
        var fCell: vec2f = vec2f((fract((uWrap * nAng)) - 0.5), (fract(((rBreath - 1.20) * nRad)) - 0.5));
        var h1: f32 = hash21(vec2f(aCell, (rCell + 11.0)));
        var h2: f32 = hash21(vec2f((aCell + 23.1), ((rCell * 1.9) + 37.0)));
        var h3: f32 = hash21(vec2f((aCell * 1.7), (rCell + 71.3)));
    if ((h1 > 0.38)) {
            var dd: vec2f = (fCell - ((vec2f(h2, h3) - 0.5) * 0.55));
        dd = vec2f(((dd).x) * ((((TAU * rBreath) / nAng) / (1.0 / nRad))), (dd).y);
            var dist: f32 = length(dd);
            var tw: f32 = (0.45 + (0.55 * sin((((TAU * phase) * (1.0 + floor((h3 * 3.0)))) + (h2 * TAU)))));
            var sp: f32 = ((smoothstep(mix(0.08, 0.19, (h1 * h2)), 0.008, dist) * tw) * bandEnvA);
        dustA += ((mix(goldCol, starCol, h2) * sp) * 1.9);
    }
    }
    col += ((goldCol * (((line1 * 0.85) + (line2 * 0.65)) + (softGlow * select(0.75, 0.15, grayMode)))) + dustA);
    alpha = clamp(((((line1 + line2) * 0.75) + softGlow) + (length(dustA) * 0.4)), 0.0, 1.0);
    for (var i: i32 = 0; (i < 5); i++) {
            var fi: f32 = f32(i);
            var angTarget: f32 = (((fi * TAU) / 5.0) + 0.35);
            var dAng: f32 = atan2(sin((orbitA - angTarget)), cos((orbitA - angTarget)));
            var arcD: f32 = (dAng * 1.58);
            var radD: f32 = (rBreath - mix(1.53, 1.62, glslModS(fi, 2.0)));
            var core: f32 = exp(((-(sq(arcD) + sq(radD))) * 1100.0));
            var cross1: f32 = (exp(((-abs(arcD)) * 85.0)) * exp(((-abs(radD)) * 13.0)));
            var cross2: f32 = (exp(((-abs(radD)) * 85.0)) * exp(((-abs(arcD)) * 13.0)));
            var tw: f32 = (0.65 + (0.35 * sin((((TAU * phase) * 2.0) + (fi * 1.7)))));
            var starVal: f32 = (((core * 2.4) + ((cross1 + cross2) * 1.05)) * tw);
        col += ((starCol * starVal) * select(1.55, 0.50, grayMode));
        alpha = max(alpha, clamp((starVal * 0.7), 0.0, 1.0));
    }
}
else {
        var thetaAnim: f32 = (theta + (TAU * phase));
        var uWrap: f32 = fract((thetaAnim / TAU));
        var braid: f32 = ((0.055 * sin((3.0 * thetaAnim))) + (0.025 * cos((5.0 * thetaAnim))));
        var rCenter: f32 = (1.80 + braid);
        var bandEnv: f32 = exp((-sq(((rBreath - rCenter) / 0.24))));
        var dThread: f32 = abs((rBreath - rCenter));
        var thread: f32 = (smoothstep((px * 1.4), (px * 0.15), dThread) * select(0.32, 0.75, grayMode));
        var dustCol: vec3f = vec3f(0.0);
    for (var layer: i32 = 0; (layer < 3); layer++) {
            var fl: f32 = f32(layer);
            var nAng: f32 = select(select(210.0, 132.0, (layer == 1)), 72.0, (layer == 0));
            var nRad: f32 = select(select(26.0, 18.0, (layer == 1)), 11.0, (layer == 0));
            var uShift: f32 = fract((uWrap + (fl * 0.137)));
            var aCell: f32 = floor((uShift * nAng));
            var rCell: f32 = floor(((rBreath - 1.15) * nRad));
            var fCell: vec2f = vec2f((fract((uShift * nAng)) - 0.5), (fract(((rBreath - 1.15) * nRad)) - 0.5));
            var h1: f32 = hash21(vec2f(aCell, (rCell + (fl * 47.0))));
            var h2: f32 = hash21(vec2f((aCell + 19.3), ((rCell * 1.7) + (fl * 91.0))));
            var h3: f32 = hash21(vec2f((aCell * 2.1), ((rCell + 53.7) + (fl * 13.0))));
            var thresh: f32 = select(select(0.22, 0.24, (layer == 1)), 0.30, (layer == 0));
        if ((h1 > thresh)) {
                var offset: vec2f = ((vec2f(h2, h3) - 0.5) * 0.52);
                var dd: vec2f = (fCell - offset);
            dd = vec2f(((dd).x) * ((((TAU * rBreath) / nAng) / (1.0 / nRad))), (dd).y);
                var dist: f32 = length(dd);
                var size: f32 = select(select(mix(0.05, 0.12, (h1 * h2)), mix(0.07, 0.16, (h1 * h2)), (layer == 1)), mix(0.10, 0.22, (h1 * h2)), (layer == 0));
                var tw: f32 = (0.42 + (0.58 * sin((((TAU * phase) * (1.0 + floor((h3 * 3.0)))) + (h2 * TAU)))));
                var spark: f32 = ((smoothstep(size, 0.008, dist) * tw) * bandEnv);
                var pCol: vec3f = goldCol;
            if ((!grayMode)) {
                if ((h3 > 0.80)) {
                    pCol = vec3f(0.42, 0.85, 1.0);
                }
                else {
                    if ((h3 > 0.66)) {
                        pCol = vec3f(0.98, 0.45, 0.82);
                    }
                    else {
                        if ((h2 > 0.68)) {
                            pCol = vec3f(1.0, 0.96, 0.82);
                        }
                    }
                }
            }
                var boost: f32 = select(select(1.15, 1.65, (layer == 1)), 2.4, (layer == 0));
            dustCol += ((pCol * spark) * boost);
        }
    }
        var mistWave: f32 = (0.5 + (0.5 * sin((((uWrap * TAU) * 4.0) + (rBreath * 6.0)))));
        var mist: vec3f = (((mix(goldCol, vec3f(0.55, 0.72, 1.0), select(0.25, 0.0, grayMode)) * bandEnv) * (0.045 + (0.045 * mistWave))) * select(0.72, 0.30, grayMode));
    for (var i: i32 = 0; (i < 5); i++) {
            var fi: f32 = f32(i);
            var angTarget: f32 = (((fi * TAU) / 5.0) + 0.65);
            var dAng: f32 = atan2(sin((thetaAnim - angTarget)), cos((thetaAnim - angTarget)));
            var arcD: f32 = (dAng * 1.80);
            var radD: f32 = (rBreath - (rCenter + (0.06 * sin((fi * 2.3)))));
            var core: f32 = exp(((-(sq(arcD) + sq(radD))) * 950.0));
            var flare: f32 = ((exp(((-abs(arcD)) * 76.0)) * exp(((-abs(radD)) * 12.0))) + (exp(((-abs(radD)) * 76.0)) * exp(((-abs(arcD)) * 12.0))));
            var tw: f32 = (0.62 + (0.38 * sin((((TAU * phase) * 2.0) + (fi * 2.1)))));
        dustCol += (((starCol * ((core * 2.4) + (flare * 0.95))) * tw) * select(1.55, 0.45, grayMode));
    }
    col += (((goldCol * thread) + mist) + dustCol);
    alpha = clamp((((thread * 0.75) + (bandEnv * 0.22)) + (length(dustCol) * 0.42)), 0.0, 1.0);
}
return Res_evalStardustOrbit(vec4f(col, alpha), tHit);
}

fn evalTempleAtmosphere(_arg_uv: vec2f, _arg_phase: f32, _arg_breath: f32, _arg_grayMode: bool) -> vec3f {
    var uv: vec2f = _arg_uv;
    var phase: f32 = _arg_phase;
    var breath: f32 = _arg_breath;
    var grayMode: bool = _arg_grayMode;
    var col: vec3f = vec3f(0.0);
if ((uv.y > (-0.10))) {
        var oculus: vec2f = vec2f(0.0, 1.35);
        var d: vec2f = (uv - oculus);
        var ang: f32 = atan2(d.x, (-d.y));
        var dist: f32 = length(d);
        var sway: f32 = (0.026 * sin((TAU * phase)));
        var shaft: f32 = 0.0;
    shaft += (exp((-sq(((ang - ((-0.42) + sway)) * 8.5)))) * 0.60);
    shaft += (exp((-sq(((ang - ((-0.18) - (sway * 0.7))) * 9.5)))) * 0.85);
    shaft += (exp((-sq(((ang - (0.02 + (sway * 0.5))) * 7.8)))) * 1.00);
    shaft += (exp((-sq(((ang - (0.24 - (sway * 0.8))) * 9.0)))) * 0.72);
    shaft += (exp((-sq(((ang - (0.46 + (sway * 0.6))) * 8.5)))) * 0.52);
        var fade: f32 = (smoothstep(1.80, 0.30, dist) * smoothstep((-0.10), 0.30, uv.y));
        var rayCol: vec3f = select(vec3f(0.14, 0.22, 0.38), vec3f(0.05), grayMode);
    col += (((rayCol * shaft) * fade) * (0.28 + (0.06 * breath)));
}
if ((!grayMode)) {
    for (var i: i32 = 0; (i < 10); i++) {
            var fi: f32 = f32(i);
            var sx: f32 = ((hash11(((fi * 17.3) + 1.1)) - 0.5) * 2.2);
            var sy: f32 = ((hash11(((fi * 29.7) + 4.2)) - 0.5) * 1.5);
            var pos: vec2f = vec2f((sx + (0.07 * cos(((TAU * phase) + (fi * 1.9))))), (sy + (0.05 * sin(((TAU * phase) + (fi * 2.3))))));
            var r: f32 = length((uv - pos));
            var tw: f32 = (0.50 + (0.50 * sin((((TAU * phase) * 2.0) + (fi * 3.1)))));
            var mote: f32 = (exp((((-r) * r) * 4200.0)) * tw);
            var mCol: vec3f = select(select(vec3f(1.0, 0.38, 0.56), vec3f(0.48, 0.74, 1.0), (glslModS(fi, 3.0) < 2.0)), vec3f(1.0, 0.62, 0.38), (glslModS(fi, 3.0) < 1.0));
        col += ((mCol * mote) * 0.62);
    }
}
return col;
}

fn acesFilm(_arg_x: vec3f) -> vec3f {
    var x: vec3f = _arg_x;
    let a: f32 = 2.51;
    let b: f32 = 0.03;
    let c: f32 = 2.43;
    let d: f32 = 0.59;
    let e: f32 = 0.14;
    var mapped: vec3f = clamp(((x * ((a * x) + b)) / ((x * ((c * x) + d)) + e)), vec3f(0.0), vec3f(1.0));
return (mapped * 0.965);
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let _fc = vec2f(frag_coord.x, _uniforms.res.y - frag_coord.y);
    var uv: vec2f = ((_fc.xy - (0.5 * _uniforms.res)) / _uniforms.res.y);
    var phase: f32 = fract((_uniforms.time / 3.0));
    var breath: f32 = sin((TAU * phase));
    var grayMode: bool = (_uniforms.light_mode == 1);
    var sphereC: vec3f = vec3f(0.0, (0.36 + (0.045 * breath)), 0.0);
    var sphereR: f32 = (1.02 * (1.0 + (0.025 * breath)));
    var ro: vec3f;
    var ta: vec3f;
    var focal: f32;
if ((_uniforms.cam_mode == 1)) {
    ro = vec3f(0.08, (0.38 + (0.02 * breath)), 2.70);
    ta = vec3f(0.0, (0.35 + (0.02 * breath)), 0.0);
    focal = 1.82;
}
else {
    ro = vec3f(0.0, 0.24, 6.40);
    ta = vec3f(0.0, (-0.18), 0.0);
    focal = 1.66;
}
    var ww: vec3f = normalize((ta - ro));
    var uu: vec3f = normalize(cross(ww, vec3f(0.0, 1.0, 0.0)));
    var vv: vec3f = cross(uu, ww);
    var rd: vec3f = normalize((((uv.x * uu) + (uv.y * vv)) + (focal * ww)));
    var keyDir: vec3f;
    var keyCol: vec3f;
    var fillCol: vec3f;
    var rimDir: vec3f;
    var rimCol: vec3f;
if ((_uniforms.light_mode == 1)) {
    keyDir = normalize(vec3f(0.58, 0.72, 0.42));
    keyCol = vec3f(0.85);
    fillCol = vec3f(0.07);
    rimDir = normalize(vec3f((-0.65), 0.48, (-0.60)));
    rimCol = vec3f(0.55);
}
else {
    if ((_uniforms.light_mode == 2)) {
        keyDir = normalize(vec3f(0.94, 0.20, 0.28));
        keyCol = vec3f(1.10, 0.88, 0.68);
        fillCol = vec3f(0.018, 0.024, 0.045);
        rimDir = normalize(vec3f((-0.85), 0.30, (-0.42)));
        rimCol = vec3f(0.28, 0.48, 0.88);
    }
    else {
        if ((_uniforms.light_mode == 3)) {
            keyDir = normalize(vec3f(0.14, 0.50, (-0.85)));
            keyCol = vec3f(1.15, 0.85, 0.62);
            fillCol = vec3f(0.014, 0.020, 0.040);
            rimDir = normalize(vec3f((-0.20), 0.45, (-0.87)));
            rimCol = vec3f(0.65, 0.82, 1.25);
        }
        else {
            keyDir = normalize(vec3f(0.16, 0.92, 0.36));
            keyCol = vec3f(0.40, 0.52, 0.78);
            fillCol = vec3f(0.022, 0.030, 0.056);
            rimDir = normalize(vec3f((-0.45), 0.65, (-0.60)));
            rimCol = vec3f(0.32, 0.44, 0.76);
        }
    }
}
    var tScene: f32 = 0.0;
    var matId: f32 = (-1.0);
    let MAX_DIST: f32 = 16.0;
for (var i: i32 = 0; (i < 56); i++) {
        var p: vec3f = (ro + (rd * tScene));
        var h: vec2f = mapScene(p);
    if ((h.x < 0.0022)) {
        matId = h.y;
        break;
    }
    tScene += h.x;
    if ((tScene > MAX_DIST)) {
        tScene = MAX_DIST;
        break;
    }
}
    var bgGrad: f32 = clamp((0.5 + (0.5 * rd.y)), 0.0, 1.0);
    var col: vec3f = select(mix(vec3f(0.0022, 0.0030, 0.0068), vec3f(0.0072, 0.0108, 0.0220), bgGrad), mix(vec3f(0.018), vec3f(0.048), bgGrad), grayMode);
if (((matId < 0.0) && (rd.y > 0.02))) {
        var archRib: f32 = (0.5 + (0.5 * sin((atan2(rd.z, rd.x) * 18.0))));
    col += ((select(vec3f(0.004, 0.006, 0.012), vec3f(0.012), grayMode) * archRib) * smoothstep(0.02, 0.45, rd.y));
}
if ((matId > 0.0)) {
        var p: vec3f = (ro + (rd * tScene));
        var N: vec3f = calcNormal(p);
        var ao: f32 = calcAO(p, N);
        var sh: f32 = calcSoftShadow((p + (N * 0.015)), keyDir, 0.05, 6.0);
        var albedo: vec3f;
        var rough: f32;
    if ((matId < 1.5)) {
            var stoneN: f32 = fbmStone((p * 3.8));
            var fineN: f32 = vnoise3((p * 15.0));
        albedo = select(mix(vec3f(0.040, 0.050, 0.076), vec3f(0.112, 0.135, 0.182), ((stoneN * 0.7) + (fineN * 0.3))), mix(vec3f(0.16), vec3f(0.32), ((stoneN * 0.7) + (fineN * 0.3))), grayMode);
            var rimDust: f32 = (smoothstep((-0.76), (-0.67), p.y) * smoothstep(0.75, 1.28, length(p.xz)));
        albedo += (select(vec3f(0.068, 0.082, 0.118), vec3f(0.12), grayMode) * rimDust);
        rough = 0.56;
    }
    else {
        if ((matId < 2.5)) {
                var rFloor: f32 = length(p.xz);
                var angFloor: f32 = atan2(p.z, p.x);
                var tileRing: f32 = smoothstep(0.04, 0.01, abs((fract((rFloor * 0.55)) - 0.5)));
                var tileRad: f32 = smoothstep(0.025, 0.005, abs((fract(((angFloor * 12.0) / TAU)) - 0.5)));
                var tileSeam: f32 = max(tileRing, (tileRad * smoothstep(1.2, 2.0, rFloor)));
                var marble: f32 = fbmStone(vec3f((p.xz * 1.2), 0.5));
            albedo = select((mix(vec3f(0.022, 0.032, 0.052), vec3f(0.085, 0.112, 0.155), marble) * (1.0 - (0.48 * tileSeam))), (mix(vec3f(0.10), vec3f(0.20), marble) * (1.0 - (0.42 * tileSeam))), grayMode);
            rough = 0.40;
        }
        else {
                var wallN: f32 = vnoise3((p * 2.2));
            albedo = select(mix(vec3f(0.012, 0.018, 0.034), vec3f(0.038, 0.052, 0.082), wallN), mix(vec3f(0.06), vec3f(0.12), wallN), grayMode);
            rough = 0.78;
        }
    }
        var diff: f32 = (max(dot(N, keyDir), 0.0) * sh);
        var H: vec3f = normalize((keyDir - rd));
        var spec: f32 = (pow(max(dot(N, H), 0.0), mix(48.0, 10.0, rough)) * sh);
        var rim: f32 = (pow(max((1.0 - max(dot(N, (-rd)), 0.0)), 0.0), 3.0) * max(((dot(N, rimDir) * 0.5) + 0.5), 0.0));
        var lit: vec3f = (((albedo * ((fillCol * ao) + (keyCol * diff))) + ((keyCol * spec) * 0.22)) + (((rimCol * rim) * 0.24) * ao));
        var toOrb: vec3f = (sphereC - p);
        var dOrb: f32 = length(toOrb);
        var lOrb: vec3f = (toOrb / max(dOrb, 0.001));
        var orbDiff: f32 = max(dot(N, lOrb), 0.0);
        var orbAtten: f32 = (1.0 / (0.55 + ((dOrb * dOrb) * 1.15)));
        var orbPulse: f32 = (1.0 + (0.25 * breath));
        var orbLightCol: vec3f = select(mix(vec3f(0.30, 0.62, 0.98), vec3f(0.78, 0.24, 0.52), smoothstep(0.35, 1.15, length(p.xz))), vec3f(0.14), grayMode);
    lit += (((((albedo * orbLightCol) * orbDiff) * orbAtten) * 1.25) * orbPulse);
    if (((matId < 1.5) && (p.y > (-0.74)))) {
            var rTop: f32 = length(p.xz);
            var contactGlow: f32 = (exp((((-rTop) * rTop) * 7.0)) * orbPulse);
            var causticPool: f32 = (exp((-sq(((rTop - 0.58) * 3.4)))) * (0.5 + (0.5 * sin(((atan2(p.z, p.x) * 5.0) - (TAU * phase))))));
            var cCol: vec3f = select((((vec3f(0.36, 0.76, 1.0) * contactGlow) * 0.68) + ((vec3f(0.66, 0.18, 0.36) * causticPool) * 0.24)), (vec3f(0.20) * contactGlow), grayMode);
        lit += cCol;
    }
        var fog: f32 = (1.0 - exp((((-tScene) * tScene) * 0.011)));
        var fogCol: vec3f = select(vec3f(0.0035, 0.0050, 0.0110), vec3f(0.025), grayMode);
    col = mix(lit, fogCol, fog);
}
    var nA: vec3f = normalize(vec3f(0.29, 0.88, 0.37));
    var uA: vec3f = normalize(cross(vec3f(0.0, 0.0, 1.0), nA));
    var vA: vec3f = cross(nA, uA);
    var tRingA: f32;
    var _t1 = evalStardustOrbit(ro, rd, sphereC, nA, uA, vA, 0, phase, breath, grayMode, tRingA);
    var ringA: vec4f = _t1.ret;
tRingA = _t1.tHit;
if ((tRingA > tScene)) {
    ringA = vec4f(0.0);
}
    var nB: vec3f = normalize(vec3f((-0.27), 0.90, 0.34));
    var uB: vec3f = normalize(cross(vec3f(0.0, 0.0, 1.0), nB));
    var vB: vec3f = cross(nB, uB);
    var tRingB: f32;
    var _t2 = evalStardustOrbit(ro, rd, sphereC, nB, uB, vB, 1, phase, breath, grayMode, tRingB);
    var ringB: vec4f = _t2.ret;
tRingB = _t2.tHit;
if ((tRingB > tScene)) {
    ringB = vec4f(0.0);
}
    var sphHit: vec2f = iSphere((ro - sphereC), rd, sphereR);
    var hitSphere: bool = ((sphHit.x > 0.0) && (sphHit.x < tScene));
if (((ringA.a > 0.001) && ((!hitSphere) || (tRingA > sphHit.x)))) {
    col = mix(col, (col + ringA.rgb), ringA.a);
}
if (((ringB.a > 0.001) && ((!hitSphere) || (tRingB > sphHit.x)))) {
    col = mix(col, (col + ringB.rgb), ringB.a);
}
if (hitSphere) {
        var pFront: vec3f = (ro + (rd * sphHit.x));
        var N: vec3f = normalize((pFront - sphereC));
        var ndv: f32 = clamp(dot(N, (-rd)), 0.0, 1.0);
        var rdIn: vec3f = refract3(rd, N, (1.0 / 1.46));
        var innerHit: vec2f = iSphere((pFront - sphereC), rdIn, sphereR);
        var chordLen: f32 = max(innerHit.y, 0.05);
        var bgThrough: vec3f = select(mix(vec3f(0.005, 0.008, 0.026), (col * vec3f(0.22, 0.28, 0.50)), 0.30), (col * vec3f(0.62)), grayMode);
        let NEB_STEPS: i32 = 36;
        var dt: f32 = (chordLen / f32(NEB_STEPS));
        var jitter: f32 = (hash21(_fc.xy) * 0.55);
        var nebAccum: vec3f = vec3f(0.0);
        var trans: f32 = 1.0;
    for (var i: i32 = 0; (i < NEB_STEPS); i++) {
            var tStep: f32 = (((f32(i) + 0.15) + (jitter * 0.5)) * dt);
            var pSample: vec3f = ((pFront - sphereC) + (rdIn * tStep));
            var s: vec4f = sampleNebula(pSample, phase, breath, sphereR);
        if ((s.a > 0.001)) {
                var stepAlpha: f32 = (1.0 - exp((((-s.a) * dt) * 2.15)));
            nebAccum += (((trans * s.rgb) * dt) * 0.96);
            trans *= (1.0 - (stepAlpha * 0.74));
            if ((trans < 0.03)) {
                break;
            }
        }
    }
        var flares: vec3f = evalInternalFlares(pFront, rdIn, sphereC, sphereR, phase, breath);
        var interior: vec3f;
    if (grayMode) {
            var nebLuma: f32 = dot((nebAccum + (flares * 0.22)), vec3f(0.299, 0.587, 0.114));
        interior = (((bgThrough * trans) + (vec3f(0.04) * (1.0 - trans))) + vec3f((nebLuma * 0.20)));
    }
    else {
            var deepVoid: vec3f = (vec3f(0.006, 0.010, 0.036) * (1.0 - trans));
        interior = ((((bgThrough * trans) + deepVoid) + nebAccum) + flares);
    }
        var fresnel: f32 = (0.02 + (0.98 * pow(max((1.0 - ndv), 0.0), 4.4)));
        var R: vec3f = reflect(rd, N);
        var topCrown: f32 = (smoothstep(0.76, 0.94, N.y) * smoothstep(0.62, 0.88, dot(R, normalize(vec3f(0.04, 0.94, 0.34)))));
        var keySpec: f32 = pow(max(dot(R, keyDir), 0.0), 64.0);
        var rimSpec: f32 = pow(max(dot(R, rimDir), 0.0), 26.0);
        var botCaustic: f32 = (smoothstep((-0.74), (-0.97), N.y) * (0.65 + (0.35 * pow(max((1.0 - ndv), 0.0), 1.5))));
        var fresCol: vec3f;
    if (grayMode) {
        fresCol = vec3f(0.86);
    }
    else {
        fresCol = mix(vec3f(0.32, 0.70, 1.0), vec3f(0.86, 0.56, 1.0), smoothstep((-0.4), 0.65, N.y));
        fresCol += (vec3f(0.10, 0.16, 0.26) * (0.5 + (0.5 * breath)));
    }
        var glassCol: vec3f = interior;
    glassCol += ((fresCol * fresnel) * select(0.98, 0.92, grayMode));
    glassCol += ((select(vec3f(0.92, 0.88, 1.0), vec3f(0.90), grayMode) * topCrown) * select(0.76, 0.68, grayMode));
    glassCol += ((keyCol * keySpec) * select(0.62, 0.70, grayMode));
    glassCol += ((rimCol * rimSpec) * select(0.42, 1.15, (_uniforms.light_mode == 3)));
    glassCol += ((select(vec3f(0.38, 0.86, 1.0), vec3f(0.45), grayMode) * botCaustic) * (0.72 + (0.22 * breath)));
        var edgeAA: f32 = smoothstep(0.0, 0.05, ndv);
    col = mix(col, glassCol, edgeAA);
}
if ((((ringA.a > 0.001) && hitSphere) && (tRingA <= sphHit.x))) {
    col = mix(col, (col + ringA.rgb), ringA.a);
}
if ((((ringB.a > 0.001) && hitSphere) && (tRingB <= sphHit.x))) {
    col = mix(col, (col + ringB.rgb), ringB.a);
}
if ((_uniforms.cam_mode == 0)) {
    col += evalTempleAtmosphere(uv, phase, breath, grayMode);
    if ((!grayMode)) {
            var oc: vec3f = (ro - sphereC);
            var b: f32 = dot(oc, rd);
            var dRay: f32 = length((oc - (rd * b)));
            var halo: f32 = (exp(((-max((dRay - (sphereR * 0.98)), 0.0)) * 6.8)) * (0.11 + (0.04 * breath)));
        col += ((vec3f(0.24, 0.36, 0.78) * halo) * smoothstep((sphereR * 0.75), (sphereR * 1.03), dRay));
    }
}
if (grayMode) {
    col = max(col, vec3f(0.004));
}
else {
    col = max(col, vec3f(0.0012, 0.0016, 0.0032));
}
col = acesFilm(col);
col = pow(clamp(col, vec3f(0.0), vec3f(1.0)), vec3f((1.0 / 2.2)));
if (grayMode) {
        var g: f32 = dot(col, vec3f(0.299, 0.587, 0.114));
    col = vec3f(g);
}
return vec4f(col, 1.0);
}

