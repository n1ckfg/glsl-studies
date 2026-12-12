// Copper wire wool
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-fibres-lib-06-copper-wire-wool
// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Ported from fibres/lib/06_copper_wire_wool.glsl. Reference camera and hero
// light values come from fibres/README.md.

struct Uniforms {
    res: vec2f,
    time: f32,
    open: f32,
    light_mode: i32,
    cam_mode: i32,
    _pad0: i32,
    _pad1: i32,
    cam_pos: vec3f,
    cam_target: vec3f,
    light_dir: vec3f,
    cam_fov: f32,
    internal_light: f32,
    exposure: f32,
    light_preset: i32,
    light_mask: i32,
    seed: f32,
    debug_mode: i32,
    density: f32,
    length: f32,
    mode_param: f32,
    bg_color: vec3f,
    pressure: f32,
    dilation: f32,
    dew: f32,
    wind_strength: f32,
    wind_dir: vec3f,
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
const PAD_RAD: vec3f = vec3f(0.84, 0.50, 0.64);
const NUM_STRAY_COILS: i32 = 28;

fn hash11(p0: f32) -> f32 {
    var p = fract(p0 * 0.1031);
    p = p * (p + 33.33);
    p = p * (p + p);
    return fract(p);
}

fn hash31(p0: f32) -> vec3f {
    var p3 = fract(vec3f(p0) * vec3f(0.1031, 0.1030, 0.0973));
    p3 = p3 + vec3f(dot(p3, p3.yzx + 33.33));
    return fract((p3.xxy + p3.yzz) * p3.zyx);
}

fn curlWarp(p: vec3f, seed: f32) -> vec3f {
    let s = seed * 1.37;
    let w1 = vec3f(
        sin(p.y * 3.1 + p.z * 2.3 + s),
        sin(p.z * 3.3 - p.x * 2.5 + s + 1.7),
        sin(p.x * 2.9 + p.y * 2.7 + s + 3.4)
    );
    let w2 = vec3f(
        cos(p.z * 6.4 + p.x * 4.8 + s * 1.4),
        cos(p.x * 6.1 - p.y * 5.2 + s * 1.4 + 2.1),
        cos(p.y * 5.8 + p.z * 4.9 + s * 1.4 + 4.3)
    );
    return w1 * 0.68 + w2 * 0.32;
}

fn shellWireLayer(
    p: vec3f,
    shellR: f32,
    freq: f32,
    phase: f32,
    wireR: f32,
    tanDir: ptr<function, vec3f>,
    layerId: ptr<function, f32>,
) -> f32 {
    let r = max(length(p), 1e-4);
    let n = p / r;

    let theta = acos(clamp(n.y, -1.0, 1.0));
    let crimp = 0.55 * sin(n.x * 7.5 + n.z * 6.2 + phase)
              + 0.32 * cos(n.z * 12.5 - n.x * 10.0 + phase * 1.7);
    let uu = theta * freq + crimp + phase;
    let idx = floor(uu / TAU + 0.5);
    let du = uu - idx * TAU;

    let arcD = (du / freq) * shellR;
    let radWave = 0.024 * sin(n.x * 9.0 - n.z * 8.0 + idx * 2.1 + phase);
    let dr = r - (shellR + radWave);

    let dTube = length(vec2f(arcD, dr * 1.18)) - wireR;

    let ePhi = normalize(vec3f(-n.z, 0.0, n.x) + vec3f(1e-5, 0.0, 0.0));
    let eTheta = cross(n, ePhi);
    let slope = 0.25 * cos(n.x * 7.5 + n.z * 6.2 + phase);
    *tanDir = normalize(ePhi + eTheta * slope + n * (0.12 * cos(n.x * 9.0 - n.z * 8.0 + idx * 2.1 + phase)));
    *layerId = fract(idx * 0.217 + phase * 0.37);
    return dTube;
}

fn rotA(p0: vec3f) -> vec3f {
    let c = 0.5736;
    let s = 0.8192;
    let p = vec3f(p0.x, c * p0.y - s * p0.z, s * p0.y + c * p0.z);
    let c2 = 0.8480;
    let s2 = 0.5299;
    return vec3f(c2 * p.x - s2 * p.y, s2 * p.x + c2 * p.y, p.z);
}

fn rotB(p0: vec3f) -> vec3f {
    let c = 0.4695;
    let s = -0.8829;
    let p = vec3f(c * p0.x - s * p0.y, s * p0.x + c * p0.y, p0.z);
    let c2 = 0.6691;
    let s2 = 0.7431;
    return vec3f(c2 * p.x + s2 * p.z, p.y, -s2 * p.x + c2 * p.z);
}

fn rotC(p0: vec3f) -> vec3f {
    let c = 0.7660;
    let s = 0.6428;
    let p = vec3f(c * p0.x + s * p0.z, p0.y, -s * p0.x + c * p0.z);
    let c2 = 0.3420;
    let s2 = -0.9397;
    return vec3f(p.x, c2 * p.y - s2 * p.z, s2 * p.y + c2 * p.z);
}

fn copperPadSDF(
    p: vec3f,
    wireTan: ptr<function, vec3f>,
    wireId: ptr<function, f32>,
    depthAO: ptr<function, f32>,
) -> f32 {
    let uu = p / PAD_RAD;
    let rNorm = length(uu);

    if (rNorm > 1.24) {
        *wireTan = vec3f(1.0, 0.0, 0.0);
        *wireId = 0.0;
        *depthAO = 1.0;
        return (rNorm - 1.12) * 0.46;
    }

    let w = uu + 0.075 * curlWarp(uu * 2.2, u.seed);
    let rW = length(w);

    let coreRipple = 0.014 * sin(w.x * 38.0 + w.y * 26.0) * cos(w.z * 34.0 - w.x * 22.0);
    var dBest = (rW - 0.48 + coreRipple) * 0.46;
    *wireTan = normalize(cross(w, vec3f(0.4, 1.0, 0.25)) + vec3f(1e-5));
    *wireId = 0.05;

    var t0 = vec3f(0.0);
    var id0 = 0.0;
    let d0 = shellWireLayer(w, 0.96, 22.0, 0.7 + u.seed, 0.0115, &t0, &id0) * 0.46;
    if (d0 < dBest) { dBest = d0; *wireTan = t0; *wireId = 0.14 + 0.14 * id0; }

    let w1 = rotA(w);
    var t1 = vec3f(0.0);
    var id1 = 0.0;
    let d1 = shellWireLayer(w1, 0.90, 24.0, 2.1 + u.seed * 1.3, 0.0115, &t1, &id1) * 0.46;
    if (d1 < dBest) { dBest = d1; *wireTan = t1; *wireId = 0.28 + 0.14 * id1; }

    let w2 = rotB(w);
    var t2 = vec3f(0.0);
    var id2 = 0.0;
    let d2 = shellWireLayer(w2, 0.83, 26.0, 3.8 + u.seed * 1.7, 0.0115, &t2, &id2) * 0.46;
    if (d2 < dBest) { dBest = d2; *wireTan = t2; *wireId = 0.42 + 0.14 * id2; }

    let w3 = rotC(w);
    var t3 = vec3f(0.0);
    var id3 = 0.0;
    let d3 = shellWireLayer(w3, 0.75, 28.0, 5.2 + u.seed * 2.1, 0.0120, &t3, &id3) * 0.46;
    if (d3 < dBest) { dBest = d3; *wireTan = t3; *wireId = 0.56 + 0.14 * id3; }

    let w4 = rotA(w2);
    var t4 = vec3f(0.0);
    var id4 = 0.0;
    let d4 = shellWireLayer(w4, 0.66, 30.0, 1.4 + u.seed * 0.9, 0.0125, &t4, &id4) * 0.46;
    if (d4 < dBest) { dBest = d4; *wireTan = t4; *wireId = 0.70 + 0.14 * id4; }

    let w5 = rotB(w3);
    var t5 = vec3f(0.0);
    var id5 = 0.0;
    let d5 = shellWireLayer(w5, 0.56, 32.0, 4.5 + u.seed * 2.5, 0.0135, &t5, &id5) * 0.46;
    if (d5 < dBest) { dBest = d5; *wireTan = t5; *wireId = 0.84 + 0.14 * id5; }

    *depthAO = pow(smoothstep(0.46, 0.98, rW), 1.45);
    return dBest;
}

fn copperPadSDFOnly(p: vec3f) -> f32 {
    var t = vec3f(0.0);
    var id = 0.0;
    var ao = 0.0;
    return copperPadSDF(p, &t, &id, &ao);
}

fn copperNormal(p: vec3f) -> vec3f {
    let e = vec2f(0.0012, -0.0012);
    return normalize(
        e.xyy * copperPadSDFOnly(p + e.xyy) +
        e.yyx * copperPadSDFOnly(p + e.yyx) +
        e.yxy * copperPadSDFOnly(p + e.yxy) +
        e.xxx * copperPadSDFOnly(p + e.xxx)
    );
}

fn evalStrayCoil(
    id: i32,
    s: f32,
    seed: f32,
    tanDir: ptr<function, vec3f>,
    rad: ptr<function, f32>,
) -> vec3f {
    let fid = f32(id);
    let r1 = hash31(fid * 1.91 + seed * 13.7 + 1.3);
    let r2 = hash31(fid * 3.47 + seed * 7.9 + 5.1);

    let y = 1.0 - 2.0 * ((fid + 0.5) / f32(NUM_STRAY_COILS));
    let rXY = sqrt(max(1.0 - y * y, 0.0));
    let phi = fid * 2.39996323 + (r1.x - 0.5) * 0.28;
    let nDir = normalize(vec3f(cos(phi) * rXY, y * 0.84, sin(phi) * rXY));
    let uAx = normalize(select(cross(nDir, vec3f(1.0, 0.0, 0.0)), cross(nDir, vec3f(0.0, 1.0, 0.0)), abs(nDir.y) < 0.9));
    let vAx = cross(nDir, uAx);

    let span = 0.62 + 0.42 * r1.y;
    let arch = sin(s * PI);
    let baseR = mix(0.76, 1.06 + 0.12 * r1.z, pow(arch, 0.72));

    let turns = (0.72 + 0.55 * r2.x) * TAU;
    let coilPhase = s * turns + r2.y * TAU;
    let coilAmp = (0.036 + 0.028 * r2.z) * arch;

    let baseDir = normalize(nDir * cos((s - 0.5) * span) + uAx * sin((s - 0.5) * span));
    let pos = baseDir * (PAD_RAD * baseR)
            + (uAx * cos(coilPhase) + vAx * sin(coilPhase)) * coilAmp;

    let ds = 0.008;
    let s2 = min(s + ds, 1.0);
    let arch2 = sin(s2 * PI);
    let baseR2 = mix(0.76, 1.06 + 0.12 * r1.z, pow(arch2, 0.72));
    let coilPhase2 = s2 * turns + r2.y * TAU;
    let coilAmp2 = (0.036 + 0.028 * r2.z) * arch2;
    let baseDir2 = normalize(nDir * cos((s2 - 0.5) * span) + uAx * sin((s2 - 0.5) * span));
    let pos2 = baseDir2 * (PAD_RAD * baseR2)
             + (uAx * cos(coilPhase2) + vAx * sin(coilPhase2)) * coilAmp2;

    *tanDir = normalize(pos2 - pos + vec3f(1e-6));
    *rad = 0.0046 * (0.85 + 0.30 * r1.x);
    return pos;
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
    let diff = (ro + rd * t) - (a + ab * uu);
    return vec3f(length(diff), t, uu);
}

struct LightRig {
    keyDir: vec3f,
    keyCol: vec3f,
    fillDir: vec3f,
    fillCol: vec3f,
    rimDir: vec3f,
    rimCol: vec3f,
};

fn getLightRig() -> LightRig {
    var rig: LightRig;
    let mKey = select(0.0, 1.0, (u.light_mask & 1) != 0);
    let mFill = select(0.0, 1.0, (u.light_mask & 2) != 0);
    let mRim = select(0.0, 1.0, (u.light_mask & 4) != 0);
    let rimBoost = clamp(u.internal_light, 0.0, 2.0);

    var preset = u.light_preset;
    if (preset == 0 && u.light_mode == 2) { preset = 2; }
    if (preset == 0 && u.light_mode == 3) { preset = 3; }

    if (preset == 1) {
        rig.keyDir = normalize(vec3f(0.42, 0.58, 0.70));
        rig.keyCol = vec3f(1.00, 0.96, 0.90) * 3.8 * mKey;
        rig.fillDir = normalize(vec3f(-0.68, 0.28, 0.65));
        rig.fillCol = vec3f(0.50, 0.64, 0.85) * 0.55 * mFill;
        rig.rimDir = normalize(vec3f(0.0, 0.2, -1.0));
        rig.rimCol = vec3f(0.0);
    } else if (preset == 2) {
        rig.keyDir = normalize(vec3f(0.95, 0.22, 0.20));
        rig.keyCol = vec3f(1.00, 0.90, 0.78) * 4.6 * mKey;
        rig.fillDir = normalize(vec3f(-0.65, 0.30, 0.52));
        rig.fillCol = vec3f(0.40, 0.52, 0.74) * 0.24 * mFill;
        rig.rimDir = normalize(vec3f(-0.88, 0.16, -0.44));
        rig.rimCol = vec3f(0.95, 0.82, 0.68) * 0.65 * mRim;
    } else if (preset == 3) {
        rig.keyDir = normalize(vec3f(-0.20, 0.38, -0.90));
        rig.keyCol = vec3f(1.00, 0.88, 0.72) * (4.4 + 1.5 * rimBoost) * mKey;
        rig.fillDir = normalize(vec3f(0.35, 0.30, 0.88));
        rig.fillCol = vec3f(0.42, 0.54, 0.76) * 0.28 * mFill;
        rig.rimDir = normalize(vec3f(0.48, 0.42, -0.77));
        rig.rimCol = vec3f(1.00, 0.86, 0.70) * (1.8 + 0.9 * rimBoost) * mRim;
    } else {
        rig.keyDir = normalize(vec3f(0.55, 0.58, 0.60));
        rig.keyCol = vec3f(1.00, 0.95, 0.88) * 3.8 * mKey;
        rig.fillDir = normalize(vec3f(-0.72, 0.32, 0.58));
        rig.fillCol = vec3f(0.48, 0.62, 0.84) * 0.42 * mFill;
        rig.rimDir = normalize(vec3f(-0.35, 0.45, -0.82));
        rig.rimCol = vec3f(1.00, 0.86, 0.70) * (2.4 + 1.0 * rimBoost) * mRim;
    }
    return rig;
}

fn copperShadow(p: vec3f, L: vec3f) -> f32 {
    var t = 0.018;
    var res = 1.0;
    for (var i: i32 = 0; i < 14; i = i + 1) {
        let d = copperPadSDFOnly(p + L * t);
        if (d < 0.0008) { return 0.04; }
        res = min(res, 7.5 * d / t);
        t = t + clamp(d, 0.012, 0.08);
        if (t > 0.65) { break; }
    }
    return clamp(res, 0.04, 1.0);
}

fn shadeCopper(p: vec3f, N: vec3f, T: vec3f, V: vec3f, depthAO: f32, idHash: f32, rig: LightRig, isOuter: bool) -> vec3f {
    let cuF0 = mix(vec3f(0.95, 0.56, 0.36), vec3f(0.86, 0.42, 0.25), idHash * 0.45);
    let edgeTint = vec3f(1.00, 0.93, 0.86);

    let Torth = normalize(T - N * dot(T, N) + vec3f(1e-5));
    let Borth = cross(N, Torth);

    let nv = max(dot(N, V), 0.02);
    let aT = 0.14 + 0.05 * idHash;
    let aB = 0.42 + 0.10 * idHash;

    let Renv = reflect(-V, N);
    let envGrad = smoothstep(-0.3, 0.85, Renv.y);
    let Fenv = mix(cuF0, edgeTint, pow(1.0 - nv, 4.0));
    var col = Fenv * mix(vec3f(0.012, 0.008, 0.006), vec3f(0.095, 0.075, 0.068), envGrad) * (0.18 + 0.82 * depthAO);

    for (var i: i32 = 0; i < 3; i = i + 1) {
        var L = rig.keyDir;
        var lc = rig.keyCol;
        if (i == 1) { L = rig.fillDir; lc = rig.fillCol; }
        if (i == 2) { L = rig.rimDir; lc = rig.rimCol; }
        if (dot(lc, lc) < 1e-6) { continue; }

        var sh = select(mix(0.25, 1.0, depthAO), copperShadow(p + N * 0.004, L), i == 0);
        if (isOuter) { sh = mix(0.35, 1.0, sh); }

        let nl = max(dot(N, L), 0.0);
        let H = normalize(L + V);
        let nh = max(dot(N, H), 0.001);
        let hv = max(dot(H, V), 0.0);

        let F = mix(cuF0, edgeTint, pow(1.0 - hv, 5.0));

        let ht = dot(H, Torth);
        let hb = dot(H, Borth);
        let aniso = (ht * ht) / (aT * aT) + (hb * hb) / (aB * aB);
        let D = exp(-aniso / max(nh * nh, 0.015)) / max(4.0 * PI * aT * aB * sqrt(max(nl * nv, 0.02)), 0.05);

        let th = dot(Torth, H);
        let cylGlint = pow(sqrt(max(1.0 - th * th, 0.0)), 22.0) * (0.28 + 0.72 * nl);

        let spec = F * (D * nl * 0.55 + cylGlint * 0.24) * sh;

        let wrap = clamp((dot(N, L) + 0.45) / 1.45, 0.0, 1.0);
        let multiBounce = (cuF0 * cuF0) * 0.14 * wrap * (0.18 + 0.82 * depthAO) * mix(0.35, 1.0, sh);

        col = col + (spec + multiBounce) * lc;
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

    let ro = u.cam_pos;
    let fw = normalize(u.cam_target - ro);
    let rt = normalize(cross(fw, vec3f(0.0, 1.0, 0.0)));
    let up = cross(rt, fw);
    let fovDeg = select(35.0, u.cam_fov, u.cam_fov > 1.0);
    let fovRad = (fovDeg * PI) / 180.0;
    let fLen = 0.5 / tan(0.5 * fovRad);
    let rd = normalize(fw * fLen + rt * uv.x + up * uv.y);
    let pxScale = (2.0 * tan(0.5 * fovRad)) / max(u.res.y, 1.0);

    let rig = getLightRig();

    var bg = mix(vec3f(0.011, 0.012, 0.015), vec3f(0.024, 0.026, 0.032), clamp(uv.y + 0.5, 0.0, 1.0));
    bg = bg * clamp(1.0 - 0.26 * dot(uv, uv), 0.55, 1.0);

    var tPad = 1e5;
    var padCol = bg;
    var padN = vec3f(0.0);
    var padId = 0.0;
    var padAO = 0.0;
    var hitPad = false;
    {
        let oc = ro;
        let bb = dot(oc, rd);
        let cc = dot(oc, oc) - 1.06 * 1.06;
        if (bb * bb - cc > 0.0) {
            var t = max(0.01, -bb - sqrt(bb * bb - cc));
            let tMax = -bb + sqrt(bb * bb - cc);
            for (var i: i32 = 0; i < 96; i = i + 1) {
                let p = ro + rd * t;
                let d = copperPadSDFOnly(p);
                if (d < 0.00055) {
                    tPad = t;
                    hitPad = true;
                    break;
                }
                t = t + d * 0.72;
                if (t > tMax) { break; }
            }
        }
    }
    if (hitPad) {
        let pH = ro + rd * tPad;
        var wTan = vec3f(0.0);
        var wId = 0.0;
        var dAO = 0.0;
        copperPadSDF(pH, &wTan, &wId, &dAO);
        padN = copperNormal(pH);
        padId = wId;
        padAO = dAO;
        padCol = shadeCopper(pH, padN, wTan, -rd, dAO, wId, rig, false);
        if (wId < 0.1) { padCol = padCol * 0.18; }
    }

    var col = padCol;
    var bestT = tPad;
    var bestN = padN;
    var bestId = padId;
    var bestAO = padAO;

    let ocS = ro;
    let bS = dot(ocS, rd);
    let cS = dot(ocS, ocS) - 1.18 * 1.18;
    if (bS * bS - cS > 0.0) {
        let V = -rd;
        for (var i: i32 = 0; i < NUM_STRAY_COILS; i = i + 1) {
            var tPrev = vec3f(0.0);
            var rPrev = 0.0;
            var pPrev = evalStrayCoil(i, 0.0, u.seed, &tPrev, &rPrev);

            var bestD = 1e5;
            var bestTSeg = 1e5;
            var bestCenter = pPrev;
            var bestTDir = tPrev;
            var bestRad = rPrev;

            for (var seg: i32 = 1; seg <= 14; seg = seg + 1) {
                let s1 = f32(seg) / 14.0;
                var tCur = vec3f(0.0);
                var rCur = 0.0;
                let pCur = evalStrayCoil(i, s1, u.seed, &tCur, &rCur);
                let res = raySegClosest(ro, rd, pPrev, pCur);
                if (res.x < bestD) {
                    bestD = res.x;
                    bestTSeg = res.y;
                    bestCenter = mix(pPrev, pCur, res.z);
                    bestTDir = normalize(mix(tPrev, tCur, res.z));
                    bestRad = mix(rPrev, rCur, res.z);
                }
                pPrev = pCur;
                tPrev = tCur;
                rPrev = rCur;
            }

            if (bestTSeg < bestT) {
                let pxW = bestTSeg * pxScale;
                let halfW = max(bestRad, 0.55 * pxW);
                let edge = smoothstep(halfW + 0.65 * pxW, halfW - 0.65 * pxW, bestD);
                if (edge > 0.01) {
                    let pHit = ro + rd * bestTSeg;
                    let off = pHit - bestCenter;
                    let radial = off - bestTDir * dot(off, bestTDir);
                    let rLen = length(radial);
                    let zDepth = sqrt(max(bestRad * bestRad - rLen * rLen, 0.0));
                    let viewPerp = normalize(V - bestTDir * dot(V, bestTDir) + vec3f(1e-6));
                    let N = normalize(radial + viewPerp * zDepth + vec3f(1e-6));

                    let idH = hash11(f32(i) * 4.31 + 2.0);
                    let cCol = shadeCopper(pHit, N, bestTDir, V, 0.92, idH, rig, true);
                    col = mix(col, cCol, edge);
                    if (edge > 0.45) {
                        bestT = bestTSeg;
                        bestN = N;
                        bestId = 0.20 + 0.78 * idH;
                        bestAO = 0.95;
                    }
                }
            }
        }
    }

    col = col * select(1.0, u.exposure, u.exposure > 0.05);
    col = acesToneMap(max(col, vec3f(0.0)));
    col = pow(col, vec3f(1.0 / 2.2));
    return finish(col);
}
