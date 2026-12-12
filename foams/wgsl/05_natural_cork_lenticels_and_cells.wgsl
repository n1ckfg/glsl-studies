// Natural cork lenticels and cells
// Ported from foams/lib/05_natural_cork_lenticels_and_cells.glsl.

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

fn hash11(p0: f32) -> f32 {
    var p = fract(p0 * 0.1031);
    p = p * (p + 33.33);
    p = p * (p + p);
    return fract(p);
}

fn hash13(p0: vec3f) -> f32 {
    var p3 = fract(p0 * 0.1031);
    p3 = p3 + vec3f(dot(p3, p3.zyx + 31.32));
    return fract((p3.x + p3.y) * p3.z);
}

fn hash33(p0: vec3f) -> vec3f {
    var p3 = fract(p0 * vec3f(0.1031, 0.1030, 0.0973));
    p3 = p3 + vec3f(dot(p3, p3.yxz + 33.33));
    return fract((p3.xxy + p3.yxx) * p3.zyx);
}

fn noise3D(p: vec3f) -> f32 {
    let i = floor(p);
    var f = fract(p);
    f = f * f * (3.0 - 2.0 * f);

    let n000 = hash13(i + vec3f(0.0, 0.0, 0.0));
    let n100 = hash13(i + vec3f(1.0, 0.0, 0.0));
    let n010 = hash13(i + vec3f(0.0, 1.0, 0.0));
    let n110 = hash13(i + vec3f(1.0, 1.0, 0.0));
    let n001 = hash13(i + vec3f(0.0, 0.0, 1.0));
    let n101 = hash13(i + vec3f(1.0, 0.0, 1.0));
    let n011 = hash13(i + vec3f(0.0, 1.0, 1.0));
    let n111 = hash13(i + vec3f(1.0, 1.0, 1.0));

    let nx00 = mix(n000, n100, f.x);
    let nx10 = mix(n010, n110, f.x);
    let nx01 = mix(n001, n101, f.x);
    let nx11 = mix(n011, n111, f.x);

    let nxy0 = mix(nx00, nx10, f.y);
    let nxy1 = mix(nx01, nx11, f.y);

    return mix(nxy0, nxy1, f.z);
}

fn fbm3(p0: vec3f) -> f32 {
    var v = 0.0;
    var a = 0.5;
    var p = p0;
    for (var i: i32 = 0; i < 4; i = i + 1) {
        v = v + a * noise3D(p);
        p = p * 2.04 + vec3f(13.7, 7.3, 19.1);
        a = a * 0.5;
    }
    return v;
}

fn voronoi3D(x: vec3f) -> vec2f {
    let n = floor(x);
    let f = fract(x);
    var d1 = 8.0;
    var d2 = 8.0;
    for (var k: i32 = -1; k <= 1; k = k + 1) {
        for (var j: i32 = -1; j <= 1; j = j + 1) {
            for (var i: i32 = -1; i <= 1; i = i + 1) {
                let g = vec3f(f32(i), f32(j), f32(k));
                let o = hash33(n + g);
                let r = g + o - f;
                let d = dot(r, r);
                if (d < d1) {
                    d2 = d1;
                    d1 = d;
                } else if (d < d2) {
                    d2 = d;
                }
            }
        }
    }
    return vec2f(sqrt(d1), sqrt(d2) - sqrt(d1));
}

const CORK_R: f32 = 0.46;
const CORK_HALF_H: f32 = 0.76;
const CORK_CHAMFER: f32 = 0.055;

fn evalLenticels(p: vec3f) -> vec3f {
    let warp = vec3f(
        noise3D(p * 3.2 + vec3f(4.1, 1.7, 8.3)) - 0.5,
        noise3D(p * 3.8 + vec3f(11.2, 6.4, 2.9)) - 0.5,
        noise3D(p * 3.2 + vec3f(7.5, 13.1, 5.2)) - 0.5,
    );
    let q = p + warp * vec3f(0.08, 0.045, 0.08);

    let qPrimary = q * vec3f(2.35, 11.5, 2.35);
    let n1 = noise3D(qPrimary + vec3f(2.4, 0.8, 5.1));
    let n2 = noise3D(qPrimary * 2.15 + vec3f(9.2, 3.7, 1.4));
    let nBand = noise3D(vec3f(q.x * 1.4, q.y * 5.2, q.z * 1.4) + vec3f(0.3, 4.9, 2.1));

    var chanRaw = n1 * 0.68 + n2 * 0.32;
    chanRaw = chanRaw + (nBand - 0.5) * 0.24;

    let primary = smoothstep(0.60, 0.83, chanRaw);
    let primaryDepth = pow(primary, 1.35);

    let qSec = q * vec3f(4.8, 22.0, 4.8) + vec3f(17.3, 5.9, 11.4);
    let s1 = noise3D(qSec);
    let s2 = noise3D(qSec * 2.2 + vec3f(3.1, 8.4, 6.2));
    let secondary = smoothstep(0.63, 0.86, s1 * 0.65 + s2 * 0.35);

    let endCapFade = smoothstep(CORK_HALF_H - 0.05, CORK_HALF_H, abs(p.y - CORK_HALF_H));
    let endCapPits = smoothstep(0.66, 0.86, noise3D(p * vec3f(11.0, 4.0, 11.0) + warp * 1.5));

    let carved = mix(primaryDepth, endCapPits * 0.45, endCapFade * 0.72);
    let secCarved = mix(secondary, endCapPits * 0.65, endCapFade * 0.6);
    let mask = clamp(max(carved * 1.25, secCarved * 0.75), 0.0, 1.0);

    return vec3f(carved, secCarved, mask);
}

fn evalGrowthRings(p: vec3f) -> f32 {
    let warp = fbm3(p * 2.4 + vec3f(1.5, 0.7, 3.2)) * 0.22;
    let rBark = length(p.xz - vec2f(1.65, -0.85)) + warp;
    let rings = sin(rBark * 34.0) * 0.5 + 0.5;
    let fineRings = sin(rBark * 82.0 + warp * 6.0) * 0.5 + 0.5;
    return clamp(rings * 0.72 + fineRings * 0.28, 0.0, 1.0);
}

fn evalWineStain(p: vec3f, lenticelMask: f32) -> vec2f {
    let open = clamp(u.open, 0.0, 1.0);
    if (open <= 0.001) { return vec2f(0.0); }

    let ringPorosity = evalGrowthRings(p);
    let capillaryNoise = fbm3(p * vec3f(5.5, 3.2, 5.5) + vec3f(3.1, 0.4, 7.8));
    let fineWick = noise3D(p * vec3f(18.0, 12.0, 18.0));

    let baseHeight = open * 0.82;
    let wickBoost = lenticelMask * 0.14 * open
                  + (capillaryNoise - 0.45) * 0.18 * open
                  + (ringPorosity - 0.5) * 0.06 * open
                  + (fineWick - 0.5) * 0.035 * open;

    let meniscus = baseHeight + wickBoost;
    let feather = 0.045 + 0.055 * open;
    let stain = 1.0 - smoothstep(meniscus - feather, meniscus + feather * 0.45, p.y);

    let wetness = (1.0 - smoothstep(meniscus * 0.45, meniscus + 0.02, p.y)) * smoothstep(0.0, 0.15, open);
    return vec2f(clamp(stain, 0.0, 1.0), clamp(wetness, 0.0, 1.0));
}

fn sdChamferCylinder(p: vec3f, r: f32, halfH: f32, ch: f32) -> f32 {
    let d = vec2f(length(p.xz) - r, abs(p.y) - halfH);
    let dBox = min(max(d.x, d.y), 0.0) + length(max(d, vec2f(0.0)));
    let dChamfer = (d.x + d.y + ch) * 0.70710678;
    let k = 0.018;
    let h = clamp(0.5 + 0.5 * (dChamfer - dBox) / k, 0.0, 1.0);
    return mix(dBox, dChamfer, h) + k * h * (1.0 - h);
}

fn mapHero(p: vec3f) -> f32 {
    let q = p - vec3f(0.0, CORK_HALF_H, 0.0);

    let bottomLock = smoothstep(0.0, 0.08, p.y);
    let macroWarp = (noise3D(p * 2.6 + vec3f(0.7, 1.3, 2.1)) - 0.5) * 0.012 * bottomLock;

    var d = sdChamferCylinder(q, CORK_R + macroWarp, CORK_HALF_H, CORK_CHAMFER);

    if (d < 0.12) {
        let lent = evalLenticels(p);

        let carve = (lent.x * 0.048 + lent.y * 0.016) * bottomLock;

        let microGrain = (noise3D(p * 38.0) - 0.5) * 0.0042 * bottomLock;

        d = d + carve + microGrain;
    }

    return d;
}

fn mapScene(p: vec3f) -> f32 {
    return min(mapHero(p), p.y);
}

fn calcHeroNormal(p: vec3f) -> vec3f {
    let e = 0.0008;
    let k = vec2f(1.0, -1.0);
    return normalize(
        k.xyy * mapHero(p + k.xyy * e) +
        k.yyx * mapHero(p + k.yyx * e) +
        k.yxy * mapHero(p + k.yxy * e) +
        k.xxx * mapHero(p + k.xxx * e),
    );
}

fn softShadow(ro: vec3f, rd: vec3f, tMax: f32, k: f32) -> f32 {
    var res = 1.0;
    var t = 0.025;
    for (var i: i32 = 0; i < 64; i = i + 1) {
        let h = mapHero(ro + rd * t);
        res = min(res, k * h / t);
        if (res < 0.001 || t > tMax) { break; }
        t = t + max(h, 0.015);
    }
    return clamp(res, 0.0, 1.0);
}

fn calcAO(p: vec3f, n: vec3f) -> f32 {
    var occ = 0.0;
    var sca = 1.0;
    for (var i: i32 = 0; i < 5; i = i + 1) {
        let h = 0.012 + 0.042 * f32(i);
        let d = mapScene(p + n * h);
        occ = occ + (h - d) * sca;
        sca = sca * 0.72;
    }
    return clamp(1.0 - 2.3 * occ, 0.26, 1.0);
}

fn softboxPanel(rd: vec3f, dir: vec3f, right: vec3f, up: vec3f, halfSize: vec2f, softness: f32) -> f32 {
    let d = dot(rd, dir);
    if (d <= 0.0) { return 0.0; }
    let proj = rd / d - dir;
    let uv = vec2f(dot(proj, right), dot(proj, up));
    let box = smoothstep(halfSize + softness, halfSize - softness, abs(uv));
    return box.x * box.y * smoothstep(0.0, 0.25, d);
}

fn sampleStudioEnv(rd: vec3f, lightMode: i32) -> vec3f {
    let upFade = clamp(rd.y * 0.5 + 0.5, 0.0, 1.0);
    let baseLow = select(vec3f(0.11, 0.105, 0.10), vec3f(0.11), lightMode == 1);
    let baseHigh = select(vec3f(0.22, 0.23, 0.25), vec3f(0.24), lightMode == 1);
    var col = mix(baseLow, baseHigh, smoothstep(0.15, 0.85, upFade));

    let topDir = vec3f(0.0, 1.0, 0.0);
    let topBox = softboxPanel(rd, topDir, vec3f(1.0, 0.0, 0.0), vec3f(0.0, 0.0, 1.0), vec2f(0.85, 0.65), 0.35);

    var keyDir = vec3f(0.0);
    var keyTint = vec3f(0.0);
    var keyStrength = 0.0;
    if (lightMode == 1) {
        keyDir = normalize(vec3f(-0.68, 0.58, 0.45));
        keyTint = vec3f(1.0);
        keyStrength = 1.65;
    } else if (lightMode == 2) {
        keyDir = normalize(vec3f(-0.92, 0.22, 0.32));
        keyTint = vec3f(1.05, 0.96, 0.86);
        keyStrength = 2.1;
    } else if (lightMode == 3) {
        keyDir = normalize(vec3f(0.12, 0.42, -0.90));
        keyTint = vec3f(1.04, 0.98, 0.92);
        keyStrength = 2.4;
    } else {
        keyDir = normalize(vec3f(-0.68, 0.58, 0.45));
        keyTint = vec3f(1.05, 0.98, 0.90);
        keyStrength = 1.75;
    }

    let keyR = normalize(cross(vec3f(0.0, 1.0, 0.0), keyDir));
    let keyU = cross(keyDir, keyR);
    let keyBox = softboxPanel(rd, keyDir, keyR, keyU, vec2f(0.42, 0.34), 0.16);

    let rimDir = normalize(vec3f(0.72, 0.44, -0.53));
    let rimR = normalize(cross(vec3f(0.0, 1.0, 0.0), rimDir));
    let rimU = cross(rimDir, rimR);
    let rimBox = softboxPanel(rd, rimDir, rimR, rimU, vec2f(0.24, 0.52), 0.14);
    let rimTint = select(vec3f(0.90, 0.95, 1.04), vec3f(0.95), lightMode == 1);

    let flagDirL = normalize(vec3f(-0.88, 0.08, -0.46));
    let flagDirR = normalize(vec3f(0.86, 0.12, 0.49));
    let negFlagL = softboxPanel(rd, flagDirL, vec3f(0.0, 1.0, 0.0), normalize(cross(flagDirL, vec3f(0.0, 1.0, 0.0))), vec2f(0.45, 0.45), 0.18);
    let negFlagR = softboxPanel(rd, flagDirR, vec3f(0.0, 1.0, 0.0), normalize(cross(flagDirR, vec3f(0.0, 1.0, 0.0))), vec2f(0.45, 0.45), 0.18);

    col = col + topBox * select(vec3f(0.52, 0.53, 0.56), vec3f(0.55), lightMode == 1);
    col = col + keyBox * keyTint * keyStrength;
    col = col + rimBox * rimTint * select(0.72, 1.15, lightMode == 3);

    col = col * (1.0 - 0.50 * negFlagL);
    col = col * (1.0 - 0.46 * negFlagR);

    return max(col, vec3f(0.085));
}

fn orenNayarDiffuse(N: vec3f, V: vec3f, L: vec3f, roughness: f32) -> f32 {
    let NdotL = max(dot(N, L), 0.0);
    let NdotV = max(dot(N, V), 0.0);
    let sigma2 = roughness * roughness;
    let A = 1.0 - 0.5 * (sigma2 / (sigma2 + 0.33));
    let B = 0.45 * (sigma2 / (sigma2 + 0.09));

    let Lperp = L - N * NdotL;
    let Vperp = V - N * NdotV;
    let lenL = length(Lperp);
    let lenV = length(Vperp);
    let cosPhi = select(0.0, max(0.0, dot(Lperp, Vperp) / (lenL * lenV)), lenL > 1e-4 && lenV > 1e-4);

    let sinAlpha = sqrt(max(0.0, 1.0 - min(NdotL, NdotV) * min(NdotL, NdotV)));
    let tanBeta = sqrt(max(0.0, 1.0 - max(NdotL, NdotV) * max(NdotL, NdotV))) / max(max(NdotL, NdotV), 0.05);

    return NdotL * (A + B * cosPhi * sinAlpha * tanBeta);
}

fn ggxSpecular(N: vec3f, V: vec3f, L: vec3f, roughness: f32, f0: f32) -> f32 {
    let H = normalize(V + L);
    let NdotH = max(dot(N, H), 0.0);
    let NdotV = max(dot(N, V), 0.001);
    let NdotL = max(dot(N, L), 0.001);
    let VdotH = max(dot(V, H), 0.0);

    let a = max(roughness * roughness, 0.04);
    let a2 = a * a;
    let denom = NdotH * NdotH * (a2 - 1.0) + 1.0;
    let D = a2 / (3.14159265 * denom * denom);

    var k = (roughness + 1.0);
    k = (k * k) / 8.0;
    let Gv = NdotV / (NdotV * (1.0 - k) + k);
    let Gl = NdotL / (NdotL * (1.0 - k) + k);

    let F = f0 + (1.0 - f0) * pow(1.0 - VdotH, 5.0);
    return (D * Gv * Gl * F) / (4.0 * NdotV * NdotL + 0.001);
}

fn acesToneMap(x0: vec3f) -> vec3f {
    let a = 2.51;
    let b = 0.03;
    let c = 2.43;
    let d = 0.59;
    let e = 0.14;
    return clamp((x0 * (a * x0 + b)) / (x0 * (c * x0 + d) + e), vec3f(0.0), vec3f(1.0));
}

struct LightRig {
    keyDir: vec3f,
    keyCol: vec3f,
    fillDir: vec3f,
    fillCol: vec3f,
    rimDir: vec3f,
    rimCol: vec3f,
};

fn getLightRig(lightMode: i32) -> LightRig {
    var r: LightRig;
    if (lightMode == 1) {
        r.keyDir = normalize(vec3f(-0.68, 0.58, 0.45));
        r.keyCol = vec3f(2.25);
        r.fillDir = normalize(vec3f(0.75, 0.38, 0.54));
        r.fillCol = vec3f(0.55);
        r.rimDir = normalize(vec3f(0.60, 0.52, -0.61));
        r.rimCol = vec3f(0.85);
    } else if (lightMode == 2) {
        r.keyDir = normalize(vec3f(-0.93, 0.21, 0.29));
        r.keyCol = vec3f(2.85, 2.60, 2.30);
        r.fillDir = normalize(vec3f(0.72, 0.46, 0.52));
        r.fillCol = vec3f(0.32, 0.35, 0.40);
        r.rimDir = normalize(vec3f(0.68, 0.36, -0.64));
        r.rimCol = vec3f(0.95, 0.90, 0.85);
    } else if (lightMode == 3) {
        r.keyDir = normalize(vec3f(0.14, 0.46, -0.88));
        r.keyCol = vec3f(3.10, 2.90, 2.65);
        r.fillDir = normalize(vec3f(-0.52, 0.48, 0.70));
        r.fillCol = vec3f(0.62, 0.60, 0.58);
        r.rimDir = normalize(vec3f(-0.74, 0.38, -0.55));
        r.rimCol = vec3f(1.15, 1.18, 1.25);
    } else {
        r.keyDir = normalize(vec3f(-0.68, 0.58, 0.45));
        r.keyCol = vec3f(2.35, 2.22, 2.04);
        r.fillDir = normalize(vec3f(0.76, 0.40, 0.51));
        r.fillCol = vec3f(0.46, 0.50, 0.56);
        r.rimDir = normalize(vec3f(0.62, 0.50, -0.60));
        r.rimCol = vec3f(0.92, 0.96, 1.04);
    }
    return r;
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    let uv = (fc - 0.5 * u.res) / u.res.y;

    var ro: vec3f;
    var ta: vec3f;
    var fov: f32;
    if (u.cam_mode == 1) {
        ro = vec3f(0.50, 0.68, 1.32);
        ta = vec3f(0.02, 0.60, 0.04);
        fov = 2.45;
    } else {
        ro = vec3f(1.50, 1.72, 3.55);
        ta = vec3f(0.0, 0.72, 0.0);
        fov = 1.75;
    }

    let ww = normalize(ta - ro);
    let uu = normalize(cross(ww, vec3f(0.0, 1.0, 0.0)));
    let vv = cross(uu, ww);
    let rd = normalize(uv.x * uu + uv.y * vv + fov * ww);

    var t = 0.0;
    let tMax = 18.0;
    var hit = false;
    for (var i: i32 = 0; i < 128; i = i + 1) {
        let p = ro + rd * t;
        let d = mapScene(p);
        if (d < 0.0007) {
            hit = true;
            break;
        }
        let stepScale = select(0.90, 0.65, d < 0.14);
        t = t + d * stepScale;
        if (t > tMax) { break; }
    }

    var col = sampleStudioEnv(rd, u.light_mode);

    if (hit) {
        let p = ro + rd * t;
        let dHero = mapHero(p);
        let isBench = (p.y <= dHero + 0.001);

        let rig = getLightRig(u.light_mode);
        let keyDir = rig.keyDir;
        let keyCol = rig.keyCol;
        let fillDir = rig.fillDir;
        let fillCol = rig.fillCol;
        let rimDir = rig.rimDir;
        let rimCol = rig.rimCol;

        let V = -rd;
        var N: vec3f;
        var albedo: vec3f;
        var roughness: f32;
        var specF0: f32;
        var velvetSheen: f32 = 0.0;

        if (isBench) {
            N = vec3f(0.0, 1.0, 0.0);
            let benchGrain = fbm3(vec3f(p.xz * 7.5, 0.4));
            let fineSpeck = noise3D(vec3f(p.xz * 42.0, 1.2));
            let radialVig = smoothstep(4.8, 0.6, length(p.xz));

            let benchWarm = vec3f(0.56, 0.54, 0.51);
            let benchNeutral = vec3f(0.54);
            albedo = select(benchWarm, benchNeutral, u.light_mode == 1);
            albedo = albedo * mix(0.84, 1.03, radialVig);
            albedo = albedo * (0.95 + 0.07 * benchGrain + 0.03 * (fineSpeck - 0.5));

            roughness = 0.88;
            specF0 = 0.028;
        } else {
            N = calcHeroNormal(p);

            let cellCoarse = voronoi3D(p * 34.0);
            let cellFine = voronoi3D(p * 86.0);
            let cellWall = smoothstep(0.03, 0.16, cellCoarse.y) * 0.55 + smoothstep(0.03, 0.18, cellFine.y) * 0.45;
            let cellCore = smoothstep(0.0, 0.65, cellCoarse.x);

            let cellGrad = vec3f(
                noise3D(p * 64.0 + vec3f(0.02, 0.0, 0.0)) - noise3D(p * 64.0 - vec3f(0.02, 0.0, 0.0)),
                noise3D(p * 64.0 + vec3f(0.0, 0.02, 0.0)) - noise3D(p * 64.0 - vec3f(0.0, 0.02, 0.0)),
                noise3D(p * 64.0 + vec3f(0.0, 0.0, 0.02)) - noise3D(p * 64.0 - vec3f(0.0, 0.0, 0.02)),
            );
            N = normalize(N + cellGrad * 0.14);

            let lent = evalLenticels(p);
            let rings = evalGrowthRings(p);
            let macroPatch = fbm3(p * 2.8 + vec3f(5.2, 1.9, 8.4));

            let corkLight = vec3f(0.68, 0.50, 0.31);
            let corkMid = vec3f(0.55, 0.38, 0.22);
            let corkBand = vec3f(0.45, 0.30, 0.17);

            var baseCork = mix(corkMid, corkLight, clamp(0.45 + 0.40 * macroPatch + 0.20 * cellWall, 0.0, 1.0));
            baseCork = mix(baseCork, corkBand, (1.0 - rings) * 0.32);
            baseCork = baseCork * mix(0.84, 1.06, cellWall * 0.7 + cellCore * 0.3);

            let lentDust = noise3D(p * 52.0 + vec3f(3.7, 9.1, 2.4));
            let lenticelRim = vec3f(0.26, 0.115, 0.060);
            let lenticelDeep = vec3f(0.14, 0.060, 0.036);
            var lentCol = mix(lenticelRim, lenticelDeep, clamp(lent.x * 1.45, 0.0, 1.0));
            lentCol = lentCol * (0.85 + 0.30 * lentDust);

            let lentBlend = smoothstep(0.06, 0.72, lent.z);
            albedo = mix(baseCork, lentCol, lentBlend);

            roughness = mix(0.90, 0.97, lentBlend);
            roughness = roughness + (1.0 - cellWall) * 0.04;
            specF0 = mix(0.022, 0.012, lentBlend);
            velvetSheen = mix(0.16, 0.04, lentBlend);

            let wine = evalWineStain(p, lent.z);
            let wineStain = wine.x;
            let wineWet = wine.y;

            if (wineStain > 0.001) {
                let wineFeather = vec3f(0.28, 0.048, 0.078);
                let wineDeep = vec3f(0.145, 0.022, 0.042);
                let wineInPore = vec3f(0.095, 0.018, 0.032);

                var wineTint = mix(wineFeather, wineDeep, smoothstep(0.15, 0.85, wineWet));
                wineTint = mix(wineTint, wineInPore, lentBlend * 0.75);

                let stainedCork = mix(albedo * vec3f(0.55, 0.16, 0.22), wineTint, 0.78);
                albedo = mix(albedo, stainedCork, wineStain);

                roughness = mix(roughness, mix(0.46, 0.66, lentBlend), wineWet * 0.82);
                specF0 = mix(specF0, 0.042, wineWet * 0.80);
                velvetSheen = velvetSheen * (1.0 - 0.75 * wineWet);
            }
        }

        let shKey = softShadow(p + N * 0.014, keyDir, 6.0, 12.0);
        let shRim = softShadow(p + N * 0.014, rimDir, 6.0, 10.0);
        var ao = calcAO(p, N);

        if (!isBench) {
            let lentAO = evalLenticels(p);
            ao = ao * (1.0 - 0.42 * lentAO.x);
        }

        let diffKey = orenNayarDiffuse(N, V, keyDir, roughness);
        let diffFill = orenNayarDiffuse(N, V, fillDir, roughness);
        let diffRim = orenNayarDiffuse(N, V, rimDir, roughness);

        let specKey = ggxSpecular(N, V, keyDir, roughness, specF0) * max(dot(N, keyDir), 0.0);
        let specRim = ggxSpecular(N, V, rimDir, roughness, specF0) * max(dot(N, rimDir), 0.0);

        var direct = vec3f(0.0);
        direct = direct + (albedo * diffKey + vec3f(specKey)) * keyCol * shKey;
        direct = direct + (albedo * diffFill) * fillCol * mix(0.55, 1.0, ao);
        direct = direct + (albedo * diffRim + vec3f(specRim)) * rimCol * shRim;

        let envDiff = sampleStudioEnv(N, u.light_mode);
        let R = reflect(-V, N);
        let envSpec = sampleStudioEnv(R, u.light_mode);
        let fresnel = specF0 + (1.0 - specF0) * pow(1.0 - max(dot(N, V), 0.0), 5.0);

        var ambient = albedo * envDiff * 0.64 * ao;
        ambient = ambient + envSpec * fresnel * (1.0 - roughness * 0.85) * ao;

        if (!isBench) {
            ambient = ambient + albedo * 0.055 + vec3f(0.0055, 0.0042, 0.0034);
        }

        if (!isBench && velvetSheen > 0.001) {
            let grazing = pow(1.0 - max(dot(N, V), 0.0), 3.2);
            var sheenCol = mix(albedo * 1.45, vec3f(0.95, 0.86, 0.72), 0.35);
            if (u.light_mode == 1) { sheenCol = mix(albedo * 1.45, vec3f(0.92), 0.35); }
            ambient = ambient + sheenCol * grazing * velvetSheen * (0.35 + 0.65 * shKey) * ao;
        }

        if (!isBench) {
            let benchBounce = clamp(-N.y * 0.5 + 0.5, 0.0, 1.0) * smoothstep(0.65, 0.0, p.y);
            let bounceCol = select(vec3f(0.20, 0.19, 0.17), vec3f(0.18), u.light_mode == 1);
            ambient = ambient + albedo * bounceCol * benchBounce * 0.45 * ao;
        }

        col = direct + ambient;

        if (isBench) {
            let fog = smoothstep(3.2, 12.5, t);
            col = mix(col, sampleStudioEnv(rd, u.light_mode), fog);
        }
    }

    col = col * 0.92;
    col = acesToneMap(col);

    let vig = 1.0 - 0.14 * dot(uv, uv);
    col = col * clamp(vig, 0.82, 1.0);

    if (u.light_mode == 1) {
        col = vec3f(dot(col, vec3f(0.2126, 0.7152, 0.0722)));
    }

    col = pow(max(col, vec3f(0.0)), vec3f(1.0 / 2.2));

    return vec4f(col, 1.0);
}
