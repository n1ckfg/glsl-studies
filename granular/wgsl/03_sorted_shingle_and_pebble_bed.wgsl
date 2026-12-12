// Ported from granular/lib/03_sorted_shingle_and_pebble_bed.glsl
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

fn hash32(p: vec2f) -> vec3f {
    var p3 = fract(vec3f(p.x, p.y, p.x) * vec3f(0.1031, 0.1030, 0.0973));
    p3 += vec3f(dot(p3, vec3f(p3.y, p3.x, p3.z) + 33.33));
    return fract(vec3f((p3.x + p3.y) * p3.z, (p3.x + p3.z) * p3.y, (p3.y + p3.z) * p3.x));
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

fn vnoise3(p: vec3f) -> f32 {
    let i = floor(p);
    let f = fract(p);
    let uu = f * f * (3.0 - 2.0 * f);
    return mix(
        mix(
            mix(hash13(i + vec3f(0.0, 0.0, 0.0)), hash13(i + vec3f(1.0, 0.0, 0.0)), uu.x),
            mix(hash13(i + vec3f(0.0, 1.0, 0.0)), hash13(i + vec3f(1.0, 1.0, 0.0)), uu.x),
            uu.y
        ),
        mix(
            mix(hash13(i + vec3f(0.0, 0.0, 1.0)), hash13(i + vec3f(1.0, 0.0, 1.0)), uu.x),
            mix(hash13(i + vec3f(0.0, 1.0, 1.0)), hash13(i + vec3f(1.0, 1.0, 1.0)), uu.x),
            uu.y
        ),
        uu.z
    );
}

fn fbm3(p_in: vec3f) -> f32 {
    var p = p_in;
    var v = 0.0;
    var a = 0.5;
    for (var i: i32 = 0; i < 4; i = i + 1) {
        v += a * vnoise3(p);
        p = p * 2.03 + vec3f(17.1, 31.7, 11.3);
        a *= 0.5;
    }
    return v;
}

fn voronoi3(p: vec3f) -> vec2f {
    let n = floor(p);
    let f = fract(p);
    var md = 8.0;
    var id = 0.0;
    for (var z: i32 = -1; z <= 1; z = z + 1) {
        for (var y: i32 = -1; y <= 1; y = y + 1) {
            for (var x: i32 = -1; x <= 1; x = x + 1) {
                let g = vec3f(f32(x), f32(y), f32(z));
                let o = hash33(n + g);
                let r = g + o - f;
                let d = dot(r, r);
                if (d < md) {
                    md = d;
                    id = hash13(n + g);
                }
            }
        }
    }
    return vec2f(sqrt(md), id);
}

fn rot2(a: f32) -> mat2x2f {
    let s = sin(a);
    let c = cos(a);
    return mat2x2f(c, -s, s, c);
}

fn sdRoundRect2D(p: vec2f, b: vec2f, r: f32) -> f32 {
    let q = abs(p) - (b - vec2f(r));
    return length(max(q, vec2f(0.0))) + min(max(q.x, q.y), 0.0) - r;
}

fn sdBox3(p: vec3f, b: vec3f) -> f32 {
    let q = abs(p) - b;
    return length(max(q, vec3f(0.0))) + min(max(q.x, max(q.y, q.z)), 0.0);
}

fn smax(a: f32, b: f32, k: f32) -> f32 {
    let h = max(k - abs(a - b), 0.0) / k;
    return max(a, b) + h * h * k * 0.25;
}

fn sdEllipsoid(p: vec3f, r: vec3f) -> f32 {
    let k0 = length(p / r);
    let k1 = length(p / (r * r));
    return k0 * (k0 - 1.0) / max(k1, 1e-4);
}

fn moundFootprint(xz: vec2f) -> f32 {
    return sdRoundRect2D(xz, vec2f(1.36, 0.96), 0.11);
}

fn moundTopHeight(xz: vec2f, dFoot: f32) -> f32 {
    let crown = 0.062 * smoothstep(0.0, 0.72, -dFoot);
    let undul = 0.016 * sin(xz.x * 2.2 + 0.4) * cos(xz.y * 2.5 - 0.3)
              + 0.008 * sin(xz.x * 5.1 - xz.y * 3.7);
    return 0.125 + crown + undul;
}

fn mapSandBed(p: vec3f) -> f32 {
    let dFoot = moundFootprint(p.xz);
    let topY = moundTopHeight(p.xz, dFoot);

    let dBevel = (dFoot + p.y - 0.105) * 0.70710678;

    let microSand = (vnoise3(vec3f(p.xz.x * 26.0, p.xz.y * 26.0, 1.3)) - 0.5) * 0.0045
                  + (vnoise3(vec3f(p.xz.x * 64.0, p.xz.y * 64.0, 4.7)) - 0.5) * 0.0018;
    let dTop = p.y - (topY + microSand);
    let dSide = dBevel + microSand * 0.5;

    var dMound = smax(dTop, dSide, 0.022);
    dMound = max(dMound, -p.y);
    return dMound;
}

struct PebbleHit {
    d: f32,
    id: f32,
    localP: vec3f,
    radii: vec3f,
    layer: i32,
};

fn evalPebbleLayer(
    p: vec3f,
    cellSize: f32,
    gridOffset: vec2f,
    gridAngle: f32,
    layerIdx: i32,
    best_in: PebbleHit
) -> PebbleHit {
    var best = best_in;
    let Rgrid = rot2(gridAngle);
    let RgridInv = rot2(-gridAngle);
    let pRot = Rgrid * (p.xz - gridOffset);
    let baseCell = floor(pRot / cellSize);

    for (var dz: i32 = -1; dz <= 1; dz = dz + 1) {
        for (var dx: i32 = -1; dx <= 1; dx = dx + 1) {
            let cell = baseCell + vec2f(f32(dx), f32(dz));
            let seed = cell + vec2f(f32(layerIdx) * 37.3, f32(layerIdx) * 19.7);
            let hA = hash32(seed);
            let hB = hash32(seed + vec2f(11.7, 23.1));

            let jitter = (hA.xy - vec2f(0.5)) * 0.54;
            let cRot = (cell + vec2f(0.5) + jitter) * cellSize;
            let cXZ = RgridInv * cRot + gridOffset;

            let dFoot = moundFootprint(cXZ);
            let edgeLimit = select(0.055, -0.045, layerIdx == 1);
            if (dFoot > edgeLimit) { continue; }

            let sortGrad = clamp(0.5 - 0.22 * cXZ.x - 0.16 * cXZ.y, 0.25, 0.85);
            let edgeScale = smoothstep(edgeLimit, edgeLimit - 0.16, dFoot);
            let sizeMul = mix(0.84, 1.12, sortGrad) * mix(0.68, 1.0, edgeScale);

            var rad: vec3f;
            if (layerIdx == 1) {
                let rx = cellSize * mix(0.38, 0.54, hA.z) * sizeMul;
                let rz = rx * mix(0.62, 0.92, hB.x);
                let ry = rx * mix(0.36, 0.56, hB.y);
                rad = vec3f(rx, ry, rz);
            } else {
                let rx = cellSize * mix(0.36, 0.52, hA.z) * sizeMul;
                let rz = rx * mix(0.64, 0.94, hB.x);
                let ry = rx * mix(0.38, 0.58, hB.y);
                rad = vec3f(rx, ry, rz);
            }

            let topY = moundTopHeight(cXZ, dFoot);
            let bevelY = max(0.015, 0.105 - dFoot);
            let bedY = min(topY, bevelY);

            let embed = select(mix(-0.08, 0.26, hB.z) * rad.y, mix(0.18, 0.44, hB.z) * rad.y, layerIdx == 1);
            let cY = max(rad.y * 0.72, bedY + embed);

            var q = p - vec3f(cXZ.x, cY, cXZ.y);

            let maxR = max(rad.x, max(rad.y, rad.z)) + 0.02;
            if (dot(q, q) > (best.d + maxR) * (best.d + maxR) && best.d > 0.0) {
                continue;
            }

            let yaw = (hA.x - 0.5) * 1.35 + 0.35;
            let imbPitch = mix(0.22, 0.44, hB.y) * select(0.75, 1.0, layerIdx == 1);
            let roll = (hB.z - 0.5) * 0.28;

            if (dFoot > -0.04) {
                let outDir = normalize(cXZ + vec2f(1e-4));
                q = vec3f(q.x, q.y - dot(q.xz, outDir) * 0.12, q.z);
            }

            let q1 = rot2(yaw) * q.xz;
            q = vec3f(q1.x, q.y, q1.y);
            let q2 = rot2(imbPitch) * q.xy;
            q = vec3f(q2.x, q2.y, q.z);
            let q3 = rot2(roll) * q.yz;
            q = vec3f(q.x, q3.x, q3.y);

            let asym = 0.0055 * sin(q.x * 19.0 + hA.z * TAU) * cos(q.z * 17.0 + hB.x * TAU)
                     + 0.0032 * sin(q.y * 23.0 + q.x * 13.0 + hB.y * TAU);
            var d = sdEllipsoid(q, rad) + asym * min(rad.y / 0.06, 1.2);
            d = max(d, -p.y);

            if (d < best.d) {
                best.d = d;
                best.id = hash12(seed + vec2f(4.1, 7.9));
                best.localP = q;
                best.radii = rad;
                best.layer = layerIdx;
            }
        }
    }
    return best;
}

fn mapHeroDetailed(p: vec3f) -> PebbleHit {
    var hit: PebbleHit;
    hit.d = 1e5;
    hit.id = 0.0;
    hit.localP = vec3f(0.0);
    hit.radii = vec3f(0.1);
    hit.layer = 0;

    let dBound = sdBox3(p - vec3f(0.0, 0.20, 0.0), vec3f(1.68, 0.34, 1.28));
    if (dBound > 0.14) {
        hit.d = dBound;
        return hit;
    }

    hit.d = mapSandBed(p);

    hit = evalPebbleLayer(p, 0.315, vec2f(0.03, -0.02), 0.18, 1, hit);
    hit = evalPebbleLayer(p, 0.168, vec2f(-0.07, 0.05), -0.47, 2, hit);

    return hit;
}

fn mapHero(p: vec3f) -> f32 {
    return mapHeroDetailed(p).d;
}

fn mapScene(p: vec3f) -> f32 {
    let dBench = p.y;
    let dHero = mapHero(p);
    return min(dBench, dHero);
}

fn calcNormalHero(p: vec3f) -> vec3f {
    let eps = 0.0011;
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

fn softShadowHero(ro: vec3f, rd: vec3f, tMax: f32, k: f32) -> f32 {
    var res = 1.0;
    var t = 0.025;
    for (var i: i32 = 0; i < 64; i = i + 1) {
        let h = mapHero(ro + rd * t);
        res = min(res, k * h / t);
        if (res < 0.005 || t > tMax) { break; }
        t += max(h, 0.015);
    }
    return clamp(res, 0.0, 1.0);
}

fn calcAO(p: vec3f, n: vec3f) -> f32 {
    var occ = 0.0;
    var sca = 1.0;
    for (var i: i32 = 1; i <= 6; i = i + 1) {
        let h = 0.012 + 0.028 * f32(i * i) * 0.25;
        let d = mapScene(p + n * h);
        occ += max(h - d, 0.0) * sca;
        sca *= 0.62;
    }
    return clamp(1.0 - 2.35 * occ, 0.14, 1.0);
}

struct SurfaceMat {
    albedo: vec3f,
    roughness: f32,
    coat: f32,
    coatRoughness: f32,
    bumpN: vec3f,
};

fn evalPebbleMaterial(hit: PebbleHit, worldP: vec3f, N: vec3f, wetness: f32) -> SurfaceMat {
    var m: SurfaceMat;
    let q = hit.localP;
    let id = hit.id;
    let id2 = fract(id * 17.371);
    let id3 = fract(id * 53.193);

    let qNorm = q / max(hit.radii, vec3f(0.01));
    let fLow = fbm3(q * 11.0 + vec3f(id * 29.0, id2 * 17.0, id3 * 13.0));
    let fMed = fbm3(q * 28.0 + vec3f(id2 * 41.0, id * 23.0, id3 * 31.0));
    let fFine = vnoise3(q * 78.0 + vec3f(id * 71.0));

    var dryAlbedo = vec3f(0.3);
    var dryRough = 0.55;
    var microBump = (fFine - 0.5) * 0.04;

    if (id < 0.24) {
        let lam = sin(q.y * 95.0 + fLow * 5.0 + id2 * TAU) * 0.5 + 0.5;
        let baseA = mix(vec3f(0.14, 0.16, 0.19), vec3f(0.24, 0.26, 0.29), id2);
        let baseB = baseA * 1.28 + vec3f(0.02, 0.02, 0.03);
        dryAlbedo = mix(baseA, baseB, smoothstep(0.3, 0.75, lam) * 0.55 + fMed * 0.25);
        let veinField = abs(q.x * 1.2 + q.z * 0.7 + (fLow - 0.5) * 0.14);
        let vein = (1.0 - smoothstep(0.002, 0.008, veinField)) * step(0.55, id3);
        dryAlbedo = mix(dryAlbedo, vec3f(0.68, 0.67, 0.64), vein * 0.72);
        dryRough = mix(0.44, 0.58, fMed);
        microBump = (lam - 0.5) * 0.035 + (fFine - 0.5) * 0.025;
    } else if (id < 0.45) {
        let band = sin((q.y * 42.0 + q.x * 18.0) + fLow * 6.5) * 0.5 + 0.5;
        let ochreDark = mix(vec3f(0.30, 0.20, 0.09), vec3f(0.24, 0.21, 0.12), id3);
        let ochreLight = mix(vec3f(0.56, 0.40, 0.18), vec3f(0.62, 0.48, 0.26), id2);
        dryAlbedo = mix(ochreDark, ochreLight, smoothstep(0.2, 0.85, band * 0.65 + fMed * 0.35));
        let cortex = smoothstep(0.72, 1.05, length(qNorm)) * fLow;
        dryAlbedo = mix(dryAlbedo, vec3f(0.64, 0.58, 0.46), cortex * 0.28);
        dryRough = mix(0.34, 0.46, fMed);
        microBump = (fFine - 0.5) * 0.02;
    } else if (id < 0.64) {
        if (id2 < 0.58) {
            let host = mix(vec3f(0.15, 0.17, 0.17), vec3f(0.22, 0.24, 0.22), fMed);
            let v1 = abs(q.x * 0.9 - q.z * 0.6 + (fLow - 0.5) * 0.12);
            let v2 = abs(q.z * 1.1 + q.y * 0.8 - 0.02 + (fMed - 0.5) * 0.08);
            let vein1 = 1.0 - smoothstep(0.004, 0.015, v1);
            let vein2 = (1.0 - smoothstep(0.002, 0.008, v2)) * 0.85;
            let vein = clamp(max(vein1, vein2), 0.0, 1.0);
            dryAlbedo = mix(host, vec3f(0.76, 0.74, 0.70), vein * 0.92);
            dryRough = mix(0.46, 0.34, vein);
            microBump = (fFine - 0.5) * 0.03 - vein * 0.015;
        } else {
            let milky = mix(vec3f(0.66, 0.64, 0.60), vec3f(0.78, 0.75, 0.70), fLow);
            let seam = 1.0 - smoothstep(0.005, 0.024, abs(q.x * 0.8 + q.y * 0.7 + (fLow - 0.5) * 0.11));
            dryAlbedo = mix(milky, vec3f(0.56, 0.38, 0.22), seam * 0.52);
            dryRough = mix(0.32, 0.44, fMed);
            microBump = (fFine - 0.5) * 0.022;
        }
    } else if (id < 0.83) {
        let crystal = voronoi3(q * 62.0 + vec3f(id * 19.0));
        let cid = crystal.y;
        var colCryst: vec3f;
        if (cid < 0.36) {
            colCryst = mix(vec3f(0.56, 0.35, 0.27), vec3f(0.66, 0.44, 0.34), fract(cid * 11.0));
        } else if (cid < 0.64) {
            colCryst = mix(vec3f(0.62, 0.58, 0.52), vec3f(0.70, 0.66, 0.60), fract(cid * 13.0));
        } else if (cid < 0.84) {
            colCryst = mix(vec3f(0.34, 0.33, 0.32), vec3f(0.46, 0.45, 0.43), fract(cid * 17.0));
        } else {
            colCryst = vec3f(0.07, 0.07, 0.08);
        }
        dryAlbedo = colCryst * mix(0.88, 1.08, fLow);
        dryRough = mix(0.62, 0.76, crystal.x);
        if (cid >= 0.84) { dryRough = 0.28; }
        microBump = (crystal.x - 0.45) * 0.075;
    } else {
        let swirl = fbm3(q * 16.0 + vec3f(fLow * 2.2, id2 * 9.0, id3 * 7.0));
        let jaspDeep = vec3f(0.28, 0.09, 0.07);
        let jaspWarm = mix(vec3f(0.48, 0.17, 0.11), vec3f(0.58, 0.24, 0.13), id2);
        dryAlbedo = mix(jaspDeep, jaspWarm, smoothstep(0.25, 0.78, swirl));
        let thread = 1.0 - smoothstep(0.002, 0.007, abs(q.z - q.x * 0.4 + (fLow - 0.5) * 0.09));
        dryAlbedo = mix(dryAlbedo, vec3f(0.70, 0.66, 0.60), thread * step(0.45, id3) * 0.65);
        dryRough = mix(0.34, 0.46, fMed);
        microBump = (fFine - 0.5) * 0.022;
    }

    let dryDust = smoothstep(0.35, 0.95, N.y) * fMed * (1.0 - wetness);
    dryAlbedo = mix(dryAlbedo, dryAlbedo * 1.12 + vec3f(0.045, 0.042, 0.038), dryDust * 0.35);

    var wetAlbedo = pow(max(dryAlbedo, vec3f(0.005)), vec3f(1.42)) * 0.62;
    wetAlbedo = max(wetAlbedo, vec3f(0.022));

    let localWet = clamp(wetness * mix(1.12, 0.92, smoothstep(0.08, 0.28, worldP.y)), 0.0, 1.0);

    m.albedo = mix(dryAlbedo, wetAlbedo, localWet);
    m.roughness = mix(dryRough, max(0.08, dryRough * 0.26), localWet);
    m.coat = localWet * 0.92;
    m.coatRoughness = mix(0.14, 0.045, localWet);

    let grad = vec3f(
        vnoise3(worldP * 95.0 + vec3f(0.13, 0.0, 0.0)) - vnoise3(worldP * 95.0 - vec3f(0.13, 0.0, 0.0)),
        0.0,
        vnoise3(worldP * 95.0 + vec3f(0.0, 0.0, 0.13)) - vnoise3(worldP * 95.0 - vec3f(0.0, 0.0, 0.13))
    );
    let bumpStrength = mix(1.0, 0.45, localWet) * (0.35 + abs(microBump) * 5.0);
    m.bumpN = normalize(N + grad * bumpStrength * 0.14);
    return m;
}

fn evalSandMaterial(worldP: vec3f, N: vec3f, wetness: f32) -> SurfaceMat {
    var m: SurfaceMat;
    let grain = voronoi3(worldP * 115.0);
    let gid = grain.y;
    let fPatch = fbm3(worldP * 14.0);

    var col: vec3f;
    if (gid < 0.45) {
        col = mix(vec3f(0.48, 0.41, 0.31), vec3f(0.58, 0.50, 0.39), fract(gid * 9.3));
    } else if (gid < 0.72) {
        col = mix(vec3f(0.38, 0.32, 0.25), vec3f(0.45, 0.37, 0.28), fract(gid * 13.7));
    } else if (gid < 0.88) {
        col = vec3f(0.64, 0.59, 0.50);
    } else {
        col = vec3f(0.14, 0.13, 0.12);
    }

    let drySand = col * mix(0.86, 1.12, fPatch);
    var wetSand = pow(max(drySand, vec3f(0.005)), vec3f(1.55)) * 0.44;
    wetSand = max(wetSand, vec3f(0.020));

    let localWet = clamp(wetness * 1.08, 0.0, 1.0);
    m.albedo = mix(drySand, wetSand, localWet);
    m.roughness = mix(0.86, 0.24, localWet);
    let glint = step(0.82, gid) * localWet;
    m.coat = localWet * 0.65 + glint * 0.25;
    m.coatRoughness = mix(0.22, 0.08, localWet);

    let gN = (hash33(floor(worldP * 115.0)) - vec3f(0.5)) * 0.38;
    m.bumpN = normalize(N + gN * mix(1.0, 0.55, localWet));
    return m;
}

fn softPanel(rd: vec3f, center: vec3f, rightAxis: vec3f, upAxis: vec3f, halfExt: vec2f, softness: f32) -> f32 {
    let facing = dot(rd, center);
    if (facing <= 0.0) { return 0.0; }
    let proj = rd / max(facing, 0.15) - center;
    let uv = vec2f(dot(proj, rightAxis), dot(proj, upAxis));
    let d = abs(uv) - halfExt;
    let dist = length(max(d, vec2f(0.0))) + min(max(d.x, d.y), 0.0);
    return 1.0 - smoothstep(-softness, softness, dist);
}

fn evalStudioSky(rd_in: vec3f, lightMode: i32, roughBlur: f32) -> vec3f {
    let rd = normalize(rd_in);
    let up = clamp(rd.y * 0.5 + 0.5, 0.0, 1.0);
    let blur = 0.08 + roughBlur * 0.55;

    var sky = vec3f(0.0);
    if (lightMode == 0) {
        sky = mix(vec3f(0.11, 0.11, 0.12), vec3f(0.24, 0.25, 0.27), smoothstep(0.35, 0.95, up));

        let kDir = normalize(vec3f(-0.55, 0.72, 0.42));
        let kRight = normalize(cross(vec3f(0.0, 1.0, 0.0), kDir));
        let kUp = cross(kDir, kRight);
        let keyBox = softPanel(rd, kDir, kRight, kUp, vec2f(0.44, 0.30), blur);
        sky += vec3f(2.25, 2.15, 1.98) * keyBox;

        let fDir = normalize(vec3f(0.75, 0.48, 0.44));
        let fRight = normalize(cross(vec3f(0.0, 1.0, 0.0), fDir));
        let fUp = cross(fDir, fRight);
        let fillBox = softPanel(rd, fDir, fRight, fUp, vec2f(0.55, 0.40), blur + 0.15);
        sky += vec3f(0.72, 0.79, 0.88) * fillBox;

        let rDir = normalize(vec3f(0.12, 0.52, -0.84));
        let rRight = normalize(cross(vec3f(0.0, 1.0, 0.0), rDir));
        let rUp = cross(rDir, rRight);
        let rimBox = softPanel(rd, rDir, rRight, rUp, vec2f(0.65, 0.14), blur);
        sky += vec3f(0.95, 0.96, 1.02) * rimBox;

        let nDir1 = normalize(vec3f(-0.88, 0.18, -0.44));
        let nR1 = normalize(cross(vec3f(0.0, 1.0, 0.0), nDir1));
        let nU1 = cross(nDir1, nR1);
        let neg1 = softPanel(rd, nDir1, nR1, nU1, vec2f(0.45, 0.48), 0.10 + roughBlur * 0.25);

        let nDir2 = normalize(vec3f(0.15, 0.16, 0.97));
        let nR2 = normalize(cross(vec3f(0.0, 1.0, 0.0), nDir2));
        let nU2 = cross(nDir2, nR2);
        let neg2 = softPanel(rd, nDir2, nR2, nU2, vec2f(0.52, 0.34), 0.12 + roughBlur * 0.25);

        sky *= (1.0 - 0.72 * max(neg1, neg2));
    } else if (lightMode == 1) {
        sky = vec3f(mix(0.14, 0.28, smoothstep(0.35, 0.95, up)));

        let kDir = normalize(vec3f(-0.50, 0.76, 0.42));
        let kR = normalize(cross(vec3f(0.0, 1.0, 0.0), kDir));
        let kU = cross(kDir, kR);
        let keyBox = softPanel(rd, kDir, kR, kU, vec2f(0.46, 0.32), blur);
        sky += vec3f(2.10) * keyBox;

        let fDir = normalize(vec3f(0.72, 0.50, 0.48));
        let fR = normalize(cross(vec3f(0.0, 1.0, 0.0), fDir));
        let fU = cross(fDir, fR);
        let fillBox = softPanel(rd, fDir, fR, fU, vec2f(0.56, 0.42), blur + 0.14);
        sky += vec3f(0.82) * fillBox;

        let nDir = normalize(vec3f(-0.85, 0.18, -0.48));
        let nR = normalize(cross(vec3f(0.0, 1.0, 0.0), nDir));
        let nU = cross(nDir, nR);
        let neg = softPanel(rd, nDir, nR, nU, vec2f(0.48, 0.48), 0.12 + roughBlur * 0.25);
        sky *= (1.0 - 0.68 * neg);
    } else if (lightMode == 2) {
        sky = mix(vec3f(0.07, 0.075, 0.085), vec3f(0.14, 0.15, 0.17), smoothstep(0.3, 0.95, up));

        let kDir = normalize(vec3f(-0.92, 0.25, 0.29));
        let kR = normalize(cross(vec3f(0.0, 1.0, 0.0), kDir));
        let kU = cross(kDir, kR);
        let keyBox = softPanel(rd, kDir, kR, kU, vec2f(0.38, 0.16), blur);
        sky += vec3f(2.65, 2.38, 2.02) * keyBox;

        let fDir = normalize(vec3f(0.58, 0.72, 0.38));
        let fR = normalize(cross(vec3f(0.0, 1.0, 0.0), fDir));
        let fU = cross(fDir, fR);
        let fillBox = softPanel(rd, fDir, fR, fU, vec2f(0.65, 0.45), blur + 0.20);
        sky += vec3f(0.45, 0.50, 0.58) * fillBox;

        let nDir = normalize(vec3f(0.92, 0.15, -0.35));
        let nR = normalize(cross(vec3f(0.0, 1.0, 0.0), nDir));
        let nU = cross(nDir, nR);
        let neg = softPanel(rd, nDir, nR, nU, vec2f(0.50, 0.45), 0.12 + roughBlur * 0.25);
        sky *= (1.0 - 0.75 * neg);
    } else {
        sky = mix(vec3f(0.08, 0.085, 0.095), vec3f(0.17, 0.18, 0.21), smoothstep(0.3, 0.95, up));

        let bDir = normalize(vec3f(-0.18, 0.42, -0.89));
        let bR = normalize(cross(vec3f(0.0, 1.0, 0.0), bDir));
        let bU = cross(bDir, bR);
        let backBox = softPanel(rd, bDir, bR, bU, vec2f(0.60, 0.24), blur);
        sky += vec3f(2.75, 2.60, 2.35) * backBox;

        let fDir = normalize(vec3f(0.42, 0.62, 0.66));
        let fR = normalize(cross(vec3f(0.0, 1.0, 0.0), fDir));
        let fU = cross(fDir, fR);
        let frontFill = softPanel(rd, fDir, fR, fU, vec2f(0.62, 0.45), blur + 0.18);
        sky += vec3f(0.58, 0.62, 0.68) * frontFill;

        let nDir = normalize(vec3f(-0.90, 0.20, 0.35));
        let nR = normalize(cross(vec3f(0.0, 1.0, 0.0), nDir));
        let nU = cross(nDir, nR);
        let neg = softPanel(rd, nDir, nR, nU, vec2f(0.48, 0.45), 0.12 + roughBlur * 0.25);
        sky *= (1.0 - 0.72 * neg);
    }
    return sky;
}

fn D_GGX(NoH: f32, a: f32) -> f32 {
    let a2 = a * a;
    let d = (NoH * a2 - NoH) * NoH + 1.0;
    return a2 / max(PI * d * d, 1e-5);
}

fn G_Smith(NoV: f32, NoL: f32, r: f32) -> f32 {
    let k = (r + 1.0) * (r + 1.0) * 0.125;
    let gv = NoV / max(NoV * (1.0 - k) + k, 1e-4);
    let gl = NoL / max(NoL * (1.0 - k) + k, 1e-4);
    return gv * gl;
}

fn F_Schlick(cosTheta: f32, F0: vec3f) -> vec3f {
    let x = clamp(1.0 - cosTheta, 0.0, 1.0);
    let x2 = x * x;
    return F0 + (vec3f(1.0) - F0) * (x2 * x2 * x);
}

fn shadeDirectLight(
    N: vec3f, V: vec3f, L: vec3f,
    lightCol: vec3f, shadow: f32,
    albedo: vec3f, roughness: f32,
    coat: f32, coatRoughness: f32
) -> vec3f {
    let NoL = max(dot(N, L), 0.0);
    if (NoL <= 0.0 || shadow <= 0.001) { return vec3f(0.0); }

    let NoV = max(dot(N, V), 0.001);
    let H = normalize(V + L);
    let NoH = max(dot(N, H), 0.0);
    let VoH = max(dot(V, H), 0.0);

    let a = max(roughness * roughness, 0.008);
    let D = D_GGX(NoH, a);
    let G = G_Smith(NoV, NoL, roughness);
    let F = F_Schlick(VoH, vec3f(0.04));
    let spec = (D * G * F) / max(4.0 * NoV * NoL, 0.001);
    let diff = (vec3f(1.0) - F) * albedo / PI;

    var brdf = diff + spec;

    if (coat > 0.001) {
        let ac = max(coatRoughness * coatRoughness, 0.0025);
        let Dc = D_GGX(NoH, ac);
        let Gc = G_Smith(NoV, NoL, coatRoughness);
        let Fc = (0.02 + 0.98 * pow(1.0 - VoH, 5.0)) * coat;
        let specC = (Dc * Gc * Fc) / max(4.0 * NoV * NoL, 0.001);
        brdf = brdf * (1.0 - Fc) + vec3f(specC);
    }

    return brdf * lightCol * NoL * shadow;
}

struct LightRig03 {
    keyDir: vec3f,
    keyCol: vec3f,
    keyK: f32,
    fillDir: vec3f,
    fillCol: vec3f,
    rimDir: vec3f,
    rimCol: vec3f,
};

fn getLightRig(mode: i32) -> LightRig03 {
    var rig: LightRig03;
    if (mode == 0) {
        rig.keyDir = normalize(vec3f(-0.55, 0.72, 0.42));
        rig.keyCol = vec3f(2.35, 2.24, 2.06);
        rig.keyK = 10.0;
        rig.fillDir = normalize(vec3f(0.75, 0.48, 0.44));
        rig.fillCol = vec3f(0.52, 0.58, 0.66);
        rig.rimDir = normalize(vec3f(0.12, 0.52, -0.84));
        rig.rimCol = vec3f(0.68, 0.70, 0.76);
    } else if (mode == 1) {
        rig.keyDir = normalize(vec3f(-0.50, 0.76, 0.42));
        rig.keyCol = vec3f(2.25);
        rig.keyK = 10.0;
        rig.fillDir = normalize(vec3f(0.72, 0.50, 0.48));
        rig.fillCol = vec3f(0.62);
        rig.rimDir = normalize(vec3f(0.10, 0.55, -0.82));
        rig.rimCol = vec3f(0.55);
    } else if (mode == 2) {
        rig.keyDir = normalize(vec3f(-0.92, 0.25, 0.29));
        rig.keyCol = vec3f(2.85, 2.55, 2.15);
        rig.keyK = 14.0;
        rig.fillDir = normalize(vec3f(0.58, 0.72, 0.38));
        rig.fillCol = vec3f(0.36, 0.40, 0.48);
        rig.rimDir = normalize(vec3f(0.30, 0.38, -0.87));
        rig.rimCol = vec3f(0.34, 0.36, 0.42);
    } else {
        rig.keyDir = normalize(vec3f(-0.18, 0.42, -0.89));
        rig.keyCol = vec3f(2.80, 2.64, 2.38);
        rig.keyK = 11.0;
        rig.fillDir = normalize(vec3f(0.42, 0.62, 0.66));
        rig.fillCol = vec3f(0.64, 0.68, 0.74);
        rig.rimDir = normalize(vec3f(0.55, 0.35, -0.75));
        rig.rimCol = vec3f(0.75, 0.74, 0.72);
    }
    return rig;
}

fn acesToneMap(x: vec3f) -> vec3f {
    let a = 2.51;
    let b = 0.03;
    let c = 2.43;
    let d = 0.59;
    let e = 0.14;
    return clamp((x * (a * x + b)) / (x * (c * x + d) + e), vec3f(0.0), vec3f(1.0));
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    let uv = (fc - 0.5 * u.res.xy) / u.res.y;
    let wetness = clamp(u.open, 0.0, 1.0);

    var ro: vec3f;
    var ta: vec3f;
    var fl: f32;
    if (u.cam_mode == 1) {
        ro = vec3f(0.52, 0.68, 0.88);
        ta = vec3f(-0.06, 0.16, 0.02);
        fl = 2.65;
    } else {
        ro = vec3f(1.88, 2.02, 3.12);
        ta = vec3f(0.0, 0.10, 0.04);
        fl = 2.05;
    }

    let cw = normalize(ta - ro);
    let cu = normalize(cross(cw, vec3f(0.0, 1.0, 0.0)));
    let cv = cross(cu, cw);
    let rd = normalize(uv.x * cu + uv.y * cv + fl * cw);

    var t = 0.0;
    let tMax = 18.0;
    var hit = false;
    for (var i: i32 = 0; i < 128; i = i + 1) {
        let p = ro + rd * t;
        let d = mapScene(p);
        if (d < 0.0008) {
            hit = true;
            break;
        }
        t += d * 0.92;
        if (t > tMax) { break; }
    }

    let bgCol = evalStudioSky(rd, u.light_mode, 0.45);
    var col = bgCol;

    if (hit) {
        let p = ro + rd * t;
        let V = -rd;

        let dHero = mapHero(p);
        let isBench = (p.y <= dHero + 0.001);

        let rig = getLightRig(u.light_mode);

        var N: vec3f;
        var mat: SurfaceMat;

        if (isBench) {
            N = vec3f(0.0, 1.0, 0.0);
            let benchGrain = vnoise3(vec3f(p.xz.x * 18.0, p.xz.y * 18.0, 2.0)) * 0.5
                           + vnoise3(vec3f(p.xz.x * 55.0, p.xz.y * 55.0, 7.0)) * 0.5;
            var benchBase: vec3f;
            if (u.light_mode == 1) {
                benchBase = vec3f(0.30);
            } else if (u.light_mode == 0) {
                benchBase = vec3f(0.28, 0.275, 0.265);
            } else {
                benchBase = vec3f(0.18, 0.185, 0.195);
            }
            mat.albedo = benchBase * mix(0.95, 1.05, benchGrain);
            mat.roughness = mix(0.76, 0.84, benchGrain);
            mat.coat = 0.0;
            mat.coatRoughness = 0.2;
            mat.bumpN = N;
        } else {
            N = calcNormalHero(p);
            let ph = mapHeroDetailed(p);
            if (ph.layer == 0) {
                mat = evalSandMaterial(p, N, wetness);
            } else {
                mat = evalPebbleMaterial(ph, p, N, wetness);
            }
            if (u.light_mode == 1) { mat.albedo = vec3f(0.42); }
        }

        let shadeN = mat.bumpN;

        let shKey = softShadowHero(p + N * 0.014, rig.keyDir, 4.5, rig.keyK);
        let shRim = softShadowHero(p + N * 0.014, rig.rimDir, 4.0, 8.0);
        let ao = calcAO(p, N);

        let bounceAO = ao * (1.0 + (1.0 - ao) * mat.albedo * 1.15);

        var direct = vec3f(0.0);
        direct += shadeDirectLight(shadeN, V, rig.keyDir, rig.keyCol, shKey, mat.albedo, mat.roughness, mat.coat, mat.coatRoughness);
        direct += shadeDirectLight(shadeN, V, rig.fillDir, rig.fillCol, mix(0.35, 1.0, ao), mat.albedo, mat.roughness, mat.coat, mat.coatRoughness);
        direct += shadeDirectLight(shadeN, V, rig.rimDir, rig.rimCol, shRim, mat.albedo, mat.roughness, mat.coat, mat.coatRoughness);

        let skyIrrad = evalStudioSky(shadeN, u.light_mode, 0.92);
        let diffIBL = (mat.albedo / PI) * skyIrrad * bounceAO * 0.95;

        let R = reflect(-V, shadeN);
        let NoV = max(dot(shadeN, V), 0.001);
        let Fbase = F_Schlick(NoV, vec3f(0.04));
        let specEnv = evalStudioSky(R, u.light_mode, mat.roughness);
        let specOcc = clamp(ao * 1.15, 0.18, 1.0);
        var specIBL = specEnv * Fbase * (1.0 - mat.roughness * 0.65) * specOcc * 0.55;

        var coatIBL = vec3f(0.0);
        var diffIBLv = diffIBL;
        if (mat.coat > 0.001) {
            let Fc = (0.02 + 0.98 * pow(1.0 - NoV, 5.0)) * mat.coat;
            let coatEnv = evalStudioSky(R, u.light_mode, mat.coatRoughness);
            diffIBLv *= (1.0 - Fc);
            specIBL *= (1.0 - Fc);
            coatIBL = coatEnv * Fc * specOcc * 0.85;
        }

        col = direct + diffIBLv + specIBL + coatIBL;

        if (isBench) {
            let fog = 1.0 - exp(-0.018 * t * t);
            col = mix(col, bgCol, clamp(fog, 0.0, 1.0));
        }
    }

    col *= 0.96;
    col = acesToneMap(col);
    col = mix(vec3f(0.0035), vec3f(0.84), col);

    if (u.light_mode == 1) {
        col = vec3f(dot(col, vec3f(0.2126, 0.7152, 0.0722)));
    }

    col = pow(max(col, vec3f(0.0)), vec3f(1.0 / 2.2));

    return vec4f(col, 1.0);
}
