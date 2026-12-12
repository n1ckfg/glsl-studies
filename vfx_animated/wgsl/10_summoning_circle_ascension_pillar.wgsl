// Ported from vfx_animated/lib/10_summoning_circle_ascension_pillar.glsl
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


const PI: f32 = 3.14159265359;

const TAU: f32 = 6.28318530718;

fn rot2(_arg_a: f32) -> mat2x2f {
    var a: f32 = _arg_a;
    var c: f32 = cos(a);
    var s: f32 = sin(a);
return mat2x2f(c, (-s), s, c);
}

fn hash11(_arg_p: f32) -> f32 {
    var p: f32 = _arg_p;
p = fract((p * 0.1031));
p *= (p + 33.33);
p *= (p + p);
return fract(p);
}

fn hash12(_arg_p: vec2f) -> f32 {
    var p: vec2f = _arg_p;
    var p3: vec3f = fract((vec3f(p.xyx) * 0.1031));
p3 += dot(p3, (p3.yzx + 33.33));
return fract(((p3.x + p3.y) * p3.z));
}

fn vnoise2(_arg_p: vec2f) -> f32 {
    var p: vec2f = _arg_p;
    var i: vec2f = floor(p);
    var f: vec2f = fract(p);
    var u: vec2f = ((f * f) * (3.0 - (2.0 * f)));
    var a: f32 = hash12(i);
    var b: f32 = hash12((i + vec2f(1.0, 0.0)));
    var c: f32 = hash12((i + vec2f(0.0, 1.0)));
    var d: f32 = hash12((i + vec2f(1.0, 1.0)));
return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

fn fbm2(_arg_p: vec2f) -> f32 {
    var p: vec2f = _arg_p;
    var v: f32 = 0.0;
    var a: f32 = 0.5;
    var m: mat2x2f = mat2x2f(0.8, 0.6, (-0.6), 0.8);
for (var i: i32 = 0; (i < 4); i++) {
    v += (a * vnoise2(p));
    p = (((m * p) * 2.03) + 17.1);
    a *= 0.5;
}
return v;
}

fn vnoisePeriodic(_arg_p: vec2f, _arg_period: vec2f) -> f32 {
    var p: vec2f = _arg_p;
    var period: vec2f = _arg_period;
    var i: vec2f = floor(p);
    var f: vec2f = fract(p);
    var u: vec2f = ((f * f) * (3.0 - (2.0 * f)));
    var i00: vec2f = glslMod2(i, period);
    var i10: vec2f = glslMod2((i + vec2f(1.0, 0.0)), period);
    var i01: vec2f = glslMod2((i + vec2f(0.0, 1.0)), period);
    var i11: vec2f = glslMod2((i + vec2f(1.0, 1.0)), period);
    var a: f32 = hash12(i00);
    var b: f32 = hash12(i10);
    var c: f32 = hash12(i01);
    var d: f32 = hash12(i11);
return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

fn fbmPeriodic(_arg_p: vec2f, _arg_period: vec2f) -> f32 {
    var p: vec2f = _arg_p;
    var period: vec2f = _arg_period;
    var v: f32 = 0.0;
    var a: f32 = 0.52;
for (var i: i32 = 0; (i < 4); i++) {
    v += (a * vnoisePeriodic(p, period));
    p = ((p * 2.0) + vec2f(3.7, 5.1));
    period *= 2.0;
    a *= 0.5;
}
return v;
}

fn sdRing(_arg_r: f32, _arg_rad: f32, _arg_halfW: f32) -> f32 {
    var r: f32 = _arg_r;
    var rad: f32 = _arg_rad;
    var halfW: f32 = _arg_halfW;
return (abs((r - rad)) - halfW);
}

fn sdBox2(_arg_p: vec2f, _arg_b: vec2f) -> f32 {
    var p: vec2f = _arg_p;
    var b: vec2f = _arg_b;
    var q: vec2f = (abs(p) - b);
return (length(max(q, vec2f(0.0))) + min(max(q.x, q.y), 0.0));
}

fn sdEqTriangle(_arg_p: vec2f, _arg_r: f32) -> f32 {
    var p: vec2f = _arg_p;
    var r: f32 = _arg_r;
    let k: f32 = 1.73205080757;
p = vec2f((abs(p.x) - r), (p).y);
p = vec2f((p).x, (p.y + (r / k)));
if (((p.x + (k * p.y)) > 0.0)) {
    p = (vec2f((p.x - (k * p.y)), (((-k) * p.x) - p.y)) * 0.5);
}
p = vec2f(((p).x) - (clamp(p.x, ((-2.0) * r), 0.0)), (p).y);
return ((-length(p)) * sign(p.y));
}

fn lineMask(_arg_d: f32, _arg_width: f32) -> f32 {
    var d: f32 = _arg_d;
    var width: f32 = _arg_width;
return smoothstep(width, (width * 0.15), abs(d));
}

fn lineGlow(_arg_d: f32, _arg_width: f32, _arg_halo: f32) -> f32 {
    var d: f32 = _arg_d;
    var width: f32 = _arg_width;
    var halo: f32 = _arg_halo;
    var core: f32 = smoothstep(width, (width * 0.12), abs(d));
    var soft: f32 = exp(((-abs(d)) / max(halo, 0.001)));
return (core + (soft * 0.30));
}

fn stoneFloorPattern(_arg_p: vec2f) -> vec3f {
    var p: vec2f = _arg_p;
    var r: f32 = length(p);
    var th: f32 = atan2(p.y, p.x);
    var ringIdx: f32 = floor((r * 1.45));
    var ringF: f32 = fract((r * 1.45));
    var segCount: f32 = max(6.0, floor((6.0 + (ringIdx * 5.0))));
    var segShift: f32 = (hash11(((ringIdx * 13.7) + 1.3)) * TAU);
    var thS: f32 = glslModS((th + segShift), TAU);
    var segF: f32 = fract(((thS / TAU) * segCount));
    var segIdx: f32 = floor(((thS / TAU) * segCount));
    var nWarp: f32 = ((vnoise2((p * 3.5)) - 0.5) * 0.055);
    var dRing: f32 = (min(ringF, (1.0 - ringF)) / 1.45);
    var dSeg: f32 = (min(segF, (1.0 - segF)) * ((TAU * max(r, 0.25)) / segCount));
    var seamDist: f32 = (min(dRing, dSeg) + (nWarp * 0.28));
    var crackN: f32 = abs((fbm2(((p * 2.8) + vec2f(3.1, 7.4))) - 0.5));
    var crack: f32 = (smoothstep(0.020, 0.003, crackN) * smoothstep(0.35, 1.4, r));
    var mortar: f32 = smoothstep(0.028, 0.004, seamDist);
    var bevel: f32 = smoothstep(0.004, 0.052, seamDist);
    var id: f32 = hash12(vec2f(ringIdx, segIdx));
    var h: f32 = ((bevel * (0.80 + (0.20 * id))) - (crack * 0.25));
return vec3f(clamp(h, 0.0, 1.0), max(mortar, (crack * 0.72)), id);
}

fn evaluateSummoningCircle(_arg_p: vec2f, _arg_phase: f32) -> vec3f {
    var p: vec2f = _arg_p;
    var phase: f32 = _arg_phase;
    var ang: f32 = (phase * TAU);
    var r: f32 = length(p);
    var gold: f32 = 0.0;
    var cyan: f32 = 0.0;
    var groove: f32 = 0.0;
    var pulseR: f32 = (fract(phase) * 3.55);
    var pulseEnv: f32 = sin((phase * PI));
    var dPulse: f32 = ((r - pulseR) * 4.2);
    var pulseWave: f32 = (exp((-(dPulse * dPulse))) * pulseEnv);
    var breathe: f32 = (0.90 + (0.10 * sin((ang * 2.0))));
    var coreCyan: f32 = (exp((((-r) * r) * 14.0)) * (1.15 + (0.20 * sin((ang * 2.0)))));
    var coreGold: f32 = (exp((((-r) * r) * 6.5)) * (0.65 + (0.15 * sin(ang))));
cyan += coreCyan;
gold += coreGold;
    var pInner: vec2f = (rot2((ang * 0.25)) * p);
    var rInner1: f32 = sdRing(r, 0.44, 0.009);
    var rInner2: f32 = sdRing(r, 0.52, 0.012);
gold += ((lineGlow(rInner1, 0.012, 0.032) * 0.95) + (lineGlow(rInner2, 0.014, 0.040) * 1.05));
groove = max(groove, max(lineMask(rInner1, 0.016), lineMask(rInner2, 0.018)));
    var thIn: f32 = atan2(pInner.y, pInner.x);
    var spokeA: f32 = (abs((fract((((thIn / TAU) * 16.0) + 0.5)) - 0.5)) * ((TAU * max(r, 0.1)) / 16.0));
    var spokeMask: f32 = (smoothstep(0.26, 0.30, r) * smoothstep(0.46, 0.43, r));
gold += ((lineMask(spokeA, 0.009) * spokeMask) * 0.78);
    var pStar: vec2f = (rot2((ang * 0.25)) * p);
    var pStar45: vec2f = (rot2((PI * 0.25)) * pStar);
    var octOuter: f32 = min(abs(sdBox2(pStar, vec2f(0.84))), abs(sdBox2(pStar45, vec2f(0.84))));
    var octInner: f32 = min(abs(sdBox2(pStar, vec2f(0.76))), abs(sdBox2(pStar45, vec2f(0.76))));
    var cyanStar: f32 = ((lineGlow(octOuter, 0.014, 0.048) * 1.25) + (lineGlow(octInner, 0.009, 0.026) * 0.65));
    var thOct: f32 = atan2(pStar.y, pStar.x);
    var octSector: f32 = (glslModS((thOct + (PI / 8.0)), (PI / 4.0)) - (PI / 8.0));
    var pOctTip: vec2f = (vec2f(cos(octSector), sin(octSector)) * r);
    var tipDot: f32 = length((pOctTip - vec2f(1.188, 0.0)));
cyanStar += ((smoothstep(0.048, 0.012, tipDot) * 1.35) + (exp(((-tipDot) * 18.0)) * 0.45));
    var rMid0: f32 = sdRing(r, 0.72, 0.010);
gold += (lineGlow(rMid0, 0.013, 0.036) * 0.95);
cyan += (cyanStar * (1.0 + (0.38 * pulseWave)));
groove = max(groove, lineMask(octOuter, 0.020));
    var pMid: vec2f = (rot2(((-ang) * 0.25)) * p);
    var rBand1: f32 = sdRing(r, 1.24, 0.011);
    var rBand2: f32 = sdRing(r, 1.33, 0.008);
    var rBand3: f32 = sdRing(r, 1.88, 0.012);
    var rBand4: f32 = sdRing(r, 1.97, 0.016);
gold += (((lineGlow(rBand1, 0.014, 0.042) + (lineGlow(rBand2, 0.010, 0.026) * 0.72)) + lineGlow(rBand3, 0.014, 0.042)) + (lineGlow(rBand4, 0.018, 0.058) * 1.25));
groove = max(groove, max(lineMask(rBand1, 0.018), lineMask(rBand4, 0.022)));
    var thMid: f32 = atan2(pMid.y, pMid.x);
    var qSector: f32 = (glslModS((thMid + (PI * 0.25)), (PI * 0.5)) - (PI * 0.25));
    var pMed: vec2f = ((vec2f(cos(qSector), sin(qSector)) * r) - vec2f(1.60, 0.0));
    var dMed: f32 = length(pMed);
    var medOuter: f32 = sdRing(dMed, 0.24, 0.010);
    var medInner: f32 = sdRing(dMed, 0.16, 0.007);
    var medCross: f32 = min(abs(pMed.x), abs(pMed.y));
    var medBox: f32 = abs(sdBox2((rot2((PI * 0.25)) * pMed), vec2f(0.115)));
    var medGlow: f32 = (((((lineGlow(medOuter, 0.013, 0.042) * 1.25) + (lineGlow(medInner, 0.010, 0.028) * 0.90)) + (lineMask(medBox, 0.009) * 0.90)) + ((lineMask(medCross, 0.008) * smoothstep(0.24, 0.22, dMed)) * 0.75)) + (smoothstep(0.042, 0.010, dMed) * 1.15));
cyan += (medGlow * (1.0 + (0.45 * pulseWave)));
groove = max(groove, lineMask(medOuter, 0.018));
    var outsideMed: f32 = smoothstep(0.25, 0.30, dMed);
    var bigOct: f32 = min(abs(sdBox2(pMid, vec2f(1.38))), abs(sdBox2((rot2((PI * 0.25)) * pMid), vec2f(1.38))));
    var bandMask: f32 = (smoothstep(1.23, 1.28, r) * smoothstep(1.96, 1.90, r));
gold += (((lineGlow(bigOct, 0.011, 0.030) * bandMask) * outsideMed) * 0.95);
    var runeAng: f32 = fract(((thMid / TAU) * 48.0));
    var runeId: f32 = floor(((thMid / TAU) * 48.0));
    var runeOn: f32 = step(0.28, hash11(((runeId * 19.3) + 4.1)));
    var runeDash: f32 = (smoothstep(0.12, 0.24, runeAng) * smoothstep(0.88, 0.76, runeAng));
    var runeBand: f32 = smoothstep(0.042, 0.014, abs((r - 1.285)));
gold += (((runeDash * runeBand) * runeOn) * 0.78);
    var pCrown: vec2f = (rot2((ang / 12.0)) * p);
    var thCr: f32 = atan2(pCrown.y, pCrown.x);
    var crSeg: f32 = (glslModS((thCr + (PI / 12.0)), (TAU / 12.0)) - (PI / 12.0));
    var pTri: vec2f = ((vec2f(cos(crSeg), sin(crSeg)) * r) - vec2f(2.14, 0.0));
    var dTri: f32 = sdEqTriangle(vec2f(pTri.y, (-pTri.x)), 0.16);
    var crownMask: f32 = smoothstep(1.96, 2.00, r);
gold += ((lineGlow(abs(dTri), 0.013, 0.044) * crownMask) * 1.15);
groove = max(groove, (lineMask(abs(dTri), 0.016) * crownMask));
    var pOut: vec2f = (rot2(((-ang) / 6.0)) * p);
    var rOut1: f32 = sdRing(r, 2.68, 0.009);
    var rOut2: f32 = sdRing(r, 3.05, 0.011);
    var rOut3: f32 = sdRing(r, 3.38, 0.009);
gold += (((lineGlow(rOut1, 0.011, 0.028) * 0.62) + (lineGlow(rOut2, 0.013, 0.036) * 0.75)) + (lineGlow(rOut3, 0.011, 0.028) * 0.52));
    var thOut: f32 = atan2(pOut.y, pOut.x);
    var satSec: f32 = (glslModS((thOut + (PI / 6.0)), (TAU / 6.0)) - (PI / 6.0));
    var pSat: vec2f = ((vec2f(cos(satSec), sin(satSec)) * r) - vec2f(3.05, 0.0));
    var dSat: f32 = length(pSat);
    var satR1: f32 = sdRing(dSat, 0.38, 0.009);
    var satR2: f32 = sdRing(dSat, 0.30, 0.007);
    var satTri: f32 = min(abs(sdEqTriangle(pSat, 0.20)), abs(sdEqTriangle(vec2f(pSat.x, (-pSat.y)), 0.20)));
gold += ((((lineGlow(satR1, 0.012, 0.032) * 0.78) + (lineGlow(satR2, 0.009, 0.024) * 0.60)) + (lineMask(satTri, 0.009) * 0.65)) + (smoothstep(0.032, 0.009, dSat) * 0.55));
groove = max(groove, lineMask(satR1, 0.014));
    var pulseBoost: f32 = (1.0 + (0.55 * pulseWave));
gold *= (breathe * pulseBoost);
cyan *= ((0.94 + (0.06 * cos((ang * 2.0)))) * pulseBoost);
return vec3f(gold, cyan, groove);
}

struct ShardTransform {
    pos: vec3f,
    radius: f32,
    angY: f32,
    angX: f32,
    seed: f32,
};

fn getShard(_arg_i: i32, _arg_phase: f32) -> ShardTransform {
    var i: i32 = _arg_i;
    var phase: f32 = _arg_phase;
    var fi: f32 = f32(i);
    var ang: f32 = (phase * TAU);
    var baseTheta: f32 = ((fi * 1.24) + 0.42);
    var orbitDir: f32 = select((-1.0), 1.0, (glslModS(fi, 2.0) < 0.5));
    var theta: f32 = (baseTheta + (ang * orbitDir));
    var hBase: f32 = (0.78 + (fi * 0.26));
    var bob: f32 = (0.085 * sin(((ang * 2.0) + (fi * 1.7))));
    var radOrbit: f32 = ((1.22 + (0.46 * sin(((fi * 0.88) + 0.35)))) + (0.05 * cos((ang + fi))));
    var st: ShardTransform;
st.pos = vec3f((cos(theta) * radOrbit), (hBase + bob), (sin(theta) * radOrbit));
st.radius = (0.145 + (0.065 * hash11(((fi * 7.3) + 2.1))));
st.angY = ((fi * 2.1) + (ang * orbitDir));
st.angX = ((fi * 1.4) + ang);
st.seed = ((fi * 3.7) + 1.2);
return st;
}

fn sdStoneShard(_arg_p: vec3f, _arg_rad: f32, _arg_seed: f32) -> f32 {
    var p: vec3f = _arg_p;
    var rad: f32 = _arg_rad;
    var seed: f32 = _arg_seed;
    var q: vec3f = (p / vec3f(1.22, 0.74, 0.90));
    var d: f32 = (-1e5);
d = max(d, (dot(q, normalize(vec3f(0.85, 0.42, 0.30))) - (rad * (0.68 + (0.12 * sin(seed))))));
d = max(d, (dot(q, normalize(vec3f((-0.78), 0.50, (-0.36)))) - (rad * (0.64 + (0.11 * cos((seed * 1.3)))))));
d = max(d, (dot(q, normalize(vec3f(0.24, (-0.90), 0.36))) - (rad * (0.58 + (0.10 * sin((seed * 2.1)))))));
d = max(d, (dot(q, normalize(vec3f((-0.32), (-0.44), 0.84))) - (rad * (0.66 + (0.10 * cos((seed * 1.7)))))));
d = max(d, (dot(q, normalize(vec3f(0.44, 0.22, (-0.86)))) - (rad * (0.62 + (0.12 * sin((seed * 0.7)))))));
d = max(d, (dot(q, normalize(vec3f((-0.62), (-0.68), (-0.38)))) - (rad * (0.60 + (0.09 * cos((seed * 2.7)))))));
d = max(d, (dot(q, normalize(vec3f(0.18, 0.94, (-0.28)))) - (rad * (0.56 + (0.10 * sin((seed * 1.9)))))));
d = max(d, (dot(q, normalize(vec3f(0.72, (-0.48), (-0.49)))) - (rad * (0.65 + (0.08 * cos((seed * 3.1)))))));
d = max(d, (dot(q, normalize(vec3f((-0.88), 0.12, 0.46))) - (rad * (0.63 + (0.09 * sin((seed * 2.5)))))));
    var chip1: f32 = (abs(((sin(((q.x * 19.0) + seed)) * cos(((q.y * 17.0) - seed))) + sin((q.z * 21.0)))) * 0.011);
    var chip2: f32 = (abs(sin((((q.x + q.z) * 31.0) + (seed * 2.0)))) * 0.005);
return (((d + chip1) - chip2) * 0.68);
}

fn mapSceneMat(_arg_p: vec3f, _arg_phase: f32) -> vec2f {
    var p: vec3f = _arg_p;
    var phase: f32 = _arg_phase;
    var r: f32 = length(p.xz);
    var floorH: f32 = 0.0;
if ((abs(p.y) < 0.24)) {
        var tile: vec3f = stoneFloorPattern(p.xz);
    floorH = (((tile.x - 0.5) * 0.026) - (tile.y * 0.018));
    floorH += (smoothstep(3.65, 3.80, r) * 0.12);
}
    var dFloor: f32 = (p.y - floorH);
    var res: vec2f = vec2f(dFloor, 0.0);
    var r2: f32 = dot(p.xz, p.xz);
if ((((p.y > 0.35) && (p.y < 3.75)) && (r2 < 5.2))) {
    for (var i: i32 = 0; (i < 10); i++) {
            var st: ShardTransform = getShard(i, phase);
            var dPos: vec3f = (p - st.pos);
            var bDist: f32 = (length(dPos) - (st.radius * 1.38));
        if ((bDist < res.x)) {
                var lp: vec3f = dPos;
            lp = vec3f(((rot2(st.angY) * lp.xz)).x, (lp).y, ((rot2(st.angY) * lp.xz)).y);
            lp = vec3f((lp).x, ((rot2(st.angX) * lp.yz)).x, ((rot2(st.angX) * lp.yz)).y);
                var dS: f32 = sdStoneShard(lp, st.radius, st.seed);
            if ((dS < res.x)) {
                res = vec2f(dS, 1.0);
            }
        }
    }
}
return res;
}

fn mapScene(_arg_p: vec3f, _arg_phase: f32) -> f32 {
    var p: vec3f = _arg_p;
    var phase: f32 = _arg_phase;
return mapSceneMat(p, phase).x;
}

fn calcNormal(_arg_p: vec3f, _arg_phase: f32) -> vec3f {
    var p: vec3f = _arg_p;
    var phase: f32 = _arg_phase;
    let h: f32 = 0.0022;
    let k: vec2f = vec2f(1.0, (-1.0));
return normalize(((((k.xyy * mapScene((p + (k.xyy * h)), phase)) + (k.yyx * mapScene((p + (k.yyx * h)), phase))) + (k.yxy * mapScene((p + (k.yxy * h)), phase))) + (k.xxx * mapScene((p + (k.xxx * h)), phase))));
}

fn calcSoftShadow(_arg_ro: vec3f, _arg_rd: vec3f, _arg_tMin: f32, _arg_tMax: f32, _arg_phase: f32) -> f32 {
    var ro: vec3f = _arg_ro;
    var rd: vec3f = _arg_rd;
    var tMin: f32 = _arg_tMin;
    var tMax: f32 = _arg_tMax;
    var phase: f32 = _arg_phase;
    var res: f32 = 1.0;
    var t: f32 = tMin;
for (var i: i32 = 0; (i < 16); i++) {
        var h: f32 = mapScene((ro + (rd * t)), phase);
    if ((h < 0.002)) {
        return 0.0;
    }
    res = min(res, ((7.0 * h) / t));
    t += clamp(h, 0.035, 0.32);
    if ((t > tMax)) {
        break;
    }
}
return clamp(res, 0.0, 1.0);
}

fn helixRadius(_arg_y: f32) -> f32 {
    var y: f32 = _arg_y;
    var flare: f32 = ((0.48 + (0.86 * smoothstep(0.05, 1.60, y))) - (0.22 * smoothstep(2.4, 4.3, y)));
return (flare + (0.14 * sin((y * 1.95))));
}

fn intersectCylinderY(_arg_ro: vec3f, _arg_rd: vec3f, _arg_R: f32) -> vec2f {
    var ro: vec3f = _arg_ro;
    var rd: vec3f = _arg_rd;
    var R: f32 = _arg_R;
    var a: f32 = dot(rd.xz, rd.xz);
    var b: f32 = dot(ro.xz, rd.xz);
    var c: f32 = (dot(ro.xz, ro.xz) - (R * R));
    var disc: f32 = ((b * b) - (a * c));
if (((disc < 0.0) || (a < 1e-6))) {
    return vec2f(1e9, (-1e9));
}
    var s: f32 = sqrt(disc);
return vec2f((((-b) - s) / a), (((-b) + s) / a));
}

fn renderOrganicVolumetricVFX(_arg_ro: vec3f, _arg_rd: vec3f, _arg_tSolid: f32, _arg_phase: f32, _arg_beamScale: f32, _arg_ribbonScale: f32) -> vec3f {
    var ro: vec3f = _arg_ro;
    var rd: vec3f = _arg_rd;
    var tSolid: f32 = _arg_tSolid;
    var phase: f32 = _arg_phase;
    var beamScale: f32 = _arg_beamScale;
    var ribbonScale: f32 = _arg_ribbonScale;
    var ang: f32 = (phase * TAU);
    var acc: vec3f = vec3f(0.0);
    var cyl: vec2f = intersectCylinderY(ro, rd, 2.05);
    var t0: f32 = max(cyl.x, 0.05);
    var t1: f32 = min(cyl.y, tSolid);
if ((t1 <= t0)) {
    return vec3f(0.0);
}
    let STEPS: i32 = 48;
    var dt: f32 = ((t1 - t0) / f32(STEPS));
    var pillarPulse: f32 = ((1.0 + (0.06 * sin(ang))) + (0.03 * sin((ang * 2.0))));
    var coreRad: f32 = (0.145 * pillarPulse);
for (var i: i32 = 0; (i < STEPS); i++) {
        var t: f32 = (t0 + ((f32(i) + 0.5) * dt));
        var p: vec3f = (ro + (rd * t));
    if (((p.y < 0.01) || (p.y > 4.95))) {
        continue;
    }
        var r: f32 = length(p.xz);
        var th: f32 = atan2(p.z, p.x);
    if ((r < 1.85)) {
            var rWin: f32 = smoothstep(1.85, 0.45, r);
            var pUV: vec2f = vec2f(((th / TAU) * 8.0), ((p.y * 1.45) - (phase * 8.0)));
            var warpP: f32 = fbmPeriodic((pUV * 0.75), vec2f(6.0, 6.0));
            var plasma: f32 = fbmPeriodic((pUV + vec2f((warpP * 1.1), ((-warpP) * 0.6))), vec2f(8.0, 8.0));
            var baseFlare: f32 = (1.0 + (0.48 * exp(((-p.y) * 3.8))));
            var rNorm: f32 = (r / (coreRad * baseFlare));
            var hotCore: f32 = (exp((((-rNorm) * rNorm) * 3.6)) * (0.72 + (0.42 * plasma)));
            var midPlume: f32 = (exp((((-rNorm) * rNorm) * 0.95)) * (0.45 + (0.65 * plasma)));
            var beamScatter: f32 = ((exp(((-r) * 2.15)) * (0.68 + (0.32 * warpP))) * rWin);
            var baseCyanMist: f32 = ((exp(((-p.y) * 3.6)) * exp((((-r) * r) * 5.2))) * (0.7 + (0.4 * plasma)));
            var pCol: vec3f = (((((vec3f(1.00, 0.97, 0.84) * hotCore) * 1.38) + ((vec3f(1.00, 0.68, 0.16) * midPlume) * 0.76)) + ((vec3f(0.95, 0.46, 0.08) * beamScatter) * 0.24)) + ((vec3f(0.16, 0.92, 1.00) * baseCyanMist) * 0.75));
        acc += (((pCol * dt) * 1.65) * beamScale);
    }
    if (((p.y > 0.04) && (p.y < 4.75))) {
            var rH: f32 = helixRadius(p.y);
            var dr: f32 = (r - rH);
        if ((abs(dr) < 0.46)) {
                var pitch: f32 = 2.40;
                var hAng: f32 = ((p.y * pitch) - (ang * 2.0));
                var dTh: f32 = (glslModS(((th - hAng) + PI), TAU) - PI);
                var dy: f32 = (dTh / pitch);
                var uLoc: f32 = ((dr * 0.88) - (dy * 0.47));
                var vLoc: f32 = ((dr * 0.47) + (dy * 0.88));
                var arcCoord: f32 = ((p.y * 1.85) - (phase * 8.0));
                var flowUV: vec2f = vec2f(arcCoord, ((vLoc * 5.2) + (uLoc * 3.5)));
                var n1: f32 = fbmPeriodic((flowUV * 0.75), vec2f(6.0, 6.0));
                var n2: f32 = fbmPeriodic(((flowUV * vec2f(1.0, 2.4)) + vec2f((n1 * 1.45), ((-n1) * 1.15))), vec2f(8.0, 12.0));
                var uWarp: f32 = (uLoc + ((n1 - 0.5) * 0.14));
                var vWarp: f32 = (vLoc + ((n2 - 0.5) * 0.16));
                var yEnv: f32 = (smoothstep(0.04, 0.42, p.y) * smoothstep(4.75, 3.85, p.y));
                var drFade: f32 = smoothstep(0.46, 0.18, abs(dr));
                var coreW: f32 = (0.032 + (0.022 * n1));
                var heart: f32 = exp((((-(uWarp * uWarp)) / 0.0028) - ((vWarp * vWarp) / (coreW * coreW))));
            heart *= (0.55 + (0.85 * smoothstep(0.28, 0.82, n2)));
                var wispEnv: f32 = exp((((-(uWarp * uWarp)) / 0.014) - ((vLoc * vLoc) / 0.044)));
                var wispyFilaments: f32 = (smoothstep(0.32, 0.85, n2) * (0.55 + (0.45 * n1)));
                var wisps: f32 = (wispEnv * wispyFilaments);
                var aura: f32 = (exp((((-(uLoc * uLoc)) / 0.038) - ((vLoc * vLoc) / 0.085))) * (0.45 + (0.55 * n1)));
                var dTh2: f32 = (glslModS(((th - (hAng + 0.62)) + PI), TAU) - PI);
                var dy2: f32 = (dTh2 / pitch);
                var dr2: f32 = (r - (rH + 0.13));
                var nTrail: f32 = fbmPeriodic(vec2f((arcCoord + 2.0), (dy2 * 7.5)), vec2f(8.0, 8.0));
                var trail: f32 = (exp((((-(dr2 * dr2)) / 0.0045) - ((dy2 * dy2) / 0.0075))) * smoothstep(0.30, 0.82, nTrail));
                var surge: f32 = (0.80 + (0.25 * sin(((p.y * 2.8) - (ang * 4.0)))));
                var rCol: vec3f = (((((vec3f(1.00, 0.96, 0.78) * heart) * 2.10) + ((vec3f(1.00, 0.72, 0.18) * wisps) * 1.55)) + ((vec3f(0.98, 0.42, 0.05) * aura) * 0.42)) + ((vec3f(1.00, 0.82, 0.32) * trail) * 1.15));
            acc += ((((((rCol * yEnv) * drFade) * surge) * dt) * 1.95) * ribbonScale);
        }
    }
}
return acc;
}

fn sdFloatingSigil(_arg_uv: vec2f, _arg_style: i32, _arg_phase: f32) -> f32 {
    var uv: vec2f = _arg_uv;
    var style: i32 = _arg_style;
    var phase: f32 = _arg_phase;
    var r: f32 = length(uv);
    var g: f32 = 0.0;
if ((style == 0)) {
        var dUV: vec2f = (rot2((PI * 0.25)) * uv);
        var outerSq: f32 = abs(sdBox2(dUV, vec2f(0.56)));
        var innerSq: f32 = abs(sdBox2(dUV, vec2f(0.46)));
        var innerCirc: f32 = abs((r - 0.30));
        var centerSq: f32 = abs(sdBox2(uv, vec2f(0.16)));
        var crossL: f32 = min(abs(uv.x), abs(uv.y));
        var crossMask: f32 = smoothstep(0.58, 0.54, max(abs(dUV.x), abs(dUV.y)));
    g += (lineGlow(outerSq, 0.026, 0.060) * 1.25);
    g += (lineGlow(innerSq, 0.017, 0.036) * 0.78);
    g += (lineGlow(innerCirc, 0.020, 0.045) * 1.05);
    g += (lineMask(centerSq, 0.017) * 0.92);
    g += ((lineMask(crossL, 0.013) * crossMask) * 0.72);
    g += (smoothstep(0.075, 0.018, r) * 1.10);
        var cNode: vec2f = (abs(uv) - vec2f(0.40, 0.0));
        var cNode2: vec2f = (abs(uv) - vec2f(0.0, 0.40));
    g += (smoothstep(0.060, 0.018, min(length(cNode), length(cNode2))) * 1.15);
}
else {
        var rUV: vec2f = (rot2(((phase * TAU) * 0.25)) * uv);
        var c1: f32 = abs((r - 0.56));
        var c2: f32 = abs((r - 0.44));
        var c3: f32 = abs((r - 0.20));
        var sq: f32 = abs(sdBox2(rUV, vec2f(0.31)));
        var sq2: f32 = abs(sdBox2((rot2((PI * 0.25)) * rUV), vec2f(0.31)));
    g += (lineGlow(c1, 0.026, 0.060) * 1.25);
    g += (lineGlow(c2, 0.017, 0.036) * 0.85);
    g += (lineGlow(c3, 0.018, 0.042) * 0.95);
    g += (lineMask(min(sq, sq2), 0.015) * 0.85);
    g += (smoothstep(0.065, 0.018, r) * 1.05);
}
return g;
}

fn renderFloatingRuneDiamonds(_arg_ro: vec3f, _arg_rd: vec3f, _arg_tSolid: f32, _arg_phase: f32, _arg_sigilScale: f32) -> vec3f {
    var ro: vec3f = _arg_ro;
    var rd: vec3f = _arg_rd;
    var tSolid: f32 = _arg_tSolid;
    var phase: f32 = _arg_phase;
    var sigilScale: f32 = _arg_sigilScale;
    var ang: f32 = (phase * TAU);
    var acc: vec3f = vec3f(0.0);
for (var i: i32 = 0; (i < 6); i++) {
        var fi: f32 = f32(i);
        var theta: f32 = (((fi * (TAU / 6.0)) + 0.42) + (ang * select((-1.0), 1.0, (glslModS(fi, 2.0) < 0.5))));
        var rad: f32 = (1.16 + (0.26 * sin(((fi * 1.7) + 0.5))));
        var yPos: f32 = ((1.08 + (fi * 0.34)) + (0.10 * sin(((ang * 2.0) + (fi * 1.4)))));
        var center: vec3f = vec3f((cos(theta) * rad), yPos, (sin(theta) * rad));
        var n: vec3f = normalize(vec3f(cos(theta), 0.15, sin(theta)));
        var denom: f32 = dot(rd, n);
    if ((abs(denom) < 0.08)) {
        continue;
    }
        var tPlane: f32 = (dot((center - ro), n) / denom);
    if (((tPlane <= 0.1) || (tPlane >= tSolid))) {
        continue;
    }
        var hit: vec3f = (ro + (rd * tPlane));
        var rel: vec3f = (hit - center);
        var right: vec3f = normalize(cross(vec3f(0.0, 1.0, 0.0), n));
        var up: vec3f = cross(n, right);
        var size: f32 = (0.34 + (0.05 * sin((fi * 2.3))));
        var uv: vec2f = (vec2f(dot(rel, right), dot(rel, up)) / size);
    if ((max(abs(uv.x), abs(uv.y)) < 1.15)) {
            var style: i32 = select(0, 1, (glslModS(fi, 3.0) > 1.5));
            var sig: f32 = sdFloatingSigil(uv, style, phase);
            var win: f32 = smoothstep(1.12, 0.72, length(uv));
            var pulse: f32 = (0.84 + (0.16 * sin(((ang * 2.0) + (fi * 1.5)))));
            var facing: f32 = (0.58 + (0.42 * abs(denom)));
            var cyanCol: vec3f = mix(vec3f(0.04, 0.82, 0.98), vec3f(0.72, 1.00, 1.00), clamp((sig * 0.40), 0.0, 1.0));
        acc += ((((((cyanCol * sig) * win) * pulse) * facing) * 1.05) * sigilScale);
    }
}
return acc;
}

fn renderSharpSparks(_arg_ro: vec3f, _arg_rd: vec3f, _arg_tSolid: f32, _arg_uv: vec2f, _arg_phase: f32) -> vec3f {
    var ro: vec3f = _arg_ro;
    var rd: vec3f = _arg_rd;
    var tSolid: f32 = _arg_tSolid;
    var uv: vec2f = _arg_uv;
    var phase: f32 = _arg_phase;
    var ang: f32 = (phase * TAU);
    var col: vec3f = vec3f(0.0);
for (var i: i32 = 0; (i < 44); i++) {
        var fi: f32 = f32(i);
        var life: f32 = fract((phase + hash11(((fi * 7.13) + 0.5))));
        var env: f32 = sin((life * PI));
        var y: f32 = (0.18 + (life * 4.15));
        var nearPillar: bool = (glslModS(fi, 3.0) < 1.0);
        var theta: f32 = (((fi * 2.39996) + (y * select(2.35, 1.4, nearPillar))) - (ang * 2.0));
        var rJitter: f32 = ((hash11(((fi * 3.7) + 1.1)) - 0.5) * select(0.62, 0.55, nearPillar));
        var r: f32 = select((helixRadius(y) + rJitter), (0.35 + abs(rJitter)), nearPillar);
        var spPos: vec3f = vec3f((cos(theta) * r), y, (sin(theta) * r));
        var toSp: vec3f = (spPos - ro);
        var tProj: f32 = dot(toSp, rd);
    if (((tProj > 0.2) && (tProj < tSolid))) {
            var closest: vec3f = (ro + (rd * tProj));
            var diff: vec3f = (closest - spPos);
        diff = vec3f((diff).x, ((diff).y) * (0.68), (diff).z);
            var d2: f32 = dot(diff, diff);
        if ((d2 < 0.008)) {
                var twinkle: f32 = (0.65 + (0.35 * sin(((ang * 3.0) + (fi * 4.1)))));
                var core: f32 = exp(((-d2) * 18500.0));
                var halo: f32 = (exp(((-d2) * 3800.0)) * 0.42);
                var sCol: vec3f = select(vec3f(1.00, 0.68, 0.12), vec3f(0.10, 0.94, 1.00), (glslModS(fi, 5.0) < 1.0));
            col += ((((((vec3f(1.00, 0.97, 0.86) * core) * 1.4) + (sCol * halo)) * env) * twinkle) * 1.65);
        }
    }
}
for (var i: i32 = 0; (i < 10); i++) {
        var fi: f32 = f32(i);
        var life: f32 = fract((phase + hash11(((fi * 4.3) + 1.1))));
        var env: f32 = sin((life * PI));
        var angle: f32 = (hash11(((fi * 9.7) + 0.3)) * TAU);
        var dir: vec2f = vec2f(cos(angle), ((sin(angle) * 0.62) + 0.12));
        var pos: vec2f = (dir * (0.36 + (life * 0.72)));
        var d: vec2f = (uv - pos);
        var tangent: vec2f = normalize(dir);
        var perp: vec2f = vec2f((-tangent.y), tangent.x);
        var along: f32 = dot(d, tangent);
        var across: f32 = dot(d, perp);
        var streak: f32 = exp((((-(along * along)) / 0.00042) - ((across * across) / 0.0000045)));
        var eCol: vec3f = select(vec3f(1.00, 0.60, 0.10), vec3f(0.12, 0.92, 1.00), (glslModS(fi, 3.0) < 1.0));
    col += (((eCol * streak) * env) * 0.78);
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
return clamp(((x * ((a * x) + b)) / ((x * ((c * x) + d)) + e)), vec3f(0.0), vec3f(0.975));
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let _fc = vec2f(frag_coord.x, _uniforms.res.y - frag_coord.y);
    var uv: vec2f = ((_fc.xy - (0.5 * _uniforms.res.xy)) / _uniforms.res.y);
    var phase: f32 = fract((_uniforms.time / 3.0));
    var ang: f32 = (phase * TAU);
    var ro: vec3f;
    var ta: vec3f;
    var fov: f32;
if ((_uniforms.cam_mode == 1)) {
        var sway: f32 = (0.06 * sin(ang));
    ro = vec3f((0.72 + sway), 1.56, 2.42);
    ta = vec3f(0.16, 0.46, 0.36);
    fov = 1.92;
}
else {
        var sway: f32 = (0.09 * sin(ang));
    ro = vec3f(sway, 3.55, 5.18);
    ta = vec3f(0.0, 0.95, 0.0);
    fov = 1.62;
}
    var cw: vec3f = normalize((ta - ro));
    var cu: vec3f = normalize(cross(cw, vec3f(0.0, 1.0, 0.0)));
    var cv: vec3f = cross(cu, cw);
    var rd: vec3f = normalize((((cu * uv.x) + (cv * uv.y)) + (cw * fov)));
    var bgGrad: f32 = clamp(((uv.y * 0.7) + 0.45), 0.0, 1.0);
    var mist: f32 = fbm2(((uv * 3.4) + vec2f((sin(ang) * 0.10), (cos(ang) * 0.07))));
    var bgCol: vec3f;
if ((_uniforms.light_mode == 1)) {
    bgCol = vec3f((mix(0.12, 0.18, bgGrad) + (mist * 0.02)));
}
else {
    if ((_uniforms.light_mode == 2)) {
        bgCol = (mix(vec3f(0.008, 0.010, 0.013), vec3f(0.003, 0.004, 0.006), bgGrad) + (mist * 0.003));
    }
    else {
        if ((_uniforms.light_mode == 3)) {
                var rimGlow: f32 = exp(((-length((uv - vec2f(0.0, 0.18)))) * 2.4));
            bgCol = (mix(vec3f(0.006, 0.009, 0.014), vec3f(0.0025, 0.0035, 0.0055), bgGrad) + (vec3f(0.055, 0.075, 0.105) * rimGlow));
        }
        else {
                var mistBand: f32 = exp(((-((uv.y - 0.04) * 3.0)) * ((uv.y - 0.04) * 3.0)));
                var centralScatter: f32 = (exp(((-abs(uv.x)) * 3.8)) * smoothstep((-0.25), 0.55, uv.y));
            bgCol = ((mix(vec3f(0.0045, 0.0075, 0.0090), vec3f(0.0020, 0.0030, 0.0040), bgGrad) + ((vec3f(0.005, 0.014, 0.016) * mist) * mistBand)) + ((vec3f(0.028, 0.016, 0.005) * centralScatter) * (0.65 + (0.35 * mist))));
        }
    }
}
    var t: f32 = 0.0;
    var tMax: f32 = 18.0;
    var matId: f32 = (-1.0);
for (var i: i32 = 0; (i < 64); i++) {
        var p: vec3f = (ro + (rd * t));
        var h: vec2f = mapSceneMat(p, phase);
    if ((h.x < 0.002)) {
        matId = h.y;
        break;
    }
    t += (h.x * 0.90);
    if ((t > tMax)) {
        break;
    }
}
    var tSolid: f32 = select(tMax, t, (matId >= 0.0));
    var col: vec3f = bgCol;
if ((matId >= 0.0)) {
        var p: vec3f = (ro + (rd * tSolid));
        var n: vec3f = calcNormal(p, phase);
        var v: vec3f = (-rd);
        var r: f32 = length(p.xz);
        var albedo: vec3f;
        var rough: f32 = 0.72;
        var circleEmit: vec3f = vec3f(0.0);
    if ((matId < 0.5)) {
            var tile: vec3f = stoneFloorPattern(p.xz);
            var moss: f32 = (smoothstep(0.62, 0.85, fbm2(((p.xz * 2.2) + 4.2))) * tile.y);
            var grain: f32 = fbm2((p.xz * 12.0));
        albedo = mix(vec3f(0.024, 0.028, 0.032), vec3f(0.052, 0.056, 0.062), ((tile.z * 0.6) + (grain * 0.4)));
        albedo = mix(albedo, vec3f(0.008, 0.009, 0.011), (tile.y * 0.82));
        albedo = mix(albedo, vec3f(0.024, 0.042, 0.018), (moss * 0.55));
        rough = mix(0.55, 0.92, tile.y);
        circleEmit = evaluateSummoningCircle(p.xz, phase);
        albedo *= (1.0 - (circleEmit.z * 0.45));
    }
    else {
            var rockTex: f32 = fbm2(((p.xz * 8.5) + (p.y * 7.5)));
        albedo = mix(vec3f(0.028, 0.030, 0.034), vec3f(0.072, 0.068, 0.060), rockTex);
        rough = 0.64;
    }
        var lit: vec3f = vec3f(0.0);
    if ((_uniforms.light_mode == 1)) {
            var grayAlb: f32 = (dot(albedo, vec3f(0.299, 0.587, 0.114)) * 3.4);
            var keyDir: vec3f = normalize(vec3f(0.45, 0.78, 0.42));
            var fillDir: vec3f = normalize(vec3f((-0.6), 0.45, 0.5));
            var sh: f32 = calcSoftShadow((p + (n * 0.015)), keyDir, 0.04, 4.5, phase);
            var diff1: f32 = (max(dot(n, keyDir), 0.0) * (0.30 + (0.70 * sh)));
            var diff2: f32 = (max(dot(n, fillDir), 0.0) * 0.28);
            var fres: f32 = pow(max((1.0 - max(dot(n, v), 0.0)), 1e-5), 3.0);
            var baseL: f32 = ((grayAlb * ((0.30 + (diff1 * 1.25)) + diff2)) + (fres * 0.08));
            var glyphL: f32 = ((circleEmit.x * 0.42) + (circleEmit.y * 0.34));
        lit = vec3f((baseL + (glyphL * 0.55)));
    }
    else {
            var keyDir: vec3f;
            var keyCol: vec3f;
            var ambCol: vec3f;
            var magicBounceScale: f32 = 1.0;
        if ((_uniforms.light_mode == 2)) {
            keyDir = normalize(vec3f(0.92, 0.19, 0.34));
            keyCol = vec3f(1.55, 1.22, 0.88);
            ambCol = vec3f(0.012, 0.015, 0.019);
            magicBounceScale = 0.45;
        }
        else {
            if ((_uniforms.light_mode == 3)) {
                keyDir = normalize(vec3f((-0.20), 0.34, (-0.92)));
                keyCol = vec3f(0.95, 1.10, 1.32);
                ambCol = vec3f(0.008, 0.012, 0.016);
                magicBounceScale = 0.55;
            }
            else {
                keyDir = normalize(vec3f(0.30, 0.85, 0.42));
                keyCol = vec3f(0.14, 0.18, 0.22);
                ambCol = vec3f(0.009, 0.013, 0.016);
                magicBounceScale = 1.0;
            }
        }
            var sh: f32 = calcSoftShadow((p + (n * 0.015)), keyDir, 0.04, 4.5, phase);
            var ndl: f32 = max(dot(n, keyDir), 0.0);
            var hVec: vec3f = normalize((keyDir + v));
            var spec: f32 = (pow(max(dot(n, hVec), 1e-5), mix(42.0, 10.0, rough)) * (1.0 - (rough * 0.55)));
        lit += (albedo * (ambCol + ((keyCol * ndl) * (0.20 + (0.80 * sh)))));
        lit += (((keyCol * spec) * 0.24) * sh);
        if ((_uniforms.light_mode == 3)) {
                var rim: f32 = pow(max((1.0 - max(dot(n, v), 0.0)), 1e-5), 3.0);
                var backAlign: f32 = clamp(((dot(n, keyDir) * 0.5) + 0.5), 0.0, 1.0);
                var rimStrength: f32 = select(0.10, 1.15, (matId > 0.5));
            lit += (((vec3f(0.55, 0.82, 1.05) * rim) * (0.35 + (0.85 * backAlign))) * rimStrength);
        }
            var toPillar: vec3f = vec3f((-p.x), max((0.45 - p.y), 0.22), (-p.z));
            var distP: f32 = length(toPillar);
            var pDir: vec3f = (toPillar / max(distP, 0.001));
            var pAtten: f32 = (1.0 / (0.45 + ((distP * distP) * 0.65)));
            var pDiff: f32 = max(dot(n, pDir), 0.0);
            var pHalf: vec3f = normalize((pDir + v));
            var pSpec: f32 = pow(max(dot(n, pHalf), 1e-5), mix(34.0, 8.0, rough));
            var goldLight: vec3f = (vec3f(1.00, 0.58, 0.12) * (1.45 + (0.15 * sin((ang * 2.0)))));
        lit += ((((albedo * goldLight) * ((pDiff * 1.45) + 0.18)) * pAtten) * magicBounceScale);
        lit += ((((goldLight * pSpec) * 0.30) * pAtten) * magicBounceScale);
            var cyanRingDist: f32 = abs((r - 1.15));
            var cyanAtten: f32 = (exp(((-cyanRingDist) * 1.65)) * exp(((-abs((p.y - 0.30))) * 0.85)));
            var cyanLight: vec3f = vec3f(0.06, 0.86, 1.00);
        lit += (((((albedo * cyanLight) * (0.45 + (0.55 * max(n.y, 0.0)))) * cyanAtten) * 0.72) * magicBounceScale);
        if ((matId > 0.5)) {
                var shardRim: f32 = pow(max((1.0 - max(dot(n, v), 0.0)), 1e-5), 2.4);
                var towardPillar: f32 = clamp(((dot(n, pDir) * 0.75) + 0.25), 0.0, 1.0);
                var underCatch: f32 = clamp((((-n.y) * 0.65) + 0.20), 0.0, 1.0);
            lit += ((vec3f(1.00, 0.66, 0.16) * (((shardRim * towardPillar) * 0.90) + ((underCatch * towardPillar) * 0.28))) * magicBounceScale);
            lit += (((vec3f(0.10, 0.86, 1.00) * max((-n.y), 0.0)) * 0.18) * magicBounceScale);
        }
        if ((matId < 0.5)) {
                var macroCalm: f32 = select(1.0, 0.72, (_uniforms.cam_mode == 1));
                var emitScale: f32 = (select(0.65, 1.0, (_uniforms.light_mode == 0)) * macroCalm);
                var goldCol: vec3f = mix(vec3f(1.00, 0.46, 0.04), vec3f(1.00, 0.88, 0.48), clamp((circleEmit.x * 0.45), 0.0, 1.0));
                var cyanCol: vec3f = mix(vec3f(0.02, 0.72, 0.96), vec3f(0.68, 1.00, 1.00), clamp((circleEmit.y * 0.45), 0.0, 1.0));
            lit += (((goldCol * circleEmit.x) * 1.18) * emitScale);
            lit += (((cyanCol * circleEmit.y) * 1.15) * emitScale);
        }
    }
        var radialFade: f32 = select(0.0, smoothstep(3.55, 5.85, r), (matId < 0.5));
        var distFog: f32 = (1.0 - exp(((-max((tSolid - 5.2), 0.0)) * 0.14)));
        var fog: f32 = clamp(max((radialFade * 0.92), (distFog * 0.72)), 0.0, 0.96);
    col = mix(lit, bgCol, fog);
}
    var macroBeamCalm: f32 = select(1.0, 0.58, (_uniforms.cam_mode == 1));
    var beamScale: f32 = (select(select(0.62, 1.0, (_uniforms.light_mode == 0)), 0.24, (_uniforms.light_mode == 1)) * macroBeamCalm);
    var ribbonScale: f32 = (select(select(0.68, 1.0, (_uniforms.light_mode == 0)), 0.46, (_uniforms.light_mode == 1)) * select(1.0, 0.82, (_uniforms.cam_mode == 1)));
    var sigilScale: f32 = select(select(0.70, 1.0, (_uniforms.light_mode == 0)), 0.50, (_uniforms.light_mode == 1));
    var volVFX: vec3f = renderOrganicVolumetricVFX(ro, rd, tSolid, phase, beamScale, ribbonScale);
    var sigilsVFX: vec3f = renderFloatingRuneDiamonds(ro, rd, tSolid, phase, sigilScale);
if ((_uniforms.light_mode == 1)) {
        var vL: f32 = dot((volVFX + sigilsVFX), vec3f(0.299, 0.587, 0.114));
    col += vec3f((vL * 0.80));
}
else {
    col += (volVFX + sigilsVFX);
    if ((_uniforms.light_mode == 0)) {
        col += renderSharpSparks(ro, rd, tSolid, uv, phase);
    }
}
    var exposure: f32 = select(0.96, 1.02, (_uniforms.light_mode == 1));
col = acesToneMap((col * exposure));
col = pow(max(col, vec3f(0.0)), vec3f((1.0 / 2.2)));
    var vig: f32 = (1.0 - (0.18 * dot(uv, uv)));
col *= clamp(vig, 0.76, 1.0);
col = max(col, vec3f(0.024));
col = min(col, vec3f(0.985));
if ((_uniforms.light_mode == 1)) {
        var g: f32 = dot(col, vec3f(0.299, 0.587, 0.114));
    col = vec3f(g);
}
col *= (1.0 + (0.0 * _uniforms.open));
return vec4f(col, 1.0);
}

