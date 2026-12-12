// Ported from granular/lib/08_roasted_coffee_grounds_heap.glsl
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

const PI: f32 = 3.14159265359;
const TAU: f32 = 6.28318530718;

fn hash11(p_in: f32) -> f32 {
    var p = fract(p_in * 0.1031);
    p = p * (p + 33.33);
    p = p * (p + p);
    return fract(p);
}

fn hash12(p: vec2f) -> f32 {
    var p3 = fract(vec3f(p.x, p.y, p.x) * 0.1031);
    p3 += vec3f(dot(p3, vec3f(p3.y, p3.z, p3.x) + 33.33));
    return fract((p3.x + p3.y) * p3.z);
}

fn hash22(p: vec2f) -> vec2f {
    var p3 = fract(vec3f(p.x, p.y, p.x) * vec3f(0.1031, 0.1030, 0.0973));
    p3 += vec3f(dot(p3, vec3f(p3.y, p3.z, p3.x) + 33.33));
    return fract(vec2f((p3.x + p3.y) * p3.z, (p3.x + p3.z) * p3.y));
}

fn hash33(p_in: vec3f) -> vec3f {
    var p3 = fract(p_in * vec3f(0.1031, 0.1030, 0.0973));
    p3 += vec3f(dot(p3, vec3f(p3.y, p3.x, p3.z) + 33.33));
    return fract(vec3f((p3.x + p3.y) * p3.z, (p3.x + p3.x) * p3.y, (p3.y + p3.x) * p3.x));
}

fn hash13(p_in: vec3f) -> f32 {
    var p3 = fract(p_in * 0.1031);
    p3 += vec3f(dot(p3, vec3f(p3.z, p3.y, p3.x) + 31.32));
    return fract((p3.x + p3.y) * p3.z);
}

fn vnoise2(p: vec2f) -> f32 {
    let i = floor(p);
    let f = fract(p);
    let uu = f * f * (3.0 - 2.0 * f);
    let a = hash12(i + vec2f(0.0, 0.0));
    let b = hash12(i + vec2f(1.0, 0.0));
    let c = hash12(i + vec2f(0.0, 1.0));
    let d = hash12(i + vec2f(1.0, 1.0));
    return mix(mix(a, b, uu.x), mix(c, d, uu.x), uu.y);
}

fn vnoise3(p: vec3f) -> f32 {
    let i = floor(p);
    let f = fract(p);
    let uu = f * f * (3.0 - 2.0 * f);
    let n000 = hash13(i + vec3f(0.0, 0.0, 0.0));
    let n100 = hash13(i + vec3f(1.0, 0.0, 0.0));
    let n010 = hash13(i + vec3f(0.0, 1.0, 0.0));
    let n110 = hash13(i + vec3f(1.0, 1.0, 0.0));
    let n001 = hash13(i + vec3f(0.0, 0.0, 1.0));
    let n101 = hash13(i + vec3f(1.0, 0.0, 1.0));
    let n011 = hash13(i + vec3f(0.0, 1.0, 1.0));
    let n111 = hash13(i + vec3f(1.0, 1.0, 1.0));
    let nx00 = mix(n000, n100, uu.x);
    let nx10 = mix(n010, n110, uu.x);
    let nx01 = mix(n001, n101, uu.x);
    let nx11 = mix(n011, n111, uu.x);
    return mix(mix(nx00, nx10, uu.y), mix(nx01, nx11, uu.y), uu.z);
}

fn fbm2(p_in: vec2f) -> f32 {
    var p = p_in;
    var v = 0.0;
    var a = 0.5;
    let rot = mat2x2f(0.80, -0.60, 0.60, 0.80);
    for (var i: i32 = 0; i < 4; i = i + 1) {
        v += a * vnoise2(p);
        p = rot * p * 2.03 + vec2f(17.1, 31.7);
        a *= 0.5;
    }
    return v;
}

fn fbm3(p_in: vec3f) -> f32 {
    var p = p_in;
    var v = 0.0;
    var a = 0.5;
    for (var i: i32 = 0; i < 4; i = i + 1) {
        v += a * vnoise3(p);
        p = p * 2.04 + vec3f(13.7, 29.3, 47.1);
        a *= 0.5;
    }
    return v;
}

fn facetedVoronoi3D(p: vec3f) -> vec4f {
    let n = floor(p);
    let f = fract(p);

    var md1 = 8.0;
    var md2 = 8.0;
    var bestR = vec3f(0.0);
    var bestCell = vec3f(0.0);

    for (var k: i32 = -1; k <= 1; k = k + 1) {
        for (var j: i32 = -1; j <= 1; j = j + 1) {
            for (var i: i32 = -1; i <= 1; i = i + 1) {
                let g = vec3f(f32(i), f32(j), f32(k));
                let cell = n + g;
                let o = hash33(cell);
                let r = g + (vec3f(0.14) + 0.72 * o) - f;
                let d = dot(r, r);
                if (d < md1) {
                    md2 = md1;
                    md1 = d;
                    bestR = r;
                    bestCell = cell;
                } else if (d < md2) {
                    md2 = d;
                }
            }
        }
    }

    let f1 = sqrt(md1);
    let f2 = sqrt(md2);
    let edge = f2 - f1;
    let id = hash13(bestCell + vec3f(19.37));

    let rndA = normalize(hash33(bestCell + vec3f(7.13)) - vec3f(0.5) + vec3f(1e-4));
    let rndB = normalize(hash33(bestCell + vec3f(53.91)) - vec3f(0.5) + vec3f(1e-4));
    let rndC = normalize(cross(rndA, rndB) + vec3f(1e-4));
    let poly = max(
        max(abs(dot(bestR, rndA)), abs(dot(bestR, rndB))),
        abs(dot(bestR, rndC)) * 0.92
    );
    let angular = mix(f1, poly * 1.38, 0.58);

    let planeTag = step(abs(dot(bestR, rndA)), abs(dot(bestR, rndB)));
    return vec4f(angular, edge, id, planeTag);
}

fn strayVoronoi2D(p: vec2f) -> vec4f {
    let n = floor(p);
    let f = fract(p);

    var md = 8.0;
    var bestR = vec2f(0.0);
    var bestCell = vec2f(0.0);

    for (var j: i32 = -1; j <= 1; j = j + 1) {
        for (var i: i32 = -1; i <= 1; i = i + 1) {
            let g = vec2f(f32(i), f32(j));
            let cell = n + g;
            let o = hash22(cell);
            let r = g + (vec2f(0.16) + 0.68 * o) - f;
            let d = dot(r, r);
            if (d < md) {
                md = d;
                bestR = r;
                bestCell = cell;
            }
        }
    }

    let id = hash12(bestCell + vec2f(41.7));
    let ang = id * TAU;
    let ca = cos(ang);
    let sa = sin(ang);
    let q = mat2x2f(ca, -sa, sa, ca) * bestR;
    let aspect = mix(1.15, 1.95, hash12(bestCell + vec2f(9.2)));
    let qs = vec2f(q.x * aspect, q.y);
    var facetD = max(abs(qs.x) * 0.866 + abs(qs.y) * 0.5, abs(qs.y));
    facetD = mix(length(qs), facetD, 0.65);

    return vec4f(facetD, id, q.x, q.y);
}

fn heapBaseHeight(xz: vec2f, g: f32) -> f32 {
    let r = length(xz);
    let ang = atan2(xz.y, xz.x);

    let lobe = 0.055 * sin(ang * 2.0 + 0.6)
             + 0.038 * cos(ang * 3.0 - 1.1)
             + 0.022 * sin(ang * 5.0 + 2.3);
    let slump = (fbm2(xz * 1.45 + vec2f(3.2, -1.7)) - 0.5) * 0.14;
    let rEff = r / (1.0 + lobe + slump * 0.35);

    let baseRad = mix(1.32, 1.42, g);
    let peakH = mix(0.95, 0.84, g);

    let apexRound = mix(0.11, 0.16, g);
    let cone = peakH - (peakH / baseRad) * sqrt(rEff * rEff + apexRound * apexRound)
             + (peakH / baseRad) * apexRound * 0.45;

    let apron = 0.085 * exp(-pow((rEff - baseRad * 0.92) / 0.28, 2.0));
    let radialMask = smoothstep(baseRad * 1.16, baseRad * 0.72, rEff);

    let rills = (vnoise2(vec2f(ang * 3.2, r * 2.4)) - 0.5) * 0.042
              * smoothstep(0.12, 0.45, rEff) * radialMask;

    return max(0.0, cone + apron * radialMask + rills);
}

fn mapHero(p: vec3f) -> f32 {
    let bDist = length(p - vec3f(0.0, 0.32, 0.0)) - 2.48;
    if (bDist > 0.25) { return bDist; }

    let g = clamp(u.open, 0.0, 1.0);
    let r = length(p.xz);

    let hBase = heapBaseHeight(p.xz, g);
    var dCone = (p.y - hBase) * 0.70;

    if (abs(dCone) < 0.24 && r < 1.65) {
        let freq1 = mix(24.0, 10.2, g);
        let v1 = facetedVoronoi3D(p * freq1 + vec3f(2.3, 0.7, -1.9));
        let freq2 = mix(46.0, 22.0, g);
        let v2 = facetedVoronoi3D(p * freq2 + vec3f(-5.1, 3.4, 4.2));

        let grain1 = clamp(1.0 - v1.x * 1.38, -0.35, 1.0);
        let grain2 = clamp(1.0 - v2.x * 1.32, -0.30, 1.0);
        let crevice = smoothstep(0.0, 0.22, v1.y);

        let amp1 = mix(0.017, 0.056, g);
        let amp2 = mix(0.008, 0.020, g);
        let skirtFade = smoothstep(0.0, 0.055, hBase);

        let disp = (grain1 * amp1 + grain2 * amp2) * (0.45 + 0.55 * crevice) * skirtFade;
        dCone -= disp * 0.68;
    }

    var dStray = 1e5;
    if (p.y < 0.14 && r > 1.12 && r < 2.35) {
        let sFreq1 = mix(17.0, 9.2, g);
        let s1 = strayVoronoi2D(p.xz * sFreq1 + vec2f(7.3, -4.1));
        let density1 = smoothstep(2.22, 1.25, r) * (0.55 + 0.45 * vnoise2(p.xz * 2.2 + vec2f(1.5)));
        let prob1 = mix(0.24, 0.34, g) * density1;

        if (s1.y < prob1) {
            let grainRad = mix(0.16, 0.30, hash11(s1.y * 193.7));
            let grainH = (grainRad / sFreq1) * mix(0.75, 1.15, hash11(s1.y * 71.3));
            let dRad = (s1.x - grainRad) / sFreq1;
            let dTop = p.y - grainH * clamp(1.0 - (s1.x / grainRad) * 0.55, 0.25, 1.0);
            let dGrain = max(dRad, dTop);
            dStray = min(dStray, dGrain * 0.85);
        }

        let sFreq2 = mix(34.0, 21.0, g);
        let s2 = strayVoronoi2D(p.xz * sFreq2 + vec2f(-11.4, 8.9));
        let density2 = smoothstep(2.05, 1.18, r);
        let prob2 = mix(0.42, 0.28, g) * density2;

        if (s2.y < prob2) {
            let grainRad = mix(0.14, 0.26, hash11(s2.y * 311.1));
            let grainH = (grainRad / sFreq2) * 0.65;
            let dRad = (s2.x - grainRad) / sFreq2;
            let dTop = p.y - grainH;
            dStray = min(dStray, max(dRad, dTop) * 0.85);
        }
    }

    return min(dCone, dStray);
}

fn mapScene(p: vec3f) -> f32 {
    return min(p.y, mapHero(p));
}

fn calcNormalHero(p: vec3f, eps: f32) -> vec3f {
    let k = vec2f(1.0, -1.0);
    let kxyy = vec3f(k.x, k.y, k.y);
    let kyyx = vec3f(k.y, k.y, k.x);
    let kyxy = vec3f(k.y, k.x, k.y);
    let kxxx = vec3f(k.x, k.x, k.x);
    return normalize(
        kxyy * mapHero(p + kxyy * eps) +
        kyyx * mapHero(p + kyyx * eps) +
        kyxy * mapHero(p + kyxy * eps) +
        kxxx * mapHero(p + kxxx * eps)
    );
}

fn calcSoftShadow(ro: vec3f, rd: vec3f, k: f32) -> f32 {
    var res = 1.0;
    var t = 0.025;
    for (var i: i32 = 0; i < 48; i = i + 1) {
        let h = mapHero(ro + rd * t);
        if (h < 0.0005) { return 0.0; }
        res = min(res, k * h / t);
        t += max(h, 0.015);
        if (t > 5.0) { break; }
    }
    return clamp(res, 0.0, 1.0);
}

fn calcAO(p: vec3f, n: vec3f) -> f32 {
    var occ = 0.0;
    var sca = 1.0;
    for (var i: i32 = 0; i < 5; i = i + 1) {
        let h = 0.016 + 0.068 * f32(i) * f32(i) / 16.0;
        let d = mapHero(p + n * h);
        occ += (h - d) * sca;
        sca *= 0.72;
    }
    return clamp(1.0 - 2.35 * occ, 0.0, 1.0);
}

fn sampleStudioSky(rd_in: vec3f, lightMode: i32) -> vec3f {
    let dir = normalize(rd_in);
    let up = clamp(dir.y, 0.0, 1.0);

    var skyBot: vec3f;
    var skyTop: vec3f;
    var keyBoxCol: vec3f;
    var fillBoxCol: vec3f;
    var rimBoxCol: vec3f;
    if (lightMode == 1) {
        skyBot = vec3f(0.18);
        skyTop = vec3f(0.32);
        keyBoxCol = vec3f(1.85);
        fillBoxCol = vec3f(0.95);
        rimBoxCol = vec3f(1.10);
    } else if (lightMode == 2) {
        skyBot = vec3f(0.11, 0.11, 0.12);
        skyTop = vec3f(0.22, 0.22, 0.24);
        keyBoxCol = vec3f(2.35, 2.22, 2.02);
        fillBoxCol = vec3f(0.48, 0.52, 0.58);
        rimBoxCol = vec3f(0.85, 0.80, 0.72);
    } else if (lightMode == 3) {
        skyBot = vec3f(0.14, 0.14, 0.15);
        skyTop = vec3f(0.28, 0.28, 0.30);
        keyBoxCol = vec3f(0.70, 0.72, 0.76);
        fillBoxCol = vec3f(0.82, 0.80, 0.78);
        rimBoxCol = vec3f(2.60, 2.48, 2.28);
    } else {
        skyBot = vec3f(0.17, 0.17, 0.18);
        skyTop = vec3f(0.32, 0.33, 0.36);
        keyBoxCol = vec3f(2.05, 1.98, 1.88);
        fillBoxCol = vec3f(0.82, 0.88, 0.96);
        rimBoxCol = vec3f(1.25, 1.18, 1.08);
    }

    var col = mix(skyBot, skyTop, smoothstep(-0.08, 0.65, dir.y));

    let overhead = smoothstep(0.68, 0.94, dir.y) * smoothstep(0.65, 0.15, abs(dir.x));
    col += mix(vec3f(0.42), vec3f(0.42, 0.43, 0.45), f32(lightMode != 1)) * overhead;

    let keyDir = select(normalize(vec3f(-0.62, 0.66, 0.42)), normalize(vec3f(-0.92, 0.26, 0.28)), lightMode == 2);
    let keySpot = smoothstep(0.76, 0.93, dot(dir, keyDir));
    col += keyBoxCol * keySpot;

    let fillDir = normalize(vec3f(0.78, 0.44, 0.44));
    let fillSpot = smoothstep(0.72, 0.91, dot(dir, fillDir));
    col += fillBoxCol * fillSpot;

    let rimDir = select(normalize(vec3f(0.38, 0.52, -0.76)), normalize(vec3f(-0.18, 0.46, -0.87)), lightMode == 3);
    let rimSpot = smoothstep(0.78, 0.95, dot(dir, rimDir));
    col += rimBoxCol * rimSpot;

    let negFlagL = smoothstep(0.72, 0.90, dot(dir, normalize(vec3f(-0.88, 0.14, -0.45))));
    let negFlagR = smoothstep(0.74, 0.92, dot(dir, normalize(vec3f(0.92, 0.10, -0.35))));
    let negMask = clamp(negFlagL * 0.68 + negFlagR * 0.62, 0.0, 0.78);
    col *= (1.0 - negMask);

    col = mix(col * 0.55, col, smoothstep(-0.22, 0.04, dir.y));
    return col;
}

fn D_GGX(NoH: f32, a: f32) -> f32 {
    let a2 = a * a;
    let d = NoH * NoH * (a2 - 1.0) + 1.0;
    return a2 / (PI * d * d + 1e-6);
}

fn G_SchlickGGX(NoV: f32, k: f32) -> f32 {
    return NoV / (NoV * (1.0 - k) + k + 1e-6);
}

fn G_Smith(NoV: f32, NoL: f32, roughness: f32) -> f32 {
    let r = roughness + 1.0;
    let k = (r * r) / 8.0;
    return G_SchlickGGX(NoV, k) * G_SchlickGGX(NoL, k);
}

fn F_Schlick(cosTheta: f32, F0: vec3f) -> vec3f {
    return F0 + (vec3f(1.0) - F0) * pow(clamp(1.0 - cosTheta, 0.0, 1.0), 5.0);
}

fn evalDirectPBR(N: vec3f, V: vec3f, L: vec3f, lightCol: vec3f, albedo: vec3f, roughness: f32, F0: vec3f) -> vec3f {
    let NoL = max(dot(N, L), 0.0);
    if (NoL <= 0.0) { return vec3f(0.0); }
    let NoV = max(dot(N, V), 0.001);
    let H = normalize(V + L);
    let NoH = max(dot(N, H), 0.0);
    let VoH = max(dot(V, H), 0.0);

    let a = max(roughness * roughness, 0.008);
    let D = D_GGX(NoH, a);
    let G = G_Smith(NoV, NoL, roughness);
    let F = F_Schlick(VoH, F0);

    let spec = (D * G * F) / (4.0 * NoV * NoL + 1e-4);
    let kD = vec3f(1.0) - F;
    let diff = kD * albedo / PI;
    return (diff + spec) * lightCol * NoL;
}

struct CoffeeMat {
    albedo: vec3f,
    roughness: f32,
    F0: vec3f,
    microN: vec3f,
    oilGlintMask: f32,
    chaffMask: f32,
    creviceAO: f32,
};

fn evalCoffeeMaterial(p: vec3f, N: vec3f, g: f32, lightMode: i32) -> CoffeeMat {
    var m: CoffeeMat;

    let freq1 = mix(24.0, 10.2, g);
    let freq2 = mix(46.0, 22.0, g);
    let v1 = facetedVoronoi3D(p * freq1 + vec3f(2.3, 0.7, -1.9));
    let v2 = facetedVoronoi3D(p * freq2 + vec3f(-5.1, 3.4, 4.2));

    let fineDust = fbm3(p * mix(115.0, 68.0, g));
    let porePit = vnoise3(p * mix(190.0, 120.0, g));
    let grainVar = hash11(v1.z * 271.3);
    let subVar = hash11(v2.z * 149.7);

    let crevice = smoothstep(0.02, 0.24, v1.y) * smoothstep(0.88, 0.25, v1.x);
    m.creviceAO = mix(0.44, 1.0, crevice);

    let powderWeight = clamp((1.0 - crevice) * 0.65 + (1.0 - g) * 0.42 + (fineDust - 0.5) * 0.25, 0.0, 1.0);

    let darkRoastOuter = vec3f(0.032, 0.015, 0.007);
    let deepEspresso = vec3f(0.050, 0.024, 0.011);
    let fracturedCore = vec3f(0.088, 0.044, 0.019);
    let finePowderCol = vec3f(0.058, 0.030, 0.014);

    var boulderCol = mix(darkRoastOuter, deepEspresso, grainVar);
    let brokenFace = v1.w * smoothstep(0.25, 0.75, subVar);
    boulderCol = mix(boulderCol, fracturedCore, brokenFace * 0.58);
    boulderCol *= mix(0.84, 1.12, porePit);

    var col = mix(boulderCol, finePowderCol * mix(0.88, 1.12, fineDust), powderWeight * 0.62);

    let vChaff = facetedVoronoi3D(p * mix(38.0, 20.0, g) + vec3f(19.2, -11.7, 6.4));
    let chaffSeed = hash11(vChaff.z * 523.9);
    let chaffMask = smoothstep(0.938, 0.962, chaffSeed)
                  * smoothstep(0.58, 0.28, vChaff.x)
                  * smoothstep(0.04, 0.14, vChaff.y);
    let chaffCol = mix(vec3f(0.56, 0.44, 0.28), vec3f(0.70, 0.58, 0.40), hash11(vChaff.z * 97.1));
    col = mix(col, chaffCol, chaffMask * 0.88);
    m.chaffMask = chaffMask;

    var rough = mix(0.56, 0.74, brokenFace);
    rough = mix(rough, 0.88, powderWeight * 0.72);
    rough = mix(rough, 0.72, chaffMask);
    m.roughness = rough;

    let oilyBean = smoothstep(0.45, 0.85, grainVar) * (1.0 - powderWeight * 0.75) * (1.0 - chaffMask);
    m.F0 = vec3f(mix(0.032, 0.056, oilyBean));
    m.oilGlintMask = oilyBean * crevice;

    let eps = 0.004;
    let q = p * mix(105.0, 62.0, g);
    let f0 = fbm3(q);
    let grad = vec3f(
        fbm3(q + vec3f(eps, 0.0, 0.0)) - f0,
        fbm3(q + vec3f(0.0, eps, 0.0)) - f0,
        fbm3(q + vec3f(0.0, 0.0, eps)) - f0
    ) / eps;
    let bumpStrength = mix(0.24, 0.16, g) * (1.0 - chaffMask * 0.6);
    m.microN = normalize(N - grad * bumpStrength);

    if (lightMode == 1) {
        let lum = dot(col, vec3f(0.2126, 0.7152, 0.0722));
        col = vec3f(lum);
    }

    m.albedo = col;
    return m;
}

fn evalOilGlints(p: vec3f, N: vec3f, V: vec3f, L: vec3f, lightCol: vec3f, mask: f32, g: f32) -> vec3f {
    if (mask <= 0.01) { return vec3f(0.0); }
    let NoL = max(dot(N, L), 0.0);
    if (NoL <= 0.0) { return vec3f(0.0); }

    let H = normalize(V + L);
    let cellScale = mix(135.0, 82.0, g);
    let cell = floor(p * cellScale);
    let rnd = hash33(cell + vec3f(113.7));
    let activeFacet = smoothstep(0.76, 0.86, rnd.x);
    let jitter = normalize(rnd - vec3f(0.5));
    let facetN = normalize(N + jitter * 0.52);

    let NoH = max(dot(facetN, H), 0.0);
    let glint = pow(NoH, 140.0) * activeFacet * mask;
    return lightCol * glint * 1.05 * NoL;
}

fn acesToneMap(x: vec3f) -> vec3f {
    let a = 2.51;
    let b = 0.03;
    let c = 2.43;
    let d = 0.59;
    let e = 0.14;
    return clamp((x * (a * x + b)) / (x * (c * x + d) + e), vec3f(0.0), vec3f(1.0));
}

struct Camera {
    ro: vec3f,
    ta: vec3f,
    fov: f32,
};

fn getCamera() -> Camera {
    var cam: Camera;
    let orbit = sin(u.time * 0.18) * 0.16;
    if (u.cam_mode == 1) {
        let ca = cos(orbit * 0.5);
        let sa = sin(orbit * 0.5);
        let basePos = vec3f(1.12, 0.68, 1.38);
        cam.ro = vec3f(basePos.x * ca - basePos.z * sa, basePos.y, basePos.x * sa + basePos.z * ca);
        cam.ta = vec3f(0.42, 0.24, 0.52);
        cam.fov = 0.42;
    } else {
        let ca = cos(orbit);
        let sa = sin(orbit);
        let basePos = vec3f(2.55, 2.25, 4.15);
        cam.ro = vec3f(basePos.x * ca - basePos.z * sa, basePos.y, basePos.x * sa + basePos.z * ca);
        cam.ta = vec3f(0.0, 0.26, 0.0);
        cam.fov = 0.68;
    }
    return cam;
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    let uv = (fc - 0.5 * u.res) / min(u.res.x, u.res.y);
    let g = clamp(u.open, 0.0, 1.0);

    let cam = getCamera();
    let ro = cam.ro;
    let ta = cam.ta;
    let fov = cam.fov;

    let fw = normalize(ta - ro);
    let rt = normalize(cross(fw, vec3f(0.0, 1.0, 0.0)));
    let up = cross(rt, fw);
    let rd = normalize(fw + (uv.x * rt + uv.y * up) * fov);

    var t = 0.0;
    let tMax = 14.0;
    var hit = false;
    for (var i: i32 = 0; i < 128; i = i + 1) {
        let p = ro + rd * t;
        let d = mapScene(p);
        let prec = 0.00045 * (1.0 + t * 0.35);
        if (d < prec) {
            hit = true;
            break;
        }
        t += d;
        if (t > tMax) { break; }
    }

    var col = vec3f(0.0);

    var keyDir: vec3f;
    var fillDir: vec3f;
    var rimDir: vec3f;
    var keyCol: vec3f;
    var fillCol: vec3f;
    var rimCol: vec3f;
    var shadowSoftness: f32;

    if (u.light_mode == 1) {
        keyDir = normalize(vec3f(-0.62, 0.68, 0.39));
        fillDir = normalize(vec3f(0.74, 0.46, 0.49));
        rimDir = normalize(vec3f(0.32, 0.55, -0.77));
        keyCol = vec3f(2.35);
        fillCol = vec3f(0.88);
        rimCol = vec3f(1.05);
        shadowSoftness = 10.0;
    } else if (u.light_mode == 2) {
        keyDir = normalize(vec3f(-0.92, 0.25, 0.30));
        fillDir = normalize(vec3f(0.70, 0.52, 0.49));
        rimDir = normalize(vec3f(0.45, 0.38, -0.81));
        keyCol = vec3f(3.15, 2.95, 2.68);
        fillCol = vec3f(0.56, 0.62, 0.70);
        rimCol = vec3f(0.95, 0.88, 0.78);
        shadowSoftness = 14.0;
    } else if (u.light_mode == 3) {
        keyDir = normalize(vec3f(-0.22, 0.44, -0.87));
        fillDir = normalize(vec3f(0.45, 0.58, 0.68));
        rimDir = normalize(vec3f(0.62, 0.36, -0.70));
        keyCol = vec3f(3.20, 3.02, 2.75);
        fillCol = vec3f(0.95, 0.96, 1.00);
        rimCol = vec3f(1.55, 1.44, 1.30);
        shadowSoftness = 11.0;
    } else {
        keyDir = normalize(vec3f(-0.60, 0.68, 0.42));
        fillDir = normalize(vec3f(0.76, 0.45, 0.47));
        rimDir = normalize(vec3f(0.36, 0.54, -0.76));
        keyCol = vec3f(2.55, 2.44, 2.30);
        fillCol = vec3f(0.76, 0.83, 0.92);
        rimCol = vec3f(1.18, 1.10, 0.98);
        shadowSoftness = 10.5;
    }

    if (hit) {
        let p = ro + rd * t;
        let V = -rd;

        let dHero = mapHero(p);
        let isBench = (p.y <= dHero + 0.001);

        if (isBench) {
            let N = vec3f(0.0, 1.0, 0.0);
            let r = length(p.xz);

            let microSpeck = vnoise2(p.xz * 48.0) * 0.012 + vnoise2(p.xz * 12.0) * 0.008;
            let ceramicBase = select(
                vec3f(0.59, 0.575, 0.548) - vec3f(microSpeck),
                vec3f(0.57 - microSpeck),
                u.light_mode == 1
            );

            let dustRing = exp(-pow((r - 1.36) / 0.24, 2.0))
                         * (0.45 + 0.55 * fbm2(p.xz * 5.2 + vec2f(2.1)));
            let dustAmt = dustRing * mix(0.22, 0.11, g);
            let dustCol = select(vec3f(0.16, 0.10, 0.055), vec3f(0.18), u.light_mode == 1);
            let albedo = mix(ceramicBase, dustCol, dustAmt);

            let roughness = mix(0.32, 0.68, dustAmt);
            let F0 = vec3f(0.042);

            let shKey = calcSoftShadow(p + N * 0.014, keyDir, shadowSoftness);
            let shRim = calcSoftShadow(p + N * 0.014, rimDir, 7.0);
            let ao = calcAO(p, N);
            let contactAO = mix(0.38, 1.0, ao);

            let direct = evalDirectPBR(N, V, keyDir, keyCol, albedo, roughness, F0) * shKey
                       + evalDirectPBR(N, V, fillDir, fillCol, albedo, roughness, F0) * (0.45 + 0.55 * ao)
                       + evalDirectPBR(N, V, rimDir, rimCol, albedo, roughness, F0) * shRim;

            let envDiff = sampleStudioSky(N, u.light_mode) * albedo * 0.55 * contactAO;
            let R = reflect(-V, N);
            let envSpec = sampleStudioSky(R, u.light_mode)
                        * F_Schlick(max(dot(N, V), 0.0), F0)
                        * (1.0 - roughness * 0.65)
                        * mix(0.35, 1.0, shKey * 0.5 + ao * 0.5);

            let bounceProx = smoothstep(2.1, 1.2, r) * (1.0 - dustAmt);
            let coffeeBounce = select(vec3f(0.022, 0.011, 0.005), vec3f(0.012), u.light_mode == 1);

            col = direct + envDiff + envSpec + coffeeBounce * bounceProx;

            let fog = smoothstep(4.2, 12.5, t);
            let bgCol = sampleStudioSky(rd, u.light_mode) * 1.15;
            col = mix(col, bgCol, fog);
        } else {
            let normEps = select(0.0018, 0.0012, u.cam_mode == 1);
            let N = calcNormalHero(p, normEps);

            let mat = evalCoffeeMaterial(p, N, g, u.light_mode);
            let shadeN = mat.microN;

            let shKey = calcSoftShadow(p + N * 0.014, keyDir, shadowSoftness);
            let shRim = calcSoftShadow(p + N * 0.014, rimDir, 7.5);
            let ao = calcAO(p, N);
            let totalAO = mix(0.32, 1.0, ao * mat.creviceAO);

            let direct = evalDirectPBR(shadeN, V, keyDir, keyCol, mat.albedo, mat.roughness, mat.F0) * shKey
                       + evalDirectPBR(shadeN, V, fillDir, fillCol, mat.albedo, mat.roughness, mat.F0) * mix(0.45, 1.0, ao)
                       + evalDirectPBR(shadeN, V, rimDir, rimCol, mat.albedo, mat.roughness, mat.F0) * shRim;

            let glints = evalOilGlints(p, shadeN, V, keyDir, keyCol, mat.oilGlintMask, g) * shKey
                       + evalOilGlints(p, shadeN, V, rimDir, rimCol, mat.oilGlintMask, g) * shRim * 0.85;

            let envIrr = sampleStudioSky(shadeN, u.light_mode);
            let envDiff = envIrr * mat.albedo * 0.72 * totalAO;

            let R = reflect(-V, shadeN);
            let envSpec = sampleStudioSky(R, u.light_mode)
                        * F_Schlick(max(dot(shadeN, V), 0.0), mat.F0)
                        * (1.0 - mat.roughness * 0.72)
                        * totalAO;

            let multiBounceCol = select(vec3f(0.040, 0.020, 0.009), vec3f(0.028), u.light_mode == 1);
            let multiBounce = multiBounceCol * (0.45 + 0.55 * totalAO)
                            * (0.55 + 0.45 * max(dot(N, keyDir), 0.0));

            let benchUp = clamp(-N.y * 0.5 + 0.5, 0.0, 1.0) * smoothstep(0.45, 0.0, p.y);
            let benchBounce = select(vec3f(0.25, 0.24, 0.22), vec3f(0.24), u.light_mode == 1)
                            * mat.albedo * benchUp * 0.85;

            let fresnelRim = pow(1.0 - max(dot(shadeN, V), 0.0), 3.2);
            let chaffRim = select(vec3f(0.55, 0.38, 0.22), vec3f(0.45), u.light_mode == 1)
                         * fresnelRim * (0.18 + 0.82 * mat.chaffMask)
                         * select(0.35, 1.15, u.light_mode == 3) * totalAO;

            col = direct + glints + envDiff + envSpec + multiBounce + benchBounce + chaffRim;
        }
    } else {
        col = sampleStudioSky(rd, u.light_mode) * 1.15;
    }

    let exposure = select(0.94, select(0.88, 0.92, u.light_mode == 3), u.light_mode == 2);
    col = acesToneMap(col * exposure);

    let vig = 1.0 - 0.14 * dot(uv, uv);
    col *= clamp(vig, 0.78, 1.0);

    col = pow(max(col, vec3f(0.0)), vec3f(1.0 / 2.2));

    return vec4f(col, 1.0);
}
