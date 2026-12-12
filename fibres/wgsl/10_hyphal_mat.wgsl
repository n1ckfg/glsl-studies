// Hyphal mat
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-fibres-lib-10-hyphal-mat
// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Ported from fibres/lib/10_hyphal_mat.glsl. Reference camera and hero light
// values come from fibres/README.md.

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
const TAU: f32 = 6.28318530718;
const SEED: f32 = 0.0;
const INTERNAL: f32 = 0.90;

fn hash12(p: vec2f) -> f32 {
    var q = fract(vec3f(p.xyx) * 0.1031);
    q = q + vec3f(dot(q, q.yzx + 33.33));
    return fract((q.x + q.y) * q.z);
}

fn hash33(q0: vec3f) -> vec3f {
    var q = fract(q0 * vec3f(0.1031, 0.1030, 0.0973));
    q = q + vec3f(dot(q, q.yxz + 33.33));
    return fract((q.xxy + q.yxx) * q.zyx);
}

fn smin(a: f32, b: f32, k: f32) -> f32 {
    let h = clamp(0.5 + 0.5 * (b - a) / k, 0.0, 1.0);
    return mix(b, a, h) - k * h * (1.0 - h);
}

fn hyphaEdge(
    p: vec3f,
    a: vec3f,
    b: vec3f,
    bow: vec3f,
    rA: f32,
    rB: f32,
    tanD: ptr<function, vec3f>,
    uOut: ptr<function, f32>,
) -> f32 {
    let ab = b - a;
    let ab2 = max(dot(ab, ab), 1e-6);
    let uu = clamp(dot(p - a, ab) / ab2, 0.0, 1.0);
    let arch = 4.0 * uu * (1.0 - uu);
    let c = mix(a, b, uu) + bow * arch;
    let dc = ab + bow * (4.0 * (1.0 - 2.0 * uu));
    *tanD = normalize(dc + vec3f(1e-6));
    *uOut = uu;
    let r = mix(rA, rB, uu);
    return length(p - c) - r;
}

fn nodePos(ij: vec2f, layer: i32, seed: f32) -> vec3f {
    let cell = select(select(0.22, 0.25, layer == 1), 0.29, layer == 0);
    let yBase = select(select(-0.21, -0.05, layer == 1), 0.11, layer == 0);
    let h = hash33(vec3f(ij + f32(layer) * 19.3, seed * 7.1 + f32(layer) * 3.7));
    let xz = (ij + vec2f(0.18) + 0.64 * h.xz) * cell;
    let dome = -0.045 * dot(xz, xz);
    let y = yBase + (h.y - 0.5) * 0.095 + dome;
    return vec3f(xz.x, y, xz.y);
}

fn matMaskSDF(p: vec3f) -> f32 {
    let rXZ = length(p.xz) - 1.04;
    let ySlab = max(p.y - 0.26, -0.34 - p.y);
    return max(rXZ, ySlab);
}

fn evalStratum(p: vec3f, layer: i32, seed: f32, bestTan: ptr<function, vec3f>, septaOut: ptr<function, f32>) -> f32 {
    let cell = select(select(0.22, 0.25, layer == 1), 0.29, layer == 0);
    let yBase = select(select(-0.21, -0.05, layer == 1), 0.11, layer == 0);
    *bestTan = vec3f(1.0, 0.0, 0.0);
    *septaOut = 0.0;

    let dy = abs(p.y - yBase);
    if (dy > 0.22) { return dy - 0.14; }

    let baseIJ = floor(p.xz / cell);
    var dLayer = 1e5;
    let rBase = select(select(0.0125, 0.0140, layer == 1), 0.0155, layer == 0);
    let kJoin = 0.014;

    for (var oz: i32 = -1; oz <= 1; oz = oz + 1) {
        for (var ox: i32 = -1; ox <= 1; ox = ox + 1) {
            let ij = baseIJ + vec2f(f32(ox), f32(oz));
            let n0 = nodePos(ij, layer, seed);
            let d0 = p.xz - n0.xz;
            if (dot(d0, d0) > (cell * 1.95) * (cell * 1.95)) { continue; }
            if (length(n0.xz) > 0.94) { continue; }

            let hN = hash33(vec3f(ij, f32(layer) * 11.7 + seed * 5.3));
            let r0 = rBase * (0.78 + 0.44 * hN.x);

            if (hN.y > 0.14 && length(nodePos(ij + vec2f(1.0, 0.0), layer, seed).xz) < 0.94) {
                let nX = nodePos(ij + vec2f(1.0, 0.0), layer, seed);
                let bow = vec3f(0.0, (hN.z - 0.5) * 0.032, (hN.x - 0.5) * 0.048);
                var tE = vec3f(0.0);
                var uE = 0.0;
                var dE = hyphaEdge(p, n0, nX, bow, r0, rBase * 0.92, &tE, &uE);
                let sep = pow(max(0.0, cos(uE * PI * 4.0 + hN.x * 3.0)), 14.0);
                dE = dE + sep * 0.0014;
                if (dE < dLayer) { *bestTan = tE; *septaOut = sep; }
                dLayer = smin(dLayer, dE, kJoin);
            }

            if (hN.z > 0.14 && length(nodePos(ij + vec2f(0.0, 1.0), layer, seed).xz) < 0.94) {
                let nZ = nodePos(ij + vec2f(0.0, 1.0), layer, seed);
                let bow = vec3f((hN.y - 0.5) * 0.048, (hN.x - 0.5) * 0.032, 0.0);
                var tE = vec3f(0.0);
                var uE = 0.0;
                var dE = hyphaEdge(p, n0, nZ, bow, r0, rBase * 0.90, &tE, &uE);
                let sep = pow(max(0.0, cos(uE * PI * 4.0 + hN.y * 3.0)), 14.0);
                dE = dE + sep * 0.0014;
                if (dE < dLayer) { *bestTan = tE; *septaOut = sep; }
                dLayer = smin(dLayer, dE, kJoin);
            }

            if (hN.x > 0.58 && length(nodePos(ij + vec2f(1.0, 1.0), layer, seed).xz) < 0.94) {
                let nD = nodePos(ij + vec2f(1.0, 1.0), layer, seed);
                let bow = vec3f((hN.z - 0.5) * 0.035, (hN.y - 0.5) * 0.028, (hN.x - 0.5) * 0.035);
                var tE = vec3f(0.0);
                var uE = 0.0;
                var dE = hyphaEdge(p, n0, nD, bow, r0 * 0.92, rBase * 0.85, &tE, &uE);
                let sep = pow(max(0.0, cos(uE * PI * 5.0)), 14.0);
                dE = dE + sep * 0.0012;
                if (dE < dLayer) { *bestTan = tE; *septaOut = sep; }
                dLayer = smin(dLayer, dE, kJoin);
            } else if (hN.x > 0.14) {
                let ang = hN.y * TAU;
                let tipLen = cell * (0.45 + 0.38 * hN.z);
                let tip = n0 + vec3f(cos(ang) * tipLen, (hN.x - 0.35) * 0.06, sin(ang) * tipLen);
                let bow = vec3f(-sin(ang), 0.25, cos(ang)) * (0.022 * (hN.z - 0.5));
                var tE = vec3f(0.0);
                var uE = 0.0;
                var dE = hyphaEdge(p, n0, tip, bow, r0 * 0.88, rBase * 0.38, &tE, &uE);
                let sep = pow(max(0.0, cos(uE * PI * 3.0)), 14.0);
                dE = dE + sep * 0.0010;
                if (dE < dLayer) { *bestTan = tE; *septaOut = sep; }
                dLayer = smin(dLayer, dE, kJoin);
            }

            if (layer < 2 && hash12(ij * 3.7 + f32(layer) * 17.1 + seed) > 0.68) {
                let nDown = nodePos(ij, layer + 1, seed);
                let bow = vec3f((hN.y - 0.5) * 0.03, 0.0, (hN.z - 0.5) * 0.03);
                var tE = vec3f(0.0);
                var uE = 0.0;
                let dB = hyphaEdge(p, n0, nDown, bow, r0 * 0.82, rBase * 0.78, &tE, &uE);
                if (dB < dLayer) { *bestTan = tE; *septaOut = 0.0; }
                dLayer = smin(dLayer, dB, kJoin);
            }
        }
    }

    return dLayer;
}

fn hyphalSDF(
    p: vec3f,
    layerId: ptr<function, i32>,
    tanDir: ptr<function, vec3f>,
    septaMask: ptr<function, f32>,
) -> f32 {
    *layerId = 0;
    *tanDir = vec3f(1.0, 0.0, 0.0);
    *septaMask = 0.0;

    let env = matMaskSDF(p);
    if (env > 0.14) { return env; }

    var t0 = vec3f(0.0);
    var t1 = vec3f(0.0);
    var t2 = vec3f(0.0);
    var s0 = 0.0;
    var s1 = 0.0;
    var s2 = 0.0;
    let d0 = evalStratum(p, 0, SEED, &t0, &s0);
    let d1 = evalStratum(p, 1, SEED, &t1, &s1);
    let d2 = evalStratum(p, 2, SEED, &t2, &s2);

    var d = d0;
    *layerId = 1;
    *tanDir = t0;
    *septaMask = s0;

    if (d1 < d) { *layerId = 2; *tanDir = t1; *septaMask = s1; }
    d = smin(d, d1, 0.011);

    if (d2 < d) { *layerId = 3; *tanDir = t2; *septaMask = s2; }
    d = smin(d, d2, 0.011);

    return d;
}

fn hyphalSDFOnly(p: vec3f) -> f32 {
    var lid = 0;
    var t = vec3f(0.0);
    var s = 0.0;
    return hyphalSDF(p, &lid, &t, &s);
}

fn hyphalNormal(p: vec3f) -> vec3f {
    let e = vec2f(0.0014, -0.0014);
    return normalize(
        e.xyy * hyphalSDFOnly(p + e.xyy) +
        e.yyx * hyphalSDFOnly(p + e.yyx) +
        e.yxy * hyphalSDFOnly(p + e.yxy) +
        e.xxx * hyphalSDFOnly(p + e.xxx)
    );
}

struct LightRig {
    keyDir: vec3f,
    keyCol: vec3f,
    fillDir: vec3f,
    fillCol: vec3f,
    transDir: vec3f,
    transCol: vec3f,
    transBg: f32,
};

fn getLightRig() -> LightRig {
    var rig: LightRig;
    let mKey = 1.0;
    let mFill = 1.0;
    let mRim = 1.0;
    let transBoost = clamp(INTERNAL, 0.0, 2.0);

    var preset = 0;
    if (u.light_mode == 2) { preset = 2; }
    if (u.light_mode == 3) { preset = 3; }

    if (preset == 1) {
        rig.keyDir = normalize(vec3f(0.35, 0.78, 0.52));
        rig.keyCol = vec3f(1.00, 0.97, 0.92) * 3.1 * mKey;
        rig.fillDir = normalize(vec3f(-0.65, 0.55, 0.45));
        rig.fillCol = vec3f(0.55, 0.68, 0.85) * 0.48 * mFill;
        rig.transDir = normalize(vec3f(0.0, -0.92, -0.38));
        rig.transCol = vec3f(0.0);
        rig.transBg = 0.0;
    } else if (preset == 2) {
        rig.keyDir = normalize(vec3f(0.95, 0.24, 0.18));
        rig.keyCol = vec3f(1.00, 0.92, 0.78) * 3.8 * mKey;
        rig.fillDir = normalize(vec3f(-0.70, 0.30, 0.45));
        rig.fillCol = vec3f(0.40, 0.54, 0.78) * 0.22 * mFill;
        rig.transDir = normalize(vec3f(0.0, -0.95, -0.30));
        rig.transCol = vec3f(0.0);
        rig.transBg = 0.0;
    } else if (preset == 3) {
        rig.keyDir = normalize(vec3f(0.20, 0.70, 0.68));
        rig.keyCol = vec3f(0.85, 0.92, 1.00) * 0.35 * mKey;
        rig.fillDir = normalize(vec3f(-0.40, 0.50, 0.75));
        rig.fillCol = vec3f(0.45, 0.58, 0.76) * 0.18 * mFill;
        rig.transDir = normalize(vec3f(0.0, -0.94, -0.34));
        rig.transCol = vec3f(1.00, 0.93, 0.76) * (3.6 + 1.8 * transBoost) * mRim;
        rig.transBg = (0.32 + 0.22 * transBoost) * mRim;
    } else {
        rig.keyDir = normalize(vec3f(0.76, 0.48, 0.44));
        rig.keyCol = vec3f(1.00, 0.96, 0.89) * 2.9 * mKey;
        rig.fillDir = normalize(vec3f(-0.68, 0.45, 0.55));
        rig.fillCol = vec3f(0.44, 0.62, 0.84) * 0.38 * mFill;
        rig.transDir = normalize(vec3f(0.0, -0.92, -0.38));
        rig.transCol = vec3f(1.00, 0.90, 0.72) * (1.8 + 1.1 * transBoost) * mRim;
        rig.transBg = 0.09 * transBoost * mRim;
    }
    return rig;
}

fn hyphalShadow(p: vec3f, L: vec3f) -> f32 {
    var t = 0.012;
    var res = 1.0;
    for (var i: i32 = 0; i < 18; i = i + 1) {
        let d = hyphalSDFOnly(p + L * t);
        if (d < 0.0008) { return 0.05; }
        res = min(res, 11.0 * d / t);
        t = t + clamp(d, 0.012, 0.10);
        if (t > 0.85) { break; }
    }
    return clamp(res, 0.05, 1.0);
}

fn hyphalAO(p: vec3f, N: vec3f) -> f32 {
    var occ = 0.0;
    var sca = 1.0;
    for (var i: i32 = 1; i <= 5; i = i + 1) {
        let h = 0.012 * f32(i) * f32(i);
        let d = hyphalSDFOnly(p + N * h);
        occ = occ + (h - d) * sca;
        sca = sca * 0.65;
    }
    return clamp(1.0 - 2.4 * occ, 0.10, 1.0);
}

fn hyphalThickness(p: vec3f, Ltrans: vec3f) -> f32 {
    var thick = 0.0;
    for (var i: i32 = 1; i <= 4; i = i + 1) {
        let s = 0.022 * f32(i);
        let d = hyphalSDFOnly(p + Ltrans * s);
        thick = thick + smoothstep(0.025, -0.012, d);
    }
    return thick * 0.25;
}

fn shadeHypha(p: vec3f, N: vec3f, T: vec3f, V: vec3f, layerId: i32, septa: f32, rig: LightRig, ao: f32) -> vec3f {
    let depthFrac = clamp((p.y + 0.28) / 0.46, 0.0, 1.0);

    let topTint = vec3f(0.84, 0.82, 0.76);
    let deepTint = vec3f(0.56, 0.48, 0.38);
    var albedo = mix(deepTint, topTint, depthFrac);
    albedo = mix(albedo, vec3f(0.62, 0.50, 0.36), septa * 0.45);

    let nv = max(dot(N, V), 0.01);
    let F = 0.045 + 0.955 * pow(1.0 - nv, 5.0);

    var col = vec3f(0.0);

    if (dot(rig.keyCol, rig.keyCol) > 1e-6) {
        let L = rig.keyDir;
        let sh = hyphalShadow(p + N * 0.004, L);
        let nl = max(dot(N, L), 0.0);
        let wrap = clamp((dot(N, L) + 0.28) / 1.28, 0.0, 1.0);
        let H = normalize(L + V);
        let nh = max(dot(N, H), 0.0);
        let spec = pow(nh, 42.0) * (0.28 + 0.72 * F) * nl;
        let th = dot(T, H);
        let tanSheen = pow(sqrt(max(1.0 - th * th, 0.0)), 18.0) * 0.14 * nl;

        let depthAtten = mix(0.22, 1.0, pow(depthFrac, 0.85));
        col = col + (albedo * (mix(nl, wrap, 0.35) / PI) * ao + vec3f(spec + tanSheen)) * rig.keyCol * sh * depthAtten;
    }

    if (dot(rig.fillCol, rig.fillCol) > 1e-6) {
        let L = rig.fillDir;
        let wrap = clamp((dot(N, L) + 0.35) / 1.35, 0.0, 1.0);
        let depthAtten = mix(0.28, 1.0, depthFrac);
        col = col + albedo * (wrap / PI) * ao * rig.fillCol * depthAtten;
    }

    if (dot(rig.transCol, rig.transCol) > 1e-6) {
        let thick = hyphalThickness(p, rig.transDir);
        let sigma = vec3f(0.45, 0.82, 1.45);
        let optDepth = (0.35 + 1.65 * thick + 0.55 * septa) * mix(1.35, 0.75, depthFrac);
        let beer = exp(-sigma * optDepth);

        let field = vec3f(1.00, 0.94, 0.80) * rig.transBg;
        let rim = pow(1.0 - nv, 1.5);
        let apertureLoss = mix(1.0, 0.30, rim);
        let fwd = pow(max(dot(-V, rig.transDir), 0.0), 1.4);
        let underLit = clamp((dot(N, rig.transDir) + 0.45) / 1.45, 0.0, 1.0);
        col = col + field * beer * apertureLoss * 1.10
             + beer * (0.25 * fwd + 0.20 * underLit) * rig.transCol * 0.035;
    }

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
    let fc = vec2f(frag_coord.x, u.res.y - frag_coord.y);
    var uv = (fc - 0.5 * u.res) / max(u.res.y, 1.0);
    if (u.cam_mode == 1) { uv = uv * 0.4; }

    let ro = vec3f(0.00, 1.05, 2.45);
    let fw = normalize(vec3f(0, -0.08, 0) - ro);
    let rt = normalize(cross(fw, vec3f(0.0, 1.0, 0.0)));
    let up = cross(rt, fw);
    let fovRad = (36.0 * PI) / 180.0;
    let fLen = 0.5 / tan(0.5 * fovRad);
    let rd = normalize(fw * fLen + rt * uv.x + up * uv.y);

    let rig = getLightRig();

    let slideRad = length(uv);
    let darkBg = mix(vec3f(0.012, 0.014, 0.018), vec3f(0.022, 0.026, 0.032), clamp(uv.y + 0.5, 0.0, 1.0));
    let condenserSpot = smoothstep(0.68, 0.08, slideRad);
    let condBg = vec3f(1.00, 0.94, 0.80) * rig.transBg * (0.35 + 0.65 * condenserSpot);
    let bg = darkBg + condBg;

    var tHit = 1e5;
    var layerId = 0;
    var hitTan = vec3f(1.0, 0.0, 0.0);
    var hitSepta = 0.0;
    var hit = false;

    let oc = ro;
    let b = dot(oc, rd);
    let c = dot(oc, oc) - 1.35 * 1.35;
    if (b * b - c > 0.0) {
        var t = max(0.01, -b - sqrt(b * b - c));
        let tMax = -b + sqrt(b * b - c);
        for (var i: i32 = 0; i < 110; i = i + 1) {
            let p = ro + rd * t;
            var lid = 0;
            var ft = vec3f(0.0);
            var sm = 0.0;
            let d = hyphalSDF(p, &lid, &ft, &sm);
            if (d < 0.0006) {
                tHit = t;
                layerId = lid;
                hitTan = ft;
                hitSepta = sm;
                hit = true;
                break;
            }
            t = t + d * 0.72;
            if (t > tMax) { break; }
        }
    }

    var col = bg;
    var hitN = vec3f(0.0);
    var depthVis = 0.0;
    if (hit) {
        let pHit = ro + rd * tHit;
        hitN = hyphalNormal(pHit);
        let ao = hyphalAO(pHit, hitN);
        col = shadeHypha(pHit, hitN, hitTan, -rd, layerId, hitSepta, rig, ao);
        depthVis = clamp((pHit.y + 0.30) / 0.52, 0.0, 1.0);
        let deepFog = darkBg + condBg * 0.55;
        col = mix(deepFog, col, mix(0.42, 1.0, depthVis));
    }

    col = acesToneMap(max(col, vec3f(0.0)));
    col = pow(col, vec3f(1.0 / 2.2));
    return finish(col);
}
