// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Ported from fungi_marine/lib/03_physarum_slime_mold_vein_network.glsl to WGSL for tools/wgsl.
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


fn hash21(p_in: vec2f) -> f32 {
    var p = p_in;
    p = fract(p * vec2f(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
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
    var a: f32 = hash21(i);
    var b: f32 = hash21(i + vec2f(1.0, 0.0));
    var c: f32 = hash21(i + vec2f(0.0, 1.0));
    var d: f32 = hash21(i + vec2f(1.0, 1.0));
    return mix(mix(a, b, uu.x), mix(c, d, uu.x), uu.y);
}

fn fbm2(p_in: vec2f) -> f32 {
    var p = p_in;
    var v: f32 = 0.0;
    var a: f32 = 0.5;
    var rot: mat2x2f = mat2x2f(0.80, -0.60, 0.60, 0.80);
    for (var i: i32 = 0; i < 4; i = i + 1) {
        v += a * noise2(p);
        p = rot * p * 2.03 + vec2f(17.1, 31.7);
        a *= 0.5;
    }
    return v;
}

fn fbm2Fine(p_in: vec2f) -> f32 {
    var p = p_in;
    var v: f32 = 0.0;
    var a: f32 = 0.5;
    var rot: mat2x2f = mat2x2f(0.80, -0.60, 0.60, 0.80);
    for (var i: i32 = 0; i < 6; i = i + 1) {
        v += a * noise2(p);
        p = rot * p * 2.05 + vec2f(13.7, 29.3);
        a *= 0.5;
    }
    return v;
}


fn smin(a: f32, b: f32, k: f32) -> f32 {
    var h: f32 = clamp(0.5 + 0.5 * (b - a) / k, 0.0, 1.0);
    return mix(b, a, h) - k * h * (1.0 - h);
}

fn smax(a: f32, b: f32, k: f32) -> f32 {
    return -smin(-a, -b, k);
}

fn sdBox(p: vec3f, b: vec3f) -> f32 {
    var q: vec3f = abs(p) - b;
    return length(max(q, vec3f(0.0))) + min(max(q.x, max(q.y, q.z)), 0.0);
}


fn sdSegment2D(p: vec2f, a: vec2f, b: vec2f) -> vec2f {
    var pa: vec2f = p - a;
    var ba: vec2f = b - a;
    var h: f32 = clamp(dot(pa, ba) / max(dot(ba, ba), 1e-6), 0.0, 1.0);
    return vec2f(length(pa - ba * h), h);
}


fn sdQuadCurve(p: vec2f, a: vec2f, b: vec2f, c: vec2f) -> vec2f {
    var p1: vec2f = mix(mix(a, b, 0.333), mix(b, c, 0.333), 0.333);
    var p2: vec2f = mix(mix(a, b, 0.667), mix(b, c, 0.667), 0.667);
    var s0: vec2f = sdSegment2D(p, a, p1);
    var s1: vec2f = sdSegment2D(p, p1, p2);
    var s2: vec2f = sdSegment2D(p, p2, c);
    var best: vec2f = vec2f(s0.x, s0.y * 0.333);
    if (s1.x < best.x) { best = vec2f(s1.x, 0.333 + s1.y * 0.333); }
    if (s2.x < best.x) { best = vec2f(s2.x, 0.667 + s2.y * 0.333); }
    return best;
}



fn voronoiEdge(x: vec2f) -> vec2f {
    var n: vec2f = floor(x);
    var f: vec2f = fract(x);

    var mg: vec2f; var mr: vec2f;
    var md: f32 = 8.0;
    var id: f32 = 0.0;

    for (var j: i32 = -1; j <= 1; j = j + 1) {
        for (var i: i32 = -1; i <= 1; i = i + 1) {
            var g: vec2f = vec2f(f32(i), f32(j));
            var o: vec2f = hash22(n + g);
            o = 0.14 + 0.72 * o;
            var r: vec2f = g + o - f;
            var d: f32 = dot(r, r);
            if (d < md) {
                md = d;
                mr = r;
                mg = g;
                id = hash21(n + g);
            }
        }
    }

    md = 8.0;
    for (var j: i32 = -1; j <= 1; j = j + 1) {
        for (var i: i32 = -1; i <= 1; i = i + 1) {
            var g: vec2f = mg + vec2f(f32(i), f32(j));
            var o: vec2f = hash22(n + g);
            o = 0.14 + 0.72 * o;
            var r: vec2f = g + o - f;
            if (dot(mr - r, mr - r) > 1e-5) {
                md = min(md, dot(0.5 * (mr + r), normalize(r - mr)));
            }
        }
    }
    return vec2f(md, id);
}






fn barkPlanSDF(xz: vec2f) -> f32 {
    var q: vec2f = xz;
    
    q = vec2f(q.x, q.y - 0.04 * sin(q.x * 1.8 + 0.4));
    var edgeNoise: f32 = (fbm2(xz * 2.6 + vec2f(3.1, 7.4)) - 0.5) * 0.11;
    var chipNoise: f32 = (noise2(xz * 8.5 + vec2f(1.2, 5.9)) - 0.5) * 0.025;
    var b: vec2f = vec2f(1.02, 0.64);
    var d: vec2f = abs(q) - b;
    var box: f32 = length(max(d, vec2f(0.0))) + min(max(d.x, d.y), 0.0) - 0.08;
    return box + edgeNoise + chipNoise;
}


fn barkArchY(xz: vec2f) -> f32 {
    var archZ: f32 = cos(clamp(xz.y * 1.62, -1.48, 1.48));
    var archX: f32 = 0.86 + 0.14 * cos(clamp(xz.x * 1.15, -1.48, 1.48));
    var undul: f32 = 0.024 * sin(xz.x * 2.4 + 0.5) * cos(xz.y * 2.9 - 0.3);
    return 0.075 + 0.275 * archZ * archX + undul;
}


fn barkRelief(xz: vec2f) -> f32 {
    var warp: vec2f = vec2f(
        fbm2(xz * 2.1 + vec2f(4.2, 1.7)) - 0.5,
        fbm2(xz * 2.5 + vec2f(8.1, 6.3)) - 0.5
    );
    var p: vec2f = xz + warp * vec2f(0.08, 0.09);

    
    var ridge1: f32 = abs(sin(p.y * 14.5 + fbm2(vec2f(p.x * 2.4, p.y * 5.0)) * 3.4));
    var fissure1: f32 = smoothstep(0.0, 0.36, ridge1);

    
    var ridge2: f32 = abs(sin(p.y * 31.0 + fbm2(vec2f(p.x * 5.2, p.y * 9.5)) * 2.8));
    var fissure2: f32 = smoothstep(0.0, 0.45, ridge2);

    
    var crack: f32 = fbm2(vec2f(p.x * 6.5, p.y * 3.5));
    var plates: f32 = smoothstep(0.25, 0.78, crack);

    var h: f32 = -0.028 * (1.0 - fissure1)
              - 0.011 * (1.0 - fissure2)
              + 0.012 * (plates - 0.5);
    return h;
}

fn barkHeight(xz: vec2f) -> f32 {
    return barkArchY(xz) + barkRelief(xz);
}

fn mapBark(p: vec3f) -> f32 {
    var h: f32 = barkHeight(p.xz);
    var dTop: f32 = (p.y - h) * 0.58;
    var dBot: f32 = -p.y;
    var plan: f32 = barkPlanSDF(p.xz);
    
    var dSide: f32 = (plan - 0.035 * (1.0 - smoothstep(0.0, 0.22, p.y))) * 0.72;
    var d: f32 = smax(dTop, dSide, 0.042);
    d = smax(d, dBot, 0.012);
    return d;
}





struct SlimeField {
    sdf: f32,
    thickness: f32,
    flowPhase: f32,
    fanMask: f32,
    prox2D: f32,
};



fn colonyEnvelope(xz: vec2f, openAmt: f32, radFromOrigin: ptr<function, f32>) -> vec2f {
    var origin: vec2f = vec2f(-0.62, 0.06);
    var rel: vec2f = xz - origin;
    (*radFromOrigin) = length(rel);
    var ang: f32 = atan2(rel.y, rel.x);

    
    var dirBias: f32 = 0.55 + 0.45 * cos(ang * 0.85 - 0.08);
    
    var macroLobes: f32 = 0.14 * sin(ang * 3.0 + 0.65)
                     + 0.08 * cos(ang * 5.0 - 0.9)
                     + 0.05 * sin(ang * 2.0 - 0.4);

    
    var warpN: f32 = fbm2(xz * 5.0 + vec2f(2.3, 9.1)) - 0.5;
    var ruffles: f32 = 0.026 * sin(ang * 18.0 + warpN * 4.2)
                  + 0.011 * cos(ang * 32.0 - warpN * 3.0);

    
    var baseReach: f32 = mix(0.62, 1.38, openAmt);
    var reach: f32 = baseReach * dirBias + macroLobes * (0.65 + 0.45 * openAmt) + ruffles + warpN * 0.09;

    
    var barkEdge: f32 = barkPlanSDF(xz) + 0.11;
    var dColony: f32 = smax((*radFromOrigin) - reach, barkEdge, 0.09);

    return vec2f(dColony, ruffles);
}

fn evalSlime(p: vec3f) -> SlimeField {
    var sf: SlimeField;
    var xz: vec2f = p.xz;
    var openAmt: f32 = clamp(u.open, 0.0, 1.0);
    var hBark: f32 = barkHeight(xz);
    var dy: f32 = p.y - hBark;

    var radOrg: f32 = 0.0;
    var env: vec2f = colonyEnvelope(xz, openAmt, &radOrg);
    var dCol: f32 = env.x;
    var ruffles: f32 = env.y;

    
    var waveMain: f32 = sin(radOrg * 15.0 - u.time * 2.6) * 0.5 + 0.5;
    var waveCounter: f32 = sin(radOrg * 9.0 + u.time * 1.7 + 1.2) * 0.5 + 0.5;
    var pulse: f32 = mix(waveMain, waveCounter, 0.28);

    
    var vWarp: vec2f = vec2f(
        fbm2(xz * 3.6 + vec2f(1.4, 5.2)) - 0.5,
        fbm2(xz * 3.6 + vec2f(7.8, 2.1)) - 0.5
    ) * 0.085;
    var wp: vec2f = xz + vWarp;

    
    
    var g: f32 = mix(0.55, 1.0, openAmt);
    var org: vec2f = vec2f(-0.62, 0.06);

    var dTrunk: f32 = 1e5;
    var trunkR: f32 = 0.022;
    var trunkFlow: f32 = radOrg;

    
    {
        var c: vec2f = sdQuadCurve(wp, org, vec2f(-0.18, 0.18), mix(org, vec2f(0.52, 0.16), g));
        var r: f32 = mix(0.030, 0.011, c.y) * (0.93 + 0.14 * pulse);
        var d: f32 = c.x - r;
        if (d < dTrunk) { dTrunk = d; trunkR = r; trunkFlow = c.y * 1.2; }
    }
    
    {
        var c: vec2f = sdQuadCurve(wp, org, vec2f(-0.12, -0.14), mix(org, vec2f(0.46, -0.22), g));
        var r: f32 = mix(0.028, 0.010, c.y) * (0.93 + 0.14 * pulse);
        var d: f32 = c.x - r;
        dTrunk = smin(dTrunk, d, 0.018);
        if (d < dTrunk + 0.01) { trunkR = max(trunkR, r); }
    }
    
    {
        var c: vec2f = sdQuadCurve(wp, vec2f(-0.34, 0.14), vec2f(-0.08, 0.34), mix(vec2f(-0.34, 0.14), vec2f(0.28, 0.42), g));
        var r: f32 = mix(0.020, 0.0085, c.y) * (0.94 + 0.12 * pulse);
        var d: f32 = c.x - r;
        dTrunk = smin(dTrunk, d, 0.016);
    }
    
    {
        var c: vec2f = sdQuadCurve(wp, vec2f(-0.02, 0.14), vec2f(0.24, 0.04), mix(vec2f(-0.02, 0.14), vec2f(0.68, -0.02), g));
        var r: f32 = mix(0.021, 0.008, c.y) * (0.94 + 0.12 * pulse);
        var d: f32 = c.x - r;
        dTrunk = smin(dTrunk, d, 0.016);
    }
    
    {
        var c: vec2f = sdQuadCurve(wp, vec2f(-0.14, -0.12), vec2f(0.14, -0.30), mix(vec2f(-0.14, -0.12), vec2f(0.54, -0.34), g));
        var r: f32 = mix(0.018, 0.0075, c.y) * (0.94 + 0.12 * pulse);
        var d: f32 = c.x - r;
        dTrunk = smin(dTrunk, d, 0.015);
    }
    
    {
        var c: vec2f = sdQuadCurve(wp, vec2f(0.06, 0.14), vec2f(0.12, -0.04), vec2f(0.04, -0.18));
        var r: f32 = 0.0135 * (0.94 + 0.12 * pulse);
        var d: f32 = c.x - r;
        dTrunk = smin(dTrunk, d, 0.014);
    }
    
    {
        var c: vec2f = sdQuadCurve(wp, org, vec2f(-0.74, -0.12), mix(org, vec2f(-0.82, -0.28), g));
        var r: f32 = mix(0.019, 0.008, c.y) * (0.94 + 0.12 * pulse);
        var d: f32 = c.x - r;
        dTrunk = smin(dTrunk, d, 0.015);
    }
    
    {
        var dHub: f32 = length(wp - org) - 0.055;
        dTrunk = smin(dTrunk, dHub, 0.025);
    }

    
    dTrunk = smax(dTrunk, dCol + 0.01, 0.03);

    
    
    var radialDir: vec2f = normalize(xz - org + vec2f(1e-4));
    var flowWarp: vec2f = wp + radialDir * (0.04 * sin(radOrg * 8.0)) + vWarp * 0.6;

    
    var vMed: vec2f = voronoiEdge(flowWarp * 5.6 + vec2f(2.1, 4.7));
    var medWidth: f32 = mix(0.0125, 0.0072, clamp(radOrg * 0.72, 0.0, 1.0)) * (0.93 + 0.14 * pulse);
    var dMed: f32 = vMed.x / 5.6 - medWidth;
    
    dMed = smax(dMed, dCol + 0.015, 0.025);

    
    var vFine: vec2f = voronoiEdge(flowWarp * 11.8 + vec2f(8.3, 1.9));
    var fineZone: f32 = smoothstep(0.18, 0.65, radOrg) * smoothstep(0.02, -0.18, dCol);
    var fineWidth: f32 = mix(0.0042, 0.0068, fineZone) * (0.95 + 0.10 * pulse);
    var dFine: f32 = vFine.x / 11.8 - fineWidth;
    dFine = smax(dFine, dCol + 0.008, 0.02);

    
    var dVein2D: f32 = smin(dTrunk, dMed, 0.014);
    dVein2D = smin(dVein2D, dFine, 0.008);

    
    var rTube: f32 = 0.0095;
    rTube = mix(rTube, 0.014, smoothstep(0.018, -0.004, dMed));
    rTube = mix(rTube, trunkR, smoothstep(0.022, -0.005, dTrunk));
    rTube *= (0.93 + 0.14 * pulse);

    
    
    var tubeD2: f32 = max(dVein2D + rTube, 0.0);
    var dTube3D: f32 = length(vec2f(tubeD2, (dy - rTube * 0.42) * 1.12)) - rTube;

    
    
    var fanBand: f32 = smoothstep(-0.18, -0.035, dCol) * smoothstep(0.015, -0.012, dCol);
    
    var angOrg: f32 = atan2(xz.y - org.y, xz.x - org.x);
    var microRibs: f32 = 0.5 + 0.5 * sin(angOrg * 54.0 + fbm2(xz * 12.0) * 4.5);
    var fanThick: f32 = (0.009 + 0.0045 * microRibs + 0.003 * smoothstep(-0.04, -0.008, dCol))
                   * smoothstep(-0.20, -0.05, dCol);

    
    var dFanEdge: f32 = max(dCol, -(dCol + 0.16));
    var dFan3D: f32 = length(vec2f(max(dFanEdge, 0.0), max(dy - fanThick, 0.0)))
                 + min(max(dFanEdge, dy - fanThick), 0.0) - 0.0045;
    
    dFan3D = max(dFan3D, -dy - 0.008);

    
    var dSlime: f32 = smin(dTube3D, dFan3D, 0.010);

    
    dSlime = smax(dSlime, -p.y + 0.003, 0.008);

    sf.sdf = dSlime * 0.55;
    sf.thickness = clamp(max(rTube * 2.0, fanThick * 1.6) / 0.055, 0.0, 1.0);
    sf.flowPhase = trunkFlow;
    sf.fanMask = clamp(fanBand * (1.0 - smoothstep(0.005, -0.012, dTrunk)), 0.0, 1.0);
    sf.prox2D = min(max(dVein2D, 0.0), max(dCol, 0.0));
    return sf;
}





fn mapHero(p: vec3f) -> f32 {
    
    var dBox: f32 = sdBox(p - vec3f(0.0, 0.26, 0.0), vec3f(1.26, 0.34, 0.86));
    if (dBox > 0.08) { return dBox; }

    var dBark: f32 = mapBark(p);
    var dSlime: f32 = evalSlime(p).sdf;
    return smin(dBark, dSlime, 0.0045);
}

fn map(p: vec3f) -> f32 {
    return min(p.y, mapHero(p));
}


fn calcNormal(p: vec3f) -> vec3f {
    const e: f32 = 0.0006;
    const k: vec2f = vec2f(1.0, -1.0);
    return normalize(
        k.xyy * map(p + k.xyy * e) +
        k.yyx * map(p + k.yyx * e) +
        k.yxy * map(p + k.yxy * e) +
        k.xxx * map(p + k.xxx * e)
    );
}


fn softShadow(ro: vec3f, rd: vec3f, tMax: f32, k: f32) -> f32 {
    var res: f32 = 1.0;
    var t: f32 = 0.025;
    for (var i: i32 = 0; i < 64; i = i + 1) {
        var h: f32 = mapHero(ro + rd * t);
        res = min(res, k * h / t);
        if (res < 0.002 || t > tMax) { break; }
        t += max(h, 0.015);
    }
    return clamp(res, 0.0, 1.0);
}


fn calcAO(p: vec3f, n: vec3f) -> f32 {
    var occ: f32 = 0.0;
    var sca: f32 = 1.0;
    for (var i: i32 = 0; i < 5; i = i + 1) {
        var h: f32 = 0.012 + 0.032 * f32(i);
        var d: f32 = map(p + n * h);
        occ += (h - d) * sca;
        sca *= 0.68;
    }
    return clamp(1.0 - 2.4 * occ, 0.12, 1.0);
}





fn studioEnv(rd: vec3f, lightMode: i32) -> vec3f {
    
    var up: f32 = clamp(rd.y, 0.0, 1.0);
    var baseCol: vec3f = mix(vec3f(0.11, 0.115, 0.125), vec3f(0.24, 0.25, 0.27), pow(up, 0.65));

    
    var sb1Dir: vec3f = normalize(vec3f(-0.35, 0.88, 0.32));
    var sb1: f32 = smoothstep(0.76, 0.94, dot(rd, sb1Dir));

    
    var sb2Dir: vec3f = normalize(vec3f(0.78, 0.42, 0.45));
    var sb2: f32 = smoothstep(0.80, 0.96, dot(rd, sb2Dir));

    
    var sb3Dir: vec3f = normalize(vec3f(0.18, 0.55, -0.82));
    var sb3: f32 = smoothstep(0.84, 0.97, dot(rd, sb3Dir));

    
    var negFlagL: f32 = smoothstep(0.58, 0.82, dot(rd, normalize(vec3f(-0.92, 0.12, -0.35))));
    var negFlagR: f32 = smoothstep(0.65, 0.88, dot(rd, normalize(vec3f(0.92, 0.08, -0.32))));

    var env: vec3f = baseCol;
    if (lightMode == 0) {
        env += sb1 * vec3f(1.65, 1.58, 1.48);
        env += sb2 * vec3f(0.65, 0.74, 0.88);
        env += sb3 * vec3f(1.25, 1.15, 0.98);
    } else if (lightMode == 1) {
        
        env = vec3f(mix(0.16, 0.32, pow(up, 0.65)));
        env += sb1 * vec3f(1.45);
        env += sb2 * vec3f(0.72);
        env += sb3 * vec3f(0.95);
    } else if (lightMode == 2) {
        
        var sbGraze: vec3f = normalize(vec3f(-0.92, 0.26, 0.28));
        var sbG: f32 = smoothstep(0.82, 0.96, dot(rd, sbGraze));
        env = mix(vec3f(0.08, 0.085, 0.095), vec3f(0.18, 0.19, 0.21), pow(up, 0.7));
        env += sbG * vec3f(2.15, 1.98, 1.75);
        env += sb2 * vec3f(0.42, 0.48, 0.58);
    } else {
        
        env = mix(vec3f(0.09, 0.095, 0.105), vec3f(0.20, 0.21, 0.23), pow(up, 0.7));
        env += sb3 * vec3f(2.55, 2.32, 1.95);
        env += sb1 * vec3f(0.55, 0.58, 0.64);
    }

    
    env *= (1.0 - 0.68 * negFlagL) * (1.0 - 0.55 * negFlagR);
    return env;
}


fn D_GGX(NoH: f32, a: f32) -> f32 {
    var a2: f32 = a * a;
    var d: f32 = (NoH * a2 - NoH) * NoH + 1.0;
    return a2 / (PI * d * d + 1e-6);
}

fn V_SmithGGX(NoV: f32, NoL: f32, a: f32) -> f32 {
    var a2: f32 = a * a;
    var gv: f32 = NoL * sqrt(NoV * NoV * (1.0 - a2) + a2);
    var gl: f32 = NoV * sqrt(NoL * NoL * (1.0 - a2) + a2);
    return 0.5 / (gv + gl + 1e-5);
}

fn F_Schlick(VoH: f32, f0: vec3f) -> vec3f {
    return f0 + (1.0 - f0) * pow(clamp(1.0 - VoH, 0.0, 1.0), 5.0);
}

fn evalBRDF(N: vec3f, V: vec3f, L: vec3f, albedo: vec3f, rough: f32, f0: vec3f, wrap: f32) -> vec3f {
    var H: vec3f = normalize(V + L);
    var NoV: f32 = max(dot(N, V), 0.001);
    var NoL: f32 = max(dot(N, L), 0.0);
    var NoH: f32 = max(dot(N, H), 0.0);
    var VoH: f32 = max(dot(V, H), 0.0);

    var diffWrap: f32 = clamp((dot(N, L) + wrap) / (1.0 + wrap), 0.0, 1.0);
    var diff: vec3f = (albedo / PI) * diffWrap;

    var a: f32 = max(rough * rough, 0.004);
    var D: f32 = D_GGX(NoH, a);
    var G: f32 = V_SmithGGX(NoV, NoL, a);
    var F: vec3f = F_Schlick(VoH, f0);
    var spec: vec3f = D * G * F * NoL;

    return diff * (1.0 - F) + spec;
}


fn acesToneMap(x: vec3f) -> vec3f {
    const a: f32 = 2.51;
    const b: f32 = 0.03;
    const c: f32 = 2.43;
    const d: f32 = 0.59;
    const e: f32 = 0.14;
    return clamp((x * (a * x + b)) / (x * (c * x + d) + e), vec3f(0.0), vec3f(1.0));
}

fn luma(c: vec3f) -> f32 {
    return dot(c, vec3f(0.2126, 0.7152, 0.0722));
}





fn shade(p: vec3f, ro: vec3f, rd: vec3f, t: f32) -> vec3f {
    var V: vec3f = -rd;
    var dHero: f32 = mapHero(p);
    var isBench: bool = (p.y <= dHero + 0.001);

    var N: vec3f = select(calcNormal(p), vec3f(0.0, 1.0, 0.0), isBench);
    var ao: f32 = calcAO(p, N);

    
    var keyDir: vec3f; var keyCol: vec3f; var fillDir: vec3f; var fillCol: vec3f; var rimDir: vec3f; var rimCol: vec3f;
    var shadowSoft: f32 = 14.0;

    if (u.light_mode == 0) {
        
        keyDir  = normalize(vec3f(-0.62, 0.84, 0.52));
        keyCol  = vec3f(2.45, 2.36, 2.20);
        fillDir = normalize(vec3f(0.80, 0.48, 0.36));
        fillCol = vec3f(0.68, 0.76, 0.88);
        rimDir  = normalize(vec3f(0.28, 0.58, -0.82));
        rimCol  = vec3f(1.55, 1.44, 1.24);
    } else if (u.light_mode == 1) {
        
        keyDir  = normalize(vec3f(-0.58, 0.85, 0.55));
        keyCol  = vec3f(2.25);
        fillDir = normalize(vec3f(0.78, 0.50, 0.38));
        fillCol = vec3f(0.80);
        rimDir  = normalize(vec3f(0.25, 0.60, -0.80));
        rimCol  = vec3f(1.15);
    } else if (u.light_mode == 2) {
        
        keyDir  = normalize(vec3f(-0.92, 0.25, 0.30));
        keyCol  = vec3f(3.10, 2.86, 2.52);
        fillDir = normalize(vec3f(0.65, 0.70, 0.30));
        fillCol = vec3f(0.45, 0.52, 0.62);
        rimDir  = normalize(vec3f(0.45, 0.35, -0.82));
        rimCol  = vec3f(0.95, 0.90, 0.82);
        shadowSoft = 18.0;
    } else {
        
        keyDir  = normalize(vec3f(0.14, 0.46, -0.88));
        keyCol  = vec3f(3.20, 2.95, 2.55);
        fillDir = normalize(vec3f(-0.48, 0.72, 0.65));
        fillCol = vec3f(0.72, 0.78, 0.86);
        rimDir  = normalize(vec3f(0.75, 0.52, -0.40));
        rimCol  = vec3f(1.35, 1.22, 1.02);
        shadowSoft = 12.0;
    }

    
    var shKey: f32 = softShadow(p + N * 0.014, keyDir, 4.5, shadowSoft);

    var col: vec3f = vec3f(0.0);

    if (isBench) {
        
        var grain: f32 = fbm2(p.xz * 7.5) * 0.035 + noise2(p.xz * 32.0) * 0.012;
        var benchCol: vec3f = vec3f(0.175, 0.180, 0.192) + grain - 0.02;
        
        var pool: f32 = exp(-dot(p.xz, p.xz) * 0.14);
        benchCol *= mix(0.62, 1.12, pool);
        if (u.light_mode == 1) { benchCol = vec3f(luma(benchCol)); }

        var rough: f32 = 0.48 + 0.12 * noise2(p.xz * 9.0);
        var f0: vec3f = vec3f(0.035);

        col += evalBRDF(N, V, keyDir, benchCol, rough, f0, 0.0) * keyCol * shKey;
        col += evalBRDF(N, V, fillDir, benchCol, rough, f0, 0.0) * fillCol * (0.4 + 0.6 * ao);
        col += evalBRDF(N, V, rimDir, benchCol, rough, f0, 0.0) * rimCol * (0.3 + 0.7 * ao);

        
        var R: vec3f = reflect(-V, N);
        var env: vec3f = studioEnv(R, u.light_mode);
        var F: vec3f = F_Schlick(max(dot(N, V), 0.0), f0);
        col += benchCol * studioEnv(N, u.light_mode) * 0.28 * ao;
        col += env * F * (1.0 - rough) * 0.35 * ao;

        
        if (u.light_mode != 1) {
            var bounce: f32 = exp(-dot(p.xz, p.xz) * 0.85) * (1.0 - shKey * 0.4);
            col += vec3f(0.045, 0.032, 0.004) * bounce * ao;
        }
    } else {
        
        var dBark: f32 = mapBark(p);
        var sf: SlimeField = evalSlime(p);
        var slimeMask: f32 = smoothstep(0.004, -0.003, sf.sdf - dBark);

        
        var relief: f32 = barkRelief(p.xz);
        var microGrain: f32 = fbm2Fine(vec2f(p.x * 16.0, p.z * 42.0));
        var mossPatch: f32 = smoothstep(0.62, 0.84, fbm2(p.xz * 3.8 + vec2f(5.1, 2.7)))
                        * smoothstep(-0.024, -0.004, relief);

        var barkDark: vec3f = vec3f(0.038, 0.027, 0.021);
        var barkMid: vec3f = vec3f(0.115, 0.082, 0.058);
        var barkRidg: vec3f = vec3f(0.165, 0.122, 0.088);
        var barkCol: vec3f = mix(barkDark, barkMid, smoothstep(-0.032, 0.004, relief));
        barkCol = mix(barkCol, barkRidg, smoothstep(0.002, 0.016, relief) * microGrain);
        barkCol = mix(barkCol, vec3f(0.068, 0.085, 0.045), mossPatch * 0.38);

        
        var wetHalo: f32 = exp(-sf.prox2D * 18.0);
        barkCol *= mix(1.0, 0.62, wetHalo);
        var barkRough: f32 = mix(0.56, 0.14, wetHalo);
        barkRough = mix(barkRough, 0.32, smoothstep(0.002, -0.022, relief));

        
        
        var streamWave: f32 = 0.5 + 0.5 * sin(sf.flowPhase * 14.0 - u.time * 2.8);
        var microMottle: f32 = fbm2(p.xz * 26.0 + vec2f(u.time * 0.08, -u.time * 0.05));

        var slimeDeep: vec3f = vec3f(0.76, 0.44, 0.015);  
        var slimeGold: vec3f = vec3f(0.96, 0.72, 0.035);  
        var slimeLemon: vec3f = vec3f(1.00, 0.86, 0.16);   

        var slimeCol: vec3f = mix(slimeGold, slimeDeep, sf.thickness * 0.52);
        slimeCol = mix(slimeCol, slimeLemon, sf.fanMask * 0.65);
        slimeCol *= (0.92 + 0.14 * streamWave + 0.06 * (microMottle - 0.5));

        
        var albedo: vec3f = mix(barkCol, slimeCol, slimeMask);
        var rough: f32 = mix(barkRough, mix(0.11, 0.16, sf.fanMask), slimeMask);
        var f0: vec3f = mix(vec3f(0.032), vec3f(0.044), slimeMask);
        var wrap: f32 = mix(0.06, 0.42, slimeMask);

        if (u.light_mode == 1) {
            albedo = vec3f(luma(albedo));
        }

        
        col += evalBRDF(N, V, keyDir, albedo, rough, f0, wrap) * keyCol * shKey;
        col += evalBRDF(N, V, fillDir, albedo, rough, f0, wrap) * fillCol * (0.45 + 0.55 * ao);
        col += evalBRDF(N, V, rimDir, albedo, rough, f0, wrap) * rimCol * (0.35 + 0.65 * ao);

        
        if (slimeMask > 0.01) {
            var sssTint: vec3f = mix(vec3f(1.00, 0.78, 0.14), vec3f(0.98, 0.48, 0.02), sf.thickness * 0.7);
            if (u.light_mode == 1) { sssTint = vec3f(luma(sssTint)); }

            var thinFactor: f32 = mix(1.0, 0.48, sf.thickness) + 0.45 * sf.fanMask;

            
            var backKey: f32 = pow(clamp(dot(V, -keyDir + N * 0.42), 0.0, 1.0), 2.8);
            var backRim: f32 = pow(clamp(dot(V, -rimDir + N * 0.45), 0.0, 1.0), 2.4);
            var sssStrength: f32 = select(0.72, 1.45, (u.light_mode == 3));

            var sss: vec3f = sssTint * thinFactor * sssStrength * (
                backKey * keyCol * (0.35 + 0.65 * shKey) +
                backRim * rimCol * 0.85 +
                0.18 * (0.6 + 0.4 * streamWave) * (keyCol * 0.25 + fillCol * 0.35)
            );
            col += sss * slimeMask;

            
            var coatRough: f32 = 0.075;
            var R: vec3f = reflect(-V, N);
            var envCoat: vec3f = studioEnv(R, u.light_mode);
            var NoV: f32 = max(dot(N, V), 0.001);
            var fresnel: f32 = 0.04 + 0.96 * pow(1.0 - NoV, 4.5);

            
            var Hk: vec3f = normalize(V + keyDir);
            var Hr: vec3f = normalize(V + rimDir);
            var specCoatK: f32 = D_GGX(max(dot(N, Hk), 0.0), coatRough * coatRough) * 0.04 * max(dot(N, keyDir), 0.0) * shKey;
            var specCoatR: f32 = D_GGX(max(dot(N, Hr), 0.0), coatRough * coatRough) * 0.035 * max(dot(N, rimDir), 0.0);

            col += (envCoat * fresnel * 0.95 + specCoatK * keyCol + specCoatR * rimCol) * slimeMask;
        }

        
        var R: vec3f = reflect(-V, N);
        var envRefl: vec3f = studioEnv(R, u.light_mode);
        var envDiff: vec3f = studioEnv(N, u.light_mode);
        var F: vec3f = F_Schlick(max(dot(N, V), 0.0), f0);

        col += albedo * envDiff * mix(0.32, 0.42, slimeMask) * ao;
        col += envRefl * F * (1.0 - rough) * mix(0.55, 0.25, slimeMask) * ao;
    }

    
    var fog: f32 = 1.0 - exp(-max(t - 5.8, 0.0) * 0.16);
    var bgCol: vec3f = studioEnv(rd, u.light_mode) * 0.48;
    col = mix(col, bgCol, clamp(fog, 0.0, 0.85));
    return col;
}





@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let frag_xy = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    var uv: vec2f = (frag_xy - 0.5 * u.res.xy) / u.res.y;

    
    var ro: vec3f; var ta: vec3f;
    var focal: f32;
    if (u.cam_mode == 1) {
        ro = vec3f(0.18, 1.15, 1.52);
        ta = vec3f(0.06, 0.28, 0.00);
        focal = 1.68;
    } else {
        ro = vec3f(-0.04, 2.45, 4.15);
        ta = vec3f(-0.02, 0.14, 0.00);
        focal = 1.60;
    }

    var cw: vec3f = normalize(ta - ro);
    var cu: vec3f = normalize(cross(cw, vec3f(0.0, 1.0, 0.0)));
    var cv: vec3f = cross(cu, cw);
    var rd: vec3f = normalize(uv.x * cu + uv.y * cv + focal * cw);

    
    var t: f32 = 0.0;
    var tMax: f32 = 14.0;
    var hit: bool = false;
    for (var i: i32 = 0; i < 220; i = i + 1) {
        var p: vec3f = ro + rd * t;
        var d: f32 = map(p);
        if (d < 0.00045 * max(1.0, t * 0.25)) {
            hit = true;
            break;
        }
        t += select(d * 0.85, d * 0.45, (d < 0.22));
        if (t > tMax) { break; }
    }

    var col: vec3f;
    if (hit) {
        col = shade(ro + rd * t, ro, rd, t);
    } else {
        col = studioEnv(rd, u.light_mode) * 0.48;
    }

    
    var vig: f32 = 1.0 - 0.16 * dot(uv, uv);
    col *= vig;

    
    var exposure: f32 = select(1.04, 0.96, (u.light_mode == 3));
    col = acesToneMap(col * exposure);

    
    if (u.light_mode == 1) {
        col = vec3f(luma(col));
    }

    
    col = pow(max(col, vec3f(0.0)), vec3f(1.0 / 2.2));
    col = col * 0.93 + 0.032;

    return vec4f(clamp(col, vec3f(0.0), vec3f(1.0)), 1.0);
}
