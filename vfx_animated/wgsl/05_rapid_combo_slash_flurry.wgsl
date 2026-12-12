// Ported from vfx_animated/lib/05_rapid_combo_slash_flurry.glsl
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

struct Res_evalSlashSlice {
    ret: vec4f,
    hitT: f32,
};

struct Res_evalVolumetricSlash {
    ret: vec4f,
    hitT: f32,
};

const PI: f32 = 3.14159265359;

const TAU: f32 = 6.28318530718;

const CENTER: vec3f = vec3f(0.0, 1.24, 0.0);

fn hash21(_arg_p: vec2f) -> f32 {
    var p: vec2f = _arg_p;
    var p3: vec3f = fract((vec3f(p.xyx) * 0.1031));
p3 += dot(p3, (p3.yzx + 33.33));
return fract(((p3.x + p3.y) * p3.z));
}

fn hash22(_arg_p: vec2f) -> vec2f {
    var p: vec2f = _arg_p;
    var p3: vec3f = fract((vec3f(p.xyx) * vec3f(0.1031, 0.1030, 0.0973)));
p3 += dot(p3, (p3.yzx + 33.33));
return fract(((p3.xx + p3.yz) * p3.zy));
}

fn vnoise(_arg_p: vec2f) -> f32 {
    var p: vec2f = _arg_p;
    var i: vec2f = floor(p);
    var f: vec2f = fract(p);
f = ((f * f) * (3.0 - (2.0 * f)));
    var a: f32 = hash21(i);
    var b: f32 = hash21((i + vec2f(1.0, 0.0)));
    var c: f32 = hash21((i + vec2f(0.0, 1.0)));
    var d: f32 = hash21((i + vec2f(1.0, 1.0)));
return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

fn fbm3(_arg_p: vec2f) -> f32 {
    var p: vec2f = _arg_p;
    var v: f32 = 0.0;
    var a: f32 = 0.5;
    var rot: mat2x2f = mat2x2f(0.80, 0.60, (-0.60), 0.80);
for (var i: i32 = 0; (i < 3); i++) {
    v += (a * vnoise(p));
    p = (((rot * p) * 2.05) + vec2f(13.7, 29.3));
    a *= 0.5;
}
return v;
}

fn warpedFbm(_arg_p: vec2f, _arg_flow: f32) -> f32 {
    var p: vec2f = _arg_p;
    var flow: f32 = _arg_flow;
    var q: vec2f = vec2f(fbm3((p + vec2f((flow * 0.7), 1.4))), fbm3((p + vec2f(5.2, ((flow * 0.5) + 8.3)))));
return fbm3((p + (1.85 * q)));
}

fn rotX(_arg_a: f32) -> mat3x3f {
    var a: f32 = _arg_a;
    var c: f32 = cos(a);
    var s: f32 = sin(a);
return mat3x3f(1.0, 0.0, 0.0, 0.0, c, (-s), 0.0, s, c);
}

fn rotY(_arg_a: f32) -> mat3x3f {
    var a: f32 = _arg_a;
    var c: f32 = cos(a);
    var s: f32 = sin(a);
return mat3x3f(c, 0.0, s, 0.0, 1.0, 0.0, (-s), 0.0, c);
}

fn rotZ(_arg_a: f32) -> mat3x3f {
    var a: f32 = _arg_a;
    var c: f32 = cos(a);
    var s: f32 = sin(a);
return mat3x3f(c, (-s), 0.0, s, c, 0.0, 0.0, 0.0, 1.0);
}

fn rot2(_arg_a: f32) -> mat2x2f {
    var a: f32 = _arg_a;
    var c: f32 = cos(a);
    var s: f32 = sin(a);
return mat2x2f(c, (-s), s, c);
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

struct SlashDef {
    basis: mat3x3f,
    offset: vec3f,
    radii: vec2f,
    maxWidth: f32,
    spiral: f32,
    startAng: f32,
    dir: f32,
    phaseOff: f32,
    colCore: vec3f,
    colMid: vec3f,
    colSmoke: vec3f,
    electric: f32,
};

fn getSlash(_arg_k: i32) -> SlashDef {
    var k: i32 = _arg_k;
    var s: SlashDef;
if ((k == 0)) {
    s.basis = ((rotZ((-0.48)) * rotX(0.58)) * rotY(0.28));
    s.offset = vec3f((-0.08), 0.10, 0.06);
    s.radii = vec2f(1.66, 1.12);
    s.maxWidth = 0.42;
    s.spiral = 0.24;
    s.startAng = 2.75;
    s.dir = (-1.0);
    s.phaseOff = 0.06;
    s.colCore = vec3f(0.86, 0.99, 1.00);
    s.colMid = vec3f(0.02, 0.86, 1.00);
    s.colSmoke = vec3f(0.01, 0.22, 0.72);
    s.electric = 1.0;
}
else {
    if ((k == 1)) {
        s.basis = ((rotZ(0.42) * rotX(0.56)) * rotY((-0.30)));
        s.offset = vec3f(0.06, 0.02, (-0.05));
        s.radii = vec2f(1.62, 1.08);
        s.maxWidth = 0.40;
        s.spiral = 0.22;
        s.startAng = (-2.20);
        s.dir = 1.0;
        s.phaseOff = 0.86;
        s.colCore = vec3f(1.00, 0.97, 0.80);
        s.colMid = vec3f(1.00, 0.64, 0.06);
        s.colSmoke = vec3f(0.76, 0.16, 0.01);
        s.electric = 0.35;
    }
    else {
        if ((k == 2)) {
            s.basis = ((rotZ(0.68) * rotX((-0.50))) * rotY(0.26));
            s.offset = vec3f(0.04, 0.04, 0.12);
            s.radii = vec2f(1.48, 0.96);
            s.maxWidth = 0.38;
            s.spiral = 0.26;
            s.startAng = (-1.45);
            s.dir = 1.0;
            s.phaseOff = 0.26;
            s.colCore = vec3f(1.00, 0.84, 0.94);
            s.colMid = vec3f(1.00, 0.08, 0.54);
            s.colSmoke = vec3f(0.55, 0.02, 0.36);
            s.electric = 0.75;
        }
        else {
            if ((k == 3)) {
                s.basis = ((rotZ((-0.22)) * rotX(0.68)) * rotY((-0.36)));
                s.offset = vec3f((-0.02), 0.00, 0.14);
                s.radii = vec2f(1.46, 0.88);
                s.maxWidth = 0.35;
                s.spiral = 0.20;
                s.startAng = 2.05;
                s.dir = (-1.0);
                s.phaseOff = 0.46;
                s.colCore = vec3f(1.00, 0.86, 0.68);
                s.colMid = vec3f(1.00, 0.18, 0.05);
                s.colSmoke = vec3f(0.58, 0.02, 0.02);
                s.electric = 0.25;
            }
            else {
                s.basis = ((rotZ((-0.76)) * rotX((-0.46))) * rotY((-0.32)));
                s.offset = vec3f(0.08, 0.08, (-0.10));
                s.radii = vec2f(1.38, 0.98);
                s.maxWidth = 0.36;
                s.spiral = 0.25;
                s.startAng = 0.75;
                s.dir = (-1.0);
                s.phaseOff = 0.66;
                s.colCore = vec3f(0.90, 0.99, 1.00);
                s.colMid = vec3f(0.08, 0.78, 1.00);
                s.colSmoke = vec3f(0.04, 0.20, 0.68);
                s.electric = 0.85;
            }
        }
    }
}
return s;
}

fn evalSlashSlice(_arg_sl: SlashDef, _arg_ro: vec3f, _arg_rd: vec3f, _arg_pk: f32, _arg_maxT: f32, _arg_sliceOff: f32, _arg_sliceWeight: f32, _arg_isReflection: bool, _arg_hitT: f32) -> Res_evalSlashSlice {
    var sl: SlashDef = _arg_sl;
    var ro: vec3f = _arg_ro;
    var rd: vec3f = _arg_rd;
    var pk: f32 = _arg_pk;
    var maxT: f32 = _arg_maxT;
    var sliceOff: f32 = _arg_sliceOff;
    var sliceWeight: f32 = _arg_sliceWeight;
    var isReflection: bool = _arg_isReflection;
    var hitT: f32 = _arg_hitT;
hitT = 1e6;
    var U: vec3f = sl.basis[0];
    var V: vec3f = sl.basis[1];
    var N: vec3f = sl.basis[2];
    var C: vec3f = ((CENTER + sl.offset) + (N * sliceOff));
    var denom: f32 = dot(rd, N);
    var absDenom: f32 = abs(denom);
if ((absDenom < 0.03)) {
    return Res_evalSlashSlice(vec4f(0.0), hitT);
}
    var t: f32 = (dot((C - ro), N) / denom);
if (((t <= 0.08) || (t >= maxT))) {
    return Res_evalSlashSlice(vec4f(0.0), hitT);
}
    var P: vec3f = (ro + (rd * t));
    var floorFade: f32 = smoothstep(0.04, 0.30, P.y);
if ((floorFade <= 0.001)) {
    return Res_evalSlashSlice(vec4f(0.0), hitT);
}
    var p2: vec2f = vec2f(dot((P - C), U), dot((P - C), V));
    var q: vec2f = (p2 / sl.radii);
    var rad: f32 = length(q);
if (((rad < 0.08) || (rad > 1.44))) {
    return Res_evalSlashSlice(vec4f(0.0), hitT);
}
hitT = t;
    var ang: f32 = atan2(q.y, q.x);
    var whipT: f32 = clamp((pk / 0.48), 0.0, 1.0);
    var sweep: f32 = (1.0 - pow((1.0 - whipT), 2.85));
    var headAng: f32 = (sl.startAng + (sl.dir * ((sweep * 4.50) + (pk * 1.15))));
    var arcLen: f32 = (mix(0.65, 3.45, smoothstep(0.0, 0.18, pk)) * mix(1.0, 0.70, smoothstep(0.60, 0.96, pk)));
    var env: f32 = (smoothstep(0.0, 0.04, pk) * (1.0 - smoothstep(0.68, 0.98, pk)));
if ((env <= 0.002)) {
    return Res_evalSlashSlice(vec4f(0.0), hitT);
}
    var da: f32 = glslModS(((sl.dir * (headAng - ang)) + (TAU * 6.0)), TAU);
    var u: f32 = (da / max(arcLen, 0.001));
if (((u <= 0.0) || (u >= 1.0))) {
    return Res_evalSlashSlice(vec4f(0.0), hitT);
}
    var headFade: f32 = smoothstep(0.0, 0.035, u);
    var tailFade: f32 = (1.0 - smoothstep(0.55, 1.0, u));
    var inArc: f32 = (headFade * tailFade);
if ((inArc <= 0.001)) {
    return Res_evalSlashSlice(vec4f(0.0), hitT);
}
    var twist: f32 = ((sliceOff * 0.55) * sin(((u * PI) * 1.5)));
    var rOut: f32 = (((1.08 - (sl.spiral * pow(u, 0.85))) + (0.04 * sin((u * PI)))) + twist);
    var belly: f32 = ((pow(u, 0.36) * pow((1.0 - u), 1.15)) * 2.10);
    var w: f32 = (sl.maxWidth * clamp(belly, 0.0, 1.12));
w *= mix(1.0, 0.65, smoothstep(0.58, 0.96, pk));
    var v: f32 = ((rOut - rad) / max(w, 0.004));
if ((v > 1.75)) {
    return Res_evalSlashSlice(vec4f(0.0), hitT);
}
    var flow: f32 = (((da * 2.4) - (pk * 8.5)) + (sliceOff * 6.0));
    var smearUV: vec2f = vec2f((flow * 0.85), ((clamp(v, (-0.2), 1.6) * 5.0) + (sliceOff * 2.5)));
    var turb: f32 = select(warpedFbm(smearUV, (flow * 0.45)), fbm3((smearUV * vec2f(1.0, 1.4))), isReflection);
    var fineStreaks: f32 = vnoise(vec2f((flow * 2.6), ((clamp(v, (-0.2), 1.6) * 20.0) + (turb * 3.2))));
    var brushFibers: f32 = smoothstep(0.20, 0.82, ((turb * 0.68) + (fineStreaks * 0.32)));
    var outerCut: f32 = smoothstep((-0.012), 0.005, (rOut - rad));
    var vPos: f32 = max(v, 0.0);
    var innerSoftFeather: f32 = ((exp(((-vPos) * (1.75 + (2.20 * (1.0 - turb))))) * (1.0 - smoothstep(0.45, 1.45, (vPos - ((turb - 0.5) * 0.55))))) * smoothstep(0.10, 0.36, rad));
    var wakeMask: f32 = ((outerCut * innerSoftFeather) * inArc);
    var dissolve: f32 = smoothstep(0.54, 0.96, pk);
    var smokeBreakup: f32 = smoothstep((((0.14 + (0.34 * vPos)) + (0.24 * u)) + (0.35 * dissolve)), 0.86, ((turb * 0.72) + (fineStreaks * 0.28)));
    var wakeDensity: f32 = (wakeMask * mix((0.58 + (0.42 * brushFibers)), smokeBreakup, smoothstep(0.06, 0.58, vPos)));
    var razorSpine: f32 = ((exp(((-abs((rad - (rOut - 0.007)))) * 115.0)) * headFade) * (1.0 - smoothstep(0.25, 0.78, u)));
    var subSpine: f32 = (((exp(((-abs((rad - (rOut - (0.028 * (1.0 + (turb * 0.6))))))) * 65.0)) * headFade) * (1.0 - smoothstep(0.35, 0.85, u))) * brushFibers);
    var tipFlare: f32 = ((exp(((-abs((rad - rOut))) * 48.0)) * exp(((-u) * 14.0))) * headFade);
    var trailSparks: f32 = 0.0;
if (((((!isReflection) && (abs(sliceOff) < 0.01)) && (v > (-0.18))) && (v < 1.15))) {
        var spGrid: vec2f = vec2f(((da * 11.0) - (pk * 14.0)), ((rOut - rad) * 24.0));
        var spCell: vec2f = floor(spGrid);
        var spF: vec2f = (fract(spGrid) - 0.5);
        var rnd: vec2f = hash22((spCell + vec2f((sl.phaseOff * 37.0), 11.3)));
    if ((rnd.x > 0.62)) {
            var off: vec2f = ((rnd - 0.5) * 0.52);
            var dSp: vec2f = (spF - off);
            var dStreak: f32 = length(vec2f((dSp.x * 0.42), (dSp.y * 2.4)));
        trailSparks = (((exp(((-dStreak) * 13.5)) * inArc) * (1.0 - smoothstep(0.85, 1.15, vPos))) * (0.6 + (0.4 * rnd.y)));
    }
}
    var depthBoost: f32 = clamp((3.5 / max(t, 1.2)), 0.72, 1.45);
    var angleFade: f32 = (smoothstep(0.03, 0.20, absDenom) * floorFade);
if ((_uniforms.light_mode == 1)) {
        var Nface: vec3f = select((-N), N, (denom < 0.0));
        var L1: vec3f = normalize(vec3f(0.55, 0.80, 0.65));
        var L2: vec3f = normalize(vec3f((-0.70), 0.35, (-0.45)));
        var ndl1: f32 = max(dot(Nface, L1), 0.0);
        var ndl2: f32 = max(dot(Nface, L2), 0.0);
        var fres: f32 = pow((1.0 - clamp(absDenom, 0.0, 1.0)), 2.4);
        var shade: f32 = (((0.16 + (0.54 * ndl1)) + (0.18 * ndl2)) + (0.24 * fres));
        var val: f32 = (((shade * wakeDensity) * 0.90) + ((((0.58 * razorSpine) + (0.28 * subSpine)) + (0.40 * tipFlare)) + (0.55 * trailSparks)));
    val *= (((env * angleFade) * sliceWeight) * depthBoost);
        var alpha: f32 = clamp((((((wakeDensity * 0.82) + (razorSpine * 0.65)) * env) * angleFade) * sliceWeight), 0.0, 1.0);
    return Res_evalSlashSlice(vec4f(vec3f(val), alpha), hitT);
}
    var dEdge: f32 = max((rad - rOut), 0.0);
    var tightAura: f32 = (((exp(((-dEdge) * select(34.0, 20.0, isReflection))) * inArc) * (1.0 - (0.55 * u))) * (0.45 + (0.55 * brushFibers)));
    var bolt: f32 = 0.0;
if ((((sl.electric > 0.15) && (!isReflection)) && (abs(sliceOff) < 0.01))) {
        var bFlow: f32 = ((da * 7.5) + (pk * 11.0));
        var pocket: f32 = smoothstep(0.46, 0.78, vnoise(vec2f(((da * 1.9) - (pk * 3.5)), 4.7)));
        var jag1: f32 = ((fbm3(vec2f(bFlow, 2.3)) - 0.5) * 0.16);
        var jag2: f32 = ((vnoise(vec2f((bFlow * 2.8), 9.1)) - 0.5) * 0.07);
        var boltR: f32 = ((rOut + 0.035) + ((jag1 + jag2) * pocket));
        var bMask: f32 = ((smoothstep(0.06, 0.16, u) * (1.0 - smoothstep(0.45, 0.80, u))) * pocket);
    bolt = ((exp(((-abs((rad - boltR))) * 165.0)) * bMask) * sl.electric);
        var forkR: f32 = ((rOut + 0.075) + (((jag1 * 1.4) - (jag2 * 1.2)) * pocket));
    bolt += ((((exp(((-abs((rad - forkR))) * 195.0)) * bMask) * smoothstep(0.62, 0.88, pocket)) * sl.electric) * 0.72);
}
    var wakeGrad: f32 = clamp((((vPos * 1.05) + ((1.0 - brushFibers) * 0.35)) + (u * 0.25)), 0.0, 1.0);
    var bodyCol: vec3f = mix(sl.colMid, sl.colSmoke, wakeGrad);
bodyCol = mix(bodyCol, sl.colCore, clamp(((exp(((-vPos) * 11.0)) * 0.55) + (subSpine * 0.50)), 0.0, 1.0));
    var modeGain: f32 = 1.0;
if ((_uniforms.light_mode == 2)) {
        var Nface: vec3f = select((-N), N, (denom < 0.0));
        var Lg: vec3f = normalize(vec3f(0.92, 0.22, 0.32));
        var graze: f32 = pow(max(dot(Nface, Lg), 0.0), 2.2);
    bodyCol += (((vec3f(1.0, 0.86, 0.62) * graze) * 0.42) * wakeDensity);
    modeGain = 0.94;
}
else {
    if ((_uniforms.light_mode == 3)) {
            var rim: f32 = pow((1.0 - clamp(absDenom, 0.0, 1.0)), 1.8);
        bodyCol += (((vec3f(0.32, 0.78, 1.0) * rim) * 0.48) * wakeDensity);
        modeGain = 0.96;
    }
}
    var sparkTint: vec3f = mix(vec3f(1.0, 0.82, 0.38), sl.colCore, 0.45);
    var energy: vec3f = ((((((bodyCol * ((wakeDensity * (0.95 + (0.80 * brushFibers))) * 1.32)) + (sl.colSmoke * (tightAura * 0.28))) + (sl.colMid * ((tightAura * 0.16) + (subSpine * 0.85)))) + (sl.colCore * ((razorSpine * 1.75) + (tipFlare * 1.45)))) + ((mix(sl.colMid, sl.colCore, 0.62) * bolt) * 1.95)) + ((sparkTint * trailSparks) * 2.20));
energy *= ((((env * angleFade) * sliceWeight) * depthBoost) * modeGain);
    var alpha: f32 = clamp((((((wakeDensity * 0.72) + (razorSpine * 0.55)) * env) * angleFade) * sliceWeight), 0.0, 0.95);
return Res_evalSlashSlice(vec4f(energy, alpha), hitT);
}

fn evalVolumetricSlash(_arg_sl: SlashDef, _arg_ro: vec3f, _arg_rd: vec3f, _arg_phase: f32, _arg_maxT: f32, _arg_isReflection: bool, _arg_hitT: f32) -> Res_evalVolumetricSlash {
    var sl: SlashDef = _arg_sl;
    var ro: vec3f = _arg_ro;
    var rd: vec3f = _arg_rd;
    var phase: f32 = _arg_phase;
    var maxT: f32 = _arg_maxT;
    var isReflection: bool = _arg_isReflection;
    var hitT: f32 = _arg_hitT;
hitT = 1e6;
    var pk: f32 = fract((phase + sl.phaseOff));
    var t0: f32;
    var _t1 = evalSlashSlice(sl, ro, rd, pk, maxT, 0.0, select(0.52, 1.0, isReflection), isReflection, t0);
    var centerHit: vec4f = _t1.ret;
t0 = _t1.hitT;
hitT = t0;
if (isReflection) {
    return Res_evalVolumetricSlash(centerHit, hitT);
}
if ((t0 > 1e5)) {
    return Res_evalVolumetricSlash(vec4f(0.0), hitT);
}
    var tFront: f32;
    var tBack: f32;
    var _t2 = evalSlashSlice(sl, ro, rd, pk, maxT, 0.048, 0.34, false, tFront);
    var frontHit: vec4f = _t2.ret;
tFront = _t2.hitT;
    var _t3 = evalSlashSlice(sl, ro, rd, pk, maxT, (-0.048), 0.34, false, tBack);
    var backHit: vec4f = _t3.ret;
tBack = _t3.hitT;
hitT = min(t0, min(tFront, tBack));
    var rgb: vec3f = ((centerHit.rgb + frontHit.rgb) + backHit.rgb);
    var a: f32 = clamp(((centerHit.a + (frontHit.a * 0.65)) + (backHit.a * 0.65)), 0.0, 0.96);
return Res_evalVolumetricSlash(vec4f(rgb, a), hitT);
}

fn evalClashNexus(_arg_ro: vec3f, _arg_rd: vec3f, _arg_camRight: vec3f, _arg_camUp: vec3f, _arg_phase: f32, _arg_maxT: f32, _arg_isReflection: bool) -> vec3f {
    var ro: vec3f = _arg_ro;
    var rd: vec3f = _arg_rd;
    var camRight: vec3f = _arg_camRight;
    var camUp: vec3f = _arg_camUp;
    var phase: f32 = _arg_phase;
    var maxT: f32 = _arg_maxT;
    var isReflection: bool = _arg_isReflection;
    var camFwd: vec3f = normalize(cross(camRight, camUp));
    var denom: f32 = dot(rd, camFwd);
if ((abs(denom) < 0.05)) {
    return vec3f(0.0);
}
    var t: f32 = (dot((CENTER - ro), camFwd) / denom);
if (((t <= 0.08) || (t >= maxT))) {
    return vec3f(0.0);
}
    var P: vec3f = (ro + (rd * t));
    var floorFade: f32 = smoothstep(0.06, 0.40, P.y);
if ((floorFade <= 0.001)) {
    return vec3f(0.0);
}
    var rel: vec3f = (P - CENTER);
    var uv: vec2f = vec2f(dot(rel, camRight), dot(rel, camUp));
    var r: f32 = length(uv);
if ((r > 1.35)) {
    return vec3f(0.0);
}
    var beat: f32 = fract(((phase * 5.0) + 0.06));
    var hitPulse: f32 = (0.55 + (0.72 * exp(((-beat) * 7.5))));
    var swirlP: vec2f = ((rot2(((r * 2.6) - (phase * TAU))) * uv) * 3.4);
    var vortexNoise: f32 = select(warpedFbm(swirlP, ((phase * TAU) * 0.5)), fbm3(swirlP), isReflection);
    var vortexMask: f32 = (exp(((-r) * 3.4)) * smoothstep(0.28, 0.82, vortexNoise));
    var hotPinpoint: f32 = (exp(((-r) * 22.0)) * 1.45);
    var bladeCol: vec3f = vec3f(0.0);
    var bladeLum: f32 = 0.0;
for (var b: i32 = 0; (b < 3); b++) {
        var fb: f32 = f32(b);
        var bBeat: f32 = fract((((phase * 5.0) + (fb * 0.33)) + 0.04));
        var bEnv: f32 = (0.38 + (0.62 * exp(((-bBeat) * 5.5))));
        var bAng: f32 = select(select(1.02, 0.56, (b == 1)), (-0.78), (b == 0));
        var bu: vec2f = (rot2(bAng) * uv);
        var along: f32 = (smoothstep((-0.18), 0.14, bu.x) * (1.0 - smoothstep(0.55, 1.05, bu.x)));
        var halfW: f32 = mix(0.013, 0.0012, clamp(((bu.x + 0.18) / 1.22), 0.0, 1.0));
        var dBlade: f32 = (abs(bu.y) / max(halfW, 0.001));
        var core: f32 = ((exp(((-dBlade) * 3.2)) * along) * bEnv);
        var glow: f32 = (((exp(((-abs(bu.y)) * 52.0)) * along) * bEnv) * 0.22);
        var bc: vec3f = select(select(vec3f(1.0, 0.76, 0.24), vec3f(1.0, 0.36, 0.78), (b == 1)), vec3f(0.35, 0.88, 1.0), (b == 0));
    bladeCol += (mix(bc, vec3f(1.0, 0.98, 0.94), (core * 0.78)) * ((core * 1.35) + glow));
    bladeLum += (core * 0.85);
}
    var shockR: f32 = ((0.18 + (beat * 0.92)) + ((vortexNoise - 0.5) * 0.12));
    var shockWisp: f32 = (((exp(((-abs((r - shockR))) * 42.0)) * smoothstep(0.35, 0.80, vortexNoise)) * pow((1.0 - beat), 2.0)) * 0.62);
if ((_uniforms.light_mode == 1)) {
        var lum: f32 = (((((hotPinpoint * 0.45) + (vortexMask * 0.38)) + (shockWisp * 0.45)) + (bladeLum * 0.65)) * (0.7 + (0.3 * hitPulse)));
    return (vec3f(lum) * floorFade);
}
    var col: vec3f = (((((vec3f(1.0, 0.95, 0.82) * hotPinpoint) * hitPulse) + (((mix(vec3f(1.0, 0.52, 0.08), vec3f(0.14, 0.82, 1.0), smoothstep(0.3, 0.8, vortexNoise)) * vortexMask) * 0.85) * hitPulse)) + (vec3f(1.0, 0.72, 0.28) * shockWisp)) + (bladeCol * select(0.92, 0.55, isReflection)));
return (col * floorFade);
}

fn evalMetallicSparks(_arg_ro: vec3f, _arg_rd: vec3f, _arg_camRight: vec3f, _arg_camUp: vec3f, _arg_phase: f32, _arg_maxT: f32) -> vec3f {
    var ro: vec3f = _arg_ro;
    var rd: vec3f = _arg_rd;
    var camRight: vec3f = _arg_camRight;
    var camUp: vec3f = _arg_camUp;
    var phase: f32 = _arg_phase;
    var maxT: f32 = _arg_maxT;
    var camFwd: vec3f = normalize(cross(camRight, camUp));
    var denom: f32 = dot(rd, camFwd);
if ((abs(denom) < 0.05)) {
    return vec3f(0.0);
}
    var acc: vec3f = vec3f(0.0);
for (var layer: i32 = 0; (layer < 2); layer++) {
        var fl: f32 = f32(layer);
        var zOff: f32 = select((-0.22), 0.28, (layer == 0));
        var planeC: vec3f = (CENTER + (camFwd * zOff));
        var t: f32 = (dot((planeC - ro), camFwd) / denom);
    if (((t <= 0.1) || (t >= maxT))) {
        continue;
    }
        var P: vec3f = (ro + (rd * t));
        var floorFade: f32 = smoothstep(0.08, 0.46, P.y);
    if ((floorFade <= 0.001)) {
        continue;
    }
        var rel: vec3f = (P - planeC);
        var uv: vec2f = vec2f(dot(rel, camRight), dot(rel, camUp));
        var r: f32 = length(uv);
    if (((r < 0.10) || (r > 1.85))) {
        continue;
    }
        var cUV: vec2f = (rot2(((r * 0.26) * select(1.0, (-1.0), (layer == 1)))) * uv);
        var ang: f32 = atan2(cUV.y, cUV.x);
        var sectors: f32 = select(22.0, 28.0, (layer == 0));
        var secId: f32 = floor((((ang + PI) / TAU) * sectors));
        var h1: f32 = hash21(vec2f(secId, ((fl * 17.3) + 1.1)));
        var h2: f32 = hash21(vec2f(secId, ((fl * 31.7) + 6.7)));
        var h3: f32 = hash21(vec2f(secId, ((fl * 47.9) + 2.9)));
        var h4: f32 = hash21(vec2f(secId, ((fl * 61.1) + 9.3)));
    if ((h1 < 0.62)) {
        continue;
    }
        var sectorStep: f32 = (TAU / sectors);
        var secCenter: f32 = ((((secId + 0.5) + ((h4 - 0.5) * 0.45)) * sectorStep) - PI);
        var angDiff: f32 = abs((ang - secCenter));
    if ((angDiff > (sectorStep * 0.48))) {
        continue;
    }
        var speedMult: f32 = select(3.0, 2.0, (h2 < 0.45));
        var sp: f32 = fract(((phase * speedMult) + (h1 * 2.7)));
        var maxReach: f32 = (0.72 + ((1.05 * h3) * h3));
        var sparkR: f32 = (0.16 + (pow(sp, 0.68) * maxReach));
        var streakLen: f32 = (0.024 + ((0.068 * (1.0 - sp)) * (0.35 + (0.65 * h2))));
        var dAng: f32 = (angDiff * r);
        var dRad: f32 = abs((r - sparkR));
        var needle: f32 = (exp(((-dAng) * 260.0)) * exp(((-dRad) / max(streakLen, 0.006))));
        var hotHead: f32 = (exp(((-dAng) * 150.0)) * exp(((-abs((r - (sparkR + (streakLen * 0.42))))) * 135.0)));
        var env: f32 = ((smoothstep(0.0, 0.06, sp) * (1.0 - smoothstep(0.54, 1.0, sp))) * floorFade);
        var sCol: vec3f;
    if ((h3 < 0.66)) {
        sCol = mix(vec3f(1.0, 0.44, 0.05), vec3f(1.0, 0.84, 0.30), (1.0 - sp));
    }
    else {
        if ((h3 < 0.84)) {
            sCol = vec3f(0.16, 0.90, 1.0);
        }
        else {
            sCol = vec3f(1.0, 0.22, 0.64);
        }
    }
    if ((_uniforms.light_mode == 1)) {
        acc += vec3f((((needle * 0.38) + (hotHead * 0.60)) * env));
    }
    else {
        acc += ((((sCol * needle) * 1.45) + ((mix(sCol, vec3f(1.0, 0.99, 0.94), 0.78) * hotHead) * 1.85)) * env);
    }
}
return acc;
}

fn evalVFX(_arg_ro: vec3f, _arg_rd: vec3f, _arg_camRight: vec3f, _arg_camUp: vec3f, _arg_phase: f32, _arg_maxT: f32, _arg_isReflection: bool) -> vec3f {
    var ro: vec3f = _arg_ro;
    var rd: vec3f = _arg_rd;
    var camRight: vec3f = _arg_camRight;
    var camUp: vec3f = _arg_camUp;
    var phase: f32 = _arg_phase;
    var maxT: f32 = _arg_maxT;
    var isReflection: bool = _arg_isReflection;
    var rCol: array<vec4f, 5>;
    var rT: array<f32, 5>;
for (var k: i32 = 0; (k < 5); k++) {
        var _t4 = evalVolumetricSlash(getSlash(k), ro, rd, phase, maxT, isReflection, rT[k]);
    rCol[k] = _t4.ret;
    rT[k] = _t4.hitT;
}
    var camFwd: vec3f = normalize(cross(camRight, camUp));
    var coreT: f32 = (dot((CENTER - ro), camFwd) / (dot(rd, camFwd) + 1e-5));
    var behindCore: vec3f = vec3f(0.0);
    var frontCore: vec3f = vec3f(0.0);
    var frontAlpha: f32 = 0.0;
for (var k: i32 = 0; (k < 5); k++) {
    if (((rCol[k].a <= 0.0005) && (dot(rCol[k].rgb, vec3f(1.0)) <= 0.0005))) {
        continue;
    }
    if ((rT[k] < coreT)) {
        if ((_uniforms.light_mode == 1)) {
            frontCore = (mix(frontCore, rCol[k].rgb, (rCol[k].a * (1.0 - (frontAlpha * 0.42)))) + ((rCol[k].rgb * (1.0 - rCol[k].a)) * 0.16));
            frontAlpha = clamp((frontAlpha + (rCol[k].a * 0.55)), 0.0, 0.92);
        }
        else {
            frontCore += rCol[k].rgb;
            frontAlpha = clamp((frontAlpha + (rCol[k].a * 0.34)), 0.0, 0.74);
        }
    }
    else {
        if ((_uniforms.light_mode == 1)) {
            behindCore = max(behindCore, rCol[k].rgb);
        }
        else {
            behindCore += rCol[k].rgb;
        }
    }
}
    var coreCol: vec3f = evalClashNexus(ro, rd, camRight, camUp, phase, maxT, isReflection);
    var sparkCol: vec3f = select(evalMetallicSparks(ro, rd, camRight, camUp, phase, maxT), vec3f(0.0), isReflection);
if ((_uniforms.light_mode == 1)) {
        var base: vec3f = max(behindCore, (coreCol * 0.72));
        var res: vec3f = (mix(base, frontCore, clamp(frontAlpha, 0.0, 0.88)) + (frontCore * 0.20));
    res += (sparkCol * 0.48);
    return res;
}
return ((((behindCore * 0.92) + (coreCol * (1.0 - (frontAlpha * 0.25)))) + frontCore) + sparkCol);
}

fn evalArenaBackdrop(_arg_ro: vec3f, _arg_rd: vec3f, _arg_phase: f32) -> vec3f {
    var ro: vec3f = _arg_ro;
    var rd: vec3f = _arg_rd;
    var phase: f32 = _arg_phase;
    var elev: f32 = clamp(((rd.y * 0.5) + 0.5), 0.0, 1.0);
    var skyLow: vec3f = vec3f(0.0050, 0.0058, 0.0098);
    var skyHigh: vec3f = vec3f(0.0024, 0.0030, 0.0055);
    var col: vec3f = mix(skyLow, skyHigh, smoothstep(0.42, 0.92, elev));
    var horiz: f32 = max(length(rd.xz), 0.001);
    var wallT: f32 = (6.8 / horiz);
    var wallP: vec3f = (ro + (rd * wallT));
    var wallY: f32 = wallP.y;
    var wallAng: f32 = atan2(wallP.z, wallP.x);
    var spotCone: f32 = ((exp(((-abs(rd.x)) * 5.2)) * smoothstep(0.02, 0.62, rd.y)) * 0.015);
col += (vec3f(0.45, 0.60, 0.88) * spotCone);
    var ribV: f32 = smoothstep(0.93, 0.99, abs(sin((wallAng * 14.0))));
    var ribH: f32 = smoothstep(0.94, 0.99, abs(sin((wallY * 4.2))));
    var wallMask: f32 = (smoothstep((-0.01), 0.14, rd.y) * (1.0 - smoothstep(0.50, 0.82, rd.y)));
col += ((vec3f(0.0042, 0.0055, 0.0092) * ((ribV * 0.65) + (ribH * 0.55))) * wallMask);
    var lightSlot: f32 = (fract((((wallAng / TAU) * 14.0) + 0.5)) - 0.5);
    var dLight: f32 = length(vec2f((lightSlot * 4.0), ((wallY - 1.48) * 1.4)));
    var bokeh: f32 = ((exp((((-dLight) * dLight) * 58.0)) * 0.085) * wallMask);
col += (vec3f(0.66, 0.78, 1.0) * bokeh);
    var lowSlot: f32 = (fract(((wallAng / TAU) * 10.0)) - 0.5);
    var dLow: f32 = length(vec2f((lowSlot * 4.2), ((wallY - 0.18) * 3.6)));
    var lowGlow: f32 = ((exp((((-dLow) * dLow) * 40.0)) * 0.075) * smoothstep((-0.02), 0.08, rd.y));
col += (vec3f(0.84, 0.80, 0.96) * lowGlow);
    var toCenter: vec3f = normalize((CENTER - ro));
    var centerAlign: f32 = max(dot(rd, toCenter), 0.0);
    var beat: f32 = fract(((phase * 5.0) + 0.06));
    var hazePulse: f32 = (0.85 + (0.25 * exp(((-beat) * 6.0))));
if ((_uniforms.light_mode == 0)) {
    col += ((vec3f(0.012, 0.010, 0.016) * pow(centerAlign, 8.0)) * hazePulse);
}
else {
    if ((_uniforms.light_mode == 1)) {
        col = mix(vec3f(0.018), vec3f(0.006), smoothstep(0.0, 0.72, max(rd.y, 0.0)));
        col += (vec3f(0.014) * pow(centerAlign, 5.0));
    }
    else {
        if ((_uniforms.light_mode == 2)) {
                var keyAlign: f32 = max(dot(rd, normalize(vec3f(0.92, 0.18, 0.35))), 0.0);
            col += (vec3f(0.055, 0.038, 0.020) * pow(keyAlign, 8.0));
            col += (vec3f(0.012, 0.010, 0.008) * pow(centerAlign, 8.0));
        }
        else {
            if ((_uniforms.light_mode == 3)) {
                    var horizSoft: f32 = smoothstep((-0.02), 0.22, rd.y);
                col += ((vec3f(0.018, 0.046, 0.085) * pow(centerAlign, 9.0)) * horizSoft);
                col += ((vec3f(0.055, 0.115, 0.205) * pow(centerAlign, 24.0)) * horizSoft);
            }
        }
    }
}
return col;
}

fn evalArenaFloor(_arg_ro: vec3f, _arg_rd: vec3f, _arg_camRight: vec3f, _arg_camUp: vec3f, _arg_phase: f32, _arg_tFloor: f32) -> vec3f {
    var ro: vec3f = _arg_ro;
    var rd: vec3f = _arg_rd;
    var camRight: vec3f = _arg_camRight;
    var camUp: vec3f = _arg_camUp;
    var phase: f32 = _arg_phase;
    var tFloor: f32 = _arg_tFloor;
    var p: vec3f = (ro + (rd * tFloor));
    var r: f32 = length(p.xz);
    var ang: f32 = atan2(p.z, p.x);
    var grain1: f32 = fbm3((p.xz * 3.2));
    var grain2: f32 = vnoise(vec2f((ang * 20.0), (r * 7.0)));
    var plank: f32 = (0.5 + (0.5 * sin(((p.x * 10.0) + (grain1 * 0.5)))));
    var baseAlbedo: vec3f = mix(vec3f(0.0055, 0.0062, 0.0092), vec3f(0.010, 0.011, 0.015), ((grain1 * 0.6) + (plank * 0.4)));
    var ring1: f32 = exp(((-abs((r - 1.50))) * 48.0));
    var ring2: f32 = exp(((-abs((r - 2.12))) * 38.0));
    var ring3: f32 = exp(((-abs((r - 2.24))) * 32.0));
    var rings: f32 = clamp((((ring1 * 0.60) + (ring2 * 0.92)) + (ring3 * 0.72)), 0.0, 1.0);
    var ringCol: vec3f = select(vec3f(0.56, 0.40, 0.16), vec3f(0.12), (_uniforms.light_mode == 1));
    var N: vec3f = normalize(vec3f(((grain1 - 0.5) * 0.032), 1.0, ((grain2 - 0.5) * 0.032)));
    var ndv: f32 = max((-dot(rd, N)), 0.001);
    var fresnel: f32 = mix(0.24, 0.82, pow((1.0 - ndv), 3.0));
    var beat: f32 = fract(((phase * 5.0) + 0.06));
    var hitPulse: f32 = (0.72 + (0.42 * exp(((-beat) * 6.5))));
    var centerPool: f32 = (exp((((-r) * r) * 0.85)) * hitPulse);
    var directLight: vec3f = vec3f(0.0);
if ((_uniforms.light_mode == 0)) {
    directLight += ((vec3f(0.50, 0.32, 0.12) * centerPool) * 0.36);
    directLight += ((vec3f(0.05, 0.24, 0.40) * exp(((-abs((r - 1.32))) * 2.4))) * 0.14);
    directLight += ((vec3f(0.32, 0.05, 0.24) * exp(((-abs((r - 1.08))) * 2.8))) * 0.10);
    directLight += vec3f(0.0045, 0.0055, 0.0090);
}
else {
    if ((_uniforms.light_mode == 1)) {
        directLight += ((vec3f(0.12) * centerPool) + vec3f(0.018));
    }
    else {
        if ((_uniforms.light_mode == 2)) {
                var Lg: vec3f = normalize(vec3f(0.92, 0.18, 0.34));
                var H: vec3f = normalize((Lg - rd));
                var spec: f32 = pow(max(dot(N, H), 0.0), 48.0);
            directLight += (vec3f(0.85, 0.68, 0.45) * (0.04 + (spec * 0.65)));
            directLight += (((vec3f(0.28, 0.20, 0.10) * centerPool) * 0.25) + vec3f(0.006));
        }
        else {
            if ((_uniforms.light_mode == 3)) {
                    var Lb: vec3f = normalize(vec3f(0.0, 0.28, (-0.96)));
                    var H: vec3f = normalize((Lb - rd));
                    var spec: f32 = pow(max(dot(N, H), 0.0), 32.0);
                directLight += (vec3f(0.32, 0.62, 0.96) * (0.04 + (spec * 0.72)));
                directLight += (((vec3f(0.24, 0.30, 0.40) * centerPool) * 0.22) + vec3f(0.005));
            }
        }
    }
}
    var floorCol: vec3f = ((baseAlbedo * (1.0 + (directLight * 2.8))) + (directLight * 0.16));
floorCol += ((ringCol * rings) * (0.14 + (0.38 * centerPool)));
    var rdRef: vec3f = reflect(rd, N);
    var refUp: vec3f = vec3f(0.0, 1.0, 0.0);
    var refRight: vec3f = normalize(cross(rdRef, refUp));
refUp = normalize(cross(refRight, rdRef));
    var vfxRef: vec3f = evalVFX(p, rdRef, refRight, refUp, phase, 20.0, true);
    var gloss: f32 = (mix(0.68, 0.96, (1.0 - (grain1 * 0.45))) * exp(((-r) * 0.18)));
    var refGain: f32 = select(0.80, 0.46, (_uniforms.light_mode == 1));
floorCol += (((vfxRef * fresnel) * gloss) * refGain);
    var fog: f32 = (1.0 - exp(((-tFloor) * 0.09)));
    var fogCol: vec3f = select(vec3f(0.0042, 0.0050, 0.0085), vec3f(0.014), (_uniforms.light_mode == 1));
floorCol = mix(floorCol, fogCol, clamp(fog, 0.0, 0.88));
return floorCol;
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let _fc = vec2f(frag_coord.x, _uniforms.res.y - frag_coord.y);
    var uv: vec2f = ((_fc.xy - (0.5 * _uniforms.res.xy)) / _uniforms.res.y);
    var phase: f32 = fract((_uniforms.time / 3.0));
    var beat: f32 = fract(((phase * 5.0) + 0.06));
    var shakeEnv: f32 = (exp(((-beat) * 14.0)) * 0.010);
    var microShake: vec2f = (vec2f(sin(((phase * TAU) * 15.0)), cos(((phase * TAU) * 20.0))) * shakeEnv);
    var ro: vec3f;
    var ta: vec3f;
    var fov: f32;
if ((_uniforms.cam_mode == 1)) {
    ro = vec3f((0.32 + (0.04 * sin((phase * TAU)))), (1.26 + (0.02 * cos((phase * TAU)))), 1.70);
    ta = vec3f(0.02, 1.24, 0.0);
    fov = 1.62;
}
else {
    ro = vec3f((0.05 * sin((phase * TAU))), (0.82 + (0.02 * cos((phase * TAU)))), 3.62);
    ta = vec3f(0.0, 1.15, 0.0);
    fov = 1.28;
}
ro = vec3f((((ro).xy) + (microShake)).x, (((ro).xy) + (microShake)).y, (ro).z);
    var camFwd: vec3f = normalize((ta - ro));
    var camRight: vec3f = normalize(cross(camFwd, vec3f(0.0, 1.0, 0.0)));
    var camUp: vec3f = normalize(cross(camRight, camFwd));
    var rd: vec3f = normalize((((camFwd * fov) + (camRight * uv.x)) + (camUp * uv.y)));
    var tFloor: f32 = 1e6;
    var hitFloor: bool = false;
if ((rd.y < (-0.0005))) {
        var tf: f32 = ((-ro.y) / rd.y);
    if (((tf > 0.05) && (tf < 32.0))) {
        tFloor = tf;
        hitFloor = true;
    }
}
    var bg: vec3f = select(evalArenaBackdrop(ro, rd, phase), evalArenaFloor(ro, rd, camRight, camUp, phase, tFloor), hitFloor);
    var vfx: vec3f = evalVFX(ro, rd, camRight, camUp, phase, tFloor, false);
    var col: vec3f = select((bg + vfx), (bg + (vfx * 0.85)), (_uniforms.light_mode == 1));
    var vig: f32 = (1.0 - (0.14 * dot(uv, uv)));
col *= clamp(vig, 0.82, 1.0);
    var peak: f32 = max(col.r, max(col.g, col.b));
col *= (1.0 / (1.0 + (0.16 * peak)));
col = (acesFilm((col * 1.06)) * 0.965);
col = pow(clamp(col, vec3f(0.0), vec3f(1.0)), vec3f((1.0 / 2.2)));
if ((_uniforms.light_mode == 1)) {
        var g: f32 = dot(col, vec3f(0.2126, 0.7152, 0.0722));
    col = vec3f(g);
}
return vec4f(col, 1.0);
}

