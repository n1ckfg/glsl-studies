// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Ported from fungi_marine/lib/07_sea_anemone_tentacle_crown.glsl to WGSL for tools/wgsl.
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
const MAT_ROCK: i32 = 1;
const MAT_COLUMN: i32 = 2;
const MAT_ORAL: i32 = 3;
const MAT_TENTACLE: i32 = 4;




fn hash11(p_in: f32) -> f32 {
    var p = p_in;
    p = fract(p * 0.1031);
    p *= p + 33.33;
    p *= p + p;
    return fract(p);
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

fn noise3(x: vec3f) -> f32 {
    var i: vec3f = floor(x);
    var f: vec3f = fract(x);
    f = f * f * (3.0 - 2.0 * f);

    var n000: f32 = hash13(i + vec3f(0.0, 0.0, 0.0));
    var n100: f32 = hash13(i + vec3f(1.0, 0.0, 0.0));
    var n010: f32 = hash13(i + vec3f(0.0, 1.0, 0.0));
    var n110: f32 = hash13(i + vec3f(1.0, 1.0, 0.0));
    var n001: f32 = hash13(i + vec3f(0.0, 0.0, 1.0));
    var n101: f32 = hash13(i + vec3f(1.0, 0.0, 1.0));
    var n011: f32 = hash13(i + vec3f(0.0, 1.0, 1.0));
    var n111: f32 = hash13(i + vec3f(1.0, 1.0, 1.0));

    var nx00: f32 = mix(n000, n100, f.x);
    var nx10: f32 = mix(n010, n110, f.x);
    var nx01: f32 = mix(n001, n101, f.x);
    var nx11: f32 = mix(n011, n111, f.x);

    var nxy0: f32 = mix(nx00, nx10, f.y);
    var nxy1: f32 = mix(nx01, nx11, f.y);
    return mix(nxy0, nxy1, f.z);
}

fn fbm3(p_in: vec3f) -> f32 {
    var p = p_in;
    var v: f32 = 0.0;
    var a: f32 = 0.5;
    for (var i: i32 = 0; i < 4; i = i + 1) {
        v += a * noise3(p);
        p = p * 2.03 + vec3f(13.7, 7.1, 19.3);
        a *= 0.5;
    }
    return v;
}

fn gyroid(p: vec3f) -> f32 {
    return dot(sin(p), cos(p.yzx));
}




fn smin(a: f32, b: f32, k: f32) -> f32 {
    var h: f32 = max(k - abs(a - b), 0.0) / k;
    return min(a, b) - h * h * k * 0.25;
}

fn smax(a: f32, b: f32, k: f32) -> f32 {
    return -smin(-a, -b, k);
}


fn sdTaperedCapsule(p: vec3f, a: vec3f, b: vec3f, ra: f32, rb: f32) -> vec2f {
    var pa: vec3f = p - a;
    var ba: vec3f = b - a;
    var baba: f32 = dot(ba, ba);
    var h: f32 = clamp(dot(pa, ba) / max(baba, 1e-6), 0.0, 1.0);
    var r: f32 = mix(ra, rb, h);
    return vec2f(length(pa - ba * h) - r, h);
}




struct TentacleResult {
    d: f32,
    uu: f32,
    idHash: f32,
};



fn evalSingleTentacle(q: vec3f, baseR: f32, baseY: f32, len: f32, tilt: f32, radBase: f32, radTip: f32, bulbScale: f32, phase: f32, curlOut: f32, retract: f32, globalSwayX: f32, globalSwayZ: f32) -> vec2f {
    
    var L: f32 = len * mix(1.0, 0.42, retract);
    var ang: f32 = mix(tilt, tilt * 0.34 - 0.16, retract);
    var r0: f32 = radBase * mix(1.0, 1.18, retract);
    var r1: f32 = radTip  * mix(1.0, 1.15, retract);

    
    var swayAmp: f32 = mix(1.0, 0.38, retract);
    var sw1: f32 = sin(u.time * 1.15 + phase) * 0.075 * swayAmp;
    var sw2: f32 = cos(u.time * 0.93 + phase * 1.37) * 0.068 * swayAmp;
    var swTip1: f32 = sin(u.time * 1.15 + phase - 1.05) * 0.11 * swayAmp;
    var swTip2: f32 = cos(u.time * 0.93 + phase * 1.37 - 0.95) * 0.095 * swayAmp;

    var dir0: vec3f = vec3f(sin(ang), cos(ang), 0.0);
    
    var b0: vec3f = vec3f(baseR, baseY, 0.0);
    var b1: vec3f = b0 + dir0 * (L * 0.48)
                 + vec3f(curlOut * 0.09 + sw1 * 0.42 + globalSwayX * 0.38,
                        0.04,
                        sw2 * 0.42 + globalSwayZ * 0.38);
    var b2: vec3f = b0 + dir0 * (L * 1.00)
                 + vec3f(curlOut * 0.23 + swTip1 + globalSwayX,
                        -curlOut * 0.01 + 0.08 * (1.0 - retract * 0.5),
                        swTip2 + globalSwayZ);

    
    var q0: vec3f = b0;
    var q1: vec3f = 0.5625 * b0 + 0.3750 * b1 + 0.0625 * b2; 
    var q2: vec3f = 0.2500 * b0 + 0.5000 * b1 + 0.2500 * b2; 
    var q3: vec3f = 0.0625 * b0 + 0.3750 * b1 + 0.5625 * b2; 
    var q4: vec3f = b2;                                      

    var rA: f32 = r0;
    var rB: f32 = mix(r0, r1, 0.28);
    var rC: f32 = mix(r0, r1, 0.56);
    var rD: f32 = mix(r0, r1, 0.82);
    var rE: f32 = r1;

    var c0: vec2f = sdTaperedCapsule(q, q0, q1, rA, rB);
    var c1: vec2f = sdTaperedCapsule(q, q1, q2, rB, rC);
    var c2: vec2f = sdTaperedCapsule(q, q2, q3, rC, rD);
    var c3: vec2f = sdTaperedCapsule(q, q3, q4, rD, rE);

    var kSmooth: f32 = 0.032;
    var d: f32 = c0.x;
    var uu: f32 = c0.y * 0.25;

    var dPrev: f32 = d;
    d = smin(d, c1.x, kSmooth);
    if (c1.x < dPrev) { uu = 0.25 + c1.y * 0.25; }

    dPrev = d;
    d = smin(d, c2.x, kSmooth);
    if (c2.x < dPrev) { uu = 0.50 + c2.y * 0.25; }

    dPrev = d;
    d = smin(d, c3.x, kSmooth);
    if (c3.x < dPrev) { uu = 0.75 + c3.y * 0.25; }

    
    var bulbPos: vec3f = mix(q3, q4, 0.86);
    var bulbR: f32 = rE * (1.36 + 0.34 * bulbScale);
    var dBulb: f32 = length(q - bulbPos) - bulbR;

    
    var dFinal: f32 = smin(d, dBulb, rE * 0.95);
    if (dBulb < d + 0.015) {
        uu = max(uu, 0.86 + 0.14 * clamp(1.0 - (dBulb / max(bulbR * 1.5, 0.001)), 0.0, 1.0));
    }

    return vec2f(dFinal, clamp(uu, 0.0, 1.0));
}

fn mapTentacles(p: vec3f) -> TentacleResult {
    var res: TentacleResult;
    res.d = 1e5;
    res.uu = 0.0;
    res.idHash = 0.0;

    
    var boundD: f32 = length(p - vec3f(0.0, 1.15, 0.0)) - 1.65;
    if (boundD > 0.25) {
        res.d = boundD + 0.15;
        return res;
    }

    var retract: f32 = clamp(u.open, 0.0, 1.0);
    var rXZ: f32 = length(p.xz);
    var angle: f32 = atan2(p.z, p.x);

    
    var gSwayX: f32 = sin(u.time * 0.58 + p.z * 0.9) * 0.042 * (1.0 - 0.5 * retract);
    var gSwayZ: f32 = cos(u.time * 0.47 + p.x * 0.9) * 0.036 * (1.0 - 0.5 * retract);

    
    for (var ring: i32 = 0; ring < 5; ring = ring + 1) {
        var rf: f32 = f32(ring);
        var count: f32 = 10.0 + rf * 3.0;
        if (ring == 1) { count = 14.0; }
        if (ring == 2) { count = 18.0; }
        if (ring == 3) { count = 20.0; }
        if (ring == 4) { count = 22.0; }

        var baseR: f32 = 0.23 + rf * 0.095;
        var baseY: f32 = 0.91 - rf * 0.022 - retract * 0.07;
        var lenBase: f32 = select(select(select(select(0.72, 0.82, (ring == 3)), 0.84, (ring == 2)), 0.72, (ring == 1)), 0.56, (ring == 0));
        var tiltBase: f32 = 0.18 + rf * 0.25;
        var radBase: f32 = mix(0.048, 0.041, rf * 0.25);
        var radTip: f32 = mix(0.024, 0.020, rf * 0.25);
        var curlOut: f32 = 0.16 + rf * 0.22;

        
        var rMin: f32 = baseR - 0.28;
        var rMax: f32 = baseR + lenBase + 0.35;
        if (rXZ < rMin || rXZ > rMax || p.y < baseY - 0.38 || p.y > baseY + lenBase + 0.38) {
            continue;
        }

        var sector: f32 = TAU / count;
        var ringPhaseOffset: f32 = rf * 0.6180339 * TAU;
        var shiftedAngle: f32 = angle - ringPhaseOffset;
        var idCenter: f32 = floor(shiftedAngle / sector + 0.5);
        var localAng: f32 = shiftedAngle - idCenter * sector;
        var neighborDir: f32 = select(-1.0, 1.0, (localAng >= 0.0));

        
        for (var n: i32 = 0; n < 2; n = n + 1) {
            var id: f32 = idCenter + f32(n) * neighborDir;
            var idWrap: f32 = ((id + count * 4.0) - (count)*floor((id + count * 4.0)/(count)));
            var h1: f32 = hash12(vec2f(idWrap, rf * 7.3 + 1.1));
            var h2: f32 = hash12(vec2f(idWrap + 19.7, rf * 11.1 + 3.7));
            var h3: f32 = hash12(vec2f(idWrap + 41.3, rf * 5.9 + 9.2));

            var segAng: f32 = id * sector + ringPhaseOffset;
            var ca: f32 = cos(segAng);
            var sa: f32 = sin(segAng);

            
            var q: vec3f = vec3f(
                p.x * ca + p.z * sa,
                p.y,
                -p.x * sa + p.z * ca
            );

            var lenV: f32 = lenBase * (0.86 + 0.28 * h1);
            var tiltV: f32 = tiltBase + (h2 - 0.5) * 0.18;
            var rBaseV: f32 = baseR + (h3 - 0.5) * 0.032;
            var phase: f32 = h1 * TAU + h2 * 3.1 + rf * 0.85;
            var bulbV: f32 = 0.55 + 0.45 * h3;

            
            var locSwayX: f32 = gSwayX * ca + gSwayZ * sa;
            var locSwayZ: f32 = -gSwayX * sa + gSwayZ * ca;

            var tr: vec2f = evalSingleTentacle(
                q, rBaseV, baseY, lenV, tiltV,
                radBase, radTip, bulbV, phase,
                curlOut * (0.85 + 0.3 * h2),
                retract, locSwayX, locSwayZ
            );

            if (tr.x < res.d) {
                res.d = tr.x;
                res.uu = tr.y;
                res.idHash = h1;
            }
        }
    }

    return res;
}




fn mapRock(p: vec3f) -> f32 {
    
    var b: f32 = length(p - vec3f(0.0, 0.22, 0.0)) - 1.55;
    if (b > 0.25) { return b + 0.1; }

    
    var q: vec3f = p - vec3f(0.04, 0.0, -0.02);
    var ang: f32 = atan2(q.z, q.x);
    var rShape: f32 = 1.18 + 0.14 * sin(ang * 2.0 + 0.6)
                        + 0.08 * cos(ang * 3.0 - 0.9)
                        + 0.05 * sin(ang * 5.0 + 1.4);

    
    var ell: vec3f = vec3f(q.x / rShape, (q.y - 0.06) / 0.46, q.z / (rShape * 0.92));
    var dBase: f32 = (length(ell) - 1.0) * 0.44;

    
    var strata: f32 = sin(p.y * 19.0 + fbm3(p * 2.2) * 3.4) * 0.022;
    var crags: f32 = (fbm3(p * 3.1 + vec3f(2.4, 0.0, 5.1)) - 0.5) * 0.13;
    var micro: f32 = (gyroid(p * 11.5) * 0.008);

    
    var rCenter: f32 = length(p.xz);
    var seat: f32 = 0.055 * exp(-rCenter * rCenter * 2.6);

    var d: f32 = dBase + crags + strata + micro + seat;

    
    d = smax(d, -p.y + 0.002, 0.035);
    return d * 0.85;
}




fn mapColumn(p: vec3f) -> f32 {
    var retract: f32 = clamp(u.open, 0.0, 1.0);
    var y0: f32 = 0.34;
    var yTop: f32 = mix(0.92, 0.85, retract);

    
    var b: f32 = length(p - vec3f(0.0, 0.64, 0.0)) - 0.95;
    if (b > 0.25) { return b + 0.1; }

    var t: f32 = clamp((p.y - y0) / max(yTop - y0, 0.01), 0.0, 1.0);
    var rXZ: f32 = length(p.xz);
    var ang: f32 = atan2(p.z, p.x);

    
    var pedalFlare: f32 = 0.22 * exp(-t * 5.5);
    var barrel: f32 = 0.075 * sin(t * PI) * (1.0 + 0.65 * retract);
    var collar: f32 = 0.065 * smoothstep(0.68, 1.0, t);
    var baseRadius: f32 = 0.52 + pedalFlare + barrel + collar;

    
    baseRadius += 0.022 * sin(ang * 3.0 + 0.4) + 0.012 * cos(ang * 5.0 - 0.8);

    
    var rings: f32 = sin(t * 24.0) * (0.006 + 0.010 * retract);
    var verrucae: f32 = sin(ang * 22.0 + sin(t * 9.0) * 0.5) * sin(t * 18.0) * 0.0065 * smoothstep(0.1, 0.85, t);
    var R: f32 = baseRadius + rings + verrucae;

    
    var dRad: f32 = rXZ - R;
    var dTop: f32 = p.y - yTop;
    var dBot: f32 = y0 - p.y;
    var d: f32 = smax(dRad, max(dTop, dBot), 0.065);
    return d * 0.85;
}

fn mapOralDisc(p: vec3f) -> f32 {
    var retract: f32 = clamp(u.open, 0.0, 1.0);
    var yDisc: f32 = mix(0.91, 0.84, retract);

    
    var b: f32 = length(p - vec3f(0.0, yDisc, 0.0)) - 0.85;
    if (b > 0.25) { return b + 0.1; }

    var rXZ: f32 = length(p.xz);
    var ang: f32 = atan2(p.z, p.x);

    
    var mouthSlit: f32 = length(vec2f(p.x * 1.0, p.z * 1.95)); 
    var mouthPit: f32 = -0.095 * exp(-mouthSlit * mouthSlit * 55.0);
    var mouthLip: f32 = 0.036 * exp(-pow((mouthSlit - 0.13) * 11.5, 2.0));
    var discDome: f32 = 0.045 * exp(-rXZ * rXZ * 3.2) - 0.045 * rXZ * rXZ;

    
    var pleatMask: f32 = smoothstep(0.06, 0.18, mouthSlit) * (1.0 - smoothstep(0.48, 0.66, rXZ));
    var pleats: f32 = (0.0095 * cos(ang * 28.0) + 0.004 * cos(ang * 56.0 + 0.4)) * pleatMask;
    
    var pucker: f32 = 0.0045 * cos(ang * 14.0) * exp(-pow((mouthSlit - 0.12) * 14.0, 2.0));

    var surfY: f32 = yDisc + discDome + mouthPit + mouthLip + pleats + pucker;

    
    var dVert: f32 = abs(p.y - (surfY - 0.055)) - 0.055;
    var dRad: f32 = rXZ - (0.63 - 0.06 * retract);
    var d: f32 = smax(dVert, dRad, 0.055);
    return d * 0.82;
}




struct HeroHit {
    d: f32,
    mat: i32,
    uu: f32,
    idHash: f32,
};

fn mapHeroFull(p: vec3f) -> HeroHit {
    var h: HeroHit;
    h.d = 1e5;
    h.mat = MAT_ROCK;
    h.uu = 0.0;
    h.idHash = 0.0;

    var dRock: f32 = mapRock(p);
    var dCol: f32 = mapColumn(p);
    var dOral: f32 = mapOralDisc(p);
    var tr: TentacleResult = mapTentacles(p);

    
    var dBody: f32 = smin(dCol, dOral, 0.045);
    
    var dAnemone: f32 = smin(dBody, tr.d, 0.022);
    
    var dAll: f32 = smin(dRock, dAnemone, 0.018);

    h.d = dAll;

    
    var dBest: f32 = dRock;
    h.mat = MAT_ROCK;

    if (dCol < dBest) {
        dBest = dCol;
        h.mat = MAT_COLUMN;
    }
    if (dOral < dBest + 0.006) {
        dBest = dOral;
        h.mat = MAT_ORAL;
    }
    if (tr.d < dBest + 0.008) {
        dBest = tr.d;
        h.mat = MAT_TENTACLE;
        h.uu = tr.uu;
        h.idHash = tr.idHash;
    }

    return h;
}

fn mapHero(p: vec3f) -> f32 {
    var dRock: f32 = mapRock(p);
    var dCol: f32 = mapColumn(p);
    var dOral: f32 = mapOralDisc(p);
    var dTent: f32 = mapTentacles(p).d;

    var dBody: f32 = smin(dCol, dOral, 0.045);
    var dAnemone: f32 = smin(dBody, dTent, 0.022);
    return smin(dRock, dAnemone, 0.018);
}

fn mapScene(p: vec3f) -> f32 {
    return min(p.y, mapHero(p));
}





fn calcNormal(p: vec3f) -> vec3f {
    const e: f32 = 0.0012;
    const k: vec2f = vec2f(1.0, -1.0);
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
    for (var i: i32 = 0; i < 64; i = i + 1) {
        var h: f32 = mapHero(ro + rd * t);
        res = min(res, k * h / t);
        if (res < 0.004 || t > tMax) { break; }
        t += max(h, 0.015);
    }
    return clamp(res, 0.0, 1.0);
}

fn calcAO(p: vec3f, n: vec3f) -> f32 {
    var occ: f32 = 0.0;
    var sca: f32 = 1.0;
    for (var i: i32 = 0; i < 5; i = i + 1) {
        var h: f32 = 0.02 + 0.095 * f32(i);
        var d: f32 = mapScene(p + n * h);
        occ += (h - d) * sca;
        sca *= 0.72;
    }
    return clamp(1.0 - 1.9 * occ, 0.08, 1.0);
}


fn calcSSS(p: vec3f, lDir: vec3f) -> f32 {
    var sss: f32 = 0.0;
    var d1: f32 = mapHero(p + lDir * 0.06);
    var d2: f32 = mapHero(p + lDir * 0.16);
    var d3: f32 = mapHero(p + lDir * 0.30);
    sss += clamp((d1 + 0.06) / 0.12, 0.0, 1.0) * 0.50;
    sss += clamp((d2 + 0.16) / 0.32, 0.0, 1.0) * 0.33;
    sss += clamp((d3 + 0.30) / 0.60, 0.0, 1.0) * 0.17;
    return clamp(sss, 0.0, 1.0);
}




fn evalStudioEnv(rd: vec3f, lightMode: i32) -> vec3f {
    
    var up: f32 = clamp(rd.y * 0.5 + 0.5, 0.0, 1.0);
    var col: vec3f = mix(vec3f(0.065, 0.070, 0.080), vec3f(0.165, 0.178, 0.198), pow(up, 1.3));

    
    var topBox: f32 = smoothstep(0.70, 0.92, rd.y)
                 * smoothstep(0.65, 0.30, abs(rd.x - 0.10))
                 * smoothstep(0.60, 0.25, abs(rd.z - 0.05));
    
    var keyBoxDir: vec3f = normalize(vec3f(0.68, 0.58, 0.45));
    var keyBox: f32 = smoothstep(0.76, 0.95, dot(rd, keyBoxDir));

    
    var fillBoxDir: vec3f = normalize(vec3f(-0.78, 0.36, 0.42));
    var fillBox: f32 = smoothstep(0.74, 0.94, dot(rd, fillBoxDir));

    
    var rimBoxDir: vec3f = normalize(vec3f(-0.18, 0.48, -0.86));
    var rimBox: f32 = smoothstep(0.72, 0.94, dot(rd, rimBoxDir));

    
    var negFlagL: f32 = smoothstep(0.55, 0.85, dot(rd, normalize(vec3f(-0.92, -0.05, -0.25))));
    var negFlagR: f32 = smoothstep(0.55, 0.85, dot(rd, normalize(vec3f( 0.90, -0.08, -0.32))));
    var negMask: f32 = 1.0 - 0.72 * clamp(negFlagL + negFlagR, 0.0, 1.0);

    var keyTint: vec3f = vec3f(1.04, 0.98, 0.92);
    var fillTint: vec3f = vec3f(0.82, 0.92, 1.06);
    var rimTint: vec3f = vec3f(0.95, 0.96, 1.05);

    var keyW: f32 = 1.15;
    var fillW: f32 = 0.65;
    var rimW: f32 = 0.75;
    var topW: f32 = 0.95;

    if (lightMode == 2) {
        
        topW = 0.35;
        keyW = 1.45;
        fillW = 0.28;
        rimW = 0.55;
    } else if (lightMode == 3) {
        
        topW = 0.45;
        keyW = 0.35;
        fillW = 0.40;
        rimW = 2.25;
        rimTint = vec3f(1.06, 0.95, 1.04);
    }

    col += topBox  * topW  * vec3f(0.96, 0.98, 1.00);
    col += keyBox  * keyW  * keyTint;
    col += fillBox * fillW * fillTint;
    col += rimBox  * rimW  * rimTint;
    col *= negMask;

    if (lightMode == 1) {
        
        var g: f32 = dot(col, vec3f(0.299, 0.587, 0.114));
        col = vec3f(g);
    }
    return col;
}




fn D_GGX(NoH: f32, a: f32) -> f32 {
    var a2: f32 = a * a;
    var d: f32 = (NoH * a2 - NoH) * NoH + 1.0;
    return a2 / max(PI * d * d, 1e-5);
}

fn V_SmithGGX(NoV: f32, NoL: f32, a: f32) -> f32 {
    var a2: f32 = a * a;
    var ggxV: f32 = NoL * sqrt(NoV * NoV * (1.0 - a2) + a2);
    var ggxL: f32 = NoV * sqrt(NoL * NoL * (1.0 - a2) + a2);
    return 0.5 / max(ggxV + ggxL, 1e-4);
}

fn F_Schlick(cosTheta: f32, F0: vec3f) -> vec3f {
    return F0 + (1.0 - F0) * pow(clamp(1.0 - cosTheta, 0.0, 1.0), 5.0);
}




fn acesToneMap(x: vec3f) -> vec3f {
    const a: f32 = 2.51;
    const b: f32 = 0.03;
    const c: f32 = 2.43;
    const d: f32 = 0.59;
    const e: f32 = 0.14;
    return clamp((x * (a * x + b)) / (x * (c * x + d) + e), vec3f(0.0), vec3f(1.0));
}




fn shadePoint(p: vec3f, N: vec3f, V: vec3f, lightMode: i32) -> vec3f {
    
    var dHero: f32 = mapHero(p);
    var isBench: bool = (p.y <= dHero + 0.001);

    var hh: HeroHit;
    hh.mat = MAT_BENCH;
    hh.uu = 0.0;
    hh.idHash = 0.0;
    if (!isBench) {
        hh = mapHeroFull(p);
    }

    
    var keyDir: vec3f; var fillDir: vec3f; var rimDir: vec3f;
    var keyCol: vec3f; var fillCol: vec3f; var rimCol: vec3f;

    if (lightMode == 2) {
        
        keyDir  = normalize(vec3f(0.92, 0.24, 0.30));
        fillDir = normalize(vec3f(-0.75, 0.42, 0.50));
        rimDir  = normalize(vec3f(-0.35, 0.35, -0.87));
        keyCol  = vec3f(2.45, 2.25, 2.02);
        fillCol = vec3f(0.32, 0.38, 0.48);
        rimCol  = vec3f(0.85, 0.88, 0.98);
    } else if (lightMode == 3) {
        
        keyDir  = normalize(vec3f(-0.18, 0.42, -0.89));
        fillDir = normalize(vec3f(0.65, 0.52, 0.55));
        rimDir  = normalize(vec3f(0.55, 0.62, -0.56));
        keyCol  = vec3f(2.85, 2.48, 2.62);
        fillCol = vec3f(0.45, 0.50, 0.58);
        rimCol  = vec3f(1.15, 0.98, 1.12);
    } else {
        
        keyDir  = normalize(vec3f(0.62, 0.72, 0.48));
        fillDir = normalize(vec3f(-0.76, 0.44, 0.48));
        rimDir  = normalize(vec3f(-0.24, 0.52, -0.82));
        keyCol  = vec3f(2.15, 2.04, 1.92);
        fillCol = vec3f(0.52, 0.62, 0.76);
        rimCol  = vec3f(1.05, 1.02, 1.12);
    }

    if (lightMode == 1) {
        keyCol  = vec3f(dot(keyCol,  vec3f(0.299, 0.587, 0.114)));
        fillCol = vec3f(dot(fillCol, vec3f(0.299, 0.587, 0.114)));
        rimCol  = vec3f(dot(rimCol,  vec3f(0.299, 0.587, 0.114)));
    }

    
    var albedo: vec3f = vec3f(0.10);
    var sssTint: vec3f = vec3f(0.0);
    var sssStrength: f32 = 0.0;
    var wrap: f32 = 0.0;
    var roughBase: f32 = 0.55;
    var coatWeight: f32 = 0.0;
    var coatRough: f32 = 0.08;
    var F0: vec3f = vec3f(0.035);
    var emissiveGlow: vec3f = vec3f(0.0);

    var rXZ: f32 = length(p.xz);
    var ang: f32 = atan2(p.z, p.x);

    if (isBench) {
        
        var grain: f32 = (noise3(p * 38.0) - 0.5) * 0.012;
        var vig: f32 = exp(-rXZ * rXZ * 0.065);
        var dampRing: f32 = smoothstep(1.55, 1.05, rXZ);
        albedo = vec3f(0.082, 0.086, 0.094) * (0.62 + 0.38 * vig) + grain;
        albedo *= mix(1.0, 0.78, dampRing * 0.6);
        roughBase = mix(0.52, 0.22, dampRing * 0.75);
        coatWeight = dampRing * 0.35;
        coatRough = 0.12;
    } else if (hh.mat == MAT_ROCK) {
        
        var n1: f32 = fbm3(p * 4.5);
        var n2: f32 = fbm3(p * 14.0);
        var specks: f32 = smoothstep(0.73, 0.84, noise3(p * 26.0));
        var basaltDark: vec3f = vec3f(0.048, 0.054, 0.060);
        var basaltMid: vec3f = vec3f(0.115, 0.122, 0.126);
        var kelpOlive: vec3f = vec3f(0.085, 0.098, 0.068);
        albedo = mix(basaltDark, basaltMid, smoothstep(0.28, 0.74, n1));
        albedo = mix(albedo, kelpOlive, smoothstep(0.52, 0.78, n2) * 0.42);
        albedo = mix(albedo, vec3f(0.26, 0.25, 0.23), specks * 0.28);

        
        var wetness: f32 = smoothstep(0.25, 0.75, n1 + 0.18 * N.y);
        roughBase = mix(0.36, 0.16, wetness);
        coatWeight = 0.72;
        coatRough = 0.09;
        F0 = vec3f(0.045);
    } else if (hh.mat == MAT_COLUMN) {
        
        var tCol: f32 = clamp((p.y - 0.34) / 0.56, 0.0, 1.0);
        var verrucae: f32 = smoothstep(0.55, 0.92, sin(ang * 22.0 + sin(tCol * 9.0) * 0.5) * sin(tCol * 18.0));
        var mottle: f32 = fbm3(p * 8.5);
        var pedalCol: vec3f = vec3f(0.42, 0.15, 0.15);
        var midCol: vec3f = vec3f(0.64, 0.24, 0.22);
        var collarCol: vec3f = vec3f(0.72, 0.30, 0.29);
        albedo = mix(pedalCol, midCol, smoothstep(0.0, 0.55, tCol));
        albedo = mix(albedo, collarCol, smoothstep(0.55, 1.0, tCol));
        albedo = mix(albedo, vec3f(0.84, 0.46, 0.40), verrucae * 0.35);
        albedo *= 0.88 + 0.24 * mottle;

        sssTint = vec3f(0.95, 0.26, 0.18);
        sssStrength = 0.62;
        wrap = 0.38;
        roughBase = 0.34;
        coatWeight = 0.82;
        coatRough = 0.08;
    } else if (hh.mat == MAT_ORAL) {
        
        var mouthSlit: f32 = length(vec2f(p.x * 1.0, p.z * 1.95));
        var pleat: f32 = 0.5 + 0.5 * cos(ang * 28.0);
        var finePleat: f32 = 0.5 + 0.5 * cos(ang * 56.0 + 0.4);
        var mottle: f32 = fbm3(p * 11.0);

        var mouthDeep: vec3f = vec3f(0.30, 0.07, 0.11);
        var lipRose: vec3f = vec3f(0.68, 0.24, 0.26);
        var discCoral: vec3f = vec3f(0.78, 0.34, 0.32);
        var striaPink: vec3f = vec3f(0.92, 0.56, 0.52);

        albedo = mix(mouthDeep, lipRose, smoothstep(0.03, 0.15, mouthSlit));
        albedo = mix(albedo, discCoral, smoothstep(0.14, 0.42, rXZ));
        albedo = mix(albedo, striaPink, pleat * 0.36 * smoothstep(0.10, 0.24, mouthSlit));
        albedo *= 0.90 + 0.16 * finePleat + 0.10 * (mottle - 0.5);

        sssTint = vec3f(0.98, 0.32, 0.26);
        sssStrength = 0.72;
        wrap = 0.42;
        roughBase = 0.30;
        coatWeight = 0.90;
        coatRough = 0.065;
    } else {
        
        var uu: f32 = hh.uu;
        var hVar: f32 = hh.idHash;
        var microNoise: f32 = noise3(p * 18.0);

        var baseCoral: vec3f = vec3f(0.84, 0.38, 0.34);
        var midRose: vec3f = vec3f(0.92, 0.46, 0.52);
        var subTipCream: vec3f = vec3f(0.96, 0.70, 0.74);
        var bulbMagenta: vec3f = mix(vec3f(0.82, 0.16, 0.68), vec3f(0.66, 0.18, 0.88), hVar);

        albedo = mix(baseCoral, midRose, smoothstep(0.08, 0.62, uu));
        
        var band: f32 = exp(-pow((uu - 0.79) * 11.0, 2.0));
        albedo = mix(albedo, subTipCream, band * 0.55);
        
        var tipMask: f32 = smoothstep(0.80, 0.94, uu);
        albedo = mix(albedo, bulbMagenta, tipMask);
        albedo *= 0.93 + 0.14 * microNoise;

        
        sssTint = mix(vec3f(1.00, 0.36, 0.34), vec3f(0.96, 0.24, 0.86), tipMask);
        sssStrength = mix(0.85, 1.18, tipMask);
        wrap = 0.48;
        roughBase = 0.26;
        coatWeight = 0.96;
        coatRough = 0.055;

        
        emissiveGlow = bulbMagenta * tipMask * (0.11 + 0.08 * f32(lightMode == 3));
    }

    if (lightMode == 1) {
        
        var gAlb: f32 = dot(albedo, vec3f(0.299, 0.587, 0.114));
        albedo = vec3f(mix(gAlb, 0.52, select(0.28, 0.0, isBench)));
        sssTint = vec3f(0.68);
        emissiveGlow = vec3f(0.0);
    }

    
    var shKey: f32 = calcSoftShadow(p + N * 0.014, keyDir, 5.0, 12.0);
    var shRim: f32 = calcSoftShadow(p + N * 0.014, rimDir, 4.5, 8.0);
    var ao: f32 = calcAO(p, N);

    var NoV: f32 = max(dot(N, V), 0.001);

    
    var col: vec3f = vec3f(0.0);

    
    {
        var NoL: f32 = max(dot(N, keyDir), 0.0);
        var diffWrap: f32 = clamp((dot(N, keyDir) + wrap) / (1.0 + wrap), 0.0, 1.0);
        var H: vec3f = normalize(keyDir + V);
        var NoH: f32 = max(dot(N, H), 0.0);
        var VoH: f32 = max(dot(V, H), 0.0);

        var a: f32 = roughBase * roughBase;
        var specBase: vec3f = D_GGX(NoH, a) * V_SmithGGX(NoV, NoL, a) * F_Schlick(VoH, F0) * NoL;

        var ac: f32 = coatRough * coatRough;
        var specCoat: vec3f = D_GGX(NoH, ac) * V_SmithGGX(NoV, NoL, ac) * F_Schlick(VoH, vec3f(0.032)) * NoL * coatWeight;

        col += (albedo * (diffWrap / PI) + specBase + specCoat * 1.15) * keyCol * shKey;

        
        if (sssStrength > 0.001) {
            var trans: f32 = calcSSS(p, keyDir);
            var backScatter: f32 = pow(clamp(dot(-V, keyDir), 0.0, 1.0), 3.0);
            var sssTerm: f32 = (trans * 0.55 + backScatter * trans * 1.45) * sssStrength;
            col += sssTint * albedo * keyCol * sssTerm * mix(0.45, 1.0, shKey);
        }
    }

    
    {
        var NoL: f32 = max(dot(N, fillDir), 0.0);
        var diffWrap: f32 = clamp((dot(N, fillDir) + wrap) / (1.0 + wrap), 0.0, 1.0);
        var H: vec3f = normalize(fillDir + V);
        var NoH: f32 = max(dot(N, H), 0.0);
        var VoH: f32 = max(dot(V, H), 0.0);

        var ac: f32 = coatRough * coatRough;
        var specCoat: vec3f = D_GGX(NoH, ac) * V_SmithGGX(NoV, NoL, ac) * F_Schlick(VoH, vec3f(0.03)) * NoL * coatWeight;

        col += (albedo * (diffWrap / PI) + specCoat * 0.75) * fillCol * ao;
    }

    
    {
        var NoL: f32 = max(dot(N, rimDir), 0.0);
        var diffWrap: f32 = clamp((dot(N, rimDir) + wrap) / (1.0 + wrap), 0.0, 1.0);
        var H: vec3f = normalize(rimDir + V);
        var NoH: f32 = max(dot(N, H), 0.0);
        var VoH: f32 = max(dot(V, H), 0.0);

        var ac: f32 = coatRough * coatRough;
        var specCoat: vec3f = D_GGX(NoH, ac) * V_SmithGGX(NoV, NoL, ac) * F_Schlick(VoH, vec3f(0.035)) * NoL * coatWeight;

        col += (albedo * (diffWrap / PI) * 0.65 + specCoat * 1.25) * rimCol * shRim;

        if (sssStrength > 0.001) {
            var trans: f32 = calcSSS(p, rimDir);
            var backScatter: f32 = pow(clamp(dot(-V, rimDir), 0.0, 1.0), 2.6);
            var edgeGlow: f32 = pow(1.0 - NoV, 2.2) * 0.45;
            var sssTerm: f32 = (trans * 0.45 + backScatter * trans * 1.85 + edgeGlow * trans) * sssStrength;
            col += sssTint * rimCol * sssTerm * (0.40 + 0.60 * shRim);
        }
    }

    
    var R: vec3f = reflect(-V, N);
    var envDiff: vec3f = evalStudioEnv(N, lightMode);
    var envSpec: vec3f = evalStudioEnv(R, lightMode);
    var Fenv: vec3f = F_Schlick(NoV, mix(F0, vec3f(0.042), coatWeight));

    col += albedo * envDiff * 0.34 * ao;
    col += envSpec * Fenv * (0.35 + 0.78 * coatWeight) * mix(0.45, 1.0, ao);

    
    if (!isBench && lightMode != 1) {
        var bounceMask: f32 = smoothstep(1.15, 0.25, rXZ) * smoothstep(0.10, 0.85, p.y);
        col += vec3f(0.055, 0.022, 0.032) * albedo * bounceMask * ao;
    }

    col += emissiveGlow;
    return col;
}




fn raymarch(ro: vec3f, rd: vec3f, tMax: f32) -> f32 {
    var t: f32 = 0.02;
    for (var i: i32 = 0; i < 128; i = i + 1) {
        var p: vec3f = ro + rd * t;
        var h: f32 = mapScene(p);
        if (h < 0.0008 * (1.0 + t * 0.35)) {
            return t;
        }
        t += h;
        if (t > tMax) { break; }
    }
    return -1.0;
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let frag_xy = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    var uv: vec2f = (frag_xy - 0.5 * u.res) / min(u.res.x, u.res.y);

    
    var ro: vec3f; var ta: vec3f;
    var fl: f32;
    if (u.cam_mode == 1) {
        ro = vec3f(0.32, 1.86, 1.38);
        ta = vec3f(-0.03, 0.96, 0.05);
        fl = 2.55;
    } else {
        ro = vec3f(0.10, 2.88, 4.35);
        ta = vec3f(0.00, 0.88, 0.00);
        fl = 1.98;
    }

    var ww: vec3f = normalize(ta - ro);
    var uu: vec3f = normalize(cross(ww, vec3f(0.0, 1.0, 0.0)));
    var vv: vec3f = cross(uu, ww);
    var rd: vec3f = normalize(uu * uv.x + vv * uv.y + ww * fl);

    
    var col: vec3f = evalStudioEnv(rd, u.light_mode) * 0.52;

    var tMax: f32 = 18.0;
    var t: f32 = raymarch(ro, rd, tMax);

    if (t > 0.0) {
        var p: vec3f = ro + rd * t;
        var N: vec3f = calcNormal(p);
        var V: vec3f = -rd;
        col = shadePoint(p, N, V, u.light_mode);

        
        var fog: f32 = 1.0 - exp(-max(t - 4.2, 0.0) * 0.14);
        var bg: vec3f = evalStudioEnv(rd, u.light_mode) * 0.52;
        col = mix(col, bg, clamp(fog, 0.0, 1.0));
    }

    
    var q: vec2f = frag_xy / u.res - 0.5;
    col *= 1.0 - 0.18 * dot(q, q);

    
    col *= 1.08;
    col = acesToneMap(col);

    
    col = clamp(col, vec3f(0.0028), vec3f(0.915));

    
    col = pow(col, vec3f(1.0 / 2.2));

    
    if (u.light_mode == 1) {
        var g: f32 = dot(col, vec3f(0.299, 0.587, 0.114));
        col = vec3f(g);
    }

    return vec4f(col, 1.0);
}
