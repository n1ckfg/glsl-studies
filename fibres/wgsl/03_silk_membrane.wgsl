// Silk membrane
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-fibres-lib-03-silk-membrane
// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Ported from fibres/lib/03_silk_membrane.glsl. Reference camera and hero light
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
const INTERNAL: f32 = 0.85;

fn hash11(p0: f32) -> f32 {
    var p = fract(p0 * 0.1031);
    p = p * (p + 33.33);
    p = p * (p + p);
    return fract(p);
}

fn hash12(p: vec2f) -> f32 {
    var q = fract(vec3f(p.xyx) * 0.1031);
    q = q + vec3f(dot(q, q.yzx + 33.33));
    return fract((q.x + q.y) * q.z);
}

fn vnoise2(p: vec2f) -> f32 {
    let i = floor(p);
    var f = p - i;
    f = f * f * (3.0 - 2.0 * f);
    return mix(
        mix(hash12(i + vec2f(0.0, 0.0)), hash12(i + vec2f(1.0, 0.0)), f.x),
        mix(hash12(i + vec2f(0.0, 1.0)), hash12(i + vec2f(1.0, 1.0)), f.x),
        f.y
    );
}

fn fbm2(p0: vec2f) -> f32 {
    var s = 0.0;
    var a = 0.5;
    var p = p0;
    let rot = mat2x2f(0.80, -0.60, 0.60, 0.80);
    for (var i: i32 = 0; i < 4; i = i + 1) {
        s = s + a * vnoise2(p);
        p = rot * p * 2.04 + vec2f(13.1, 7.7);
        a = a * 0.5;
    }
    return s;
}

fn membraneZ(uv: vec2f) -> f32 {
    let saddle = 0.46 * (uv.x * uv.x - 0.85 * uv.y * uv.y);
    let billow = 0.14 * cos(uv.x * 1.9) * cos(uv.y * 1.9);
    let ripple = 0.025 * sin(uv.x * 5.2 + uv.y * 3.1) * exp(-0.8 * dot(uv, uv));
    return saddle + billow + ripple;
}

fn membraneNormal(uv: vec2f) -> vec3f {
    let e = 0.004;
    let dzdx = (membraneZ(uv + vec2f(e, 0.0)) - membraneZ(uv - vec2f(e, 0.0))) / (2.0 * e);
    let dzdy = (membraneZ(uv + vec2f(0.0, e)) - membraneZ(uv - vec2f(0.0, e))) / (2.0 * e);
    return normalize(vec3f(-dzdx, -dzdy, 1.0));
}

fn membraneMask(uv: vec2f) -> f32 {
    let bx = abs(uv.x) - (0.50 + 0.36 * uv.y * uv.y);
    let by = abs(uv.y) - (0.40 + 0.34 * uv.x * uv.x);
    let box = max(bx, by);
    let r = length(uv);
    let wave = (fbm2(uv * 3.2 + vec2f(SEED * 2.3)) - 0.5) * 0.03;
    return max(box, r - 0.96) + wave;
}

fn boundaryPoint(a: f32) -> vec2f {
    let d = vec2f(cos(a), sin(a));
    var lo = 0.0;
    var hi = 1.2;
    for (var i: i32 = 0; i < 10; i = i + 1) {
        let m = 0.5 * (lo + hi);
        if (membraneMask(d * m) < 0.0) { lo = m; } else { hi = m; }
    }
    return d * lo;
}

fn strandLayer(uv: vec2f, angle: f32, freq: f32, seed: f32, dir2: ptr<function, vec2f>) -> f32 {
    let ca = cos(angle);
    let sa = sin(angle);
    *dir2 = vec2f(ca, sa);
    let perp = vec2f(-sa, ca);
    let along = dot(uv, *dir2);
    let across = dot(uv, perp);
    let wander = (fbm2(vec2f(along * 2.2 + seed, across * 1.8 - seed)) - 0.5) * 0.28;
    let phase = (across + wander) * freq;
    let cell = floor(phase);
    let f = fract(phase) - 0.5;
    let h = hash11(cell * 1.91 + seed * 17.3);
    let thick = mix(0.14, 0.34, h);
    let strand = smoothstep(thick, thick * 0.18, abs(f));
    let modLen = 0.65 + 0.35 * vnoise2(vec2f(along * 4.5 + cell * 0.7, cell * 1.3));
    return strand * modLen * mix(0.55, 1.0, hash11(cell * 3.37 + seed));
}

fn silkFilamentField(
    uv: vec2f,
    seed: f32,
    opticalDepth: ptr<function, f32>,
    domTangent: ptr<function, vec3f>,
    relief: ptr<function, f32>,
    layerId: ptr<function, f32>,
) {
    var d0 = vec2f(0.0);
    var d1 = vec2f(0.0);
    var d2 = vec2f(0.0);
    let s0 = strandLayer(uv, 0.32, 34.0, seed + 1.1, &d0);
    let s1 = strandLayer(uv, -0.44, 38.0, seed + 5.7, &d1);
    let s2 = strandLayer(uv, 1.28, 52.0, seed + 9.3, &d2);
    let micro = fbm2(uv * 22.0 + vec2f(seed * 3.1));

    let w1 = exp(-dot(uv - vec2f(-0.24, 0.18), uv - vec2f(-0.24, 0.18)) / 0.048);
    let w2 = exp(-dot(uv - vec2f(0.30, -0.14), uv - vec2f(0.30, -0.14)) / 0.062);
    let w3 = exp(-dot(uv - vec2f(-0.04, -0.34), uv - vec2f(-0.04, -0.34)) / 0.032);
    let thinZone = clamp(w1 * 0.92 + w2 * 0.85 + w3 * 0.78, 0.0, 0.95);

    let edgeDist = -membraneMask(uv);
    let rimRib = smoothstep(0.14, 0.0, edgeDist) * 0.65;
    let diagRib = exp(-abs(uv.x * 0.75 - uv.y * 0.66) * 8.0) * 0.38;

    let baseMat = mix(0.52, 0.07, thinZone) + micro * mix(0.28, 0.08, thinZone);
    let strands = (s0 * 0.58 + s1 * 0.54 + s2 * 0.36) * mix(1.0, 0.38, thinZone);
    *opticalDepth = clamp(baseMat + strands + rimRib + diagRib, 0.04, 2.4);

    let t2 = normalize(d0 * (s0 + 0.05) + d1 * (s1 + 0.03) + d2 * (s2 * 0.6));
    let e = 0.003;
    let dz = (membraneZ(uv + t2 * e) - membraneZ(uv - t2 * e)) / (2.0 * e);
    *domTangent = normalize(vec3f(t2.x, t2.y, dz));

    *relief = clamp(strands * 0.75 + micro * 0.25, 0.0, 1.0);
    *layerId = select(select(0.84, 0.55, s1 >= s2), 0.22, s0 >= s1 && s0 >= s2);
}

fn raySegClosest(ro: vec3f, rd: vec3f, a: vec3f, b: vec3f) -> vec3f {
    let ab = b - a;
    let ao = ro - a;
    let ab2 = dot(ab, ab);
    let rdab = dot(rd, ab);
    let rdao = dot(rd, ao);
    let abao = dot(ab, ao);
    let denom = max(ab2 - rdab * rdab, 1e-8);
    var uu = clamp((abao - rdab * rdao) / denom, 0.0, 1.0);
    let t = max(uu * rdab - rdao, 0.0);
    uu = clamp((abao + t * rdab) / max(ab2, 1e-8), 0.0, 1.0);
    return vec3f(length((ro + rd * t) - (a + ab * uu)), t, uu);
}

struct LightRig {
    keyDir: vec3f,
    keyCol: vec3f,
    fillDir: vec3f,
    fillCol: vec3f,
    backDir: vec3f,
    backCol: vec3f,
};

fn getLightRig() -> LightRig {
    var rig: LightRig;
    let mKey = 1.0;
    let mFill = 1.0;
    let mBack = 1.0;
    let rearBoost = clamp(INTERNAL, 0.0, 2.0);

    var preset = 0;
    if (u.light_mode == 2) { preset = 2; }
    if (u.light_mode == 3) { preset = 3; }

    if (preset == 1) {
        rig.keyDir = normalize(vec3f(0.32, 0.42, 0.85));
        rig.keyCol = vec3f(1.00, 0.95, 0.88) * 3.4 * mKey;
        rig.fillDir = normalize(vec3f(-0.65, 0.30, 0.65));
        rig.fillCol = vec3f(0.52, 0.62, 0.80) * 0.42 * mFill;
        rig.backDir = normalize(vec3f(0.0, 0.1, -1.0));
        rig.backCol = vec3f(0.0);
    } else if (preset == 2) {
        rig.keyDir = normalize(vec3f(0.95, 0.24, 0.20));
        rig.keyCol = vec3f(1.00, 0.90, 0.76) * 3.8 * mKey;
        rig.fillDir = normalize(vec3f(-0.60, 0.35, 0.55));
        rig.fillCol = vec3f(0.45, 0.58, 0.82) * 0.28 * mFill;
        rig.backDir = normalize(vec3f(-0.85, -0.15, -0.50));
        rig.backCol = vec3f(1.00, 0.86, 0.68) * 0.65 * mBack;
    } else if (preset == 3) {
        rig.keyDir = normalize(vec3f(-0.22, -0.18, -0.96));
        rig.keyCol = vec3f(1.00, 0.90, 0.74) * (3.4 + 1.2 * rearBoost) * mKey;
        rig.fillDir = normalize(vec3f(0.35, 0.45, 0.82));
        rig.fillCol = vec3f(0.42, 0.52, 0.72) * 0.18 * mFill;
        rig.backDir = normalize(vec3f(0.18, 0.22, -0.96));
        rig.backCol = vec3f(1.00, 0.84, 0.60) * (1.8 * rearBoost) * mBack;
    } else {
        rig.keyDir = normalize(vec3f(0.62, 0.48, 0.62));
        rig.keyCol = vec3f(1.00, 0.95, 0.88) * 2.4 * mKey;
        rig.fillDir = normalize(vec3f(-0.70, 0.30, 0.55));
        rig.fillCol = vec3f(0.46, 0.58, 0.80) * 0.32 * mFill;
        rig.backDir = normalize(vec3f(-0.16, -0.12, -0.98));
        rig.backCol = vec3f(1.00, 0.86, 0.66) * (2.6 + 1.4 * rearBoost) * mBack;
    }
    return rig;
}

fn hgPhase(cosTheta: f32, g: f32) -> f32 {
    let g2 = g * g;
    return (1.0 - g2) / max(4.0 * PI * pow(max(1.0 + g2 - 2.0 * g * cosTheta, 0.01), 1.5), 1e-4);
}

fn shadeMembraneLight(N: vec3f, T: vec3f, V: vec3f, L: vec3f, lCol: vec3f, tau: f32, relief: f32) -> vec3f {
    if (dot(lCol, lCol) < 1e-6) { return vec3f(0.0); }
    let Nf = select(-N, N, dot(N, V) >= 0.0);
    let nlFront = max(dot(Nf, L), 0.0);
    let nlBack = max(dot(-Nf, L), 0.0);

    let silkAlbedo = vec3f(0.74, 0.70, 0.62);
    let sigmaT = vec3f(0.85, 1.18, 1.72);
    let beerTrans = exp(-sigmaT * tau * 1.25);

    let H = normalize(L + V);
    let th = dot(T, H);
    let sinTH = sqrt(max(1.0 - th * th, 0.0));
    let specAniso = pow(sinTH, 26.0) * 0.30 + pow(sinTH, 90.0) * 0.25;
    let F = 0.045 + 0.955 * pow(1.0 - max(dot(Nf, V), 0.0), 4.0);
    let opaqueFrac = clamp(1.0 - exp(-tau * 1.65), 0.08, 1.0);
    let frontRefl = (silkAlbedo * (nlFront / PI) * (0.65 + 0.35 * relief)
                   + vec3f(specAniso) * (0.28 + 0.72 * F) * nlFront) * opaqueFrac;

    let phase = hgPhase(dot(-V, L), 0.55) * 0.9 + 0.12;
    let trans = beerTrans * (0.35 + 0.65 * nlBack) * phase * (0.55 + 0.45 * (1.0 - relief * 0.55)) * 0.55;
    let backRim = pow(sinTH, 10.0) * nlBack * exp(-tau * 0.65) * 0.30;

    return (frontRefl + trans * (1.0 + backRim)) * lCol;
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
    var uvScreen = (fc - 0.5 * u.res) / max(u.res.y, 1.0);
    if (u.cam_mode == 1) { uvScreen = uvScreen * 0.4; }

    let ro = vec3f(0.25, 0.32, 2.45);
    let fw = normalize(vec3f(0, 0, 0) - ro);
    let rt = normalize(cross(fw, vec3f(0.0, 1.0, 0.0)));
    let up = cross(rt, fw);
    let fovRad = (36.0 * PI) / 180.0;
    let fLen = 0.5 / tan(0.5 * fovRad);
    let rd = normalize(fw * fLen + rt * uvScreen.x + up * uvScreen.y);
    let pxScale = (2.0 * tan(0.5 * fovRad)) / max(u.res.y, 1.0);

    let rig = getLightRig();
    let V = -rd;

    var bg = mix(vec3f(0.012, 0.013, 0.017), vec3f(0.024, 0.026, 0.034), clamp(uvScreen.y + 0.5, 0.0, 1.0));
    let rearLampSpot = pow(max(dot(rd, -rig.backDir), 0.0), 18.0) * length(rig.backCol) * 0.04;
    bg = bg + vec3f(1.0, 0.88, 0.72) * rearLampSpot;

    var tHit = -1.0;
    var pHit = vec3f(0.0);
    {
        let b = dot(ro, rd);
        let c = dot(ro, ro) - 1.45 * 1.45;
        let disc = b * b - c;
        if (disc > 0.0) {
            let tStart = max(0.05, -b - sqrt(disc));
            let tEnd = -b + sqrt(disc);
            var tPrev = tStart;
            let pStart = ro + rd * tStart;
            var fPrev = pStart.z - membraneZ(pStart.xy);
            let STEPS = 72;
            let dt = (tEnd - tStart) / f32(STEPS);
            for (var i: i32 = 1; i <= STEPS; i = i + 1) {
                let tCur = tStart + dt * f32(i);
                let pCur = ro + rd * tCur;
                let fCur = pCur.z - membraneZ(pCur.xy);
                if (fPrev * fCur <= 0.0) {
                    var ta = tPrev;
                    var tb = tCur;
                    var fa = fPrev;
                    for (var k: i32 = 0; k < 5; k = k + 1) {
                        let tm = 0.5 * (ta + tb);
                        let pm = ro + rd * tm;
                        let fm = pm.z - membraneZ(pm.xy);
                        if (fa * fm <= 0.0) { tb = tm; } else { ta = tm; fa = fm; }
                    }
                    let tCand = 0.5 * (ta + tb);
                    let pCand = ro + rd * tCand;
                    if (membraneMask(pCand.xy) < 0.03) {
                        tHit = tCand;
                        pHit = pCand;
                        break;
                    }
                }
                tPrev = tCur;
                fPrev = fCur;
            }
        }
    }

    var col = bg;
    var memAlpha = 0.0;
    var dbgTan = vec3f(0.0);
    var dbgId = 0.0;
    var dbgTau = 0.0;

    if (tHit > 0.0) {
        let edgeD = membraneMask(pHit.xy);
        let edgeAA = smoothstep(0.025, -0.025, edgeD);
        let N = membraneNormal(pHit.xy);
        var tau = 0.0;
        var relief = 0.0;
        var layerId = 0.0;
        var T = vec3f(0.0);
        silkFilamentField(pHit.xy, SEED, &tau, &T, &relief, &layerId);

        let B = normalize(cross(N, T));
        let rGrad = (fbm2(pHit.xy * 26.0 + vec2f(0.05, 0.0)) - fbm2(pHit.xy * 26.0 - vec2f(0.05, 0.0)));
        let Np = normalize(N + B * rGrad * 0.45);

        let memCol = shadeMembraneLight(Np, T, V, rig.keyDir, rig.keyCol, tau, relief)
                   + shadeMembraneLight(Np, T, V, rig.fillDir, rig.fillCol, tau, relief)
                   + shadeMembraneLight(Np, T, V, rig.backDir, rig.backCol, tau, relief);

        memAlpha = edgeAA * clamp(1.0 - exp(-tau * 1.95), 0.10, 0.98);
        col = mix(bg, memCol, memAlpha);
        dbgTan = T;
        dbgId = layerId;
        dbgTau = tau;
    }

    var strayAccum = vec3f(0.0);
    var strayAlpha = 0.0;
    for (var i: i32 = 0; i < 24; i = i + 1) {
        let fi = f32(i);
        var pA = vec3f(0.0);
        var pB = vec3f(0.0);
        var r = 0.0011;
        if (i < 4) {
            let a = (fi + 0.5) * 0.5 * PI + (hash11(fi * 2.3 + SEED) - 0.5) * 0.08;
            let c2 = boundaryPoint(a);
            pA = vec3f(c2, membraneZ(c2));
            let dir = normalize(c2);
            pB = pA + vec3f(dir * 0.9, 0.25 * (hash11(fi * 7.7) - 0.3));
            r = 0.0022;
        } else {
            let side = floor(hash11(fi * 3.17 + SEED * 7.1) * 4.0);
            let a0 = side * 0.5 * PI + 0.25 * PI + (hash11(fi * 5.71 + SEED * 3.3) - 0.5) * 1.05;
            let a1 = a0 + (0.22 + 0.30 * hash11(fi * 9.13)) * select(-1.0, 1.0, hash11(fi * 1.7) > 0.5);
            let b0 = boundaryPoint(a0);
            let b1 = boundaryPoint(a1);
            pA = vec3f(b0, membraneZ(b0));
            pB = vec3f(b1, membraneZ(b1));
        }
        let res = raySegClosest(ro, rd, pA, pB);
        if (tHit < 0.0 || res.y < tHit + 0.02) {
            let pxW = res.y * pxScale;
            let halfW = max(r, 0.55 * pxW);
            let cov = smoothstep(halfW + 0.65 * pxW, halfW - 0.65 * pxW, res.x) * pow(clamp(2.0 * r / max(pxW, 1e-5), 0.0, 1.0), 0.75);
            if (cov > 0.004) {
                let tStray = normalize(pB - pA);
                let nS = normalize(cross(tStray, vec3f(0.0, 0.0, 1.0)) + vec3f(0.0, 0.0, 0.1));
                let sCol = shadeMembraneLight(nS, tStray, V, rig.keyDir, rig.keyCol, 0.18, 0.5)
                         + shadeMembraneLight(nS, tStray, V, rig.fillDir, rig.fillCol, 0.18, 0.5)
                         + shadeMembraneLight(nS, tStray, V, rig.backDir, rig.backCol, 0.15, 0.5);
                let w = cov * (1.0 - strayAlpha);
                strayAccum = strayAccum + sCol * w;
                strayAlpha = clamp(strayAlpha + w, 0.0, 1.0);
                if (dbgId == 0.0 && cov > 0.15) {
                    dbgTan = tStray;
                    dbgId = 0.95;
                    dbgTau = 0.15;
                }
            }
        }
    }
    col = col * (1.0 - strayAlpha) + strayAccum;

    col = acesToneMap(max(col, vec3f(0.0)));
    col = pow(col, vec3f(1.0 / 2.2));
    return finish(col);
}
