// Ported from granular/lib/05_soil_horizon_profile_cutaway.glsl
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

fn hash13(p_in: vec3f) -> f32 {
    var p3 = fract(p_in * 0.1031);
    p3 += vec3f(dot(p3, vec3f(p3.z, p3.y, p3.x) + 31.32));
    return fract((p3.x + p3.y) * p3.z);
}

fn hash33(p_in: vec3f) -> vec3f {
    var p3 = fract(p_in * vec3f(0.1031, 0.1030, 0.0973));
    p3 += vec3f(dot(p3, vec3f(p3.y, p3.x, p3.z) + 33.33));
    return fract(vec3f((p3.x + p3.y) * p3.z, (p3.x + p3.x) * p3.y, (p3.y + p3.x) * p3.x));
}

fn noise3D(x: vec3f) -> f32 {
    let i = floor(x);
    var f = fract(x);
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

fn fbm3(p_in: vec3f) -> f32 {
    var p = p_in;
    var v = 0.0;
    var a = 0.5;
    for (var i: i32 = 0; i < 4; i = i + 1) {
        v += a * noise3D(p);
        p = p * 2.03 + vec3f(17.1, 31.7, 11.3);
        a *= 0.5;
    }
    return v;
}

fn fbm2(p: vec2f) -> f32 {
    return fbm3(vec3f(p.x, 0.37, p.y));
}

fn voronoi3D(x: vec3f) -> vec3f {
    let n = floor(x);
    let f = fract(x);

    var md1 = 8.0;
    var md2 = 8.0;
    var id = 0.0;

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
                    id = o.x;
                } else if (d < md2) {
                    md2 = d;
                }
            }
        }
    }
    let f1 = sqrt(md1);
    let f2 = sqrt(md2);
    return vec3f(f1, f2 - f1, id);
}

fn voronoiFast(x: vec3f) -> vec2f {
    let n = floor(x);
    let f = fract(x);
    var md = 8.0;
    var id = 0.0;
    for (var k: i32 = 0; k <= 1; k = k + 1) {
        for (var j: i32 = 0; j <= 1; j = j + 1) {
            for (var i: i32 = 0; i <= 1; i = i + 1) {
                let g = vec3f(f32(i), f32(j), f32(k));
                let o = vec3f(0.15) + 0.70 * hash33(n + g);
                let r = g + o - f;
                let d = dot(r, r);
                if (d < md) {
                    md = d;
                    id = o.y;
                }
            }
        }
    }
    return vec2f(sqrt(md), id);
}

fn sdBox(p: vec3f, b: vec3f) -> f32 {
    let q = abs(p) - b;
    return length(max(q, vec3f(0.0))) + min(max(q.x, max(q.y, q.z)), 0.0);
}

fn sdRoundBox(p: vec3f, b: vec3f, r: f32) -> f32 {
    let q = abs(p) - b + vec3f(r);
    return length(max(q, vec3f(0.0))) + min(max(q.x, max(q.y, q.z)), 0.0) - r;
}

fn sdCapsule(p: vec3f, a: vec3f, b: vec3f, ra: f32, rb: f32) -> f32 {
    let pa = p - a;
    let ba = b - a;
    let h = clamp(dot(pa, ba) / max(dot(ba, ba), 1e-6), 0.0, 1.0);
    return length(pa - ba * h) - mix(ra, rb, h);
}

fn smin(a: f32, b: f32, k: f32) -> f32 {
    let h = max(k - abs(a - b), 0.0) / k;
    return min(a, b) - h * h * k * 0.25;
}

fn smax(a: f32, b: f32, k: f32) -> f32 {
    return -smin(-a, -b, k);
}

fn rot2(a: f32) -> mat2x2f {
    let c = cos(a);
    let s = sin(a);
    return mat2x2f(c, -s, s, c);
}

fn getHorizonHeights(xz: vec2f) -> vec4f {
    let n1 = fbm2(xz * 1.8 + vec2f(1.3, 4.7)) - 0.5;
    let n2 = fbm2(xz * 3.1 + vec2f(8.2, 2.1)) - 0.5;
    let n3 = fbm2(xz * 2.4 + vec2f(3.9, 9.4)) - 0.5;
    let n4 = fbm2(xz * 4.2 + vec2f(5.1, 6.3)) - 0.5;

    let tilt = -0.055 * xz.x + 0.025 * xz.y;

    let yC = 0.36 + tilt * 1.15 + 0.065 * n1 + 0.025 * n2;
    let yB = 0.96 + tilt * 0.85 + 0.055 * n3 + 0.030 * n2;
    let yE = 1.19 + tilt * 0.65 + 0.045 * n2 + 0.022 * n4;
    let yTop = 1.54 + tilt * 0.35 + 0.055 * n3 + 0.030 * n4;

    return vec4f(yC, yB, yE, yTop);
}

fn mapPebbles(p: vec3f, h: vec4f) -> vec2f {
    let bandDist = max(h.x - 0.04 - p.y, p.y - (h.y + 0.05));
    if (bandDist > 0.22) {
        return vec2f(bandDist + 0.08, 0.0);
    }

    let scale = 5.4;
    let q = p * scale;
    let cell = floor(q);
    let f = fract(q);

    var minD = 1e5;
    var bestId = 0.0;

    for (var k: i32 = -1; k <= 1; k = k + 1) {
        for (var j: i32 = -1; j <= 1; j = j + 1) {
            for (var i: i32 = -1; i <= 1; i = i + 1) {
                let g = vec3f(f32(i), f32(j), f32(k));
                let cid = cell + g;
                let rnd = hash33(cid + vec3f(19.7, 7.3, 41.1));

                if (rnd.z > 0.40) { continue; }

                let center = g + vec3f(0.22) + 0.56 * rnd;
                var r = f - center;

                let a1 = rnd.x * 6.28318;
                let a2 = rnd.y * 6.28318;
                let r1 = rot2(a1) * r.xz;
                r = vec3f(r1.x, r.y, r1.y);
                let r2 = rot2(a2) * r.xy;
                r = vec3f(r2.x, r2.y, r.z);

                let aspect = vec3f(1.0, 1.25 + 0.45 * rnd.x, 0.85 + 0.40 * rnd.y);
                let ra = r * aspect;

                let rad = 0.16 + 0.14 * hash13(cid + vec3f(3.1, 13.7, 29.3));
                let dSphere = length(ra);
                let dOct = (abs(ra.x) + abs(ra.y) + abs(ra.z)) * 0.62;
                let dBoxFac = max(abs(ra.x), max(abs(ra.y), abs(ra.z))) * 1.12;
                let dClast = mix(dSphere, max(dOct, dBoxFac), 0.48) - rad;

                let dWorld = dClast / (scale * 1.35);
                if (dWorld < minD) {
                    minD = dWorld;
                    bestId = hash13(cid + vec3f(53.1, 11.9, 5.7));
                }
            }
        }
    }

    minD = max(minD, bandDist);
    return vec2f(minD, bestId);
}

fn mapRootlets(p: vec3f, openAmt: f32) -> f32 {
    let bCull = sdBox(p - vec3f(0.02, 1.25, 0.18), vec3f(0.82, 0.42, 0.52));
    if (bCull > 0.18) { return bCull + 0.05; }

    var d = 1e5;
    let cutX = mix(0.38, -0.14, openAmt);
    let cutZ = mix(0.24, -0.16, openAmt);

    for (var i: i32 = 0; i < 9; i = i + 1) {
        let fi = f32(i);
        let s1 = hash11(fi * 13.7 + 1.1);
        let s2 = hash11(fi * 29.3 + 4.7);
        let s3 = hash11(fi * 47.9 + 9.2);

        var a: vec3f;
        var dir: vec3f;
        if (i < 6) {
            let rx = mix(-0.56, min(cutX - 0.04, 0.30), f32(i) / 5.0) + (s1 - 0.5) * 0.06;
            let ry = 1.46 - 0.16 * s2;
            a = vec3f(rx, ry, 0.51);
            dir = normalize(vec3f((s3 - 0.5) * 0.38, -0.92, 0.32 + 0.25 * s1));
        } else {
            let tIdx = f32(i - 6) / 2.0;
            let rx = mix(cutX + 0.06, 0.56, tIdx);
            let ry = 1.44 - 0.14 * s2;
            a = vec3f(rx, ry, cutZ - 0.02);
            dir = normalize(vec3f((s3 - 0.5) * 0.35, -0.90, 0.36 + 0.22 * s1));
        }

        let len = 0.15 + 0.19 * s3;
        let mid = a + dir * (len * 0.52) + vec3f(sin(fi * 2.1) * 0.028, 0.0, 0.026);
        let tip = a + dir * len + vec3f(cos(fi * 3.7) * 0.036, -0.02, 0.018);

        var pw = p;
        pw = vec3f(pw.x + 0.006 * sin(p.y * 42.0 + fi * 3.1), pw.y, pw.z + 0.005 * cos(p.y * 37.0 + fi * 1.9));

        let r0 = 0.0085 + 0.0035 * s1;
        let r1 = 0.0045 + 0.0020 * s2;
        let r2 = 0.0018;

        let dSeg1 = sdCapsule(pw, a, mid, r0, r1);
        let dSeg2 = sdCapsule(pw, mid, tip, r1, r2);
        d = min(d, min(dSeg1, dSeg2));

        if (i == 1 || i == 3 || i == 5 || i == 7) {
            let forkTip = mid + normalize(vec3f((s1 - 0.5) * 1.1, -0.75, 0.45)) * (len * 0.42);
            d = min(d, sdCapsule(pw, mid, forkTip, r1 * 0.8, 0.0016));
        }
    }

    return d;
}

fn evalCutawayCarve(p: vec3f, h: vec4f, openAmt: f32) -> f32 {
    let cutX = mix(0.36, -0.14, openAmt);
    let cutZ = mix(0.24, -0.18, openAmt);

    let stepC = 0.14 + 0.08 * openAmt;
    let stepB = 0.06 + 0.04 * openAmt;
    let stepE = 0.00;
    let stepA = -0.05 - 0.04 * openAmt;

    let wB = smoothstep(h.x - 0.015, h.x + 0.015, p.y);
    let wE = smoothstep(h.y - 0.015, h.y + 0.015, p.y);
    let wA = smoothstep(h.z - 0.015, h.z + 0.015, p.y);

    var zStep = mix(stepC, stepB, wB);
    zStep = mix(zStep, stepE, wE);
    zStep = mix(zStep, stepA, wA);

    let xStep = zStep * 0.85;

    let carveMin = vec3f(cutX + xStep, -0.5, cutZ + zStep);
    let carveMax = vec3f(2.0, 2.5, 2.0);
    let center = 0.5 * (carveMin + carveMax);
    let halfExt = 0.5 * (carveMax - carveMin);

    return sdRoundBox(p - center, halfExt, 0.014);
}

struct HitDetail {
    d: f32,
    matId: i32,
    extraId: f32,
};

fn mapHeroDetail(p: vec3f) -> HitDetail {
    var res: HitDetail;
    res.matId = 0;
    res.extraId = 0.0;
    res.d = 1e5;

    let openAmt = clamp(u.open, 0.0, 1.0);
    let h = getHorizonHeights(p.xz);

    let boxHalf = vec3f(0.68, 0.84, 0.54);
    let boxCenter = vec3f(0.0, 0.84, 0.0);
    let dBox = sdRoundBox(p - boxCenter, boxHalf, 0.018);

    if (dBox > 0.35) {
        res.d = dBox;
        return res;
    }

    var topCrumb = 0.0;
    if (p.y > h.z - 0.08) {
        let vf1 = voronoiFast(p * 11.5);
        let vf2 = voronoiFast(p * 23.0 + vec3f(4.1, 1.7, 8.3));
        topCrumb = (0.48 - vf1.x) * 0.034 + (0.45 - vf2.x) * 0.014;
    }
    let dTop = p.y - (h.w + topCrumb);
    var dMono = smax(dBox, dTop, 0.025);

    let dCarve = evalCutawayCarve(p, h, openAmt);
    dMono = smax(dMono, -dCarve, 0.012);

    let wB = smoothstep(h.x - 0.03, h.x + 0.03, p.y);
    let wE = smoothstep(h.y - 0.03, h.y + 0.03, p.y);
    let wA = smoothstep(h.z - 0.03, h.z + 0.03, p.y);

    var disp = 0.0;

    if (wB < 0.99) {
        let vp = p * vec3f(5.2, 6.4, 5.2) + vec3f(0.0, 0.35 * p.x, 0.0);
        let vor = voronoi3D(vp);
        let fracture = smoothstep(0.09, 0.0, vor.y);
        let blockStep = (vor.z - 0.5) * 0.018;
        let bedding = (fbm3(p * vec3f(4.5, 16.0, 4.5)) - 0.5) * 0.012;
        let dBedrock = -fracture * 0.020 + blockStep + bedding;
        disp += (1.0 - wB) * dBedrock;
    }

    let bWeight = wB * (1.0 - wE);
    if (bWeight > 0.01) {
        let vorPed = voronoi3D(vec3f(p.x * 6.5, p.y * 2.2, p.z * 6.5));
        let fissure = smoothstep(0.065, 0.0, vorPed.y);
        let clayRough = (fbm3(p * 11.0) - 0.5) * 0.010;
        disp += bWeight * (-fissure * 0.011 + clayRough);
    }

    let eWeight = wE * (1.0 - wA);
    if (eWeight > 0.01) {
        let platy = (fbm3(p * vec3f(8.0, 26.0, 8.0)) - 0.5) * 0.010;
        disp += eWeight * (-0.008 + platy);
    }

    if (wA > 0.01) {
        let c1 = voronoiFast(p * 14.0);
        let c2 = voronoiFast(p * 28.0 + vec3f(7.2, 3.1, 5.4));
        let crumbs = (0.45 - c1.x) * 0.020 + (0.45 - c2.x) * 0.009;
        disp += wA * crumbs;
    }

    let bottomMask = smoothstep(0.0, 0.035, p.y);
    dMono -= disp * bottomMask;

    dMono = max(dMono, -p.y);

    res.d = dMono;

    let peb = mapPebbles(p, h);
    let pebClip = max(peb.x, dMono - 0.024);
    if (pebClip < res.d) {
        res.d = pebClip;
        res.matId = 1;
        res.extraId = peb.y;
    }

    let dRoots = mapRootlets(p, openAmt);
    if (dRoots < res.d) {
        res.d = dRoots;
        res.matId = 2;
        res.extraId = 0.0;
    }

    return res;
}

fn mapHero(p: vec3f) -> f32 {
    return mapHeroDetail(p).d;
}

fn mapScene(p: vec3f) -> f32 {
    return min(p.y, mapHero(p));
}

fn calcNormalHero(p: vec3f) -> vec3f {
    let e = 0.0012;
    let k = vec2f(1.0, -1.0);
    let kxyy = vec3f(k.x, k.y, k.y);
    let kyyx = vec3f(k.y, k.y, k.x);
    let kyxy = vec3f(k.y, k.x, k.y);
    let kxxx = vec3f(k.x, k.x, k.x);
    return normalize(
        kxyy * mapHero(p + kxyy * e) +
        kyyx * mapHero(p + kyyx * e) +
        kyxy * mapHero(p + kyxy * e) +
        kxxx * mapHero(p + kxxx * e)
    );
}

fn calcSoftShadow(ro: vec3f, rd: vec3f, tMax: f32, k: f32) -> f32 {
    var res = 1.0;
    var t = 0.025;
    for (var i: i32 = 0; i < 64; i = i + 1) {
        if (t >= tMax) { break; }
        let h = mapHero(ro + rd * t);
        if (h < 0.0005) { return 0.0; }
        res = min(res, k * h / t);
        t += max(h, 0.015);
    }
    return clamp(res, 0.0, 1.0);
}

fn calcAO(p: vec3f, n: vec3f) -> f32 {
    var occ = 0.0;
    var sca = 1.0;
    for (var i: i32 = 0; i < 5; i = i + 1) {
        let h = 0.018 + 0.045 * f32(i);
        let d = mapScene(p + n * h);
        occ += (h - d) * sca;
        sca *= 0.72;
    }
    return clamp(1.0 - 2.3 * occ, 0.14, 1.0);
}

fn evalStudioEnv(rd: vec3f, lightMode: i32) -> vec3f {
    let up = clamp(rd.y * 0.5 + 0.5, 0.0, 1.0);
    var baseLow = vec3f(0.11, 0.11, 0.115);
    var baseMid = vec3f(0.22, 0.225, 0.235);
    var baseTop = vec3f(0.30, 0.31, 0.33);

    if (lightMode == 1) {
        baseLow = vec3f(0.12);
        baseMid = vec3f(0.23);
        baseTop = vec3f(0.32);
    } else if (lightMode == 2) {
        baseLow = vec3f(0.08, 0.08, 0.085);
        baseMid = vec3f(0.15, 0.155, 0.165);
        baseTop = vec3f(0.22, 0.225, 0.24);
    } else if (lightMode == 3) {
        baseLow = vec3f(0.09, 0.095, 0.105);
        baseMid = vec3f(0.16, 0.17, 0.19);
        baseTop = vec3f(0.24, 0.25, 0.28);
    }

    var col = mix(baseLow, baseMid, smoothstep(0.35, 0.55, up));
    col = mix(col, baseTop, smoothstep(0.55, 0.95, up));

    let overhead = smoothstep(0.62, 0.88, rd.y) * smoothstep(0.68, 0.25, abs(rd.x));
    let ohCol = select(vec3f(0.76, 0.75, 0.72), vec3f(0.72), lightMode == 1);
    col += ohCol * overhead * 0.65;

    let keyBoxDir = normalize(vec3f(-0.62, 0.56, 0.54));
    var keyBox = smoothstep(0.76, 0.94, dot(rd, keyBoxDir));
    let keyCol = select(vec3f(1.22, 1.15, 1.04), vec3f(1.15), lightMode == 1);
    if (lightMode == 2) { keyBox *= 0.25; }
    if (lightMode == 3) { keyBox *= 0.30; }
    col += keyCol * keyBox;

    let rimBoxDir = normalize(vec3f(0.42, 0.48, -0.76));
    let rimBox = smoothstep(0.74, 0.93, dot(rd, rimBoxDir));
    let rimCol = select(vec3f(0.86, 0.93, 1.06), vec3f(0.90), lightMode == 1);
    let rimBoost = select(0.85, 2.1, lightMode == 3);
    col += rimCol * rimBox * rimBoost;

    if (lightMode == 2) {
        let grazeDir = normalize(vec3f(-0.92, 0.20, 0.28));
        let grazeBox = smoothstep(0.80, 0.96, dot(rd, grazeDir));
        col += vec3f(1.35, 1.24, 1.08) * grazeBox;
    }

    let negFlag1 = normalize(vec3f(0.84, 0.14, 0.52));
    let flag1 = smoothstep(0.68, 0.90, dot(rd, negFlag1));
    col *= mix(1.0, 0.34, flag1);

    let negFlag2 = normalize(vec3f(-0.78, -0.10, -0.60));
    let flag2 = smoothstep(0.72, 0.92, dot(rd, negFlag2));
    col *= mix(1.0, 0.45, flag2);

    return col;
}

struct SurfaceMat {
    albedo: vec3f,
    roughness: f32,
    f0: f32,
    sss: f32,
};

fn evalHeroMaterial(p: vec3f, n: vec3f, hit: HitDetail) -> SurfaceMat {
    var m: SurfaceMat;
    m.f0 = 0.035;
    m.sss = 0.0;
    m.albedo = vec3f(0.0);
    m.roughness = 0.0;

    if (hit.matId == 2) {
        let fib = fbm3(p * vec3f(20.0, 55.0, 20.0));
        m.albedo = mix(vec3f(0.46, 0.39, 0.27), vec3f(0.66, 0.58, 0.42), fib);
        m.roughness = 0.76;
        m.f0 = 0.03;
        m.sss = 0.35;
        return m;
    }

    if (hit.matId == 1) {
        let pid = hit.extraId;
        let grain = fbm3(p * 42.0 + vec3f(pid * 19.0));
        let speck = hash13(floor(p * 95.0));

        var pebCol: vec3f;
        if (pid < 0.28) {
            pebCol = mix(vec3f(0.54, 0.51, 0.46), vec3f(0.72, 0.69, 0.63), grain);
            m.roughness = 0.44;
        } else if (pid < 0.56) {
            pebCol = mix(vec3f(0.36, 0.30, 0.25), vec3f(0.54, 0.46, 0.38), grain);
            pebCol = mix(pebCol, vec3f(0.16, 0.14, 0.13), smoothstep(0.74, 0.92, speck) * 0.55);
            m.roughness = 0.52;
        } else if (pid < 0.80) {
            pebCol = mix(vec3f(0.16, 0.17, 0.18), vec3f(0.28, 0.29, 0.30), grain);
            m.roughness = 0.48;
        } else {
            pebCol = mix(vec3f(0.44, 0.27, 0.14), vec3f(0.58, 0.39, 0.22), grain);
            m.roughness = 0.38;
        }
        m.albedo = pebCol;
        m.f0 = 0.045;
        return m;
    }

    let h = getHorizonHeights(p.xz);

    let jit = (fbm3(p * 14.0) - 0.5) * 0.032;
    let py = p.y + jit;

    let wB = smoothstep(h.x - 0.028, h.x + 0.028, py);
    let wE = smoothstep(h.y - 0.024, h.y + 0.024, py);
    let wA = smoothstep(h.z - 0.026, h.z + 0.026, py);

    let micro = fbm3(p * 26.0);
    let fine = fbm3(p * 64.0);

    let vorC = voronoi3D(p * vec3f(5.2, 6.4, 5.2) + vec3f(0.0, 0.35 * p.x, 0.0));
    let crackC = smoothstep(0.10, 0.0, vorC.y);
    let beddingC = sin(p.y * 46.0 + p.x * 8.0 + micro * 5.0) * 0.5 + 0.5;
    var cCol = mix(vec3f(0.20, 0.195, 0.185), vec3f(0.34, 0.315, 0.28), 0.55 * beddingC + 0.45 * micro);
    cCol *= 0.88 + 0.24 * vorC.z;
    let rustStain = vec3f(0.36, 0.20, 0.10);
    cCol = mix(cCol, rustStain, smoothstep(0.20, 0.04, vorC.y) * 0.45);
    cCol = mix(cCol, vec3f(0.065, 0.055, 0.048), crackC * 0.72);
    let cRough = mix(0.62, 0.86, crackC);

    let vorB = voronoi3D(vec3f(p.x * 6.5, p.y * 2.2, p.z * 6.5));
    let fissureB = smoothstep(0.08, 0.0, vorB.y);
    let mottle = fbm3(p * 8.5 + vec3f(3.2, 1.1, 7.4));
    var bCol = mix(vec3f(0.35, 0.155, 0.078), vec3f(0.50, 0.245, 0.115), micro);
    bCol = mix(bCol, vec3f(0.54, 0.32, 0.12), smoothstep(0.54, 0.78, mottle) * 0.55);
    bCol = mix(bCol, vec3f(0.16, 0.075, 0.042), fissureB * 0.62);
    let tongue = smoothstep(h.y - 0.14, h.y, py) * smoothstep(0.45, 0.72, fbm3(p * vec3f(12.0, 4.0, 12.0)));
    bCol = mix(bCol, vec3f(0.48, 0.42, 0.34), tongue * 0.38);
    let bRough = mix(0.70, 0.88, fissureB);

    let platyE = fbm3(p * vec3f(10.0, 34.0, 10.0));
    var eCol = mix(vec3f(0.45, 0.41, 0.34), vec3f(0.61, 0.57, 0.49), 0.6 * platyE + 0.4 * fine);
    eCol = mix(eCol, vec3f(0.52, 0.50, 0.46), smoothstep(0.55, 0.85, micro) * 0.35);
    let eRough = 0.86;

    let crumbA = voronoiFast(p * 16.0);
    var aCol = mix(vec3f(0.058, 0.040, 0.029), vec3f(0.125, 0.088, 0.060), 0.55 * micro + 0.45 * crumbA.y);
    let fleck = smoothstep(0.84, 0.96, hash13(floor(p * 110.0)));
    aCol = mix(aCol, vec3f(0.32, 0.27, 0.20), fleck * 0.35);
    let rootVein = smoothstep(0.045, 0.012, abs(fbm3(p * vec3f(14.0, 9.0, 14.0)) - 0.52)) *
                   smoothstep(0.45, 0.75, fbm3(p * 6.0 + vec3f(2.0)));
    aCol = mix(aCol, vec3f(0.44, 0.37, 0.25), rootVein * 0.42);
    aCol *= mix(0.78, 1.08, smoothstep(0.15, 0.65, crumbA.x));
    let aRough = 0.90;

    var col = mix(cCol, bCol, wB);
    col = mix(col, eCol, wE);
    col = mix(col, aCol, wA);

    var rough = mix(cRough, bRough, wB);
    rough = mix(rough, eRough, wE);
    rough = mix(rough, aRough, wA);

    let terraceDust = smoothstep(0.65, 0.95, n.y) * (1.0 - wA) * 0.22;
    col = mix(col, vec3f(0.42, 0.37, 0.30), terraceDust);

    m.albedo = col;
    m.roughness = rough;
    return m;
}

fn D_GGX(NoH: f32, a: f32) -> f32 {
    let a2 = a * a;
    let d = (NoH * a2 - NoH) * NoH + 1.0;
    return a2 / (3.14159265 * d * d + 1e-6);
}

fn V_SmithGGX(NoV: f32, NoL: f32, a: f32) -> f32 {
    let a2 = a * a;
    let ggxv = NoL * sqrt(NoV * NoV * (1.0 - a2) + a2);
    let ggxl = NoV * sqrt(NoL * NoL * (1.0 - a2) + a2);
    return 0.5 / max(ggxv + ggxl, 1e-5);
}

fn F_Schlick(VoH: f32, f0: vec3f) -> vec3f {
    return f0 + (vec3f(1.0) - f0) * pow(clamp(1.0 - VoH, 0.0, 1.0), 5.0);
}

fn evalDirectLight(N: vec3f, V: vec3f, L: vec3f, radiance: vec3f, mat: SurfaceMat) -> vec3f {
    let NoL = max(dot(N, L), 0.0);
    var diffuse = vec3f(0.0);
    if (NoL > 0.0) {
        let H = normalize(V + L);
        let NoV = max(dot(N, V), 0.001);
        let NoH = max(dot(N, H), 0.0);
        let VoH = max(dot(V, H), 0.0);

        let a = mat.roughness * mat.roughness;
        let D = D_GGX(NoH, a);
        let Vis = V_SmithGGX(NoV, NoL, a);
        let F = F_Schlick(VoH, vec3f(mat.f0));

        let spec = D * Vis * F;
        let kD = vec3f(1.0) - F;
        diffuse = (kD * mat.albedo / 3.14159265 + spec) * radiance * NoL;
    }

    if (mat.sss > 0.0) {
        let wrap = clamp((dot(N, L) + 0.45) / 1.45, 0.0, 1.0);
        let back = pow(clamp(dot(V, -L), 0.0, 1.0), 3.0) * 0.35;
        diffuse += mat.albedo * radiance * mat.sss * (wrap * 0.28 + back);
    }
    return diffuse;
}

fn acesFilm(x: vec3f) -> vec3f {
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

    var ro: vec3f;
    var ta: vec3f;
    var focal: f32;

    if (u.cam_mode == 1) {
        let yaw = 0.30 + 0.04 * sin(u.time * 0.22);
        let pitch = 0.16;
        let dist = 1.44;
        ta = vec3f(0.06, 0.98, 0.24);
        ro = ta + dist * vec3f(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch));
        focal = 2.45;
    } else {
        let yaw = 0.42 + 0.05 * sin(u.time * 0.18);
        let pitch = 0.26;
        let dist = 4.65;
        ta = vec3f(0.02, 0.72, 0.0);
        ro = ta + dist * vec3f(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch));
        focal = 2.10;
    }

    let ww = normalize(ta - ro);
    let uu = normalize(cross(ww, vec3f(0.0, 1.0, 0.0)));
    let vv = cross(uu, ww);
    let rd = normalize(uv.x * uu + uv.y * vv + focal * ww);

    var t = 0.0;
    let tMax = 16.0;
    var hit = false;
    for (var i: i32 = 0; i < 128; i = i + 1) {
        let p = ro + rd * t;
        let d = mapScene(p);
        if (d < 0.0006 * max(1.0, t)) {
            hit = true;
            break;
        }
        t += d * 0.72;
        if (t > tMax) { break; }
    }

    var keyDir: vec3f;
    var fillDir: vec3f;
    var rimDir: vec3f;
    var keyCol: vec3f;
    var fillCol: vec3f;
    var rimCol: vec3f;

    if (u.light_mode == 1) {
        keyDir = normalize(vec3f(-0.62, 0.68, 0.56));
        fillDir = normalize(vec3f(0.70, 0.44, 0.52));
        rimDir = normalize(vec3f(0.32, 0.58, -0.78));
        keyCol = vec3f(2.35);
        fillCol = vec3f(0.78);
        rimCol = vec3f(1.15);
    } else if (u.light_mode == 2) {
        keyDir = normalize(vec3f(-0.92, 0.24, 0.28));
        fillDir = normalize(vec3f(0.65, 0.50, 0.58));
        rimDir = normalize(vec3f(0.45, 0.45, -0.75));
        keyCol = vec3f(2.95, 2.70, 2.38);
        fillCol = vec3f(0.55, 0.60, 0.68);
        rimCol = vec3f(0.95, 1.00, 1.08);
    } else if (u.light_mode == 3) {
        keyDir = normalize(vec3f(0.28, 0.54, -0.80));
        fillDir = normalize(vec3f(-0.55, 0.48, 0.68));
        rimDir = normalize(vec3f(-0.68, 0.60, -0.42));
        keyCol = vec3f(3.15, 3.05, 2.95);
        fillCol = vec3f(0.92, 0.94, 0.98);
        rimCol = vec3f(1.55, 1.48, 1.38);
    } else {
        keyDir = normalize(vec3f(-0.60, 0.70, 0.56));
        fillDir = normalize(vec3f(0.72, 0.42, 0.52));
        rimDir = normalize(vec3f(0.35, 0.56, -0.76));
        keyCol = vec3f(2.45, 2.32, 2.12);
        fillCol = vec3f(0.72, 0.79, 0.88);
        rimCol = vec3f(1.12, 1.18, 1.28);
    }

    var col = evalStudioEnv(rd, u.light_mode);

    if (hit) {
        let p = ro + rd * t;
        let dHero = mapHero(p);
        let isBench = (p.y <= dHero + 0.001);

        var N: vec3f;
        var mat: SurfaceMat;

        if (isBench) {
            N = vec3f(0.0, 1.0, 0.0);
            let grain = fbm2(p.xz * 7.5);
            let fineG = fbm2(p.xz * 32.0);
            var benchCol = mix(vec3f(0.30, 0.295, 0.285), vec3f(0.36, 0.355, 0.34), 0.6 * grain + 0.4 * fineG);
            if (u.light_mode == 1) {
                benchCol = vec3f(dot(benchCol, vec3f(0.299, 0.587, 0.114)));
            }

            let baseDist = max(abs(p.x) - 0.69, abs(p.z) - 0.55);
            let dustMask = smoothstep(0.28, 0.0, baseDist) * smoothstep(0.40, 0.78, fbm2(p.xz * 18.0));
            let dustCol = select(vec3f(0.22, 0.17, 0.13), vec3f(0.18), u.light_mode == 1);
            benchCol = mix(benchCol, dustCol, dustMask * 0.45);

            mat.albedo = benchCol;
            mat.roughness = mix(0.56, 0.86, dustMask);
            mat.f0 = 0.035;
            mat.sss = 0.0;
        } else {
            N = calcNormalHero(p);
            let hd = mapHeroDetail(p);
            mat = evalHeroMaterial(p, N, hd);
            if (u.light_mode == 1) {
                let g = dot(mat.albedo, vec3f(0.299, 0.587, 0.114));
                mat.albedo = vec3f(g);
            }
        }

        let V = -rd;
        let ao = calcAO(p, N);

        let shOrig = p + N * 0.014;
        let shKey = calcSoftShadow(shOrig, keyDir, 5.5, 10.0);
        let shRim = calcSoftShadow(shOrig, rimDir, 5.5, 8.0);

        var lo = vec3f(0.0);
        lo += evalDirectLight(N, V, keyDir, keyCol * shKey, mat);
        lo += evalDirectLight(N, V, fillDir, fillCol * (0.45 + 0.55 * ao), mat);
        lo += evalDirectLight(N, V, rimDir, rimCol * shRim, mat);

        let envDiff = evalStudioEnv(N, u.light_mode);
        let R = reflect(-V, N);
        let envSpec = evalStudioEnv(R, u.light_mode);

        let NoV = max(dot(N, V), 0.001);
        let F = F_Schlick(NoV, vec3f(mat.f0));
        let kD = vec3f(1.0) - F;

        let specScale = mix(0.55, 0.08, mat.roughness);
        var ambient = (kD * mat.albedo * envDiff * 0.78 + F * envSpec * specScale) * ao;

        if (!isBench) {
            let benchBounce = clamp(-N.y * 0.5 + 0.5, 0.0, 1.0) * exp(-p.y * 1.4);
            let bounceCol = select(vec3f(0.24, 0.23, 0.21), vec3f(0.22), u.light_mode == 1);
            ambient += mat.albedo * bounceCol * benchBounce * 0.42 * ao;
        }

        col = lo + ambient;

        if (isBench) {
            let distFade = smoothstep(3.2, 11.5, length(p.xz));
            col = mix(col, evalStudioEnv(rd, u.light_mode), distFade);
        }
    }

    col *= 1.05;
    col = acesFilm(col);

    let vig = 1.0 - 0.14 * dot(uv, uv);
    col *= clamp(vig, 0.82, 1.0);

    col = pow(max(col, vec3f(0.0)), vec3f(1.0 / 2.2));

    return vec4f(col, 1.0);
}
