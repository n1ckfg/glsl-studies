// Ported from urban/lib/04_wet_asphalt_puddle_and_oil_slick.glsl via the naga GLSL frontend (v31) and
// adapted to the tools/wgsl harness Uniforms block: y flipped for WebGPU,
// strict grayscale forced in light_mode==1. Provenance in credit.md.


struct AsphaltMicro {
    height: f32,
    stoneMask: f32,
    stoneId: f32,
    fineGrit: f32,
}

struct LightRig {
    keyDir: vec3<f32>,
    keyCol: vec3<f32>,
    fillDir: vec3<f32>,
    fillCol: vec3<f32>,
    rimDir: vec3<f32>,
    rimCol: vec3<f32>,
    envGain: f32,
    neutral: bool,
}

struct FragmentOutput {
    @location(0) fragColor: vec4<f32>,
}

const PI: f32 = 3.1415927f;
const TAU: f32 = 6.2831855f;
const BLOCK_HALF: vec3<f32> = vec3<f32>(0.74f, 0.17f, 0.58f);
const BLOCK_TOP: f32 = 0.34f;
const BLOCK_BEVEL: f32 = 0.032f;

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
    let _e18 = p_1;
    p3_ = fract((vec3<f32>(_e18.xyx) * 0.1031f));
    let _e25 = p3_;
    let _e26 = p3_;
    let _e27 = p3_;
    p3_ = (_e25 + vec3(dot(_e26, (_e27.yzx + vec3(33.33f)))));
    let _e35 = p3_;
    let _e37 = p3_;
    let _e40 = p3_;
    return fract(((_e35.x + _e37.y) * _e40.z));
}

fn hash22_(p_2: vec2<f32>) -> vec2<f32> {
    var p_3: vec2<f32>;
    var p3_1: vec3<f32>;

    p_3 = p_2;
    let _e18 = p_3;
    p3_1 = fract((vec3<f32>(_e18.xyx) * vec3<f32>(0.1031f, 0.103f, 0.0973f)));
    let _e28 = p3_1;
    let _e29 = p3_1;
    let _e30 = p3_1;
    p3_1 = (_e28 + vec3(dot(_e29, (_e30.yzx + vec3(33.33f)))));
    let _e38 = p3_1;
    let _e40 = p3_1;
    let _e43 = p3_1;
    return fract(((_e38.xx + _e40.yz) * _e43.zy));
}

fn hash33_(p3_2: vec3<f32>) -> vec3<f32> {
    var p3_3: vec3<f32>;

    p3_3 = p3_2;
    let _e18 = p3_3;
    p3_3 = fract((_e18 * vec3<f32>(0.1031f, 0.103f, 0.0973f)));
    let _e25 = p3_3;
    let _e26 = p3_3;
    let _e27 = p3_3;
    p3_3 = (_e25 + vec3(dot(_e26, (_e27.yxz + vec3(33.33f)))));
    let _e35 = p3_3;
    let _e37 = p3_3;
    let _e40 = p3_3;
    return fract(((_e35.xxy + _e37.yxx) * _e40.zyx));
}

fn vnoise2_(p_4: vec2<f32>) -> f32 {
    var p_5: vec2<f32>;
    var i: vec2<f32>;
    var f: vec2<f32>;
    var u: vec2<f32>;
    var a: f32;
    var b: f32;
    var c: f32;
    var d: f32;

    p_5 = p_4;
    let _e18 = p_5;
    i = floor(_e18);
    let _e21 = p_5;
    f = fract(_e21);
    let _e24 = f;
    let _e25 = f;
    let _e29 = f;
    u = ((_e24 * _e25) * (vec2(3f) - (2f * _e29)));
    let _e35 = i;
    let _e36 = hash12_(_e35);
    a = _e36;
    let _e38 = i;
    let _e43 = hash12_((_e38 + vec2<f32>(1f, 0f)));
    b = _e43;
    let _e45 = i;
    let _e50 = hash12_((_e45 + vec2<f32>(0f, 1f)));
    c = _e50;
    let _e52 = i;
    let _e57 = hash12_((_e52 + vec2<f32>(1f, 1f)));
    d = _e57;
    let _e59 = a;
    let _e60 = b;
    let _e61 = u;
    let _e64 = c;
    let _e65 = d;
    let _e66 = u;
    let _e69 = u;
    return mix(mix(_e59, _e60, _e61.x), mix(_e64, _e65, _e66.x), _e69.y);
}

fn fbm2_(p_6: vec2<f32>) -> f32 {
    var p_7: vec2<f32>;
    var v: f32 = 0f;
    var a_1: f32 = 0.5f;
    var rot: mat2x2<f32> = mat2x2<f32>(vec2<f32>(0.8f, 0.6f), vec2<f32>(-0.6f, 0.8f));
    var i_1: i32 = 0i;

    p_7 = p_6;
    loop {
        let _e33 = i_1;
        if !((_e33 < 4i)) {
            break;
        }
        {
            let _e40 = v;
            let _e41 = a_1;
            let _e42 = p_7;
            let _e43 = vnoise2_(_e42);
            v = (_e40 + (_e41 * _e43));
            let _e46 = rot;
            let _e47 = p_7;
            p_7 = (((_e46 * _e47) * 2.04f) + vec2<f32>(13.7f, 7.1f));
            let _e55 = a_1;
            a_1 = (_e55 * 0.5f);
        }
        continuing {
            let _e37 = i_1;
            i_1 = (_e37 + 1i);
        }
    }
    let _e58 = v;
    return _e58;
}

fn voronoiAggregate(x: vec2<f32>) -> vec3<f32> {
    var x_1: vec2<f32>;
    var n: vec2<f32>;
    var f_1: vec2<f32>;
    var md1_: f32 = 8f;
    var md2_: f32 = 8f;
    var bestCell: vec2<f32> = vec2(0f);
    var j: i32 = -1i;
    var i_2: i32;
    var g: vec2<f32>;
    var o: vec2<f32>;
    var r: vec2<f32>;
    var d_1: f32;
    var f1_: f32;
    var f2_: f32;

    x_1 = x;
    let _e18 = x_1;
    n = floor(_e18);
    let _e21 = x_1;
    f_1 = fract(_e21);
    loop {
        let _e34 = j;
        if !((_e34 <= 1i)) {
            break;
        }
        {
            i_2 = -1i;
            loop {
                let _e44 = i_2;
                if !((_e44 <= 1i)) {
                    break;
                }
                {
                    let _e51 = i_2;
                    let _e53 = j;
                    g = vec2<f32>(f32(_e51), f32(_e53));
                    let _e57 = n;
                    let _e58 = g;
                    let _e60 = hash22_((_e57 + _e58));
                    o = _e60;
                    let _e62 = g;
                    let _e65 = o;
                    let _e70 = f_1;
                    r = ((_e62 + (vec2(0.12f) + (0.76f * _e65))) - _e70);
                    let _e73 = r;
                    let _e74 = r;
                    d_1 = dot(_e73, _e74);
                    let _e77 = d_1;
                    let _e78 = md1_;
                    if (_e77 < _e78) {
                        {
                            let _e80 = md1_;
                            md2_ = _e80;
                            let _e81 = d_1;
                            md1_ = _e81;
                            let _e82 = n;
                            let _e83 = g;
                            bestCell = (_e82 + _e83);
                        }
                    } else {
                        let _e85 = d_1;
                        let _e86 = md2_;
                        if (_e85 < _e86) {
                            {
                                let _e88 = d_1;
                                md2_ = _e88;
                            }
                        }
                    }
                }
                continuing {
                    let _e48 = i_2;
                    i_2 = (_e48 + 1i);
                }
            }
        }
        continuing {
            let _e38 = j;
            j = (_e38 + 1i);
        }
    }
    let _e89 = md1_;
    f1_ = sqrt(_e89);
    let _e92 = md2_;
    f2_ = sqrt(_e92);
    let _e95 = f1_;
    let _e96 = f2_;
    let _e97 = f1_;
    let _e99 = bestCell;
    let _e100 = hash12_(_e99);
    return vec3<f32>(_e95, (_e96 - _e97), _e100);
}

fn voronoi3D(x_2: vec3<f32>) -> vec2<f32> {
    var x_3: vec3<f32>;
    var n_1: vec3<f32>;
    var f_2: vec3<f32>;
    var md1_1: f32 = 8f;
    var md2_1: f32 = 8f;
    var id: f32 = 0f;
    var k: i32 = -1i;
    var j_1: i32;
    var i_3: i32;
    var g_1: vec3<f32>;
    var o_1: vec3<f32>;
    var r_1: vec3<f32>;
    var d_2: f32;

    x_3 = x_2;
    let _e18 = x_3;
    n_1 = floor(_e18);
    let _e21 = x_3;
    f_2 = fract(_e21);
    loop {
        let _e33 = k;
        if !((_e33 <= 1i)) {
            break;
        }
        {
            j_1 = -1i;
            loop {
                let _e43 = j_1;
                if !((_e43 <= 1i)) {
                    break;
                }
                {
                    i_3 = -1i;
                    loop {
                        let _e53 = i_3;
                        if !((_e53 <= 1i)) {
                            break;
                        }
                        {
                            let _e60 = i_3;
                            let _e62 = j_1;
                            let _e64 = k;
                            g_1 = vec3<f32>(f32(_e60), f32(_e62), f32(_e64));
                            let _e68 = n_1;
                            let _e69 = g_1;
                            let _e71 = hash33_((_e68 + _e69));
                            o_1 = _e71;
                            let _e73 = g_1;
                            let _e76 = o_1;
                            let _e81 = f_2;
                            r_1 = ((_e73 + (vec3(0.15f) + (0.7f * _e76))) - _e81);
                            let _e84 = r_1;
                            let _e85 = r_1;
                            d_2 = dot(_e84, _e85);
                            let _e88 = d_2;
                            let _e89 = md1_1;
                            if (_e88 < _e89) {
                                {
                                    let _e91 = md1_1;
                                    md2_1 = _e91;
                                    let _e92 = d_2;
                                    md1_1 = _e92;
                                    let _e93 = o_1;
                                    id = _e93.x;
                                }
                            } else {
                                let _e95 = d_2;
                                let _e96 = md2_1;
                                if (_e95 < _e96) {
                                    {
                                        let _e98 = d_2;
                                        md2_1 = _e98;
                                    }
                                }
                            }
                        }
                        continuing {
                            let _e57 = i_3;
                            i_3 = (_e57 + 1i);
                        }
                    }
                }
                continuing {
                    let _e47 = j_1;
                    j_1 = (_e47 + 1i);
                }
            }
        }
        continuing {
            let _e37 = k;
            k = (_e37 + 1i);
        }
    }
    let _e99 = md2_1;
    let _e101 = md1_1;
    let _e104 = id;
    return vec2<f32>((sqrt(_e99) - sqrt(_e101)), _e104);
}

fn getWaterLevel() -> f32 {
    var open: f32;

    let _e16 = u.open;
    open = clamp(_e16, 0f, 1f);
    let _e23 = open;
    return mix(0.312f, 0.3345f, _e23);
}

fn basinDepression(xz: vec2<f32>) -> f32 {
    var xz_1: vec2<f32>;
    var q: vec2<f32>;
    var warp1_: f32;
    var warp2_: f32;
    var r_2: f32;
    var bowl: f32;
    var rut: f32;

    xz_1 = xz;
    let _e18 = xz_1;
    q = ((_e18 - vec2<f32>(0.02f, -0.015f)) / vec2<f32>(0.56f, 0.43f));
    let _e29 = xz_1;
    let _e36 = fbm2_(((_e29 * 2.8f) + vec2<f32>(3.1f, 1.7f)));
    warp1_ = (_e36 - 0.5f);
    let _e40 = xz_1;
    let _e48 = fbm2_(((_e40 * 5.6f) + vec2<f32>(-2.4f, 4.9f)));
    warp2_ = (_e48 - 0.5f);
    let _e52 = q;
    let _e53 = warp1_;
    let _e54 = warp2_;
    r_2 = length((_e52 + (vec2<f32>(_e53, _e54) * 0.22f)));
    let _e64 = r_2;
    bowl = (1f - smoothstep(0.08f, 1.06f, _e64));
    let _e68 = xz_1;
    let _e71 = xz_1;
    let _e87 = xz_1;
    rut = (exp(-(pow(((_e68.y + (0.06f * sin((_e71.x * 3.5f)))) * 3.2f), 2f))) * (1f - smoothstep(0.25f, 0.62f, abs(_e87.x))));
    let _e95 = bowl;
    let _e100 = rut;
    return ((0.044f * pow(_e95, 1.25f)) + (0.01f * _e100));
}

fn evalAsphaltMicro(xz_2: vec2<f32>) -> AsphaltMicro {
    var xz_3: vec2<f32>;
    var m: AsphaltMicro;
    var vCoarse: vec3<f32>;
    var coarseStone: f32;
    var coarseH: f32;
    var vMed: vec3<f32>;
    var medStone: f32;
    var medH: f32;
    var grit: f32;
    var macroUndul: f32;
    var stonePeak: f32;
    var voidPit: f32;
    var local: f32;

    xz_3 = xz_2;
    let _e19 = xz_3;
    let _e26 = voronoiAggregate(((_e19 * 15.5f) + vec2<f32>(1.3f, 4.7f)));
    vCoarse = _e26;
    let _e30 = vCoarse;
    coarseStone = smoothstep(0.04f, 0.22f, _e30.y);
    let _e34 = coarseStone;
    let _e37 = vCoarse;
    coarseH = ((_e34 * (0.45f + (0.55f * _e37.z))) * 0.0125f);
    let _e45 = xz_3;
    let _e53 = voronoiAggregate(((_e45 * 31f) + vec2<f32>(9.2f, -3.4f)));
    vMed = _e53;
    let _e57 = vMed;
    medStone = smoothstep(0.05f, 0.24f, _e57.y);
    let _e61 = medStone;
    let _e64 = vMed;
    medH = ((_e61 * (0.4f + (0.6f * _e64.z))) * 0.0068f);
    let _e72 = xz_3;
    let _e75 = vnoise2_((_e72 * 78f));
    let _e78 = xz_3;
    let _e81 = vnoise2_((_e78 * 155f));
    grit = ((_e75 * 0.55f) + (_e81 * 0.45f));
    let _e86 = xz_3;
    let _e94 = fbm2_(((_e86 * 4.2f) + vec2<f32>(7.3f, -1.9f)));
    macroUndul = ((_e94 - 0.5f) * 0.009f);
    let _e100 = coarseH;
    let _e101 = medH;
    stonePeak = max(_e100, (_e101 * 1.12f));
    let _e107 = coarseStone;
    let _e108 = medStone;
    voidPit = ((1f - max(_e107, (_e108 * 0.85f))) * -0.0055f);
    let _e118 = macroUndul;
    let _e119 = stonePeak;
    let _e121 = voidPit;
    let _e123 = grit;
    m.height = (((_e118 + _e119) + _e121) + ((_e123 - 0.5f) * 0.0022f));
    let _e130 = coarseStone;
    let _e133 = medStone;
    m.stoneMask = clamp(max((_e130 * 0.95f), (_e133 * 0.78f)), 0f, 1f);
    let _e141 = coarseH;
    let _e142 = medH;
    if (_e141 >= (_e142 * 1.12f)) {
        let _e146 = vCoarse;
        local = _e146.z;
    } else {
        let _e148 = vMed;
        local = _e148.z;
    }
    let _e151 = local;
    m.stoneId = _e151;
    let _e153 = grit;
    m.fineGrit = _e153;
    let _e154 = m;
    return _e154;
}

fn asphaltTopY(xz_4: vec2<f32>) -> f32 {
    var xz_5: vec2<f32>;
    var m_1: AsphaltMicro;

    xz_5 = xz_4;
    let _e18 = xz_5;
    let _e19 = evalAsphaltMicro(_e18);
    m_1 = _e19;
    let _e21 = xz_5;
    let _e22 = basinDepression(_e21);
    let _e24 = m_1;
    return ((BLOCK_TOP - _e22) + _e24.height);
}

fn sdBox(p_8: vec3<f32>, b_1: vec3<f32>) -> f32 {
    var p_9: vec3<f32>;
    var b_2: vec3<f32>;
    var q_1: vec3<f32>;

    p_9 = p_8;
    b_2 = b_1;
    let _e20 = p_9;
    let _e22 = b_2;
    q_1 = (abs(_e20) - _e22);
    let _e25 = q_1;
    let _e30 = q_1;
    let _e32 = q_1;
    let _e34 = q_1;
    return (length(max(_e25, vec3(0f))) + min(max(_e30.x, max(_e32.y, _e34.z)), 0f));
}

fn sdBeveledBlock(p_10: vec3<f32>, halfSize: vec3<f32>, bevel: f32) -> f32 {
    var p_11: vec3<f32>;
    var halfSize_1: vec3<f32>;
    var bevel_1: f32;
    var c_1: vec3<f32>;
    var dBox: f32;
    var topPlane: f32;
    var sideX: f32;
    var sideZ: f32;
    var topChamferX: f32;
    var topChamferZ: f32;
    var cornerChamfer: f32;

    p_11 = p_10;
    halfSize_1 = halfSize;
    bevel_1 = bevel;
    let _e22 = p_11;
    let _e24 = halfSize_1;
    c_1 = (_e22 - vec3<f32>(0f, _e24.y, 0f));
    let _e30 = c_1;
    let _e31 = halfSize_1;
    let _e35 = sdBox(_e30, (_e31 - vec3(0.008f)));
    dBox = (_e35 - 0.008f);
    let _e39 = c_1;
    let _e41 = halfSize_1;
    topPlane = (_e39.y - _e41.y);
    let _e45 = c_1;
    let _e48 = halfSize_1;
    sideX = (abs(_e45.x) - _e48.x);
    let _e52 = c_1;
    let _e55 = halfSize_1;
    sideZ = (abs(_e52.z) - _e55.z);
    let _e59 = topPlane;
    let _e60 = sideX;
    let _e62 = bevel_1;
    topChamferX = (((_e59 + _e60) + _e62) * 0.70710677f);
    let _e67 = topPlane;
    let _e68 = sideZ;
    let _e70 = bevel_1;
    topChamferZ = (((_e67 + _e68) + _e70) * 0.70710677f);
    let _e75 = sideX;
    let _e76 = sideZ;
    let _e78 = bevel_1;
    cornerChamfer = (((_e75 + _e76) + (_e78 * 0.85f)) * 0.70710677f);
    let _e85 = dBox;
    let _e86 = topChamferX;
    let _e87 = topChamferZ;
    let _e89 = cornerChamfer;
    return max(_e85, max(max(_e86, _e87), _e89));
}

fn mapAsphalt(p_12: vec3<f32>) -> f32 {
    var p_13: vec3<f32>;
    var dEnv: f32;
    var edgeDist: vec2<f32>;
    var insideTop: f32;
    var nearTop: f32;
    var dep: f32;
    var m_2: AsphaltMicro;
    var topDisp: f32;
    var sideMask: f32;
    var sideChip: f32;
    var dTop: f32;
    var dBlock: f32;

    p_13 = p_12;
    let _e18 = p_13;
    let _e19 = sdBeveledBlock(_e18, BLOCK_HALF, BLOCK_BEVEL);
    dEnv = _e19;
    let _e21 = dEnv;
    if (_e21 > 0.08f) {
        let _e24 = dEnv;
        return _e24;
    }
    let _e30 = p_13;
    edgeDist = (vec2<f32>(0.74f, 0.58f) - abs(_e30.xz));
    let _e37 = edgeDist;
    let _e39 = edgeDist;
    insideTop = smoothstep(0.015f, 0.095f, min(_e37.x, _e39.y));
    let _e46 = p_13;
    nearTop = smoothstep(0.18f, 0.28f, _e46.y);
    let _e50 = p_13;
    let _e52 = basinDepression(_e50.xz);
    let _e53 = insideTop;
    dep = (_e52 * _e53);
    let _e56 = p_13;
    let _e58 = evalAsphaltMicro(_e56.xz);
    m_2 = _e58;
    let _e60 = dep;
    let _e62 = m_2;
    let _e66 = insideTop;
    let _e71 = nearTop;
    topDisp = ((-(_e60) + (_e62.height * (0.35f + (0.65f * _e66)))) * _e71);
    let _e77 = p_13;
    let _e83 = p_13;
    sideMask = ((1f - smoothstep(0.29f, 0.33f, _e77.y)) * smoothstep(0.01f, 0.04f, _e83.y));
    let _e88 = p_13;
    let _e90 = p_13;
    let _e93 = p_13;
    let _e98 = vnoise2_((vec2<f32>((_e88.x + _e90.z), _e93.y) * 42f));
    let _e103 = sideMask;
    sideChip = (((_e98 - 0.5f) * 0.0028f) * _e103);
    let _e106 = p_13;
    let _e108 = topDisp;
    dTop = (_e106.y - (BLOCK_TOP + _e108));
    let _e112 = dEnv;
    let _e113 = sideChip;
    let _e115 = dTop;
    dBlock = max((_e112 + _e113), _e115);
    let _e118 = dBlock;
    let _e119 = p_13;
    dBlock = max(_e118, -(_e119.y));
    let _e123 = dBlock;
    return (_e123 * 0.82f);
}

fn mapWater(p_14: vec3<f32>) -> f32 {
    var p_15: vec3<f32>;
    var wl: f32;
    var ripple: f32;
    var rimHalf: vec3<f32> = vec3<f32>(0.685f, 0.17f, 0.525f);
    var dConfine: f32;
    var dPlane: f32;

    p_15 = p_14;
    let _e18 = getWaterLevel();
    wl = _e18;
    let _e20 = p_15;
    let _e24 = u.time;
    let _e29 = p_15;
    let _e33 = u.time;
    ripple = ((sin(((_e20.x * 26f) + (_e24 * 0.65f))) * cos(((_e29.z * 23f) - (_e33 * 0.52f)))) * 0.00018f);
    let _e60 = p_15;
    let _e69 = rimHalf;
    let _e70 = sdBox((_e60 - vec3<f32>(0f, 0.17f, 0f)), _e69);
    dConfine = _e70;
    let _e72 = p_15;
    let _e74 = wl;
    let _e75 = ripple;
    dPlane = (_e72.y - (_e74 + _e75));
    let _e79 = dConfine;
    let _e80 = dPlane;
    return max(_e79, _e80);
}

fn mapHero(p_16: vec3<f32>) -> f32 {
    var p_17: vec3<f32>;

    p_17 = p_16;
    let _e18 = p_17;
    let _e19 = mapAsphalt(_e18);
    let _e20 = p_17;
    let _e21 = mapWater(_e20);
    return min(_e19, _e21);
}

fn mapScene(p_18: vec3<f32>) -> f32 {
    var p_19: vec3<f32>;

    p_19 = p_18;
    let _e18 = p_19;
    let _e20 = p_19;
    let _e21 = mapHero(_e20);
    return min(_e18.y, _e21);
}

fn calcNormalHero(p_20: vec3<f32>) -> vec3<f32> {
    var p_21: vec3<f32>;
    var k_1: vec2<f32> = vec2<f32>(1f, -1f);
    var h: f32 = 0.0016f;

    p_21 = p_20;
    let _e25 = k_1;
    let _e27 = p_21;
    let _e28 = k_1;
    let _e30 = h;
    let _e33 = mapHero((_e27 + (_e28.xyy * _e30)));
    let _e35 = k_1;
    let _e37 = p_21;
    let _e38 = k_1;
    let _e40 = h;
    let _e43 = mapHero((_e37 + (_e38.yyx * _e40)));
    let _e46 = k_1;
    let _e48 = p_21;
    let _e49 = k_1;
    let _e51 = h;
    let _e54 = mapHero((_e48 + (_e49.yxy * _e51)));
    let _e57 = k_1;
    let _e59 = p_21;
    let _e60 = k_1;
    let _e62 = h;
    let _e65 = mapHero((_e59 + (_e60.xxx * _e62)));
    return normalize(((((_e25.xyy * _e33) + (_e35.yyx * _e43)) + (_e46.yxy * _e54)) + (_e57.xxx * _e65)));
}

fn calcNormalAsphalt(p_22: vec3<f32>) -> vec3<f32> {
    var p_23: vec3<f32>;
    var k_2: vec2<f32> = vec2<f32>(1f, -1f);
    var h_1: f32 = 0.0018f;

    p_23 = p_22;
    let _e25 = k_2;
    let _e27 = p_23;
    let _e28 = k_2;
    let _e30 = h_1;
    let _e33 = mapAsphalt((_e27 + (_e28.xyy * _e30)));
    let _e35 = k_2;
    let _e37 = p_23;
    let _e38 = k_2;
    let _e40 = h_1;
    let _e43 = mapAsphalt((_e37 + (_e38.yyx * _e40)));
    let _e46 = k_2;
    let _e48 = p_23;
    let _e49 = k_2;
    let _e51 = h_1;
    let _e54 = mapAsphalt((_e48 + (_e49.yxy * _e51)));
    let _e57 = k_2;
    let _e59 = p_23;
    let _e60 = k_2;
    let _e62 = h_1;
    let _e65 = mapAsphalt((_e59 + (_e60.xxx * _e62)));
    return normalize(((((_e25.xyy * _e33) + (_e35.yyx * _e43)) + (_e46.yxy * _e54)) + (_e57.xxx * _e65)));
}

fn calcSoftShadow(ro: vec3<f32>, rd: vec3<f32>, tMax: f32, k_3: f32) -> f32 {
    var ro_1: vec3<f32>;
    var rd_1: vec3<f32>;
    var tMax_1: f32;
    var k_4: f32;
    var res: f32 = 1f;
    var t: f32 = 0.025f;
    var i_4: i32 = 0i;
    var h_2: f32;

    ro_1 = ro;
    rd_1 = rd;
    tMax_1 = tMax;
    k_4 = k_3;
    loop {
        let _e30 = i_4;
        if !((_e30 < 48i)) {
            break;
        }
        {
            let _e37 = ro_1;
            let _e38 = rd_1;
            let _e39 = t;
            let _e42 = mapHero((_e37 + (_e38 * _e39)));
            h_2 = _e42;
            let _e44 = res;
            let _e45 = k_4;
            let _e46 = h_2;
            let _e48 = t;
            res = min(_e44, ((_e45 * _e46) / _e48));
            let _e51 = res;
            let _e54 = t;
            let _e55 = tMax_1;
            if ((_e51 < 0.001f) || (_e54 > _e55)) {
                break;
            }
            let _e58 = t;
            let _e59 = h_2;
            t = (_e58 + max(_e59, 0.015f));
        }
        continuing {
            let _e34 = i_4;
            i_4 = (_e34 + 1i);
        }
    }
    let _e63 = res;
    return clamp(_e63, 0f, 1f);
}

fn calcAO(p_24: vec3<f32>, n_2: vec3<f32>) -> f32 {
    var p_25: vec3<f32>;
    var n_3: vec3<f32>;
    var occ: f32 = 0f;
    var sca: f32 = 1f;
    var i_5: i32 = 0i;
    var h_3: f32;
    var d_3: f32;

    p_25 = p_24;
    n_3 = n_2;
    loop {
        let _e26 = i_5;
        if !((_e26 < 5i)) {
            break;
        }
        {
            let _e35 = i_5;
            h_3 = (0.015f + (0.045f * f32(_e35)));
            let _e40 = p_25;
            let _e41 = n_3;
            let _e42 = h_3;
            let _e45 = mapScene((_e40 + (_e41 * _e42)));
            d_3 = _e45;
            let _e47 = occ;
            let _e48 = h_3;
            let _e49 = d_3;
            let _e51 = sca;
            occ = (_e47 + ((_e48 - _e49) * _e51));
            let _e54 = sca;
            sca = (_e54 * 0.68f);
        }
        continuing {
            let _e30 = i_5;
            i_5 = (_e30 + 1i);
        }
    }
    let _e59 = occ;
    return clamp((1f - (2.4f * _e59)), 0.15f, 1f);
}

fn oilSwirlField(p_26: vec2<f32>, t_1: f32) -> vec2<f32> {
    var p_27: vec2<f32>;
    var t_2: f32;
    var q_2: vec2<f32>;
    var a1_: f32;
    var w1_: vec2<f32>;
    var a2_: f32;
    var w2_: vec2<f32>;

    p_27 = p_26;
    t_2 = t_1;
    let _e20 = p_27;
    q_2 = (_e20 * 3.1f);
    let _e24 = q_2;
    let _e25 = t_2;
    let _e28 = t_2;
    let _e34 = fbm2_((_e24 + vec2<f32>((_e25 * 0.055f), (-(_e28) * 0.042f))));
    a1_ = (_e34 * TAU);
    let _e37 = a1_;
    let _e39 = a1_;
    w1_ = vec2<f32>(cos(_e37), sin(_e39));
    let _e43 = q_2;
    let _e46 = w1_;
    let _e50 = t_2;
    let _e54 = t_2;
    let _e59 = fbm2_((((_e43 * 1.85f) + (_e46 * 1.15f)) + vec2<f32>((-(_e50) * 0.038f), (_e54 * 0.05f))));
    a2_ = (_e59 * TAU);
    let _e62 = a2_;
    let _e64 = a2_;
    w2_ = vec2<f32>(cos(_e62), sin(_e64));
    let _e68 = p_27;
    let _e69 = w1_;
    let _e73 = w2_;
    return ((_e68 + (_e69 * 0.14f)) + (_e73 * 0.075f));
}

fn evalOilSlick(xz_6: vec2<f32>, waterDepth: f32) -> vec2<f32> {
    var xz_7: vec2<f32>;
    var waterDepth_1: f32;
    var open_1: f32;
    var t_3: f32;
    var sw: vec2<f32>;
    var c1_: vec2<f32>;
    var c2_: vec2<f32>;
    var radiusScale: f32;
    var lobe1_: f32;
    var lobe2_: f32;
    var swirlBands: f32;
    var fineEddy: f32;
    var rawPatch: f32;
    var threshold: f32;
    var coverage: f32;
    var depthMask: f32;
    var eddyContour: f32;
    var radialGrad: f32;
    var thicknessNm: f32;

    xz_7 = xz_6;
    waterDepth_1 = waterDepth;
    let _e20 = u.open;
    open_1 = clamp(_e20, 0f, 1f);
    let _e25 = u.time;
    t_3 = _e25;
    let _e27 = xz_7;
    let _e28 = t_3;
    let _e29 = oilSwirlField(_e27, _e28);
    sw = _e29;
    let _e31 = sw;
    c1_ = (_e31 - vec2<f32>(-0.04f, 0.03f));
    let _e38 = sw;
    c2_ = (_e38 - vec2<f32>(0.16f, -0.07f));
    let _e47 = open_1;
    radiusScale = mix(0.28f, 0.56f, _e47);
    let _e52 = radiusScale;
    let _e53 = c1_;
    lobe1_ = (1f - smoothstep(0.08f, _e52, length((_e53 * vec2<f32>(0.95f, 1.25f)))));
    let _e64 = radiusScale;
    let _e67 = c2_;
    lobe2_ = (1f - smoothstep(0.06f, (_e64 * 0.88f), length((_e67 * vec2<f32>(1.15f, 0.9f)))));
    let _e76 = sw;
    let _e79 = t_3;
    let _e82 = t_3;
    let _e88 = fbm2_(((_e76 * 5.8f) + vec2<f32>((_e79 * 0.03f), (-(_e82) * 0.02f))));
    swirlBands = _e88;
    let _e90 = sw;
    let _e93 = swirlBands;
    let _e98 = fbm2_(((_e90 * 13.5f) - vec2((_e93 * 1.8f))));
    fineEddy = _e98;
    let _e100 = lobe1_;
    let _e101 = lobe2_;
    let _e107 = swirlBands;
    rawPatch = (max(_e100, (_e101 * 0.92f)) * (0.55f + (0.78f * _e107)));
    let _e114 = open_1;
    threshold = mix(0.32f, 0.16f, _e114);
    let _e117 = threshold;
    let _e118 = threshold;
    let _e121 = rawPatch;
    coverage = smoothstep(_e117, (_e118 + 0.19f), _e121);
    let _e126 = waterDepth_1;
    depthMask = smoothstep(0.0005f, 0.0045f, _e126);
    let _e129 = coverage;
    let _e130 = depthMask;
    coverage = (_e129 * _e130);
    let _e132 = swirlBands;
    let _e135 = fineEddy;
    eddyContour = ((_e132 * 0.62f) + (_e135 * 0.38f));
    let _e140 = rawPatch;
    radialGrad = clamp((_e140 * 1.15f), 0f, 1f);
    let _e149 = radialGrad;
    let _e152 = eddyContour;
    thicknessNm = mix(155f, 820f, clamp(((_e149 * 0.58f) + (_e152 * 0.52f)), 0f, 1f));
    let _e161 = coverage;
    let _e162 = thicknessNm;
    return vec2<f32>(_e161, _e162);
}

fn fresnelRS_RP(cosI: f32, n1_: f32, n2_: f32) -> vec2<f32> {
    var cosI_1: f32;
    var n1_1: f32;
    var n2_1: f32;
    var sinT2_: f32;
    var cosT: f32;
    var rs: f32;
    var rp: f32;

    cosI_1 = cosI;
    n1_1 = n1_;
    n2_1 = n2_;
    let _e22 = n1_1;
    let _e23 = n2_1;
    let _e25 = n1_1;
    let _e26 = n2_1;
    let _e31 = cosI_1;
    let _e32 = cosI_1;
    sinT2_ = (((_e22 / _e23) * (_e25 / _e26)) * max(0f, (1f - (_e31 * _e32))));
    let _e38 = sinT2_;
    if (_e38 >= 1f) {
        return vec2(1f);
    }
    let _e45 = sinT2_;
    cosT = sqrt(max(0f, (1f - _e45)));
    let _e50 = n1_1;
    let _e51 = cosI_1;
    let _e53 = n2_1;
    let _e54 = cosT;
    let _e57 = n1_1;
    let _e58 = cosI_1;
    let _e60 = n2_1;
    let _e61 = cosT;
    rs = (((_e50 * _e51) - (_e53 * _e54)) / max(((_e57 * _e58) + (_e60 * _e61)), 0.00001f));
    let _e68 = n2_1;
    let _e69 = cosI_1;
    let _e71 = n1_1;
    let _e72 = cosT;
    let _e75 = n2_1;
    let _e76 = cosI_1;
    let _e78 = n1_1;
    let _e79 = cosT;
    rp = (((_e68 * _e69) - (_e71 * _e72)) / max(((_e75 * _e76) + (_e78 * _e79)), 0.00001f));
    let _e86 = rs;
    let _e87 = rp;
    return vec2<f32>(_e86, _e87);
}

fn airyThinFilmReflectance(cosThetaI: f32, thicknessNm_1: f32) -> vec3<f32> {
    var cosThetaI_1: f32;
    var thicknessNm_2: f32;
    var n0_: f32 = 1f;
    var n1_2: f32 = 1.485f;
    var n2_2: f32 = 1.333f;
    var sinT1Sq: f32;
    var cosThetaT: f32;
    var r01_: vec2<f32>;
    var r12_: vec2<f32>;
    var opd: f32;
    var lambdas: array<f32, 6> = array<f32, 6>(645f, 595f, 550f, 505f, 468f, 435f);
    var weights: array<vec3<f32>, 6> = array<vec3<f32>, 6>(vec3<f32>(0.56f, 0.04f, 0f), vec3<f32>(0.42f, 0.24f, 0f), vec3<f32>(0.06f, 0.5f, 0.02f), vec3<f32>(0f, 0.24f, 0.28f), vec3<f32>(0f, 0.04f, 0.5f), vec3<f32>(0.06f, 0f, 0.3f));
    var rgb: vec3<f32> = vec3(0f);
    var wSum: vec3<f32> = vec3(0f);
    var i_6: i32 = 0i;
    var phase: f32;
    var c_2: f32;
    var rs01_: f32;
    var rs12_: f32;
    var Rs: f32;
    var rp01_: f32;
    var rp12_: f32;
    var Rp: f32;
    var R: f32;
    var specR: vec3<f32>;
    var luma: f32;

    cosThetaI_1 = cosThetaI;
    thicknessNm_2 = thicknessNm_1;
    let _e26 = n0_;
    let _e27 = n1_2;
    let _e29 = n0_;
    let _e30 = n1_2;
    let _e35 = cosThetaI_1;
    let _e36 = cosThetaI_1;
    sinT1Sq = (((_e26 / _e27) * (_e29 / _e30)) * max(0f, (1f - (_e35 * _e36))));
    let _e44 = sinT1Sq;
    cosThetaT = sqrt(max(0.0001f, (1f - _e44)));
    let _e49 = cosThetaI_1;
    let _e50 = n0_;
    let _e51 = n1_2;
    let _e52 = fresnelRS_RP(_e49, _e50, _e51);
    r01_ = _e52;
    let _e54 = cosThetaT;
    let _e55 = n1_2;
    let _e56 = n2_2;
    let _e57 = fresnelRS_RP(_e54, _e55, _e56);
    r12_ = _e57;
    let _e62 = n1_2;
    let _e64 = thicknessNm_2;
    let _e66 = cosThetaT;
    opd = (((12.566371f * _e62) * _e64) * _e66);
    loop {
        let _e111 = i_6;
        if !((_e111 < 6i)) {
            break;
        }
        {
            let _e118 = opd;
            let _e119 = i_6;
            let _e121 = lambdas[_e119];
            phase = (_e118 / _e121);
            let _e124 = phase;
            c_2 = cos(_e124);
            let _e127 = r01_;
            rs01_ = _e127.x;
            let _e130 = r12_;
            rs12_ = _e130.x;
            let _e133 = rs01_;
            let _e134 = rs01_;
            let _e136 = rs12_;
            let _e137 = rs12_;
            let _e141 = rs01_;
            let _e143 = rs12_;
            let _e145 = c_2;
            let _e149 = rs01_;
            let _e150 = rs01_;
            let _e152 = rs12_;
            let _e154 = rs12_;
            let _e158 = rs01_;
            let _e160 = rs12_;
            let _e162 = c_2;
            Rs = ((((_e133 * _e134) + (_e136 * _e137)) + (((2f * _e141) * _e143) * _e145)) / max(((1f + (((_e149 * _e150) * _e152) * _e154)) + (((2f * _e158) * _e160) * _e162)), 0.00001f));
            let _e169 = r01_;
            rp01_ = _e169.y;
            let _e172 = r12_;
            rp12_ = _e172.y;
            let _e175 = rp01_;
            let _e176 = rp01_;
            let _e178 = rp12_;
            let _e179 = rp12_;
            let _e183 = rp01_;
            let _e185 = rp12_;
            let _e187 = c_2;
            let _e191 = rp01_;
            let _e192 = rp01_;
            let _e194 = rp12_;
            let _e196 = rp12_;
            let _e200 = rp01_;
            let _e202 = rp12_;
            let _e204 = c_2;
            Rp = ((((_e175 * _e176) + (_e178 * _e179)) + (((2f * _e183) * _e185) * _e187)) / max(((1f + (((_e191 * _e192) * _e194) * _e196)) + (((2f * _e200) * _e202) * _e204)), 0.00001f));
            let _e212 = Rs;
            let _e213 = Rp;
            R = (0.5f * (_e212 + _e213));
            let _e217 = rgb;
            let _e218 = i_6;
            let _e220 = weights[_e218];
            let _e221 = R;
            rgb = (_e217 + (_e220 * _e221));
            let _e224 = wSum;
            let _e225 = i_6;
            let _e227 = weights[_e225];
            wSum = (_e224 + _e227);
        }
        continuing {
            let _e115 = i_6;
            i_6 = (_e115 + 1i);
        }
    }
    let _e229 = rgb;
    let _e230 = wSum;
    specR = (_e229 / max(_e230, vec3(0.0001f)));
    let _e236 = specR;
    luma = dot(_e236, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e243 = luma;
    let _e245 = specR;
    specR = mix(vec3(_e243), _e245, vec3(1.38f));
    let _e249 = specR;
    return clamp(_e249, vec3(0f), vec3(0.98f));
}

fn getLightRig(mode: i32) -> LightRig {
    var mode_1: i32;
    var L: LightRig;

    mode_1 = mode;
    let _e20 = mode_1;
    L.neutral = (_e20 == 1i);
    let _e23 = mode_1;
    if (_e23 == 1i) {
        {
            L.keyDir = vec3<f32>(0.58023214f, 0.7202882f, 0.38015208f);
            L.keyCol = vec3(2.45f);
            L.fillDir = vec3<f32>(-0.7551143f, 0.48327318f, 0.4430004f);
            L.fillCol = vec3(0.72f);
            L.rimDir = vec3<f32>(-0.22008805f, 0.42016807f, -0.8803522f);
            L.rimCol = vec3(1.15f);
            L.envGain = 1f;
        }
    } else {
        let _e70 = mode_1;
        if (_e70 == 2i) {
            {
                L.keyDir = vec3<f32>(0.8813672f, 0.2503884f, 0.40062144f);
                L.keyCol = vec3<f32>(3.1f, 2.86f, 2.55f);
                L.fillDir = vec3<f32>(-0.70710677f, 0.42426407f, 0.56568545f);
                L.fillCol = vec3<f32>(0.38f, 0.46f, 0.58f);
                L.rimDir = vec3<f32>(-0.3794691f, 0.21969263f, -0.8987426f);
                L.rimCol = vec3<f32>(1.45f, 1.55f, 1.72f);
                L.envGain = 0.78f;
            }
        } else {
            let _e123 = mode_1;
            if (_e123 == 3i) {
                {
                    L.keyDir = vec3<f32>(-0.18089768f, 0.36179537f, -0.91453826f);
                    L.keyCol = vec3<f32>(3.25f, 3.18f, 3.1f);
                    L.fillDir = vec3<f32>(0.6816036f, 0.55129707f, 0.48113194f);
                    L.fillCol = vec3<f32>(0.5f, 0.54f, 0.62f);
                    L.rimDir = vec3<f32>(0.5218559f, 0.4014276f, -0.7526767f);
                    L.rimCol = vec3<f32>(1.6f, 1.48f, 1.32f);
                    L.envGain = 1.15f;
                }
            } else {
                {
                    L.keyDir = vec3<f32>(0.51917f, 0.6789146f, -0.51917f);
                    L.keyCol = vec3<f32>(2.65f, 2.55f, 2.4f);
                    L.fillDir = vec3<f32>(-0.759962f, 0.519974f, 0.3899805f);
                    L.fillCol = vec3<f32>(0.68f, 0.78f, 0.94f);
                    L.rimDir = vec3<f32>(-0.28039283f, 0.3805331f, -0.8812346f);
                    L.rimCol = vec3<f32>(1.35f, 1.42f, 1.58f);
                    L.envGain = 1.05f;
                }
            }
        }
    }
    let _e227 = L;
    return _e227;
}

fn sampleStudioEnv(rd_2: vec3<f32>, mode_2: i32, roughness: f32) -> vec3<f32> {
    var rd_3: vec3<f32>;
    var mode_3: i32;
    var roughness_1: f32;
    var d_4: vec3<f32>;
    var L_1: LightRig;
    var up: f32;
    var local_1: vec3<f32>;
    var skyLow: vec3<f32>;
    var local_2: vec3<f32>;
    var skyHigh: vec3<f32>;
    var env: vec3<f32>;
    var blur: f32;
    var local_3: vec3<f32>;
    var sb1Dir: vec3<f32>;
    var sb1_: f32;
    var local_4: vec3<f32>;
    var sb1Col: vec3<f32>;
    var local_5: f32;
    var sb2Dir: vec3<f32> = vec3<f32>(-0.7866357f, 0.48408353f, -0.3832328f);
    var sb2_: f32;
    var local_6: vec3<f32>;
    var sb2Col: vec3<f32>;
    var sb3Dir: vec3<f32> = vec3<f32>(0.820164f, 0.34006804f, 0.46009204f);
    var sb3_: f32;
    var local_7: vec3<f32>;
    var sb3Col: vec3<f32>;
    var local_8: f32;
    var negFlag1_: f32;
    var negFlag2_: f32;
    var negMask: f32;
    var local_9: vec3<f32>;
    var bounce: vec3<f32>;

    rd_3 = rd_2;
    mode_3 = mode_2;
    roughness_1 = roughness;
    let _e22 = rd_3;
    d_4 = normalize(_e22);
    let _e25 = mode_3;
    let _e26 = getLightRig(_e25);
    L_1 = _e26;
    let _e28 = d_4;
    up = clamp(_e28.y, -1f, 1f);
    let _e35 = L_1;
    if _e35.neutral {
        local_1 = vec3(0.14f);
    } else {
        local_1 = vec3<f32>(0.13f, 0.14f, 0.16f);
    }
    let _e44 = local_1;
    skyLow = _e44;
    let _e46 = L_1;
    if _e46.neutral {
        local_2 = vec3(0.28f);
    } else {
        local_2 = vec3<f32>(0.24f, 0.27f, 0.33f);
    }
    let _e55 = local_2;
    skyHigh = _e55;
    let _e57 = skyLow;
    let _e58 = skyHigh;
    let _e62 = up;
    env = mix(_e57, _e58, vec3(smoothstep(-0.08f, 0.65f, _e62)));
    let _e69 = roughness_1;
    let _e70 = roughness_1;
    blur = mix(0.03f, 0.35f, (_e69 * _e70));
    let _e74 = mode_3;
    if (_e74 == 3i) {
        local_3 = vec3<f32>(-0.080289565f, 0.42152023f, -0.9032576f);
    } else {
        local_3 = vec3<f32>(0.17991906f, 0.65970325f, -0.7296717f);
    }
    let _e99 = local_3;
    sb1Dir = _e99;
    let _e102 = blur;
    let _e105 = blur;
    let _e109 = d_4;
    let _e110 = sb1Dir;
    sb1_ = smoothstep((0.86f - _e102), (0.94f + (_e105 * 0.25f)), dot(_e109, _e110));
    let _e114 = L_1;
    if _e114.neutral {
        local_4 = vec3(2.6f);
    } else {
        local_4 = vec3<f32>(2.8f, 2.75f, 2.65f);
    }
    let _e123 = local_4;
    sb1Col = _e123;
    let _e125 = env;
    let _e126 = sb1_;
    let _e127 = sb1Col;
    let _e129 = mode_3;
    if (_e129 == 3i) {
        local_5 = 1.35f;
    } else {
        local_5 = 0.95f;
    }
    let _e135 = local_5;
    env = (_e125 + ((_e126 * _e127) * _e135));
    let _e151 = blur;
    let _e154 = blur;
    let _e158 = d_4;
    let _e159 = sb2Dir;
    sb2_ = smoothstep((0.82f - _e151), (0.93f + (_e154 * 0.25f)), dot(_e158, _e159));
    let _e163 = L_1;
    if _e163.neutral {
        local_6 = vec3(1.4f);
    } else {
        local_6 = vec3<f32>(1.2f, 1.38f, 1.65f);
    }
    let _e172 = local_6;
    sb2Col = _e172;
    let _e174 = env;
    let _e175 = sb2_;
    let _e176 = sb2Col;
    env = (_e174 + ((_e175 * _e176) * 0.85f));
    let _e192 = blur;
    let _e195 = blur;
    let _e199 = d_4;
    let _e200 = sb3Dir;
    sb3_ = smoothstep((0.84f - _e192), (0.94f + (_e195 * 0.25f)), dot(_e199, _e200));
    let _e204 = L_1;
    if _e204.neutral {
        local_7 = vec3(1.1f);
    } else {
        local_7 = vec3<f32>(1.35f, 1.18f, 0.96f);
    }
    let _e213 = local_7;
    sb3Col = _e213;
    let _e215 = env;
    let _e216 = sb3_;
    let _e217 = sb3Col;
    let _e219 = mode_3;
    if (_e219 == 2i) {
        local_8 = 1.25f;
    } else {
        local_8 = 0.65f;
    }
    let _e225 = local_8;
    env = (_e215 + ((_e216 * _e217) * _e225));
    let _e230 = d_4;
    negFlag1_ = smoothstep(0.76f, 0.9f, dot(_e230, vec3<f32>(-0.31917122f, 0.8178763f, 0.47875684f)));
    let _e246 = d_4;
    negFlag2_ = smoothstep(0.78f, 0.92f, dot(_e246, vec3<f32>(0.550744f, 0.72097397f, 0.42056814f)));
    let _e259 = negFlag1_;
    let _e260 = negFlag2_;
    let _e263 = roughness_1;
    negMask = clamp((max(_e259, _e260) * (1f - (_e263 * 0.65f))), 0f, 0.82f);
    let _e272 = env;
    let _e274 = negMask;
    env = (_e272 * (1f - (_e274 * 0.72f)));
    let _e279 = d_4;
    if (_e279.y < 0f) {
        {
            let _e283 = L_1;
            if _e283.neutral {
                local_9 = vec3(0.11f);
            } else {
                local_9 = vec3<f32>(0.11f, 0.115f, 0.125f);
            }
            let _e292 = local_9;
            bounce = _e292;
            let _e294 = env;
            let _e295 = bounce;
            let _e299 = d_4;
            env = mix(_e294, _e295, vec3(smoothstep(0f, -0.35f, _e299.y)));
        }
    }
    let _e304 = env;
    let _e305 = L_1;
    return (_e304 * _e305.envGain);
}

fn D_GGX(NdotH: f32, alpha: f32) -> f32 {
    var NdotH_1: f32;
    var alpha_1: f32;
    var a2_1: f32;
    var d_5: f32;

    NdotH_1 = NdotH;
    alpha_1 = alpha;
    let _e20 = alpha_1;
    let _e21 = alpha_1;
    a2_1 = (_e20 * _e21);
    let _e24 = NdotH_1;
    let _e25 = NdotH_1;
    let _e27 = a2_1;
    d_5 = (((_e24 * _e25) * (_e27 - 1f)) + 1f);
    let _e34 = a2_1;
    let _e35 = d_5;
    let _e37 = d_5;
    return (_e34 / max(((PI * _e35) * _e37), 0.00001f));
}

fn G_Smith(NdotV: f32, NdotL: f32, alpha_2: f32) -> f32 {
    var NdotV_1: f32;
    var NdotL_1: f32;
    var alpha_3: f32;
    var k_5: f32;
    var gv: f32;
    var gl: f32;

    NdotV_1 = NdotV;
    NdotL_1 = NdotL;
    alpha_3 = alpha_2;
    let _e22 = alpha_3;
    k_5 = (_e22 + 1f);
    let _e26 = k_5;
    let _e27 = k_5;
    k_5 = ((_e26 * _e27) * 0.125f);
    let _e31 = NdotV_1;
    let _e32 = NdotV_1;
    let _e34 = k_5;
    let _e37 = k_5;
    gv = (_e31 / max(((_e32 * (1f - _e34)) + _e37), 0.00001f));
    let _e43 = NdotL_1;
    let _e44 = NdotL_1;
    let _e46 = k_5;
    let _e49 = k_5;
    gl = (_e43 / max(((_e44 * (1f - _e46)) + _e49), 0.00001f));
    let _e55 = gv;
    let _e56 = gl;
    return (_e55 * _e56);
}

fn F_Schlick(cosTheta: f32, F0_: vec3<f32>) -> vec3<f32> {
    var cosTheta_1: f32;
    var F0_1: vec3<f32>;

    cosTheta_1 = cosTheta;
    F0_1 = F0_;
    let _e20 = F0_1;
    let _e22 = F0_1;
    let _e26 = cosTheta_1;
    return (_e20 + ((vec3(1f) - _e22) * pow(clamp((1f - _e26), 0f, 1f), 5f)));
}

fn shadePBR(p_28: vec3<f32>, N: vec3<f32>, V: vec3<f32>, albedo: vec3<f32>, roughness_2: f32, F0_2: vec3<f32>, ao: f32, L_2: LightRig, lightMode: i32, shadowKey: f32) -> vec3<f32> {
    var p_29: vec3<f32>;
    var N_1: vec3<f32>;
    var V_1: vec3<f32>;
    var albedo_1: vec3<f32>;
    var roughness_3: f32;
    var F0_3: vec3<f32>;
    var ao_1: f32;
    var L_3: LightRig;
    var lightMode_1: i32;
    var shadowKey_1: f32;
    var alpha_4: f32;
    var NdotV_2: f32;
    var col: vec3<f32> = vec3(0f);
    var Ld: vec3<f32>;
    var NdotL_2: f32;
    var H: vec3<f32>;
    var NdotH_2: f32;
    var VdotH: f32;
    var F: vec3<f32>;
    var D: f32;
    var G: f32;
    var spec: vec3<f32>;
    var kd: vec3<f32>;
    var Ld_1: vec3<f32>;
    var NdotL_3: f32;
    var H_1: vec3<f32>;
    var NdotH_3: f32;
    var VdotH_1: f32;
    var F_1: vec3<f32>;
    var D_1: f32;
    var G_1: f32;
    var spec_1: vec3<f32>;
    var Ld_2: vec3<f32>;
    var NdotL_4: f32;
    var H_2: vec3<f32>;
    var NdotH_4: f32;
    var VdotH_2: f32;
    var F_2: vec3<f32>;
    var D_2: f32;
    var G_2: f32;
    var spec_2: vec3<f32>;
    var R_1: vec3<f32>;
    var envDiff: vec3<f32>;
    var envSpec: vec3<f32>;
    var Fenv: vec3<f32>;
    var kdEnv: vec3<f32>;

    p_29 = p_28;
    N_1 = N;
    V_1 = V;
    albedo_1 = albedo;
    roughness_3 = roughness_2;
    F0_3 = F0_2;
    ao_1 = ao;
    L_3 = L_2;
    lightMode_1 = lightMode;
    shadowKey_1 = shadowKey;
    let _e36 = roughness_3;
    let _e37 = roughness_3;
    alpha_4 = max((_e36 * _e37), 0.002f);
    let _e42 = N_1;
    let _e43 = V_1;
    NdotV_2 = max(dot(_e42, _e43), 0.001f);
    {
        let _e51 = L_3;
        Ld = _e51.keyDir;
        let _e54 = N_1;
        let _e55 = Ld;
        NdotL_2 = max(dot(_e54, _e55), 0f);
        let _e60 = V_1;
        let _e61 = Ld;
        H = normalize((_e60 + _e61));
        let _e65 = N_1;
        let _e66 = H;
        NdotH_2 = max(dot(_e65, _e66), 0f);
        let _e71 = V_1;
        let _e72 = H;
        VdotH = max(dot(_e71, _e72), 0f);
        let _e77 = VdotH;
        let _e78 = F0_3;
        let _e79 = F_Schlick(_e77, _e78);
        F = _e79;
        let _e81 = NdotH_2;
        let _e82 = alpha_4;
        let _e83 = D_GGX(_e81, _e82);
        D = _e83;
        let _e85 = NdotV_2;
        let _e86 = NdotL_2;
        let _e87 = alpha_4;
        let _e88 = G_Smith(_e85, _e86, _e87);
        G = _e88;
        let _e90 = D;
        let _e91 = G;
        let _e93 = F;
        let _e96 = NdotV_2;
        let _e98 = NdotL_2;
        spec = (((_e90 * _e91) * _e93) / vec3(max(((4f * _e96) * _e98), 0.001f)));
        let _e106 = F;
        kd = (vec3(1f) - _e106);
        let _e110 = col;
        let _e111 = kd;
        let _e112 = albedo_1;
        let _e117 = spec;
        let _e119 = L_3;
        let _e122 = NdotL_2;
        let _e124 = shadowKey_1;
        col = (_e110 + ((((((_e111 * _e112) / vec3(3.1415927f)) + _e117) * _e119.keyCol) * _e122) * _e124));
    }
    {
        let _e127 = L_3;
        Ld_1 = _e127.fillDir;
        let _e130 = N_1;
        let _e131 = Ld_1;
        NdotL_3 = max(dot(_e130, _e131), 0f);
        let _e136 = V_1;
        let _e137 = Ld_1;
        H_1 = normalize((_e136 + _e137));
        let _e141 = N_1;
        let _e142 = H_1;
        NdotH_3 = max(dot(_e141, _e142), 0f);
        let _e147 = V_1;
        let _e148 = H_1;
        VdotH_1 = max(dot(_e147, _e148), 0f);
        let _e153 = VdotH_1;
        let _e154 = F0_3;
        let _e155 = F_Schlick(_e153, _e154);
        F_1 = _e155;
        let _e157 = NdotH_3;
        let _e158 = alpha_4;
        let _e159 = D_GGX(_e157, _e158);
        D_1 = _e159;
        let _e161 = NdotV_2;
        let _e162 = NdotL_3;
        let _e163 = alpha_4;
        let _e164 = G_Smith(_e161, _e162, _e163);
        G_1 = _e164;
        let _e166 = D_1;
        let _e167 = G_1;
        let _e169 = F_1;
        let _e172 = NdotV_2;
        let _e174 = NdotL_3;
        spec_1 = (((_e166 * _e167) * _e169) / vec3(max(((4f * _e172) * _e174), 0.001f)));
        let _e181 = col;
        let _e183 = F_1;
        let _e186 = albedo_1;
        let _e191 = spec_1;
        let _e193 = L_3;
        let _e196 = NdotL_3;
        let _e200 = ao_1;
        col = (_e181 + (((((((vec3(1f) - _e183) * _e186) / vec3(3.1415927f)) + _e191) * _e193.fillCol) * _e196) * (0.45f + (0.55f * _e200))));
    }
    {
        let _e205 = L_3;
        Ld_2 = _e205.rimDir;
        let _e208 = N_1;
        let _e209 = Ld_2;
        NdotL_4 = max(dot(_e208, _e209), 0f);
        let _e214 = V_1;
        let _e215 = Ld_2;
        H_2 = normalize((_e214 + _e215));
        let _e219 = N_1;
        let _e220 = H_2;
        NdotH_4 = max(dot(_e219, _e220), 0f);
        let _e225 = V_1;
        let _e226 = H_2;
        VdotH_2 = max(dot(_e225, _e226), 0f);
        let _e231 = VdotH_2;
        let _e232 = F0_3;
        let _e233 = F_Schlick(_e231, _e232);
        F_2 = _e233;
        let _e235 = NdotH_4;
        let _e236 = alpha_4;
        let _e237 = D_GGX(_e235, _e236);
        D_2 = _e237;
        let _e239 = NdotV_2;
        let _e240 = NdotL_4;
        let _e241 = alpha_4;
        let _e242 = G_Smith(_e239, _e240, _e241);
        G_2 = _e242;
        let _e244 = D_2;
        let _e245 = G_2;
        let _e247 = F_2;
        let _e250 = NdotV_2;
        let _e252 = NdotL_4;
        spec_2 = (((_e244 * _e245) * _e247) / vec3(max(((4f * _e250) * _e252), 0.001f)));
        let _e259 = col;
        let _e261 = F_2;
        let _e264 = albedo_1;
        let _e269 = spec_2;
        let _e271 = L_3;
        let _e274 = NdotL_4;
        let _e278 = ao_1;
        col = (_e259 + (((((((vec3(1f) - _e261) * _e264) / vec3(3.1415927f)) + _e269) * _e271.rimCol) * _e274) * (0.5f + (0.5f * _e278))));
    }
    let _e283 = V_1;
    let _e285 = N_1;
    R_1 = reflect(-(_e283), _e285);
    let _e288 = N_1;
    let _e289 = lightMode_1;
    let _e291 = sampleStudioEnv(_e288, _e289, 0.92f);
    envDiff = _e291;
    let _e293 = R_1;
    let _e294 = lightMode_1;
    let _e295 = roughness_3;
    let _e296 = sampleStudioEnv(_e293, _e294, _e295);
    envSpec = _e296;
    let _e298 = NdotV_2;
    let _e299 = F0_3;
    let _e300 = F_Schlick(_e298, _e299);
    Fenv = _e300;
    let _e303 = Fenv;
    kdEnv = (vec3(1f) - _e303);
    let _e307 = col;
    let _e308 = kdEnv;
    let _e309 = albedo_1;
    let _e311 = envDiff;
    let _e315 = ao_1;
    col = (_e307 + ((((_e308 * _e309) * _e311) * 0.42f) * _e315));
    let _e318 = col;
    let _e319 = Fenv;
    let _e320 = envSpec;
    let _e323 = roughness_3;
    let _e330 = ao_1;
    col = (_e318 + (((_e319 * _e320) * (1f - (_e323 * 0.52f))) * (0.35f + (0.65f * _e330))));
    let _e335 = col;
    return _e335;
}

fn evalAsphaltMaterial(p_30: vec3<f32>, N_2: vec3<f32>, waterLevel: f32, neutral: bool, albedo_2: ptr<function, vec3<f32>>, roughness_4: ptr<function, f32>, F0_4: ptr<function, vec3<f32>>, perturbedN: ptr<function, vec3<f32>>) {
    var p_31: vec3<f32>;
    var N_3: vec3<f32>;
    var waterLevel_1: f32;
    var neutral_1: bool;
    var m_3: AsphaltMicro;
    var topMask: f32;
    var eps: f32 = 0.0025f;
    var g0_: f32;
    var gx: f32;
    var gz: f32;
    var microBump: vec3<f32>;
    var local_10: vec3<f32>;
    var dryBitumen: vec3<f32>;
    var local_11: vec3<f32>;
    var stoneA: vec3<f32>;
    var local_12: vec3<f32>;
    var stoneB: vec3<f32>;
    var local_13: vec3<f32>;
    var stoneC: vec3<f32>;
    var stoneCol: vec3<f32>;
    var dustMask: f32;
    var dryCol: vec3<f32>;
    var local_14: vec3<f32>;
    var hAboveWater: f32;
    var wickNoise: f32;
    var edgeFade: f32;
    var dampZone: f32;
    var wetZone: f32;
    var wetness: f32;
    var fullWet: f32;
    var dampCol: vec3<f32>;
    var wetCol: vec3<f32>;
    var topAlbedo: vec3<f32>;
    var topRough: f32;
    var topF0_: vec3<f32>;
    var cutV: vec2<f32>;
    var cutPebble: f32;
    var local_15: vec3<f32>;
    var cutBinder: vec3<f32>;
    var local_16: vec3<f32>;
    var cutRock1_: vec3<f32>;
    var local_17: vec3<f32>;
    var cutRock2_: vec3<f32>;
    var cutRock: vec3<f32>;
    var sideAlbedo: vec3<f32>;
    var bevelBand: f32;

    p_31 = p_30;
    N_3 = N_2;
    waterLevel_1 = waterLevel;
    neutral_1 = neutral;
    let _e28 = p_31;
    let _e30 = evalAsphaltMicro(_e28.xz);
    m_3 = _e30;
    let _e34 = N_3;
    topMask = smoothstep(0.55f, 0.85f, _e34.y);
    let _e40 = p_31;
    let _e44 = vnoise2_((_e40.xz * 95f));
    let _e47 = p_31;
    let _e51 = vnoise2_((_e47.xz * 190f));
    g0_ = ((_e44 * 0.5f) + (_e51 * 0.5f));
    let _e56 = p_31;
    let _e58 = eps;
    let _e64 = vnoise2_(((_e56.xz + vec2<f32>(_e58, 0f)) * 95f));
    let _e67 = p_31;
    let _e69 = eps;
    let _e75 = vnoise2_(((_e67.xz + vec2<f32>(_e69, 0f)) * 190f));
    gx = ((_e64 * 0.5f) + (_e75 * 0.5f));
    let _e80 = p_31;
    let _e83 = eps;
    let _e88 = vnoise2_(((_e80.xz + vec2<f32>(0f, _e83)) * 95f));
    let _e91 = p_31;
    let _e94 = eps;
    let _e99 = vnoise2_(((_e91.xz + vec2<f32>(0f, _e94)) * 190f));
    gz = ((_e88 * 0.5f) + (_e99 * 0.5f));
    let _e104 = g0_;
    let _e105 = gx;
    let _e107 = eps;
    let _e110 = g0_;
    let _e111 = gz;
    let _e113 = eps;
    let _e118 = topMask;
    microBump = ((vec3<f32>(((_e104 - _e105) / _e107), 0f, ((_e110 - _e111) / _e113)) * 0.011f) * _e118);
    let _e121 = N_3;
    let _e122 = microBump;
    (*perturbedN) = normalize((_e121 + _e122));
    let _e125 = neutral_1;
    if _e125 {
        local_10 = vec3(0.095f);
    } else {
        local_10 = vec3<f32>(0.09f, 0.094f, 0.102f);
    }
    let _e133 = local_10;
    dryBitumen = _e133;
    let _e135 = neutral_1;
    if _e135 {
        local_11 = vec3(0.175f);
    } else {
        local_11 = vec3<f32>(0.168f, 0.172f, 0.18f);
    }
    let _e143 = local_11;
    stoneA = _e143;
    let _e145 = neutral_1;
    if _e145 {
        local_12 = vec3(0.062f);
    } else {
        local_12 = vec3<f32>(0.058f, 0.062f, 0.07f);
    }
    let _e153 = local_12;
    stoneB = _e153;
    let _e155 = neutral_1;
    if _e155 {
        local_13 = vec3(0.245f);
    } else {
        local_13 = vec3<f32>(0.235f, 0.215f, 0.19f);
    }
    let _e163 = local_13;
    stoneC = _e163;
    let _e165 = stoneB;
    let _e166 = stoneA;
    let _e169 = m_3;
    stoneCol = mix(_e165, _e166, vec3(smoothstep(0.15f, 0.72f, _e169.stoneId)));
    let _e175 = stoneCol;
    let _e176 = stoneC;
    let _e179 = m_3;
    stoneCol = mix(_e175, _e176, vec3(smoothstep(0.78f, 0.96f, _e179.stoneId)));
    let _e186 = m_3;
    dustMask = smoothstep(0.6f, 0.88f, _e186.fineGrit);
    let _e190 = dryBitumen;
    let _e191 = stoneCol;
    let _e192 = m_3;
    dryCol = mix(_e190, _e191, vec3((_e192.stoneMask * 0.82f)));
    let _e199 = dryCol;
    let _e200 = neutral_1;
    if _e200 {
        local_14 = vec3(0.21f);
    } else {
        local_14 = vec3<f32>(0.2f, 0.2f, 0.195f);
    }
    let _e208 = local_14;
    let _e209 = dustMask;
    dryCol = mix(_e199, _e208, vec3((_e209 * 0.18f)));
    let _e214 = p_31;
    let _e216 = waterLevel_1;
    hAboveWater = (_e214.y - _e216);
    let _e219 = p_31;
    let _e228 = fbm2_(((_e219.xz * 9.5f) + vec2<f32>(4.2f, -2.8f)));
    let _e233 = m_3;
    wickNoise = (((_e228 - 0.5f) * 0.011f) + ((_e233.stoneMask - 0.5f) * 0.005f));
    let _e247 = p_31;
    let _e255 = p_31;
    edgeFade = smoothstep(0.04f, 0.24f, min((0.74f - abs(_e247.x)), (0.58f - abs(_e255.z))));
    let _e266 = hAboveWater;
    let _e267 = wickNoise;
    dampZone = (1f - smoothstep(-0.002f, 0.022f, (_e266 + _e267)));
    let _e276 = hAboveWater;
    let _e277 = wickNoise;
    wetZone = (1f - smoothstep(-0.002f, 0.0085f, (_e276 + (_e277 * 0.45f))));
    let _e284 = dampZone;
    let _e285 = topMask;
    let _e287 = edgeFade;
    wetness = clamp(((_e284 * _e285) * _e287), 0f, 1f);
    let _e293 = wetZone;
    let _e294 = topMask;
    let _e296 = edgeFade;
    fullWet = clamp(((_e293 * _e294) * _e296), 0f, 1f);
    let _e302 = dryCol;
    dampCol = (pow(_e302, vec3(1.45f)) * 0.44f);
    let _e309 = dryCol;
    wetCol = (pow(_e309, vec3(1.65f)) * 0.26f);
    let _e316 = wetCol;
    wetCol = max(_e316, vec3(0.012f));
    let _e320 = dryCol;
    let _e321 = dampCol;
    let _e322 = wetness;
    topAlbedo = mix(_e320, _e321, vec3(_e322));
    let _e326 = topAlbedo;
    let _e327 = wetCol;
    let _e328 = fullWet;
    topAlbedo = mix(_e326, _e327, vec3(_e328));
    let _e333 = wetness;
    topRough = mix(0.84f, 0.3f, _e333);
    let _e336 = topRough;
    let _e340 = m_3;
    let _e345 = fullWet;
    topRough = mix(_e336, (0.1f + (0.05f * (1f - _e340.stoneMask))), _e345);
    let _e351 = fullWet;
    topF0_ = mix(vec3(0.032f), vec3(0.048f), vec3(_e351));
    let _e355 = p_31;
    let _e364 = voronoi3D(((_e355 * 18f) + vec3<f32>(2.1f, 0.7f, -1.4f)));
    cutV = _e364;
    let _e368 = cutV;
    cutPebble = smoothstep(0.05f, 0.18f, _e368.x);
    let _e372 = neutral_1;
    if _e372 {
        local_15 = vec3(0.068f);
    } else {
        local_15 = vec3<f32>(0.064f, 0.068f, 0.074f);
    }
    let _e380 = local_15;
    cutBinder = _e380;
    let _e382 = neutral_1;
    if _e382 {
        local_16 = vec3(0.185f);
    } else {
        local_16 = vec3<f32>(0.175f, 0.18f, 0.188f);
    }
    let _e390 = local_16;
    cutRock1_ = _e390;
    let _e392 = neutral_1;
    if _e392 {
        local_17 = vec3(0.265f);
    } else {
        local_17 = vec3<f32>(0.25f, 0.228f, 0.205f);
    }
    let _e400 = local_17;
    cutRock2_ = _e400;
    let _e402 = cutRock1_;
    let _e403 = cutRock2_;
    let _e406 = cutV;
    cutRock = mix(_e402, _e403, vec3(smoothstep(0.55f, 0.92f, _e406.y)));
    let _e412 = cutBinder;
    let _e413 = cutRock;
    let _e414 = cutPebble;
    sideAlbedo = mix(_e412, _e413, vec3((_e414 * 0.78f)));
    let _e422 = p_31;
    let _e426 = topMask;
    bevelBand = (smoothstep(0.28f, 0.335f, _e422.y) * (1f - _e426));
    let _e430 = sideAlbedo;
    let _e431 = sideAlbedo;
    let _e434 = bevelBand;
    sideAlbedo = mix(_e430, (_e431 * 1.25f), vec3((_e434 * 0.55f)));
    let _e439 = sideAlbedo;
    let _e440 = topAlbedo;
    let _e441 = topMask;
    (*albedo_2) = mix(_e439, _e440, vec3(_e441));
    let _e445 = topRough;
    let _e446 = topMask;
    (*roughness_4) = mix(0.76f, _e445, _e446);
    let _e450 = topF0_;
    let _e451 = topMask;
    (*F0_4) = mix(vec3(0.035f), _e450, vec3(_e451));
    return;
}

fn shadeWaterAndOil(p_32: vec3<f32>, V_2: vec3<f32>, waterLevel_2: f32, L_4: LightRig, lightMode_2: i32, shadowKey_2: f32) -> vec3<f32> {
    var p_33: vec3<f32>;
    var V_3: vec3<f32>;
    var waterLevel_3: f32;
    var L_5: LightRig;
    var lightMode_3: i32;
    var shadowKey_3: f32;
    var bedY: f32;
    var waterDepth_2: f32;
    var eps_1: f32 = 0.004f;
    var dX: f32;
    var dZ: f32;
    var meniscus: f32;
    var ripX: f32;
    var ripZ: f32;
    var Nw: vec3<f32>;
    var NdotV_3: f32;
    var refrDir: vec3<f32>;
    var bedXZ: vec2<f32>;
    var bedPos: vec3<f32>;
    var bedN: vec3<f32>;
    var bedAlbedo: vec3<f32>;
    var bedRough: f32;
    var bedF0_: vec3<f32>;
    var bedPertN: vec3<f32>;
    var bedAO: f32;
    var submergedCol: vec3<f32>;
    var local_18: vec3<f32>;
    var absorbSigma: vec3<f32>;
    var transmittance: vec3<f32>;
    var local_19: vec3<f32>;
    var deepWaterTint: vec3<f32>;
    var refractedCol: vec3<f32>;
    var oil: vec2<f32>;
    var oilCov: f32;
    var oilThickNm: f32;
    var F_water: vec3<f32>;
    var F_airy: vec3<f32>;
    var F_surf: vec3<f32>;
    var R_2: vec3<f32>;
    var surfRough: f32;
    var envRefl: vec3<f32>;
    var broadSky: vec3<f32>;
    var oilEnv: vec3<f32>;
    var specDirect: vec3<f32> = vec3(0f);
    var alpha_5: f32;
    var H_3: vec3<f32>;
    var NdotH_5: f32;
    var NdotL_5: f32;
    var VdotH_3: f32;
    var FkAiry: vec3<f32>;
    var Fk: vec3<f32>;
    var D_3: f32;
    var G_3: f32;
    var H_4: vec3<f32>;
    var NdotH_6: f32;
    var NdotL_6: f32;
    var VdotH_4: f32;
    var FrAiry: vec3<f32>;
    var Fr: vec3<f32>;
    var D_4: f32;
    var G_4: f32;
    var oilSheenLift: vec3<f32>;
    var reflected: vec3<f32>;
    var col_1: vec3<f32>;

    p_33 = p_32;
    V_3 = V_2;
    waterLevel_3 = waterLevel_2;
    L_5 = L_4;
    lightMode_3 = lightMode_2;
    shadowKey_3 = shadowKey_2;
    let _e28 = p_33;
    let _e30 = asphaltTopY(_e28.xz);
    bedY = _e30;
    let _e32 = waterLevel_3;
    let _e33 = bedY;
    waterDepth_2 = max((_e32 - _e33), 0f);
    let _e40 = waterLevel_3;
    let _e41 = p_33;
    let _e43 = eps_1;
    let _e47 = asphaltTopY((_e41.xz + vec2<f32>(_e43, 0f)));
    let _e51 = waterLevel_3;
    let _e52 = p_33;
    let _e54 = eps_1;
    let _e58 = asphaltTopY((_e52.xz - vec2<f32>(_e54, 0f)));
    dX = (max((_e40 - _e47), 0f) - max((_e51 - _e58), 0f));
    let _e64 = waterLevel_3;
    let _e65 = p_33;
    let _e68 = eps_1;
    let _e71 = asphaltTopY((_e65.xz + vec2<f32>(0f, _e68)));
    let _e75 = waterLevel_3;
    let _e76 = p_33;
    let _e79 = eps_1;
    let _e82 = asphaltTopY((_e76.xz - vec2<f32>(0f, _e79)));
    dZ = (max((_e64 - _e71), 0f) - max((_e75 - _e82), 0f));
    let _e88 = waterDepth_2;
    meniscus = exp((-(_e88) * 260f));
    let _e94 = p_33;
    let _e98 = u.time;
    let _e103 = p_33;
    let _e107 = u.time;
    ripX = ((cos(((_e94.x * 26f) + (_e98 * 0.65f))) * cos(((_e103.z * 23f) - (_e107 * 0.52f)))) * 0.0035f);
    let _e116 = p_33;
    let _e120 = u.time;
    let _e126 = p_33;
    let _e130 = u.time;
    ripZ = ((-(sin(((_e116.x * 26f) + (_e120 * 0.65f)))) * sin(((_e126.z * 23f) - (_e130 * 0.52f)))) * 0.0035f);
    let _e139 = dX;
    let _e143 = meniscus;
    let _e145 = ripX;
    let _e148 = dZ;
    let _e152 = meniscus;
    let _e154 = ripZ;
    Nw = normalize(vec3<f32>((((-(_e139) * 0.65f) * _e143) + _e145), 1f, (((-(_e148) * 0.65f) * _e152) + _e154)));
    let _e159 = Nw;
    let _e160 = V_3;
    NdotV_3 = max(dot(_e159, _e160), 0.001f);
    let _e165 = V_3;
    let _e167 = Nw;
    refrDir = refract(-(_e165), _e167, 0.7501876f);
    let _e173 = p_33;
    let _e175 = refrDir;
    let _e177 = waterDepth_2;
    let _e178 = refrDir;
    bedXZ = (_e173.xz + (_e175.xz * (_e177 / max(-(_e178.y), 0.25f))));
    let _e187 = bedXZ;
    let _e189 = bedY;
    let _e190 = bedXZ;
    bedPos = vec3<f32>(_e187.x, _e189, _e190.y);
    let _e194 = bedPos;
    let _e195 = calcNormalAsphalt(_e194);
    bedN = _e195;
    let _e201 = bedPos;
    let _e202 = bedN;
    let _e203 = waterLevel_3;
    let _e204 = L_5;
    evalAsphaltMaterial(_e201, _e202, _e203, _e204.neutral, (&bedAlbedo), (&bedRough), (&bedF0_), (&bedPertN));
    let _e214 = bedAlbedo;
    bedAlbedo = max((_e214 * 0.68f), vec3(0.018f));
    let _e220 = bedPos;
    let _e221 = bedPertN;
    let _e222 = calcAO(_e220, _e221);
    bedAO = _e222;
    let _e224 = bedPos;
    let _e225 = bedPertN;
    let _e226 = V_3;
    let _e227 = bedAlbedo;
    let _e231 = bedAO;
    let _e232 = L_5;
    let _e233 = lightMode_3;
    let _e234 = shadowKey_3;
    let _e235 = shadePBR(_e224, _e225, _e226, _e227, 0.35f, vec3(0.015f), _e231, _e232, _e233, _e234);
    submergedCol = _e235;
    let _e237 = L_5;
    if _e237.neutral {
        local_18 = vec3(14f);
    } else {
        local_18 = vec3<f32>(16f, 13.5f, 11.5f);
    }
    let _e246 = local_18;
    absorbSigma = _e246;
    let _e248 = waterDepth_2;
    let _e250 = absorbSigma;
    transmittance = exp((-(_e248) * _e250));
    let _e254 = L_5;
    if _e254.neutral {
        local_19 = vec3(0.025f);
    } else {
        local_19 = vec3<f32>(0.02f, 0.026f, 0.032f);
    }
    let _e263 = local_19;
    deepWaterTint = _e263;
    let _e265 = deepWaterTint;
    let _e266 = submergedCol;
    let _e267 = transmittance;
    refractedCol = mix(_e265, _e266, _e267);
    let _e270 = p_33;
    let _e272 = waterDepth_2;
    let _e273 = evalOilSlick(_e270.xz, _e272);
    oil = _e273;
    let _e275 = oil;
    oilCov = _e275.x;
    let _e278 = oil;
    oilThickNm = _e278.y;
    let _e281 = NdotV_3;
    let _e284 = F_Schlick(_e281, vec3(0.02f));
    F_water = _e284;
    let _e286 = NdotV_3;
    let _e287 = oilThickNm;
    let _e288 = airyThinFilmReflectance(_e286, _e287);
    F_airy = _e288;
    let _e290 = L_5;
    if _e290.neutral {
        {
            let _e292 = F_airy;
            F_airy = vec3(dot(_e292, vec3<f32>(0.2126f, 0.7152f, 0.0722f)));
        }
    }
    let _e299 = F_water;
    let _e300 = F_airy;
    let _e301 = oilCov;
    F_surf = mix(_e299, _e300, vec3(_e301));
    let _e305 = V_3;
    let _e307 = Nw;
    R_2 = reflect(-(_e305), _e307);
    let _e312 = oilCov;
    surfRough = mix(0.014f, 0.024f, _e312);
    let _e315 = R_2;
    let _e316 = lightMode_3;
    let _e317 = surfRough;
    let _e318 = sampleStudioEnv(_e315, _e316, _e317);
    envRefl = _e318;
    let _e320 = R_2;
    let _e321 = lightMode_3;
    let _e323 = sampleStudioEnv(_e320, _e321, 0.38f);
    broadSky = _e323;
    let _e325 = envRefl;
    let _e326 = envRefl;
    let _e327 = broadSky;
    let _e331 = oilCov;
    oilEnv = mix(_e325, max(_e326, (_e327 * 1.24f)), vec3((_e331 * 0.68f)));
    let _e340 = surfRough;
    let _e341 = surfRough;
    alpha_5 = (_e340 * _e341);
    {
        let _e344 = V_3;
        let _e345 = L_5;
        H_3 = normalize((_e344 + _e345.keyDir));
        let _e350 = Nw;
        let _e351 = H_3;
        NdotH_5 = max(dot(_e350, _e351), 0f);
        let _e356 = Nw;
        let _e357 = L_5;
        NdotL_5 = max(dot(_e356, _e357.keyDir), 0f);
        let _e363 = V_3;
        let _e364 = H_3;
        VdotH_3 = max(dot(_e363, _e364), 0.001f);
        let _e369 = VdotH_3;
        let _e370 = oilThickNm;
        let _e371 = airyThinFilmReflectance(_e369, _e370);
        FkAiry = _e371;
        let _e373 = L_5;
        if _e373.neutral {
            let _e375 = FkAiry;
            FkAiry = vec3(dot(_e375, vec3<f32>(0.2126f, 0.7152f, 0.0722f)));
        }
        let _e382 = VdotH_3;
        let _e385 = F_Schlick(_e382, vec3(0.02f));
        let _e386 = FkAiry;
        let _e387 = oilCov;
        Fk = mix(_e385, _e386, vec3(_e387));
        let _e391 = NdotH_5;
        let _e392 = alpha_5;
        let _e395 = D_GGX(_e391, max(_e392, 0.0018f));
        D_3 = _e395;
        let _e397 = NdotV_3;
        let _e398 = NdotL_5;
        let _e399 = alpha_5;
        let _e402 = G_Smith(_e397, _e398, max(_e399, 0.0018f));
        G_3 = _e402;
        let _e404 = specDirect;
        let _e405 = D_3;
        let _e406 = G_3;
        let _e408 = Fk;
        let _e411 = NdotV_3;
        let _e413 = NdotL_5;
        let _e419 = L_5;
        let _e422 = NdotL_5;
        let _e424 = shadowKey_3;
        specDirect = (_e404 + (((((((_e405 * _e406) * _e408) / vec3(max(((4f * _e411) * _e413), 0.001f))) * _e419.keyCol) * _e422) * _e424) * 0.38f));
    }
    {
        let _e429 = V_3;
        let _e430 = L_5;
        H_4 = normalize((_e429 + _e430.rimDir));
        let _e435 = Nw;
        let _e436 = H_4;
        NdotH_6 = max(dot(_e435, _e436), 0f);
        let _e441 = Nw;
        let _e442 = L_5;
        NdotL_6 = max(dot(_e441, _e442.rimDir), 0f);
        let _e448 = V_3;
        let _e449 = H_4;
        VdotH_4 = max(dot(_e448, _e449), 0.001f);
        let _e454 = VdotH_4;
        let _e455 = oilThickNm;
        let _e456 = airyThinFilmReflectance(_e454, _e455);
        FrAiry = _e456;
        let _e458 = L_5;
        if _e458.neutral {
            let _e460 = FrAiry;
            FrAiry = vec3(dot(_e460, vec3<f32>(0.2126f, 0.7152f, 0.0722f)));
        }
        let _e467 = VdotH_4;
        let _e470 = F_Schlick(_e467, vec3(0.02f));
        let _e471 = FrAiry;
        let _e472 = oilCov;
        Fr = mix(_e470, _e471, vec3(_e472));
        let _e476 = NdotH_6;
        let _e477 = alpha_5;
        let _e480 = D_GGX(_e476, max(_e477, 0.0025f));
        D_4 = _e480;
        let _e482 = NdotV_3;
        let _e483 = NdotL_6;
        let _e484 = alpha_5;
        let _e487 = G_Smith(_e482, _e483, max(_e484, 0.0025f));
        G_4 = _e487;
        let _e489 = specDirect;
        let _e490 = D_4;
        let _e491 = G_4;
        let _e493 = Fr;
        let _e496 = NdotV_3;
        let _e498 = NdotL_6;
        let _e504 = L_5;
        let _e507 = NdotL_6;
        specDirect = (_e489 + ((((((_e490 * _e491) * _e493) / vec3(max(((4f * _e496) * _e498), 0.001f))) * _e504.rimCol) * _e507) * 0.32f));
    }
    let _e512 = F_airy;
    let _e513 = broadSky;
    let _e515 = oilCov;
    let _e520 = NdotV_3;
    oilSheenLift = (((_e512 * _e513) * _e515) * (0.58f + (0.4f * (1f - _e520))));
    let _e526 = oilEnv;
    let _e527 = F_surf;
    let _e529 = specDirect;
    let _e531 = oilSheenLift;
    reflected = (((_e526 * _e527) + _e529) + _e531);
    let _e534 = refractedCol;
    let _e536 = F_surf;
    let _e545 = reflected;
    col_1 = ((_e534 * (vec3(1f) - clamp(_e536, vec3(0f), vec3(0.92f)))) + _e545);
    let _e548 = col_1;
    return _e548;
}

fn shadeBench(p_34: vec3<f32>, V_4: vec3<f32>, L_6: LightRig, lightMode_4: i32) -> vec3<f32> {
    var p_35: vec3<f32>;
    var V_5: vec3<f32>;
    var L_7: LightRig;
    var lightMode_5: i32;
    var N_4: vec3<f32> = vec3<f32>(0f, 1f, 0f);
    var dist: f32;
    var grain: f32;
    var local_20: vec3<f32>;
    var baseCol: vec3<f32>;
    var vignette: f32;
    var shadowKey_4: f32;
    var ao_2: f32;
    var dFoot: f32;
    var contactAO: f32;

    p_35 = p_34;
    V_5 = V_4;
    L_7 = L_6;
    lightMode_5 = lightMode_4;
    let _e29 = p_35;
    dist = length(_e29.xz);
    let _e33 = p_35;
    let _e37 = vnoise2_((_e33.xz * 18f));
    let _e40 = p_35;
    let _e44 = vnoise2_((_e40.xz * 52f));
    grain = ((_e37 * 0.5f) + (_e44 * 0.5f));
    let _e49 = L_7;
    if _e49.neutral {
        local_20 = vec3(0.24f);
    } else {
        local_20 = vec3<f32>(0.23f, 0.235f, 0.245f);
    }
    let _e58 = local_20;
    baseCol = _e58;
    let _e60 = baseCol;
    let _e63 = grain;
    baseCol = (_e60 * (0.96f + (0.08f * _e63)));
    let _e69 = dist;
    vignette = smoothstep(5.5f, 0.9f, _e69);
    let _e72 = baseCol;
    let _e75 = vignette;
    baseCol = (_e72 * mix(0.42f, 1f, _e75));
    let _e78 = p_35;
    let _e79 = N_4;
    let _e83 = L_7;
    let _e87 = calcSoftShadow((_e78 + (_e79 * 0.014f)), _e83.keyDir, 4.5f, 10f);
    shadowKey_4 = _e87;
    let _e89 = p_35;
    let _e90 = N_4;
    let _e91 = calcAO(_e89, _e90);
    ao_2 = _e91;
    let _e93 = p_35;
    let _e109 = sdBox((_e93 - vec3<f32>(0f, 0f, 0f)), vec3<f32>(0.74f, 0.05f, 0.58f));
    dFoot = _e109;
    let _e114 = dFoot;
    contactAO = smoothstep(-0.02f, 0.14f, _e114);
    let _e117 = ao_2;
    let _e120 = contactAO;
    ao_2 = (_e117 * mix(0.28f, 1f, _e120));
    let _e123 = p_35;
    let _e124 = N_4;
    let _e125 = V_5;
    let _e126 = baseCol;
    let _e130 = ao_2;
    let _e131 = L_7;
    let _e132 = lightMode_5;
    let _e133 = shadowKey_4;
    let _e134 = shadePBR(_e123, _e124, _e125, _e126, 0.62f, vec3(0.028f), _e130, _e131, _e132, _e133);
    return _e134;
}

fn acesToneMap(x_4: vec3<f32>) -> vec3<f32> {
    var x_5: vec3<f32>;
    var a_2: f32 = 2.51f;
    var b_3: f32 = 0.03f;
    var c_3: f32 = 2.43f;
    var d_6: f32 = 0.59f;
    var e: f32 = 0.14f;

    x_5 = x_4;
    let _e28 = x_5;
    let _e29 = a_2;
    let _e30 = x_5;
    let _e32 = b_3;
    let _e36 = x_5;
    let _e37 = c_3;
    let _e38 = x_5;
    let _e40 = d_6;
    let _e44 = e;
    return clamp(((_e28 * ((_e29 * _e30) + vec3(_e32))) / ((_e36 * ((_e37 * _e38) + vec3(_e40))) + vec3(_e44))), vec3(0f), vec3(1f));
}

fn setupCamera(uv: vec2<f32>, ro_2: ptr<function, vec3<f32>>, rd_4: ptr<function, vec3<f32>>) {
    var uv_1: vec2<f32>;
    var ta: vec3<f32>;
    var fov: f32;
    var cw: vec3<f32>;
    var cu: vec3<f32>;
    var cv: vec3<f32>;

    uv_1 = uv;
    let _e22 = u.cam_mode;
    if (_e22 == 1i) {
        {
            (*ro_2) = vec3<f32>(0.46f, 0.62f, 0.68f);
            ta = vec3<f32>(-0.02f, 0.3f, 0.02f);
            fov = 2.65f;
        }
    } else {
        {
            (*ro_2) = vec3<f32>(1.28f, 1.32f, 1.68f);
            ta = vec3<f32>(0f, 0.19f, 0.02f);
            fov = 1.92f;
        }
    }
    let _e44 = ta;
    let _e45 = (*ro_2);
    cw = normalize((_e44 - _e45));
    let _e49 = cw;
    cu = normalize(cross(_e49, vec3<f32>(0f, 1f, 0f)));
    let _e57 = cu;
    let _e58 = cw;
    cv = cross(_e57, _e58);
    let _e61 = uv_1;
    let _e63 = cu;
    let _e65 = uv_1;
    let _e67 = cv;
    let _e70 = fov;
    let _e71 = cw;
    (*rd_4) = normalize((((_e61.x * _e63) + (_e65.y * _e67)) + (_e70 * _e71)));
    return;
}

fn main_1() {
    var uv_2: vec2<f32>;
    var ro_3: vec3<f32>;
    var rd_5: vec3<f32>;
    var L_8: LightRig;
    var waterLevel_4: f32;
    var t_4: f32 = 0f;
    var tMax_2: f32 = 14f;
    var hit: bool = false;
    var i_7: i32 = 0i;
    var p_36: vec3<f32>;
    var d_7: f32;
    var col_2: vec3<f32>;
    var p_37: vec3<f32>;
    var V_6: vec3<f32>;
    var dHero: f32;
    var isBench: bool;
    var dAsph: f32;
    var dWat: f32;
    var isWater: bool;
    var Nw_1: vec3<f32> = vec3<f32>(0f, 1f, 0f);
    var shadowKey_5: f32;
    var N_5: vec3<f32>;
    var albedo_3: vec3<f32>;
    var F0_5: vec3<f32>;
    var pertN: vec3<f32>;
    var roughness_5: f32;
    var shadowKey_6: f32;
    var ao_3: f32;
    var fog: f32;
    var bgCol: vec3<f32>;

    let _e17 = gl_FragCoord_1;
    let _e20 = u.res;
    let _e24 = u.res;
    uv_2 = ((_e17.xy - (0.5f * _e20.xy)) / vec2(_e24.y));
    let _e31 = uv_2;
    setupCamera(_e31, (&ro_3), (&rd_5));
    let _e36 = u.light_mode;
    let _e37 = getLightRig(_e36);
    L_8 = _e37;
    let _e39 = getWaterLevel();
    waterLevel_4 = _e39;
    loop {
        let _e49 = i_7;
        if !((_e49 < 128i)) {
            break;
        }
        {
            let _e56 = ro_3;
            let _e57 = rd_5;
            let _e58 = t_4;
            p_36 = (_e56 + (_e57 * _e58));
            let _e62 = p_36;
            let _e63 = mapScene(_e62);
            d_7 = _e63;
            let _e65 = d_7;
            if (_e65 < 0.00055f) {
                {
                    hit = true;
                    break;
                }
            }
            let _e69 = t_4;
            let _e70 = d_7;
            t_4 = (_e69 + _e70);
            let _e72 = t_4;
            let _e73 = tMax_2;
            if (_e72 > _e73) {
                break;
            }
        }
        continuing {
            let _e53 = i_7;
            i_7 = (_e53 + 1i);
        }
    }
    let _e76 = hit;
    if !(_e76) {
        {
            let _e78 = rd_5;
            let _e79 = u.light_mode;
            let _e81 = sampleStudioEnv(_e78, _e79, 0.55f);
            col_2 = (_e81 * 0.52f);
        }
    } else {
        {
            let _e84 = ro_3;
            let _e85 = rd_5;
            let _e86 = t_4;
            p_37 = (_e84 + (_e85 * _e86));
            let _e90 = rd_5;
            V_6 = -(_e90);
            let _e93 = p_37;
            let _e94 = mapHero(_e93);
            dHero = _e94;
            let _e96 = p_37;
            let _e98 = dHero;
            isBench = (_e96.y <= (_e98 + 0.001f));
            let _e103 = isBench;
            if _e103 {
                {
                    let _e104 = p_37;
                    let _e105 = V_6;
                    let _e106 = L_8;
                    let _e107 = u.light_mode;
                    let _e108 = shadeBench(_e104, _e105, _e106, _e107);
                    col_2 = _e108;
                }
            } else {
                {
                    let _e109 = p_37;
                    let _e110 = mapAsphalt(_e109);
                    dAsph = _e110;
                    let _e112 = p_37;
                    let _e113 = mapWater(_e112);
                    dWat = _e113;
                    let _e115 = dWat;
                    let _e116 = dAsph;
                    let _e120 = p_37;
                    let _e122 = waterLevel_4;
                    isWater = ((_e115 <= (_e116 + 0.00035f)) && (_e120.y >= (_e122 - 0.004f)));
                    let _e128 = isWater;
                    if _e128 {
                        {
                            let _e134 = p_37;
                            let _e135 = Nw_1;
                            let _e139 = L_8;
                            let _e143 = calcSoftShadow((_e134 + (_e135 * 0.014f)), _e139.keyDir, 3f, 14f);
                            shadowKey_5 = _e143;
                            let _e145 = p_37;
                            let _e146 = V_6;
                            let _e147 = waterLevel_4;
                            let _e148 = L_8;
                            let _e149 = u.light_mode;
                            let _e150 = shadowKey_5;
                            let _e151 = shadeWaterAndOil(_e145, _e146, _e147, _e148, _e149, _e150);
                            col_2 = _e151;
                        }
                    } else {
                        {
                            let _e152 = p_37;
                            let _e153 = calcNormalHero(_e152);
                            N_5 = _e153;
                            let _e159 = p_37;
                            let _e160 = N_5;
                            let _e161 = waterLevel_4;
                            let _e162 = L_8;
                            evalAsphaltMaterial(_e159, _e160, _e161, _e162.neutral, (&albedo_3), (&roughness_5), (&F0_5), (&pertN));
                            let _e172 = p_37;
                            let _e173 = N_5;
                            let _e177 = L_8;
                            let _e181 = calcSoftShadow((_e172 + (_e173 * 0.014f)), _e177.keyDir, 3f, 12f);
                            shadowKey_6 = _e181;
                            let _e183 = p_37;
                            let _e184 = pertN;
                            let _e185 = calcAO(_e183, _e184);
                            ao_3 = _e185;
                            let _e187 = p_37;
                            let _e188 = pertN;
                            let _e189 = V_6;
                            let _e190 = albedo_3;
                            let _e191 = roughness_5;
                            let _e192 = F0_5;
                            let _e193 = ao_3;
                            let _e194 = L_8;
                            let _e195 = u.light_mode;
                            let _e196 = shadowKey_6;
                            let _e197 = shadePBR(_e187, _e188, _e189, _e190, _e191, _e192, _e193, _e194, _e195, _e196);
                            col_2 = _e197;
                        }
                    }
                }
            }
            let _e201 = t_4;
            let _e203 = t_4;
            fog = (1f - exp(((-0.012f * _e201) * _e203)));
            let _e208 = rd_5;
            let _e209 = u.light_mode;
            let _e211 = sampleStudioEnv(_e208, _e209, 0.55f);
            bgCol = (_e211 * 0.52f);
            let _e215 = col_2;
            let _e216 = bgCol;
            let _e217 = fog;
            col_2 = mix(_e215, _e216, vec3(clamp(_e217, 0f, 0.85f)));
        }
    }
    let _e223 = col_2;
    col_2 = (_e223 * 0.8f);
    let _e226 = col_2;
    let _e227 = acesToneMap(_e226);
    col_2 = _e227;
    let _e232 = col_2;
    col_2 = mix(vec3(0.0032f), vec3(0.84f), _e232);
    let _e234 = u.light_mode;
    if (_e234 == 1i) {
        {
            let _e237 = col_2;
            col_2 = vec3(dot(_e237, vec3<f32>(0.2126f, 0.7152f, 0.0722f)));
        }
    }
    let _e244 = col_2;
    col_2 = pow(clamp(_e244, vec3(0f), vec3(1f)), vec3(0.45454544f));
    let _e255 = col_2;
    fragColor = vec4<f32>(_e255.x, _e255.y, _e255.z, 1f);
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
