// Ported from urban/lib/07_tactile_paving_truncated_domes.glsl via the naga GLSL frontend (v31) and
// adapted to the tools/wgsl harness Uniforms block: y flipped for WebGPU,
// strict grayscale forced in light_mode==1. Provenance in credit.md.


struct FragmentOutput {
    @location(0) fragColor: vec4<f32>,
}

const PI: f32 = 3.1415927f;
const TILE_HALF: f32 = 0.54f;
const TILE_H: f32 = 0.055f;
const DOME_PITCH: f32 = 0.19f;
const DOME_H: f32 = 0.036f;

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

fn noise2D(p_4: vec2<f32>) -> f32 {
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
        if !((_e33 < 5i)) {
            break;
        }
        {
            let _e40 = v;
            let _e41 = a_1;
            let _e42 = p_7;
            let _e43 = noise2D(_e42);
            v = (_e40 + (_e41 * _e43));
            let _e46 = rot;
            let _e47 = p_7;
            p_7 = (((_e46 * _e47) * 2.03f) + vec2<f32>(17.1f, 31.7f));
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

fn gritNoise(p_8: vec2<f32>) -> f32 {
    var p_9: vec2<f32>;
    var n1_: f32;
    var n2_: f32;
    var n3_: f32;

    p_9 = p_8;
    let _e18 = p_9;
    let _e21 = noise2D((_e18 * 110f));
    n1_ = _e21;
    let _e23 = p_9;
    let _e30 = noise2D(((_e23 * 260f) + vec2<f32>(13.7f, 9.2f)));
    n2_ = _e30;
    let _e32 = p_9;
    let _e39 = noise2D(((_e32 * 520f) + vec2<f32>(41.3f, 27.1f)));
    n3_ = _e39;
    let _e41 = n1_;
    let _e44 = n2_;
    let _e48 = n3_;
    return (((_e41 * 0.45f) + (_e44 * 0.35f)) + (_e48 * 0.2f));
}

fn scuffNoise(p_10: vec2<f32>) -> f32 {
    var p_11: vec2<f32>;
    var r1_: mat2x2<f32> = mat2x2<f32>(vec2<f32>(0.866f, 0.5f), vec2<f32>(-0.5f, 0.866f));
    var r2_: mat2x2<f32> = mat2x2<f32>(vec2<f32>(0.643f, -0.766f), vec2<f32>(0.766f, 0.643f));
    var p1_: vec2<f32>;
    var p2_: vec2<f32>;
    var s1_: f32;
    var s2_: f32;

    p_11 = p_10;
    let _e36 = r1_;
    let _e37 = p_11;
    p1_ = (_e36 * _e37);
    let _e40 = r2_;
    let _e41 = p_11;
    p2_ = (_e40 * _e41);
    let _e44 = p1_;
    let _e48 = p1_;
    let _e53 = noise2D(vec2<f32>((_e44.x * 16f), (_e48.y * 120f)));
    s1_ = _e53;
    let _e55 = p2_;
    let _e59 = p2_;
    let _e64 = noise2D(vec2<f32>((_e55.x * 22f), (_e59.y * 150f)));
    s2_ = _e64;
    let _e66 = s1_;
    let _e67 = s2_;
    return max(_e66, (_e67 * 0.85f));
}

fn smin(a_2: f32, b_1: f32, k: f32) -> f32 {
    var a_3: f32;
    var b_2: f32;
    var k_1: f32;
    var h: f32;

    a_3 = a_2;
    b_2 = b_1;
    k_1 = k;
    let _e24 = b_2;
    let _e25 = a_3;
    let _e28 = k_1;
    h = clamp((0.5f + ((0.5f * (_e24 - _e25)) / _e28)), 0f, 1f);
    let _e35 = b_2;
    let _e36 = a_3;
    let _e37 = h;
    let _e39 = k_1;
    let _e40 = h;
    let _e43 = h;
    return (mix(_e35, _e36, _e37) - ((_e39 * _e40) * (1f - _e43)));
}

fn smax(a_4: f32, b_3: f32, k_2: f32) -> f32 {
    var a_5: f32;
    var b_4: f32;
    var k_3: f32;

    a_5 = a_4;
    b_4 = b_3;
    k_3 = k_2;
    let _e22 = a_5;
    let _e24 = b_4;
    let _e26 = k_3;
    let _e27 = smin(-(_e22), -(_e24), _e26);
    return -(_e27);
}

fn sdBox(p_12: vec3<f32>, b_5: vec3<f32>) -> f32 {
    var p_13: vec3<f32>;
    var b_6: vec3<f32>;
    var q: vec3<f32>;

    p_13 = p_12;
    b_6 = b_5;
    let _e20 = p_13;
    let _e22 = b_6;
    q = (abs(_e20) - _e22);
    let _e25 = q;
    let _e30 = q;
    let _e32 = q;
    let _e34 = q;
    return (length(max(_e25, vec3(0f))) + min(max(_e30.x, max(_e32.y, _e34.z)), 0f));
}

fn sdRoundBox(p_14: vec3<f32>, b_7: vec3<f32>, r: f32) -> f32 {
    var p_15: vec3<f32>;
    var b_8: vec3<f32>;
    var r_1: f32;

    p_15 = p_14;
    b_8 = b_7;
    r_1 = r;
    let _e22 = p_15;
    let _e23 = b_8;
    let _e24 = sdBox(_e22, _e23);
    let _e25 = r_1;
    return (_e24 - _e25);
}

fn sdCappedCone(p_16: vec3<f32>, h_1: f32, r1_1: f32, r2_1: f32) -> f32 {
    var p_17: vec3<f32>;
    var h_2: f32;
    var r1_2: f32;
    var r2_2: f32;
    var q_1: vec2<f32>;
    var k1_: vec2<f32>;
    var k2_: vec2<f32>;
    var local: f32;
    var ca: vec2<f32>;
    var cb: vec2<f32>;
    var local_1: f32;
    var s: f32;

    p_17 = p_16;
    h_2 = h_1;
    r1_2 = r1_1;
    r2_2 = r2_1;
    let _e24 = p_17;
    let _e27 = p_17;
    q_1 = vec2<f32>(length(_e24.xz), _e27.y);
    let _e31 = r2_2;
    let _e32 = h_2;
    k1_ = vec2<f32>(_e31, _e32);
    let _e35 = r2_2;
    let _e36 = r1_2;
    let _e39 = h_2;
    k2_ = vec2<f32>((_e35 - _e36), (2f * _e39));
    let _e43 = q_1;
    let _e45 = q_1;
    let _e47 = q_1;
    if (_e47.y < 0f) {
        let _e51 = r1_2;
        local = _e51;
    } else {
        let _e52 = r2_2;
        local = _e52;
    }
    let _e54 = local;
    let _e57 = q_1;
    let _e60 = h_2;
    ca = vec2<f32>((_e43.x - min(_e45.x, _e54)), (abs(_e57.y) - _e60));
    let _e64 = q_1;
    let _e65 = k1_;
    let _e67 = k2_;
    let _e68 = k1_;
    let _e69 = q_1;
    let _e71 = k2_;
    let _e73 = k2_;
    let _e74 = k2_;
    cb = ((_e64 - _e65) + (_e67 * clamp((dot((_e68 - _e69), _e71) / dot(_e73, _e74)), 0f, 1f)));
    let _e83 = cb;
    let _e87 = ca;
    if ((_e83.x < 0f) && (_e87.y < 0f)) {
        local_1 = -1f;
    } else {
        local_1 = 1f;
    }
    let _e96 = local_1;
    s = _e96;
    let _e98 = s;
    let _e99 = ca;
    let _e100 = ca;
    let _e102 = cb;
    let _e103 = cb;
    return (_e98 * sqrt(min(dot(_e99, _e100), dot(_e102, _e103))));
}

fn mapHero(p_18: vec3<f32>) -> f32 {
    var p_19: vec3<f32>;
    var dBound: f32;
    var age: f32;
    var dSlab: f32;
    var edgeDist: f32;
    var dBevel: f32;
    var borderGrooveR: f32;
    var borderGroove: f32;
    var deckMask: f32;
    var cPos: vec2<f32>;
    var cRad: f32;
    var anchorRecess: f32;
    var domeId: vec2<f32>;
    var qxz: vec2<f32>;
    var r_2: f32;
    var domeRand: f32;
    var crestWear: f32;
    var domeHalfH: f32;
    var domeCenterY: f32;
    var rBase: f32 = 0.0565f;
    var rTop: f32 = 0.0335f;
    var coneRound: f32;
    var dDome: f32;
    var topMask: f32;
    var ringWave: f32;
    var ringAmp: f32;
    var collarDist: f32;
    var collarGroove: f32;
    var lipDist: f32;
    var collarLip: f32;
    var dTile: f32;
    var fieldMask: f32;
    var stip: vec2<f32>;
    var diamond: f32;

    p_19 = p_18;
    let _e18 = p_19;
    let _e28 = sdBox((_e18 - vec3<f32>(0f, 0.055f, 0f)), vec3<f32>(0.58f, 0.08f, 0.58f));
    dBound = _e28;
    let _e30 = dBound;
    if (_e30 > 0.05f) {
        let _e33 = dBound;
        return _e33;
    }
    let _e34 = u.open;
    age = clamp(_e34, 0f, 1f);
    let _e39 = p_19;
    let _e54 = sdRoundBox((_e39 - vec3<f32>(0f, 0.0275f, 0f)), vec3<f32>(0.535f, 0.0235f, 0.535f), 0.004f);
    dSlab = _e54;
    let _e56 = p_19;
    let _e59 = p_19;
    edgeDist = max(abs(_e56.x), abs(_e59.z));
    let _e64 = edgeDist;
    let _e69 = p_19;
    dBevel = (((_e64 - 0.53800005f) + ((_e69.y - 0.02f) * 0.42f)) * 0.91f);
    let _e79 = dSlab;
    let _e80 = dBevel;
    let _e82 = smax(_e79, _e80, 0.0045f);
    dSlab = _e82;
    let _e83 = edgeDist;
    borderGrooveR = abs((_e83 - 0.478f));
    let _e89 = borderGrooveR;
    let _e91 = borderGrooveR;
    borderGroove = (0.0032f * exp(((-(_e89) * _e91) / 0.00003025f)));
    let _e101 = p_19;
    deckMask = smoothstep(0.032f, TILE_H, _e101.y);
    let _e105 = dSlab;
    let _e106 = borderGroove;
    let _e107 = deckMask;
    dSlab = (_e105 + (_e106 * _e107));
    let _e110 = p_19;
    cPos = (abs(_e110.xz) - vec2(0.5f));
    let _e117 = cPos;
    cRad = length(_e117);
    let _e123 = cRad;
    let _e126 = deckMask;
    anchorRecess = ((0.0028f * smoothstep(0.015f, 0.007f, _e123)) * _e126);
    let _e129 = dSlab;
    let _e130 = anchorRecess;
    dSlab = (_e129 + _e130);
    let _e132 = p_19;
    domeId = clamp(round((_e132.xz / vec2(0.19f))), vec2(-2f), vec2(2f));
    let _e145 = p_19;
    let _e147 = domeId;
    qxz = (_e145.xz - (_e147 * DOME_PITCH));
    let _e151 = qxz;
    r_2 = length(_e151);
    let _e154 = domeId;
    let _e159 = hash12_((_e154 + vec2<f32>(7.3f, 19.1f)));
    domeRand = _e159;
    let _e161 = age;
    let _e164 = domeRand;
    crestWear = (_e161 * (0.35f + (0.65f * _e164)));
    let _e172 = crestWear;
    domeHalfH = (0.018f - (_e172 * 0.0014f));
    let _e177 = domeHalfH;
    domeCenterY = ((TILE_H + _e177) - 0.0025f);
    let _e187 = crestWear;
    coneRound = (0.0042f + (_e187 * 0.0012f));
    let _e192 = qxz;
    let _e194 = p_19;
    let _e196 = domeCenterY;
    let _e198 = qxz;
    let _e201 = domeHalfH;
    let _e202 = rBase;
    let _e203 = rTop;
    let _e204 = sdCappedCone(vec3<f32>(_e192.x, (_e194.y - _e196), _e198.y), _e201, _e202, _e203);
    let _e205 = coneRound;
    dDome = (_e204 - _e205);
    let _e218 = p_19;
    let _e223 = r_2;
    let _e228 = r_2;
    topMask = ((smoothstep(0.081f, 0.089999996f, _e218.y) * smoothstep(0.0365f, 0.03f, _e223)) * smoothstep(0.004f, 0.009f, _e228));
    let _e232 = r_2;
    ringWave = sin(((_e232 * 620f) - 1.2f));
    let _e242 = crestWear;
    ringAmp = (0.00085f * mix(1f, 0.42f, _e242));
    let _e246 = dDome;
    let _e247 = ringWave;
    let _e248 = ringAmp;
    let _e250 = topMask;
    dDome = (_e246 - ((_e247 * _e248) * _e250));
    let _e253 = r_2;
    collarDist = (_e253 - 0.0625f);
    let _e258 = collarDist;
    let _e259 = collarDist;
    collarGroove = (0.0036f * exp((-((_e258 * _e259)) / 0.000021160002f)));
    let _e269 = r_2;
    lipDist = (_e269 - 0.0695f);
    let _e274 = lipDist;
    let _e275 = lipDist;
    collarLip = (0.0007f * exp((-((_e274 * _e275)) / 0.00001444f)));
    let _e285 = dSlab;
    let _e286 = collarGroove;
    let _e287 = collarLip;
    let _e289 = deckMask;
    dSlab = (_e285 + ((_e286 - _e287) * _e289));
    let _e292 = dSlab;
    let _e293 = dDome;
    let _e295 = smin(_e292, _e293, 0.0032f);
    dTile = _e295;
    let _e299 = r_2;
    let _e303 = edgeDist;
    let _e306 = deckMask;
    fieldMask = ((smoothstep(0.066f, 0.078f, _e299) * smoothstep(0.47f, 0.455f, _e303)) * _e306);
    let _e309 = fieldMask;
    if (_e309 > 0.01f) {
        {
            let _e312 = p_19;
            stip = abs((fract((_e312.xz * 48f)) - vec2(0.5f)));
            let _e324 = stip;
            let _e326 = stip;
            diamond = smoothstep(0.32f, 0.08f, (_e324.x + _e326.y));
            let _e331 = dTile;
            let _e332 = diamond;
            let _e335 = fieldMask;
            dTile = (_e331 - ((_e332 * 0.00045f) * _e335));
        }
    }
    let _e338 = dTile;
    return _e338;
}

fn mapScene(p_20: vec3<f32>) -> f32 {
    var p_21: vec3<f32>;

    p_21 = p_20;
    let _e18 = p_21;
    let _e20 = p_21;
    let _e21 = mapHero(_e20);
    return min(_e18.y, _e21);
}

fn calcNormal(p_22: vec3<f32>) -> vec3<f32> {
    var p_23: vec3<f32>;
    var k_4: vec2<f32> = vec2<f32>(1f, -1f);
    var h_3: f32 = 0.00075f;

    p_23 = p_22;
    let _e25 = k_4;
    let _e27 = p_23;
    let _e28 = k_4;
    let _e30 = h_3;
    let _e33 = mapHero((_e27 + (_e28.xyy * _e30)));
    let _e35 = k_4;
    let _e37 = p_23;
    let _e38 = k_4;
    let _e40 = h_3;
    let _e43 = mapHero((_e37 + (_e38.yyx * _e40)));
    let _e46 = k_4;
    let _e48 = p_23;
    let _e49 = k_4;
    let _e51 = h_3;
    let _e54 = mapHero((_e48 + (_e49.yxy * _e51)));
    let _e57 = k_4;
    let _e59 = p_23;
    let _e60 = k_4;
    let _e62 = h_3;
    let _e65 = mapHero((_e59 + (_e60.xxx * _e62)));
    return normalize(((((_e25.xyy * _e33) + (_e35.yyx * _e43)) + (_e46.yxy * _e54)) + (_e57.xxx * _e65)));
}

fn softShadow(ro: vec3<f32>, rd: vec3<f32>, tMax: f32, k_5: f32) -> f32 {
    var ro_1: vec3<f32>;
    var rd_1: vec3<f32>;
    var tMax_1: f32;
    var k_6: f32;
    var res: f32 = 1f;
    var t: f32 = 0.025f;
    var i_2: i32 = 0i;
    var h_4: f32;

    ro_1 = ro;
    rd_1 = rd;
    tMax_1 = tMax;
    k_6 = k_5;
    loop {
        let _e30 = i_2;
        if !((_e30 < 64i)) {
            break;
        }
        {
            let _e37 = ro_1;
            let _e38 = rd_1;
            let _e39 = t;
            let _e42 = mapHero((_e37 + (_e38 * _e39)));
            h_4 = _e42;
            let _e44 = res;
            let _e45 = k_6;
            let _e46 = h_4;
            let _e48 = t;
            res = min(_e44, ((_e45 * _e46) / _e48));
            let _e51 = res;
            let _e54 = t;
            let _e55 = tMax_1;
            if ((_e51 < 0.002f) || (_e54 > _e55)) {
                break;
            }
            let _e58 = t;
            let _e59 = h_4;
            t = (_e58 + max(_e59, 0.015f));
        }
        continuing {
            let _e34 = i_2;
            i_2 = (_e34 + 1i);
        }
    }
    let _e63 = res;
    return clamp(_e63, 0f, 1f);
}

fn calcAO(pos: vec3<f32>, nor: vec3<f32>) -> f32 {
    var pos_1: vec3<f32>;
    var nor_1: vec3<f32>;
    var occ: f32 = 0f;
    var sca: f32 = 1f;
    var i_3: i32 = 0i;
    var h_5: f32;
    var d_1: f32;

    pos_1 = pos;
    nor_1 = nor;
    loop {
        let _e26 = i_3;
        if !((_e26 < 6i)) {
            break;
        }
        {
            let _e35 = i_3;
            h_5 = (0.008f + (0.024f * f32(_e35)));
            let _e40 = pos_1;
            let _e41 = h_5;
            let _e42 = nor_1;
            let _e45 = mapScene((_e40 + (_e41 * _e42)));
            d_1 = _e45;
            let _e47 = occ;
            let _e48 = h_5;
            let _e49 = d_1;
            let _e51 = sca;
            occ = (_e47 + ((_e48 - _e49) * _e51));
            let _e54 = sca;
            sca = (_e54 * 0.72f);
        }
        continuing {
            let _e30 = i_3;
            i_3 = (_e30 + 1i);
        }
    }
    let _e59 = occ;
    return clamp((1f - (3.3f * _e59)), 0.06f, 1f);
}

fn evalStudioEnv(rd_2: vec3<f32>, rough: f32) -> vec3<f32> {
    var rd_3: vec3<f32>;
    var rough_1: f32;
    var y: f32;
    var baseSky: vec3<f32>;
    var blur: f32;
    var topBox: f32;
    var local_2: vec3<f32>;
    var local_3: vec3<f32>;
    var keyBoxDir: vec3<f32>;
    var keyBox: f32;
    var fillBoxDir: vec3<f32> = vec3<f32>(-0.78140783f, 0.42075807f, 0.46083027f);
    var fillBox: f32;
    var rimBoxDir: vec3<f32> = vec3<f32>(-0.25052667f, 0.42088476f, -0.8718328f);
    var rimBox: f32;
    var negFlag1_: f32;
    var negFlag2_: f32;
    var local_4: vec3<f32>;
    var topCol: vec3<f32>;
    var local_5: vec3<f32>;
    var keyCol: vec3<f32>;
    var local_6: vec3<f32>;
    var fillCol: vec3<f32>;
    var local_7: vec3<f32>;
    var rimCol: vec3<f32>;
    var env: vec3<f32>;
    var local_8: f32;
    var local_9: f32;
    var local_10: f32;
    var local_11: f32;
    var groundMask: f32;
    var local_12: vec3<f32>;
    var groundCol: vec3<f32>;

    rd_3 = rd_2;
    rough_1 = rough;
    let _e20 = rd_3;
    y = _e20.y;
    let _e24 = u.light_mode;
    if (_e24 == 1i) {
        {
            let _e34 = y;
            baseSky = mix(vec3(0.045f), vec3(0.13f), vec3(smoothstep(-0.2f, 0.75f, _e34)));
        }
    } else {
        let _e38 = u.light_mode;
        if (_e38 == 2i) {
            {
                let _e52 = y;
                baseSky = mix(vec3<f32>(0.03f, 0.033f, 0.04f), vec3<f32>(0.09f, 0.095f, 0.11f), vec3(smoothstep(-0.2f, 0.8f, _e52)));
            }
        } else {
            let _e56 = u.light_mode;
            if (_e56 == 3i) {
                {
                    let _e70 = y;
                    baseSky = mix(vec3<f32>(0.035f, 0.038f, 0.045f), vec3<f32>(0.11f, 0.115f, 0.13f), vec3(smoothstep(-0.2f, 0.8f, _e70)));
                }
            } else {
                {
                    let _e85 = y;
                    baseSky = mix(vec3<f32>(0.035f, 0.038f, 0.045f), vec3<f32>(0.115f, 0.122f, 0.135f), vec3(smoothstep(-0.2f, 0.75f, _e85)));
                }
            }
        }
    }
    let _e91 = rough_1;
    blur = mix(0.04f, 0.35f, _e91);
    let _e95 = blur;
    let _e98 = blur;
    let _e102 = rd_3;
    topBox = smoothstep((0.58f - _e95), (0.84f + (_e98 * 0.2f)), dot(_e102, vec3<f32>(0.18050613f, 0.9426431f, 0.28078732f)));
    let _e115 = u.light_mode;
    if (_e115 == 2i) {
        local_3 = vec3<f32>(0.92277247f, 0.24072325f, 0.30090407f);
    } else {
        let _e127 = u.light_mode;
        if (_e127 == 3i) {
            local_2 = vec3<f32>(-0.30028543f, 0.45042813f, -0.84079915f);
        } else {
            local_2 = vec3<f32>(0.6825988f, 0.5822166f, 0.4416816f);
        }
        let _e151 = local_2;
        local_3 = _e151;
    }
    let _e153 = local_3;
    keyBoxDir = _e153;
    let _e156 = blur;
    let _e159 = blur;
    let _e163 = rd_3;
    let _e164 = keyBoxDir;
    keyBox = smoothstep((0.7f - _e156), (0.91f + (_e159 * 0.15f)), dot(_e163, _e164));
    let _e180 = blur;
    let _e183 = blur;
    let _e187 = rd_3;
    let _e188 = fillBoxDir;
    fillBox = smoothstep((0.65f - _e180), (0.9f + (_e183 * 0.15f)), dot(_e187, _e188));
    let _e205 = blur;
    let _e208 = blur;
    let _e212 = rd_3;
    let _e213 = rimBoxDir;
    rimBox = smoothstep((0.72f - _e205), (0.93f + (_e208 * 0.12f)), dot(_e212, _e213));
    let _e219 = rd_3;
    negFlag1_ = smoothstep(0.66f, 0.9f, dot(_e219, vec3<f32>(-0.8381322f, 0.122653484f, -0.53149843f)));
    let _e236 = rd_3;
    negFlag2_ = smoothstep(0.7f, 0.92f, dot(_e236, vec3<f32>(0.45380524f, 0.08067649f, -0.88744134f)));
    let _e250 = u.light_mode;
    if (_e250 == 1i) {
        local_4 = vec3(0.55f);
    } else {
        local_4 = vec3<f32>(0.58f, 0.57f, 0.55f);
    }
    let _e260 = local_4;
    topCol = _e260;
    let _e262 = u.light_mode;
    if (_e262 == 1i) {
        local_5 = vec3(1.15f);
    } else {
        local_5 = vec3<f32>(1.22f, 1.14f, 1.02f);
    }
    let _e272 = local_5;
    keyCol = _e272;
    let _e274 = u.light_mode;
    if (_e274 == 1i) {
        local_6 = vec3(0.24f);
    } else {
        local_6 = vec3<f32>(0.22f, 0.26f, 0.34f);
    }
    let _e284 = local_6;
    fillCol = _e284;
    let _e286 = u.light_mode;
    if (_e286 == 1i) {
        local_7 = vec3(0.85f);
    } else {
        local_7 = vec3<f32>(0.9f, 0.93f, 1f);
    }
    let _e296 = local_7;
    rimCol = _e296;
    let _e298 = baseSky;
    env = _e298;
    let _e300 = env;
    let _e301 = topBox;
    let _e302 = topCol;
    let _e304 = u.light_mode;
    if (_e304 == 2i) {
        local_8 = 0.22f;
    } else {
        local_8 = 0.42f;
    }
    let _e310 = local_8;
    env = (_e300 + ((_e301 * _e302) * _e310));
    let _e313 = env;
    let _e314 = keyBox;
    let _e315 = keyCol;
    let _e317 = u.light_mode;
    if (_e317 == 3i) {
        local_9 = 1.45f;
    } else {
        local_9 = 1.05f;
    }
    let _e323 = local_9;
    env = (_e313 + ((_e314 * _e315) * _e323));
    let _e326 = env;
    let _e327 = fillBox;
    let _e328 = fillCol;
    let _e330 = u.light_mode;
    if (_e330 == 2i) {
        local_10 = 0.18f;
    } else {
        local_10 = 0.35f;
    }
    let _e336 = local_10;
    env = (_e326 + ((_e327 * _e328) * _e336));
    let _e339 = env;
    let _e340 = rimBox;
    let _e341 = rimCol;
    let _e343 = u.light_mode;
    if (_e343 == 3i) {
        local_11 = 1.35f;
    } else {
        local_11 = 0.48f;
    }
    let _e349 = local_11;
    env = (_e339 + ((_e340 * _e341) * _e349));
    let _e352 = env;
    let _e355 = negFlag1_;
    let _e360 = negFlag2_;
    env = (_e352 * ((1f - (0.8f * _e355)) * (1f - (0.65f * _e360))));
    let _e368 = y;
    groundMask = smoothstep(0.05f, -0.25f, _e368);
    let _e371 = u.light_mode;
    if (_e371 == 1i) {
        local_12 = vec3(0.055f);
    } else {
        local_12 = vec3<f32>(0.06f, 0.058f, 0.054f);
    }
    let _e381 = local_12;
    groundCol = _e381;
    let _e383 = env;
    let _e384 = groundCol;
    let _e385 = groundMask;
    env = mix(_e383, _e384, vec3((_e385 * 0.82f)));
    let _e390 = env;
    return _e390;
}

fn D_GGX(NoH: f32, a_6: f32) -> f32 {
    var NoH_1: f32;
    var a_7: f32;
    var a2_: f32;
    var d_2: f32;

    NoH_1 = NoH;
    a_7 = a_6;
    let _e20 = a_7;
    let _e21 = a_7;
    a2_ = (_e20 * _e21);
    let _e24 = NoH_1;
    let _e25 = NoH_1;
    let _e27 = a2_;
    d_2 = (((_e24 * _e25) * (_e27 - 1f)) + 1f);
    let _e34 = a2_;
    let _e35 = d_2;
    let _e37 = d_2;
    return (_e34 / (((PI * _e35) * _e37) + 0.000001f));
}

fn G_Smith(NoV: f32, NoL: f32, rough_2: f32) -> f32 {
    var NoV_1: f32;
    var NoL_1: f32;
    var rough_3: f32;
    var r_3: f32;
    var k_7: f32;
    var gv: f32;
    var gl: f32;

    NoV_1 = NoV;
    NoL_1 = NoL;
    rough_3 = rough_2;
    let _e22 = rough_3;
    r_3 = (_e22 + 1f);
    let _e26 = r_3;
    let _e27 = r_3;
    k_7 = ((_e26 * _e27) / 8f);
    let _e32 = NoV_1;
    let _e33 = NoV_1;
    let _e35 = k_7;
    let _e38 = k_7;
    gv = (_e32 / ((_e33 * (1f - _e35)) + _e38));
    let _e42 = NoL_1;
    let _e43 = NoL_1;
    let _e45 = k_7;
    let _e48 = k_7;
    gl = (_e42 / ((_e43 * (1f - _e45)) + _e48));
    let _e52 = gv;
    let _e53 = gl;
    return (_e52 * _e53);
}

fn F_Schlick(VoH: f32, F0_: vec3<f32>) -> vec3<f32> {
    var VoH_1: f32;
    var F0_1: vec3<f32>;

    VoH_1 = VoH;
    F0_1 = F0_;
    let _e20 = F0_1;
    let _e22 = F0_1;
    let _e26 = VoH_1;
    return (_e20 + ((vec3(1f) - _e22) * pow(clamp((1f - _e26), 0f, 1f), 5f)));
}

fn evalDirectLight(N: vec3<f32>, V: vec3<f32>, L: vec3<f32>, lightCol: vec3<f32>, albedo: vec3<f32>, rough_4: f32, F0_2: vec3<f32>) -> vec3<f32> {
    var N_1: vec3<f32>;
    var V_1: vec3<f32>;
    var L_1: vec3<f32>;
    var lightCol_1: vec3<f32>;
    var albedo_1: vec3<f32>;
    var rough_5: f32;
    var F0_3: vec3<f32>;
    var NoL_2: f32;
    var H: vec3<f32>;
    var NoV_2: f32;
    var NoH_2: f32;
    var VoH_2: f32;
    var a_8: f32;
    var D: f32;
    var G: f32;
    var F: vec3<f32>;
    var spec: vec3<f32>;
    var kD: vec3<f32>;
    var diff: vec3<f32>;

    N_1 = N;
    V_1 = V;
    L_1 = L;
    lightCol_1 = lightCol;
    albedo_1 = albedo;
    rough_5 = rough_4;
    F0_3 = F0_2;
    let _e30 = N_1;
    let _e31 = L_1;
    NoL_2 = max(dot(_e30, _e31), 0f);
    let _e36 = NoL_2;
    if (_e36 <= 0f) {
        return vec3(0f);
    }
    let _e41 = V_1;
    let _e42 = L_1;
    H = normalize((_e41 + _e42));
    let _e46 = N_1;
    let _e47 = V_1;
    NoV_2 = max(dot(_e46, _e47), 0.001f);
    let _e52 = N_1;
    let _e53 = H;
    NoH_2 = max(dot(_e52, _e53), 0f);
    let _e58 = V_1;
    let _e59 = H;
    VoH_2 = max(dot(_e58, _e59), 0f);
    let _e64 = rough_5;
    let _e65 = rough_5;
    a_8 = max((_e64 * _e65), 0.004f);
    let _e70 = NoH_2;
    let _e71 = a_8;
    let _e72 = D_GGX(_e70, _e71);
    D = _e72;
    let _e74 = NoV_2;
    let _e75 = NoL_2;
    let _e76 = rough_5;
    let _e77 = G_Smith(_e74, _e75, _e76);
    G = _e77;
    let _e79 = VoH_2;
    let _e80 = F0_3;
    let _e81 = F_Schlick(_e79, _e80);
    F = _e81;
    let _e83 = D;
    let _e84 = G;
    let _e86 = F;
    let _e89 = NoV_2;
    let _e91 = NoL_2;
    spec = (((_e83 * _e84) * _e86) / vec3((((4f * _e89) * _e91) + 0.00001f)));
    let _e99 = F;
    kD = (vec3(1f) - _e99);
    let _e103 = kD;
    let _e104 = albedo_1;
    diff = ((_e103 * _e104) / vec3(3.1415927f));
    let _e110 = diff;
    let _e111 = spec;
    let _e113 = lightCol_1;
    let _e115 = NoL_2;
    return (((_e110 + _e111) * _e113) * _e115);
}

fn perturbTileNormal(p_24: vec3<f32>, N_2: vec3<f32>, wearMask: f32, grimeMask: f32, domeCrestMask: f32) -> vec3<f32> {
    var p_25: vec3<f32>;
    var N_3: vec3<f32>;
    var wearMask_1: f32;
    var grimeMask_1: f32;
    var domeCrestMask_1: f32;
    var eps: f32 = 0.0018f;
    var gritAmp: f32;
    var g0_: f32;
    var gx: f32;
    var gz: f32;
    var s0_: f32;
    var sx: f32;
    var sz: f32;
    var scratchAmp: f32;
    var dGrit: vec3<f32>;
    var dScuff: vec3<f32>;

    p_25 = p_24;
    N_3 = N_2;
    wearMask_1 = wearMask;
    grimeMask_1 = grimeMask;
    domeCrestMask_1 = domeCrestMask;
    let _e30 = wearMask_1;
    let _e31 = domeCrestMask_1;
    gritAmp = mix(0.055f, 0.022f, (_e30 * _e31));
    let _e35 = gritAmp;
    let _e37 = grimeMask_1;
    gritAmp = mix(_e35, 0.075f, _e37);
    let _e39 = p_25;
    let _e41 = gritNoise(_e39.xz);
    g0_ = _e41;
    let _e43 = p_25;
    let _e45 = eps;
    let _e49 = gritNoise((_e43.xz + vec2<f32>(_e45, 0f)));
    gx = _e49;
    let _e51 = p_25;
    let _e54 = eps;
    let _e57 = gritNoise((_e51.xz + vec2<f32>(0f, _e54)));
    gz = _e57;
    let _e59 = p_25;
    let _e61 = scuffNoise(_e59.xz);
    s0_ = _e61;
    let _e63 = p_25;
    let _e65 = eps;
    let _e71 = scuffNoise((_e63.xz + vec2<f32>((_e65 * 1.4f), 0f)));
    sx = _e71;
    let _e73 = p_25;
    let _e76 = eps;
    let _e81 = scuffNoise((_e73.xz + vec2<f32>(0f, (_e76 * 1.4f))));
    sz = _e81;
    let _e84 = wearMask_1;
    let _e88 = domeCrestMask_1;
    scratchAmp = ((0.045f * _e84) * (0.35f + (0.65f * _e88)));
    let _e93 = g0_;
    let _e94 = gx;
    let _e96 = eps;
    let _e99 = g0_;
    let _e100 = gz;
    let _e102 = eps;
    let _e105 = gritAmp;
    dGrit = ((vec3<f32>(((_e93 - _e94) / _e96), 0f, ((_e99 - _e100) / _e102)) * _e105) * 0.014f);
    let _e110 = s0_;
    let _e111 = sx;
    let _e113 = eps;
    let _e116 = s0_;
    let _e117 = sz;
    let _e119 = eps;
    let _e122 = scratchAmp;
    dScuff = ((vec3<f32>(((_e110 - _e111) / _e113), 0f, ((_e116 - _e117) / _e119)) * _e122) * 0.012f);
    let _e127 = N_3;
    let _e128 = dGrit;
    let _e130 = dScuff;
    return normalize(((_e127 + _e128) + _e130));
}

fn acesToneMap(x: vec3<f32>) -> vec3<f32> {
    var x_1: vec3<f32>;
    var a_9: f32 = 2.51f;
    var b_9: f32 = 0.03f;
    var c_1: f32 = 2.43f;
    var d_3: f32 = 0.59f;
    var e: f32 = 0.14f;

    x_1 = x;
    let _e28 = x_1;
    let _e29 = a_9;
    let _e30 = x_1;
    let _e32 = b_9;
    let _e36 = x_1;
    let _e37 = c_1;
    let _e38 = x_1;
    let _e40 = d_3;
    let _e44 = e;
    return clamp(((_e28 * ((_e29 * _e30) + vec3(_e32))) / ((_e36 * ((_e37 * _e38) + vec3(_e40))) + vec3(_e44))), vec3(0f), vec3(1f));
}

fn getLightRig(lKeyDir: ptr<function, vec3<f32>>, lKeyCol: ptr<function, vec3<f32>>, lFillDir: ptr<function, vec3<f32>>, lFillCol: ptr<function, vec3<f32>>, lRimDir: ptr<function, vec3<f32>>, lRimCol: ptr<function, vec3<f32>>) {
    let _e22 = u.light_mode;
    if (_e22 == 1i) {
        {
            (*lKeyDir) = vec3<f32>(0.62999934f, 0.66937435f, 0.39374962f);
            (*lKeyCol) = vec3(2.65f);
            (*lFillDir) = vec3<f32>(-0.74732226f, 0.45445272f, 0.48474956f);
            (*lFillCol) = vec3(0.28f);
            (*lRimDir) = vec3<f32>(-0.29994002f, 0.519896f, -0.79984003f);
            (*lRimCol) = vec3(0.85f);
            return;
        }
    } else {
        let _e61 = u.light_mode;
        if (_e61 == 2i) {
            {
                (*lKeyDir) = vec3<f32>(0.92277247f, 0.24072325f, 0.30090407f);
                (*lKeyCol) = vec3<f32>(3.45f, 3.2f, 2.88f);
                (*lFillDir) = vec3<f32>(-0.76178455f, 0.4875421f, 0.42659932f);
                (*lFillCol) = vec3<f32>(0.22f, 0.25f, 0.32f);
                (*lRimDir) = vec3<f32>(-0.39900374f, 0.34912828f, -0.847883f);
                (*lRimCol) = vec3<f32>(0.78f, 0.84f, 0.94f);
                return;
            }
        } else {
            let _e106 = u.light_mode;
            if (_e106 == 3i) {
                {
                    (*lKeyDir) = vec3<f32>(-0.31953698f, 0.45933443f, -0.82879907f);
                    (*lKeyCol) = vec3<f32>(3.35f, 3.22f, 3.04f);
                    (*lFillDir) = vec3<f32>(0.553302f, 0.5030018f, 0.6639624f);
                    (*lFillCol) = vec3<f32>(0.36f, 0.4f, 0.48f);
                    (*lRimDir) = vec3<f32>(0.6830119f, 0.3816831f, -0.62274617f);
                    (*lRimCol) = vec3<f32>(1.18f, 1.12f, 1.02f);
                    return;
                }
            } else {
                {
                    (*lKeyDir) = vec3<f32>(0.6499389f, 0.6499389f, 0.39390233f);
                    (*lKeyCol) = vec3<f32>(2.88f, 2.68f, 2.4f);
                    (*lFillDir) = vec3<f32>(-0.75104654f, 0.46686676f, 0.46686676f);
                    (*lFillCol) = vec3<f32>(0.24f, 0.29f, 0.38f);
                    (*lRimDir) = vec3<f32>(-0.28158128f, 0.5229367f, -0.804518f);
                    (*lRimCol) = vec3<f32>(0.92f, 0.96f, 1.04f);
                    return;
                }
            }
        }
    }
}

fn main_1() {
    var uv: vec2<f32>;
    var slowDrift: f32;
    var ro_2: vec3<f32>;
    var ta: vec3<f32>;
    var fl: f32;
    var cw: vec3<f32>;
    var cu: vec3<f32>;
    var cv: vec3<f32>;
    var rd_4: vec3<f32>;
    var t_1: f32 = 0f;
    var tMax_2: f32 = 14f;
    var hit: bool = false;
    var i_4: i32 = 0i;
    var p_26: vec3<f32>;
    var d_4: f32;
    var col: vec3<f32>;
    var p_27: vec3<f32>;
    var dHero: f32;
    var isBench: bool;
    var local_13: vec3<f32>;
    var N_4: vec3<f32>;
    var V_2: vec3<f32>;
    var ao: f32;
    var lKeyDir_1: vec3<f32>;
    var lKeyCol_1: vec3<f32>;
    var lFillDir_1: vec3<f32>;
    var lFillCol_1: vec3<f32>;
    var lRimDir_1: vec3<f32>;
    var lRimCol_1: vec3<f32>;
    var shKey: f32;
    var shRim: f32;
    var albedo_2: vec3<f32>;
    var rough_6: f32;
    var F0_4: vec3<f32> = vec3(0.04f);
    var benchGrain: f32;
    var fineGrain: f32;
    var local_14: vec3<f32>;
    var benchBase: vec3<f32>;
    var epsB: f32 = 0.004f;
    var b0_: f32;
    var bx: f32;
    var bz: f32;
    var direct: vec3<f32>;
    var R: vec3<f32>;
    var envDiff: vec3<f32>;
    var envSpec: vec3<f32>;
    var NoV_3: f32;
    var F_1: vec3<f32>;
    var ibl: vec3<f32>;
    var tileDist: f32;
    var bounceMask: f32;
    var local_15: vec3<f32>;
    var yellowBounce: vec3<f32>;
    var distFade: f32;
    var bgCol: vec3<f32>;
    var age_1: f32;
    var domeId_1: vec2<f32>;
    var qxz_1: vec2<f32>;
    var r_4: f32;
    var domeRand_1: f32;
    var edgeDist_1: f32;
    var domeCrestMask_2: f32;
    var domeShoulderMask: f32;
    var collarRing: f32;
    var borderCrevice: f32;
    var macroGrime: f32;
    var microGrit: f32;
    var scuff: f32;
    var baseCrevice: f32;
    var aoCrevice: f32;
    var grimeLevel: f32;
    var grimeMask_2: f32;
    var footPath: f32;
    var wearBase: f32;
    var crestWear_1: f32;
    var rubberStreak: f32;
    var safetyYellow: vec3<f32> = vec3<f32>(0.76f, 0.43f, 0.015f);
    var freshPolymer: vec3<f32>;
    var ringTrough: f32;
    var wornCrestCol: vec3<f32>;
    var grimeCol: vec3<f32>;
    var rubberCol: vec3<f32> = vec3<f32>(0.04f, 0.038f, 0.036f);
    var rimEdge: f32;
    var direct_1: vec3<f32>;
    var R_1: vec3<f32>;
    var envDiff_1: vec3<f32>;
    var envSpec_1: vec3<f32>;
    var NoV_4: f32;
    var F_2: vec3<f32>;
    var specOcc: f32;
    var ibl_1: vec3<f32>;
    var local_16: vec3<f32>;
    var bounceTint: vec3<f32>;
    var domeBounce: vec3<f32>;
    var vig: f32;

    let _e17 = gl_FragCoord_1;
    let _e20 = u.res;
    let _e24 = u.res;
    uv = ((_e17.xy - (0.5f * _e20.xy)) / vec2(_e24.y));
    let _e29 = u.time;
    slowDrift = (sin((_e29 * 0.18f)) * 0.035f);
    let _e39 = u.cam_mode;
    if (_e39 == 1i) {
        {
            let _e43 = slowDrift;
            ro_2 = vec3<f32>((0.44f + (_e43 * 0.4f)), 0.33f, 0.52f);
            ta = vec3<f32>(0.08f, 0.068f, 0.08f);
            fl = 2.45f;
        }
    } else {
        {
            let _e56 = slowDrift;
            ro_2 = vec3<f32>((1.38f + _e56), 1.1f, 1.54f);
            ta = vec3<f32>(0f, 0.042f, 0f);
            fl = 2.18f;
        }
    }
    let _e66 = ta;
    let _e67 = ro_2;
    cw = normalize((_e66 - _e67));
    let _e71 = cw;
    cu = normalize(cross(_e71, vec3<f32>(0f, 1f, 0f)));
    let _e79 = cu;
    let _e80 = cw;
    cv = cross(_e79, _e80);
    let _e83 = uv;
    let _e85 = cu;
    let _e87 = uv;
    let _e89 = cv;
    let _e92 = fl;
    let _e93 = cw;
    rd_4 = normalize((((_e83.x * _e85) + (_e87.y * _e89)) + (_e92 * _e93)));
    loop {
        let _e106 = i_4;
        if !((_e106 < 128i)) {
            break;
        }
        {
            let _e113 = ro_2;
            let _e114 = rd_4;
            let _e115 = t_1;
            p_26 = (_e113 + (_e114 * _e115));
            let _e119 = p_26;
            let _e120 = mapScene(_e119);
            d_4 = _e120;
            let _e122 = d_4;
            if (_e122 < 0.0005f) {
                {
                    hit = true;
                    break;
                }
            }
            let _e126 = t_1;
            let _e127 = d_4;
            t_1 = (_e126 + (_e127 * 0.92f));
            let _e131 = t_1;
            let _e132 = tMax_2;
            if (_e131 > _e132) {
                break;
            }
        }
        continuing {
            let _e110 = i_4;
            i_4 = (_e110 + 1i);
        }
    }
    let _e134 = rd_4;
    let _e136 = evalStudioEnv(_e134, 0.35f);
    col = _e136;
    let _e138 = hit;
    if _e138 {
        {
            let _e139 = ro_2;
            let _e140 = rd_4;
            let _e141 = t_1;
            p_27 = (_e139 + (_e140 * _e141));
            let _e145 = p_27;
            let _e146 = mapHero(_e145);
            dHero = _e146;
            let _e148 = p_27;
            let _e150 = dHero;
            isBench = (_e148.y <= (_e150 + 0.001f));
            let _e155 = isBench;
            if _e155 {
                local_13 = vec3<f32>(0f, 1f, 0f);
            } else {
                let _e160 = p_27;
                let _e161 = calcNormal(_e160);
                local_13 = _e161;
            }
            let _e163 = local_13;
            N_4 = _e163;
            let _e165 = rd_4;
            V_2 = -(_e165);
            let _e168 = p_27;
            let _e169 = N_4;
            let _e170 = calcAO(_e168, _e169);
            ao = _e170;
            getLightRig((&lKeyDir_1), (&lKeyCol_1), (&lFillDir_1), (&lFillCol_1), (&lRimDir_1), (&lRimCol_1));
            let _e190 = p_27;
            let _e191 = N_4;
            let _e195 = lKeyDir_1;
            let _e198 = softShadow((_e190 + (_e191 * 0.014f)), _e195, 3.5f, 10f);
            shKey = _e198;
            let _e200 = p_27;
            let _e201 = N_4;
            let _e205 = lRimDir_1;
            let _e208 = softShadow((_e200 + (_e201 * 0.014f)), _e205, 3.5f, 8f);
            shRim = _e208;
            let _e215 = isBench;
            if _e215 {
                {
                    let _e216 = p_27;
                    let _e220 = fbm2_((_e216.xz * 4.5f));
                    benchGrain = _e220;
                    let _e222 = p_27;
                    let _e226 = gritNoise((_e222.xz * 0.6f));
                    fineGrain = _e226;
                    let _e228 = u.light_mode;
                    if (_e228 == 1i) {
                        local_14 = vec3(0.175f);
                    } else {
                        local_14 = vec3<f32>(0.175f, 0.178f, 0.184f);
                    }
                    let _e238 = local_14;
                    benchBase = _e238;
                    let _e240 = benchBase;
                    let _e243 = benchGrain;
                    let _e247 = fineGrain;
                    albedo_2 = (_e240 * ((0.88f + (0.22f * _e243)) + (0.06f * _e247)));
                    let _e253 = benchGrain;
                    let _e257 = fineGrain;
                    rough_6 = clamp(((0.68f + (0.14f * _e253)) - (0.08f * _e257)), 0.45f, 0.9f);
                    let _e265 = p_27;
                    let _e269 = gritNoise((_e265.xz * 0.7f));
                    b0_ = _e269;
                    let _e271 = p_27;
                    let _e273 = epsB;
                    let _e279 = gritNoise(((_e271.xz + vec2<f32>(_e273, 0f)) * 0.7f));
                    bx = _e279;
                    let _e281 = p_27;
                    let _e284 = epsB;
                    let _e289 = gritNoise(((_e281.xz + vec2<f32>(0f, _e284)) * 0.7f));
                    bz = _e289;
                    let _e291 = N_4;
                    let _e292 = b0_;
                    let _e293 = bx;
                    let _e296 = b0_;
                    let _e297 = bz;
                    N_4 = normalize((_e291 + (vec3<f32>((_e292 - _e293), 0f, (_e296 - _e297)) * 0.18f)));
                    let _e304 = N_4;
                    let _e305 = V_2;
                    let _e306 = lKeyDir_1;
                    let _e307 = lKeyCol_1;
                    let _e308 = albedo_2;
                    let _e309 = rough_6;
                    let _e310 = F0_4;
                    let _e311 = evalDirectLight(_e304, _e305, _e306, _e307, _e308, _e309, _e310);
                    let _e312 = shKey;
                    let _e314 = N_4;
                    let _e315 = V_2;
                    let _e316 = lFillDir_1;
                    let _e317 = lFillCol_1;
                    let _e318 = albedo_2;
                    let _e319 = rough_6;
                    let _e320 = F0_4;
                    let _e321 = evalDirectLight(_e314, _e315, _e316, _e317, _e318, _e319, _e320);
                    let _e324 = ao;
                    let _e329 = N_4;
                    let _e330 = V_2;
                    let _e331 = lRimDir_1;
                    let _e332 = lRimCol_1;
                    let _e333 = albedo_2;
                    let _e334 = rough_6;
                    let _e335 = F0_4;
                    let _e336 = evalDirectLight(_e329, _e330, _e331, _e332, _e333, _e334, _e335);
                    let _e337 = shRim;
                    direct = (((_e311 * _e312) + (_e321 * (0.65f + (0.35f * _e324)))) + (_e336 * _e337));
                    let _e341 = V_2;
                    let _e343 = N_4;
                    R = reflect(-(_e341), _e343);
                    let _e346 = N_4;
                    let _e348 = evalStudioEnv(_e346, 0.9f);
                    envDiff = _e348;
                    let _e350 = R;
                    let _e351 = rough_6;
                    let _e352 = evalStudioEnv(_e350, _e351);
                    envSpec = _e352;
                    let _e354 = N_4;
                    let _e355 = V_2;
                    NoV_3 = max(dot(_e354, _e355), 0.001f);
                    let _e360 = NoV_3;
                    let _e361 = F0_4;
                    let _e362 = F_Schlick(_e360, _e361);
                    F_1 = _e362;
                    let _e364 = envDiff;
                    let _e365 = albedo_2;
                    let _e368 = F_1;
                    let _e372 = envSpec;
                    let _e373 = F_1;
                    let _e376 = rough_6;
                    let _e382 = ao;
                    ibl = ((((_e364 * _e365) * (vec3(1f) - _e368)) + ((_e372 * _e373) * (1f - (_e376 * 0.65f)))) * _e382);
                    let _e385 = p_27;
                    let _e389 = p_27;
                    tileDist = max((abs(_e385.x) - TILE_HALF), (abs(_e389.z) - TILE_HALF));
                    let _e395 = tileDist;
                    let _e405 = tileDist;
                    bounceMask = (exp((-(max(_e395, 0f)) * 5.2f)) * (1f - smoothstep(0f, 0.35f, max(_e405, 0f))));
                    let _e412 = u.light_mode;
                    if (_e412 == 1i) {
                        local_15 = vec3(0.18f);
                    } else {
                        local_15 = vec3<f32>(0.45f, 0.31f, 0.03f);
                    }
                    let _e422 = local_15;
                    yellowBounce = _e422;
                    let _e424 = ibl;
                    let _e425 = yellowBounce;
                    let _e426 = bounceMask;
                    let _e430 = ao;
                    ibl = (_e424 + (((_e425 * _e426) * 0.11f) * _e430));
                    let _e433 = direct;
                    let _e434 = ibl;
                    col = (_e433 + _e434);
                    let _e438 = p_27;
                    distFade = smoothstep(2.4f, 9.5f, length(_e438.xz));
                    let _e443 = rd_4;
                    let _e445 = evalStudioEnv(_e443, 0.4f);
                    bgCol = _e445;
                    let _e447 = col;
                    let _e448 = bgCol;
                    let _e449 = distFade;
                    col = mix(_e447, _e448, vec3(_e449));
                }
            } else {
                {
                    let _e452 = u.open;
                    age_1 = clamp(_e452, 0f, 1f);
                    let _e457 = p_27;
                    domeId_1 = clamp(round((_e457.xz / vec2(0.19f))), vec2(-2f), vec2(2f));
                    let _e470 = p_27;
                    let _e472 = domeId_1;
                    qxz_1 = (_e470.xz - (_e472 * DOME_PITCH));
                    let _e476 = qxz_1;
                    r_4 = length(_e476);
                    let _e479 = domeId_1;
                    let _e484 = hash12_((_e479 + vec2<f32>(3.1f, 11.7f)));
                    domeRand_1 = _e484;
                    let _e486 = p_27;
                    let _e489 = p_27;
                    edgeDist_1 = max(abs(_e486.x), abs(_e489.z));
                    let _e504 = p_27;
                    let _e509 = r_4;
                    domeCrestMask_2 = (smoothstep(0.0748f, 0.089f, _e504.y) * smoothstep(0.048f, 0.022f, _e509));
                    let _e521 = p_27;
                    let _e526 = r_4;
                    domeShoulderMask = (smoothstep(0.061f, 0.0856f, _e521.y) * smoothstep(0.062f, 0.032f, _e526));
                    let _e530 = r_4;
                    let _e545 = p_27;
                    collarRing = (exp(-(pow(((_e530 - 0.062f) / 0.011f), 2f))) * smoothstep(0.069f, 0.053f, _e545.y));
                    let _e550 = edgeDist_1;
                    let _e565 = p_27;
                    borderCrevice = (exp(-(pow(((_e550 - 0.478f) / 0.01f), 2f))) * smoothstep(0.061f, 0.051f, _e565.y));
                    let _e570 = p_27;
                    let _e578 = fbm2_(((_e570.xz * 3.8f) + vec2<f32>(2.4f, 5.1f)));
                    macroGrime = _e578;
                    let _e580 = p_27;
                    let _e582 = gritNoise(_e580.xz);
                    microGrit = _e582;
                    let _e584 = p_27;
                    let _e586 = domeId_1;
                    let _e590 = scuffNoise((_e584.xz + (_e586 * 0.37f)));
                    scuff = _e590;
                    let _e592 = collarRing;
                    let _e595 = borderCrevice;
                    baseCrevice = ((_e592 * 0.92f) + (_e595 * 0.72f));
                    let _e602 = ao;
                    aoCrevice = smoothstep(0.88f, 0.38f, _e602);
                    let _e607 = age_1;
                    grimeLevel = mix(0.22f, 1f, _e607);
                    let _e610 = baseCrevice;
                    let _e613 = macroGrime;
                    let _e617 = aoCrevice;
                    let _e620 = macroGrime;
                    let _e623 = grimeLevel;
                    let _e625 = age_1;
                    let _e630 = macroGrime;
                    let _e634 = domeShoulderMask;
                    grimeMask_2 = clamp(((((_e610 * (0.65f + (0.65f * _e613))) + ((_e617 * 0.42f) * _e620)) * _e623) + (((_e625 * 0.24f) * smoothstep(0.45f, 0.85f, _e630)) * (1f - _e634))), 0f, 1f);
                    let _e644 = p_27;
                    let _e648 = p_27;
                    footPath = (0.55f + (0.45f * sin((((_e644.x * 2.2f) - (_e648.z * 1.7f)) + 0.8f))));
                    let _e661 = age_1;
                    let _e665 = domeRand_1;
                    let _e669 = footPath;
                    wearBase = ((mix(0.16f, 0.95f, _e661) * (0.65f + (0.35f * _e665))) * _e669);
                    let _e672 = domeCrestMask_2;
                    let _e673 = wearBase;
                    let _e677 = scuff;
                    let _e681 = domeShoulderMask;
                    let _e682 = age_1;
                    let _e688 = scuff;
                    crestWear_1 = clamp((((_e672 * _e673) * (0.58f + (0.55f * _e677))) + (((_e681 * _e682) * 0.25f) * smoothstep(0.55f, 0.92f, _e688))), 0f, 1f);
                    let _e698 = p_27;
                    let _e707 = scuffNoise(((_e698.xz * 0.55f) + vec2<f32>(4.2f, -1.8f)));
                    let _e709 = age_1;
                    let _e715 = domeShoulderMask;
                    rubberStreak = (((smoothstep(0.76f, 0.94f, _e707) * _e709) * 0.42f) * (0.35f + (0.65f * _e715)));
                    let _e720 = p_27;
                    let _e721 = N_4;
                    let _e722 = crestWear_1;
                    let _e723 = grimeMask_2;
                    let _e724 = domeCrestMask_2;
                    let _e725 = perturbTileNormal(_e720, _e721, _e722, _e723, _e724);
                    N_4 = _e725;
                    let _e731 = safetyYellow;
                    let _e734 = microGrit;
                    freshPolymer = (_e731 * (0.93f + (0.13f * _e734)));
                    let _e749 = p_27;
                    let _e754 = r_4;
                    let _e757 = r_4;
                    ringTrough = ((smoothstep(0.083f, 0.089999996f, _e749.y) * smoothstep(0.036f, 0.028f, _e754)) * clamp(((-(sin(((_e757 * 620f) - 1.2f))) * 0.5f) + 0.5f), 0f, 1f));
                    let _e773 = freshPolymer;
                    let _e775 = ringTrough;
                    let _e778 = age_1;
                    freshPolymer = (_e773 * (1f - (_e775 * mix(0.1f, 0.28f, _e778))));
                    let _e789 = scuff;
                    wornCrestCol = (vec3<f32>(0.8f, 0.7f, 0.4f) * (0.92f + (0.14f * _e789)));
                    let _e802 = microGrit;
                    grimeCol = mix(vec3<f32>(0.042f, 0.038f, 0.032f), vec3<f32>(0.088f, 0.078f, 0.062f), vec3(_e802));
                    let _e811 = freshPolymer;
                    let _e812 = wornCrestCol;
                    let _e813 = crestWear_1;
                    albedo_2 = mix(_e811, _e812, vec3((_e813 * 0.78f)));
                    let _e818 = albedo_2;
                    let _e819 = grimeCol;
                    let _e820 = grimeMask_2;
                    albedo_2 = mix(_e818, _e819, vec3((_e820 * 0.9f)));
                    let _e825 = albedo_2;
                    let _e826 = rubberCol;
                    let _e827 = rubberStreak;
                    albedo_2 = mix(_e825, _e826, vec3((_e827 * 0.55f)));
                    let _e838 = edgeDist_1;
                    let _e841 = p_27;
                    rimEdge = (smoothstep(0.505f, 0.53400004f, _e838) * smoothstep(0.03f, TILE_H, _e841.y));
                    let _e846 = albedo_2;
                    let _e847 = wornCrestCol;
                    let _e848 = rimEdge;
                    let _e849 = age_1;
                    let _e853 = scuff;
                    albedo_2 = mix(_e846, _e847, vec3((((_e848 * _e849) * 0.35f) * _e853)));
                    let _e857 = u.light_mode;
                    if (_e857 == 1i) {
                        {
                            albedo_2 = vec3(0.45f);
                        }
                    }
                    let _e864 = microGrit;
                    rough_6 = mix(0.54f, 0.62f, _e864);
                    let _e866 = rough_6;
                    let _e869 = scuff;
                    let _e872 = crestWear_1;
                    rough_6 = mix(_e866, (0.34f + (0.1f * _e869)), (_e872 * 0.75f));
                    let _e876 = rough_6;
                    let _e878 = grimeMask_2;
                    rough_6 = mix(_e876, 0.84f, _e878);
                    let _e880 = rough_6;
                    rough_6 = clamp(_e880, 0.24f, 0.92f);
                    let _e886 = grimeMask_2;
                    F0_4 = vec3(mix(0.042f, 0.025f, _e886));
                    let _e889 = N_4;
                    let _e890 = V_2;
                    let _e891 = lKeyDir_1;
                    let _e892 = lKeyCol_1;
                    let _e893 = albedo_2;
                    let _e894 = rough_6;
                    let _e895 = F0_4;
                    let _e896 = evalDirectLight(_e889, _e890, _e891, _e892, _e893, _e894, _e895);
                    let _e897 = shKey;
                    let _e899 = N_4;
                    let _e900 = V_2;
                    let _e901 = lFillDir_1;
                    let _e902 = lFillCol_1;
                    let _e903 = albedo_2;
                    let _e904 = rough_6;
                    let _e905 = F0_4;
                    let _e906 = evalDirectLight(_e899, _e900, _e901, _e902, _e903, _e904, _e905);
                    let _e909 = ao;
                    let _e914 = N_4;
                    let _e915 = V_2;
                    let _e916 = lRimDir_1;
                    let _e917 = lRimCol_1;
                    let _e918 = albedo_2;
                    let _e919 = rough_6;
                    let _e920 = F0_4;
                    let _e921 = evalDirectLight(_e914, _e915, _e916, _e917, _e918, _e919, _e920);
                    let _e922 = shRim;
                    direct_1 = (((_e896 * _e897) + (_e906 * (0.25f + (0.75f * _e909)))) + (_e921 * _e922));
                    let _e926 = V_2;
                    let _e928 = N_4;
                    R_1 = reflect(-(_e926), _e928);
                    let _e931 = N_4;
                    let _e933 = evalStudioEnv(_e931, 0.92f);
                    envDiff_1 = _e933;
                    let _e935 = R_1;
                    let _e936 = rough_6;
                    let _e937 = evalStudioEnv(_e935, _e936);
                    envSpec_1 = _e937;
                    let _e939 = N_4;
                    let _e940 = V_2;
                    NoV_4 = max(dot(_e939, _e940), 0.001f);
                    let _e945 = NoV_4;
                    let _e946 = F0_4;
                    let _e947 = F_Schlick(_e945, _e946);
                    F_2 = _e947;
                    let _e949 = ao;
                    specOcc = mix(_e949, 1f, 0.28f);
                    let _e954 = envDiff_1;
                    let _e957 = albedo_2;
                    let _e960 = F_2;
                    let _e964 = ao;
                    let _e966 = envSpec_1;
                    let _e967 = F_2;
                    let _e970 = rough_6;
                    let _e975 = specOcc;
                    ibl_1 = (((((_e954 * 0.52f) * _e957) * (vec3(1f) - _e960)) * _e964) + (((_e966 * _e967) * (1f - (_e970 * 0.5f))) * _e975));
                    let _e979 = u.light_mode;
                    if (_e979 == 1i) {
                        local_16 = vec3(0.08f);
                    } else {
                        local_16 = vec3<f32>(0.22f, 0.16f, 0.04f);
                    }
                    let _e989 = local_16;
                    bounceTint = _e989;
                    let _e991 = albedo_2;
                    let _e992 = bounceTint;
                    let _e995 = ao;
                    let _e999 = grimeMask_2;
                    domeBounce = ((((_e991 * _e992) * (1f - _e995)) * (1f - _e999)) * 0.24f);
                    let _e1005 = direct_1;
                    let _e1006 = ibl_1;
                    let _e1008 = domeBounce;
                    col = ((_e1005 + _e1006) + _e1008);
                }
            }
        }
    }
    let _e1012 = uv;
    let _e1013 = uv;
    vig = (1f - (0.14f * dot(_e1012, _e1013)));
    let _e1018 = col;
    let _e1019 = vig;
    col = (_e1018 * clamp(_e1019, 0.78f, 1f));
    let _e1024 = col;
    col = (_e1024 * 0.9f);
    let _e1027 = col;
    let _e1028 = acesToneMap(_e1027);
    col = _e1028;
    let _e1029 = u.light_mode;
    if (_e1029 == 1i) {
        {
            let _e1032 = col;
            col = vec3(dot(_e1032, vec3<f32>(0.2126f, 0.7152f, 0.0722f)));
        }
    }
    let _e1039 = col;
    col = pow(max(_e1039, vec3(0f)), vec3(0.45454544f));
    let _e1048 = col;
    fragColor = vec4<f32>(_e1048.x, _e1048.y, _e1048.z, 1f);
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
