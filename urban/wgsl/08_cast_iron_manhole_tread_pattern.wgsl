// Ported from urban/lib/08_cast_iron_manhole_tread_pattern.glsl via the naga GLSL frontend (v31) and
// adapted to the tools/wgsl harness Uniforms block: y flipped for WebGPU,
// strict grayscale forced in light_mode==1. Provenance in credit.md.


struct FragmentOutput {
    @location(0) fragColor: vec4<f32>,
}

const PI: f32 = 3.1415927f;
const TAU: f32 = 6.2831855f;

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
    let _e15 = p_1;
    p3_ = fract((vec3<f32>(_e15.xyx) * 0.1031f));
    let _e22 = p3_;
    let _e23 = p3_;
    let _e24 = p3_;
    p3_ = (_e22 + vec3(dot(_e23, (_e24.yzx + vec3(33.33f)))));
    let _e32 = p3_;
    let _e34 = p3_;
    let _e37 = p3_;
    return fract(((_e32.x + _e34.y) * _e37.z));
}

fn hash13_(p3_1: vec3<f32>) -> f32 {
    var p3_2: vec3<f32>;

    p3_2 = p3_1;
    let _e15 = p3_2;
    p3_2 = fract((_e15 * 0.1031f));
    let _e19 = p3_2;
    let _e20 = p3_2;
    let _e21 = p3_2;
    p3_2 = (_e19 + vec3(dot(_e20, (_e21.zyx + vec3(31.32f)))));
    let _e29 = p3_2;
    let _e31 = p3_2;
    let _e34 = p3_2;
    return fract(((_e29.x + _e31.y) * _e34.z));
}

fn vnoise2_(p_2: vec2<f32>) -> f32 {
    var p_3: vec2<f32>;
    var i: vec2<f32>;
    var f: vec2<f32>;
    var u: vec2<f32>;
    var a: f32;
    var b: f32;
    var c: f32;
    var d: f32;

    p_3 = p_2;
    let _e15 = p_3;
    i = floor(_e15);
    let _e18 = p_3;
    f = fract(_e18);
    let _e21 = f;
    let _e22 = f;
    let _e26 = f;
    u = ((_e21 * _e22) * (vec2(3f) - (2f * _e26)));
    let _e32 = i;
    let _e37 = hash12_((_e32 + vec2<f32>(0f, 0f)));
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

fn fbm2_(p_4: vec2<f32>) -> f32 {
    var p_5: vec2<f32>;
    var v: f32 = 0f;
    var a_1: f32 = 0.5f;
    var rot: mat2x2<f32> = mat2x2<f32>(vec2<f32>(0.8f, -0.6f), vec2<f32>(0.6f, 0.8f));
    var i_1: i32 = 0i;

    p_5 = p_4;
    loop {
        let _e30 = i_1;
        if !((_e30 < 4i)) {
            break;
        }
        {
            let _e37 = v;
            let _e38 = a_1;
            let _e39 = p_5;
            let _e40 = vnoise2_(_e39);
            v = (_e37 + (_e38 * _e40));
            let _e43 = rot;
            let _e44 = p_5;
            p_5 = (((_e43 * _e44) * 2.03f) + vec2<f32>(17.1f, 31.7f));
            let _e52 = a_1;
            a_1 = (_e52 * 0.5f);
        }
        continuing {
            let _e34 = i_1;
            i_1 = (_e34 + 1i);
        }
    }
    let _e55 = v;
    return _e55;
}

fn fbm3_(p_6: vec3<f32>) -> f32 {
    var p_7: vec3<f32>;
    var v_1: f32 = 0f;
    var a_2: f32 = 0.5f;
    var i_2: i32 = 0i;
    var i3_: vec3<f32>;
    var f3_: vec3<f32>;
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

    p_7 = p_6;
    loop {
        let _e21 = i_2;
        if !((_e21 < 3i)) {
            break;
        }
        {
            let _e28 = p_7;
            i3_ = floor(_e28);
            let _e31 = p_7;
            f3_ = fract(_e31);
            let _e34 = f3_;
            let _e35 = f3_;
            let _e39 = f3_;
            u_1 = ((_e34 * _e35) * (vec3(3f) - (2f * _e39)));
            let _e45 = i3_;
            let _e54 = hash13_((_e45 + vec3<f32>(0f, 0f, 0f)));
            n000_ = _e54;
            let _e56 = i3_;
            let _e65 = hash13_((_e56 + vec3<f32>(1f, 0f, 0f)));
            n100_ = _e65;
            let _e67 = i3_;
            let _e76 = hash13_((_e67 + vec3<f32>(0f, 1f, 0f)));
            n010_ = _e76;
            let _e78 = i3_;
            let _e87 = hash13_((_e78 + vec3<f32>(1f, 1f, 0f)));
            n110_ = _e87;
            let _e89 = i3_;
            let _e98 = hash13_((_e89 + vec3<f32>(0f, 0f, 1f)));
            n001_ = _e98;
            let _e100 = i3_;
            let _e109 = hash13_((_e100 + vec3<f32>(1f, 0f, 1f)));
            n101_ = _e109;
            let _e111 = i3_;
            let _e120 = hash13_((_e111 + vec3<f32>(0f, 1f, 1f)));
            n011_ = _e120;
            let _e122 = i3_;
            let _e131 = hash13_((_e122 + vec3<f32>(1f, 1f, 1f)));
            n111_ = _e131;
            let _e133 = n000_;
            let _e134 = n100_;
            let _e135 = u_1;
            nx00_ = mix(_e133, _e134, _e135.x);
            let _e139 = n010_;
            let _e140 = n110_;
            let _e141 = u_1;
            nx10_ = mix(_e139, _e140, _e141.x);
            let _e145 = n001_;
            let _e146 = n101_;
            let _e147 = u_1;
            nx01_ = mix(_e145, _e146, _e147.x);
            let _e151 = n011_;
            let _e152 = n111_;
            let _e153 = u_1;
            nx11_ = mix(_e151, _e152, _e153.x);
            let _e157 = nx00_;
            let _e158 = nx10_;
            let _e159 = u_1;
            nxy0_ = mix(_e157, _e158, _e159.y);
            let _e163 = nx01_;
            let _e164 = nx11_;
            let _e165 = u_1;
            nxy1_ = mix(_e163, _e164, _e165.y);
            let _e169 = v_1;
            let _e170 = a_2;
            let _e171 = nxy0_;
            let _e172 = nxy1_;
            let _e173 = u_1;
            v_1 = (_e169 + (_e170 * mix(_e171, _e172, _e173.z)));
            let _e178 = p_7;
            p_7 = ((_e178 * 2.05f) + vec3<f32>(13.7f, 29.3f, 7.1f));
            let _e186 = a_2;
            a_2 = (_e186 * 0.5f);
        }
        continuing {
            let _e25 = i_2;
            i_2 = (_e25 + 1i);
        }
    }
    let _e189 = v_1;
    return _e189;
}

fn smin(a_3: f32, b_1: f32, k: f32) -> f32 {
    var a_4: f32;
    var b_2: f32;
    var k_1: f32;
    var h: f32;

    a_4 = a_3;
    b_2 = b_1;
    k_1 = k;
    let _e21 = b_2;
    let _e22 = a_4;
    let _e25 = k_1;
    h = clamp((0.5f + ((0.5f * (_e21 - _e22)) / _e25)), 0f, 1f);
    let _e32 = b_2;
    let _e33 = a_4;
    let _e34 = h;
    let _e36 = k_1;
    let _e37 = h;
    let _e40 = h;
    return (mix(_e32, _e33, _e34) - ((_e36 * _e37) * (1f - _e40)));
}

fn smax(a_5: f32, b_3: f32, k_2: f32) -> f32 {
    var a_6: f32;
    var b_4: f32;
    var k_3: f32;

    a_6 = a_5;
    b_4 = b_3;
    k_3 = k_2;
    let _e19 = a_6;
    let _e21 = b_4;
    let _e23 = k_3;
    let _e24 = smin(-(_e19), -(_e21), _e23);
    return -(_e24);
}

fn sdBox2D(p_8: vec2<f32>, b_5: vec2<f32>) -> f32 {
    var p_9: vec2<f32>;
    var b_6: vec2<f32>;
    var d_1: vec2<f32>;

    p_9 = p_8;
    b_6 = b_5;
    let _e17 = p_9;
    let _e19 = b_6;
    d_1 = (abs(_e17) - _e19);
    let _e22 = d_1;
    let _e27 = d_1;
    let _e29 = d_1;
    return (length(max(_e22, vec2(0f))) + min(max(_e27.x, _e29.y), 0f));
}

fn sdRoundBox2D(p_10: vec2<f32>, b_7: vec2<f32>, r: f32) -> f32 {
    var p_11: vec2<f32>;
    var b_8: vec2<f32>;
    var r_1: f32;

    p_11 = p_10;
    b_8 = b_7;
    r_1 = r;
    let _e19 = p_11;
    let _e20 = b_8;
    let _e21 = r_1;
    let _e24 = sdBox2D(_e19, (_e20 - vec2(_e21)));
    let _e25 = r_1;
    return (_e24 - _e25);
}

fn evalLugRing(r_2: f32, ang: f32, r0_: f32, r1_: f32, sectors: f32, rows: f32, lugSize: f32) -> f32 {
    var r_3: f32;
    var ang_1: f32;
    var r0_1: f32;
    var r1_1: f32;
    var sectors_1: f32;
    var rows_1: f32;
    var lugSize_1: f32;
    var dr: f32;
    var rowF: f32;
    var rowIdx: f32;
    var vr: f32;
    var rMid: f32;
    var secAng: f32;
    var stagger: f32;
    var aMod: f32;
    var va: f32;
    var dDia: f32;
    var dBox: f32;
    var dShape: f32;
    var h_1: f32;
    var edgeMask: f32;

    r_3 = r_2;
    ang_1 = ang;
    r0_1 = r0_;
    r1_1 = r1_;
    sectors_1 = sectors;
    rows_1 = rows;
    lugSize_1 = lugSize;
    let _e27 = r_3;
    let _e28 = r0_1;
    let _e32 = r_3;
    let _e33 = r1_1;
    if ((_e27 < (_e28 - 0.02f)) || (_e32 > (_e33 + 0.02f))) {
        return 0f;
    }
    let _e39 = r1_1;
    let _e40 = r0_1;
    let _e42 = rows_1;
    dr = ((_e39 - _e40) / _e42);
    let _e45 = r_3;
    let _e46 = r0_1;
    let _e48 = dr;
    rowF = ((_e45 - _e46) / _e48);
    let _e51 = rowF;
    rowIdx = floor(_e51);
    let _e54 = rowIdx;
    let _e57 = rowIdx;
    let _e58 = rows_1;
    if ((_e54 < 0f) || (_e57 >= _e58)) {
        return 0f;
    }
    let _e62 = rowF;
    let _e66 = dr;
    vr = ((fract(_e62) - 0.5f) * _e66);
    let _e69 = r0_1;
    let _e70 = rowIdx;
    let _e73 = dr;
    rMid = (_e69 + ((_e70 + 0.5f) * _e73));
    let _e77 = sectors_1;
    secAng = (TAU / _e77);
    let _e80 = rowIdx;
    let _e88 = secAng;
    stagger = (((_e80 - (floor((_e80 / 2f)) * 2f)) * 0.5f) * _e88);
    let _e91 = ang_1;
    let _e93 = stagger;
    let _e94 = ((_e91 + PI) + _e93);
    let _e95 = secAng;
    let _e101 = secAng;
    aMod = ((_e94 - (floor((_e94 / _e95)) * _e95)) - (0.5f * _e101));
    let _e105 = aMod;
    let _e106 = rMid;
    va = (_e105 * _e106);
    let _e109 = va;
    let _e113 = vr;
    dDia = ((abs(_e109) * 0.88f) + (abs(_e113) * 1.02f));
    let _e119 = va;
    let _e121 = vr;
    dBox = (max(abs(_e119), abs(_e121)) * 1.18f);
    let _e127 = dDia;
    let _e128 = dBox;
    dShape = max(_e127, _e128);
    let _e131 = lugSize_1;
    let _e134 = lugSize_1;
    let _e137 = dShape;
    h_1 = smoothstep((_e131 + 0.011f), (_e134 - 0.006f), _e137);
    let _e142 = h_1;
    h_1 = smoothstep(0f, 0.88f, _e142);
    let _e146 = r_3;
    let _e147 = r0_1;
    let _e152 = r1_1;
    let _e153 = r_3;
    edgeMask = (smoothstep(0f, 0.008f, (_e146 - _e147)) * smoothstep(0f, 0.008f, (_e152 - _e153)));
    let _e158 = h_1;
    let _e159 = edgeMask;
    return (_e158 * _e159);
}

fn sdPickHole2D(xz: vec2<f32>) -> f32 {
    var xz_1: vec2<f32>;
    var q: vec2<f32>;

    xz_1 = xz;
    let _e15 = xz_1;
    let _e20 = xz_1;
    q = vec2<f32>((abs(_e15.x) - 0.77f), _e20.y);
    let _e24 = q;
    let _e29 = sdRoundBox2D(_e24, vec2<f32>(0.036f, 0.095f), 0.024f);
    return _e29;
}

fn evalManholeRelief(xz_2: vec2<f32>) -> vec3<f32> {
    var xz_3: vec2<f32>;
    var r_4: f32;
    var ang_2: f32;
    var h_2: f32 = 0f;
    var ribMask: f32 = 0f;
    var lugOuter: f32;
    var lugMid: f32;
    var lugInner: f32;
    var lugs: f32;
    var hubBoss: f32 = 0f;
    var cRot: vec2<f32>;
    var dCenterDia: f32;
    var innerCross: f32;
    var centerHole: f32;
    var outerRim: f32;
    var outerGroove: f32;
    var rib1_: f32;
    var rib2_: f32;
    var rib3_: f32;
    var sp: vec2<f32>;
    var dDiag: f32;
    var spokeMask: f32;
    var ribs: f32;
    var dHole: f32;
    var collarOuter: f32;
    var collarCut: f32;
    var collar: f32;
    var holeClear: f32;
    var castGrain: f32;
    var crestMask: f32;
    var finalH: f32;

    xz_3 = xz_2;
    let _e15 = xz_3;
    r_4 = length(_e15);
    let _e18 = xz_3;
    let _e20 = xz_3;
    ang_2 = atan2(_e18.y, _e20.x);
    let _e28 = r_4;
    let _e29 = ang_2;
    let _e35 = evalLugRing(_e28, _e29, 0.645f, 0.925f, 36f, 3f, 0.038f);
    lugOuter = _e35;
    let _e37 = r_4;
    let _e38 = ang_2;
    let _e44 = evalLugRing(_e37, _e38, 0.385f, 0.595f, 24f, 2f, 0.04f);
    lugMid = _e44;
    let _e46 = r_4;
    let _e47 = ang_2;
    let _e53 = evalLugRing(_e46, _e47, 0.195f, 0.34f, 14f, 1f, 0.042f);
    lugInner = _e53;
    let _e55 = lugOuter;
    let _e56 = lugMid;
    let _e57 = lugInner;
    lugs = max(_e55, max(_e56, _e57));
    let _e63 = r_4;
    if (_e63 < 0.185f) {
        {
            let _e74 = xz_3;
            cRot = (mat2x2<f32>(vec2<f32>(0.7071f, -0.7071f), vec2<f32>(0.7071f, 0.7071f)) * _e74);
            let _e77 = cRot;
            let _e80 = cRot;
            dCenterDia = (abs(_e77.x) + abs(_e80.y));
            let _e87 = dCenterDia;
            innerCross = smoothstep(0.092f, 0.076f, _e87);
            let _e92 = r_4;
            centerHole = smoothstep(0.022f, 0.034f, _e92);
            let _e95 = innerCross;
            let _e96 = centerHole;
            hubBoss = (_e95 * _e96);
            let _e98 = hubBoss;
            let _e101 = r_4;
            hubBoss = max(_e98, (smoothstep(0.026f, 0.015f, _e101) * 0.92f));
        }
    }
    let _e108 = r_4;
    let _e112 = r_4;
    outerRim = (smoothstep(0.934f, 0.948f, _e108) * smoothstep(1.062f, 1.045f, _e112));
    let _e118 = r_4;
    outerGroove = smoothstep(0.012f, 0.004f, abs((_e118 - 1.012f)));
    let _e124 = outerRim;
    let _e127 = outerGroove;
    outerRim = (_e124 * (1f - (0.35f * _e127)));
    let _e133 = r_4;
    rib1_ = smoothstep(0.022f, 0.01f, abs((_e133 - 0.62f)));
    let _e141 = r_4;
    rib2_ = smoothstep(0.02f, 0.009f, abs((_e141 - 0.362f)));
    let _e149 = r_4;
    rib3_ = smoothstep(0.019f, 0.009f, abs((_e149 - 0.176f)));
    let _e155 = xz_3;
    sp = abs(_e155);
    let _e158 = sp;
    let _e160 = sp;
    dDiag = (abs((_e158.x - _e160.y)) * 0.7071f);
    let _e169 = dDiag;
    let _e173 = r_4;
    let _e178 = r_4;
    spokeMask = ((smoothstep(0.022f, 0.01f, _e169) * smoothstep(0.165f, 0.19f, _e173)) * smoothstep(0.96f, 0.935f, _e178));
    let _e182 = outerRim;
    let _e183 = rib1_;
    let _e185 = rib2_;
    let _e186 = rib3_;
    let _e188 = spokeMask;
    ribs = max(max(_e182, _e183), max(max(_e185, _e186), _e188));
    let _e192 = xz_3;
    let _e193 = sdPickHole2D(_e192);
    dHole = _e193;
    let _e197 = dHole;
    collarOuter = smoothstep(0.056f, 0.042f, _e197);
    let _e203 = dHole;
    collarCut = smoothstep(-0.006f, 0.008f, _e203);
    let _e206 = collarOuter;
    let _e207 = collarCut;
    collar = (_e206 * _e207);
    let _e212 = dHole;
    holeClear = smoothstep(0.044f, 0.068f, _e212);
    let _e215 = lugs;
    let _e216 = holeClear;
    lugs = (_e215 * _e216);
    let _e218 = lugs;
    let _e221 = hubBoss;
    let _e224 = ribs;
    let _e227 = collar;
    h_2 = max((_e218 * 0.96f), max((_e221 * 0.92f), max((_e224 * 0.98f), (_e227 * 1f))));
    let _e233 = ribs;
    let _e234 = collar;
    ribMask = max(_e233, _e234);
    let _e236 = xz_3;
    let _e239 = fbm2_((_e236 * 26f));
    castGrain = ((_e239 - 0.5f) * 0.08f);
    let _e247 = h_2;
    crestMask = smoothstep(0.62f, 0.92f, _e247);
    let _e251 = h_2;
    let _e254 = castGrain;
    let _e259 = crestMask;
    finalH = max(0f, ((_e251 * 0.021f) + ((_e254 * 0.014f) * (1f - (0.75f * _e259)))));
    let _e266 = finalH;
    let _e267 = crestMask;
    let _e268 = ribMask;
    return vec3<f32>(_e266, _e267, _e268);
}

fn mapHero(p_12: vec3<f32>) -> f32 {
    var p_13: vec3<f32>;
    var r_5: f32;
    var dBound: f32;
    var qFoot: vec2<f32>;
    var dFoot: f32;
    var qFlange: vec2<f32>;
    var dFlange: f32;
    var dBody: f32;
    var sideCast: f32;
    var topMask: f32;
    var rel: vec3<f32>;
    var dHole2D: f32;
    var dHoleVert: f32;
    var dPickHole: f32;
    var chamfer: f32;

    p_13 = p_12;
    let _e15 = p_13;
    r_5 = length(_e15.xz);
    let _e19 = p_13;
    dBound = (length((_e19 - vec3<f32>(0f, 0.075f, 0f))) - 1.25f);
    let _e29 = dBound;
    if (_e29 > 0.35f) {
        {
            let _e32 = dBound;
            return _e32;
        }
    }
    let _e33 = r_5;
    let _e34 = p_13;
    qFoot = vec2<f32>(_e33, (_e34.y - 0.018f));
    let _e40 = qFoot;
    let _e45 = sdRoundBox2D(_e40, vec2<f32>(1.015f, 0.018f), 0.006f);
    dFoot = _e45;
    let _e47 = r_5;
    let _e48 = p_13;
    qFlange = vec2<f32>(_e47, (_e48.y - 0.081f));
    let _e54 = qFlange;
    let _e59 = sdRoundBox2D(_e54, vec2<f32>(1.072f, 0.059f), 0.014f);
    dFlange = _e59;
    let _e61 = dFoot;
    let _e62 = dFlange;
    let _e64 = smin(_e61, _e62, 0.01f);
    dBody = _e64;
    let _e66 = p_13;
    let _e68 = p_13;
    let _e73 = p_13;
    let _e78 = fbm2_(vec2<f32>((atan2(_e66.z, _e68.x) * 8f), (_e73.y * 28f)));
    sideCast = ((_e78 - 0.5f) * 0.0018f);
    let _e84 = dBody;
    let _e85 = sideCast;
    let _e88 = r_5;
    dBody = (_e84 + (_e85 * smoothstep(0.95f, 1.04f, _e88)));
    let _e94 = p_13;
    let _e99 = r_5;
    topMask = (smoothstep(0.095f, 0.128f, _e94.y) * smoothstep(1.08f, 1.02f, _e99));
    let _e103 = topMask;
    if (_e103 > 0.001f) {
        {
            let _e106 = p_13;
            let _e108 = evalManholeRelief(_e106.xz);
            rel = _e108;
            let _e110 = dBody;
            let _e111 = rel;
            let _e113 = topMask;
            dBody = (_e110 - (_e111.x * _e113));
        }
    }
    let _e116 = p_13;
    let _e118 = sdPickHole2D(_e116.xz);
    dHole2D = _e118;
    let _e120 = p_13;
    dHoleVert = (abs((_e120.y - 0.118f)) - 0.07f);
    let _e128 = dHole2D;
    let _e129 = dHoleVert;
    dPickHole = max(_e128, _e129);
    let _e132 = dHole2D;
    let _e134 = p_13;
    let _e142 = p_13;
    chamfer = max((_e132 - max(0f, ((_e134.y - 0.146f) * 0.65f))), (_e142.y - 0.175f));
    let _e148 = dPickHole;
    let _e149 = chamfer;
    dPickHole = min(_e148, _e149);
    let _e151 = dBody;
    let _e152 = dPickHole;
    let _e155 = smax(_e151, -(_e152), 0.0035f);
    dBody = _e155;
    let _e156 = dBody;
    return (_e156 * 0.72f);
}

fn mapScene(p_14: vec3<f32>) -> f32 {
    var p_15: vec3<f32>;
    var dHero: f32;
    var dBench: f32;

    p_15 = p_14;
    let _e15 = p_15;
    let _e16 = mapHero(_e15);
    dHero = _e16;
    let _e18 = p_15;
    dBench = _e18.y;
    let _e21 = dHero;
    let _e22 = dBench;
    return min(_e21, _e22);
}

fn calcNormal(p_16: vec3<f32>) -> vec3<f32> {
    var p_17: vec3<f32>;
    var e: f32 = 0.0011f;
    var k_4: vec2<f32> = vec2<f32>(1f, -1f);

    p_17 = p_16;
    let _e22 = k_4;
    let _e24 = p_17;
    let _e25 = k_4;
    let _e27 = e;
    let _e30 = mapScene((_e24 + (_e25.xyy * _e27)));
    let _e32 = k_4;
    let _e34 = p_17;
    let _e35 = k_4;
    let _e37 = e;
    let _e40 = mapScene((_e34 + (_e35.yyx * _e37)));
    let _e43 = k_4;
    let _e45 = p_17;
    let _e46 = k_4;
    let _e48 = e;
    let _e51 = mapScene((_e45 + (_e46.yxy * _e48)));
    let _e54 = k_4;
    let _e56 = p_17;
    let _e57 = k_4;
    let _e59 = e;
    let _e62 = mapScene((_e56 + (_e57.xxx * _e59)));
    return normalize(((((_e22.xyy * _e30) + (_e32.yyx * _e40)) + (_e43.yxy * _e51)) + (_e54.xxx * _e62)));
}

fn softShadow(ro: vec3<f32>, rd: vec3<f32>, tMax: f32, k_5: f32) -> f32 {
    var ro_1: vec3<f32>;
    var rd_1: vec3<f32>;
    var tMax_1: f32;
    var k_6: f32;
    var res: f32 = 1f;
    var t: f32 = 0.025f;
    var i_3: i32 = 0i;
    var h_3: f32;

    ro_1 = ro;
    rd_1 = rd;
    tMax_1 = tMax;
    k_6 = k_5;
    loop {
        let _e27 = i_3;
        if !((_e27 < 64i)) {
            break;
        }
        {
            let _e34 = t;
            let _e35 = tMax_1;
            if (_e34 > _e35) {
                break;
            }
            let _e37 = ro_1;
            let _e38 = rd_1;
            let _e39 = t;
            let _e42 = mapHero((_e37 + (_e38 * _e39)));
            h_3 = _e42;
            let _e44 = h_3;
            if (_e44 < 0.0008f) {
                return 0f;
            }
            let _e48 = res;
            let _e49 = k_6;
            let _e50 = h_3;
            let _e52 = t;
            res = min(_e48, ((_e49 * _e50) / _e52));
            let _e55 = t;
            let _e56 = h_3;
            t = (_e55 + max(_e56, 0.015f));
        }
        continuing {
            let _e31 = i_3;
            i_3 = (_e31 + 1i);
        }
    }
    let _e60 = res;
    return clamp(_e60, 0f, 1f);
}

fn calcAO(p_18: vec3<f32>, n: vec3<f32>) -> f32 {
    var p_19: vec3<f32>;
    var n_1: vec3<f32>;
    var occ: f32 = 0f;
    var sca: f32 = 1f;
    var i_4: i32 = 0i;
    var h_4: f32;
    var d_2: f32;

    p_19 = p_18;
    n_1 = n;
    loop {
        let _e23 = i_4;
        if !((_e23 < 5i)) {
            break;
        }
        {
            let _e32 = i_4;
            h_4 = (0.012f + (0.036f * f32(_e32)));
            let _e37 = p_19;
            let _e38 = h_4;
            let _e39 = n_1;
            let _e42 = mapScene((_e37 + (_e38 * _e39)));
            d_2 = _e42;
            let _e44 = occ;
            let _e45 = h_4;
            let _e46 = d_2;
            let _e48 = sca;
            occ = (_e44 + ((_e45 - _e46) * _e48));
            let _e51 = sca;
            sca = (_e51 * 0.72f);
        }
        continuing {
            let _e27 = i_4;
            i_4 = (_e27 + 1i);
        }
    }
    let _e56 = occ;
    return clamp((1f - (2.6f * _e56)), 0.08f, 1f);
}

fn sampleStudioEnv(rd_2: vec3<f32>, lightMode: i32) -> vec3<f32> {
    var rd_3: vec3<f32>;
    var lightMode_1: i32;
    var y: f32;
    var col: vec3<f32>;
    var floorBounce: vec3<f32> = vec3<f32>(0.11f, 0.11f, 0.115f);
    var horizonCol: vec3<f32> = vec3<f32>(0.24f, 0.245f, 0.255f);
    var zenithCol: vec3<f32> = vec3<f32>(0.18f, 0.19f, 0.21f);
    var ceilUV: vec2<f32>;
    var sb1_: f32;
    var local: vec3<f32>;
    var sb1Col: vec3<f32>;
    var sb2_: f32;
    var local_1: vec3<f32>;
    var sb2Col: vec3<f32>;
    var grazDir: vec3<f32> = vec3<f32>(-0.90126264f, 0.2403367f, 0.36050507f);
    var gBox: f32;
    var backDir: vec3<f32> = vec3<f32>(0.18089768f, 0.36179537f, -0.91453826f);
    var bBox: f32;
    var flag1_: f32;
    var flag2_: f32;
    var lum: f32;

    rd_3 = rd_2;
    lightMode_1 = lightMode;
    let _e17 = rd_3;
    y = _e17.y;
    let _e36 = lightMode_1;
    if (_e36 == 1i) {
        {
            floorBounce = vec3(0.11f);
            horizonCol = vec3(0.24f);
            zenithCol = vec3(0.19f);
        }
    } else {
        let _e45 = lightMode_1;
        if (_e45 == 2i) {
            {
                floorBounce = vec3<f32>(0.08f, 0.082f, 0.086f);
                horizonCol = vec3<f32>(0.17f, 0.175f, 0.185f);
                zenithCol = vec3<f32>(0.12f, 0.125f, 0.135f);
            }
        } else {
            let _e60 = lightMode_1;
            if (_e60 == 3i) {
                {
                    floorBounce = vec3<f32>(0.09f, 0.095f, 0.105f);
                    horizonCol = vec3<f32>(0.2f, 0.21f, 0.225f);
                    zenithCol = vec3<f32>(0.13f, 0.14f, 0.155f);
                }
            }
        }
    }
    let _e75 = horizonCol;
    let _e76 = zenithCol;
    let _e79 = y;
    col = mix(_e75, _e76, vec3(smoothstep(0f, 0.85f, max(_e79, 0f))));
    let _e85 = col;
    let _e86 = floorBounce;
    let _e90 = y;
    col = mix(_e85, _e86, vec3(smoothstep(0f, -0.35f, min(_e90, 0f))));
    let _e96 = y;
    if (_e96 > 0.05f) {
        {
            let _e99 = rd_3;
            let _e101 = y;
            ceilUV = (_e99.xz / vec2(max(_e101, 0.12f)));
            let _e109 = ceilUV;
            let _e116 = ceilUV;
            sb1_ = smoothstep(0.95f, 0.55f, max((abs((_e109.x + 0.55f)) * 0.9f), (abs((_e116.y - 0.35f)) * 1.15f)));
            let _e126 = lightMode_1;
            if (_e126 == 1i) {
                local = vec3(1.85f);
            } else {
                local = vec3<f32>(1.95f, 1.9f, 1.82f);
            }
            let _e136 = local;
            sb1Col = _e136;
            let _e138 = lightMode_1;
            if (_e138 == 2i) {
                let _e141 = sb1Col;
                sb1Col = (_e141 * 0.45f);
            }
            let _e144 = lightMode_1;
            if (_e144 == 3i) {
                let _e147 = sb1Col;
                sb1Col = (_e147 * 0.5f);
            }
            let _e150 = col;
            let _e151 = sb1Col;
            let _e152 = sb1_;
            let _e156 = y;
            col = (_e150 + ((_e151 * _e152) * smoothstep(0.05f, 0.28f, _e156)));
            let _e162 = ceilUV;
            let _e169 = ceilUV;
            sb2_ = smoothstep(0.85f, 0.45f, max((abs((_e162.x - 1.15f)) * 1.35f), (abs((_e169.y + 0.65f)) * 0.75f)));
            let _e179 = lightMode_1;
            if (_e179 == 1i) {
                local_1 = vec3(1.25f);
            } else {
                local_1 = vec3<f32>(1.18f, 1.26f, 1.38f);
            }
            let _e189 = local_1;
            sb2Col = _e189;
            let _e191 = lightMode_1;
            if (_e191 == 3i) {
                let _e194 = sb2Col;
                sb2Col = (_e194 * 1.45f);
            }
            let _e197 = col;
            let _e198 = sb2Col;
            let _e199 = sb2_;
            let _e203 = y;
            col = (_e197 + ((_e198 * _e199) * smoothstep(0.08f, 0.3f, _e203)));
        }
    }
    let _e207 = lightMode_1;
    if (_e207 == 2i) {
        {
            let _e223 = rd_3;
            let _e224 = grazDir;
            gBox = smoothstep(0.86f, 0.96f, dot(_e223, _e224));
            let _e228 = col;
            let _e233 = gBox;
            col = (_e228 + (vec3<f32>(2.4f, 2.25f, 2.05f) * _e233));
        }
    }
    let _e236 = lightMode_1;
    if (_e236 == 3i) {
        {
            let _e252 = rd_3;
            let _e253 = backDir;
            bBox = smoothstep(0.8f, 0.95f, dot(_e252, _e253));
            let _e257 = col;
            let _e262 = bBox;
            col = (_e257 + (vec3<f32>(2.5f, 2.45f, 2.38f) * _e262));
        }
    }
    let _e267 = rd_3;
    flag1_ = smoothstep(0.74f, 0.88f, dot(_e267, vec3<f32>(0.88154405f, 0.14024565f, 0.45078957f)));
    let _e282 = rd_3;
    flag2_ = smoothstep(0.78f, 0.92f, dot(_e282, vec3<f32>(-0.7819966f, 0.12030718f, -0.6115615f)));
    let _e297 = col;
    let _e300 = flag1_;
    let _e301 = flag2_;
    col = (_e297 * (1f - (0.68f * max(_e300, _e301))));
    let _e306 = lightMode_1;
    if (_e306 == 1i) {
        {
            let _e309 = col;
            lum = dot(_e309, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
            let _e316 = lum;
            col = vec3(_e316);
        }
    }
    let _e318 = col;
    return _e318;
}

fn D_GGX(NoH: f32, a_7: f32) -> f32 {
    var NoH_1: f32;
    var a_8: f32;
    var a2_: f32;
    var d_3: f32;

    NoH_1 = NoH;
    a_8 = a_7;
    let _e17 = a_8;
    let _e18 = a_8;
    a2_ = (_e17 * _e18);
    let _e21 = NoH_1;
    let _e22 = NoH_1;
    let _e24 = a2_;
    d_3 = (((_e21 * _e22) * (_e24 - 1f)) + 1f);
    let _e31 = a2_;
    let _e32 = d_3;
    let _e34 = d_3;
    return (_e31 / max(((PI * _e32) * _e34), 0.00001f));
}

fn V_SmithGGX(NoV: f32, NoL: f32, a_9: f32) -> f32 {
    var NoV_1: f32;
    var NoL_1: f32;
    var a_10: f32;
    var a2_1: f32;
    var gv: f32;
    var gl: f32;

    NoV_1 = NoV;
    NoL_1 = NoL;
    a_10 = a_9;
    let _e19 = a_10;
    let _e20 = a_10;
    a2_1 = (_e19 * _e20);
    let _e23 = NoL_1;
    let _e24 = NoV_1;
    let _e25 = NoV_1;
    let _e28 = a2_1;
    let _e31 = a2_1;
    gv = (_e23 * sqrt((((_e24 * _e25) * (1f - _e28)) + _e31)));
    let _e36 = NoV_1;
    let _e37 = NoL_1;
    let _e38 = NoL_1;
    let _e41 = a2_1;
    let _e44 = a2_1;
    gl = (_e36 * sqrt((((_e37 * _e38) * (1f - _e41)) + _e44)));
    let _e50 = gv;
    let _e51 = gl;
    return (0.5f / max((_e50 + _e51), 0.00001f));
}

fn F_Schlick(VoH: f32, F0_: vec3<f32>) -> vec3<f32> {
    var VoH_1: f32;
    var F0_1: vec3<f32>;

    VoH_1 = VoH;
    F0_1 = F0_;
    let _e17 = F0_1;
    let _e19 = F0_1;
    let _e23 = VoH_1;
    return (_e17 + ((vec3(1f) - _e19) * pow(clamp((1f - _e23), 0f, 1f), 5f)));
}

fn evalDirectLight(N: vec3<f32>, V: vec3<f32>, L: vec3<f32>, lightCol: vec3<f32>, albedo: vec3<f32>, metallic: f32, roughness: f32, clearcoat: f32, clearRough: f32) -> vec3<f32> {
    var N_1: vec3<f32>;
    var V_1: vec3<f32>;
    var L_1: vec3<f32>;
    var lightCol_1: vec3<f32>;
    var albedo_1: vec3<f32>;
    var metallic_1: f32;
    var roughness_1: f32;
    var clearcoat_1: f32;
    var clearRough_1: f32;
    var NoL_2: f32;
    var NoV_2: f32;
    var H: vec3<f32>;
    var NoH_2: f32;
    var VoH_2: f32;
    var F0_2: vec3<f32>;
    var a_11: f32;
    var D: f32;
    var Vis: f32;
    var F: vec3<f32>;
    var kD: vec3<f32>;
    var diff: vec3<f32>;
    var spec: vec3<f32>;
    var ac: f32;
    var Dc: f32;
    var Vc: f32;
    var Fc: vec3<f32>;

    N_1 = N;
    V_1 = V;
    L_1 = L;
    lightCol_1 = lightCol;
    albedo_1 = albedo;
    metallic_1 = metallic;
    roughness_1 = roughness;
    clearcoat_1 = clearcoat;
    clearRough_1 = clearRough;
    let _e31 = N_1;
    let _e32 = L_1;
    NoL_2 = max(dot(_e31, _e32), 0f);
    let _e37 = NoL_2;
    if (_e37 <= 0f) {
        return vec3(0f);
    }
    let _e42 = N_1;
    let _e43 = V_1;
    NoV_2 = max(dot(_e42, _e43), 0.0001f);
    let _e48 = V_1;
    let _e49 = L_1;
    H = normalize((_e48 + _e49));
    let _e53 = N_1;
    let _e54 = H;
    NoH_2 = max(dot(_e53, _e54), 0f);
    let _e59 = V_1;
    let _e60 = H;
    VoH_2 = max(dot(_e59, _e60), 0f);
    let _e67 = albedo_1;
    let _e68 = metallic_1;
    F0_2 = mix(vec3(0.04f), _e67, vec3(_e68));
    let _e72 = roughness_1;
    let _e73 = roughness_1;
    a_11 = max((_e72 * _e73), 0.008f);
    let _e78 = NoH_2;
    let _e79 = a_11;
    let _e80 = D_GGX(_e78, _e79);
    D = _e80;
    let _e82 = NoV_2;
    let _e83 = NoL_2;
    let _e84 = a_11;
    let _e85 = V_SmithGGX(_e82, _e83, _e84);
    Vis = _e85;
    let _e87 = VoH_2;
    let _e88 = F0_2;
    let _e89 = F_Schlick(_e87, _e88);
    F = _e89;
    let _e92 = F;
    let _e96 = metallic_1;
    kD = ((vec3(1f) - _e92) * (1f - _e96));
    let _e100 = kD;
    let _e101 = albedo_1;
    diff = ((_e100 * _e101) / vec3(3.1415927f));
    let _e107 = D;
    let _e108 = Vis;
    let _e110 = F;
    spec = ((_e107 * _e108) * _e110);
    let _e113 = clearcoat_1;
    if (_e113 > 0.01f) {
        {
            let _e116 = clearRough_1;
            let _e117 = clearRough_1;
            ac = max((_e116 * _e117), 0.004f);
            let _e122 = NoH_2;
            let _e123 = ac;
            let _e124 = D_GGX(_e122, _e123);
            Dc = _e124;
            let _e126 = NoV_2;
            let _e127 = NoL_2;
            let _e128 = ac;
            let _e129 = V_SmithGGX(_e126, _e127, _e128);
            Vc = _e129;
            let _e131 = VoH_2;
            let _e134 = F_Schlick(_e131, vec3(0.025f));
            let _e135 = clearcoat_1;
            Fc = (_e134 * _e135);
            let _e138 = spec;
            let _e139 = spec;
            let _e141 = Fc;
            let _e145 = Dc;
            let _e146 = Vc;
            let _e148 = Fc;
            let _e151 = clearcoat_1;
            spec = mix(_e138, ((_e139 * (vec3(1f) - _e141)) + ((_e145 * _e146) * _e148)), vec3(_e151));
        }
    }
    let _e154 = diff;
    let _e155 = spec;
    let _e157 = lightCol_1;
    let _e159 = NoL_2;
    return (((_e154 + _e155) * _e157) * _e159);
}

fn acesToneMap(x: vec3<f32>) -> vec3<f32> {
    var x_1: vec3<f32>;
    var a_12: f32 = 2.51f;
    var b_9: f32 = 0.03f;
    var c_1: f32 = 2.43f;
    var d_4: f32 = 0.59f;
    var e_1: f32 = 0.14f;

    x_1 = x;
    let _e25 = x_1;
    let _e26 = a_12;
    let _e27 = x_1;
    let _e29 = b_9;
    let _e33 = x_1;
    let _e34 = c_1;
    let _e35 = x_1;
    let _e37 = d_4;
    let _e41 = e_1;
    return clamp(((_e25 * ((_e26 * _e27) + vec3(_e29))) / ((_e33 * ((_e34 * _e35) + vec3(_e37))) + vec3(_e41))), vec3(0f), vec3(1f));
}

fn shadeHero(p_20: vec3<f32>, N_2: vec3<f32>, V_2: vec3<f32>, ao: f32, lightMode_2: i32) -> vec3<f32> {
    var p_21: vec3<f32>;
    var N_3: vec3<f32>;
    var V_3: vec3<f32>;
    var ao_1: f32;
    var lightMode_3: i32;
    var openVal: f32;
    var r_6: f32;
    var rel_1: vec3<f32>;
    var reliefH: f32;
    var crestMask_1: f32;
    var ribMask_1: f32;
    var isTop: f32;
    var dHole_1: f32;
    var inCavity: f32;
    var valleyMask: f32;
    var macroNoise: f32;
    var midNoise: f32;
    var fineGrit: f32;
    var castPebble: f32;
    var streakNoise: f32;
    var wearMask: f32;
    var castIronAlbedo: vec3<f32>;
    var metallic_2: f32 = 0.52f;
    var roughness_2: f32;
    var albedo_2: vec3<f32>;
    var polishedSteel: vec3<f32>;
    var gritMask: f32;
    var gritCol: vec3<f32>;
    var rustBias: f32;
    var rustBase: f32;
    var rustZone: f32;
    var rustMask: f32;
    var deepOxide: vec3<f32> = vec3<f32>(0.24f, 0.088f, 0.036f);
    var warmFerric: vec3<f32> = vec3<f32>(0.45f, 0.185f, 0.062f);
    var ochreRust: vec3<f32> = vec3<f32>(0.54f, 0.27f, 0.095f);
    var rustCol: vec3<f32>;
    var waterPool: f32;
    var dampFilm: f32;
    var wetDarken: f32;
    var clearcoat_2: f32;
    var clearRough_2: f32;
    var e_2: f32 = 0.0025f;
    var g0_: f32;
    var gx: f32;
    var gz: f32;
    var microN: vec3<f32>;
    var bumpAmp: f32;
    var shadingN: vec3<f32>;
    var keyDir: vec3<f32>;
    var fillDir: vec3<f32>;
    var rimDir: vec3<f32>;
    var keyCol: vec3<f32>;
    var fillCol: vec3<f32>;
    var rimCol: vec3<f32>;
    var shKey: f32;
    var shRim: f32;
    var Lo: vec3<f32> = vec3(0f);
    var R: vec3<f32>;
    var NoV_3: f32;
    var F0_3: vec3<f32>;
    var F_env: vec3<f32>;
    var envSharp: vec3<f32>;
    var envBlur: vec3<f32>;
    var envSpec: vec3<f32>;
    var envDiff: vec3<f32>;
    var specAO: f32;
    var iblDiff: vec3<f32>;
    var iblSpec: vec3<f32>;
    var Fc_env: f32;
    var waterRefl: vec3<f32>;
    var col_1: vec3<f32>;
    var l: f32;

    p_21 = p_20;
    N_3 = N_2;
    V_3 = V_2;
    ao_1 = ao;
    lightMode_3 = lightMode_2;
    let _e23 = u.open;
    openVal = clamp(_e23, 0f, 1f);
    let _e28 = p_21;
    r_6 = length(_e28.xz);
    let _e32 = p_21;
    let _e34 = evalManholeRelief(_e32.xz);
    rel_1 = _e34;
    let _e36 = rel_1;
    reliefH = _e36.x;
    let _e39 = rel_1;
    crestMask_1 = _e39.y;
    let _e42 = rel_1;
    ribMask_1 = _e42.z;
    let _e47 = p_21;
    let _e52 = N_3;
    isTop = (smoothstep(0.095f, 0.135f, _e47.y) * smoothstep(0.35f, 0.8f, _e52.y));
    let _e57 = p_21;
    let _e59 = sdPickHole2D(_e57.xz);
    dHole_1 = _e59;
    let _e64 = dHole_1;
    let _e68 = p_21;
    inCavity = (smoothstep(0.015f, -0.015f, _e64) * smoothstep(0.145f, 0.11f, _e68.y));
    let _e74 = crestMask_1;
    let _e76 = isTop;
    valleyMask = ((1f - _e74) * _e76);
    let _e79 = p_21;
    let _e88 = fbm2_(((_e79.xz * 2.8f) + vec2<f32>(3.1f, -1.7f)));
    macroNoise = _e88;
    let _e90 = p_21;
    let _e99 = fbm2_(((_e90.xz * 11.5f) + vec2<f32>(-5.4f, 8.2f)));
    midNoise = _e99;
    let _e101 = p_21;
    let _e105 = fbm2_((_e101.xz * 48f));
    fineGrit = _e105;
    let _e107 = p_21;
    let _e110 = fbm3_((_e107 * 55f));
    castPebble = _e110;
    let _e112 = p_21;
    let _e116 = p_21;
    let _e121 = p_21;
    let _e126 = fbm2_(vec2<f32>(((_e112.x * 32f) + (_e116.z * 9f)), (_e121.z * 6.5f)));
    streakNoise = _e126;
    let _e128 = crestMask_1;
    let _e129 = isTop;
    let _e135 = macroNoise;
    let _e139 = openVal;
    wearMask = ((_e128 * _e129) * smoothstep(0.18f, 0.78f, ((0.58f + (0.35f * _e135)) - (0.18f * _e139))));
    let _e145 = wearMask;
    let _e146 = ribMask_1;
    let _e147 = crestMask_1;
    let _e149 = isTop;
    wearMask = clamp((_e145 + (((_e146 * _e147) * _e149) * 0.25f)), 0f, 1f);
    let _e157 = wearMask;
    let _e159 = inCavity;
    wearMask = (_e157 * (1f - _e159));
    let _e170 = castPebble;
    castIronAlbedo = mix(vec3<f32>(0.072f, 0.075f, 0.08f), vec3<f32>(0.105f, 0.108f, 0.114f), vec3(_e170));
    let _e178 = castPebble;
    roughness_2 = mix(0.58f, 0.74f, _e178);
    let _e181 = castIronAlbedo;
    albedo_2 = _e181;
    let _e191 = streakNoise;
    polishedSteel = mix(vec3<f32>(0.46f, 0.48f, 0.51f), vec3<f32>(0.66f, 0.68f, 0.71f), vec3(_e191));
    let _e195 = albedo_2;
    let _e196 = polishedSteel;
    let _e197 = wearMask;
    albedo_2 = mix(_e195, _e196, vec3(_e197));
    let _e200 = metallic_2;
    let _e202 = wearMask;
    metallic_2 = mix(_e200, 0.9f, _e202);
    let _e204 = roughness_2;
    let _e207 = streakNoise;
    let _e209 = wearMask;
    roughness_2 = mix(_e204, mix(0.2f, 0.34f, _e207), _e209);
    let _e211 = valleyMask;
    let _e214 = reliefH;
    let _e219 = midNoise;
    let _e221 = fineGrit;
    gritMask = ((_e211 * smoothstep(0.014f, 0.002f, _e214)) * smoothstep(0.28f, 0.75f, (_e219 + (0.25f * _e221))));
    let _e227 = gritMask;
    let _e228 = inCavity;
    gritMask = clamp((_e227 + (_e228 * 0.55f)), 0f, 1f);
    let _e243 = fineGrit;
    gritCol = mix(vec3<f32>(0.135f, 0.125f, 0.112f), vec3<f32>(0.21f, 0.195f, 0.172f), vec3(_e243));
    let _e247 = albedo_2;
    let _e248 = gritCol;
    let _e249 = gritMask;
    albedo_2 = mix(_e247, _e248, vec3((_e249 * 0.82f)));
    let _e254 = metallic_2;
    let _e256 = gritMask;
    metallic_2 = mix(_e254, 0.02f, (_e256 * 0.85f));
    let _e260 = roughness_2;
    let _e262 = gritMask;
    roughness_2 = mix(_e260, 0.92f, (_e262 * 0.85f));
    let _e268 = openVal;
    rustBias = mix(0.32f, 0.78f, _e268);
    let _e272 = rustBias;
    let _e277 = rustBias;
    let _e281 = midNoise;
    let _e284 = macroNoise;
    rustBase = smoothstep((0.68f - (_e272 * 0.52f)), (0.95f - (_e277 * 0.45f)), ((_e281 * 0.65f) + (_e284 * 0.45f)));
    let _e290 = valleyMask;
    let _e294 = isTop;
    let _e299 = inCavity;
    rustZone = clamp((((_e290 * 1.15f) + ((1f - _e294) * 0.55f)) + (_e299 * 0.85f)), 0f, 1f);
    let _e307 = rustBase;
    let _e308 = rustZone;
    let _e310 = openVal;
    let _e316 = wearMask;
    let _e319 = openVal;
    rustMask = clamp(((_e307 * mix(_e308, 1f, (_e310 * 0.28f))) * (1f - (_e316 * (0.92f - (0.25f * _e319))))), 0f, 1f);
    let _e344 = deepOxide;
    let _e345 = warmFerric;
    let _e348 = midNoise;
    rustCol = mix(_e344, _e345, vec3(smoothstep(0.25f, 0.72f, _e348)));
    let _e353 = rustCol;
    let _e354 = ochreRust;
    let _e357 = fineGrit;
    let _e361 = openVal;
    rustCol = mix(_e353, _e354, vec3((smoothstep(0.62f, 0.92f, _e357) * (0.4f + (0.6f * _e361)))));
    let _e367 = albedo_2;
    let _e368 = rustCol;
    let _e369 = rustMask;
    albedo_2 = mix(_e367, _e368, vec3(_e369));
    let _e372 = metallic_2;
    let _e374 = rustMask;
    metallic_2 = mix(_e372, 0.04f, _e374);
    let _e376 = roughness_2;
    let _e379 = fineGrit;
    let _e381 = rustMask;
    roughness_2 = mix(_e376, mix(0.8f, 0.93f, _e379), _e381);
    let _e383 = valleyMask;
    let _e386 = reliefH;
    let _e391 = openVal;
    let _e392 = macroNoise;
    waterPool = ((_e383 * smoothstep(0.011f, 0.001f, _e386)) * smoothstep(0.1f, 0.72f, (_e391 + ((_e392 - 0.5f) * 0.22f))));
    let _e403 = openVal;
    let _e405 = valleyMask;
    let _e409 = wearMask;
    dampFilm = (smoothstep(0.05f, 0.85f, _e403) * clamp((((_e405 * 0.95f) + ((1f - _e409) * 0.45f)) + 0.22f), 0f, 1f));
    let _e421 = dampFilm;
    let _e424 = macroNoise;
    let _e425 = openVal;
    dampFilm = (_e421 * smoothstep(0.22f, 0.78f, (_e424 + (_e425 * 0.45f))));
    let _e433 = dampFilm;
    let _e436 = waterPool;
    let _e444 = metallic_2;
    wetDarken = mix(1f, 0.46f, (clamp(((_e433 * 0.7f) + (_e436 * 0.6f)), 0f, 1f) * (1f - (_e444 * 0.75f))));
    let _e451 = albedo_2;
    let _e452 = wetDarken;
    albedo_2 = (_e451 * _e452);
    let _e454 = roughness_2;
    let _e456 = dampFilm;
    roughness_2 = mix(_e454, 0.24f, (_e456 * 0.58f));
    let _e460 = roughness_2;
    let _e462 = waterPool;
    roughness_2 = mix(_e460, 0.06f, (_e462 * 0.88f));
    let _e466 = dampFilm;
    let _e469 = waterPool;
    clearcoat_2 = clamp(((_e466 * 0.45f) + (_e469 * 0.92f)), 0f, 1f);
    let _e479 = waterPool;
    clearRough_2 = mix(0.16f, 0.035f, _e479);
    let _e484 = p_21;
    let _e488 = fbm2_((_e484.xz * 42f));
    g0_ = _e488;
    let _e490 = p_21;
    let _e492 = e_2;
    let _e498 = fbm2_(((_e490.xz + vec2<f32>(_e492, 0f)) * 42f));
    gx = _e498;
    let _e500 = p_21;
    let _e503 = e_2;
    let _e508 = fbm2_(((_e500.xz + vec2<f32>(0f, _e503)) * 42f));
    gz = _e508;
    let _e510 = g0_;
    let _e511 = gx;
    let _e514 = g0_;
    let _e515 = gz;
    microN = (vec3<f32>((_e510 - _e511), 0f, (_e514 - _e515)) * 4.5f);
    let _e523 = wearMask;
    let _e526 = waterPool;
    bumpAmp = (mix(0.085f, 0.018f, _e523) * (1f - (_e526 * 0.92f)));
    let _e532 = N_3;
    let _e533 = microN;
    let _e534 = bumpAmp;
    shadingN = normalize((_e532 + (_e533 * _e534)));
    let _e539 = shadingN;
    let _e544 = waterPool;
    shadingN = normalize(mix(_e539, vec3<f32>(0f, 1f, 0f), vec3((_e544 * 0.72f))));
    let _e556 = lightMode_3;
    if (_e556 == 1i) {
        {
            keyDir = vec3<f32>(-0.56049526f, 0.6689782f, 0.4881733f);
            fillDir = vec3<f32>(0.7526767f, 0.5218559f, 0.4014276f);
            rimDir = vec3<f32>(0.27988806f, 0.49980012f, -0.81967217f);
            keyCol = vec3(2.45f);
            fillCol = vec3(0.72f);
            rimCol = vec3(1.15f);
        }
    } else {
        let _e594 = lightMode_3;
        if (_e594 == 2i) {
            {
                keyDir = vec3<f32>(-0.8813672f, 0.2503884f, 0.40062144f);
                fillDir = vec3<f32>(0.7202882f, 0.58023214f, 0.38015208f);
                rimDir = vec3<f32>(0.35272652f, 0.35272652f, -0.8666995f);
                keyCol = vec3<f32>(3.1f, 2.92f, 2.68f);
                fillCol = vec3<f32>(0.45f, 0.48f, 0.54f);
                rimCol = vec3<f32>(0.85f, 0.9f, 0.98f);
            }
        } else {
            let _e638 = lightMode_3;
            if (_e638 == 3i) {
                {
                    keyDir = vec3<f32>(0.21994501f, 0.39990005f, -0.88977754f);
                    fillDir = vec3<f32>(-0.4801921f, 0.62024814f, 0.62024814f);
                    rimDir = vec3<f32>(-0.7816432f, 0.450948f, -0.43090588f);
                    keyCol = vec3<f32>(3.25f, 3.15f, 3f);
                    fillCol = vec3<f32>(0.68f, 0.72f, 0.78f);
                    rimCol = vec3<f32>(1.3f, 1.35f, 1.45f);
                }
            } else {
                {
                    keyDir = vec3<f32>(-0.5493502f, 0.6866877f, 0.47610345f);
                    fillDir = vec3<f32>(0.75939274f, 0.47961646f, 0.43964842f);
                    rimDir = vec3<f32>(0.28061804f, 0.46101537f, -0.8418541f);
                    keyCol = vec3<f32>(2.65f, 2.58f, 2.46f);
                    fillCol = vec3<f32>(0.68f, 0.73f, 0.8f);
                    rimCol = vec3<f32>(1.2f, 1.24f, 1.32f);
                }
            }
        }
    }
    let _e725 = p_21;
    let _e726 = N_3;
    let _e730 = keyDir;
    let _e733 = softShadow((_e725 + (_e726 * 0.014f)), _e730, 3.2f, 10f);
    shKey = _e733;
    let _e735 = p_21;
    let _e736 = N_3;
    let _e740 = rimDir;
    let _e743 = softShadow((_e735 + (_e736 * 0.014f)), _e740, 2.6f, 8f);
    shRim = _e743;
    let _e748 = Lo;
    let _e749 = shadingN;
    let _e750 = V_3;
    let _e751 = keyDir;
    let _e752 = keyCol;
    let _e753 = albedo_2;
    let _e754 = metallic_2;
    let _e755 = roughness_2;
    let _e756 = clearcoat_2;
    let _e757 = clearRough_2;
    let _e758 = evalDirectLight(_e749, _e750, _e751, _e752, _e753, _e754, _e755, _e756, _e757);
    let _e759 = shKey;
    Lo = (_e748 + (_e758 * _e759));
    let _e762 = Lo;
    let _e763 = shadingN;
    let _e764 = V_3;
    let _e765 = fillDir;
    let _e766 = fillCol;
    let _e767 = albedo_2;
    let _e768 = metallic_2;
    let _e769 = roughness_2;
    let _e770 = clearcoat_2;
    let _e771 = clearRough_2;
    let _e772 = evalDirectLight(_e763, _e764, _e765, _e766, _e767, _e768, _e769, _e770, _e771);
    let _e775 = ao_1;
    Lo = (_e762 + (_e772 * (0.45f + (0.55f * _e775))));
    let _e780 = Lo;
    let _e781 = shadingN;
    let _e782 = V_3;
    let _e783 = rimDir;
    let _e784 = rimCol;
    let _e785 = albedo_2;
    let _e786 = metallic_2;
    let _e787 = roughness_2;
    let _e788 = clearcoat_2;
    let _e789 = clearRough_2;
    let _e790 = evalDirectLight(_e781, _e782, _e783, _e784, _e785, _e786, _e787, _e788, _e789);
    let _e791 = shRim;
    Lo = (_e780 + (_e790 * _e791));
    let _e794 = V_3;
    let _e796 = shadingN;
    R = reflect(-(_e794), _e796);
    let _e799 = shadingN;
    let _e800 = V_3;
    NoV_3 = max(dot(_e799, _e800), 0.001f);
    let _e807 = albedo_2;
    let _e808 = metallic_2;
    F0_3 = mix(vec3(0.04f), _e807, vec3(_e808));
    let _e812 = F0_3;
    let _e814 = roughness_2;
    let _e817 = F0_3;
    let _e819 = F0_3;
    let _e822 = NoV_3;
    F_env = (_e812 + ((max(vec3((1f - _e814)), _e817) - _e819) * pow((1f - _e822), 5f)));
    let _e829 = R;
    let _e830 = lightMode_3;
    let _e831 = sampleStudioEnv(_e829, _e830);
    envSharp = _e831;
    let _e833 = R;
    let _e834 = shadingN;
    let _e839 = lightMode_3;
    let _e840 = sampleStudioEnv(normalize(mix(_e833, _e834, vec3(0.65f))), _e839);
    envBlur = _e840;
    let _e842 = envSharp;
    let _e843 = envBlur;
    let _e846 = roughness_2;
    envSpec = mix(_e842, _e843, vec3(smoothstep(0.05f, 0.75f, _e846)));
    let _e851 = shadingN;
    let _e852 = lightMode_3;
    let _e853 = sampleStudioEnv(_e851, _e852);
    envDiff = _e853;
    let _e855 = NoV_3;
    let _e856 = ao_1;
    let _e860 = roughness_2;
    let _e868 = ao_1;
    specAO = clamp(((pow((_e855 + _e856), exp2(((-16f * _e860) - 1f))) - 1f) + _e868), 0.05f, 1f);
    let _e875 = F_env;
    let _e879 = metallic_2;
    let _e882 = albedo_2;
    let _e884 = envDiff;
    let _e888 = ao_1;
    iblDiff = ((((((vec3(1f) - _e875) * (1f - _e879)) * _e882) * _e884) * 0.85f) * _e888);
    let _e891 = F_env;
    let _e892 = envSpec;
    let _e896 = roughness_2;
    let _e900 = specAO;
    iblSpec = (((_e891 * _e892) * (1f - (0.55f * _e896))) * _e900);
    let _e903 = clearcoat_2;
    if (_e903 > 0.01f) {
        {
            let _e909 = NoV_3;
            Fc_env = (0.025f + (0.975f * pow((1f - _e909), 5f)));
            let _e916 = envSharp;
            let _e917 = envBlur;
            let _e918 = clearRough_2;
            waterRefl = mix(_e916, _e917, vec3((_e918 * 2f)));
            let _e924 = iblSpec;
            let _e925 = waterRefl;
            let _e926 = Fc_env;
            let _e928 = clearcoat_2;
            let _e932 = specAO;
            iblSpec = (_e924 + ((((_e925 * _e926) * _e928) * 1.15f) * _e932));
        }
    }
    let _e935 = Lo;
    let _e936 = iblDiff;
    let _e938 = iblSpec;
    col_1 = ((_e935 + _e936) + _e938);
    let _e941 = col_1;
    let _e944 = inCavity;
    let _e947 = p_21;
    col_1 = (_e941 * mix(1f, 0.28f, (_e944 * smoothstep(0.125f, 0.07f, _e947.y))));
    let _e953 = lightMode_3;
    if (_e953 == 1i) {
        {
            let _e956 = col_1;
            l = dot(_e956, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
            let _e963 = l;
            col_1 = vec3(_e963);
        }
    }
    let _e965 = col_1;
    return _e965;
}

fn shadeBench(p_22: vec3<f32>, N_4: vec3<f32>, V_4: vec3<f32>, ao_2: f32, lightMode_4: i32) -> vec3<f32> {
    var p_23: vec3<f32>;
    var N_5: vec3<f32>;
    var V_5: vec3<f32>;
    var ao_3: f32;
    var lightMode_5: i32;
    var n1_: f32;
    var n2_: f32;
    var local_2: vec3<f32>;
    var benchBase: vec3<f32>;
    var albedo_3: vec3<f32>;
    var roughness_3: f32;
    var keyDir_1: vec3<f32>;
    var fillDir_1: vec3<f32>;
    var rimDir_1: vec3<f32>;
    var keyCol_1: vec3<f32>;
    var fillCol_1: vec3<f32>;
    var rimCol_1: vec3<f32>;
    var shKey_1: f32;
    var shRim_1: f32;
    var Lo_1: vec3<f32> = vec3(0f);
    var r_7: f32;
    var contactDark: f32;
    var groundedAO: f32;
    var envDiff_1: vec3<f32>;
    var R_1: vec3<f32>;
    var NoV_4: f32;
    var fres: f32;
    var envSpec_1: vec3<f32>;
    var col_2: vec3<f32>;
    var distFade: f32;
    var bgCol: vec3<f32>;
    var l_1: f32;

    p_23 = p_22;
    N_5 = N_4;
    V_5 = V_4;
    ao_3 = ao_2;
    lightMode_5 = lightMode_4;
    let _e23 = p_23;
    let _e27 = fbm2_((_e23.xz * 2.2f));
    n1_ = _e27;
    let _e29 = p_23;
    let _e33 = fbm2_((_e29.xz * 18f));
    n2_ = _e33;
    let _e35 = lightMode_5;
    if (_e35 == 1i) {
        local_2 = vec3(0.32f);
    } else {
        local_2 = vec3<f32>(0.33f, 0.325f, 0.315f);
    }
    let _e45 = local_2;
    benchBase = _e45;
    let _e47 = benchBase;
    let _e50 = n1_;
    let _e54 = n2_;
    albedo_3 = (_e47 * ((0.93f + (0.11f * _e50)) + (0.04f * (_e54 - 0.5f))));
    let _e63 = n2_;
    roughness_3 = mix(0.74f, 0.86f, _e63);
    let _e72 = lightMode_5;
    if (_e72 == 1i) {
        {
            keyDir_1 = vec3<f32>(-0.56049526f, 0.6689782f, 0.4881733f);
            fillDir_1 = vec3<f32>(0.7526767f, 0.5218559f, 0.4014276f);
            rimDir_1 = vec3<f32>(0.27988806f, 0.49980012f, -0.81967217f);
            keyCol_1 = vec3(2.2f);
            fillCol_1 = vec3(0.65f);
            rimCol_1 = vec3(0.95f);
        }
    } else {
        let _e110 = lightMode_5;
        if (_e110 == 2i) {
            {
                keyDir_1 = vec3<f32>(-0.8813672f, 0.2503884f, 0.40062144f);
                fillDir_1 = vec3<f32>(0.7202882f, 0.58023214f, 0.38015208f);
                rimDir_1 = vec3<f32>(0.35272652f, 0.35272652f, -0.8666995f);
                keyCol_1 = vec3<f32>(2.75f, 2.6f, 2.4f);
                fillCol_1 = vec3<f32>(0.42f, 0.45f, 0.5f);
                rimCol_1 = vec3<f32>(0.75f, 0.8f, 0.88f);
            }
        } else {
            let _e154 = lightMode_5;
            if (_e154 == 3i) {
                {
                    keyDir_1 = vec3<f32>(0.21994501f, 0.39990005f, -0.88977754f);
                    fillDir_1 = vec3<f32>(-0.4801921f, 0.62024814f, 0.62024814f);
                    rimDir_1 = vec3<f32>(-0.7816432f, 0.450948f, -0.43090588f);
                    keyCol_1 = vec3<f32>(2.8f, 2.72f, 2.62f);
                    fillCol_1 = vec3<f32>(0.6f, 0.64f, 0.7f);
                    rimCol_1 = vec3<f32>(1.1f, 1.15f, 1.22f);
                }
            } else {
                {
                    keyDir_1 = vec3<f32>(-0.5493502f, 0.6866877f, 0.47610345f);
                    fillDir_1 = vec3<f32>(0.75939274f, 0.47961646f, 0.43964842f);
                    rimDir_1 = vec3<f32>(0.28061804f, 0.46101537f, -0.8418541f);
                    keyCol_1 = vec3<f32>(2.35f, 2.28f, 2.18f);
                    fillCol_1 = vec3<f32>(0.62f, 0.66f, 0.72f);
                    rimCol_1 = vec3<f32>(1f, 1.04f, 1.1f);
                }
            }
        }
    }
    let _e241 = p_23;
    let _e242 = N_5;
    let _e246 = keyDir_1;
    let _e249 = softShadow((_e241 + (_e242 * 0.014f)), _e246, 4.5f, 10f);
    shKey_1 = _e249;
    let _e251 = p_23;
    let _e252 = N_5;
    let _e256 = rimDir_1;
    let _e259 = softShadow((_e251 + (_e252 * 0.014f)), _e256, 4.5f, 8f);
    shRim_1 = _e259;
    let _e264 = Lo_1;
    let _e265 = N_5;
    let _e266 = V_5;
    let _e267 = keyDir_1;
    let _e268 = keyCol_1;
    let _e269 = albedo_3;
    let _e271 = roughness_3;
    let _e274 = evalDirectLight(_e265, _e266, _e267, _e268, _e269, 0f, _e271, 0f, 0.5f);
    let _e275 = shKey_1;
    Lo_1 = (_e264 + (_e274 * _e275));
    let _e278 = Lo_1;
    let _e279 = N_5;
    let _e280 = V_5;
    let _e281 = fillDir_1;
    let _e282 = fillCol_1;
    let _e283 = albedo_3;
    let _e285 = roughness_3;
    let _e288 = evalDirectLight(_e279, _e280, _e281, _e282, _e283, 0f, _e285, 0f, 0.5f);
    let _e291 = ao_3;
    Lo_1 = (_e278 + (_e288 * (0.45f + (0.55f * _e291))));
    let _e296 = Lo_1;
    let _e297 = N_5;
    let _e298 = V_5;
    let _e299 = rimDir_1;
    let _e300 = rimCol_1;
    let _e301 = albedo_3;
    let _e303 = roughness_3;
    let _e306 = evalDirectLight(_e297, _e298, _e299, _e300, _e301, 0f, _e303, 0f, 0.5f);
    let _e307 = shRim_1;
    Lo_1 = (_e296 + (_e306 * _e307));
    let _e310 = p_23;
    r_7 = length(_e310.xz);
    let _e316 = r_7;
    contactDark = smoothstep(0.98f, 1.2f, _e316);
    let _e321 = contactDark;
    let _e323 = ao_3;
    groundedAO = (mix(0.26f, 1f, _e321) * _e323);
    let _e326 = N_5;
    let _e327 = lightMode_5;
    let _e328 = sampleStudioEnv(_e326, _e327);
    envDiff_1 = _e328;
    let _e330 = V_5;
    let _e332 = N_5;
    R_1 = reflect(-(_e330), _e332);
    let _e335 = N_5;
    let _e336 = V_5;
    NoV_4 = max(dot(_e335, _e336), 0.001f);
    let _e344 = NoV_4;
    fres = (0.03f + (0.14f * pow((1f - _e344), 5f)));
    let _e351 = R_1;
    let _e352 = N_5;
    let _e357 = lightMode_5;
    let _e358 = sampleStudioEnv(normalize(mix(_e351, _e352, vec3(0.55f))), _e357);
    let _e359 = fres;
    envSpec_1 = ((_e358 * _e359) * 0.45f);
    let _e364 = Lo_1;
    let _e365 = albedo_3;
    let _e366 = envDiff_1;
    let _e370 = groundedAO;
    let _e373 = envSpec_1;
    let _e374 = groundedAO;
    col_2 = ((_e364 + (((_e365 * _e366) * 0.75f) * _e370)) + (_e373 * _e374));
    let _e380 = p_23;
    distFade = smoothstep(2.6f, 8.5f, length(_e380.xz));
    let _e385 = p_23;
    let _e388 = p_23;
    let _e392 = lightMode_5;
    let _e393 = sampleStudioEnv(normalize(vec3<f32>(_e385.x, 0.18f, _e388.z)), _e392);
    bgCol = (_e393 * 0.92f);
    let _e397 = col_2;
    let _e398 = bgCol;
    let _e399 = distFade;
    col_2 = mix(_e397, _e398, vec3(_e399));
    let _e402 = lightMode_5;
    if (_e402 == 1i) {
        {
            let _e405 = col_2;
            l_1 = dot(_e405, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
            let _e412 = l_1;
            col_2 = vec3(_e412);
        }
    }
    let _e414 = col_2;
    return _e414;
}

fn main_1() {
    var uv: vec2<f32>;
    var orbit: f32;
    var rotY: mat2x2<f32>;
    var ro_2: vec3<f32>;
    var ta: vec3<f32>;
    var focal: f32;
    var fw: vec3<f32>;
    var ri: vec3<f32>;
    var up: vec3<f32>;
    var rd_4: vec3<f32>;
    var t_1: f32 = 0f;
    var tMax_2: f32 = 14f;
    var hit: bool = false;
    var i_5: i32 = 0i;
    var p_24: vec3<f32>;
    var d_5: f32;
    var col_3: vec3<f32>;
    var p_25: vec3<f32>;
    var dHero_1: f32;
    var isBench: bool;
    var local_3: vec3<f32>;
    var N_6: vec3<f32>;
    var V_6: vec3<f32>;
    var ao_4: f32;
    var vig: f32;

    let _e14 = gl_FragCoord_1;
    let _e17 = u.res;
    let _e20 = u.res;
    uv = ((_e14.xy - (0.5f * _e17)) / vec2(_e20.y));
    let _e25 = u.time;
    orbit = (_e25 * 0.12f);
    let _e29 = orbit;
    let _e31 = orbit;
    let _e34 = orbit;
    let _e36 = orbit;
    rotY = mat2x2<f32>(vec2<f32>(cos(_e29), -(sin(_e31))), vec2<f32>(sin(_e34), cos(_e36)));
    let _e45 = u.cam_mode;
    if (_e45 == 1i) {
        {
            ro_2 = vec3<f32>(0.64f, 0.76f, 0.94f);
            ta = vec3<f32>(0.56f, 0.11f, 0.04f);
            focal = 2.35f;
        }
    } else {
        {
            ro_2 = vec3<f32>(-0.18f, 1.72f, 2.28f);
            ta = vec3<f32>(0f, 0.05f, 0.02f);
            focal = 1.95f;
        }
    }
    let _e67 = ro_2;
    let _e69 = rotY;
    let _e70 = ro_2;
    let _e72 = (_e69 * _e70.xz);
    ro_2.x = _e72.x;
    ro_2.z = _e72.y;
    let _e77 = ta;
    let _e79 = rotY;
    let _e80 = ta;
    let _e82 = (_e79 * _e80.xz);
    ta.x = _e82.x;
    ta.z = _e82.y;
    let _e87 = ta;
    let _e88 = ro_2;
    fw = normalize((_e87 - _e88));
    let _e92 = fw;
    ri = normalize(cross(_e92, vec3<f32>(0f, 1f, 0f)));
    let _e100 = ri;
    let _e101 = fw;
    up = cross(_e100, _e101);
    let _e104 = uv;
    let _e106 = ri;
    let _e108 = uv;
    let _e110 = up;
    let _e113 = focal;
    let _e114 = fw;
    rd_4 = normalize((((_e104.x * _e106) + (_e108.y * _e110)) + (_e113 * _e114)));
    loop {
        let _e127 = i_5;
        if !((_e127 < 140i)) {
            break;
        }
        {
            let _e134 = ro_2;
            let _e135 = rd_4;
            let _e136 = t_1;
            p_24 = (_e134 + (_e135 * _e136));
            let _e140 = p_24;
            let _e141 = mapScene(_e140);
            d_5 = _e141;
            let _e143 = d_5;
            if (_e143 < 0.0006f) {
                {
                    hit = true;
                    break;
                }
            }
            let _e147 = t_1;
            let _e148 = d_5;
            t_1 = (_e147 + _e148);
            let _e150 = t_1;
            let _e151 = tMax_2;
            if (_e150 > _e151) {
                break;
            }
        }
        continuing {
            let _e131 = i_5;
            i_5 = (_e131 + 1i);
        }
    }
    let _e154 = hit;
    if _e154 {
        {
            let _e155 = ro_2;
            let _e156 = rd_4;
            let _e157 = t_1;
            p_25 = (_e155 + (_e156 * _e157));
            let _e161 = p_25;
            let _e162 = mapHero(_e161);
            dHero_1 = _e162;
            let _e164 = p_25;
            let _e166 = dHero_1;
            isBench = (_e164.y <= (_e166 + 0.001f));
            let _e171 = isBench;
            if _e171 {
                local_3 = vec3<f32>(0f, 1f, 0f);
            } else {
                let _e176 = p_25;
                let _e177 = calcNormal(_e176);
                local_3 = _e177;
            }
            let _e179 = local_3;
            N_6 = _e179;
            let _e181 = rd_4;
            V_6 = -(_e181);
            let _e184 = p_25;
            let _e185 = N_6;
            let _e186 = calcAO(_e184, _e185);
            ao_4 = _e186;
            let _e188 = isBench;
            if _e188 {
                {
                    let _e189 = p_25;
                    let _e190 = N_6;
                    let _e191 = V_6;
                    let _e192 = ao_4;
                    let _e193 = u.light_mode;
                    let _e194 = shadeBench(_e189, _e190, _e191, _e192, _e193);
                    col_3 = _e194;
                }
            } else {
                {
                    let _e195 = p_25;
                    let _e196 = N_6;
                    let _e197 = V_6;
                    let _e198 = ao_4;
                    let _e199 = u.light_mode;
                    let _e200 = shadeHero(_e195, _e196, _e197, _e198, _e199);
                    col_3 = _e200;
                }
            }
        }
    } else {
        {
            let _e201 = rd_4;
            let _e202 = u.light_mode;
            let _e203 = sampleStudioEnv(_e201, _e202);
            col_3 = (_e203 * 0.92f);
        }
    }
    let _e206 = col_3;
    col_3 = (_e206 * 1.05f);
    let _e209 = col_3;
    let _e210 = acesToneMap(_e209);
    col_3 = _e210;
    let _e213 = uv;
    let _e214 = uv;
    vig = (1f - (0.1f * dot(_e213, _e214)));
    let _e219 = col_3;
    let _e220 = vig;
    col_3 = (_e219 * _e220);
    let _e222 = col_3;
    col_3 = pow(max(_e222, vec3(0f)), vec3(0.45454544f));
    let _e231 = col_3;
    fragColor = vec4<f32>(_e231.x, _e231.y, _e231.z, 1f);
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
