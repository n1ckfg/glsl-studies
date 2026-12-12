// Ported from urban/lib/10_expansion_joint_elastomeric_sealant.glsl via the naga GLSL frontend (v31) and
// adapted to the tools/wgsl harness Uniforms block: y flipped for WebGPU,
// strict grayscale forced in light_mode==1. Provenance in credit.md.


struct JointParams {
    open: f32,
    halfGap: f32,
    rodY: f32,
    rodRx: f32,
    rodRy: f32,
    yEdge: f32,
    topSag: f32,
    botNeck: f32,
}

struct SurfaceMat {
    albedo: vec3<f32>,
    roughness: f32,
    F0_: vec3<f32>,
    clearcoat: f32,
    clearcoatRough: f32,
    N: vec3<f32>,
}

struct FragmentOutput {
    @location(0) fragColor: vec4<f32>,
}

const PI: f32 = 3.1415927f;
const MAT_CONCRETE_TOP: f32 = 1f;
const MAT_CONCRETE_CUT: f32 = 2f;
const MAT_SEALANT: f32 = 3f;
const MAT_BACKER_ROD: f32 = 4f;
const SLAB_W: f32 = 0.92f;
const SLAB_H: f32 = 0.72f;
const SLAB_Z: f32 = 0.88f;
const CHAMFER: f32 = 0.034f;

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

fn hash12_(p: vec2<f32>) -> f32 {
    var p_1: vec2<f32>;
    var p3_: vec3<f32>;

    p_1 = p;
    let _e22 = p_1;
    p3_ = fract((vec3<f32>(_e22.xyx) * 0.1031f));
    let _e29 = p3_;
    let _e30 = p3_;
    let _e31 = p3_;
    p3_ = (_e29 + vec3(dot(_e30, (_e31.yzx + vec3(33.33f)))));
    let _e39 = p3_;
    let _e41 = p3_;
    let _e44 = p3_;
    return fract(((_e39.x + _e41.y) * _e44.z));
}

fn hash13_(p3_1: vec3<f32>) -> f32 {
    var p3_2: vec3<f32>;

    p3_2 = p3_1;
    let _e22 = p3_2;
    p3_2 = fract((_e22 * 0.1031f));
    let _e26 = p3_2;
    let _e27 = p3_2;
    let _e28 = p3_2;
    p3_2 = (_e26 + vec3(dot(_e27, (_e28.zyx + vec3(31.32f)))));
    let _e36 = p3_2;
    let _e38 = p3_2;
    let _e41 = p3_2;
    return fract(((_e36.x + _e38.y) * _e41.z));
}

fn hash22_(p_2: vec2<f32>) -> vec2<f32> {
    var p_3: vec2<f32>;
    var p3_3: vec3<f32>;

    p_3 = p_2;
    let _e22 = p_3;
    p3_3 = fract((vec3<f32>(_e22.xyx) * vec3<f32>(0.1031f, 0.103f, 0.0973f)));
    let _e32 = p3_3;
    let _e33 = p3_3;
    let _e34 = p3_3;
    p3_3 = (_e32 + vec3(dot(_e33, (_e34.yzx + vec3(33.33f)))));
    let _e42 = p3_3;
    let _e44 = p3_3;
    let _e47 = p3_3;
    return fract(((_e42.xx + _e44.yz) * _e47.zy));
}

fn vnoise2_(p_4: vec2<f32>) -> f32 {
    var p_5: vec2<f32>;
    var i: vec2<f32>;
    var f: vec2<f32>;
    var u: vec2<f32>;

    p_5 = p_4;
    let _e22 = p_5;
    i = floor(_e22);
    let _e25 = p_5;
    f = fract(_e25);
    let _e28 = f;
    let _e29 = f;
    let _e33 = f;
    u = ((_e28 * _e29) * (vec2(3f) - (2f * _e33)));
    let _e39 = i;
    let _e44 = hash12_((_e39 + vec2<f32>(0f, 0f)));
    let _e45 = i;
    let _e50 = hash12_((_e45 + vec2<f32>(1f, 0f)));
    let _e51 = u;
    let _e54 = i;
    let _e59 = hash12_((_e54 + vec2<f32>(0f, 1f)));
    let _e60 = i;
    let _e65 = hash12_((_e60 + vec2<f32>(1f, 1f)));
    let _e66 = u;
    let _e69 = u;
    return mix(mix(_e44, _e50, _e51.x), mix(_e59, _e65, _e66.x), _e69.y);
}

fn vnoise3_(p_6: vec3<f32>) -> f32 {
    var p_7: vec3<f32>;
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

    p_7 = p_6;
    let _e22 = p_7;
    i_1 = floor(_e22);
    let _e25 = p_7;
    f_1 = fract(_e25);
    let _e28 = f_1;
    let _e29 = f_1;
    let _e33 = f_1;
    u_1 = ((_e28 * _e29) * (vec3(3f) - (2f * _e33)));
    let _e39 = i_1;
    let _e45 = hash13_((_e39 + vec3<f32>(0f, 0f, 0f)));
    n000_ = _e45;
    let _e47 = i_1;
    let _e53 = hash13_((_e47 + vec3<f32>(1f, 0f, 0f)));
    n100_ = _e53;
    let _e55 = i_1;
    let _e61 = hash13_((_e55 + vec3<f32>(0f, 1f, 0f)));
    n010_ = _e61;
    let _e63 = i_1;
    let _e69 = hash13_((_e63 + vec3<f32>(1f, 1f, 0f)));
    n110_ = _e69;
    let _e71 = i_1;
    let _e77 = hash13_((_e71 + vec3<f32>(0f, 0f, 1f)));
    n001_ = _e77;
    let _e79 = i_1;
    let _e85 = hash13_((_e79 + vec3<f32>(1f, 0f, 1f)));
    n101_ = _e85;
    let _e87 = i_1;
    let _e93 = hash13_((_e87 + vec3<f32>(0f, 1f, 1f)));
    n011_ = _e93;
    let _e95 = i_1;
    let _e101 = hash13_((_e95 + vec3<f32>(1f, 1f, 1f)));
    n111_ = _e101;
    let _e103 = n000_;
    let _e104 = n100_;
    let _e105 = u_1;
    nx00_ = mix(_e103, _e104, _e105.x);
    let _e109 = n010_;
    let _e110 = n110_;
    let _e111 = u_1;
    nx10_ = mix(_e109, _e110, _e111.x);
    let _e115 = n001_;
    let _e116 = n101_;
    let _e117 = u_1;
    nx01_ = mix(_e115, _e116, _e117.x);
    let _e121 = n011_;
    let _e122 = n111_;
    let _e123 = u_1;
    nx11_ = mix(_e121, _e122, _e123.x);
    let _e127 = nx00_;
    let _e128 = nx10_;
    let _e129 = u_1;
    let _e132 = nx01_;
    let _e133 = nx11_;
    let _e134 = u_1;
    let _e137 = u_1;
    return mix(mix(_e127, _e128, _e129.y), mix(_e132, _e133, _e134.y), _e137.z);
}

fn fbm2_(p_8: vec2<f32>) -> f32 {
    var p_9: vec2<f32>;
    var v: f32 = 0f;
    var a: f32 = 0.5f;
    var m: mat2x2<f32> = mat2x2<f32>(vec2<f32>(0.8f, -0.6f), vec2<f32>(0.6f, 0.8f));
    var i_2: i32 = 0i;

    p_9 = p_8;
    loop {
        let _e37 = i_2;
        if !((_e37 < 4i)) {
            break;
        }
        {
            let _e44 = v;
            let _e45 = a;
            let _e46 = p_9;
            let _e47 = vnoise2_(_e46);
            v = (_e44 + (_e45 * _e47));
            let _e50 = m;
            let _e51 = p_9;
            p_9 = (((_e50 * _e51) * 2.03f) + vec2(11.7f));
            let _e58 = a;
            a = (_e58 * 0.5f);
        }
        continuing {
            let _e41 = i_2;
            i_2 = (_e41 + 1i);
        }
    }
    let _e61 = v;
    return _e61;
}

fn fbm3_(p_10: vec3<f32>) -> f32 {
    var p_11: vec3<f32>;
    var v_1: f32 = 0f;
    var a_1: f32 = 0.5f;
    var i_3: i32 = 0i;

    p_11 = p_10;
    loop {
        let _e28 = i_3;
        if !((_e28 < 4i)) {
            break;
        }
        {
            let _e35 = v_1;
            let _e36 = a_1;
            let _e37 = p_11;
            let _e38 = vnoise3_(_e37);
            v_1 = (_e35 + (_e36 * _e38));
            let _e41 = p_11;
            p_11 = ((_e41 * 2.04f) + vec3<f32>(7.3f, 13.1f, 5.7f));
            let _e49 = a_1;
            a_1 = (_e49 * 0.5f);
        }
        continuing {
            let _e32 = i_3;
            i_3 = (_e32 + 1i);
        }
    }
    let _e52 = v_1;
    return _e52;
}

fn voronoi2_(x: vec2<f32>) -> vec3<f32> {
    var x_1: vec2<f32>;
    var n: vec2<f32>;
    var f_2: vec2<f32>;
    var md1_: f32 = 8f;
    var md2_: f32 = 8f;
    var id: f32 = 0f;
    var j: i32 = -1i;
    var i_4: i32;
    var g: vec2<f32>;
    var o: vec2<f32>;
    var r: vec2<f32>;
    var d: f32;

    x_1 = x;
    let _e22 = x_1;
    n = floor(_e22);
    let _e25 = x_1;
    f_2 = fract(_e25);
    loop {
        let _e37 = j;
        if !((_e37 <= 1i)) {
            break;
        }
        {
            i_4 = -1i;
            loop {
                let _e47 = i_4;
                if !((_e47 <= 1i)) {
                    break;
                }
                {
                    let _e54 = i_4;
                    let _e56 = j;
                    g = vec2<f32>(f32(_e54), f32(_e56));
                    let _e60 = n;
                    let _e61 = g;
                    let _e63 = hash22_((_e60 + _e61));
                    o = _e63;
                    let _e65 = g;
                    let _e66 = o;
                    let _e68 = f_2;
                    r = ((_e65 + _e66) - _e68);
                    let _e71 = r;
                    let _e72 = r;
                    d = dot(_e71, _e72);
                    let _e75 = d;
                    let _e76 = md1_;
                    if (_e75 < _e76) {
                        {
                            let _e78 = md1_;
                            md2_ = _e78;
                            let _e79 = d;
                            md1_ = _e79;
                            let _e80 = n;
                            let _e81 = g;
                            let _e86 = hash12_(((_e80 + _e81) + vec2(19.3f)));
                            id = _e86;
                        }
                    } else {
                        let _e87 = d;
                        let _e88 = md2_;
                        if (_e87 < _e88) {
                            {
                                let _e90 = d;
                                md2_ = _e90;
                            }
                        }
                    }
                }
                continuing {
                    let _e51 = i_4;
                    i_4 = (_e51 + 1i);
                }
            }
        }
        continuing {
            let _e41 = j;
            j = (_e41 + 1i);
        }
    }
    let _e91 = md1_;
    let _e93 = md2_;
    let _e95 = id;
    return vec3<f32>(sqrt(_e91), sqrt(_e93), _e95);
}

fn smin(a_2: f32, b: f32, k: f32) -> f32 {
    var a_3: f32;
    var b_1: f32;
    var k_1: f32;
    var h: f32;

    a_3 = a_2;
    b_1 = b;
    k_1 = k;
    let _e26 = k_1;
    let _e27 = a_3;
    let _e28 = b_1;
    let _e34 = k_1;
    h = (max((_e26 - abs((_e27 - _e28))), 0f) / _e34);
    let _e37 = a_3;
    let _e38 = b_1;
    let _e40 = h;
    let _e41 = h;
    let _e43 = k_1;
    return (min(_e37, _e38) - (((_e40 * _e41) * _e43) * 0.25f));
}

fn smax(a_4: f32, b_2: f32, k_2: f32) -> f32 {
    var a_5: f32;
    var b_3: f32;
    var k_3: f32;

    a_5 = a_4;
    b_3 = b_2;
    k_3 = k_2;
    let _e26 = a_5;
    let _e28 = b_3;
    let _e30 = k_3;
    let _e31 = smin(-(_e26), -(_e28), _e30);
    return -(_e31);
}

fn sdRoundBox(p_12: vec3<f32>, b_4: vec3<f32>, r_1: f32) -> f32 {
    var p_13: vec3<f32>;
    var b_5: vec3<f32>;
    var r_2: f32;
    var q: vec3<f32>;

    p_13 = p_12;
    b_5 = b_4;
    r_2 = r_1;
    let _e26 = p_13;
    let _e28 = b_5;
    let _e30 = r_2;
    q = ((abs(_e26) - _e28) + vec3(_e30));
    let _e34 = q;
    let _e39 = q;
    let _e41 = q;
    let _e43 = q;
    let _e50 = r_2;
    return ((length(max(_e34, vec3(0f))) + min(max(_e39.x, max(_e41.y, _e43.z)), 0f)) - _e50);
}

fn getJointParams() -> JointParams {
    var jp: JointParams;

    let _e22 = u.open;
    jp.open = clamp(_e22, 0f, 1f);
    let _e29 = jp;
    jp.halfGap = mix(0.115f, 0.215f, _e29.open);
    let _e35 = jp;
    jp.rodY = mix(0.405f, 0.392f, _e35.open);
    let _e39 = jp;
    let _e43 = jp;
    jp.rodRx = (_e39.halfGap + mix(0.006f, 0.003f, _e43.open));
    let _e50 = jp;
    jp.rodRy = mix(0.145f, 0.116f, _e50.open);
    jp.yEdge = 0.67800003f;
    let _e60 = jp;
    jp.topSag = mix(0.032f, 0.106f, _e60.open);
    let _e65 = jp;
    jp.botNeck = (0.026f * _e65.open);
    let _e68 = jp;
    return _e68;
}

fn sdConcreteSlabs(p_14: vec3<f32>, jp_1: JointParams) -> f32 {
    var p_15: vec3<f32>;
    var jp_2: JointParams;
    var ax: f32;
    var slabCenterX: f32;
    var q_1: vec3<f32>;
    var dBox: f32;
    var lx: f32;
    var ly: f32;
    var dChamfer: f32;
    var d_1: f32;
    var broomMask: f32;
    var stria1_: f32;
    var stria2_: f32;
    var broom: f32;

    p_15 = p_14;
    jp_2 = jp_1;
    let _e24 = p_15;
    ax = abs(_e24.x);
    let _e28 = jp_2;
    slabCenterX = (_e28.halfGap + 0.46f);
    let _e35 = ax;
    let _e36 = slabCenterX;
    let _e38 = p_15;
    let _e44 = p_15;
    q_1 = vec3<f32>((_e35 - _e36), (_e38.y - 0.36f), _e44.z);
    let _e48 = q_1;
    let _e58 = sdRoundBox(_e48, vec3<f32>(0.46f, 0.36f, 0.88f), 0.007f);
    dBox = _e58;
    let _e60 = ax;
    let _e61 = jp_2;
    lx = (_e60 - _e61.halfGap);
    let _e65 = p_15;
    ly = (SLAB_H - _e65.y);
    let _e69 = lx;
    let _e70 = ly;
    dChamfer = ((CHAMFER - (_e69 + _e70)) * 0.70710677f);
    let _e76 = dBox;
    let _e77 = dChamfer;
    let _e79 = smax(_e76, _e77, 0.006f);
    d_1 = _e79;
    let _e81 = d_1;
    let _e84 = p_15;
    if ((_e81 < 0.03f) && (_e84.y > 0.69500005f)) {
        {
            let _e93 = lx;
            let _e98 = p_15;
            broomMask = (smoothstep(0.085f, 0.145f, _e93) * smoothstep(SLAB_Z, 0.855f, abs(_e98.z)));
            let _e104 = broomMask;
            if (_e104 > 0.001f) {
                {
                    let _e107 = p_15;
                    let _e111 = p_15;
                    let _e115 = p_15;
                    let _e120 = vnoise2_(vec2<f32>((_e111.x * 3f), (_e115.z * 12f)));
                    stria1_ = sin(((_e107.z * 165f) + (_e120 * 2.2f)));
                    let _e126 = p_15;
                    let _e130 = p_15;
                    let _e137 = hash12_(floor(vec2<f32>((_e130.z * 48f), 1f)));
                    stria2_ = sin(((_e126.z * 310f) + (_e137 * 6.28f)));
                    let _e143 = stria1_;
                    let _e146 = stria2_;
                    let _e152 = broomMask;
                    broom = ((((_e143 * 0.65f) + (_e146 * 0.35f)) * 0.0013f) * _e152);
                    let _e155 = d_1;
                    let _e156 = broom;
                    d_1 = (_e155 - _e156);
                }
            }
        }
    }
    let _e158 = d_1;
    return _e158;
}

fn sdBackerRod(p_16: vec3<f32>, jp_3: JointParams) -> f32 {
    var p_17: vec3<f32>;
    var jp_4: JointParams;
    var q_2: vec2<f32>;
    var lenQ: f32;
    var dEll: f32;
    var dZ: f32;
    var d_2: f32;

    p_17 = p_16;
    jp_4 = jp_3;
    let _e24 = p_17;
    let _e26 = jp_4;
    let _e29 = p_17;
    let _e31 = jp_4;
    let _e34 = jp_4;
    q_2 = vec2<f32>((_e24.x / _e26.rodRx), ((_e29.y - _e31.rodY) / _e34.rodRy));
    let _e39 = q_2;
    lenQ = length(_e39);
    let _e42 = lenQ;
    let _e45 = jp_4;
    let _e47 = jp_4;
    dEll = ((_e42 - 1f) * min(_e45.rodRx, _e47.rodRy));
    let _e52 = p_17;
    dZ = (abs(_e52.z) - 0.884f);
    let _e60 = dEll;
    let _e61 = dZ;
    let _e63 = smax(_e60, _e61, 0.004f);
    d_2 = _e63;
    let _e65 = d_2;
    return _e65;
}

fn sdSealantBead(p_18: vec3<f32>, jp_5: JointParams) -> f32 {
    var p_19: vec3<f32>;
    var jp_6: JointParams;
    var hg: f32;
    var xClamped: f32;
    var t: f32;
    var toolWave: f32;
    var topProfile: f32;
    var yTop: f32;
    var dProfileDt: f32;
    var slopeTop: f32;
    var dTop: f32;
    var rx: f32;
    var u_2: f32;
    var arch: f32;
    var yBot: f32;
    var dArchDx: f32;
    var slopeBot: f32;
    var dBot: f32;
    var dSide: f32;
    var d2D: f32;
    var dZ_1: f32;
    var d_3: f32;

    p_19 = p_18;
    jp_6 = jp_5;
    let _e24 = jp_6;
    hg = _e24.halfGap;
    let _e27 = p_19;
    let _e31 = hg;
    xClamped = clamp(abs(_e27.x), 0f, _e31);
    let _e34 = xClamped;
    let _e35 = hg;
    t = (_e34 / _e35);
    let _e39 = p_19;
    let _e46 = t;
    let _e47 = t;
    toolWave = ((0.0012f * sin((_e39.z * 11.5f))) * (1f - (_e46 * _e47)));
    let _e53 = t;
    let _e54 = t;
    let _e59 = t;
    let _e61 = t;
    topProfile = ((1f - (_e53 * _e54)) * (1f - ((0.12f * _e59) * _e61)));
    let _e66 = jp_6;
    let _e68 = jp_6;
    let _e70 = topProfile;
    let _e73 = toolWave;
    yTop = ((_e66.yEdge - (_e68.topSag * _e70)) + _e73);
    let _e78 = t;
    let _e82 = t;
    let _e84 = t;
    let _e89 = t;
    let _e90 = t;
    let _e94 = t;
    dProfileDt = (((-2f * _e78) * (1f - ((0.12f * _e82) * _e84))) - ((1f - (_e89 * _e90)) * (0.24f * _e94)));
    let _e99 = jp_6;
    let _e102 = dProfileDt;
    let _e104 = hg;
    slopeTop = ((-(_e99.topSag) * _e102) / _e104);
    let _e107 = p_19;
    let _e109 = yTop;
    let _e112 = slopeTop;
    let _e113 = slopeTop;
    dTop = ((_e107.y - _e109) / sqrt((1f + (_e112 * _e113))));
    let _e119 = jp_6;
    rx = _e119.rodRx;
    let _e122 = p_19;
    let _e125 = rx;
    u_2 = min((abs(_e122.x) / _e125), 0.96f);
    let _e132 = u_2;
    let _e133 = u_2;
    arch = sqrt(max(0.001f, (1f - (_e132 * _e133))));
    let _e139 = jp_6;
    let _e141 = jp_6;
    let _e143 = arch;
    let _e146 = jp_6;
    let _e149 = t;
    let _e150 = t;
    yBot = (((_e139.rodY + (_e141.rodRy * _e143)) + (_e146.botNeck * (1f - (_e149 * _e150)))) - 0.008f);
    let _e158 = u_2;
    let _e159 = rx;
    let _e160 = arch;
    dArchDx = -((_e158 / (_e159 * _e160)));
    let _e165 = jp_6;
    let _e167 = dArchDx;
    let _e170 = jp_6;
    let _e173 = t;
    let _e175 = hg;
    slopeBot = ((_e165.rodRy * _e167) - (((2f * _e170.botNeck) * _e173) / _e175));
    let _e179 = yBot;
    let _e180 = p_19;
    let _e184 = slopeBot;
    let _e185 = slopeBot;
    dBot = ((_e179 - _e180.y) / sqrt((1f + (_e184 * _e185))));
    let _e191 = p_19;
    let _e194 = hg;
    dSide = (abs(_e191.x) - (_e194 + 0.005f));
    let _e199 = dTop;
    let _e200 = dBot;
    let _e202 = smax(_e199, _e200, 0.006f);
    d2D = _e202;
    let _e204 = d2D;
    let _e205 = dSide;
    let _e207 = smax(_e204, _e205, 0.004f);
    d2D = _e207;
    let _e208 = p_19;
    dZ_1 = (abs(_e208.z) - 0.8815f);
    let _e216 = d2D;
    let _e217 = dZ_1;
    let _e219 = smax(_e216, _e217, 0.0045f);
    d_3 = _e219;
    let _e221 = d_3;
    return _e221;
}

fn mapHero(p_20: vec3<f32>) -> vec2<f32> {
    var p_21: vec3<f32>;
    var jp_7: JointParams;
    var dConcrete: f32;
    var local: f32;
    var matConcrete: f32;
    var res: vec2<f32>;
    var dSeal: f32;
    var dRod: f32;

    p_21 = p_20;
    let _e22 = getJointParams();
    jp_7 = _e22;
    let _e24 = p_21;
    let _e25 = jp_7;
    let _e26 = sdConcreteSlabs(_e24, _e25);
    dConcrete = _e26;
    let _e28 = p_21;
    if (_e28.z > 0.868f) {
        local = MAT_CONCRETE_CUT;
    } else {
        local = MAT_CONCRETE_TOP;
    }
    let _e35 = local;
    matConcrete = _e35;
    let _e37 = dConcrete;
    let _e38 = matConcrete;
    res = vec2<f32>(_e37, _e38);
    let _e41 = p_21;
    let _e44 = jp_7;
    let _e49 = p_21;
    if ((abs(_e41.x) < (_e44.halfGap + 0.08f)) && (abs(_e49.z) < 0.96f)) {
        {
            let _e57 = p_21;
            let _e58 = jp_7;
            let _e59 = sdSealantBead(_e57, _e58);
            dSeal = _e59;
            let _e61 = dSeal;
            let _e62 = res;
            if (_e61 < _e62.x) {
                {
                    let _e65 = dSeal;
                    res = vec2<f32>(_e65, MAT_SEALANT);
                }
            }
            let _e67 = p_21;
            let _e68 = jp_7;
            let _e69 = sdBackerRod(_e67, _e68);
            dRod = _e69;
            let _e71 = dRod;
            let _e72 = res;
            if (_e71 < _e72.x) {
                {
                    let _e75 = dRod;
                    res = vec2<f32>(_e75, MAT_BACKER_ROD);
                }
            }
        }
    }
    let _e77 = res;
    return _e77;
}

fn calcNormal(p_22: vec3<f32>) -> vec3<f32> {
    var p_23: vec3<f32>;
    var e: f32 = 0.00075f;
    var k_4: vec2<f32> = vec2<f32>(1f, -1f);

    p_23 = p_22;
    let _e29 = k_4;
    let _e31 = p_23;
    let _e32 = k_4;
    let _e34 = e;
    let _e37 = mapHero((_e31 + (_e32.xyy * _e34)));
    let _e40 = k_4;
    let _e42 = p_23;
    let _e43 = k_4;
    let _e45 = e;
    let _e48 = mapHero((_e42 + (_e43.yyx * _e45)));
    let _e52 = k_4;
    let _e54 = p_23;
    let _e55 = k_4;
    let _e57 = e;
    let _e60 = mapHero((_e54 + (_e55.yxy * _e57)));
    let _e64 = k_4;
    let _e66 = p_23;
    let _e67 = k_4;
    let _e69 = e;
    let _e72 = mapHero((_e66 + (_e67.xxx * _e69)));
    return normalize(((((_e29.xyy * _e37.x) + (_e40.yyx * _e48.x)) + (_e52.yxy * _e60.x)) + (_e64.xxx * _e72.x)));
}

fn softShadow(ro: vec3<f32>, rd: vec3<f32>, k_5: f32) -> f32 {
    var ro_1: vec3<f32>;
    var rd_1: vec3<f32>;
    var k_6: f32;
    var res_1: f32 = 1f;
    var t_1: f32 = 0.025f;
    var i_5: i32 = 0i;
    var h_1: f32;

    ro_1 = ro;
    rd_1 = rd;
    k_6 = k_5;
    loop {
        let _e32 = i_5;
        if !((_e32 < 48i)) {
            break;
        }
        {
            let _e39 = ro_1;
            let _e40 = rd_1;
            let _e41 = t_1;
            let _e44 = mapHero((_e39 + (_e40 * _e41)));
            h_1 = _e44.x;
            let _e47 = h_1;
            if (_e47 < 0.0007f) {
                return 0f;
            }
            let _e51 = res_1;
            let _e52 = k_6;
            let _e53 = h_1;
            let _e55 = t_1;
            res_1 = min(_e51, ((_e52 * _e53) / _e55));
            let _e58 = t_1;
            let _e59 = h_1;
            t_1 = (_e58 + max(_e59, 0.015f));
            let _e63 = t_1;
            if (_e63 > 5.5f) {
                break;
            }
        }
        continuing {
            let _e36 = i_5;
            i_5 = (_e36 + 1i);
        }
    }
    let _e66 = res_1;
    return clamp(_e66, 0f, 1f);
}

fn calcAO(p_24: vec3<f32>, n_1: vec3<f32>) -> f32 {
    var p_25: vec3<f32>;
    var n_2: vec3<f32>;
    var occ: f32 = 0f;
    var sca: f32 = 1f;
    var i_6: i32 = 0i;
    var h_2: f32;
    var sp: vec3<f32>;
    var d_4: f32;

    p_25 = p_24;
    n_2 = n_1;
    loop {
        let _e30 = i_6;
        if !((_e30 < 5i)) {
            break;
        }
        {
            let _e39 = i_6;
            h_2 = (0.015f + (0.055f * f32(_e39)));
            let _e44 = p_25;
            let _e45 = n_2;
            let _e46 = h_2;
            sp = (_e44 + (_e45 * _e46));
            let _e50 = sp;
            let _e51 = mapHero(_e50);
            let _e53 = sp;
            d_4 = min(_e51.x, _e53.y);
            let _e57 = occ;
            let _e58 = h_2;
            let _e59 = d_4;
            let _e61 = sca;
            occ = (_e57 + ((_e58 - _e59) * _e61));
            let _e64 = sca;
            sca = (_e64 * 0.72f);
        }
        continuing {
            let _e34 = i_6;
            i_6 = (_e34 + 1i);
        }
    }
    let _e69 = occ;
    return clamp((1f - (2.6f * _e69)), 0.14f, 1f);
}

fn evalStudioEnv(rd_2: vec3<f32>, lightMode: i32) -> vec3<f32> {
    var rd_3: vec3<f32>;
    var lightMode_1: i32;
    var d_5: vec3<f32>;
    var up: f32;
    var skyBot: vec3<f32> = vec3<f32>(0.11f, 0.115f, 0.125f);
    var skyMid: vec3<f32> = vec3<f32>(0.24f, 0.25f, 0.27f);
    var skyTop: vec3<f32> = vec3<f32>(0.32f, 0.34f, 0.37f);
    var col: vec3<f32>;
    var uv: vec2<f32>;
    var box: vec2<f32>;
    var softTop: f32;
    var local_1: vec3<f32>;
    var topTint: vec3<f32>;
    var local_2: f32;
    var topGain: f32;
    var keyBoxDir: vec3<f32> = vec3<f32>(-0.621119f, 0.6611912f, 0.42075804f);
    var keyTint: vec3<f32> = vec3<f32>(1.06f, 1.01f, 0.95f);
    var keyGain: f32 = 2.15f;
    var keyDot: f32;
    var keyPanel: f32;
    var fillDir: vec3<f32> = vec3<f32>(0.78140783f, 0.42075807f, 0.46083027f);
    var local_3: vec3<f32>;
    var fillTint: vec3<f32>;
    var fillPanel: f32;
    var rimDir: vec3<f32> = vec3<f32>(0.1797844f, 0.47942504f, -0.8589699f);
    var local_4: vec3<f32>;
    var rimTint: vec3<f32>;
    var rimPanel: f32;
    var local_5: f32;
    var negFlagL: f32;
    var negFlagR: f32;

    rd_3 = rd_2;
    lightMode_1 = lightMode;
    let _e24 = rd_3;
    d_5 = normalize(_e24);
    let _e27 = d_5;
    up = clamp(((_e27.y * 0.5f) + 0.5f), 0f, 1f);
    let _e52 = lightMode_1;
    if (_e52 == 1i) {
        {
            skyBot = vec3(0.12f);
            skyMid = vec3(0.26f);
            skyTop = vec3(0.35f);
        }
    } else {
        let _e61 = lightMode_1;
        if (_e61 == 2i) {
            {
                skyBot = vec3<f32>(0.08f, 0.085f, 0.095f);
                skyMid = vec3<f32>(0.17f, 0.18f, 0.2f);
                skyTop = vec3<f32>(0.24f, 0.25f, 0.28f);
            }
        } else {
            let _e76 = lightMode_1;
            if (_e76 == 3i) {
                {
                    skyBot = vec3<f32>(0.08f, 0.09f, 0.105f);
                    skyMid = vec3<f32>(0.18f, 0.19f, 0.22f);
                    skyTop = vec3<f32>(0.26f, 0.28f, 0.32f);
                }
            }
        }
    }
    let _e91 = skyBot;
    let _e92 = skyMid;
    let _e95 = up;
    col = mix(_e91, _e92, vec3(smoothstep(0.35f, 0.58f, _e95)));
    let _e100 = col;
    let _e101 = skyTop;
    let _e104 = up;
    col = mix(_e100, _e101, vec3(smoothstep(0.58f, 0.95f, _e104)));
    let _e108 = d_5;
    if (_e108.y > 0.22f) {
        {
            let _e112 = d_5;
            let _e114 = d_5;
            uv = (_e112.xz / vec2((_e114.y + 0.001f)));
            let _e127 = uv;
            box = smoothstep(vec2<f32>(1.15f, 0.72f), vec2<f32>(0.78f, 0.42f), abs((_e127 - vec2<f32>(-0.15f, 0.1f))));
            let _e136 = box;
            let _e138 = box;
            softTop = (_e136.x * _e138.y);
            let _e142 = lightMode_1;
            if (_e142 == 1i) {
                local_1 = vec3(1f);
            } else {
                local_1 = vec3<f32>(1.02f, 1f, 0.97f);
            }
            let _e152 = local_1;
            topTint = _e152;
            let _e154 = lightMode_1;
            if (_e154 == 2i) {
                local_2 = 0.55f;
            } else {
                local_2 = 1.05f;
            }
            let _e160 = local_2;
            topGain = _e160;
            let _e162 = col;
            let _e163 = topTint;
            let _e164 = softTop;
            let _e166 = topGain;
            col = (_e162 + ((_e163 * _e164) * _e166));
        }
    }
    let _e187 = lightMode_1;
    if (_e187 == 1i) {
        {
            keyTint = vec3(1f);
            keyGain = 2.05f;
        }
    } else {
        let _e193 = lightMode_1;
        if (_e193 == 2i) {
            {
                keyBoxDir = vec3<f32>(-0.9030757f, 0.26088852f, 0.34116194f);
                keyTint = vec3<f32>(1.08f, 0.99f, 0.89f);
                keyGain = 2.65f;
            }
        } else {
            let _e211 = lightMode_1;
            if (_e211 == 3i) {
                {
                    keyBoxDir = vec3<f32>(-0.22097443f, 0.5223032f, -0.823632f);
                    keyTint = vec3<f32>(1.05f, 1.02f, 0.98f);
                    keyGain = 3.1f;
                }
            }
        }
    }
    let _e230 = d_5;
    let _e231 = keyBoxDir;
    keyDot = dot(_e230, _e231);
    let _e236 = keyDot;
    keyPanel = smoothstep(0.84f, 0.96f, _e236);
    let _e239 = col;
    let _e240 = keyTint;
    let _e241 = keyPanel;
    let _e243 = keyGain;
    col = (_e239 + ((_e240 * _e241) * _e243));
    let _e256 = lightMode_1;
    if (_e256 == 1i) {
        local_3 = vec3(0.85f);
    } else {
        local_3 = vec3<f32>(0.78f, 0.86f, 0.98f);
    }
    let _e266 = local_3;
    fillTint = _e266;
    let _e270 = d_5;
    let _e271 = fillDir;
    fillPanel = smoothstep(0.76f, 0.93f, dot(_e270, _e271));
    let _e275 = col;
    let _e276 = fillTint;
    let _e277 = fillPanel;
    col = (_e275 + ((_e276 * _e277) * 0.92f));
    let _e293 = lightMode_1;
    if (_e293 == 1i) {
        local_4 = vec3(0.95f);
    } else {
        local_4 = vec3<f32>(0.92f, 0.96f, 1.04f);
    }
    let _e303 = local_4;
    rimTint = _e303;
    let _e307 = d_5;
    let _e308 = rimDir;
    rimPanel = smoothstep(0.86f, 0.97f, dot(_e307, _e308));
    let _e312 = col;
    let _e313 = rimTint;
    let _e314 = rimPanel;
    let _e316 = lightMode_1;
    if (_e316 == 3i) {
        local_5 = 1.8f;
    } else {
        local_5 = 1.05f;
    }
    let _e322 = local_5;
    col = (_e312 + ((_e313 * _e314) * _e322));
    let _e327 = d_5;
    negFlagL = smoothstep(0.78f, 0.93f, dot(_e327, vec3<f32>(-0.92533606f, 0.14081201f, -0.35203f)));
    let _e344 = d_5;
    negFlagR = smoothstep(0.8f, 0.94f, dot(_e344, vec3<f32>(0.9435925f, 0.08030574f, -0.32122296f)));
    let _e358 = col;
    let _e361 = negFlagL;
    col = (_e358 * (1f - (0.58f * _e361)));
    let _e365 = col;
    let _e368 = negFlagR;
    col = (_e365 * (1f - (0.48f * _e368)));
    let _e372 = col;
    return _e372;
}

fn D_GGX(NoH: f32, a_6: f32) -> f32 {
    var NoH_1: f32;
    var a_7: f32;
    var a2_: f32;
    var d_6: f32;

    NoH_1 = NoH;
    a_7 = a_6;
    let _e24 = a_7;
    let _e25 = a_7;
    a2_ = (_e24 * _e25);
    let _e28 = NoH_1;
    let _e29 = NoH_1;
    let _e31 = a2_;
    d_6 = (((_e28 * _e29) * (_e31 - 1f)) + 1f);
    let _e38 = a2_;
    let _e39 = d_6;
    let _e41 = d_6;
    return (_e38 / (((PI * _e39) * _e41) + 0.000001f));
}

fn G_SchlickGGX(NoV: f32, NoL: f32, rough: f32) -> f32 {
    var NoV_1: f32;
    var NoL_1: f32;
    var rough_1: f32;
    var r_3: f32;
    var k_7: f32;
    var gv: f32;
    var gl: f32;

    NoV_1 = NoV;
    NoL_1 = NoL;
    rough_1 = rough;
    let _e26 = rough_1;
    r_3 = (_e26 + 1f);
    let _e30 = r_3;
    let _e31 = r_3;
    k_7 = ((_e30 * _e31) / 8f);
    let _e36 = NoV_1;
    let _e37 = NoV_1;
    let _e39 = k_7;
    let _e42 = k_7;
    gv = (_e36 / ((_e37 * (1f - _e39)) + _e42));
    let _e46 = NoL_1;
    let _e47 = NoL_1;
    let _e49 = k_7;
    let _e52 = k_7;
    gl = (_e46 / ((_e47 * (1f - _e49)) + _e52));
    let _e56 = gv;
    let _e57 = gl;
    return (_e56 * _e57);
}

fn F_Schlick(cosTheta: f32, F0_: vec3<f32>) -> vec3<f32> {
    var cosTheta_1: f32;
    var F0_1: vec3<f32>;

    cosTheta_1 = cosTheta;
    F0_1 = F0_;
    let _e24 = F0_1;
    let _e26 = F0_1;
    let _e30 = cosTheta_1;
    return (_e24 + ((vec3(1f) - _e26) * pow(clamp((1f - _e30), 0f, 1f), 5f)));
}

fn shadePBR(N: vec3<f32>, V: vec3<f32>, L: vec3<f32>, lightCol: vec3<f32>, albedo: vec3<f32>, roughness: f32, F0_2: vec3<f32>, clearcoat: f32, clearcoatRough: f32) -> vec3<f32> {
    var N_1: vec3<f32>;
    var V_1: vec3<f32>;
    var L_1: vec3<f32>;
    var lightCol_1: vec3<f32>;
    var albedo_1: vec3<f32>;
    var roughness_1: f32;
    var F0_3: vec3<f32>;
    var clearcoat_1: f32;
    var clearcoatRough_1: f32;
    var NoL_2: f32;
    var NoV_2: f32;
    var H: vec3<f32>;
    var NoH_2: f32;
    var VoH: f32;
    var a_8: f32;
    var D: f32;
    var G: f32;
    var F: vec3<f32>;
    var spec: vec3<f32>;
    var kD: vec3<f32>;
    var diff: vec3<f32>;
    var outCol: vec3<f32>;
    var ca: f32;
    var cD: f32;
    var cG: f32;
    var cF: f32;
    var cSpec: f32;

    N_1 = N;
    V_1 = V;
    L_1 = L;
    lightCol_1 = lightCol;
    albedo_1 = albedo;
    roughness_1 = roughness;
    F0_3 = F0_2;
    clearcoat_1 = clearcoat;
    clearcoatRough_1 = clearcoatRough;
    let _e38 = N_1;
    let _e39 = L_1;
    NoL_2 = max(dot(_e38, _e39), 0f);
    let _e44 = NoL_2;
    if (_e44 <= 0f) {
        return vec3(0f);
    }
    let _e49 = N_1;
    let _e50 = V_1;
    NoV_2 = max(dot(_e49, _e50), 0.001f);
    let _e55 = V_1;
    let _e56 = L_1;
    H = normalize((_e55 + _e56));
    let _e60 = N_1;
    let _e61 = H;
    NoH_2 = max(dot(_e60, _e61), 0f);
    let _e66 = V_1;
    let _e67 = H;
    VoH = max(dot(_e66, _e67), 0f);
    let _e72 = roughness_1;
    let _e73 = roughness_1;
    a_8 = max((_e72 * _e73), 0.004f);
    let _e78 = NoH_2;
    let _e79 = a_8;
    let _e80 = D_GGX(_e78, _e79);
    D = _e80;
    let _e82 = NoV_2;
    let _e83 = NoL_2;
    let _e84 = roughness_1;
    let _e85 = G_SchlickGGX(_e82, _e83, _e84);
    G = _e85;
    let _e87 = VoH;
    let _e88 = F0_3;
    let _e89 = F_Schlick(_e87, _e88);
    F = _e89;
    let _e91 = D;
    let _e92 = G;
    let _e94 = F;
    let _e97 = NoV_2;
    let _e99 = NoL_2;
    spec = (((_e91 * _e92) * _e94) / vec3((((4f * _e97) * _e99) + 0.001f)));
    let _e108 = F;
    kD = (vec3(1f) - _e108);
    let _e111 = kD;
    let _e112 = albedo_1;
    diff = ((_e111 * _e112) / vec3(3.1415927f));
    let _e118 = diff;
    let _e119 = spec;
    let _e121 = lightCol_1;
    let _e123 = NoL_2;
    outCol = (((_e118 + _e119) * _e121) * _e123);
    let _e126 = clearcoat_1;
    if (_e126 > 0.001f) {
        {
            let _e129 = clearcoatRough_1;
            let _e130 = clearcoatRough_1;
            ca = max((_e129 * _e130), 0.003f);
            let _e135 = NoH_2;
            let _e136 = ca;
            let _e137 = D_GGX(_e135, _e136);
            cD = _e137;
            let _e139 = NoV_2;
            let _e140 = NoL_2;
            let _e141 = clearcoatRough_1;
            let _e142 = G_SchlickGGX(_e139, _e140, _e141);
            cG = _e142;
            let _e147 = VoH;
            cF = (0.04f + (0.96f * pow(clamp((1f - _e147), 0f, 1f), 5f)));
            let _e157 = cD;
            let _e158 = cG;
            let _e160 = cF;
            let _e163 = NoV_2;
            let _e165 = NoL_2;
            cSpec = (((_e157 * _e158) * _e160) / (((4f * _e163) * _e165) + 0.001f));
            let _e171 = outCol;
            let _e172 = cSpec;
            let _e173 = clearcoat_1;
            let _e176 = lightCol_1;
            let _e178 = NoL_2;
            outCol = (_e171 + ((vec3((_e172 * _e173)) * _e176) * _e178));
        }
    }
    let _e181 = outCol;
    return _e181;
}

fn evalMaterial(p_26: vec3<f32>, N_2: vec3<f32>, matID: f32, isBench: bool, jp_8: JointParams) -> SurfaceMat {
    var p_27: vec3<f32>;
    var N_3: vec3<f32>;
    var matID_1: f32;
    var isBench_1: bool;
    var jp_9: JointParams;
    var m_1: SurfaceMat;
    var g1_: f32;
    var g2_: f32;
    var rad: f32;
    var vig: f32;
    var local_6: vec3<f32>;
    var baseBench: vec3<f32>;
    var lx_1: f32;
    var topMask: f32;
    var edgerMask: f32;
    var broomMask_1: f32;
    var macroMot: f32;
    var medGrit: f32;
    var fineSand: f32;
    var microSpeck: f32;
    var bWarp: f32;
    var b1_: f32;
    var b2_: f32;
    var broomGroove: f32;
    var pore: f32;
    var local_7: vec3<f32>;
    var baseCol: vec3<f32>;
    var edgerCol: vec3<f32>;
    var col_1: vec3<f32>;
    var jointEdge: f32;
    var bump: vec3<f32>;
    var bGradZ: f32;
    var uv_1: vec2<f32>;
    var vCoarse: vec3<f32>;
    var vFine: vec3<f32>;
    var edgeCoarse: f32;
    var edgeFine: f32;
    var isCoarseStone: f32;
    var isFineStone: f32;
    var mortarNoise: f32;
    var fineGrain: f32;
    var local_8: vec3<f32>;
    var mortarCol: vec3<f32>;
    var stoneSeed: f32;
    var stoneCol: vec3<f32>;
    var local_9: vec3<f32>;
    var fineStoneCol: vec3<f32>;
    var col_2: vec3<f32>;
    var bughole: f32;
    var sawKerf: f32;
    var mortarRoughMask: f32;
    var gB: vec2<f32>;
    var t_2: f32;
    var centerNeck: f32;
    var stretch: f32;
    var topMask_1: f32;
    var cutMask: f32;
    var toolStreak: f32;
    var microRubber: f32;
    var local_10: vec3<f32>;
    var baseSeal: vec3<f32>;
    var bump_1: vec3<f32> = vec3(0f);
    var cutMask_1: f32;
    var foamUV: vec2<f32>;
    var vCell1_: vec3<f32>;
    var vCell2_: vec3<f32>;
    var cellWall1_: f32;
    var cellWall2_: f32;
    var cellDimple: f32;
    var local_11: vec3<f32>;
    var foamCol: vec3<f32>;
    var cGrad: vec2<f32>;

    p_27 = p_26;
    N_3 = N_2;
    matID_1 = matID;
    isBench_1 = isBench;
    jp_9 = jp_8;
    m_1.albedo = vec3(0.5f);
    m_1.roughness = 0.7f;
    m_1.F0_ = vec3(0.04f);
    m_1.clearcoat = 0f;
    m_1.clearcoatRough = 0.2f;
    let _e44 = N_3;
    m_1.N = _e44;
    let _e45 = isBench_1;
    if _e45 {
        {
            let _e46 = p_27;
            let _e50 = fbm2_((_e46.xz * 2.2f));
            g1_ = _e50;
            let _e52 = p_27;
            let _e56 = vnoise2_((_e52.xz * 24f));
            g2_ = _e56;
            let _e58 = p_27;
            rad = length(_e58.xz);
            let _e64 = rad;
            vig = smoothstep(4.6f, 0.6f, _e64);
            let _e67 = u.light_mode;
            if (_e67 == 1i) {
                local_6 = vec3(0.24f);
            } else {
                local_6 = vec3<f32>(0.245f, 0.242f, 0.238f);
            }
            let _e77 = local_6;
            baseBench = _e77;
            let _e80 = baseBench;
            let _e83 = g1_;
            let _e87 = g2_;
            let _e93 = vig;
            m_1.albedo = ((_e80 * ((0.86f + (0.16f * _e83)) + (0.03f * _e87))) * mix(0.68f, 1f, _e93));
            let _e99 = g1_;
            m_1.roughness = (0.66f + (0.12f * _e99));
            m_1.F0_ = vec3(0.035f);
            let _e105 = m_1;
            return _e105;
        }
    }
    let _e106 = matID_1;
    if (_e106 == MAT_CONCRETE_TOP) {
        {
            let _e108 = p_27;
            let _e111 = jp_9;
            lx_1 = max((abs(_e108.x) - _e111.halfGap), 0f);
            let _e119 = N_3;
            topMask = smoothstep(0.65f, 0.92f, _e119.y);
            let _e126 = lx_1;
            let _e129 = topMask;
            edgerMask = ((1f - smoothstep(0.085f, 0.125f, _e126)) * _e129);
            let _e134 = lx_1;
            let _e136 = topMask;
            broomMask_1 = (smoothstep(0.095f, 0.14f, _e134) * _e136);
            let _e139 = p_27;
            let _e142 = fbm3_((_e139 * 3.8f));
            macroMot = _e142;
            let _e144 = p_27;
            let _e147 = fbm3_((_e144 * 18f));
            medGrit = _e147;
            let _e149 = p_27;
            let _e152 = vnoise3_((_e149 * 68f));
            fineSand = _e152;
            let _e154 = p_27;
            let _e158 = hash13_(floor((_e154 * 180f)));
            microSpeck = _e158;
            let _e160 = p_27;
            let _e164 = p_27;
            let _e169 = fbm2_(vec2<f32>((_e160.x * 2.5f), (_e164.z * 9f)));
            bWarp = (_e169 * 2.4f);
            let _e173 = p_27;
            let _e177 = bWarp;
            b1_ = sin(((_e173.z * 165f) + _e177));
            let _e181 = p_27;
            let _e185 = p_27;
            let _e189 = p_27;
            let _e194 = vnoise2_(vec2<f32>((_e185.x * 8f), (_e189.z * 32f)));
            b2_ = sin(((_e181.z * 320f) + (_e194 * 3.1f)));
            let _e200 = b1_;
            let _e203 = b2_;
            let _e207 = broomMask_1;
            broomGroove = (((_e200 * 0.62f) + (_e203 * 0.38f)) * _e207);
            let _e212 = p_27;
            let _e215 = vnoise3_((_e212 * 52f));
            pore = smoothstep(0.84f, 0.93f, _e215);
            let _e218 = u.light_mode;
            if (_e218 == 1i) {
                local_7 = vec3(0.48f);
            } else {
                local_7 = vec3<f32>(0.505f, 0.492f, 0.468f);
            }
            let _e228 = local_7;
            baseCol = _e228;
            let _e230 = baseCol;
            edgerCol = (_e230 * 0.93f);
            let _e234 = baseCol;
            let _e235 = edgerCol;
            let _e236 = edgerMask;
            col_1 = mix(_e234, _e235, vec3(_e236));
            let _e240 = col_1;
            let _e243 = macroMot;
            let _e247 = medGrit;
            let _e251 = fineSand;
            col_1 = (_e240 * (((0.88f + (0.18f * _e243)) + (0.08f * _e247)) + (0.05f * _e251)));
            let _e255 = col_1;
            let _e256 = microSpeck;
            col_1 = (_e255 + vec3(((_e256 - 0.5f) * 0.045f)));
            let _e263 = col_1;
            let _e266 = broomGroove;
            col_1 = (_e263 * (1f - ((0.065f * _e266) * 0.5f)));
            let _e272 = col_1;
            let _e275 = pore;
            col_1 = (_e272 * (1f - (0.22f * _e275)));
            let _e281 = lx_1;
            let _e289 = p_27;
            jointEdge = (smoothstep(0.06f, 0f, _e281) * smoothstep(0.47000003f, 0.68f, _e289.y));
            let _e294 = col_1;
            let _e297 = jointEdge;
            col_1 = (_e294 * (1f - (0.09f * _e297)));
            let _e301 = p_27;
            let _e309 = vnoise3_(((_e301 * 54f) + vec3<f32>(1.7f, 0f, 0f)));
            let _e310 = p_27;
            let _e318 = vnoise3_(((_e310 * 54f) - vec3<f32>(1.7f, 0f, 0f)));
            let _e320 = p_27;
            let _e328 = vnoise3_(((_e320 * 54f) + vec3<f32>(0f, 1.7f, 0f)));
            let _e329 = p_27;
            let _e337 = vnoise3_(((_e329 * 54f) - vec3<f32>(0f, 1.7f, 0f)));
            let _e339 = p_27;
            let _e347 = vnoise3_(((_e339 * 54f) + vec3<f32>(0f, 0f, 1.7f)));
            let _e348 = p_27;
            let _e356 = vnoise3_(((_e348 * 54f) - vec3<f32>(0f, 0f, 1.7f)));
            bump = (vec3<f32>((_e309 - _e318), (_e328 - _e337), (_e347 - _e356)) * 0.16f);
            let _e362 = p_27;
            let _e366 = bWarp;
            let _e371 = p_27;
            let _e381 = broomMask_1;
            bGradZ = (((cos(((_e362.z * 165f) + _e366)) * 0.62f) + (cos(((_e371.z * 320f) + 1f)) * 0.38f)) * _e381);
            let _e385 = bump;
            let _e387 = bGradZ;
            bump.z = (_e385.z + (_e387 * 0.22f));
            let _e391 = bump;
            let _e392 = N_3;
            let _e393 = bump;
            let _e394 = N_3;
            bump = (_e391 - (_e392 * dot(_e393, _e394)));
            let _e399 = N_3;
            let _e400 = bump;
            m_1.N = normalize((_e399 + _e400));
            let _e404 = col_1;
            m_1.albedo = clamp(_e404, vec3(0.12f), vec3(0.78f));
            let _e413 = edgerMask;
            let _e417 = fineSand;
            m_1.roughness = clamp((mix(0.86f, 0.74f, _e413) + (0.08f * (1f - _e417))), 0.68f, 0.95f);
            m_1.F0_ = vec3(0.035f);
            let _e427 = m_1;
            return _e427;
        }
    }
    let _e428 = matID_1;
    if (_e428 == MAT_CONCRETE_CUT) {
        {
            let _e430 = p_27;
            uv_1 = _e430.xy;
            let _e433 = uv_1;
            let _e440 = voronoi2_(((_e433 * 13.5f) + vec2<f32>(3.1f, 1.7f)));
            vCoarse = _e440;
            let _e442 = uv_1;
            let _e449 = voronoi2_(((_e442 * 32f) + vec2<f32>(7.4f, 2.9f)));
            vFine = _e449;
            let _e451 = vCoarse;
            let _e453 = vCoarse;
            edgeCoarse = (_e451.y - _e453.x);
            let _e457 = vFine;
            let _e459 = vFine;
            edgeFine = (_e457.y - _e459.x);
            let _e464 = vCoarse;
            let _e469 = edgeCoarse;
            isCoarseStone = (step(0.52f, _e464.z) * smoothstep(0.04f, 0.14f, _e469));
            let _e474 = vFine;
            let _e479 = edgeFine;
            let _e483 = isCoarseStone;
            isFineStone = ((step(0.45f, _e474.z) * smoothstep(0.05f, 0.16f, _e479)) * (1f - _e483));
            let _e487 = uv_1;
            let _e490 = fbm2_((_e487 * 16f));
            mortarNoise = _e490;
            let _e492 = uv_1;
            let _e495 = vnoise2_((_e492 * 85f));
            fineGrain = _e495;
            let _e497 = u.light_mode;
            if (_e497 == 1i) {
                let _e504 = mortarNoise;
                local_8 = (vec3(0.4f) * (0.9f + (0.18f * _e504)));
            } else {
                let _e514 = mortarNoise;
                local_8 = (vec3<f32>(0.425f, 0.415f, 0.398f) * (0.9f + (0.18f * _e514)));
            }
            let _e519 = local_8;
            mortarCol = _e519;
            let _e521 = vCoarse;
            stoneSeed = fract((_e521.z * 17.31f));
            let _e528 = u.light_mode;
            if (_e528 == 1i) {
                {
                    let _e533 = stoneSeed;
                    stoneCol = vec3(mix(0.16f, 0.62f, _e533));
                }
            } else {
                let _e536 = stoneSeed;
                if (_e536 < 0.32f) {
                    {
                        stoneCol = vec3<f32>(0.24f, 0.25f, 0.27f);
                    }
                } else {
                    let _e543 = stoneSeed;
                    if (_e543 < 0.65f) {
                        {
                            stoneCol = vec3<f32>(0.52f, 0.48f, 0.42f);
                        }
                    } else {
                        let _e550 = stoneSeed;
                        if (_e550 < 0.86f) {
                            {
                                stoneCol = vec3<f32>(0.36f, 0.34f, 0.33f);
                            }
                        } else {
                            {
                                stoneCol = vec3<f32>(0.64f, 0.61f, 0.56f);
                            }
                        }
                    }
                }
            }
            let _e561 = stoneCol;
            let _e564 = uv_1;
            let _e567 = vCoarse;
            let _e573 = vnoise2_(((_e564 * 42f) + vec2((_e567.z * 11f))));
            stoneCol = (_e561 * (0.88f + (0.22f * _e573)));
            let _e577 = u.light_mode;
            if (_e577 == 1i) {
                let _e582 = vFine;
                local_9 = vec3(mix(0.22f, 0.56f, fract((_e582.z * 11.7f))));
            } else {
                let _e597 = vFine;
                local_9 = mix(vec3<f32>(0.3f, 0.29f, 0.28f), vec3<f32>(0.55f, 0.51f, 0.45f), vec3(fract((_e597.z * 11.7f))));
            }
            let _e605 = local_9;
            fineStoneCol = _e605;
            let _e607 = mortarCol;
            col_2 = _e607;
            let _e609 = col_2;
            let _e610 = fineStoneCol;
            let _e611 = isFineStone;
            col_2 = mix(_e609, _e610, vec3((_e611 * 0.82f)));
            let _e616 = col_2;
            let _e617 = stoneCol;
            let _e618 = isCoarseStone;
            col_2 = mix(_e616, _e617, vec3((_e618 * 0.94f)));
            let _e625 = uv_1;
            let _e631 = vnoise2_(((_e625 * 28f) + vec2(4.3f)));
            let _e634 = isCoarseStone;
            bughole = (smoothstep(0.86f, 0.94f, _e631) * (1f - _e634));
            let _e638 = col_2;
            let _e641 = bughole;
            col_2 = (_e638 * (1f - (0.52f * _e641)));
            let _e645 = uv_1;
            let _e649 = uv_1;
            sawKerf = (sin((((_e645.x * 0.7f) + (_e649.y * 0.7f)) * 240f)) * 0.015f);
            let _e660 = col_2;
            let _e661 = sawKerf;
            col_2 = (_e660 + vec3(_e661));
            let _e666 = isCoarseStone;
            let _e670 = isFineStone;
            mortarRoughMask = ((1f - (0.72f * _e666)) - (0.35f * _e670));
            let _e674 = uv_1;
            let _e681 = vnoise2_(((_e674 * 72f) + vec2<f32>(0.05f, 0f)));
            let _e682 = uv_1;
            let _e689 = vnoise2_(((_e682 * 72f) - vec2<f32>(0.05f, 0f)));
            let _e691 = uv_1;
            let _e698 = vnoise2_(((_e691 * 72f) + vec2<f32>(0f, 0.05f)));
            let _e699 = uv_1;
            let _e706 = vnoise2_(((_e699 * 72f) - vec2<f32>(0f, 0.05f)));
            let _e711 = mortarRoughMask;
            gB = ((vec2<f32>((_e681 - _e689), (_e698 - _e706)) * 0.14f) * _e711);
            let _e715 = N_3;
            let _e716 = gB;
            let _e718 = gB;
            m_1.N = normalize((_e715 + vec3<f32>(_e716.x, _e718.y, 0f)));
            let _e725 = col_2;
            m_1.albedo = clamp(_e725, vec3(0.1f), vec3(0.74f));
            let _e734 = mortarRoughMask;
            let _e737 = fineGrain;
            m_1.roughness = clamp((mix(0.56f, 0.86f, _e734) + (0.04f * _e737)), 0.48f, 0.92f);
            m_1.F0_ = vec3(0.04f);
            let _e746 = m_1;
            return _e746;
        }
    }
    let _e747 = matID_1;
    if (_e747 == MAT_SEALANT) {
        {
            let _e749 = p_27;
            let _e752 = jp_9;
            t_2 = clamp((abs(_e749.x) / _e752.halfGap), 0f, 1f);
            let _e760 = t_2;
            let _e761 = t_2;
            centerNeck = (1f - (_e760 * _e761));
            let _e765 = jp_9;
            let _e767 = centerNeck;
            stretch = (_e765.open * _e767);
            let _e772 = N_3;
            topMask_1 = smoothstep(0.35f, 0.85f, _e772.y);
            let _e778 = N_3;
            cutMask = smoothstep(0.65f, 0.95f, _e778.z);
            let _e782 = p_27;
            let _e786 = p_27;
            let _e790 = p_27;
            let _e795 = vnoise2_(vec2<f32>((_e786.x * 18f), (_e790.z * 4f)));
            toolStreak = ((sin(((_e782.x * 260f) + (_e795 * 1.4f))) * 0.5f) + 0.5f);
            let _e805 = p_27;
            let _e808 = vnoise3_((_e805 * 110f));
            microRubber = _e808;
            let _e810 = u.light_mode;
            if (_e810 == 1i) {
                local_10 = vec3(0.095f);
            } else {
                local_10 = vec3<f32>(0.092f, 0.097f, 0.106f);
            }
            let _e820 = local_10;
            baseSeal = _e820;
            let _e822 = baseSeal;
            let _e823 = baseSeal;
            let _e829 = stretch;
            baseSeal = mix(_e822, ((_e823 * 1.24f) + vec3(0.012f)), vec3((_e829 * 0.65f)));
            let _e834 = baseSeal;
            let _e835 = baseSeal;
            let _e838 = cutMask;
            baseSeal = mix(_e834, (_e835 * 0.86f), vec3((_e838 * 0.5f)));
            let _e847 = toolStreak;
            let _e852 = topMask_1;
            bump_1.x = (((_e847 - 0.5f) * 0.022f) * _e852);
            let _e855 = p_27;
            let _e859 = p_27;
            let _e867 = stretch;
            let _e869 = topMask_1;
            bump_1.z = (((sin(((_e855.z * 42f) + (_e859.x * 8f))) * 0.014f) * _e867) * _e869);
            let _e871 = bump_1;
            let _e872 = microRubber;
            bump_1 = (_e871 + ((vec3(_e872) - vec3(0.5f)) * 0.012f));
            let _e880 = bump_1;
            let _e881 = N_3;
            let _e882 = bump_1;
            let _e883 = N_3;
            bump_1 = (_e880 - (_e881 * dot(_e882, _e883)));
            let _e888 = N_3;
            let _e889 = bump_1;
            m_1.N = normalize((_e888 + _e889));
            let _e893 = baseSeal;
            m_1.albedo = _e893;
            let _e897 = cutMask;
            let _e901 = toolStreak;
            let _e906 = stretch;
            m_1.roughness = ((mix(0.24f, 0.34f, _e897) + (0.03f * (1f - _e901))) - (0.03f * _e906));
            m_1.F0_ = vec3(0.048f);
            let _e915 = cutMask;
            m_1.clearcoat = mix(0.62f, 0.25f, _e915);
            let _e920 = cutMask;
            m_1.clearcoatRough = mix(0.14f, 0.24f, _e920);
            let _e922 = m_1;
            return _e922;
        }
    }
    {
        let _e925 = N_3;
        cutMask_1 = smoothstep(0.65f, 0.95f, _e925.z);
        let _e929 = p_27;
        let _e932 = jp_9;
        foamUV = ((_e929.xy - vec2<f32>(0f, _e932.rodY)) * vec2<f32>(1f, 1f));
        let _e941 = foamUV;
        let _e944 = voronoi2_((_e941 * 58f));
        vCell1_ = _e944;
        let _e946 = foamUV;
        let _e952 = voronoi2_(((_e946 * 125f) + vec2(5.2f)));
        vCell2_ = _e952;
        let _e956 = vCell1_;
        let _e958 = vCell1_;
        cellWall1_ = smoothstep(0.04f, 0.16f, (_e956.y - _e958.x));
        let _e965 = vCell2_;
        let _e967 = vCell2_;
        cellWall2_ = smoothstep(0.05f, 0.18f, (_e965.y - _e967.x));
        let _e975 = cellWall1_;
        let _e979 = cellWall2_;
        let _e984 = cutMask_1;
        cellDimple = mix(1f, (0.72f + ((0.28f * _e975) * (0.85f + (0.15f * _e979)))), _e984);
        let _e987 = u.light_mode;
        if (_e987 == 1i) {
            local_11 = vec3(0.36f);
        } else {
            local_11 = vec3<f32>(0.35f, 0.365f, 0.385f);
        }
        let _e997 = local_11;
        foamCol = _e997;
        let _e999 = foamCol;
        let _e1002 = vCell1_;
        let _e1006 = cellDimple;
        foamCol = (_e999 * ((0.9f + (0.16f * _e1002.z)) * _e1006));
        let _e1009 = foamUV;
        let _e1016 = voronoi2_(((_e1009 + vec2<f32>(0.002f, 0f)) * 58f));
        let _e1018 = vCell1_;
        let _e1021 = foamUV;
        let _e1028 = voronoi2_(((_e1021 + vec2<f32>(0f, 0.002f)) * 58f));
        let _e1030 = vCell1_;
        let _e1036 = cutMask_1;
        cGrad = ((vec2<f32>((_e1016.x - _e1018.x), (_e1028.x - _e1030.x)) * 14f) * _e1036);
        let _e1040 = N_3;
        let _e1041 = cGrad;
        let _e1043 = cGrad;
        m_1.N = normalize((_e1040 + vec3<f32>(_e1041.x, _e1043.y, 0f)));
        let _e1050 = foamCol;
        m_1.albedo = clamp(_e1050, vec3(0.14f), vec3(0.58f));
        let _e1059 = cutMask_1;
        m_1.roughness = mix(0.62f, 0.78f, _e1059);
        m_1.F0_ = vec3(0.036f);
        let _e1067 = cutMask_1;
        m_1.clearcoat = (0.08f * (1f - _e1067));
        m_1.clearcoatRough = 0.35f;
        let _e1072 = m_1;
        return _e1072;
    }
}

fn acesToneMap(x_2: vec3<f32>) -> vec3<f32> {
    var x_3: vec3<f32>;
    var a_9: f32 = 2.51f;
    var b_6: f32 = 0.03f;
    var c: f32 = 2.43f;
    var d_7: f32 = 0.59f;
    var e_1: f32 = 0.14f;

    x_3 = x_2;
    let _e32 = x_3;
    let _e33 = a_9;
    let _e34 = x_3;
    let _e36 = b_6;
    let _e40 = x_3;
    let _e41 = c;
    let _e42 = x_3;
    let _e44 = d_7;
    let _e48 = e_1;
    return clamp(((_e32 * ((_e33 * _e34) + vec3(_e36))) / ((_e40 * ((_e41 * _e42) + vec3(_e44))) + vec3(_e48))), vec3(0f), vec3(1f));
}

fn getLights(mode: i32, keyDir: ptr<function, vec3<f32>>, keyCol: ptr<function, vec3<f32>>, fillDir_1: ptr<function, vec3<f32>>, fillCol: ptr<function, vec3<f32>>, rimDir_1: ptr<function, vec3<f32>>, rimCol: ptr<function, vec3<f32>>) {
    var mode_1: i32;

    mode_1 = mode;
    let _e28 = mode_1;
    if (_e28 == 1i) {
        {
            (*keyDir) = vec3<f32>(-0.5795006f, 0.6954007f, 0.42496708f);
            (*keyCol) = vec3(2.35f);
            (*fillDir_1) = vec3<f32>(0.75939274f, 0.43964842f, 0.47961646f);
            (*fillCol) = vec3(0.72f);
            (*rimDir_1) = vec3<f32>(0.18108982f, 0.50302726f, -0.8450858f);
            (*rimCol) = vec3(0.95f);
            return;
        }
    } else {
        let _e66 = mode_1;
        if (_e66 == 2i) {
            {
                (*keyDir) = vec3<f32>(-0.9113224f, 0.27039236f, 0.3104505f);
                (*keyCol) = vec3<f32>(2.95f, 2.74f, 2.46f);
                (*fillDir_1) = vec3<f32>(0.8f, 0.48f, 0.36f);
                (*fillCol) = vec3<f32>(0.46f, 0.52f, 0.62f);
                (*rimDir_1) = vec3<f32>(0.2409658f, 0.4016097f, -0.8835413f);
                (*rimCol) = vec3<f32>(1.1f, 1.14f, 1.2f);
                return;
            }
        } else {
            let _e110 = mode_1;
            if (_e110 == 3i) {
                {
                    (*keyDir) = vec3<f32>(-0.2404211f, 0.5008773f, -0.8314563f);
                    (*keyCol) = vec3<f32>(3.15f, 3.06f, 2.94f);
                    (*fillDir_1) = vec3<f32>(0.55271494f, 0.46227068f, 0.69340605f);
                    (*fillCol) = vec3<f32>(0.68f, 0.74f, 0.84f);
                    (*rimDir_1) = vec3<f32>(-0.7541975f, 0.42235056f, 0.5027983f);
                    (*rimCol) = vec3<f32>(0.72f, 0.7f, 0.68f);
                    return;
                }
            } else {
                {
                    (*keyDir) = vec3<f32>(-0.5791897f, 0.6990221f, 0.41941327f);
                    (*keyCol) = vec3<f32>(2.48f, 2.38f, 2.24f);
                    (*fillDir_1) = vec3<f32>(0.75939274f, 0.43964842f, 0.47961646f);
                    (*fillCol) = vec3<f32>(0.64f, 0.72f, 0.84f);
                    (*rimDir_1) = vec3<f32>(0.2007138f, 0.48171312f, -0.85303366f);
                    (*rimCol) = vec3<f32>(1.05f, 1.1f, 1.18f);
                    return;
                }
            }
        }
    }
}

fn main_1() {
    var uv_2: vec2<f32>;
    var ro_2: vec3<f32>;
    var ta: vec3<f32>;
    var focal: f32;
    var cw: vec3<f32>;
    var cu: vec3<f32>;
    var cv: vec3<f32>;
    var rd_4: vec3<f32>;
    var t_3: f32 = 0f;
    var tMax: f32 = 14f;
    var hit: bool = false;
    var heroHit: vec2<f32> = vec2<f32>(100000f, 0f);
    var i_7: i32 = 0i;
    var p_28: vec3<f32>;
    var d_8: f32;
    var col_3: vec3<f32>;
    var p_29: vec3<f32>;
    var hFinal: vec2<f32>;
    var dHero: f32;
    var isBench_2: bool;
    var local_12: vec3<f32>;
    var Ngeom: vec3<f32>;
    var V_2: vec3<f32>;
    var jp_10: JointParams;
    var mat: SurfaceMat;
    var N_4: vec3<f32>;
    var keyDir_1: vec3<f32>;
    var keyCol_1: vec3<f32>;
    var fillDir_2: vec3<f32>;
    var fillCol_1: vec3<f32>;
    var rimDir_2: vec3<f32>;
    var rimCol_1: vec3<f32>;
    var shadOrigin: vec3<f32>;
    var shKey: f32;
    var shRim: f32;
    var ao: f32;
    var Lo: vec3<f32> = vec3(0f);
    var envDiff: vec3<f32>;
    var R: vec3<f32>;
    var NoV_3: f32;
    var Fenv: vec3<f32>;
    var envSpecSharp: vec3<f32>;
    var envSpecSoft: vec3<f32>;
    var envSpec: vec3<f32>;
    var specOcc: f32;
    var ambient: vec3<f32>;
    var cF_1: f32;
    var cEnv: vec3<f32>;
    var bounceMask: f32;
    var fog: f32;
    var local_13: f32;
    var exposure: f32;
    var vig_1: f32;
    var lum: f32;

    let _e21 = gl_FragCoord_1;
    let _e24 = u.res;
    let _e28 = u.res;
    uv_2 = ((_e21.xy - (0.5f * _e24.xy)) / vec2(_e28.y));
    let _e36 = u.cam_mode;
    if (_e36 == 1i) {
        {
            ro_2 = vec3<f32>(0.4f, 0.7f, 1.54f);
            ta = vec3<f32>(0f, 0.5f, 0.7f);
            focal = 2.65f;
        }
    } else {
        {
            ro_2 = vec3<f32>(1.14f, 1.2f, 2.34f);
            ta = vec3<f32>(0f, 0.37f, 0.08f);
            focal = 1.95f;
        }
    }
    let _e57 = ta;
    let _e58 = ro_2;
    cw = normalize((_e57 - _e58));
    let _e62 = cw;
    cu = normalize(cross(_e62, vec3<f32>(0f, 1f, 0f)));
    let _e70 = cu;
    let _e71 = cw;
    cv = cross(_e70, _e71);
    let _e74 = uv_2;
    let _e76 = cu;
    let _e78 = uv_2;
    let _e80 = cv;
    let _e83 = focal;
    let _e84 = cw;
    rd_4 = normalize((((_e74.x * _e76) + (_e78.y * _e80)) + (_e83 * _e84)));
    loop {
        let _e101 = i_7;
        if !((_e101 < 128i)) {
            break;
        }
        {
            let _e108 = ro_2;
            let _e109 = rd_4;
            let _e110 = t_3;
            p_28 = (_e108 + (_e109 * _e110));
            let _e114 = p_28;
            let _e115 = mapHero(_e114);
            heroHit = _e115;
            let _e116 = heroHit;
            let _e118 = p_28;
            d_8 = min(_e116.x, _e118.y);
            let _e122 = d_8;
            if (_e122 < 0.0005f) {
                {
                    hit = true;
                    break;
                }
            }
            let _e126 = t_3;
            let _e127 = d_8;
            t_3 = (_e126 + (_e127 * 0.92f));
            let _e131 = t_3;
            let _e132 = tMax;
            if (_e131 > _e132) {
                break;
            }
        }
        continuing {
            let _e105 = i_7;
            i_7 = (_e105 + 1i);
        }
    }
    let _e134 = rd_4;
    let _e135 = u.light_mode;
    let _e136 = evalStudioEnv(_e134, _e135);
    col_3 = _e136;
    let _e138 = hit;
    if _e138 {
        {
            let _e139 = ro_2;
            let _e140 = rd_4;
            let _e141 = t_3;
            p_29 = (_e139 + (_e140 * _e141));
            let _e145 = p_29;
            let _e146 = mapHero(_e145);
            hFinal = _e146;
            let _e148 = hFinal;
            dHero = _e148.x;
            let _e151 = p_29;
            let _e153 = dHero;
            isBench_2 = (_e151.y <= (_e153 + 0.001f));
            let _e158 = isBench_2;
            if _e158 {
                local_12 = vec3<f32>(0f, 1f, 0f);
            } else {
                let _e163 = p_29;
                let _e164 = calcNormal(_e163);
                local_12 = _e164;
            }
            let _e166 = local_12;
            Ngeom = _e166;
            let _e168 = rd_4;
            V_2 = -(_e168);
            let _e171 = getJointParams();
            jp_10 = _e171;
            let _e173 = p_29;
            let _e174 = Ngeom;
            let _e175 = hFinal;
            let _e177 = isBench_2;
            let _e178 = jp_10;
            let _e179 = evalMaterial(_e173, _e174, _e175.y, _e177, _e178);
            mat = _e179;
            let _e181 = mat;
            N_4 = _e181.N;
            let _e190 = u.light_mode;
            getLights(_e190, (&keyDir_1), (&keyCol_1), (&fillDir_2), (&fillCol_1), (&rimDir_2), (&rimCol_1));
            let _e203 = p_29;
            let _e204 = Ngeom;
            shadOrigin = (_e203 + (_e204 * 0.014f));
            let _e209 = shadOrigin;
            let _e210 = keyDir_1;
            let _e212 = softShadow(_e209, _e210, 14f);
            shKey = _e212;
            let _e214 = shadOrigin;
            let _e215 = rimDir_2;
            let _e217 = softShadow(_e214, _e215, 10f);
            shRim = _e217;
            let _e219 = p_29;
            let _e220 = Ngeom;
            let _e221 = calcAO(_e219, _e220);
            ao = _e221;
            let _e226 = Lo;
            let _e227 = N_4;
            let _e228 = V_2;
            let _e229 = keyDir_1;
            let _e230 = keyCol_1;
            let _e231 = mat;
            let _e233 = mat;
            let _e235 = mat;
            let _e237 = mat;
            let _e239 = mat;
            let _e241 = shadePBR(_e227, _e228, _e229, _e230, _e231.albedo, _e233.roughness, _e235.F0_, _e237.clearcoat, _e239.clearcoatRough);
            let _e242 = shKey;
            Lo = (_e226 + (_e241 * _e242));
            let _e245 = Lo;
            let _e246 = N_4;
            let _e247 = V_2;
            let _e248 = fillDir_2;
            let _e249 = fillCol_1;
            let _e250 = mat;
            let _e252 = mat;
            let _e254 = mat;
            let _e256 = mat;
            let _e258 = mat;
            let _e260 = shadePBR(_e246, _e247, _e248, _e249, _e250.albedo, _e252.roughness, _e254.F0_, _e256.clearcoat, _e258.clearcoatRough);
            let _e263 = ao;
            Lo = (_e245 + (_e260 * (0.45f + (0.55f * _e263))));
            let _e268 = Lo;
            let _e269 = N_4;
            let _e270 = V_2;
            let _e271 = rimDir_2;
            let _e272 = rimCol_1;
            let _e273 = mat;
            let _e275 = mat;
            let _e277 = mat;
            let _e279 = mat;
            let _e281 = mat;
            let _e283 = shadePBR(_e269, _e270, _e271, _e272, _e273.albedo, _e275.roughness, _e277.F0_, _e279.clearcoat, _e281.clearcoatRough);
            let _e284 = shRim;
            Lo = (_e268 + (_e283 * _e284));
            let _e287 = N_4;
            let _e288 = u.light_mode;
            let _e289 = evalStudioEnv(_e287, _e288);
            let _e296 = u.light_mode;
            let _e297 = evalStudioEnv(vec3<f32>(0f, 1f, 0f), _e296);
            envDiff = ((_e289 * 0.42f) + (_e297 * 0.16f));
            let _e302 = V_2;
            let _e304 = N_4;
            R = reflect(-(_e302), _e304);
            let _e307 = N_4;
            let _e308 = V_2;
            NoV_3 = max(dot(_e307, _e308), 0.001f);
            let _e313 = NoV_3;
            let _e314 = mat;
            let _e316 = F_Schlick(_e313, _e314.F0_);
            Fenv = _e316;
            let _e318 = R;
            let _e319 = u.light_mode;
            let _e320 = evalStudioEnv(_e318, _e319);
            envSpecSharp = _e320;
            let _e322 = R;
            let _e323 = N_4;
            let _e324 = mat;
            let _e331 = u.light_mode;
            let _e332 = evalStudioEnv(normalize(mix(_e322, _e323, vec3((_e324.roughness * 0.72f)))), _e331);
            envSpecSoft = _e332;
            let _e334 = envSpecSharp;
            let _e335 = envSpecSoft;
            let _e336 = mat;
            envSpec = mix(_e334, _e335, vec3(_e336.roughness));
            let _e341 = ao;
            specOcc = mix(_e341, 1f, 0.35f);
            let _e348 = Fenv;
            let _e350 = mat;
            let _e353 = envDiff;
            let _e355 = ao;
            ambient = ((((vec3(1f) - _e348) * _e350.albedo) * _e353) * _e355);
            let _e358 = ambient;
            let _e359 = Fenv;
            let _e360 = envSpec;
            let _e364 = mat;
            let _e369 = specOcc;
            ambient = (_e358 + ((((_e359 * _e360) * (1f - (0.55f * _e364.roughness))) * _e369) * 0.95f));
            let _e374 = mat;
            if (_e374.clearcoat > 0.001f) {
                {
                    let _e381 = NoV_3;
                    cF_1 = (0.04f + (0.96f * pow(clamp((1f - _e381), 0f, 1f), 5f)));
                    let _e391 = R;
                    let _e392 = u.light_mode;
                    let _e393 = evalStudioEnv(_e391, _e392);
                    cEnv = _e393;
                    let _e395 = ambient;
                    let _e396 = cF_1;
                    let _e397 = mat;
                    let _e401 = cEnv;
                    let _e405 = mat;
                    let _e410 = specOcc;
                    ambient = (_e395 + ((((vec3((_e396 * _e397.clearcoat)) * _e401) * (1f - (0.35f * _e405.clearcoatRough))) * _e410) * 0.85f));
                }
            }
            let _e417 = N_4;
            bounceMask = clamp((0.5f - (0.5f * _e417.y)), 0f, 1f);
            let _e425 = ambient;
            let _e426 = mat;
            let _e433 = bounceMask;
            let _e435 = ao;
            ambient = (_e425 + (((_e426.albedo * vec3<f32>(0.11f, 0.11f, 0.115f)) * _e433) * _e435));
            let _e438 = Lo;
            let _e439 = ambient;
            col_3 = (_e438 + _e439);
            let _e441 = isBench_2;
            if _e441 {
                {
                    let _e444 = t_3;
                    fog = smoothstep(3.2f, 11.5f, _e444);
                    let _e447 = col_3;
                    let _e448 = rd_4;
                    let _e449 = u.light_mode;
                    let _e450 = evalStudioEnv(_e448, _e449);
                    let _e451 = fog;
                    col_3 = mix(_e447, _e450, vec3(_e451));
                }
            }
        }
    }
    let _e454 = u.light_mode;
    if (_e454 == 2i) {
        local_13 = 0.96f;
    } else {
        local_13 = 0.92f;
    }
    let _e460 = local_13;
    exposure = _e460;
    let _e462 = col_3;
    let _e463 = exposure;
    col_3 = (_e462 * _e463);
    let _e465 = col_3;
    let _e466 = acesToneMap(_e465);
    col_3 = _e466;
    let _e469 = uv_2;
    let _e470 = uv_2;
    vig_1 = (1f - (0.12f * dot(_e469, _e470)));
    let _e475 = col_3;
    let _e476 = vig_1;
    col_3 = (_e475 * clamp(_e476, 0.82f, 1f));
    let _e481 = u.light_mode;
    if (_e481 == 1i) {
        {
            let _e484 = col_3;
            lum = dot(_e484, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
            let _e491 = lum;
            col_3 = vec3(_e491);
        }
    }
    let _e493 = col_3;
    col_3 = pow(max(_e493, vec3(0f)), vec3(0.45454544f));
    let _e502 = col_3;
    fragColor = vec4<f32>(_e502.x, _e502.y, _e502.z, 1f);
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
