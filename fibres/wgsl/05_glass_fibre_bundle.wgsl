// Glass-fibre bundle
// Credits: https://github.com/gokayfem/glsl-studies/blob/main/credit.md#shader-fibres-lib-05-glass-fibre-bundle
// Hash adapted from David Hoskins, Hash without Sine. See THIRD_PARTY_NOTICES.md.
// Ported from fibres/lib/05_glass_fibre_bundle.glsl. Reference camera and hero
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
const NUM_FIBRES: i32 = 48;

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

fn toFerruleLocal(p: vec3f) -> vec3f {
    let q = p - vec3f(-0.92, -0.34, 0.0);
    let c = cos(-0.24);
    let s = sin(-0.24);
    return vec3f(c * q.x - s * q.y, s * q.x + c * q.y, q.z);
}

fn ferruleSDF(p: vec3f) -> f32 {
    let q = toFerruleLocal(p);
    let r = length(q.yz);
    var rad = 0.155;
    rad = rad - 0.018 * smoothstep(0.15, 0.22, q.x);
    let grooves = sin(q.x * 130.0) * 0.0022 * smoothstep(-0.16, -0.12, q.x) * smoothstep(0.10, 0.06, q.x);
    let dCyl = vec2f(r - (rad + grooves), abs(q.x) - 0.22);
    let dOuter = min(max(dCyl.x, dCyl.y), 0.0) + length(max(dCyl, vec2f(0.0))) - 0.006;

    let dBore = max(0.118 - r, 0.14 - q.x);
    return max(dOuter, -dBore);
}

fn ferruleNormal(p: vec3f) -> vec3f {
    let e = vec2f(0.0012, -0.0012);
    return normalize(
        e.xyy * ferruleSDF(p + e.xyy) +
        e.yyx * ferruleSDF(p + e.yyx) +
        e.yxy * ferruleSDF(p + e.yxy) +
        e.xxx * ferruleSDF(p + e.xxx)
    );
}

fn evalGlassFibre(
    id: i32,
    s: f32,
    seed: f32,
    tanDir: ptr<function, vec3f>,
    bendOut: ptr<function, vec3f>,
    curv: ptr<function, f32>,
    rad: ptr<function, f32>,
) -> vec3f {
    let fid = f32(id);
    let rnd = hash31(fid * 1.73 + seed * 17.1 + 2.3);
    let rnd2 = hash31(fid * 3.19 + seed * 11.7 + 5.9);

    let frac = (fid + 0.5) / f32(NUM_FIBRES);
    let ang = fid * 2.39996323 + (rnd.x - 0.5) * 0.16;
    let rRoot = 0.102 * sqrt(frac);
    let offRoot = vec2f(cos(ang), sin(ang)) * rRoot;

    let ferrAxis = normalize(vec3f(cos(0.24), sin(0.24), 0.0));
    let ferrUp = vec3f(-ferrAxis.y, ferrAxis.x, 0.0);
    let ferrSide = vec3f(0.0, 0.0, 1.0);
    let p0 = vec3f(-0.92, -0.34, 0.0) + ferrAxis * 0.17 + ferrUp * offRoot.x + ferrSide * offRoot.y;

    let p1 = p0 + ferrAxis * (0.58 + 0.06 * rnd.y);

    let twistAng = ang + 0.45 + (rnd2.x - 0.5) * 0.18;
    let rMid = rRoot * 1.18;
    let p2 = vec3f(0.08, 0.36, 0.02)
           + vec3f(0.0, cos(twistAng) * rMid, sin(twistAng) * rMid)
           + (rnd - vec3f(0.5)) * 0.035;

    let fanAng = twistAng + 0.25 + (rnd2.y - 0.5) * 0.22;
    let rTip = rRoot * 2.45 + 0.015 * rnd.z;
    let lenJitter = (rnd2.z - 0.5) * 0.22;
    let tipCenter = vec3f(0.72 + lenJitter * 0.65, 0.16 + lenJitter * 0.30, 0.42 + lenJitter * 0.45);
    let p3 = tipCenter + vec3f(cos(fanAng) * rTip * 0.22, cos(fanAng) * rTip, sin(fanAng) * rTip * 1.15);

    let om = 1.0 - s;
    let om2 = om * om;
    let s2 = s * s;
    let pos = om2 * om * p0 + 3.0 * om2 * s * p1 + 3.0 * om * s2 * p2 + s2 * s * p3;
    let d1 = 3.0 * om2 * (p1 - p0) + 6.0 * om * s * (p2 - p1) + 3.0 * s2 * (p3 - p2);
    let d2 = 6.0 * om * (p2 - 2.0 * p1 + p0) + 6.0 * s * (p3 - 2.0 * p2 + p1);

    let speed = max(length(d1), 1e-5);
    *tanDir = d1 / speed;
    let accPerp = d2 - (*tanDir) * dot(d2, *tanDir);
    let accLen = length(accPerp);
    *curv = clamp(accLen / (speed * speed), 0.0, 4.0);
    *bendOut = select(vec3f(0.0, 1.0, 0.0), -accPerp / accLen, accLen > 1e-5);

    *rad = 0.0102 * (0.86 + 0.28 * rnd.x);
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

fn intersectDisc(
    ro: vec3f,
    rd: vec3f,
    c: vec3f,
    n: vec3f,
    r: f32,
    tHit: ptr<function, f32>,
    rNorm: ptr<function, f32>,
) -> bool {
    let denom = dot(rd, n);
    if (abs(denom) < 1e-5) { return false; }
    let t = dot(c - ro, n) / denom;
    if (t < 0.01) { return false; }
    let d = (ro + rd * t) - c;
    let dist2 = dot(d, d);
    if (dist2 > r * r) { return false; }
    *tHit = t;
    *rNorm = sqrt(dist2) / max(r, 1e-5);
    return true;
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

    var preset = u.light_preset;
    if (preset == 0 && u.light_mode == 2) { preset = 2; }
    if (preset == 0 && u.light_mode == 3) { preset = 3; }

    if (preset == 1) {
        rig.keyDir = normalize(vec3f(0.35, 0.58, 0.73));
        rig.keyCol = vec3f(0.98, 0.99, 1.00) * 3.4 * mKey;
        rig.fillDir = normalize(vec3f(-0.70, 0.25, 0.65));
        rig.fillCol = vec3f(0.50, 0.64, 0.85) * 0.55 * mFill;
        rig.rimDir = normalize(vec3f(0.0, 0.2, -1.0));
        rig.rimCol = vec3f(0.0);
    } else if (preset == 2) {
        rig.keyDir = normalize(vec3f(0.92, 0.28, 0.26));
        rig.keyCol = vec3f(1.00, 0.94, 0.86) * 4.0 * mKey;
        rig.fillDir = normalize(vec3f(-0.60, 0.35, 0.55));
        rig.fillCol = vec3f(0.38, 0.52, 0.78) * 0.28 * mFill;
        rig.rimDir = normalize(vec3f(-0.85, 0.20, -0.45));
        rig.rimCol = vec3f(0.80, 0.92, 1.00) * 0.55 * mRim;
    } else if (preset == 3) {
        rig.keyDir = normalize(vec3f(-0.25, 0.45, -0.86));
        rig.keyCol = vec3f(0.78, 0.90, 1.00) * 1.9 * mKey;
        rig.fillDir = normalize(vec3f(0.40, 0.25, 0.85));
        rig.fillCol = vec3f(0.35, 0.48, 0.70) * 0.18 * mFill;
        rig.rimDir = normalize(vec3f(0.45, 0.55, -0.70));
        rig.rimCol = vec3f(0.85, 0.95, 1.00) * 1.4 * mRim;
    } else {
        rig.keyDir = normalize(vec3f(0.42, 0.68, 0.60));
        rig.keyCol = vec3f(0.96, 0.98, 1.00) * 3.0 * mKey;
        rig.fillDir = normalize(vec3f(-0.75, 0.25, 0.58));
        rig.fillCol = vec3f(0.42, 0.58, 0.82) * 0.42 * mFill;
        rig.rimDir = normalize(vec3f(-0.32, 0.42, -0.85));
        rig.rimCol = vec3f(0.84, 0.94, 1.00) * 1.8 * mRim;
    }
    return rig;
}

fn gaussLobe(x: f32, b: f32) -> f32 {
    return exp(-0.5 * x * x / (b * b)) / (b * 2.5066283);
}

fn shadeGlassSide(
    p: vec3f,
    N: vec3f,
    T: vec3f,
    bendOut: vec3f,
    curv: f32,
    s: f32,
    V: vec3f,
    rig: LightRig,
    idHash: f32,
    endGlow: f32,
) -> vec3f {
    let nv = clamp(dot(N, V), 0.02, 1.0);
    let F = 0.04 + 0.96 * pow(1.0 - nv, 5.0);
    let glassTint = vec3f(0.82, 0.96, 0.95);

    let Rvec = reflect(-V, N);
    let envGrad = smoothstep(-0.2, 0.8, Rvec.y);
    let envCol = mix(vec3f(0.03, 0.045, 0.065), vec3f(0.18, 0.24, 0.32), envGrad);
    var col = envCol * F * 1.65;

    for (var i: i32 = 0; i < 3; i = i + 1) {
        var L = rig.keyDir;
        var lc = rig.keyCol;
        if (i == 1) { L = rig.fillDir; lc = rig.fillCol; }
        if (i == 2) { L = rig.rimDir; lc = rig.rimCol; }
        if (dot(lc, lc) < 1e-6) { continue; }

        let sI = clamp(dot(L, T), -1.0, 1.0);
        let sR = clamp(dot(V, T), -1.0, 1.0);
        let th = 0.5 * (asin(sI) + asin(sR));
        let td = 0.5 * (asin(sI) - asin(sR));
        let Lp = L - T * sI;
        let Vp = V - T * sR;
        let cphi = clamp(dot(Lp, Vp) * inverseSqrt(max(dot(Lp, Lp) * dot(Vp, Vp), 1e-8)), -1.0, 1.0);
        let chalf = sqrt(0.5 + 0.5 * cphi);
        let shalf = sqrt(0.5 - 0.5 * cphi);
        let cd = max(cos(td), 0.58);
        let cI = sqrt(max(1.0 - sI * sI, 0.0));
        let norm = min(cI / (cd * cd), 2.5);

        let H = normalize(L + V);
        let nh = max(dot(N, H), 0.0);
        let glint = pow(nh, 180.0) * 1.45 + pow(nh, 36.0) * 0.14;
        let R = vec3f(F * 0.22 * chalf * gaussLobe(th, 0.06) * norm + glint * (0.22 + 0.78 * F));

        let TT = (1.0 - F) * (1.0 - F) * glassTint * 0.045 * (exp(-5.0 * chalf * chalf) + pow(shalf, 8.0)) * gaussLobe(th, 0.14) * norm;

        let edgeRim = pow(1.0 - nv, 2.6) * (0.20 + 0.80 * max(dot(N, L), 0.0));
        col = col + (R + TT + glassTint * edgeRim * 0.055) * lc;
    }

    if (endGlow > 0.001) {
        let coreTint = mix(vec3f(0.22, 0.72, 1.00), vec3f(0.58, 0.92, 1.00), idHash);
        let outerFacing = pow(max(dot(N, bendOut), 0.0), 1.8);
        let bendLeak = smoothstep(0.55, 1.95, curv) * (0.18 + 0.82 * outerFacing);
        let shaftScatter = 0.008 + 0.14 * bendLeak;
        let coreProfile = pow(nv, 1.6);
        col = col + coreTint * endGlow * shaftScatter * coreProfile * exp(-0.18 * s);
    }

    return col;
}

fn shadeCleavedEnd(N: vec3f, V: vec3f, rNorm: f32, rig: LightRig, idHash: f32, endGlow: f32) -> vec3f {
    var col = vec3f(0.0);
    let nv = max(dot(N, V), 0.02);
    let F = 0.04 + 0.96 * pow(1.0 - nv, 5.0);

    for (var i: i32 = 0; i < 3; i = i + 1) {
        var L = rig.keyDir;
        var lc = rig.keyCol;
        if (i == 1) { L = rig.fillDir; lc = rig.fillCol; }
        if (i == 2) { L = rig.rimDir; lc = rig.rimCol; }
        if (dot(lc, lc) < 1e-6) { continue; }
        let H = normalize(L + V);
        let spec = pow(max(dot(N, H), 0.0), 120.0) * (0.2 + 0.8 * F);
        col = col + vec3f(spec) * lc;
    }

    if (endGlow > 0.001) {
        let coreMask = smoothstep(0.96, 0.58, rNorm);
        let naCone = 0.55 + 2.8 * pow(nv, 1.6);
        let tipCol = mix(vec3f(0.32, 0.82, 1.00), vec3f(0.92, 0.98, 1.00), 0.40 + 0.60 * idHash);
        col = col + tipCol * endGlow * coreMask * naCone * 5.2;
    }
    return col;
}

fn shadeFerrule(p: vec3f, N: vec3f, V: vec3f, rig: LightRig) -> vec3f {
    let albedo = vec3f(0.028, 0.031, 0.038);
    let rough = 0.34;
    var col = vec3f(0.005, 0.007, 0.010);
    for (var i: i32 = 0; i < 3; i = i + 1) {
        var L = rig.keyDir;
        var lc = rig.keyCol;
        if (i == 1) { L = rig.fillDir; lc = rig.fillCol; }
        if (i == 2) { L = rig.rimDir; lc = rig.rimCol; }
        if (dot(lc, lc) < 1e-6) { continue; }
        let nl = max(dot(N, L), 0.0);
        let H = normalize(L + V);
        let nh = max(dot(N, H), 0.0);
        let nv = max(dot(N, V), 0.02);
        let F = 0.08 + 0.92 * pow(1.0 - max(dot(H, V), 0.0), 5.0);
        let a2 = rough * rough * rough * rough;
        let denom = nh * nh * (a2 - 1.0) + 1.0;
        let D = a2 / max(PI * denom * denom, 1e-5);
        let spec = F * D / max(4.0 * nl * nv + 0.1, 0.1) * nl;
        col = col + (albedo * (nl / PI) + vec3f(spec) * 0.65) * lc;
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
    let endGlow = clamp(u.internal_light, 0.0, 2.0);

    var bg = mix(vec3f(0.008, 0.011, 0.017), vec3f(0.020, 0.026, 0.038), clamp(uv.y + 0.5, 0.0, 1.0));
    bg = bg * clamp(1.0 - 0.28 * dot(uv, uv), 0.5, 1.0);

    var tFerr = 1e5;
    var ferrCol = bg;
    var ferrN = vec3f(0.0);
    var hitFerr = false;
    {
        let fcc = vec3f(-0.92, -0.34, 0.0);
        let oc = ro - fcc;
        let bb = dot(oc, rd);
        let cc = dot(oc, oc) - 0.34 * 0.34;
        if (bb * bb - cc > 0.0) {
            var t = max(0.01, -bb - sqrt(bb * bb - cc));
            let tMax = -bb + sqrt(bb * bb - cc);
            for (var i: i32 = 0; i < 48; i = i + 1) {
                let d = ferruleSDF(ro + rd * t);
                if (d < 0.0006) { tFerr = t; hitFerr = true; break; }
                t = t + d * 0.92;
                if (t > tMax) { break; }
            }
        }
    }
    if (hitFerr) {
        let pH = ro + rd * tFerr;
        ferrN = ferruleNormal(pH);
        ferrCol = shadeFerrule(pH, ferrN, -rd, rig);
    }

    var accumGlass = vec3f(0.0);
    var accumAlpha = 0.0;
    var bestT = tFerr;
    var bestTan = ferrN;
    var bestId = select(0.0, 0.12, hitFerr);
    var bestTirVis = 0.0;

    let V = -rd;
    let bc = vec3f(-0.05, 0.08, 0.12);
    let ocb = ro - bc;
    let bb = dot(ocb, rd);
    let cb = dot(ocb, ocb) - 1.38 * 1.38;

    if (bb * bb - cb > 0.0) {
        for (var i: i32 = 0; i < NUM_FIBRES; i = i + 1) {
            let idHash = hash11(f32(i) * 4.13 + u.seed * 7.7 + 1.0);
            var tPrev = vec3f(0.0);
            var bPrev = vec3f(0.0);
            var cPrev = 0.0;
            var rPrev = 0.0;
            var pPrev = evalGlassFibre(i, 0.0, u.seed, &tPrev, &bPrev, &cPrev, &rPrev);

            var bestD = 1e5;
            var bestTSeg = 1e5;
            var bestS = 0.0;
            var bestP = pPrev;
            var bestTDir = tPrev;
            var bestBend = bPrev;
            var bestCurv = cPrev;
            var bestRad = rPrev;
            var bestCylCenter = pPrev;

            for (var seg: i32 = 1; seg <= 12; seg = seg + 1) {
                let s1 = f32(seg) / 12.0;
                var tCur = vec3f(0.0);
                var bCur = vec3f(0.0);
                var cCur = 0.0;
                var rCur = 0.0;
                let pCur = evalGlassFibre(i, s1, u.seed, &tCur, &bCur, &cCur, &rCur);

                let res = raySegClosest(ro, rd, pPrev, pCur);
                if (res.x < bestD) {
                    bestD = res.x;
                    bestTSeg = res.y;
                    bestS = mix(s1 - 1.0 / 12.0, s1, res.z);
                    bestCylCenter = mix(pPrev, pCur, res.z);
                    bestP = ro + rd * res.y;
                    bestTDir = normalize(mix(tPrev, tCur, res.z));
                    bestBend = normalize(mix(bPrev, bCur, res.z));
                    bestCurv = mix(cPrev, cCur, res.z);
                    bestRad = mix(rPrev, rCur, res.z);
                }
                pPrev = pCur;
                tPrev = tCur;
                bPrev = bCur;
                cPrev = cCur;
                rPrev = rCur;
            }

            var tDisc = 0.0;
            var rNorm = 0.0;
            let hitDisc = intersectDisc(ro, rd, pPrev, tPrev, rPrev * 1.05, &tDisc, &rNorm);
            if (hitDisc && tDisc < tFerr) {
                let nFace = select(-tPrev, tPrev, dot(tPrev, V) >= 0.0);
                let dCol = shadeCleavedEnd(nFace, V, rNorm, rig, idHash, endGlow);
                let covD = smoothstep(1.0, 0.82, rNorm);
                let w = covD * (1.0 - accumAlpha * 0.55);
                accumGlass = accumGlass + dCol * w;
                accumAlpha = clamp(accumAlpha + covD * 0.85 * (1.0 - accumAlpha), 0.0, 1.0);
                if (tDisc < bestT) {
                    bestT = tDisc;
                    bestTan = nFace;
                    bestId = 0.25 + 0.72 * idHash;
                    bestTirVis = clamp(endGlow * 0.9, 0.0, 1.0);
                }
                continue;
            }

            if (bestTSeg < tFerr) {
                let pxW = bestTSeg * pxScale;
                let halfW = max(bestRad, 0.55 * pxW);
                let edge = smoothstep(halfW + 0.6 * pxW, halfW - 0.6 * pxW, bestD);
                if (edge > 0.005) {
                    let off = bestP - bestCylCenter;
                    let radial = off - bestTDir * dot(off, bestTDir);
                    let rLen = length(radial);
                    let zDepth = sqrt(max(bestRad * bestRad - rLen * rLen, 0.0));
                    let viewPerp = normalize(V - bestTDir * dot(V, bestTDir) + vec3f(1e-6));
                    let N = normalize(radial + viewPerp * zDepth + vec3f(1e-6));

                    let nv = clamp(dot(N, V), 0.05, 1.0);
                    let opacity = mix(0.86, 0.36, nv) * edge;

                    let gCol = shadeGlassSide(bestP, N, bestTDir, bestBend, bestCurv, bestS, V, rig, idHash, endGlow);
                    let w = opacity * (1.0 - accumAlpha);
                    accumGlass = accumGlass + gCol * w;
                    accumAlpha = clamp(accumAlpha + w, 0.0, 0.96);
                    if (bestTSeg < bestT && edge > 0.25) {
                        bestT = bestTSeg;
                        bestTan = N;
                        bestId = 0.25 + 0.72 * idHash;
                        bestTirVis = clamp(endGlow * smoothstep(0.35, 1.8, bestCurv) * 0.6, 0.0, 1.0);
                    }
                }
            }
        }
    }

    var col = ferrCol * (1.0 - accumAlpha * 0.78) + accumGlass;
    col = col * select(1.0, u.exposure, u.exposure > 0.05);
    col = acesToneMap(max(col, vec3f(0.0)));
    col = pow(col, vec3f(1.0 / 2.2));
    return finish(col);
}
