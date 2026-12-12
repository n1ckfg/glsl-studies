// Ported from urban/lib/05_flaking_lime_plaster_over_lath.glsl via the naga GLSL frontend (v31) and
// adapted to the tools/wgsl harness Uniforms block: y flipped for WebGPU,
// strict grayscale forced in light_mode==1. Provenance in credit.md.


struct FragmentOutput {
    @location(0) fragColor: vec4<f32>,
}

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
var<private> fragColor: vec4<f32>;
var<private> gl_FragCoord_1: vec4<f32>;

fn hash11_(p: f32) -> f32 {
    var p_1: f32;

    p_1 = p;
    let _e13 = p_1;
    p_1 = fract((_e13 * 0.1031f));
    let _e17 = p_1;
    let _e18 = p_1;
    p_1 = (_e17 * (_e18 + 33.33f));
    let _e22 = p_1;
    let _e23 = p_1;
    let _e24 = p_1;
    p_1 = (_e22 * (_e23 + _e24));
    let _e27 = p_1;
    return fract(_e27);
}

fn hash12_(p_2: vec2<f32>) -> f32 {
    var p_3: vec2<f32>;
    var p3_: vec3<f32>;

    p_3 = p_2;
    let _e13 = p_3;
    p3_ = fract((vec3<f32>(_e13.xyx) * 0.1031f));
    let _e20 = p3_;
    let _e21 = p3_;
    let _e22 = p3_;
    p3_ = (_e20 + vec3(dot(_e21, (_e22.yzx + vec3(33.33f)))));
    let _e30 = p3_;
    let _e32 = p3_;
    let _e35 = p3_;
    return fract(((_e30.x + _e32.y) * _e35.z));
}

fn hash22_(p_4: vec2<f32>) -> vec2<f32> {
    var p_5: vec2<f32>;
    var p3_1: vec3<f32>;

    p_5 = p_4;
    let _e13 = p_5;
    p3_1 = fract((vec3<f32>(_e13.xyx) * vec3<f32>(0.1031f, 0.103f, 0.0973f)));
    let _e23 = p3_1;
    let _e24 = p3_1;
    let _e25 = p3_1;
    p3_1 = (_e23 + vec3(dot(_e24, (_e25.yzx + vec3(33.33f)))));
    let _e33 = p3_1;
    let _e35 = p3_1;
    let _e38 = p3_1;
    return fract(((_e33.xx + _e35.yz) * _e38.zy));
}

fn hash13_(p3_2: vec3<f32>) -> f32 {
    var p3_3: vec3<f32>;

    p3_3 = p3_2;
    let _e13 = p3_3;
    p3_3 = fract((_e13 * 0.1031f));
    let _e17 = p3_3;
    let _e18 = p3_3;
    let _e19 = p3_3;
    p3_3 = (_e17 + vec3(dot(_e18, (_e19.zyx + vec3(31.32f)))));
    let _e27 = p3_3;
    let _e29 = p3_3;
    let _e32 = p3_3;
    return fract(((_e27.x + _e29.y) * _e32.z));
}

fn vnoise2_(p_6: vec2<f32>) -> f32 {
    var p_7: vec2<f32>;
    var i: vec2<f32>;
    var f: vec2<f32>;
    var u: vec2<f32>;
    var a: f32;
    var b: f32;
    var c: f32;
    var d: f32;

    p_7 = p_6;
    let _e13 = p_7;
    i = floor(_e13);
    let _e16 = p_7;
    f = fract(_e16);
    let _e19 = f;
    let _e20 = f;
    let _e24 = f;
    u = ((_e19 * _e20) * (vec2(3f) - (2f * _e24)));
    let _e30 = i;
    let _e31 = hash12_(_e30);
    a = _e31;
    let _e33 = i;
    let _e38 = hash12_((_e33 + vec2<f32>(1f, 0f)));
    b = _e38;
    let _e40 = i;
    let _e45 = hash12_((_e40 + vec2<f32>(0f, 1f)));
    c = _e45;
    let _e47 = i;
    let _e52 = hash12_((_e47 + vec2<f32>(1f, 1f)));
    d = _e52;
    let _e54 = a;
    let _e55 = b;
    let _e56 = u;
    let _e59 = c;
    let _e60 = d;
    let _e61 = u;
    let _e64 = u;
    return mix(mix(_e54, _e55, _e56.x), mix(_e59, _e60, _e61.x), _e64.y);
}

fn vnoise3_(p_8: vec3<f32>) -> f32 {
    var p_9: vec3<f32>;
    var i_1: vec3<f32>;
    var f_1: vec3<f32>;
    var u_1: vec3<f32>;
    var n000_: f32;
    var n100_: f32;
    var n010_: f32;
    var n110_: f32;
    var n001_: f32;
    var n101_: f32;
    var n011_: f32;
    var n111_: f32;
    var nx00_: f32;
    var nx10_: f32;
    var nx01_: f32;
    var nx11_: f32;
    var nxy0_: f32;
    var nxy1_: f32;

    p_9 = p_8;
    let _e13 = p_9;
    i_1 = floor(_e13);
    let _e16 = p_9;
    f_1 = fract(_e16);
    let _e19 = f_1;
    let _e20 = f_1;
    let _e24 = f_1;
    u_1 = ((_e19 * _e20) * (vec3(3f) - (2f * _e24)));
    let _e30 = i_1;
    let _e36 = hash13_((_e30 + vec3<f32>(0f, 0f, 0f)));
    n000_ = _e36;
    let _e38 = i_1;
    let _e44 = hash13_((_e38 + vec3<f32>(1f, 0f, 0f)));
    n100_ = _e44;
    let _e46 = i_1;
    let _e52 = hash13_((_e46 + vec3<f32>(0f, 1f, 0f)));
    n010_ = _e52;
    let _e54 = i_1;
    let _e60 = hash13_((_e54 + vec3<f32>(1f, 1f, 0f)));
    n110_ = _e60;
    let _e62 = i_1;
    let _e68 = hash13_((_e62 + vec3<f32>(0f, 0f, 1f)));
    n001_ = _e68;
    let _e70 = i_1;
    let _e76 = hash13_((_e70 + vec3<f32>(1f, 0f, 1f)));
    n101_ = _e76;
    let _e78 = i_1;
    let _e84 = hash13_((_e78 + vec3<f32>(0f, 1f, 1f)));
    n011_ = _e84;
    let _e86 = i_1;
    let _e92 = hash13_((_e86 + vec3<f32>(1f, 1f, 1f)));
    n111_ = _e92;
    let _e94 = n000_;
    let _e95 = n100_;
    let _e96 = u_1;
    nx00_ = mix(_e94, _e95, _e96.x);
    let _e100 = n010_;
    let _e101 = n110_;
    let _e102 = u_1;
    nx10_ = mix(_e100, _e101, _e102.x);
    let _e106 = n001_;
    let _e107 = n101_;
    let _e108 = u_1;
    nx01_ = mix(_e106, _e107, _e108.x);
    let _e112 = n011_;
    let _e113 = n111_;
    let _e114 = u_1;
    nx11_ = mix(_e112, _e113, _e114.x);
    let _e118 = nx00_;
    let _e119 = nx10_;
    let _e120 = u_1;
    nxy0_ = mix(_e118, _e119, _e120.y);
    let _e124 = nx01_;
    let _e125 = nx11_;
    let _e126 = u_1;
    nxy1_ = mix(_e124, _e125, _e126.y);
    let _e130 = nxy0_;
    let _e131 = nxy1_;
    let _e132 = u_1;
    return mix(_e130, _e131, _e132.z);
}

fn fbm2_(p_10: vec2<f32>) -> f32 {
    var p_11: vec2<f32>;
    var v: f32 = 0f;
    var a_1: f32 = 0.5f;
    var m: mat2x2<f32> = mat2x2<f32>(vec2<f32>(0.8f, -0.6f), vec2<f32>(0.6f, 0.8f));
    var i_2: i32 = 0i;

    p_11 = p_10;
    loop {
        let _e28 = i_2;
        if !((_e28 < 4i)) {
            break;
        }
        {
            let _e35 = v;
            let _e36 = a_1;
            let _e37 = p_11;
            let _e38 = vnoise2_(_e37);
            v = (_e35 + (_e36 * _e38));
            let _e41 = m;
            let _e42 = p_11;
            p_11 = (((_e41 * _e42) * 2.03f) + vec2<f32>(17.1f, 31.7f));
            let _e50 = a_1;
            a_1 = (_e50 * 0.5f);
        }
        continuing {
            let _e32 = i_2;
            i_2 = (_e32 + 1i);
        }
    }
    let _e53 = v;
    return _e53;
}

fn fbm2Fast(p_12: vec2<f32>) -> f32 {
    var p_13: vec2<f32>;
    var v_1: f32;

    p_13 = p_12;
    let _e14 = p_13;
    let _e15 = vnoise2_(_e14);
    v_1 = (0.5f * _e15);
    let _e26 = p_13;
    p_13 = (((mat2x2<f32>(vec2<f32>(0.8f, -0.6f), vec2<f32>(0.6f, 0.8f)) * _e26) * 2.04f) + vec2<f32>(13.7f, 29.3f));
    let _e34 = v_1;
    let _e36 = p_13;
    let _e37 = vnoise2_(_e36);
    v_1 = (_e34 + (0.25f * _e37));
    let _e48 = p_13;
    p_13 = (((mat2x2<f32>(vec2<f32>(0.8f, -0.6f), vec2<f32>(0.6f, 0.8f)) * _e48) * 2.04f) + vec2<f32>(7.3f, 19.1f));
    let _e56 = v_1;
    let _e58 = p_13;
    let _e59 = vnoise2_(_e58);
    v_1 = (_e56 + (0.125f * _e59));
    let _e62 = v_1;
    return _e62;
}

fn voronoiEdge(x: vec2<f32>) -> vec2<f32> {
    var x_1: vec2<f32>;
    var n: vec2<f32>;
    var f_2: vec2<f32>;
    var mg: vec2<f32>;
    var mr: vec2<f32>;
    var md: f32 = 8f;
    var id: f32 = 0f;
    var j: i32 = -1i;
    var i_3: i32;
    var g: vec2<f32>;
    var o: vec2<f32>;
    var r: vec2<f32>;
    var d_1: f32;
    var j_1: i32 = -1i;
    var i_4: i32;
    var g_1: vec2<f32>;
    var o_1: vec2<f32>;
    var r_1: vec2<f32>;

    x_1 = x;
    let _e13 = x_1;
    n = floor(_e13);
    let _e16 = x_1;
    f_2 = fract(_e16);
    loop {
        let _e28 = j;
        if !((_e28 <= 1i)) {
            break;
        }
        {
            i_3 = -1i;
            loop {
                let _e38 = i_3;
                if !((_e38 <= 1i)) {
                    break;
                }
                {
                    let _e45 = i_3;
                    let _e47 = j;
                    g = vec2<f32>(f32(_e45), f32(_e47));
                    let _e51 = n;
                    let _e52 = g;
                    let _e54 = hash22_((_e51 + _e52));
                    o = _e54;
                    let _e56 = g;
                    let _e57 = o;
                    let _e59 = f_2;
                    r = ((_e56 + _e57) - _e59);
                    let _e62 = r;
                    let _e63 = r;
                    d_1 = dot(_e62, _e63);
                    let _e66 = d_1;
                    let _e67 = md;
                    if (_e66 < _e67) {
                        {
                            let _e69 = d_1;
                            md = _e69;
                            let _e70 = r;
                            mr = _e70;
                            let _e71 = g;
                            mg = _e71;
                            let _e72 = n;
                            let _e73 = g;
                            let _e79 = hash12_(((_e72 + _e73) + vec2<f32>(41.3f, 17.9f)));
                            id = _e79;
                        }
                    }
                }
                continuing {
                    let _e42 = i_3;
                    i_3 = (_e42 + 1i);
                }
            }
        }
        continuing {
            let _e32 = j;
            j = (_e32 + 1i);
        }
    }
    md = 8f;
    loop {
        let _e84 = j_1;
        if !((_e84 <= 1i)) {
            break;
        }
        {
            i_4 = -1i;
            loop {
                let _e94 = i_4;
                if !((_e94 <= 1i)) {
                    break;
                }
                {
                    let _e101 = mg;
                    let _e102 = i_4;
                    let _e104 = j_1;
                    g_1 = (_e101 + vec2<f32>(f32(_e102), f32(_e104)));
                    let _e109 = n;
                    let _e110 = g_1;
                    let _e112 = hash22_((_e109 + _e110));
                    o_1 = _e112;
                    let _e114 = g_1;
                    let _e115 = o_1;
                    let _e117 = f_2;
                    r_1 = ((_e114 + _e115) - _e117);
                    let _e120 = mr;
                    let _e121 = r_1;
                    let _e123 = mr;
                    let _e124 = r_1;
                    if (dot((_e120 - _e121), (_e123 - _e124)) > 0.0001f) {
                        {
                            let _e129 = md;
                            let _e131 = mr;
                            let _e132 = r_1;
                            let _e135 = r_1;
                            let _e136 = mr;
                            md = min(_e129, dot((0.5f * (_e131 + _e132)), normalize((_e135 - _e136))));
                        }
                    }
                }
                continuing {
                    let _e98 = i_4;
                    i_4 = (_e98 + 1i);
                }
            }
        }
        continuing {
            let _e88 = j_1;
            j_1 = (_e88 + 1i);
        }
    }
    let _e141 = md;
    let _e142 = id;
    return vec2<f32>(_e141, _e142);
}

fn sdBox(p_14: vec3<f32>, b_1: vec3<f32>) -> f32 {
    var p_15: vec3<f32>;
    var b_2: vec3<f32>;
    var q: vec3<f32>;

    p_15 = p_14;
    b_2 = b_1;
    let _e15 = p_15;
    let _e17 = b_2;
    q = (abs(_e15) - _e17);
    let _e20 = q;
    let _e25 = q;
    let _e27 = q;
    let _e29 = q;
    return (length(max(_e20, vec3(0f))) + min(max(_e25.x, max(_e27.y, _e29.z)), 0f));
}

fn sdRoundBox(p_16: vec3<f32>, b_3: vec3<f32>, r_2: f32) -> f32 {
    var p_17: vec3<f32>;
    var b_4: vec3<f32>;
    var r_3: f32;
    var q_1: vec3<f32>;

    p_17 = p_16;
    b_4 = b_3;
    r_3 = r_2;
    let _e17 = p_17;
    let _e19 = b_4;
    let _e21 = r_3;
    q_1 = ((abs(_e17) - _e19) + vec3(_e21));
    let _e25 = q_1;
    let _e30 = q_1;
    let _e32 = q_1;
    let _e34 = q_1;
    let _e41 = r_3;
    return ((length(max(_e25, vec3(0f))) + min(max(_e30.x, max(_e32.y, _e34.z)), 0f)) - _e41);
}

fn sdCylinderZ(p_18: vec3<f32>, r_4: f32, h: f32) -> f32 {
    var p_19: vec3<f32>;
    var r_5: f32;
    var h_1: f32;
    var d_2: vec2<f32>;

    p_19 = p_18;
    r_5 = r_4;
    h_1 = h;
    let _e17 = p_19;
    let _e20 = p_19;
    let _e24 = r_5;
    let _e25 = h_1;
    d_2 = (abs(vec2<f32>(length(_e17.xy), _e20.z)) - vec2<f32>(_e24, _e25));
    let _e29 = d_2;
    let _e31 = d_2;
    let _e36 = d_2;
    return (min(max(_e29.x, _e31.y), 0f) + length(max(_e36, vec2(0f))));
}

fn smin(a_2: f32, b_5: f32, k: f32) -> f32 {
    var a_3: f32;
    var b_6: f32;
    var k_1: f32;
    var h_2: f32;

    a_3 = a_2;
    b_6 = b_5;
    k_1 = k;
    let _e19 = b_6;
    let _e20 = a_3;
    let _e23 = k_1;
    h_2 = clamp((0.5f + ((0.5f * (_e19 - _e20)) / _e23)), 0f, 1f);
    let _e30 = b_6;
    let _e31 = a_3;
    let _e32 = h_2;
    let _e34 = k_1;
    let _e35 = h_2;
    let _e38 = h_2;
    return (mix(_e30, _e31, _e32) - ((_e34 * _e35) * (1f - _e38)));
}

fn spallField(xy: vec2<f32>) -> f32 {
    var xy_1: vec2<f32>;
    var c1_: vec2<f32>;
    var c2_: vec2<f32>;
    var c3_: vec2<f32>;
    var d1_: f32;
    var d2_: f32;
    var d3_: f32;
    var base: f32;
    var nLow: f32;
    var nMid: f32;

    xy_1 = xy;
    let _e13 = xy_1;
    c1_ = ((_e13 - vec2<f32>(0.02f, 1.04f)) * vec2<f32>(0.88f, 1.02f));
    let _e23 = xy_1;
    c2_ = ((_e23 - vec2<f32>(-0.22f, 0.78f)) * vec2<f32>(1.15f, 0.92f));
    let _e34 = xy_1;
    c3_ = ((_e34 - vec2<f32>(0.28f, 1.24f)) * vec2<f32>(1.08f, 1.1f));
    let _e44 = c1_;
    d1_ = length(_e44);
    let _e47 = c2_;
    d2_ = (length(_e47) + 0.12f);
    let _e52 = c3_;
    d3_ = (length(_e52) + 0.14f);
    let _e57 = d1_;
    let _e58 = d2_;
    let _e59 = d3_;
    let _e61 = smin(_e58, _e59, 0.24f);
    let _e63 = smin(_e57, _e61, 0.26f);
    base = _e63;
    let _e65 = xy_1;
    let _e72 = fbm2Fast(((_e65 * 2.1f) + vec2<f32>(3.4f, 7.1f)));
    nLow = (_e72 - 0.5f);
    let _e76 = xy_1;
    let _e83 = fbm2Fast(((_e76 * 5.6f) + vec2<f32>(11.2f, 2.7f)));
    nMid = (_e83 - 0.5f);
    let _e87 = base;
    let _e88 = nLow;
    let _e92 = nMid;
    return ((_e87 + (_e88 * 0.26f)) + (_e92 * 0.075f));
}

fn maskScratchHole(xy_2: vec2<f32>) -> f32 {
    var xy_3: vec2<f32>;
    var open: f32;
    var rLath: f32;
    var jag: f32;

    xy_3 = xy_2;
    let _e13 = u.open;
    open = clamp(_e13, 0f, 1f);
    let _e20 = open;
    rLath = mix(0.36f, 0.72f, _e20);
    let _e23 = xy_3;
    let _e30 = vnoise2_(((_e23 * 11.5f) + vec2<f32>(4.2f, 9.1f)));
    jag = ((_e30 - 0.5f) * 0.045f);
    let _e36 = xy_3;
    let _e37 = spallField(_e36);
    let _e38 = rLath;
    let _e40 = jag;
    return ((_e37 - _e38) + _e40);
}

fn maskFinishHole(xy_4: vec2<f32>) -> f32 {
    var xy_5: vec2<f32>;
    var open_1: f32;
    var rFinish: f32;
    var wobble: f32;

    xy_5 = xy_4;
    let _e13 = u.open;
    open_1 = clamp(_e13, 0f, 1f);
    let _e20 = open_1;
    rFinish = mix(0.62f, 0.92f, _e20);
    let _e23 = xy_5;
    let _e30 = fbm2Fast(((_e23 * 3.4f) + vec2<f32>(19.3f, 5.8f)));
    wobble = ((_e30 - 0.5f) * 0.13f);
    let _e36 = xy_5;
    let _e37 = spallField(_e36);
    let _e38 = rFinish;
    let _e40 = wobble;
    return ((_e37 - _e38) + _e40);
}

fn evalFlakePetal(xy_6: vec2<f32>, dFinish: f32) -> vec3<f32> {
    var xy_7: vec2<f32>;
    var dFinish_1: f32;
    var vor: vec2<f32>;
    var cellId: f32;
    var edgeDist: f32;
    var bandW: f32;
    var u_2: f32;
    var peelAmp: f32;
    var broken: f32;
    var curl: f32;

    xy_7 = xy_6;
    dFinish_1 = dFinish;
    let _e15 = xy_7;
    let _e22 = voronoiEdge(((_e15 * 5.2f) + vec2<f32>(1.7f, 3.1f)));
    vor = _e22;
    let _e24 = vor;
    cellId = _e24.y;
    let _e27 = vor;
    edgeDist = _e27.x;
    let _e32 = cellId;
    bandW = mix(0.14f, 0.28f, _e32);
    let _e36 = dFinish_1;
    let _e37 = bandW;
    u_2 = clamp((1f - (_e36 / _e37)), 0f, 1f);
    let _e48 = cellId;
    peelAmp = mix(0.025f, 0.115f, smoothstep(0.15f, 0.92f, _e48));
    let _e53 = cellId;
    broken = step(0.14f, _e53);
    let _e56 = peelAmp;
    let _e57 = broken;
    let _e59 = u_2;
    let _e61 = u_2;
    let _e65 = u_2;
    curl = ((((_e56 * _e57) * _e59) * _e61) * (0.65f + (0.35f * _e65)));
    let _e70 = curl;
    let _e71 = edgeDist;
    let _e72 = cellId;
    return vec3<f32>(_e70, _e71, _e72);
}

fn sdBackAndStuds(p_20: vec3<f32>) -> f32 {
    var p_21: vec3<f32>;
    var dBack: f32;
    var sx: f32;
    var studX: f32;
    var ps: vec3<f32>;
    var dStud: f32;

    p_21 = p_20;
    let _e13 = p_21;
    let _e24 = sdBox((_e13 - vec3<f32>(0f, 1.02f, -0.26f)), vec3<f32>(1f, 1.02f, 0.1f));
    dBack = _e24;
    let _e26 = p_21;
    sx = abs((abs(_e26.x) - 0.62f));
    let _e33 = sx;
    let _e34 = p_21;
    studX = min(_e33, abs(_e34.x));
    let _e39 = studX;
    let _e40 = p_21;
    let _e44 = p_21;
    ps = vec3<f32>(_e39, (_e40.y - 1.02f), (_e44.z + 0.145f));
    let _e50 = ps;
    let _e55 = sdBox(_e50, vec3<f32>(0.055f, 1.01f, 0.055f));
    dStud = _e55;
    let _e57 = dStud;
    let _e58 = p_21;
    let _e64 = vnoise2_((_e58.xy * vec2<f32>(8f, 2.5f)));
    dStud = (_e57 + ((_e64 - 0.5f) * 0.004f));
    let _e70 = dBack;
    let _e71 = dStud;
    return min(_e70, _e71);
}

fn sdLathAndNails(p_22: vec3<f32>) -> vec2<f32> {
    var p_23: vec3<f32>;
    var pitch: f32 = 0.132f;
    var yRel: f32;
    var rowId: f32;
    var yLocal: f32;
    var hRow: f32;
    var hRow2_: f32;
    var edgeWarp: f32;
    var zWarp: f32;
    var halfH: f32;
    var halfT: f32 = 0.024f;
    var pl: vec3<f32>;
    var dStrip: f32;
    var grain: f32;
    var dVertBound: f32;
    var nailX: f32;
    var nailOffY: f32;
    var nailOffX: f32;
    var pn: vec3<f32>;
    var dNail: f32;

    p_23 = p_22;
    let _e15 = p_23;
    yRel = (_e15.y - 0.04f);
    let _e20 = yRel;
    let _e21 = pitch;
    rowId = floor((_e20 / _e21));
    let _e25 = yRel;
    let _e26 = pitch;
    let _e32 = pitch;
    yLocal = ((_e25 - (floor((_e25 / _e26)) * _e26)) - (0.5f * _e32));
    let _e36 = rowId;
    let _e41 = hash11_(((_e36 * 13.7f) + 1.9f));
    hRow = _e41;
    let _e43 = rowId;
    let _e48 = hash11_(((_e43 * 29.3f) + 5.1f));
    hRow2_ = _e48;
    let _e50 = p_23;
    let _e54 = hRow;
    let _e58 = rowId;
    let _e62 = vnoise2_(vec2<f32>(((_e50.x * 3.8f) + (_e54 * 10f)), (_e58 * 2.1f)));
    edgeWarp = ((_e62 - 0.5f) * 0.007f);
    let _e68 = hRow2_;
    let _e73 = p_23;
    let _e77 = hRow;
    zWarp = (((_e68 - 0.5f) * 0.008f) + (sin(((_e73.x * 2.4f) + (_e77 * 6.28f))) * 0.003f));
    let _e87 = hRow;
    halfH = (0.048f + ((_e87 - 0.5f) * 0.005f));
    let _e96 = p_23;
    let _e98 = yLocal;
    let _e99 = edgeWarp;
    let _e101 = p_23;
    let _e105 = zWarp;
    pl = vec3<f32>(_e96.x, (_e98 + _e99), ((_e101.z + 0.062f) + _e105));
    let _e109 = pl;
    let _e111 = halfH;
    let _e112 = halfT;
    let _e115 = sdRoundBox(_e109, vec3<f32>(1.01f, _e111, _e112), 0.004f);
    dStrip = _e115;
    let _e117 = p_23;
    let _e121 = p_23;
    let _e125 = hRow;
    let _e130 = vnoise2_(vec2<f32>((_e117.x * 5f), ((_e121.y * 55f) + (_e125 * 7f))));
    grain = ((_e130 - 0.5f) * 0.0022f);
    let _e136 = dStrip;
    let _e137 = grain;
    dStrip = (_e136 + _e137);
    let _e140 = p_23;
    let _e143 = p_23;
    dVertBound = max((0.02f - _e140.y), (_e143.y - 2.02f));
    let _e149 = dStrip;
    let _e150 = dVertBound;
    dStrip = max(_e149, _e150);
    let _e152 = p_23;
    nailX = _e152.x;
    let _e155 = p_23;
    let _e160 = nailX;
    if (abs((_e155.x - 0.62f)) < abs(_e160)) {
        let _e163 = p_23;
        nailX = (_e163.x - 0.62f);
    }
    let _e167 = p_23;
    let _e172 = nailX;
    if (abs((_e167.x + 0.62f)) < abs(_e172)) {
        let _e175 = p_23;
        nailX = (_e175.x + 0.62f);
    }
    let _e179 = hRow;
    nailOffY = ((_e179 - 0.5f) * 0.018f);
    let _e185 = hRow2_;
    nailOffX = ((_e185 - 0.5f) * 0.016f);
    let _e191 = nailX;
    let _e192 = nailOffX;
    let _e194 = yLocal;
    let _e195 = nailOffY;
    let _e197 = p_23;
    let _e201 = zWarp;
    pn = vec3<f32>((_e191 - _e192), (_e194 - _e195), ((_e197.z + 0.036f) + _e201));
    let _e205 = pn;
    let _e208 = sdCylinderZ(_e205, 0.0115f, 0.007f);
    dNail = _e208;
    let _e210 = dNail;
    let _e211 = dVertBound;
    dNail = max(_e210, _e211);
    let _e213 = dStrip;
    let _e214 = dNail;
    return vec2<f32>(_e213, _e214);
}

fn sdMortarKeys(p_24: vec3<f32>) -> f32 {
    var p_25: vec3<f32>;
    var pitch_1: f32 = 0.132f;
    var yRel_1: f32;
    var gapId: f32;
    var yGap: f32;
    var dHole: f32;
    var keyNoise: f32;
    var survival: f32;
    var presence: f32;
    var tongueHalfH: f32;
    var pk: vec3<f32>;
    var dKey: f32;
    var lump: f32;
    var dCarve: f32;
    var dVertBound_1: f32;

    p_25 = p_24;
    let _e15 = p_25;
    let _e20 = pitch_1;
    yRel_1 = ((_e15.y - 0.04f) + (0.5f * _e20));
    let _e24 = yRel_1;
    let _e25 = pitch_1;
    gapId = floor((_e24 / _e25));
    let _e29 = yRel_1;
    let _e30 = pitch_1;
    let _e36 = pitch_1;
    yGap = ((_e29 - (floor((_e29 / _e30)) * _e30)) - (0.5f * _e36));
    let _e40 = p_25;
    let _e42 = maskScratchHole(_e40.xy);
    dHole = _e42;
    let _e44 = p_25;
    let _e48 = gapId;
    let _e52 = gapId;
    let _e56 = fbm2Fast(vec2<f32>(((_e44.x * 5.5f) + (_e48 * 3.1f)), (_e52 * 7.3f)));
    keyNoise = _e56;
    let _e61 = dHole;
    survival = ((smoothstep(-0.35f, 0.08f, _e61) * 0.42f) + 0.3f);
    let _e68 = keyNoise;
    let _e70 = survival;
    presence = (_e68 - (1f - _e70));
    let _e76 = keyNoise;
    tongueHalfH = (0.015f + (0.007f * _e76));
    let _e80 = p_25;
    let _e82 = yGap;
    let _e83 = p_25;
    pk = vec3<f32>(_e80.x, _e82, (_e83.z + 0.068f));
    let _e89 = pk;
    let _e91 = tongueHalfH;
    let _e94 = sdBox(_e89, vec3<f32>(0.99f, _e91, 0.042f));
    dKey = _e94;
    let _e96 = p_25;
    let _e99 = vnoise3_((_e96 * 26f));
    lump = ((_e99 - 0.5f) * 0.01f);
    let _e105 = dKey;
    let _e106 = lump;
    dKey = (_e105 + _e106);
    let _e108 = presence;
    dCarve = (-(_e108) * 0.14f);
    let _e113 = dKey;
    let _e114 = dCarve;
    dKey = max(_e113, _e114);
    let _e117 = p_25;
    let _e120 = p_25;
    dVertBound_1 = max((0.04f - _e117.y), (_e120.y - 2f));
    let _e126 = dKey;
    let _e127 = dVertBound_1;
    return max(_e126, _e127);
}

fn sdScratchCoat(p_26: vec3<f32>) -> f32 {
    var p_27: vec3<f32>;
    var roughDisp: f32;
    var diag: f32;
    var scratchGroove: f32;
    var zFront: f32;
    var dSlab: f32;
    var dHole_1: f32;
    var edgeBevel: f32;
    var dCut: f32;
    var rimRough: f32;

    p_27 = p_26;
    let _e13 = p_27;
    let _e21 = fbm2Fast(((_e13.xy * 6.5f) + vec2<f32>(2.3f, 8.1f)));
    let _e26 = p_27;
    let _e30 = vnoise2_((_e26.xy * 24f));
    roughDisp = (((_e21 - 0.5f) * 0.014f) + ((_e30 - 0.5f) * 0.004f));
    let _e37 = p_27;
    let _e41 = p_27;
    let _e48 = p_27;
    let _e52 = vnoise2_((_e48.xy * 6f));
    diag = sin(((((_e37.x * 0.85f) + (_e41.y * 0.52f)) * 72f) + (_e52 * 2.5f)));
    let _e60 = diag;
    scratchGroove = (smoothstep(0.65f, 1f, _e60) * 0.0038f);
    let _e66 = roughDisp;
    let _e68 = scratchGroove;
    zFront = ((0.082f + _e66) - _e68);
    let _e71 = p_27;
    let _e81 = sdBox((_e71 - vec3<f32>(0f, 1.02f, 0.024f)), vec3<f32>(1.015f, 1.02f, 0.058f));
    dSlab = _e81;
    let _e83 = dSlab;
    let _e84 = p_27;
    let _e86 = zFront;
    dSlab = max(_e83, (_e84.z - _e86));
    let _e89 = p_27;
    let _e91 = maskScratchHole(_e89.xy);
    dHole_1 = _e91;
    let _e93 = p_27;
    edgeBevel = ((_e93.z - 0.03f) * 0.35f);
    let _e100 = dHole_1;
    let _e101 = edgeBevel;
    dCut = -((_e100 + _e101));
    let _e105 = p_27;
    let _e108 = vnoise3_((_e105 * 18f));
    rimRough = ((_e108 - 0.5f) * 0.014f);
    let _e114 = dSlab;
    let _e115 = dCut;
    let _e116 = rimRough;
    return max(_e114, (_e115 + _e116));
}

fn sdLimeFinishCoat(p_28: vec3<f32>) -> f32 {
    var p_29: vec3<f32>;
    var dFinish_2: f32;
    var flake: vec3<f32>;
    var curlZ: f32;
    var crackEdge: f32;
    var cellId_1: f32;
    var plasterWave: f32;
    var zSheet: f32;
    var halfThick: f32 = 0.0125f;
    var slopeFactor: f32;
    var dShell: f32;
    var inPeelBand: f32;
    var splitGap: f32;
    var ragged: f32;
    var dEdge: f32;
    var dCoat: f32;
    var bXY: vec2<f32>;
    var dBoundXY: f32;

    p_29 = p_28;
    let _e13 = p_29;
    let _e15 = maskFinishHole(_e13.xy);
    dFinish_2 = _e15;
    let _e17 = p_29;
    let _e19 = dFinish_2;
    let _e20 = evalFlakePetal(_e17.xy, _e19);
    flake = _e20;
    let _e22 = flake;
    curlZ = _e22.x;
    let _e25 = flake;
    crackEdge = _e25.y;
    let _e28 = flake;
    cellId_1 = _e28.z;
    let _e31 = p_29;
    let _e39 = fbm2Fast(((_e31.xy * 2.4f) + vec2<f32>(5.2f, 1.9f)));
    plasterWave = ((_e39 - 0.5f) * 0.011f);
    let _e46 = plasterWave;
    let _e48 = curlZ;
    zSheet = ((0.098f + _e46) + _e48);
    let _e54 = curlZ;
    slopeFactor = (1f + (_e54 * 4.5f));
    let _e59 = p_29;
    let _e61 = zSheet;
    let _e64 = halfThick;
    let _e66 = slopeFactor;
    dShell = ((abs((_e59.z - _e61)) - _e64) / sqrt(_e66));
    let _e72 = dFinish_2;
    inPeelBand = smoothstep(0.24f, 0.02f, _e72);
    let _e76 = inPeelBand;
    let _e78 = crackEdge;
    splitGap = ((0.014f * _e76) - _e78);
    let _e81 = p_29;
    let _e85 = cellId_1;
    let _e90 = vnoise2_(((_e81.xy * 18f) + vec2((_e85 * 5f))));
    ragged = ((_e90 - 0.5f) * 0.018f);
    let _e96 = dFinish_2;
    let _e97 = ragged;
    dEdge = -((_e96 + _e97));
    let _e101 = dShell;
    let _e102 = dEdge;
    dCoat = max(_e101, _e102);
    let _e105 = dCoat;
    let _e106 = splitGap;
    dCoat = max(_e105, (_e106 * 0.55f));
    let _e110 = p_29;
    bXY = (abs((_e110.xy - vec2<f32>(0f, 1.02f))) - vec2<f32>(1.018f, 1.018f));
    let _e122 = bXY;
    let _e124 = bXY;
    dBoundXY = max(_e122.x, _e124.y);
    let _e128 = dCoat;
    let _e129 = dBoundXY;
    return max(_e128, _e129);
}

fn sdFallenDebris(p_30: vec3<f32>) -> f32 {
    var p_31: vec3<f32>;
    var d_3: f32 = 100000f;
    var q1_: vec3<f32>;
    var a1_: f32 = 0.45f;
    var curl1_: f32;
    var f1_: f32;
    var q2_: vec3<f32>;
    var a2_: f32 = -0.65f;
    var f2_: f32;
    var q3_: vec3<f32>;
    var f3_: f32;
    var q4_: vec3<f32>;
    var f4_: f32;
    var q5_: vec3<f32>;
    var f5_: f32;
    var q6_: vec3<f32>;
    var f6_: f32;

    p_31 = p_30;
    let _e13 = p_31;
    let _e17 = p_31;
    let _e22 = p_31;
    let _e27 = p_31;
    if ((((_e13.y > 0.12f) || (_e17.z < 0.08f)) || (_e22.z > 0.65f)) || (abs(_e27.x) > 1.05f)) {
        {
            return 0.25f;
        }
    }
    let _e36 = p_31;
    q1_ = (_e36 - vec3<f32>(-0.34f, 0.014f, 0.3f));
    let _e46 = q1_;
    let _e48 = a1_;
    let _e50 = a1_;
    let _e53 = a1_;
    let _e55 = a1_;
    let _e60 = q1_;
    let _e62 = (mat2x2<f32>(vec2<f32>(cos(_e48), -(sin(_e50))), vec2<f32>(sin(_e53), cos(_e55))) * _e60.xz);
    q1_.x = _e62.x;
    q1_.z = _e62.y;
    let _e68 = q1_;
    curl1_ = (0.012f * clamp(((_e68.x * 5f) + 0.5f), 0f, 1f));
    let _e79 = q1_;
    let _e81 = curl1_;
    let _e90 = sdRoundBox((_e79 - vec3<f32>(0f, _e81, 0f)), vec3<f32>(0.075f, 0.008f, 0.052f), 0.004f);
    f1_ = _e90;
    let _e92 = d_3;
    let _e93 = f1_;
    d_3 = min(_e92, _e93);
    let _e95 = p_31;
    q2_ = (_e95 - vec3<f32>(0.26f, 0.012f, 0.36f));
    let _e105 = q2_;
    let _e107 = a2_;
    let _e109 = a2_;
    let _e112 = a2_;
    let _e114 = a2_;
    let _e119 = q2_;
    let _e121 = (mat2x2<f32>(vec2<f32>(cos(_e107), -(sin(_e109))), vec2<f32>(sin(_e112), cos(_e114))) * _e119.xz);
    q2_.x = _e121.x;
    q2_.z = _e121.y;
    let _e126 = q2_;
    let _e132 = sdRoundBox(_e126, vec3<f32>(0.062f, 0.007f, 0.044f), 0.004f);
    f2_ = _e132;
    let _e134 = d_3;
    let _e135 = f2_;
    d_3 = min(_e134, _e135);
    let _e137 = p_31;
    q3_ = (_e137 - vec3<f32>(-0.08f, 0.022f, 0.26f));
    let _e145 = q3_;
    let _e151 = sdRoundBox(_e145, vec3<f32>(0.042f, 0.02f, 0.036f), 0.01f);
    let _e152 = q3_;
    let _e155 = vnoise3_((_e152 * 45f));
    f3_ = (_e151 + ((_e155 - 0.5f) * 0.008f));
    let _e162 = d_3;
    let _e163 = f3_;
    d_3 = min(_e162, _e163);
    let _e165 = p_31;
    q4_ = (_e165 - vec3<f32>(0.48f, 0.016f, 0.24f));
    let _e172 = q4_;
    let _e178 = sdRoundBox(_e172, vec3<f32>(0.032f, 0.015f, 0.028f), 0.008f);
    let _e179 = q4_;
    let _e182 = vnoise3_((_e179 * 50f));
    f4_ = (_e178 + ((_e182 - 0.5f) * 0.006f));
    let _e189 = d_3;
    let _e190 = f4_;
    d_3 = min(_e189, _e190);
    let _e192 = p_31;
    q5_ = (_e192 - vec3<f32>(-0.56f, 0.01f, 0.22f));
    let _e200 = q5_;
    let _e206 = sdRoundBox(_e200, vec3<f32>(0.045f, 0.006f, 0.032f), 0.003f);
    f5_ = _e206;
    let _e208 = d_3;
    let _e209 = f5_;
    d_3 = min(_e208, _e209);
    let _e211 = p_31;
    q6_ = (_e211 - vec3<f32>(0.08f, 0.014f, 0.42f));
    let _e218 = q6_;
    let _e224 = sdRoundBox(_e218, vec3<f32>(0.026f, 0.012f, 0.022f), 0.006f);
    let _e225 = q6_;
    let _e228 = vnoise3_((_e225 * 55f));
    f6_ = (_e224 + ((_e228 - 0.5f) * 0.005f));
    let _e235 = d_3;
    let _e236 = f6_;
    d_3 = min(_e235, _e236);
    let _e238 = d_3;
    let _e239 = p_31;
    return max(_e238, -(_e239.y));
}

fn mapHero(p_32: vec3<f32>) -> f32 {
    var p_33: vec3<f32>;
    var dBound: f32;
    var dBack_1: f32;
    var lathNail: vec2<f32>;
    var dKeys: f32;
    var dScratch: f32;
    var dLime: f32;
    var dDebris: f32;
    var d_4: f32;

    p_33 = p_32;
    let _e13 = p_33;
    let _e23 = sdBox((_e13 - vec3<f32>(0f, 1.02f, 0.06f)), vec3<f32>(1.16f, 1.06f, 0.62f));
    dBound = _e23;
    let _e25 = dBound;
    if (_e25 > 0.08f) {
        let _e28 = dBound;
        return _e28;
    }
    let _e29 = p_33;
    let _e30 = sdBackAndStuds(_e29);
    dBack_1 = _e30;
    let _e32 = p_33;
    let _e33 = sdLathAndNails(_e32);
    lathNail = _e33;
    let _e35 = p_33;
    let _e36 = sdMortarKeys(_e35);
    dKeys = _e36;
    let _e38 = p_33;
    let _e39 = sdScratchCoat(_e38);
    dScratch = _e39;
    let _e41 = p_33;
    let _e42 = sdLimeFinishCoat(_e41);
    dLime = _e42;
    let _e44 = p_33;
    let _e45 = sdFallenDebris(_e44);
    dDebris = _e45;
    let _e47 = dBack_1;
    let _e48 = lathNail;
    let _e50 = lathNail;
    d_4 = min(_e47, min(_e48.x, _e50.y));
    let _e55 = d_4;
    let _e56 = dKeys;
    d_4 = min(_e55, _e56);
    let _e58 = d_4;
    let _e59 = dScratch;
    d_4 = min(_e58, _e59);
    let _e61 = d_4;
    let _e62 = dLime;
    d_4 = min(_e61, _e62);
    let _e64 = d_4;
    let _e65 = dDebris;
    d_4 = min(_e64, _e65);
    let _e67 = d_4;
    return _e67;
}

fn map(p_34: vec3<f32>) -> f32 {
    var p_35: vec3<f32>;
    var dBench: f32;
    var dHero: f32;

    p_35 = p_34;
    let _e13 = p_35;
    dBench = _e13.y;
    let _e16 = p_35;
    let _e17 = mapHero(_e16);
    dHero = _e17;
    let _e19 = dBench;
    let _e20 = dHero;
    return min(_e19, _e20);
}

fn evalHeroMat(p_36: vec3<f32>) -> i32 {
    var p_37: vec3<f32>;
    var dBack_2: f32;
    var lathNail_1: vec2<f32>;
    var dKeys_1: f32;
    var dScratch_1: f32;
    var dLime_1: f32;
    var dDebris_1: f32;
    var matId: i32 = 6i;
    var dMin: f32;
    var local: i32;

    p_37 = p_36;
    let _e13 = p_37;
    let _e14 = sdBackAndStuds(_e13);
    dBack_2 = _e14;
    let _e16 = p_37;
    let _e17 = sdLathAndNails(_e16);
    lathNail_1 = _e17;
    let _e19 = p_37;
    let _e20 = sdMortarKeys(_e19);
    dKeys_1 = _e20;
    let _e22 = p_37;
    let _e23 = sdScratchCoat(_e22);
    dScratch_1 = _e23;
    let _e25 = p_37;
    let _e26 = sdLimeFinishCoat(_e25);
    dLime_1 = _e26;
    let _e28 = p_37;
    let _e29 = sdFallenDebris(_e28);
    dDebris_1 = _e29;
    let _e33 = dBack_2;
    dMin = _e33;
    let _e35 = lathNail_1;
    let _e37 = dMin;
    if (_e35.x < _e37) {
        {
            let _e39 = lathNail_1;
            dMin = _e39.x;
            matId = 3i;
        }
    }
    let _e42 = lathNail_1;
    let _e44 = dMin;
    if (_e42.y < _e44) {
        {
            let _e46 = lathNail_1;
            dMin = _e46.y;
            matId = 5i;
        }
    }
    let _e49 = dKeys_1;
    let _e50 = dMin;
    if (_e49 < _e50) {
        {
            let _e52 = dKeys_1;
            dMin = _e52;
            matId = 4i;
        }
    }
    let _e54 = dScratch_1;
    let _e55 = dMin;
    if (_e54 < _e55) {
        {
            let _e57 = dScratch_1;
            dMin = _e57;
            matId = 2i;
        }
    }
    let _e59 = dLime_1;
    let _e60 = dMin;
    if (_e59 < _e60) {
        {
            let _e62 = dLime_1;
            dMin = _e62;
            matId = 1i;
        }
    }
    let _e64 = dDebris_1;
    let _e65 = dMin;
    if (_e64 < _e65) {
        {
            let _e67 = p_37;
            let _e71 = p_37;
            let _e76 = p_37;
            let _e80 = p_37;
            if ((_e67.y < 0.016f) && ((_e71.x < -0.18f) || ((_e76.x > 0.16f) && (_e80.x < 0.38f)))) {
                local = 1i;
            } else {
                local = 2i;
            }
            let _e90 = local;
            matId = _e90;
        }
    }
    let _e91 = matId;
    return _e91;
}

fn calcNormal(p_38: vec3<f32>) -> vec3<f32> {
    var p_39: vec3<f32>;
    var e: f32 = 0.0012f;
    var k_2: vec2<f32> = vec2<f32>(1f, -1f);

    p_39 = p_38;
    let _e20 = k_2;
    let _e22 = p_39;
    let _e23 = k_2;
    let _e25 = e;
    let _e28 = map((_e22 + (_e23.xyy * _e25)));
    let _e30 = k_2;
    let _e32 = p_39;
    let _e33 = k_2;
    let _e35 = e;
    let _e38 = map((_e32 + (_e33.yyx * _e35)));
    let _e41 = k_2;
    let _e43 = p_39;
    let _e44 = k_2;
    let _e46 = e;
    let _e49 = map((_e43 + (_e44.yxy * _e46)));
    let _e52 = k_2;
    let _e54 = p_39;
    let _e55 = k_2;
    let _e57 = e;
    let _e60 = map((_e54 + (_e55.xxx * _e57)));
    return normalize(((((_e20.xyy * _e28) + (_e30.yyx * _e38)) + (_e41.yxy * _e49)) + (_e52.xxx * _e60)));
}

fn softShadow(ro: vec3<f32>, rd: vec3<f32>, tMax: f32, k_3: f32) -> f32 {
    var ro_1: vec3<f32>;
    var rd_1: vec3<f32>;
    var tMax_1: f32;
    var k_4: f32;
    var res: f32 = 1f;
    var t: f32 = 0.025f;
    var i_5: i32 = 0i;
    var h_3: f32;

    ro_1 = ro;
    rd_1 = rd;
    tMax_1 = tMax;
    k_4 = k_3;
    loop {
        let _e25 = i_5;
        if !((_e25 < 64i)) {
            break;
        }
        {
            let _e32 = ro_1;
            let _e33 = rd_1;
            let _e34 = t;
            let _e37 = mapHero((_e32 + (_e33 * _e34)));
            h_3 = _e37;
            let _e39 = res;
            let _e40 = k_4;
            let _e41 = h_3;
            let _e43 = t;
            res = min(_e39, ((_e40 * _e41) / _e43));
            let _e46 = res;
            let _e49 = t;
            let _e50 = tMax_1;
            if ((_e46 < 0.004f) || (_e49 > _e50)) {
                break;
            }
            let _e53 = t;
            let _e54 = h_3;
            t = (_e53 + max(_e54, 0.015f));
        }
        continuing {
            let _e29 = i_5;
            i_5 = (_e29 + 1i);
        }
    }
    let _e58 = res;
    return clamp(_e58, 0f, 1f);
}

fn calcAO(p_40: vec3<f32>, n_1: vec3<f32>) -> f32 {
    var p_41: vec3<f32>;
    var n_2: vec3<f32>;
    var occ: f32 = 0f;
    var sca: f32 = 1f;
    var i_6: i32 = 1i;
    var h_4: f32;
    var d_5: f32;

    p_41 = p_40;
    n_2 = n_1;
    loop {
        let _e21 = i_6;
        if !((_e21 <= 5i)) {
            break;
        }
        {
            let _e29 = i_6;
            let _e32 = i_6;
            h_4 = ((((0.018f * f32(_e29)) * f32(_e32)) * 0.45f) + 0.012f);
            let _e40 = p_41;
            let _e41 = n_2;
            let _e42 = h_4;
            let _e45 = map((_e40 + (_e41 * _e42)));
            d_5 = _e45;
            let _e47 = occ;
            let _e48 = h_4;
            let _e49 = d_5;
            let _e51 = sca;
            occ = (_e47 + ((_e48 - _e49) * _e51));
            let _e54 = sca;
            sca = (_e54 * 0.68f);
        }
        continuing {
            let _e25 = i_6;
            i_6 = (_e25 + 1i);
        }
    }
    let _e59 = occ;
    return clamp((1f - (2.35f * _e59)), 0.18f, 1f);
}

fn horsehairMask(uv: vec2<f32>) -> f32 {
    var uv_1: vec2<f32>;
    var best: f32 = 0f;
    var layer: i32 = 0i;
    var local_1: f32;
    var scale: f32;
    var p_42: vec2<f32>;
    var i_7: vec2<f32>;
    var f_3: vec2<f32>;
    var h_5: f32;
    var ang: f32;
    var cs: vec2<f32>;
    var q_2: vec2<f32>;
    var curve: f32;
    var halfLen: f32;
    var dSeg: f32;
    var strand: f32;

    uv_1 = uv;
    loop {
        let _e17 = layer;
        if !((_e17 < 2i)) {
            break;
        }
        {
            let _e24 = layer;
            if (_e24 == 0i) {
                local_1 = 26f;
            } else {
                local_1 = 42f;
            }
            let _e30 = local_1;
            scale = _e30;
            let _e32 = uv_1;
            let _e33 = scale;
            let _e35 = layer;
            let _e39 = layer;
            p_42 = ((_e32 * _e33) + vec2<f32>((f32(_e35) * 19.3f), (f32(_e39) * 7.1f)));
            let _e46 = p_42;
            i_7 = floor(_e46);
            let _e49 = p_42;
            f_3 = (fract(_e49) - vec2(0.5f));
            let _e55 = i_7;
            let _e60 = hash12_((_e55 + vec2<f32>(3.1f, 9.7f)));
            h_5 = _e60;
            let _e62 = h_5;
            if (_e62 > 0.42f) {
                {
                    let _e65 = h_5;
                    ang = (_e65 * 6.28318f);
                    let _e69 = ang;
                    let _e71 = ang;
                    cs = vec2<f32>(cos(_e69), sin(_e71));
                    let _e75 = cs;
                    let _e77 = f_3;
                    let _e80 = cs;
                    let _e82 = f_3;
                    let _e86 = cs;
                    let _e89 = f_3;
                    let _e92 = cs;
                    let _e94 = f_3;
                    q_2 = vec2<f32>(((_e75.x * _e77.x) + (_e80.y * _e82.y)), ((-(_e86.y) * _e89.x) + (_e92.x * _e94.y)));
                    let _e100 = i_7;
                    let _e105 = hash12_((_e100 + vec2<f32>(17.4f, 2.3f)));
                    curve = ((_e105 - 0.5f) * 0.55f);
                    let _e112 = q_2;
                    let _e114 = curve;
                    let _e115 = q_2;
                    let _e118 = q_2;
                    q_2.y = (_e112.y + (((_e114 * _e115.x) * _e118.x) * 2.8f));
                    let _e126 = i_7;
                    let _e131 = hash12_((_e126 + vec2<f32>(5.5f, 11.2f)));
                    halfLen = (0.22f + (0.2f * _e131));
                    let _e135 = q_2;
                    let _e138 = halfLen;
                    let _e142 = q_2;
                    dSeg = length(vec2<f32>(max((abs(_e135.x) - _e138), 0f), _e142.y));
                    let _e149 = dSeg;
                    strand = smoothstep(0.032f, 0.008f, _e149);
                    let _e152 = best;
                    let _e153 = strand;
                    best = max(_e152, _e153);
                }
            }
        }
        continuing {
            let _e21 = layer;
            layer = (_e21 + 1i);
        }
    }
    let _e155 = best;
    return _e155;
}

fn microHeight(p_43: vec3<f32>, matId_1: i32, isBench: bool) -> f32 {
    var p_44: vec3<f32>;
    var matId_2: i32;
    var isBench_1: bool;
    var chalk: f32;
    var vor_1: vec2<f32>;
    var crack: f32;
    var sand: f32;
    var grit: f32;
    var hair: f32;
    var grain_1: f32;
    var splinters: f32;

    p_44 = p_43;
    matId_2 = matId_1;
    isBench_1 = isBench;
    let _e17 = isBench_1;
    if _e17 {
        {
            let _e18 = p_44;
            let _e22 = fbm2_((_e18.xz * 7.5f));
            let _e25 = p_44;
            let _e29 = vnoise2_((_e25.xz * 38f));
            return ((_e22 * 0.003f) + (_e29 * 0.0012f));
        }
    }
    let _e33 = matId_2;
    if (_e33 == 1i) {
        {
            let _e36 = p_44;
            let _e40 = fbm2_((_e36.xy * 18f));
            let _e43 = p_44;
            let _e47 = vnoise2_((_e43.xy * 75f));
            chalk = ((_e40 * 0.0022f) + (_e47 * 0.0009f));
            let _e52 = p_44;
            let _e60 = voronoiEdge(((_e52.xy * 11f) + vec2<f32>(4.1f, 2.7f)));
            vor_1 = _e60;
            let _e64 = vor_1;
            crack = (smoothstep(0.035f, 0f, _e64.x) * 0.0045f);
            let _e70 = chalk;
            let _e71 = crack;
            return (_e70 - _e71);
        }
    }
    let _e73 = matId_2;
    if (_e73 == 2i) {
        {
            let _e76 = p_44;
            let _e80 = vnoise2_((_e76.xy * 85f));
            let _e83 = p_44;
            let _e87 = vnoise2_((_e83.xy * 180f));
            sand = ((_e80 * 0.0042f) + (_e87 * 0.0022f));
            let _e92 = p_44;
            let _e96 = fbm2_((_e92.xy * 26f));
            grit = (_e96 * 0.0048f);
            let _e100 = p_44;
            let _e102 = horsehairMask(_e100.xy);
            hair = (_e102 * 0.0024f);
            let _e106 = sand;
            let _e107 = grit;
            let _e109 = hair;
            return ((_e106 + _e107) + _e109);
        }
    }
    let _e111 = matId_2;
    if (_e111 == 3i) {
        {
            let _e114 = p_44;
            let _e118 = p_44;
            let _e123 = fbm2_(vec2<f32>((_e114.x * 8f), (_e118.y * 85f)));
            grain_1 = (_e123 * 0.0055f);
            let _e127 = p_44;
            let _e131 = p_44;
            let _e136 = vnoise2_(vec2<f32>((_e127.x * 22f), (_e131.y * 190f)));
            splinters = (_e136 * 0.0022f);
            let _e140 = grain_1;
            let _e141 = splinters;
            return (_e140 + _e141);
        }
    }
    let _e143 = matId_2;
    if (_e143 == 4i) {
        {
            let _e146 = p_44;
            let _e150 = fbm2_((_e146.xy * 36f));
            let _e153 = p_44;
            let _e157 = vnoise2_((_e153.xy * 95f));
            return ((_e150 * 0.005f) + (_e157 * 0.0025f));
        }
    }
    let _e161 = matId_2;
    if (_e161 == 5i) {
        {
            let _e164 = p_44;
            let _e168 = vnoise2_((_e164.xy * 110f));
            return (_e168 * 0.0025f);
        }
    }
    let _e171 = p_44;
    let _e175 = p_44;
    let _e180 = fbm2_(vec2<f32>((_e171.x * 45f), (_e175.y * 9f)));
    return (_e180 * 0.004f);
}

fn perturbNormal(p_45: vec3<f32>, N: vec3<f32>, matId_3: i32, isBench_2: bool) -> vec3<f32> {
    var p_46: vec3<f32>;
    var N_1: vec3<f32>;
    var matId_4: i32;
    var isBench_3: bool;
    var e_1: f32 = 0.0022f;
    var h0_: f32;
    var local_2: vec3<f32>;
    var t_1: vec3<f32>;
    var b_7: vec3<f32>;
    var ht: f32;
    var hb: f32;
    var g_2: vec3<f32>;

    p_46 = p_45;
    N_1 = N;
    matId_4 = matId_3;
    isBench_3 = isBench_2;
    let _e21 = p_46;
    let _e22 = matId_4;
    let _e23 = isBench_3;
    let _e24 = microHeight(_e21, _e22, _e23);
    h0_ = _e24;
    let _e26 = N_1;
    if (abs(_e26.y) < 0.9f) {
        let _e31 = N_1;
        local_2 = cross(_e31, vec3<f32>(0f, 1f, 0f));
    } else {
        let _e37 = N_1;
        local_2 = cross(_e37, vec3<f32>(1f, 0f, 0f));
    }
    let _e44 = local_2;
    t_1 = normalize(_e44);
    let _e47 = N_1;
    let _e48 = t_1;
    b_7 = cross(_e47, _e48);
    let _e51 = p_46;
    let _e52 = t_1;
    let _e53 = e_1;
    let _e56 = matId_4;
    let _e57 = isBench_3;
    let _e58 = microHeight((_e51 + (_e52 * _e53)), _e56, _e57);
    ht = _e58;
    let _e60 = p_46;
    let _e61 = b_7;
    let _e62 = e_1;
    let _e65 = matId_4;
    let _e66 = isBench_3;
    let _e67 = microHeight((_e60 + (_e61 * _e62)), _e65, _e66);
    hb = _e67;
    let _e69 = ht;
    let _e70 = h0_;
    let _e72 = e_1;
    let _e74 = t_1;
    let _e76 = hb;
    let _e77 = h0_;
    let _e79 = e_1;
    let _e81 = b_7;
    g_2 = ((((_e69 - _e70) / _e72) * _e74) + (((_e76 - _e77) / _e79) * _e81));
    let _e85 = N_1;
    let _e86 = g_2;
    return normalize((_e85 - (_e86 * 0.42f)));
}

fn studioSky(rd_2: vec3<f32>) -> vec3<f32> {
    var rd_3: vec3<f32>;
    var up: f32;
    var baseSky: vec3<f32>;
    var topBox: f32;
    var local_3: vec3<f32>;
    var topCol: vec3<f32>;
    var keyDir: vec3<f32> = vec3<f32>(-0.61984503f, 0.55986005f, 0.54986256f);
    var keyBox: f32;
    var local_4: vec3<f32>;
    var keyCol: vec3<f32>;
    var fillDir: vec3<f32> = vec3<f32>(0.74014807f, 0.34006804f, 0.58011603f);
    var fillBox: f32;
    var local_5: vec3<f32>;
    var fillCol: vec3<f32>;
    var negFlagR: f32;
    var negFlagL: f32;
    var negMask: f32;
    var col: vec3<f32>;

    rd_3 = rd_2;
    let _e13 = rd_3;
    up = clamp(((_e13.y * 0.5f) + 0.5f), 0f, 1f);
    let _e31 = up;
    baseSky = mix(vec3<f32>(0.11f, 0.11f, 0.12f), vec3<f32>(0.24f, 0.25f, 0.27f), vec3(pow(_e31, 0.8f)));
    let _e37 = u.light_mode;
    if (_e37 == 1i) {
        {
            let _e40 = baseSky;
            baseSky = vec3(dot(_e40, vec3<f32>(0.299f, 0.587f, 0.114f)));
        }
    }
    let _e49 = rd_3;
    let _e54 = rd_3;
    topBox = (smoothstep(0.62f, 0.92f, _e49.y) * smoothstep(0.55f, 0.15f, abs(_e54.x)));
    let _e60 = u.light_mode;
    if (_e60 == 1i) {
        local_3 = vec3(0.95f);
    } else {
        local_3 = vec3<f32>(0.98f, 0.96f, 0.93f);
    }
    let _e70 = local_3;
    topCol = _e70;
    let _e83 = u.light_mode;
    if (_e83 == 2i) {
        keyDir = vec3<f32>(-0.92277247f, 0.24072325f, 0.30090407f);
    }
    let _e96 = u.light_mode;
    if (_e96 == 3i) {
        keyDir = vec3<f32>(0.55129707f, 0.48113197f, -0.68160367f);
    }
    let _e111 = rd_3;
    let _e112 = keyDir;
    keyBox = smoothstep(0.76f, 0.95f, dot(_e111, _e112));
    let _e116 = u.light_mode;
    if (_e116 == 1i) {
        local_4 = vec3(1.15f);
    } else {
        local_4 = vec3<f32>(1.22f, 1.13f, 1f);
    }
    let _e126 = local_4;
    keyCol = _e126;
    let _e140 = rd_3;
    let _e141 = fillDir;
    fillBox = smoothstep(0.65f, 0.9f, dot(_e140, _e141));
    let _e145 = u.light_mode;
    if (_e145 == 1i) {
        local_5 = vec3(0.55f);
    } else {
        local_5 = vec3<f32>(0.5f, 0.56f, 0.65f);
    }
    let _e155 = local_5;
    fillCol = _e155;
    let _e159 = rd_3;
    negFlagR = smoothstep(0.72f, 0.92f, dot(_e159, vec3<f32>(0.8833632f, -0.08030574f, -0.46175805f)));
    let _e176 = rd_3;
    negFlagL = smoothstep(0.76f, 0.94f, dot(_e176, vec3<f32>(-0.8210681f, -0.15019539f, -0.5507164f)));
    let _e194 = negFlagR;
    let _e195 = negFlagL;
    negMask = (1f - (0.65f * max(_e194, _e195)));
    let _e200 = baseSky;
    let _e201 = negMask;
    col = (_e200 * _e201);
    let _e204 = col;
    let _e205 = topBox;
    let _e206 = topCol;
    col = (_e204 + ((_e205 * _e206) * 0.45f));
    let _e211 = col;
    let _e212 = keyBox;
    let _e213 = keyCol;
    col = (_e211 + ((_e212 * _e213) * 0.85f));
    let _e218 = col;
    let _e219 = fillBox;
    let _e220 = fillCol;
    col = (_e218 + ((_e219 * _e220) * 0.4f));
    let _e225 = col;
    return _e225;
}

fn D_GGX(NoH: f32, rough: f32) -> f32 {
    var NoH_1: f32;
    var rough_1: f32;
    var a_4: f32;
    var a2_1: f32;
    var d_6: f32;

    NoH_1 = NoH;
    rough_1 = rough;
    let _e15 = rough_1;
    let _e16 = rough_1;
    a_4 = (_e15 * _e16);
    let _e19 = a_4;
    let _e20 = a_4;
    a2_1 = (_e19 * _e20);
    let _e23 = NoH_1;
    let _e24 = NoH_1;
    let _e26 = a2_1;
    d_6 = (((_e23 * _e24) * (_e26 - 1f)) + 1f);
    let _e33 = a2_1;
    let _e35 = d_6;
    let _e37 = d_6;
    return (_e33 / max(((3.1415927f * _e35) * _e37), 0.0001f));
}

fn G_Smith(NoV: f32, NoL: f32, rough_2: f32) -> f32 {
    var NoV_1: f32;
    var NoL_1: f32;
    var rough_3: f32;
    var k_5: f32;
    var gv: f32;
    var gl: f32;

    NoV_1 = NoV;
    NoL_1 = NoL;
    rough_3 = rough_2;
    let _e17 = rough_3;
    k_5 = (_e17 + 1f);
    let _e21 = k_5;
    let _e22 = k_5;
    k_5 = ((_e21 * _e22) * 0.125f);
    let _e26 = NoV_1;
    let _e27 = NoV_1;
    let _e29 = k_5;
    let _e32 = k_5;
    gv = (_e26 / ((_e27 * (1f - _e29)) + _e32));
    let _e36 = NoL_1;
    let _e37 = NoL_1;
    let _e39 = k_5;
    let _e42 = k_5;
    gl = (_e36 / ((_e37 * (1f - _e39)) + _e42));
    let _e46 = gv;
    let _e47 = gl;
    return (_e46 * _e47);
}

fn F_Schlick(VoH: f32, F0_: vec3<f32>) -> vec3<f32> {
    var VoH_1: f32;
    var F0_1: vec3<f32>;

    VoH_1 = VoH;
    F0_1 = F0_;
    let _e15 = F0_1;
    let _e17 = F0_1;
    let _e21 = VoH_1;
    return (_e15 + ((vec3(1f) - _e17) * pow(clamp((1f - _e21), 0f, 1f), 5f)));
}

fn shadePBR(p_47: vec3<f32>, N_2: vec3<f32>, V: vec3<f32>, albedo: vec3<f32>, rough_4: f32, metallic: f32, ao: f32) -> vec3<f32> {
    var p_48: vec3<f32>;
    var N_3: vec3<f32>;
    var V_1: vec3<f32>;
    var albedo_1: vec3<f32>;
    var rough_5: f32;
    var metallic_1: f32;
    var ao_1: f32;
    var F0_2: vec3<f32>;
    var NoV_2: f32;
    var L1_: vec3<f32>;
    var L2_: vec3<f32>;
    var L3_: vec3<f32>;
    var C1_: vec3<f32>;
    var C2_: vec3<f32>;
    var C3_: vec3<f32>;
    var Lo: vec3<f32> = vec3(0f);
    var NoL_2: f32;
    var local_6: f32;
    var sh: f32;
    var H: vec3<f32>;
    var NoH_2: f32;
    var VoH_2: f32;
    var F: vec3<f32>;
    var D: f32;
    var G: f32;
    var spec: vec3<f32>;
    var kD: vec3<f32>;
    var NoL_3: f32;
    var sh_1: f32;
    var H_1: vec3<f32>;
    var NoH_3: f32;
    var VoH_3: f32;
    var F_1: vec3<f32>;
    var D_1: f32;
    var G_1: f32;
    var spec_1: vec3<f32>;
    var kD_1: vec3<f32>;
    var NoL_4: f32;
    var H_2: vec3<f32>;
    var NoH_4: f32;
    var VoH_4: f32;
    var F_2: vec3<f32>;
    var D_2: f32;
    var G_2: f32;
    var spec_2: vec3<f32>;
    var kD_2: vec3<f32>;
    var R: vec3<f32>;
    var envDiff: vec3<f32>;
    var envSpec: vec3<f32>;
    var Fenv: vec3<f32>;
    var kDenv: vec3<f32>;
    var ambient: vec3<f32>;
    var local_7: vec3<f32>;

    p_48 = p_47;
    N_3 = N_2;
    V_1 = V;
    albedo_1 = albedo;
    rough_5 = rough_4;
    metallic_1 = metallic;
    ao_1 = ao;
    let _e27 = albedo_1;
    let _e28 = metallic_1;
    F0_2 = mix(vec3(0.035f), _e27, vec3(_e28));
    let _e32 = N_3;
    let _e33 = V_1;
    NoV_2 = max(dot(_e32, _e33), 0.001f);
    let _e44 = u.light_mode;
    if (_e44 == 1i) {
        {
            L1_ = vec3<f32>(-0.5805518f, 0.5605328f, 0.59056133f);
            L2_ = vec3<f32>(0.7214082f, 0.3607041f, 0.59115386f);
            L3_ = vec3<f32>(0.321466f, 0.6228404f, -0.7132527f);
            C1_ = vec3(2.45f);
            C2_ = vec3(0.72f);
            C3_ = vec3(0.68f);
        }
    } else {
        let _e82 = u.light_mode;
        if (_e82 == 2i) {
            {
                L1_ = vec3<f32>(-0.92277247f, 0.24072325f, 0.30090407f);
                L2_ = vec3<f32>(0.68040836f, 0.4202522f, 0.60036033f);
                L3_ = vec3<f32>(0.2498751f, 0.67966026f, -0.6896553f);
                C1_ = vec3<f32>(3.15f, 2.88f, 2.52f);
                C2_ = vec3<f32>(0.46f, 0.52f, 0.62f);
                C3_ = vec3<f32>(0.55f, 0.58f, 0.64f);
            }
        } else {
            let _e126 = u.light_mode;
            if (_e126 == 3i) {
                {
                    L1_ = vec3<f32>(0.519896f, 0.459908f, -0.719856f);
                    L2_ = vec3<f32>(-0.56199867f, 0.48171312f, 0.67239124f);
                    L3_ = vec3<f32>(0.47875684f, 0.31917122f, 0.8178763f);
                    C1_ = vec3<f32>(2.85f, 2.65f, 2.38f);
                    C2_ = vec3<f32>(0.95f, 0.98f, 1.05f);
                    C3_ = vec3<f32>(0.68f, 0.64f, 0.58f);
                }
            } else {
                {
                    L1_ = vec3<f32>(-0.5805518f, 0.5605328f, 0.59056133f);
                    L2_ = vec3<f32>(0.73922426f, 0.35962263f, 0.56940246f);
                    L3_ = vec3<f32>(0.3514439f, 0.5823927f, -0.73301154f);
                    C1_ = vec3<f32>(2.65f, 2.48f, 2.24f);
                    C2_ = vec3<f32>(0.66f, 0.74f, 0.86f);
                    C3_ = vec3<f32>(0.74f, 0.7f, 0.64f);
                }
            }
        }
    }
    {
        let _e214 = N_3;
        let _e215 = L1_;
        NoL_2 = max(dot(_e214, _e215), 0f);
        let _e220 = NoL_2;
        if (_e220 > 0f) {
            {
                let _e223 = p_48;
                let _e224 = N_3;
                let _e228 = L1_;
                let _e230 = u.light_mode;
                if (_e230 == 2i) {
                    local_6 = 14f;
                } else {
                    local_6 = 10f;
                }
                let _e236 = local_6;
                let _e237 = softShadow((_e223 + (_e224 * 0.014f)), _e228, 4.5f, _e236);
                sh = _e237;
                let _e239 = V_1;
                let _e240 = L1_;
                H = normalize((_e239 + _e240));
                let _e244 = N_3;
                let _e245 = H;
                NoH_2 = max(dot(_e244, _e245), 0f);
                let _e250 = V_1;
                let _e251 = H;
                VoH_2 = max(dot(_e250, _e251), 0f);
                let _e256 = VoH_2;
                let _e257 = F0_2;
                let _e258 = F_Schlick(_e256, _e257);
                F = _e258;
                let _e260 = NoH_2;
                let _e261 = rough_5;
                let _e262 = D_GGX(_e260, _e261);
                D = _e262;
                let _e264 = NoV_2;
                let _e265 = NoL_2;
                let _e266 = rough_5;
                let _e267 = G_Smith(_e264, _e265, _e266);
                G = _e267;
                let _e269 = D;
                let _e270 = G;
                let _e272 = F;
                let _e275 = NoV_2;
                let _e277 = NoL_2;
                spec = (((_e269 * _e270) * _e272) / vec3(max(((4f * _e275) * _e277), 0.001f)));
                let _e285 = F;
                let _e289 = metallic_1;
                kD = ((vec3(1f) - _e285) * (1f - _e289));
                let _e293 = Lo;
                let _e294 = kD;
                let _e295 = albedo_1;
                let _e300 = spec;
                let _e302 = C1_;
                let _e304 = NoL_2;
                let _e306 = sh;
                Lo = (_e293 + ((((((_e294 * _e295) / vec3(3.1415927f)) + _e300) * _e302) * _e304) * _e306));
            }
        }
    }
    {
        let _e309 = N_3;
        let _e310 = L2_;
        NoL_3 = max(dot(_e309, _e310), 0f);
        let _e315 = NoL_3;
        if (_e315 > 0f) {
            {
                let _e318 = p_48;
                let _e319 = N_3;
                let _e323 = L2_;
                let _e326 = softShadow((_e318 + (_e319 * 0.014f)), _e323, 3.2f, 6f);
                sh_1 = _e326;
                let _e328 = V_1;
                let _e329 = L2_;
                H_1 = normalize((_e328 + _e329));
                let _e333 = N_3;
                let _e334 = H_1;
                NoH_3 = max(dot(_e333, _e334), 0f);
                let _e339 = V_1;
                let _e340 = H_1;
                VoH_3 = max(dot(_e339, _e340), 0f);
                let _e345 = VoH_3;
                let _e346 = F0_2;
                let _e347 = F_Schlick(_e345, _e346);
                F_1 = _e347;
                let _e349 = NoH_3;
                let _e350 = rough_5;
                let _e351 = D_GGX(_e349, _e350);
                D_1 = _e351;
                let _e353 = NoV_2;
                let _e354 = NoL_3;
                let _e355 = rough_5;
                let _e356 = G_Smith(_e353, _e354, _e355);
                G_1 = _e356;
                let _e358 = D_1;
                let _e359 = G_1;
                let _e361 = F_1;
                let _e364 = NoV_2;
                let _e366 = NoL_3;
                spec_1 = (((_e358 * _e359) * _e361) / vec3(max(((4f * _e364) * _e366), 0.001f)));
                let _e374 = F_1;
                let _e378 = metallic_1;
                kD_1 = ((vec3(1f) - _e374) * (1f - _e378));
                let _e382 = Lo;
                let _e383 = kD_1;
                let _e384 = albedo_1;
                let _e389 = spec_1;
                let _e391 = C2_;
                let _e393 = NoL_3;
                let _e397 = sh_1;
                Lo = (_e382 + ((((((_e383 * _e384) / vec3(3.1415927f)) + _e389) * _e391) * _e393) * mix(0.35f, 1f, _e397)));
            }
        }
    }
    {
        let _e401 = N_3;
        let _e402 = L3_;
        NoL_4 = max(dot(_e401, _e402), 0f);
        let _e407 = NoL_4;
        if (_e407 > 0f) {
            {
                let _e410 = V_1;
                let _e411 = L3_;
                H_2 = normalize((_e410 + _e411));
                let _e415 = N_3;
                let _e416 = H_2;
                NoH_4 = max(dot(_e415, _e416), 0f);
                let _e421 = V_1;
                let _e422 = H_2;
                VoH_4 = max(dot(_e421, _e422), 0f);
                let _e427 = VoH_4;
                let _e428 = F0_2;
                let _e429 = F_Schlick(_e427, _e428);
                F_2 = _e429;
                let _e431 = NoH_4;
                let _e432 = rough_5;
                let _e433 = D_GGX(_e431, _e432);
                D_2 = _e433;
                let _e435 = NoV_2;
                let _e436 = NoL_4;
                let _e437 = rough_5;
                let _e438 = G_Smith(_e435, _e436, _e437);
                G_2 = _e438;
                let _e440 = D_2;
                let _e441 = G_2;
                let _e443 = F_2;
                let _e446 = NoV_2;
                let _e448 = NoL_4;
                spec_2 = (((_e440 * _e441) * _e443) / vec3(max(((4f * _e446) * _e448), 0.001f)));
                let _e456 = F_2;
                let _e460 = metallic_1;
                kD_2 = ((vec3(1f) - _e456) * (1f - _e460));
                let _e464 = Lo;
                let _e465 = kD_2;
                let _e466 = albedo_1;
                let _e471 = spec_2;
                let _e473 = C3_;
                let _e475 = NoL_4;
                let _e479 = ao_1;
                Lo = (_e464 + ((((((_e465 * _e466) / vec3(3.1415927f)) + _e471) * _e473) * _e475) * (0.45f + (0.55f * _e479))));
            }
        }
    }
    let _e484 = V_1;
    let _e486 = N_3;
    R = reflect(-(_e484), _e486);
    let _e489 = N_3;
    let _e490 = studioSky(_e489);
    let _e497 = studioSky(vec3<f32>(0f, 1f, 0f));
    envDiff = ((_e490 * 0.55f) + (_e497 * 0.25f));
    let _e502 = R;
    let _e503 = studioSky(_e502);
    envSpec = _e503;
    let _e505 = NoV_2;
    let _e506 = F0_2;
    let _e507 = F_Schlick(_e505, _e506);
    Fenv = _e507;
    let _e510 = Fenv;
    let _e514 = metallic_1;
    kDenv = ((vec3(1f) - _e510) * (1f - _e514));
    let _e518 = kDenv;
    let _e519 = albedo_1;
    let _e521 = envDiff;
    let _e525 = Fenv;
    let _e526 = envSpec;
    let _e529 = rough_5;
    let _e537 = ao_1;
    ambient = (((((_e518 * _e519) * _e521) * 1.15f) + (((_e525 * _e526) * (1f - (_e529 * 0.75f))) * 0.55f)) * _e537);
    let _e540 = ambient;
    let _e541 = albedo_1;
    let _e542 = u.light_mode;
    if (_e542 == 1i) {
        local_7 = vec3(0.045f);
    } else {
        local_7 = vec3<f32>(0.048f, 0.045f, 0.041f);
    }
    let _e552 = local_7;
    let _e556 = ao_1;
    ambient = (_e540 + ((_e541 * _e552) * (0.4f + (0.6f * _e556))));
    let _e561 = Lo;
    let _e562 = ambient;
    return (_e561 + _e562);
}

fn getMaterial(p_49: vec3<f32>, N_4: vec3<f32>, matId_5: i32, isBench_4: bool, albedo_2: ptr<function, vec3<f32>>, rough_6: ptr<function, f32>, metallic_2: ptr<function, f32>) {
    var p_50: vec3<f32>;
    var N_5: vec3<f32>;
    var matId_6: i32;
    var isBench_5: bool;
    var n1_: f32;
    var n2_: f32;
    var dustDist: f32;
    var dustMask: f32;
    var mottle: f32;
    var fine: f32;
    var streak: f32;
    var cream: vec3<f32> = vec3<f32>(0.76f, 0.7f, 0.57f);
    var ochre: vec3<f32> = vec3<f32>(0.66f, 0.56f, 0.4f);
    var chalk_1: vec3<f32> = vec3<f32>(0.83f, 0.79f, 0.7f);
    var damp: f32;
    var vor_2: vec2<f32>;
    var crack_1: f32;
    var backFace: f32;
    var dFin: f32;
    var lipShade: f32;
    var macro_: f32;
    var sand_1: f32;
    var pebble: f32;
    var darkMortar: vec3<f32> = vec3<f32>(0.3f, 0.23f, 0.16f);
    var sandyBrown: vec3<f32> = vec3<f32>(0.45f, 0.35f, 0.24f);
    var paleGrit: vec3<f32> = vec3<f32>(0.62f, 0.54f, 0.42f);
    var diag_1: f32;
    var groove: f32;
    var hair_1: f32;
    var hairCol: vec3<f32>;
    var dFin_1: f32;
    var limeDust: f32;
    var pitch_2: f32 = 0.132f;
    var rowId_1: f32;
    var yLocal_1: f32;
    var hRow_1: f32;
    var grain_2: f32;
    var rings: f32;
    var woodDark: vec3<f32> = vec3<f32>(0.19f, 0.13f, 0.08f);
    var woodMid: vec3<f32> = vec3<f32>(0.31f, 0.22f, 0.14f);
    var woodWarm: vec3<f32> = vec3<f32>(0.38f, 0.28f, 0.18f);
    var limeGhost: f32;
    var edgeDust: f32;
    var n_3: f32;
    var rust: f32;
    var studGrain: f32;
    var isStud: f32;
    var cavCol: vec3<f32>;
    var studCol: vec3<f32>;

    p_50 = p_49;
    N_5 = N_4;
    matId_6 = matId_5;
    isBench_5 = isBench_4;
    (*metallic_2) = 0f;
    let _e23 = isBench_5;
    if _e23 {
        {
            let _e24 = p_50;
            let _e32 = fbm2_(((_e24.xz * 2.4f) + vec2<f32>(3.1f, 7.4f)));
            n1_ = _e32;
            let _e34 = p_50;
            let _e38 = fbm2_((_e34.xz * 12f));
            n2_ = _e38;
            let _e48 = n1_;
            let _e51 = n2_;
            (*albedo_2) = mix(vec3<f32>(0.145f, 0.14f, 0.134f), vec3<f32>(0.195f, 0.188f, 0.178f), vec3(((_e48 * 0.7f) + (_e51 * 0.3f))));
            let _e57 = p_50;
            let _e61 = p_50;
            dustDist = length(vec2<f32>((_e57.x * 0.72f), ((_e61.z - 0.14f) * 1.65f)));
            let _e72 = dustDist;
            let _e76 = p_50;
            let _e80 = fbm2_((_e76.xz * 6.5f));
            dustMask = (smoothstep(0.88f, 0.16f, _e72) * (0.45f + (0.55f * _e80)));
            let _e85 = (*albedo_2);
            let _e90 = dustMask;
            (*albedo_2) = mix(_e85, vec3<f32>(0.42f, 0.39f, 0.34f), vec3((_e90 * 0.42f)));
            let _e97 = dustMask;
            (*rough_6) = mix(0.76f, 0.92f, _e97);
            return;
        }
    }
    let _e99 = matId_6;
    if (_e99 == 1i) {
        {
            let _e102 = p_50;
            let _e110 = fbm2_(((_e102.xy * 3.2f) + vec2<f32>(1.4f, 6.2f)));
            mottle = _e110;
            let _e112 = p_50;
            let _e116 = fbm2_((_e112.xy * 15f));
            fine = _e116;
            let _e118 = p_50;
            let _e122 = p_50;
            let _e129 = fbm2_(vec2<f32>((_e118.x * 6.5f), ((_e122.y * 1.3f) + 4f)));
            streak = _e129;
            let _e146 = ochre;
            let _e147 = cream;
            let _e150 = mottle;
            (*albedo_2) = mix(_e146, _e147, vec3(smoothstep(0.22f, 0.78f, _e150)));
            let _e156 = streak;
            let _e160 = p_50;
            let _e167 = p_50;
            damp = (smoothstep(0.45f, 0.85f, _e156) * ((smoothstep(1.3f, 2f, _e160.y) * 0.45f) + (smoothstep(0.55f, 0f, _e167.y) * 0.55f)));
            let _e175 = (*albedo_2);
            let _e180 = damp;
            (*albedo_2) = mix(_e175, vec3<f32>(0.52f, 0.43f, 0.3f), vec3((_e180 * 0.42f)));
            let _e185 = (*albedo_2);
            let _e186 = chalk_1;
            let _e189 = fine;
            (*albedo_2) = mix(_e185, _e186, vec3((smoothstep(0.6f, 0.88f, _e189) * 0.32f)));
            let _e195 = p_50;
            let _e203 = voronoiEdge(((_e195.xy * 11f) + vec2<f32>(4.1f, 2.7f)));
            vor_2 = _e203;
            let _e207 = vor_2;
            crack_1 = smoothstep(0.028f, 0.002f, _e207.x);
            let _e211 = (*albedo_2);
            let _e216 = crack_1;
            (*albedo_2) = mix(_e211, vec3<f32>(0.32f, 0.27f, 0.2f), vec3((_e216 * 0.55f)));
            let _e224 = N_5;
            backFace = smoothstep(0.25f, -0.35f, _e224.z);
            let _e228 = (*albedo_2);
            let _e233 = backFace;
            (*albedo_2) = mix(_e228, vec3<f32>(0.68f, 0.64f, 0.56f), vec3((_e233 * 0.55f)));
            let _e238 = p_50;
            let _e240 = maskFinishHole(_e238.xy);
            dFin = _e240;
            let _e244 = dFin;
            lipShade = smoothstep(0.06f, 0f, _e244);
            let _e247 = (*albedo_2);
            let _e250 = lipShade;
            (*albedo_2) = (_e247 * mix(1f, 0.86f, _e250));
            let _e255 = fine;
            let _e258 = backFace;
            (*rough_6) = mix(0.8f, 0.93f, ((_e255 * 0.5f) + (_e258 * 0.5f)));
            return;
        }
    }
    let _e263 = matId_6;
    if (_e263 == 2i) {
        {
            let _e266 = p_50;
            let _e274 = fbm2_(((_e266.xy * 4.8f) + vec2<f32>(7.2f, 2.1f)));
            macro_ = _e274;
            let _e276 = p_50;
            let _e280 = vnoise2_((_e276.xy * 88f));
            sand_1 = _e280;
            let _e284 = p_50;
            let _e292 = vnoise2_(((_e284.xy * 120f) + vec2<f32>(12.3f, 4.7f)));
            pebble = smoothstep(0.76f, 0.95f, _e292);
            let _e310 = darkMortar;
            let _e311 = sandyBrown;
            let _e314 = macro_;
            (*albedo_2) = mix(_e310, _e311, vec3(smoothstep(0.2f, 0.8f, _e314)));
            let _e318 = (*albedo_2);
            let _e319 = paleGrit;
            let _e320 = pebble;
            let _e323 = sand_1;
            (*albedo_2) = mix(_e318, _e319, vec3(((_e320 * 0.45f) + (_e323 * 0.14f))));
            let _e329 = p_50;
            let _e333 = p_50;
            let _e340 = p_50;
            let _e344 = vnoise2_((_e340.xy * 6f));
            diag_1 = sin(((((_e329.x * 0.85f) + (_e333.y * 0.52f)) * 72f) + (_e344 * 2.5f)));
            let _e352 = diag_1;
            groove = smoothstep(0.62f, 1f, _e352);
            let _e355 = (*albedo_2);
            let _e358 = groove;
            (*albedo_2) = (_e355 * mix(1f, 0.78f, _e358));
            let _e361 = p_50;
            let _e363 = horsehairMask(_e361.xy);
            hair_1 = _e363;
            let _e373 = p_50;
            let _e378 = hash12_(floor((_e373.xy * 30f)));
            hairCol = mix(vec3<f32>(0.11f, 0.08f, 0.06f), vec3<f32>(0.24f, 0.16f, 0.1f), vec3(_e378));
            let _e382 = (*albedo_2);
            let _e383 = hairCol;
            let _e384 = hair_1;
            (*albedo_2) = mix(_e382, _e383, vec3((_e384 * 0.82f)));
            let _e389 = p_50;
            let _e391 = maskFinishHole(_e389.xy);
            dFin_1 = _e391;
            let _e396 = dFin_1;
            let _e400 = macro_;
            limeDust = (smoothstep(-0.18f, 0.02f, _e396) * (0.4f + (0.6f * _e400)));
            let _e405 = (*albedo_2);
            let _e410 = limeDust;
            (*albedo_2) = mix(_e405, vec3<f32>(0.58f, 0.53f, 0.44f), vec3((_e410 * 0.28f)));
            (*rough_6) = 0.92f;
            return;
        }
    }
    let _e416 = matId_6;
    if (_e416 == 3i) {
        {
            let _e421 = p_50;
            let _e425 = pitch_2;
            rowId_1 = floor(((_e421.y - 0.04f) / _e425));
            let _e429 = p_50;
            let _e432 = (_e429.y - 0.04f);
            let _e433 = pitch_2;
            let _e439 = pitch_2;
            yLocal_1 = ((_e432 - (floor((_e432 / _e433)) * _e433)) - (0.5f * _e439));
            let _e443 = rowId_1;
            let _e448 = hash11_(((_e443 * 17.3f) + 2.1f));
            hRow_1 = _e448;
            let _e450 = p_50;
            let _e454 = hRow_1;
            let _e458 = p_50;
            let _e463 = fbm2_(vec2<f32>(((_e450.x * 6.5f) + (_e454 * 9f)), (_e458.y * 65f)));
            grain_2 = _e463;
            let _e465 = p_50;
            let _e469 = p_50;
            let _e473 = p_50;
            let _e478 = fbm2_(vec2<f32>((_e469.x * 4f), (_e473.y * 18f)));
            rings = ((sin(((_e465.y * 140f) + (_e478 * 7f))) * 0.5f) + 0.5f);
            let _e503 = woodDark;
            let _e504 = woodMid;
            let _e505 = woodWarm;
            let _e506 = hRow_1;
            let _e509 = grain_2;
            let _e512 = rings;
            (*albedo_2) = mix(_e503, mix(_e504, _e505, vec3(_e506)), vec3(((_e509 * 0.65f) + (_e512 * 0.35f))));
            let _e520 = p_50;
            let _e528 = fbm2_(((_e520.xy * 9.5f) + vec2<f32>(3.3f, 8.2f)));
            limeGhost = smoothstep(0.38f, 0.78f, _e528);
            let _e533 = yLocal_1;
            edgeDust = smoothstep(0.025f, 0.046f, abs(_e533));
            let _e537 = (*albedo_2);
            let _e542 = limeGhost;
            let _e545 = edgeDust;
            (*albedo_2) = mix(_e537, vec3<f32>(0.52f, 0.47f, 0.39f), vec3(clamp(((_e542 * 0.42f) + (_e545 * 0.28f)), 0f, 0.55f)));
            let _e556 = limeGhost;
            (*rough_6) = mix(0.82f, 0.94f, _e556);
            return;
        }
    }
    let _e558 = matId_6;
    if (_e558 == 4i) {
        {
            let _e561 = p_50;
            let _e569 = fbm2_(((_e561.xy * 22f) + vec2<f32>(5.1f, 1.8f)));
            n_3 = _e569;
            let _e579 = n_3;
            (*albedo_2) = mix(vec3<f32>(0.42f, 0.38f, 0.32f), vec3<f32>(0.58f, 0.53f, 0.45f), vec3(_e579));
            (*rough_6) = 0.94f;
            return;
        }
    }
    let _e583 = matId_6;
    if (_e583 == 5i) {
        {
            let _e586 = p_50;
            let _e590 = fbm2_((_e586.xy * 75f));
            rust = _e590;
            let _e600 = rust;
            (*albedo_2) = mix(vec3<f32>(0.12f, 0.1f, 0.09f), vec3<f32>(0.3f, 0.15f, 0.08f), vec3(_e600));
            let _e605 = rust;
            (*rough_6) = mix(0.52f, 0.78f, _e605);
            let _e609 = rust;
            (*metallic_2) = mix(0.55f, 0.15f, _e609);
            return;
        }
    }
    let _e611 = p_50;
    let _e615 = p_50;
    let _e620 = fbm2_(vec2<f32>((_e611.x * 42f), (_e615.y * 5f)));
    studGrain = _e620;
    let _e622 = p_50;
    let _e629 = p_50;
    isStud = (step(_e622.z, -0.085f) * step(-0.205f, _e629.z));
    let _e642 = studGrain;
    cavCol = mix(vec3<f32>(0.11f, 0.095f, 0.082f), vec3<f32>(0.16f, 0.135f, 0.115f), vec3(_e642));
    let _e654 = studGrain;
    studCol = mix(vec3<f32>(0.16f, 0.12f, 0.085f), vec3<f32>(0.24f, 0.18f, 0.13f), vec3(_e654));
    let _e658 = cavCol;
    let _e659 = studCol;
    let _e660 = isStud;
    (*albedo_2) = mix(_e658, _e659, vec3(_e660));
    (*rough_6) = 0.92f;
    return;
}

fn acesToneMap(x_2: vec3<f32>) -> vec3<f32> {
    var x_3: vec3<f32>;
    var a_5: f32 = 2.51f;
    var b_8: f32 = 0.03f;
    var c_1: f32 = 2.43f;
    var d_7: f32 = 0.59f;
    var e_2: f32 = 0.14f;

    x_3 = x_2;
    let _e23 = x_3;
    let _e24 = a_5;
    let _e25 = x_3;
    let _e27 = b_8;
    let _e31 = x_3;
    let _e32 = c_1;
    let _e33 = x_3;
    let _e35 = d_7;
    let _e39 = e_2;
    return clamp(((_e23 * ((_e24 * _e25) + vec3(_e27))) / ((_e31 * ((_e32 * _e33) + vec3(_e35))) + vec3(_e39))), vec3(0f), vec3(1f));
}

fn main_1() {
    var uv_2: vec2<f32>;
    var ro_2: vec3<f32>;
    var ta: vec3<f32>;
    var focal: f32;
    var open_2: f32;
    var cw: vec3<f32>;
    var cu: vec3<f32>;
    var cv: vec3<f32>;
    var rd_4: vec3<f32>;
    var t_2: f32 = 0f;
    var tMax_2: f32 = 14f;
    var hit: bool = false;
    var i_8: i32 = 0i;
    var p_51: vec3<f32>;
    var d_8: f32;
    var col_1: vec3<f32>;
    var p_52: vec3<f32>;
    var dHero_1: f32;
    var isBench_6: bool;
    var local_8: i32;
    var matId_7: i32;
    var N_6: vec3<f32>;
    var Nmicro: vec3<f32>;
    var V_2: vec3<f32>;
    var albedo_3: vec3<f32>;
    var rough_7: f32;
    var metallic_3: f32;
    var lum: f32;
    var ao_2: f32;
    var fog: f32;
    var sky: vec3<f32>;
    var vig: f32;

    let _e12 = gl_FragCoord_1;
    let _e15 = u.res;
    let _e19 = u.res;
    uv_2 = ((_e12.xy - (0.5f * _e15.xy)) / vec2(_e19.y));
    let _e27 = u.cam_mode;
    if (_e27 == 1i) {
        {
            let _e30 = u.open;
            open_2 = clamp(_e30, 0f, 1f);
            let _e37 = open_2;
            let _e42 = open_2;
            ta = vec3<f32>((-0.34f - (_e37 * 0.18f)), (1.08f + (_e42 * 0.06f)), 0.05f);
            let _e48 = ta;
            ro_2 = (_e48 + vec3<f32>(0.44f, 0.16f, 1.48f));
            focal = 2.35f;
        }
    } else {
        {
            ta = vec3<f32>(0.02f, 1f, 0.02f);
            ro_2 = vec3<f32>(1.12f, 1.18f, 3.65f);
            focal = 1.62f;
        }
    }
    let _e64 = ta;
    let _e65 = ro_2;
    cw = normalize((_e64 - _e65));
    let _e69 = cw;
    cu = normalize(cross(_e69, vec3<f32>(0f, 1f, 0f)));
    let _e77 = cu;
    let _e78 = cw;
    cv = cross(_e77, _e78);
    let _e81 = uv_2;
    let _e83 = cu;
    let _e85 = uv_2;
    let _e87 = cv;
    let _e90 = focal;
    let _e91 = cw;
    rd_4 = normalize((((_e81.x * _e83) + (_e85.y * _e87)) + (_e90 * _e91)));
    loop {
        let _e104 = i_8;
        if !((_e104 < 140i)) {
            break;
        }
        {
            let _e111 = ro_2;
            let _e112 = rd_4;
            let _e113 = t_2;
            p_51 = (_e111 + (_e112 * _e113));
            let _e117 = p_51;
            let _e118 = map(_e117);
            d_8 = _e118;
            let _e120 = d_8;
            if (_e120 < 0.0008f) {
                {
                    hit = true;
                    break;
                }
            }
            let _e124 = t_2;
            let _e125 = d_8;
            t_2 = (_e124 + (_e125 * 0.85f));
            let _e129 = t_2;
            let _e130 = tMax_2;
            if (_e129 > _e130) {
                break;
            }
        }
        continuing {
            let _e108 = i_8;
            i_8 = (_e108 + 1i);
        }
    }
    let _e133 = hit;
    if _e133 {
        {
            let _e134 = ro_2;
            let _e135 = rd_4;
            let _e136 = t_2;
            p_52 = (_e134 + (_e135 * _e136));
            let _e140 = p_52;
            let _e141 = mapHero(_e140);
            dHero_1 = _e141;
            let _e143 = p_52;
            let _e145 = dHero_1;
            isBench_6 = (_e143.y <= (_e145 + 0.001f));
            let _e150 = isBench_6;
            if _e150 {
                local_8 = 0i;
            } else {
                let _e152 = p_52;
                let _e153 = evalHeroMat(_e152);
                local_8 = _e153;
            }
            let _e155 = local_8;
            matId_7 = _e155;
            let _e157 = p_52;
            let _e158 = calcNormal(_e157);
            N_6 = _e158;
            let _e160 = p_52;
            let _e161 = N_6;
            let _e162 = matId_7;
            let _e163 = isBench_6;
            let _e164 = perturbNormal(_e160, _e161, _e162, _e163);
            Nmicro = _e164;
            let _e166 = rd_4;
            V_2 = -(_e166);
            let _e172 = p_52;
            let _e173 = N_6;
            let _e174 = matId_7;
            let _e175 = isBench_6;
            getMaterial(_e172, _e173, _e174, _e175, (&albedo_3), (&rough_7), (&metallic_3));
            let _e182 = u.light_mode;
            if (_e182 == 1i) {
                {
                    let _e185 = albedo_3;
                    lum = dot(_e185, vec3<f32>(0.299f, 0.587f, 0.114f));
                    let _e192 = lum;
                    albedo_3 = vec3(_e192);
                }
            }
            let _e194 = p_52;
            let _e195 = N_6;
            let _e196 = calcAO(_e194, _e195);
            ao_2 = _e196;
            let _e198 = p_52;
            let _e199 = Nmicro;
            let _e200 = V_2;
            let _e201 = albedo_3;
            let _e202 = rough_7;
            let _e203 = metallic_3;
            let _e204 = ao_2;
            let _e205 = shadePBR(_e198, _e199, _e200, _e201, _e202, _e203, _e204);
            col_1 = _e205;
            let _e206 = isBench_6;
            if _e206 {
                {
                    let _e209 = t_2;
                    fog = smoothstep(5.5f, 13.5f, _e209);
                    let _e212 = col_1;
                    let _e213 = rd_4;
                    let _e214 = studioSky(_e213);
                    let _e217 = fog;
                    col_1 = mix(_e212, (_e214 * 0.65f), vec3(_e217));
                }
            }
        }
    } else {
        {
            let _e220 = rd_4;
            let _e221 = studioSky(_e220);
            sky = _e221;
            let _e225 = uv_2;
            vig = smoothstep(1.15f, 0.15f, length(_e225));
            let _e229 = sky;
            let _e232 = vig;
            col_1 = (_e229 * mix(0.55f, 0.82f, _e232));
        }
    }
    let _e235 = col_1;
    col_1 = (_e235 * 1.05f);
    let _e238 = col_1;
    let _e239 = acesToneMap(_e238);
    col_1 = _e239;
    let _e240 = col_1;
    let _e245 = uv_2;
    col_1 = (_e240 * mix(1f, 0.9f, smoothstep(0.45f, 1.35f, length(_e245))));
    let _e250 = col_1;
    col_1 = pow(max(_e250, vec3(0f)), vec3(0.45454544f));
    let _e259 = col_1;
    fragColor = vec4<f32>(_e259.x, _e259.y, _e259.z, 1f);
    return;
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    gl_FragCoord_1 = vec4f(frag_coord.x, u.res.y - frag_coord.y, frag_coord.z, frag_coord.w);
    main_1();
    var c = fragColor;
    if (u.light_mode == 1) {
        let g = dot(c.rgb, vec3f(0.299, 0.587, 0.114));
        c = vec4f(g, g, g, c.a);
    }
    return c;
}
