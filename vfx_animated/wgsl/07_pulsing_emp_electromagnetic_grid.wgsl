// Ported from vfx_animated/lib/07_pulsing_emp_electromagnetic_grid.glsl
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

struct Res_hexGrid {
    ret: vec4f,
    edgeDist: f32,
    vertexDist: f32,
};

struct Res_floorHeight {
    ret: f32,
    macroEdge: f32,
    macroVert: f32,
    microEdge: f32,
    microId: vec2f,
};

struct Res_mapScene {
    ret: f32,
    matId: i32,
};

struct Res_raySegmentClosest {
    ret: vec3f,
    tOut: f32,
    uOut: f32,
};

const PI: f32 = 3.14159265359;

const TAU: f32 = 6.28318530718;

fn hash11(_arg_p: f32) -> f32 {
    var p: f32 = _arg_p;
    var n: u32 = (u32(i32(floor(p))) * 1597334673u);
n = ((n ^ (n >> 13u)) * 3812015801u);
return (f32(n) * (1.0 / 4294967295.0));
}

fn hash12(_arg_p2: vec2f) -> f32 {
    var p2: vec2f = _arg_p2;
    var q: vec2u = (vec2u(vec2i(floor(p2))) * vec2u(1597334673u, 3812015801u));
    var n: u32 = ((q.x ^ q.y) * 1597334673u);
return (f32(n) * (1.0 / 4294967295.0));
}

fn hash13(_arg_p3: vec3f) -> f32 {
    var p3: vec3f = _arg_p3;
    var q: vec3u = (vec3u(vec3i(floor(p3))) * vec3u(1597334673u, 3812015801u, 2798796415u));
    var n: u32 = (((q.x ^ q.y) ^ q.z) * 1597334673u);
return (f32(n) * (1.0 / 4294967295.0));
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
    var n000: f32 = hash13((i + vec3f(0.0, 0.0, 0.0)));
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

fn fbm3(_arg_p: vec3f) -> f32 {
    var p: vec3f = _arg_p;
    var v: f32 = 0.0;
    var a: f32 = 0.5;
for (var i: i32 = 0; (i < 4); i++) {
    v += (a * vnoise3(p));
    p = ((p * 2.04) + vec3f(17.3, (-9.1), 11.7));
    a *= 0.5;
}
return v;
}

fn rot2(_arg_a: f32) -> mat2x2f {
    var a: f32 = _arg_a;
    var c: f32 = cos(a);
    var s: f32 = sin(a);
return mat2x2f(c, (-s), s, c);
}

fn triWave(_arg_x: f32) -> f32 {
    var x: f32 = _arg_x;
return ((abs((fract(x) - 0.5)) * 4.0) - 1.0);
}

fn hexGrid(_arg_p: vec2f, _arg_edgeDist: f32, _arg_vertexDist: f32) -> Res_hexGrid {
    var p: vec2f = _arg_p;
    var edgeDist: f32 = _arg_edgeDist;
    var vertexDist: f32 = _arg_vertexDist;
    let s: vec2f = vec2f(1.0, 1.7320508);
    let h: vec2f = (s * 0.5);
    var a: vec2f = (glslMod2(p, s) - h);
    var b: vec2f = (glslMod2((p - h), s) - h);
    var gv: vec2f = select(b, a, (dot(a, a) < dot(b, b)));
    var id: vec2f = floor((((p - gv) / h) + 0.5));
    var ap: vec2f = abs(gv);
    var hd: f32 = max(ap.x, ((ap.x * 0.5) + (ap.y * 0.8660254)));
edgeDist = (0.5 - hd);
    var dv1: f32 = length((ap - vec2f(0.0, 0.57735027)));
    var dv2: f32 = length((ap - vec2f(0.5, 0.28867513)));
vertexDist = min(dv1, dv2);
return Res_hexGrid(vec4f(gv, id), edgeDist, vertexDist);
}

struct EmpState {
    phase: f32,
    tauPhase: f32,
    r1: f32,
    env1: f32,
    p1: f32,
    r2: f32,
    env2: f32,
    p2: f32,
    corePulse: f32,
};

fn getEmpState(_arg_t: f32) -> EmpState {
    var t: f32 = _arg_t;
    var st: EmpState;
st.phase = fract((t / 3.0));
st.tauPhase = (st.phase * TAU);
st.p1 = fract((st.phase + 0.14));
st.r1 = mix(0.45, 4.70, pow(st.p1, 0.72));
st.env1 = (smoothstep(0.0, 0.12, st.p1) * (1.0 - smoothstep(0.76, 1.0, st.p1)));
st.p2 = fract((st.phase + 0.64));
st.r2 = mix(0.45, 4.70, pow(st.p2, 0.72));
st.env2 = ((smoothstep(0.08, 0.22, st.p2) * (1.0 - smoothstep(0.76, 1.0, st.p2))) * 0.68);
st.corePulse = (0.88 + (0.22 * cos((((st.phase + 0.14) * TAU) * 2.0))));
return st;
}

fn floorHeight(_arg_xz: vec2f, _arg_macroEdge: f32, _arg_macroVert: f32, _arg_microEdge: f32, _arg_microId: vec2f) -> Res_floorHeight {
    var xz: vec2f = _arg_xz;
    var macroEdge: f32 = _arg_macroEdge;
    var macroVert: f32 = _arg_macroVert;
    var microEdge: f32 = _arg_microEdge;
    var microId: vec2f = _arg_microId;
    var pMacro: vec2f = (xz * 0.52);
    var _t1 = hexGrid(pMacro, macroEdge, macroVert);
macroEdge = _t1.edgeDist;
macroVert = _t1.vertexDist;
    var pMicro: vec2f = (xz * 2.60);
    var _t2 = hexGrid(pMicro, microEdge, microId.x);
    var hMicro: vec4f = _t2.ret;
microEdge = _t2.edgeDist;
microId = vec2f(_t2.vertexDist, (microId).y);
microId = hMicro.zw;
    var r: f32 = length(xz);
    var microBevel: f32 = smoothstep(0.014, 0.085, microEdge);
    var tileH: f32 = ((-0.024) + (0.026 * microBevel));
    var tileRand: f32 = hash12(microId);
tileH += (((tileRand - 0.5) * 0.004) * microBevel);
    var railMask: f32 = (smoothstep(0.092, 0.068, macroEdge) * smoothstep(0.032, 0.048, macroEdge));
    var channelMask: f32 = smoothstep(0.040, 0.024, macroEdge);
    var h: f32 = ((tileH + (railMask * 0.020)) - (channelMask * 0.024));
    var hubOuter: f32 = smoothstep(0.148, 0.120, macroVert);
    var hubRing: f32 = (hubOuter * smoothstep(0.056, 0.076, macroVert));
    var hubCore: f32 = smoothstep(0.064, 0.046, macroVert);
h = mix(h, 0.004, hubOuter);
h += ((hubRing * 0.038) - (hubCore * 0.016));
    var centerPad: f32 = smoothstep(1.30, 1.12, r);
    var ringGroove: f32 = ((sin((r * 16.0)) * 0.5) + 0.5);
    var padH: f32 = ((0.012 + (0.028 * smoothstep(0.65, 0.42, r))) - ((0.010 * smoothstep(0.75, 0.92, ringGroove)) * centerPad));
h = mix(h, padH, (centerPad * 0.85));
    var outerRing: f32 = abs((r - 5.65));
    var outerRail: f32 = (smoothstep(0.24, 0.16, outerRing) * smoothstep(0.06, 0.11, outerRing));
    var outerChan: f32 = smoothstep(0.09, 0.05, outerRing);
h += ((outerRail * 0.040) - (outerChan * 0.018));
if ((r > 6.2)) {
        var ang: f32 = atan2(xz.y, xz.x);
        var rib: f32 = (0.5 + (0.5 * cos((ang * 24.0))));
        var wallRise: f32 = (smoothstep(6.2, 7.8, r) * (0.45 + (0.35 * smoothstep(0.5, 0.85, rib))));
    h += wallRise;
}
return Res_floorHeight(h, macroEdge, macroVert, microEdge, microId);
}

fn sdTorus(_arg_p: vec3f, _arg_t: vec2f) -> f32 {
    var p: vec3f = _arg_p;
    var t: vec2f = _arg_t;
    var q: vec2f = vec2f((length(p.xz) - t.x), p.y);
return (length(q) - t.y);
}

fn mapScene(_arg_p: vec3f, _arg_tauPhase: f32, _arg_matId: i32) -> Res_mapScene {
    var p: vec3f = _arg_p;
    var tauPhase: f32 = _arg_tauPhase;
    var matId: i32 = _arg_matId;
    var me: f32;
    var mv: f32;
    var mie: f32;
    var mid: vec2f;
    var _t3 = floorHeight(p.xz, me, mv, mie, mid);
    var fh: f32 = _t3.ret;
me = _t3.macroEdge;
mv = _t3.macroVert;
mie = _t3.microEdge;
mid = _t3.microId;
    var d: f32 = ((p.y - fh) * 0.72);
matId = 1;
    var q: vec3f = (p - vec3f(0.0, 0.66, 0.0));
if ((length(q) < 0.92)) {
        var q1: vec3f = q;
    q1 = vec3f(((rot2((tauPhase * 1.0)) * q1.xz)).x, (q1).y, ((rot2((tauPhase * 1.0)) * q1.xz)).y);
    q1 = vec3f(((rot2(0.55) * q1.xy)).x, ((rot2(0.55) * q1.xy)).y, (q1).z);
        var dRing1: f32 = sdTorus(q1, vec2f(0.44, 0.016));
        var q2: vec3f = q;
    q2 = vec3f(((rot2(((-tauPhase) * 2.0)) * q2.xz)).x, (q2).y, ((rot2(((-tauPhase) * 2.0)) * q2.xz)).y);
    q2 = vec3f((q2).x, ((rot2((-0.72)) * q2.yz)).x, ((rot2((-0.72)) * q2.yz)).y);
        var dRing2: f32 = sdTorus(q2, vec2f(0.30, 0.013));
        var dRings: f32 = min(dRing1, dRing2);
    if ((dRings < d)) {
        d = dRings;
        matId = 2;
    }
}
return Res_mapScene(d, matId);
}

fn mapSceneDist(_arg_p: vec3f, _arg_tauPhase: f32) -> f32 {
    var p: vec3f = _arg_p;
    var tauPhase: f32 = _arg_tauPhase;
    var dummy: i32;
    var _t4 = mapScene(p, tauPhase, dummy);
dummy = _t4.matId;
return _t4.ret;
}

fn calcNormal(_arg_p: vec3f, _arg_tauPhase: f32, _arg_eps: f32) -> vec3f {
    var p: vec3f = _arg_p;
    var tauPhase: f32 = _arg_tauPhase;
    var eps: f32 = _arg_eps;
    let k: vec2f = vec2f(1.0, (-1.0));
return normalize(((((k.xyy * mapSceneDist((p + (k.xyy * eps)), tauPhase)) + (k.yyx * mapSceneDist((p + (k.yyx * eps)), tauPhase))) + (k.yxy * mapSceneDist((p + (k.yxy * eps)), tauPhase))) + (k.xxx * mapSceneDist((p + (k.xxx * eps)), tauPhase))));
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

fn raySegmentClosest(_arg_ro: vec3f, _arg_rd: vec3f, _arg_a: vec3f, _arg_b: vec3f, _arg_tOut: f32, _arg_uOut: f32) -> Res_raySegmentClosest {
    var ro: vec3f = _arg_ro;
    var rd: vec3f = _arg_rd;
    var a: vec3f = _arg_a;
    var b: vec3f = _arg_b;
    var tOut: f32 = _arg_tOut;
    var uOut: f32 = _arg_uOut;
    var ba: vec3f = (b - a);
    var oa: vec3f = (ro - a);
    var dotBA: f32 = dot(ba, ba);
    var dotRD: f32 = dot(rd, ba);
    var dotOA_RD: f32 = dot(oa, rd);
    var dotOA_BA: f32 = dot(oa, ba);
    var denom: f32 = max((dotBA - (dotRD * dotRD)), 1e-5);
    var u: f32 = clamp(((dotOA_BA - (dotOA_RD * dotRD)) / denom), 0.0, 1.0);
    var t: f32 = max(0.0, dot(((a + (ba * u)) - ro), rd));
u = clamp((dot(((ro + (rd * t)) - a), ba) / max(dotBA, 1e-5)), 0.0, 1.0);
t = max(0.0, dot(((a + (ba * u)) - ro), rd));
tOut = t;
uOut = u;
return Res_raySegmentClosest(((ro + (rd * t)) - (a + (ba * u))), tOut, uOut);
}

fn boltJaggedOffset(_arg_u: f32, _arg_fb: f32, _arg_tauP: f32, _arg_side1: vec3f, _arg_side2: vec3f, _arg_amp: f32) -> vec3f {
    var u: f32 = _arg_u;
    var fb: f32 = _arg_fb;
    var tauP: f32 = _arg_tauP;
    var side1: vec3f = _arg_side1;
    var side2: vec3f = _arg_side2;
    var amp: f32 = _arg_amp;
    var env: f32 = sin((u * PI));
    var k1: f32 = triWave((((u * 3.5) + (fb * 1.37)) + (sin(((tauP * 1.0) + fb)) * 0.25)));
    var k2: f32 = (triWave((((u * 8.5) - (fb * 2.13)) + (cos(((tauP * 2.0) + (fb * 1.7))) * 0.35))) * 0.48);
    var k3: f32 = (triWave((((u * 19.0) + (fb * 3.71)) + (sin(((tauP * 3.0) - fb)) * 0.45))) * 0.22);
    var m1: f32 = triWave((((u * 4.0) + (fb * 2.91)) + (cos(((tauP * 1.0) - (fb * 0.8))) * 0.25)));
    var m2: f32 = (triWave((((u * 9.5) + (fb * 0.83)) + (sin(((tauP * 2.0) + (fb * 2.3))) * 0.35))) * 0.46);
    var m3: f32 = (triWave((((u * 21.0) - (fb * 1.61)) + (cos(((tauP * 3.0) + fb)) * 0.45))) * 0.20);
return ((((side1 * ((k1 + k2) + k3)) + (side2 * ((m1 + m2) + m3))) * amp) * (0.20 + (0.90 * env)));
}

fn evalLightning(_arg_ro: vec3f, _arg_rd: vec3f, _arg_tMax: f32, _arg_st: EmpState, _arg_isGray: bool) -> vec3f {
    var ro: vec3f = _arg_ro;
    var rd: vec3f = _arg_rd;
    var tMax: f32 = _arg_tMax;
    var st: EmpState = _arg_st;
    var isGray: bool = _arg_isGray;
    var coreOrigin: vec3f = vec3f(0.0, 0.66, 0.0);
    var R: f32 = max(st.r1, 1.8);
    var tauP: f32 = st.tauPhase;
    var acc: vec3f = vec3f(0.0);
for (var b: i32 = 0; (b < 6); b++) {
        var fb: f32 = f32(b);
        var flick: f32 = (0.68 + (0.32 * sin((((tauP * (2.0 + glslModS(fb, 3.0))) + (fb * 1.35)) + 0.6))));
    flick *= smoothstep(0.02, 0.18, (st.env1 + (st.env2 * 0.7)));
        var pEnd: vec3f;
        var archH: f32;
        var spreadAmp: f32;
    if ((b == 0)) {
        pEnd = vec3f(((-R) * 1.22), (R * 1.15), 0.30);
        archH = 0.48;
        spreadAmp = 0.20;
    }
    else {
        if ((b == 1)) {
            pEnd = vec3f((R * 0.68), (R * 1.22), (-0.25));
            archH = 0.42;
            spreadAmp = 0.18;
        }
        else {
            if ((b == 2)) {
                pEnd = vec3f(((-R) * 1.55), (R * 0.48), 0.90);
                archH = 0.32;
                spreadAmp = 0.17;
            }
            else {
                if ((b == 3)) {
                    pEnd = vec3f((R * 1.52), (R * 0.40), 0.85);
                    archH = 0.28;
                    spreadAmp = 0.17;
                }
                else {
                    if ((b == 4)) {
                        pEnd = vec3f((-1.45), 0.08, 5.25);
                        archH = 0.18;
                        spreadAmp = 0.22;
                    }
                    else {
                        pEnd = vec3f((R * 1.40), (R * 0.78), (-0.75));
                        archH = 0.38;
                        spreadAmp = 0.15;
                    }
                }
            }
        }
    }
        var sway: f32 = (sin(((tauP * 1.0) + (fb * 2.1))) * 0.12);
    pEnd = vec3f(((rot2(sway) * pEnd.xz)).x, (pEnd).y, ((rot2(sway) * pEnd.xz)).y);
        var dir: vec3f = normalize((pEnd - coreOrigin));
        var upRef: vec3f = select(vec3f(0.0, 1.0, 0.0), vec3f(1.0, 0.0, 0.0), (abs(dir.y) > 0.85));
        var side1: vec3f = normalize(cross(dir, upRef));
        var side2: vec3f = normalize(cross(dir, side1));
        var tCoarse: f32;
        var uCoarse: f32;
        var _t5 = raySegmentClosest(ro, rd, coreOrigin, pEnd, tCoarse, uCoarse);
        var dCoarse: vec3f = _t5.ret;
    tCoarse = _t5.tOut;
    uCoarse = _t5.uOut;
    if ((length(dCoarse) > 1.35)) {
        continue;
    }
        let SEGS: i32 = 12;
        var prevP: vec3f = coreOrigin;
        var minBoltD: f32 = 1e5;
        var minBoltS: f32 = 0.0;
        var forkOrigin1: vec3f = coreOrigin;
        var forkOrigin2: vec3f = coreOrigin;
    for (var s: i32 = 1; (s <= SEGS); s++) {
            var u: f32 = (f32(s) / f32(SEGS));
            var baseP: vec3f = mix(coreOrigin, pEnd, u);
        baseP = vec3f((baseP).x, ((baseP).y) + ((sin((u * PI)) * archH)), (baseP).z);
        if (((b < 4) || (b == 5))) {
                var dToCenter: f32 = length(baseP);
            if (((u > 0.22) && (u < 0.88))) {
                    var targetR: f32 = mix(dToCenter, (R * 1.01), (0.48 * sin((u * PI))));
                baseP = (normalize(baseP) * targetR);
            }
        }
        else {
            baseP = vec3f((baseP).x, max(baseP.y, 0.06), (baseP).z);
        }
            var curP: vec3f = (baseP + boltJaggedOffset(u, fb, tauP, side1, side2, spreadAmp));
        curP = vec3f((curP).x, max(curP.y, 0.04), (curP).z);
        if ((s == 4)) {
            forkOrigin1 = curP;
        }
        if ((s == 7)) {
            forkOrigin2 = curP;
        }
            var tSeg: f32;
            var uSeg: f32;
            var _t6 = raySegmentClosest(ro, rd, prevP, curP, tSeg, uSeg);
            var diff: vec3f = _t6.ret;
        tSeg = _t6.tOut;
        uSeg = _t6.uOut;
        if ((tSeg < (tMax + 0.12))) {
                var sGlob: f32 = ((f32((s - 1)) + uSeg) / f32(SEGS));
                var hf1: f32 = (triWave((((sGlob * 42.0) + (fb * 5.1)) + (sin(((tauP * 3.0) + fb)) * 0.4))) * 0.022);
                var hf2: f32 = (triWave((((sGlob * 86.0) - (fb * 3.7)) + (cos(((tauP * 4.0) - fb)) * 0.4))) * 0.010);
                var diffJ: vec3f = (diff - (((side1 * hf1) + (side2 * hf2)) * sin((sGlob * PI))));
                var dEff: f32 = length(diffJ);
            if ((dEff < minBoltD)) {
                minBoltD = dEff;
                minBoltS = sGlob;
            }
        }
        prevP = curP;
    }
        var widthScale: f32 = select(1.08, 1.45, (b == 5));
        var coreW: f32 = exp((((-minBoltD) * 125.0) * widthScale));
        var innerW: f32 = exp((((-minBoltD) * 28.0) * widthScale));
        var outerW: f32 = exp((((-minBoltD) * 7.8) * widthScale));
        var tipFade: f32 = (1.0 - (smoothstep(0.84, 1.0, minBoltS) * 0.42));
        var bInt: f32 = (flick * tipFade);
    if (isGray) {
        acc += (vec3f(((coreW * 0.85) + (innerW * 0.16))) * bInt);
    }
    else {
            var boltCol: vec3f = ((((vec3f(0.92, 0.97, 1.00) * coreW) * 1.75) + ((vec3f(0.08, 0.48, 1.00) * innerW) * 0.72)) + ((vec3f(0.02, 0.16, 0.72) * outerW) * 0.18));
        acc += (boltCol * bInt);
    }
    if ((b < 5)) {
        for (var fk: i32 = 0; (fk < 2); fk++) {
                var fSign: f32 = select((-1.0), 1.0, (fk == 0));
            if ((glslModS(fb, 2.0) > 0.5)) {
                fSign = (-fSign);
            }
                var fStart: vec3f = select(forkOrigin2, forkOrigin1, (fk == 0));
                var fDir: vec3f = normalize(((dir + (side1 * (0.58 * fSign))) + (side2 * select((-0.22), 0.25, (fk == 0)))));
                var fEnd: vec3f = (fStart + (fDir * (R * select(0.30, 0.42, (fk == 0)))));
            fEnd = vec3f((fEnd).x, max(fEnd.y, 0.05), (fEnd).z);
                var fP1: vec3f = (mix(fStart, fEnd, 0.35) + (((side2 * 0.11) + ((side1 * 0.06) * fSign)) * triWave((((fb * 1.7) + (f32(fk) * 2.3)) + (tauP * 0.318)))));
                var fP2: vec3f = (mix(fStart, fEnd, 0.70) - (((side2 * 0.09) - ((side1 * 0.05) * fSign)) * triWave((((fb * 2.4) + (f32(fk) * 1.1)) - (tauP * 0.318)))));
            fP1 = vec3f((fP1).x, max(fP1.y, 0.05), (fP1).z);
            fP2 = vec3f((fP2).x, max(fP2.y, 0.05), (fP2).z);
                var t1: f32;
                var u1: f32;
                var t2: f32;
                var u2: f32;
                var t3: f32;
                var u3: f32;
                var fd: f32 = 1e5;
                var _t7 = raySegmentClosest(ro, rd, fStart, fP1, t1, u1);
                var v1: vec3f = _t7.ret;
            t1 = _t7.tOut;
            u1 = _t7.uOut;
            if ((t1 < (tMax + 0.12))) {
                fd = min(fd, length(v1));
            }
                var _t8 = raySegmentClosest(ro, rd, fP1, fP2, t2, u2);
                var v2: vec3f = _t8.ret;
            t2 = _t8.tOut;
            u2 = _t8.uOut;
            if ((t2 < (tMax + 0.12))) {
                fd = min(fd, length(v2));
            }
                var _t9 = raySegmentClosest(ro, rd, fP2, fEnd, t3, u3);
                var v3: vec3f = _t9.ret;
            t3 = _t9.tOut;
            u3 = _t9.uOut;
            if ((t3 < (tMax + 0.12))) {
                fd = min(fd, length(v3));
            }
                var fCore: f32 = exp(((-fd) * 165.0));
                var fHalo: f32 = exp(((-fd) * 36.0));
            if (isGray) {
                acc += (vec3f(((fCore * 0.55) + (fHalo * 0.08))) * bInt);
            }
            else {
                acc += ((((vec3f(0.86, 0.95, 1.0) * fCore) * 1.15) + ((vec3f(0.06, 0.42, 1.0) * fHalo) * 0.38)) * bInt);
            }
        }
    }
}
return acc;
}

fn evalSparks(_arg_ro: vec3f, _arg_rd: vec3f, _arg_tMax: f32, _arg_st: EmpState, _arg_isGray: bool) -> vec3f {
    var ro: vec3f = _arg_ro;
    var rd: vec3f = _arg_rd;
    var tMax: f32 = _arg_tMax;
    var st: EmpState = _arg_st;
    var isGray: bool = _arg_isGray;
    var acc: vec3f = vec3f(0.0);
    let NUM_SPARKS: i32 = 28;
for (var i: i32 = 0; (i < NUM_SPARKS); i++) {
        var fi: f32 = f32(i);
        var h1: f32 = hash11(((fi * 13.7) + 1.0));
        var h2: f32 = hash11(((fi * 29.3) + 5.0));
        var h3: f32 = hash11(((fi * 47.1) + 9.0));
        var life: f32 = fract((st.phase + h1));
        var env: f32 = (smoothstep(0.0, 0.12, life) * (1.0 - smoothstep(0.76, 1.0, life)));
        var az: f32 = (h2 * TAU);
        var el: f32 = mix(0.08, 1.20, h3);
        var dir: vec3f = vec3f((cos(az) * cos(el)), sin(el), (sin(az) * cos(el)));
        var distR: f32 = mix(0.75, 5.20, pow(life, 0.78));
        var pA: vec3f = (vec3f(0.0, 0.25, 0.0) + (dir * distR));
        var pB: vec3f = (pA + (dir * (0.11 + (0.09 * (1.0 - life)))));
        var tS: f32;
        var uS: f32;
        var _t10 = raySegmentClosest(ro, rd, pA, pB, tS, uS);
        var diff: vec3f = _t10.ret;
    tS = _t10.tOut;
    uS = _t10.uOut;
    if ((tS < tMax)) {
            var d: f32 = length(diff);
            var glow: f32 = (exp(((-d) * 78.0)) * env);
            var halo: f32 = (exp(((-d) * 24.0)) * env);
            var isAmber: bool = (glslModS(fi, 3.0) < 1.9);
        if (isGray) {
            acc += vec3f((glow * 0.45));
        }
        else {
            if (isAmber) {
                acc += (((vec3f(1.0, 0.62, 0.14) * glow) * 1.15) + ((vec3f(0.95, 0.30, 0.02) * halo) * 0.22));
            }
            else {
                acc += (((vec3f(0.35, 0.90, 1.0) * glow) * 1.05) + ((vec3f(0.05, 0.45, 1.0) * halo) * 0.22));
            }
        }
    }
}
return acc;
}

fn shadeDomeHit(_arg_pHit: vec3f, _arg_rd: vec3f, _arg_R: f32, _arg_env: f32, _arg_tauPhase: f32, _arg_isFront: bool, _arg_isGray: bool) -> vec3f {
    var pHit: vec3f = _arg_pHit;
    var rd: vec3f = _arg_rd;
    var R: f32 = _arg_R;
    var env: f32 = _arg_env;
    var tauPhase: f32 = _arg_tauPhase;
    var isFront: bool = _arg_isFront;
    var isGray: bool = _arg_isGray;
if (((env <= 0.001) || (pHit.y < (-0.01)))) {
    return vec3f(0.0);
}
    var n: vec3f = normalize(pHit);
    var ndv: f32 = abs(dot(rd, n));
    var fresRim: f32 = pow((1.0 - ndv), 3.4);
    var fresSoft: f32 = pow((1.0 - ndv), 1.8);
    var q: vec3f = (n * 3.8);
    var drift: vec3f = vec3f((cos(tauPhase) * 0.65), (sin(tauPhase) * 0.55), (sin(tauPhase) * 0.65));
    var f1: f32 = fbm3((q + drift));
    var f2: f32 = fbm3((((q * 2.25) - (drift * 1.4)) + vec3f((f1 * 1.8))));
    var wisps: f32 = smoothstep(0.46, 0.86, f2);
    var sphUv: vec2f = vec2f((atan2(n.z, n.x) * 3.82), (asin(clamp(n.y, (-1.0), 1.0)) * 3.82));
    var de: f32;
    var dv: f32;
    var _t11 = hexGrid(sphUv, de, dv);
de = _t11.edgeDist;
dv = _t11.vertexDist;
    var circuitEtch: f32 = ((smoothstep(0.036, 0.008, de) * (0.20 + (0.80 * wisps))) * (0.25 + (0.75 * fresSoft)));
    var floorSeam: f32 = exp(((-max(pHit.y, 0.0)) * 11.5));
    var floorSeamCore: f32 = exp(((-max(pHit.y, 0.0)) * 34.0));
    var sideWeight: f32 = select(0.22, 1.0, isFront);
if (isGray) {
        var shellVal: f32 = ((((((0.02 + (0.58 * fresRim)) + (0.14 * wisps)) + (0.12 * circuitEtch)) + (0.34 * floorSeam)) * sideWeight) * env);
        var keyDir: vec3f = normalize(vec3f(0.55, 0.72, 0.42));
        var spec: f32 = (pow(max(dot(reflect((-keyDir), n), (-rd)), 0.0), 42.0) * select(0.0, 0.38, isFront));
    return vec3f(((shellVal * 0.72) + (spec * env)));
}
    var deepTeal: vec3f = vec3f(0.006, 0.16, 0.24);
    var elecCyan: vec3f = vec3f(0.04, 0.78, 0.96);
    var iceWhite: vec3f = vec3f(0.68, 0.96, 1.00);
    var col: vec3f = (deepTeal * (0.08 + (0.45 * wisps)));
col += (elecCyan * ((wisps * 0.34) + (circuitEtch * 0.28)));
col += (mix(elecCyan, iceWhite, fresRim) * ((fresRim * 1.45) + (fresSoft * 0.16)));
col += (mix(elecCyan, iceWhite, 0.58) * ((floorSeam * 0.72) + (floorSeamCore * 0.85)));
if ((_uniforms.light_mode == 2)) {
        var rakingDir: vec3f = normalize(vec3f(0.88, 0.20, 0.42));
        var sp: f32 = pow(max(dot(reflect((-rakingDir), n), (-rd)), 0.0), 32.0);
    col += (((vec3f(1.0, 0.75, 0.40) * sp) * 0.55) * select(0.0, 1.0, isFront));
}
else {
    if ((_uniforms.light_mode == 3)) {
        col += ((iceWhite * pow(fresRim, 1.5)) * 0.95);
    }
}
return ((col * sideWeight) * env);
}

fn evalCentralCore(_arg_ro: vec3f, _arg_rd: vec3f, _arg_tMax: f32, _arg_st: EmpState, _arg_isGray: bool) -> vec3f {
    var ro: vec3f = _arg_ro;
    var rd: vec3f = _arg_rd;
    var tMax: f32 = _arg_tMax;
    var st: EmpState = _arg_st;
    var isGray: bool = _arg_isGray;
    var center: vec3f = vec3f(0.0, 0.66, 0.0);
    var tClosest: f32 = max(0.0, dot((center - ro), rd));
if ((tClosest > (tMax + 0.15))) {
    return vec3f(0.0);
}
    var pClosest: vec3f = (ro + (rd * tClosest));
    var rel: vec3f = (pClosest - center);
    var d: f32 = length(rel);
    var ang: f32 = atan2(rel.y, rel.x);
    var rays: f32 = (0.78 + ((0.22 * sin(((ang * 8.0) + (st.tauPhase * 2.0)))) * cos(((ang * 5.0) - (st.tauPhase * 1.0)))));
    var coreSolid: f32 = (exp(((-d) * 9.5)) * st.corePulse);
    var innerFlare: f32 = ((exp(((-d) * 3.4)) * rays) * st.corePulse);
    var outerHalo: f32 = (exp(((-d) * 1.25)) * st.corePulse);
    var anam: f32 = (((exp(((-abs(rel.y)) * 18.0)) * exp(((-length(rel.xz)) * 1.85))) * 0.28) * st.corePulse);
if (isGray) {
    return vec3f(((coreSolid * 0.82) + (innerFlare * 0.20)));
}
return (((((vec3f(0.95, 0.99, 1.00) * coreSolid) * 1.65) + ((vec3f(0.14, 0.80, 1.00) * innerFlare) * 0.72)) + ((vec3f(0.02, 0.30, 0.75) * outerHalo) * 0.22)) + (vec3f(0.28, 0.84, 1.00) * anam));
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
    var uv: vec2f = ((_fc.xy - (0.5 * _uniforms.res.xy)) / _uniforms.res.y);
    var st: EmpState = getEmpState(_uniforms.time);
    var isGray: bool = (_uniforms.light_mode == 1);
    var ro: vec3f;
    var ta: vec3f;
    var focal: f32;
if ((_uniforms.cam_mode == 1)) {
    ro = vec3f(1.22, 1.06, 4.72);
    ta = vec3f(0.14, 0.28, 2.50);
    focal = 1.50;
}
else {
    ro = vec3f(0.0, 4.12, 7.12);
    ta = vec3f(0.0, 1.04, 0.0);
    focal = 1.18;
}
    var ww: vec3f = normalize((ta - ro));
    var uu: vec3f = normalize(cross(ww, vec3f(0.0, 1.0, 0.0)));
    var vv: vec3f = cross(uu, ww);
    var rd: vec3f = normalize((((uv.x * uu) + (uv.y * vv)) + (focal * ww)));
    var domeCenter: vec3f = vec3f(0.0, 0.0, 0.0);
    var hitD1: vec2f = intersectSphere(ro, rd, domeCenter, st.r1);
    var hitD2: vec2f = intersectSphere(ro, rd, domeCenter, st.r2);
    var rdScene: vec3f = rd;
if (((hitD1.x > 0.0) && (st.env1 > 0.01))) {
        var pD1: vec3f = (ro + (rd * hitD1.x));
    if ((pD1.y > 0.0)) {
            var nD1: vec3f = normalize(pD1);
            var rip: f32 = ((sin(((pD1.y * 14.0) - (st.tauPhase * 2.0))) * 0.5) + (cos(((atan2(pD1.z, pD1.x) * 8.0) + st.tauPhase)) * 0.5));
            var refrStrength: f32 = select((0.020 * st.env1), 0.008, isGray);
        rdScene = normalize((rd - ((nD1 * refrStrength) * (0.6 + (0.4 * rip)))));
    }
}
    var t: f32 = 0.0;
if (((ro.y > 1.25) && (rdScene.y < (-0.02)))) {
    t = max(0.0, ((1.25 - ro.y) / rdScene.y));
}
    var hitMat: i32 = 0;
    var tMax: f32 = 24.0;
    var hit: bool = false;
for (var i: i32 = 0; (i < 42); i++) {
        var p: vec3f = (ro + (rdScene * t));
        var mId: i32;
        var _t12 = mapScene(p, st.tauPhase, mId);
        var d: f32 = _t12.ret;
    mId = _t12.matId;
    if ((d < (0.0022 * (1.0 + (t * 0.25))))) {
        hit = true;
        hitMat = mId;
        break;
    }
    t += d;
    if (((t > tMax) || (((p.y > 1.4) && (rdScene.y > 0.0)) && (length(p.xz) > 1.2)))) {
        break;
    }
}
if (((!hit) && (rdScene.y < (-0.005)))) {
        var tPlane: f32 = ((-ro.y) / rdScene.y);
    if (((tPlane > 0.0) && (tPlane < tMax))) {
        t = tPlane;
        hit = true;
        hitMat = 1;
    }
}
    var tScene: f32 = select(tMax, t, hit);
    var bgCol: vec3f;
{
    var elev: f32 = clamp(((rd.y * 1.4) + 0.25), 0.0, 1.0);
    var azim: f32 = atan2(rd.z, rd.x);
    var ribPat: f32 = (0.5 + (0.5 * cos((azim * 24.0))));
    var archRib: f32 = (smoothstep(0.68, 0.94, ribPat) * exp(((-abs((rd.y - 0.10))) * 6.0)));
    var horizGlow: f32 = exp(((-abs((rd.y + 0.02))) * 8.5));
if (isGray) {
    bgCol = vec3f((mix(0.06, 0.12, elev) + (archRib * 0.03)));
}
else {
        var darkObsidian: vec3f = vec3f(0.0014, 0.0026, 0.0052);
        var upperVoid: vec3f = vec3f(0.0008, 0.0015, 0.0032);
    bgCol = mix(darkObsidian, upperVoid, elev);
    bgCol += (vec3f(0.004, 0.014, 0.024) * horizGlow);
    bgCol += (vec3f(0.004, 0.010, 0.018) * archRib);
    if ((_uniforms.light_mode == 3)) {
            var backSpot: f32 = pow(max(dot(rd, normalize(vec3f(0.0, 0.25, (-0.97)))), 0.0), 5.0);
        bgCol += (vec3f(0.025, 0.085, 0.135) * backSpot);
    }
}
}
    var col: vec3f = bgCol;
if (hit) {
        var p: vec3f = (ro + (rdScene * tScene));
        var normEps: f32 = mix(0.0020, 0.0050, clamp((tScene / 12.0), 0.0, 1.0));
        var n: vec3f = calcNormal(p, st.tauPhase, normEps);
        var v: vec3f = (-rdScene);
        var keyDir: vec3f;
        var keyCol: vec3f;
        var ambCol: vec3f;
    if ((_uniforms.light_mode == 1)) {
        keyDir = normalize(vec3f(0.55, 0.72, 0.42));
        keyCol = vec3f(0.70);
        ambCol = vec3f(0.14);
    }
    else {
        if ((_uniforms.light_mode == 2)) {
            keyDir = normalize(vec3f(0.88, 0.18, 0.44));
            keyCol = vec3f(1.10, 0.86, 0.58);
            ambCol = vec3f(0.008, 0.012, 0.018);
        }
        else {
            if ((_uniforms.light_mode == 3)) {
                keyDir = normalize(vec3f((-0.18), 0.30, (-0.94)));
                keyCol = vec3f(0.42, 0.76, 1.05);
                ambCol = vec3f(0.006, 0.010, 0.018);
            }
            else {
                keyDir = normalize(vec3f(0.35, 0.78, 0.52));
                keyCol = vec3f(0.16, 0.24, 0.36);
                ambCol = vec3f(0.007, 0.011, 0.018);
            }
        }
    }
        var rFloor: f32 = length(p.xz);
    if ((hitMat == 2)) {
            var ndl: f32 = max(dot(n, keyDir), 0.0);
            var fres: f32 = pow((1.0 - max(dot(n, v), 0.0)), 3.0);
        if (isGray) {
            col = vec3f(((0.26 + (0.50 * ndl)) + (0.20 * fres)));
        }
        else {
            col = ((vec3f(0.02, 0.05, 0.09) * (0.3 + ndl)) + ((vec3f(0.18, 0.86, 1.0) * (0.55 + (0.95 * fres))) * st.corePulse));
        }
    }
    else {
            var macroEdge: f32;
            var macroVert: f32;
            var microEdge: f32;
            var microId: vec2f;
            var _t13 = floorHeight(p.xz, macroEdge, macroVert, microEdge, microId);
        macroEdge = _t13.macroEdge;
        macroVert = _t13.macroVert;
        microEdge = _t13.microEdge;
        microId = _t13.microId;
            var tileRand: f32 = hash12(microId);
            var brushed: f32 = vnoise2(((p.xz * 22.0) + (tileRand * 10.0)));
            var metalAlbedo: vec3f = select(mix(vec3f(0.014, 0.020, 0.030), vec3f(0.030, 0.042, 0.058), ((tileRand * 0.7) + (brushed * 0.3))), vec3f(((0.22 + (0.08 * tileRand)) + (0.04 * brushed))), isGray);
            var microSeam: f32 = smoothstep(0.052, 0.012, microEdge);
            var hubCollar: f32 = (smoothstep(0.148, 0.120, macroVert) * smoothstep(0.058, 0.076, macroVert));
        metalAlbedo *= mix(1.0, 0.35, microSeam);
        metalAlbedo *= mix(1.0, 0.65, hubCollar);
            var rough: f32 = mix(0.22, 0.40, ((tileRand * 0.6) + (brushed * 0.4)));
            var specPow: f32 = mix(72.0, 22.0, rough);
            var ndl: f32 = max(dot(n, keyDir), 0.0);
            var hKey: vec3f = normalize((keyDir + v));
            var specKey: f32 = pow(max(dot(n, hKey), 0.0), specPow);
            var corePos: vec3f = vec3f(0.0, 0.72, 0.0);
            var toCore: vec3f = (corePos - p);
            var distCore: f32 = length(toCore);
            var lCore: vec3f = (toCore / max(distCore, 0.001));
            var attenCore: f32 = (1.0 / (1.0 + ((0.24 * distCore) * distCore)));
            var ndlCore: f32 = max(dot(n, lCore), 0.0);
            var hCore: vec3f = normalize((lCore + v));
            var specCore: f32 = pow(max(dot(n, hCore), 0.0), (specPow * 0.8));
            var fres: f32 = pow((1.0 - max(dot(n, v), 0.0)), 4.0);
            var surfCol: vec3f = (metalAlbedo * (ambCol + (keyCol * ndl)));
        surfCol += ((keyCol * specKey) * select(0.42, 0.30, isGray));
        if (isGray) {
            surfCol += (((vec3f(0.20) * ndlCore) * attenCore) + ((vec3f(0.22) * specCore) * attenCore));
            surfCol += (vec3f(0.08) * fres);
        }
        else {
                var cyanLight: vec3f = (vec3f(0.10, 0.78, 1.0) * st.corePulse);
            surfCol += ((((metalAlbedo * cyanLight) * ndlCore) * attenCore) * 1.9);
            surfCol += (((cyanLight * specCore) * attenCore) * (0.85 + (0.65 * fres)));
                var wave1Prox: f32 = (exp((-pow(((rFloor - st.r1) * 1.8), 2.0))) * st.env1);
                var wave2Prox: f32 = (exp((-pow(((rFloor - st.r2) * 1.8), 2.0))) * st.env2);
                var waveGlow: f32 = (wave1Prox + (wave2Prox * 0.65));
            surfCol += ((vec3f(0.03, 0.36, 0.54) * waveGlow) * (0.14 + (0.45 * fres)));
        }
            var wave1Pulse: f32 = (exp((-pow(((rFloor - st.r1) * 1.25), 2.0))) * st.env1);
            var wave2Pulse: f32 = (exp((-pow(((rFloor - st.r2) * 1.25), 2.0))) * st.env2);
            var empSurge: f32 = clamp((wave1Pulse + (wave2Pulse * 0.75)), 0.0, 1.25);
            var conduitHot: f32 = smoothstep(0.022, 0.006, macroEdge);
            var conduitBody: f32 = smoothstep(0.038, 0.018, macroEdge);
            var conduitRim: f32 = (smoothstep(0.058, 0.046, macroEdge) * smoothstep(0.038, 0.045, macroEdge));
            var hubHot: f32 = smoothstep(0.042, 0.018, macroVert);
            var hubLens: f32 = smoothstep(0.062, 0.036, macroVert);
            var hubGlow: f32 = (smoothstep(0.088, 0.062, macroVert) * (1.0 - hubLens));
            var arenaMask: f32 = (smoothstep(0.88, 1.28, rFloor) * smoothstep(6.15, 5.55, rFloor));
            var outerGold: f32 = smoothstep(0.078, 0.030, abs((rFloor - 5.65)));
            var goldBody: f32 = (((conduitBody + (hubLens * 1.15)) * arenaMask) + outerGold);
            var goldHot: f32 = (((conduitHot + (hubHot * 1.15)) * arenaMask) + smoothstep(0.035, 0.010, abs((rFloor - 5.65))));
            var goldEdge: f32 = (((conduitRim * 0.55) + (hubGlow * 0.45)) * arenaMask);
            var goldInt: f32 = ((0.85 + (0.65 * empSurge)) + (0.12 * sin(((rFloor * 2.2) - (st.tauPhase * 2.0)))));
            var insideDome1: f32 = (smoothstep((st.r1 + 0.25), (st.r1 - 0.65), rFloor) * st.env1);
            var cyanCircuit: f32 = ((microSeam * arenaMask) * ((0.06 + (0.92 * empSurge)) + (0.22 * insideDome1)));
            var ang: f32 = atan2(p.z, p.x);
            var ringFreq: f32 = sin(((rFloor * 14.5) - (st.tauPhase * 2.0)));
            var concRing: f32 = ((smoothstep(0.78, 0.96, ringFreq) * smoothstep(2.45, 0.68, rFloor)) * smoothstep(0.28, 0.50, rFloor));
            var dashMask: f32 = (0.62 + (0.38 * sin((((ang * 12.0) + (floor((rFloor * 2.3)) * 2.1)) + (st.tauPhase * 1.0)))));
            var centerCyan: f32 = ((concRing * dashMask) * st.corePulse);
            var domeContact1: f32 = (exp((-pow(((rFloor - st.r1) * 9.5), 2.0))) * st.env1);
            var domeContact2: f32 = (exp((-pow(((rFloor - st.r2) * 9.5), 2.0))) * st.env2);
            var domeContact: f32 = (domeContact1 + (domeContact2 * 0.55));
        if (isGray) {
            surfCol += ((((vec3f(0.18) * goldBody) + (vec3f(0.08) * cyanCircuit)) + (vec3f(0.14) * centerCyan)) + (vec3f(0.22) * domeContact));
        }
        else {
                var amberDeep: vec3f = vec3f(1.00, 0.24, 0.01);
                var amberMid: vec3f = vec3f(1.00, 0.52, 0.05);
                var amberHot: vec3f = vec3f(1.00, 0.80, 0.24);
                var cyanGlow: vec3f = vec3f(0.06, 0.82, 1.00);
                var cyanWhite: vec3f = vec3f(0.65, 0.96, 1.00);
            surfCol += (((amberMid * goldBody) * goldInt) * 1.15);
            surfCol += (((amberHot * goldHot) * goldInt) * 0.85);
            surfCol += (((amberDeep * goldEdge) * goldInt) * 0.55);
                var amberSpill: f32 = ((smoothstep(0.11, 0.035, macroEdge) + smoothstep(0.16, 0.065, macroVert)) * arenaMask);
            surfCol += (((amberDeep * amberSpill) * 0.055) * goldInt);
            surfCol += ((cyanGlow * cyanCircuit) * 0.65);
            surfCol += ((mix(cyanGlow, cyanWhite, 0.40) * centerCyan) * 0.95);
            surfCol += ((mix(cyanGlow, cyanWhite, 0.50) * domeContact) * 1.05);
        }
            var fog: f32 = (1.0 - exp((((-tScene) * tScene) * 0.0022)));
        col = mix(surfCol, bgCol, clamp(fog, 0.0, 0.82));
    }
}
if (((hitD2.y > 0.0) && (hitD2.y < tScene))) {
    col += shadeDomeHit((ro + (rd * hitD2.y)), rd, st.r2, st.env2, st.tauPhase, false, isGray);
}
if (((hitD1.y > 0.0) && (hitD1.y < tScene))) {
    col += shadeDomeHit((ro + (rd * hitD1.y)), rd, st.r1, st.env1, st.tauPhase, false, isGray);
}
col += evalCentralCore(ro, rd, tScene, st, isGray);
if (((hitD2.x > 0.0) && (hitD2.x < tScene))) {
    col += shadeDomeHit((ro + (rd * hitD2.x)), rd, st.r2, st.env2, st.tauPhase, true, isGray);
}
if (((hitD1.x > 0.0) && (hitD1.x < tScene))) {
    col += shadeDomeHit((ro + (rd * hitD1.x)), rd, st.r1, st.env1, st.tauPhase, true, isGray);
}
col += evalLightning(ro, rd, tScene, st, isGray);
col += evalSparks(ro, rd, tScene, st, isGray);
    var vig: f32 = (1.0 - dot((uv * vec2f(0.42, 0.52)), (uv * vec2f(0.42, 0.52))));
col *= clamp(vig, 0.72, 1.0);
    var expScale: f32 = select(select(0.94, 0.82, (_uniforms.cam_mode == 1)), 1.00, isGray);
col = acesTonemap((col * expScale));
if (isGray) {
        var g: f32 = clamp(dot(col, vec3f(0.299, 0.587, 0.114)), 0.015, 0.96);
    g = pow(g, (1.0 / 2.2));
    col = vec3f(g);
}
else {
    col = max(col, vec3f(0.0008, 0.0014, 0.0026));
    col = pow(col, vec3f((1.0 / 2.2)));
}
return vec4f(clamp(col, vec3f(0.0), vec3f(1.0)), 1.0);
}

