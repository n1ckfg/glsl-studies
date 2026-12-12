// Ported from vfx_animated/lib/06_rising_phoenix_wing_flare.glsl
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

struct Res_evalPlumeTier {
    mask: f32,
    rachis: f32,
    crease: f32,
    tipT: f32,
};

struct Res_mapGraySculpt {
    ret: f32,
    matId: i32,
    detail: f32,
};

const PI: f32 = 3.14159265359;

const TAU: f32 = 6.28318530718;

struct AnimState {
    phase: f32,
    tauP: f32,
    wingOpen: f32,
    wingLag: f32,
    hoverY: f32,
    flare: f32,
    cyc: vec2f,
    cyc2: vec2f,
};

var<private> gAnim: AnimState;

fn initAnim() {
    var p: f32 = fract((_uniforms.time / 3.0));
    var tp: f32 = (TAU * p);
gAnim.phase = p;
gAnim.tauP = tp;
gAnim.wingOpen = sin((tp - (0.15 * TAU)));
gAnim.wingLag = sin((tp - (0.24 * TAU)));
gAnim.hoverY = (0.08 * sin((tp - (0.18 * TAU))));
gAnim.flare = (0.5 + (0.5 * gAnim.wingOpen));
gAnim.cyc = vec2f(cos(tp), sin(tp));
gAnim.cyc2 = vec2f(cos((tp * 2.0)), sin((tp * 2.0)));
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

fn vnoise2(_arg_p: vec2f) -> f32 {
    var p: vec2f = _arg_p;
    var i: vec2f = floor(p);
    var f: vec2f = fract(p);
    var u: vec2f = ((f * f) * (3.0 - (2.0 * f)));
    var a: f32 = hash21(i);
    var b: f32 = hash21((i + vec2f(1.0, 0.0)));
    var c: f32 = hash21((i + vec2f(0.0, 1.0)));
    var d: f32 = hash21((i + vec2f(1.0, 1.0)));
return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

fn fbm2(_arg_p: vec2f) -> f32 {
    var p: vec2f = _arg_p;
    var v: f32 = 0.0;
    var a: f32 = 0.5;
    var m: mat2x2f = mat2x2f(0.80, (-0.60), 0.60, 0.80);
for (var i: i32 = 0; (i < 4); i++) {
    v += (a * vnoise2(p));
    p = (((m * p) * 2.03) + vec2f(17.1, 31.7));
    a *= 0.5;
}
return v;
}

fn fbm2Fast(_arg_p: vec2f) -> f32 {
    var p: vec2f = _arg_p;
    var v: f32 = 0.0;
    var a: f32 = 0.55;
    var m: mat2x2f = mat2x2f(0.80, (-0.60), 0.60, 0.80);
for (var i: i32 = 0; (i < 3); i++) {
    v += (a * vnoise2(p));
    p = (((m * p) * 2.05) + vec2f(13.3, 27.9));
    a *= 0.48;
}
return v;
}

fn fireWarp(_arg_p: vec2f, _arg_freq: f32, _arg_amp: f32) -> vec2f {
    var p: vec2f = _arg_p;
    var freq: f32 = _arg_freq;
    var amp: f32 = _arg_amp;
    var q: vec2f = (p * freq);
    var n1: f32 = fbm2Fast((q + (gAnim.cyc * 0.85)));
    var n2: f32 = fbm2Fast(((q + vec2f(5.2, 1.3)) + (gAnim.cyc2 * 0.55)));
return (vec2f((n1 - 0.5), (n2 - 0.5)) * amp);
}

fn firePalette(_arg_t: f32) -> vec3f {
    var t: f32 = _arg_t;
t = clamp(t, 0.0, 1.0);
    var c0: vec3f = vec3f(0.08, 0.008, 0.006);
    var c1: vec3f = vec3f(0.56, 0.028, 0.006);
    var c2: vec3f = vec3f(0.98, 0.210, 0.015);
    var c3: vec3f = vec3f(1.00, 0.600, 0.090);
    var c4: vec3f = vec3f(1.00, 0.930, 0.660);
    var col: vec3f = mix(c0, c1, smoothstep(0.00, 0.26, t));
col = mix(col, c2, smoothstep(0.26, 0.54, t));
col = mix(col, c3, smoothstep(0.54, 0.80, t));
col = mix(col, c4, smoothstep(0.80, 1.00, t));
return col;
}

fn haloCenter() -> vec3f {
return vec3f(0.0, (2.52 + gAnim.hoverY), 0.0);
}

struct WingField {
    density: f32,
    temp: f32,
    smokeOcc: f32,
    sculptH: f32,
    barbDetail: f32,
};

fn evalPlumeTier(_arg_uSweep: f32, _arg_vChord: f32, _arg_dz: f32, _arg_count: f32, _arg_vStart: f32, _arg_vEnd: f32, _arg_zOff: f32, _arg_thickness: f32, _arg_stagger: f32, _arg_mask: f32, _arg_rachis: f32, _arg_crease: f32, _arg_tipT: f32) -> Res_evalPlumeTier {
    var uSweep: f32 = _arg_uSweep;
    var vChord: f32 = _arg_vChord;
    var dz: f32 = _arg_dz;
    var count: f32 = _arg_count;
    var vStart: f32 = _arg_vStart;
    var vEnd: f32 = _arg_vEnd;
    var zOff: f32 = _arg_zOff;
    var thickness: f32 = _arg_thickness;
    var stagger: f32 = _arg_stagger;
    var mask: f32 = _arg_mask;
    var rachis: f32 = _arg_rachis;
    var crease: f32 = _arg_crease;
    var tipT: f32 = _arg_tipT;
    var slant: f32 = (((0.42 * vChord) + ((0.10 * vChord) * vChord)) * mix(1.05, 0.38, smoothstep(0.45, 0.96, uSweep)));
    var uCurved: f32 = (uSweep - slant);
    var fPos: f32 = ((uCurved * count) + stagger);
    var fId: f32 = floor(fPos);
    var fLoc: f32 = (fract(fPos) - 0.5);
    var rnd: f32 = hash11(((fId * 17.3) + count));
    var lenVar: f32 = (0.80 + (0.34 * rnd));
    var vS: f32 = (vStart - (0.10 * hash11(((fId * 31.7) + count))));
    var cLen: f32 = max(0.08, ((vEnd - vS) * lenVar));
tipT = ((vChord - vS) / cLen);
    var bladeHalfW: f32 = (0.64 * pow(max(0.0, (1.0 - pow(clamp(tipT, 0.0, 1.0), 1.30))), 0.58));
    var barbSplit: f32 = (1.0 - ((0.18 * smoothstep(0.55, 0.95, sin(((tipT * 24.0) + (fId * 3.1))))) * smoothstep(0.22, 0.85, tipT)));
bladeHalfW *= barbSplit;
    var vaneN: f32 = (abs(fLoc) / max(bladeHalfW, 0.01));
    var radialMask: f32 = (smoothstep((-0.08), 0.12, tipT) * smoothstep(1.06, 0.78, tipT));
    var lateralMask: f32 = smoothstep(1.14, 0.34, vaneN);
    var zShingle: f32 = ((zOff + (0.018 * fLoc)) + (0.014 * sin((fId * 2.1))));
    var zMask: f32 = exp((-pow(((dz - zShingle) / max(thickness, 0.02)), 2.0)));
mask = ((radialMask * lateralMask) * zMask);
rachis = ((exp((((-fLoc) * fLoc) * 24.0)) * smoothstep(1.0, 0.10, tipT)) * mask);
crease = (((smoothstep(0.24, 0.50, fLoc) * smoothstep(0.95, 0.18, tipT)) * radialMask) * zMask);
    return Res_evalPlumeTier(mask, rachis, crease, tipT);
}

fn evalWingField(_arg_p: vec3f, _arg_isGray: bool) -> WingField {
    var p: vec3f = _arg_p;
    var isGray: bool = _arg_isGray;
    var wf: WingField;
wf.density = 0.0;
wf.temp = 0.0;
wf.smokeOcc = 0.0;
wf.sculptH = 0.0;
wf.barbDetail = 0.0;
    var q: vec3f = vec3f(abs(p.x), p.y, p.z);
    var pivot: vec3f = vec3f(0.22, (2.36 + gAnim.hoverY), 0.0);
    var rel: vec3f = (q - pivot);
    var spread: f32 = (0.83 + (0.19 * gAnim.wingOpen));
rel = vec3f(((rel).x) / (spread), (rel).y, (rel).z);
    var spanFactor: f32 = smoothstep(0.0, 2.35, rel.x);
    var tipFactor: f32 = smoothstep(0.55, 2.45, rel.x);
rel = vec3f((rel).x, ((rel).y) - ((((0.24 * gAnim.wingOpen) * spanFactor) + ((0.16 * gAnim.wingLag) * tipFactor))), (rel).z);
    var wingZ: f32 = (((((-0.36) * gAnim.wingOpen) * spanFactor) + ((0.22 * gAnim.wingLag) * tipFactor)) + ((0.18 * tipFactor) * smoothstep(0.4, (-1.6), rel.y)));
    var dz: f32 = (rel.z - wingZ);
if ((abs(dz) > 0.45)) {
    return wf;
}
    var lowDrop: f32 = (log((1.0 + exp(((0.20 - rel.y) * 2.0)))) * 0.5);
    var scytheBend: f32 = (((0.24 * lowDrop) * lowDrop) * smoothstep(0.50, 1.95, rel.x));
    var wq: vec2f = vec2f((rel.x + scytheBend), rel.y);
    var u: f32 = (wq.x / 2.28);
if (((u < (-0.04)) || (u > 1.08))) {
    return wf;
}
    var uC: f32 = clamp(u, 0.0, 1.0);
    var yTop: f32 = ((0.02 + ((0.94 * sin(((pow(uC, 0.58) * PI) * 0.92))) * (1.0 - (0.24 * uC)))) - (0.88 * pow(uC, 2.05)));
    var crestJut: f32 = (((0.12 * pow((0.5 + (0.5 * sin(((uC * 32.0) - 0.6)))), 2.0)) * smoothstep(0.06, 0.24, uC)) * smoothstep(0.92, 0.48, uC));
    var endTaper: f32 = (smoothstep((-0.02), 0.10, u) * smoothstep(1.04, 0.78, u));
    var chordLen: f32 = (((0.56 + (0.68 * sin(((uC * PI) * 0.88)))) + (0.36 * exp((-pow(((uC - 0.72) / 0.22), 2.0))))) * (0.20 + (0.80 * endTaper)));
    var v: f32 = ((yTop - wq.y) / max(chordLen, 0.08));
if (((v < ((-0.26) - crestJut)) || (v > 1.42))) {
    return wf;
}
    var tipCurlMask: f32 = (smoothstep(0.18, 1.08, v) + (0.55 * smoothstep(0.22, (-0.16), v)));
    var warp: vec2f = vec2f(0.0);
    var flameWisp: f32 = 0.0;
if ((!isGray)) {
        var noiseP: vec2f = vec2f(((uC * 6.0) + (sign(p.x) * 2.3)), (v * 4.2));
    warp = fireWarp(noiseP, 1.0, (0.16 * tipCurlMask));
        var wispP: vec2f = vec2f(((uC * 13.0) + (sign(p.x) * 3.1)), (v * 5.8));
    flameWisp = fbm2Fast((wispP + (gAnim.cyc * 1.15)));
}
    var uW: f32 = clamp((uC + (warp.x * 0.36)), 0.0, 1.0);
    var vW: f32 = (v + (warp.y * 0.52));
    var m0: f32;
    var r0: f32;
    var cr0: f32;
    var t0: f32;
    var _t1 = evalPlumeTier(uW, vW, dz, 11.0, 0.14, 1.08, (-0.025), 0.058, 0.00, m0, r0, cr0, t0);
m0 = _t1.mask;
r0 = _t1.rachis;
cr0 = _t1.crease;
t0 = _t1.tipT;
    var m1: f32;
    var r1: f32;
    var cr1: f32;
    var t1: f32;
    var _t2 = evalPlumeTier(uW, vW, dz, 12.0, 0.02, 0.68, 0.025, 0.055, 0.50, m1, r1, cr1, t1);
m1 = _t2.mask;
r1 = _t2.rachis;
cr1 = _t2.crease;
t1 = _t2.tipT;
    var m2: f32;
    var r2: f32;
    var cr2: f32;
    var t2: f32;
    var _t3 = evalPlumeTier(uW, vW, dz, 11.0, ((-0.04) - crestJut), 0.40, 0.065, 0.052, 0.25, m2, r2, cr2, t2);
m2 = _t3.mask;
r2 = _t3.rachis;
cr2 = _t3.crease;
t2 = _t3.tipT;
    var diagPhase: f32 = ((uW * 11.0) - (0.42 * vW));
    var barbAng: f32 = sin(((vW * 48.0) - (abs((fract(diagPhase) - 0.5)) * 14.0)));
    var silkyTex: f32 = (0.5 + (0.5 * barbAng));
    var fineFire: f32 = select(fbm2Fast((vec2f(((uW * 18.0) + (sign(p.x) * 1.7)), (vW * 8.5)) + (gAnim.cyc * 0.9))), silkyTex, isGray);
    var tipTendrils: f32 = 0.0;
if ((!isGray)) {
        var lowerEnv: f32 = (smoothstep(0.55, 0.94, v) * smoothstep(1.40, 0.96, v));
        var upperEnv: f32 = ((smoothstep(0.16, (-0.04), v) * smoothstep((-0.26), (-0.05), v)) * 0.68);
        var zTend: f32 = exp((((-dz) * dz) / 0.014));
    tipTendrils = (((((lowerEnv + upperEnv) * zTend) * smoothstep(0.36, 0.82, flameWisp)) * endTaper) * 0.78);
}
    var wingMask: f32 = ((max(max(m0, (m1 * 1.06)), (m2 * 1.12)) * smoothstep((-0.02), 0.06, u)) * smoothstep(1.04, 0.90, u));
    var totalD: f32 = ((wingMask * (0.82 + (0.28 * fineFire))) + tipTendrils);
    var rootDist: f32 = length(((q.xy - vec2f(0.24, (2.38 + gAnim.hoverY))) * vec2f(0.88, 1.15)));
    var rootHeat: f32 = (exp((((-rootDist) * rootDist) * 1.95)) * 0.56);
    var innerSpan: f32 = (smoothstep(0.85, 0.04, uC) * 0.30);
    var midGold: f32 = ((smoothstep(0.92, 0.25, vW) * smoothstep(0.95, 0.18, uC)) * 0.16);
    var rachisGlow: f32 = (((r0 * 0.20) + (r1 * 0.24)) + (r2 * 0.22));
    var tipFlare: f32 = ((smoothstep(0.76, 1.04, t0) * m0) * 0.24);
    var outerCrimson: f32 = ((smoothstep(0.35, 0.95, uC) * 0.28) + (smoothstep(0.45, 1.05, vW) * 0.16));
    var temp: f32 = clamp((((((((0.26 + rootHeat) + innerSpan) + midGold) + rachisGlow) + tipFlare) - outerCrimson) + ((fineFire - 0.5) * 0.24)), 0.06, 0.99);
if (((tipTendrils > 0.05) && (wingMask < 0.25))) {
    temp = mix(0.22, 0.80, flameWisp);
}
    var creaseOcc: f32 = (clamp((((cr0 * 0.32) + (cr1 * 0.22)) + (cr2 * 0.12)), 0.0, 0.45) * smoothstep(0.15, 0.65, vW));
temp *= (1.0 - (0.16 * creaseOcc));
wf.density = (totalD * (0.88 + (0.22 * gAnim.flare)));
wf.temp = temp;
wf.smokeOcc = (creaseOcc * 0.45);
wf.sculptH = wingMask;
wf.barbDetail = ((silkyTex * 0.65) + (((r0 + r1) + r2) * 0.55));
return wf;
}

struct HelixField {
    density: f32,
    temp: f32,
    smokeOcc: f32,
    sculptH: f32,
};

fn helixRadius(_arg_h: f32) -> f32 {
    var h: f32 = _arg_h;
    var base: f32 = (0.16 + (0.48 * sin((clamp(h, 0.0, 1.0) * PI))));
    var wave: f32 = (1.0 + (0.09 * sin(((h * 11.0) - (gAnim.tauP * 2.0)))));
return (base * wave);
}

fn evalHelixField(_arg_p: vec3f, _arg_isGray: bool) -> HelixField {
    var p: vec3f = _arg_p;
    var isGray: bool = _arg_isGray;
    var hf: HelixField;
hf.density = 0.0;
hf.temp = 0.0;
hf.smokeOcc = 0.0;
hf.sculptH = 0.0;
    var maxH: f32 = (2.26 + gAnim.hoverY);
if (((p.y < 0.0) || (p.y > (maxH + 0.18)))) {
    return hf;
}
    var rXZ: f32 = length(p.xz);
if ((rXZ > 1.25)) {
    return hf;
}
    var h: f32 = clamp((p.y / maxH), 0.0, 1.0);
    var R: f32 = helixRadius(h);
    var turns: f32 = 14.5;
    var theta0: f32 = ((h * turns) - (gAnim.tauP * 2.0));
    var ang: f32 = atan2(p.z, p.x);
    var dAng: f32 = (glslModS(((ang - theta0) + PI), TAU) - PI);
    var pitchPerRad: f32 = (maxH / turns);
    var vOff: f32 = (dAng * pitchPerRad);
    var rOff: f32 = (rXZ - R);
    var ribUV: vec2f = (rot2(0.32) * vec2f(rOff, vOff));
    var turb: f32 = 0.5;
if ((!isGray)) {
        var flowUV: vec2f = vec2f(((h * 7.0) - (gAnim.phase * 2.0)), (ang * 1.5));
        var w: vec2f = fireWarp(vec2f((h * 6.5), ((ang * 1.2) + (vOff * 3.0))), 1.0, 0.055);
    ribUV += (w * smoothstep(0.0, 0.12, h));
    turb = fbm2Fast((vec2f((h * 11.0), ((vOff * 16.0) + (ang * 2.0))) + (gAnim.cyc2 * 0.9)));
}
    var env: f32 = (smoothstep(0.0, 0.06, h) * smoothstep(1.0, 0.86, h));
    var ribW: f32 = ((0.052 + (0.088 * sin((h * PI)))) * env);
    var ribT: f32 = ((0.022 + (0.018 * sin((h * PI)))) * env);
    var coreMask: f32 = exp(((-pow((ribUV.x / max(ribT, 0.008)), 2.0)) - pow((ribUV.y / max(ribW, 0.012)), 2.0)));
    var filament1: f32 = pow((0.5 + (0.5 * sin((((ribUV.y * 58.0) + (h * 18.0)) - (gAnim.tauP * 2.0))))), 3.0);
    var filament2: f32 = pow((0.5 + (0.5 * sin((((ribUV.y * 32.0) - (h * 24.0)) + (gAnim.tauP * 2.0))))), 2.0);
    var edgeWisp: f32 = (smoothstep(0.35, 0.85, turb) * exp(((-pow((ribUV.x / max((ribT * 2.6), 0.02)), 2.0)) - pow((ribUV.y / max((ribW * 1.7), 0.025)), 2.0))));
    var R2: f32 = ((R * 1.32) + (0.05 * sin(((h * 9.0) - (gAnim.tauP * 3.0)))));
    var theta1: f32 = (((h * 19.5) - (gAnim.tauP * 3.0)) + 1.4);
    var dAng1: f32 = (glslModS(((ang - theta1) + PI), TAU) - PI);
    var vOff1: f32 = (dAng1 * (maxH / 19.5));
    var rOff1: f32 = (rXZ - R2);
    var whipEnv: f32 = (smoothstep(0.05, 0.18, h) * smoothstep(0.92, 0.72, h));
    var whipMask: f32 = (exp(((-((rOff1 * rOff1) + (vOff1 * vOff1))) / 0.00028)) * whipEnv);
if (isGray) {
        var ridge: f32 = (0.75 + (0.25 * filament1));
    hf.sculptH = max((coreMask * ridge), (whipMask * 0.9));
    hf.density = hf.sculptH;
    return hf;
}
    var ribbonD: f32 = ((((coreMask * ((0.45 + (0.85 * filament1)) + (0.45 * filament2))) * (0.65 + (0.65 * turb))) + (edgeWisp * 0.48)) + (whipMask * 1.15));
    var temp: f32 = clamp((((((0.24 + (0.52 * filament1)) + (0.22 * coreMask)) + (0.26 * (turb - 0.35))) + (0.20 * (1.0 - h))) + (0.42 * whipMask)), 0.08, 0.99);
hf.density = (ribbonD * (0.88 + (0.24 * gAnim.flare)));
hf.temp = temp;
hf.smokeOcc = ((edgeWisp * 0.42) * (1.0 - coreMask));
hf.sculptH = max(coreMask, whipMask);
return hf;
}

fn sdSolarHalo(_arg_p: vec3f) -> f32 {
    var p: vec3f = _arg_p;
    var q: vec3f = (p - haloCenter());
    var r3: f32 = length(q);
if ((r3 > 0.82)) {
    return (r3 - 0.60);
}
    var rXY: f32 = length(q.xy);
    var ringR: f32 = 0.235;
    var dRing: f32 = (length(vec2f((rXY - ringR), q.z)) - 0.015);
    var dInner: f32 = (length(vec2f((rXY - 0.160), q.z)) - 0.006);
    var ang: f32 = atan2(q.y, q.x);
    var nSpikes: f32 = 16.0;
    var sector: f32 = (TAU / nSpikes);
    var id: f32 = floor(((ang + (0.5 * sector)) / sector));
    var localA: f32 = (glslModS((ang + (0.5 * sector)), sector) - (0.5 * sector));
    var topBoost: f32 = smoothstep(0.80, 1.0, sin(ang));
    var altLen: f32 = select(0.55, 1.0, (glslModS(id, 2.0) < 0.5));
    var pulse: f32 = (0.88 + (0.18 * sin(((gAnim.tauP - (0.15 * TAU)) + (id * 1.57)))));
    var spikeLen: f32 = (((0.145 * altLen) + (0.165 * topBoost)) * pulse);
    var radial: f32 = (rXY - ringR);
    var sT: f32 = clamp((radial / max(spikeLen, 0.01)), 0.0, 1.0);
    var halfAngleW: f32 = ((0.015 + (0.007 * topBoost)) * pow((1.0 - sT), 1.25));
    var latSpike: f32 = ((abs(localA) * max(rXY, ringR)) - halfAngleW);
    var axSpike: f32 = max((-radial), (radial - spikeLen));
    var dSpike2: f32 = (length(max(vec2f(latSpike, axSpike), vec2f(0.0))) + min(max(latSpike, axSpike), 0.0));
    var dSpike: f32 = (length(max(vec2f(dSpike2, (abs(q.z) - (0.010 * (1.0 - (0.65 * sT))))), vec2f(0.0))) + min(max(dSpike2, (abs(q.z) - (0.010 * (1.0 - (0.65 * sT))))), 0.0));
return (min(min(dRing, dInner), dSpike) * 0.85);
}

fn sdArenaRailing(_arg_p: vec3f) -> f32 {
    var p: vec3f = _arg_p;
    var r: f32 = length(p.xz);
    var dr: f32 = abs((r - 3.65));
if ((((dr > 0.35) || (p.y > 0.60)) || (p.y < (-0.1)))) {
    return (max((dr - 0.15), (p.y - 0.45)) + 0.05);
}
    var dTop: f32 = (length(vec2f((r - 3.65), (p.y - 0.34))) - 0.020);
    var dMid: f32 = (length(vec2f((r - 3.65), (p.y - 0.19))) - 0.012);
    var ang: f32 = atan2(p.z, p.x);
    var sec: f32 = (TAU / 28.0);
    var la: f32 = (glslModS((ang + (0.5 * sec)), sec) - (0.5 * sec));
    var pq: vec3f = vec3f((r - 3.65), (p.y - 0.18), (la * 3.65));
    var bp: vec3f = (abs(pq) - vec3f(0.022, 0.18, 0.022));
    var dPost: f32 = (length(max(bp, vec3f(0.0))) + min(max(bp.x, max(bp.y, bp.z)), 0.0));
return min(min(dTop, dMid), dPost);
}

fn mapGraySculpt(_arg_p: vec3f, _arg_matId: i32, _arg_detail: f32) -> Res_mapGraySculpt {
    var p: vec3f = _arg_p;
    var matId: i32 = _arg_matId;
    var detail: f32 = _arg_detail;
matId = 0;
detail = 0.5;
    var best: f32 = 1e5;
    var wf: WingField = evalWingField(p, true);
    var dWing: f32 = ((0.34 - wf.sculptH) * 0.095);
    var wc: vec3f = haloCenter();
    var wq: vec3f = (abs((vec3f(abs(p.x), p.y, p.z) - (wc + vec3f(1.35, (-0.25), 0.0)))) - vec3f(1.55, 1.85, 0.65));
    var dWingBox: f32 = (length(max(wq, vec3f(0.0))) + min(max(wq.x, max(wq.y, wq.z)), 0.0));
dWing = max(dWing, dWingBox);
if ((dWing < best)) {
    best = dWing;
    matId = 1;
    detail = wf.barbDetail;
}
    var dHalo: f32 = sdSolarHalo(p);
if ((dHalo < best)) {
    best = dHalo;
    matId = 2;
    detail = 1.0;
}
    var hf: HelixField = evalHelixField(p, true);
    var dHelix: f32 = ((0.32 - hf.sculptH) * 0.085);
    var rXZ: f32 = length(p.xz);
    var maxH: f32 = (2.26 + gAnim.hoverY);
    var dHxBox: f32 = max((rXZ - 1.15), max((-p.y), (p.y - maxH)));
dHelix = max(dHelix, dHxBox);
if ((dHelix < best)) {
    best = dHelix;
    matId = 3;
    detail = hf.sculptH;
}
if ((_uniforms.cam_mode == 0)) {
        var dRail: f32 = sdArenaRailing(p);
    if ((dRail < best)) {
        best = dRail;
        matId = 4;
        detail = 0.25;
    }
}
return Res_mapGraySculpt(best, matId, detail);
}

fn mapGrayDist(_arg_p: vec3f) -> f32 {
    var p: vec3f = _arg_p;
    var m: i32;
    var det: f32;
    var _t4 = mapGraySculpt(p, m, det);
m = _t4.matId;
det = _t4.detail;
return _t4.ret;
}

fn calcGrayNormal(_arg_p: vec3f) -> vec3f {
    var p: vec3f = _arg_p;
    let h: f32 = 0.0030;
    let k: vec2f = vec2f(1.0, (-1.0));
return normalize(((((k.xyy * mapGrayDist((p + (k.xyy * h)))) + (k.yyx * mapGrayDist((p + (k.yyx * h))))) + (k.yxy * mapGrayDist((p + (k.yxy * h))))) + (k.xxx * mapGrayDist((p + (k.xxx * h))))));
}

fn shadeFloor(_arg_p: vec3f, _arg_rd: vec3f) -> vec3f {
    var p: vec3f = _arg_p;
    var rd: vec3f = _arg_rd;
    var r: f32 = length(p.xz);
    var ang: f32 = atan2(p.z, p.x);
    var radialSeam: f32 = abs(sin((ang * 6.0)));
    var ringSeam1: f32 = abs((r - 0.76));
    var ringSeam2: f32 = abs((r - 1.18));
    var ringSeam3: f32 = abs((r - 1.62));
    var ringSeam4: f32 = abs((r - 2.35));
    var groove: f32 = smoothstep(0.018, 0.003, min(min(ringSeam1, ringSeam2), min(ringSeam3, ringSeam4)));
groove = max(groove, (smoothstep(0.025, 0.005, (radialSeam * max(r, 0.35))) * smoothstep(0.45, 0.65, r)));
    var stoneN: f32 = fbm2((p.xz * 2.8));
    var n: vec3f = normalize(vec3f(((vnoise2((p.xz * 9.0)) - 0.5) * 0.032), 1.0, ((vnoise2(((p.xz * 9.0) + 13.7)) - 0.5) * 0.032)));
    var corePool: f32 = exp((((-r) * r) * 7.5));
    var swirlN: f32 = fbm2Fast((vec2f(((ang * 2.0) + (r * 3.5)), (r * 4.0)) + (gAnim.cyc * 0.8)));
    var ring1: f32 = exp((-pow(((r - 0.56) / 0.032), 2.0)));
    var ring2: f32 = exp((-pow(((r - 0.94) / 0.036), 2.0)));
    var ring3: f32 = exp((-pow(((r - 1.36) / 0.024), 2.0)));
    var ringOuter: f32 = (exp((-pow(((r - 1.85) / 0.016), 2.0))) * 0.45);
    var seg: f32 = (0.65 + (0.35 * sin(((ang * 8.0) - (gAnim.tauP * 2.0)))));
    var pulseR: f32 = (fract((gAnim.phase * 2.0)) * 1.75);
    var pulseFade: f32 = sin((PI * fract((gAnim.phase * 2.0))));
    var pulseWave: f32 = ((exp((-pow(((r - pulseR) / 0.085), 2.0))) * pulseFade) * 0.72);
    var ringEnergy: f32 = ((((((corePool * (0.95 + (0.40 * swirlN))) + (ring1 * 1.18)) + (ring2 * (0.96 * seg))) + (ring3 * 0.74)) + ringOuter) + pulseWave);
ringEnergy *= (0.85 + (0.25 * gAnim.flare));
if ((_uniforms.light_mode == 1)) {
        var base: f32 = (mix(0.14, 0.22, stoneN) * (1.0 - (0.45 * groove)));
        var ridgeL: f32 = (((((0.32 * ring1) + (0.26 * ring2)) + (0.20 * ring3)) + (0.18 * corePool)) + (0.10 * pulseWave));
        var distFade: f32 = exp(((-r) * 0.18));
        var L: vec3f = normalize(vec3f(0.45, 0.80, 0.40));
        var diff: f32 = max(dot(n, L), 0.0);
        var val: f32 = (((base * (0.55 + (0.60 * diff))) + ridgeL) * (0.45 + (0.55 * distFade)));
    return vec3f(val);
}
    var floorBase: vec3f = mix(vec3f(0.008, 0.010, 0.020), vec3f(0.020, 0.018, 0.030), stoneN);
floorBase *= (1.0 - (0.55 * groove));
    var warmPool: f32 = (exp(((-r) * 0.60)) * (0.80 + (0.25 * gAnim.flare)));
    var col: vec3f = (floorBase + ((vec3f(0.24, 0.068, 0.012) * warmPool) * (1.0 - (0.40 * groove))));
if ((_uniforms.light_mode == 2)) {
        var L: vec3f = normalize(vec3f(0.95, 0.22, 0.20));
        var diff: f32 = max(dot(n, L), 0.0);
        var spec: f32 = pow(max(dot(reflect((-L), n), (-rd)), 0.0), 28.0);
    col += (((vec3f(0.18, 0.12, 0.08) * diff) * exp(((-r) * 0.22))) + ((vec3f(0.32, 0.20, 0.10) * spec) * exp(((-r) * 0.3))));
}
else {
    if ((_uniforms.light_mode == 3)) {
            var L: vec3f = normalize(vec3f(0.0, 0.28, (-1.0)));
            var spec: f32 = pow(max(dot(reflect((-L), n), (-rd)), 0.0), 22.0);
        col += ((vec3f(0.50, 0.26, 0.08) * spec) * exp(((-r) * 0.25)));
    }
}
    var fres: f32 = pow((1.0 - max(dot(n, (-rd)), 0.0)), 2.8);
    var ref_r: vec3f = reflect(rd, n);
if (((ref_r.z < (-0.04)) && (p.z > (-0.25)))) {
        var tRef: f32 = ((-p.z) / ref_r.z);
    if (((tRef > 0.0) && (tRef < 12.0))) {
            var rp: vec3f = (p + (ref_r * tRef));
            var refHelix: f32 = ((exp((-pow((rp.x * 2.2), 2.0))) * smoothstep(0.0, 0.35, rp.y)) * smoothstep(2.6, 0.5, rp.y));
            var refWing: f32 = exp(((-pow(((abs(rp.x) - 1.38) / 0.85), 2.0)) - pow(((rp.y - 2.15) / 0.95), 2.0)));
            var refCol: vec3f = ((vec3f(1.0, 0.38, 0.04) * ((0.72 * refHelix) + (0.48 * refWing))) * (0.84 + (0.24 * gAnim.flare)));
        col += (((refCol * (0.22 + (0.68 * fres))) * (1.0 - (0.55 * groove))) * exp(((-r) * 0.26)));
    }
}
    var ringCol: vec3f = mix(vec3f(1.0, 0.28, 0.02), vec3f(1.0, 0.88, 0.46), smoothstep(0.30, 1.15, ringEnergy));
col += ((ringCol * ringEnergy) * 1.30);
col += (((vec3f(1.0, 0.38, 0.03) * groove) * exp(((-r) * 1.10))) * 0.52);
    var fog: f32 = (1.0 - exp((((-r) * r) * 0.030)));
col = mix(col, vec3f(0.012, 0.012, 0.026), (fog * 0.75));
return col;
}

fn shadeBackground(_arg_rd: vec3f) -> vec3f {
    var rd: vec3f = _arg_rd;
    var y: f32 = clamp(rd.y, (-0.2), 1.0);
if ((_uniforms.light_mode == 1)) {
    return vec3f(mix(0.11, 0.19, smoothstep((-0.05), 0.65, y)));
}
    var skyTop: vec3f = vec3f(0.0025, 0.006, 0.018);
    var skyMid: vec3f = vec3f(0.006, 0.011, 0.032);
    var skyHor: vec3f = vec3f(0.018, 0.014, 0.032);
    var col: vec3f = mix(skyHor, skyMid, smoothstep(0.0, 0.25, y));
col = mix(col, skyTop, smoothstep(0.22, 0.70, y));
    var tierMask: f32 = (smoothstep(0.22, 0.04, y) * smoothstep((-0.02), 0.03, y));
    var tiers: f32 = (0.5 + (0.5 * sin((y * 125.0))));
col *= (1.0 - ((0.38 * tierMask) * tiers));
    var cloudUV: vec2f = vec2f((rd.x * 2.2), (rd.y * 3.2));
    var smoke1: f32 = fbm2Fast((((cloudUV * 1.5) + vec2f(0.0, 0.6)) + (gAnim.cyc * 0.30)));
    var smoke2: f32 = fbm2Fast((((cloudUV * 3.0) + vec2f(4.2, 1.9)) + (gAnim.cyc * 0.42)));
    var smoke: f32 = smoothstep(0.42, 0.85, ((smoke1 * 0.65) + (smoke2 * 0.35)));
    var centerProx: f32 = (exp((((-rd.x) * rd.x) * 4.0)) * smoothstep(0.38, (-0.05), y));
    var smokeCol: vec3f = mix(vec3f(0.010, 0.016, 0.042), vec3f(0.11, 0.038, 0.022), (centerProx * 0.88));
col += ((smokeCol * smoke) * 0.45);
    var auraDist: f32 = length(vec2f((rd.x * 1.05), ((rd.y - 0.10) * 1.35)));
    var aura: f32 = (exp((((-auraDist) * auraDist) * 7.0)) * (0.75 + (0.25 * gAnim.flare)));
if ((_uniforms.light_mode == 3)) {
    aura *= 1.85;
}
col += ((vec3f(0.22, 0.062, 0.012) * aura) * 0.42);
return col;
}

fn intersectBox(_arg_ro: vec3f, _arg_rd: vec3f, _arg_bMin: vec3f, _arg_bMax: vec3f) -> vec2f {
    var ro: vec3f = _arg_ro;
    var rd: vec3f = _arg_rd;
    var bMin: vec3f = _arg_bMin;
    var bMax: vec3f = _arg_bMax;
    var invR: vec3f = (1.0 / rd);
    var t0: vec3f = ((bMin - ro) * invR);
    var t1: vec3f = ((bMax - ro) * invR);
    var tSmall: vec3f = min(t0, t1);
    var tBig: vec3f = max(t0, t1);
    var tNear: f32 = max(max(tSmall.x, tSmall.y), tSmall.z);
    var tFar: f32 = min(min(tBig.x, tBig.y), tBig.z);
return vec2f(tNear, tFar);
}

fn evalSolarAndEmbers(_arg_ro: vec3f, _arg_rd: vec3f, _arg_maxT: f32) -> vec3f {
    var ro: vec3f = _arg_ro;
    var rd: vec3f = _arg_rd;
    var maxT: f32 = _arg_maxT;
    var acc: vec3f = vec3f(0.0);
    var isGray: bool = (_uniforms.light_mode == 1);
    var hc: vec3f = haloCenter();
    var tH: f32 = dot((hc - ro), rd);
if ((((tH > 0.0) && (tH < (maxT + 0.4))) && (!isGray))) {
        var hp: vec3f = (ro + (rd * tH));
        var dH: vec2f = (hp - hc).xy;
        var rH: f32 = length(dH);
        var angH: f32 = atan2(dH.y, dH.x);
        var ringCore: f32 = exp((-pow(((rH - 0.235) / 0.016), 2.0)));
        var ringGlow: f32 = exp((-pow(((rH - 0.235) / 0.055), 2.0)));
        var innerRing: f32 = (exp((-pow(((rH - 0.160) / 0.008), 2.0))) * 0.55);
        var nSp: f32 = 16.0;
        var sec: f32 = (TAU / nSp);
        var id: f32 = floor(((angH + (0.5 * sec)) / sec));
        var la: f32 = (glslModS((angH + (0.5 * sec)), sec) - (0.5 * sec));
        var topBoost: f32 = smoothstep(0.80, 1.0, sin(angH));
        var altLen: f32 = select(0.55, 1.0, (glslModS(id, 2.0) < 0.5));
        var pulse: f32 = (0.88 + (0.18 * sin(((gAnim.tauP - (0.15 * TAU)) + (id * 1.57)))));
        var sLen: f32 = (((0.155 * altLen) + (0.175 * topBoost)) * pulse);
        var radOff: f32 = (rH - 0.230);
        var sT: f32 = (radOff / max(sLen, 0.01));
        var wSp: f32 = ((0.013 + (0.006 * topBoost)) * pow(max(0.0, (1.0 - clamp(sT, 0.0, 1.0))), 1.35));
        var spikeMask: f32 = ((smoothstep((wSp + 0.006), (wSp * 0.30), (abs(la) * max(rH, 0.23))) * smoothstep((-0.008), 0.018, radOff)) * smoothstep(1.01, 0.88, sT));
        var rays: f32 = (pow(max(0.0, cos((angH * 8.0))), 10.0) * exp(((-max(0.0, (rH - 0.22))) * 5.2)));
        var outerBloom: f32 = (exp(((-max(0.0, (rH - 0.20))) * 4.8)) * 0.35);
        var boost: f32 = select(select(1.0, 0.65, (_uniforms.light_mode == 2)), 1.40, (_uniforms.light_mode == 3));
        var crownCol: vec3f = (((vec3f(1.0, 0.95, 0.72) * (((ringCore * 1.45) + (spikeMask * 1.35)) + innerRing)) + (vec3f(1.0, 0.62, 0.14) * ((ringGlow * 0.75) + (rays * 0.45)))) + (vec3f(1.0, 0.32, 0.03) * outerBloom));
    acc += ((crownCol * (0.86 + (0.24 * gAnim.flare))) * boost);
}
if ((!isGray)) {
        var basePos: vec3f = vec3f(0.0, 0.42, 0.0);
        var tB: f32 = dot((basePos - ro), rd);
    if (((tB > 0.0) && (tB < (maxT + 1.0)))) {
            var bp: vec3f = (ro + (rd * tB));
            var rB: f32 = length(((bp - basePos) * vec3f(1.15, 1.50, 1.0)));
            var mistN: f32 = fbm2Fast(((bp.xy * 2.5) + (gAnim.cyc * 0.65)));
            var mist: f32 = (exp((((-rB) * rB) * 1.65)) * (0.35 + (0.65 * mistN)));
        acc += (((vec3f(0.62, 0.20, 0.03) * mist) * 0.28) * (0.85 + (0.22 * gAnim.flare)));
    }
}
    var numEmbers: i32 = select(34, 22, (_uniforms.cam_mode == 1));
for (var i: i32 = 0; (i < 34); i++) {
    if ((i >= numEmbers)) {
        break;
    }
        var fi: f32 = f32(i);
        var s1: f32 = hash11(((fi * 13.7) + 1.1));
        var s2: f32 = hash11(((fi * 29.3) + 4.7));
        var s3: f32 = hash11(((fi * 47.1) + 9.3));
        var pLife: f32 = fract((gAnim.phase + s1));
        var lifeEnv: f32 = sin((PI * pLife));
        var y: f32 = mix(0.06, 3.50, pLife);
        var orbitR: f32 = mix((0.28 + (1.75 * s2)), (0.68 + (2.25 * s2)), pLife);
        var ang: f32 = (((s3 * TAU) + ((gAnim.tauP * select((-1.0), 1.0, (s2 > 0.5))) * 0.5)) + (pLife * 2.0));
        var ep: vec3f = vec3f((cos(ang) * orbitR), y, ((sin(ang) * orbitR) * 0.72));
        var tE: f32 = dot((ep - ro), rd);
    if (((tE < 0.25) || (tE > (maxT + 0.5)))) {
        continue;
    }
        var diff: vec3f = ((ro + (rd * tE)) - ep);
        var isFlake: bool = (glslModS(fi, 4.0) < 0.5);
    if (isFlake) {
            var spin: f32 = ((s2 * TAU) + (gAnim.tauP * select((-1.0), 1.0, (s3 > 0.5))));
            var local: vec2f = (rot2(spin) * diff.xy);
        local = vec2f(((local).x) * (2.4), (local).y);
            var d2: f32 = length(local);
            var flakeMask: f32 = (smoothstep(0.052, 0.010, d2) * lifeEnv);
            var flakeCol: vec3f = select(mix(vec3f(1.0, 0.34, 0.03), vec3f(1.0, 0.88, 0.42), smoothstep(0.042, 0.008, d2)), vec3f(0.45), isGray);
        acc += ((flakeCol * flakeMask) * select(0.95, 0.38, isGray));
    }
    else {
            var local: vec2f = (diff.xy * vec2f(1.5, 0.80));
            var d2: f32 = length(local);
            var sz: f32 = mix(0.010, 0.025, s3);
            var glow: f32 = (exp((((-d2) * d2) / (sz * sz))) * lifeEnv);
            var sparkCol: vec3f = select(mix(vec3f(1.0, 0.36, 0.03), vec3f(1.0, 0.92, 0.55), exp(((-d2) / (sz * 0.45)))), vec3f(0.55), isGray);
        acc += ((sparkCol * glow) * select(1.10, 0.30, isGray));
    }
}
return acc;
}

fn acesToneMap(_arg_x: vec3f) -> vec3f {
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
    let _fc = vec2f(frag_coord.x, _uniforms.res.y - frag_coord.y);
initAnim();
    var uv: vec2f = ((_fc.xy - (0.5 * _uniforms.res)) / _uniforms.res.y);
    var ro: vec3f;
    var ta: vec3f;
    var fl: f32;
if ((_uniforms.cam_mode == 1)) {
    ro = vec3f(0.72, (2.46 + (gAnim.hoverY * 0.5)), 2.38);
    ta = vec3f(0.68, (2.38 + (gAnim.hoverY * 0.5)), 0.0);
    fl = 1.68;
}
else {
    ro = vec3f(0.0, 1.32, 5.85);
    ta = vec3f(0.0, 1.50, 0.0);
    fl = 1.42;
}
    var ww: vec3f = normalize((ta - ro));
    var uu: vec3f = normalize(cross(ww, vec3f(0.0, 1.0, 0.0)));
    var vv: vec3f = cross(uu, ww);
    var rd: vec3f = normalize((((uv.x * uu) + (uv.y * vv)) + (fl * ww)));
    var tFloor: f32 = select(1e5, ((-ro.y) / rd.y), (rd.y < (-0.0005)));
    var tMax: f32 = min(tFloor, 15.0);
if ((_uniforms.light_mode == 1)) {
        var t: f32 = 0.25;
        var hitObj: bool = false;
        var matId: i32 = 0;
        var det: f32 = 0.5;
    for (var i: i32 = 0; (i < 84); i++) {
        if ((t > tMax)) {
            break;
        }
            var p: vec3f = (ro + (rd * t));
            var _t5 = mapGraySculpt(p, matId, det);
            var d: f32 = _t5.ret;
        matId = _t5.matId;
        det = _t5.detail;
        if ((d < 0.0025)) {
            hitObj = true;
            break;
        }
        t += max(d, 0.007);
    }
        var col: vec3f;
    if (hitObj) {
            var p: vec3f = (ro + (rd * t));
            var n: vec3f = calcGrayNormal(p);
            var keyD: vec3f = normalize(vec3f(0.55, 0.72, 0.42));
            var fillD: vec3f = normalize(vec3f((-0.65), 0.30, 0.65));
            var rimD: vec3f = normalize(vec3f(0.0, 0.50, (-0.86)));
            var ndv: f32 = max(dot(n, (-rd)), 0.0);
            var diff: f32 = max(dot(n, keyD), 0.0);
            var fill: f32 = max(dot(n, fillD), 0.0);
            var rim: f32 = (pow((1.0 - ndv), 2.5) * (0.45 + (0.55 * max(dot(n, rimD), 0.0))));
            var spec: f32 = pow(max(dot(n, normalize((keyD - rd))), 0.0), 32.0);
            var alb: f32 = select(select((0.48 + (0.20 * clamp(det, 0.0, 1.0))), 0.28, (matId == 4)), 0.78, (matId == 2));
            var lit: f32 = (((alb * ((0.20 + (0.76 * diff)) + (0.24 * fill))) + (0.16 * spec)) + (0.24 * rim));
        col = vec3f(lit);
    }
    else {
        if ((tFloor < 15.0)) {
            col = shadeFloor((ro + (rd * tFloor)), rd);
        }
        else {
            col = shadeBackground(rd);
        }
    }
    col += evalSolarAndEmbers(ro, rd, select(tMax, t, hitObj));
        var luma: f32 = acesToneMap(vec3f((col.x * 0.96))).x;
    luma = pow(clamp(luma, 0.0, 0.97), (1.0 / 2.2));
    return vec4f(vec3f(luma), 1.0);
}
    var bgCol: vec3f = select(shadeBackground(rd), shadeFloor((ro + (rd * tFloor)), rd), (tFloor < 15.0));
    var stageT: f32 = tMax;
if ((((_uniforms.cam_mode == 0) && (rd.y < 0.05)) && (rd.y > (-0.35)))) {
        var tR: f32 = 2.0;
    for (var i: i32 = 0; (i < 28); i++) {
        if ((tR > tMax)) {
            break;
        }
            var pr: vec3f = (ro + (rd * tR));
            var dr: f32 = sdArenaRailing(pr);
        if ((dr < 0.004)) {
                var metal: vec3f = vec3f(0.015, 0.015, 0.024);
                var warmRim: f32 = exp(((-length(pr.xz)) * 0.34));
            bgCol = (metal + ((vec3f(0.28, 0.10, 0.018) * warmRim) * select(0.75, 1.5, (_uniforms.light_mode == 3))));
            stageT = tR;
            break;
        }
        tR += max(dr, 0.02);
    }
}
    var bMin: vec3f = vec3f((-2.95), 0.00, (-1.25));
    var bMax: vec3f = vec3f(2.95, 3.65, 1.25);
    var boxT: vec2f = intersectBox(ro, rd, bMin, bMax);
    var volEmit: vec3f = vec3f(0.0);
    var trans: f32 = 1.0;
if (((boxT.y > max(boxT.x, 0.0)) && (boxT.x < stageT))) {
        var tStart: f32 = max(boxT.x, 0.15);
        var tEnd: f32 = min(boxT.y, stageT);
        let STEPS: i32 = 60;
        var dt: f32 = ((tEnd - tStart) / f32(STEPS));
        var t: f32 = (tStart + (0.5 * dt));
        var emScale: f32 = select(select(1.00, 1.18, (_uniforms.light_mode == 3)), 0.72, (_uniforms.light_mode == 2));
        var grazingK: f32 = select(0.0, 1.0, (_uniforms.light_mode == 2));
        var backlitK: f32 = select(0.0, 1.0, (_uniforms.light_mode == 3));
    for (var i: i32 = 0; (i < STEPS); i++) {
        if ((trans < 0.025)) {
            break;
        }
            var p: vec3f = (ro + (rd * t));
            var wf: WingField = evalWingField(p, false);
            var hf: HelixField = evalHelixField(p, false);
            var dW: f32 = wf.density;
            var dH: f32 = hf.density;
            var dTot: f32 = (dW + dH);
        if ((dTot > 0.006)) {
                var emitW: vec3f = ((firePalette(wf.temp) * dW) * (1.85 + (0.55 * wf.temp)));
                var emitH: vec3f = ((firePalette(hf.temp) * dH) * (2.15 + (0.60 * hf.temp)));
            if ((grazingK > 0.5)) {
                    var sideKey: f32 = ((smoothstep((-1.5), 1.8, p.x) * 0.65) + 0.35);
                emitW *= (sideKey * (0.85 + (0.45 * wf.barbDetail)));
                emitH *= (0.75 + (0.55 * smoothstep((-0.6), 0.6, p.x)));
            }
            if ((backlitK > 0.5)) {
                    var edgeBoost: f32 = smoothstep(0.65, 0.12, dTot);
                emitW += (((vec3f(1.0, 0.78, 0.28) * edgeBoost) * dW) * 1.10);
                emitH += (((vec3f(1.0, 0.80, 0.32) * edgeBoost) * dH) * 1.00);
            }
                var sigmaA: f32 = ((dW * (1.65 + (2.40 * wf.smokeOcc))) + (dH * (1.20 + (1.80 * hf.smokeOcc))));
                var stepAlpha: f32 = (1.0 - exp((((-sigmaA) * dt) * 2.2)));
            volEmit += ((((trans * (emitW + emitH)) * emScale) * dt) * 2.45);
            trans *= (1.0 - stepAlpha);
        }
            var hc: vec3f = haloCenter();
            var dCoreZ: f32 = abs((p.z - hc.z));
        if ((dCoreZ < 0.08)) {
                var rCore: f32 = length((p - hc).xy);
            if ((rCore < 0.225)) {
                    var eclipseMask: f32 = (smoothstep(0.23, 0.19, rCore) * exp((((-dCoreZ) * dCoreZ) / 0.0025)));
                trans *= exp((((-eclipseMask) * dt) * 14.0));
            }
        }
        t += dt;
    }
}
    var col: vec3f = ((bgCol * trans) + volEmit);
col += evalSolarAndEmbers(ro, rd, stageT);
    var vig: f32 = (1.0 - (0.18 * dot(uv, uv)));
col *= vig;
col = acesToneMap((col * 0.84));
col = max(col, vec3f(0.0024, 0.0032, 0.0068));
col = min(col, vec3f(0.985));
col = pow(col, vec3f((1.0 / 2.2)));
return vec4f(col, 1.0);
}

