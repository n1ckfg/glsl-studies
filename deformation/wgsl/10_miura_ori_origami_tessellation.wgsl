// Miura-ori origami tessellation
// Ported from deformation/lib/10_miura_ori_origami_tessellation.glsl.
// The standard Uniforms block supplies grayscale and macro modes; this study
// already uses uOpen/uLightMode/uCamMode semantics internally.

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

fn finish(c: vec3f) -> vec4f {
    var col = c;
    if (u.light_mode == 1) {
        let g = dot(col, vec3f(0.299, 0.587, 0.114));
        col = vec3f(g);
    }
    return vec4f(col, 1.0);
}

const PI: f32 = 3.14159265359;
const NX: i32 = 6;
const NZ: i32 = 6;
const FACET_A: f32 = 0.46;
const FACET_B: f32 = 0.46;
const GAMMA: f32 = 1.18682389;
const HALF_THICK: f32 = 0.0115;
const SHEET_Y_BASE: f32 = HALF_THICK + 0.0005;

struct MiuraParams {
    Lx: f32,
    H: f32,
    V: f32,
    Lz: f32,
    cDot: f32,
    invDet: f32,
    halfWx: f32,
    halfWz: f32,
};

var<private> gM: MiuraParams = MiuraParams(0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0);

fn initMiura(openParam: f32) {
    let o = clamp(openParam, 0.0, 1.0);
    let theta = mix(1.345, 0.365, o);
    let sg = sin(GAMMA);
    let cg = cos(GAMMA);
    let st = sin(theta);
    let ct = cos(theta);

    let sinEta = st * sg;
    let cosEta = sqrt(max(1.0 - sinEta * sinEta, 1e-6));

    gM.Lx = FACET_B * cosEta;
    gM.H = FACET_B * sinEta;
    gM.V = FACET_A * cg / cosEta;
    gM.Lz = FACET_A * ct * sg / cosEta;

    gM.cDot = FACET_A * FACET_B * cg;
    let det = (FACET_A * FACET_B * sg);
    gM.invDet = 1.0 / (det * det);

    gM.halfWx = 0.5 * (f32(NX) * gM.Lx + gM.V);
    gM.halfWz = 0.5 * (f32(NZ) * gM.Lz);
}

fn distSqSegment(q: vec3f, e: vec3f, invLenSq: f32) -> f32 {
    let t = clamp(dot(q, e) * invLenSq, 0.0, 1.0);
    let d = q - e * t;
    return dot(d, d);
}

struct FacetHit {
    dist: f32,
    side: f32,
    uv: vec2f,
    sheetUV: vec2f,
    nFacet: vec3f,
    uDir: vec3f,
    vDir: vec3f,
    fi: i32,
    fj: i32,
    outerEdge: f32,
};

fn evalFacetDistSq(p: vec3f, fi: i32, fj: i32,
                   outSide: ptr<function, f32>, outUV: ptr<function, vec2f>, outN: ptr<function, vec3f>) -> f32 {
    let fFi = f32(fi);
    let fFj = f32(fj);
    let iMod = f32(fi & 1);
    let jMod = f32(fj & 1);
    let si = select(-1.0, 1.0, iMod < 0.5);
    let sj = select(-1.0, 1.0, jMod < 0.5);

    let O = vec3f(
        fFi * gM.Lx + jMod * gM.V - gM.halfWx,
        SHEET_Y_BASE + iMod * gM.H,
        fFj * gM.Lz - gM.halfWz);

    let uu = vec3f(gM.Lx, si * gM.H, 0.0);
    let vv = vec3f(sj * gM.V, 0.0, gM.Lz);

    let nRaw = vec3f(-si * gM.H * gM.Lz, gM.Lx * gM.Lz, si * sj * gM.H * gM.V);
    *outN = normalize(nRaw);

    let q = p - O;
    *outSide = dot(q, *outN);

    let qu = dot(q, uu);
    let qv = dot(q, vv);
    let c = sj * gM.cDot;
    let a2 = FACET_A * FACET_A;
    let b2 = FACET_B * FACET_B;

    let alpha = (a2 * qu - c * qv) * gM.invDet;
    let beta = (b2 * qv - c * qu) * gM.invDet;

    *outUV = clamp(vec2f(alpha, beta), vec2f(0.0), vec2f(1.0));

    if (alpha >= 0.0 && alpha <= 1.0 && beta >= 0.0 && beta <= 1.0) {
        return *outSide * *outSide;
    }

    var d2 = 1e9;
    let invB2 = 1.0 / b2;
    let invA2 = 1.0 / a2;

    if (alpha < 0.0) {
        d2 = min(d2, distSqSegment(q, vv, invA2));
    } else if (alpha > 1.0) {
        d2 = min(d2, distSqSegment(q - uu, vv, invA2));
    }
    if (beta < 0.0) {
        d2 = min(d2, distSqSegment(q, uu, invB2));
    } else if (beta > 1.0) {
        d2 = min(d2, distSqSegment(q - vv, uu, invB2));
    }
    return d2;
}

fn sdSheetBox(p: vec3f) -> f32 {
    let pad = 0.06;
    let bMin = vec3f(-gM.halfWx - HALF_THICK - pad, -0.02, -gM.halfWz - HALF_THICK - pad);
    let bMax = vec3f(gM.halfWx + HALF_THICK + pad, SHEET_Y_BASE + gM.H + HALF_THICK + pad, gM.halfWz + HALF_THICK + pad);
    let c = 0.5 * (bMin + bMax);
    let e = 0.5 * (bMax - bMin);
    let d = abs(p - c) - e;
    return length(max(d, vec3f(0.0))) + min(max(d.x, max(d.y, d.z)), 0.0);
}

fn mapHero(p: vec3f) -> f32 {
    let dBox = sdSheetBox(p);
    if (dBox > 0.24) { return dBox; }

    let zLocal = p.z + gM.halfWz;
    let j0 = clamp(i32(floor(zLocal / gM.Lz)), 0, NZ - 1);

    let tz = clamp((zLocal - f32(j0) * gM.Lz) / gM.Lz, 0.0, 1.0);
    let xShift = select((1.0 - tz) * gM.V, tz * gM.V, (j0 & 1) == 0);
    let xLocal = p.x + gM.halfWx - xShift;
    let i0 = clamp(i32(floor(xLocal / gM.Lx)), 0, NX - 1);

    let iMin = max(0, i0 - 1);
    let iMax = min(NX - 1, i0 + 1);
    let jMin = max(0, j0 - 1);
    let jMax = min(NZ - 1, j0 + 1);

    var minD2 = 1e9;

    for (var fj: i32 = jMin; fj <= jMax; fj = fj + 1) {
        for (var fi: i32 = iMin; fi <= iMax; fi = fi + 1) {
            var tmpSide = 0.0;
            var tmpUV = vec2f(0.0);
            var tmpN = vec3f(0.0);
            let d2 = evalFacetDistSq(p, fi, fj, &tmpSide, &tmpUV, &tmpN);
            minD2 = min(minD2, d2);
        }
    }

    return sqrt(minD2) - HALF_THICK;
}

fn queryHeroSurface(p: vec3f) -> FacetHit {
    var hit: FacetHit;
    hit.dist = 1e9;
    hit.side = 0.0;
    hit.uv = vec2f(0.5);
    hit.sheetUV = vec2f(0.0);
    hit.nFacet = vec3f(0.0, 1.0, 0.0);
    hit.uDir = vec3f(1.0, 0.0, 0.0);
    hit.vDir = vec3f(0.0, 0.0, 1.0);
    hit.fi = 0;
    hit.fj = 0;
    hit.outerEdge = 1.0;

    let zLocal = p.z + gM.halfWz;
    let j0 = clamp(i32(floor(zLocal / gM.Lz)), 0, NZ - 1);
    let tz = clamp((zLocal - f32(j0) * gM.Lz) / gM.Lz, 0.0, 1.0);
    let xShift = select((1.0 - tz) * gM.V, tz * gM.V, (j0 & 1) == 0);
    let xLocal = p.x + gM.halfWx - xShift;
    let i0 = clamp(i32(floor(xLocal / gM.Lx)), 0, NX - 1);

    let iMin = max(0, i0 - 1);
    let iMax = min(NX - 1, i0 + 1);
    let jMin = max(0, j0 - 1);
    let jMax = min(NZ - 1, j0 + 1);

    var minD2 = 1e9;
    for (var fj: i32 = jMin; fj <= jMax; fj = fj + 1) {
        for (var fi: i32 = iMin; fi <= iMax; fi = fi + 1) {
            var side = 0.0;
            var uv = vec2f(0.0);
            var nF = vec3f(0.0);
            let d2 = evalFacetDistSq(p, fi, fj, &side, &uv, &nF);
            if (d2 < minD2) {
                minD2 = d2;
                hit.side = side;
                hit.uv = uv;
                hit.nFacet = nF;
                hit.fi = fi;
                hit.fj = fj;
            }
        }
    }

    hit.dist = sqrt(minD2) - HALF_THICK;
    hit.sheetUV = vec2f(f32(hit.fi) + hit.uv.x, f32(hit.fj) + hit.uv.y);

    let si = select(-1.0, 1.0, (hit.fi & 1) == 0);
    let sj = select(-1.0, 1.0, (hit.fj & 1) == 0);
    hit.uDir = normalize(vec3f(gM.Lx, si * gM.H, 0.0));
    hit.vDir = normalize(vec3f(sj * gM.V, 0.0, gM.Lz));

    let dOutX = min(hit.sheetUV.x, f32(NX) - hit.sheetUV.x);
    let dOutZ = min(hit.sheetUV.y, f32(NZ) - hit.sheetUV.y);
    hit.outerEdge = min(dOutX, dOutZ);

    return hit;
}

fn mapScene(p: vec3f) -> f32 {
    return min(p.y, mapHero(p));
}

fn calcNormalHero(p: vec3f) -> vec3f {
    let e = 0.00075;
    let k = vec2f(1.0, -1.0);
    return normalize(
        k.xyy * mapHero(p + k.xyy * e) +
        k.yyx * mapHero(p + k.yyx * e) +
        k.yxy * mapHero(p + k.yxy * e) +
        k.xxx * mapHero(p + k.xxx * e));
}

fn calcSoftShadow(ro: vec3f, rd: vec3f, tMax: f32, k: f32) -> f32 {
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
    for (var i: i32 = 1; i <= 5; i = i + 1) {
        let h = 0.015 + 0.052 * f32(i * i) / 25.0;
        let d = mapScene(p + n * h);
        occ += (h - d) * sca;
        sca *= 0.74;
    }
    return clamp(1.0 - 3.3 * occ, 0.06, 1.0);
}

fn hash21(p0: vec2f) -> f32 {
    var p = fract(p0 * vec2f(234.34, 435.345));
    p = p + vec2f(dot(p, p + 34.23));
    return fract(p.x * p.y);
}

fn vnoise(p: vec2f) -> f32 {
    let i = floor(p);
    let f = fract(p);
    let uu = f * f * (3.0 - 2.0 * f);
    let a = hash21(i);
    let b = hash21(i + vec2f(1.0, 0.0));
    let c = hash21(i + vec2f(0.0, 1.0));
    let d = hash21(i + vec2f(1.0, 1.0));
    return mix(mix(a, b, uu.x), mix(c, d, uu.x), uu.y);
}

fn fbmPaper(p_in: vec2f) -> f32 {
    var v = 0.0;
    var a = 0.5;
    let rot = mat2x2f(0.80, -0.60, 0.60, 0.80);
    var p = p_in;
    for (var i: i32 = 0; i < 4; i = i + 1) {
        v += a * vnoise(p);
        p = rot * p * 2.07 + vec2f(13.7, 29.1);
        a *= 0.5;
    }
    return v;
}

fn paperHeight(uv: vec2f) -> f32 {
    let fine = fbmPaper(uv * 28.0);
    let laid = sin(uv.x * 190.0 + fine * 2.8) * 0.15 + sin(uv.y * 55.0 + fine * 1.5) * 0.10;
    let tooth = vnoise(uv * 95.0) * 0.35;
    return fine * 0.65 + tooth + laid * 0.20;
}

fn evalStudioEnv(rd: vec3f, mode: i32) -> vec3f {
    let y = clamp(rd.y, -1.0, 1.0);
    let skyLow = select(vec3f(0.075, 0.082, 0.095), vec3f(0.09), mode == 1);
    let skyHigh = select(vec3f(0.18, 0.20, 0.23), vec3f(0.22), mode == 1);
    var col = mix(skyLow, skyHigh, smoothstep(-0.15, 0.65, y));

    let overhead = smoothstep(0.62, 0.92, rd.y) * smoothstep(0.75, 0.25, abs(rd.x));
    let overCol = select(vec3f(1.12, 1.10, 1.06), vec3f(1.15), mode == 1);
    col += overCol * overhead * 0.72;

    var keyBoxDir = normalize(vec3f(0.68, 0.58, 0.44));
    if (mode == 2) { keyBoxDir = normalize(vec3f(0.92, 0.24, 0.30)); }
    if (mode == 3) { keyBoxDir = normalize(vec3f(-0.55, 0.42, -0.72)); }
    let keyBox = smoothstep(0.76, 0.95, dot(rd, keyBoxDir));
    let keyBoxCol = select(
        select(select(vec3f(1.48, 1.40, 1.28), vec3f(1.65, 1.48, 1.28), mode == 3),
               vec3f(1.55, 1.38, 1.16), mode == 2),
        vec3f(1.45), mode == 1);
    col += keyBoxCol * keyBox * 0.95;

    let fillBoxDir = normalize(vec3f(-0.78, 0.35, 0.52));
    let fillBox = smoothstep(0.78, 0.94, dot(rd, fillBoxDir));
    let fillCol = select(vec3f(0.48, 0.56, 0.68), vec3f(0.55), mode == 1);
    col += fillCol * fillBox * 0.45;

    let negFlag1 = normalize(vec3f(-0.62, 0.12, -0.78));
    let negFlag2 = normalize(vec3f(0.82, 0.08, -0.56));
    let flagMask = max(
        smoothstep(0.72, 0.88, dot(rd, negFlag1)),
        smoothstep(0.76, 0.90, dot(rd, negFlag2)));
    col *= mix(1.0, 0.18, flagMask);

    return col;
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
    initMiura(u.open);

    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    let uv = (fc - 0.5 * u.res) / u.res.y;

    var ro: vec3f;
    var ta: vec3f;
    var fl: f32;
    if (u.cam_mode == 1) {
        let vx = gM.Lx * 0.85;
        let vz = gM.Lz * 1.15;
        ta = vec3f(vx, SHEET_Y_BASE + gM.H * 0.44, vz);
        ro = ta + vec3f(0.92, 0.66, 1.08);
        fl = 2.35;
    } else {
        ta = vec3f(0.0, SHEET_Y_BASE + gM.H * 0.36, 0.0);
        ro = vec3f(2.35, 1.78, 2.68);
        fl = 2.15;
    }

    let ww = normalize(ta - ro);
    let uu = normalize(cross(ww, vec3f(0.0, 1.0, 0.0)));
    let vv = cross(uu, ww);
    let rd = normalize(uu * uv.x + vv * uv.y + ww * fl);

    var t = 0.0;
    let tMax = 18.0;
    var hit = false;
    for (var i: i32 = 0; i < 144; i = i + 1) {
        let p = ro + rd * t;
        let d = mapScene(p);
        if (d < 0.0004) { hit = true; break; }
        t += d * 0.75;
        if (t > tMax) { break; }
    }

    var col: vec3f;
    if (!hit) {
        col = evalStudioEnv(rd, u.light_mode);
        col *= mix(1.0, 0.72, smoothstep(0.25, 1.25, length(uv)));
    } else {
        let p = ro + rd * t;
        let dHero = mapHero(p);
        let isBench = (p.y <= dHero + 0.001);

        var keyDir: vec3f;
        var keyCol: vec3f;
        var fillDir: vec3f;
        var fillCol: vec3f;
        var rimDir: vec3f;
        var rimCol: vec3f;
        var shadowK = 14.0;
        if (u.light_mode == 1) {
            keyDir = normalize(vec3f(0.68, 0.54, 0.49));
            keyCol = vec3f(1.95);
            fillDir = normalize(vec3f(-0.72, 0.42, 0.55));
            fillCol = vec3f(0.28);
            rimDir = normalize(vec3f(-0.35, 0.52, -0.78));
            rimCol = vec3f(0.45);
            shadowK = 15.0;
        } else if (u.light_mode == 2) {
            keyDir = normalize(vec3f(0.92, 0.24, 0.31));
            keyCol = vec3f(3.05, 2.70, 2.26);
            fillDir = normalize(vec3f(-0.68, 0.55, 0.48));
            fillCol = vec3f(0.32, 0.38, 0.48);
            rimDir = normalize(vec3f(-0.45, 0.32, -0.83));
            rimCol = vec3f(0.55, 0.60, 0.68);
            shadowK = 18.0;
        } else if (u.light_mode == 3) {
            keyDir = normalize(vec3f(-0.52, 0.46, -0.72));
            keyCol = vec3f(2.95, 2.58, 2.15);
            fillDir = normalize(vec3f(0.60, 0.52, 0.61));
            fillCol = vec3f(0.44, 0.50, 0.58);
            rimDir = normalize(vec3f(0.20, 0.85, -0.48));
            rimCol = vec3f(0.75, 0.72, 0.66);
            shadowK = 16.0;
        } else {
            keyDir = normalize(vec3f(0.72, 0.50, 0.48));
            keyCol = vec3f(2.05, 1.92, 1.74);
            fillDir = normalize(vec3f(-0.74, 0.44, 0.51));
            fillCol = vec3f(0.26, 0.32, 0.42);
            rimDir = normalize(vec3f(-0.32, 0.54, -0.78));
            rimCol = vec3f(0.52, 0.56, 0.62);
            shadowK = 15.0;
        }

        if (isBench) {
            let N = vec3f(0.0, 1.0, 0.0);
            let grain = fbmPaper(p.xz * 2.6) * 0.5 + vnoise(p.xz * 18.0) * 0.5;
            let benchAlbedo = select(
                vec3f(0.135, 0.140, 0.148) + vec3f(0.016, 0.015, 0.014) * (grain - 0.5),
                vec3f(0.145 + 0.018 * (grain - 0.5)),
                u.light_mode == 1);

            let sh = calcSoftShadow(p + N * 0.014, keyDir, 6.0, shadowK);
            let ao = calcAO(p, N);

            let ndlKey = max(dot(N, keyDir), 0.0);
            let ndlFill = max(dot(N, fillDir), 0.0);
            let ndlRim = max(dot(N, rimDir), 0.0);

            let diff = benchAlbedo * (
                keyCol * ndlKey * sh +
                fillCol * ndlFill * (0.45 + 0.55 * ao) +
                rimCol * ndlRim * 0.35 * ao);

            let R = reflect(rd, N);
            let fres = pow(1.0 - max(dot(N, -rd), 0.0), 5.0);
            let envSpec = evalStudioEnv(R, u.light_mode) * mix(0.03, 0.18, fres) * (0.35 + 0.65 * sh) * ao;

            let sheetProx = exp(-sdSheetBox(p) * 3.8);
            let bounceCol = select(vec3f(0.075, 0.070, 0.062), vec3f(0.06), u.light_mode == 1);

            col = diff + envSpec + benchAlbedo * bounceCol * sheetProx * (1.0 - ao * 0.5);

            let distFade = smoothstep(5.5, 14.5, length(p.xz));
            col = mix(col, evalStudioEnv(rd, u.light_mode), distFade);
        } else {
            let Ngeom = calcNormalHero(p);
            let fh = queryHeroSurface(p);

            let alignFacet = abs(dot(Ngeom, fh.nFacet));
            let isCutEdge = (fh.outerEdge < 0.038) && (alignFacet < 0.62);
            let isTopFace = (fh.side >= 0.0);

            let pUV = fh.sheetUV;
            let h0 = paperHeight(pUV);
            let epsUV = 0.0022;
            let hx = paperHeight(pUV + vec2f(epsUV, 0.0)) - h0;
            let hy = paperHeight(pUV + vec2f(0.0, epsUV)) - h0;

            let dU0 = fh.uv.x;
            let dU1 = 1.0 - fh.uv.x;
            let dV0 = fh.uv.y;
            let dV1 = 1.0 - fh.uv.y;

            var distCreaseU = 1.0;
            if (fh.fi > 0) { distCreaseU = min(distCreaseU, dU0); }
            if (fh.fi < NX - 1) { distCreaseU = min(distCreaseU, dU1); }

            var distCreaseV = 1.0;
            if (fh.fj > 0) { distCreaseV = min(distCreaseV, dV0); }
            if (fh.fj < NZ - 1) { distCreaseV = min(distCreaseV, dV1); }

            let dCrease = min(distCreaseU, distCreaseV);
            let scoreLine = exp(-dCrease * 72.0);
            let scoreBevel = exp(-dCrease * 24.0);

            var N = Ngeom;
            if (!isCutEdge) {
                let bumpAmt = 0.22;
                let fiberGrad = fh.uDir * (hx * bumpAmt) + fh.vDir * (hy * bumpAmt);

                let signU = select(1.0, -1.0, dU0 < dU1);
                let signV = select(1.0, -1.0, dV0 < dV1);
                let creaseGradU = exp(-distCreaseU * 62.0) * smoothstep(0.0, 0.012, distCreaseU) * signU;
                let creaseGradV = exp(-distCreaseV * 62.0) * smoothstep(0.0, 0.012, distCreaseV) * signV;
                let scoreGrad = (fh.uDir * creaseGradU + fh.vDir * creaseGradV) * 0.24;

                N = normalize(Ngeom - fiberGrad - scoreGrad);
            } else {
                let edgeFib = vnoise(vec2f(pUV.x + pUV.y, fh.side * 90.0) * 24.0) - 0.5;
                N = normalize(Ngeom + fh.nFacet * edgeFib * 0.26);
            }

            let mottling = fbmPaper(pUV * 3.8) - 0.5;
            let fleck = smoothstep(0.82, 0.95, vnoise(pUV * 74.0));

            let ivoryCol = vec3f(0.84, 0.79, 0.70)
                         + vec3f(0.048, 0.042, 0.034) * mottling
                         + vec3f(0.044, 0.038, 0.030) * (h0 - 0.5)
                         - vec3f(0.085, 0.078, 0.065) * fleck * 0.55;

            let slateCol = vec3f(0.22, 0.31, 0.42)
                         + vec3f(0.030, 0.034, 0.040) * mottling
                         + vec3f(0.028, 0.032, 0.038) * (h0 - 0.5)
                         + vec3f(0.045, 0.050, 0.056) * fleck * 0.40;

            let coreMix = smoothstep(-HALF_THICK * 0.65, HALF_THICK * 0.65, fh.side);
            let coreFiber = vnoise(vec2f((pUV.x + pUV.y) * 55.0, fh.side * 140.0));
            var edgeCol = mix(
                vec3f(0.32, 0.39, 0.46),
                vec3f(0.79, 0.74, 0.66),
                coreMix);
            let centerCore = exp(-pow(fh.side / (HALF_THICK * 0.55), 2.0));
            edgeCol = mix(edgeCol, vec3f(0.85, 0.81, 0.74) * (0.86 + 0.24 * coreFiber), centerCore * 0.68);

            var albedo = select(select(slateCol, ivoryCol, isTopFace), edgeCol, isCutEdge);

            if (!isCutEdge) {
                let creaseTint = select(vec3f(0.30, 0.39, 0.49), vec3f(0.90, 0.86, 0.78), isTopFace);
                albedo = mix(albedo, creaseTint, scoreLine * 0.20);
                albedo *= (1.0 - scoreBevel * 0.11);
            }

            if (u.light_mode == 1) {
                var lum = select(select(0.34, 0.72, isTopFace), mix(0.42, 0.70, coreMix), isCutEdge);
                lum += 0.042 * mottling + 0.036 * (h0 - 0.5) - scoreBevel * 0.09;
                albedo = vec3f(clamp(lum, 0.16, 0.84));
            }

            let sh = calcSoftShadow(p + Ngeom * 0.014, keyDir, 5.5, shadowK);
            let ao = calcAO(p, Ngeom);
            let creaseAO = ao * (1.0 - scoreBevel * 0.24);

            let V = -rd;
            let ndlKey = max(dot(N, keyDir), 0.0);
            let ndlFill = max(dot(N, fillDir), 0.0);
            let ndlRim = max(dot(N, rimDir), 0.0);

            let ndv = max(dot(N, V), 0.0);
            let paperSheen = pow(1.0 - ndv, 3.0) * 0.16;

            let direct = keyCol * ndlKey * sh;
            let fill = fillCol * (ndlFill * 0.85 + 0.15) * (0.18 + 0.82 * creaseAO);
            let rim = rimCol * ndlRim * (0.20 + 0.80 * paperSheen) * creaseAO;

            let envDiff = evalStudioEnv(N, u.light_mode) * (0.08 + 0.18 * creaseAO * creaseAO);
            let Hkey = normalize(keyDir + V);
            let spec = pow(max(dot(N, Hkey), 0.0), 26.0) * 0.065 * sh;

            let backLight = pow(clamp(dot(V, -keyDir), 0.0, 1.0), 3.0);
            let sssAmt = select(0.04, 0.28, u.light_mode == 3);
            let sssTint = select(vec3f(0.95, 0.80, 0.58), vec3f(0.55), u.light_mode == 1);
            let sss = sssTint * keyCol * (backLight * 0.65 + max(dot(-N, keyDir), 0.0) * 0.35) * sssAmt * (0.25 + 0.75 * creaseAO);

            let downMask = clamp(-N.y * 0.5 + 0.5, 0.0, 1.0);
            let benchBounce = select(vec3f(0.08, 0.085, 0.095), vec3f(0.08), u.light_mode == 1) * downMask * creaseAO;

            let valleyBounce = select(vec3f(0.065, 0.056, 0.046), vec3f(0.045), u.light_mode == 1) * (1.0 - sh) * (0.22 + 0.78 * creaseAO);

            col = albedo * (direct + fill + rim + envDiff + benchBounce + valleyBounce)
                + keyCol * spec
                + sss * albedo;
        }
    }

    col *= 0.76;
    col = acesToneMap(col);
    col = pow(col, vec3f(1.0 / 2.2));

    return finish(col);
}
