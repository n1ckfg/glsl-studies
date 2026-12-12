// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Ported from fungi_marine/lib/08_bath_sponge_oscula_canals.glsl to WGSL for tools/wgsl.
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

fn vnoise(x: vec3f) -> f32 {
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
    var rot: mat3x3f = mat3x3f(
         0.00,  0.80,  0.60,
        -0.80,  0.36, -0.48,
        -0.60, -0.48,  0.64
    );
    for (var i: i32 = 0; i < 4; i = i + 1) {
        v += a * vnoise(p);
        p = rot * p * 2.03 + vec3f(17.1, 31.7, 11.3);
        a *= 0.5;
    }
    return v;
}


fn worley3D(p: vec3f) -> vec2f {
    var n: vec3f = floor(p);
    var f: vec3f = fract(p);
    var d1: f32 = 8.0;
    var d2: f32 = 8.0;
    for (var k: i32 = -1; k <= 1; k = k + 1) {
        for (var j: i32 = -1; j <= 1; j = j + 1) {
            for (var i: i32 = -1; i <= 1; i = i + 1) {
                var g: vec3f = vec3f(f32(i), f32(j), f32(k));
                var o: vec3f = hash33(n + g);
                var r: vec3f = g + o * 0.82 + 0.09 - f;
                var d: f32 = dot(r, r);
                if (d < d1) {
                    d2 = d1;
                    d1 = d;
                } else if (d < d2) {
                    d2 = d;
                }
            }
        }
    }
    var f1: f32 = sqrt(d1);
    var f2: f32 = sqrt(d2);
    return vec2f(f1, f2 - f1);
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

fn sdCapsule(p: vec3f, a: vec3f, b: vec3f, r: f32) -> f32 {
    var pa: vec3f = p - a;
    var ba: vec3f = b - a;
    var h: f32 = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
    return length(pa - ba * h) - r;
}

fn sdTaperedCapsule(p: vec3f, a: vec3f, b: vec3f, ra: f32, rb: f32) -> f32 {
    var pa: vec3f = p - a;
    var ba: vec3f = b - a;
    var h: f32 = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
    return length(pa - ba * h) - mix(ra, rb, h);
}




fn cutawayPlaneSDF(p: vec3f) -> f32 {
    if (u.open <= 0.001) { return -10.0; }
    var cutN: vec3f = normalize(vec3f(0.84, 0.08, 0.53));
    
    var cutOffset: f32 = mix(1.38, 0.04, smoothstep(0.0, 1.0, clamp(u.open, 0.0, 1.0)));
    return dot(p, cutN) - cutOffset;
}






fn mapHeroDetail(p: vec3f, outInfo: ptr<function, vec4f>) -> f32 {
    (*outInfo) = vec4f(0.0);

    
    var bound: f32 = length(p - vec3f(0.0, 0.56, 0.0)) - 1.52;
    if (bound > 0.35) {
        return bound;
    }

    
    var q: vec3f = p;
    var warp: vec3f = vec3f(
        fbm3(p * 1.15 + vec3f(1.3, 4.1, 2.7)) - 0.5,
        fbm3(p * 1.15 + vec3f(6.2, 1.9, 8.4)) - 0.5,
        fbm3(p * 1.15 + vec3f(9.1, 5.5, 3.2)) - 0.5
    );
    q += warp * 0.14;

    
    var pCore: vec3f = q - vec3f(0.0, 0.44, 0.0);
    var dDome: f32 = length(pCore / vec3f(1.02, 0.78, 0.96)) - 0.96;
    dDome *= 0.80;

    
    var l1: f32 = length((q - vec3f(-0.46, 0.52,  0.32)) / vec3f(0.56, 0.50, 0.54)) * 0.52 - 0.52;
    var l2: f32 = length((q - vec3f( 0.50, 0.46,  0.26)) / vec3f(0.54, 0.46, 0.52)) * 0.48 - 0.48;
    var l3: f32 = length((q - vec3f( 0.06, 0.68, -0.34)) / vec3f(0.58, 0.56, 0.52)) * 0.54 - 0.54;
    var l4: f32 = length((q - vec3f(-0.42, 0.42, -0.44)) / vec3f(0.50, 0.44, 0.48)) * 0.46 - 0.46;
    var l5: f32 = length((q - vec3f( 0.48, 0.38, -0.40)) / vec3f(0.48, 0.42, 0.46)) * 0.44 - 0.44;

    var dBody: f32 = smin(dDome, l1, 0.28);
    dBody = smin(dBody, l2, 0.28);
    dBody = smin(dBody, l3, 0.26);
    dBody = smin(dBody, l4, 0.26);
    dBody = smin(dBody, l5, 0.26);

    
    var basePlane: f32 = -p.y + 0.002;
    var baseTuck: f32 = smoothstep(0.18, 0.0, p.y) * 0.045;
    dBody = smax(dBody + baseTuck, basePlane, 0.06);

    
    
    var oscTop: array<vec3f, 6>;
    var oscBot: array<vec3f, 6>;
    var oscRimR: array<f32, 6>;
    var oscHoleR: array<f32, 6>;

    oscTop[0] = vec3f(-0.08, 1.18,  0.04); oscBot[0] = vec3f(-0.03, 0.24,  0.02); oscRimR[0] = 0.22; oscHoleR[0] = 0.115;
    oscTop[1] = vec3f(-0.56, 0.96,  0.34); oscBot[1] = vec3f(-0.18, 0.30,  0.10); oscRimR[1] = 0.17; oscHoleR[1] = 0.088;
    oscTop[2] = vec3f( 0.48, 0.90,  0.32); oscBot[2] = vec3f( 0.14, 0.28,  0.10); oscRimR[2] = 0.16; oscHoleR[2] = 0.082;
    oscTop[3] = vec3f( 0.16, 1.12, -0.42); oscBot[3] = vec3f( 0.04, 0.30, -0.10); oscRimR[3] = 0.18; oscHoleR[3] = 0.095;
    oscTop[4] = vec3f(-0.48, 0.82, -0.42); oscBot[4] = vec3f(-0.16, 0.28, -0.14); oscRimR[4] = 0.15; oscHoleR[4] = 0.075;
    oscTop[5] = vec3f( 0.56, 0.78, -0.34); oscBot[5] = vec3f( 0.20, 0.26, -0.12); oscRimR[5] = 0.14; oscHoleR[5] = 0.070;

    var dCanals: f32 = 1e5;
    for (var i: i32 = 0; i < 6; i = i + 1) {
        var a: vec3f = oscBot[i];
        var b: vec3f = oscTop[i];
        var dir: vec3f = normalize(b - a);
        
        var collar: f32 = sdTaperedCapsule(q, a + (b - a) * 0.45, b, oscRimR[i] * 1.48, oscRimR[i] * 0.86);
        dBody = smin(dBody, collar, 0.16);

        
        var boreTop: vec3f = b + dir * 0.18;
        var bore: f32 = sdTaperedCapsule(q, a, boreTop, oscHoleR[i] * 0.62, oscHoleR[i]);
        dCanals = smin(dCanals, bore, 0.07);
    }

    
    var atrium: f32 = length((q - vec3f(0.02, 0.32, 0.0)) / vec3f(0.24, 0.16, 0.22)) * 0.18 - 0.18;
    var br1: f32 = sdTaperedCapsule(q, vec3f(0.02, 0.32, 0.0), vec3f( 0.46, 0.52,  0.14), 0.085, 0.045);
    var br2: f32 = sdTaperedCapsule(q, vec3f(0.02, 0.32, 0.0), vec3f( 0.38, 0.26,  0.34), 0.078, 0.040);
    var br3: f32 = sdTaperedCapsule(q, vec3f(0.02, 0.32, 0.0), vec3f(-0.42, 0.48,  0.12), 0.080, 0.042);
    var br4: f32 = sdTaperedCapsule(q, vec3f(0.02, 0.32, 0.0), vec3f( 0.28, 0.66, -0.22), 0.075, 0.040);
    var br5: f32 = sdTaperedCapsule(q, vec3f(0.02, 0.32, 0.0), vec3f( 0.18, 0.24, -0.38), 0.072, 0.036);
    var br6: f32 = sdTaperedCapsule(q, vec3f(0.24, 0.44, 0.08), vec3f( 0.58, 0.34, -0.06), 0.055, 0.028);

    var dInternal: f32 = smin(atrium, br1, 0.07);
    dInternal = smin(dInternal, br2, 0.07);
    dInternal = smin(dInternal, br3, 0.07);
    dInternal = smin(dInternal, br4, 0.07);
    dInternal = smin(dInternal, br5, 0.07);
    dInternal = smin(dInternal, br6, 0.06);

    dCanals = smin(dCanals, dInternal, 0.08);

    
    var canalNoise: f32 = (fbm3(p * 5.2) - 0.5) * 0.026;
    dCanals += canalNoise;

    
    var dSponge: f32 = smax(dBody, -dCanals, 0.045);

    
    
    var dCut: f32 = cutawayPlaneSDF(p);
    var nearShell: f32 = min(abs(dSponge), abs(dCut));

    var ostiaMask: f32 = 0.0;
    var fibrousMask: f32 = 0.0;

    if (nearShell < 0.24) {
        
        var wMed: vec2f = worley3D(p * 6.8 + warp * 0.6);
        
        var medPore: f32 = smoothstep(0.36, 0.11, wMed.x);
        var medSepta: f32 = smoothstep(0.22, 0.02, wMed.y);

        
        var wFine: vec2f = worley3D(p * 16.5 + vec3f(3.7, 1.2, 5.4));
        var finePore: f32 = smoothstep(0.38, 0.14, wFine.x);

        
        var g1: f32 = abs(gyroid(p * 15.5 + warp * 1.4));
        var g2: f32 = abs(gyroid(p * 31.0 + vec3f(2.1, 4.7, 1.3)));
        var trabeculae: f32 = smoothstep(0.42, 0.06, g1) * 0.72 + smoothstep(0.45, 0.08, g2) * 0.28;

        
        var baseProtect: f32 = smoothstep(0.01, 0.12, p.y);

        
        var poreCarve: f32 = (medPore * 0.028 + finePore * 0.010) * baseProtect;
        var fiberRelief: f32 = (medSepta * 0.008 + trabeculae * 0.006) * baseProtect;

        
        var interiorFactor: f32 = smoothstep(-0.08, -0.26, dBody) * smoothstep(0.01, 0.15, u.open);
        var internalPorosity: f32 = smoothstep(0.34, 0.10, wMed.x) * 0.022 + smoothstep(0.55, 0.95, g1) * 0.018;

        dSponge += poreCarve - fiberRelief + internalPorosity * interiorFactor;

        ostiaMask = clamp(medPore * 0.75 + finePore * 0.45, 0.0, 1.0);
        fibrousMask = clamp(trabeculae * 0.7 + medSepta * 0.45, 0.0, 1.0);
    }

    
    var cutFaceMask: f32 = 0.0;
    if (u.open > 0.001) {
        
        var cutRipple: f32 = (fbm3(p * 18.0) - 0.5) * 0.004;
        var dCutPlane: f32 = dCut + cutRipple;
        var dSliced: f32 = smax(dSponge, dCutPlane, 0.008);
        cutFaceMask = smoothstep(0.022, 0.002, abs(dSliced - dCutPlane));
        dSponge = dSliced;
    }

    
    var canalMask: f32 = smoothstep(0.08, -0.02, dCanals);

    (*outInfo) = vec4f(canalMask, ostiaMask, cutFaceMask, fibrousMask);
    return dSponge;
}

fn mapHero(p: vec3f) -> f32 {
    var dummy: vec4f;
    return mapHeroDetail(p, &dummy);
}

fn map(p: vec3f) -> f32 {
    var dHero: f32 = mapHero(p);
    var dBench: f32 = p.y;
    return min(dHero, dBench);
}




fn calcNormal(p: vec3f) -> vec3f {
    const e: f32 = 0.0014;
    const k: vec2f = vec2f(1.0, -1.0);
    return normalize(
        k.xyy * map(p + k.xyy * e) +
        k.yyx * map(p + k.yyx * e) +
        k.yxy * map(p + k.yxy * e) +
        k.xxx * map(p + k.xxx * e)
    );
}


fn perturbSponginNormal(p: vec3f, N: vec3f, cutFaceMask: f32) -> vec3f {
    const e: f32 = 0.0035;
    var freq: f32 = mix(42.0, 56.0, cutFaceMask);
    var h0: f32 = abs(gyroid(p * freq)) * 0.6 + fbm3(p * freq * 0.65) * 0.4;
    var hx: f32 = abs(gyroid((p + vec3f(e, 0.0, 0.0)) * freq)) * 0.6 + fbm3((p + vec3f(e, 0.0, 0.0)) * freq * 0.65) * 0.4;
    var hy: f32 = abs(gyroid((p + vec3f(0.0, e, 0.0)) * freq)) * 0.6 + fbm3((p + vec3f(0.0, e, 0.0)) * freq * 0.65) * 0.4;
    var hz: f32 = abs(gyroid((p + vec3f(0.0, 0.0, e)) * freq)) * 0.6 + fbm3((p + vec3f(0.0, 0.0, e)) * freq * 0.65) * 0.4;
    var grad: vec3f = vec3f(hx - h0, hy - h0, hz - h0) / e;
    
    grad -= N * dot(grad, N);
    var strength: f32 = mix(0.016, 0.010, cutFaceMask);
    return normalize(N - grad * strength);
}




fn calcSoftShadow(ro: vec3f, rd: vec3f, k: f32) -> f32 {
    var res: f32 = 1.0;
    var t: f32 = 0.025;
    for (var i: i32 = 0; i < 64; i = i + 1) {
        var h: f32 = mapHero(ro + rd * t);
        if (h < 0.0006) { return 0.0; }
        res = min(res, k * h / t);
        t += max(h, 0.015);
        if (t > 5.5) { break; }
    }
    return clamp(res, 0.0, 1.0);
}




fn calcAO(pos: vec3f, nor: vec3f) -> f32 {
    var occ: f32 = 0.0;
    var sca: f32 = 1.0;
    for (var i: i32 = 0; i < 5; i = i + 1) {
        var h: f32 = 0.025 + 0.075 * f32(i);
        var d: f32 = map(pos + h * nor);
        occ += (h - d) * sca;
        sca *= 0.72;
    }
    return clamp(1.0 - 2.35 * occ, 0.06, 1.0);
}




fn calcSSS(p: vec3f, N: vec3f, L: vec3f) -> f32 {
    var s1: f32 = clamp(mapHero(p + L * 0.065) / 0.065, 0.0, 1.0);
    var s2: f32 = clamp(mapHero(p + L * 0.180) / 0.180, 0.0, 1.0);
    var s3: f32 = clamp(mapHero(p + N * 0.04 + L * 0.12) / 0.14, 0.0, 1.0);
    return clamp(s1 * 0.50 + s2 * 0.35 + s3 * 0.15, 0.0, 1.0);
}




fn studioEnv(rd: vec3f, lightMode: i32) -> vec3f {
    var y: f32 = rd.y;
    
    var lowCol: vec3f = vec3f(0.14, 0.135, 0.13);
    var midCol: vec3f = vec3f(0.24, 0.235, 0.23);
    var highCol: vec3f = vec3f(0.32, 0.32, 0.33);

    if (lightMode == 1) {
        lowCol  = vec3f(0.16);
        midCol  = vec3f(0.26);
        highCol = vec3f(0.34);
    } else if (lightMode == 2) {
        lowCol  = vec3f(0.08, 0.08, 0.085);
        midCol  = vec3f(0.15, 0.15, 0.16);
        highCol = vec3f(0.20, 0.20, 0.22);
    } else if (lightMode == 3) {
        lowCol  = vec3f(0.07, 0.065, 0.06);
        midCol  = vec3f(0.14, 0.135, 0.13);
        highCol = vec3f(0.24, 0.23, 0.22);
    }

    var env: vec3f = mix(lowCol, midCol, smoothstep(-0.25, 0.18, y));
    env = mix(env, highCol, smoothstep(0.18, 0.85, y));

    
    var topDir: vec3f = normalize(vec3f(-0.15, 0.94, 0.25));
    var topBox: f32 = smoothstep(0.68, 0.92, dot(rd, topDir));
    
    var keyBoxDir: vec3f = normalize(vec3f(-0.68, 0.54, 0.48));
    var keyBox: f32 = smoothstep(0.76, 0.94, dot(rd, keyBoxDir));
    
    var fillDir: vec3f = normalize(vec3f(0.82, 0.30, 0.46));
    var fillBox: f32 = smoothstep(0.72, 0.93, dot(rd, fillDir));

    
    var negFlag1: vec3f = normalize(vec3f(0.76, 0.12, -0.62));
    var flag1: f32 = smoothstep(0.68, 0.88, dot(rd, negFlag1));
    var negFlag2: vec3f = normalize(vec3f(-0.84, 0.08, -0.52));
    var flag2: f32 = smoothstep(0.72, 0.90, dot(rd, negFlag2));

    var warmWhite: vec3f = select(vec3f(1.04, 0.99, 0.93), vec3f(1.0), (lightMode == 1));
    var coolWhite: vec3f = select(vec3f(0.92, 0.96, 1.04), vec3f(1.0), (lightMode == 1));

    if (lightMode == 3) {
        
        var backBoxDir: vec3f = normalize(vec3f(-0.12, 0.36, -0.92));
        var backBox: f32 = smoothstep(0.72, 0.95, dot(rd, backBoxDir));
        env += warmWhite * backBox * 1.65;
        env += warmWhite * topBox * 0.28;
    } else if (lightMode == 2) {
        
        var grazeBoxDir: vec3f = normalize(vec3f(-0.94, 0.22, 0.24));
        var grazeBox: f32 = smoothstep(0.78, 0.95, dot(rd, grazeBoxDir));
        env += warmWhite * grazeBox * 1.15;
        env += coolWhite * topBox * 0.22;
    } else {
        env += warmWhite * topBox * 0.65;
        env += warmWhite * keyBox * 0.55;
        env += coolWhite * fillBox * 0.28;
    }

    
    env *= (1.0 - 0.55 * flag1) * (1.0 - 0.48 * flag2);
    return env;
}




fn acesFilm(x: vec3f) -> vec3f {
    const a: f32 = 2.51;
    const b: f32 = 0.03;
    const c: f32 = 2.43;
    const d: f32 = 0.59;
    const e: f32 = 0.14;
    return clamp((x * (a * x + b)) / (x * (c * x + d) + e), vec3f(0.0), vec3f(1.0));
}




fn raymarch(ro: vec3f, rd: vec3f, tMax: f32) -> f32 {
    var t: f32 = 0.02;
    for (var i: i32 = 0; i < 160; i = i + 1) {
        var p: vec3f = ro + rd * t;
        var d: f32 = map(p);
        if (d < 0.0007 * (1.0 + t * 0.15)) {
            return t;
        }
        
        t += d * 0.58;
        if (t > tMax) { break; }
    }
    return -1.0;
}




@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let frag_xy = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    var uv: vec2f = (frag_xy - 0.5 * u.res.xy) / u.res.y;

    
    var orbit: f32 = sin(u.time * 0.22) * 0.10;
    var ro: vec3f;
    var ta: vec3f;
    var fov: f32;

    if (u.cam_mode == 1) {
        
        var ang: f32 = 0.42 + orbit * 0.6;
        ro = vec3f(sin(ang) * 1.48, 1.08, cos(ang) * 1.48);
        ta = vec3f(0.06, 0.72, 0.06);
        fov = 2.05;
    } else {
        
        var ang: f32 = 0.36 + orbit;
        ro = vec3f(sin(ang) * 3.15, 1.56, cos(ang) * 3.15);
        ta = vec3f(0.0, 0.48, 0.0);
        fov = 1.68;
    }

    var cw: vec3f = normalize(ta - ro);
    var cu: vec3f = normalize(cross(cw, vec3f(0.0, 1.0, 0.0)));
    var cv: vec3f = cross(cu, cw);
    var rd: vec3f = normalize(uv.x * cu + uv.y * cv + fov * cw);

    
    var col: vec3f = studioEnv(rd, u.light_mode);
    
    var bgGrad: f32 = smoothstep(-0.15, 0.55, rd.y);
    col = mix(col * 0.85, col * 1.05, bgGrad);

    var t: f32 = raymarch(ro, rd, 22.0);
    if (t > 0.0) {
        var p: vec3f = ro + rd * t;
        var info: vec4f;
        var dHero: f32 = mapHeroDetail(p, &info);

        
        var isBench: bool = (p.y <= dHero + 0.001);

        var N: vec3f = select(calcNormal(p), vec3f(0.0, 1.0, 0.0), isBench);
        var V: vec3f = -rd;

        
        var keyDir: vec3f; var fillDir: vec3f; var rimDir: vec3f;
        var keyCol: vec3f; var fillCol: vec3f; var rimCol: vec3f;
        var keyInt: f32; var fillInt: f32; var rimInt: f32; var envInt: f32;
        var shadowK: f32 = 10.0;

        if (u.light_mode == 1) {
            
            keyDir  = normalize(vec3f(-0.62, 0.72, 0.48));
            fillDir = normalize(vec3f( 0.78, 0.36, 0.50));
            rimDir  = normalize(vec3f( 0.25, 0.52, -0.82));
            keyCol  = vec3f(1.0);
            fillCol = vec3f(1.0);
            rimCol  = vec3f(1.0);
            keyInt  = 1.85;
            fillInt = 0.42;
            rimInt  = 0.55;
            envInt  = 0.52;
        } else if (u.light_mode == 2) {
            
            keyDir  = normalize(vec3f(-0.95, 0.20, 0.24));
            fillDir = normalize(vec3f( 0.65, 0.55, 0.52));
            rimDir  = normalize(vec3f( 0.45, 0.35, -0.82));
            keyCol  = vec3f(1.05, 0.96, 0.86);
            fillCol = vec3f(0.84, 0.90, 1.00);
            rimCol  = vec3f(1.00, 0.92, 0.82);
            keyInt  = 2.35;
            fillInt = 0.24;
            rimInt  = 0.42;
            envInt  = 0.36;
            shadowK = 14.0;
        } else if (u.light_mode == 3) {
            
            keyDir  = normalize(vec3f(-0.18, 0.46, -0.87));
            fillDir = normalize(vec3f(-0.55, 0.42,  0.72));
            rimDir  = normalize(vec3f( 0.68, 0.52, -0.52));
            keyCol  = vec3f(1.10, 0.94, 0.76);
            fillCol = vec3f(0.86, 0.90, 0.98);
            rimCol  = vec3f(1.08, 0.92, 0.72);
            keyInt  = 2.60;
            fillInt = 0.45;
            rimInt  = 0.90;
            envInt  = 0.40;
            shadowK = 9.0;
        } else {
            
            keyDir  = normalize(vec3f(-0.60, 0.74, 0.46));
            fillDir = normalize(vec3f( 0.80, 0.34, 0.48));
            rimDir  = normalize(vec3f( 0.32, 0.50, -0.80));
            keyCol  = vec3f(1.04, 0.98, 0.90);
            fillCol = vec3f(0.86, 0.92, 1.02);
            rimCol  = vec3f(1.06, 0.94, 0.78);
            keyInt  = 1.90;
            fillInt = 0.38;
            rimInt  = 0.68;
            envInt  = 0.48;
        }

        var ao: f32 = calcAO(p, N);
        
        var sh: f32 = calcSoftShadow(p + N * 0.014, keyDir, shadowK);

        if (isBench) {
            
            var r2: f32 = dot(p.xz, p.xz);
            var grain: f32 = fbm3(vec3f(p.xz * 7.5, 1.2)) * 0.05 + fbm3(vec3f(p.xz * 26.0, 3.1)) * 0.02;
            var benchAlbedo: vec3f = vec3f(0.29, 0.285, 0.275) + grain - 0.03;
            if (u.light_mode == 1) {
                benchAlbedo = vec3f(dot(benchAlbedo, vec3f(0.299, 0.587, 0.114)));
            }

            var ndl: f32 = max(dot(N, keyDir), 0.0);
            var ndf: f32 = max(dot(N, fillDir), 0.0);
            var direct: vec3f = keyCol * keyInt * ndl * mix(0.16, 1.0, sh)
                        + fillCol * fillInt * ndf * 0.85;
            var envDiff: vec3f = studioEnv(N, u.light_mode) * envInt * ao;

            
            var spongeNear: f32 = exp(-max(dHero, 0.0) * 3.8);
            var bounceTint: vec3f = select(vec3f(0.24, 0.16, 0.07), vec3f(0.16), (u.light_mode == 1));
            var spongeBounce: vec3f = bounceTint * spongeNear * 0.35 * (0.4 + 0.6 * sh);

            
            var H: vec3f = normalize(keyDir + V);
            var spec: f32 = pow(max(dot(N, H), 0.0), 28.0) * 0.06 * sh;

            var benchCol: vec3f = benchAlbedo * (direct + envDiff) + spongeBounce + keyCol * spec;

            
            var fade: f32 = smoothstep(2.4, 11.5, sqrt(r2));
            col = mix(benchCol, col, fade);
        } else {
            
            var canalMask: f32 = info.x;
            var ostiaMask: f32 = info.y;
            var cutFaceMask: f32 = info.z;
            var fibrousMask: f32 = info.w;

            
            var Nf: vec3f = perturbSponginNormal(p, N, cutFaceMask);

            
            var macroVar: f32 = fbm3(p * 2.2 + vec3f(4.1, 1.7, 2.9));
            var fineVar: f32 = fbm3(p * 14.0 + vec3f(8.3, 2.4, 6.1));

            
            
            var colTip: vec3f = vec3f(0.84, 0.67, 0.39);
            var colMid: vec3f = vec3f(0.66, 0.45, 0.19);
            var colPore: vec3f = vec3f(0.32, 0.18, 0.07);
            var colCanal: vec3f = vec3f(0.19, 0.10, 0.04);
            var colCut: vec3f = vec3f(0.76, 0.56, 0.28);

            
            var crownSun: f32 = smoothstep(0.15, 1.10, p.y) * smoothstep(-0.1, 0.75, N.y);
            var albedo: vec3f = mix(colMid, colTip, clamp(crownSun * 0.55 + fibrousMask * 0.40 + (macroVar - 0.5) * 0.35, 0.0, 1.0));
            albedo = mix(albedo, colPore, ostiaMask * 0.68);
            albedo = mix(albedo, colCanal, canalMask * 0.85);

            
            if (cutFaceMask > 0.01) {
                var cutTex: vec3f = mix(colCut, colPore * 1.15, ostiaMask * 0.62 + (1.0 - fibrousMask) * 0.28);
                cutTex = mix(cutTex, colCanal * 0.95, canalMask * 0.90);
                albedo = mix(albedo, cutTex, cutFaceMask);
            }

            
            albedo *= 0.90 + 0.20 * fineVar;

            
            if (u.light_mode == 1) {
                var lum: f32 = dot(albedo, vec3f(0.299, 0.587, 0.114));
                albedo = vec3f(lum);
            }

            
            var ndlRaw: f32 = dot(Nf, keyDir);
            var ndl: f32 = max(ndlRaw, 0.0);
            var ndlWrap: f32 = clamp((ndlRaw + 0.28) / 1.28, 0.0, 1.0);
            var ndf: f32 = max(dot(Nf, fillDir), 0.0);
            var ndr: f32 = max(dot(Nf, rimDir), 0.0);
            var ndv: f32 = max(dot(Nf, V), 0.001);

            
            var Hk: vec3f = normalize(keyDir + V);
            var spec: f32 = pow(max(dot(Nf, Hk), 0.0), 14.0) * 0.075 * (0.4 + 0.6 * fibrousMask) * sh;

            
            var fresnelVelvet: f32 = pow(1.0 - ndv, 2.8);
            var velvetCol: vec3f = select(vec3f(0.95, 0.79, 0.50), vec3f(0.75), (u.light_mode == 1));
            var velvetMask: f32 = (1.0 - canalMask * 0.8) * (0.45 + 0.55 * fibrousMask) * (1.0 - cutFaceMask * 0.5);
            var velvetSheen: vec3f = velvetCol * fresnelVelvet * velvetMask * (0.18 + 0.32 * sh) * ao;

            
            var sssKey: f32 = calcSSS(p, N, keyDir);
            var sssRim: f32 = calcSSS(p, N, rimDir);
            var backViewKey: f32 = pow(clamp(dot(V, -keyDir), 0.0, 1.0), 2.5);
            var backViewRim: f32 = pow(clamp(dot(V, -rimDir), 0.0, 1.0), 2.2);

            var sssBoost: f32 = select(0.62, 1.55, (u.light_mode == 3));
            var sssTint: vec3f = select(vec3f(0.98, 0.56, 0.16), vec3f(0.62), (u.light_mode == 1));
            var sssLight: vec3f = sssTint * (
                sssKey * (0.35 + 0.95 * backViewKey) * keyInt * 0.38 +
                sssRim * (0.30 + 0.85 * backViewRim) * rimInt * 0.36
            ) * sssBoost * (0.35 + 0.65 * fresnelVelvet) * (1.0 - canalMask * 0.55);

            
            var cavityAO: f32 = ao * mix(1.0, 0.42, canalMask) * mix(1.0, 0.72, ostiaMask);

            var directDiff: vec3f = keyCol  * keyInt  * mix(ndl, ndlWrap, 0.35) * mix(0.08, 1.0, sh) +
                fillCol * fillInt * ndf * (0.5 + 0.5 * ao) +
                rimCol  * rimInt  * ndr * (0.35 + 0.65 * fresnelVelvet);

            var envDiff: vec3f = studioEnv(Nf, u.light_mode) * envInt * cavityAO;

            
            var benchBounce: f32 = clamp(0.5 - 0.5 * Nf.y, 0.0, 1.0) * smoothstep(0.85, 0.0, p.y);
            var groundCol: vec3f = select(vec3f(0.28, 0.24, 0.18), vec3f(0.22), (u.light_mode == 1));

            col = albedo * (directDiff * mix(0.55, 1.0, cavityAO) + envDiff + groundCol * benchBounce * 0.45)
                + keyCol * spec
                + velvetSheen
                + sssLight;
        }
    }

    
    col *= 0.92;
    col = acesFilm(col);
    col = pow(col, vec3f(1.0 / 2.2));

    
    var qv: vec2f = frag_xy / u.res.xy;
    var vig: f32 = 0.88 + 0.12 * pow(16.0 * qv.x * qv.y * (1.0 - qv.x) * (1.0 - qv.y), 0.18);
    col *= vig;

    return vec4f(col, 1.0);
}
