// Ported from vfx_animated/lib/01_charge_and_release_energy_nova.glsl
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
@group(0) @binding(0) var<uniform> u: Uniforms;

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

const SPHERE_C: vec3f = vec3f(0.0, 0.02, 0.0);

const FLOOR_Y: f32 = (-1.16);

const RING_Y: f32 = 0.62;

fn hash12(_arg_p: vec2f) -> f32 {
    var p: vec2f = _arg_p;
    var p3: vec3f = fract((p.xyx * 0.1031));
p3 += dot(p3, (p3.yzx + 33.33));
return fract(((p3.x + p3.y) * p3.z));
}

fn hash22(_arg_p: vec2f) -> vec2f {
    var p: vec2f = _arg_p;
    var p3: vec3f = fract((p.xyx * vec3f(0.1031, 0.1030, 0.0973)));
p3 += dot(p3, (p3.yzx + 33.33));
return fract(((p3.xx + p3.yz) * p3.zy));
}

fn hash13(_arg_p3: vec3f) -> f32 {
    var p3: vec3f = _arg_p3;
p3 = fract((p3 * 0.1031));
p3 += dot(p3, (p3.zyx + 31.32));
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

fn vnoise3(_arg_p: vec3f) -> f32 {
    var p: vec3f = _arg_p;
    var i: vec3f = floor(p);
    var f: vec3f = fract(p);
    var u: vec3f = ((f * f) * (3.0 - (2.0 * f)));
    var n000: f32 = hash13(i);
    var n100: f32 = hash13((i + vec3f(1.0, 0.0, 0.0)));
    var n010: f32 = hash13((i + vec3f(0.0, 1.0, 0.0)));
    var n110: f32 = hash13((i + vec3f(1.0, 1.0, 0.0)));
    var n001: f32 = hash13((i + vec3f(0.0, 0.0, 1.0)));
    var n101: f32 = hash13((i + vec3f(1.0, 0.0, 1.0)));
    var n011: f32 = hash13((i + vec3f(0.0, 1.0, 1.0)));
    var n111: f32 = hash13((i + vec3f(1.0, 1.0, 1.0)));
    var nx00: f32 = mix(n000, n100, u.x);
    var nx10: f32 = mix(n010, n110, u.x);
    var nx01: f32 = mix(n001, n101, u.x);
    var nx11: f32 = mix(n011, n111, u.x);
return mix(mix(nx00, nx10, u.y), mix(nx01, nx11, u.y), u.z);
}

fn fbm2(_arg_p: vec2f) -> f32 {
    var p: vec2f = _arg_p;
    var s: f32 = 0.0;
    var a: f32 = 0.5;
    var m: mat2x2f = mat2x2f(1.6, 1.2, (-1.2), 1.6);
for (var i: i32 = 0; (i < 4); i++) {
    s += (a * vnoise2(p));
    p = (m * p);
    a *= 0.5;
}
return s;
}

fn fbm3(_arg_p: vec3f) -> f32 {
    var p: vec3f = _arg_p;
    var s: f32 = 0.0;
    var a: f32 = 0.52;
for (var i: i32 = 0; (i < 3); i++) {
    s += (a * vnoise3(p));
    p = ((p * 2.04) + vec3f(17.1, 31.7, 11.3));
    a *= 0.5;
}
return s;
}

fn ridged3(_arg_p: vec3f) -> f32 {
    var p: vec3f = _arg_p;
    var s: f32 = 0.0;
    var a: f32 = 0.55;
for (var i: i32 = 0; (i < 3); i++) {
        var n: f32 = (1.0 - abs(((2.0 * vnoise3(p)) - 1.0)));
    s += ((a * n) * n);
    p = ((p * 2.12) + vec3f(9.4, 23.1, 15.7));
    a *= 0.48;
}
return s;
}

fn rot2(_arg_a: f32) -> mat2x2f {
    var a: f32 = _arg_a;
    var c: f32 = cos(a);
    var s: f32 = sin(a);
return mat2x2f(c, (-s), s, c);
}

struct AnimState {
    phase: f32,
    tauP: f32,
    charge: f32,
    burst: f32,
    shockProg: f32,
    shockVis: f32,
    boltPower: f32,
    sphereR: f32,
    ringInner: f32,
    ringOuter: f32,
};

fn evalAnim(_arg_t: f32) -> AnimState {
    var t: f32 = _arg_t;
    var st: AnimState;
    var p: f32 = fract((t / 3.0));
st.phase = p;
st.tauP = (TAU * p);
    var cUp: f32 = smoothstep(0.0, 0.30, p);
    var cDrop: f32 = (1.0 - smoothstep(0.30, 0.36, p));
st.charge = (cUp * cDrop);
    var bRise: f32 = smoothstep(0.30, 0.39, p);
    var bFall: f32 = (1.0 - smoothstep(0.42, 0.94, p));
    var heroPulse: f32 = exp((-pow(((p - 0.40) / 0.11), 2.0)));
st.burst = clamp((((bRise * bFall) * 0.78) + (heroPulse * 0.35)), 0.0, 1.0);
    var sp: f32 = fract((p - 0.31));
st.shockProg = sp;
    var expCurve: f32 = (1.0 - pow((1.0 - clamp((sp / 0.72), 0.0, 1.0)), 2.3));
st.ringInner = mix(0.76, 1.95, expCurve);
st.ringOuter = mix(1.56, 3.22, expCurve);
    var sIn: f32 = smoothstep(0.0, 0.055, sp);
    var sOut: f32 = (1.0 - smoothstep(0.28, 0.68, sp));
    var preHalo: f32 = ((0.24 * smoothstep(0.74, 0.98, sp)) * (1.0 - smoothstep(0.98, 1.0, sp)));
st.shockVis = clamp(((sIn * sOut) + preHalo), 0.0, 1.0);
    var boltStatic: f32 = (0.30 * st.charge);
    var boltMain: f32 = (smoothstep(0.31, 0.37, p) * (1.0 - smoothstep(0.48, 0.88, p)));
st.boltPower = clamp((max(boltStatic, boltMain) + (0.12 * heroPulse)), 0.0, 1.0);
    var compress: f32 = (((-0.14) * smoothstep(0.02, 0.30, p)) * (1.0 - smoothstep(0.30, 0.35, p)));
    var expand: f32 = ((0.08 * smoothstep(0.31, 0.40, p)) * (1.0 - smoothstep(0.45, 0.96, p)));
    var breath: f32 = (0.012 * sin(st.tauP));
st.sphereR = (((0.67 + compress) + expand) + breath);
return st;
}

fn sphereRelief(_arg_p: vec3f, _arg_st: AnimState) -> f32 {
    var p: vec3f = _arg_p;
    var st: AnimState = _arg_st;
    var n: vec3f = normalize(p);
    var ang: f32 = atan2(n.y, n.x);
    var rxy: f32 = length(n.xy);
    var swirl: f32 = ((ang + (3.0 * log((rxy + 0.18)))) - (2.0 * st.tauP));
    var sp: vec3f = (vec3f((n.xy * rot2((-st.tauP))), n.z) * 3.2);
    var turb: f32 = (fbm3(sp) - 0.5);
    var ridges: f32 = ((sin(((swirl * 4.0) + (turb * 5.0))) * 0.5) + 0.5);
return (((ridges * 0.020) + (turb * 0.018)) * (0.65 + (0.35 * st.burst)));
}

fn sdSphereCore(_arg_p: vec3f, _arg_st: AnimState) -> f32 {
    var p: vec3f = _arg_p;
    var st: AnimState = _arg_st;
    var q: vec3f = (p - SPHERE_C);
    var d: f32 = (length(q) - st.sphereR);
if ((d < 0.14)) {
    d -= sphereRelief(q, st);
}
return d;
}

fn sdShockRingClay(_arg_p: vec3f, _arg_st: AnimState) -> f32 {
    var p: vec3f = _arg_p;
    var st: AnimState = _arg_st;
    var q: vec3f = (p - vec3f(0.0, RING_Y, 0.0));
    var r: f32 = length(q.xz);
    var rMid: f32 = (0.5 * (st.ringInner + st.ringOuter));
    var rHalf: f32 = (0.5 * (st.ringOuter - st.ringInner));
    var rotXZ: vec2f = (q.xz * rot2((-st.tauP)));
    var turb: f32 = (fbm3(vec3f((rotXZ * 1.4), (q.y * 2.5))) - 0.5);
    var dr: f32 = (abs(((r - rMid) + (turb * 0.22))) - (rHalf * (0.85 + (0.3 * turb))));
    var thickness: f32 = ((0.065 * (1.0 - (0.55 * clamp((abs((r - rMid)) / max(rHalf, 0.01)), 0.0, 1.0)))) + (turb * 0.04));
    var d2: vec2f = vec2f(max(dr, 0.0), (abs(q.y) - max(thickness, 0.012)));
return ((min(max(d2.x, d2.y), 0.0) + length(max(d2, vec2f(0.0)))) - 0.015);
}

fn sdArenaFloor(_arg_p: vec3f) -> f32 {
    var p: vec3f = _arg_p;
    var d: f32 = (p.y - FLOOR_Y);
    var r: f32 = length(p.xz);
    var r0: f32 = abs((r - 0.40));
    var r1: f32 = abs((r - 0.62));
    var r2: f32 = abs((r - 0.86));
    var r3: f32 = abs((r - 1.14));
    var r4: f32 = abs((r - 1.48));
    var ringD: f32 = min(min(min(r0, r1), min(r2, r3)), r4);
    var groove: f32 = (0.016 * (1.0 - smoothstep(0.015, 0.055, ringD)));
    var tile: vec2f = abs((fract(((p.xz * 0.68) + 0.5)) - 0.5));
    var seam: f32 = min(tile.x, tile.y);
groove += ((0.010 * (1.0 - smoothstep(0.008, 0.028, seam))) * smoothstep(0.95, 1.65, r));
    var rim: f32 = (0.06 * smoothstep(5.9, 6.2, r));
return ((d + groove) - rim);
}

struct BoltDef {
    a: vec3f,
    b: vec3f,
    amp: f32,
    thickness: f32,
    seed: f32,
    weight: f32,
    segs: f32,
};

fn boltJaggedOffset(_arg_u: f32, _arg_seed: f32, _arg_amp: f32, _arg_segs: f32, _arg_phase: f32) -> vec3f {
    var u: f32 = _arg_u;
    var seed: f32 = _arg_seed;
    var amp: f32 = _arg_amp;
    var segs: f32 = _arg_segs;
    var phase: f32 = _arg_phase;
    var env: f32 = sin((u * PI));
    var tf: f32 = (phase * 12.0);
    var t0: f32 = glslModS(floor(tf), 12.0);
    var t1: f32 = glslModS((t0 + 1.0), 12.0);
    var ft: f32 = fract(tf);
ft = ((ft * ft) * (3.0 - (2.0 * ft)));
    var su: f32 = (u * segs);
    var i0: f32 = floor(su);
    var i1: f32 = (i0 + 1.0);
    var fu: f32 = fract(su);
    var r0a: vec2f = (hash22(vec2f((i0 + (seed * 13.7)), ((t0 * 3.1) + seed))) - 0.5);
    var r1a: vec2f = (hash22(vec2f((i1 + (seed * 13.7)), ((t0 * 3.1) + seed))) - 0.5);
    var r0b: vec2f = (hash22(vec2f((i0 + (seed * 13.7)), ((t1 * 3.1) + seed))) - 0.5);
    var r1b: vec2f = (hash22(vec2f((i1 + (seed * 13.7)), ((t1 * 3.1) + seed))) - 0.5);
    var kink1: vec2f = mix(mix(r0a, r1a, fu), mix(r0b, r1b, fu), ft);
    var su2: f32 = ((u * segs) * 2.5);
    var j0: f32 = floor(su2);
    var j1: f32 = (j0 + 1.0);
    var fu2: f32 = fract(su2);
    var f0a: vec2f = (hash22(vec2f(((j0 * 1.3) + (seed * 29.1)), ((t0 * 5.3) + seed))) - 0.5);
    var f1a: vec2f = (hash22(vec2f(((j1 * 1.3) + (seed * 29.1)), ((t0 * 5.3) + seed))) - 0.5);
    var f0b: vec2f = (hash22(vec2f(((j0 * 1.3) + (seed * 29.1)), ((t1 * 5.3) + seed))) - 0.5);
    var f1b: vec2f = (hash22(vec2f(((j1 * 1.3) + (seed * 29.1)), ((t1 * 5.3) + seed))) - 0.5);
    var kink2: vec2f = mix(mix(f0a, f1a, fu2), mix(f0b, f1b, fu2), ft);
    var k: vec2f = ((((kink1 * 1.45) + (kink2 * 0.55)) * amp) * env);
return vec3f(k.x, k.y, ((((kink1.x - kink2.y) * 0.45) * amp) * env));
}

fn getBolt(_arg_idx: i32, _arg_st: AnimState) -> BoltDef {
    var idx: i32 = _arg_idx;
    var st: AnimState = _arg_st;
    var bd: BoltDef;
    var sr: f32 = (st.sphereR * 0.94);
bd.amp = 0.24;
bd.thickness = 0.015;
bd.seed = ((f32(idx) * 2.31) + 1.1);
bd.weight = 1.0;
bd.segs = 11.0;
if ((idx == 0)) {
    bd.a = (SPHERE_C + vec3f(0.0, sr, 0.0));
    bd.b = vec3f(0.06, 3.15, (-0.12));
    bd.amp = 0.26;
    bd.thickness = 0.022;
    bd.weight = 1.30;
    bd.segs = 12.0;
}
else {
    if ((idx == 1)) {
        bd.a = (SPHERE_C + vec3f(0.0, (-sr), 0.0));
        bd.b = vec3f(0.0, (FLOOR_Y + 0.02), 0.0);
        bd.amp = 0.16;
        bd.thickness = 0.023;
        bd.weight = 1.38;
        bd.segs = 8.0;
    }
    else {
        if ((idx == 2)) {
            bd.a = (SPHERE_C + vec3f((-sr), (-0.02), 0.05));
            bd.b = vec3f((-3.65), 0.48, 0.22);
            bd.amp = 0.30;
            bd.thickness = 0.020;
            bd.weight = 1.25;
            bd.segs = 13.0;
        }
        else {
            if ((idx == 3)) {
                bd.a = (SPHERE_C + vec3f(sr, 0.0, 0.04));
                bd.b = vec3f(3.65, 0.56, 0.18);
                bd.amp = 0.30;
                bd.thickness = 0.020;
                bd.weight = 1.25;
                bd.segs = 13.0;
            }
            else {
                if ((idx == 4)) {
                    bd.a = (SPHERE_C + (normalize(vec3f((-0.70), 0.70, 0.08)) * sr));
                    bd.b = vec3f((-2.40), 2.75, (-0.30));
                    bd.amp = 0.24;
                    bd.thickness = 0.013;
                    bd.weight = 0.90;
                    bd.segs = 11.0;
                }
                else {
                    if ((idx == 5)) {
                        bd.a = (SPHERE_C + (normalize(vec3f(0.68, 0.72, 0.06)) * sr));
                        bd.b = vec3f(2.30, 2.80, (-0.25));
                        bd.amp = 0.24;
                        bd.thickness = 0.013;
                        bd.weight = 0.90;
                        bd.segs = 11.0;
                    }
                    else {
                        if ((idx == 6)) {
                            bd.a = (SPHERE_C + (normalize(vec3f((-0.76), (-0.62), 0.18)) * sr));
                            bd.b = vec3f((-1.35), (FLOOR_Y + 0.02), 0.26);
                            bd.amp = 0.18;
                            bd.thickness = 0.013;
                            bd.weight = 0.92;
                            bd.segs = 9.0;
                        }
                        else {
                            if ((idx == 7)) {
                                bd.a = (SPHERE_C + (normalize(vec3f(0.76, (-0.62), 0.15)) * sr));
                                bd.b = vec3f(1.42, (FLOOR_Y + 0.02), 0.22);
                                bd.amp = 0.18;
                                bd.thickness = 0.013;
                                bd.weight = 0.90;
                                bd.segs = 9.0;
                            }
                            else {
                                if ((idx == 8)) {
                                    bd.a = vec3f((-1.45), 0.12, 0.12);
                                    bd.b = vec3f((-2.90), (-0.62), 0.05);
                                    bd.amp = 0.20;
                                    bd.thickness = 0.010;
                                    bd.weight = 0.72;
                                    bd.segs = 8.0;
                                }
                                else {
                                    if ((idx == 9)) {
                                        bd.a = vec3f(1.48, 0.16, 0.10);
                                        bd.b = vec3f(2.85, (-0.58), 0.04);
                                        bd.amp = 0.20;
                                        bd.thickness = 0.010;
                                        bd.weight = 0.72;
                                        bd.segs = 8.0;
                                    }
                                    else {
                                        if ((idx == 10)) {
                                            bd.a = vec3f(0.02, 1.48, (-0.05));
                                            bd.b = vec3f(1.05, 2.55, (-0.18));
                                            bd.amp = 0.18;
                                            bd.thickness = 0.009;
                                            bd.weight = 0.65;
                                            bd.segs = 7.0;
                                        }
                                        else {
                                            if ((idx == 11)) {
                                                bd.a = vec3f((-0.02), 1.32, (-0.04));
                                                bd.b = vec3f((-1.15), 2.38, (-0.20));
                                                bd.amp = 0.18;
                                                bd.thickness = 0.009;
                                                bd.weight = 0.65;
                                                bd.segs = 7.0;
                                            }
                                            else {
                                                if ((idx == 12)) {
                                                    bd.a = (SPHERE_C + (normalize(vec3f((-0.92), (-0.35), (-0.10))) * sr));
                                                    bd.b = vec3f((-2.35), (-0.78), (-0.15));
                                                    bd.amp = 0.18;
                                                    bd.thickness = 0.010;
                                                    bd.weight = 0.68;
                                                    bd.segs = 8.0;
                                                }
                                                else {
                                                    bd.a = (SPHERE_C + (normalize(vec3f(0.92, (-0.35), (-0.10))) * sr));
                                                    bd.b = vec3f(2.42, (-0.72), (-0.12));
                                                    bd.amp = 0.18;
                                                    bd.thickness = 0.010;
                                                    bd.weight = 0.68;
                                                    bd.segs = 8.0;
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
return bd;
}

fn rayBoltDist(_arg_ro: vec3f, _arg_rd: vec3f, _arg_bd: BoltDef, _arg_phase: f32) -> vec2f {
    var ro: vec3f = _arg_ro;
    var rd: vec3f = _arg_rd;
    var bd: BoltDef = _arg_bd;
    var phase: f32 = _arg_phase;
    var ba: vec3f = (bd.b - bd.a);
    var oa: vec3f = (ro - bd.a);
    var baba: f32 = dot(ba, ba);
    var bard: f32 = dot(ba, rd);
    var baoa: f32 = dot(ba, oa);
    var rdoa: f32 = dot(rd, oa);
    var denom: f32 = max((baba - (bard * bard)), 1e-4);
    var tRay: f32 = max((((baba * (-rdoa)) + (bard * baoa)) / denom), 0.05);
    var u: f32 = clamp(((baoa + (bard * tRay)) / max(baba, 1e-4)), 0.0, 1.0);
    var dir: vec3f = normalize(ba);
    var upRef: vec3f = select(vec3f(0.0, 1.0, 0.0), vec3f(1.0, 0.0, 0.0), (abs(dir.y) > 0.9));
    var tx: vec3f = normalize(cross(dir, upRef));
    var ty: vec3f = cross(dir, tx);
    var disp: vec3f = boltJaggedOffset(u, bd.seed, bd.amp, bd.segs, phase);
    var pt: vec3f = ((((bd.a + (ba * u)) + (tx * disp.x)) + (ty * disp.y)) + (dir * (disp.z * 0.15)));
    var tNew: f32 = max(dot((pt - ro), rd), 0.05);
    var rayP: vec3f = (ro + (rd * tNew));
return vec2f(length((rayP - pt)), tNew);
}

fn sdBoltClay(_arg_p: vec3f, _arg_bd: BoltDef, _arg_phase: f32) -> f32 {
    var p: vec3f = _arg_p;
    var bd: BoltDef = _arg_bd;
    var phase: f32 = _arg_phase;
    var ba: vec3f = (bd.b - bd.a);
    var u: f32 = clamp((dot((p - bd.a), ba) / max(dot(ba, ba), 1e-4)), 0.0, 1.0);
    var dir: vec3f = normalize(ba);
    var upRef: vec3f = select(vec3f(0.0, 1.0, 0.0), vec3f(1.0, 0.0, 0.0), (abs(dir.y) > 0.9));
    var tx: vec3f = normalize(cross(dir, upRef));
    var ty: vec3f = cross(dir, tx);
    var disp: vec3f = boltJaggedOffset(u, bd.seed, bd.amp, bd.segs, phase);
    var pt: vec3f = (((bd.a + (ba * u)) + (tx * disp.x)) + (ty * disp.y));
    var rad: f32 = (bd.thickness * (0.85 + (0.55 * (1.0 - u))));
return (length((p - pt)) - rad);
}

fn mapClay(_arg_p: vec3f, _arg_st: AnimState) -> vec2f {
    var p: vec3f = _arg_p;
    var st: AnimState = _arg_st;
    var dSph: f32 = sdSphereCore(p, st);
    var res: vec2f = vec2f(dSph, 1.0);
    var dFlr: f32 = sdArenaFloor(p);
if ((dFlr < res.x)) {
    res = vec2f(dFlr, 2.0);
}
if ((st.shockVis > 0.05)) {
        var dRing: f32 = sdShockRingClay(p, st);
    if ((dRing < res.x)) {
        res = vec2f(dRing, 3.0);
    }
}
if ((st.boltPower > 0.1)) {
        var dBolt: f32 = 1e5;
    for (var i: i32 = 0; (i < 8); i++) {
            var bd: BoltDef = getBolt(i, st);
        dBolt = min(dBolt, sdBoltClay(p, bd, st.phase));
    }
    if ((dBolt < res.x)) {
        res = vec2f(dBolt, 4.0);
    }
}
return res;
}

fn calcClayNormal(_arg_p: vec3f, _arg_st: AnimState) -> vec3f {
    var p: vec3f = _arg_p;
    var st: AnimState = _arg_st;
    let h: f32 = 0.002;
    let k: vec2f = vec2f(1.0, (-1.0));
return normalize(((((k.xyy * mapClay((p + (k.xyy * h)), st).x) + (k.yyx * mapClay((p + (k.yyx * h)), st).x)) + (k.yxy * mapClay((p + (k.yxy * h)), st).x)) + (k.xxx * mapClay((p + (k.xxx * h)), st).x)));
}

fn evalVolumetricPlasmaSphere(_arg_ro: vec3f, _arg_rd: vec3f, _arg_maxT: f32, _arg_st: AnimState, _arg_steps: i32, _arg_jitter: f32) -> vec4f {
    var ro: vec3f = _arg_ro;
    var rd: vec3f = _arg_rd;
    var maxT: f32 = _arg_maxT;
    var st: AnimState = _arg_st;
    var steps: i32 = _arg_steps;
    var jitter: f32 = _arg_jitter;
    var outerR: f32 = (st.sphereR * 1.16);
    var oc: vec3f = (ro - SPHERE_C);
    var b: f32 = dot(oc, rd);
    var c: f32 = (dot(oc, oc) - (outerR * outerR));
    var disc: f32 = ((b * b) - c);
if ((disc <= 0.0)) {
    return vec4f(0.0, 0.0, 0.0, 1.0);
}
    var sq: f32 = sqrt(disc);
    var t0: f32 = max(((-b) - sq), 0.02);
    var t1: f32 = min(((-b) + sq), maxT);
if ((t1 <= t0)) {
    return vec4f(0.0, 0.0, 0.0, 1.0);
}
    var dt: f32 = ((t1 - t0) / f32(steps));
    var t: f32 = (t0 + (dt * jitter));
    var accum: vec3f = vec3f(0.0);
    var trans: f32 = 1.0;
    var rotA: f32 = (-st.tauP);
    var rotB: f32 = st.tauP;
for (var i: i32 = 0; (i < 24); i++) {
    if (((i >= steps) || (trans < 0.02))) {
        break;
    }
        var p: vec3f = ((ro + (rd * t)) - SPHERE_C);
        var r: f32 = length(p);
        var rn: f32 = (r / st.sphereR);
    if ((rn < 1.15)) {
            var rxy: f32 = length(p.xy);
            var twist: f32 = ((3.4 * log((rxy + 0.16))) + rotA);
            var q: vec3f = p;
        q = vec3f(((q.xy * rot2(twist))).x, ((q.xy * rot2(twist))).y, (q).z);
            var q2: vec3f = p;
        q2 = vec3f(((q2.xz * rot2((rotB + (r * 2.2))))).x, (q2).y, ((q2.xz * rot2((rotB + (r * 2.2))))).y);
            var warp: vec3f = (vec3f(fbm3(((q * 2.4) + vec3f(0.0, 2.3, 1.7))), fbm3(((q * 2.4) + vec3f(5.1, (-1.4), 3.2))), fbm3(((q * 2.4) + vec3f((-3.3), 4.1, (-2.5))))) - 0.5);
            var qp: vec3f = ((q * 3.1) + (warp * 1.45));
            var nCloud: f32 = fbm3(qp);
            var nFil: f32 = ridged3(((qp * 1.35) + vec3f(0.0, 0.0, (p.z * 2.0))));
            var nCyan: f32 = ridged3(((q2 * 3.8) + (warp * 1.1)));
            var coreAbsorb: f32 = smoothstep(0.46, 0.14, rn);
            var plasmaBand: f32 = (smoothstep(0.24, 0.54, rn) * (1.0 - smoothstep(0.84, 1.06, rn)));
            var violetDens: f32 = (smoothstep(0.36, 0.80, nCloud) * plasmaBand);
            var asymV: f32 = (0.65 + (0.55 * smoothstep((-0.4), 0.55, (p.x - (0.25 * p.y)))));
            var goldFil: f32 = ((pow(clamp(nFil, 0.0, 1.0), 4.6) * smoothstep(0.26, 0.52, rn)) * (1.0 - smoothstep(0.82, 1.00, rn)));
            var goldHot: f32 = ((pow(clamp(nFil, 0.0, 1.0), 9.0) * smoothstep(0.28, 0.50, rn)) * (1.0 - smoothstep(0.86, 1.02, rn)));
            var shellEnv: f32 = exp((-pow(((rn - 0.94) / 0.11), 2.0)));
            var cyanShell: f32 = (shellEnv * (0.45 + (0.85 * pow(clamp(nCyan, 0.0, 1.0), 2.2))));
            var nDir: vec3f = (p / max(r, 1e-4));
            var rimBoost: f32 = (0.35 + (1.35 * pow((1.0 - abs(dot(nDir, rd))), 2.2)));
            var emit: vec3f = vec3f(0.0);
        emit += (((vec3f(0.44, 0.06, 0.98) * violetDens) * asymV) * 1.55);
        emit += (((vec3f(0.80, 0.18, 1.00) * pow(violetDens, 2.0)) * asymV) * 0.95);
        emit += ((vec3f(1.00, 0.56, 0.08) * goldFil) * 3.20);
        emit += ((vec3f(1.00, 0.88, 0.44) * goldHot) * 2.80);
        emit += (((vec3f(0.08, 0.82, 1.00) * cyanShell) * rimBoost) * 1.65);
        emit += (((vec3f(0.45, 0.95, 1.00) * pow(cyanShell, 2.0)) * rimBoost) * 0.85);
            var voidEdge: f32 = (exp((-pow(((rn - 0.30) / 0.08), 2.0))) * (0.4 + (0.6 * nFil)));
        emit += ((vec3f(0.18, 0.14, 0.68) * voidEdge) * 0.65);
        emit *= ((0.85 + (0.32 * st.burst)) + (0.18 * st.charge));
        if ((u.light_mode == 2)) {
                var lDir: vec3f = normalize(vec3f(0.88, 0.28, 0.38));
                var keyL: f32 = (0.35 + (0.85 * max(dot(nDir, lDir), 0.0)));
            emit = (((emit * 0.65) * keyL) + (((vec3f(0.55, 0.62, 0.78) * shellEnv) * max(dot(nDir, lDir), 0.0)) * 0.9));
        }
        else {
            if ((u.light_mode == 3)) {
                    var lDir: vec3f = normalize(vec3f(0.0, 0.35, (-1.0)));
                    var backL: f32 = (pow((1.0 - abs(dot(nDir, rd))), 2.2) * (0.5 + (0.5 * max(dot(nDir, lDir), 0.0))));
                emit = ((emit * 0.72) + (((vec3f(0.24, 0.84, 1.0) * shellEnv) * backL) * 1.5));
            }
        }
            var sigma: f32 = (((coreAbsorb * 7.5) + (violetDens * 1.15)) + (cyanShell * 0.45));
            var stepTrans: f32 = exp(((-sigma) * dt));
        accum += ((trans * emit) * dt);
        trans *= stepTrans;
    }
    t += dt;
}
return vec4f(accum, trans);
}

fn evalVolumetricShockwave(_arg_ro: vec3f, _arg_rd: vec3f, _arg_maxT: f32, _arg_st: AnimState, _arg_steps: i32, _arg_jitter: f32) -> vec3f {
    var ro: vec3f = _arg_ro;
    var rd: vec3f = _arg_rd;
    var maxT: f32 = _arg_maxT;
    var st: AnimState = _arg_st;
    var steps: i32 = _arg_steps;
    var jitter: f32 = _arg_jitter;
if ((st.shockVis <= 0.005)) {
    return vec3f(0.0);
}
    var halfH: f32 = 0.34;
    var yMin: f32 = (RING_Y - halfH);
    var yMax: f32 = (RING_Y + halfH);
    var t0: f32;
    var t1: f32;
if ((abs(rd.y) < 1e-4)) {
    if (((ro.y < yMin) || (ro.y > yMax))) {
        return vec3f(0.0);
    }
    t0 = 0.1;
    t1 = maxT;
}
else {
        var ta: f32 = ((yMin - ro.y) / rd.y);
        var tb: f32 = ((yMax - ro.y) / rd.y);
    t0 = min(ta, tb);
    t1 = max(ta, tb);
}
t0 = max(t0, 0.1);
t1 = min(t1, maxT);
if ((t1 <= t0)) {
    return vec3f(0.0);
}
    var rBound: f32 = (st.ringOuter * 1.38);
    var aXZ: f32 = dot(rd.xz, rd.xz);
if ((aXZ > 1e-5)) {
        var bXZ: f32 = dot(ro.xz, rd.xz);
        var cXZ: f32 = (dot(ro.xz, ro.xz) - (rBound * rBound));
        var dXZ: f32 = ((bXZ * bXZ) - (aXZ * cXZ));
    if ((dXZ <= 0.0)) {
        return vec3f(0.0);
    }
        var sq: f32 = sqrt(dXZ);
    t0 = max(t0, (((-bXZ) - sq) / aXZ));
    t1 = min(t1, (((-bXZ) + sq) / aXZ));
    if ((t1 <= t0)) {
        return vec3f(0.0);
    }
}
    var dt: f32 = ((t1 - t0) / f32(steps));
    var t: f32 = (t0 + (dt * jitter));
    var rIn: f32 = st.ringInner;
    var rOut: f32 = st.ringOuter;
    var rSpan: f32 = max((rOut - rIn), 0.1);
    var accum: vec3f = vec3f(0.0);
    var trans: f32 = 1.0;
for (var i: i32 = 0; (i < 18); i++) {
    if (((i >= steps) || (trans < 0.04))) {
        break;
    }
        var p: vec3f = (ro + (rd * t));
        var r: f32 = length(p.xz);
    if (((r > (rIn * 0.65)) && (r < (rOut * 1.35)))) {
            var dy: f32 = (p.y - RING_Y);
            var shear: f32 = ((-st.tauP) + (1.15 * log((r + 0.35))));
            var swXZ: vec2f = (p.xz * rot2(shear));
            var sp: vec3f = vec3f((swXZ * 1.35), (dy * 3.8));
            var warp1: vec3f = (vec3f(fbm3((sp + vec3f(0.0, 3.1, 1.4))), fbm3((sp + vec3f(4.7, (-2.2), 2.8))), fbm3((sp + vec3f((-2.9), 1.5, (-3.6))))) - 0.5);
            var rWarped: f32 = ((r + (warp1.x * 0.42)) + (warp1.y * 0.22));
            var rn: f32 = ((rWarped - rIn) / rSpan);
            var radialEnv: f32 = (smoothstep((-0.12), 0.22, rn) * (1.0 - smoothstep(0.68, 1.18, rn)));
            var thick: f32 = (0.11 + ((0.10 * (warp1.z + 0.5)) * (1.0 - (0.4 * clamp(rn, 0.0, 1.0)))));
            var vertEnv: f32 = exp((-pow(((dy + (warp1.z * 0.07)) / thick), 2.0)));
            var env: f32 = (radialEnv * vertEnv);
        if ((env > 0.004)) {
                var streamXZ: vec2f = (p.xz * rot2((shear * 1.45)));
                var pTurb: vec3f = (vec3f((streamXZ * 2.15), (dy * 4.6)) + (warp1 * 1.55));
                var nebCloud: f32 = fbm3(pTurb);
                var filRidge: f32 = ridged3(((pTurb * 1.45) + vec3f((warp1.yx * 1.2), 0.0)));
                var fineWisp: f32 = ridged3((vec3f((streamXZ * 4.2), (dy * 6.5)) + (warp1 * 2.1)));
                var violetMask: f32 = (smoothstep((-0.05), 0.32, rn) * (1.0 - smoothstep(0.54, 0.96, rn)));
                var violetCloud: f32 = (smoothstep(0.32, 0.78, nebCloud) * violetMask);
                var goldMask: f32 = smoothstep(0.14, 0.74, rn);
                var goldWisps: f32 = (pow(clamp(filRidge, 0.0, 1.0), 3.4) * (0.38 + (0.62 * goldMask)));
                var goldHot: f32 = (pow(clamp(fineWisp, 0.0, 1.0), 6.2) * (0.30 + (0.70 * goldMask)));
                var outerTail: f32 = (smoothstep(0.55, 1.05, rn) * pow(clamp(fineWisp, 0.0, 1.0), 8.0));
                var innerCyan: f32 = (exp((-pow(((rn - 0.10) / 0.14), 2.0))) * pow(clamp(filRidge, 0.0, 1.0), 2.2));
                var vCol: vec3f = (((vec3f(0.46, 0.06, 0.98) * violetCloud) * 1.85) + ((vec3f(0.76, 0.18, 1.00) * pow(violetCloud, 2.2)) * 1.15));
                var gCol: vec3f = (((vec3f(1.00, 0.52, 0.05) * goldWisps) * 3.10) + (vec3f(1.00, 0.84, 0.32) * ((goldHot * 3.40) + (outerTail * 4.50))));
                var cCol: vec3f = ((vec3f(0.10, 0.78, 1.00) * innerCyan) * 1.10);
                var goldCut: f32 = clamp(((goldWisps * 1.2) + goldHot), 0.0, 1.0);
                var emit: vec3f = ((((vCol * (1.0 - (0.50 * goldCut))) + gCol) + cCol) * env);
                var sigma: f32 = (((violetCloud * 0.85) + (goldWisps * 0.45)) * env);
            accum += ((trans * emit) * dt);
            trans *= exp(((-sigma) * dt));
        }
    }
    t += dt;
}
    var gain: f32 = (st.shockVis * (0.92 + (0.35 * st.burst)));
if ((u.light_mode == 2)) {
    gain *= 0.65;
}
if ((u.light_mode == 3)) {
    gain *= 0.78;
}
return (accum * gain);
}

fn evalLightning(_arg_ro: vec3f, _arg_rd: vec3f, _arg_maxT: f32, _arg_st: AnimState) -> vec3f {
    var ro: vec3f = _arg_ro;
    var rd: vec3f = _arg_rd;
    var maxT: f32 = _arg_maxT;
    var st: AnimState = _arg_st;
    var col: vec3f = vec3f(0.0);
if ((st.boltPower > 0.01)) {
    for (var i: i32 = 0; (i < 14); i++) {
            var bd: BoltDef = getBolt(i, st);
            var dm: vec2f = rayBoltDist(ro, rd, bd, st.phase);
            var d: f32 = dm.x;
            var tHit: f32 = dm.y;
        if ((tHit >= maxT)) {
            continue;
        }
            var flick: f32 = (0.76 + (0.24 * sin(((st.tauP * 4.0) + (bd.seed * 5.2)))));
            var boltMask: f32 = select(smoothstep(0.20, 0.60, st.boltPower), 1.0, (i < 4));
            var w: f32 = (((bd.weight * flick) * boltMask) * st.boltPower);
            var core: f32 = exp((-pow((d / (bd.thickness * 0.48)), 1.85)));
            var mid: f32 = exp(((-d) / (bd.thickness * 2.0)));
            var halo: f32 = exp(((-d) / (bd.thickness * 5.8)));
            var boltCol: vec3f = ((((vec3f(0.96, 0.99, 1.00) * core) * 1.75) + ((vec3f(0.14, 0.74, 1.00) * mid) * 0.85)) + ((vec3f(0.42, 0.20, 1.00) * halo) * 0.22));
        col += (boltCol * w);
    }
}
if ((st.charge > 0.02)) {
        var tPlane: f32 = ((-ro.z) / (rd.z + select(0.0, 1e-4, (abs(rd.z) < 1e-4))));
    if (((tPlane > 0.1) && (tPlane < maxT))) {
            var p: vec3f = ((ro + (rd * tPlane)) - SPHERE_C);
            var r: f32 = length(p.xy);
        if (((r > (st.sphereR * 0.95)) && (r < 2.3))) {
                var sw: vec2f = (p.xy * rot2(((2.4 * log((r + 0.2))) - (2.0 * st.tauP))));
                var nW: f32 = ridged3(vec3f((sw * 2.8), (st.charge * 1.5)));
                var streaks: f32 = pow(clamp(nW, 0.0, 1.0), 4.5);
                var env: f32 = (smoothstep(2.2, 1.1, r) * smoothstep((st.sphereR * 0.95), (st.sphereR * 1.20), r));
                var wispCol: vec3f = mix(vec3f(0.55, 0.16, 1.0), vec3f(0.14, 0.84, 1.0), nW);
            col += ((((wispCol * streaks) * env) * st.charge) * 1.15);
        }
    }
}
if ((u.light_mode == 2)) {
    col *= 0.68;
}
if ((u.light_mode == 3)) {
    col *= 0.80;
}
return col;
}

fn evalGodRaysAndSparks(_arg_ro: vec3f, _arg_rd: vec3f, _arg_maxT: f32, _arg_sphereTrans: f32, _arg_st: AnimState) -> vec3f {
    var ro: vec3f = _arg_ro;
    var rd: vec3f = _arg_rd;
    var maxT: f32 = _arg_maxT;
    var sphereTrans: f32 = _arg_sphereTrans;
    var st: AnimState = _arg_st;
    var col: vec3f = vec3f(0.0);
    var oc: vec3f = (SPHERE_C - ro);
    var tProj: f32 = clamp(dot(oc, rd), 0.0, maxT);
    var closest: vec3f = ((ro + (rd * tProj)) - SPHERE_C);
    var dMin: f32 = length(closest);
    var rayMask: f32 = smoothstep((st.sphereR * 0.82), (st.sphereR * 1.08), dMin);
    var haloR: f32 = max((dMin - (st.sphereR * 0.92)), 0.0);
    var auraCyan: f32 = (exp(((-haloR) * 4.2)) * rayMask);
    var auraViol: f32 = (exp(((-haloR) * 1.85)) * rayMask);
    var ang: f32 = atan2(closest.y, closest.x);
    var shafts: f32 = fbm2(vec2f(((ang * 2.5) + (st.tauP * 0.0)), (1.7 + (sin(st.tauP) * 0.15))));
    var shafts2: f32 = fbm2(vec2f(((ang * 5.0) - 2.3), (4.1 + (cos(st.tauP) * 0.15))));
    var rayBeam: f32 = ((pow(clamp(((shafts * 0.6) + (shafts2 * 0.5)), 0.0, 1.0), 2.8) * exp(((-haloR) * 1.35))) * rayMask);
col += ((vec3f(0.08, 0.76, 1.00) * auraCyan) * ((0.45 + (0.30 * st.burst)) + (0.16 * st.charge)));
col += ((vec3f(0.42, 0.12, 0.92) * auraViol) * (0.14 + (0.12 * st.burst)));
col += ((mix(vec3f(0.16, 0.78, 1.00), vec3f(0.68, 0.32, 1.00), shafts2) * rayBeam) * (0.42 + (0.45 * st.burst)));
for (var layer: i32 = 0; (layer < 2); layer++) {
        var fl: f32 = f32(layer);
        var zPlane: f32 = select((-0.65), 0.55, (layer == 0));
        var tP: f32 = ((zPlane - ro.z) / (rd.z + select(0.0, 1e-4, (abs(rd.z) < 1e-4))));
    if (((tP > 0.25) && (tP < maxT))) {
            var sp: vec2f = (ro + (rd * tP)).xy;
            var r: f32 = length(sp);
            var dir: vec2f = (sp / max(r, 0.02));
            var tang: vec2f = vec2f((-dir.y), dir.x);
            var cellUV: vec2f = (sp * (2.6 + (fl * 1.2)));
            var id: vec2f = floor(cellUV);
            var f: vec2f = (fract(cellUV) - 0.5);
            var rnd: vec2f = hash22((id + (fl * 17.3)));
            var pos: vec2f = (((rnd - 0.5) * 0.30) + (0.07 * vec2f(sin((st.tauP + (rnd.x * TAU))), cos((st.tauP + (rnd.y * TAU))))));
            var df: vec2f = (f - pos);
            var cellSafe: f32 = smoothstep(0.49, 0.34, max(abs(f.x), abs(f.y)));
            var streakDir: vec2f = normalize(((tang * 0.72) + (dir * 0.69)));
            var streakPerp: vec2f = vec2f((-streakDir.y), streakDir.x);
            var along: f32 = dot(df, streakDir);
            var perp: f32 = dot(df, streakPerp);
            var sparkD: f32 = length(vec2f((along * 0.62), (perp * 2.15)));
            var spark: f32 = ((exp((-pow((sparkD / 0.036), 2.0))) * step(0.64, rnd.x)) * cellSafe);
        spark *= (smoothstep(0.82, 1.35, r) * smoothstep(3.5, 1.8, r));
            var sCol: vec3f = select(vec3f(0.68, 0.22, 1.0), vec3f(1.0, 0.62, 0.12), (rnd.y > 0.32));
        col += (((sCol * spark) * (0.75 + (0.55 * st.burst))) * (0.25 + (0.75 * sphereTrans)));
    }
}
return col;
}

fn evalArenaBackdrop(_arg_ro: vec3f, _arg_rd: vec3f, _arg_st: AnimState) -> vec3f {
    var ro: vec3f = _arg_ro;
    var rd: vec3f = _arg_rd;
    var st: AnimState = _arg_st;
    var elev: f32 = clamp(((rd.y * 0.5) + 0.5), 0.0, 1.0);
    var col: vec3f = mix(vec3f(0.0024, 0.0034, 0.0080), vec3f(0.0014, 0.0020, 0.0050), elev);
    var a: f32 = dot(rd.xz, rd.xz);
if ((a > 1e-4)) {
        var b: f32 = dot(ro.xz, rd.xz);
        var c: f32 = (dot(ro.xz, ro.xz) - (7.2 * 7.2));
        var disc: f32 = ((b * b) - (a * c));
    if ((disc > 0.0)) {
            var tWall: f32 = (((-b) + sqrt(disc)) / a);
        if ((tWall > 0.0)) {
                var wp: vec3f = (ro + (rd * tWall));
                var ang: f32 = atan2(wp.z, wp.x);
                var ribs: f32 = smoothstep(0.84, 0.97, abs(sin((ang * 14.0))));
                var tiers: f32 = smoothstep(0.88, 0.98, abs(sin((wp.y * 3.8))));
                var wallBase: vec3f = (vec3f(0.0020, 0.0028, 0.0064) * ((1.0 + (0.55 * ribs)) + (0.35 * tiers)));
                var rail: f32 = exp((-pow(((wp.y - (FLOOR_Y + 0.06)) / 0.036), 2.0)));
            wallBase += ((vec3f(1.00, 0.58, 0.14) * rail) * 0.55);
                var sconceAng: f32 = (fract((((ang * 4.0) / PI) + 0.5)) - 0.5);
                var sconce: f32 = (exp((-pow((sconceAng * 18.0), 2.0))) * exp((-pow(((wp.y - (FLOOR_Y + 0.45)) / 0.09), 2.0))));
            wallBase += ((vec3f(1.00, 0.62, 0.18) * sconce) * 0.25);
                var trussY: f32 = smoothstep(2.6, 3.8, wp.y);
                var spotY: f32 = exp((-pow(((wp.y - 3.65) / 0.12), 2.0)));
                var spotX: f32 = pow(clamp(((sin((ang * 20.0)) * 0.5) + 0.5), 0.0, 1.0), 32.0);
                var cornerMask: f32 = smoothstep(0.42, 0.68, abs(rd.x));
            wallBase += ((((vec3f(0.55, 0.68, 1.00) * spotY) * spotX) * cornerMask) * 0.36);
            wallBase += ((vec3f(0.003, 0.004, 0.009) * trussY) * ribs);
                var bounce: f32 = exp(((-abs((wp.y - 0.15))) * 0.55));
            wallBase += ((vec3f(0.007, 0.015, 0.036) * bounce) * (0.65 + (0.45 * st.burst)));
            col = wallBase;
        }
    }
}
if ((u.light_mode == 3)) {
        var backGlow: f32 = pow(max(dot(rd, normalize(vec3f(0.0, 0.05, (-1.0)))), 0.0), 8.0);
    col += ((vec3f(0.14, 0.34, 0.56) * backGlow) * 0.75);
}
return col;
}

fn shadeObsidianFloor(_arg_p: vec3f, _arg_rd: vec3f, _arg_st: AnimState, _arg_jitter: f32) -> vec3f {
    var p: vec3f = _arg_p;
    var rd: vec3f = _arg_rd;
    var st: AnimState = _arg_st;
    var jitter: f32 = _arg_jitter;
    var r: f32 = length(p.xz);
    var tileUV: vec2f = (p.xz * 0.68);
    var tileID: vec2f = floor(tileUV);
    var tileF: vec2f = abs((fract((tileUV + 0.5)) - 0.5));
    var seamD: f32 = min(tileF.x, tileF.y);
    var grout: f32 = (1.0 - smoothstep(0.008, 0.024, seamD));
    var tileSeed: f32 = hash12(tileID);
    var nRip1: f32 = fbm2(((p.xz * 2.4) + vec2f((tileSeed * 7.0))));
    var nRip2: f32 = fbm2(((p.xz * 2.4) + vec2f(4.2, (-2.7))));
    var nor: vec3f = normalize(vec3f(((nRip1 - 0.5) * 0.042), 1.0, ((nRip2 - 0.5) * 0.042)));
    var baseAlb: vec3f = (vec3f(0.0036, 0.0050, 0.0108) * (0.82 + (0.36 * tileSeed)));
baseAlb = mix(baseAlb, vec3f(0.0018, 0.0024, 0.0052), (grout * 0.75));
    var rings: f32 = 0.0;
    var rRadii: array<f32, 5> = array<f32, 5>(0.36, 0.58, 0.82, 1.10, 1.46);
    var rWidths: array<f32, 5> = array<f32, 5>(0.018, 0.022, 0.026, 0.020, 0.015);
for (var i: i32 = 0; (i < 5); i++) {
        var fi: f32 = f32(i);
        var dRing: f32 = abs((r - rRadii[i]));
        var chargeWave: f32 = ((sin(((fi * 1.15) + (st.tauP * 2.0))) * 0.5) + 0.5);
        var ringBoost: f32 = mix((0.50 + (0.50 * chargeWave)), 1.10, st.burst);
        var core: f32 = exp((-pow((dRing / rWidths[i]), 2.0)));
        var soft: f32 = exp(((-dRing) / (rWidths[i] * 3.4)));
    rings += (((core * 1.05) + (soft * 0.20)) * ringBoost);
}
    var impactCore: f32 = exp((((-r) * r) * 16.0));
    var impactHalo: f32 = exp(((-r) * 2.5));
    var impactBoost: f32 = ((0.42 + (0.92 * st.boltPower)) + (0.30 * st.charge));
    var ringCol: vec3f = ((((vec3f(0.52, 0.82, 1.00) * rings) * 0.72) + (((vec3f(0.16, 0.65, 1.00) * impactHalo) * impactBoost) * 0.58)) + (((vec3f(0.92, 0.97, 1.00) * impactCore) * impactBoost) * 1.25));
    var perim: f32 = exp((-pow(((r - 6.15) / 0.08), 2.0)));
ringCol += ((vec3f(1.00, 0.60, 0.16) * perim) * 0.72);
    var rRd: vec3f = reflect(rd, nor);
    var rRo: vec3f = (p + (nor * 0.005));
    var reflBg: vec3f = evalArenaBackdrop(rRo, rRd, st);
    var reflSph: vec4f = evalVolumetricPlasmaSphere(rRo, rRd, 16.0, st, 10, jitter);
    var reflRing: vec3f = evalVolumetricShockwave(rRo, rRd, 16.0, st, 8, jitter);
    var reflCol: vec3f = (((reflBg * reflSph.a) + reflSph.rgb) + (reflRing * (0.35 + (0.65 * reflSph.a))));
reflCol += (evalLightning(rRo, rRd, 16.0, st) * 0.80);
reflCol += (evalGodRaysAndSparks(rRo, rRd, 16.0, reflSph.a, st) * 0.65);
    var fres: f32 = (0.08 + (0.78 * pow((1.0 - clamp(dot(nor, (-rd)), 0.0, 1.0)), 3.0)));
    var reflStrength: f32 = ((fres * (0.82 - (0.38 * grout))) * (0.85 + (0.15 * tileSeed)));
    var toNova: vec3f = (SPHERE_C - p);
    var dNova: f32 = length(toNova);
    var lNova: vec3f = (toNova / max(dNova, 0.01));
    var novaDiff: f32 = (max(dot(nor, lNova), 0.0) / (1.0 + ((0.30 * dNova) * dNova)));
    var novaTint: vec3f = mix(vec3f(0.16, 0.68, 1.0), vec3f(0.55, 0.22, 1.0), smoothstep(0.6, 2.8, r));
    var directCol: vec3f = (baseAlb * (0.55 + ((novaTint * novaDiff) * (2.2 + (1.2 * st.burst)))));
    var hNova: vec3f = normalize((lNova - rd));
    var spec: f32 = (pow(max(dot(nor, hNova), 0.0), 42.0) * (1.0 - (0.65 * grout)));
directCol += ((novaTint * spec) * 0.26);
if ((u.light_mode == 2)) {
        var lKey: vec3f = normalize(vec3f(0.90, 0.22, 0.36));
        var kDiff: f32 = max(dot(nor, lKey), 0.0);
        var kSpec: f32 = pow(max(dot(nor, normalize((lKey - rd))), 0.0), 48.0);
    directCol += (vec3f(0.95, 0.90, 0.84) * ((0.12 * kDiff) + (0.42 * kSpec)));
}
else {
    if ((u.light_mode == 3)) {
            var lBack: vec3f = normalize(vec3f(0.0, 0.24, (-1.0)));
            var bSpec: f32 = pow(max(dot(nor, normalize((lBack - rd))), 0.0), 28.0);
        directCol += ((vec3f(0.35, 0.78, 1.0) * bSpec) * 0.55);
    }
}
    var col: vec3f = ((directCol + (reflCol * reflStrength)) + (ringCol * (1.0 - (0.35 * grout))));
    var fog: f32 = (1.0 - exp((((-0.015) * r) * r)));
col = mix(col, vec3f(0.0022, 0.0032, 0.0076), clamp((fog * 0.70), 0.0, 0.70));
return col;
}

fn renderClayMode(_arg_ro: vec3f, _arg_rd: vec3f, _arg_st: AnimState) -> vec3f {
    var ro: vec3f = _arg_ro;
    var rd: vec3f = _arg_rd;
    var st: AnimState = _arg_st;
    var t: f32 = 0.0;
    var matId: f32 = (-1.0);
    let MAX_T: f32 = 16.0;
for (var i: i32 = 0; (i < 84); i++) {
        var p: vec3f = (ro + (rd * t));
        var h: vec2f = mapClay(p, st);
    if ((h.x < 0.002)) {
        matId = h.y;
        break;
    }
    t += (h.x * 0.85);
    if ((t > MAX_T)) {
        break;
    }
}
    var bg: f32 = mix(0.16, 0.24, clamp(((rd.y * 0.5) + 0.5), 0.0, 1.0));
if ((matId < 0.0)) {
    return vec3f(bg);
}
    var p: vec3f = (ro + (rd * t));
    var nor: vec3f = calcClayNormal(p, st);
    var lKey: vec3f = normalize(vec3f(0.62, 0.72, 0.52));
    var lFill: vec3f = normalize(vec3f((-0.75), 0.30, 0.45));
    var lRim: vec3f = normalize(vec3f(0.05, 0.55, (-0.82)));
    var diffKey: f32 = max(dot(nor, lKey), 0.0);
    var diffFill: f32 = max(dot(nor, lFill), 0.0);
    var rim: f32 = (pow((1.0 - clamp(dot(nor, (-rd)), 0.0, 1.0)), 3.0) * (0.35 + (0.65 * max(dot(nor, lRim), 0.0))));
    var spec: f32 = pow(max(dot(nor, normalize((lKey - rd))), 0.0), 28.0);
    var occ: f32 = 0.0;
for (var i: i32 = 1; (i <= 3); i++) {
        var dist: f32 = (0.05 * f32(i));
    occ += ((dist - mapClay((p + (nor * dist)), st).x) / dist);
}
    var ao: f32 = clamp((1.0 - (0.32 * occ)), 0.25, 1.0);
    var alb: f32 = 0.54;
if (((matId > 1.5) && (matId < 2.5))) {
    alb = 0.42;
}
if (((matId > 2.5) && (matId < 3.5))) {
    alb = 0.62;
}
if ((matId > 3.5)) {
    alb = 0.76;
}
    var lum: f32 = ((((alb * ((0.20 + (0.74 * diffKey)) + (0.24 * diffFill))) * ao) + (0.14 * spec)) + (0.22 * rim));
    var fog: f32 = (1.0 - exp((((-0.012) * t) * t)));
lum = mix(lum, bg, clamp(fog, 0.0, 0.75));
return vec3f(lum);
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

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let _fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    var uv: vec2f = (((2.0 * _fc.xy) - u.res) / max(u.res.y, 1.0));
    var st: AnimState = evalAnim(u.time);
    var ro: vec3f;
    var ta: vec3f;
    var fl: f32;
if ((u.cam_mode == 1)) {
    ro = vec3f(0.08, (-0.02), 1.66);
    ta = vec3f(0.00, 0.02, 0.00);
    fl = 1.72;
}
else {
    ro = vec3f(0.00, (-0.32), 3.38);
    ta = vec3f(0.00, 0.08, 0.00);
    fl = 1.32;
}
    var fwd: vec3f = normalize((ta - ro));
    var right: vec3f = normalize(cross(fwd, vec3f(0.0, 1.0, 0.0)));
    var up: vec3f = cross(right, fwd);
    var rd: vec3f = normalize((((uv.x * right) + (uv.y * up)) + (fl * fwd)));
if ((u.light_mode == 1)) {
        var clay: vec3f = renderClayMode(ro, rd, st);
    clay = pow(clamp(clay, vec3f(0.0), vec3f(1.0)), vec3f((1.0 / 2.2)));
    return vec4f(clay, 1.0);
}
    var jitter: f32 = fract((52.9829189 * fract(dot(_fc.xy, vec2f(0.06711056, 0.00583715)))));
    var tFloor: f32 = select(1e5, ((FLOOR_Y - ro.y) / rd.y), (rd.y < (-0.001)));
if ((tFloor < 0.0)) {
    tFloor = 1e5;
}
    var maxT: f32 = 18.0;
    var bgCol: vec3f;
if ((tFloor < maxT)) {
    maxT = tFloor;
    bgCol = shadeObsidianFloor((ro + (rd * tFloor)), rd, st, jitter);
}
else {
    bgCol = evalArenaBackdrop(ro, rd, st);
}
    var sphVol: vec4f = evalVolumetricPlasmaSphere(ro, rd, maxT, st, 22, jitter);
    var tSphereCenter: f32 = max(dot((SPHERE_C - ro), rd), 0.0);
    var ringBack: vec3f = evalVolumetricShockwave((ro + (rd * min(tSphereCenter, maxT))), rd, max((maxT - tSphereCenter), 0.0), st, 10, jitter);
    var ringFront: vec3f = evalVolumetricShockwave(ro, rd, min(tSphereCenter, maxT), st, 12, jitter);
    var col: vec3f = ((((bgCol + ringBack) * sphVol.a) + sphVol.rgb) + ringFront);
col += evalLightning(ro, rd, maxT, st);
col += evalGodRaysAndSparks(ro, rd, maxT, sphVol.a, st);
col *= 0.88;
col = acesFilm(col);
col = max(col, vec3f(0.0014));
col = pow(col, vec3f((1.0 / 2.2)));
    var dither: f32 = (((hash12((_fc.xy + fract(u.time))) + hash12((_fc.xy + 19.3))) - 1.0) / 255.0);
col = clamp((col + dither), vec3f(0.0), vec3f(1.0));
return vec4f(col, 1.0);
}

