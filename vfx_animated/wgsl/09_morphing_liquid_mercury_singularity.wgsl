// Ported from vfx_animated/lib/09_morphing_liquid_mercury_singularity.glsl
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

fn hash21(_arg_p: vec2f) -> f32 {
    var p: vec2f = _arg_p;
p = fract((p * vec2f(123.34, 456.21)));
p += dot(p, (p + 45.32));
return fract((p.x * p.y));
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

fn fbm2(_arg_p: vec2f) -> f32 {
    var p: vec2f = _arg_p;
    var v: f32 = 0.0;
    var a: f32 = 0.5;
    var m: mat2x2f = mat2x2f(0.80, (-0.60), 0.60, 0.80);
for (var i: i32 = 0; (i < 3); i++) {
    v += (a * vnoise(p));
    p = (((m * p) * 2.03) + vec2f(17.1, 31.7));
    a *= 0.5;
}
return v;
}

fn smin(_arg_a: f32, _arg_b: f32, _arg_k: f32) -> f32 {
    var a: f32 = _arg_a;
    var b: f32 = _arg_b;
    var k: f32 = _arg_k;
    var h: f32 = (max((k - abs((a - b))), 0.0) / k);
return (min(a, b) - (((h * h) * k) * 0.25));
}

fn sdSpikeCone(_arg_q: vec3f, _arg_dir: vec3f, _arg_r0: f32, _arg_L: f32, _arg_r1: f32, _arg_r2: f32) -> f32 {
    var q: vec3f = _arg_q;
    var dir: vec3f = _arg_dir;
    var r0: f32 = _arg_r0;
    var L: f32 = _arg_L;
    var r1: f32 = _arg_r1;
    var r2: f32 = _arg_r2;
    var h: f32 = dot(q, dir);
if ((h <= 0.12)) {
    return 1e5;
}
    var H: f32 = max((L - r0), 0.05);
    var y: f32 = (h - r0);
    var perp: vec3f = (q - (dir * h));
    var x: f32 = length(perp);
    var b: f32 = ((r1 - r2) / H);
    var a: f32 = sqrt(max((1.0 - (b * b)), 1e-4));
    var k: f32 = dot(vec2f(x, y), vec2f((-b), a));
if ((k < 0.0)) {
    return (length(vec2f(x, y)) - r1);
}
if ((k > (a * H))) {
    return (length(vec2f(x, (y - H))) - r2);
}
return (dot(vec2f(x, y), vec2f(a, b)) - r1);
}

var<private> gPhase: f32;

var<private> gOrbCenter: vec3f;

var<private> gRingMat: mat3x3f;

var<private> gRingMatInv: mat3x3f;

const NUM_SPIKES: i32 = 18;

const SPIKE_DIRS: array<vec3f, NUM_SPIKES> = array<vec3f, NUM_SPIKES>(vec3f(0.000, 1.000, 0.000), vec3f(0.000, (-1.000), 0.000), vec3f((-0.996), 0.085, 0.020), vec3f(0.992, 0.115, 0.050), vec3f((-0.625), 0.768, 0.138), vec3f(0.635, 0.762, 0.125), vec3f((-0.742), (-0.658), 0.130), vec3f(0.680, (-0.715), 0.160), vec3f((-0.460), 0.485, 0.744), vec3f(0.510, 0.440, 0.739), vec3f((-0.340), (-0.620), 0.707), vec3f(0.360, (-0.580), 0.731), vec3f(0.870, (-0.255), 0.422), vec3f((-0.885), (-0.220), 0.410), vec3f((-0.790), 0.460, (-0.405)), vec3f(0.780, 0.470, (-0.413)), vec3f((-0.520), (-0.550), (-0.653)), vec3f(0.530, (-0.530), (-0.662)));

const SPIKE_BASE_LEN: array<f32, NUM_SPIKES> = array<f32, NUM_SPIKES>(1.36, 1.24, 1.32, 1.34, 1.30, 1.32, 1.18, 1.20, 1.04, 1.06, 1.06, 1.04, 1.12, 1.10, 1.14, 1.14, 1.08, 1.08);

const SPIKE_PHASE: array<f32, NUM_SPIKES> = array<f32, NUM_SPIKES>(0.00, 3.14, 1.05, 4.19, 0.52, 2.62, 3.66, 5.24, 1.57, 4.71, 2.09, 5.76, 0.78, 3.92, 2.35, 5.49, 1.31, 4.45);

const NUM_DROPLETS: i32 = 9;

const DROPLETS: array<vec4f, NUM_DROPLETS> = array<vec4f, NUM_DROPLETS>(vec4f(0.225, 1.98, 2.88, (-0.02)), vec4f(0.215, 2.04, (-0.18), 0.04), vec4f(0.148, 1.56, 2.22, (-0.28)), vec4f(0.105, 1.66, (-2.28), 0.54), vec4f(0.098, 1.72, (-0.92), 0.56), vec4f(0.105, 1.76, 0.68, (-0.34)), vec4f(0.056, 2.26, 0.14, (-0.22)), vec4f(0.052, 2.15, 3.28, 0.22), vec4f(0.044, 1.50, 1.25, (-0.45)));

fn getDropletPos(_arg_i: i32) -> vec3f {
    var i: i32 = _arg_i;
    var d: vec4f = DROPLETS[i];
    var ang: f32 = (d.z + (TAU * gPhase));
    var r: f32 = (d.y * (1.0 + (0.04 * sin(((TAU * gPhase) + (d.z * 2.0))))));
    var bob: f32 = (d.w + (0.055 * sin((((2.0 * TAU) * gPhase) + (d.z * 1.5)))));
    var localPos: vec3f = vec3f((cos(ang) * r), bob, ((sin(ang) * r) * 0.94));
return (gOrbCenter + (gRingMatInv * localPos));
}

fn initChoreography() {
gPhase = fract((_uniforms.time / 3.0));
gOrbCenter = vec3f(0.0, (1.52 + (0.032 * sin((TAU * gPhase)))), 0.0);
    var pitch: f32 = 0.35;
    var roll: f32 = 0.30;
    var rp: mat2x2f = rot2(pitch);
    var rr: mat2x2f = rot2(roll);
    var ex: vec3f = vec3f(1.0, 0.0, 0.0);
    var ey: vec3f = vec3f(0.0, 1.0, 0.0);
    var ez: vec3f = vec3f(0.0, 0.0, 1.0);
ex = vec3f((ex).x, ((rp * ex.yz)).x, ((rp * ex.yz)).y);
ey = vec3f((ey).x, ((rp * ey.yz)).x, ((rp * ey.yz)).y);
ez = vec3f((ez).x, ((rp * ez.yz)).x, ((rp * ez.yz)).y);
ex = vec3f(((rr * ex.xy)).x, ((rr * ex.xy)).y, (ex).z);
ey = vec3f(((rr * ey.xy)).x, ((rr * ey.xy)).y, (ey).z);
ez = vec3f(((rr * ez.xy)).x, ((rr * ez.xy)).y, (ez).z);
gRingMatInv = mat3x3f(ex, ey, ez);
gRingMat = transpose(gRingMatInv);
}

fn mapMercuryOrb(_arg_p: vec3f) -> f32 {
    var p: vec3f = _arg_p;
    var q: vec3f = (p - gOrbCenter);
    var r: f32 = length(q);
if ((r > 2.05)) {
    return (r - 1.65);
}
    var sway: f32 = (0.075 * sin((TAU * gPhase)));
q = vec3f(((rot2(sway) * q.xz)).x, (q).y, ((rot2(sway) * q.xz)).y);
    var t1: f32 = (TAU * gPhase);
    var w1: f32 = (sin((((q.x * 3.6) - (q.y * 2.9)) + t1)) * cos(((q.z * 3.3) + (q.y * 2.1))));
    var w2: f32 = (sin((((q.y * 5.2) + (q.x * 2.5)) - (2.0 * t1))) * 0.48);
    var sCurve: f32 = (q.y + ((0.17 * sin(((q.x * 3.4) + t1))) * cos((q.z * 2.2))));
    var ridge: f32 = ((0.048 * exp((((-sCurve) * sCurve) * 18.0))) * sin((((q.x * 3.0) - (q.z * 2.6)) + t1)));
    var dOrb: f32 = ((((r - 0.655) + (0.032 * w1)) + (0.016 * w2)) + ridge);
    var openBoost: f32 = (1.0 + (0.10 * clamp(_uniforms.open, 0.0, 1.0)));
    var dSpikes: f32 = 1e5;
for (var i: i32 = 0; (i < NUM_SPIKES); i++) {
        var baseDir: vec3f = SPIKE_DIRS[i];
        var sp: f32 = SPIKE_PHASE[i];
        var dir: vec3f = normalize((baseDir + (0.045 * vec3f(sin((t1 + sp)), cos((t1 + (sp * 1.3))), sin(((t1 * 2.0) - sp))))));
        var wave: f32 = ((0.13 * sin((t1 + sp))) + (0.055 * sin(((2.0 * t1) - (sp * 1.7)))));
        var L: f32 = ((SPIKE_BASE_LEN[i] + wave) * openBoost);
        var r1: f32 = (0.145 + (0.018 * sin((t1 + sp))));
        var dC: f32 = sdSpikeCone(q, dir, 0.44, L, r1, 0.0045);
    dSpikes = min(dSpikes, dC);
}
return smin(dOrb, dSpikes, 0.185);
}

fn mapSceneMat(_arg_p: vec3f) -> vec2f {
    var p: vec3f = _arg_p;
    var dOrb: f32 = mapMercuryOrb(p);
    var res: vec2f = vec2f(dOrb, 1.0);
    var q: vec3f = (p - gOrbCenter);
if ((dot(q, q) < 11.5)) {
    for (var i: i32 = 0; (i < NUM_DROPLETS); i++) {
            var dp: vec3f = getDropletPos(i);
            var dDrop: f32 = (length((p - dp)) - DROPLETS[i].x);
        if ((dDrop < res.x)) {
            res = vec2f(dDrop, 2.0);
        }
    }
}
return res;
}

fn mapScene(_arg_p: vec3f) -> f32 {
    var p: vec3f = _arg_p;
return mapSceneMat(p).x;
}

fn calcNormal(_arg_p: vec3f) -> vec3f {
    var p: vec3f = _arg_p;
    let h: f32 = 0.0014;
    let k: vec2f = vec2f(1.0, (-1.0));
return normalize(((((k.xyy * mapScene((p + (k.xyy * h)))) + (k.yyx * mapScene((p + (k.yyx * h))))) + (k.yxy * mapScene((p + (k.yxy * h))))) + (k.xxx * mapScene((p + (k.xxx * h))))));
}

fn calcAO(_arg_p: vec3f, _arg_n: vec3f) -> f32 {
    var p: vec3f = _arg_p;
    var n: vec3f = _arg_n;
    var occ: f32 = 0.0;
    var sca: f32 = 1.0;
for (var i: i32 = 1; (i <= 4); i++) {
        var h: f32 = (0.04 + (0.11 * f32(i)));
        var d: f32 = mapScene((p + (n * h)));
    occ += ((h - d) * sca);
    sca *= 0.65;
}
return clamp((1.0 - (1.8 * occ)), 0.15, 1.0);
}

fn sampleStudioEnv(_arg_rd: vec3f, _arg_isBackground: bool) -> vec3f {
    var rd: vec3f = _arg_rd;
    var isBackground: bool = _arg_isBackground;
    var dir: vec3f = normalize(rd);
    var y: f32 = dir.y;
    var az: f32 = atan2(dir.z, dir.x);
    var t1: f32 = (TAU * gPhase);
if ((_uniforms.light_mode == 1)) {
        var base: f32 = mix(0.012, 0.035, smoothstep((-0.2), 0.7, y));
        var ribs: f32 = ((0.008 * smoothstep(0.6, 0.95, sin((az * 24.0)))) * smoothstep(0.0, 0.45, y));
    base += ribs;
    if ((!isBackground)) {
            var topLeft: vec3f = normalize(vec3f((-0.36), 0.72, 0.59));
            var sb1: f32 = smoothstep(0.84, 0.92, dot(dir, topLeft));
            var rightStrip: vec3f = normalize(vec3f(0.82, 0.20, 0.53));
            var sb2: f32 = smoothstep(0.84, 0.93, dot(dir, rightStrip));
            var leftStrip: vec3f = normalize(vec3f((-0.86), (-0.05), 0.50));
            var sb3: f32 = smoothstep(0.83, 0.92, dot(dir, leftStrip));
            var horiz: f32 = (exp((-pow(((y - 0.025) / 0.018), 2.0))) * smoothstep(0.15, 0.55, abs(dir.x)));
            var upperBand: f32 = (exp((-pow(((y - 0.34) / 0.026), 2.0))) * 0.85);
            var darkBand: f32 = smoothstep(0.45, 0.88, dot(dir, vec3f(0.0, 0.05, 1.0)));
            var lum: f32 = ((((((base * (1.0 - (0.78 * darkBand))) + (2.85 * sb1)) + (1.85 * sb2)) + (1.75 * sb3)) + (1.35 * horiz)) + upperBand);
        if ((y < 0.0)) {
                var fl: f32 = mix(0.015, 0.14, exp((y * 4.0)));
            lum = mix(lum, fl, smoothstep(0.0, (-0.06), y));
        }
        return vec3f(lum);
    }
    else {
            var horiz: f32 = (exp((-pow(((y - 0.015) / 0.014), 2.0))) * smoothstep(0.22, 0.55, abs(dir.x)));
        return vec3f((base + (0.45 * horiz)));
    }
}
    var cyanCol: vec3f = vec3f(0.06, 0.88, 1.00);
    var magentaCol: vec3f = vec3f(0.86, 0.22, 1.00);
    var whiteCol: vec3f = vec3f(0.96, 0.98, 1.00);
    var col: vec3f = mix(vec3f(0.0024, 0.0032, 0.0060), vec3f(0.0052, 0.0065, 0.0120), smoothstep((-0.15), 0.65, y));
    var tier: f32 = ((smoothstep(0.20, 0.85, sin((y * 38.0))) * smoothstep(0.02, 0.35, y)) * smoothstep(0.65, 0.15, y));
    var truss: f32 = (smoothstep(0.78, 0.98, sin((az * 26.0))) * smoothstep(0.05, 0.55, y));
col += (vec3f(0.0035, 0.0046, 0.0085) * ((0.55 * tier) + (0.50 * truss)));
if ((_uniforms.light_mode == 2)) {
        var keyDir: vec3f = normalize(vec3f(0.88, 0.38, 0.28));
        var keyBox: f32 = smoothstep(0.82, 0.93, dot(dir, keyDir));
        var keyHalo: f32 = pow(max(dot(dir, keyDir), 0.0), 14.0);
        var fillDir: vec3f = normalize(vec3f((-0.85), 0.10, 0.50));
        var fillBox: f32 = smoothstep(0.76, 0.92, dot(dir, fillDir));
    col *= 0.65;
    if ((!isBackground)) {
        col += (vec3f(1.0, 0.95, 0.88) * ((3.6 * keyBox) + (0.45 * keyHalo)));
        col += ((vec3f(0.12, 0.34, 0.56) * 0.48) * fillBox);
    }
    else {
        col += ((vec3f(0.85, 0.80, 0.72) * 0.22) * keyHalo);
    }
    return col;
}
if ((_uniforms.light_mode == 3)) {
        var backDir: vec3f = normalize(vec3f(0.0, 0.10, (-0.995)));
        var rimGrad: vec3f = mix(cyanCol, magentaCol, smoothstep((-0.35), 0.35, dir.x));
    if ((!isBackground)) {
            var backCore: f32 = smoothstep(0.82, 0.96, dot(dir, backDir));
            var rimSideL: f32 = smoothstep(0.78, 0.94, dot(dir, normalize(vec3f((-0.78), 0.22, (-0.58)))));
            var rimSideR: f32 = smoothstep(0.78, 0.94, dot(dir, normalize(vec3f(0.78, 0.22, (-0.58)))));
            var rimTop: f32 = smoothstep(0.84, 0.96, dot(dir, normalize(vec3f(0.0, 0.85, (-0.52)))));
        col *= 0.35;
        col += (((((rimGrad * 2.4) * backCore) + ((cyanCol * 2.4) * rimSideL)) + ((magentaCol * 2.4) * rimSideR)) + ((whiteCol * 1.4) * rimTop));
    }
    else {
            var tightGlow: f32 = pow(max(dot(dir, backDir), 0.0), 22.0);
            var softGlow: f32 = pow(max(dot(dir, backDir), 0.0), 7.0);
        col += (rimGrad * ((0.14 * softGlow) + (0.55 * tightGlow)));
    }
    return col;
}
    var shimmer: f32 = (0.94 + (0.06 * sin((t1 + (dir.x * 2.5)))));
    var hBarMask: f32 = exp((-pow(((y - 0.016) / 0.012), 2.0)));
    var hBarHalo: f32 = exp((-pow(((y - 0.016) / 0.055), 2.0)));
    var leftSide: f32 = smoothstep((-0.20), (-0.46), dir.x);
    var rightSide: f32 = smoothstep(0.20, 0.46, dir.x);
    var leftNeon: vec3f = ((mix(cyanCol, whiteCol, 0.45) * ((1.45 * hBarMask) + (0.16 * hBarHalo))) * leftSide);
    var rightNeon: vec3f = ((mix(magentaCol, whiteCol, 0.40) * ((1.45 * hBarMask) + (0.16 * hBarHalo))) * rightSide);
col += ((leftNeon + rightNeon) * shimmer);
if ((!isBackground)) {
    col *= 0.28;
        var sbTopL: vec3f = normalize(vec3f((-0.32), 0.72, 0.61));
        var topBox: f32 = smoothstep(0.85, 0.915, dot(dir, sbTopL));
        var topRim: f32 = (smoothstep(0.74, 0.86, dot(dir, sbTopL)) * 0.22);
        var upperStrip: f32 = (exp((-pow(((y - 0.30) / 0.022), 2.0))) * smoothstep((-0.6), 0.6, (-dir.x)));
        var lowerStrip: f32 = exp((-pow(((y + 0.16) / 0.024), 2.0)));
        var sbCyan: vec3f = normalize(vec3f((-0.84), (-0.08), 0.53));
        var cyanBox: f32 = smoothstep(0.76, 0.89, dot(dir, sbCyan));
        var cyanSweep: f32 = (smoothstep((-0.22), (-0.68), dir.x) * exp((-pow(((y + 0.18) / 0.24), 2.0))));
        var sbMag: vec3f = normalize(vec3f(0.82, (-0.04), 0.57));
        var magBox: f32 = smoothstep(0.76, 0.89, dot(dir, sbMag));
        var magSweep: f32 = (smoothstep(0.22, 0.68, dir.x) * exp((-pow(((y + 0.16) / 0.24), 2.0))));
        var sbTopR: vec3f = normalize(vec3f(0.46, 0.78, 0.42));
        var topR: f32 = smoothstep(0.85, 0.92, dot(dir, sbTopR));
        var darkTrough: f32 = smoothstep(0.48, 0.86, dot(dir, normalize(vec3f(0.02, 0.06, 0.998))));
        var horizDark: f32 = (exp((-pow(((y - 0.08) / 0.085), 2.0))) * smoothstep(0.45, 0.10, abs(dir.x)));
        var troughMask: f32 = (1.0 - clamp(((0.82 * darkTrough) + (0.65 * horizDark)), 0.0, 0.90));
    col += (whiteCol * (((3.15 * topBox) + topRim) + (1.10 * upperStrip)));
    col += ((cyanCol * (((2.35 * cyanBox) + (0.95 * cyanSweep)) + ((0.65 * lowerStrip) * smoothstep(0.15, (-0.45), dir.x)))) * shimmer);
    col += ((magentaCol * (((2.35 * magBox) + (0.98 * magSweep)) + ((0.65 * lowerStrip) * smoothstep((-0.15), 0.45, dir.x)))) * shimmer);
    col += ((mix(magentaCol, whiteCol, 0.55) * 1.45) * topR);
    col *= troughMask;
    if ((y < 0.0)) {
            var floorRefl: vec3f = (mix(cyanCol, magentaCol, smoothstep((-0.45), 0.45, dir.x)) * 0.48);
        floorRefl *= exp((y * 3.2));
        floorRefl += vec3f(0.004, 0.006, 0.012);
        col = mix(col, floorRefl, smoothstep(0.0, (-0.07), y));
    }
}
return col;
}

fn evalStageSpotlights(_arg_uv: vec2f) -> vec3f {
    var uv: vec2f = _arg_uv;
if ((_uniforms.light_mode == 2)) {
    return vec3f(0.0);
}
    var t1: f32 = (TAU * gPhase);
    var breathe: f32 = (0.92 + (0.08 * sin(t1)));
    var pL: vec2f = (uv - vec2f((-0.62), 0.52));
    var dL: vec2f = normalize(vec2f(0.42, (-0.91)));
    var alongL: f32 = dot(pL, dL);
    var perpL: f32 = abs(dot(pL, vec2f((-dL.y), dL.x)));
    var coneL: f32 = ((exp((-pow((perpL / (0.075 + (max(alongL, 0.0) * 0.24))), 2.0))) * smoothstep((-0.08), 0.12, alongL)) * exp(((-max(alongL, 0.0)) * 1.65)));
    var bulbL: f32 = exp(((-dot(pL, pL)) * 42.0));
    var pR: vec2f = (uv - vec2f(0.62, 0.52));
    var dR: vec2f = normalize(vec2f((-0.42), (-0.91)));
    var alongR: f32 = dot(pR, dR);
    var perpR: f32 = abs(dot(pR, vec2f((-dR.y), dR.x)));
    var coneR: f32 = ((exp((-pow((perpR / (0.075 + (max(alongR, 0.0) * 0.24))), 2.0))) * smoothstep((-0.08), 0.12, alongR)) * exp(((-max(alongR, 0.0)) * 1.65)));
    var bulbR: f32 = exp(((-dot(pR, pR)) * 42.0));
if ((_uniforms.light_mode == 1)) {
        var lum: f32 = (((0.07 * (coneL + coneR)) + (0.28 * (bulbL + bulbR))) * breathe);
    return vec3f(lum);
}
    var cL: vec3f = (vec3f(0.14, 0.62, 0.92) * ((0.11 * coneL) + (0.45 * bulbL)));
    var cR: vec3f = (vec3f(0.72, 0.26, 0.96) * ((0.11 * coneR) + (0.45 * bulbR)));
return ((cL + cR) * breathe);
}

fn evalRingLayer(_arg_rro: vec3f, _arg_rrd: vec3f, _arg_planeY: f32, _arg_tMax: f32, _arg_mainPlane: bool, _arg_layerSeed: f32) -> vec3f {
    var rro: vec3f = _arg_rro;
    var rrd: vec3f = _arg_rrd;
    var planeY: f32 = _arg_planeY;
    var tMax: f32 = _arg_tMax;
    var mainPlane: bool = _arg_mainPlane;
    var layerSeed: f32 = _arg_layerSeed;
if ((abs(rrd.y) < 1e-4)) {
    return vec3f(0.0);
}
    var t: f32 = ((planeY - rro.y) / rrd.y);
if (((t <= 0.02) || (t >= tMax))) {
    return vec3f(0.0);
}
    var q: vec3f = (rro + (rrd * t));
    var r: f32 = length(q.xz);
if (((r < 1.18) || (r > 2.75))) {
    return vec3f(0.0);
}
    var ang: f32 = atan2(q.z, q.x);
    var t1: f32 = (TAU * gPhase);
    var wPos: vec3f = (gOrbCenter + (gRingMatInv * q));
    var sideMix: f32 = smoothstep((-1.55), 1.55, (wPos.x + (0.35 * (wPos.y - gOrbCenter.y))));
    var cyanCol: vec3f = vec3f(0.08, 0.94, 1.00);
    var violetCol: vec3f = vec3f(0.68, 0.26, 1.00);
    var magCol: vec3f = vec3f(0.95, 0.38, 0.96);
    var ringCol: vec3f = mix(cyanCol, mix(violetCol, magCol, (0.35 + (0.35 * sin(((ang * 2.0) - t1))))), sideMix);
if ((_uniforms.light_mode == 1)) {
    ringCol = vec3f(0.88);
}
    var accum: vec3f = vec3f(0.0);
if (mainPlane) {
        var r0: f32 = (1.90 + (0.042 * sin(((3.0 * ang) - t1))));
        var r1: f32 = (2.00 + (0.048 * sin((((2.0 * ang) + t1) + 1.2))));
        var r2: f32 = (2.09 + (0.036 * sin((((4.0 * ang) - (2.0 * t1)) + 2.4))));
        var f0: f32 = (exp((-pow(((r - r0) / 0.017), 2.0))) * (0.65 + (0.35 * sin(((2.0 * ang) - t1)))));
        var f1: f32 = (exp((-pow(((r - r1) / 0.024), 2.0))) * (0.68 + (0.32 * cos((((3.0 * ang) - t1) + 0.7)))));
        var f2: f32 = (exp((-pow(((r - r2) / 0.014), 2.0))) * (0.55 + (0.45 * sin((((2.0 * ang) + t1) + 2.1)))));
        var aura: f32 = (exp((-pow(((r - 1.99) / 0.18), 2.0))) * 0.22);
        var viewBoost: f32 = clamp((0.65 + (0.35 / max(abs(rrd.y), 0.22))), 0.7, 1.45);
        var ribbon: f32 = (((((f0 * 0.95) + (f1 * 0.85)) + (f2 * 0.70)) + aura) * viewBoost);
    accum += (ringCol * ribbon);
    accum += ((vec3f(0.88, 0.96, 1.0) * ((f0 * 0.45) + (f2 * 0.35))) * select(1.0, 0.5, (_uniforms.light_mode == 1)));
        var aKnot1: f32 = ((-2.35) + t1);
        var aKnot2: f32 = (0.72 + t1);
        var k1Pos: vec2f = (vec2f(cos(aKnot1), sin(aKnot1)) * 1.98);
        var k2Pos: vec2f = (vec2f(cos(aKnot2), sin(aKnot2)) * 2.00);
        var dK1: f32 = length((q.xz - k1Pos));
        var dK2: f32 = length((q.xz - k2Pos));
        var flare1: f32 = ((exp(((-dK1) * 9.0)) * 1.35) + (exp(((-dK1) * 28.0)) * 1.6));
        var flare2: f32 = ((exp(((-dK2) * 9.0)) * 1.35) + (exp(((-dK2) * 28.0)) * 1.6));
        var flareCol: vec3f = select(mix(cyanCol, vec3f(0.92, 0.98, 1.0), 0.55), vec3f(0.95), (_uniforms.light_mode == 1));
    accum += (flareCol * (flare1 + flare2));
}
    var radialMask: f32 = exp((-pow(((r - 1.98) / 0.34), 2.0)));
if ((radialMask > 0.02)) {
        let N_ANG: f32 = 84.0;
        let N_RAD: f32 = 9.0;
        var rotAng: f32 = glslModS(((ang - t1) + (TAU * 2.0)), TAU);
        var uA: f32 = (rotAng * (N_ANG / TAU));
        var uR: f32 = ((r - 1.35) * (N_RAD / 1.30));
        var uCoord: vec2f = vec2f(uA, uR);
        var baseCell: vec2f = floor((uCoord - 0.5));
        var metricScale: vec2f = vec2f(((TAU * r) / N_ANG), (1.30 / N_RAD));
    for (var ox: i32 = 0; (ox <= 1); ox++) {
        for (var oy: i32 = 0; (oy <= 1); oy++) {
                var c: vec2f = (baseCell + vec2f(f32(ox), f32(oy)));
                var cidA: f32 = glslModS((c.x + N_ANG), N_ANG);
                var presence: f32 = step(0.34, hash21(vec2f((cidA + 7.1), (c.y + (layerSeed * 31.0)))));
            if ((presence < 0.5)) {
                continue;
            }
                var rnd: vec2f = hash22(vec2f(cidA, (c.y + (layerSeed * 19.0))));
                var pCenter: vec2f = ((c + 0.20) + (0.60 * rnd));
                var dMetric: vec2f = ((uCoord - pCenter) * metricScale);
                var dist2: f32 = dot(dMetric, dMetric);
                var sz: f32 = mix(0.00016, 0.00088, (rnd.x * rnd.y));
                var twinkle: f32 = (0.62 + (0.38 * sin(((2.0 * t1) + ((rnd.x * TAU) * 3.0)))));
                var spark: f32 = ((exp(((-dist2) / sz)) * twinkle) * radialMask);
                var sparkCol: vec3f = select(mix(ringCol, vec3f(0.95, 0.99, 1.0), (0.45 + (0.40 * rnd.y))), vec3f(0.95), (_uniforms.light_mode == 1));
            accum += ((sparkCol * spark) * select(0.90, 1.40, mainPlane));
        }
    }
}
return accum;
}

fn evalOrbitalRing(_arg_ro: vec3f, _arg_rd: vec3f, _arg_tMax: f32) -> vec3f {
    var ro: vec3f = _arg_ro;
    var rd: vec3f = _arg_rd;
    var tMax: f32 = _arg_tMax;
    var rro: vec3f = (gRingMat * (ro - gOrbCenter));
    var rrd: vec3f = (gRingMat * rd);
    var col: vec3f = vec3f(0.0);
col += evalRingLayer(rro, rrd, 0.000, tMax, true, 0.0);
col += evalRingLayer(rro, rrd, 0.085, tMax, false, 1.0);
col += evalRingLayer(rro, rrd, (-0.085), tMax, false, 2.0);
return col;
}

fn intersectSphere(_arg_ro: vec3f, _arg_rd: vec3f, _arg_c: vec3f, _arg_r: f32) -> vec2f {
    var ro: vec3f = _arg_ro;
    var rd: vec3f = _arg_rd;
    var c: vec3f = _arg_c;
    var r: f32 = _arg_r;
    var oc: vec3f = (ro - c);
    var b: f32 = dot(oc, rd);
    var cc: f32 = (dot(oc, oc) - (r * r));
    var h: f32 = ((b * b) - cc);
if ((h < 0.0)) {
    return vec2f((-1.0));
}
h = sqrt(h);
return vec2f(((-b) - h), ((-b) + h));
}

fn marchPrimary(_arg_ro: vec3f, _arg_rd: vec3f, _arg_tMax: f32) -> vec2f {
    var ro: vec3f = _arg_ro;
    var rd: vec3f = _arg_rd;
    var tMax: f32 = _arg_tMax;
    var bs: vec2f = intersectSphere(ro, rd, gOrbCenter, 3.15);
if (((bs.y < 0.0) || (bs.x > tMax))) {
    return vec2f((-1.0), 0.0);
}
    var t: f32 = max(0.01, bs.x);
    var tEnd: f32 = min(tMax, bs.y);
for (var i: i32 = 0; (i < 92); i++) {
        var p: vec3f = (ro + (rd * t));
        var h: vec2f = mapSceneMat(p);
    if ((h.x < 0.0012)) {
        return vec2f(t, h.y);
    }
    t += (h.x * 0.86);
    if ((t > tEnd)) {
        break;
    }
}
return vec2f((-1.0), 0.0);
}

fn marchReflection(_arg_ro: vec3f, _arg_rd: vec3f, _arg_tMax: f32) -> vec2f {
    var ro: vec3f = _arg_ro;
    var rd: vec3f = _arg_rd;
    var tMax: f32 = _arg_tMax;
    var bs: vec2f = intersectSphere(ro, rd, gOrbCenter, 3.15);
if (((bs.y < 0.0) || (bs.x > tMax))) {
    return vec2f((-1.0), 0.0);
}
    var t: f32 = max(0.015, bs.x);
    var tEnd: f32 = min(tMax, bs.y);
for (var i: i32 = 0; (i < 46); i++) {
        var p: vec3f = (ro + (rd * t));
        var h: vec2f = mapSceneMat(p);
    if ((h.x < 0.0025)) {
        return vec2f(t, h.y);
    }
    t += (h.x * 0.90);
    if ((t > tEnd)) {
        break;
    }
}
return vec2f((-1.0), 0.0);
}

fn shadeChromeSimple(_arg_p: vec3f, _arg_n: vec3f, _arg_rd: vec3f, _arg_matId: f32) -> vec3f {
    var p: vec3f = _arg_p;
    var n: vec3f = _arg_n;
    var rd: vec3f = _arg_rd;
    var matId: f32 = _arg_matId;
    var rDir: vec3f = reflect(rd, n);
    var ndv: f32 = clamp(dot(n, (-rd)), 0.0, 1.0);
    var fres: f32 = mix(0.74, 0.98, pow((1.0 - ndv), 4.0));
    var env: vec3f = sampleStudioEnv(rDir, false);
env += (evalOrbitalRing((p + (n * 0.01)), rDir, 8.0) * 0.85);
    var keyDir: vec3f = select(normalize(vec3f((-0.34), 0.72, 0.60)), normalize(vec3f(0.88, 0.38, 0.28)), (_uniforms.light_mode == 2));
    var hVec: vec3f = normalize((keyDir - rd));
    var spec: f32 = pow(max(dot(n, hVec), 0.0), 96.0);
    var specCol: vec3f = select((vec3f(1.0, 0.99, 1.0) * 1.15), vec3f(1.1), (_uniforms.light_mode == 1));
    var tint: vec3f = vec3f(1.0);
if ((_uniforms.light_mode == 0)) {
        var side: f32 = smoothstep((-0.6), 0.6, n.x);
        var rimHue: vec3f = mix(vec3f(0.62, 0.96, 1.0), vec3f(0.92, 0.68, 1.0), side);
    tint = mix(vec3f(0.95, 0.97, 1.0), rimHue, (pow((1.0 - ndv), 2.2) * 0.45));
}
    var col: vec3f = (((env * fres) * tint) + (specCol * spec));
if (((matId > 1.5) && (_uniforms.light_mode == 0))) {
        var side: f32 = smoothstep((-1.2), 1.2, p.x);
        var rimC: vec3f = mix(vec3f(0.10, 0.92, 1.0), vec3f(0.82, 0.34, 1.0), side);
    col += ((rimC * pow((1.0 - ndv), 3.2)) * 0.55);
}
return col;
}

fn shadeMercury(_arg_p: vec3f, _arg_n: vec3f, _arg_rd: vec3f, _arg_matId: f32) -> vec3f {
    var p: vec3f = _arg_p;
    var n: vec3f = _arg_n;
    var rd: vec3f = _arg_rd;
    var matId: f32 = _arg_matId;
    var rDir: vec3f = reflect(rd, n);
    var ndv: f32 = clamp(dot(n, (-rd)), 0.0, 1.0);
    var ao: f32 = calcAO(p, n);
    var f0: f32 = select(0.76, 0.78, (matId > 1.5));
    var fres: f32 = mix(f0, 0.99, pow((1.0 - ndv), 3.6));
    var reflCol: vec3f;
    var rHit: vec2f = marchReflection((p + (n * 0.015)), rDir, 6.5);
if ((rHit.x > 0.0)) {
        var rp: vec3f = ((p + (n * 0.015)) + (rDir * rHit.x));
        var rn: vec3f = calcNormal(rp);
    reflCol = (shadeChromeSimple(rp, rn, rDir, rHit.y) * 0.88);
    reflCol += (evalOrbitalRing((p + (n * 0.015)), rDir, rHit.x) * 0.85);
}
else {
    reflCol = sampleStudioEnv(rDir, false);
    reflCol += (evalOrbitalRing((p + (n * 0.015)), rDir, 10.0) * 0.90);
}
    var keyDir: vec3f = select(normalize(vec3f((-0.34), 0.72, 0.60)), normalize(vec3f(0.88, 0.38, 0.28)), (_uniforms.light_mode == 2));
    var spec1: f32 = pow(max(dot(n, normalize((keyDir - rd))), 0.0), 120.0);
    var rimDirL: vec3f = normalize(vec3f((-0.85), (-0.05), 0.45));
    var rimDirR: vec3f = normalize(vec3f(0.85, (-0.05), 0.45));
    var specL: f32 = pow(max(dot(n, normalize((rimDirL - rd))), 0.0), 48.0);
    var specR: f32 = pow(max(dot(n, normalize((rimDirR - rd))), 0.0), 48.0);
    var col: vec3f = ((reflCol * fres) * mix(0.45, 1.0, ao));
if ((_uniforms.light_mode == 1)) {
    col += ((vec3f(1.15) * spec1) + (vec3f(0.45) * (specL + specR)));
}
else {
    if ((_uniforms.light_mode == 2)) {
        col += ((vec3f(1.5, 1.42, 1.32) * spec1) + ((vec3f(0.20, 0.40, 0.65) * specL) * 0.35));
    }
    else {
        if ((_uniforms.light_mode == 3)) {
                var backRim: f32 = pow((1.0 - ndv), 2.8);
                var rimHue: vec3f = mix(vec3f(0.15, 0.92, 1.0), vec3f(0.85, 0.35, 1.0), smoothstep((-0.6), 0.6, n.x));
            col += (((rimHue * backRim) * 2.1) + ((vec3f(1.1) * spec1) * 0.5));
        }
        else {
                var side: f32 = smoothstep((-0.75), 0.75, (n.x + (0.25 * (p.x - gOrbCenter.x))));
                var rimHue: vec3f = mix(vec3f(0.10, 0.92, 1.0), vec3f(0.86, 0.32, 1.0), side);
            col += (vec3f(1.05, 1.08, 1.12) * spec1);
            col += ((vec3f(0.10, 0.90, 1.00) * specL) * 0.55);
            col += ((vec3f(0.88, 0.28, 1.00) * specR) * 0.55);
            col += ((rimHue * pow((1.0 - ndv), 3.5)) * select(0.38, 0.62, (matId > 1.5)));
        }
    }
}
return col;
}

fn shadeFloor(_arg_p: vec3f, _arg_rd: vec3f) -> vec3f {
    var p: vec3f = _arg_p;
    var rd: vec3f = _arg_rd;
    var tileUV: vec2f = (p.xz / 1.35);
    var grid: vec2f = (abs((fract((tileUV - 0.5)) - 0.5)) / max(fwidth(tileUV), vec2f(0.004)));
    var seam: f32 = (1.0 - clamp(min(grid.x, grid.y), 0.0, 1.0));
    var gDist: vec2f = abs((fract((tileUV - 0.5)) - 0.5));
    var seamMask: f32 = (smoothstep(0.016, 0.002, min(gDist.x, gDist.y)) * exp(((-length(p.xz)) * 0.09)));
seam = max((seam * 0.35), seamMask);
    var scuff: f32 = fbm2(((p.xz * 1.15) + vec2f(3.2, (-1.7))));
    var gloss: f32 = smoothstep(0.32, 0.68, scuff);
    var n1: f32 = vnoise((p.xz * 3.5));
    var n2: f32 = vnoise(((p.xz * 3.5) + vec2f(0.08, 0.0)));
    var n3: f32 = vnoise(((p.xz * 3.5) + vec2f(0.0, 0.08)));
    var fn_r: vec3f = normalize(vec3f(((n1 - n2) * (0.045 - (0.025 * gloss))), 1.0, ((n1 - n3) * (0.045 - (0.025 * gloss)))));
    var rDir: vec3f = reflect(rd, fn_r);
rDir = vec3f((rDir).x, max(rDir.y, 0.005), (rDir).z);
    var reflCol: vec3f;
    var rHit: vec2f = marchReflection((p + vec3f(0.0, 0.01, 0.0)), rDir, 12.0);
if ((rHit.x > 0.0)) {
        var rp: vec3f = ((p + vec3f(0.0, 0.01, 0.0)) + (rDir * rHit.x));
        var rn: vec3f = calcNormal(rp);
    reflCol = shadeChromeSimple(rp, rn, rDir, rHit.y);
    reflCol += (evalOrbitalRing((p + vec3f(0.0, 0.01, 0.0)), rDir, rHit.x) * 0.95);
}
else {
    reflCol = sampleStudioEnv(rDir, false);
    reflCol += (evalOrbitalRing((p + vec3f(0.0, 0.01, 0.0)), rDir, 14.0) * 0.95);
}
    var rOrbXZ: f32 = length((p.xz - gOrbCenter.xz));
    var orbShadow: f32 = mix(0.28, 1.0, smoothstep(0.25, 1.95, rOrbXZ));
    var ringShadow: f32 = mix(0.76, 1.0, smoothstep(0.0, 0.45, abs((rOrbXZ - 1.85))));
    var shadow: f32 = (orbShadow * ringShadow);
    var ndv: f32 = clamp(dot(fn_r, (-rd)), 0.0, 1.0);
    var fres: f32 = mix(0.16, 0.88, pow((1.0 - ndv), 3.2));
    var reflStrength: f32 = ((fres * mix(0.28, 0.92, gloss)) * (1.0 - (0.72 * seam)));
    var baseCol: vec3f = select(vec3f(0.0032, 0.0040, 0.0068), vec3f(0.012), (_uniforms.light_mode == 1));
if ((_uniforms.light_mode == 0)) {
        var side: f32 = smoothstep((-2.2), 2.2, p.x);
        var stageGlow: vec3f = mix(vec3f(0.05, 0.38, 0.52), vec3f(0.42, 0.14, 0.55), side);
    baseCol += ((stageGlow * 0.055) * exp(((-rOrbXZ) * 0.50)));
}
    var col: vec3f = ((baseCol * shadow) + ((reflCol * reflStrength) * mix(0.50, 1.0, shadow)));
    var seamTint: vec3f = select(vec3f(0.025, 0.042, 0.068), vec3f(0.06), (_uniforms.light_mode == 1));
col = mix(col, (seamTint * shadow), (seam * 0.55));
    var dist: f32 = length(p.xz);
    var fog: f32 = (1.0 - exp((((-dist) * dist) * 0.0075)));
    var horizonCol: vec3f = sampleStudioEnv(vec3f(rd.x, 0.02, rd.z), true);
col = mix(col, horizonCol, clamp(fog, 0.0, 0.85));
return col;
}

fn acesTonemap(_arg_x: vec3f) -> vec3f {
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
initChoreography();
    var uv: vec2f = ((_fc.xy - (0.5 * _uniforms.res.xy)) / _uniforms.res.y);
    var ro: vec3f;
    var ta: vec3f;
    var fl: f32;
if ((_uniforms.cam_mode == 1)) {
    ro = vec3f(0.48, 1.66, 2.48);
    ta = vec3f(0.06, 1.50, 0.00);
    fl = 2.02;
}
else {
    ro = vec3f(0.00, 1.54, 6.42);
    ta = vec3f(0.00, 1.26, 0.00);
    fl = 1.62;
}
    var cw: vec3f = normalize((ta - ro));
    var cu: vec3f = normalize(cross(cw, vec3f(0.0, 1.0, 0.0)));
    var cv: vec3f = cross(cu, cw);
    var rd: vec3f = normalize((((uv.x * cu) + (uv.y * cv)) + (fl * cw)));
    var tFloor: f32 = select((-1.0), ((-ro.y) / rd.y), (rd.y < (-0.0004)));
    var tMax: f32 = select(26.0, min(tFloor, 26.0), (tFloor > 0.0));
    var hit: vec2f = marchPrimary(ro, rd, tMax);
    var col: vec3f;
    var tOcclude: f32;
if ((hit.x > 0.0)) {
    tOcclude = hit.x;
        var p: vec3f = (ro + (rd * hit.x));
        var n: vec3f = calcNormal(p);
    col = shadeMercury(p, n, rd, hit.y);
}
else {
    if (((tFloor > 0.0) && (tFloor < 26.0))) {
        tOcclude = tFloor;
            var p: vec3f = (ro + (rd * tFloor));
        col = shadeFloor(p, rd);
    }
    else {
        tOcclude = 26.0;
        col = sampleStudioEnv(rd, true);
        col += evalStageSpotlights(uv);
    }
}
    var ringLight: vec3f = evalOrbitalRing(ro, rd, tOcclude);
col += ringLight;
    var toOrb: vec3f = (gOrbCenter - ro);
    var proj: f32 = max(dot(toOrb, rd), 0.0);
    var dRayOrb: f32 = length((toOrb - (rd * proj)));
    var halo: f32 = (exp(((-dRayOrb) * 2.15)) * 0.036);
if ((_uniforms.light_mode == 0)) {
        var haloCol: vec3f = mix(vec3f(0.06, 0.72, 0.95), vec3f(0.68, 0.22, 0.98), smoothstep((-0.35), 0.35, uv.x));
    col += (haloCol * halo);
}
else {
    if ((_uniforms.light_mode == 1)) {
        col += (vec3f(0.025) * halo);
    }
    else {
        if ((_uniforms.light_mode == 3)) {
                var haloCol: vec3f = mix(vec3f(0.10, 0.85, 1.0), vec3f(0.84, 0.30, 1.0), smoothstep((-0.35), 0.35, uv.x));
            col += ((haloCol * exp(((-dRayOrb) * 2.45))) * 0.14);
        }
    }
}
    var vig: f32 = (1.0 - (0.24 * dot(uv, uv)));
col *= clamp(vig, 0.70, 1.0);
col = max(col, vec3f(0.00075, 0.00085, 0.00125));
col *= 0.88;
col = (acesTonemap(col) * 0.985);
col = pow(max(col, vec3f(0.0)), vec3f((1.0 / 2.2)));
if ((_uniforms.light_mode == 1)) {
        var g: f32 = dot(col, vec3f(0.2126, 0.7152, 0.0722));
    col = vec3f(g);
}
return vec4f(col, 1.0);
}

