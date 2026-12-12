// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Ported from fungi_marine/lib/02_turkey_tail_bracket_fungi.glsl to WGSL for tools/wgsl.
// The five standard uniforms are supplied by the harness; the study's uniforms
// are all core (uResolution, uTime, uOpen, uLightMode, uCamMode).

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

fn glslRefract(i: vec3f, n: vec3f, eta: f32) -> vec3f {
    let d = dot(n, i);
    let k = 1.0 - eta * eta * (1.0 - d * d);
    if (k < 0.0) { return vec3f(0.0); }
    return eta * i - (eta * d + sqrt(k)) * n;
}

const PI: f32 = 3.14159265359;
const TAU: f32 = 6.28318530718;

const MAT_BENCH: i32 = 0;
const MAT_BARK: i32 = 1;
const MAT_WOOD: i32 = 2;
const MAT_MOSS: i32 = 3;
const MAT_FUNGI: i32 = 4;

fn rot2(a: f32) -> mat2x2f {
    var c: f32 = cos(a);
    var s: f32 = sin(a);
    return mat2x2f(c, -s, s, c);
}

fn hash12(p: vec2f) -> f32 {
    var p3: vec3f = fract(vec3f(p.xyx) * 0.1031);
    p3 += dot(p3, p3.yzx + 33.33);
    return fract((p3.x + p3.y) * p3.z);
}

fn hash13(p3_in: vec3f) -> f32 {
    var p3 = p3_in;
    p3 = fract(p3 * 0.1031);
    p3 += dot(p3, p3.zyx + 31.32);
    return fract((p3.x + p3.y) * p3.z);
}

fn hash22(p: vec2f) -> vec2f {
    var p3: vec3f = fract(vec3f(p.xyx) * vec3f(0.1031, 0.1030, 0.0973));
    p3 += dot(p3, p3.yzx + 33.33);
    return fract((p3.xx + p3.yz) * p3.zy);
}

fn noise2(p: vec2f) -> f32 {
    var i: vec2f = floor(p);
    var f: vec2f = fract(p);
    var uu: vec2f = f * f * (3.0 - 2.0 * f);
    return mix(
        mix(hash12(i + vec2f(0.0, 0.0)), hash12(i + vec2f(1.0, 0.0)), uu.x),
        mix(hash12(i + vec2f(0.0, 1.0)), hash12(i + vec2f(1.0, 1.0)), uu.x),
        uu.y
    );
}

fn noise3(p: vec3f) -> f32 {
    var i: vec3f = floor(p);
    var f: vec3f = fract(p);
    var uu: vec3f = f * f * (3.0 - 2.0 * f);
    var n000: f32 = hash13(i + vec3f(0.0, 0.0, 0.0));
    var n100: f32 = hash13(i + vec3f(1.0, 0.0, 0.0));
    var n010: f32 = hash13(i + vec3f(0.0, 1.0, 0.0));
    var n110: f32 = hash13(i + vec3f(1.0, 1.0, 0.0));
    var n001: f32 = hash13(i + vec3f(0.0, 0.0, 1.0));
    var n101: f32 = hash13(i + vec3f(1.0, 0.0, 1.0));
    var n011: f32 = hash13(i + vec3f(0.0, 1.0, 1.0));
    var n111: f32 = hash13(i + vec3f(1.0, 1.0, 1.0));
    return mix(
        mix(mix(n000, n100, uu.x), mix(n010, n110, uu.x), uu.y),
        mix(mix(n001, n101, uu.x), mix(n011, n111, uu.x), uu.y),
        uu.z
    );
}

fn fbm2(p_in: vec2f) -> f32 {
    var p = p_in;
    var v: f32 = 0.0;
    var a: f32 = 0.5;
    var m: mat2x2f = mat2x2f(0.80, 0.60, -0.60, 0.80);
    for (var i: i32 = 0; i < 4; i = i + 1) {
        v += a * noise2(p);
        p = m * p * 2.03 + 13.7;
        a *= 0.5;
    }
    return v;
}

fn fbm3(p_in: vec3f) -> f32 {
    var p = p_in;
    var v: f32 = 0.0;
    var a: f32 = 0.5;
    for (var i: i32 = 0; i < 4; i = i + 1) {
        v += a * noise3(p);
        p = p * 2.04 + vec3f(7.1, 13.3, 5.7);
        a *= 0.5;
    }
    return v;
}


fn voronoiPores(x: vec2f) -> vec2f {
    var n: vec2f = floor(x);
    var f: vec2f = fract(x);
    var d1: f32 = 8.0;
    var d2: f32 = 8.0;
    for (var j: i32 = -1; j <= 1; j = j + 1) {
        for (var i: i32 = -1; i <= 1; i = i + 1) {
            var g: vec2f = vec2f(f32(i), f32(j));
            var o: vec2f = hash22(n + g);
            o = 0.18 + 0.64 * o;
            var r: vec2f = g + o - f;
            var d: f32 = dot(r, r);
            if (d < d1) {
                d2 = d1;
                d1 = d;
            } else if (d < d2) {
                d2 = d;
            }
        }
    }
    return vec2f(sqrt(d1), sqrt(d2) - sqrt(d1));
}

fn smin(a: f32, b: f32, k: f32) -> f32 {
    var h: f32 = max(k - abs(a - b), 0.0) / k;
    return min(a, b) - h * h * k * 0.25;
}

fn smax(a: f32, b: f32, k: f32) -> f32 {
    return -smin(-a, -b, k);
}






fn toLogSpace(p: vec3f) -> vec3f {
    var q: vec3f = p - vec3f(-0.08, 0.34, -0.18);
    q = vec3f((rot2(-0.24) * q.xz).x, q.y, (rot2(-0.24) * q.xz).y);
    q = vec3f((rot2(0.07) * q.xy).x, (rot2(0.07) * q.xy).y, q.z);
    return q;
}


fn sdBarkLog(p: vec3f, woodEndMask: ptr<function, f32>) -> f32 {
    var q: vec3f = toLogSpace(p);

    
    
    var lenX: f32 = 0.58;
    var radYZ: f32 = 0.36;

    
    var swell: f32 = 1.0 + 0.08 * sin(q.x * 3.8 + 0.5) + 0.05 * cos(q.x * 7.2);
    var yz: vec2f = q.yz / vec2f(0.95, 1.08);
    var ang: f32 = atan2(yz.y, yz.x);

    
    var furrow: f32 = sin(ang * 14.0 + 1.8 * noise2(vec2f(q.x * 3.2, ang * 2.0))) * 0.5 + 0.5;
    var barkNoise: f32 = fbm2(vec2f(q.x * 4.5, ang * 3.5));
    var barkDisp: f32 = (furrow * 0.018 + (barkNoise - 0.5) * 0.026);

    var dCyl: f32 = length(yz) - radYZ * swell + barkDisp;

    
    var endLeft: f32 = -q.x - lenX - 0.04 * sin(q.y * 5.0 + q.z * 4.0);
    var endRight: f32 = q.x - lenX + 0.03 * cos(q.y * 6.0 - q.z * 3.5);
    var dEnds: f32 = max(endLeft, endRight);

    
    var dBack: f32 = -q.z - 0.28 + 0.02 * sin(q.x * 5.0);

    
    var dBottom: f32 = -p.y + 0.002;

    var dLog: f32 = smax(dCyl, dEnds, 0.035);
    dLog = smax(dLog, dBack, 0.04);
    dLog = smax(dLog, dBottom, 0.028);

    
    (*woodEndMask) = smoothstep(-0.028, 0.008, dEnds - dCyl);
    return dLog * 0.85;
}


fn sdMoss(p: vec3f) -> f32 {
    var q: vec3f = toLogSpace(p);

    
    var m1: f32 = length((q - vec3f(-0.34, 0.30, 0.14)) / vec3f(1.25, 0.58, 1.05)) - 0.155;
    var m2: f32 = length((q - vec3f(-0.14, 0.34, 0.04)) / vec3f(1.35, 0.52, 0.95)) - 0.135;
    var m3: f32 = length((q - vec3f( 0.28, 0.31, 0.08)) / vec3f(1.15, 0.55, 0.90)) - 0.125;
    var m4: f32 = length((q - vec3f(-0.42, 0.14, 0.26)) / vec3f(0.95, 0.72, 0.85)) - 0.115;

    var d: f32 = smin(m1, m2, 0.08);
    d = smin(d, m3, 0.07);
    d = smin(d, m4, 0.06);

    
    var tuft: f32 = fbm3(p * 18.0) * 0.022 + noise3(p * 42.0) * 0.008;
    d -= tuft;

    
    d = smax(d, -p.y + 0.015, 0.02);
    return d * 0.78;
}




fn sdTurkeyShelf(p: vec3f, rad: f32, thick: f32, ruffleAmp: f32, ruffleFreq: f32, phase: f32, cup: f32, uvInfo: ptr<function, vec3f>) -> f32 {
    var q2: vec2f = p.xz;
    var r: f32 = length(q2);
    var ang: f32 = atan2(q2.x, max(q2.y, 0.0001));

    
    var lobeMod: f32 = 1.0 + 0.055 * sin(ang * 5.0 + phase) + 0.028 * cos(ang * 9.0 - phase * 1.3);
    var effRad: f32 = rad * lobeMod;
    var rn: f32 = clamp(r / max(effRad, 0.001), 0.0, 1.35);

    
    var dOuter: f32 = length(q2 - vec2f(0.0, 0.20 * rad)) - rad * (0.80 * lobeMod);
    var dBack: f32 = (-q2.y + 0.34 * abs(q2.x) - 0.055 * rad) * 0.946;
    var d2D: f32 = smax(dOuter, dBack, 0.055 * rad);

    
    var rn2: f32 = min(rn, 1.15);
    var ruffle: f32 = ruffleAmp * (rn2 * rn2) * (
        sin(ang * ruffleFreq + phase) +
        0.46 * sin(ang * (ruffleFreq * 1.72) - phase * 1.35)
    );
    var arch: f32 = cup * rn2 * (1.0 - 0.38 * rn2);

    
    var growthStep: f32 = 0.0038 * sin(rn2 * 32.0 + phase * 0.5) * smoothstep(0.18, 0.88, rn2);

    var yMid: f32 = p.y - ruffle - arch;
    var halfThick: f32 = mix(thick * 1.55, thick * 0.42, smoothstep(0.0, 0.94, rn2));

    
    var topRidge: f32 = growthStep * smoothstep(-0.004, 0.008, yMid);
    var yRel: f32 = yMid - topRidge * 0.5;

    var w: vec2f = vec2f(d2D, abs(yRel) - halfThick);
    var d3D: f32 = (min(max(w.x, w.y), 0.0) + length(max(w, vec2f(0.0)))) - 0.0045;

    (*uvInfo) = vec3f(clamp(rn, 0.0, 1.0), ang, yMid);
    return d3D * 0.68;
}


fn addShelf(dAll: ptr<function, f32>, bestUV: ptr<function, vec3f>, bestId: ptr<function, f32>, p: vec3f, pos: vec3f, yaw: f32, pitch: f32, roll: f32, rad: f32, thick: f32, ruffleAmp: f32, ruffleFreq: f32, phase: f32, cup: f32, id: f32) {
    var q: vec3f = p - pos;
    q = vec3f((rot2(yaw) * q.xz).x, q.y, (rot2(yaw) * q.xz).y);
    q = vec3f(q.x, (rot2(pitch) * q.yz).x, (rot2(pitch) * q.yz).y);
    q = vec3f((rot2(roll) * q.xy).x, (rot2(roll) * q.xy).y, q.z);

    var uv: vec3f;
    var d: f32 = sdTurkeyShelf(q, rad, thick, ruffleAmp, ruffleFreq, phase, cup, &uv);

    if (d < (*dAll)) {
        (*bestUV) = uv;
        (*bestId) = id;
    }
    (*dAll) = smin((*dAll), d, 0.012);
}


fn sdFungiRosette(p: vec3f, fungiUV: ptr<function, vec3f>, shelfId: ptr<function, f32>) -> f32 {
    var d: f32 = 1e5;
    (*fungiUV) = vec3f(0.0);
    (*shelfId) = 0.0;

    
    var openEase: f32 = smoothstep(0.0, 1.0, clamp(u.open, 0.0, 1.0));
    openEase = openEase * openEase * (3.0 - 2.0 * openEase);
    
    var heroTilt: f32 = -openEase * 1.38;

    
    addShelf(&d, fungiUV, shelfId, p, vec3f(0.02, 0.56, 0.04), 0.04, 0.08 + heroTilt, -0.04, 0.34, 0.015, 0.030, 5.2, 0.4, 0.045, 1.0);

    
    addShelf(&d, fungiUV, shelfId, p, vec3f(-0.22, 0.52, 0.07), 0.46, 0.14 - openEase * 0.22, 0.10, 0.27, 0.014, 0.026, 5.8, 1.9, 0.038, 2.0);

    
    addShelf(&d, fungiUV, shelfId, p, vec3f(0.24, 0.50, 0.01), -0.44, 0.12, -0.08, 0.26, 0.014, 0.025, 5.4, 3.2, 0.036, 3.0);

    
    addShelf(&d, fungiUV, shelfId, p, vec3f(0.06, 0.43, 0.11), -0.12, 0.15, 0.05, 0.33, 0.015, 0.032, 6.0, 4.7, 0.040, 4.0);

    
    addShelf(&d, fungiUV, shelfId, p, vec3f(-0.18, 0.39, 0.14), 0.32, 0.18, 0.08, 0.29, 0.014, 0.028, 5.5, 0.9, 0.032, 5.0);

    
    addShelf(&d, fungiUV, shelfId, p, vec3f(-0.37, 0.34, 0.16), 0.72, 0.20, 0.12, 0.21, 0.012, 0.022, 6.4, 2.5, 0.028, 6.0);

    
    addShelf(&d, fungiUV, shelfId, p, vec3f(0.29, 0.36, 0.05), -0.58, 0.17, -0.10, 0.25, 0.013, 0.024, 5.9, 5.4, 0.030, 7.0);

    
    addShelf(&d, fungiUV, shelfId, p, vec3f(-0.04, 0.28, 0.16), 0.10, 0.21, -0.04, 0.31, 0.014, 0.030, 6.2, 1.5, 0.028, 8.0);

    
    addShelf(&d, fungiUV, shelfId, p, vec3f(0.20, 0.24, 0.11), -0.38, 0.22, -0.06, 0.26, 0.013, 0.025, 5.6, 3.8, 0.025, 9.0);

    
    addShelf(&d, fungiUV, shelfId, p, vec3f(-0.24, 0.21, 0.18), 0.48, 0.24, 0.09, 0.23, 0.012, 0.022, 6.5, 6.0, 0.022, 10.0);

    
    addShelf(&d, fungiUV, shelfId, p, vec3f(0.05, 0.14, 0.17), -0.08, 0.24, 0.02, 0.20, 0.012, 0.019, 5.0, 2.2, 0.018, 11.0);

    
    addShelf(&d, fungiUV, shelfId, p, vec3f(-0.06, 0.65, -0.03), 0.22, 0.06, 0.06, 0.19, 0.012, 0.018, 5.3, 4.1, 0.035, 12.0);

    return d;
}




struct HitInfo {
    d: f32,
    mat: i32,
    uv: vec3f,
    id: f32,
    aux: f32,
};

fn mapHeroDetail(p: vec3f) -> HitInfo {
    var h: HitInfo;
    var woodEnd: f32 = 0.0;
    var dLog: f32 = sdBarkLog(p, &woodEnd);
    var dMoss: f32 = sdMoss(p);
    var fUV: vec3f;
    var fId: f32;
    var dFungi: f32 = sdFungiRosette(p, &fUV, &fId);

    
    var dBase: f32 = smin(dLog, dMoss, 0.018);
    var baseMat: i32 = select((select(MAT_BARK, MAT_WOOD, woodEnd > 0.5)), MAT_MOSS, (dMoss < dLog + 0.004));

    
    var dHero: f32 = smin(dBase, dFungi, 0.009);
    if (dFungi < dBase + 0.003) {
        h.mat = MAT_FUNGI;
        h.uv  = fUV;
        h.id  = fId;
        h.aux = woodEnd;
    } else {
        h.mat = baseMat;
        h.uv  = toLogSpace(p);
        h.id  = 0.0;
        h.aux = woodEnd;
    }
    h.d = dHero;
    return h;
}

fn mapHero(p: vec3f) -> f32 {
    var woodEnd: f32 = 0.0;
    var dLog: f32 = sdBarkLog(p, &woodEnd);
    var dMoss: f32 = sdMoss(p);
    var fUV: vec3f;
    var fId: f32;
    var dFungi: f32 = sdFungiRosette(p, &fUV, &fId);
    var dBase: f32 = smin(dLog, dMoss, 0.018);
    return smin(dBase, dFungi, 0.009);
}

fn mapScene(p: vec3f) -> f32 {
    return min(p.y, mapHero(p));
}


fn calcNormal(p: vec3f) -> vec3f {
    const k: vec2f = vec2f(1.0, -1.0);
    const e: f32 = 0.0012;
    return normalize(
        k.xyy * mapScene(p + k.xyy * e) +
        k.yyx * mapScene(p + k.yyx * e) +
        k.yxy * mapScene(p + k.yxy * e) +
        k.xxx * mapScene(p + k.xxx * e)
    );
}


fn calcSoftShadow(ro: vec3f, rd: vec3f, tMax: f32, k: f32) -> f32 {
    var res: f32 = 1.0;
    var t: f32 = 0.025;
    for (var i: i32 = 0; i < 48; i = i + 1) {
        var h: f32 = mapHero(ro + rd * t);
        if (h < 0.0008) { return 0.0; }
        res = min(res, k * h / t);
        t += max(h, 0.015);
        if (t > tMax) { break; }
    }
    return clamp(res, 0.0, 1.0);
}


fn calcAO(p: vec3f, n: vec3f) -> f32 {
    var occ: f32 = 0.0;
    var sca: f32 = 1.0;
    for (var i: i32 = 0; i < 5; i = i + 1) {
        var h: f32 = 0.018 + 0.055 * f32(i);
        var d: f32 = mapScene(p + h * n);
        occ += (h - d) * sca;
        sca *= 0.72;
    }
    return clamp(1.0 - 2.3 * occ, 0.14, 1.0);
}




fn studioSky(rd: vec3f, mode: i32) -> vec3f {
    var y: f32 = clamp(rd.y, -0.3, 1.0);

    
    var col: vec3f;
    if (mode == 1) {
        
        col = mix(vec3f(0.30), vec3f(0.46), smoothstep(-0.15, 0.75, y));
    } else if (mode == 2) {
        
        col = mix(vec3f(0.09, 0.095, 0.105), vec3f(0.20, 0.21, 0.23), smoothstep(-0.1, 0.8, y));
    } else if (mode == 3) {
        
        col = mix(vec3f(0.18, 0.19, 0.21), vec3f(0.44, 0.42, 0.39), smoothstep(-0.1, 0.85, y));
    } else {
        
        col = mix(vec3f(0.24, 0.235, 0.225), vec3f(0.44, 0.435, 0.42), smoothstep(-0.15, 0.78, y));
    }

    
    var topDir: vec3f = normalize(vec3f(0.0, 1.0, 0.15));
    var topBox: f32 = smoothstep(0.62, 0.86, dot(rd, topDir));
    col += (select(vec3f(0.58, 0.56, 0.52), vec3f(0.55), mode == 1)) * topBox * (select(0.75, 0.35, mode == 2));

    
    var keyBoxDir: vec3f = normalize(vec3f(-0.62, 0.65, 0.55));
    var keyBox: f32 = smoothstep(0.76, 0.93, dot(rd, keyBoxDir));
    var keyTint: vec3f = select(vec3f(0.76, 0.72, 0.65), vec3f(0.70), (mode == 1));
    col += keyTint * keyBox * (select(0.75, 0.30, mode == 3));

    
    var rimDir: vec3f = normalize(vec3f(0.65, 0.45, -0.62));
    var rimBox: f32 = smoothstep(0.78, 0.95, dot(rd, rimDir));
    var rimTint: vec3f = select(vec3f(0.52, 0.56, 0.62), vec3f(0.50), (mode == 1));
    col += rimTint * rimBox * (select(0.55, 1.10, mode == 3));

    
    if (mode == 3) {
        var backDir: vec3f = normalize(vec3f(0.15, 0.32, -0.94));
        var scrim: f32 = smoothstep(0.50, 0.92, dot(rd, backDir));
        col += vec3f(1.15, 1.04, 0.86) * scrim;
    }

    
    var negFlag1: vec3f = normalize(vec3f(0.86, 0.14, 0.48));
    var flag1: f32 = smoothstep(0.64, 0.84, dot(rd, negFlag1));
    col *= mix(1.0, 0.34, flag1);

    var negFlag2: vec3f = normalize(vec3f(-0.88, 0.08, -0.45));
    var flag2: f32 = smoothstep(0.68, 0.86, dot(rd, negFlag2));
    col *= mix(1.0, 0.42, flag2);

    return col;
}






fn shadeTurkeyTail(p: vec3f, N: vec3f, V: vec3f, uv: vec3f, shelfId: f32, albedo: ptr<function, vec3f>, rough: ptr<function, f32>, sheenAmt: ptr<function, f32>, sheenTint: ptr<function, vec3f>, sssAmt: ptr<function, f32>, bumpN: ptr<function, vec3f>) {
    var rn: f32 = uv.x;
    var ang: f32 = uv.y;
    var yLocal: f32 = uv.z;

    
    
    var isUnderside: f32 = smoothstep(0.004, -0.006, yLocal) * smoothstep(0.995, 0.92, rn);

    
    var warp: f32 = (fbm2(vec2f(ang * 2.6 + shelfId * 1.7, rn * 4.5)) - 0.5) * 0.075
               + (noise2(vec2f(ang * 8.0, rn * 10.0 + shelfId)) - 0.5) * 0.025;
    var rBand: f32 = clamp(rn + warp, 0.0, 1.0);

    
    var silkFibers: f32 = fbm2(vec2f(ang * 42.0 + shelfId * 3.1, rn * 6.5));
    var microHair: f32 = noise2(vec2f(ang * 135.0, rn * 18.0));

    
    
    var cUmber: vec3f = vec3f(0.12, 0.075, 0.048);
    var cChestnut: vec3f = vec3f(0.36, 0.145, 0.068);
    var cIndigo: vec3f = vec3f(0.14, 0.195, 0.255);
    var cOchre: vec3f = vec3f(0.58, 0.345, 0.125);
    var cEspresso: vec3f = vec3f(0.11, 0.062, 0.038);
    var cBuff: vec3f = vec3f(0.68, 0.54, 0.36);
    var cWhite: vec3f = vec3f(0.87, 0.84, 0.77);

    
    var shift: f32 = (fract(shelfId * 0.37) - 0.5) * 0.045;
    var rb: f32 = clamp(rBand + shift, 0.0, 1.0);

    var capCol: vec3f = cUmber;
    capCol = mix(capCol, cChestnut, smoothstep(0.10, 0.22, rb));
    capCol = mix(capCol, cIndigo,   smoothstep(0.31, 0.40, rb));
    capCol = mix(capCol, cOchre,    smoothstep(0.49, 0.58, rb));
    capCol = mix(capCol, cEspresso, smoothstep(0.66, 0.72, rb));
    capCol = mix(capCol, cBuff,     smoothstep(0.75, 0.83, rb));
    capCol = mix(capCol, cWhite,    smoothstep(0.85, 0.93, rb));

    
    var rootMoss: f32 = smoothstep(0.16, 0.02, rn) * (0.45 + 0.55 * silkFibers);
    capCol = mix(capCol, vec3f(0.16, 0.21, 0.09), rootMoss * 0.55);

    
    capCol *= (0.86 + 0.24 * silkFibers);

    
    var velvetZone: f32 = smoothstep(0.28, 0.38, rb) * (1.0 - smoothstep(0.52, 0.62, rb))
                     + smoothstep(0.82, 0.92, rb);
    var capRough: f32 = mix(0.68, 0.88, clamp(velvetZone * 0.7 + microHair * 0.3, 0.0, 1.0));
    var capSheen: f32 = mix(0.38, 0.78, clamp(velvetZone * 0.65 + 0.35 * silkFibers, 0.0, 1.0));
    var capSheenTint: vec3f = mix(vec3f(0.82, 0.76, 0.68), vec3f(0.92, 0.89, 0.84), smoothstep(0.55, 0.92, rb));

    
    
    var poreCoord: vec2f = vec2f(cos(ang), sin(ang)) * (rn * 22.0) + vec2f(shelfId * 5.3, shelfId * 2.1);
    var vor: vec2f = voronoiPores(poreCoord * 2.6);
    
    var poreHole: f32 = smoothstep(0.16, 0.42, vor.x);
    var poreWall: f32 = smoothstep(0.02, 0.14, vor.y);
    var poreFactor: f32 = mix(0.35, 1.0, poreHole * 0.65 + poreWall * 0.35);

    
    var sterileEdge: f32 = smoothstep(0.88, 0.96, rn);
    poreFactor = mix(poreFactor, 1.0, sterileEdge);

    var poreWallCol: vec3f = mix(vec3f(0.76, 0.69, 0.56), vec3f(0.89, 0.86, 0.79), smoothstep(0.08, 0.85, rn));
    var porePitCol: vec3f = mix(vec3f(0.42, 0.34, 0.23), vec3f(0.58, 0.51, 0.40), smoothstep(0.10, 0.88, rn));
    var underCol: vec3f = mix(porePitCol, poreWallCol, poreFactor);

    
    (*albedo)    = mix(capCol, underCol, isUnderside);
    (*rough)     = mix(capRough, 0.76, isUnderside);
    (*sheenAmt)  = mix(capSheen, 0.22, isUnderside);
    (*sheenTint) = mix(capSheenTint, vec3f(0.94, 0.90, 0.82), isUnderside);
    (*sssAmt)    = mix(0.24, 0.58, smoothstep(0.58, 0.98, rn)) * mix(1.0, 1.15, isUnderside);

    
    var t1: vec3f = normalize(select(cross(N, vec3f(1.0, 0.0, 0.0)), cross(N, vec3f(0.0, 1.0, 0.0)), abs(N.y) < 0.95));
    var t2: vec3f = cross(N, t1);

    var bCap1: f32 = (noise2(vec2f(ang * 90.0 + 0.1, rn * 16.0)) - noise2(vec2f(ang * 90.0 - 0.1, rn * 16.0)));
    var bCap2: f32 = (sin((rn + 0.005) * 45.0) - sin((rn - 0.005) * 45.0)) * 0.25;

    var eps: vec2f = vec2f(0.08, 0.0);
    var pC: f32 = voronoiPores(poreCoord * 2.6).x;
    var pX: f32 = voronoiPores(poreCoord * 2.6 + eps.xy).x;
    var pY: f32 = voronoiPores(poreCoord * 2.6 + eps.yx).x;
    var bPor1: f32 = (pX - pC) * (1.0 - sterileEdge) * 2.2;
    var bPor2: f32 = (pY - pC) * (1.0 - sterileEdge) * 2.2;

    var bx: f32 = mix(bCap1 * 0.35, bPor1 * 0.55, isUnderside);
    var by: f32 = mix(bCap2 * 0.28, bPor2 * 0.55, isUnderside);
    (*bumpN) = normalize(N + t1 * bx + t2 * by);
}




fn D_GGX(NoH: f32, r: f32) -> f32 {
    var a: f32 = r * r;
    var a2: f32 = a * a;
    var d: f32 = NoH * NoH * (a2 - 1.0) + 1.0;
    return a2 / max(PI * d * d, 1e-5);
}

fn G_Smith(NoV: f32, NoL: f32, r: f32) -> f32 {
    var k: f32 = (r + 1.0);
    k = (k * k) * 0.125;
    var gV: f32 = NoV / (NoV * (1.0 - k) + k);
    var gL: f32 = NoL / (NoL * (1.0 - k) + k);
    return gV * gL;
}

fn evalLight(N: vec3f, V: vec3f, L: vec3f, lightCol: vec3f, albedo: vec3f, rough: f32, sheenAmt: f32, sheenTint: vec3f, sssAmt: f32, shadow: f32) -> vec3f {
    var H: vec3f = normalize(V + L);
    var NoL: f32 = max(dot(N, L), 0.0);
    var NoV: f32 = max(dot(N, V), 0.001);
    var NoH: f32 = max(dot(N, H), 0.0);
    var VoH: f32 = max(dot(V, H), 0.0);

    
    var F0: vec3f = vec3f(0.035);
    var F: vec3f = F0 + (1.0 - F0) * pow(1.0 - VoH, 5.0);
    var D: f32 = D_GGX(NoH, rough);
    var G: f32 = G_Smith(NoV, NoL, rough);
    var spec: vec3f = (D * G * F) / max(4.0 * NoV * NoL, 0.001);

    var diff: vec3f = (1.0 - F) * albedo / PI;

    
    var fresnelVelvet: f32 = pow(1.0 - NoV, 3.0);
    var wrapLight: f32 = max(dot(N, L) * 0.65 + 0.35, 0.0);
    var sheen: vec3f = sheenTint * sheenAmt * fresnelVelvet * wrapLight * 0.42;

    
    var sss: vec3f = vec3f(0.0);
    if (sssAmt > 0.001) {
        var backScatter: f32 = pow(clamp(dot(V, -L + N * 0.45), 0.0, 1.0), 2.5);
        var wrapSSS: f32 = max(0.0, (dot(N, L) + 0.55) / 1.55);
        var sssTint: vec3f = mix(vec3f(0.95, 0.56, 0.22), vec3f(0.98, 0.85, 0.58), 0.55);
        sss = albedo * sssTint * sssAmt * (backScatter * 0.95 + wrapSSS * 0.28) * (0.35 + 0.65 * shadow);
    }

    return (diff + spec) * lightCol * NoL * shadow + sheen * lightCol * (0.35 + 0.65 * shadow) + sss * lightCol;
}


fn acesToneMap(x: vec3f) -> vec3f {
    const a: f32 = 2.51;
    const b: f32 = 0.03;
    const c: f32 = 2.43;
    const d: f32 = 0.59;
    const e: f32 = 0.14;
    return clamp((x * (a * x + b)) / (x * (c * x + d) + e), vec3f(0.0), vec3f(1.0));
}




@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let frag_xy = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    var uv: vec2f = (frag_xy - 0.5 * u.res.xy) / u.res.y;

    
    var sway: f32 = sin(u.time * 0.22) * 0.055;

    
    var ro: vec3f; var ta: vec3f;
    var fl: f32;
    if (u.cam_mode == 1) {
        
        ta = vec3f(0.02, 0.55 + clamp(u.open, 0.0, 1.0) * 0.06, 0.16);
        ro = vec3f(0.14 + sway * 0.35, 0.72, 1.02);
        fl = 2.55;
    } else {
        
        ta = vec3f(-0.01, 0.39, 0.02);
        ro = vec3f(0.24 + sway * 0.85, 0.84, 2.18);
        fl = 2.15;
    }

    var ww: vec3f = normalize(ta - ro);
    var uu: vec3f = normalize(cross(ww, vec3f(0.0, 1.0, 0.0)));
    var vv: vec3f = cross(uu, ww);
    var rd: vec3f = normalize(uv.x * uu + uv.y * vv + fl * ww);

    
    var t: f32 = 0.0;
    var tMax: f32 = 14.0;
    var hit: bool = false;
    for (var i: i32 = 0; i < 128; i = i + 1) {
        var p: vec3f = ro + rd * t;
        var d: f32 = mapScene(p);
        if (d < 0.0007) {
            hit = true;
            break;
        }
        t += d;
        if (t > tMax) { break; }
    }

    var col: vec3f = studioSky(rd, u.light_mode);

    if (hit) {
        var p: vec3f = ro + rd * t;
        var N: vec3f = calcNormal(p);
        var V: vec3f = -rd;

        var dHero: f32 = mapHero(p);
        var isBench: bool = (p.y <= dHero + 0.001);

        var albedo: vec3f = vec3f(0.5);
        var rough: f32 = 0.75;
        var sheenAmt: f32 = 0.0;
        var sheenTint: vec3f = vec3f(0.85);
        var sssAmt: f32 = 0.0;
        var shadeN: vec3f = N;

        if (isBench) {
            
            var grain: f32 = fbm2(p.xz * 6.0) * 0.07 + noise2(p.xz * 28.0) * 0.025;
            var distFade: f32 = smoothstep(0.6, 5.2, length(p.xz));
            var benchBase: vec3f = select(mix(vec3f(0.48, 0.465, 0.435), vec3f(0.36, 0.35, 0.335), distFade), vec3f(0.46), (u.light_mode == 1));
            albedo = benchBase + (grain - 0.045);
            rough = 0.82;
        } else {
            var info: HitInfo = mapHeroDetail(p);

            if (info.mat == MAT_FUNGI) {
                shadeTurkeyTail(p, N, V, info.uv, info.id, &albedo, &rough, &sheenAmt, &sheenTint, &sssAmt, &shadeN);
            } else if (info.mat == MAT_MOSS) {
                
                var m1: f32 = fbm3(p * 14.0);
                var m2: f32 = noise3(p * 48.0);
                var deepMoss: vec3f = vec3f(0.08, 0.14, 0.04);
                var midMoss: vec3f = vec3f(0.17, 0.28, 0.07);
                var tipMoss: vec3f = vec3f(0.34, 0.44, 0.12);
                albedo = mix(deepMoss, midMoss, smoothstep(0.25, 0.65, m1));
                albedo = mix(albedo, tipMoss, smoothstep(0.55, 0.88, m2) * max(N.y, 0.0));
                rough = 0.92;
                sheenAmt = 0.48;
                sheenTint = vec3f(0.48, 0.56, 0.24);
                sssAmt = 0.14;
                
                var gN: vec3f = vec3f(
                    noise3(p * 46.0 + vec3f(0.04, 0.0, 0.0)) - noise3(p * 46.0 - vec3f(0.04, 0.0, 0.0)),
                    noise3(p * 46.0 + vec3f(0.0, 0.04, 0.0)) - noise3(p * 46.0 - vec3f(0.0, 0.04, 0.0)),
                    noise3(p * 46.0 + vec3f(0.0, 0.0, 0.04)) - noise3(p * 46.0 - vec3f(0.0, 0.0, 0.04))
                );
                shadeN = normalize(N + gN * 0.35);
            } else if (info.mat == MAT_WOOD) {
                
                var q: vec3f = info.uv;
                var rRing: f32 = length(q.yz + vec2f(0.02, -0.03));
                var rings: f32 = sin(rRing * 78.0 + fbm2(q.yz * 10.0) * 3.2) * 0.5 + 0.5;
                var checkCrack: f32 = smoothstep(0.92, 0.99, abs(sin(atan2(q.z, q.y) * 7.0 + 0.4)));
                var woodLight: vec3f = vec3f(0.36, 0.27, 0.18);
                var woodDark: vec3f = vec3f(0.20, 0.14, 0.09);
                albedo = mix(woodDark, woodLight, rings * 0.72 + 0.18);
                albedo *= (1.0 - 0.45 * checkCrack);
                rough = 0.84;
            } else {
                
                var q: vec3f = info.uv;
                var ang: f32 = atan2(q.z, q.y);
                var barkF: f32 = fbm2(vec2f(q.x * 5.5, ang * 5.0));
                var fineB: f32 = noise2(vec2f(q.x * 24.0, ang * 18.0));
                var barkDark: vec3f = vec3f(0.095, 0.078, 0.064);
                var barkMid: vec3f = vec3f(0.19, 0.155, 0.125);
                var barkRidge: vec3f = vec3f(0.29, 0.255, 0.215);
                albedo = mix(barkDark, barkMid, smoothstep(0.25, 0.65, barkF));
                albedo = mix(albedo, barkRidge, smoothstep(0.62, 0.88, barkF * 0.7 + fineB * 0.3));

                
                var lichen: f32 = smoothstep(0.73, 0.83, fbm2(vec2f(q.x * 9.0 + 3.2, ang * 7.0)));
                albedo = mix(albedo, vec3f(0.42, 0.46, 0.38), lichen * 0.55);
                rough = 0.88;
                sheenAmt = 0.08;
                sheenTint = vec3f(0.55, 0.52, 0.48);

                var bN: vec3f = vec3f(
                    noise3(p * 32.0 + vec3f(0.03, 0.0, 0.0)) - noise3(p * 32.0 - vec3f(0.03, 0.0, 0.0)),
                    noise3(p * 32.0 + vec3f(0.0, 0.03, 0.0)) - noise3(p * 32.0 - vec3f(0.0, 0.03, 0.0)),
                    noise3(p * 32.0 + vec3f(0.0, 0.0, 0.03)) - noise3(p * 32.0 - vec3f(0.0, 0.0, 0.03))
                );
                shadeN = normalize(N + bN * 0.28);
            }
        }

        
        var keyDir: vec3f; var keyCol: vec3f; var fillDir: vec3f; var fillCol: vec3f; var rimDir: vec3f; var rimCol: vec3f;
        var shadowK: f32 = 9.0;

        if (u.light_mode == 1) {
            
            keyDir  = normalize(vec3f(-0.58, 0.74, 0.58));
            keyCol  = vec3f(2.35);
            fillDir = normalize(vec3f(0.72, 0.42, 0.55));
            fillCol = vec3f(0.68);
            rimDir  = normalize(vec3f(0.32, 0.55, -0.77));
            rimCol  = vec3f(0.85);
            shadowK = 8.5;
        } else if (u.light_mode == 2) {
            
            keyDir  = normalize(vec3f(-0.92, 0.24, 0.31));
            keyCol  = vec3f(2.85, 2.55, 2.15);
            fillDir = normalize(vec3f(0.78, 0.35, 0.52));
            fillCol = vec3f(0.34, 0.38, 0.46);
            rimDir  = normalize(vec3f(0.45, 0.48, -0.75));
            rimCol  = vec3f(0.75, 0.80, 0.90);
            shadowK = 14.0;
        } else if (u.light_mode == 3) {
            
            keyDir  = normalize(vec3f(0.22, 0.40, -0.89));
            keyCol  = vec3f(3.20, 2.82, 2.25);
            fillDir = normalize(vec3f(-0.52, 0.58, 0.63));
            fillCol = vec3f(0.88, 0.92, 0.98);
            rimDir  = normalize(vec3f(0.68, 0.38, 0.62));
            rimCol  = vec3f(0.45, 0.44, 0.42);
            shadowK = 10.0;
        } else {
            
            keyDir  = normalize(vec3f(-0.58, 0.74, 0.58));
            keyCol  = vec3f(2.45, 2.34, 2.16);
            fillDir = normalize(vec3f(0.74, 0.42, 0.52));
            fillCol = vec3f(0.58, 0.63, 0.72);
            rimDir  = normalize(vec3f(0.36, 0.52, -0.78));
            rimCol  = vec3f(0.95, 0.90, 0.82);
            shadowK = 9.0;
        }

        
        var shKey: f32 = calcSoftShadow(p + N * 0.014, keyDir, 4.5, shadowK);
        var ao: f32 = calcAO(p, N);

        var Lo: vec3f = vec3f(0.0);
        Lo += evalLight(shadeN, V, keyDir,  keyCol,  albedo, rough, sheenAmt, sheenTint, sssAmt, shKey);
        Lo += evalLight(shadeN, V, fillDir, fillCol, albedo, rough, sheenAmt, sheenTint, sssAmt, 1.0);
        Lo += evalLight(shadeN, V, rimDir,  rimCol,  albedo, rough, sheenAmt, sheenTint, sssAmt, 1.0);

        
        var reflDir: vec3f = reflect(-V, shadeN);
        var envSpec: vec3f = studioSky(reflDir, u.light_mode);
        var envDiff: vec3f = studioSky(shadeN, u.light_mode);
        var NoV: f32 = max(dot(shadeN, V), 0.001);
        var fres: f32 = 0.035 + 0.965 * pow(1.0 - NoV, 5.0);

        var iblScale: f32 = select(0.62, 0.42, (u.light_mode == 2));
        var ambient: vec3f = albedo * envDiff * iblScale * ao;
        
        var bounceMask: f32 = clamp(-shadeN.y * 0.5 + 0.5, 0.0, 1.0) * smoothstep(0.95, 0.0, p.y);
        var benchBounce: vec3f = (select(vec3f(0.30, 0.28, 0.25), vec3f(0.28), u.light_mode == 1)) * albedo * bounceMask * ao * 0.65;
        var specIBL: vec3f = envSpec * fres * (1.0 - rough * 0.82) * ao * 0.45;

        col = Lo + ambient + benchBounce + specIBL;

        
        if (isBench) {
            var fog: f32 = smoothstep(2.4, 9.5, t);
            col = mix(col, studioSky(rd, u.light_mode), fog);
        }
    }

    
    if (u.light_mode == 1) {
        var lum: f32 = dot(col, vec3f(0.2126, 0.7152, 0.0722));
        col = vec3f(lum);
    }

    
    col = acesToneMap(col * 0.94);

    
    var vigUV: vec2f = frag_xy / u.res.xy - 0.5;
    col *= 1.0 - 0.14 * dot(vigUV, vigUV);

    
    col = pow(clamp(col, vec3f(0.0), vec3f(1.0)), vec3f(1.0 / 2.2));
    return vec4f(col, 1.0);
}
