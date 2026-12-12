// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Ported from fungi_marine/lib/09_iridescent_wet_algal_biofilm.glsl to WGSL for tools/wgsl.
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

fn hash11(p_in: f32) -> f32 {
    var p = p_in;
    p = fract(p * 0.1031);
    p *= p + 33.33;
    p *= p + p;
    return fract(p);
}

fn hash13(p3_in: vec3f) -> f32 {
    var p3 = p3_in;
    p3 = fract(p3 * 0.1031);
    p3 += dot(p3, p3.zyx + 31.32);
    return fract((p3.x + p3.y) * p3.z);
}

fn hash33(p3_in: vec3f) -> vec3f {
    var p3 = p3_in;
    p3 = fract(p3 * vec3f(0.1031, 0.1030, 0.0973));
    p3 += dot(p3, p3.yxz + 33.33);
    return fract((p3.xxy + p3.yxx) * p3.zyx);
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

    var nx00: f32 = mix(n000, n100, uu.x);
    var nx10: f32 = mix(n010, n110, uu.x);
    var nx01: f32 = mix(n001, n101, uu.x);
    var nx11: f32 = mix(n011, n111, uu.x);

    var nxy0: f32 = mix(nx00, nx10, uu.y);
    var nxy1: f32 = mix(nx01, nx11, uu.y);
    return mix(nxy0, nxy1, uu.z);
}

fn fbm3(p_in: vec3f) -> f32 {
    var p = p_in;
    var v: f32 = 0.0;
    var a: f32 = 0.5;
    var rot: mat3x3f = mat3x3f(
         0.80,  0.60,  0.00,
        -0.60,  0.80,  0.00,
         0.00,  0.00,  1.00
    );
    for (var i: i32 = 0; i < 4; i = i + 1) {
        v += a * noise3(p);
        p = rot * p * 2.03 + vec3f(13.7, 7.3, 19.1);
        a *= 0.5;
    }
    return v;
}

fn fbm3Hi(p_in: vec3f) -> f32 {
    var p = p_in;
    var v: f32 = 0.0;
    var a: f32 = 0.5;
    var rot: mat3x3f = mat3x3f(
         0.80,  0.00,  0.60,
         0.00,  1.00,  0.00,
        -0.60,  0.00,  0.80
    );
    for (var i: i32 = 0; i < 5; i = i + 1) {
        v += a * noise3(p);
        p = rot * p * 2.11 + vec3f(5.2, 11.4, 3.7);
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




fn getOpen() -> f32 {
    return clamp(u.open, 0.0, 1.0);
}


fn evalBiofilmField(p: vec3f) -> vec2f {
    var openVal: f32 = getOpen();

    
    var q: vec3f = p;
    q = vec3f(q.x, q.y * 0.72, q.z);
    var drift: f32 = fbm3(q * 2.4 + vec3f(0.0, 1.2, 0.0));
    var warped: vec3f = p + vec3f(0.16, -0.22, 0.16) * (drift - 0.5);

    
    var lobe1: f32 = fbm3(warped * 3.1 + vec3f(2.3, 0.7, 4.1));
    var lobe2: f32 = fbm3(warped * 6.4 + vec3f(7.1, 3.3, 1.9));
    var streak: f32 = noise3(vec3f(warped.x * 5.5, warped.y * 1.9 + lobe1 * 1.4, warped.z * 5.5));

    
    var heightBias: f32 = smoothstep(0.04, 0.55, p.y);
    var rawMask: f32 = heightBias * 0.72 + lobe1 * 0.55 + streak * 0.22 - 0.36;
    rawMask += mix(-0.08, 0.16, openVal);

    var coverage: f32 = smoothstep(0.06, 0.36, rawMask);

    
    var pool: f32 = smoothstep(0.18, 0.78, rawMask) * (0.55 + 0.45 * lobe2);
    var thickness: f32 = mix(0.012, 0.046, openVal) * (0.22 * coverage + 0.78 * pool);

    
    var baseMeniscus: f32 = smoothstep(0.12, 0.0, p.y) * smoothstep(1.15, 0.55, length(p.xz));
    thickness += baseMeniscus * mix(0.008, 0.022, openVal);
    coverage = clamp(coverage + baseMeniscus * 0.55, 0.0, 1.0);

    return vec2f(coverage, thickness);
}




fn mapStoneBase(p: vec3f) -> f32 {
    
    var q: vec3f = p - vec3f(0.0, 0.39, 0.0);

    
    q = vec3f(q.x, q.y, q.z + 0.08 * sin(q.x * 1.9 + 0.4));
    q = vec3f(q.x, q.y + 0.04 * cos(q.x * 2.2 - q.z * 1.5), q.z);
    q = vec3f(q.x * 1.0 + 0.09 * q.z, q.y, q.z);

    var r: vec3f = vec3f(0.96, 0.44, 0.74);
    var k0: f32 = length(q / r);
    var k1: f32 = length(q / (r * r));
    var dEllip: f32 = k0 * (k0 - 1.0) / max(k1, 1e-4);

    
    var macroWave: f32 = (fbm3(p * 1.75 + vec3f(1.4, 0.2, 2.8)) - 0.5) * 0.055;
    
    var strata: f32 = sin(p.y * 19.0 + p.x * 5.0 + macroWave * 28.0) * 0.0025;

    var d: f32 = dEllip + macroWave + strata;

    
    d = smax(d, -p.y, 0.085);
    return d;
}

fn mapHero(p: vec3f) -> f32 {
    var dStone: f32 = mapStoneBase(p);

    
    if (dStone > 0.22) {
        return dStone;
    }

    var bio: vec2f = evalBiofilmField(p);
    var cov: f32 = bio.x;
    var thick: f32 = bio.y;

    
    var gelWave: f32 = (noise3(p * 8.5 + vec3f(0.0, u.time * 0.03, 0.0)) - 0.5) * 0.0085;
    var fineRipple: f32 = (noise3(p * 19.0 + vec3f(2.1, 0.0, 3.7)) - 0.5) * 0.0024;

    
    var openVal: f32 = getOpen();
    var blisterScale: f32 = mix(18.0, 24.0, openVal);
    var bp: vec3f = p * blisterScale;
    var bi: vec3f = floor(bp);
    var bf: vec3f = fract(bp);
    var rnd: vec3f = hash33(bi);
    var bDist: f32 = length(bf - (0.25 + 0.5 * rnd));
    var bPresent: f32 = step(mix(0.68, 0.34, openVal), rnd.z);
    var blister: f32 = bPresent * smoothstep(0.32, 0.05, bDist) * 0.0042 * cov;

    
    var baseFlare: f32 = smoothstep(0.11, 0.0, p.y) * 0.018 * mix(0.6, 1.35, openVal);

    var dBio: f32 = dStone - thick - (gelWave + fineRipple) * cov - blister - baseFlare;

    
    dBio = smax(dBio, -p.y, 0.012);
    return dBio;
}

fn mapScene(p: vec3f) -> f32 {
    var dHero: f32 = mapHero(p);
    return min(dHero, p.y);
}


fn calcNormal(p: vec3f) -> vec3f {
    const h: f32 = 0.0008;
    const k: vec2f = vec2f(1.0, -1.0);
    return normalize(
        k.xyy * mapScene(p + k.xyy * h) +
        k.yyx * mapScene(p + k.yyx * h) +
        k.yxy * mapScene(p + k.yxy * h) +
        k.xxx * mapScene(p + k.xxx * h)
    );
}

fn calcHeroNormal(p: vec3f) -> vec3f {
    const h: f32 = 0.0008;
    const k: vec2f = vec2f(1.0, -1.0);
    return normalize(
        k.xyy * mapHero(p + k.xyy * h) +
        k.yyx * mapHero(p + k.yyx * h) +
        k.yxy * mapHero(p + k.yxy * h) +
        k.xxx * mapHero(p + k.xxx * h)
    );
}




fn raymarchScene(ro: vec3f, rd: vec3f, tMax: f32) -> f32 {
    var t: f32 = 0.0;
    for (var i: i32 = 0; i < 128; i = i + 1) {
        var p: vec3f = ro + rd * t;
        var h: f32 = mapScene(p);
        if (h < 0.00045) { return t; }
        t += h * 0.85;
        if (t > tMax) { break; }
    }
    return -1.0;
}

fn raymarchHero(ro: vec3f, rd: vec3f, tMax: f32) -> f32 {
    var t: f32 = 0.01;
    for (var i: i32 = 0; i < 84; i = i + 1) {
        var p: vec3f = ro + rd * t;
        var h: f32 = mapHero(p);
        if (h < 0.0006) { return t; }
        t += h * 0.85;
        if (t > tMax) { break; }
    }
    return -1.0;
}


fn calcSoftShadow(p: vec3f, N: vec3f, L: vec3f, tMax: f32, k: f32) -> f32 {
    var ro: vec3f = p + N * 0.014;
    var res: f32 = 1.0;
    var t: f32 = 0.025;
    for (var i: i32 = 0; i < 48; i = i + 1) {
        var h: f32 = mapHero(ro + L * t);
        if (h < 0.0005) { return 0.0; }
        res = min(res, k * h / t);
        t += max(h, 0.015);
        if (t > tMax) { break; }
    }
    return clamp(res, 0.0, 1.0);
}

fn calcAO(p: vec3f, N: vec3f) -> f32 {
    var occ: f32 = 0.0;
    var sca: f32 = 1.0;
    for (var i: i32 = 0; i < 5; i = i + 1) {
        var h: f32 = 0.025 + 0.085 * f32(i);
        var d: f32 = mapScene(p + N * h);
        occ += (h - d) * sca;
        sca *= 0.68;
    }
    return clamp(1.0 - 2.65 * occ, 0.06, 1.0);
}




struct StudioRig {
    keyDir: vec3f,
    keyCol: vec3f,
    fillDir: vec3f,
    fillCol: vec3f,
    rimDir: vec3f,
    rimCol: vec3f,
    ambTop: vec3f,
    ambBot: vec3f,
};

fn getStudioRig() -> StudioRig {
    var rig: StudioRig;
    if (u.light_mode == 1) {
        
        rig.keyDir  = normalize(vec3f(-0.62, 0.74, 0.56));
        rig.keyCol  = vec3f(2.45);
        rig.fillDir = normalize(vec3f(0.76, 0.42, 0.44));
        rig.fillCol = vec3f(0.62);
        rig.rimDir  = normalize(vec3f(0.28, 0.56, -0.82));
        rig.rimCol  = vec3f(1.50);
        rig.ambTop  = vec3f(0.22);
        rig.ambBot  = vec3f(0.055);
    } else if (u.light_mode == 2) {
        
        rig.keyDir  = normalize(vec3f(-0.94, 0.21, 0.26));
        rig.keyCol  = vec3f(3.05, 2.95, 2.80);
        rig.fillDir = normalize(vec3f(0.82, 0.34, 0.46));
        rig.fillCol = vec3f(0.28, 0.33, 0.39);
        rig.rimDir  = normalize(vec3f(0.68, 0.28, -0.68));
        rig.rimCol  = vec3f(1.70, 1.78, 1.86);
        rig.ambTop  = vec3f(0.16, 0.18, 0.20);
        rig.ambBot  = vec3f(0.042, 0.046, 0.050);
    } else if (u.light_mode == 3) {
        
        rig.keyDir  = normalize(vec3f(-0.18, 0.48, -0.86));
        rig.keyCol  = vec3f(3.30, 3.36, 3.20);
        rig.fillDir = normalize(vec3f(-0.52, 0.56, 0.64));
        rig.fillCol = vec3f(0.55, 0.60, 0.64);
        rig.rimDir  = normalize(vec3f(0.56, 0.36, -0.74));
        rig.rimCol  = vec3f(2.20, 2.30, 2.15);
        rig.ambTop  = vec3f(0.20, 0.23, 0.22);
        rig.ambBot  = vec3f(0.048, 0.054, 0.050);
    } else {
        
        rig.keyDir  = normalize(vec3f(-0.58, 0.74, 0.52));
        rig.keyCol  = vec3f(2.58, 2.48, 2.35);
        rig.fillDir = normalize(vec3f(0.78, 0.38, 0.45));
        rig.fillCol = vec3f(0.52, 0.62, 0.72);
        rig.rimDir  = normalize(vec3f(0.34, 0.52, -0.78));
        rig.rimCol  = vec3f(1.62, 1.74, 1.82);
        rig.ambTop  = vec3f(0.20, 0.23, 0.25);
        rig.ambBot  = vec3f(0.048, 0.052, 0.056);
    }
    return rig;
}


fn softboxPanel(rd: vec3f, centerDir: vec3f, upHint: vec3f, halfSize: vec2f, softness: f32) -> f32 {
    var w: vec3f = normalize(centerDir);
    var uu: vec3f = normalize(cross(upHint, w));
    var v: vec3f = cross(w, uu);
    var d: f32 = dot(rd, w);
    if (d <= 0.05) { return 0.0; }
    var proj: vec2f = vec2f(dot(rd, uu), dot(rd, v)) / d;
    var q: vec2f = abs(proj) - halfSize;
    var dist: f32 = length(max(q, vec2f(0.0))) + min(max(q.x, q.y), 0.0);
    return smoothstep(softness, -softness * 0.5, dist) * smoothstep(0.05, 0.25, d);
}


fn envStudio(rd: vec3f, roughness: f32) -> vec3f {
    var rig: StudioRig = getStudioRig();

    
    var elev: f32 = clamp(rd.y * 0.5 + 0.5, 0.0, 1.0);
    var col: vec3f = mix(rig.ambBot * 0.85, rig.ambTop * 1.15, smoothstep(0.25, 0.88, elev));

    
    var horizon: f32 = exp(-abs(rd.y) * 5.5);
    var horizCol: vec3f = select(vec3f(0.22, 0.24, 0.25), vec3f(0.24), (u.light_mode == 1));
    col += horizCol * horizon * 0.55;

    var blur: f32 = mix(0.05, 0.38, roughness);

    
    var topBox: f32 = softboxPanel(rd, normalize(vec3f(-0.12, 0.96, 0.18)), vec3f(0.0, 0.0, 1.0), vec2f(0.42, 0.26), blur + 0.06);
    var topTint: vec3f = select(vec3f(1.18, 1.16, 1.12), vec3f(1.15), (u.light_mode == 1));
    col += topTint * topBox * (select(1.05, 0.55, u.light_mode == 2));

    
    var keyBox: f32 = softboxPanel(rd, rig.keyDir, vec3f(0.0, 1.0, 0.0), vec2f(0.32, 0.24), blur + 0.04);
    col += rig.keyCol * 0.88 * keyBox;

    
    var rimBox: f32 = softboxPanel(rd, rig.rimDir, vec3f(0.0, 1.0, 0.0), vec2f(0.46, 0.14), blur + 0.04);
    col += rig.rimCol * 0.82 * rimBox;

    
    var fillBox: f32 = softboxPanel(rd, rig.fillDir, vec3f(0.0, 1.0, 0.0), vec2f(0.38, 0.28), blur + 0.09);
    col += rig.fillCol * 0.55 * fillBox;

    
    var negFlagL: f32 = softboxPanel(rd, normalize(vec3f(-0.88, 0.18, -0.35)), vec3f(0.0, 1.0, 0.0), vec2f(0.28, 0.42), blur + 0.06);
    var negFlagR: f32 = softboxPanel(rd, normalize(vec3f(0.86, 0.20, 0.15)), vec3f(0.0, 1.0, 0.0), vec2f(0.24, 0.38), blur + 0.06);
    var negMask: f32 = clamp(negFlagL + negFlagR, 0.0, 1.0) * (1.0 - roughness * 0.72);
    col *= mix(1.0, 0.22, negMask);

    return col;
}




fn D_GGX(NoH: f32, a: f32) -> f32 {
    var a2: f32 = a * a;
    var d: f32 = (NoH * a2 - NoH) * NoH + 1.0;
    return a2 / (PI * d * d + 1e-6);
}

fn V_SmithGGX(NoV: f32, NoL: f32, a: f32) -> f32 {
    var a2: f32 = a * a;
    var ggxV: f32 = NoL * sqrt(NoV * NoV * (1.0 - a2) + a2);
    var ggxL: f32 = NoV * sqrt(NoL * NoL * (1.0 - a2) + a2);
    return 0.5 / (ggxV + ggxL + 1e-5);
}

fn F_Schlick(uu: f32, F0: vec3f) -> vec3f {
    return F0 + (1.0 - F0) * pow(clamp(1.0 - uu, 0.0, 1.0), 5.0);
}

fn F_SchlickScalar(uu: f32, F0: f32) -> f32 {
    return F0 + (1.0 - F0) * pow(clamp(1.0 - uu, 0.0, 1.0), 5.0);
}


fn evalThinFilmIridescence(cosTheta: f32, filmThicknessNm: f32) -> vec3f {
    
    var sinT2: f32 = max(0.0, 1.0 - cosTheta * cosTheta) / (1.38 * 1.38);
    var cosT: f32 = sqrt(max(0.0, 1.0 - sinT2));
    var opd: f32 = 2.0 * 1.38 * filmThicknessNm * cosT;

    
    var phase: vec3f = TAU * opd / vec3f(650.0, 532.0, 455.0);
    
    var irid: vec3f = 0.5 + 0.5 * cos(phase + vec3f(0.0, 0.45, 1.05));
    var luma: f32 = dot(irid, vec3f(0.299, 0.587, 0.114));
    irid = mix(vec3f(luma), irid, 0.94);
    return irid;
}




struct BubbleHit {
    alpha: f32,
    normal: vec3f,
    radius: f32,
    depth: f32,
};


fn evalOxygenBubbles(pSurf: vec3f, N: vec3f, R_in: vec3f, coatThick: f32, coverage: f32) -> BubbleHit {
    var hit: BubbleHit;
    hit.alpha = 0.0;
    hit.normal = N;
    hit.radius = 0.0;
    hit.depth = 0.0;

    if (coverage < 0.08) { return hit; }

    var openVal: f32 = getOpen();
    
    for (var layer: i32 = 0; layer < 3; layer = layer + 1) {
        var fl: f32 = f32(layer);
        var layerFrac: f32 = (fl + 0.45) / 3.2;
        var depth: f32 = coatThick * (0.28 + 0.72 * layerFrac);
        var pSub: vec3f = pSurf + R_in * depth * 1.65;

        
        var gridScale: f32 = select((select(66.0, 46.0, (layer == 1))), 30.0, (layer == 0));
        
        var cluster: f32 = fbm3(pSub * 5.2 + vec3f(fl * 3.1, 0.0, fl * 1.7));
        var densityThresh: f32 = mix(0.76, 0.28, openVal) - 0.16 * cluster;

        var cellCoord: vec3f = pSub * gridScale;
        var cellId: vec3f = floor(cellCoord);
        var cellF: vec3f = fract(cellCoord);

        
        
        var dirSign: vec3f = step(vec3f(0.5), cellF) * 2.0 - 1.0;

        for (var ox: i32 = 0; ox < 2; ox = ox + 1) {
            for (var oy: i32 = 0; oy < 2; oy = oy + 1) {
                for (var oz: i32 = 0; oz < 2; oz = oz + 1) {
                    var offset: vec3f = vec3f(f32(ox), f32(oy), f32(oz)) * dirSign;
                    var cid: vec3f = cellId + offset;
                    var rnd: vec3f = hash33(cid + vec3f(fl * 17.3));

                    if (rnd.z < densityThresh) { continue; }

                    
                    var jitter: vec3f = 0.22 + 0.56 * rnd;
                    jitter = vec3f(jitter.x, jitter.y + 0.03 * sin(u.time * 0.9 + rnd.x * TAU), jitter.z);

                    var rel: vec3f = (cellF - offset) - jitter;
                    var rad: f32 = mix(0.14, 0.34, fract(rnd.x * 7.13)) * mix(0.82, 1.15, openVal);
                    var d2: f32 = dot(rel, rel);

                    if (d2 < rad * rad) {
                        var rNorm: f32 = sqrt(d2) / rad;
                        
                        var bNorm: vec3f = normalize(rel / max(rad, 1e-4) + N * 0.35);
                        var bAlpha: f32 = smoothstep(1.0, 0.72, rNorm) * smoothstep(0.08, 0.30, coverage);
                        if (bAlpha > hit.alpha) {
                            hit.alpha = bAlpha;
                            hit.normal = bNorm;
                            hit.radius = rad / gridScale;
                            hit.depth = depth;
                        }
                    }
                }
            }
        }
    }
    return hit;
}


fn evalAlgalFilaments(pSurf: vec3f, N: vec3f, R_in: vec3f, coatThick: f32, coverage: f32) -> vec2f {
    if (coverage < 0.04) { return vec2f(0.0); }

    
    var grav: vec3f = vec3f(0.0, -1.0, 0.0);
    var flowT: vec3f = grav - N * dot(grav, N);
    var flLen: f32 = length(flowT);
    flowT = select(normalize(cross(N, vec3f(1.0, 0.0, 0.0))), (flowT / flLen), (flLen > 0.05));
    var flowB: vec3f = normalize(cross(N, flowT));

    var strandSum: f32 = 0.0;
    var fineHairSum: f32 = 0.0;

    
    for (var i: i32 = 0; i < 2; i = i + 1) {
        var fi: f32 = f32(i);
        var pSub: vec3f = pSurf + R_in * coatThick * (0.45 + 0.55 * fi);

        
        var w: vec3f = vec3f(
            fbm3(pSub * 4.2 + vec3f(1.3, 2.7, 0.9)),
            fbm3(pSub * 4.2 + vec3f(5.1, 0.4, 3.8)),
            fbm3(pSub * 4.2 + vec3f(2.9, 6.2, 1.5))
        ) - 0.5;
        var pw: vec3f = pSub + w * 0.14;

        
        var uu: f32 = dot(pw, flowT);
        var v: f32 = dot(pw, flowB);
        var nCoord: f32 = dot(pw, N);

        
        var f1: f32 = fbm3Hi(vec3f(uu * 4.5, v * 28.0 + sin(uu * 9.0) * 1.2, nCoord * 8.0 + fi * 2.3));
        var f2: f32 = noise3(vec3f(uu * 9.0, v * 58.0 + f1 * 3.5, nCoord * 12.0));

        var wisp: f32 = smoothstep(0.46, 0.78, f1) * (0.55 + 0.45 * smoothstep(0.35, 0.78, f2));
        var fineHair: f32 = smoothstep(0.58, 0.86, f2) * smoothstep(0.42, 0.70, f1);

        strandSum += wisp * (select(0.45, 0.65, i == 0));
        fineHairSum += fineHair * (select(0.40, 0.60, i == 0));
    }

    return vec2f(clamp(strandSum, 0.0, 1.0), clamp(fineHairSum, 0.0, 1.0)) * coverage;
}




fn shadeHero(p: vec3f, N: vec3f, V: vec3f, rig: StudioRig) -> vec3f {
    var openVal: f32 = getOpen();
    var bio: vec2f = evalBiofilmField(p);
    var coverage: f32 = bio.x;
    var coatThick: f32 = bio.y;

    var NoV: f32 = max(dot(N, V), 0.001);
    var ao: f32 = calcAO(p, N);

    
    var R_in: vec3f = glslRefract(-V, N, 1.0 / 1.35);
    if (length(R_in) < 0.01) { R_in = -N; }

    
    var pStone: vec3f = p + R_in * coatThick * 1.1;
    var stoneGrain: f32 = fbm3Hi(pStone * 16.0);
    var stoneMacro: f32 = fbm3(pStone * 3.8 + vec3f(4.2, 1.1, 2.7));
    var mineralFleck: f32 = smoothstep(0.76, 0.92, noise3(pStone * 48.0));

    
    var stoneAlbedo: vec3f = mix(vec3f(0.026, 0.029, 0.033), vec3f(0.068, 0.072, 0.074), stoneMacro);
    stoneAlbedo *= (0.74 + 0.48 * stoneGrain);
    stoneAlbedo += vec3f(0.036, 0.039, 0.037) * mineralFleck;
    
    var wetness: f32 = clamp(coverage * 1.15 + smoothstep(0.28, 0.02, p.y) * 0.85, 0.25, 1.0);
    stoneAlbedo *= mix(1.0, 0.58, wetness);

    
    var algal: vec2f = evalAlgalFilaments(p, N, R_in, coatThick, coverage);
    var wispMask: f32 = algal.x;
    var hairMask: f32 = algal.y;

    
    var tintNoise: f32 = fbm3(pStone * 7.5 + vec3f(1.7, 3.9, 2.1));
    var deepOlive: vec3f = vec3f(0.055, 0.125, 0.042);
    var emeraldAlga: vec3f = vec3f(0.095, 0.245, 0.088);
    var chartreuse: vec3f = vec3f(0.240, 0.390, 0.095);

    var algalCol: vec3f = mix(deepOlive, emeraldAlga, smoothstep(0.25, 0.78, tintNoise));
    algalCol = mix(algalCol, chartreuse, hairMask * 0.68);

    
    var matMask: f32 = clamp(coverage * 0.62 + wispMask * 0.75, 0.0, 0.96);
    var subAlbedo: vec3f = mix(stoneAlbedo, algalCol, matMask);

    
    var microPerturb: vec3f = vec3f(
        noise3(pStone * 28.0) - 0.5,
        noise3(pStone * 28.0 + 7.1) - 0.5,
        noise3(pStone * 28.0 + 13.7) - 0.5
    );
    var N_sub: vec3f = normalize(N + microPerturb * mix(0.16, 0.09, coverage));

    
    var dirs: array<vec3f, 3>;
    var cols: array<vec3f, 3>;
    dirs[0] = rig.keyDir;  cols[0] = rig.keyCol;
    dirs[1] = rig.fillDir; cols[1] = rig.fillCol;
    dirs[2] = rig.rimDir;  cols[2] = rig.rimCol;

    
    var gelSigma: vec3f = vec3f(24.0, 10.5, 29.0);
    var viewPath: f32 = coatThick / max(NoV, 0.22);

    var subDiffuse: vec3f = vec3f(0.0);
    var subSpec: vec3f = vec3f(0.0);
    var coatSpec: vec3f = vec3f(0.0);

    
    var coatRough: f32 = mix(0.22, 0.042, wetness);
    coatRough = mix(coatRough, 0.032, coverage * (0.5 + 0.5 * openVal));
    var aCoat: f32 = max(coatRough * coatRough, 0.0014);

    
    var subRough: f32 = mix(0.42, 0.58, matMask);
    var aSub: f32 = subRough * subRough;

    
    var edgeBand: f32 = smoothstep(0.02, 0.26, coverage) * (1.0 - smoothstep(0.42, 0.90, coverage));
    var dampRim: f32 = smoothstep(0.28, 0.02, p.y) * 0.72;
    var iridMask: f32 = clamp(edgeBand * 1.35 + dampRim + coverage * 0.34, 0.0, 1.0);
    var filmNm: f32 = 240.0 + 360.0 * fbm3(p * 5.8 + vec3f(0.0, u.time * 0.02, 1.4)) + 165.0 * coverage;
    var iridCol: vec3f = evalThinFilmIridescence(NoV, filmNm);
    
    if (u.light_mode == 1) {
        iridCol = vec3f(dot(iridCol, vec3f(0.2126, 0.7152, 0.0722)));
    }
    var iridStrength: f32 = iridMask * (0.34 + 0.66 * pow(1.0 - NoV, 1.85)) * (select(1.15, 1.45, u.light_mode == 2));

    for (var i: i32 = 0; i < 3; i = i + 1) {
        var L: vec3f = dirs[i];
        var lc: vec3f = cols[i];
        var NoL_coat: f32 = max(dot(N, L), 0.0);
        var NoL_sub: f32 = max(dot(N_sub, L), 0.0);

        
        var sh: f32 = 1.0;
        if (i == 0) {
            sh = calcSoftShadow(p, N, L, 3.2, 12.0);
        } else if (i == 2) {
            sh = calcSoftShadow(p, N, L, 3.0, 10.0);
        }

        
        var lightPath: f32 = coatThick / max(NoL_coat, 0.25);
        var gelTrans: vec3f = exp(-gelSigma * (viewPath + lightPath) * coverage * 0.85);

        
        var wrapDiff: f32 = max((dot(N_sub, L) + 0.22) / 1.22, 0.0);
        subDiffuse += subAlbedo * (1.0 / PI) * mix(NoL_sub, wrapDiff, matMask * 0.65) * lc * sh * gelTrans;

        
        var H_sss: vec3f = normalize(L + N * 0.45);
        var sssFwd: f32 = pow(clamp(dot(V, -H_sss), 0.0, 1.0), 3.2);
        var sssRim: f32 = pow(1.0 - NoV, 2.6) * (0.35 + 0.65 * smoothstep(-0.35, 0.55, dot(V, -L)));
        var sssTint: vec3f = mix(vec3f(0.16, 0.44, 0.12), vec3f(0.36, 0.62, 0.14), hairMask);
        var sssBoost: f32 = select((select(0.85, 1.15, (u.light_mode == 2))), 1.55, (u.light_mode == 3));
        subDiffuse += sssTint * (sssFwd * 0.55 + sssRim * 0.30) * lc * coverage * (0.35 + 0.65 * sh) * sssBoost * (0.45 + 0.85 * openVal);

        
        var H: vec3f = normalize(V + L);
        var NoH_sub: f32 = max(dot(N_sub, H), 0.0);
        var VoH: f32 = max(dot(V, H), 0.0);
        var D_s: f32 = D_GGX(NoH_sub, aSub);
        var V_s: f32 = V_SmithGGX(max(dot(N_sub, V), 0.001), max(NoL_sub, 0.001), aSub);
        var F_s: vec3f = F_Schlick(VoH, vec3f(0.035));
        subSpec += D_s * V_s * F_s * NoL_sub * lc * sh * gelTrans * 0.55;

        
        var NoH_c: f32 = max(dot(N, H), 0.0);
        var D_c: f32 = D_GGX(NoH_c, aCoat);
        var V_c: f32 = V_SmithGGX(NoV, max(NoL_coat, 0.001), aCoat);
        var F_c: f32 = F_SchlickScalar(VoH, mix(0.025, 0.042, wetness));
        var coatF: vec3f = mix(vec3f(F_c), F_c * (0.65 + 0.95 * iridCol), iridStrength);
        coatSpec += D_c * V_c * coatF * NoL_coat * lc * sh;
    }

    
    var ambCol: vec3f = mix(rig.ambBot, rig.ambTop, N_sub.y * 0.5 + 0.5);
    var gelAmbTrans: vec3f = exp(-gelSigma * viewPath * coverage * 0.65);
    subDiffuse += subAlbedo * ambCol * ao * 1.15 * gelAmbTrans;

    
    var bub: BubbleHit = evalOxygenBubbles(p, N, R_in, coatThick, coverage);
    var baseLayer: vec3f = subDiffuse + subSpec;

    if (bub.alpha > 0.001) {
        var Nb: vec3f = bub.normal;
        var bNoV: f32 = max(dot(Nb, V), 0.001);
        
        var tirRim: f32 = pow(1.0 - bNoV, 1.85);
        var bReflDir: vec3f = reflect(-V, Nb);
        var bEnv: vec3f = envStudio(bReflDir, 0.04);

        
        var Hk: vec3f = normalize(V + rig.keyDir);
        var bSpecKey: f32 = pow(max(dot(Nb, Hk), 0.0), 110.0) * 1.9;
        var Hr: vec3f = normalize(V + rig.rimDir);
        var bSpecRim: f32 = pow(max(dot(Nb, Hr), 0.0), 90.0) * 1.3;

        
        var bubCore: vec3f = mix(baseLayer * 0.55, vec3f(0.14, 0.28, 0.16) * (0.5 + 0.5 * ao), 0.45);
        var bubSilver: vec3f = bEnv * vec3f(0.92, 0.98, 0.96) + rig.keyCol * bSpecKey * 0.45 + rig.rimCol * bSpecRim * 0.35;
        var bubCol: vec3f = mix(bubCore, bubSilver, clamp(0.28 + 0.72 * tirRim, 0.0, 1.0));

        
        var topTrans: vec3f = exp(-gelSigma * (bub.depth * 0.45));
        baseLayer = mix(baseLayer, bubCol * topTrans, bub.alpha * 0.92);
    }

    
    var R_env: vec3f = reflect(-V, N);
    var envRefl: vec3f = envStudio(R_env, coatRough);
    var F_env: f32 = F_SchlickScalar(NoV, mix(0.028, 0.052, wetness));
    var coatEnvF: vec3f = mix(vec3f(F_env), F_env * (0.58 + 1.45 * iridCol), clamp(iridStrength, 0.0, 1.0));
    
    var iridSheen: vec3f = iridCol * (edgeBand * 0.85 + dampRim * 0.65) * (0.04 + 0.14 * pow(1.0 - NoV, 2.2)) * (0.5 + 0.5 * ao);

    
    var meniscusGlow: f32 = pow(1.0 - NoV, 3.6) * coverage * (select(0.06, 0.28, u.light_mode == 3));
    var glowCol: vec3f = vec3f(0.22, 0.48, 0.16) * meniscusGlow * (0.6 + 0.6 * openVal);

    
    var total: vec3f = baseLayer * (1.0 - F_env * 0.85) + envRefl * coatEnvF * (0.45 + 0.55 * ao) + coatSpec + iridSheen + glowCol;

    return total;
}




fn shadeBench(p: vec3f, V: vec3f, rig: StudioRig) -> vec3f {
    var openVal: f32 = getOpen();
    var r: f32 = length(p.xz);

    
    var puddleNoise: f32 = fbm3(vec3f(p.x * 2.2, 0.3, p.z * 2.2));
    var puddleEdge: f32 = 1.28 + 0.26 * (puddleNoise - 0.5) + 0.14 * openVal;
    var wetPuddle: f32 = smoothstep(puddleEdge + 0.25, puddleEdge - 0.18, r);

    
    var benchGrain: f32 = fbm3(vec3f(p.x * 14.0, 0.0, p.z * 14.0));
    var ripple: f32 = (noise3(vec3f(p.x * 18.0, u.time * 0.02, p.z * 18.0)) - 0.5) * 0.012 * wetPuddle;
    var N: vec3f = normalize(vec3f(
        (noise3(vec3f(p.x * 16.0 + 0.2, 0.0, p.z * 16.0)) - 0.5) * 0.016 * (1.0 - 0.6 * wetPuddle) + ripple,
        1.0,
        (noise3(vec3f(p.x * 16.0, 0.0, p.z * 16.0 + 0.2)) - 0.5) * 0.016 * (1.0 - 0.6 * wetPuddle) + ripple
    ));

    var NoV: f32 = max(dot(N, V), 0.001);

    
    var drySlate: vec3f = select(vec3f(0.056, 0.061, 0.065), vec3f(0.064), (u.light_mode == 1));
    var wetSlate: vec3f = select(vec3f(0.026, 0.031, 0.035), vec3f(0.032), (u.light_mode == 1));
    var albedo: vec3f = mix(drySlate, wetSlate, wetPuddle) * (0.84 + 0.30 * benchGrain);

    
    var stain: f32 = smoothstep(1.12, 0.72, r) * smoothstep(0.35, 0.75, puddleNoise) * (0.4 + 0.6 * openVal);
    if (u.light_mode != 1) {
        albedo = mix(albedo, vec3f(0.042, 0.072, 0.040), stain * 0.35);
    }

    
    var shKey: f32 = calcSoftShadow(p, vec3f(0.0, 1.0, 0.0), rig.keyDir, 4.0, 9.0);
    var shRim: f32 = calcSoftShadow(p, vec3f(0.0, 1.0, 0.0), rig.rimDir, 4.0, 7.0);
    var ao: f32 = calcAO(p, vec3f(0.0, 1.0, 0.0));

    
    var diff: vec3f = vec3f(0.0);
    var spec: vec3f = vec3f(0.0);
    var rough: f32 = mix(0.28, 0.045, wetPuddle);
    var a: f32 = rough * rough;

    var dirs: array<vec3f, 3>;
    var cols: array<vec3f, 3>;
    var shs: array<f32, 3>;
    dirs[0] = rig.keyDir;  cols[0] = rig.keyCol;  shs[0] = shKey;
    dirs[1] = rig.fillDir; cols[1] = rig.fillCol; shs[1] = 0.75 + 0.25 * ao;
    dirs[2] = rig.rimDir;  cols[2] = rig.rimCol;  shs[2] = shRim;

    for (var i: i32 = 0; i < 3; i = i + 1) {
        var L: vec3f = dirs[i];
        var NoL: f32 = max(dot(N, L), 0.0);
        diff += albedo * (1.0 / PI) * NoL * cols[i] * shs[i];

        var H: vec3f = normalize(V + L);
        var NoH: f32 = max(dot(N, H), 0.0);
        var VoH: f32 = max(dot(V, H), 0.0);
        var D: f32 = D_GGX(NoH, a);
        var Vis: f32 = V_SmithGGX(NoV, max(NoL, 0.001), a);
        var F: f32 = F_SchlickScalar(VoH, mix(0.032, 0.048, wetPuddle));
        spec += D * Vis * F * NoL * cols[i] * shs[i];
    }

    diff += albedo * mix(rig.ambBot, rig.ambTop, 0.65) * ao * 1.1;

    
    var R: vec3f = reflect(-V, N);
    var reflCol: vec3f = envStudio(R, rough);

    if (r < 3.6 && R.y > 0.005) {
        var tRefl: f32 = raymarchHero(p + vec3f(0.0, 0.004, 0.0), R, 3.2);
        if (tRefl > 0.0) {
            var pr: vec3f = p + vec3f(0.0, 0.004, 0.0) + R * tRefl;
            var nr: vec3f = calcHeroNormal(pr);
            var heroRefl: vec3f = shadeHero(pr, nr, -R, rig);
            var distFade: f32 = exp(-tRefl * 0.45);
            reflCol = mix(reflCol, heroRefl, distFade * mix(0.52, 0.92, wetPuddle));
        }
    }

    var F_env: f32 = F_SchlickScalar(NoV, mix(0.030, 0.052, wetPuddle));
    
    var puddleRing: f32 = smoothstep(puddleEdge + 0.14, puddleEdge - 0.02, r) * smoothstep(puddleEdge - 0.35, puddleEdge - 0.05, r);
    var pIrid: vec3f = evalThinFilmIridescence(NoV, 320.0 + 180.0 * puddleNoise);
    if (u.light_mode == 1) { pIrid = vec3f(dot(pIrid, vec3f(0.299, 0.587, 0.114))); }
    var benchF: vec3f = mix(vec3f(F_env), F_env * (0.7 + 0.7 * pIrid), puddleRing * 0.45);

    var col: vec3f = diff * (1.0 - F_env * 0.6) + reflCol * benchF * (0.35 + 0.65 * ao) + spec;

    
    var horizFade: f32 = smoothstep(2.6, 8.8, r);
    var bgCol: vec3f = envStudio(normalize(vec3f(-V.x, max(-V.y, 0.02), -V.z)), 0.35);
    col = mix(col, bgCol, horizFade);

    return col;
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

    
    var ro: vec3f; var ta: vec3f;
    var focal: f32;

    if (u.cam_mode == 1) {
        
        var sway: f32 = sin(u.time * 0.25) * 0.015;
        ro = vec3f(0.56 + sway, 0.74, 0.96);
        ta = vec3f(0.08, 0.42, 0.26);
        focal = 2.75;
    } else {
        
        var sway: f32 = sin(u.time * 0.20) * 0.03;
        ro = vec3f(1.88 + sway, 1.50, 2.82);
        ta = vec3f(0.0, 0.32, 0.0);
        focal = 2.22;
    }

    var fw: vec3f = normalize(ta - ro);
    var rt: vec3f = normalize(cross(fw, vec3f(0.0, 1.0, 0.0)));
    var up: vec3f = cross(rt, fw);
    var rd: vec3f = normalize(fw * focal + rt * uv.x + up * uv.y);

    var rig: StudioRig = getStudioRig();
    var col: vec3f = envStudio(rd, 0.32);

    var t: f32 = raymarchScene(ro, rd, 16.0);
    if (t > 0.0) {
        var p: vec3f = ro + rd * t;
        var dHero: f32 = mapHero(p);
        
        var isBench: bool = (p.y <= dHero + 0.001);

        if (isBench) {
            col = shadeBench(p, -rd, rig);
        } else {
            var N: vec3f = calcNormal(p);
            col = shadeHero(p, N, -rd, rig);
        }
    }

    
    if (u.light_mode == 1) {
        col = vec3f(dot(col, vec3f(0.2126, 0.7152, 0.0722)));
    }

    
    col *= 1.02;
    col = acesToneMap(col);
    
    col = mix(vec3f(0.0024), vec3f(0.948), col);

    
    var q: vec2f = frag_xy / u.res.xy;
    var vig: f32 = 0.88 + 0.12 * pow(16.0 * q.x * q.y * (1.0 - q.x) * (1.0 - q.y), 0.18);
    col *= vig;

    
    col = pow(max(col, vec3f(0.0)), vec3f(1.0 / 2.2));

    return vec4f(col, 1.0);
}
