// Ported from urban/lib/02_board_formed_architectural_concrete.glsl via the naga GLSL frontend (v31) and
// adapted to the tools/wgsl harness Uniforms block: y flipped for WebGPU,
// strict grayscale forced in light_mode==1. Provenance in credit.md.


struct PlankInfo {
    id: f32,
    localY: f32,
    seamDist: f32,
    buttDist: f32,
    stepOffset: f32,
    groutFin: f32,
    grain: f32,
    knotMask: f32,
}

struct FragmentOutput {
    @location(0) fragColor: vec4<f32>,
}

const SLAB_HALF: vec3<f32> = vec3<f32>(0.86f, 0.72f, 0.155f);
const SLAB_CENTER: vec3<f32> = vec3<f32>(0f, 0.72f, 0f);
const PLANK_H: f32 = 0.18f;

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

fn fbm2_(p_8: vec2<f32>) -> f32 {
    var p_9: vec2<f32>;
    var v: f32 = 0f;
    var a_1: f32 = 0.5f;
    var rot: mat2x2<f32> = mat2x2<f32>(vec2<f32>(0.8f, 0.6f), vec2<f32>(-0.6f, 0.8f));
    var i_1: i32 = 0i;

    p_9 = p_8;
    loop {
        let _e28 = i_1;
        if !((_e28 < 4i)) {
            break;
        }
        {
            let _e35 = v;
            let _e36 = a_1;
            let _e37 = p_9;
            let _e38 = vnoise2_(_e37);
            v = (_e35 + (_e36 * _e38));
            let _e41 = rot;
            let _e42 = p_9;
            p_9 = (((_e41 * _e42) * 2.04f) + vec2<f32>(17.1f, 31.7f));
            let _e50 = a_1;
            a_1 = (_e50 * 0.5f);
        }
        continuing {
            let _e32 = i_1;
            i_1 = (_e32 + 1i);
        }
    }
    let _e53 = v;
    return _e53;
}

fn voronoi2_(x: vec2<f32>) -> vec2<f32> {
    var x_1: vec2<f32>;
    var n: vec2<f32>;
    var f_1: vec2<f32>;
    var md: f32 = 8f;
    var id: f32 = 0f;
    var j: i32 = -1i;
    var i_2: i32;
    var g: vec2<f32>;
    var o: vec2<f32>;
    var r: vec2<f32>;
    var d_1: f32;

    x_1 = x;
    let _e13 = x_1;
    n = floor(_e13);
    let _e16 = x_1;
    f_1 = fract(_e16);
    loop {
        let _e26 = j;
        if !((_e26 <= 1i)) {
            break;
        }
        {
            i_2 = -1i;
            loop {
                let _e36 = i_2;
                if !((_e36 <= 1i)) {
                    break;
                }
                {
                    let _e43 = i_2;
                    let _e45 = j;
                    g = vec2<f32>(f32(_e43), f32(_e45));
                    let _e49 = n;
                    let _e50 = g;
                    let _e52 = hash22_((_e49 + _e50));
                    o = _e52;
                    let _e54 = g;
                    let _e55 = o;
                    let _e57 = f_1;
                    r = ((_e54 + _e55) - _e57);
                    let _e60 = r;
                    let _e61 = r;
                    d_1 = dot(_e60, _e61);
                    let _e64 = d_1;
                    let _e65 = md;
                    if (_e64 < _e65) {
                        {
                            let _e67 = d_1;
                            md = _e67;
                            let _e68 = n;
                            let _e69 = g;
                            let _e75 = hash12_(((_e68 + _e69) + vec2<f32>(13.3f, 7.1f)));
                            id = _e75;
                        }
                    }
                }
                continuing {
                    let _e40 = i_2;
                    i_2 = (_e40 + 1i);
                }
            }
        }
        continuing {
            let _e30 = j;
            j = (_e30 + 1i);
        }
    }
    let _e76 = md;
    let _e78 = id;
    return vec2<f32>(sqrt(_e76), _e78);
}

fn smin(a_2: f32, b_1: f32, k: f32) -> f32 {
    var a_3: f32;
    var b_2: f32;
    var k_1: f32;
    var h: f32;

    a_3 = a_2;
    b_2 = b_1;
    k_1 = k;
    let _e19 = b_2;
    let _e20 = a_3;
    let _e23 = k_1;
    h = clamp((0.5f + ((0.5f * (_e19 - _e20)) / _e23)), 0f, 1f);
    let _e30 = b_2;
    let _e31 = a_3;
    let _e32 = h;
    let _e34 = k_1;
    let _e35 = h;
    let _e38 = h;
    return (mix(_e30, _e31, _e32) - ((_e34 * _e35) * (1f - _e38)));
}

fn smax(a_4: f32, b_3: f32, k_2: f32) -> f32 {
    var a_5: f32;
    var b_4: f32;
    var k_3: f32;

    a_5 = a_4;
    b_4 = b_3;
    k_3 = k_2;
    let _e17 = a_5;
    let _e19 = b_4;
    let _e21 = k_3;
    let _e22 = smin(-(_e17), -(_e19), _e21);
    return -(_e22);
}

fn evalPlank(uv: vec2<f32>) -> PlankInfo {
    var uv_1: vec2<f32>;
    var info: PlankInfo;
    var yClamped: f32;
    var pid: f32;
    var py: f32;
    var buttX: f32;
    var hasButt: f32;
    var buttDist: f32;
    var subId: f32;
    var seamD: f32;
    var interiorMask: f32;
    var rawStep: f32;
    var stepEdge: f32;
    var stepOffset: f32;
    var finBreak: f32;
    var horizFin: f32;
    var vertFin: f32;
    var groutFin: f32;
    var seed: f32;
    var gUV: vec2<f32>;
    var knotX: f32;
    var knotY: f32;
    var kp: vec2<f32>;
    var kDist: f32;
    var knotEnable: f32;
    var knotWarp: f32;
    var knotRing: f32;
    var warp: f32;
    var ringPhase: f32;
    var rings: f32;
    var latewood: f32;
    var fineFiber: f32;
    var microSplinter: f32;
    var grain: f32;

    uv_1 = uv;
    let _e17 = uv_1;
    yClamped = clamp(_e17.y, 0.001f, 1.439f);
    let _e23 = yClamped;
    pid = floor((_e23 / PLANK_H));
    let _e27 = uv_1;
    let _e29 = pid;
    py = (_e27.y - ((_e29 + 0.5f) * PLANK_H));
    let _e35 = pid;
    let _e40 = hash11_(((_e35 * 19.3f) + 4.7f));
    buttX = ((_e40 - 0.5f) * 1.1f);
    let _e47 = pid;
    let _e52 = hash11_(((_e47 * 7.1f) + 2.3f));
    hasButt = step(0.35f, _e52);
    let _e56 = uv_1;
    let _e58 = buttX;
    let _e61 = hasButt;
    buttDist = mix(10f, abs((_e56.x - _e58)), _e61);
    let _e64 = pid;
    let _e66 = buttX;
    let _e67 = uv_1;
    let _e71 = hasButt;
    subId = (_e64 + ((0.5f * step(_e66, _e67.x)) * _e71));
    let _e75 = py;
    seamD = abs((abs(_e75) - 0.09f));
    let _e85 = uv_1;
    let _e90 = uv_1;
    interiorMask = (smoothstep(0.015f, 0.045f, _e85.y) * smoothstep(1.425f, 1.395f, _e90.y));
    let _e95 = subId;
    let _e100 = hash11_(((_e95 * 23.17f) + 1.9f));
    rawStep = ((_e100 - 0.5f) * 0.0068f);
    let _e108 = seamD;
    let _e112 = buttDist;
    stepEdge = (smoothstep(0f, 0.0065f, _e108) * smoothstep(0f, 0.0065f, _e112));
    let _e116 = rawStep;
    let _e117 = stepEdge;
    stepOffset = (_e116 * _e117);
    let _e122 = uv_1;
    let _e126 = pid;
    let _e130 = pid;
    let _e134 = vnoise2_(vec2<f32>(((_e122.x * 9.5f) + (_e126 * 3.7f)), (_e130 * 11.3f)));
    finBreak = smoothstep(0.22f, 0.68f, _e134);
    let _e137 = seamD;
    let _e144 = interiorMask;
    let _e148 = finBreak;
    horizFin = ((exp(-(pow((_e137 / 0.0038f), 2f))) * _e144) * (0.45f + (0.55f * _e148)));
    let _e153 = buttDist;
    let _e162 = finBreak;
    vertFin = ((exp(-(pow((_e153 / 0.0035f), 2f))) * 0.55f) * _e162);
    let _e165 = horizFin;
    let _e166 = vertFin;
    groutFin = max(_e165, _e166);
    let _e169 = subId;
    let _e174 = hash11_(((_e169 * 41.7f) + 9.2f));
    seed = _e174;
    let _e176 = uv_1;
    let _e180 = seed;
    let _e184 = py;
    let _e187 = seed;
    gUV = vec2<f32>(((_e176.x * 1.65f) + (_e180 * 14f)), ((_e184 * 19f) + (_e187 * 27f)));
    let _e193 = subId;
    let _e198 = hash11_(((_e193 * 53.1f) + 3.1f));
    knotX = ((_e198 - 0.5f) * 1.35f);
    let _e204 = subId;
    let _e209 = hash11_(((_e204 * 17.9f) + 6.4f));
    knotY = ((_e209 - 0.5f) * 0.11f);
    let _e215 = uv_1;
    let _e217 = knotX;
    let _e221 = py;
    let _e222 = knotY;
    kp = vec2<f32>(((_e215.x - _e217) * 1f), ((_e221 - _e222) * 2.6f));
    let _e228 = kp;
    kDist = length(_e228);
    let _e232 = subId;
    let _e237 = hash11_(((_e232 * 29.7f) + 0.8f));
    knotEnable = step(0.42f, _e237);
    let _e240 = knotEnable;
    let _e241 = kDist;
    knotWarp = ((_e240 * exp((-(_e241) * 14f))) * 1.9f);
    let _e250 = knotEnable;
    let _e253 = kDist;
    knotRing = (_e250 * smoothstep(0.08f, 0.015f, _e253));
    let _e257 = gUV;
    let _e261 = gUV;
    let _e266 = fbm2_(vec2<f32>((_e257.x * 0.9f), (_e261.y * 0.16f)));
    let _e269 = knotWarp;
    warp = ((_e266 * 4.2f) + _e269);
    let _e272 = gUV;
    let _e276 = warp;
    let _e278 = gUV;
    let _e282 = seed;
    ringPhase = (((_e272.y * 1.45f) + _e276) + (sin(((_e278.x * 1.4f) + (_e282 * 6.28f))) * 1.6f));
    let _e291 = ringPhase;
    rings = sin(_e291);
    let _e297 = rings;
    latewood = (smoothstep(-0.2f, 0.85f, _e297) - 0.45f);
    let _e302 = uv_1;
    let _e306 = seed;
    let _e310 = uv_1;
    let _e315 = vnoise2_(vec2<f32>(((_e302.x * 14f) + (_e306 * 10f)), (_e310.y * 165f)));
    fineFiber = (_e315 - 0.5f);
    let _e319 = uv_1;
    let _e323 = seed;
    let _e327 = uv_1;
    let _e332 = vnoise2_(vec2<f32>(((_e319.x * 36f) + (_e323 * 5f)), (_e327.y * 280f)));
    microSplinter = (_e332 - 0.5f);
    let _e336 = latewood;
    let _e339 = fineFiber;
    let _e343 = microSplinter;
    grain = (((_e336 * 0.62f) + (_e339 * 0.3f)) + (_e343 * 0.14f));
    let _e348 = grain;
    let _e351 = groutFin;
    grain = (_e348 * (1f - (0.65f * _e351)));
    let _e356 = subId;
    info.id = _e356;
    let _e358 = py;
    info.localY = _e358;
    let _e360 = seamD;
    info.seamDist = _e360;
    let _e362 = buttDist;
    info.buttDist = _e362;
    let _e364 = stepOffset;
    info.stepOffset = _e364;
    let _e366 = groutFin;
    info.groutFin = _e366;
    let _e368 = grain;
    info.grain = _e368;
    let _e370 = knotRing;
    info.knotMask = _e370;
    let _e371 = info;
    return _e371;
}

fn evalBugholes(uv_2: vec2<f32>, seamDist: f32) -> f32 {
    var uv_3: vec2<f32>;
    var seamDist_1: f32;
    var seamBoost: f32;
    var v1_: vec2<f32>;
    var active1_: f32;
    var hole1_: f32;
    var v2_: vec2<f32>;
    var active2_: f32;
    var hole2_: f32;

    uv_3 = uv_2;
    seamDist_1 = seamDist;
    let _e18 = seamDist_1;
    let _e27 = uv_3;
    seamBoost = ((exp((-(_e18) * 45f)) * 0.12f) + (smoothstep(0.45f, 0.05f, _e27.y) * 0.08f));
    let _e34 = uv_3;
    let _e41 = voronoi2_(((_e34 * 28f) + vec2<f32>(3.7f, 9.1f)));
    v1_ = _e41;
    let _e44 = seamBoost;
    let _e46 = v1_;
    active1_ = step((0.84f - _e44), _e46.y);
    let _e52 = v1_;
    let _e55 = active1_;
    hole1_ = (smoothstep(0.24f, 0.05f, _e52.x) * _e55);
    let _e58 = uv_3;
    let _e65 = voronoi2_(((_e58 * 62f) + vec2<f32>(19.2f, 5.4f)));
    v2_ = _e65;
    let _e68 = seamBoost;
    let _e72 = v2_;
    active2_ = step((0.87f - (_e68 * 0.6f)), _e72.y);
    let _e78 = v2_;
    let _e81 = active2_;
    hole2_ = ((smoothstep(0.22f, 0.04f, _e78.x) * _e81) * 0.65f);
    let _e86 = hole1_;
    let _e87 = hole2_;
    return max(_e86, _e87);
}

fn evalHoneycomb(uv_4: vec2<f32>, openVal: f32) -> vec2<f32> {
    var uv_5: vec2<f32>;
    var openVal_1: f32;
    var liftBand: f32;
    var baseBand: f32;
    var edgeBias: f32;
    var patchNoise: f32;
    var region: f32;
    var mask: f32;
    var ag1_: vec2<f32>;
    var ag2_: vec2<f32>;
    var voidPit: f32;
    var pebble: f32;
    var depth: f32;

    uv_5 = uv_4;
    openVal_1 = openVal;
    let _e18 = openVal_1;
    if (_e18 <= 0.001f) {
        return vec2(0f);
    }
    let _e23 = uv_5;
    liftBand = exp(-(pow(((_e23.y - 0.18f) / 0.075f), 2f)));
    let _e36 = uv_5;
    baseBand = (smoothstep(0.26f, 0.02f, _e36.y) * 0.85f);
    let _e44 = uv_5;
    edgeBias = ((smoothstep(0.25f, 0.82f, abs(_e44.x)) * 0.45f) + 0.55f);
    let _e53 = uv_5;
    let _e59 = uv_5;
    let _e66 = fbm2_(vec2<f32>(((_e53.x * 4.2f) + 2.3f), ((_e59.y * 9.5f) + 1.1f)));
    patchNoise = _e66;
    let _e68 = liftBand;
    let _e69 = baseBand;
    let _e71 = edgeBias;
    region = (max(_e68, _e69) * _e71);
    let _e75 = openVal_1;
    let _e80 = openVal_1;
    let _e84 = region;
    let _e87 = patchNoise;
    mask = smoothstep((0.44f - (_e75 * 0.24f)), (0.72f - (_e80 * 0.18f)), (_e84 * (0.55f + (0.75f * _e87))));
    let _e93 = mask;
    let _e96 = openVal_1;
    mask = (_e93 * smoothstep(0f, 0.25f, _e96));
    let _e99 = mask;
    if (_e99 <= 0.001f) {
        return vec2(0f);
    }
    let _e104 = uv_5;
    let _e111 = voronoi2_(((_e104 * 42f) + vec2<f32>(11.3f, 4.7f)));
    ag1_ = _e111;
    let _e113 = uv_5;
    let _e120 = voronoi2_(((_e113 * 78f) + vec2<f32>(27.1f, 16.9f)));
    ag2_ = _e120;
    let _e124 = ag1_;
    let _e131 = ag2_;
    voidPit = ((smoothstep(0.18f, 0.58f, _e124.x) * 0.75f) + (smoothstep(0.15f, 0.52f, _e131.x) * 0.35f));
    let _e140 = ag1_;
    let _e143 = mask;
    pebble = (smoothstep(0.42f, 0.16f, _e140.x) * _e143);
    let _e146 = mask;
    let _e149 = voidPit;
    let _e153 = openVal_1;
    depth = ((_e146 * (0.45f + (0.55f * _e149))) * _e153);
    let _e156 = depth;
    let _e157 = pebble;
    return vec2<f32>(_e156, _e157);
}

fn nearestCone(uv_6: vec2<f32>) -> vec2<f32> {
    var uv_7: vec2<f32>;
    var colX: f32;
    var local: f32;
    var rowY: f32;

    uv_7 = uv_6;
    let _e16 = uv_7;
    colX = (clamp(round((_e16.x / 0.54f)), -1f, 1f) * 0.54f);
    let _e28 = uv_7;
    if (_e28.y < 0.72f) {
        local = 0.45f;
    } else {
        local = 0.99f;
    }
    let _e35 = local;
    rowY = _e35;
    let _e37 = colX;
    let _e38 = rowY;
    return vec2<f32>(_e37, _e38);
}

fn sdHero(p_10: vec3<f32>) -> f32 {
    var p_11: vec3<f32>;
    var q: vec3<f32>;
    var microR: f32 = 0.0025f;
    var b_5: vec3<f32>;
    var a_6: vec3<f32>;
    var dBox: f32;
    var ch: f32 = 0.017f;
    var chXZ: f32;
    var topMask: f32;
    var chXY: f32;
    var chYZ: f32;
    var d_2: f32;
    var faceZ: f32;
    var sideX: f32;
    var notTopBot: f32;
    var notChamferX: f32;
    var local_1: vec2<f32>;
    var formUV: vec2<f32>;
    var pl: PlankInfo;
    var disp: f32 = 0f;
    var faceWeight: f32;
    var sideWeight: f32;
    var bughole: f32;
    var hc: vec2<f32>;
    var cPos: vec2<f32>;
    var r_1: f32;
    var zFromFace: f32;
    var coneDepth: f32 = 0.036f;
    var tDepth: f32;
    var coneRad: f32;
    var dConeSide: f32;
    var dConeBack: f32;
    var dCavity: f32;
    var plugZ: f32 = 0.123500004f;
    var dPlug: f32;
    var dimple: f32;

    p_11 = p_10;
    let _e16 = p_11;
    q = (_e16 - SLAB_CENTER);
    let _e21 = microR;
    b_5 = (SLAB_HALF - vec3(_e21));
    let _e25 = q;
    let _e27 = b_5;
    a_6 = (abs(_e25) - _e27);
    let _e30 = a_6;
    let _e35 = a_6;
    let _e37 = a_6;
    let _e39 = a_6;
    let _e46 = microR;
    dBox = ((length(max(_e30, vec3(0f))) + min(max(_e35.x, max(_e37.y, _e39.z)), 0f)) - _e46);
    let _e51 = a_6;
    let _e53 = a_6;
    let _e56 = ch;
    let _e60 = microR;
    chXZ = ((((_e51.x + _e53.z) + _e56) * 0.70710677f) - _e60);
    let _e64 = q;
    topMask = step(0f, _e64.y);
    let _e70 = a_6;
    let _e72 = q;
    let _e75 = b_5;
    let _e78 = ch;
    let _e82 = microR;
    let _e84 = topMask;
    chXY = mix(-10f, (((((_e70.x + _e72.y) - _e75.y) + _e78) * 0.70710677f) - _e82), _e84);
    let _e89 = a_6;
    let _e91 = q;
    let _e94 = b_5;
    let _e97 = ch;
    let _e101 = microR;
    let _e103 = topMask;
    chYZ = mix(-10f, (((((_e89.z + _e91.y) - _e94.y) + _e97) * 0.70710677f) - _e101), _e103);
    let _e106 = dBox;
    let _e107 = chXZ;
    let _e108 = chXY;
    let _e109 = chYZ;
    d_2 = max(_e106, max(_e107, max(_e108, _e109)));
    let _e114 = d_2;
    if (_e114 > 0.08f) {
        let _e117 = d_2;
        return _e117;
    }
    let _e120 = q;
    faceZ = smoothstep(0.06f, 0.135f, abs(_e120.z));
    let _e127 = q;
    let _e132 = faceZ;
    sideX = (smoothstep(0.76f, 0.84f, abs(_e127.x)) * (1f - _e132));
    let _e138 = p_11;
    let _e143 = p_11;
    notTopBot = (smoothstep(0.008f, 0.025f, _e138.y) * smoothstep(1.432f, 1.415f, _e143.y));
    let _e150 = q;
    notChamferX = smoothstep(0.855f, 0.828f, abs(_e150.x));
    let _e155 = faceZ;
    if (_e155 > 0.5f) {
        let _e158 = q;
        let _e160 = q;
        let _e166 = p_11;
        local_1 = vec2<f32>((_e158.x * sign((_e160.z + 0.0001f))), _e166.y);
    } else {
        let _e169 = q;
        let _e173 = p_11;
        local_1 = vec2<f32>((_e169.z + 2.5f), _e173.y);
    }
    let _e177 = local_1;
    formUV = _e177;
    let _e179 = formUV;
    let _e180 = evalPlank(_e179);
    pl = _e180;
    let _e184 = faceZ;
    let _e185 = notTopBot;
    let _e187 = notChamferX;
    faceWeight = ((_e184 * _e185) * _e187);
    let _e190 = sideX;
    let _e191 = notTopBot;
    sideWeight = (_e190 * _e191);
    let _e194 = disp;
    let _e195 = pl;
    let _e197 = pl;
    let _e202 = pl;
    let _e207 = faceWeight;
    let _e208 = sideWeight;
    disp = (_e194 + (((_e195.stepOffset + (_e197.groutFin * 0.0046f)) + (_e202.grain * 0.0024f)) * (_e207 + (_e208 * 0.55f))));
    let _e214 = formUV;
    let _e215 = pl;
    let _e217 = evalBugholes(_e214, _e215.seamDist);
    bughole = _e217;
    let _e219 = disp;
    let _e220 = bughole;
    let _e223 = faceWeight;
    let _e224 = sideWeight;
    disp = (_e219 - ((_e220 * 0.0045f) * (_e223 + (_e224 * 0.5f))));
    let _e230 = formUV;
    let _e231 = u.open;
    let _e235 = evalHoneycomb(_e230, clamp(_e231, 0f, 1f));
    hc = _e235;
    let _e237 = disp;
    let _e238 = hc;
    let _e242 = faceWeight;
    let _e243 = sideWeight;
    disp = (_e237 - ((_e238.x * 0.014f) * (_e242 + (_e243 * 0.65f))));
    let _e249 = d_2;
    let _e250 = disp;
    d_2 = (_e249 - (_e250 * 0.75f));
    let _e254 = faceZ;
    if (_e254 > 0.2f) {
        {
            let _e257 = q;
            let _e259 = p_11;
            let _e262 = nearestCone(vec2<f32>(_e257.x, _e259.y));
            cPos = _e262;
            let _e264 = q;
            let _e266 = p_11;
            let _e269 = cPos;
            r_1 = length((vec2<f32>(_e264.x, _e266.y) - _e269));
            let _e277 = q;
            zFromFace = (0.155f - abs(_e277.z));
            let _e284 = zFromFace;
            let _e285 = coneDepth;
            tDepth = clamp((_e284 / _e285), 0f, 1f);
            let _e293 = tDepth;
            coneRad = mix(0.044f, 0.021f, _e293);
            let _e296 = r_1;
            let _e297 = coneRad;
            dConeSide = ((_e296 - _e297) * 0.85f);
            let _e302 = zFromFace;
            let _e303 = coneDepth;
            dConeBack = (_e302 - _e303);
            let _e306 = dConeSide;
            let _e307 = dConeBack;
            dCavity = max(_e306, _e307);
            let _e310 = d_2;
            let _e311 = dCavity;
            let _e314 = smax(_e310, -(_e311), 0.0028f);
            d_2 = _e314;
            let _e322 = r_1;
            let _e325 = q;
            let _e328 = plugZ;
            dPlug = max((_e322 - 0.0205f), (abs((abs(_e325.z) - _e328)) - 0.0045f));
            let _e337 = r_1;
            dimple = (smoothstep(0.009f, 0.002f, _e337) * 0.0025f);
            let _e342 = dPlug;
            let _e343 = dimple;
            dPlug = (_e342 + _e343);
            let _e345 = d_2;
            let _e346 = dPlug;
            d_2 = min(_e345, _e346);
        }
    }
    let _e348 = d_2;
    return _e348;
}

fn mapScene(p_12: vec3<f32>) -> f32 {
    var p_13: vec3<f32>;

    p_13 = p_12;
    let _e16 = p_13;
    let _e18 = p_13;
    let _e19 = sdHero(_e18);
    return min(_e16.y, _e19);
}

fn calcNormal(p_14: vec3<f32>) -> vec3<f32> {
    var p_15: vec3<f32>;
    var e: f32 = 0.0011f;
    var k_4: vec2<f32> = vec2<f32>(1f, -1f);

    p_15 = p_14;
    let _e23 = k_4;
    let _e25 = p_15;
    let _e26 = k_4;
    let _e28 = e;
    let _e31 = mapScene((_e25 + (_e26.xyy * _e28)));
    let _e33 = k_4;
    let _e35 = p_15;
    let _e36 = k_4;
    let _e38 = e;
    let _e41 = mapScene((_e35 + (_e36.yyx * _e38)));
    let _e44 = k_4;
    let _e46 = p_15;
    let _e47 = k_4;
    let _e49 = e;
    let _e52 = mapScene((_e46 + (_e47.yxy * _e49)));
    let _e55 = k_4;
    let _e57 = p_15;
    let _e58 = k_4;
    let _e60 = e;
    let _e63 = mapScene((_e57 + (_e58.xxx * _e60)));
    return normalize(((((_e23.xyy * _e31) + (_e33.yyx * _e41)) + (_e44.yxy * _e52)) + (_e55.xxx * _e63)));
}

fn softShadowHero(ro: vec3<f32>, rd: vec3<f32>, tMin: f32, tMax: f32, k_5: f32) -> f32 {
    var ro_1: vec3<f32>;
    var rd_1: vec3<f32>;
    var tMin_1: f32;
    var tMax_1: f32;
    var k_6: f32;
    var res: f32 = 1f;
    var t: f32;
    var i_3: i32 = 0i;
    var h_1: f32;

    ro_1 = ro;
    rd_1 = rd;
    tMin_1 = tMin;
    tMax_1 = tMax;
    k_6 = k_5;
    let _e26 = tMin_1;
    t = _e26;
    loop {
        let _e30 = i_3;
        if !((_e30 < 48i)) {
            break;
        }
        {
            let _e37 = ro_1;
            let _e38 = rd_1;
            let _e39 = t;
            let _e42 = sdHero((_e37 + (_e38 * _e39)));
            h_1 = _e42;
            let _e44 = res;
            let _e45 = k_6;
            let _e46 = h_1;
            let _e48 = t;
            res = min(_e44, ((_e45 * _e46) / _e48));
            let _e51 = res;
            let _e54 = t;
            let _e55 = tMax_1;
            if ((_e51 < 0.002f) || (_e54 > _e55)) {
                break;
            }
            let _e58 = t;
            let _e59 = h_1;
            t = (_e58 + max(_e59, 0.015f));
        }
        continuing {
            let _e34 = i_3;
            i_3 = (_e34 + 1i);
        }
    }
    let _e63 = res;
    return clamp(_e63, 0f, 1f);
}

fn calcAO(p_16: vec3<f32>, n_1: vec3<f32>) -> f32 {
    var p_17: vec3<f32>;
    var n_2: vec3<f32>;
    var occ: f32 = 0f;
    var sca: f32 = 1f;
    var i_4: i32 = 1i;
    var h_2: f32;
    var d_3: f32;

    p_17 = p_16;
    n_2 = n_1;
    loop {
        let _e24 = i_4;
        if !((_e24 <= 5i)) {
            break;
        }
        {
            let _e32 = i_4;
            let _e35 = i_4;
            h_2 = ((((0.018f * f32(_e32)) * f32(_e35)) * 0.45f) + 0.012f);
            let _e43 = p_17;
            let _e44 = n_2;
            let _e45 = h_2;
            let _e48 = mapScene((_e43 + (_e44 * _e45)));
            d_3 = _e48;
            let _e50 = occ;
            let _e51 = h_2;
            let _e52 = d_3;
            let _e54 = sca;
            occ = (_e50 + ((_e51 - _e52) * _e54));
            let _e57 = sca;
            sca = (_e57 * 0.72f);
        }
        continuing {
            let _e28 = i_4;
            i_4 = (_e28 + 1i);
        }
    }
    let _e62 = occ;
    return clamp((1f - (1.95f * _e62)), 0.18f, 1f);
}

fn evalRainStains(uv_8: vec2<f32>, openVal_2: f32) -> vec2<f32> {
    var uv_9: vec2<f32>;
    var openVal_3: f32;
    var topDist: f32;
    var colNoise1_: f32;
    var colNoise2_: f32;
    var streakLen: f32;
    var topMask_1: f32;
    var dripPath: f32;
    var topRunoff: f32;
    var cPos_1: vec2<f32>;
    var dx: f32;
    var dy: f32;
    var coneStream: f32 = 0f;
    var coneLen: f32;
    var spread: f32;
    var wobble: f32;
    var xProf: f32;
    var yProf: f32;
    var capillary: f32;
    var darkRunoff: f32;
    var effEdge: f32;
    var effTex: f32;
    var eff: f32;

    uv_9 = uv_8;
    openVal_3 = openVal_2;
    let _e18 = openVal_3;
    if (_e18 <= 0.001f) {
        return vec2(0f);
    }
    let _e25 = uv_9;
    topDist = max(0f, (1.44f - _e25.y));
    let _e30 = uv_9;
    let _e38 = fbm2_(vec2<f32>(((_e30.x * 7.5f) + 1.7f), 2.1f));
    colNoise1_ = _e38;
    let _e40 = uv_9;
    let _e46 = uv_9;
    let _e51 = vnoise2_(vec2<f32>(((_e40.x * 26f) + 4.3f), (_e46.y * 1.4f)));
    colNoise2_ = _e51;
    let _e55 = colNoise1_;
    let _e59 = openVal_3;
    streakLen = (0.18f + ((0.58f * pow(_e55, 1.35f)) * _e59));
    let _e63 = streakLen;
    let _e67 = topDist;
    let _e71 = colNoise1_;
    let _e74 = colNoise2_;
    topMask_1 = (smoothstep((_e63 + 0.08f), 0f, _e67) * smoothstep(0.32f, 0.78f, ((_e71 * 0.65f) + (_e74 * 0.45f))));
    let _e83 = uv_9;
    let _e87 = uv_9;
    let _e95 = uv_9;
    let _e100 = vnoise2_(vec2<f32>(((_e83.x * 32f) + (sin((_e87.y * 8f)) * 0.35f)), (_e95.y * 2.2f)));
    dripPath = smoothstep(0.38f, 0.75f, _e100);
    let _e103 = topMask_1;
    let _e106 = dripPath;
    topRunoff = (_e103 * (0.45f + (0.55f * _e106)));
    let _e111 = uv_9;
    let _e112 = nearestCone(_e111);
    cPos_1 = _e112;
    let _e114 = uv_9;
    let _e116 = cPos_1;
    dx = (_e114.x - _e116.x);
    let _e120 = cPos_1;
    let _e122 = uv_9;
    dy = (_e120.y - _e122.y);
    let _e128 = dy;
    if (_e128 > 0.015f) {
        {
            let _e133 = cPos_1;
            let _e136 = hash12_((_e133 * 11.7f));
            let _e139 = openVal_3;
            coneLen = ((0.22f + (0.24f * _e136)) * _e139);
            let _e143 = dy;
            spread = (0.022f + (_e143 * 0.065f));
            let _e148 = uv_9;
            let _e152 = cPos_1;
            let _e157 = vnoise2_(vec2<f32>((_e148.y * 14f), (_e152.x * 9f)));
            wobble = ((_e157 - 0.5f) * 0.014f);
            let _e163 = dx;
            let _e164 = wobble;
            let _e166 = spread;
            xProf = exp(-(pow(((_e163 + _e164) / _e166), 2f)));
            let _e173 = coneLen;
            let _e177 = dy;
            let _e181 = dy;
            yProf = (smoothstep((_e173 + 0.06f), 0.02f, _e177) * smoothstep(0.015f, 0.055f, _e181));
            let _e185 = xProf;
            let _e186 = yProf;
            coneStream = ((_e185 * _e186) * 0.95f);
        }
    }
    let _e191 = openVal_3;
    let _e196 = uv_9;
    let _e201 = openVal_3;
    capillary = ((smoothstep(((0.14f * _e191) + 0.01f), 0f, _e196.y) * 0.38f) * _e201);
    let _e204 = topRunoff;
    let _e207 = coneStream;
    let _e211 = capillary;
    let _e213 = openVal_3;
    darkRunoff = clamp(((((_e204 * 0.78f) + (_e207 * 0.9f)) + _e211) * _e213), 0f, 1f);
    let _e221 = darkRunoff;
    let _e225 = darkRunoff;
    effEdge = (smoothstep(0.12f, 0.38f, _e221) * smoothstep(0.75f, 0.32f, _e225));
    let _e231 = uv_9;
    let _e239 = fbm2_(((_e231 * vec2<f32>(18f, 10f)) + vec2(7.1f)));
    effTex = smoothstep(0.45f, 0.82f, _e239);
    let _e242 = effEdge;
    let _e243 = effTex;
    let _e245 = openVal_3;
    eff = (((_e242 * _e243) * _e245) * 0.65f);
    let _e250 = darkRunoff;
    let _e251 = eff;
    return vec2<f32>(_e250, _e251);
}

fn sampleStudioEnv(rd_2: vec3<f32>, lightMode: i32) -> vec3<f32> {
    var rd_3: vec3<f32>;
    var lightMode_1: i32;
    var y: f32;
    var skyBot: vec3<f32> = vec3<f32>(0.14f, 0.145f, 0.155f);
    var skyMid: vec3<f32> = vec3<f32>(0.24f, 0.25f, 0.265f);
    var skyTop: vec3<f32> = vec3<f32>(0.32f, 0.335f, 0.355f);
    var col: vec3<f32>;
    var topDir: vec3<f32> = vec3<f32>(-0.15029337f, 0.9418384f, 0.30058673f);
    var topBox: f32;
    var keyBoxDir: vec3<f32> = vec3<f32>(-0.61984503f, 0.55986005f, 0.54986256f);
    var keyBox: f32;
    var rimDir: vec3<f32> = vec3<f32>(0.7204324f, 0.48028824f, -0.5003003f);
    var rimStrip: f32;
    var negFlag1_: vec3<f32> = vec3<f32>(0.7819966f, 0.12030718f, 0.6115615f);
    var flag1_: f32;
    var negFlag2_: vec3<f32> = vec3<f32>(-0.820082f, 0.050005004f, -0.57005703f);
    var flag2_: f32;
    var local_2: vec3<f32>;
    var keyTint: vec3<f32>;
    var local_3: vec3<f32>;
    var rimTint: vec3<f32>;
    var local_4: f32;

    rd_3 = rd_2;
    lightMode_1 = lightMode;
    let _e18 = rd_3;
    y = clamp(_e18.y, -1f, 1f);
    let _e40 = lightMode_1;
    if (_e40 == 1i) {
        {
            skyBot = vec3(0.15f);
            skyMid = vec3(0.25f);
            skyTop = vec3(0.34f);
        }
    } else {
        let _e49 = lightMode_1;
        if (_e49 == 2i) {
            {
                skyBot = vec3<f32>(0.09f, 0.095f, 0.105f);
                skyMid = vec3<f32>(0.15f, 0.155f, 0.168f);
                skyTop = vec3<f32>(0.2f, 0.21f, 0.225f);
            }
        } else {
            let _e64 = lightMode_1;
            if (_e64 == 3i) {
                {
                    skyBot = vec3<f32>(0.12f, 0.125f, 0.135f);
                    skyMid = vec3<f32>(0.28f, 0.295f, 0.315f);
                    skyTop = vec3<f32>(0.38f, 0.4f, 0.43f);
                }
            }
        }
    }
    let _e79 = skyBot;
    let _e80 = skyMid;
    let _e84 = y;
    col = mix(_e79, _e80, vec3(smoothstep(-0.25f, 0.18f, _e84)));
    let _e89 = col;
    let _e90 = skyTop;
    let _e93 = y;
    col = mix(_e89, _e90, vec3(smoothstep(0.18f, 0.85f, _e93)));
    let _e110 = rd_3;
    let _e111 = topDir;
    topBox = smoothstep(0.76f, 0.93f, dot(_e110, _e111));
    let _e126 = lightMode_1;
    if (_e126 == 2i) {
        keyBoxDir = vec3<f32>(-0.9405645f, 0.24014412f, 0.24014412f);
    }
    let _e139 = lightMode_1;
    if (_e139 == 3i) {
        keyBoxDir = vec3<f32>(-0.1506796f, 0.42190287f, -0.8940323f);
    }
    let _e155 = rd_3;
    let _e156 = keyBoxDir;
    keyBox = smoothstep(0.78f, 0.94f, dot(_e155, _e156));
    let _e173 = rd_3;
    let _e174 = rimDir;
    rimStrip = smoothstep(0.84f, 0.96f, dot(_e173, _e174));
    let _e190 = rd_3;
    let _e191 = negFlag1_;
    flag1_ = smoothstep(0.74f, 0.91f, dot(_e190, _e191));
    let _e209 = rd_3;
    let _e210 = negFlag2_;
    flag2_ = smoothstep(0.78f, 0.93f, dot(_e209, _e210));
    let _e214 = lightMode_1;
    if (_e214 == 1i) {
        local_2 = vec3(1f);
    } else {
        local_2 = vec3<f32>(1.03f, 1.01f, 0.97f);
    }
    let _e224 = local_2;
    keyTint = _e224;
    let _e226 = lightMode_1;
    if (_e226 == 1i) {
        local_3 = vec3(1f);
    } else {
        local_3 = vec3<f32>(0.94f, 0.97f, 1.04f);
    }
    let _e236 = local_3;
    rimTint = _e236;
    let _e238 = col;
    let _e239 = topBox;
    col = (_e238 + ((_e239 * 0.55f) * vec3(1f)));
    let _e246 = col;
    let _e247 = keyBox;
    let _e248 = lightMode_1;
    if (_e248 == 3i) {
        local_4 = 1.35f;
    } else {
        local_4 = 0.95f;
    }
    let _e254 = local_4;
    let _e256 = keyTint;
    col = (_e246 + ((_e247 * _e254) * _e256));
    let _e259 = col;
    let _e260 = rimStrip;
    let _e263 = rimTint;
    col = (_e259 + ((_e260 * 0.52f) * _e263));
    let _e266 = col;
    let _e269 = flag1_;
    col = (_e266 * (1f - (0.52f * _e269)));
    let _e273 = col;
    let _e276 = flag2_;
    col = (_e273 * (1f - (0.38f * _e276)));
    let _e280 = col;
    return _e280;
}

fn D_GGX(NoH: f32, r_2: f32) -> f32 {
    var NoH_1: f32;
    var r_3: f32;
    var a_7: f32;
    var a2_: f32;
    var d_4: f32;

    NoH_1 = NoH;
    r_3 = r_2;
    let _e18 = r_3;
    let _e19 = r_3;
    a_7 = (_e18 * _e19);
    let _e22 = a_7;
    let _e23 = a_7;
    a2_ = (_e22 * _e23);
    let _e26 = NoH_1;
    let _e27 = NoH_1;
    let _e29 = a2_;
    d_4 = (((_e26 * _e27) * (_e29 - 1f)) + 1f);
    let _e36 = a2_;
    let _e38 = d_4;
    let _e40 = d_4;
    return (_e36 / (((3.1415927f * _e38) * _e40) + 0.000001f));
}

fn V_SmithGGX(NoV: f32, NoL: f32, r_4: f32) -> f32 {
    var NoV_1: f32;
    var NoL_1: f32;
    var r_5: f32;
    var a_8: f32;
    var a2_1: f32;
    var gv: f32;
    var gl: f32;

    NoV_1 = NoV;
    NoL_1 = NoL;
    r_5 = r_4;
    let _e20 = r_5;
    let _e21 = r_5;
    a_8 = (_e20 * _e21);
    let _e24 = a_8;
    let _e25 = a_8;
    a2_1 = (_e24 * _e25);
    let _e28 = NoL_1;
    let _e29 = NoV_1;
    let _e30 = NoV_1;
    let _e33 = a2_1;
    let _e36 = a2_1;
    gv = (_e28 * sqrt((((_e29 * _e30) * (1f - _e33)) + _e36)));
    let _e41 = NoV_1;
    let _e42 = NoL_1;
    let _e43 = NoL_1;
    let _e46 = a2_1;
    let _e49 = a2_1;
    gl = (_e41 * sqrt((((_e42 * _e43) * (1f - _e46)) + _e49)));
    let _e55 = gv;
    let _e56 = gl;
    return (0.5f / ((_e55 + _e56) + 0.00001f));
}

fn F_Schlick(VoH: f32, F0_: vec3<f32>) -> vec3<f32> {
    var VoH_1: f32;
    var F0_1: vec3<f32>;

    VoH_1 = VoH;
    F0_1 = F0_;
    let _e18 = F0_1;
    let _e20 = F0_1;
    let _e24 = VoH_1;
    return (_e18 + ((vec3(1f) - _e20) * pow(clamp((1f - _e24), 0f, 1f), 5f)));
}

fn evalDirectLight(N: vec3<f32>, V: vec3<f32>, L: vec3<f32>, lightCol: vec3<f32>, albedo: vec3<f32>, roughness: f32, metallic: f32) -> vec3<f32> {
    var N_1: vec3<f32>;
    var V_1: vec3<f32>;
    var L_1: vec3<f32>;
    var lightCol_1: vec3<f32>;
    var albedo_1: vec3<f32>;
    var roughness_1: f32;
    var metallic_1: f32;
    var NoL_2: f32;
    var NoV_2: f32;
    var H: vec3<f32>;
    var NoH_2: f32;
    var VoH_2: f32;
    var F0_2: vec3<f32>;
    var D: f32;
    var Vis: f32;
    var F: vec3<f32>;
    var kD: vec3<f32>;
    var diff: vec3<f32>;
    var spec: vec3<f32>;

    N_1 = N;
    V_1 = V;
    L_1 = L;
    lightCol_1 = lightCol;
    albedo_1 = albedo;
    roughness_1 = roughness;
    metallic_1 = metallic;
    let _e28 = N_1;
    let _e29 = L_1;
    NoL_2 = max(dot(_e28, _e29), 0f);
    let _e34 = NoL_2;
    if (_e34 <= 0f) {
        return vec3(0f);
    }
    let _e39 = N_1;
    let _e40 = V_1;
    NoV_2 = max(dot(_e39, _e40), 0.001f);
    let _e45 = V_1;
    let _e46 = L_1;
    H = normalize((_e45 + _e46));
    let _e50 = N_1;
    let _e51 = H;
    NoH_2 = max(dot(_e50, _e51), 0f);
    let _e56 = V_1;
    let _e57 = H;
    VoH_2 = max(dot(_e56, _e57), 0f);
    let _e64 = albedo_1;
    let _e65 = metallic_1;
    F0_2 = mix(vec3(0.04f), _e64, vec3(_e65));
    let _e69 = NoH_2;
    let _e70 = roughness_1;
    let _e71 = D_GGX(_e69, _e70);
    D = _e71;
    let _e73 = NoV_2;
    let _e74 = NoL_2;
    let _e75 = roughness_1;
    let _e76 = V_SmithGGX(_e73, _e74, _e75);
    Vis = _e76;
    let _e78 = VoH_2;
    let _e79 = F0_2;
    let _e80 = F_Schlick(_e78, _e79);
    F = _e80;
    let _e83 = F;
    let _e87 = metallic_1;
    kD = ((vec3(1f) - _e83) * (1f - _e87));
    let _e91 = kD;
    let _e92 = albedo_1;
    diff = ((_e91 * _e92) / vec3(3.1415927f));
    let _e98 = D;
    let _e99 = Vis;
    let _e101 = F;
    spec = ((_e98 * _e99) * _e101);
    let _e104 = diff;
    let _e105 = spec;
    let _e107 = lightCol_1;
    let _e109 = NoL_2;
    return (((_e104 + _e105) * _e107) * _e109);
}

fn acesToneMap(x_2: vec3<f32>) -> vec3<f32> {
    var x_3: vec3<f32>;
    var a_9: f32 = 2.51f;
    var b_6: f32 = 0.03f;
    var c_1: f32 = 2.43f;
    var d_5: f32 = 0.59f;
    var e_1: f32 = 0.14f;

    x_3 = x_2;
    let _e26 = x_3;
    let _e27 = a_9;
    let _e28 = x_3;
    let _e30 = b_6;
    let _e34 = x_3;
    let _e35 = c_1;
    let _e36 = x_3;
    let _e38 = d_5;
    let _e42 = e_1;
    return clamp(((_e26 * ((_e27 * _e28) + vec3(_e30))) / ((_e34 * ((_e35 * _e36) + vec3(_e38))) + vec3(_e42))), vec3(0f), vec3(1f));
}

fn perturbConcreteNormal(p_18: vec3<f32>, N_2: vec3<f32>) -> vec3<f32> {
    var p_19: vec3<f32>;
    var N_3: vec3<f32>;
    var q_1: vec3<f32>;
    var faceZ_1: f32;
    var local_5: vec2<f32>;
    var uv_10: vec2<f32>;
    var eps: f32 = 0.0018f;
    var h0_: f32;
    var hx: f32;
    var hy: f32;
    var grad: vec2<f32>;
    var strength: f32 = 0.00055f;
    var local_6: vec3<f32>;
    var up: vec3<f32>;
    var T: vec3<f32>;
    var B: vec3<f32>;

    p_19 = p_18;
    N_3 = N_2;
    let _e18 = p_19;
    q_1 = (_e18 - SLAB_CENTER);
    let _e23 = q_1;
    faceZ_1 = smoothstep(0.05f, 0.12f, abs(_e23.z));
    let _e28 = faceZ_1;
    if (_e28 > 0.5f) {
        let _e31 = q_1;
        let _e33 = q_1;
        let _e39 = p_19;
        local_5 = vec2<f32>((_e31.x * sign((_e33.z + 0.0001f))), _e39.y);
    } else {
        let _e42 = q_1;
        let _e46 = p_19;
        local_5 = vec2<f32>((_e42.z + 2.5f), _e46.y);
    }
    let _e50 = local_5;
    uv_10 = _e50;
    let _e54 = uv_10;
    let _e59 = vnoise2_((_e54 * vec2<f32>(18f, 190f)));
    let _e62 = uv_10;
    let _e65 = vnoise2_((_e62 * 135f));
    h0_ = ((_e59 * 0.55f) + (_e65 * 0.45f));
    let _e70 = uv_10;
    let _e71 = eps;
    let _e79 = vnoise2_(((_e70 + vec2<f32>(_e71, 0f)) * vec2<f32>(18f, 190f)));
    let _e82 = uv_10;
    let _e83 = eps;
    let _e89 = vnoise2_(((_e82 + vec2<f32>(_e83, 0f)) * 135f));
    hx = ((_e79 * 0.55f) + (_e89 * 0.45f));
    let _e94 = uv_10;
    let _e96 = eps;
    let _e103 = vnoise2_(((_e94 + vec2<f32>(0f, _e96)) * vec2<f32>(18f, 190f)));
    let _e106 = uv_10;
    let _e108 = eps;
    let _e113 = vnoise2_(((_e106 + vec2<f32>(0f, _e108)) * 135f));
    hy = ((_e103 * 0.55f) + (_e113 * 0.45f));
    let _e118 = hx;
    let _e119 = h0_;
    let _e121 = hy;
    let _e122 = h0_;
    let _e125 = eps;
    grad = (vec2<f32>((_e118 - _e119), (_e121 - _e122)) / vec2(_e125));
    let _e131 = N_3;
    if (abs(_e131.y) < 0.95f) {
        local_6 = vec3<f32>(0f, 1f, 0f);
    } else {
        local_6 = vec3<f32>(1f, 0f, 0f);
    }
    let _e145 = local_6;
    up = _e145;
    let _e147 = up;
    let _e148 = N_3;
    T = normalize(cross(_e147, _e148));
    let _e152 = N_3;
    let _e153 = T;
    B = cross(_e152, _e153);
    let _e156 = N_3;
    let _e157 = T;
    let _e158 = grad;
    let _e161 = B;
    let _e162 = grad;
    let _e166 = strength;
    return normalize((_e156 - (((_e157 * _e158.x) + (_e161 * _e162.y)) * _e166)));
}

fn main_1() {
    var fragCoord: vec2<f32>;
    var uv_11: vec2<f32>;
    var openVal_4: f32;
    var ro_2: vec3<f32>;
    var ta: vec3<f32>;
    var fov: f32;
    var subtleOrbit: f32;
    var ww: vec3<f32>;
    var uu: vec3<f32>;
    var vv: vec3<f32>;
    var rd_4: vec3<f32>;
    var t_1: f32 = 0f;
    var tMax_2: f32 = 18f;
    var hit: bool = false;
    var i_5: i32 = 0i;
    var p_20: vec3<f32>;
    var h_3: f32;
    var local_7: f32;
    var stepScale: f32;
    var col_1: vec3<f32>;
    var p_21: vec3<f32>;
    var dHero: f32;
    var isBench: bool;
    var N_4: vec3<f32>;
    var V_2: vec3<f32>;
    var albedo_2: vec3<f32>;
    var roughness_2: f32;
    var metallic_2: f32 = 0f;
    var benchMacro: f32;
    var benchFine: f32;
    var benchCol: vec3<f32>;
    var distFade: f32;
    var q_2: vec3<f32>;
    var faceZ_2: f32;
    var local_8: vec2<f32>;
    var formUV_1: vec2<f32>;
    var pl_1: PlankInfo;
    var mottle: f32;
    var fineMottle: f32;
    var plankTint: f32;
    var cementLight: vec3<f32> = vec3<f32>(0.56f, 0.57f, 0.565f);
    var cementMid: vec3<f32> = vec3<f32>(0.45f, 0.46f, 0.458f);
    var cementDark: vec3<f32> = vec3<f32>(0.34f, 0.35f, 0.355f);
    var bughole_1: f32;
    var cPos_2: vec2<f32>;
    var r_6: f32;
    var zFromFace_1: f32;
    var inCone: f32;
    var onPlug: f32;
    var plugTex: f32;
    var plugCol: vec3<f32>;
    var rain: vec2<f32>;
    var stainCol: vec3<f32> = vec3<f32>(0.16f, 0.165f, 0.16f);
    var hc_1: vec2<f32>;
    var ag: vec2<f32>;
    var pebbleHue: f32;
    var pebA: vec3<f32> = vec3<f32>(0.38f, 0.35f, 0.31f);
    var pebB: vec3<f32> = vec3<f32>(0.24f, 0.25f, 0.27f);
    var pebC: vec3<f32> = vec3<f32>(0.5f, 0.47f, 0.42f);
    var pebbleCol: vec3<f32>;
    var voidMortar: vec3<f32> = vec3<f32>(0.19f, 0.195f, 0.19f);
    var hcCol: vec3<f32>;
    var edgeChamf: f32;
    var luma: f32;
    var keyDir: vec3<f32>;
    var fillDir: vec3<f32>;
    var rimDir_1: vec3<f32>;
    var keyCol: vec3<f32>;
    var fillCol: vec3<f32>;
    var rimCol: vec3<f32>;
    var shadowK: f32 = 14f;
    var shKey: f32;
    var ao: f32;
    var Lo: vec3<f32> = vec3(0f);
    var envDiff: vec3<f32>;
    var R: vec3<f32>;
    var envSpec: vec3<f32>;
    var NoV_3: f32;
    var F0_3: vec3<f32>;
    var F_1: vec3<f32>;
    var kD_1: vec3<f32>;
    var ambient: vec3<f32>;
    var benchBounce: f32;
    var local_9: vec3<f32>;
    var bounceCol: vec3<f32>;
    var fog: f32;
    var qv: vec2<f32>;
    var vig: f32;

    let _e15 = gl_FragCoord_1;
    fragCoord = _e15.xy;
    let _e18 = fragCoord;
    let _e20 = u.res;
    let _e23 = u.res;
    uv_11 = ((_e18 - (0.5f * _e20)) / vec2(_e23.y));
    let _e28 = u.open;
    openVal_4 = clamp(_e28, 0f, 1f);
    let _e36 = u.cam_mode;
    if (_e36 == 1i) {
        {
            ro_2 = vec3<f32>(0.24f, 0.46f, 0.92f);
            ta = vec3<f32>(-0.04f, 0.38f, 0.14f);
            fov = 1.65f;
        }
    } else {
        {
            let _e49 = u.time;
            subtleOrbit = (sin((_e49 * 0.18f)) * 0.04f);
            let _e57 = subtleOrbit;
            ro_2 = vec3<f32>((0.82f + _e57), 0.94f, 2.38f);
            ta = vec3<f32>(0.02f, 0.68f, 0f);
            fov = 1.62f;
        }
    }
    let _e67 = ta;
    let _e68 = ro_2;
    ww = normalize((_e67 - _e68));
    let _e72 = ww;
    uu = normalize(cross(_e72, vec3<f32>(0f, 1f, 0f)));
    let _e80 = uu;
    let _e81 = ww;
    vv = cross(_e80, _e81);
    let _e84 = uv_11;
    let _e86 = uu;
    let _e88 = uv_11;
    let _e90 = vv;
    let _e93 = fov;
    let _e94 = ww;
    rd_4 = normalize((((_e84.x * _e86) + (_e88.y * _e90)) + (_e93 * _e94)));
    loop {
        let _e107 = i_5;
        if !((_e107 < 115i)) {
            break;
        }
        {
            let _e114 = ro_2;
            let _e115 = rd_4;
            let _e116 = t_1;
            p_20 = (_e114 + (_e115 * _e116));
            let _e120 = p_20;
            let _e121 = mapScene(_e120);
            h_3 = _e121;
            let _e123 = h_3;
            let _e126 = t_1;
            if (_e123 < (0.0007f * (1f + (_e126 * 0.35f)))) {
                {
                    hit = true;
                    break;
                }
            }
            let _e133 = t_1;
            let _e136 = h_3;
            if ((_e133 < 4f) && (_e136 < 0.05f)) {
                local_7 = 0.72f;
            } else {
                local_7 = 0.95f;
            }
            let _e143 = local_7;
            stepScale = _e143;
            let _e145 = t_1;
            let _e146 = h_3;
            let _e147 = stepScale;
            t_1 = (_e145 + (_e146 * _e147));
            let _e150 = t_1;
            let _e151 = tMax_2;
            if (_e150 > _e151) {
                break;
            }
        }
        continuing {
            let _e111 = i_5;
            i_5 = (_e111 + 1i);
        }
    }
    let _e153 = rd_4;
    let _e154 = u.light_mode;
    let _e155 = sampleStudioEnv(_e153, _e154);
    col_1 = _e155;
    let _e157 = hit;
    if _e157 {
        {
            let _e158 = ro_2;
            let _e159 = rd_4;
            let _e160 = t_1;
            p_21 = (_e158 + (_e159 * _e160));
            let _e164 = p_21;
            let _e165 = sdHero(_e164);
            dHero = _e165;
            let _e167 = p_21;
            let _e169 = dHero;
            isBench = (_e167.y <= (_e169 + 0.001f));
            let _e174 = p_21;
            let _e175 = calcNormal(_e174);
            N_4 = _e175;
            let _e177 = rd_4;
            V_2 = -(_e177);
            let _e184 = isBench;
            if _e184 {
                {
                    let _e185 = p_21;
                    let _e192 = fbm2_(((_e185.xz * 1.15f) + vec2(3.2f)));
                    benchMacro = _e192;
                    let _e194 = p_21;
                    let _e198 = vnoise2_((_e194.xz * 28f));
                    benchFine = _e198;
                    let _e208 = benchMacro;
                    let _e211 = benchFine;
                    benchCol = mix(vec3<f32>(0.145f, 0.15f, 0.158f), vec3<f32>(0.185f, 0.19f, 0.198f), vec3(((_e208 * 0.75f) + (_e211 * 0.25f))));
                    let _e220 = p_21;
                    distFade = smoothstep(1.2f, 7.5f, length(_e220.xz));
                    let _e225 = benchCol;
                    let _e230 = distFade;
                    benchCol = mix(_e225, vec3<f32>(0.13f, 0.135f, 0.142f), vec3(_e230));
                    let _e233 = benchCol;
                    albedo_2 = _e233;
                    let _e236 = benchFine;
                    roughness_2 = mix(0.76f, 0.88f, _e236);
                }
            } else {
                {
                    let _e238 = p_21;
                    let _e239 = N_4;
                    let _e240 = perturbConcreteNormal(_e238, _e239);
                    N_4 = _e240;
                    let _e241 = p_21;
                    q_2 = (_e241 - SLAB_CENTER);
                    let _e246 = q_2;
                    faceZ_2 = smoothstep(0.05f, 0.12f, abs(_e246.z));
                    let _e251 = faceZ_2;
                    if (_e251 > 0.5f) {
                        let _e254 = q_2;
                        let _e256 = q_2;
                        let _e262 = p_21;
                        local_8 = vec2<f32>((_e254.x * sign((_e256.z + 0.0001f))), _e262.y);
                    } else {
                        let _e265 = q_2;
                        let _e269 = p_21;
                        local_8 = vec2<f32>((_e265.z + 2.5f), _e269.y);
                    }
                    let _e273 = local_8;
                    formUV_1 = _e273;
                    let _e275 = formUV_1;
                    let _e276 = evalPlank(_e275);
                    pl_1 = _e276;
                    let _e278 = p_21;
                    let _e282 = p_21;
                    let _e289 = fbm2_(((_e278.xy * 1.85f) + vec2<f32>((_e282.z * 3.1f), 4.2f)));
                    mottle = _e289;
                    let _e291 = p_21;
                    let _e299 = fbm2_(((_e291.xy * 9.5f) + vec2<f32>(11.3f, 2.7f)));
                    fineMottle = _e299;
                    let _e301 = pl_1;
                    let _e307 = hash11_(((_e301.id * 31.3f) + 5.1f));
                    plankTint = ((_e307 - 0.5f) * 0.065f);
                    let _e328 = cementDark;
                    let _e329 = cementLight;
                    let _e331 = mottle;
                    let _e335 = plankTint;
                    albedo_2 = mix(_e328, _e329, vec3(clamp(((0.25f + (_e331 * 0.65f)) + _e335), 0f, 1f)));
                    let _e342 = albedo_2;
                    let _e343 = cementMid;
                    let _e344 = fineMottle;
                    albedo_2 = mix(_e342, _e343, vec3((_e344 * 0.35f)));
                    let _e349 = albedo_2;
                    let _e351 = pl_1;
                    let _e356 = pl_1;
                    albedo_2 = (_e349 * ((1f + (_e351.grain * 0.085f)) - (_e356.knotMask * 0.11f)));
                    let _e362 = albedo_2;
                    let _e367 = pl_1;
                    albedo_2 = mix(_e362, vec3<f32>(0.6f, 0.605f, 0.595f), vec3((_e367.groutFin * 0.42f)));
                    let _e374 = fineMottle;
                    let _e378 = pl_1;
                    roughness_2 = clamp(((0.84f + (_e374 * 0.1f)) - (_e378.groutFin * 0.08f)), 0.72f, 0.95f);
                    let _e386 = formUV_1;
                    let _e387 = pl_1;
                    let _e389 = evalBugholes(_e386, _e387.seamDist);
                    bughole_1 = _e389;
                    let _e391 = albedo_2;
                    let _e393 = bughole_1;
                    albedo_2 = (_e391 * (1f - (_e393 * 0.36f)));
                    let _e398 = roughness_2;
                    let _e400 = bughole_1;
                    roughness_2 = mix(_e398, 0.95f, _e400);
                    let _e402 = faceZ_2;
                    if (_e402 > 0.25f) {
                        {
                            let _e405 = q_2;
                            let _e407 = p_21;
                            let _e410 = nearestCone(vec2<f32>(_e405.x, _e407.y));
                            cPos_2 = _e410;
                            let _e412 = q_2;
                            let _e414 = p_21;
                            let _e417 = cPos_2;
                            r_6 = length((vec2<f32>(_e412.x, _e414.y) - _e417));
                            let _e425 = q_2;
                            zFromFace_1 = (0.155f - abs(_e425.z));
                            let _e432 = r_6;
                            let _e436 = zFromFace_1;
                            inCone = (smoothstep(0.048f, 0.04f, _e432) * smoothstep(0.002f, 0.01f, _e436));
                            let _e440 = albedo_2;
                            let _e445 = inCone;
                            albedo_2 = mix(_e440, vec3<f32>(0.36f, 0.37f, 0.375f), vec3((_e445 * 0.45f)));
                            let _e450 = roughness_2;
                            let _e452 = inCone;
                            roughness_2 = mix(_e450, 0.68f, (_e452 * 0.5f));
                            let _e458 = r_6;
                            let _e462 = zFromFace_1;
                            onPlug = (smoothstep(0.022f, 0.018f, _e458) * smoothstep(0.024f, 0.03f, _e462));
                            let _e466 = onPlug;
                            if (_e466 > 0.01f) {
                                {
                                    let _e469 = q_2;
                                    let _e471 = p_21;
                                    let _e476 = vnoise2_((vec2<f32>(_e469.x, _e471.y) * 140f));
                                    plugTex = _e476;
                                    let _e486 = plugTex;
                                    plugCol = mix(vec3<f32>(0.24f, 0.25f, 0.26f), vec3<f32>(0.31f, 0.32f, 0.33f), vec3(_e486));
                                    let _e490 = albedo_2;
                                    let _e491 = plugCol;
                                    let _e492 = onPlug;
                                    albedo_2 = mix(_e490, _e491, vec3(_e492));
                                    let _e495 = roughness_2;
                                    let _e497 = onPlug;
                                    roughness_2 = mix(_e495, 0.52f, _e497);
                                    let _e499 = metallic_2;
                                    let _e501 = onPlug;
                                    metallic_2 = mix(_e499, 0.35f, _e501);
                                }
                            }
                        }
                    }
                    let _e503 = openVal_4;
                    if (_e503 > 0.001f) {
                        {
                            let _e506 = formUV_1;
                            let _e507 = openVal_4;
                            let _e508 = evalRainStains(_e506, _e507);
                            rain = _e508;
                            let _e515 = albedo_2;
                            let _e516 = stainCol;
                            let _e517 = rain;
                            albedo_2 = mix(_e515, _e516, vec3((_e517.x * 0.68f)));
                            let _e523 = albedo_2;
                            let _e528 = rain;
                            albedo_2 = mix(_e523, vec3<f32>(0.68f, 0.685f, 0.675f), vec3((_e528.y * 0.55f)));
                            let _e534 = roughness_2;
                            let _e536 = rain;
                            roughness_2 = mix(_e534, 0.7f, (_e536.x * 0.35f));
                            let _e541 = formUV_1;
                            let _e542 = openVal_4;
                            let _e543 = evalHoneycomb(_e541, _e542);
                            hc_1 = _e543;
                            let _e545 = hc_1;
                            if (_e545.x > 0.001f) {
                                {
                                    let _e549 = formUV_1;
                                    let _e556 = voronoi2_(((_e549 * 42f) + vec2<f32>(11.3f, 4.7f)));
                                    ag = _e556;
                                    let _e558 = ag;
                                    pebbleHue = _e558.y;
                                    let _e576 = pebA;
                                    let _e577 = pebB;
                                    let _e580 = pebbleHue;
                                    let _e584 = pebC;
                                    let _e587 = pebbleHue;
                                    pebbleCol = mix(mix(_e576, _e577, vec3(smoothstep(0.2f, 0.6f, _e580))), _e584, vec3(smoothstep(0.65f, 0.95f, _e587)));
                                    let _e597 = voidMortar;
                                    let _e598 = pebbleCol;
                                    let _e599 = hc_1;
                                    hcCol = mix(_e597, _e598, vec3(_e599.y));
                                    let _e604 = albedo_2;
                                    let _e605 = hcCol;
                                    let _e606 = hc_1;
                                    albedo_2 = mix(_e604, _e605, vec3(clamp((_e606.x * 1.15f), 0f, 1f)));
                                    let _e615 = roughness_2;
                                    let _e618 = hc_1;
                                    let _e621 = hc_1;
                                    roughness_2 = mix(_e615, mix(0.94f, 0.58f, _e618.y), clamp(_e621.x, 0f, 1f));
                                }
                            }
                        }
                    }
                    let _e629 = q_2;
                    let _e635 = p_21;
                    edgeChamf = (smoothstep(0.81f, 0.855f, abs(_e629.x)) + smoothstep(1.39f, 1.435f, _e635.y));
                    let _e640 = albedo_2;
                    let _e641 = albedo_2;
                    let _e644 = edgeChamf;
                    albedo_2 = mix(_e640, (_e641 * 1.06f), vec3((clamp(_e644, 0f, 1f) * 0.45f)));
                }
            }
            let _e652 = u.light_mode;
            if (_e652 == 1i) {
                {
                    let _e655 = albedo_2;
                    luma = dot(_e655, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
                    let _e662 = luma;
                    albedo_2 = vec3(_e662);
                }
            }
            let _e672 = u.light_mode;
            if (_e672 == 1i) {
                {
                    keyDir = vec3<f32>(-0.60168713f, 0.6217433f, 0.5014059f);
                    fillDir = vec3<f32>(0.6519916f, 0.3510724f, 0.6720529f);
                    rimDir_1 = vec3<f32>(0.45112923f, 0.5513802f, -0.7017566f);
                    keyCol = vec3(2.45f);
                    fillCol = vec3(0.55f);
                    rimCol = vec3(0.75f);
                    shadowK = 14f;
                }
            } else {
                let _e711 = u.light_mode;
                if (_e711 == 2i) {
                    {
                        keyDir = vec3<f32>(-0.9425957f, 0.25069034f, 0.2206075f);
                        fillDir = vec3<f32>(0.550744f, 0.42056814f, 0.72097397f);
                        rimDir_1 = vec3<f32>(0.8028552f, 0.35124916f, -0.48171312f);
                        keyCol = vec3<f32>(3.1f, 2.98f, 2.82f);
                        fillCol = vec3<f32>(0.38f, 0.41f, 0.46f);
                        rimCol = vec3<f32>(0.62f, 0.66f, 0.72f);
                        shadowK = 20f;
                    }
                } else {
                    let _e756 = u.light_mode;
                    if (_e756 == 3i) {
                        {
                            keyDir = vec3<f32>(-0.22097443f, 0.5223032f, -0.823632f);
                            fillDir = vec3<f32>(-0.44943854f, 0.39950097f, 0.79900193f);
                            rimDir_1 = vec3<f32>(0.6795584f, 0.44970778f, -0.57962334f);
                            keyCol = vec3<f32>(2.85f, 2.9f, 3f);
                            fillCol = vec3<f32>(0.88f, 0.89f, 0.91f);
                            rimCol = vec3<f32>(1.45f, 1.48f, 1.55f);
                            shadowK = 12f;
                        }
                    } else {
                        {
                            keyDir = vec3<f32>(-0.6194737f, 0.57950765f, 0.5295501f);
                            fillDir = vec3<f32>(0.6830119f, 0.3816831f, 0.62274617f);
                            rimDir_1 = vec3<f32>(0.52062505f, 0.5406492f, -0.6607934f);
                            keyCol = vec3<f32>(2.55f, 2.48f, 2.38f);
                            fillCol = vec3<f32>(0.52f, 0.56f, 0.63f);
                            rimCol = vec3<f32>(0.85f, 0.89f, 0.96f);
                            shadowK = 14f;
                        }
                    }
                }
            }
            let _e845 = p_21;
            let _e846 = N_4;
            let _e850 = keyDir;
            let _e853 = shadowK;
            let _e854 = softShadowHero((_e845 + (_e846 * 0.014f)), _e850, 0.025f, 6.5f, _e853);
            shKey = _e854;
            let _e856 = p_21;
            let _e857 = N_4;
            let _e858 = calcAO(_e856, _e857);
            ao = _e858;
            let _e863 = Lo;
            let _e864 = N_4;
            let _e865 = V_2;
            let _e866 = keyDir;
            let _e867 = keyCol;
            let _e868 = albedo_2;
            let _e869 = roughness_2;
            let _e870 = metallic_2;
            let _e871 = evalDirectLight(_e864, _e865, _e866, _e867, _e868, _e869, _e870);
            let _e872 = shKey;
            Lo = (_e863 + (_e871 * _e872));
            let _e875 = Lo;
            let _e876 = N_4;
            let _e877 = V_2;
            let _e878 = fillDir;
            let _e879 = fillCol;
            let _e880 = albedo_2;
            let _e881 = roughness_2;
            let _e882 = metallic_2;
            let _e883 = evalDirectLight(_e876, _e877, _e878, _e879, _e880, _e881, _e882);
            let _e886 = ao;
            Lo = (_e875 + (_e883 * (0.45f + (0.55f * _e886))));
            let _e891 = Lo;
            let _e892 = N_4;
            let _e893 = V_2;
            let _e894 = rimDir_1;
            let _e895 = rimCol;
            let _e896 = albedo_2;
            let _e897 = roughness_2;
            let _e898 = metallic_2;
            let _e899 = evalDirectLight(_e892, _e893, _e894, _e895, _e896, _e897, _e898);
            let _e902 = ao;
            Lo = (_e891 + (_e899 * (0.35f + (0.65f * _e902))));
            let _e907 = N_4;
            let _e908 = u.light_mode;
            let _e909 = sampleStudioEnv(_e907, _e908);
            envDiff = _e909;
            let _e911 = V_2;
            let _e913 = N_4;
            R = reflect(-(_e911), _e913);
            let _e916 = R;
            let _e917 = u.light_mode;
            let _e918 = sampleStudioEnv(_e916, _e917);
            envSpec = _e918;
            let _e920 = N_4;
            let _e921 = V_2;
            NoV_3 = max(dot(_e920, _e921), 0.001f);
            let _e928 = albedo_2;
            let _e929 = metallic_2;
            F0_3 = mix(vec3(0.04f), _e928, vec3(_e929));
            let _e933 = NoV_3;
            let _e934 = F0_3;
            let _e935 = F_Schlick(_e933, _e934);
            F_1 = _e935;
            let _e938 = F_1;
            let _e942 = metallic_2;
            kD_1 = ((vec3(1f) - _e938) * (1f - _e942));
            let _e946 = kD_1;
            let _e947 = albedo_2;
            let _e949 = envDiff;
            ambient = (((_e946 * _e947) * _e949) * 0.95f);
            let _e954 = ambient;
            let _e955 = F_1;
            let _e956 = envSpec;
            let _e959 = roughness_2;
            ambient = (_e954 + (((_e955 * _e956) * (1f - (_e959 * 0.72f))) * 0.55f));
            let _e967 = ambient;
            let _e968 = ao;
            ambient = (_e967 * _e968);
            let _e970 = isBench;
            if !(_e970) {
                {
                    let _e974 = p_21;
                    let _e978 = N_4;
                    benchBounce = (smoothstep(0.65f, 0f, _e974.y) * max(0f, ((-(_e978.y) * 0.5f) + 0.5f)));
                    let _e988 = u.light_mode;
                    if (_e988 == 1i) {
                        local_9 = vec3(0.07f);
                    } else {
                        local_9 = vec3<f32>(0.075f, 0.077f, 0.08f);
                    }
                    let _e998 = local_9;
                    bounceCol = _e998;
                    let _e1000 = ambient;
                    let _e1001 = albedo_2;
                    let _e1002 = bounceCol;
                    let _e1004 = benchBounce;
                    let _e1006 = ao;
                    ambient = (_e1000 + (((_e1001 * _e1002) * _e1004) * _e1006));
                }
            }
            let _e1009 = Lo;
            let _e1010 = ambient;
            col_1 = (_e1009 + _e1010);
            let _e1012 = isBench;
            if _e1012 {
                {
                    let _e1016 = t_1;
                    let _e1018 = t_1;
                    fog = (1f - exp(((-0.0045f * _e1016) * _e1018)));
                    let _e1023 = col_1;
                    let _e1024 = rd_4;
                    let _e1025 = u.light_mode;
                    let _e1026 = sampleStudioEnv(_e1024, _e1025);
                    let _e1027 = fog;
                    col_1 = mix(_e1023, _e1026, vec3(clamp(_e1027, 0f, 0.92f)));
                }
            }
        }
    }
    let _e1033 = fragCoord;
    let _e1034 = u.res;
    qv = (_e1033 / _e1034);
    let _e1040 = qv;
    let _e1043 = qv;
    let _e1047 = qv;
    let _e1052 = qv;
    vig = (0.86f + (0.14f * pow(((((16f * _e1040.x) * _e1043.y) * (1f - _e1047.x)) * (1f - _e1052.y)), 0.22f)));
    let _e1061 = col_1;
    let _e1062 = vig;
    col_1 = (_e1061 * _e1062);
    let _e1064 = col_1;
    let _e1067 = acesToneMap((_e1064 * 0.96f));
    col_1 = _e1067;
    let _e1068 = col_1;
    col_1 = pow(max(_e1068, vec3(0f)), vec3(0.45454544f));
    let _e1077 = col_1;
    fragColor = vec4<f32>(_e1077.x, _e1077.y, _e1077.z, 1f);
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
