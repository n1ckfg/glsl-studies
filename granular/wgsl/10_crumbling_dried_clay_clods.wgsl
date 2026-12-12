// Ported from granular/lib/10_crumbling_dried_clay_clods.glsl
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

fn noise3(x: vec3f) -> f32 {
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
    let m = mat3x3f(
         0.00,  0.80,  0.60,
        -0.80,  0.36, -0.48,
        -0.60, -0.48,  0.64
    );
    for (var i: i32 = 0; i < 4; i = i + 1) {
        v += a * noise3(p);
        p = m * p * 2.03 + vec3f(13.1, 7.7, 5.3);
        a *= 0.5;
    }
    return v;
}

fn voronoiCrack3D(x: vec3f) -> vec2f {
    let n = floor(x);
    let f = fract(x);

    var mg = vec3f(0.0);
    var mr = vec3f(0.0);
    var md = 8.0;

    for (var k: i32 = -1; k <= 1; k = k + 1) {
        for (var j: i32 = -1; j <= 1; j = j + 1) {
            for (var i: i32 = -1; i <= 1; i = i + 1) {
                let g = vec3f(f32(i), f32(j), f32(k));
                let o = hash33(n + g);
                let r = g + o - f;
                let d = dot(r, r);
                if (d < md) {
                    md = d;
                    mr = r;
                    mg = g;
                }
            }
        }
    }

    var edge = 8.0;
    for (var k: i32 = -1; k <= 1; k = k + 1) {
        for (var j: i32 = -1; j <= 1; j = j + 1) {
            for (var i: i32 = -1; i <= 1; i = i + 1) {
                let g = mg + vec3f(f32(i), f32(j), f32(k));
                let o = hash33(n + g);
                let r = g + o - f;
                if (dot(mr - r, mr - r) > 0.0001) {
                    edge = min(edge, dot(0.5 * (mr + r), normalize(r - mr)));
                }
            }
        }
    }
    return vec2f(sqrt(md), edge);
}

fn rot2(a: f32) -> mat2x2f {
    let c = cos(a);
    let s = sin(a);
    return mat2x2f(c, -s, s, c);
}

fn smin(a: f32, b: f32, k: f32) -> f32 {
    let h = max(k - abs(a - b), 0.0) / k;
    return min(a, b) - h * h * k * 0.25;
}

fn smax(a: f32, b: f32, k: f32) -> f32 {
    let h = max(k - abs(a - b), 0.0) / k;
    return max(a, b) + h * h * k * 0.25;
}

fn sdClayPoly(p: vec3f, rad: vec3f, seed: f32, roundness: f32) -> f32 {
    let q = p / rad;
    var d = (length(q) - 1.0) * min(min(rad.x, rad.y), rad.z);

    let s0 = seed * 17.31;
    let n1 = normalize(vec3f(0.82, 0.46, 0.34));
    let n2 = normalize(vec3f(-0.78, 0.52, 0.35));
    let n3 = normalize(vec3f(0.18, 0.88, -0.44));
    let n4 = normalize(vec3f(-0.32, 0.36, -0.87));
    let n5 = normalize(vec3f(0.42, -0.24, 0.87));
    let n6 = normalize(vec3f(-0.66, -0.48, -0.58));
    let n7 = normalize(vec3f(0.12, -0.96, 0.22));

    let scale = length(rad) * 0.56;
    d = smax(d, dot(p, n1) - scale * (0.76 + 0.14 * sin(s0 + 1.1)), roundness);
    d = smax(d, dot(p, n2) - scale * (0.74 + 0.14 * cos(s0 + 2.3)), roundness);
    d = smax(d, dot(p, n3) - scale * (0.68 + 0.12 * sin(s0 + 3.7)), roundness);
    d = smax(d, dot(p, n4) - scale * (0.75 + 0.14 * cos(s0 + 4.9)), roundness);
    d = smax(d, dot(p, n5) - scale * (0.72 + 0.12 * sin(s0 + 5.5)), roundness);
    d = smax(d, dot(p, n6) - scale * (0.78 + 0.12 * cos(s0 + 6.4)), roundness);
    d = smax(d, dot(p, n7) - scale * (0.58 + 0.10 * sin(s0 + 7.2)), roundness);

    return d;
}

fn sdCrumb(p: vec3f, r: f32, seed: f32) -> f32 {
    var q = p;
    let q1 = rot2(seed * 3.1) * q.xz;
    q = vec3f(q1.x, q.y, q1.y);
    let q2 = rot2(seed * 2.3) * q.xy;
    q = vec3f(q2.x, q2.y, q.z);
    var d = length(q * vec3f(0.95, 1.25, 0.85)) - r;
    d = smax(d, dot(q, normalize(vec3f(0.7, 0.6, 0.4))) - r * 0.68, r * 0.16);
    d = smax(d, dot(q, normalize(vec3f(-0.8, 0.5, -0.3))) - r * 0.64, r * 0.16);
    d = smax(d, dot(q, normalize(vec3f(0.2, 0.7, -0.7))) - r * 0.62, r * 0.16);
    d = smax(d, dot(q, normalize(vec3f(-0.3, -0.8, 0.5))) - r * 0.60, r * 0.16);
    return d;
}

struct HitInfo {
    d: f32,
    matId: f32,
    freshFrac: f32,
    crack: f32,
    clodId: f32,
};

fn mapHeroDetail(p: vec3f, computeCracks: bool) -> HitInfo {
    var res: HitInfo;
    res.d = 1e5;
    res.matId = 1.0;
    res.freshFrac = 0.0;
    res.crack = 0.0;
    res.clodId = 0.0;

    let open = clamp(u.open, 0.0, 1.0);
    let sep = open * open * (3.0 - 2.0 * open);

    let dBound = length(p - vec3f(0.0, 0.28, 0.0)) - 1.95;
    if (dBound > 0.28) {
        res.d = dBound;
        return res;
    }

    let coarseWarp = (fbm3(p * 3.8 + vec3f(1.7, 0.4, 2.9)) - 0.5) * 0.052;
    let medGrain = (noise3(p * 18.0 + vec3f(4.2, 1.1, 7.3)) - 0.5) * 0.016;
    let fineSilt = (noise3(p * 48.0 + vec3f(9.1, 3.5, 2.2)) - 0.5) * 0.0055;
    let strata = sin(p.y * 24.0 + noise3(p * 5.2) * 3.4) * 0.004;

    {
        var pa1 = p - vec3f(-0.28 - sep * 0.16, 0.29 - sep * 0.02, 0.04 + sep * 0.07);
        let r1 = rot2(0.32 + sep * 0.13) * pa1.xz;
        pa1 = vec3f(r1.x, pa1.y, r1.y);
        let r2 = rot2(0.08 + sep * 0.10) * pa1.xy;
        pa1 = vec3f(r2.x, r2.y, pa1.z);
        let da1 = sdClayPoly(pa1, vec3f(0.46, 0.36, 0.40), 1.2, 0.020);
        let fracN1 = normalize(vec3f(0.78, 0.16, -0.60));
        let fracWarp1 = (noise3(pa1 * 9.0 + vec3f(2.1)) - 0.5) * 0.020
                      + (noise3(pa1 * 24.0) - 0.5) * 0.006;
        let cutA1 = dot(pa1, fracN1) + 0.01 + fracWarp1;
        var da1Cut = smax(da1, cutA1, 0.012);
        let fresh1 = smoothstep(-0.025, 0.006, cutA1 - da1);

        var pa2 = p - vec3f(-0.28 + sep * 0.19, 0.29 - sep * 0.048, 0.04 - sep * 0.13);
        let r3 = rot2(0.32 - sep * 0.19) * pa2.xz;
        pa2 = vec3f(r3.x, pa2.y, r3.y);
        let r4 = rot2(0.08 - sep * 0.16) * pa2.xy;
        pa2 = vec3f(r4.x, r4.y, pa2.z);
        let da2 = sdClayPoly(pa2, vec3f(0.46, 0.36, 0.40), 1.2, 0.020);
        let fracWarp2 = (noise3(pa2 * 9.0 + vec3f(2.1)) - 0.5) * 0.020
                      + (noise3(pa2 * 24.0) - 0.5) * 0.006;
        let cutA2 = -(dot(pa2, fracN1) + 0.01 + fracWarp2);
        var da2Cut = smax(da2, cutA2, 0.012);
        let fresh2 = smoothstep(-0.025, 0.006, cutA2 - da2);

        da1Cut = smax(da1Cut, -p.y + 0.002, 0.014);
        da2Cut = smax(da2Cut, -p.y + 0.002, 0.014);

        if (da1Cut < res.d) {
            res.d = da1Cut;
            res.matId = 1.0;
            res.freshFrac = fresh1 * smoothstep(0.02, 0.22, open);
            res.clodId = 1.0;
        }
        if (da2Cut < res.d) {
            res.d = da2Cut;
            res.matId = 1.0;
            res.freshFrac = fresh2 * smoothstep(0.02, 0.22, open);
            res.clodId = 2.0;
        }
    }

    {
        var pb1 = p - vec3f(0.36 + sep * 0.15, 0.23 - sep * 0.012, -0.14 - sep * 0.10);
        let r1 = rot2(-0.58 - sep * 0.11) * pb1.xz;
        pb1 = vec3f(r1.x, pb1.y, r1.y);
        let r2 = rot2(0.10 + sep * 0.07) * pb1.yz;
        pb1 = vec3f(pb1.x, r2.x, r2.y);
        let db1 = sdClayPoly(pb1, vec3f(0.45, 0.30, 0.40), 3.7, 0.020);
        let fracNB = normalize(vec3f(0.72, 0.12, 0.68));
        let fwB1 = (noise3(pb1 * 8.5 + vec3f(5.4)) - 0.5) * 0.018;
        let cutB1 = dot(pb1, fracNB) + 0.02 + fwB1;
        let db1Cut = smax(smax(db1, cutB1, 0.012), -p.y + 0.002, 0.014);
        let freshB1 = smoothstep(-0.025, 0.006, cutB1 - db1);

        var pb2 = p - vec3f(0.36 + sep * 0.02, 0.23 - sep * 0.036, -0.14 + sep * 0.15);
        let r3 = rot2(-0.58 + sep * 0.16) * pb2.xz;
        pb2 = vec3f(r3.x, pb2.y, r3.y);
        let r4 = rot2(0.10 - sep * 0.12) * pb2.yz;
        pb2 = vec3f(pb2.x, r4.x, r4.y);
        let db2 = sdClayPoly(pb2, vec3f(0.45, 0.30, 0.40), 3.7, 0.020);
        let fwB2 = (noise3(pb2 * 8.5 + vec3f(5.4)) - 0.5) * 0.018;
        let cutB2 = -(dot(pb2, fracNB) + 0.02 + fwB2);
        let db2Cut = smax(smax(db2, cutB2, 0.012), -p.y + 0.002, 0.014);
        let freshB2 = smoothstep(-0.025, 0.006, cutB2 - db2);

        if (db1Cut < res.d) {
            res.d = db1Cut;
            res.matId = 1.0;
            res.freshFrac = freshB1 * smoothstep(0.02, 0.22, open);
            res.clodId = 3.0;
        }
        if (db2Cut < res.d) {
            res.d = db2Cut;
            res.matId = 1.0;
            res.freshFrac = freshB2 * smoothstep(0.02, 0.22, open);
            res.clodId = 4.0;
        }
    }

    {
        var pc = p - vec3f(0.24 + sep * 0.16, 0.165 - sep * 0.01, 0.34 + sep * 0.14);
        let r1 = rot2(1.12 + sep * 0.24) * pc.xz;
        pc = vec3f(r1.x, pc.y, r1.y);
        let r2 = rot2(-0.14 - sep * 0.12) * pc.xy;
        pc = vec3f(r2.x, r2.y, pc.z);
        var dc = sdClayPoly(pc, vec3f(0.32, 0.22, 0.28), 6.4, 0.018);
        dc = smax(dc, -p.y + 0.002, 0.012);
        if (dc < res.d) {
            res.d = dc;
            res.matId = 1.0;
            res.freshFrac = 0.0;
            res.clodId = 5.0;
        }
    }

    {
        var pd = p - vec3f(-0.64 - sep * 0.11, 0.15, -0.30 - sep * 0.08);
        let r1 = rot2(-1.35 - sep * 0.15) * pd.xz;
        pd = vec3f(r1.x, pd.y, r1.y);
        let r2 = rot2(0.18) * pd.yz;
        pd = vec3f(pd.x, r2.x, r2.y);
        var dd = sdClayPoly(pd, vec3f(0.29, 0.20, 0.25), 9.1, 0.016);
        dd = smax(dd, -p.y + 0.002, 0.012);
        if (dd < res.d) {
            res.d = dd;
            res.matId = 1.0;
            res.freshFrac = 0.0;
            res.clodId = 6.0;
        }
    }

    var clodDist = res.d + coarseWarp * 0.65 + medGrain + fineSilt + strata;

    var crackVal = 0.0;
    if (computeCracks && clodDist < 0.08) {
        let warp = vec3f(
            fbm3(p * 8.5 + vec3f(1.2, 3.4, 5.6)),
            fbm3(p * 8.5 + vec3f(4.7, 2.1, 8.3)),
            fbm3(p * 8.5 + vec3f(7.9, 6.2, 1.5))
        ) - vec3f(0.5);
        let cp = p * 4.6 + vec3f(0.0, 0.0, res.clodId * 1.37) + warp * 0.68;
        let vc1 = voronoiCrack3D(cp);
        let c1 = 1.0 - smoothstep(0.0, 0.036, vc1.y);

        let cp2 = p * 11.5 + vec3f(res.clodId * 2.13, 3.4, 1.7) + warp * 0.55;
        let vc2 = voronoiCrack3D(cp2);
        let c2 = (1.0 - smoothstep(0.0, 0.032, vc2.y)) * 0.45;

        let patchMask = smoothstep(0.28, 0.72, fbm3(p * 4.2 + vec3f(res.clodId * 3.1, 1.7, 2.3)));
        let crustMask = mix(1.0, 0.28, res.freshFrac);
        crackVal = clamp((c1 * (0.35 + 0.65 * patchMask) + c2 * patchMask) * crustMask, 0.0, 1.0);
        clodDist += crackVal * 0.0065;
    }
    res.d = clodDist;
    res.crack = crackVal;

    var crumbs: array<vec4f, 10>;
    crumbs[0] = vec4f(-0.04 + sep * 0.05, 0.068, 0.42 + sep * 0.10, 0.095);
    crumbs[1] = vec4f(-0.56 - sep * 0.08, 0.062, 0.34 + sep * 0.09, 0.088);
    crumbs[2] = vec4f(0.64 + sep * 0.09, 0.056, 0.22 + sep * 0.07, 0.082);
    crumbs[3] = vec4f(0.04 - sep * 0.04, 0.052, -0.44 - sep * 0.08, 0.078);
    crumbs[4] = vec4f(-0.34 - sep * 0.06, 0.044, 0.54 + sep * 0.08, 0.064);
    crumbs[5] = vec4f(0.48 + sep * 0.07, 0.046, 0.52 + sep * 0.09, 0.068);
    crumbs[6] = vec4f(-0.78 - sep * 0.05, 0.042, 0.06 + sep * 0.04, 0.062);
    crumbs[7] = vec4f(0.72 + sep * 0.06, 0.038, -0.26 - sep * 0.05, 0.056);
    crumbs[8] = vec4f(-0.14 + sep * 0.03, 0.038 + (1.0 - sep) * 0.03, 0.06 - sep * 0.03, mix(0.042, 0.066, sep));
    crumbs[9] = vec4f(0.28 + sep * 0.04, 0.034 + (1.0 - sep) * 0.02, 0.04 + sep * 0.06, mix(0.038, 0.058, sep));

    for (var i: i32 = 0; i < 10; i = i + 1) {
        let c = crumbs[i];
        let qc = p - c.xyz;
        let boundC = length(qc) - c.w * 1.45;
        if (boundC < res.d) {
            var dc = sdCrumb(qc, c.w, f32(i) * 1.73 + 0.5);
            dc += medGrain * 0.75 + fineSilt * 0.8;
            dc = smax(dc, -p.y + 0.001, 0.006);
            if (dc < res.d) {
                res.d = dc;
                res.matId = 1.0;
                res.freshFrac = select(0.15, smoothstep(0.05, 0.35, open) * 0.85, i >= 8);
                res.crack = 0.0;
                res.clodId = 10.0 + f32(i);
            }
        }
    }

    if (p.y < 0.24) {
        let xz = p.xz;
        let rA = length(xz - vec2f(-0.24, 0.04));
        let rB = length(xz - vec2f(0.34, -0.10));
        let rC = length(xz - vec2f(0.20, 0.34));
        let rD = length(xz - vec2f(-0.56, -0.24));
        let rSeam = length(xz - vec2f(-0.08, 0.06));

        let lobeA = exp(-rA * rA * 2.1) * 0.092;
        let lobeB = exp(-rB * rB * 2.4) * 0.082;
        let lobeC = exp(-rC * rC * 3.6) * 0.064;
        let lobeD = exp(-rD * rD * 4.2) * 0.058;
        let lobeS = exp(-rSeam * rSeam * 5.5) * (0.032 + sep * 0.046);

        var apronBase = max(max(lobeA, lobeB), max(lobeC, lobeD));
        apronBase = smin(-apronBase, -lobeS, 0.04);
        apronBase = -apronBase;

        let edgeNoise = fbm3(vec3f(xz.x * 2.8, xz.y * 2.8, 1.4));
        let granular = noise3(vec3f(xz.x * 26.0, xz.y * 26.0, 2.3)) * 0.011
                     + noise3(vec3f(xz.x * 64.0, xz.y * 64.0, 5.1)) * 0.0045;
        let cell = floor(xz * 15.0);
        let cf = fract(xz * 15.0) - vec2f(0.5);
        let jit = (vec2f(hash12(cell), hash12(cell + vec2f(17.3))) - vec2f(0.5)) * 0.55;
        let pebR = 0.14 + 0.16 * hash12(cell + vec2f(41.2));
        let peb = max(0.0, pebR - length(cf - jit)) * 0.045;
        let pebMask = smoothstep(0.008, 0.045, apronBase);

        let talusH = apronBase * (0.72 + 0.56 * edgeNoise) - 0.016 + (granular + peb) * pebMask;
        let dTalus = (p.y - talusH) * 0.85;

        if (dTalus < res.d) {
            res.d = dTalus;
            res.matId = 2.0;
            res.freshFrac = smoothstep(0.32, 0.08, rSeam) * sep * 0.5;
            res.crack = 0.0;
            res.clodId = 0.0;
        }
    }

    return res;
}

fn mapHero(p: vec3f) -> f32 {
    return mapHeroDetail(p, true).d;
}

fn mapHeroFast(p: vec3f) -> f32 {
    return mapHeroDetail(p, false).d;
}

fn mapScene(p: vec3f) -> f32 {
    return min(mapHero(p), p.y);
}

fn calcNormal(p: vec3f) -> vec3f {
    let e = 0.0014;
    let k = vec2f(1.0, -1.0);
    let kxyy = vec3f(k.x, k.y, k.y);
    let kyyx = vec3f(k.y, k.y, k.x);
    let kyxy = vec3f(k.y, k.x, k.y);
    let kxxx = vec3f(k.x, k.x, k.x);
    return normalize(
        kxyy * mapScene(p + kxyy * e) +
        kyyx * mapScene(p + kyyx * e) +
        kyxy * mapScene(p + kyxy * e) +
        kxxx * mapScene(p + kxxx * e)
    );
}

fn calcSoftShadow(p: vec3f, N: vec3f, rd: vec3f, k: f32) -> f32 {
    let ro = p + N * 0.014;
    var res = 1.0;
    var t = 0.025;
    for (var i: i32 = 0; i < 44; i = i + 1) {
        let h = mapHeroFast(ro + rd * t);
        if (h < 0.0005) { return 0.0; }
        res = min(res, k * h / t);
        t += max(h, 0.015);
        if (t > 4.5) { break; }
    }
    return clamp(res, 0.0, 1.0);
}

fn calcAO(p: vec3f, n: vec3f) -> f32 {
    var occ = 0.0;
    var sca = 1.0;
    for (var i: i32 = 0; i < 5; i = i + 1) {
        let h = 0.018 + 0.065 * f32(i);
        let d = mapScene(p + h * n);
        occ += (h - d) * sca;
        sca *= 0.72;
    }
    return clamp(1.0 - 2.2 * occ, 0.22, 1.0);
}

fn evalStudioEnv(rd: vec3f, lightMode: i32) -> vec3f {
    let up = clamp(rd.y, 0.0, 1.0);
    var baseSky = mix(vec3f(0.14, 0.135, 0.13), vec3f(0.32, 0.33, 0.35), pow(up, 0.65));
    if (lightMode == 1) {
        baseSky = vec3f(mix(0.16, 0.34, pow(up, 0.65)));
    } else if (lightMode == 2) {
        baseSky = mix(vec3f(0.09, 0.088, 0.085), vec3f(0.20, 0.21, 0.23), pow(up, 0.7));
    } else if (lightMode == 3) {
        baseSky = mix(vec3f(0.11, 0.11, 0.12), vec3f(0.26, 0.27, 0.29), pow(up, 0.65));
    }

    let sb1Dir = normalize(vec3f(-0.48, 0.74, 0.46));
    let sb1 = smoothstep(0.76, 0.94, dot(rd, sb1Dir));
    let sb1Col = select(vec3f(1.18, 1.12, 1.02), vec3f(1.10), lightMode == 1);

    let sb2Dir = normalize(vec3f(0.68, 0.56, 0.46));
    let sb2 = smoothstep(0.70, 0.92, dot(rd, sb2Dir));
    let sb2Col = select(vec3f(0.50, 0.56, 0.64), vec3f(0.55), lightMode == 1);

    let sb3Dir = normalize(vec3f(0.05, 0.42, -0.90));
    let sb3 = smoothstep(0.74, 0.95, dot(rd, sb3Dir));
    let backBoost = select(0.65, 1.85, lightMode == 3);
    let sb3Col = select(vec3f(1.08, 1.02, 0.94) * backBoost, vec3f(backBoost), lightMode == 1);

    var col = baseSky + sb1 * sb1Col + sb2 * sb2Col + sb3 * sb3Col;

    let negLeft = smoothstep(0.60, 0.88, dot(rd, normalize(vec3f(-0.92, 0.18, -0.34))));
    let negRight = smoothstep(0.62, 0.90, dot(rd, normalize(vec3f(0.92, 0.15, -0.35))));
    col *= (1.0 - 0.52 * negLeft);
    col *= (1.0 - 0.42 * negRight);

    return col;
}

fn orenNayar(N: vec3f, V: vec3f, L: vec3f, roughness: f32) -> f32 {
    let ndotl = max(dot(N, L), 0.0);
    let ndotv = max(dot(N, V), 0.0);
    if (ndotl <= 0.0) { return 0.0; }

    let s2 = roughness * roughness;
    let A = 1.0 - 0.5 * (s2 / (s2 + 0.33));
    let B = 0.45 * (s2 / (s2 + 0.09));

    let vProj = V - N * ndotv;
    let lProj = L - N * ndotl;
    let lenV = length(vProj);
    let lenL = length(lProj);
    let cosPhi = select(0.0, dot(vProj, lProj) / (lenV * lenL), lenV > 1e-4 && lenL > 1e-4);

    let sinAlpha = sqrt(max(0.0, 1.0 - min(ndotl, ndotv) * min(ndotl, ndotv)));
    let tanBeta = sqrt(max(0.0, 1.0 - max(ndotl, ndotv) * max(ndotl, ndotv))) / max(max(ndotl, ndotv), 0.08);

    return ndotl * (A + B * max(0.0, cosPhi) * sinAlpha * tanBeta);
}

fn ggxMicroSpec(N: vec3f, V: vec3f, L: vec3f, rough: f32) -> f32 {
    let H = normalize(V + L);
    let ndoth = max(dot(N, H), 0.0);
    let ndotl = max(dot(N, L), 0.0);
    let ndotv = max(dot(N, V), 0.001);
    let a = rough * rough;
    let a2 = a * a;
    let d = ndoth * ndoth * (a2 - 1.0) + 1.0;
    let D = a2 / (PI * d * d + 1e-5);
    var k = (rough + 1.0);
    k = (k * k) * 0.125;
    let gv = ndotv / (ndotv * (1.0 - k) + k);
    let gl = ndotl / (ndotl * (1.0 - k) + k);
    let F = 0.032 + 0.968 * pow(1.0 - max(dot(H, V), 0.0), 5.0);
    return (D * gv * gl * F) / (4.0 * ndotv * ndotl + 0.001) * ndotl;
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

    let orbit = u.time * 0.06;
    var ta: vec3f;
    var ro: vec3f;
    var fov: f32;

    if (u.cam_mode == 1) {
        ta = vec3f(-0.08, 0.19, 0.06);
        let ang = 0.42 + orbit * 0.5;
        ro = ta + vec3f(sin(ang) * 0.92, 0.44, cos(ang) * 0.92);
        fov = 1.65;
    } else {
        ta = vec3f(0.02, 0.21, 0.02);
        let ang = 0.36 + orbit;
        ro = ta + vec3f(sin(ang) * 2.15, 1.02, cos(ang) * 2.15);
        fov = 1.48;
    }

    let cw = normalize(ta - ro);
    let cu = normalize(cross(cw, vec3f(0.0, 1.0, 0.0)));
    let cv = cross(cu, cw);
    let rd = normalize(uv.x * cu + uv.y * cv + fov * cw);

    var t = 0.0;
    let tMax = 14.0;
    var hit = false;
    for (var i: i32 = 0; i < 160; i = i + 1) {
        let p = ro + rd * t;
        let d = mapScene(p);
        if (d < 0.0006) {
            hit = true;
            break;
        }
        t += d * 0.62;
        if (t > tMax) { break; }
    }

    var col: vec3f;

    if (!hit) {
        col = evalStudioEnv(rd, u.light_mode) * 0.64;
    } else {
        let p = ro + rd * t;
        let V = -rd;

        let info = mapHeroDetail(p, true);
        let dHero = info.d;
        let isBench = (p.y <= dHero + 0.001);

        var N = select(calcNormal(p), vec3f(0.0, 1.0, 0.0), isBench);

        if (!isBench) {
            let gScale = select(42.0, 68.0, info.matId > 1.5);
            let gAmp = select(0.11, 0.14, info.matId > 1.5);
            let e = vec3f(0.0025, 0.0, 0.0);
            let exyy = vec3f(e.x, e.y, e.y);
            let eyxy = vec3f(e.y, e.x, e.y);
            let eyyx = vec3f(e.y, e.y, e.x);
            let n0 = fbm3(p * gScale * 0.45) * 0.65 + noise3(p * gScale) * 0.35;
            var gGrad = vec3f(
                (fbm3((p + exyy) * gScale * 0.45) * 0.65 + noise3((p + exyy) * gScale) * 0.35) - n0,
                (fbm3((p + eyxy) * gScale * 0.45) * 0.65 + noise3((p + eyxy) * gScale) * 0.35) - n0,
                (fbm3((p + eyyx) * gScale * 0.45) * 0.65 + noise3((p + eyyx) * gScale) * 0.35) - n0
            ) / e.x;
            gGrad -= N * dot(gGrad, N);
            N = normalize(N + gGrad * gAmp * 0.016);
        } else {
            let bn = noise3(vec3f(p.xz.x * 18.0, p.xz.y * 18.0, 0.5)) - 0.5;
            let bn2 = noise3(vec3f(p.xz.x * 54.0, p.xz.y * 54.0, 1.3)) - 0.5;
            N = normalize(vec3f(bn * 0.012 + bn2 * 0.006, 1.0, (noise3(vec3f(p.xz.x * 18.0 + 7.1, p.xz.y * 18.0, 0.5)) - 0.5) * 0.012));
        }

        var albedo: vec3f;
        var rough: f32;
        var specStrength: f32;
        var dustRim = 0.0;

        if (isBench) {
            let benchTex = fbm3(vec3f(p.xz.x * 1.8, p.xz.y * 1.8, 0.2));
            var benchBase = mix(vec3f(0.17, 0.185, 0.205), vec3f(0.215, 0.23, 0.25), benchTex);
            if (u.light_mode == 1) {
                benchBase = vec3f(mix(0.18, 0.23, benchTex));
            }

            let distCluster = length(p.xz - vec2f(0.02, 0.04));
            let dustNoise = fbm3(vec3f(p.xz.x * 4.5, p.xz.y * 4.5, 3.1));
            let fineDust = noise3(vec3f(p.xz.x * 36.0, p.xz.y * 36.0, 1.7));
            var fallout = smoothstep(1.35 + u.open * 0.18, 0.42, distCluster + (dustNoise - 0.5) * 0.45);
            fallout *= (0.45 + 0.55 * fineDust);
            let siltCol = select(vec3f(0.58, 0.46, 0.32), vec3f(0.46), u.light_mode == 1);

            albedo = mix(benchBase, siltCol, fallout * 0.44);
            rough = mix(0.76, 0.94, fallout * 0.5);
            specStrength = mix(0.20, 0.04, fallout * 0.6);
        } else if (info.matId > 1.5) {
            let nMacro = fbm3(p * 3.4 + vec3f(2.1));
            let nGrain = noise3(p * 48.0);
            let nSpeck = smoothstep(0.80, 0.96, noise3(p * 95.0));

            let siltPale = vec3f(0.64, 0.51, 0.36);
            let siltWarm = vec3f(0.52, 0.38, 0.24);
            let siltDark = vec3f(0.39, 0.27, 0.17);

            albedo = mix(siltWarm, siltPale, clamp(nMacro * 0.78 + nGrain * 0.32, 0.0, 1.0));
            albedo = mix(albedo, siltDark, smoothstep(0.58, 0.95, nGrain) * 0.30);
            albedo = mix(albedo, vec3f(0.72, 0.62, 0.48), nSpeck * 0.18);
            albedo = mix(albedo, vec3f(0.44, 0.30, 0.18), info.freshFrac * 0.45);

            rough = 0.95;
            specStrength = 0.035 + nSpeck * 0.05;
            dustRim = 0.20;
        } else {
            let macroVar = fbm3(p * 2.8 + vec3f(info.clodId * 1.9, 0.4, 1.3));
            let gritPatch = fbm3(p * 11.0 + vec3f(info.clodId * 0.7, 2.3, 4.1));
            let strataCol = sin(p.y * 24.0 + noise3(p * 4.5) * 3.0) * 0.5 + 0.5;
            let microPore = noise3(p * 46.0 + vec3f(3.1));
            let fineDust = noise3(p * 90.0);

            let buffCrust = vec3f(0.58, 0.43, 0.28);
            let ochreMid = vec3f(0.47, 0.32, 0.19);
            let paleDust = vec3f(0.64, 0.50, 0.35);
            let freshInner = vec3f(0.37, 0.24, 0.13);
            let crackUmber = vec3f(0.17, 0.11, 0.07);

            albedo = mix(ochreMid, buffCrust, clamp(macroVar * 0.78 + strataCol * 0.22, 0.0, 1.0));
            albedo *= (0.86 + 0.26 * gritPatch);
            let topDust = smoothstep(0.42, 0.92, N.y) * (0.35 + 0.65 * microPore);
            albedo = mix(albedo, paleDust, topDust * 0.24);

            albedo = mix(albedo, freshInner, info.freshFrac * 0.76);
            albedo *= (0.90 + 0.18 * microPore);

            albedo = mix(albedo, crackUmber, info.crack * 0.68);

            let mica = smoothstep(0.85, 0.98, fineDust);
            albedo = mix(albedo, vec3f(0.72, 0.62, 0.49), mica * 0.10);

            rough = mix(0.93, 0.87, info.freshFrac);
            specStrength = 0.04 + mica * 0.06;
            dustRim = mix(0.16, 0.08, info.freshFrac);
        }

        if (u.light_mode == 1) {
            let lum = dot(albedo, vec3f(0.299, 0.587, 0.114));
            albedo = vec3f(lum);
        }

        var keyDir: vec3f;
        var fillDir: vec3f;
        var rimDir: vec3f;
        var keyCol: vec3f;
        var fillCol: vec3f;
        var rimCol: vec3f;
        var shadowSoft: f32;

        if (u.light_mode == 1) {
            keyDir = normalize(vec3f(-0.56, 0.70, 0.44));
            fillDir = normalize(vec3f(0.70, 0.48, 0.52));
            rimDir = normalize(vec3f(0.15, 0.50, -0.85));
            keyCol = vec3f(1.65);
            fillCol = vec3f(0.52);
            rimCol = vec3f(0.60);
            shadowSoft = 10.0;
        } else if (u.light_mode == 2) {
            keyDir = normalize(vec3f(-0.88, 0.24, 0.41));
            fillDir = normalize(vec3f(0.68, 0.58, 0.44));
            rimDir = normalize(vec3f(0.30, 0.34, -0.89));
            keyCol = vec3f(2.10, 1.80, 1.44);
            fillCol = vec3f(0.36, 0.41, 0.48);
            rimCol = vec3f(0.68, 0.64, 0.58);
            shadowSoft = 14.0;
        } else if (u.light_mode == 3) {
            keyDir = normalize(vec3f(0.12, 0.42, -0.90));
            fillDir = normalize(vec3f(-0.52, 0.55, 0.65));
            rimDir = normalize(vec3f(0.68, 0.46, -0.57));
            keyCol = vec3f(2.15, 1.94, 1.66);
            fillCol = vec3f(0.54, 0.58, 0.64);
            rimCol = vec3f(0.84, 0.78, 0.68);
            shadowSoft = 9.0;
        } else {
            keyDir = normalize(vec3f(-0.58, 0.68, 0.45));
            fillDir = normalize(vec3f(0.72, 0.46, 0.52));
            rimDir = normalize(vec3f(0.18, 0.52, -0.83));
            keyCol = vec3f(1.72, 1.60, 1.42);
            fillCol = vec3f(0.44, 0.50, 0.58);
            rimCol = vec3f(0.68, 0.65, 0.60);
            shadowSoft = 10.0;
        }

        let ao = calcAO(p, N);
        let shKey = calcSoftShadow(p, N, keyDir, shadowSoft);
        let shRim = calcSoftShadow(p, N, rimDir, 7.0);

        let diffKey = orenNayar(N, V, keyDir, rough);
        let diffFill = orenNayar(N, V, fillDir, rough);
        let diffRim = orenNayar(N, V, rimDir, rough);

        let specKey = ggxMicroSpec(N, V, keyDir, rough) * specStrength;
        let specRim = ggxMicroSpec(N, V, rimDir, rough) * specStrength * 0.7;

        var direct = vec3f(0.0);
        direct += (albedo * diffKey + vec3f(specKey)) * keyCol * shKey;
        direct += (albedo * diffFill) * fillCol * (0.48 + 0.52 * ao);
        direct += (albedo * diffRim + vec3f(specRim)) * rimCol * (0.28 + 0.72 * shRim);

        let envN = evalStudioEnv(N, u.light_mode);
        let envR = evalStudioEnv(reflect(-V, N), u.light_mode);
        var ambient = albedo * envN * 0.64 * ao;
        ambient += envR * specStrength * 0.22 * ao;

        if (!isBench) {
            let bounceMask = clamp(-N.y * 0.5 + 0.5, 0.0, 1.0) * smoothstep(0.55, 0.0, p.y);
            let bounceCol = select(vec3f(0.22, 0.17, 0.13), vec3f(0.18), u.light_mode == 1);
            ambient += albedo * bounceCol * bounceMask * ao * 0.55;

            let fresnel = pow(1.0 - max(dot(N, V), 0.0), 3.2);
            let rimLight = clamp(dot(N, keyDir) * 0.5 + 0.5, 0.0, 1.0) * (0.35 + 0.65 * shKey);
            direct += albedo * dustRim * fresnel * rimLight * keyCol * 0.18;
        }

        col = direct + ambient;

        let fog = smoothstep(3.6, 11.5, t);
        let bgCol = evalStudioEnv(rd, u.light_mode) * 0.64;
        col = mix(col, bgCol, fog);
    }

    col *= 0.84;
    col = acesFilm(col);

    let q = fc / u.res;
    let vig = 0.88 + 0.12 * pow(16.0 * q.x * q.y * (1.0 - q.x) * (1.0 - q.y), 0.18);
    col *= vig;

    col = pow(max(col, vec3f(0.0)), vec3f(1.0 / 2.2));

    return vec4f(col, 1.0);
}
