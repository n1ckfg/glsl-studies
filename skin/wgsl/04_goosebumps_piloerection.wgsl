// Goosebumps piloerection
// Ported from skin/lib/04_goosebumps_piloerection.glsl.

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

const PI: f32 = 3.14159265;
const FAR: f32 = 18.0;
const MAT_SKIN: f32 = 1.0;
const MAT_HAIR: f32 = 2.0;
const R_ARM: f32 = 2.60;
const ARM_CY: f32 = -2.05;
const HEX_SCALE: f32 = 5.6;

fn sq(x: f32) -> f32 { return x * x; }
fn sat(x: f32) -> f32 { return clamp(x, 0.0, 1.0); }
fn safePow(x: f32, y: f32) -> f32 { return pow(max(x, 1e-6), y); }
fn safeNorm(v: vec3f) -> vec3f { return v * inverseSqrt(max(dot(v, v), 1e-12)); }

fn smin(a: f32, b: f32, k: f32) -> f32 {
    let h = max(k - abs(a - b), 0.0) / max(k, 1e-6);
    return min(a, b) - h * h * k * 0.25;
}
fn smax(a: f32, b: f32, k: f32) -> f32 { return -smin(-a, -b, k); }

fn hash21(p: vec2f) -> f32 {
    var q = fract(vec3f(p.xyx) * vec3f(0.1031, 0.1030, 0.0973));
    q = q + vec3f(dot(q, q.yzx + 33.33));
    return fract((q.x + q.y) * q.z);
}

fn hash42(p: vec2f) -> vec4f {
    var p4 = fract(vec4f(p.xyxy) * vec4f(0.1031, 0.1030, 0.0973, 0.1099));
    p4 = p4 + vec4f(dot(p4, p4.wzxy + 33.33));
    return fract((p4.xxyz + p4.yzzw) * p4.zywx);
}

fn noise2(p: vec2f) -> f32 {
    let i = floor(p);
    let f = p - i;
    let e = f * f * (3.0 - 2.0 * f);
    let a = hash21(i);
    let b = hash21(i + vec2f(1.0, 0.0));
    let c = hash21(i + vec2f(0.0, 1.0));
    let d = hash21(i + vec2f(1.0, 1.0));
    return mix(mix(a, b, e.x), mix(c, d, e.x), e.y);
}

fn fbm2(p0: vec2f) -> f32 {
    var v = 0.0;
    var a = 0.52;
    var p = p0;
    let rot = mat2x2f(0.80, 0.60, -0.60, 0.80);
    for (var i: i32 = 0; i < 4; i = i + 1) {
        v = v + a * noise2(p);
        p = rot * p * 2.03 + vec2f(9.7, 5.3);
        a = a * 0.48;
    }
    return v;
}

fn phaseNoise(p: vec3f) -> f32 {
    let kx = u32(i32(floor(p.x)));
    let ky = u32(i32(floor(p.y)));
    let kz = u32(i32(floor(p.z)));
    var v = (kx * 2246822519u) ^ (ky * 3266489917u) ^ (kz * 668265263u);
    v = (v ^ (v >> 13u)) * 2246822519u;
    return f32(v >> 8u) / 16777216.0 - 0.5;
}

fn sdRoundBox2(p: vec2f, b: vec2f, r: f32) -> f32 {
    let q = abs(p) - b + vec2f(r);
    return length(max(q, vec2f(0.0))) + min(max(q.x, q.y), 0.0) - r;
}

struct Seg {
    d: f32,
    t: f32,
};

fn sdTaperedSeg(p: vec3f, a: vec3f, b: vec3f, ra: f32, rb: f32) -> Seg {
    let pa = p - a;
    let ba = b - a;
    let baba = max(dot(ba, ba), 1e-8);
    let t = sat(dot(pa, ba) / baba);
    let r = mix(ra, rb, t);
    var res: Seg;
    res.d = length(pa - ba * t) - r;
    res.t = t;
    return res;
}

fn worldToSkin(p: vec3f) -> vec3f {
    let dy = max(p.y - ARM_CY, 0.25);
    let uu = R_ARM * atan2(p.x, dy);
    let v = p.z;
    let h = sqrt(p.x * p.x + dy * dy) - R_ARM;
    return vec3f(uu, v, h);
}

fn specimenPlanSD(uv: vec2f) -> f32 {
    return sdRoundBox2(uv, vec2f(0.96, 0.78), 0.16);
}

fn hexCellToUV(cell: vec2f, rnd: vec4f) -> vec2f {
    let center = vec2f(cell.x + 0.5 * cell.y, 0.8660254 * cell.y);
    let jitter = (rnd.xy - vec2f(0.5)) * 0.44;
    return (center + jitter) / HEX_SCALE;
}

fn uvToBaseHexCell(uv: vec2f) -> vec2f {
    let q = uv * HEX_SCALE;
    let gy = q.y * 1.1547005;
    let gx = q.x - 0.5 * gy;
    return floor(vec2f(gx, gy) + vec2f(0.5));
}

fn hexNeighborOffset(idx: i32) -> vec2f {
    if (idx == 0) { return vec2f(0.0, 0.0); }
    if (idx == 1) { return vec2f(1.0, 0.0); }
    if (idx == 2) { return vec2f(-1.0, 0.0); }
    if (idx == 3) { return vec2f(0.0, 1.0); }
    if (idx == 4) { return vec2f(0.0, -1.0); }
    if (idx == 5) { return vec2f(1.0, -1.0); }
    return vec2f(-1.0, 1.0);
}

fn folliclePilo(rnd: vec4f) -> f32 {
    let p = sat(u.open);
    let staged = sat((p - 0.14 * rnd.y) / 0.86);
    return mix(p, staged, 0.42);
}

struct Foll {
    h: f32,
    domeApex: f32,
    collar: f32,
    pore: f32,
};

fn evalFollicleField(uv: vec2f, edgeMask: f32) -> Foll {
    let baseCell = uvToBaseHexCell(uv);
    var hSum = 0.0;
    var apexMax = 0.0;
    var collarMax = 0.0;
    var poreMax = 0.0;

    for (var i: i32 = 0; i < 7; i = i + 1) {
        let cell = baseCell + hexNeighborOffset(i);
        let rnd = hash42(cell);
        let site = hexCellToUV(cell, rnd);

        let sEdge = smoothstep(-0.02, -0.17, specimenPlanSD(site));
        if (sEdge <= 0.001) { continue; }

        let d = uv - site;
        let r2 = dot(d, d);
        if (r2 > 0.024) { continue; }

        let lp = folliclePilo(rnd);
        let sz = 0.86 + 0.28 * rnd.x;
        let sigma = mix(0.033, 0.047, lp) * sz;
        let invS2 = 1.0 / max(sigma * sigma, 1e-6);

        let gDome = exp(-r2 * invS2);
        let hDome = mix(0.011, 0.059, lp) * sz * sEdge;

        let r = sqrt(max(r2, 1e-8));
        let gCollar = exp(-sq((r - 1.52 * sigma) / (0.50 * sigma)));
        let hCollar = -0.011 * lp * sEdge * gCollar;

        let gPore = exp(-r2 / (0.011 * 0.011));
        let hPore = -0.0052 * sEdge * gPore;

        hSum = hSum + hDome * gDome + hCollar + hPore;
        apexMax = max(apexMax, gDome * lp * sEdge);
        collarMax = max(collarMax, gCollar * lp * sEdge);
        poreMax = max(poreMax, gPore * sEdge);
    }

    var res: Foll;
    res.h = hSum * edgeMask;
    res.domeApex = sat(apexMax * edgeMask);
    res.collar = sat(collarMax * edgeMask);
    res.pore = sat(poreMax * edgeMask);
    return res;
}

fn evalFollicleHeight(uv: vec2f, edgeMask: f32) -> f32 {
    let f = evalFollicleField(uv, edgeMask);
    return f.h;
}

struct Hairs {
    d: f32,
    t: f32,
};

fn evalHairsDist(uvh: vec3f, planSD: f32, dBest: f32) -> Hairs {
    var outT = 0.0;
    let hairLB = max(max(planSD - 0.16, uvh.z - 0.27), -0.04 - uvh.z);
    if (hairLB >= dBest) {
        var r0: Hairs;
        r0.d = dBest;
        r0.t = 0.0;
        return r0;
    }

    let baseCell = uvToBaseHexCell(uvh.xy);
    var dMin = dBest;
    var tBest = 0.0;

    for (var i: i32 = 0; i < 7; i = i + 1) {
        let cell = baseCell + hexNeighborOffset(i);
        let rnd = hash42(cell);
        let site = hexCellToUV(cell, rnd);

        let sEdge = smoothstep(-0.04, -0.18, specimenPlanSD(site));
        if (sEdge <= 0.05) { continue; }

        let dHoriz = uvh.xy - site;
        if (dot(dHoriz, dHoriz) > 0.075) { continue; }

        let lp = folliclePilo(rnd);
        let sz = 0.86 + 0.28 * rnd.x;
        let hRoot = mix(0.011, 0.059, lp) * sz * sEdge - 0.006;

        let az = 1.16 + (rnd.z - 0.5) * 0.42;
        let dirUV = vec2f(cos(az), sin(az));

        let sway = select(0.0, 0.028 * sin(u.time * 1.7 + rnd.w * 6.283) * (0.25 + 0.75 * lp), u.time > 0.0001);
        let elev = mix(0.30, 1.24, lp) + (rnd.w - 0.5) * 0.10 + sway;
        let cosE = cos(elev);
        let sinE = sin(elev);

        let hairLen = (0.165 + 0.055 * rnd.w) * (0.75 + 0.25 * sEdge);

        let p0 = vec3f(site.x, site.y, hRoot);
        let dir1 = vec3f(dirUV.x * cosE, dirUV.y * cosE, sinE);
        let p1 = p0 + dir1 * (hairLen * 0.52);

        let elevTip = max(elev - 0.16, 0.12);
        let dir2 = vec3f(dirUV.x * cos(elevTip), dirUV.y * cos(elevTip), sin(elevTip));
        let p2 = p1 + dir2 * (hairLen * 0.48);

        let s1 = sdTaperedSeg(uvh, p0, p1, 0.0045, 0.0029);
        let s2 = sdTaperedSeg(uvh, p1, p2, 0.0029, 0.0013);

        if (s1.d < dMin) {
            dMin = s1.d;
            tBest = s1.t * 0.52;
        }
        if (s2.d < dMin) {
            dMin = s2.d;
            tBest = 0.52 + s2.t * 0.48;
        }
    }

    outT = tBest;
    var res: Hairs;
    res.d = dMin;
    res.t = outT;
    return res;
}

fn sdSkinSpecimen(p: vec3f, uvh: vec3f, planSD: f32) -> f32 {
    let macroWave = 0.010 * sin(uvh.x * 2.4 + 0.4) * cos(uvh.y * 2.1 - 0.3);
    let edgeMask = smoothstep(0.01, -0.14, planSD);

    var hFoll = 0.0;
    if (edgeMask > 0.0001) {
        hFoll = evalFollicleHeight(uvh.xy, edgeMask);
    }

    let dTop = (uvh.z - (macroWave + hFoll)) * 0.62;
    let dSide = planSD;
    let dSlab = smax(dSide, dTop, 0.048);
    let dBottom = -p.y;
    return smax(dSlab, dBottom, 0.024);
}

fn mapDist(p: vec3f) -> f32 {
    let uvh = worldToSkin(p);
    let planSD = specimenPlanSD(uvh.xy);
    let dSkin = sdSkinSpecimen(p, uvh, planSD);
    let h = evalHairsDist(uvh, planSD, dSkin);
    return h.d;
}

struct ShadeInfo {
    matId: f32,
    hairT: f32,
};

fn mapShadeInfo(p: vec3f) -> ShadeInfo {
    let uvh = worldToSkin(p);
    let planSD = specimenPlanSD(uvh.xy);
    let dSkin = sdSkinSpecimen(p, uvh, planSD);
    let dh = evalHairsDist(uvh, planSD, 1e3);
    var res: ShadeInfo;
    res.matId = select(MAT_SKIN, MAT_HAIR, dh.d <= dSkin + 0.0008);
    res.hairT = dh.t;
    return res;
}

fn calcNormal(p: vec3f) -> vec3f {
    let e = vec2f(0.00075, -0.00075);
    return safeNorm(
        e.xyy * mapDist(p + e.xyy) +
        e.yyx * mapDist(p + e.yyx) +
        e.yxy * mapDist(p + e.yxy) +
        e.xxx * mapDist(p + e.xxx),
    );
}

fn traceSpecimen(ro: vec3f, rd: vec3f, tMax: f32) -> f32 {
    let oc = ro - vec3f(0.0, 0.36, 0.0);
    let b = dot(oc, rd);
    let c = dot(oc, oc) - 1.48 * 1.48;
    let disc = b * b - c;
    if (disc < 0.0) { return -1.0; }
    let sqD = sqrt(max(disc, 0.0));
    var t = max(0.002, -b - sqD);
    let tEnd = min(tMax, -b + sqD);
    if (t > tEnd) { return -1.0; }

    for (var i: i32 = 0; i < 185; i = i + 1) {
        let d = mapDist(ro + rd * t);
        if (d < 0.00038) { return t; }
        t = t + max(0.00030, d * 0.78);
        if (t > tEnd) { break; }
    }
    return -1.0;
}

fn softShadow(p: vec3f, l: vec3f, kSoft: f32) -> f32 {
    var res = 1.0;
    var t = 0.009;
    for (var i: i32 = 0; i < 42; i = i + 1) {
        let d = mapDist(p + l * t);
        res = min(res, clamp(kSoft * d / max(t, 0.004), 0.04, 1.0));
        if (res < 0.05) { break; }
        t = t + clamp(d * 0.78, 0.005, 0.14);
        if (t > 2.2) { break; }
    }
    return sat(res);
}

fn calcAO(p: vec3f, n: vec3f) -> f32 {
    var occ = 0.0;
    var weight = 0.58;
    for (var i: i32 = 1; i <= 4; i = i + 1) {
        let h = 0.012 * f32(i * i);
        let d = mapDist(p + n * h);
        occ = occ + max(0.0, h - d) * weight / max(h, 1e-4);
        weight = weight * 0.56;
    }
    return clamp(1.0 - 0.74 * occ, 0.14, 1.0);
}

struct LightRig {
    keyDir: vec3f,
    keyCol: vec3f,
    fillDir: vec3f,
    fillCol: vec3f,
    rimDir: vec3f,
    rimCol: vec3f,
    envScale: f32,
    ambScale: f32,
    shadowK: f32,
    sssBoost: f32,
};

fn getLightRig(p: vec3f) -> LightRig {
    var r: LightRig;
    if (u.light_mode == 1) {
        r.keyDir = safeNorm(vec3f(-2.5, 4.0, 1.8) - p * 0.18);
        r.keyCol = vec3f(0.92);
        r.fillDir = safeNorm(vec3f(2.8, 2.1, 0.8) - p * 0.15);
        r.fillCol = vec3f(0.28);
        r.rimDir = safeNorm(vec3f(0.3, 1.6, -3.2) - p * 0.12);
        r.rimCol = vec3f(0.26);
        r.envScale = 0.65;
        r.ambScale = 0.18;
        r.shadowK = 7.0;
        r.sssBoost = 0.0;
    } else if (u.light_mode == 2) {
        r.keyDir = safeNorm(vec3f(-4.6, 0.68, 0.85) - p * 0.08);
        r.keyCol = vec3f(2.05, 1.88, 1.68);
        r.fillDir = safeNorm(vec3f(2.5, 1.3, 1.6) - p * 0.10);
        r.fillCol = vec3f(0.17, 0.23, 0.31);
        r.rimDir = safeNorm(vec3f(1.5, 0.55, -2.8) - p * 0.10);
        r.rimCol = vec3f(0.40, 0.44, 0.50);
        r.envScale = 0.48;
        r.ambScale = 0.15;
        r.shadowK = 11.5;
        r.sssBoost = 0.78;
    } else if (u.light_mode == 3) {
        r.keyDir = safeNorm(vec3f(-0.7, 1.15, -3.6) - p * 0.10);
        r.keyCol = vec3f(2.15, 1.84, 1.48);
        r.fillDir = safeNorm(vec3f(-2.2, 2.4, 2.2) - p * 0.12);
        r.fillCol = vec3f(0.24, 0.30, 0.38);
        r.rimDir = safeNorm(vec3f(1.6, 0.90, -2.9) - p * 0.10);
        r.rimCol = vec3f(1.42, 1.25, 1.05);
        r.envScale = 0.58;
        r.ambScale = 0.16;
        r.shadowK = 8.5;
        r.sssBoost = 2.30;
    } else {
        r.keyDir = safeNorm(vec3f(-2.6, 3.6, 1.8) - p * 0.20);
        r.keyCol = vec3f(1.00, 0.94, 0.87);
        r.fillDir = safeNorm(vec3f(2.8, 2.0, 0.5) - p * 0.16);
        r.fillCol = vec3f(0.24, 0.31, 0.40);
        r.rimDir = safeNorm(vec3f(0.4, 1.5, -3.3) - p * 0.14);
        r.rimCol = vec3f(0.56, 0.51, 0.45);
        r.envScale = 0.76;
        r.ambScale = 0.15;
        r.shadowK = 7.5;
        r.sssBoost = 1.0;
    }
    return r;
}

fn studioSky(d: vec3f, p: vec3f, rough: f32) -> vec3f {
    var col = mix(vec3f(0.036, 0.041, 0.052), vec3f(0.23, 0.27, 0.32), smoothstep(-0.22, 0.78, d.y));
    let a = safeNorm(d + vec3f(0.06 * p.x, 0.02 * p.y, 0.06 * p.z));
    let uv = a.xz / max(0.16, a.y);
    let blur = 0.08 + rough * 0.86;

    let keyBox = 1.0 - smoothstep(-blur, blur, max(abs(uv.x + 0.60) - 0.58, abs(uv.y + 0.30) - 0.78));
    let sideStrip = 1.0 - smoothstep(-blur, blur, max(abs(uv.x - 1.24) - 0.17, abs(uv.y - 0.20) - 1.48));
    let negFlag = 1.0 - smoothstep(-blur, blur, max(abs(uv.y - 1.58) - 0.24, abs(uv.x) - 1.65));
    let above = smoothstep(0.04, 0.24, a.y);

    let az = atan2(a.z, a.x + 1e-6);
    let vertBank = exp(-sq((az + 0.90) / (0.10 + rough * 0.50)))
                 * smoothstep(-0.55, -0.12, a.y) * (1.0 - smoothstep(0.42, 0.82, a.y));
    let rimBank = exp(-sq((az - 2.38) / (0.18 + rough * 0.55)))
                * smoothstep(-0.20, 0.02, a.y) * (1.0 - smoothstep(0.48, 0.84, a.y));

    col = col + vec3f(1.50, 1.58, 1.68) * vertBank + vec3f(1.15, 0.96, 0.80) * rimBank;
    col = col * (1.0 - 0.80 * negFlag * above)
        + above * (vec3f(1.80, 1.72, 1.60) * keyBox + vec3f(1.24, 1.48, 1.82) * sideStrip);

    if (u.light_mode == 1) {
        col = vec3f(dot(col, vec3f(0.299, 0.587, 0.114)));
    } else if (u.light_mode == 2) {
        col = col * 0.42;
    } else if (u.light_mode == 3) {
        col = col * 0.40 + vec3f(1.45, 1.18, 0.90) * exp(-sq((az + 1.57) / (0.28 + rough * 0.6))) * smoothstep(-0.1, 0.35, a.y);
    }
    return col;
}

fn ggxSpec(n: vec3f, v: vec3f, l: vec3f, rough: f32) -> f32 {
    let h = safeNorm(v + l);
    let ndl = max(dot(n, l), 0.0);
    let ndv = max(dot(n, v), 0.015);
    let ndh = max(dot(n, h), 0.0);
    let a2 = max(0.006, pow(max(rough, 0.05), 4.0));
    let d = a2 / (PI * sq(ndh * ndh * (a2 - 1.0) + 1.0));
    let vis = ndl / (4.0 * (ndl + 0.15) * (ndv + 0.15));
    return min(4.0, d * vis);
}

struct SkinNorm {
    n: vec3f,
    furrowMask: f32,
};

fn perturbForearmSkinNormal(uv: vec2f, n: vec3f, domeApex: f32, topMask: f32) -> SkinNorm {
    let warp = 0.26 * noise2(uv * 9.5 + vec2f(2.3, -1.7));
    let u1 = (uv.x * 0.86 + uv.y * 0.51) * 34.0 + warp;
    let u2 = (uv.x * 0.86 - uv.y * 0.51) * 31.0 - warp * 0.8;
    let u3 = (uv.x * 0.22 + uv.y * 0.97) * 26.0 + warp * 0.6;

    let fw = max(fwidth(u1), max(fwidth(u2), fwidth(u3)));
    let atten = (1.0 - smoothstep(0.26, 1.05, fw)) * topMask;

    let stretch = 1.0 - 0.58 * domeApex;

    let ph1 = u1 * 2.0 * PI;
    let ph2 = u2 * 2.0 * PI;
    let ph3 = u3 * 2.0 * PI;

    let c1 = 0.5 + 0.5 * cos(ph1);
    let c2 = 0.5 + 0.5 * cos(ph2);
    let c3 = 0.5 + 0.5 * cos(ph3);

    let g1 = pow(max(c1, 1e-4), 4.5);
    let g2 = pow(max(c2, 1e-4), 4.5);
    let g3 = pow(max(c3, 1e-4), 5.0);
    let furrowMask = sat(max(max(g1, g2), 0.72 * g3) * atten * stretch);

    let d1 = -sin(ph1) * pow(max(c1, 1e-4), 3.5);
    let d2 = -sin(ph2) * pow(max(c2, 1e-4), 3.5);
    let d3 = -sin(ph3) * pow(max(c3, 1e-4), 4.0);

    let gradUV = (vec2f(0.86, 0.51) * d1 + vec2f(0.86, -0.51) * d2 + vec2f(0.22, 0.97) * 0.65 * d3)
               * (0.072 * atten * stretch);

    let tU = safeNorm(cross(vec3f(0.0, 0.0, 1.0), n));
    let tV = safeNorm(cross(n, tU));
    var res: SkinNorm;
    res.n = safeNorm(n - tU * gradUV.x - tV * gradUV.y);
    res.furrowMask = furrowMask;
    return res;
}

fn shadeSpecimen(p: vec3f, nGeom: vec3f, rd: vec3f, matId: f32, hairT: f32) -> vec3f {
    let v = -rd;
    let rig = getLightRig(p);
    let shKey = softShadow(p + nGeom * 0.0022, rig.keyDir, rig.shadowK);
    let ao = calcAO(p, nGeom);

    let uvh = worldToSkin(p);
    let planSD = specimenPlanSD(uvh.xy);
    let edgeMask = smoothstep(0.01, -0.14, planSD);

    if (matId == MAT_HAIR) {
        let rootCol = vec3f(0.24, 0.16, 0.10);
        let tipCol = vec3f(0.56, 0.44, 0.28);
        var hairAlbedo = mix(rootCol, tipCol, smoothstep(0.05, 0.95, hairT));

        if (u.light_mode == 1) {
            hairAlbedo = vec3f(mix(0.22, 0.58, hairT));
        }

        let ndlKey = max(dot(nGeom, rig.keyDir), 0.0);
        let wrapK = sat((dot(nGeom, rig.keyDir) + 0.65) / 1.65);
        let wrapF = sat((dot(nGeom, rig.fillDir) + 0.55) / 1.55);

        let cosI = sat(dot(nGeom, v));
        let rimGlow = safePow(1.0 - cosI, 2.0);
        let backTrans = safePow(sat(dot(v, -rig.keyDir + nGeom * 0.30)), 2.2) * 0.85
                      + safePow(sat(dot(v, -rig.rimDir + nGeom * 0.30)), 2.0) * 1.10;

        let transTint = select(vec3f(0.88, 0.70, 0.42), vec3f(0.65), u.light_mode == 1);
        let trans = transTint * (backTrans + 0.35 * rimGlow) * (0.48 + 0.45 * hairT) * (0.65 + 0.55 * rig.sssBoost)
                  * (rig.keyCol * 0.55 + rig.rimCol * 0.95);

        let diff = hairAlbedo * (
            rig.keyCol * wrapK * mix(0.32, 1.0, shKey) +
            rig.fillCol * wrapF +
            rig.rimCol * (0.45 * max(dot(nGeom, rig.rimDir), 0.0)) +
            vec3f(rig.ambScale * 0.85)
        );

        let spec = ggxSpec(nGeom, v, rig.keyDir, 0.28) * shKey * 0.75
                 + ggxSpec(nGeom, v, rig.rimDir, 0.26) * 0.65;
        let specCol = select(vec3f(0.92, 0.80, 0.62), vec3f(0.85), u.light_mode == 1);

        return max(ao * (diff + trans) + specCol * spec * 0.42, vec3f(0.0));
    }

    let foll = evalFollicleField(uvh.xy, edgeMask);
    let domeApex = foll.domeApex;
    let collar = foll.collar;
    let pore = foll.pore;

    let topMask = smoothstep(0.0, -0.09, planSD) * smoothstep(0.35, 0.72, nGeom.y);
    let pn = perturbForearmSkinNormal(uvh.xy, nGeom, domeApex, topMask);
    let furrowMask = pn.furrowMask;
    let n = pn.n;

    let ndlKey = dot(n, rig.keyDir);
    let ndlFill = max(dot(n, rig.fillDir), 0.0);
    let ndlRim = max(dot(n, rig.rimDir), 0.0);
    let cosI = sat(dot(n, v));

    let mottle1 = fbm2(uvh.xy * 3.8 + vec2f(1.7, -2.1));
    let mottle2 = fbm2(uvh.xy * 13.5 + vec2f(-4.2, 3.6));
    var skinBase = mix(vec3f(0.54, 0.36, 0.27), vec3f(0.64, 0.44, 0.34), mottle1);
    skinBase = skinBase * (0.94 + 0.11 * mottle2);

    skinBase = mix(skinBase, vec3f(0.70, 0.53, 0.43), domeApex * 0.26);
    skinBase = mix(skinBase, vec3f(0.56, 0.33, 0.27), collar * 0.22);

    skinBase = skinBase * (1.0 - 0.15 * furrowMask) * (1.0 - 0.28 * pore);

    let sideBevel = smoothstep(-0.08, 0.02, planSD);
    skinBase = mix(skinBase, vec3f(0.56, 0.41, 0.34), sideBevel * 0.32);

    if (u.light_mode == 1) {
        let lum = dot(skinBase, vec3f(0.299, 0.587, 0.114));
        skinBase = vec3f(mix(0.32, 0.74, sat(lum)));
    }

    let wrapKey = vec3f(
        sat((ndlKey + 0.54) / 1.54),
        sat((ndlKey + 0.28) / 1.28),
        sat((ndlKey + 0.14) / 1.14),
    );
    let termBand = exp(-sq((ndlKey - 0.06) / 0.38)) * shKey;
    var sssCol = vec3f(0.76, 0.25, 0.16) * termBand * 0.22 * rig.sssBoost;

    let rimFresnel = safePow(1.0 - cosI, 2.5);
    let backScatter = safePow(sat(dot(v, -rig.keyDir + n * 0.38)), 2.2) * (0.40 + 0.70 * domeApex)
                    + safePow(sat(dot(v, -rig.rimDir + n * 0.38)), 2.2) * (0.40 + 0.65 * domeApex);
    var backTrans = vec3f(0.84, 0.28, 0.16) * (0.24 * backScatter + 0.14 * rimFresnel) * rig.sssBoost
                  * (rig.keyCol * 0.45 + rig.rimCol * 0.85);
    if (u.light_mode == 1) {
        sssCol = vec3f(0.0);
        backTrans = vec3f(0.0);
    }

    let diff = skinBase * (
        rig.keyCol * wrapKey * mix(0.22, 1.0, shKey) +
        rig.fillCol * (0.26 + 0.74 * ndlFill) +
        rig.rimCol * (0.38 * ndlRim) +
        vec3f(rig.ambScale * (0.68 + 0.32 * max(n.y, 0.0)))
    ) + sssCol + backTrans;

    let rough = clamp(0.38 - 0.10 * domeApex + 0.10 * furrowMask + 0.05 * mottle2, 0.20, 0.62);
    let F = 0.028 + 0.972 * safePow(1.0 - cosI, 5.0);
    let refl = reflect(rd, n);
    let env = studioSky(refl, p, rough) * rig.envScale;
    let specDirect = rig.keyCol * 0.56 * ggxSpec(n, v, rig.keyDir, rough) * shKey
                   + rig.fillCol * 0.36 * ggxSpec(n, v, rig.fillDir, rough)
                   + rig.rimCol * 0.55 * ggxSpec(n, v, rig.rimDir, rough);

    return max(ao * diff + F * (env * (0.50 + 0.50 * shKey) + specDirect) * ao, vec3f(0.0));
}

fn shadeBench(p: vec3f, rd: vec3f) -> vec3f {
    let rig = getLightRig(p);
    var baseCol = vec3f(0.23, 0.24, 0.255) * (0.985 + 0.025 * phaseNoise(p * 220.0));
    if (u.light_mode == 1) { baseCol = vec3f(0.25); }
    if (u.light_mode == 2) { baseCol = baseCol * 0.76; }
    if (u.light_mode == 3) { baseCol = baseCol * 0.62; }

    let shRay = softShadow(p + vec3f(0.0, 0.004, 0.0), rig.keyDir, rig.shadowK * 0.80);
    let dNear = mapDist(vec3f(p.x, 0.02, p.z));
    let contactAO = smoothstep(-0.02, 0.25, dNear);
    let sh = mix(0.18, 1.0, shRay * (0.48 + 0.52 * contactAO));

    let r2 = dot(p.xz - vec2f(-0.10, 0.04), p.xz - vec2f(-0.10, 0.04));
    let pool = 0.42 + 0.68 * exp(-0.14 * r2);

    let cosI = sat(-rd.y);
    let F = 0.025 + 0.22 * safePow(1.0 - cosI, 4.0);
    let refl = studioSky(reflect(rd, vec3f(0.0, 1.0, 0.0)), p, 0.65) * rig.envScale * 0.16;

    return max(baseCol * sh * pool + F * refl * sh, vec3f(0.0));
}

fn acesToneMap(x: vec3f) -> vec3f {
    let a = 2.51;
    let b = 0.03;
    let c = 2.43;
    let d = 0.59;
    let e = 0.14;
    return clamp((x * (a * x + b)) / max(x * (c * x + d) + e, vec3f(1e-5)), vec3f(0.0), vec3f(1.0));
}

fn renderSample(offset: vec2f, fc: vec2f) -> vec3f {
    var eye: vec3f;
    var at: vec3f;
    var focal: f32;
    if (u.cam_mode == 1) {
        eye = vec3f(0.62, 0.90, 0.88);
        at = vec3f(0.02, 0.54, 0.02);
        focal = 4.55;
    } else {
        eye = vec3f(1.66, 1.72, 2.02);
        at = vec3f(0.0, 0.34, 0.02);
        focal = 2.95;
    }

    let fwd = safeNorm(at - eye);
    let right = safeNorm(cross(fwd, vec3f(0.0, 1.0, 0.0)));
    let up = cross(right, fwd);

    let res = max(u.res, vec2f(1.0));
    let uv = (2.0 * (fc + offset) - res) / min(res.y, res.x * 0.75);
    let rd = safeNorm(focal * fwd + uv.x * right + uv.y * up);

    var tBench = FAR;
    if (rd.y < -0.0015) { tBench = min(FAR, -eye.y / rd.y); }
    let tHit = traceSpecimen(eye, rd, tBench);

    if (tHit > 0.0) {
        let p = eye + rd * tHit;
        let n = calcNormal(p);
        let info = mapShadeInfo(p);
        return shadeSpecimen(p, n, rd, info.matId, info.hairT);
    }

    if (tBench < FAR) {
        let pBench = eye + rd * tBench;
        let bench = shadeBench(pBench, rd);
        let fog = smoothstep(3.6, 13.5, tBench);
        let bg = vec3f(0.085, 0.095, 0.11) * select(1.0, 0.55, u.light_mode == 3);
        return mix(bench, bg, fog);
    }

    let bg = mix(vec3f(0.08, 0.09, 0.105), vec3f(0.14, 0.155, 0.175), sat(rd.y * 1.5 + 0.2));
    return bg * select(1.0, 0.55, u.light_mode == 3);
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4f) -> @location(0) vec4f {
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    let c0 = renderSample(vec2f(-0.24, 0.18), fc);
    let c1 = renderSample(vec2f(0.24, -0.18), fc);
    let linear = max(0.5 * (c0 + c1), vec3f(0.0));
    let mapped = acesToneMap(linear * 0.90);
    var srgb = pow(max(mapped, vec3f(1e-6)), vec3f(1.0 / 2.2));
    srgb = clamp(srgb, vec3f(0.0), vec3f(1.0));
    if (u.light_mode == 1) {
        srgb = vec3f(dot(srgb, vec3f(0.2126, 0.7152, 0.0722)));
    }
    return vec4f(srgb, 1.0);
}
