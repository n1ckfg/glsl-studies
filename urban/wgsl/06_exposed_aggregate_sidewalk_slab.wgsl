// Ported from urban/lib/06_exposed_aggregate_sidewalk_slab.glsl via the naga GLSL frontend (v31) and
// adapted to the tools/wgsl harness Uniforms block: y flipped for WebGPU,
// strict grayscale forced in light_mode==1. Provenance in credit.md.


struct SurfaceInfo {
    heightDelta: f32,
    aggMask: f32,
    pebbleMask: f32,
    pebbleId: f32,
    pebbleR: f32,
    pebbleSeed: f32,
    grooveMask: f32,
}

struct FragmentOutput {
    @location(0) fragColor: vec4<f32>,
}

const PI: f32 = 3.1415927f;
const SLAB_HALF: vec3<f32> = vec3<f32>(0.68f, 0.1f, 0.68f);
const SLAB_TOP: f32 = 0.2f;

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
    let _e16 = p_1;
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

fn hash22_(p_2: vec2<f32>) -> vec2<f32> {
    var p_3: vec2<f32>;
    var p3_1: vec3<f32>;

    p_3 = p_2;
    let _e16 = p_3;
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

fn hash32_(p_4: vec2<f32>) -> vec3<f32> {
    var p_5: vec2<f32>;
    var p3_2: vec3<f32>;

    p_5 = p_4;
    let _e16 = p_5;
    p3_2 = fract((vec3<f32>(_e16.xyx) * vec3<f32>(0.1031f, 0.103f, 0.0973f)));
    let _e26 = p3_2;
    let _e27 = p3_2;
    let _e28 = p3_2;
    p3_2 = (_e26 + vec3(dot(_e27, (_e28.yxz + vec3(33.33f)))));
    let _e36 = p3_2;
    let _e38 = p3_2;
    let _e41 = p3_2;
    return fract(((_e36.xxy + _e38.yzz) * _e41.zyx));
}

fn valueNoise2D(p_6: vec2<f32>) -> f32 {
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
    var rot: mat2x2<f32> = mat2x2<f32>(vec2<f32>(0.8f, -0.6f), vec2<f32>(0.6f, 0.8f));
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
            let _e41 = valueNoise2D(_e40);
            v = (_e38 + (_e39 * _e41));
            let _e44 = rot;
            let _e45 = p_9;
            p_9 = (((_e44 * _e45) * 2.03f) + vec2<f32>(17.1f, 31.7f));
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

fn valueNoise3D(p_10: vec3<f32>) -> f32 {
    var p_11: vec3<f32>;
    var i_2: vec3<f32>;
    var f_1: vec3<f32>;
    var u_1: vec3<f32>;
    var n00_: f32;
    var n10_: f32;
    var n01_: f32;
    var n11_: f32;
    var nz0_: f32;
    var m00_: f32;
    var m10_: f32;
    var m01_: f32;
    var m11_: f32;
    var nz1_: f32;

    p_11 = p_10;
    let _e16 = p_11;
    i_2 = floor(_e16);
    let _e19 = p_11;
    f_1 = fract(_e19);
    let _e22 = f_1;
    let _e23 = f_1;
    let _e27 = f_1;
    u_1 = ((_e22 * _e23) * (vec3(3f) - (2f * _e27)));
    let _e33 = i_2;
    let _e35 = i_2;
    let _e41 = hash12_((_e33.xy + vec2((_e35.z * 37f))));
    n00_ = _e41;
    let _e43 = i_2;
    let _e49 = i_2;
    let _e55 = hash12_(((_e43.xy + vec2<f32>(1f, 0f)) + vec2((_e49.z * 37f))));
    n10_ = _e55;
    let _e57 = i_2;
    let _e63 = i_2;
    let _e69 = hash12_(((_e57.xy + vec2<f32>(0f, 1f)) + vec2((_e63.z * 37f))));
    n01_ = _e69;
    let _e71 = i_2;
    let _e77 = i_2;
    let _e83 = hash12_(((_e71.xy + vec2<f32>(1f, 1f)) + vec2((_e77.z * 37f))));
    n11_ = _e83;
    let _e85 = n00_;
    let _e86 = n10_;
    let _e87 = u_1;
    let _e90 = n01_;
    let _e91 = n11_;
    let _e92 = u_1;
    let _e95 = u_1;
    nz0_ = mix(mix(_e85, _e86, _e87.x), mix(_e90, _e91, _e92.x), _e95.y);
    let _e99 = i_2;
    let _e101 = i_2;
    let _e109 = hash12_((_e99.xy + vec2(((_e101.z + 1f) * 37f))));
    m00_ = _e109;
    let _e111 = i_2;
    let _e117 = i_2;
    let _e125 = hash12_(((_e111.xy + vec2<f32>(1f, 0f)) + vec2(((_e117.z + 1f) * 37f))));
    m10_ = _e125;
    let _e127 = i_2;
    let _e133 = i_2;
    let _e141 = hash12_(((_e127.xy + vec2<f32>(0f, 1f)) + vec2(((_e133.z + 1f) * 37f))));
    m01_ = _e141;
    let _e143 = i_2;
    let _e149 = i_2;
    let _e157 = hash12_(((_e143.xy + vec2<f32>(1f, 1f)) + vec2(((_e149.z + 1f) * 37f))));
    m11_ = _e157;
    let _e159 = m00_;
    let _e160 = m10_;
    let _e161 = u_1;
    let _e164 = m01_;
    let _e165 = m11_;
    let _e166 = u_1;
    let _e169 = u_1;
    nz1_ = mix(mix(_e159, _e160, _e161.x), mix(_e164, _e165, _e166.x), _e169.y);
    let _e173 = nz0_;
    let _e174 = nz1_;
    let _e175 = u_1;
    return mix(_e173, _e174, _e175.z);
}

fn rot2_(a_2: f32) -> mat2x2<f32> {
    var a_3: f32;
    var c_1: f32;
    var s: f32;

    a_3 = a_2;
    let _e16 = a_3;
    c_1 = cos(_e16);
    let _e19 = a_3;
    s = sin(_e19);
    let _e22 = c_1;
    let _e23 = s;
    let _e25 = s;
    let _e26 = c_1;
    return mat2x2<f32>(vec2<f32>(_e22, -(_e23)), vec2<f32>(_e25, _e26));
}

fn sdRoundedBox(p_12: vec3<f32>, b_1: vec3<f32>, r: f32) -> f32 {
    var p_13: vec3<f32>;
    var b_2: vec3<f32>;
    var r_1: f32;
    var q: vec3<f32>;

    p_13 = p_12;
    b_2 = b_1;
    r_1 = r;
    let _e20 = p_13;
    let _e22 = b_2;
    let _e24 = r_1;
    q = ((abs(_e20) - _e22) + vec3(_e24));
    let _e28 = q;
    let _e33 = q;
    let _e35 = q;
    let _e37 = q;
    let _e44 = r_1;
    return ((length(max(_e28, vec3(0f))) + min(max(_e33.x, max(_e35.y, _e37.z)), 0f)) - _e44);
}

fn sdBox2D(p_14: vec2<f32>, b_3: vec2<f32>, r_2: f32) -> f32 {
    var p_15: vec2<f32>;
    var b_4: vec2<f32>;
    var r_3: f32;
    var q_1: vec2<f32>;

    p_15 = p_14;
    b_4 = b_3;
    r_3 = r_2;
    let _e20 = p_15;
    let _e22 = b_4;
    let _e24 = r_3;
    q_1 = ((abs(_e20) - _e22) + vec2(_e24));
    let _e28 = q_1;
    let _e33 = q_1;
    let _e35 = q_1;
    let _e41 = r_3;
    return ((length(max(_e28, vec2(0f))) + min(max(_e33.x, _e35.y), 0f)) - _e41);
}

fn grooveDepth(ax: f32, halfW: f32, depth: f32) -> f32 {
    var ax_1: f32;
    var halfW_1: f32;
    var depth_1: f32;
    var u_2: f32;
    var v_1: f32;
    var shoulder: f32;

    ax_1 = ax;
    halfW_1 = halfW;
    depth_1 = depth;
    let _e20 = ax_1;
    let _e21 = halfW_1;
    u_2 = (_e20 / _e21);
    let _e24 = u_2;
    if (_e24 >= 1f) {
        return 0f;
    }
    let _e28 = u_2;
    let _e29 = u_2;
    v_1 = ((sqrt(((_e28 * _e29) + 0.045f)) - 0.212132f) / 0.81012046f);
    let _e44 = u_2;
    shoulder = smoothstep(1f, 0.62f, _e44);
    let _e47 = depth_1;
    let _e49 = v_1;
    let _e52 = shoulder;
    return ((_e47 * (1f - _e49)) * _e52);
}

fn panelSDF(xz: vec2<f32>) -> f32 {
    var xz_1: vec2<f32>;
    var q_2: vec2<f32>;

    xz_1 = xz;
    let _e16 = xz_1;
    let _e21 = xz_1;
    q_2 = vec2<f32>((abs(_e16.x) - 0.318f), _e21.y);
    let _e25 = q_2;
    let _e30 = sdBox2D(_e25, vec2<f32>(0.248f, 0.562f), 0.014f);
    return _e30;
}

fn evalPebbleLayer(xz_2: vec2<f32>, scale: f32, offset: vec2<f32>, radMin: f32, radMax: f32) -> vec4<f32> {
    var xz_3: vec2<f32>;
    var scale_1: f32;
    var offset_1: vec2<f32>;
    var radMin_1: f32;
    var radMax_1: f32;
    var uv: vec2<f32>;
    var baseCell: vec2<f32>;
    var bestH: f32 = 0f;
    var bestId: f32 = 0f;
    var bestR: f32 = 1f;
    var bestSeed: f32 = 0f;
    var j: i32 = -1i;
    var i_3: i32;
    var cell: vec2<f32>;
    var rnd: vec3<f32>;
    var rnd2_: vec2<f32>;
    var center: vec2<f32>;
    var d_1: vec2<f32>;
    var ang: f32;
    var q_3: vec2<f32>;
    var rx: f32;
    var rz: f32;
    var e: vec2<f32>;
    var asym: f32;
    var r2_: f32;
    var dome: f32;
    var h: f32;

    xz_3 = xz_2;
    scale_1 = scale;
    offset_1 = offset;
    radMin_1 = radMin;
    radMax_1 = radMax;
    let _e24 = xz_3;
    let _e25 = scale_1;
    let _e27 = offset_1;
    uv = ((_e24 * _e25) + _e27);
    let _e30 = uv;
    baseCell = floor(_e30);
    loop {
        let _e44 = j;
        if !((_e44 <= 1i)) {
            break;
        }
        {
            i_3 = -1i;
            loop {
                let _e54 = i_3;
                if !((_e54 <= 1i)) {
                    break;
                }
                {
                    let _e61 = baseCell;
                    let _e62 = i_3;
                    let _e64 = j;
                    cell = (_e61 + vec2<f32>(f32(_e62), f32(_e64)));
                    let _e69 = cell;
                    let _e70 = offset_1;
                    let _e74 = hash32_((_e69 + (_e70 * 0.37f)));
                    rnd = _e74;
                    let _e76 = cell;
                    let _e83 = hash22_(((_e76 * 1.31f) + vec2<f32>(7.3f, 19.1f)));
                    rnd2_ = _e83;
                    let _e85 = cell;
                    let _e90 = rnd;
                    center = ((_e85 + vec2(0.18f)) + (0.64f * _e90.xy));
                    let _e95 = uv;
                    let _e96 = center;
                    d_1 = (_e95 - _e96);
                    let _e99 = rnd;
                    ang = (_e99.z * PI);
                    let _e103 = ang;
                    let _e104 = rot2_(_e103);
                    let _e105 = d_1;
                    q_3 = (_e104 * _e105);
                    let _e108 = radMin_1;
                    let _e109 = radMax_1;
                    let _e110 = rnd2_;
                    rx = mix(_e108, _e109, _e110.x);
                    let _e114 = rx;
                    let _e117 = rnd2_;
                    rz = (_e114 * mix(0.62f, 0.94f, _e117.y));
                    let _e122 = q_3;
                    let _e123 = rx;
                    let _e124 = rz;
                    e = (_e122 / vec2<f32>(_e123, _e124));
                    let _e130 = e;
                    let _e132 = e;
                    let _e137 = rnd;
                    asym = (1f + (0.08f * sin(((atan2(_e130.y, _e132.x) * 3f) + (_e137.z * 6.283f)))));
                    let _e146 = e;
                    let _e147 = e;
                    let _e149 = asym;
                    r2_ = (dot(_e146, _e147) * _e149);
                    let _e152 = r2_;
                    if (_e152 < 1f) {
                        {
                            let _e156 = r2_;
                            dome = ((sqrt(((1f - _e156) + 0.05f)) - 0.2236068f) / 0.8010882f);
                            let _e169 = dome;
                            dome = pow(clamp(_e169, 0f, 1f), 0.72f);
                            let _e175 = dome;
                            let _e178 = rnd;
                            let _e182 = rnd2_;
                            h = (_e175 * mix(0.74f, 1.08f, fract(((_e178.x * 13.7f) + (_e182.y * 5.3f)))));
                            let _e191 = h;
                            let _e192 = bestH;
                            if (_e191 > _e192) {
                                {
                                    let _e194 = h;
                                    bestH = _e194;
                                    let _e195 = rnd;
                                    let _e199 = rnd2_;
                                    bestId = fract(((_e195.z * 7.13f) + (_e199.x * 3.71f)));
                                    let _e205 = r2_;
                                    bestR = sqrt(_e205);
                                    let _e207 = rnd2_;
                                    bestSeed = _e207.y;
                                }
                            }
                        }
                    }
                }
                continuing {
                    let _e58 = i_3;
                    i_3 = (_e58 + 1i);
                }
            }
        }
        continuing {
            let _e48 = j;
            j = (_e48 + 1i);
        }
    }
    let _e209 = bestH;
    let _e210 = bestId;
    let _e211 = bestR;
    let _e212 = bestSeed;
    return vec4<f32>(_e209, _e210, _e211, _e212);
}

fn evalTopSurface(xz_4: vec2<f32>) -> SurfaceInfo {
    var xz_5: vec2<f32>;
    var info: SurfaceInfo;
    var gDepth: f32;
    var dP: f32;
    var aggMask: f32;
    var trowel: f32;
    var mortarMicro: f32;
    var bedRecess: f32;
    var p1_: vec4<f32>;
    var p2_: vec4<f32>;
    var h1_: f32;
    var h2_: f32;
    var pebbleH: f32;
    var useP1_: bool;
    var local: f32;
    var local_1: f32;
    var local_2: f32;
    var edgeKeep: f32;
    var aggDelta: f32;

    xz_5 = xz_4;
    info.heightDelta = 0f;
    info.aggMask = 0f;
    info.pebbleMask = 0f;
    info.pebbleId = 0f;
    info.pebbleR = 1f;
    info.pebbleSeed = 0f;
    info.grooveMask = 0f;
    let _e31 = xz_5;
    let _e36 = grooveDepth(abs(_e31.x), 0.0175f, 0.0165f);
    gDepth = _e36;
    let _e39 = gDepth;
    info.grooveMask = clamp((_e39 / 0.0165f), 0f, 1f);
    let _e46 = info;
    let _e48 = gDepth;
    info.heightDelta = (_e46.heightDelta - _e48);
    let _e50 = xz_5;
    let _e51 = panelSDF(_e50);
    dP = _e51;
    let _e56 = dP;
    aggMask = smoothstep(0.005f, -0.006f, _e56);
    let _e60 = aggMask;
    info.aggMask = _e60;
    let _e61 = xz_5;
    let _e68 = fbm2_(((_e61 * 6.5f) + vec2<f32>(2.3f, 5.1f)));
    trowel = ((_e68 - 0.5f) * 0.0009f);
    let _e75 = info;
    let _e77 = trowel;
    let _e79 = aggMask;
    info.heightDelta = (_e75.heightDelta + (_e77 * (1f - _e79)));
    let _e83 = aggMask;
    if (_e83 > 0.001f) {
        {
            let _e86 = xz_5;
            let _e89 = fbm2_((_e86 * 58f));
            mortarMicro = ((_e89 - 0.5f) * 0.0011f);
            let _e97 = mortarMicro;
            bedRecess = (-0.0096f + _e97);
            let _e100 = xz_5;
            let _e107 = evalPebbleLayer(_e100, 18.5f, vec2<f32>(3.7f, 8.2f), 0.34f, 0.47f);
            p1_ = _e107;
            let _e109 = xz_5;
            let _e116 = evalPebbleLayer(_e109, 31f, vec2<f32>(19.4f, 4.9f), 0.3f, 0.44f);
            p2_ = _e116;
            let _e118 = p1_;
            h1_ = (_e118.x * 0.0132f);
            let _e123 = p2_;
            h2_ = (_e123.x * 0.0086f);
            let _e128 = h1_;
            let _e129 = h2_;
            pebbleH = max(_e128, _e129);
            let _e132 = h1_;
            let _e133 = h2_;
            useP1_ = (_e132 >= _e133);
            let _e137 = useP1_;
            if _e137 {
                let _e138 = p1_;
                local = _e138.y;
            } else {
                let _e140 = p2_;
                local = _e140.y;
            }
            let _e143 = local;
            info.pebbleId = _e143;
            let _e145 = useP1_;
            if _e145 {
                let _e146 = p1_;
                local_1 = _e146.z;
            } else {
                let _e148 = p2_;
                local_1 = _e148.z;
            }
            let _e151 = local_1;
            info.pebbleR = _e151;
            let _e153 = useP1_;
            if _e153 {
                let _e154 = p1_;
                local_2 = _e154.w;
            } else {
                let _e156 = p2_;
                local_2 = _e156.w;
            }
            let _e159 = local_2;
            info.pebbleSeed = _e159;
            let _e163 = dP;
            edgeKeep = smoothstep(0.002f, -0.014f, _e163);
            let _e166 = pebbleH;
            let _e167 = edgeKeep;
            pebbleH = (_e166 * _e167);
            let _e172 = pebbleH;
            let _e174 = aggMask;
            info.pebbleMask = (smoothstep(0.0006f, 0.0024f, _e172) * _e174);
            let _e176 = bedRecess;
            let _e177 = pebbleH;
            aggDelta = (_e176 + _e177);
            let _e181 = info;
            let _e183 = aggDelta;
            let _e184 = aggMask;
            info.heightDelta = (_e181.heightDelta + (_e183 * _e184));
        }
    }
    let _e187 = info;
    return _e187;
}

fn mapHero(p_16: vec3<f32>) -> f32 {
    var p_17: vec3<f32>;
    var q_4: vec3<f32>;
    var taper: f32;
    var b_5: vec3<f32>;
    var dBox: f32;
    var sideMask: f32;
    var sideTex: f32;
    var topWeight: f32;
    var surf: SurfaceInfo;

    p_17 = p_16;
    let _e16 = p_17;
    q_4 = (_e16 - vec3<f32>(0f, 0.1f, 0f));
    let _e26 = p_17;
    taper = ((_e26.y - 0.1f) * 0.012f);
    let _e36 = taper;
    let _e38 = taper;
    b_5 = (SLAB_HALF - vec3<f32>(_e36, 0f, _e38));
    let _e42 = q_4;
    let _e43 = b_5;
    let _e45 = sdRoundedBox(_e42, _e43, 0.011f);
    dBox = _e45;
    let _e47 = dBox;
    if (_e47 > 0.05f) {
        {
            let _e50 = dBox;
            return (_e50 - 0.012f);
        }
    }
    let _e55 = p_17;
    let _e60 = p_17;
    sideMask = (smoothstep(0.185f, 0.145f, _e55.y) * smoothstep(0.008f, 0.025f, _e60.y));
    let _e65 = p_17;
    let _e68 = valueNoise3D((_e65 * 32f));
    sideTex = ((_e68 - 0.5f) * 0.0009f);
    let _e74 = dBox;
    let _e75 = sideTex;
    let _e76 = sideMask;
    dBox = (_e74 + (_e75 * _e76));
    let _e81 = p_17;
    topWeight = smoothstep(0.145f, 0.19f, _e81.y);
    let _e85 = topWeight;
    if (_e85 > 0.001f) {
        {
            let _e88 = p_17;
            let _e90 = evalTopSurface(_e88.xz);
            surf = _e90;
            let _e92 = dBox;
            let _e93 = surf;
            let _e95 = topWeight;
            dBox = (_e92 - (_e93.heightDelta * _e95));
        }
    }
    let _e98 = dBox;
    return _e98;
}

fn mapScene(p_18: vec3<f32>) -> f32 {
    var p_19: vec3<f32>;
    var dHero: f32;
    var dBench: f32;

    p_19 = p_18;
    let _e16 = p_19;
    let _e17 = mapHero(_e16);
    dHero = _e17;
    let _e19 = p_19;
    dBench = _e19.y;
    let _e22 = dHero;
    let _e23 = dBench;
    return min(_e22, _e23);
}

fn calcNormal(p_20: vec3<f32>) -> vec3<f32> {
    var p_21: vec3<f32>;
    var e_1: f32 = 0.001f;
    var k: vec2<f32> = vec2<f32>(1f, -1f);

    p_21 = p_20;
    let _e23 = k;
    let _e25 = p_21;
    let _e26 = k;
    let _e28 = e_1;
    let _e31 = mapScene((_e25 + (_e26.xyy * _e28)));
    let _e33 = k;
    let _e35 = p_21;
    let _e36 = k;
    let _e38 = e_1;
    let _e41 = mapScene((_e35 + (_e36.yyx * _e38)));
    let _e44 = k;
    let _e46 = p_21;
    let _e47 = k;
    let _e49 = e_1;
    let _e52 = mapScene((_e46 + (_e47.yxy * _e49)));
    let _e55 = k;
    let _e57 = p_21;
    let _e58 = k;
    let _e60 = e_1;
    let _e63 = mapScene((_e57 + (_e58.xxx * _e60)));
    return normalize(((((_e23.xyy * _e31) + (_e33.yyx * _e41)) + (_e44.yxy * _e52)) + (_e55.xxx * _e63)));
}

fn calcSoftShadow(ro: vec3<f32>, rd: vec3<f32>, tMax: f32, k_1: f32) -> f32 {
    var ro_1: vec3<f32>;
    var rd_1: vec3<f32>;
    var tMax_1: f32;
    var k_2: f32;
    var res: f32 = 1f;
    var t: f32 = 0.025f;
    var i_4: i32 = 0i;
    var h_1: f32;

    ro_1 = ro;
    rd_1 = rd;
    tMax_1 = tMax;
    k_2 = k_1;
    loop {
        let _e28 = i_4;
        if !((_e28 < 64i)) {
            break;
        }
        {
            let _e35 = ro_1;
            let _e36 = rd_1;
            let _e37 = t;
            let _e40 = mapHero((_e35 + (_e36 * _e37)));
            h_1 = _e40;
            let _e42 = res;
            let _e43 = k_2;
            let _e44 = h_1;
            let _e46 = t;
            res = min(_e42, ((_e43 * _e44) / _e46));
            let _e49 = res;
            let _e52 = t;
            let _e53 = tMax_1;
            if ((_e49 < 0.002f) || (_e52 > _e53)) {
                break;
            }
            let _e56 = t;
            let _e57 = h_1;
            t = (_e56 + max(_e57, 0.015f));
        }
        continuing {
            let _e32 = i_4;
            i_4 = (_e32 + 1i);
        }
    }
    let _e61 = res;
    return clamp(_e61, 0f, 1f);
}

fn calcAO(p_22: vec3<f32>, n: vec3<f32>) -> f32 {
    var p_23: vec3<f32>;
    var n_1: vec3<f32>;
    var occ: f32 = 0f;
    var sca: f32 = 1f;
    var i_5: i32 = 0i;
    var h_2: f32;
    var d_2: f32;

    p_23 = p_22;
    n_1 = n;
    loop {
        let _e24 = i_5;
        if !((_e24 < 5i)) {
            break;
        }
        {
            let _e33 = i_5;
            h_2 = (0.008f + (0.026f * f32(_e33)));
            let _e38 = p_23;
            let _e39 = n_1;
            let _e40 = h_2;
            let _e43 = mapScene((_e38 + (_e39 * _e40)));
            d_2 = _e43;
            let _e45 = occ;
            let _e46 = h_2;
            let _e47 = d_2;
            let _e49 = sca;
            occ = (_e45 + ((_e46 - _e47) * _e49));
            let _e52 = sca;
            sca = (_e52 * 0.68f);
        }
        continuing {
            let _e28 = i_5;
            i_5 = (_e28 + 1i);
        }
    }
    let _e57 = occ;
    return clamp((1f - (3.2f * _e57)), 0.08f, 1f);
}

fn sampleStudioEnv(rd_2: vec3<f32>, lightMode: i32) -> vec3<f32> {
    var rd_3: vec3<f32>;
    var lightMode_1: i32;
    var y: f32;
    var local_3: vec3<f32>;
    var baseLow: vec3<f32>;
    var local_4: vec3<f32>;
    var baseMid: vec3<f32>;
    var local_5: vec3<f32>;
    var baseHigh: vec3<f32>;
    var col: vec3<f32>;
    var sb1Dir: vec3<f32> = vec3<f32>(0.452885f, 0.7850007f, 0.42269266f);
    var sb1_: f32;
    var local_6: vec3<f32>;
    var local_7: vec3<f32>;
    var local_8: vec3<f32>;
    var sb1Col: vec3<f32>;
    var sb2Dir: vec3<f32> = vec3<f32>(-0.74208075f, 0.52146214f, 0.42118093f);
    var sb2_: f32;
    var local_9: vec3<f32>;
    var sb2Col: vec3<f32>;
    var sb3Dir: vec3<f32> = vec3<f32>(-0.20064309f, 0.56180066f, -0.80257237f);
    var sb3_: f32;
    var local_10: vec3<f32>;
    var sb3Col: vec3<f32>;
    var local_11: f32;
    var negFlag1_: f32;
    var negFlag2_: f32;

    rd_3 = rd_2;
    lightMode_1 = lightMode;
    let _e18 = rd_3;
    y = clamp(_e18.y, -1f, 1f);
    let _e25 = lightMode_1;
    if (_e25 == 1i) {
        local_3 = vec3(0.07f);
    } else {
        local_3 = vec3<f32>(0.065f, 0.07f, 0.078f);
    }
    let _e35 = local_3;
    baseLow = _e35;
    let _e37 = lightMode_1;
    if (_e37 == 1i) {
        local_4 = vec3(0.16f);
    } else {
        local_4 = vec3<f32>(0.15f, 0.16f, 0.175f);
    }
    let _e47 = local_4;
    baseMid = _e47;
    let _e49 = lightMode_1;
    if (_e49 == 1i) {
        local_5 = vec3(0.26f);
    } else {
        local_5 = vec3<f32>(0.24f, 0.25f, 0.27f);
    }
    let _e59 = local_5;
    baseHigh = _e59;
    let _e61 = baseLow;
    let _e62 = baseMid;
    let _e66 = y;
    col = mix(_e61, _e62, vec3(smoothstep(-0.15f, 0.18f, _e66)));
    let _e71 = col;
    let _e72 = baseHigh;
    let _e75 = y;
    col = mix(_e71, _e72, vec3(smoothstep(0.18f, 0.85f, _e75)));
    let _e89 = lightMode_1;
    if (_e89 == 2i) {
        sb1Dir = vec3<f32>(0.87140286f, 0.30397776f, 0.38503847f);
    }
    let _e101 = lightMode_1;
    if (_e101 == 3i) {
        sb1Dir = vec3<f32>(-0.3010859f, 0.48173738f, -0.822968f);
    }
    let _e117 = rd_3;
    let _e118 = sb1Dir;
    sb1_ = smoothstep(0.76f, 0.94f, dot(_e117, _e118));
    let _e122 = lightMode_1;
    if (_e122 == 1i) {
        local_8 = vec3(2.8f);
    } else {
        let _e127 = lightMode_1;
        if (_e127 == 2i) {
            local_7 = vec3<f32>(3f, 2.82f, 2.58f);
        } else {
            let _e134 = lightMode_1;
            if (_e134 == 3i) {
                local_6 = vec3<f32>(3.1f, 3.02f, 2.9f);
            } else {
                local_6 = vec3<f32>(2.95f, 2.82f, 2.65f);
            }
            let _e146 = local_6;
            local_7 = _e146;
        }
        let _e148 = local_7;
        local_8 = _e148;
    }
    let _e150 = local_8;
    sb1Col = _e150;
    let _e152 = col;
    let _e153 = sb1Col;
    let _e154 = sb1_;
    col = (_e152 + (_e153 * _e154));
    let _e170 = rd_3;
    let _e171 = sb2Dir;
    sb2_ = smoothstep(0.78f, 0.95f, dot(_e170, _e171));
    let _e175 = lightMode_1;
    if (_e175 == 1i) {
        local_9 = vec3(0.95f);
    } else {
        local_9 = vec3<f32>(0.82f, 0.92f, 1.06f);
    }
    let _e185 = local_9;
    sb2Col = _e185;
    let _e187 = col;
    let _e188 = sb2Col;
    let _e189 = sb2_;
    col = (_e187 + (_e188 * _e189));
    let _e206 = rd_3;
    let _e207 = sb3Dir;
    sb3_ = smoothstep(0.82f, 0.96f, dot(_e206, _e207));
    let _e211 = lightMode_1;
    if (_e211 == 1i) {
        local_10 = vec3(1.15f);
    } else {
        local_10 = vec3<f32>(1.1f, 1.14f, 1.2f);
    }
    let _e221 = local_10;
    sb3Col = _e221;
    let _e223 = col;
    let _e224 = sb3Col;
    let _e225 = sb3_;
    let _e227 = lightMode_1;
    if (_e227 == 3i) {
        local_11 = 1.55f;
    } else {
        local_11 = 0.7f;
    }
    let _e233 = local_11;
    col = (_e223 + ((_e224 * _e225) * _e233));
    let _e238 = rd_3;
    negFlag1_ = smoothstep(0.6f, 0.85f, dot(_e238, vec3<f32>(-0.88154405f, 0.14024565f, -0.45078957f)));
    let _e255 = rd_3;
    negFlag2_ = smoothstep(0.66f, 0.89f, dot(_e255, vec3<f32>(0.8459425f, 0.10070744f, -0.52367866f)));
    let _e269 = col;
    let _e272 = negFlag1_;
    col = (_e269 * (1f - (0.78f * _e272)));
    let _e276 = col;
    let _e279 = negFlag2_;
    col = (_e276 * (1f - (0.7f * _e279)));
    let _e283 = col;
    return max(_e283, vec3(0.02f));
}

fn D_GGX(NoH: f32, a_4: f32) -> f32 {
    var NoH_1: f32;
    var a_5: f32;
    var a2_: f32;
    var d_3: f32;

    NoH_1 = NoH;
    a_5 = a_4;
    let _e18 = a_5;
    let _e19 = a_5;
    a2_ = (_e18 * _e19);
    let _e22 = NoH_1;
    let _e23 = NoH_1;
    let _e25 = a2_;
    d_3 = (((_e22 * _e23) * (_e25 - 1f)) + 1f);
    let _e32 = a2_;
    let _e33 = d_3;
    let _e35 = d_3;
    return (_e32 / (((PI * _e33) * _e35) + 0.000001f));
}

fn G_SchlickGGX(NoV: f32, k_3: f32) -> f32 {
    var NoV_1: f32;
    var k_4: f32;

    NoV_1 = NoV;
    k_4 = k_3;
    let _e18 = NoV_1;
    let _e19 = NoV_1;
    let _e21 = k_4;
    let _e24 = k_4;
    return (_e18 / (((_e19 * (1f - _e21)) + _e24) + 0.000001f));
}

fn G_Smith(NoV_2: f32, NoL: f32, r_4: f32) -> f32 {
    var NoV_3: f32;
    var NoL_1: f32;
    var r_5: f32;
    var k_5: f32;

    NoV_3 = NoV_2;
    NoL_1 = NoL;
    r_5 = r_4;
    let _e20 = r_5;
    k_5 = (_e20 + 1f);
    let _e24 = k_5;
    let _e25 = k_5;
    k_5 = ((_e24 * _e25) * 0.125f);
    let _e29 = NoV_3;
    let _e30 = k_5;
    let _e31 = G_SchlickGGX(_e29, _e30);
    let _e32 = NoL_1;
    let _e33 = k_5;
    let _e34 = G_SchlickGGX(_e32, _e33);
    return (_e31 * _e34);
}

fn F_Schlick(cosTheta: f32, F0_: vec3<f32>) -> vec3<f32> {
    var cosTheta_1: f32;
    var F0_1: vec3<f32>;

    cosTheta_1 = cosTheta;
    F0_1 = F0_;
    let _e18 = F0_1;
    let _e20 = F0_1;
    let _e24 = cosTheta_1;
    return (_e18 + ((vec3(1f) - _e20) * pow(clamp((1f - _e24), 0f, 1f), 5f)));
}

fn evalDirectLight(N: vec3<f32>, V: vec3<f32>, L: vec3<f32>, lightCol: vec3<f32>, albedo: vec3<f32>, roughness: f32, F0_2: vec3<f32>, clearcoat: f32, clearcoatRough: f32) -> vec3<f32> {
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
    var NoV_4: f32;
    var H: vec3<f32>;
    var NoH_2: f32;
    var VoH: f32;
    var a_6: f32;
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
    var cF: vec3<f32>;
    var cSpec: vec3<f32>;

    N_1 = N;
    V_1 = V;
    L_1 = L;
    lightCol_1 = lightCol;
    albedo_1 = albedo;
    roughness_1 = roughness;
    F0_3 = F0_2;
    clearcoat_1 = clearcoat;
    clearcoatRough_1 = clearcoatRough;
    let _e32 = N_1;
    let _e33 = L_1;
    NoL_2 = max(dot(_e32, _e33), 0f);
    let _e38 = NoL_2;
    if (_e38 <= 0f) {
        return vec3(0f);
    }
    let _e43 = N_1;
    let _e44 = V_1;
    NoV_4 = max(dot(_e43, _e44), 0.001f);
    let _e49 = V_1;
    let _e50 = L_1;
    H = normalize((_e49 + _e50));
    let _e54 = N_1;
    let _e55 = H;
    NoH_2 = max(dot(_e54, _e55), 0f);
    let _e60 = V_1;
    let _e61 = H;
    VoH = max(dot(_e60, _e61), 0f);
    let _e66 = roughness_1;
    let _e67 = roughness_1;
    a_6 = max((_e66 * _e67), 0.002f);
    let _e72 = NoH_2;
    let _e73 = a_6;
    let _e74 = D_GGX(_e72, _e73);
    D = _e74;
    let _e76 = NoV_4;
    let _e77 = NoL_2;
    let _e78 = roughness_1;
    let _e79 = G_Smith(_e76, _e77, _e78);
    G = _e79;
    let _e81 = VoH;
    let _e82 = F0_3;
    let _e83 = F_Schlick(_e81, _e82);
    F = _e83;
    let _e85 = D;
    let _e86 = G;
    let _e88 = F;
    let _e91 = NoV_4;
    let _e93 = NoL_2;
    spec = (((_e85 * _e86) * _e88) / vec3((((4f * _e91) * _e93) + 0.0001f)));
    let _e101 = F;
    kD = (vec3(1f) - _e101);
    let _e105 = kD;
    let _e106 = albedo_1;
    diff = ((_e105 * _e106) / vec3(3.1415927f));
    let _e112 = diff;
    let _e113 = spec;
    let _e115 = lightCol_1;
    let _e117 = NoL_2;
    outCol = (((_e112 + _e113) * _e115) * _e117);
    let _e120 = clearcoat_1;
    if (_e120 > 0.001f) {
        {
            let _e123 = clearcoatRough_1;
            let _e124 = clearcoatRough_1;
            ca = max((_e123 * _e124), 0.0015f);
            let _e129 = NoH_2;
            let _e130 = ca;
            let _e131 = D_GGX(_e129, _e130);
            cD = _e131;
            let _e133 = NoV_4;
            let _e134 = NoL_2;
            let _e135 = clearcoatRough_1;
            let _e136 = G_Smith(_e133, _e134, _e135);
            cG = _e136;
            let _e138 = VoH;
            let _e141 = F_Schlick(_e138, vec3(0.065f));
            cF = _e141;
            let _e143 = cD;
            let _e144 = cG;
            let _e146 = cF;
            let _e149 = NoV_4;
            let _e151 = NoL_2;
            cSpec = (((_e143 * _e144) * _e146) / vec3((((4f * _e149) * _e151) + 0.0001f)));
            let _e158 = outCol;
            let _e160 = clearcoat_1;
            let _e161 = cF;
            let _e168 = clearcoat_1;
            let _e169 = cSpec;
            let _e171 = lightCol_1;
            let _e173 = NoL_2;
            outCol = ((_e158 * (1f - ((_e160 * _e161.x) * 0.55f))) + ((((_e168 * _e169) * _e171) * _e173) * 1.4f));
        }
    }
    let _e178 = outCol;
    return _e178;
}

fn pebbleBaseColor(id: f32, seed: f32, xz_6: vec2<f32>) -> vec3<f32> {
    var id_1: f32;
    var seed_1: f32;
    var xz_7: vec2<f32>;
    var vein: f32;
    var speck: f32;
    var col_1: vec3<f32>;
    var cA: vec3<f32> = vec3<f32>(0.28f, 0.135f, 0.045f);
    var cB: vec3<f32> = vec3<f32>(0.48f, 0.27f, 0.095f);
    var cA_1: vec3<f32> = vec3<f32>(0.045f, 0.055f, 0.072f);
    var cB_1: vec3<f32> = vec3<f32>(0.115f, 0.135f, 0.165f);
    var cA_2: vec3<f32> = vec3<f32>(0.32f, 0.145f, 0.135f);
    var cB_2: vec3<f32> = vec3<f32>(0.5f, 0.29f, 0.26f);
    var cA_3: vec3<f32> = vec3<f32>(0.4f, 0.34f, 0.24f);
    var cB_3: vec3<f32> = vec3<f32>(0.58f, 0.52f, 0.4f);
    var cA_4: vec3<f32> = vec3<f32>(0.22f, 0.068f, 0.038f);
    var cB_4: vec3<f32> = vec3<f32>(0.37f, 0.13f, 0.072f);
    var cA_5: vec3<f32> = vec3<f32>(0.14f, 0.15f, 0.13f);
    var cB_5: vec3<f32> = vec3<f32>(0.27f, 0.265f, 0.235f);

    id_1 = id;
    seed_1 = seed;
    xz_7 = xz_6;
    let _e20 = xz_7;
    let _e23 = id_1;
    let _e26 = seed_1;
    let _e31 = fbm2_(((_e20 * 42f) + vec2<f32>((_e23 * 29f), (_e26 * 17f))));
    vein = _e31;
    let _e33 = xz_7;
    let _e36 = seed_1;
    let _e39 = id_1;
    let _e44 = valueNoise2D(((_e33 * 145f) + vec2<f32>((_e36 * 41f), (_e39 * 13f))));
    speck = _e44;
    let _e47 = id_1;
    if (_e47 < 0.22f) {
        {
            let _e60 = cA;
            let _e61 = cB;
            let _e64 = vein;
            col_1 = mix(_e60, _e61, vec3(smoothstep(0.28f, 0.72f, _e64)));
            let _e68 = col_1;
            let _e71 = seed_1;
            col_1 = (_e68 * mix(0.84f, 1.12f, _e71));
        }
    } else {
        let _e74 = id_1;
        if (_e74 < 0.44f) {
            {
                let _e87 = cA_1;
                let _e88 = cB_1;
                let _e91 = vein;
                col_1 = mix(_e87, _e88, vec3(smoothstep(0.25f, 0.75f, _e91)));
                let _e95 = col_1;
                let _e102 = speck;
                col_1 = (_e95 + (vec3<f32>(0.04f, 0.045f, 0.05f) * smoothstep(0.68f, 0.92f, _e102)));
            }
        } else {
            let _e106 = id_1;
            if (_e106 < 0.63f) {
                {
                    let _e119 = cA_2;
                    let _e120 = cB_2;
                    let _e123 = vein;
                    col_1 = mix(_e119, _e120, vec3(smoothstep(0.3f, 0.72f, _e123)));
                    let _e127 = col_1;
                    let _e134 = speck;
                    col_1 = mix(_e127, vec3<f32>(0.62f, 0.55f, 0.52f), vec3((smoothstep(0.72f, 0.92f, _e134) * 0.32f)));
                }
            } else {
                let _e140 = id_1;
                if (_e140 < 0.8f) {
                    {
                        let _e153 = cA_3;
                        let _e154 = cB_3;
                        let _e157 = vein;
                        col_1 = mix(_e153, _e154, vec3(smoothstep(0.25f, 0.75f, _e157)));
                        let _e161 = col_1;
                        let _e164 = seed_1;
                        col_1 = (_e161 * mix(0.88f, 1.06f, _e164));
                    }
                } else {
                    let _e167 = id_1;
                    if (_e167 < 0.9f) {
                        {
                            let _e180 = cA_4;
                            let _e181 = cB_4;
                            let _e182 = vein;
                            col_1 = mix(_e180, _e181, vec3(_e182));
                        }
                    } else {
                        {
                            let _e195 = cA_5;
                            let _e196 = cB_5;
                            let _e197 = vein;
                            col_1 = mix(_e195, _e196, vec3(_e197));
                            let _e200 = col_1;
                            let _e207 = speck;
                            col_1 = mix(_e200, vec3<f32>(0.05f, 0.055f, 0.06f), vec3((smoothstep(0.62f, 0.88f, _e207) * 0.5f)));
                        }
                    }
                }
            }
        }
    }
    let _e213 = col_1;
    let _e216 = speck;
    col_1 = (_e213 * mix(0.92f, 1.08f, _e216));
    let _e219 = col_1;
    return _e219;
}

fn adjustSaturation(c_2: vec3<f32>, sat: f32) -> vec3<f32> {
    var c_3: vec3<f32>;
    var sat_1: f32;
    var l: f32;

    c_3 = c_2;
    sat_1 = sat;
    let _e18 = c_3;
    l = dot(_e18, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e25 = l;
    let _e27 = c_3;
    let _e28 = sat_1;
    return mix(vec3(_e25), _e27, vec3(_e28));
}

fn acesFilm(x: vec3<f32>) -> vec3<f32> {
    var x_1: vec3<f32>;
    var a_7: f32 = 2.51f;
    var b_6: f32 = 0.03f;
    var c_4: f32 = 2.43f;
    var d_4: f32 = 0.59f;
    var e_2: f32 = 0.14f;

    x_1 = x;
    let _e26 = x_1;
    let _e27 = a_7;
    let _e28 = x_1;
    let _e30 = b_6;
    let _e34 = x_1;
    let _e35 = c_4;
    let _e36 = x_1;
    let _e38 = d_4;
    let _e42 = e_2;
    return clamp(((_e26 * ((_e27 * _e28) + vec3(_e30))) / ((_e34 * ((_e35 * _e36) + vec3(_e38))) + vec3(_e42))), vec3(0f), vec3(1f));
}

fn main_1() {
    var uv_1: vec2<f32>;
    var sealer: f32;
    var ro_2: vec3<f32>;
    var ta: vec3<f32>;
    var focal: f32;
    var cw: vec3<f32>;
    var cu: vec3<f32>;
    var cv: vec3<f32>;
    var rd_4: vec3<f32>;
    var t_1: f32 = 0f;
    var tMax_2: f32 = 14f;
    var hit: bool = false;
    var i_6: i32 = 0i;
    var p_24: vec3<f32>;
    var d_5: f32;
    var local_12: f32;
    var stepScale: f32;
    var bgCol: vec3<f32>;
    var col_2: vec3<f32>;
    var p_25: vec3<f32>;
    var dHero_1: f32;
    var isBench: bool;
    var local_13: vec3<f32>;
    var N_2: vec3<f32>;
    var V_2: vec3<f32>;
    var keyDir: vec3<f32>;
    var fillDir: vec3<f32>;
    var rimDir: vec3<f32>;
    var keyCol: vec3<f32>;
    var fillCol: vec3<f32>;
    var rimCol: vec3<f32>;
    var shadowK: f32 = 14f;
    var albedo_2: vec3<f32> = vec3(0.45f);
    var roughness_2: f32 = 0.6f;
    var F0_4: vec3<f32> = vec3(0.04f);
    var clearcoat_2: f32 = 0f;
    var clearcoatRough_2: f32 = 0.12f;
    var benchGrain: f32;
    var fineGrain: f32;
    var local_14: vec3<f32>;
    var benchBase: vec3<f32>;
    var topFace: f32;
    var surf_1: SurfaceInfo;
    var pasteMacro: f32;
    var pasteMicro: f32;
    var fineSand: f32;
    var borderCol: vec3<f32> = vec3<f32>(0.34f, 0.328f, 0.308f);
    var trowelSweep: f32;
    var borderRough: f32;
    var mortarCol: vec3<f32>;
    var mortarRough: f32;
    var pebCol: vec3<f32>;
    var dustHalo: f32;
    var pebRough: f32;
    var aggCol: vec3<f32>;
    var aggRough: f32;
    var topCol: vec3<f32>;
    var topRough: f32;
    var sideNoise: f32;
    var bughole: f32;
    var sideCol: vec3<f32>;
    var sideRough: f32;
    var sealerMask: f32;
    var onPebble: f32;
    var onMortar: f32;
    var onBorder: f32;
    var wetPebble: vec3<f32>;
    var wetMortar: vec3<f32>;
    var wetBorder: vec3<f32>;
    var targetRough: f32;
    var eps: f32 = 0.002f;
    var h0_: f32;
    var hx: f32;
    var hz: f32;
    var microAmp: f32;
    var shKey: f32;
    var ao: f32;
    var sCav: SurfaceInfo;
    var topMask: f32;
    var pebbleCrevice: f32;
    var Lo: vec3<f32> = vec3(0f);
    var R: vec3<f32>;
    var NoV_5: f32;
    var Fenv: vec3<f32>;
    var envDiff: vec3<f32>;
    var envSpec: vec3<f32>;
    var specPref: vec3<f32>;
    var kD_1: vec3<f32>;
    var indirect: vec3<f32>;
    var cF_1: vec3<f32>;
    var cSpec_1: vec3<f32>;
    var distFade: f32;
    var local_15: f32;
    var local_16: f32;
    var exposure: f32;
    var vigUV: vec2<f32>;

    let _e15 = gl_FragCoord_1;
    let _e18 = u.res;
    let _e21 = u.res;
    let _e23 = u.res;
    uv_1 = ((_e15.xy - (0.5f * _e18)) / vec2(min(_e21.x, _e23.y)));
    let _e29 = u.open;
    sealer = clamp(_e29, 0f, 1f);
    let _e37 = u.cam_mode;
    if (_e37 == 1i) {
        {
            ro_2 = vec3<f32>(0.56f, 0.66f, 1.02f);
            ta = vec3<f32>(0.07f, 0.19f, 0.42f);
            focal = 2.35f;
        }
    } else {
        {
            ro_2 = vec3<f32>(1.56f, 1.32f, 1.74f);
            ta = vec3<f32>(0f, 0.08f, 0f);
            focal = 2.12f;
        }
    }
    let _e58 = ta;
    let _e59 = ro_2;
    cw = normalize((_e58 - _e59));
    let _e63 = cw;
    cu = normalize(cross(_e63, vec3<f32>(0f, 1f, 0f)));
    let _e71 = cu;
    let _e72 = cw;
    cv = cross(_e71, _e72);
    let _e75 = uv_1;
    let _e77 = cu;
    let _e79 = uv_1;
    let _e81 = cv;
    let _e84 = focal;
    let _e85 = cw;
    rd_4 = normalize((((_e75.x * _e77) + (_e79.y * _e81)) + (_e84 * _e85)));
    loop {
        let _e98 = i_6;
        if !((_e98 < 120i)) {
            break;
        }
        {
            let _e105 = ro_2;
            let _e106 = rd_4;
            let _e107 = t_1;
            p_24 = (_e105 + (_e106 * _e107));
            let _e111 = p_24;
            let _e112 = mapScene(_e111);
            d_5 = _e112;
            let _e114 = d_5;
            if (_e114 < 0.00045f) {
                {
                    hit = true;
                    break;
                }
            }
            let _e118 = p_24;
            let _e122 = p_24;
            let _e127 = p_24;
            let _e133 = p_24;
            if ((((_e118.y > 0.14f) && (_e122.y < 0.25f)) && (abs(_e127.x) < 0.72f)) && (abs(_e133.z) < 0.72f)) {
                local_12 = 0.55f;
            } else {
                local_12 = 0.85f;
            }
            let _e142 = local_12;
            stepScale = _e142;
            let _e144 = t_1;
            let _e145 = d_5;
            let _e146 = stepScale;
            t_1 = (_e144 + max((_e145 * _e146), 0.0005f));
            let _e151 = t_1;
            let _e152 = tMax_2;
            if (_e151 > _e152) {
                break;
            }
        }
        continuing {
            let _e102 = i_6;
            i_6 = (_e102 + 1i);
        }
    }
    let _e154 = rd_4;
    let _e155 = u.light_mode;
    let _e156 = sampleStudioEnv(_e154, _e155);
    bgCol = (_e156 * 0.55f);
    let _e160 = bgCol;
    col_2 = _e160;
    let _e162 = hit;
    if _e162 {
        {
            let _e163 = ro_2;
            let _e164 = rd_4;
            let _e165 = t_1;
            p_25 = (_e163 + (_e164 * _e165));
            let _e169 = p_25;
            let _e170 = mapHero(_e169);
            dHero_1 = _e170;
            let _e172 = p_25;
            let _e174 = dHero_1;
            isBench = (_e172.y <= (_e174 + 0.001f));
            let _e179 = isBench;
            if _e179 {
                local_13 = vec3<f32>(0f, 1f, 0f);
            } else {
                let _e184 = p_25;
                let _e185 = calcNormal(_e184);
                local_13 = _e185;
            }
            let _e187 = local_13;
            N_2 = _e187;
            let _e189 = rd_4;
            V_2 = -(_e189);
            let _e200 = u.light_mode;
            if (_e200 == 1i) {
                {
                    keyDir = vec3<f32>(0.54021615f, 0.7402962f, 0.4001601f);
                    fillDir = vec3<f32>(-0.7204324f, 0.5003003f, 0.48028824f);
                    rimDir = vec3<f32>(-0.28158128f, 0.5229367f, -0.804518f);
                    keyCol = vec3(2.35f);
                    fillCol = vec3(0.38f);
                    rimCol = vec3(0.68f);
                    shadowK = 14f;
                }
            } else {
                let _e240 = u.light_mode;
                if (_e240 == 2i) {
                    {
                        keyDir = vec3<f32>(0.9102276f, 0.25006253f, 0.33008254f);
                        fillDir = vec3<f32>(-0.64983755f, 0.61984503f, 0.43989003f);
                        rimDir = vec3<f32>(-0.35045588f, 0.45058614f, -0.8210681f);
                        keyCol = vec3<f32>(3.25f, 3.02f, 2.74f);
                        fillCol = vec3<f32>(0.34f, 0.38f, 0.45f);
                        rimCol = vec3<f32>(0.62f, 0.66f, 0.72f);
                        shadowK = 18f;
                    }
                } else {
                    let _e286 = u.light_mode;
                    if (_e286 == 3i) {
                        {
                            keyDir = vec3<f32>(-0.31974432f, 0.43964842f, -0.8393288f);
                            fillDir = vec3<f32>(0.54986256f, 0.61984503f, 0.55986005f);
                            rimDir = vec3<f32>(0.78074205f, 0.36034253f, -0.51048523f);
                            keyCol = vec3<f32>(3.2f, 3.1f, 2.95f);
                            fillCol = vec3<f32>(0.55f, 0.58f, 0.64f);
                            rimCol = vec3<f32>(0.95f, 0.92f, 0.88f);
                            shadowK = 16f;
                        }
                    } else {
                        {
                            keyDir = vec3<f32>(0.54021615f, 0.7402962f, 0.4001601f);
                            fillDir = vec3<f32>(-0.7204324f, 0.5003003f, 0.48028824f);
                            rimDir = vec3<f32>(-0.28158128f, 0.5229367f, -0.804518f);
                            keyCol = vec3<f32>(2.7f, 2.55f, 2.36f);
                            fillCol = vec3<f32>(0.36f, 0.41f, 0.49f);
                            rimCol = vec3<f32>(0.72f, 0.75f, 0.82f);
                            shadowK = 14f;
                        }
                    }
                }
            }
            let _e387 = isBench;
            if _e387 {
                {
                    let _e388 = p_25;
                    let _e392 = fbm2_((_e388.xz * 7.5f));
                    benchGrain = _e392;
                    let _e394 = p_25;
                    let _e398 = valueNoise2D((_e394.xz * 65f));
                    fineGrain = _e398;
                    let _e400 = u.light_mode;
                    if (_e400 == 1i) {
                        local_14 = vec3(0.14f);
                    } else {
                        local_14 = vec3<f32>(0.115f, 0.12f, 0.128f);
                    }
                    let _e410 = local_14;
                    benchBase = _e410;
                    let _e412 = benchBase;
                    let _e415 = benchGrain;
                    let _e420 = fineGrain;
                    albedo_2 = ((_e412 * mix(0.93f, 1.07f, _e415)) * mix(0.97f, 1.03f, _e420));
                    let _e425 = benchGrain;
                    roughness_2 = mix(0.78f, 0.9f, _e425);
                    F0_4 = vec3(0.03f);
                }
            } else {
                {
                    let _e431 = N_2;
                    let _e436 = p_25;
                    topFace = (smoothstep(0.45f, 0.85f, _e431.y) * smoothstep(0.155f, 0.182f, _e436.y));
                    let _e441 = p_25;
                    let _e443 = evalTopSurface(_e441.xz);
                    surf_1 = _e443;
                    let _e445 = p_25;
                    let _e453 = fbm2_(((_e445.xz * 5.2f) + vec2<f32>(4.1f, 1.7f)));
                    pasteMacro = _e453;
                    let _e455 = p_25;
                    let _e459 = fbm2_((_e455.xz * 48f));
                    pasteMicro = _e459;
                    let _e461 = p_25;
                    let _e465 = valueNoise2D((_e461.xz * 190f));
                    fineSand = _e465;
                    let _e472 = borderCol;
                    let _e475 = pasteMacro;
                    borderCol = (_e472 * mix(0.9f, 1.08f, _e475));
                    let _e478 = borderCol;
                    let _e481 = pasteMicro;
                    borderCol = (_e478 * mix(0.95f, 1.05f, _e481));
                    let _e484 = p_25;
                    let _e488 = p_25;
                    let _e493 = fbm2_(vec2<f32>((_e484.x * 16f), (_e488.z * 3.5f)));
                    trowelSweep = _e493;
                    let _e497 = trowelSweep;
                    borderRough = mix(0.46f, 0.6f, _e497);
                    let _e500 = borderCol;
                    let _e501 = borderCol;
                    let _e504 = surf_1;
                    borderCol = mix(_e500, (_e501 * 0.62f), vec3((_e504.grooveMask * 0.85f)));
                    let _e510 = borderRough;
                    let _e512 = surf_1;
                    borderRough = mix(_e510, 0.82f, _e512.grooveMask);
                    let _e521 = pasteMicro;
                    let _e526 = fineSand;
                    mortarCol = ((vec3<f32>(0.27f, 0.26f, 0.242f) * mix(0.85f, 1.12f, _e521)) * mix(0.92f, 1.08f, _e526));
                    let _e532 = fineSand;
                    mortarRough = mix(0.82f, 0.92f, _e532);
                    let _e535 = surf_1;
                    let _e537 = surf_1;
                    let _e539 = p_25;
                    let _e541 = pebbleBaseColor(_e535.pebbleId, _e537.pebbleSeed, _e539.xz);
                    pebCol = _e541;
                    let _e545 = surf_1;
                    let _e550 = sealer;
                    dustHalo = (smoothstep(0.78f, 1f, _e545.pebbleR) * (1f - (0.7f * _e550)));
                    let _e555 = pebCol;
                    let _e556 = mortarCol;
                    let _e559 = dustHalo;
                    pebCol = mix(_e555, (_e556 * 1.04f), vec3((_e559 * 0.32f)));
                    let _e566 = surf_1;
                    let _e570 = surf_1;
                    let _e575 = hash12_(vec2<f32>((_e566.pebbleId * 37f), (_e570.pebbleSeed * 19f)));
                    pebRough = mix(0.32f, 0.46f, _e575);
                    let _e578 = mortarCol;
                    let _e579 = pebCol;
                    let _e580 = surf_1;
                    aggCol = mix(_e578, _e579, vec3(_e580.pebbleMask));
                    let _e585 = mortarRough;
                    let _e586 = pebRough;
                    let _e587 = surf_1;
                    aggRough = mix(_e585, _e586, _e587.pebbleMask);
                    let _e591 = borderCol;
                    let _e592 = aggCol;
                    let _e593 = surf_1;
                    topCol = mix(_e591, _e592, vec3(_e593.aggMask));
                    let _e598 = borderRough;
                    let _e599 = aggRough;
                    let _e600 = surf_1;
                    topRough = mix(_e598, _e599, _e600.aggMask);
                    let _e604 = p_25;
                    let _e606 = p_25;
                    let _e611 = p_25;
                    let _e616 = fbm2_(vec2<f32>(((_e604.x + _e606.z) * 14f), (_e611.y * 28f)));
                    sideNoise = _e616;
                    let _e620 = p_25;
                    let _e623 = valueNoise3D((_e620 * 64f));
                    bughole = smoothstep(0.84f, 0.93f, _e623);
                    let _e632 = sideNoise;
                    sideCol = (vec3<f32>(0.28f, 0.27f, 0.255f) * mix(0.88f, 1.1f, _e632));
                    let _e636 = sideCol;
                    let _e639 = bughole;
                    sideCol = (_e636 * (1f - (0.32f * _e639)));
                    let _e645 = sideNoise;
                    sideRough = mix(0.74f, 0.88f, _e645);
                    let _e648 = sideCol;
                    let _e649 = topCol;
                    let _e650 = topFace;
                    albedo_2 = mix(_e648, _e649, vec3(_e650));
                    let _e653 = sideRough;
                    let _e654 = topRough;
                    let _e655 = topFace;
                    roughness_2 = mix(_e653, _e654, _e655);
                    let _e657 = sealer;
                    let _e658 = topFace;
                    sealerMask = (_e657 * _e658);
                    let _e661 = sealerMask;
                    if (_e661 > 0.001f) {
                        {
                            let _e664 = surf_1;
                            let _e666 = surf_1;
                            onPebble = (_e664.pebbleMask * _e666.aggMask);
                            let _e671 = surf_1;
                            let _e674 = surf_1;
                            onMortar = ((1f - _e671.pebbleMask) * _e674.aggMask);
                            let _e679 = surf_1;
                            onBorder = (1f - _e679.aggMask);
                            let _e683 = albedo_2;
                            let _e686 = sealerMask;
                            let _e689 = adjustSaturation(_e683, (1f + (0.55f * _e686)));
                            let _e692 = sealerMask;
                            wetPebble = (_e689 * (1f - (0.52f * _e692)));
                            let _e697 = albedo_2;
                            let _e700 = sealerMask;
                            wetMortar = (_e697 * (1f - (0.46f * _e700)));
                            let _e705 = albedo_2;
                            let _e708 = sealerMask;
                            wetBorder = (_e705 * (1f - (0.32f * _e708)));
                            let _e713 = wetPebble;
                            let _e714 = onPebble;
                            let _e716 = wetMortar;
                            let _e717 = onMortar;
                            let _e720 = wetBorder;
                            let _e721 = onBorder;
                            albedo_2 = (((_e713 * _e714) + (_e716 * _e717)) + (_e720 * _e721));
                            let _e726 = onPebble;
                            let _e729 = onMortar;
                            let _e733 = onMortar;
                            targetRough = ((mix(0.16f, 0.07f, _e726) * (1f - _e729)) + (0.22f * _e733));
                            let _e737 = roughness_2;
                            let _e738 = targetRough;
                            let _e739 = sealerMask;
                            roughness_2 = mix(_e737, _e738, _e739);
                            let _e741 = sealerMask;
                            let _e744 = onPebble;
                            let _e749 = onMortar;
                            clearcoat_2 = ((_e741 * mix(0.58f, 1f, _e744)) * (1f - (0.35f * _e749)));
                            let _e755 = onPebble;
                            clearcoatRough_2 = mix(0.1f, 0.038f, _e755);
                            let _e761 = sealerMask;
                            let _e762 = onPebble;
                            F0_4 = mix(vec3(0.04f), vec3(0.068f), vec3((_e761 * _e762)));
                        }
                    }
                    let _e766 = u.light_mode;
                    if (_e766 == 1i) {
                        {
                            albedo_2 = vec3(0.45f);
                        }
                    }
                    let _e771 = topFace;
                    if (_e771 > 0.5f) {
                        {
                            let _e776 = p_25;
                            let _e780 = valueNoise2D((_e776.xz * 150f));
                            h0_ = _e780;
                            let _e782 = p_25;
                            let _e784 = eps;
                            let _e790 = valueNoise2D(((_e782.xz + vec2<f32>(_e784, 0f)) * 150f));
                            hx = _e790;
                            let _e792 = p_25;
                            let _e795 = eps;
                            let _e800 = valueNoise2D(((_e792.xz + vec2<f32>(0f, _e795)) * 150f));
                            hz = _e800;
                            let _e804 = surf_1;
                            let _e807 = surf_1;
                            microAmp = mix(0.012f, 0.052f, (_e804.aggMask * (1f - _e807.pebbleMask)));
                            let _e813 = microAmp;
                            let _e816 = sealerMask;
                            microAmp = (_e813 * (1f - (0.65f * _e816)));
                            let _e820 = N_2;
                            let _e821 = h0_;
                            let _e822 = hx;
                            let _e825 = h0_;
                            let _e826 = hz;
                            let _e829 = microAmp;
                            let _e831 = eps;
                            N_2 = normalize((_e820 + (((vec3<f32>((_e821 - _e822), 0f, (_e825 - _e826)) * _e829) / vec3(_e831)) * 0.004f)));
                        }
                    }
                }
            }
            let _e838 = p_25;
            let _e839 = N_2;
            let _e843 = keyDir;
            let _e845 = shadowK;
            let _e846 = calcSoftShadow((_e838 + (_e839 * 0.014f)), _e843, 4.5f, _e845);
            shKey = _e846;
            let _e848 = p_25;
            let _e849 = N_2;
            let _e850 = calcAO(_e848, _e849);
            ao = _e850;
            let _e852 = isBench;
            if !(_e852) {
                {
                    let _e854 = p_25;
                    let _e856 = evalTopSurface(_e854.xz);
                    sCav = _e856;
                    let _e860 = N_2;
                    let _e865 = p_25;
                    topMask = (smoothstep(0.45f, 0.85f, _e860.y) * smoothstep(0.155f, 0.182f, _e865.y));
                    let _e870 = sCav;
                    let _e873 = sCav;
                    pebbleCrevice = ((_e870.aggMask * (1f - _e873.pebbleMask)) * 0.34f);
                    let _e880 = ao;
                    let _e882 = topMask;
                    let _e883 = pebbleCrevice;
                    let _e884 = sCav;
                    ao = (_e880 * (1f - (_e882 * (_e883 + (_e884.grooveMask * 0.38f)))));
                }
            }
            let _e895 = Lo;
            let _e896 = N_2;
            let _e897 = V_2;
            let _e898 = keyDir;
            let _e899 = keyCol;
            let _e900 = albedo_2;
            let _e901 = roughness_2;
            let _e902 = F0_4;
            let _e903 = clearcoat_2;
            let _e904 = clearcoatRough_2;
            let _e905 = evalDirectLight(_e896, _e897, _e898, _e899, _e900, _e901, _e902, _e903, _e904);
            let _e906 = shKey;
            Lo = (_e895 + (_e905 * _e906));
            let _e909 = Lo;
            let _e910 = N_2;
            let _e911 = V_2;
            let _e912 = fillDir;
            let _e913 = fillCol;
            let _e914 = albedo_2;
            let _e915 = roughness_2;
            let _e916 = F0_4;
            let _e917 = clearcoat_2;
            let _e918 = clearcoatRough_2;
            let _e919 = evalDirectLight(_e910, _e911, _e912, _e913, _e914, _e915, _e916, _e917, _e918);
            let _e922 = ao;
            Lo = (_e909 + (_e919 * mix(0.35f, 1f, _e922)));
            let _e926 = Lo;
            let _e927 = N_2;
            let _e928 = V_2;
            let _e929 = rimDir;
            let _e930 = rimCol;
            let _e931 = albedo_2;
            let _e932 = roughness_2;
            let _e933 = F0_4;
            let _e934 = clearcoat_2;
            let _e935 = clearcoatRough_2;
            let _e936 = evalDirectLight(_e927, _e928, _e929, _e930, _e931, _e932, _e933, _e934, _e935);
            let _e939 = ao;
            Lo = (_e926 + (_e936 * mix(0.28f, 1f, _e939)));
            let _e943 = V_2;
            let _e945 = N_2;
            R = reflect(-(_e943), _e945);
            let _e948 = N_2;
            let _e949 = V_2;
            NoV_5 = max(dot(_e948, _e949), 0.001f);
            let _e954 = NoV_5;
            let _e955 = F0_4;
            let _e956 = F_Schlick(_e954, _e955);
            Fenv = _e956;
            let _e958 = N_2;
            let _e959 = u.light_mode;
            let _e960 = sampleStudioEnv(_e958, _e959);
            envDiff = _e960;
            let _e962 = R;
            let _e963 = u.light_mode;
            let _e964 = sampleStudioEnv(_e962, _e963);
            envSpec = _e964;
            let _e966 = envSpec;
            let _e967 = envDiff;
            let _e968 = roughness_2;
            let _e969 = roughness_2;
            specPref = mix(_e966, _e967, vec3(clamp(((_e968 * _e969) * 0.85f), 0f, 0.92f)));
            let _e980 = Fenv;
            kD_1 = (vec3(1f) - _e980);
            let _e984 = kD_1;
            let _e985 = albedo_2;
            let _e987 = envDiff;
            let _e991 = Fenv;
            let _e992 = specPref;
            let _e995 = roughness_2;
            let _e1003 = ao;
            indirect = (((((_e984 * _e985) * _e987) * 0.22f) + (((_e991 * _e992) * (1f - (_e995 * 0.55f))) * 0.82f)) * _e1003);
            let _e1006 = clearcoat_2;
            if (_e1006 > 0.001f) {
                {
                    let _e1009 = NoV_5;
                    let _e1012 = F_Schlick(_e1009, vec3(0.065f));
                    cF_1 = _e1012;
                    let _e1014 = envSpec;
                    let _e1015 = envDiff;
                    let _e1016 = clearcoatRough_2;
                    cSpec_1 = mix(_e1014, _e1015, vec3((_e1016 * 0.45f)));
                    let _e1022 = indirect;
                    let _e1024 = clearcoat_2;
                    let _e1025 = cF_1;
                    let _e1032 = clearcoat_2;
                    let _e1033 = cF_1;
                    let _e1035 = cSpec_1;
                    let _e1039 = ao;
                    indirect = ((_e1022 * (1f - ((_e1024 * _e1025.x) * 0.45f))) + ((((_e1032 * _e1033) * _e1035) * 1.65f) * _e1039));
                }
            }
            let _e1042 = Lo;
            let _e1043 = indirect;
            col_2 = (_e1042 + _e1043);
            let _e1045 = isBench;
            if _e1045 {
                {
                    let _e1048 = p_25;
                    distFade = smoothstep(2.4f, 7.5f, length(_e1048.xz));
                    let _e1053 = col_2;
                    let _e1054 = bgCol;
                    let _e1055 = distFade;
                    col_2 = mix(_e1053, _e1054, vec3(_e1055));
                }
            }
        }
    }
    let _e1058 = u.light_mode;
    if (_e1058 == 2i) {
        local_16 = 1.04f;
    } else {
        let _e1062 = u.light_mode;
        if (_e1062 == 1i) {
            local_15 = 0.86f;
        } else {
            local_15 = 0.98f;
        }
        let _e1068 = local_15;
        local_16 = _e1068;
    }
    let _e1070 = local_16;
    exposure = _e1070;
    let _e1072 = col_2;
    let _e1073 = exposure;
    col_2 = (_e1072 * _e1073);
    let _e1075 = col_2;
    let _e1076 = acesFilm(_e1075);
    col_2 = _e1076;
    let _e1077 = gl_FragCoord_1;
    let _e1079 = u.res;
    vigUV = ((_e1077.xy / _e1079) - vec2(0.5f));
    let _e1085 = col_2;
    let _e1088 = vigUV;
    let _e1089 = vigUV;
    col_2 = (_e1085 * (1f - (0.1f * dot(_e1088, _e1089))));
    let _e1094 = u.light_mode;
    if (_e1094 == 1i) {
        {
            let _e1097 = col_2;
            col_2 = vec3(dot(_e1097, vec3<f32>(0.2126f, 0.7152f, 0.0722f)));
        }
    }
    let _e1104 = col_2;
    col_2 = pow(clamp(_e1104, vec3(0f), vec3(1f)), vec3(0.45454544f));
    let _e1115 = col_2;
    fragColor = vec4<f32>(_e1115.x, _e1115.y, _e1115.z, 1f);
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
