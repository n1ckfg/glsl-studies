// Ported from urban/lib/03_retroreflective_road_paint_beads.glsl via the naga GLSL frontend (v31) and
// adapted to the tools/wgsl harness Uniforms block: y flipped for WebGPU,
// strict grayscale forced in light_mode==1. Provenance in credit.md.


struct BeadHit {
    dist: f32,
    center: vec3<f32>,
    radius: f32,
    id: f32,
    embed: f32,
}

struct LightRig {
    keyDir: vec3<f32>,
    keyCol: vec3<f32>,
    fillDir: vec3<f32>,
    fillCol: vec3<f32>,
    rimDir: vec3<f32>,
    rimCol: vec3<f32>,
    keyShadowK: f32,
}

struct FragmentOutput {
    @location(0) fragColor: vec4<f32>,
}

const PI: f32 = 3.1415927f;
const COUPON_H: f32 = 0.24f;
const COUPON_HALF: vec2<f32> = vec2<f32>(0.92f, 0.62f);
const STRIPE_ANGLE: f32 = 0.24f;
const STRIPE_HALF_W: f32 = 0.175f;
const STRIPE_THICK: f32 = 0.024f;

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
    let _e19 = p_1;
    p3_ = fract((vec3<f32>(_e19.xyx) * 0.1031f));
    let _e26 = p3_;
    let _e27 = p3_;
    let _e28 = p3_;
    p3_ = (_e26 + vec3(dot(_e27, (_e28.yzx + vec3(33.33f)))));
    let _e36 = p3_;
    let _e38 = p3_;
    let _e41 = p3_;
    return fract(((_e36.x + _e38.y) * _e41.z));
}

fn hash22_(p_2: vec2<f32>) -> vec2<f32> {
    var p_3: vec2<f32>;
    var p3_1: vec3<f32>;

    p_3 = p_2;
    let _e19 = p_3;
    p3_1 = fract((vec3<f32>(_e19.xyx) * vec3<f32>(0.1031f, 0.103f, 0.0973f)));
    let _e29 = p3_1;
    let _e30 = p3_1;
    let _e31 = p3_1;
    p3_1 = (_e29 + vec3(dot(_e30, (_e31.yzx + vec3(33.33f)))));
    let _e39 = p3_1;
    let _e41 = p3_1;
    let _e44 = p3_1;
    return fract(((_e39.xx + _e41.yz) * _e44.zy));
}

fn hash32_(p_4: vec2<f32>) -> vec3<f32> {
    var p_5: vec2<f32>;
    var p3_2: vec3<f32>;

    p_5 = p_4;
    let _e19 = p_5;
    p3_2 = fract((vec3<f32>(_e19.xyx) * vec3<f32>(0.1031f, 0.103f, 0.0973f)));
    let _e29 = p3_2;
    let _e30 = p3_2;
    let _e31 = p3_2;
    p3_2 = (_e29 + vec3(dot(_e30, (_e31.yxz + vec3(33.33f)))));
    let _e39 = p3_2;
    let _e41 = p3_2;
    let _e44 = p3_2;
    return fract(((_e39.xxy + _e41.yzz) * _e44.zyx));
}

fn valueNoise(p_6: vec2<f32>) -> f32 {
    var p_7: vec2<f32>;
    var i: vec2<f32>;
    var f: vec2<f32>;
    var u: vec2<f32>;
    var a: f32;
    var b: f32;
    var c: f32;
    var d: f32;

    p_7 = p_6;
    let _e19 = p_7;
    i = floor(_e19);
    let _e22 = p_7;
    f = fract(_e22);
    let _e25 = f;
    let _e26 = f;
    let _e30 = f;
    u = ((_e25 * _e26) * (vec2(3f) - (2f * _e30)));
    let _e36 = i;
    let _e37 = hash12_(_e36);
    a = _e37;
    let _e39 = i;
    let _e44 = hash12_((_e39 + vec2<f32>(1f, 0f)));
    b = _e44;
    let _e46 = i;
    let _e51 = hash12_((_e46 + vec2<f32>(0f, 1f)));
    c = _e51;
    let _e53 = i;
    let _e58 = hash12_((_e53 + vec2<f32>(1f, 1f)));
    d = _e58;
    let _e60 = a;
    let _e61 = b;
    let _e62 = u;
    let _e65 = c;
    let _e66 = d;
    let _e67 = u;
    let _e70 = u;
    return mix(mix(_e60, _e61, _e62.x), mix(_e65, _e66, _e67.x), _e70.y);
}

fn fbm2_(p_8: vec2<f32>) -> f32 {
    var p_9: vec2<f32>;
    var v: f32 = 0f;
    var a_1: f32 = 0.5f;
    var rot: mat2x2<f32> = mat2x2<f32>(vec2<f32>(0.8f, 0.6f), vec2<f32>(-0.6f, 0.8f));
    var i_1: i32 = 0i;

    p_9 = p_8;
    loop {
        let _e34 = i_1;
        if !((_e34 < 4i)) {
            break;
        }
        {
            let _e41 = v;
            let _e42 = a_1;
            let _e43 = p_9;
            let _e44 = valueNoise(_e43);
            v = (_e41 + (_e42 * _e44));
            let _e47 = rot;
            let _e48 = p_9;
            p_9 = (((_e47 * _e48) * 2.03f) + vec2<f32>(17.1f, 31.7f));
            let _e56 = a_1;
            a_1 = (_e56 * 0.5f);
        }
        continuing {
            let _e38 = i_1;
            i_1 = (_e38 + 1i);
        }
    }
    let _e59 = v;
    return _e59;
}

fn voronoi(x: vec2<f32>) -> vec3<f32> {
    var x_1: vec2<f32>;
    var n: vec2<f32>;
    var f_1: vec2<f32>;
    var md1_: f32 = 8f;
    var md2_: f32 = 8f;
    var id: f32 = 0f;
    var j: i32 = -1i;
    var i_2: i32;
    var g: vec2<f32>;
    var o: vec2<f32>;
    var r: vec2<f32>;
    var d_1: f32;

    x_1 = x;
    let _e19 = x_1;
    n = floor(_e19);
    let _e22 = x_1;
    f_1 = fract(_e22);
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
                    let _e63 = o;
                    let _e65 = f_1;
                    r = ((_e62 + _e63) - _e65);
                    let _e68 = r;
                    let _e69 = r;
                    d_1 = dot(_e68, _e69);
                    let _e72 = d_1;
                    let _e73 = md1_;
                    if (_e72 < _e73) {
                        {
                            let _e75 = md1_;
                            md2_ = _e75;
                            let _e76 = d_1;
                            md1_ = _e76;
                            let _e77 = n;
                            let _e78 = g;
                            let _e84 = hash12_(((_e77 + _e78) + vec2<f32>(13.7f, 7.3f)));
                            id = _e84;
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
    let _e91 = md2_;
    let _e93 = md1_;
    let _e96 = id;
    return vec3<f32>(sqrt(_e89), (sqrt(_e91) - sqrt(_e93)), _e96);
}

fn rot2_(a_2: f32) -> mat2x2<f32> {
    var a_3: f32;
    var c_1: f32;
    var s: f32;

    a_3 = a_2;
    let _e19 = a_3;
    c_1 = cos(_e19);
    let _e22 = a_3;
    s = sin(_e22);
    let _e25 = c_1;
    let _e26 = s;
    let _e28 = s;
    let _e29 = c_1;
    return mat2x2<f32>(vec2<f32>(_e25, -(_e26)), vec2<f32>(_e28, _e29));
}

fn smin(a_4: f32, b_1: f32, k: f32) -> f32 {
    var a_5: f32;
    var b_2: f32;
    var k_1: f32;
    var h: f32;

    a_5 = a_4;
    b_2 = b_1;
    k_1 = k;
    let _e23 = k_1;
    let _e24 = a_5;
    let _e25 = b_2;
    let _e31 = k_1;
    h = (max((_e23 - abs((_e24 - _e25))), 0f) / _e31);
    let _e34 = a_5;
    let _e35 = b_2;
    let _e37 = h;
    let _e38 = h;
    let _e40 = k_1;
    return (min(_e34, _e35) - (((_e37 * _e38) * _e40) * 0.25f));
}

fn smax(a_6: f32, b_3: f32, k_2: f32) -> f32 {
    var a_7: f32;
    var b_4: f32;
    var k_3: f32;

    a_7 = a_6;
    b_4 = b_3;
    k_3 = k_2;
    let _e23 = a_7;
    let _e25 = b_4;
    let _e27 = k_3;
    let _e28 = smin(-(_e23), -(_e25), _e27);
    return -(_e28);
}

fn toStripeUV(xz: vec2<f32>) -> vec2<f32> {
    var xz_1: vec2<f32>;

    xz_1 = xz;
    let _e19 = rot2_(STRIPE_ANGLE);
    let _e20 = xz_1;
    return (_e19 * _e20);
}

fn stripeEdgeDist(uv: vec2<f32>) -> f32 {
    var uv_1: vec2<f32>;
    var wobble: f32;

    uv_1 = uv;
    let _e19 = uv_1;
    let _e25 = valueNoise(vec2<f32>((_e19.y * 9.5f), 2.3f));
    let _e30 = uv_1;
    let _e36 = valueNoise(vec2<f32>((_e30.y * 28f), 9.1f));
    wobble = (((_e25 - 0.5f) * 0.014f) + ((_e36 - 0.5f) * 0.004f));
    let _e43 = uv_1;
    let _e46 = wobble;
    return (abs(_e43.x) - (STRIPE_HALF_W + _e46));
}

fn evalAsphaltTop(xz_2: vec2<f32>) -> vec3<f32> {
    var xz_3: vec2<f32>;
    var vCoarse: vec3<f32>;
    var vFine: vec3<f32>;
    var grit: f32;
    var stoneMask: f32;
    var fineMask: f32;
    var h_1: f32;

    xz_3 = xz_2;
    let _e19 = xz_3;
    let _e22 = voronoi((_e19 * 15f));
    vCoarse = _e22;
    let _e24 = xz_3;
    let _e31 = voronoi(((_e24 * 36f) + vec2<f32>(4.2f, 8.7f)));
    vFine = _e31;
    let _e33 = xz_3;
    let _e36 = valueNoise((_e33 * 85f));
    grit = _e36;
    let _e40 = vCoarse;
    stoneMask = smoothstep(0.03f, 0.16f, _e40.y);
    let _e46 = vFine;
    fineMask = smoothstep(0.03f, 0.18f, _e46.y);
    let _e50 = stoneMask;
    let _e53 = vCoarse;
    let _e58 = fineMask;
    let _e63 = vFine;
    let _e69 = grit;
    h_1 = (((_e50 * (0.55f + (0.35f * _e53.z))) + ((_e58 * 0.22f) * (0.4f + (0.6f * _e63.z)))) + (_e69 * 0.1f));
    let _e74 = h_1;
    let _e78 = stoneMask;
    let _e79 = vCoarse;
    return vec3<f32>(clamp(_e74, 0f, 1f), _e78, _e79.z);
}

fn evalStripeHeight(uv_2: vec2<f32>, edgeDist: f32, asphaltH: f32) -> f32 {
    var uv_3: vec2<f32>;
    var edgeDist_1: f32;
    var asphaltH_1: f32;
    var inside: f32;
    var edgeBead: f32;
    var screedWave: f32;
    var macroUndul: f32;
    var baseH: f32;

    uv_3 = uv_2;
    edgeDist_1 = edgeDist;
    asphaltH_1 = asphaltH;
    let _e26 = edgeDist_1;
    inside = smoothstep(0.012f, -0.018f, _e26);
    let _e29 = edgeDist_1;
    edgeBead = (exp(-(pow(((_e29 + 0.016f) / 0.016f), 2f))) * 0.0035f);
    let _e41 = uv_3;
    let _e45 = uv_3;
    let _e50 = valueNoise(vec2<f32>((_e41.x * 48f), (_e45.y * 5f)));
    screedWave = ((_e50 - 0.5f) * 0.0018f);
    let _e56 = uv_3;
    let _e59 = valueNoise((_e56 * 8f));
    macroUndul = ((_e59 - 0.5f) * 0.0022f);
    let _e65 = asphaltH_1;
    baseH = (COUPON_H + ((_e65 - 0.5f) * 0.004f));
    let _e72 = baseH;
    let _e73 = inside;
    let _e74 = edgeBead;
    let _e76 = screedWave;
    let _e78 = macroUndul;
    return (_e72 + (_e73 * (((STRIPE_THICK + _e74) + _e76) + _e78)));
}

fn evalBeadLayer(p_10: vec3<f32>, uv_4: vec2<f32>, cellSize: f32, rMin: f32, rMax: f32, density: f32, seedOffset: f32, baseTopY: f32) -> BeadHit {
    var p_11: vec3<f32>;
    var uv_5: vec2<f32>;
    var cellSize_1: f32;
    var rMin_1: f32;
    var rMax_1: f32;
    var density_1: f32;
    var seedOffset_1: f32;
    var baseTopY_1: f32;
    var bh: BeadHit;
    var g_1: vec2<f32>;
    var cell: vec2<f32>;
    var f_2: vec2<f32>;
    var j_1: i32 = -1i;
    var i_3: i32;
    var off: vec2<f32>;
    var cid: vec2<f32>;
    var rnd: vec3<f32>;
    var beadUV: vec2<f32>;
    var eDist: f32;
    var onStripe: bool;
    var stray: bool;
    var beadXZ: vec2<f32>;
    var rad: f32;
    var embed: f32;
    var surfaceY: f32;
    var cy: f32;
    var bc: vec3<f32>;
    var d_2: f32;

    p_11 = p_10;
    uv_5 = uv_4;
    cellSize_1 = cellSize;
    rMin_1 = rMin;
    rMax_1 = rMax;
    density_1 = density;
    seedOffset_1 = seedOffset;
    baseTopY_1 = baseTopY;
    bh.dist = 100000f;
    bh.center = vec3(0f);
    let _e40 = rMin_1;
    bh.radius = _e40;
    bh.id = 0f;
    bh.embed = 0.58f;
    let _e45 = uv_5;
    let _e46 = cellSize_1;
    g_1 = (_e45 / vec2(_e46));
    let _e50 = g_1;
    cell = floor(_e50);
    let _e53 = g_1;
    f_2 = fract(_e53);
    loop {
        let _e59 = j_1;
        if !((_e59 <= 1i)) {
            break;
        }
        {
            i_3 = -1i;
            loop {
                let _e69 = i_3;
                if !((_e69 <= 1i)) {
                    break;
                }
                {
                    let _e76 = i_3;
                    let _e78 = j_1;
                    off = vec2<f32>(f32(_e76), f32(_e78));
                    let _e82 = cell;
                    let _e83 = off;
                    cid = (_e82 + _e83);
                    let _e86 = cid;
                    let _e87 = seedOffset_1;
                    let _e88 = seedOffset_1;
                    let _e93 = hash32_((_e86 + vec2<f32>(_e87, (_e88 * 1.73f))));
                    rnd = _e93;
                    let _e95 = cid;
                    let _e100 = rnd;
                    let _e104 = cellSize_1;
                    beadUV = (((_e95 + vec2(0.18f)) + (0.64f * _e100.xy)) * _e104);
                    let _e107 = beadUV;
                    let _e108 = stripeEdgeDist(_e107);
                    eDist = _e108;
                    let _e110 = eDist;
                    onStripe = (_e110 < -0.006f);
                    let _e115 = eDist;
                    let _e119 = eDist;
                    let _e123 = rnd;
                    stray = (((_e115 >= -0.006f) && (_e119 < 0.055f)) && (_e123.z < 0.1f));
                    let _e129 = onStripe;
                    let _e131 = stray;
                    if (!(_e129) && !(_e131)) {
                        continue;
                    }
                    let _e134 = onStripe;
                    let _e135 = rnd;
                    let _e137 = density_1;
                    if (_e134 && (_e135.z > _e137)) {
                        continue;
                    }
                    let _e142 = rot2_(-0.24f);
                    let _e143 = beadUV;
                    beadXZ = (_e142 * _e143);
                    let _e146 = beadXZ;
                    let _e155 = beadXZ;
                    if ((abs(_e146.x) > 0.87200004f) || (abs(_e155.y) > 0.572f)) {
                        {
                            continue;
                        }
                    }
                    let _e165 = rMin_1;
                    let _e166 = rMax_1;
                    let _e167 = cid;
                    let _e168 = seedOffset_1;
                    let _e174 = hash12_((_e167 + vec2<f32>((_e168 * 3.1f), 19.4f)));
                    rad = mix(_e165, _e166, _e174);
                    let _e179 = cid;
                    let _e181 = seedOffset_1;
                    let _e186 = hash12_((_e179 + vec2<f32>(7.7f, (_e181 * 2.3f))));
                    embed = mix(0.5f, 0.66f, _e186);
                    let _e190 = onStripe;
                    if _e190 {
                        {
                            let _e191 = baseTopY_1;
                            surfaceY = _e191;
                        }
                    } else {
                        {
                            surfaceY = 0.239f;
                            embed = 0.38f;
                        }
                    }
                    let _e196 = surfaceY;
                    let _e197 = embed;
                    let _e202 = rad;
                    cy = (_e196 - (((_e197 - 0.5f) * 2f) * _e202));
                    let _e206 = beadXZ;
                    let _e208 = cy;
                    let _e209 = beadXZ;
                    bc = vec3<f32>(_e206.x, _e208, _e209.y);
                    let _e213 = p_11;
                    let _e214 = bc;
                    let _e217 = rad;
                    d_2 = (length((_e213 - _e214)) - _e217);
                    let _e220 = d_2;
                    let _e221 = bh;
                    if (_e220 < _e221.dist) {
                        {
                            let _e225 = d_2;
                            bh.dist = _e225;
                            let _e227 = bc;
                            bh.center = _e227;
                            let _e229 = rad;
                            bh.radius = _e229;
                            let _e231 = cid;
                            let _e232 = seedOffset_1;
                            let _e238 = hash12_((_e231 + vec2<f32>((_e232 + 41.2f), 11.9f)));
                            bh.id = _e238;
                            let _e240 = embed;
                            bh.embed = _e240;
                        }
                    }
                }
                continuing {
                    let _e73 = i_3;
                    i_3 = (_e73 + 1i);
                }
            }
        }
        continuing {
            let _e63 = j_1;
            j_1 = (_e63 + 1i);
        }
    }
    let _e241 = bh;
    return _e241;
}

fn sdCouponBase(p_12: vec3<f32>) -> f32 {
    var p_13: vec3<f32>;
    var q: vec3<f32>;
    var b_5: vec3<f32> = vec3<f32>(0.92f, 0.12f, 0.62f);
    var r_1: f32 = 0.006f;
    var d_3: vec3<f32>;
    var dBox: f32;
    var bevelW: f32 = 0.036f;
    var edgeX: f32;
    var edgeZ: f32;
    var dBevel: f32;
    var dBotBevel: f32;
    var dCut: f32;

    p_13 = p_12;
    let _e19 = p_13;
    q = (_e19 - vec3<f32>(0f, 0.12f, 0f));
    let _e41 = q;
    let _e43 = b_5;
    let _e44 = r_1;
    d_3 = (abs(_e41) - (_e43 - vec3(_e44)));
    let _e49 = d_3;
    let _e54 = d_3;
    let _e56 = d_3;
    let _e58 = d_3;
    let _e65 = r_1;
    dBox = ((length(max(_e49, vec3(0f))) + min(max(_e54.x, max(_e56.y, _e58.z)), 0f)) - _e65);
    let _e70 = p_13;
    let _e76 = bevelW;
    edgeX = (abs(_e70.x) - (0.92f - _e76));
    let _e80 = p_13;
    let _e86 = bevelW;
    edgeZ = (abs(_e80.z) - (0.62f - _e86));
    let _e90 = p_13;
    let _e93 = edgeX;
    let _e94 = edgeZ;
    dBevel = (((_e90.y - COUPON_H) + max(_e93, _e94)) * 0.70710677f);
    let _e100 = p_13;
    let _e103 = p_13;
    let _e112 = p_13;
    dBotBevel = ((-(_e100.y) + max((abs(_e103.x) - 0.912f), (abs(_e112.z) - 0.612f))) * 0.70710677f);
    let _e126 = dBox;
    let _e127 = dBevel;
    let _e129 = smax(_e126, _e127, 0.005f);
    dCut = _e129;
    let _e131 = dCut;
    let _e132 = dBotBevel;
    let _e134 = smax(_e131, _e132, 0.003f);
    dCut = _e134;
    let _e135 = dCut;
    return _e135;
}

fn mapHero(p_14: vec3<f32>) -> f32 {
    var p_15: vec3<f32>;
    var qB: vec3<f32>;
    var dBound: f32;
    var dCoupon: f32;
    var topMask: f32;
    var asp: vec3<f32>;
    var sidePits: f32;
    var sideDisp: f32;
    var topDisp: f32;
    var uv_6: vec2<f32>;
    var eDist_1: f32;
    var dHero: f32;
    var stripeY: f32;
    var clipX: f32;
    var clipZ: f32;
    var dClip: f32;
    var dStripeXZ: f32;
    var dStripeY: f32;
    var dStripeBot: f32;
    var w: vec2<f32>;
    var dStripe: f32;
    var approxTop: f32 = 0.265f;
    var b1_: BeadHit;
    var b2_: BeadHit;
    var dBeads: f32;

    p_15 = p_14;
    let _e19 = p_15;
    qB = (abs((_e19 - vec3<f32>(0f, 0.132f, 0f))) - vec3<f32>(1f, 0.23599999f, 0.7f));
    let _e46 = qB;
    let _e51 = qB;
    let _e53 = qB;
    let _e55 = qB;
    dBound = (length(max(_e46, vec3(0f))) + min(max(_e51.x, max(_e53.y, _e55.z)), 0f));
    let _e63 = dBound;
    if (_e63 > 0.08f) {
        let _e66 = dBound;
        return (_e66 + 0.02f);
    }
    let _e69 = p_15;
    let _e70 = sdCouponBase(_e69);
    dCoupon = _e70;
    let _e78 = p_15;
    topMask = smoothstep(0.195f, 0.235f, _e78.y);
    let _e82 = p_15;
    let _e84 = evalAsphaltTop(_e82.xz);
    asp = _e84;
    let _e86 = p_15;
    let _e88 = p_15;
    let _e91 = p_15;
    let _e96 = voronoi((vec2<f32>((_e86.x + _e88.z), _e91.y) * 22f));
    sidePits = _e96.y;
    let _e101 = sidePits;
    sideDisp = ((smoothstep(0.04f, 0.18f, _e101) - 0.75f) * 0.0035f);
    let _e108 = asp;
    topDisp = ((_e108.x - 0.55f) * 0.011f);
    let _e115 = dCoupon;
    let _e116 = sideDisp;
    let _e117 = topDisp;
    let _e118 = topMask;
    dCoupon = (_e115 - mix(_e116, _e117, _e118));
    let _e121 = p_15;
    let _e123 = toStripeUV(_e121.xz);
    uv_6 = _e123;
    let _e125 = uv_6;
    let _e126 = stripeEdgeDist(_e125);
    eDist_1 = _e126;
    let _e128 = dCoupon;
    dHero = _e128;
    let _e130 = p_15;
    let _e136 = eDist_1;
    if ((_e130.y > 0.19f) && (_e136 < 0.09f)) {
        {
            let _e140 = uv_6;
            let _e141 = eDist_1;
            let _e142 = asp;
            let _e144 = evalStripeHeight(_e140, _e141, _e142.x);
            stripeY = _e144;
            let _e146 = p_15;
            clipX = (abs(_e146.x) - 0.888f);
            let _e156 = p_15;
            clipZ = (abs(_e156.z) - 0.588f);
            let _e166 = clipX;
            let _e167 = clipZ;
            dClip = max(_e166, _e167);
            let _e170 = eDist_1;
            let _e171 = dClip;
            let _e173 = smax(_e170, _e171, 0.008f);
            dStripeXZ = _e173;
            let _e175 = p_15;
            let _e177 = stripeY;
            dStripeY = (_e175.y - _e177);
            let _e183 = p_15;
            dStripeBot = (0.228f - _e183.y);
            let _e187 = dStripeXZ;
            let _e188 = dStripeY;
            let _e189 = dStripeBot;
            w = vec2<f32>(_e187, max(_e188, _e189));
            let _e193 = w;
            let _e198 = w;
            let _e200 = w;
            dStripe = ((length(max(_e193, vec2(0f))) + min(max(_e198.x, _e200.y), 0f)) - 0.004f);
            let _e209 = dCoupon;
            let _e210 = dStripe;
            let _e212 = smin(_e209, _e210, 0.005f);
            dHero = _e212;
            let _e213 = p_15;
            let _e219 = p_15;
            if ((_e213.y > 0.22f) && (_e219.y < 0.299f)) {
                {
                    let _e234 = p_15;
                    let _e235 = uv_6;
                    let _e241 = approxTop;
                    let _e242 = evalBeadLayer(_e234, _e235, 0.034f, 0.0072f, 0.0108f, 0.86f, 1f, _e241);
                    b1_ = _e242;
                    let _e244 = p_15;
                    let _e245 = uv_6;
                    let _e251 = approxTop;
                    let _e252 = evalBeadLayer(_e244, _e245, 0.022f, 0.0044f, 0.0068f, 0.78f, 17.5f, _e251);
                    b2_ = _e252;
                    let _e254 = b1_;
                    let _e256 = b2_;
                    dBeads = min(_e254.dist, _e256.dist);
                    let _e260 = dHero;
                    let _e261 = dBeads;
                    let _e263 = smin(_e260, _e261, 0.0012f);
                    dHero = _e263;
                }
            }
        }
    }
    let _e264 = dHero;
    return (_e264 * 0.75f);
}

fn mapScene(p_16: vec3<f32>) -> f32 {
    var p_17: vec3<f32>;

    p_17 = p_16;
    let _e19 = p_17;
    let _e21 = p_17;
    let _e22 = mapHero(_e21);
    return min(_e19.y, _e22);
}

fn calcHeroNormal(p_18: vec3<f32>) -> vec3<f32> {
    var p_19: vec3<f32>;
    var e: f32 = 0.00045f;
    var k_4: vec2<f32> = vec2<f32>(1f, -1f);

    p_19 = p_18;
    let _e26 = k_4;
    let _e28 = p_19;
    let _e29 = k_4;
    let _e31 = e;
    let _e34 = mapHero((_e28 + (_e29.xyy * _e31)));
    let _e36 = k_4;
    let _e38 = p_19;
    let _e39 = k_4;
    let _e41 = e;
    let _e44 = mapHero((_e38 + (_e39.yyx * _e41)));
    let _e47 = k_4;
    let _e49 = p_19;
    let _e50 = k_4;
    let _e52 = e;
    let _e55 = mapHero((_e49 + (_e50.yxy * _e52)));
    let _e58 = k_4;
    let _e60 = p_19;
    let _e61 = k_4;
    let _e63 = e;
    let _e66 = mapHero((_e60 + (_e61.xxx * _e63)));
    return normalize(((((_e26.xyy * _e34) + (_e36.yyx * _e44)) + (_e47.yxy * _e55)) + (_e58.xxx * _e66)));
}

fn calcSoftShadow(ro: vec3<f32>, rd: vec3<f32>, tMax: f32, k_5: f32) -> f32 {
    var ro_1: vec3<f32>;
    var rd_1: vec3<f32>;
    var tMax_1: f32;
    var k_6: f32;
    var res: f32 = 1f;
    var t: f32 = 0.025f;
    var i_4: i32 = 0i;
    var h_2: f32;

    ro_1 = ro;
    rd_1 = rd;
    tMax_1 = tMax;
    k_6 = k_5;
    loop {
        let _e31 = i_4;
        if !((_e31 < 48i)) {
            break;
        }
        {
            let _e38 = ro_1;
            let _e39 = rd_1;
            let _e40 = t;
            let _e43 = mapHero((_e38 + (_e39 * _e40)));
            h_2 = _e43;
            let _e45 = h_2;
            if (_e45 < 0.0006f) {
                return 0f;
            }
            let _e49 = res;
            let _e50 = k_6;
            let _e51 = h_2;
            let _e53 = t;
            res = min(_e49, ((_e50 * _e51) / _e53));
            let _e56 = t;
            let _e57 = h_2;
            t = (_e56 + max(_e57, 0.015f));
            let _e61 = t;
            let _e62 = tMax_1;
            if (_e61 > _e62) {
                break;
            }
        }
        continuing {
            let _e35 = i_4;
            i_4 = (_e35 + 1i);
        }
    }
    let _e64 = res;
    return clamp(_e64, 0f, 1f);
}

fn calcAO(p_20: vec3<f32>, n_1: vec3<f32>) -> f32 {
    var p_21: vec3<f32>;
    var n_2: vec3<f32>;
    var occ: f32 = 0f;
    var sca: f32 = 1f;
    var i_5: i32 = 0i;
    var h_3: f32;
    var d_4: f32;

    p_21 = p_20;
    n_2 = n_1;
    loop {
        let _e27 = i_5;
        if !((_e27 < 5i)) {
            break;
        }
        {
            let _e36 = i_5;
            h_3 = (0.012f + (0.032f * f32(_e36)));
            let _e41 = p_21;
            let _e42 = n_2;
            let _e43 = h_3;
            let _e46 = mapScene((_e41 + (_e42 * _e43)));
            d_4 = _e46;
            let _e48 = occ;
            let _e49 = h_3;
            let _e50 = d_4;
            let _e52 = sca;
            occ = (_e48 + ((_e49 - _e50) * _e52));
            let _e55 = sca;
            sca = (_e55 * 0.72f);
        }
        continuing {
            let _e31 = i_5;
            i_5 = (_e31 + 1i);
        }
    }
    let _e60 = occ;
    return clamp((1f - (2.6f * _e60)), 0.15f, 1f);
}

fn sampleStudioSky(dir: vec3<f32>, mode: i32) -> vec3<f32> {
    var dir_1: vec3<f32>;
    var mode_1: i32;
    var d_5: vec3<f32>;
    var up: f32;
    var baseCol: vec3<f32>;
    var sbDir1_: vec3<f32> = vec3<f32>(-0.35012257f, 0.88030815f, 0.32011205f);
    var sb1_: f32;
    var sb2_: f32;
    var sb3_: f32;
    var negFlagL: f32;
    var negFlagF: f32;
    var local: vec3<f32>;
    var cKey: vec3<f32>;
    var local_1: vec3<f32>;
    var cFill: vec3<f32>;
    var local_2: vec3<f32>;
    var cRim: vec3<f32>;
    var local_3: f32;
    var local_4: f32;
    var kMult: f32;
    var local_5: f32;
    var rMult: f32;
    var col: vec3<f32>;

    dir_1 = dir;
    mode_1 = mode;
    let _e21 = dir_1;
    d_5 = normalize(_e21);
    let _e24 = d_5;
    up = clamp(_e24.y, -1f, 1f);
    let _e32 = mode_1;
    if (_e32 == 1i) {
        {
            let _e42 = up;
            baseCol = mix(vec3(0.085f), vec3(0.24f), vec3(smoothstep(-0.1f, 0.85f, _e42)));
        }
    } else {
        let _e46 = mode_1;
        if (_e46 == 2i) {
            {
                let _e60 = up;
                baseCol = mix(vec3<f32>(0.045f, 0.048f, 0.056f), vec3<f32>(0.14f, 0.15f, 0.17f), vec3(smoothstep(-0.1f, 0.85f, _e60)));
            }
        } else {
            let _e64 = mode_1;
            if (_e64 == 3i) {
                {
                    let _e78 = up;
                    baseCol = mix(vec3<f32>(0.04f, 0.044f, 0.052f), vec3<f32>(0.13f, 0.14f, 0.165f), vec3(smoothstep(-0.1f, 0.85f, _e78)));
                }
            } else {
                {
                    let _e93 = up;
                    baseCol = mix(vec3<f32>(0.068f, 0.072f, 0.082f), vec3<f32>(0.2f, 0.215f, 0.24f), vec3(smoothstep(-0.1f, 0.85f, _e93)));
                }
            }
        }
    }
    let _e110 = d_5;
    let _e111 = sbDir1_;
    sb1_ = smoothstep(0.76f, 0.93f, dot(_e110, _e111));
    let _e117 = d_5;
    let _e122 = d_5;
    let _e128 = d_5;
    let _e134 = d_5;
    sb2_ = (((smoothstep(0.55f, 0.78f, _e117.x) * smoothstep(0.1f, 0.35f, _e122.y)) * smoothstep(0.82f, 0.55f, _e128.y)) * smoothstep(0.72f, 0.45f, abs(_e134.z)));
    let _e142 = d_5;
    let _e148 = d_5;
    let _e154 = d_5;
    sb3_ = ((smoothstep(0.52f, 0.82f, -(_e142.z)) * smoothstep(0.18f, 0.42f, _e148.y)) * smoothstep(0.78f, 0.52f, _e154.y));
    let _e161 = d_5;
    let _e168 = d_5;
    let _e174 = d_5;
    let _e180 = d_5;
    negFlagL = (((smoothstep(0.42f, 0.7f, -(_e161.x)) * smoothstep(-0.05f, 0.15f, _e168.y)) * smoothstep(0.62f, 0.35f, _e174.y)) * smoothstep(0.65f, 0.35f, abs(_e180.z)));
    let _e188 = d_5;
    let _e193 = d_5;
    let _e199 = d_5;
    negFlagF = ((smoothstep(0.55f, 0.82f, _e188.z) * smoothstep(0f, 0.18f, _e193.y)) * smoothstep(0.48f, 0.25f, _e199.y));
    let _e204 = mode_1;
    if (_e204 == 1i) {
        local = vec3(1f);
    } else {
        local = vec3<f32>(1.04f, 0.99f, 0.93f);
    }
    let _e214 = local;
    cKey = _e214;
    let _e216 = mode_1;
    if (_e216 == 1i) {
        local_1 = vec3(0.85f);
    } else {
        local_1 = vec3<f32>(0.8f, 0.88f, 1.02f);
    }
    let _e226 = local_1;
    cFill = _e226;
    let _e228 = mode_1;
    if (_e228 == 1i) {
        local_2 = vec3(0.95f);
    } else {
        local_2 = vec3<f32>(1.02f, 0.97f, 0.9f);
    }
    let _e238 = local_2;
    cRim = _e238;
    let _e240 = mode_1;
    if (_e240 == 2i) {
        local_4 = 0.55f;
    } else {
        let _e244 = mode_1;
        if (_e244 == 3i) {
            local_3 = 0.45f;
        } else {
            local_3 = 1f;
        }
        let _e250 = local_3;
        local_4 = _e250;
    }
    let _e252 = local_4;
    kMult = _e252;
    let _e254 = mode_1;
    if (_e254 == 3i) {
        local_5 = 2.4f;
    } else {
        local_5 = 0.75f;
    }
    let _e260 = local_5;
    rMult = _e260;
    let _e262 = baseCol;
    col = _e262;
    let _e264 = col;
    let _e265 = cKey;
    let _e266 = sb1_;
    let _e270 = kMult;
    col = (_e264 + (((_e265 * _e266) * 1.45f) * _e270));
    let _e273 = col;
    let _e274 = cFill;
    let _e275 = sb2_;
    let _e279 = kMult;
    col = (_e273 + (((_e274 * _e275) * 0.85f) * _e279));
    let _e282 = col;
    let _e283 = cRim;
    let _e284 = sb3_;
    let _e288 = rMult;
    col = (_e282 + (((_e283 * _e284) * 0.95f) * _e288));
    let _e291 = col;
    let _e294 = negFlagL;
    col = (_e291 * (1f - (0.72f * _e294)));
    let _e298 = col;
    let _e301 = negFlagF;
    col = (_e298 * (1f - (0.55f * _e301)));
    let _e305 = col;
    return max(_e305, vec3(0.012f));
}

fn D_GGX(NdotH: f32, rough: f32) -> f32 {
    var NdotH_1: f32;
    var rough_1: f32;
    var a_8: f32;
    var a2_: f32;
    var d_6: f32;

    NdotH_1 = NdotH;
    rough_1 = rough;
    let _e21 = rough_1;
    let _e22 = rough_1;
    a_8 = (_e21 * _e22);
    let _e25 = a_8;
    let _e26 = a_8;
    a2_ = (_e25 * _e26);
    let _e29 = NdotH_1;
    let _e30 = NdotH_1;
    let _e32 = a2_;
    d_6 = (((_e29 * _e30) * (_e32 - 1f)) + 1f);
    let _e39 = a2_;
    let _e40 = d_6;
    let _e42 = d_6;
    return (_e39 / (((PI * _e40) * _e42) + 0.000001f));
}

fn G_Smith(NdotV: f32, NdotL: f32, rough_2: f32) -> f32 {
    var NdotV_1: f32;
    var NdotL_1: f32;
    var rough_3: f32;
    var r_2: f32;
    var k_7: f32;
    var gv: f32;
    var gl: f32;

    NdotV_1 = NdotV;
    NdotL_1 = NdotL;
    rough_3 = rough_2;
    let _e23 = rough_3;
    r_2 = (_e23 + 1f);
    let _e27 = r_2;
    let _e28 = r_2;
    k_7 = ((_e27 * _e28) * 0.125f);
    let _e33 = NdotV_1;
    let _e34 = NdotV_1;
    let _e36 = k_7;
    let _e39 = k_7;
    gv = (_e33 / ((_e34 * (1f - _e36)) + _e39));
    let _e43 = NdotL_1;
    let _e44 = NdotL_1;
    let _e46 = k_7;
    let _e49 = k_7;
    gl = (_e43 / ((_e44 * (1f - _e46)) + _e49));
    let _e53 = gv;
    let _e54 = gl;
    return (_e53 * _e54);
}

fn F_Schlick(cosTheta: f32, F0_: vec3<f32>) -> vec3<f32> {
    var cosTheta_1: f32;
    var F0_1: vec3<f32>;

    cosTheta_1 = cosTheta;
    F0_1 = F0_;
    let _e21 = F0_1;
    let _e23 = F0_1;
    let _e27 = cosTheta_1;
    return (_e21 + ((vec3(1f) - _e23) * pow(clamp((1f - _e27), 0f, 1f), 5f)));
}

fn evalDirectPBR(N: vec3<f32>, V: vec3<f32>, L: vec3<f32>, lightCol: vec3<f32>, albedo: vec3<f32>, rough_4: f32, F0_2: vec3<f32>) -> vec3<f32> {
    var N_1: vec3<f32>;
    var V_1: vec3<f32>;
    var L_1: vec3<f32>;
    var lightCol_1: vec3<f32>;
    var albedo_1: vec3<f32>;
    var rough_5: f32;
    var F0_3: vec3<f32>;
    var H: vec3<f32>;
    var NdotL_2: f32;
    var NdotV_2: f32;
    var NdotH_2: f32;
    var HdotV: f32;
    var D: f32;
    var G: f32;
    var F: vec3<f32>;
    var spec: vec3<f32>;
    var kD: vec3<f32>;

    N_1 = N;
    V_1 = V;
    L_1 = L;
    lightCol_1 = lightCol;
    albedo_1 = albedo;
    rough_5 = rough_4;
    F0_3 = F0_2;
    let _e31 = V_1;
    let _e32 = L_1;
    H = normalize((_e31 + _e32));
    let _e36 = N_1;
    let _e37 = L_1;
    NdotL_2 = max(dot(_e36, _e37), 0f);
    let _e42 = N_1;
    let _e43 = V_1;
    NdotV_2 = max(dot(_e42, _e43), 0.001f);
    let _e48 = N_1;
    let _e49 = H;
    NdotH_2 = max(dot(_e48, _e49), 0f);
    let _e54 = H;
    let _e55 = V_1;
    HdotV = max(dot(_e54, _e55), 0f);
    let _e60 = NdotH_2;
    let _e61 = rough_5;
    let _e62 = D_GGX(_e60, _e61);
    D = _e62;
    let _e64 = NdotV_2;
    let _e65 = NdotL_2;
    let _e66 = rough_5;
    let _e67 = G_Smith(_e64, _e65, _e66);
    G = _e67;
    let _e69 = HdotV;
    let _e70 = F0_3;
    let _e71 = F_Schlick(_e69, _e70);
    F = _e71;
    let _e73 = D;
    let _e74 = G;
    let _e76 = F;
    let _e79 = NdotV_2;
    let _e81 = NdotL_2;
    spec = (((_e73 * _e74) * _e76) / vec3((((4f * _e79) * _e81) + 0.0001f)));
    let _e89 = F;
    kD = (vec3(1f) - _e89);
    let _e93 = kD;
    let _e94 = albedo_1;
    let _e99 = spec;
    let _e101 = lightCol_1;
    let _e103 = NdotL_2;
    return (((((_e93 * _e94) / vec3(3.1415927f)) + _e99) * _e101) * _e103);
}

fn acesToneMap(x_2: vec3<f32>) -> vec3<f32> {
    var x_3: vec3<f32>;
    var a_9: f32 = 2.51f;
    var b_6: f32 = 0.03f;
    var c_2: f32 = 2.43f;
    var d_7: f32 = 0.59f;
    var e_1: f32 = 0.14f;
    var m: vec3<f32>;

    x_3 = x_2;
    let _e29 = x_3;
    let _e30 = a_9;
    let _e31 = x_3;
    let _e33 = b_6;
    let _e37 = x_3;
    let _e38 = c_2;
    let _e39 = x_3;
    let _e41 = d_7;
    let _e45 = e_1;
    m = ((_e29 * ((_e30 * _e31) + vec3(_e33))) / ((_e37 * ((_e38 * _e39) + vec3(_e41))) + vec3(_e45)));
    let _e50 = m;
    let _e52 = m;
    m = (_e50 / (vec3(1f) + (max((_e52 - vec3(0.72f)), vec3(0f)) * 0.95f)));
    let _e64 = m;
    return clamp(_e64, vec3(0f), vec3(0.915f));
}

fn getLightRig(mode_2: i32) -> LightRig {
    var mode_3: i32;
    var lr: LightRig;

    mode_3 = mode_2;
    let _e20 = mode_3;
    if (_e20 == 1i) {
        {
            lr.keyDir = vec3<f32>(-0.57240796f, 0.66473186f, 0.48008406f);
            lr.keyCol = vec3(2.45f);
            lr.fillDir = vec3<f32>(0.8080883f, 0.45252943f, 0.37710786f);
            lr.fillCol = vec3(0.72f);
            lr.rimDir = vec3<f32>(0.1797844f, 0.47942504f, -0.8589699f);
            lr.rimCol = vec3(1.15f);
            lr.keyShadowK = 8f;
        }
    } else {
        let _e66 = mode_3;
        if (_e66 == 2i) {
            {
                lr.keyDir = vec3<f32>(-0.9405645f, 0.24014412f, 0.24014412f);
                lr.keyCol = vec3<f32>(3.15f, 2.88f, 2.55f);
                lr.fillDir = vec3<f32>(0.72097397f, 0.550744f, 0.42056814f);
                lr.fillCol = vec3<f32>(0.45f, 0.52f, 0.64f);
                lr.rimDir = vec3<f32>(0.45306858f, 0.28190935f, -0.84572804f);
                lr.rimCol = vec3<f32>(0.95f, 0.92f, 0.88f);
                lr.keyShadowK = 12f;
            }
        } else {
            let _e118 = mode_3;
            if (_e118 == 3i) {
                {
                    lr.keyDir = vec3<f32>(-0.22004402f, 0.46009204f, -0.8601721f);
                    lr.keyCol = vec3<f32>(3.3f, 3.05f, 2.72f);
                    lr.fillDir = vec3<f32>(0.65150017f, 0.5512694f, 0.5212001f);
                    lr.fillCol = vec3<f32>(0.48f, 0.54f, 0.66f);
                    lr.rimDir = vec3<f32>(0.58023214f, 0.38015208f, -0.7202882f);
                    lr.rimCol = vec3<f32>(1.55f, 1.48f, 1.38f);
                    lr.keyShadowK = 9f;
                }
            } else {
                {
                    lr.keyDir = vec3<f32>(-0.539821f, 0.6887372f, 0.4839775f);
                    lr.keyCol = vec3<f32>(2.6f, 2.46f, 2.28f);
                    lr.fillDir = vec3<f32>(0.80178374f, 0.45228827f, 0.3906126f);
                    lr.fillCol = vec3<f32>(0.62f, 0.72f, 0.88f);
                    lr.rimDir = vec3<f32>(0.24077171f, 0.48154342f, -0.84270096f);
                    lr.rimCol = vec3<f32>(1.22f, 1.18f, 1.12f);
                    lr.keyShadowK = 8.5f;
                }
            }
        }
    }
    let _e220 = lr;
    return _e220;
}

fn main_1() {
    var uvFrag: vec2<f32>;
    var ro_2: vec3<f32>;
    var ta: vec3<f32>;
    var camLens: f32;
    var sway: f32;
    var cw: vec3<f32>;
    var cu: vec3<f32>;
    var cv: vec3<f32>;
    var rd_2: vec3<f32>;
    var t_1: f32 = 0f;
    var tMax_2: f32 = 14f;
    var hit: bool = false;
    var i_6: i32 = 0i;
    var p_22: vec3<f32>;
    var d_8: f32;
    var local_6: f32;
    var pHit: vec3<f32>;
    var stripeUV: vec2<f32>;
    var fwStripe: vec2<f32>;
    var pixelFootprint: f32;
    var lr_1: LightRig;
    var beamOn: f32;
    var col_1: vec3<f32>;
    var p_23: vec3<f32>;
    var V_2: vec3<f32>;
    var dHero_1: f32;
    var isBench: bool;
    var headOrigin: vec3<f32>;
    var L_head: vec3<f32>;
    var headBeamSpot: f32;
    var local_7: vec3<f32>;
    var headLightCol: vec3<f32>;
    var N_2: vec3<f32> = vec3<f32>(0f, 1f, 0f);
    var benchGrain: f32;
    var local_8: vec3<f32>;
    var benchAlbedo: vec3<f32>;
    var benchRough: f32 = 0.56f;
    var benchF0_: vec3<f32> = vec3(0.035f);
    var radialDist: f32;
    var sweepFade: f32;
    var shKey: f32;
    var shRim: f32;
    var ao: f32;
    var direct: vec3<f32>;
    var shHead: f32;
    var R: vec3<f32>;
    var envDiff: vec3<f32>;
    var envSpec: vec3<f32>;
    var Fenv: vec3<f32>;
    var ambient: vec3<f32>;
    var farSky: vec3<f32>;
    var N_3: vec3<f32>;
    var topFace: f32;
    var isBevel: f32;
    var eDist_2: f32;
    var clipX_1: f32;
    var clipZ_1: f32;
    var dClip_1: f32;
    var stripeMask: f32;
    var approxTop_1: f32 = 0.265f;
    var b1_1: BeadHit;
    var b2_1: BeadHit;
    var bBest: BeadHit;
    var beadMask: f32;
    var shKey_1: f32;
    var shRim_1: f32;
    var ao_1: f32;
    var aggCoord: vec2<f32>;
    var vStone: vec3<f32>;
    var vFine_1: vec3<f32>;
    var stoneBody: f32;
    var fineBody: f32;
    var microGrain: f32;
    var bitumenCol: vec3<f32> = vec3<f32>(0.024f, 0.025f, 0.028f);
    var stoneDark: vec3<f32> = vec3<f32>(0.044f, 0.046f, 0.052f);
    var stoneMid: vec3<f32> = vec3<f32>(0.082f, 0.085f, 0.092f);
    var stoneWarm: vec3<f32> = vec3<f32>(0.118f, 0.108f, 0.098f);
    var stoneCol: vec3<f32>;
    var sawnBoost: f32;
    var asphaltAlbedo: vec3<f32>;
    var tackHalo: f32;
    var asphaltRough: f32;
    var asphaltF0_: vec3<f32> = vec3(0.038f);
    var paintNoise: f32;
    var scuff: f32;
    var yellowBase: vec3<f32> = vec3<f32>(0.82f, 0.54f, 0.032f);
    var yellowRich: vec3<f32> = vec3<f32>(0.88f, 0.6f, 0.048f);
    var yellowScuff: vec3<f32> = vec3<f32>(0.56f, 0.39f, 0.055f);
    var paintAlbedo: vec3<f32>;
    var edgeDark: f32;
    var paintRough: f32;
    var paintF0_: vec3<f32> = vec3(0.048f);
    var baseAlbedo: vec3<f32>;
    var baseRough: f32;
    var baseF0_: vec3<f32>;
    var baseCol_1: vec3<f32>;
    var shHead_1: f32;
    var matteAtten: f32;
    var backLit: f32;
    var R_1: vec3<f32>;
    var envDiff_1: vec3<f32>;
    var envSpec_1: vec3<f32>;
    var Fenv_1: vec3<f32>;
    var N_sph: vec3<f32>;
    var N_bead: vec3<f32>;
    var NdotV_b: f32;
    var glassF0_: vec3<f32> = vec3(0.068f);
    var F_glass: vec3<f32>;
    var glassRough: f32 = 0.045f;
    var centerFocus: f32;
    var tirRing: f32;
    var innerTint: vec3<f32>;
    var beadCol: vec3<f32> = vec3(0f);
    var keyThru: f32;
    var backGlow: f32;
    var local_9: f32;
    var R_b: vec3<f32>;
    var beadEff: f32;
    var dispTint: vec3<f32>;
    var retroKey: f32;
    var cosObs: f32;
    var retroHead: f32;
    var aperture: f32;
    var retroColor: vec3<f32>;
    var luma: f32;
    var retroIntensity: f32;
    var microCell: f32 = 0.0115f;
    var mGrid: vec2<f32>;
    var mId: vec2<f32>;
    var mLocal: vec2<f32>;
    var mRnd: vec3<f32>;
    var mOff: vec2<f32>;
    var mDist: f32;
    var mRad: f32;
    var aa: f32;
    var microDot: f32;
    var subPixelFade: f32;
    var overlayMask: f32;
    var cosObs_1: f32;
    var headRetro: f32;
    var keyGlint: f32;
    var sparklePeak: f32;
    var microFlare: f32;
    var local_10: vec3<f32>;
    var microCol: vec3<f32>;
    var unresolvedFactor: f32;
    var bulkRetro: f32;
    var local_11: vec3<f32>;
    var bulkCol: vec3<f32>;
    var lum: f32;
    var vig: f32;

    let _e18 = gl_FragCoord_1;
    let _e21 = u.res;
    let _e25 = u.res;
    uvFrag = ((_e18.xy - (0.5f * _e21.xy)) / vec2(_e25.y));
    let _e33 = u.time;
    sway = (sin((_e33 * 0.22f)) * 0.035f);
    let _e40 = u.cam_mode;
    if (_e40 == 1i) {
        {
            let _e44 = sway;
            ro_2 = vec3<f32>((0.32f + (_e44 * 0.4f)), 0.42f, 0.48f);
            ta = vec3<f32>(0.08f, 0.252f, 0.03f);
            camLens = 2.65f;
        }
    } else {
        {
            let _e57 = sway;
            ro_2 = vec3<f32>((1.38f + _e57), 1.16f, 1.66f);
            ta = vec3<f32>(0f, 0.13f, 0f);
            camLens = 2.1f;
        }
    }
    let _e67 = ta;
    let _e68 = ro_2;
    cw = normalize((_e67 - _e68));
    let _e72 = cw;
    cu = normalize(cross(_e72, vec3<f32>(0f, 1f, 0f)));
    let _e80 = cu;
    let _e81 = cw;
    cv = cross(_e80, _e81);
    let _e84 = uvFrag;
    let _e86 = cu;
    let _e88 = uvFrag;
    let _e90 = cv;
    let _e93 = camLens;
    let _e94 = cw;
    rd_2 = normalize((((_e84.x * _e86) + (_e88.y * _e90)) + (_e93 * _e94)));
    loop {
        let _e107 = i_6;
        if !((_e107 < 128i)) {
            break;
        }
        {
            let _e114 = ro_2;
            let _e115 = rd_2;
            let _e116 = t_1;
            p_22 = (_e114 + (_e115 * _e116));
            let _e120 = p_22;
            let _e121 = mapScene(_e120);
            d_8 = _e121;
            let _e123 = d_8;
            if (_e123 < 0.0005f) {
                {
                    hit = true;
                    break;
                }
            }
            let _e127 = t_1;
            let _e128 = d_8;
            t_1 = (_e127 + _e128);
            let _e130 = t_1;
            let _e131 = tMax_2;
            if (_e130 > _e131) {
                break;
            }
        }
        continuing {
            let _e111 = i_6;
            i_6 = (_e111 + 1i);
        }
    }
    let _e133 = ro_2;
    let _e134 = rd_2;
    let _e135 = hit;
    if _e135 {
        let _e136 = t_1;
        local_6 = _e136;
    } else {
        local_6 = 5f;
    }
    let _e139 = local_6;
    pHit = (_e133 + (_e134 * _e139));
    let _e143 = pHit;
    let _e145 = toStripeUV(_e143.xz);
    stripeUV = _e145;
    let _e147 = stripeUV;
    let _e148 = fwidth(_e147);
    fwStripe = _e148;
    let _e150 = fwStripe;
    pixelFootprint = max(length(_e150), 0.0002f);
    let _e155 = u.light_mode;
    let _e156 = getLightRig(_e155);
    lr_1 = _e156;
    let _e158 = u.open;
    beamOn = clamp(_e158, 0f, 1f);
    let _e164 = hit;
    if !(_e164) {
        {
            let _e166 = rd_2;
            let _e167 = u.light_mode;
            let _e168 = sampleStudioSky(_e166, _e167);
            col_1 = _e168;
        }
    } else {
        {
            let _e169 = pHit;
            p_23 = _e169;
            let _e171 = rd_2;
            V_2 = -(_e171);
            let _e174 = p_23;
            let _e175 = mapHero(_e174);
            dHero_1 = _e175;
            let _e177 = p_23;
            let _e179 = dHero_1;
            isBench = (_e177.y <= (_e179 + 0.001f));
            let _e184 = ro_2;
            let _e185 = cu;
            let _e189 = cv;
            headOrigin = ((_e184 + (_e185 * 0.045f)) - (_e189 * 0.025f));
            let _e194 = headOrigin;
            let _e195 = p_23;
            L_head = normalize((_e194 - _e195));
            let _e201 = L_head;
            let _e203 = cw;
            headBeamSpot = smoothstep(0.84f, 0.985f, dot(-(_e201), _e203));
            let _e207 = u.light_mode;
            if (_e207 == 1i) {
                local_7 = vec3(1.25f);
            } else {
                local_7 = vec3<f32>(1.35f, 1.28f, 1.14f);
            }
            let _e217 = local_7;
            headLightCol = _e217;
            let _e219 = isBench;
            if _e219 {
                {
                    let _e225 = p_23;
                    let _e229 = fbm2_((_e225.xz * 12f));
                    let _e232 = p_23;
                    let _e236 = valueNoise((_e232.xz * 64f));
                    benchGrain = ((_e229 * 0.018f) + ((_e236 - 0.5f) * 0.006f));
                    let _e243 = u.light_mode;
                    if (_e243 == 1i) {
                        let _e247 = benchGrain;
                        local_8 = vec3((0.145f + _e247));
                    } else {
                        let _e254 = benchGrain;
                        local_8 = (vec3<f32>(0.135f, 0.14f, 0.15f) + vec3(_e254));
                    }
                    let _e258 = local_8;
                    benchAlbedo = _e258;
                    let _e265 = p_23;
                    radialDist = length(_e265.xz);
                    let _e271 = radialDist;
                    sweepFade = smoothstep(2.6f, 8.5f, _e271);
                    let _e274 = p_23;
                    let _e275 = N_2;
                    let _e279 = lr_1;
                    let _e282 = lr_1;
                    let _e284 = calcSoftShadow((_e274 + (_e275 * 0.014f)), _e279.keyDir, 4.5f, _e282.keyShadowK);
                    shKey = _e284;
                    let _e286 = p_23;
                    let _e287 = N_2;
                    let _e291 = lr_1;
                    let _e295 = calcSoftShadow((_e286 + (_e287 * 0.014f)), _e291.rimDir, 4.5f, 6f);
                    shRim = _e295;
                    let _e297 = p_23;
                    let _e298 = N_2;
                    let _e299 = calcAO(_e297, _e298);
                    ao = _e299;
                    let _e301 = N_2;
                    let _e302 = V_2;
                    let _e303 = lr_1;
                    let _e305 = lr_1;
                    let _e307 = benchAlbedo;
                    let _e308 = benchRough;
                    let _e309 = benchF0_;
                    let _e310 = evalDirectPBR(_e301, _e302, _e303.keyDir, _e305.keyCol, _e307, _e308, _e309);
                    let _e311 = shKey;
                    direct = (_e310 * _e311);
                    let _e314 = direct;
                    let _e315 = N_2;
                    let _e316 = V_2;
                    let _e317 = lr_1;
                    let _e319 = lr_1;
                    let _e321 = benchAlbedo;
                    let _e322 = benchRough;
                    let _e323 = benchF0_;
                    let _e324 = evalDirectPBR(_e315, _e316, _e317.fillDir, _e319.fillCol, _e321, _e322, _e323);
                    direct = (_e314 + _e324);
                    let _e326 = direct;
                    let _e327 = N_2;
                    let _e328 = V_2;
                    let _e329 = lr_1;
                    let _e331 = lr_1;
                    let _e333 = benchAlbedo;
                    let _e334 = benchRough;
                    let _e335 = benchF0_;
                    let _e336 = evalDirectPBR(_e327, _e328, _e329.rimDir, _e331.rimCol, _e333, _e334, _e335);
                    let _e339 = shRim;
                    direct = (_e326 + (_e336 * (0.35f + (0.65f * _e339))));
                    let _e344 = beamOn;
                    if (_e344 > 0.001f) {
                        {
                            let _e347 = p_23;
                            let _e348 = N_2;
                            let _e352 = L_head;
                            let _e355 = calcSoftShadow((_e347 + (_e348 * 0.014f)), _e352, 4f, 7f);
                            shHead = _e355;
                            let _e357 = direct;
                            let _e358 = N_2;
                            let _e359 = V_2;
                            let _e360 = L_head;
                            let _e361 = headLightCol;
                            let _e364 = beamOn;
                            let _e366 = headBeamSpot;
                            let _e368 = benchAlbedo;
                            let _e369 = benchRough;
                            let _e370 = benchF0_;
                            let _e371 = evalDirectPBR(_e358, _e359, _e360, (((_e361 * 0.42f) * _e364) * _e366), _e368, _e369, _e370);
                            let _e372 = shHead;
                            direct = (_e357 + (_e371 * _e372));
                        }
                    }
                    let _e375 = V_2;
                    let _e377 = N_2;
                    R = reflect(-(_e375), _e377);
                    let _e380 = N_2;
                    let _e381 = u.light_mode;
                    let _e382 = sampleStudioSky(_e380, _e381);
                    envDiff = _e382;
                    let _e384 = R;
                    let _e385 = u.light_mode;
                    let _e386 = sampleStudioSky(_e384, _e385);
                    envSpec = _e386;
                    let _e388 = N_2;
                    let _e389 = V_2;
                    let _e393 = benchF0_;
                    let _e394 = F_Schlick(max(dot(_e388, _e389), 0f), _e393);
                    Fenv = _e394;
                    let _e397 = Fenv;
                    let _e400 = benchAlbedo;
                    let _e402 = envDiff;
                    let _e406 = ao;
                    let _e408 = Fenv;
                    let _e409 = envSpec;
                    let _e413 = ao;
                    ambient = ((((((vec3(1f) - _e397) * _e400) * _e402) * 0.62f) * _e406) + (((_e408 * _e409) * 0.35f) * _e413));
                    let _e417 = direct;
                    let _e418 = ambient;
                    col_1 = (_e417 + _e418);
                    let _e420 = rd_2;
                    let _e421 = u.light_mode;
                    let _e422 = sampleStudioSky(_e420, _e421);
                    farSky = _e422;
                    let _e424 = col_1;
                    let _e425 = farSky;
                    let _e426 = sweepFade;
                    col_1 = mix(_e424, _e425, vec3(_e426));
                }
            } else {
                {
                    let _e429 = p_23;
                    let _e430 = calcHeroNormal(_e429);
                    N_3 = _e430;
                    let _e434 = N_3;
                    let _e443 = p_23;
                    topFace = (smoothstep(0.45f, 0.85f, _e434.y) * smoothstep(0.19f, 0.22999999f, _e443.y));
                    let _e450 = N_3;
                    let _e455 = N_3;
                    let _e465 = p_23;
                    isBevel = ((smoothstep(0.15f, 0.55f, _e450.y) * smoothstep(0.88f, 0.48f, _e455.y)) * smoothstep(0.17999999f, 0.22999999f, _e465.y));
                    let _e470 = stripeUV;
                    let _e471 = stripeEdgeDist(_e470);
                    eDist_2 = _e471;
                    let _e473 = p_23;
                    clipX_1 = (abs(_e473.x) - 0.888f);
                    let _e483 = p_23;
                    clipZ_1 = (abs(_e483.z) - 0.588f);
                    let _e493 = clipX_1;
                    let _e494 = clipZ_1;
                    dClip_1 = max(_e493, _e494);
                    let _e500 = eDist_2;
                    let _e501 = dClip_1;
                    let _e510 = p_23;
                    stripeMask = (smoothstep(0.006f, -0.008f, max(_e500, _e501)) * smoothstep(0.234f, 0.248f, _e510.y));
                    let _e521 = p_23;
                    let _e522 = stripeUV;
                    let _e528 = approxTop_1;
                    let _e529 = evalBeadLayer(_e521, _e522, 0.034f, 0.0072f, 0.0108f, 0.86f, 1f, _e528);
                    b1_1 = _e529;
                    let _e531 = p_23;
                    let _e532 = stripeUV;
                    let _e538 = approxTop_1;
                    let _e539 = evalBeadLayer(_e531, _e532, 0.022f, 0.0044f, 0.0068f, 0.78f, 17.5f, _e538);
                    b2_1 = _e539;
                    let _e542 = b1_1;
                    let _e544 = b2_1;
                    if (_e542.dist < _e544.dist) {
                        {
                            let _e547 = b1_1;
                            bBest = _e547;
                        }
                    } else {
                        {
                            let _e548 = b2_1;
                            bBest = _e548;
                        }
                    }
                    let _e551 = bBest;
                    beadMask = smoothstep(0.0022f, 0.0002f, _e551.dist);
                    let _e555 = p_23;
                    let _e556 = N_3;
                    let _e560 = lr_1;
                    let _e563 = lr_1;
                    let _e565 = calcSoftShadow((_e555 + (_e556 * 0.014f)), _e560.keyDir, 3.5f, _e563.keyShadowK);
                    shKey_1 = _e565;
                    let _e567 = p_23;
                    let _e568 = N_3;
                    let _e572 = lr_1;
                    let _e576 = calcSoftShadow((_e567 + (_e568 * 0.014f)), _e572.rimDir, 3.5f, 7f);
                    shRim_1 = _e576;
                    let _e578 = p_23;
                    let _e579 = N_3;
                    let _e580 = calcAO(_e578, _e579);
                    ao_1 = _e580;
                    let _e582 = p_23;
                    let _e584 = p_23;
                    let _e587 = p_23;
                    let _e592 = p_23;
                    let _e594 = topFace;
                    aggCoord = mix((vec2<f32>((_e582.x + _e584.z), _e587.y) * 1.15f), _e592.xz, vec2(_e594));
                    let _e598 = aggCoord;
                    let _e601 = voronoi((_e598 * 15f));
                    vStone = _e601;
                    let _e603 = aggCoord;
                    let _e610 = voronoi(((_e603 * 38f) + vec2<f32>(3.1f, 7.9f)));
                    vFine_1 = _e610;
                    let _e614 = vStone;
                    stoneBody = smoothstep(0.035f, 0.14f, _e614.y);
                    let _e620 = vFine_1;
                    fineBody = smoothstep(0.04f, 0.16f, _e620.y);
                    let _e624 = aggCoord;
                    let _e627 = fbm2_((_e624 * 42f));
                    microGrain = _e627;
                    let _e649 = stoneDark;
                    let _e650 = stoneMid;
                    let _e653 = vStone;
                    stoneCol = mix(_e649, _e650, vec3(smoothstep(0.15f, 0.82f, _e653.z)));
                    let _e659 = stoneCol;
                    let _e660 = stoneWarm;
                    let _e663 = vStone;
                    stoneCol = mix(_e659, _e660, vec3(smoothstep(0.84f, 0.96f, _e663.z)));
                    let _e669 = topFace;
                    let _e673 = isBevel;
                    sawnBoost = (((1f - _e669) * 0.38f) + (_e673 * 0.25f));
                    let _e678 = stoneCol;
                    let _e680 = sawnBoost;
                    stoneCol = (_e678 * (1f + _e680));
                    let _e683 = bitumenCol;
                    let _e684 = stoneCol;
                    let _e685 = stoneBody;
                    asphaltAlbedo = mix(_e683, _e684, vec3((_e685 * 0.78f)));
                    let _e691 = asphaltAlbedo;
                    let _e692 = stoneMid;
                    let _e695 = fineBody;
                    let _e697 = stoneBody;
                    asphaltAlbedo = mix(_e691, (_e692 * 0.85f), vec3(((_e695 * (1f - _e697)) * 0.45f)));
                    let _e704 = asphaltAlbedo;
                    let _e707 = microGrain;
                    asphaltAlbedo = (_e704 * (0.86f + (0.28f * _e707)));
                    let _e711 = eDist_2;
                    let _e720 = topFace;
                    tackHalo = (exp(-(pow((max(_e711, 0f) / 0.035f), 2f))) * _e720);
                    let _e723 = asphaltAlbedo;
                    let _e726 = tackHalo;
                    asphaltAlbedo = (_e723 * (1f - (0.22f * _e726)));
                    let _e732 = stoneBody;
                    asphaltRough = mix(0.68f, 0.56f, _e732);
                    let _e735 = asphaltRough;
                    let _e738 = topFace;
                    let _e740 = stoneBody;
                    asphaltRough = mix(_e735, 0.44f, (((1f - _e738) * _e740) * 0.6f));
                    let _e748 = stripeUV;
                    let _e751 = fbm2_((_e748 * 26f));
                    paintNoise = _e751;
                    let _e755 = stripeUV;
                    let _e759 = stripeUV;
                    let _e764 = fbm2_(vec2<f32>((_e755.x * 14f), (_e759.y * 55f)));
                    scuff = smoothstep(0.65f, 0.88f, _e764);
                    let _e782 = yellowBase;
                    let _e783 = yellowRich;
                    let _e784 = paintNoise;
                    paintAlbedo = mix(_e782, _e783, vec3(_e784));
                    let _e788 = paintAlbedo;
                    let _e789 = yellowScuff;
                    let _e790 = scuff;
                    paintAlbedo = mix(_e788, _e789, vec3((_e790 * 0.22f)));
                    let _e798 = eDist_2;
                    edgeDark = smoothstep(-0.022f, 0.004f, _e798);
                    let _e801 = paintAlbedo;
                    let _e804 = edgeDark;
                    paintAlbedo = (_e801 * (1f - (0.16f * _e804)));
                    let _e810 = scuff;
                    let _e813 = paintNoise;
                    paintRough = mix(0.32f, 0.44f, ((_e810 * 0.5f) + (_e813 * 0.3f)));
                    let _e822 = asphaltAlbedo;
                    let _e823 = paintAlbedo;
                    let _e824 = stripeMask;
                    baseAlbedo = mix(_e822, _e823, vec3(_e824));
                    let _e828 = asphaltRough;
                    let _e829 = paintRough;
                    let _e830 = stripeMask;
                    baseRough = mix(_e828, _e829, _e830);
                    let _e833 = asphaltF0_;
                    let _e834 = paintF0_;
                    let _e835 = stripeMask;
                    baseF0_ = mix(_e833, _e834, vec3(_e835));
                    let _e839 = N_3;
                    let _e840 = V_2;
                    let _e841 = lr_1;
                    let _e843 = lr_1;
                    let _e845 = baseAlbedo;
                    let _e846 = baseRough;
                    let _e847 = baseF0_;
                    let _e848 = evalDirectPBR(_e839, _e840, _e841.keyDir, _e843.keyCol, _e845, _e846, _e847);
                    let _e849 = shKey_1;
                    baseCol_1 = (_e848 * _e849);
                    let _e852 = baseCol_1;
                    let _e853 = N_3;
                    let _e854 = V_2;
                    let _e855 = lr_1;
                    let _e857 = lr_1;
                    let _e859 = baseAlbedo;
                    let _e860 = baseRough;
                    let _e861 = baseF0_;
                    let _e862 = evalDirectPBR(_e853, _e854, _e855.fillDir, _e857.fillCol, _e859, _e860, _e861);
                    baseCol_1 = (_e852 + _e862);
                    let _e864 = baseCol_1;
                    let _e865 = N_3;
                    let _e866 = V_2;
                    let _e867 = lr_1;
                    let _e869 = lr_1;
                    let _e871 = baseAlbedo;
                    let _e872 = baseRough;
                    let _e873 = baseF0_;
                    let _e874 = evalDirectPBR(_e865, _e866, _e867.rimDir, _e869.rimCol, _e871, _e872, _e873);
                    let _e877 = shRim_1;
                    baseCol_1 = (_e864 + (_e874 * (0.25f + (0.75f * _e877))));
                    let _e882 = beamOn;
                    if (_e882 > 0.001f) {
                        {
                            let _e885 = p_23;
                            let _e886 = N_3;
                            let _e890 = L_head;
                            let _e893 = calcSoftShadow((_e885 + (_e886 * 0.014f)), _e890, 3f, 8f);
                            shHead_1 = _e893;
                            let _e897 = stripeMask;
                            matteAtten = mix(0.26f, 0.58f, _e897);
                            let _e900 = baseCol_1;
                            let _e901 = N_3;
                            let _e902 = V_2;
                            let _e903 = L_head;
                            let _e904 = headLightCol;
                            let _e905 = matteAtten;
                            let _e907 = beamOn;
                            let _e909 = headBeamSpot;
                            let _e911 = baseAlbedo;
                            let _e912 = baseRough;
                            let _e913 = baseF0_;
                            let _e914 = evalDirectPBR(_e901, _e902, _e903, (((_e904 * _e905) * _e907) * _e909), _e911, _e912, _e913);
                            let _e915 = shHead_1;
                            baseCol_1 = (_e900 + (_e914 * _e915));
                        }
                    }
                    let _e918 = u.light_mode;
                    let _e921 = stripeMask;
                    if ((_e918 == 3i) && (_e921 > 0.05f)) {
                        {
                            let _e925 = V_2;
                            let _e927 = lr_1;
                            let _e935 = N_3;
                            let _e936 = V_2;
                            backLit = (pow(max(dot(-(_e925), _e927.keyDir), 0f), 3f) * (1f - max(dot(_e935, _e936), 0f)));
                            let _e943 = baseCol_1;
                            let _e948 = backLit;
                            let _e950 = stripeMask;
                            baseCol_1 = (_e943 + (((vec3<f32>(0.75f, 0.46f, 0.04f) * _e948) * _e950) * 0.35f));
                        }
                    }
                    let _e955 = V_2;
                    let _e957 = N_3;
                    R_1 = reflect(-(_e955), _e957);
                    let _e960 = N_3;
                    let _e961 = u.light_mode;
                    let _e962 = sampleStudioSky(_e960, _e961);
                    envDiff_1 = _e962;
                    let _e964 = R_1;
                    let _e965 = u.light_mode;
                    let _e966 = sampleStudioSky(_e964, _e965);
                    envSpec_1 = _e966;
                    let _e968 = N_3;
                    let _e969 = V_2;
                    let _e973 = baseF0_;
                    let _e974 = F_Schlick(max(dot(_e968, _e969), 0f), _e973);
                    Fenv_1 = _e974;
                    let _e976 = baseCol_1;
                    let _e978 = Fenv_1;
                    let _e981 = baseAlbedo;
                    let _e983 = envDiff_1;
                    let _e987 = ao_1;
                    baseCol_1 = (_e976 + (((((vec3(1f) - _e978) * _e981) * _e983) * 0.55f) * _e987));
                    let _e990 = baseCol_1;
                    let _e991 = Fenv_1;
                    let _e992 = envSpec_1;
                    let _e996 = stripeMask;
                    let _e1000 = baseRough;
                    let _e1005 = ao_1;
                    baseCol_1 = (_e990 + ((((_e991 * _e992) * mix(0.18f, 0.45f, _e996)) * (1f - (_e1000 * 0.6f))) * _e1005));
                    let _e1008 = beadMask;
                    if (_e1008 > 0.001f) {
                        {
                            let _e1011 = p_23;
                            let _e1012 = bBest;
                            N_sph = normalize((_e1011 - _e1012.center));
                            let _e1017 = N_3;
                            let _e1018 = N_sph;
                            N_bead = normalize(mix(_e1017, _e1018, vec3(0.88f)));
                            let _e1024 = N_bead;
                            let _e1025 = V_2;
                            NdotV_b = max(dot(_e1024, _e1025), 0.001f);
                            let _e1033 = NdotV_b;
                            let _e1034 = glassF0_;
                            let _e1035 = F_Schlick(_e1033, _e1034);
                            F_glass = _e1035;
                            let _e1039 = NdotV_b;
                            centerFocus = pow(_e1039, 1.45f);
                            let _e1045 = NdotV_b;
                            tirRing = smoothstep(0.12f, 0.46f, _e1045);
                            let _e1056 = centerFocus;
                            innerTint = mix(vec3<f32>(0.22f, 0.14f, 0.02f), vec3<f32>(0.95f, 0.66f, 0.06f), vec3(_e1056));
                            let _e1064 = innerTint;
                            let _e1065 = stripeMask;
                            innerTint = mix(vec3<f32>(0.07f, 0.075f, 0.085f), _e1064, vec3(_e1065));
                            let _e1071 = N_bead;
                            let _e1072 = lr_1;
                            keyThru = ((max(dot(_e1071, _e1072.keyDir), 0f) * 0.7f) + 0.3f);
                            let _e1082 = beadCol;
                            let _e1083 = innerTint;
                            let _e1084 = lr_1;
                            let _e1086 = keyThru;
                            let _e1088 = shKey_1;
                            let _e1092 = lr_1;
                            let _e1097 = envDiff_1;
                            let _e1102 = tirRing;
                            beadCol = (_e1082 + ((_e1083 * (((((_e1084.keyCol * _e1086) * _e1088) * 0.42f) + (_e1092.fillCol * 0.22f)) + (_e1097 * 0.45f))) * _e1102));
                            let _e1105 = beadCol;
                            let _e1106 = N_bead;
                            let _e1107 = V_2;
                            let _e1108 = lr_1;
                            let _e1110 = lr_1;
                            let _e1116 = glassRough;
                            let _e1117 = glassF0_;
                            let _e1118 = evalDirectPBR(_e1106, _e1107, _e1108.keyDir, (_e1110.keyCol * 1.15f), vec3(0f), _e1116, _e1117);
                            let _e1119 = shKey_1;
                            beadCol = (_e1105 + (_e1118 * _e1119));
                            let _e1122 = beadCol;
                            let _e1123 = N_bead;
                            let _e1124 = V_2;
                            let _e1125 = lr_1;
                            let _e1127 = lr_1;
                            let _e1131 = glassRough;
                            let _e1132 = glassF0_;
                            let _e1133 = evalDirectPBR(_e1123, _e1124, _e1125.fillDir, _e1127.fillCol, vec3(0f), _e1131, _e1132);
                            beadCol = (_e1122 + _e1133);
                            let _e1135 = beadCol;
                            let _e1136 = N_bead;
                            let _e1137 = V_2;
                            let _e1138 = lr_1;
                            let _e1140 = lr_1;
                            let _e1146 = glassRough;
                            let _e1147 = glassF0_;
                            let _e1148 = evalDirectPBR(_e1136, _e1137, _e1138.rimDir, (_e1140.rimCol * 1.25f), vec3(0f), _e1146, _e1147);
                            let _e1151 = shRim_1;
                            beadCol = (_e1135 + (_e1148 * (0.3f + (0.7f * _e1151))));
                            let _e1156 = V_2;
                            let _e1158 = lr_1;
                            let _e1168 = NdotV_b;
                            backGlow = (pow(max(dot(-(_e1156), _e1158.keyDir), 0f), 4f) * (0.4f + (0.6f * (1f - _e1168))));
                            let _e1174 = beadCol;
                            let _e1183 = stripeMask;
                            let _e1186 = backGlow;
                            let _e1188 = u.light_mode;
                            if (_e1188 == 3i) {
                                local_9 = 1.45f;
                            } else {
                                local_9 = 0.25f;
                            }
                            let _e1194 = local_9;
                            beadCol = (_e1174 + ((mix(vec3<f32>(0.55f, 0.58f, 0.65f), vec3<f32>(1f, 0.74f, 0.18f), vec3(_e1183)) * _e1186) * _e1194));
                            let _e1197 = V_2;
                            let _e1199 = N_bead;
                            R_b = reflect(-(_e1197), _e1199);
                            let _e1202 = beadCol;
                            let _e1203 = F_glass;
                            let _e1204 = R_b;
                            let _e1205 = u.light_mode;
                            let _e1206 = sampleStudioSky(_e1204, _e1205);
                            beadCol = (_e1202 + ((_e1203 * _e1206) * 1.15f));
                            let _e1213 = bBest;
                            beadEff = (0.55f + (0.75f * fract((_e1213.id * 17.31f))));
                            let _e1223 = bBest;
                            let _e1232 = bBest;
                            let _e1243 = bBest;
                            dispTint = vec3<f32>((0.96f + (0.08f * sin((_e1223.id * 41f)))), (0.98f + (0.04f * sin(((_e1232.id * 41f) + 2.1f)))), (0.92f + (0.1f * sin(((_e1243.id * 41f) + 4.2f)))));
                            let _e1254 = V_2;
                            let _e1255 = lr_1;
                            let _e1262 = shKey_1;
                            retroKey = (pow(max(dot(_e1254, _e1255.keyDir), 0f), 18f) * _e1262);
                            let _e1265 = V_2;
                            let _e1266 = L_head;
                            cosObs = max(dot(_e1265, _e1266), 0f);
                            let _e1271 = cosObs;
                            let _e1274 = beamOn;
                            let _e1276 = headBeamSpot;
                            retroHead = ((pow(_e1271, 36f) * _e1274) * _e1276);
                            let _e1279 = NdotV_b;
                            aperture = pow(_e1279, 1.85f);
                            let _e1295 = NdotV_b;
                            let _e1300 = stripeMask;
                            let _e1303 = dispTint;
                            retroColor = (mix(vec3<f32>(0.88f, 0.9f, 0.96f), mix(vec3<f32>(1.05f, 0.74f, 0.12f), vec3<f32>(1.22f, 1.06f, 0.72f), vec3(pow(_e1295, 2.5f))), vec3(_e1300)) * _e1303);
                            let _e1306 = u.light_mode;
                            if (_e1306 == 1i) {
                                {
                                    let _e1309 = retroColor;
                                    luma = dot(_e1309, vec3<f32>(0.299f, 0.587f, 0.114f));
                                    let _e1316 = luma;
                                    retroColor = vec3(_e1316);
                                }
                            }
                            let _e1318 = retroKey;
                            let _e1321 = retroHead;
                            let _e1325 = aperture;
                            let _e1327 = beadEff;
                            retroIntensity = ((((_e1318 * 0.55f) + (_e1321 * 5.8f)) * _e1325) * _e1327);
                            let _e1330 = beadCol;
                            let _e1331 = retroColor;
                            let _e1332 = retroIntensity;
                            beadCol = (_e1330 + (_e1331 * _e1332));
                            let _e1335 = baseCol_1;
                            let _e1336 = beadCol;
                            let _e1337 = beadMask;
                            baseCol_1 = mix(_e1335, _e1336, vec3(_e1337));
                        }
                    }
                    let _e1340 = stripeMask;
                    if (_e1340 > 0.02f) {
                        {
                            let _e1345 = stripeUV;
                            let _e1346 = microCell;
                            mGrid = (_e1345 / vec2(_e1346));
                            let _e1350 = mGrid;
                            mId = floor(_e1350);
                            let _e1353 = mGrid;
                            mLocal = (fract(_e1353) - vec2(0.5f));
                            let _e1359 = mId;
                            let _e1364 = hash32_((_e1359 + vec2<f32>(91.3f, 47.7f)));
                            mRnd = _e1364;
                            let _e1366 = mRnd;
                            mOff = ((_e1366.xy - vec2(0.5f)) * 0.58f);
                            let _e1374 = mLocal;
                            let _e1375 = mOff;
                            mDist = length((_e1374 - _e1375));
                            let _e1381 = mRnd;
                            mRad = mix(0.18f, 0.34f, _e1381.z);
                            let _e1385 = pixelFootprint;
                            let _e1386 = microCell;
                            aa = clamp((_e1385 / _e1386), 0.06f, 0.55f);
                            let _e1393 = mRad;
                            let _e1394 = aa;
                            let _e1396 = mRad;
                            let _e1397 = aa;
                            let _e1399 = mDist;
                            microDot = (1f - smoothstep((_e1393 - _e1394), (_e1396 + _e1397), _e1399));
                            let _e1403 = microCell;
                            let _e1404 = pixelFootprint;
                            let _e1407 = microCell;
                            subPixelFade = clamp((_e1403 / ((_e1404 * 1.15f) + _e1407)), 0.18f, 1f);
                            let _e1414 = stripeMask;
                            let _e1416 = beadMask;
                            overlayMask = (_e1414 * (1f - (_e1416 * 0.75f)));
                            let _e1422 = V_2;
                            let _e1423 = L_head;
                            cosObs_1 = max(dot(_e1422, _e1423), 0f);
                            let _e1428 = cosObs_1;
                            let _e1431 = beamOn;
                            let _e1433 = headBeamSpot;
                            headRetro = ((pow(_e1428, 32f) * _e1431) * _e1433);
                            let _e1436 = lr_1;
                            let _e1439 = N_3;
                            let _e1441 = V_2;
                            let _e1447 = shKey_1;
                            keyGlint = (pow(max(dot(reflect(-(_e1436.keyDir), _e1439), _e1441), 0f), 42f) * _e1447);
                            let _e1452 = mRnd;
                            let _e1456 = V_2;
                            let _e1458 = mRnd;
                            sparklePeak = smoothstep(0.28f, 0.96f, fract(((_e1452.z * 23.7f) + (dot(_e1456.xz, _e1458.xy) * 1.8f))));
                            let _e1467 = keyGlint;
                            let _e1470 = headRetro;
                            let _e1473 = sparklePeak;
                            let _e1478 = microDot;
                            let _e1480 = subPixelFade;
                            microFlare = ((((_e1467 * 0.95f) + (_e1470 * (1.65f + (3.85f * _e1473)))) * _e1478) * _e1480);
                            let _e1483 = u.light_mode;
                            if (_e1483 == 1i) {
                                local_10 = vec3(1f);
                            } else {
                                let _e1496 = sparklePeak;
                                local_10 = mix(vec3<f32>(1.05f, 0.78f, 0.18f), vec3<f32>(1.18f, 1.06f, 0.78f), vec3(_e1496));
                            }
                            let _e1500 = local_10;
                            microCol = _e1500;
                            let _e1504 = pixelFootprint;
                            unresolvedFactor = smoothstep(0.0018f, 0.0075f, _e1504);
                            let _e1507 = headRetro;
                            let _e1510 = paintNoise;
                            let _e1514 = unresolvedFactor;
                            let _e1517 = beadMask;
                            bulkRetro = (((_e1507 * (0.85f + (0.45f * _e1510))) * _e1514) * (1f - (_e1517 * 0.5f)));
                            let _e1523 = u.light_mode;
                            if (_e1523 == 1i) {
                                local_11 = vec3(0.95f);
                            } else {
                                local_11 = vec3<f32>(1.02f, 0.76f, 0.16f);
                            }
                            let _e1533 = local_11;
                            bulkCol = _e1533;
                            let _e1535 = baseCol_1;
                            let _e1536 = microCol;
                            let _e1537 = microFlare;
                            let _e1539 = bulkCol;
                            let _e1540 = bulkRetro;
                            let _e1543 = overlayMask;
                            let _e1545 = N_3;
                            let _e1546 = V_2;
                            baseCol_1 = (_e1535 + ((((_e1536 * _e1537) + (_e1539 * _e1540)) * _e1543) * max(dot(_e1545, _e1546), 0.15f)));
                        }
                    }
                    let _e1552 = u.light_mode;
                    if (_e1552 == 1i) {
                        {
                            let _e1555 = baseCol_1;
                            lum = dot(_e1555, vec3<f32>(0.299f, 0.587f, 0.114f));
                            let _e1562 = lum;
                            baseCol_1 = vec3(_e1562);
                        }
                    }
                    let _e1564 = baseCol_1;
                    col_1 = _e1564;
                }
            }
        }
    }
    let _e1565 = col_1;
    col_1 = (_e1565 * 1.05f);
    let _e1568 = col_1;
    let _e1569 = acesToneMap(_e1568);
    col_1 = _e1569;
    let _e1570 = col_1;
    col_1 = max(_e1570, vec3(0.0032f));
    let _e1574 = col_1;
    col_1 = pow(_e1574, vec3(0.45454544f));
    let _e1582 = uvFrag;
    let _e1583 = uvFrag;
    vig = (1f - (0.12f * dot(_e1582, _e1583)));
    let _e1588 = col_1;
    let _e1589 = vig;
    col_1 = (_e1588 * clamp(_e1589, 0.85f, 1f));
    let _e1594 = col_1;
    fragColor = vec4<f32>(_e1594.x, _e1594.y, _e1594.z, 1f);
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
