// Acoustic wedge micro foam
// Ported from foams/lib/09_acoustic_wedge_micro_foam.glsl.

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
const TILE_HALF: f32 = 0.92;
const BASE_H: f32 = 0.12;
const WEDGE_H: f32 = 0.30;
const TILE_TOP: f32 = BASE_H + WEDGE_H;
const PITCH: f32 = TILE_HALF * 0.25;

fn hash12(p: vec2f) -> f32 {
    var p3 = fract(vec3f(p.xyx) * 0.1031);
    p3 = p3 + vec3f(dot(p3, p3.yzx + 33.33));
    return fract((p3.x + p3.y) * p3.z);
}

fn hash33(p0: vec3f) -> vec3f {
    var p3 = fract(p0 * vec3f(0.1031, 0.1030, 0.0973));
    p3 = p3 + vec3f(dot(p3, p3.yxz + 33.33));
    return fract((p3.xxy + p3.yxx) * p3.zyx);
}

fn noise3D(p: vec3f) -> f32 {
    let i = floor(p);
    let f = fract(p);
    let e = f * f * (3.0 - 2.0 * f);

    let n000 = hash33(i + vec3f(0.0, 0.0, 0.0)).x;
    let n100 = hash33(i + vec3f(1.0, 0.0, 0.0)).x;
    let n010 = hash33(i + vec3f(0.0, 1.0, 0.0)).x;
    let n110 = hash33(i + vec3f(1.0, 1.0, 0.0)).x;
    let n001 = hash33(i + vec3f(0.0, 0.0, 1.0)).x;
    let n101 = hash33(i + vec3f(1.0, 0.0, 1.0)).x;
    let n011 = hash33(i + vec3f(0.0, 1.0, 1.0)).x;
    let n111 = hash33(i + vec3f(1.0, 1.0, 1.0)).x;

    let nx00 = mix(n000, n100, e.x);
    let nx10 = mix(n010, n110, e.x);
    let nx01 = mix(n001, n101, e.x);
    let nx11 = mix(n011, n111, e.x);

    let nxy0 = mix(nx00, nx10, e.y);
    let nxy1 = mix(nx01, nx11, e.y);
    return mix(nxy0, nxy1, e.z);
}

struct Vor {
    val: vec3f,
    cellRand: vec3f,
};

fn voronoi3D(x: vec3f) -> Vor {
    let n = floor(x);
    let f = fract(x);

    var md1 = 8.0;
    var md2 = 8.0;
    var bestRand = vec3f(0.5);

    for (var k: i32 = -1; k <= 1; k = k + 1) {
        for (var j: i32 = -1; j <= 1; j = j + 1) {
            for (var i: i32 = -1; i <= 1; i = i + 1) {
                let g = vec3f(f32(i), f32(j), f32(k));
                let o = hash33(n + g);
                let r = g + o - f;
                let d = dot(r, r);
                if (d < md1) {
                    md2 = md1;
                    md1 = d;
                    bestRand = o;
                } else if (d < md2) {
                    md2 = d;
                }
            }
        }
    }
    let f1 = sqrt(md1);
    let f2 = sqrt(md2);
    var res: Vor;
    res.val = vec3f(f1, f2 - f1, bestRand.x);
    res.cellRand = bestRand;
    return res;
}

fn triWedge(uu: f32) -> f32 {
    let f = fract(uu) - 0.5;
    let rPeak = 0.022;
    let rValley = 0.016;
    let a = sqrt(f * f + rPeak * rPeak);
    let b = 0.5 - a;
    let v = 0.5 * (b + sqrt(b * b + rValley * rValley));
    return clamp((v - 0.0078) * 2.10, 0.0, 1.0);
}

fn smoothBevel(d: f32, r0: f32, r1: f32) -> f32 {
    let t = clamp((d - r0) / (r1 - r0), 0.0, 1.0);
    return t * t * (3.0 - 2.0 * t) * 0.35 + t * 0.65;
}

fn checkerboardMask(xz: vec2f) -> f32 {
    let sx = smoothstep(-0.004, 0.004, xz.x);
    let sz = smoothstep(-0.004, 0.004, xz.y);
    return sx * (1.0 - sz) + (1.0 - sx) * sz;
}

fn wedgeProfile(xz: vec2f) -> f32 {
    let morph = smoothstep(0.0, 1.0, clamp(u.open, 0.0, 1.0));
    var hx = triWedge(xz.x / PITCH);
    var hz = triWedge(xz.y / PITCH);

    let taperX = mix(1.0, smoothBevel(abs(xz.x), 0.006, 0.088), morph);
    let taperZ = mix(1.0, smoothBevel(abs(xz.y), 0.006, 0.088), morph);
    hx = hx * taperZ;
    hz = hz * taperX;

    let cb = checkerboardMask(xz);
    var w = mix(hx, hz, cb * morph);

    let edgeD = vec2f(TILE_HALF) - abs(xz);
    let edgeTaper = smoothstep(0.0, 0.022, min(edgeD.x, edgeD.y));
    w = mix(w * 0.90, w, edgeTaper);

    return w;
}

fn sdRoundBox(p: vec3f, b: vec3f, r: f32) -> f32 {
    let q = abs(p) - b + r;
    return length(max(q, vec3f(0.0))) + min(max(q.x, max(q.y, q.z)), 0.0) - r;
}

fn mapHero(p: vec3f) -> f32 {
    let dBox = sdRoundBox(
        p - vec3f(0.0, TILE_TOP * 0.5, 0.0),
        vec3f(TILE_HALF, TILE_TOP * 0.5, TILE_HALF),
        0.012,
    );

    if (dBox > 0.12) { return dBox; }

    let wp = wedgeProfile(p.xz);
    var surfY = BASE_H + WEDGE_H * wp;

    let microDisp = (noise3D(p * 42.0) - 0.5) * 0.0020;
    surfY = surfY + microDisp;

    let dWedge = (p.y - surfY) * 0.28;

    let k = 0.007;
    let h = max(k - abs(dBox - dWedge), 0.0) / k;
    return max(dBox, dWedge) + h * h * k * 0.25;
}

fn mapScene(p: vec3f) -> f32 {
    return min(mapHero(p), p.y);
}

fn calcNormalHero(p: vec3f) -> vec3f {
    let k = vec2f(1.0, -1.0);
    let e = 0.00055;
    return normalize(
        k.xyy * mapHero(p + k.xyy * e) +
        k.yyx * mapHero(p + k.yyx * e) +
        k.yxy * mapHero(p + k.yxy * e) +
        k.xxx * mapHero(p + k.xxx * e),
    );
}

fn calcSoftShadow(ro: vec3f, rd: vec3f, tMax: f32, k: f32) -> f32 {
    var res = 1.0;
    var t = 0.025;
    for (var i: i32 = 0; i < 64; i = i + 1) {
        let h = mapHero(ro + rd * t);
        res = min(res, k * h / t);
        if (res < 0.002 || t > tMax) { break; }
        t = t + max(h, 0.015);
    }
    return clamp(res, 0.0, 1.0);
}

fn calcAO(p: vec3f, n: vec3f) -> f32 {
    var occ = 0.0;
    var sca = 1.0;
    for (var i: i32 = 0; i < 6; i = i + 1) {
        let h = 0.012 + 0.048 * f32(i) * f32(i) * 0.36;
        let d = mapScene(p + n * h);
        occ = occ + (h - d) * sca;
        sca = sca * 0.72;
    }
    return clamp(1.0 - 2.4 * occ, 0.0, 1.0);
}

struct LightRig {
    keyDir: vec3f,
    keyCol: vec3f,
    fillDir: vec3f,
    fillCol: vec3f,
    rimDir: vec3f,
    rimCol: vec3f,
    neutral: f32,
};

fn getLightRig(mode: i32) -> LightRig {
    var rig: LightRig;
    rig.neutral = select(0.0, 1.0, mode == 1);

    if (mode == 1) {
        rig.keyDir = normalize(vec3f(-0.58, 0.74, 0.44));
        rig.keyCol = vec3f(1.0) * 2.55;
        rig.fillDir = normalize(vec3f(0.76, 0.48, 0.44));
        rig.fillCol = vec3f(1.0) * 0.68;
        rig.rimDir = normalize(vec3f(0.32, 0.58, -0.75));
        rig.rimCol = vec3f(1.0) * 1.05;
    } else if (mode == 2) {
        rig.keyDir = normalize(vec3f(-0.92, 0.26, 0.28));
        rig.keyCol = vec3f(1.04, 0.99, 0.93) * 3.10;
        rig.fillDir = normalize(vec3f(0.75, 0.55, 0.36));
        rig.fillCol = vec3f(0.86, 0.92, 1.02) * 0.55;
        rig.rimDir = normalize(vec3f(0.55, 0.32, -0.77));
        rig.rimCol = vec3f(0.96, 0.98, 1.04) * 1.10;
    } else if (mode == 3) {
        rig.keyDir = normalize(vec3f(0.24, 0.46, -0.85));
        rig.keyCol = vec3f(1.02, 1.00, 0.98) * 3.35;
        rig.fillDir = normalize(vec3f(-0.52, 0.62, 0.58));
        rig.fillCol = vec3f(0.90, 0.94, 1.00) * 0.78;
        rig.rimDir = normalize(vec3f(-0.68, 0.35, -0.64));
        rig.rimCol = vec3f(0.95, 0.97, 1.03) * 1.25;
    } else {
        rig.keyDir = normalize(vec3f(-0.58, 0.74, 0.44));
        rig.keyCol = vec3f(1.03, 1.00, 0.96) * 2.65;
        rig.fillDir = normalize(vec3f(0.76, 0.48, 0.44));
        rig.fillCol = vec3f(0.88, 0.93, 1.02) * 0.72;
        rig.rimDir = normalize(vec3f(0.32, 0.58, -0.75));
        rig.rimCol = vec3f(0.94, 0.97, 1.03) * 1.15;
    }
    return rig;
}

fn studioEnv(rd: vec3f, rig: LightRig) -> vec3f {
    let up = clamp(rd.y * 0.5 + 0.5, 0.0, 1.0);
    let lowCol = mix(vec3f(0.16, 0.165, 0.175), vec3f(0.165), rig.neutral);
    let highCol = mix(vec3f(0.34, 0.35, 0.37), vec3f(0.35), rig.neutral);
    var env = mix(lowCol, highCol, smoothstep(0.15, 0.95, up));

    let sbKey = smoothstep(0.74, 0.93, dot(rd, rig.keyDir));
    env = env + rig.keyCol * 0.48 * sbKey;

    let scrim = smoothstep(0.58, 0.96, rd.y);
    env = env + mix(vec3f(0.24, 0.245, 0.255), vec3f(0.245), rig.neutral) * scrim;

    let sbFill = smoothstep(0.68, 0.91, dot(rd, rig.fillDir));
    env = env + rig.fillCol * 0.42 * sbFill;

    let sbRim = smoothstep(0.78, 0.95, dot(rd, rig.rimDir));
    env = env + rig.rimCol * 0.45 * sbRim;

    let flagDir1 = normalize(vec3f(0.85, 0.22, -0.45));
    let flagDir2 = normalize(vec3f(-0.82, 0.18, -0.54));
    let negFlag1 = smoothstep(0.66, 0.88, dot(rd, flagDir1));
    let negFlag2 = smoothstep(0.72, 0.92, dot(rd, flagDir2));
    env = env * (1.0 - 0.58 * negFlag1) * (1.0 - 0.48 * negFlag2);

    return env;
}

fn orenNayarDiffuse(N: vec3f, V: vec3f, L: vec3f, roughness: f32) -> f32 {
    let NdotL = max(dot(N, L), 0.0);
    let NdotV = max(dot(N, V), 0.0);
    let sigma2 = roughness * roughness;
    let A = 1.0 - 0.5 * (sigma2 / (sigma2 + 0.33));
    let B = 0.45 * (sigma2 / (sigma2 + 0.09));

    let lProj = L - N * NdotL;
    let vProj = V - N * NdotV;
    let lenL = length(lProj);
    let lenV = length(vProj);
    let cosPhiDiff = select(0.0, max(0.0, dot(lProj / lenL, vProj / lenV)), lenL > 1e-4 && lenV > 1e-4);

    let sinAlpha = sqrt(max(0.0, 1.0 - min(NdotL, NdotV) * min(NdotL, NdotV)));
    let tanBeta = sqrt(max(0.0, 1.0 - max(NdotL, NdotV) * max(NdotL, NdotV)))
                / max(max(NdotL, NdotV), 0.001);

    return NdotL * (A + B * cosPhiDiff * sinAlpha * tanBeta);
}

fn ggxSpec(N: vec3f, V: vec3f, L: vec3f, rough: f32, f0: f32) -> f32 {
    let H = normalize(L + V);
    let NdotH = max(dot(N, H), 0.0);
    let NdotL = max(dot(N, L), 0.0);
    let NdotV = max(dot(N, V), 0.001);
    let VdotH = max(dot(V, H), 0.0);

    let a = rough * rough;
    let a2 = a * a;
    let denom = NdotH * NdotH * (a2 - 1.0) + 1.0;
    let D = a2 / (PI * denom * denom + 1e-5);

    var k = (rough + 1.0);
    k = (k * k) * 0.125;
    let gV = NdotV / (NdotV * (1.0 - k) + k);
    let gL = NdotL / (NdotL * (1.0 - k) + k);
    let G = gV * gL;

    let F = f0 + (1.0 - f0) * pow(1.0 - VdotH, 5.0);
    return (D * G * F) / (4.0 * NdotV * NdotL + 1e-4) * NdotL;
}

fn shadeHeroFoam(p: vec3f, Ngeom: vec3f, V: vec3f, rig: LightRig, fw: f32) -> vec3f {
    let poreFilter = smoothstep(0.0085, 0.0012, fw);
    let glintFilter = clamp(1.0 / (1.0 + fw * 145.0), 0.22, 1.0);

    let vp1 = voronoi3D(p * 78.0);
    let cellR1 = vp1.cellRand;
    let vPore1 = vp1.val;
    let vp2 = voronoi3D(p * 165.0);
    let cellR2 = vp2.cellRand;
    let vPore2 = vp2.val;

    let wall1 = smoothstep(0.18, 0.035, vPore1.y);
    let wall2 = smoothstep(0.22, 0.045, vPore2.y);
    var poreCavity = mix(0.68, 1.0, wall1 * 0.68 + wall2 * 0.32);
    poreCavity = mix(0.86, poreCavity, 0.45 + 0.55 * poreFilter);

    let nJitter = (cellR1 - vec3f(0.5)) * 0.24 + (cellR2 - vec3f(0.5)) * 0.18;
    let N = normalize(Ngeom + nJitter * (0.28 + 0.52 * poreFilter));

    let wp = wedgeProfile(p.xz);
    let ao = calcAO(p, Ngeom);
    let valleyTrap = mix(0.28, 1.0, smoothstep(0.0, 0.78, wp));
    let totalAO = ao * mix(0.62, 1.0, valleyTrap);

    let baseCharcoal = mix(vec3f(0.056, 0.058, 0.063), vec3f(0.059), rig.neutral);
    let crestLift = smoothstep(0.65, 1.0, wp) * 0.14;
    let albedo = baseCharcoal * poreCavity * (1.0 + crestLift);

    let shKey = calcSoftShadow(p + Ngeom * 0.014, rig.keyDir, 3.8, 12.0);
    let shFill = calcSoftShadow(p + Ngeom * 0.014, rig.fillDir, 3.2, 6.0);
    let shRim = calcSoftShadow(p + Ngeom * 0.014, rig.rimDir, 3.5, 9.0);

    let roughMatte = 0.94;
    var diff = vec3f(0.0);
    diff = diff + rig.keyCol * orenNayarDiffuse(N, V, rig.keyDir, roughMatte) * shKey;
    diff = diff + rig.fillCol * orenNayarDiffuse(N, V, rig.fillDir, roughMatte) * shFill;
    diff = diff + rig.rimCol * orenNayarDiffuse(N, V, rig.rimDir, roughMatte) * shRim;

    let envDiff = studioEnv(N, rig);
    let benchBounce = mix(vec3f(0.11, 0.11, 0.115), vec3f(0.112), rig.neutral)
                    * (0.5 - 0.5 * N.y) * smoothstep(0.35, 0.0, p.y);
    let ambient = (envDiff * 0.58 + benchBounce) * (0.32 + 0.68 * totalAO);

    var col = albedo * (diff + ambient);

    let NdotV = max(dot(N, V), 0.0);
    let fresnelVelvet = pow(1.0 - NdotV, 3.4);
    let sheenTint = mix(vec3f(0.18, 0.19, 0.21), vec3f(0.19), rig.neutral);
    let sheenMask = (0.45 + 0.55 * wall1) * (0.35 + 0.65 * totalAO);
    let lightRimWrap = 0.25
        + 0.45 * max(dot(Ngeom, rig.keyDir) * 0.5 + 0.5, 0.0) * (0.3 + 0.7 * shKey)
        + 0.35 * max(dot(Ngeom, rig.rimDir) * 0.5 + 0.5, 0.0) * (0.3 + 0.7 * shRim);
    col = col + sheenTint * fresnelVelvet * sheenMask * lightRimWrap * 0.36;

    var broadSpec = 0.0;
    broadSpec = broadSpec + ggxSpec(N, V, rig.keyDir, 0.52, 0.035) * shKey;
    broadSpec = broadSpec + ggxSpec(N, V, rig.fillDir, 0.58, 0.035) * shFill * 0.45;
    broadSpec = broadSpec + ggxSpec(N, V, rig.rimDir, 0.48, 0.035) * shRim * 0.65;
    col = col + vec3f(broadSpec) * wall1 * totalAO * 0.32;

    let vpG = voronoi3D(p * 235.0);
    let glintR = vpG.cellRand;
    let vGlint = vpG.val;
    let glintWall = smoothstep(0.24, 0.05, vGlint.y);
    let facetDir = normalize(glintR * 2.0 - vec3f(1.0));
    let Nglint = normalize(Ngeom + facetDir * 0.72);

    let glintRough = clamp(0.055 + fw * 7.5, 0.055, 0.22);
    let gKey = ggxSpec(Nglint, V, rig.keyDir, glintRough, 0.08) * shKey;
    let gRim = ggxSpec(Nglint, V, rig.rimDir, glintRough, 0.08) * shRim * 0.85;
    let gFill = ggxSpec(Nglint, V, rig.fillDir, glintRough + 0.04, 0.06) * shFill * 0.35;

    var glintEnergy = (gKey + gRim + gFill) * glintWall * glintFilter;
    glintEnergy = smoothstep(0.18, 1.85, glintEnergy) * 0.34;
    let glintCol = mix(vec3f(0.86, 0.90, 0.96), vec3f(0.90), rig.neutral);
    col = col + glintCol * glintEnergy * (0.35 + 0.65 * totalAO);

    return col;
}

fn shadeBench(p: vec3f, V: vec3f, rig: LightRig, fw: f32) -> vec3f {
    let N = vec3f(0.0, 1.0, 0.0);

    let grain1 = noise3D(vec3f(p.xz * 18.0, 1.3));
    let grain2 = noise3D(vec3f(p.xz * 65.0, 4.7));
    let grainFilter = smoothstep(0.025, 0.003, fw);
    let fineGrain = ((grain1 - 0.5) * 0.024 + (grain2 - 0.5) * 0.014 * grainFilter);

    var benchAlbedo = mix(vec3f(0.42, 0.415, 0.405), vec3f(0.415), rig.neutral);
    benchAlbedo = benchAlbedo * (1.0 + fineGrain);

    let rDist = length(p.xz);
    let vignette = mix(1.0, 0.68, smoothstep(1.35, 5.2, rDist));
    benchAlbedo = benchAlbedo * vignette;

    let ao = calcAO(p, N);
    let shKey = calcSoftShadow(p + N * 0.014, rig.keyDir, 4.5, 10.0);
    let shFill = calcSoftShadow(p + N * 0.014, rig.fillDir, 4.0, 5.5);
    let shRim = calcSoftShadow(p + N * 0.014, rig.rimDir, 4.0, 7.5);

    let q = abs(p.xz) - vec2f(TILE_HALF);
    let edgeDist = length(max(q, vec2f(0.0))) + min(max(q.x, q.y), 0.0);
    let contactAO = smoothstep(-0.01, 0.14, edgeDist);
    let totalAO = ao * mix(0.48, 1.0, contactAO);

    var diff = vec3f(0.0);
    diff = diff + rig.keyCol * max(dot(N, rig.keyDir), 0.0) * shKey;
    diff = diff + rig.fillCol * max(dot(N, rig.fillDir), 0.0) * shFill;
    diff = diff + rig.rimCol * max(dot(N, rig.rimDir), 0.0) * shRim;

    let envDiff = studioEnv(N, rig) * 0.55;
    var col = benchAlbedo * (diff * 0.32 + envDiff) * (0.28 + 0.72 * totalAO);

    let R = reflect(-V, N);
    let fresnel = 0.025 + 0.06 * pow(1.0 - max(dot(N, V), 0.0), 4.0);
    let envSpec = studioEnv(R, rig);
    col = col + envSpec * fresnel * (0.25 + 0.75 * shKey) * totalAO * 0.35;

    return col;
}

fn acesToneMap(x0: vec3f) -> vec3f {
    let a = 2.51;
    let b = 0.03;
    let c = 2.43;
    let d = 0.59;
    let e = 0.14;
    return clamp((x0 * (a * x0 + b)) / (x0 * (c * x0 + d) + e), vec3f(0.0), vec3f(1.0));
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    let uv = (fc - 0.5 * u.res) / min(u.res.x, u.res.y);

    let rig = getLightRig(u.light_mode);

    let sway = sin(u.time * 0.32) * 0.045;

    var ro: vec3f;
    var ta: vec3f;
    var fov: f32;
    if (u.cam_mode == 1) {
        ro = vec3f(0.64 + sway * 0.35, 0.62, 0.82 - sway * 0.25);
        ta = vec3f(0.02, 0.23, 0.02);
        fov = 1.65;
    } else {
        ro = vec3f(2.35 + sway, 2.25, 3.12 - sway * 0.5);
        ta = vec3f(0.0, 0.14, 0.04);
        fov = 1.35;
    }

    let ww = normalize(ta - ro);
    let uu = normalize(cross(ww, vec3f(0.0, 1.0, 0.0)));
    let vv = cross(uu, ww);
    let rd = normalize(uv.x * uu + uv.y * vv + fov * ww);

    var t = 0.0;
    let tMax = 16.0;
    var hit = false;
    for (var i: i32 = 0; i < 180; i = i + 1) {
        let p = ro + rd * t;
        let d = mapScene(p);
        if (d < 0.0004) {
            hit = true;
            break;
        }
        t = t + d * 0.55;
        if (t > tMax) { break; }
    }

    var col: vec3f;
    if (hit) {
        let p = ro + rd * t;
        let fw = length(fwidth(p));

        let dHero = mapHero(p);
        let isBench = (p.y <= dHero + 0.001);

        if (isBench) {
            col = shadeBench(p, -rd, rig, fw);
            let fog = 1.0 - exp(-0.018 * t * t);
            col = mix(col, studioEnv(rd, rig) * 0.88, clamp(fog, 0.0, 0.92));
        } else {
            let Ngeom = calcNormalHero(p);
            col = shadeHeroFoam(p, Ngeom, -rd, rig, fw);
        }
    } else {
        col = studioEnv(rd, rig) * 0.88;
    }

    col = col * 1.08;
    col = acesToneMap(col);

    col = col * 0.955 + vec3f(0.004);

    if (u.light_mode == 1) {
        let lum = dot(col, vec3f(0.2126, 0.7152, 0.0722));
        col = vec3f(lum);
    }

    col = pow(clamp(col, vec3f(0.0), vec3f(1.0)), vec3f(1.0 / 2.2));

    return vec4f(col, 1.0);
}
