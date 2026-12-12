// Ported from urban/lib/09_weathered_terracotta_stucco_wash.glsl via the naga GLSL frontend (v31) and
// adapted to the tools/wgsl harness Uniforms block: y flipped for WebGPU,
// strict grayscale forced in light_mode==1. Provenance in credit.md.


struct FragmentOutput {
    @location(0) fragColor: vec4<f32>,
}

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
    let _e14 = p_1;
    p_1 = fract((_e14 * 0.1031f));
    let _e18 = p_1;
    let _e19 = p_1;
    p_1 = (_e18 * (_e19 + 33.33f));
    let _e23 = p_1;
    let _e24 = p_1;
    let _e25 = p_1;
    p_1 = (_e23 * (_e24 + _e25));
    let _e28 = p_1;
    return fract(_e28);
}

fn hash12_(p_2: vec2<f32>) -> f32 {
    var p_3: vec2<f32>;
    var p3_: vec3<f32>;

    p_3 = p_2;
    let _e14 = p_3;
    p3_ = fract((vec3<f32>(_e14.xyx) * 0.1031f));
    let _e21 = p3_;
    let _e22 = p3_;
    let _e23 = p3_;
    p3_ = (_e21 + vec3(dot(_e22, (_e23.yzx + vec3(33.33f)))));
    let _e31 = p3_;
    let _e33 = p3_;
    let _e36 = p3_;
    return fract(((_e31.x + _e33.y) * _e36.z));
}

fn hash22_(p_4: vec2<f32>) -> vec2<f32> {
    var p_5: vec2<f32>;
    var p3_1: vec3<f32>;

    p_5 = p_4;
    let _e14 = p_5;
    p3_1 = fract((vec3<f32>(_e14.xyx) * vec3<f32>(0.1031f, 0.103f, 0.0973f)));
    let _e24 = p3_1;
    let _e25 = p3_1;
    let _e26 = p3_1;
    p3_1 = (_e24 + vec3(dot(_e25, (_e26.yzx + vec3(33.33f)))));
    let _e34 = p3_1;
    let _e36 = p3_1;
    let _e39 = p3_1;
    return fract(((_e34.xx + _e36.yz) * _e39.zy));
}

fn hash13_(p3_2: vec3<f32>) -> f32 {
    var p3_3: vec3<f32>;

    p3_3 = p3_2;
    let _e14 = p3_3;
    p3_3 = fract((_e14 * 0.1031f));
    let _e18 = p3_3;
    let _e19 = p3_3;
    let _e20 = p3_3;
    p3_3 = (_e18 + vec3(dot(_e19, (_e20.zyx + vec3(31.32f)))));
    let _e28 = p3_3;
    let _e30 = p3_3;
    let _e33 = p3_3;
    return fract(((_e28.x + _e30.y) * _e33.z));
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
    let _e14 = p_7;
    i = floor(_e14);
    let _e17 = p_7;
    f = fract(_e17);
    let _e20 = f;
    let _e21 = f;
    let _e25 = f;
    u = ((_e20 * _e21) * (vec2(3f) - (2f * _e25)));
    let _e31 = i;
    let _e32 = hash12_(_e31);
    a = _e32;
    let _e34 = i;
    let _e39 = hash12_((_e34 + vec2<f32>(1f, 0f)));
    b = _e39;
    let _e41 = i;
    let _e46 = hash12_((_e41 + vec2<f32>(0f, 1f)));
    c = _e46;
    let _e48 = i;
    let _e53 = hash12_((_e48 + vec2<f32>(1f, 1f)));
    d = _e53;
    let _e55 = a;
    let _e56 = b;
    let _e57 = u;
    let _e60 = c;
    let _e61 = d;
    let _e62 = u;
    let _e65 = u;
    return mix(mix(_e55, _e56, _e57.x), mix(_e60, _e61, _e62.x), _e65.y);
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
    let _e14 = p_9;
    i_1 = floor(_e14);
    let _e17 = p_9;
    f_1 = fract(_e17);
    let _e20 = f_1;
    let _e21 = f_1;
    let _e25 = f_1;
    u_1 = ((_e20 * _e21) * (vec3(3f) - (2f * _e25)));
    let _e31 = i_1;
    let _e37 = hash13_((_e31 + vec3<f32>(0f, 0f, 0f)));
    n000_ = _e37;
    let _e39 = i_1;
    let _e45 = hash13_((_e39 + vec3<f32>(1f, 0f, 0f)));
    n100_ = _e45;
    let _e47 = i_1;
    let _e53 = hash13_((_e47 + vec3<f32>(0f, 1f, 0f)));
    n010_ = _e53;
    let _e55 = i_1;
    let _e61 = hash13_((_e55 + vec3<f32>(1f, 1f, 0f)));
    n110_ = _e61;
    let _e63 = i_1;
    let _e69 = hash13_((_e63 + vec3<f32>(0f, 0f, 1f)));
    n001_ = _e69;
    let _e71 = i_1;
    let _e77 = hash13_((_e71 + vec3<f32>(1f, 0f, 1f)));
    n101_ = _e77;
    let _e79 = i_1;
    let _e85 = hash13_((_e79 + vec3<f32>(0f, 1f, 1f)));
    n011_ = _e85;
    let _e87 = i_1;
    let _e93 = hash13_((_e87 + vec3<f32>(1f, 1f, 1f)));
    n111_ = _e93;
    let _e95 = n000_;
    let _e96 = n100_;
    let _e97 = u_1;
    nx00_ = mix(_e95, _e96, _e97.x);
    let _e101 = n010_;
    let _e102 = n110_;
    let _e103 = u_1;
    nx10_ = mix(_e101, _e102, _e103.x);
    let _e107 = n001_;
    let _e108 = n101_;
    let _e109 = u_1;
    nx01_ = mix(_e107, _e108, _e109.x);
    let _e113 = n011_;
    let _e114 = n111_;
    let _e115 = u_1;
    nx11_ = mix(_e113, _e114, _e115.x);
    let _e119 = nx00_;
    let _e120 = nx10_;
    let _e121 = u_1;
    nxy0_ = mix(_e119, _e120, _e121.y);
    let _e125 = nx01_;
    let _e126 = nx11_;
    let _e127 = u_1;
    nxy1_ = mix(_e125, _e126, _e127.y);
    let _e131 = nxy0_;
    let _e132 = nxy1_;
    let _e133 = u_1;
    return mix(_e131, _e132, _e133.z);
}

fn fbm2_(p_10: vec2<f32>) -> f32 {
    var p_11: vec2<f32>;
    var s: f32 = 0f;
    var a_1: f32 = 0.5f;
    var m: mat2x2<f32> = mat2x2<f32>(vec2<f32>(0.8f, -0.6f), vec2<f32>(0.6f, 0.8f));
    var i_2: i32 = 0i;

    p_11 = p_10;
    loop {
        let _e29 = i_2;
        if !((_e29 < 5i)) {
            break;
        }
        {
            let _e36 = s;
            let _e37 = a_1;
            let _e38 = p_11;
            let _e39 = vnoise2_(_e38);
            s = (_e36 + (_e37 * _e39));
            let _e42 = m;
            let _e43 = p_11;
            p_11 = (((_e42 * _e43) * 2.04f) + vec2<f32>(17.1f, 31.7f));
            let _e51 = a_1;
            a_1 = (_e51 * 0.5f);
        }
        continuing {
            let _e33 = i_2;
            i_2 = (_e33 + 1i);
        }
    }
    let _e54 = s;
    return _e54;
}

fn fbm3_(p_12: vec3<f32>) -> f32 {
    var p_13: vec3<f32>;
    var s_1: f32 = 0f;
    var a_2: f32 = 0.5f;
    var i_3: i32 = 0i;

    p_13 = p_12;
    loop {
        let _e20 = i_3;
        if !((_e20 < 4i)) {
            break;
        }
        {
            let _e27 = s_1;
            let _e28 = a_2;
            let _e29 = p_13;
            let _e30 = vnoise3_(_e29);
            s_1 = (_e27 + (_e28 * _e30));
            let _e33 = p_13;
            p_13 = ((_e33 * 2.03f) + vec3<f32>(13.7f, 29.3f, 41.1f));
            let _e41 = a_2;
            a_2 = (_e41 * 0.5f);
        }
        continuing {
            let _e24 = i_3;
            i_3 = (_e24 + 1i);
        }
    }
    let _e44 = s_1;
    return _e44;
}

fn sdRoundBox(p_14: vec3<f32>, b_1: vec3<f32>, r: f32) -> f32 {
    var p_15: vec3<f32>;
    var b_2: vec3<f32>;
    var r_1: f32;
    var q: vec3<f32>;

    p_15 = p_14;
    b_2 = b_1;
    r_1 = r;
    let _e18 = p_15;
    let _e20 = b_2;
    let _e22 = r_1;
    q = ((abs(_e18) - _e20) + vec3(_e22));
    let _e26 = q;
    let _e31 = q;
    let _e33 = q;
    let _e35 = q;
    let _e42 = r_1;
    return ((length(max(_e26, vec3(0f))) + min(max(_e31.x, max(_e33.y, _e35.z)), 0f)) - _e42);
}

fn smin(a_3: f32, b_3: f32, k: f32) -> f32 {
    var a_4: f32;
    var b_4: f32;
    var k_1: f32;
    var h: f32;

    a_4 = a_3;
    b_4 = b_3;
    k_1 = k;
    let _e20 = b_4;
    let _e21 = a_4;
    let _e24 = k_1;
    h = clamp((0.5f + ((0.5f * (_e20 - _e21)) / _e24)), 0f, 1f);
    let _e31 = b_4;
    let _e32 = a_4;
    let _e33 = h;
    let _e35 = k_1;
    let _e36 = h;
    let _e39 = h;
    return (mix(_e31, _e32, _e33) - ((_e35 * _e36) * (1f - _e39)));
}

fn trowelPattern(uv: vec2<f32>) -> vec4<f32> {
    var uv_1: vec2<f32>;
    var g: vec2<f32>;
    var id: vec2<f32>;
    var f_2: vec2<f32>;
    var totalH: f32 = 0f;
    var maxRidge: f32 = 0f;
    var burnish: f32 = 0f;
    var passTint: f32 = 0.5f;
    var bestOrder: f32 = -1f;
    var j: i32 = -1i;
    var i_4: i32;
    var cell: vec2<f32>;
    var rnd: vec2<f32>;
    var rnd3_: f32;
    var rnd4_: f32;
    var center: vec2<f32>;
    var d_1: vec2<f32>;
    var dist: f32;
    var baseAng: f32;
    var ang: f32;
    var da: f32;
    var arcSpan: f32;
    var angMask: f32;
    var R: f32;
    var inside: f32;
    var rimDelta: f32;
    var ridge: f32;
    var lipStep: f32;
    var drag: f32;
    var striation: f32;
    var order: f32;
    var coverage: f32;
    var hContrib: f32;

    uv_1 = uv;
    let _e14 = uv_1;
    g = (_e14 * 2.75f);
    let _e18 = g;
    id = floor(_e18);
    let _e21 = g;
    f_2 = fract(_e21);
    loop {
        let _e38 = j;
        if !((_e38 <= 1i)) {
            break;
        }
        {
            i_4 = -1i;
            loop {
                let _e48 = i_4;
                if !((_e48 <= 1i)) {
                    break;
                }
                {
                    let _e55 = id;
                    let _e56 = i_4;
                    let _e58 = j;
                    cell = (_e55 + vec2<f32>(f32(_e56), f32(_e58)));
                    let _e63 = cell;
                    let _e64 = hash22_(_e63);
                    rnd = _e64;
                    let _e66 = cell;
                    let _e70 = hash12_((_e66 + vec2(19.37f)));
                    rnd3_ = _e70;
                    let _e72 = cell;
                    let _e76 = hash12_((_e72 + vec2(53.11f)));
                    rnd4_ = _e76;
                    let _e78 = i_4;
                    let _e80 = j;
                    let _e87 = rnd;
                    center = ((vec2<f32>(f32(_e78), f32(_e80)) + vec2(0.18f)) + (0.64f * _e87));
                    let _e91 = f_2;
                    let _e92 = center;
                    d_1 = (_e91 - _e92);
                    let _e95 = d_1;
                    dist = length(_e95);
                    let _e98 = rnd3_;
                    baseAng = (((_e98 - 0.5f) * 2.4f) + 0.35f);
                    let _e106 = d_1;
                    let _e108 = d_1;
                    ang = atan2(_e106.y, _e108.x);
                    let _e112 = ang;
                    let _e113 = baseAng;
                    let _e116 = ang;
                    let _e117 = baseAng;
                    da = atan2(sin((_e112 - _e113)), cos((_e116 - _e117)));
                    let _e124 = rnd4_;
                    arcSpan = (1.05f + (0.45f * _e124));
                    let _e128 = arcSpan;
                    let _e129 = arcSpan;
                    let _e132 = da;
                    angMask = smoothstep(_e128, (_e129 - 0.42f), abs(_e132));
                    let _e138 = rnd4_;
                    R = (0.52f + (0.38f * _e138));
                    let _e142 = R;
                    let _e145 = R;
                    let _e148 = dist;
                    inside = smoothstep((_e142 + 0.04f), (_e145 - 0.08f), _e148);
                    let _e151 = dist;
                    let _e152 = R;
                    rimDelta = (_e151 - _e152);
                    let _e155 = rimDelta;
                    let _e164 = angMask;
                    ridge = (exp(-(pow(((_e155 + 0.015f) * 16f), 2f))) * _e164);
                    let _e170 = rimDelta;
                    let _e176 = rimDelta;
                    let _e179 = angMask;
                    lipStep = ((smoothstep(0.055f, -0.025f, _e170) * smoothstep(-0.22f, -0.01f, _e176)) * _e179);
                    let _e182 = dist;
                    let _e185 = rnd3_;
                    let _e189 = uv_1;
                    let _e192 = vnoise2_((_e189 * 18f));
                    drag = ((sin((((_e182 * 72f) + (_e185 * 12f)) + (_e192 * 1.4f))) * 0.5f) + 0.5f);
                    let _e202 = drag;
                    let _e203 = inside;
                    let _e205 = angMask;
                    let _e208 = R;
                    let _e209 = dist;
                    striation = (((_e202 * _e203) * _e205) * smoothstep(0.15f, _e208, _e209));
                    let _e213 = rnd3_;
                    let _e215 = j;
                    order = (_e213 + (0.15f * f32(_e215)));
                    let _e220 = inside;
                    let _e221 = angMask;
                    coverage = (_e220 * _e221);
                    let _e224 = coverage;
                    let _e227 = order;
                    let _e228 = bestOrder;
                    if ((_e224 > 0.05f) && (_e227 > _e228)) {
                        {
                            let _e231 = order;
                            bestOrder = _e231;
                            let _e232 = rnd4_;
                            passTint = _e232;
                        }
                    }
                    let _e233 = lipStep;
                    let _e236 = ridge;
                    let _e240 = inside;
                    let _e241 = angMask;
                    let _e246 = striation;
                    hContrib = ((((_e233 * 0.45f) + (_e236 * 0.85f)) - ((_e240 * _e241) * 0.18f)) + (_e246 * 0.14f));
                    let _e251 = totalH;
                    let _e252 = hContrib;
                    let _e253 = coverage;
                    let _e256 = ridge;
                    totalH = mix(_e251, _e252, clamp(((_e253 * 0.72f) + (_e256 * 0.55f)), 0f, 1f));
                    let _e264 = maxRidge;
                    let _e265 = ridge;
                    maxRidge = max(_e264, _e265);
                    let _e267 = burnish;
                    let _e268 = inside;
                    let _e269 = angMask;
                    let _e273 = ridge;
                    let _e279 = drag;
                    burnish = max(_e267, ((((_e268 * _e269) * 0.65f) + (_e273 * 0.5f)) * (0.6f + (0.4f * _e279))));
                }
                continuing {
                    let _e52 = i_4;
                    i_4 = (_e52 + 1i);
                }
            }
        }
        continuing {
            let _e42 = j;
            j = (_e42 + 1i);
        }
    }
    let _e284 = totalH;
    let _e285 = maxRidge;
    let _e289 = burnish;
    let _e293 = passTint;
    return vec4<f32>(_e284, clamp(_e285, 0f, 1f), clamp(_e289, 0f, 1f), _e293);
}

fn wallFaceUV(p_16: vec3<f32>) -> vec2<f32> {
    var p_17: vec3<f32>;
    var ap: vec3<f32>;
    var local: f32;

    p_17 = p_16;
    let _e14 = p_17;
    ap = abs(_e14);
    let _e17 = ap;
    let _e21 = ap;
    if ((_e17.x > 0.7f) && (_e21.z < 0.25f)) {
        {
            let _e26 = p_17;
            let _e28 = p_17;
            let _e34 = p_17;
            return vec2<f32>(((_e26.z * sign(_e28.x)) + 1.35f), _e34.y);
        }
    }
    let _e37 = p_17;
    let _e39 = p_17;
    if (_e39.z >= 0f) {
        local = 1f;
    } else {
        local = -1f;
    }
    let _e47 = local;
    let _e49 = p_17;
    return vec2<f32>((_e37.x * _e47), _e49.y);
}

fn dripStreaks(p_18: vec3<f32>, weather: f32) -> vec2<f32> {
    var p_19: vec3<f32>;
    var weather_1: f32;
    var uv_2: vec2<f32>;
    var distFromSill: f32;
    var meander: f32;
    var xw: f32;
    var col1_: f32;
    var col2_: f32;
    var col3_: f32;
    var jointRunoff: f32;
    var edgeRunoff: f32;
    var streakStrength: f32;
    var reach: f32;
    var verticalFade: f32;
    var sillBand: f32;
    var breakup: f32;
    var stain: f32;
    var halo: f32;
    var belowSill: f32;

    p_19 = p_18;
    weather_1 = weather;
    let _e16 = p_19;
    let _e17 = wallFaceUV(_e16);
    uv_2 = _e17;
    let _e21 = p_19;
    distFromSill = max(0f, (1.535f - _e21.y));
    let _e26 = uv_2;
    let _e30 = uv_2;
    let _e35 = fbm2_(vec2<f32>((_e26.x * 3.5f), (_e30.y * 2.2f)));
    meander = ((_e35 - 0.5f) * 0.045f);
    let _e41 = uv_2;
    let _e43 = meander;
    xw = (_e41.x + _e43);
    let _e46 = xw;
    let _e51 = vnoise2_(vec2<f32>((_e46 * 7.5f), 1.7f));
    col1_ = _e51;
    let _e53 = xw;
    let _e60 = vnoise2_(vec2<f32>(((_e53 * 18f) + 4.3f), 8.2f));
    col2_ = _e60;
    let _e62 = xw;
    let _e69 = vnoise2_(vec2<f32>(((_e62 * 42f) - 2.1f), 15.9f));
    col3_ = _e69;
    let _e71 = xw;
    jointRunoff = (exp(-(pow(((_e71 - 0.18f) * 14f), 2f))) * 0.85f);
    let _e83 = xw;
    edgeRunoff = (exp(-(pow(((abs(_e83) - 0.58f) * 10f), 2f))) * 0.45f);
    let _e96 = col1_;
    let _e101 = col2_;
    let _e107 = col3_;
    let _e113 = jointRunoff;
    let _e115 = edgeRunoff;
    streakStrength = (((((pow(_e96, 1.7f) * 0.62f) + (pow(_e101, 2.2f) * 0.48f)) + (pow(_e107, 2.8f) * 0.26f)) + _e113) + _e115);
    let _e120 = weather_1;
    let _e124 = streakStrength;
    reach = (mix(0.28f, 1.18f, _e120) * (0.45f + (1.15f * _e124)));
    let _e129 = reach;
    let _e131 = distFromSill;
    verticalFade = smoothstep(_e129, 0f, _e131);
    let _e134 = distFromSill;
    let _e138 = weather_1;
    let _e144 = col1_;
    sillBand = (exp((-(_e134) * mix(9.5f, 4.2f, _e138))) * (0.42f + (0.58f * _e144)));
    let _e151 = xw;
    let _e154 = p_19;
    let _e159 = fbm2_(vec2<f32>((_e151 * 12f), (_e154.y * 5.5f)));
    breakup = (0.65f + (0.35f * _e159));
    let _e165 = streakStrength;
    let _e167 = verticalFade;
    let _e169 = breakup;
    let _e171 = sillBand;
    let _e177 = weather_1;
    stain = clamp(((((smoothstep(0.34f, 0.88f, _e165) * _e167) * _e169) + (_e171 * 0.65f)) * mix(0.62f, 1.25f, _e177)), 0f, 1f);
    let _e186 = streakStrength;
    let _e191 = streakStrength;
    let _e195 = verticalFade;
    let _e199 = weather_1;
    halo = (((smoothstep(0.18f, 0.46f, _e186) * (1f - smoothstep(0.46f, 0.78f, _e191))) * _e195) * mix(0.35f, 1f, _e199));
    let _e205 = p_19;
    belowSill = smoothstep(1.55f, 1.51f, _e205.y);
    let _e209 = stain;
    let _e210 = halo;
    let _e212 = belowSill;
    return (vec2<f32>(_e209, _e210) * _e212);
}

fn mapHeroMat(p_20: vec3<f32>) -> vec2<f32> {
    var p_21: vec3<f32>;
    var weather_2: f32;
    var wallCenter: vec3<f32> = vec3<f32>(0f, 0.775f, 0f);
    var wallHalf: vec3<f32> = vec3<f32>(0.75f, 0.775f, 0.28f);
    var wobble: f32;
    var dWall: f32;
    var baseMask: f32;
    var verticalFace: f32;
    var uv_3: vec2<f32>;
    var tr: vec4<f32>;
    var relief: f32;
    var cornerMask: f32;
    var spallNoise: f32;
    var spall: f32;
    var sillP: vec3<f32>;
    var topSlope: f32;
    var sillHalf: vec3<f32>;
    var sillChisel: f32;
    var dSill: f32;
    var grooveP: vec3<f32>;
    var dGroove: f32;
    var jointDist: f32;
    var jointGroove: f32;
    var dMortar: f32;
    var res: vec2<f32>;

    p_21 = p_20;
    let _e14 = u.open;
    weather_2 = clamp(_e14, 0f, 1f);
    let _e29 = p_21;
    let _e32 = fbm3_((_e29 * 2.2f));
    wobble = ((_e32 - 0.5f) * 0.011f);
    let _e38 = p_21;
    let _e39 = wallCenter;
    let _e41 = wallHalf;
    let _e43 = sdRoundBox((_e38 - _e39), _e41, 0.028f);
    let _e44 = wobble;
    dWall = (_e43 + _e44);
    let _e49 = p_21;
    baseMask = smoothstep(0.08f, 0f, _e49.y);
    let _e53 = dWall;
    let _e54 = baseMask;
    dWall = (_e53 - (_e54 * 0.0025f));
    let _e60 = p_21;
    let _e65 = p_21;
    verticalFace = (smoothstep(1.53f, 1.48f, _e60.y) * smoothstep(0.015f, 0.05f, _e65.y));
    let _e70 = dWall;
    let _e73 = verticalFace;
    if ((_e70 < 0.06f) && (_e73 > 0.01f)) {
        {
            let _e77 = p_21;
            let _e78 = wallFaceUV(_e77);
            uv_3 = _e78;
            let _e80 = uv_3;
            let _e81 = trowelPattern(_e80);
            tr = _e81;
            let _e83 = tr;
            let _e87 = tr;
            let _e92 = verticalFace;
            relief = (((_e83.x * 0.0042f) + (_e87.y * 0.0022f)) * _e92);
            let _e97 = p_21;
            let _e103 = p_21;
            cornerMask = (smoothstep(0.55f, 0.74f, abs(_e97.x)) * smoothstep(0.45f, 0.05f, _e103.y));
            let _e108 = uv_3;
            let _e115 = fbm2_(((_e108 * 5.2f) + vec2<f32>(3.1f, 7.4f)));
            spallNoise = _e115;
            let _e119 = weather_2;
            let _e124 = weather_2;
            let _e127 = spallNoise;
            let _e129 = baseMask;
            let _e132 = cornerMask;
            let _e137 = weather_2;
            spall = ((smoothstep((0.64f - (0.16f * _e119)), (0.72f - (0.16f * _e124)), _e127) * ((_e129 * 0.7f) + (_e132 * 0.9f))) * _e137);
            let _e140 = dWall;
            let _e141 = relief;
            dWall = (_e140 - _e141);
            let _e143 = dWall;
            let _e144 = spall;
            dWall = (_e143 + (_e144 * 0.0055f));
        }
    }
    let _e148 = p_21;
    sillP = (_e148 - vec3<f32>(0f, 1.622f, 0f));
    let _e155 = sillP;
    topSlope = clamp((_e155.z * 0.032f), -0.015f, 0.015f);
    let _e166 = topSlope;
    sillHalf = vec3<f32>(0.815f, (0.084f - (_e166 * 0.35f)), 0.342f);
    let _e173 = p_21;
    let _e181 = fbm3_(((_e173 * 6.5f) + vec3<f32>(4.2f, 1.1f, 8.7f)));
    sillChisel = ((_e181 - 0.5f) * 0.0042f);
    let _e187 = sillP;
    let _e188 = sillHalf;
    let _e190 = sdRoundBox(_e187, _e188, 0.014f);
    let _e191 = sillChisel;
    dSill = (_e190 + _e191);
    let _e194 = p_21;
    let _e196 = p_21;
    let _e200 = p_21;
    grooveP = vec3<f32>(_e194.x, (_e196.y - 1.538f), (_e200.z - 0.312f));
    let _e206 = grooveP;
    let _e212 = sdRoundBox(_e206, vec3<f32>(0.83f, 0.008f, 0.009f), 0.003f);
    dGroove = _e212;
    let _e214 = dSill;
    let _e215 = dGroove;
    dSill = max(_e214, -(_e215));
    let _e218 = p_21;
    jointDist = abs((_e218.x - 0.18f));
    let _e226 = jointDist;
    jointGroove = (smoothstep(0.009f, 0.001f, _e226) * 0.0045f);
    let _e231 = dSill;
    let _e232 = jointGroove;
    dSill = (_e231 + _e232);
    let _e234 = p_21;
    let _e245 = sdRoundBox((_e234 - vec3<f32>(0f, 1.536f, 0f)), vec3<f32>(0.756f, 0.011f, 0.286f), 0.004f);
    let _e246 = p_21;
    let _e249 = vnoise3_((_e246 * 28f));
    dMortar = (_e245 + ((_e249 - 0.5f) * 0.0015f));
    let _e256 = dWall;
    res = vec2<f32>(_e256, 0f);
    let _e260 = dMortar;
    let _e261 = res;
    if (_e260 < _e261.x) {
        {
            let _e264 = dMortar;
            res = vec2<f32>(_e264, 2f);
        }
    }
    let _e267 = dSill;
    let _e268 = res;
    if (_e267 < _e268.x) {
        {
            let _e271 = dSill;
            res = vec2<f32>(_e271, 1f);
        }
    }
    let _e275 = res;
    let _e277 = p_21;
    res.x = max(_e275.x, -(_e277.y));
    let _e281 = res;
    return _e281;
}

fn mapHero(p_22: vec3<f32>) -> f32 {
    var p_23: vec3<f32>;

    p_23 = p_22;
    let _e14 = p_23;
    let _e15 = mapHeroMat(_e14);
    return _e15.x;
}

fn mapScene(p_24: vec3<f32>) -> f32 {
    var p_25: vec3<f32>;

    p_25 = p_24;
    let _e14 = p_25;
    let _e16 = p_25;
    let _e17 = mapHero(_e16);
    return min(_e14.y, _e17);
}

fn calcHeroNormal(p_26: vec3<f32>) -> vec3<f32> {
    var p_27: vec3<f32>;
    var e: f32 = 0.0012f;
    var k_2: vec2<f32> = vec2<f32>(1f, -1f);

    p_27 = p_26;
    let _e21 = k_2;
    let _e23 = p_27;
    let _e24 = k_2;
    let _e26 = e;
    let _e29 = mapHero((_e23 + (_e24.xyy * _e26)));
    let _e31 = k_2;
    let _e33 = p_27;
    let _e34 = k_2;
    let _e36 = e;
    let _e39 = mapHero((_e33 + (_e34.yyx * _e36)));
    let _e42 = k_2;
    let _e44 = p_27;
    let _e45 = k_2;
    let _e47 = e;
    let _e50 = mapHero((_e44 + (_e45.yxy * _e47)));
    let _e53 = k_2;
    let _e55 = p_27;
    let _e56 = k_2;
    let _e58 = e;
    let _e61 = mapHero((_e55 + (_e56.xxx * _e58)));
    return normalize(((((_e21.xyy * _e29) + (_e31.yyx * _e39)) + (_e42.yxy * _e50)) + (_e53.xxx * _e61)));
}

fn microBumpHeight(p_28: vec3<f32>, matId: f32) -> f32 {
    var p_29: vec3<f32>;
    var matId_1: f32;
    var weather_3: f32;
    var uv_4: vec2<f32>;
    var grit1_: f32;
    var grit2_: f32;
    var grit: f32;
    var pin: f32;
    var crackUV: vec2<f32>;
    var c1_: f32;
    var c2_: f32;
    var crack: f32;
    var vein: f32;
    var pore: f32;
    var fineGrain: f32;

    p_29 = p_28;
    matId_1 = matId;
    let _e16 = u.open;
    weather_3 = clamp(_e16, 0f, 1f);
    let _e21 = matId_1;
    if (_e21 < 0.5f) {
        {
            let _e24 = p_29;
            let _e25 = wallFaceUV(_e24);
            uv_4 = _e25;
            let _e27 = uv_4;
            let _e30 = vnoise2_((_e27 * 95f));
            grit1_ = _e30;
            let _e32 = uv_4;
            let _e38 = vnoise2_(((_e32 * 210f) + vec2(7.3f)));
            grit2_ = _e38;
            let _e40 = grit1_;
            let _e43 = grit2_;
            grit = ((_e40 * 0.55f) + (_e43 * 0.45f));
            let _e50 = uv_4;
            let _e56 = vnoise2_(((_e50 * 48f) + vec2(13.1f)));
            pin = smoothstep(0.84f, 0.94f, _e56);
            let _e59 = uv_4;
            let _e62 = uv_4;
            let _e65 = fbm2_((_e62 * 6.5f));
            crackUV = ((_e59 * 4.5f) + vec2((_e65 * 0.65f)));
            let _e71 = crackUV;
            let _e72 = vnoise2_(_e71);
            c1_ = abs((_e72 - 0.5f));
            let _e77 = crackUV;
            let _e83 = vnoise2_(((_e77 * 2.1f) + vec2(5.7f)));
            c2_ = abs((_e83 - 0.5f));
            let _e90 = weather_3;
            let _e94 = c1_;
            let _e95 = c2_;
            let _e102 = weather_3;
            crack = (smoothstep((0.022f + (0.012f * _e90)), 0.003f, min(_e94, (_e95 * 1.15f))) * (0.35f + (0.65f * _e102)));
            let _e107 = grit;
            let _e110 = pin;
            let _e114 = crack;
            return (((_e107 * 0.0016f) - (_e110 * 0.0018f)) - (_e114 * 0.0022f));
        }
    } else {
        let _e118 = matId_1;
        if (_e118 < 1.5f) {
            {
                let _e121 = p_29;
                let _e125 = p_29;
                let _e129 = p_29;
                let _e134 = fbm3_(vec3<f32>((_e121.x * 4.5f), (_e125.y * 28f), (_e129.z * 4.5f)));
                vein = _e134;
                let _e138 = p_29;
                let _e142 = p_29;
                let _e146 = p_29;
                let _e151 = vnoise3_(vec3<f32>((_e138.x * 26f), (_e142.y * 72f), (_e146.z * 26f)));
                pore = smoothstep(0.76f, 0.89f, _e151);
                let _e154 = p_29;
                let _e157 = vnoise3_((_e154 * 110f));
                fineGrain = _e157;
                let _e159 = vein;
                let _e162 = pore;
                let _e166 = fineGrain;
                return (((_e159 * 0.0014f) - (_e162 * 0.0028f)) + (_e166 * 0.0007f));
            }
        } else {
            {
                let _e170 = p_29;
                let _e173 = vnoise3_((_e170 * 130f));
                return (_e173 * 0.002f);
            }
        }
    }
}

fn perturbNormal(p_30: vec3<f32>, N: vec3<f32>, matId_2: f32) -> vec3<f32> {
    var p_31: vec3<f32>;
    var N_1: vec3<f32>;
    var matId_3: f32;
    var eps: f32 = 0.0016f;
    var h0_: f32;
    var grad: vec3<f32>;

    p_31 = p_30;
    N_1 = N;
    matId_3 = matId_2;
    let _e20 = p_31;
    let _e21 = matId_3;
    let _e22 = microBumpHeight(_e20, _e21);
    h0_ = _e22;
    let _e24 = p_31;
    let _e25 = eps;
    let _e30 = matId_3;
    let _e31 = microBumpHeight((_e24 + vec3<f32>(_e25, 0f, 0f)), _e30);
    let _e32 = h0_;
    let _e34 = p_31;
    let _e36 = eps;
    let _e40 = matId_3;
    let _e41 = microBumpHeight((_e34 + vec3<f32>(0f, _e36, 0f)), _e40);
    let _e42 = h0_;
    let _e44 = p_31;
    let _e47 = eps;
    let _e50 = matId_3;
    let _e51 = microBumpHeight((_e44 + vec3<f32>(0f, 0f, _e47)), _e50);
    let _e52 = h0_;
    let _e55 = eps;
    grad = (vec3<f32>((_e31 - _e32), (_e41 - _e42), (_e51 - _e52)) / vec3(_e55));
    let _e59 = grad;
    let _e60 = N_1;
    let _e61 = grad;
    let _e62 = N_1;
    grad = (_e59 - (_e60 * dot(_e61, _e62)));
    let _e66 = N_1;
    let _e67 = grad;
    return normalize((_e66 - (_e67 * 0.55f)));
}

fn softShadow(ro: vec3<f32>, rd: vec3<f32>, tMax: f32, k_3: f32) -> f32 {
    var ro_1: vec3<f32>;
    var rd_1: vec3<f32>;
    var tMax_1: f32;
    var k_4: f32;
    var res_1: f32 = 1f;
    var t: f32 = 0.025f;
    var i_5: i32 = 0i;
    var h_1: f32;

    ro_1 = ro;
    rd_1 = rd;
    tMax_1 = tMax;
    k_4 = k_3;
    loop {
        let _e26 = i_5;
        if !((_e26 < 64i)) {
            break;
        }
        {
            let _e33 = ro_1;
            let _e34 = rd_1;
            let _e35 = t;
            let _e38 = mapHero((_e33 + (_e34 * _e35)));
            h_1 = _e38;
            let _e40 = res_1;
            let _e41 = k_4;
            let _e42 = h_1;
            let _e44 = t;
            res_1 = min(_e40, ((_e41 * _e42) / _e44));
            let _e47 = res_1;
            let _e50 = t;
            let _e51 = tMax_1;
            if ((_e47 < 0.002f) || (_e50 > _e51)) {
                break;
            }
            let _e54 = t;
            let _e55 = h_1;
            t = (_e54 + max(_e55, 0.015f));
        }
        continuing {
            let _e30 = i_5;
            i_5 = (_e30 + 1i);
        }
    }
    let _e59 = res_1;
    return clamp(_e59, 0f, 1f);
}

fn calcAO(p_32: vec3<f32>, N_2: vec3<f32>) -> f32 {
    var p_33: vec3<f32>;
    var N_3: vec3<f32>;
    var occ: f32 = 0f;
    var sca: f32 = 1f;
    var i_6: i32 = 0i;
    var h_2: f32;
    var d_2: f32;

    p_33 = p_32;
    N_3 = N_2;
    loop {
        let _e22 = i_6;
        if !((_e22 < 5i)) {
            break;
        }
        {
            let _e31 = i_6;
            h_2 = (0.018f + (0.055f * f32(_e31)));
            let _e36 = p_33;
            let _e37 = N_3;
            let _e38 = h_2;
            let _e41 = mapScene((_e36 + (_e37 * _e38)));
            d_2 = _e41;
            let _e43 = occ;
            let _e44 = h_2;
            let _e45 = d_2;
            let _e47 = sca;
            occ = (_e43 + ((_e44 - _e45) * _e47));
            let _e50 = sca;
            sca = (_e50 * 0.68f);
        }
        continuing {
            let _e26 = i_6;
            i_6 = (_e26 + 1i);
        }
    }
    let _e55 = occ;
    return clamp((1f - (2.35f * _e55)), 0.14f, 1f);
}

fn sampleStudioSky(rd_2: vec3<f32>, lightMode: i32) -> vec3<f32> {
    var rd_3: vec3<f32>;
    var lightMode_1: i32;
    var y: f32;
    var zenith: vec3<f32>;
    var horizon: vec3<f32>;
    var floorBounce: vec3<f32>;
    var local_1: vec3<f32>;
    var col: vec3<f32>;
    var ovDir: vec3<f32> = vec3<f32>(0f, 0.9928768f, 0.11914522f);
    var ovBox: f32;
    var local_2: vec3<f32>;
    var ovTint: vec3<f32>;
    var keyDir: vec3<f32>;
    var keyTint: vec3<f32>;
    var keyPow: f32 = 1.15f;
    var keyBox: f32;
    var fillDir: vec3<f32> = vec3<f32>(0.7807303f, 0.43145624f, 0.45200178f);
    var fillBox: f32;
    var local_3: vec3<f32>;
    var fillTint: vec3<f32>;
    var negFlagL: vec3<f32> = vec3<f32>(-0.8892065f, -0.0505231f, -0.45470786f);
    var negFlagR: vec3<f32> = vec3<f32>(0.92407495f, 0.020088585f, -0.3816831f);
    var flagMask: f32;

    rd_3 = rd_2;
    lightMode_1 = lightMode;
    let _e16 = rd_3;
    y = clamp(_e16.y, -1f, 1f);
    let _e26 = lightMode_1;
    if (_e26 == 1i) {
        {
            zenith = vec3(0.24f);
            horizon = vec3(0.42f);
            floorBounce = vec3(0.18f);
        }
    } else {
        let _e35 = lightMode_1;
        if (_e35 == 2i) {
            {
                zenith = vec3<f32>(0.17f, 0.19f, 0.22f);
                horizon = vec3<f32>(0.32f, 0.31f, 0.3f);
                floorBounce = vec3<f32>(0.16f, 0.14f, 0.13f);
            }
        } else {
            let _e50 = lightMode_1;
            if (_e50 == 3i) {
                {
                    zenith = vec3<f32>(0.2f, 0.22f, 0.26f);
                    horizon = vec3<f32>(0.38f, 0.36f, 0.34f);
                    floorBounce = vec3<f32>(0.18f, 0.16f, 0.15f);
                }
            } else {
                {
                    zenith = vec3<f32>(0.23f, 0.25f, 0.29f);
                    horizon = vec3<f32>(0.44f, 0.42f, 0.39f);
                    floorBounce = vec3<f32>(0.21f, 0.19f, 0.17f);
                }
            }
        }
    }
    let _e77 = y;
    if (_e77 >= 0f) {
        let _e80 = horizon;
        let _e81 = zenith;
        let _e82 = y;
        local_1 = mix(_e80, _e81, vec3(pow(_e82, 0.65f)));
    } else {
        let _e87 = horizon;
        let _e88 = floorBounce;
        let _e89 = y;
        local_1 = mix(_e87, _e88, vec3(pow(-(_e89), 0.55f)));
    }
    let _e96 = local_1;
    col = _e96;
    let _e110 = rd_3;
    let _e111 = ovDir;
    ovBox = smoothstep(0.62f, 0.9f, dot(_e110, _e111));
    let _e115 = lightMode_1;
    if (_e115 == 1i) {
        local_2 = vec3(1f);
    } else {
        local_2 = vec3<f32>(1f, 0.98f, 0.94f);
    }
    let _e125 = local_2;
    ovTint = _e125;
    let _e127 = col;
    let _e128 = ovTint;
    let _e129 = ovBox;
    col = (_e127 + ((_e128 * _e129) * 0.95f));
    let _e138 = lightMode_1;
    if (_e138 == 1i) {
        {
            keyDir = vec3<f32>(-0.6017779f, 0.651926f, 0.46136305f);
            keyTint = vec3(1f);
        }
    } else {
        let _e153 = lightMode_1;
        if (_e153 == 2i) {
            {
                keyDir = vec3<f32>(-0.933349f, 0.24348234f, 0.26377252f);
                keyTint = vec3<f32>(1f, 0.93f, 0.84f);
                keyPow = 1.45f;
            }
        } else {
            let _e171 = lightMode_1;
            if (_e171 == 3i) {
                {
                    keyDir = vec3<f32>(-0.2595333f, 0.47913837f, -0.83849216f);
                    keyTint = vec3<f32>(1f, 0.95f, 0.88f);
                    keyPow = 1.65f;
                }
            } else {
                {
                    keyDir = vec3<f32>(-0.6017779f, 0.651926f, 0.46136305f);
                    keyTint = vec3<f32>(1f, 0.95f, 0.88f);
                }
            }
        }
    }
    let _e206 = rd_3;
    let _e207 = keyDir;
    keyBox = smoothstep(0.76f, 0.96f, dot(_e206, _e207));
    let _e211 = col;
    let _e212 = keyTint;
    let _e213 = keyBox;
    let _e215 = keyPow;
    col = (_e211 + ((_e212 * _e213) * _e215));
    let _e230 = rd_3;
    let _e231 = fillDir;
    fillBox = smoothstep(0.68f, 0.93f, dot(_e230, _e231));
    let _e235 = lightMode_1;
    if (_e235 == 1i) {
        local_3 = vec3(0.95f);
    } else {
        local_3 = vec3<f32>(0.82f, 0.89f, 0.98f);
    }
    let _e245 = local_3;
    fillTint = _e245;
    let _e247 = col;
    let _e248 = fillTint;
    let _e249 = fillBox;
    col = (_e247 + ((_e248 * _e249) * 0.42f));
    let _e280 = rd_3;
    let _e281 = negFlagL;
    let _e286 = rd_3;
    let _e287 = negFlagR;
    flagMask = (smoothstep(0.74f, 0.92f, dot(_e280, _e281)) + smoothstep(0.76f, 0.93f, dot(_e286, _e287)));
    let _e292 = col;
    let _e295 = flagMask;
    col = (_e292 * (1f - (0.58f * clamp(_e295, 0f, 1f))));
    let _e302 = col;
    return _e302;
}

fn shadePBR(N_4: vec3<f32>, V: vec3<f32>, L: vec3<f32>, lightCol: vec3<f32>, albedo: vec3<f32>, roughness: f32, F0_: f32) -> vec3<f32> {
    var N_5: vec3<f32>;
    var V_1: vec3<f32>;
    var L_1: vec3<f32>;
    var lightCol_1: vec3<f32>;
    var albedo_1: vec3<f32>;
    var roughness_1: f32;
    var F0_1: f32;
    var NdotL: f32;
    var NdotV: f32;
    var sigma2_: f32;
    var A: f32;
    var B: f32;
    var sinThetaL: f32;
    var sinThetaV: f32;
    var Lp: vec3<f32>;
    var Vp: vec3<f32>;
    var cosPhiDiff: f32;
    var sinAlpha: f32;
    var tanBeta: f32;
    var orenNayar: f32;
    var H: vec3<f32>;
    var NdotH: f32;
    var VdotH: f32;
    var a_5: f32;
    var a2_: f32;
    var denom: f32;
    var D: f32;
    var k_5: f32;
    var Gv: f32;
    var Gl: f32;
    var G: f32;
    var F: f32;
    var spec: f32;
    var kD: vec3<f32>;

    N_5 = N_4;
    V_1 = V;
    L_1 = L;
    lightCol_1 = lightCol;
    albedo_1 = albedo;
    roughness_1 = roughness;
    F0_1 = F0_;
    let _e26 = N_5;
    let _e27 = L_1;
    NdotL = max(dot(_e26, _e27), 0f);
    let _e32 = NdotL;
    if (_e32 <= 0f) {
        return vec3(0f);
    }
    let _e37 = N_5;
    let _e38 = V_1;
    NdotV = max(dot(_e37, _e38), 0.001f);
    let _e43 = roughness_1;
    let _e44 = roughness_1;
    sigma2_ = (_e43 * _e44);
    let _e49 = sigma2_;
    let _e50 = sigma2_;
    A = (1f - (0.5f * (_e49 / (_e50 + 0.33f))));
    let _e58 = sigma2_;
    let _e59 = sigma2_;
    B = (0.45f * (_e58 / (_e59 + 0.09f)));
    let _e67 = NdotL;
    let _e68 = NdotL;
    sinThetaL = sqrt(max(0f, (1f - (_e67 * _e68))));
    let _e76 = NdotV;
    let _e77 = NdotV;
    sinThetaV = sqrt(max(0f, (1f - (_e76 * _e77))));
    let _e83 = L_1;
    let _e84 = N_5;
    let _e85 = NdotL;
    Lp = (_e83 - (_e84 * _e85));
    let _e89 = V_1;
    let _e90 = N_5;
    let _e91 = NdotV;
    Vp = (_e89 - (_e90 * _e91));
    let _e96 = Lp;
    let _e101 = Vp;
    cosPhiDiff = max(0f, dot(normalize((_e96 + vec3(0.00001f))), normalize((_e101 + vec3(0.00001f)))));
    let _e109 = sinThetaL;
    let _e110 = sinThetaV;
    sinAlpha = max(_e109, _e110);
    let _e113 = sinThetaL;
    let _e114 = sinThetaV;
    let _e116 = NdotL;
    let _e117 = NdotV;
    tanBeta = (min(_e113, _e114) / max(min(_e116, _e117), 0.05f));
    let _e123 = A;
    let _e124 = B;
    let _e125 = cosPhiDiff;
    let _e127 = sinAlpha;
    let _e129 = tanBeta;
    orenNayar = (_e123 + (((_e124 * _e125) * _e127) * _e129));
    let _e133 = L_1;
    let _e134 = V_1;
    H = normalize((_e133 + _e134));
    let _e138 = N_5;
    let _e139 = H;
    NdotH = max(dot(_e138, _e139), 0f);
    let _e144 = V_1;
    let _e145 = H;
    VdotH = max(dot(_e144, _e145), 0f);
    let _e150 = roughness_1;
    let _e151 = roughness_1;
    a_5 = max((_e150 * _e151), 0.04f);
    let _e156 = a_5;
    let _e157 = a_5;
    a2_ = (_e156 * _e157);
    let _e160 = NdotH;
    let _e161 = NdotH;
    let _e163 = a2_;
    denom = (((_e160 * _e161) * (_e163 - 1f)) + 1f);
    let _e170 = a2_;
    let _e171 = denom;
    let _e173 = denom;
    D = (_e170 / ((PI * _e171) * _e173));
    let _e177 = roughness_1;
    k_5 = (_e177 + 1f);
    let _e181 = k_5;
    let _e182 = k_5;
    k_5 = ((_e181 * _e182) * 0.125f);
    let _e186 = NdotV;
    let _e187 = NdotV;
    let _e189 = k_5;
    let _e192 = k_5;
    Gv = (_e186 / ((_e187 * (1f - _e189)) + _e192));
    let _e196 = NdotL;
    let _e197 = NdotL;
    let _e199 = k_5;
    let _e202 = k_5;
    Gl = (_e196 / ((_e197 * (1f - _e199)) + _e202));
    let _e206 = Gv;
    let _e207 = Gl;
    G = (_e206 * _e207);
    let _e210 = F0_1;
    let _e212 = F0_1;
    let _e215 = VdotH;
    F = (_e210 + ((1f - _e212) * pow((1f - _e215), 5f)));
    let _e222 = D;
    let _e223 = G;
    let _e225 = F;
    let _e228 = NdotV;
    let _e230 = NdotL;
    spec = (((_e222 * _e223) * _e225) / max(((4f * _e228) * _e230), 0.001f));
    let _e237 = F;
    kD = vec3((1f - _e237));
    let _e241 = kD;
    let _e242 = albedo_1;
    let _e244 = orenNayar;
    let _e247 = spec;
    let _e250 = lightCol_1;
    let _e252 = NdotL;
    return (((((_e241 * _e242) * (_e244 / PI)) + vec3(_e247)) * _e250) * _e252);
}

fn acesFilm(x: vec3<f32>) -> vec3<f32> {
    var x_1: vec3<f32>;
    var a_6: f32 = 2.51f;
    var b_5: f32 = 0.03f;
    var c_1: f32 = 2.43f;
    var d_3: f32 = 0.59f;
    var e_1: f32 = 0.14f;

    x_1 = x;
    let _e24 = x_1;
    let _e25 = a_6;
    let _e26 = x_1;
    let _e28 = b_5;
    let _e32 = x_1;
    let _e33 = c_1;
    let _e34 = x_1;
    let _e36 = d_3;
    let _e40 = e_1;
    return clamp(((_e24 * ((_e25 * _e26) + vec3(_e28))) / ((_e32 * ((_e33 * _e34) + vec3(_e36))) + vec3(_e40))), vec3(0f), vec3(1f));
}

fn evalHeroMaterial(p_34: vec3<f32>, N_6: vec3<f32>, matId_4: f32, albedo_2: ptr<function, vec3<f32>>, roughness_2: ptr<function, f32>, F0_2: ptr<function, f32>) {
    var p_35: vec3<f32>;
    var N_7: vec3<f32>;
    var matId_5: f32;
    var weather_4: f32;
    var uv_5: vec2<f32>;
    var tr_1: vec4<f32>;
    var washMacro: f32;
    var washMed: f32;
    var fineGrit: f32;
    var microSpeck: f32;
    var colDeepTerra: vec3<f32> = vec3<f32>(0.42f, 0.18f, 0.11f);
    var colWarmTerra: vec3<f32> = vec3<f32>(0.59f, 0.28f, 0.16f);
    var colOchreSun: vec3<f32> = vec3<f32>(0.68f, 0.4f, 0.22f);
    var colPaleLime: vec3<f32> = vec3<f32>(0.76f, 0.67f, 0.56f);
    var baseCol: vec3<f32>;
    var sandLight: f32;
    var sandDark: f32;
    var baseMask_1: f32;
    var cornerMask_1: f32;
    var spallNoise_1: f32;
    var spallMask: f32;
    var effUV: vec2<f32>;
    var effBase: f32;
    var effDetail: f32;
    var sunBias: f32;
    var effThresh: f32;
    var effMask: f32;
    var drips: vec2<f32>;
    var dripStain: f32;
    var dripHalo: f32;
    var colChalk: vec3<f32> = vec3<f32>(0.84f, 0.79f, 0.72f);
    var totalChalk: f32;
    var colDrip: vec3<f32> = vec3<f32>(0.19f, 0.12f, 0.09f);
    var crackUV_1: vec2<f32>;
    var c1_1: f32;
    var c2_1: f32;
    var crack_1: f32;
    var strata: f32;
    var mottle: f32;
    var pores: f32;
    var local_4: f32;
    var blockTone: f32;
    var stoneLight: vec3<f32> = vec3<f32>(0.77f, 0.72f, 0.63f);
    var stoneMid: vec3<f32> = vec3<f32>(0.64f, 0.58f, 0.5f);
    var stonePore: vec3<f32> = vec3<f32>(0.39f, 0.34f, 0.29f);
    var col_1: vec3<f32>;
    var topMask: f32;
    var lichenNoise: f32;
    var grime: f32;
    var jointDark: f32;
    var grain: f32;

    p_35 = p_34;
    N_7 = N_6;
    matId_5 = matId_4;
    let _e21 = u.open;
    weather_4 = clamp(_e21, 0f, 1f);
    let _e26 = matId_5;
    if (_e26 < 0.5f) {
        {
            let _e29 = p_35;
            let _e30 = wallFaceUV(_e29);
            uv_5 = _e30;
            let _e32 = uv_5;
            let _e33 = trowelPattern(_e32);
            tr_1 = _e33;
            let _e35 = uv_5;
            let _e42 = fbm2_(((_e35 * 1.45f) + vec2<f32>(2.3f, 1.7f)));
            washMacro = _e42;
            let _e44 = uv_5;
            let _e51 = fbm2_(((_e44 * 4.2f) + vec2<f32>(9.1f, 3.4f)));
            washMed = _e51;
            let _e53 = uv_5;
            let _e56 = vnoise2_((_e53 * 110f));
            fineGrit = _e56;
            let _e58 = uv_5;
            let _e64 = vnoise2_(((_e58 * 240f) + vec2(4.9f)));
            microSpeck = _e64;
            let _e86 = colDeepTerra;
            let _e87 = colWarmTerra;
            let _e90 = washMacro;
            baseCol = mix(_e86, _e87, vec3(smoothstep(0.22f, 0.78f, _e90)));
            let _e95 = baseCol;
            let _e96 = colOchreSun;
            let _e99 = washMed;
            baseCol = mix(_e95, _e96, vec3((smoothstep(0.35f, 0.85f, _e99) * 0.52f)));
            let _e105 = baseCol;
            let _e108 = tr_1;
            baseCol = (_e105 * mix(0.9f, 1.09f, _e108.w));
            let _e112 = baseCol;
            let _e115 = baseCol;
            let _e123 = tr_1;
            baseCol = mix((_e112 * 0.91f), ((_e115 * 1.08f) + vec3<f32>(0.03f, 0.02f, 0.01f)), vec3(clamp(((_e123.x * 0.65f) + 0.35f), 0f, 1f)));
            let _e134 = baseCol;
            let _e139 = tr_1;
            baseCol = (_e134 + (vec3<f32>(0.045f, 0.035f, 0.025f) * _e139.y));
            let _e145 = fineGrit;
            sandLight = smoothstep(0.72f, 0.96f, _e145);
            let _e150 = microSpeck;
            sandDark = smoothstep(0.22f, 0.04f, _e150);
            let _e153 = baseCol;
            let _e154 = colPaleLime;
            let _e157 = sandLight;
            baseCol = mix(_e153, (_e154 * 0.95f), vec3((_e157 * 0.18f)));
            let _e162 = baseCol;
            let _e164 = sandDark;
            baseCol = (_e162 * (1f - (_e164 * 0.14f)));
            let _e171 = p_35;
            baseMask_1 = smoothstep(0.11f, 0f, _e171.y);
            let _e177 = p_35;
            let _e183 = p_35;
            cornerMask_1 = (smoothstep(0.55f, 0.74f, abs(_e177.x)) * smoothstep(0.45f, 0.05f, _e183.y));
            let _e188 = uv_5;
            let _e195 = fbm2_(((_e188 * 5.2f) + vec2<f32>(3.1f, 7.4f)));
            spallNoise_1 = _e195;
            let _e199 = weather_4;
            let _e204 = weather_4;
            let _e207 = spallNoise_1;
            let _e209 = baseMask_1;
            let _e212 = cornerMask_1;
            let _e217 = weather_4;
            spallMask = ((smoothstep((0.62f - (0.16f * _e199)), (0.7f - (0.16f * _e204)), _e207) * ((_e209 * 0.75f) + (_e212 * 0.9f))) * _e217);
            let _e220 = baseCol;
            let _e225 = spallMask;
            baseCol = mix(_e220, vec3<f32>(0.69f, 0.62f, 0.53f), vec3(clamp(_e225, 0f, 0.9f)));
            let _e231 = uv_5;
            let _e234 = uv_5;
            let _e237 = fbm2_((_e234 * 3.1f));
            let _e240 = uv_5;
            let _e246 = fbm2_(((_e240 * 2.8f) + vec2(5.2f)));
            effUV = ((_e231 * 1.85f) + vec2<f32>((_e237 * 0.45f), (_e246 * 0.45f)));
            let _e252 = effUV;
            let _e253 = fbm2_(_e252);
            effBase = _e253;
            let _e255 = uv_5;
            let _e261 = fbm2_(((_e255 * 8.5f) + vec2(11.3f)));
            effDetail = _e261;
            let _e265 = p_35;
            let _e270 = tr_1;
            sunBias = ((smoothstep(0.15f, 1.25f, _e265.y) * 0.22f) + (_e270.y * 0.18f));
            let _e278 = weather_4;
            effThresh = mix(0.64f, 0.36f, _e278);
            let _e281 = effThresh;
            let _e282 = effThresh;
            let _e285 = effBase;
            let _e286 = effDetail;
            let _e290 = sunBias;
            effMask = smoothstep(_e281, (_e282 + 0.26f), ((_e285 + (_e286 * 0.22f)) + _e290));
            let _e294 = effMask;
            let _e297 = weather_4;
            effMask = clamp((_e294 * mix(0.45f, 0.92f, _e297)), 0f, 0.92f);
            let _e303 = p_35;
            let _e304 = weather_4;
            let _e305 = dripStreaks(_e303, _e304);
            drips = _e305;
            let _e307 = drips;
            dripStain = _e307.x;
            let _e310 = drips;
            dripHalo = _e310.y;
            let _e318 = effMask;
            let _e319 = dripHalo;
            totalChalk = clamp((_e318 + (_e319 * 0.55f)), 0f, 0.92f);
            let _e327 = baseCol;
            let _e328 = colChalk;
            let _e329 = totalChalk;
            baseCol = mix(_e327, _e328, vec3((_e329 * 0.68f)));
            let _e339 = baseCol;
            let _e340 = colDrip;
            let _e341 = dripStain;
            baseCol = mix(_e339, _e340, vec3((_e341 * 0.74f)));
            let _e346 = baseCol;
            let _e351 = p_35;
            baseCol = (_e346 * mix(0.82f, 1f, smoothstep(0f, 0.055f, _e351.y)));
            let _e356 = uv_5;
            let _e359 = uv_5;
            let _e362 = fbm2_((_e359 * 6.5f));
            crackUV_1 = ((_e356 * 4.5f) + vec2((_e362 * 0.65f)));
            let _e368 = crackUV_1;
            let _e369 = vnoise2_(_e368);
            c1_1 = abs((_e369 - 0.5f));
            let _e374 = crackUV_1;
            let _e380 = vnoise2_(((_e374 * 2.1f) + vec2(5.7f)));
            c2_1 = abs((_e380 - 0.5f));
            let _e387 = weather_4;
            let _e391 = c1_1;
            let _e392 = c2_1;
            let _e399 = weather_4;
            crack_1 = (smoothstep((0.022f + (0.012f * _e387)), 0.003f, min(_e391, (_e392 * 1.15f))) * (0.35f + (0.65f * _e399)));
            let _e404 = baseCol;
            let _e406 = crack_1;
            baseCol = (_e404 * (1f - (_e406 * 0.35f)));
            let _e411 = baseCol;
            (*albedo_2) = _e411;
            let _e414 = tr_1;
            (*roughness_2) = mix(0.88f, 0.64f, (_e414.z * 0.75f));
            let _e419 = (*roughness_2);
            let _e421 = totalChalk;
            (*roughness_2) = mix(_e419, 0.96f, _e421);
            let _e423 = (*roughness_2);
            let _e425 = dripStain;
            (*roughness_2) = mix(_e423, 0.72f, (_e425 * 0.55f));
            let _e429 = (*roughness_2);
            let _e430 = fineGrit;
            (*roughness_2) = clamp((_e429 + ((_e430 - 0.5f) * 0.08f)), 0.52f, 0.98f);
            let _e441 = totalChalk;
            (*F0_2) = mix(0.032f, 0.022f, _e441);
            return;
        }
    } else {
        let _e443 = matId_5;
        if (_e443 < 1.5f) {
            {
                let _e446 = p_35;
                let _e450 = p_35;
                let _e454 = p_35;
                let _e459 = fbm3_(vec3<f32>((_e446.x * 2.8f), (_e450.y * 22f), (_e454.z * 2.8f)));
                strata = _e459;
                let _e461 = p_35;
                let _e469 = fbm3_(((_e461 * 5.2f) + vec3<f32>(7.1f, 2.3f, 4.8f)));
                mottle = _e469;
                let _e473 = p_35;
                let _e477 = p_35;
                let _e481 = p_35;
                let _e486 = vnoise3_(vec3<f32>((_e473.x * 26f), (_e477.y * 72f), (_e481.z * 26f)));
                pores = smoothstep(0.76f, 0.89f, _e486);
                let _e489 = p_35;
                if (_e489.x > 0.18f) {
                    local_4 = 0.96f;
                } else {
                    local_4 = 1.03f;
                }
                let _e496 = local_4;
                blockTone = _e496;
                let _e513 = stoneMid;
                let _e514 = stoneLight;
                let _e517 = strata;
                let _e520 = mottle;
                let _e527 = blockTone;
                col_1 = (mix(_e513, _e514, vec3(smoothstep(0.25f, 0.78f, ((_e517 * 0.7f) + (_e520 * 0.3f))))) * _e527);
                let _e530 = col_1;
                let _e531 = stonePore;
                let _e532 = pores;
                col_1 = mix(_e530, _e531, vec3((_e532 * 0.68f)));
                let _e539 = N_7;
                topMask = smoothstep(0.45f, 0.92f, _e539.y);
                let _e543 = p_35;
                let _e550 = fbm2_(((_e543.xz * 7.5f) + vec2(3.2f)));
                lichenNoise = _e550;
                let _e554 = lichenNoise;
                let _e556 = topMask;
                let _e560 = weather_4;
                grime = ((smoothstep(0.45f, 0.82f, _e554) * _e556) * mix(0.25f, 0.72f, _e560));
                let _e564 = col_1;
                let _e569 = grime;
                col_1 = mix(_e564, vec3<f32>(0.42f, 0.4f, 0.33f), vec3((_e569 * 0.55f)));
                let _e576 = p_35;
                jointDark = smoothstep(0.011f, 0.002f, abs((_e576.x - 0.18f)));
                let _e583 = col_1;
                let _e585 = jointDark;
                col_1 = (_e583 * (1f - (_e585 * 0.45f)));
                let _e590 = col_1;
                (*albedo_2) = _e590;
                let _e593 = pores;
                let _e596 = grime;
                (*roughness_2) = clamp(mix(0.76f, 0.92f, ((_e593 * 0.7f) + (_e596 * 0.4f))), 0.65f, 0.96f);
                (*F0_2) = 0.036f;
                return;
            }
        } else {
            {
                let _e605 = p_35;
                let _e608 = vnoise3_((_e605 * 90f));
                grain = _e608;
                let _e618 = grain;
                (*albedo_2) = mix(vec3<f32>(0.56f, 0.51f, 0.44f), vec3<f32>(0.68f, 0.63f, 0.55f), vec3(_e618));
                (*roughness_2) = 0.94f;
                (*F0_2) = 0.025f;
                return;
            }
        }
    }
}

fn evalBenchMaterial(p_36: vec3<f32>, lightMode_2: i32, albedo_3: ptr<function, vec3<f32>>, roughness_3: ptr<function, f32>, F0_3: ptr<function, f32>) {
    var p_37: vec3<f32>;
    var lightMode_3: i32;
    var radial: f32;
    var micro: f32;
    var warmSlate: vec3<f32>;

    p_37 = p_36;
    lightMode_3 = lightMode_2;
    let _e19 = p_37;
    radial = length(_e19.xz);
    let _e23 = p_37;
    let _e27 = fbm2_((_e23.xz * 6.5f));
    let _e30 = p_37;
    let _e34 = vnoise2_((_e30.xz * 48f));
    micro = ((_e27 * 0.04f) + (_e34 * 0.02f));
    let _e39 = lightMode_3;
    if (_e39 == 1i) {
        {
            let _e43 = micro;
            let _e50 = radial;
            (*albedo_3) = (vec3((0.38f + _e43)) * mix(1f, 0.78f, smoothstep(1.2f, 6.5f, _e50)));
        }
    } else {
        {
            let _e58 = micro;
            warmSlate = (vec3<f32>(0.36f, 0.34f, 0.32f) + vec3(_e58));
            let _e62 = warmSlate;
            let _e67 = radial;
            (*albedo_3) = (_e62 * mix(1f, 0.76f, smoothstep(1.2f, 6.5f, _e67)));
        }
    }
    let _e72 = micro;
    (*roughness_3) = (0.82f + (_e72 * 0.8f));
    (*F0_3) = 0.03f;
    return;
}

fn raymarch(ro_2: vec3<f32>, rd_4: vec3<f32>, maxT: f32) -> f32 {
    var ro_3: vec3<f32>;
    var rd_5: vec3<f32>;
    var maxT_1: f32;
    var t_1: f32 = 0f;
    var i_7: i32 = 0i;
    var p_38: vec3<f32>;
    var d_4: f32;

    ro_3 = ro_2;
    rd_5 = rd_4;
    maxT_1 = maxT;
    loop {
        let _e22 = i_7;
        if !((_e22 < 128i)) {
            break;
        }
        {
            let _e29 = ro_3;
            let _e30 = rd_5;
            let _e31 = t_1;
            p_38 = (_e29 + (_e30 * _e31));
            let _e35 = p_38;
            let _e36 = mapScene(_e35);
            d_4 = _e36;
            let _e38 = d_4;
            let _e41 = t_1;
            let _e42 = maxT_1;
            if ((_e38 < 0.0007f) || (_e41 > _e42)) {
                break;
            }
            let _e45 = t_1;
            let _e46 = d_4;
            t_1 = (_e45 + (_e46 * 0.88f));
        }
        continuing {
            let _e26 = i_7;
            i_7 = (_e26 + 1i);
        }
    }
    let _e50 = t_1;
    return _e50;
}

fn main_1() {
    var uv_6: vec2<f32>;
    var ro_4: vec3<f32>;
    var ta: vec3<f32>;
    var fl: f32;
    var gentleOrbit: f32;
    var ang_1: f32;
    var dist_1: f32 = 1.24f;
    var ang_2: f32;
    var dist_2: f32 = 4.45f;
    var ww: vec3<f32>;
    var uu: vec3<f32>;
    var vv: vec3<f32>;
    var rd_6: vec3<f32>;
    var col_2: vec3<f32>;
    var maxT_2: f32 = 18f;
    var t_2: f32;
    var p_39: vec3<f32>;
    var heroInfo: vec2<f32>;
    var dHero: f32;
    var matId_6: f32;
    var isBench: bool;
    var N_8: vec3<f32>;
    var albedo_4: vec3<f32>;
    var roughness_4: f32;
    var F0_4: f32;
    var V_2: vec3<f32>;
    var ao: f32;
    var keyDir_1: vec3<f32>;
    var keyCol: vec3<f32>;
    var fillDir_1: vec3<f32>;
    var fillCol: vec3<f32>;
    var rimDir: vec3<f32>;
    var rimCol: vec3<f32>;
    var shadowK: f32 = 14f;
    var shKey: f32;
    var shRim: f32;
    var lit: vec3<f32> = vec3(0f);
    var skyIrr: vec3<f32>;
    var R_1: vec3<f32>;
    var skyRefl: vec3<f32>;
    var NdotV_1: f32;
    var fresnel: f32;
    var local_5: vec3<f32>;
    var benchBounce: vec3<f32>;
    var ambientDiff: vec3<f32>;
    var ambientSpec: vec3<f32>;
    var fog: f32;
    var q_1: vec2<f32>;
    var vig: f32;

    let _e13 = gl_FragCoord_1;
    let _e16 = u.res;
    let _e20 = u.res;
    uv_6 = ((_e13.xy - (0.5f * _e16.xy)) / vec2(_e20.y));
    let _e28 = u.time;
    gentleOrbit = (sin((_e28 * 0.16f)) * 0.07f);
    let _e35 = u.cam_mode;
    if (_e35 == 1i) {
        {
            let _e39 = gentleOrbit;
            ang_1 = (0.24f + (_e39 * 0.45f));
            ta = vec3<f32>(0.06f, 1.18f, 0.26f);
            let _e50 = ta;
            let _e51 = ang_1;
            let _e53 = dist_1;
            let _e56 = ang_1;
            let _e58 = dist_1;
            ro_4 = (_e50 + vec3<f32>((sin(_e51) * _e53), 0.08f, (cos(_e56) * _e58)));
            fl = 2.55f;
        }
    } else {
        {
            let _e64 = gentleOrbit;
            ang_2 = (0.44f + _e64);
            ta = vec3<f32>(0f, 0.84f, 0f);
            let _e73 = ta;
            let _e74 = ang_2;
            let _e76 = dist_2;
            let _e79 = ang_2;
            let _e81 = dist_2;
            ro_4 = (_e73 + vec3<f32>((sin(_e74) * _e76), 0.62f, (cos(_e79) * _e81)));
            fl = 1.95f;
        }
    }
    let _e86 = ta;
    let _e87 = ro_4;
    ww = normalize((_e86 - _e87));
    let _e91 = ww;
    uu = normalize(cross(_e91, vec3<f32>(0f, 1f, 0f)));
    let _e99 = uu;
    let _e100 = ww;
    vv = cross(_e99, _e100);
    let _e103 = uu;
    let _e104 = uv_6;
    let _e107 = vv;
    let _e108 = uv_6;
    let _e112 = ww;
    let _e113 = fl;
    rd_6 = normalize((((_e103 * _e104.x) + (_e107 * _e108.y)) + (_e112 * _e113)));
    let _e118 = rd_6;
    let _e119 = u.light_mode;
    let _e120 = sampleStudioSky(_e118, _e119);
    col_2 = _e120;
    let _e124 = ro_4;
    let _e125 = rd_6;
    let _e126 = maxT_2;
    let _e127 = raymarch(_e124, _e125, _e126);
    t_2 = _e127;
    let _e129 = t_2;
    let _e130 = maxT_2;
    if (_e129 < _e130) {
        {
            let _e132 = ro_4;
            let _e133 = rd_6;
            let _e134 = t_2;
            p_39 = (_e132 + (_e133 * _e134));
            let _e138 = p_39;
            let _e139 = mapHeroMat(_e138);
            heroInfo = _e139;
            let _e141 = heroInfo;
            dHero = _e141.x;
            let _e144 = heroInfo;
            matId_6 = _e144.y;
            let _e147 = p_39;
            let _e149 = dHero;
            isBench = (_e147.y <= (_e149 + 0.001f));
            let _e158 = isBench;
            if _e158 {
                {
                    N_8 = vec3<f32>(0f, 1f, 0f);
                    let _e163 = p_39;
                    let _e164 = u.light_mode;
                    evalBenchMaterial(_e163, _e164, (&albedo_4), (&roughness_4), (&F0_4));
                }
            } else {
                {
                    let _e171 = p_39;
                    let _e172 = calcHeroNormal(_e171);
                    N_8 = _e172;
                    let _e173 = p_39;
                    let _e174 = N_8;
                    let _e175 = matId_6;
                    let _e176 = perturbNormal(_e173, _e174, _e175);
                    N_8 = _e176;
                    let _e177 = p_39;
                    let _e178 = N_8;
                    let _e179 = matId_6;
                    evalHeroMaterial(_e177, _e178, _e179, (&albedo_4), (&roughness_4), (&F0_4));
                    let _e186 = u.light_mode;
                    if (_e186 == 1i) {
                        {
                            albedo_4 = vec3(0.45f);
                        }
                    }
                }
            }
            let _e191 = rd_6;
            V_2 = -(_e191);
            let _e194 = p_39;
            let _e195 = N_8;
            let _e196 = calcAO(_e194, _e195);
            ao = _e196;
            let _e206 = u.light_mode;
            if (_e206 == 1i) {
                {
                    keyDir_1 = vec3<f32>(-0.6017779f, 0.651926f, 0.46136305f);
                    keyCol = vec3(2.55f);
                    fillDir_1 = vec3<f32>(0.7807303f, 0.43145624f, 0.45200178f);
                    fillCol = vec3(0.68f);
                    rimDir = vec3<f32>(0.521672f, 0.56180066f, -0.64205784f);
                    rimCol = vec3(0.82f);
                }
            } else {
                let _e244 = u.light_mode;
                if (_e244 == 2i) {
                    {
                        keyDir_1 = vec3<f32>(-0.933349f, 0.24348234f, 0.26377252f);
                        keyCol = vec3<f32>(3.15f, 2.8980002f, 2.583f);
                        fillDir_1 = vec3<f32>(0.72097397f, 0.550744f, 0.42056814f);
                        fillCol = vec3<f32>(0.39519998f, 0.43679997f, 0.49919996f);
                        rimDir = vec3<f32>(0.4478998f, 0.64696634f, -0.6171064f);
                        rimCol = vec3<f32>(0.7056f, 0.684f, 0.648f);
                        shadowK = 18f;
                    }
                } else {
                    let _e307 = u.light_mode;
                    if (_e307 == 3i) {
                        {
                            keyDir_1 = vec3<f32>(-0.2595333f, 0.47913837f, -0.83849216f);
                            keyCol = vec3<f32>(3.35f, 3.1825f, 2.9145f);
                            fillDir_1 = vec3<f32>(0.2403367f, 0.36050507f, 0.90126264f);
                            fillCol = vec3<f32>(0.903f, 0.94499993f, 1.0185f);
                            rimDir = vec3<f32>(0.74208075f, 0.52146214f, -0.42118093f);
                            rimCol = vec3<f32>(1.15f, 1.081f, 0.9775f);
                            shadowK = 12f;
                        }
                    } else {
                        {
                            keyDir_1 = vec3<f32>(-0.6017779f, 0.651926f, 0.46136305f);
                            keyCol = vec3<f32>(2.68f, 2.5192f, 2.3048f);
                            fillDir_1 = vec3<f32>(0.7807303f, 0.43145624f, 0.45200178f);
                            fillCol = vec3<f32>(0.49919996f, 0.5504f, 0.6272f);
                            rimDir = vec3<f32>(0.521672f, 0.56180066f, -0.64205784f);
                            rimCol = vec3<f32>(0.88f, 0.83599997f, 0.7744f);
                        }
                    }
                }
            }
            let _e430 = p_39;
            let _e431 = N_8;
            let _e435 = keyDir_1;
            let _e437 = shadowK;
            let _e438 = softShadow((_e430 + (_e431 * 0.014f)), _e435, 8f, _e437);
            shKey = _e438;
            let _e440 = p_39;
            let _e441 = N_8;
            let _e445 = rimDir;
            let _e448 = softShadow((_e440 + (_e441 * 0.014f)), _e445, 7f, 10f);
            shRim = _e448;
            let _e453 = lit;
            let _e454 = N_8;
            let _e455 = V_2;
            let _e456 = keyDir_1;
            let _e457 = keyCol;
            let _e458 = albedo_4;
            let _e459 = roughness_4;
            let _e460 = F0_4;
            let _e461 = shadePBR(_e454, _e455, _e456, _e457, _e458, _e459, _e460);
            let _e462 = shKey;
            lit = (_e453 + (_e461 * _e462));
            let _e465 = lit;
            let _e466 = N_8;
            let _e467 = V_2;
            let _e468 = fillDir_1;
            let _e469 = fillCol;
            let _e470 = albedo_4;
            let _e471 = roughness_4;
            let _e472 = F0_4;
            let _e473 = shadePBR(_e466, _e467, _e468, _e469, _e470, _e471, _e472);
            let _e476 = ao;
            lit = (_e465 + (_e473 * (0.45f + (0.55f * _e476))));
            let _e481 = lit;
            let _e482 = N_8;
            let _e483 = V_2;
            let _e484 = rimDir;
            let _e485 = rimCol;
            let _e486 = albedo_4;
            let _e487 = roughness_4;
            let _e488 = F0_4;
            let _e489 = shadePBR(_e482, _e483, _e484, _e485, _e486, _e487, _e488);
            let _e490 = shRim;
            lit = (_e481 + (_e489 * _e490));
            let _e493 = N_8;
            let _e494 = u.light_mode;
            let _e495 = sampleStudioSky(_e493, _e494);
            skyIrr = _e495;
            let _e497 = V_2;
            let _e499 = N_8;
            R_1 = reflect(-(_e497), _e499);
            let _e502 = R_1;
            let _e503 = u.light_mode;
            let _e504 = sampleStudioSky(_e502, _e503);
            skyRefl = _e504;
            let _e506 = N_8;
            let _e507 = V_2;
            NdotV_1 = max(dot(_e506, _e507), 0.001f);
            let _e512 = F0_4;
            let _e514 = F0_4;
            let _e517 = NdotV_1;
            let _e523 = roughness_4;
            fresnel = (_e512 + (((1f - _e514) * pow((1f - _e517), 5f)) * (1f - (_e523 * 0.72f))));
            let _e530 = u.light_mode;
            if (_e530 == 1i) {
                local_5 = vec3(0.26f);
            } else {
                local_5 = vec3<f32>(0.3f, 0.25f, 0.21f);
            }
            let _e540 = local_5;
            let _e543 = p_39;
            let _e550 = N_8;
            benchBounce = ((_e540 * smoothstep(1.2f, 0f, _e543.y)) * max(0f, (0.5f - (0.5f * _e550.y))));
            let _e557 = skyIrr;
            let _e560 = benchBounce;
            let _e564 = albedo_4;
            let _e566 = ao;
            ambientDiff = ((((_e557 * 0.58f) + (_e560 * 0.35f)) * _e564) * _e566);
            let _e569 = skyRefl;
            let _e570 = fresnel;
            let _e573 = roughness_4;
            let _e578 = ao;
            ambientSpec = ((((_e569 * _e570) * (1f - (_e573 * 0.75f))) * _e578) * 0.65f);
            let _e583 = lit;
            let _e584 = ambientDiff;
            let _e586 = ambientSpec;
            col_2 = ((_e583 + _e584) + _e586);
            let _e588 = isBench;
            if _e588 {
                {
                    let _e592 = t_2;
                    let _e594 = t_2;
                    fog = (1f - exp(((-0.0065f * _e592) * _e594)));
                    let _e599 = col_2;
                    let _e600 = rd_6;
                    let _e601 = u.light_mode;
                    let _e602 = sampleStudioSky(_e600, _e601);
                    let _e603 = fog;
                    col_2 = mix(_e599, _e602, vec3(clamp(_e603, 0f, 1f)));
                }
            }
        }
    }
    let _e609 = col_2;
    col_2 = (_e609 * 1.04f);
    let _e612 = col_2;
    let _e613 = acesFilm(_e612);
    col_2 = _e613;
    let _e614 = gl_FragCoord_1;
    let _e616 = u.res;
    q_1 = (_e614.xy / _e616.xy);
    let _e623 = q_1;
    let _e626 = q_1;
    let _e630 = q_1;
    let _e635 = q_1;
    vig = (0.88f + (0.12f * pow(((((16f * _e623.x) * _e626.y) * (1f - _e630.x)) * (1f - _e635.y)), 0.18f)));
    let _e644 = col_2;
    let _e645 = vig;
    col_2 = (_e644 * _e645);
    let _e647 = u.light_mode;
    if (_e647 == 1i) {
        {
            let _e650 = col_2;
            col_2 = vec3(dot(_e650, vec3<f32>(0.2126f, 0.7152f, 0.0722f)));
        }
    }
    let _e657 = col_2;
    col_2 = pow(max(_e657, vec3(0f)), vec3(0.45454544f));
    let _e666 = col_2;
    fragColor = vec4<f32>(_e666.x, _e666.y, _e666.z, 1f);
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
