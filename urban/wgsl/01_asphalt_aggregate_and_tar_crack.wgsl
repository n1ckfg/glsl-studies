// Ported from urban/lib/01_asphalt_aggregate_and_tar_crack.glsl via the naga GLSL frontend (v31) and
// adapted to the tools/wgsl harness Uniforms block: y flipped for WebGPU,
// strict grayscale forced in light_mode==1. Provenance in credit.md.


struct Mat {
    albedo: vec3<f32>,
    roughness: f32,
    f0_: vec3<f32>,
    coatWeight: f32,
    coatRough: f32,
    bumpN: vec3<f32>,
}

struct FragmentOutput {
    @location(0) fragColor: vec4<f32>,
}

const SLAB_HALF: vec3<f32> = vec3<f32>(1.08f, 0.19f, 0.82f);
const SLAB_TOP: f32 = 0.38f;
const PI: f32 = 3.1415927f;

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
    let _e16 = p_1;
    p_1 = fract((_e16 * 0.1031f));
    let _e20 = p_1;
    let _e21 = p_1;
    p_1 = (_e20 * (_e21 + 33.33f));
    let _e25 = p_1;
    let _e26 = p_1;
    let _e27 = p_1;
    p_1 = (_e25 * (_e26 + _e27));
    let _e30 = p_1;
    return fract(_e30);
}

fn hash12_(p_2: vec2<f32>) -> f32 {
    var p_3: vec2<f32>;
    var p3_: vec3<f32>;

    p_3 = p_2;
    let _e16 = p_3;
    p3_ = fract((vec3<f32>(_e16.xyx) * 0.1031f));
    let _e23 = p3_;
    let _e24 = p3_;
    let _e25 = p3_;
    p3_ = (_e23 + vec3(dot(_e24, (_e25.yzx + vec3(33.33f)))));
    let _e33 = p3_;
    let _e35 = p3_;
    let _e38 = p3_;
    return fract(((_e33.x + _e35.y) * _e38.z));
}

fn hash22_(p_4: vec2<f32>) -> vec2<f32> {
    var p_5: vec2<f32>;
    var p3_1: vec3<f32>;

    p_5 = p_4;
    let _e16 = p_5;
    p3_1 = fract((vec3<f32>(_e16.xyx) * vec3<f32>(0.1031f, 0.103f, 0.0973f)));
    let _e26 = p3_1;
    let _e27 = p3_1;
    let _e28 = p3_1;
    p3_1 = (_e26 + vec3(dot(_e27, (_e28.yzx + vec3(33.33f)))));
    let _e36 = p3_1;
    let _e38 = p3_1;
    let _e41 = p3_1;
    return fract(((_e36.xx + _e38.yz) * _e41.zy));
}

fn hash33_(p3_2: vec3<f32>) -> vec3<f32> {
    var p3_3: vec3<f32>;

    p3_3 = p3_2;
    let _e16 = p3_3;
    p3_3 = fract((_e16 * vec3<f32>(0.1031f, 0.103f, 0.0973f)));
    let _e23 = p3_3;
    let _e24 = p3_3;
    let _e25 = p3_3;
    p3_3 = (_e23 + vec3(dot(_e24, (_e25.yxz + vec3(33.33f)))));
    let _e33 = p3_3;
    let _e35 = p3_3;
    let _e38 = p3_3;
    return fract(((_e33.xxy + _e35.yxx) * _e38.zyx));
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
    let _e16 = p_7;
    i = floor(_e16);
    let _e19 = p_7;
    f = fract(_e19);
    let _e22 = f;
    let _e23 = f;
    let _e27 = f;
    u = ((_e22 * _e23) * (vec2(3f) - (2f * _e27)));
    let _e33 = i;
    let _e34 = hash12_(_e33);
    a = _e34;
    let _e36 = i;
    let _e41 = hash12_((_e36 + vec2<f32>(1f, 0f)));
    b = _e41;
    let _e43 = i;
    let _e48 = hash12_((_e43 + vec2<f32>(0f, 1f)));
    c = _e48;
    let _e50 = i;
    let _e55 = hash12_((_e50 + vec2<f32>(1f, 1f)));
    d = _e55;
    let _e57 = a;
    let _e58 = b;
    let _e59 = u;
    let _e62 = c;
    let _e63 = d;
    let _e64 = u;
    let _e67 = u;
    return mix(mix(_e57, _e58, _e59.x), mix(_e62, _e63, _e64.x), _e67.y);
}

fn fbm2_(p_8: vec2<f32>) -> f32 {
    var p_9: vec2<f32>;
    var v: f32 = 0f;
    var a_1: f32 = 0.5f;
    var rot: mat2x2<f32> = mat2x2<f32>(vec2<f32>(0.8f, 0.6f), vec2<f32>(-0.6f, 0.8f));
    var i_1: i32 = 0i;

    p_9 = p_8;
    loop {
        let _e31 = i_1;
        if !((_e31 < 4i)) {
            break;
        }
        {
            let _e38 = v;
            let _e39 = a_1;
            let _e40 = p_9;
            let _e41 = vnoise2_(_e40);
            v = (_e38 + (_e39 * _e41));
            let _e44 = rot;
            let _e45 = p_9;
            p_9 = (((_e44 * _e45) * 2.03f) + vec2<f32>(13.7f, 7.3f));
            let _e53 = a_1;
            a_1 = (_e53 * 0.5f);
        }
        continuing {
            let _e35 = i_1;
            i_1 = (_e35 + 1i);
        }
    }
    let _e56 = v;
    return _e56;
}

fn voronoiStone2D(x: vec2<f32>) -> vec4<f32> {
    var x_1: vec2<f32>;
    var n: vec2<f32>;
    var f_1: vec2<f32>;
    var mg: vec2<f32>;
    var mr: vec2<f32>;
    var md: f32 = 8f;
    var id: f32 = 0f;
    var j: i32 = -1i;
    var i_2: i32;
    var g: vec2<f32>;
    var o: vec2<f32>;
    var r: vec2<f32>;
    var d_1: f32;
    var edgeD: f32 = 8f;
    var j_1: i32 = -1i;
    var i_3: i32;
    var g_1: vec2<f32>;
    var o_1: vec2<f32>;
    var r_1: vec2<f32>;
    var tiltDir: vec2<f32>;
    var tilt: f32;

    x_1 = x;
    let _e16 = x_1;
    n = floor(_e16);
    let _e19 = x_1;
    f_1 = fract(_e19);
    loop {
        let _e31 = j;
        if !((_e31 <= 1i)) {
            break;
        }
        {
            i_2 = -1i;
            loop {
                let _e41 = i_2;
                if !((_e41 <= 1i)) {
                    break;
                }
                {
                    let _e48 = i_2;
                    let _e50 = j;
                    g = vec2<f32>(f32(_e48), f32(_e50));
                    let _e54 = n;
                    let _e55 = g;
                    let _e57 = hash22_((_e54 + _e55));
                    o = _e57;
                    let _e61 = o;
                    o = (vec2(0.14f) + (0.72f * _e61));
                    let _e65 = g;
                    let _e66 = o;
                    let _e68 = f_1;
                    r = ((_e65 + _e66) - _e68);
                    let _e71 = r;
                    let _e72 = r;
                    d_1 = dot(_e71, _e72);
                    let _e75 = d_1;
                    let _e76 = md;
                    if (_e75 < _e76) {
                        {
                            let _e78 = d_1;
                            md = _e78;
                            let _e79 = r;
                            mr = _e79;
                            let _e80 = g;
                            mg = _e80;
                            let _e81 = n;
                            let _e82 = g;
                            let _e88 = hash12_(((_e81 + _e82) + vec2<f32>(17.1f, 31.7f)));
                            id = _e88;
                        }
                    }
                }
                continuing {
                    let _e45 = i_2;
                    i_2 = (_e45 + 1i);
                }
            }
        }
        continuing {
            let _e35 = j;
            j = (_e35 + 1i);
        }
    }
    loop {
        let _e94 = j_1;
        if !((_e94 <= 1i)) {
            break;
        }
        {
            i_3 = -1i;
            loop {
                let _e104 = i_3;
                if !((_e104 <= 1i)) {
                    break;
                }
                {
                    let _e111 = mg;
                    let _e112 = i_3;
                    let _e114 = j_1;
                    g_1 = (_e111 + vec2<f32>(f32(_e112), f32(_e114)));
                    let _e119 = n;
                    let _e120 = g_1;
                    let _e122 = hash22_((_e119 + _e120));
                    o_1 = _e122;
                    let _e126 = o_1;
                    o_1 = (vec2(0.14f) + (0.72f * _e126));
                    let _e130 = g_1;
                    let _e131 = o_1;
                    let _e133 = f_1;
                    r_1 = ((_e130 + _e131) - _e133);
                    let _e136 = mr;
                    let _e137 = r_1;
                    let _e139 = mr;
                    let _e140 = r_1;
                    if (dot((_e136 - _e137), (_e139 - _e140)) > 0.00001f) {
                        {
                            let _e145 = edgeD;
                            let _e147 = mr;
                            let _e148 = r_1;
                            let _e151 = r_1;
                            let _e152 = mr;
                            edgeD = min(_e145, dot((0.5f * (_e147 + _e148)), normalize((_e151 - _e152))));
                        }
                    }
                }
                continuing {
                    let _e108 = i_3;
                    i_3 = (_e108 + 1i);
                }
            }
        }
        continuing {
            let _e98 = j_1;
            j_1 = (_e98 + 1i);
        }
    }
    let _e157 = n;
    let _e158 = mg;
    let _e164 = hash22_(((_e157 + _e158) + vec2<f32>(5.2f, 9.8f)));
    tiltDir = normalize(((_e164 - vec2(0.5f)) + vec2(0.001f)));
    let _e173 = mr;
    let _e174 = tiltDir;
    tilt = dot(_e173, _e174);
    let _e177 = edgeD;
    let _e178 = md;
    let _e180 = id;
    let _e181 = tilt;
    return vec4<f32>(_e177, sqrt(_e178), _e180, _e181);
}

fn voronoiStone3D(x_2: vec3<f32>) -> vec3<f32> {
    var x_3: vec3<f32>;
    var n_1: vec3<f32>;
    var f_2: vec3<f32>;
    var md1_: f32 = 8f;
    var md2_: f32 = 8f;
    var id_1: f32 = 0f;
    var k: i32 = -1i;
    var j_2: i32;
    var i_4: i32;
    var g_2: vec3<f32>;
    var o_2: vec3<f32>;
    var r_2: vec3<f32>;
    var d_2: f32;

    x_3 = x_2;
    let _e16 = x_3;
    n_1 = floor(_e16);
    let _e19 = x_3;
    f_2 = fract(_e19);
    loop {
        let _e31 = k;
        if !((_e31 <= 1i)) {
            break;
        }
        {
            j_2 = -1i;
            loop {
                let _e41 = j_2;
                if !((_e41 <= 1i)) {
                    break;
                }
                {
                    i_4 = -1i;
                    loop {
                        let _e51 = i_4;
                        if !((_e51 <= 1i)) {
                            break;
                        }
                        {
                            let _e58 = i_4;
                            let _e60 = j_2;
                            let _e62 = k;
                            g_2 = vec3<f32>(f32(_e58), f32(_e60), f32(_e62));
                            let _e68 = n_1;
                            let _e69 = g_2;
                            let _e71 = hash33_((_e68 + _e69));
                            o_2 = (vec3(0.15f) + (0.7f * _e71));
                            let _e76 = g_2;
                            let _e77 = o_2;
                            let _e79 = f_2;
                            r_2 = ((_e76 + _e77) - _e79);
                            let _e82 = r_2;
                            let _e83 = r_2;
                            d_2 = dot(_e82, _e83);
                            let _e86 = d_2;
                            let _e87 = md1_;
                            if (_e86 < _e87) {
                                {
                                    let _e89 = md1_;
                                    md2_ = _e89;
                                    let _e90 = d_2;
                                    md1_ = _e90;
                                    let _e91 = n_1;
                                    let _e93 = g_2;
                                    let _e96 = n_1;
                                    let _e98 = g_2;
                                    let _e105 = hash12_(((_e91.xy + _e93.xy) + vec2(((_e96.z + _e98.z) * 19.37f))));
                                    id_1 = _e105;
                                }
                            } else {
                                let _e106 = d_2;
                                let _e107 = md2_;
                                if (_e106 < _e107) {
                                    {
                                        let _e109 = d_2;
                                        md2_ = _e109;
                                    }
                                }
                            }
                        }
                        continuing {
                            let _e55 = i_4;
                            i_4 = (_e55 + 1i);
                        }
                    }
                }
                continuing {
                    let _e45 = j_2;
                    j_2 = (_e45 + 1i);
                }
            }
        }
        continuing {
            let _e35 = k;
            k = (_e35 + 1i);
        }
    }
    let _e110 = md2_;
    let _e112 = md1_;
    let _e115 = md1_;
    let _e117 = id_1;
    return vec3<f32>((sqrt(_e110) - sqrt(_e112)), sqrt(_e115), _e117);
}

fn crackField(xz: vec2<f32>) -> vec4<f32> {
    var xz_1: vec2<f32>;
    var dir: vec2<f32> = vec2<f32>(0.82472885f, 0.5655284f);
    var nrm: vec2<f32>;
    var s: f32;
    var u_1: f32;
    var jag: f32 = 0f;
    var signedU: f32;
    var dMain: f32;
    var spurOrigin: vec2<f32>;
    var spurDir: vec2<f32> = vec2<f32>(0.28f, -0.96f);
    var spurNrm: vec2<f32>;
    var rel: vec2<f32>;
    var spS: f32;
    var spJag: f32;
    var spU: f32;
    var spSeg: f32;
    var dSpur: f32;

    xz_1 = xz;
    let _e24 = dir;
    let _e27 = dir;
    nrm = vec2<f32>(-(_e24.y), _e27.x);
    let _e31 = xz_1;
    let _e32 = dir;
    s = dot(_e31, _e32);
    let _e35 = xz_1;
    let _e36 = nrm;
    u_1 = dot(_e35, _e36);
    let _e41 = jag;
    let _e43 = s;
    jag = (_e41 + (0.115f * sin(((_e43 * 2.15f) + 0.45f))));
    let _e51 = jag;
    let _e53 = s;
    let _e58 = vnoise2_(vec2<f32>((_e53 * 3.8f), 4.1f));
    jag = (_e51 + ((0.052f * (_e58 - 0.5f)) * 2f));
    let _e65 = jag;
    let _e67 = s;
    let _e72 = vnoise2_(vec2<f32>((_e67 * 11.5f), 19.3f));
    jag = (_e65 + ((0.024f * (_e72 - 0.5f)) * 2f));
    let _e79 = jag;
    let _e81 = s;
    let _e86 = vnoise2_(vec2<f32>((_e81 * 29f), 53.7f));
    jag = (_e79 + ((0.009f * (_e86 - 0.5f)) * 2f));
    let _e93 = u_1;
    let _e94 = jag;
    signedU = (_e93 - _e94);
    let _e97 = signedU;
    dMain = abs(_e97);
    let _e100 = dir;
    let _e104 = nrm;
    spurOrigin = ((_e100 * -0.18f) + (_e104 * 0.0072402046f));
    let _e126 = spurDir;
    let _e129 = spurDir;
    spurNrm = vec2<f32>(-(_e126.y), _e129.x);
    let _e133 = xz_1;
    let _e134 = spurOrigin;
    rel = (_e133 - _e134);
    let _e137 = rel;
    let _e138 = spurDir;
    spS = dot(_e137, _e138);
    let _e142 = spS;
    let _e147 = vnoise2_(vec2<f32>((_e142 * 9f), 81.2f));
    spJag = ((0.018f * (_e147 - 0.5f)) * 2f);
    let _e154 = rel;
    let _e155 = spurNrm;
    let _e157 = spJag;
    spU = abs((dot(_e154, _e155) - _e157));
    let _e161 = spS;
    let _e163 = spS;
    spSeg = max(max(-(_e161), (_e163 - 0.42f)), 0f);
    let _e170 = spU;
    let _e171 = spSeg;
    dSpur = length(vec2<f32>(_e170, _e171));
    let _e175 = dMain;
    let _e176 = s;
    let _e177 = signedU;
    let _e178 = dSpur;
    return vec4<f32>(_e175, _e176, _e177, _e178);
}

fn evalAggregate(xz_2: vec2<f32>) -> vec4<f32> {
    var xz_3: vec2<f32>;
    var vCoarse: vec4<f32>;
    var cPresent: f32;
    var cShape: f32;
    var cFlat: f32;
    var cHeight: f32;
    var vMed: vec4<f32>;
    var mPresent: f32;
    var mShape: f32;
    var mFlat: f32;
    var mHeight: f32;
    var grit: f32;
    var useCoarse: f32;
    var stoneH: f32;
    var stoneMask: f32;
    var stoneId: f32;
    var wearPolish: f32;
    var totalH: f32;

    xz_3 = xz_2;
    let _e16 = xz_3;
    let _e23 = voronoiStone2D(((_e16 * 11.4f) + vec2<f32>(3.1f, 1.7f)));
    vCoarse = _e23;
    let _e26 = vCoarse;
    cPresent = step(0.2f, _e26.z);
    let _e32 = vCoarse;
    cShape = smoothstep(0.055f, 0.25f, _e32.x);
    let _e36 = cShape;
    let _e41 = vCoarse;
    let _e45 = hash11_((_e41.z * 73.1f));
    cFlat = min((_e36 * 1.15f), (0.76f + (0.14f * _e45)));
    let _e50 = cPresent;
    let _e52 = cFlat;
    let _e53 = vCoarse;
    cHeight = ((_e50 * max(0f, (_e52 + (_e53.w * 0.14f)))) * 0.019f);
    let _e63 = xz_3;
    let _e70 = voronoiStone2D(((_e63 * 24.5f) + vec2<f32>(14.3f, 9.2f)));
    vMed = _e70;
    let _e73 = vMed;
    mPresent = step(0.18f, _e73.z);
    let _e79 = vMed;
    mShape = smoothstep(0.055f, 0.24f, _e79.x);
    let _e83 = mShape;
    mFlat = min((_e83 * 1.12f), 0.78f);
    let _e89 = mPresent;
    let _e91 = mFlat;
    let _e92 = vMed;
    mHeight = ((_e89 * max(0f, (_e91 + (_e92.w * 0.1f)))) * 0.012f);
    let _e102 = xz_3;
    let _e105 = fbm2_((_e102 * 64f));
    grit = ((_e105 - 0.45f) * 0.005f);
    let _e113 = cHeight;
    let _e114 = mHeight;
    useCoarse = smoothstep(0.0035f, 0.0085f, (_e113 - (_e114 * 0.82f)));
    let _e120 = cHeight;
    let _e121 = mHeight;
    let _e126 = cHeight;
    stoneH = max(_e120, (_e121 * (1f - (0.55f * smoothstep(0.005f, 0.014f, _e126)))));
    let _e135 = stoneH;
    stoneMask = smoothstep(0.0045f, 0.0105f, _e135);
    let _e138 = vMed;
    let _e140 = vCoarse;
    let _e142 = useCoarse;
    stoneId = mix(_e138.z, _e140.z, _e142);
    let _e147 = stoneH;
    let _e149 = stoneMask;
    wearPolish = (smoothstep(0.0125f, 0.0185f, _e147) * _e149);
    let _e152 = stoneH;
    let _e153 = grit;
    let _e156 = stoneMask;
    totalH = (_e152 + (_e153 * (1f - (0.5f * _e156))));
    let _e162 = totalH;
    let _e163 = stoneMask;
    let _e164 = wearPolish;
    let _e165 = stoneId;
    return vec4<f32>(_e162, _e163, _e164, _e165);
}

fn evalTarAndCrack(xz_4: vec2<f32>, openAmt: f32, aggHeight: f32) -> vec4<f32> {
    var xz_5: vec2<f32>;
    var openAmt_1: f32;
    var aggHeight_1: f32;
    var cf: vec4<f32>;
    var dMain_1: f32;
    var s_1: f32;
    var dSpur_1: f32;
    var flowNoise: f32;
    var edgeLobe: f32;
    var fineRipple: f32;
    var crackHalfW: f32;
    var tarHalfW: f32;
    var tarPeakH: f32;
    var crackTrench: f32;
    var spurTrench: f32;
    var rNorm: f32;
    var meniscus: f32;
    var centerSettle: f32;
    var tarDome: f32;
    var spurTar: f32;
    var tarH: f32;
    var tarMask: f32;
    var wetHalo: f32;

    xz_5 = xz_4;
    openAmt_1 = openAmt;
    aggHeight_1 = aggHeight;
    let _e20 = xz_5;
    let _e21 = crackField(_e20);
    cf = _e21;
    let _e23 = cf;
    dMain_1 = _e23.x;
    let _e26 = cf;
    s_1 = _e26.y;
    let _e29 = cf;
    dSpur_1 = _e29.w;
    let _e32 = s_1;
    let _e35 = cf;
    let _e42 = fbm2_(vec2<f32>((_e32 * 5.2f), ((_e35.z * 7.5f) + 2.3f)));
    flowNoise = _e42;
    let _e44 = flowNoise;
    let _e51 = openAmt_1;
    edgeLobe = (((_e44 - 0.5f) * 0.032f) * (0.65f + (0.7f * _e51)));
    let _e56 = s_1;
    let _e59 = cf;
    let _e64 = vnoise2_(vec2<f32>((_e56 * 24f), (_e59.z * 18f)));
    fineRipple = ((_e64 - 0.5f) * 0.004f);
    let _e72 = openAmt_1;
    crackHalfW = mix(0.018f, 0.088f, _e72);
    let _e77 = openAmt_1;
    let _e79 = edgeLobe;
    tarHalfW = (mix(0.052f, 0.162f, _e77) + _e79);
    let _e84 = openAmt_1;
    tarPeakH = mix(0.018f, 0.044f, _e84);
    let _e88 = crackHalfW;
    let _e91 = crackHalfW;
    let _e94 = dMain_1;
    let _e99 = openAmt_1;
    crackTrench = ((1f - smoothstep((_e88 * 0.35f), (_e91 * 1.15f), _e94)) * mix(0.026f, 0.068f, _e99));
    let _e106 = dSpur_1;
    spurTrench = ((1f - smoothstep(0.005f, 0.017f, _e106)) * 0.018f);
    let _e112 = dMain_1;
    let _e113 = tarHalfW;
    rNorm = clamp((_e112 / max(_e113, 0.02f)), 0f, 1f);
    let _e123 = rNorm;
    let _e124 = rNorm;
    meniscus = pow(max(0f, (1f - (_e123 * _e124))), 0.58f);
    let _e131 = openAmt_1;
    let _e134 = rNorm;
    centerSettle = ((_e131 * 0.24f) * exp(-(pow((_e134 / 0.34f), 2f))));
    let _e143 = tarPeakH;
    let _e145 = meniscus;
    let _e146 = centerSettle;
    let _e150 = fineRipple;
    let _e151 = meniscus;
    tarDome = ((_e143 * max(0f, (_e145 - _e146))) + (_e150 * _e151));
    let _e159 = openAmt_1;
    let _e161 = dSpur_1;
    let _e166 = openAmt_1;
    let _e171 = dSpur_1;
    spurTar = (((1f - smoothstep(0.008f, mix(0.02f, 0.042f, _e159), _e161)) * mix(0.008f, 0.02f, _e166)) * smoothstep(0.35f, 0.02f, _e171));
    let _e175 = tarDome;
    let _e176 = spurTar;
    tarH = max(_e175, _e176);
    let _e181 = tarH;
    let _e182 = aggHeight_1;
    tarMask = smoothstep(0.0025f, 0.0095f, (_e181 - (_e182 * 0.25f)));
    let _e188 = tarHalfW;
    let _e191 = tarHalfW;
    let _e194 = dMain_1;
    wetHalo = smoothstep((_e188 * 1.18f), (_e191 * 0.85f), _e194);
    let _e197 = tarH;
    let _e198 = tarMask;
    let _e199 = crackTrench;
    let _e200 = spurTrench;
    let _e202 = wetHalo;
    return vec4<f32>(_e197, _e198, (_e199 + _e200), _e202);
}

fn sdRoundBox(p_10: vec3<f32>, b_1: vec3<f32>, r_3: f32) -> f32 {
    var p_11: vec3<f32>;
    var b_2: vec3<f32>;
    var r_4: f32;
    var q: vec3<f32>;

    p_11 = p_10;
    b_2 = b_1;
    r_4 = r_3;
    let _e20 = p_11;
    let _e22 = b_2;
    let _e24 = r_4;
    q = ((abs(_e20) - _e22) + vec3(_e24));
    let _e28 = q;
    let _e33 = q;
    let _e35 = q;
    let _e37 = q;
    let _e44 = r_4;
    return ((length(max(_e28, vec3(0f))) + min(max(_e33.x, max(_e35.y, _e37.z)), 0f)) - _e44);
}

fn mapHero(p_12: vec3<f32>) -> f32 {
    var p_13: vec3<f32>;
    var q_1: vec3<f32>;
    var dBound: f32;
    var openAmt_2: f32;
    var macroWear: f32;
    var edgeDist: f32;
    var topMask: f32;
    var edgeChip: f32;
    var agg: vec4<f32>;
    var tar: vec4<f32>;
    var aggContrib: f32;
    var topDisp: f32;
    var sideMask: f32;
    var sideVoid: f32;
    var cf_1: vec4<f32>;
    var sideCrackNotch: f32;
    var dSlab: f32;
    var d_3: f32;

    p_13 = p_12;
    let _e16 = p_13;
    q_1 = (_e16 - vec3<f32>(0f, 0.19f, 0f));
    let _e26 = q_1;
    let _e42 = sdRoundBox(_e26, vec3<f32>(1.11f, 0.26999998f, 0.84999996f), 0.02f);
    dBound = _e42;
    let _e44 = dBound;
    if (_e44 > 0.14f) {
        {
            let _e47 = dBound;
            return _e47;
        }
    }
    let _e48 = u.open;
    openAmt_2 = clamp(_e48, 0f, 1f);
    let _e54 = q_1;
    let _e62 = q_1;
    let _e69 = q_1;
    macroWear = (((0.006f * sin(((_e54.x * 1.9f) + 0.5f))) * cos((_e62.z * 2.1f))) - (0.005f * exp(-(pow(((_e69.z - 0.15f) * 2.6f), 2f)))));
    let _e82 = q_1;
    let _e90 = q_1;
    edgeDist = max((abs(_e82.x) - 1.08f), (abs(_e90.z) - 0.82f));
    let _e102 = q_1;
    let _e108 = edgeDist;
    topMask = (smoothstep(0.04f, 0.16f, _e102.y) * smoothstep(0.02f, -0.04f, _e108));
    let _e115 = edgeDist;
    let _e119 = q_1;
    let _e123 = q_1;
    let _e131 = fbm2_(((_e123.xz * 18f) + vec2<f32>(4.2f, 8.7f)));
    edgeChip = (((smoothstep(-0.08f, 0.01f, _e115) * smoothstep(0.08f, 0.18f, _e119.y)) * (_e131 - 0.55f)) * 0.014f);
    let _e138 = q_1;
    let _e140 = evalAggregate(_e138.xz);
    agg = _e140;
    let _e142 = q_1;
    let _e144 = openAmt_2;
    let _e145 = agg;
    let _e147 = evalTarAndCrack(_e142.xz, _e144, _e145.x);
    tar = _e147;
    let _e149 = agg;
    let _e153 = tar;
    aggContrib = (_e149.x * (1f - (0.72f * _e153.y)));
    let _e159 = macroWear;
    let _e160 = aggContrib;
    let _e162 = tar;
    let _e165 = tar;
    let _e172 = tar;
    let _e175 = edgeChip;
    let _e177 = topMask;
    topDisp = (((((_e159 + _e160) - (_e162.z * (1f - (_e165.y * 0.85f)))) + _e172.x) - _e175) * _e177);
    let _e181 = topMask;
    let _e197 = q_1;
    sideMask = ((1f - _e181) * smoothstep(-0.17999999f, -0.15f, _e197.y));
    let _e202 = sideMask;
    let _e203 = q_1;
    let _e205 = q_1;
    let _e208 = q_1;
    let _e213 = fbm2_((vec2<f32>((_e203.x + _e205.z), _e208.y) * 26f));
    sideVoid = ((_e202 * (_e213 - 0.65f)) * 0.0045f);
    let _e220 = q_1;
    let _e222 = crackField(_e220.xz);
    cf_1 = _e222;
    let _e224 = sideMask;
    let _e230 = q_1;
    let _e238 = openAmt_2;
    let _e240 = cf_1;
    let _e247 = openAmt_2;
    sideCrackNotch = (((_e224 * smoothstep(0f, 0.19f, _e230.y)) * (1f - smoothstep(0.008f, mix(0.024f, 0.065f, _e238), _e240.x))) * mix(0.01f, 0.028f, _e247));
    let _e251 = q_1;
    let _e253 = sdRoundBox(_e251, SLAB_HALF, 0.014f);
    dSlab = _e253;
    let _e255 = dSlab;
    let _e256 = topDisp;
    let _e258 = sideVoid;
    let _e260 = sideCrackNotch;
    d_3 = (((_e255 - _e256) - _e258) + _e260);
    let _e263 = d_3;
    return _e263;
}

fn map(p_14: vec3<f32>) -> f32 {
    var p_15: vec3<f32>;

    p_15 = p_14;
    let _e16 = p_15;
    let _e17 = mapHero(_e16);
    let _e18 = p_15;
    return min(_e17, _e18.y);
}

fn calcNormal(p_16: vec3<f32>) -> vec3<f32> {
    var p_17: vec3<f32>;
    var e: f32 = 0.0012f;
    var k_1: vec2<f32> = vec2<f32>(1f, -1f);

    p_17 = p_16;
    let _e23 = k_1;
    let _e25 = p_17;
    let _e26 = k_1;
    let _e28 = e;
    let _e31 = map((_e25 + (_e26.xyy * _e28)));
    let _e33 = k_1;
    let _e35 = p_17;
    let _e36 = k_1;
    let _e38 = e;
    let _e41 = map((_e35 + (_e36.yyx * _e38)));
    let _e44 = k_1;
    let _e46 = p_17;
    let _e47 = k_1;
    let _e49 = e;
    let _e52 = map((_e46 + (_e47.yxy * _e49)));
    let _e55 = k_1;
    let _e57 = p_17;
    let _e58 = k_1;
    let _e60 = e;
    let _e63 = map((_e57 + (_e58.xxx * _e60)));
    return normalize(((((_e23.xyy * _e31) + (_e33.yyx * _e41)) + (_e44.yxy * _e52)) + (_e55.xxx * _e63)));
}

fn calcSoftShadow(p_18: vec3<f32>, N: vec3<f32>, rd: vec3<f32>, kSoft: f32) -> f32 {
    var p_19: vec3<f32>;
    var N_1: vec3<f32>;
    var rd_1: vec3<f32>;
    var kSoft_1: f32;
    var ro: vec3<f32>;
    var res: f32 = 1f;
    var t: f32 = 0.025f;
    var i_5: i32 = 0i;
    var h: f32;

    p_19 = p_18;
    N_1 = N;
    rd_1 = rd;
    kSoft_1 = kSoft;
    let _e22 = p_19;
    let _e23 = N_1;
    ro = (_e22 + (_e23 * 0.014f));
    loop {
        let _e34 = i_5;
        if !((_e34 < 48i)) {
            break;
        }
        {
            let _e41 = ro;
            let _e42 = rd_1;
            let _e43 = t;
            let _e46 = mapHero((_e41 + (_e42 * _e43)));
            h = _e46;
            let _e48 = h;
            if (_e48 < 0.001f) {
                return 0f;
            }
            let _e52 = res;
            let _e53 = kSoft_1;
            let _e54 = h;
            let _e56 = t;
            res = min(_e52, ((_e53 * _e54) / _e56));
            let _e59 = t;
            let _e60 = h;
            t = (_e59 + max(_e60, 0.015f));
            let _e64 = t;
            if (_e64 > 4.5f) {
                break;
            }
        }
        continuing {
            let _e38 = i_5;
            i_5 = (_e38 + 1i);
        }
    }
    let _e67 = res;
    return clamp(_e67, 0f, 1f);
}

fn calcAO(p_20: vec3<f32>, N_2: vec3<f32>) -> f32 {
    var p_21: vec3<f32>;
    var N_3: vec3<f32>;
    var occ: f32 = 0f;
    var sca: f32 = 1f;
    var i_6: i32 = 1i;
    var h_1: f32;
    var d_4: f32;

    p_21 = p_20;
    N_3 = N_2;
    loop {
        let _e24 = i_6;
        if !((_e24 <= 5i)) {
            break;
        }
        {
            let _e33 = i_6;
            let _e36 = i_6;
            h_1 = (0.012f + (((0.036f * f32(_e33)) * f32(_e36)) / 5f));
            let _e43 = p_21;
            let _e44 = N_3;
            let _e45 = h_1;
            let _e48 = map((_e43 + (_e44 * _e45)));
            d_4 = _e48;
            let _e50 = occ;
            let _e51 = h_1;
            let _e52 = d_4;
            let _e54 = sca;
            occ = (_e50 + ((_e51 - _e52) * _e54));
            let _e57 = sca;
            sca = (_e57 * 0.72f);
        }
        continuing {
            let _e28 = i_6;
            i_6 = (_e28 + 1i);
        }
    }
    let _e62 = occ;
    return clamp((1f - (2.3f * _e62)), 0.14f, 1f);
}

fn studioEnv(rd_2: vec3<f32>, lightMode: i32) -> vec3<f32> {
    var rd_3: vec3<f32>;
    var lightMode_1: i32;
    var up: f32;
    var baseSky: vec3<f32>;
    var col: vec3<f32>;
    var stripDot: f32;
    var stripBox: f32;
    var keyDot: f32;
    var keyBox: f32;
    var fillDot: f32;
    var fillBox: f32;
    var rimDot: f32;
    var rimBox: f32;
    var negFlagL: f32;
    var negFlagR: f32;
    var negOver: f32;
    var keyBox_1: f32;
    var fillBox_1: f32;
    var topBox: f32;
    var negFlag: f32;
    var rakingBox: f32;
    var fillBounce: f32;
    var negTop: f32;
    var backBox: f32;
    var frontBounce: f32;
    var negSide: f32;

    rd_3 = rd_2;
    lightMode_1 = lightMode;
    let _e18 = rd_3;
    up = clamp(_e18.y, 0f, 1f);
    let _e32 = up;
    baseSky = mix(vec3<f32>(0.11f, 0.115f, 0.125f), vec3<f32>(0.16f, 0.17f, 0.185f), vec3(pow(_e32, 0.65f)));
    let _e38 = rd_3;
    if (_e38.y < 0f) {
        {
            let _e50 = rd_3;
            baseSky = mix(vec3<f32>(0.1f, 0.105f, 0.11f), vec3<f32>(0.06f, 0.062f, 0.068f), vec3(clamp((-(_e50.y) * 2.5f), 0f, 1f)));
        }
    }
    let _e60 = baseSky;
    col = _e60;
    let _e62 = lightMode_1;
    if (_e62 == 0i) {
        {
            let _e65 = rd_3;
            stripDot = dot(_e65, vec3<f32>(-0.21969263f, 0.8987426f, -0.3794691f));
            let _e81 = stripDot;
            stripBox = smoothstep(0.9f, 0.975f, _e81);
            let _e84 = col;
            let _e89 = stripBox;
            col = (_e84 + (vec3<f32>(2.2f, 2.16f, 2.1f) * _e89));
            let _e92 = rd_3;
            keyDot = dot(_e92, vec3<f32>(-0.6217433f, 0.60168713f, 0.5014059f));
            let _e107 = keyDot;
            keyBox = smoothstep(0.86f, 0.955f, _e107);
            let _e110 = col;
            let _e115 = keyBox;
            col = (_e110 + (vec3<f32>(1.65f, 1.58f, 1.48f) * _e115));
            let _e118 = rd_3;
            fillDot = dot(_e118, vec3<f32>(0.8016048f, 0.38076228f, 0.46092278f));
            let _e132 = fillDot;
            fillBox = smoothstep(0.84f, 0.95f, _e132);
            let _e135 = col;
            let _e140 = fillBox;
            col = (_e135 + (vec3<f32>(0.58f, 0.66f, 0.78f) * _e140));
            let _e143 = rd_3;
            rimDot = dot(_e143, vec3<f32>(0.20095682f, 0.442105f, -0.8741622f));
            let _e158 = rimDot;
            rimBox = smoothstep(0.88f, 0.965f, _e158);
            let _e161 = col;
            let _e166 = rimBox;
            col = (_e161 + (vec3<f32>(1.15f, 1.18f, 1.24f) * _e166));
            let _e171 = rd_3;
            negFlagL = smoothstep(0.62f, 0.84f, dot(_e171, vec3<f32>(-0.84855866f, 0.2795252f, -0.4492369f)));
            let _e188 = rd_3;
            negFlagR = smoothstep(0.64f, 0.85f, dot(_e188, vec3<f32>(0.81897694f, 0.29962572f, -0.48938867f)));
            let _e204 = rd_3;
            negOver = smoothstep(0.74f, 0.92f, dot(_e204, vec3<f32>(0.28032255f, 0.92105985f, 0.27031106f)));
            let _e217 = col;
            let _e220 = negFlagL;
            let _e221 = negFlagR;
            let _e223 = negOver;
            col = (_e217 * (1f - (0.78f * max(max(_e220, _e221), (_e223 * 0.85f)))));
        }
    } else {
        let _e230 = lightMode_1;
        if (_e230 == 1i) {
            {
                let _e235 = up;
                col = vec3(mix(0.14f, 0.22f, pow(_e235, 0.7f)));
                let _e242 = rd_3;
                keyBox_1 = smoothstep(0.84f, 0.95f, dot(_e242, vec3<f32>(-0.55129707f, 0.6816036f, 0.48113194f)));
                let _e258 = rd_3;
                fillBox_1 = smoothstep(0.8f, 0.94f, dot(_e258, vec3<f32>(0.7204324f, 0.48028824f, 0.5003003f)));
                let _e273 = rd_3;
                topBox = smoothstep(0.88f, 0.965f, dot(_e273, vec3<f32>(0f, 0.9677242f, -0.2520115f)));
                let _e287 = col;
                let _e290 = keyBox_1;
                let _e294 = fillBox_1;
                let _e299 = topBox;
                col = (_e287 + (((vec3(1.3f) * _e290) + (vec3(0.52f) * _e294)) + (vec3(0.9f) * _e299)));
                let _e305 = rd_3;
                negFlag = smoothstep(0.68f, 0.86f, dot(_e305, vec3<f32>(-0.87265694f, 0.19833112f, -0.446245f)));
                let _e320 = col;
                let _e323 = negFlag;
                col = (_e320 * (1f - (0.65f * _e323)));
            }
        } else {
            let _e327 = lightMode_1;
            if (_e327 == 2i) {
                {
                    let _e330 = col;
                    col = (_e330 * 0.62f);
                    let _e335 = rd_3;
                    rakingBox = smoothstep(0.86f, 0.96f, dot(_e335, vec3<f32>(-0.9205064f, 0.25013763f, 0.30016515f)));
                    let _e349 = col;
                    let _e354 = rakingBox;
                    col = (_e349 + (vec3<f32>(2.35f, 2.24f, 2.08f) * _e354));
                    let _e359 = rd_3;
                    fillBounce = smoothstep(0.76f, 0.94f, dot(_e359, vec3<f32>(0.8016048f, 0.38076228f, 0.46092278f)));
                    let _e372 = col;
                    let _e377 = fillBounce;
                    col = (_e372 + (vec3<f32>(0.38f, 0.43f, 0.5f) * _e377));
                    let _e382 = rd_3;
                    negTop = smoothstep(0.65f, 0.88f, dot(_e382, vec3<f32>(0f, 0.9884881f, 0.1512992f)));
                    let _e395 = col;
                    let _e398 = negTop;
                    col = (_e395 * (1f - (0.6f * _e398)));
                }
            } else {
                {
                    let _e402 = col;
                    col = (_e402 * 0.65f);
                    let _e407 = rd_3;
                    backBox = smoothstep(0.8f, 0.94f, dot(_e407, vec3<f32>(0.11999401f, 0.43997803f, -0.8899555f)));
                    let _e421 = col;
                    let _e426 = backBox;
                    col = (_e421 + (vec3<f32>(2.45f, 2.4f, 2.32f) * _e426));
                    let _e431 = rd_3;
                    frontBounce = smoothstep(0.72f, 0.92f, dot(_e431, vec3<f32>(-0.20014015f, 0.5503854f, 0.8105676f)));
                    let _e445 = col;
                    let _e450 = frontBounce;
                    col = (_e445 + (vec3<f32>(0.45f, 0.48f, 0.54f) * _e450));
                    let _e455 = rd_3;
                    let _e462 = up;
                    negSide = (smoothstep(0.7f, 0.88f, abs(_e455.x)) * (1f - smoothstep(0.35f, 0.7f, _e462)));
                    let _e467 = col;
                    let _e470 = negSide;
                    col = (_e467 * (1f - (0.68f * _e470)));
                }
            }
        }
    }
    let _e474 = col;
    return _e474;
}

fn D_GGX(NoH: f32, a_2: f32) -> f32 {
    var NoH_1: f32;
    var a_3: f32;
    var a2_: f32;
    var d_5: f32;

    NoH_1 = NoH;
    a_3 = a_2;
    let _e18 = a_3;
    let _e19 = a_3;
    a2_ = (_e18 * _e19);
    let _e22 = NoH_1;
    let _e23 = a2_;
    let _e25 = NoH_1;
    let _e27 = NoH_1;
    d_5 = ((((_e22 * _e23) - _e25) * _e27) + 1f);
    let _e32 = a2_;
    let _e33 = d_5;
    let _e35 = d_5;
    return (_e32 / (((PI * _e33) * _e35) + 0.000001f));
}

fn V_SmithGGX(NoV: f32, NoL: f32, a_4: f32) -> f32 {
    var NoV_1: f32;
    var NoL_1: f32;
    var a_5: f32;
    var a2_1: f32;
    var ggxV: f32;
    var ggxL: f32;

    NoV_1 = NoV;
    NoL_1 = NoL;
    a_5 = a_4;
    let _e20 = a_5;
    let _e21 = a_5;
    a2_1 = (_e20 * _e21);
    let _e24 = NoL_1;
    let _e25 = NoV_1;
    let _e26 = NoV_1;
    let _e29 = a2_1;
    let _e32 = a2_1;
    ggxV = (_e24 * sqrt((((_e25 * _e26) * (1f - _e29)) + _e32)));
    let _e37 = NoV_1;
    let _e38 = NoL_1;
    let _e39 = NoL_1;
    let _e42 = a2_1;
    let _e45 = a2_1;
    ggxL = (_e37 * sqrt((((_e38 * _e39) * (1f - _e42)) + _e45)));
    let _e51 = ggxV;
    let _e52 = ggxL;
    return (0.5f / ((_e51 + _e52) + 0.00001f));
}

fn F_Schlick(u_2: f32, f0_: vec3<f32>) -> vec3<f32> {
    var u_3: f32;
    var f0_1: vec3<f32>;

    u_3 = u_2;
    f0_1 = f0_;
    let _e18 = f0_1;
    let _e20 = f0_1;
    let _e24 = u_3;
    return (_e18 + ((vec3(1f) - _e20) * pow(clamp((1f - _e24), 0f, 1f), 5f)));
}

fn evalDirectPBR(N_4: vec3<f32>, V: vec3<f32>, L: vec3<f32>, lightCol: vec3<f32>, albedo: vec3<f32>, rough: f32, f0_2: vec3<f32>, coatWeight: f32, coatRough: f32) -> vec3<f32> {
    var N_5: vec3<f32>;
    var V_1: vec3<f32>;
    var L_1: vec3<f32>;
    var lightCol_1: vec3<f32>;
    var albedo_1: vec3<f32>;
    var rough_1: f32;
    var f0_3: vec3<f32>;
    var coatWeight_1: f32;
    var coatRough_1: f32;
    var NoL_2: f32;
    var H: vec3<f32>;
    var NoV_2: f32;
    var NoH_2: f32;
    var VoH: f32;
    var a_6: f32;
    var D: f32;
    var Vis: f32;
    var F: vec3<f32>;
    var spec: vec3<f32>;
    var diff: vec3<f32>;
    var outCol: vec3<f32>;
    var ca: f32;
    var cD: f32;
    var cVis: f32;
    var cF: f32;

    N_5 = N_4;
    V_1 = V;
    L_1 = L;
    lightCol_1 = lightCol;
    albedo_1 = albedo;
    rough_1 = rough;
    f0_3 = f0_2;
    coatWeight_1 = coatWeight;
    coatRough_1 = coatRough;
    let _e32 = N_5;
    let _e33 = L_1;
    NoL_2 = max(dot(_e32, _e33), 0f);
    let _e38 = NoL_2;
    if (_e38 <= 0f) {
        return vec3(0f);
    }
    let _e43 = V_1;
    let _e44 = L_1;
    H = normalize((_e43 + _e44));
    let _e48 = N_5;
    let _e49 = V_1;
    NoV_2 = max(dot(_e48, _e49), 0.001f);
    let _e54 = N_5;
    let _e55 = H;
    NoH_2 = max(dot(_e54, _e55), 0f);
    let _e60 = V_1;
    let _e61 = H;
    VoH = max(dot(_e60, _e61), 0f);
    let _e66 = rough_1;
    let _e67 = rough_1;
    a_6 = max((_e66 * _e67), 0.003f);
    let _e72 = NoH_2;
    let _e73 = a_6;
    let _e74 = D_GGX(_e72, _e73);
    D = _e74;
    let _e76 = NoV_2;
    let _e77 = NoL_2;
    let _e78 = a_6;
    let _e79 = V_SmithGGX(_e76, _e77, _e78);
    Vis = _e79;
    let _e81 = VoH;
    let _e82 = f0_3;
    let _e83 = F_Schlick(_e81, _e82);
    F = _e83;
    let _e85 = D;
    let _e86 = Vis;
    let _e88 = F;
    spec = ((_e85 * _e86) * _e88);
    let _e92 = F;
    let _e95 = albedo_1;
    diff = (((vec3(1f) - _e92) * _e95) / vec3(3.1415927f));
    let _e101 = diff;
    let _e102 = spec;
    let _e104 = lightCol_1;
    let _e106 = NoL_2;
    outCol = (((_e101 + _e102) * _e104) * _e106);
    let _e109 = coatWeight_1;
    if (_e109 > 0.001f) {
        {
            let _e112 = coatRough_1;
            let _e113 = coatRough_1;
            ca = max((_e112 * _e113), 0.002f);
            let _e118 = NoH_2;
            let _e119 = ca;
            let _e120 = D_GGX(_e118, _e119);
            cD = _e120;
            let _e122 = NoV_2;
            let _e123 = NoL_2;
            let _e124 = ca;
            let _e125 = V_SmithGGX(_e122, _e123, _e124);
            cVis = _e125;
            let _e132 = VoH;
            cF = (0.048f + (0.952f * pow(clamp((1f - _e132), 0f, 1f), 5f)));
            let _e142 = outCol;
            let _e144 = coatWeight_1;
            let _e145 = cF;
            let _e149 = cD;
            let _e150 = cVis;
            let _e152 = cF;
            let _e154 = coatWeight_1;
            let _e157 = lightCol_1;
            let _e159 = NoL_2;
            outCol = ((_e142 * (1f - (_e144 * _e145))) + ((vec3((((_e149 * _e150) * _e152) * _e154)) * _e157) * _e159));
        }
    }
    let _e162 = outCol;
    return _e162;
}

fn stoneLithologyAlbedo(id_2: f32, uv: vec2<f32>) -> vec3<f32> {
    var id_3: f32;
    var uv_1: vec2<f32>;
    var speckle: f32;
    var micro: f32;
    var base: vec3<f32>;
    var base_1: vec3<f32>;
    var mica: f32;
    var base_2: vec3<f32>;
    var base_3: vec3<f32>;

    id_3 = id_2;
    uv_1 = uv;
    let _e18 = uv_1;
    let _e21 = id_3;
    let _e26 = fbm2_(((_e18 * 115f) + vec2((_e21 * 37f))));
    speckle = _e26;
    let _e28 = uv_1;
    let _e31 = id_3;
    let _e36 = vnoise2_(((_e28 * 240f) + vec2((_e31 * 19f))));
    micro = _e36;
    let _e38 = id_3;
    if (_e38 < 0.48f) {
        {
            let _e49 = speckle;
            base = mix(vec3<f32>(0.055f, 0.058f, 0.064f), vec3<f32>(0.095f, 0.1f, 0.108f), vec3(_e49));
            let _e53 = base;
            let _e56 = micro;
            return (_e53 * (0.9f + (0.2f * _e56)));
        }
    } else {
        let _e60 = id_3;
        if (_e60 < 0.78f) {
            {
                let _e71 = speckle;
                base_1 = mix(vec3<f32>(0.105f, 0.108f, 0.114f), vec3<f32>(0.168f, 0.172f, 0.178f), vec3(_e71));
                let _e77 = micro;
                mica = smoothstep(0.78f, 0.94f, _e77);
                let _e80 = base_1;
                let _e85 = mica;
                return mix(_e80, vec3<f32>(0.24f, 0.24f, 0.25f), vec3((_e85 * 0.4f)));
            }
        } else {
            let _e90 = id_3;
            if (_e90 < 0.9f) {
                {
                    let _e101 = speckle;
                    base_2 = mix(vec3<f32>(0.135f, 0.122f, 0.108f), vec3<f32>(0.195f, 0.178f, 0.156f), vec3(_e101));
                    let _e105 = base_2;
                    let _e108 = micro;
                    return (_e105 * (0.92f + (0.16f * _e108)));
                }
            } else {
                {
                    let _e120 = speckle;
                    base_3 = mix(vec3<f32>(0.23f, 0.228f, 0.222f), vec3<f32>(0.31f, 0.305f, 0.296f), vec3(_e120));
                    let _e124 = base_3;
                    let _e127 = micro;
                    return (_e124 * (0.93f + (0.14f * _e127)));
                }
            }
        }
    }
}

fn evalHeroMaterial(p_22: vec3<f32>, N_6: vec3<f32>) -> Mat {
    var p_23: vec3<f32>;
    var N_7: vec3<f32>;
    var m: Mat;
    var q_2: vec3<f32>;
    var openAmt_3: f32;
    var topFace: f32;
    var agg_1: vec4<f32>;
    var tar_1: vec4<f32>;
    var stoneMask_1: f32;
    var wearPolish_1: f32;
    var stoneId_1: f32;
    var dust: f32;
    var grit_1: f32;
    var bitumenCol: vec3<f32>;
    var bitumenRough: f32;
    var stoneCol: vec3<f32>;
    var skirt: f32;
    var stoneRough: f32;
    var topAlbedo: vec3<f32>;
    var topRough: f32;
    var topF0_: vec3<f32>;
    var tarMask_1: f32;
    var wetHalo_1: f32;
    var cf_2: vec4<f32>;
    var tarFlow: f32;
    var tarAlbedo: vec3<f32>;
    var tarEdgeDust: f32;
    var tarRough: f32;
    var topCoatW: f32;
    var topCoatR: f32;
    var v3_: vec3<f32>;
    var sideStoneMask: f32;
    var subBase: f32;
    var sideUV: vec2<f32>;
    var sideStoneCol: vec3<f32>;
    var sideBinderCol: vec3<f32>;
    var sideAlbedo: vec3<f32>;
    var sawMarks: f32;
    var sideRough: f32;
    var sideTar: f32;
    var bOff: vec3<f32> = vec3(0f);
    var eps: f32 = 0.0025f;
    var n0_: f32;
    var nx: f32;
    var nz: f32;
    var gritAmp: f32;
    var t0_: f32;
    var tx: f32;
    var tz: f32;
    var dir_1: vec2<f32> = vec2<f32>(0.82472885f, 0.5655284f);
    var nrm_1: vec2<f32>;
    var flowGrad: vec2<f32>;

    p_23 = p_22;
    N_7 = N_6;
    m.f0_ = vec3(0.04f);
    m.coatWeight = 0f;
    m.coatRough = 0.08f;
    let _e27 = N_7;
    m.bumpN = _e27;
    let _e28 = p_23;
    q_2 = (_e28 - vec3<f32>(0f, 0.19f, 0f));
    let _e38 = u.open;
    openAmt_3 = clamp(_e38, 0f, 1f);
    let _e45 = N_7;
    topFace = smoothstep(0.45f, 0.82f, _e45.y);
    let _e49 = q_2;
    let _e51 = evalAggregate(_e49.xz);
    agg_1 = _e51;
    let _e53 = q_2;
    let _e55 = openAmt_3;
    let _e56 = agg_1;
    let _e58 = evalTarAndCrack(_e53.xz, _e55, _e56.x);
    tar_1 = _e58;
    let _e60 = agg_1;
    stoneMask_1 = _e60.y;
    let _e63 = agg_1;
    wearPolish_1 = _e63.z;
    let _e66 = agg_1;
    stoneId_1 = _e66.w;
    let _e69 = q_2;
    let _e77 = fbm2_(((_e69.xz * 14f) + vec2<f32>(9.4f, 2.1f)));
    dust = _e77;
    let _e79 = q_2;
    let _e83 = fbm2_((_e79.xz * 78f));
    grit_1 = _e83;
    let _e93 = dust;
    let _e96 = grit_1;
    bitumenCol = mix(vec3<f32>(0.02f, 0.021f, 0.024f), vec3<f32>(0.04f, 0.041f, 0.044f), vec3(((_e93 * 0.55f) + (_e96 * 0.25f))));
    let _e105 = grit_1;
    bitumenRough = mix(0.86f, 0.96f, _e105);
    let _e108 = stoneId_1;
    let _e109 = q_2;
    let _e111 = stoneLithologyAlbedo(_e108, _e109.xz);
    stoneCol = _e111;
    let _e115 = agg_1;
    skirt = smoothstep(0.005f, 0.014f, _e115.x);
    let _e119 = bitumenCol;
    let _e122 = stoneCol;
    let _e123 = skirt;
    stoneCol = mix((_e119 * 1.15f), _e122, vec3(_e123));
    let _e128 = wearPolish_1;
    stoneRough = mix(0.78f, 0.26f, _e128);
    let _e131 = stoneId_1;
    if (_e131 >= 0.9f) {
        {
            let _e134 = stoneRough;
            let _e136 = wearPolish_1;
            stoneRough = mix(_e134, 0.18f, _e136);
        }
    }
    let _e138 = bitumenCol;
    let _e139 = stoneCol;
    let _e140 = stoneMask_1;
    topAlbedo = mix(_e138, _e139, vec3(_e140));
    let _e144 = bitumenRough;
    let _e145 = stoneRough;
    let _e146 = stoneMask_1;
    topRough = mix(_e144, _e145, _e146);
    let _e153 = stoneMask_1;
    let _e156 = wearPolish_1;
    topF0_ = mix(vec3(0.028f), vec3(0.042f), vec3((_e153 * (0.5f + (0.5f * _e156)))));
    let _e163 = tar_1;
    tarMask_1 = _e163.y;
    let _e166 = tar_1;
    let _e169 = tarMask_1;
    wetHalo_1 = (_e166.w * (1f - _e169));
    let _e173 = topAlbedo;
    let _e176 = wetHalo_1;
    topAlbedo = (_e173 * (1f - (0.55f * _e176)));
    let _e180 = topRough;
    let _e182 = wetHalo_1;
    topRough = mix(_e180, 0.3f, (_e182 * 0.65f));
    let _e186 = q_2;
    let _e188 = crackField(_e186.xz);
    cf_2 = _e188;
    let _e190 = cf_2;
    let _e194 = cf_2;
    let _e199 = fbm2_(vec2<f32>((_e190.y * 16f), (_e194.z * 48f)));
    tarFlow = _e199;
    let _e209 = tarFlow;
    tarAlbedo = mix(vec3<f32>(0.011f, 0.012f, 0.014f), vec3<f32>(0.017f, 0.018f, 0.02f), vec3(_e209));
    let _e215 = tarMask_1;
    tarEdgeDust = (smoothstep(0.95f, 0.25f, _e215) * 0.1f);
    let _e222 = tarFlow;
    let _e224 = tarEdgeDust;
    tarRough = (mix(0.055f, 0.115f, _e222) + _e224);
    let _e227 = topAlbedo;
    let _e228 = tarAlbedo;
    let _e229 = tarMask_1;
    topAlbedo = mix(_e227, _e228, vec3(_e229));
    let _e232 = topRough;
    let _e233 = tarRough;
    let _e234 = tarMask_1;
    topRough = mix(_e232, _e233, _e234);
    let _e236 = topF0_;
    let _e239 = tarMask_1;
    topF0_ = mix(_e236, vec3(0.046f), vec3(_e239));
    let _e242 = tarMask_1;
    topCoatW = (_e242 * 0.95f);
    let _e248 = tarFlow;
    topCoatR = mix(0.035f, 0.075f, _e248);
    let _e251 = q_2;
    let _e259 = voronoiStone3D(((_e251 * 11.2f) + vec3<f32>(2.7f, 1.3f, 5.1f)));
    v3_ = _e259;
    let _e263 = v3_;
    let _e267 = v3_;
    sideStoneMask = (smoothstep(0.04f, 0.11f, _e263.x) * step(0.18f, _e267.z));
    let _e281 = q_2;
    subBase = smoothstep(-0.04f, -0.17f, _e281.y);
    let _e285 = q_2;
    let _e287 = q_2;
    let _e290 = q_2;
    sideUV = vec2<f32>((_e285.x + _e287.z), _e290.y);
    let _e294 = v3_;
    let _e296 = sideUV;
    let _e299 = stoneLithologyAlbedo(_e294.z, (_e296 * 1.15f));
    sideStoneCol = _e299;
    let _e309 = subBase;
    let _e312 = sideUV;
    let _e315 = fbm2_((_e312 * 28f));
    sideBinderCol = mix(vec3<f32>(0.028f, 0.03f, 0.033f), vec3<f32>(0.058f, 0.056f, 0.054f), vec3(((_e309 * 0.65f) + (_e315 * 0.35f))));
    let _e322 = sideBinderCol;
    let _e323 = sideStoneCol;
    let _e326 = sideStoneMask;
    sideAlbedo = mix(_e322, (_e323 * 0.9f), vec3(_e326));
    let _e330 = q_2;
    let _e334 = q_2;
    let _e336 = q_2;
    sawMarks = ((sin(((_e330.y * 190f) + ((_e334.x + _e336.z) * 14f))) * 0.5f) + 0.5f);
    let _e348 = sideAlbedo;
    let _e351 = sawMarks;
    sideAlbedo = (_e348 * (0.94f + (0.08f * _e351)));
    let _e357 = sideStoneMask;
    sideRough = mix(0.88f, 0.54f, _e357);
    let _e361 = topFace;
    let _e369 = q_2;
    let _e377 = openAmt_3;
    let _e379 = cf_2;
    sideTar = (((1f - _e361) * smoothstep(-0.02f, 0.19f, _e369.y)) * (1f - smoothstep(0.015f, mix(0.042f, 0.115f, _e377), _e379.x)));
    let _e385 = sideAlbedo;
    let _e386 = tarAlbedo;
    let _e387 = sideTar;
    sideAlbedo = mix(_e385, _e386, vec3(_e387));
    let _e390 = sideRough;
    let _e392 = sideTar;
    sideRough = mix(_e390, 0.1f, _e392);
    let _e395 = sideAlbedo;
    let _e396 = topAlbedo;
    let _e397 = topFace;
    m.albedo = mix(_e395, _e396, vec3(_e397));
    let _e401 = sideRough;
    let _e402 = topRough;
    let _e403 = topFace;
    m.roughness = mix(_e401, _e402, _e403);
    let _e408 = topF0_;
    let _e409 = topFace;
    m.f0_ = mix(vec3(0.032f), _e408, vec3(_e409));
    let _e413 = sideTar;
    let _e416 = topCoatW;
    let _e417 = topFace;
    m.coatWeight = mix((_e413 * 0.75f), _e416, _e417);
    let _e421 = topCoatR;
    let _e422 = topFace;
    m.coatRough = mix(0.07f, _e421, _e422);
    let _e427 = topFace;
    if (_e427 > 0.1f) {
        {
            let _e432 = q_2;
            let _e436 = fbm2_((_e432.xz * 72f));
            n0_ = _e436;
            let _e438 = q_2;
            let _e440 = eps;
            let _e446 = fbm2_(((_e438.xz + vec2<f32>(_e440, 0f)) * 72f));
            nx = _e446;
            let _e448 = q_2;
            let _e451 = eps;
            let _e456 = fbm2_(((_e448.xz + vec2<f32>(0f, _e451)) * 72f));
            nz = _e456;
            let _e460 = stoneMask_1;
            let _e464 = tarMask_1;
            gritAmp = (mix(0.16f, 0.07f, _e460) * (1f - (0.88f * _e464)));
            let _e469 = bOff;
            let _e470 = n0_;
            let _e471 = nx;
            let _e474 = n0_;
            let _e475 = nz;
            let _e478 = gritAmp;
            let _e479 = eps;
            let _e484 = topFace;
            bOff = (_e469 + (((vec3<f32>((_e470 - _e471), 0f, (_e474 - _e475)) * (_e478 / _e479)) * 0.018f) * _e484));
            let _e487 = tarMask_1;
            if (_e487 > 0.05f) {
                {
                    let _e490 = cf_2;
                    let _e494 = cf_2;
                    let _e499 = vnoise2_(vec2<f32>((_e490.y * 22f), (_e494.z * 62f)));
                    t0_ = _e499;
                    let _e501 = cf_2;
                    let _e507 = cf_2;
                    let _e512 = vnoise2_(vec2<f32>(((_e501.y + 0.004f) * 22f), (_e507.z * 62f)));
                    tx = _e512;
                    let _e514 = cf_2;
                    let _e518 = cf_2;
                    let _e525 = vnoise2_(vec2<f32>((_e514.y * 22f), ((_e518.z + 0.004f) * 62f)));
                    tz = _e525;
                    let _e535 = dir_1;
                    let _e538 = dir_1;
                    nrm_1 = vec2<f32>(-(_e535.y), _e538.x);
                    let _e542 = dir_1;
                    let _e543 = t0_;
                    let _e544 = tx;
                    let _e549 = nrm_1;
                    let _e550 = t0_;
                    let _e551 = tz;
                    flowGrad = (((_e542 * (_e543 - _e544)) * 0.35f) + ((_e549 * (_e550 - _e551)) * 0.85f));
                    let _e558 = bOff;
                    let _e559 = flowGrad;
                    let _e562 = flowGrad;
                    let _e567 = tarMask_1;
                    let _e569 = topFace;
                    bOff = (_e558 + (((vec3<f32>(_e559.x, 0f, _e562.y) * 0.055f) * _e567) * _e569));
                }
            }
        }
    } else {
        {
            let _e572 = bOff;
            let _e574 = sawMarks;
            let _e582 = topFace;
            bOff = (_e572 + (vec3<f32>(0f, ((_e574 - 0.5f) * 0.04f), 0f) * (1f - _e582)));
        }
    }
    let _e587 = N_7;
    let _e588 = bOff;
    m.bumpN = normalize((_e587 + _e588));
    let _e591 = u.light_mode;
    if (_e591 == 1i) {
        {
            m.albedo = vec3(0.28f);
            m.f0_ = vec3(0.04f);
        }
    }
    let _e600 = m;
    return _e600;
}

fn shadeSurface(p_24: vec3<f32>, N_8: vec3<f32>, V_2: vec3<f32>, m_1: Mat, isBench: bool) -> vec3<f32> {
    var p_25: vec3<f32>;
    var N_9: vec3<f32>;
    var V_3: vec3<f32>;
    var m_2: Mat;
    var isBench_1: bool;
    var ao: f32;
    var keyDir: vec3<f32>;
    var keyCol: vec3<f32>;
    var fillDir: vec3<f32>;
    var fillCol: vec3<f32>;
    var rimDir: vec3<f32>;
    var rimCol: vec3<f32>;
    var shadowK: f32 = 14f;
    var Ns: vec3<f32>;
    var shKey: f32;
    var shRim: f32;
    var col_1: vec3<f32> = vec3(0f);
    var R: vec3<f32>;
    var NoV_3: f32;
    var diffEnv: vec3<f32>;
    var Fenv: vec3<f32>;
    var specDir: vec3<f32>;
    var specEnv: vec3<f32>;
    var envAtten: f32;
    var coatEnv: vec3<f32>;
    var cF_1: f32;
    var dBox: vec2<f32>;
    var distEdge: f32;
    var contactAO: f32;

    p_25 = p_24;
    N_9 = N_8;
    V_3 = V_2;
    m_2 = m_1;
    isBench_1 = isBench;
    let _e24 = p_25;
    let _e25 = N_9;
    let _e26 = calcAO(_e24, _e25);
    ao = _e26;
    let _e36 = u.light_mode;
    if (_e36 == 0i) {
        {
            keyDir = vec3<f32>(-0.59898263f, 0.6488978f, 0.46920305f);
            keyCol = vec3<f32>(2.15f, 2.09f, 2f);
            fillDir = vec3<f32>(0.7596203f, 0.44977516f, 0.4697652f);
            fillCol = vec3<f32>(0.62f, 0.68f, 0.78f);
            rimDir = vec3<f32>(0.1797844f, 0.47942504f, -0.8589699f);
            rimCol = vec3<f32>(1.15f, 1.18f, 1.24f);
            shadowK = 13f;
        }
    } else {
        let _e81 = u.light_mode;
        if (_e81 == 1i) {
            {
                keyDir = vec3<f32>(-0.55129707f, 0.6816036f, 0.48113194f);
                keyCol = vec3(1.85f);
                fillDir = vec3<f32>(0.7204324f, 0.48028824f, 0.5003003f);
                fillCol = vec3(0.6f);
                rimDir = vec3<f32>(0.15011263f, 0.52039045f, -0.8406307f);
                rimCol = vec3(0.85f);
                shadowK = 13f;
            }
        } else {
            let _e120 = u.light_mode;
            if (_e120 == 2i) {
                {
                    keyDir = vec3<f32>(-0.9205064f, 0.25013763f, 0.30016515f);
                    keyCol = vec3<f32>(3.15f, 3f, 2.82f);
                    fillDir = vec3<f32>(0.80257237f, 0.40128618f, 0.44141477f);
                    fillCol = vec3<f32>(0.45f, 0.5f, 0.58f);
                    rimDir = vec3<f32>(0.25052667f, 0.42088476f, -0.8718328f);
                    rimCol = vec3<f32>(0.68f, 0.72f, 0.78f);
                    shadowK = 18f;
                }
            } else {
                {
                    keyDir = vec3<f32>(0.11999401f, 0.43997803f, -0.8899555f);
                    keyCol = vec3<f32>(3.05f, 2.98f, 2.88f);
                    fillDir = vec3<f32>(-0.348868f, 0.5781241f, 0.73760664f);
                    fillCol = vec3<f32>(0.62f, 0.66f, 0.74f);
                    rimDir = vec3<f32>(0.75203323f, 0.36097598f, -0.5514911f);
                    rimCol = vec3<f32>(0.95f, 0.98f, 1.04f);
                    shadowK = 15f;
                }
            }
        }
    }
    let _e208 = m_2;
    Ns = _e208.bumpN;
    let _e211 = p_25;
    let _e212 = N_9;
    let _e213 = keyDir;
    let _e214 = shadowK;
    let _e215 = calcSoftShadow(_e211, _e212, _e213, _e214);
    shKey = _e215;
    let _e217 = p_25;
    let _e218 = N_9;
    let _e219 = rimDir;
    let _e220 = shadowK;
    let _e223 = calcSoftShadow(_e217, _e218, _e219, (_e220 * 0.85f));
    shRim = _e223;
    let _e228 = col_1;
    let _e229 = Ns;
    let _e230 = V_3;
    let _e231 = keyDir;
    let _e232 = keyCol;
    let _e233 = m_2;
    let _e235 = m_2;
    let _e237 = m_2;
    let _e239 = m_2;
    let _e241 = m_2;
    let _e243 = evalDirectPBR(_e229, _e230, _e231, _e232, _e233.albedo, _e235.roughness, _e237.f0_, _e239.coatWeight, _e241.coatRough);
    let _e244 = shKey;
    col_1 = (_e228 + (_e243 * _e244));
    let _e247 = col_1;
    let _e248 = Ns;
    let _e249 = V_3;
    let _e250 = fillDir;
    let _e251 = fillCol;
    let _e252 = m_2;
    let _e254 = m_2;
    let _e256 = m_2;
    let _e258 = m_2;
    let _e260 = m_2;
    let _e262 = evalDirectPBR(_e248, _e249, _e250, _e251, _e252.albedo, _e254.roughness, _e256.f0_, _e258.coatWeight, _e260.coatRough);
    let _e265 = ao;
    col_1 = (_e247 + (_e262 * (0.65f + (0.35f * _e265))));
    let _e270 = col_1;
    let _e271 = Ns;
    let _e272 = V_3;
    let _e273 = rimDir;
    let _e274 = rimCol;
    let _e275 = m_2;
    let _e277 = m_2;
    let _e279 = m_2;
    let _e281 = m_2;
    let _e283 = m_2;
    let _e285 = evalDirectPBR(_e271, _e272, _e273, _e274, _e275.albedo, _e277.roughness, _e279.f0_, _e281.coatWeight, _e283.coatRough);
    let _e286 = shRim;
    col_1 = (_e270 + (_e285 * _e286));
    let _e289 = V_3;
    let _e291 = Ns;
    R = reflect(-(_e289), _e291);
    let _e294 = Ns;
    let _e295 = V_3;
    NoV_3 = max(dot(_e294, _e295), 0.001f);
    let _e300 = Ns;
    let _e303 = Ns;
    let _e307 = u.light_mode;
    let _e308 = studioEnv(normalize(vec3<f32>(_e300.x, 0.15f, _e303.z)), _e307);
    let _e318 = u.light_mode;
    let _e319 = studioEnv(vec3<f32>(0f, 1f, 0f), _e318);
    let _e320 = Ns;
    diffEnv = mix(_e308, _e319, vec3(clamp(((_e320.y * 0.5f) + 0.5f), 0f, 1f)));
    let _e332 = NoV_3;
    let _e333 = m_2;
    let _e335 = F_Schlick(_e332, _e333.f0_);
    Fenv = _e335;
    let _e337 = col_1;
    let _e338 = m_2;
    let _e340 = diffEnv;
    let _e343 = Fenv;
    let _e349 = ao;
    col_1 = (_e337 + ((((_e338.albedo * _e340) * (vec3(1f) - _e343)) * 0.36f) * _e349));
    let _e352 = R;
    let _e353 = Ns;
    let _e354 = m_2;
    let _e356 = m_2;
    specDir = normalize(mix(_e352, _e353, vec3(((_e354.roughness * _e356.roughness) * 0.55f))));
    let _e365 = specDir;
    let _e366 = u.light_mode;
    let _e367 = studioEnv(_e365, _e366);
    specEnv = _e367;
    let _e370 = m_2;
    envAtten = (pow(clamp((1f - _e370.roughness), 0f, 1f), 2.1f) * 0.82f);
    let _e381 = col_1;
    let _e382 = specEnv;
    let _e383 = Fenv;
    let _e385 = envAtten;
    let _e389 = ao;
    col_1 = (_e381 + (((_e382 * _e383) * _e385) * (0.45f + (0.55f * _e389))));
    let _e394 = m_2;
    if (_e394.coatWeight > 0.001f) {
        {
            let _e398 = R;
            let _e399 = u.light_mode;
            let _e400 = studioEnv(_e398, _e399);
            coatEnv = _e400;
            let _e407 = NoV_3;
            cF_1 = (0.046f + (0.954f * pow(clamp((1f - _e407), 0f, 1f), 5f)));
            let _e417 = col_1;
            let _e418 = coatEnv;
            let _e419 = cF_1;
            let _e421 = m_2;
            let _e426 = ao;
            col_1 = (_e417 + (((_e418 * _e419) * _e421.coatWeight) * (0.58f + (0.42f * _e426))));
        }
    }
    let _e431 = isBench_1;
    if _e431 {
        {
            let _e432 = p_25;
            dBox = (abs(_e432.xz) - vec2<f32>(1.08f, 0.82f));
            let _e442 = dBox;
            let _e447 = dBox;
            let _e449 = dBox;
            distEdge = (length(max(_e442, vec2(0f))) + min(max(_e447.x, _e449.y), 0f));
            let _e459 = distEdge;
            contactAO = smoothstep(-0.02f, 0.22f, _e459);
            let _e462 = col_1;
            let _e465 = contactAO;
            col_1 = (_e462 * mix(0.42f, 1f, _e465));
        }
    }
    let _e468 = col_1;
    return _e468;
}

fn acesFilm(x_4: vec3<f32>) -> vec3<f32> {
    var x_5: vec3<f32>;
    var a_7: f32 = 2.51f;
    var b_3: f32 = 0.03f;
    var c_1: f32 = 2.43f;
    var d_6: f32 = 0.59f;
    var e_1: f32 = 0.14f;

    x_5 = x_4;
    let _e26 = x_5;
    let _e27 = a_7;
    let _e28 = x_5;
    let _e30 = b_3;
    let _e34 = x_5;
    let _e35 = c_1;
    let _e36 = x_5;
    let _e38 = d_6;
    let _e42 = e_1;
    return clamp(((_e26 * ((_e27 * _e28) + vec3(_e30))) / ((_e34 * ((_e35 * _e36) + vec3(_e38))) + vec3(_e42))), vec3(0f), vec3(1f));
}

fn main_1() {
    var uv_2: vec2<f32>;
    var ro_1: vec3<f32>;
    var ta: vec3<f32>;
    var focal: f32;
    var cw: vec3<f32>;
    var cu: vec3<f32>;
    var cv: vec3<f32>;
    var rd_4: vec3<f32>;
    var t_1: f32 = 0f;
    var tMax: f32 = 18f;
    var hit: bool = false;
    var i_7: i32 = 0i;
    var p_26: vec3<f32>;
    var d_7: f32;
    var local: f32;
    var stepScale: f32;
    var col_2: vec3<f32>;
    var p_27: vec3<f32>;
    var dHero: f32;
    var isBench_2: bool;
    var local_1: vec3<f32>;
    var N_10: vec3<f32>;
    var V_4: vec3<f32>;
    var m_3: Mat;
    var benchGrain: f32;
    var local_2: vec3<f32>;
    var fade: f32;
    var bg: vec3<f32>;
    var local_3: f32;
    var exposure: f32;
    var lum: f32;
    var qv: vec2<f32>;
    var vig: f32;

    let _e15 = gl_FragCoord_1;
    let _e18 = u.res;
    let _e22 = u.res;
    uv_2 = ((_e15.xy - (0.5f * _e18.xy)) / vec2(_e22.y));
    let _e30 = u.cam_mode;
    if (_e30 == 1i) {
        {
            ro_1 = vec3<f32>(0.18f, 0.72f, 0.86f);
            ta = vec3<f32>(0.02f, 0.34f, 0f);
            focal = 2.35f;
        }
    } else {
        {
            ro_1 = vec3<f32>(0.46f, 1.86f, 2.88f);
            ta = vec3<f32>(0f, 0.16f, 0.02f);
            focal = 2.05f;
        }
    }
    let _e51 = ta;
    let _e52 = ro_1;
    cw = normalize((_e51 - _e52));
    let _e56 = cw;
    cu = normalize(cross(_e56, vec3<f32>(0f, 1f, 0f)));
    let _e64 = cu;
    let _e65 = cw;
    cv = cross(_e64, _e65);
    let _e68 = uv_2;
    let _e70 = cu;
    let _e72 = uv_2;
    let _e74 = cv;
    let _e77 = focal;
    let _e78 = cw;
    rd_4 = normalize((((_e68.x * _e70) + (_e72.y * _e74)) + (_e77 * _e78)));
    loop {
        let _e91 = i_7;
        if !((_e91 < 140i)) {
            break;
        }
        {
            let _e98 = ro_1;
            let _e99 = rd_4;
            let _e100 = t_1;
            p_26 = (_e98 + (_e99 * _e100));
            let _e104 = p_26;
            let _e105 = map(_e104);
            d_7 = _e105;
            let _e107 = d_7;
            let _e110 = t_1;
            if (_e107 < (0.00055f * (1f + (_e110 * 0.35f)))) {
                {
                    hit = true;
                    break;
                }
            }
            let _e117 = d_7;
            if (_e117 < 0.12f) {
                local = 0.62f;
            } else {
                local = 0.9f;
            }
            let _e123 = local;
            stepScale = _e123;
            let _e125 = t_1;
            let _e126 = d_7;
            let _e127 = stepScale;
            t_1 = (_e125 + max((_e126 * _e127), 0.0005f));
            let _e132 = t_1;
            let _e133 = tMax;
            if (_e132 > _e133) {
                break;
            }
        }
        continuing {
            let _e95 = i_7;
            i_7 = (_e95 + 1i);
        }
    }
    let _e136 = hit;
    if !(_e136) {
        {
            let _e138 = rd_4;
            let _e139 = u.light_mode;
            let _e140 = studioEnv(_e138, _e139);
            col_2 = (_e140 * 0.72f);
        }
    } else {
        {
            let _e143 = ro_1;
            let _e144 = rd_4;
            let _e145 = t_1;
            p_27 = (_e143 + (_e144 * _e145));
            let _e149 = p_27;
            let _e150 = mapHero(_e149);
            dHero = _e150;
            let _e152 = p_27;
            let _e154 = dHero;
            isBench_2 = (_e152.y <= (_e154 + 0.001f));
            let _e159 = isBench_2;
            if _e159 {
                local_1 = vec3<f32>(0f, 1f, 0f);
            } else {
                let _e164 = p_27;
                let _e165 = calcNormal(_e164);
                local_1 = _e165;
            }
            let _e167 = local_1;
            N_10 = _e167;
            let _e169 = rd_4;
            V_4 = -(_e169);
            let _e173 = isBench_2;
            if _e173 {
                {
                    let _e174 = p_27;
                    let _e178 = fbm2_((_e174.xz * 10f));
                    benchGrain = (_e178 * 0.03f);
                    let _e183 = u.light_mode;
                    if (_e183 == 1i) {
                        local_2 = vec3(0.38f);
                    } else {
                        let _e192 = benchGrain;
                        local_2 = (vec3<f32>(0.24f, 0.245f, 0.255f) + vec3(_e192));
                    }
                    let _e196 = local_2;
                    m_3.albedo = _e196;
                    m_3.roughness = 0.8f;
                    m_3.f0_ = vec3(0.03f);
                    m_3.coatWeight = 0f;
                    m_3.coatRough = 0.1f;
                    let _e207 = N_10;
                    m_3.bumpN = _e207;
                }
            } else {
                {
                    let _e208 = p_27;
                    let _e209 = N_10;
                    let _e210 = evalHeroMaterial(_e208, _e209);
                    m_3 = _e210;
                }
            }
            let _e211 = p_27;
            let _e212 = N_10;
            let _e213 = V_4;
            let _e214 = m_3;
            let _e215 = isBench_2;
            let _e216 = shadeSurface(_e211, _e212, _e213, _e214, _e215);
            col_2 = _e216;
            let _e217 = isBench_2;
            if _e217 {
                {
                    let _e220 = p_27;
                    fade = smoothstep(3.6f, 13f, length(_e220.xz));
                    let _e225 = rd_4;
                    let _e226 = u.light_mode;
                    let _e227 = studioEnv(_e225, _e226);
                    bg = (_e227 * 0.72f);
                    let _e231 = col_2;
                    let _e232 = bg;
                    let _e233 = fade;
                    col_2 = mix(_e231, _e232, vec3(_e233));
                }
            }
        }
    }
    let _e236 = u.light_mode;
    if (_e236 == 1i) {
        local_3 = 0.64f;
    } else {
        local_3 = 0.84f;
    }
    let _e242 = local_3;
    exposure = _e242;
    let _e244 = col_2;
    let _e245 = exposure;
    col_2 = (_e244 * _e245);
    let _e247 = col_2;
    let _e248 = acesFilm(_e247);
    col_2 = _e248;
    let _e249 = u.light_mode;
    if (_e249 == 1i) {
        {
            let _e252 = col_2;
            lum = dot(_e252, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
            let _e259 = lum;
            col_2 = vec3(_e259);
        }
    }
    let _e261 = gl_FragCoord_1;
    let _e263 = u.res;
    qv = (_e261.xy / _e263.xy);
    let _e270 = qv;
    let _e273 = qv;
    let _e277 = qv;
    let _e282 = qv;
    vig = (0.9f + (0.1f * pow(((((16f * _e270.x) * _e273.y) * (1f - _e277.x)) * (1f - _e282.y)), 0.18f)));
    let _e291 = col_2;
    let _e292 = vig;
    col_2 = (_e291 * _e292);
    let _e294 = col_2;
    col_2 = pow(max(_e294, vec3(0f)), vec3(0.45454544f));
    let _e303 = col_2;
    col_2 = clamp(_e303, vec3(0.048f), vec3(0.96f));
    let _e309 = col_2;
    fragColor = vec4<f32>(_e309.x, _e309.y, _e309.z, 1f);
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
